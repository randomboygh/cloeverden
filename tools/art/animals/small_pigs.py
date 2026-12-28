"""The pigs standing, as parts of letters: the sow, the hog and the piglet, in the form of small_parts.py, and the moves that
are theirs alone (rooting in the ground).

A pig is a barrel on short legs: a straight back, ears that hang over the eyes, a flat snout and a curl for a tail. The hog has the
wild boar's shoulders, bristles and tusks. A spotted coat is `patches` over the plain letters.
"""

from math import pi, sin

from small_kit import half, mirrored, part, recoloured, spotted
from small_parts import BEASTS, far

# What the letters of the coat turn into in the dark patches.
DARK = {"s": "a", "1": "a", "2": "b", "3": "c", "C": "a", "c": "b"}
SPOTS = {
    "sow": ("""
..##......
.###...##.
..#....###
......####
.......##.
.##.......
###.......
""", """
.......
..##...
..##...
.......
"""),
    "piglet": ("""
.##....
.##..##
.....##
.......
""", ""),
}


def dappled(p, breed, which, i):
    return spotted(p, SPOTS[which][i], DARK) if breed in ("spotted",) else p


def belted(p, breed, first, last):
    """The body with a white belt from column `first` to `last`."""
    if breed != "belted":
        return p
    return p[0], p[1], ["".join({"s": "w", "1": "w", "2": "W", "3": "V"}.get(c, c) if first <= i <= last else c for i, c in enumerate(r)) for r in p[2]]


def pig(hog):
    def views(breed):
        body = part(0, 1, """
...ssssss....
.ssssssssss1.
s111111111111
1111111111111
1111111111122
2111111112222
.22222222222.
...33uU3u3...
""")
        head = part(10, 1, """
..xx.....
.xxxCC...
.xyxCCC..
CxyCCEeC.
CCCCCCCCoo
CCCCCCCCon
.cCCCCCCOO
..cccqqq..
""")
        tail = part(-2, 2, """
tt.
.tt
tt.
""")
        if hog:
            body = part(0, 0, """
......ddddd...
..sssdddddddd.
.ssssssssss111
s1111111111111
11111111111111
11111111111122
21111111112222
.222222222222.
...333333333..
""")
            head = part(11, 2, """
..xx......
.xxxCC....
.xyxCCC...
CxyCCEeC..
CCCCCCCCCoo
CCCCCCwCCon
.cCCCCwCCOO
..cccwqqq..
""")
        # The legs from the hip and from the shoulder down: the ham and the shoulder are seen on the body and go with the step.
        hind = part(0, 4, """
.111..
11112.
11112.
11122.
.1223.
.22...
.Ll...
.Ll...
.HH...
""")
        fore = part(8 + hog, 4, """
.11.
1112
1112
1122
.223
.22.
.Ll.
.Ll.
.HH.
""")
        body = belted(dappled(body, breed, "sow", 0), breed, 6, 9)
        head = dappled(head, breed, "sow", 1)
        near_fore = belted(fore, breed, 0, 9)
        if breed == "belted":
            near_fore = recoloured(near_fore, {"L": "W", "l": "V"})
        side = ([far(hind, 2, -1, "pig"), far(near_fore, 2, -1, "pig"), tail], [body], [hind, near_fore], [head])

        chest = half(0, 1, """
...sss
.s1111
.11111
111111
111111
211111
222222
.22222
..3333
""")
        face = half(0, 1, """
..CCCC
.xCCCC
xxxCCC
xxxEeC
xxCCCC
.yCooo
..Cono
..cOOO
...cqq
""")
        if hog:
            chest = half(0, 0, """
....dd
..sddd
.s1111
.11111
111111
111111
211111
222222
.22222
..3333
""")
            face = half(0, 1, """
..CCdd
.xCCCd
xxxCCC
xxxEeC
xxCCCC
.yCooo
..wono
..wOOO
...cqq
""")
        leg = part(1, 9, "22\nLl\nLl\nHH")
        front = ([], [belted(chest, breed, 99, 0)], [leg, mirrored(leg, 11)], [face])
        rump = half(0, 1, """
...sss
..s111
.s1111
111111
111111
111111
211111
222222
.22222
..3333
""")
        ears = half(0, 0, """
...CCC
.xxCCC
xxx...
xx....
""")
        if hog:
            rump = half(0, 0, """
....dd
..ssdd
.s111d
.11111
111111
111111
111111
211111
222222
.22222
..3333
""")
            ears = half(0, -1, """
...Cdd
.xxCCd
xxx...
xx....
""")
        rump = dappled(rump, breed, "sow", 0)
        back = ([], [ears, rump], [leg, mirrored(leg, 11)], [part(4, 4, "ttt\nt.t\n.tt")])
        return side, front, back

    return views


BEASTS["sow"] = pig(0)
BEASTS["hog"] = pig(1)


