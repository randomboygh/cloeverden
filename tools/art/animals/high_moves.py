"""The movements of the beasts of the mountains (beasts_high.py), put into beast_moves.FRAMES: those on four legs go by its common
ones, the two birds by the ones here. An attack is six frames.
"""
import flight_birds
import gaits
from beast_kit import bounds, drawn, far, mirrored, moved, part
from beast_moves import BACK, FRAMES, FRONT, SIDE, all_moved, bottom, deer_facing, deer_side, four_legged, ground_of, hung, lying, on_ground, shut
from beasts import PARTS
from beasts_high import HAY, MOUTHS, PACKS, SKIRT, UPRIGHT, WINGS
from dry_moves import laid_over, lion_facing

IBEX_GRAZING = part(12, 7, """
sss.......
llss......
.llsss....
..llss.mm.
...lllssmo
....slssss
.....lllEl
.....lleel
......llll
......wllw
.......wnn
""")
IBEX_ARC = part(8, 3, "...hhhhh..\n.hhHhhHhh.\nhhH....Hhh\nhH......hh\nh.......Hh\n........hh\n........hH")
IBEX_STUBS = part(17, 6, "hh..\n.hh.\n..hh")
IBEX_FALLEN = part(12, 11, "ss..mm.....\nlssslmoss..\nlllllssssl.\nmllllllkkll\n.mmmlllllwn\n....mmm.wwn")
IBEX_ARC_FALLEN = part(6, 6, "..hhhhhh..\n.hhHhhHhhh\nhhH.....hh\nhH......Hh\nh........h")
# The paw it strikes with: raised, on its way, down on the prey.
RAISED = part(16, 4, "........sst\n.......lDss\n......llDm.\nlDl..lDlm..\nlllDlllm...\n.mlDmm.....")
STRIKES = part(15, 6, "lDl......\nlllDls...\n.mlDlllss\n...mlDlst\n.....mmst")
LAID_TAIL = part(-12, 7, ".sslDsllDsll\nDDllDllDllDl\n.DDmmmmmmmmm")
PRESSES = part(15, 9, "lDl....\nllDl...\n.mllD..\n..mDll.\n...mlls\n....mst")


def leopard_side(pose, _ground):
    """It gathers itself low, its tail up, springs far with a paw raised, strikes and comes down on all four."""
    return [
        pose(body_by=(-1, 1), head_by=(0, 2)),
        pose(((2, 0), (2, 0)), ((-1, 0), (0, 0)), (-2, 2), (1, 2), (0, -1)),
        laid_over(pose(((-5, 0), (-4, 0)), ((3, 4), (4, 4)), (1, -2), (-1, -1), (0, 1)), RAISED, edged=False),
        laid_over(pose(((-5, 1), (-4, 1)), ((3, 4), (4, 3)), (4, -1), (0, 0), (0, 1)), STRIKES, edged=False),
        laid_over(pose(((-3, 0), (-2, 0)), ((3, 0), (4, 0)), (4, 1), (0, 1)), PRESSES, edged=False),
        pose(body_by=(2, 0), head_by=(0, 1)),
    ]


def tail_down():
    """Asleep and dead the leopard has its tail along the ground."""
    back, *rest = PARTS["snow_leopard"][SIDE]
    raised, moves = PARTS["snow_leopard"][SIDE], FRAMES["snow_leopard"]
    PARTS["snow_leopard"][SIDE] = (back[:2] + [LAID_TAIL], *rest)
    four_legged("snow_leopard", 2.6, (1, 5), 4, hips=True)
    moves[SIDE].update({state: FRAMES["snow_leopard"][SIDE][state] for state in ("sleep", "death")})
    PARTS["snow_leopard"][SIDE], FRAMES["snow_leopard"] = raised, moves


def yak_side(pose, _ground):
    """It lowers its horns and paws the ground, then runs them in and throws its head up."""
    return [
        pose(head_by=(0, 2)),
        pose(fores=((2, 2), (0, 0)), body_by=(-1, 0), head_by=(0, 3)),
        pose(fores=((-2, 0), (0, 0)), body_by=(-1, 0), head_by=(0, 3)),
        pose(((-3, 0), (-3, 0)), ((3, 0), (3, 0)), (3, 0), (1, 3)),
        pose(((-3, 0), (-2, 0)), ((2, 0), (3, 0)), (4, 0), (1, -1)),
        pose(body_by=(1, 0)),
    ]


