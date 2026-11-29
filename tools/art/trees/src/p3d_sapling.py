"""Step 5 of the pseudo-3D trees (library planning/trees-pseudo-3d/plan.md, «Шаг 5»), the saplings' mockup round: a
sapling (Plants kind sapling, 2 stages: the sprout and the shoot) drawn in 3D by its species' own parts. The tree's
recipe does not reach down to it: a clump of leaves is wider than a whole sapling, and a cone of fronds at a tiny size
is a shapeless lump (tried: the spruce at s 0.005-0.06, fronds x 0.35-1). So:
  broadleaf  a stem (and on the shoot two twigs) as tubes with the species' bark (p3d_tubes, game_wood: the game's
             wood), its leaves one by one, cut from its leaf style's modules (the oak's render7.MODS, module123's
             styles; a dots leaf is a sprig: the dots within SPRIG_R of one), each a card at its own place in the
             volume facing the camera, the drawing fixed per leaf and mirrored in a view where the leaf's way turns to
             the other side of the screen; lit by the oak's rule (p3d_broadleaf.crown_tree) by a small body round the
             leaves: lin of its normal . sun, a leaf's own random, the side of the leaf, the heart;
  conifers   to do: a stem, a leader frond, a whorl of short fronds.
Run from tools/art/trees/src:
  python3 <this> <out dir> [workers] [name,name,...]     -> <out>/<name>.npz (img_n, crown_n, ox, oy)
Jobs: s<stage>_<key>_<v>_NN (stage 0 the sprout, 1 the shoot; v the variant; NN the camera round the sapling in steps
of 7.5 degrees, the sun staying put in the world). Nothing is written into the repository."""
import sys, os, math, random
import numpy as np
sys.path.insert(0, '.')
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from multiprocessing import Pool

BROADLEAF = ('oak', 'linden', 'birch', 'poplar', 'maple', 'red_maple', 'apple', 'cherry', 'bird_cherry', 'rowan',
             'acacia', 'ceiba', 'mangrove')
# a stage: the stem's height and radii (px; the bottom, the top), its twigs (height on the stem as a part, way round
# in degrees from the variant's, length px), its leaves: (on: -1 the stem's top, 0.. a twig's end, or a height on the
# stem as a part 'h'; way round the stem in degrees; rise: the way's height over the ground as a part)
STAGES = {
    0: dict(h=9.0, r=(0.7, 0.45), twigs=[], leaves=[(-1, 0.0, 1.6), ('h', 0.62, 20.0, 0.35), ('h', 0.62, 200.0, 0.35)]),
    1: dict(h=15.0, r=(0.85, 0.5), twigs=[(0.5, 40.0, 5.0), (0.72, 190.0, 4.5)],
            leaves=[(-1, 0.0, 1.6), (-1, 120.0, 0.6), (0, 0.0, 0.5), (0, 70.0, 0.9), (1, 0.0, 0.5), (1, 280.0, 0.9),
                    ('h', 0.34, 300.0, 0.3)]),
}
SPRIG_R = 3.5          # a dots leaf: the dots within this (px) of one
W, H, OX, OY = 72, 72, 36, 58
JD, JTS, SIDE, DH, HEART_ADD = 0.05, (-0.25, 0.0, 0.0, 0.25), 0.5, 0.75, 0.5     # crown_tree's leaf light


def unit(v):
    v = np.asarray(v, float); n = np.linalg.norm(v)
    return v / n if n > 1e-9 else v


def leaves_of(style):
    """The style's whole leaves (a dots style's sprigs) as drawings: mask, roles, the module and its leaf indices,
    the middle and the way the leaf points on the screen (radians, y down)."""
    import render7 as R, module123 as MM, module_maple  # noqa: F401
    mods = R.MODS if style == '122' else MM.modules(style)
    out = []
    for m in mods[:4]:                       # the 4 layouts (the other 4 their mirrors)
        lf = m['leaf']
        ks = [int(k) for k in np.unique(lf[lf >= 0])]
        mid = {k: np.argwhere(lf == k).mean(0)[::-1] for k in ks}
        for k in ks:
            if style == 'dots':
                group = [j for j in ks if np.linalg.norm(mid[j] - mid[k]) <= SPRIG_R]
                if len(group) < 4: continue
            else:
                if not m['top'][k] or (lf == k).sum() < 12: continue
                group = [k]
            mask = np.isin(lf, group)
            ys, xs = np.nonzero(mask)
            c = np.array([xs.mean(), ys.mean()])
            ang = math.atan2(c[1] - mid[k][1], c[0] - mid[k][0]) if style == 'dots' else m['ang'][k]
            out.append(dict(m=m, ks=group, ys=ys, xs=xs, c=c, ang=ang))
    return out


