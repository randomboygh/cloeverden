"""The horse from the side, facing right: `frames(gear, over)` by states, bare or with the saddle and the packs (gear) and the
bridle (over)."""

from cattle import Part
from horse import frame, leg, part, raster, shut

BODY = Part(
    2,
    1,
    """
....ssss................
..ss1111ss......sss.....
.s11111111ssssss1111....
.111111111111111111112..
11111111111111111111222.
221111111111111111122222
222222111111111222222222
222222222222222222222222
22222222222222222222223.
322223333333333322222333
3322333344444433332233..
.333...4444444...333....
""",
    "side",
)
HEAD = Part(
    16,
    -10,
    """
.........x.........
........xxy........
.......txxy........
......ttCCCC.......
.....ttTCCCCF......
.....tTTCCEeFF.....
....ttTcCCeeCFF....
....tTTcCCCCCCFF...
...ttTccCCCCCCCpp..
...tTT11cvCCCCppnP.
..ttTT111ccvvCpppP.
..tTT11111cc.vqqq..
..tTT1111112.......
.ttT11111122.......
.tTT11111122.......
.tT111111222.......
..T11111122........
...111112..........
""",
)
TAIL = Part(
    -2,
    3,
    """
...tt.
..ttt.
.ttT..
.ttT..
.tTT..
ttTT..
ttT...
ttT...
tTT...
tTT...
.TT...
.T....
""",
)
TAIL_OUT = Part(
    -7,
    2,
    """
.....ttttt
...ttttTT.
..tttTT...
.ttTTT....
.ttTT.....
ttTT......
ttT.......
tTT.......
.TT.......
""",
)
TAIL_FLY = Part(
    -10,
    1,
    """
.......tttttt
...ttttttTTT.
.tttttTTTT...
ttttTTT......
.TTT.........
""",
)
F, HI = (20, 9.5), (5, 9)


def legs(ff, hh, F=F, HI=HI, dy=0):
    """ff, hh: (near, far) hooves of the fore and the hind legs, each (x, row of the sole, curl)."""
    f = (F[0], F[1] + dy)
    h = (HI[0], HI[1] + dy)
    far = [
        leg("fore", (f[0] + 2, f[1] - 1), ff[1][:2], True, ff[1][2]),
        leg("hind", (h[0] + 2.5, h[1] - 1), hh[1][:2], True, hh[1][2]),
    ]
    near = [leg("fore", f, ff[0][:2], False, ff[0][2]), leg("hind", h, hh[0][:2], False, hh[0][2])]
    return far, near


def pose(ff, hh, head=(0, 0), dy=0, tail=TAIL, gear=(), over=(), headpart=HEAD):
    far, near = legs(ff, hh, dy=dy)
    return frame(
        far,
        [tail.moved(0, dy), BODY.moved(0, dy)],
        near + [g.moved(0, dy) for g in gear],
        [headpart.moved(head[0], head[1] + dy)] + [o.moved(head[0], head[1] + dy) for o in over],
    )


def stand(**k):
    return pose([(20, 19, 0), (24, 18, 0)], [(4, 19, 0), (8.4, 18, 0)], **k)


# walk: a hoof's round in six: ahead on the ground, under, behind, lifted, passing, reaching
def W(x, k):
    return [(x + 3.5, 19, 0), (x + 0.5, 19, 0), (x - 3, 19, 0), (x - 4, 18, 1), (x + 1, 17, 1), (x + 3.5, 18, -1)][
        k % 6
    ]


def up(t):
    return (t[0], t[1] - 1, t[2])


def walk(**k):
    out = []
    for i in range(6):
        out.append(
            pose(
                [W(20.5, i + 4), up(W(24, i + 1))],
                [W(4.5, i), up(W(8, i + 3))],
                head=(0, [0, 1, 0, 0, 1, 0][i]),
                dy=[0, -1, 0, 0, -1, 0][i],
                **k
            )
        )
    return out


