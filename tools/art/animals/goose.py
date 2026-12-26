"""The goose of the flocks on the ground and on the water, drawn by hand in letters; laid with flock_kit.py, written by
write_flocks.py.

The letters: k the outline, D the dark feathers' edges, d, m, l the back from dark to light, w, W the belly and the rump,
h, H the neck and its shade, e the eye, o, O the beak and its shade, r, R the near leg and the far one.
"""
import flock_kit
from flock_kit import Page, mir, rows

PAL = {"k": "#1b1719", "D": "#453c38", "d": "#685c53", "m": "#8f8275", "l": "#b8ab9a", "w": "#ddd3c1", "W": "#f7f2e6",
       "o": "#ec8d3a", "O": "#c2672c", "e": "#0f0c0e", "h": "#a9977f", "H": "#857463", "r": "#ec8d3a", "R": "#b5602a"}
# A frame; the feet stand on its row 18, the parts' rows are told from its row 2.
W, H = 28, 20
TOP = 2

# From the side, to the right.
BODY = rows("""
......dddddd....
...dddmmmmmmd...
.dDmllmllmllmmm.
DDDdmmdmmdmmdmll
WWDDDDDDmmmmmlll
.WWWWDDDDmmllll.
...WWWwwlllll...
.....wwwwww.....
""")
NECK = rows("""
.HHH...
HHhhh..
Hhhehoo
Hhhhhoo
HHhll..
HHhl...
HHhhl..
HHhhll.
.Hhhll.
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
# At the camera and away from it.
FRONT = mir(rows("""
....HH
...HhH
...eho
...hoo
...hoO
....hl
....hl
...dhl
.dmmhl
dmmmll
dmlmll
Ddmlll
.Dmlll
..wwww
"""))
BACK = mir(rows("""
....HH
...HHH
...HHH
...HHH
....HH
....HH
....HH
...ddH
.dmddd
dmlmdd
dmmlmd
DdmmDD
.DDDWW
..WWDD
"""))
# Its head let down to the grass, a bite of it, the bite's other half; a cry; asleep, its head laid back under its wing; dead.
REACH = rows("""
.HHHH.....
HHhhhHHh..
Hhhhhhheh.
.hhll.hhoo
.lll..hhoo
""")
PECK = rows("""
.HH......
HHhhH....
HhhhhH...
.hhhhhH..
.lllhhH..
.....hhh.
.....Hhh.
.....Hheh
.....hhhh
......oo.
""")
PECK2 = rows("""
.HH......
HHhhH....
HhhhhH...
.hhhhH...
.llhhhH..
....hhh..
....Hhh..
....Hheh.
....hhhh.
.....hoo.
......oo.
""")
CALL = rows("""
...HH.o
..Hhhoo
..HhehO
..Hhhhh
.HHhl.O
.HHhl..
.Hhhl..
HHhhl..
HHhhll.
.Hhhll.
""")
TUCK = rows("""
..HHHHH.....
.HhhhhhHH...
.whehhhhhH..
..HHHhhhhH..
""")
DEAD = rows("""
......r..r............
.....rr.rr............
...wwwwwwwww..........
.WWwwllllllllhh.......
WWDDmmmmmmmmlhhhhhhh..
DDDddmmdmmdmmHHhhhhhoo
..DDddddddddd..HHHHHoo
""")
FRONT_LOW = mir(rows("""
...ddd
.dmmhh
dmmmll
dmlmll
Ddmlll
.Dmlll
..wwww
"""))
HEAD_LOW = rows("""
.HHH.
HhHhH
ehhhe
hhhhh
.ooo.
.oOo.
""")
FRONT_CALL = mir(rows("""
....HH
...HHH
...eHH
...hoo
...hOO
...hoo
....hl
....hl
""")) + FRONT[7:]
BACK_CALL = BACK[:4] + BACK[3:4] + BACK[4:]
FRONT_SLEEP = mir(rows("""
...HHH
.dHhhh
dmHHhh
dmmddd
dmlmmm
Ddmlll
.Dmlll
..wwww
"""))
BACK_SLEEP = mir(rows("""
...HHH
.dHHhh
dmmHHH
dmlmdd
dmmlmd
DdmmDD
.DDDWW
..WWDD
"""))


def page():
    return Page(W, H, TOP)


def side(neck=(16, 1), head=NECK):
    return page().lay(9, 14, LEG_A).lay(12, 14, LEG_B).lay(4, 6, BODY).lay(*neck, head).edge()


def bent(head):
    return side((16, 6), head)


def step(n):
    """The walk's four frames: the near leg ahead, under it, behind, under it again and lifted; the far one against it."""
    near = [(14, 14), (12, 14), (10, 14), (12, 13)][n]
    far = [(8, 14), (9, 13), (12, 14), (9, 14)][n]
    up = n % 2
    p = page().lay(*far, LEG_A[:2] if n == 1 else LEG_A).lay(*near, LEG_B[:2] if n == 3 else LEG_B)
    return p.lay(4, 6 - up, BODY).lay(17 - up, 2 - 2 * up, NECK).edge()


def asleep():
    return page().lay(4, 9, BODY).lay(10, 6, TUCK).edge()


def dead():
    return page().lay(3, 10, DEAD).edge()


def stand(body, up=0):
    return page().lay(8 + (len(body[0]) - 7) // 2, 15, rows("r.....r\nrr...rr")).lay(8, 1 - up, body).edge()


def waddle(body, n):
    """The walk to the camera and from it: rocking from side to side, a foot lifted in turn."""
    feet = [".......r.\n.......rr", ".r.....r.\n.rr...rr.", ".r.......\nrr.......", ".r.....r.\n.rr...rr."][n]
    return page().lay(10, 15, rows(feet)).lay(8 + [1, 0, -1, 0][n], 1 - n % 2, body).edge()


def front_low(y, x=0):
    return page().lay(10, 14, rows(".r.....r.\n.rr...rr.")).lay(8, 8, FRONT_LOW).lay(11 + x, y, HEAD_LOW).edge()


def back_low():
    return page().lay(10, 15, rows(".rr...rr.")).lay(8, 8, BACK[7:]).edge()


def lying(body):
    return page().lay(8, 17 - len(body), body).edge()


WALK = range(4)
SIDE_ROW = [side(), bent(REACH), bent(PECK), bent(PECK2), bent(REACH)] + [step(n) for n in WALK] \
    + [side((16, 0), CALL), asleep(), dead()]
FRONT_ROW = [stand(FRONT), front_low(7), front_low(9), front_low(9, 1), front_low(7)] + [waddle(FRONT, n) for n in WALK] \
    + [stand(FRONT_CALL, 1), lying(FRONT_SLEEP), dead()]
BACK_ROW = [stand(BACK)] + [back_low() for _ in range(4)] + [waddle(BACK, n) for n in WALK] \
    + [stand(BACK_CALL, 1), lying(BACK_SLEEP), dead().flip()]


def sheet():
    return flock_kit.sheet([SIDE_ROW, FRONT_ROW, BACK_ROW], PAL)
