"""The marks on the boards of things set down (chests, tables, fences): knots, cracks, scratches, nails. A strip of
pictures BOARD_WIDE texels along the grain by BOARD_TALL across it, lettered by hand; the shader (world.gdshader,
`board_marks`) lays them on a board of the thing from the board's own first row, so none runs over to the next board."""
import numpy as np

from art import FLAT, NEUTRAL

BOARD_WIDE, BOARD_TALL = 8, 4

# Factors of the wood's colour by letter, from a knot's middle to a fresh scratch; a nail and its rust.
TONES = {
    "D": (0.55, 0.5, 0.48), "d": (0.7, 0.67, 0.66), "k": (0.82, 0.8, 0.79), "r": (0.91, 0.9, 0.89),
    "l": (1.09, 1.09, 1.1), "L": (1.2, 1.2, 1.2), "u": (0.88, 0.76, 0.64), "v": (0.94, 0.87, 0.8),
}
NAIL, NAIL_LIT = (70, 68, 72), (128, 126, 128)

# Knots first, then cracks and grain, then what use leaves: scratches, chips, dents, nails.
KNOTS = [
    ["..rkr...", ".rkDkr..", "..rkr...", "........"],
    [".rkkr...", "rkDDkrr.", ".rkkr...", "........"],
    ["...kd...", "..rrk...", "........", "........"],
    ["...rr...", "..kDk...", "..rdkr..", "...r...."],
    ["rkDDkr..", ".rkkr...", "........", "........"],
    [".dk.....", ".rr...d.", "......r.", "........"],
    ["....rr..", "...kDkr.", "...kdk..", "....r..."],
    ["..rkDk..", "...rkr..", "........", "........"],
]
GRAIN = [
    ["........", ".kddk...", "...lkkd.", "......l."],
    ["kdddkk..", "lll.....", "........", "........"],
    ["rrrr....", "..rrrrr.", "....rrr.", "........"],
    ["..rrrrr.", "rrrr....", "........", "..rrrr.."],
    ["........", "........", ".kkdk...", "..ll...."],
    ["rrr..rrr", "..rrrr..", "........", "rrrr...."],
    ["dk......", "ldk.....", "..kr....", "........"],
    ["........", "rkkkrr..", ".rrr....", "........"],
]
USED = [
    [".L......", "..Ll....", "....L...", ".....l.."],
    ["l.......", ".Lr.....", "..Lr....", "...l...."],
    [".LLl....", "..l.....", "........", "........"],
    ["...kk...", "..kdl...", "...l....", "........"],
    ["N.......", "u.......", "v.......", "........"],
    [".N....N.", ".u....v.", ".v......", "........"],
    ["....l...", "...L....", "..l.....", ".l......"],
    ["........", ".lL.....", "..Lll...", ".r......"],
]
MARKS = [KNOTS + GRAIN + USED + [row for row in KNOTS]]


def strip():
    """The marks side by side, a row of 256 texels a kind of thing."""
    out = np.zeros((BOARD_TALL * 4, 256, 4), np.uint8)
    out[..., :3], out[..., 3] = NEUTRAL, FLAT
    for j, row in enumerate(MARKS):
        for i, art in enumerate(row):
            assert len(art) == BOARD_TALL and all(len(line) == BOARD_WIDE for line in art), (j, i)
            for y, line in enumerate(art):
                for x, c in enumerate(line):
                    at = (j * BOARD_TALL + y, i * BOARD_WIDE + x)
                    if c == "N":
                        out[at] = (*NAIL, 255)
                    elif c != ".":
                        out[at] = (*(min(255, int(round(v * NEUTRAL))) for v in TONES[c]), FLAT)
    return out
