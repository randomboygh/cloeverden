#!/usr/bin/env python3
"""Draws the pictures of the two crops of the "Pumpkin" and "Sunflower" bundles (content/plants/pumpkin,
content/plants/sunflower): the crops' sprites (16x24 a frame, two cards wide, four stages each, in
sprites/plants/) and the voxel models (a row of 16x16 slices) of what they give: the pumpkin (a ribbed orange
ball with a stem), a baked pumpkin slice, the pumpkin's pale seeds, the sunflower's striped seeds, roasted seeds
and a bottle of sunflower oil. Their icons are drawn in the items' style by tools/art/make_icons.gd
(tools/art/icons/icon_nature_art.gd). Run from the repo:
    python3 tools/art/plants/pumpkin_sunflower.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import math
import os
import sys

from PIL import Image

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
sys.path.insert(0, os.path.join(TOOLS, "art"))
import make_plant_art as art  # noqa: E402
import hand_art  # noqa: E402

PLANTS = os.path.join(TOOLS, "..", "content", "plants")

art.PAL.update({
    "1": (44, 92, 40, 255),  # pumpkin leaf, shade
    "2": (74, 132, 54, 255),  # its body
    "3": (118, 170, 76, 255),  # its lit edge
    "4": (92, 120, 46, 255),  # the vine
    "5": (208, 106, 34, 255),  # pumpkin, body
    "6": (246, 156, 62, 255),  # its light
    "7": (150, 66, 26, 255),  # its ribs and shade
    "8": (240, 200, 58, 255),  # pumpkin flower
    "9": (104, 82, 42, 255),  # the pumpkin's stem
    "0": (164, 178, 64, 255),  # a young green pumpkin
    "+": (206, 214, 112, 255),  # its light
    "-": (68, 108, 42, 255),  # sunflower stalk
    "*": (242, 194, 46, 255),  # sunflower petal
    "^": (204, 140, 30, 255),  # its shade
    "@": (70, 46, 26, 255),  # sunflower head, dark seeds
    "%": (122, 84, 42, 255),  # its lighter seeds
    "&": (96, 140, 58, 255),  # the green bud
    "=": (54, 96, 44, 255),  # sunflower leaf, shade
    "~": (100, 150, 64, 255),  # its lit side
})


def grid(*rows):
    """A 16 px wide frame of the rows given, set on the ground (padded on top to 24 rows)."""
    for row in rows:
        assert len(row) == 16, row
    return ["." * 16] * (24 - len(rows)) + list(rows)


def put(frame, x0, y0, rows):
    """Lays `rows` over the frame with their top left at x0, y0 (a '.' leaves the frame's pixel)."""
    out = [list(r) for r in frame]
    for dy, row in enumerate(rows):
        for dx, ch in enumerate(row):
            if ch != ".":
                out[y0 + dy][x0 + dx] = ch
    return ["".join(r) for r in out]


def pumpkin(w, h, ripe=True):
    """A ribbed pumpkin w x h px: a body, a lit upper left, dark ribs and bottom, a stem on top."""
    body, light, rib = ("5", "6", "7") if ripe else ("0", "+", "2")
    rows = []
    cx, cy = (w - 1) / 2.0, (h - 1) / 2.0 + 0.5
    for y in range(h):
        row = ""
        for x in range(w):
            dx, dy = (x - cx) / (w / 2.0), (y - cy) / (h / 2.0)
            if dx * dx + dy * dy > 1.05 or y == 0:
                row += "."
                continue
            ribs = {int(round(cx - w / 4.0)), int(round(cx + w / 4.0))} if w >= 7 else set()
            if y == h - 1 or (dx * dx + dy * dy > 0.7 and dx > 0.2):
                row += rib
            elif x in ribs and y > 1:
                row += rib
            elif dx < 0 and dy < 0.1:
                row += light
            else:
                row += body
        rows.append(row)
    stem = int(cx)
    rows[0] = rows[0][:stem] + "9" + rows[0][stem + 1:]
    return rows


PUMPKIN = [
    # A sprout: two round seed leaves.
    grid("................",
         "......22.33.....",
         ".....2112321....",
         "......11411.....",
         ".......44......."),
    # A young vine: broad lobed leaves on the ground.
    grid("....33..........",
         "...3223.....33..",
         "..322112...3223.",
         "..2211121.322112",
         "...112141.221111",
         "...4.1.4..4111..",
         "..4...44.44..4..",
         ".4.33..444...4..",
         "..32231..4..33..",
         "..2211....4322..",
         "...11......11..."),
    # In flower: more leaves, yellow flowers, small green fruit.
    grid("......8.........",
         ".33..888....33..",
         "3223..4....3223.",
         "2211234...322112",
         "21111441..221111",
         ".11.4..44.4118..",
         "..44..33.44.888.",
         ".4...3223.4..4..",
         ".33.32211.4.33..",
         "3223.1111.43223.",
         "2211...44.42211.",
         ".11.....444.11.."),
    # Ripe: a big orange pumpkin lying among the leaves.
    grid(".33.........33..",
         "3223.......3223.",
         "2211.4....322112",
         ".11.4......2111.",
         "...4.......4....",
         "..4.........4...",
         ".4............4.",
         ".33............4",
         "3223..........33",
         "2211.........322",
         ".11...........11"),
]
# The pumpkins over the leaves: two small green ones in flower, a big ripe one.
PUMPKIN[2] = put(PUMPKIN[2], 1, 19, pumpkin(3, 3, False))
PUMPKIN[2] = put(PUMPKIN[2], 11, 20, pumpkin(4, 3, False))
PUMPKIN[3] = put(PUMPKIN[3], 3, 15, pumpkin(10, 8))

# The big head as it is seen turned to the right by a sixteenth of a circle after another: from the front (0), from its
# side (4), from behind (8: the green cup with the neck in it). 13 px wide, its middle at column 6; what looks to the
# left is the same mirrored (turned()).
SUNFLOWER_HEADS = [
    ["....*.*.*....",
     "...*^***^*...",
     "..*^*@@@*^*..",
     ".*^*@%@%@*^*.",
     "..**@@%@@**..",
     ".*^*@%@%@*^..",
     "..*^*@@@*^*..",
     "...*^***^*...",
     "....^.^.^...."],
    ["...*.*.*.....",
     "..*^**^*.....",
     "..^**@@@*....",
     ".*^*@%@@*....",
     "..**@@%@@*...",
     "..^*@%@%@*...",
     "...^*@@@**...",
     "...*^**^*....",
     "....^.^.^...."],
    ["...*.*.......",
     "..*^**^......",
     "...^*@@*.....",
     "..*^*@%@*....",
     "...*^@@%@*...",
     "...^*%@@@*...",
     "....*^@@**...",
     "....*^**^....",
     ".....^.^....."],
    ["..*.*........",
     "..*^*........",
     "...^*@.......",
     "..*^*@@......",
     "...*^%@@.....",
     "...^*@%@*....",
     "....*^@@*....",
     "....*^**.....",
     "......^.*...."],
    ["...*.........",
     "...**.*......",
     "...^**@......",
     "...=^*@@.....",
     "...=~^*%@....",
     "....=^*@%....",
     "....-~^*@....",
     ".....-^**....",
     ".......*.*..."],
    ["...*.*.......",
     "...*^**......",
     "..=~^^*......",
     "..=~~^**.....",
     "...=~~^*@....",
     "...=~-^^*....",
     "....=-~^*....",
     ".....-^**....",
     "......*.*...."],
    ["...*.*.*.....",
     "..*^**^*.....",
     "..^=~=^**....",
     ".*=~~~=^*....",
     "..^~~~~^**...",
     "..*=~-~=^*...",
     "...^=-=^**...",
     "...*^-^^*....",
     "....*-*.*...."],
    ["...*.*.*.....",
     "..*^***^*....",
     ".*^=~=~=^*...",
     "..^~~~~~=^*..",
     ".*=~~--~~*...",
     "..^=~--~=^*..",
     "..*^=-~=^*...",
     "...*^-**^*...",
     "....*-*.*...."],
    ["....*.*.*....",
     "...*^***^*...",
     "..*^=~=~=^*..",
     ".*^=~~~~~=^*.",
     "..*~~--~~~*..",
     ".*^=~--~~=^*.",
     "..*^=-~~=^*..",
     "...*^-**^*...",
     "....*-*.*...."],
]
# How many ways round a head is drawn (Plants.SUN_VIEWS).
VIEWS = 16


def turned(k, heads):
    """The head of `heads` (its views from the front to the back) turned `k` sixteenths of a circle to the right, and
    how far aside it stands: a head hangs before its neck, so one that looks to the left stands a little left of it."""
    if k <= VIEWS // 2:
        return heads[k], 0
    return [row[::-1] for row in heads[VIEWS - k]], -2 if abs(VIEWS - k - 4) <= 1 else -1


def stalk(top, leaves):
    """A sunflower stalk from row `top` to the ground at columns 7-8 with leaf pairs at the rows of
    `leaves` (a broad leaf out to each side)."""
    rows = ["." * 16 for _ in range(24)]
    rows = [list(r) for r in rows]
    for y in range(top, 24):
        rows[y][7] = "-"
        rows[y][8] = "-" if y > top + 3 else "."
    for i, y in enumerate(leaves):
        left = ["..=~~", ".==~~~", "..===."] if i % 2 == 0 else ["...~~", "..=~~~", "...==."]
        right = ["~~=..", "~~~==.", ".===.."] if i % 2 == 1 else ["~~...", "~~~=..", ".==..."]
        for dy, row in enumerate(left):
            for dx, ch in enumerate(row):
                if ch != "." and 0 <= y + dy < 24:
                    rows[y + dy][1 + dx] = ch
        for dy, row in enumerate(right):
            for dx, ch in enumerate(row):
                if ch != "." and 0 <= y + dy < 24:
                    rows[y + dy][9 + dx] = ch
    return ["".join(r) for r in rows]


# The bud of the tall one, by the side it leans to: straight up, right, left.
BUDS = {0: [".&&.", "&&&&", "&&&&", ".&&."], 1: [".&&.", "&&&~", "&&&~", ".&&."], -1: [".&&.", "~&&&", "~&&&", ".&&."]}


def bud(k):
    """The tall sunflower with its bud leaning a pixel to the side turned `k` sixteenths of a circle to the right."""
    aside = math.sin(math.tau * k / VIEWS)
    lean = 0 if abs(aside) < 0.3 else (1 if aside > 0 else -1)
    frame = [list(row) for row in stalk(4, [7, 11, 15, 19])]
    if lean:
        for y in (4, 5):
            frame[y][7], frame[y][7 + lean] = ".", "-"
    return put(["".join(row) for row in frame], 6 + lean, 1, BUDS[lean])


def sunflower(k):
    """The sunflower's stages, its head turned `k` sixteenths of a circle to the right."""
    head, aside = turned(k, SUNFLOWER_HEADS)
    return [
        # A sprout: two leaves on a short stem.
        grid("......~~.~~.....",
             ".....=~~-~~=....",
             "......==-==.....",
             "........-.......",
             "........-......."),
        # Young: a stalk knee high with two pairs of leaves.
        stalk(12, [13, 18]),
        # Tall, a green bud at the top.
        bud(k),
        # Ripe: the big yellow head turned to the sun.
        put(stalk(6, [9, 13, 17, 20]), 2 + aside, 0, head),
    ]


# Wild sunflower (steppe): a lower stalk, a smaller head, two looks; wild pumpkin: a low vine with small striped
# gourds, two looks.
# Its head from the front (0) round the right side to the back (8), 11 px wide, its middle at column 5.
SMALL_HEADS = [
    ["...*.*.*...",
     "..*^***^*..",
     ".*^*@@@*^*.",
     "..*@%@%@*..",
     ".*^*@@@*^*.",
     "..*^***^*..",
     "...^.^.^..."],
    ["..*.*.*....",
     ".*^***^*...",
     "..^*@@@**..",
     ".*^@%@%@*..",
     "..**@@@@*..",
     "..*^***^*..",
     "...^.^.^..."],
    ["..*.*......",
     ".*^**^.....",
     "..*@@@*....",
     ".*^@%@@*...",
     "..^*@@@*...",
     "...*^**....",
     "....^.^...."],
    ["..*.*......",
     "..*^*@.....",
     "...*@@@....",
     "..*^@%@*...",
     "...^*@@*...",
     "....*^*....",
     ".....^.*..."],
    ["..*........",
     "..**.*.....",
     "...^*@.....",
     "..=~^*%@...",
     "...=~^*@...",
     "....-^**...",
     "......*.*.."],
    ["..*.*......",
     "...*^*.....",
     "..=~^^*....",
     "..=~~^*@...",
     "...=~-^*...",
     "....=-^*...",
     ".....-.*..."],
    ["..*.*.*....",
     ".*^**^*....",
     "..=~=^**...",
     ".*~~~~^*...",
     "..=~--^*...",
     "...^=-^**..",
     "...*.-.*..."],
    ["..*.*.*....",
     ".*^***^*...",
     "..^=~=~^*..",
     ".*=~~-~=*..",
     "..^=~-=^*..",
     "...*^-*^*..",
     "...*.-.*..."],
    ["...*.*.*...",
     "..*^***^*..",
     ".*^=~=~=^*.",
     "..*~~-~~*..",
     ".*^=~-~=^*.",
     "..*^*-*^*..",
     "...*.-.*..."],
]


def wild_sunflower(k):
    """The two looks of the wild sunflower, their heads turned `k` sixteenths of a circle to the right."""
    head, aside = turned(k, SMALL_HEADS)
    aside = min(0, aside + 1)
    return [
        put(stalk(10, [12, 16, 20]), 2 + aside, 4, head),
        put(put(stalk(12, [14, 19]), 3 + aside, 6, head), 2, 13, [".&&..", "&&&-.", ".&..-"]),
    ]


WILD_PUMPKIN = [
    put(grid("................",
             "..33........33..",
             ".3223......3223.",
             ".2211.4...42211.",
             "..11.4.44.4.11..",
             "....4...3.4.....",
             "..33...322......",
             ".3223..211....33",
             ".2211...1....322",
             "..11.........211"), 4, 20, ["5665", "5755", ".77."]),
    put(grid("................",
             "....33....33....",
             "...3223..3223...",
             "...2211.42211...",
             "....11.4..11....",
             "..33..4...4..33.",
             ".3223.4....43223",
             ".2211..4....2211",
             "..11....4....11."), 7, 20, ["665", "575", "77."]),
]


def slices(levels, paint):
    """A voxel model of `levels` 16x16 slices, bottom first; paint(level, x, y) -> colour or None."""
    img = Image.new("RGBA", (16 * levels, 16), (0, 0, 0, 0))
    for level in range(levels):
        for y in range(16):
            for x in range(16):
                c = paint(level, x, y)
                if c:
                    img.putpixel((level * 16 + x, y), c)
    return img


def pumpkin_model():
    """A ribbed pumpkin: a squat ball of 4 slices, ribs darker, a brown stem on top."""
    P = art.PAL

    def paint(level, x, y):
        r = [3.2, 4.0, 3.8, 2.8, 0][level]
        dx, dy = x - 7.5, y - 7.5
        if level == 4:
            return P["9"] if (x, y) in ((7, 7), (8, 7), (7, 8)) else None
        d = math.hypot(dx, dy)
        if d > r:
            return None
        ang = math.atan2(dy, dx)
        rib = abs(math.sin(ang * 4.0)) < 0.25 and d > 1.2
        if rib:
            return P["7"]
        return P["6"] if (dx < 0 and dy < 0 and level >= 2) else P["5"]
    return slices(5, paint)


def baked_model():
    """A baked pumpkin slice: a wedge, darker orange flesh with a browned rind."""
    rind, flesh, crust = (150, 66, 26, 255), (226, 132, 52, 255), (176, 92, 40, 255)

    def paint(level, x, y):
        if not (4 <= x <= 11 and 6 <= y <= 9):
            return None
        if level == 1 and y < 7:
            return None
        if y == 9:
            return rind
        return crust if level == 1 else flesh
    return slices(2, paint)


def seeds_model(colour, shine, stripes=None):
    """A few flat seeds lying on the ground, one slice: ovals 2x3 px."""
    spots = [(5, 6), (8, 5), (10, 8), (6, 9), (9, 10)]

    def paint(level, x, y):
        for sx, sy in spots:
            if sx <= x <= sx + 1 and sy <= y <= sy + 2:
                if stripes and x == sx + 1:
                    return stripes
                return shine if y == sy else colour
        return None
    return slices(1, paint)


def bottle_model():
    """A bottle of sunflower oil: green glass, golden oil, a cork."""
    glass, oil, cork = (60, 130, 120, 255), (226, 182, 60, 255), (160, 120, 70, 255)

    def paint(level, x, y):
        r = 2.4 if level < 5 else 1.0
        d = math.hypot(x - 7.5, y - 7.5)
        if level > 6 or d > r:
            return None
        if level == 6:
            return cork
        if level < 4 and d < r - 0.8:
            return oil
        return glass if d > r - 0.8 or level >= 4 else oil
    return slices(7, paint)


def save(img, bundle, kind, name):
    path = os.path.join(PLANTS, bundle, kind, "%s.png" % name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    hand_art.save(img, path)
    print(os.path.relpath(path))


def main():
    # A sunflower's head turns after the sun (Plants `looks: sun`): all its frames for each of the ways round.
    sunflowers = [rows for k in range(VIEWS) for rows in sunflower(k)]
    wild_sunflowers = [rows for k in range(VIEWS) for rows in wild_sunflower(k)]
    for frames in (PUMPKIN, sunflowers, WILD_PUMPKIN, wild_sunflowers):
        for rows in frames:
            assert len(rows) == 24
            for row in rows:
                assert len(row) == 16, row
    art.sprite("pumpkin", PUMPKIN, "pumpkin", 2)
    art.sprite("sunflower", sunflowers, "sunflower", 2)
    art.sprite("wild_pumpkin", WILD_PUMPKIN, "pumpkin", 2)
    art.sprite("wild_sunflower", wild_sunflowers, "sunflower", 2)
    save(pumpkin_model(), "pumpkin", "models", "pumpkin")
    save(baked_model(), "pumpkin", "models", "baked_pumpkin")
    save(seeds_model((222, 206, 160, 255), (246, 238, 206, 255)), "pumpkin", "models", "pumpkin_seeds")
    save(seeds_model((40, 36, 34, 255), (70, 64, 60, 255), (200, 196, 186, 255)), "sunflower", "models", "sunflower_seeds")
    save(seeds_model((96, 70, 44, 255), (130, 100, 64, 255), (176, 150, 120, 255)), "sunflower", "models",
         "roasted_seeds")
    save(bottle_model(), "sunflower", "models", "sunflower_oil")


if __name__ == "__main__":
    main()
