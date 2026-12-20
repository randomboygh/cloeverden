"""The figure's shape as a few rounded parts (superellipsoids), voxelized and fitted to the views' silhouettes.
Rounded parts keep the turns between the four views round, where a visual hull of four views is a box.
Units are pixels = voxels; X right of the front view, Y up, Z toward the front camera; a pixel row of the
camera tilted K shows Y - K Z (lookdev.project)."""
import os
import sys
import json
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lookdev as L

# name: (centre x, y, z), (radius x, y, z), p (roundness across), q (roundness up), mirrored to -x
START = {
    'head': [(0.0, 8.75, 0.0), (4.0, 3.4, 4.0), 2.2, 2.2, False],
    'ear': [(4.2, 7.6, -0.5), (0.8, 1.0, 1.0), 2.0, 2.0, True],
    'torso': [(0.0, 2.6, 0.0), (2.6, 2.4, 3.0), 2.2, 2.6, False],
    'arm': [(3.6, 2.8, 0.0), (1.6, 1.6, 2.0), 2.0, 2.0, True],
    'leg': [(1.8, 0.5, 0.0), (1.2, 1.0, 2.0), 2.4, 2.4, True],
}
PARTS = list(START)
PART_ID = {n: i + 1 for i, n in enumerate(PARTS)}


def part_field(prm, X, Y, Z):
    (cx, cy, cz), (rx, ry, rz), p, q, _ = prm
    dx = np.abs(X - cx) / rx
    dz = np.abs(Z - cz) / rz
    dy = np.abs(Y - cy) / ry
    return (dx ** p + dz ** p) ** (q / p) + dy ** q


def voxelize(shape):
    """Occupancy and the part of every voxel (the part whose surface it is nearest inside)."""
    X, Y, Z = L.centres()
    best = np.full(X.shape, 9e9)
    part = np.zeros(X.shape, np.int8)
    for n, prm in shape.items():
        fields = [part_field(prm, X, Y, Z)]
        if prm[4]:
            q = list(prm); q[0] = (-prm[0][0], prm[0][1], prm[0][2])
            fields.append(part_field(q, X, Y, Z))
        for k, f in enumerate(fields):
            pid = PART_ID[n] if k == 0 else PART_ID[n] + 16   # +16: the mirrored copy (the figure's other side)
            inside = f <= 1.0
            # Inside several parts: the smallest part wins near its surface (an arm over the torso).
            take = inside & (f < best)
            best = np.where(take, f, best)
            part = np.where(take, pid, part)
    # A part's top or bottom layer of a few voxels is a cap that shows as a spike when the figure turns.
    for pid in (PART_ID['head'], PART_ID['torso']):
        sel = part == pid
        counts = sel.sum(axis=(0, 2))
        layers = np.nonzero(counts)[0]
        for y in (layers[0], layers[-1]):
            if counts[y] <= 4 and len(layers) > 2:
                part[:, y, :][sel[:, y, :]] = 0
    occ = part > 0
    return occ, part


def silhouette(occ, a, k=None):
    """Pixels a voxel covers (a pixel-centre ray passes through the voxel's cube), turn a."""
    k = L.K if k is None else k
    X, Y, Z = [c[occ] for c in L.centres()]
    ca, sa = np.cos(np.radians(a)), np.sin(np.radians(a))
    Xp = X * ca + Z * sa
    Zp = -X * sa + Z * ca
    img = np.zeros((L.H, L.W), bool)
    col = np.floor(Xp + L.W / 2).astype(int)
    # rows j whose centre value c = 14.5 - j lies within (y0 - k(zp + .5) - ..): the cube spans Y +-.5, Zp +-.5
    lo = (Y - 0.5) - k * (Zp + 0.5)
    hi = (Y + 0.5) - k * (Zp - 0.5)
    for j in range(L.H):
        c = 14.5 - j + L.EPS_Y
        hit = (lo < c) & (c < hi) & (col >= 0) & (col < L.W)
        img[j, col[hit]] = True
    return img


VIEW_WEIGHT = int(os.environ.get("VIEW_WEIGHT", "3"))
TURNS = (15, 30, 45, 60, 75, 105, 120, 135, 150, 165)


def sil_error(occ, views, interiors):
    """Pixels the figure misses, and twice those it covers beyond the sprite's (they move the outline); and
    between the views, the pixels the render leaves out as a voxel's corner turned to the camera (lookdev.clean)."""
    e = 0
    for a in views:
        s = L.clean(silhouette(occ, a))
        e += VIEW_WEIGHT * (int((interiors[a] & ~s).sum()) + 2 * int((s & ~interiors[a]).sum()))
    for a in TURNS:
        s = silhouette(occ, a)
        e += int((s & ~L.clean(s)).sum())
    return e


def flat_params(shape):
    out = []
    for n in PARTS:
        c, r, p, q, _ = shape[n]
        out += list(c) + list(r) + [p, q]
    return np.array(out, float)


