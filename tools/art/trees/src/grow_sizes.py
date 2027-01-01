"""Mock-up: writes more sizes of a tree into volume.yaml's `young` block: the in-between ones, then the huge one."""
import sys, os
import grow as G
E = G.E
import where
repo = os.path.abspath(sys.argv[1])
SHOOT = 17.0
def small(key, v, top, W, rf):
    if key in E.PALMS: raise SystemExit('palm')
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
def huge(key, v, f):
    """The thick tree's own growth set f times as large (its boughs bend as they did), with as many more sprays; a cone by its own rule."""
    s = 1.0; H, W, r = G.MEASURES[key][s]; sp, tb = G.spread, G.tubes_of
    if key in G.CONIFER or key == 'pine':
        G.MEASURES[key][s] = [H * f, W * f, r * f ** .8]
        if key == 'spruce': G.OWN.update(H=186 * f, W=57 * f, r=8.6 * f ** .8)
        try: return dict(G.look(key, s, v, []), size=1.5)
        finally: G.MEASURES[key][s] = [H, W, r]; G.OWN.clear()
    def grown(t):
        if getattr(t, 'big', 0): return
        t.big = 1
        for l in t.limbs + t.twigs: l.P = l.P * f; l.R = l.R * f ** (.7 if l.R[0] > 1.5 else .3); l.r0 *= f ** .7; l.L *= f
        t.tips = [(p * f, q * f, w, b) for p, q, w, b in t.tips]
    def spread(t, o, seed):
        grown(t); o.update(max=int(o['max'] * f ** 2), out=o['out'] * f, low=o['low'] * f, cy=o['cy'] * f); return sp(t, o, seed)
    G.spread = spread; build = None
    if key in G.HABIT: 
        fs = G.fill_shell
        def fill(t, k, s_, o, cards, seed):
            G.MEASURES[key][s_] = [(H - 9) * f + 9, (W - 9) * f + 9, r * f]
            try: return fs(t, k, s_, o, cards, seed)
            finally: G.MEASURES[key][s_] = [H, W, r]
        G.fill_shell = fill
    try: lk = G.look(key, s, v, [])
    finally:
        G.spread = sp
        if key in G.HABIT: G.fill_shell = fs
    return dict(lk, size=1.5)
for key in sys.argv[2].split(','):
    f = float(sys.argv[3]) if len(sys.argv) > 3 else 1.45
    G.MEASURES[key] = G.measures(key)
    if key == 'pine': E.BROADLEAF += ('pine',)
    if key == 'willow': E.WILLOW = (); E.BROADLEAF += ('willow',)
    H, W, r = G.MEASURES[key][G.YOUNG]
    out = []
    for i in (1, 2):
        k = i / 3.0; top = SHOOT * (H / SHOOT) ** k
        q = top / H
        for v in range(2): out.append(dict(small(key, v, top, W * q ** .85, max(1.1, r * q ** .8)), size=.16, variant=v))
    out += [dict(G.young(key, v)) for v in range(2)]
    for v in range(2): out.append(dict(huge(key, v, f), variant=v))
    path = os.path.join(where.folder(repo, key), 'volume.yaml')
    L = open(path).read().split('\n')
    a = L.index('young:'); b = next(i for i in range(a + 1, len(L)) if L[i] and not L[i].startswith(' '))
    L[a:b] = E.looks_block('young', key, out, 100)
    open(path, 'w').write('\n'.join(L))
    for lk in out: print(key, 'cards', len(lk['cards']), 'tubes', len(lk['tubes']), 'reach', [round(x) for x in lk['reach']])
