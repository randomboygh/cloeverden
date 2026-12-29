"""The trophies of the hunt on the collection's cards (docs/systems/cards.md): horns, tusks, claws, a plume, a slough, each a relief of
model.py. What comes in pairs is drawn once and mirrored about the middle of the picture."""
import math
import numpy as np
from model import (H, W, SIZE, Spine, Thing, area, away, curve, disc, dome, ease, edt, grow, mix, noise, steps, table, xx, yy)

BONE = ['#6b5238', '#a3845a', '#d8bf92', '#f1e2c0', '#fff6e0']
IVORY = ['#8a6238', '#c49a62', '#ead2a4', '#fbf0d6', '#fffaf0']
MID = W / 2


def both(pts):
    """The points as they are and mirrored."""
    p = np.asarray(pts, float)
    return p, p * (-1, 1) + (W, 0)


def horn(f, pts, wide, col, high=12.0, base=6.0, rings=0, deep=.12, ridge=0.0, shade=.3):
    """A horn or a tine along `pts`, `wide` a function of the way along it, `col` one of (the way along, the spine)."""
    s = Spine(np.asarray(pts, float), 30)
    on, h = s.tube(wide)
    r = np.zeros(SIZE)
    if rings:
        r = np.abs(((s.s * rings + .10 * np.cos(s.d * .2)) % 1) - .5) * 2
    f.put(on, col(s.s, s), h * high + ridge * (1 - r) * (s.s < .86), base, .6, .8, shade=shade)
    if rings:
        f.light(on & (r > .78) & (s.s < .86), -deep)
    return s, on


def pate(f, w, h, y, seed=3):
    """The piece of the skull a pair stands on."""
    m = area(curve([(MID - w, y - h * .2), (MID - w * .55, y - h * .8), (MID + w * .55, y - h * .8), (MID + w, y - h * .2),
        (MID + w * .62, y + h * .62), (MID, y + h), (MID - w * .62, y + h * .62)], 10, True))
    f.put(m, steps(BONE, .42 + noise(5, seed) * .4), dome(m, h * .7, 13), 5, .6, 1, shade=.3)
    seam = curve([(MID + math.sin(i * 1.9) * 2.2, y - h * .8 + i * h * .18) for i in range(10)], 5)
    f.light(m & (away(seam) < .8), -.24)
    f.tint(m & (noise(4, seed + 5) > .74), '#7d6142', .35)


def antler(f, beam, tines, thick, col):
    """A pair of antlers: `beam` the points of the right one, `tines` [where on it, the tip's place, how thick]."""
    for side in (0, 1):
        line = both(beam)[side]
        s = Spine(line, 30)
        for at, tip, w in tines:
            root = s.on(at)
            end = both([tip])[side][0]
            mid = (root + end) / 2 + (0, (abs(end[0] - root[0])) * .22)
            horn(f, [root, mid, end], lambda t, w=w: w * (1 - .82 * t ** 1.3), col, 9, 6)
        horn(f, line, thick, col, 13, 8)
        x, y = line[0]
        burr = disc(x, y, 8.6, 5.2)
        f.put(burr, steps(BONE, .30 + noise(2, 4) * .4), dome(burr, 4, 7) + noise(2, 9) * 3, 15, .7, .5, shade=.3)


def horny(ramp, seed, grooves=5.0):
    """The colour of an antler: dark and grooved at its foot, pale at its tips."""
    return lambda t, s: steps(ramp, .16 + .72 * t ** 1.5 + (noise(4, seed) - .5) * .22 - .10 * (np.abs(((s.d / grooves) % 1) - .5) < .13))


def stag_antlers():
    f = Thing()
    col = horny(['#3e281a', '#6b4629', '#946a3e', '#c8a06a', '#f4e4c0'], 5)
    pate(f, 20, 19, 186)
    antler(f, [(103, 172), (116, 146), (142, 112), (150, 72), (134, 34)],
        [(.13, (134, 134), 5.0), (.30, (168, 112), 4.8), (.62, (174, 62), 4.6), (.80, (160, 26), 4.2), (.86, (112, 30), 4.0)],
        table((0, 7.4), (.5, 6.2), (.85, 4.4), (1, .8)), col)
    return f


