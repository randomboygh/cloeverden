"""The young of the beasts that are born in spring besides those of beasts_young.py: the hare's leveret, the fox's and the fennec's cubs,
the beaver's kit, the marmot's pup, the cubs of the lion and the snow leopard, the gazelle's fawn, the zebra's foal, the ibex's kid; and
their movements. (The duckling and the ostrich's chick are among the fowl of small_parts.py.) In the same letters, views and inks as their parents. A big head, a short
muzzle, short legs and softer inks make them young; the size alone would not.
"""
from beast_kit import far, halved, mirrored, moved, part
from beast_moves import four_legged, hopper
from beasts import PALETTES, PARTS
import bog_moves  # noqa: F401 (it and the two below put the parents' inks among PALETTES)
import dry_moves  # noqa: F401
import high_moves  # noqa: F401

# Each young one -> the bundle of its parents.
LITTERS = {"leveret": "rabbit", "fox_cub": "fox", "fennec_cub": "fennec", "beaver_kit": "beaver", "marmot_pup": "marmot", "lion_cub": "lion",
           "leopard_cub": "snow_leopard", "gazelle_fawn": "gazelle", "zebra_foal": "zebra", "ibex_kid": "ibex"}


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

# The fennec's cub: its ears not yet as large as its face.
PALETTES["fennec_cub"] = soft("fennec", s="#dfc092", l="#cda976", m="#ad875a")
tail = part(-4, 4, "..sl\n.sll\ncclm\nc...")
body = part(0, 3, ".ssss.\nslllll\nmlllww\n.wwww.")
head = part(3, -3, ".s...s..\n.so..so.\n.sol.sol\n.ssssss.\n.sllllls\n.lllEel.\n.wlleeln\n..wwwww.")
hind = part(0, 5, "ll\nlm\n.m\n.ww")
fore = part(4, 6, "l\nm\nww")
side = ([far(hind, 2, -1), far(fore, 1, -1), tail], [body], [hind, fore], [head])
face = halved(-1, -3, "s....\nso...\nsol..\n.osss\n.slll\n.lEll\n.lell\n.wwwn\n..www")
chest = halved(1, 5, "lww\nlww\nmmw")
leg = part(1, 7, "l\nw")
nape = halved(-1, -3, "s....\nss...\nssl..\n.lsss\n.slll\n.llll\n.lllm\n..lll")
rump = halved(1, 4, "sll\nlll\nlll\nmml")
PARTS["fennec_cub"] = [
    side,
    ([part(5, 5, ".l\nll\nm.")], [chest], [leg, mirrored(leg, 7)], [face]),
    ([], [nape, rump], [leg, mirrored(leg, 7)], [halved(2, 4, ".s\nll\nlm\ncc")]),
]
four_legged("fennec_cub", 1.3, (1, 3), 2, hips=True, falls=2)

# The lion's cub: spots on its haunches, no mane, a dark tuft to its tail.
PALETTES["lion_cub"] = soft("lion", s="#d8ab6e", l="#c69558", m="#a87a45")
tail = part(-3, 4, ".ll\n.l.\nl..\nDD.")
body = part(0, 3, "..sssss.\n.slmllll\nsmllmlll\nllmlllll\nmllvvvv.")
head = part(6, -1, ".ss..ss..\n.sos.sos.\n..sssssl.\n.sslllEl.\n.sllleell\n.sllwwwnn\n.lllwwww.\n..mmvvv..")
hind = part(0, 6, "lll\nmll\n.lm\n.lm\n.ss")
fore = part(6, 7, "ll\nlm\nlm\nss")
under = part(3, 9, "D.D\nD.D")
side = ([far(hind, 2, -1), far(fore, 1, -1), tail], [body], [hind, fore], [head])
face = halved(0, -1, ".ss..\nsos..\nsosss\n.slll\nslEll\nslell\nllwww\n.lwwn\n..www")
chest = halved(1, 6, ".lll\nllww\nllww\nmmvv")
leg = part(1, 9, "lm\nss")
nape = halved(0, -1, ".ss..\nsds..\nsdsss\n.slll\n.llll\n.llll")
rump = halved(1, 4, "..ss\n.sll\nslml\nllll\nlmll\nmmmm")
PARTS["lion_cub"] = [
    side,
    ([under], [chest], [leg, mirrored(leg, 9)], [face]),
    ([under], [nape, rump], [leg, mirrored(leg, 9)], [part(4, 5, "l\nl\nl\nD\nD")]),
]
four_legged("lion_cub", 1.6, (1, 3), 3, hips=True, falls=2)

