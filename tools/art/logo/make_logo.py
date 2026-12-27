"""Draws the game's logo and icon out of config.json: SVG first, every PNG from the SVG.

    pip install resvg_py fonttools brotli pillow
    python3 tools/art/logo/make_logo.py <folder> [--config file.json] [--set brandName="MY GAME"] [--set clover.size=74]

README.md beside this file tells what each number does."""
import argparse
import copy
import io
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)

from PIL import Image  # noqa: E402
import resvg_py  # noqa: E402
import parts  # noqa: E402
from grid import Grid  # noqa: E402

# The clover on the icon of a side of so many cells: how wide, its edge, the flower's size and place, where its middle is.
ICONS = {
    64: {"clover": 56, "outline": 2, "flower": (15, 44, 41), "middle": (32, 29)},
    48: {"clover": 42, "outline": 2, "flower": (11, 34, 31), "middle": (24, 21)},
    32: {"clover": 28, "outline": 1, "flower": (7, 23, 21), "middle": (16, 14)},
    16: {"clover": 14, "outline": 1, "flower": (3, 12, 11), "middle": (8, 7)},
}
# The size of a PNG -> the cells of the icon it is drawn on: small ones have pixels of their own.
ICON_SIZES = {16: 16, 32: 32, 48: 48, 64: 64, 128: 64, 256: 64, 512: 64}
# Room round the sign for what stands out of it: left and top (the clover takes more), right.
MARGIN = (6, 12, 10)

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


