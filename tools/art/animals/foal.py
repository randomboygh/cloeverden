"""The foal: `side()`, and `views(front)` from the front or from behind, by states as the horse's."""

from cattle import Part
from horse import frame, joint, part, raster, shut


def fleg(kind, hip, hoof, far=False, curl=0):
    c = {}
    ank = (hoof[0], hoof[1] - 1)
    fore = kind == "fore"
    j = joint(hip, ank, *((3.2, 3.4, 1) if fore else (3.4, 3.6, -1)))
    raster(c, hip, j, (3, 2) if fore else (4, 2), "23")
    raster(c, j, ank, 2, "Ll")
    hx, hy = round(ank[0]), hoof[1]
    for a, b in {0: [(-1, 0), (0, 0)], 1: [(-1, -1), (-2, -1), (-1, 0)], -1: [(0, 0), (1, 0), (1, -1)]}[curl]:
        c[hx + a, hy + b] = "H"
    return part(c, far, "")


BODY = Part(
    3,
    7,
    """
..ssss...ss...
.s1111sss11s..
s1111111111112
11111111111122
22222222222222
222222222222.3
.2233333332233
""",
    "small",
)
HEAD = Part(
    12,
    -1,
    """
......x.....
.....xyx....
....tCCC....
...tTCCCFF..
...tCCEeFFF.
..tTcCeeCFpp
..tTcCCCCpnP
..t11cvCCqq.
.tT111......
.t11112.....
..11112.....
..1112......
""",
)
SHUT = Part(12, -1, [r.replace("Ee", "CC").replace("ee", "kk") for r in HEAD.rows])
CRY = Part(
    12,
    -2,
    """
......x.....
.....xyx..pp
....tCCCFFPn
...tTCEeFFzz
...tCCeeCZZ.
..tTcCCCCqq.
..tTcCCqq...
..t11cv.....
.tT111......
.t11112.....
..11112.....
..11112.....
..1112......
""",
)
GRAZE = Part(
    13,
    8,
    """
.11........
1111.......
T1111......
.t1112.....
.TcCCxx....
..tCCCxx...
...CEeCF...
...CeeCFF..
...cCCCFpp.
....vCCppP.
.....vqpp..
""",
)
TAIL = Part(0, 8, ".tt\nttT\ntT.\ntT.\ntT.\n.T.")
TAIL_UP = Part(-3, 6, "..tt.\n.ttTt\nttT..\ntT...\n.T...")
F, HI = (14.5, 12.5), (5, 12.5)


def pose(ff, hh, hd=(0, 0), dy=0, tail=TAIL, head=HEAD):
    far = [
        fleg("fore", (F[0] + 1.5, F[1] - 1 + dy), ff[1][:2], True, ff[1][2]),
        fleg("hind", (HI[0] + 2, HI[1] - 1 + dy), hh[1][:2], True, hh[1][2]),
    ]
    near = [
        fleg("fore", (F[0], F[1] + dy), ff[0][:2], False, ff[0][2]),
        fleg("hind", (HI[0], HI[1] + dy), hh[0][:2], False, hh[0][2]),
    ]
    return frame(far, [tail.moved(0, dy), BODY.moved(0, dy)], near, [head.moved(hd[0], hd[1] + dy)])


ST = ([(15, 19, 0), (17.6, 18, 0)], [(4.6, 19, 0), (8, 18, 0)])


