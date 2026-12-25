"""The cow and the bull from the front (the kit and the coats are in cattle.py)."""
from cattle import Part, frame, rows

BODY = Part(1, 5, """
...sssssssss...
..111111111112.
.1111111111111.
222222222222222
222222222222222
222222222222222
222222222222222
222222222222222
322222222222223
332222222222233
.3333333333333.
..34443334443..
""", "front")
BULL_BODY = Part(0, 4, """
....sssssssss....
..sss1111111sss..
.s1111111111111s.
.222222222222222.
22222222222222222
22222222222222222
22222222222222222
22222222222222222
32222222222222223
33222222222222233
33322222222222333
.333333333333333.
..3444333334443..
""", "front", (-1, -1))
HEAD = Part(0, 0, """
.h.............h.
hh.............hh
hj...CFFFFFC...jh
jjj.CCFFFFFCC.jjj
.jjjCCFFFFFCCjjj.
xxx.CCCFFFCCC.xxx
xyyxCCCFFFCCCxyyx
.xxxCeECFCEeCxxx.
....CeeCFCeeC....
....CCCCFCCCC....
....vCppPppCv....
.....pPPPPPp.....
.....pnPPPnp.....
.....ppppppp.....
......qqqqq......
""")
BULL_HEAD = Part(-1, 1, """
..h...............h..
.hh.....sCsCs.....hh.
.hhj...sCFFFCs...jhh.
..hjjj.CFFFFFC.jjjh..
...jjjCCFFFFFCCjjj...
.xxx..CCFFFFFCC..xxx.
.xyyx.CCFFFFFCC.xyyx.
..xxxCCeECFCEeCCxxx..
.....CCeeCFCeeCC.....
......CCCCFCCCC......
......vCppPppCv......
.......pPPPPPp.......
.......pnPPPnp.......
.......ppppppp.......
.......vqqqqqv.......
........vvvvv........
""")
MOOING = Part(0, -2, """
.h.............h.
hh.............hh
hhj..CFFFFFC..jhh
.jjjCCFFFFFCCjjj.
xxx.CCCFFFCCC.xxx
xyyxCCCFFFCCCxyyx
.xxxCeECFCEeCxxx.
....CeeCFCeeC....
....CCppPppCC....
....vpPPPPPpv....
.....pnPPPnp.....
.....pzzzzzp.....
.....czZZZzc.....
.....cqZZZqc.....
......qqqqq......
""")
BULL_MOOING = Part(-1, -1, """
..h...............h..
.hh...............hh.
.hhj....sCsCs....jhh.
..hjjj.sCFFFCs.jjjh..
...jjjCCFFFFFCCjjj...
.xxx..CCFFFFFCC..xxx.
.xyyx.CCFFFFFCC.xyyx.
..xxxCCeECFCEeCCxxx..
.....CCeeCFCeeCC.....
......CCppPppCC......
......vpPPPPPpv......
.......pnPPPnp.......
.......pzzzzzp.......
.......czZZZzc.......
.......cqZZZqc.......
........qqqqq........
""")
# A fore leg: under the body, set down in front, left behind, lifted.
LEG = rows("""
222
222
222
LLl
LLl
HHH
""")
AHEAD = rows("""
222
222
222
222
LLl
LLl
HHH
""")
BEHIND = rows("""
222
222
LLl
LLl
HHG
""")
LIFTED = rows("""
222
222
222
LLl
HHH
""")
TUCKED = rows("""
222
222
LLl
HHG
""")
HIND = [Part(4, 14, """
333
333
33.
ll.
GG.
"""), Part(10, 14, """
333
333
.33
.ll
.GG
""")]
TAIL_PEEK = Part(15, 7, """
.WW.
WWWW
W.WW
..tt
..tT
...T
""")
TAIL_PEEK_LOW = Part(15, 9, """
WW.
.WW
.tt
.tT
..T
""")


class Beast:
    """What a cow or a bull is drawn of from the front, and how much further apart than the cow's its legs stand."""

    def __init__(self, body, head, mooing, apart=0):
        self.body, self.head, self.mooing, self.apart = body, head, mooing, apart
        # How much lower the head is at the grass.
        self.down = 5 - 2 * apart

    def legs(self, left=LEG, right=LEG, dl=0, dr=0):
        return [Part(2 - self.apart, 14 + dl, left, "fore"), Part(12 + self.apart, 14 + dr, right, "fore")]


COW, BULL = Beast(BODY, HEAD, MOOING), Beast(BULL_BODY, BULL_HEAD, BULL_MOOING, 1)
# The udder does not show from the front.
BEASTS = {"cow": COW, "milked": COW, "bull": BULL}


def shut(p):
    """The face with its eyes shut."""
    r = [s.replace("eE", "CC").replace("Ee", "CC").replace("ee", "kk") for s in p.rows]
    return Part(p.x, p.y, r, p.spots, p.at)


def pose(b, head, left=LEG, right=LEG, dy=0, back=(), hind=HIND, y=0):
    """The beast on its legs: `dy` lowers the body, `back` is what shows behind it."""
    return frame(hind, list(back) + [b.body.moved(0, dy)], b.legs(left, right), [head], y=y)


