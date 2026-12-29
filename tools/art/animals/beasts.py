"""The nine wild beasts drawn anew in the style of the wolf and the kept animals: the bear, the deer, the boar, the fox, the
hare, the squirrel, the wildcat, the hedgehog and the frog (2026-12-27). Each as parts of letters (beast_kit.py) in three views: the side
(facing right), the front and the back; a view is (what is behind, the body, the near legs, the head), laid in this order.
beast_moves.py moves the parts, write_beasts.py draws the sheets.

A letter is a colour of the beast's palette: s l m d D its fur from the light to the dark, w v its white, k the outline, E e
the eye, n the nose, the rest its own (o O the ear's inside or the snout, c C hooves and paws, h H antlers, x X, u claws, y the
wildcat's eye).
"""

import beasts_bog
import beasts_dry
import beasts_cave
import beasts_high
import beasts_young
from beast_kit import far, halved, mirrored, moved, part

PALETTES = {
    "bear": {"k": "#1b1210", "e": "#0c0a0e", "E": "#ffffff", "n": "#1a1418", "s": "#935f3c", "l": "#7a4b2e", "m": "#613a24",
             "d": "#49291b", "D": "#352015", "o": "#c79a68", "O": "#9c7048", "x": "#a8764f", "S": "#ab7349", "u": "#cbb898",
             "X": "#6b4530"},
    "deer": {"k": "#1d1412", "e": "#0c0a0e", "E": "#ffffff", "n": "#1a1216", "s": "#b4794a", "l": "#9c6139", "m": "#7f4a2c",
             "d": "#633822", "D": "#48291c", "w": "#f0dfc0", "O": "#b98060", "c": "#3b2a26", "C": "#2a1e1c", "h": "#cbb48c",
             "H": "#a98a60", "N": "#7a4a30"},
    "boar": {"k": "#161114", "e": "#0c0a0e", "E": "#ffffff", "s": "#85695a", "l": "#6f574a", "m": "#5d483f", "d": "#463632",
             "D": "#2b2124", "o": "#a87468", "q": "#4e302f", "c": "#2e2526", "C": "#221b1d", "x": "#4c3a34", "w": "#fff6e0"},
    "fox": {"k": "#1c1216", "e": "#0c0a0e", "E": "#ffffff", "n": "#1a1418", "s": "#d98440", "l": "#c5622a", "m": "#a34a20",
            "d": "#7c3519", "w": "#fff4e2", "v": "#dccbb8", "o": "#5a3a34", "c": "#3a2628", "C": "#2a1c20"},
    "rabbit": {"k": "#1a1412", "e": "#0c0a0e", "E": "#ffffff", "n": "#1a1418", "s": "#a68a68", "l": "#8f7352", "m": "#755b40",
               "d": "#594430", "w": "#efe4d0", "v": "#c4b69e", "o": "#c08a78", "c": "#2c221d"},
    "squirrel": {"k": "#1a1412", "e": "#0c0a0e", "E": "#ffffff", "n": "#1a1418", "s": "#d08444", "l": "#b8602c", "m": "#974720",
                 "d": "#713418", "w": "#f7ead4", "v": "#cbbba2", "c": "#4a2618"},
    "cat": {"k": "#1a1412", "e": "#0c0a0e", "n": "#a85a50", "s": "#a59880", "l": "#8c7f68", "m": "#736751", "d": "#574c3b",
            "D": "#3a3128", "w": "#ece2cc", "v": "#bcb19a", "o": "#b8806c", "c": "#2c2520", "y": "#c8d850"},
    "hedgehog": {"k": "#1a1412", "e": "#0c0a0e", "E": "#ffffff", "n": "#1a1418", "s": "#b8a584", "l": "#7d6750", "m": "#5d4a3a",
                 "d": "#433429", "w": "#d9c19a", "v": "#a88f6c", "o": "#b89a70", "c": "#5a4434"},
    "frog": {"k": "#1a1412", "e": "#0c0a0e", "s": "#8fae45", "l": "#73953a", "m": "#58762f", "d": "#405726", "D": "#2d3f1d",
             "w": "#e6e2b4", "v": "#b8b486", "y": "#d8a83a"},
}

