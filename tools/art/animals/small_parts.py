"""The animals standing, as parts of letters: the wolf, the horse and the foal, the cattle, the sheep, the hens, and the goose,
the crane and the swan. small_moves.py moves the parts from frame to frame; the letters are the inks of inks.py.

`BEASTS[name](breed)` gives the side (facing right), the front and the back, each as (what is behind, the body, the near legs,
the head), the lists small_kit.frame lays in that order; seen from behind the last is the tail. The breed matters where its
patches are drawn (`PATCHES`, `PINTO`: # is a cell of the coat's other fur).
"""

import small_donkey
from inks import FAR, PATCH
from small_kit import half, mirrored, part, recoloured, spotted


def far(p, dx=0, dy=0, fur="cattle"):
    """A leg of the far side: darker, a little aside."""
    return recoloured((p[0] + dx, p[1] + dy, p[2]), FAR[fur])


# name -> what draws it, by the breed.
BEASTS = {}
# The letters no outline goes round: the legs and the beaks of birds.
BARE = {}


def wolf():
    tail = part(0, 4, """
..DD
.DDd
DDd.
Dd..
ml..
""")
    body = part(2, 4, """
..DDDDDDD.
.DDDDDdDDd
DDdDdDmddl
mmdmmmmmml
mmmllwwlmm
""")
    head = part(10, -1, """
..D..D...
.DD.DD...
.DoDdD...
Ddddddd..
ddmdynoo.
dmlwwwoon
mlwwwwww.
mllwww...
.mlw.....
""")
    hind = part(2, 8, """
mmmd
.mmd
.md.
.md.
.md.
.lww
""")
    fore = part(10, 8, """
mml
mld
ml.
ml.
ml.
lww
""")
    shaded = lambda p, dx: far(p, dx, -1, "wolf")
    side = ([shaded(hind, 3), shaded(fore, 2), tail], [body], [hind, fore], [head])
    head_front = half(0, 0, """
D....
DD...
DoDdd
doddD
ddmdd
dynmd
mlwwo
lwwwo
.lwwn
.mlww
""")
    body_front = half(1, 9, """
dmlw
dmll
ddml
""")
    leg = part(1, 11, """
ml
ml
ww
""")
    front = (
        [
            part(3, 11, """
DDD
D.D
""")
        ],
        [body_front],
        [leg, mirrored(leg, 9)],
        [head_front],
    )
    head_back = half(0, 0, """
D....
DD...
DDDdd
DDddd
dddDD
.ddDD
""")
    body_back = half(0, 5, """
.mdDD
mdDDD
mdDDD
mmdDD
mmddD
.mmd.
""")
    leg = part(1, 10, """
mm
md
ww
""")
    back = (
        [
            part(3, 11, """
DDD
D.D
""")
        ],
        [head_back, body_back],
        [leg, mirrored(leg, 9)],
        [
            half(3, 6, """
.D
Dd
Dd
Dd
.m
.m
""")
        ],
    )
    return side, front, back


BEASTS["wolf"] = lambda breed: wolf()


def wolf_pup():
    tail = part(0, 3, "D.\nDd\n.d")
    body = part(1, 4, """
.DDDDD.
DDdDddd
mdddmdm
mmwwlmm
""")
    head = part(5, 0, """
.D..D..
Dod.Dd.
dddddd.
ddmynd.
dmlwwon
mlwwwo.
.lwww..
""")
    hind = part(1, 7, "mmd\n.md\n.ww")
    fore = part(6, 7, "ml\nml\nww")
    shaded = lambda p, dx: far(p, dx, -1, "wolf")
    side = ([shaded(hind, 2), shaded(fore, 1), tail], [body], [hind, fore], [head])
    fh = half(0, 0, "D...\nDo.d\nDddd\nddmd\nmynd\nmnwo\nlwwn\n.lww")
    leg = part(1, 9, "m\nw")
    front = ([part(3, 9, "D")], [half(1, 7, "mlw\ndml\nmlm")], [leg, mirrored(leg, 7)], [fh])
    hb = half(0, 0, "D...\nDD.d\nDddd\nDddd\nmddD\n.ddD")
    bb = half(1, 5, "ddD\nmdD\nmdD\nmmd\nmmd")
    back = ([part(3, 9, "D")], [hb, bb], [leg, mirrored(leg, 7)], [part(3, 5, "D\nd\nm")])
    return side, front, back


