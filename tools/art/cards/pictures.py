"""The cards' pictures, cut from shots of the game taken with their depth (shots.gd, shot_depth.gd). A picture is four panels
side by side: what is seen; what is behind the thing that stands out of the scene, black where nothing does; how high each
spot stands and how far that thing stands out; the lines and the tones of the sketch. shaders/card.gdshader reads them."""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from scipy.cluster.vq import kmeans2
from model import Thing

ORIGIN = (20, 30)       # the part of the card's canvas (kit.py) a picture covers: all that can be seen through a window
AREA = (184, 220)
EYE = (112, 143)        # where the picture's spot stands on the card
COLOURS = 80            # of a picture's first two panels together
HIGH = 30               # the relief is told from -30 to 30: 61 steps


def shot(folder, name):
    return np.array(Image.open(os.path.join(folder, name + '-shown.png')).convert('RGB')).astype(int)


def depth(folder, name):
    a = np.array(Image.open(os.path.join(folder, name + '-depth.png'))).astype(int)
    return ((a[..., 0] * 256 + a[..., 1]) / 65535 * 57 * 16)[1:-1, 1:-1]


def cut(a, at, k):
    """The part of a shot behind a card: the spot `at` under EYE, `k` times as large. A tiny beast's shot, four times as large,
    comes out at half the card's size, as one twice as large."""
    x0 = int(round(at[0] - EYE[0] / k)) + ORIGIN[0] // k
    y0 = int(round(at[1] - EYE[1] / k)) + ORIGIN[1] // k
    p = 240
    b = np.pad(a, ((p, p), (p, p)) + ((0, 0),) * (a.ndim - 2), mode='edge')
    out = b[y0 + p:y0 + p + AREA[1] // k, x0 + p:x0 + p + AREA[0] // k]
    if k < 4:
        return out
    return twice(out.astype(float)).round().astype(int) if a.ndim == 3 else np.repeat(np.repeat(out, 2, 0), 2, 1)


def grow(m, r):
    return ndi.distance_transform_edt(~m) <= r


def relief(d, k):
    """How far each spot stands over the ground (the middle of what lies there), small things raised more than tall ones."""
    m = ndi.median_filter(d, 3)
    r = (np.median(m) - m) * k
    return np.clip(np.sign(r) * np.abs(r) ** .62 * 1.55, -30, 30)


def hero(folder, name, how):
    """What stands out of a shot: its mask, the shot and its depth without it. `how` is 'back' (the shot was taken once
    more without it) or (box, how high over the ground from, where the ground behind it is copied from)."""
    front, d = shot(folder, name), depth(folder, name)
    if how == 'back':
        back, db = shot(folder, name + '-back'), depth(folder, name + '-back')
        m = (db - d > .8) & (np.abs(back - front).sum(2) > 10)
    else:
        (x0, y0, x1, y1), high, (ox, oy) = how
        r = np.median(d) - d
        m = np.zeros(d.shape, bool)
        part = r[y0:y1, x0:x1]
        m[y0:y1, x0:x1] = part > (np.percentile(part, 30) + high if high < 5 else high)
        m = ndi.binary_opening(m)
        g = grow(m, 1.5)
        ys, xs = np.where(g)
        back, db = front.copy(), d.copy()
        sy, sx = np.clip(ys + oy, 0, d.shape[0] - 1), np.clip(xs + ox, 0, d.shape[1] - 1)
        back[ys, xs] = front[sy, sx]
        db[ys, xs] = np.maximum(d[sy, sx], np.percentile(d[g], 90)) if g.any() else 0
    n, c = ndi.label(m, np.ones((3, 3)))
    if c:
        m = np.isin(n, 1 + np.where(ndi.sum(m, n, range(1, c + 1)) >= 12)[0])
    return m, np.where(grow(m, 1.0)[..., None], back, front), db


def seen(m, k):
    """Only what stands in the window (some of it may step out over the frame), not what the frame hides."""
    n, c = ndi.label(m, np.ones((3, 3)))
    if not c:
        return m
    inside = np.zeros(m.shape, bool)
    inside[(48 - ORIGIN[1]) // k:(226 - ORIGIN[1]) // k, (50 - ORIGIN[0]) // k:(174 - ORIGIN[0]) // k] = True
    return np.isin(n, 1 + np.where(np.array(ndi.mean(inside, n, range(1, c + 1))) >= .35)[0])


def twice(p, close=26.0):
    """Scale2x with near colours taken as one, as the shader does it: the slants step by one pixel, not by two."""
    q = np.pad(p, ((1, 1), (1, 1), (0, 0)), 'edge')
    a, b, c, d = q[:-2, 1:-1], q[1:-1, 2:], q[1:-1, :-2], q[2:, 1:-1]       # above, right, left, below
    same = lambda x, y: np.abs(x - y).sum(-1) < close
    o = np.repeat(np.repeat(p, 2, 0), 2, 1)
    o[0::2, 0::2] = np.where((same(c, a) & ~same(c, d) & ~same(a, b))[..., None], c, p)
    o[0::2, 1::2] = np.where((same(a, b) & ~same(a, c) & ~same(b, d))[..., None], b, p)
    o[1::2, 0::2] = np.where((same(d, c) & ~same(d, b) & ~same(c, a))[..., None], c, p)
    o[1::2, 1::2] = np.where((same(b, d) & ~same(b, a) & ~same(d, c))[..., None], b, p)
    return o


def lum(p):
    return (p[..., 0] * .3 + p[..., 1] * .59 + p[..., 2] * .11) / 255.0


def lines(p, strong=.86):
    """The dark lines a hand would draw: where the colours change sharply, one pixel wide."""
    e = np.zeros(p.shape[:2])
    for c in range(3):
        g = ndi.gaussian_filter(p[..., c] / 255.0, .8)
        e = np.maximum(e, np.hypot(ndi.sobel(g, 1), ndi.sobel(g, 0)))
    e = e / (ndi.gaussian_filter(e, 14) + .05)          # against the changes round it: a dim corner is drawn as well
    m = e > np.quantile(e, strong)
    r = e >= ndi.maximum_filter(e, footprint=np.array([[0, 0, 0], [1, 1, 1], [0, 0, 0]])) - 1e-9
    c = e >= ndi.maximum_filter(e, footprint=np.array([[0, 1, 0], [0, 1, 0], [0, 1, 0]])) - 1e-9
    m &= r | c
    n, k = ndi.label(m, np.ones((3, 3)))
    return m & np.isin(n, 1 + np.where(ndi.sum(m, n, range(1, k + 1)) >= 5)[0])


def tones(p):
    """How light each spot is among those round it and in the whole picture, 0..1."""
    g = ndi.gaussian_filter(lum(p), 1.4)
    order = g.ravel().argsort(kind='stable').argsort(kind='stable').reshape(g.shape) / g.size
    away = g - ndi.gaussian_filter(g, 16)
    near = away / (np.sqrt(ndi.gaussian_filter(away ** 2, 16)) + .03)
    return np.clip(.72 * order + .28 * (.5 + near * .22), 0, 1)


def few(p, n):
    """The picture in `n` colours, each spot's own kept as near as that lets it."""
    flat = p.reshape(-1, 3).astype(np.uint8)
    own, back, many = np.unique(flat, axis=0, return_inverse=True, return_counts=True)
    if len(own) <= n:
        return p
    # A colour seen seldom still counts: a small bright spot is what the eye goes to.
    weight = np.int64(np.ceil(np.sqrt(many)))
    sample = np.repeat(own.astype(float), np.minimum(weight, 40), axis=0) * (.55, .77, .45)
    im = Image.fromarray(own.reshape(1, -1, 3)).quantize(min(n, 256), method=Image.MEDIANCUT, dither=Image.NONE)
    start = np.array(im.getpalette()[:3 * n], float).reshape(-1, 3)[:n] * (.55, .77, .45)
    mid, _ = kmeans2(sample, start, iter=12, minit='matrix', missing='warn')
    near = ((own[:, None].astype(float) * (.55, .77, .45) - mid[None]) ** 2).sum(-1).argmin(1)
    out = np.array([np.average(own[near == i], axis=0, weights=weight[near == i]) if (near == i).any() else (0, 0, 0) for i in range(n)])
    return np.uint8(np.round(out))[near][back.ravel()].reshape(p.shape).astype(int)


def stroke(m, x0, y0, x1, y1, wide=1):
    """A line of whole pixels into the mask `m`."""
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for t in np.linspace(0, 1, n):
        x, y = int(round(x0 + (x1 - x0) * t)), int(round(y0 + (y1 - y0) * t))
        m[max(y, 0):max(y + 1, 0), max(x, 0):max(x + wide, 0)] = True


def bolt(shape, k, rng):
    """A stroke of lightning with its branches: where it is, and its white middle."""
    h, w = shape
    whole, core = np.zeros(shape, bool), np.zeros(shape, bool)

    def run(x, y, x1, y1, wide, side):
        n = max(3, int(abs(y1 - y) / (11 / k)))
        for i in range(n):
            nx, ny = x + (x1 - x) / (n - i) + rng.uniform(-9, 9) / k * (i < n - 1), y + (y1 - y) / (n - i)
            thick = min(wide, i + 1)     # it begins as a point, over the frame
            stroke(whole, x - 1, y, nx - 1, ny, thick + 2)
            stroke(core, x, y + (0 if i else 4 / k), nx, ny, thick)
            if side and i in (2, 5, 8):
                run(nx, ny, nx + rng.choice([-1, 1]) * rng.uniform(24, 44) / k, ny + rng.uniform(26, 52) / k, 1, False)
            x, y = nx, ny
    run(w * .66, 2, w * .47, h * .66, 3 // k, True)
    return whole, core


# What falls, as the shapes of its pieces and how many there are on the whole picture: [colours, the light one first].
FALLS = {
    'rain': ([(214, 231, 245), (142, 178, 212)], 74), 'hail': ([(255, 255, 255), (178, 198, 224)], 84),
    'snow': ([(255, 255, 255), (214, 228, 244)], 90), 'blizzard': ([(255, 255, 255), (205, 222, 242)], 120),
    'sand': ([(255, 236, 178), (222, 178, 104)], 110), 'leaves': ([(248, 196, 62), (222, 92, 40)], 34),
    'lightning': ([(214, 231, 245), (120, 146, 190)], 40), 'fireflies': ([(255, 255, 190), (214, 240, 110)], 38)}


def falling(kind, front, back, m, k):
    """The weather `kind` before a picture: its drops, stones or flakes stand nearer than all else of it."""
    h, w = m.shape
    rng = np.random.default_rng(sum(map(ord, kind)))
    front, back = front.copy(), back.copy()
    (light, dim), many = FALLS[kind]
    shown = np.zeros((h, w), bool)
    if kind == 'lightning':
        whole, core = bolt((h, w), k, rng)
        near = np.exp(-ndi.distance_transform_edt(~whole) * k / 26.0)[..., None]
        lit = lambda a: np.clip(a * (1 + 1.1 * near) + near * (46, 40, 78), 0, 255).astype(int)
        behind = lit(np.where(m[..., None], front, back))
        front, back = lit(front), lit(back)
        back[whole] = behind[whole]
        front[whole] = (178, 158, 255)
        front[core] = (255, 255, 255)
        m = m | whole
    for i in range(many):
        one = np.zeros((h, w), bool)
        x, y = rng.uniform(-6, w + 6), rng.uniform(-8, h)
        near = i % 3 == 0
        if kind in ('rain', 'lightning'):
            n = rng.uniform(15, 27) / k if near else rng.uniform(7, 14) / k
            stroke(one, x, y, x - n * .3, y + n, 2 // k if near else 1)
        elif kind in ('snow', 'hail'):
            r = (3 if near else 2) if k == 1 else (2 if near else 1)
            if kind == 'hail':
                r += 2 if near else 1
            one[max(int(y), 0):max(int(y) + r, 0), max(int(x), 0):max(int(x) + r, 0)] = True
            if r > 2:
                for yy, xx in ((0, 0), (0, r - 1), (r - 1, 0), (r - 1, r - 1)):
                    if 0 <= int(y) + yy < h and 0 <= int(x) + xx < w:
                        one[int(y) + yy, int(x) + xx] = False
        elif kind == 'fireflies':
            one[max(int(y), 0):max(int(y) + 1 + near, 0), max(int(x), 0):max(int(x) + 1 + near, 0)] = True
        elif kind == 'leaves':
            s = [(0, 1), (1, 0), (1, 1), (1, 2), (2, 1)] if near else [(0, 0), (0, 1), (1, 1)]
            for yy, xx in s:
                if 0 <= int(y) + yy < h and 0 <= int(x) + xx < w:
                    one[int(y) + yy, int(x) + xx] = True
        else:
            n = rng.uniform(16, 34) / k if near else rng.uniform(6, 14) / k
            stroke(one, x, y, x - n, y + n * (.32 if kind == 'blizzard' else .12), 1)
        if not one.any() or one[[0, -1]].any() or one[:, [0, -1]].any():
            continue     # it would be cut off before the frame
        back[one & ~m] = front[one & ~m]
        back[one & m] = front[one & m]
        front[one] = light if near else dim
        if kind == 'hail':
            ys, xs = np.where(one)
            low = (ys >= ys.max() - near) | (xs == xs.max())
            front[ys[low], xs[low]] = dim if near else [int(v * .72) for v in dim]
        m = m | one
        shown |= one
    if kind == 'fireflies':
        near = np.exp(-ndi.distance_transform_edt(~shown) * k / 5.0)[..., None]
        front, back = [np.where(shown[..., None], a, np.clip(a + near * (76, 96, 20), 0, 255).astype(int)) for a in (front, back)]
    return front, back, m


def swimmer(path, frame, times):
    """A frame of a fish's drawing seen from the side, `times` (1, 2) as large: its colours and where it is."""
    a = np.array(Image.open(path).convert('RGBA')).astype(int)
    # Ten frames of it swimming, the row seen from the side the first of three.
    wide = a.shape[1] // 10
    a = a[:a.shape[0] // 3, wide * frame:wide * (frame + 1)]
    a = a[a[..., 3].any(axis=1)]
    p = np.where(a[..., 3:] > 0, a[..., :3], -300).astype(float)
    if times == 2:
        p = twice(np.pad(p, ((1, 1), (1, 1), (0, 0)), constant_values=-300))
    return p.astype(int), p[..., 0] > -100


def swimming(path, front, back, m):
    """A fish in the middle of a picture of water and two smaller ones farther and deeper, a shadow under each."""
    h, w = m.shape
    front, back = front.copy(), back.copy()
    water = np.median(front.reshape(-1, 3), axis=0)
    for x, y, times, frame, deep in ((.16, .24, 1, 3, .5), (.80, .80, 1, 1, .42), (.50, .50, 2, 0, 0.0)):
        p, on = swimmer(path, frame, times)
        y0, x0 = int(h * y - p.shape[0] / 2), int(w * x - p.shape[1] / 2)
        ys, xs = np.where(on)
        for a in (front, back):
            sy, sx = ys + y0 + 7 * times, xs + x0 + 2 * times
            ok = (sy >= 0) & (sy < h) & (sx >= 0) & (sx < w)
            own = np.unique(np.stack([sy[ok], sx[ok]]), axis=1)
            a[own[0], own[1]] = (a[own[0], own[1]] * .68).astype(int)
        y1, x1 = ys + y0, xs + x0
        ok = (y1 >= 0) & (y1 < h) & (x1 >= 0) & (x1 < w)
        front[y1[ok], x1[ok]] = (p[ys[ok], xs[ok]] * (1 - deep) + water * deep).astype(int)
        m[y1[ok], x1[ok]] = True
    return front, back, m


def lying(things, front, back, m):
    """What is found, close to the eye before the land it is found in: icons ([path, x, y, how large (2, 4), how high over the
    ground], ...) with their outline thinned and their shadow on the ground."""
    h, w = m.shape
    front, back = front.copy(), back.copy()
    for path, x, y, times, high in things:
        a = np.pad(np.array(Image.open(path).convert('RGBA')).astype(int), ((1, 1), (1, 1), (0, 0)))
        p = twice(np.where(a[..., 3:] > 0, a[..., :3], -300).astype(float))
        p = (twice(p) if times == 4 else p).astype(int)
        ys, xs = np.where(ndi.distance_transform_edt(p[..., 0] > -100) > times / 2)
        y0, x0 = int(h * y - (ys.min() + ys.max()) / 2), int(w * x - (xs.min() + xs.max()) / 2)
        sy, sx = ys + y0 + high, xs + x0 + high // 2
        here = (sy < h) & (sx < w)
        for a in (front, back):
            a[sy[here], sx[here]] = (a[sy[here], sx[here]] * .6).astype(int)
        front[ys + y0, xs + x0] = p[ys, xs]
        m[ys + y0, xs + x0] = True
    return front, back, m


def picture(folder, name, at, k, how=None, colours=COLOURS, over='', fish='', find=None, beside=False, light=1.0):
    """The four panels of a card's picture, no more than 256 colours in all. `over`: the weather before it (FALLS); `fish`:
    the drawing of a fish that swims there; `find`: the icons of the things that lie there (lying), in the place of
    what stood out of the shot or, with `beside`, before it; `light`: how much lighter it is made than the shot."""
    front = cut(shot(folder, name), at, k)
    back, d, m = front, cut(depth(folder, name), at, k), np.zeros(front.shape[:2], bool)
    if how:
        m, behind, db = hero(folder, name, how)
        m, back, d = seen(cut(m, at, k), min(k, 2)), cut(behind, at, k), cut(db, at, k)
    high_by, k = k, min(k, 2)
    if find and how and not beside:
        front, m = back, np.zeros_like(m)
    if light != 1.0:
        # Dark things most of all, each in its own colour: lava stays orange.
        front, back = [np.clip(a * np.maximum(lum(a), .01)[..., None] ** (1.0 / light - 1.0), 0, 255).astype(int) for a in (front, back)]
    if fish:
        front, back, m = swimming(fish, front, back, m)
    if find:
        front, back, m = lying(find, front, back, m)
    if over:
        front, back, m = falling(over, front, back, m, k)
    h, w = front.shape[:2]
    whole = twice(front.astype(float)) if k == 2 else front.astype(float)
    # The sketch is drawn at the card's own pixels, four of them to a pixel of a picture kept at half its size.
    box = np.s_[6:212, 6:178]
    ink, soft = np.zeros(whole.shape[:2], int), np.full(whole.shape[:2], 5)
    ink[box] = lines(whole[box])
    rough = ndi.zoom(np.random.default_rng(9).random((43, 36)), 5, order=1)[:206, :172]
    soft[box] = np.digitize(tones(whole[box]) + (rough - .5) * .12, [.035, .07, .16, .3, .52])
    if k == 2:
        ink = ink[0::2, 0::2] + 2 * ink[0::2, 1::2] + 4 * ink[1::2, 0::2] + 8 * ink[1::2, 1::2]
    ink = ink + 16 * soft[::k, ::k]
    # A dim picture is lifted before it is washed with water colours; how much stands in a corner that no window shows.
    lift = np.clip(.46 / max(float(np.quantile(lum(ndi.median_filter(whole, (3, 3, 1))), .8)), .08), 1.0, 2.1)
    ink[0, 0] = int(round((lift - 1.0) * 200))
    out = np.minimum(np.round(ndi.distance_transform_edt(np.pad(m, 1))[1:-1, 1:-1] * k), 3).astype(int)
    high = np.round(np.clip(relief(d, high_by), -HIGH, HIGH)).astype(int) + HIGH + (2 * HIGH + 1) * out
    apart = grow(m, 2.5) if m.any() else m
    while True:
        both = few(np.hstack([front, np.where(apart[..., None], back, front)]), colours)
        a, b = np.maximum(both[:, :w], 1), np.maximum(both[:, w:], 1)
        if find:
            a[m] = np.maximum(front[m], 1)
        a[0, 0] = a[0, 1]
        full = np.hstack([a, np.where(apart[..., None] & (a != b).any(2)[..., None], b, 0), np.repeat(high[..., None], 3, 2), np.repeat(ink[..., None], 3, 2)])
        if len(np.unique(full.reshape(-1, 3), axis=0)) <= 256:
            return np.uint8(full)
        colours -= 4


def laid(under, thing, mask, soft=None):
    """`thing` over `under` where `mask` holds; `soft`: how much of what is behind comes through it."""
    k = mask[..., None] * (1.0 if soft is None else 1.0 - soft[..., None])
    return under + (thing - under) * k


def shaded(a, mask, x, y, by, blur=1.2):
    """The shade that `mask` throws on what is `x`, `y` farther."""
    m = np.zeros(mask.shape)
    m[max(y, 0):, max(x, 0):] = mask[:mask.shape[0] - max(y, 0), :mask.shape[1] - max(x, 0)]
    m = np.round(ndi.gaussian_filter(m, blur) * 3) / 3
    return a * (1 - m[..., None] * (np.array((.44, .46, .36)) * by))


def still(folder, name, at, k, thing, under=None, over=None, soft=2.0, light=1.0, vivid=1.0, glow=None, wet=None, shade=(5, 9, .8), colours=176):
    """The four panels of a card of a collection: `thing` (a Thing of model.py), as large as life, before the scene of a shot, which
    lies far behind it and out of focus (`soft` pixels). `under`, `over`: what draws the props that lie beneath it and before it
    (props.py) into a Thing (`over` is told the thing); `wet`: what is done to the water under it; `glow`: [the colour of the light it gives, how far, how strongly]."""
    a, d = cut(shot(folder, name), at, k).astype(float), relief(cut(depth(folder, name), at, k), k)
    if k > 1:
        a, d = twice(a) if k == 2 else a.repeat(k, 0).repeat(k, 1), d.repeat(k, 0).repeat(k, 1)
    if soft:
        # A lens blurs light, not numbers: the bright spots stay bright.
        a = np.stack([ndi.gaussian_filter((a[..., c] / 255) ** 2.2, soft) for c in range(3)], -1) ** (1 / 2.2) * 255
        a = np.round(a / 7) * 7
    if light != 1.0 or vivid != 1.0:
        g = lum(a)[..., None] * 255
        a = np.clip((g + (a - g) * vivid) * light, 0, 255)
    if wet:
        a = wet(a, thing)
    rel = np.clip(d, -HIGH, HIGH) * .6
    if under:
        u = Thing()
        under(u)
        c, m = u.seen()
        a = laid(shaded(a, m, 3, 5, .8), c, m, u.soft)
        rel = np.where(m, np.clip(4 + u.z * .5, 0, 16), rel)
    c, m = thing.seen()
    if glow:
        colour, far, by = glow
        near = np.exp(-ndi.distance_transform_edt(~m) / far)[..., None]
        near = np.round(near * 14) / 14
        a = 255 - (255 - np.clip(a * (.72 + near * .5), 0, 255)) * (1 - near * by * np.array(colour) / 255 * .52)
    x, y, by = shade
    back = shaded(a, m, x, y, by) if by else a
    front = laid(back, c, m, thing.soft)
    z = thing.z
    if over:
        o = Thing()
        over(o, thing)
        c, n = o.seen()
        front = laid(shaded(front, n, 2, 4, .6), c, n, o.soft)
        z = np.where(n, np.maximum(z, 6) + o.z * .6, z)
        m = m | n
    front, back = [np.clip(np.round(v), 0, 255).astype(int) for v in (front, back)]
    h, w = m.shape
    box = np.s_[6:212, 6:178]
    ink, dark = np.zeros((h, w), int), np.full((h, w), 5)
    ink[box] = lines(front[box].astype(float), .84)
    rough = ndi.zoom(np.random.default_rng(9).random((43, 36)), 5, order=1)[:206, :172]
    dark[box] = np.digitize(tones(front[box].astype(float)) + (rough - .5) * .12, [.035, .07, .16, .3, .52])
    ink = ink + 16 * dark
    lift = np.clip(.46 / max(float(np.quantile(lum(ndi.median_filter(front, (3, 3, 1))), .8)), .08), 1.0, 2.1)
    ink[0, 0] = int(round((lift - 1.0) * 200))
    # How high the thing itself is, in steps of two: with it the light moves over it and it has a thickness.
    own = np.round(np.clip(ndi.gaussian_filter(np.where(m, z, 0), .8), 0, HIGH) / 2) * 2
    out = np.minimum(np.round(ndi.distance_transform_edt(np.pad(m, 1))[1:-1, 1:-1]), 3).astype(int)
    high = np.where(m, own, np.round(np.clip(rel, -HIGH, HIGH) / 2) * 2).astype(int) + HIGH + (2 * HIGH + 1) * out
    apart = grow(m, 2.5)
    while True:
        both = few(np.hstack([front, np.where(apart[..., None], back, front)]), colours)
        p, q = np.maximum(both[:, :w], 1), np.maximum(both[:, w:], 1)
        p[0, 0] = p[0, 1]
        full = np.hstack([p, np.where(apart[..., None], q, 0), np.repeat(high[..., None], 3, 2), np.repeat(ink[..., None], 3, 2)])
        if len(np.unique(full.reshape(-1, 3), axis=0)) <= 256:
            return np.uint8(full)
        colours -= 4


def save(a, path):
    """As a picture with a palette: the smallest there is, and nothing of it is lost."""
    own, back = np.unique(a.reshape(-1, 3), axis=0, return_inverse=True)
    im = Image.fromarray(np.uint8(back.reshape(a.shape[:2])), 'P')
    im.putpalette(np.uint8(own).ravel().tolist())
    im.save(path, compress_level=9)


MINI = (12, 18)
WINDOW = (24, 16, 160, 202)     # the part of the picture that the narrowest frame shows


def mini(path):
    """The card's picture in 12 x 18 points for the wall and the bag (the client's CardMini): "#", its 16 colours as RRGGBB,
    ":", then a letter 0-f a point, row by row. What stands out in the picture fills it, a scene without such a thing is taken whole."""
    im = np.array(Image.open(path).convert('RGB')).astype(float)
    h, w = im.shape[0], im.shape[1] // 4
    k = 1 if h >= AREA[1] else 2
    front = im[:, :w].repeat(k, 0).repeat(k, 1)
    out = (im[:, 2 * w:3 * w, 0] // 61).repeat(k, 0).repeat(k, 1) > 0
    tall, wide = front.shape[:2]
    x0, y0, x1, y1 = WINDOW
    cx, cy, cw = wide / 2, tall / 2 - 1, 124
    stands = np.zeros_like(out)
    stands[y0:y1, x0:x1] = out[y0:y1, x0:x1]
    if 200 < stands.sum() < 9000:
        ys, xs = np.where(stands)
        (l, r), (t, b) = np.percentile(xs, [2, 98]), np.percentile(ys, [2, 98])
        cx, cy, cw = (l + r) / 2, (t + b) / 2, np.clip(max((r - l) / .8, (b - t) * MINI[0] / MINI[1] / .72), 52, 124)
    ch = cw * MINI[1] / MINI[0]
    x, y = int(np.clip(cx - cw / 2, 8, wide - 8 - cw)), int(np.clip(cy - ch / 2, 8, tall - 8 - ch))
    a = (front[y:y + int(ch), x:x + int(cw)] / 255.0) ** 2.2
    a = np.stack([np.array(Image.fromarray(a[..., c].astype('f4')).resize(MINI, Image.BOX)) for c in range(3)], -1) ** (1 / 2.2)
    a += (a - ndi.gaussian_filter(a, (1, 1, 0))) * .7
    grey = a.mean(-1, keepdims=True)
    a = grey + (a - grey) * 1.2
    low, high = np.percentile(a, [2, 98])
    a = np.clip((a - low) / max(high - low, .01) * (min(high * 1.08, 1) - low * .6) + low * .6, 0, 1) * 255
    colours, letters = kmeans2(a.reshape(-1, 3), 16, seed=3, minit='++')
    return '#' + ''.join('%02x%02x%02x' % tuple(int(v) for v in c.round()) for c in colours) + ':' + ''.join('%x' % i for i in letters)