PARTS = {}

# The bear.
body = part(0, 0, """
...............ssSss....
....sssss....sslllllls..
..ssllllllssslllllllllm.
.sllllmlllllllllmllllllm
.lllmlllllllmlllllllmlmm
sllllllllllllllllmllllmm
lllllllmllllllllllllmmmm
mlllllllllllmllllmlmmmmm
mmmlmmllmllmmlmmmmmmmmmd
mmmmmdmmmmmmmmmmmmmdmmmd
.mmmmddmmmdmmddmmmmmmmd.
.mmmmdddddddddddmmmmmmd.
..mmmmdDDDDDDDdmmmmmmd..
""")
head = part(19, 1, """
.mm..mm.......
mxXmmxXm......
.mmsssmm......
.msllllll.....
.mlllllEel....
.mllmlleelSo..
.mmlllllloonn.
.mmmlllmooonn.
..dmmlmmookk..
...dmmmmOOO...
....ddddd.....
""")
hind = part(1, 12, "mmmmmd\nmmmlmd\nmmmmmd\n.mmmmd\n.mlmmd\n.mmmmm\n.mmmmmm\n.umumum")
fore = moved(hind, 15)
side = ([far(hind, 6, -1), far(fore, 5, -1)], [body], [hind, fore], [head])
chest = halved(0, 8, "...mmmm\n..mllmm\n.mllmmm\nmllmmmd\nmmlmmdd\nmmmmddd\nmmmmdDD")
face = halved(1, 0, """
.mm...
mxXmss
mXmsSs
.mslll
.mllll
.mlEel
.mleel
.mmloo
.mmlon
..mmoo
..dmmk
...ddd
""")
leg = part(0, 13, "mmmm\nmmmd\nmlmd\nmmmd\nmmmd\nmmmm\numum")
under = part(4, 14, "ddddd\nDD.DD\nDD.DD\nDD.DD\nDD.DD\nDD.DD")
front = ([under], [chest], [leg, mirrored(leg, 13)], [face])
rump = halved(
    0,
    2,
    "...ssss\n..sllll\n.sllmll\n.llllll\nllllllm\nlmlllll\nllllmll\nmllllll\nmmlmlll\nmmmmmlm\nmmmmmmd\nmmmmmdd\nmmmmddd",
)
nape = halved(1, 0, ".mm...\nmddmss\nmddsss\n.mslll")
back = ([under], [nape, rump], [leg, mirrored(leg, 13)], [halved(5, 10, "sm\nmm")])
PARTS["bear"] = [side, front, back]

# The deer.
body = part(1, 12, """
...sssss...ss.
.wllwllwlslll.
wllwllwllllllm
wllllllllllmmm
.mmmmlmmmmmmmd
.mmmdwwwwdmmd.
""")
head = part(11, 6, """
.m...lll...
mOmmsllll..
.mmmslEel..
....sweelnn
....slllwwn
....slmww..
....sllmm..
...sllmmN..
..sllmmN...
..llmmN....
""")
antlers = part(13, 0, "h..h...h.\nhh.h.h.h.\n.hhh.hhh.\n...hhh...\n....H....\n....H....")
hind = part(2, 17, "mmmd\n.lmd\n.mm.\n..m.\n..m.\n..d.\n..cc")
fore = part(11, 17, "mmd\nmld\n.md\n.m.\n.m.\n.d.\n.cc")
side = ([far(hind, 3, -1), far(fore, 2, -1)], [body], [hind, fore], [antlers, head])
antlers = halved(0, 0, "h..h..\nh..h..\nhh.h..\n.hhh..\n...hh.\n....h.")
face = halved(0, 6, "...sll\nmm.sml\nmOmlll\n.mmlml\n..lEel\n..leel\n...lsl\n...lww\n...wnn\n....wn")
chest = halved(1, 13, ".lmwv\nllmww\nlmmmw\nlmmdm\nmmmmm\n.mmdd")
leg = part(2, 18, "md\nmd\nmd\nmd\ndd\ncc\ncc")
front = ([part(4, 18, "D.D\nD.D\nD.D\nD.D\nC.C")], [chest], [leg, mirrored(leg, 11)], [antlers, face])
nape = halved(0, 6, "...sll\nmm.sll\nmmmsml\n.mmsll\n..msll\n...sml\n...sll\n...lll")
rump = halved(1, 13, "..sll\n.lwll\nllwww\nlwwww\nlwwww\nmmwwm\nmmmmm")
back = (
    [part(4, 19, "D.D\nD.D\nD.D\nC.C")],
    [antlers, nape, rump],
    [leg, mirrored(leg, 11)],
    [halved(4, 14, ".m\nmm\nmm\n.m")],
)
PARTS["deer"] = [side, front, back]

