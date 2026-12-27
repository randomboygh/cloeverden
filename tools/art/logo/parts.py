"""The parts of the logo, each on its own and drawn by numbers of the configuration: the clover (the same one for the sign
and for the icon), the flower, the small leaves and vines, the wooden sign, the name."""
import base64
import io
import math
from xml.sax.saxutils import escape

from grid import Grid, grown, mix

# ---- The clover: four heart-shaped leaves on the diagonals. The shape is a rule, not a picture, so any size is drawn on
# its own pixels and none is stretched. In parts of a leaf's length: where the middles of its two lobes are, their radius.
LOBE_OUT, LOBE_SIDE, LOBE_R = 0.690, 0.215, 0.262
# Which way a leaf grows (right, down) and its length beside the others: not quite even, as a live one.
LEAVES = [(-1, -1, 1.0), (1, -1, 1.0), (-1, 1, 0.96), (1, 1, 0.96)]
LIGHT = (-0.42, -0.91)


def _leaf(sx: int, sy: int, length: float, gap: float) -> set:
    """Cells of a leaf; the clover's middle is the corner between four cells."""
    cells = set()
    reach = int(length * 1.1) + 2
    diagonal = math.sqrt(0.5)
    for i in range(reach):
        for j in range(reach):
            px, py = i + 0.5, j + 0.5
            if px < gap or py < gap:
                continue
            u, v = (px + py) * diagonal / length, (px - py) * diagonal / length
            side = 1 if v >= 0 else -1
            du, dv = u - LOBE_OUT, v - side * LOBE_SIDE
            in_lobe = math.hypot(du, dv) <= LOBE_R
            # Below the lobes the leaf narrows to the middle.
            in_wedge = u <= LOBE_OUT and abs(v) <= (LOBE_SIDE + LOBE_R) * (u / LOBE_OUT) ** 0.95
            if not (in_lobe or in_wedge):
                continue
            x = i if sx > 0 else -i - 1
            y = j if sy > 0 else -j - 1
            cells.add((x, y))
    # A nick of one cell where a lobe meets the wedge is filled.
    around = lambda x, y: sum(c in cells for c in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)))
    return cells | {(x, y) for x, y in grown(cells, 1) - cells if around(x, y) >= 3}


