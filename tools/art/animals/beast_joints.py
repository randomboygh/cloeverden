"""The bear on its hind legs: a skeleton in space, turned in its joints and drawn cell by cell (beast_moves.py, its attack).

The pieces of a limb are as long and as thick in every frame, as the legs it stands on in beasts.py are, so nothing grows or
shrinks as it moves: only the turns change. A point is (x ahead, y down, z to its right: the side nearer to the eye as it looks
to the right). A turn is (pitch, spread) in degrees: 0 ahead and 90 up, and how far out from its middle.

A frame is laid of layers (cells, line, where): the letter drawn round the cells over what lies beneath, none where it is None,
and only where `where` says so, for a limb has no line where it grows out of the body.
"""
from math import acos, atan2, cos, hypot, pi, radians, sin

from beast_kit import AROUND, DARKER, halved
from beasts import PARTS

SIDE, FRONT, BACK = 0, 1, 2
# The row its soles stand on, and the column of its middle from the front and the back (beasts.py).
SOLE, MIDDLE = 19, 6
# From the hip to the shoulder, and how thick the body is there.
SPINE, RUMP, CHEST = 11.5, 6.3, 6.7
# The upper arm, the forearm and the paw, and how thick they are at the shoulder, the elbow, the wrist and the claws; from the
# front and the back a leg is narrower, as those it stands on.
ARM, ARM_SIDE, ARM_FACING = (6.2, 5.4, 2.0), (3.6, 2.9, 2.35, 3.0), (3.1, 2.6, 2.15, 2.7)
# The thigh and the shin; thick at the hip, the knee and the ankle.
LEG, LEG_SIDE = (6.0, 5.6), (4.9, 3.4, 2.5)
# How far the shoulders and the hips are from its middle; the heels of the near and the far hind foot.
SHOULDERS, HIPS = 4.4, 4.0
HEELS = (1, 7)
# Leaning less than this it is nearly on all fours: from the front and the back two of its legs hide the other two.
LOW = 35
# Where the light comes from.
LIGHT = {SIDE: (-0.5, -0.86), FRONT: (0.0, -1.0), BACK: (0.0, -1.0)}
# The flecks of its fur, along the body from the hip and across it, and what a letter turns into there.
FLECKS = ((-3, 1), (0, 4), (1, -2), (4, 1.5), (5, -4), (7, 4), (8.5, -1), (11, 2), (12.5, -3.5), (14.5, 4), (15.5, 0))
FLECKS_FACING = ((-3, 2), (-1, -4), (1, 4), (3, 0), (5, -4), (6.5, 4), (8, 0), (10.5, -4), (11.5, 4), (13.5, 0))
FLECK = {"l": "m", "m": "l", "s": "l", "d": "m"}
HEAD, FACE = PARTS["bear"][SIDE][3][0], PARTS["bear"][FRONT][3][0]
# The back of its head with the neck that shows as it stands up.
NAPE = halved(1, 0, ".mm...\nmddmss\nmddsss\n.mslll\n.mllll\n.mllml\n.mmlll\n..mlll\n...lll")


def turned(p, length, pitch, spread=0.0, side=1):
    """The point `length` away from `p`; `side`: 1 a limb of its right side, -1 of its left one."""
    up, out = radians(pitch), radians(spread)
    return (p[0] + length * cos(out) * cos(up), p[1] - length * cos(out) * sin(up), p[2] + side * length * sin(out))


def seen(p, view):
    """Where on the picture `p` is. From the side what is farther off is a little ahead and higher, as the far legs are."""
    if view == SIDE:
        return p[0] - 0.3 * p[2] + 1.3, p[1] + 0.13 * p[2] - 0.5
    return MIDDLE - p[2] if view == FRONT else MIDDLE + p[2], p[1]


def bent(at, end, a, b, way):
    """The joint between `at` and `end` of a limb of pieces `a` and `b` long: ahead of the line between them (`way` 1) or behind."""
    dx, dy = end[0] - at[0], end[1] - at[1]
    d = min(hypot(dx, dy), a + b - 0.05)
    turn = atan2(-dy, dx) + way * acos((a * a + d * d - b * b) / (2 * a * d))
    return at[0] + a * cos(turn), at[1] - a * sin(turn), (at[2] + end[2]) / 2


