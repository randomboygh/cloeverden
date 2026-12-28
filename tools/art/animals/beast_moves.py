"""The movements of the beasts of beasts.py: their parts leaned, lifted, lowered and turned from frame to frame.

FRAMES[name][view][state] is a list of frames, each {(column, row): letter} with the outline laid (beast_kit.drawn); the views
are 0 the side, 1 the front, 2 the back. The states: stand, walk, run, limp (as many frames as gaits.py says), idle (the head on
its way down in two frames, at the ground in three, then the tail one way and the other, the head up), kneel (on its way to the
ground, two frames), sleep (two: breathing out and in), attack (only the bear, the boar and the wildcat), hurt, death (the last
two frames lie still).
"""
from math import cos, pi, sin

import beast_kit
import gaits
from beast_kit import far, halved, mirrored, moved, part
from beasts import PARTS

SIDE, FRONT, BACK = 0, 1, 2
FRAMES = {}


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


def on_ground(ground, *layers, arms=()):
    """The layers laid (drawn), each lifted as one so that none of it goes under the ground; `arms` over them all."""
    lifted = []
    for parts in layers:
        under = bottom(parts) - ground if parts else 0
        lifted.append(all_moved(parts, 0, -under) if under > 0 else parts)
    return beast_kit.drawn(*lifted, arms)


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

    def reached(q, more=0):
        return (q[0] * step + more, q[1])

    def walks(t):
        hind_at, fore_at, far_hind_at, far_fore_at = map(reached, gaits.feet(t))
        return pose((hind_at, far_hind_at), (fore_at, far_fore_at), (0, gaits.bob(t)), (0, gaits.nod(t)), (0, gaits.sway(t)))

    def limps(t):
        hind_at, _, far_hind_at, far_fore_at = map(reached, gaits.feet(t))
        low = gaits.whole(gaits.LIMP_BODY, t), gaits.whole(gaits.LIMP_HEAD, t)
        return pose((hind_at, far_hind_at), ((step * 0.4, 3), far_fore_at), (0, low[0]), (0, low[1]))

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
    out["idle"] = [
        pose(head_by=(round(graze[0] * 0.3), max(1, round(graze[1] * 0.3)))),
        pose(head_by=(round(graze[0] * 0.7), max(1, round(graze[1] * 0.7)))),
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
            [paw(hind, 1), paw(fore, 2)],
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
    out["idle"] = [
        pose(head_by=max(1, round(down * 0.3))),
        pose(head_by=max(1, round(down * 0.7))),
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
    """It gathers, rises, stands on its hind legs with both paws up and draws one back; that one comes round in a wide blow, it drops
    on all fours after it and gets up."""
    _back, _body, (hind, _fore), head = PARTS["bear"][SIDE]
    rising = part(1, -3, """
..........ssss....
.......sssllllls..
.....sslllllllllm.
...sslllmllllmlllm
..slllllllllllllmm
.sllllllllmllllmmm
.lllmlllllllllmmmd
sllllllllllmlmmmmd
llllllmllllllmmmdd
lllmllllllmlmmmdd.
mlllllllmlmmmmdd..
mllllmlllmmmmdd...
mmllllllmmmmdd....
mmmmlmmmmmmdd.....
.mmmmmmmmmdd......
.mmmmmmmddd.......
""")
    reared = part(3, -8, """
.....sssll....
...ssllllll...
..slllllllll..
.sllmllllllmm.
.lllllllmlmmm.
sllllllllllmmm
lllmlllllmlmmm
lllllllllllmmd
llllmllllmmmmd
lllllllmllmmmd
llmlllllllmmmd
lllllllllmmmdd
mlllmlllmlmmdd
mllllllllmmmdd
mmlllmlmmmmmd.
mmmmlllmmmmdd.
mmlmmmmmmmddd.
.mmmmmlmmmdd..
.mmmmmmmmddd..
..mmmmmmddd...
""")
    haunch = part(3, 10, "mmlmmmm\nmmmmmmm\nmmmmmmm\nmmmlmmd\n.mmmmmd\n.mmmmd.\n.mlmmd.\n.mmmmm.\n.mmmmmm\n.umumum")
    far_foot = far(haunch, 6, -1)
    lifted = part(14, 1, "lllm......\nllmmmm....\nmmmmmmmm..\n.mmmmmmmmu\n...mmmmmmm\n.....mmmmu\n......mumd")
    up = part(13, -7, """
.........u.u.u
.........mmmmm
.........mmmmm
.........mmmmd
........mmmmd.
.......mmmmmd.
.lllmmmmmmmd..
llllmmmmmmmd..
lllmmmmmmdd...
.mmmmmddd.....
""")
    drawn_back = part(0, -13, """
.u.u.u.......
.mmmmm.......
.mmmmm.......
.mmmmmm......
..mmmmmm.....
...mmmmmm....
....mmmmmml..
.....mmmmlll.
......mmmllll
.......mmllll
........mmll.
""")
    blow = part(12, 0, """
.llll..............
llllmmmmmm.........
lllmmmmmmmmmm......
.mmmmmmmmmmmmmmmm..
...ddmmmmmmmmmmmmu.
......ddmmmmmmmmmm.
..........dmmmmmmmu
............dmmmmm.
..............umum.
""")
    return [
        pose(body_by=(-1, 1), head_by=(0, 2)),
        on_ground(ground, [far(lifted, 2, 3), far_foot], [rising], [haunch], all_moved(head, -3, -5), arms=[moved(lifted, -1, 3)]),
        on_ground(ground, [far(up, 2, 3), far_foot], [reared], [haunch], all_moved(head, -10, -12), arms=[moved(up, 0, 6)]),
        on_ground(ground, [far(up, 2, 4), far_foot], [reared], [haunch], all_moved(head, -9, -12), arms=[drawn_back]),
        on_ground(ground, [far(lifted, 0, 5), far_foot], [moved(rising, 2, -1)], [haunch], all_moved(head, -1, -7), arms=[moved(blow, 3, 4)]),
        pose(fores=((5, 0), (3, 0)), body_by=(2, 1), head_by=(1, 3)),
        pose(fores=((3, 0), (2, 0)), body_by=(1, 1), head_by=(1, 2)),
        pose(body_by=(1, 0), head_by=(0, 1)),
    ]


def bear_facing(pose, ground, view):
    back, _body, near, head = PARTS["bear"][view]
    front = view == FRONT
    trunk = halved(0, -1, """
...llll
..lllll
.llllll
.llllml
.lllmmm
.llmmmm
llllmmm
lllmmmm
llmlmmm
lllmmmm
lmllmmm
llllmmd
mlllmdd
mmllmdd
mmmmddd
""" if front else """
...ssss
..sllll
.slllll
.llmlll
.llllll
.llllml
lllllll
llmllll
lllllll
llllmll
mllllll
mmlllml
mmmllll
mmmmmmm
mmmmmdd
""")
    heads = head if front else [halved(1, -3, ".mm...\nmddmss\nmddsss\n.mslll\n.mllll\n.mllml\n.mmlll")]
    up = part(-6, -5, "u.u.u..\nmmmmm..\nmmmmm..\nmmmmm..\n.mmmmm.\n.mmmmmm\n..mmmmm\n...mmmm\n....mmm")
    high = part(-6, -9, "u.u.u..\nmmmmm..\nmmmmm..\nmmmmm..\n.mmmm..\n.mmmmm.\n.mmmmm.\n.mmmmmm\n..mmmmm\n...mmmm\n....mmm")
    down = part(-4, 1, "...mmmm\n..mmmmm\n.mmmmm.\n.mmmm..\nmmmmm..\nmmmmm..\nmumum..")
    across = part(0, 2, "mmmm.......\nmmmmmmm....\n.mmmmmmmmm.\n...mmmmmmmu\n.....mmmmmm\n......mmmmu\n.......mum.")

    def reared(arm, other, by, hits=()):
        """Risen but for `by` rows, its paws `arm` and `other`; `hits`: a paw laid over its chest."""
        arms = all_moved([p for p in (arm, mirrored(other, 13)) if p], 0, by)
        shown = all_moved(heads, 0, by - (9 if front else 5))
        if front:
            return on_ground(ground, back + arms, [moved(trunk, 0, by)], near, shown, arms=all_moved(hits, 0, by))
        return on_ground(ground, back + arms + all_moved(hits, 0, by), shown + [moved(trunk, 0, by)], near, [])

    nothing = part(6, 4, "m")
    return [
        pose(body_by=1, head_by=1),
        reared(down, down, 3),
        reared(up, up, 0),
        reared(high, up, 0),
        reared(nothing, down, 2, [across]),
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

            def lies(stretched, paws, head_x, breathes=False):
                trunk = ([tails[stretched]] if tails else []) + (swollen(lower[-1:]) if breathes else lower[-1:])
                return on_ground(ground, [], all_moved(trunk, 0, sinks), paws, all_moved(asleep, head_x, graze[1]))

            dead = lies(1, hinds[1] + fores[1], 1)
            moves["sleep"] = [lies(0, hinds[0], 0, True), lies(0, hinds[0], 0)]
            moves["death"] = [pose(head_by=(0, 1), heads=asleep), pose(1, 1, 1, (0, 1), asleep), dead, dead, dead]
        else:
            trunk = [shut(p) for p in lower] if view == FRONT else lower
            shown = all_moved(asleep, 0, min(graze[1], 2)) if view == FRONT else all_moved(head, 0, sinks)
            paws = near if name == "frog" else []
            asleep_there = on_ground(ground, [], all_moved(trunk, 0, sinks), paws, shown)
            moves["sleep"] = [on_ground(ground, [], all_moved(swollen(trunk), 0, sinks), paws, shown), asleep_there]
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