def walk(b):
    legs = [AHEAD, LEG, BEHIND, BEHIND, LIFTED, LIFTED]
    rise = [0, -1, 0, 0, -1, 0]
    nod = [1, 0, 0, 1, 0, 0]
    out = []
    for f in range(6):
        g = (f + 3) % 6
        hind = [HIND[0].moved(0, -1 if g in (3, 4) else 0), HIND[1].moved(0, -1 if f in (3, 4) else 0)]
        out.append(pose(b, b.head.moved(0, nod[f]), legs[f], legs[g], rise[f], hind=hind, y=-1))
    return out


def chewing(p):
    """The jaw to one side."""
    n = len(p.rows)
    low = 2 if p is HEAD else 3
    r = list(p.rows)
    for j in range(n - low, n - low + 2):
        r[j] = "." + r[j][:-1]
    return Part(p.x, p.y, r)


def idle(b):
    down = b.head.moved(0, b.down)
    return [pose(b, b.head.moved(0, 3)), pose(b, down), pose(b, chewing(b.head).moved(0, b.down), back=[TAIL_PEEK_LOW]),
            pose(b, down, back=[TAIL_PEEK]), pose(b, b.head.moved(0, 1), back=[TAIL_PEEK_LOW]),
            pose(b, chewing(b.head), back=[TAIL_PEEK])]


def moo(b):
    return [pose(b, b.head.moved(0, -1)), pose(b, b.mooing), pose(b, b.mooing.moved(0, -1), back=[TAIL_PEEK_LOW])]


LYING = Part(-1, 10, """
....sssssssssss....
..sss111111111sss..
.s111111111111111s.
.22222222222222222.
2222222222222222222
2222222222222222222
2222222222222222222
3222222222222222223
33LLL333333333LLL33
.LLLLHH44444HHLLLL.
""", "front", (-2, 0))


def lying(b):
    return [frame([], [LYING], [], [b.head.moved(0, b.down - 1)]), frame([], [LYING], [], [shut(b.head).moved(0, b.down)])]


def run(b):
    lift = [-2, -1, 0, -2, -1, -1]
    left = [(LIFTED, 1), (AHEAD, 0), (LEG, 0), (TUCKED, -1), (TUCKED, 0), (LIFTED, 0)]
    right = [(LIFTED, 0), (LIFTED, 1), (AHEAD, 0), (TUCKED, -1), (TUCKED, -1), (TUCKED, 1)]
    head = [1, 2, 2, 0, 0, 0]
    out = []
    for f in range(6):
        legs = b.legs(left[f][0], right[f][0], left[f][1], right[f][1])
        hind = [h.moved(0, -2 if f in (0, 1, 5) else 0) for h in HIND]
        out.append(frame(hind, [TAIL_PEEK.moved(-1, -4 + lift[f]), b.body.moved(0, lift[f])], legs, [b.head.moved(0, head[f])], y=-1))
    return out


def butt(b):
    """The bull's blow with its horns, as from the side."""
    h, raised = b.head, [TAIL_PEEK.moved(0, -3)]
    return [pose(b, h.moved(0, 3), LIFTED, LEG, back=[TAIL_PEEK_LOW]), pose(b, h.moved(0, 1), dy=-1, back=raised),
            pose(b, h.moved(0, 3), LEG, LEG, 1, raised), pose(b, h.moved(0, -1), LEG, LIFTED, -1, raised),
            pose(b, h.moved(0, 1), back=[TAIL_PEEK])]


def hurt(b):
    return [pose(b, shut(b.mooing).moved(0, -1), LIFTED, LEG, -1, [TAIL_PEEK]),
            pose(b, shut(b.head).moved(0, 3), LEG, LEG, 1, [TAIL_PEEK]), pose(b, b.head.moved(0, 1))]


SPRAWLED = Part(-2, 11, """
......sssssssss......
....ss111111111ss....
..ss1111111111111ss..
.11111111111111111112
222222222222222222222
222222222222222222222
322222222222222222223
.3333333333333333333.
...3444444444444433..
""", "front", (-3, 1))
OUT_LEFT = Part(-3, 17, """
..222
LLL2.
HHL..
""", "fore")
OUT_RIGHT = Part(15, 17, """
222..
.2LLL
..LHH
""", "fore")


def tongue(p):
    """The face with its tongue out at one side."""
    r = list(p.rows)
    i = max(j for j, s in enumerate(r) if "q" in s)
    at = r[i].rindex("q")
    r[i] = r[i][:at - 1] + "ZZ" + r[i][at + 1:]
    return Part(p.x, p.y, r, p.spots, p.at)


def death(b):
    a = b.apart
    head = shut(b.head)
    low = head.moved(0, b.down)
    knees = [Part(1 - a, 17, ".222\nLLLL\nHHLL", "fore"), Part(12 + a, 17, "222.\nLLLL\nLLHH", "fore")]
    return [pose(b, head.moved(0, 2), LEG, LIFTED, 1, [TAIL_PEEK]),
            frame([], [TAIL_PEEK_LOW, b.body.moved(0, 3)], knees, [head.moved(0, 4 - a)]),
            frame([], [LYING], [], [low]),
            frame([], [SPRAWLED.moved(0, -1)], [OUT_LEFT, OUT_RIGHT], [low]),
            frame([], [SPRAWLED], [OUT_LEFT, OUT_RIGHT], [tongue(low)])]


def frames(b):
    """All the frames of the beast from the front, by the state they are of."""
    out = {"stand": [pose(b, b.head)], "walk": walk(b), "idle": idle(b), "moo": moo(b), "lie": lying(b), "run": run(b),
           "hurt": hurt(b), "death": death(b)}
    if b is BULL:
        out["butt"] = butt(b)
    return out
