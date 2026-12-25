"""The sheep, drawn by hand after the user's farm picture (farm-4) at x0.7 of its own pixels; the sheets are written by
write_sheep.py, the colours are in sheep_colours.py. Views: w (its head to the
west), s (coming at us), n (going away). A frame is laid of layers: the far legs, the body in its wool (full, half grown,
shorn), the near legs, the head (a ram's has horns). Letters: K the wool's line, 1-4 its light to its shade, T the shade
round the face and the tail; S s t u the short coat of a shorn one, light to shade; k the line of the face and the legs,
F f g the face, e E the eye, n the nose, L l the legs, H the hooves, h j J the horns."""
from eng import *
def rows(s):
    r = s.strip('\n').split('\n'); r = [x.replace(' ', '') for x in r]; w = max(len(x) for x in r); return [x.ljust(w, '.') for x in r]
WILD = {'K': '#3c2c2e', '1': '#d2b189', '2': '#b7957b', '3': '#9a7b6e', '4': '#7d625a', 'T': '#5e4a47',
    'S': '#dcc6a4', 's': '#c3a88b', 't': '#a48975', 'u': '#846b60', 'k': '#43352f', 'F': '#f1f0e2', 'f': '#cfccb9', 'g': '#a79d8c',
    'e': '#1f1f2e', 'E': '#b9d6ea', 'n': '#26263c', 'L': '#d8d5c4', 'l': '#a69c8b', 'm': '#776b5d', 'H': '#17151a', 'h': '#d9c08c', 'j': '#ab8652', 'J': '#5f452c'}
WHITE = {'K': '#5a4c4c', '1': '#fdfaf0', '2': '#ece5d7', '3': '#d0c6b8', '4': '#ab9f95', 'T': '#8d8078',
    'S': '#f8f2e6', 's': '#e3d9ca', 't': '#c4b8a9', 'u': '#9d9086', 'k': '#4c3f3c', 'F': '#f8e8d8', 'f': '#dfc7b4', 'g': '#b89a8a',
    'e': '#1f1c28', 'E': '#ffffff', 'n': '#3d2f36', 'L': '#ecdccb', 'l': '#b7a291', 'm': '#8d7a70', 'H': '#2c2226', 'h': '#ead6a6', 'j': '#c2a16a', 'J': '#7d6040'}
W, H = 22, 17
STAGES = ['full', 'half', 'shorn']
# ---- the side, the head to the west: the body; where it stands; the first row of its legs over the ground ----
BODY_W = {'full': rows("""
........KK......
..KKKKK112KKK...
.K11122111212K..
K12212211112 22K.
K122112211122 22K
K1221122111222 3K
K2122222211222 3K
K2221122221122 3K
K322211222222 3K.
K322222322212 33K
.K33222332233 3K.
.K43333323334 4K.
..KK443KK44 4KK.."""), 'half': rows("""
...KKKKKKKKK....
.KK12121212 1K...
K121212121212 2K.
K2121212121212 2K
K1212121212122 3K
K2121221212222 3K
K3212222122223 3K
K3322322232233 4K
.K433333333334K.
..KKK44KKK4KKK.."""), 'shorn': rows("""
..kk.............
.kSSk............
.kSSSkkkkkkkkk...
.kSSSSsSSsSSssk..
.ksSSsSSsSSsSstk.
.ksSsSSsSSsSSstk.
.ktssSssSssSsttk.
..kttsttsttstuk..
...kkuukkkkuuk...""")}
AT_W = {'full': (3, 0, 3), 'half': (3, 2, 4), 'shorn': (4, 3, 4)}      # x, y over 15 rows, the rows of its legs
HEAD_W = {'full': rows("""
.....KK....
....K11K...
....K1123..
...kFg223..
..kFFFgT2Fg
.kFFeEfgTf.
kFFFeEfgT..
nnFFFfgT...
nnFfggT....
.kTTTT....."""), 'half': rows("""
...........
.....KKK...
....K121K..
...kFg123..
..kFFFgT2Fg
.kFFeEfgTf.
kFFFeEfgT..
nnFFFfgT...
nnFfggT....
.kTTTT....."""), 'shorn': rows("""
............
.....kkk....
...kkFFfk...
..kFFFFfgkkk
.kFFeEfgfFFk
kFFFeEfgggk.
nnFFFfgkkk..
nnFfggk.....
.kkkkk......""")}
HORN_W = rows("""
..JJJ.
.JhhhJ
JhjJjhJ
JhJ.JhJ
.J.JjhJ
..JhhJ.
...JJ..""")
def lay(parts, w=W, h=H):
    c = blank(w, h)
    for x, y, r in parts: c = put(c, r, x, y)
    return c
