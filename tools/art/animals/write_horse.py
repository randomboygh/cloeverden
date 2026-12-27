"""Draws the sheets of the horse's bundle (content/animals/horse/sprites/creatures/horse.png, foal.png, horse_tack.png) from the
frames as letters: horse_side.py, horse_front.py, horse_back.py, foal.py; the coats and the kit in horse.py.

    python3 -I -B write_horse.py

A sheet as Creatures reads it (content/animals/horse/data/creatures.yaml): its columns are the animal standing, the walk's six
frames, the idle's six, the neigh's three (`call`), lying awake and asleep (`sit`), the gallop's six, the three of a blow and the
five of its death; its rows the side (facing right), the front and the back, once for each coat in the order of `breeds`. The
horse has 13 columns more (`ridden`): standing, the walk and the gallop under a rider from the front and from behind, saddled and
its head lower, so that the rider shows; from the side one rides on the ordinary frames, so there those columns hold the head
alone of the same frames from the front, drawn over the rider. horse_tack.png is what the saddle (three rows) and the saddle with
its bags (three more) lay over any coat in the same columns.
Drawn darker than it looks, for the game's sun (sheep_colours.day).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(1, os.path.join(HERE, "..", ".."))
from PIL import Image  # noqa: E402
import horse  # noqa: E402
import cattle  # noqa: E402
import foal  # noqa: E402
import hand_art  # noqa: E402
import horse_back as back  # noqa: E402
import horse_front as front  # noqa: E402
import horse_side as side  # noqa: E402
from sheep_colours import day  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "..", "content", "animals", "horse", "sprites", "creatures")
# The order of `breeds` in creatures.yaml, the wild one first.
BREEDS = ["wild", "bay", "chestnut", "pinto", "grey", "black"]
STATES = ["stand", "walk", "idle", "call", "lie", "run", "hurt", "death"]
BOTTOM = horse.GROUND + 2
# How far the head goes down under a rider, from the front and from behind.
LOWER = 7


def box(canvas):
    """The cells of the canvas the beast takes: the first column and row, the ones past the last."""
    cells = [(x, y) for y in range(cattle.H) for x in range(cattle.W) if canvas[y][x][0] != "."]
    return min(x for x, _ in cells), min(y for _, y in cells), max(x for x, _ in cells) + 1, max(y for _, y in cells) + 1


def row(view):
    """The frames of a view left to right."""
    return [canvas for state in STATES for canvas in view[state]]


def middle_of(view):
    """The column of the canvas that is the middle of the beast as it stands."""
    left, _, right, _ = box(view["stand"][0])
    return (left + right) // 2


def ridden(packed):
    """The three rows of the ridden columns: the head from the front, the front, the back."""
    k = {"gear": [front.PACK, front.SADDLE] if packed else [front.SADDLE], "over": [front.BRIDLE], "head": LOWER}
    fronts = [front.stand(**k)] + front.walk(**k) + front.run(**k)
    heads = []
    for canvas in fronts:
        top = min(y for y in range(cattle.H) for x in range(cattle.W) if canvas[y][x][0] == "x")
        by = top - cattle.OY - front.HEAD.y
        heads.append(cattle.frame([], [], [], [front.HEAD.moved(0, by), front.BRIDLE.moved(0, by)]))
    k = {"gear": [back.PACK, back.SADDLE] if packed else [back.SADDLE], "head": LOWER}
    return [heads, fronts, [back.stand(**k)] + back.walk(**k) + back.run(**k)]


def fit(rows, middles):
    """Half the width of a cell and its height, for all of `rows`."""
    half = top = 0
    for frames, middle in zip(rows, middles):
        for canvas in frames:
            left, up, right, down = box(canvas)
            assert down <= BOTTOM, ("below the ground", len(frames), frames.index(canvas), down - BOTTOM)
            half, top = max(half, middle - left, right - middle), max(top, BOTTOM - up)
    return half + 1, top + 1


def put(out, im, middle, cell, i, y):
    half, top = cell
    out.paste(im.crop((middle - half, BOTTOM - top, middle + half, BOTTOM)), (i * half * 2, y * top))


def sheet(rows, middles, cell):
    out = Image.new("RGBA", (cell[0] * 2 * len(rows[0]), cell[1] * 3 * len(BREEDS)))
    for b, breed in enumerate(BREEDS):
        inks = day(horse.COATS[breed])
        for r, (frames, middle) in enumerate(zip(rows, middles)):
            for i, canvas in enumerate(frames):
                im = cattle.picture(canvas, inks, horse.SPOTS.get(breed, {}))
                # From the side the ridden columns hold the head from the front, about that one's middle.
                put(out, im, middles[1] if r == 0 and i >= len(rows[0]) - 13 else middle, cell, i, b * 3 + r)
    return out


def tack(bare, geared, middles, cell):
    """What each row of `geared` has other than the one of `bare` it goes over."""
    out = Image.new("RGBA", (cell[0] * 2 * len(bare[0]), cell[1] * len(geared)))
    inks = day(horse.COATS["wild"])
    for r, frames in enumerate(geared):
        for i, canvas in enumerate(frames):
            under = bare[r % 3][i]
            over = [[a if a[0] != b[0] else (".", None) for a, b in zip(m, n)] for m, n in zip(canvas, under)]
            assert {c[0] for line in over for c in line} <= set(".kAaBbdRKNoQO"), "a coat's ink in the tack"
            put(out, cattle.picture(over, inks, {}), middles[1] if r % 3 == 0 and i >= len(frames) - 13 else middles[r % 3], cell, i, r)
    return out


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    views = [side.frames(), front.frames(), back.frames()]
    middles = [middle_of(v) for v in views]
    bare = [row(v) + under for v, under in zip(views, ridden(False))]
    looks = [
        [side.frames([side.SADDLE], [side.BRIDLE]), front.frames([front.SADDLE], [front.BRIDLE]), back.frames([back.SADDLE])],
        [
            side.frames([side.PACK, side.SADDLE], [side.BRIDLE]),
            front.frames([front.PACK, front.SADDLE], [front.BRIDLE]),
            back.frames([back.PACK, back.SADDLE]),
        ],
    ]
    geared = [row(v) + under for look, packed in zip(looks, (False, True)) for v, under in zip(look, ridden(packed))]
    cell = fit([r[:-13] for r in bare + geared] + [r[-13:] for r in bare + geared], middles * 3 + (middles[1:2] + middles[1:]) * 3)
    young = [foal.side(), foal.views(True), foal.views(False)]
    small = [middle_of(v) for v in young]
    small_rows = [row(v) for v in young]
    pictures = {
        "horse": sheet(bare, middles, cell),
        "horse_tack": tack(bare, geared, middles, cell),
        "foal": None,
    }
    size = fit(small_rows, small)
    out = Image.new("RGBA", (size[0] * 2 * 32, size[1] * 3 * len(BREEDS)))
    for b, breed in enumerate(BREEDS):
        for r, frames in enumerate(small_rows):
            for i, canvas in enumerate(frames):
                im = cattle.picture(canvas, day(horse.COATS[breed]), {})
                put(out, im, small[r], size, i, b * 3 + r)
    pictures["foal"] = out
    for name, img in pictures.items():
        hand_art.save(img, os.path.join(OUT, name + ".png"))
        print(name, img.size)
