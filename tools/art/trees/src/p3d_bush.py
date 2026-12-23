"""Step 5 of the pseudo-3D trees (library plan/design/trees-requirements.md), the bushes' mockup round (the user's
answer 2А, 2026-11-29: a body with clumps of leaves, berries on the clumps, bare twigs in winter, the juniper with
fronds, the banana after the palms): a bush of content/plants/<key>/data/bushes.yaml drawn in 3D as the trees are.
  body     a few bumpy lumps (p3d_broadleaf.Lump, Body: the trees' crown body at the bush's size), its foot on the ground
           or its stems showing under it, as wide as the bush's cards are now;
  clumps   small clumps of leaves set over the body by farthest-point sampling (Body.place), each a flat drawing facing
           the camera at its place: whole leaves of a tree's leaf style (p3d_broadleaf's modules: the oak's, dots,
           round, blades, maple) cut from its modules within CLUMP_R of a point, so a bush's leaf is a tree's leaf of
           the same pixels; lit by the oak's rule (p3d_broadleaf.crown_tree: the body's normal where the leaf lies .
           sun, a leaf's own random, its side of its clump, the heart), the dark core (the body x 0.92, two steps
           under) behind them; its colours from the bush's tint as a tree's from its tints (render6.ramp_for, x1.3);
  berries  on a share of the clumps (berry_cards) BERRIES_A_CLUMP berries 2 px across (the rosehip's hips 2 x 3) on
           its leaves, the lower half more, apart, shine, middle and shade as the game's (leaves.gdshader: x1.45, x1,
           x0.72), a step darker on the bush's shaded side;
  wood     stems from the foot up into the body and twigs off them to its surface, tubes with a bark of the trees'
           (p3d_tubes, p3d_broadleaf.game_wood: the game's wood); in winter the leaves fall (as a bush does now, whole)
           and the wood shows, its thin twigs dark lines a step lighter on their edge toward the sun (bare_twigs);
  juniper  fronds instead of clumps: the spruce's frond (p3d_spruce.card, short) out from a low dome round its stems,
           lit by the dome (p3d_sapling.frond_steps with a ball, as the pine's caps; `light` steps lighter, none under
           `floor`, as the game's juniper now), its blue berries on some fronds.
The banana waits for the palms (its leaves are a palm's).
Run from tools/art/trees/src:
  python3 <this> <out dir> [workers] [name,name,...]     -> <out>/<name>.npz (img_n, crown_n, ox, oy)
Jobs: <key>_<season>_<v>_NN (season s summer with ripe berries, p summer picked, w winter; v the variant; NN the camera
round the bush in steps of 7.5 degrees, the sun staying put in the world). Nothing is written into the repository."""
import sys, os, math, random
import numpy as np
sys.path.insert(0, '.')
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from multiprocessing import Pool

W, H, OX, OY = 80, 80, 40, 60
CLUMP_R = {False: 3.5, True: 3.0}         # a clump's leaves within this (px) of its middle: a bush's, a small one's
CLUMP_GAP = 0.8                           # the clumps' places this x CLUMP_R apart (Body.place)
BERRIES_A_CLUMP = 3
# A bunch of berries (a bush's `bunch`: the guelder rose's): berries 2 px across at these places (px), BUNCHES_A_CLUMP
# bunches on a clump with berries
BUNCH = [(0, 0), (2, 0), (1, 2)]
BUNCHES_A_CLUMP = 2
POOL = 16                                 # the clumps' drawings a bush (clumps_of): the game keeps as many a bush in its
                                          # codes (tools/art/trees/src/export_bush.py), twice with berries