# The snow leopard's cub: a thick tail already, its spots run together.
PALETTES["leopard_cub"] = soft("snow_leopard", s="#bdb7ae", l="#a9a39c", m="#8b8683")
tail = part(-6, 2, "sD....\nll....\nDl....\nlll..l\n.Dllll\n..mmDm")
body = part(0, 3, "..sssDs.\n.sDslsDl\nsllDllDl\nlDllDlll\nmlwwwww.")
head = part(6, -1, ".sD..Ds..\n.sos.sos.\n..sDsDsl.\n.sDsslEl.\n.slDleels\n.llDwwwnn\n.lllwwww.\n..mmvvv..")
hind = part(0, 6, "lDl\nllm\n.lD\n.lm\n.ww")
fore = part(6, 7, "lD\nll\nlm\nww")
side = ([far(hind, 2, -1), far(fore, 1, -1), tail], [body], [hind, fore], [head])
face = halved(0, -1, ".DD..\nsos..\nsosDs\n.sDsl\nslEll\nDlell\nllwww\n.lwwn\n..www")
chest = halved(1, 6, ".lDl\nlDww\nllww\nmmvv")
leg = part(1, 9, "lD\nww")
nape = halved(0, -1, ".DD..\nsDs..\nsssDs\n.sDsl\n.llDl\n.lDll")
rump = halved(1, 4, "..ss\n.sDl\nsDll\nllDl\nDlll\nmmmm")
PARTS["leopard_cub"] = [
    side,
    ([under], [chest], [leg, mirrored(leg, 9)], [face]),
    ([under], [nape, rump], [leg, mirrored(leg, 9)], [halved(3, 4, "ss\nDl\nll\nDl\nlD\nDD")]),
]
four_legged("leopard_cub", 1.6, (1, 3), 3, hips=True, falls=2)

# The gazelle's fawn: no horns, the dark band only begun.
PALETTES["gazelle_fawn"] = soft("gazelle", s="#d19c66", l="#c08552", m="#a26a3e", b="#80502f")
tail = part(0, 7, "b\nb")
body = part(1, 6, ".sssss.s..\nwsllllslll\nwlllllllll\nwwbbbbbllm\n.wwwwwwww.")
head = part(8, 0, ".m..ss..\n.mossls.\n..msdEl.\n..slleel\n...llwnn\n..sllww.\n..sll...\n.sllm...\n.sll....")
hind = part(1, 7, "wll\nwll\n.lm\n.l.\n.m.\n.m.\n.m.\n.cc")
fore = part(8, 9, "ll\nlm\nl.\nm.\nm.\ncc")
under = part(3, 12, "d.d\nd.d\nC.C")
side = ([far(hind, 2, -1), far(fore, 1, -1), tail], [body], [hind, fore], [head])
face = halved(0, 1, "m..ss\nmo.sw\n.omsl\n..lEl\n..lel\n...lw\n...wn\n....w")
chest = halved(1, 8, ".lll\nllww\nllww\nmbww\n.mww")
leg = part(2, 12, "l\nm\nc")
nape = halved(0, 1, "m..ss\nmm.sl\n.mmsl\n..msl\n...sl\n...sl")
rump = halved(1, 7, "..ss\n.sls\nlsll\nllww\nlwww\nmwww")
PARTS["gazelle_fawn"] = [
    side,
    ([under], [chest], [leg, mirrored(leg, 9)], [face]),
    ([under], [nape, rump], [leg, mirrored(leg, 9)], [part(4, 9, "b\nb\nb")]),
]
GRAZES = part(10, 7, "sl......\nlsl.m...\n.llsmo..\n..mssls.\n...lldEl\n...mleel\n....llwn\n.....ww.")
four_legged("gazelle_fawn", 2.2, (0, 6), 5, grazing_head=[GRAZES], hips=True, falls=3)

