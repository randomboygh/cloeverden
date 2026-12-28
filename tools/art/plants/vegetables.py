#!/usr/bin/env python3
"""Draws the four vegetables of the bundles "Potato", "Cabbage", "Onion" and "Beet" (content/plants/potato, cabbage,
onion, beet; backlog 2и item 9): each crop's sprite (8x24 a frame, four stages: a sprout, young leaves, grown, ripe;
in the style of the turnip and the carrot of tools/art/make_plant_art.py), its giant (16x24, two cards wide, as
tools/art/plants/giant_crops.py draws the giant turnip) and the voxel models (a row of 16x16 slices) of the
vegetable and its seeds. The icons are drawn in the items' style by tools/art/make_icons.gd (tools/art/icons/icon_nature_art.gd).
Run from the repo:
    python3 tools/art/plants/vegetables.py [preview.png]
Everything is written again; a picture named in the bundle's `hand` list is left as it is. With a path it only
draws a review sheet of everything there (8x, on a grass green).
"""
import math
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.join(HERE, "..", "..")
sys.path.insert(0, TOOLS)
sys.path.insert(0, HERE)
import hand_art  # noqa: E402
import giant_crops as g  # noqa: E402

PLANTS = os.path.join(TOOLS, "..", "content", "plants")

PAL = {
    # Potato: a bushy dark green plant, pale lilac flowers, yellowing tops when ripe, buff tubers.
    "k": (54, 104, 48, 255),
    "K": (100, 156, 70, 255),
    "f": (214, 196, 232, 255),
    "F": (240, 212, 84, 255),
    "y": (150, 146, 62, 255),
    "Y": (190, 178, 86, 255),
    "u": (176, 136, 82, 255),
    "U": (222, 190, 132, 255),
    # Cabbage: blue-green outer leaves round a pale head.
    "c": (82, 132, 92, 255),
    "C": (126, 172, 124, 255),
    "d": (56, 96, 70, 255),
    "h": (170, 204, 136, 255),
    "H": (214, 232, 178, 255),
    # Onion: hollow green leaves, drying to straw when ripe, a golden bulb.
    "o": (74, 138, 70, 255),
    "O": (122, 182, 92, 255),
    "w": (176, 162, 86, 255),
    "b": (196, 132, 56, 255),
    "B": (236, 186, 102, 255),
    "n": (146, 88, 38, 255),
    # Beet: dark leaves on red stalks and veins, a deep red root.
    "e": (52, 100, 52, 255),
    "E": (94, 144, 68, 255),
    "r": (156, 34, 62, 255),
    "t": (122, 24, 50, 255),
    "T": (186, 62, 94, 255),
    # The wild ones: ramsons' white flowers, wild cabbage's yellow ones, sea beet's green spikes.
    "Q": (244, 244, 232, 255),
    "g": (126, 152, 72, 255),
}


def low(*rows):
    """A frame of the rows given, set on the ground (padded on top to 24 rows)."""
    for row in rows:
        assert len(row) == 8, row
    return ["........"] * (24 - len(rows)) + list(rows)


POTATO = [
    low("..k.k...", "...k....", "...k...."),
    low(".K..K...", "KkK.kKk.", ".kKkKk..", "..kkk...", "...k...."),
    low("..f..f..", ".fFk.fF.", "KkKkKkK.", "kKkKkKkK", ".kKkKkk.", "KkkKkKkK", ".kKkkKk.", "..kkkk..",
        "...kk...", "...k...."),
    low("..Y..y..", ".yYk.yy.", "YyKyYkY.", "yKykYyky", ".kYkyYk.", "YyyKkYky", ".kYkyYk.", "..ykky..",
        ".uU.kUu.", "uUu..uUu"),
]

CABBAGE = [
    low(".CC.CC..", ".cc.cc..", "...c...."),
    low("C......C", "cC.C..Cc", ".cCcCcC.", "..cccc..", "...cc..."),
    low("..C..C..", "CcC.CcC.", "cCchHcCc", ".cHhhHc.", "cCchhcCc", ".ccccc..", "..dcd..."),
    low("..CC.CC.", ".CcHHcCc", "CcHHHhhc", "cHHHhhhd", "cHHhhhhd", "CchhhhdC", "cCdhhdCc", ".ccdddc."),
]

