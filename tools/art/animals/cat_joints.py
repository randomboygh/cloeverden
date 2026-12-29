"""The house cat on a skeleton (beasts_homecats.py): its pelvis, its bending back, its shoulder blades, thighs, shins and hocks, upper
arms, forearms and wrists, turned in their joints and drawn cell by cell, so that the whole of it moves as it walks, runs and
springs.

The pieces are as long in every frame; a paw is put somewhere and the joints over it follow (`bent`). x is ahead, y down, a cell's
middle a whole number; the soles are in the row SOLE. The fur is painted along the back and across it, so stripes and
patches go with the body. A `build` is the measures of a cat, grown or young.
"""
from math import acos, atan2, cos, hypot, pi, radians, sin

import gaits
from beast_kit import AROUND, DARKER

SOLE = 11
GROWN = dict(hip=(2.2, 5.8), chest=(8.2, 5.9), thick=(2.05, 1.55, 1.95), thigh=2.9, shin=2.9, hock=2.2, arm=2.6, forearm=3.1, wrist=1.1,
             limbs=(1.7, 0.95, 0.78), arms=(1.25, 0.95, 0.78), head=(-1.6, -5.6), tail=(1.7, 5, 0.95), stride=3.3, high=2.4, far=1.45, long=(1.1, 1.0))
YOUNG = dict(hip=(1.6, 7.4), chest=(4.9, 7.5), thick=(1.7, 1.45, 1.65), thigh=1.9, shin=1.9, hock=1.5, arm=1.7, forearm=2.0, wrist=0.8,
             limbs=(1.35, 0.9, 0.78), arms=(1.2, 0.85, 0.78), head=(-1.5, -6.1), tail=(1.35, 3, 0.72), stride=2.2, high=1.7, far=1.0, long=(0.7, 0.6))


def bent(at, end, a, b, way):
    """The joint between `at` and `end` of pieces `a` and `b` long, ahead of the line between them (`way` 1) or behind; and where the
    end comes to when it is too far."""
    dx, dy = end[0] - at[0], end[1] - at[1]
    far = max(0.01, hypot(dx, dy))
    d = max(abs(a - b) + 0.05, min(far, a + b - 0.05))
    end = at[0] + dx / far * d, at[1] + dy / far * d
    turn = atan2(-dy, dx) + way * acos(max(-1.0, min(1.0, (a * a + d * d - b * b) / (2 * a * d))))
    return (at[0] + a * cos(turn), at[1] - a * sin(turn)), end


def off(p, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    long = dx * dx + dy * dy
    t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / long)) if long else 0.0
    return t, p[0] - a[0] - t * dx, p[1] - a[1] - t * dy


def cells_round(points, r):
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    return [(x, y) for y in range(int(min(ys) - r) - 1, int(max(ys) + r) + 2) for x in range(int(min(xs) - r) - 1, int(max(xs) + r) + 2)]


def limb(points, thick, letters):
    """Pieces from point to point, `thick` at each; `letters`: the ink of each piece."""
    out = {}
    for at in cells_round(points, max(thick)):
        near = 1.0
        for i in range(len(points) - 1):
            t, ox, oy = off(at, points[i], points[i + 1])
            share = hypot(ox, oy) / (thick[i] + (thick[i + 1] - thick[i]) * t)
            if share <= near:
                near = share
                out[at] = letters[i]
    return out


def trunk(hip, chest, arch, thick, fur):
    """The body along its bent back; `arch`: how far its middle is up; `fur`(along 0..1, across -1..1) gives the letter."""
    mid = (hip[0] + chest[0]) / 2, (hip[1] + chest[1]) / 2 - 2 * arch
    n = 24
    line = []
    for i in range(n + 1):
        t = i / n
        a, b, c = (1 - t) ** 2, 2 * t * (1 - t), t * t
        line.append((a * hip[0] + b * mid[0] + c * chest[0], a * hip[1] + b * mid[1] + c * chest[1]))
    out = {}
    for at in cells_round(line, max(thick)):
        best = None
        for i in range(n):
            t, ox, oy = off(at, line[i], line[i + 1])
            along = (i + t) / n
            r = thick[0] * (1 - along) ** 2 + 2 * thick[1] * along * (1 - along) + thick[2] * along ** 2
            share = hypot(ox, oy) / r
            if share <= 1.0 and (best is None or share < best[0]):
                dx, dy = line[i + 1][0] - line[i][0], line[i + 1][1] - line[i][1]
                best = share, along, share if dx * oy - dy * ox > 0 else -share
        if best:
            out[at] = fur(best[1], best[2])
    return out


