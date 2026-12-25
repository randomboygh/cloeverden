"""What the things on the cards of the collections are drawn with (insects.py, fishes.py, finds.py): a thing is a relief put
together of pieces, each a mask with its height, its colours and its gloss, lit from the upper left as the frames are (kit.py). A
pixel here is a pixel of the card; the arrays are as large as a card's picture (pictures.py)."""
import math
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

W, H = 184, 220
SIZE = (H, W)
yy, xx = np.mgrid[:H, :W] + .5
LAMP = np.array([-.4357, -.5873, .6820])
TONES = 9           # steps of light a colour is seen in
S4 = 4


def rgb(h):
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def mix(a, b, t):
    """From colour `a` to `b`, a number or an array of the picture's size."""
    a, b = [rgb(c) if isinstance(c, str) else np.asarray(c, float) for c in (a, b)]
    t = np.asarray(t, float)
    return a + (b - a) * (t[..., None] if t.ndim else t)


def steps(colours, t):
    """The colour at `t` (0..1) of a row of them, one going over into the next."""
    c = np.array([rgb(x) if isinstance(x, str) else x for x in colours], float)
    u = np.clip(np.asarray(t, float), 0, 1) * (len(c) - 1)
    i = np.minimum(u.astype(int), len(c) - 2)
    return c[i] + (c[i + 1] - c[i]) * (u - i)[..., None]