# The boar.
body = part(1, 0, """
......D.D.D....
...DDDDDDDDDD..
.DDddmmdmdddDDd
dmmmlslllmmmddd
dmmllmllllmmmmd
mmllllllslllmmm
mmmmllmllmmmmmm
dmmmmmmmmmmdmmm
.mmmddddddddmmd
""")
head = part(11, 2, """
.xx.......
.xod......
..mmmm....
.dmmdEem..
.dmmmeelm.
dmmmlllllo
dmmmwllooq
.dmmmwwooo
..ddddddd.
""")
hind = part(2, 8, "mmmd\n.mmd\n.dd.\n.cc.")
fore = moved(hind, 9)
side = ([far(hind, 3, -1), far(fore, 3, -1), part(-1, 3, ".d\nd.\nd.\nD.")], [body], [hind, fore], [head])
chest = halved(0, 1, "...DDD\n.DDddd\n.dmmmm\ndmmmmm\nmmlmmm\nmmmmmd\nmmmmdd\n.mmddd")
face = halved(1, -1, "x...D\nxx.DD\nxoDDd\n.xmdD\n.mmmd\n.mEem\n.mmml\n.mmlo\n.wdoo\n.wwoq\n..mdd")
leg = part(1, 8, "mmd\nmmd\n.dd\n.cc")
under = part(3, 9, "DDDDD\nD...D\nC...C")
front = ([under], [chest], [leg, mirrored(leg, 11)], [face])
rump = halved(0, 1, "...DDD\n.DDddD\n.dmmdD\ndmllmD\ndmlslm\nmmllll\nmmmlll\ndmmmmm\n.mmmdd")
back = ([under], [halved(1, -1, "x....\nxx...\nxxx.."), rump], [leg, mirrored(leg, 11)], [part(5, 4, "d\nd\nd\nD")])
PARTS["boar"] = [side, front, back]

# The fox.
tail = part(-6, 3, "...ssll\n.sslllm\nwwlmllm\nwwvmmd.\n.ww....")
body = part(1, 4, ".sssssss..\nlllmlllll.\nlmlllmllmw\nmmmmdmmmww\n.mmdwwdmw.")
head = part(8, 0, "c...c...\ncl..cl..\nlol.lo..\nllllls..\nllmlEel.\nwlllelln\nwwllwwnn\n.wwwww..\n..www...")
hind = part(1, 8, "mmm\n.mc\n.cc\n.ccc")
fore = part(8, 8, "mm\nmc\ncc\nccc")
side = ([far(hind, 3, -1), far(fore, 2, -1), tail], [body], [hind, fore], [head])
face = halved(0, 0, "c....\ncl...\nol.ss\nllsll\nllmlm\nllEll\nwlell\nwwlwn\n.wwwn\n..www")
chest = halved(1, 8, "mwww\nmwvw\nmmmw")
leg = part(1, 10, "mm\ncc\ncc")
front = ([part(6, 6, "..ll.\n..lml\n..lll\n.llwm\n..ww.")], [chest], [leg, mirrored(leg, 9)], [face])
nape = halved(0, 0, "c....\ncc...\nclsss\nlllll\nllmll\nlllml\nmllll\n.mlml")
rump = halved(1, 7, "mlll\nlmll\nllll\nmmmm")
back = ([], [nape, rump], [leg, mirrored(leg, 9)], [halved(2, 6, "..k\n.ks\nksl\nkml\nkll\nkww\n.kw")])
PARTS["fox"] = [side, front, back]

