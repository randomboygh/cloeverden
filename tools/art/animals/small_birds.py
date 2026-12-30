"""The birds of the land (the duck, the black grouse, the owl, the crow, the sparrow and the songbirds of the gardens): how they stand as parts of letters, and
their movements out of those parts; the beats of their wings come from flight_birds.py. The letters are the inks of inks.py.
"""

import flight_birds
import gaits
from small_kit import frame, half, part, recoloured
from small_moves import bottom, shifted

COLUMNS = ["stand", "fly", "idle", "hop", "dead"]
COLUMNS_OF = {
    "grouse": ["stand", "fly", "idle", "hop", "hurt", "dead"],
    "raven": ["stand", "fly", "idle", "hop", "call", "dead"],
}
# The feather an eye is shut with, and how far the head goes to peck, ahead and down.
LID = {"duck": "g", "duck_hen": "g", "grouse": "b", "owl": "m", "crow": "b", "raven": "b", "sparrow": "c",
       "tit": "c", "robin": "m", "bullfinch": "c", "goldfinch": "c"}
PECK = {"duck": (1, 4), "duck_hen": (1, 4), "grouse": (1, 4), "owl": (0, 1), "crow": (1, 4), "raven": (1, 4), "sparrow": (1, 3),
        "tit": (1, 3), "robin": (1, 3), "bullfinch": (1, 3), "goldfinch": (1, 3)}
# These step along the ground (`walks` in creatures.yaml), the others hop.
WALKERS = ("duck", "duck_hen", "grouse", "crow", "raven")


def feet(y, near, far, drawn, other=None):
    """Two feet at row `y`, at the columns `near` and `far`, alike if one drawing is given."""
    return [part(near, y, drawn), part(far, y, other or drawn)]


# The side, the front and the back of each: what is behind, the body, the feet, the head.
BIRDS = {}

head = part(7, 0, """
.ggg..
gGgg..
ggEeyy
GggeyY
.wwww.
.cccc.
""")
side = (
    [part(5, 9, "f")],
    [
        part(-1, 4, """
b.........
Bbvvvvvw..
.VvwvwvvwccC
..vbbwvvvccC
..VvvvvvvcC.
...wwwwwCC..
""")
    ],
    feet(9, 3, 6, "f\nff"),
    [head],
)
front = (
    [],
    [
        half(0, 4, """
.vccc
vvccC
vwccc
vwvcc
.wwww
""")
    ],
    feet(9, 2, 6, "f\nf"),
    [
        half(1, -1, """
.ggg
ggGg
gEgg
geyy
.gyY
.www
""")
    ],
)
back = (
    [],
    [
        half(0, 4, """
.vVvv
vbVvV
vbbVV
VvwVV
.VwBb
...wB
""")
    ],
    feet(9, 2, 6, "f\nf"),
    [
        half(1, -1, """
.ggg
ggGg
gGgg
gggg
.ggG
.www
""")
    ],
)
BIRDS["duck"] = BIRDS["duck_hen"] = side, front, back

side = (
    [],
    [
        part(-2, 1, """
wB......
BBb.....
.BBb....
.wBBbb..
.wwBBBb.
"""),
        part(1, 4, """
..bbbbb..
.bbubbubb
BBwwbbuub
BBBwwBbub
.BBBBbbb.
..wBBBb..
"""),
    ],
    feet(10, 4, 7, "v\nvv"),
    [
        part(6, 1, """
.brrr.
buEen.
buuenn
bbuub.
.buub.
""")
    ],
)
front = (
    [
        part(-2, 3, """
wB
BBb
.Bb
"""),
        part(10, 3, """
.Bw
bBB
bB.
"""),
    ],
    [
        half(0, 4, """
..bbb
.bbuu
Bbbub
wwbbu
Bwbbb
.BBbb
""")
    ],
    feet(10, 2, 6, "v\nv"),
    [
        half(2, 0, """
.bb
rbb
Ebb
ebn
bun
.uu
""")
    ],
)
back = (
    [],
    [
        half(2, 0, """
.bb
rbu
buu
bub
.bu
"""),
        half(0, 4, """
..bbb
.bbub
Bbbbu
wwbbb
BBBbB
.BBBw
"""),
    ],
    feet(10, 3, 5, "v"),
    [
        part(-2, 7, """
wBB
BBB
B..
"""),
        part(8, 7, """
BBw
BBB
..B
"""),
        part(3, 8, """
www
www
"""),
    ],
)
BIRDS["grouse"] = side, front, back

