"""The cow and the bull from the side, their heads to the right (the kit and the coats are in cattle.py). Both stand on the
same legs and make the same moves; what is their own is the body, the horns and how low the head is carried."""
from cattle import Part, frame

FACE = Part(20, 4, """
xxx.CCFFFF..
xyyxCCCFFFF.
.xxCCCEeFFfpP
..vCCCeeCppPP
..vCCCCCCppnP
..vCCCCCCpppq
...vvCCCqqqq.
....vvv.qqq..
""")
HORNS = Part(20, 0, """
.....h.h....
....hh.j....
....hj.j....
....jjjFF...
""")
BULL_FACE = Part(20, 4, """
xxx.CCFFFFF..
xyyxCCCFFFF..
.xxCCCEeFFffpP
..vCCCeeCCppPP
..vCCCCCCCppnP
..vvCCCCCCpppq
...vvCCCCqqqq.
...vvvvv.qqq..
....vvv.......
""")
BULL_HORNS = Part(20, 0, """
.....hh......
.....hhh.jj..
...jjhj.Jj...
...sjjsFFF...
""")
BODY = Part(3, 5, """
...ssss......ssssss....
..s1111ssssss1111111122
.1111111111111111111122
22111111111111111112222
22222211111111112222222
22222222222222222222222
22222322222222222232222
22222332222222222332223
32222333333222223333233
33333343333333333343333
.333.UU4444444433333.3.
""", "side")
BULL_BODY = Part(3, 4, """
.............ssssss....
...ssss...sss111111s...
..s1111sss1111111111ss.
.1111111111111111111122
22111111111111111111222
22222211111111111222222
22222222222222222222222
22222322222222222232222
22222332222222223332223
32222333333222233333233
33333343333333333343333
.333...4444444433333.3.
.......44.......3333...
""", "side", (0, -1))
UDDER = Part(8, 13, """
.uuuu.
uuuuuu
uuUuuU
.u..u.
""")
MILKED = Part(8, 14, """
.uuu
.U.U
""")
TAIL = Part(1, 6, """
.WW
WWW
WW.
W..
W..
W..
w..
tt.
tT.
tT.
.T.
""")
TAIL_OUT = Part(-1, 6, """
...WW
.WWWW
.WW..
WW...
W....
W....
w....
tt...
tT...
tT...
.T...
""")
TAIL_SWISH = Part(-3, 5, """
....WWW
..WWWWW
.WW....
WW.....
tt.....
tTt....
.TT....
""")
TAIL_RAISED = Part(-4, 3, """
..WWW..
.WWWWW.
.W..WWW
WW...WW
tt....W
tT.....
tT.....
.T.....
""")
FORE = Part(18, 14, """
2222
222.
222.
LLl.
LLl.
HHH.
""", "fore")
HIND = Part(3, 13, """
222223
222223
.2222.
.222..
..LL..
..LL..
..HHH.
""", "hind")
FAR_FORE = Part(22, 15, """
33
33
33
ll
GG
""")
FAR_HIND = Part(8, 15, """
333
33.
33.
ll.
GG.
""")
# The walk: the round of one leg, its hoof forward on the ground, under the body, behind; lifted there, passing under, reaching out.
WALK_FORE = [Part(18, 14, """
2222..
2222..
.222..
..LLl.
..LLl.
...HHH
""", "fore"), FORE, Part(16, 14, """
..2222
..222.
.222..
.LLl..
LLl...
HHH...
""", "fore"), Part(15, 14, """
...2222
..2222.
..222..
.LLl...
HHH....
""", "fore"), Part(17, 14, """
.2222
.222.
.222.
LLl..
HHH..
""", "fore"), Part(18, 14, """
2222..
2222..
.2222.
..LLl.
...HHH
""", "fore")]
WALK_HIND = [Part(3, 13, """
222223.
222223.
.22222.
..2222.
...LLl.
...LLl.
....HHH
""", "hind"), HIND, Part(1, 13, """
..222223
..222223
..2222..
.222....
.LL.....
LLl.....
HHH.....
""", "hind"), Part(0, 13, """
...222223
...222223
...2222..
..222....
.LLl.....
HHH......
""", "hind"), Part(2, 13, """
.222223
.222223
.2222..
.222...
.LLl...
.HHH...
""", "hind"), Part(3, 13, """
222223.
222223.
.22222.
..222..
...LLl.
....HHH
""", "hind")]


