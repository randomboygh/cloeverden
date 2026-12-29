"""The pieces of draughts and chess in the board's window (src/client/ui/things/board_look.gd), drawn as pixels and saved as
assets/ui/board_pieces.png: python3 tools/art/board/board_pieces.py

Turned pieces of light and dark wood (the user's pick 2026-12-29), W by H pixels each, a row for chess light, chess
dark, draughts light and draughts dark; under them the small signs of the chess pieces for the line of moves, white, to
be drawn in the colour of the words. A piece is letters from 1 (the lightest) to 5 (the darkest), O its outline.
"""
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "../../../assets/ui/board_pieces.png")
W, H = 17, 21
LIGHT = dict(zip("GO12345", ["3c2614", "3c2614", "fff4d6", "f0dcae", "d6b67c", "b08a54", "86643a"]))
DARK = dict(zip("GO12345", ["f0d9a8", "140b0a", "b07c56", "845638", "603a28", "452820", "301a16"]))

def blank(): return [["."] * W for _ in range(H)]
def lathe(rows, over=(), low=H - 1):
    """rows top down: (half width, shift of the shade); a turned thing lit from the upper left."""
    g = blank(); top = low - len(rows)
    for i, (h, s) in enumerate(rows):
        for dx in range(-h, h + 1):
            t = dx / max(h, 1)
            k = 2 if t < -0.55 else 1 if t < -0.05 else 2 if t < 0.3 else 3 if t < 0.75 else 4
            if h == 0: k = 2
            g[top + i][W // 2 + dx] = str(max(1, min(5, k + s)))
    for x, y, c in over: g[top + y][W // 2 + x] = c
    return outline(g)
def rows_of(text, low=H - 1):
    lines = [l for l in text.strip("\n").split("\n")]
    w = max(map(len, lines)); g = blank(); x0 = (W - w) // 2; y0 = low - len(lines)
    for y, l in enumerate(lines):
        for x, c in enumerate(l):
            if c not in ". ": g[y0 + y][x0 + x] = c
    return outline(g)
def outline(g):
    o = [r[:] for r in g]
    for y in range(H):
        for x in range(W):
            if g[y][x] == "." and any(0 <= y+b < H and 0 <= x+a < W and g[y+b][x+a] not in ".O" for a, b in ((1,0),(-1,0),(0,1),(0,-1))):
                o[y][x] = "O"
    return o

BASE = [(3, 0), (4, -1), (4, 1), (5, 0), (5, 2)]
A = {
 "pawn": lathe([(1,0),(2,0),(2,0),(2,1),(1,1),(3,-1),(1,1),(1,0),(2,0),(2,0),(3,0),(4,-1),(5,0),(5,2)]),
 "rook": lathe([(4,-1),(4,0),(4,1),(3,2),(3,0),(3,0),(3,0),(3,0),(3,0)] + BASE, [(-2,0,"."),(2,0,".")]),
 "bishop": lathe([(0,0),(1,0),(2,0),(3,0),(3,0),(2,1),(1,1),(3,-1),(1,1),(1,0),(2,0),(2,0)] + BASE, [(1,2,"O"),(0,3,"O"),(1,3,"3")]),
 "queen": lathe([(0,-1),(4,0),(4,0),(3,0),(3,1),(2,1),(3,-1),(1,1),(1,0),(1,0),(2,0),(2,0),(2,0)] + BASE, [(-3,1,"."),(-1,1,"."),(1,1,"."),(3,1,".")]),
 "king": lathe([(0,0),(1,-1),(0,0),(0,1),(4,-1),(4,0),(3,0),(2,1),(3,-1),(1,1),(1,0),(2,0),(2,0),(2,0)] + BASE),
 "knight": rows_of("""
....2.....
...121....
..11223...
.1122233..
112O22334.
1122223334
23.1122334
....122334
...1122334
...122334.
...22234..
..122334..
.11222334.
.22333445.
1112223345
3334444555
"""),
}
def disc(cx, top, rx, ry, thick):
    cells = {}
    for y in range(-ry, ry + 1):
        for x in range(-rx, rx + 1):
            if (x / (rx + .35)) ** 2 + (y / (ry + .35)) ** 2 <= 1: cells[(x, y)] = 1
    return cells
def discs(n):
    """A man (one disc) or a king (two, one on the other)."""
    g = blank(); rx, ry, th = 7, 5, 3; c = disc(0, 0, rx, ry, th)
    for k in range(n):
        cy = H - 2 - th - ry + 1 - k * (th + 1)
        for t in range(th, 0, -1):
            for (x, y) in c: g[cy + y + t][8 + x] = "3" if x < -3 else "4" if x < 3 else "5"
        for (x, y) in c:
            edge = (x, y - 1) not in c or (x - 1, y) not in c
            rim = (x, y + 1) not in c or (x + 1, y) not in c
            g[cy + y][8 + x] = "1" if edge else "3" if rim else "2"
        if k == n - 1:
            for (x, y) in c:
                r = (x / 7.3) ** 2 + (y / 5.3) ** 2
                if .30 < r < .52: g[cy + y][8 + x] = "3" if y < 0 or x < 0 else "1"
        # the seam between two stacked
        if k:
            for (x, y) in c:
                if (x, y + 1) not in c: g[cy + y + th + 1][8 + x] = "O"
    return outline(g)
D = {"man": discs(1), "dame": discs(2)}
# The signs in the line of moves, SW by SH pixels each.
SW, SH = 7, 7
SIGNS = {
    "pawn": ["...#...", "..###..", "..###..", "...#...", "..###..", ".#####.", "......."],
    "rook": [".#.#.#.", ".#####.", "..###..", "..###..", "..###..", ".#####.", "......."],
    "knight": ["..##...", ".####..", "#####..", "##.###.", "..####.", ".#####.", "......."],
    "bishop": ["...#...", "..#.#..", ".##.##.", ".#####.", "..###..", ".#####.", "......."],
    "queen": ["#..#..#", "#.###.#", "#######", ".#####.", "..###..", ".#####.", "......."],
    "king": ["...#...", "..###..", "...#...", ".#####.", "#######", ".#####.", "......."],
}
NAMES = ["pawn", "knight", "bishop", "rook", "queen", "king"]


def image(g, pal):
    im = Image.new("RGBA", (W, H))
    for y, r in enumerate(g):
        for x, c in enumerate(r):
            if c != ".":
                h = pal[c]; im.putpixel((x, y), tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) + (255,))
    return im


if __name__ == "__main__":
    sheet = Image.new("RGBA", (W * len(NAMES), H * 4 + SH))
    for row, (shapes, names) in enumerate([(A, NAMES), (D, ["man", "dame"])]):
        for dark, colours in enumerate([LIGHT, DARK]):
            for i, name in enumerate(names):
                sheet.paste(image(shapes[name], colours), (i * W, (row * 2 + dark) * H))
    for i, name in enumerate(NAMES):
        for y, line in enumerate(SIGNS[name]):
            for x, c in enumerate(line):
                if c == "#":
                    sheet.putpixel((i * SW + x, H * 4 + y), (255, 255, 255, 255))
    sheet.save(OUT)
