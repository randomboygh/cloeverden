"""The tops of blocks of cut basalt (`wear: block`): six-sided slabs whose joints come out at the open edges of a top on the
joints of the walls under them, and lie as they please inside. A picture of 8 by 8 texels for each top there can be: which
of its edges are open, whether its cell and its level are even.

The slabs lie in rows a cell deep, every other row half a slab on. The line between two rows goes up and down by three
texels; near an open edge it is bent, or a row cut short, till what crosses the edge does so at a wall's joint."""
import random

import numpy as np

CELL = 8
ACROSS, DOWN = 32, 4  # pictures a row (the open edges N 1, S 2, W 4, E 8, then the same for odd columns) and rows of them
# How far down the line over a row lies in the eight columns from the row's upright joint on; the same in a row cut short.
LINE = [3, 2, 1, 0, 0, 0, 1, 2]
SHORT = [2, 1, 1, 0, 0, 0, 1, 1]
BASE, JOINT = np.array([79.0, 80.3, 88.0]) * 1.08, np.array([38.3, 38.3, 43.4]) * 1.15
TONES = [1.0, 1.12, 0.92, 1.05]


def upright(row):
    """The column of the upright joints of the slabs of `row`: the walls' of an even level (7) or of an odd one (3)."""
    return 3 if row & 1 else 7


def line(row, x, cell, edges, wall):
    """Where in column `x` of a cell of row `cell` the slabs of `row` begin, in texels down from that row's own cell; None where
    they do not within the cell. `wall`: the texel of a cell the joints of the walls stand at."""
    north, south, west, east = edges
    from_joint = (x - upright(row)) % CELL
    # Whether the cell's own row comes to the edge with its joints beside the wall's. A wall a cell thick takes the other row
    # then, so that it always shows slabs whole.
    beside = upright(cell) != wall
    if north and south and not beside:
        from_joint = (from_joint + CELL // 2) % CELL
        beside = True
    if row == cell + 1 and south:
        return SHORT[from_joint] - 3 if beside else None
    if row == cell and north:
        return SHORT[from_joint] + 1 if beside else None
    # The wall's level joint, a texel over the row's cell or in the middle of it.
    to = -1 if wall == 7 else 3
    if west and east:
        return to + (-1 if upright(row) == 7 else 1) * min(x, 7 - x, 2)

    def free(at):
        return LINE[(at - upright(row)) % CELL] - 1

    if (west and x < 4) or (east and x > 3):
        end, inner, deep = (0, 3, x) if x < 4 else (7, 4, 7 - x)
        if abs(free(end) - to) <= 1:
            return to if deep == 0 else free(x)
        if abs(free(inner) - to) <= 1:
            return to
        return to + max(-deep, min(deep, free(x) - to))
    return free(x)


def draw(edges, column, cell, wall, r):
    """One top, 8 by 8 texels: its joints, a lit texel under each line, its slabs each of a tone."""
    out = np.zeros((CELL, CELL, 4), np.uint8)
    out[..., 3] = 255
    turned = edges[0] and edges[1] and upright(cell) == wall
    for x in range(CELL):
        begins = {row: line(row, x, cell, edges, wall) for row in (cell + 1, cell)}
        for z in range(CELL):
            row, under = cell - 1, 99
            for k, at in begins.items():
                if at is not None and z >= at + CELL * (k - cell):
                    row, under = k, z - at - CELL * (k - cell)
                    break
            if row == cell - 1 and begins[cell] is None:
                row = cell
            joint = upright(row + 1 if turned else row)
            if under == 0 or (x == joint and not (x == 7 and edges[3])):
                colour = JOINT * r.uniform(0.97, 1.03)
            else:
                slab = (column * CELL + x - joint - 1) // CELL
                tone = TONES[(slab % 2 * 3 + row % 2 * 5) % 4] * (1.25 if under == 1 else 1.0)
                colour = BASE * tone * (0.88 if r.random() < 0.05 else 1.0) * r.uniform(0.98, 1.02)
            out[z, x, :3] = np.clip(np.round(colour), 0, 255)
    return out


def strip():
    out = np.zeros((DOWN * CELL, ACROSS * CELL, 4), np.uint8)
    for down in range(DOWN):
        for across in range(ACROSS):
            edges = [across >> k & 1 for k in range(4)]
            y, x = down * CELL, across * CELL
            r = random.Random(f"slab{across}.{down}")
            out[y:y + CELL, x:x + CELL] = draw(edges, across >> 4, down & 1, 3 if down & 2 else 7, r)
    return out