def ease(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(cell, seed, shape=SIZE):
    h, w = shape
    g = np.random.default_rng(seed).random((int(h / cell) + 4, int(w / cell) + 4))
    return ndi.zoom(g, cell, order=1)[:h, :w]


def grain(seed):
    return np.random.default_rng(seed).random(SIZE)


# ---------------------------------------------------------------- places and lines

class Place:
    """Where a thing's own coordinates lie on the picture: its middle, how it is turned (degrees), how large, mirrored."""
    def __init__(self, x, y, turn=0.0, k=1.0, flip=False):
        a = math.radians(turn)
        self.x, self.y, self.c, self.s, self.k, self.f = x, y, math.cos(a), math.sin(a), k, -1.0 if flip else 1.0

    def on(self, pts):
        p = np.asarray(pts, float) * self.k
        px, py = p[..., 0] * self.f, p[..., 1]
        return np.stack([self.x + px * self.c - py * self.s, self.y + px * self.s + py * self.c], -1)

    def of(self):
        """The thing's own coordinates of each pixel."""
        dx, dy = xx - self.x, yy - self.y
        return (dx * self.c + dy * self.s) / self.k * self.f, (-dx * self.s + dy * self.c) / self.k

    def mirrored(self):
        p = Place(self.x, self.y, 0, self.k)
        p.c, p.s, p.f = self.c, self.s, -self.f
        return p


def curve(pts, n=16, closed=False):
    """A smooth line through the points (Catmull-Rom), `n` steps between two of them."""
    p = np.asarray(pts, float)
    p = np.vstack([p[-1], p, p[0], p[1]]) if closed else np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    t = np.linspace(0, 1, n, endpoint=False)[:, None]
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(out + ([] if closed else [p[-2][None]]))


def seen_from(k=1.0, turn=0.0, by=(0, 0)):
    """What is drawn from now on is `k` times as large, turned by `turn` degrees about the picture's middle and moved by `by` pixels:
    a thing is fitted into the frames' windows so, without a change of its drawing. Without arguments: as it is drawn."""
    global VIEW
    VIEW = p = Place(W / 2 + by[0], H / 2 + by[1], turn, k)
    v, u = np.mgrid[:H, :W] + .5
    dx, dy = u - p.x, v - p.y
    xx[:] = (dx * p.c + dy * p.s) / k + W / 2
    yy[:] = (-dx * p.s + dy * p.c) / k + H / 2


VIEW = Place(W / 2, H / 2)


def lies(pts):
    """Where spots of the drawing are on the picture."""
    return VIEW.on(np.asarray(pts, float) - (W / 2, H / 2))


def area(pts):
    """The mask of a shape: a pixel belongs to it when its middle does."""
    im = Image.new('L', (W * S4, H * S4))
    ImageDraw.Draw(im).polygon([(x * S4, y * S4) for x, y in lies(pts)], fill=255)
    return np.array(im.resize((W, H), Image.BOX)) > 127


def disc(cx, cy, r, ry=None, turn=0.0):
    p = Place(cx, cy, turn)
    u, v = p.of()
    return (u / r) ** 2 + (v / (r if ry is None else ry)) ** 2 <= 1


class Spine:
    """A line with a body along it: for each pixel how far along the line the nearest spot of it is (`s`, 0..1) and how
    far aside of it the pixel lies (`d`, below 0 at its left hand, in pixels)."""
    def __init__(self, pts, n=24):
        self.p = p = curve(pts, n) if len(pts) > 2 else np.linspace(pts[0], pts[1], 40)
        step = np.hypot(*np.diff(p, axis=0).T)
        at = np.concatenate([[0], np.cumsum(step)])
        self.long = at[-1]
        self.at = at / at[-1]
        t = np.gradient(p, axis=0)
        self.t = t / np.maximum(np.hypot(*t.T), 1e-6)[:, None]
        best = np.full(SIZE, 1e9)
        idx = np.zeros(SIZE, int)
        for i in range(len(p)):
            q = (xx - p[i, 0]) ** 2 + (yy - p[i, 1]) ** 2
            m = q < best
            best[m] = q[m]
            idx[m] = i
        rx, ry = xx - p[idx, 0], yy - p[idx, 1]
        tx, ty = self.t[idx, 0], self.t[idx, 1]
        along = rx * tx + ry * ty
        self.d = -(rx * ty - ry * tx)
        self.s = np.clip(self.at[idx] + along / self.long, 0, 1)
        self.over = np.where((idx == 0) & (along < 0) | (idx == len(p) - 1) & (along > 0), np.abs(along), 0.0)

    def on(self, s, d=0.0):
        """The spot `s` along the line and `d` aside."""
        x, y = [np.interp(s, self.at, self.p[:, i]) for i in (0, 1)]
        tx, ty = [np.interp(s, self.at, self.t[:, i]) for i in (0, 1)]
        return np.stack([x - ty * d, y + tx * d], -1)

    def tube(self, wide):
        """The mask of a body `wide` (half its width: a number, or a function of `s`) thick, its relief 0..1 across."""
        w = wide(self.s) if callable(wide) else np.full(SIZE, float(wide))
        u = np.hypot(self.d, self.over) / np.maximum(w, .05)
        return (u <= 1) & (w > .2), np.sqrt(np.clip(1 - u ** 2, 0, 1))


def table(*pts):
    """A smooth function through the points (x, y), ..."""
    p = np.array(pts, float)
    from scipy.interpolate import PchipInterpolator
    f = PchipInterpolator(p[:, 0], p[:, 1], extrapolate=False)
    return lambda x: np.nan_to_num(f(np.clip(x, p[0, 0], p[-1, 0])))


def edt(m):
    return ndi.distance_transform_edt(np.pad(m, 1))[1:-1, 1:-1]


def grow(m, r):
    return ndi.distance_transform_edt(~m) <= r


def away(pts):
    """How far each pixel is from a line of points."""
    from scipy.spatial import cKDTree
    p = np.asarray(pts, float)
    d = np.hypot(*np.diff(p, axis=0).T)
    q = np.vstack([np.linspace(a, b, max(2, int(l * 2))) for a, b, l in zip(p[:-1], p[1:], d)])
    return cKDTree(q).query(np.dstack([xx, yy]).reshape(-1, 2))[0].reshape(SIZE)


def dome(m, width, high):
    u = np.clip(edt(m) / width, 0, 1)
    return np.where(m, np.sqrt(np.clip(1 - (1 - u) ** 2, 0, 1)) * high, 0.0)


# ---------------------------------------------------------------- the thing

class Thing:
    def __init__(self):
        self.on = np.zeros(SIZE, bool)
        self.z = np.zeros(SIZE)
        self.col = np.zeros(SIZE + (3,))
        self.n = np.zeros(SIZE + (2,))
        self.t = np.zeros(SIZE)
        self.soft = np.zeros(SIZE)       # how much of the light comes through it: a wing, an amber

    def put(self, m, col, hh=0.0, base=0.0, k=1.0, soft=.7, t=0.0, shade=0.0, through=0.0, reach=3.0):
        """Lays a piece over what is there: `col` its colour, `hh` its relief over the height `base`, lit by that relief (`k` how
        strongly, `soft` how smoothed), `t` how much lighter it is, `shade` the shadow it throws on what lies under it."""
        hh = np.broadcast_to(np.asarray(hh, float), SIZE)
        if shade:
            d = ndi.distance_transform_edt(~(np.roll(np.roll(m, 2, 0), 1, 1) | m))
            self.t -= np.clip(1 - d / reach, 0, 1) * shade * ~m
        g = np.where(m, hh, np.where(m, hh, 0).min() if not m.any() else hh[m].min())
        g = ndi.gaussian_filter(g, soft) if soft else g
        gy, gx = np.gradient(g)
        self.on |= m
        self.z[m] = (np.broadcast_to(np.asarray(base, float), SIZE) + hh)[m]
        c = np.asarray(col, float) if not isinstance(col, str) else rgb(col)
        self.col[m] = c[m] if c.ndim == 3 else c
        self.n[m] = np.stack([-gx * k, -gy * k], -1)[m]
        for a, v in ((self.t, t), (self.soft, through)):
            a[m] = v[m] if isinstance(v, np.ndarray) else v

    def tint(self, m, col, by=1.0):
        """Paints over what is there without changing its shape."""
        c = rgb(col) if isinstance(col, str) else np.asarray(col, float)
        b = np.broadcast_to(np.asarray(by, float), SIZE)[..., None]
        new = self.col + (c - self.col) * b
        self.col[m] = new[m]

    def light(self, m, by):
        self.t[m] += by[m] if isinstance(by, np.ndarray) else by

    def lit(self):
        """How light each spot is, 0..1, a flat one 0.5."""
        n = np.dstack([self.n, np.ones(SIZE)])
        n /= np.linalg.norm(n, axis=2, keepdims=True)
        ndl = n @ LAMP
        return np.clip(.5 + (ndl - LAMP[2]) * .82 + self.t, 0, 1)

    def seen(self, edge=True):
        """The thing's colours as they are seen, and the mask of it with its outline."""
        t = np.round(self.lit() * (TONES - 1)) / (TONES - 1)
        out = toned(self.col, t)
        m = self.on.copy()
        if edge:
            ring = ndi.binary_dilation(m, np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]])) & ~m
            near = ndi.distance_transform_edt(~m, return_distances=False, return_indices=True)
            c = toned(self.col, np.full(SIZE, .06))[near[0], near[1]] * .62
            out[ring] = c[ring]
            m |= ring
            self.z[ring] = np.minimum(self.z[near[0], near[1]][ring], 1.0)
        return np.clip(out, 0, 255), m


def toned(c, t):
    """Colour `c` in light `t`: its shades go to violet, its lights to a warm white."""
    t = t[..., None]
    dark = c * (.24, .20, .34) + (7, 3, 14)
    pale = 255 - (255 - c) * (.36, .42, .58)
    return np.where(t < .5, dark + (c - dark) * np.clip(t * 2, 0, 1) ** .86, c + (pale - c) * np.clip(t * 2 - 1, 0, 1))
