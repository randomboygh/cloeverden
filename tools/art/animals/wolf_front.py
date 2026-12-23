"""The wolf from the front, coming at us (see wolf.py)."""
from wolf import MIDDLE, frame, mirrored, moved, part, rows
import wolf_side

HEAD = part(0, 0, """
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
....lwwwl....
""")
BODY = part(0, 8, """
..dmmmmmmmd..
.dmmlwwwlmmd.
.dmmlwwwlmmd.
.dmllwwwllmd.
.DdmlwwwlmdD.
..dmmlwlmmd..
""")
# The round of one fore leg, the left one on the screen; the second frame stands.
FORE = [part(2, 12, """
dmmm
dmml
dmml
.mml
.mll
.www
"""), part(2, 12, """
dmmm
dmml
dml.
dml.
.ml.
.ww.
"""), part(2, 12, """
dmmm
dmml
dml.
.ml.
.lw.
"""), part(2, 12, """
dmmm
dmml
dml.
.dm.
"""), part(2, 12, """
dmmm
dmml
.mml
.lw.
"""), part(2, 12, """
dmmm
dmml
.mml
.mll
.www
""")]


def stand(head=HEAD, body=BODY, left=1, right=1):
    return frame([], [body], [FORE[left], mirrored(FORE[right], 13)], [head], x=MIDDLE)


def walk():
    out = []
    for f in range(6):
        nod, rise = [(1, 0), (0, -1), (0, 0)][f % 3]
        out.append(stand(moved(HEAD, 0, nod), moved(BODY, 0, rise), f, (f + 3) % 6))
    return out


# The ears laid back as it runs.
RUNNING = part(0, 0, """
D...........D
DDd.......dDD
.DOd.....dOD.
.dDodddddoDd.
..ddddDdddd..
..dDDdDdDDd..
.dmnydmdynmd.
.mlwwooowwlm.
mlwwwooowwwlm
.lwwwwowwwwl.
..lwwnnnwwl..
...lwwnwwl...
....lwwwl....
""")


def run():
    high = moved(BODY, 0, -1)
    return [
        # In the air, both fore paws thrown forward.
        frame([], [high], [part(2, 12, """
dmml
dmml
.mll
.www
"""), part(7, 12, """
lmmd
lmmd
llm.
www.
""")], [RUNNING], x=MIDDLE),
        # They come down, one ahead of the other.
        frame([], [BODY], [part(2, 13, """
dmml
dmml
.mml
.mll
.www
"""), part(7, 13, """
lmmd
llmd
llm.
ww..
""")], [moved(RUNNING, 0, 1)], x=MIDDLE),
        # Over the fore paws, the hind ones swinging past them on the outside.
        frame([part(0, 12, """
.dD
dDd
ddd
mm.
"""), part(10, 12, """
Dd.
dDd
ddd
.mm
""")], [BODY], [part(3, 13, """
mml
dml
dml
.ml
.ww
"""), part(7, 13, """
lmm
lmd
lmd
lm.
""")], [moved(RUNNING, 0, 1)], x=MIDDLE),
        # Gathered in the air, the hind paws coming out underneath.
        frame([part(3, 12, """
dDd.dDd
dDd.dDd
.dd.dd.
.mm.mm.
""")], [high], [part(2, 12, """
dmm
.dl
"""), part(8, 12, """
mmd
ld.
""")], [moved(RUNNING, 0, -1)], x=MIDDLE),
        # The hind paws on the ground, the fore ones tucked up.
        frame([part(3, 12, """
dDd.dDd
dDd.dDd
.dd.dd.
.dd.dd.
.dd.dd.
.mm.mm.
""")], [high], [part(1, 11, """
.dmm
.dml
.lw.
"""), part(8, 11, """
mmd.
lmd.
.wl.
""")], [moved(RUNNING, 0, -2)], x=MIDDLE),
        # The fore paws reach out.
        frame([part(3, 12, """
.dD.Dd.
.dd.dd.
.dd.dd.
""")], [high], [part(2, 11, """
dmmm
dmml
.mll
.www
"""), part(7, 11, """
mmmd
lmmd
llm.
www.
""")], [moved(RUNNING, 0, -1)], x=MIDDLE),
    ]


# At rest: the nose down at the ground, the back seen over it, then a look to one side and the other.
RUMP = part(-1, 2, """
.....DDDDD.....
...DDDDDDDDD...
..DDDDDDDDDDD..
..dDDDDDDDDDd..
..dDDDDDDDDDd..
..dDDDDDDDDDd..
..mdDDDDDDDdm..
..mdddddddddm..
.dmmmmmmmmmmmd.
.dmmmmmmmmmmmd.
.dmmmmmmmmmmmd.
.dmmm.....mmmd.
.dmll.....llmd.
.dml.......lmd.
.mml.......lmm.
.www.......www.
""")
SNIFFING = part(0, 6, """
.D.........D.
.DD.......DD.
.DOD.....DOD.
.DoDdddddDoD.
..ddddddddd..
..ddddDdddd..
..dDDdDdDDd..
.dmnydmdynmd.
..lwwooowwl..
..lwwooowwl..
...lwnnnwl...
....lwnwl....
""")


