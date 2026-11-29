"""The seasons of the trees drawn in 3D (the library's planning/trees-pseudo-3d/seasons.md): what a look adds while its
leaves are going or gone, as the approved winter pictures have it (round 23 step 2 of the redraw, its PR 4), laid in the
look's true frame (export_p3d.py's: x right, y up from the ground, z toward the camera at turn 0, px):
  wood   the stretches of the trunk and the limbs the summer look leaves out (inside the crown's dark core, which goes
         with the leaves; the limbs' ends thinner than export_p3d.TUBE_MIN_R, down to TWIG_MIN_R, as twigs);
  twigs  a tree going bare: bare23.colonise in 3D, twigs grown out of the look's limbs toward where its clumps are (TWIG:
         as many points as the picture has round its modules, shared out round the clumps, inside the crown's
         spheroid), the pipe rule from the tips; a twig is a ribbon (ribbon_quads: a quad a stretch facing the camera,
         as wide as the mockup draws it), outlined thinner (TWIG_BIT), in the pictures' twig colours;
  willow as a tree going bare, its twigs grown toward its bunches, and its hanging twigs (bare23.weeping in 3D: from
         a share of the upper tips a thin twig arcs out and hangs down, nearly to the ground for the long ones);
  larch  winter23.twig2 in 3D: each frond a drooping branch from the trunk's axis to its tip, a few short twigs hanging
         off it, the inner rings' mostly left out;
  balls  the snow on a bare crown (bare23.snow_balls): on the twigs' ends and where the clumps were (3 a clump), as far
         apart as BALLS' gap in 3D, a quarter of them left out, little ones on some of the other tips; the dead tree's
         on its own forks, ends and level runs; the larch's lumps on its branches. The game draws a ball as a disc lit as
         a ball facing the camera, its soft outline round it (tree_volume.gdshader: a clump with BALL_BIT).
All of it goes into the look's `winter_*` arrays of volume.yaml (export_p3d.write); the game adds them to the trees that
go bare (and the dead ones) while their leaves are going or gone (TreeVolumes)."""
import math, random
import numpy as np

TWIG = dict(per_mod=6, mod_r=10.0, r_tip=0.75, expo=2.0, out=0.1)     # bare23.TWIG
BALLS = dict(gap=0.45, per_mod=3, every=2, size=1.4, keep=0.75, tiny=0.6)   # bare23.SNOWK (its flat and lit: the shader's)
DEAD_BALLS = dict(BALLS, per_mod=0, every=3)                           # bare23.render_dead
LARCH = dict(sag=0.2, tip_up=0.08, keep_inner=0.35, side=(1, 3), lumps=(2, 3), r_lump=(2.2, 3.6), keep=0.75)
                                        # winter23.LARCH
WEEP = dict(share=0.55, k_len=(0.45, 0.8), out=3.0, above=0.25)       # bare23.weeping
WINTER_BIT = 128                        # a tube's bit: the winter look's (drawn only while the leaves are going or gone;
                                        # 32 is a piece's wood, p3d_wood.PIECE_TUBE_BITS)
RIBBON_BIT = 64                         # a tube's bit: a twig as a ribbon (ribbon_quads)
BALL_BIT = 16                           # a clump's bit: a snow ball
TINY_R = 2.1                            # the little balls on some of the other tips (bare23.snow_balls' diamonds)
BALL_LOW = 1                            # a ball's flags (the whole part of its own random): in the crown's low quarter,
BALL_ROUND = 2                          # round (not a pad a little flatter than wide: the larch's lumps)


def _chains(N, parent, n0, r, rad):
    """bare23.colonise's chains: from a start node or a fork down through single children to a tip or a fork, each
    (points, radii) softened twice; and the nodes' children."""
    n = len(N)
    kids = [[] for _ in range(n)]
    for i in range(n0, n):
        kids[parent[i]].append(i)
    out = []
    starts = [i for i in range(n0, n) if parent[i] < n0 or len(kids[parent[i]]) >= 2]
    for i0 in starts:
        chain = [i0]
        while len(kids[chain[-1]]) == 1:
            chain.append(kids[chain[-1]][0])
        p0 = parent[i0]
        P = np.array([N[p0]] + [N[i] for i in chain])
        rs = np.array([min(r[i0] * 1.15, rad[p0] if p0 < n0 else r[p0])] + [r[i] for i in chain])
        for _ in range(2):
            if len(P) > 2:
                P[1:-1] = 0.25 * P[:-2] + 0.5 * P[1:-1] + 0.25 * P[2:]
        out.append((P, rs))
    return out, kids


