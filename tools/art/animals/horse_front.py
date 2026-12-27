"""The horse from the front: `frames(gear, over)` by states, as horse_side.py."""

from cattle import Part
from horse import frame, shut

BODY = Part(
    3,
    2,
    """
...sssss...
..s11111s..
.111111111.
11222222211
22222222222
22222222222
22222222222
32222222223
33222222233
33333333333
.334444433.
""",
    "front",
)
NECK = Part(
    5,
    -2,
    """
.33333.
2333332
2233322
2222222
2222222
.22222.
""",
)
HEAD = Part(
    4,
    -7,
    """
.x.....x.
xxy...yxx
xxytttyxx
.CttTttC.
CCCtTtCCC
CCCFtFCCC
CEeFFFeEC
CeeFFFeeC
vCCFFFCCv
.CCFFFCC.
.vCFFFCv.
..pPPPp..
.pPPPPPp.
.pnPPPnp.
..qqqqq..
""",
)


def col(n, far=False, lift=0):
    """A leg from the front, n rows long, its hoof lifted out of sight by lift."""
    u = (n + 1) // 2
    r = ["222"] * u + ["LLl"] * (n - u - 1) + ["HHH"]
    if far:
        r = ["33"] * u + ["ll"] * (n - u - 1) + ["GG"]
    return "\n".join(r)


def pose(l=(0, 0), r=(0, 0), dy=0, head=0, hind=(0, 0), gear=(), over=(), back=(), tail=None, face=None):
    """l, r: rows a fore leg reaches lower (ahead, nearer) or is lifted by."""
    legs = [Part(3, 11 + dy, col(9 - dy + l[0]), ""), Part(11, 11 + dy, col(9 - dy + r[0]), "")]
    far = [Part(5, 11 + dy, col(8 - dy - hind[0], True)), Part(10, 11 + dy, col(8 - dy - hind[1], True))]
    return frame(
        far,
        list(back) + [BODY.moved(0, dy)] + [g.moved(0, dy) for g in gear],
        legs,
        [NECK.moved(0, dy + max(0, head // 2)), (face or HEAD).moved(0, dy + head)]
        + [o.moved(0, dy + head) for o in over],
        y=-1,
    )


def stand(**k):
    return pose(**k)


def walk(head=0, **k):
    L = [1, 0, -1, -2, -3, -1]
    return [
        pose(
            (L[f], 0),
            (L[(f + 3) % 6], 0),
            [0, -1, 0, 0, -1, 0][f],
            head + [0, 1, 0, 0, 1, 0][f],
            ((0, 0, 0, 2, 2, 0)[(f + 3) % 6], (0, 0, 0, 2, 2, 0)[f]),
            **k
        )
        for f in range(6)
    ]


def run(head=0, **k):
    L = [-3, 1, 0, -2, -5, -5]
    R = [-5, -2, 1, 0, -4, -5]
    dy = [-2, -1, 0, -2, -1, -1]
    return [
        pose(
            (L[f], 0),
            (R[f], 0),
            dy[f],
            head + [0, 1, 2, 1, 0, 0][f],
            [(3, 3), (4, 4), (2, 2), (0, 0), (0, 0), (1, 1)][f],
            **k
        )
        for f in range(6)
    ]


SADDLE = Part(
    1,
    3,
    """
..BB.......BB..
.bBB.......BBb.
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
    3,
    """
.KKK...........KKK.
KKKK...........KKKK
KKKK...........KKKK
KoKK...........KKoK
KKKK...........KKKK
NKKK...........KKKN
.NNN...........NNN.
""",
)
BRIDLE = Part(
    4,
    -7,
    """
.........
.........
.........
.........
.RRRRRRR.
.........
.........
.........
R.......R
.R.....R.
.RRRRRRR.
.........
""",
)
CRY = Part(
    4,
    -9,
    """
.x.....x.
xxy...yxx
xxytttyxx
.CttTttC.
CCCtTtCCC
CEeFFFeEC
CeeFFFeeC
vCCFFFCCv
.CCpPpCC.
.vpPPPpv.
..pnPnp..
..pzzzp..
..czZzc..
..cqZqc..
...qqq...
""",
)
FLY = Part(
    13,
    3,
    """
.tt..
tttt.
.TtTt
...tT
...tT
....T
""",
)
LYING = Part(
    -1,
    9,
    """
.....sssssssss.....
...ss111111111ss...
..111111111111111..
.11111111111111111.
2222222222222222222
2222222222222222222
2222222222222222222
2222222222222222222
3322222222222222233
33LLL333333333LLL33
.LLLLHH44444HHLLLL.
""",
    "front",
    (-3, 0),
)


def lyf(dy, head, over=(), gear=()):
    return frame(
        [],
        [LYING.moved(0, 0)] + [g.moved(0, 6) for g in gear],
        [],
        [NECK.moved(0, dy + 2), head.moved(0, dy)] + [o.moved(0, dy) for o in over],
        y=-1,
    )


SPR = Part(
    -2,
    12,
    """
......sssssssss......
....ss111111111ss....
..ss1111111111111ss..
.1111111111111111111.
222222222222222222222
222222222222222222222
3222222222222222222233
.3333333333333333333.
""",
    "front",
    (-3, 1),
)
OUTL = Part(-4, 17, "..2222\nLLL22.\nHHL...", "")
OUTR = Part(15, 17, "2222..\n.22LLL\n...LHH", "")


def frames(gear=(), over=()):
    k = dict(gear=gear, over=over)
    H = HEAD
    return {
        "stand": [stand(**k)],
        "walk": walk(**k),
        "idle": [
            pose(head=3, **k),
            pose(head=9, **k),
            pose(head=10, back=[FLY], **k),
            pose(head=9, **k),
            pose(head=1, back=[FLY.moved(0, 1)], **k),
            pose(back=[FLY], **k),
        ],
        "call": [pose(head=-1, **k), pose(gear=gear, face=CRY), pose(head=-1, gear=gear, back=[FLY], face=CRY)],
        "lie": [lyf(6, H, over, gear), lyf(8, shut(H), over, gear)],
        "run": run(**k),
        "hurt": [
            pose((-3, 0), (0, 0), -1, -1, gear=gear, back=[FLY], face=shut(CRY)),
            pose(dy=1, head=3, back=[FLY], **k, face=shut(H)),
            pose(head=1, **k),
        ],
        "death": [
            pose((0, 0), (-2, 0), 1, 2, back=[FLY], face=shut(H)),
            pose((0, 0), (0, 0), 4, 3, face=shut(H)),
            lyf(8, shut(H)),
            frame([], [SPR.moved(0, -1)], [OUTL, OUTR], [shut(H).moved(0, 8)], y=-1),
            frame([], [SPR], [OUTL, OUTR], [shut(H).moved(1, 9)], y=-1),
        ],
    }
