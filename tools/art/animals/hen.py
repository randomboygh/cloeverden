"""The hen, drawn by hand. Views: w (its head to the west), s (coming at us), n (going away)."""
from eng import *
def rows(s):
    r = s.strip('\n').split('\n'); w = max(len(x) for x in r); return [x.ljust(w, '.') for x in r]
def legs(r, l1, l2): w = len(r[0]); return r[:-2] + [l1.ljust(w, '.')[:w], l2.ljust(w, '.')[:w]]
def leg1(r, l): w = len(r[0]); return r[:-1] + [l.ljust(w, '.')[:w]]
PAL = {'K': '#2a1712', 'R': '#d6402f', 'r': '#98261f', 'Y': '#eeb640', 'y': '#c08428', 'e': '#120c0a', 'h': '#e0a058', 'w': '#f3d8a6',
       'B': '#bf6c32', 'b': '#96501f', 'd': '#6e3519', 't': '#46231a'}
REST = rows("""
......Rr..........
.....KRRK....K....
....KhhBK...KdK...
...YYehBK..KtdK...
....yRhBBKKKtddK..
.....KRhBBBBBbdK..
....KhhhBBbBbbK...
....KhhhBbbddbK...
.....KhhBBbbbK....
......KKKKKKK.....
........y..y......
.......yy.yy......""")
LOOK = rows("""
.....RR...........
....KRRRK.........
...KhhhBK....K....
..YYehhBK...KdK...
...yRhhBK..KtdK...
....KRhBBKKKtddK..
.....KhhBBBBBbdK..
....KhhhBBbBbbK...
....KhhhBbbddbK...
.....KhhBBbbbK....
......KKKKKKK.....
........y..y......
.......yy.yy......""")
PECK1 = rows("""
.............K....
............KdK...
...........KtdK...
....RR.KKKKKtddK..
...KRRKBBBBBBbdK..
..KhhBBBBBBBbbK...
.YYehBBBBbBbbbK...
..yRhhBBbbddbK....
...KRKhBBbbbK.....
......KKKKKKK.....
........y..y......
.......yy.yy......""")
PECK2 = rows("""
.............K....
............KdK...
...........KtdK...
.......KKKKKtddK..
.....KKBBBBBBbdK..
....KhBBBBBBbbK...
...KhhhBBbBbbbK...
.RR.KhhBbbddbK....
.RRKhhBBBbbbK.....
.KhhhBKKKKKKK.....
.KehBK..y..y......
..YYK..yy.yy......""")
FWD = rows("""
.....Rr...........
....KRRK..........
...KhhBK.....K....
..YYehBK....KdK...
...yRhBBK..KtdK...
....KRhBBKKKtddK..
.....KhBBBBBBbdK..
....KhhhBBbBbbK...
....KhhhBbbddbK...
.....KhhBBbbbK....
......KKKKKKK.....
........y..y......
.......yy.yy......""")
WALK_W = [legs(FWD, ".......y....y.....", "......yy...yy....."), legs(REST, ".........y.y......", "........yy........"),
          legs(FWD, "........y...y.....", ".......yy..yy....."), legs(REST, "........y.y.......", ".........yy.......")]
RUN1 = rows("""
...Rr.............
..KRRK............
.KhhBKK......KK...
YYehBBBKKKKKKtdK..
.yRhBBBBBBBBtddK..
..KKhBbddddbBbK...
....KhBbddddbK....
.....KhBBbddK.....
......KKKKKK......
.....y......y.....
....yy.......yy...""")
RUN2 = rows("""
...........KK.....
...Rr....KKddK....
..KRRK..KbdddtK...
.KhhBKKKbbddtKKK..
YYehBBBBBbdtKtddK.
.yRhBBBBBBbbbtdK..
..KKhBBBBBBBbbK...
....KhhBBBbbbK....
.....KhhBBBbK.....
......KKKKKK......
........yyy.......""")
RUN_W = [RUN1, RUN2, legs(RUN1, "......y....y......", ".....yy.....yy...."), RUN2]
SIT = rows("""
......Rr..........
.....KRRK.........
....KhhBK...KK....
...YYbbBK..KtdK...
....yRhBBKKKtddK..
....KhhBBBBBBbdK..
...KhhhBBbBbbbK...
...KhhhBbbddbbK...
....KKKKKKKKKK....""")
DEAD = rows("""
.........y..y.....
........yy.yy.....
...R.KKKKyKKyKKK..
..RRKhhBBBbbbbdtK.
.KhhhhBBBBbbbddttK
.YKbhBBBBbbbbddtK.
.RRKKKKKKKKKKKKK..""")
# ---- coming at us ----
FW = 17
S = mir(rows("""
........R
.......RR
......KKB
.....KhhB
.....KehB
.....KhhY
.....KKRy
....KBhhR
...KbBhhw
...KbBhhh
....KbBhh
.....KKKK
.......y."""))
S_LOOK = paint(shiftx(S, 1, 0, 7), [])
S_PECK1 = mir(rows("""
......KKK
....KKBBB
...KbBBbB
...KbBBBR
...KbBBRR
...KbdddB
...KbdhhB
....KdehB
.....KhhY
.....KKRy
.......y."""))
S_PECK2 = mir(rows("""
......KKK
....KKBBB
...KbBBbB
...KbBBBB
...KbBBBR
...KbBBRR
....KdddB
.....KhhB
.....KehB
.....KhhY
......KKY"""))
def waddle(r):
    """A step: the figure over one foot, the other lifted, and back."""
    n = len(r); L = r[-1]; xs = [i for i, c in enumerate(L) if c != '.']
    one = ''.join(c if i != xs[-1] else '.' for i, c in enumerate(L)); two = ''.join(c if i != xs[0] else '.' for i, c in enumerate(L))
    return [leg1(shiftx(r, 1, 0, n - 1), one), r, leg1(shiftx(r, -1, 0, n - 1), two), r]
