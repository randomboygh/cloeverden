"""The young of the wild beasts, in the same letters and views as their parents in beasts.py: the bear's cub, the deer's fawn,
the boar's piglet in its stripes; and the doe, who is the deer without antlers. The wolf's pup is with the wolf
(small_parts.py). A big head, a short muzzle and short legs make them young; the size alone would not.
"""
from beast_kit import far, halved, mirrored, moved, part

PALETTES = {
    # The stripes along the back are s and w, the fur between them l, m, d.
    "piglet": {"k": "#1b1311", "e": "#0c0a0e", "E": "#ffffff", "s": "#d3a56c", "w": "#e6c491", "l": "#96633f", "m": "#7d5034",
               "d": "#5e3b28", "D": "#432a1f", "o": "#c08a78", "q": "#5a3431", "c": "#33251f", "C": "#261b18", "x": "#6b4531"},
}

PARTS = {}

# The bear's cub.
body = part(0, 4, """
..sssssss...
.sllllllllss
sllmllllllll
llllllmllllm
mllmllllmlmm
mmmmmmmmmmmm
.mmddddddmm.
""")
head = part(7, -1, """
.mm...mm..
mxXmssmXm.
mXssssssm.
.sslllllm.
.mlllEell.
.mllleelSo
.mmlllloonn
.mmmmlmookk
..dmmmmOO..
...dddd....
""")
hind = part(1, 10, "mmmd\nmmmd\n.mmmm\n.umum")
fore = moved(hind, 7)
side = ([far(hind, 3, -1), far(fore, 2, -1)], [body], [hind, fore], [head])
face = halved(0, -1, ".mm..\nmxXms\nmXsss\n.msll\n.mlll\n.lEel\n.leel\n.mmoo\n.mmon\n..moo\n...dd")
chest = halved(0, 8, "..mmm\n.mlmm\nmllmm\nmlmmd\nmmmdd")
leg = part(0, 12, "mmm\nmmm\numu")
front = ([part(3, 12, "DDD\nD.D")], [chest], [leg, mirrored(leg, 9)], [face])
nape = halved(0, -1, ".mm..\nmddms\nmdsss\n.msll\n.mlll\n.mmll")
rump = halved(0, 5, "..sss\n.slll\nsllml\nlllll\nmlmll\nmmlmm\nmmmmm\n.mmmd")
back = ([part(3, 12, "DDD\nD.D")], [nape, rump], [leg, mirrored(leg, 9)], [halved(3, 9, "sm\nmm")])
PARTS["bear_cub"] = [side, front, back]

# The fawn.
body = part(1, 8, """
..ssss..s.
.slwlwlsll
wlwllwlwll
wlllwlllmm
.mmwwwwmm.
""")
head = part(7, 1, """
.m..ss...
mOmsssl..
.mOslll..
..mlEel..
...leelnn
...slwwn.
..sllmw..
..sllm...
.sllm....
""")
hind = part(2, 12, "mmd\n.md\n.m.\n.m.\n.d.\n.cc")
fore = part(8, 12, "md\nmd\nm.\nm.\nd.\ncc")
side = ([far(hind, 2, -1), far(fore, 1, -1)], [body], [hind, fore], [head])
face = halved(0, 1, "m..ss\nmmsll\nmOOll\n.mlll\n..Eel\n..eel\n..lww\n...wn\n...ww")
chest = halved(1, 9, "..lw\n.lww\nllmw\nlmmm\n.mmd")
leg = part(2, 13, "md\nm.\nm.\nd.\nc.")
front = ([part(4, 14, "D\nD\nD")], [chest], [leg, mirrored(leg, 9)], [face])
nape = halved(0, 1, "m..ss\nmmsll\nmmmsl\n.mmll\n..mll\n..mll\n...sl")
rump = halved(1, 8, "..sl\n.lwl\nllww\nlwww\nmlww\n.mmm")
back = ([part(4, 14, "D\nD\nD")], [nape, rump], [leg, mirrored(leg, 9)], [halved(3, 9, "m\nm")])
back = (back[0], back[1], back[2], [part(4, 9, "m\nm\nw")])
PARTS["fawn"] = [side, front, back]

# The boar's piglet.
body = part(0, 1, """
..dddddd..
.dwwwswsdd
dllmmllmmm
mswwswwsmm
mmllmmmmmm
.mdddddmm.
""")
head = part(7, 1, """
.xx....
.xom...
mmmmm..
mlmEem.
msmeell.
mmswlloo
.mmmlloq
..dddd..
""")
hind = part(1, 6, "mmd\n.md\n.cc")
fore = moved(hind, 6)
side = ([far(hind, 2, -1), far(fore, 2, -1), part(-1, 2, "d\nd\nD")], [body], [hind, fore], [head])
face = halved(0, 0, "xx.dd\nxodsd\n.mmsd\n.mmml\n.lEel\n.meel\n.mloo\n..moq\n...dd")
chest = halved(0, 4, "..mmm\n.mmmm\nmmmmm\n.mmdd")
leg = part(1, 7, "md\nmd\ncc")
front = ([part(4, 7, "D\nD")], [chest], [leg, mirrored(leg, 9)], [face])
rump = halved(0, 1, "..ddd\n.dwdw\nmmwdw\nmswmw\nmswmw\nmmmmm\n.mmmd")
back = ([part(4, 7, "D\nD")], [halved(0, 0, "xx...\nxx..."), rump], [leg, mirrored(leg, 9)], [part(4, 3, "d\nd\nD")])
PARTS["piglet"] = [side, front, back]


def doe(deer):
    """The deer without its antlers."""
    (back, body, near, head), front, behind = deer
    return [
        (back, body, near, head[1:]),
        (front[0], front[1], front[2], front[3][1:]),
        (behind[0], behind[1][1:], behind[2], behind[3]),
    ]