def laid(layers):
    """The layers (cells, edged) one over another, an edged one with a dark line over what lies beneath but the body; the outline
    round all."""
    out, soft = {}, set()
    for cells, edged in layers:
        if edged:
            for x, y in cells:
                for i, j in AROUND:
                    at = (x + i, y + j)
                    if at in out and at not in cells and at not in soft:
                        out[at] = "k"
        else:
            soft |= set(cells)
        out.update(cells)
    for x, y in list(out):
        for i, j in AROUND:
            out.setdefault((x + i, y + j), "k")
    return out


def darker(cells):
    """The far limbs, two tones darker: at this size a dark line between them and the near ones is not enough."""
    return {at: "d" if c in "lms" else DARKER.get(c, c) for at, c in cells.items()}


def side(build, coat, head, hinds, fores, sway=0.0, wave=0.0, hip=(0, 0), chest=(0, 0), arch=0.15, look=(0, 0), tail=(120, 100, 85, 95, 130), over=(), long=0.0):
    """The cat from its side. hinds, fores: of the near paw and the far one (how far ahead of its place, how high it is, the turn of
    the hock or the wrist in degrees: 90 upright, less with the heel lower behind... ); hip, chest, look: how far the pelvis, the
    chest and the head are from their places (the head goes with the chest); tail: the turn of each of its pieces, 90 up and
    180 behind; over: parts laid last; long: how much farther ahead the fore half stands, the body drawn out."""
    b = build
    hip = b["hip"][0] + hip[0], b["hip"][1] + hip[1]
    chest = b["chest"][0] + chest[0] + long, b["chest"][1] + chest[1]
    fur = coat["fur"]

    def hind(paw, far):
        ahead, up, turn = paw
        shift = b["far"] if far else 0
        top = hip[0] + shift * 0.7, hip[1] + 0.3 - (0.5 if far else 0)
        toe = b["hip"][0] + 0.7 + shift + ahead, SOLE - 0.1 - up - (1 if far else 0)
        heel = toe[0] - b["hock"] * cos(radians(turn)), toe[1] - b["hock"] * sin(radians(turn))
        knee, heel = bent(top, heel, b["thigh"], b["shin"], 1)
        t = b["limbs"]
        cells = limb([top, knee, heel, toe], (t[0], t[1] + 0.2, t[2], t[2]), coat["hind"])
        return footed(cells, toe, up)

    def fore(paw, far):
        ahead, up, turn = paw
        shift = b["far"] if far else 0
        # The shoulder blade goes ahead with the paw, and up over the back as the weight comes on it.
        blade = 0.15 * (1 - min(1.0, abs(ahead) / b["stride"])) if up <= 0 else -0.2
        top = chest[0] + shift * 0.6 + 0.22 * ahead * (0.7 if up <= 0 else 1), chest[1] + 0.35 - blade - (0.4 if far else 0)
        toe = b["chest"][0] + long + 0.3 + shift + ahead, SOLE - 0.1 - up - (1 if far else 0)
        wrist = toe[0] - b["wrist"] * cos(radians(turn)), toe[1] - b["wrist"] * sin(radians(turn))
        elbow, wrist = bent(top, wrist, b["arm"], b["forearm"], -1)
        t = b["arms"]
        return footed(limb([top, elbow, wrist, toe], (t[0], t[1], t[2], t[2]), coat["fore"]), toe, up)

    def footed(cells, toe, up):
        """The paw: two cells flat under the toe, a white one when the coat has them so."""
        x, y = round(toe[0]), round(toe[1])
        cells = {at: c for at, c in cells.items() if at[1] <= max(y, round(toe[1]))}
        for at in ((x, y), (x + 1, y) if up < 1.2 else (x, y - 1)):
            cells[at] = coat["paw"]
        return cells

    ends = [(hip[0] - b["thick"][0] * 0.8, hip[1] - 0.6)]
    for turn in tail[: b["tail"][1]]:
        ends.append((ends[-1][0] + b["tail"][0] * cos(radians(turn)), ends[-1][1] - b["tail"][0] * sin(radians(turn))))
    brush = limb(ends, [b["tail"][2]] * len(ends), coat["tail"])
    body = trunk(hip, chest, arch, b["thick"], fur)
    near_hind, near_fore = hind(hinds[0], False), fore(fores[0], False)
    skull = round(chest[0] + b["head"][0] + look[0] - head[0]), round(chest[1] + b["head"][1] + look[1] - head[1])
    face = put(head, *skull)
    # Its neck between the shoulders and the skull.
    neck = limb([(chest[0] + 0.3, chest[1] - 0.6), (skull[0] + head[0] + 2.4, skull[1] + head[1] + 4.2)], (1.7, 1.6), ("l",))
    neck = {at: c for at, c in neck.items() if at not in body}
    # The near limbs are one with the body where they grow from it: only what is past it has an edge.
    # A knee drawn up under the belly never comes out over the back.
    back = {}
    for x, y in body:
        back[x] = min(y, back.get(x, y))
    under = lambda cells: {(x, y): c for (x, y), c in cells.items() if y >= back.get(x, y)}
    near_hind, near_fore = under(near_hind), under(near_fore)
    far = {**darker(hind(hinds[1], True)), **darker(fore(fores[1], True))}
    far = under(far)
    past = lambda cells: {at: c for at, c in cells.items() if at not in body}
    return laid([(brush, False), (far, False), (past(near_hind), True), (past(near_fore), True), (neck, False), (body, False)]
        + [(over_belly({**near_hind, **near_fore}, body), False), (haunch(near_hind, body, hip), False), (face, False)] + [(put(p, *skull), False) for p in over])


