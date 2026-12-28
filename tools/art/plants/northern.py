#!/usr/bin/env python3
"""Draws what the cold lands give (tundra, stony tundra, ice waste; backlog 2х item 2): the sprites in
content/resources/snow/sprites/plants/: mammoth tusks thawed out of the frozen ground and a mammoth's skull with its
tusks (three cells wide), cloudberries, golden root and lumps of soapstone. Their icons are drawn in the items' style
by tools/art/make_icons.gd. Run from the repo:
    python3 tools/art/plants/northern.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import math
import os
import sys

from PIL import Image

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
import hand_art  # noqa: E402
sys.path.insert(0, os.path.join(TOOLS, "art"))
import make_plant_art as art  # noqa: E402

BUNDLE = os.path.join("..", "resources", "snow")
H = 24

# Mammoth ivory stained by the ground it lay in: its line, its shade, its body, its lit side, its shine.
IVORY = [(74, 50, 36, 255), (142, 104, 70, 255), (204, 170, 122, 255), (236, 214, 170, 255), (255, 246, 220, 255)]
# Old bone: its hollows, its line, its shade, its body, its lit side.
BONE = {"0": (44, 34, 32, 255), "1": (96, 78, 66, 255), "2": (156, 138, 116, 255), "3": (204, 190, 164, 255),
        "4": (236, 226, 204, 255), "5": (252, 248, 236, 255)}


def curve(p, t):
    u = 1.0 - t
    return tuple(p[0][k] * u ** 3 + 3 * p[1][k] * u * u * t + 3 * p[2][k] * u * t * t + p[3][k] * t ** 3 for k in (0, 1))


def tusk(img, p, r0, r1, stain=0.16, ground=H):
    """A tusk along the curve `p` (four points, pixels), `r0` round at its root down to `r1` at its tip, lit from
    the upper left, a dark line under it, its root brown; nothing of it is drawn under row `ground`."""
    best = {}
    steps = 400
    for i in range(steps + 1):
        t = i / steps
        cx, cy = curve(p, t)
        r = r0 + (r1 - r0) * t ** 1.2
        for y in range(int(cy - r) - 2, int(cy + r) + 3):
            for x in range(int(cx - r) - 2, int(cx + r) + 3):
                dx, dy = x + 0.5 - cx, y + 0.5 - cy
                d = math.hypot(dx, dy)
                if d > r + 0.15:
                    continue
                if (x, y) not in best or best[(x, y)][0] > d / r:
                    best[(x, y)] = (d / r, t, dx / r, dy / r)
    for (x, y), (d, t, dx, dy) in best.items():
        if not (0 <= x < img.width and 0 <= y < ground):
            continue
        lit = -dx * 0.55 - dy * 0.85
        shade = 2
        if lit > 0.62:
            shade = 4
        elif lit > 0.15:
            shade = 3
        elif lit < -0.62:
            shade = 0
        elif lit < -0.2:
            shade = 1
        # Rings of its growth, and the brown of the root.
        if shade in (2, 3) and (t * 17.0) % 1.0 < 0.14:
            shade -= 1
        c = IVORY[shade]
        if t < stain:
            k = 0.75 * (1.0 - t / stain)
            c = tuple(int(c[i] * (1 - k) + IVORY[0][i] * k) for i in range(3)) + (255,)
        img.putpixel((x, y), c)


def rows(img, x0, y0, lines, pal):
    for y, line in enumerate(lines):
        for x, ch in enumerate(line):
            if ch != "." and 0 <= x0 + x < img.width and 0 <= y0 + y < H:
                img.putpixel((x0 + x, y0 + y), pal[ch])


def frame(w=24):
    return Image.new("RGBA", (w, H), (0, 0, 0, 0))


def tusks():
    """Three pictures 24 px wide: one great tusk curling out of the ground, a pair of them like a gate, a skull."""
    one = frame()
    tusk(one, [(4.0, 23.5), (13.0, 26.0), (25.5, 17.0), (17.5, 5.0)], 2.7, 0.8)
    two = frame()
    tusk(two, [(16.5, 24.5), (24.5, 19.0), (22.0, 7.0), (12.5, 7.5)], 2.3, 0.7)
    tusk(two, [(7.0, 24.5), (-1.5, 18.0), (1.0, 5.0), (12.0, 4.5)], 2.5, 0.7)
    skull = frame()
    tusk(skull, [(8.5, 19.0), (6.0, 26.5), (-1.5, 22.5), (2.0, 11.5)], 1.9, 0.7, 0.0)
    tusk(skull, [(15.5, 19.0), (18.0, 26.5), (25.5, 22.5), (22.0, 11.5)], 1.9, 0.7, 0.0)
    rows(skull, 6, 6, [
        "...44555....",
        "..4555443...",
        ".455444433..",
        ".454443333..",
        "45443333332.",
        "44333333332.",
        "4333300333 2".replace(" ", "2"),
        "30033003002 ".replace(" ", "."),
        "30003113002 ".replace(" ", "."),
        "230333332 2.".replace(" ", "2"),
        ".2233332221.",
        "..23322221..",
        "..223.3221..",
        "..122.2211..",
        "...11..11...",
    ], BONE)
    return [one, two, skull]


# Cloudberry: its leaves' shade, body and lit side, its stalk, the berry's shade, body, lit side and shine.
CLOUD = {"d": (46, 78, 48, 255), "g": (78, 118, 62, 255), "l": (124, 158, 82, 255), "s": (132, 74, 52, 255),
         "o": (206, 98, 30, 255), "b": (244, 152, 48, 255), "y": (255, 198, 92, 255), "Y": (255, 240, 178, 220)}
CLOUDBERRY = [
    ["..yb....", ".yYbo...", ".bboo...", "..bo....", "..s.....", ".gs.ll..", "lggdggl.", "ggddsggd", ".d.ss.d."],
    [".....yb.", "....yYbo", "....bboo", ".yb..bo.", "yYbo.s..", "bbo.lsg.", ".slgggd.", "lgsgdsgd", ".dssd.d."],
    ["...yb...", "..yYbo..", "..bboo..", "...bo...", ".ll.s.g.", "lgggsggd", "ggdgdggd", ".dd.sdd."],
]
# Golden root: its leaves' shade, body and lit side, its yellow flowers, the golden root at the ground.
ROSEROOT = {"d": (50, 92, 86, 255), "g": (92, 142, 122, 255), "l": (146, 188, 156, 255), "o": (214, 150, 30, 255),
            "y": (246, 206, 62, 255), "Y": (255, 242, 156, 255), "r": (122, 78, 38, 255), "R": (198, 146, 70, 255)}
GOLDEN_ROOT = [
    ["..Yy....", ".yYyoYy.", "..lgyYyo", ".glgdlg.", ".lgldgld", ".glgdlgd", "..lgdgl.", "..gldlg.", ".rRgdRr.", "rRrRrrRr"],
    [".....Yy.", ".Yy.yYyo", "yYyo.lg.", ".lg.glgd", "glgd.lgd", ".lgdgld.", ".glglgd.", "..rRgRr.", ".rRrRrRr"],
    ["...Yy...", "..yYyo..", "Yy.lg.Yy", "yogl gdyo".replace(" ", ""), ".lggdlg.", ".gldgld.", "..lgdg..", ".RrRgRr.", "rRrrRrRr"],
]
# Soapstone: its line, its shade, its body, its lit side and a vein.
SOAP = {"1": (54, 66, 62, 255), "2": (88, 106, 96, 255), "3": (122, 142, 126, 255), "4": (156, 176, 156, 255),
        "5": (190, 206, 186, 255), "v": (74, 104, 90, 255)}
SOAPSTONE = [
    ["......4444......", "....44555443....", "...4555443332...", "..455444v33332..", "..44443v333322..", ".4443333v333222.",
     ".443333333v32221", "1433333332222211", ".12222222222111."],
    [".........444....", "...444..45543...", "..455443444332..", ".45544332433322.", ".4444v3322333221", "4433v33322v32221",
     "143333332222v211", ".1222222211111.."],
    ["....4444........", "..44555443......", ".455544333244...", ".4444433v24554..", "44433v332244332.", "4333v33322433322",
     "1333333222333221", ".12222221222211."],
]


def check(name, frames, w):
    for f in frames:
        for i, row in enumerate(f):
            assert len(row) == w, (name, i, row)


def save(name, pictures):
    out = Image.new("RGBA", (sum(p.width for p in pictures), H), (0, 0, 0, 0))
    x = 0
    for p in pictures:
        out.paste(p, (x, 0))
        x += p.width
    path = os.path.join(art.ROOT, BUNDLE, "sprites", "plants", "%s.png" % name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    hand_art.save(out, path)
    print(os.path.normpath(path))


def letters(name, frames, pal, w=8):
    check(name, frames, w)
    pictures = []
    for f in frames:
        img = frame(w)
        rows(img, 0, H - len(f), f, pal)
        pictures.append(img)
    save(name, pictures)


def main():
    save("mammoth_tusk", tusks())
    letters("cloudberry", CLOUDBERRY, CLOUD)
    letters("golden_root", GOLDEN_ROOT, ROSEROOT)
    letters("soapstone", SOAPSTONE, SOAP, 16)


if __name__ == "__main__":
    main()
