"""The sizes added to the grown trees (2027-01, the user's picks 1A, 2A, 3A): two small trees between the shoot and the
young tree (`sapling`'s stages 2 and 3) and one great tree, 1.45 times the thick one (the looks' and the stumps' size 1.5,
the same for every variant: TreeLooks.twins). Written into volume.yaml as grow.py left it, its other looks untouched:
    python3 grow_sizes.py <repo> <species,...>        (before export_shade.py, order_crowns.py, crown_shade.py, tree_fit.gd)
"""
import sys, os
import numpy as np
import grow as G
E = G.E
import where
repo = os.path.abspath(sys.argv[1])
SHOOT = 17.0
def small(key, v, top, W, rf):
    s = E.SIZES[0]; old = G.MEASURES[key][s]; G.MEASURES[key][s] = [top, W, rf]
    G.OWN.update(H=top - 5, W=max(5, W - 3), r=rf / 1.3, step=.55)
    sp = G.spread; q = top / G.MEASURES[key][G.YOUNG][0]
    def spread(t, o, seed):
        o['gap'] *= .55 + .4 * q; return sp(t, o, seed)
    G.spread = spread; G.PINE[:] = [.15 + .45 * q, .3 + .55 * q]
    try: lk = G.look(key, s, v + 2, [])
    finally: G.MEASURES[key][s] = old; G.OWN.clear(); G.spread = sp; G.PINE[:] = [1.0, 1.0]
    if key in G.CONIFER: lk['core'] = []
    return lk
def ended(t, cards):
    """A whole crown on every side, which a tree so large shows (for the species without fill_shell: the oak, the birch):
    no sprays hanging apart from the rest, no bare ends: a bough or twig ends at its last spray or the last twig off it."""
    A = np.array([c[:3] for c in cards]); crowd = (np.linalg.norm(A[:, None] - A[None], axis=2) < 26).sum(1)
    while (crowd < 6).any() and (crowd >= 6).any():
        A = A[crowd >= 6]; crowd = (np.linalg.norm(A[:, None] - A[None], axis=2) < 26).sum(1)
    hold = list(A)                            # what a bough goes on to
    for g in (t.twigs, t.limbs):
        for l in reversed(list(g)):           # those off a bough come after it
            if l.kind != 'limb' and g is t.limbs: continue
            near = np.linalg.norm(l.P[:, None] - np.array(hold)[None], axis=2).min(1) < 9.0; k = int(np.nonzero(near)[0].max()) + 1 if near.any() else 0
            if k < 4: g.remove(l); continue
            l.L *= k / len(l.P); l.P = l.P[:k]; l.R = l.R[:k]; hold.append(l.P[0])
    kept = {tuple(a) for a in A}; cards = [c for c in cards if tuple(c[:3]) in kept]; rng = G.random.Random(5)
    for l in t.limbs:                         # a bough that ends by a twig, its sprays further on: a tuft at its end
        p = l.P[-1]
        if l.kind != 'limb' or min(np.linalg.norm(p - c[:3]) for c in cards) < 9: continue
        d = G.unit(p - l.P[-3]); side = G.unit(np.cross(d, G.UP))
        for w, u in ((0, 3), (-11, 1), (11, 1), (-6, 9), (7, -7)):
            cards.append([*(p + side * w + G.UP * u + d * 3), *G.unit(d * .5 + side * w * .05 + G.UP * .4), rng.randrange(8), cards[0][7]])
    return cards
def huge(key, v, f):
    """The thick tree's own growth set f times as large (its boughs bend as they did), with as many more sprays; a cone by its own rule."""
    s = 1.0; H, W, r = G.MEASURES[key][s]; sp = G.spread
    if key in G.CONIFER or key == 'pine':
        G.MEASURES[key][s] = [H * f, W * f, r * f ** .8]
        if key == 'spruce': G.OWN.update(H=186 * f, W=57 * f, r=8.6 * f ** .8)
        try: return G.look(key, s, v, TOPS)
        finally: G.MEASURES[key][s] = [H, W, r]; G.OWN.clear()
    def grown(t):
        if getattr(t, 'big', 0): return
        t.big = 1
        for l in t.limbs + t.twigs: l.P = l.P * f; l.R = l.R * f ** (.7 if l.R[0] > 1.5 else .3); l.r0 *= f ** .7; l.L *= f
        t.tips = [(p * f, q * f, w, b) for p, q, w, b in t.tips]
    def spread(t, o, seed):
        grown(t); o.update(max=int(o['max'] * f ** 2), out=o['out'] * f, low=o['low'] * f, cy=o['cy'] * f); cards = sp(t, o, seed)
        return cards if key in G.HABIT else ended(t, cards)
    G.spread = spread
    if key in G.HABIT:
        fs = G.fill_shell
        def fill(t, k, s_, o, cards, seed):
            G.MEASURES[key][s_] = [(H - 9) * f + 9, (W - 9) * f + 9, r * f]
            try: return fs(t, k, s_, o, cards, seed)
            finally: G.MEASURES[key][s_] = [H, W, r]
        G.fill_shell = fill
    try: return G.look(key, s, v, TOPS)
    finally:
        G.spread = sp
        if key in G.HABIT: G.fill_shell = fs