JD, JTS, SIDE, DH, HEART_ADD = 0.05, (-0.25, 0.0, 0.0, 0.25), 0.5, 0.75, 0.5     # crown_tree's leaf light
# a bush: its tint, berries and their share of the clumps (bushes.yaml), the tree leaf style its leaves are cut from,
# the bark of its wood, small (bushes.yaml: small leaves), its width with its leaves at turn 0 (px: its cards' now,
# 2 x spread x 16 + a card), its body's lumps (R, ku, kd, x, y of the middle, z; px at their shape's size: scaled to the
# width, the foot at x = z = 0, y up from the ground) and relief, its stems (how many, how far apart at the foot, px)
BUSHES = {
    'raspberry': dict(tint='#3b5c26', berries='#c72133', share=0.5, style='round', bark=None, small=False, width=20.3,
                      lumps=[(5.0, 1.3, 0.9, -2.6, 11.0, 0.8), (4.8, 1.25, 0.9, 2.8, 10.0, -1.2),
                             (4.4, 1.2, 0.9, 0.4, 12.0, 2.2)], amp=0.6, stems=5, foot=2.0),
    'currant': dict(tint='#3a6a2e', berries='#2a1c38', share=0.5, style='122', bark='grey_bark', small=False,
                    width=21.0, lumps=[(7.4, 0.95, 0.75, 0.0, 9.0, 0.0)], amp=0.8, stems=6, foot=2.2),
    'rosehip': dict(tint='#3e6a2c', berries='#c8321e', share=0.4, style='blades', bark='apple_bark', small=False,
                    width=21.6, lumps=[(5.4, 1.0, 0.8, -3.4, 10.5, 0.6), (5.2, 1.0, 0.8, 3.4, 10.0, -0.8),
                                       (5.0, 1.05, 0.8, 0.2, 12.0, 1.6)], amp=0.7, stems=5, foot=2.0, hips=True),
    'blueberry': dict(tint='#305436', berries='#333d85', share=0.6, style='dots', bark='willow_bark', small=True,
                      width=17.0, lumps=[(6.4, 0.6, 0.45, 0.0, 3.6, 0.0)], amp=0.7, stems=7, foot=2.6),
    # the guelder rose (backlog 2д.4, 2026-12-20): a taller bush of oak-like lobed leaves, its scarlet berries in
    # bunches (bunch: BUNCH), which hang on the bare twigs in winter
    'viburnum': dict(tint='#3c6630', berries='#d42a26', share=0.6, style='122', bark='grey_bark', small=False,
                     width=22.4, lumps=[(5.2, 1.1, 0.85, -3.2, 12.5, 0.4), (5.4, 1.1, 0.85, 3.0, 12.0, -0.8),
                                        (4.8, 1.1, 0.85, 0.0, 15.0, 1.2)], amp=0.7, stems=4, foot=1.8, bunch=True),
    'shrub': dict(tint='#33542b', berries=None, share=0.0, style='round', bark=None, small=False, width=19.0,
                  lumps=[(6.6, 0.85, 0.7, 0.0, 8.0, 0.0)], amp=0.9, stems=6, foot=2.0),
    # the cocoa (backlog 2х item 3, 2026-12-22): a low tree of the jungle's shade, a crown of long hanging leaves (`clump`:
    # its clumps wider than a bush's) over one bare stem (`trunk`: its radius at the foot and at the fork, px) with its
    # pods straight on the stem and on the limbs (`pods`: how many on each; PODS)
    'cocoa': dict(tint='#3d7a34', berries='#e8872a', share=0.0, style='blades', bark='apple_bark', small=False,
                  width=33.0, clump=4.6, lumps=[(8.0, 0.8, 0.62, -5.0, 38.0, 1.5), (7.6, 0.8, 0.62, 5.2, 36.5, -2.0),
                                                (7.2, 0.85, 0.62, 0.4, 42.0, 0.6)], amp=0.8, trunk=(2.1, 1.5), pods=(8, 4)),
    'juniper': dict(tint='#2f564a', berries='#50668a', share=0.3, style='frond', bark=None, small=True, light=1.0,
                    floor=2.0, width=17.6, lumps=[(6.8, 0.7, 0.5, 0.0, 4.4, 0.0)], amp=0.5, stems=6, foot=1.2),
}
KEYS = ('raspberry', 'currant', 'rosehip', 'blueberry', 'shrub', 'juniper', 'viburnum', 'cocoa')
# The cocoa's pods, a drawing each (the last of a bush's POOL): 1 its shine, 0 its middle, 2 its shade; ribbed, pointed
# at the lower end.
PODS = [[".1.", "100", "102", "102", ".2."], [".10.", "1002", "1002", "1002", "1022", ".22."],
        [".0.", "100", "102", "002", ".2."], [".10.", "1002", "1002", "1022", ".22."]]
POD_LIGHT = {'1': 1.45, '0': 1.0, '2': 0.72}
TWIG_R = 0.2               # a twig (px): a line a pixel wide (p3d_tubes.cast_view keeps it a pixel)
BARE_OUTLINE_R = 0.15      # in winter every twig is outlined (p3d_broadleaf.game_wood): a twig a pixel wide is
                           # a line in the outline's tone, as the dead tree's thin twigs
SEASONS = {'s': 'summer', 'p': 'picked', 'w': 'winter'}


def unit(v):
    v = np.asarray(v, float); n = np.linalg.norm(v)
    return v / n if n > 1e-9 else v


def hexc(h):
    h = h.lstrip('#'); return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def ramp_of(tint):
    """A tree's leaf ramp for this tint (render7.Tree: render6.ramp_for, pushed apart x1.3)."""
    import render6 as R6, render7 as R7
    return [hexc(h).astype(np.uint8) for h in R7.contrast(R6.ramp_for('summer', hexc(tint) / 255.0), 1.3)]


def colour(ramp, c):
    """Ramp colours for (half) steps, as render7.Tree.colour."""
    ramp = np.array(ramp, float)
    c = np.asarray(c, float)
    lo = np.clip(np.floor(c).astype(int), 0, len(ramp) - 1); hi = np.minimum(lo + 1, len(ramp) - 1)
    f = (c - np.floor(c))[..., None]
    return np.round(ramp[lo] * (1 - f) + ramp[hi] * f).astype(np.uint8)


GROUND_LOWER = 0.5         # a leafy bush's lumps let down by this share of the lowest one's gap over the ground,
GROUND_TO = -1.0           # then each one's lower half reaching this far (px, under the ground): its leaves down to
                           # the ground, no stems showing under them with the camera tilted low (the user, 2026-12-05:
                           # «у них видно ствол»)


def grounded(spec):
    """The bush's lumps (R, ku, kd, x, y, z) on the ground (GROUND_LOWER, GROUND_TO); the juniper's as they are (its
    fronds' rings are low on its stems)."""
    if spec['style'] == 'frond' or 'trunk' in spec:
        return spec['lumps']
    gap = min(y - R * kd for R, ku, kd, x, y, z in spec['lumps'])
    drop = GROUND_LOWER * max(gap, 0.0)
    out = []
    for R, ku, kd, x, y, z in spec['lumps']:
        y -= drop
        out.append((R, ku, max(kd, (y - GROUND_TO) / R), x, y, z))
    return out


def clump_r(spec):
    """How far (px) a clump's leaves reach from its middle."""
    return spec.get('clump', CLUMP_R[spec['small']])


def leaf_pool(spec):
    """How many of the bush's POOL drawings are clumps of leaves (a cocoa's last ones are its pods)."""
    return POOL - (len(PODS) if 'pods' in spec else 0)


def body_of(spec, seed, f=1.0):
    import p3d_broadleaf as B
    lumps = []
    for i, (R, ku, kd, x, y, z) in enumerate(grounded(spec)):
        lumps.append(B.Lump(R * f, ku, kd, spec['amp'], seed * 31 + i, mid=(x * f, y * f, z * f), lobes=5, small=8,
                            kb=9.0, sepb=55.0))
    return B.Body(lumps)


