"""The trees' bark maps, drawn at the size they are seen at. tree_volume.gdshader lays 64, 32 or 16 cells round a tube
(round_bark), a cell a screen pixel, so a map drawn once and read at each of them lost its thin cracks by chance: here a
species has all three side by side (WIDE = 64 + 32 + 16 columns, the shader's BARK_WIDE), 128 rows up. A texel is a
step of the relief: 0 a crack, 1 and 2 its sides, 3 the plate, 4 a plate's lit edge. About 18 px of a thick trunk are
seen, so a mark comes again every 5 px or so."""
import math, random
import numpy as np
N = 128
WIDE = 112
def three(f): return np.concatenate([f(w) for w in (64, 32, 16)], 1)
def furrow(seed, period, amp, waves, wide=2, gap=-.75, tones=(3, 3, 3, 2), cross=0, soft=False, seg=26):
    def f(w):
        rng = random.Random(seed * 100 + w); m = max(2, round(w / period)); rel = np.full((N, w), 3); at = []
        for i in range(m):
            ph, p2 = rng.uniform(0, 6.28), rng.uniform(0, 6.28); k = rng.choice(waves); a = amp * rng.uniform(.7, 1.2) * (1 if i % 2 else -1)
            at.append([w * (i + .5) / m + a * math.sin(math.tau * k * y / N + ph) + .5 * math.sin(math.tau * 7 * y / N + p2) for y in range(N)])
        for i in range(m):                                  # each ridge's own tone, changing up it
            y = rng.randrange(N); end = y + N
            while y < end:
                L = rng.randint(seg // 2, seg); tone = rng.choice(tones)
                for q in range(y, min(end, y + L)):
                    a, b = at[i][q % N], at[(i + 1) % m][q % N] + (w if i == m - 1 else 0)
                    for x in range(int(round(a)), int(round(b))): rel[q % N, x % w] = tone
                    if q == min(end, y + L) - 1 and cross:
                        for x in range(int(round(a)), int(round(b))): rel[q % N, x % w] = 1
                y += L
        for i in range(m):
            ph = rng.uniform(0, 6.28)
            for y in range(N):
                g = math.sin(math.tau * 2 * y / N + ph) + .4 * math.sin(math.tau * 5 * y / N + ph * 3)
                if g < gap: continue
                c = int(round(at[i][y])); wd = wide if g > gap + .5 else 1
                for q in range(wd): rel[y, (c + q) % w] = (1 if soft or wd == 1 else 0) if q == 0 else 1
                rel[y, (c + wd) % w] = 4
        return rel
    return f
def plates(seed, px, py, tall_jit=.3, low=.3, deep=True):
    def f(w):
        rng = random.Random(seed * 100 + w); nx = max(2, round(w / px)); rel = np.full((N, w), 3)
        for i in range(nx):                                 # columns of plates, each cut at its own heights
            x0 = round(w * i / nx); x1 = round(w * (i + 1) / nx); y = rng.randrange(N); end = y + N; ph = rng.uniform(0, 6.28)
            while y < end:
                L = int(py * rng.uniform(1 - tall_jit, 1 + tall_jit)); L = L if end - y - L > py * .5 else end - y; tone = 2 if rng.random() < low else 3
                for q in range(L):
                    o = int(round(1.0 * math.sin(math.tau * 3 * ((y + q) % N) / N + ph)))
                    for x in range(x0, x1 + 1):
                        v = tone
                        if x == x0: v = 0 if deep and 1 < q < L - 2 else 1
                        elif q == 0: v = 1 if x - x0 < 2 or not deep else 0
                        elif q == L - 1 or x == x0 + 1: v = 4 if tone == 3 else 3
                        if x < x1 or v == 0: rel[(y + q) % N, (x + o) % w] = v
                y += L
        return rel
    return f
def level(seed, per, L, tones, rings=0, foot=0, blisters=0, base=3):
    """A smooth skin with level dashes (`per` a round's cell), a lit edge under each; `rings` faint ones round it, a cracked
    `foot` this many rows high, `blisters` of resin."""
    def f(w):
        rng = random.Random(seed * 100 + w); rel = np.full((N, w), base)
        for i in range(rings):
            y = int((i + rng.uniform(.2, .8)) * N / rings); ph = rng.uniform(0, 6.28)
            for x in range(w):
                yy = int(y + 1.2 * math.sin(math.tau * 2 * x / w + ph)) % N
                if math.sin(math.tau * 2 * x / w + ph * 3) > -.6: rel[yy, x] = base - 1; rel[(yy + 1) % N, x] = base + 1
        for _ in range(int(w * per)):
            y, x, l = rng.randrange(1, N - 1), rng.randrange(w), min(rng.randint(*L), w // 3); c = [(x + q) % w for q in range(-1, l + 1)]
            if (rel[y - 1:y + 2][:, c] != base).any(): continue
            v = rng.choice(tones); rel[y, c[1:-1]] = v
            if v < base - 1 and l > 2: rel[y + 1, c[2:-1]] = base + 1
        for _ in range(int(w * blisters)):
            y, x = rng.randrange(1, N - 1), rng.randrange(w)
            if (rel[y - 1:y + 2, [x, (x + 1) % w]] == base).all(): rel[y, x] = rel[y, (x + 1) % w] = base + 1; rel[y - 1, x] = rel[y - 1, (x + 1) % w] = base - 2
        if foot:
            g = furrow(seed + 50, 5, 1.6, (2, 3, 4))(w)
            for x in range(w):
                h = int(foot * (1 + .35 * math.sin(math.tau * 2 * x / w) + .25 * math.sin(math.tau * 5 * x / w + 2))); rel[:h, x] = np.minimum(g[:h, x], base + 1)
        return rel
    return f
def birch(w):
    rng = random.Random(w); rel = np.full((N, w), 3)
    for _ in range(w // 6):                                 # a faint cream patch
        y, x, h, l = rng.randrange(N), rng.randrange(w), rng.randint(6, 14), rng.randint(3, 6)
        for q in range(h): rel[(y + q) % N, [(x + z) % w for z in range(l)]] = 4
    for _ in range(int(w * 3.0)):
        y, x, l = rng.randrange(12, N), rng.randrange(w), rng.choice((2, 3, 3, 4, 5, 6)); c = [(x + q) % w for q in range(-1, l + 1)]
        if (rel[max(0, y - 2):y + 3][:, c] < 3).any(): continue
        rel[y, c[1:-1]] = rng.choice((0, 1, 1, 2));
    for i in range(max(3, w // 4)):                         # a fold where a bough was: a drooping moustache, an eye under it
        y, x, a = 22 + int((i + rng.uniform(.1, .9)) * 100 / max(3, w // 4)), rng.randrange(w), rng.randint(3, 5) if w > 16 else 3
        for q in range(-a, a + 1):
            yy = (y - abs(q) // 2) % N; c = (x + q) % w; rel[yy, c] = 0
            if abs(q) < a - 1: rel[(yy - 1) % N, c] = 0 if abs(q) < 2 else 1
            rel[(yy + 1) % N, c] = 4
    for x in range(w):
        h = 9 + 4 * math.sin(math.tau * 2 * x / w + 1) + 3 * math.sin(math.tau * round(w / 7) * x / w)
        for y in range(int(h)): rel[y, x] = (0 if x % 4 == 0 else (1 if (x + y // 3) % 4 else 2)) if y < h - 2 else (1 if x % 2 else 2)
    return rel
def dead(w):
    rng = random.Random(40 + w); rel = np.full((N, w), 3)
    for i in range(int(w / 2.4)):                                 # long grain, leaning round the trunk
        x = rng.uniform(0, w); y = rng.randrange(N); L = rng.randint(24, 70)
        for q in range(L):
            c = int(x + q * .10 + .7 * math.sin(q * .21 + i)); f = min(q, L - q)
            rel[(y + q) % N, c % w] = 0 if f > 9 else 1
            if f > 12 and i % 2: rel[(y + q) % N, (c + 1) % w] = 1; rel[(y + q) % N, (c + 2) % w] = 4
            elif f > 3: rel[(y + q) % N, (c + 1) % w] = 4
    for i in range(w // 5):
        x = rng.uniform(0, w); y = rng.randrange(N)
        for q in range(rng.randint(14, 34)):
            c = int(x + q * .10) % w
            if rel[(y + q) % N, c] == 3: rel[(y + q) % N, c] = 2
    return rel
def ceiba(w):
    rng = random.Random(60 + w); rel = np.full((N, w), 3)
    for i in range(7):
        y = int((i + rng.uniform(.2, .8)) * N / 7); ph = rng.uniform(0, 6.28)
        for x in range(w):
            if math.sin(math.tau * 2 * x / w + ph) > -.3: rel[int(y + 1.2 * math.sin(math.tau * 2 * x / w + ph)) % N, x] = 2
    for y in range(4, N, 9):                                # thorns: a lit cone, its shade under it
        for i in range(max(1, w // 8)):
            x = int((i + (y // 9 % 2) * .5 + rng.uniform(-.2, .2)) * w / max(1, w // 8)); yy = y + rng.randint(-2, 2)
            for a, b, v in ((0, 0, 4), (1, 0, 4), (0, 1, 4), (0, -1, 1), (1, -1, 0), (2, 0, 1), (2, -1, 1)): rel[(yy + b) % N, (x + a) % w] = v
    return rel
MAPS = {'oak': furrow(5, 5.4, 1.9, (2, 3, 3, 4), cross=1, seg=30), 'linden': furrow(11, 4.9, 2.0, (3, 4, 5), soft=True, gap=-.9, seg=40),
        'poplar': furrow(12, 5.8, 2.6, (3, 4), seg=40), 'willow': furrow(26, 6.0, 3.0, (3, 4, 5), seg=34), 'acacia': furrow(21, 5.2, 1.5, (2, 3, 4), cross=1, seg=22),
        'mangrove': furrow(25, 4.6, 1.2, (2, 3), soft=True, gap=-.4, seg=30),
        'maple': plates(13, 4.6, 15), 'red_maple': plates(14, 4.6, 14, low=.4), 'pine': plates(27, 5.4, 10, .35, .3), 'larch': plates(29, 4.8, 8, .35, .35),
        'spruce': plates(6, 4.4, 6, .4, .25), 'apple': plates(15, 5.0, 8, .45, .35, deep=False), 'pear': plates(16, 4.4, 7, .4, .3, deep=False), 'mahogany': plates(24, 5.0, 8, .35, .3),
        'cherry': level(18, 2.4, (3, 7), (0, 0, 1), rings=5, base=2), 'bird_cherry': level(19, 1.8, (2, 3), (1, 1, 2)), 'rowan': level(20, 1.6, (3, 5), (1, 2, 1), foot=9),
        'plum': level(17, 1.4, (2, 5), (1, 1, 0), foot=34), 'hevea': level(23, .9, (2, 4), (1, 2), rings=8), 'fir': level(28, .5, (2, 4), (1, 2), foot=14, blisters=.9),
        'birch': birch, 'deadwood': dead, 'ceiba': ceiba}
def of(key): return three(MAPS[key])
