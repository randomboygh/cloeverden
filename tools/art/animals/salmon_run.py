"""Draws the salmon on their spawning run, the males in their dress and the females full of roe (sockeye, Atlantic and
pink salmon), into content/animals/fish/sprites/creatures/{spawning,roe}_{sockeye,atlantic,pink}.png:
python3 -I -B tools/art/animals/salmon_run.py [another folder]

A fish is drawn once from the side and once from above, as rows of letters without its outline; the frames of its tail
beating and of its leap are those drawings bent along a curved spine (bend), the outline put round them last.

Rows (creatures.yaml `views: 3`): the side (E, facing right), coming at the camera (S), going away (N): the last two seen
from above, as the camera looks down on a river. Columns: still, four of the tail beating, three of the leap (rising, at
the top, falling).
"""
import math
import os
import sys

from PIL import Image

W, H = 23, 18

# Letters: b back, B its ridge, o body, h the light stripe, l belly, g head, G the head's top, j jaw, e eye, t fins,
# T the tail's edge, s spots.
# The sockeye: red with a green head, the male humped and hook-jawed.
SIDE_SOCKEYE = [
    ".......tt.......",
    ".....tbbbb......",
    "T...bbbbbbbb....",
    "TT.bbhhhhhhGG...",
    ".Ttohooooohgeg..",
    ".ttooooooooggggg",
    "TT.oolllooojgjj.",
    "T...llllllt.jj..",
    "......t...t.....",
]
SIDE_SOCKEYE_F = [
    "................",
    ".......tt.......",
    "T.....bbbbb.....",
    "TT.bbbbbbbbGG...",
    ".Tthhhhhhhhgeg..",
    ".ttoooooooogggg.",
    "TT.oollllloojj..",
    "T....lllllt.....",
    "......t.........",
]
# The Atlantic salmon: long, spotted, its lower jaw hooked up.
SIDE_ATLANTIC = [
    ".......tt.......",
    "T....bbbbbb.....",
    "TT.bbbsbbsbGGG..",
    ".TbbsoosoobgegG.",
    ".tsoosoosooggggj",
    ".tooosllsoojjjjj",
    "TT..lllllllt.j..",
    "T.....t...t.....",
]
SIDE_ATLANTIC_F = [
    "................",
    "T......tt.......",
    "TT...bbbbbb.....",
    ".Tbbbbsbbsbbgg..",
    ".tohhhhshhhogeg.",
    ".toollllllllggj.",
    "TT...llllllj....",
    "T......t........",
]
# The pink salmon: a hump higher than its body is deep.
SIDE_PINK = [
    "......tbb.......",
    ".....bbbbb......",
    "T...bbsbbbb.....",
    "TTbbbsbbsbbGG...",
    ".Ttoohhohhogeg..",
    ".tooohoohoogggg.",
    "TT.llllllllgjjj.",
    "T...lllllt...j..",
    "......t.........",
]
SIDE_PINK_F = [
    "................",
    "................",
    "T.....btt.......",
    "TT.bbbsbbsbG....",
    ".Tbbsbbsbbbgeg..",
    ".tohhohhohhggg..",
    "TT.lllllllljj...",
    "T....t...t......",
]
# From above: the spotted Atlantic salmon, the pink one with its pink (the female's silver) flanks, and the sockeye.
TOP_SPOTS = [
    "..G..",
    ".GGG.",
    "eGgGe",
    ".gGg.",
    "tbsbt",
    ".bbs.",
    "obsbo",
    "ostbo",
    ".bsb.",
    ".sbo.",
    ".obs.",
    "..b..",
    ".TtT.",
    "TT.TT",
]
TOP_SPOTS_F = [
    "..G..",
    ".GgG.",
    "eGgGe",
    ".gGg.",
    "tbbbt",
    ".bsb.",
    ".btb.",
    ".sbs.",
    ".bbb.",
    ".bsb.",
    "..b..",
    "..b..",
    ".TtT.",
    "TT.TT",
]
TOP_PINK = [
    "..G..",
    ".GGG.",
    "eGgGe",
    ".gGg.",
    "tbsbt",
    "obBbo",
    "hbsbh",
    "obBbo",
    "hbsbh",
    ".obo.",
    ".hbh.",
    "..b..",
    ".TtT.",
    "TT.TT",
]
TOP_PINK_F = [
    "..G..",
    ".GgG.",
    "eGgGe",
    ".gGg.",
    "tbbbt",
    ".oso.",
    ".obo.",
    ".oso.",
    ".obo.",
    ".oso.",
    "..b..",
    "..b..",
    ".TtT.",
    "TT.TT",
]
TOP_SOCKEYE = [
    "..G..",
    ".GGG.",
    "eGgGe",
    ".gGg.",
    "tbBbt",
    "tbBbt",
    "obBbo",
    "obtbo",
    ".btb.",
    ".oBo.",
    ".obo.",
    "..b..",
    ".TtT.",
    "TT.TT",
]
TOP_SOCKEYE_F = [
    "..G..",
    ".GGG.",
    "eGgGe",
    ".gGg.",
    "tbbbt",
    ".bbb.",
    ".btb.",
    ".btb.",
    ".obo.",
    ".obo.",
    "..b..",
    "..b..",
    ".TtT.",
    "TT.TT",
]
# From behind as it falls away nose down, its tail up at us, and head on as it rises at the camera, its belly to us.
END_BACK = [
    "TT.TT",
    ".TtT.",
    "..b..",
    ".obo.",
    ".oBo.",
    "obtbo",
    "tbBbt",
    ".bBb.",
]
END_FRONT = [
    "..G..",
    ".GGG.",
    "eGgGe",
    ".ggg.",
    "tjjjt",
    ".lll.",
    ".olo.",
    "..o..",
]


