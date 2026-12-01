"""The raft's one short oar, draft A (plan/backlog.md section 2, task 3, answer 2: one oar shorter than the
boat's, dipped on each side by turns, as from a canoe). Eight frames a drawn direction: four of a stroke on the
right side (the catch forward, the pull, the blade out behind, carried forward over the water), then four on the
left. The body is the rowing's (row_f) without its fists; the oar is laid out in the body's own way (forward,
to the stroke's side, up, in pixels from the middle of the shoulders), turned into the drawn direction (PROJ),
and the fists are put on it: the far hand on its grip, the stroke side's hand down the shaft. An oar on the far
side of a body turned away from it is drawn behind the body (`oar_back`), else over it (`oar`).

PADDLE: by drawn direction, eight frames {bob, top, rows, oar | oar_back: {at, rows}} with rows from box row
`top` down to the feet and the oar's rows from box pixel `at` (it may reach out of the box; what is under the
feet's row is under the deck and not drawn)."""
import math

import row_f

E = "." * 14
DIRS = ["s", "se", "e", "ne", "n"]
# Forward and to the right of a body facing the drawn direction, in screen pixels a pixel of the body's own
# (up is a pixel up the screen): the depth is drawn half as long as the breadth (the view from above).
PROJ = {
    "s": ((0.0, 0.5), (-1.0, 0.0)),
    "se": ((0.7, 0.35), (-0.7, 0.35)),
    "e": ((1.0, 0.0), (0.0, 0.5)),
    "ne": ((0.7, -0.35), (0.7, 0.35)),
    "n": ((0.0, -0.5), (1.0, 0.0)),
}
# The middle of the shoulders in the box, by drawn direction, for the bob of 3.
SHOULDER = {"s": (6.5, 14.0), "se": (7.0, 14.0), "e": (7.5, 14.0), "ne": (7.0, 14.0), "n": (6.5, 14.0)}
# A stroke on the right side: the grip and the blade's end (forward, aside, up) by phase, and the rowing's
# frame whose body goes with it.
STROKE = [
    ((2.0, 6.5, 9.0), (6.0, 8.0, -6.0), 0),   # the catch: reached forward, the blade going in ahead
    ((0.0, 6.5, 8.0), (-1.0, 7.5, -7.0), 1),  # the pull: upright, the body leaning on it
    ((-1.0, 6.0, 7.0), (-8.0, 8.5, 1.0), 2),  # the blade out behind
    ((1.0, 6.0, 8.0), (8.0, 8.5, 2.0), 3),    # carried forward low over the water
]
# How far forward the oar is laid by drawn direction: from the side its grip is before the face.
AHEAD = {"s": 0.0, "se": 1.5, "e": 5.0, "ne": 1.5, "n": 0.0}
# A stroke on the far side of a body turned to it (the left from the east): the grip is held across before the
# face, this far to the stroke's side, and the shaft goes down behind the body.
FAR_GRIP = -1.0
# The oar's pixels this far (body pixels) to the far side of the body's middle are behind it.
BEHIND = 1.5
# How far down the shaft from the grip the lower hand holds it (a share of its length).
LOWER_HAND = 0.45
# The lowest box row a fist's top may be on.
LOWEST_FIST = 14
# The blade: this many pixels at the oar's end, a pixel wider.
BLADE = 4
# The oar's letters (PlayerArt.INK): the shaft, the blade, the grip.
SHAFT, BLADE_INK, GRIP = "=", "%", "@"
# The fists, two pixels wide: the right hand's and the left's (WalkArt.HANDS), the light row over the shade.
FIST = {"right": ("44", "56"), "left": ("77", "98")}


def _line(a, b):
    """The pixels from a to b (box pixels, floats), a first."""
    (x0, y0), (x1, y1) = a, b
    n = int(max(abs(x1 - x0), abs(y1 - y0)) + 0.5)
    pts = []
    for i in range(n + 1):
        t = i / n if n else 0.0
        p = (int(math.floor(x0 + (x1 - x0) * t + 0.5)), int(math.floor(y0 + (y1 - y0) * t + 0.5)))
        if not pts or pts[-1] != p:
            pts.append(p)
    return pts


