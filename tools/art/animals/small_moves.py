"""The animals' movements: the parts of small_parts.py moved a pixel or two from frame to frame.

`build(name, breed)` gives the side, the front and the back, each {state: frames}; COLUMNS is the order of the states in the
sheets. Nothing of a frame goes below the ground the animal stands on.
"""

import gaits
import small_dogs
import small_donkey
import small_goats  # noqa: F401 (puts the goats among BEASTS)
import small_pigs
from small_kit import clipped, drawn_in, frame, half, moved, part, raised, recoloured, turned
from small_parts import BARE, BEASTS

# The coats of each kind in the order of `breeds` in creatures.yaml, the wild one first.
HORSES = ["wild", "bay", "chestnut", "pinto", "grey", "black"]
DONKEYS = ["wild", "brown", "dark", "white"]
CATTLE = ["wild", "pied", "red_pied", "fawn", "belted"]
SHEEP = ["wild", "white", "faced", "grey", "black"]
GOATS = ["wild", "white", "brown", "black", "pinto"]
PIGS = ["wild", "pink", "spotted", "black", "ginger", "belted"]
HENS = ["wild", "red", "white", "black", "speckled"]
BREEDS = {
    "wolf": ["grey", "black", "brown", "white"],
    "wolf_pup": ["grey", "black", "brown", "white"],
    "dog": ["grey", "black", "brown", "white"],
    "dog_pup": ["grey", "black", "brown", "white"],
    "horse": HORSES,
    "foal": HORSES,
    "donkey": DONKEYS,
    "donkey_foal": DONKEYS,
    "cow": CATTLE,
    "milked": CATTLE,
    "bull": CATTLE,
    "calf": CATTLE,
    "sheep": SHEEP,
    "ram": SHEEP,
    "lamb": SHEEP,
    "goat": GOATS,
    "buck": GOATS,
    "kid": GOATS,
    "sow": PIGS,
    "hog": PIGS,
    "pigling": PIGS,
    "hen": HENS,
    "rooster": HENS,
    "chick": HENS,
    "duckling": [""],
    "ostrich_chick": [""],
    "goose": [""],
    "crane": [""],
    "swan": [""],
}


def shifted(ps, dx=0, dy=0):
    """Parts all moved alike."""
    return [moved(p, dx, dy) for p in ps]


def kept_up(ground, ps):
    """Parts raised so far that none goes below the ground."""
    sunk = max([p[1] + len(p[2]) for p in ps] + [ground]) - ground
    return shifted(ps, 0, -sunk)


def settled(ground, back, body, near, head, bare=""):
    """The frame of the parts, none of them below the ground."""
    return frame(kept_up(ground, back), kept_up(ground, body), kept_up(ground, near), kept_up(ground, head), bare=bare)


def swung(p, dx, lift=0):
    """A leg with its foot `dx` pixels ahead, bent all the way down to it, and `lift` rows shorter."""
    x, y, r = p
    r = list(r)
    lift = min(lift, len(r) - 2)
    if lift > 0:
        del r[1 : 1 + lift]
    k = max(1, len(r) - 1)
    o = [round(dx * j / k) for j in range(len(r))]
    lo = min(o + [0])
    w = max(map(len, r)) + max(o + [0]) - lo
    return (x + lo, y, [("." * (q - lo) + t).ljust(w, ".") for q, t in zip(o, r)])


def stepped(p, dx, lift, rise, kneel=False):
    """A leg in a step, joined to a body `rise` rows lower; `kneel`: its foot stays on the ground as it folds."""
    x, y, r = swung(p, dx, lift)
    if kneel:
        y += min(lift, max(0, len(p[2]) - 2))
    if rise < 0:
        r = [r[0]] * (-rise) + list(r)
        y += rise
    return (x, y, r)


def fallen(p, x, y, flip=False, most=2):
    """A leg lying on its side at x, y, `most` rows thick."""
    r = p[2]
    t = ["".join(q[i] for q in r) for i in range(len(r[0]))]
    t = [q for q in t if set(q) != {"."}][:most]
    if flip:
        t = [q[::-1] for q in t]
    return (x, y, t)


def eyes_shut(p, fur):
    """A head with its eyes shut."""
    x, y, r = p
    g = [list(q) for q in r]
    hh = len(g)
    a, b = {"wolf": ("n", "n"), "dog": ("D", "D"), "cattle": ("C", "k"), "goat": ("C", "k"), "pig": ("C", "k"), "sheep": ("F", "k")}[fur]
    for j in range(hh):
        for i, c in enumerate(g[j]):
            if fur in ("wolf", "dog"):
                if c == "y":
                    g[j][i] = a
                continue
            if c in "Ee":
                under = j + 1 < hh and r[j + 1][i] in "Ee"
                g[j][i] = a if under else b
    return (x, y, ["".join(q) for q in g])


