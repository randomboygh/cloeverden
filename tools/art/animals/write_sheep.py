"""Draws the sheets of the sheep's bundle (content/animals/sheep/sprites/creatures/sheep.png, ram.png, lamb.png) from the
frames as letters: sheep.py (the ewe and the ram), lamb.py, the flock's colours in sheep_colours.py.

    python3 -I -B write_sheep.py

A sheet as Creatures reads it (content/animals/sheep/data/creatures.yaml): its columns are the rest, the walk's four
frames, the idle's three (it grazes), the bleat, lying awake and asleep, the run's four, lying dead; its rows the side
(drawn to the west, mirrored to face right), the front and the back, once for each breed in the order of `breeds`, and for
the ewe and the ram all those once for each look of the wool (`wool_looks`): the whole fleece, half grown, just shorn.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(1, os.path.join(HERE, "..", ".."))
from PIL import Image  # noqa: E402
import hand_art  # noqa: E402
import lamb  # noqa: E402
import proto  # noqa: E402
import sheep  # noqa: E402
import sheep_colours as colours  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "..", "content", "animals", "sheep", "sprites", "creatures")
COLUMNS = ["rest", "walk", "idle", "call", "lie", "run", "dead"]
VIEWS = 3


def rows(views, palettes):
    """The rows of one look: each of `views` (the frames of each of COLUMNS) in each palette."""
    return [[proto.render(f, colours.day(p)) for k in COLUMNS for f in v[k]] for p in palettes for v in views]


def sheet(looks):
    """The sheet of the rows of all `looks`, one under another."""
    all_rows = [r for look in looks for r in look]
    w = max(f.width for r in all_rows for f in r)
    w += w % 2
    h = max(f.height for r in all_rows for f in r)
    out = Image.new("RGBA", (w * len(all_rows[0]), h * len(all_rows)), (0, 0, 0, 0))
    for y, r in enumerate(all_rows):
        for x, f in enumerate(r):
            if y % VIEWS == 0:
                f = f.transpose(Image.FLIP_LEFT_RIGHT)
            out.alpha_composite(f, (x * w + (w - f.width) // 2, y * h + h - f.height))
    return out


def grown(ram):
    """The sheet of the ewe or the ram: the three looks of its wool."""
    return sheet([rows((sheep.views_w(st, ram), sheep.views_s(st, ram), sheep.views_s(st, ram, True)), colours.FLOCK)
                  for st in sheep.STAGES])


os.makedirs(OUT, exist_ok=True)
for name, img in {
    "sheep": grown(False),
    "ram": grown(True),
    "lamb": sheet([rows((lamb.views_w(), lamb.views_s(), lamb.views_s(True)), colours.LAMB)]),
}.items():
    hand_art.save(img, os.path.join(OUT, name + ".png"))
    print(name, img.size)
