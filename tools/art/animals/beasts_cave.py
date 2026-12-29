"""The beasts of the caves as parts of letters, in the form of beasts.py: the fire salamander, the mole, the crayfish, and the bodies of the
spider and of the bat. The centipede has no parts, and the legs of the spider are lines: cave_moves.py bends and draws them.

What lives where there is no light is pale, or marked in a colour that says it is best left alone.
"""
from beast_kit import far, halved, mirrored, moved, part, rows_of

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
tail = part(-5, 2, "...sy\n.yylm\nlmm..")
body = part(0, 1, "syyssy.\nllyylls\nmYmmYmm")
head = part(7, 0, "ssy.\nyEll\nllll\n.mm.")
hind = part(1, 4, "ll\nmm")
fore = part(5, 4, "ll\nmm")
side = ([far(hind, 2, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
paw = part(-1, 3, "ll\nm.")
front = ([], [halved(0, 0, ".ys\nsyl\nyyl\nlll")], [paw, mirrored(paw, 5)], [halved(0, 3, ".sy\nsyl\nEll\n.mm")])
paw = part(-1, 4, "ll\nm.")
back = ([], [halved(0, 0, ".ss\nyys\nyll\nlyl\nyyl\n.ml")], [paw, mirrored(paw, 5)], [part(2, 6, "y\nl\ny\nl")])
PARTS["salamander"] = [side, front, back]

# The mole: a velvet barrel with a pink nose and two spades for hands; no ears, hardly an eye.
tail = part(-1, 3, "p")
body = part(0, 0, "..ssss...\n.sllllss.\nsllllllll\nllllllllm\nmmlllmmm.\n.mmmmmm..")
head = part(7, 1, "ss..\nlels\nlllpn\nmmP.")
hind = part(1, 5, "mm\npp")
fore = part(5, 4, "pp.\nppp\nPpP")
side = ([far(hind, 1, 0), tail], [body], [hind, fore], [head])
paw = part(-1, 3, "pp\npp\nPp")
front = ([], [halved(0, 0, "..ss\n.sll\nslll\nllll\nmlll\n.mmm")], [paw, mirrored(paw, 7)], [halved(1, 2, "ell\nllp\n.pn")])
paw = part(-1, 3, "pp\nPp")
back = ([paw, mirrored(paw, 7)], [halved(0, 0, "..ss\n.sll\nslll\nllll\nllll\nmmll")], [part(1, 5, "pp"), part(4, 5, "pp")], [part(3, 4, "p\nP")])
PARTS["mole"] = [side, front, back]
# The heap over its way, higher and higher, and the mole looking out of it.
HEAPS = ["..hg.\n.gGgg", "..hgg..\n.ggGgg.\ngGggGgG", "...hgg...\n..ggGgg..\n.gGgggGg.\ngGggGggGg"]
LOOKS_OUT = [".sss.\nsllls\nelpel\npPlPp\np...p", ".sss.\nsllls\nllelp\nllppn\np..Pp"]

# The cave crayfish: glassy and pale, whiskers to feel its way by.
tail = part(-4, 2, ".lsl\nldmd\nll..")
shell = part(0, 1, ".ssss.\nslllle\nmlmlmm")
legs = part(0, 4, "d.d.d.")
arm = part(6, 1, "..ss\n.sl.\nllll\n..mm")
far_arm = part(6, 0, ".mm\nmm.")
whiskers = part(2, -2, "pp..\n..pp")
side = ([whiskers, far_arm, tail], [shell], [legs], [arm])
walks_on = part(1, 2, "d.....d\n.d...d.\nd.....d")
front = ([walks_on, halved(3, -1, "sl\nmd\nll")], [halved(3, 1, "ss\nsl\nll\nel")], [halved(-1, 3, "..lll.\n.l....\nsl....\ns.s..."), part(3, 6, "p.p")], [])
back = ([moved(walks_on, 0, 1), halved(-1, 0, "s.s...\nsl....\n.l....\n..ll.."), part(3, -1, "p.p\np.p")], [halved(3, 2, "ss\nsl\nll\nml")], [], [halved(3, 6, "ll\ndm\nll\nmm")])
PARTS["crayfish"] = [side, front, back]
TUCKED = part(-2, 3, "ls\nmd\n.l")

# The spider without its legs: the belly with its mark, then the breast with the eyes and the fangs.
BODIES = {
    "side": [part(-4, 1, ".sss.\nssrls\nslrRl\nmllll\n.mmm."), part(1, 3, "sssE\nlllE\n.mmt")],
    "front": [halved(2, 0, ".ss\nssr\nslR\nmll"), halved(3, 3, "ss\nEl\nll\nt.")],
    "back": [halved(3, -1, "ss\nll"), halved(2, 1, ".ss\nssr\nlrr\nllR\nmll\n.mm")],
}

# The bat hanging by its feet, wrapped in its wings; from every side alike but for the head.
HANGS = {
    "side": part(0, 0, "..d..\n.fFf.\nfFfb.\nfFfb.\nfFfF.\n.fsl.\n.llel\n..lln\n.o.o."),
    "front": halved(0, 0, ".d.\n.fF\nfFb\nfFb\nfFf\n.sl\n.el\n.ln\n.o."),
    "back": halved(0, 0, ".d.\n.fF\nfFf\nfFf\nfFF\n.sl\n.ll\n.ls\n.l."),
}
OPENED = part(-3, 1, "..ff\n.fdF\nfFdF\nf.F.")
# On the ground, dead: on its back, a wing out.
FALLEN = part(0, 0, "....fFf.\n.slldffF\nollemdfF")
# The bat in the air: its body from the side, the front and the back.
AIR = {
    "side": part(0, 0, ".....o..\n..mlssls\ndmllllen\n..mmmml."),
    "front": part(0, 0, "o.o\nsls\nele\nsms\n.m."),
    "back": part(0, 0, "o.o\nsls\nlsl\nlll\n.m."),
}
# Its left wing from the front and the back through a beat, its shoulder at the right end: the bones along the front edge, the fingers,
# the skin hanging in notches between them.
BEAT = {
    "up": rows_of(".b.....\nbfb....\nffdb...\nfFdfb..\nf.Fdfbb\n..f.Fdf\n....f.F"),
    "high": rows_of(".bb.....\nbfdbb...\nfFdffbbb\nf.fFdfff\n...f.FdF\n......f."),
    "level": rows_of("..bbb...\nbbfdfbbb\nffFdfFdf\nf.fF.fF.\n..f..f.."),
    "low": rows_of("....bbbb\n..bbfdff\n.bfdfFdF\nbfdF.f..\nfF.f....\nf......."),
    "down": rows_of("...bbbb\n..bfdff\n.bfdfFF\n.bdF.f.\nbfF.f..\nfF.....\nf......"),
    "drawn_low": rows_of("..bbb\n.bfdf\n.bdfF\nbfF.f\nfF..."),
    "drawn": rows_of(".bbbb\nbfdff\nfFdfF\nf.f.F"),
}
# The near wing from the side, raised; lower ones are this one foreshortened, below the body it is turned over.
RAISED_WING = rows_of("..b...\n.bfb..\n.fdb..\nffdfb.\nfFdfb.\nf.Fdfb\n...fFf")