# The zebra's foal: its stripes brown, all legs, a short brush of a mane.
PALETTES["zebra_foal"] = soft("zebra", b="#5b4236", B="#432f27", c="#33281f", C="#261d18", p="#5a4a44", P="#41342f", w="#e4dccb", v="#c0b39f")
tail = part(0, 6, "w\nw\nb\nb")
body = part(1, 5, ".wwb...wwb.\nbwwbwwbwwbw\nwwbwbwwbwwb\nwbbwwbwwbwv\n.vvvvvvvvv.")
head = part(8, -2, "....b.....\n...bb.w...\n..bwbwb...\n..bbwwbw..\n.bwbwbEb..\n.bbwbweew.\n.bwbwwbwpp\n.bwbw.wpPn\nbwbww..pp.\nbwbw......\nwbww......\nbww.......")
hind = part(1, 7, "bbw.\nwwbw\nbbww\n.wv.\n.bb.\n.wv.\n.wv.\n.bb.\n.wv.\n.cc.")
fore = part(8, 9, "bwb\n.wv\n.bb\n.wv\n.wv\n.bb\n.wv\n.cc")
under = part(4, 14, "V\np\nC")
side = ([far(hind, 2, -1), far(fore, 1, -1), tail], [body], [hind, fore], [head])
face = halved(0, -2, "....b\n.w..b\n.ww.b\n..bwb\n..wEw\n..wew\n..bwb\n...wb\n..ppp\n..PnP\n...pp")
chest = halved(1, 7, "..wb\n.wbw\nwbww\nbwwb\nwwbw\n.wbv")
leg = part(2, 13, "w\nb\nw\nc")
nape = halved(0, -2, "....b\n.w..b\n.ww.b\n..wwb\n..bbb\n..wwb\n...wb\n...bb\n...wb")
rump = halved(1, 6, "..wb\n.wbb\nwwwb\nwbbb\nwwwb\nbbwb\n.wvv")
PARTS["zebra_foal"] = [
    side,
    ([under], [chest], [leg, mirrored(leg, 9)], [face]),
    ([under], [nape, rump], [leg, mirrored(leg, 9)], [part(4, 8, "w\nw\nb\nb")]),
]
GRAZES = part(10, 6, "wbb.....\nbwwb....\nwbwwb.w.\n.wbwwbww\n..bwbwbw\n...wbEew\n....beeb\n....wbwp\n.....pPn\n......p.")
four_legged("zebra_foal", 2.4, (0, 7), 5, grazing_head=[GRAZES], hips=True, falls=3)

# The ibex's kid: two buds for horns.
PALETTES["ibex_kid"] = soft("ibex", s="#bd9d79", l="#a58462", m="#86684b", d="#64493a")
tail = part(-1, 4, "bb")
body = part(0, 3, ".......ss\n.ssssssss\nsslllllll\nsllllllll\nllllllllm\n.wwwwwmm.")
head = part(7, -2, "...hsh..\n.mmsss..\n..mosEl.\n..sleel.\n..slllwn\n..sllww.\n.ssll...\n.sll....\nsll.....")
hind = part(0, 5, "lll\nlll\nllm\n.lm\n.bm\n.bm\n.cc")
fore = part(6, 7, "ll\nlm\nlm\nbm\ncc")
under = part(4, 10, "D\nC")
side = ([far(hind, 2, -1), far(fore, 1, -1), tail], [body], [hind, fore], [head])
face = halved(0, -2, "...hs\nmm.ss\n.moss\n..lEl\n..lel\n..lll\n...ww\n...wn")
chest = halved(1, 5, "..ll\n.sll\nslll\nllww\nmmww")
leg = part(1, 9, "lm\nbm\ncc")
nape = halved(0, -2, "...hs\nmm.ss\n.mmss\n..msl\n...ll\n...ll")
rump = halved(1, 4, "..ss\n.ssl\nslll\nllll\nmlll\nmwww")
PARTS["ibex_kid"] = [
    side,
    ([under], [chest], [leg, mirrored(leg, 9)], [face]),
    ([under], [nape, rump], [leg, mirrored(leg, 9)], [part(4, 5, "b\nb")]),
]
GRAZES = part(8, 4, "ss......\nllss....\n.lls.mhh\n..llsmo.\n...lssss\n....llEl\n....lleel\n.....llwn\n......ww.")
four_legged("ibex_kid", 1.9, (0, 5), 4, grazing_head=[GRAZES], hips=True, falls=3)