BEASTS["wolf_pup"] = lambda breed: wolf_pup()
PINTO = {
    "side": (
        """
..###....###..
.#####...####.
######...#####
#####....#####
###.......###.
##............
"""
    ),
    "front": (
        """
###..
##...
#...#
...##
....#
"""
    ),
    "back": (
        """
.####...
#####...
####..##
##...###
......##
"""
    ),
}


def horse(breed):
    patches = PINTO if breed == "pinto" else {}
    tail = part(0, 9, """
..t
.tt
ttT
tT.
tT.
tT.
tT.
TT.
.T.
""")
    body = part(2, 8, """
..ss.......ss..
.s11sssssss111.
s11111111111111
111111111111112
222222222222222
222233333332223
.33344444443333
""")
    body = spotted(body, patches.get("side"), PATCH)
    head = part(12, 0, """
......x....
....txx....
...ttCCC...
...tTCCEeF.
..ttTCCeeCF
..tTcCCCCCpp
..tTccCCCpnP
.ttT1vccvqq.
.tT111vv....
ttT1112.....
tT11112.....
.111122.....
""")
    hind = part(2, 13, """
22233
.2223
.223.
.Ll..
.Ll..
.Ll..
.HHH.
""")
    fore = part(13, 13, """
2223
2223
.23.
.Ll.
.Ll.
.Ll.
.HHH
""")
    side = ([far(hind, 4, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
    head_front = half(1, 1, """
.x..
xytt
xCtT
CCCt
EeCF
eeCF
cCCF
.CFF
.pPP
.pnP
.qqq
""")
    body_front = half(0, 10, """
..111
.1111
11222
22222
22222
32223
32233
""")
    leg = part(0, 16, """
22
22
Ll
Ll
HH
""")
    if patches:
        body_front = spotted(body_front, patches["front"], PATCH)
    front = (
        [
            part(3, 16, """
333
l.l
m.m
G.G
""")
        ],
        [body_front],
        [leg, mirrored(leg, 9)],
        [head_front],
    )
    head_back = half(1, 0, """
x...
xx..
xxtt
.CtT
.CtT
.ctT
.ctT
.1tT
.1tT
""")
    body_back = half(0, 8, """
..sst
.s11t
s1111
11111
11111
22222
22222
32223
32233
""")
    body_back = spotted(body_back, patches.get("back"), PATCH)
    back = (
        [
            part(3, 16, """
333
l.l
m.m
G.G
""")
        ],
        [head_back, body_back],
        [leg, mirrored(leg, 9)],
        [
            half(3, 10, """
.t
tt
tT
tT
tT
tT
.T
.T
""")
        ],
    )
    return side, front, back


BEASTS["horse"] = horse


def foal(breed):
    tail = part(0, 6, """
.tt
ttT
tT.
.T.
""")
    body = part(1, 5, """
..ss...s..
.s11sss11.
1111111111
2223333223
""")
    head = part(8, 0, """
...x....
..xxx...
..tCCC..
.tTCEeF.
.tTCeeFp
.tTcCCpn
.t11vqq.
.T112...
.1112...
""")
    hind = part(1, 9, """
223
.Ll
.Ll
.Ll
.HH
""")
    fore = part(8, 9, """
223
.Ll
.Ll
.Ll
.HH
""")
    side = ([far(hind, 2, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
    head_front = half(0, 0, """
x...
xytt
.CtT
CCCt
EeCF
eeCF
.CFF
.pnP
..qq
""")
    body_front = half(0, 8, """
.111
2222
2222
3223
""")
    leg = part(0, 11, """
22
Ll
Ll
HH
""")
    front = ([part(3, 11, "3")], [body_front], [leg, mirrored(leg, 7)], [head_front])
    head_back = half(0, 0, """
x...
xxtt
.CtT
.CtT
.ctT
.1tT
""")
    body_back = half(0, 5, """
..st
.s1t
1111
1111
2222
2222
3223
""")
    back = (
        [part(3, 11, "3")],
        [head_back, body_back],
        [leg, mirrored(leg, 7)],
        [
            half(2, 7, """
.t
tt
tT
tT
.T
""")
        ],
    )
    return side, front, back


BEASTS["foal"] = foal
BEASTS["donkey"] = small_donkey.donkey
BEASTS["donkey_foal"] = small_donkey.donkey_foal
PATCHES = {
    "pied": {
        "side": (
            """
..###....######
.#####...######
######....#####
.####..#..####.
..##..###..###.
......###...##.
.......#.......
"""
        ),
        "front": (
            """
##....###
###...###
##.....##
#.......#
"""
        ),
        "back": (
            """
###......
####...##
###...###
#.....###
.......##
"""
        ),
        "small": (
            """
.###...##
#####..##
.###....#
..#......
"""
        ),
        "sf": (
            """
##...##
#.....#
"""
        ),
        "sb": (
            """
.##....
###..##
#....##
"""
        ),
    },
    "red_pied": {
        "side": (
            """
......###..###.
....##########.
#..###########.
##.#########...
##..###.####...
#....#...##....
"""
        ),
        "front": (
            """
###...###
###...###
##.....##
.#.....#.
"""
        ),
        "back": (
            """
..#####..
.#######.
#.#####.#
##..#..##
"""
        ),
        "small": (
            """
..######.
.#######.
..#####..
...##....
"""
        ),
        "sf": (
            """
##...##
##...##
"""
        ),
        "sb": (
            """
.#####.
#.###.#
...#...
"""
        ),
    },
    "belted": {"side": "\n".join(["......####....."] * 9), "small": "\n".join(["...###..."] * 6)},
}


def cattle(kind):
    def views(breed):
        patches = PATCHES.get(breed, {})
        bull = kind == "bull"
        milked = kind == "milked"
        tail = part(0, 4, """
.WW
WW.
W..
w..
w..
tt.
tT.
.T.
""")
        if bull:
            body = part(2, 2, """
...........ss..
..ss...ssss11..
.s111sss111111.
111111111111111
111111111111111
222222222222223
222232222232233
.33334444443333
""")
            head = part(14, 0, """
...hh...
..hhh.jh
..jjssjj
yxCCFFF.
xxCCFFFf
.vCEeFpp
.vCeeCpP
.vCCCpnP
.vvCCqqq
..vvvqq.
""")
        else:
            body = part(2, 3, """
..ss.......s...
.s11sssssss11..
11111111111111.
111111111111111
222211111122222
222232222232223
.33333333333333
..334444444333.
""")
            head = part(14, 0, """
..h..h..
..hh.hh.
...jjj..
xxCCFFF.
yxCCFFFf
.vCEeFpp
.vCeeCpP
.vCCCpnP
.vvCCqqq
...vvqq.
""")
        body = spotted(body, patches.get("side"), PATCH)
        udder = (
            []
            if bull
            else [
                (
                    part(6, 8, """
.uuu.
uuuuu
.uUU.
""")
                    if not milked
                    else part(7, 9, """
uuu
.UU
""")
                )
            ]
        )
        hind = part(2, 9, """
2223
2223
.LL3
.LLl
.HHH
""")
        fore = part(12, 9, """
222
222
LL3
LLl
HHH
""")
        side = ([far(hind, 3, -1), far(fore, 3, -1), tail], [body] + udder, [hind, fore], [head])
        if bull:
            head_front = half(-1, 0, """
h.......
hh...sss
hhj.sCFF
.hjjCCFF
.xxCCFFF
.yyCCCFF
...CEeCF
...CeeCF
...CCCCF
...vppPP
....pnPP
....qqqq
""")
            body_front = half(0, 3, """
....111
.111111
2222222
2222222
2222222
2222222
3222223
.322233
..33344
""")
            wide = 13
        else:
            head_front = half(0, 0, """
h.....
hh....
hjCCFF
.jjCFF
xxCCCF
yxCEeF
..CeeF
..CCCF
..CCCF
..pPPP
..pnPP
...qqq
""")
            body_front = half(1, 4, """
.1111
11111
22222
22222
22222
32222
32223
.3333
""")
            wide = 11
        body_front = spotted(body_front, patches.get("front"), PATCH)
        leg = part(1, 10, """
222
222
LLl
HHH
""")
        front = (
            [part(4, 11, "4" * (wide - 8) + "\n" + "4" * (wide - 8))],
            [body_front],
            [leg, mirrored(leg, wide)],
            [head_front],
        )
        if bull:
            head_back = half(-1, 0, """
h.......
hh...sss
hhj.sccc
.hjjcccc
.xx11111
""")
            body_back = half(0, 3, """
....sss
..s1111
.111111
1111111
2222222
2222222
2222222
3222222
.322223
""")
        else:
            head_back = half(0, 0, """
h.....
hh....
hjcccc
.jjccc
xx1111
""")
            body_back = half(1, 3, """
..sss
.s111
11111
11111
22222
22222
22222
32222
.3222
""")
        body_back = spotted(body_back, patches.get("back"), PATCH)
        middle = wide // 2
        tail_back = half(middle - 1, 4, """
.W
.W
.W
VW
VW
Vw
tt
tT
.T
""")
        udder_back = (
            []
            if bull
            else [
                (
                    part(middle - 2, 9, """
uuuuu
.uuu.
""")
                    if not milked
                    else part(middle - 1, 10, "uuu")
                )
            ]
        )
        back = (
            [part(4, 11, "4" * (wide - 8) + "\n" + "4" * (wide - 8))],
            [head_back, body_back] + udder_back,
            [leg, mirrored(leg, wide)],
            [tail_back],
        )
        return side, front, back

    return views


for k in ("cow", "milked", "bull"):
    BEASTS[k] = cattle(k)


def calf(breed):
    patches = PATCHES.get(breed, {})
    tail = part(0, 4, """
.W
W.
w.
t.
T.
""")
    body = part(1, 3, """
.ssssss..
s11111111
111111111
222222222
322333223
""")
    body = spotted(body, patches.get("small"), PATCH)
    head = part(8, 0, """
..CFF.
xxCFFF
yxCFFF
.CEeFp
.CeepP
.vCCpn
..vqq.
""")
    hind = part(1, 7, """
223
.LL
.Ll
.HH
""")
    fore = part(7, 7, """
223
.LL
.Ll
.HH
""")
    side = ([far(hind, 2, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
    head_front = half(-1, 0, """
...CF
xxCCF
yxCCF
..EeF
..eeF
..CCF
..pPP
..pnP
...qq
""")
    body_front = half(0, 4, """
.111
2222
2222
2222
.333
""")
    body_front = spotted(body_front, patches.get("sf"), PATCH)
    leg = part(0, 8, """
22
Ll
HH
""")
    front = ([part(3, 8, "4")], [body_front], [leg, mirrored(leg, 7)], [head_front])
    head_back = half(-1, 0, """
...cc
xxccc
xxccc
..sss
""")
    body_back = half(0, 3, """
.sss
1111
1111
2222
2222
.333
""")
    body_back = spotted(body_back, patches.get("sb"), PATCH)
    back = (
        [part(3, 8, "4")],
        [head_back, body_back],
        [leg, mirrored(leg, 7)],
        [
            half(2, 4, """
.W
.W
.w
.t
tT
""")
        ],
    )
    return side, front, back


BEASTS["calf"] = calf


def sheep(stage, ram):
    def views(breed):
        if stage == "full":
            body = part(0, 0, """
..21..21..
.2111221.1
2211221121
2112112212
3221221222
3322322323
.433333333
..4433344.
""")
        elif stage == "half":
            body = part(0, 2, """
..1212121.
.211211212
2212112122
3322322323
.433434334
""")
        else:
            body = part(0, 3, """
.SSsSSsS..
SSSSsSSSSs
sSsSSsSSss
.tstsststt
""")
        head = (
            part(7, 1, """
.gFF..
gfFFF.
gfEeF.
gfeeFF
.gfFFn
..gfn.
""")
            if stage != "shorn"
            else part(7, 0, """
.gFF..
gfFFF.
gfEeF.
gfeeFF
.sfFFn
ssgfn.
""")
        )
        cap = (
            [
                part(6, 0, """
..121.
.2112.
212...
22....
322...
3T....
""")
            ]
            if stage == "full"
            else (
                [
                    part(6, 1, """
..12..
.21...
22....
2.....
""")
                ]
                if stage == "half"
                else []
            )
        )
        horn = (
            [
                part(5, 1, """
.hhj.
hjJhj
hJhJh
.hjJj
..jj.
""")
            ]
            if ram
            else []
        )
        hind = part(1, 7, """
Ll
Ll
HH
""")
        fore = part(7, 7, """
Ll
Ll
HH
""")
        side = ([far(hind, 2, -1, "sheep"), far(fore, 2, -1, "sheep")], [body], [hind, fore], [head] + cap + horn)
        # front
        if stage == "full":
            body_front = half(0, 0, """
...11
..111
.1122
22222
22222
32222
33222
.3333
""")
        elif stage == "half":
            body_front = half(1, 1, """
..12
.121
2212
2122
3212
3222
.433
""")
        else:
            body_front = half(1, 2, """
.SSS
SSSS
sSSS
sssS
.tss
""")
        if stage != "shorn":
            face = (
                half(0, 2, """
..222
TTFFF
.TEFF
.TeFF
..FFF
..fnn
...fn
""")
                if stage == "full"
                else half(0, 2, """
..222
FfFFF
..EFF
..eFF
..FFF
..fnn
...fn
""")
            )
        else:
            face = half(0, 1, """
...FF
FfFFF
..EFF
..eFF
..FFF
..fnn
...fn
""")
        horns = []
        if ram:
            face = (
                half(0, 2, """
..222
.TFFF
..FEF
..FeF
..FFF
..fnn
...fn
""")
                if stage != "shorn"
                else half(0, 1, """
...FF
..FFF
..FEF
..FeF
..FFF
..fnn
...fn
""")
            )
            horn_front = part(-1, 2, """
.hhj
hjJh
hJjh
jhj.
.jj.
""")
            horns = [horn_front, mirrored(horn_front, 9)]
        leg = part(1, 7, """
Ll
Ll
HH
""")
        front = ([part(4, 7, "T")] if stage == "full" else [], [body_front], [leg, mirrored(leg, 9)], [face] + horns)
        if stage == "full":
            body_back = half(0, 0, """
...11
..112
.1121
21122
12211
22122
32221
.3323
""")
            head_back = []
        elif stage == "half":
            body_back = half(1, 2, """
..12
.121
1212
2121
2212
3222
.333
""")
            head_back = [
                half(0, 1, """
..122
fF112
.f...
""")
            ]
        else:
            body_back = half(1, 2, """
.SSS
SSSS
SSsS
sSSs
.sts
""")
            head_back = [
                half(0, 0, """
...FF
FfFFF
..fFF
""")
            ]
        tail_back = [
            (
                half(3, 3, """
.1
12
23
""")
                if stage != "shorn"
                else half(3, 3, """
.s
.s
.t
""")
            )
        ]
        if ram:
            horn_front = part(-1, 1, """
.hhj
hjJh
hJjh
jhj.
.jj.
""")
            head_back = head_back + [horn_front, mirrored(horn_front, 9)] if stage != "full" else head_back
            back = (
                [part(4, 7, "T")] if stage == "full" else [],
                ([horn_front, mirrored(horn_front, 9)] if stage == "full" else []) + head_back + [body_back],
                [leg, mirrored(leg, 9)],
                tail_back,
            )
        else:
            back = ([part(4, 7, "T")] if stage == "full" else [], head_back + [body_back], [leg, mirrored(leg, 9)], tail_back)
        return side, front, back

    return views


for stage in ("full", "half", "shorn"):
    BEASTS["sheep " + stage] = sheep(stage, False)
    BEASTS["ram " + stage] = sheep(stage, True)


def lamb(breed):
    body = part(0, 3, """
.SSSSS.
SSsSSSs
tsSSsSs
.ttstt.
""")
    head = part(5, 0, """
.fFF.
gfFFF
gfEeF
.feeF
.gfFn
""")
    hind = part(1, 6, """
L
L
H
""")
    fore = part(5, 6, """
L
L
H
""")
    side = ([far(hind, 1, 0, "sheep"), far(fore, 1, 0, "sheep"), part(-1, 4, "s\nt")], [body], [hind, fore], [head])
    head_front = half(0, 0, """
..FF
fFFF
.EFF
.eFF
.fFF
..fn
""")
    body_front = half(0, 4, """
.SSS
sSSS
tsSS
.tts
""")
    leg = part(1, 7, """
L
L
H
""")
    front = ([], [body_front], [leg, mirrored(leg, 7)], [head_front])
    head_back = half(0, 0, """
..FF
fFFF
.fFF
..ff
""")
    body_back = half(0, 3, """
..SS
.SSS
SSsS
sSSs
.tst
""")
    leg = part(1, 7, """
L
L
H
""")
    back = (
        [],
        [head_back, body_back],
        [leg, mirrored(leg, 7)],
        [
            half(3, 5, """
s
s
t
""")
        ],
    )
    return side, front, back


BEASTS["lamb"] = lamb


def hen(breed):
    body = part(0, 1, """
d.......
dt...h..
dbd.Bhh.
.bBBBhh.
.bddbhh.
..bbhh..
""")
    head = part(4, 0, """
.RR.
Bhh.
BheY
BhhR
""")
    side = (
        [
            part(3, 7, """
y.y
yyyy
""")
        ],
        [body],
        [],
        [head],
    )
    from_front = half(0, 0, """
...R
..RR
..hh
..eh
..hY
.hhR
bhhh
bBhh
.Bhh
""")
    front = ([part(2, 9, "y.y")], [from_front], [], [])
    from_back = half(0, 0, """
...R
..RR
..BB
..BB
.BBB
.Btt
Btdd
btdd
.btt
""")
    back = ([part(2, 9, "y.y")], [from_back], [], [])
    return side, front, back


BEASTS["hen"] = hen
BARE["hen"] = "yYR"


def rooster(breed):
    body = part(0, 2, """
.gG......
gG.G..OO.
G.gG.oOO.
..GgcoOOw
..GcoOOOw
...DccOD.
...DDDD..
""")
    head = part(5, 0, """
R.R.
RRRR
OOO.
OOeY
oOwR
oOwR
""")
    side = (
        [
            part(4, 9, """
y.y
yyyy
""")
        ],
        [body],
        [],
        [head],
    )
    from_front = half(0, 0, """
...R
.R.R
.RRR
..Ow
..eO
..OY
.wRR
oOOw
cOOw
cDDO
.DDD
""")
    front = ([part(2, 11, "y.y")], [from_front], [], [])
    from_back = half(0, 0, """
...R
.R.R
.RRR
..Ow
..OO
..OO
.oGG
oGgG
cGgG
cDGg
.DGG
""")
    back = ([part(2, 11, "y.y")], [from_back], [], [])
    return side, front, back


BEASTS["rooster"] = rooster
BARE["rooster"] = "yYR"


def chick(breed):
    side = (
        [part(1, 4, "y.")],
        [
            part(0, 0, """
..BB.
..BeY
BBBh.
.bBB.
""")
        ],
        [],
        [],
    )
    front = (
        [part(0, 4, "y.y")],
        [
            part(0, 0, """
BhB
eYe
BhB
bBb
""")
        ],
        [],
        [],
    )
    back = (
        [part(0, 4, "y.y")],
        [
            part(0, 0, """
BhB
BBB
bBb
bbb
""")
        ],
        [],
        [],
    )
    return side, front, back


BEASTS["chick"] = chick
BARE["chick"] = "yY"


def duckling(_breed):
    """A yellow ball with a dark crown and back and a flat bill."""
    side = (
        [part(1, 5, "o.o")],
        [
            part(0, 0, """
...dd..
...Bey.
...BBYy
BdddBB.
.BBBB..
""")
        ],
        [],
        [],
    )
    front = (
        [part(1, 5, "o.o")],
        [
            part(0, 0, """
.ddd.
.eBe.
.yYy.
BBBBB
.BBB.
""")
        ],
        [],
        [],
    )
    back = (
        [part(1, 5, "o.o")],
        [
            part(0, 0, """
.ddd.
.ddd.
.BdB.
BdddB
.BBB.
""")
        ],
        [],
        [],
    )
    return side, front, back


BEASTS["duckling"] = duckling
BARE["duckling"] = "o"


def ostrich_chick(_breed):
    """A ball of dry grass with dark specks on long legs, its neck not yet bare."""
    side = (
        [part(2, 8, "q.q\nq.q\nqqqq")],
        [
            part(0, 0, """
.....dd..
.....peoo
.....pp..
.....pp..
..dsdpp..
sdssdsp..
dssdsss..
.wsswww..
""")
        ],
        [],
        [],
    )
    front = (
        [part(1, 8, "q...q\nq...q\nq...q")],
        [
            part(0, 0, """
..ddd..
..epe..
..poo..
..ppp..
.sdpds.
sdsssds
ssdsdss
.wwwww.
""")
        ],
        [],
        [],
    )
    back = (
        [part(1, 8, "q...q\nq...q\nq...q")],
        [
            part(0, 0, """
..ddd..
..ddd..
..pdp..
..ppp..
.dspsd.
sdsdsds
dssdssd
.sdsds.
""")
        ],
        [],
        [],
    )
    return side, front, back


BEASTS["ostrich_chick"] = ostrich_chick
BARE["ostrich_chick"] = "q"


def goose(breed):
    body = part(0, 4, """
....dddddd..
.dddmmdmmdl.
DDdmlmmlmml.
WWDDDmmmlll.
.WWwDDmll...
...wwwww....
""")
    head = part(8, 0, """
.HHh.
Hhhe.
Hhhhoo
.Hhl.
.Hhl.
.Hhll
""")
    leg = part(5, 10, """
R.r
RRrr
""")
    side = ([leg], [body], [], [head])
    from_front = half(0, 0, """
..HH
..eh
..ho
..hO
...h
..dh
.dml
dmll
dmll
Dmll
.www
""")
    from_back = half(0, 0, """
..HH
..HH
..HH
..HH
...H
..dH
.ddd
dmmd
dmld
DmDD
.WWW
""")
    feet = part(1, 11, """
r...r
r...r
""")
    return side, ([feet], [from_front], [], []), ([feet], [from_back], [], [])


BEASTS["goose"] = goose
BARE["goose"] = "rR"


def crane(breed):
    body = part(0, 8, """
...mmmmmm.
.dmmlmmmmm
DDmmmlmmmm
DDDdmmmmm.
DDDDDddd..
.DD.D.....
""")
    head = part(8, 0, """
.cc...
WHHy..
WHHboo
.WH...
.WH...
.WH...
.WH...
.dH...
.mH...
""")
    side = (
        [
            part(5, 12, """
R..r
R..r
R..r
R..r
R..r
RR.rr
""")
        ],
        [body],
        [],
        [head],
    )
    from_front = half(0, 0, """
..cc
.Hcc
.yHb
..HW
...W
...W
...W
...H
..dm
.dmm
dmml
mmml
dmml
.ddd
""")
    from_back = half(0, 0, """
..cc
.Hcc
.WHH
..WW
...W
...W
...W
...H
..dm
.dmm
dmlm
mDDm
DDDD
.DDD
""")
    feet = part(2, 14, """
R.r
R.r
R.r
R.r
R.r
""")
    return side, ([feet], [from_front], [], []), ([feet], [from_back], [], [])


BEASTS["crane"] = crane
BARE["crane"] = "rR"


def swan(breed):
    body = part(0, 7, """
...wwwwww......
wwwwwwwwwww....
wlwwlwwwwwww...
lmllmlwwwwwww..
.mmlmllwwwwww..
..dmmmllwwwl...
....ddmmll.....
""")
    head = part(9, 0, """
...www..
..wwwww.
..wweoO.
..lwwwoO
..lww...
.lww....
.lww....
llwww...
wwwww...
""")
    side = (
        [
            part(6, 14, """
R..r
RR.rr
""")
        ],
        [body],
        [],
        [head],
    )
    from_front = half(0, 0, """
...ww
..www
..eww
..wwo
...oO
...lw
...lw
.mlwl
wwwlw
wwwlw
lwwww
mlwww
.dmml
""")
    from_back = half(0, 0, """
...ww
..www
..www
..www
...ww
...lw
...lw
.mlwl
wwwml
lwwwl
lwwww
mllwm
.ddmm
""")
    feet = part(2, 13, "rr.rr")
    return side, ([feet], [from_front], [], []), ([feet], [from_back], [], [])


BEASTS["swan"] = swan
BARE["swan"] = "rR"