def over(c, h, x, y):
    """The head over the body: its dark line over the wool (or the short coat) turns into a shade."""
    soft = {'K': {'1': 'T', '2': 'T', '3': 'T', '4': 'T'}, 'k': {**dict.fromkeys('1234', 'T'), **dict.fromkeys('Sst', 'u')}}
    out = []
    for j, r in enumerate(h):
        q = ''
        for i, ch in enumerate(r):
            u = c[y + j][x + i] if 0 <= y + j < len(c) and 0 <= x + i < len(c[0]) else '.'
            q += soft.get(ch, {}).get(u, ch)
        out.append(q)
    return put(c, out, x, y)
def shut_w(h): return [r.replace('eE', 'Fg' if i % 2 else 'gg') if 'eE' in r else r for i, r in enumerate(h)]
def opened(h): n = len(h) - 2; return h[:n] + ['nkFf' + h[n][4:], '.kffk' + h[n + 1][5:], '..kk' + '.' * (len(h[0]) - 4)]
def leg(n, way='s'):
    """A near leg n rows high: straight, set to the west (f) or to the east (b), lifted (u)."""
    if way == 'u': n -= 1
    out = []
    for i in range(n - 1):
        off = 1
        if way == 'f' and i >= (n - 1) // 2: off = 0
        if way == 'b' and i >= (n - 1) // 2: off = 2
        out.append('.' * off + 'kLlk' + '.' * (2 - off))
    off = {'f': 0, 'b': 2}.get(way, 1)
    out.append('.' * off + 'HHH.' + '.' * (2 - off))
    return out
def far(n, way='s'):
    if way == 'u': n -= 1
    off = {'f': 0, 'b': 2}.get(way, 1)
    return ['..mm..'] * max(0, n - 2) + ['.' * off + 'mm' + '.' * (4 - off)] * min(1, n - 1) + ['.' * off + 'HH' + '.' * (4 - off)]
def side(stage, poses='ssss', hx=0, hy=0, dy=0, ram=False, shut=False, spread=(0, 0), up=0, call=False):
    """poses: the near front leg, the near hind one, the far front, the far hind; hx, hy: the head moved; spread: the front
    and the hind legs set apart; dy: the body lower or higher over its feet; up: the whole of it off the ground."""
    b = BODY_W[stage]; x, y, n = AT_W[stage]; top = H - 15
    nf, nh, ff, fh = poses
    def lg(px, w, near):
        r = leg(n, w) if near else far(n, w)
        return (px, H - len(r) - (1 if w == 'u' else 0) - up, r)
    s = 1 if stage == 'shorn' else 0
    p = [lg(7 + spread[0] + s, ff, False), lg(10 + spread[1] + s, fh, False), (x, y + top + dy - up, b), lg(3 + spread[0] + s, nf, True), lg(12 + spread[1] + s, nh, True)]
    c = lay(p)
    if ram: pass
    h = HEAD_W[stage]
    if shut: h = shut_w(h)
    if call: h = opened(h)
    c = over(c, h, hx, top + hy + dy - up)
    return put(c, HORN_W, hx + 6, top + hy + dy - up + 3) if ram else c