def yak_facing(pose, _ground, _view):
    return [pose(head_by=2), pose((2, 0), 0, 3), pose(head_by=3), pose((1, 0), -1, 3), pose((0, 1), -1, -1), pose()]


def whistles():
    """The marmot up on its hind legs: it looks out, then whistles, its mouth open; from every side as from its own."""
    ground = ground_of(PARTS["marmot"][SIDE])
    tail = PARTS["marmot"][SIDE][0][2]
    quiet, loud = [UPRIGHT.replace("MOUTH", mouth) for mouth in MOUTHS]
    # Up, then the whistle: its mouth opens twice.
    shown = [quiet, quiet, loud, loud, quiet, loud]
    for moves in FRAMES["marmot"]:
        moves["call"] = [drawn([tail], [part(0, ground - len(part(0, 0, rows)[2]), rows)], [], []) for rows in shown]


def carries():
    """The pika with a bunch of hay in its mouth: its steps, as `carry`."""
    for view, moves in enumerate(FRAMES["pika"]):
        hay = HAY[view]
        moves["carry"] = [f if hay is None else laid_over(f, moved(hay, 0, gaits.bob(t) + gaits.nod(t))) for f, t in zip(moves["walk"], gaits.rounds(gaits.WALK))]


def laden_yak():
    """The yak under its packs, put into FRAMES; its name there."""
    name, bare = "yak_laden", PARTS["yak"]
    PARTS[name] = [(behind, body if view == SIDE else body + [PACKS[view]], near, head) for view, (behind, body, near, head) in enumerate(bare)]
    four_legged(name, 2, (1, 4), 4, attack=(yak_side, yak_facing), falls=1, hips=True, worn=[SKIRT, PACKS[SIDE]])
    return name


