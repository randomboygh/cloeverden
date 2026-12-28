"""The movements of the beasts of beasts.py: their parts leaned, lifted, lowered and turned from frame to frame.

FRAMES[name][view][state] is a list of frames, each {(column, row): letter} with the outline laid (beast_kit.drawn); the views
are 0 the side, 1 the front, 2 the back. The states: stand, walk, run, idle (one animation: the head goes down to the ground in
its second frame, stays there to the fourth and comes up), sleep, attack (only the bear, the boar and the wildcat), hurt, death
(the last two frames lie still) and limp.
"""
import beast_kit
from beast_kit import far, mirrored, moved, part
from beasts import PARTS

SIDE, FRONT, BACK = 0, 1, 2
# Where a paw is in the six frames of a round, for paws that go at once: (how far ahead, how high), the way in shares of the
# beast's step. The other pair is three frames later in the walk; in the run the hind ones push as the fore ones reach.
WALK = [(1, 0), (0, 0), (-1, 0), (-1, 1), (0, 2), (1, 1)]
RUN_FORE = [(1.8, 0), (0.8, 0), (-0.6, 0), (-1.8, 0), (-1.2, 2), (0.6, 2)]
RUN_HIND = [(-1.8, 0), (-1.2, 2), (0.4, 2), (1.8, 0), (0.8, 0), (-0.6, 0)]
# How high a paw is lifted in the walk seen from the front or the back, and how the body bobs with it.
STEP_HIGH = [0, 0, 0, 1, 2, 1]
BOB = [0, -1, 0, 0, -1, 0]

FRAMES = {}


def all_moved(parts, dx=0, dy=0):
    return [moved(p, dx, dy) for p in parts]


def bottom(parts):
    return max(p[1] + len(p[2]) for p in parts)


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


def four_legged(name, step, graze, sinks, attack=None, grazing_head=None, falls=3):
    """The movements of a beast on four legs. step: how far a paw reaches; graze: (columns, rows) its head is moved by to the
    ground, `grazing_head` drawn there instead where given; sinks: how many rows lower it lies; falls: how much lower than its
    body the head of a dead one is; attack: side_attack, front_attack of the beast."""
    FRAMES[name] = [
        four_legged_side(name, step, graze, sinks, attack, grazing_head, falls),
        four_legged_facing(name, FRONT, graze, sinks, attack),
        four_legged_facing(name, BACK, graze, sinks, attack),
    ]


