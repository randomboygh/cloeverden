"""The calf from the side, the front and the back (the kit and the coats are in cattle.py)."""
from cattle import Part, frame, rows

# How the body goes up and the head down over the walk's six frames, the same in every view.
RISE = [0, -1, 0, 0, -1, 0]
NOD = [1, 0, 0, 1, 0, 0]


def shut(p):
    """The face with its eyes shut."""
    r = [s.replace("eE", "CC").replace("Ee", "CC").replace("ee", "kk") for s in p.rows]
    return Part(p.x, p.y, r, p.spots, p.at)


def flat(p):
    """A lying body a row lower."""
    return Part(p.x, p.y + 1, p.rows[:3] + p.rows[4:], p.spots, p.at)


# ---- the side
TAIL = Part(-1, 11, """
.WW
WW.
W..
w..
t..
T..
""")
TAIL_OUT = Part(-3, 11, """
..WWW
.WW..
Ww...
t....
tT...
""")
TAIL_UP = Part(-3, 7, """
.WW..
WW.W.
t..WW
tT..W
""")
BODY = Part(1, 10, """
..ssssssss..
.1111111111.
111111111112
222222222222
222322222322
232333332333
.33.444.333.
""", "small")
HEAD = Part(9, 6, """
....CFF...
...CCFFF..
xx.CCFFFF.
xyxCCFFFF.
.xxCEeCFfpP
..cCeeCppPP
..cCCCCppnP
...cCCCppq.
....cc.qq..
""")
MOOING = Part(9, 3, """
......FFpP.
....CFFFppP
xx.CCFFFpnP
xyxCCFFFpp.
.xxCEeCFzz.
..cCeeCCZz.
..cCCCCCZz.
..cCCCCqqq.
..cCCCqqq..
...ccc.....
""")
SNIFFING = Part(10, 9, """
CCC.......
CCCCxx....
cCCxyxC...
.cCCxxFF..
..cCCCFFF.
..cCCEeFF.
...CCeeFF.
...cCCCpp.
....CCppPP
....cqppnP
.....qqpp.
""")
FORE = [Part(9, 16, """
222.
.LL.
..LL
..HH
""", "fore"), Part(9, 16, """
222
LL.
LL.
HH.
""", "fore"), Part(8, 16, """
.222
.LL.
LL..
HH..
""", "fore"), Part(7, 16, """
..222
.LL..
HL...
""", "fore"), Part(8, 16, """
.222
LL..
HH..
""", "fore"), Part(9, 16, """
222..
.LLL.
...HH
""", "fore")]
HIND = [Part(1, 15, """
2222.
.222.
..LL.
...LL
...HH
""", "hind"), Part(1, 15, """
2222
222.
.LL.
.LL.
.HH.
""", "hind"), Part(0, 15, """
.2222
.222.
.LL..
LL...
HH...
""", "hind"), Part(-1, 15, """
..2222
..222.
LLL...
HH....
""", "hind"), Part(0, 15, """
.2222
.222.
.LL..
.HH..
""", "hind"), Part(1, 15, """
2222.
.222.
..LLL
...HH
""", "hind")]
FAR_HIND = Part(4, 16, """
33
ll
ll
GG
""")
FAR_FORE = Part(12, 16, """
33
ll
ll
GG
""")


def side_pose(head=HEAD, tail=TAIL, dy=0, far=(FAR_FORE, FAR_HIND), near=(FORE[1], HIND[1])):
    return frame(far, [tail.moved(0, dy), BODY.moved(0, dy)], near, [head])


def side_walk():
    tails = [TAIL, TAIL, TAIL_OUT, TAIL_OUT, TAIL_OUT, TAIL]
    out = []
    for f in range(6):
        g = (f + 5) % 6
        far = (FORE[(g + 3) % 6].shaded(3), HIND[(f + 3) % 6].shaded(3))
        out.append(side_pose(HEAD.moved(0, NOD[f]), tails[f], RISE[f], far, (FORE[g], HIND[f])))
    return out