def idle():
    halfway = frame([], [BODY], [part(2, 12, """
dmm
dmm
dml
.ml
.ml
.ww
"""), part(8, 12, """
mmd
mmd
lmd
lm.
lm.
ww.
""")], [moved(HEAD, 0, 2)], x=MIDDLE)
    aside = wolf_side.HEAD[2]
    return [halfway, frame([], [], [RUMP], [], [SNIFFING], MIDDLE), frame([], [], [RUMP], [], [moved(SNIFFING, 1)], MIDDLE),
            halfway, stand(part(3, 0, aside)), stand(part(-2, 0, [r[::-1] for r in aside]))]


# The howl: the head thrown back, half way and then the muzzle to the sky over the light throat.
RISING = part(0, -2, """
.............
.D.........D.
.DD..nnn..DD.
.DOD.www.DOD.
.DoDowwwoDoD.
..ddowwwodd..
..dnnwwwnnd..
.dmlwwwwwlmd.
.mlwwwwwwwlm.
mlwwwwwwwwwlm
.lwwwwwwwwwl.
..lwwwwwwwl..
...lwwwwwl...
""")
MUZZLE_UP = part(0, -5, """
......n......
.....owo.....
.....www.....
....owwwo....
....dwwwd....
...ddwwwdd...
.D.dnwwwnd.D.
.DDdmwwwmdDD.
.DODlwwwlDOD.
..DmwwwwwmD..
..dlwwwwwld..
.dmlwwwwwlmd.
.dmlwwwwwlmd.
..mllwwwllm..
...mlwwwlm...
""")
HOWLING = part(0, -5, """
......n......
.....oPo.....
....lPpPl....
....wPpPw....
....dwwwd....
...ddwwwdd...
.D.dnwwwnd.D.
.DDdmwwwmdDD.
.DODlwwwlDOD.
..DmwwwwwmD..
..dlwwwwwld..
.dmlwwwwwlmd.
.dmlwwwwwlmd.
..mllwwwllm..
...mlwwwlm...
""")


def howl():
    out = [stand(RISING), stand(MUZZLE_UP), stand(HOWLING)]
    return out + [stand(moved(HOWLING, 0, -1)), out[2], out[0]]


# The bite: the teeth bared and the brows drawn together, the jaws wide open, then snapped shut.
SNARL = rows("""
D...........D
DDd.......dDD
.DOd.....dOD.
.dDodddddoDd.
..DdddDdddD..
..dDDdddDDd..
.dmnyDDDynmd.
.mlwwDoDwwlm.
mlwwwooowwwlm
.lwwwnnnwwwl.
.lwPPPPPPPwl.
..wtPtttPtw..
...lwwwwwl...
""")
GAPING = rows("""
D...........D
DDd.......dDD
.DOd.....dOD.
.dDodddddoDd.
..dDDdddDDd..
.dmnyDDDynmd.
.mlwwooowwlm.
mlwwwnnnwwwlm
mlwtwPPPwtwlm
.lwtPPPPPtwl.
.lwPPPPPPPwl.
.lwPPpppPPwl.
..lwtppptwl..
..lwwtptwwl..
...lwwwwwl...
""")
SNAPPED = rows("""
D...........D
DDd.......dDD
.DOd.....dOD.
.dDodddddoDd.
..dDDdddDDd..
.dmnyDDDynmd.
.mlwwDoDwwlm.
mlwwwooowwwlm
mlwwwnnnwwwlm
.lwPPPPPPPwl.
.lwtPtPtPtwl.
..wPtPtPtPw..
...lwwwwwl...
""")
# The body low behind the head: the hackles up, and (its rows but the first) as it sinks under a blow.
HACKLES = rows("""
....D.D.D....
..DDDDDDDDD..
.dDDDDDDDDDd.
.dDDDDDDDDDd.
.mdDDDDDDDdm.
.mmdddddddmm.
.dmmmmmmmmmd.
.dmmmmmmmmmd.
""")
SUNK = HACKLES[1:]
FORE_APART = [part(0, 14, """
.dmmm
dmmm.
dml..
www..
"""), part(8, 14, """
mmmd.
.mmmd
..lmd
..www
""")]


def low(body, head):
    """Down on fore legs set apart, the head before the body."""
    return frame([], [], [body] + FORE_APART, [], [head], MIDDLE)