def colonise(starts, rads, A, s, seed, dk=4.0, di=30.0, step=1.6, up=0.18, r_tip=0.75, expo=2.0, max_it=500):
    """bare23.colonise with the start nodes and the attraction points given (n x 3 each, the look's frame): (chains,
    info: nodes, parent, r, n0, kids)."""
    from scipy.spatial import cKDTree
    rng = np.random.default_rng(seed)
    A = np.asarray(A, float)
    N = np.asarray(starts, float)
    n0 = len(N)
    parent = [-1] * n0
    UPV = np.array([0.0, 1.0, 0.0])
    for _ in range(max_it):
        kd = cKDTree(N)
        d, j = kd.query(A, distance_upper_bound=di)
        alive = d > dk
        A, d, j = A[alive], d[alive], j[alive]
        if len(A) == 0:
            break
        ok = np.isfinite(d)
        if not ok.any():
            break
        js = j[ok]
        v = A[ok] - N[js]
        v /= np.linalg.norm(v, axis=1, keepdims=True)
        acc = np.zeros((len(N), 3))
        np.add.at(acc, js, v)
        ids = np.unique(js)
        dirs = acc[ids]
        dirs /= np.maximum(1e-9, np.linalg.norm(dirs, axis=1, keepdims=True))
        dirs = dirs + up * UPV + rng.normal(0, 0.12, dirs.shape)
        dirs /= np.maximum(1e-9, np.linalg.norm(dirs, axis=1, keepdims=True))
        new = N[ids] + step * dirs
        dd, _ = kd.query(new)
        keep = dd > step * 0.55
        if not keep.any():
            break
        N = np.vstack([N, new[keep]])
        parent += [int(i) for i in ids[keep]]
    parent = np.array(parent)
    n = len(N)
    kids = [[] for _ in range(n)]
    for i in range(n0, n):
        kids[parent[i]].append(i)
    r_max = 0.75 + 0.75 * s
    S = np.zeros(n)
    r = np.full(n, r_tip)
    for i in range(n - 1, n0 - 1, -1):
        r[i] = min(max(r_tip, S[i] ** (1 / expo)) if S[i] > 0 else r_tip, r_max)
        S[parent[i]] += r[i] ** expo
    chains, kids = _chains(N, parent, n0, r, np.asarray(rads, float))
    return chains, dict(nodes=N, parent=parent, r=r, n0=n0, kids=kids)


def spread(total, n, rng):
    """`total` shared out over n: each its whole share, the rest one more each to some of them."""
    k = np.full(n, total // max(1, n))
    if n:
        k[rng.permutation(n)[:total % n]] += 1
    return k


def picture_modules(key, s):
    """How many leaf modules the approved picture of the species' tree at size s has (winter23.build's bare tree, as
    bare23.colonise grows its twigs toward): the twigs and the balls are as many as the picture's, however many clumps
    the look has (a maple's are three times the picture's modules)."""
    import winter23 as W
    t, _ = W.build(key, s, 'bare')
    return len(t.mods)


def attraction(cards, reach, rng, total, mod_r, out):
    """bare23.attraction round the look's clumps (their middles and normals, px): `total` points shared out over them
    (spread), each in a ball round its clump (mod_r across, 0.85 of it up) pushed out along its normal; none outside
    the crown's spheroid (reach: its middle's height, half height, radius, px; 2 px inside it), so the twigs stay where
    the game's crown is."""
    my, hh, rr = reach
    pts = []
    for c, k in zip(cards, spread(total, len(cards), rng)):
        p, n = np.asarray(c[:3], float), np.asarray(c[3:6], float)
        n = n / max(1e-6, np.linalg.norm(n))
        o = p + n * mod_r * out
        got = tries = 0
        while got < k and tries < 40 * k:
            tries += 1
            q = rng.uniform(-1, 1, 3)
            if q @ q > 1:
                continue
            a = o + q * np.array([mod_r, mod_r * 0.85, mod_r])
            if (a[0] / (rr - 2)) ** 2 + ((a[1] - my) / (hh - 2)) ** 2 + (a[2] / (rr - 2)) ** 2 > 1:
                continue
            pts.append(a)
            got += 1
    return np.array(pts).reshape(-1, 3)


def start_nodes(limbs0, bx, c_lo):
    """The look's limbs as colonise's start nodes, every ~1.5 px (the trunk only from 4 px under the crown up): their
    places (the look's frame) and radii."""
    nodes, rad = [], []
    for lb in limbs0:
        n = max(2, int(lb.length() / 1.5))
        for tt in np.linspace(0, 1, n + 1):
            p = np.asarray(lb.at(tt), float) - np.array([bx, 0.0, 0.0])
            if lb.level == 0 and p[1] < c_lo - 4:
                continue
            nodes.append(p)
            rad.append(float(lb.r(tt)))
    return np.array(nodes), np.array(rad)


def twig_rings(P, rs, step=6.0, widen=0.35, bend=0.9):
    """Which points of a twig's chain become its rings: one every `step` px along it, sooner where it turns more than
    `bend` (the cosine) or its radius changes by `widen`, and its last (export_p3d.rings, looser: a twig's wiggles
    are a pixel or less)."""
    if len(P) < 3:
        return np.arange(len(P))
    T = np.gradient(P, axis=0)
    T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]
    arc = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    out = [0]
    for i in range(1, len(P) - 1):
        j = out[-1]
        if arc[i] - arc[j] >= step or abs(rs[i] - rs[j]) >= widen or float(T[i] @ T[j]) < bend:
            out.append(i)
    out.append(len(P) - 1)
    return np.array(out)


