"""The dog and its pup standing, as parts of letters, in the form of small_parts.py: "dog laika" has its ears up and its tail
curled over its back, "dog yard" its ears down and its tail up, "dog shepherd" stands as its wolf mother with a dark saddle."""

from small_kit import half, mirrored, part
from small_parts import BEASTS, far

# The looks, in the order of their rows (the `breeds` of the species: each look in the four coats).
LOOKS = ["laika", "yard", "shepherd"]

LEG_BACK = "mmm\n.md\n.mw\n.ww"
LEG_FORE = "mm\nml\nlw\nww"


def dog(look):
    shaded = lambda p, dx: far(p, dx, -1, "wolf")
    hind = part(2, 9, LEG_BACK)
    fore = part(9, 9, LEG_FORE)
    leg = part(1, 11, "lw\nww")
    if look == "laika":
        tail = part(0, 0, """
.ddd.
dmmlw
dm.lw
dm...
.dm..
""")
        body = part(1, 5, """
.DDDDDDDd.
dDDDDDDddm
mddddddmml
mmmmmmmmlw
.mlww.llww
""")
        head = part(9, -1, """
.D..D...
.Dd.Dd..
.Dddddd.
Dddmmyd.
ddmlwwwn
ddmlwww.
.rrrlw..
.mrr....
""")
        front_head = half(0, 0, """
.D...
.Dd..
.Dddd
.dmdd
dmymd
dmwww
.lwwn
..lww
""")
        back_head = half(0, 0, """
.D...
.DD..
.DDDd
.DDDd
dDDDd
.dDDD
""")
        tail_back = part(3, 6, """
.DD.
DmlD
DwlD
Dm..
""")
    elif look == "yard":
        tail = part(-1, 1, """
.w..
lm..
dm..
.dm.
..dd
""")
        body = part(1, 5, """
.DDDDDDDd.
dDDDDDDddm
mddddddmml
mmmmmmmmlw
.mlww.llww
""")
        head = part(9, 0, """
..dddd..
.dddddd.
DDdmmyd.
DDdlwwwn
DDdlwww.
.Drrlw..
.mrr....
""")
        front_head = half(0, 0, """
..ddd
.dddd
DDddm
DDymw
DDmww
DDlwn
.Dlww
""")
        back_head = half(0, 0, """
..ddd
.dddd
DDddd
DDddd
DDddd
.Dddd
""")
        tail_back = part(4, 1, """
.w
.l
dm
dm
dm
dm
""")
    else:
        tail = part(-1, 5, """
..DD
.DDd
DDd.
Dml.
.wl.
""")
        body = part(1, 5, """
.DDDDDDDd.
mDDDDDDDmm
mmDDDDDmml
mmmmmmmmll
.mlll.lllw
""")
        head = part(9, -1, """
.D..D...
.Dm.Dm..
.Dmmmmm.
DdmmmyD.
dmmlDDDn
dmmlDDD.
.rrrl...
.mrr....
""")
        front_head = half(0, 0, """
D....
Dm...
Dmmdd
.mmmm
.mymm
.mmDD
.lmDn
..lDD
""")
        back_head = half(0, 0, """
D....
DD...
DDDdd
.dDDd
.dDDd
.ddDD
""")
        tail_back = part(4, 6, """
DD
Dd
Dd
mD
.w
""")
    side = ([shaded(hind, 3), shaded(fore, 2), tail], [body], [hind, fore], [head])
    collar_front = half(1, len(front_head[2]), "rrrr\nmlww\nmlww\nmmlw") if look != "shepherd" else half(1, 8, "rrrr\nmllw\nmmll\nmmml")
    front = ([part(3, 11, "DDD\nD.D")], [collar_front], [leg, mirrored(leg, 9)], [front_head])
    back_body = half(0, 6, "..rrr\n.dDDD\nmddDD\nmmdDD\nmmddd\n.mmmd")
    leg_back = part(1, 11, "mw\nww")
    back = ([part(3, 11, "DDD\nD.D")], [back_head, back_body], [leg_back, mirrored(leg_back, 9)], [tail_back])
    return side, front, back


