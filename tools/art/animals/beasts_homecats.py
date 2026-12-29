"""The house cat and its kitten, in six coats, and the house mouse: their parts as letters and what only they do: a cat sits
washing its paw, curls up asleep in a ring, is stroked with its back up and its eyes shut, carries a mouse, and lies in wait
for one and springs. In the letters, the views and with the movements of the other beasts (beasts.py, beast_moves.py).
"""
from beast_kit import drawn, far, halved, mirrored, moved, part
import cat_joints
from beast_moves import FRAMES, four_legged, shut
from beasts import PALETTES, PARTS

# The coats, in the order of their rows in the sheet (the `breeds` of the species). D is the stripes, w the breast and the
# paws, c the tips of the ears and of the tail; P, Q the patches of the tortoiseshell; p, q the dark face, legs and tail of the
# siamese; B, b the mouse in its mouth.
COATS = ["tabby", "ginger", "black", "white", "calico", "siamese"]
SHARED = {"k": "#1a1412", "e": "#0c0a0e", "n": "#c47a70", "o": "#d09a88", "B": "#7a5a40", "b": "#a88460", "t": "#7a5a40"}
INKS = {
    "tabby": dict(s="#a7a39b", l="#8b8780", m="#706c67", d="#54514e", D="#3f3d3d", w="#f0eade", v="#c4bdb0", c="#3f3d3d", y="#b8d04a"),
    "ginger": dict(s="#dc9a58", l="#c97b38", m="#a85f28", d="#80461e", D="#8c4a1e", w="#fbecd2", v="#d4bf9e", c="#8c4a1e", y="#d8b838"),
    "black": dict(s="#4b4953", l="#38363f", m="#2c2a32", d="#201e25", D="#33313a", w="#f0ece4", v="#bdb8b2", c="#2c2a32", y="#d8c83c", k="#121014"),
    "white": dict(s="#f2ece0", l="#e6dfd2", m="#cfc6b8", d="#aaa194", D="#dcd4c6", w="#f8f3ea", v="#cfc6b8", c="#d8b8a8", y="#5aa0c8", k="#38302c"),
    "calico": dict(s="#f2ece0", l="#e6dfd2", m="#cfc6b8", d="#aaa194", D="#e6dfd2", w="#f8f3ea", v="#cfc6b8", c="#38343a", y="#a8c04a", k="#261e1c", P="#c97b38", Q="#38343a"),
    "siamese": dict(s="#efe2c8", l="#e0cfae", m="#c4ae8c", d="#6a4e40", D="#e0cfae", w="#efe2c8", v="#a88c70", c="#3e2c28", y="#58a8dc", k="#221816", p="#5a4036", q="#3e2c28", o="#5a4036"),
}


def patched(p, at):
    """Part `p` with the letters of `at` {(column, row): letter} in place of its own fur."""
    x, y, rows = p
    rows = [list(r) for r in rows]
    for (i, j), c in at.items():
        if j < len(rows) and i < len(rows[j]) and rows[j][i] in "slmdDw":
            rows[j][i] = c
    return x, y, ["".join(r) for r in rows]


def area(letter, i, j, wide, high):
    return {(a, b): letter for a in range(i, i + wide) for b in range(j, j + high)}


def dark(p, keep="", inks="pq"):
    """Part `p` in the dark of the siamese, all but the letters `keep`."""
    return p[0], p[1], ["".join(c if c in ".yneow" + keep else inks[1] if c in "Ddc" else inks[0] for c in r) for r in p[2]]


def painted(coat, tail, bodies, legs, heads, face):
    """The parts of a cat in its `coat`: the tortoiseshell has its patches, the siamese its dark ends. `face`: the columns and the
    rows of the head the siamese's mask takes."""
    if coat == "calico":
        tail = [patched(p, area("P", 0, 0, 9, 3) | area("Q", 0, 3, 9, 9)) for p in tail]
        bodies = [patched(p, area("P", 1, 0, 3, 2) | area("Q", 4, 0, 2, 3)) for p in bodies]
        heads = [patched(p, area("Q", 0, 0, 3, 3) | area("P", len(p[2][0]) - 4, 0, 3, 3)) for p in heads]
    elif coat == "siamese":
        tail = [dark(p) for p in tail]
        legs = [p[:2] + (["".join("p" if c not in "." else c for c in r) if j else r for j, r in enumerate(p[2])],) for p in legs]
        heads = [patched(p, area("p", *face)) if face else p for p in heads]
    return tail, bodies, legs, heads


