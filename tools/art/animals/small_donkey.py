"""The donkey and its foal standing, as parts of letters (as in small_parts.py, which lays them among the others), their heads at
the ground, and what a donkey wears: the pack bags, and the collar and the straps it draws a cart by.

The letters are the horse's (inks.DONKEYS), with W, w the pale belly and the pale ring of the eye, S the dark stripe over the
shoulders.
"""

from inks import FAR
from small_kit import half, mirrored, part, recoloured


def far(p, dx, dy):
    return recoloured((p[0] + dx, p[1] + dy, p[2]), FAR["cattle"])


def donkey(_breed):
    tail = part(-1, 9, """
..33
.33.
.3..
.3..
.t..
tTt.
tT..
.T..
""")
    body = part(2, 8, """
.ssssss......
s111111S11111
1111111S11111
2222222S22222
2222222S22222
.wwwwwwwwww3.
""")
    head = part(11, 0, """
...x...x..
...xx.xx..
...Xx.Xx..
...tXxCx..
..ttCCCCC.
..tTCWEeCW
..tTCWeeWWp
.ttTCCCCWpp
.tTc1ccWWnp
ttT11v.qqq.
.t1111.....
..1112.....
""")
    hind = part(2, 12, """
2222
.223
.Ll.
.Ll.
.Ll.
.HHH
""")
    fore = part(12, 12, """
222
223
.Ll.
.Ll.
.Ll.
.HHH
""")
    side = ([far(hind, 3, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
    head_front = half(1, 0, """
x...
xx..
Xx..
Xx.t
.xtT
.CtT
CCCt
EeCC
eeCC
WWCW
.WWW
.pnp
.qqq
""")
    body_front = half(0, 11, """
..111
.1111
12222
22222
22222
33333
""")
    leg = part(0, 16, """
22.
Ll.
Ll.
HH.
""")
    between = part(3, 16, """
444
m.m
4.4
G.G
""")
    front = ([between], [body_front], [leg, mirrored(leg, 9)], [head_front])
    head_back = half(1, 0, """
x...
xx..
xx..
xx.t
.xtT
.CtT
.CtT
.CtT
.1tT
.1tT
""")
    body_back = half(0, 9, """
..11S
.111S
1111S
11111
22222
22222
33233
33333
""")
    back = ([between], [head_back, body_back], [leg, mirrored(leg, 9)], [half(4, 12, """
3
3
3
t
T
T
""")])
    return side, front, back


def donkey_foal(_breed):
    tail = part(0, 7, """
.3
3.
3.
T.
""")
    body = part(1, 6, """
.sssss...
s11111S11
111111S11
222222222
.wwwwww3.
""")
    head = part(7, 0, """
..x..x...
..xx.xx..
..Xx.Xx..
..tXCCx..
.ttCCCC..
.tCWEeCW.
.tCWeeWWp
.t1CCWpnp
.111vqq..
.112.....
""")
    hind = part(1, 10, """
222
.Ll
.Ll
.HH
""")
    fore = part(7, 10, """
222
.Ll
.Ll
.HH
""")
    side = ([far(hind, 2, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
    head_front = half(0, 0, """
x...
xx..
Xx..
Xx.t
.xtT
CCCt
EeCC
eeCC
WWWW
.pnp
..qq
""")
    body_front = half(0, 9, """
.111
2222
2222
""")
    leg = part(0, 11, """
22
Ll
HH
""")
    between = part(3, 11, "3")
    front = ([between], [body_front], [leg, mirrored(leg, 7)], [head_front])
    head_back = half(0, 0, """
x...
xx..
xx..
xx.t
.xtT
.CtT
.CtT
.1tT
""")
    body_back = half(0, 7, """
..1S
.11S
111S
1111
2222
3333
""")
    back = ([between], [head_back, body_back], [leg, mirrored(leg, 7)], [half(3, 9, """
3
3
t
T
""")])
    return side, front, back


# The heads at the ground, from the side.
GRAZING = {
    "donkey": [part(12, 6, """
t........
Tt..xx...
tT1xXXx...
.tT1xXCx..
..tT1CCC..
...tCWEeC.
...cCWeeWW
....cCWWWp
.....cWpnp
.....qqqq.
""")],
    "donkey_foal": [part(7, 4, """
t.......
Tt.xx...
tT1XXx..
.t1xCCC.
.1CWEeC.
..CWeeWp
...cWpnp
....qqq.
""")],
}

# What a donkey wears, by the view: the side, the front, the back.
BLANKET = [
    part(5, 8, """
788888887
777777777
"""),
    part(0, 10, """
7.......7
7.......7
"""),
    part(0, 8, """
..88888..
.7777777.
"""),
]
PACKS = [
    part(4, 6, """
..++++++..
.++++++++.
**********
/0///0///%
/0///0///%
/////////%
/%/%/%/%%$
.$$$$$$$$.
"""),
    part(-2, 10, """
++.........++
//.........//
0/.........0/
/%.........%/
/%.........%/
$$.........$$
"""),
    part(-2, 7, """
...+++++++...
.***********.
//*.......*//
/%.........%/
/%.........%/
$$.........$$
"""),
]
HARNESS = [
    part(3, 8, """
.........00
........00.
.......000.
999999900..
.......00..
......99...
"""),
    part(0, 11, """
.0.....0.
00.....00
.00...00.
..00000..
"""),
    part(0, 9, """
...000...
.0000000.
0.......0
0.......0
"""),
]

# What each look of the gear lays over the donkey, in the order of Tack: nothing for a saddle, which it does not wear, the pack
# bags on their blanket, the collar and the straps of a cart.
GEAR = {"saddle": [], "packs": [BLANKET, PACKS], "harness": [HARNESS]}
