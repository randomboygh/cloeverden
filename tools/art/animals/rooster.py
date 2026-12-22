"""The rooster, drawn by hand in the colours of the user's reference (golden neck and wing, dark green breast and tail)."""
from eng import *
from hen import rows, legs, leg1, waddle
PAL = {'K': '#1d1a16', 'R': '#d6402f', 'r': '#98261f', 'Y': '#eeb640', 'y': '#c08428', 'e': '#120c0a', 'G': '#2f6a44', 'g': '#4a9660',
       'D': '#1f4038', 'k': '#24302c', 'O': '#e2952e', 'o': '#c06a26', 'w': '#f6c860', 'c': '#8a3f1e'}
REST = rows("""
.....R.R............
....RRRRr...........
....KRRRK....KKK....
...KwOOoK...KGgGK...
..YYeOOoK..KGgKKGK..
...RRwOOoK.KGGK.KK..
...RKwOOOoKKGgGK....
....KwOOOoocGGGK....
....KDwOOoOOcGGK....
....KDDwoOOOcDK.....
....KkDDooccDDK.....
.....KkDDDDDDK......
......KKkkkKK.......
........y..y........
.......yy.yy........""")
LOOK = rows("""
.....RR.R...........
....RRRRr...........
...KwRRRK...........
..YYeOOoK....KKK....
...RRwOoK...KGgGK...
...RKwOOoK.KGgKKGK..
....KwOOoK.KGGK.KK..
....KwOOOoKKGgGK....
....KwOOOoocGGGK....
....KDwOOoOOcGGK....
....KDDwoOOOcDK.....
....KkDDooccDDK.....
.....KkDDDDDDK......
......KKkkkKK.......
........y..y........
.......yy.yy........""")
PECK1 = rows("""
..............KKK...
.............KGgGK..
............KGgKKGK.
............KGGK.KK.
....R.R.KKKKGgGK....
...RRRRKOOooGGGK....
...KRRROOOOocGGK....
..KwOOwOOoOOcGK.....
.YYeOOOwoOOOcDK.....
..RRwOOooccDDDK.....
...RKwDDDDDDDK......
.....KKkkkkKK.......
........y..y........
.......yy.yy........""")
PECK2 = rows("""
..............KKK...
.............KGgGK..
............KGgKKGK.
............KGGK.KK.
........KKKKGgGK....
......KKOOooGGGK....
.....KOOOOOocGGK....
....KwOOOoOOcGK.....
.R.KwOOOoOOOcDK.....
RRRKwOOooccDDDK.....
RRRwOODDDDDDDK......
.KwOOKKkkkkKK.......
.KeOK...y..y........
.YYRR..yy.yy........""")
FWD = rows("""
....R.R.............
...RRRRr............
...KRRRK......KKK...
..KwOOoK.....KGgGK..
.YYeOOoK....KGgKKGK.
..RRwOOoK...KGGK.KK.
..RKwOOOoK.KGgGK....
...KwOOOOoKcGGGK....
....KwOOOoOOcGGK....
....KDDwoOOOcDK.....
....KkDDooccDDK.....
.....KkDDDDDDK......
......KKkkkKK.......
........y..y........
.......yy.yy........""")
WALK_W = [legs(FWD, ".......y....y.......", "......yy...yy......."), legs(REST, ".........y.y........", "........yy.........."),
          legs(FWD, "........y...y.......", ".......yy..yy......."), legs(REST, "........y.y.........", ".........yy.........")]