def barking(p):
    """A head with its mouth open: the two pixels under the nose, the jaw below them."""
    x, y, r = p
    r = [list(q) for q in r]
    j = next(i for i, q in enumerate(r) if "n" in q)
    at = [i for i, c in enumerate(r[j + 1]) if c != "."][-2:]
    for i, c in zip(at, "PP"):
        r[j + 1][i] = c
        if r[j + 2][i] == ".":
            r[j + 2][i] = "w"
    return x, y, ["".join(q) for q in r]


def carried(at):
    """A small beast hanging out of the mouth, its middle at `at`."""
    return part(at[0] - 1, at[1], """
BBBB.
BbbBB
.BbbB
.B..B
""")


def side_moves(kind, states, posed, frame, view, walking):
    """What only the dog does, from its side: it bites, barks, sits up with its tail going, brings a beast in its mouth."""
    back, body, near, head = view
    h = head[0]
    loud = [barking(h)]
    j = next(i for i, q in enumerate(h[2]) if "n" in q)
    mouth = h[0] + h[2][j].index("n") - 1, h[1] + j + 1
    states["bite"] = [
        posed(nod=(-1, 1), by=(0, 1)),
        posed(heads=loud, by=(-2, 1), nod=(0, 1), fore_step=(1, 0), far_fore_step=(2, 0)),
        posed(heads=loud, by=(3, -1), fore_step=(3, 1), far_fore_step=(4, 0), hind_step=(-3, 0), far_hind_step=(-3, 0)),
        posed(by=(3, 0), nod=(0, 1), fore_step=(1, 0), far_fore_step=(2, 0), hind_step=(-2, 0), far_hind_step=(-1, 0)),
        posed(by=(1, 0), nod=(0, 1)),
    ]
    states["bark"] = [
        posed(nod=(0, 1), by=(0, 0)),
        posed(heads=loud, nod=(1, -1), by=(0, -1), swing=(0, -1)),
        posed(heads=loud, nod=(1, -1)),
        posed(nod=(0, 0), swing=(0, 1)),
    ]
    states["carry"] = [walking(i, h, carried(mouth)) for i in range(12)]
    if kind == "dog_pup":
        trunk = part(2, 4, "..DDd.\n.DDdmm\nDDdmmw\nDdmmww\nmmm.lw\n.ww.ww")
        states["sit"] = [frame([part(0, 8 - up, tail)], [trunk], [], [(h[0] - 1, h[1], h[2])]) for up, tail in ((0, ".m\nwm"), (1, "w.\nlm\n.m"), (2, "w.\nl.\nlm\n.m"), (1, "w.\nlm\n.m"))]
        return
    trunk = part(3, 4, """
....ddd.
...dDddm
..dDDdmm
.dDDdmml
.DDddmlw
mDDmmmlw
mmmm.mlw
.mww....
""")
    fore = part(8, 9, "ml\nml\nlw\nww")
    low = (h[0] - 1, h[1] - 1, h[2])
    states["sit"] = [
        frame([far(fore, 2, 0, "wolf"), part(0, 10 - up, tail)], [trunk], [fore], [low])
        for up, tail in ((0, "...m\nwlmm"), (1, "w..m\nlmmm"), (2, "w..m\nlm.m\n.mmm"), (1, "w..m\nlmmm"))
    ]