def cat(coat):
    """The three views of the cat standing, its tail up."""
    tail = [part(-2, -1, "cc.\nDl.\n.ll\n.Dm\n.ll\n..lm")]
    body = [part(0, 4, ".sDsDsll\nlDlDlDll\nlDmDmDlw\nmmmwwwww")]
    legs = [part(0, 7, "lmm\nmDm\n.mm\n.ww"), part(6, 8, "lm\nDm\nww")]
    head = [part(6, 0, "c...c..\nlo.lo..\nlDlDls.\nllllly.\nDllllwn\n.lwwww.")]
    tail, body, legs, head = painted(coat, tail, body, legs, head, (4, 3, 3, 3))
    side = ([far(moved(legs[0], 2, -1)), far(moved(legs[1], 2, -1)), *tail], body, legs, head)
    up = [part(5, 3, "...cc\n...Dl\n...ll\n..lD.\n.ll..\nll...")]
    face = [halved(0, 0, "c...\nlo..\nllDl\nlDlD\nlyll\nlllw\n.lwn\n..ww")]
    chest = [halved(1, 7, "lww\nDww\nlww")]
    paw = [part(1, 9, "m\nD\nw")]
    up, chest, paw, face = painted(coat, up, chest, paw, face, (2, 4, 3, 4))
    front = (up, chest, [paw[0], mirrored(paw[0], 7)], face)
    nape = [halved(0, 0, "c...\nll..\nlllD\nlDlD\nllDl\n.lll")]
    rump = [halved(0, 5, "..lD\n.lDl\nllDl\nlDlD\nmmmm")]
    mast = [part(3, 0, "c.\nlc\nDl\nl.\nD.\nl.\nl.")]
    mast, both, paw, _ = painted(coat, mast, rump, [part(1, 9, "m\nD\nw")], [], None)
    if coat == "calico":
        nape = [patched(nape[0], area("Q", 0, 0, 3, 4) | area("P", 5, 1, 2, 3))]
    return side, front, ([], [nape[0], both[0]], [paw[0], mirrored(paw[0], 7)], mast)


def kitten(coat):
    """The same of the kitten: a large head, short legs, a short tail like a peg."""
    tail = [part(-1, 1, "c.\nl.\nDl\n.l")]
    body = [part(0, 4, "sDsDl\nlDlDl\nmmwww")]
    legs = [part(0, 6, "mm\nmm\nww"), part(3, 7, "m.\nww")]
    head = [part(3, 0, "c..c..\nlo.lo.\nlDlDl.\nlllly.\nDlllwn\n.lwww.")]
    tail, body, legs, head = painted(coat, tail, body, legs, head, (3, 3, 3, 3))
    side = ([far(moved(legs[0], 1, -1)), far(moved(legs[1], 2, -1)), *tail], body, legs, head)
    up = [part(4, 4, "..c\n..l\n.D.\nl..")]
    face = [halved(0, 0, "c..\no..\nlDl\nlll\nyll\nlwn\n.ww")]
    chest = [halved(1, 6, "ww\nlw")]
    paw = [part(1, 8, "w")]
    up, chest, paw, face = painted(coat, up, chest, paw, face, (1, 4, 3, 3))
    front = (up, chest, [paw[0], mirrored(paw[0], 5)], face)
    nape = [halved(0, 0, "c..\nl..\nllD\nlDl\nllD\n.ll")]
    rump = [halved(0, 5, ".lD\nlDl\nmmm")]
    mast = [part(2, 2, "c\nl\nD\nl")]
    mast, both, paw, _ = painted(coat, mast, rump, paw, [], None)
    if coat == "calico":
        nape = [patched(nape[0], area("Q", 0, 0, 2, 4) | area("P", 3, 1, 2, 3))]
    return side, front, ([], [nape[0], both[0]], [paw[0], mirrored(paw[0], 5)], mast)


def lowered(parts, dx, dy):
    return [moved(p, dx, dy) for p in parts]


def on(ground, *layers):
    """The layers laid with the outline of the lowest on the row `ground`."""
    cells = drawn(*layers)
    down = ground - max(y for _, y in cells)
    return {(x, y + down): c for (x, y), c in cells.items()}


def middle(cells):
    """Twice the middle of the drawn `cells` from side to side."""
    return min(x for x, _ in cells) + max(x for x, _ in cells)