def bird(name, reach, pecks):
    """A bird of the heights: it steps along the ground, bends to eat, sleeps with its head drawn in. reach: how far a foot goes;
    pecks: (ahead, down) its head goes to the ground."""
    out = []
    for view in (SIDE, FRONT, BACK):
        behind, body, near, head = PARTS[name][view]
        ground = ground_of(PARTS[name][view])
        side = view == SIDE
        legs = [near[0], behind[0]] if side else near
        rest = [] if side else behind
        neck, trunk, over = (body[:1], body[1:], head) if view == BACK else (head, body, [])

        def pose(steps=((0, 0), (0, 0)), by=(0, 0), nod=(0, 0), heads=None):
            shins = [hung(moved(p, by[0]), at[0] if side else 0, at[1], by[1], True) if len(p[2]) > 3 else moved(p, round(at[0] if side else 0), -at[1]) for p, at in zip(legs, steps)]
            shown = all_moved(heads or neck, by[0] + nod[0], by[1] + nod[1])
            feathers = all_moved(trunk, *by)
            if side:
                return on_ground(ground, shins[1:], feathers, shins[:1], shown)
            if view == BACK:
                return on_ground(ground, [], shown + feathers, shins, all_moved(over, *by))
            return on_ground(ground, all_moved(rest, *by), feathers, shins, shown)

        def walks(t):
            a, b = gaits.foot(t), gaits.foot(t + 0.5)
            throws = (1 if side and t * 2 % 1 < 0.5 else 0, 0)
            return pose(((a[0] * reach, a[1]), (b[0] * reach, b[1])), (0, gaits.bob(t)), throws)

        ahead, down = pecks
        low = lambda share: (round(ahead * share) if side else 0, round((down if side else min(down, 3)) * share))
        lids = [shut(p) for p in neck]
        moves = {"stand": [pose()], "walk": [walks(t) for t in gaits.rounds(gaits.WALK)]}
        beat = flight_birds.strokes(name)[view]
        # In the air it is as low as it may be over the ground.
        under = max(0, bounds(beat)[3] - ground - 1)
        moves["fly"] = [{(x, y - under): c for (x, y), c in f.items()} for f in beat]
        moves["idle"] = [
            pose(nod=low(0.4)), pose(nod=low(0.8)), pose(nod=low(1)), pose(nod=low(0.8)), pose(nod=low(1)), pose(), pose(nod=(0, -1)), pose(nod=(0, -1)),
        ]
        sunk = ground - bottom(trunk)
        squat = min(sunk, 2)
        sits = lambda more: pose(by=(0, squat), nod=(-1 if side else 0, 1 - more), heads=lids)
        moves["sleep"] = [sits(1), sits(0)]
        moves["kneel"] = [pose(nod=(0, 1)), pose(by=(0, squat // 2), nod=(-1 if side else 0, 1), heads=lids)]
        moves["hurt"] = [pose(by=(-1 if side else 0, 1), heads=lids), pose(((1, 1), (0, 0)), (-1 if side else 0, 0), heads=lids), pose()]
        drops = ground - 1 - bottom(neck)
        dead = on_ground(
            ground, [], (all_moved(lids, 0, sunk + 1) if view == BACK else []) + all_moved(trunk, 0, sunk), [],
            all_moved(over, 0, sunk) if view == BACK else all_moved(lids, 1 if side else 0, drops),
        )
        half = pose(((0, squat), (0, squat)), (0, squat), (0, 1), heads=lids)
        sinks = on_ground(ground, all_moved(rest, 0, squat), all_moved(trunk, 0, sunk - 1), [], all_moved(lids, 0, max(1, drops - 2))) if view != BACK else on_ground(
            ground, [], all_moved(lids + trunk, 0, sunk), [], all_moved(over, 0, sunk))
        moves["death"] = [pose(((0, 1), (0, 1)), (0, 1), heads=lids), pose(((0, 1), (0, 1)), (0, 1), (0, 1), heads=lids), half, sinks, dead, dead]
        if name == "eagle":

            def spread(wings, by, claws=0):
                """It throws its body and its claws ahead, its `wings` out."""
                near_wing = moved(WINGS[wings][0 if side else 1], *by)
                other = far(near_wing, 4, -1) if side else mirrored(near_wing, 11)
                feet = [moved(p, by[0] + (round(claws * k) if side else 0), -round(claws / 2 * k)) for p, k in zip(legs, (1, 0.6))]
                bodied, shown = all_moved(trunk, *by), all_moved(neck, by[0] + (claws > 0 and side), by[1])
                if side:
                    return on_ground(ground, [other], feet[1:] + bodied, feet[:1] + [near_wing], shown)
                return on_ground(ground, [near_wing, other], (shown if view == BACK else []) + bodied, feet, shown if view == FRONT else all_moved(over, *by))

            # Up go its wings, then it throws itself on the one before it, beats them down and gathers them.
            back, ahead = (-1, 1) if side else (0, 0)
            moves["attack"] = [
                spread("half", (0, 0)), spread("up", (back, 0)), spread("up", (back, -1)), spread("up", (ahead * 2, -2), 4), spread("down", (ahead * 3, -1), 4), spread("half", (ahead, 0)),
            ]
        out.append(moves)
    FRAMES[name] = out


four_legged("snow_leopard", 2.6, (1, 5), 4, attack=(leopard_side, lion_facing), hips=True)
tail_down()
four_legged("marmot", 1.4, (1, 2), 1, falls=1, hips=True)
whistles()
four_legged("pika", 1.2, (1, 1), 1, falls=1, hips=True)
carries()
four_legged("ibex", 2.6, (0, 7), 5, attack=(deer_side, deer_facing), grazing_head=[IBEX_GRAZING, IBEX_ARC], stoop=(24, 4), hips=True, curled=True, dead_head=[IBEX_FALLEN, IBEX_ARC_FALLEN])
four_legged("ibex_nanny", 2.6, (0, 7), 5, attack=(deer_side, deer_facing), grazing_head=[IBEX_GRAZING, IBEX_STUBS], hips=True, curled=True, dead_head=[IBEX_FALLEN])
four_legged("yak", 2, (1, 4), 4, attack=(yak_side, yak_facing), falls=1, hips=True, worn=[SKIRT])
four_legged("yak_calf", 1.4, (1, 4), 5, falls=1, hips=True)
bird("eagle", 1.6, (3, 7))
for coat in ("ptarmigan", "ptarmigan_white"):
    bird(coat, 1.2, (1, 4))