def moose_antlers():
    f = Thing()
    ramp = ['#4a3322', '#7a5836', '#a88252', '#d2b07c', '#f6e8c8']
    pate(f, 19, 17, 176)
    for side in (0, 1):
        stem = both([(102, 164), (114, 154), (128, 140)])[side]
        horn(f, stem, lambda t: 8.4 + 2 * t, horny(ramp, 3), 12, 8)
        palm = both([(116, 148), (126, 118), (128, 84), (140, 60), (158, 56), (168, 78), (168, 106), (158, 130), (138, 150)])[side]
        tines = [((132, 78), (116, 44)), ((142, 64), (134, 24)), ((156, 60), (156, 20)), ((164, 72), (177, 38)), ((166, 92), (182, 72)),
            ((164, 112), (182, 104)), ((150, 136), (174, 136))]
        for a, b in tines:
            a, b = both([a, b])[side]
            horn(f, [a, (a + b) / 2 + (0, 3), b], lambda t: 6.6 * (1 - .84 * t ** 1.4), lambda t, s: steps(ramp, .5 + .5 * t), 8, 5)
        m = area(curve(palm, 12, True))
        foot = both([(112, 156)])[side][0]
        r = np.hypot(xx - foot[0], yy - foot[1])
        a = np.arctan2(yy - foot[1], xx - foot[0])
        f.put(m, steps(ramp, .22 + .55 * r / 110 + (noise(6, 8) - .5) * .25), dome(m, 9, 9) - np.minimum(edt(m), 16) * .22, 7, .7, 1.0, shade=.3)
        f.light(m & (np.abs(((a * 7 + noise(12, 6) * 1.6) % 1) - .5) < .07) & (edt(m) > 4), -.13)
    return f


def ibex_horns():
    f = Thing()
    ramp = ['#3a2c24', '#5c4636', '#846850', '#a98d6e', '#cdb693']
    pate(f, 19, 18, 184)
    col = lambda t, s: steps(ramp, .62 - .42 * t + (noise(4, 6) - .5) * .25)
    for side in (0, 1):
        line = both([(103, 172), (114, 128), (140, 78), (164, 56), (180, 66)])[side]
        s, on = horn(f, line, table((0, 12.5), (.35, 11), (.75, 6.6), (1, 1.2)), col, 15, 7, 13, .20, 5.0)
    return f


def gazelle_horns():
    f = Thing()
    ramp = ['#17141a', '#2c2628', '#4a403c', '#6e6054', '#a39078']
    pate(f, 17, 17, 188)
    for side in (0, 1):
        line = both([(101, 176), (112, 146), (136, 108), (134, 66), (118, 26)])[side]
        horn(f, line, table((0, 8.4), (.4, 7.4), (.8, 4.2), (1, .8)), lambda t, s: steps(ramp, .55 - .35 * t + (noise(3, 6) - .5) * .2), 13, 7, 17, .20, 3.4)
    return f


def yak_horns():
    f = Thing()
    ramp = ['#5a4c44', '#8a7a6a', '#4a3e3c', '#2a2428', '#1c181e']
    for side in (0, 1):
        line = both([(108, 142), (144, 146), (170, 116), (164, 72), (142, 40)])[side]
        horn(f, line, table((0, 14), (.3, 12.6), (.7, 8), (1, 1.2)), lambda t, s: steps(ramp, .08 + .9 * t), 16, 6, 0)
    # The shag of its brow, long over the bone.
    pate(f, 26, 24, 144)
    g = np.random.default_rng(5)
    for i in range(80):
        u = i / 79
        x = MID + g.uniform(-30, 30)
        y = 122 + 26 * u + g.uniform(-3, 3)
        long = g.uniform(30, 52) * (1 - .3 * abs(x - MID) / 30)
        end = (x + (x - MID) * .22 + g.uniform(-5, 5), y + long)
        s = Spine([(x, y), (x + g.uniform(-4, 4), y + long * .5), end], 8)
        on, h = s.tube(lambda t: 2.7 * (1 - .85 * t))
        f.put(on, steps(['#241a1a', '#3c2a24', '#5e4232', '#7e5c40'], g.uniform(.1, .8) + .15 * s.s), h * 4, 14, .5, .6, shade=.2)
    return f


