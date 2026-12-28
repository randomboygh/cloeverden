"""The movements of the beasts of the swamps (beasts_bog.py), put into beast_moves.FRAMES: the moose, the beaver and the crocodile go
by the common ones of those on four legs; the turtle, the heron and the two snakes by the ones here. An attack is six frames.
"""
from math import cos, pi, sin

import flight_birds
import gaits
from beast_kit import bounds, clipped, drawn, drawn_in, far, moved, part, raised, squashed, turned
from beast_moves import BACK, DROOPS, FRAMES, LIFTED, FRONT, SIDE, all_moved, bottom, deer_facing, deer_side, four_legged, ground_of, hung, lying, on_ground, shut, swollen
from beasts_bog import GNAWS, JAWS, PARTS

MOOSE_GRAZING = part(15, 11, """
lls.........
lllls.mm....
.lllssmom...
..llllssss..
...llllllEs.
...dllllleel
....d.lllluu
....d..uuuuu
.......uuuun
........uunn
.........vv.
""")
FALLEN_HEAD = """
ssl..mm........
lllsslmmss.....
llllllssssss...
mlllllllkkluuu.
.mmmlllllluuuun
....mmdd.uuuunn
"""
CALF_GRAZING = part(9, 9, """
ss........
llss.m....
.lllsmom..
..lllssss.
...lllllEl
....llleel
.....lluuu
......uuun
.......uu.
""")
CALF_DEAD = part(9, 14, "ss..mm...\nllssmsss.\nllllllkuu\nmmlllluun")
ANTLERS_DOWN = part(19, 6, "h.h..h.h.\nhhh.hhhh.\n.hhhhhhH.\n..hhhhH..\n....HH...\n....HH...")
ANTLERS_DEAD = part(12, 11, "h..h..h....\nhh.hh.hh...\n.hhhhhhhH..\n..hhhhhH...\n....HHH....")


def crocodile_side(pose, _ground):
    """It draws back with its jaws opening, throws itself forward, snaps, shakes its prey and settles."""
    return [
        pose(body_by=(-1, 0), head_by=(-1, 0)),
        pose(body_by=(-2, 0), heads=[JAWS], tail_by=(0, -1)),
        pose(((-3, 0), (-2, 0)), ((3, 1), (3, 0)), (3, -1), (1, -1), (0, 1), heads=[JAWS]),
        pose(((-3, 0), (-3, 0)), ((2, 0), (3, 0)), (5, 0), (1, 0), (0, 1)),
        pose(((-2, 0), (-2, 0)), ((1, 0), (2, 0)), (4, 0), (0, -1), (0, -1)),
        pose(body_by=(1, 0)),
    ]


def crocodile_facing(pose, _ground, _view):
    return [pose(head_by=-1), pose(body_by=-1, head_by=-1), pose(body_by=-1, head_by=1), pose(head_by=2), pose(head_by=1), pose()]


def turned_over(name):
    """Dead it lies belly up, its paws in the air."""
    for moves in FRAMES[name]:
        stand, death = moves["stand"][0], moves["death"]
        rolling = [squashed(stand, 0.7), squashed(stand, 0.45), squashed(stand, 0.7, over=True)]
        moves["death"] = death[:3] + rolling + [upside_down(stand)]


def upside_down(cells):
    _left, top, _right, low = bounds([cells])
    return {(x, top + low - 1 - y): "k" if c in "Ee" else c for (x, y), c in cells.items()}


def gnaws():
    """The beaver sits up and gnaws a twig: rising, four of gnawing, down again, from every side as from its own."""
    ground = ground_of(PARTS["beaver"][SIDE])
    x, y, rows = GNAWS
    up = bottom([GNAWS]) - ground
    tail = PARTS["beaver"][SIDE][0][2]
    twig = "gGfF"
    bare = ["".join("." if c in twig else c for c in row) for row in rows]
    held = ["".join(c if c in twig else "." for c in row) for row in rows]
    _behind, body, near, head = PARTS["beaver"][SIDE]
    rises = on_ground(ground, [tail], turned(body + head, -24), near[:1], [])
    gnawing = [drawn([tail], [(x, y - up, bare)], [], [(x, y - up + by, held)]) for by in (0, 1)]
    for moves in FRAMES["beaver"]:
        moves["call"] = [rises, *gnawing, *gnawing, rises]


