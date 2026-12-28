"""The beasts of the caves as parts of letters, in the form of beasts.py: the fire salamander, the mole, the crayfish, and the bodies of the
spider and of the bat. The centipede has no parts, and the legs of the spider are lines: cave_moves.py bends and draws them.

What lives where there is no light is pale, or marked in a colour that says it is best left alone.
"""
from beast_kit import far, halved, mirrored, part, rows_of

PALETTES = {
    # y, Y: its yellow blotches.
    "salamander": {"k": "#0b090c", "e": "#0c0a0e", "E": "#ffffff", "s": "#48444f", "l": "#37333e", "m": "#29262f", "d": "#201d25", "D": "#17151b",
                   "y": "#dba62a", "Y": "#a87a1e", "w": "#5a5560", "v": "#403c46", "c": "#37333e", "C": "#201d25"},
    # p, P: its bare paws and its nose; g, G, h: the earth it throws up.
    "mole": {"k": "#141114", "e": "#0c0a0e", "E": "#8f8890", "s": "#5d5560", "l": "#494350", "m": "#38333e", "d": "#2a262f", "D": "#201d25",
             "w": "#6e6570", "v": "#544d58", "p": "#d59a92", "P": "#a86f6a", "n": "#c4706c", "c": "#d59a92", "C": "#8f5f5c",
             "g": "#6d5138", "G": "#523c2a", "h": "#8a6a4a"},
    "crayfish": {"k": "#2a2027", "e": "#1a1216", "s": "#c9b8b0", "l": "#b39f99", "m": "#957f7c", "d": "#745f60", "D": "#54444a", "p": "#c58a80", "P": "#9d655f"},
    # r, R: the mark on its back; E its eyes.
    "cave_spider": {"k": "#0f0b0e", "e": "#0c0a0e", "E": "#d84a34", "s": "#6e5a56", "l": "#574645", "m": "#423536", "d": "#312729", "D": "#231b1e",
                    "r": "#b8473a", "R": "#7f2f2a", "w": "#a08c80", "t": "#d8cbb4"},
    # o, O: its legs.
    "centipede": {"k": "#170b0a", "e": "#0c0a0e", "E": "#f0c848", "s": "#9a3b2a", "l": "#7d2d22", "m": "#5e211b", "d": "#431815", "b": "#2c1010",
                  "o": "#d0913a", "O": "#8f5f28", "w": "#9c6f52", "v": "#75503c", "r": "#e2b23a"},
    # f, F: the skin of its wings, its bones b.
    "bat": {"k": "#120d10", "e": "#0c0a0e", "E": "#ffffff", "n": "#2a1c1c", "s": "#86654c", "l": "#6d4f3b", "m": "#543c2e", "d": "#3f2d24", "D": "#2c201b",
            "f": "#5f4844", "F": "#473533", "b": "#80655c", "o": "#a8746a", "w": "#a88a6c", "v": "#7e6650", "h": "#a88a6c", "H": "#7e6650"},
}
PARTS = {}

# The fire salamander: a soft long body, a blunt head, blotches down both sides of its back.
tail = part(-10, 4, ".......yys\n...syyylll\nllllmmmmYY\n.mmm......")
body = part(0, 2, "..syyysslys.\nslyyylllyyyl\nllllllllllyl\nyYmmmyYmmmmm\n.dddddddddd.")
head = part(11, 1, ".sssy.\nsyylls\nyyllEel\nllllell\nmmmmmmm\n.ddddd.")
hind = part(1, 6, ".lll\nlly.\nmm..\nmmm.")
fore = part(8, 6, "lll\n.yl\n.mm\n.mmm")
side = ([far(hind, 3, -1), far(fore, 3, -1), tail], [body], [hind, fore], [head])
trunk = halved(1, 0, ".sy\nsyy\nyyl\nlyl\nlll\nmyl")
snout = halved(1, 4, "..s\nyys\nyys\nEsl\nesl\nlll\n.mm")
paw = part(-2, 5, ".ll\nly.\nmm.")
front = ([], [trunk], [paw, mirrored(paw, 7)], [snout])
length = halved(1, 0, ".ss\nyys\nyyl\nlll\nyll\nyyl\nlyl\nlll\n.mm")
paw = part(-2, 6, ".ll\nly.\nmm.")
back = ([], [length], [paw, mirrored(paw, 7)], [part(2, 8, ".y.\n.l.\n.l.\n.y.\nlm.\nl..")])
PARTS["salamander"] = [side, front, back]