def side():
    st = lambda **k: pose(*ST, **k)
    W = lambda x, k: [
        (x + 2.5, 19, 0),
        (x + 0.5, 19, 0),
        (x - 2, 19, 0),
        (x - 3, 18, 1),
        (x + 0.5, 17, 1),
        (x + 2.5, 18, -1),
    ][k % 6]
    up = lambda t: (t[0], t[1] - 1, t[2])
    walk = [
        pose(
            [W(15, i + 4), up(W(17, i + 1))],
            [W(5, i), up(W(7.5, i + 3))],
            hd=(0, [0, 1, 0, 0, 1, 0][i]),
            dy=[0, -1, 0, 0, -1, 0][i],
        )
        for i in range(6)
    ]
    P = [
        ([(21, 17, -1), (23, 15, -1)], [(-1, 17, 1), (1, 18, 1)], -2, (1, 0)),
        ([(18, 19, 0), (22, 17, -1)], [(-1, 15, 1), (1, 16, 1)], -1, (1, 1)),
        ([(14, 19, 0), (18, 18, 0)], [(4, 16, 1), (6, 15, 1)], 0, (1, 1)),
        ([(12, 16, 1), (14, 17, 1)], [(9, 17, -1), (12, 16, -1)], -2, (0, 1)),
        ([(13, 15, 1), (16, 14, 1)], [(8, 19, 0), (11, 18, 0)], -1, (0, 0)),
        ([(17, 15, 1), (20, 14, -1)], [(4, 19, 0), (7, 18, 0)], -1, (0, -1)),
    ]
    run = [pose(f, h, hd=d, dy=y, tail=TAIL_UP) for f, h, y, d in P]
    LY = Part(
        2,
        13,
        "..ssss...ss...\n.s1111sss11ss.\ns1111111111112\n22222222222222\n2222222222222.\n3LLL333333LLL.\n.HHLL4444HHLL.",
        "small",
    )
    lie = [
        frame([], [TAIL.moved(-1, 6), LY], [], [HEAD.moved(0, 6)]),
        frame([], [TAIL.moved(-1, 6), LY], [], [SHUT.moved(0, 8)]),
    ]

    def fall(dy):
        far = [Part(8, 14 + dy, "33...\n.3lll\n...lG"), Part(17, 14 + dy, "33...\n.3lll\n...lG")]
        near = [Part(5, 16 + dy, "22...\n.2LLL\n...LH"), Part(14, 16 + dy, "22...\n.2LLL\n...LH")]
        return frame(
            far,
            [
                TAIL.moved(-2, 7 + dy),
                Part(
                    1,
                    12 + dy,
                    "...ssssssss....\n..111111111111.\n.22222222222222\n222222222222222\n.2233333333322.\n..33444444433..",
                    "small",
                ),
            ],
            near,
            [Part(14, 10 + dy, "tTT..x......\n1111xyCC....\n11111CCCFF..\n.1112CkkFFpp\n..22cCCCCCpn\n....cvvCCqq.")],
        )

    return {
        "stand": [st()],
        "walk": walk,
        "idle": [
            st(hd=(0, 2)),
            pose([(16.5, 19, 0), (18.5, 18, 0)], ST[1], head=GRAZE),
            pose([(16.5, 19, 0), (18.5, 18, 0)], ST[1], head=GRAZE.moved(0, 1), tail=TAIL_UP),
            pose([(16.5, 19, 0), (18.5, 18, 0)], ST[1], head=GRAZE),
            st(hd=(0, 1), tail=TAIL_UP),
            st(),
        ],
        "call": [st(hd=(0, -1)), st(head=CRY), st(head=CRY.moved(0, -1), tail=TAIL_UP)],
        "lie": lie,
        "run": run,
        "hurt": [
            pose([(17, 16, 1), (19, 17, 1)], ST[1], dy=-1, head=CRY, tail=TAIL_UP),
            st(hd=(-1, 2), head=SHUT),
            st(hd=(0, 1)),
        ],
        "death": [
            st(hd=(0, 2), head=SHUT),
            pose([(16, 19, 1), (19, 18, 1)], ST[1], dy=3, hd=(1, 2), head=SHUT),
            lie[1],
            fall(-2),
            fall(-1),
        ],
    }


def leg(n, far=False):
    return "\n".join((["22"] * (n - 3) + ["LL"] * 2 + ["HH"]) if not far else ["3"] * (n - 2) + ["l"] + ["G"])


FB = Part(4, 7, "..sssss..\n.1111111.\n112222211\n222222222\n222222222\n322222223\n.3344433.", "smallfront")
FH = Part(
    4,
    -1,
    """
x.......x
xy.ttt.yx
.xCtTtCx.
.CCCtCCC.
.CCFFFCC.
.EeFFFeE.
.eeFFFee.
.vCFFFCv.
..CpPpC..
..pnPnp..
...qqq...
""",
)
FC = Part(4, -2, "\n".join(FH.rows[:9] + ["..pnPnp..", "..pzzzp..", "..czZzc..", "...qqq..."]))
BB = Part(4, 6, "...sss...\n.s11111s.\n111111111\n111222111\n222222222\n222222222\n322232223\n.3332333.", "smallback")
BH = Part(4, -2, "x.......x\nxx.ttt.xx\n.xCtTtCx.\n.CCtTCCc.\n.CCtTCCc.\n.cCtTCCc.\n..1tTc1..\n..1tT11..\n..2tT22..")
BT = Part(7, 7, ".t.\nttT\nttT\nttT\nttT\nttT\n.T.\n.T.")
BS = Part(7, 6, ".tt..\nttTt.\nttTTt\n...tT\n...tT\n....T")
FT = Part(12, 6, ".tt\ntTt\n..T\n..T")