def ribbon_quads(pts, rs, along0, flag):
    """A twig's stretches as ribbons: a quad a stretch (not a tube's faces), its corners on the middle line
    (the shader lays them out across it facing the camera, as wide as the mockup draws the tube: TWIG_KEEP), each with
    the way along the line (its normal), its side (-1, 1: the bark's around) and the bark's place along, its radius,
    its bits + RIBBON_BIT. A twig is a pixel or three wide: a ribbon draws it as its faces did."""
    pts = np.asarray(pts, float)
    n = len(pts)
    if n < 2:
        return []
    T = np.gradient(pts, axis=0)
    T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]
    seg = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]) + along0
    return [[[*pts[ii], *T[ii], sd, seg[ii], rs[ii], flag + RIBBON_BIT]
             for ii, sd in ((i, -1.0), (i + 1, -1.0), (i + 1, 1.0), (i, 1.0))] for i in range(n - 1)]


def twig_quads(chains, seed, flag):
    """The chains as ribbons (ribbon_quads), each its bark from its own row of the bark map."""
    import export_p3d as E
    rng = random.Random(seed)
    out = []
    for P, rs in chains:
        idx = twig_rings(P, rs)
        if len(idx) >= 2:
            out += ribbon_quads(P[idx], rs[idx], rng.randrange(E.BARK_ROWS), flag)
    return out


def tube_part(pts, rs, sides, along0, keep, flags, wide):
    """export_p3d.tube_quads for the stretches i -> i + 1 of a tube that keep(i) says, its faces laid along the whole
    tube (so a stretch meets the summer's next to it face to face), each stretch's bits flags(i), a ring's corners as
    far out as the mockup draws it where wide(i) (export_p3d.wide_r)."""
    import export_p3d as E
    n = len(pts)
    T = np.gradient(pts, axis=0)
    T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]
    e1, e2 = E._frame(T[0])
    frames = []
    for i in range(n):
        if i:
            e1 = e1 - T[i] * float(e1 @ T[i])
            e1 /= max(1e-9, np.linalg.norm(e1))
            e2 = np.cross(T[i], e1)
        frames.append((e1.copy(), e2.copy()))
    seg = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]) + along0
    out = []
    for i in range(n - 1):
        if not keep(i):
            continue
        for j in range(sides):
            q = []
            for ii, jj in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                a = math.tau * jj / sides
                f1, f2 = frames[ii]
                nv = math.cos(a) * f1 + math.sin(a) * f2
                p = pts[ii] + (E.wide_r(rs[ii], sides) if wide(ii) else rs[ii]) * nv
                q.append([*p, *nv, jj / sides, seg[ii], rs[ii], flags(i)])
            out.append(q)
    return out