def end_moves(kind, states, posed, frame, view, v, walking):
    """The same from the front (`v` 1) and from behind."""
    back, body, near, head = view
    if v == 1:
        loud = [barking_front(p) for p in head]
        h = head[0]
        j = next(i for i, q in enumerate(h[2]) if "n" in q)
        prey = part(2, h[1] + j + 1, ".BBB.\nBbbbB\nBB.BB")
    else:
        loud, prey = None, None
    states["bite"] = [posed(by=1, nod=1), posed(by=1, nod=2), posed(by=-1, nod=2, left=1, heads=loud), posed(nod=2), posed(nod=1)]
    states["bark"] = [posed(nod=1), posed(by=-1, nod=-1, heads=loud), posed(nod=-1, heads=loud), posed()]
    states["carry"] = [walking(i, 0, prey) for i in range(12)]
    if kind == "dog_pup":
        haunch = part(0, 8, "m\nw")
        cloak = part(0, 5, "..rrr..\n.DDDDD.\nmDDDDDm\nmmDDDmm\n.mmmmm.")
        if v == 1:
            states["sit"] = [frame([haunch, mirrored(haunch, 7)], body, near, head)] * 4
        else:
            states["sit"] = [frame([], body[:1] + [cloak], [], [part(x, 8, "l\nw")]) for x in (2, 3, 4, 3)]
        return
    haunch = part(0, 9, "mm\nml\nml\nww")
    if v == 1:
        states["sit"] = [frame([haunch, mirrored(haunch, 9)], body, near, head)] * 4
    else:
        cloak = half(0, 6, "..rrr\n.dDDD\nddDDD\nmdDDD\nmddDD\nmmddD\n.mmmm")
        states["sit"] = [
            frame([], body[:1] + [cloak], [], [part(x, 11, t)]) for x, t in ((4, "l\nw"), (5, "lw"), (6, "lw"), (5, "lw"))
        ]


def barking_front(p):
    x, y, r = p
    j = next((i for i, q in enumerate(r) if "n" in q), None)
    if j is None or j + 1 >= len(r):
        return p
    i = r[j].index("n")
    return x, y, r[: j + 1] + [r[j + 1][:i] + "P" * r[j].count("n") + r[j + 1][i + r[j].count("n"):]] + r[j + 2:]


def dog_pup(look):
    """The pup, its ears and its muzzle those of the dog it grows into."""
    side, front, back = BEASTS["wolf_pup"]("")
    hind, fore = side[2]
    if look == "yard":
        head = part(5, 1, """
.dddd..
dddddd.
DDmmyd.
DDlwwwn
Drlwww.
.rrr...
""")
        front_head = half(0, 1, ".ddd\ndddd\nDdmm\nDmyw\nDmww\nDlwn\n.lww")
        back_head = half(0, 1, ".ddd\ndddd\nDddd\nDddd\nDddd\n.ddd")
    elif look == "shepherd":
        head = part(5, 0, """
.D..D..
.Dm.Dm.
dmmmmm.
ddmmyD.
dmlDDDn
mrlDDD.
.rrr...
""")
        front_head = half(0, 0, "D...\nDm..\nDmmd\nmmmm\nmymm\nmmDD\nlmDn\n.lDD")
        back_head = half(0, 0, "D...\nDD..\nDDdd\nDdDd\ndDDd\n.dDD")
    else:
        head = part(5, 0, """
.D..D..
.Dd.DD.
dddddd.
ddmmyd.
dmlwwwn
mrlwww.
.rrr...
""")
        front_head = half(0, 0, "D...\nDd..\nDddd\ndmmd\nmymw\nmwww\nlwwn\n.lww")
        back_head = half(0, 0, "D...\nDD..\nDddd\nDddd\nmddD\n.ddD")
    tail = part(0, 2, ".w\nl.\ndd\n.d")
    side = (side[0][:2] + [tail], side[1], [hind, fore], [head])
    front = (front[0], [half(1, 8, "rrr\nmww")], front[2], [front_head])
    back = (back[0], [back_head, half(1, 5, ".rr\nmdD\nmdD\nmmd\nmmd")], back[2], [part(3, 4, "w\nd\nd\nm")])
    return side, front, back


for look in LOOKS:
    BEASTS["dog " + look] = lambda breed, look=look: dog(look)
    BEASTS["dog_pup " + look] = lambda breed, look=look: dog_pup(look)