def haunch(cells, body, hip):
    """The front edge of the near thigh over the body, a shade darker."""
    return {(x + 1, y): "m" for x, y in cells if (x + 1, y) in body and (x + 1, y) not in cells and y > hip[1] - 0.6 and body[(x + 1, y)] in "lsw"}


def over_belly(cells, body):
    """What of the near limbs is over the pale fur of the belly."""
    return {at: c for at, c in cells.items() if body.get(at) == "w"}


def facing(build, coat, head, behind, hinds, fores, hip=(0, 0), chest=(0, 0), arch=0.15, look=(0, 0), tail=(120, 100, 85, 95, 130), sway=0.0, wave=0.0, over=(), long=0.0):
    """The same pose from the front, or from `behind`: what is ahead is nearer the eye, so a little lower. sway: the body over the
    paw it stands on; wave: the tail from side to side."""
    b, middle = build, 0.0
    wide = b["thick"][2] * 0.62
    near = -1 if behind else 1
    lean = 0.12 * near
    chest_at = middle + sway, b["chest"][1] + chest[1] - 0.3 * near * 0.5
    hip_at = middle - sway * 0.7, b["hip"][1] + hip[1] + 0.3 * near * 0.5
    up = lambda paw: max(0.0, paw[1] - max(-0.4, min(0.9, lean * paw[0])))

    def leg(top, side, paw, fold, letters, back):
        lift = up(paw)
        # The paws are set down nearly in one line.
        toe = side * wide * (0.95 if lift < 0.3 else 1.1), SOLE - 0.1 - lift - (1 if back else 0)
        at = top[0] + side * wide, top[1] - (0.35 if lift < 0.3 else -0.2)
        joint = (at[0] + toe[0]) / 2 + side * (0.25 + 0.35 * fold * min(1.0, lift)), (at[1] + toe[1]) / 2
        cells = limb([at, joint, toe], (1.1, 0.95, 0.75), letters)
        x, y = round(toe[0] - 0.01 * side), round(toe[1])
        cells = {q: c for q, c in cells.items() if q[1] <= y}
        cells[(x, y)] = coat["paw"]
        return cells

    sides = (1, -1) if behind else (-1, 1)  # The near side of the side view is its right one.
    fore_legs = [leg(chest_at, s, q, 0.6, coat["fore"], behind) for s, q in zip(sides, fores)]
    hind_legs = [leg(hip_at, s, q, 1.0, coat["hind"], not behind) for s, q in zip(sides, hinds)]
    r1, r2 = b["thick"][2] * 1.28, b["thick"][0] * 1.3
    paint = coat["nape" if behind else "breast"]
    round_ = lambda at, r, fur: {(x, y): fur((x - at[0]) / r, (y - at[1]) / r) for x, y in cells_round([at], r) if hypot((x - at[0]) * 1.02, (y - at[1]) * 0.98) <= r}
    fores_body, hinds_body = round_(chest_at, r1, paint), round_(hip_at, r2, coat["nape"])
    skull = round(chest_at[0] * 0.5 + look[0] * 0 - (len(head[2][0]) - 1) / 2 - head[0]), round(b["chest"][1] + chest[1] + b["head"][1] + look[1] - head[1] + 0.1)
    face = put(head, *skull)
    ends = [(hip_at[0] + (0 if behind else 1.2), hip_at[1] - 0.6)]
    for i, turn in enumerate(tail[: b["tail"][1]]):
        raised = max(-0.2, sin(radians(turn)))
        out = (0.0 if behind else 0.45) + wave * (i + 1) / 3 + (0.35 * cos(radians(turn)) * -1 if behind else 0)
        ends.append((ends[-1][0] + b["tail"][0] * out * 0.8, ends[-1][1] - b["tail"][0] * raised))
    brush = limb(ends, [b["tail"][2]] * len(ends), coat["tail"])
    fores_, hinds_ = {**fore_legs[0], **fore_legs[1]}, {**hind_legs[0], **hind_legs[1]}
    if behind:
        gap = {(0, y): "k" for y in range(round(hip_at[1] + r2) + 1, SOLE) if (0, y) in hinds_}
        return laid([(darker(fores_), False), (fores_body, False), (face, False), (hinds_, True), (hinds_body, False), (gap, False), (brush, True)])
    # The shade of its chin tells the head from the breast.
    under = {**fores_body, **fores_}
    chin = {(x, y + 1): "v" if under[(x, y + 1)] == "w" else "m" for x, y in face if (x, y + 1) in under and (x, y + 1) not in face}
    return laid([(brush, False), (darker(hinds_), False), (darker(hinds_body), False), (fores_body, False), (fores_, True), (chin, False), (face, True)] + [(put(q, *skull), False) for q in over])