FURS = {
    "wolf": "wolf",
    "wolf_pup": "wolf",
    "dog": "dog",
    "dog_pup": "dog",
    "horse": "cattle",
    "foal": "cattle",
    "donkey": "cattle",
    "donkey_foal": "cattle",
    "cow": "cattle",
    "milked": "cattle",
    "bull": "cattle",
    "calf": "cattle",
    "sheep": "sheep",
    "ram": "sheep",
    "lamb": "sheep",
    "goat": "goat",
    "buck": "goat",
    "kid": "goat",
    "sow": "pig",
    "hog": "pig",
    "pigling": "pig",
}
# How many pixels a foot reaches, where the head goes to graze, how many rows the body sinks lying down.
MEASURES = {
    "wolf": (2, (1, 5), 4),
    "wolf_pup": (1.4, (1, 3), 2),
    "dog": (2, (1, 5), 3),
    "dog_pup": (1.4, (1, 3), 2),
    "horse": (3, (0, 5), 5),
    "foal": (2, (0, 4), 4),
    "donkey": (2.4, (0, 5), 4),
    "donkey_foal": (1.6, (0, 4), 3),
    "cow": (2, (1, 3), 3),
    "milked": (2, (1, 3), 3),
    "bull": (2, (1, 3), 3),
    "calf": (1.5, (1, 3), 2),
    "sheep": (1, (1, 2), 1),
    "ram": (1, (1, 2), 1),
    "lamb": (1.2, (1, 3), 2),
    "goat": (2, (1, 5), 4),
    "buck": (2, (1, 5), 4),
    "kid": (1.6, (1, 4), 2),
    "sow": (2, (1, 3), 2),
    "hog": (2.2, (1, 2), 2),
    "pigling": (1.4, (1, 2), 1),
}
# The heads drawn anew for the ground.
GRAZING = {
    "horse": [
        part(13, 8, """
tt11....
tTT111..
.tT1111.
..tTc11.
..tTTCC.
..xtCCCC
...CEeCF
...CeeCF
...cCCCp
....cpnp
....qqq.
""")
    ],
    "foal": [
        part(8, 6, """
tt1...
tT11..
.tT11.
.xtCC.
..CEeF
..CeeF
..cCpp
...qnq
""")
    ],
    "goat": [
        part(8, 6, """
aab.
aabb
.abb
"""),
        part(9, 6, """
.hhh.
h..jh
"""),
        part(11, 8, """
.xCCC..
xyEeCC.
..eeCFF
...CFFn
...Bcqq
"""),
    ],
    "buck": [
        part(8, 6, """
aabb.
aaabb
.abbc
..bc.
"""),
        part(6, 4, """
..hhhh..
.hjjjhh.
hj...jhh
h.....jh
"""),
        part(11, 8, """
.xCCC..
xyEeCC.
..eeCFF
..BCFFn
..BBcqq
"""),
    ],
    "kid": [
        part(6, 5, """
aab
.ab
"""),
        part(7, 5, "h"),
        part(6, 6, """
.CCC.
xEeCC
yeeCF
..CFn
...qq
"""),
    ],
}


GRAZING.update(small_donkey.GRAZING)


def swollen(ps):
    """Parts with the largest a row higher, its middle row twice, as one breathes in."""
    i = body_among(ps)
    x, y, r = ps[i]
    k = len(r) // 2
    return ps[:i] + [(x, y - 1, list(r[:k]) + [r[k - 1]] + list(r[k:]))] + ps[i + 1 :]


def body_among(parts):
    """Where in `parts` the body is, the largest of them: from behind the head's come before it."""
    return max(range(len(parts)), key=lambda i: sum(len(r) - r.count(".") for r in parts[i][2]))


def folded(parts):
    """The body of one that lies: its long hair, down to the ground as it stands, is spread out there."""
    return [(x, y, r[:4] + r[-2:]) if len(r) > 6 else (x, y, r) for x, y, r in parts]


