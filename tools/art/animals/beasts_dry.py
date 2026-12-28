"""The beasts of the desert and the savanna as parts of letters, in the form of beasts.py: the fennec, the camel, the gazelle, the
zebra, the lioness and the lion, the ostrich, the monitor and the scorpion. dry_moves.py moves them.

The legs of the side are drawn from the hip and the shoulder down, over the body, and swing from there (`hips` in
beast_moves.py).
"""
from beast_kit import far, halved, mirrored, moved, part

PALETTES = {
    "fennec": {"k": "#2a1b16", "e": "#0c0a0e", "E": "#ffffff", "n": "#1a1418", "s": "#d6b27c", "l": "#c29a62", "m": "#a27a48",
               "d": "#7c5a34", "w": "#f2e4cc", "v": "#cdb896", "o": "#b9806c", "c": "#3c2a24"},
    "camel": {"k": "#24170f", "e": "#0c0a0e", "E": "#ffffff", "n": "#3a2620", "s": "#c79a62", "l": "#b18350", "m": "#94693e",
              "d": "#734f2f", "D": "#523722", "w": "#dcbd90", "v": "#a98760", "c": "#5e4128", "C": "#432e1e", "o": "#8d5f48"},
    "gazelle": {"k": "#22150f", "e": "#0c0a0e", "E": "#ffffff", "n": "#1a1216", "s": "#c98a4e", "l": "#b4733c", "m": "#96592c",
                "d": "#6f3f20", "D": "#4a2a1a", "w": "#f2e6d2", "v": "#c9b59a", "c": "#33241f", "C": "#241a18", "h": "#5b4a40",
                "H": "#3a2e2a", "b": "#3b241a", "o": "#b98060"},
    "zebra": {"k": "#15131a", "l": "#b8b1a6", "e": "#0c0a0e", "E": "#ffffff", "n": "#17141a", "w": "#e2ddd2", "v": "#b8b1a6", "V": "#8c867f",
              "b": "#2b2730", "B": "#1d1a22", "c": "#24202a", "C": "#1a171f", "p": "#4a4248", "P": "#35303a", "o": "#a08c84"},
    "lion": {"k": "#24150f", "e": "#0c0a0e", "E": "#ffffff", "n": "#2a1618", "s": "#cf9d5c", "l": "#ba8547", "m": "#9a6a36",
             "d": "#744c28", "D": "#4f321d", "w": "#ecd9b6", "v": "#c2a67e", "N": "#83491f", "M": "#663518", "R": "#482411",
             "o": "#8c5f42", "r": "#8e3a38", "t": "#f4ead6"},
}
PARTS = {}