ONION = [
    low("..o.o...", "..o.o...", "...o...."),
    low(".O..O...", ".o..o.O.", "..o.o.o.", "..oOo...", "...o....", "...o...."),
    low("O....O..", "o..O.o..", "o..o.o.O", ".o.o.o.o", ".o.oOo.o", "..oOoo.o", "..ooOoo.", "...oo...",
        "...oo..."),
    low("w.......", ".w....ww", "..w.ww..", "..wwo.w.", "...oBb..", "..bBBbn.", "..bBbbn.", "...bnn.."),
]

BEET = [
    low("..e.e...", "...r....", "...r...."),
    low(".E...E..", ".eE.Ee..", "..eEe...", "...rr...", "...r...."),
    low("E.....E.", "eEE.EEe.", "eEeEeEe.", ".eErEe..", "E.erE.E.", "eEerEEe.", ".eErEe..", "...rr...",
        "...r...."),
    low("E.....E.", "eEE.EEe.", "eEeEeEe.", ".eErEe..", "E.erE.E.", "eEerEEe.", ".eErEe..", "..rrr...",
        ".tTTtt..", ".TTttt..", "..ttt...", "...t...."),
]

# The wild plants the first seeds come from (two looks each, user pick 2026-12-21 «1 А и Б»): wild onion (ramsons,
# broad leaves and white umbels) in the woods, wild cabbage (a loose blue-green rosette, yellow flowers on a stalk)
# and sea beet (glossy leaves on red stalks, green flower spikes) by the sea.
WILD = {
    "onion": [
        low(".O....O.", "oO...Oo.", "oO.O.Oo.", ".oOoOo..", "..oOo.O.", "O.ooo.o.", "oO.o.Oo.", ".ooooo..",
            "...oo..."),
        low("..QQ.Q..", ".QQQQQ..", "..QoQ...", "...o....", ".O.o..O.", "oO.o.Oo.", "oO.o.Oo.", ".oOoOo..",
            "..ooo...", "...o...."),
    ],
    "cabbage": [
        low("C.....C.", "cC.C.Cc.", "dcCcCcd.", ".dcccd..", "..ddd..."),
        low(".F.F....", "FkF.F...", ".k.kF...", "..k.k...", "...k....", "...k....", "C..k..C.", "cC.k.Cc.",
            "dcCcCcd.", ".dcccd..", "..ddd..."),
    ],
    "beet": [
        low("E.....E.", "eE...Ee.", "eEe.eEe.", ".eEeEe..", "E.eEe.E.", "eEeEeEe.", ".eErEe..", "...rr..."),
        low("...g....", "..gg.g..", "...g.g..", ".g.g.g..", "..ggg...", "...g....", "E..g..E.", "eE.e.Ee.",
            "eEe.eEe.", ".eEeEe..", ".eErEe..", "...rr..."),
    ],
}

CROPS = {"potato": POTATO, "cabbage": CABBAGE, "onion": ONION, "beet": BEET}


def crop_sheet(frames):
    img = Image.new("RGBA", (8 * len(frames), 24), (0, 0, 0, 0))
    for f, rows in enumerate(frames):
        assert len(rows) == 24
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch != ".":
                    img.putpixel((f * 8 + x, y), PAL[ch])
    return img


# The giants, 16x24, on the helpers of giant_crops.py.

def giant_potato():
    img = g.blank()
    skin, lit, shade, eye = PAL["u"], PAL["U"], (128, 94, 56, 255), (98, 70, 42, 255)
    for x, length, angle in ((5, 6, -30), (9, 7, 20), (12, 5, 55)):
        g.broad_leaf(img, x, 16, length, angle, 0.5)
    for (px, py) in ((7, 13), (6, 14), (10, 14), (11, 15)):
        g.put(img, px, py, PAL["y"])

    def paint(dx, dy):
        bump = 0.08 * math.sin(dx * 9.0 + 1.0)
        if dx > 0.45 or dy > 0.55 + bump or dx * dx + dy * dy > 0.8 and dx > 0.0:
            return shade
        return lit if dx < -0.15 and dy < 0.0 else skin
    g.ellipse(img, 8.0, 19.5, 7.5, 4.5, paint, bottom=g.H - 1)
    for px, py in ((5, 18), (9, 17), (11, 20), (4, 21), (8, 21)):
        g.put(img, px, py, eye)
    g.soil(img, 0, 16)
    return img


