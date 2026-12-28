"""Draws the sheets of the nine wild beasts of beasts.py (content/animals/<beast>/sprites/creatures/<beast>.png) from their
parts as letters, moved by beast_moves.py.

    python3 -I -B write_beasts.py [bear fox ...]

A sheet as Creatures reads it (the beast's data/creatures.yaml): its rows are the side (facing right), the front and the back,
its columns the states of STATES. The beast stands in the cell's middle, the outline under its paws on the cell's last row.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(1, os.path.join(HERE, "..", ".."))
from PIL import Image  # noqa: E402
import hand_art  # noqa: E402
from beast_kit import bounds, picture  # noqa: E402
from beast_moves import FRAMES  # noqa: E402
from beasts import PALETTES  # noqa: E402

CONTENT = os.path.join(HERE, "..", "..", "..", "content", "animals")
# The squirrel and the hedgehog have too little health to limp (Wildlife.LIMP_LEAST).
SMALL = ["stand", "walk", "idle", "kneel", "sleep", "run", "hurt", "death"]
QUIET = ["stand", "walk", "idle", "limp", "kneel", "sleep", "run", "hurt", "death"]
FIGHTS = ["stand", "walk", "idle", "attack", "limp", "kneel", "sleep", "run", "hurt", "death"]
STATES = {
    "bear": FIGHTS,
    "bear_cub": QUIET,
    # It fights for its fawn alone.
    "deer": FIGHTS,
    "fawn": QUIET,
    "boar": FIGHTS,
    "piglet": QUIET,
    "fox": QUIET,
    "rabbit": QUIET,
    "squirrel": SMALL,
    "cat": FIGHTS,
    "hedgehog": SMALL,
    # Its leap is the game's (`hops`: it lifts the frog itself), so its frames are those in the air alone, set on the
    # ground; nobody strikes it.
    "frog": ["stand", "leap", "idle"],
}
# The bundle of a young one is its mother's.
BUNDLES = {"bear_cub": "bear", "fawn": "deer", "piglet": "boar"}
# The drawings one under another in a sheet, a coat each (`breeds`).
LOOKS = {"deer": ["deer", "doe"]}


def leaps(moves):
    """The frog leaping off, stretched in the air, reaching for the ground and down, all set on the ground."""
    ground = bounds(moves["stand"])[3]
    out = []
    for frame in (moves["walk"][3], moves["walk"][5], moves["walk"][8], moves["walk"][9]):
        up = ground - bounds([frame])[3]
        out.append({(x, y + up): c for (x, y), c in frame.items()})
    return out


def write(name):
    rows = []
    for look in LOOKS.get(name, [name]):
        for moves in FRAMES[look]:
            left, _top, right, ground = bounds(moves["stand"])
            frames = [f for state in STATES[name] for f in (leaps(moves) if state == "leap" else moves[state])]
            rows.append((frames, (left + right) // 2, ground))
    half, high = 0, 0
    for frames, middle, ground in rows:
        left, top, right, bottom = bounds(frames)
        assert bottom == ground, (name, "a frame off the ground")
        half = max(half, middle - left, right - middle)
        high = max(high, ground - top)
    sheet = Image.new("RGBA", (half * 2 * len(rows[0][0]), high * len(rows)), (0, 0, 0, 0))
    for v, (frames, middle, ground) in enumerate(rows):
        for i, frame in enumerate(frames):
            cell = picture(frame, PALETTES[name], (middle - half, ground - high, middle + half, ground))
            sheet.paste(cell, (i * half * 2, v * high))
    hand_art.save(sheet, os.path.join(CONTENT, BUNDLES.get(name, name), "sprites", "creatures", name + ".png"))
    print(name, sheet.size, "%d frames of %dx%d" % (len(rows[0][0]), half * 2, high))


for beast in sys.argv[1:] or STATES:
    write(beast)
