"""The movements of the beasts of the desert and the savanna (beasts_dry.py), put into beast_moves.FRAMES: those on four legs go by
its common ones, the ostrich on its two and the scorpion by the ones here. An attack is six frames, as the bear's.
"""
from math import pi, sin

import beast_kit
import gaits
from beast_kit import bounds, clipped, far, moved, part, raised, turned
from beast_moves import BACK, DROOPS, FRAMES, LIFTED, FRONT, SIDE, all_moved, bottom, four_legged, ground_of, hung, lying, on_ground, shut, swollen
from beasts_dry import PARTS

CAMEL_GRAZING = [
    part(14, 9, """
ssl........
lssll......
llssll.....
.mllssl....
..mmllsl...
....mllsw..
.....msssl.
....msslEel
.....lleell
......llwwn
......mlwwn
.......mvv.
""")
]
GAZELLE_GRAZING = [
    part(15, 8, "hHh..\n..Hh.\n...h.\n...hh"),
    part(12, 9, """
ssl.....
lssl....
.llss...
..lls.m.
..mmssss
...lssEe
...mdlee
....ddlw
.....wwn
"""),
]
ZEBRA_GRAZING = [
    part(13, 8, """
wbbb....
bwwbb...
wbwwbb..
.wbwwb..
..wbwwww
..bwbwbw
...wbEew
...bweeb
....wbwp
....pPPn
.....pp.
""")
]


def laid_over(cells, *parts, edged=True):
    """The frame with `parts` over all of it, a dark edge round them; not `edged`: only where nothing else is."""
    out = dict(cells)
    for x, y, rows in parts:
        own = {(x + i, y + j): c for j, r in enumerate(rows) for i, c in enumerate(r) if c != "."}
        for a, b in own:
            for i, j in beast_kit.AROUND:
                if edged or (a + i, b + j) not in out:
                    out[(a + i, b + j)] = "k"
        out.update(own)
    return out


# The paw it strikes with, as long as the leg it stands on: raised, on its way, down on the prey.
RAISED = part(16, 3, "........sst\n.......llss\n......lllm.\nlll..lllm..\nlllllllm...\n.mllmm.....")
STRIKES = part(15, 5, "lll......\nllllls...\n.mlllllss\n...mlllst\n.....mmst")
PRESSES = part(15, 8, "lll....\nllll...\n.mlll..\n..mlll.\n...mlls\n....mst")


# The heads of the long-necked ones that fell, the neck along the ground.
CAMEL_DEAD = [part(14, 17, "ssl.......ww...\nlssslll..msssl..\nllssssllllsskkll\nmmllllllllllllwn\n..mmmmm...mlllvv")]
GAZELLE_DEAD = [part(12, 13, "......hHhh.\nss...h.....\nlssllm.ss..\nllssslsskk.\nmmlllllllwn\n..mmm..wwww")]
ZEBRA_DEAD = [part(13, 14, "wb..bb.bb...\nbwbbwbbwbw..\nwbwbwbwbbww.\nbwbwbwbwkkwp\nwbwbwbwbwwpn\n.vvvvv..vppp")]


def lion_side(pose, _ground):
    """It gathers itself low, springs with a paw raised, strikes with it and comes down on all four."""
    return [
        pose(body_by=(-1, 1), head_by=(0, 2)),
        pose(((2, 0), (2, 0)), ((-1, 0), (0, 0)), (-2, 2), (1, 2), (0, -1)),
        laid_over(pose(((-5, 0), (-4, 0)), ((3, 4), (4, 4)), (1, -2), (-1, -1), (0, 1)), RAISED, edged=False),
        laid_over(pose(((-5, 1), (-4, 1)), ((3, 4), (4, 3)), (4, -1), (0, 0), (0, 1)), STRIKES, edged=False),
        laid_over(pose(((-3, 0), (-2, 0)), ((3, 0), (4, 0)), (4, 1), (0, 1)), PRESSES, edged=False),
        pose(body_by=(2, 0), head_by=(0, 1)),
    ]