def bite():
    return [
        # Crouched, growling: also how it warns one off.
        low(part(0, 3, HACKLES), part(0, 4, SNARL)),
        # The spring.
        frame([part(3, 13, """
dDd.dDd
.dd.dd.
.dd.dd.
.mm.mm.
""")], [moved(BODY, 0, -1)], [part(1, 11, """
.dmm
dmml
dml.
.ww.
"""), part(8, 11, """
mmd.
lmmd
.lmd
.ww.
""")], [part(0, -2, GAPING)], x=MIDDLE),
        # The lunge, the paws thrown wide, the jaws over everything.
        frame([], [moved(BODY, 0, -2)], [part(-1, 11, """
...dmm
.dmmml
dmml..
www...
"""), part(8, 11, """
mmd...
lmmmd.
..lmmd
...www
""")], [part(0, 1, GAPING)], x=MIDDLE),
        # The jaws snap shut.
        low(part(0, 4, HACKLES), part(0, 5, SNAPPED)),
        # Back on its feet.
        stand(part(0, 1, SNARL)),
    ]


# A blow: the eyes shut, the jaws open in a yelp; then the head hung, the ears down.
YELPING = part(0, -2, """
D...........D
DDd.......dDD
.DOd.....dOD.
.dDodddddoDd.
..ddddDdddd..
..ddddDdddd..
.dnnndmdnnnd.
.mlwwooowwlm.
mlwwwnnnwwwlm
.lwwtPPPtwwl.
.lwwPpppPwwl.
..lwwpppwwl..
...lwwwwwl...
""")
HUNG = part(0, 5, """
.............
D...........D
DDd.......dDD
.DDdddddddDD.
.ddOdddddOdd.
..ddddDdddd..
.ddddDDDdddd.
.dnnndmdnnnd.
.mlwwooowwlm.
mlwwwooowwwlm
.lwwwnnnwwwl.
..lwwwnwwwl..
...llwwwll...
""")


def hurt():
    return [stand(YELPING), low(part(0, 4, SUNK), HUNG), stand(moved(HUNG, 0, -4))]


# The fall: down on its belly with the chin on the ground, then over on its side, its back to the left, the head to us.
BELLY = part(-2, 6, """
.......DDD.......
.....DDDDDDD.....
....DDDDDDDDD....
...dDDDDDDDDDd...
...dDDDDDDDDDd...
..mdDDDDDDDDDdm..
..mmdDDDDDDDdmm..
.dmmmmmmmmmmmmmd.
.dmmmmmmmmmmmmmd.
.dmmmmmmmmmmmmmd.
.lmmmmmmmmmmmmml.
.www.........www.
""")
TURNING = part(-3, -1, """
....DDD............
...DDDDD...........
...DDDDdd..........
...DDDDmmm.........
..DDDDdmmmmdlw.....
..DDDDdmmmmmlww....
..DDDdmmmmwwd......
..DDDdmmmwwl.......
..DDDdmmmwwl.......
..DDDDdmmmwl.......
..DDDDdmmmmdlww....
...DDDddmmmmmlww...
...DDddddmmllw.....
.DDDdddddmlwwl.....
.dODddddnlwwwl.....
...Dodddnlwwwl.....
....dddooowwl......
.....ddoooww.......
......mnnwpp.......
""")
DEAD = part(-3, -1, """
....DDD............
...DDDDD...........
...DDDDdd..........
...DDDDmmm.........
..DDDDdmmmmmdlww...
..DDDDdmmmmmmmlww..
..DDDdmmmmwwd......
..DDDdmmmwwwl......
..DDDdmmmwwwl......
..DDDDdmmmwwl......
..DDDDdmmmmmmdlww..
...DDDddmmmmmmmlww.
...DDddddmmllw.....
.DDDdddddmlwwl.....
.dODddddnlwwwl.....
...Dodddnlwwwl.....
....dddooowwl......
.....ddoooww.......
......mnnwpp.......
""")


def death():
    return [stand(YELPING), low(part(0, 5, SUNK), HUNG), frame([], [], [BELLY], [], [HUNG], MIDDLE),
            frame([], [TURNING], [], [], x=MIDDLE), frame([], [DEAD], [], [], x=MIDDLE)]


# Asleep, curled up, seen from the side of its head.
CURLED = part(-3, 7, """
......DDDDDDD......
...DDDDDDDDDDDDD...
..DDDDDDDDDDDDDDD..
.dDDDDDDDDDDDDDDDd.
.dDDDDDDDDDDDDDDDd.
dmdDDDDDDDDDDDDDdmd
dmmdDDDDDDDDDDDdmmd
dmmmmmmmmmmmmmmmmmd
.dmmmmmmmmmmmDDDDd.
..ddmmmmmmDDDDDDd..
....dDDDDDDDDDd....
""")
SLEEPING = part(0, 7, """
.D.........D.
.DD.......DD.
.DOD.....DOD.
.DoDdddddDoD.
..ddddDdddd..
..ddddDdddd..
.dnnndmdnnnd.
..lwwooowwl..
...lwnnnwl...
""")


def sleep():
    return [frame([], [], [CURLED], [], [SLEEPING], MIDDLE)]


FRAMES = {"stand": [stand()], "walk": walk(), "idle": idle(), "bite": bite(), "howl": howl(), "sleep": sleep(), "run": run(),
          "hurt": hurt(), "death": death()}
