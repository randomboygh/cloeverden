from PIL import Image
import numpy as np
from flight import S, W, H
DOT = ord('.')
def down(sc, weight, need=0.5):
    """The scene in letters: a pixel is the letter most of its rays hit (a small thing's letter weighs more)."""
    n = W
    L = sc.letter.reshape(n, S, n, S).transpose(0, 2, 1, 3).reshape(n, n, S * S)
    out = np.full((n, n), DOT, np.uint8); best = np.zeros((n, n)); cover = (L > 0).mean(-1); force = np.zeros((n, n), bool)
    for c in np.unique(L):
        if c == 0: continue
        k = weight.get(chr(c), 1.0); share = (L == c).mean(-1) * k
        up = share > best; best[up] = share[up]; out[up] = c
        if k > 1.4: force |= share >= 0.62
    out[(cover < need) & ~force] = DOT
    return out
def stamped(a, sc, dx=0):
    """The pixels put on by hand (eyes) that are in sight."""
    for q, c in sc.stamps:
        x, y, t = sc.at(q); i, j = int(np.floor(x)), int(np.floor(y))
        if not (0 <= i < W and 0 <= j < H) or a[j, i] == DOT: continue
        k = sc.depth[int(y * S), int(x * S)]
        if k > t + 1.3 * sc.size: continue
        a[j, i] = ord(c)
    return a
def neighbours(a):
    p = np.pad(a, 1, constant_values=DOT)
    return np.stack([p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]])
def clean(a, keep=b'eo'):
    """A lone pixel of a letter among others takes its neighbours'; a lone one sticking out goes."""
    for _ in range(2):
        q = neighbours(a); same = (q == a).sum(0); out = a.copy()
        for y, x in np.argwhere((a != DOT) & (same == 0)):
            if a[y, x] in keep: continue
            v = [c for c in q[:, y, x] if c != DOT and c not in keep]
            if not v: out[y, x] = DOT; continue
            c = max(set(v), key=v.count); 
            if v.count(c) >= 2: out[y, x] = c
        # a pixel joined to the bird by one side alone sticks out as a hair
        full = neighbours(out) != DOT
        for y, x in np.argwhere((out != DOT) & (full.sum(0) <= 1)):
            if out[y, x] not in keep: out[y, x] = DOT
        a = out
    return a
def outline(a, k='k'):
    p = np.pad(a, 1, constant_values=DOT); full = p != DOT
    e = np.zeros_like(full); e[1:] |= full[:-1]; e[:-1] |= full[1:]; e[:, 1:] |= full[:, :-1]; e[:, :-1] |= full[:, 1:]
    p[e & ~full] = ord(k); return p[1:-1, 1:-1]
SHADE = 0.8     # the game's sun lights a picture about a quarter up: its tones are laid so much darker
def tone(v, c):
    k = 1.0 if c in 'ke' else 0.9 if c in 'oO' else SHADE
    return [round(int(v[i:i+2], 16) * k) for i in (1, 3, 5)]
def picture(a, pal):
    im = np.zeros(a.shape + (4,), np.uint8)
    for c in np.unique(a):
        if c == DOT: continue
        im[a == c] = tone(pal[chr(c)], chr(c)) + [255]
    return Image.fromarray(im, 'RGBA')