def quadruped_side(kind, view, gear=(), bridle=((), ())):
    """The states of a beast on four legs from its side, and what draws its steps: `posed` says how far each
    foot is (ahead, up), the body (`by`), the head (`nod`) and the tail (`swing`) are moved, and gives it other heads. `gear`: parts
    laid over the body, `bridle`: over the head as it stands and at the ground."""
    reach, graze, sink = MEASURES[kind]
    fur = FURS[kind]
    short = fur == "sheep"
    ground = max(y for _, y in frame(*view))
    laid = lambda *p: settled(ground, *p)
    back, body, near, head = view
    far_hind, far_fore = back[:2]
    tail = list(back[2:])
    hind, fore = near
    body, head = list(body) + list(gear), list(head) + list(bridle[0])

    def posed(
        hind_step=(0, 0),
        fore_step=(0, 0),
        far_hind_step=(0, 0),
        far_fore_step=(0, 0),
        by=(0, 0),
        nod=(0, 0),
        swing=(0, 0),
        heads=None,
        kneel=False,
    ):
        step = small_pigs.bent if fur == "pig" else stepped
        lifted = lambda p, q: step(moved(p, by[0], 0), q[0], q[1], by[1], kneel)
        return laid(
            [lifted(far_hind, far_hind_step), lifted(far_fore, far_fore_step)]
            + shifted(tail, by[0] + swing[0], by[1] + swing[1]),
            shifted(body, *by),
            [lifted(hind, hind_step), lifted(fore, fore_step)],
            shifted(heads if heads is not None else head, by[0] + nod[0], by[1] + nod[1]),
        )

    scaled = lambda q, more=0: (q[0] * reach + more, min(q[1], 1) if short else q[1])
    walk_frames, run_frames = (gaits.SHORT, gaits.SHORT) if short else (gaits.WALK, gaits.RUN)
    # Heavy cattle do not reach so far under themselves in a gallop.
    calmer = 0.7 if kind in ("cow", "milked", "bull", "calf") else 1
    states = {"stand": [posed()]}

    def walking(i, heads=None):
        t = i / walk_frames
        hind_at, fore_at, far_hind_at, far_fore_at = map(scaled, gaits.feet(t))
        return posed(
            hind_step=hind_at,
            fore_step=fore_at,
            far_hind_step=far_hind_at,
            far_fore_step=far_fore_at,
            by=(0, gaits.bob(t)),
            nod=(0, gaits.nod(t)),
            swing=(0, gaits.sway(t)),
            heads=heads,
        )

    def running(i):
        t = i / run_frames
        hind_at, fore_at, far_hind_at, far_fore_at = [(q[0] * (calmer if q[1] == 0 else 1), q[1]) for q in gaits.gallop(t)]
        return posed(
            hind_step=scaled(hind_at),
            fore_step=scaled(fore_at),
            far_hind_step=scaled(far_hind_at, 1),
            far_fore_step=scaled(far_fore_at, 1),
            by=(0, max(-1, gaits.whole(gaits.RUN_BODY, t)) if short else gaits.whole(gaits.RUN_BODY, t)),
            nod=(1, gaits.whole(gaits.RUN_HEAD, t)),
            swing=(-1, gaits.whole(gaits.RUN_TAIL, t)),
        )

    states["walk"] = [walking(i) for i in range(walk_frames)]
    states["run"] = [running(i) for i in range(run_frames)]
    grazing = GRAZING.get(kind)
    grazing = grazing + list(bridle[1]) if grazing else shifted(head, *graze)
    down = lambda share: (round(graze[0] * share), max(1, round(graze[1] * share)))
    states["idle"] = [
        posed(nod=down(0.3)),
        posed(nod=down(0.7)),
        posed(heads=grazing),
        posed(heads=shifted(grazing, 0, -1)),
        posed(heads=grazing, swing=(0, 1)),
        posed(swing=(0, -1)),
        posed(swing=(0, 1)),
        posed(nod=(0, -1)),
    ]
    shut_heads = [eyes_shut(p, fur) for p in head]
    lying = folded(body) if kind == "buck" else body
    toe = lambda p, dx: (
        p[0] + dx,
        ground - 2,
        [(p[2][-2] + "...")[: len(p[2][-1]) + 1].replace("2", "3"), p[2][-1].ljust(len(p[2][-1]) + 1, ".")],
    )
    if short:
        toe = lambda p, dx: (p[0] + dx, ground - 1, [p[2][-1]])
    lie = lambda heads_now, dy, trunk=lying: laid(
        shifted(tail, 0, sink - 1), shifted(trunk, 0, sink), [toe(hind, 1), toe(fore, 2)], shifted(heads_now, 0, sink + dy)
    )
    bent = lambda low: posed((0, low), (0, low), (0, low), (0, low), by=(0, low), kneel=True)
    states["kneel"] = [bent(round(sink * 0.35)), bent(round(sink * 0.7))]
    rests = 1 if short or kind in ("wolf_pup", "dog_pup") else 3 if kind in ("wolf", "dog") else 2
    states["sleep"] = [lie(shut_heads, rests, swollen(lying)), lie(shut_heads, rests)]
    states["lie"] = [lie(head, 0)] + states["sleep"]
    states["hurt"] = [
        posed(by=(-1, 1), nod=(-1, 1), heads=shut_heads, fore_step=(1, 0), far_fore_step=(1, 0)),
        posed(by=(-2, 0), nod=(-1, -1), heads=shut_heads, fore_step=scaled((1, 1)) if short else (3, 1), far_fore_step=scaled((1, 0)) if short else (3, 0)),
        posed(by=(-1, 0)),
    ]
    if fur == "pig":
        # Of the legs of one that fell only the shins are seen.
        shin, wrist, far_shin, far_wrist = [(p[0] + 1, p[1], p[2][-4:]) for p in (hind, fore, far_hind, far_fore)]
    else:
        shin, wrist, far_shin, far_wrist = hind, fore, far_hind, far_fore
    flat = sink + 1
    head_down = flat + (3 if kind not in ("horse",) else 6)
    half_down = round((sink + 1.4) / 2)
    dead = laid(
        [fallen(far_shin, far_shin[0] + 1, ground - 4), fallen(far_wrist, far_wrist[0] + 1, ground - 4)] + shifted(tail, 0, flat),
        shifted(lying, 0, flat),
        [fallen(shin, shin[0] + 3, ground - 2), fallen(wrist, wrist[0] + 3, ground - 2)],
        shifted(shut_heads, 1, head_down),
    )
    # The head sinks on after the body lies.
    lies = lambda down, up, dy: laid(
        shifted(tail, 0, down),
        shifted(lying, 0, down),
        [fallen(shin, shin[0] + 2, ground - up), fallen(wrist, wrist[0] + 2, ground - up)],
        shifted(shut_heads, 1, dy),
    )
    states["death"] = [
        posed(
            by=(-1, 1),
            nod=(-1, 1),
            heads=shut_heads,
            fore_step=(0, 1),
            far_fore_step=(0, 1),
            hind_step=(1, 1),
            far_hind_step=(1, 1),
            kneel=True,
        ),
        posed(
            by=(0, 2),
            nod=(0, 2),
            heads=shut_heads,
            fore_step=(2, 2),
            far_fore_step=(2, 2),
            hind_step=(1, 2),
            far_hind_step=(1, 2),
            kneel=True,
        ),
        posed(
            by=(0, max(2, half_down)), nod=(0, 2), heads=shut_heads, fore_step=(0, half_down), far_fore_step=(0, half_down),
            hind_step=(0, half_down), far_hind_step=(0, half_down), kneel=True,
        ),
        lies(max(sink - 1, 2, half_down), 3 if sink > 3 else 2, max(half_down + 2, head_down - 3)),
        lies(flat, 2, head_down - 2),
        lies(flat, 2, head_down - 1),
        dead,
    ]
    if kind == "wolf":
        snarl = part(11, -1, """
..D..D...
.DD.DD...
.DoDdD...
Ddddddd..
ddmdynoo.
dmlwwwoon
mlwwPPt..
mllwwww..
.mlww....
""")
        biting = part(12, 0, """
.D..D....
DD.DD....
DoDddd...
ddddynoo.
ddmdddoon
dmlwt.t..
mlwPPpt..
mllwwww..
.mlw.....
""")
        states["bite"] = [
            posed(heads=[snarl], by=(0, 1), nod=(-1, 1)),
            posed(heads=[snarl], by=(-2, 1), nod=(0, 1), fore_step=(1, 0), far_fore_step=(2, 0)),
            posed(heads=[biting], by=(3, -1), fore_step=(3, 1), far_fore_step=(4, 0), hind_step=(-3, 0), far_hind_step=(-3, 0)),
            posed(
                heads=[snarl],
                by=(3, 0),
                nod=(0, 1),
                fore_step=(1, 0),
                far_fore_step=(2, 0),
                hind_step=(-2, 0),
                far_hind_step=(-1, 0),
            ),
            posed(by=(1, 0), nod=(0, 1)),
        ]
        rising = part(10, -3, """
......oon
..D.dyno.
.DDdddww.
DDoddwww.
.dddwww..
ddmwww...
mmlww....
mlww.....
.mlw.....
""")
        howling = part(10, -4, """
......nn.
......ooP
...DyndwP
.DDdddww.
DDoddww..
.dddwww..
ddmwww...
mmlww....
mlww.....
.mlw.....
""")
        howling_shut = (howling[0], howling[1], [r.replace("yn", "nn") for r in howling[2]])
        states["howl"] = [
            posed(nod=(0, -1)),
            posed(heads=[rising]),
            posed(heads=[howling_shut]),
            posed(heads=[howling_shut], nod=(0, -1)),
            posed(heads=[howling_shut]),
            posed(heads=[rising]),
        ]
    if fur == "pig":
        small_pigs.side_moves(kind, states, posed, head)
    if FURS[kind] == "dog":
        small_dogs.side_moves(kind, states, posed, frame, view, lambda i, h, prey: walking(i, [h, prey]))
    if kind in ("horse", "foal", "donkey", "donkey_foal"):

        def neigh(p, wide):
            x, y, r = p
            r = [list(q) for q in r]
            j = [i for i, q in enumerate(r) if "q" in q][0]
            i = r[j].index("q")
            for q in range(i, len(r[j])):
                if r[j][q] == "q":
                    r[j][q] = "Z"
            r = ["".join(q) for q in r]
            if wide:
                r.insert(j + 1, "." * (i) + "qq" + "." * (len(r[0]) - i - 2))
                r = (
                    r[: j + 1]
                    + ["".join(c if c != "." else (r[j + 2][t] if j + 2 < len(r) else ".") for t, c in enumerate(r[j + 1]))]
                    + r[j + 3 :]
                )
            return (x, y, r)

        states["call"] = [
            posed(heads=[neigh(head[0], False)] + head[1:], nod=(0, -1)),
            posed(heads=[neigh(head[0], True)] + head[1:], nod=(1, -2), swing=(0, -1)),
            posed(heads=[neigh(head[0], False)] + head[1:], nod=(0, -1)),
        ]
    if kind in ("cow", "milked", "bull", "calf"):

        def moo(p, w):
            x, y, r = p
            r = list(r)
            j = [i for i, q in enumerate(r) if "qq" in q][0]
            r[j] = r[j].replace("q", "Z")
            if w:
                r = r[: j + 1] + [r[j].replace("Z", "q").replace("v", ".").replace("C", "v")] + r[j + 1 :]
            return (x, y, r)

        states["call"] = [
            posed(heads=[moo(head[0], 0)], nod=(0, -1)),
            posed(heads=[moo(head[0], 1)], nod=(1, -2)),
            posed(heads=[moo(head[0], 0)], nod=(0, -1)),
        ]
    if kind in ("goat", "buck", "kid"):

        def bleat(p, wide):
            x, y, r = p
            j = [i for i, q in enumerate(r) if "q" in q]
            if not j or "n" not in "".join(r):
                return p
            opened = r[j[0]].replace("q", "Z")
            return (x, y, r[: j[0]] + [opened] + ([r[j[0]]] if wide else []) + r[j[0] + 1 :])

        states["call"] = [
            posed(heads=[bleat(p, False) for p in head], nod=(0, -1)),
            posed(heads=[bleat(p, True) for p in head], nod=(1, -1)),
            posed(heads=[bleat(p, False) for p in head], nod=(0, -1)),
        ]
    if kind in ("bull", "buck"):
        states["butt"] = [
            posed(nod=(0, 3), by=(0, 0)),
            posed(nod=(0, 3), by=(-1, 1), fore_step=(-3, 1)),
            posed(by=(3, -1), nod=(1, 4), fore_step=(4, 0), far_fore_step=(4, 0), hind_step=(-3, 0), far_hind_step=(-3, 0)),
            posed(by=(4, -1), nod=(1, -1), fore_step=(2, 0), far_fore_step=(3, 0), hind_step=(-3, 0), far_hind_step=(-2, 0)),
            posed(by=(1, 0), nod=(0, 1)),
        ]
    if short:
        bleats = [(p[0], p[1], [q.replace("gfFn", "gnFn") for q in p[2]]) for p in head]
        states["call"] = [posed(nod=(0, -1)), posed(nod=(0, -1), heads=bleats), posed(nod=(0, -1))]
    return states, {"stand": lambda i: posed(), "walk": walking, "run": running}


