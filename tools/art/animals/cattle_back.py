"""The cow and the bull from the back: the rump and the tail before all, the head far behind (the kit and the coats are in
cattle.py)."""
from cattle import Part, frame, rows

HEAD = Part(0, 0, """
.h.............h.
hh.............hh
hj...ccccccc...jh
jjj.ccccccccc.jjj
.jjjcccccccccjjj.
xxx.ccccccccc.xxx
xxxxcccccccccxxxx
.xxxcccccccccxxx.
""")
BULL_HEAD = Part(-1, 1, """
..h...............h..
.hh.....cCcCc.....hh.
.hhj...ccccccc...jhh.
..hjjj.ccccccc.jjjh..
...jjjcccccccccjjj...
.xxx..ccccccccc..xxx.
.xxxx.ccccccccc.xxxx.
..xxxcccccccccccxxx..
""")
BODY = Part(1, 4, """
....sssssss....
..ss1111111ss..
.1111111111111.
111111222111111
222222222222222
222222222222222
222222333222222
222222333222222
222222333222222
322223333322223
332233333332233
.3333333333333.
""", "back")
BULL_BODY = Part(1, 3, """
....sssssss....
..ss1111111ss..
.1111111111111.
111111111111111
111111222111111
222222222222222
222222222222222
222222333222222
222222333222222
222222333222222
322223333322223
332233333332233
.3333344433333.
""", "back", (0, -1))
UDDER = Part(5, 13, """
.uuuuu.
uuuuuuu
uUuuuUu
.u...u.
""")
MILKED = Part(6, 13, """
.uuu.
uuUuu
.U.U.
""")
TAIL = Part(7, 5, """
.W..
VWw.
VWwV
VWwV
VWwV
.WwV
.WwV
.WwV
.WwV
tttT
tttT
ttTT
.TT.
""")
TAIL_RIGHT = Part(7, 5, """
.W.......
VWw......
.VWww....
..VWww...
...VWwwV.
.....WwV.
.....Ww..
......tt.
.....tttT
.....ttTT
......TT.
""")
TAIL_UP = Part(7, 4, """
....WWWw...
..WWww.WWw.
.WW.....WW.
WW......Ww.
........tt.
.......tttT
.......ttTT
........TT.
""")
TAIL_LEFT = TAIL_RIGHT.mirrored(17)
LEG = rows("""
2222
222.
222.
LLl.
LLl.
HHH.
""")
# The leg set down ahead, further from us; left behind, nearer; lifted, the sole showing.
AHEAD = rows("""
2222
222.
LLl.
LLl.
HHH.
""")
BEHIND = rows("""
2222
222.
222.
LLl.
LLl.
LLl.
HHH.
""")
LIFTED = rows("""
2222
222.
LLl.
GHG.
GGG.
""")
TUCKED = rows("""
2222
LLl.
GHG.
""")
FORE = [Part(5, 15, """
33
33
33
ll
GG
"""), Part(10, 15, """
33
33
33
ll
GG
""")]


class Beast:
    """What a cow or a bull is drawn of from the back."""

    def __init__(self, body, head, udder=None):
        self.body, self.head, self.udder = body, head, udder

    def trunk(self, dy=0):
        return [self.body.moved(0, dy)] + ([self.udder.moved(0, dy)] if self.udder else [])


BULL = Beast(BULL_BODY, BULL_HEAD)
BEASTS = {"cow": Beast(BODY, HEAD, UDDER), "milked": Beast(BODY, HEAD, MILKED), "bull": BULL}


def legs(left=LEG, right=LEG, dl=0, dr=0):
    """The hind legs, each `dl` and `dr` rows lower."""
    return [Part(2, 14 + dl, left, "hind"), Part(11, 14 + dr, [s[::-1] for s in right], "hind")]


def pose(b, head=0, tail=TAIL, left=LEG, right=LEG, dy=0, fore=FORE, y=0):
    """The beast with its head `head` lower than it stands (None: down at the grass, out of sight)."""
    behind = [] if head is None else [b.head.moved(0, head)]
    return frame(fore, behind + b.trunk(dy), legs(left, right), [tail.moved(0, dy)], y=y)


def walk(b):
    step = [AHEAD, LEG, BEHIND, BEHIND, LIFTED, LIFTED]
    rise = [0, -1, 0, 0, -1, 0]
    nod = [1, 0, 0, 1, 0, 0]
    tails = [TAIL, TAIL.moved(1), TAIL.moved(1), TAIL, TAIL.moved(-1), TAIL.moved(-1)]
    return [pose(b, nod[f], tails[f], step[f], step[(f + 3) % 6], rise[f], y=-1) for f in range(6)]


