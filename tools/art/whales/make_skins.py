"""Paints the whales' skins (assets/whale_<kind>.png) that WhaleModel lays over their bodies.

python3 -I tools/art/whales/make_skins.py      (needs numpy and pillow)

Drawn as the game's other animals are: a few flat tones in clusters with hard edges, no dither and no soft shade; whale.gdshader adds the light
in steps, the outline and the wet glints. A skin is 1024 by 1024 points, about a point to a pixel of the grown whale in the game.
Rows 0 to 767 are the body: x from the snout to the tail, y round it from the middle of the back over the right side, the belly (the
middle row) and the left side. Beneath lie four pictures of 512 by 128, x from the root to the tip, y from the fore edge to the aft
one: the flippers above and beneath, the flukes above and beneath. The knobs of the head stand where WhaleModel.KNOBS says.
"""
import os
import re

import numpy as np
from PIL import Image

W, BODY, SW, SH = 1024, 768, 512, 128
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..", "..")
OUT = os.path.join(ROOT, "assets")
KINDS = {
    "humpback": (["#121824", "#1f2a3c", "#2c3b52", "#3b4f69", "#567089", "#86a0b0"], ["#6f8996", "#a3b8be", "#c6d5d5", "#e2e9e4"], 100.0),
    "sperm": (["#17161d", "#2b2a34", "#3d3c48", "#504f5c", "#6d6b77", "#9a969c"], ["#7f7a7c", "#aaa49f", "#cfc8bd", "#ece6da"], 112.0),
}


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)


class Noise:
    """Value noise that closes round (rows wrap)."""

    def __init__(self, seed):
        self.rng = np.random.default_rng(seed)

    def at(self, h, w, cx, cy):
        g = self.rng.random((cy, cx + 1))
        y = np.arange(h) * cy / h
        x = np.arange(w) * cx / w
        j, i = y.astype(int), x.astype(int)
        fy, fx = (y - j)[:, None], (x - i)[None, :]
        fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
        a, b = g[j][:, i], g[j][:, i + 1]
        c, d = g[(j + 1) % cy][:, i], g[(j + 1) % cy][:, i + 1]
        return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy

    def many(self, h, w, cx, cy, n=4):
        out, k, s = 0, 1.0, 0
        for i in range(n):
            out = out + self.at(h, w, cx << i, cy << i) * k
            s += k
            k *= 0.55
        return out / s


def discs(img, z, y, r, tones, stretch=1.0):
    """Discs one in another, from the widest: [(share of r, colour, aside, up)...]."""
    for share, col, dx, dy in tones:
        q = max(r * share, 0.8)
        yy, xx = np.mgrid[int(y + dy - q - 1):int(y + dy + q + 2), int(z + dx - q * stretch - 1):int(z + dx + q * stretch + 2)]
        m = (np.hypot((xx - z - dx) / stretch, yy - y - dy) <= q) & (xx >= 0) & (xx < W)
        img[yy[m] % BODY, xx[m]] = col


def stroke(img, pts, col, wide, taper=False, off=0.0):
    """A line through `pts`, thinning toward its ends if `taper`; `off` rows aside."""
    long = sum(np.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(pts, pts[1:]))
    gone = 0.0
    for a, b in zip(pts, pts[1:]):
        d = np.hypot(b[0] - a[0], b[1] - a[1])
        for t in np.arange(0, 1, 0.7 / max(d, 1)):
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + off
            q = wide / 2 * (np.sin(np.pi * np.clip((gone + d * t) / long, 0.04, 0.96)) ** 0.5 if taper else 1.0)
            for yy in range(int(round(y - q)), int(round(y + q)) + (0 if q >= 1 else 1)):
                for xx in range(int(round(x - q)), int(round(x + q)) + (0 if q >= 1 else 1)):
                    if 0 <= xx < W:
                        img[yy % BODY, xx] = col
        gone += d