def hidden_wood(t, limbs0, hidden, flag=0):
    """The stretches of the trunk, the limbs and the roots export_p3d.wood leaves out of the summer look: inside the
    crown's dark core (`hidden`), and thinner than TUBE_MIN_R down to TWIG_MIN_R (as the dead tree's twigs: as wide as
    the mockup draws them, TWIG_BIT), each tube's faces and bark as the summer's."""
    import export_p3d as E, p3d_tubes as PT, render16 as G
    out = []
    for k, tb in enumerate(PT.build_tubes(t, limbs0, getattr(t, 'base', '122'), E.ROOTS)):
        idx = E.rings(tb.C, tb.r, *E.RING_STEP[tb.kind])
        idx = idx[tb.r[idx] >= E.TWIG_MIN_R]
        if len(idx) < 2:
            continue
        pts = tb.C[idx] - np.array([G.BX, 0.0, 0.0])
        rs = tb.r[idx]
        along0 = float(tb.v[idx[0]]) + random.Random(int(tb.seed) * 7919 + k).randrange(E.BARK_ROWS)
        thin = rs < E.TUBE_MIN_R
        hid = [hidden is not None and hidden(pts[i], rs[i]) for i in range(len(idx))]
        out += tube_part(pts, rs, E.sides_of(float(rs.max()), tb.kind), along0,
                         lambda i: not thin[i + 1] and hid[i] and hid[i + 1], lambda i: flag, lambda i: False)
        # its thin end a ribbon from the last ring the summer has
        j = int(np.argmax(thin)) if thin.any() else len(idx)
        if j < len(idx):
            j0 = max(0, j - 1)
            cum = float(np.sum(np.linalg.norm(np.diff(pts[:j0 + 1], axis=0), axis=1))) if j0 else 0.0
            out += ribbon_quads(pts[j0:], rs[j0:], along0 + cum, flag + E.TWIG_BIT)
    return out


def screen(p):
    """Where a place of the look's frame is on the approved picture (render14.proj_abs at turn 0, its depth squashed
    by ZSQ as the approved frame's): x right, y down, px."""
    import turn24 as TU
    return np.array([p[0], TU.ZSQ * p[2] - p[1]])


def _place(cands, rng, s, c_lo, c_hi, gap, size, keep, tiny, seed, r_lo=None, r_hi=None):
    """bare23.snow_balls' placing: the candidates (priority, place, kind) best first, each a ball of its own radius
    unless one placed is nearer than gap x their radii on the picture (screen: as many as the picture has, seen from
    the front; the crown is much the same from every side), its middle half its radius over its place; little ones on
    some of the tips left; a quarter of the big ones left out. Balls: (x, y, z, radius, flags, own)."""
    r_lo = (1.8 + 1.2 * s if r_lo is None else r_lo) * size
    r_hi = (2.8 + 2.6 * s if r_hi is None else r_hi) * size
    cands.sort(key=lambda c: -c[0])
    placed, tips_left = [], []
    for pr, p, kind in cands:
        rb = rng.uniform(r_lo, r_hi) * (0.8 if kind == 'tip' else 1.0)
        c = p + np.array([0.0, rb * 0.5, 0.0])
        sc = screen(c)
        if any(float(np.linalg.norm(sc - screen(q[:3]))) < gap * (rb + q[3]) for q in placed):
            if kind == 'tip':
                tips_left.append(p)
            continue
        hrel = (p[1] - c_lo) / max(1.0, c_hi - c_lo)
        placed.append(np.array([*c, rb, BALL_LOW if hrel < 0.25 else 0]))
    n_big = len(placed)
    for p in tips_left:
        if rng.random() < tiny:
            c = p + np.array([0.0, 1.0, 0.0])
            if all(float(np.linalg.norm(screen(c) - screen(q[:3]))) >= q[3] + 1.2 for q in placed):
                placed.append(np.array([*c, TINY_R, 0]))
    r2 = np.random.default_rng(seed + 101)
    placed = [b for i, b in enumerate(placed) if i >= n_big or r2.random() < keep]
    own = np.random.default_rng(seed + 202)
    return [(float(b[0]), float(b[1]), float(b[2]), float(b[3]), int(b[4]), float(own.uniform(0.0, 0.999)))
            for b in placed]