def species(key):
    """The generator's tree of the species at the thin size: its ramp, its bark, colour()."""
    import export_pr1 as E, feet25 as F
    F.install()
    return E.build(key, 0.42, 0, lower=False)


def sapling(o):
    import p3d_tubes as PT, p3d_broadleaf as B, p3d_ball as PB, module123 as MM, module5 as M, module_maple
    key, st, v = o['tree'], STAGES[o['stage']], o.get('v', 0)
    deg = float(o.get('deg', 0)); a = math.radians(deg); ca, sa = math.cos(a), math.sin(a)
    t = species(key)
    style = B.leaf_style(key)
    rng = random.Random(1009 * v + 7 * o['stage'] + sum(map(ord, key)))
    turn0 = rng.uniform(0, 360)
    # the stem: a gentle lean, its foot in the ground
    lean = rng.uniform(0.6, 1.4); la = math.radians(rng.uniform(0, 360))
    ts = np.linspace(0, 1, 24)
    stem = np.stack([lean * ts ** 2 * math.cos(la), -2.0 + (st['h'] + 2.0) * ts, lean * ts ** 2 * math.sin(la)], 1)
    rs = st['r'][0] + (st['r'][1] - st['r'][0]) * ts
    tubes = [PT.Tube(stem, rs, 'limb', 3 + v)]
    def on_stem(f):
        return stem[int(round((2.0 + f * st['h']) / (st['h'] + 2.0) * (len(stem) - 1)))]
    ends = []
    for j, (f, way, ln) in enumerate(st['twigs']):
        b = math.radians(turn0 + way); u = unit([math.cos(b), 0.75, math.sin(b)])
        p0 = on_stem(f); tw = np.array([p0 + u * ln * q + np.array([0, -0.6 * q * q, 0]) for q in np.linspace(0, 1, 8)])
        tubes.append(PT.Tube(tw, np.linspace(st['r'][1], 0.42, 8), 'limb', 11 + j))
        ends.append((tw[-1], unit(tw[-1] - tw[-3])))
    # the leaves: a middle and a way each (tree frame)
    lv = []
    for spec in st['leaves']:
        if spec[0] == 'h':
            _, f, way, rise = spec; A = on_stem(f); b = math.radians(turn0 + way)
            u = unit([math.cos(b), rise, math.sin(b)])
        elif spec[0] == -1:
            _, way, rise = spec; A = stem[-1]; b = math.radians(turn0 + way)
            u = unit([0.35 * math.cos(b), rise, 0.35 * math.sin(b)])
        else:
            j, way, rise = spec; A, d0 = ends[j]; b = math.atan2(d0[2], d0[0]) + math.radians(way - 35.0)
            u = unit([math.cos(b), rise, math.sin(b)])
        lv.append((A + u * 3.0, u))
    cb = np.mean([p for p, _ in lv], 0)
    rad = np.maximum(np.max(np.abs([p - cb for p, _ in lv]), 0) + 2.0, 3.0)
    def body_normal(q):
        return unit((q - cb) / rad ** 2)
    L = B.sun_world(o)                                  # the sun in the view; Lt in the tree's frame
    Lt = np.array([ca * L[0] + sa * L[2], L[1], -sa * L[0] + ca * L[2]])
    light2 = np.array([L[0], L[2] - L[1]]); light2 /= np.linalg.norm(light2)
    def view(p):
        return np.array([ca * p[0] - sa * p[2], p[1], sa * p[0] + ca * p[2]])
    def scr(p):
        q = view(p); return OX + q[0], OY + q[2] - q[1]
    pool = leaves_of(style)
    cards = []
    for i, (p, u) in enumerate(lv):
        u0 = np.array([u[0], u[2] - u[1]])              # its way on the screen at turn 0 (y down)
        th0 = math.atan2(u0[1], u0[0])
        def miss(d, flip):
            ang = math.pi - d['ang'] if flip else d['ang']
            return abs((ang - th0 + math.pi) % (2 * math.pi) - math.pi)
        best = sorted([(miss(d, fl), j, fl) for j, d in enumerate(pool) for fl in (False, True)])[:3]
        _, j, flip0 = best[rng.randrange(len(best))]
        d = pool[j]
        uv = view(u); flip = flip0
        if abs(u0[0]) > 0.2 and abs(uv[0]) > 0.2 and (uv[0] > 0) != (u0[0] > 0):
            flip = not flip0                             # the way turned to the other side of the screen
        sx, sy = scr(p)
        xs = (d['c'][0] - d['xs']) if flip else (d['xs'] - d['c'][0])
        X = np.round(sx + xs).astype(int); Y = np.round(sy + d['ys'] - d['c'][1]).astype(int)
        lr = random.Random(97 * i + v)
        dm = float(body_normal(p) @ Lt)
        m = d['m']; role = m['role'][d['ys'], d['xs']]; lfk = m['leaf'][d['ys'], d['xs']]
        tone = np.zeros(len(X))
        l2 = np.array([-light2[0], light2[1]]) if flip else light2
        for k in d['ks']:
            mm = lfk == k
            b = PB.lin(dm + lr.uniform(-JD, JD)) + lr.choice(JTS) + B.DL.get(key, 0.0)
            if 'style' in m:
                f = MM.facing(m, k, l2)
            else:
                f = math.cos(m['ang'][k]) * l2[0] + math.sin(m['ang'][k]) * l2[1]
                if m['top'][k]: f = max(f, 0.5)
            b += SIDE * (1 if f > 0.2 else (0 if f > -0.5 else -1))
            b = round(b * 4) / 4.0
            rl = role[mm]
            if 'style' in m:
                bp = (rl == MM.BODY) | (rl == MM.HEART); heart = rl == MM.HEART
            else:
                bp = rl == M.BODY; heart = bp & (m['depth'][d['ys'], d['xs']][mm] >= 1)
            tk = np.where(bp, b, b - 1.0)
            if m.get('style') == 'maple':
                tk = np.where(rl == MM.OUT, tk - module_maple.OUT_EXTRA, tk)
            if dm > DH:
                tk = np.where(heart, min(6.0, b + HEART_ADD), tk)
            tone[mm] = tk
        q = view(p)
        g = p - Lt * (p[1] / max(Lt[1], 1e-3))           # its shadow's middle on the ground
        gx, gy = scr(g)
        cards.append((q[1] + q[2], X, Y, np.clip(tone, 1.0, len(t.ramp) - 1), int(round(gx - sx)), int(round(gy - sy))))
    front = np.full((H, W), -1e18)
    for nr, X, Y, *_ in cards:
        ok = (X >= 0) & (X < W) & (Y >= 0) & (Y < H)
        np.maximum.at(front, (Y[ok], X[ok]), nr + 2.0)
    tv, layers, wnear, tid = PT.wood_render(tubes, deg, 0.0, OX, OY, H, W, L, None, front)
    gsh = PT.ground_shadow_tubes(tv, L, OX, OY, H, W)
    for nr, X, Y, c, dx, dy in cards:
        ok = (X + dx >= 0) & (X + dx < W) & (Y + dy >= 0) & (Y + dy < H)
        gsh[Y[ok] + dy, X[ok] + dx] = True
    step = B.game_wood(layers, wnear, tid, L)
    img = np.zeros((H, W, 3), np.uint8); img[:] = PT.KEY_G
    img[gsh] = PT.KEY_S
    near = np.full((H, W), -1e18)
    wm = step >= 0
    img[wm] = PT.bark_colour(t.bark, step[wm]); near[wm] = wnear[wm]
    leaf = np.zeros((H, W), bool)
    for nr, X, Y, c, dx, dy in sorted(cards, key=lambda q: q[0]):
        ok = (X >= 0) & (X < W) & (Y >= 0) & (Y < H)
        ok &= nr + 2.0 >= near[np.clip(Y, 0, H - 1), np.clip(X, 0, W - 1)]
        img[Y[ok], X[ok]] = t.colour(c[ok]); near[Y[ok], X[ok]] = nr; leaf[Y[ok], X[ok]] = True
    return dict(img=img, crown=leaf, ox=OX, oy=OY)


def job(a):
    out, name, o = a
    path = os.path.join(out, name + '.npz')
    if os.path.exists(path): return name, 0.0
    import time
    t0 = time.time()
    r = sapling(o)
    np.savez_compressed(path, img_n=r['img'], crown_n=r['crown'], ox=r['ox'], oy=r['oy'])
    return name, round(time.time() - t0, 1)


def jobs():
    J = {}
    for key in BROADLEAF:
        for stage in STAGES:
            for v in (0, 1):
                for i in range(48):
                    J['s%d_%s_%d_%02d' % (stage, key, v, i)] = dict(tree=key, stage=stage, v=v, deg=7.5 * i, sun=0.40,
                                                                    world_sun=True)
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