def turtle():
    """It rows along on four paws; frightened, struck, asleep or dead it is a shell with nothing out of it."""
    out = []
    for view in (SIDE, FRONT, BACK):
        behind, shell, near, head = PARTS["turtle"][view]
        ground = ground_of(PARTS["turtle"][view])
        side = view == SIDE
        neck = head if view != BACK else behind
        tail = behind[2:] if side else head if view == BACK else []
        paws = near + (behind[:2] if side else [])

        def pose(steps=(0, 0, 0, 0), up=0, nod=(0, 0), out_by=0, legs=True):
            """steps: how far each paw is ahead (from the front: up); out_by: how far the head is drawn in."""
            feet = [moved(p, s, 0) if side else moved(p, 0, -s) for p, s in zip(paws, steps)] if legs else []
            pull = (-out_by, out_by // 2) if side else (0, -out_by if view == FRONT else out_by)
            shown = all_moved(neck, nod[0] + pull[0], nod[1] + pull[1] - up) if out_by < 6 else []
            if side:
                return on_ground(ground, feet[2:] + shown + all_moved(tail, min(out_by, 2)), all_moved(shell, 0, -up), feet[:2], [])
            if view == FRONT:
                return on_ground(ground, [], all_moved(shell, 0, -up), feet, shown)
            return on_ground(ground, shown, all_moved(shell, 0, -up), feet, tail if legs else [])

        def shut_in(down):
            low = ground - bottom(shell) + down
            return drawn([], all_moved(shell, 0, low), [], [])

        def goes(t, wide):
            if side:
                a, b = round(wide * cos(2 * pi * t)), round(-wide * cos(2 * pi * t))
                return pose((a, b, b, a), 1 if sin(4 * pi * t) > 0.3 else 0, (0 if sin(2 * pi * t) > 0 else 1, 0))
            a, b = (1, 0) if sin(2 * pi * t) > 0 else (0, 1)
            return pose((a, b), 0, (0, 0))

        moves = {"stand": [pose()]}
        moves["walk"] = [goes(t, 1.2) for t in gaits.rounds(gaits.WALK)]
        moves["run"] = [goes(t, 1.6) for t in gaits.rounds(gaits.RUN)]
        ahead = (1, 0) if side else (0, 1 if view == FRONT else -1)
        moves["idle"] = [
            pose(nod=ahead), pose(nod=(ahead[0], 1)), pose(nod=(ahead[0], 2 if side else 1)), pose(nod=(ahead[0], 1)),
            pose(nod=(ahead[0], 2 if side else 1)), pose(), pose(nod=(0, -1) if side else ahead), pose(nod=(0, -1) if side else ahead),
        ]
        moves["kneel"] = [pose(out_by=2), pose(out_by=4)]
        moves["sleep"] = [shut_in(0), shut_in(0)]
        moves["hurt"] = [pose(out_by=3), shut_in(0), pose(out_by=3)]
        over = pose(out_by=6)
        rolling = [squashed(over, 0.8), squashed(over, 0.55), squashed(over, 0.8, over=True)]
        moves["death"] = [pose(out_by=2), pose(out_by=4), shut_in(0), *rolling, upside_down(over)]
        out.append(moves)
    FRAMES["turtle"] = out


HERON_NECKS = {
    # Drawn in on the shoulders, as it stands most of its life; leaning over the water; the bill in the water; swallowing.
    "in": part(7, 2, "...www......\n.bbbweooooo.\nb..wwwoOOOO.\n...www......\n..wwbw......\n..wwww......\n.wwwb.......\nwwvv........"),
    "lean": part(8, 1, "......www......\n....bbbweooooo.\n....b.wwwoOOOO.\n....www........\n...www.........\n..www..........\n.www...........\nwwv............\nwv............."),
    "stab": part(9, 8, "ww...........\nwwwww........\n..wwwwb......\n....wwwbb....\n....wwwwbb...\n....wwweww...\n.....wwwoo...\n......Owooo..\n.......OOooo.\n.........OOoo"),
    "swallow": part(8, -3, ".........o\n.......ooO\n..bweoooO.\n.bbwwooO..\n.b.www....\n...ww.....\n..www.....\n.www......\n.wwv......\n..wwv.....\n..wwv.....\n..wbv.....\n.wwv......\nwwv......."),
}


def heron():
    """It wades with slow steps, stands with its neck drawn in, stabs the water, sleeps on one leg."""
    out = []
    for view in (SIDE, FRONT, BACK):
        behind, body, near, head = PARTS["heron"][view]
        ground = ground_of(PARTS["heron"][view])
        side = view == SIDE
        legs = [near[0], behind[0]] if side else near
        neck, trunk, over = (body[:1], body[1:], head) if view == BACK else (head, body, [])

        def pose(steps=((0, 0), (0, 0)), by=(0, 0), nod=(0, 0), heads=None):
            """steps: (reach, lift) of each leg or None: it is drawn up."""
            shins = []
            for p, at in zip(legs, steps):
                if at is None:
                    shins.append((p[0], p[1], p[2][:2]) if not side else part(p[0], p[1], "r\n.r\n..rr"))
                    continue
                x, y, rows = hung(moved(p, by[0]), at[0] if side else 0, at[1], by[1], True)
                shins.append((x, y, rows))
            shown = all_moved(heads or neck, by[0] + nod[0], by[1] + nod[1])
            feathers = all_moved(trunk, *by)
            if side:
                return on_ground(ground, shins[1:], feathers, shins[:1], shown)
            if view == BACK:
                return on_ground(ground, [], shown + feathers, shins, all_moved(over, *by))
            return on_ground(ground, [], feathers, shins, shown)

        def necked(name, low):
            """The neck as HERON_NECKS has it from the side, `low` rows lower from the others."""
            if side:
                return dict(heads=[HERON_NECKS[name]])
            x, y, rows = neck[0]
            if low < 0:
                return dict(nod=(0, low))
            return dict(heads=[(x, y + low, rows[: len(rows) - low] if low < 7 else rows[:6])])

        def walks(t):
            a, b = gaits.foot(t), gaits.foot(t + 0.5)
            throws = (1 if side and t * 2 % 1 < 0.5 else 0, 0)
            return pose(((a[0] * 2.6, a[1] * 2), (b[0] * 2.6, b[1] * 2)), (0, gaits.bob(t)), throws)

        moves = {"stand": [pose()], "walk": [walks(t) for t in gaits.rounds(gaits.WALK)]}
        moves["fly"] = flight_birds.strokes("heron")[view]
        stabs = pose(**necked("stab", 9))
        darts = [pose(heads=turned([HERON_NECKS["lean"]], by)) for by in (18, 38)] + [pose(heads=raised([HERON_NECKS["stab"]], 26))] if side else [pose(**necked("lean", low)) for low in (4, 6, 8)]
        lifts = pose(heads=turned([HERON_NECKS["swallow"]], 45)) if side else pose(**necked("lean", 4))
        # Its `idle_times` say how long each is shown: it waits long and strikes quickly.
        moves["idle"] = [
            pose(**necked("in", 4)), pose(**necked("lean", 3)), *darts, stabs, stabs, lifts, pose(**necked("swallow", -1)),
        ]
        tucked = [shut(p) for p in ([HERON_NECKS["in"]] if side else necked("in", 4)["heads"])]
        moves["kneel"] = [pose(heads=[shut(p) for p in drawn_in(neck, n, 6)]) for n in (1, 2)]
        moves["sleep"] = [pose((None, (0, 0)), heads=tucked), pose((None, (0, 0)), (0, 0), (0, -1), heads=tucked)]
        moves["hurt"] = [pose(by=(-1 if side else 0, 1), heads=tucked), pose(((1, 1), (0, 0)), (-1 if side else 0, 0), heads=tucked), pose()]
        sunk = bottom(legs[:1]) - bottom(trunk)
        if side:
            fallen = [part(10, 16, "wv..........\nwwwww..bbb..\n.wwwwwwwkooo\n....wwwwwoOO")]
            shin = (0, 0, legs[0][2][3:])
            dead = on_ground(ground, [lying(far(shin), -5, ground - 4, left=True)], all_moved(trunk, 0, sunk), [lying(shin, -4, ground - 2, left=True)], fallen)
        else:
            low = [shut((p[0], p[1], p[2][:7])) for p in neck]
            hangs = all_moved(low, 0, ground - 1 - bottom(low))
            dead = on_ground(ground, [], (all_moved(low, 0, sunk + 3) if view == BACK else []) + all_moved(trunk, 0, sunk), [], hangs if view == FRONT else all_moved(over, 0, sunk))
        bent = [pose(((0, by), (0, by)), (0, by), heads=[shut(p) for p in drawn_in(neck, by // 2, 6)]) for by in (2, 4, 6)]
        if side:
            falls = [
                on_ground(
                    ground, [lying(far(shin), -4, ground - 4, left=True)], all_moved(trunk, 0, sunk - down), [lying(shin, -3, ground - 2, left=True)],
                    turned(clipped([shut(p) for p in all_moved(drawn_in(neck, 2, 6), 0, sunk - down)], ground - 3), by) if by < DROOPS[-1] else turned(fallen, -LIFTED),
                )
                for down, by in zip((0, 0, 0), DROOPS)
            ]
        else:
            falls = [
                on_ground(ground, [], (clipped(all_moved(low, 0, sunk + nod), ground - 1) if view == BACK else []) + all_moved(trunk, 0, sunk), [], clipped(all_moved(low, 0, sunk + nod), ground - 1) if view == FRONT else all_moved(over, 0, sunk))
                for nod in (3, 4, 5)
            ]
        moves["death"] = bent + falls + [dead]
        # In the air it is as low as it may be over the ground.
        sunk = max(0, bounds(moves["fly"])[3] - bounds(moves["stand"])[3])
        moves["fly"] = [{(x, y - sunk): c for (x, y), c in f.items()} for f in moves["fly"]]
        out.append(moves)
    FRAMES["heron"] = out


def snake(name, long, thick, swing, waves, zigzag):
    """A snake as a wave that runs down its body: from the side it goes to the right, from the front down the picture, from the back
    up. `long`: its length along the way; thick: columns of its middle; swing: how far it winds; waves: how many times; zigzag: the pattern of its back."""

    def body_at(points):
        """The cells of a body laid through `points`, [(x, y, thickness, how far from the head 0..1)], from the tail to the head."""
        cells, when = {}, {}
        for x, y, wide, s in points:
            wide = round(wide)
            left, top = round(x - wide / 2 + 0.01), round(y - wide / 2 + 0.01)
            own = [(left + i, top + j) for i in range(wide) for j in range(wide)]
            # Where it lies over itself a dark edge parts the two.
            for a, b in own:
                for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    at = (a + i, b + j)
                    if at in when and s - when[at] > 0.16:
                        cells[at] = "k"
            for a, b in own:
                cells[(a, b)] = "s" if b == top else "m" if b == top + wide - 1 else "l"
                when[(a, b)] = s
        n, last = 0, None
        for x, y, wide, s in points:
            wide = round(wide)
            if wide < 2 or s < 0.1:
                continue
            if last is None or abs(x - last[0]) + abs(y - last[1]) >= 1:
                last, n = (x, y), n + 1
                down = (0 if n % 4 < 2 else 1) if zigzag else 0
                at = (round(x - wide / 2 + 0.01) + (1 if wide > 2 else 0), round(y - wide / 2 + 0.01) + down)
                if (zigzag or n % 3 == 0) and cells.get(at, "k") != "k":
                    cells[at] = "b"
        return cells

    def width(s):
        return 1 if s < 0.2 else thick if 0.35 < s < 0.85 else max(1, thick - 1)

    HEADS = {
        SIDE: part(0, -2, ".hhh.\nyhhEh\nyyhhh\n.wwww") if not zigzag else part(0, -2, ".bhh.\nhbhEh\nhhhhh\n.wwww"),
        FRONT: part(-2, -1, ".hhh.\nyhhhy\nEhhhE\n.hhh.\n..w..") if not zigzag else part(-2, -1, ".bhb.\nhbhbh\nEhbhE\nhhhhh\n.hwh."),
        BACK: part(-2, -3, "..h..\n.hhh.\nhhhhh\nyhhhy\n.hhh.") if not zigzag else part(-2, -3, ".hhh.\nhhhhh\nhbhbh\nhhbhh\n.bhb."),
    }

    def put(cells, view, x, y, tongue=0, shut_eye=False, rows=None):
        hx, hy, rows = rows or HEADS[view]
        for j, r in enumerate(rows):
            for i, c in enumerate(r):
                if c != ".":
                    cells[(x + hx + i, y + hy + j)] = "k" if shut_eye and c == "E" else c
        if tongue and view != BACK:
            for t in range(tongue):
                cells[(x + 5 + t, y) if view == SIDE else (x, y + 4 + t)] = "r"
        return cells

    def edged(cells, tongue_free=True):
        out = dict(cells)
        for (x, y), c in cells.items():
            if c == "r":
                continue
            for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                out.setdefault((x + i, y + j), "k")
        return out

    def way_along(view, t, deep=1.0, stretch=1.0):
        points = []
        n = long * 4
        for i in range(n + 1):
            s = i / n
            wave = swing * deep * sin(2 * pi * (waves * s - t)) * min(1.0, 0.35 + s) * (1 if s < 0.8 else 1 - (s - 0.8) * 3)
            if view == SIDE:
                points.append((s * long * stretch, wave, width(s), s))
            else:
                # The way into the picture is shorter to the eye than the way across it.
                along = (s if view == FRONT else 1 - s) * long * 0.62 * stretch
                points.append((wave * 1.5, along, width(s), s))
        return points

    def slides(view, t, deep=1.0, stretch=1.0, tongue=0, eye=False):
        points = way_along(view, t, deep, stretch)
        x, y, _, _ = points[-1]
        return edged(put(body_at(points), view, round(x), round(y), tongue, eye))

    def coiled(view, up, ahead=0, eye=False, tongue=0, breath=0):
        """Lying in rings with the head on top, `up` rows over them and `ahead` columns out."""
        points = []
        n = 90
        # In the middle of where it lay straight.
        middle = long / 2 if view == SIDE else 0
        for i in range(n + 1):
            s = i / n
            ring = 1 - 0.5 * s
            a = 2 * pi * 2.2 * s + 0.6
            points.append((middle + 6.6 * ring * cos(a), 2.6 * ring * sin(a) - s * (5.5 + breath), width(0.15 + 0.7 * s), s))
        x, y = points[-1][:2]
        way = (1, 0) if view == SIDE else (0, 0.4) if view == FRONT else (0, -0.6)
        hx, hy = middle + (x - middle) * 0.2 + ahead * way[0], y - 1 - up + ahead * way[1]
        cells = body_at(points)
        neck = []
        for i in range(17):
            k = i / 16
            bow = sin(pi * k) * (-1.5 if view == SIDE and up else 0)
            neck.append((x + (hx - x) * k + bow, y + (hy - y) * k, 2, 1.2))
        cells.update(body_at(neck))
        return edged(put(cells, view, round(hx), round(hy), tongue, eye))

    def coiling(view, share):
        """On its way from lying straight to lying in rings, `share` of it done."""
        straight = way_along(view, 0.1)
        n = len(straight) - 1
        middle = straight[n // 2]
        points = []
        for x, y, wide, s in straight:
            ring = 1 - 0.5 * s
            a = 2 * pi * 2.2 * s + 0.6
            to = (middle[0] + 6.6 * ring * cos(a), middle[1] + 2.6 * ring * sin(a) - s * 5.5)
            points.append((x + (to[0] - x) * share, y + (to[1] - y) * share, wide, s))
        x, y, _, _ = points[-1]
        return edged(put(body_at(points), view, round(x), round(y)))

    def on_its_back(view):
        """Belly up, the mouth open and the tongue out."""
        cells = slides(view, 0.1, 1.3, 0.8)
        belly = {"s": "w", "l": "w", "m": "v", "b": "v", "h": "w", "y": "y", "E": "k"}
        out = {at: belly.get(c, c) for at, c in cells.items()}
        if view == SIDE:
            x = max(a for a, _ in out)
            y = [b for a, b in out if a == x][0]
            out.update({(x, y): "r", (x, y + 1): "r", (x + 1, y + 1): "r"})
        return out

    out = []
    for view in (SIDE, FRONT, BACK):
        moves = {"stand": [slides(view, 0.1)]}
        moves["walk"] = [slides(view, t) for t in gaits.rounds(gaits.WALK)]
        moves["run"] = [slides(view, t, 1.25, 0.9) for t in gaits.rounds(gaits.RUN)]
        moves["idle"] = [slides(view, 0.1, tongue=n) for n in (1, 2, 2, 1, 0, 1, 2, 0)]
        moves["kneel"] = [coiling(view, share) for share in (0.18, 0.38, 0.6, 0.82)]
        moves["sleep"] = [coiled(view, 0, eye=True, breath=0.6), coiled(view, 0, eye=True)]
        moves["hurt"] = [slides(view, 0.35, 1.5, 0.8, eye=True), slides(view, 0.6, 1.5, 0.8, eye=True), slides(view, 0.1)]
        if zigzag:
            moves["attack"] = [
                coiled(view, 2, tongue=2), coiled(view, 4, -2), coiled(view, 3, 8), coiled(view, 1, 12), coiled(view, 2, 6), coiled(view, 2),
            ]
        end = on_its_back(view)
        writhes = [slides(view, t, deep, 0.8, eye=True) for t, deep in ((0.25, 1.3), (0.4, 1.6), (0.55, 1.6), (0.7, 1.5), (0.9, 1.2))]
        moves["death"] = writhes + [squashed(end, 0.6), end]
        # Each on the same ground, the frames of its way by the lowest of them.
        ground = bounds(moves["stand"])[3]
        for state, frames in moves.items():
            down = [ground - bounds(frames if state in ("walk", "run") else [f])[3] for f in frames]
            moves[state] = [{(x, y + by): c for (x, y), c in f.items()} for f, by in zip(frames, down)]
        out.append(moves)
    FRAMES[name] = out


four_legged("moose", 3.4, (0, 9), 8, attack=(deer_side, deer_facing), grazing_head=[ANTLERS_DOWN, MOOSE_GRAZING], hips=True, curled=True,
            dead_head=[ANTLERS_DEAD, part(13, 16, FALLEN_HEAD)], stoop=(28, 5))
four_legged("moose_cow", 3.4, (0, 9), 8, attack=(deer_side, deer_facing), grazing_head=[MOOSE_GRAZING], hips=True, curled=True,
            dead_head=[part(13, 16, FALLEN_HEAD)], stoop=(28, 5))
four_legged("moose_calf", 2.4, (0, 7), 7, grazing_head=[CALF_GRAZING], hips=True, curled=True, dead_head=[CALF_DEAD])
four_legged("beaver", 1.4, (1, 2), 1, falls=1, hips=True)
gnaws()
four_legged("crocodile", 1.6, (1, 1), 2, attack=(crocodile_side, crocodile_facing), falls=1, hips=True)
turned_over("crocodile")
turtle()
heron()
snake("grass_snake", 22, 2, 2.0, 1.6, False)
snake("viper", 22, 3, 2.0, 1.3, True)