def sized(spec, seed, cr, dmin):
    """The body scaled so that its clumps with their leaves are spec['width'] px across at turn 0 (p3d_broadleaf.
    sized_body's way), and the clumps' places on it (Body.place, dmin apart, none under the ground)."""
    f = 1.0
    for _ in range(5):
        body = body_of(spec, seed, f)
        places = [(p, n) for p, n in body.place(dmin, seed, turn=10.0 * dmin / 11.0) if p[1] > 0.5]
        xs = [p[0] for p, n in places]
        w = max(xs) - min(xs) + 2 * (cr + 1.0)
        if abs(w - spec['width']) < 0.5: break
        f *= (spec['width'] - 2 * (cr + 1.0)) / max(1.0, w - 2 * (cr + 1.0))
    return body, places


def clumps_of(style, cr, n=40, seed=5):
    """Small clumps cut from the style's modules: the whole leaves (a dots leaf: one dot) whose middle lies within
    CLUMP_R of a point near the module's middle, as a drawing: leaf, role (the module's), its middle; each leaf's way
    from the clump's middle (ang), how far (rad) and whether it lies on top (rad under 0.45 CLUMP_R: module123's rule)."""
    import render7 as R, module123 as MM, module5 as M, module_maple  # noqa: F401 (the maple style)
    mods = R.MODS if style == '122' else MM.modules(style)
    rng = random.Random(seed * 7919 + sum(map(ord, style)) + int(cr * 10))
    out = []
    tries = 0
    while len(out) < n and tries < 2000:
        tries += 1
        mi = rng.randrange(len(mods))
        m = mods[mi]
        lf = m['leaf']
        ks = [int(k) for k in np.unique(lf[lf >= 0])]
        mid = {k: np.argwhere(lf == k).mean(0)[::-1] for k in ks}
        c = np.array(M.C, float) + np.array([rng.uniform(-4, 4), rng.uniform(-4, 4)])
        keep = [k for k in ks if np.linalg.norm(mid[k] - c) <= cr]
        if len(keep) < (4 if style == 'dots' else 1): continue
        mask = np.isin(lf, keep)
        ys, xs = np.nonzero(mask)
        if xs.max() - xs.min() > 2.6 * cr + 4 or ys.max() - ys.min() > 2.6 * cr + 4: continue
        cc = np.array([xs.mean(), ys.mean()])
        ang = {k: math.atan2(mid[k][1] - cc[1], mid[k][0] - cc[0]) for k in keep}
        rad = {k: float(np.linalg.norm(mid[k] - cc)) for k in keep}
        sub = dict(m)
        sub['ang'] = np.array([ang.get(k, 0.0) for k in range(len(m['ang']))])
        sub['rad'] = np.array([rad.get(k, 0.0) for k in range(len(m['ang']))])
        sub['top'] = sub['rad'] < 0.45 * cr
        out.append(dict(m=sub, ks=keep, ys=ys, xs=xs, c=cc, mi=mi))
    return out


TWIG_OUT = 0.3            # a twig's end past the body's surface (px): under its clump's leaves (further, its tip
                          # pokes out between them in summer)
TWIG_ENDS = 9             # the twigs' ends: as many of the clumps' places, farthest apart


