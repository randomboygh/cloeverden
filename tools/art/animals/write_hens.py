"""Draws the sheets of the hens' bundle (content/animals/chicken/sprites/creatures/hen.png, rooster.png, chick.png)
from the frames as letters: hen.py, rooster.py, chick.py, the breeds' colours in breeds.py.

    python3 -I -B write_hens.py

A sheet as Creatures reads it (content/animals/chicken/data/creatures.yaml): its columns are the rest, the walk's four
frames, the idle's three, the rooster's crow (`call`), sitting (`sit`: a hen awake on her eggs, then asleep; the others
asleep), the run's four, lying dead; its rows the side (drawn to the west, mirrored to face right), the front and the
back, once for each breed in the order of `breeds`. A bird in a frame stands on the cell's last row, its canvas in the
cell's middle.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(1, os.path.join(HERE, "..", ".."))
from PIL import Image  # noqa: E402
import breeds  # noqa: E402
import chick  # noqa: E402
import hand_art  # noqa: E402
import hen  # noqa: E402
import proto  # noqa: E402
import rooster  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "..", "content", "animals", "chicken", "sprites", "creatures")
# The order of `breeds` in creatures.yaml, the wild one first.
BREEDS = ["wild", "red", "white", "black", "speckled"]
VIEWS = ["w", "s", "n"]
# The drawn sitting frames have their eyes shut; the ones awake take these letters instead, by view.
AWAKE = {"w": ("YYbb", "YYeh"), "s": ("KbhBhbK", "KehBheK")}


def awake(rows, view):
    if view not in AWAKE:
        return rows
    shut, open_ = AWAKE[view]
    assert sum(shut in r for r in rows) == 1, (view, shut)
    return [r.replace(shut, open_) for r in rows]


def row(module, view, broods, crows):
    """The frames of a row of the sheet, left to right."""
    st = {k: v[view] for k, v in module.STATES}
    asleep = st["sit"][0]
    out = [st["idle"][0]] + st["walk"] + st["idle"][1:]
    if crows:
        # It crows sideways to the camera (Creatures): the other views have no frame of it.
        out += st["crow"] or [st["idle"][0]]
    out += [awake(asleep, view), asleep] if broods else [asleep]
    return out + st["run"] + st["death"]


def sheet(module, look, broods=False, crows=False):
    """The sheet of `module`'s bird; look(breed, frame) -> the frame and the palette it is drawn with."""
    rows = [[proto.render(*look(b, f)) for f in row(module, v, broods, crows)] for b in BREEDS for v in VIEWS]
    w = max(f.width for r in rows for f in r)
    w += w % 2
    h = max(f.height for r in rows for f in r)
    out = Image.new("RGBA", (w * len(rows[0]), h * len(rows)), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, f in enumerate(r):
            if VIEWS[y % len(VIEWS)] == "w":
                f = f.transpose(Image.FLIP_LEFT_RIGHT)
            out.alpha_composite(f, (x * w + (w - f.width) // 2, y * h + h - f.height))
    return out


os.makedirs(OUT, exist_ok=True)
for name, img in {
    "hen": sheet(hen, breeds.hen_of, broods=True),
    "rooster": sheet(rooster, breeds.rooster_of, crows=True),
    # The young are yellow whatever they grow up into.
    "chick": sheet(chick, lambda _b, f: (f, chick.PAL)),
}.items():
    path = os.path.join(OUT, name + ".png")
    hand_art.save(img, path)
    print(name, img.size)