RUN_FORE = [Part(9, 15, """
2222...
.222LL.
....LLH
......H
""", "fore"), FORE[0], FORE[2], Part(7, 15, """
..222
.222.
HLL..
H....
""", "fore"), Part(8, 15, """
.222.
.222.
..LLH
....H
""", "fore"), Part(9, 14, """
2222...
22222..
...2LLH
.....LH
""", "fore")]
RUN_HIND = [Part(-4, 14, """
....22222
..22222..
LLL22....
HL.......
H........
""", "hind"), Part(-2, 14, """
..22222
.22222.
LL2....
HL.....
H......
""", "hind"), Part(1, 15, """
2222..
22222.
..LLL.
...HH.
""", "hind"), Part(2, 14, """
2222...
22222..
.2222..
...LLLH
.....LH
""", "hind"), Part(2, 15, """
2222..
.2222.
...LL.
...LL.
...HH.
""", "hind"), Part(-1, 15, """
..2222
.2222.
.LL...
LL....
HH....
""", "hind")]


def side_run():
    lift = [-2, -1, 0, -3, -1, -1]
    head = [(1, -1), (1, 1), (1, 1), (1, -2), (0, -1), (1, -1)]
    out = []
    for f in range(6):
        up = -1 if f in (0, 3) else 0
        far = [RUN_FORE[f].shaded(2, up), RUN_HIND[f].shaded(2, up)]
        near = [RUN_FORE[f].moved(0, up), RUN_HIND[f].moved(0, up)]
        out.append(frame(far, [TAIL_UP.moved(0, lift[f]), BODY.moved(0, lift[f])], near, [HEAD.moved(*head[f])]))
    return out


LYING = Part(0, 12, """
...ssssssss...
..1111111111..
.111111111112.
.2222222222222
22222222222222
22222222222322
2LLL333333LLL3
.HLLL444HHLLL.
""", "small", (-1, 0))
TAIL_LYING = Part(-2, 15, """
.WW
Ww.
tt.
TT.
""")
ROLLED = Part(0, 13, """
....sssssss...
..111111111...
.11111111111..
2222222222222.
2222222222222.
.33344444433..
""", "small", (-1, 0))
FALLEN = [Part(1, 17, """
222...
.2LL..
...LHH
""", "hind"), Part(9, 17, """
222...
.2LL..
...LHH
""", "fore")]


def side():
    """All the frames from the side, by the state they are of."""
    nose = shut(HEAD)
    low, sleeping = nose.moved(1, 5), frame([], [TAIL_LYING, LYING], [], [nose.moved(1, 5)])
    knee = Part(8, 18, ".222\nLLLH", "fore")
    far = [p.shaded(2, -1) for p in FALLEN]
    return {"stand": [side_pose()], "walk": side_walk(),
            "idle": [side_pose(HEAD.moved(1, 2)), side_pose(SNIFFING), side_pose(SNIFFING.moved(0, -1), TAIL_OUT),
                     side_pose(HEAD.moved(0, 1), TAIL_UP), side_pose(HEAD, TAIL_OUT), side_pose(HEAD, TAIL_UP)],
            "moo": [side_pose(HEAD.moved(0, -1)), side_pose(MOOING), side_pose(MOOING.moved(0, -1), TAIL_OUT)],
            "lie": [frame([], [TAIL_LYING, LYING], [], [HEAD.moved(1, 3)]), sleeping],
            "run": side_run(),
            "hurt": [side_pose(shut(MOOING).moved(-1), TAIL_UP, -1, (FORE[5].shaded(3), FAR_HIND), (FORE[4], HIND[1])),
                     side_pose(nose.moved(-1, 2), TAIL_OUT, 1), side_pose(HEAD.moved(0, 1), TAIL_OUT)],
            "death": [side_pose(nose.moved(0, 1), TAIL_OUT, 1),
                      frame([FAR_HIND], [TAIL.moved(0, 2), BODY.moved(0, 2)], [HIND[1], knee], [nose.moved(1, 4)]),
                      sleeping,
                      frame(far, [TAIL_LYING, ROLLED], FALLEN, [low]),
                      frame(far, [TAIL_LYING, ROLLED.moved(0, 1)], FALLEN, [low])]}


# ---- the front
FRONT_BODY = Part(1, 11, """
..sssss..
.1111111.
222222222
222222222
222222222
322222223
.3333333.
""", "smallfront")
FRONT_HEAD = Part(0, 6, """
...CFFFC...
..CCFFFCC..
xxCCFFFCCxx
xyxCFFFCxyx
.xEeCFCeEx.
..eeCFCee..
..CCCFCCC..
..CppPppC..
...pPPPp...
...nPPPn...
....qqq....
""")
FRONT_MOOING = Part(0, 4, """
...CFFFC...
xxCCFFFCCxx
xyxCFFFCxyx
.xEeCFCeEx.
..eeCFCee..
..CppPppC..
..pPPPPPp..
...nPPPn...
...pzzzp...
...czZzc...
...cqZqc...
....qqq....
""")
F_LEG, F_AHEAD = rows("222\nLLl\nLLl\nHHH"), rows("222\n222\nLLl\nLLl\nHHH")
F_BEHIND, F_LIFTED = rows("222\nLLl\nHHG"), rows("222\nLLl\nHHH")
F_HIND = [Part(3, 16, "33\nll\nGG"), Part(6, 16, "33\nll\nGG")]
F_TAIL = Part(9, 11, """
.WW.
WW.W
...t
..tT
""")


