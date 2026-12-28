"""The movements of the beasts of beasts.py: their parts leaned, lifted, lowered and turned from frame to frame.

FRAMES[name][view][state] is a list of frames, each {(column, row): letter} with the outline laid (beast_kit.drawn); the views
are 0 the side, 1 the front, 2 the back. The states: stand, walk, run, limp (as many frames as gaits.py says), idle (the head on
its way down in two frames, in STOOPS where it is drawn anew at the ground, at the ground in three, then the tail one way and the other, the head up), kneel (on its way to the
ground, two frames), sleep (two: breathing out and in), attack (only the bear, the boar and the wildcat), hurt, death (DEATH
frames, the last lies still).
"""
from math import cos, pi, sin

import beast_kit
import gaits
from beast_joints import risen
from beast_kit import clipped, far, moved, part, raised, turned
from beasts import PARTS

SIDE, FRONT, BACK = 0, 1, 2
FRAMES = {}
# The frames of a death: struck, its knees giving way, down on the ground, the head sinking after it.
DEATH = 7
# The frames of a head that is drawn anew at the ground on its way there, and how far a falling neck is turned (degrees).
STOOPS = 5
DROOPS = (14, 34, 58)
# How far the head at the ground is turned up from there in the last frame before it.
LIFTED = 20


def all_moved(parts, dx=0, dy=0):
    return [moved(p, dx, dy) for p in parts]


def bottom(parts):
    return max(p[1] + len(p[2]) for p in parts)


def swollen(parts):
    """The largest of `parts` a row higher, its middle row twice, as it breathes in."""
    big = max(range(len(parts)), key=lambda i: sum(len(r) - r.count(".") for r in parts[i][2]))
    x, y, rows = parts[big]
    half = len(rows) // 2
    return parts[:big] + [(x, y - 1, rows[:half] + rows[half - 1 : half] + rows[half:])] + parts[big + 1 :]


def ground_of(view):
    """The row past the outline under the paws of a beast standing in `view`."""
    return max(y for _, y in beast_kit.drawn(*view))


def on_ground(ground, *layers):
    """The layers laid (drawn), each lifted as one so that none of it goes under the ground."""
    lifted = []
    for parts in layers:
        under = bottom(parts) - ground if parts else 0
        lifted.append(all_moved(parts, 0, -under) if under > 0 else parts)
    return beast_kit.drawn(*lifted)


def leg(p, reach, lift, sunk, kneels=False):
    """Leg `p` with its paw `reach` columns ahead and `lift` rows up under a body moved down by `sunk` rows: it grows up to one
    that rose. One that `kneels` is bent with the paw left on the ground."""
    x, y, rows = p[0], p[1], list(p[2])
    lift = min(lift, len(rows) - 2)
    if lift:
        del rows[1 : 1 + lift]
    leans = [round(reach * j / max(1, len(rows) - 1)) for j in range(len(rows))]
    left = min(leans + [0])
    wide = max(map(len, rows)) + max(leans + [0]) - left
    rows = [("." * (lean - left) + r).ljust(wide, ".") for lean, r in zip(leans, rows)]
    if kneels:
        y += lift
    if sunk < 0:
        rows = [rows[0]] * -sunk + rows
        y += sunk
    return (x + left, y, rows)