def _screen(d, origin, p):
    (fx, fy), (rx, ry) = PROJ[d]
    f, r, u = p
    return (origin[0] + f * fx + r * rx, origin[1] + f * fy + r * ry - u)


def _body(d, k):
    """The rowing's frame k in direction d without its fists: (bob, top, rows)."""
    f = row_f.ROW[d][k]
    rows = [r for r in f["rows"]]
    top = f.get("top", 10)
    while rows and rows[0].replace(".", "") == "":
        rows.pop(0)
        top += 1
    rows = ["".join("." if c in "456789" else c for c in r) for r in rows]
    # Rows that held only the fists over the head are dropped.
    while rows and rows[0].replace(".", "") == "":
        rows.pop(0)
        top += 1
    return f["bob"], top, rows


def frame(d, side, phase):
    grip, end, k = STROKE[phase]
    bob, top, rows = _body(d, k)
    sx, sy = SHOULDER[d]
    origin = (sx, sy + bob - 3)
    far = PROJ[d][1][1] * side < 0.0
    gr = FAR_GRIP * side if far else grip[1] * side
    er = end[1] * side
    g = _screen(d, origin, (grip[0] + AHEAD[d], gr, grip[2]))
    b = _screen(d, origin, (end[0] + AHEAD[d], er, end[2]))
    pts = _line(g, b)
    letters = {}
    back = set()
    for i, p in enumerate(pts):
        letters[p] = BLADE_INK if i >= len(pts) - BLADE else SHAFT
        r = gr + (er - gr) * (i / max(1, len(pts) - 1))
        if PROJ[d][1][1] * r < -BEHIND * abs(PROJ[d][1][1]):
            back.add(p)
    # The blade a pixel wider, out from the body; the grip a pixel across the shaft.
    dx, dy = b[0] - g[0], b[1] - g[1]
    steep = abs(dy) >= abs(dx)
    out = 1 if (b[0] >= origin[0]) else -1
    for p in pts[-BLADE:]:
        q = (p[0] + out, p[1]) if steep else (p[0], p[1] + 1)
        letters.setdefault(q, BLADE_INK)
        if p in back:
            back.add(q)
    gp = pts[0]
    for q in ([(gp[0] - 1, gp[1]), (gp[0] + 1, gp[1])] if steep else [(gp[0], gp[1] - 1)]):
        letters.setdefault(q, GRIP)
    # The fists: the far hand on the grip, the stroke side's down the shaft.
    near_hand = "right" if side > 0 else "left"
    far_hand = "left" if side > 0 else "right"
    low = pts[min(len(pts) - 1, int(round(len(pts) * LOWER_HAND)))]
    # A fist stays over the deck (the frame's last rows are the sit's feet).
    if low[1] > LOWEST_FIST:
        low = max((p for p in pts if p[1] <= LOWEST_FIST), key=lambda p: p[1], default=pts[0])
    fists = [(far_hand, pts[1] if len(pts) > 1 else gp), (near_hand, low)]
    for hand, (x, y) in fists:
        x = max(0, min(12, x))
        while y < top:
            rows.insert(0, E)
            top -= 1
        for j, ink in enumerate(FIST[hand]):
            if y + j - top < len(rows):
                r = rows[y + j - top]
                rows[y + j - top] = r[:x] + ink + r[x + 2:]
    out = {"bob": bob, "top": top, "rows": rows}
    # What of the oar is on the far side of a body turned away from it goes behind the body.
    for key, part in (("oar", {p: c for p, c in letters.items() if p not in back}),
                      ("oar_back", {p: c for p, c in letters.items() if p in back})):
        part = {p: c for p, c in part.items() if p[1] <= 17}
        if not part:
            continue
        xs = [p[0] for p in part]
        ys = [p[1] for p in part]
        x0, y0 = min(xs), min(ys)
        grid = [["."] * (max(xs) - x0 + 1) for _ in range(max(ys) - y0 + 1)]
        for (x, y), c in part.items():
            grid[y - y0][x - x0] = c
        out[key] = {"at": [x0, y0], "rows": ["".join(r) for r in grid]}
    return out


PADDLE = {d: [frame(d, side, phase) for side in (1, -1) for phase in range(4)] for d in DIRS}
