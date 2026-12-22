"""The layers in the walls of each kind of ground: LEVELS factors of the wall's colour, one a texel of height. The
shader takes them by the height in the world, bent a little, so that a layer runs on along the whole side of a hill."""
import random

import numpy as np

LEVELS = 256
PLAIN = np.ones((LEVELS, 3))


def layers(kind, thick, tones, seam=1.0, seams=0.0):
    """Layers `thick` (least, most) texels, each of one of `tones` {factor: how often} and never as the one over it, a
    seam of the shade `seam` under a share `seams` of them."""
    r = random.Random(kind)
    out, last = [], None
    while len(out) < LEVELS:
        tone = r.choices(list(tones), list(tones.values()))[0]
        if tone == last:
            continue
        last = tone
        out += [np.array(tone)] * r.randint(*thick)
        if r.random() < seams:
            out[-1] = out[-1] * seam
    return np.array(out[:LEVELS])


LAYERS = {
    # Hardly seen lenses, sandier and darker.
    "soil": layers("soil", (4, 13), {(1, 1, 1): 5, (0.93, 0.92, 0.91): 2, (1.06, 1.05, 1.02): 2}),
    "rock": layers("rock", (4, 12), {(1, 1, 1): 5, (0.94, 0.94, 0.95): 3, (1.05, 1.05, 1.04): 3, (0.97, 0.95, 0.93): 1},
                   (0.9, 0.9, 0.91), 0.25),
    "sand": layers("sand", (2, 8), {(1, 1, 1): 5, (0.95, 0.94, 0.92): 3, (1.05, 1.04, 1.03): 3, (1.0, 0.94, 0.86): 1}),
    # A canyon's bands: cream, rust and dark red.
    "clay": layers("clay", (3, 11), {(1, 1, 1): 5, (1.13, 1.15, 1.15): 2, (1.05, 0.95, 0.9): 2, (0.88, 0.83, 0.82): 2,
                                     (1.18, 1.22, 1.22): 0.6}, (0.92, 0.9, 0.9), 0.3),
    "ice": layers("ice", (3, 11), {(1, 1, 1): 5, (0.92, 0.96, 0.98): 3, (1.07, 1.04, 1.02): 3, (0.86, 0.93, 0.97): 1}),
    "snow": layers("snow", (3, 9), {(1, 1, 1): 5, (0.95, 0.96, 0.98): 3, (1.05, 1.04, 1.03): 2, (0.95, 0.93, 0.9): 1}),
    "salt": layers("salt", (3, 9), {(1, 1, 1): 5, (0.92, 0.9, 0.87): 3, (1.13, 1.13, 1.14): 2}),
    "peat": layers("peat", (3, 10), {(1, 1, 1): 5, (0.87, 0.86, 0.86): 3, (1.09, 1.07, 1.02): 2}),
    # Falls of many years, some black, some ochre.
    "ash": layers("ash", (2, 9), {(1, 1, 1): 5, (0.88, 0.87, 0.87): 3, (1.09, 1.08, 1.07): 3, (0.74, 0.72, 0.72): 1,
                                  (1.06, 0.98, 0.86): 1}),
    "mycelium": layers("mycelium", (4, 12), {(1, 1, 1): 5, (0.93, 0.92, 0.92): 2, (1.06, 1.05, 1.04): 2}),
    "reef": layers("reef", (4, 11), {(1, 1, 1): 5, (0.93, 0.92, 0.92): 3, (1.05, 1.03, 1.0): 2}),
}
# Turf and moss lie on soil. Basalt stands in columns and scree lies as it fell: no layers (PLAIN).
LAYERS["turf"] = LAYERS["moss"] = LAYERS["soil"]