def views_w(stage, ram=False):
    r = lambda **k: side(stage, ram=ram, **k)
    walk = [r(poses='fbbf'), r(poses='suus', hy=1), r(poses='bffb'), r(poses='ussu', hy=1)]
    run = [r(poses='fbfb', up=1, spread=(-1, 1), hy=1), r(poses='susu', hy=1), r(poses='bfbf', up=1, spread=(1, -1)), r(poses='usus')]
    b = BODY_W[stage]; x, y, n = AT_W[stage]; top = H - 15
    low = n - (1 if stage == 'shorn' else 0)
    horn = lambda hx, hy: [(hx + 6, hy + 3, HORN_W)] if ram else []
    base = [(x, y + top + low, b)]
    lie = over(lay(base + [(5, H - 2, rows('kLLLk\n.HHkk'))]), HEAD_W[stage], 0, top + low)
    nap = over(lay(base), shut_w(HEAD_W[stage]), 0, H - 10)
    for q in horn(0, top + low): lie = put(lie, q[2], q[0], q[1])
    for q in horn(0, H - 10): nap = put(nap, q[2], q[0], q[1])
    dead = lay(base + [(3, H - 3, rows('..kkkkk\nHLLLLLk\nHllllk.')), (14, H - 3, rows('kkkkk..\nkLLLLLH\n.kllllH')), ])
    dead = over(dead, shut_w(HEAD_W[stage]), 0, H - 11)
    for q in horn(0, H - 11): dead = put(dead, q[2], q[0], q[1])
    return {'rest': [r()], 'walk': walk, 'idle': [r(hy=3), r(hy=5), r(hy=5, hx=1)], 'call': [r(hy=-1, call=True)], 'lie': [lie, nap], 'run': run, 'dead': [dead]}
# ---- coming at us (s) and going away (n) ----
FW = 17
BALL_S = {'full': rows("""
....KKK.KK.....
...K111K12K....
...K1111222K...
..KK21122122K..
.K1122222222KK.
.K22222222222K.
K2222222222223K
K2222222222222K
K2222222222223K
K3222222222233K
.K33322222333K.
.K43333333334K.
..K443444344K..
...KKKK.KKKK..."""), 'half': rows("""
.....KKKKK.....
...KK12121KK...
..K121212121K..
..K212121212K..
.K12121212122K.
.K21212121213K.
.K12121212122K.
.K21212121223K.
.K32222222233K.
..K332333334K..
...KK44444KK..."""), 'shorn': rows("""
....kkkkkkk....
...kSSSSSSsk...
..kSSSSSSSssk..
..kSSSSSSSssk..
..kSSSSSSSstk..
..kSSSSSSsstk..
..ksSSSSssttk..
..kssssssttuk..
...kttttttuk...
...kkkkkkkkk...""")}
AT_S = {'full': 0, 'half': 1, 'shorn': 2}
FACE_S = {'full': rows("""
..33333333.
.TFFFFFFFT.
FTEeFFFeETF
fTEeFFFeETf
.TFFFFFFfT.
..TfnnnfT..
...TfnfT...
....TTT...."""), 'half': rows("""
.....3333333.....
.kkkTFFFFFFFTkkk.
.kFFTFFFFFFFTFfk.
..kkTEeFFFeETkk..
....TEeFFFeET....
....TFFFFFFfT....
.....TfnnnfT.....
......TfnfT......
.......TTT......."""), 'shorn': rows("""
.....kkkkk.....
.kkkkFFFFfkkkk.
.kFfFFFFFffgFk.
..kkEeFFFeEkk..
...kEeFFFeEk...
....kFFFFfk....
....kfnnnfk....
.....kfnfk.....
......kkk......""")}
FACE_AT = {'full': 5, 'half': 4, 'shorn': 4}
HORN_S = rows("""
..JJJ.......JJJ..
.JhhhJ.....JhhhJ.
JhjJjJ.....JjJjhJ
JhJ...........JhJ
JjhJJ.......JJhjJ
.JjhJ.......JhjJ.
..JJ.........JJ..""")
BALL_N = {'full': rows("""
....KKK.KK.....
...K112K12K....
...K1111222K...
..K112112212K..
.K1121122122KK.
.K1221111222 2K.
K12123112T1222K
K12223112T2123K
K22123122T2233K
K322222T2T2233K
.K332223T2333K.
.K43333333334K.
..K443343344K..
...KKKK.KKKK..."""), 'half': rows("""
.....KKKKK.....
..kkK12121Kkk..
.kFfK21212KfFk.
..kkK12122Kkk..
...KK21212KK...
..K121111212K..
.K1213112T122K.
.K2123112T213K.
.K1213122T123K.
.K32221T2T233K.
..K33223T334K..
...KK44444KK..."""), 'shorn': rows("""
.....kkkkk.....
.kkkkFFFFfkkkk.
.kFfkFFFffkfFk.
..kkkFFFffkkk..
....kkfffkk....
...kSSSSSssk...
..kSSSSSSSssk..
..kSSuSSsuSsk..
..ksSuSssustk..
..kssuSstutuk..
...ktsussutk...
...kkkkkkkkk...""")}
AT_N = {'full': 0, 'half': 0, 'shorn': 0}
def two(n, l='s', r='s', gap=3):
    one = lambda w: ['kLlk'] * (n - 1 - (w == 'u')) + ['HHH.'] + ['....'] * (w == 'u')
    a, b = one(l), one(r)
    return [x + '.' * gap + y[::-1] for x, y in zip(a, b)]