def four_legged_side(name, step, graze, sinks, attack, grazing_head, falls):
    back, body, near, head = PARTS[name][SIDE]
    ground = ground_of(PARTS[name][SIDE])
    far_hind, far_fore, *tail = back
    hind, fore = near
    curled = name in ("deer", "doe", "fawn")  # its long legs and its neck fold under it as it sleeps

    def pose(hinds=((0, 0), (0, 0)), fores=((0, 0), (0, 0)), body_by=(0, 0), head_by=(0, 0), tail_by=(0, 0), heads=None, kneels=False):
        """hinds, fores: (reach, lift) of the near paw and of the far one; body_by moves all but the paws."""
        bx, by = body_by

        def under(p, at):
            return leg(moved(p, bx), at[0], at[1], by, kneels)

        return on_ground(
            ground,
            [under(far_hind, hinds[1]), under(far_fore, fores[1])] + all_moved(tail, bx + tail_by[0], by + tail_by[1]),
            all_moved(body, bx, by),
            [under(hind, hinds[0]), under(fore, fores[0])],
            all_moved(heads or head, bx + head_by[0], by + head_by[1]),
        )

    def reach(way, i, more=0):
        ahead, lift = way[i % 6]
        return (ahead * step + more, lift)

    out = {"stand": [pose()]}
    out["walk"] = [
        pose(
            hinds=(reach(WALK, i + 3), reach(WALK, i)),
            fores=(reach(WALK, i), reach(WALK, i + 3)),
            body_by=(0, BOB[i]),
            head_by=(0, [0, 1, 1, 0, 1, 1][i]),
            tail_by=(0, [0, 0, 1, 1, 0, 0][i]),
        )
        for i in range(6)
    ]
    out["limp"] = [
        pose(
            hinds=(reach(WALK, i + 3), reach(WALK, i)),
            fores=((step * 0.4, 3), reach(WALK, i + 3)),
            body_by=(0, [1, 0, 0, 1, 1, 0][i]),
            head_by=(0, [2, 1, 0, 1, 2, 1][i]),
        )
        for i in range(6)
    ]
    out["run"] = [
        pose(
            hinds=(reach(RUN_HIND, i), reach(RUN_HIND, i, 1)),
            fores=(reach(RUN_FORE, i), reach(RUN_FORE, i, 1)),
            body_by=(0, [-2, -1, 0, -1, -2, -2][i]),
            head_by=(1, [1, 2, 1, 0, 0, 0][i]),
            tail_by=(-1, [-1, 0, 1, 1, 0, -1][i]),
        )
        for i in range(6)
    ]
    down = grazing_head or all_moved(head, *graze)
    out["idle"] = [
        pose(head_by=(0, 1)),
        pose(heads=down),
        pose(heads=all_moved(down, 0, -1), tail_by=(0, 1)),
        pose(heads=down),
        pose(head_by=(0, 1), tail_by=(0, 1)),
        pose(head_by=(0, -1)),
    ]
    asleep = [shut(p) for p in head]

    def paw(p, dx):
        knee, sole = p[2][-2:]
        return (p[0] + dx, bottom([hind]) - 2, [(knee + "...")[: len(sole) + 1], sole.ljust(len(sole) + 1, ".")])

    out["sleep"] = [
        on_ground(
            ground,
            [] if curled else all_moved(tail, 0, sinks - 1),
            all_moved(body, 0, sinks),
            [paw(hind, 1), paw(fore, 2)],
            all_moved(asleep, 0, sinks + (0 if curled else 2)),
        )
    ]
    out["hurt"] = [
        pose(fores=((1, 0), (1, 0)), body_by=(-1, 1), head_by=(-1, 1), heads=asleep),
        pose(fores=((3, 1), (3, 0)), body_by=(-2, 0), head_by=(-1, -1), heads=asleep),
        pose(body_by=(-1, 0)),
    ]
    floor = bottom([hind])
    low = sinks + 1
    dead = on_ground(
        ground,
        [lying(far_hind, far_hind[0] + 1, floor - 4), lying(far_fore, far_fore[0] + 1, floor - 4)] + all_moved(tail, 0, low),
        all_moved(body, 0, low),
        [lying(hind, hind[0] + 3, floor - 2), lying(fore, fore[0] + 3, floor - 2)],
        all_moved(asleep, 1, low + falls),
    )
    out["death"] = [
        pose(((1, 1), (1, 1)), ((0, 1), (0, 1)), (-1, 1), (-1, 1), heads=asleep, kneels=True),
        pose(((1, 2), (1, 2)), ((2, 2), (2, 2)), (0, 2), (0, 2), heads=asleep, kneels=True),
        on_ground(
            ground,
            all_moved(tail, 0, sinks),
            all_moved(body, 0, sinks - 1),
            [lying(hind, hind[0] + 2, floor - 3), lying(fore, fore[0] + 2, floor - 3)],
            all_moved(asleep, 1, low + falls - 2),
        ),
        dead,
        dead,
    ]
    if attack:
        out["attack"] = attack[0](pose, ground)
    return out


def four_legged_facing(name, view, graze, sinks, attack):
    """The same seen from the front or the back, `view`."""
    back, body, near, head = PARTS[name][view]
    ground = ground_of(PARTS[name][view])
    left, right = near
    front = view == FRONT
    # From the back the head is behind the body and the tail before it.
    tail = [] if front else head
    heads_up = head if front else body[:-1]
    trunk = body if front else body[-1:]
    bushy = name in ("fox", "cat")  # what is behind them is the tail, there as they fall too

    def pose(lifts=(0, 0), body_by=0, head_by=0, tail_by=0, heads=None, x=0, legs=True, kneels=False):
        shown = all_moved(heads or heads_up, x, body_by + head_by)
        paws = [leg(moved(p, x), 0, lift, body_by, kneels) for p, lift in zip((left, right), lifts)] if legs else []
        behind = all_moved(back, x, 0 if legs else body_by) if legs or bushy else []
        if front:
            return on_ground(ground, behind, all_moved(trunk, x, body_by), paws, shown)
        return on_ground(ground, behind, shown + all_moved(trunk, x, body_by), paws, all_moved(tail, x + tail_by, body_by))

    wags = [0, 1, 1, 0, -1, -1]
    out = {"stand": [pose()]}
    out["walk"] = [pose((STEP_HIGH[i], STEP_HIGH[(i + 3) % 6]), BOB[i], [0, 1, 1, 0, 1, 1][i], wags[i]) for i in range(6)]
    out["limp"] = [pose((STEP_HIGH[i], 2), [1, 0, 0, 1, 1, 0][i], [1, 1, 0, 1, 1, 1][i], wags[i]) for i in range(6)]
    out["run"] = [
        pose(
            ([0, 0, 2, 3, 3, 1][i], [1, 0, 0, 2, 3, 2][i]),
            [-1, 0, 0, -1, -2, -2][i],
            [1, 1, 1, 0, 0, 0][i],
            wags[i],
        )
        for i in range(6)
    ]
    down = graze[1] + (1 if front else 2)
    out["idle"] = [
        pose(head_by=1),
        pose(head_by=down),
        pose(head_by=down - 1, tail_by=1),
        pose(head_by=down, tail_by=-1),
        pose(head_by=1, tail_by=1),
        pose(head_by=-1),
    ]
    asleep = [shut(p) for p in heads_up]
    floor = bottom([left])
    if front:
        soles = [(p[0], floor - 1, p[2][-1:]) for p in (left, right)]
        out["sleep"] = [on_ground(ground, [], all_moved(trunk, 0, sinks), soles, all_moved(asleep, 0, sinks + 2))]
    else:
        lies = all_moved(asleep, 0, sinks + 1) + all_moved(trunk, 0, sinks)
        out["sleep"] = [on_ground(ground, [], lies, [], all_moved(tail, 0, sinks - 1))]
    out["hurt"] = [pose(body_by=1, heads=asleep), pose((1, 0), 0, -1, heads=asleep, x=1), pose()]
    low = sinks + 1
    dead = on_ground(
        ground,
        [],
        ([] if front else all_moved(asleep, 0, low + 2)) + all_moved(trunk, 0, low),
        [lying(left, left[0] - len(left[2]) + 1, floor - 2, left=True), lying(right, right[0] + 1, floor - 2)],
        all_moved(asleep, 0, low + 3) if front else all_moved(tail, 0, low - 1),
    )
    out["death"] = [
        pose(body_by=1, heads=asleep),
        pose((2, 2), 2, 1, heads=asleep, kneels=True),
        pose(body_by=sinks - 1, head_by=2, heads=asleep, legs=False),
        dead,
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
        pose(((-3, 1), (-3, 1)), ((4, 1), (5, 1)), (3, -3), (1, 0)),
        pose(fores=((3, 0), (4, 0)), body_by=(4, 0), head_by=(1, 2)),
        pose(body_by=(1, 0), head_by=(0, 1)),
    ]