def clover(cfg: dict, size: int, outline: int, leaf_scale: float = 1.0) -> Grid:
    """The clover about (0, 0), its leaves `size` cells from edge to edge at a scale of 1."""
    p, look = cfg["palette"], cfg["clover"]
    out = Grid()
    if look["showStem"]:
        out.cells.update(_stem(p, size, outline).cells)
    gap = max(1.0, outline / 2)
    length = (size / 2 - outline) / 0.902 * leaf_scale * look["leafScale"]
    leaves = [_leaf(sx, sy, length * long, gap) for sx, sy, long in LEAVES]
    for cells in leaves:
        for cell in grown(cells, outline):
            out.cells[cell] = p["forestDark"]
    # Where the four leaves meet nothing shows through.
    out.rect(-outline, -outline, 2 * outline, 2 * outline, p["forestDark"])
    lit, dim = max(1, round(length * 0.17)), max(1, round(length * 0.11))
    for (sx, sy, _), cells in zip(LEAVES, leaves):
        for x, y in cells:
            # Light falls from the upper left: a band of it along the edges turned there, a thinner one of shade across.
            tone = "leaf"
            if (x + max(1, dim // 2), y + dim) not in cells:
                tone = "leafDark"
            elif look["showHighlights"] and (x - lit // 2, y - lit) not in cells:
                tone = "leafLight"
            # Towards the middle of the clover the leaves lie deeper.
            if max(abs(x + 0.5), abs(y + 0.5)) < size * 0.085:
                tone = "leafDark"
            out.put(x, y, p[tone])
        if size >= 40:
            _vein(out, cells, p, sx, sy, length)
        if look["showHighlights"] and size >= 40:
            _shine(out, cells, p, sx, sy, length)
    return out


def _vein(out: Grid, cells: set, p: dict, sx: int, sy: int, length: float) -> None:
    """The fold of a leaf, a stepped line from the middle to the notch."""
    for k in range(int(length * 0.14), int(length * 0.53)):
        x, y = (k if sx > 0 else -k - 1), (k if sy > 0 else -k - 1)
        for cell in ((x, y), (x + sx, y)):
            if cell in cells:
                out.put(*cell, p["leafDark"])


def _shine(out: Grid, cells: set, p: dict, sx: int, sy: int, length: float) -> None:
    """One small stepped glint on a leaf, near the top of its lobe that is nearer to the light."""
    u, v = LOBE_OUT * length, LOBE_SIDE * length
    lobes = [((u + side * v) * math.sqrt(0.5) * sx, (u - side * v) * math.sqrt(0.5) * sy) for side in (1, -1)]
    cx, cy = min(lobes, key=lambda c: c[1])
    x, y = round(cx + LIGHT[0] * LOBE_R * length * 0.5), round(cy + LIGHT[1] * LOBE_R * length * 0.55)
    for cell in ((x, y), (x + 1, y), (x + 2, y), (x - 1, y + 1), (x, y + 1), (x - 1, y + 2)):
        if cell in cells:
            out.put(*cell, p["sage"])


def _stem(p: dict, size: int, outline: int) -> Grid:
    """A short stem from the middle down between the lower leaves, bent to the left at its end."""
    line = Grid()
    wide = max(1, round(size / 22))
    foot = round(size * 0.57)
    for y in range(foot):
        t = y / foot
        x = -wide // 2 - round(size * 0.12 * max(0.0, t - 0.35) ** 1.5 / 0.65 ** 1.5)
        for i in range(wide):
            line.put(x + i, y, p["leafLight"] if i == 0 and wide > 2 else p["leaf"] if i < wide - 1 or wide == 1 else p["leafDark"])
    return line.outlined(outline, p["forestDark"])


# ---- The flower: o an edge, w a petal, s its shade, g the middle, d the middle's shade.
FLOWERS = {
    15: ["....ooooooo....",
         "...oowwwwwoo...",
         "...owwwwwwwo...",
         ".oooowwwwwoooo.",
         "oowwwowwwowwwoo",
         "owwwwwgggwwwwwo",
         "owwwwgggggwwwwo",
         "owwwwgggggwwwso",
         "oosswwgddwwssoo",
         ".oooowwswwoooo.",
         "..owwwwowwwwo..",
         "..owwwwowwwwo..",
         "..oowssosswoo..",
         "...ooooooooo..."],
    11: ["...ooooo...",
         "...owwwo...",
         ".ooowwwooo.",
         "owwwwwwwwwo",
         "owwwgggwwwo",
         "owwwggdwwso",
         ".oowwwwwoo.",
         ".owwwowwwo.",
         ".owssoswso.",
         ".oooo.oooo."],
    7: ["..ooo..",
        ".oowoo.",
        "oowwwoo",
        "owwgwwo",
        "oowwsoo",
        ".owoso.",
        "..o.o.."],
    5: [".owo.",
        "owwwo",
        "wwgww",
        "owwwo",
        ".owo."],
    3: [".w.",
        "wgw",
        ".w."],
}


def flower(p: dict, size: int) -> Grid:
    out = Grid()
    out.sprite(FLOWERS[size], 0, 0, {"o": p["forestDark"], "w": p["flower"], "s": mix(p["flower"], p["gold"], 0.35),
                                    "g": p["gold"], "d": mix(p["gold"], p["woodDark"], 0.35)})
    return out


# ---- The small leaf the vines and the greenery round the flowers are made of: l a leaf, h its light side, d its shade.
LEAF = ["...hhhh..",
        "..hlllld.",
        ".hllllldd",
        "hlldddld.",
        "dllllldd.",
        ".ddddd..."]


def _tones(p: dict) -> dict:
    return {"h": p["leafLight"], "l": p["leaf"], "d": p["leafDark"]}


def pair(p: dict, apart: int, outline: int = 2) -> Grid:
    """Two leaves that grow to both sides from under a flower of the width `apart`."""
    out = Grid()
    for x, flip in ((0, True), (apart, False)):
        out.sprite(LEAF, x, 0, _tones(p), flip)
    return out.outlined(outline, p["forestDark"])


def vine(p: dict, along: int, down: int, flip: bool = False, outline: int = 2) -> Grid:
    """A stalk that runs `along` a board's upper edge to its corner (0, 0) and hangs `down` its side, leaves by turns to
    both sides of it; `flip` for the left corner."""
    way = [(-along + i, round(1.6 * math.sin(i * 0.33))) for i in range(along)]
    way += [(round(1.6 * math.sin(i * 0.33)), i) for i in range(down)]
    out = Grid()
    for x, y in way:
        out.rect(x, y, 2, 2, p["leaf"])
    out = out.outlined(outline, p["forestDark"])
    for k, at in enumerate(range(2, len(way) - 2, 11)):
        x, y = way[at]
        leaf = Grid()
        above = k % 2 == 0
        if at < along:
            leaf.sprite(LEAF, x - 3, y - 6 if above else y + 2, _tones(p), above)
        else:
            leaf.sprite(LEAF, x + 1 if above else x - 8, y - 1, _tones(p), above)
        out.cells.update(leaf.outlined(outline, p["forestDark"]).cells)
    if flip:
        out.cells = {(-x - 1, y): colour for (x, y), colour in out.cells.items()}
    return out


# ---- The wooden sign.
def _board(w: int, h: int, cut: tuple) -> set:
    """A board whose corners go in by steps: `cut` cells off each of the first rows."""
    out = set()
    for y in range(h):
        k = min(y, h - 1 - y)
        off = cut[k] if k < len(cut) else 0
        out |= {(x, y) for x in range(off, w - off)}
    return out


def sign_shadow(cfg: dict) -> Grid:
    s = cfg["woodenSign"]
    out = Grid()
    for x, y in _board(s["width"], s["height"], (4, 2, 1, 1)):
        out.put(x, y + s["shadowOffset"], cfg["palette"]["forestDark"])
    return out


def sign(cfg: dict) -> Grid:
    s, p = cfg["woodenSign"], cfg["palette"]
    w, h, edge = s["width"], s["height"], s["outlineWidth"]
    out = Grid()
    out.cells = dict.fromkeys(_board(w, h, (4, 2, 1, 1)), p["woodDark"])
    seam = h // 2 + 3
    inner = {(x + edge, y + edge) for x, y in _board(w - 2 * edge, h - 2 * edge, (2, 1))}
    bottom = h - edge - 1
    dim, lit = mix(p["wood"], p["woodDark"], 0.45), mix(p["wood"], p["woodLight"], 0.45)
    for x, y in inner:
        out.put(x, y, p["woodLight"] if y < edge + 2 else dim if y > bottom - 3 else p["wood"])
    for cell in _grain(w, h, edge, s["textureDensity"], dim, lit, p["woodLight"]):
        if cell[:2] in inner:
            out.put(*cell)
    # Two planks: the seam between them, its lit lower lip, and a nail in each end of each.
    for x in range(w):
        if (x, seam) in inner:
            out.put(x, seam, p["woodDark"])
            out.put(x, seam + 1, lit)
    for x in (7, w - 9):
        for y in (9, seam + (h - seam) // 2 - 1):
            out.rect(x, y, 2, 2, p["woodDark"])
            out.put(x, y, p["woodLight"])
    return out


# Marks of the grain: where along the board (parts of its width), the row (parts of its height), length, tone. The first of
# them stay when textureDensity is under 1.
GRAIN = [(0.10, 0.20, 34, "lit"), (0.80, 0.78, 38, "dim"), (0.46, 0.13, 46, "dim"), (0.30, 0.84, 40, "lit"),
         (0.90, 0.30, 22, "lit"), (0.03, 0.62, 20, "dim"), (0.62, 0.86, 26, "dim"), (0.70, 0.16, 30, "lit"),
         (0.93, 0.58, 14, "dim"), (0.13, 0.80, 24, "dim"), (0.28, 0.18, 18, "dim"), (0.50, 0.82, 16, "lit"),
         (0.02, 0.36, 12, "lit"), (0.955, 0.44, 9, "lit")]


def _grain(w: int, h: int, edge: int, density: float, dim: str, lit: str, light: str) -> list:
    out = []
    for ax, ay, long, tone in GRAIN[:round(len(GRAIN) * min(density, 1.0))]:
        x, y, colour = round(ax * w), round(ay * h), dim if tone == "dim" else lit
        # A long mark and a shorter one stepped off its end: a block, not a scratch.
        out += [(x + i, y, colour) for i in range(long)]
        out += [(x + long // 3 + i, y + 1, colour) for i in range(long // 2)]
    return out


# ---- The name: live text in the pixel font, once in <defs> and shown by <use> as its shadow, edge, lower shade and face.
def _measure(name: str, font_file: str) -> list:
    """For each letter: advance; and of the whole name the empty part of its first and last cells, in parts of the size."""
    from fontTools.ttLib import TTFont
    font = TTFont(font_file)
    em, glyphs, names = font["head"].unitsPerEm, font["glyf"], font.getBestCmap()
    lost = [c for c in name if ord(c) not in names]
    if lost:
        raise SystemExit("the font has no letters: %s" % " ".join(lost))
    got = [(names[ord(c)], font["hmtx"][names[ord(c)]]) for c in name]
    width = sum(m[0] for _, m in got) / em
    left = glyphs[got[0][0]].xMin / em
    last = glyphs[got[-1][0]]
    right = (got[-1][1][0] - last.xMax) / em
    top, base = max(glyphs[g].yMax for g, _ in got if hasattr(glyphs[g], "yMax")) / em, min(
        glyphs[g].yMin for g, _ in got if hasattr(glyphs[g], "yMin")) / em
    return [width, left, right, top, base]


def sign_width(cfg: dict, font_file: str) -> int:
    """The board's width: `width`, or more where the name would need letters smaller than `minFontSize`."""
    s, t = cfg["woodenSign"], cfg["typography"]
    width, left, right, _, _ = _measure(cfg["brandName"], font_file)
    ink = round((width - left - right) * t["minFontSize"]) + t["letterSpacing"] * (len(cfg["brandName"]) - 1)
    return max(s["width"], ink + 2 * s["padding"])


def fit(cfg: dict, font_file: str, room: int, tall: int) -> dict:
    """The largest size on the font's own pixels, up to `fontSize`, at which the name fits; letters are never stretched.
    Before a size is given up, its letters go a little closer."""
    t, name = cfg["typography"], cfg["brandName"]
    width, left, right, top, base = _measure(name, font_file)
    step = t["fontGrid"]
    for size in range(t["fontSize"] // step * step, 0, -step):
        if (top - base) * size > tall:
            continue
        for closer in range(0, size // step):
            spacing = t["letterSpacing"] - closer
            ink = round((width - left - right) * size) + spacing * (len(name) - 1)
            if ink <= room and closer <= max(0, size // step - t["outlineWidth"] + 1):
                return {"size": size, "spacing": spacing, "ink": ink, "left": round(left * size),
                        "top": round(top * size), "base": round(base * size)}
    raise SystemExit("«%s» does not fit the sign even in the smallest letters" % name)


def font_css(cfg: dict, font_file: str) -> str:
    """The font inside the SVG, so the file shows the same anywhere: its Latin, Cyrillic, digits and signs."""
    from fontTools import subset
    options = subset.Options(flavor="woff2", layout_features=["*"])
    font = subset.load_font(font_file, options)
    cut = subset.Subsetter(options)
    cut.populate(unicodes=list(range(0x20, 0x180)) + list(range(0x400, 0x460)))
    cut.subset(font)
    data = io.BytesIO()
    font.flavor = "woff2"
    font.save(data)
    return "@font-face{font-family:'%s';src:url(data:font/woff2;base64,%s) format('woff2')}" % (
        cfg["typography"]["fontFamily"], base64.b64encode(data.getvalue()).decode())


def typography(cfg: dict, font_file: str, box: tuple) -> tuple:
    """(what goes into <defs>, the <g> of the name) for a name inside `box` (x, y, width, height)."""
    t, p = cfg["typography"], cfg["palette"]
    x, y, w, h = box
    edge = t["outlineWidth"]
    f = fit(cfg, font_file, w, h - 2 * edge)
    at = {"left": x, "center": x + (w - f["ink"]) // 2, "right": x + w - f["ink"]}[t["align"]] - f["left"]
    tall = f["top"] - f["base"]
    head = {"top": y + edge, "center": y + (h - tall) // 2, "bottom": y + h - edge - tall}[t["verticalAlign"]]
    base = head + f["top"]
    # The lower edge of every stroke is in the shade colour, a part of the font's pixel deep.
    deep = max(1, f["size"] // t["fontGrid"] // 2)
    family = "'%s', %s" % (t["fontFamily"], t["fallback"])
    defs = "\n".join([
        f'<text id="brand-name" x="{at}" y="{base}" font-family="{escape(family)}" font-size="{f["size"]}"'
        f' letter-spacing="{f["spacing"]}" xml:space="preserve">{escape(cfg["brandName"])}</text>',
        '<clipPath id="brand-name-face"><use href="#brand-name"/></clipPath>'])
    stroke = f'stroke-width="{2 * edge}" stroke-linejoin="miter" stroke-miterlimit="4"'
    off = t["shadowOffset"]
    body = [
        '<g id="logo-text">',
        f'  <use id="text-shadow" href="#brand-name" x="{off}" y="{off}" fill="{p[t["shadow"]]}" stroke="{p[t["shadow"]]}" {stroke}/>',
        f'  <use id="text-outline" href="#brand-name" fill="{p[t["outline"]]}" stroke="{p[t["outline"]]}" {stroke}/>',
        f'  <use id="text-shade" href="#brand-name" fill="{p[t["shade"]]}"/>',
        f'  <g clip-path="url(#brand-name-face)"><use id="text-face" href="#brand-name" y="-{deep}" fill="{p[t["color"]]}"/></g>',
        '</g>']
    return defs, "\n".join(body)