def wood_of(spec, body, places, seed):
    """The bush's wood: `stems` stems from the foot (spread `foot` px, 2 px in the ground), each up to a fork half way
    to the middle of its group of twig ends (grouped by their way round the axis), from there a twig to each end of its
    group, TWIG_OUT past the body's surface, and a short fork near each end: in winter the bare bush stands as wide
    and high as its leaves did; the stems thin, the twigs TWIG_R (a pixel wide)."""
    import p3d_tubes as PT
    if 'trunk' in spec:
        return stem_of(spec, body, seed)
    rng = random.Random(seed * 131 + 17)
    lo, hi = body.yrange()
    P = np.array([p for p, n in places]); N = np.array([unit(n) for p, n in places])
    # the ends: farthest-point sampled among the places
    pick = [int(np.argmax(P[:, 1]))]
    dist = np.linalg.norm(P - P[pick[0]], axis=1)
    while len(pick) < min(TWIG_ENDS, len(P)):
        i = int(dist.argmax()); pick.append(i); dist = np.minimum(dist, np.linalg.norm(P - P[i], axis=1))
    ends = [P[i] + N[i] * TWIG_OUT for i in pick]
    n = min(spec['stems'], len(ends))
    a0 = rng.uniform(0, math.tau)
    way = [((math.atan2(e[2], e[0]) - a0) % math.tau) for e in ends]
    order = sorted(range(len(ends)), key=lambda i: way[i])
    groups = [order[g * len(order) // n:(g + 1) * len(order) // n] for g in range(n)]
    rb = 0.45 if not spec['small'] else 0.4
    tubes = []
    for g, grp in enumerate(groups):
        if not grp: continue
        G = np.mean([ends[i] for i in grp], 0)
        a = math.atan2(G[2], G[0]) + rng.uniform(-0.3, 0.3)
        r0 = spec['foot'] * rng.uniform(0.6, 1.0)
        F = np.array([r0 * math.cos(a), -2.0, r0 * math.sin(a)])
        hub = np.array([0.45 * G[0], max(0.5 * G[1], lo + 1.0), 0.45 * G[2]])
        K = np.array([F[0] + 0.3 * (hub[0] - F[0]), 0.6 * hub[1], F[2] + 0.3 * (hub[2] - F[2])])
        ts = np.linspace(0, 1, 12)[:, None]
        C = (1 - ts) ** 2 * F + 2 * (1 - ts) * ts * K + ts ** 2 * hub
        tubes.append(PT.Tube(C, np.linspace(rb, 0.25, len(C)), 'limb', 3 + g))
        for j, i in enumerate(grp):
            T = ends[i]
            S0 = C[-1] if j == 0 else C[int(rng.uniform(0.7, 1.0) * (len(C) - 1))]
            Mq = 0.5 * (S0 + T) + np.array([0.0, 0.8, 0.0])
            ts2 = np.linspace(0, 1, 12)[:, None]
            C2 = (1 - ts2) ** 2 * S0 + 2 * (1 - ts2) * ts2 * Mq + ts2 ** 2 * T
            tubes.append(PT.Tube(C2, np.full(len(C2), TWIG_R), 'limb', 40 + 7 * g + j))
            # a short fork off its last third, out and up
            k = int(rng.uniform(0.6, 0.8) * (len(C2) - 1))
            d = unit(unit(T - C2[k]) + unit(np.cross(T - C2[k], [0.0, 1.0, 0.0])) * rng.choice((-0.8, 0.8))
                     + np.array([0.0, 0.3, 0.0]))
            fk = np.array([C2[k] + d * q for q in np.linspace(0.0, rng.uniform(1.6, 2.6), 5)])
            tubes.append(PT.Tube(fk, np.full(len(fk), TWIG_R), 'limb', 90 + 7 * g + j))
    return tubes


def stem_of(spec, body, seed):
    """The wood of a bush with one stem (`trunk`, the cocoa): the stem, a little crooked, up to its fork just under the
    crown, from there a limb into the middle of every lump of the crown."""
    import p3d_tubes as PT
    rng = random.Random(seed * 131 + 17)
    lo, _hi = body.yrange()
    r0, r1 = spec['trunk']
    fork = np.array([rng.uniform(-1.2, 1.2), lo + 1.0, rng.uniform(-1.2, 1.2)])
    bend = np.array([rng.uniform(-1.2, 1.2), 0.5 * fork[1], rng.uniform(-1.2, 1.2)])
    foot = np.array([0.0, -2.0, 0.0])
    ts = np.linspace(0, 1, 40)[:, None]
    C = (1 - ts) ** 2 * foot + 2 * (1 - ts) * ts * bend + ts ** 2 * fork
    wide = np.linspace(r0, r1, len(C)) + 0.9 * np.exp(-np.maximum(C[:, 1], 0.0) / 1.6)
    tubes = [PT.Tube(C, wide, 'trunk', 3)]
    for i, l in enumerate(body.lumps):
        T = np.asarray(l.mid, float)
        K = np.array([0.6 * T[0] + 0.4 * fork[0], fork[1] + 0.3 * (T[1] - fork[1]), 0.6 * T[2] + 0.4 * fork[2]])
        L = (1 - ts) ** 2 * fork + 2 * (1 - ts) * ts * K + ts ** 2 * T
        tubes.append(PT.Tube(L, np.linspace(0.8 * r1, 0.4, len(L)), 'limb', 20 + i))
    return tubes


def pods_of(spec, wood, seed):
    """The places of a cocoa's pods and the way each looks: round the stem from a hand over the ground to its fork, a
    golden angle apart, then under the limbs' first halves."""
    rng = random.Random(seed * 53 + 7)
    out = []
    stem, limbs = wood[0], wood[1:]
    n, m = spec['pods']
    turn = rng.uniform(0, math.tau)
    top = float(stem.C[-1][1])
    for i in range(n):
        y = 5.0 + (top - 6.0) * (i + rng.uniform(0.3, 0.7)) / n
        k = int(np.argmin(np.abs(stem.C[:, 1] - y)))
        a = turn + i * 2.4 + rng.uniform(-0.3, 0.3)
        way = np.array([math.cos(a), 0.0, math.sin(a)])
        out.append((stem.C[k] + way * (float(stem.r[k]) + 1.6), way))
    for i in range(m):
        lb = limbs[i % len(limbs)]
        k = int((0.2 + 0.4 * rng.random()) * (len(lb.C) - 1))
        a = turn + 1.1 + i * 2.4
        way = unit(np.array([math.cos(a), -0.5, math.sin(a)]))
        out.append((lb.C[k] + way * (float(lb.r[k]) + 1.6), way))
    return out


class View:
    """The camera at turn deg: the bush's frame -> the view's (x right, y up, z toward the camera) and the screen."""
    def __init__(self, deg):
        a = math.radians(deg); self.ca, self.sa = math.cos(a), math.sin(a)

    def to_view(self, p):
        p = np.asarray(p, float)
        return np.stack([self.ca * p[..., 0] - self.sa * p[..., 2], p[..., 1], self.sa * p[..., 0] + self.ca * p[..., 2]], -1)

    def to_bush(self, q):
        q = np.asarray(q, float)
        return np.stack([self.ca * q[..., 0] + self.sa * q[..., 2], q[..., 1], -self.sa * q[..., 0] + self.ca * q[..., 2]], -1)

    def scr(self, p):
        q = self.to_view(p); return OX + q[..., 0], OY + q[..., 2] - q[..., 1]


def bush(o):
    key = o['bush']; spec = BUSHES[key]
    return juniper(o) if spec['style'] == 'frond' else leafy(o)


def leafy(o):
    import p3d_tubes as PT, p3d_broadleaf as B, p3d_ball as PB, module123 as MM, module5 as M, module_maple
    import species19 as SP
    key, v, season = o['bush'], o.get('v', 0), o.get('season', 's')
    spec = BUSHES[key]
    seed = 11 + 7 * v + sum(map(ord, key))
    deg = float(o.get('deg', 0)); view = View(deg)
    cr = o.get('cr', clump_r(spec))
    body, places = sized(spec, seed, cr, cr * o.get('dk', CLUMP_GAP))
    ramp = ramp_of(spec['tint'])
    bark = [hexc(h) for h in SP.bark_ramp(spec['bark'])]
    L = B.sun_world(o)                                    # the sun in the view; Lt in the bush's frame
    Lt = view.to_bush(L)
    light2 = unit([L[0], L[2] - L[1]])
    lo, hi = body.yrange()
    # the dark core: the nearest point of the body x 0.92 at each pixel (nearness y + z in the view)
    Yg, Xg = np.mgrid[0:H, 0:W]
    sx = Xg + 0.5 - OX; sy = Yg + 0.5 - OY
    ckey = np.full((H, W), -1e9); ytop = np.full((H, W), np.nan)
    leaves_on = season != 'w'
    if leaves_on:
        for y in np.arange(lo, hi + 0.5, 0.25):
            P = view.to_bush(np.stack([sx, np.full_like(sx, y), sy + y], -1))
            m = body.inside_true(P[..., 0], P[..., 1], P[..., 2], k=0.92)
            ckey[m] = y + (sy[m] + y); ytop[m] = y
    core = ckey > -1e8
    # the clumps
    pool = clumps_of(o.get('style', spec['style']), cr, POOL)
    rngb = random.Random(seed * 7 + 1)
    berried = set(i for i in range(len(places)) if rngb.random() < spec['share']) \
        if spec['berries'] and season == 's' else set()
    lift = PB.LIFT * cr / PB.LEAF_R
    clumps = []
    for j, (p, n) in enumerate(places if leaves_on else []):
        rng = random.Random(seed * 100003 + j)
        d0 = pool[rng.randrange(len(pool))]
        m = d0['m']
        q = view.to_view(p)
        key_ = float(q[1] + q[2])
        X0 = OX + q[0] - d0['c'][0]; Y0 = OY + q[2] - q[1] - d0['c'][1]
        X = np.round(X0 + d0['xs']).astype(int); Y = np.round(Y0 + d0['ys']).astype(int)
        role = m['role'][d0['ys'], d0['xs']]; lfk = m['leaf'][d0['ys'], d0['xs']]
        tone = np.zeros(len(X))
        dm = float(body.normal(p) @ Lt)
        for k in d0['ks']:
            mm = lfk == k
            dx, dy = d0['xs'][mm].mean() - d0['c'][0], d0['ys'][mm].mean() - d0['c'][1]
            ql = p + view.to_bush(np.array([dx, -0.5 * dy, 0.5 * dy]))
            d = float(body.normal(ql) @ Lt)
            b = PB.lin(d + rng.uniform(-JD, JD)) + rng.choice(JTS)
            if 'style' in m:
                f = MM.facing(m, k, light2)
            else:
                f = math.cos(m['ang'][k]) * light2[0] + math.sin(m['ang'][k]) * light2[1]
                if m['top'][k]: f = max(f, 0.5)
            b += SIDE * (1 if f > 0.2 else (0 if f > -0.5 else -1))
            b = round(b * 4) / 4.0
            rl = role[mm]
            if 'style' in m:
                bp = (rl == MM.BODY) | (rl == MM.HEART); heart = rl == MM.HEART
            else:
                bp = rl == M.BODY; heart = bp & (m['depth'][d0['ys'], d0['xs']][mm] >= 1)
            tk = np.where(bp, b, b - 1.0)
            if m.get('style') == 'maple':
                tk = np.where(rl == MM.OUT, tk - module_maple.OUT_EXTRA, tk)
            if d > DH:
                tk = np.where(heart, min(6.0, b + HEART_ADD), tk)
            tone[mm] = tk
        col = colour(ramp, np.clip(tone, 1.0, len(ramp) - 1))
        if j in berried:
            berry_dots(col, X - X.min(), Y - Y.min(), hexc(spec['berries']), dm, spec.get('hips', False), rng,
                       bunch=spec.get('bunch', False))
        clumps.append((key_, Y, X, col))
    # the core's colours (lit as the body, two steps under the leaves)
    ys_, xs_ = np.nonzero(core)
    core_col = np.zeros((H, W, 3), np.uint8)
    if len(ys_):
        yt = ytop[ys_, xs_]
        Pc = view.to_bush(np.stack([sx[ys_, xs_], yt, sy[ys_, xs_] + yt], 1))
        dc = body.normals(Pc) @ Lt
        st = np.full(len(dc), 2.0)
        for lim, b_ in reversed(PB.BANDS): st = np.where(dc > lim, b_, st)
        core_col[ys_, xs_] = colour(ramp, np.clip(st - 2.0, 1.0, 3.0))
    front = np.where(core, ckey, -1e18)
    for key_, Y, X, c in clumps:
        ok = (Y >= 0) & (Y < H) & (X >= 0) & (X < W)
        np.maximum.at(front, (Y[ok], X[ok]), key_ + lift)
    # the wood
    tubes = wood_of(spec, body, places, seed)

    def body_shade(P):                       # view points the body stands between and the sun
        P = np.asarray(P, float)
        res = np.zeros(len(P), bool)
        if not leaves_on or L[1] < 0.1 or len(P) == 0: return res
        for hh in np.arange(lo, hi + 1, 0.75):
            t_ = (hh - P[:, 1]) / L[1]
            Q = np.stack([P[:, 0] + L[0] * t_, np.full(len(P), hh), P[:, 2] + L[2] * t_], 1)
            Qb = view.to_bush(Q)
            res |= (t_ > 0) & body.inside_true(Qb[:, 0], Qb[:, 1], Qb[:, 2], lim=0.95)
        return res
    tv, layers, wnear, tid = PT.wood_render(tubes, deg, 0.0, OX, OY, H, W, L, body_shade, front)
    gsh = PT.ground_shadow_tubes(tv, L, OX, OY, H, W)
    if leaves_on and L[1] > 0.1:
        gx, gz = sx, sy                       # the ground (y 0) under each pixel: x, z in the view
        for hh in np.arange(max(lo, 0.0), hi + 1, 0.75):
            Q = np.stack([gx + L[0] / L[1] * hh, np.full_like(gx, hh), gz + L[2] / L[1] * hh], -1)
            Qb = view.to_bush(Q)
            jit = 0.92 + 0.08 * (((Xg // 2) * 7 + (Yg // 2) * 13) % 5) / 4
            gsh |= body.inside_true(Qb[..., 0], Qb[..., 1], Qb[..., 2], lim=jit)
    step = B.game_wood(layers, wnear, tid, L, None if leaves_on else BARE_OUTLINE_R)
    if not leaves_on:
        step = bare_twigs(step, layers, tid, wnear, L)
    img = np.zeros((H, W, 3), np.uint8); img[:] = PT.KEY_G
    img[gsh] = PT.KEY_S
    near = np.full((H, W), -1e18)
    wm = step >= 0
    img[wm] = PT.bark_colour(bark, step[wm]); near[wm] = wnear[wm]
    zwood = near.copy()
    cm = core & (ckey > zwood)
    img[cm] = core_col[cm]; near[cm] = ckey[cm]
    zbuf = np.full((H, W), -1e9)
    zcore = np.where(core, ckey, -1e9)
    leaf = np.zeros((H, W), bool)
    for key_, Y, X, c in clumps:
        ok = (Y >= 0) & (Y < H) & (X >= 0) & (X < W)
        Y, X, c = Y[ok], X[ok], c[ok]
        vis = (key_ >= zbuf[Y, X]) & (key_ + lift >= zcore[Y, X]) & (key_ + PT.LIFT_WOOD * cr / PB.LEAF_R + 2.0 >= zwood[Y, X])
        img[Y[vis], X[vis]] = c[vis]; zbuf[Y[vis], X[vis]] = key_; leaf[Y[vis], X[vis]] = True
    return dict(img=img, crown=leaf | cm | wm, ox=OX, oy=OY)


def bare_twigs(step, layers, tid, wnear, L):
    """The bare bush's thin wood (radius under THICK) a dark line (p3d_broadleaf.OUTLINE_TONE less half a step, the
    light's band off it by half steps) with its edge toward the sun a step lighter: the game's bare twigs now are dark
    lines lit on one side."""
    import p3d_broadleaf as B
    H, W = step.shape
    rr = np.full((H, W), 9.0); N = np.zeros((H, W, 3))
    for j, (tb, lay) in enumerate(layers):
        y0, x0, h, w = lay['y0'], lay['x0'], lay['h'], lay['w']
        win = tid[y0:y0 + h, x0:x0 + w] == j
        rr[y0:y0 + h, x0:x0 + w][win] = lay['r'][win]; N[y0:y0 + h, x0:x0 + w][win] = lay['N'][win]
    to = np.array([0.0, 1.0, 1.0]) / math.sqrt(2.0)
    nt = N + to
    d = (nt @ L) / np.maximum(np.linalg.norm(nt, axis=-1), 1e-9)
    band = np.where(d > -0.05, 0.0, np.where(d > -0.36, -1.0, -2.0))
    wood = tid >= 0
    thin = wood & (rr < THICK)
    # A twig a pixel wide has no lit side of its own: its pixels with no wood toward the sun (the sun's way on the
    # screen, view x and z - y; straight up when the sun stands at the eye or behind it) are its lit edge, the rest
    # a step darker, so a bush lit from the front stays lines and not one flat patch.
    sx, sy = L[0], L[2] - L[1]
    n = math.hypot(sx, sy)
    sx, sy = (sx / n, sy / n) if n > 0.2 else (0.0, -1.0)
    ox, oy = int(round(sx)), int(round(sy))
    toward = np.roll(np.roll(wood, -oy, 0), -ox, 1)
    behind = np.roll(np.roll(wnear, -oy, 0), -ox, 1) < wnear - TWIG_APART
    edge = thin & (~toward | behind)        # a twig crossing before another keeps its lit edge
    body = np.clip(B.OUTLINE_TONE - 0.5 + 0.5 * band, 0.0, 3.0)
    out = step.copy()
    out[thin] = body[thin]
    out[edge] = np.minimum(body[edge] + 1.0, 3.0)
    return out


THICK = 0.45
TWIG_APART = 1.5            # px of depth: the wood toward the sun this much farther is another twig behind


def berry_shape(hips, bunch=False):
    """A berry's pixels (dx, dy, its light: shine x1.45, middle x1, shade x0.72), a hip 2 x 3, a bunch (BUNCH) its
    berries' together."""
    one = [(0, 0, 1.45), (1, 0, 1.0), (0, 1, 1.0), (1, 1, 0.72)]
    if hips: return one + [(0, 2, 0.72), (1, 2, 0.72)]
    if not bunch: return one
    out = {}
    for bx, by in BUNCH:
        for dx, dy, k in one:
            out[(bx + dx, by + dy)] = k
    return [(x, y, k) for (x, y), k in out.items()]


def berry_dots(col, xs, ys, ripe, dm, hips, rng, count=BERRIES_A_CLUMP, where=None, bunch=False):
    """BERRIES_A_CLUMP berries on the clump's leaves (pixels xs, ys of col, 0-based), 2 px across (a hip 2 x 3, a
    bunch: berry_shape), the lower half more, apart: shine, middle and shade as the game's (x1.45, x1, x0.72), x0.8 on
    the bush's shaded side."""
    at = {(int(x), int(y)): i for i, (x, y) in enumerate(zip(xs, ys)) if where is None or where[i]}
    w, h = int(xs.max()) + 1, int(ys.max()) + 1
    shape = berry_shape(hips, bunch)
    sw, sh = max(s[0] for s in shape) + 1, max(s[1] for s in shape) + 1
    gap = sw if bunch else 2
    if bunch: count = BUNCHES_A_CLUMP
    lit = 1.0 if dm > -0.1 else 0.8
    placed = []
    for _ in range(120 if bunch else 80):
        if len(placed) >= count: break
        p = (rng.randint(0, max(0, w - sw)), int(round((h - (sh if bunch else 2)) * math.sqrt(rng.random()))))
        if not all((p[0] + dx, p[1] + dy) in at for dx, dy, _ in shape): continue
        if any(abs(q[0] - p[0]) <= gap and abs(q[1] - p[1]) <= gap for q in placed): continue
        placed.append(p)
        for dx, dy, k in shape:
            col[at[(p[0] + dx, p[1] + dy)]] = np.clip(ripe * k * lit, 0, 255).astype(np.uint8)


# the juniper's fronds in rings round its short stems: (height of their roots over the ground px, fronds, length px,
# their way's rise over the level, degrees); the roots RING_R px off the axis
JUNIPER_RINGS = [(1.0, 11, 7.2, 12.0), (2.6, 9, 6.4, 32.0), (4.3, 7, 5.2, 55.0), (5.7, 4, 4.0, 78.0)]
RING_R = 1.2


def juniper(o):
    """The juniper: rings of fronds (the spruce's frond, p3d_spruce.card) from its short stems out and up
    (JUNIPER_RINGS: long and low at the foot, short and steep on top), lit by the bush as a dome (p3d_sapling.
    frond_steps with a ball, as the pine's caps), a dark core (a dome inside them) behind, its blue berries (2 px) on
    a share of the fronds, its stems under them. Evergreen: in winter it keeps its fronds (no berries)."""
    import p3d_tubes as PT, p3d_spruce as PS, p3d_broadleaf as B, p3d_sapling as SAP
    import species19 as SP
    key, v, season = o['bush'], o.get('v', 0), o.get('season', 's')
    spec = BUSHES[key]
    seed = 11 + 7 * v + sum(map(ord, key))
    deg = float(o.get('deg', 0)); view = View(deg)
    rings = o.get('rings', JUNIPER_RINGS)
    t = SAP.conifer_species('spruce')
    t.ramp = ramp_of(spec['tint'])
    bark = [hexc(h) for h in SP.bark_ramp(spec['bark'])]
    PS.ZS_PLACES = 1.0
    L = B.sun_world(o)
    Lt = view.to_bush(L)
    S = PS.source(o.get('src', SAP.FROND_SRC), o.get('hatch', 4))
    f = S['f']
    Lc = f.length / float(np.linalg.norm(PS.cam(PS.branch_dir(math.pi / 2, 0.3))))
    rng = random.Random(seed * 7 + 3)
    fr = []                                         # (root, way, length) in the bush's frame
    for h, n, ln, rise in rings:
        off = rng.uniform(0, math.tau); e = math.radians(rise)
        for i in range(n):
            ph = off + math.tau * (i + rng.uniform(-0.25, 0.25)) / n
            ee = e + math.radians(rng.uniform(-8.0, 8.0))
            way = np.array([math.cos(ph) * math.cos(ee), math.sin(ee), math.sin(ph) * math.cos(ee)])
            root = np.array([RING_R * math.cos(ph), h, RING_R * math.sin(ph)])
            fr.append((root, way, ln * rng.uniform(0.85, 1.05)))
    tips = np.array([r + w * l for r, w, l in fr])
    reach = float(np.max(np.hypot(tips[:, 0], tips[:, 2])))
    hi = float(tips[:, 1].max())
    # the core: a dome inside the fronds, as the body of the leafy bushes
    import p3d_broadleaf as B_
    body = B_.Body([B_.Lump(0.62 * reach, 0.85 * hi / (0.62 * reach), 0.25, 0.4, seed, mid=(0.0, 1.0, 0.0), lobes=5,
                            small=8, kb=9.0, sepb=55.0)])
    lo, top_ = body.yrange()
    cx, cy0 = view.scr(np.array([0.0, 0.5 * hi, 0.0]))
    ball = (float(cx), float(cy0), reach, 0.5 * (reach + hi))
    Yg, Xg = np.mgrid[0:H, 0:W]
    sx = Xg + 0.5 - OX; sy = Yg + 0.5 - OY
    ckey = np.full((H, W), -1e9); ytop = np.full((H, W), np.nan)
    for y in np.arange(lo, top_ + 0.5, 0.25):
        P = view.to_bush(np.stack([sx, np.full_like(sx, y), sy + y], -1))
        m = body.inside_true(P[..., 0], P[..., 1], P[..., 2])
        ckey[m] = y + (sy[m] + y); ytop[m] = y
    core = ckey > -1e8
    berried = season == 's'
    cards = []
    for root, way, ln in fr:
        dv = view.to_view(way)
        c = PS.card(S, np.array(view.scr(root)), dv, False, Lc, roll0=math.radians(o.get('roll', 20.0)), scale=ln / Lc,
                    strokes=o.get('strokes', True), mirror=dv[0] > 0)
        if c is None: continue
        cd, (X0, Y0) = c
        ys, xs = np.nonzero(cd.role >= 0)
        hy = float(np.clip(root[1] / max(1e-6, hi), 0.0, 1.0))
        tone = np.clip(SAP.frond_steps(t, cd, False, dv, hy, L, ball, (X0, Y0))[ys, xs] + spec.get('light', 0.0),
                       spec.get('floor', 0.0), len(t.ramp) - 1)
        r3, t3 = view.to_view(root), view.to_view(root + ln * way)
        n0, n1 = float(r3[1] + r3[2]), float(t3[1] + t3[2])
        nr = n0 + np.nan_to_num(cd.u[ys, xs], nan=0.5) * (n1 - n0)
        col = t.colour(tone)
        if berried and spec['berries'] and rng.random() < spec['share']:
            uu = np.nan_to_num(cd.u[ys, xs], nan=0.0)
            berry_dots(col, xs - xs.min(), ys - ys.min(), hexc(spec['berries']), float(way @ Lt), False, rng, count=1,
                       where=(uu > 0.35) & (uu < 0.8))
        cards.append((float(nr.mean()), xs + X0, ys + Y0, col, nr))
    core_col = np.zeros((H, W, 3), np.uint8)
    ys_, xs_ = np.nonzero(core)
    if len(ys_):
        yt = ytop[ys_, xs_]
        Pc = view.to_bush(np.stack([sx[ys_, xs_], yt, sy[ys_, xs_] + yt], 1))
        dc = body.normals(Pc) @ Lt
        core_col[ys_, xs_] = t.colour(np.clip(t.band_arr(dc) - 2.0 + spec.get('light', 0.0), max(1.0, spec.get('floor', 0.0)),
                                                 2.0 + spec.get('light', 0.0)))
    front = np.where(core, ckey, -1e18)
    for _, X, Y, _, nr in cards:
        ok = (X >= 0) & (X < W) & (Y >= 0) & (Y < H)
        np.maximum.at(front, (Y[ok], X[ok]), nr[ok] + 2.0)
    # its stems: from the foot to the rings' roots, under the fronds
    tubes = []
    for i in range(spec['stems']):
        a = math.tau * i / spec['stems'] + rng.uniform(-0.3, 0.3)
        F = np.array([0.4 * math.cos(a), -2.0, 0.4 * math.sin(a)])
        E = np.array([RING_R * math.cos(a), rings[min(i % len(rings), len(rings) - 2)][0], RING_R * math.sin(a)])
        tubes.append(PT.Tube(np.array([F + (E - F) * q for q in np.linspace(0, 1, 8)]), np.linspace(0.45, 0.3, 8),
                             'limb', 3 + i))
    tv, layers, wnear, tid = PT.wood_render(tubes, deg, 0.0, OX, OY, H, W, L, None, front)
    gsh = PT.ground_shadow_tubes(tv, L, OX, OY, H, W)
    if L[1] > 0.1:
        jit = 0.92 + 0.08 * (((Xg // 2) * 7 + (Yg // 2) * 13) % 5) / 4
        for _, X, Y, _, nr in cards:
            pass
        for root, way, ln in fr:                     # each frond's shadow: its line on the ground, 2 px wide
            for q in np.linspace(0.15, 1.0, 9):
                g = root + way * ln * q
                gx = OX + view.to_view(g - L / max(L[1], 1e-3) * g[1] * 0 - view.to_bush(L) * (g[1] / max(L[1], 1e-3)))[0]
                gv = view.to_view(g - view.to_bush(L) * (g[1] / max(L[1], 1e-3)))
                X = int(round(OX + gv[0] - 0.5)); Y = int(round(OY + gv[2] - 0.5))
                gsh[max(0, Y - 1):Y + 1, max(0, X - 1):X + 1] = True
    step = B.game_wood(layers, wnear, tid, L)
    img = np.zeros((H, W, 3), np.uint8); img[:] = PT.KEY_G
    img[gsh] = PT.KEY_S
    near = np.full((H, W), -1e18)
    wm = step >= 0
    img[wm] = PT.bark_colour(bark, step[wm]); near[wm] = wnear[wm]
    cm = core & (ckey > near)
    img[cm] = core_col[cm]; near[cm] = ckey[cm]
    leaf = np.zeros((H, W), bool)
    for _, X, Y, c, nr in sorted(cards, key=lambda q: q[0]):
        ok = (X >= 0) & (X < W) & (Y >= 0) & (Y < H)
        ok &= nr + 2.0 >= near[np.clip(Y, 0, H - 1), np.clip(X, 0, W - 1)]
        img[Y[ok], X[ok]] = c[ok]; near[Y[ok], X[ok]] = nr[ok]; leaf[Y[ok], X[ok]] = True
    return dict(img=img, crown=leaf | cm | wm, ox=OX, oy=OY)


def job(a):
    out, name, o = a
    path = os.path.join(out, name + '.npz')
    if os.path.exists(path): return name, 0.0
    import time
    t0 = time.time()
    r = bush(o)
    np.savez_compressed(path, img_n=r['img'], crown_n=r['crown'], ox=r['ox'], oy=r['oy'])
    return name, round(time.time() - t0, 1)


TRY = {'a': dict(cr=3.5, dk=0.8), 'b': dict(cr=3.5, dk=1.0), 'c': dict(cr=4.2, dk=0.8), 'd': dict(cr=2.8, dk=0.8),
       'oak': dict(cr=3.5, dk=0.8, style='122'), 'round': dict(cr=3.5, dk=0.8, style='round'),
       'blades': dict(cr=3.5, dk=0.8, style='blades'), 'dots': dict(cr=3.5, dk=0.8, style='dots'),
       'maple': dict(cr=4.2, dk=0.8, style='maple'), 'w': dict(cr=3.5, dk=0.8, season='w')}


def jobs():
    J = {}
    for key in KEYS:
        for season in SEASONS:
            for v in (0, 1):
                for i in range(48):
                    J['%s_%s_%d_%02d' % (key, season, v, i)] = dict(bush=key, season=season, v=v, deg=7.5 * i,
                                                                    sun=0.40, world_sun=True)
        for t, kw in TRY.items():
            for i in range(0, 48, 12):
                J['try%s_%s_%02d' % (t, key, i)] = dict(dict(bush=key, season='s', v=0, deg=7.5 * i, sun=0.40,
                                                              world_sun=True), **kw)
    return J


if __name__ == '__main__':
    out = sys.argv[1]
    nw = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    only = sys.argv[3].split(',') if len(sys.argv) > 3 else None
    os.makedirs(out, exist_ok=True)
    J = jobs()
    todo = [(out, n, J[n]) for n in only] if only else [(out, n, o) for n, o in J.items()]
    if nw <= 1:
        for a in todo: print(*job(a), flush=True)
    else:
        with Pool(nw, maxtasksperchild=1) as p:      # the generator's modules keep state: a fresh worker a job
            for r in p.imap_unordered(job, todo):
                print(*r, flush=True)
