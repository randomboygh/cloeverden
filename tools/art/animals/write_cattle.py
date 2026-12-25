"""Draws the sheets of the cow's bundle (content/animals/cow/sprites/creatures/cow.png, bull.png, calf.png) from the frames as
letters: cattle_side.py, cattle_front.py, cattle_back.py (the cow and the bull), calf.py; the coats and the kit in cattle.py,
their patches in cattle_spots.py.

    python3 -I -B write_cattle.py

A sheet as Creatures reads it (content/animals/cow/data/creatures.yaml): its columns are the animal standing, the walk's six
frames, the idle's six (it grazes, chews, drives off the flies), of the bull the five of its blow with the horns (in the first
it paws the ground), the moo's three (`call`), lying awake and asleep (`sit`), the gallop's six, the three of a blow and the
five of its death; its rows the side (facing right), the front and the back, once for each coat in the order of `breeds`, and
for the cow all those once for each look of the udder (`wool_looks`): full, just milked. A beast stands on the cell's last row,
the middle of its body in the cell's middle. Drawn darker than it looks, for the game's sun (sheep_colours.day).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(1, os.path.join(HERE, "..", ".."))
from PIL import Image  # noqa: E402
import calf  # noqa: E402
import cattle  # noqa: E402
import cattle_back as back  # noqa: E402
import cattle_front as front  # noqa: E402
import cattle_side as side  # noqa: E402
import cattle_spots  # noqa: E402
import hand_art  # noqa: E402
from sheep_colours import day  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "..", "content", "animals", "cow", "sprites", "creatures")
# The order of `breeds` in creatures.yaml, the wild one first.
BREEDS = ["wild", "pied", "red_pied", "fawn", "belted"]
STATES = ["stand", "walk", "idle", "butt", "moo", "lie", "run", "hurt", "death"]
BOTTOM = cattle.GROUND + 2


def box(canvas):
    """The cells of the canvas the beast takes: the first column and row, the ones past the last."""
    cells = [(x, y) for y in range(cattle.H) for x in range(cattle.W) if canvas[y][x][0] != "."]
    return min(x for x, _ in cells), min(y for _, y in cells), max(x for x, _ in cells) + 1, max(y for _, y in cells) + 1


def row(view):
    """The frames of a view left to right, and the column of the canvas that is the middle of the beast as it stands."""
    left, _, right, _ = box(view["stand"][0])
    return [canvas for state in STATES for canvas in view.get(state, [])], (left + right) // 2


def sheet(looks, coats):
    """The sheet of the `looks` one under another, each the frames of the side, the front and the back."""
    drawn = [[row(view) for view in views] for views in looks]
    half = top = 0
    for frames, middle in (r for views in drawn for r in views):
        for canvas in frames:
            left, up, right, down = box(canvas)
            assert down <= BOTTOM, "below the ground"
            half, top = max(half, middle - left, right - middle), max(top, BOTTOM - up)
    half, top = half + 1, top + 1
    count = len(drawn[0][0][0])
    out = Image.new("RGBA", (half * 2 * count, top * 3 * len(BREEDS) * len(looks)))
    y = 0
    for views in drawn:
        for breed in BREEDS:
            inks = day(coats[breed])
            for frames, middle in views:
                assert len(frames) == count
                for i, canvas in enumerate(frames):
                    im = cattle.picture(canvas, inks, cattle_spots.SPOTS[breed])
                    out.paste(im.crop((middle - half, BOTTOM - top, middle + half, BOTTOM)), (i * half * 2, y))
                y += top
    return out


def grown(name):
    """The three views of the cow, of the cow just milked or of the bull."""
    return [side.frames(side.BEASTS[name]), front.frames(front.BEASTS[name]), back.frames(back.BEASTS[name])]


os.makedirs(OUT, exist_ok=True)
for name, img in {
    "cow": sheet([grown("cow"), grown("milked")], cattle.COATS),
    "bull": sheet([grown("bull")], cattle.BULLS),
    "calf": sheet([[calf.side(), calf.front(), calf.back()]], cattle.COATS),
}.items():
    hand_art.save(img, os.path.join(OUT, name + ".png"))
    print(name, img.size)
