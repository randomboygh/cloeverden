"""The crane of the flocks on the ground, drawn by hand in letters; laid with flock_kit.py, written by write_flocks.py. It
does not swim: it comes down on open grass.

The letters: k the outline, D the long dark feathers over the tail, d, m, l the back from dark to light, H, W the neck and
its white stripe, c the red cap, y the eye, o, b the beak and its shade, r, R the near leg and the far one.
"""
import flight_birds
import flock_kit
from flock_kit import Page, mir, rows

PAL = dict(flight_birds.Crane.PAL)
PAL.update({"r": "#4a4446", "R": "#2f2b2e", "e": "#17171c", "c": "#c8402f", "y": "#e8a23a", "o": "#b9a98a", "b": "#8d7f66"})
# A frame and the row its feet stand on.
W, H = 32, 30
GROUND = 28

# From the side, to the right: the body, its long dark feathers hanging over the tail; the neck; a leg.
BODY = rows("""
.......mmmmm....
....mmmmmmmmmm..
..dmmlmmlmmmmmmm
.DDmmmlmmlmmmmmm
DDDDdmmmlmmmmmm.
DDDDDDdmmmmmmd..
.DDDDDDddddd....
..DD.DD.........
...D..D.........
""")
NECK = rows("""
..Hcc....
.WHHHH...
.WWHyHooo
.WWHHHbb.
..WWH....
...WH....
...WH....
...WH....
..WWH....
..dWH....
..dmH....
.dmmm....
mmmmm....
""")
LEG = rows("""
r..
r..
r..
r..
r..
r..
r..
rr.
""")
# Its head let down to the grass, a peck, the peck's other half; a cry.
REACH = rows("""
.mmm.......
mmmmdd.....
mmmmddWW...
.mmm..HHWHcc...
.......HHHHyHooo
..........HHHbb.
""")
PECK = rows("""
.mmm....
mmmmd...
mmmmdW..
.mm..HW.
.....HW.
.....HWW
.....HHW
......HW
......HW
......Hc
.....HHc
.....yHH
.....oH.
.....ob.
.....o..
.....o..
""")
PECK2 = rows("""
.mmm....
mmmmd...
mmmmdW..
.mm..HW.
.....HW.
.....HWW
.....HHW
......HW
......HW
.....HHc
.....yHc
.....oHH
.....ob.
.....o..
.....o..
""")
CALL = rows("""
......oo.
.....oo..
..WHyo.bb
.WWHHbb..
.WWHcc...
..WWH....
...WH....
...WH....
...WH....
...WH....
..WWH....
..dWH....
..dmH....
.dmmm....
mmmmm....
""")
# The steps: a leg swung ahead, behind, lifted.
AHEAD = rows("""
r...
r...
.r..
.r..
..r.
..r.
..r.
..rr
""")
BEHIND = rows("""
..r.
..r.
.r..
.r..
.r..
r...
r...
rr..
""")
LIFTED = rows("""
r..
r..
.r.
.r.
r..
r..
""")
# Asleep on one leg, its head laid back under its wing; dead.
TUCK = rows("""
...WWWW......
..WWHHWW.....
.cHHHWWWW....
.HyHHmWWWm...
..ooommmmmm..
""")
DEAD = rows("""
....rrrrrrr..............
........rrrrrr...........
....mmmmmmm..............
.DDmmmlmmlmmmdWWWWWHcc...
DDDDdmmmmmmmmdHHHHHHHyooo
.DDDDDDdddddd......HHHbb.
""")
# At the camera and away from it.
FRONT = mir(rows("""
....cc
...Hcc
...HHH
...yHH
...HHb
....Wo
....Wo
....WH
....WH
....WH
....dH
...dmm
..dmmm
.dmmll
.mmmll
.mmmll
.dmmll
..dmmm
...ddd
"""))
BACK = mir(rows("""
....cc
...HcH
...WHH
...WHH
...WWH
....WH
....WW
....WW
....WH
....WH
....dH
...dmm
..dmmm
.dmlml
.mmmlm
.mlmmm
.DDmDD
.DDDDD
..DDDD
...DDD
"""))
HEAD_LOW = rows("""
.WHW.
.WHW.
.WHW.
.WHW.
HcccH
HcccH
yHHHy
.HoH.
..o..
..o..
""")
HEAD_MID = rows("""
.HcH.
HcccH
yHHHy
HHbHH
..o..
..o..
""")
SLEEP_F = mir(rows("""
....mm
...mWW
..dmWW
.dmmHH
.mmmmm
.mmmll
.dmmll
..dmmm
...ddd
"""))
SLEEP_B = mir(rows("""
....mm
...mWW
..dmmm
.dmlml
.mmmlm
.mlmmm
.DDmDD
.DDDDD
..DDDD
...DDD
"""))
# The row the body's own rows begin at under the neck.
UNDER_NECK = 10


