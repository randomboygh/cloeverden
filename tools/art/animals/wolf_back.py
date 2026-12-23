"""The wolf from the back, going away (see wolf.py)."""
from wolf import MIDDLE, OX, OY, blank, frame, lay, mirrored, moved, outlined, part, rows
import wolf_side

HEAD = part(0, 0, """
.D.........D.
.DD.......DD.
.DDD.....DDD.
.DDDdddddDDD.
..ddddddddd..
..ddddddddd..
...ddDDDdd...
""")
BODY = part(0, 6, """
...ddDDDdd...
..mdDDDDDdm..
.mdDDDDDDDdm.
.mDDDDDDDDDm.
.mdDDDDDDDdm.
.mmDdDDDdDmm.
.mmm.....mmm.
""")
# The tail hanging, swung to the left and to the right.
TAIL = part(5, 11, """
DDD
mdd
mdd
mdd
dDD
dDD
.D.
""")
TAIL_LEFT = part(4, 11, """
.DDD.
.mdd.
.mdd.
mddd.
dDDd.
dDD..
.D...
""")
TAIL_RIGHT = part(4, 11, """
.DDD.
.mdd.
.mdd.
.mddd
.dDDD
..DDD
...D.
""")


def pair(text, y=12):
    """Both hind legs, the left one drawn."""
    leg = part(1, y, text)
    return [leg, mirrored(leg, 13)]


# The round of one hind leg, the left one: the sole shows as it lifts; the second frame stands.
HIND = [part(1, 12, """
lmm
lmm
.mm
.dm
.ww
"""), part(1, 12, """
lmm
lmm
.mm
.dm
.dm
.ww
"""), part(1, 12, """
lmm
lmm
lmm
.mm
.dm
.lw
"""), part(1, 12, """
lmm
lmm
.dm
.lw
.DD
"""), part(1, 12, """
lmm
.mm
.lw
.DD
"""), part(1, 12, """
lmm
.mm
.dm
.ww
""")]
LEGS = [HIND[1], mirrored(HIND[1], 13)]


def seen(legs, body, head, tail, head_first=False):
    """A frame: the legs, the body, the head (`head_first`: bent down or turned aside before the body, which hides it), and
    over them the tail with a dark edge round it, but for its root, which grows out of the back."""
    canvas = blank()
    under = set()
    for p in legs + ([head, body] if head_first else [body, head]):
        under |= lay(canvas, moved(p, MIDDLE))
    x, y, r = moved(tail, MIDDLE)
    lay(canvas, (x, y, r), under)
    for i in range(len(r[0])):
        if canvas[y - 1 + OY][x + i + OX] == "k":
            canvas[y - 1 + OY][x + i + OX] = "D"
    return outlined(canvas)


def stand(head=HEAD, tail=TAIL):
    return seen(LEGS, BODY, head, tail)


def walk():
    out = []
    swing = [TAIL, TAIL_LEFT, TAIL_LEFT, TAIL, TAIL_RIGHT, TAIL_RIGHT]
    for f in range(6):
        nod, rise = [(1, 0), (0, -1), (0, 0)][f % 3]
        out.append(seen([HIND[f], mirrored(HIND[(f + 3) % 6], 13)], moved(BODY, 0, rise), moved(HEAD, 0, nod),
                        moved(swing[f], 0, rise)))
    return out


# The ears laid back as it runs, the tail streaming out behind, towards us.
RUNNING = part(0, 0, """
D...........D
DDd.......dDD
.DDd.....dDD.
.dDDdddddDDd.
..ddddddddd..
..ddddddddd..
...ddDDDdd...
""")
STREAMING = part(4, 10, """
.DDD.
dDDDd
dDDDd
.dmd.
""")
STREAMING_LOW = part(4, 10, """
.DDD.
dDDDd
dDDDd
dDDDd
.dmd.
""")