def giant_cabbage():
    img = g.blank()
    outer, outer_lit, outer_dark = PAL["c"], PAL["C"], PAL["d"]
    head, head_lit, vein = PAL["h"], PAL["H"], (140, 178, 112, 255)

    def leaves(dx, dy):
        if dx * dx + dy * dy > 0.82:
            return outer_dark
        return outer_lit if dx < -0.3 and dy < 0.2 else outer
    g.ellipse(img, 8.0, 18.0, 8.0, 6.0, leaves, bottom=g.H - 1)

    def paint(dx, dy):
        if abs(dx - 0.25 * dy) < 0.1 and dy > -0.6 or abs(dx + 0.55 + 0.3 * dy) < 0.08:
            return vein
        if dx > 0.45 or dx * dx + dy * dy > 0.78 and dx > 0.1:
            return vein
        return head_lit if dx < 0.0 and dy < 0.1 else head
    g.ellipse(img, 8.0, 15.5, 5.6, 5.2, paint)
    for x in range(2, 14):
        g.put(img, x, 21 + (x % 3 == 0), outer_dark)
    g.soil(img, 1, 15)
    return img


def giant_onion():
    img = g.blank()
    body, lit, shade, line = PAL["b"], PAL["B"], PAL["n"], (172, 108, 46, 255)
    dry = PAL["w"]
    for x, y in ((8, 9), (8, 8), (7, 7), (7, 6), (6, 5), (9, 8), (10, 7), (11, 7), (12, 6), (8, 10)):
        g.put(img, x, y, dry)

    def paint(dx, dy):
        # An onion: round below, drawn up to a neck on top.
        if dx > 0.45 or dx * dx + dy * dy > 0.8 and dx > 0.0:
            return shade
        if abs(math.sin(dx * 5.0)) < 0.18 and dy > -0.7:
            return line
        return lit if dx < -0.2 and dy < 0.2 else body
    g.ellipse(img, 8.0, 17.0, 6.8, 6.0, paint, bottom=g.H - 1)
    for y, half in ((10, 1), (11, 2)):
        for x in range(8 - half, 8 + half):
            g.put(img, x, y, lit if x < 8 else body)
    for x in (6, 8, 10):
        g.put(img, x, g.H - 2, (220, 206, 170, 255))
    g.soil(img, 2, 14)
    return img


def giant_beet():
    img = g.blank()
    root, lit, shade = PAL["t"], PAL["T"], (88, 16, 38, 255)
    stalk = PAL["r"]
    for x, length, angle in ((6, 8, -30), (10, 8, 30), (8, 9, 0)):
        g.broad_leaf(img, x, 13, length, angle, 0.55)
    for y in range(9, 14):
        g.put(img, 8, y, stalk)
    g.put(img, 7, 11, stalk)
    g.put(img, 9, 11, stalk)

    def paint(dx, dy):
        if dx > 0.45 or dx * dx + dy * dy > 0.78 and dx > 0.05:
            return shade
        return lit if dx < -0.2 and dy < 0.15 else root
    g.ellipse(img, 8.0, 18.0, 6.5, 5.5, paint, bottom=g.H - 1)
    g.put(img, 8, 12, stalk)
    g.soil(img, 1, 15)
    return img


GIANTS = {"potato": giant_potato, "cabbage": giant_cabbage, "onion": giant_onion, "beet": giant_beet}


# The voxel models: slices of 16x16 from the bottom up, each a disc (or ellipse) of its size.

def lump_model(radii, colour, shine, mark=None, top=None, stretch=1.0):
    """Slices from the bottom up, an ellipse of radius r (rx = r * stretch) each; `shine` on the upper left of the
    top slices, `mark` a few darker pixels (eyes, rings), `top` a voxel of that colour above."""
    levels = len(radii) + (1 if top else 0)
    img = Image.new("RGBA", (16 * levels, 16), (0, 0, 0, 0))
    for level, r in enumerate(radii):
        for y in range(16):
            for x in range(16):
                dx, dy = (x - 7.5) / (r * stretch), (y - 7.5) / r
                if dx * dx + dy * dy <= 1.0:
                    c = colour
                    if level >= len(radii) - 2 and dx < -0.1 and dy < -0.1:
                        c = shine
                    if mark and (x * 5 + y * 3 + level) % 11 == 0:
                        c = mark
                    img.putpixel((level * 16 + x, y), c)
    if top:
        img.putpixel(((levels - 1) * 16 + 7, 7), top)
        img.putpixel(((levels - 1) * 16 + 8, 7), top)
    return img