def quadruped_end(kind, view, v, gear=(), bridle=()):
    """The same beast from the front (`v` 1) or from behind (2): its feet lifted (`left`, `right`), its body and
    its head moved."""
    graze, sink = MEASURES[kind][1:]
    fur = FURS[kind]
    short = fur == "sheep"
    ground = max(y for _, y in frame(*view))
    laid = lambda *p: settled(ground, *p)
    states = {}
    back, body, near, head = view
    l, r = near
    if v == 1:
        own_heads = list(head)
        trunk = list(body)
        tail = []
    else:
        i = body_among(body)
        own_heads = list(body[:i])
        trunk = list(body[i:])
        tail = list(head)
    trunk += gear
    own_heads += bridle

    def posed(left=0, right=0, by=0, nod=0, swing=0, heads=None, x=0, legs=True, kneel=False):
        heads_now = shifted(heads if heads is not None else own_heads, x, by + nod)
        legs_now = [stepped(moved(l, x), 0, left, by, kneel), stepped(moved(r, x), 0, right, by, kneel)] if legs else []
        u = shifted(back, x, 0) if legs else []
        if v == 1:
            return laid(u, shifted(trunk, x, by), legs_now, heads_now)
        return laid(u, heads_now + shifted(trunk, x, by), legs_now, shifted(tail, x + swing, by))

    short_step = lambda q: min(q, 1) if short else q
    walk_frames, run_frames = (gaits.SHORT, gaits.SHORT) if short else (gaits.WALK, gaits.RUN)
    states["stand"] = [posed()]

    def walking(i, low=0, prey=None):
        """A step, the head `low` rows lower than usual, `prey` in its mouth."""
        t = i / walk_frames
        lifts = short_step(gaits.foot(t)[1]), short_step(gaits.foot(t + 0.5)[1])
        return posed(*lifts, gaits.bob(t), gaits.nod(t) + low, gaits.wag(t), own_heads + [prey] if prey else None)

    def running(i, low=0):
        t = i / run_frames
        lifts = short_step(gaits.whole(gaits.END_LEFT, t)), short_step(gaits.whole(gaits.END_RIGHT, t))
        by = gaits.whole(gaits.END_BODY, t)
        return posed(*lifts, max(-1, by) if short else by, gaits.whole(gaits.END_HEAD, t) + low, gaits.wag(t))

    states["walk"] = [walking(i) for i in range(walk_frames)]
    states["run"] = [running(i) for i in range(run_frames)]
    gy = graze[1] + (1 if v == 1 else 2)
    if kind == "horse":
        gy = 7 if v == 1 else 8
    if short:
        gy = 2
    states["idle"] = [
        posed(nod=max(1, round(gy * 0.3))),
        posed(nod=max(1, round(gy * 0.7))),
        posed(nod=gy),
        posed(nod=gy - 1),
        posed(nod=gy, swing=1),
        posed(swing=-1),
        posed(swing=1),
        posed(nod=-1),
    ]
    shut_heads = [eyes_shut(p, fur) for p in own_heads]
    lying = folded(trunk) if kind == "buck" else trunk
    paws = [(p[0], ground - 1, p[2][-1:]) for p in (l, r)]

    def lie(heads_now, dy, trunk=lying):
        return (
            laid([], shifted(trunk, 0, sink), paws, shifted(heads_now, 0, sink + dy))
            if v == 1
            else laid(
                [], shifted(heads_now, 0, sink + max(0, dy - 1)) + shifted(trunk, 0, sink), [], shifted(tail, 0, sink - 1)
            )
        )

    states["kneel"] = [posed(low, low, low, kneel=True) for low in (round(sink * 0.35), round(sink * 0.7))]
    rests = 1 if short else 2
    states["sleep"] = [lie(shut_heads, rests, swollen(lying)), lie(shut_heads, rests)]
    states["lie"] = [lie(own_heads, 0)] + states["sleep"]
    states["hurt"] = [posed(by=1, heads=shut_heads), posed(by=0, nod=-1, heads=shut_heads, left=1, x=1), posed()]
    flat, half_down = sink + 1, round((sink + 1.4) / 2)
    fall = laid(
        [],
        ([] if v == 1 else shifted(shut_heads, 0, flat + 2)) + shifted(lying, 0, flat),
        [fallen(l, l[0] - len(l[2]) + 1, ground - 2, True), fallen(r, r[0] + 1, ground - 2)],
        shifted(shut_heads, 0, flat + 3) if v == 1 else shifted(tail, 0, flat - 1),
    )
    states["death"] = [
        posed(by=1, heads=shut_heads),
        posed(by=2, left=2, right=2, nod=1, heads=shut_heads, kneel=True),
        posed(by=max(2, half_down), left=half_down, right=half_down, nod=2, heads=shut_heads, kneel=True),
        posed(by=max(sink - 1, 2, half_down), nod=2, heads=shut_heads, legs=False),
        posed(by=max(sink, 2), nod=2, heads=shut_heads, legs=False),
        posed(by=flat, nod=2, heads=shut_heads, legs=False),
        fall,
    ]
    states["bite"] = [posed(by=1, nod=1), posed(by=1, nod=2), posed(by=-1, nod=2, left=2), posed(by=0, nod=2), posed(nod=1)]
    states["butt"] = [
        posed(nod=3),
        posed(by=1, nod=2, left=2),
        posed(by=-1, nod=4, left=2),
        posed(by=-1, nod=-1, right=2),
        posed(nod=1),
    ]
    if kind == "wolf":
        if v == 1:
            howling = half(0, -2, """
...nn
..oPP
..wPP
D.dww
DDdww
.ndww
mdlww
mlwww
.lwww
.lwww
.mlww
""")
            rising = half(0, -1, """
...on
..owo
D.www
DDdww
dydww
mdlww
mlwww
.lwww
.lwww
.mlww
""")
            states["bite"][2] = posed(
                by=-1,
                nod=1,
                left=2,
                heads=[
                    half(0, 0, """
D....
DD...
DoDdd
doddD
ddmdd
dynmd
mlwoo
lwwnn
.ltPP
.mwpp
""")
                ],
            )
        else:
            howling = half(1, -2, """
..mm
.ddd
D.dd
DDdd
.DDD
.dDD
.ddD
.ddD
""")
            rising = half(1, -1, """
.dmm
.ddd
Dddd
DDDd
.DDD
.dDD
.ddD
""")
        states["howl"] = [
            posed(nod=-1),
            posed(heads=[rising]),
            posed(heads=[howling]),
            posed(heads=[howling], nod=-1),
            posed(heads=[howling]),
            posed(heads=[rising]),
        ]
    if fur == "dog":
        small_dogs.end_moves(kind, states, posed, frame, view, v, walking)
    op = lambda p: (p[0], p[1], [q.replace("q", "Z") for q in p[2]])
    cry = [op(p) for p in own_heads]
    states["call"] = [posed(nod=-1, heads=cry), posed(nod=-2, heads=cry), posed(nod=-1, heads=cry)]
    if fur == "pig":
        small_pigs.end_moves(kind, states, posed, v)
    return states, {"stand": lambda i, low=0: posed(nod=low), "walk": walking, "run": running}