def hung(p, reach, lift, sunk, kneels=False, hind=False):
    """The same for leg `p` drawn from the hip or the shoulder down: its top stays on the body, `sunk` rows lower, and the whole of it
    swings from there. A paw in the air bends the joints: the knee of a hind leg goes ahead and its hock back, the wrist of a fore
    leg ahead."""
    x, y, rows = p
    tall = max(4, len(rows) - sunk - lift)
    low = 2
    thigh, room = rows[:-low], tall - low
    drawn = [thigh[min(len(thigh) - 1, i * len(thigh) // room)] for i in range(room)] + rows[-low:]
    bend = 0 if kneels or not lift else 1.2
    aside = []
    for j in range(tall):
        down = j / (tall - 1)
        aside.append(round(reach * down + bend * sin((2 if hind else 1) * pi * down)))
    left = min(aside)
    wide = max(aside) - left + max(map(len, rows))
    return (x + left, y + sunk, [("." * (a - left) + r).ljust(wide, ".") for a, r in zip(aside, drawn)])


def shut(p):
    """Head `p` with its eyes shut: a dark line where their lowest row was."""
    grid = [list(r) for r in p[2]]
    for i in range(len(grid[0])):
        eye = [j for j in range(len(grid)) if grid[j][i] in "Eey"]
        for j in eye:
            grid[j][i] = "k" if j == eye[-1] else "l"
    return (p[0], p[1], ["".join(r) for r in grid])


def lying(p, x, y, left=False):
    """Leg `p` stretched on the ground at (x, y), its paw to the right (or to the `left`)."""
    rows = ["".join(r[i] for r in p[2]) for i in range(len(p[2][0]))]
    rows = [r for r in rows if set(r) != {"."}][:3]
    return (x, y, [r[::-1] for r in rows] if left else rows)


def four_legged(name, step, graze, sinks, attack=None, grazing_head=None, falls=3, hips=False, curled=False, dead_head=None, worn=(), stoop=(58, 0)):
    """The movements of a beast on four legs. step: how far a paw reaches; graze: (columns, rows) its head is moved by to the
    ground, `grazing_head` drawn there instead where given; sinks: how many rows lower it lies; falls: how much lower than its
    body the head of a dead one is; attack: side_attack, front_attack of the beast; hips: its legs in the side view are drawn from
    the hip and the shoulder down and swing from there; curled: its long legs and its neck fold under it as it sleeps;
    dead_head: its head and its neck along the ground; worn: what hangs on its side over the legs; stoop: how far its neck is turned (degrees) and lowered
    (rows) on the way to `grazing_head`: little for one with great antlers."""
    FRAMES[name] = [
        four_legged_side(name, step, graze, sinks, attack, grazing_head, falls, hips, curled, dead_head, worn, stoop),
        four_legged_facing(name, FRONT, graze, sinks, attack, STOOPS if grazing_head else 2),
        four_legged_facing(name, BACK, graze, sinks, attack, STOOPS if grazing_head else 2),
    ]


def four_legged_side(name, step, graze, sinks, attack, grazing_head, falls, hips, curled, dead_head, worn, stoop):
    back, body, near, head = PARTS[name][SIDE]
    ground = ground_of(PARTS[name][SIDE])
    far_hind, far_fore, *tail = back
    hind, fore = near
    curled = curled or name in ("deer", "doe", "fawn")
    # Of a leg drawn from the hip only the shin is seen as it lies: two columns of it, whole along their length.
    shin = lambda p: (p[0], p[1], [(r.replace(".", "") * 2)[:2] for r in p[2][-(7 if dead_head else 5) :]])
    shins = [shin(p) if hips else p for p in (hind, fore, far_hind, far_fore)]

    def laden(dx, dy):
        return all_moved(worn, dx, min(dy, ground - bottom(body)))

    def pose(hinds=((0, 0), (0, 0)), fores=((0, 0), (0, 0)), body_by=(0, 0), head_by=(0, 0), tail_by=(0, 0), heads=None, kneels=False):
        """hinds, fores: (reach, lift) of the near paw and of the far one; body_by moves all but the paws."""
        bx, by = body_by

        def under(p, at):
            if hips:
                return hung(moved(p, bx), at[0], at[1], by, kneels, p in (hind, far_hind))
            return leg(moved(p, bx), at[0], at[1], by, kneels)

        return on_ground(
            ground,
            [under(far_hind, hinds[1]), under(far_fore, fores[1])] + all_moved(tail, bx + tail_by[0], by + tail_by[1]),
            all_moved(body, bx, by),
            [under(hind, hinds[0]), under(fore, fores[0])] + laden(bx, by),
            all_moved(heads or head, bx + head_by[0], by + head_by[1]),
        )

    def reached(q, more=0):
        return (q[0] * step + more, q[1])

    def walks(t):
        hind_at, fore_at, far_hind_at, far_fore_at = map(reached, gaits.feet(t))
        return pose((hind_at, far_hind_at), (fore_at, far_fore_at), (0, gaits.bob(t)), (0, gaits.nod(t)), (0, gaits.sway(t)))

    def limps(t):
        hind_at, _, far_hind_at, far_fore_at = map(reached, gaits.feet(t))
        low = gaits.whole(gaits.LIMP_BODY, t), gaits.whole(gaits.LIMP_HEAD, t)
        return pose((hind_at, far_hind_at), ((step * 0.4, 2 if hips else 3), far_fore_at), (0, low[0]), (0, low[1]))

    def runs(t):
        hind_at, fore_at, far_hind_at, far_fore_at = gaits.gallop(t)
        return pose(
            (reached(hind_at), reached(far_hind_at, 1)),
            (reached(fore_at), reached(far_fore_at, 1)),
            (0, gaits.whole(gaits.RUN_BODY, t)),
            (1, gaits.whole(gaits.RUN_HEAD, t)),
            (-1, gaits.whole(gaits.RUN_TAIL, t)),
        )

    out = {"stand": [pose()]}
    out["walk"] = [walks(t) for t in gaits.rounds(gaits.WALK)]
    out["limp"] = [limps(t) for t in gaits.rounds(gaits.WALK)]
    out["run"] = [runs(t) for t in gaits.rounds(gaits.RUN)]
    down = grazing_head or all_moved(head, *graze)
    stoops = [
        pose(head_by=(round(graze[0] * 0.3), max(1, round(graze[1] * 0.3)))),
        pose(head_by=(round(graze[0] * 0.7), max(1, round(graze[1] * 0.7)))),
    ]
    if grazing_head:
        shares = [(i + 1) / (STOOPS - 1) for i in range(STOOPS - 1)]
        stoops = [pose(heads=turned(head, stoop[0] * k), head_by=(0, round(stoop[1] * k))) for k in shares]
        stoops.append(pose(heads=raised(grazing_head, 26)))
    out["idle"] = stoops + [
        pose(heads=down),
        pose(heads=all_moved(down, 0, -1)),
        pose(heads=down, tail_by=(0, 1)),
        pose(tail_by=(0, -1)),
        pose(tail_by=(0, 1)),
        pose(head_by=(0, -1)),
    ]
    asleep = [shut(p) for p in head]

    def paw(p, dx):
        knee, sole = p[2][-2:]
        return (p[0] + dx, bottom([hind]) - 2, [(knee + "...")[: len(sole) + 1], sole.ljust(len(sole) + 1, ".")])

    def folded(share, heads):
        low = round(sinks * share)
        return pose(((0, low), (0, low)), ((0, low), (0, low)), (0, low), (0, 0), heads=heads, kneels=True)

    out["kneel"] = [folded(0.35, None), folded(0.7, None)]
    out["sleep"] = [
        on_ground(
            ground,
            [] if curled else all_moved(tail, 0, sinks - 1),
            all_moved(trunk, 0, sinks),
            [paw(hind, 1), paw(fore, 2)] + laden(0, sinks),
            all_moved(asleep, 0, sinks + (0 if curled else 2)),
        )
        for trunk in (swollen(body), body)
    ]
    out["hurt"] = [
        pose(fores=((1, 0), (1, 0)), body_by=(-1, 1), head_by=(-1, 1), heads=asleep),
        pose(fores=((3, 1), (3, 0)), body_by=(-2, 0), head_by=(-1, -1), heads=asleep),
        pose(body_by=(-1, 0)),
    ]
    floor = bottom([hind])
    # On its side: the legs drawn from the hip are seen under the body.
    low = max(1, sinks - 2) if hips else sinks + 1
    dead = on_ground(
        ground,
        [lying(shins[2], shins[2][0] + 1, floor - 4), lying(shins[3], shins[3][0] + 1, floor - 4)] + all_moved(tail, 0, low),
        all_moved(body, 0, low),
        [lying(shins[0], shins[0][0] + 3, floor - 2), lying(shins[1], shins[1][0] + 3, floor - 2)] + laden(0, low),
        dead_head or all_moved(asleep, 1, low + falls),
    )
    # Where its head is as it lies there, share by share; a long neck falls along the ground from where it stood.
    sagging = [all_moved(asleep, 1, low + falls - more) for more in (3, 2, 1)]
    if dead_head:
        sagging = [turned(clipped(all_moved(asleep, 0, low + 2), floor), by * stoop[0] / 58) for by in DROOPS[:2]]
        sagging.append(turned(dead_head, -LIFTED))

    def lies(down, up, heads):
        return on_ground(
            ground,
            all_moved(tail, 0, down),
            all_moved(body, 0, down),
            [lying(shins[0], shins[0][0] + 2, floor - up), lying(shins[1], shins[1][0] + 2, floor - up)] + laden(0, down),
            heads,
        )

    out["death"] = [
        pose(((1, 1), (1, 1)), ((0, 1), (0, 1)), (-1, 1), (-1, 1), heads=asleep, kneels=True),
        pose(((1, 2), (1, 2)), ((2, 2), (2, 2)), (0, 2), (0, 2), heads=asleep, kneels=True),
        folded(max(2.4, (sinks + 1.4) / 2) / sinks, all_moved(asleep, 0, 2)),
        lies(sinks - 1, 3, sagging[0]),
        lies(low, 2, sagging[1]),
        lies(low, 2, sagging[2]),
        dead,
    ]
    if attack:
        out["attack"] = attack[0](pose, ground)
    return out


def four_legged_facing(name, view, graze, sinks, attack, stoops):
    """The same seen from the front or the back, `view`; `stoops`: the frames of its head on the way down, as many as from the side."""
    back, body, near, head = PARTS[name][view]
    ground = ground_of(PARTS[name][view])
    left, right = near
    front = view == FRONT
    # From the back the head is behind the body and the tail before it.
    tail = [] if front else head
    heads_up = head if front else body[:-1]
    trunk = body if front else body[-1:]
    bushy = name in ("fox", "cat", "fennec")  # what is behind them is the tail, there as they fall too

    def pose(lifts=(0, 0), body_by=0, head_by=0, tail_by=0, heads=None, x=0, legs=True, kneels=False):
        shown = all_moved(heads or heads_up, x, body_by + head_by)
        paws = [leg(moved(p, x), 0, lift, body_by, kneels) for p, lift in zip((left, right), lifts)] if legs else []
        behind = all_moved(back, x, 0 if legs else body_by) if legs or bushy else []
        if front:
            return on_ground(ground, behind, all_moved(trunk, x, body_by), paws, shown)
        return on_ground(ground, behind, shown + all_moved(trunk, x, body_by), paws, all_moved(tail, x + tail_by, body_by))

    lifted = lambda t: gaits.foot(t)[1]
    out = {"stand": [pose()]}
    out["walk"] = [
        pose((lifted(t), lifted(t + 0.5)), gaits.bob(t), gaits.nod(t), gaits.wag(t)) for t in gaits.rounds(gaits.WALK)
    ]
    out["limp"] = [
        pose((lifted(t), 2), gaits.whole(gaits.LIMP_BODY, t), min(1, gaits.whole(gaits.LIMP_HEAD, t)), gaits.wag(t))
        for t in gaits.rounds(gaits.WALK)
    ]
    out["run"] = [
        pose(
            (gaits.whole(gaits.END_LEFT, t), gaits.whole(gaits.END_RIGHT, t)),
            gaits.whole(gaits.END_BODY, t),
            gaits.whole(gaits.END_HEAD, t),
            gaits.wag(t),
        )
        for t in gaits.rounds(gaits.RUN)
    ]
    down = graze[1] + (1 if front else 2)
    shares = (0.3, 0.7) if stoops == 2 else [(i + 1) / (stoops + 1) for i in range(stoops)]
    out["idle"] = [pose(head_by=max(1, round(down * share))) for share in shares] + [
        pose(head_by=down),
        pose(head_by=down - 1),
        pose(head_by=down, tail_by=1),
        pose(tail_by=-1),
        pose(tail_by=1),
        pose(head_by=-1),
    ]
    out["kneel"] = [pose((low, low), low, 0, kneels=True) for low in (round(sinks * 0.35), round(sinks * 0.7))]
    asleep = [shut(p) for p in heads_up]
    floor = bottom([left])
    if front:
        soles = [(p[0], floor - 1, p[2][-1:]) for p in (left, right)]
        out["sleep"] = [
            on_ground(ground, [], all_moved(body_now, 0, sinks), soles, all_moved(asleep, 0, sinks + 2))
            for body_now in (swollen(trunk), trunk)
        ]
    else:
        out["sleep"] = [
            on_ground(ground, [], all_moved(asleep, 0, sinks + 1) + all_moved(body_now, 0, sinks), [], all_moved(tail, 0, sinks - 1))
            for body_now in (swollen(trunk), trunk)
        ]
    out["hurt"] = [pose(body_by=1, heads=asleep), pose((1, 0), 0, -1, heads=asleep, x=1), pose()]
    low = sinks + 1
    dead = on_ground(
        ground,
        [],
        ([] if front else all_moved(asleep, 0, low + 2)) + all_moved(trunk, 0, low),
        [lying(left, left[0] - len(left[2]) + 1, floor - 2, left=True), lying(right, right[0] + 1, floor - 2)],
        all_moved(asleep, 0, low + 3) if front else all_moved(tail, 0, low - 1),
    )

    def sinking(down, nod):
        return pose(body_by=down, head_by=nod, heads=asleep, legs=False)

    out["death"] = [
        pose(body_by=1, heads=asleep),
        pose((2, 2), 2, 1, heads=asleep, kneels=True),
        pose((max(2, sinks // 2),) * 2, max(2, sinks // 2), 2, heads=asleep, kneels=True),
        sinking(sinks - 1, 2),
        sinking(sinks, 2),
        sinking(low, 2),
        dead,
    ]
    if attack:
        out["attack"] = attack[1](pose, ground, view)
    return out


def boar_side(pose, _ground):
    """It lowers its head and paws the ground (the first three), then runs its tusks in and throws the head up."""
    return [
        pose(body_by=(0, 1), head_by=(0, 2)),
        pose(fores=((-3, 1), (0, 0)), body_by=(-1, 1), head_by=(-1, 2)),
        pose(fores=((2, 2), (0, 0)), body_by=(-1, 1), head_by=(-1, 2)),
        pose(((-4, 0), (-4, 0)), ((4, 0), (4, 0)), (3, -1), (1, 2)),
        pose(((-3, 0), (-2, 0)), ((2, 0), (3, 0)), (4, -1), (1, -2)),
        pose(body_by=(1, 0)),
    ]


def boar_facing(pose, _ground, _view):
    return [
        pose(body_by=1, head_by=2),
        pose((2, 0), 1, 2),
        pose(body_by=1, head_by=2),
        pose((2, 0), -1, 2),
        pose((0, 2), -1, -2),
        pose(),
    ]


def cat_side(pose, _ground):
    """It crouches and springs."""
    return [
        pose(body_by=(-1, 1), head_by=(0, 2)),
        pose(((-2, 0), (-2, 0)), ((2, 2), (3, 2)), (1, -1), (0, 0)),
        pose(((-3, 1), (-3, 1)), ((4, 1), (5, 1)), (3, -3), (1, 0)),
        pose(((-1, 0), (-1, 0)), ((4, 0), (5, 0)), (4, -1), (1, 1)),
        pose(fores=((3, 0), (4, 0)), body_by=(4, 0), head_by=(1, 2)),
        pose(body_by=(1, 0), head_by=(0, 1)),
    ]


def cat_facing(pose, _ground, _view):
    return [pose(body_by=1, head_by=1), pose(body_by=-1), pose(body_by=-3), pose(body_by=-1, head_by=1), pose(head_by=2), pose(head_by=1)]


def deer_side(pose, _ground):
    """It stamps with its head down (the first two), rears and strikes out with its fore hooves."""
    return [
        pose(body_by=(-1, 1), head_by=(0, 2)),
        pose(fores=((2, 3), (0, 0)), body_by=(-1, 0), head_by=(0, 2)),
        pose(((-1, 0), (-1, 0)), ((5, 4), (3, 5)), (-1, -3), (-1, -2)),
        pose(((-3, 0), (-2, 0)), ((6, 1), (5, 2)), (2, -2), (1, 0)),
        pose(((-2, 0), (-2, 0)), ((3, 0), (4, 0)), (2, 1), (1, 3)),
        pose(body_by=(1, 0), head_by=(0, 1)),
    ]


def deer_facing(pose, _ground, _view):
    return [
        pose(body_by=1, head_by=2),
        pose((2, 0), 0, 2),
        pose((4, 5), -3, -1),
        pose((3, 1), -2, 1),
        pose(body_by=1, head_by=3),
        pose(head_by=1),
    ]


# The bear's blow (beast_joints.risen): it pushes itself up, stands with both paws raised and draws one back (held till the
# blow); that one comes over its head, out ahead and down, and it drops after it. An arm: the turns of the upper arm, the
# forearm and the paw, each (up from ahead, out from its middle).
BEAR_RISES = [
    dict(hip=(6.0, 7.8), lean=16, look=12, right=18, left=((-66, 0), (-36, 0), (-20, 0))),
    dict(hip=(5.6, 8.8), lean=42, look=32, right=((-62, 15), (-25, 5), (-55, 5)), left=((-48, 15), (-10, 5), (-40, 5))),
    dict(hip=(5.2, 9.6), lean=64, look=50, right=((-62, 30), (18, 10), (0, 10)), left=((-35, 30), (38, 10), (15, 10))),
    dict(hip=(5.0, 10.0), lean=78, look=60, right=((-120, 45), (48, 25), (80, 5)), left=((-18, 45), (58, 15), (80, 5))),
    dict(hip=(5.0, 10.0), lean=84, look=62, right=((150, 40), (80, 15), (88, 0)), left=((-20, 40), (45, 10), (60, 5))),
]
BEAR_STRIKES = [
    dict(hip=(5.4, 9.8), lean=73, look=40, right=((98, 40), (62, 15), (35, 10)), left=((-40, 35), (15, 0), (10, 0))),
    dict(
        hip=(6.0, 9.4), lean=59, look=30, right=((12, 20), (-8, 5), (-25, 5)), left=((-75, 25), (-20, 0), (-30, 0)),
        facing=dict(right=((0, 55), (-60, -50), (-60, -40)), left=((-75, 25), (-40, 0), (-60, 0))),
    ),
    dict(
        hip=(6.4, 9.0), lean=45, look=18, right=((-18, -10), (-38, -25), (-55, -25)), left=((-80, 20), (-42, 0), (-40, 0)),
        facing=dict(right=((-50, 20), (-25, -72), (-60, -50)), left=((-80, 20), (-50, 0), (-50, 0))),
    ),
    dict(
        hip=(6.4, 8.4), lean=27, look=12, right=((-60, -5), (-55, -5), (-20, -5)), left=((-58, 5), (-48, 0), (-15, 0)),
        facing=dict(lean=18, right=18, left=18),
    ),
]


def bear_side(pose, _ground):
    """It gathers (the first), rises, strikes, lands on its fore paws and gets up."""
    return [
        pose(body_by=(-1, 1), head_by=(0, 2)),
        *[risen(SIDE, **at) for at in BEAR_RISES + BEAR_STRIKES],
        pose(fores=((5, 0), (3, 0)), body_by=(2, 1), head_by=(1, 3)),
        pose(fores=((3, 0), (2, 0)), body_by=(1, 1), head_by=(1, 2)),
        pose(body_by=(1, 0), head_by=(0, 1)),
    ]


def bear_facing(pose, _ground, view):
    return [
        pose(body_by=1, head_by=1),
        *[risen(view, **at) for at in BEAR_RISES + BEAR_STRIKES],
        pose(body_by=1, head_by=3),
        pose(body_by=1, head_by=2),
        pose(head_by=1),
    ]


# When in a round of its leaps a hopper is down again.
LANDS = 0.85


def hopper(name, hinds, fores, tails, sinks, graze, high):
    """The movements of one that goes in leaps. hinds, fores: the parts of its hind and fore legs sitting, in the air and coming
    down; tails: its tail sitting and in the air (none for one whose tail is in the body); sinks: how many rows its body lies
    lower; high: how many rows it leaps in the walk."""
    out = []
    for view in (SIDE, FRONT, BACK):
        back, body, near, head = PARTS[name][view]
        ground = ground_of(PARTS[name][view])
        side = view == SIDE
        nape = view == BACK and len(body) > 1  # its head is among the parts of the body, behind the rump

        def pose(up=0, legs=0, stretched=0, head_by=(0, 0), heads=None, paws=None, tilt=0):
            """legs: which of `hinds` and `fores` (of these `paws` where given); stretched: which of `tails`; tilt: how many degrees
            its nose is down."""
            dx, dy = head_by[0], head_by[1] - up
            if side:
                trunk = ([tails[stretched]] if tails else []) + [body[-1]]
                ahead = fores[legs if paws is None else paws]
                behind = [far(p, 1, 0) for p in ahead]
                shown = all_moved(heads or head, dx, dy)
                layers = [all_moved(behind, 0, -up), all_moved(trunk, 0, -up), all_moved(hinds[legs] + ahead, 0, -up), shown]
                if tilt:
                    layers = [turned(parts, tilt, (3, ground - 3)) for parts in layers]
                return on_ground(ground, *layers)
            if nape:
                trunk = all_moved(heads or body[:1], dx, dy) + all_moved(body[1:], 0, -up)
                return on_ground(ground, all_moved(back, 0, -up), trunk, all_moved(near, 0, -up), all_moved(head, 0, -up))
            shown = all_moved(heads or head, dx, dy)
            return on_ground(ground, all_moved(back, 0, -up), all_moved(body, 0, -up), all_moved(near, 0, -up), shown)

        def leap(rows, n, crouches):
            """It gathers itself in the first `crouches` of the round, is in the air till LANDS and sinks as it lands."""
            shown = []
            for t in gaits.rounds(n):
                if t < crouches:
                    shown.append(pose(head_by=(0, 0 if t < crouches * 0.4 else 1)))
                elif t < LANDS:
                    air = (t - crouches) / (LANDS - crouches)
                    shown.append(pose(round(rows * (1 - (2 * air - 1) ** 2) + 0.4), 1 if air < 0.7 else 2, 1))
                else:
                    shown.append(pose(head_by=(0, 1)))
            return shown

        moves = {"stand": [pose()], "walk": leap(high, gaits.WALK, 0.25), "run": leap(high * 1.6, gaits.RUN, 0.15)}
        limp = [pose(), pose(head_by=(0, 1)), pose(1), pose(1, head_by=(0, 1)), pose(head_by=(0, 1)), pose()]
        moves["limp"] = [limp[i * 6 // gaits.WALK] for i in range(gaits.WALK)]
        dx, dy = graze if side else (0, graze[1])
        moves["idle"] = [
            pose(head_by=(round(dx * 0.4), 1)),
            pose(head_by=(dx, max(1, round(dy * 0.6)))),
            pose(head_by=(dx, dy)),
            pose(head_by=(dx, dy - 1)),
            pose(head_by=(dx, dy)),
            pose(head_by=(0, 1)),
            pose(),
            pose(head_by=(0, -1)),
        ]
        moves["kneel"] = [pose(head_by=(0, 1)), pose(head_by=(0, max(1, graze[1] // 2)))]
        asleep = [shut(p) for p in (body[:1] if nape else head)]
        lower = [(x, y, rows[: len(rows) - sinks]) for x, y, rows in body]
        if side:

            def lies(stretched, paws, head_x, breathes=False, down=sinks, nod=graze[1]):
                cut = [(x, y, rows[: len(rows) - down]) for x, y, rows in body[-1:]]
                trunk = ([tails[stretched]] if tails else []) + (swollen(cut) if breathes else cut)
                return on_ground(ground, [], all_moved(trunk, 0, down), paws, all_moved(asleep, head_x, nod))

            dead = lies(1, hinds[1] + fores[1], 1)
            moves["sleep"] = [lies(0, hinds[0], 0, True), lies(0, hinds[0], 0)]
            falls = [
                lies(1, hinds[2] + fores[2], 0, down=max(0, sinks - 2), nod=max(1, graze[1] - 2)),
                lies(1, hinds[1] + fores[1], 1, down=max(0, sinks - 1), nod=max(1, graze[1] - 1)),
            ]
            leaps = [pose(1, 0, 0, (0, 1), asleep), pose(2, 1, 1, (0, 1), asleep), pose(1, 2, 1, (0, 2), asleep)]
            moves["death"] = [pose(head_by=(0, 1), heads=asleep)] + leaps + falls + [dead]
        else:
            trunk = [shut(p) for p in lower] if view == FRONT else lower
            shown = all_moved(asleep, 0, min(graze[1], 2)) if view == FRONT else all_moved(head, 0, sinks)
            paws = near if name == "frog" else []
            # Its tail is behind it as it lies too.
            behind = all_moved(back, 0, sinks) if name == "squirrel" else []
            asleep_there = on_ground(ground, behind, all_moved(trunk, 0, sinks), paws, shown)
            moves["sleep"] = [on_ground(ground, behind, all_moved(swollen(trunk), 0, sinks), paws, shown), asleep_there]
            moves["death"] = [pose(head_by=(0, 1), heads=asleep), pose(1, heads=asleep), pose(2, heads=asleep), pose(1, heads=asleep)]
            moves["death"] += [pose(head_by=(0, 1), heads=asleep), pose(head_by=(0, 2), heads=asleep), asleep_there]
        if name == "frog":
            # Its nose up as it springs off, down as it comes to the ground.
            tilts = ((1, -15), (1, -9), (1, -4), (1, 0), (1, 8), (2, 14), (2, 6), (0, 0))
            moves["leap"] = [pose(0 if legs == 0 else 1, legs, 1, tilt=by) for legs, by in tilts]
        moves["hurt"] = [pose(head_by=(-1 if side else 0, 1), heads=asleep), pose(2, 1, heads=asleep, paws=0), pose()]
        out.append(moves)
    FRAMES[name] = out


def hedgehog():
    """It trots on its short legs, and struck, killed or asleep it is a ball of spines."""
    ball = part(0, 0, """
...m.m.m..
.m.smsmsm.
.mlmlmlmlm
msmsmsmsmm
mlmlmlmlmm
msmsmsmsmd
.mlmlmlmd.
..dmdmdm..
""")
    out = []
    for view in (SIDE, FRONT, BACK):
        _back, body, (hind, fore), head = PARTS["hedgehog"][view]
        ground = ground_of(PARTS["hedgehog"][view])

        def pose(step=0, up=0, head_by=(0, 0), heads=None):
            shown = all_moved(heads or head, head_by[0], head_by[1] - up)
            return on_ground(ground, [], all_moved(body, 0, -up), [moved(hind, step), moved(fore, -step)], shown)

        ahead = (lambda t: round(1.3 * cos(2 * pi * t))) if view == SIDE else (lambda t: 0)
        moves = {"stand": [pose()]}
        moves["walk"] = [pose(ahead(t), -gaits.bob(t), (0, gaits.nod(t) + gaits.bob(t))) for t in gaits.rounds(gaits.WALK)]
        moves["limp"] = moves["walk"]
        moves["run"] = [pose(ahead(2 * t) * 2, 1 if sin(4 * pi * t) > 0.3 else 0) for t in gaits.rounds(gaits.RUN)]
        nose = lambda dx, dy: pose(head_by=(dx, dy))
        moves["idle"] = [nose(0, 0), nose(1, 0), nose(1, 1), nose(0, 1), nose(1, 1), nose(0, 1), nose(0, 0), nose(0, -1)]
        asleep = [shut(p) for p in head]
        rolled = on_ground(ground, [], [ball], [], [])
        moves["kneel"] = [pose(head_by=(-1, 1)), pose(head_by=(-2, 1), heads=asleep)]
        moves["sleep"] = [on_ground(ground, [], swollen([ball]), [], []), rolled]
        moves["hurt"] = [pose(head_by=(-1, 0), heads=asleep), rolled, rolled]
        bounced = {(x, y - 1): c for (x, y), c in rolled.items()}
        moves["death"] = [pose(heads=asleep), *moves["kneel"], rolled, bounced, rolled, rolled]
        out.append(moves)
    FRAMES["hedgehog"] = out


DEER_GRAZING = [
    part(18, 14, "h..h..\n.h.h.h\n.hhhh.\n..hh..\n..H..."),
    part(11, 12, """
.lls......
.llll.....
.mllls....
..mllls...
...mlls...
..mmmllm..
.mOmslEel.
....mleell
.....lllnn
.....wwwn.
"""),
]
FAWN_GRAZING = [
    part(7, 9, """
.lls....
.llls...
..mlls..
.mOmsll.
...mlEel
...leeln
....lwwn
"""),
]
four_legged("bear", 2, (1, 6), 7, attack=(bear_side, bear_facing))
four_legged("deer", 3, (0, 6), 6, attack=(deer_side, deer_facing), grazing_head=DEER_GRAZING, falls=5, stoop=(44, 2))
four_legged("doe", 3, (0, 6), 6, attack=(deer_side, deer_facing), grazing_head=DEER_GRAZING[1:], falls=5, stoop=(44, 2))
four_legged("boar", 2, (1, 3), 3, attack=(boar_side, boar_facing))
four_legged("fox", 2, (1, 3), 3)
four_legged("bear_cub", 1.5, (1, 4), 4, falls=2)
four_legged("fawn", 2, (0, 6), 5, grazing_head=FAWN_GRAZING, falls=4)
four_legged("piglet", 1.3, (1, 2), 2, falls=2)
four_legged("cat", 2, (1, 3), 3, attack=(cat_side, cat_facing))
hopper(
    "rabbit",
    [[part(1, 10, ".mmm\n.mmmd\n.lmmmm")], [part(-4, 9, "...mmm\n.mmmm.\nlmm...")], [part(2, 10, "mmm.\n.mmmm\n...mml")]],
    [[part(6, 10, "mm\nmm\nmmm")], [part(7, 9, "mmm..\n..mmm\n...mm")], [part(7, 10, "mm\n.mm\n..mm")]],
    None, 1, (1, 4), 5,
)
hopper(
    "squirrel",
    [[part(0, 8, ".mmlll")], [part(-3, 7, "..mmm\nlmmm.")], [part(1, 8, "mmm.\n.mmll")]],
    [[part(5, 5, "m..\n.mm")], [part(5, 6, "mmm.\n..mm")], [part(5, 7, "mm.\n.mm\n..m")]],
    [PARTS["squirrel"][SIDE][1][0], part(-9, 1, "..sssss...\n.sllmllls.\nslllllmlll\nlmlllmlllm\n.mmllllmm.\n...mmmm...")],
    1, (1, 3), 4,
)
hopper(
    "frog",
    [[part(0, 3, ".mmm\nmmdm\nllll")], [part(-5, 3, "....mm\n..mmmd\nllm...")], [part(-1, 4, "mmmm\n.lll")]],
    [[part(5, 4, "m.\nll")], [part(6, 3, "mm.\n.ml")], [part(6, 4, "mm\n.ll")]],
    None, 0, (0, 1), 4,
)
hedgehog()
