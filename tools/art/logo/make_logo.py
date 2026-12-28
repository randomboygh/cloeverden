"""Draws the game's logo and icon out of config.json: SVG first, every PNG from the SVG.

    pip install resvg_py fonttools brotli pillow
    python3 tools/art/logo/make_logo.py                 # the game's own: logo.svg, icon.svg beside this file, assets/ui/logo*.png
    python3 tools/art/logo/make_logo.py <folder> [--config file.json] [--set brandName="MY GAME"] [--set clover.size=53]

The splash, the programs' icons, the link's card (tools/art/make_splash.py, tools/art/make_icon.py) and the videos' end card
(tools/promo) take the logo from here too: `picture`, `icon_picture`.

README.md beside this file tells what each number does."""
import argparse
import copy
import io
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)

from PIL import Image  # noqa: E402
import resvg_py  # noqa: E402
import parts  # noqa: E402

# The clover on the icon of a side of so many cells: how wide its leaves are, its edge, the flower's size and place, the middle.
ICONS = {
    32: {"clover": 24, "outline": 2, "flower": (7, 21, 19), "middle": (16, 14)},
    48: {"clover": 37, "outline": 2, "flower": (13, 31, 28), "middle": (24, 21)},
    24: {"clover": 18, "outline": 1, "flower": (3, 17, 15), "middle": (12, 10)},
    16: {"clover": 12, "outline": 1, "flower": (3, 11, 10), "middle": (8, 7)},
}
# The size of a PNG -> the cells of the icon it is drawn on: the small ones have pixels of their own.
ICON_SIZES = {16: 16, 24: 24, 32: 32, 48: 48, 64: 32, 128: 32, 256: 32, 512: 32}

# The room round the letters' light.
GLOW_PAD = 16
PLACES = "src/client/ui/menu/logo_places.gd"
PLACES_TEXT = """extends RefCounted
## Where the parts of the main menu's logo (assets/ui/logo.png) are, in its own pixels. Written by
## tools/art/logo/make_logo.py together with the picture, never by hand.

const SIZE := Vector2(%d, %d)
## The board, on which the sparrow walks and whose end wears the New Year hat.
const BOARD := Rect2(%d, %d, %d, %d)
## The letters, over which the glint goes.
const LETTERS := Rect2(%d, %d, %d, %d)
## The room round the logo in assets/ui/logo_glow.png, the letters' light.
const GLOW_PAD := %d
"""

VARIATIONS = {
    "logo": {},
    "logo-no-flowers": {"decorations.showFlowers": False},
    "logo-no-clover": {"clover.enabled": False},
    "logo-plain-board": {"woodenSign.textureDensity": 0},
}


def document(w: int, h: int, title: str, defs: str, body: list) -> str:
    head = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" shape-rendering="crispEdges">'
    return "\n".join([head, f"<title>{parts.escape(title)}</title>"] + ([f"<defs>\n{defs}\n</defs>"] if defs else []) + body
                     + ["</svg>", ""])


def logo(cfg: dict, letters: bool = False) -> str:
    """The sign with the name, the clover over its left end, the flowers and leaves at both ends. Everything is placed from
    the board's corner (0, 0); the picture's sides are found at the end. `letters`: the name's face alone, in its place."""
    cfg = changed(cfg, {"woodenSign.width": parts.sign_width(cfg, ROOT)})
    s, c, d, p = cfg["woodenSign"], cfg["clover"], cfg["decorations"], cfg["palette"]
    layers = []
    if s["enabled"]:
        layers.append(("wooden-sign", parts.sign(cfg), 0, 0))
    greens, flowers = decorations(cfg)
    layers += greens
    if c["enabled"]:
        # The board's end lies `overlap` cells under the clover, whose middle is a little over the board's.
        middle = c["overlap"] - c["size"] // 2, s["height"] // 2 - 5
        layers.append(("clover", parts.clover(cfg, c["size"], c["outlineWidth"], c["turn"]), *middle))
    layers += flowers
    cells = [(x + i, y + j) for _, part, x, y in layers for i, j in part.cells]
    left, top = min(x for x, _ in cells) - 1, min(y for _, y in cells) - 1
    w, h = max(x for x, _ in cells) + 2 - left, max(y for _, y in cells) + 2 - top
    defs, name = parts.typography(cfg, ROOT, (s["paddingLeft"] - left, 5 - top, s["width"] - s["paddingLeft"] - s["paddingRight"],
                                              s["height"] - 12))
    if letters:
        return document(w, h, cfg["brandName"], defs, [name[name.index('  <g id="text-face">'):].removesuffix("</g>")])
    body = {name: [] for name in ("sign", "decorations", "clover", "flowers")}
    for title, part, x, y in layers:
        group = "sign" if title == "wooden-sign" else "clover" if title == "clover" else title.split("-")[0] + "s"
        body["decorations" if group == "leafs" else group].append(part.svg(title, x - left, y - top))
    grouped = lambda title: [f'<g id="{title}">'] + body[title] + ["</g>"] if body[title] else []
    return document(w, h, cfg["brandName"], defs, body["sign"] + [name] + grouped("decorations") + body["clover"] + grouped("flowers"))