def lion_facing(pose, _ground, _view):
    return [pose(body_by=1, head_by=1), pose(body_by=2, head_by=1), pose((2, 3), -3, -1), pose((4, 1), -2, 1), pose(body_by=1, head_by=2), pose(head_by=1)]


HEELS = part(-5, 7, "cwbw......\nccwbbwbw..\n..vwbbwwbb\n....vwbwwb")
GATHERED = part(-2, 9, "...bbw\n..wwbb\n.bbw..\nwwv...\nccc...")


def zebra_side(pose, _ground):
    """It drops its head, throws its weight on its fore legs and kicks back with both hind ones."""
    return [
        pose(head_by=(0, 2)),
        pose(((3, 1), (3, 1)), ((1, 0), (1, 0)), (1, 1), (0, 3)),
        laid_over(pose(((0, 7), (0, 7)), ((-1, 0), (-1, 0)), (2, -1), (1, 4), (-1, -1)), GATHERED, edged=False),
        laid_over(pose(((0, 7), (0, 7)), ((-2, 0), (-2, 0)), (3, 0), (1, 4), (-1, -2)), HEELS, edged=False),
        pose(((-3, 3), (-3, 2)), ((-1, 0), (-1, 0)), (1, 0), (0, 2), (0, -1)),
        pose(head_by=(0, 1)),
    ]


def zebra_facing(pose, _ground, view):
    kicks = (4, 4) if view == BACK else (0, 0)
    return [pose(head_by=2), pose(body_by=1, head_by=2), pose(kicks, -1, 3), pose(kicks, -2, 3), pose((1, 1), 0, 2), pose(head_by=1)]


def monitor_side(pose, _ground):
    """It draws back, rises on its fore legs and snaps."""
    return [
        pose(body_by=(-1, 0), head_by=(-1, 0)),
        pose(body_by=(-2, 0), head_by=(-1, -1), tail_by=(1, 0)),
        pose(((-1, 0), (-1, 0)), ((2, 1), (2, 1)), (1, -1), (1, -1), (0, 1)),
        pose(((-2, 0), (-2, 0)), ((2, 0), (3, 0)), (3, 0), (1, 1), (0, 1)),
        pose(((-1, 0), (-1, 0)), ((1, 0), (1, 0)), (2, 0), (0, 1)),
        pose(),
    ]


def monitor_facing(pose, _ground, _view):
    return [pose(), pose(head_by=-1), pose(body_by=-1, head_by=-1), pose(head_by=2), pose(head_by=1), pose()]


def tongue(name):
    """The tongue out in the idle, first long, then short."""
    for view, dx, dy in ((SIDE, 1, 0), (FRONT, 0, 1)):
        idle = FRAMES[name][view]["idle"]
        ground = bounds(FRAMES[name][view]["stand"])[3] - 1
        for i, long in ((0, 2), (1, 3), (6, 3), (7, 2)):
            tips = [at for at, c in idle[i].items() if c in "wvE" and (view == FRONT or at[0] > 11)]
            x = max(a for a, _ in tips) + 1 if view == SIDE else 4
            y = max(b for a, b in tips if view == FRONT or a == x - 1) + (view == FRONT)
            for k in range(long):
                if y + dy * k < ground:
                    idle[i][(x + dx * k, y + dy * k)] = "r"


# The leg of the ostrich's kick: drawn up, thrown forward, coming down.
KICKS = [part(7, 13, "ll...\n.rrrr\n...rR\n..rr.\n..rrr"), part(7, 13, "ll......r\n.rrrRrrrr\n........r"), part(7, 13, "ll....\n.rr...\n..rR..\n...rr.\n....rr\n....rrr")]