def fang(f, line, wide, root, ramp=IVORY, cracks=2, seed=1):
    """A tooth or a claw: its root up to `root` of its way."""
    def col(t, s):
        c = steps(ramp, .55 + .42 * ease(root, 1, t) + (noise(6, seed) - .5) * .12)
        return mix(c, steps(['#7a5a38', '#b08c5c', '#d2b484'], .4 + noise(4, seed + 1) * .5), ease(root + .05, root - .05, t))
    s, on = horn(f, line, wide, col, 18, 5)
    f.light(on & (np.abs(s.s - root) < .012), -.20)
    for i in range(cracks):
        q = np.linspace(.08 + i * .12, .5 + i * .16, 9)
        l = s.on(q, (i * 2 - 1) * 3.4 + np.random.default_rng(seed + i).uniform(-.9, .9, 9))
        f.light(on & (away(l) < .7), -.20)
    w = wide(s.s)
    f.light(on & (np.abs(s.d + w * .42) < 1.6) & (s.s > root + .03) & (s.s < .92), .24)
    return s, on


def boar_tusks():
    f = Thing()
    w = table((0, 11), (.35, 11.5), (.75, 7), (1, 1))
    fang(f, [(150, 184), (164, 128), (136, 78), (98, 62)], w, .30, seed=4)
    fang(f, [(34, 172), (22, 112), (50, 60), (92, 40)], w, .30, seed=8)
    # Tied with a cord where they cross their hunter's belt.
    for x0, y0, x1, y1 in ((14, 150, 172, 160), (14, 157, 172, 167)):
        s = Spine([(x0, y0), (92, y0 + 16), (x1, y1)], 24)
        on, h = s.tube(3.4)
        tw = np.abs(((s.s * 26 + s.d * .12) % 1) - .5)
        f.put(on, steps(['#5a3a20', '#9a6a3a', '#cf9d62'], .3 + tw), h * 4 + tw * 2, 24, .5, .6, shade=.35)
    return f


def bear_claw():
    f = Thing()
    dark = ['#241a18', '#43302a', '#6b4e3e', '#9c7a5c', '#dcc29c']
    s, on = fang(f, [(52, 60), (92, 58), (130, 92), (132, 150), (104, 190)], table((0, 20), (.3, 21), (.7, 12), (1, 1.2)), .10, dark, 3, 3)
    f.light(on & (np.abs(((s.d / 5.0) % 1) - .5) > .44) & (s.s > .14), -.08)
    # The fur at its root.
    g = np.random.default_rng(2)
    for i in range(70):
        a = np.array([g.uniform(38, 72), g.uniform(32, 88)])
        d = np.array([-g.uniform(8, 24), g.uniform(-14, 14)]) if i % 3 else np.array([g.uniform(8, 20), g.uniform(-6, 8)])
        q = Spine([a, a + d * .5 + (0, 2), a + d], 8)
        m, h = q.tube(lambda t: 2.5 * (1 - .85 * t))
        f.put(m, steps(['#2c1c16', '#4c3022', '#744a30', '#9a6a44'], g.random()), h * 3, 22, .5, .6, shade=.18)
    return f


def wolf_fang():
    f = Thing()
    fang(f, [(66, 32), (62, 84), (82, 140), (124, 186)], table((0, 11), (.25, 18), (.45, 19), (.75, 11), (1, 1)), .46, seed=6)
    return f


def crocodile_skull():
    """Seen from above: the long snout with its teeth, the eyes, the holes behind them."""
    f = Thing()
    g = np.random.default_rng(4)
    edge = table((14, 0), (17, 9), (24, 16), (34, 18), (50, 13), (72, 19), (100, 20), (128, 27), (152, 38), (178, 43), (192, 40), (201, 27), (206, 0))
    for side in (-1, 1):
        for i, y in enumerate(np.linspace(26, 142, 13)):
            x = MID + side * (edge(y) - 2)
            long = g.uniform(8, 12) + (5 if i in (2, 6) else 0)
            horn(f, [(x, y), (x + side * long * .6, y + 1), (x + side * long, y - 3)], lambda t: 4.0 * (1 - .8 * t), lambda t, s: steps(IVORY, .5 + .5 * t), 5, 3)
    ys = np.linspace(14, 206, 90)
    out = np.vstack([np.stack([MID + edge(ys), ys], 1), np.stack([MID - edge(ys), ys], 1)[::-1]])
    m = area(out)
    knobs = noise(4, 7) * .7 + noise(2, 8) * .3
    mid = np.exp(-((xx - MID) / 9) ** 2) * 4
    f.put(m, steps(BONE, .34 + knobs * .38 + .10 * (np.abs(xx - MID) < 5)), dome(m, 13, 14) + knobs * 5 + mid, 7, .8, .9, shade=.35)
    holes = [(MID, 36, 6, 5)] + [q for s in (-1, 1) for q in ((MID + s * 15, 146, 9, 12.5), (MID + s * 14, 180, 7.5, 9))]
    for x, y, a, b in holes:
        r = disc(x, y, a + 2.6, b + 2.6)
        f.put(r, steps(BONE, .62 + noise(3, 5) * .2), dome(r, 4, 5), 20, .6)
        q = disc(x, y, a, b)
        f.put(q, '#2e2018', -np.minimum(edt(q), 5), 20, .6)
    seam = curve([(MID + math.sin(i * 2.1) * 1.6, 52 + i * 8) for i in range(12)], 5)
    f.light(m & (away(seam) < .8), -.22)
    return f