def bare_balls(info, cards, s, seed, modules, P=BALLS):
    """The snow balls of a bare crown (bare23.snow_balls with SNOWK's per_mod): the twigs' tips, and per_mod x the
    picture's modules round the clumps (spread) on the twig node nearest each."""
    from scipy.spatial import cKDTree
    rng = np.random.default_rng(seed)
    N, n0, kids = info['nodes'], info['n0'], info['kids']
    ys = np.array([c[1] for c in cards])
    c_lo, c_hi = float(ys.min()), float(ys.max())
    cands = []
    for i in range(n0, len(N)):
        if not kids[i]:
            cands.append((0.35 + 0.25 * (N[i][1] - c_lo) / max(1, c_hi - c_lo) + rng.normal(0, 0.18), N[i], 'tip'))
    if len(N) > n0:
        kd = cKDTree(N[n0:])
        for c, k in zip(cards, spread(P['per_mod'] * modules, len(cards), rng)):
            p_, n_ = np.asarray(c[:3], float), np.asarray(c[3:6], float)
            n_ = n_ / max(1e-6, np.linalg.norm(n_))
            o = p_ + n_ * 2.0
            for _ in range(k):
                q = o + rng.uniform(-1, 1, 3) * np.array([6.0, 4.0, 6.0])
                _, i_ = kd.query(q)
                pr = 2.0 + 0.4 * (q[1] - c_lo) / max(1, c_hi - c_lo) + rng.normal(0, 0.2)
                cands.append((pr, N[n0 + i_], 'mod'))
    return _place(cands, rng, s, c_lo, c_hi, P['gap'], P['size'], P['keep'], P['tiny'], seed)


def dead_balls(limbs0, bx, s, seed, P=DEAD_BALLS, step=2.0):
    """The dead tree's snow balls (bare23.render_dead: skeleton_info, snow_balls with every 3, no clumps): on its own
    limbs' forks, ends and level runs."""
    rng = np.random.default_rng(seed)
    nodes, parent = [np.zeros(3)], [-1]
    for lb in limbs0:
        if lb.level < 1:
            continue
        n = max(2, int(lb.length() / step))
        prev = None
        for tt in np.linspace(0, 1, n + 1):
            p = np.asarray(lb.at(tt), float) - np.array([bx, 0.0, 0.0])
            if prev is None:
                if len(nodes) > 1:
                    d = np.linalg.norm(np.array(nodes) - p, axis=1)
                    d[0] = 1e9
                    prev = int(d.argmin())
                else:
                    prev = 0
            nodes.append(p)
            parent.append(prev)
            prev = len(nodes) - 1
    N = np.array(nodes)
    kids = [[] for _ in range(len(N))]
    for i in range(1, len(N)):
        kids[parent[i]].append(i)
    if len(N) < 2:
        return []
    c_lo, c_hi = float(N[1:, 1].min()), float(N[1:, 1].max())
    cands = []
    for i in range(1, len(N)):
        p, q = N[i], N[parent[i]]
        d = p - q
        d = d / max(1e-6, np.linalg.norm(d))
        nk = len(kids[i])
        if nk >= 2:
            kind, pr = 'fork', 1.0
        elif nk == 0:
            kind, pr = 'tip', 0.35
        else:
            if rng.random() > 1.0 / P['every'] or d[1] > 0.8:
                continue
            kind, pr = 'on', 0.6
        cands.append((pr + 0.25 * (p[1] - c_lo) / max(1, c_hi - c_lo) + rng.normal(0, 0.18), p, kind))
    return _place(cands, rng, s, c_lo, c_hi, P['gap'], P['size'], P['keep'], P['tiny'], seed)


def bare_winter(key, t, limbs0, hidden, cards, reach, s, seed):
    """A broadleaf look's winter (the oak's, a broadleaf species' going bare): the wood the summer leaves out, the
    twigs colonised toward its clumps (cards: their middles and normals, px) as many as the picture's, the snow
    balls."""
    import export_p3d as E, render16 as G
    wood = hidden_wood(t, limbs0, hidden, WINTER_BIT)
    modules = picture_modules(key, s)
    rng = np.random.default_rng(seed)
    ys = np.array([c[1] for c in cards])
    starts, rads = start_nodes(limbs0, G.BX, float(ys.min()))
    A = attraction(cards, reach, rng, TWIG['per_mod'] * modules, TWIG['mod_r'], TWIG['out'])
    chains, info = colonise(starts, rads, A, s, seed, r_tip=TWIG['r_tip'], expo=TWIG['expo'])
    tubes = wood + twig_quads(chains, seed + 1, E.TWIG_BIT + WINTER_BIT)
    return dict(tubes=tubes, balls=bare_balls(info, cards, s, seed + 2, modules))