def front_pose(head=FRONT_HEAD, left=F_LEG, right=F_LEG, dy=0, back=(), hind=F_HIND, at=16, y=0):
    legs = [Part(1, at, left, "fore"), Part(7, at, right, "fore")]
    return frame(hind, list(back) + [FRONT_BODY.moved(0, dy)], legs, [head], x=3, y=y)


F_LYING = Part(-1, 13, """
...sssssss...
..111111111..
.11111111111.
2222222222222
2222222222222
33LL33333LL33
.LLHH444HHLL.
""", "smallfront", (-2, 0))


def front():
    """All the frames from the front, by the state they are of."""
    step = [F_AHEAD, F_LEG, F_BEHIND, F_BEHIND, F_LIFTED, F_LIFTED]
    head, mooing, asleep = FRONT_HEAD, FRONT_MOOING, shut(FRONT_HEAD)
    lift = [-2, -1, 0, -3, -1, -1]
    left = [(F_LIFTED, 16), (F_AHEAD, 16), (F_LEG, 16), (F_BEHIND, 14), (F_BEHIND, 15), (F_LIFTED, 15)]
    right = [(F_LIFTED, 15), (F_LIFTED, 16), (F_AHEAD, 16), (F_BEHIND, 14), (F_BEHIND, 15), (F_BEHIND, 16)]
    nose = [0, 1, 1, -2, -1, 0]
    run = []
    for f in range(6):
        hind = [h.moved(0, -1 if f in (0, 3, 5) else 0) for h in F_HIND]
        legs = [Part(1, left[f][1], left[f][0], "fore"), Part(7, right[f][1], right[f][0], "fore")]
        body = [F_TAIL.moved(0, -4 + lift[f]), FRONT_BODY.moved(0, lift[f])]
        run.append(frame(hind, body, legs, [head.moved(0, nose[f])], x=3, y=-1))

    def lying(h, body=F_LYING, legs=()):
        return frame([], [body], legs, [h], x=3)
    raised, knee = F_TAIL.moved(0, -2), rows("222\nHHH")
    out = [Part(-3, 18, "..22\nHLLL"), Part(10, 18, "22..\nLLLH")]
    return {"stand": [front_pose()],
            "walk": [front_pose(head.moved(0, NOD[f]), step[f], step[(f + 3) % 6], RISE[f], y=-1) for f in range(6)],
            "idle": [front_pose(head.moved(0, 2)), front_pose(head.moved(0, 3)), front_pose(head.moved(0, 3), back=[F_TAIL]),
                     front_pose(head.moved(0, 1), back=[raised]), front_pose(back=[F_TAIL]), front_pose(back=[raised])],
            "moo": [front_pose(head.moved(0, -1)), front_pose(mooing), front_pose(mooing.moved(0, -1), back=[F_TAIL])],
            "lie": [lying(head.moved(0, 2)), lying(asleep.moved(0, 3))],
            "run": run,
            "hurt": [front_pose(shut(mooing).moved(0, -1), F_LIFTED, F_LEG, -1, [F_TAIL]),
                     front_pose(asleep.moved(0, 2), dy=1, back=[F_TAIL]), front_pose(head.moved(0, 1))],
            "death": [front_pose(asleep.moved(0, 1), F_LEG, F_LIFTED, 1, [F_TAIL]),
                      front_pose(asleep.moved(0, 2), knee, knee, 2, at=18), lying(asleep.moved(0, 3)),
                      lying(asleep.moved(0, 3), legs=out), lying(asleep.moved(0, 3), flat(F_LYING), out)]}