def lion_mane():
    """A lock of the mane, bound with a cord."""
    f = Thing()
    g = np.random.default_rng(9)
    ramp = ['#4a2412', '#8a4a1c', '#c47a2c', '#eaae50', '#ffdc8c']
    for i in range(150):
        # Full below the cord, all of it drawn together to a tip that curls aside.
        u = g.uniform(-1, 1)
        full = 33 * (1 - .2 * (i / 150))
        end, astray, turn = g.uniform(.6, 1), g.uniform(-15, 15), g.uniform(-.5, .5)
        way = lambda t: np.array([MID + 4 + u * (13 + (full - 13) * math.sin(math.pi * min(1, t * 1.12)) ** .8) * (1 - t ** 3) + 26 * t * math.sin(t * 6.0 + .4 + turn) + astray * t ** 3, 48 + 154 * t])
        s = Spine([way(t * end) for t in (0, .2, .4, .6, .8, 1)], 8)
        on, h = s.tube(lambda t: 1.2 + 2.6 * np.sin(np.pi * np.clip(t, 0, 1)) ** .7 * (t < .995))
        dark = g.uniform(0, .5) if i < 60 else g.uniform(.3, .95)
        f.put(on, steps(ramp, dark + .12 * np.sin(s.s * 9 + i)), h * 4, 4 + i * .08, .5, .7, shade=.13, reach=2)
    for i in range(24):
        u = g.uniform(-1, 1)
        s = Spine([(MID + u * 10, 50), (MID + u * 16, 34), (MID + u * 24, 16 + g.uniform(0, 8))], 8)
        on, h = s.tube(lambda t: 2.4 * (1 - .7 * t))
        f.put(on, steps(ramp, g.uniform(.1, .7)), h * 3, 10, .5, .7, shade=.15, reach=2)
    for y in (43, 49.5, 56):
        s = Spine([(MID - 17, y - 2), (MID, y + 2.5), (MID + 17, y - 2)], 16)
        on, h = s.tube(3.5)
        tw = np.abs(((s.s * 9 + s.d * .12) % 1) - .5)
        f.put(on, steps(['#6e2a22', '#a8443a', '#de8068'], .25 + tw), h * 4 + tw * 2, 20, .5, .7, shade=.3)
    return f


def ostrich_plume():
    """A white plume, its tip hanging over, every barb curling."""
    f = Thing()
    s = Spine([(56, 206), (62, 150), (80, 88), (118, 48), (154, 66), (150, 98)], 30)
    g = np.random.default_rng(6)
    ramp = ['#a9a3b8', '#cfcadb', '#efeaf0', '#ffffff']
    for i in range(190):
        t = .16 + .84 * (i / 189)
        a = s.on(t)
        d = s.on(min(t + .02, 1)) - s.on(max(t - .02, 0))
        d = d / max(np.hypot(*d), 1e-6)
        side = 1 if i % 2 else -1
        o = np.array([-d[1], d[0]]) * side
        long = 31 * math.sin(math.pi * min(1, .12 + .88 * (1 - (t - .16) / .84) ** .75)) + 8
        long *= g.uniform(.78, 1.1)
        q = Spine([a, a + o * long * .5 + d * long * .30, a + o * long * .86 + d * long * .28, a + o * long + d * long * .02 + (0, 5)], 8)
        on, h = q.tube(lambda v: 2.7 * (1 - .55 * v))
        f.put(on, steps(ramp, g.uniform(.25, 1) - .25 * (1 - q.s)), h * 3, 4 + g.uniform(0, 3), .5, .7, shade=.13, reach=2)
    on, h = s.tube(lambda t: 2.7 - 2.0 * t)
    f.put(on, steps(['#f4e8d0', '#d8c4a0', '#b8a284'], s.s), h * 3, 11, .6, shade=.22)
    return f