side = (
    [],
    [
        part(0, 1, """
.llll..
llmlls.
lmllwww
lllwwEe
mlmwwee
mmlmswwo
Dmmmlws.
mDmmsls.
DmDmlss.
.DmDsl..
.DD.....
""")
    ],
    feet(11, 2, 4, "o", "oo"),
    [part(1, 0, "l")],
)
front = (
    [],
    [
        half(0, 0, """
l....
llm.m
lmlll
lwwwl
wwEew
wweeo
mwwwo
mlsws
Dmlsl
mDsls
Dmmls
.Dmsl
""")
    ],
    feet(12, 2, 5, "oo"),
    [],
)
back = (
    [],
    [
        half(0, 0, """
l....
llm.m
lmlll
llmll
lllml
mllll
mmlml
mDmlm
DmDmm
mDmDm
DmDmD
.DmDm
""")
    ],
    feet(12, 2, 6, "o"),
    [],
)
BIRDS["owl"] = side, front, back

side = (
    [],
    [
        part(-3, 5, """
......ggggg.
...BbggsgGgb
BBBbbbbggGgb
.BBBBbbbbgG.
....BBGGGG..
""")
    ],
    feet(10, 3, 6, "n\nnn"),
    [
        part(5, 1, """
.bbb...
bubbb...
bbbEenn.
bbbbennn
.bbbb...
.bbb...
""")
    ],
)
front = (
    [],
    [
        half(0, 4, """
.Gggb
bGgbb
bbggb
bBggg
BBGgg
.BGGG
""")
    ],
    feet(10, 2, 6, "n\nn"),
    [
        half(1, 0, """
.bbb
bbub
bEbb
bebn
bbnn
.bbn
""")
    ],
)
back = (
    [],
    [
        half(0, 4, """
.gggg
bgsgg
bbggg
bBbgG
BBbbB
.BBbb
...BB
""")
    ],
    feet(10, 2, 6, "n\nn"),
    [
        half(1, 0, """
.bbb
bbub
bubb
bbbb
bbbb
.bbb
""")
    ],
)
BIRDS["crow"] = side, front, back

side = (
    [],
    [
        part(-5, 5, """
.......uvuubb..
....buuvuubbbt.
BBbbbuubbbbbttt
.BBBBBbbbbbbbt.
..BBB..BBBBBB..
""")
    ],
    feet(10, 3, 6, "n\nnn"),
    [
        part(5, 0, """
.buub....
bvuubb...
buubbNNN.
bbbbEnnnn
tbbbbnnn.
.ttbb....
.t.tt....
""")
    ],
)
front = (
    [],
    [
        half(0, 5, """
ubbtt
ubtbt
bbbtb
bbbbt
Bbbbb
BBBB.
""")
    ],
    feet(11, 2, 6, "n\nn"),
    [
        half(1, 0, """
.bub
buub
bbub
bEbN
bbNn
tbbn
.tbt
""")
    ],
)
back = (
    [],
    [
        half(0, 5, """
.uuub
uvuub
uuubb
bubbb
BbbbB
BBBBB
.BBBB
...BB
""")
    ],
    feet(11, 2, 6, "n\nn"),
    [
        half(1, 0, """
.buu
buvu
buuu
bbuu
bbbb
.bbb
""")
    ],
)
BIRDS["raven"] = side, front, back
# Its head from the side, the front and the back as it cries: the beak open, the feathers of its throat on end.
CRIES = [
    part(5, 0, """
.buub.NN.
bvuubNNnn
buubbNr..
bbbbErnn.
tbbbbbnnn
ttbbb....
t.ttb....
"""),
    half(1, 0, """
.bub
buub
bbub
bEbN
bbNr
tbnr
t.tn
"""),
    back[3][0],
]