# ---- the back
BACK_HEAD = Part(0, 6, """
...ccccc...
..ccccccc..
xxcccccccxx
xxxcccccxxx
.xxcccccxx.
""")
BACK_BODY = Part(1, 9, """
..sssss..
.1111111.
111111111
222222222
222222222
222222222
222333222
322333223
.3333333.
""", "smallback")
B_TAIL = Part(4, 10, """
.W.
VWV
VWV
VWV
.WV
.tT
.tT
""")
B_TAIL_OUT = Part(4, 10, """
.W....
VWw...
.VWwV.
..VWwV
....tt
....tT
""")
B_TAIL_UP = Part(5, 6, """
.WW.
WWtt
W.tT
W...
Ww..
""")
B_LEG, B_AHEAD = rows("222\nLLl\nLLl\nHHH"), rows("222\nLLl\nHHH")
B_BEHIND, B_LIFTED = rows("222\n222\nLLl\nLLl\nHHH"), rows("222\nLLl\nGGG")
B_FORE = [Part(3, 16, "33\nll\nGG"), Part(6, 16, "33\nll\nGG")]
B_LYING = Part(-1, 12, """
...sssssss...
..111111111..
.11111111111.
2222222222222
2222222222222
3222223322223
33LL33333LL33
.LLHH444HHLL.
""", "smallback", (-2, 0))


def back_pose(head=0, tail=B_TAIL, left=B_LEG, right=B_LEG, dy=0, at=16, y=0):
    """The calf with its head `head` lower than it stands (None: down at the grass, out of sight)."""
    behind = [] if head is None else [BACK_HEAD.moved(0, head)]
    legs = [Part(1, at, left, "hind"), Part(7, at, right, "hind")]
    return frame(B_FORE, behind + [BACK_BODY.moved(0, dy)], legs, [tail.moved(0, dy)], x=3, y=y)


def back():
    """All the frames from the back, by the state they are of."""
    step = [B_AHEAD, B_LEG, B_BEHIND, B_BEHIND, B_LIFTED, B_LIFTED]
    tails = [B_TAIL, B_TAIL.moved(1), B_TAIL.moved(1), B_TAIL, B_TAIL.moved(-1), B_TAIL.moved(-1)]
    lift = [-2, -1, 0, -3, -1, -1]
    left = [(B_LIFTED, 16), (B_LIFTED, 15), (B_LIFTED, 16), (B_AHEAD, 14), (B_AHEAD, 16), (B_BEHIND, 16)]
    right = [(B_BEHIND, 15), (B_LIFTED, 16), (B_LIFTED, 16), (B_AHEAD, 14), (B_AHEAD, 15), (B_LEG, 16)]
    nose = [-1, 0, 1, -3, -1, -1]
    run = []
    for f in range(6):
        fore = [p.moved(0, -2 if f in (0, 3, 5) else 0) for p in B_FORE]
        legs = [Part(1, left[f][1], left[f][0], "hind"), Part(7, right[f][1], right[f][0], "hind")]
        body = [BACK_HEAD.moved(0, nose[f]), BACK_BODY.moved(0, lift[f])]
        run.append(frame(fore, body, legs, [B_TAIL_UP.moved(0, lift[f])], x=3, y=-1))

    def lying(low, body=B_LYING, legs=(), tail=3):
        return frame([], [BACK_HEAD.moved(0, low), body], legs, [B_TAIL_OUT.moved(0, tail)], x=3)
    knee = rows("222\nHHH")
    out = [Part(-3, 18, "..22\nHLLL"), Part(10, 18, "22..\nLLLH")]
    return {"stand": [back_pose()],
            "walk": [back_pose(NOD[f], tails[f], step[f], step[(f + 3) % 6], RISE[f], y=-1) for f in range(6)],
            "idle": [back_pose(2), back_pose(None), back_pose(None, B_TAIL_OUT), back_pose(1, B_TAIL_UP), back_pose(0, B_TAIL_OUT),
                     back_pose(0, B_TAIL_UP)],
            "moo": [back_pose(-1), back_pose(-1, B_TAIL_OUT), back_pose(-2, B_TAIL_OUT)],
            "lie": [lying(3), lying(5)],
            "run": run,
            "hurt": [back_pose(-2, B_TAIL_UP, B_LEG, B_LIFTED, -1), back_pose(2, B_TAIL_OUT, dy=1), back_pose(1, B_TAIL_OUT)],
            "death": [back_pose(1, B_TAIL_OUT, B_LEG, B_LIFTED, 1), back_pose(4, B_TAIL_OUT, knee, knee, 2, 18), lying(5),
                      lying(5, legs=out), lying(6, flat(B_LYING), out, 4)]}
