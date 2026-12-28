"""How far feet, bodies and heads are moved through a round of steps, for any number of frames: the walk, the run, the limp and
the bobbing with them. beast_moves.py, small_moves.py and small_birds.py take their frames from here, so all animals move alike.

`t` is the share of the round gone, 0..1; a foot is (how far ahead in shares of the reach, how many rows up).
"""
from math import cos, pi, sin

# The frames of a round of the walk and the limp, of the run, and of the walk and the run of those with very short legs.
WALK, RUN, SHORT = 12, 10, 8
# The share of a round of the walk a foot stands on the ground, going back under the body at an even pace.
STANDS = 0.6
# How much farther a foot reaches in the walk than the animal's measure says.
LONGER = 1.3
# The gallop by six moments of a round: the fore feet, the hind feet, the body and the head on top of it from the side.
RUN_FORE = [(1.8, 0), (0.8, 0), (-0.6, 0), (-1.8, 0), (-1.2, 2), (0.6, 2)]
RUN_HIND = [(-1.8, 0), (-1.2, 2), (0.4, 2), (1.8, 0), (0.8, 0), (-0.6, 0)]
RUN_BODY = [-2, -1, 0, -1, -2, -2]
RUN_HEAD = [1, 2, 1, 0, 0, 0]
RUN_TAIL = [-1, 0, 1, 1, 0, -1]
# The same from the front and from behind: how high the left and the right foot are, the body, the head.
END_LEFT = [0, 0, 2, 3, 3, 1]
END_RIGHT = [1, 0, 0, 2, 3, 2]
END_BODY = [-1, 0, 0, -1, -2, -2]
END_HEAD = [1, 1, 1, 0, 0, 0]
# The limp: how much lower the body and the head are on the bad leg.
LIMP_BODY = [1, 0, 0, 1, 1, 0]
LIMP_HEAD = [2, 1, 0, 1, 2, 1]


def rounds(n):
    """The moments of the `n` frames of a round."""
    return [i / n for i in range(n)]


def between(keys, t):
    """The value at `t` between the `keys` spread over a round, numbers or pairs of them."""
    at = t % 1.0 * len(keys)
    a, b, k = keys[int(at) % len(keys)], keys[(int(at) + 1) % len(keys)], at % 1.0
    if isinstance(a, tuple):
        return tuple(p + (q - p) * k for p, q in zip(a, b))
    return a + (b - a) * k


def whole(keys, t):
    return round(between(keys, t))


def foot(t):
    """A foot in the walk: on the ground from ahead to behind, then up and forward in a soft arc."""
    t %= 1.0
    if t < STANDS:
        return (1 - 2 * t / STANDS) * LONGER, 0
    s = (t - STANDS) / (1 - STANDS)
    return -cos(pi * s) * LONGER, round(2 * sin(pi * s) ** 0.8)


def feet(t):
    """The four feet in the walk, each a quarter of a round after the one before it: hind, fore, far hind, far fore."""
    return foot(t + 0.25), foot(t), foot(t + 0.75), foot(t + 0.5)


def gallop(t):
    """The same in the run; the far ones land a little after the near ones."""
    pair = lambda keys, late: (lambda q: (q[0], round(q[1])))(between(keys, t + late))
    return pair(RUN_HIND, 0), pair(RUN_FORE, 0), pair(RUN_HIND, 0.08), pair(RUN_FORE, 0.08)


def bob(t):
    """The body in the walk: up a row as it goes over a foot, twice a round."""
    return -1 if cos(4 * pi * (t - 0.2)) > 0.2 else 0


def nod(t):
    """The head on top of the body: it follows a little later, so it seems to float."""
    return (1 if cos(4 * pi * (t - 0.05)) > 0.2 else 0) - bob(t)


def wag(t):
    """The tail from side to side."""
    return round(1.2 * sin(2 * pi * t))


def sway(t):
    """The tail up and down, once a round."""
    return round(0.5 + 0.5 * sin(2 * pi * t - 0.6))
