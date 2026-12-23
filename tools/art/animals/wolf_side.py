"""The wolf from the side, its head to the right (see wolf.py)."""
from wolf import frame, moved, part, rows, shaded

TAIL = part(0, 7, """
..DD
.DDDd
DDDd
DDd.
Dd..
D...
""")
# The tail as it swings back in the walk.
TAILS = [TAIL, part(-1, 7, """
...DD
..DDDd
.DDDd.
DDDd..
DDd...
Dd....
"""), part(-2, 7, """
....DD
...DDDd
.DDDDd.
DDDd...
DDd....
""")]
BODY = part(4, 4, """
..........DD.......
.DDDDDDDDDDDd......
DDDDDDDDDDDDm......
DDDDDDDDDDDdml.....
.mdDDDdDDdDdmll....
.mmddDdmdDdmmllww..
.mmmmdmmmdmmmmllww.
.dmmmmmmmmmmmmlll..
.dmmm..lwwlmmml....
""")
# The body with the head low: none of the light ruff that lies under the cheek.
LOW = part(4, 4, """
..........DD.......
.DDDDDDDDDDDDD.....
DDDDDDDDDDDDDDd....
DDDDDDDDDDDdddm....
.mdDDDdDDdDdmmm....
.mmddDdmdDdmmmmll..
.mmmmdmmmdmmmmmll..
.dmmmmmmmmmmmmlll..
.dmmm..lwwlmmml....
""")
HEAD = part(16, 0, """
..D...D....
.DD..DD....
.DOD.DdD...
.DoDdddd...
dddDDdddd..
dmldnydoo..
mlwllwooomn
mlwwwwwwwww
mllwwwlll..
.llwww.....
.mllww.....
""")
# The legs of the standing wolf: the near fore and hind one, the far ones.
FORE = part(15, 11, """
mmmm
mmml
dmml
.dml
..ml
..ml
..lww
""")
HIND = part(4, 11, """
.dmmm
.dmmm
.dmmd
dmd..
dm...
dm...
dlw..
""")
FAR_FORE = part(20, 12, """
d..
d..
d..
d..
d..
.dd
""")
FAR_HIND = part(8, 12, """
d.
d.
d.
d.
d.
dd
""")


def stand():
    return frame([FAR_FORE, FAR_HIND], [TAIL, BODY], [FORE, HIND], [HEAD])


# The walk, a trot: the round of one leg, its paw 3 pixels back a frame while on the ground, three frames in the air; the
# legs of a pair stand across from each other, the near fore one with the far hind one.
WALK_FORE = [part(15, 11, """
mmmm.....
mmmll....
dmmll....
..dmll...
...dml...
....dml..
.....lww.
"""), FORE, part(13, 11, """
..mmmm
..mmml
..dmml
..dml.
..ml..
.ml...
.lww..
"""), part(12, 11, """
...mmmm
...mmml
...dmml
...dml.
..ml...
.lw....
"""), part(15, 11, """
mmmm..
mmml..
dmmll.
..dml.
...ml.
..lw..
"""), part(15, 11, """
mmmm.....
mmmll....
dmmll....
..dmml...
....dml..
.....lww.
""")]
WALK_HIND = [part(5, 11, """
dmmmm.
dmmmm.
.dmmm.
..dmm.
..dm..
...dm.
...dlw
"""), HIND, part(1, 11, """
....dmmm
....dmmm
...dmmm.
..dmm...
..dm....
.dm.....
.dlw....
"""), part(1, 11, """
....dmmm
....dmmm
...dmmm.
..dmm...
dmm.....
lw......
"""), part(4, 11, """
.dmmmm
.dmmmm
..dmmm
..dmm.
.dm...
..lw..
"""), part(5, 11, """
dmmmm.
dmmmm.
.dmmm.
..dmm.
...dm.
...dlw
""")]


def walk():
    out = []
    rise = [0, -1, 0, 0, -1, 0]
    nod = [1, 0, 0, 1, 0, 0]
    swing = [0, 1, 2, 2, 1, 0]
    for f in range(6):
        across = (f + 3) % 6
        out.append(frame([shaded(WALK_FORE[across], 2), shaded(WALK_HIND[f], 3)],
                         [moved(TAILS[swing[f]], 0, rise[f]), moved(BODY, 0, rise[f])],
                         [WALK_FORE[f], WALK_HIND[across]], [moved(HEAD, 1, nod[f])]))
    return out


