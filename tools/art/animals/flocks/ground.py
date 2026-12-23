"""The goose on the ground and on the water, drawn by hand in letters. Parts without an outline; `outlined` puts the dark
pixel round all but the legs and the beak's tip."""
from PIL import Image
PAL = {"k": "#1b1719", "D": "#453c38", "d": "#685c53", "m": "#8f8275", "l": "#b8ab9a", "w": "#ddd3c1", "W": "#f7f2e6",
       "o": "#ec8d3a", "O": "#c2672c", "e": "#0f0c0e", "h": "#a9977f", "H": "#857463", "r": "#ec8d3a", "R": "#b5602a"}
def rows(t):
    r = t.strip("\n").split("\n"); w = max(map(len, r)); return [x.ljust(w, ".") for x in r]
def blank(w, h): return [["."] * w for _ in range(h)]
def lay(c, x, y, part):
    for j, r in enumerate(part):
        for i, ch in enumerate(r):
            if ch != "." and 0 <= y + j + DY < len(c) and 0 <= x + i < len(c[0]): c[y + j + DY][x + i] = ch
LEGS = set("rR")
def outlined(c):
    h, w = len(c), len(c[0]); out = [r[:] for r in c]
    for y in range(h):
        for x in range(w):
            if c[y][x] != ".": continue
            for a, b in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= a < w and 0 <= b < h and c[b][a] != "." and c[b][a] not in LEGS: out[y][x] = "k"; break
    return out
SHADE = 0.8
def tone(v, c):
    k = 1.0 if c in "ke" else 0.9 if c in "oOrR" else SHADE
    return tuple(round(int(v[i:i + 2], 16) * k) for i in (1, 3, 5)) + (255,)
def picture(c, pal=PAL):
    im = Image.new("RGBA", (len(c[0]), len(c)))
    im.putdata([(0, 0, 0, 0) if ch == "." else tone(pal[ch], ch) for r in c for ch in r])
    return im
W, H = 28, 20          # a frame; the feet stand on row 18
DY = 2                 # what the parts' rows are moved down by
# --- from the side, to the right -----------------------------------------------------------------------------------------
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
def side(neck=(16, 1), body=(4, 6), near=(12, 14), far=(9, 14), legs=True, head=NECK):
    c = blank(W, H)
    if legs: lay(c, far[0], far[1], LEG_A); lay(c, near[0], near[1], LEG_B)
    lay(c, *body, BODY); lay(c, *neck, head)
    return outlined(c)
def mir(half):
    """A half, its last column the middle, made whole."""
    return [r + r[-2::-1] for r in half]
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
def lone(body, up=0, legs=("r.....r", "rr...rr"), color=None):
    c = blank(W, H); w = len(body[0]); x = (W - w) // 2 if False else 8
    lay(c, x + (w - len(legs[0])) // 2, 15, rows("\n".join(legs)))
    lay(c, x, 1 - up, body)
    return outlined(c)
# --- what it does ---------------------------------------------------------------------------------------------------------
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
def step(n):
    """The four steps: the near leg ahead, both under it, the near one behind, both."""
    near = [(14, 14), (12, 14), (10, 14), (12, 13)][n]; far = [(8, 14), (9, 13), (12, 14), (9, 14)][n]
    c = blank(W, H); up = 1 if n % 2 else 0
    lay(c, *far, LEG_A if n != 1 else LEG_A[:2]); lay(c, *near, LEG_B if n != 3 else LEG_B[:2])
    lay(c, 4, 6 - up, BODY); lay(c, 16 + (1 if n % 2 == 0 else 0), 1 - up + (1 if n % 2 == 0 else 0), NECK)
    return outlined(c)
def bent(head, x=16, y=6):
    c = blank(W, H); lay(c, 9, 14, LEG_A); lay(c, 12, 14, LEG_B); lay(c, 4, 6, BODY); lay(c, x, y, head); return outlined(c)
def asleep():
    c = blank(W, H); lay(c, 4, 9, BODY); lay(c, 10, 6, TUCK); return outlined(c)
DEAD = rows("""
......r..r............
.....rr.rr............
...wwwwwwwww..........
.WWwwllllllllhh.......
WWDDmmmmmmmmlhhhhhhh..
DDDddmmdmmdmmHHhhhhhoo
..DDddddddddd..HHHHHoo
""")
def dead():
    c = blank(W, H); lay(c, 3, 10, DEAD); return outlined(c)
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
def front_low(y=9, x=0):
    c = blank(W, H); lay(c, 10, 14, rows(".r.....r.\n.rr...rr.")); lay(c, 8, 8, FRONT_LOW); lay(c, 11 + x, y, HEAD_LOW); return outlined(c)
def back_low():
    c = blank(W, H); lay(c, 10, 15, rows(".r.....r.\n.rr...rr.")[1:]); lay(c, 8, 8, BACK[7:]); return outlined(c)
def waddle(body, n):
    c = blank(W, H); x = 8 + [1, 0, -1, 0][n]; up = n % 2
    legs = [".......r.", ".r.....r.", ".r.......", ".r.....r."][n]; feet = [".......rr", ".rr...rr.", "rr.......", ".rr...rr."][n]
    lay(c, 10, 15, rows(legs + "\n" + feet)); lay(c, x, 1 - up, body); return outlined(c)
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
def low(body):
    c = blank(W, H); lay(c, 8, 17 - len(body), body); return outlined(c)
SIDE_ROW = [side(), bent(REACH), bent(PECK), bent(PECK2), bent(REACH)] + [step(n) for n in range(4)] + [side(neck=(16, 0), head=CALL), asleep(), dead()]
FRONT_ROW = [lone(FRONT), front_low(7), front_low(9), front_low(9, 1), front_low(7)] + [waddle(FRONT, n) for n in range(4)] + [lone(FRONT_CALL, 1), low(FRONT_SLEEP), dead()]
BACK_ROW = [lone(BACK), back_low(), back_low(), back_low(), back_low()] + [waddle(BACK, n) for n in range(4)] + [lone(BACK_CALL, 1), low(BACK_SLEEP), [r[::-1] for r in dead()]]
def sheet():
    im = Image.new("RGBA", (W * len(SIDE_ROW), H * 3))
    for j, row in enumerate((SIDE_ROW, FRONT_ROW, BACK_ROW)):
        for i, f in enumerate(row): im.alpha_composite(picture(f), (i * W, j * H))
    return im
if __name__ == "__main__":
    im = sheet(); k = 6
    im.save('/home/user/cloeverden/content/animals/flocks/sprites/creatures/goose.png')
    im.save('/tmp/w/birds/goose_ground.png'); print(im.size)
    bg = Image.new("RGBA", im.size, (108, 142, 72, 255)); bg.alpha_composite(im)
    bg.resize((bg.width * k, bg.height * k), Image.NEAREST).save('/tmp/w/birds/g2.png')
