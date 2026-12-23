from kit import *
import kinds
PAL = dict(kinds.Crane.PAL)
PAL.update({"r": "#4a4446", "R": "#2f2b2e", "e": "#17171c", "c": "#c8402f", "y": "#e8a23a", "o": "#b9a98a", "b": "#8d7f66"})
W, H = 32, 30
G = 28
# the body, its long dark feathers hanging over the tail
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
FAR = [s.replace("r", "R") for s in LEG]
def side(neck=NECK, nx=15, ny=2, near=(15, 0), far=(12, 0), up=0, legs=(LEG, FAR)):
    p = Page(W, H)
    p.lay(far[0], G - len(legs[1]) + 1 + far[1], legs[1]).lay(near[0], G - len(legs[0]) + 1 + near[1], legs[0])
    p.lay(4, 13 - up, BODY).lay(nx, ny - up, neck); return p.edge()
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
# the steps: a leg swung ahead, straight under it, behind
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
def dark(p): return [s.replace("r", "R") for s in p]
def walk(n):
    p = Page(W, H); up = n % 2
    if n == 0: p.lay(10, G - 7, dark(BEHIND)).lay(15, G - 7, AHEAD)
    elif n == 1: p.lay(12, G - 8, dark(LIFTED)).lay(15, G - 7, LEG)
    elif n == 2: p.lay(12, G - 7, dark(AHEAD)).lay(13, G - 7, BEHIND)
    else: p.lay(12, G - 7, FAR).lay(15, G - 8, LIFTED)
    p.lay(4, 13 - up, BODY).lay(15 + (1 - up), 2 - up, NECK); return p.edge()
# asleep on one leg, its head laid back under its wing
TUCK = rows("""
...WWWW......
..WWHHWW.....
.cHHHWWWW....
.HyHHmWWWm...
..ooommmmmm..
""")
def asleep():
    p = Page(W, H); p.lay(13, G - 7, LEG).lay(4, 13, BODY).lay(9, 9, TUCK).lay(16, 12, rows("mmmm\nmmmmm\nmmmmm")); return p.edge()
DEAD = rows("""
....rrrrrrr..............
........rrrrrr...........
....mmmmmmm..............
.DDmmmlmmlmmmdWWWWWHcc...
DDDDdmmmmmmmmdHHHHHHHyooo
.DDDDDDdddddd......HHHbb.
""")
def dead(): p = Page(W, H); p.lay(2, G - 4, DEAD); return p.edge()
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
def two(l, r): return (l, r)
def stand(body, up=0, x=0, n=1):
    p = Page(W, H); y = G - 7
    a, b = [(LEG[:0], 0), (0, 0)][0:2]
    left, right = {0: (LEG, LIFTED), 1: (LEG, LEG), 2: (LIFTED, LEG), 3: (LEG, LEG)}[n]
    p.lay(13, G + 1 - len(LEG) - (1 if left is LIFTED else 0), dark(left)).lay(17, G + 1 - len(LEG) - (1 if right is LIFTED else 0), right)
    p.lay(10 + x, 2 - up, body); return p.edge()
BODY_F = FRONT[10:]; BODY_B = BACK[10:]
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
def low(body, head=None, y=0, x=0):
    p = Page(W, H); p.lay(13, G - 7, dark(LEG)).lay(17, G - 7, LEG); p.lay(10, 12, body)
    if head: p.lay(13 + x, y, head)
    return p.edge()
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
def doze(body): p = Page(W, H); p.lay(15, G - 7, LEG); p.lay(10, 12, body); return p.edge()
def flip(p): p.c = [r[::-1] for r in p.c]; return p
SIDE = [side(), side(REACH, 15, 11), side(PECK, 17, 12), side(PECK2, 17, 13), side(REACH, 15, 11)] + [walk(n) for n in range(4)] + [side(CALL, 15, 0), asleep(), dead()]
F = [stand(FRONT), low(BODY_F, HEAD_MID, 13), low(BODY_F, HEAD_LOW, 17), low(BODY_F, HEAD_LOW, 18, 1), low(BODY_F, HEAD_MID, 13)] + [stand(FRONT, n % 2, [1, 0, -1, 0][n], [0, 1, 2, 3][n]) for n in range(4)] + [stand(FRONT, 1), doze(SLEEP_F), dead()]
B = [stand(BACK)] + [low(BODY_B)] * 4 + [stand(BACK, n % 2, [1, 0, -1, 0][n], n) for n in range(4)] + [stand(BACK, 1), doze(SLEEP_B), flip(dead())]
if __name__ == "__main__":
    im = sheet([SIDE, F, B], PAL); im.save('/tmp/w/birds/crane_ground.png'); print(im.size, W, H)
    show(im, '/tmp/w/birds/g3.png', 5); show(im.crop((0, 0, W * 4, H)), '/tmp/w/birds/g4.png', 14)