side = (
    [],
    [
        part(-2, 2, """
....mll.
..mDlDlw
DDmlwlww
.DDmmww.
""")
    ],
    feet(6, 2, 4, "o"),
    [
        part(3, 0, """
.cc..
ccEe.
lwDeN
.wDw.
""")
    ],
)
front = (
    [],
    [
        half(0, 2, """
.www
mwvw
Dmww
.vww
""")
    ],
    feet(6, 2, 4, "o"),
    [
        half(1, 0, """
.cc
cEc
weN
.wD
""")
    ],
)
back = (
    [],
    [
        half(0, 2, """
.mll
mDlD
DlDl
.mDm
...D
""")
    ],
    feet(6, 2, 4, "o"),
    [
        half(1, 0, """
.cc
ccc
lcc
.ll
""")
    ],
)
BIRDS["sparrow"] = side, front, back


def songbird(side, side_head, front, front_head, back, back_head):
    """A bird of the garden in the shape of the sparrow: its body and its head from the side, the front and the back."""
    drawn = "\n".join
    legs = lambda: feet(6, 2, 4, "o")
    return (
        ([], [part(-2, 2, drawn(side))], legs(), [part(3, 0, drawn(side_head))]),
        ([], [half(0, 2, drawn(front))], legs(), [half(1, 0, drawn(front_head))]),
        ([], [half(0, 2, drawn(back))], legs(), [half(1, 0, drawn(back_head))]),
    )


BIRDS["tit"] = songbird(
    ["....ggg.", "..gbbBby", "BBbbwbyy", ".BBgyyy."],
    [".cc..", "ccEe.", "wwceN", ".wcy."],
    [".yyc", "byyc", "Byyc", ".Yyc"],
    [".cc", "cEc", "weN", ".wc"],
    [".ggg", "gbBb", "bBbB", ".gBb", "...B"],
    [".cc", "ccc", "wcc", ".wg"],
)
BIRDS["robin"] = songbird(
    ["....mmm.", "..mDmDmr", "DDmmgrrr", ".DDgwww."],
    [".mm..", "mmEe.", "mrreN", ".rrr."],
    [".rrr", "mrrr", "mgww", ".www"],
    [".mm", "rEm", "reN", ".rr"],
    [".mmm", "mDmD", "DmDm", ".mDm", "...D"],
    [".mm", "mmm", "mmm", ".mm"],
)
BIRDS["bullfinch"] = songbird(
    ["....ggg.", "..gBgBgr", "BBBwBrrr", ".BBwrrr."],
    [".cc..", "ccEe.", "grceN", ".rrr."],
    [".rrr", "Brrr", "Brrr", ".wrr"],
    [".cc", "cEc", "reN", ".rr"],
    [".ggg", "gBgB", "BwBw", ".BwB", "...B"],
    [".cc", "ccc", "ccc", ".gg"],
)
BIRDS["goldfinch"] = songbird(
    ["....ttt.", "..tByyBt", "BBByBtww", ".BBtwww."],
    [".cc..", "crEe.", "cwreN", ".wwr."],
    [".tww", "ttww", "Btww", ".www"],
    [".cc", "wEr", "weN", ".rr"],
    [".ttt", "tByB", "ByBy", ".BwB", "...B"],
    [".cc", "wcc", "wcc", ".tt"],
)

def pieces(name, v):
    """The parts of a view taken apart to be moved: behind, the body, the feet, the head, the tail over all."""
    behind, body, legs, head = (list(p) for p in BIRDS[name][v])
    tail = []
    if v == 2 and len(body) > 1:
        body, head, tail = body[-1:], body[:-1], head
    if name == "owl":
        # Its head is the top of the one part it is drawn in.
        x, y, drawn = body[0]
        row = 5 if v else 6
        head, body = head + [(x, y, drawn[:row])], [(x, y + row, drawn[row:])]
    return behind, body, legs, head, tail


