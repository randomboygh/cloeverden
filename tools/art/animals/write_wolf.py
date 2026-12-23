"""Draws the wolf's sheet (content/animals/wolf/sprites/creatures/wolf.png) from its frames as letters: wolf_side.py,
wolf_front.py, wolf_back.py, the coats and the kit in wolf.py.

    python3 -I -B write_wolf.py

A sheet as Creatures reads it (content/animals/wolf/data/creatures.yaml): its columns are the standing wolf, the walk's six
frames, the idle's six (it sniffs at the ground, then looks at us or about), the bite's five (the first also as it warns one
off), the howl's six (`call`), asleep (`sit`), the gallop's six, the three of a blow and the five of its death; its rows the
side (facing right), the front and the back, once for each coat in the order of `breeds`. The wolf stands on the cell's last
row, in the cell's middle.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(1, os.path.join(HERE, "..", ".."))
from PIL import Image  # noqa: E402
import hand_art  # noqa: E402
import wolf  # noqa: E402
import wolf_back  # noqa: E402
import wolf_front  # noqa: E402
import wolf_side  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "..", "content", "animals", "wolf", "sprites", "creatures", "wolf.png")
# The order of `breeds` in creatures.yaml, the usual one first.
BREEDS = ["grey", "black", "brown", "white"]
# The columns: the states and how many frames each has.
STATES = {"stand": 1, "walk": 6, "idle": 6, "bite": 5, "howl": 6, "sleep": 1, "run": 6, "hurt": 3, "death": 5}
# What of the canvas a cell takes: as much to the left of the middle as to the right, down to the outline under the paws.
LEFT, TOP, RIGHT, BOTTOM = 1, 3, wolf.W - 1, wolf.GROUND + 2


def row(view):
    """The frames of a row of the sheet, left to right."""
    out = []
    for state, count in STATES.items():
        frames = view.FRAMES[state]
        assert len(frames) == count, (view.__name__, state, len(frames))
        for canvas in frames:
            cells = [(x, y) for y in range(wolf.H) for x in range(wolf.W) if canvas[y][x] != "."]
            assert all(LEFT <= x < RIGHT and TOP <= y < BOTTOM for x, y in cells), (view.__name__, state, "cut by the cell")
        out += frames
    return out


views = [row(v) for v in (wolf_side, wolf_front, wolf_back)]
w, h = RIGHT - LEFT, BOTTOM - TOP
sheet = Image.new("RGBA", (w * len(views[0]), h * len(views) * len(BREEDS)), (0, 0, 0, 0))
for b, breed in enumerate(BREEDS):
    for v, frames in enumerate(views):
        for i, canvas in enumerate(frames):
            sheet.paste(wolf.picture(canvas, breed).crop((LEFT, TOP, RIGHT, BOTTOM)), (i * w, (b * len(views) + v) * h))
hand_art.save(sheet, OUT)
print("wolf", sheet.size, "%d frames of %dx%d" % (len(views[0]), w, h))
