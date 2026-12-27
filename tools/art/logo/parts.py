"""The parts of the logo, each on its own and drawn by numbers of the configuration: the clover (the same one for the sign
and for the icon), the flower, the small leaves, the wooden sign, the name."""
import base64
import io
import math
import random
from xml.sax.saxutils import escape

from grid import Grid, grown

# ---- The clover: four heart-shaped leaves on the diagonals. The shape is a rule, not a picture, so any size and any turn is
# drawn on its own pixels and none is stretched. In parts of a leaf's length: where the middles of its two lobes are, their
# radius; REACH is how far a leaf then goes to the side.
LOBE_OUT, LOBE_SIDE, LOBE_R, REACH = 0.66, 0.25, 0.30, 0.943
# Where each leaf points, in degrees from the right by the clock; the first two are the upper ones.
LEAVES = [225, 315, 135, 45]


def _leaf(angle: float, length: float, gap: float) -> set:
    """Cells of a leaf about the clover's middle, which is the corner between four cells."""
    out, reach = set(), int(length * 1.1) + 2
    ax, ay = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    for x in range(-reach, reach):
        for y in range(-reach, reach):
            px, py = x + 0.5, y + 0.5
            u, v = px * ax + py * ay, abs(py * ax - px * ay)
            # The gap between two leaves is even all along: it is measured across the line between them.
            if (u - v) * math.sqrt(0.5) < gap - 0.01:
                continue
            u, v = u / length, v / length
            in_lobe = math.hypot(u - LOBE_OUT, v - LOBE_SIDE) <= LOBE_R
            if in_lobe or 0 < u <= LOBE_OUT and v <= (LOBE_SIDE + LOBE_R) * (u / LOBE_OUT) ** 0.8:
                out.add((x, y))
    around = lambda x, y: sum(c in out for c in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)))
    # A nick of one cell where a lobe meets the wedge is filled, a cell that sticks out alone is dropped.
    out |= {(x, y) for x, y in grown(out, 1) - out if around(x, y) >= 3}
    return {c for c in out if around(*c) >= 2}


def clover(cfg: dict, size: int, outline: int, turn: float = 0, leaf_scale: float = 1.0) -> Grid:
    """The clover about (0, 0), its leaves `size` cells from edge to edge at a scale of 1, turned against the clock."""
    p, look = cfg["palette"], cfg["clover"]
    stem = _stem(p, size, outline, turn) if look["showStem"] else Grid()
    out = Grid()
    out.cells.update(stem.cells)
    length = size / 2 / REACH * leaf_scale * look["leafScale"]
    leaves = [(angle - turn, _leaf(angle - turn, length, 1.0)) for angle in LEAVES]
    for _, cells in leaves:
        for cell in grown(cells, outline):
            out.cells[cell] = p["ink"]
    # The stem's foot lies over the leaves' edge, so it is seen to come out from under them.
    out.cells.update({c: tone for c, tone in stem.cells.items() if c[1] >= size * 0.44 and tone != p["ink"]})
    for angle, cells in leaves:
        _paint(out, cells, p, angle, length, look["showHighlights"])
    # The knot the leaves grow from; the smallest clover is all leaves.
    out.rect(-1, -1, 2, 2, p["leaf" if size >= 16 else "ink"])
    return out


def _paint(out: Grid, cells: set, p: dict, angle: float, length: float, lit: bool) -> None:
    ax, ay = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    # Light comes from above and the left and catches the outer edge of a leaf: two bands go in from there by steps.
    gx, gy = ax * 0.75 - 0.35, ay * 0.55 - 0.8
    norm = math.hypot(gx, gy) or 1
    gx, gy = gx / norm, gy / norm
    past = lambda x, y, far: (round(x + gx * far), round(y + gy * far)) not in cells
    rim, band, foot = max(1.0, length * 0.11), max(1.6, length * 0.26), max(1.0, length * 0.1)
    for x, y in cells:
        tone = "leaf"
        if lit and past(x, y, rim):
            tone = "leafRim"
        elif lit and past(x, y, band):
            tone = "leafLight"
        elif past(x, y, -foot) or math.hypot(x + 0.5, y + 0.5) < length * 0.3:
            tone = "leafDark"
        out.put(x, y, p[tone])
    if length < 9:
        return
    # The fold of a leaf: blocks that step from the middle to the notch.
    wide = max(1, round(length / 13))
    for k in range(int(length * 0.12), int(length * 0.62)):
        x, y = math.floor(ax * k / wide) * wide, math.floor(ay * k / wide) * wide
        for cell in ((x + i, y + j) for i in range(wide) for j in range(wide)):
            if cell in cells:
                out.put(*cell, p["leafDeep"])