def bird(name, v):
    """The states of a view (0 the side, 1 the front, 2 the back)."""
    behind, body, legs, head, tail = pieces(name, v)
    ground = bottom(legs)
    side = v == 0

    def laid(stands, by=0, nod=(0, 0), heads=head):
        """The body `by` rows lower, the head moved more; from behind the head is beyond the body."""
        heads = shifted(heads, nod[0], by + nod[1])
        trunk = shifted(body, 0, by)
        if v == 2:
            return frame(shifted(behind, 0, by), heads + trunk, stands, shifted(tail, 0, by))
        return frame(shifted(behind, 0, by), trunk, stands, heads + shifted(tail, 0, by))

    def posed(by=0, nod=(0, 0), stands=legs, heads=head):
        return laid(stands, by, nod, heads)

    def step(i, ahead=0, up=0):
        x, y, drawn = legs[i]
        return x + ahead, y, drawn[: len(drawn) - up] or drawn[:1]

    shut = [recoloured(p, {"E": LID[name], "e": LID[name]}) for p in head]
    ahead, down = PECK[name]
    ahead, down = ahead if side else 0, max(1, down - 1) if v == 2 else down
    forward = (1 if side else 0, 0)
    if name == "owl":
        idle = [posed(heads=shut), posed(nod=(0, 1)), posed(nod=(forward[0], 1), heads=shut)]
    else:
        idle = [
            posed(nod=(ahead, max(1, down // 3))),
            posed(nod=(ahead, max(1, down * 2 // 3))),
            posed(nod=(ahead, down)),
            posed(nod=(ahead, down - 1)),
            posed(nod=(-1 if side else 0, 0)),
            posed(nod=(0, -1)),
        ]
    if name in WALKERS:
        if side:

            def walks(t):
                (near, near_up), (far, far_up) = [(round(1.2 * q[0]), min(1, q[1])) for q in (gaits.foot(t), gaits.foot(t + 0.5))]
                thrown = forward if t * 2 % 1 < 0.5 else (0, 0)
                return posed(-1 if 0.4 < t * 2 % 1 < 0.9 else 0, thrown, [step(0, near, near_up), step(1, far, far_up)])

            hop = [walks(t) for t in gaits.rounds(gaits.SHORT)]
        else:
            lifts = [(0, 0), (1, 0), (1, 0), (0, 0), (0, 0), (0, 1), (0, 1), (0, 0)]
            hop = [posed(stands=[step(0, 0, a), step(1, 0, b)]) for a, b in lifts]
    else:
        # It crouches, springs up and is caught by its feet again.
        hop = [posed(1), posed(0)] + [posed(-up, stands=shifted(legs, 0, -up)) for up in (2, 3, 4, 3, 1)] + [posed(1)]
    sunk = ground - bottom(body)
    low = ground - sunk - bottom(head)

    def sinks(by):
        """Its body lower on legs that much shorter, its eyes shut."""
        shins = [(x, y + by, drawn[: len(drawn) - by] if len(drawn) > by else drawn[-1:]) for x, y, drawn in legs]
        return laid(shins, by, (0, 0), shut)

    # Struck, it sinks and its head after it.
    falls = [posed(-1, (-forward[0], 0), heads=shut), sinks(min(1, sunk))]
    falls += [laid([], sunk, (round(forward[0] * k), round(low * k)), shut) for k in (0, 0.35, 0.7)]
    out = {
        "stand": [posed()],
        # The flight's pictures are about the bird's middle, over the ground it stands on.
        "fly": [{(x, y - 6 + ground // 2): c for (x, y), c in f.items()} for f in flight_birds.strokes(name)[v]],
        "idle": idle,
        "hop": hop,
        "dead": falls + [laid([], sunk, (forward[0], low), shut)],
    }
    if name == "raven":
        cry = [CRIES[v]]
        out["call"] = [posed(nod=(0, 1)), posed(-1, forward, heads=cry), posed(-1, (2 * forward[0], 1), heads=cry), posed(nod=forward)]
    if name == "grouse":
        back = (-1 if side else 0, 1)
        out["hurt"] = [posed(1, heads=shut), posed(1, back, heads=shut), posed(heads=shut), posed(1)]
    return out


def build(name):
    """The three views, each {state: frames}; dead it lies on its side from everywhere."""
    out = [bird(name, v) for v in range(3)]
    for view in out[1:]:
        view["dead"][-1] = out[0]["dead"][-1]
    return out