def coated(coat, p, patches, darks=None):
    """A part drawn for one pose alone in its `coat`: the patches of the tortoiseshell where `patches` says, the siamese dark in
    `darks`."""
    if coat == "calico":
        return patched(p, patches)
    if coat == "siamese" and darks:
        return patched(p, darks)
    return p


def poses(name, coat, young):
    """What only a cat does, added to the movements it shares with the others."""
    side, front, back = PARTS[name]
    moves = FRAMES[name]
    ground = [max(y for _, y in m["stand"][0]) for m in moves]
    head = side[3][0]
    blind = shut(head)
    # Asleep in a ring: its back round, its nose under its tail.
    if young:
        ring = [part(0, 0, "..sDs...\n.sDlDll.\nlDllllll\nmlmllmll\n.mmmmmm."), part(0, 0, ".sDsDs..\nlDlDlDl.\nlDllllll\nmlmllmll\n.mmmmmm.")]
        nose, wrap = part(4, 0, "c..c.\nllll.\nlkllk\n.lwnw"), part(1, 4, "lDlDc")
    else:
        ring = [part(0, 0, "...sDsDs...\n.lDlDlDlll.\nlDlDlllllll\nmDlmllmllll\nmmlmmmmmmll\n.mmmmmmmmm."), part(0, -1, "...sDsDs...\n..lDlDlDl..\n.lDlDlDlll.\nlDlDlllllll\nmDlmllmllll\nmmlmmmmmmll\n.mmmmmmmmm.")]
        nose, wrap = part(6, -1, "c...c.\nlo.lo.\nllDll.\nllllll\nlkklkk\n.lwwnw"), part(1, 5, "lDlDlcc")
    ring = [coated(coat, r, area("P", 0, 0, 4, 3) | area("Q", 4, 0, 3, 3)) for r in ring]
    nose = coated(coat, nose, area("Q", 0, 0, 2, 3) | area("P", 3, 0, 2, 3), area("p", 1, 3, 4, 2))
    wrap = dark(wrap) if coat == "siamese" else coated(coat, wrap, area("Q", 0, 0, 9, 1))
    for v in range(3):
        parts = [nose, wrap] if v < 2 else [wrap]
        curled = [on(ground[v], [r], [], parts, []) for r in (ring[1], ring[0])]
        # In the middle of its cell, as it stands: seen from before and behind it is wider asleep, and it lies in the middle of a bed.
        aside = (middle(moves[v]["stand"][0]) - middle(curled[1])) // 2 if v > 0 else 0
        moves[v]["sleep"] = [{(x + aside, y): c for (x, y), c in cells.items()} for cells in curled]
    # Sitting: upright, its tail round its paws, the tip going; then a paw to its mouth and over its ear.
    if young:
        trunk = part(1, 4, "..ll\n.sDl\nlDll\nlDlw\nmmlw\nmmww")
        curl = [part(-1, 9, "cDl"), part(-1, 8, "c..\n.Dl")]
        at, paw = (-1, 0), [part(4, 5, "..w\n.lw\nll."), part(3, 2, ".ww\n.ww\nll.")]
    else:
        trunk = part(1, 5, "...lll\n..sDll\n.sDllw\nlDlDlw\nlDlllw\nmDmmlw\nmmmmww")
        curl = [part(-2, 11, "cDll"), part(-2, 10, "c...\n.Dll")]
        at, paw = (-3, -1), [part(5, 5, "..ww\n.lw.\nll.."), part(4, 2, ".ww\n.ww\n.lw\nll.")]
    trunk = coated(coat, trunk, area("P", 0, 1, 4, 2) | area("Q", 0, 3, 3, 2), area("p", 3, len(trunk[2]) - 1, 3, 1))
    curl = [dark(c) if coat == "siamese" else coated(coat, c, area("Q", 0, 0, 5, 3)) for c in curl]
    low = moved(head, at[0], at[1])
    licks = moved(blind, at[0], at[1] + 1)
    sits = [on(ground[0], [curl[i]], [trunk], [], [low]) for i in (0, 1)]
    paws = [coated(coat, p, {}, area("p", 0, 0, 2, 1)) for p in paw]
    moves[0]["sit"] = sits + [on(ground[0], [curl[0], trunk, licks], [], [paws[0]], []), on(ground[0], [curl[0], trunk, licks], [], [paws[1]], [])]
    face, breast = front[3][0], front[1][0]
    wide = len(face[2][0])
    if young:
        seat = halved(0, 6, ".lw\nlww\nmww")
        tip = [part(0, 9, ".cDl"), part(0, 9, "cDl.")]
    else:
        seat = halved(0, 7, "..lw\n.lww\nllww\nlDww\nmmww")
        tip = [part(0, 12, "..cDl"), part(0, 12, ".cDl.")]
    seat = coated(coat, seat, area("Q", 0, 2, 2, 3) | area("P", wide - 2, 1, 2, 3), area("p", 2, len(seat[2]) - 1, 3, 1))
    tip = [dark(c) if coat == "siamese" else coated(coat, c, area("Q", 0, 0, 5, 1)) for c in tip]
    wash = [part(wide - 3, 5, ".ww\n.ww\nllw"), part(wide - 3, 2, ".ww\n.ww\n.lw\n.l.")]
    wash = [coated(coat, p, {}, area("p", 0, 0, 2, 2)) for p in wash]
    moves[1]["sit"] = [on(ground[1], [], [seat], [t], [face]) for t in tip] + [
        on(ground[1], [seat, tip[0], shut(face)], [], [p], []) for p in wash]
    nape = back[1][0]
    hind = halved(0, 5, "..lD\n.lDl\nllDl\nlDlD\nllDl\nmmmm") if not young else halved(0, 5, ".lD\nlDl\nllD\nmmm")
    hind = coated(coat, hind, area("P", 0, 1, 4, 3) | area("Q", 4, 2, 3, 3))
    end = [part(wide - 1, 9 if not young else 7, t) for t in ("l.\nDc", "lc\nD.")]
    end = [dark(c) if coat == "siamese" else coated(coat, c, area("Q", 0, 0, 5, 2)) for c in end]
    moves[2]["sit"] = [on(ground[2], [end[i]], [nape, hind], [], []) for i in (0, 1, 0, 1)]