def knobs(kind):
    """WhaleModel.KNOBS: [from the snout (pixels), how far round from the back (turns, right above 0), radius (pixels)]."""
    text = open(os.path.join(ROOT, "src/client/view/models/whale_model.gd")).read()
    row = re.search(r'const KNOBS := \{(.*?)\n\}', text, re.S).group(1)
    row = re.search(r'"%s": \[(.*?)\]\],' % kind, row, re.S)
    return [[float(v) for v in k.split(",")] for k in re.findall(r"\[([-\d., ]+)\]?", row.group(1) + "]")] if row else []


def shed(mask, n):
    """`mask` shrunk by n points."""
    for _ in range(n):
        m = mask & np.roll(mask, 1, 0) & np.roll(mask, -1, 0)
        m[:, 1:] &= mask[:, :-1]
        m[:, :-1] &= mask[:, 1:]
        mask = m
    return mask


def barnacles(img, r, cz, cy, n, spread, D, P):
    for k in range(n):
        q = r.uniform(3.4, 6.4)
        z, y = cz + r.normal(0, spread), cy + r.normal(0, spread * 0.8)
        discs(img, z, y, q, [(1.0, D[0], 0, 1.2), (0.86, P[1], 0, 0), (0.6, P[3], -0.6, -0.9), (0.3, D[1], 0, 0)])


def mottled(n, h, w, sx, sy, dark, edge=0.0):
    """The back's own tones: large patches a tone up and down, and small clusters of points in them."""
    big, mid, dots = n.many(h, w, sx, sy, 3), n.many(h, w, sx * 5, sy * 4, 2), n.many(h, w, sx * 13, sy * 11, 1)
    i = np.full((h, w), 2)
    v = big + (mid - 0.5) * 0.35
    i[v > 0.62] = 3
    i[v < 0.36] = 1
    i[(dots > 0.87) & (i < 4)] += 1
    i[(dots < 0.1) & (i > 1)] -= 1
    return np.array([rgb(c) for c in dark])[i]


