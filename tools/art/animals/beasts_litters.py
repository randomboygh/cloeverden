"""The young of the beasts that are born in spring besides those of beasts_young.py: the hare's leveret, the fox's and the fennec's cubs,
the beaver's kit, the marmot's pup; and their movements. In the same letters, views and inks as their parents. A big head, a short
muzzle, short legs and softer inks make them young; the size alone would not.
"""
from beast_kit import far, halved, mirrored, moved, part
from beast_moves import four_legged, hopper
from beasts import PALETTES, PARTS


def soft(kind, **inks):
    """The inks of a young one of `kind`: its parent's, but for `inks`."""
    return dict(PALETTES[kind], **inks)


# The leveret: a ball of fluff, its ears still short, a white star on its brow.
PALETTES["leveret"] = soft("rabbit", s="#b99b76", l="#a2845f", m="#866a4a", d="#684f38")
body = part(0, 3, "..sss.\n.sllll\n.lmlll\nwllmlw\nwmmmww")
head = part(3, -1, ".c.c..\n.momo.\n.slsl.\n.sllEl\n.lleeln\n.mlwww\n..www.")
side = ([part(5, 7, "d")], [body], [part(1, 6, "mmm\n.mmm"), part(4, 6, "m\nmm")], [head])
face = halved(0, -1, "c..\nmo.\nmol\nssl\nlEl\nlel\nwwn\n.ww")
chest = halved(-1, 5, ".lww\nllww\nmmmw")
nape = halved(0, -1, "c..\nmc.\nmms\nssl\nlll\nlml\n.mm")
rump = halved(-1, 4, "..ss\n.lll\nllml\nmmmm")
PARTS["leveret"] = [side, ([], [chest], [], [face]), ([], [nape, rump], [], [halved(1, 6, "kk\nww")])]
hopper(
    "leveret",
    [[part(1, 6, "mmm\n.mmm")], [part(-3, 6, "..mm\nmmm.")], [part(1, 6, "mm.\n.mmm")]],
    [[part(4, 6, "m\nmm")], [part(4, 6, "mm.\n.mm")], [part(4, 6, "mm\n.m")]],
    None, 1, (1, 2), 3,
)

# The fox's cub: a duller, browner coat than its mother's, dark stockings, a short tail with a white tip.
PALETTES["fox_cub"] = soft("fox", s="#cf8a50", l="#b8683a", m="#96502c", d="#733a20")
tail = part(-4, 3, "..sl\n.sllm\nwwlm\n.w..")
body = part(0, 3, ".sssss.\nllmllll\nmlmmlww\n.mmwww.")
head = part(5, -2, "c..c...\ncl.cl..\nlolol..\nlllll..\nllmlEl.\nlllleel\nwllwwwn\n.wwwww.")
hind = part(0, 6, "mm\nmc\ncc")
fore = part(5, 6, "mm\n.c\n.cc")
side = ([far(hind, 2, -1), far(fore, 1, -1), tail], [body], [hind, fore], [head])
face = halved(0, -2, "c...\ncl..\nolss\nllll\nllml\nlEll\nwell\nwwwn\n.www")
chest = halved(1, 5, "mww\nmww\nmmw")
leg = part(1, 7, "m\nc")
front = ([part(5, 4, "..l\n.ll\nlww")], [chest], [leg, mirrored(leg, 7)], [face])
nape = halved(0, -2, "c...\ncc..\nclss\nllll\nllml\nmlll\n.mml")
rump = halved(1, 4, "mll\nlll\nllm\nmmm")
back = ([], [nape, rump], [leg, mirrored(leg, 7)], [halved(2, 4, ".k\nks\nkl\nkw\n.k")])
PARTS["fox_cub"] = [side, front, back]
four_legged("fox_cub", 1.4, (1, 3), 2, falls=2)

# The beaver's kit.
tail = part(-5, 4, ".DCDC..\nDCDCDdm\n.CCCddm")
body = part(0, 1, "..ssss..\n.ssllsss\nslllllll\nllllllll\nmllllllm\n.mmmmmm.")
head = part(5, 0, ".d.ss..\n.dssss.\n.sssEl.\n.slleeln\n.sllwwnn\n..mwwt.")
hind = part(1, 5, "ll.\nmmm\n.ccc")
fore = part(5, 5, "m.\nmm\n.cc")
side = ([far(hind, 1, -1), far(fore, 1, -1), tail], [body], [hind, fore], [head])
face = halved(0, 0, "d.ss\ndsss\nssll\nsEll\nsell\nlwwn\n.wwt")
chest = halved(0, 4, ".sll\nslww\nllww\nmmmm")
leg = part(1, 7, "m\nc")
front = ([part(7, 6, ".DC\nDCD")], [chest], [leg, mirrored(leg, 7)], [face])
nape = halved(0, 0, "d.ss\ndsss\n.sss\n.sll")
rump = halved(0, 3, "..ss\n.sll\nslll\nllll\nmmmm")
back = ([], [nape, rump], [leg, mirrored(leg, 7)], [halved(1, 6, ".dd\nDCD\nCDC\n.DC")])
PALETTES["beaver_kit"] = soft("beaver", s="#a87046", l="#8d5a36", m="#70462a")
PARTS["beaver_kit"] = [side, front, back]
four_legged("beaver_kit", 1, (1, 2), 1, falls=1, hips=True)

# The marmot's pup.
tail = part(-3, 4, ".dm\nbbd")
body = part(0, 1, "..sss..\n.ssssss\nsllllll\nlllllll\nllllllw\n.mmmvv.")
head = part(5, 0, ".H.HH..\n.HhhHH.\n.shhEl.\n.shheehn\n.lhhwwn\n..mwww.")
hind = part(1, 5, "lm\nmm\n.cc")
fore = part(5, 5, "l\nm\ncc")
side = ([far(hind, 1, -1), far(fore, 1, -1), tail], [body], [hind, fore], [head])
face = halved(0, 0, "H.HH\nHhHH\nshhh\nhEhh\nhehh\nhwwn\n.www")
chest = halved(0, 4, ".sll\nslww\nllww\n.mmv")
nape = halved(0, 0, "H.HH\nHhHH\n.hhh\n.shh")
rump = halved(0, 3, "..ss\n.sll\nslll\nllll\n.mmm")
PALETTES["marmot_pup"] = soft("marmot", s="#c39a64", l="#ab8250", m="#8b683e")
PARTS["marmot_pup"] = [
    side,
    ([], [chest], [leg, mirrored(leg, 7)], [face]),
    ([], [nape, rump], [leg, mirrored(leg, 7)], [halved(2, 5, "dm\nbd\nbb")]),
]
four_legged("marmot_pup", 1, (1, 2), 1, falls=1, hips=True)
