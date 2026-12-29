"""Paints the whales' skins (assets/whale_<kind>.png) that WhaleModel lays over their bodies.

python3 -I tools/art/whales/make_skins.py      (needs numpy and pillow)

A skin is 1024 by 640 points. Rows 0 to 383 are the body: x from the snout to the tail, y round it from the middle of the back over the right
side, the belly (the middle row) and the left side. Then four strips of 64 rows, x from the root to the tip, y from the fore edge to
the aft one: the flippers above and beneath, the flukes above and beneath.
"""
import os

import numpy as np
from PIL import Image

W, BODY, STRIP = 1024, 384, 64
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "..", "assets")
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 + 1 / 32.0
KINDS = {
    "humpback": (["#232e3d", "#303d50", "#405066", "#51657c", "#698094", "#8ea6b3"], ["#8fa6b0", "#b2c5cb", "#d2dfdf", "#eaf0ec"], 100.0),
    "sperm": (["#36363f", "#42424c", "#54545e", "#676772", "#7f7e87", "#a3a1a3"], ["#9b9794", "#b9b4ad", "#d2cdc4", "#e6e2da"], 112.0),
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


def toned(level, ramp):
    """`level` 0..1 to the colours of `ramp`, dithered between two of them."""
    h, w = level.shape
    d = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    i = np.clip(np.floor(np.clip(level, 0, 0.999) * (len(ramp) - 1) + d), 0, len(ramp) - 1).astype(int)
    return np.array([rgb(c) for c in ramp])[i]


def disc(img, z, y, r, col, rim=None, lit=None, stretch=1.0):
    """A knob, a barnacle, an eye: at point z, y (points of the picture)."""
    yy, xx = np.mgrid[int(y - r - 2):int(y + r + 3), int(z - r * stretch - 2):int(z + r * stretch + 3)]
    d = np.hypot((xx - z) / stretch, yy - y)
    ok = (xx >= 0) & (xx < W)
    for m, c in ((d <= r, rim if rim is not None else col), (d <= r - (1.4 if rim is not None else 0), col),
                 ((d <= r * 0.55) & (xx <= z) if lit is not None else d < -1, lit)):
        if c is not None:
            m = m & ok
            img[yy[m] % BODY, xx[m]] = c


def line(img, pts, col, wide=1):
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for t in np.linspace(0, 1, n * 2):
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            for k in range(wide):
                if 0 <= int(x) < W:
                    img[(int(y) + k) % BODY, int(x)] = col


def paint(kind):
    dark, pale, long = KINDS[kind]
    n = Noise(11 if kind == "humpback" else 23)
    r = np.random.default_rng(5)
    per = W / long
    z = np.arange(W)[None, :] / per
    turn = np.arange(BODY)[:, None] / BODY
    low = 1 - abs(turn - 0.5) * 2
    big = n.many(BODY, W, 9, 6)
    streak = n.many(BODY, W, 14, 48, 3)
    fine = n.many(BODY, W, 128, 64, 2)
    level = np.clip(0.36 + (big - 0.5) * 1.5 + (streak - 0.5) * 0.6 + (fine - 0.5) * 0.25, 0, 1) * 0.8
    img = toned(level, dark)
    D = [rgb(c) for c in dark]
    P = [rgb(c) for c in pale]
    black = rgb("#0d1118")
    if kind == "humpback":
        border = 0.69 + (n.many(BODY, W, 12, 6) - 0.5) * 0.2 + (n.many(BODY, W, 90, 40, 2) - 0.5) * 0.12
        border = border + 0.14 * np.clip((z - 50) / 8, 0, 1) + 0.5 * np.clip((z - 72) / 8, 0, 1)
        belly = low > border
        white = toned(np.clip(0.75 + (n.many(BODY, W, 20, 16) - 0.5) * 1.3, 0, 1), pale)
        img = np.where(belly[..., None], white, img)
        # The folds of the throat: a dark line, its lit lip beside it, from the chin to the navel.
        for g in range(31):
            v = 0.5 + (g - 15) * 0.0176
            end = 57 - abs(g - 15) * 0.9
            start = 3 + abs(g - 15) * 0.28
            wave = n.at(1, W, 40, 1)[0]
            for x in range(int(start * per), int(end * per)):
                y = int(v * BODY + (wave[x] - 0.5) * 2.4)
                on = belly[y % BODY, x]
                img[y % BODY, x] = P[0] * 0.72 if on else D[0]
                img[(y + 1) % BODY, x] = P[0] if on else D[0]
                img[(y - 1) % BODY, x] = P[3] if on else D[3]
        # The mouth from the snout round to under the eye, and the eye in its folds.
        for s in (1, -1):
            f = lambda v: (v * s) % 1.0 * BODY
            way = [(per * a, f(b)) for a, b in ((0.5, 0.27), (5, 0.275), (10, 0.27), (15, 0.262), (18, 0.268), (20.5, 0.3), (22, 0.33))]
            line(img, way, black, 3)
            line(img, [(x, y + 3 * s) for x, y in way], D[4], 1)
            disc(img, 21.6 * per, f(0.262), 9, D[1], D[4], None, 1.5)
            disc(img, 21.6 * per, f(0.262), 6, black, D[0], None, 1.4)
            disc(img, 21.2 * per, f(0.257), 1.6, P[3])
            # Knobs along both jaws, each with a hair's dot.
            for a in range(9):
                for v, off in ((0.215, 0), (0.315, 1.1)):
                    disc(img, (2.6 + a * 2.0 + off) * per + r.uniform(-4, 4), f(v + r.uniform(-0.012, 0.012)), r.uniform(5, 7.5), D[3], D[0], D[5])
            line(img, [(19.5 * per, f(0.012)), (22.5 * per, f(0.026))], black, 5)
            line(img, [(19.5 * per, f(0.03)), (22.5 * per, f(0.044))], D[4], 2)
        for a in range(8):
            disc(img, (2.4 + a * 2.1) * per, r.uniform(-3, 3), r.uniform(5, 7), D[3], D[0], D[5])
        for c in range(9):
            cz, cv = (r.uniform(1, 9), r.uniform(0.36, 0.64)) if c < 5 else (r.uniform(12, 70), r.uniform(0.1, 0.4) * (1 if c % 2 else -1))
            for k in range(14):
                disc(img, cz * per + r.normal(0, 13), cv * BODY + r.normal(0, 9), r.uniform(2.2, 4), P[2], D[0], P[3])
    else:
        # Wrinkled like a dried plum behind the head.
        fold = np.sin((z * 2.4 + (n.many(BODY, W, 26, 14) - 0.5) * 16) * 2) * 0.5 + 0.5
        on = np.clip((z - 34) / 5, 0, 1) * np.clip((104 - z) / 6, 0, 1) * (n.many(BODY, W, 30, 20, 2) > 0.36)
        level = np.clip(level + (fold - 0.55) * 0.75 * on, 0, 1)
        img = toned(level, dark)
        lip = (abs(turn - 0.5) < 0.17) & (abs(turn - 0.5) > 0.135 - (n.at(BODY, W, 40, 20) - 0.5) * 0.04) & (z > 3) & (z < 33)
        img[lip] = toned(np.clip(n.many(BODY, W, 40, 20) + 0.3, 0, 1), pale)[lip]
        patch = (low > 0.8 + (n.many(BODY, W, 24, 12) - 0.5) * 0.6) & (z > 58) & (z < 84)
        img[patch] = toned(np.clip(n.many(BODY, W, 60, 30), 0, 1), pale[:3])[patch]
        for s in (1, -1):
            f = lambda v: (v * s) % 1.0 * BODY
            disc(img, 35.6 * per, f(0.31), 8, D[1], D[4], None, 1.5)
            disc(img, 35.6 * per, f(0.31), 5, black, D[0], None, 1.3)
            disc(img, 35.2 * per, f(0.305), 1.4, P[3])
            line(img, [(3 * per, f(0.365)), (20 * per, f(0.372)), (32 * per, f(0.352))], black, 3)
        # Its one blowhole is on the left of the brow.
        line(img, [(2 * per, 0.955 * BODY), (5 * per, 0.94 * BODY)], black, 6)
        # Rings of the squids' suckers and long scratches on the head.
        for k in range(26):
            a, b, q = r.uniform(1, 30), r.uniform(-0.3, 0.3) * BODY, r.uniform(4, 8)
            for t in np.linspace(0, 6.3, 60):
                x, y = int(a * per + np.cos(t) * q), int(b + np.sin(t) * q)
                if x >= 0 and r.random() < 0.8:
                    img[y % BODY, x] = D[5]
    # Old scars.
    for k in range(34 if kind == "sperm" else 20):
        a, b = r.uniform(4, 92) * per, r.uniform(-0.32, 0.32) * BODY
        l, w = r.uniform(20, 110), r.uniform(-0.7, 0.7)
        line(img, [(a, b), (a + l * 0.5, b + l * w * 0.4), (a + l, b + l * w)], D[5] if k % 3 else P[1], 1 + (k % 4 == 0))

    def strip(kind_of):
        a = np.arange(W)[None, :] / (W - 1)
        b = np.arange(STRIP)[:, None] / (STRIP - 1)
        cloud, spots = n.many(STRIP, W, 14, 3), n.many(STRIP, W, 70, 9, 2)
        dusk = toned(np.clip(0.3 + (cloud - 0.5) * 1.2 + (spots - 0.5) * 0.5, 0, 0.9), dark)
        light = toned(np.clip(0.8 + (cloud - 0.5) * 1.3, 0, 1), pale)
        if kind == "sperm":
            return dusk
        ragged = (cloud - 0.5) * 0.5 + (spots - 0.5) * 0.3
        if kind_of == "flipper_up":
            m = (a + ragged < 0.3) | (spots > 0.76)
        elif kind_of == "flipper_low":
            m = (spots > 0.82) | (b > 0.95)
        elif kind_of == "fluke_up":
            m = np.ones((STRIP, W), bool)
        else:
            m = (b > 0.86 + ragged * 0.3) | (b < 0.08) | (a + ragged * 0.4 < 0.13) | (a > 0.94) | (spots > 0.78)
        return np.where(m[..., None], dusk, light)

    img = np.concatenate([img] + [strip(k) for k in ("flipper_up", "flipper_low", "fluke_up", "fluke_low")])
    Image.fromarray(img.clip(0, 255).astype(np.uint8)).quantize(64, dither=Image.Dither.NONE).save(os.path.join(OUT, f"whale_{kind}.png"), optimize=True)


for kind in KINDS:
    paint(kind)
