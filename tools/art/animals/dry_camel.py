"""The camel in its gear and under a rider, and its calf (backlog 2ав line 13).

The saddle lies on the hump over a woven cloth, the bags hang by its sides under the saddle's cloth: letters of inks.GEAR drawn
into the camel's trunk, so they go wherever it goes, whatever its movement. The rider is the game's: laid over the camel from the
side and from behind; from the front the head goes over the rider and is a picture of its own (`heads`). There it is held `LOW`
rows lower, or it would hide the rider.
"""
import gaits
import inks
from beast_kit import drawn, far, halved, mirrored, moved, part
from beast_moves import FRAMES, FRONT, all_moved, four_legged
from beasts import PALETTES, PARTS
from dry_moves import CAMEL_DEAD, CAMEL_GRAZING

LOW = 4
STEPS = [("stand", 0)] + [("walk", i) for i in range(gaits.WALK)] + [("run", i) for i in range(gaits.RUN)]
PALETTES["camel"] = dict(PALETTES["camel"], **inks.GEAR)

# By the view: the side, the front, the back.
SADDLE = [
    part(3, 1, """
..55.....55.
..65.....56.
..666666666.
.78888888887
.77777777777
787878787878
777777777777
888888888888
.8.8.8.8.8.8
"""),
    halved(1, 0, """
....555
....666
...6666
..88888
.777777
.787878
7777777
88.....
8......
"""),
    halved(1, 0, """
...5555
...6666
..66666
..88888
.777777
.787878
7777777
8888888
8.8.8.8
"""),
]
BAGS = [
    part(1, 7, """
..++++++++++..
.++++++++++++.
**************
/0////00////0/
/0////00////0%
/0////00////0%
/%%%%%00%%%%%%
.$$$$$..$$$$$.
"""),
    halved(-2, 7, """
.++.......
+++.......
***.......
/0/.......
/0/.......
/0%.......
$%%.......
.$$.......
"""),
    halved(-2, 7, """
.+++......
+++++.....
*****.....
//0//.....
//0//.....
//0/%.....
%%%%%.....
.$$$......
"""),
]
# The straps under its belly, which its legs hide.
GIRTH = part(5, 10, "9.....9\n9.....9\n9.....9\n9.....9\n9.....9")
HALTER = [
    [part(20, 0, "0...\n0...\n0000\n0...")],
    [halved(4, 4, "0...\n.0..")],
    [],
]
GRAZING_HALTER = [part(21, 17, "0...\n0...\n0000")]
# What each look of the gear is, in the order of Tack: the saddle, the bags under it, the harness of a cart, which no camel draws.
GEAR = [[SADDLE], [BAGS, SADDLE], []]


def painted(p, others):
    """Part `p` with `others` painted over it, one part."""
    parts = [p] + others
    left, top = min(q[0] for q in parts), min(q[1] for q in parts)
    wide = max(q[0] + max(map(len, q[2])) for q in parts) - left
    high = max(q[1] + len(q[2]) for q in parts) - top
    rows = [["."] * wide for _ in range(high)]
    for x, y, letters in parts:
        for j, row in enumerate(letters):
            for i, c in enumerate(row):
                if c != ".":
                    rows[y - top + j][x - left + i] = c
    return (left, top, ["".join(r) for r in rows])


def camel(name, gear=(), low=0):
    """The movements of the camel in `gear`, put into FRAMES as `name`; `low`: its head is held so many rows lower."""
    parts = []
    for view, (behind, body, near, head) in enumerate(PARTS["camel"]):
        worn = [g[view] for g in gear] if view else [GIRTH] * bool(gear)
        halter = HALTER[view] if gear else []
        trunk = body[:-1] + [painted(body[-1], worn)] if worn else body
        parts.append((behind, trunk, near, all_moved(head + halter, 0, low if view == FRONT else 0)))
    PARTS[name] = parts
    grazing = CAMEL_GRAZING + (GRAZING_HALTER if gear else [])
    four_legged(name, 3, (0, 8), 10, grazing_head=grazing, hips=True, curled=True, dead_head=CAMEL_DEAD, worn=[g[0] for g in gear])
    return FRAMES[name]


def under_rider(gear, view):
    """The frames of STEPS under a rider, from the front or from behind."""
    moves = camel("camel_ridden", gear, LOW)[view]
    return [moves[state][i] for state, i in STEPS]


def heads():
    """The head alone in its halter, as it is from the front in those frames."""
    head = PARTS["camel"][FRONT][3] + HALTER[FRONT]
    out = []
    for state, i in STEPS:
        walk, run = i / gaits.WALK, i / gaits.RUN
        by = LOW + {
            "stand": 0,
            "walk": gaits.bob(walk) + gaits.nod(walk),
            "run": gaits.whole(gaits.END_BODY, run) + gaits.whole(gaits.END_HEAD, run),
        }[state]
        out.append(drawn([], [], [], all_moved(head, 0, by)))
    return out


# The calf: all legs, the hump a tuft, its fur paler and curly.
PALETTES["camel_calf"] = dict(PALETTES["camel"], s="#dcb883", l="#c9a06a", m="#ab8354", d="#876341", w="#ecd6b0")
tail = part(-1, 6, "m.\nm.\nD.")
body = part(0, 4, """
....wss....
..ssssllss.
.ssllllllll
llllllllllm
mlllllllmmm
.mmmmmmmmm.
""")
head = part(8, -1, """
...ww....
..msss...
...sElss.
...sellwn
...llmwv.
..sllm...
..sllm...
.sllm....
sllm.....
llmm.....
""")
hind = part(0, 7, "lll.\nllll\nlllm\n.lm.\n.lm.\n.m..\n.l..\n.l..\n.cc.")
fore = part(7, 8, "lll\nllm\n.lm\n.l.\n.m.\n.l.\n.l.\n.cc")
side = ([far(hind, 2, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
face = halved(1, -1, ".www\n.sss\nmsss\n.sEl\n.lel\n..lw\n..wn")
neck = halved(3, 6, "sl\nsl\nml")
chest = halved(1, 3, "...s\n..ss\n.sss\n.sll\nllll\nllll\nmlll\nmmml\n.ddd")
leg = part(1, 11, "lm\nl.\nl.\ncc")
under = part(4, 11, "D\nD\nC")
front = ([under], [chest], [leg, mirrored(leg, 9)], [neck, face])
nape = halved(1, -2, ".www\n.sss\nmsss\n.mll\n..ll\n..ll")
rump = halved(1, 3, "...s\n..ss\n.ssl\n.sll\nllll\nllll\nmlll\nmmlm\n.mdd")
back = ([under], [nape, rump], [leg, mirrored(leg, 9)], [part(4, 7, "m\nm\nD")])
PARTS["camel_calf"] = [side, front, back]
CALF_GRAZING = [part(9, 6, """
ss.......
llss.....
.llms....
..llm.ww.
..mllmss.
...llsEl.
....lllln
.....lwwv
""")]
CALF_DEAD = [part(9, 12, "sl..ww..\nlsslmsss\nllllllkw\nmmlllllwn")]
four_legged("camel_calf", 2.2, (0, 6), 5, grazing_head=CALF_GRAZING, hips=True, curled=True, dead_head=CALF_DEAD)
