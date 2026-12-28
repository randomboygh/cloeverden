"""The movements of the beasts of the caves (beasts_cave.py), put into beast_moves.FRAMES: the salamander and the mole go by the common
ones of those on four legs; the crayfish, the spider, the centipede and the bat by the ones here. An attack is six frames.
"""
from math import cos, pi, sin

import gaits
from beast_kit import as_part, bounds, drawn, mirrored, moved, part, squashed
from beast_moves import BACK, FRAMES, FRONT, SIDE, all_moved, bottom, four_legged, ground_of, on_ground, shut, swollen
from dry_moves import laid_over
from beasts_cave import AIR, BEAT, BODIES, FALLEN, HANGS, HEAPS, LOOKS_OUT, PARTS, RAISED_WING


def grounded(moves, together=("walk", "run")):
    """All the frames set on the ground of the standing one, those of its way by the lowest of them."""
    ground = bounds(moves["stand"])[3]
    for state, frames in moves.items():
        down = [ground - bounds(frames if state in together else [f])[3] for f in frames]
        moves[state] = [{(x, y + by): c for (x, y), c in f.items()} for f, by in zip(frames, down)]
    return moves


def digs():
    """The mole comes up: the earth stirs, rises in a heap, its nose and its hands are out, it looks round and is gone again."""
    ground = ground_of(PARTS["mole"][SIDE])
    middle = 7
    heap = lambda i, by=0: part(middle - len(HEAPS[i].split("\n")[0]) // 2, ground - len(HEAPS[i].split("\n")) + by, HEAPS[i])
    top = ground - 5
    head = lambda i, up: (middle - 3, top - up, part(0, 0, LOOKS_OUT[i])[2][: up + 2])
    shown = [
        drawn([], [heap(0)], [], []), drawn([], [heap(1)], [], []), drawn([], [heap(2)], [], []),
        drawn([], [heap(2)], [], [head(0, 2)]), drawn([], [heap(2)], [], [head(0, 5)]), drawn([], [heap(2)], [], [head(1, 5)]),
        drawn([], [heap(2)], [], [head(0, 5)]), drawn([], [heap(2)], [], [head(0, 2)]), drawn([], [heap(2)], [], []),
    ]
    for moves in FRAMES["mole"]:
        moves["dig"] = shown


def crayfish():
    """It picks its way on thin legs, its claws ahead; frightened it shoots backwards by a clap of its tail."""
    out = []
    for view in (SIDE, FRONT, BACK):
        behind, shell, near, head = PARTS["crayfish"][view]
        ground = ground_of(PARTS["crayfish"][view])
        side = view == SIDE

        def pose(step=0, up=0, claw=(0, 0), whisk=(0, 0), by=0, tucked=False):
            if side:
                whiskers, far_arm, tail = behind
                tails = [part(-3, 5, ".ls\nldm\nmll\n.ll")] if tucked else [tail]
                feet = [(p[0] + step + by, p[1], p[2]) for p in near]
                return on_ground(ground, all_moved([whiskers], whisk[0] + by, whisk[1] - up) + all_moved([far_arm], claw[0] + by, -claw[1] - up) + all_moved(tails, by, -up),
                                 all_moved(shell, by, -up), feet, all_moved(head, claw[0] + by, claw[1] - up))
            legs = (behind[0][0], behind[0][1], behind[0][2][step % 2 :] + behind[0][2][: step % 2])
            if view == FRONT:
                return on_ground(ground, [legs] + ([] if tucked else behind[1:]), shell, all_moved(near[:1], 0, claw[1]) + all_moved(near[1:], whisk[0], 0), head)
            return on_ground(ground, [legs] + all_moved(behind[1:2], 0, claw[1]) + all_moved(behind[2:], whisk[0], 0), shell, near, [(p[0], p[1], p[2][: 3 if tucked else None]) for p in head])

        turn = lambda i, n, times=2: round(sin(2 * pi * times * i / n))
        moves = {"stand": [pose()]}
        moves["walk"] = [pose(turn(i, 12), 0, (0, turn(i + 3, 12, 1)), (0, 0)) for i in range(gaits.WALK)]
        moves["run"] = [pose(turn(i, 10), i // 2 % 2, (1 if side else 0, 0), (0, 0), tucked=i % 5 in (2, 3)) for i in range(gaits.RUN)]
        moves["idle"] = [pose(), pose(whisk=(0, 1)), pose(whisk=(1, 1)), pose(claw=(0, -1)), pose(claw=(0, -1), whisk=(1, 0)), pose(), pose(claw=(1 if side else 0, 0)), pose()]
        moves["kneel"] = [pose(), pose(claw=(-1 if side else 0, 0))]
        moves["sleep"] = [pose(claw=(-1 if side else 0, 0), whisk=(0, 1)), pose(claw=(-1 if side else 0, 0), whisk=(0, 0))]
        moves["hurt"] = [pose(claw=(0, -1), tucked=True), pose(up=1 if side else 0, claw=(0, -1), tucked=True), pose()]
        moves["attack"] = [pose(claw=(-1 if side else 0, -1)), pose(claw=(-1 if side else 0, -2)), pose(claw=(1 if side else 0, -2)), pose(claw=(3 if side else 0, 1 if side else -1 if view == BACK else 0)), pose(claw=(1 if side else 0, 0)), pose()]
        over = pose(tucked=True)
        moves["death"] = [pose(claw=(0, -1)), pose(claw=(0, -1), tucked=True), over, squashed(over, 0.7), squashed(over, 0.55), squashed(over, 0.7, over=True), squashed(over, 0.8, over=True)]
        out.append(grounded(moves))
    FRAMES["crayfish"] = out


def line(cells, points, letter):
    """A thin leg through `points`."""
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        n = max(1, round(max(abs(x1 - x0), abs(y1 - y0))))
        for i in range(n + 1):
            cells[(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n))] = letter


def spider():
    """Eight arched legs that go four and four; it rears its fore legs, throws itself ahead and bites. Dead it lies with them drawn in."""
    # Where each leg is joined, where its foot stands and where its knee is, from the side.
    legs = [((4, 5), -10, -7, -1), ((5, 5), -4, -1, -4), ((8, 5), 12, 10, -4), ((9, 5), 20, 15, -2)]
    out = []
    floor = 12
    for view, key in ((SIDE, "side"), (FRONT, "front"), (BACK, "back")):
        side = view == SIDE
        body = BODIES[key]

        def pose(step=lambda i: (0, 0), by=(0, 0), nod=(0, 0), rear=0, drawn_up=0.0):
            """step(i): (ahead, up) of foot i, 0..7; rear: how high the two fore feet are; drawn_up: how far its feet are under it."""
            near, far = {}, {}
            if side:
                for i, (hip, foot, knee, top) in enumerate(legs):
                    # Of the far legs the two in the middle are seen, under the body.
                    for beyond in (0, 1) if i in (1, 2) else (0,):
                        ahead, up = step(i + 4 * beyond)
                        x = foot + (3 if i < 2 else -3) * beyond + ahead
                        x += (6 - x) * drawn_up
                        y = floor - up - (2 if beyond else 0)
                        kx = knee + (2 if i < 2 else -2) * beyond + ahead * 0.5 + by[0] * 0.5
                        kx += (6 - kx) * drawn_up * 0.7
                        ky = top - beyond - up * 0.5 + by[1]
                        if rear and i == 3:
                            x, y, kx, ky = x + by[0], y - rear, kx + by[0] * 0.5, ky - rear * 0.6
                        line(far if beyond else near, [(hip[0] + by[0], hip[1] + by[1]), (kx, ky), (x, y)], "d" if beyond else "s")
            else:
                for i in range(4):
                    for left in (0, 1):
                        ahead, up = step(i + 4 * left)
                        reach = (7, 10, 10, 7)[i] * (1 - 0.6 * drawn_up)
                        y0 = (3, 5, 6, 8)[i] + by[1]
                        y1 = (3, 7, 11, 13)[i] - up + (ahead if view == FRONT else -ahead) * 0.6
                        if rear and i == (3 if view == FRONT else 0):
                            y1 -= rear if view == FRONT else 2
                        top = min(y0, y1) - (3 if i else 2)
                        side_of = -1 if left else 1
                        mid = 6 + side_of * reach * 0.65
                        line(near if i > 1 or view == BACK else far, [(6 + side_of * 2, y0), (mid, top), (6 + side_of * reach, y1)], "s" if i > 1 or view == BACK else "l")
            shown = [moved(body[0], *by), moved(body[1], by[0] + nod[0], by[1] + nod[1])]
            if view == BACK:
                shown = [moved(body[0], by[0] + nod[0], by[1] + nod[1]), moved(body[1], *by)]
            behind = [as_part(far)] if far else []
            if side:
                return drawn(behind + [as_part(near)], shown, [], [])
            return drawn(behind + ([as_part(near)] if near else []), shown, [], [])

        def goes(t, wide):
            def step(i):
                # The first and the third of a side go with the second and the fourth of the other.
                a, b = gaits.foot(t + 0.5 * ((i % 4 + i // 4) % 2) + 0.06 * (i % 4))
                return a * wide, b
            return pose(step, (0, gaits.bob(t)))

        moves = {"stand": [pose()]}
        moves["walk"] = [goes(t, 1.8) for t in gaits.rounds(gaits.WALK)]
        moves["run"] = [goes(2 * t, 2.6) for t in gaits.rounds(gaits.RUN)]
        lift = lambda n, up: (lambda i: (0, up) if i == n else (0, 0))
        moves["idle"] = [pose(), pose(lift(3, 1)), pose(lift(3, 3)), pose(lift(3, 1)), pose(by=(0, 1)), pose(by=(0, 1)), pose(lift(7, 2)), pose()]
        moves["kneel"] = [pose(by=(0, 1), drawn_up=0.1), pose(by=(0, 2), drawn_up=0.2)]
        moves["sleep"] = [pose(by=(0, 3), drawn_up=0.3), pose(by=(0, 4), drawn_up=0.3)]
        back = -1 if side else 0
        moves["attack"] = [
            pose(by=(back, 1)), pose(by=(back * 2, 0), nod=(0, -1), rear=5), pose(by=(back * 2, 0), nod=(0, -2), rear=8), pose(by=(4 if side else 0, -1), nod=(1 if side else 0, -1), rear=6),
            pose(by=(5 if side else 0, 1), nod=(0, 1)), pose(by=(1 if side else 0, 0)),
        ]
        moves["hurt"] = [pose(by=(back, 2), drawn_up=0.15), pose(by=(back * 2, 0), rear=3), pose()]
        end = pose(by=(0, 3), drawn_up=0.62)
        moves["death"] = [pose(by=(0, 1), drawn_up=0.15), pose(by=(0, 3), drawn_up=0.3), pose(by=(0, 4), drawn_up=0.45), end, squashed(end, 0.7), squashed(end, 0.7, over=True), squashed(end, 0.85, over=True)]
        out.append(grounded(moves))
    FRAMES["cave_spider"] = out


def centipede():
    """Plate after plate on many legs that run in waves; it rears up, throws itself ahead and bites, and rests in a ring."""
    long, plates = 26, 13

    def laid(points, view, t, head_way, eye=True, feelers=0, legs=True, belly=False):
        """The body through `points` [(x, y)], from the tail to the head; t: where the wave of its legs is; head_way: (dx, dy)."""
        cells, feet = {}, {}
        n = len(points)
        when = {}
        for i, (x, y) in enumerate(points):
            s = i / (n - 1)
            wide = 2 if s < 0.12 else 3
            own = [(round(x) + a - 1, round(y) + b - 1, b) for a in range(wide) for b in range(wide)]
            # Where it lies over itself a dark edge parts the two.
            for a, b, _ in own:
                for c, d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if s - when.get((a + c, b + d), s) > 0.2:
                        cells[(a + c, b + d)] = "k"
            for a, b, row in own:
                tone = "s" if row == 0 else "m" if row == wide - 1 else "l"
                cells[(a, b)] = ("w" if row < 2 else "v") if belly else tone
                when[(a, b)] = s
        if not belly:
            for k in range(1, plates):
                i = round(k / plates * (n - 1))
                x, y = round(points[i][0]), round(points[i][1])
                before, after = points[max(0, i - 3)], points[min(n - 1, i + 3)]
                upright = abs(after[1] - before[1]) > abs(after[0] - before[0])
                for j in (-1, 0, 1):
                    at = (x + j, y) if upright else (x, y + j)
                    if cells.get(at, "k") != "k" and (upright or j < 1):
                        cells[at] = "d"
        if legs:
            for k in range(1, plates):
                x, y = points[min(n - 1, round((k + 0.5) / plates * (n - 1)))]
                before, after = points[max(0, round(k / plates * (n - 1)) - 2)], points[min(n - 1, round((k + 1) / plates * (n - 1)) + 2)]
                upright = abs(after[1] - before[1]) > abs(after[0] - before[0]) * 1.2
                swing = sin(2 * pi * (t + k / 4))
                for hand in (1, -1):
                    by = round(swing * hand * 0.9)
                    if upright:
                        for j in (2, 3):
                            feet[(round(x) + hand * j, round(y) + (by if j == 3 else 0))] = "o" if j == 3 else "O"
                    elif hand > 0:
                        for j in (2, 3):
                            feet[(round(x) + (by if j == 3 else 0), round(y) + j)] = "O" if j == 2 else "o"
                    elif view != SIDE:
                        feet[(round(x) + by, round(y) - 2)] = "O"
        hx, hy = round(points[-1][0]), round(points[-1][1])
        dx, dy = head_way
        if dx:
            face = {(1, -1): "s", (2, -1): "s", (3, -1): "l", (1, 0): "l", (2, 0): "E" if eye else "m", (3, 0): "l", (1, 1): "m", (2, 1): "m", (3, 1): "r", (4, 1): "r"}
            face.update({(4, -1 - feelers): "o", (5, -2 - feelers): "o", (6, -2 - feelers): "o", (4, 0): "l"})
        else:
            face = {(a, b * dy): "s" if a == 0 else "l" for a in (-1, 0, 1) for b in (1, 2)}
            if dy > 0:
                face.update({(-1, 2): "E" if eye else "m", (1, 2): "E" if eye else "m", (-1, 3): "r", (1, 3): "r"})
            face.update({(-2, 3 * dy): "o", (2, 3 * dy): "o", (-3, 4 * dy + feelers): "o", (3, 4 * dy + feelers): "o"})
        cells.update({(hx + a, hy + b): c for (a, b), c in face.items()})
        return drawn([as_part(feet)] if feet else [], [as_part(cells)], [], [])

    def way(view, t, deep=1.0, stretch=1.0):
        n = 60
        out = []
        for i in range(n + 1):
            s = i / n
            wave = deep * sin(2 * pi * (1.4 * s - t)) * min(1.0, 0.4 + s)
            if view == SIDE:
                out.append((s * long * stretch, wave * 0.9))
            else:
                out.append((wave * 2.0, (s if view == FRONT else 1 - s) * long * 0.62 * stretch))
        return out

    heads = {SIDE: (1, 0), FRONT: (0, 1), BACK: (0, -1)}

    def ring(share, breath=0.0):
        """Its body closing into a ring, `share` of it done."""
        n, middle = 60, long / 2
        out = []
        for i in range(n + 1):
            s = i / n
            a = 2 * pi * (0.55 + 1.3 * s)
            r = 8.4 - 5.2 * s
            to = (middle + r * cos(a), (r * 0.72) * sin(a) - breath * s)
            x, y = s * long, 0.0
            out.append((x + (to[0] - x) * share, y + (to[1] - y) * share))
        return out

    def reared(up, ahead):
        """The fore third of it raised `up` rows, its head `ahead`."""
        out = []
        for i in range(61):
            s = i / 60
            k = max(0.0, (s - 0.5) / 0.5)
            out.append((s * long * (0.9 if k == 0 else 0.9 - 0.15 * k * (up > 3)) + ahead * k, -up * sin(k * pi / 2) + (0.8 * sin(2 * pi * s * 1.4) if k == 0 else 0)))
        return out

    out = []
    for view in (SIDE, FRONT, BACK):
        to = heads[view]
        slides = lambda t, deep=1.0, stretch=1.0, legs_by=2, **more: laid(way(view, t, deep, stretch), view, t * legs_by, to, **more)
        moves = {"stand": [slides(0.1)]}
        moves["walk"] = [slides(t) for t in gaits.rounds(gaits.WALK)]
        moves["run"] = [slides(t, 1.3, 0.94, 3) for t in gaits.rounds(gaits.RUN)]
        moves["idle"] = [slides(0.1, feelers=f) for f in (0, 1, 0, -1, 0, 1, 1, 0)]
        rings = lambda share, breath=0.0, **more: laid(ring(share, breath) if view == SIDE else [(x - long / 2, y) for x, y in ring(share, breath)], view, 0, (1, 0), **more)
        moves["kneel"] = [rings(0.35) if view == SIDE else slides(0.1, 1.6, 0.8), rings(0.7)]
        moves["sleep"] = [rings(1, 0.6, eye=False), rings(1, eye=False)]
        if view == SIDE:
            moves["attack"] = [laid(reared(u, a), view, i / 3, to, feelers=0) for i, (u, a) in enumerate(((2, -2), (6, -4), (8, -4), (4, 6), (0, 8), (0, 3)))]
        else:
            moves["attack"] = [slides(0.1, d, s) for d, s in ((1.4, 0.85), (1.7, 0.72), (1.7, 0.66), (0.6, 1.12), (0.7, 1.08), (1, 1))]
        moves["hurt"] = [slides(0.35, 1.9, 0.85, eye=False), slides(0.6, 1.9, 0.85, eye=False), slides(0.1)]
        writhes = [slides(t, d, 0.85, eye=False) for t, d in ((0.25, 1.6), (0.45, 2.0), (0.6, 2.0), (0.75, 1.6))]
        end = slides(0.1, 1.8, 0.8, eye=False, belly=True)
        moves["death"] = writhes + [squashed(writhes[-1], 0.7), squashed(end, 0.7), end]
        out.append(grounded(moves))
    FRAMES["centipede"] = out


# A beat of the bat: the wing of BEAT, how high its body is, how high the wing is from the side (under 0 below the body).
BEATS = [("up", 1, 1.0), ("up", 1, 0.95), ("high", 0, 0.7), ("level", 0, 0.35), ("low", -1, -0.5), ("down", -1, -0.8), ("down", -1, -0.9), ("drawn_low", 0, -0.6),
         ("drawn", 0, -0.3), ("drawn", 1, 0.35), ("high", 1, 0.65), ("up", 1, 0.85)]


def flutters(view, key):
    """The twelve frames of a beat of its wings."""
    out = []
    for wing, by, high in BEATS:
        body = moved(AIR[key], 0, by)
        if view == SIDE:
            tall = max(3, round(abs(high) * len(RAISED_WING)))
            rows = [RAISED_WING[int((j + 0.5) * len(RAISED_WING) / tall)] for j in range(tall)]
            near = (-2, 3 + by - tall, rows) if high > 0 else (-2, 4 + by, rows[::-1])
            beyond = (near[0] + 2, near[1] - 1, ["".join({"f": "F", "b": "d"}.get(c, c) for c in r) for r in near[2]])
            out.append(drawn([beyond], [body, near], [], []) if high < 0 else drawn([beyond], [near, body], [], []))
            continue
        rows = BEAT[wing]
        # The shoulder is where the bone along the front edge ends.
        shoulder = next(j for j, r in enumerate(rows) if r[-1] != ".")
        left = (1 - len(rows[0]), 3 + by - shoulder, rows)
        out.append(drawn([left, mirrored(left, 5)], [body], [], []))
    return out


def bat():
    """It sleeps hanging from the vault, wakes, looks round and stretches a wing; the rest of its life it is in the air."""
    out = []
    for view, key in ((SIDE, "side"), (FRONT, "front"), (BACK, "back")):
        x, y, rows = HANGS[key]
        asleep = drawn([], [shut((x, y, rows))], [], [])
        awake = drawn([], [(x, y, rows)], [], [])

        def swings(by, waking=True):
            """Swaying on its feet, the more the lower."""
            shown = rows if waking else shut((x, y, rows))[2]
            cells = {(i + round(by * j / len(rows)), j): c for j, r in enumerate(shown) for i, c in enumerate(r) if c != "."}
            return drawn([], [as_part(cells)], [], [])

        opened = part(-6 if view != SIDE else -5, 2, "....fff\n..ffFbf\n.fFffbF\nfFffFb.\nfFfFFb.\nF.fF.b.")
        moves = {"stand": [awake], "sleep": [asleep, swings(0.6, False)]}
        moves["idle"] = [awake, swings(1), swings(1), awake, drawn([opened], [(x, y, rows)], [], []), drawn([opened], [(x, y, rows)], [], []), awake, asleep]
        beat = flutters(view, key)
        moves["fly"] = beat
        low = bounds(beat)[3]
        lies = lambda f: {(a - 4, b + low - bounds([f])[3]): c for (a, b), c in f.items()}
        fallen = drawn([], [FALLEN], [], [])
        moves["hurt"] = [beat[3], beat[7], beat[0]]
        moves["death"] = [beat[2], beat[5], {(a, b + 1): c for (a, b), c in beat[8].items()}, lies(squashed(fallen, 0.8)), lies(fallen), lies(fallen)]
        out.append(moves)
    FRAMES["bat"] = out


four_legged("salamander", 1.6, (1, 1), 1, falls=1)
four_legged("mole", 1.2, (1, 1), 1, falls=1)
digs()
crayfish()
spider()
centipede()
bat()
