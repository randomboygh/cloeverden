from kit import *
import kinds
PAL = dict(kinds.Swan.PAL); PAL.update({"e": "#26242a", "r": "#3a3640", "R": "#26242a", "o": "#f0b52e", "O": "#26242a"})
W, H = 32, 25
G = 23      # the feet's row
BODY = rows("""
....wwwwwww..........
.wwwwwwwwwwwwww......
wlwwwlwwwlwwwwwwww...
llwlllwlllwwwwwwwwwww
mllllllllllwwwwwwwwww
.mmllmllmlllwwwwwwwww
..dmmmmmlllllwwwwwww.
....ddmmmmmlllllwww..
.......dddddmmmm.....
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
BX, BY, NX, NY = 2, 11, 15, 1
def side(neck=NECK, nx=NX, ny=NY, near=(14, 0), far=(11, 0), up=0, cut=(0, 0)):
    p = Page(W, H)
    p.lay(far[0], G - 2 + far[1], LEG_A[:3 - cut[0]]).lay(near[0], G - 2 + near[1], LEG_B[:3 - cut[1]])
    p.lay(BX, BY + 1 - up, BODY).lay(nx, ny + 1 - up, neck); return p.edge()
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
def walk(n):
    near = [(17, 0), (14, 0), (11, 0), (14, -1)][n]; far = [(9, 0), (11, -1), (14, 0), (11, 0)][n]; up = n % 2
    return side(near=near, far=far, up=up, nx=NX + (1 - up), cut=((1, 0) if n == 1 else (0, 1) if n == 3 else (0, 0)))
def asleep():
    p = Page(W, H); p.lay(BX, BY + 4, BODY).lay(BX + 4, BY + 1, SLEEP); return p.edge()
DEAD = rows("""
.........r..r.............
........rr.rr.............
....wwwwwwwwwww...........
.wwwwlllwwwwwwwwwwwww.....
wllllllllllwwwwwwwwwwwwwoO
mmmllllmlllllwwwlllwwwewoO
.ddmmmmmmmmmlll....llll...
""")
def dead(): p = Page(W, H); p.lay(2, G - 5, DEAD); return p.edge()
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
def stand(body, up=0, x=0, legs=("r.....r", "rr...rr")):
    p = Page(W, H); bx = 9 + x
    p.lay(12, G - 1, rows("\n".join(legs))); p.lay(bx, G - 2 - len(body) + 1 - up + 1, body); return p.edge()
FRONT_BODY = FRONT[9:]; BACK_BODY = BACK[9:]
HEAD_LOW = rows("""
.www.
wwwww
ewwwe
wooow
.oOo.
.OOO.
""")
def low(body, head=None, y=0, x=0):
    p = Page(W, H); p.lay(12, G - 1, rows("r.....r\nrr...rr")); p.lay(9, G - 1 - len(body), body)
    if head: p.lay(13 + x, G - 8 + y, head)
    return p.edge()
LEGS4 = [("......r", "......rr"), ("r.....r", "rr...rr"), ("r......", "rr....."), ("r.....r", "rr...rr")]
def waddle(body, n): return stand(body, n % 2, [1, 0, -1, 0][n], LEGS4[n])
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
def lying(body): p = Page(W, H); p.lay(9, G + 1 - len(body), body); return p.edge()
SIDE = [side(), side(REACH, 16, 10), side(DIP, 17, 11), side(DIP2, 17, 11), side(REACH, 16, 10)] + [walk(n) for n in range(4)] + [side(CALL, NX, 0), asleep(), dead()]
F = [stand(FRONT), low(FRONT_BODY, HEAD_LOW, -2), low(FRONT_BODY, HEAD_LOW, 1), low(FRONT_BODY, HEAD_LOW, 1, 1), low(FRONT_BODY, HEAD_LOW, -2)] + [waddle(FRONT, n) for n in range(4)] + [stand(FRONT[:6] + FRONT[6:7] + FRONT[6:]), lying(FRONT_SLEEP), dead()]
def flip(p): p.c = [r[::-1] for r in p.c]; return p
B = [stand(BACK), low(BACK_BODY), low(BACK_BODY), low(BACK_BODY), low(BACK_BODY)] + [waddle(BACK, n) for n in range(4)] + [stand(BACK[:6] + BACK[6:7] + BACK[6:]), lying(BACK_SLEEP), flip(dead())]
if __name__ == "__main__":
    im = sheet([SIDE, F, B], PAL); im.save('/tmp/w/birds/swan_ground.png'); print(im.size, W, H)
    show(im.crop((0, 0, W * 12, H)).crop((0, 0, W * 12, H)), '/tmp/w/birds/g3.png', 5); show(im.crop((0, 0, W * 4, H)), '/tmp/w/birds/g4.png', 14); show(im.crop((W * 9, 0, W * 12, H)), '/tmp/w/birds/g5.png', 14)
