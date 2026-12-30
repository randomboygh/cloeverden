"""The ready patterns of the mosaic tiles (content/tools/mosaic, backlog 2ad item 6): each a grid of letters, a letter a
pebble, by its stone (STONES). Run after a change; it writes the `canvas_patterns` of the tiles into the bundle's items.yaml
(the text of a picture: src/shared/game/people/picture.gd), nothing else of it:
  python3 tools/art/things/mosaic_patterns.py
"""
import math
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
ITEMS = os.path.join(ROOT, "content", "tools", "mosaic", "data", "items.yaml")
STONES = {"w": "white", "g": "grey", "k": "black", "r": "red", "y": "yellow", "t": "teal", "e": "green", "v": "violet"}


def grid(n, f):
    return ["".join(f(x, y) for x in range(n)) for y in range(n)]


def sym4(quarter):
    """A quarter made whole by mirrors."""
    top = [r + r[::-1] for r in quarter]
    return top + top[::-1]


# Borders, 8x8: they run along x with no seam, their dark edge to the wall.
MEANDER = ["rrrrrrrr", "wwwwwwww", "kkkkkkwk", "wwwwwkwk", "wkkkwkwk", "wkwwwkwk", "wkwkkkwk", "wkwwwwwk"]
ROPE = ["kkkkkkkk", "wwwwwwww", "wryywttw", "ryywrttt", "yywrrwtt", "wtrryyww", "wwwwwwww", "kkkkkkkk"]
SAW = ["kkkkkkkk", "yyyyyyyy", "rwwwwwwr", "rrwwwwrr", "rrrwwrrr", "rrrrrrrr", "yyyyyyyy", "kkkkkkkk"]
WAVE = ["kkkkkkkk", "wwwwwwww", "wwtttwww", "wttwwtww", "tttwwwww", "ttttwwwt", "tttttttt", "kkkkkkkk"]


def corner(edge, middle):
    """A square block for a border's corner."""
    def f(x, y):
        d = int(max(abs(x - 3.5), abs(y - 3.5)) + .5)
        return edge if d == 4 or d == 0 else middle if d == 2 else "w"
    return grid(8, f)


def checker(a, b):
    return grid(8, lambda x, y: a if (x // 4 + y // 4) % 2 else b)


def star(a, b, c, bg="w"):
    def f(x, y):
        u, v = abs(x - 7.5), abs(y - 7.5)
        m, d = max(u, v), u + v
        if d > 12.5:
            return a if d > 13.5 else c
        square, tilted = m < 5, d < 7.5
        if not (square or tilted):
            return c if (m < 6 and min(u, v) < 6 or d < 8.5) else bg
        if d < 2:
            return "w"
        if d < 3.5:
            return c
        return b if square and tilted else a
    return grid(16, f)


def scales(rings):
    def f(x, y):
        best = 9.0
        for row in range(-1, 4):
            for k in range(-1, 3):
                d = math.hypot(x + .5 - k * 16 - (8 if row % 2 else 0), y + .5 - row * 8)
                if d < 8.6 and best == 9.0:
                    best = d
        return rings[0] if best > 7.4 else rings[1] if best > 5.6 else rings[2] if best > 3.6 else rings[3] if best > 1.6 else rings[0]
    return grid(16, f)


FLOWER = sym4(["kwwwwwww", "wwwwwwwr", "wwewwwrr", "wweewwry", "wwweewry", "wwwwewrr", "wwrrrwwr", "wrryyrry"])
FISH = ["wwwwwwwwwwwwwwww", "wwwwwwwwwwwwwwww", "wwwwwwwkkkwwwwww", "wwwwwwkttykwwwww", "wwkwwkttttykkwww", "wkykkttwtttttkww",
        "wkyytttttwttwtkw", "wwkyyttwttttttyk", "wwkyyttttwttttyk", "wkyytttwtttttykw", "wkykkyyttttyykww", "wwkwwkyyyyykkwww",
        "wwwwwwkyykwwwwww", "wwwwwwwkkwwwwwww", "wwtttwwwwtttwwww", "tttwtttttwwttttt"]


def medal(a, b, ring, leaf):
    def f(x, y):
        u, v = x - 15.5, y - 15.5
        r, angle = math.hypot(u, v), math.degrees(math.atan2(v, u)) % 360
        if r < 3.3:
            return b if r < 2.2 else "k"
        if r < 10.4:
            s = (angle + 22.5) % 45 - 22.5
            if abs(s) * r * math.pi / 180 < (10.4 - r) * .42:
                return a if s > 0 else b
            s = angle % 45 - 22.5
            if r < 8 and abs(s) * r * math.pi / 180 < (8 - r) * .45:
                return "k" if s > 0 else "g"
            return "w"
        if r < 11.5:
            return "k"
        if r < 14.6:
            return ring if int(angle / 360 * 32) % 2 else "w"
        if r < 15.8:
            return "k"
        d = abs(abs(u) - 15.5) + abs(abs(v) - 15.5)
        return a if d < 3 else b if d < 4.4 else leaf if d < 6 and abs(abs(u) - abs(v)) < 2 else "w"
    return grid(32, f)


# The tile -> its patterns in the order its window shows them.
PATTERNS = {
    "mosaic_small": [MEANDER, ROPE, SAW, WAVE, corner("k", "r"), corner("k", "t"), corner("k", "y"), checker("w", "k")],
    "mosaic": [star("r", "y", "k"), star("t", "e", "k"), scales("kwtw"), scales("wryr"), FLOWER, FISH],
    "mosaic_large": [medal("r", "y", "t", "e"), medal("t", "e", "v", "y")],
}


def text(rows):
    """The picture's text: the stones in the order of STONES, a letter a pebble, always the middle shade."""
    used = [c for c in STONES if any(c in r for r in rows)]
    digits = "0123456789abcdefghijklmnopqrstuvwxyz"
    return ",".join("tools:%s_pebbles" % STONES[c] for c in used) + ";" + "".join(digits[2 + 3 * used.index(c)] for r in rows for c in r)


def main():
    lines = [l for l in open(ITEMS, encoding="utf-8").read().split("\n") if not l.startswith("  canvas_patterns:")]
    out, record = [], ""
    for line in lines:
        out.append(line)
        if line.startswith("- id: "):
            record = line[6:].strip()
        if record in PATTERNS and line.startswith("  canvas_height:"):
            for rows in PATTERNS[record]:
                assert all(len(r) == len(rows) for r in rows), record
            out.append("  canvas_patterns: [%s]" % ", ".join('"%s"' % text(p) for p in PATTERNS[record]))
    open(ITEMS, "w", encoding="utf-8").write("\n".join(out))


if __name__ == "__main__":
    main()
