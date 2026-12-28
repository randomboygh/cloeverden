#!/usr/bin/env python3
"""Draws the voxel models (a row of 16x16 slices, the lowest first) of what a storm washes up on the sea's shore
(Storms.wash_up): a piece of driftwood of the "Flotsam" bundle (content/resources/flotsam; a crooked bough bleached
silver-grey by salt and sun, its bark gone, a broken stub of a branch on it), a tangle of seaweed (olive-brown ribbons
lying flat in loops, a few round bladders on them) and the seashell of the "Finds" bundle (content/materials/finds;
a ribbed fan, pale pink). The icons in the items' style are drawn by tools/art/make_icons.gd
(tools/art/icons/icon_nature_art.gd). Run from the repo:
    python3 tools/art/resources/flotsam.py
Everything is written again; a picture named in the bundle's `hand` list is left as it is.
"""
import math
import os
import sys

from PIL import Image

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, TOOLS)
import hand_art  # noqa: E402

CONTENT = os.path.join(TOOLS, "..", "content")

WOOD = (150, 142, 132, 255)  # driftwood, bleached grey
WOOD_LIT = (196, 188, 174, 255)  # its sunlit top
WOOD_DARK = (104, 96, 90, 255)  # its shade and cracks
WOOD_END = (176, 150, 112, 255)  # the broken ends, still a little brown inside
KELP = (92, 98, 40, 255)  # seaweed, olive
KELP_LIT = (138, 146, 58, 255)  # its wet shine
KELP_DARK = (58, 62, 26, 255)  # its shade
BLADDER = (150, 126, 50, 255)  # the round bladders
SHELL = (216, 168, 152, 255)  # the seashell, pale pink
SHELL_LIT = (240, 208, 192, 255)  # its ribs
SHELL_DARK = (168, 120, 106, 255)  # the grooves between them
SHELL_HINGE = (130, 92, 84, 255)  # the hinge


def save(img, *path):
    path = os.path.join(CONTENT, *path)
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


# The bough: a crooked line of three segments from the lower left to the upper right, thinning to its tip,
# and a short stub of a branch off its middle.
BOUGH = [(1.5, 12.0), (6.0, 9.5), (10.0, 8.0), (14.8, 3.5)]
STUB = ((7.6, 9.0), (6.0, 5.2))


def driftwood(level, x, y):
    px, py = x + 0.5, y + 0.5
    best, along = 9.0, 0.0
    for i in range(len(BOUGH) - 1):
        d, t = seg_dist(px, py, *BOUGH[i], *BOUGH[i + 1])
        if d < best:
            best, along = d, (i + t) / (len(BOUGH) - 1)
    radius = 1.9 - 0.8 * along
    sd, st = seg_dist(px, py, *STUB[0], *STUB[1])
    stub = sd <= 0.95 - 0.3 * st
    if level == 0:
        if best <= radius or stub:
            end = along < 0.04 or along > 0.97 or (stub and st > 0.85)
            if end:
                return WOOD_END
            return WOOD_DARK if (x * 3 + y) % 7 == 0 else WOOD
        return None
    if level == 1:
        if best <= radius - 0.7 or (stub and st < 0.5 and sd < 0.5):
            if along < 0.04 or along > 0.97:
                return WOOD_END
            # A crack running along the grain now and then.
            if (x + 2 * y) % 9 == 0:
                return WOOD_DARK
            return WOOD_LIT if px + py < 16.5 else WOOD
        return None
    return None


# The seaweed: three ribbons wandering in loops over a patch of sand, each a line of a sine about a base direction.
RIBBONS = [
    ((1.5, 10.5), (14.5, 9.5), 1.5, 0.0),
    ((3.0, 4.5), (11.5, 14.0), 1.3, 1.7),
    ((4.0, 3.0), (14.5, 5.5), 1.1, 3.1),
]
BLADDERS = [(5.2, 10.3), (9.6, 9.0), (7.2, 8.4), (11.5, 5.0), (10.2, 11.4)]


def seaweed(level, x, y):
    px, py = x + 0.5, y + 0.5
    if level == 0:
        for (ax, ay), (bx, by), amp, ph in RIBBONS:
            length = math.hypot(bx - ax, by - ay)
            ux, uy = (bx - ax) / length, (by - ay) / length
            u = (px - ax) * ux + (py - ay) * uy
            v = -(px - ax) * uy + (py - ay) * ux
            if 0.0 <= u <= length and abs(v - amp * math.sin(u * 0.7 + ph)) < 1.2:
                return KELP_LIT if (x + y) % 4 == 0 else (KELP_DARK if (x * 5 + y) % 6 == 0 else KELP)
        return None
    if level == 1:
        for bx, by in BLADDERS:
            if math.hypot(px - bx, py - by) < 1.0:
                return BLADDER
    return None


def seashell(level, x, y):
    # A fan: a half disc opening from the hinge at the bottom, ribs running out from it.
    hx, hy = 8.0, 12.2
    px, py = x + 0.5, y + 0.5
    dx, dy = px - hx, hy - py
    r = math.hypot(dx, dy)
    a = math.atan2(dx, dy)  # 0 straight up
    edge = 6.2 - 0.6 * abs(a)
    if dy < -0.6 or r > edge or abs(a) > 1.45:
        if level == 0 and abs(dx) < 1.6 and -1.6 <= dy <= 0.4:
            return SHELL_HINGE
        return None
    rib = math.cos(a * 9.0) > 0.1
    if level == 0:
        return SHELL_DARK if r > edge - 0.8 else (SHELL if rib else SHELL_DARK)
    if level == 1 and r < edge - 1.6 and r > 1.2:
        return SHELL_LIT if rib else None
    return None


def main():
    save(slices(2, driftwood), "resources", "flotsam", "models", "driftwood.png")
    save(slices(2, seaweed), "resources", "flotsam", "models", "seaweed.png")
    save(slices(2, seashell), "materials", "finds", "models", "seashell.png")


if __name__ == "__main__":
    main()