class Beast:
    """What a cow or a bull is drawn of from the side: the body, the head as it stands, the horns, the udder if it has one, and
    how many rows lower than the cow's its head is carried."""

    def __init__(self, body, face, horns, udder=None, low=0):
        self.body, self.face, self.horns, self.udder, self.low = body, face, horns, udder, low
        # How much lower the head lies on the ground.
        self.down = 20 - face.y - len(face.rows)

    def head(self, dx=0, dy=0):
        """The head as the beast stands, moved."""
        return [self.horns.moved(dx, dy + self.low), self.face.moved(dx, dy + self.low)]

    def asleep(self, dx=0, dy=0):
        """The same with its eye shut."""
        return [self.horns.moved(dx, dy + self.low), shut(self.face).moved(dx, dy + self.low)]

    def trunk(self, dx=0, dy=0, tail=None):
        out = [(tail or TAIL).moved(dx, dy), self.body.moved(dx, dy)]
        return out + [self.udder.moved(dx, dy)] if self.udder else out


BULL = Beast(BULL_BODY, BULL_FACE, BULL_HORNS, None, 1)
BEASTS = {"cow": Beast(BODY, FACE, HORNS, UDDER), "milked": Beast(BODY, FACE, HORNS, MILKED), "bull": BULL}


def shut(p):
    """The face with its eye shut."""
    return Part(p.x, p.y, [r.replace("Ee", "CC").replace("ee", "kk") for r in p.rows], p.spots, p.at)


def posed(b, head, tail=TAIL):
    """The beast standing, its head and its tail as given."""
    return frame([FAR_FORE, FAR_HIND], b.trunk(0, 0, tail), [FORE, HIND], head)


def walk(b):
    out = []
    rise = [0, -1, 0, 0, -1, 0]
    nod = [1, 0, 0, 1, 0, 0]
    tails = [TAIL, TAIL, TAIL_OUT, TAIL_OUT, TAIL_OUT, TAIL]
    for f in range(6):
        fore = (f + 5) % 6
        out.append(frame([WALK_FORE[(fore + 3) % 6].shaded(4), WALK_HIND[(f + 3) % 6].shaded(4)], b.trunk(0, rise[f], tails[f]),
                         [WALK_FORE[fore], WALK_HIND[f]], b.head(0, nod[f])))
    return out


GRAZING = Part(21, 5, """
.CC.........
CCCC........
CCCCC.......
CCCCCC......
cCCCCCxx....
.cCCCxyyC...
.vcCCCxxFF..
..vcCCCCFFF.
...vCCCCFFF.
...vCCCEeFF.
....CCCeeFF.
....vCCCCpp.
.....CCCppPP
.....vqppnPP
......qqppp.
""")
GRAZING_HORNS = Part(27, 7, """
.hh..
.jhh.
..jhh
""")
BULL_GRAZING_HORNS = Part(27, 6, """
.JJ...
..jJJ.
jhhh..
.jhhhh
....hh
""")


def grazing(b, dy=0):
    """The head down at the grass."""
    return [GRAZING.moved(0, dy), (BULL_GRAZING_HORNS if b is BULL else GRAZING_HORNS).moved(0, dy)]


def chewing(b):
    """The head up, the jaw to one side."""
    r = list(b.face.rows)
    r[6] = "." + r[6][:-1]
    return [b.horns.moved(0, b.low), Part(b.face.x, b.face.y + b.low, r)]


def idle(b):
    """It lowers its head, grazes three frames long, lifts it and chews, its tail at the flies."""
    return [posed(b, b.head(1, 4)), posed(b, grazing(b)), posed(b, grazing(b, -1), TAIL_OUT), posed(b, grazing(b), TAIL_SWISH),
            posed(b, b.head(0, 1), TAIL_OUT), posed(b, chewing(b), TAIL_SWISH)]


MOOING = [Part(20, 3, """
xxx.CCFFFFppP.
xyyxCCCFFFppPP
.xxCCCEeFFppnP
..vCCCeeCzzpp.
..vCCCCCCCZz..
..vCCCCCCqqq..
...vvCCCqqq...
....vvvv......
"""), Part(20, 1, """
.........ppP..
.....FFFFppPP.
xxx.CCFFFFppnP
xyyxCCCFFFppp.
.xxCCCEeFCzz..
..vCCCeeCCZz..
..vCCCCCCZZz..
..vCCCCCCqqqq.
..vvCCCCqqqq..
...vvvvv......
""")]
MOOING_HORNS = Part(19, -2, """
.h...j....
.hh..jj...
..hj.jj...
...jjjFFF.
""")
BULL_MOOING_HORNS = Part(19, -2, """
.hh...j...
.hhh.jj...
..jhjjJ...
...sjjsFF.
""")


