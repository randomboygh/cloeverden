"""The kit and the coats of the horse (horse_side.py, horse_front.py, horse_back.py, foal.py), over the cow's (cattle.py): the
same letters and parts on a larger canvas, the legs bent by where the hip and the hoof are. Besides cattle's letters: x y the
ears, H G a hoof and one of the far side, A a B b d the saddle, its cloth and stirrups, R the bridle, K N o Q O the packs.
"""

import math

import cattle
from cattle import Part, coat, lay, outlined, rows  # noqa: F401

cattle.W, cattle.H, cattle.OX, cattle.OY = 90, 64, 30, 34
# The row of the canvas the hooves of the near side stand on.
GROUND = cattle.OY + 19


def shut(p):
    """The head `p` with its eyes shut."""
    return Part(
        p.x, p.y, [r.replace("Ee", "CC").replace("eE", "CC").replace("ee", "kk") for r in p.rows], p.spots, p.at
    )


def raster(cells, a, b, w, letters):
    """A segment w cells thick from a to b (centres), letters: main, its right/low edge."""
    n = max(1, round(max(abs(b[0] - a[0]), abs(b[1] - a[1])) * 3))
    steep = abs(b[1] - a[1]) >= abs(b[0] - a[0]) * 0.8
    for i in range(n + 1):
        t = i / n
        x = a[0] + (b[0] - a[0]) * t
        y = a[1] + (b[1] - a[1]) * t
        ww = w[0] + (w[1] - w[0]) * t if isinstance(w, tuple) else w
        ww = max(1, round(ww))
        if steep:
            x0 = math.floor(x - ww / 2 + 0.5)
            for k in range(ww):
                cells[x0 + k, round(y)] = letters[1] if k == ww - 1 and ww > 1 else letters[0]
        else:
            y0 = math.floor(y - ww / 2 + 0.5)
            for k in range(ww):
                cells[round(x), y0 + k] = letters[1] if k == ww - 1 and ww > 1 else letters[0]


def joint(h, f, l1, l2, bend):
    dx, dy = f[0] - h[0], f[1] - h[1]
    d = math.hypot(dx, dy)
    if d >= l1 + l2 - 0.01:
        k = l1 / (l1 + l2)
        return (h[0] + dx * k, h[1] + dy * k)
    a = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
    q = math.sqrt(max(0, l1 * l1 - a * a))
    mx, my = h[0] + dx * a / d, h[1] + dy * a / d
    return (mx + bend * q * dy / d, my - bend * q * dx / d)


def part(cells, far=False, spots=""):
    if not cells:
        return Part(0, 0, "")
    x0 = min(x for x, _ in cells)
    y0 = min(y for _, y in cells)
    x1 = max(x for x, _ in cells)
    y1 = max(y for _, y in cells)
    p = Part(
        x0, y0, ["".join(cells.get((x, y), ".") for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1)], spots, (x0, y0)
    )
    return p.shaded() if far else p


def leg(kind, hip, hoof, far=False, curl=0):
    """hoof: (x of its middle, row of its sole); curl: 0 flat, 1 tipped back (lifted), -1 toe forward."""
    c = {}
    fore = kind == "fore"
    ank = (hoof[0], hoof[1] - 1)
    j = joint(hip, ank, *((4.4, 4.6, 1) if fore else (4.6, 4.9, -1)))
    raster(c, hip, j, (4, 2.4) if fore else (6, 2.6), "23")
    raster(c, j, ank, 2, "Ll")
    hx, hy = round(ank[0]), hoof[1]
    if curl == 0:
        pts = [(-1, 0), (0, 0), (1, 0)]
    elif curl == 1:
        pts = [(-1, -1), (-2, -1), (-1, 0), (-2, 0)]
    else:
        pts = [(1, -1), (1, 0), (2, 0), (2, -1)]
    for a, b in pts:
        c[hx + a, hy + b] = "H"
    return part(c, far, kind)