# The mole: a velvet barrel with a pink nose and two spades for hands; no ears, hardly an eye.
tail = part(-2, 5, "pp.\n.pp")
body = part(0, 0, """
....sssss....
..sssslllss..
.sslllllllls.
.sllllllllll.
sllllllllllll
lllllllllllll
mmlllllllllmm
.mmmmmmmmmmm.
..dddddddd...
""")
head = part(9, 1, ".sss.....\nssslls...\nllllels..\nllllllpp.\nlllllpppn\nmmmlmPPP.\n.mmmm....")
hind = part(1, 7, "mmm\n.pp\nppp")
fore = part(8, 5, ".mm..\nppp..\npppp.\nPpppp\n.p.p.")
side = ([far(hind, 2, -1), tail], [body], [hind, fore], [head])
trunk = halved(1, 0, "...sss\n..slll\n.sllll\n.lllll\nslllll\nllllll\nmlllll\n.mmmmm")
snout = halved(4, 2, ".ss\nsll\nell\nllp\n.pp\n.Pn")
paw = part(-1, 5, ".pp.\npppp\npppp\nPpPp")
front = ([], [trunk], [paw, mirrored(paw, 13)], [snout])
paw = part(-1, 4, ".pp.\npppp\nPpPp")
rump = halved(1, 0, "...sss\n..slll\n.sllll\n.lllll\nslllll\nllllll\nllllll\nmmllll\n.mmmmm")
back = ([paw, mirrored(paw, 13)], [rump], [part(3, 8, "pp"), part(8, 8, "pp")], [part(6, 6, "p\np\nP")])
PARTS["mole"] = [side, front, back]
# The heap over its way, higher and higher, and the mole looking out of it.
HEAPS = ["..hgg..\n.ggGgg.\ngGggGgG", "....hg....\n..hggGgg..\n.ggGggggG.\ngGgggGgGgG", ".....hgg.....\n...hggGggg...\n..ggGggggGg..\n.gGgggGgggGg.\ngGggGggGggGgG"]
LOOKS_OUT = [".sssss.\nsslllss\nsellles\nlllplll\n.lpnpl.\npplPlpp\nPp...pP", ".sssss.\nsslllss\nslllles\nlllllpp\nllllppn\npplmPpp\nPp...pP"]

# The cave crayfish: glassy and pale, whiskers as long as its body to feel its way by.
tail = part(-7, 4, "..lslls\n.dmdmdm\nll.....\nmll....")
shell = part(0, 2, "..ssssss..\n.slllllses\nsllllllles\nmmlmlmlmmm\n.dddddddd.")
legs = part(1, 7, "d..d..d.\n.d..d..d")
arm = part(9, 3, "......sss.\n.....sllls\nll..sll...\n.llllll...\n..mmmllm..\n.....mmmmm")
far_arm = part(10, 0, ".....mmm.\n....mmmmm\nmm.mmm...\n.mmmmd...\n....ddddd")
whiskers = part(3, -3, "pp........\n..ppp.....\n.....ppp..\n........p.")
side = ([whiskers, far_arm, tail], [shell], [legs], [arm])
trunk = halved(4, 2, "..s\n.sl\nsll\nlll\nele\n.mm")
claws = halved(0, 7, ".lll...\n.l.....\nsll....\nss.s...\nl..l...")
front = ([part(1, 3, "d.........d\n.d.......d.\nd.........d\n.d.......d."), halved(5, 0, "ll\ndm\nll")], [trunk], [claws, part(4, 9, "p...p\np...p\n.p.p.")], [])
claws = halved(0, -2, "l..l...\nss.s...\nsll....\n.l.....\n.lll...")
trunk = halved(4, 1, "..s\n.sl\nsll\nlll\nlml\nmll")
back = ([part(1, 3, "d.........d\n.d.......d.\nd.........d\n.d.......d."), claws, part(4, -4, "p...p\n.p.p.\n.p.p.\n.p.p.\n.p.p.")], [trunk], [], [halved(5, 7, "ll\ndm\nll\ndm\nll\nml")])
PARTS["crayfish"] = [side, front, back]

