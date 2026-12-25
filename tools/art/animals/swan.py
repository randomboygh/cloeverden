"""The swan of the flocks on the ground and on the water, drawn by hand in letters; laid with flock_kit.py, written by
write_flocks.py. Its white is drawn in light greys: the game's sun lights a picture by about a third, and pure white would
be one flat blot.

The letters: k the outline, D, d, m, l, w the feathers from their shade to their light, e the eye, o, O the beak's yellow
and its black, r, R the near leg and the far one.
"""
import flight_birds
import flock_kit
from flock_kit import Page, mir, rows

PAL = dict(flight_birds.Swan.PAL)
PAL.update({"e": "#26242a", "r": "#3a3640", "R": "#26242a", "o": "#f0b52e", "O": "#26242a"})
# A frame and the row its feet stand on.
W, H = 32, 25
GROUND = 23

# From the side, to the right.
BODY = rows("""
....wwwwwww..........
.wwwwwwwwwwwwww......
wwlwwwlwwwlwwwwwww...
lwwmllwmllwmlwwwwwwww
mmllmllmllmllwwwwwwww
.dmmmdmmmdmmmlwwwwwww
..ddmmmmmmmmlwwwwwww.
....dmmmlllllllwwwl..
.......ddddmmmml.....
""")
NECK = rows("""
....www....
...wwwww...
...wwewoO..
...wwwwooO.
...lwww.OO.
..lwww.....
.lwww......
.lwww......
.lwww......
.lwwww.....
..lwwww....
..lwwwww...
...lwwww...
""")
LEG_A = rows("""
R.
R.
RR
""")
LEG_B = rows("""
r.
r.
rr
""")
# Its head let down to the water, under it, the bite's other half; a cry; asleep, its head laid back; dead.
REACH = rows("""
..wwww......
.wwwwwww....
lwwwwwwwww..
.llwwwwwewo.
...llwwwwooO
......ll..OO
""")
DIP = rows("""
..wwww....
.wwwwwww..
lwwwwwwww.
.llllwwww.
.....lwww.
......wwww
......wwew
......wwoo
.......ooO
........OO
""")
DIP2 = rows("""
..wwww....
.wwwwwww..
lwwwwwwww.
.llllwwww.
.....lwww.
.....wwww.
.....wwew.
.....wwoo.
......ooO.
.......OO.
""")
CALL = rows("""
.....ww.OO.
....wwwoO..
....wewoo..
...wwwwo.O.
...lwww....
...lwww....
..lwww.....
..lwww.....
..lwww.....
..lwww.....
..lwwww....
..lwwwww...
...lwwww...
""")
SLEEP = rows("""
....wwwwww......
...wwwwwwwww....
..oewwwwwwwwww..
.OOwwwlllwwwwww.
...ll....llwwww.
""")
DEAD = rows("""
.........r..r.............
........rr.rr.............
....wwwwwwwwwww...........
.wwwwlllwwwwwwwwwwwww.....
wllllllllllwwwwwwwwwwwwwoO
mmmllllmlllllwwwlllwwwewoO
.ddmmmmmmmmmlll....llll...
""")
# At the camera and away from it.
FRONT = mir(rows("""
.....ww
....www
....eww
....woo
.....oO
.....OO
.....lw
.....lw
.....lw
...lmlw
.wwwmlw
wwwwlww
lwwwlww
lwwwlww
mlwwwww
.mllwww
..dmmll
"""))
BACK = mir(rows("""
.....ww
....www
....www
....www
.....ww
.....lw
.....lw
.....lw
.....lw
...lmlw
.wwwlml
lwwwwll
lwwwwwm
mlwwwml
mllwmll
.mmdllm
..ddmmm
"""))
HEAD_LOW = rows("""
.www.
wwwww
ewwwe
wooow
.oOo.
.OOO.
""")
FRONT_SLEEP = mir(rows("""
...wwww
.wwllww
lwwwlll
lwwwwww
mlwwwww
.mllwww
..mmlll
"""))
BACK_SLEEP = mir(rows("""
...wwww
.wwllww
lwwlwww
lwwllwl
mlwwlll
.mmllmm
..dmmmm
"""))
# The row the body's own rows begin at under the neck, and the neck's row drawn twice as it cries.
UNDER_NECK = 9
STRETCH = 6


def page():
    return Page(W, H)


def side(neck=NECK, x=15, y=1, near=(14, 0), far=(11, 0), up=0, lifted=""):
    """`near`, `far`: where each leg stands (its column, how much lower its foot is); the `lifted` one shows no foot."""
    p = page().lay(far[0], GROUND - 2 + far[1], LEG_A[:2] if lifted == "far" else LEG_A)
    p.lay(near[0], GROUND - 2 + near[1], LEG_B[:2] if lifted == "near" else LEG_B)
    return p.lay(2, 12 - up, BODY).lay(x, y + 1 - up, neck).edge()


def walk(n):
    near = [(17, 0), (14, 0), (11, 0), (14, -1)][n]
    far = [(9, 0), (11, -1), (14, 0), (11, 0)][n]
    up = n % 2
    return side(x=16 - up, near=near, far=far, up=up, lifted=["", "far", "", "near"][n])


def asleep():
    return page().lay(2, 15, BODY).lay(6, 12, SLEEP).edge()


def dead():
    return page().lay(2, GROUND - 5, DEAD).edge()


def stand(body, up=0, x=0, legs="r.....r\nrr...rr"):
    return page().lay(12, GROUND - 1, rows(legs)).lay(9 + x, GROUND - len(body) - up, body).edge()


def waddle(body, n):
    """The walk to the camera and from it: rocking from side to side, a foot lifted in turn."""
    legs = ["......r\n......rr", "r.....r\nrr...rr", "r......\nrr.....", "r.....r\nrr...rr"][n]
    return stand(body, n % 2, [1, 0, -1, 0][n], legs)


def low(body, head=None, y=0, x=0):
    body = body[UNDER_NECK:]
    p = page().lay(12, GROUND - 1, rows("r.....r\nrr...rr")).lay(9, GROUND - 1 - len(body), body)
    if head:
        p.lay(13 + x, GROUND - 8 + y, head)
    return p.edge()


def crying(body):
    return stand(body[:STRETCH] + body[STRETCH:STRETCH + 1] + body[STRETCH:])


def lying(body):
    return page().lay(9, GROUND + 1 - len(body), body).edge()


WALK = range(4)
SIDE_ROW = [side(), side(REACH, 16, 10), side(DIP, 17, 11), side(DIP2, 17, 11), side(REACH, 16, 10)] + [walk(n) for n in WALK] \
    + [side(CALL, 15, 0), asleep(), dead()]
FRONT_ROW = [stand(FRONT), low(FRONT, HEAD_LOW, -2), low(FRONT, HEAD_LOW, 1), low(FRONT, HEAD_LOW, 1, 1), low(FRONT, HEAD_LOW, -2)] \
    + [waddle(FRONT, n) for n in WALK] + [crying(FRONT), lying(FRONT_SLEEP), dead()]
BACK_ROW = [stand(BACK)] + [low(BACK) for _ in range(4)] + [waddle(BACK, n) for n in WALK] \
    + [crying(BACK), lying(BACK_SLEEP), dead().flip()]


def sheet():
    return flock_kit.sheet([SIDE_ROW, FRONT_ROW, BACK_ROW], PAL)
