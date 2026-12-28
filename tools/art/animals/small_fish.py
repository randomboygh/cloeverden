"""The fish and the butterfly.

A fish is drawn once from the side and once from above, as rows of letters without its outline (inks.py): the frames of its
tail beating are those drawings swayed, the leap of the salmon on their run is the same bent along a curved spine, the outline
put round last. `build(name)` gives the side (facing right), coming at the camera and going away, the last two seen from above,
as the camera looks down on a river. A row: still, eight of the tail beating, then the fins stirring or, of the salmon on their
run, those of the leap (LEAP: rising, over the top, falling).
"""

import math

from small_kit import frame, half, outlined, rows

# The leap by the way its middle points and how its back is bent (degrees), rising, over the top and falling.
LEAP = ((52, -26), (36, 6), (18, 40), (0, 58), (-18, 40), (-36, 6), (-52, 26))
# Still, then a round of the beat of the tail.
BEATS = (None,) + tuple(i / 8 for i in range(8))


def half_rows(text):
    """A fish from above, of its left half with the middle column last."""
    return half(0, 0, text)[2]


FISH = {
    # It has no eyes, and no colour but that of its blood under the skin.
    "cave_fish": (
        rows("""
....fff.....
f..ssssss...
ff.lllllllss
.fflwlwlllso
ff.wwwwwwwo.
f...ff.f....
"""),
        half_rows("""
..o
.sl
.ll
fsl
f.l
.ls
.ls
..s
..l
.fl
.ff
"""),
    ),
    "perch": (
        rows("""
....ff.f...
f.sslslss..
ffmDmDmDmEe
.fmDmDmDmml
f.wwwwwwww.
....f..f...
"""),
        half_rows("""
..l
.el
.ll
fDD
.ls
.DD
.ls
.DD
..l
.fl
.ff
"""),
    ),
    "roach": (
        rows("""
.....ff...
f..ssss...
fflmlmlmEe
.fmwmwmmmm
f.wwwwwww.
...f..f...
"""),
        half_rows("""
..l
.el
.sl
fsl
.sl
.sl
.sl
..l
.fl
.ff
"""),
    ),
    "pike": (
        rows("""
...ff.........
f.ssllssslss..
fflmslmslmlEel
.fmslmslmslmmmw
f..wwwwwwwwww.
...ff...f.....
"""),
        half_rows("""
..m
..l
.el
.sl
fll
.sl
.ls
.sl
.ls
.sl
.ll
f.l
.fl
.ff
"""),
    ),
    "salmon": (
        rows("""
......ff....
f..slslslss.
fflDlDllDlEe
.fmmpmpmmmmw
f..wwwwwwww.
....f..f....
"""),
        half_rows("""
..l
.el
.ll
fDl
.sl
.lD
.sl
.Dl
.sl
..l
.fl
.ff
"""),
    ),
    "cod": (
        rows("""
...ff.ff.ff..
f.slDlslDlss.
fflDmlDmlDlEe
.fmlmmlmmlmmmw
f.wwwwwwwwwww
...ff..f...v.
"""),
        half_rows("""
..l
.el
.lD
fsl
.Dl
.ls
.lD
.sl
.Dl
..l
.fl
.ff
"""),
    ),
    "parrotfish": (
        rows("""
...pppppp..
p.sslsslls.
ppslmslmsEe
ppmsmmsmmmmoo
p.mlmmlmmmo
..wwwwwwww.
....pppp...
"""),
        half_rows("""
...o
..el
..ll
p.sl
psls
.lsl
.sls
..ll
...l
..pl
..pp
"""),
    ),
    "catfish": (
        rows("""
......ff.......
f....sslls.....
ffllllllllllEe.
.fmDmmDmmDmmlell
f..mwmwwwwwwwmm
..ffff...f..v.v
"""),
        half_rows("""
v..l
.vll
..el
.sll
fsll
..sl
..lD
..sl
..lD
...l
...l
...l
..fl
..ff
"""),
    ),
    "burbot": (
        rows("""
...ffffff.fff..
ff.lDllDllDll..
ffllDmlDmlDmlEe
fmmmDmmDmmDmmmmw
.fffffwwwwwwww.
............v..
"""),
        half_rows("""
..l
.el
fsl
flD
.Dl
.ls
.lD
.Dl
..l
..D
..l
.fl
..f
"""),
    ),
    "tench": (
        rows("""
.....fff...
f..sslsls..
fflmlmlmmEe
ffmlmlmlmmlo
f..wwwwwww.
...f...f...
"""),
        half_rows("""
..l
.el
.sl
fls
.sl
.ls
.sl
.ll
..l
.fl
.ff
"""),
    ),
}
# The salmon on their run: the males humped and hook-jawed, the females full of roe.
MALE = rows("""
....rrr...
RR.rrrrr..
.RRrssrggg
.RRsssrgEeg
RR.ssssrgww
...R..R.w.
""")
FEMALE = rows("""
....rr....
RR.rrrrr..
.RRrsrrggg
.RRssssrEe
RR.wwwwwgw
...R..R...
""")
RUN_ABOVE = half_rows("""
..g
.eg
.gg
Rsr
.sr
.sr
.sr
..r
.RR
RR.
""")
# The spots of the Atlantic salmon, from the side and from above: (column, row).
SPOTS = (3, 1), (5, 2), (3, 3), (6, 1), (5, 4)
SPOTS_ABOVE = (1, 3), (3, 4), (2, 5), (1, 6)
RUN = ("sockeye", "atlantic", "pink")
# The butterfly's wings open, half shut and shut; white, for the game colours each by one of its species' tints.
BUTTERFLY = [
    half(0, 0, """
ww..c
wvw.c
wwvVc
.wwwc
.wV..
"""),
    half(1, 0, """
w..c
wv.c
wwVc
.wwc
.V..
"""),
    half(2, 0, """
..c
w.c
wvc
wwc
.V.
"""),
]


