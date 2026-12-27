"""Makes fonts/CloeverdenSign.ttf, the letters of the sign, out of Jersey 20 (SIL OFL 1.1, fonts/OFL.txt): every letter
one cell wider in the middle and its strokes one cell thicker, set three cells apart, so the edges of neighbours are one.

    python3 tools/art/logo/make_font.py"""
import os

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

FONTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fonts")
FROM_CELL = 38
# Our cell in units, the cells of a letter's height and between two letters: letters of the font size 20 are 20 cells tall.
CELL, EM, APART = 50, 1000, 3
SPACE = 8
LETTERS = [c for c in range(0x21, 0x180)]


def cells_of(font: TTFont, name: str) -> set:
    """The cells inside a glyph's outline (all of its lines run along the cells), counted from its left edge."""
    glyphs = font.getGlyphSet()
    pen = DecomposingRecordingPen(glyphs)
    glyphs[name].draw(pen)
    edges, start, at = [], None, None
    for op, points in pen.value:
        if op == "moveTo":
            start = at = points[0]
        elif op == "closePath":
            edges.append((at, start))
        else:
            for p in points:
                edges.append((at, p))
                at = p
    upright = [(a[0], min(a[1], b[1]), max(a[1], b[1]), 1 if b[1] > a[1] else -1) for a, b in edges if a[0] == b[0] and a[1] != b[1]]
    if not upright:
        return set()
    left = min(e[0] for e in upright)
    out = set()
    for y in range(min(e[1] for e in upright) // FROM_CELL - 1, max(e[2] for e in upright) // FROM_CELL + 1):
        for x in range((max(e[0] for e in upright) - left) // FROM_CELL):
            px, py = left + (x + 0.5) * FROM_CELL, (y + 0.5) * FROM_CELL
            if sum(turn for ex, low, high, turn in upright if ex < px and low < py < high):
                out.add((x, y))
    return out


def broad(cells: set) -> set:
    wide = max(x for x, _ in cells) + 1
    if wide > 6:
        middle = wide // 2
        cells = {(x + (x >= middle), y) for x, y in cells} | {(middle, y) for x, y in cells if x == middle}
    return cells | {(x + 1, y) for x, y in cells}


def outline(cells: set) -> list:
    """The closed lines round the cells, the inside on the right hand as TrueType has it."""
    goes = {}
    for x, y in cells:
        for a, b, beside in (((x, y), (x, y + 1), (x - 1, y)), ((x, y + 1), (x + 1, y + 1), (x, y + 1)),
                             ((x + 1, y + 1), (x + 1, y), (x + 1, y)), ((x + 1, y), (x, y), (x, y - 1))):
            if beside not in cells:
                goes.setdefault(a, []).append(b)
    out = []
    while goes:
        start = at = min(goes)
        line, way = [], None
        while at in goes:
            nexts = goes[at]
            # Where two cells touch by a corner the line keeps to its own cell: it turns right.
            to = nexts[0] if len(nexts) == 1 else next(n for n in nexts if (n[0] - at[0], n[1] - at[1]) == (way[1], -way[0]))
            nexts.remove(to)
            if not nexts:
                del goes[at]
            turn = (to[0] - at[0], to[1] - at[1])
            if turn != way:
                line.append(at)
            at, way = to, turn
            if at == start:
                break
        out.append(line)
    return out


def main() -> None:
    old = TTFont(os.path.join(FONTS, "Jersey20-Regular.ttf"))
    names = old.getBestCmap()
    empty = TTGlyphPen(None).glyph()
    glyphs, widths, letters = {".notdef": empty, "space": empty}, {".notdef": (500, 0), "space": (SPACE * CELL, 0)}, {0x20: "space"}
    for code in LETTERS:
        cells = cells_of(old, names[code]) if code in names else set()
        if not cells:
            continue
        cells = broad(cells)
        pen, name = TTGlyphPen(None), "u%04X" % code
        for line in outline(cells):
            pen.moveTo((line[0][0] * CELL, line[0][1] * CELL))
            for x, y in line[1:]:
                pen.lineTo((x * CELL, y * CELL))
            pen.closePath()
        glyphs[name], letters[code] = pen.glyph(), name
        widths[name] = ((max(x for x, _ in cells) + 1 + APART) * CELL, 0)
    made = FontBuilder(EM, isTTF=True)
    made.setupGlyphOrder(list(glyphs))
    made.setupCharacterMap(letters)
    made.setupGlyf(glyphs)
    made.setupHorizontalMetrics(widths)
    made.setupHorizontalHeader(ascent=1300, descent=-300)
    made.setupNameTable({"familyName": "Cloeverden Sign", "styleName": "Regular", "copyright": "%s; changed for Cloeverden" %
                         old["name"].getDebugName(0), "licenseDescription": old["name"].getDebugName(13),
                         "licenseInfoURL": "https://openfontlicense.org", "fullName": "Cloeverden Sign",
                         "psName": "CloeverdenSign-Regular"}, mac=False)
    made.setupOS2(sTypoAscender=1300, sTypoDescender=-300, usWinAscent=1300, usWinDescent=300)
    made.setupPost()
    # The same file from the same letters.
    made.font["head"].created = made.font["head"].modified = old["head"].modified
    made.font.recalcTimestamp = False
    made.save(os.path.join(FONTS, "CloeverdenSign.ttf"))


if __name__ == "__main__":
    main()