def put(p, dx, dy):
    return {(p[0] + dx + i, p[1] + dy + j): c for j, r in enumerate(p[2]) for i, c in enumerate(r) if c != "."}


# --- The movements ---------------------------------------------------------


def hind_step(b, t):
    """A hind paw at the moment `t` of a round of the walk: on the ground from ahead to behind, the heel rising as it pushes off; then up,
    the hock folded, and ahead."""
    t %= 1.0
    reach = b["stride"]
    if t < gaits.STANDS:
        s = t / gaits.STANDS
        return reach * (0.95 - 1.9 * s), 0, 62 - 22 * sin(pi * s) + 6 * s if s < 0.75 else 95 + 45 * (s - 0.75) * 4 * 0.4
    s = (t - gaits.STANDS) / (1 - gaits.STANDS)
    return -reach * 0.95 * cos(pi * s), b["high"] * sin(pi * s) ** 0.9, 125 - 75 * s


def fore_step(b, t):
    """The same of a fore paw: lifted by the elbow, its wrist folded, put down stretched."""
    t %= 1.0
    reach = b["stride"]
    if t < gaits.STANDS:
        s = t / gaits.STANDS
        return reach * (0.8 - 1.6 * s), 0, 80 + 45 * max(0.0, s - 0.6)
    s = (t - gaits.STANDS) / (1 - gaits.STANDS)
    return reach * (-0.8 + 1.6 * (0.5 - 0.5 * cos(pi * s))), b["high"] * 1.1 * sin(pi * s ** 0.75) * (1 - 0.3 * s), 150 - 80 * s