def views(front):
    body, head, cry = (FB, FH, FC) if front else (BB, BH, BH.moved(0, -1))

    def p(l=0, r=0, dy=0, hd=0, far=(0, 0), head=head, tail=False, y=0):
        L = [Part(4, 13 + dy, leg(7 - dy + l)), Part(11, 13 + dy, leg(7 - dy + r))]
        fr = [Part(6, 13 + dy, leg(6 - dy - far[0], True)), Part(10, 13 + dy, leg(6 - dy - far[1], True))]
        if front:
            return frame(
                fr,
                ([FT] if tail else []) + [body.moved(0, dy)],
                L,
                [Part(6, 5 + dy, "22222\n22222\n22222"), head.moved(0, dy + hd)],
                y=-1,
            )
        return frame(fr, [head.moved(0, dy + hd), body.moved(0, dy)], L, [(BS if tail else BT).moved(0, dy)], y=-1)

    G = [1, 0, -1, -1, -2, -1]
    R1 = [-2, 1, 0, -2, -3, -3]
    R2 = [-3, -1, 1, 0, -3, -3]
    walk = [
        p(
            G[f],
            G[(f + 3) % 6],
            [0, -1, 0, 0, -1, 0][f],
            [0, 1, 0, 0, 1, 0][f],
            ((0, 0, 0, 1, 1, 0)[(f + 3) % 6], (0, 0, 0, 1, 1, 0)[f]),
        )
        for f in range(6)
    ]
    run = [
        p(
            R1[f],
            R2[f],
            [-2, -1, 0, -2, -1, -1][f],
            [0, 1, 1, 1, 0, 0][f],
            [(2, 2), (2, 2), (1, 1), (0, 0), (0, 0), (1, 1)][f],
            tail=not front,
        )
        for f in range(6)
    ]
    s = shut(head)
    LYB = Part(
        2,
        13,
        "...sssssss...\n..111111111..\n.11111111111.\n2222222222222\n2222222222222\n3LL3333333LL3\n.HHL44444LHH.",
        "",
    )

    def ly(h, d):
        return (
            frame([], [LYB], [], [h.moved(0, d)], y=-1)
            if front
            else frame([], [h.moved(0, d), LYB], [], [Part(7, 15, ".t..\nttT.\n.ttT\n..TT")], y=-1)
        )

    SP = Part(1, 14, "....sssssss....\n..11111111111..\n.1111111111111.\n222222222222222\n.3333333333333.")
    o = [Part(-1, 17, ".222\nLL..\nHH.."), Part(14, 17, "222.\n..LL\n..HH")]

    def sp(d):
        return (
            frame([], [SP.moved(0, d)], o, [s.moved(0, 8 + d)], y=-1)
            if front
            else frame([], [s.moved(0, 9 + d), SP.moved(0, d)], o, [Part(7, 16 + d, ".t..\nttT.\n.ttT")], y=-1)
        )

    low = 9 if front else 7
    return {
        "stand": [p()],
        "walk": walk,
        "idle": [p(hd=3), p(hd=low), p(hd=low, tail=True), p(hd=low), p(hd=1, tail=True), p()],
        "call": [p(hd=-1), p(head=cry), p(head=cry, hd=-1, tail=True)],
        "lie": [ly(head, 6), ly(s, 8)],
        "run": run,
        "hurt": [p(-2, 0, -1, 0, head=cry, tail=True), p(0, 0, 1, 2, head=s, tail=True), p(hd=1)],
        "death": [p(0, -1, 1, 1, head=s), p(0, 0, 3, 2, head=s), ly(s, 8), sp(-1), sp(0)],
    }