def moo(b):
    horns = BULL_MOOING_HORNS if b is BULL else MOOING_HORNS
    wide = [horns.moved(0, b.low), MOOING[1].moved(0, b.low)]
    return [posed(b, [b.horns.moved(0, b.low - 1), MOOING[0].moved(0, b.low)]), posed(b, wide, TAIL_OUT),
            posed(b, [p.moved(0, -1) for p in wide], TAIL_OUT)]


LYING = Part(1, 9, """
.....ssss......ssss......
....s1111ssssss1111ss....
..1111111111111111111122.
.21111111111111111111222.
.222111111111111112222222
2222221111111111222222222
2222222222222222222322222
2222232222222222222332223
3222233333222222233333333
3LLLLL333333333333LLLLL3.
.HHLLLLL.44444.HHLLLLLL..
""", "side", (-2, 0))
BULL_LYING = Part(1, 8, """
...............ssss......
.....ssss....ss1111ss....
....s1111ssss11111111ss..
..1111111111111111111122.
.21111111111111111111222.
.222111111111111112222222
2222221111111111222222222
2222222222222222222322222
2222232222222222222332223
3222233333222222233333333
3LLLLL333333333333LLLLL3.
.HHLLLLL.44444.HHLLLLLL..
""", "side", (-2, -1))
TAIL_LYING = Part(-1, 13, """
..WW
.WW.
.W..
tt..
tT..
.TT.
""")


def lying(b):
    """Awake, its head up, and asleep."""
    trunk = [TAIL_LYING, BULL_LYING if b is BULL else LYING]
    return [frame([], trunk, [], b.head(0, 5)), frame([], trunk, [], b.asleep(1, b.down - b.low))]


GALLOP_FORE = [Part(18, 13, """
2222.....
22222....
.22222...
...22LLl.
.....LLHH
""", "fore"), Part(18, 14, """
2222...
2222...
.2222..
..LLl..
...LLl.
....HHH
""", "fore"), Part(16, 14, """
..2222
..222.
.2222.
.LLl..
LLl...
HHH...
""", "fore"), Part(14, 13, """
....2222
...22222
..2222..
.LLl....
HLl.....
HH......
""", "fore"), Part(17, 13, """
.2222..
.22222.
..2222.
...LLl.
...HHH.
""", "fore"), Part(18, 12, """
22222....
222222...
.222222..
...22LLl.
.....LLHH
""", "fore")]
GALLOP_HIND = [Part(-3, 12, """
......222222
....2222223.
..222222....
.LLl........
HLL.........
HH..........
""", "hind"), Part(-1, 12, """
....222222
...2222223
..22222...
.LLl......
.HHL......
.HH.......
""", "hind"), Part(2, 13, """
.222223.
.222222.
.222222.
...2222.
...LLl..
...HHH..
""", "hind"), Part(3, 12, """
222222....
2222222...
2222222...
..222222..
....LLLl..
......LHH.
""", "hind"), Part(4, 13, """
222222...
2222222..
.222222..
...2222..
....LLl..
.....LLl.
.....HHH.
""", "hind"), Part(-1, 12, """
....222222
....222223
...22222..
..2222....
.LLl......
.LLl......
LLl.......
HHH.......
""", "hind")]


def run(b):
    out = []
    lift = [-2, -1, 0, -2, -1, -1]
    head = [(2, -1), (2, 1), (1, 2), (1, 0), (1, -1), (2, -1)]
    for f in range(6):
        g = lift[f]
        far = [GALLOP_FORE[f].shaded(3, -1 if f in (0, 3) else 0), GALLOP_HIND[f].shaded(3, -1 if f in (0, 3) else 0)]
        near = [GALLOP_FORE[f], GALLOP_HIND[f]]
        if f in (0, 3):
            far = [p.moved(0, -1) for p in far]
            near = [p.moved(0, -1) for p in near]
        trunk = b.trunk(0, g, TAIL_RAISED)
        out.append(frame(far, trunk[:2] if f == 3 else trunk, near, b.head(*head[f])))
    return out