def walk(b, t):
    """The cat walking at `t`: each paw a quarter of a round after the one before it, hind then fore of one side; the pelvis and the
    chest sink and rise in turn, the back gives between them, the head floats, the tail waves. Drawn out from the side, its head carried ahead."""
    turn = 2 * pi * t
    hinds = hind_step(b, t + 0.25), hind_step(b, t + 0.75)
    fores = fore_step(b, t), fore_step(b, t + 0.5)
    rise = 0.16 * cos(2 * turn)
    return dict(hinds=hinds, fores=fores, hip=(0.15 * sin(2 * turn), -rise), chest=(0.15 * cos(2 * turn), 0.4 * rise - 0.1),
                sway=0.45 * cos(turn - 0.6), wave=0.35 * sin(turn), arch=0.13 + 0.03 * sin(2 * turn), long=b["long"][0], look=(b["long"][1] + 0.4 * sin(2 * turn), 0.6 - rise * 0.9),
                tail=[a + g * sin(turn - i * 0.8) for i, (a, g) in enumerate(((140, 8), (122, 12), (105, 16), (95, 22), (115, 30)))])


def run(b, t):
    """The gallop: gathered under its bent back, then stretched out whole."""
    turn = 2 * pi * t
    open_ = cos(turn)  # 1 stretched out in the air, -1 gathered
    s = b["stride"]
    hinds = [(-s * 1.75 * open_ + d, max(0.0, 2.0 * sin(turn + 0.5)) + (0.7 if open_ > 0.8 else 0), 90 + 50 * open_) for d in (0, 0.9)]
    fores = [(s * 1.55 * open_ + 0.2 - d, max(0.0, -2.0 * sin(turn - 0.2)) + (1.0 if open_ > 0.8 else 0), 95 - 55 * open_) for d in (0, 1.0)]
    return dict(hinds=hinds, fores=fores, hip=(0.6 - 0.9 * open_, -0.5 - 0.5 * open_ - 0.6 * sin(turn)), chest=(0.9 * open_, -0.5 - 0.5 * open_ + 0.7 * sin(turn)),
                arch=0.35 - 0.85 * open_, look=(0.6 + 0.5 * open_, 1.2 + 0.4 * sin(turn)),
                tail=[a + 14 * sin(turn - i * 0.7) for i, a in enumerate((165, 160, 158, 160, 168))])