def paint(kind):
    dark, pale, long = KINDS[kind]
    n = Noise(11 if kind == "humpback" else 23)
    r = np.random.default_rng(5)
    per = W / long
    z = np.arange(W)[None, :] / per
    turn = np.arange(BODY)[:, None] / BODY
    low = 1 - abs(turn - 0.5) * 2
    D, P = [rgb(c) for c in dark], [rgb(c) for c in pale]
    img = mottled(n, BODY, W, 11, 7, dark)
    if kind == "humpback":
        border = 0.68 + (n.many(BODY, W, 12, 6) - 0.5) * 0.26 + (n.many(BODY, W, 60, 36, 2) - 0.5) * 0.12
        border = border + 0.14 * np.clip((z - 50) / 8, 0, 1) + 0.5 * np.clip((z - 72) / 8, 0, 1)
        belly = low > border
        spots = n.many(BODY, W, 34, 26, 2)
        belly &= ~((spots > 0.72) & (low < border + 0.2))
        img[belly] = P[0]
        img[shed(belly, 3)] = P[1]
        img[shed(belly, 8)] = P[2]
        img[shed(belly, 8) & (n.many(BODY, W, 26, 18, 2) > 0.5)] = P[3]
        # Pale clouds over its shoulders and down its flanks.
        cloud = (n.many(BODY, W, 30, 22, 2) > 0.66) & (low > 0.3) & (low < 0.7) & (z > 24) & (z < 84) & ~belly
        img[cloud] = D[3]
        img[shed(cloud, 4)] = D[4]
        # The folds of the throat: a dark groove, a lit lip beneath it, from the chin to the navel.
        for g in range(23):
            v = 0.5 + (g - 11) * 0.0245
            end, start = 57 - abs(g - 11) * 1.3, 3 + abs(g - 11) * 0.4
            wave = n.at(1, W, 26, 1)[0]
            # (Beside the jaw they begin behind the eye.)
            a, b = int((start if abs(g - 11) < 7 else 25 + abs(g - 11) * 0.5) * per), int(end * per)
            for x in range(a, b):
                y = int(v * BODY + (wave[x] - 0.5) * 7)
                deep = 2 if min(x - a, b - x) > 26 else 1
                for k in range(-deep, deep + 1):
                    on = belly[(y + k) % BODY, x]
                    img[(y + k) % BODY, x] = (P[0] if abs(k) == deep else D[4]) if on else (D[1] if abs(k) == deep else D[0])
                for k in (deep + 1, deep + 2):
                    if not belly[(y + k) % BODY, x]:
                        img[(y + k) % BODY, x] = D[3]
        for s in (1, -1):
            f = lambda v: (v * s) % 1.0 * BODY
            # The mouth from the snout round to under the eye.
            way = [(per * a, (0.5 - (0.5 - b)) * s * BODY) for a, b in ((0.5, 0.27), (5, 0.275), (10, 0.27), (15, 0.262), (18, 0.268), (20.5, 0.3), (22, 0.33))]
            stroke(img, way, D[4], 4, off=6 * s)
            stroke(img, way, D[0], 7)
            stroke(img, way, D[3], 3, off=-5 * s)
            # The eye in its folds.
            ez, ey = 21.6 * per, f(0.258)
            discs(img, ez, ey, 21, [(1.0, D[1], 0, 0), (0.86, D[4], 0, 0), (0.7, D[2], 0, 0), (0.52, rgb("#07090f"), 0, 0)], 1.35)
            discs(img, ez - 5, ey - 4 * s, 3.4, [(1.0, P[3], 0, 0)])
            stroke(img, [(ez - 30, ey - 15 * s), (ez, ey - 21 * s), (ez + 32, ey - 12 * s)], D[0], 4, True)
            stroke(img, [(ez - 24, ey + 21 * s), (ez + 4, ey + 25 * s), (ez + 34, ey + 14 * s)], D[1], 3, True)
            # The two blowholes behind their guard.
            stroke(img, [(17.6 * per, f(0.008)), (20.0 * per, f(0.013)), (22.8 * per, f(0.030))], D[4], 17, True)
            stroke(img, [(18.2 * per, f(0.012)), (20.3 * per, f(0.017)), (22.4 * per, f(0.029))], rgb("#07090f"), 8, True)
        stroke(img, [(3 * per, 0), (16.5 * per, 0)], D[3], 5, True)
        # Short creases down its flanks, a dark line with a lit lip, and freckles of old bites.
        field = n.many(BODY, W, 7, 13, 2) * 8
        here = (z > 26) & (z < 94) & ~belly & (n.many(BODY, W, 26, 22, 2) > 0.56)
        edge = field - np.floor(field)
        slope = np.abs(np.roll(field, -1, 0) - field) + np.abs(np.roll(field, -1, 1) - field) + 1e-6
        # (Only what runs along the body: no rings.)
        here &= np.abs(np.roll(field, -4, 0) - np.roll(field, 4, 0)) > 2.2 * np.abs(np.roll(field, -4, 1) - np.roll(field, 4, 1))
        img[here & (edge / slope < 4.6)] = D[3]
        img[here & (edge / slope < 2.6)] = D[1]
        for k in range(130):
            a, b, q = r.uniform(24, 96) * per, r.uniform(-0.34, 0.34) * BODY, r.uniform(1.6, 3.4)
            discs(img, a, b, q, [(1.0, D[4 if k % 3 else 0], 0, 0)])
        # The knuckles along the stock of its tail (WhaleModel.relief).
        for k in range(7):
            discs(img, (72.6 + k * 3.2) * per, 0, 13, [(1.0, D[1], 5, 0), (0.86, D[3], 0, 0), (0.5, D[4], -3, 0)], 1.1)
        for cz, cv, c in ((2.6, 0.44, 13), (3.0, 0.57, 11), (6.0, 0.36, 9), (13.0, 0.33, 8), (11.0, 0.68, 9), (33, 0.2, 9), (41, 0.83, 10), (58, 0.27, 7), (64, 0.75, 8), (88, 0.12, 9)):
            barnacles(img, r, cz * per, cv * BODY, c, 15, D, P)
    else:
        # Wrinkled like a dried plum behind the head: short folds along it, each a dark crease with a lit lip.
        field = n.many(BODY, W, 8, 15, 2) * 9
        here = (z > 33 + (n.at(BODY, W, 30, 14) - 0.5) * 5) & (z < 104) & (n.many(BODY, W, 34, 26, 2) > 0.45)
        edge = field - np.floor(field)
        slope = np.abs(np.roll(field, -1, 0) - field) + np.abs(np.roll(field, -1, 1) - field) + 1e-6
        # (Only what runs along the body: no rings.)
        here &= np.abs(np.roll(field, -4, 0) - np.roll(field, 4, 0)) > 2.2 * np.abs(np.roll(field, -4, 1) - np.roll(field, 4, 1))
        img[here & (edge / slope < 7.0)] = D[4]
        img[here & (edge / slope < 3.6)] = D[1]
        wave = n.at(BODY, W, 40, 20)
        lip = (abs(turn - 0.5) < 0.17) & (abs(turn - 0.5) > 0.132 - (wave - 0.5) * 0.05) & (z > 3) & (z < 32 + (wave - 0.5) * 6)
        img[lip] = P[1]
        img[shed(lip, 4)] = P[2]
        img[shed(lip, 9)] = P[3]
        patch = (low > 0.78 + (n.many(BODY, W, 24, 12) - 0.5) * 0.7) & (z > 58 + (wave - 0.5) * 9) & (z < 84 + (wave - 0.5) * 12)
        img[patch] = P[0]
        img[shed(patch, 5)] = P[1]
        for s in (1, -1):
            f = lambda v: (v * s) % 1.0 * BODY
            ez, ey = 35.6 * per, f(0.305)
            discs(img, ez, ey, 19, [(1.0, D[1], 0, 0), (0.85, D[4], 0, 0), (0.7, D[2], 0, 0), (0.5, rgb("#07080c"), 0, 0)], 1.35)
            discs(img, ez - 4, ey - 4 * s, 3.2, [(1.0, P[3], 0, 0)])
            stroke(img, [(ez - 28, ey - 14 * s), (ez, ey - 20 * s), (ez + 30, ey - 11 * s)], D[0], 4, True)
            way = [(3 * per, 0.365 * s * BODY), (20 * per, 0.372 * s * BODY), (32 * per, 0.352 * s * BODY)]
            stroke(img, way, D[0], 8)
            # Its teeth show in the slit.
            for k in range(20):
                discs(img, (4.5 + k * 1.3) * per, f(0.368), 3, [(1.0, P[3], 0, 0)])
        # Its one blowhole is on the left of the brow.
        blow = [(1.6 * per, 0.957 * BODY), (3.4 * per, 0.95 * BODY), (5.4 * per, 0.938 * BODY)]
        stroke(img, blow, D[4], 24, True)
        stroke(img, blow, rgb("#07080c"), 11, True)
        # Rings of the squids' suckers and long scratches on the head.
        for k in range(15):
            a, b, q = r.uniform(2, 27) * per, r.uniform(-0.3, 0.3) * BODY, r.uniform(6, 13)
            under = img.copy()
            discs(img, a, b, q, [(1.0, D[4], 0, 0)])
            yy, xx = np.mgrid[int(b - q - 1):int(b + q + 2), int(a - q - 1):int(a + q + 2)]
            m = (np.hypot(xx - a, yy - b) <= q - 3) & (xx >= 0) & (xx < W)
            img[yy[m] % BODY, xx[m]] = under[yy[m] % BODY, xx[m]]
        for k in range(9):
            discs(img, (83.5 + k * 2.5) * per, 0, 14, [(1.0, D[1], 5, 0), (0.86, D[3], 0, 0), (0.5, D[4], -3, 0)], 1.0)
    for a, v, q in knobs(kind):
        x, y, q = a * per, v * BODY, q * 11
        discs(img, x, y, q * 1.45, [(1.0, D[1], 0, 0)])
        discs(img, x, y, q * 1.1, [(1.0, D[3], 0, 0), (0.72, D[4], -1, -1), (0.32, D[5], -2, -2)])
    # Old scars, and the rakes of teeth, four side by side.
    for k in range(22 if kind == "sperm" else 11):
        a, b = r.uniform(36 if kind == "sperm" else 26, 88) * per, r.uniform(-0.27, 0.27) * BODY
        l, w = r.uniform(30, 130), r.uniform(-0.6, 0.6)
        stroke(img, [(a, b), (a + l * 0.5, b + l * w * 0.35), (a + l, b + l * w)], D[5] if k % 4 == 0 else D[4], r.uniform(3, 6), True)
    for k in range(4):
        a, b, w = r.uniform(40, 84) * per, r.uniform(0.07, 0.24) * BODY * (1 if k % 2 else -1), r.uniform(-0.5, 0.5)
        for j in range(4):
            stroke(img, [(a + j * 4, b + j * 9), (a + 40 + j * 4, b + j * 9 + 40 * w)], D[4], 3.4, True)

    def strip(what):
        a = np.arange(SW)[None, :] / (SW - 1)
        b = np.arange(SH)[:, None] / (SH - 1)
        cloud, spots = n.many(SH, SW, 9, 4, 3), n.many(SH, SW, 40, 14, 2)
        dusk = mottled(n, SH, SW, 6, 3, dark)
        if kind == "sperm":
            for g in range(5):
                m = abs(b - 0.2 - g * 0.16 - (cloud - 0.5) * 0.1) < 0.012
                dusk[m & (a > 0.1) & (a < 0.86)] = D[1]
            return dusk
        ragged = (cloud - 0.5) * 0.7 + (spots - 0.5) * 0.3
        if what == "flipper_up":
            m = (a + ragged < 0.26) | (spots > 0.74) | ((b > 0.9 + ragged * 0.2) & (a < 0.7))
        elif what == "flipper_low":
            m = (spots > 0.8) | (b > 0.96)
        elif what == "fluke_up":
            return dusk
        else:
            m = (b > 0.84 + ragged * 0.3) | (b < 0.07) | (a + ragged * 0.4 < 0.13) | (a > 0.94) | (spots > 0.76)
        light = np.where((n.many(SH, SW, 14, 6, 2) > 0.56)[..., None], P[2], P[3])
        out = np.where(m[..., None], dusk, light)
        rim = ~m & ~shed(~m, 3)
        out[rim] = P[1]
        # The bones show through as faint long shadows.
        if "flipper" in what:
            for g in (0.3, 0.5, 0.7):
                line = (abs(b - g - np.sin(a * 5) * 0.03) < 0.014) & (a > 0.3) & (a < 0.9) & ~m
                out[line] = P[1]
        return out

    pics = [strip(k) for k in ("flipper_up", "flipper_low", "fluke_up", "fluke_low")]
    if kind == "humpback":
        for p, cz, cy, c in ((pics[0], 480, 24, 9), (pics[1], 470, 22, 8), (pics[3], 490, 40, 7), (pics[2], 485, 40, 6)):
            for k in range(c):
                x, y, q = int(cz + r.normal(0, 13)), int(cy + r.normal(0, 8)), int(r.integers(3, 6))
                yy, xx = np.mgrid[max(y - q, 0):min(y + q, SH), max(x - q, 0):min(x + q, SW)]
                h = np.hypot(yy - y, xx - x)
                p[yy, xx] = np.where((h < q * 0.35)[..., None], D[1], np.where((h < q * 0.75)[..., None], P[2], np.where((h < q)[..., None], D[1], p[yy, xx])))
    img = np.concatenate([img, np.concatenate(pics[:2], 1), np.concatenate(pics[2:], 1)])
    Image.fromarray(img.clip(0, 255).astype(np.uint8)).quantize(16, dither=Image.Dither.NONE).save(os.path.join(OUT, f"whale_{kind}.png"), optimize=True)


for kind in KINDS:
    paint(kind)