# Bounds that keep the parts what they are (a round head, arms apart from a narrow torso, legs of some size):
# name: (low radii x y z, high radii x y z, highest p, q)
BOUNDS = {
    'head': ((3.5, 3.0, 3.5), (4.6, 4.2, 4.6), 2.6, 2.8, 2.0),
    'ear': ((0.5, 0.8, 0.8), (1.0, 1.4, 1.4), 2.4, 2.4),
    'torso': ((1.8, 1.8, 2.4), (2.4, 3.0, 3.4), 2.8, 3.0),
    'arm': ((1.2, 1.2, 1.4), (1.8, 2.2, 2.2), 2.6, 2.6),
    'leg': ((0.9, 0.8, 1.2), (1.6, 1.4, 2.6), 4.0, 4.0),
}


def unflat(v):
    shape, i = {}, 0
    for n in PARTS:
        lo, hi, pmax, qmax = BOUNDS[n][:4]
        qmin = BOUNDS[n][4] if len(BOUNDS[n]) > 4 else 1.6
        c = tuple(v[i:i + 3]) if START[n][4] else (0.0, v[i + 1], v[i + 2])
        shape[n] = [c, tuple(np.clip(v[i + 3:i + 6], lo, hi)), float(np.clip(v[i + 6], 1.6, pmax)),
                    float(np.clip(v[i + 7], qmin, qmax)), START[n][4]]
        i += 8
    return shape


def fit(views, rounds=6, seed=1, hops=40):
    interiors = {a: L.interior(c) for a, c in views.items()}
    rng = np.random.default_rng(seed)
    v, best = descend(flat_params(START), views, interiors, rounds)
    for h in range(hops):
        w = v + rng.normal(0, 0.35, v.size) * (rng.random(v.size) < 0.25)
        w = flat_params(unflat(w))
        w, e = descend(w, views, interiors, 3)
        if e <= best:
            v, best = w, e
        print('hop', h, 'silhouette pixels wrong', best, flush=True)
    return unflat(v), best


def descend(v, views, interiors, rounds):
    fixed = set()
    fixed = set()
    for n in PARTS:   # the head, torso stay on the middle of the figure
        if not START[n][4]:
            fixed.add(PARTS.index(n) * 8)
    best = sil_error(voxelize(unflat(v))[0], views, interiors)
    step = np.where(np.arange(v.size) % 8 >= 6, 0.4, 0.5)
    for r in range(rounds):
        improved = True
        while improved:
            improved = False
            for i in range(v.size):
                if i in fixed:
                    continue
                for d in (-1, 1):
                    w = v.copy(); w[i] += d * step[i]
                    w = flat_params(unflat(w))
                    if np.allclose(w, v):
                        continue
                    e = sil_error(voxelize(unflat(w))[0], views, interiors)
                    # ties go to the rounder shape: no change unless better
                    if e < best:
                        best, v, improved = e, w, True
        step *= 0.5
    return v, best


if __name__ == '__main__':
    views = L.load_views(L.REF)
    shape, err = fit(views, seed=int(os.environ.get("SEED", "1")), hops=int(os.environ.get("HOPS", "40")))
    print("total error", err)
    json.dump({n: [list(map(float, s[0])), list(map(float, s[1])), float(s[2]), float(s[3]), bool(s[4])] for n, s in shape.items()},
              open(L.OUT + '/shape.json', 'w'), indent=1)
    open(L.OUT + '/shape.json', 'a').write('\n')
    occ, part = voxelize(shape)
    np.savez(L.OUT + '/shape.npz', occ=occ, part=part)
    interiors = {a: L.interior(c) for a, c in views.items()}
    for a in views:
        s = silhouette(occ, a)
        print('view', a, 'wrong', int((s != interiors[a]).sum()))
        for j in range(L.H):
            print(''.join('#' if s[j, i] and interiors[a][j, i] else ('+' if s[j, i] else ('-' if interiors[a][j, i] else '.')) for i in range(L.W)))


def load(path=None):
    """The parts: OUT/shape.json if this fit wrote one, else the kept fit beside this file."""
    path = path or (L.OUT + '/shape.json' if os.path.exists(L.OUT + '/shape.json') else os.path.join(os.path.dirname(os.path.abspath(__file__)), 'shape.json'))
    d = json.load(open(path))
    return {n: [tuple(s[0]), tuple(s[1]), s[2], s[3], s[4]] for n, s in d.items()}


def part_normals(shape, part, eps=0.05):
    """Each voxel's normal: the gradient of its own part's field (the mirrored copy's for the other side)."""
    X, Y, Z = L.centres()
    nrm = np.zeros(X.shape + (3,))
    for n, prm in shape.items():
        for pid, mirror in ((PART_ID[n], False), (PART_ID[n] + 16, True)):
            sel = part == pid
            if not sel.any():
                continue
            q = list(prm)
            if mirror:
                q[0] = (-prm[0][0], prm[0][1], prm[0][2])
            x, y, z = X[sel], Y[sel], Z[sel]
            g = np.stack([part_field(q, x + eps, y, z) - part_field(q, x - eps, y, z),
                          part_field(q, x, y + eps, z) - part_field(q, x, y - eps, z),
                          part_field(q, x, y, z + eps) - part_field(q, x, y, z - eps)], -1)
            nrm[sel] = g / np.maximum(np.linalg.norm(g, axis=-1, keepdims=True), 1e-9)
    return nrm.reshape(-1, 3)
