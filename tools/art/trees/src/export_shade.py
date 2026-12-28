"""The trees' shadows drawn cheaper (the sun's shadow map: tree_volume.gdshader's CASTER copy, TreeVolumes.build): each
look of a volume.yaml (export_p3d.py, export_bush.py) gets a lighter copy of its mesh that only casts the shadow:
  - its dark core (kind 2 or 3) laid again coarser: each of its pieces (a lump's ball, a conifer's tiers, the willow's
    bell; its corners welded, a piece = what they join) a star round its middle, a ray out of it every way of a grid
    (STAR_AROUND x STAR_UP, fewer for a piece of fewer quads) as far as the piece reaches that way (its farthest hit),
    a way it does not reach (a hole: its quads inside another lump left out) as near as the piece reaches anywhere;
    corners on the rays widened by STAR_WIDEN so its flat sides hold the round body (the caster sinks all of it to its
    spheroid's far side along the light: only its outline seen from the sun counts);
  - its cards (clumps, fronds, bunches, a palm's leaves) as they are: the shadow's leafy edge;
  - its wood without the tubes wholly inside the core's pieces (each corner INSIDE x as far as the star reaches there):
    the core's shadow covers theirs while the crown is whole (the game casts the whole wood once leaves fall).
Written into each look as shade_quads, shade_cards (its crown's: cards, then the coarse core), shade_pos, shade_nrm,
shade_uv, shade_custom (the look's arrays' format); a look gaining nothing gets none (its own mesh casts).
Run from the repo root:  python3 tools/art/trees/src/export_shade.py [key,...]  (all trees and bushes by default;
export_p3d.py and export_bush.py rewrite volume.yaml without them: run this after them)."""
import sys, os, re, base64
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import where

STAR_AROUND = 8
STAR_UP = 5
CONE_UP = 10
STAR_WIDEN = 1.0 / np.cos(np.pi / STAR_AROUND)
CROWD = 4
CROWD_WIDEN = 1.2
INSIDE = 0.9
KIND_CORE = (2, 3)
KIND_TUBE = 4
FIELDS = ('pos', 'nrm', 'uv', 'custom')
SHADE = ('shade_quads', 'shade_own', 'shade_core') + tuple('shade_' + f for f in FIELDS)


def dec(s, w):
    return np.frombuffer(base64.b64decode(s), dtype='<f4').reshape(-1, w).copy()


def enc(a):
    return base64.b64encode(np.ascontiguousarray(a, dtype='<f4').tobytes()).decode()


def pieces(pos, quads):
    """The core's quads (corner index lists) grouped by the welded corners they share."""
    key = np.round(pos / 1e-3).astype(np.int64)
    _, weld = np.unique(key, axis=0, return_inverse=True)
    weld = weld.reshape(-1)
    parent = list(range(weld.max() + 1))

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a
    for q in quads:
        ids = [weld[q * 4 + j] for j in range(4)]
        for b in ids[1:]:
            ra, rb = find(ids[0]), find(b)
            if ra != rb:
                parent[rb] = ra
    out = {}
    for q in quads:
        out.setdefault(find(weld[q * 4]), []).append(q)
    return list(out.values())


def ways(nu, nv):
    """A grid of ways round a middle: nv + 1 rows from straight down to straight up, nu + 1 columns round (the last
    the first again)."""
    th = np.linspace(0.0, np.pi, nv + 1)
    ph = np.linspace(0.0, 2.0 * np.pi, nu + 1)
    t, p = np.meshgrid(th, ph, indexing='ij')
    return np.stack([np.sin(t) * np.cos(p), -np.cos(t), np.sin(t) * np.sin(p)], axis=-1)


def reach(mid, d, tri):
    """How far from `mid` each way of `d` (n, 3) meets triangles `tri` (m, 3, 3), the farthest hit; nan for none."""
    a, b, c = tri[:, 0], tri[:, 1], tri[:, 2]
    e1, e2 = b - a, c - a
    out = np.full(len(d), np.nan)
    for i, w in enumerate(d):
        h = np.cross(w, e2)
        det = np.einsum('ij,ij->i', e1, h)
        ok = np.abs(det) > 1e-9
        inv = np.where(ok, 1.0 / np.where(ok, det, 1.0), 0.0)
        s = mid - a
        u = np.einsum('ij,ij->i', s, h) * inv
        q = np.cross(s, e1)
        v = (q @ w) * inv
        t = np.einsum('ij,ij->i', e2, q) * inv
        hit = ok & (u >= -1e-4) & (v >= -1e-4) & (u + v <= 1.0001) & (t > 0.0)
        if hit.any():
            out[i] = t[hit].max()
    return out