def idle(b):
    return [pose(b, 3), pose(b, None), pose(b, None, TAIL_RIGHT), pose(b, None, TAIL_UP), pose(b, 1, TAIL_RIGHT),
            pose(b, 0, TAIL_LEFT)]


def moo(b):
    return [pose(b, -1), pose(b, -2, TAIL_RIGHT), pose(b, -3, TAIL_RIGHT)]


LYING = Part(-1, 9, """
.....sssssssss.....
...ss111111111ss...
..111111111111111..
.11111111111111111.
2222222222222222222
2222222222222222222
2222222222222222222
2222222222222222222
3222222233322222223
33LLLL3333333LLLL33
.LLLHHH44444HHHLLL.
""", "back", (-2, 0))
TAIL_LYING = Part(7, 11, """
.W......
VWw.....
.VWww...
...Wwww.
.....Www
....tttT
....ttTT
.....TT.
""")


def lying(b):
    return [frame([], [b.head.moved(0, 4), LYING], [], [TAIL_LYING]), frame([], [b.head.moved(0, 7), LYING], [], [TAIL_LYING])]


def run(b):
    lift = [-2, -1, 0, -2, -1, -1]
    left = [(LIFTED, 0), (LIFTED, -1), (TUCKED, 0), (AHEAD, -1), (AHEAD, 0), (BEHIND, 0)]
    right = [(BEHIND, -1), (LIFTED, 0), (TUCKED, 0), (TUCKED, 0), (AHEAD, 0), (LEG, 0)]
    head = [0, 1, 2, 0, 0, 0]
    tails = [TAIL_UP, TAIL_UP.moved(0, 1), TAIL_UP, TAIL_UP.moved(0, -1), TAIL_UP, TAIL_UP]
    out = []
    for f in range(6):
        fore = [p.moved(0, -2 if f in (0, 3, 5) else 0) for p in FORE]
        hind = legs(left[f][0], right[f][0], left[f][1], right[f][1])
        out.append(frame(fore, [b.head.moved(0, head[f])] + b.trunk(lift[f]), hind, [tails[f].moved(0, lift[f])], y=-1))
    return out


def butt(b):
    """The bull's blow with its horns, as from the side."""
    return [pose(b, None, TAIL_RIGHT), pose(b, 4, TAIL_UP, dy=1), pose(b, None, TAIL_UP, LEG, LEG, -1),
            pose(b, -2, TAIL_UP, LEG, AHEAD, -2), pose(b, 1, TAIL_RIGHT)]


def hurt(b):
    return [pose(b, -3, TAIL_UP, LEG, LIFTED, -1), pose(b, 3, TAIL_UP, LEG, LEG, 1), pose(b, 1, TAIL_RIGHT)]


SPRAWLED = Part(-2, 11, """
......sssssssss......
....ss111111111ss....
..ss1111111111111ss..
.1111111111111111111.
222222222222222222222
222222222222222222222
322222222333222222223
.3333333333333333333.
...3333344444333333..
""", "back", (-3, 0))
OUT_LEFT = Part(-4, 17, """
...222
.LLL2.
HHLL..
""", "hind")
OUT_RIGHT = Part(15, 17, """
222...
.2LLL.
..LLHH
""", "hind")
TAIL_DEAD = Part(7, 13, """
.W....
VWw...
.VWwV.
...WwV
...ttT
...ttT
....TT
""")


def death(b):
    knees = [Part(1, 17, ".2222\nLLLL.\nHHLL.", "hind"), Part(11, 17, "2222.\n.LLLL\n.LLHH", "hind")]
    return [pose(b, 2, TAIL_UP, LEG, LIFTED, 1),
            frame([], [b.head.moved(0, 6)] + b.trunk(3), knees, [TAIL_RIGHT.moved(0, 3)]),
            lying(b)[1],
            frame([], [b.head.moved(0, 8), SPRAWLED.moved(0, -1)], [OUT_LEFT, OUT_RIGHT], [TAIL_DEAD.moved(0, -1)]),
            frame([], [b.head.moved(0, 9), SPRAWLED], [OUT_LEFT, OUT_RIGHT], [TAIL_DEAD])]


def frames(b):
    """All the frames of the beast from the back, by the state they are of."""
    out = {"stand": [pose(b)], "walk": walk(b), "idle": idle(b), "moo": moo(b), "lie": lying(b), "run": run(b), "hurt": hurt(b),
           "death": death(b)}
    if b is BULL:
        out["butt"] = butt(b)
    return out