def quadruped(name, breed, gear=()):
    """`gear`: things worn, each three parts, one a view."""
    kind = name.split()[0]
    views = BEASTS[name](breed)
    worn = [[thing[v] for thing in gear] for v in range(3)]
    return [quadruped_side(kind, views[0], worn[0])[0]] + [quadruped_end(kind, views[v], v, worn[v])[0] for v in (1, 2)]


COLUMNS = {
    "wolf": ["stand", "walk", "idle", "bite", "howl", "kneel", "sleep", "run", "hurt", "death"],
    "wolf_pup": ["stand", "walk", "idle", "kneel", "sleep", "run", "hurt", "death"],
    "dog": ["stand", "walk", "idle", "bite", "bark", "kneel", "sleep", "run", "hurt", "death", "sit", "carry"],
    "dog_pup": ["stand", "walk", "idle", "bark", "kneel", "sleep", "run", "hurt", "death", "sit"],
    "bull": ["stand", "walk", "idle", "butt", "call", "kneel", "lie", "run", "hurt", "death"],
}
COLUMNS["buck"] = COLUMNS["bull"]
COLUMNS["hog"] = COLUMNS["bull"] + ["root"]
COLUMNS["sow"] = COLUMNS["pigling"] = ["stand", "walk", "idle", "call", "kneel", "lie", "run", "hurt", "death", "root"]
for kind in ("horse", "foal", "donkey", "donkey_foal", "cow", "milked", "calf", "goat", "kid"):
    COLUMNS[kind] = ["stand", "walk", "idle", "call", "kneel", "lie", "run", "hurt", "death"]