# The spring: it sinks and shifts its hips, coils, throws itself off its hind legs stretched whole, gathers over the top, comes down on its
# fore paws, folds its hind legs in after them and holds what it caught. Each: (the seconds of a frame are the game's).
SPRING = [
    dict(hip=(0.2, 0.9), chest=(0.2, 2.0), look=(0.6, 2.2), arch=0.1, hinds=((0.8, 0, 35), (0.6, 0, 35)), fores=((1.2, 0, 60), (0.6, 0, 60)), tail=(170, 178, 182, 170, 150)),
    dict(hip=(-0.3, 0.4), chest=(0.0, 2.2), look=(0.6, 2.4), arch=0.2, hinds=((0.6, 0, 40), (1.0, 0.5, 60)), fores=((1.2, 0, 60), (0.6, 0, 60)), tail=(165, 172, 185, 200, 215)),
    dict(hip=(-0.9, 1.5), chest=(-1.0, 1.8), look=(0.4, 2.0), arch=0.75, hinds=((1.0, 0, 20), (0.8, 0, 20)), fores=((0.4, 0, 80), (-0.2, 0, 80)), tail=(175, 180, 175, 165, 150)),
    dict(hip=(1.2, -0.6), chest=(1.6, -2.4), look=(0.7, -0.2), arch=-0.15, hinds=((-2.0, 0, 75), (-1.4, 0, 75)), fores=((3.0, 4.2, 20), (3.8, 3.6, 10)), tail=(195, 190, 185, 178, 170)),
    dict(hip=(3.2, -3.4), chest=(4.2, -5.2), look=(0.9, 0.6), arch=-0.3, hinds=((-1.2, 1.9, 30), (-0.4, 2.3, 30)), fores=((7.4, 5.6, 10), (8.2, 5.0, 5)), tail=(185, 182, 180, 176, 170)),
    dict(hip=(6.2, -4.6), chest=(6.6, -4.4), look=(0.9, 1.4), arch=0.6, hinds=((5.6, 3.6, 70), (6.6, 3.9, 70)), fores=((9.6, 4.0, 0), (10.2, 3.4, -10)), tail=(150, 145, 150, 160, 170)),
    dict(hip=(8.8, -4.0), chest=(8.8, -1.6), look=(0.8, 1.8), arch=0.5, hinds=((7.6, 3.4, 100), (8.8, 3.7, 100)), fores=((11.4, 0.6, 40), (11.8, 0.2, 40)), tail=(125, 120, 125, 140, 155)),
    dict(hip=(10.6, -2.4), chest=(10.4, 0.8), look=(0.7, 2.0), arch=0.7, hinds=((10.4, 1.6, 80), (11.2, 1.9, 80)), fores=((11.8, 0, 70), (12.2, 0, 70)), tail=(110, 105, 110, 125, 145)),
    dict(hip=(11.6, 0.3), chest=(11.2, 1.4), look=(0.8, 2.4), arch=0.8, hinds=((13.0, 0, 30), (12.6, 0, 30)), fores=((12.2, 0, 65), (12.6, 0, 65)), tail=(130, 120, 110, 115, 130)),
    dict(hip=(11.6, 0.5), chest=(11.8, 1.5), look=(0.9, 2.6), arch=0.35, hinds=((12.0, 0, 45), (12.2, 0, 45)), fores=((12.8, 0, 65), (12.4, 0, 65)), tail=(140, 125, 110, 100, 115)),
]
STAND = dict(hinds=((-0.2, 0, 65), (0.3, 0, 65)), fores=((0.2, 0, 85), (0.0, 0, 85)), look=(0, 0.5), arch=0.1, tail=(120, 100, 85, 95, 130))


def low(share):
    """Down to the ground, its legs folding under it."""
    return dict(hinds=((0.4, 0, 65 - 40 * share), (0.8, 0, 65 - 40 * share)), fores=((0.4, 0, 85 - 25 * share), (0.6, 0, 85 - 25 * share)),
                hip=(0, 2.6 * share), chest=(-0.2 * share, 2.6 * share), look=(0, 0.5 + 0.4 * share), arch=0.1 + 0.25 * share,
                tail=(150, 150 + 20 * share, 160 + 15 * share, 165, 160))


def nods(share, tail=0):
    """Its head on the way down to what it smells at on the ground, the chest sinking between the shoulder blades."""
    return dict(STAND, chest=(0.3 * share, 1.7 * share), look=(0.9 * share, 0.5 + 3.4 * share), hip=(0, 0.1), arch=0.1 + 0.2 * share,
                tail=[a + tail * i for i, a in enumerate((130, 112, 95, 95, 130))])


def limp(b, t):
    """The walk with a fore paw held up, the chest dropping on the other one."""
    pose = walk(b, t)
    drop = max(0.0, cos(2 * pi * (t - 0.5)))
    pose["fores"] = ((0.8, 2.0, 130), pose["fores"][1])
    pose["chest"] = (0, 0.3 + 0.8 * drop)
    pose["look"] = (0.2, 0.8 + 0.7 * drop)
    return pose


