"""The beasts of the mountains as parts of letters, in the form of beasts.py: the snow leopard, the marmot, the pika, the ibex, he and
she, the yak and its calf, the golden eagle and the ptarmigan in its summer and its winter feathers. high_moves.py moves them.

The legs of the side are drawn from the hip and the shoulder down, over the body, and swing from there (`hips` in
beast_moves.py).
"""
import inks
from beast_kit import far, halved, mirrored, part

PALETTES = {
    "snow_leopard": {"k": "#1d1b22", "e": "#0c0a0e", "E": "#ffffff", "n": "#5a3a40", "s": "#b4aea6", "l": "#9d9791", "m": "#7f7a78", "d": "#625e5f",
                     "D": "#474349", "w": "#dcd6cb", "v": "#b2aba2", "o": "#8a6f68", "t": "#f4ead6", "r": "#8e3a38"},
    # h, H: the grey of its head; c its paws; b the tip of its tail.
    "marmot": {"k": "#20160f", "e": "#0c0a0e", "E": "#ffffff", "n": "#1d1512", "s": "#b88d55", "l": "#9d7443", "m": "#7e5b34", "d": "#5e4429",
               "D": "#3e2f28", "h": "#8d8379", "H": "#665d56", "w": "#c9a574", "v": "#a5845a", "c": "#4a372a", "C": "#33261f", "t": "#e6d9b4", "b": "#33271f"},
    # g, G, y, f: the hay in its mouth and the flowers in it.
    "pika": {"k": "#22180f", "e": "#0c0a0e", "E": "#ffffff", "n": "#4a2f2c", "s": "#b08a62", "l": "#96724d", "m": "#785a3d", "d": "#5a432f",
             "w": "#d3bf9f", "v": "#ab977a", "o": "#a8746a", "c": "#c0a988", "C": "#8d7a61", "g": "#8fae48", "G": "#5f8036", "y": "#e2c23e", "f": "#b878b8"},
    "ibex": {"k": "#1e1611", "e": "#0c0a0e", "E": "#ffffff", "n": "#241a18", "s": "#a48263", "l": "#8b6b50", "m": "#6d523d", "d": "#4e3a2c",
             "D": "#33261f", "w": "#d0b998", "v": "#a5917a", "c": "#2b211d", "C": "#1e1715", "o": "#a87d68", "h": "#a3937a", "H": "#6b5e4e", "b": "#3a2b23"},
    "yak": {"k": "#120e0f", "e": "#0c0a0e", "E": "#ffffff", "n": "#1a1414", "s": "#65503f", "l": "#4f3d31", "m": "#3c2e26", "d": "#2c221d",
            "D": "#1f1815", "w": "#cbbda8", "v": "#94877a", "c": "#241c1a", "C": "#181313", "o": "#7a5a4c", "u": "#a89a8a", "h": "#cfc3a8", "H": "#8c8069"},
    # h, H: the gold of its nape; o, O the beak's root and the toes; n the beak's tip.
    "eagle": {"k": "#1a120d", "e": "#0c0a0e", "E": "#f0c848", "n": "#2a2426", "s": "#7f5c3a", "l": "#68482d", "m": "#523823", "d": "#3e2a1b",
              "D": "#2a1d15", "h": "#c08c46", "H": "#96692f", "w": "#cfc3ae", "v": "#a0927e", "o": "#e2b23a", "O": "#b4852a"},
    "ptarmigan": {"k": "#1c1714", "e": "#0c0a0e", "E": "#ffffff", "n": "#241d1c", "s": "#a08b68", "l": "#86714f", "m": "#69573c", "d": "#4c3e2c",
                  "D": "#2a2422", "w": "#dad6ca", "v": "#b3aea3", "r": "#c23a34", "b": "#443829", "f": "#d0ccc0"},
}
# She is paler and has no beard; in winter the bird is white but for its tail.
PALETTES["ibex_nanny"] = dict(PALETTES["ibex"], s="#b3916c", l="#9a7857", m="#7a5d43", d="#5a4433")
# The calf is browner, its muzzle pale; GEAR: what a grown one carries.
PALETTES["yak_calf"] = dict(PALETTES["yak"], s="#7d634e", l="#66503f", m="#4f3d31", d="#3b2d25", D="#2a201b", u="#b5a798", U="#8d8073")
PALETTES["yak"].update(inks.GEAR)
PALETTES["ptarmigan_white"] = dict(PALETTES["ptarmigan"], s="#c6cbd0", l="#b9bec5", m="#a0a7b1", d="#848c98", b="#aeb5bd", w="#c9cdd1", v="#a6adb6", f="#bcc1c7", k="#23262e")
PARTS = {}