for kind in ("sheep", "ram", "lamb"):
    COLUMNS[kind] = ["stand", "walk", "idle", "call", "kneel", "lie", "run", "hurt", "death"]
# The neck and the head of the birds of the flocks: reaching down, pecking, crying, tucked in asleep, fallen.
NECKS = {
    "goose": dict(
        reach=part(8, 4, """
HHh....
.HHhh..
..Hhhe.
..Hhhhoo
...hh..
"""),
        peck=part(8, 5, """
HHh...
.HHhh.
..Hhhe
..Hhhh
...hhoo
....oo
"""),
        call=part(8, -1, """
.HHh..
Hhheoo
Hhhh..
Hhhhoo
.Hhl..
.Hhl..
.Hhll.
"""),
        tuck=part(5, 3, """
.HHh.
Hhhhh
ohhhh
"""),
        lay=part(9, 8, """
HHhhkhoo
.Hhhhh..
"""),
    ),
    "crane": dict(
        reach=part(9, 7, """
mH.....
mWH....
.WWH...
..WWH..
...WHcc
...WHHyH
....HHboo
"""),
        peck=part(9, 8, """
mH....
mWH...
.WWH..
..WH..
..WWH.
...WHcc
...WHyH
....HHb
......oo
"""),
        call=part(8, -2, """
....oo
.ccyo.
WHHHoo
WHH...
.WH...
.WH...
.WH...
.WH...
.WH...
.dH...
.mH...
"""),
        tuck=part(4, 6, """
.ccH.
WHHHH
WWWWm
"""),
        lay=part(9, 15, """
dHWWWHcc.
.dWWWHHboo
"""),
    ),
    "swan": dict(
        reach=part(11, 8, """
www....
lwww...
.lwww..
..lwwww
...wweoO
...wwwoO
"""),
        peck=part(11, 9, """
www....
lwww...
.lwww..
..lwww.
..wwwww
..wwewo
...wwoO
"""),
        call=part(9, -1, """
....ww..
..wwwwoO
..wwew..
..lwwwoO
..lww...
..lww...
.lww....
.lww....
llwww...
wwwww...
"""),
        tuck=part(5, 5, """
..www.
.wwwww
lwwwww
"""),
        lay=part(12, 13, """
wwwwwwww
lwwwwkwoO
..ll.www.
"""),
    ),
}

FOWL = ("hen", "rooster", "chick", "duckling", "ostrich_chick")
# The small ones: feet in a row of dots, no waddle.
CHICKS = ("chick", "duckling", "ostrich_chick")
for kind in FOWL:
    COLUMNS[kind] = ["stand", "walk", "idle", "crow", "kneel", "sit", "run", "dead"]
for kind in NECKS:
    COLUMNS[kind] = ["stand", "idle", "walk", "call", "kneel", "sit", "dead"]


def cut(p, row):
    """A part in two at row `k`."""
    """A part in two at `row`."""
    x, y, r = p
    return (x, y, r[:row]), (x, y + row, r[row:])


def bottom(parts):
    return max(p[1] + len(p[2]) for p in parts)