def far(leg):
    """The leg on its other side: a shade darker."""
    return [r.replace("r", "R") for r in leg]


def page():
    return Page(W, H)


def side(neck=NECK, x=15, y=2):
    return page().lay(12, GROUND - len(LEG) + 1, far(LEG)).lay(15, GROUND - len(LEG) + 1, LEG).lay(4, 13, BODY).lay(x, y, neck).edge()


def walk(n):
    y = GROUND - 7
    up = n % 2
    behind, ahead = [((10, y, BEHIND), (15, y, AHEAD)), ((12, y - 1, LIFTED), (15, y, LEG)),
                     ((12, y, AHEAD), (13, y, BEHIND)), ((12, y, LEG), (15, y - 1, LIFTED))][n]
    p = page().lay(behind[0], behind[1], far(behind[2])).lay(*ahead)
    return p.lay(4, 13 - up, BODY).lay(16 - up, 2 - up, NECK).edge()


def asleep():
    return page().lay(13, GROUND - 7, LEG).lay(4, 13, BODY).lay(9, 9, TUCK).lay(16, 12, rows("mmmm\nmmmmm\nmmmmm")).edge()


def dead():
    return page().lay(2, GROUND - 4, DEAD).edge()


def stand(body, up=0, x=0, lifted=""):
    """At the camera or away from it, one of its legs lifted (`left`, `right`) now and then."""
    y = GROUND + 1 - len(LEG)
    p = page()
    for k, leg_x in (("left", 13), ("right", 17)):
        leg = LIFTED if lifted == k else LEG
        p.lay(leg_x, y - (1 if lifted == k else 0), far(leg) if k == "left" else leg)
    return p.lay(10 + x, 2 - up, body).edge()


def waddle(body, n):
    return stand(body, n % 2, [1, 0, -1, 0][n], ["right", "", "left", ""][n])


def low(body, head=None, y=0, x=0):
    p = page().lay(13, GROUND - 7, far(LEG)).lay(17, GROUND - 7, LEG).lay(10, 12, body[UNDER_NECK:])
    if head:
        p.lay(13 + x, y, head)
    return p.edge()


def doze(body):
    return page().lay(15, GROUND - 7, LEG).lay(10, 12, body).edge()


WALK = range(4)
SIDE_ROW = [side(), side(REACH, 15, 11), side(PECK, 17, 12), side(PECK2, 17, 13), side(REACH, 15, 11)] + [walk(n) for n in WALK] \
    + [side(CALL, 15, 0), asleep(), dead()]
FRONT_ROW = [stand(FRONT), low(FRONT, HEAD_MID, 13), low(FRONT, HEAD_LOW, 17), low(FRONT, HEAD_LOW, 18, 1), low(FRONT, HEAD_MID, 13)] \
    + [waddle(FRONT, n) for n in WALK] + [stand(FRONT, 1), doze(SLEEP_F), dead()]
BACK_ROW = [stand(BACK)] + [low(BACK) for _ in range(4)] + [waddle(BACK, n) for n in WALK] \
    + [stand(BACK, 1), doze(SLEEP_B), dead().flip()]


def sheet():
    return flock_kit.sheet([SIDE_ROW, FRONT_ROW, BACK_ROW], PAL)