def run():
    high = moved(BODY, 0, -1)
    return [
        # In the air, the hind legs thrown out behind, their soles to us.
        seen(pair("""
lmm
lmm
.mm
.lw
.DD
"""), BODY, moved(RUNNING, 0, 2), STREAMING),
        # The fore paws come down, the rump is up.
        seen(pair("""
lmm
.mm
.lw
.DD
""", 11), high, moved(RUNNING, 0, 2), moved(STREAMING, 0, -1)),
        # The hind legs swing in under it.
        seen(pair("""
lmm
.mm
.dm
.ww
"""), BODY, moved(RUNNING, 0, 1), STREAMING_LOW),
        # Gathered in the air.
        seen(pair("""
lmm
.dm
.ww
""", 11), high, moved(RUNNING, 0, -1), moved(STREAMING_LOW, 0, -1)),
        # The hind paws come down.
        seen(pair("""
lmm
lmm
.mm
.dm
.ww
"""), BODY, moved(RUNNING, 0, -1), TAIL),
        # And push off.
        seen(pair("""
lmm
lmm
.mm
.dm
.dm
.lw
"""), BODY, RUNNING, STREAMING_LOW),
    ]


def idle():
    """The head down at the ground, only the ears over the back; then a look to one side and the other."""
    halfway = seen(LEGS, BODY, moved(HEAD, 0, 3), TAIL, head_first=True)
    aside = wolf_side.HEAD[2]
    return [halfway, seen(LEGS, BODY, moved(HEAD, 0, 5), TAIL, head_first=True),
            seen(LEGS, BODY, moved(HEAD, 1, 5), TAIL_LEFT, head_first=True), halfway,
            seen(LEGS, BODY, part(3, 0, aside), TAIL_RIGHT, head_first=True),
            seen(LEGS, BODY, part(-1, 0, [r[::-1] for r in aside]), TAIL_LEFT, head_first=True)]


# The howl: the top of the head and the muzzle to the sky, the ears folded towards us; as it howls, a little of the mouth
# shows on both sides.
RISING = part(0, -1, """
.............
.D....n....D.
.DD..nmn..DD.
.DDD.dod.DDD.
.DDDddoddDDD.
..ddddOdddd..
..dddDDDddd..
...ddDDDdd...
""")
MUZZLE_UP = part(0, -5, """
......n......
.....nmn.....
.....mom.....
.....dod.....
....ddodd....
....ddodd....
...dddOddd...
...dddDddd...
.D.dddDddd.D.
.DDdddDdddDD.
.DDDddDddDDD.
..DdDDDDDdD..
...dDDDDDd...
""")
HOWLING = part(0, -5, """
......n......
.....nmn.....
....wmomw....
....wdodw....
....ddodd....
....ddodd....
...dddOddd...
...dddDddd...
.D.dddDddd.D.
.DDdddDdddDD.
.DDDddDddDDD.
..DdDDDDDdD..
...dDDDDDd...
""")


def howl():
    return [stand(RISING), stand(MUZZLE_UP), stand(HOWLING, TAIL_LEFT), stand(moved(HOWLING, 0, -1), TAIL_LEFT), stand(HOWLING),
            stand(RISING)]


# The body low before the head: the hackles up, and (its rows but the first) as it sinks under a blow.
HACKLES = rows("""
....D.D.D....
..DDDDDDDDD..
.dDDDDDDDDDd.
.dDDDDDDDDDd.
.mdDDDDDDDdm.
.mmdDDDDDdmm.
.mmdDDDDDdmm.
.mmm.....mmm.
""")
SUNK = HACKLES[1:]
LEGS_APART = [part(0, 14, """
.lmmm
lmmm.
.mm..
www..
"""), part(8, 14, """
mmml.
.mmml
..mm.
..www
""")]
TAIL_STIFF = part(4, 13, """
.DDD.
dDDDd
dDDDd
.dDd.
..D..
""")


def bite():
    return [
        # Crouched, the hackles up, the tail stiff: also how it warns one off.
        seen(LEGS_APART, part(0, 9, HACKLES), moved(RUNNING, 0, 5), TAIL_STIFF, head_first=True),
        # The spring.
        seen(pair("""
lmm
lmm
lmm
.mm
.dm
.lw
"""), moved(BODY, 0, -1), moved(RUNNING, 0, -2), moved(STREAMING_LOW, 0, -1)),
        # The leap, stretched out.
        seen(pair("""
lmm
lmm
.mm
.lw
.DD
""", 11), moved(BODY, 0, -2), moved(RUNNING, 0, -3), moved(STREAMING, 0, -2)),
        # Down on its paws, the head shaking what it holds.
        seen(LEGS_APART, part(0, 8, HACKLES), moved(RUNNING, 1, 4), moved(TAIL_STIFF, 0, -1), head_first=True),
        # Back on its feet.
        stand(moved(RUNNING, 0, 1), TAIL_LEFT),
    ]