# The gallop: the head stretched forward with the ears laid back, the body long in the leaps and arched as the legs gather
# under it, the tail straight behind.
RUNNING = rows("""
.D...D.......
.DD..DD......
..DOD.DdD....
..DoDdddd....
.dddDDdddd...
.dmldnydoo...
.mlwllwooomn.
.mlwwwwwwwww.
.mllwwwlll...
.mllwww......
""")
LONG = rows("""
.......DDDDDDDDDDDDD....
..DDDDDDDDDDDDDDDDDDDd..
DDDDDDDDDDDDDDDDDDDDDdmm
.dDDDd.mdDDDdDDDdDDDdmml
.......dmmddDmddDdmdmmml
.......dmmmmmmmmmmmmmmll
........dmmm.llwwllmmmll
""")
ARCHED = rows("""
.........DDDDDDD........
.......DDDDDDDDDDDD.....
.....DDDDDDDDDDDDDDDDd..
...DDDDDmdDDDDDDDDDDDddm
..DDDd.dmmmDDdDDDdDDDdmm
.DDd...dmmmddDmddDdmdmml
.Dd....dmmmmmmmmmmmmmmml
.d.....dmmmmmm.lwwlmmmll
........dmmmm.....dmmmll
""")


def run():
    return [
        # All four off the ground, stretched out.
        frame([part(-1, 11, """
.....dDDd
...dDDd..
..dDd....
.dD......
mm.......
"""), part(15, 11, """
dDDd....
.dDDd...
..dDDd..
...dDd..
....dmm.
""")], [part(-6, 5, LONG)], [part(-4, 11, """
.....dmmmm
...dmmmm..
.dmmd.....
.dm.......
lw........
"""), part(15, 11, """
mmmmll.....
.dmmmll....
...dmmml...
.....dmmlww
""")], [part(15, 2, RUNNING)]),
        # The fore paws come down.
        frame([part(1, 11, """
..dDDd
.dDDd.
dDd...
.dDmm.
"""), part(15, 12, """
dDDd.
.dDd.
.dDd.
..dd.
..dd.
..dmm
""")], [part(-6, 5, LONG)], [part(-3, 11, """
....dmmmm
..dmmmd..
.dmmd....
.dm......
..lw.....
"""), part(15, 11, """
mmmmll...
mmmmll...
.dmmml...
...dmll..
....dml..
.....ml..
.....lww.
""")], [part(15, 3, RUNNING)]),
        # Over the fore paws, the hind ones swinging under.
        frame([part(1, 12, """
dDDd...
dDDD...
.dDD...
.dd....
..mm...
"""), part(10, 12, """
....dDDd
...dDDd.
..dDd...
.dDd....
.dd.....
.mm.....
""")], [part(-6, 4, ARCHED)], [part(2, 12, """
dmmmmm...
.dmmmmm..
...dmmm..
...dml...
....lww..
"""), part(13, 12, """
..dmmll
..dmml.
..dml..
.dml...
.ml....
.lww...
""")], [part(16, 3, RUNNING)]),
        # Gathered in the air.
        frame([part(4, 11, """
dDDDd......
.dDDDDd....
...dDDDd...
.....dDDd..
.......dmm.
"""), part(10, 11, """
...dDDDd
..dDDDd.
.dDDd...
mmd.....
""")], [part(-6, 3, ARCHED)], [part(8, 11, """
....dmmmll
...dmmmll.
.dmmml....
wlml......
""")], [part(16, 2, RUNNING)], [part(2, 11, """
dmmmmm......
.dmmmmmm....
...dmmmmm...
.....dmmmm..
.......dmlww
""")]),
        # The hind paws come down far forward.
        frame([part(3, 12, """
dDDDd..
.dDDDd.
..dDDd.
..dDd..
..dd...
..dmm..
"""), part(17, 11, """
dDDDd.
..dDDd
...dDd
..mmd.
""")], [part(-6, 4, ARCHED)], [part(2, 12, """
dmmmmm...
.dmmmmm..
...dmmmm.
....dmm..
.....dm..
.....dlww
"""), part(14, 11, """
.dmmmll..
..dmmmll.
....dmmml
.....wwl.
""")], [part(16, 2, RUNNING)]),
        # They push off, the fore ones reach out.
        frame([part(1, 11, """
...dDDd
..dDDd.
.dDDd..
.dDd...
.dd....
.dd....
.dmm...
"""), part(15, 11, """
dDDd....
.dDDd...
..dDDd..
...dDd..
....dmm.
""")], [part(-6, 4, LONG)], [part(-3, 11, """
....dmmmm
...dmmmm.
..dmmd...
.dmm.....
.dm......
.dm......
.dlw.....
"""), part(15, 10, """
mmmmll.....
.dmmmmll...
...dmmmmlww
""")], [part(15, 1, RUNNING)]),
    ]


