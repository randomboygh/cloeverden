"""Prototype: draws the sheets of the fishing float, one a look."""
import sys
from PIL import Image

WIDE, TALL = 12, 14
OVER = 9          # rows of a cell over the water
LEANS = (-2, -1, 0, 1, 2)
DIPS = range(-2, 9)
P = {
 'k': (52, 40, 48), 'b': (94, 58, 36), 'B': (156, 102, 58), 'c': (205, 154, 96),
 'R': (217, 41, 36), 'r': (250, 112, 80), 'D': (158, 24, 40),
 'W': (247, 244, 232), 'G': (190, 200, 210), 'g': (138, 158, 174),
 'o': (255, 170, 48), 'O': (236, 116, 32), 'y': (255, 226, 120),
}
# rows, and how many of them are over the water while it is calm
LOOKS = {
 'A': (5, [".b.", "rRD", "RDD", "WWG", "WWG", "GGg", ".k."]),
 'B': (5, ["..b..", ".rRD.", "rRRRD", "WWWWG", ".WWG.", "..g..", "..k.."]),
 'C': (5, [".o.", ".k.", "rRD", "WWG", "RRD", ".W.", ".g."]),
 'D': (5, [".r.", ".R.", "cBb", "cBb", "BBb", ".b.", ".k."]),
}

def pixels(look, lean, dip):
    """{(x, row from the water, 0 the first under it): colour}"""
    calm, rows = LOOKS[look]
    wide = len(rows[0])
    out = {}
    for j, r in enumerate(rows):
        up = calm - 1 - j            # rows over the water while calm, 0 the one on it
        shift = round(lean * up / max(1, calm - 1) + (0.001 if lean > 0 else -0.001))
        for i, c in enumerate(r):
            if c != '.':
                out[i - wide // 2 + shift, -(up + 1) + dip] = P[c]
    return out

def cell(look, lean, dip, under):
    im = Image.new("RGBA", (WIDE, TALL), (0, 0, 0, 0))
    for (x, y), c in pixels(look, lean, dip).items():
        if (y >= 0) != under:
            continue
        if 0 <= x + WIDE // 2 < WIDE and 0 <= y + OVER < TALL:
            im.putpixel((x + WIDE // 2, y + OVER), c + (255,))
    return im

def sheet(look):
    n = len(LEANS) * len(DIPS) * 2
    im = Image.new("RGBA", (WIDE * n, TALL), (0, 0, 0, 0))
    i = 0
    for lean in LEANS:
        for dip in DIPS:
            for under in (False, True):
                im.paste(cell(look, lean, dip, under), (i * WIDE, 0))
                i += 1
    return im

if __name__ == "__main__":
    for k in LOOKS:
        sheet(k).save("/tmp/float/sheets/%s.png" % k)
    # A look at them all.
    bg = (74, 128, 150)
    Z = 8
    for k in LOOKS:
        big = Image.new("RGB", (len(DIPS) * (WIDE + 1), len(LEANS) * (TALL + 1)), (0, 0, 0))
        for a, lean in enumerate(LEANS):
            for b, dip in enumerate(DIPS):
                t = Image.new("RGB", (WIDE, TALL), bg)
                u = cell(k, lean, dip, True)
                for y in range(TALL):
                    for x in range(WIDE):
                        c = u.getpixel((x, y))
                        if c[3]:
                            m = [v * f for v, f in zip(c[:3], (0.62, 0.86, 0.92))]
                            t.putpixel((x, y), tuple(int(p * 0.5 + q * 0.5) for p, q in zip(bg, m)))
                o = cell(k, lean, dip, False)
                t.paste(o, (0, 0), o)
                big.paste(t, (b * (WIDE + 1), a * (TALL + 1)))
        big.resize((big.width * Z, big.height * Z), 0).save("/tmp/float/sheets/%s_look.png" % k)