def frame(far, body, near, head, x=0, y=0):
    """cattle.frame, but the edge of a near leg goes only over what is seen of the far ones."""
    cv = [[(".", None)] * cattle.W for _ in range(cattle.H)]
    beh = set()
    for p in far:
        beh |= lay(cv, p.moved(x, y))
    for p in body:
        beh -= lay(cv, p.moved(x, y))
    for p in near:
        lay(cv, p.moved(x, y), beh)
    for p in head:
        lay(cv, p.moved(x, y))
    return outlined(cv)


def horse_coat(body, mane, low, face=None, blaze=None, muzzle=None, **m):
    face = face or body[:3]
    blaze = blaze or face
    mz = dict(zip("pPqrn", muzzle or [low[0], low[0], low[1], low[1], "#120d10"]))
    d = coat(body, body, face, blaze, low, mane + [mane[-1]], mane, mz, **m)
    d.update({"x": face[1], "y": "#c98d7a", "H": "#3c333a", "G": "#262026"})
    d.update(GEAR)
    return d


GEAR = {
    "A": "#a8623a",
    "a": "#7a4227",
    "B": "#b8483f",
    "b": "#e0b860",
    "d": "#4a2a1c",
    "R": "#5a3020",
    "K": "#b08a56",
    "N": "#8a683c",
    "o": "#5d4226",
    "Q": "#7f9a6a",
    "O": "#5c764c",
}
WHITE = ["#f4efe6", "#ddd6cb", "#b3aca8", "#8a8488"]
BAY = ["#a4603a", "#8a4a2e", "#6a3624", "#4a271c"]
BLK = ["#33262a", "#241b1f", "#1a1418"]
CH = ["#cf8145", "#b5673a", "#8f4c2c", "#683522"]
CR = ["#4d4954", "#3b3742", "#2b2831", "#201d25"]
DUN = ["#d9b98a", "#c4a072", "#9c7c56", "#74593f"]
GR = ["#c6c5cb", "#a9a8b1", "#85848f", "#66656f"]
COATS = {
    "wild": horse_coat(
        DUN,
        ["#4a382e", "#352822"],
        ["#5a463a", "#46362e", "#332822"],
        muzzle=["#ece0c6", "#ece0c6", "#d0bf9f", "#a08a70", "#2a1f1e"],
    ),
    "bay": horse_coat(
        BAY,
        BLK[:2],
        BLK,
        blaze=[BAY[0], BAY[1], BAY[2]],
        muzzle=["#5a3a30", "#6a463a", "#46302a", "#33221f", "#120d10"],
    ),
    "chestnut": horse_coat(
        CH,
        ["#efc98e", "#cc9c60"],
        WHITE[:3],
        blaze=WHITE[:3],
        muzzle=["#e3b49e", "#e3b49e", "#c48f7c", "#9a6a5c", "#4a2c2a"],
    ),
    "black": horse_coat(
        CR, ["#26232b", "#19171d"], CR[1:], blaze=CR[:3], muzzle=["#5d5864", "#6d6874", "#45414b", "#332f38", "#0f0d11"]
    ),
    "grey": horse_coat(
        GR,
        ["#f2f0f0", "#cfccd2"],
        ["#8a8993", "#706f79", "#565560"],
        muzzle=["#7a7680", "#8a8690", "#64606a", "#4c4952", "#1a181c"],
    ),
}

PATCHY = dict(COATS["chestnut"])
PATCHY.update(dict(zip("1234", WHITE)), s=WHITE[0], **dict(zip("abcd", CH)))
PATCHY.update({"t": "#5a3426", "T": "#43261c"})
COATS["pinto"] = PATCHY
SPOTS = {
    "pinto": {
        "side": rows("""
....######........######
...########.......######
..#########......#######
.#########......########
##########.....#########
#########......########.
#######.........######..
#####............####...
####....###.............
###.....####............
"""),
        "front": rows("""
######.....
#####......
####.......
###......##
#.......###
........###
.........##
"""),
        "back": rows("""
.#######.....
########.....
########.....
#######....##
#####.....###
###.......###
#..........##
"""),
    }
}
