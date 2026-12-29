#!/usr/bin/env python3
"""Draws the marks that keep the world's tiles from repeating, content/core/textures/ground_marks.png: the stones, cracks,
roots and lichens strewn over natural ground and the layers in its walls, the ores' faces, the marks on winter's snow, on
beds and on the boards of things, what each land strews over its turf (README.md here). Run from the repo:

    python3 tools/art/ground_marks/make_ground_marks.py
    python3 tools/art/ground_marks/make_ground_marks.py --sheet <out.png> [kind ...]   # the marks on their tiles, x4

The picture is 256 texels wide: LAYER_ROWS rows of the walls' layers, one a kind in the order of Mat.MARKS, then
KIND_ROWS rows a kind of ground (not for `none`): four large tops and four large walls 32 texels square, under them eight
small tops and eight small walls 16 square. Then the ores, ores.TALL rows each: a piece for tops, beside it one for walls.
Then the kinds of tops only, KIND_ROWS rows each with eight large pictures and sixteen small: the season's snow, the beds;
LAYER_ROWS rows of the boards' marks; as those of tops only, each land's; the tops of six-sided slabs (slabs.py). PixelTextures lays it all under the tiles of
the terrain atlas, world.gdshader (`ground_marks`, `wall_layer`, `ore_texel`, `board_look`) takes it from there.
"""
import os
import random
import re
import sys

import numpy as np
from PIL import Image, ImageDraw

import beds
import cold
import lands
import ores
import rock
import sand
import slabs
import snowfall
import soil
import things
from art import NEUTRAL
from layers import LAYERS, LEVELS, PLAIN

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import hand_art  # noqa: E402

OUT = os.path.join(ROOT, "content", "core", "textures", "ground_marks.png")
DRAWN = {**soil.KINDS, **rock.KINDS, **sand.KINDS, **cold.KINDS}
# The kinds after the ores, of tops only, as the snowfall's before them: eight large pictures and sixteen small.
LATER = {"bed": beds}
LAYER_ROWS, KIND_ROWS = 16, 48
# A material of each kind, for the sheet.
TILES = {
    "soil": "core/textures/dirt", "turf": "core/textures/grass", "moss": "plants/moss/textures/moss_ground",
    "sand": "resources/soil/textures/sand", "clay": "resources/soil/textures/clay", "rock": "core/textures/stone",
    "basalt": "resources/volcanic/textures/basalt", "ice": "resources/snow/textures/ice",
    "snow": "resources/snow/textures/snow", "salt": "resources/salt/textures/salt",
    "peat": "resources/peat/textures/peat", "ash": "resources/volcanic/textures/ash",
    "scree": "resources/stone/textures/scree", "mycelium": "resources/caves/textures/mycelium",
    "reef": "materials/coral/textures/reef",
}


def kinds():
    """The kinds in the order of their rows: Mat.MARKS."""
    with open(os.path.join(ROOT, "src", "shared", "content", "materials.gd"), encoding="utf-8") as f:
        return re.findall(r'"(\w+)"', re.search(r"^const MARKS := \[([^\]]*)\]", f.read(), re.M).group(1))


def picture():
    names = [k for k in kinds() if k not in ores.ORES and k not in LATER]
    under = LAYER_ROWS + KIND_ROWS * (len(names) - 1)
    later = under + ores.TALL * len(ores.ORES)
    boards = later + KIND_ROWS * (1 + len(LATER))
    strewn = boards + LAYER_ROWS
    out = np.zeros((strewn + KIND_ROWS * len(lands.LANDS) + slabs.DOWN * slabs.CELL, LEVELS, 4), np.uint8)
    out[:LAYER_ROWS, :] = NEUTRAL
    for row, kind in enumerate(names):
        out[row, :, :3] = np.clip(np.round(LAYERS.get(kind, PLAIN) * NEUTRAL), 0, 255)
        if kind == "none":
            continue
        y = LAYER_ROWS + KIND_ROWS * (row - 1)
        top_small, top_large, wall_small, wall_large = DRAWN[kind]
        # (A seed of its own for each: a changed drawing leaves the others as they were.)
        for n, (draw, slot) in enumerate([(top_large, "tl"), (wall_large, "wl")]):
            for i in range(4):
                x = (n * 4 + i) * 32
                out[y:y + 32, x:x + 32] = draw(i, random.Random(f"{kind}{slot}{i}")).rgba()
        for n, (draw, slot) in enumerate([(top_small, "ts"), (wall_small, "ws")]):
            for i in range(8):
                x = (n * 8 + i) * 16
                out[y + 32:y + 48, x:x + 16] = draw(i, random.Random(f"{kind}{slot}{i}")).rgba()
    for n, kind in enumerate(ores.ORES):
        out[under + n * ores.TALL:under + (n + 1) * ores.TALL] = np.concatenate(ores.draw(kind), axis=1)
    for n, (kind, art) in enumerate([("snowfall", snowfall), *LATER.items()]):
        y = later + n * KIND_ROWS
        for i in range(8):
            out[y:y + 32, i * 32:i * 32 + 32] = art.top_large(i, random.Random(f"{kind}tl{i}")).rgba()
        for i in range(16):
            out[y + 32:y + 48, i * 16:i * 16 + 16] = art.top_small(i, random.Random(f"{kind}ts{i}")).rgba()
    out[boards:strewn] = things.strip()
    for n, land in enumerate(lands.LANDS):
        out[strewn + n * KIND_ROWS:strewn + (n + 1) * KIND_ROWS] = lands.draw(land)
    out[-slabs.DOWN * slabs.CELL:] = slabs.strip()
    return out


def sheet(marks, names, scale=4):
    """The marks of the kinds `names` on the tiles of their materials, one kind under another."""
    out = Image.new("RGB", (LEVELS * scale, (KIND_ROWS + 6) * scale * len(names)), (24, 24, 28))
    for n, kind in enumerate(names):
        tile = np.asarray(Image.open(os.path.join(ROOT, "content", TILES[kind] + ".png")).convert("RGB")).astype(float)
        ground = np.concatenate([np.tile(tile[:, k * 16:k * 16 + 16], (3, 8, 1)) for k in (0, 1)], axis=1)
        y = LAYER_ROWS + KIND_ROWS * (kinds().index(kind) - 1)
        m = marks[y:y + KIND_ROWS].astype(float)
        drawn = np.where(m[..., 3:] == 255, m[..., :3], np.clip(ground * m[..., :3] / NEUTRAL, 0, 255))
        at = (KIND_ROWS + 6) * scale * n
        out.paste(Image.fromarray(drawn.astype(np.uint8)).resize((LEVELS * scale, KIND_ROWS * scale), Image.NEAREST),
                  (0, at + 5 * scale))
        ImageDraw.Draw(out).text((4, at + 4), "%s: tops, then walls" % kind, fill=(240, 236, 224))
    return out


def main(args):
    marks = picture()
    if args[:1] == ["--sheet"]:
        sheet(marks, args[2:] or list(TILES)).save(args[1])
        print(args[1])
        return
    hand_art.save(Image.fromarray(marks), OUT)
    print(os.path.relpath(OUT))


if __name__ == "__main__":
    main(sys.argv[1:])