def furs(coat):
    """How the skeleton of cat_joints.py is painted in a `coat`: the body from the side along its back and across it, from the front
    and from behind; the limbs piece by piece; the paws; the tail piece by piece."""
    striped = coat in ("tabby", "ginger")

    def fur(along, across):
        if coat == "calico":
            if across < 0.45 and 0.12 < along < 0.42:
                return "P"
            if across < 0.6 and 0.5 < along < 0.74:
                return "Q"
        if across > 0.55 and 0.2 < along < 0.95 and coat != "siamese":
            return "w"
        if striped and across < 0.05 and (along * 4.5 + 0.3) % 1 < 0.38:
            return "D"
        return "l" if across < 0.35 else "m"

    def breast(x, y):
        if abs(x) < 0.45 and coat != "siamese":
            return "w"
        if coat == "calico" and x > 0:
            return "P"
        return "D" if striped and -0.1 < y < 0.3 else "l"

    def nape(x, y):
        if coat == "calico":
            return "P" if x < 0 and y < 0.3 else "Q" if x > 0.1 and y > -0.2 else "l"
        return "D" if striped and (abs(x) < 0.2 or abs(x) > 0.45 and (y * 2.2 + 3) % 1 < 0.45) else "l"

    limb, paw, tail = ("l", "l", "l"), "w", ("l", "l", "l", "l", "l")
    if striped:
        tail = ("l", "D", "l", "D", "c")
    elif coat == "calico":
        tail = ("l", "Q", "Q", "P", "P")
    elif coat == "siamese":
        limb, paw, tail = ("l", "p", "p"), "q", ("p", "p", "p", "q", "q")
    return dict(fur=fur, breast=breast, nape=nape, hind=limb, fore=limb, tail=tail, paw=paw)


# A mouse in its mouth, over its head from the side and from the front (from the mouth on).
PREY = part(0, 0, "Bt.\nBB.\nBBb\n.b."), part(0, 0, "BB\nBb\nb.")