# Stroked: it rises on its toes, rounds its back under the hand and pushes its head up into it, its tail quivering upright.
STROKED = [
    dict(STAND, tail=(125, 105, 92, 90, 100)),
    dict(STAND, hip=(0.3, -0.7), chest=(0.1, -0.2), arch=0.6, look=(0.5, 0.0), hinds=((-0.2, 0, 85), (0.3, 0, 85)), tail=(105, 95, 88, 92, 80)),
    dict(STAND, hip=(0.5, -1.0), chest=(0.5, -0.7), arch=0.75, look=(0.9, -0.6), hinds=((-0.2, 0, 92), (0.3, 0, 92)), tail=(100, 92, 95, 86, 105)),
    dict(STAND, hip=(0.4, -0.8), chest=(0.7, 0.1), arch=0.45, look=(1.1, 0.4), hinds=((-0.2, 0, 85), (0.3, 0, 85)), tail=(105, 95, 88, 94, 80)),
]
HURT = [
    dict(STAND, hip=(-0.6, 1.0), chest=(-0.8, 0.8), look=(-0.4, 1.0), arch=0.6, fores=((1.0, 0, 60), (1.2, 0, 60)), tail=(170, 190, 200, 200, 190)),
    dict(STAND, hip=(-1.0, 0.2), chest=(-1.0, -0.4), look=(-0.5, 0.2), arch=0.8, fores=((1.6, 1.4, 60), (1.0, 0, 70)), tail=(150, 150, 160, 170, 170)),
    dict(STAND, hip=(-0.4, 0.2), arch=0.3),
]
IDLE = [nods(0.35), nods(0.75), nods(1.0), dict(nods(0.9), look=(0.9, 3.0)), nods(1.0, 8), dict(STAND, tail=(125, 110, 100, 115, 150)),
        dict(STAND, tail=(118, 90, 70, 65, 80)), dict(STAND, look=(0.2, -0.4), chest=(0, -0.3))]


def scaled(b, pose):
    """The `pose` written for the grown cat as build `b` takes it: a kitten's is that much smaller."""
    k = b["stride"] / GROWN["stride"]
    if k == 1:
        return pose
    pair = lambda q: (q[0] * k, q[1] * k)
    paws = lambda q: tuple((p[0] * k, p[1] * k, p[2]) for p in q)
    # Its short tail stands off behind it, clear of the large head.
    tail = [min(200, a + 28) if a < 135 else a for a in pose["tail"]]
    return dict(pose, tail=tail, hinds=paws(pose["hinds"]), fores=paws(pose["fores"]), hip=pair(pose.get("hip", (0, 0))), chest=pair(pose.get("chest", (0, 0))),
                look=(pose["look"][0] * k, pose["look"][1] * (k if abs(pose["look"][1]) > 0.8 else 1)))


def grounded(pose):
    """A pose of the spring over the place the cat springs from: the game takes the beast forward itself."""
    dx = -max(0.0, pose["hip"][0])

    def back(p):
        return (p[0] + dx, *p[1:])
    return {**pose, "hip": back(pose["hip"]), "chest": back(pose["chest"]), "hinds": tuple(back(p) for p in pose["hinds"]), "fores": tuple(back(p) for p in pose["fores"])}


def movements(b):
    """Every movement of a cat of build `b` as its poses; `SHUT` tells in which its eyes are shut."""
    return {
        "stand": [scaled(b, STAND)],
        "walk": [walk(b, t) for t in gaits.rounds(gaits.WALK)],
        "limp": [limp(b, t) for t in gaits.rounds(gaits.WALK)],
        "run": [run(b, t) for t in gaits.rounds(gaits.RUN)],
        "idle": [scaled(b, q) for q in IDLE],
        "attack": [scaled(b, grounded(q)) for q in SPRING],
        "kneel": [scaled(b, low(0.4)), scaled(b, low(0.8))],
        "pet": [scaled(b, q) for q in STROKED],
        "hurt": [scaled(b, q) for q in HURT],
    }


SHUT = ("pet", "hurt")