def run(**k):
    # near fore, far fore, near hind, far hind, lift, head
    P = [
        ([(28, 17, -1), (31, 14, -1)], [(-3, 17, 1), (-1, 18, 1)], -2, (1, 0)),
        ([(24, 19, 0), (30, 17, -1)], [(-4, 14, 1), (-2, 15, 1)], -1, (1, 1)),
        ([(19, 19, 0), (25, 18, 0)], [(3, 15, 1), (5, 14, 1)], 0, (1, 2)),
        ([(15, 16, 1), (19, 17, 1)], [(9, 17, -1), (13, 16, -1)], -2, (0, 1)),
        ([(17, 14, 1), (20, 13, 1)], [(9, 19, 0), (13, 18, 0)], -1, (0, 0)),
        ([(23, 14, 1), (27, 13, -1)], [(3, 19, 0), (7, 18, 0)], -1, (0, -1)),
    ]
    return [pose(f, h, head=hd, dy=dy, tail=TAIL_FLY.moved(0, i % 2), **k) for i, (f, h, dy, hd) in enumerate(P)]


SADDLE = Part(
    9,
    1,
    """
.A.....A..
.AAaaaAAA.
bBBBBBBBBb
bBAAAAABBb
bBBAAABBBb
bBBBAABBBb
.bbbddbbb.
....d.....
...ddd....
""",
)
BRIDLE = Part(
    16,
    -10,
    """
...................
...................
...................
...................
.........R.........
.........R.........
.........R.........
.........R..R......
........RRRRR......
......RR...R.......
.....R.............
....R..............
...R...............
""",
)

PACK = Part(
    1,
    0,
    """
.OQQQQQO.
OQQQQQQQo
.KKNKKNK.
KKKNKKNKK
KKKNKKNKK
KKooKKooK
KKKKKKKKK
NKKKKKKKN
.NNNNNNN.
""",
)

NEIGH = Part(
    16,
    -12,
    """
.......x..x.........
......xxyxx.........
......xxyCCC....pp..
.....ttCCCCCF.CCppP.
....ttTCCEeCFFFCpnP.
....tTTCCeeCCFFCzz..
...ttTcCCCCCCCCZZ...
...tTTcCCCCCCCqqq...
..ttT11cCCCCqqqq....
..tTT111ccccv.......
.ttTT1111cc.........
.tTT11111c..........
.tTT1111112.........
ttT11111122.........
tTT11111122.........
tT111111222.........
.T11111122..........
..111112............
""",
)
GRAZE = Part(
    18,
    3,
    """
.111.........
11111........
t111111......
tT111122.....
.tT11112.....
.ttT1112.....
..tTcCCC.....
..ttcCCCxx...
...tTCCCCxx..
....tCeECCF..
....cCeeCFF..
.....CCCCFF..
.....cCCCCpp.
......vCCpPP.
......vCppnp.
.......vqpp..
""",
)
SWISH = Part(
    -5,
    1,
    """
....ttttt
..tttTTT.
.ttTT....
ttTT.....
tTT......
.TTT.....
..TT.....
""",
)


def idle(**k):
    return [
        stand(head=(0, 2), **k),
        eat(0, TAIL, k),
        eat(1, SWISH, k),
        eat(0, TAIL, k),
        stand(head=(0, 1), tail=SWISH, **k),
        stand(tail=TAIL_OUT, **k),
    ]


# the bridle on a head down
BRIDLE_DOWN = Part(
    18,
    3,
    """
.............
.............
.............
.............
.............
.............
.............
.............
.............
.............
.............
......R......
.......R.R...
.......RR....
.......R.....
.............
""",
)


def eat(dy, tail, k):
    return pose(
        [(22, 19, 0), (25, 18, 0)],
        [(4, 19, 0), (8.4, 18, 0)],
        headpart=GRAZE.moved(0, dy),
        tail=tail,
        gear=k.get("gear", ()),
        over=[BRIDLE_DOWN.moved(0, dy)] if k.get("over") else (),
    )


def neigh(**k):
    return [
        stand(head=(0, -1), **k),
        stand(headpart=NEIGH, **_no(k)),
        stand(headpart=NEIGH.moved(0, -1), tail=TAIL_OUT, **_no(k)),
    ]