def weeping(info, c_lo, c_hi, rng, P=WEEP):
    """bare23.weeping in 3D: from a share of the twigs' tips over the crown's lowest quarter (c_lo..c_hi: its bunches'
    heights, px) a thin twig arcs out from the trunk's axis (P['out'] px) and hangs down, nearly to the ground for the
    long ones. Its chains (points, radii)."""
    N, n0, kids = info['nodes'], info['n0'], info['kids']
    out = []
    for i in range(n0, len(N)):
        if kids[i]:
            continue
        p = np.asarray(N[i], float)
        if (p[1] - c_lo) / max(1.0, c_hi - c_lo) < P['above'] or rng.random() > P['share']:
            continue
        o = np.array([p[0], 0.0, p[2]])
        o = o / max(1e-6, float(np.linalg.norm(o)))
        drop = (p[1] - 4.0) * rng.uniform(*P['k_len'])
        n = max(4, int(drop / 2))
        pts = [p]
        for j in range(1, n + 1):
            f = j / n
            pts.append(p + o * (P['out'] * math.sin(min(1.0, f * 3) * math.pi / 2))
                       + np.array([rng.normal(0, 0.15), -drop * f ** 1.15, rng.normal(0, 0.15)]))
        out.append((np.array(pts), np.full(len(pts), 0.5)))
    return out


def willow_winter(t, limbs0, hidden, cards, reach, s, seed):
    """The willow's winter going bare (bare23's bare willow): the wood the summer leaves out, the twigs colonised
    toward its bunches (cards: their anchors and the bell's normals there, px) as many as the picture's, its hanging
    twigs (weeping), the snow balls."""
    import export_p3d as E, p3d_willow_palms as WP
    wood = hidden_wood(t, limbs0, hidden, WINTER_BIT)
    modules = picture_modules('willow', s)
    rng = np.random.default_rng(seed)
    ys = np.array([c[1] for c in cards])
    starts, rads = start_nodes(limbs0, WP.BX, float(ys.min()))
    A = attraction(cards, reach, rng, TWIG['per_mod'] * modules, TWIG['mod_r'], TWIG['out'])
    chains, info = colonise(starts, rads, A, s, seed, r_tip=TWIG['r_tip'], expo=TWIG['expo'])
    hang = weeping(info, float(ys.min()), float(ys.max()), rng)
    tubes = wood + twig_quads(chains + hang, seed + 1, E.TWIG_BIT + WINTER_BIT)
    return dict(tubes=tubes, balls=bare_balls(info, cards, s, seed + 2, modules))


def dead_winter(limbs0, s, seed):
    """The dead tree's winter: snow balls on its own limbs (its wood is all in its summer look)."""
    import render16 as G
    return dict(tubes=[], balls=dead_balls(limbs0, G.BX, s, seed))


def _bez(a, c, b, ts):
    return ((1 - ts) ** 2)[:, None] * a + (2 * ts * (1 - ts))[:, None] * c + (ts ** 2)[:, None] * b


