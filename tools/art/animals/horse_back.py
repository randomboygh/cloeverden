"""The horse from behind: `frames(gear)` by states, as horse_side.py."""

from cattle import Part
from horse import frame
from horse_front import LYING, OUTL, OUTR, SPR, col

BODY = Part(
    2,
    1,
    """
....sssss....
..ss11111ss..
.11111111111.
1111112111111
1112222222111
2222222222222
2222222222222
2222222222222
2222223222222
3222233322223
3322233322233
.33.33333.33.
""",
    "back",
)
HEAD = Part(
    4,
    -9,
    """
.x.....x.
xxx...xxx
xxxtttxxx
.cCttTCc.
ccCttTCcc
ccCttTCcc
ccCttTCcc
.cCttTCc.
.c1ttT1c.
.11ttT11.
.12ttT21.
.22ttT22.
""",
)
TAIL = Part(
    6,
    2,
    """
.ttT.
tttTT
tttTT
tttTT
tttTT
tttTT
tttTT
tttTT
tttTT
tttTT
.ttT.
.ttT.
..T..
""",
)
TAIL_FLY = Part(
    5,
    -1,
    """
..tttt.
.ttttTT
tttttTT
ttttTTT
tttttTT
.tttTTT
..ttTT.
..tTT..
...T...
""",
)


def pose(l=0, r=0, dy=0, head=0, fore=(0, 0), gear=(), tail=TAIL, tx=0, over=()):
    legs = [
        Part(3, 11 + dy, col(9 - dy + l)),
        Part(11, 11 + dy, "\n".join(x[::-1] for x in col(9 - dy + r).split("\n"))),
    ]
    far = [Part(6, 11 + dy, col(8 - dy - fore[0], True)), Part(9, 11 + dy, col(8 - dy - fore[1], True))]
    return frame(
        far,
        [HEAD.moved(0, dy + head), BODY.moved(0, dy)] + [g.moved(0, dy) for g in gear],
        legs,
        [tail.moved(tx, dy)] + [o.moved(0, dy) for o in over],
        y=-1,
    )


def stand(**k):
    return pose(**k)


def walk(head=0, **k):
    L = [-1, 0, 1, 0, -2, -2]
    return [
        pose(
            L[f],
            L[(f + 3) % 6],
            [0, -1, 0, 0, -1, 0][f],
            head + [0, 1, 0, 0, 1, 0][f],
            ((0, 0, 0, 2, 2, 0)[f], (0, 0, 0, 2, 2, 0)[(f + 3) % 6]),
            tx=[0, 1, 1, 0, -1, -1][f],
            **k
        )
        for f in range(6)
    ]


def run(head=0, **k):
    L = [1, -2, -5, -3, 0, 1]
    R = [0, -4, -5, -1, -1, 1]
    dy = [-2, -1, 0, -2, -1, -1]
    return [
        pose(
            L[f],
            R[f],
            dy[f],
            head + [0, 1, 2, 1, 0, 0][f],
            [(3, 3), (1, 2), (0, 0), (0, 1), (3, 3), (4, 4)][f],
            tail=TAIL_FLY.moved(0, f % 2),
            **k
        )
        for f in range(6)
    ]


SADDLE = Part(
    1,
    0,
    """
.....AAAAA.....
...AAAAAAAAA...
..BBAaaaaaABB..
.bBBB.....BBBb.
.BBB.......BBB.
.BBB.......BBB.
.BBB.......BBB.
.bbb.......bbb.
..d.........d..
.dd.........dd.
""",
)
PACK = Part(
    -1,
    1,
    """
....OQQQQQQQQQO....
...OQQoQQQQQoQQO...
.KKKOOOOOOOOOOOKKK.
KKKK...........KKKK
KKKK...........KKKK
KoKK...........KKoK
KKKK...........KKKK
NKKK...........KKKN
.NNN...........NNN.
""",
)
LYB = Part(-1, 9, LYING.rows, "back", (-3, 0))
TLY = Part(
    6,
    12,
    """
.tt....
tttT...
ttttT..
.ttttTT
..tttTT
...TTT.
""",
)
SW = Part(
    6,
    2,
    """
.ttT......
tttTTt....
.ttttTTt..
...tttTTt.
.....ttTTT
......ttTT
......ttTT
.......tTT
........T.
""",
)


def frames(gear=(), over=()):
    k = dict(gear=gear, over=over)

    def ly(d):
        return frame([], [HEAD.moved(0, d), LYB] + [g.moved(0, 7) for g in gear], [], [TLY], y=-1)

    return {
        "stand": [stand(**k)],
        "walk": walk(**k),
        "idle": [
            pose(head=3, **k),
            pose(head=9, **k),
            pose(head=9, tail=SW, **k),
            pose(head=9, **k),
            pose(head=1, tail=SW, **k),
            pose(tx=1, **k),
        ],
        "call": [pose(head=-1, **k), pose(head=-2, **k), pose(head=-3, tx=1, **k)],
        "lie": [ly(5), ly(8)],
        "run": run(**k),
        "hurt": [pose(0, -3, -1, -2, tail=SW, **k), pose(0, 0, 1, 3, tail=SW, **k), pose(head=1, **k)],
        "death": [
            pose(0, -2, 1, 2, tail=SW),
            pose(0, 0, 4, 3, tail=TAIL_FLY.moved(0, 3)),
            ly(8),
            frame([], [HEAD.moved(0, 9), Part(-2, 11, SPR.rows, "back", (-3, 0))], [OUTL, OUTR], [TLY], y=-1),
            frame(
                [], [HEAD.moved(0, 10), Part(-2, 12, SPR.rows, "back", (-3, 0))], [OUTL, OUTR], [TLY.moved(0, 1)], y=-1
            ),
        ],
    }