def fowl_side(name, view):
    """The hen, the rooster and the chick from their side."""
    legs, body, _, head = view
    bare = BARE[name]
    ground = bottom(legs)
    chick = name in CHICKS
    leg_x, leg_y = legs[0][:2]
    if name == "duckling":
        body = [
            part(0, 2, """
...B.
BdddB
.BBBB
""")
        ]
        head = [
            part(3, 0, """
dd..
Bey.
BBYy
""")
        ]
    elif name == "ostrich_chick":
        body = [
            part(0, 4, """
..dsds.
sdssdss
dssdsss
.wsswww
""")
        ]
        head = [
            part(5, 0, """
dd..
peoo
pp..
pp..
pp..
""")
        ]
    elif chick:
        body = [
            part(0, 1, """
..B.
BBBh
.bBB
""")
        ]
        head = [
            part(2, 0, """
BB.
BeY
""")
        ]

    def feet(one, other):
        """The feet at two columns under the bird."""
        if name == "ostrich_chick":
            # Its legs swing whole, from the body down.
            return [swung(part(leg_x + i, leg_y, "q.\nq.\nqq"), at - 1) for i, at in ((2, other), (0, one))]
        dots = lambda wide, at: "".join(("o" if name == "duckling" else "y") if i in at else "." for i in range(wide))
        if chick:
            return [part(leg_x, leg_y, dots(4, (one, other)))]
        return [part(leg_x - 1, leg_y, dots(6, (one, other)) + "\n" + dots(6, (one, other, one + 1, other + 1)))]

    def posed(legs=legs, by=0, nod=(0, 0), heads=None):
        return settled(ground, legs, shifted(body, 0, by), [], shifted(heads or head, nod[0], by + nod[1]), bare)

    shut = [recoloured(p, {"e": {"hen": "b", "rooster": "o", "chick": "b", "duckling": "d", "ostrich_chick": "d"}[name]}) for p in head]
    # A foot goes back under the bird at an even pace and is quickly put ahead; the head is held where it is for a while,
    # then thrown ahead (`thrust`), as birds do.
    places = [2, 2, 1, 1, 0, 0, 0, 1] if chick else [4, 3, 3, 2, 1, 0, 1, 3]
    steps = [feet(places[i], places[(i + 4) % 8]) for i in range(8)]
    bob = [0, 0, -1, -1] * 2
    thrust = [1, 1, 0, 0] * 2
    ahead, down = {"hen": (1, 4), "rooster": (1, 5), "chick": (1, 2), "duckling": (1, 2), "ostrich_chick": (1, 5)}[name]
    sunk = ground - bottom(body)
    sitting = lambda heads, by: settled(ground, [], shifted(body, 0, sunk), [], shifted(heads, 0, sunk + by), bare)
    fallen_by = ground - bottom(head)

    def crouched(down, nod, heads=head):
        """Its body lower on legs that much shorter."""
        shins = [(x, y + down, r[: len(r) - down] if len(r) > down else r[-1:]) for x, y, r in legs]
        return settled(ground, shins, shifted(body, 0, down), [], shifted(heads, 0, down + nod), bare)

    crow = part(5, -1, """
.R.R.
RRRRY
OOeY.
OOO.Y
OwR..
oOR..
oOwR.
""")
    return {
        "stand": [posed()],
        "walk": [posed(steps[i], 0 if chick else bob[i], (thrust[i], 0)) for i in range(8)],
        "run": [posed(steps[i], bob[i], (1, thrust[i])) for i in range(8)],
        "idle": [
            posed(nod=(ahead, max(1, down // 3))),
            posed(nod=(ahead, max(1, down * 2 // 3))),
            posed(nod=(ahead, down)),
            posed(nod=(ahead, down - 1)),
            posed(nod=(-1, 0)),
            posed(nod=(0, -1)),
        ],
        "kneel": [crouched(min(i, sunk), 0) for i in (1, 2)],
        "sit": ([sitting(head, 0)] if name == "hen" else []) + [sitting(shut, 1)],
        "crow": [posed(by=-1, nod=(0, -1)), posed(nod=(0, -1), heads=[crow]), posed(nod=(0, -2), heads=[crow]), posed(nod=(0, -1), heads=[crow])]
        if name == "rooster"
        else [],
        "dead": [posed(by=-1, nod=(-1, 0), heads=shut), crouched(min(1, sunk), 1, shut)]
        + [
            settled(ground, [], shifted(body, 0, sunk), [], shifted(shut, 1 if i else 0, sunk + round((fallen_by - sunk) * i / 3)), bare)
            for i in range(4)
        ],
    }


def fowl_end(name, view, v):
    """The same birds from the front (`v` 1) or from behind (2); dead they lie on their side."""
    legs, body = view[:2]
    ground = bottom(legs)
    chick = name in CHICKS
    head, trunk = cut(body[0], {"hen": 5, "rooster": 6, "chick": 2, "duckling": 3, "ostrich_chick": 4}[name])
    x, y, shanks = legs[0]
    feet = shanks[-1]

    def posed(left=True, right=True, by=0, nod=0, aside=0, turn=0):
        stands = (feet[0] if left else ".") + feet[1:-1] + (feet[-1] if right else ".")
        parts = [moved(trunk, aside, by), moved(head, aside + turn, by + nod)]
        return settled(ground, [(x, y, [*shanks[:-1], stands])], parts if v == 1 or nod <= 0 else parts[::-1], [], [], BARE[name])

    shut = recoloured(head, {"e": {"hen": "h", "rooster": "O", "chick": "b", "duckling": "d", "ostrich_chick": "d"}[name]})
    sunk = ground - bottom([trunk])
    sitting = lambda head, by: settled(ground, [], [moved(trunk, 0, sunk), moved(head, 0, sunk + by)], [], [], BARE[name])
    waddle, bob = (0, 0) if chick else (1, -1)
    down = {"hen": 3, "rooster": 4, "chick": 1, "duckling": 1, "ostrich_chick": 3}[name]
    return {
        "stand": [posed()],
        "walk": [
            posed(by=bob),
            posed(right=False, by=bob, aside=waddle),
            posed(right=False, aside=waddle),
            posed(aside=waddle),
            posed(by=bob),
            posed(left=False, by=bob, aside=-waddle),
            posed(left=False, aside=-waddle),
            posed(aside=-waddle),
        ],
        "run": [
            shown
            for lifted in ({"right": False}, {"left": False})
            for shown in (posed(), posed(by=-1), posed(by=-1, **lifted), posed(**lifted))
        ],
        "idle": [
            posed(nod=max(1, down // 3)),
            posed(nod=max(1, down * 2 // 3)),
            posed(nod=down),
            posed(nod=max(1, down - 1)),
            posed(turn=1),
            posed(turn=-1),
        ],
        "kneel": [posed(by=min(i, sunk)) for i in (1, 2)],
        "sit": ([sitting(head, 0)] if name == "hen" else []) + [sitting(shut, 1)],
        "crow": [posed(nod=-1), posed(nod=-1), posed(nod=-2), posed(nod=-1)] if name == "rooster" else [],
    }


def flock_side(name, view):
    """The goose, the crane and the swan from their side, on the ground."""
    legs, body, _, head = view
    bare = BARE[name]
    ground = bottom(legs)
    necks = NECKS[name]
    x, y, drawn = legs[0]
    long = len(drawn) > 3

    def feet(near, far, near_up=0, far_up=0):
        """The two legs with their feet so many columns ahead and so many rows up."""
        out = []
        for letter, ahead, up in (("R", near, near_up), ("r", far, far_up)):
            leg = (letter + "." + "\n") * (len(drawn) - 1 - up) + letter * 2
            out.append(swung(part(x + drawn[0].index(letter), y, leg), ahead))
        return out

    def posed(stands=legs, by=0, ahead=0, heads=head):
        return settled(ground, stands, shifted(body, 0, by), [], shifted(heads, ahead, by), bare)

    wide = 2 if long else 1

    def walks(t):
        """A foot back under the bird at an even pace, then up and ahead; the neck held back, then thrown ahead."""
        near, far = [(round(q[0] / gaits.LONGER * wide), min(1, q[1])) for q in (gaits.foot(t), gaits.foot(t + 0.5))]
        return posed(feet(near[0], far[0], near[1], far[1]), 0, 1 if t * 2 % 1 < 0.5 else 0)

    def crouched(down, heads):
        """Its body `down` rows lower on legs that much shorter."""
        shins = [(x, y + down, r[: len(r) - down] if len(r) > down else r[-1:]) for x, y, r in legs]
        return settled(ground, shins, shifted(body, 0, down), [], heads, bare)

    walk = [walks(t) for t in gaits.rounds(gaits.SHORT)]
    sunk = ground - bottom(body)
    tall = bottom(head) - min(p[1] for p in head)
    # The neck between standing and reaching down, stretching for its cry, drawn in for its sleep.
    stoops = [posed(heads=turned(head, by)) for by in ((18, 38, 58) if long else (18, 36, 54))] + [posed(heads=raised([necks["reach"]], 24))]
    tucks = [drawn_in(head, round(tall * k), 4) for k in (0.25, 0.5)]
    stretched = [(x, y - 1, r + r[-1:]) for x, y, r in head]
    # The crane sleeps on one leg.
    asleep = posed(feet(0, 0)[:1], heads=[necks["tuck"]]) if long else None
    return {
        "stand": [posed()],
        "idle": stoops + [posed(heads=[p]) for p in (necks["reach"], necks["peck"], moved(necks["peck"], 1))],
        "walk": walk,
        "call": [posed(heads=stretched), posed(heads=[necks["call"]]), posed(heads=[necks["call"]]), posed(heads=stretched)],
        "kneel": [posed(heads=p) for p in tucks] if long else [crouched(i, shifted(p, 0, i)) for i, p in zip((min(1, sunk), sunk), tucks)],
        "sit": [asleep or settled(ground, [], shifted(body, 0, sunk), [], [moved(necks["tuck"], 0, sunk)], bare)],
        "dead": [crouched(round(sunk * k), shifted(drawn_in(head, 1, 4), 0, round(sunk * k))) for k in (0.25, 0.6)]
        + [
            settled(ground, [], shifted(body, 0, sunk), [], turned(clipped(shifted(head, 0, sunk), ground - 1), by) if by else turned([necks["lay"]], -24), bare)
            for by in (14, 40, 0)
        ]
        + [settled(ground, [], shifted(body, 0, sunk), [], [necks["lay"]], bare)],
    }


def flock_end(name, view, v):
    """The same birds from the front (`v` 1) or from behind (2); dead they lie on their side."""
    legs, body = view[:2]
    ground = bottom(legs)
    long = len(legs[0][2]) > 3
    row = {"goose": 6, "crane": 8, "swan": 6}[name]
    neck, trunk = cut(body[0], row)
    head = (neck[0], neck[1], neck[2][:4])
    x, y, feet = legs[0]

    def posed(left_up=0, right_up=0, aside=0, heads=(neck,), down=0):
        """With a foot some rows up, the body aside, other heads `down` rows lower."""
        middle = len(feet[0]) // 2
        stands = []
        for j, r in enumerate(feet):
            from_foot = len(feet) - 1 - j
            left = "." * middle if from_foot < left_up else r[:middle]
            right = "." * middle if from_foot < right_up else r[-middle:]
            stands.append(left + r[middle : len(r) - middle] + right)
        parts = [moved(trunk, aside)] + shifted(heads, aside, down)
        return settled(ground, [(x, y, stands)], parts, [], [], BARE[name])

    up = 2 if long else 1
    if v == 1:
        low = row + (3 if long else 1)
        stoops = [posed(heads=drawn_in([neck], round(row * k), 4)) for k in (0.2, 0.4, 0.6, 0.8)]
        idle = stoops + [posed(heads=[moved(head, turn)], down=down) for turn, down in ((0, row - 2), (0, low), (1, low))]
    else:
        idle = [posed(heads=drawn_in([neck], round(row * k), 1)) for k in (0.2, 0.4, 0.6, 0.8)] + [posed(heads=[])] * 3
    stretched = posed(heads=[(neck[0], neck[1] - 1, neck[2] + neck[2][-1:])])
    sunk = ground - bottom([trunk])
    shut = recoloured(
        (head[0], head[1], head[2][:3]), {"e": {"goose": "h", "swan": "w"}.get(name, "e"), "y": "H" if long else "y"}
    )
    return {
        "stand": [posed()],
        "idle": idle,
        "walk": [
            posed(aside=1), posed(1, 0, 1), posed(up, 0, 1), posed(1, 0), posed(), posed(0, 1, -1), posed(0, up, -1), posed(0, 1, -1)
        ],
        # The neck a row longer.
        "call": [posed(), stretched, stretched, posed()],
        "kneel": [posed(heads=drawn_in([neck], round(row * k), 4 if v == 1 else 1)) for k in (0.3, 0.6)],
        "sit": [
            settled(
                ground, [], [moved(trunk, 0, sunk)] + ([moved(shut, 0, sunk + row - 1)] if v == 1 else []), [], [], BARE[name]
            )
        ],
    }


def bird(name, breed, side, end):
    views = BEASTS[name](breed)
    out = [side(name, views[0]), end(name, views[1], 1), end(name, views[2], 2)]
    for view in out[1:]:
        # They sink as they face, then roll onto their side.
        view["dead"] = view["kneel"] + out[0]["dead"][2:]
    return out


def speckled(cells, name):
    """The plain feathers of a hen or a rooster in light and dark by turns."""
    plain, light, dark = ("Bb", "h", "b") if name == "hen" else ("Oo", "O", "o")
    return {(x, y): (dark if (x + y) % 2 else light) if c in plain else c for (x, y), c in cells.items()}


def build(name, breed=None, gear=()):
    """The three views of animal `name` in coat `breed` (the wild one if none is told), each {state: frames}."""
    """The three views of animal `name` in coat `breed` (the wild one if none is told), each {state: frames}."""
    kind = name.split()[0]
    breed = BREEDS[kind][0] if breed is None else breed
    if kind in FURS:
        return quadruped(name, breed, gear)
    if kind in NECKS:
        return bird(name, breed, flock_side, flock_end)
    views = bird(name, breed, fowl_side, fowl_end)
    if breed == "speckled" and kind not in CHICKS:
        views = [{state: [speckled(f, kind) for f in frames] for state, frames in view.items()} for view in views]
    return views
