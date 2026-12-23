"""The lamb, after the user's farm picture (farm-4) at x0.7. Letters as the sheep's: S s t u its coat, F f g the face."""
from eng import *
from sheep import rows, lay, over, WILD, WHITE
W, H = 18, 17
BODY_W = rows("""
..kkkkkkkk..
.kSSSSSSSsk.
kSSSSSSSssuk
ksSSSSSsstuk
kssSssssttk.
.ktsssstttk.
..kkkkkkkk..""")
HEAD_W = rows("""
...kkkk...
..kFFFfkkk
.kFFFFfgFk
.kFeEffggk
kFFeEffgk.
nnFFffgk..
nkffggk...
..kkkk....""")
def leg(n, way='s'):
    if way == 'u': n -= 1
    out = []
    for i in range(n - 1):
        off = 1
        if way == 'f' and i >= (n - 1) // 2: off = 0
        if way == 'b' and i >= (n - 1) // 2: off = 2
        out.append('.' * off + 'kLk' + '.' * (2 - off))
    off = {'f': 0, 'b': 2}.get(way, 1)
    out.append('.' * off + 'HH.' + '.' * (2 - off))
    return out
def far(n, way='s'):
    if way == 'u': n -= 1
    off = {'f': 0, 'b': 2}.get(way, 1)
    return ['..m..'] * max(0, n - 2) + ['.' * off + 'm' + '.' * (4 - off)] * min(1, n - 1) + ['.' * off + 'H' + '.' * (4 - off)]
def shut_w(h): return [r.replace('eE', 'Ff' if i % 2 else 'gg') if 'eE' in r else r for i, r in enumerate(h)]
TAIL_W = rows("""
kk.
Ssk
.kk""")
def side(poses='ssss', hx=0, hy=0, dy=0, up=0, spread=(0, 0), shut=False, tail=0, call=False):
    nf, nh, ff, fh = poses; n = 4
    def lg(px, w, near):
        r = leg(n, w) if near else far(n, w)
        return (px, H - len(r) - (1 if w == 'u' else 0) - up, r)
    y = H - 9 + dy - up
    c = lay([lg(6 + spread[0], ff, False), lg(9 + spread[1], fh, False), (14, y + 1 - tail, TAIL_W), (4, y, BODY_W), lg(4 + spread[0], nf, True), lg(10 + spread[1], nh, True)], W, H)
    h = shut_w(HEAD_W) if shut else HEAD_W
    if call: h = h[:6] + ['.kFfgk....', '.kkkk.....']
    return over(c, h, hx + 1, H - 13 + hy + dy - up)
def views_w():
    r = side
    walk = [r('fbbf'), r('suus', hy=1), r('bffb', tail=1), r('ussu', hy=1)]
    run = [r('fbfb', up=1, spread=(-1, 1)), r('susu', hy=1), r('bfbf', up=2, spread=(1, -1), tail=1), r('usus')]
    b = [(14, H - 6, TAIL_W), (4, H - 7, BODY_W)]
    lie = over(lay(b + [(4, H - 2, rows('kLLk\n.HHk'))], W, H), HEAD_W, 1, H - 11)
    nap = over(lay(b, W, H), shut_w(HEAD_W), 1, H - 8)
    dead = over(lay(b + [(4, H - 3, rows('.kkkk\nHLLLk\nHkkkk')), (12, H - 3, rows('kkkk.\nkLLLH\nkkkkH'))], W, H), shut_w(HEAD_W), 1, H - 8)
    return {'rest': [r()], 'walk': walk, 'idle': [r(hy=3), r(hy=5), r(up=2, poses='fbfb', tail=1)], 'call': [r(hy=-1, call=True)], 'lie': [lie, nap], 'run': run, 'dead': [dead]}
FW = 13
BODY_S = rows("""
...kkkkk...
..kSSSSsk..
.kSSSSSssk.
.kSSSSsssk.
.ksSSSsstk.
.ksssssttk.
.kttttttuk.
..kkkkkkk..""")
FACE_S = rows("""
...kkkkk...
.kkFFFFfkk.
kFfFFFFffFk
.kkEeFeEkk.
..kEeFeEk..
..kFFFFfk..
...kfnfk...
....kkk....""")
BODY_N = rows("""
...kkkkk...
.kkFFFffkk.
kFfFFFffgfk
.kkFFFfgkk.
...kffgk...
..kSSSSsk..
.kSSSSSssk.
.kSSkSkssk.
.kSskSkstk.
.ksskskttk.
.kttsktuuk.
..kkkkkkk..""")
def two(n, l='s', r='s'):
    one = lambda w: ['kLk'] * (n - 1 - (w == 'u')) + ['HH.'] + ['...'] * (w == 'u')
    return [x + '.' + y[::-1] for x, y in zip(one(l), one(r))]
def shut_s(f):
    out = []; first = True
    for r in f:
        if 'Ee' in r: out.append(r.replace('EeFeE', 'FFFFF' if first else 'ggFgg')); first = False
        else: out.append(r)
    return out
def front(l='s', r='s', hy=0, dx=0, up=0, shut=False, n=False, lying=False, hdx=0):
    p = []; low = 2 if lying else 0
    b = BODY_N if n else BODY_S
    p.append((1 + dx, H - 2 - len(b) + low - up, b))
    if not lying:
        t = two(3, l, r); p.append((3, H - len(t) - up, t))
    c = lay(p, FW, H)
    if n: return c
    f = shut_s(FACE_S) if shut else FACE_S
    return over(c, f, 1 + dx + hdx, H - 13 + low + hy - up)
def views_s(n=False):
    r = lambda **k: front(n=n, **k)
    walk = [r(l='u', dx=1), r(hy=1), r(r='u', dx=-1), r(hy=1)]
    run = [r(l='u', r='u', up=1), r(l='u', hy=1), r(up=2), r(r='u')]
    return {'rest': [r()], 'walk': walk, 'idle': [r(hy=2), r(hy=4), r(up=2, l='u', r='u')], 'call': [r(hy=-1)], 'lie': [r(lying=True), r(lying=True, shut=True, hy=2)], 'run': run,
        'dead': [r(lying=True, shut=True, hy=2)]}