def off(p, a, b):
    """The share of the way from `a` to `b` that is nearest to `p`, and how far off it `p` is, across and down."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    long = dx * dx + dy * dy
    t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / long)) if long else 0.0
    return t, p[0] - a[0] - t * dx, p[1] - a[1] - t * dy


def cells_round(points, r):
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    return [(x, y) for y in range(int(min(ys) - r) - 1, int(max(ys) + r) + 2) for x in range(int(min(xs) - r) - 1, int(max(xs) + r) + 2)]


def limb(points, thick, light, fleck=None, shaded=True):
    """Pieces from point to point, `thick` at each, round and lit from `light`; `fleck`: (share of the first piece, how far off it)."""
    out = {}
    for at in cells_round(points, max(thick)):
        near, lit = 1.0, None
        for a, b, ra, rb in zip(points, points[1:], thick, thick[1:]):
            t, ox, oy = off(at, a, b)
            r = ra + (rb - ra) * t
            if hypot(ox, oy) / r <= near:
                near, lit = hypot(ox, oy) / r, (ox * light[0] + oy * light[1]) / r
        if lit is not None:
            out[at] = "l" if lit > 0.66 else "d" if lit < -0.5 and shaded else "m"
    (ax, ay), (bx, by) = points[:2]
    long = hypot(bx - ax, by - ay)
    if fleck and long >= 2:
        share, aside = fleck
        at = (round(ax + (bx - ax) * share - (by - ay) / long * aside), round(ay + (by - ay) * share + (bx - ax) / long * aside))
        if out.get(at) == "m":
            out[at] = "l"
    return out


def clawed(paw, wrist, tip):
    """Three claws on `paw`, right past its cells on the side it points to."""
    dx, dy = tip[0] - wrist[0], tip[1] - wrist[1]
    d = hypot(dx, dy)
    dx, dy = (dx / d, dy / d) if d >= 0.8 else (0.0, 1.0)
    fur = set(paw)
    for aside in (-2, 0, 2):
        x, y = tip[0] - dy * aside, tip[1] + dx * aside
        way = [(round(x + dx * i / 4), round(y + dy * i / 4)) for i in range(24)]
        out = [b for a, b in zip(way, way[1:]) if a in fur and b not in fur]
        if out:
            paw[out[0]] = "u"


def on_sole(cells, left, wide, sole, first):
    """The foot under `cells`: `wide` cells from column `left` with its claws in the lowest row, every other from `first` on."""
    for x in range(left, left + wide):
        cells.setdefault((x, sole - 1), "m")
        cells[(x, sole)] = "u" if x >= first and (x - first) % 2 == 0 else "m"
    return {at: c for at, c in cells.items() if at[1] <= sole}


def darker(layers):
    return [({at: DARKER.get(c, c) for at, c in cells.items()}, line, where) for cells, line, where in layers]


def past(joint, far):
    return lambda at: hypot(at[0] - joint[0], at[1] - joint[1]) > far


def body_side(hip, shoulder):
    """The rump, the hump and what is between, lower on its back and hanging a little; light above and behind, dark below."""
    dx, dy = (shoulder[0] - hip[0]) / SPINE, (shoulder[1] - hip[1]) / SPINE
    top, low = min(hip[1] - RUMP, shoulder[1] - CHEST), max(hip[1] + RUMP, shoulder[1] + CHEST)
    out = {}
    for at in cells_round((hip, shoulder), CHEST + 1):
        t, ox, oy = off(at, hip, shoulder)
        r = RUMP + (CHEST - RUMP) * t + (-0.9 if ox * dy - oy * dx > 0 else 0.4) * sin(pi * t)
        if hypot(ox, oy) <= r:
            lit = (ox * LIGHT[SIDE][0] + oy * LIGHT[SIDE][1]) / r - 0.22 * ((at[1] - top) / (low - top) - 0.4)
            out[at] = "s" if lit > 0.74 else "l" if lit > -0.1 else "m" if lit > -0.7 else "d"
    return flecked(out, [(hip[0] + dx * u + dy * v, hip[1] + dy * u - dx * v) for u, v in FLECKS])


def body_facing(hip, shoulder, view):
    """The same from the front or the back: the shoulders over the hips, wider down there."""
    low_wide, high_wide = RUMP + 0.6, CHEST - 0.4
    top, low = shoulder[1] - high_wide * 0.8, hip[1] + low_wide * 0.86
    out = {}
    for at in cells_round((hip, shoulder), low_wide):
        t, ox, oy = off(at, hip, shoulder)
        r = low_wide + (high_wide - low_wide) * t
        if at[1] >= int(top) - 1 and hypot(ox, oy * 1.16) <= r:
            down, side = (at[1] - top) / (low - top), abs(ox) / r
            if view == BACK:
                lit = 0.95 - 1.1 * down - 0.35 * side * side
                out[at] = "s" if lit > 0.74 else "l" if lit > 0.12 else "m" if lit > -0.18 else "d"
            else:
                # Its belly round and lighter, so that the paws before it are plain to see.
                belly = hypot(side / 0.66, (down - 0.44) / 0.36) < 1.0
                between = hypot(side / 0.5, (1.0 - down) / 0.26) < 1.0
                out[at] = "l" if belly else "d" if between else "m"
    return flecked(out, [(MIDDLE + v, hip[1] - u) for u, v in FLECKS_FACING])


def flecked(cells, points):
    for x, y in points:
        at = (round(x), round(y))
        if at in cells:
            cells[at] = FLECK[cells[at]]
    return cells


def put(p, dx, dy):
    """The cells of part `p` of beasts.py, moved."""
    return {(p[0] + dx + i, p[1] + dy + j): c for j, r in enumerate(p[2]) for i, c in enumerate(r) if c != "."}


def laid(layers):
    """The layers one over another, the dark outline round them all: {(column, row): letter}."""
    out = {}
    for cells, line, where in layers:
        if line:
            round_it = {(x + i, y + j) for x, y in cells for i, j in AROUND}
            out.update({at: line for at in round_it if at in out and at not in cells and (where is None or where(at))})
        out.update(cells)
    for x, y in list(out):
        for i, j in AROUND:
            out.setdefault((x + i, y + j), "k")
    return out


def risen(view, hip, lean, look, right, left, facing=None):
    """The bear with its hip at `hip` (x, y), its body leaning `lean` degrees up from level and its head `look` degrees up from the
    shoulders. right, left: an arm as the turns of its upper arm, its forearm and its paw, or the column where its wrist is over
    a paw set on the ground. facing: what is otherwise as it is seen from the front and the back."""
    if view != SIDE and facing:
        return risen(view, **{**dict(hip=hip, lean=lean, look=look, right=right, left=left), **facing})
    hip = (*hip, 0.0)
    shoulder = turned(hip, SPINE, lean)
    chest, skull = turned(shoulder, 0.8, lean - 90), seen(turned(shoulder, 8.0, look), view)
    light = LIGHT[view]

    def arm(side, pose):
        """The layers of an arm: the upper one, and over it the forearm with the paw. And whether it reaches ahead."""
        points = [(chest[0], chest[1], side * SHOULDERS)]
        thick = ARM_SIDE if view == SIDE else ARM_FACING
        stands = not isinstance(pose, tuple)
        if stands:
            wrist = (pose, SOLE - 2.0, side * SHOULDERS)
            points += [bent(points[0], wrist, ARM[0], ARM[1], -1), wrist]
        else:
            for length, turn in zip(ARM, pose):
                points.append(turned(points[-1], length, *turn, side))
        ahead = points[2][0] > chest[0] + 1.0
        points = [seen(p, view) for p in points]
        upper = limb(points[:2], thick[:2], light, (0.75, -0.6))
        fore = limb(points[1:], thick[1:], light, (0.45, 0.9))
        if stands:
            left_edge = round(points[2][0]) - 2
            fore = on_sole(fore, left_edge, 7 if view == SIDE else 5, SOLE, left_edge + (view != FRONT))
        else:
            wrist, tip = points[2:]
            x, y = round(tip[0]), round(tip[1])
            if view == FRONT and tip[1] < wrist[1] - 1.0:
                # Its palm.
                fore.update({at: "D" for at in ((x, y), (x, y + 1), (x - 1, y + 1)) if at in fore})
            clawed(fore, wrist, tip)
        return [(upper, "D", past(points[0], thick[0] + 0.9)), (fore, "D", past(points[1], thick[1] + 1.1))], ahead

    if view == SIDE:
        return laid(from_side(hip, shoulder, skull, arm(1, right)[0], arm(-1, left)[0]))
    return laid(from_end(view, hip, shoulder, skull, [arm(1, right), arm(-1, left)], lean < LOW))


def from_side(hip, shoulder, skull, near_arm, far_arm):
    def leg(side, heel, sole):
        ankle = (heel + 1.6, SOLE - 2.0, side * HIPS)
        top = (hip[0] + 0.5, hip[1], side * HIPS * 0.8)
        points = [seen(p, SIDE) for p in (top, bent(top, ankle, *LEG, 1), ankle)]
        thigh = limb(points[:2], LEG_SIDE[:2], LIGHT[SIDE], (0.8, 0.5))
        shin = limb(points[1:], LEG_SIDE[1:], LIGHT[SIDE])
        foot = limb([(heel + 1.7, sole - 1.3), (heel + 4.6, sole - 1.0)], (1.9, 1.7), LIGHT[SIDE], shaded=False)
        return thigh, on_sole({**foot, **shin}, heel, 7, sole, heel + 2), points[0]

    body = body_side(seen(hip, SIDE), seen(shoulder, SIDE))
    far_thigh, far_shin, _ = leg(-1, HEELS[1], SOLE - 1)
    thigh, shin, at = leg(1, HEELS[0], SOLE)
    # The near thigh is one with the rump: over the body only its front edge is seen, down from the hip.
    edge = {(x + i, y + j) for x, y in thigh for i, j in AROUND}
    edge = {q: "d" for q in edge if q in body and q not in thigh and q[0] > at[0] + 2 and q[1] > at[1] - 1.5}
    head = put(HEAD, round(skull[0] - 6 - HEAD[0]), round(skull[1] - 5 - HEAD[1]))
    return (
        darker([(far_thigh, None, None), (far_shin, None, None)])
        + [(cells, "k", where) for cells, _, where in darker(far_arm)]
        + [(thigh, "k", None), (shin, "k", None), (body, None, None)]
        + [({q: c for q, c in thigh.items() if q not in body}, None, None), (edge, None, None), (shin, None, None)]
        + [(head, None, None)]
        + near_arm
    )


def from_end(view, hip, shoulder, skull, arms, low):
    """From the front (or the back) an arm that reaches ahead is before the body (behind it); `low`: it is nearly on all fours."""
    before, behind = [], []
    for layers, ahead in arms:
        if low and view == BACK:
            layers = [({at: c for at, c in cells.items() if at[1] < 13}, None, None) for cells, _, _ in layers]
        (before if (low or ahead) == (view == FRONT) else behind).extend(layers)
    between = {(x, y): "D" for x in range(4, 9) for y in range(14, 18)}
    legs = [(between, None, None)]
    if not low or view == BACK:
        for left_edge, side in ((-1, 1), (9, -1)):
            top = (MIDDLE - side * HIPS * 0.8, hip[1])
            leg = limb([top, (left_edge + 2, SOLE - 2.0)], (4.4, 2.6), LIGHT[view], shaded=False)
            legs.append((on_sole(leg, left_edge, 5, SOLE, left_edge + (view == BACK)), None, None))
    body = [(body_facing(seen(hip, view), seen(shoulder, view), view), None, None)]
    skin = FACE if view == FRONT else NAPE
    head = put(skin, 0, round(skull[1] - 5.5 - skin[1]))
    if view == FRONT:
        return legs + behind + body + before + [(head, "D", None)]
    return legs + [(head, None, None)] + behind + body + before