CONE = np.cos(np.radians(30.0))


def star(pts, many, cone=False, crowd=False):
    """A star round the middle of points `pts` (n, 3): a grid of ways (fewer for `many` false), each as far as the
    points reach that way (the farthest one's projection among those within CONE of it), a way none reaches as near
    as the star reaches anywhere; None for too few points. One of a `crowd` of lumps (more than CROWD in a crown) is an
    octahedron: they cover each other, the cards round them give the edge."""
    if len(pts) < 4:
        return None
    mid = (pts.min(0) + pts.max(0)) * 0.5
    nu, nv = (STAR_AROUND, CONE_UP if cone else STAR_UP) if many else ((4, 2) if crowd else (6, 4))
    d = ways(nu, nv)
    v = pts - mid
    n = np.linalg.norm(v, axis=1)
    u = v / np.maximum(n, 1e-6)[:, None]
    cos = d.reshape(-1, 3) @ u.T
    proj = np.where(cos >= CONE, cos * n[None, :], np.nan)
    with np.errstate(all='ignore'):
        r = np.nanmax(np.where(np.isnan(proj), -np.inf, proj), axis=1)
    r = np.where(np.isfinite(r) & (r > 0), r, np.nan).reshape(nv + 1, nu + 1)
    if np.isnan(r).all():
        return None
    r = np.where(np.isnan(r), np.nanmin(r), r)
    r[0, :] = r[0].max()
    r[-1, :] = r[-1].max()
    r[:, -1] = r[:, 0]
    return mid, d, r * (CROWD_WIDEN if crowd and not many else STAR_WIDEN)


def inside(p, stars):
    """Whether point `p` lies inside one of the stars (INSIDE x as far as it reaches the nearest way there)."""
    for mid, d, r in stars:
        v = p - mid
        n = np.linalg.norm(v)
        if n < 1e-6:
            return True
        w = v / n
        cos = np.einsum('ijk,k->ij', d, w)
        i, j = np.unravel_index(np.argmax(cos), cos.shape)
        # The star's sides cut corners between its ways: the nearest four's least.
        near = r[max(i - 1, 0):i + 2, max(j - 1, 0):j + 2].min()
        if n < INSIDE * near / STAR_WIDEN:
            return True
    return False


def crown_points(pos, nrm, cu, q, frond):
    """Where card `q` of a crown lies (its kind's way, export_p3d.py's format) as far as the star reaches: a clump's
    middle, a frond from its root halfway to its tip (frond: the header's, its length in 3D px x its scale), a bunch's
    anchor, a palm leaf's or a core's corners. What reaches past it (a clump's leaves, a frond's outer half, a hanging
    bunch) casts its own cards' shadow: the leafy edge, a cone's tiers."""
    k = int(round(cu[q * 4, 0])) % 8
    bits = int(round(cu[q * 4, 0])) >> 3
    p = pos[q * 4]
    if k == 0:
        return [p]
    if k == 1 and frond is not None:
        sc = cu[q * 4, 1]
        if bits & 4:
            sc = (int(round(sc)) & 255) / 64.0
        w = nrm[q * 4] / max(np.linalg.norm(nrm[q * 4]), 1e-6)
        return [p + w * (frond[11] * sc / 16.0) * t for t in (0.25, 0.5)]
    if k == 6:
        return [p]
    return list(pos[q * 4:q * 4 + 4])


HEAD = {}