def eagle_feather():
    f = Thing()
    s = Spine([(48, 200), (72, 150), (100, 92), (128, 22)], 40)
    k = s.s
    wl = table((0, 0), (.15, .4), (.22, 11), (.40, 21), (.62, 25), (.84, 20), (.95, 11), (1, 1))
    wr = table((0, 0), (.15, .4), (.22, 8), (.40, 14), (.62, 16), (.84, 14), (.95, 8), (1, 1))
    side = s.d < 0
    slant = k * s.long - np.abs(s.d) * .95
    q = np.clip(slant / s.long + .06, 0, 1)
    w = np.where(side, wl(q), wr(q))
    gap = np.zeros(SIZE, bool)
    for a, b, l in ((.52, 3.0, True), (.74, 2.8, False), (.36, 2.4, False)):
        gap |= (side == l) & (np.abs(slant - a * s.long) < b * (np.abs(s.d) / 20)) & (np.abs(s.d) > 5)
    m = (np.abs(s.d) < w) & (k > .15) & ~gap & (s.over < 1)
    t = slant / s.long
    c = steps(['#efe6d2', '#dccbaa', '#a47a4a', '#6a4426', '#452a1a', '#38211a'], ease(.12, .78, t + (noise(5, 3) - .5) * .16))
    mottle = (noise(7, 5) > .60) & (t < .55)
    c = np.where(mottle[..., None], mix(c, '#5e3c22', .6), c)
    c = np.where((t > .90)[..., None], mix(c, '#c8964e', .45), c)
    fine = np.abs(((slant / 2.6) % 1) - .5)
    f.put(m, c, 6 * np.sqrt(np.clip(1 - (np.abs(s.d) / np.maximum(w, 1)) ** 2, 0, 1)) + ease(.5, .1, fine) * .8 + np.abs(s.d) * .25, 2, .7, .5)
    f.light(m & (fine > .40), -.10)
    on, h = s.tube(lambda v: np.where(v < .97, 2.9 - 2.2 * v, 0))
    f.put(on, steps(['#f2e8d0', '#d9c39a', '#8a6844'], k), h * 3, 8, .6, shade=.25)
    return f


def viper_slough():
    """The skin a viper has left: thin and pale, the zigzag still on its back."""
    f = Thing()
    s = Spine([(26, 184), (70, 196), (112, 172), (92, 138), (50, 122), (54, 86), (104, 84), (142, 64), (130, 30), (94, 26)], 26)
    w = table((0, 1.5), (.12, 6), (.4, 11), (.75, 11), (.90, 8), (.95, 10), (1, 6))
    on, h = s.tube(w)
    long = s.s * s.long
    zig = np.abs(s.d - 4.2 * (np.abs(((long / 17) % 1) - .5) * 4 - 1))
    c = steps(['#b7a684', '#d9caa6', '#efe4c6', '#fbf5e2'], .45 + .4 * h + (noise(6, 4) - .5) * .25)
    c = mix(c, '#5e4a3a', (zig < 3.3) * .72 * (s.s < .93))
    scale = np.maximum(np.abs((((long + s.d * 1.0) / 4.4) % 1) - .5), np.abs((((long - s.d * 1.0) / 4.4) % 1) - .5))
    f.put(on, c, h * 10 + (scale < .38) * .9, 4, .6, .7, shade=.3)
    f.light(on & (scale > .44), -.10)
    x, y = s.on(.975)
    for d in (-4.6, 4.6):
        q = disc(*s.on(.965, d), 2.0)
        f.put(q, '#6a5644', dome(q, 2, 2), 14, .5)
    # Where it has torn.
    for a, d in ((.33, 7), (.58, -8), (.71, 8)):
        q = disc(*s.on(a, d), 3.4, 2.0, a * 300)
        f.light(on & q, -.30)
    return f


ALL = {'stag_antlers': stag_antlers, 'moose_antlers': moose_antlers, 'ibex_horns': ibex_horns, 'gazelle_horns': gazelle_horns, 'yak_horns': yak_horns,
    'boar_tusks': boar_tusks, 'bear_claw': bear_claw, 'wolf_fang': wolf_fang, 'crocodile_skull': crocodile_skull, 'lion_mane': lion_mane,
    'ostrich_plume': ostrich_plume, 'eagle_feather': eagle_feather, 'viper_slough': viper_slough}