def butt(b):
    """The bull's: a warning with a hoof at the ground, a step back, the thrust, the toss of the horns, back to standing."""
    def low(dx, dy):
        return [p.moved(1 + dx, dy - 2) for p in grazing(b)]
    far, hind = [WALK_FORE[0].shaded(6), WALK_HIND[2].shaded(5)], WALK_HIND[2].moved(2)
    return [frame([FAR_FORE, FAR_HIND], b.trunk(0, 0, TAIL_SWISH), [WALK_FORE[3], HIND], low(0, 0)),
            frame([FAR_FORE.moved(-1), FAR_HIND], b.trunk(-2, 1, TAIL_RAISED), [FORE.moved(-1), HIND], low(-2, 1)),
            frame(far, b.trunk(3, 0, TAIL_RAISED), [WALK_FORE[0].moved(3), hind], low(4, 0)),
            frame(far, b.trunk(3, -1, TAIL_RAISED), [WALK_FORE[5].moved(3), hind], b.head(4, -3)),
            frame([FAR_FORE, FAR_HIND], b.trunk(1, 0, TAIL_SWISH), [FORE.moved(1), HIND], b.head(1, 1))]


def hurt(b):
    horns = BULL_MOOING_HORNS if b is BULL else MOOING_HORNS
    cry = [horns.moved(-1, b.low), shut(MOOING[1]).moved(-1, b.low)]
    return [frame([WALK_FORE[5].shaded(4), FAR_HIND], b.trunk(-1, -1, TAIL_SWISH), [WALK_FORE[4], HIND], cry),
            frame([FAR_FORE, WALK_HIND[2].shaded(4)], b.trunk(-1, 1, TAIL_SWISH), [FORE, HIND], b.asleep(-1, 3)),
            frame([FAR_FORE, FAR_HIND], b.trunk(0, 0, TAIL_OUT), [FORE, HIND], b.head(0, 2))]


KNEELING = Part(17, 17, """
.22222
LLLL22
HH....
""", "fore")
ROLLED = Part(0, 10, """
......ssssssssssssss......
...sss11111111111111ss....
..111111111111111111122...
.22211111111111111122222..
2222222222222222222222222.
2222222222222222222222222.
.2223333222222222233332...
..33344444444444444433....
""", "side", (-2, 0))
FALLEN_LEGS = [Part(2, 16, """
2222....
.2222L..
...LLLHH
.....LHH
""", "hind"), Part(18, 16, """
2222....
.2222L..
...LLLHH
.....LHH
""", "fore")]
FALLEN_FAR = [Part(5, 15, """
333.....
.333lll.
...3lllG
""") , Part(21, 15, """
333.....
.333lll.
...3lllG
""")]
DEAD_FACE = Part(22, 11, """
xx.CCFFFF...
xyxCCCFFFF..
.xCCCCCFFfpP
.vCCCkkCppPP
.vCCCCCCppnP
..vCCCCCpppq
..vvCCCqqqZ.
....vvv...Z.
""")


def death(b):
    """It staggers, goes down on its knees, lies down, rolls over on its side."""
    fallen = [TAIL_LYING.moved(-2, 0), ROLLED]
    head = [b.horns.moved(1, 7), DEAD_FACE]

    def up(parts):
        return [p.moved(0, -1) for p in parts]
    return [frame([FAR_FORE, FAR_HIND], b.trunk(0, 1, TAIL_SWISH), [WALK_FORE[2], HIND], b.asleep(0, 2)),
            frame([FAR_HIND], b.trunk(0, 3, TAIL_OUT), [KNEELING, HIND], b.asleep(1, 6)),
            lying(b)[1],
            frame(up(FALLEN_FAR), fallen, up(FALLEN_LEGS), up(head)),
            frame(FALLEN_FAR, [p.moved(0, 1) for p in fallen], FALLEN_LEGS, head)]


def frames(b):
    """All the frames of the beast from the side, by the state they are of."""
    out = {"stand": [posed(b, b.head())], "walk": walk(b), "idle": idle(b), "moo": moo(b), "lie": lying(b), "run": run(b),
           "hurt": hurt(b), "death": death(b)}
    if b is BULL:
        out["butt"] = butt(b)
    return out