def ostrich(name):
    """It strides on two legs whose ankles bend back, runs with its neck ahead and its wings off its sides, and kicks forward."""
    down = [part(10, 8, """
ppp......
.ppp.....
..ppp....
...pp....
...pP....
...pP....
....pp...
....pph..
....hpEp.
....hpep.
.....hpoo
.......oO
""")]
    along = [part(9, 18, ".........hhh..\n.ppp...hhpEpo.\nppppppppppepoo\n.....PPPP.pp..")]
    out = []
    for view in (SIDE, FRONT, BACK):
        behind, body, near, head = PARTS[name][view]
        ground = ground_of(PARTS[name][view])
        side = view == SIDE
        legs = [near[0], behind[0]] if side else near
        # From behind the neck is among the parts of the body.
        neck, trunk, over = (body[:1], body[1:], head) if view == BACK else (head, body, [])

        def pose(steps=((0, 0), (0, 0)), by=(0, 0), nod=(0, 0), heads=None, spread=0, kneels=False):
            def strides(p, at):
                reach, lift = at
                # The ankle of a bird bends back: the leg is hung with its joint behind.
                x, y, rows = hung(moved(p, by[0]), reach if side else 0, lift, by[1], True)
                if lift and side and not kneels:
                    n = len(rows)
                    back = [round(1.6 * sin(pi * j / (n - 1))) for j in range(n)]
                    most = max(back)
                    rows = [("." * (most - b) + r).ljust(len(r) + most, ".") for b, r in zip(back, rows)]
                    x -= most
                return x, y, rows

            paws = [strides(p, at) if at else (0, 0, ["."]) for p, at in zip(legs, steps)]
            shown = all_moved(heads or neck, by[0] + nod[0], by[1] + nod[1])
            wings = []
            if spread:
                wing = part(1, 10, "wwsss.\nwwslls\n.wwll.") if side else None
                wings = [moved(wing, by[0] - 1, by[1] - 1 - spread)] if side else []
            feathers = all_moved(trunk, *by) + wings
            if side:
                return on_ground(ground, paws[1:], feathers, paws[:1], shown)
            if view == BACK:
                return on_ground(ground, [], shown + feathers, paws, all_moved(over, *by))
            return on_ground(ground, [], feathers, paws, shown)

        def walks(t, low=(0, 0)):
            a, b = gaits.foot(t), gaits.foot(t + 0.5)
            return pose(((a[0] * 3, a[1] * 2), (b[0] * 3, b[1] * 2 + low[0])), (0, gaits.bob(t) + low[1]), (round(0.6 * sin(4 * pi * t)) if side else 0, 0))

        def runs(t):
            def at(s):
                s %= 1.0
                if s < 0.4:
                    return 6 - 12 * s / 0.4, 0
                air = (s - 0.4) / 0.6
                return -6 + 12 * air, round(5 * sin(pi * air))

            lean = (2, 1) if side else (0, 1)
            return pose((at(t), at(t + 0.5)), (0, -1 if sin(4 * pi * t) > 0 else 0), lean, spread=1 + (sin(2 * pi * t) > 0))

        asleep = [shut(p) for p in neck]
        dips = down if side else None
        low = lambda n: pose(nod=(0, n)) if not side else None
        moves = {"stand": [pose()]}
        moves["walk"] = [walks(t) for t in gaits.rounds(gaits.WALK)]
        moves["limp"] = [walks(t, (1, round(max(0, sin(2 * pi * t))))) for t in gaits.rounds(gaits.WALK)]
        moves["run"] = [runs(t) for t in gaits.rounds(gaits.RUN)]
        if side:
            pecks = [pose(heads=turned(neck, by)) for by in (20, 42, 66)] + [pose(heads=raised(down, 26))] + [pose(heads=down, nod=(0, -1)), pose(heads=down), pose(heads=down, nod=(0, -1)), pose(heads=down)]
        else:
            pecks = [low(2), low(4), low(6), low(8), low(9), low(10), low(9), low(10)]
        moves["idle"] = pecks + [pose(), pose(nod=(0, -1)), pose(nod=(1 if side else 0, 0))]
        moves["kneel"] = [pose(((0, 3), (0, 3)), (0, 3), kneels=True), pose(((0, 6), (0, 6)), (0, 6), kneels=True)] if side else [
            pose(by=(0, 3)), pose(by=(0, 6))]
        floor = bottom(legs[:1])
        sunk = floor - bottom(trunk)

        def sits(chest, nod=0):
            shown = all_moved(asleep, 0, sunk + nod)
            if view == BACK:
                return on_ground(ground, [], shown + all_moved(chest, 0, sunk), [], all_moved(over, 0, sunk))
            return on_ground(ground, [], all_moved(chest, 0, sunk), [], shown)

        moves["sleep"] = [sits(swollen(trunk)), sits(trunk)]
        moves["hurt"] = [
            pose(by=(-1 if side else 0, 1), nod=(-1 if side else 0, 0), heads=asleep),
            pose(((2, 2), (0, 0)), (-2 if side else 0, 0), (-1 if side else 0, -1), asleep, 1),
            pose(),
        ]
        shin = (legs[0][0], legs[0][1], legs[0][2][2:])
        if side:
            dead = on_ground(
                ground,
                [lying(far(shin), -7, floor - 5, left=True)],
                all_moved(trunk, 0, sunk),
                [lying(shin, -6, floor - 2, left=True)],
                [shut(p) for p in along],
            )
            falling = [
                on_ground(
                    ground, [lying(far(shin), -6, floor - 4, left=True)], all_moved(trunk, 0, sunk - down), [lying(shin, -5, floor - 2, left=True)],
                    turned(clipped(all_moved(asleep, 0, sunk - down), floor - 3), by) if by < DROOPS[-1] else turned([shut(p) for p in along], -LIFTED),
                )
                for down, by in zip((1, 0, 0), DROOPS)
            ]
        else:
            fallen = all_moved(asleep, 0, sunk + 5)
            if view == BACK:
                dead = on_ground(ground, [], all_moved(asleep, 0, sunk + 3) + all_moved(trunk, 0, sunk), [], all_moved(over, 0, sunk))
            else:
                dead = on_ground(ground, [], all_moved(trunk, 0, sunk), [], fallen)
            falling = [sits(trunk, nod) for nod in (0, 2, 4)]
        moves["death"] = [
            pose(((0, 2), (0, 2)), (0, 2), (0, 1), asleep, kneels=True),
            pose(((0, 4), (0, 4)), (0, 4), (0, 1), asleep, kneels=True),
            pose(((0, 6), (0, 6)), (0, 6), (0, 1), asleep, kneels=True),
            *falling,
            dead,
        ]
        if side:
            moves["attack"] = [
                pose(by=(-1, 0), nod=(-1, 0), spread=1),
                laid_over(pose((None, (0, 0)), (-1, 0), (-2, 0), spread=2), moved(KICKS[0], -1)),
                laid_over(pose((None, (-1, 0)), (0, -1), (-2, 0), spread=2), moved(KICKS[1], 0, -1)),
                laid_over(pose((None, (-2, 0)), (1, 0), (-1, 0), spread=2), moved(KICKS[2], 1)),
                pose(((4, 1), (-1, 0)), (1, 1), (0, 0), spread=1),
                pose(),
            ]
        else:
            moves["attack"] = [
                pose(nod=(0, -1)), pose(((0, 4), (0, 0)), nod=(0, -1)), pose(((0, 7), (0, 0)), (0, -1), (0, -1)),
                pose(((0, 5), (0, 0)), (0, 0)), pose(by=(0, 1)), pose(),
            ]
        out.append(moves)
    FRAMES[name] = out