def larch_branch(a, b, top, s, rng, rk, P=LARCH):
    """winter23.twig2 in 3D: a frond's branch from a (the trunk's axis at its root's height; a leader's own root) to b
    (its tip), sagging and turning its tip up a little, thicker near the trunk; short twigs hanging off it; lumps of
    snow on it. (chains, balls)."""
    Ln = float(np.linalg.norm(b - a))
    if top:
        ctl, b2 = (a + b) / 2, b
    else:
        sag = P['sag'] * min(Ln, 20.0) + 0.08 * max(0.0, Ln - 20.0)
        ctl = (a + b) / 2 - np.array([0.0, sag, 0.0])
        b2 = b + np.array([0.0, P['tip_up'] * min(Ln, 24.0), 0.0])
    ts = np.linspace(0, 1, max(3, int(Ln / 2.0) + 2))
    curve = _bez(a, ctl, b2, ts)
    r0 = 0.95 if Ln > 14 and not top else 0.6
    rs = r0 + (0.5 - r0) * np.clip(ts / 0.3, 0.0, 1.0)
    chains = [(curve, rs)]
    UP = np.array([0.0, 1.0, 0.0])
    if not top and Ln > 6:
        for _ in range(rng.randint(*P['side'])):
            t0 = rng.uniform(0.3, 0.85)
            q = _bez(a, ctl, b2, np.array([t0]))[0]
            tan = _bez(a, ctl, b2, np.array([min(1.0, t0 + 0.02)]))[0] - _bez(a, ctl, b2, np.array([max(0.0, t0 - 0.02)]))[0]
            tan = tan / max(1e-6, np.linalg.norm(tan))
            h = np.array([tan[0], 0.0, tan[2]])
            h = h / max(1e-6, np.linalg.norm(h))
            ph = math.atan2(float(tan[1]), float(np.hypot(tan[0], tan[2]))) - rng.uniform(0.6, 1.0)
            d = math.cos(ph) * h + math.sin(ph) * UP
            if d[1] > 0:
                d[1] = -d[1]
            ln = rng.uniform(2, 4) * min(1.0, Ln / 14)
            chains.append((np.array([q, q + d * ln]), np.array([0.5, 0.45])))
    balls = []
    nl = rng.randint(*P['lumps']) if not top else 1
    for _ in range(nl):
        t0 = rng.uniform(0.35, 0.95) if not top else 1.0
        q = _bez(a, ctl, b2, np.array([t0]))[0]
        rb = rng.uniform(*P['r_lump']) * (0.8 + 0.2 * s)
        if not top and rk.random() > P['keep']:
            continue
        balls.append((float(q[0]), float(q[1] + rb * 0.6), float(q[2]), float(rb), BALL_ROUND,
                      float(rk.uniform(0.0, 0.999))))
    return chains, balls


def larch_winter(t, limbs0, hidden, fronds, s, seed, P=LARCH):
    """The larch's winter (winter23's 'larch' look: twig2): its wood the summer leaves out, each frond (fronds: its
    root on the trunk, its tip, whether a leader, whether of an inner ring, its middle; px) a drooping branch with its
    twigs and lumps of snow, the inner rings' mostly left out."""
    import export_p3d as E, render16 as G
    tl = limbs0[0]
    tts = np.linspace(0, 1, 120)
    axis = np.array([np.asarray(tl.at(t_), float) - np.array([G.BX, 0.0, 0.0]) for t_ in tts])
    chains, balls = [], []
    for root, tip, top, inner, ctr in fronds:
        rng = random.Random(int(abs(ctr[0]) * 97 + abs(ctr[1]) * 13 + abs(ctr[2]) * 5) + 1 + seed)
        rk = random.Random(int(abs(ctr[0]) * 97 + abs(ctr[1]) * 13 + abs(ctr[2]) * 5) + 8 + seed)
        if inner and rng.random() > P['keep_inner']:
            continue
        a = np.asarray(root, float)
        if not top:
            a = axis[int(np.argmin(np.abs(axis[:, 1] - a[1])))].copy()
        c, b = larch_branch(a, np.asarray(tip, float), top, s, rng, rk, P)
        chains += c
        balls += b
    tubes = hidden_wood(t, limbs0, hidden, WINTER_BIT) + twig_quads(chains, seed + 3, E.TWIG_BIT + WINTER_BIT)
    return dict(tubes=tubes, balls=balls)


def vertices(w, tex, kinds):
    """A look's winter as the game's mesh takes it (export_p3d.vertices): its balls first, each a clump of BALL_BIT at
    its middle (custom: its radius px, its flags + its own random, its height over the foot), then its tubes."""
    KIND_CLUMP, KIND_TUBE = kinds
    pos, nrm, uv, cu = [], [], [], []
    for x, y, z, rb, flags, own in w['balls']:
        for u in ((0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)):
            pos.append((x / tex, y / tex, z / tex))
            nrm.append((0.0, 1.0, 0.0))
            uv.append(u)
            cu.append((KIND_CLUMP + 8 * BALL_BIT, rb, flags + own, y / tex))
    for q in w['tubes']:
        for x, y, z, nx, ny, nz, ar, al, r, fl, *shade in q:
            pos.append((x / tex, y / tex, z / tex))
            nrm.append((nx, ny, nz))
            uv.append((ar, al))
            cu.append((KIND_TUBE + 8 * fl, r, 0.0, y / tex))
    return pos, nrm, uv, cu