def grid(rows):
    return {(x, y): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != "."}


def bend(rows, axis_y, heading, curve, length=1.0, sub=5):
    """The side drawing `rows` laid along an arc: `heading` degrees up at its middle, `curve` degrees it turns from tail
    to nose (over 0 arches the back), `length` its share along the way; the letters by the most of each pixel."""
    src = grid(rows)
    w = max(len(r) for r in rows)
    out = {}
    a0 = math.radians(heading)
    c = math.radians(curve)
    n = 64
    # The spine as points, from its middle both ways.
    step = w * length / n
    x = y = 0.0
    fwd = [(0.0, 0.0, a0)]
    for i in range(1, n // 2 + 1):
        a = a0 - c * (i / n)
        x += math.cos(a) * step
        y -= math.sin(a) * step
        fwd.append((x, y, a))
    x = y = 0.0
    back = []
    for i in range(1, n // 2 + 1):
        a = a0 + c * (i / n)
        x -= math.cos(a) * step
        y += math.sin(a) * step
        back.append((x, y, a))
    pts = list(reversed(back)) + fwd
    r = 14
    for py in range(-r, r + 1):
        for px in range(-r, r + 1):
            votes = {}
            hit = 0
            for sy in range(sub):
                for sx in range(sub):
                    qx = px + (sx + 0.5) / sub - 0.5
                    qy = py + (sy + 0.5) / sub - 0.5
                    best = min(range(len(pts)), key=lambda i: (pts[i][0] - qx) ** 2 + (pts[i][1] - qy) ** 2)
                    bx, by, ba = pts[best]
                    # Across the spine, over 0 above the back; past an end, on along it.
                    dx, dy = qx - bx, qy - by
                    s = dx * math.sin(ba) + dy * math.cos(ba)
                    t = dx * math.cos(ba) - dy * math.sin(ba)
                    along = best / n * w + t / length
                    ch = src.get((math.floor(along), math.floor(axis_y + s)))
                    if ch:
                        hit += 1
                        votes[ch] = votes.get(ch, 0) + (3 if ch == "e" else 1)
            if hit * 2 >= sub * sub:
                out[(px, py)] = max(votes, key=votes.get)
    return out


def sway(rows, t):
    """The drawing from above, a wave running down it to the tail, `t` of a round of it gone (None: still)."""
    out = {}
    for y, r in enumerate(rows):
        k = y / (len(rows) - 1)
        d = 0 if t is None else round(2.2 * k * k * math.sin(2 * math.pi * (t - 0.35 * k)))
        for x, c in enumerate(r):
            if c != ".":
                out[(x + d, y)] = c
    return out


def place(px, cx, cy):
    """The drawing with the middle of its box at cx, cy of the frame."""
    xs = [x for x, _ in px]
    ys = [y for _, y in px]
    ox = cx - (min(xs) + max(xs)) // 2
    oy = cy - (min(ys) + max(ys)) // 2
    return {(x + ox, y + oy): c for (x, y), c in px.items()}


def tail_beat(rows, t):
    """The side drawing with its tail up and down, the end of it a little after its root."""
    out = {}
    for (x, y), c in grid(rows).items():
        by = 0 if t is None or x > 2 else round((1.1 if x < 2 else 0.6) * math.sin(2 * math.pi * (t - (0.12 if x < 1 else 0))))
        out.setdefault((x, y + by), c)
    return out


def flip(cells, high):
    return {(x, high - 1 - y): c for (x, y), c in cells.items()}


def spotted(drawing, spots):
    out = [list(row) for row in drawing]
    for x, y in spots:
        out[y][x] = "t"
    return ["".join(row) for row in out]


def drawings(name):
    """A fish from the side and from above, and whether it leaps."""
    if name in FISH:
        return FISH[name] + (False,)
    look, kind = name.split("_")
    side = MALE if look == "spawning" else FEMALE
    if kind == "atlantic":
        return spotted(side, SPOTS), spotted(RUN_ABOVE, SPOTS_ABOVE), True
    return side, RUN_ABOVE, True


def fish(name):
    side, above, leaps = drawings(name)
    long, middle = len(above), max(map(len, side)) // 2
    east = [tail_beat(side, t) for t in BEATS]
    north = [sway(above, t) for t in BEATS]
    south = [flip(cells, long) for cells in north]
    if leaps:
        axis = len(side) / 2 + 0.5
        put = lambda cells: place(cells, middle, 3)
        east += [put(bend(side, axis, heading, curve)) for heading, curve in LEAP]
        # From above foreshortened, or the half of it that is out of the water.
        short, end = squash(above, long - 2), above[::-1][: long * 4 // 7]
        north += [put(grid(above))] * 2 + [put(grid(short))] * 3 + [put(grid(end))] * 2
        south += [put(grid(above[: long * 4 // 7])), put(grid(above[: long * 5 // 7]))] + [put(grid(short[::-1]))] * 3 + [put(grid(above[::-1]))] * 2
    else:
        still = side[:-1] + ["." + side[-1][:-1]]
        east.append(grid(still))
        north.append(sway(above, 0.5))
        south.append(flip(sway(above, 0.5), long))
    return [[outlined(cells) for cells in view] for view in (east, south, north)]


def squash(drawing, to):
    """The drawing foreshortened to `to` rows: rows of its middle left out."""
    middle = len(drawing) // 2
    out = sorted(range(2, len(drawing) - 2), key=lambda i: abs(i - middle))[: len(drawing) - to]
    return [row for i, row in enumerate(drawing) if i not in out]


def build(name):
    return [[frame([], [BUTTERFLY[i]], [], []) for i in (0, 1, 2, 1, 0)]] if name == "butterfly" else fish(name)