def seeds_model(colour):
    src = Image.open(os.path.join(PLANTS, "grass", "models", "seeds.png")).convert("RGBA")
    out = Image.new("RGBA", src.size, (0, 0, 0, 0))
    for y in range(src.height):
        for x in range(src.width):
            r, gg, b, a = src.getpixel((x, y))
            if a:
                k = (r * 3 + gg * 6 + b) / 2550.0
                lo = tuple(int(c * 0.55) for c in colour)
                out.putpixel((x, y), tuple(int(round(lo[i] + (colour[i] - lo[i]) * k)) for i in range(3)) + (255,))
    return out


def models():
    return {
        ("potato", "potato"): lump_model([3, 3], PAL["u"], PAL["U"], mark=(128, 94, 56, 255), stretch=1.4),
        ("potato", "baked_potato"): lump_model([3, 3], (150, 96, 54, 255), (236, 214, 150, 255),
                                               mark=(84, 50, 30, 255), stretch=1.4),
        ("potato", "seed_potato"): lump_model([2, 2], (150, 116, 70, 255), PAL["u"], top=PAL["K"], stretch=1.3),
        ("cabbage", "cabbage"): lump_model([3, 4, 4, 3], PAL["h"], PAL["H"], mark=PAL["c"]),
        ("cabbage", "cabbage_seeds"): seeds_model((96, 60, 50)),
        ("onion", "onion"): lump_model([2, 3, 2], PAL["b"], PAL["B"], top=PAL["w"]),
        ("onion", "onion_seeds"): seeds_model((50, 44, 44)),
        ("beet", "beet"): lump_model([2, 3, 3], PAL["t"], PAL["T"], top=PAL["e"]),
        ("beet", "beet_seeds"): seeds_model((140, 104, 70)),
    }


def write(img, bundle, kind, name):
    path = os.path.join(PLANTS, bundle, kind, "%s.png" % name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    hand_art.save(img, path)
    print(os.path.relpath(path))


def stacked(img):
    """A model's slices laid one over another a pixel higher each, shaded below: a rough look at the voxels."""
    out = Image.new("RGBA", (16, 20), (0, 0, 0, 0))
    levels = img.width // 16
    for level in range(levels):
        sl = img.crop((level * 16, 0, level * 16 + 16, 16))
        k = 0.75 + 0.25 * level / max(1, levels - 1)
        px = sl.load()
        for y in range(16):
            for x in range(16):
                r, gg, b, a = px[x, y]
                px[x, y] = (int(r * k), int(gg * k), int(b * k), a)
        out.alpha_composite(sl, (0, 4 - level))
    return out


def preview(path):
    """A review sheet: each crop's four stages, its giant beside four beds, its models' top slices."""
    rows = []
    for name in CROPS:
        sheet = crop_sheet(CROPS[name])
        giant = GIANTS[name]()
        row = Image.new("RGBA", (8 * 4 + 6 + 16 + 6 + 48 + 4 + 16, 24), (0, 0, 0, 0))
        row.alpha_composite(sheet, (0, 0))
        row.alpha_composite(giant, (8 * 4 + 6, 0))
        x = 8 * 4 + 6 + 16 + 6
        for (bundle, item), img in models().items():
            if bundle == name:
                row.alpha_composite(stacked(img), (x, 4))
                x += 16
        if name in WILD:
            row.alpha_composite(crop_sheet(WILD[name]), (x + 4, 0))
        rows.append(row)
    w = max(r.width for r in rows)
    out = Image.new("RGBA", (w + 4, len(rows) * 26 + 2), (96, 140, 70, 255))
    for i, r in enumerate(rows):
        for x in range(0, 38):
            out.putpixel((2 + x, 2 + i * 26 + 23), (92, 66, 44, 255))
        out.alpha_composite(r, (2, 2 + i * 26))
    out.resize((out.width * 8, out.height * 8), Image.NEAREST).save(path)
    print(path)


def main():
    if len(sys.argv) > 1:
        preview(sys.argv[1])
        return
    for name, frames in CROPS.items():
        write(crop_sheet(frames), name, os.path.join("sprites", "plants"), name)
        write(GIANTS[name](), name, os.path.join("sprites", "plants"), "giant_" + name)
    for name, frames in WILD.items():
        write(crop_sheet(frames), name, os.path.join("sprites", "plants"), "wild_" + name)
    for (bundle, item), img in models().items():
        write(img, bundle, "models", item)


if __name__ == "__main__":
    main()