def piglet(breed):
    body = part(0, 2, """
..ssss..
s1111111
11111111
21111122
.222222.
""")
    head = part(5, 1, """
..xx...
.xxCC..
.xyCEe.
CCCCCoo
cCCCCon
.ccqq..
""")
    hind = part(0, 4, """
11.
112
122
22.
.L.
.H.
""")
    fore = part(5, 4, """
11.
112
122
.2.
.L.
.H.
""")
    body = belted(dappled(body, breed, "piglet", 0), breed, 3, 5)
    near_fore = belted(fore, breed, 0, 9)
    side = ([far(hind, 1, -1, "pig"), far(near_fore, 1, -1, "pig"), part(-1, 2, "t.\nt.")], [body], [hind, near_fore], [head])
    face = half(0, 1, """
.CCC
xCCC
xEeC
xxCC
.Coo
.cno
..cq
""")
    chest = half(0, 3, """
.111
1111
1111
2222
.222
""")
    leg = part(1, 7, "L\nL\nH")
    front = ([], [chest], [leg, mirrored(leg, 7)], [face])
    rump = half(0, 2, """
..ss
.s11
1111
1111
2111
2222
.223
""")
    rump = dappled(rump, breed, "piglet", 0)
    back = ([], [half(0, 1, "xxCC\nxx..\nx..."), rump], [leg, mirrored(leg, 7)], [part(3, 4, "tt\n.t")])
    return side, front, back


BEASTS["piglet"] = piglet



def bent(p, dx, lift, rise, kneel=False):
    """A leg in a step that swings from the hip: its top stays on the body `rise` rows lower, the foot is `dx` ahead and `lift` up, the
    knee is a little ahead of the line between them while the foot is in the air."""
    x, y, rows = p
    tall = max(3, len(rows) - rise - lift)
    # The shin and the hoof stay as they are, the ham above them is drawn longer or shorter.
    low = 3 if tall > 5 else 2
    ham = rows[:-low]
    room = tall - low
    drawn = [ham[min(len(ham) - 1, i * len(ham) // room)] for i in range(room)] + list(rows[-low:])
    knee = 1.2 if lift and not kneel else 0
    aside = [round(dx * j / (tall - 1) + knee * sin(pi * j / (tall - 1))) for j in range(tall)]
    left = min(aside)
    wide = max(aside) - left + len(rows[0])
    return x + left, y + rise, [("." * (a - left) + row).ljust(wide, ".") for a, row in zip(aside, drawn)]


# Rooting, frame by frame: how far ahead and down the head is, the body ahead, the tail; then the clods in the air from the snout's tip.
ROOT = [((0, 2), 0, 0), ((1, 4), 0, 1), ((2, 4), 1, 0), ((2, 3), 1, -1), ((1, 4), 0, 0), ((2, 4), 1, 1), ((2, 3), 1, 0), ((1, 3), 0, -1)]
CLODS = [
    ((3, 0, "D"),),
    ((1, 0, "D"),),
    ((1, 0, "D"), (2, 0, "B"), (1, -1, "D")),
    ((1, -2, "B"), (2, -2, "D"), (3, -1, "D"), (1, 0, "D")),
    ((2, -4, "D"), (4, -2, "B"), (4, -1, "D"), (1, 0, "D")),
    ((1, 0, "D"), (2, 0, "B"), (4, -2, "D"), (5, 0, "D")),
    ((1, -2, "D"), (2, -3, "B"), (3, -1, "D"), (1, 0, "D")),
    ((3, -3, "D"), (4, -1, "B"), (2, 0, "D")),
]


def with_clods(frame, i, facing=False):
    """The frame with the earth that flies up in it, no outline round it; from the front it flies to both sides."""
    snout = [at for at, c in frame.items() if c in "oOn"]
    if not snout:
        return frame
    out, floor = dict(frame), max(y for _, y in frame)
    tip, y = max(x for x, _ in snout), min(floor, max(y for _, y in snout) + 1)
    left = min(x for x, _ in snout)
    for dx, dy, letter in CLODS[i]:
        out[(tip + dx, min(floor, y + dy))] = letter
        if facing:
            out[(left - dx, min(floor, y + dy))] = letter
    return out


def squeal(p, wide):
    """A head with its mouth open."""
    x, y, rows = p
    j = max(i for i, row in enumerate(rows) if "q" in row)
    return x, y, rows[:j] + [rows[j].replace("q", "Z")] + ([rows[j]] if wide else [])


def side_moves(kind, states, posed, head):
    """The grunt, the rooting and the hog's blow, seen from the side; `posed` as in small_moves.py."""
    states["call"] = [
        posed(heads=[squeal(p, wide) for p in head], nod=(0, nod)) for wide, nod in ((False, 0), (True, -1), (False, 0))
    ]
    # The piglet is lower: its snout is at the ground sooner.
    less = 1 if kind == "piglet" else 0
    states["root"] = [
        with_clods(posed(nod=(nod[0] - (less and nod[0] > 1), max(1, nod[1] - less)), by=(by, 0), swing=(0, swing)), i)
        for i, (nod, by, swing) in enumerate(ROOT)
    ]
    if kind == "hog":
        states["butt"] = [
            posed(nod=(0, 2)),
            posed(nod=(0, 2), by=(-1, 1), fore_step=(-3, 1)),
            posed(by=(3, -1), nod=(1, 3), fore_step=(3, 0), far_fore_step=(3, 0), hind_step=(-3, 0), far_hind_step=(-3, 0)),
            posed(by=(4, -1), nod=(1, -1), fore_step=(2, 0), far_fore_step=(2, 0), hind_step=(-3, 0), far_hind_step=(-2, 0)),
            posed(by=(1, 0), nod=(0, 1)),
        ]


def end_moves(kind, states, posed, view):
    """The rooting from the front (`view` 1) or from behind; the head behind the body stays joined to it in a grunt."""
    if view == 2:
        states["call"] = [posed(swing=1), posed(nod=-1), posed(swing=-1)]
    low = 1 if kind == "piglet" else 2
    states["root"] = [
        with_clods(posed(nod=max(1, nod[1] - 3 + low), swing=swing, by=0), i, True) for i, (nod, _, swing) in enumerate(ROOT)
    ]