# The hare (rabbit).
body = part(0, 5, "...sss...\n.sslmll..\n.llllmll.\nllmmmlllw\nwmmdmmlmw\nwmmmmmdww")
head = part(5, -1, ".c.c...\n.momo..\n.momo..\n.mlmo..\n.slsll.\n.llmEel\n.llleln\n.mllwww\n..wwww.")
side = ([part(8, 10, "d\nd\ndd")], [body], [part(1, 10, ".mmm\n.mmmd\n.lmmmm"), part(6, 10, "mm\nmm\nmmm")], [head])
face = halved(0, -1, "c...\nmm..\noo..\nmo..\n.msl\nlsml\nlEll\nlell\nmwwn\n.www")
chest = halved(-1, 9, ".llww\nlmlww\nmmmvw\nwwmmw")
front = ([], [chest], [], [face])
nape = halved(0, -1, "c...\ncm..\nmm..\nmm..\n.msl\nllml\nllll\nmlml\n.mmm")
rump = halved(-1, 7, "..sss\n.llml\nllmll\nlmlll\nmmmmm\nwmmmm")
back = ([], [nape, rump], [], [halved(2, 9, "kk\nww\nww\nkk")])
PARTS["rabbit"] = [side, front, back]

# The squirrel.
tail = part(-4, 0, ".sss..\nsllms.\nlmlll.\nll.ll.\nlls...\nllml..\nmllll.\n.mlmll\n..mmmm")
body = part(1, 3, ".lllw\nllmlw\nlmmww\nmmdww\nmmmmw\n.mdmw")
head = part(3, -1, "c..c...\nll.l...\nlslll..\nlmlEel.\nlllewwn\n.mwww..")
side = ([], [tail, body], [part(5, 5, "m..\n.mm"), part(0, 8, ".mmlll")], [head])
face = halved(0, -1, "c...\nll..\nllss\nllml\nlEll\nwell\n.wwn\n..ww")
chest = halved(0, 5, ".llw\nllmw\nmlww\nmmvw\nllmm")
front = (
    [part(7, 1, ".sss\nkslml\nkllll\n.klll\n.kllm\nklmll\nklll.\nkmm..")],
    [chest],
    [part(1, 6, "mm"), part(4, 6, "mm")],
    [face],
)
nape = halved(0, -1, "c...\nll..\nlllm\nllll\nmlll\n.mmm")
rump = halved(0, 4, ".lll\nllll\nmlll\nmmml\nmmmm\nll..")
back = ([], [nape, rump], [], [halved(1, 0, ".kk\nkss\nksl\nkll\nklm\nkml\nkll\n.kl\n.km\n..k")])
PARTS["squirrel"] = [side, front, back]