def cat_facing(pose, _ground, _view):
    return [pose(body_by=1, head_by=1), pose(body_by=-3), pose(head_by=2), pose(head_by=1)]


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


def bear_side(pose, ground):
    """It gathers, rears up on its hind legs with a paw raised and comes down with a blow."""
    _back, _body, (hind, _fore), head = PARTS["bear"][SIDE]
    reared = part(3, -6, """
....ssss....
..ssllllls..
.slllmlllll.
.llllllmlmmm
sllmlllllmmm
lllllllmmmmm
llmllllmmdmd
lllllmmmmmmd
llllmlmmmmdd
llmlmmmmdmd.
lllmmmmmmdd.
mlmmmmmmmdd.
mmmmdmmmddd.
mmmmmmmmddd.
mlmmmmmmdd..
.mmmmmmmd...
.mmmmmmdd...
.mmmmmmmd...
""")
    raised = part(13, -7, "....umum\n...mmmmm\n...mmmmd\n..mmmmd.\n.mmmmd..\nmmmmd...\nmmmd....")
    strikes = part(13, -2, "mmmm......\nmmmmmmm...\n.mmmmmmmm.\n...mmmmmmu\n.....mmmmm\n......mumu")
    hangs = part(13, -1, "mmmmm.\n.mmmmm\n..mmmmu\n....umu")
    foot, far_foot = moved(hind, 2), far(moved(hind, 8), 0, -1)
    return [
        pose(body_by=(-1, 1), head_by=(0, 2)),
        on_ground(ground, [far(raised, 2, 5), far_foot], [moved(reared, 1, 2)], [foot], all_moved(head, -6, -4)),
        on_ground(ground, [far(hangs, 1, 0), far_foot], [reared], [foot, raised], all_moved(head, -9, -8)),
        on_ground(ground, [far(hangs, 1, 1), far_foot], [moved(reared, 1, 0)], [foot], all_moved(head, -7, -6) + [strikes]),
        pose(fores=((2, 0), (3, 0)), body_by=(2, 1), head_by=(1, 3)),
        pose(body_by=(1, 0), head_by=(0, 1)),
    ]