# The fennec: ears as large as its face, a black tip to its tail.
tail = part(-6, 5, "...ssl\n.ssslll\ncclllm.\nccc....")
body = part(0, 5, ".sssss.\nsllllll\nlllllww\nmlllwww\n.wwwww.")
head = part(4, -3, """
.s....s...
.ss...ss..
.sol..sol.
.sool.sool
..sol..sol
..sssssss.
.sllllllls
.llllEell.
.wwleellln
..wwwwwwnn
...wwww...
""")
hind = part(0, 7, "ll.\nllm\nllm\n.m.\n.m.\n.ww")
fore = part(5, 8, "ll\nll\nl.\nm.\nww")
side = ([far(hind, 2, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
face = halved(0, -3, "s....\nss...\nsol..\nsool.\n.sols\n.slll\nllEll\nwlell\nwwwwn\n.wwww")
chest = halved(1, 7, "lwww\nlwww\nllww\nmmww")
leg = part(2, 10, "l\nm\nw")
front = ([part(7, 7, ".ll\nlll\nlm.")], [chest], [leg, mirrored(leg, 9)], [face])
nape = halved(0, -3, "s....\nss...\nssl..\nslls.\n.slls\n.slll\nlllll\nlllml\n.llll")
rump = halved(1, 6, ".sll\nllll\nllll\nllll\nmmml")
back = ([], [nape, rump], [leg, mirrored(leg, 9)], [halved(3, 5, ".s\nsl\nll\nlm\ncc\n.c")])
PARTS["fennec"] = [side, front, back]

# The camel: one hump, a neck that hangs and rises again, long legs with broad feet.
tail = part(-1, 9, "m.\nm.\nm.\nD.\nD.")
body = part(0, 3, """
......wss.......
.....wssss......
....sssssls.....
...ssslllll.....
..sssllllllss...
.sslllllllllsss.
slllllllllllllll
llllllllllllllll
llllllllllmlllmm
mlllllllllmmmmmm
.mmmmmmmmmmmmmd.
...ddddddddddd..
""")
head = part(14, -1, """
.....ww......
....mssss....
....sslEels..
....sslleellw
....slllllwnn
....lllmlvvk.
....llm.mmm..
...sllm......
...sllm......
..sslmm......
s.sllmm......
ssllmm.......
lllmm........
lmmm.........
""")
hind = part(0, 8, "llll.\nlllll\nllllm\nlllmm\nlllm.\n.lm..\n.lm..\n.mm..\n.mm..\n.lm..\n.lm..\n.lm..\n.mm..\n.ccc.")
fore = part(11, 10, "llll\nlllm\nllmm\n.lm.\n.lm.\n.lm.\n.mm.\n.mm.\n.lm.\n.lm.\n.mm.\n.ccc")
side = ([far(hind, 3, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
face = halved(3, -1, "..www\n.msss\nmmsss\n.sEel\n.seel\n.lsll\n..lww\n..wwn\n..mvv")
neck = halved(5, 8, "sll\nsll\nsll\nmll")
chest = halved(1, 1, "......s\n....sss\n...ssss\n...ssss\n...ssss\n...ssss\n..sssll\n..sllll\n.slllll\n.llllll\n.llllll\nmllllll\nmmlllll\nmmmllll\n.mmmmmm\n..ddddd")
leg = part(2, 15, "lm\nlm\nmm\nlm\nlm\nmm\ncc")
under = part(5, 16, "D...D\nD...D\nD...D\nD...D\nC...C")
front = ([under], [chest], [leg, mirrored(leg, 15)], [neck, face])
nape = halved(3, -4, "..sss\n.dsss\nmmsss\n.msll\n..sll\n..sll\n..sll")
rump = halved(1, 2, "....sss\n...ssss\n...ssll\n..sslll\n..sllll\n.slllll\n.llllll\nlllllll\nlllllll\nmllllll\nmmlllmm\nmmmmmmm\n.mmmddd")
back = ([under], [nape, rump], [leg, mirrored(leg, 15)], [part(7, 9, "m\nm\nm\nD\nD")])
PARTS["camel"] = [side, front, back]

# The gazelle: ringed horns, a dark band along a white belly.
horns = part(12, -1, "..h....\n.hH....\n.h.....\nhH.....\nh......\nhh.....")
tail = part(-1, 9, "b.\nb.\nb.")
body = part(0, 8, """
.sssss....sss.
wsssssssssslls
wlllllllllllll
wwlbbbbbbblllm
.wwwwwwwwwwww.
""")
head = part(10, 3, """
.m...ss...
.mo.ssls..
..mssdEel.
...sldeelw
...sllwdnn
...sllwww.
..sllm....
..sllm....
.ssllm....
.sllm.....
""")
hind = part(0, 9, "wll.\nwlll\nwlll\n.llm\n.lm.\n.l..\n.m..\n.m..\n.m..\n.cc.")
fore = part(10, 11, "lll\nllm\n.lm\n.l.\n.m.\n.m.\n.m.\n.cc")
side = ([far(hind, 3, -1), far(fore, 2, -1), tail], [body], [hind, fore], [horns, head])
antlers = halved(1, -1, ".h..\n.h..\nhH..\nh...\nhh..\n.hh.\n..hh")
face = halved(0, 4, "...ss\nmm.sw\n.omsw\n..lEw\n..lew\n...dl\n...wd\n...wn\n....n")
chest = halved(1, 11, ".lll\nllww\nllww\nllww\nmbww\n.mww")
leg = part(2, 15, "l\nl\nl\nm\nm\nc")
front = ([part(3, 15, "d.d\nd.d\nd.d\nd.d\nC.C")], [chest], [leg, mirrored(leg, 9)], [antlers, face])
nape = halved(0, 4, "...ss\nmm.sl\n.mmsl\n..msl\n...sl\n...sl\n...sl")
rump = halved(1, 10, "..ss\n.sls\nlsls\nllww\nlwww\nlwww\nmwww")
back = ([part(3, 15, "d.d\nd.d\nd.d\nd.d\nC.C")], [antlers, nape, rump], [leg, mirrored(leg, 9)], [part(4, 12, "b\nb\nb\nb")])
PARTS["gazelle"] = [side, front, back]

# The zebra: the horse's build, a brush of a mane, stripes down the trunk that lie down on the haunch and go round the legs.
tail = part(-1, 7, ".w\nw.\nw.\nw.\nb.\nb.\nb.")
body = part(1, 6, """
.wwb.......wwb.
bbwwbwwbwwbwwbw
wwbbwbwwbwwbwwb
bwwwbbwwbwwbwwb
wbbwwbwwbwwbwwb
wwwbwwbwwbwwbwv
.vvvvvvvvvvvvv.
""")
head = part(11, -2, """
.....b.......
....bb..w....
...bbwb.wb...
...bwbwwww...
..bbwbwwbww..
..bwbwwbEeb..
.bbwbwbweeww.
.bwbwwbwwbwpp
.bwbwwwbwwpPn
bwbwwb.wvpPP.
bwbwwb.......
wbwwb........
wbwwb........
bwwb.........
""")
hind = part(1, 8, "bbww.\nwwbbw\nbbwww\nwwbbw\nbbww.\n.wwv.\n.bb..\n.wv..\n.wv..\n.bb..\n.wv..\n.cc..")
fore = part(11, 10, "bwwb\nbwbv\n.wwv\n.bb.\n.wv.\n.wv.\n.bb.\n.wv.\n.wv.\n.cc.")
side = ([far(hind, 3, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
face = halved(1, -1, "...b\nw..b\nww.b\n.bwb\nwwwb\nwEew\nweew\nbwwb\n.bwb\n.wbw\n.ppp\n.PnP\n..pp")
chest = halved(1, 9, ".wbw\nwbww\nbwwb\nwwbw\nwbww\nbwwb\n.wbv")
leg = part(1, 15, "ww\nbb\nwv\nbb\nwv\ncc")
under = part(4, 15, "V.V\np.p\nV.V\np.p\nC.C")
front = ([under], [chest], [leg, mirrored(leg, 9)], [face])
nape = halved(1, -1, "...b\nw..b\nww.b\n.wwb\n.wwb\n.bbb\n.wwb\n.wwb\n.bbb")
rump = halved(0, 7, "..wwb\n.wbbb\nwwwwb\nwbbbb\nwwwwb\nbbbwb\nwwwwb\nwbbwb\n.wwvv")
back = ([under], [nape, rump], [leg, mirrored(leg, 9)], [part(4, 9, "w\nw\nw\nb\nb\nb")])
PARTS["zebra"] = [side, front, back]

# The lioness, then the lion with his mane.
body = part(0, 4, """
.sss.....sss...
ssssssssssllls.
slllllllllllll.
llllllllllllllm
mlllllllllllllm
mmlllllllllllmm
..mvvvvvvvvmm..
""")
tail = part(-5, 5, "..llll\n.lm...\n.l....\n.l....\nDD....\nDD....")
hind = part(0, 5, "llll.\nlllll\nlllll\nllllm\nlllmm\n.llm.\n.lm..\n.lm..\n.lm..\n.lss.")
fore = part(9, 7, "llll\nllll\nlllm\n.lmm\n.lm.\n.lm.\n.lm.\n.lss")
she = part(11, -1, """
.ss...ss...
.sos.sos...
..sssslls..
..slllEel..
.sslllleell
.sllllwwwnn
.llllwwwwnn
.lllllwwvv.
.mllllmvv..
..mmmmm....
""")
he = part(9, -4, """
.....RRR.....
...RRMMMRR...
..RMMMNNoss..
.RMMNNNsolls.
.RMNNNNlllls.
RMMNNNllEell.
RMNNNNNleells
RMNNNNNlwwwnn
RMMNNNNwwwwnn
RMMNNNNNwwvv.
.RMMNNNNNvvM.
.RMMMNNNNNMR.
..RRMMMMMMR..
....RRRRR....
""")
legs = ([far(hind, 3, -1), far(fore, 2, -1), tail], [body], [hind, fore])
leg = part(1, 11, "ll\nlm\nlm\nll\nss")
under = part(4, 12, "D...D\nD...D\nD...D")
chest = halved(1, 7, "..sll\n.llll\nlllww\nllwww\nllwww\nmmlvv\n.mmmm")
face = halved(1, 0, ".ss..\nsoos.\nsosss\n.slll\n.lEel\nlleel\nllwww\n.lwwn\n.mwwn\n..mvv")
rump = halved(1, 4, "..sss\n.ssll\nsslll\nsllll\nlllll\nlllll\nmllll\nmmlll\nmmmmm\n.mmmm")
ears = halved(1, 0, ".ss..\nsddss\nsssss\n.slll\n.llll")
tail = part(5, 7, "l\nl\nl\nl\nD\nD")
PARTS["lioness"] = [
    (*legs, [she]),
    ([under], [chest], [leg, mirrored(leg, 11)], [face]),
    ([under], [ears, rump], [leg, mirrored(leg, 11)], [tail]),
]
mane = halved(-1, -3, """
...RRRR
..RMMMM
.RoNNNN
RMsoNss
RMNslll
RMNlEel
RMNleel
RMNNlww
RMNNwwn
RMNNwwn
RMMNNvv
.RMNNNN
.RMMNNN
..RMMMM
...RRRR
""")
mane_back = halved(-1, -3, """
...RRRR
..RMMMM
.RsMNNN
RMssNNN
RMMNNNN
RMMNNNN
RMMMNNN
RMMMMNN
.RMMMMM
..RRRRR
""")
PARTS["lion"] = [
    (*legs, [he]),
    ([under], [chest], [leg, mirrored(leg, 11)], [mane]),
    ([under], [mane_back, rump], [leg, mirrored(leg, 11)], [tail]),
]
PALETTES["lioness"] = PALETTES["lion"]

# The ostrich: thin bare legs and neck, a ball of feathers. The cock is black with white plumes, the hen brown.
PALETTES["ostrich"] = {"k": "#1a1416", "e": "#0c0a0e", "E": "#ffffff", "s": "#47424c", "l": "#37333c", "m": "#2a262f", "d": "#1f1c24",
                       "w": "#ece6da", "v": "#c0b8ac", "p": "#c99a86", "P": "#a87866", "q": "#875c4e", "r": "#b8856f", "R": "#8c6150",
                       "o": "#c9a061", "O": "#a37d45", "h": "#5b4a44"}
PALETTES["ostrich_hen"] = dict(PALETTES["ostrich"], s="#9a7f66", l="#836a53", m="#6b5543", d="#524033", w="#cdbda6", v="#a8967e",
                               p="#b99c88", P="#987c6a", q="#7a6152")
body = part(0, 8, """
.....sssss...
..sssslllsss.
wwsslsllslll.
wwwlllsllllll
.wwllllllllll
..wwwlwlllmm.
..dwwwwmmmm..
....ddddd....
""")
neck = part(10, 0, """
.hhh...
hhppp..
hpEepoo
.peepOo
.ppp...
..pp...
..pp...
..pP...
..pP...
.ppP...
.ppP...
.wwv...
""")
shank = part(5, 14, "ll.\nrr.\nrr.\nr..\nrR.\nr..\nr..\nr..\nrrr")
side = ([far(shank, 3, -1)], [body], [shank], [neck])
breast = halved(0, 8, "...ssss\n..sllll\n.slllll\nwllllll\nwwlllll\nwwwllmm\n.wwmmmm\n...dddd")
poll = halved(4, 0, ".hh\nhpp\npEp\npep\n.oo\n.Oo\n..p\n..p\n..p\n.ww")
shin = part(3, 15, "r\nr\nr\nR\nr\nr\nrr")
front = ([], [breast], [shin, mirrored(shin, 13)], [poll])
tuft = halved(3, 11, "..ww\n.www\n.wwv\n..vv")
poll = halved(4, 0, ".hh\nhhh\nhhh\nphh\n.pp\n..p\n..P\n..P\n..P")
back = ([], [poll, breast], [shin, mirrored(shin, 13)], [tuft])
PARTS["ostrich"] = PARTS["ostrich_hen"] = [side, front, back]

# The monitor: long and low, dark bars over the back, its legs aside.
PALETTES["monitor"] = {"k": "#20170f", "e": "#0c0a0e", "E": "#ffffff", "s": "#b29a5e", "l": "#978049", "m": "#7a6639", "d": "#5a4829",
                       "D": "#3f321d", "w": "#d8c896", "v": "#ac9a6a", "V": "#8a7a52", "c": "#3a2e1e", "C": "#2c2316", "r": "#9a4a5a"}
tail = part(-12, 4, "........ssdll\n....ddllldlll\n..dllldmmmm..\nddmmm........")
body = part(0, 2, "..ssdsssdss.\nssldllldlllw\nlldlllldllww\nmmdmmmmdmmww\n.vvvvvvvvvv.")
head = part(11, 0, ".ssss..\nsllEels\nwlleell\nwwwwwww\n.vvv...")
hind = part(1, 5, ".mmm\nmmm.\nmm..\nccc.")
fore = part(8, 5, "mmm\n.mm\n.mm\n.ccc")
side = ([far(hind, 3, -1), far(fore, 3, -1), tail], [body], [hind, fore], [head])
trunk = halved(1, 0, ".ss\nsdd\nlll\nldd\nlll\nmmm")
snout = halved(1, 4, ".ss\nsss\nEsl\nesl\nlll\n.wl\n.wv")
paw = part(-2, 4, ".mm\nmm.\ncc.")
front = ([], [trunk], [paw, mirrored(paw, 7)], [snout])
length = halved(1, 0, ".ss\nsll\nldd\nlll\nldd\nlll\nmdd\nmmm")
paw = part(-2, 5, ".mm\nmm.\ncc.")
back = ([], [length], [paw, mirrored(paw, 7)], [part(2, 7, ".l.\n.d.\n.l.\nld.\nl..")])
PARTS["monitor"] = [side, front, back]

# The scorpion: claws before it, the tail over its back with the sting.
PALETTES["scorpion"] = {"k": "#1c1210", "e": "#0c0a0e", "s": "#c48c3e", "l": "#a06a2a", "m": "#7c4d20", "d": "#583517", "r": "#7a2a22"}
sting = part(0, -1, "...lls...\n.sl..ll..\n.l....sr.\nsl.....r.\nl........\nsl.......\nll.......")
shell = part(1, 5, "..slslsl..\nlslslslsls\nmmmmmmmmme")
claw = part(10, 3, "..ssss\n.sll..\n.llsss\nll....")
side = ([], [shell], [part(2, 8, "d..d..d.\n.d..d..d")], [sting, claw])
trunk = halved(2, 3, ".sls\nslll\nmlel\nmmmm")
claws = halved(0, 6, ".ss...\nsld...\nsl.s..\n.ss...")
front = ([part(0, 4, "d.........d\n...........\nd.........d")], [trunk], [claws], [halved(4, 0, "ss\nll\n.r")])
trunk = halved(2, 3, ".sls\nslll\nmlll\nmmmm")
claws = halved(0, 0, ".s.s..\n.sll..\n..lm..")
back = ([part(0, 4, "d.........d\n...........\nd.........d"), claws], [trunk], [], [halved(4, 6, "ss\nll\nss\n.r")])
PARTS["scorpion"] = [side, front, back]
