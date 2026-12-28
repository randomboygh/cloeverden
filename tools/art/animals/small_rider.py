"""The horse in its gear and under a rider: the saddle, the bridle and the bags as parts of letters (inks.GEAR), laid on the
frames of small_moves.py.

The game draws the rider over the horse from the side and from behind; from the front the horse's head goes over the rider, so
there it is a picture of its own. Under a rider the head is held `LOW` rows lower from the front and from behind, or it would
hide the rider's face.
"""

import gaits
from small_kit import frame, part
from small_moves import quadruped_end, quadruped_side, shifted
from small_parts import BEASTS

LOW = 5
STEPS = [("stand", 0)] + [("walk", i) for i in range(gaits.WALK)] + [("run", i) for i in range(gaits.RUN)]
# By the view: the side, the front, the back.
SADDLE = [
    part(7, 8, """
.556.
87778
87778
87778
.898.
..9..
..99.
"""),
    part(0, 9, """
7.......7
7.......7
8.......8
9.......9
"""),
    part(0, 8, """
..56665..
775666577
77.....77
77.....77
88.....88
9.......9
"""),
]
BAGS = [
    part(2, 7, """
+++++
*****
/////
/%/%/
$$$$$
.$$$.
"""),
    part(-1, 10, """
/........./
/........./
$.........$
"""),
    part(-1, 8, """
.+++++++++.
.*********.
//.......//
/%.......%/
$$.......$$
"""),
]
# The collar and the straps of one put to a cart.
HARNESS = [
    part(3, 9, """
...........00.
..........000.
.........000..
9999999990000.
.........000..
.....99..00...
"""),
    part(0, 12, """
00.....00
.00...00.
..00000..
"""),
    part(0, 9, """
...000...
.0000000.
00.....00
0.......0
0.......0
"""),
]
BRIDLE = [
    [
        part(20, 4, """
0
0
0
0
"""),
        part(16, 5, """
0000
"""),
        part(16, 6, """
0
0
0
"""),
    ],
    [
        part(1, 8, """
0.....0
"""),
        part(1, 6, """
0.....0
0.....0
"""),
    ],
    [],
]


# The bridle on the head at the ground.
GRAZING_BRIDLE = [
    part(19, 15, """
0
0
0
0
"""),
    part(16, 16, "000"),
]


def horse(breed, view, gear):
    """The horse seen from the side (`view` 0), the front or the back: its states and what draws its steps; `gear`: "" for none,
    the "saddle", the "bags" (the saddle with them), the "harness" of a cart (over a saddle left on its back none is seen)."""
    parts = BEASTS["horse"](breed)[view]
    worn = {"": [], "saddle": [SADDLE[view]], "bags": [BAGS[view], SADDLE[view]], "harness": [HARNESS[view]]}[gear]
    bridle = BRIDLE[view] if gear else []
    if view == 0:
        return quadruped_side("horse", parts, worn, (bridle, GRAZING_BRIDLE if gear else []))
    return quadruped_end("horse", parts, view, worn, bridle)


def under_rider(breed, view, gear):
    """The frames of STEPS under a rider, from the front or from behind."""
    step = horse(breed, view, gear)[1]
    return [step[state](i, low=LOW) for state, i in STEPS]


def heads(breed):
    """The head alone in its bridle, as it is from the front in those frames."""
    head = BEASTS["horse"](breed)[1][3] + BRIDLE[1]
    out = []
    for state, i in STEPS:
        walk, run = i / gaits.WALK, i / gaits.RUN
        by = LOW + {
            "stand": 0,
            "walk": gaits.bob(walk) + gaits.nod(walk),
            "run": gaits.whole(gaits.END_BODY, run) + gaits.whole(gaits.END_HEAD, run),
        }[state]
        out.append(frame([], [], [], shifted(head, 0, by)))
    return out