# At rest: the nose down at the ground, then a look at whoever watches.
SNIFFING = rows("""
....D........
....DD..D....
DDDDDODDD....
DDDdDodddd...
dddddDDdddd..
mmmmlldnydd..
mmmllwwloodd.
.mmllwwwwoodd
.....lwwwwoo.
.......lwwwom
........llwwn
..........ll.
""")
FACE = part(14, 0, """
.D.........D.
.DD.......DD.
.DOD.....DOD.
.DoDdddddDoD.
..ddddDdddd..
..dDDdDdDDd..
.dmnydmdynmd.
.mlwwooowwlm.
mlwwwooowwwlm
.lwwwwowwwwl.
..lwwnnnwwl..
...lwwnwwl...
....mlwlm....
""")


def posed(head, tail=TAIL, body=BODY):
    """Standing, with another head, tail or body."""
    return frame([FAR_FORE, FAR_HIND], [tail, body], [FORE, HIND], [head])


def idle():
    halfway = moved(HEAD, 2, 3)
    return [posed(halfway, body=LOW), posed(part(15, 5, SNIFFING), body=LOW), posed(part(14, 5, SNIFFING), TAILS[1], LOW),
            posed(halfway, TAILS[1], LOW), posed(FACE), posed(FACE, TAILS[1])]


# The howl: the head thrown back, half way and then the muzzle to the sky, the ears laid along the neck.
RISING = part(15, 0, """
.............
.D..........n
.DD..D...oomm
.DOD.DDooowww
..DoDdnyowww.
dDDdddddwwwl.
dDDddmlwwwl..
dddmmllwww...
mmmmllwwww...
mmmmllwww....
mmmmllww.....
""")
MUZZLE_UP = part(14, -5, """
.........nn..
........onm..
........oow..
.......dooww.
......ddowwl.
.....dddowwl.
..D.ddkkwww..
.DDDDddlwww..
DDODdddlwww..
DDdDddmlwww..
DDDDddmllww..
DDDddmmlwww..
dDddmmmlwww..
ddmmmmmllww..
mmmmmmmllw...
mmmmmmmll....
""")
HOWLING = part(14, -5, """
.........n.w.
........onpw.
........owpw.
.......dowPw.
......ddowwl.
.....dddowwl.
..D.ddkkwww..
.DDDDddlwww..
DDODdddlwww..
DDdDddmlwww..
DDDDddmllww..
DDDddmmlwww..
dDddmmmlwww..
ddmmmmmllww..
mmmmmmmllw...
mmmmmmmll....
""")


def howl():
    out = [posed(RISING), posed(MUZZLE_UP, TAILS[1]), posed(HOWLING, TAILS[1])]
    return out + [posed(moved(HOWLING, 0, -1), TAILS[1]), out[2], out[0]]


# The bite. The snarl: the teeth bared, the nose wrinkled, the ears back; then the jaws wide open, then snapped shut with the
# head thrust down and forward.
SNARL = rows("""
D...D.......
DD..DD......
.DOD.DdD....
.DoDdddd....
dddDDDdd....
dmldnyDddo..
mlwllwoDoomn
mlwwwwwwwwwn
mllwwtPtPt..
mllwwwlll...
.mlwww......
""")
GAPING = rows("""
D...D.........
DD..DD....oon.
.DOD.DdDdooomn
.DoDdddnyoowww
dddDDdddddwwt.
dmldddlwwwPt..
mlwllwwwwPP...
mlwwwwwwwPpp..
mllwwwwwtPppt.
mllwwwwllwwww.
.mlwwwwlllll..
""")
SNAPPED = rows("""
D...D.......
DD..DD......
.DOD.DdD....
.DoDdddd....
dddDDDdd....
dmldnyDdoo..
mlwllwoooomn
mlwwwwwwwwwn
mllwwtttt...
mllwwwlll...
.mlwww......
""")
CROUCHED = rows("""
.........D.D.D......
.D.DDDDDDDDDDDD.....
DDDDDDDDDDDDDDDDd...
DDDDDDDDDDDDDDDddmm..
.mdDDDdDDdDdDddmmm..
.mmddDdmdDdmddmmmll.
.mmmmdmmmdmmmmmmmll.
.dmmmmmmmmmmmmmlll..
.dmmm..lwwlmmmml....
""")
TAIL_STIFF = part(-3, 7, """
.....DDD
..DDDDDD
DDDDDd..
.dDDd...
""")