def _stem(p: dict, size: int, outline: int, turn: float) -> Grid:
    """A short stem from the middle down between the lower leaves, its end bent to the left; a turned clover's goes the
    other way, on to the flower beside it."""
    line = Grid()
    wide, foot = max(1, round(size / 13)), round(size * 0.66)
    for y in range(round(size * 0.1), foot):
        t = y / foot
        bend = size * 0.13 * max(0.0, t - 0.6) / 0.4
        x = round(-wide / 2 - bend if not turn else -wide / 2 + math.tan(math.radians(turn)) * y * 1.35)
        for i in range(wide):
            line.put(x + i, y, p["leafLight"] if i == 0 and wide > 1 else p["leaf"] if i < 2 else p["leafDark"])
    return line.outlined(outline, p["ink"])


# ---- The flower by the size of its picture: w a petal, s its shade, g the middle, i its glint. The edge is put round it.
FLOWERS = {
    13: ["....wwwww....",
         "....wwwww....",
         "....wwwww....",
         "wwwwwwwwwwwww",
         "wwwwggggwwwww",
         "wwwwgiigwwwww",
         "wwwwgiggwwwww",
         "swwwggggwwwws",
         "...wwwwwww...",
         "..wwwwswwww..",
         "..wwww.wwww..",
         "..swws.swws.."],
    7: ["..www..",
        "..www..",
        "wwgigww",
        "wwgggww",
        ".wwwww.",
        ".ww.ww."],
    3: [".w.",
        "wgw",
        ".w."],
}


def flower(p: dict, size: int, outline: int) -> Grid:
    out = Grid()
    out.sprite(FLOWERS[size], 0, 0, {"w": p["flower"], "s": p["flowerShade"], "g": p["core"], "i": p["coreLight"]})
    return out.outlined(outline, p["ink"])


# ---- The small leaves: r a lit rim, h the light side, l a leaf, d its shade, v the fold.
LEAF = {
    "up": ["......rrrrrr",
           "......rhhhhh",
           "...rrrhhhlll",
           "...rhhhhlld.",
           "rrrhhhlldll.",
           "rhhhllddlll.",
           "hhhlldvllld.",
           "hhlldvlll...",
           "hlldvllld...",
           "lldvld......",
           "ddvd........",
           "dvv........."],
    "side": ["......rrrrr...",
             "...rrrhhhhh...",
             "..hhhhhhllll..",
             "ddlllllllhhhrr",
             "vvvdddddlllhhh",
             "..dllllldddlll",
             "....dlllllld..",
             "......dllld..."],
    "flat": ["...rrrrr....",
             "...rhhhhh...",
             "rrrhhhlllhhh",
             "rhhhlldllhhl",
             "hhlldvllll..",
             "hldvvlll....",
             "dvvdd......."],
    "small": ["...rrrh.",
              ".rrhhhl.",
              "rhhlldvv",
              "hlldvd..",
              "lddd...."],
    "bud": ["rhh.",
            "hhll",
            "ldd."],
}


def leaf(p: dict, kind: str, outline: int, flip: bool = False) -> Grid:
    out = Grid()
    out.sprite(LEAF[kind], 0, 0, {"r": p["leafRim"], "h": p["leafLight"], "l": p["leaf"], "d": p["leafDark"], "v": p["leafDeep"]}, flip)
    return out.outlined(outline, p["ink"])