def shade(lk):
    """The shade arrays of look dictionary `lk` (its fields decoded), or None when it gains nothing."""
    pos, nrm, uv, cu = (dec(lk[f], w) for f, w in zip(FIELDS, (3, 3, 2, 4)))
    quads = len(pos) // 4
    kinds = np.round(cu[::4, 0]).astype(int) % 8
    wood_from = quads - int(lk['tubes'])
    core = [q for q in range(wood_from) if kinds[q] in KIND_CORE]
    # A palm's leaves fan out with the sky between them: its crown keeps its own shadow (its heart too), as does a
    # crown with no core (the pine's tufts), only its wood laid coarser.
    if (kinds[:wood_from] == 7).any():
        core = []
    # The crown's own quads the shadow keeps from its first: its cards (a look's first `cards`), or all of it.
    own = int(lk['cards']) if core else wood_from
    cards = list(range(own))
    if core and np.isin(kinds[:own], KIND_CORE).any():
        raise ValueError('a look whose cards are not first: %s' % lk.get('size'))
    groups = pieces(pos, core) if core else []
    pts = [list(pos[np.concatenate([np.arange(q * 4, q * 4 + 4) for q in g])]) for g in groups]
    mids = np.array([np.mean(p, axis=0) for p in pts]).reshape(-1, 3)
    # A cone's core has its tiers' notches (the tiers' shape x 0.7): the star takes them from it alone, the fronds
    # past it cast the tiers' toothed edge.
    cone = bool(core) and (kinds[core] == 3).all()
    for q in cards if groups and not cone else []:
        for p in crown_points(pos, nrm, cu, q, HEAD.get('frond')):
            pts[int(np.argmin(np.linalg.norm(mids - p, axis=1)))].append(p)
    stars = []
    new = {f: [] for f in FIELDS}
    for g, pp in zip(groups, pts):
        s = star(np.array(pp), len(g) >= 64, cone, len(groups) > CROWD)
        if cone and s is not None:
            # A cone's tiers lie far from its middle up and down: a way's farthest hit on the core itself (the points
            # within CONE of a way reach out past the tiers' notches).
            mid, d, _ = s
            tri = []
            for q in g:
                c = pos[q * 4:q * 4 + 4]
                tri += [[c[0], c[1], c[2]], [c[0], c[2], c[3]]]
            r = reach(mid, d.reshape(-1, 3), np.array(tri)).reshape(d.shape[:2])
            if not np.isnan(r).all():
                r = np.where(np.isnan(r), np.nanmin(r), r)
                r[:, -1] = r[:, 0]
                s = (mid, d, r * STAR_WIDEN)
        if s is None:
            continue
        stars.append(s)
        mid, d, r = s
        word = cu[g[0] * 4, 0]
        nv, nu = r.shape[0] - 1, r.shape[1] - 1
        for i in range(nv):
            for j in range(nu):
                for (a, b) in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                    p = mid + d[a, b] * r[a, b]
                    new['pos'].append(p)
                    new['nrm'].append(d[a, b])
                    new['uv'].append((0.0, 0.0))
                    new['custom'].append((word, 0.0, 0.0, p[1]))
    keep = [q for q in range(wood_from, quads)
            if kinds[q] != KIND_TUBE or not (all(inside(pos[q * 4 + j], stars) for j in range(4))
                                             or (cu[q * 4:q * 4 + 4, 3] < UNDER).all())]
    wood = coarse_wood(pos, nrm, uv, cu, [q for q in keep if kinds[q] == KIND_TUBE])
    faces = [q for q in keep if kinds[q] != KIND_TUBE]
    fidx = np.concatenate([np.arange(q * 4, q * 4 + 4) for q in faces]) if faces else np.zeros(0, int)
    out = {}
    for n, (f, a) in enumerate(zip(FIELDS, (pos, nrm, uv, cu))):
        out[f] = np.concatenate([np.array(new[f], dtype=np.float32).reshape(-1, a.shape[1]),
                                 wood[n].reshape(-1, a.shape[1]), a[fidx]])
    made = len(out['pos']) // 4
    if own + made >= quads:
        return None
    return own, len(new['pos']) // 4, made, out


UNDER = -0.05


def same(a, b):
    return np.abs(a - b).max() < 1e-4


def segments(pos, quads):
    """A tube's quads (export_p3d.tube_quads: a ring's `sides` quads in a row, each one's corners (i, j), (i + 1, j),
    (i + 1, j + 1), (i, j + 1)) as runs: [first quad, sides] for each stretch between two rings, a run's next quad
    starting where its last one ended; stretches of one tube chained: [[run, ...], ...]."""
    runs = []
    k = 0
    while k < len(quads):
        a = quads[k]
        n = 1
        while k + n < len(quads) and same(pos[quads[k + n - 1] * 4 + 3], pos[quads[k + n] * 4]) \
                and not same(pos[quads[k + n - 1] * 4 + 3], pos[a * 4]):
            n += 1
        closed = same(pos[quads[k + n - 1] * 4 + 3], pos[a * 4])
        runs.append((quads[k:k + n], closed))
        k += n
    tubes = []
    for r in runs:
        if tubes and r[1] and tubes[-1][-1][1] and len(tubes[-1][-1][0]) == len(r[0]) \
                and same(pos[tubes[-1][-1][0][0] * 4 + 1], pos[r[0][0] * 4]):
            tubes[-1].append(r)
        else:
            tubes.append([r])
    return tubes