def bite():
    return [
        # Crouched low, the hackles up, growling: also how it warns one off.
        frame([part(20, 13, """
dd.
.d.
.d.
.d.
.dd
"""), part(8, 13, """
dd.
.dd
.d.
.d.
.dd
""")], [TAIL_STIFF, part(4, 6, CROUCHED)], [part(15, 13, """
mmmml
dmmml
.dml.
.ml..
.lww.
"""), part(3, 13, """
..dmmmm
.dmmmm.
.dmmd..
.dm....
.dlw...
""")], [part(18, 5, SNARL)]),
        # The spring: the hind legs push, the jaws part.
        frame([part(1, 12, """
..dDDd.
.dDDd..
.dDd...
.dd....
.ddm...
"""), part(17, 10, """
dDDd...
.dDDd..
..dDd..
...mm..
""")], [part(-5, 4, LONG)], [part(-2, 11, """
....dmmmm
...dmmmm.
..dmmd...
.dmm.....
.dm......
.dm......
.dlw.....
"""), part(16, 10, """
mmmmll....
.dmmmll...
...dmmll..
.....wwl..
""")], [part(17, 0, GAPING)]),
        # The lunge, stretched out, the jaws wide.
        frame([part(-1, 11, """
.....dDDd
...dDDd..
..dDd....
.dD......
mm.......
"""), part(17, 11, """
dDDd....
.dDDd...
..dDDd..
...dDd..
....dmm.
""")], [part(-5, 4, LONG)], [part(-3, 10, """
.....dmmmm
...dmmmm..
.dmmd.....
.dm.......
lw........
"""), part(17, 10, """
mmmmll.....
.dmmmml....
...dmmmml..
.....dmmlww
""")], [part(18, 0, GAPING)]),
        # The jaws snap, the fore paws come down.
        frame([part(3, 12, """
..dDDd
.dDDd.
dDd...
dd....
.mm...
"""), part(17, 12, """
dDDd
.dDd
.dDd
..dd
..dd
..dm
""")], [part(-4, 5, LONG)], [part(-1, 12, """
....dmmmm
..dmmmd..
.dmmd....
.dm......
..lw.....
"""), part(17, 12, """
mmmmll..
.dmmml..
..dmmll.
...dml..
....ml..
....lww.
""")], [part(19, 4, SNAPPED)]),
        # Back on its feet.
        posed(part(17, 3, SNARL), TAILS[1], LOW),
    ]


# A blow: the head thrown back, the eye shut, the jaws open in a yelp; then hung, the ears down.
YELPING = rows("""
D...D.........
DD..DD....on..
DDOD.DdDooooo.
.DoDdddnooww..
dddddnnddww...
dmlddddlwwPP..
mlwllwwwwPpp..
mlwwwwwwwwPpp.
mllwwwwwwwww..
mllwwwwlll....
.mlwww........
""")
HUNG = rows("""
.............
D....D.......
DDD..DDd.....
.DODdddd.....
dddddddddd...
dmldnnndoo...
mlwllwlooomn.
mlwwwwwwwwwn.
mllwwwlll....
mllwww.......
.mlw.........
""")
TAIL_TUCKED = part(-1, 8, """
...DD
..DDd
.DDd.
.DDd.
.DDd.
.dDDd
..dDD
""")
FLINCHING = rows("""
..........DDDDD.....
.D.DDDDDDDDDDDD.....
DDDDDDDDDDDDDDDDd...
DDDDDDDDDDDDDDDddmm..
.mdDDDdDDdDdDddmmm..
.mmddDdmdDdmddmmmll.
.mmmmdmmmdmmmmmmmll.
.dmmmmmmmmmmmmmlll..
.dmmm..lwwlmmmml....
""")


def hurt():
    return [
        frame([part(18, 12, """
dD..
.dD.
.dDd
...m
"""), moved(FAR_HIND, -1)], [moved(TAILS[1], 1), moved(BODY, -1)], [part(14, 11, """
mmmml.
dmmml.
.dmml.
..dml.
...ml.
...ml.
...lww
"""), moved(HIND, -1)], [part(14, -1, YELPING)]),
        frame([part(19, 13, """
dd.
.d.
.d.
.d.
.dd
"""), part(7, 13, """
dd.
.dd
.d.
.d.
.dd
""")], [TAIL_TUCKED, part(3, 6, FLINCHING)], [part(14, 13, """
mmmml
dmmml
.dml.
.ml..
.lww.
"""), part(2, 13, """
..dmmmm
.dmmmm.
.dmmd..
.dm....
.dlw...
""")], [part(16, 5, HUNG)]),
        posed(part(15, 2, HUNG), body=LOW),
    ]