S_RUN1 = mir(rows("""
........R
.......RR
......KKB
.....KhhB
.....KehB
..KK.KhhY
.KbbKKKRy
.KbdbBhhR
..KKbBhhw
...KbBhhh
....KbBhh
.....KKKK
......y.."""))
S_RUN2 = mir(rows("""
........R
.......RR
......KKB
.....KhhB
.....KehB
.....KhhY
....KKKRy
...KbBhhR
..KbdBhhw
.KbdbBhhh
.KKKKbBhh
.....KKKK
.......y."""))
S_SIT = mir(rows("""
........R
.......RR
......KKB
.....KhhB
.....KbhB
.....KhhY
....KKKRy
...KBBhhR
..KbBBhhw
..KbBBhhh
...KKKKKK"""))
# ---- going away ----
N = mir(rows("""
........R
.......RR
......KKB
.....KBBB
.....KBBh
.....KBBB
....KBBtt
...KBBtdd
...KBBtdb
...KbBtdd
....KbBtt
.....KKKK
.......y."""))
N_PECK1 = mir(rows("""
.......KK
.....KKtt
....KBtdd
...KBBtdb
...KBBtdd
...KbBtdb
...KbBBtt
....KbBBB
.....KKKK
.......y."""))
N_PECK2 = mir(rows("""
......KKK
....KKBtt
...KBBtdd
...KBBtdb
...KbBtdd
...KbBBtt
....KbBBB
.....KKKK
.......y."""))
N_RUN1 = mir(rows("""
........R
.......RR
......KKB
.....KBBB
.....KBBh
..KK.KBBB
.KbbKBBtt
.KbdbBtdd
..KKbBtdb
...KbBtdd
....KbBtt
.....KKKK
......y.."""))
N_RUN2 = mir(rows("""
........R
.......RR
......KKB
.....KBBB
.....KBBh
.....KBBB
....KBBtt
...KbBtdd
..KbdBtdb
.KbdbBtdd
.KKKKbBtt
.....KKKK
.......y."""))
N_SIT = mir(rows("""
........R
.......RR
......KKB
.....KBBB
.....KBBh
.....KBBB
....KBBtt
...KBBtdd
..KbBBtdb
..KbbBBtt
...KKKKKK"""))
IDLE = {'w': [REST, PECK1, PECK2, LOOK], 's': [S, S_PECK1, S_PECK2, S_LOOK], 'n': [N, N_PECK1, N_PECK2, shiftx(N, 1, 0, 6)]}
WALK = {'w': WALK_W, 's': waddle(S), 'n': waddle(N)}
RUN = {'w': RUN_W, 's': [S_RUN1, S_RUN2, S_RUN1, S_RUN2], 'n': [N_RUN1, N_RUN2, N_RUN1, N_RUN2]}
SITS = {'w': [SIT], 's': [S_SIT], 'n': [N_SIT]}
DEATH = {'w': [DEAD], 's': [DEAD], 'n': [DEAD]}
STATES = [('idle', IDLE), ('walk', WALK), ('run', RUN), ('sit', SITS), ('death', DEATH)]
SHOW = [('%s %s %d' % (st, v, i + 1), f, PAL) for v in 'wsn' for st, d in STATES for i, f in enumerate(d[v])]
COLS = 14; PLAYER = False
