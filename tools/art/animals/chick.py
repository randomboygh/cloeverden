"""The chick, drawn by hand: a yellow ball with stub wings."""
from eng import *
from hen import rows, legs, leg1, waddle
PAL = {'K': '#7a4a1c', 'Y': '#f0a030', 'y': '#d08a28', 'e': '#20140c', 'h': '#ffe27a', 'B': '#f6c644', 'b': '#d99a30'}
REST = rows("""
...KKK....
..KhBBK...
.YehBBK.K.
..KhBBBKK.
..KhBbbBK.
...KBBBK..
....KKK...
.....y....""")
LOOK = rows("""
...KKK....
..KhBBK...
.YehBBK...
..KhBBK.K.
..KhBBBKK.
..KhBbbBK.
...KBBBK..
....KKK...
.....y....""")
PECK1 = rows("""
........K.
...KKKKKK.
..KhBBBBK.
.YehBbbBK.
..KhBBBK..
...KKKK...
.....y....""")
PECK2 = rows("""
........K.
....KKKKK.
...KBBBBK.
..KBBbbBK.
.KhhBBBK..
.KehKKK...
..Y..y....""")
FWD = rows("""
..KKK.....
.KhBBK....
YehBBK..K.
.KhBBBKKK.
..KhBbbBK.
...KBBBK..
....KKK...
.....y....""")
WALK_W = [leg1(FWD, "....y.y..."), leg1(REST, ".....y...."), leg1(FWD, "....y..y.."), leg1(REST, "......y...")]
RUN1 = rows("""
..KKK.....
.KhBBK.K..
YehBBKKbK.
.KhBBbbK..
..KhBBBBK.
...KBBBK..
....KKK...
...y..y...""")
RUN2 = rows("""
..KKK.....
.KhBBK....
YehBBKK...
.KhBBBBKK.
..KhBbbbK.
...KBbbK..
....KKK...
.....y....""")
SIT = rows("""
...KKK....
..KhBBK...
.YbbBBK...
..KhBBBKK.
.KhBBbbBK.
..KKKKKK..""")
DEAD = rows("""
.....y.y..
..KKKKKK..
YKhBBBbbK.
.KehBBBK..
..KKKKK...""")
S = mir(rows("""
....KK
...KhB
...KeB
...KBY
..KbBh
..KbBB
...KKK
....y."""))
S_PECK1 = mir(rows("""
...KKK
..KbBB
..KbBB
..KKhB
...KeB
...KBY
....y."""))
S_PECK2 = mir(rows("""
...KKK
..KbBB
..KbBB
...KhB
...KeB
....KY"""))
S_RUN = mir(rows("""
....KK
...KhB
...KeB
.K.KBY
.KKbBh
..KbBB
...KKK
...y.."""))
S_SIT = mir(rows("""
....KK
...KhB
...KbB
..KKBY
.KbBBh
..KKKK"""))
N = mir(rows("""
....KK
...KhB
...KBB
...Kbb
..KbBB
..KbBy
...KKK
....y."""))
N_PECK = mir(rows("""
...KKK
..KBBB
..KbBb
..KbBy
...KKK
....y."""))
N_RUN = mir(rows("""
....KK
...KhB
...KBB
.K.Kbb
.KKbBB
..KbBy
...KKK
...y.."""))
N_SIT = mir(rows("""
....KK
...KhB
...KBB
..KKbb
.KbBBy
..KKKK"""))
IDLE = {'w': [REST, PECK1, PECK2, LOOK], 's': [S, S_PECK1, S_PECK2, shiftx(S, 1, 0, 4)], 'n': [N, N_PECK, N_PECK, shiftx(N, 1, 0, 4)]}
WALK = {'w': WALK_W, 's': waddle(S), 'n': waddle(N)}
RUN = {'w': [RUN1, RUN2, leg1(RUN1, "....y.y..."), RUN2], 's': [S_RUN, S, S_RUN, S], 'n': [N_RUN, N, N_RUN, N]}
SITS = {'w': [SIT], 's': [S_SIT], 'n': [N_SIT]}
DEATH = {'w': [DEAD], 's': [DEAD], 'n': [DEAD]}
STATES = [('idle', IDLE), ('walk', WALK), ('run', RUN), ('sit', SITS), ('death', DEATH)]
SHOW = [('%s %s %d' % (st, v, i + 1), f, PAL) for v in 'wsn' for st, d in STATES for i, f in enumerate(d[v])]
COLS = 14; PLAYER = False