def bear_facing(pose, ground, view):
    back, body, near, head = PARTS["bear"][view]
    front = view == FRONT
    trunk, heads = body[-1], head if front else body[:-1]
    up = part(-4, -3, "umum.\nmmmm.\nmmmmm\n.mmmm\n..mmm\n...mm")
    down = part(-3, 4, "..mmm\n.mmmm\nmmmmm\nmmmm.\numum.")

    def reared(arm, other, by):
        arms = [arm, mirrored(other, 13)]
        shown = all_moved(heads, 0, by - 8)
        tall = [moved(trunk, 0, by - 8), moved(trunk, 0, by - 1)]
        if front:
            return on_ground(ground, back, tall, near + arms, shown)
        return on_ground(ground, back + arms, shown + tall, near, [])

    return [
        pose(body_by=1, head_by=1),
        reared(down, down, 3),
        reared(up, down, 0),
        reared(down, down, 1),
        pose(body_by=1, head_by=3),
        pose(head_by=1),
    ]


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

        def pose(up=0, legs=0, stretched=0, head_by=(0, 0), heads=None, paws=None):
            """legs: which of `hinds` and `fores` (of these `paws` where given); stretched: which of `tails`."""
            dx, dy = head_by[0], head_by[1] - up
            if side:
                trunk = ([tails[stretched]] if tails else []) + [body[-1]]
                ahead = fores[legs if paws is None else paws]
                behind = [far(p, 1, 0) for p in ahead]
                shown = all_moved(heads or head, dx, dy)
                return on_ground(ground, all_moved(behind, 0, -up), all_moved(trunk, 0, -up), all_moved(hinds[legs] + ahead, 0, -up), shown)
            if nape:
                trunk = all_moved(heads or body[:1], dx, dy) + all_moved(body[1:], 0, -up)
                return on_ground(ground, all_moved(back, 0, -up), trunk, all_moved(near, 0, -up), all_moved(head, 0, -up))
            shown = all_moved(heads or head, dx, dy)
            return on_ground(ground, all_moved(back, 0, -up), all_moved(body, 0, -up), all_moved(near, 0, -up), shown)

        def leap(rows):
            return [
                pose(),
                pose(head_by=(0, 1)),
                pose(round(rows * 0.5), 1, 1),
                pose(round(rows), 1, 1),
                pose(round(rows * 0.5), 2, 1),
                pose(head_by=(0, 1)),
            ]

        moves = {"stand": [pose()], "walk": leap(high), "run": leap(high * 1.6)}
        moves["limp"] = [pose(), pose(head_by=(0, 1)), pose(1), pose(1, head_by=(0, 1)), pose(head_by=(0, 1)), pose()]
        dx, dy = graze if side else (0, graze[1])
        moves["idle"] = [
            pose(head_by=(0, 1)),
            pose(head_by=(dx, dy)),
            pose(head_by=(dx, dy - 1)),
            pose(head_by=(dx, dy)),
            pose(head_by=(0, 1)),
            pose(head_by=(0, -1)),
        ]
        asleep = [shut(p) for p in (body[:1] if nape else head)]
        lower = [(x, y, rows[: len(rows) - sinks]) for x, y, rows in body]
        if side:

            def lies(stretched, paws, head_x):
                trunk = ([tails[stretched]] if tails else []) + lower[-1:]
                return on_ground(ground, [], all_moved(trunk, 0, sinks), paws, all_moved(asleep, head_x, graze[1]))

            dead = lies(1, hinds[1] + fores[1], 1)
            moves["sleep"] = [lies(0, hinds[0], 0)]
            moves["death"] = [pose(head_by=(0, 1), heads=asleep), pose(1, 1, 1, (0, 1), asleep), dead, dead, dead]
        else:
            trunk = [shut(p) for p in lower] if view == FRONT else lower
            shown = all_moved(asleep, 0, min(graze[1], 2)) if view == FRONT else all_moved(head, 0, sinks)
            asleep_there = on_ground(ground, [], all_moved(trunk, 0, sinks), near if name == "frog" else [], shown)
            moves["sleep"] = [asleep_there]
            moves["death"] = [pose(head_by=(0, 1), heads=asleep), pose(1, heads=asleep)] + [asleep_there] * 3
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

        ahead = [1, 0, -1, -1, 0, 1] if view == SIDE else [0] * 6
        moves = {"stand": [pose()]}
        moves["walk"] = [pose(ahead[i], -BOB[i], (0, -BOB[i])) for i in range(6)]
        moves["limp"] = moves["walk"]
        moves["run"] = [pose(ahead[i * 2 % 6] * 2, [0, 1, 0][i % 3]) for i in range(6)]
        moves["idle"] = [pose(), pose(head_by=(1, 1)), pose(head_by=(0, 1)), pose(head_by=(1, 1)), pose(), pose(head_by=(0, -1))]
        asleep = [shut(p) for p in head]
        rolled = on_ground(ground, [], [ball], [], [])
        moves["sleep"] = [rolled]
        moves["hurt"] = [pose(head_by=(-1, 0), heads=asleep), rolled, rolled]
        moves["death"] = [pose(heads=asleep)] + [rolled] * 4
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
four_legged("deer", 3, (0, 6), 6, attack=(deer_side, deer_facing), grazing_head=DEER_GRAZING, falls=5)
four_legged("doe", 3, (0, 6), 6, attack=(deer_side, deer_facing), grazing_head=DEER_GRAZING[1:], falls=5)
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
