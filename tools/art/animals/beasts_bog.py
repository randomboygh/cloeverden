"""The beasts of the swamps as parts of letters, in the form of beasts.py: the moose, bull, cow and calf, the beaver, the crocodile, the
pond turtle and the heron. The grass snake and the viper have no parts: bog_moves.py bends their bodies along a wave.

The legs of the side are drawn from the hip and the shoulder down, over the body, and swing from there (`hips` in
beast_moves.py).
"""
from beast_kit import far, halved, mirrored, part

PALETTES = {
    "moose": {"k": "#17100e", "e": "#0c0a0e", "E": "#ffffff", "n": "#1f1614", "s": "#6d4c38", "l": "#573a2b", "m": "#442c21", "d": "#331f18",
              "D": "#251612", "w": "#a08c78", "v": "#7f6c5b", "V": "#5d4e42", "c": "#2b211d", "C": "#1e1715", "o": "#8c6652", "h": "#d3bb8e",
              "H": "#a08258", "u": "#8a7260"},
    "beaver": {"k": "#1c110c", "e": "#0c0a0e", "E": "#ffffff", "n": "#1d1210", "s": "#98623a", "l": "#7d4d2c", "m": "#623b22", "d": "#4a2c1a",
               "D": "#4b4048", "C": "#352c34", "w": "#b58a60", "v": "#8f6a48", "c": "#3a2620", "t": "#e8a040", "g": "#e2cf9c", "G": "#a98c58", "f": "#7fae48", "F": "#5b8436"},
    "crocodile": {"k": "#14170f", "e": "#0c0a0e", "E": "#e6cf4a", "n": "#23281a", "s": "#7f8c50", "l": "#66733f", "m": "#4f5a31", "d": "#3a4425",
                  "D": "#2a321b", "w": "#cfc894", "v": "#a39e6c", "V": "#7d7950", "c": "#2f371f", "C": "#232a17", "t": "#f4efd6", "r": "#a8484a",
                  "R": "#74302f"},
    "turtle": {"k": "#13130e", "e": "#0c0a0e", "E": "#e8d060", "s": "#56523a", "l": "#433f2c", "m": "#322f22", "y": "#d8c04c", "h": "#838a4e",
               "H": "#636a3a", "w": "#b5a255", "v": "#8a7a40", "c": "#454a2a", "C": "#33371f"},
    "heron": {"k": "#1b1e26", "e": "#0c0a0e", "E": "#e8c23c", "s": "#a3afbd", "l": "#8694a5", "m": "#6a788b", "d": "#4d596b", "D": "#2f3745",
              "w": "#eceae2", "v": "#c0c3c4", "b": "#20242f", "o": "#e2a03a", "O": "#b87828", "r": "#8c7a52", "R": "#6a5b3c",
              "h": "#dcdad2", "H": "#b0b3b6", "W": "#eceae2"},
    # l, m, d: the back from light to dark; b the pattern of the back; w, v the belly; y the cheek; h the head; r the tongue.
    "grass_snake": {"k": "#14161a", "e": "#0c0a0e", "E": "#f0d060", "s": "#6b7560", "l": "#566050", "m": "#434c41", "b": "#2b322d", "w": "#cfd0b4",
                    "v": "#9da088", "y": "#f0c437", "h": "#4a5346", "r": "#c2454c"},
    "viper": {"k": "#1a1512", "e": "#0c0a0e", "E": "#d8482e", "s": "#b8a283", "l": "#a18a6b", "m": "#806b51", "b": "#2e221c", "w": "#8a7862",
              "v": "#6b5b4a", "y": "#998366", "h": "#8a7459", "r": "#c2454c"},
}
PALETTES["moose_cow"] = dict(PALETTES["moose"], s="#7f5d46", l="#694a37", m="#523829", d="#3e291e")
PARTS = {}