def decorations(cfg: dict) -> tuple:
    """The leaves and the flowers about the board's ends, the ones that matter most first: `density` keeps so many of them."""
    s, d, p, clover = cfg["woodenSign"], cfg["decorations"], cfg["palette"], cfg["clover"]["enabled"]
    w, h, edge = s["width"], s["height"], d["outlineWidth"]
    greens = [("up", False, w + 3, 9), ("side", False, w + 7, 22), ("flat", False, w - 38, -7), ("small", False, w - 15, h - 5),
              ("bud", False, w + 6, h - 2)]
    flowers = [(w - 6, h - 13)]
    if clover:
        greens.append(("flat", False, 8, h - 4))
        # Left out of a `compact` sign, which takes a narrow picture larger.
        greens += [] if d["compact"] else [("side", True, -59, 23), ("small", True, -46, h - 6), ("bud", True, -52, 17)]
        flowers.append((-6, h - 13))
    else:
        greens += [("up", True, -15, 9), ("side", True, -21, 22), ("small", True, 7, h - 5)]
        flowers.append((-7, h - 13))
    keep = lambda many: many[:round(len(many) * min(d["density"], 1.0))]
    return ([(f"leaf-{i + 1}", parts.leaf(p, kind, edge, flip), x, y) for i, (kind, flip, x, y) in enumerate(keep(greens))]
            if d["showSmallLeaves"] else [],
            [(f"flower-{i + 1}", parts.flower(p, 13, edge), x, y) for i, (x, y) in enumerate(keep(flowers))]
            if d["showFlowers"] else [])


def icon(cfg: dict, side: int, background: str = None) -> str:
    """The clover of the logo alone with a flower, on a square of `side` cells."""
    at, look = ICONS[side], cfg["icon"]
    body = []
    if background:
        body.append(f'<rect id="background" width="{side}" height="{side}" fill="{cfg["palette"].get(background, background)}"/>')
    body.append(parts.clover(cfg, at["clover"], at["outline"], 0, look["leafScale"]).svg("clover", *at["middle"]))
    if look["showFlower"]:
        size, x, y = at["flower"]
        body.append('<g id="flowers">\n' + parts.flower(cfg["palette"], size, 1).svg("flower-1", x, y) + "\n</g>")
    return document(side, side, cfg["brandName"], "", body)


def raster(svg: str, cfg: dict, zoom: int) -> Image.Image:
    data = resvg_py.svg_to_bytes(svg_string=svg, zoom=zoom, skip_system_fonts=True,
                                 font_files=[os.path.join(ROOT, one["file"]) for one in cfg["typography"]["fonts"]])
    return Image.open(io.BytesIO(bytes(data))).convert("RGBA")


def changed(cfg: dict, sets: dict) -> dict:
    out = copy.deepcopy(cfg)
    for path, value in sets.items():
        *way, last = path.split(".")
        at = out
        for key in way:
            at = at[key]
        if last not in at:
            raise SystemExit("no such setting: %s" % path)
        at[last] = value
    return out