def scorpion():
    """Its legs go by turns, its tail sways over its back; it strikes with the tail over its head."""
    out = []
    for view in (SIDE, FRONT, BACK):
        behind, body, near, head = PARTS["scorpion"][view]
        ground = ground_of(PARTS["scorpion"][view])
        side = view == SIDE
        sting = [head[0]] if side else head
        claws = head[1:] if side else near if view == FRONT else behind[1:]
        legs = near if side else behind[:1]

        def pose(step=0, up=0, tail=(0, 0), claw=(0, 0), by=0, whip=None):
            feet = [moved(p, step) if side else (p[0], p[1], p[2] if step == 0 else ["d" + "." * 10, "." * 10 + "d", "d" + "." * 10] if step > 0 else ["." * 10 + "d", "d" + "." * 10, "." * 10 + "d"]) for p in legs]
            tails = whip or all_moved(sting, tail[0] + by, tail[1] - up)
            hands = all_moved(claws, claw[0] + by, claw[1] - up)
            shell = all_moved(body, by, -up)
            if side:
                return on_ground(ground, [], shell, [moved(p, by) for p in feet], tails + hands)
            if view == FRONT:
                return on_ground(ground, feet, shell, hands, tails)
            return on_ground(ground, feet + hands, shell, [], tails)

        turn = lambda i, n: round(sin(2 * pi * 2 * i / n))
        moves = {"stand": [pose()]}
        moves["walk"] = [pose(turn(i, 12), 0, (0, 0), (0, turn(i + 2, 12) if side else 0)) for i in range(gaits.WALK)]
        moves["run"] = [pose(turn(i, 5), 0, (0, i % 2), (0, 0)) for i in range(gaits.RUN)]
        lifts = (0, -1)
        moves["idle"] = [pose(), pose(claw=lifts), pose(claw=lifts), pose(), pose(tail=(1 if side else 0, 0)), pose(tail=(0, 1)), pose(claw=lifts), pose()]
        moves["kneel"] = [pose(), pose(tail=(0, 1))]
        moves["sleep"] = [pose(tail=(0, 1)), pose(tail=(0, 2), claw=(0, 0))]
        moves["hurt"] = [pose(by=-1 if side else 0, tail=(0, 1)), pose(claw=lifts, tail=(0, -1)), pose()]
        if side:
            over = [part(0, 0, "....sssl...\n..sl...ll..\n.sl.....sr.\n.l.......r.\nsl.........\nl..........")]
            strikes = [part(0, 0, "...ssslsll....\n.sl......ls...\n.l........sl..\nsl..........r.\nl............r\nl.............")]
            moves["attack"] = [pose(claw=lifts), pose(tail=(-1, -1), claw=lifts, by=-1), pose(whip=over, by=1), pose(whip=strikes, by=2), pose(whip=over, by=1), pose()]
        else:
            far_out = 1 if view == FRONT else -1
            moves["attack"] = [pose(claw=lifts), pose(tail=(0, -1), claw=lifts), pose(tail=(0, far_out)), pose(tail=(0, 3 * far_out)), pose(tail=(0, far_out)), pose()]
        folded = all_moved(claws, 0, 1)
        curled = on_ground(ground, folded if view == BACK else [], all_moved(body, 0, 1), [] if view == BACK else folded, all_moved(sting, 0, 3))
        moves["death"] = [pose(tail=(0, 1), claw=lifts), pose(tail=(0, 1)), pose(tail=(0, 2)), curled]
        out.append(moves)
    FRAMES["scorpion"] = out


four_legged("fennec", 1.8, (1, 4), 3, hips=True)
four_legged("camel", 3, (0, 8), 10, grazing_head=CAMEL_GRAZING, hips=True, curled=True, dead_head=CAMEL_DEAD)
four_legged("gazelle", 3, (0, 6), 6, grazing_head=GAZELLE_GRAZING, hips=True, curled=True, dead_head=GAZELLE_DEAD)
four_legged("zebra", 3, (0, 7), 6, attack=(zebra_side, zebra_facing), grazing_head=ZEBRA_GRAZING, hips=True, dead_head=ZEBRA_DEAD)
four_legged("lioness", 2.6, (1, 5), 4, attack=(lion_side, lion_facing), hips=True)
four_legged("lion", 2.6, (1, 4), 4, attack=(lion_side, lion_facing), falls=2, hips=True)
four_legged("monitor", 1.4, (1, 1), 1, attack=(monitor_side, monitor_facing), falls=1)
tongue("monitor")
ostrich("ostrich")
ostrich("ostrich_hen")
scorpion()