def _no(k):
    """Without the bridle."""
    return dict(k, over=())


LYING = Part(
    0,
    8,
    """
......ssss................
....ss1111ss......sss.....
...s11111111ssssss1111....
..111111111111111111112...
.21111111111111111111222..
2222111111111111112222222.
22222221111111112222222222
2222222222222222222222222.
2222232222222222222222333.
3222233333333333322233333.
.3LLLL33333333333LLLL33...
..HHLLLL.44444.HHLLLLL....
""",
    "side",
    (-2, 0),
)
TAIL_LY = Part(
    -3,
    12,
    """
...tt
..ttT
.ttT.
ttTT.
ttT..
tTTT.
.TTTT
""",
)


def lying(**k):
    g = [p.moved(0, 7) for p in k.get("gear", ())]
    o = k.get("over", ())

    def f(dy, hp):
        return frame([], [TAIL_LY, LYING] + g, [], [hp.moved(0, dy)] + [p.moved(0, dy) for p in o])

    return [f(7, HEAD), f(10, shut(HEAD))]


def hurt(**k):
    return [
        pose(
            [(23, 15, 1), (26, 16, 1)],
            [(4, 19, 0), (8.4, 18, 0)],
            headpart=shut(NEIGH).moved(-1, -1),
            dy=-1,
            tail=TAIL_FLY,
            **_no(k)
        ),
        pose(
            [(21, 19, 0), (25, 18, 0)],
            [(2, 19, 0), (7, 18, 0)],
            head=(-1, 3),
            dy=1,
            tail=TAIL_OUT,
            headpart=shut(HEAD),
            **k
        ),
        stand(head=(0, 1), tail=TAIL_OUT, **k),
    ]


ROLLED = Part(
    -1,
    10,
    """
.......ssssss.....ssss....
....sss111111sssss1111ss..
..11111111111111111111112.
.2221111111111111111112222
22222222222222222222222222
22222222222222222222222222
.222333322222222222333322.
..3333444444444444443333..
""",
    "side",
    (-3, 0),
)
DOWN = Part(
    20,
    9,
    """
.ttTTT............
ttTT111..xx.......
tT111111CxxCC.....
.1111111CCCCCCF...
.2111112CCkkCCFFpp
..22222cCCCCCCCCpnP
....222.cvvCCCppPP
..........vvvvqqq.
""",
)


def fallen(dy):
    far = []
    near = []
    for x in (4, 20):
        c = {}
        raster(c, (x + 3, 16), (x + 8, 17), 2, "33")
        raster(c, (x + 8, 17), (x + 12, 16), 2, "ll")
        c[x + 13, 16] = "G"
        c[x + 13, 17] = "G"
        far.append(part(c).moved(0, dy))
        c = {}
        raster(c, (x, 17), (x + 5, 18), 2, "22")
        raster(c, (x + 5, 18), (x + 9, 18), 2, "Ll")
        c[x + 10, 18] = "H"
        c[x + 10, 17] = "H"
        near.append(part(c).moved(0, dy))
    return frame(far, [TAIL_LY.moved(-2, 1 + dy), ROLLED.moved(0, 1 + dy)], near, [DOWN.moved(1, 1 + dy)])


def death():
    return [
        pose(
            [(21, 19, 0), (25, 18, 0)], [(3, 19, 0), (8, 18, 0)], head=(0, 2), dy=1, headpart=shut(HEAD), tail=TAIL_OUT
        ),
        pose(
            [(22, 19, 1), (26, 18, 1)], [(3, 19, 0), (8, 18, 0)], head=(1, 4), dy=4, headpart=shut(HEAD), tail=TAIL_OUT
        ),
        lying()[1],
        fallen(-1),
        fallen(0),
    ]


def frames(gear=(), over=()):
    k = dict(gear=gear, over=over)
    return {
        "stand": [stand(**k)],
        "walk": walk(**k),
        "idle": idle(**k),
        "call": neigh(**k),
        "lie": lying(**k),
        "run": run(**k),
        "hurt": hurt(**k),
        "death": death(),
    }
