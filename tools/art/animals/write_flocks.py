"""Draws the sheets of the birds of the flocks into content/animals/flocks/sprites/creatures/: on the ground and the water
(goose.png, crane.png, swan.png, from the letters of goose.py, crane.py, swan.py) and in the air (<bird>_flight.png, from the
bodies of flight_birds.py as flight_view.py sees them).

    python3 -I -B write_flocks.py [another folder]

On the ground as Creatures reads it (content/animals/flocks/data/creatures.yaml): the columns are the rest, its head let down
and three frames of feeding, the walk's four, a cry (`call`), asleep (`sit`), dead; the rows the side (to the right), the front,
the back. In the air (`aloft`): the rows are the ways of flight_view.WAYS, then its shadow from above for each; the columns
`beats` wing beats, a glide, `brakes` beats of coming down with its feet out. Takes numpy, a few seconds.
"""
import os
import sys
from math import pi
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(1, os.path.join(HERE, "..", ".."))
import numpy as np  # noqa: E402
from PIL import Image  # noqa: E402

import crane  # noqa: E402
import flight_birds  # noqa: E402
import flight_view  # noqa: E402
import goose  # noqa: E402
import hand_art  # noqa: E402
import swan  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "..", "content", "animals", "flocks", "sprites", "creatures")
BIRDS = {"goose": (goose, flight_birds.Goose), "crane": (crane, flight_birds.Crane), "swan": (swan, flight_birds.Swan)}
BEATS, BRAKES = 8, 4
COLUMNS = BEATS + 1 + BRAKES


def frame(job):
    name, plan, way, i = job
    kind, yaw = BIRDS[name][1], flight_view.WAYS[way]
    if i < BEATS:
        bird = kind(yaw, 2 * pi * i / BEATS, plan=plan)
    elif i == BEATS:
        bird = kind(yaw, glide=True, plan=plan)
    else:
        bird = kind(yaw, 2 * pi * (i - BEATS - 1) / BRAKES + 0.3, lands=True, plan=plan)
    a = flight_view.letters(bird.scene, outlined=not plan)
    if plan:
        # Its shadow: one tone.
        return np.where(a != flight_view.EMPTY, ord("k"), flight_view.EMPTY).astype(np.uint8)
    return np.roll(a, -bird.lift, 0)


def flight(name, pool):
    """The sheet of bird `name` in the air: the smallest frame all of its frames fit, the bird's middle in the middle of it."""
    frames = pool.map(frame, [(name, plan, way, i) for plan in (False, True) for way in range(len(flight_view.WAYS)) for i in range(COLUMNS)])
    middle = flight_view.SIZE // 2
    half_w = half_h = 0
    for f in frames:
        ys, xs = np.nonzero(f != flight_view.EMPTY)
        half_w = max(half_w, middle - xs.min(), xs.max() + 1 - middle)
        half_h = max(half_h, middle - ys.min(), ys.max() + 1 - middle)
    w, h = 2 * half_w, 2 * half_h
    out = Image.new("RGBA", (w * COLUMNS, h * 2 * len(flight_view.WAYS)))
    for n, f in enumerate(frames):
        cut = f[middle - half_h:middle + half_h, middle - half_w:middle + half_w]
        out.paste(flight_view.picture(cut, BIRDS[name][1].PAL), (n % COLUMNS * w, n // COLUMNS * h))
    return out


def main():
    folder = sys.argv[1] if len(sys.argv) > 1 else OUT
    with Pool() as pool:
        for name in BIRDS:
            for part, im in ((name, BIRDS[name][0].sheet()), (name + "_flight", flight(name, pool))):
                hand_art.save(im, os.path.join(folder, part + ".png"))


if __name__ == "__main__":
    main()
