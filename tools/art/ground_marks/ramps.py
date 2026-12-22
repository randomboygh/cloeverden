"""The layers of the walls: per kind 256 levels, a factor of the wall's colour each."""
import random
import numpy as np
from marks_lib import *  # noqa


def layers(seed, n, thick, tones, seam=None, seam_p=0.35, noise=0.0):
    """`n` levels of layers `thick` (least, most) texels, each of one of `tones` [(factor, weight)], a dark or a light
    seam between some of them."""
    r = random.Random(seed)
    out, last = [], None
    ks, ws = [np.ones(3) * np.array(t[0]) for t in tones], [t[1] for t in tones]
    while len(out) < n:
        while True:
            i = r.choices(range(len(ks)), ws)[0]
            if i != last or len(ks) == 1:
                break
        last = i
        t = r.randint(*thick)
        c = ks[i] * (1 + r.uniform(-noise, noise))
        for k in range(t):
            out.append(c)
        if seam is not None and r.random() < seam_p:
            out[-1] = c * np.array(seam)
    return np.array(out[:n])


N = 256
RAMPS = {
    "none": np.ones((N, 3)),
    # Soil: hardly seen lenses, sandier and darker.
    "soil": layers("soil", N, (4, 13), [((1, 1, 1), 5), ((0.93, 0.92, 0.91), 2), ((1.06, 1.05, 1.02), 2)]),
    "rock": layers("rock", N, (4, 12), [((1, 1, 1), 5), ((0.94, 0.94, 0.95), 3), ((1.05, 1.05, 1.04), 3), ((0.97, 0.95, 0.93), 1)], (0.9, 0.9, 0.91), 0.25),
    "sand": layers("sand", N, (2, 8), [((1, 1, 1), 5), ((0.95, 0.94, 0.92), 3), ((1.05, 1.04, 1.03), 3), ((1.0, 0.94, 0.86), 1)]),
    # Clay: a canyon's bands, cream, rust and dark red.
    "clay": layers("clay", N, (3, 11), [((1, 1, 1), 5), ((1.13, 1.15, 1.15), 2), ((1.05, 0.95, 0.9), 2), ((0.88, 0.83, 0.82), 2), ((1.18, 1.22, 1.22), 0.6)], (0.92, 0.9, 0.9), 0.3),
    "basalt": np.ones((N, 3)),
    "ice": layers("ice", N, (3, 11), [((1, 1, 1), 5), ((0.92, 0.96, 0.98), 3), ((1.07, 1.04, 1.02), 3), ((0.86, 0.93, 0.97), 1)]),
    "snow": layers("snow", N, (3, 9), [((1, 1, 1), 5), ((0.95, 0.96, 0.98), 3), ((1.05, 1.04, 1.03), 2), ((0.95, 0.93, 0.9), 1)]),
    "salt": layers("salt", N, (3, 9), [((1, 1, 1), 5), ((0.92, 0.9, 0.87), 3), ((1.13, 1.13, 1.14), 2)]),
    "peat": layers("peat", N, (3, 10), [((1, 1, 1), 5), ((0.87, 0.86, 0.86), 3), ((1.09, 1.07, 1.02), 2)]),
    # Ash: falls of many years, some black, some ochre.
    "ash": layers("ash", N, (2, 9), [((1, 1, 1), 5), ((0.88, 0.87, 0.87), 3), ((1.09, 1.08, 1.07), 3), ((0.74, 0.72, 0.72), 1), ((1.06, 0.98, 0.86), 1)]),
    "scree": np.ones((N, 3)),
    "mycelium": layers("mycelium", N, (4, 12), [((1, 1, 1), 5), ((0.93, 0.92, 0.92), 2), ((1.06, 1.05, 1.04), 2)]),
    "turf": None, "moss": None,
    "reef": layers("reef", N, (4, 11), [((1, 1, 1), 5), ((0.93, 0.92, 0.92), 3), ((1.05, 1.03, 1.0), 2)]),
}
RAMPS["turf"] = RAMPS["moss"] = RAMPS["soil"]