# ---- The wooden sign.
SEED = 11


def sign(cfg: dict) -> Grid:
    """A board with a lit upper edge, bricks of grain, a lower rail and a nailed corner that stands up."""
    s, p = cfg["woodenSign"], cfg["palette"]
    w, h = s["width"], s["height"]
    out = Grid()
    out.rect(0, 0, w, h, p["wood"])
    dice = random.Random(SEED)
    # The grain: blocks two cells high, most of them at the ends, where the name does not cover them.
    for y in range(4, h - 5, 2):
        x = -dice.randrange(6)
        while x < w:
            long, roll = dice.randrange(4, 11), dice.random()
            many = s["textureDensity"] * (0.55 if x < 14 or x > w - s["paddingRight"] - 4 else 0.08)
            if roll < many:
                out.rect(x, y, long, 2, p["woodDark" if roll < many * 0.6 else "woodLight"])
            x += long + dice.randrange(5)
    for cell in [c for c in out.cells if not (0 <= c[0] < w)]:
        del out.cells[cell]
    out.rect(0, 0, w, 2, p["woodEdge"])
    out.rect(0, 2, w, 2, p["woodLight"])
    # The lower rail: a line of shade, a lit lip, the board's foot.
    out.rect(0, h - 6, w, 1, p["woodDeep"])
    out.rect(0, h - 5, w, 2, p["woodLight"])
    out.rect(0, h - 3, w, 3, p["woodDark"])
    # The right end in the shade, chipped by steps.
    out.rect(w - 2, 4, 2, h - 4, p["woodDark"])
    out.rect(w - 1, 15, 1, 12, p["woodDeep"])
    for y in range(h // 2 + 5, h):
        for x in range(w - 1 - (y > h - 9), w):
            out.cells.pop((x, y), None)
    # The left end broken off by steps.
    for y, off in ((0, 7), (1, 7), (2, 6), (3, 6)):
        for x in range(off):
            out.cells.pop((x, y), None)
    # The corner with the nail.
    out.rect(w - 11, -3, 8, 3, p["woodLight"])
    out.rect(w - 11, -3, 8, 1, p["woodEdge"])
    out.rect(w - 11, 0, 8, 2, p["wood"])
    out.rect(w - 10, 4, 6, 5, p["woodDeep"])
    out.rect(w - 9, 3, 4, 7, p["woodDeep"])
    out.rect(w - 9, 4, 4, 4, p["woodLight"])
    out.rect(w - 8, 4, 3, 2, p["woodEdge"])
    return out.outlined(s["outlineWidth"], p["ink"])


# ---- The name: live text, once in <defs> and shown by <use> as its shadow, its edge and the bands of its face.
def _font(cfg: dict, root: str) -> dict:
    """The first font of the list that has every letter of the name, with the name's measures in parts of the size."""
    from fontTools.ttLib import TTFont
    name = cfg["brandName"]
    for one in cfg["typography"]["fonts"]:
        font = TTFont("%s/%s" % (root, one["file"]))
        em, glyphs, names = font["head"].unitsPerEm, font["glyf"], font.getBestCmap()
        if any(ord(c) not in names for c in name):
            continue
        got = [(glyphs[names[ord(c)]], font["hmtx"][names[ord(c)]][0]) for c in name]
        drawn = [g for g, _ in got if g.numberOfContours]
        return dict(one, path="%s/%s" % (root, one["file"]), width=sum(a for _, a in got) / em, left=got[0][0].xMin / em,
                    right=(got[-1][1] - got[-1][0].xMax) / em, top=max(g.yMax for g in drawn) / em, base=min(g.yMin for g in drawn) / em)
    raise SystemExit("no font of the list has every letter of «%s»" % name)


def _ink(cfg: dict, font: dict, size: int) -> int:
    return round((font["width"] - font["left"] - font["right"]) * size) + cfg["typography"]["letterSpacing"] * (len(cfg["brandName"]) - 1)


def sign_width(cfg: dict, root: str) -> int:
    """The board's width: `width`, or more where the name would need letters smaller than `minFontSize`."""
    s, font = cfg["woodenSign"], _font(cfg, root)
    least = -(-cfg["typography"]["minFontSize"] // font["grid"]) * font["grid"]
    return max(s["width"], _ink(cfg, font, least) + s["paddingLeft"] + s["paddingRight"])


def _font_css(font: dict) -> str:
    """The font inside the SVG, so the file shows the same anywhere: its Latin, Cyrillic, digits and signs."""
    from fontTools import subset
    options = subset.Options(flavor="woff2", layout_features=["*"])
    cut = subset.Subsetter(options)
    cut.populate(unicodes=list(range(0x20, 0x180)) + list(range(0x400, 0x460)))
    loaded = subset.load_font(font["path"], options)
    cut.subset(loaded)
    data = io.BytesIO()
    loaded.flavor = "woff2"
    loaded.save(data)
    return "@font-face{font-family:'%s';src:url(data:font/woff2;base64,%s) format('woff2')}" % (
        font["family"], base64.b64encode(data.getvalue()).decode())


def typography(cfg: dict, root: str, box: tuple) -> tuple:
    """(what goes into <defs>, the <g> of the name) for a name inside `box` (x, y, width, height): the largest size on the
    font's own cells that fits; letters are never stretched."""
    t, p, font = cfg["typography"], cfg["palette"], _font(cfg, root)
    x, y, w, h = box
    sizes = [n for n in range(font["grid"], t["fontSize"] + 1, font["grid"])
             if _ink(cfg, font, n) <= w and (font["top"] - font["base"]) * n <= h]
    if not sizes:
        raise SystemExit("«%s» does not fit the sign" % cfg["brandName"])
    size = sizes[-1]
    ink, tall = _ink(cfg, font, size), round((font["top"] - font["base"]) * size)
    at = {"left": x, "center": x + (w - ink) // 2, "right": x + w - ink}[t["align"]] - round(font["left"] * size)
    head = {"top": y, "center": y + (h - tall) // 2, "bottom": y + h - tall}[t["verticalAlign"]]
    base = head + round(font["top"] * size)
    family = "'%s', %s" % (font["family"], t["fallback"])
    defs = [f"<style>{_font_css(font)}</style>",
            f'<text id="brand-name" x="{at}" y="{base}" font-family="{escape(family)}" font-size="{size}"'
            f' letter-spacing="{t["letterSpacing"]}" xml:space="preserve">{escape(cfg["brandName"])}</text>']
    # An edge with stepped corners: the letters with a square edge a cell thinner, moved a cell each way.
    edge = t["outlineWidth"]
    around = f'stroke-width="{2 * (edge - 1)}" stroke-linejoin="miter" stroke-miterlimit="4"'
    steps = ((1, 0), (-1, 0), (0, 1), (0, -1)) if edge > 0 else ()
    lines = ['<g id="logo-text">']
    for name, colour, off in (("text-shadow", p[t["shadow"]], t["shadowOffset"]), ("text-outline", p[t["outline"]], 0)):
        if name == "text-outline" or off:
            lines.append(f'  <g id="{name}" fill="{colour}" stroke="{colour}" {around}>' + "".join(
                f'<use href="#brand-name" x="{i}" y="{j + off}"/>' for i, j in steps) + "</g>")
    # The face: a band of colour after another down the letters, with hard borders.
    cap = round(font["top"] * size)
    tops = [y - 9] + [base - cap + round(cap * part) for part in t["steps"]] + [y + h + 9]
    lines.append('  <g id="text-face">')
    for k, colour in enumerate(t["colors"]):
        defs.append(f'<clipPath id="band-{k + 1}"><rect x="{x - 9}" y="{tops[k]}" width="{w + 18}" height="{tops[k + 1] - tops[k]}"/></clipPath>')
        lines.append(f'    <g clip-path="url(#band-{k + 1})"><use href="#brand-name" fill="{p[colour]}"/></g>')
    return "\n".join(defs), "\n".join(lines + ["  </g>", "</g>"])