def coarse_wood(pos, nrm, uv, cu, quads):
    """The tubes' quads laid coarser for the shadow (each its corners' own numbers): a tube of 6 sides or more with
    half as many, its corners as much farther from its middle line as keeps its mean width (a convex shape's: its
    perimeter / pi), and every two stretches of a tube one, from the first's first ring to the second's second (the
    middle ring left out)."""
    out = [[], [], [], []]
    arrays = (pos, nrm, uv, cu)

    def corner(q, c, mid=None, k=1.0):
        for n, a in enumerate(arrays):
            v = a[q * 4 + c].copy()
            if n == 0 and mid is not None:
                v = mid + (v - mid) * k
            out[n].append(v)
        if mid is not None:
            out[3][-1][3] += out[0][-1][1] - pos[q * 4 + c][1]
    for tube in segments(pos, quads):
        for r in tube:
            if not r[1]:
                for q in r[0]:
                    for c in range(4):
                        corner(q, c)
        rings = [r[0] for r in tube if r[1]]
        if not rings:
            continue
        sides = len(rings[0])
        step = 2 if sides >= 6 else 1
        k = (sides * np.sin(np.pi / sides)) / ((sides // step) * np.sin(np.pi * step / sides))
        for i in range(0, len(rings), 2):
            a = rings[i]
            b = rings[min(i + 1, len(rings) - 1)]
            lo = np.mean([pos[q * 4] for q in a], axis=0)
            hi = np.mean([pos[q * 4 + 1] for q in b], axis=0)
            for j in range(0, sides, step):
                last = (j + step - 1) % sides
                corner(a[j], 0, lo, k)
                corner(b[j], 1, hi, k)
                corner(b[last], 2, hi, k)
                corner(a[last], 3, lo, k)
    return [np.array(o, dtype=np.float32) for o in out]


LOOK = re.compile(r'^  - ')
FIELD = re.compile(r'^    ([a-z_]+): (.*)$')


def run(path):
    lines = open(path).read().split('\n')
    HEAD.clear()
    for ln in lines:
        m = re.match(r'^(frond|bunches): \[(.*)\]$', ln)
        if m:
            HEAD[m.group(1)] = [float(x) for x in m.group(2).split(',')]
    out = []
    block = []
    was = now = 0

    def flush():
        nonlocal was, now
        if not block:
            return
        f = {}
        for ln in block:
            m = FIELD.match(ln) or re.match(r'^  - ([a-z_]+): (.*)$', ln)
            if m:
                f[m.group(1)] = m.group(2).strip('"')
        kept = [ln for ln in block if not any(ln.startswith('    %s: ' % k) for k in SHADE)]
        res = shade(f) if all(k in f for k in FIELDS + ('tubes',)) else None
        if 'quads' in f:
            was += int(f['quads'])
            now += res[0] + res[2] if res else int(f['quads'])
        out.extend(kept)
        if res:
            own, core, made, arr = res
            out.append('    shade_own: %d' % own)
            out.append('    shade_core: %d' % core)
            out.append('    shade_quads: %d' % made)
            for k in FIELDS:
                out.append('    shade_%s: "%s"' % (k, enc(arr[k])))
        block.clear()
    for ln in lines:
        if LOOK.match(ln):
            flush()
            block.append(ln)
        elif block and ln.startswith('    '):
            block.append(ln)
        else:
            flush()
            out.append(ln)
    flush()
    open(path, 'w').write('\n'.join(out))
    return was, now


def main():
    keys = sys.argv[1].split(',') if len(sys.argv) > 1 else None
    for _, path in where.volumes(keys):
        was, now = run(path)
        print('%s: %d -> %d quads cast (%d%%)' % (path, was, now, round(100 * now / max(was, 1))))


if __name__ == '__main__':
    main()