def hexc(s):
    return tuple(int(s[i:i + 2], 16) for i in (1, 3, 5))


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def palette(body, back, belly, fin, head, jaw, outline, spot=None):
    body, back, belly, fin, head, jaw, outline = map(hexc, (body, back, belly, fin, head, jaw, outline))
    return {
        "o": body, "h": mix(body, (255, 255, 255), 0.2), "b": back, "B": mix(back, (0, 0, 0), 0.22), "l": belly,
        "t": fin, "T": mix(fin, (0, 0, 0), 0.18), "g": head, "G": mix(head, (0, 0, 0), 0.25), "j": jaw,
        "e": (16, 14, 12), "s": hexc(spot) if spot else body, "O": outline,
    }


def grid(rows):
    return {(x, y): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != "."}


def bend(rows, axis_y, heading, curve, length=1.0, sub=5):
    """The side drawing `rows` laid along an arc: `heading` degrees up at its middle, `curve` degrees it turns from tail
    to nose (over 0 arches the back), `length` its share along the way; the letters by the most of each pixel."""
    src = grid(rows)
    w = max(len(r) for r in rows)
    out = {}
    a0 = math.radians(heading)
    c = math.radians(curve)
    n = 64
    # The spine as points, from its middle both ways.
    step = w * length / n
    x = y = 0.0
    mid = n // 2
    fwd = [(0.0, 0.0, a0)]
    for i in range(1, n // 2 + 1):
        a = a0 - c * (i / n)
        x += math.cos(a) * step
        y -= math.sin(a) * step
        fwd.append((x, y, a))
    x = y = 0.0
    back = []
    for i in range(1, n // 2 + 1):
        a = a0 + c * (i / n)
        x -= math.cos(a) * step
        y += math.sin(a) * step
        back.append((x, y, a))
    pts = list(reversed(back)) + fwd
    r = 14
    for py in range(-r, r + 1):
        for px in range(-r, r + 1):
            votes = {}
            hit = 0
            for sy in range(sub):
                for sx in range(sub):
                    qx = px + (sx + 0.5) / sub - 0.5
                    qy = py + (sy + 0.5) / sub - 0.5
                    best = min(range(len(pts)), key=lambda i: (pts[i][0] - qx) ** 2 + (pts[i][1] - qy) ** 2)
                    bx, by, ba = pts[best]
                    # Across the spine, over 0 above the back; past an end, on along it.
                    dx, dy = qx - bx, qy - by
                    s = dx * math.sin(ba) + dy * math.cos(ba)
                    t = dx * math.cos(ba) - dy * math.sin(ba)
                    along = best / n * w + t / length
                    ch = src.get((math.floor(along), math.floor(axis_y + s)))
                    if ch:
                        hit += 1
                        votes[ch] = votes.get(ch, 0) + (3 if ch == "e" else 1)
            if hit * 2 >= sub * sub:
                out[(px, py)] = max(votes, key=votes.get)
    return out


def sway(rows, by):
    """The drawing from above with its tail swung `by` pixels, the end of it twice as far."""
    out = {}
    for y, r in enumerate(rows):
        k = y / (len(rows) - 1)
        d = by * 2 if k > 0.86 else by if k > 0.66 else 0
        for x, c in enumerate(r):
            if c != ".":
                out[(x + d, y)] = c
    return out


def flip(px, h):
    return {(x, h - 1 - y): c for (x, y), c in px.items()}


def place(px, cx, cy):
    """The drawing with the middle of its box at cx, cy of the frame."""
    xs = [x for x, _ in px]
    ys = [y for _, y in px]
    ox = cx - (min(xs) + max(xs)) // 2
    oy = cy - (min(ys) + max(ys)) // 2
    return {(x + ox, y + oy): c for (x, y), c in px.items()}


def tail_beat(rows, by):
    """The side drawing with its tail (the first three columns) `by` pixels up or down."""
    out = {}
    for (x, y), c in grid(rows).items():
        out[(x, y + (by if x < 2 else 0))] = c
    return out


def render(px, pal):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = {k: v for k, v in px.items() if 0 <= k[0] < W and 0 <= k[1] < H}
    for (x, y), c in px.items():
        im.putpixel((x, y), pal[c] + (255,))
    for y in range(H):
        for x in range(W):
            if (x, y) not in px and any((x + dx, y + dy) in px for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                im.putpixel((x, y), pal["O"] + (255,))
    return im


def frames(side, top):
    axis = 5.0
    e = [tail_beat(side, d) for d in (0, 0, -1, 0, 1)]
    e = [{(x + 3, y + 6): c for (x, y), c in f.items()} for f in e]
    leap = [bend(side, axis, 48, -24), bend(side, axis, 0, 58), bend(side, axis, -48, 24)]
    e += [place(f, 11, 8) for f in leap]
    n = [sway(top, d) for d in (0, 0, -1, 0, 1)]
    n = [{(x + 9, y + 2): c for (x, y), c in f.items()} for f in n]
    n += [place(sway(top, 0), 11, 8), place(squash(top, 11), 11, 8), place(grid(END_BACK), 11, 8)]
    s = [sway(top, d) for d in (0, 0, -1, 0, 1)]
    s = [{(x + 9, y + 2): c for (x, y), c in flip(f, len(top)).items()} for f in s]
    s += [place(grid(END_FRONT), 11, 8), place(flip(squash(top, 11), 11), 11, 8), place(flip(sway(top, 0), len(top)), 11, 8)]
    return [e, s, n]


def squash(rows, to):
    """The drawing from above foreshortened to `to` rows: rows of its middle left out."""
    keep = list(range(len(rows)))
    drop = [5, 9, 7, 3, 10]
    for d in drop[:len(rows) - to]:
        keep.remove(d)
    return grid([rows[i] for i in keep])


def sheet(side, top, pal):
    rows = frames(side, top)
    im = Image.new("RGBA", (W * 8, H * 3), (0, 0, 0, 0))
    for j, r in enumerate(rows):
        for i, f in enumerate(r):
            im.alpha_composite(render(f, pal), (i * W, j * H))
    return im


LOOKS = {
    "spawning_sockeye": (SIDE_SOCKEYE, TOP_SOCKEYE,
                         palette("#cf3a30", "#a3241f", "#e0685a", "#8e2a24", "#6f8a44", "#c9cfa0", "#3a1012")),
    "roe_sockeye": (SIDE_SOCKEYE_F, TOP_SOCKEYE_F,
                    palette("#c25a48", "#96392f", "#dd9480", "#8a3e34", "#7d8a58", "#cfd0ae", "#38161a")),
    "spawning_atlantic": (SIDE_ATLANTIC, TOP_SPOTS,
                          palette("#b56c38", "#7a5230", "#dd9c58", "#7c4a2a", "#8a6a38", "#e0c284", "#2c1810", "#4a1c16")),
    "roe_atlantic": (SIDE_ATLANTIC_F, TOP_SPOTS_F,
                     palette("#a08c70", "#6e6250", "#d8c8a4", "#6e5c46", "#8c7a58", "#d8cba8", "#26201a", "#3c3228")),
    "spawning_pink": (SIDE_PINK, TOP_PINK,
                      palette("#cc8796", "#6d7660", "#e8e2d2", "#808a62", "#76825e", "#dcdcc6", "#23281e", "#454c3c")),
    "roe_pink": (SIDE_PINK_F, TOP_PINK_F,
                 palette("#a9b0a0", "#707c66", "#ecead8", "#7e8a64", "#7f8a68", "#dcdcc6", "#23281e", "#4a5242")),
}

if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "../../../content/animals/fish/sprites/creatures")
    for name, (side, top, pal) in LOOKS.items():
        sheet(side, top, pal).save(os.path.join(out, name + ".png"))