# The moose: a hump over the shoulders, a drooping muzzle, a bell under the throat, pale stockings on long legs.
antlers = part(9, -7, """
h...h..h..h..
hh..hh.hh.hh.
.hh.hhhhhhhh.
.hhhhhhhhhhH.
..hhhhhhhhH..
...hHHhhHH...
......HHH....
.......HH....
""")
tail = part(-1, 9, "m.\nm.\nd.")
body = part(0, 6, """
..........sss...
........ssssss..
.sssssssslllsss.
sslllllllllllls.
llllllllllllllll
llllllllllllllll
lllllllllllllllm
mllllllllllllmmm
mmmmmllllmmmmmd.
..ddmmmmmmmdd...
""")
head = part(12, 1, """
mm.............
mom...ss.......
.mmm.ssss......
...ssslEels....
..sssllleells..
.ssslllllllluu.
sslllllllluuuuu
ssllllmllluuuun
sllllm..muuuunn
llllm...d.uuuu.
lllmm...d..vv..
llmm....d......
""")
hind = part(0, 9, ".lll.\nlllll\nlllll\nllllm\nllllm\n.lllm\n..lm.\n..wv.\n..wv.\n..wv.\n..wv.\n..wv.\n..wv.\n..wv.\n..cc.")
fore = part(10, 11, "llll\nllll\nlllm\nlllm\n.lm.\n.wv.\n.wv.\n.wv.\n.wv.\n.wv.\n.wv.\n.wv.\n.cc.")
legs = ([far(hind, 3, -1), far(fore, 2, -1), tail], [body], [hind, fore])
crown = halved(-4, -5, """
h..h.......
hh.hh......
.hhhhhh....
.hhhhhhh...
..HhhhhhH..
....HHHHHH.
""")
face = halved(3, 0, "..ss\n.sss\n.lll\nlEel\nleel\n.lll\n.lll\n.lll\n.uuu\nuuuu\nuuuu\nnuuu\n.vvv\n...d")
ears = halved(0, 1, "mm.....\nmomm...\n.mm....")
chest = halved(1, 6, "...sss\n..slll\n.sllll\nsslllm\nslllmm\nslllmm\nllllmm\nlllmmm\nmllmmm\n.mmmdd")
leg = part(2, 16, "ll\nwv\nwv\nwv\nwv\nwv\nwv\ncc")
under = part(4, 16, "d...d\nV...V\nV...V\nV...V\nV...V\nV...V\nC...C")
nape = halved(3, 0, "..ss\n.sss\n.sll\n.sll\n.sll\n.lll\n.lll")
rump = halved(1, 5, "....ss\n..ssss\n.sslll\nssllll\nslllll\nllllll\nllllll\nllllll\nmllllm\nmmmmmm\n.mmmdd")
stub = part(6, 9, "m\nm\nd")
paws = [leg, mirrored(leg, 13)]
PARTS["moose"] = [
    (*legs, [antlers, head]),
    ([under], [chest], paws, [crown, ears, face]),
    ([under], [crown, ears, nape, rump], paws, [stub]),
]
PARTS["moose_cow"] = [
    (*legs, [head]),
    ([under], [chest], paws, [ears, face]),
    ([under], [ears, nape, rump], paws, [stub]),
]