def jointed(name, coat, young):
    """The movements of its skeleton in the place of those the other beasts have."""
    build, fur = cat_joints.YOUNG if young else cat_joints.GROWN, furs(coat)
    head, face, nape = PARTS[name][0][3][0], PARTS[name][1][3][0], PARTS[name][2][1][0]
    beside = moved(PREY[0], head[0] + len(head[2][0]) - 3, head[1] + len(head[2]) - 1)
    before = moved(PREY[1], face[0] + len(face[2][0]) // 2 - 1, face[1] + len(face[2]) - 1)
    moves = cat_joints.movements(build)
    moves["carry"] = moves["walk"]
    for state, poses_ in moves.items():
        eyes = shut if state in cat_joints.SHUT else lambda p: p
        prey = state == "carry"
        FRAMES[name][0][state] = [cat_joints.side(build, fur, eyes(head), **q, over=[beside] if prey else ()) for q in poses_]
        FRAMES[name][1][state] = [cat_joints.facing(build, fur, eyes(face), False, **q, over=[before] if prey else ()) for q in poses_]
        FRAMES[name][2][state] = [cat_joints.facing(build, fur, nape, True, **q) for q in poses_]


for coat in COATS:
    for kind, build, young in (("house_cat", cat, False), ("kitten", kitten, True)):
        name = kind + " " + coat
        PARTS[name] = list(build(coat))
        PALETTES[name] = dict(SHARED, **INKS[coat])
        four_legged(name, 1.2 if young else 1.8, (1, 3) if young else (1, 4), 2 if young else 3, falls=2)
        jointed(name, coat, young)
        poses(name, coat, young)

# The house mouse. It is too small for joints: it trots with its paws under it, stretches at a run, and sits up to nibble.
PALETTES["mouse"] = dict(k="#1a1412", e="#0c0a0e", E="#0c0a0e", n="#c47a70", s="#9a8f84", l="#837a70", m="#6a625a", d="#4e4842", w="#c8bfb2", o="#c99a90", t="#b88a80", D="#4e4842")
body = part(0, 1, ".sl\nllm\nmmw")
head = part(3, 1, "o..\nlE.\nlln")
side = ([part(-3, 3, "t..\n.tt")], [body], [], [head])
front = ([], [halved(0, 0, "o.\nll\nEl\nwn\nww")], [], [])
back = ([], [halved(0, 0, "o.\nll\nll\nlm\nmm")], [], [part(1, 4, "t\nt")])
PARTS["mouse"] = [side, front, back]


def scurries():
    """The movements of the mouse."""
    paws = [[(1, 4), (4, 4)], [(0, 4), (5, 4)], [(1, 4), (3, 4)], [(2, 4), (4, 4)]]
    tails = ["t..\n.tt", ".t.\nt.t", "...\nttt", "t..\n.tt"]
    foot = [part(0, 0, "o")]
    side_of = {"stand": [on(4, side[0], [body, moved(foot[0], 1, 4), moved(foot[0], 4, 4)], [], [head])]}
    side_of["walk"] = [on(4, [part(-3, 3, tails[i])], [body, *[moved(foot[0], *at) for at in paws[i]]], [], [moved(head, 0, i % 2)]) for i in range(4)]
    long = part(-1, 1, ".sll.\nllllm\n.mmww")
    side_of["run"] = [on(4, [part(-5 + (i in (0, 3)), 2, "tttt")], [long if i % 2 == 0 else body, *[moved(foot[0], x, 4) for x in ((-1, 5), (1, 3), (0, 4), (2, 3))[i]]], [], [moved(head, i % 2 == 0, 0)])
                      for i in range(4)]
    upright = part(0, 0, ".ll\nllw\nllw\nlmw\nmmw")
    side_of["idle"] = [on(4, [part(-3, 3, "t..\n.tt")], [upright], [part(3, 1 + i, "o")], [moved(head, -1, -2 + i)]) for i in (0, 1)]
    side_of["hurt"] = [on(4, [part(-3, 2, "tt.\n..t")], [moved(body, 0, 0)], [], [moved(head, -1, -1)])]
    side_of["death"] = [side_of["hurt"][0], on(4, [part(-3, 4, "ttt")], [part(0, 2, ".lwl\nllwww\n.ommo")], [], [moved(head, 1, 1)])]
    out = [side_of]
    for view in (front, back):
        steps = [[part(0, 4, "o"), part(2, 4, "o")][i % 2] for i in range(4)]
        flat = {"stand": [on(4, *view)]}
        flat["walk"] = [on(4, *view[:3], [*view[3], steps[i]]) for i in range(4)]
        flat["run"] = [on(4, view[0], [moved(p, 0, -(i % 2)) for p in view[1]], view[2], [*[moved(p, 0, -(i % 2)) for p in view[3]], steps[i]]) for i in range(4)]
        flat["idle"] = [on(4, view[0], [moved(p, 0, -1 + i) for p in view[1]] + [part(-1, 3, "llwll\nmwwwm" if view is front else "lllll\nmmmmm")], [], view[3]) for i in (0, 1)]
        flat["hurt"] = [flat["run"][1]]
        flat["death"] = [flat["hurt"][0], side_of["death"][1]]
        out.append(flat)
    return out


FRAMES["mouse"] = scurries()
