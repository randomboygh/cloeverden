"""The logical pixels a part of the logo is drawn on, and their way into SVG: whole-number rectangles only."""


def mix(a: str, b: str, t: float) -> str:
    """The tone between two of the palette's colours: a part needs no colour of its own beside the palette."""
    pa, pb = ([int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in (a, b))
    return "#%02X%02X%02X" % tuple(round(x + (y - x) * t) for x, y in zip(pa, pb))


class Grid:
    """Cells (x, y) -> colour; a later cell covers an earlier one."""

    def __init__(self) -> None:
        self.cells = {}

    def put(self, x: int, y: int, colour: str) -> None:
        self.cells[(x, y)] = colour

    def rect(self, x: int, y: int, w: int, h: int, colour: str) -> None:
        for j in range(y, y + h):
            for i in range(x, x + w):
                self.cells[(i, j)] = colour

    def sprite(self, rows: list, x: int, y: int, colours: dict, flip: bool = False) -> None:
        """Rows of letters; a letter `colours` does not know is left clear."""
        for j, row in enumerate(rows):
            for i, letter in enumerate(reversed(row) if flip else row):
                if letter in colours:
                    self.cells[(x + i, y + j)] = colours[letter]

    def outlined(self, width: int, colour: str) -> "Grid":
        """This drawing with an edge round it, its corners stepped."""
        out = Grid()
        out.cells = dict.fromkeys(grown(set(self.cells), width), colour)
        out.cells.update(self.cells)
        return out

    def svg(self, name: str, dx: int = 0, dy: int = 0) -> str:
        """A <g> with one path a colour, each made of the rectangles the colour's cells join into."""
        by_colour = {}
        for cell, colour in self.cells.items():
            by_colour.setdefault(colour, set()).add(cell)
        move = f' transform="translate({dx} {dy})"' if dx or dy else ""
        lines = [f'<g id="{name}"{move}>']
        for colour in sorted(by_colour):
            path = "".join(f"M{x} {y}h{w}v{h}h-{w}z" for x, y, w, h in boxes(by_colour[colour]))
            lines.append(f'  <path fill="{colour}" d="{path}"/>')
        return "\n".join(lines + ["</g>"])


def grown(cells: set, width: int) -> set:
    """The cells and those within `width` of them, by turns to the sides and to the corners too, so corners are stepped."""
    out = set(cells)
    for step in range(width):
        near = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        if step % 2:
            near += [(1, 1), (1, -1), (-1, 1), (-1, -1)]
        out |= {(x + i, y + j) for x, y in out for i, j in near}
    return out


def boxes(cells: set) -> list:
    """Rectangles that cover the cells once: runs along a row, equal runs of neighbour rows joined."""
    runs = {}
    for x, y in sorted(cells, key=lambda c: (c[1], c[0])):
        if (x - 1, y) not in cells:
            w = 1
            while (x + w, y) in cells:
                w += 1
            runs[(x, y)] = w
    out = []
    for (x, y), w in runs.items():
        if runs.get((x, y - 1)) == w:
            continue
        h = 1
        while runs.get((x, y + h)) == w:
            h += 1
        out.append((x, y, w, h))
    return out