# The fall: the fore legs give way, it lies down, stretches out on its side and stays so, its legs to us.
KNEELING = rows("""
..........DD........
.DDDDDDDDDDDDD......
DDDDDDDDDDDDDDDd....
DDDDDDDDDDDDDddmm...
.mdDDDdDDdDDddmmmm..
.mmddDdmdDdDdmmmmll.
.mmmmdmmmdmmdmmmmll.
.dmmmmmmmmmmmmmmlll.
.dmmm..lwwlmmmmmll..
""")
LYING = part(-5, 9, """
.........................D..D...
.......DDDDDDDDDDDDDDD..DD.DDd..
....DDDDDDDDDDDDDDDDDDDDDoDdddd.
.DDDDDDDDDDDDDDDDDDDDDddddddddd.
DDDDdmdDDDdDDDdDDDdDDdmldnnndoo.
DDd.dmmddDmddDmdDmdmmmlwllwooomn
Dd..dmmmmmmmmmmmmmmmmmlwwwwwwwwn
D...dmmmmmmmmmmmmmmmmmllwwwlll..
.....dmmmmmllwwwwllmmmmllww.....
""")
STRETCHING = part(-7, 6, """
..........DDDDDDDDDDDDD...............
.......DDDDDDDDDDDDDDDDDDD............
.DDDDDDDdmDDDdDDDdDDDDDDDDD.DD..DD....
DDDDDDDdmmddDmddDmddDDddDDDDODdDDd....
.dDDDd.dmmmmmmmmmmmmmmmmdddDoddddddd..
.......dmmmmmmmmmmmmmmmmmmlddddddddoo.
......dmmmmdllwwwwwwllmmmmlwlnnnloooon
.....dmmmDddDlwwwwwwwdmmmmllwwwwwwwwwn
....dmmd.Ddd...llll.dmmDddmllwwwwlpP..
...dmm..Ddd........dmmdDdd.ddlll..pp..
..lww...dmm.......dmm.Ddd.............
.................lww..dmm.............
""")
DEAD = part(-7, 7, """
..........DDDDDDDDDDDD................
......DDDDDDDDDDDDDDDDDDD..D...D......
.DDDDDDDDDDDDDDDDDDDDDDDDDDD..DDd.....
DDDDDDDdmdDDDdDDDdDDDddDDDODdDddd.....
.dDDDd.dmmddDmddDmddDdddddoDdddddd....
.......dmmmmmmmmmmmmmmmmmdddddddddoo..
......dmmmmmmmmmmmmmmmmmmlldnnnloooomn
.....dmmmmdllwwwwwwlldmmmlwwwwwwwwwwwn
....lwwmmdmm.llllll.dmmmmllwwwwlpP....
......lwwd..........dmmddmmlll..p.....
...................lww.lww............
""")


def death():
    return [hurt()[0], frame([part(20, 14, """
dD..
.dDd
..dd
"""), FAR_HIND], [TAIL_TUCKED, part(4, 5, KNEELING)], [part(15, 13, """
mmmmll.
dmmmmll
..dmmlw
....lww
"""), HIND], [part(17, 6, HUNG)]), frame([], [LYING], [], []), frame([], [STRETCHING], [], []), frame([], [DEAD], [], [])]


# Asleep, curled up, the tail over the paws.
CURLED = part(-1, 7, """
.......DDDDDDD......D..D..
.....DDDDDDDDDDDD..DD.DD..
...DDDDDDDDDDDDDDDDDODDdd.
..DDDDDDDDDDDDDDDDDDoddddd
.dDDDmdDDDdDDDdDDDDddddddd
.dmmdmmddDmddDmdDmdldnnndoo.
dmmmmmmmmmmmmmmmmmmlwllwooomn
dmmmmmmmmmmmmmmmmmdlwwwwwwwwn
.dmmmmmmmdDDDDDDDDDDllwwlll.
..ddmmmdDDDDDDDDDDDDDdlw....
....dddDDDDDDDDDddddd.......
""")


def sleep():
    return [frame([], [CURLED], [], [])]


FRAMES = {"stand": [stand()], "walk": walk(), "idle": idle(), "bite": bite(), "howl": howl(), "sleep": sleep(), "run": run(),
          "hurt": hurt(), "death": death()}