# The spider without its legs: the belly with its mark, then the breast with the eyes and the fangs.
belly = part(-6, 1, "...ssss...\n.sssllllm.\nsslrrllllm\nslllRrlllm\nslllrRlllm\nmlllllllmm\n.mlllllmm.\n..mmmmm...")
breast = part(4, 4, "..ssss..\nsssllssE\nllllllEe\nmlllllll\n.mmmmmtt\n......t.")
belly_front = halved(2, 0, "..sss\n.ssll\nssllr\nslllr\nllllR\nmllll")
breast_front = halved(4, 5, ".ss\nssl\nEll\nEeE\nlll\nmtl\n.tm")
belly_back = halved(2, 1, "..sss\n.ssll\nssllr\nsllrr\nlllRr\nllllR\nmlllr\nmmlll\n.mmmm\n..ddd")
BODIES = {"side": [belly, breast], "front": [belly_front, breast_front], "back": [halved(4, -1, ".ss\nsll\nlll"), belly_back]}

# The bat hanging by its feet, wrapped in its wings, and the same with its eyes open; from every side alike but for the head.
HANGS = {
    "side": part(0, 0, "..d.d..\n..d.d..\n.ffFff.\nffFfbFf\nfFffbFf\nfFffbFF\nfFfbfF.\n.FfbfF.\n.FFbFss\n..mllll\n..lllel\n..slllln\n...lls.\n...o.o.\n...l.l."),
    "front": halved(0, 0, "..d.\n..d.\n.ffb\nffFb\nfFfb\nfFfb\nfFfb\n.FfF\n.sFl\n.sll\n.lel\n.lln\n..sl\n.oo.\n.l.."),
    "back": halved(0, 0, "..d.\n..d.\n.ffF\nffFf\nfFfF\nfFfF\nfFfF\n.FfF\n.FFs\n.sll\n.sll\n.lll\n..sl\n.ll.\n.l.."),
}
# On the ground, dead: on its back, a wing out.
FALLEN = part(0, 0, "......ffF.....\nll...fFfbFf...\nollllllfFfbFf.\n.sleellmlFFfbF\nnlllllmmddd.FF")
# The bat in the air: its body from the side, the front and the back.
AIR = {
    "side": part(0, 0, ".......o.o..\n.......olol.\n..mllssllsls\ndmllllllslesn\n..mmmmmmllll\n....dmmm...."),
    "front": part(0, 0, "o...o\nolllo\nsslss\nelnle\n.sls.\n.sms.\n.mmm."),
    "back": part(0, 0, "o...o\nollso\nsslls\nsllls\n.lll.\n.lml.\n.mmm.\n..d.."),
}
# Its left wing from the front and the back through a beat, the right end of the last row but one being its shoulder: the bones along
# the front edge, the fingers, the skin hanging in notches between them.
BEAT = {
    "up": rows_of("..bb.......\n.bffb......\n.fdffb.....\nffdfffb....\nfFfdffdb...\nf.fFdffdbb.\n...fFdfFdfb\n....f.FfFff\n......f.FfF\n.........F."),
    "high": rows_of(".bb..........\nbffbb........\nffdffbbb.....\nfFdffdffbbb..\nf.fFfdfFffbbb\n...f.FFdfFfff\n......f.fF.FF\n.........f..F"),
    "level": rows_of("..bbbbbb.....\n.bfffdffbbbb.\nbfffdffdfffbb\nffFdfFfdffFff\nfF.fF.FdfF.FF\nf...f..FF...F"),
    "low": rows_of(".......bbbbb\n....bbbfffff\n..bbffdfffdf\n.bffdffFfdfF\nbffdfF.fF.F.\nffdF.f..f...\nfF.f........\nf..........."),
    "down": rows_of("......bbbbb\n....bbffdff\n...bffdffdF\n..bffdffFfF\n.bffdfF.fF.\n.bfdfF..f..\nbffdF......\nbfdfF......\nffF.f......\nf.........."),
    "drawn_low": rows_of("....bbbb\n...bfdff\n..bffdfF\n..bfdfF.\n.bffdF..\n.bfF.f..\n.fF....."),
    "drawn": rows_of("..bbbbbb\n.bffdfff\nbfdffdfF\nfFdfFfF.\n.f.fF.F.\n....f..."),
}
# The near wing from the side, raised; lower ones are this one foreshortened, below the body it is turned over.
RAISED_WING = rows_of("..b......\n.bfb.....\n.fdfb....\nffdffb...\nfFdffb...\nf.fdffb..\n..fdfdfb.\n..FfdfdfB\n...ffdfdf\n...FffdfF\n....Fffdf\n.....FfFf".replace("B", "b"))