# A blow: the head thrown up on a longer neck, the tail between the legs; then hung, the ears down.
HUNG = part(0, 0, """
D...........D
DDd.......dDD
.DDdddddddDD.
.ddddddddddd.
..ddddddddd..
..ddddddddd..
...ddDDDdd...
""")
NECKED = part(0, 4, ["..mddDDDddm..", "..mddDDDddm..", "..mdDDDDDdm.."] + BODY[2][1:])
TAIL_TUCKED = part(5, 12, """
DDD
dDd
dDd
.D.
""")


def hurt():
    return [seen(LEGS, NECKED, moved(RUNNING, 0, -2), TAIL_TUCKED),
            seen(LEGS_APART, part(0, 9, SUNK), moved(HUNG, 0, 4), moved(TAIL_TUCKED, 0, 2), head_first=True),
            stand(moved(HUNG, 0, 2))]


# The fall: down on its belly with the hind legs out to the sides, then over on its side, its back to the left, the head
# away from us.
BELLY = part(-1, 3, """
.D...........D.
.DDd.......dDD.
..DDdddddddDD..
...ddddddddd...
...ddddddddd...
...ddDDDDDdd...
..mdDDDDDDDdm..
..mDDDDDDDDDm..
.mmDDDDDDDDDmm.
.mmdDDDDDDDdmm.
lmmmdDDDDDdmmml
lmmmkDDDDDkmmml
.wwwkdDDDdkwww.
.....kdDdk.....
......kDk......
""")
TURNING = part(-3, -1, """
......nn...........
.....oonww.........
...dddooowwpp......
..Ddddddnwwl.......
.DOdddddnlwl.......
.DDDddddmlwl.......
..D.DDdddmml.......
...DDDddmmmlww.....
...DDDdmmmmdlw.....
..DDDDdmmmwl.......
..DDDdmmmwwl.......
..DDDdmmmmwl.......
..DDDDdmmmmlww.....
...DDDDmmmmdlww....
...DDDDddmmdlw.....
....DDDDdd.........
.....DDDD..........
......DDDD.........
.......DD..........
""")
DEAD = part(-3, -1, """
......nn...........
.....oonww.........
...dddooowwpp......
..Ddddddnwwl.......
.DOdddddnlwl.......
.DDDddddmlwl.......
..D.DDdddmmldlww...
...DDDddmmmmmmlww..
...DDDdmmmmdlww....
..DDDDdmmmwwd......
..DDDdmmmwwwl......
..DDDdmmmwwwl......
..DDDDdmmmmmmdlww..
...DDDDmmmmmmmmlww.
...DDDDddmmmdlww...
....DDDDdd.........
.....DDDD..........
......DDDD.........
.......DD..........
""")


def death():
    return hurt()[:2] + [frame([], [p], [], [], x=MIDDLE) for p in (BELLY, TURNING, DEAD)]


# Asleep, curled up, its back to us.
CURLED = part(-3, 6, """
....D.......D......
....DD.....DD......
....DDDdddDDD......
...dDDDdddDDDdd....
..DDDDDDDDDDDDDDd..
.DDDDDDDDDDDDdddDd.
.DDDDDDDDDDDdmmmdDd
dDDDDDDDDDDDdmmmmdd
dDDdDDdDDDdDdmmmmmd
dmmDmdmmDmdmdmmmmmd
.dmmmmmmmmmmdmmmmd.
..ddmmmmmmmmmdddd..
""")


def sleep():
    return [frame([], [CURLED], [], [], x=MIDDLE)]


FRAMES = {"stand": [stand()], "walk": walk(), "idle": idle(), "bite": bite(), "howl": howl(), "sleep": sleep(), "run": run(),
          "hurt": hurt(), "death": death()}
