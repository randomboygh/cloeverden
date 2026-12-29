#!/usr/bin/env python3
"""Draws the voxel models (a row of 16x16 slices, the lowest first) of the fossils of the "Finds" bundle
(content/materials/finds) that are set down as curios: a fossil bone (a thighbone gone brown with the stone, lying
on its side, a knob at each end) and a leaf's imprint (a flat slab split open, a fern frond pressed dark into its
top). The ammonite's model is drawn by tools/art/make_curio_art.py; the icons in the items' style by
tools/art/make_icons.gd (tools/art/icons/icon_material_art.gd). Run from the repo:
    python3 tools/art/finds/fossils.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import math
import os
import sys

from PIL import Image

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
import hand_art  # noqa: E402

BUNDLE = os.path.join(TOOLS, "..", "content", "materials", "finds")

BONE = (150, 128, 96, 255)  # the fossil bone, brown with the stone
BONE_LIT = (196, 176, 140, 255)  # its lit top
BONE_DARK = (106, 90, 70, 255)  # its shade
SLAB = (120, 114, 118, 255)  # the slab of grey stone
SLAB_LIT = (150, 144, 146, 255)  # its top
SLAB_EDGE = (92, 86, 92, 255)  # its split edge
PRINT = (80, 66, 50, 255)  # the frond pressed into it
PRINT_VEIN = (58, 48, 38, 255)  # its middle vein


def save(img, *path):
    path = os.path.join(BUNDLE, *path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    hand_art.save(img, path)
    print(os.path.relpath(path))


def slices(levels, paint):
    img = Image.new("RGBA", (16 * levels, 16), (0, 0, 0, 0))
    for level in range(levels):
        for y in range(16):
            for x in range(16):
                c = paint(level, x, y)
                if c:
                    img.putpixel((level * 16 + x, y), c)
    return img


def seg_dist(px, py, ax, ay, bx, by):
    """Distance from point p to segment a-b, and how far along it (0..1) the nearest point lies."""
    dx, dy = bx - ax, by - ay
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px - ax - t * dx, py - ay - t * dy), t


def bone(level, x, y):
    px, py = x + 0.5, y + 0.5
    d, _ = seg_dist(px, py, 4.0, 12.0, 12.0, 4.0)
    # The shaft, and two knobs at each end.
    knobs = [(3.2, 11.0), (5.0, 12.8), (11.0, 3.2), (12.8, 5.0)]
    k = min(math.hypot(px - kx, py - ky) for kx, ky in knobs)
    if level == 0:
        if d <= 1.4 or k <= 1.6:
            return BONE_DARK if (x + y) % 5 == 0 else BONE
        return None
    if d <= 0.9 or k <= 1.1:
        return BONE_LIT if px + py < 16.0 or (x + y) % 3 else BONE
    return None


def leaf(level, x, y):
    px, py = x + 0.5, y + 0.5
    # A rough oval slab, a little longer than wide.
    r = ((px - 8.0) / 6.8) ** 2 + ((py - 8.2) / 5.6) ** 2
    if r > 1.0:
        return None
    if level == 0:
        return SLAB_EDGE if r > 0.8 else SLAB
    # The frond: a vein from the lower left to the upper right, pairs of leaflets slanting
    # forward off both sides of it, shorter towards the tip (a herringbone).
    u = ((px - 3.0) + (12.0 - py)) / math.sqrt(2.0)  # along the vein
    v = ((px - 3.0) - (12.0 - py)) / math.sqrt(2.0)  # across it
    length = 12.0
    if 0.0 <= u <= length:
        if abs(v) < 0.55:
            return PRINT_VEIN
        reach = 3.0 * (1.0 - 0.75 * u / length)
        # A leaflet leaves the vein every 1.6 texels and runs forward at a slant.
        if abs(v) <= reach and (u - abs(v) * 0.6) % 2.0 < 0.9:
            return PRINT
    return SLAB_LIT if r < 0.85 else SLAB


def main():
    save(slices(2, bone), "models", "fossil_bone.png")
    save(slices(2, leaf), "models", "leaf_fossil.png")


if __name__ == "__main__":
    main()