def logo(cfg: dict) -> str:
    """The sign with the name, the clover over its left end, the flowers and leaves round it."""
    font = os.path.join(ROOT, cfg["typography"]["fontFile"])
    cfg = changed(cfg, {"woodenSign.width": parts.sign_width(cfg, font)})
    s, c = cfg["woodenSign"], cfg["clover"]
    size = c["size"] if c["enabled"] else 0
    left = max(MARGIN[0], size - c["overlap"] if size else 0) + 1
    # The clover's middle is a little over the board's, so its stem ends near the board's lower edge.
    top = max(MARGIN[1], (size - s["height"]) // 2 + 5)
    # The board's end lies `overlap` cells under the clover.
    leaves = parts.clover(cfg, size, c["outlineWidth"]) if size else Grid()
    middle = top + s["height"] // 2 - 4
    foot = max([top + s["height"] + 6] + [middle + y + 1 for _, y in leaves.cells])
    w, h = left + s["width"] + MARGIN[2], foot + 2
    body = []
    if s["enabled"]:
        body += ['<g id="shadows">', parts.sign_shadow(cfg).svg("sign-shadow", left, top), "</g>",
                 parts.sign(cfg).svg("wooden-sign", left, top)]
    greens, flowers = decorations(cfg, left, top, bool(size))
    if greens:
        body += ['<g id="decorations">'] + greens + ["</g>"]
    pad = s["padding"]
    defs, name = parts.typography(cfg, font, (left + pad, top + 1, s["width"] - 2 * pad, s["height"] - 2))
    body.append(name)
    if size:
        body.append(leaves.svg("clover", left - size // 2 + c["overlap"], middle))
    if flowers:
        body += ['<g id="flowers">'] + flowers + ["</g>"]
    defs = f"<style>{parts.font_css(cfg, font)}</style>\n" + defs
    return document(w, h, cfg["brandName"], defs, body)


def decorations(cfg: dict, left: int, top: int, clover: bool) -> tuple:
    """The leaves and the flowers, the ones that matter most first: `density` keeps so many of them."""
    s, d, p = cfg["woodenSign"], cfg["decorations"], cfg["palette"]
    right, foot = left + s["width"], top + s["height"]
    # Without the flowers the leaves under them come together.
    flowers_on = d["showFlowers"]
    greens = [("vine", parts.vine(p, 46, 20), right - 2, top - 1), ("leaves", parts.pair(p, 17 if flowers_on else 8), right - (38 if flowers_on else 33), foot - 5),
              ("leaves", parts.pair(p, 13 if flowers_on else 8), left + (27 if flowers_on else 29), foot - 4)]
    flowers = [(15, right - 32, foot - 9), (11, right - 9, top - 8), (11, left + 33, foot - 6)]
    if not clover:
        greens.append(("vine", parts.vine(p, 30, 14, True), left + 2, top - 1))
    keep = lambda many: many[:round(len(many) * min(d["density"], 1.0))]
    return ([part.svg(f"{kind}-{i + 1}", x, y) for i, (kind, part, x, y) in enumerate(keep(greens))] if d["showSmallLeaves"] else [],
            [parts.flower(p, size).svg(f"flower-{i + 1}", x, y) for i, (size, x, y) in enumerate(keep(flowers))]
            if d["showFlowers"] else [])


def icon(cfg: dict, side: int, background: str = None) -> str:
    """The clover of the logo alone with a flower, on a square of `side` cells."""
    at, look = ICONS[side], cfg["icon"]
    body = []
    if background:
        body.append(f'<rect id="background" width="{side}" height="{side}" fill="{cfg["palette"].get(background, background)}"/>')
    body.append(parts.clover(cfg, at["clover"], at["outline"], look["leafScale"]).svg("clover", *at["middle"]))
    if look["showFlower"]:
        size, x, y = at["flower"]
        body.append('<g id="flowers">\n' + parts.flower(cfg["palette"], size).svg("flower-1", x, y) + "\n</g>")
    return document(side, side, cfg["brandName"], "", body)


def raster(svg: str, cfg: dict, zoom: int) -> Image.Image:
    data = resvg_py.svg_to_bytes(svg_string=svg, zoom=zoom, skip_system_fonts=True,
                                 font_files=[os.path.join(ROOT, cfg["typography"]["fontFile"])])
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
    for name, ground in (("icon", cfg["icon"]["background"]), ("icon-dark", "forestDark")):
        for side in ICONS:
            write(name if side == 64 else f"{name}-grid{side}", icon(cfg, side, ground), {})
            for px, cells in ICON_SIZES.items():
                if cells == side:
                    raster(icon(cfg, side, ground), cfg, px // side).save(os.path.join(folder, f"{name}-{px}.png"))


def sheet(cfg: dict, path: str) -> None:
    """The preview: the logo on a light and a dark ground, the icon on both, its small sizes as they are and enlarged."""
    grounds = ("#DCE5CF", cfg["palette"]["forestDark"])
    full = raster(logo(cfg), cfg, 3)
    w = full.width + 60
    out = Image.new("RGB", (w, 2 * full.height + 80 + 312 + 250), grounds[0])
    out.paste(grounds[1], (0, full.height + 40, w, 2 * full.height + 80))
    for k in range(2):
        out.paste(full, (30, 20 + k * (full.height + 40)), full)
    y = 2 * full.height + 80
    big = raster(icon(cfg, 64), cfg, 4)
    out.paste(big, (w // 4 - 128, y + 28), big)
    out.paste(raster(icon(cfg, 64, "forestDark"), cfg, 4), (3 * w // 4 - 128, y + 28))
    y += 312
    out.paste(grounds[1], (w // 2, y, w, y + 250))
    for k in range(2):
        x = k * (w // 2) + 24
        for px in (16, 32, 48, 64):
            one = raster(icon(cfg, px), cfg, 1)
            large = one.resize((px * 3, px * 3), Image.NEAREST)
            out.paste(large, (x, y + 10), large)
            if px < 64:
                out.paste(one, (x, y + 180), one)
            x += px * 3 + 12
    out.save(path)


def main() -> None:
    args = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    args.add_argument("folder")
    args.add_argument("--config", default=os.path.join(HERE, "config.json"))
    args.add_argument("--set", action="append", default=[], metavar="a.b=value")
    got = args.parse_args()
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