def export(cfg: dict, folder: str) -> None:
    os.makedirs(folder, exist_ok=True)

    def write(name: str, svg: str, zooms: dict) -> None:
        with open(os.path.join(folder, name + ".svg"), "w", encoding="utf-8") as f:
            f.write(svg)
        for end, zoom in zooms.items():
            raster(svg, cfg, zoom).save(os.path.join(folder, name + end + ".png"))

    for name, sets in VARIATIONS.items():
        write(name, logo(changed(cfg, sets)), {"@1x": 1, "@2x": 2, "@4x": 4} if name == "logo" else {"@4x": 4})
    for name, ground in (("icon", cfg["icon"]["background"]), ("icon-dark", "ink")):
        for side in ICONS:
            write(name if side == 32 else f"{name}-grid{side}", icon(cfg, side, ground), {})
            for px, cells in ICON_SIZES.items():
                if cells == side:
                    raster(icon(cfg, side, ground), cfg, px // side).save(os.path.join(folder, f"{name}-{px}.png"))


def sheet(cfg: dict, path: str) -> None:
    """The preview: the logo on a light and a dark ground, the icon on both, its small sizes as they are and enlarged."""
    grounds = ("#DCE5CF", cfg["palette"]["ink"])
    full = raster(logo(cfg), cfg, 4)
    w = full.width + 60
    out = Image.new("RGB", (w, 2 * full.height + 80 + 312 + 250), grounds[0])
    out.paste(grounds[1], (0, full.height + 40, w, 2 * full.height + 80))
    for k in range(2):
        out.paste(full, (30, 20 + k * (full.height + 40)), full)
    y = 2 * full.height + 80
    big = raster(icon(cfg, 32), cfg, 8)
    out.paste(big, (w // 4 - 128, y + 28), big)
    out.paste(raster(icon(cfg, 32, "ink"), cfg, 8), (3 * w // 4 - 128, y + 28))
    y += 312
    out.paste(grounds[1], (w // 2, y, w, y + 250))
    for k in range(2):
        x = k * (w // 2) + 24
        for px in (16, 32, 48, 64):
            one = raster(icon(cfg, ICON_SIZES[px]), cfg, px // ICON_SIZES[px])
            large = one.resize((px * 3, px * 3), Image.NEAREST)
            out.paste(large, (x, y + 10), large)
            if px < 64:
                out.paste(one, (x, y + 180), one)
            x += px * 3 + 12
    out.save(path)


def config(sets: dict = {}) -> dict:
    """The game's own logo: config.json with the game's name, and `sets` changed in it."""
    with open(os.path.join(HERE, "config.json"), encoding="utf-8") as f:
        cfg = json.load(f)
    with open(os.path.join(ROOT, "project.godot"), encoding="utf-8") as f:
        name = next(line.split("=", 1)[1].strip().strip('"') for line in f if line.startswith("config/name="))
    return changed(cfg, {"brandName": name.upper(), **sets})


def picture(zoom: int = 1, sets: dict = {}) -> Image.Image:
    """The logo, `zoom` screen pixels a pixel of it."""
    cfg = config(sets)
    return raster(logo(cfg), cfg, zoom)


def picture_for(width: int, share: float = 0.97) -> Image.Image:
    """The logo as large as goes into this share of `width`, its pixels whole; the compact one where it goes larger."""
    full, compact = picture(), picture(1, {"decorations.compact": True})
    zooms = [max(1, int(width * share) // one.width) for one in (full, compact)]
    one, zoom = (full, zooms[0]) if zooms[0] >= zooms[1] else (compact, zooms[1])
    return one.resize((one.width * zoom, one.height * zoom), Image.NEAREST)


def icon_picture(side: int, background: str = None) -> Image.Image:
    """The icon of `side` pixels, on its own cells where ICON_SIZES has them."""
    cfg = config()
    cells = ICON_SIZES[side]
    return raster(icon(cfg, cells, background), cfg, side // cells)


def write_game() -> None:
    """The SVG masters and what the menu shows: the logo, its letters and the soft light of them (menu_glint.gd)."""
    cfg = config()
    for name, svg in (("logo", logo(cfg)), ("icon", icon(cfg, 32))):
        with open(os.path.join(HERE, name + ".svg"), "w", encoding="utf-8") as f:
            f.write(svg)
    ui = os.path.join(ROOT, "assets", "ui")
    raster(logo(cfg), cfg, 1).save(os.path.join(ui, "logo.png"))
    mask = raster(logo(cfg, True), cfg, 1).getchannel("A")
    white = lambda alpha: Image.merge("LA", (Image.new("L", alpha.size, 255), alpha))
    white(mask).save(os.path.join(ui, "logo_letters.png"))
    # A quarter of its size, with room round it for the light: a cheap blur.
    room = [-(-(side + 2 * GLOW_PAD) // 4) * 4 for side in mask.size]
    wide = Image.new("L", room, 0)
    wide.paste(mask, (GLOW_PAD, GLOW_PAD))
    white(wide.resize((room[0] // 4, room[1] // 4), Image.BOX)).save(os.path.join(ui, "logo_glow.png"))
    x, y = map(int, re.search(r'<g id="wooden-sign" transform="translate\((\d+) (\d+)\)', logo(cfg)).groups())
    x0, y0, x1, y1 = mask.getbbox()
    with open(os.path.join(ROOT, PLACES), "w", encoding="utf-8") as f:
        f.write(PLACES_TEXT % (*mask.size, x, y, cfg["woodenSign"]["width"], cfg["woodenSign"]["height"], x0, y0, x1 - x0, y1 - y0,
                               GLOW_PAD))
    print("saved assets/ui/logo.png, %dx%d, and %s" % (*mask.size, PLACES))


def main() -> None:
    args = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    args.add_argument("folder", nargs="?")
    args.add_argument("--config", default=os.path.join(HERE, "config.json"))
    args.add_argument("--set", action="append", default=[], metavar="a.b=value")
    got = args.parse_args()
    if not got.folder:
        write_game()
        return
    with open(got.config, encoding="utf-8") as f:
        cfg = json.load(f)
    sets = {}
    for one in got.set:
        path, _, value = one.partition("=")
        try:
            sets[path] = json.loads(value)
        except ValueError:
            sets[path] = value
    cfg = changed(cfg, sets)
    export(cfg, got.folder)
    sheet(cfg, os.path.join(got.folder, "preview.png"))


if __name__ == "__main__":
    main()