# The wildcat.
tail = part(-4, 1, "cc..\nll..\nDD..\nll..\nlDl.\n.llD\n..ll")
body = part(0, 4, ".sDslDslDs\nlDllDllDll\nlDlmDlmDlw\nmmmDmmDmmw\nmmdwwwwmm.")
head = part(7, -1, "D...D...\nlo..lo..\nlDlDll..\nllDlDls.\nlllllyel\nDDlllyen\nlllwwwww\nmDwwwww.\n..www...")
hind = part(0, 8, "mmmm\nDDd.\nmm..\nwww.")
fore = part(7, 8, "mmm\nDd.\nmm.\nwww")
side = ([far(hind, 2, -1), far(fore, 3, -1), tail], [body], [hind, fore], [head])
face = halved(0, -1, "D....\nlD...\nloDDl\nllDlD\nlllDl\nlyell\nDyelw\nllwwn\nDwwww\n.mwww")
chest = halved(1, 8, "mwww\nDmww\nmmww\nDDmm")
leg = part(1, 9, "mm\nDD\nww")
front = ([part(8, 5, ".cc\n.cc\n.ll\n.DD\n.ll\nDD.\nl..")], [chest], [leg, mirrored(leg, 9)], [face])
nape = halved(0, -1, "D....\nlD...\nllDDl\nllDlD\nllDlD\nlllDl\nllllD\n.llll")
rump = halved(0, 6, ".llDD\nllDlD\nlDllD\nllDlD\nmmmmm")
back = ([], [nape, rump], [leg, mirrored(leg, 9)], [halved(3, 6, "kk\nkl\nkD\nkl\nkc\n.k")])
PARTS["cat"] = [side, front, back]

# The hedgehog.
spines = part(0, 0, "...m.m.m.\n.m.smsmsm.\n.mlmlmlmlm\nmsmsmsmsm.\nmdmlmlmlm.\n.dmdmdmdm.")
side = (
    [],
    [part(1, 5, "vwwwwwwwv"), spines],
    [part(2, 6, "cc"), part(7, 6, "cc")],
    [part(8, 2, "o...\nww..\nwEe.\nwwwn\nvvv.")],
)
face = halved(0, 0, "..m.\n.msm\nmlml\nmsms\nmwww\nmwew\ndwwn\n.vvv")
front = ([], [face], [part(1, 7, "cc"), part(4, 7, "cc")], [])
back = ([], [halved(0, 0, "..m.\n.msm\nmlml\nmsms\nmlml\nmsms\ndmlm\n.dmd")], [part(1, 7, "cc"), part(4, 7, "cc")], [])
PARTS["hedgehog"] = [side, front, back]

# The frog.
side = (
    [],
    [part(0, 1, "...sslll\n.slDllDl\nllDlmmmm\nmmllwwww")],
    [part(0, 3, ".mmm\nmmdm\nllll"), part(5, 4, "m.\nll")],
    [part(5, -1, "ss.\nlye")],
)
leg = part(-1, 3, "mm\nmd\nll")
front = (
    [],
    [halved(0, 1, "lDsl\nllmm\nmwww\n.wwv")],
    [leg, mirrored(leg, 7)],
    [part(0, -1, "ss\nye"), part(5, -1, "ss\ney")],
)
back = (
    [],
    [halved(0, 1, "llDs\nlDls\nmllD\n.mDl")],
    [leg, mirrored(leg, 7)],
    [part(0, -1, "ss\nll"), part(5, -1, "ss\nll")],
)
PARTS["frog"] = [side, front, back]

# The young ones and the doe (beasts_young.py), in their parents' colours but for the piglet.
PARTS.update(beasts_young.PARTS, doe=beasts_young.doe(PARTS["deer"]))
PALETTES.update(beasts_young.PALETTES, bear_cub=PALETTES["bear"], fawn=PALETTES["deer"], doe=PALETTES["deer"])
# The beasts of the desert and the savanna (beasts_dry.py; dry_moves.py moves them).
PARTS.update(beasts_dry.PARTS)
PALETTES.update(beasts_dry.PALETTES)
# Those of the swamps (beasts_bog.py; bog_moves.py moves them).
PARTS.update(beasts_bog.PARTS)
PALETTES.update(beasts_bog.PALETTES)
# Those of the mountains (beasts_high.py; high_moves.py moves them).
PARTS.update(beasts_high.PARTS)
PALETTES.update(beasts_high.PALETTES)
# Those of the caves (beasts_cave.py; cave_moves.py moves them).
PARTS.update(beasts_cave.PARTS)
PALETTES.update(beasts_cave.PALETTES)