RUN1 = rows("""
..R.R...............
.RRRRr..............
.KRRRKK.......KKKK..
KwOOOoKK....KKGGgGK.
YeOOOOooKKKKGGgGGKK.
RRwOOOOOoooccGGGKGK.
.RKwOOooccccoDGK.K..
...KDwoccoocDDK.....
....KDDoooDDDK......
.....KkDDDDDK.......
......KKKKKK........
.....y......y.......
....yy.......yy.....""")
RUN2 = rows("""
..........KKK.......
..R.R....KocoK......
.RRRRr..KocoocKKKK..
.KRRRKKKoccooGGgGK..
KwOOOooocoocGgGGKKK.
YeOOOOOOOoocGGGGGGK.
RRwOOOOOOOocDGKKKK..
.RKwOOOOOooDDK......
...KDDwoooDDDK......
....KkDDDDDDK.......
......KKKKKK........
........yyy.........""")
RUN_W = [RUN1, RUN2, legs(RUN1, "......y....y........", ".....yy.....yy......"), RUN2]
SIT = rows("""
.....R.R............
....RRRRr...........
....KRRRK...........
...KwOOoK....KKK....
..YYccOoK...KGgGK...
...RRwOOoK.KGgKKGK..
...RKwOOOoKKGGK.KK..
...KwOOOoOOcGGGK....
..KDwOOoOOOcGGDK....
..KkDDwoooccDDDK....
...KKKKKKKKKKKK.....""")
# Crowing: the neck stretched up, the beak open, the breast out.
CROW = rows("""
...RR.R.............
Y.RRRRr.............
.YeRRRK.............
..wOOoK.............
.YRwOoK......KKK....
...RwOoK....KGgGK...
...KwOOoK..KGgKKGK..
...KwOOoK..KGGK.KK..
..KwOOOOoKKGgGK.....
..KDwOOOoocGGGK.....
..KDDwOoOOcGGK......
...KDDwoOOcDDK......
...KkDDooccDK.......
....KkDDDDDK........
.....KKkkKK.........
.......y..y.........
......yy.yy.........""")
DEAD = rows("""
..........y..y......
.........yy.yy......
....KKKKKKyKKyKKK...
..RKwOOOOooccDDGgGK.
.RRwOOOOOOoccDDGGgGK
KRReOOwOOOooDDDGGKK.
.YYRKKKKKKKKKKKKK...""")
S = mir(rows("""
.........R
.......R.R
.......RRR
......KRRR
......KOwO
......KeOw
......KOOY
......KKRR
.....KoOwR
....KcoOOw
....KcoOOw
....KcDDOw
.....KDDDD
......KKkk
........y."""))
S_PECK1 = mir(rows("""
........KK
......KKGG
.....KGgGG
.....KoOoo
....KcoOOO
....KcoOOR
....KcooRR
....KcDcRR
.....KDcOw
......KeOw
.......KOY
.......RKR
........y."""))
S_PECK2 = mir(rows("""
........KK
......KKGG
.....KGgGG
.....KoOoo
....KcoOOO
....KcoOOO
....KcooOR
....KcDDRR
.....KDcRR
......KcOw
.......KeO
.......KOY
........RY"""))
S_RUN1 = mir(rows("""
.........R
.......R.R
.......RRR
......KRRR
......KOwO
......KeOw
..KKK.KOOY
.KcocKKKRR
.KcoocoOwR
..KKcooOOw
....KcoOOw
....KcDDOw
.....KDDDD
......KKkk
.......y.."""))
S_RUN2 = mir(rows("""
.........R
.......R.R
.......RRR
......KRRR
......KOwO
......KeOw
......KOOY
.....KKKRR
....KcoOwR
...KcocOOw
..KcoocOOw
.KcccKDDOw
.KKK.KDDDD
......KKkk
........y."""))
S_SIT = mir(rows("""
.........R
.......R.R
.......RRR
......KRRR
......KOwO
......KcOw
......KOOY
.....KKKRR
....KooOwR
...KcoOOOw
...KcoOOOw
...KkDDDDO
....KKKKKK"""))
N = mir(rows("""
.........R
.......R.R
.......RRR
......KRRR
......KOwO
......KOOw
.....KoOGG
....KcoGgG
....KcoGGg
....KcDGgG
....KkDGGg
.....KkDGG
......KKKK
........y."""))
N_PECK1 = mir(rows("""
........KK
.......KGG
......KGgG
.....KoGGg
....KcoGgG
....KcoGGg
....KcDGgG
....KkDDGG
.....KkDDD
......KKKK
........y."""))
N_PECK2 = N_PECK1
N_RUN1 = mir(rows("""
.........R
.......R.R
.......RRR
......KRRR
......KOwO
..KKK.KOOw
.KcocKoOGG
.KcoocoGgG
..KKcooGGg
....KcDGgG
....KkDGGg
.....KkDGG
......KKKK
.......y.."""))
N_RUN2 = mir(rows("""
.........R
.......R.R
.......RRR
......KRRR
......KOwO
......KOOw
.....KoOGG
....KcoGgG
...KcooGGg
..KcoDDGgG
.KccKkDGGg
.KKK.KkDGG
......KKKK
........y."""))
N_SIT = mir(rows("""
.........R
.......R.R
.......RRR
......KRRR
......KOwO
......KOOw
.....KoOGG
....KcoGgG
...KcooGGg
...KcDDGgG
...KkDDDGG
....KKKKKK"""))
IDLE = {'w': [REST, PECK1, PECK2, LOOK], 's': [S, S_PECK1, S_PECK2, shiftx(S, 1, 0, 8)], 'n': [N, N_PECK1, N_PECK2, shiftx(N, 1, 0, 6)]}
WALK = {'w': WALK_W, 's': waddle(S), 'n': waddle(N)}
RUN = {'w': RUN_W, 's': [S_RUN1, S_RUN2, S_RUN1, S_RUN2], 'n': [N_RUN1, N_RUN2, N_RUN1, N_RUN2]}
SITS = {'w': [SIT], 's': [S_SIT], 'n': [N_SIT]}
CROWS = {'w': [CROW], 's': [], 'n': []}
DEATH = {'w': [DEAD], 's': [DEAD], 'n': [DEAD]}
STATES = [('idle', IDLE), ('walk', WALK), ('run', RUN), ('sit', SITS), ('crow', CROWS), ('death', DEATH)]
SHOW = [('%s %s %d' % (st, v, i + 1), f, PAL) for v in 'wsn' for st, d in STATES for i, f in enumerate(d[v])]
COLS = 10; PLAYER = False