def palm_of(key, s, v, top, W, r):
    """A palm look of size `s` with its trunk's top, its leaves' length and its foot's radius set."""
    now = G.PALM_NOW[key]; old = now[s]; now[s] = (top, W, r)
    try: return G.look(key, s, v, TOPS)
    finally: now[s] = old
def sizes(key):
    """(the two small trees of each variant, the great tree)."""
    little = []
    if key in E.PALMS:
        G.PALM_NOW[key] = G.palm_now(key); top, W, r = G.PALM_NOW[key][E.YOUNG_PALM]
        for st, q in ((2, .45), (3, .72)):
            for v in range(E.YOUNG_VARIANTS):
                little.append(dict(palm_of(key, E.YOUNG_PALM, v, top * q, W * q ** .6, r * q ** .7), size=0.0, stage=st, variant=v))
        top, W, r = G.PALM_NOW[key][1.0]
        TOPS[:] = E.tops_of(repo, key); TOPS[-1] *= F ** .7
        return little, dict(palm_of(key, 1.0, 0, top * F, W * F ** .6, r * F ** .8), size=GREAT, variant=0)
    G.MEASURES[key] = G.measures(key)
    H, W, r = G.MEASURES[key][G.YOUNG]
    for st in (2, 3):
        top = SHOOT * (H / SHOOT) ** ((st - 1) / 3.0); q = top / H
        for v in range(E.YOUNG_VARIANTS):
            little.append(dict(small(key, v, top, W * q ** .85, max(1.1, r * q ** .8)), size=0.0, stage=st, variant=v))
    TOPS[:] = E.tops_of(repo, key); TOPS[-1] *= F ** .7
    return little, dict(huge(key, 0, F), size=GREAT, variant=0)
def faced(L, face):
    """The great stump's cut drawn under the species' codes in `L` (in place of one drawn before): {its id: its place from
    the bark map's origin}."""
    i = next(i for i, x in enumerate(L) if x.startswith('codes: ')); w, h, raw = L[i][8:-1].split(', ')
    img = np.frombuffer(E.base64.b64decode(raw.strip('"')), np.uint8).reshape(int(h), int(w), 4)
    if ROWS in L[0]: img = img[:int(L[0].split(ROWS)[1])]
    L[0] = L[0].split(ROWS)[0] + ROWS + str(img.shape[0])
    bark = [int(x) for x in next(x for x in L if x.startswith('bark: '))[7:-1].split(', ')]
    img, places = E.with_faces(img, bark, [[face]])
    L[i] = 'codes: [%d, %d, "%s"]' % (img.shape[1], img.shape[0], E.b64(img))
    return places
def without(L, name, gone):
    """The lines `L` with the looks of list `name` whose own lines `gone` says so taken out; where the list ends."""
    a = L.index(name + ':') + 1; b = a
    while b < len(L) and L[b].startswith(' '): b += 1
    items = []
    for x in L[a:b]:
        if x.startswith('  - '): items.append([])
        items[-1].append(x)
    kept = [x for it in items if not gone(it) for x in it]
    L[a:b] = kept
    return a + len(kept)
F = 1.45; GREAT = 1.5; TOPS = []; ROWS = ', its sizes from row '
repo = os.path.abspath(sys.argv[1])
for key in sys.argv[2].split(','):
    if key == 'pine': E.BROADLEAF += ('pine',)
    if key == 'willow': E.WILLOW = (); E.BROADLEAF += ('willow',)
    path = os.path.join(where.folder(repo, key), 'volume.yaml')
    L = open(path).read().split('\n')
    little, great = sizes(key)
    is_great = lambda it: it[0] == '  - size: %.2f' % GREAT
    st = great['stump']; places = faced(L, st['face'])
    at = without(L, 'looks', is_great); L[at:at] = E.looks_block('looks', key, [great], places=places)[1:]
    at = without(L, 'stumps', is_great)
    S = ['  - size: %.2f' % GREAT, '    variant: 0', '    cut: %.3f' % (st['cut'] / E.TEX)]
    E._wood_lines(S, '    ', key, dict(st, faces=[st['face']]), places); L[at:at] = S
    at = without(L, 'sapling', lambda it: any(x in ('    stage: 2', '    stage: 3') for x in it))
    L[at:at] = E.looks_block('sapling', key, little, 200)[1:]
    open(path, 'w').write('\n'.join(L))
    for lk in [*little, great]: print(key, lk['size'], 'cards', len(lk['cards']), 'tubes', len(lk['tubes']), 'reach', [round(x) for x in lk['reach']])