# The moose's calf: rusty, all legs, a short square muzzle and big ears; no bell under its throat.
PALETTES["moose_calf"] = dict(PALETTES["moose"], s="#a57450", l="#8b5f42", m="#704b34", d="#573a29", D="#432a1e", w="#b39a80", v="#8f7862", u="#8a6a52", o="#c08d72")
tail = part(-1, 7, "m.\nd.")
body = part(0, 5, """
.......ss..
.sssssssss.
sllllllllll
llllllllllm
mlllllllmmm
.mmmmmmmmd.
""")
head = part(8, 0, """
mm.......
mom.ss...
.mmsss...
..ssslEl.
..slleel.
..sllluuu
.sslluuun
ssll.uuu.
slll.....
llm......
""")
hind = part(0, 8, "lll.\nllll\nlllm\n.lm.\n.lm.\n.wv.\n.wv.\n.wv.\n.wv.\n.wv.\n.cc.")
fore = part(7, 9, "lll\nllm\n.lm\n.lm\n.wv\n.wv\n.wv\n.wv\n.wv\n.cc")
legs = ([far(hind, 2, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
ears = halved(0, 1, "mm...\nmom..\n.mm..")
face = halved(2, 0, "..s\n.ss\n.ll\nlEl\nlel\n.ll\n.uu\nuuu\nnuu\n.uu")
chest = halved(1, 5, "...s\n..ss\n.sll\nslll\nllll\nllll\nmmlm\n.mdd")
leg = part(1, 12, "lm\nlm\nwv\nwv\nwv\nwv\ncc")
under = part(4, 12, "D\nD\nV\nV\nV\nC")
nape = halved(2, 0, "..s\n.ss\n.sl\n.ll\n.ll")
rump = halved(1, 4, "...s\n..ss\n.ssl\nslll\nllll\nllll\nllll\nmmlm\n.mdd")
PARTS["moose_calf"] = [
    legs,
    ([under], [chest], [leg, mirrored(leg, 9)], [ears, face]),
    ([under], [ears, nape, rump], [leg, mirrored(leg, 9)], [part(4, 7, "m\nd")]),
]

# The beaver: round and low, a flat scaly tail, orange teeth.
tail = part(-8, 6, ".DDCDCD...\nDCDCDCDCdm\n.CCCCCCddm")
body = part(0, 1, """
...ssssss..
.sssslllsss
sslllllllll
sllllllllll
lllllllllll
lllllllllmm
mlllllllmm.
.mmmmmmmm..
""")
head = part(8, 1, """
.dd.ss...
.dsssss..
.sssllEl.
.slllleeln
.sllllwwnn
.lllllwww.
..mmmvvt..
""")
hind = part(1, 6, "lll.\nllmm\n.mmm\n.ccc")
fore = part(7, 7, "mm.\nmm.\n.cc")
side = ([far(hind, 2, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
face = halved(1, 0, "dd.ss\ndssss\n.sssl\nslEel\nsleel\nllwww\nllwnn\n.lwwn\n..vtt")
chest = halved(0, 4, "..ssll\n.sllll\nslllll\nslllww\nllllww\nmlllww\n.mmmmm")
leg = part(1, 10, "mm\ncc")
front = ([part(9, 9, ".DC\nDCD\nCDC")], [chest], [leg, mirrored(leg, 11)], [face])
nape = halved(1, 0, "dd.ss\ndssss\n.ssss\n.ssll\n.slll")
rump = halved(0, 3, "...sss\n..ssss\n.sslll\nssllll\nslllll\nllllll\nllllll\nmmllmm\n.mmmmm")
back = ([], [nape, rump], [leg, mirrored(leg, 11)], [halved(3, 8, ".dd\nDCD\nCDC\nDCD\n.DC")])
PARTS["beaver"] = [side, front, back]
# It sits up over a twig, held in its paws and gnawed: the body, the head up, the twig.
GNAWS = part(1, -3, """
...dd.ss.......
...dsssss......
...ssslEel..ff.
...sslleelnnFf.
...sllllwwnngf.
...sllllwwttgF.
..ssllllvvggG..
.ssllllmmmmgG..
.sllllllmmggG..
sslllllllwGg...
sllllllllww....
llllllllwww....
llllllllww.....
mlllllllmmm....
.mmmmm.cccc....
""")

# The crocodile: a crest along the back and the tail, a long jaw with the teeth out, the eye on top of the head.
tail = part(-13, 4, """
.........d..d..
...d..d.dsdsdsd
.d.dsdsdslsllsl
ddslslllllllllm
.mmmmmmmmmmm...
""")
body = part(0, 3, """
.d..d..d..d..d..
.dsdsdsdsdsdsds.
sslsslsslsslssls
lldlldlldlldllll
llllllllllllllll
mlllllllllllllww
.vvvvvvvvvvvvvv.
""")
head = part(14, 3, """
..ddd..........
.ssEes.......s.
sssleelssssslnn
llllllllllllllll
llltmtmtmtmtmtm.
wwwwwwwwwwwwww..
.vvvvvvvvvvvv...
""")
hind = part(1, 7, "mmmm\nmmmm\nmmm.\nmm..\nccc.")
fore = part(10, 7, "mmm.\nmmm.\n.mm.\n.mm.\n.ccc")
side = ([far(hind, 3, -1), far(fore, 3, -1), tail], [body], [hind, fore], [head])
trunk = halved(1, -1, "....d\n..ssd\n.slll\n.sldl\nsllll\nsldll\nlllll\nmmmmm")
snout = halved(2, 4, ".dd.\ndEel\nseel\nllll\n.lsl\n.lll\n.lsl\n.sll\n.nnl\n.wtw")
paw = part(-1, 5, ".mm\nmmm\nmm.\nccc")
front = ([], [trunk], [paw, mirrored(paw, 11)], [snout])
length = halved(1, -2, "...ss\n..ssl\n.sdld\n.slll\nsldld\nsllll\nlldld\nlllll\nmmlld\n.mmmm")
back = ([], [length], [paw, mirrored(paw, 11)], [halved(4, 6, "sd\nll\nld\nll\nmd\n.l\n.d")])
PARTS["crocodile"] = [side, front, back]
# Its jaws open.
JAWS = part(14, 0, """
.............nn
...ddd...ssslln
..sEeesssllllm.
.sslllllltmtmt.
sslllllmtrr....
llllllrrRR.....
llllwrRR.t.t.t.
lllwwwwwwwwwww.
.wwwvvvvvvvvv..
""")

# The pond turtle: a dark shell with yellow specks, a yellow speckled neck.
shell = part(1, 0, """
...sssss...
..syslsys..
.sslsyslsl.
sylslslslyl
lslyslsylsl
mmmmmmmmmmm
.wwvwwvwwv.
""")
head = part(11, 1, "..hhh.\n.hyhEh\n.hhheh\nhhyyyy\nhyhh..\nhhH...")
hind = part(1, 6, "hyh\nhh.\ncc.")
fore = part(8, 6, "hyh\n.hh\n.cc")
side = ([far(hind, 2, -1), far(fore, 2, -1), part(-1, 6, "H.\nHH")], [shell], [hind, fore], [head])
dome = halved(0, 0, "...sss\n..syls\n.sslsl\n.slyls\nslslsl\nlslsly\nmmmmmm\n.wwwvw")
paw = part(-1, 6, ".hy\nhh.\ncc.")
front = ([], [dome], [paw, mirrored(paw, 11)], [halved(1, 2, "..khh\n.khhh\nkhheh\nkhheh\nkhhhh\n.kyyy")])
back = ([halved(3, -2, ".hh\nhyh\nhhh")], [dome], [paw, mirrored(paw, 11)], [part(5, 7, "H\nH")])
PARTS["turtle"] = [side, front, back]

# The heron: long legs, a neck in a bend, a black plume behind the eye.
body = part(0, 7, """
......sssw.
...sssssww.
..sslllsswv
.smllllllwv
dmmmllllbw.
Ddmmmmmbb..
.DDddmww...
..DD.......
""")
neck = part(8, 0, """
..www......
bbbweooooo.
.b.wwwoOOOO
...ww......
..ww.......
.wv........
.wwv.......
..wwv......
..wbv......
.wwv.......
wwv........
""")
shank = part(5, 14, "R.\nr.\nr.\nR.\nr.\nr.\nrr")
side = ([far(shank, 2, -1)], [body], [shank], [neck])
breast = halved(1, 7, "..sww\n.ssww\nsslwb\nslmwb\nsmmww\ndmmww\n.ddmw")
poll = halved(4, 0, ".bw\nbww\newo\n.wo\n.wO\n.wO\n..w\n.ww")
shin = part(3, 14, "r\nr\nR\nr\nr\nr")
front = ([], [breast], [shin, mirrored(shin, 11)], [poll])
poll = halved(4, 0, ".ww\nbbb\nbbb\n.bb\n..b\n..w\n.ww")
mantle = halved(1, 7, "..sss\n.ssss\nsslll\nsllll\nmllll\ndmmll\n.ddmm")
back = ([], [poll, mantle], [shin, mirrored(shin, 11)], [halved(4, 13, "dD\nDD\n.D")])
PARTS["heron"] = [side, front, back]