def shut_s(f):
    out = []; first = True
    for r in f:
        if 'Ee' in r: out.append(r.replace('Ee', 'FF').replace('eE', 'FF') if first else r.replace('Ee', 'gg').replace('eE', 'gg')); first = False
        else: out.append(r)
    return out
def front(stage, l='s', r='s', hy=0, dx=0, up=0, shut=False, ram=False, n=False, lying=False, hdx=0):
    top = H - 15; legs = AT_W[stage][2]
    b = (BALL_N if n else BALL_S)[stage]
    y = top + (AT_N if n else AT_S)[stage] + (legs if lying else 0) - up
    if stage == 'shorn' and lying: y -= 0
    p = []
    if not lying:
        t = two(legs, l, r, 5 if stage == 'full' else 3)
        p.append(((FW - len(t[0])) // 2, H - len(t) - up, t))
    p.insert(0, ((FW - len(b[0])) // 2 + dx, y, b))
    c = lay(p, FW, H)
    if n:
        if ram: c = put(c, HORN_S, dx, y + 1)
        return c
    f = FACE_S[stage]; f = shut_s(f) if shut else f
    fy = top + (0 if stage != 'shorn' else 0) + FACE_AT[stage] + (legs if lying else 0) + hy - up
    c = over(c, f, (FW - len(f[0])) // 2 + dx + hdx, fy)
    return put(c, HORN_S, dx + hdx, fy + 1) if ram else c
def views_s(stage, ram=False, n=False):
    r = lambda **k: front(stage, ram=ram, n=n, **k)
    walk = [r(l='u', dx=1), r(hy=1), r(r='u', dx=-1), r(hy=1)]
    run = [r(l='u', r='u', up=1), r(l='u', hy=1), r(up=1, hy=1), r(r='u')]
    return {'rest': [r()], 'walk': walk, 'idle': [r(hy=2), r(hy=3), r(hy=3, hdx=1)], 'call': [r(hy=-1)], 'lie': [r(lying=True), r(lying=True, shut=True, hy=1)], 'run': run,
        'dead': [r(lying=True, shut=True, hy=1)]}