# The snow leopard: spots in rings, a tail as long as its body and as thick as its leg, small ears.
tail = part(-12, 1, """
.sDs........
slllD.......
Dl.lD.......
ll..........
DlD.........
.llD.....sll
.mlllDllllDl
..mDllllDllm
....mmmmmmm.
""")
body = part(0, 4, """
.sss.....sss...
ssDDssDDssssDs.
sDllDDllDsDDlls
lDlDDllDlDllDll
llDDllDDllDDllm
mllDDlDllDllDlm
mmlllllDDlllmmm
..wwwwwwwwwwm..
""")
head = part(11, 0, """
.sD...Ds...
.sos.sos...
..sDsDssl..
.sDsslEel..
.sslDleels.
.lDllwwwnn.
.llDllwwwn.
.mlDlwwvv..
..mlllvvv..
...mmmm....
""")
hind = part(0, 5, "llDl.\nlDllD\nllDll\nDllDm\nllDmm\n.llm.\n.Dlm.\n.llD.\n.llm.\n.lwww")
fore = part(9, 7, "lDll\nDllD\nllDm\nlDlm\n.llm\n.Dlm\n.llm\n.www")
side = ([far(hind, 3, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
leg = part(1, 11, "lD\nlm\nDm\nll\nww")
under = part(4, 12, "D...D\nD...D\nD...D")
chest = halved(1, 7, "..sDl\n.lDll\nlDlww\nllDww\nDllww\nmmlvv\n.mmmm")
face = halved(1, 0, ".DD..\nsoos.\nsssDs\n.sDsl\n.lEel\nDleel\nllwww\n.lwwn\n.mwwn\n..mvv")
rump = halved(1, 4, "..sss\n.sDsD\nsDlDl\nslDll\nlDllD\nDllDl\nmDlll\nmmlDl\nmmmmm\n.mmmm")
ears = halved(1, 0, ".DD..\nsDDss\nsssDs\n.sDll\n.llDl")
hangs = halved(4, 5, "ss\nlD\nll\nDl\nll\nlD\nDl\nll\nDD")
front = ([under], [chest], [leg, mirrored(leg, 11)], [face])
back = ([under], [ears, rump], [leg, mirrored(leg, 11)], [hangs])
PARTS["snow_leopard"] = [side, front, back]

# The marmot: fat and low, a grey head with a dark crown, a short dark tail.
tail = part(-5, 5, "..dmm\nbbdmm\nbbbd.")
body = part(0, 1, """
...sssss...
.ssssssssss
sslllllllll
sllllllllll
lllllllllll
llllllllllw
mlllllllwww
.mmmmmmvvv.
""")
head = part(8, 0, """
.HH.HH...
.HhHHHh..
.shhEHl..
.shheehhn
.shhhwwnn
.llhhwww.
..mmvvt..
""")
hind = part(1, 6, "llm.\nllmm\n.mmm\n.ccc")
fore = part(7, 7, "lm.\nmm.\n.cc")
side = ([far(hind, 2, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
face = halved(1, 0, "HH.HH\nHhHHH\n.hhHH\nhhEeh\nhheeh\nhhwww\nhwwnn\n.wwwn\n..vtt")
chest = halved(0, 5, "..slll\n.sllll\nslllww\nlllwww\nmllwww\n.mmmvv")
leg = part(1, 10, "mm\ncc")
front = ([], [chest], [leg, mirrored(leg, 11)], [face])
nape = halved(1, 0, "HH.HH\nHhHHH\n.hhHH\n.hhhH\n.shhh")
rump = halved(0, 3, "...sss\n..ssss\n.sslll\nssllll\nslllll\nllllll\nllllll\nmmllmm\n.mmmmm")
back = ([], [nape, rump], [leg, mirrored(leg, 11)], [halved(4, 8, "dm\nbd\nbb\nbb")])
PARTS["marmot"] = [side, front, back]
# It stands up on its hind legs, looks round and whistles: the mouth shut, then open.
UPRIGHT = """
...HH.HH...
...HhHHHh..
...shhEHl..
...shheehhn
...shhhwwnn
MOUTH
..sllllwww.
.ssllllmww.
.slllllmmww
sslllllllmw
sllllllwwww
lllllllwwww
llllllllwww
mlllllllww.
.mmmmm.ccc.
"""
MOUTHS = ["...shhhww..\n..ssllhvt..", "...shhhwkk.\n..ssllhwkk.\n..sslllwwt."]

# The pika: a ball with round ears and no tail.
body = part(0, 1, """
..ssss...
.sssssss.
sslllllll
sllllllll
lllllllll
mllllllww
.mmmwwww.
""")
head = part(6, 0, """
.ss.....
soos.s..
soosss..
.sssEls.
.ssleeln
.lllwwwn
..lwwww.
...vvv..
""")
hind = part(1, 6, "ll.\nmmm\n.cc")
fore = part(6, 6, "l.\nm.\ncc")
side = ([far(hind, 2, 0), far(fore, 2, 0)], [body], [hind, fore], [head])
face = halved(0, 0, "ss...\nsos..\nsosss\n.ssss\nssEel\nsleel\nlwwwn\n.wwwn\n..vvv")
chest = halved(0, 5, ".slll\nslllw\nlllww\nmllww")
leg = part(2, 9, "c")
front = ([], [chest], [leg, mirrored(leg, 9)], [face])
nape = halved(0, 0, "ss...\nsss..\nsssss\n.ssss\n.slll")
rump = halved(0, 3, "..sss\n.ssll\nsslll\nsllll\nlllll\nmmlll\n.mmmm")
back = ([], [nape, rump], [leg, mirrored(leg, 9)], [])
PARTS["pika"] = [side, front, back]
# A mouthful of hay from the side and from the front.
HAY = [part(12, 3, "...gy\n.ggGg\nGgGgf\n.gGGg\n..g.G"), part(0, 6, "g.gGg.g.f\ngGgGgGgGg\n.y.G.g.G."), None]

# The ibex: sturdy legs, his horns in an arc as long as his back, ridged; she has short ones.
tail = part(-1, 5, "b.\nbb")
body = part(0, 4, """
..........ss..
.sssssssssss..
sssslllllllsss
slllllllllllll
llllllllllllll
llllllllllllll
mlllllllllllmm
mmmlllllllmmm.
..wwwwwmmmmm..
""")
head = part(11, -2, """
.....sss..
.mm.sssss.
..mossslEl
...sslleel
...ssllllll
..sslllllwn
..ssll.wwnn
.sslll.vv.
.sllll....
ssllll....
sllll.....
llll......
lmm.......
""")
beard = part(17, 5, "bb\nbb\n.b")
arc = part(4, -10, """
....hhhhh...
..hhHhhHhhh.
.hhH.....Hhh
.hH.......hh
hhh.......Hh
hH........hh
h.........hH
..........hh
..........Hh
""")
stubs = part(12, -6, "hh..\n.hh.\n.hH.\n..hh")
hind = part(0, 6, "llll.\nlllll\nllllm\nllllm\nlllm.\n.lm..\n.lm..\n.bm..\n.bm..\n.bm..\n.cc..")
fore = part(9, 8, "llll\nlllm\nlllm\n.lm.\n.lm.\n.bm.\n.bm.\n.bm.\n.cc.")
legs = ([far(hind, 3, -1), far(fore, 2, -1), tail], [body], [hind, fore])
leg = part(2, 13, "bm\nbm\nbm\nbm\ncc")
under = part(4, 13, "d...d\nD...D\nD...D\nC...C")
chest = halved(1, 5, "...ss\n..sll\n.slll\nsslll\nsllll\nlllll\nmllll\n.mmmm")
face = halved(3, -2, "..s\n.ss\n.sl\nlEl\nlel\n.ll\n.ll\n.ww\n.wn\n.vv")
ears = halved(0, -1, "mm....\n.mom..\n..mm..")
chin = part(6, 8, "b\nb\nb")
crown = halved(-1, -11, "hh.....\nhH.....\nhhh....\n.Hh....\n.hhh...\n..hH...\n..hhh..\n...Hh..\n...hhh.\n....hH.")
nubs = halved(2, -5, "h...\nhh..\n.hh.\n.Hh.")
nape = halved(3, -2, "..s\n.ss\n.sl\n.sl\n.ll\n.ll\n.ll")
rump = halved(1, 4, "...ss\n..sss\n.ssll\nsslll\nsllll\nlllll\nlllll\nmllll\n.mwww")
stub = part(6, 6, "b\nb\nb")
paws = [leg, mirrored(leg, 13)]
PARTS["ibex"] = [
    (*legs, [head, beard, arc]),
    ([under], [chest], paws, [crown, ears, face, chin]),
    ([under], [crown, ears, nape, rump], paws, [stub]),
]
PARTS["ibex_nanny"] = [
    (*legs, [head, stubs]),
    ([under], [chest], paws, [nubs, ears, face]),
    ([under], [nubs, ears, nape, rump], paws, [stub]),
]

# The yak: a hump, a head carried low, wool that hangs to its knees, a tail as bushy as a horse's.
tail = part(-3, 4, "..mm\n.mmm\n.lmm\nmlm.\nmmm.\nmlm.\nmmd.\ndmm.\nmdd.\n.d..")
body = part(0, 1, """
...........ssss....
...sss...sssssss...
.sssssssssssllsss..
sssslllllllllllsss.
sslllllllllllllllss
slllllllllllllllllll
lllllllllllllllllll.
lllllllllllllllllll.
mlllllllllllllllll..
""")
SKIRT = part(0, 9, """
llmllmlllmllmlllml
lmlmllmlmllmlmllml
mlmmlmlmmlmlmmlmlm
mmlmmmlmmmlmmmlmmm
mdmmdmmmdmmdmmmdmm
dm.dmmd.mdm.dmmdmd
.d..d...d.d..d.d..
""")
head = part(16, 3, """
.....ss.....
.mm.ssss....
.mmsssssl...
..ssslllEl..
.sssllleel..
ssssllllluu.
sslllllluuun
sllllll.uunn
lllllll.vvv.
mllllm......
.mmdmd......
..d.d.......
""")
horns = part(20, -2, "....h\n....h\n...hh\nHhhh.\nHhh..")
hind = part(1, 9, "lll.\nlll.\nllm.\nllm.\nllm.\n.lm.\n.mm.\n.mm.\n.cc.")
fore = part(13, 9, "lll.\nlll.\nllm.\nllm.\nllm.\n.lm.\n.mm.\n.mm.\n.cc.")
side = ([far(hind, 3, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head, horns])
leg = part(2, 16, "mm\nmm\ncc")
hump = halved(0, 1, """
.....sss
...sssss
..ssssss
.sssslll
.sslllll
ssllllll
slllllll
slllllll
lllmllll
lmllmlll
lmlmllml
mlmmlmlm
mmlmmmlm
mdmmdmmm
d.md.mdm
..d...d.
""")
face = halved(3, 2, "..sss\n.ssss\n.ssll\n.lEel\n.leel\n.llll\n.luuu\n.uuuu\n.unuu\n..vvv\n.mddd\n..d.d")
ears = halved(1, 4, "mm.....\nmom....\n.mm....")
bows = halved(-1, -3, "..h.....\n.hh.....\n.h......\n.hh.....\n.hhhh...\n..hhHHH.\n....HHH.")
low = halved(0, 1, """
.....sss
...sssss
..ssssss
.sssslll
.sslllll
ssllllll
slllllll
slllllll
lllmllll
lmllmlll
lmlmllml
mlmmlmlm
mmlmmmlm
mdmmdmmm
d.md.mdm
..d...d.
""")
brush = halved(5, 5, "..m\n.mm\n.ml\n.lm\nmlm\nmml\nmlm\ndmm\nmdm\n.dd\n..d")
paws = [leg, mirrored(leg, 15)]
front = ([], [hump], paws, [bows, ears, face])
back = ([], [halved(-1, -2, "..h.....\n.hh.....\n.h......\n.hh.....\n.hhhh...\n..hhHHH."), low], paws, [brush])
PARTS["yak"] = [side, front, back]

# The packs of a tame one: two sacks over its back on a cloth, by the views; the skirt of wool hangs from under them.
PACKS = [
    part(3, -1, """
.....88888.....
...777777777...
..+++++++++++..
.+++++9+++++++.
**************.
/0///0////0///.
/0///0////0//%.
/0///0////0//%.
/0//%0%//%0%/%.
/%%%%0%%%%0%%%.
.$$$$0$$$$0$$..
"""),
    halved(-3, 1, """
......8888
....777777
.++.888888
++++......
****......
/0//......
/0//......
/0/%......
/0/%......
%0%%......
.$$.......
"""),
    halved(-3, 1, """
......8888
....777777
.+++888888
+++++.....
*****.....
//0//.....
//0//.....
//0/%.....
//0/%.....
%%0%%.....
.$$$......
"""),
]

# The yak's calf: curly wool on legs yet long for it, a big head with drooping ears, no horns yet.
tail = part(-2, 3, ".mm\n.lm\nmlm\nmm.\n.d.")
body = part(0, 2, """
..sss..sss.
.sllssssslls
slllllllllll
llllmllllmll
llmlllmlllml
mllmlmllmllm
mmlmmmlmmmlm
dmmdmmdmmdm.
.d..d..d.d..
""")
head = part(9, -2, """
..sss....
.ssssss..
mmsssssl.
ommllEels.
omdlleelu.
.dllluuuun
.lllluuUuU
..mllUUU..
..mmmm....
...md.....
""")
hind = part(1, 8, "ll.\nllm\n.lm\n.lm\n.mm\n.mm\n.cc")
fore = part(8, 8, "ll.\nllm\n.lm\n.lm\n.mm\n.mm\n.cc")
side = ([far(hind, 2, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
leg = part(2, 11, "lm\nlm\nmm\ncc")
wool = halved(1, 3, """
...ss
..sll
.slll
.llll
sllml
llmll
mllml
mmlmm
dmmdm
.d..d
""")
face = halved(1, -1, "...ss\n..sss\n.msss\nmmsll\nomlEl\nomlel\n.dllu\n..uuu\n..uUu\n..UUU")
paws = [leg, mirrored(leg, 11)]
front = ([], [wool], paws, [face])
crown = halved(1, -1, "...ss\n..sss\n.msss\nmmsll\nomlll\n.mlll")
back = ([], [crown, wool], paws, [halved(4, 5, ".m\nml\nlm\nml\nmm\n.d")])
PARTS["yak_calf"] = [side, front, back]

# The golden eagle: upright, a golden nape, feathers down to its toes.
body = part(0, 4, """
......slll..
.....sslllm.
....sslmllml
...sslllmllm
..sslmllllmm
..sllllmllm.
.ssmllmlmmm.
.slllmmmmm..
.lmmlmmmd...
.mmmmmdd....
dmmmd.......
DDmd........
DDD.........
""")
head = part(6, -1, """
..hhhh..
.hhhhhh.
.hhssss.
hhHlEeoo
hhhleeoon
.hHhlO.n
..hhll..
""")
shank = part(5, 13, "mmm\nmmd\n.md\n.oo\n.ooO")
side = ([far(shank, 2, 0)], [body], [shank], [head])
breast = halved(0, 4, ".sslll\nssllml\nsslmll\nsmlllm\nsllmll\nslmllm\nlmmmml\nmmlmmm\n.mmmmd\n..mmdd")
poll = halved(2, -1, ".hhh\nhhhh\nhssh\nlEel\nleeo\nHloo\n.hln")
shin = part(3, 13, "md\nmd\noo\noo")
front = ([part(5, 14, "D\nD")], [breast], [shin, mirrored(shin, 11)], [poll])
crest = halved(2, -1, ".hhh\nhhhh\nhhHh\nhHhh\nhhhH\n.hHh")
mantle = halved(0, 4, ".sshhh\nssllsh\nsslmll\nslllml\nslmlll\nlllmlm\nlmllml\nmmlmmm\n.mmmmd\n..dmmd")
back = ([], [crest, mantle], [shin, mirrored(shin, 11)], [halved(3, 13, "mmd\nDDD\n.DD")])
PARTS["eagle"] = [side, front, back]
# Its wings as it strikes from the ground: half open, raised, beaten down; from the side, then the left one from the front.
WINGS = {
    "half": [
        part(-4, 1, """
.......sll.
....dmmllss
..Ddmmmmlsl
DDDdmmmdmm.
.DDDddmmm..
..DD.dd....
"""),
        part(-7, 2, """
.....dmsl
..DdmmmlS
DDdmmmmml
DDDdmmdm.
.DD.DD...
""".replace("S", "s")),
    ],
    "up": [
        part(-3, -7, """
..DD.DD.....
.DDdDDdD....
DDdmdDmdD...
.DdmmdmmdD..
DDdmmmmmmd..
.DDdmmlmmmd.
..DDdmmllmm.
....dmmllslm
.....dmmslsm
......dmlssl
.......mlls.
"""),
        part(-10, -4, """
DD.DD.......
DDdDDdD.....
.DdmdDmdD...
.DDdmmmmmd..
..DdmmlmmmdD
...DdmmllmmD
....dmmlllmm
......mmllls
........mlls
"""),
    ],
    "down": [
        part(3, 6, """
..slll......
.sllmmmd....
slmmlmmmdd..
.mmdmmdmmdDD
..mmdmmddmDD
...dddDDdDD.
....DD.DDD..
"""),
        part(-9, 6, """
........lsll
.....dmmllll
...dmmmmmmlm
.Ddmmdmmdmm.
DDdmDdmDdm..
DD.DD.DD.D..
"""),
    ],
}

# The ptarmigan: round, a small head with a red brow, feathers on its feet; under its wing it is white all the year.
body = part(0, 3, """
......ssl.
..ssbssll.
.ssbslbsll
sblsbslllw
Dlbslbllww
DDwwwwwww.
.D.wwwww..
""")
head = part(7, 0, "..ss..\n.ssrr.\nssbEe.\nslleenn\n.lblm.\n.sll..")
foot = part(3, 9, "f.\nff")
side = ([far(foot, 3, 0)], [body], [foot], [head])
breast = halved(0, 4, "..sls\n.sbls\nslsbl\nwlbsw\nwwwww\n.wwww")
poll = halved(2, 0, ".ss\nrsb\nEel\neel\n.ln\n.sl")
toes = part(2, 9, "f\nf")
front = ([], [breast], [toes, mirrored(toes, 9)], [poll])
crest = halved(2, 0, ".ss\nssb\nsbs\nssl\n.bs")
mantle = halved(0, 3, "..ssb\n.sbss\nsslbs\nblsbl\nlbsls\nwlbDD\n.wDDD")
back = ([], [crest, mantle], [toes, mirrored(toes, 9)], [])
PARTS["ptarmigan"] = [side, front, back]
PARTS["ptarmigan_white"] = PARTS["ptarmigan"]
