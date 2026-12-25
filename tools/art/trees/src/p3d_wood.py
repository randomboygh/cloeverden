"""The wood of the pseudo-3D trees past a standing tree (the library's plan/design/trees-requirements.md, thread «Сделать
объёмными пни и рубку»), built for export_p3d.py, which writes it into each species' volume.yaml for the game
(src/client/world/tree_volumes.gd, shaders/tree_volume.gdshader):
  stump   a look's trunk as export_p3d.wood lays it (the same rings, faces round and bark) cut across at its stump's
          height (look.yaml `stumps[size].top`: the height the server lets a body stand on), its roots, and the cut's
          face; one a look (3 sizes x 2 variants: the game takes Growth.stump_look's size x 2 + Growth.variant_of);
  cut     the same face on every standing look (CUT_BIT): drawn only while the tree falls, the stump's top on what
          its chunk keeps of it until rebuilt, the trunk's bottom on the falling tree;
  pieces  logs23.Log and logs23.Fallen at the pictures' size (PIECE_S) in 3D as they are built (their 0.6 squash is
          only their drawing's); broken23's broken trunk rebuilt on the middle look's trunk and roots: cut higher
          (BROKEN h_k x the trunk's width) and aslant (its slope), the face torn (fresh_wood), BROKEN's splinters as
          thin tubes up from the high side's rim, a sprout of the species' leaf clumps on a short stem out of the low
          side (sprout23: away from the high splinter) or, a conifer's, a seedling of small fronds on the ground beside
          the foot (none for the dead tree). Each lies in its own frame: the origin its column's foot, +x its way
          (Growth.piece_dir at turn 0), z toward the camera.
A face is one quad over its disc in its plane (kind 5), its drawing in the species' codes under the bark map and the
maps (export_p3d.with_faces; its uv the texels there from the bark map's origin): a texel's red its role (0 none; 1..6
the wood's steps 0..5; 7 sapwood, lit by its facing; 8 the rim: in the outline's tone where its facing points on the
screen the way the face's normal does, else lit bark; 9 resin), green and blue its facing (the way from the tube's
axis there, in the tree's own frame) octahedral y up (as the lump maps' normals), the roles as logs23.wood_uv and
broken23.fresh_wood draw them with the sun's parts (their rim and sapwood) left to the shader.
Run through export_p3d.py (it calls stump, pieces and broken from the looks' processes)."""
import math, random
import numpy as np

KIND_FACE = 5
ROOT_BIT = 8                # a tube's bit: a root (it stays with the stump when the tree falls)
CUT_BIT = 1                 # a face's bit: a standing look's cut (drawn only while the tree falls)
SPROUT_BIT = 8              # a clump's bit: a sprout's (on no crown lump: lit by its own normal, the oak's rule)
PIECE_S = 0.68              # the pictured pieces' size (export_pieces.S, removed with them)
SPROUT_K = 0.03             # a sprout's clump's curvature (1/px): its leaves lit nearly by its own normal
SPROUT_CLUMPS = (3, 5)      # how many clumps a broadleaf's sprout has
SPROUT_STEM = (5.0, 0.8)    # its stem out of the trunk: px long, radius at the trunk
SEEDLING = dict(fronds=(4, 5), sc=(0.32, 0.42), lean=0.35, high=5.0, off=3.5)   # a conifer's seedling: fronds round
                            # its stem (and a leader), their scale, how far they droop, its height, px off the trunk
SPLINTER_SIDES = 4
SPIKE_THIN = 0.3            # a palm piece's fibres and stalks kept down to this radius (px; spikes: their outline's tone)
PIECE_TUBE_BITS = 4 + 32    # a piece's tubes: the dead tree's outline reaching its twigs (TWIG_OUTLINE_R), no darker rim
FALLEN_UP_MAX = 2.0         # a fallen trunk's limbs no higher than this x the trunk's radius over the ground (in 3D
                            # those standing up off it stood across it, user 2026-11-29)
FALLEN_ALONG_MIN = 0.5      # ... and none lying across it (cos of its angle to the trunk at least this)
FALLEN_PART_MIN = 0.3       # ... nor bent back across it (each third's, over the ground)
FALLEN_FOLD_MAX = 25.0      # ... and a main limb more off its way turned to this off the trunk's top (degrees, over the ground)
FALLEN_LIMB_MIN = 1.2       # its limbs this thick (radius px) at least: bark inside their outline, not all outline
WHORLED = ('spruce', 'fir', 'larch', 'pine')   # species whose limbs grow in whorls across the trunk (kept: a fishbone)
BELOW = -800.0              # a stump's or a piece's spheroid (px): far under it, so its shadow's casters only sink SINK

_rows = {}                  # export_p3d.wood's last tubes: their dense points and what they were laid with


def keep(tubes, **args):
    """export_p3d.wood keeps the tubes it laid (p3d_tubes.build_tubes) and how, for the stump of the same tree."""
    _rows.clear()
    _rows.update(args, tubes=tubes)


def unit(v):
    v = np.asarray(v, float)
    return v / max(float(np.linalg.norm(v)), 1e-9)


# ------------------------------------------------------------------ faces
def oct_code(v):
    """Unit vectors (n x 3) -> octahedral y up, as two bytes each ((f + 1) x 127.5; the shader's face_facing)."""
    v = np.asarray(v, float)
    v = v / np.maximum(np.abs(v).sum(1, keepdims=True), 1e-9)
    x, y, z = v[:, 0], v[:, 1], v[:, 2]
    fx = np.where(y >= 0, x, (1 - np.abs(z)) * np.where(x >= 0, 1.0, -1.0))
    fz = np.where(y >= 0, z, (1 - np.abs(x)) * np.where(z >= 0, 1.0, -1.0))
    return np.clip(np.round((np.stack([fx, fz], 1) + 1) * 127.5), 0, 255).astype(np.uint8)


def face_codes(rc, cb, w, qx, seed, key, how):
    """A face's drawing as codes (h x w x 4): a texel 1 px of its plane, across it along w (columns) and along q (rows,
    rc / cb each way: an oblique cut is an ellipse), its role and facing (see the top) at (fx, fy) = (x, y cb) of the
    cross-section, whose axes are w and qx. how: 'cut' (rings, pith, a check, resin: wood_uv), 'broken' (dark
    splintered: wood_uv broken), 'fresh' (a fresh break: fresh_wood)."""
    import logs23 as LG, broken23 as BR
    W = 2 * int(math.ceil(rc + 0.5))
    H = 2 * int(math.ceil(rc / cb + 0.5))
    X, Y = np.meshgrid(np.arange(W) + 0.5 - W / 2, np.arange(H) + 0.5 - H / 2)
    fx, fy = X, Y * cb
    ins = fx * fx + fy * fy <= rc * rc
    a, b = fx[ins], fy[ins]
    side = np.zeros(len(a), bool)
    if how == 'fresh':
        bark, wd = BR.fresh_wood(a, b, rc, seed, np.array([1.0, 0.0]), side, key)
    else:
        bark, wd = LG.wood_uv(a, b, rc, seed, key, np.array([1.0, 0.0]), side, broken=how == 'broken')
    e = rc - np.sqrt(a * a + b * b)
    role = np.where(wd == 9, 9, 1 + np.clip(wd, 0, 5))
    role[(bark < 0) & (wd != 9) & (e < (2.0 if rc >= 3 or how == 'fresh' else 1.5))] = 7
    role[bark >= 0] = 8
    out = np.zeros((H, W, 4), np.uint8)
    out[..., 0][ins] = role
    fac = a[:, None] * np.asarray(w)[None, :] + b[:, None] * np.asarray(qx)[None, :]
    out[..., 1:3][ins] = oct_code(fac + 1e-6)
    out[..., 3][ins] = 255
    return out


def face(c, out_n, nc, rr, seed, key, how, bits=0):
    """The face of a tube's end at c (px, the tree's frame) whose outward way is out_n, cut by the plane of normal nc
    through c: {quad: 4 corners [x, y, z, nx, ny, nz, u, v] (uv the texels of its drawing), r, bits, codes}."""
    out_n, nc = unit(out_n), unit(nc)
    cb = max(0.2, float(nc @ out_n))
    w = np.cross(out_n, nc)
    if np.linalg.norm(w) < 1e-3:
        w = np.cross(nc, [0.0, 1.0, 0.0]) if abs(nc[1]) < 0.9 else np.array([1.0, 0.0, 0.0])
    w = unit(w)
    q = unit(np.cross(nc, w))
    qx = unit(q - (q @ out_n) * out_n)
    codes = face_codes(rr, cb, w, qx, seed, key, how)
    H, W = codes.shape[:2]
    quad = []
    for u, v in ((0, 0), (W, 0), (W, H), (0, H)):
        p = np.asarray(c, float) + (u - W / 2) * w + (v - H / 2) * q
        quad.append([*p, *nc, float(u), float(v)])
    return dict(quad=quad, r=float(rr), bits=bits, codes=codes)


# ------------------------------------------------------------------ tubes
def tube_cut(pts, rs, sides, along0=0.0, flag=0, wide=False, start=None, end=None):
    """export_p3d.tube_quads, the corners of its first ring moved along the tube onto the plane `start` and of its
    last onto `end` (each (point, normal) or None): a cut across or aslant, its face lying on the plane."""
    import export_p3d as X
    quads = X.tube_quads(pts, rs, sides, along0=along0, flag=flag, wide=wide)
    pts = np.asarray(pts, float)
    n = len(pts)
    for plane, ring, corners, T in ((start, 0, (0, 3), unit(pts[1] - pts[0])),
                                    (end, n - 2, (1, 2), unit(pts[-1] - pts[-2]))):
        if plane is None:
            continue
        c0, nc = np.asarray(plane[0], float), unit(plane[1])
        den = float(T @ nc)
        if abs(den) < 0.05:
            continue
        for j in range(sides):
            for i in corners:
                cn = quads[ring * sides + j][i]
                p = np.array(cn[:3])
                t = float((c0 - p) @ nc) / den
                cn[0:3] = list(p + T * t)
                cn[7] += t
    return quads


def clip_up(C, r, v, y):
    """A tube's dense points (C, radii, bark along) up to height y, the last one exactly there."""
    i = int(np.argmax(C[:, 1] >= y)) if (C[:, 1] >= y).any() else len(C)
    if i == 0 or i >= len(C):
        return C[:i], r[:i], v[:i]
    f = (y - C[i - 1, 1]) / max(C[i, 1] - C[i - 1, 1], 1e-9)
    return (np.vstack([C[:i], C[i - 1] + f * (C[i] - C[i - 1])]), np.r_[r[:i], r[i - 1] + f * (r[i] - r[i - 1])],
            np.r_[v[:i], v[i - 1] + f * (v[i] - v[i - 1])])


def _laid(k, tb, C, r, v, fit, min_r, flag, wide, end=None):
    """One of export_p3d.wood's tubes laid as it lays them, its dense points C, r, v (cut: the end plane)."""
    import export_p3d as X
    idx = X.rings_fit(C, r) if fit else X.rings(C, r, *X.RING_STEP[tb.kind])
    idx = idx[r[idx] >= (X.TUBE_MIN_R if min_r is None else min_r)]
    if len(idx) < 2:
        return []
    if end is not None and idx[-1] != len(C) - 1:
        return []
    along0 = float(v[idx[0]]) + random.Random(int(tb.seed) * 7919 + k).randrange(X.BARK_ROWS)
    return tube_cut(C[idx], r[idx], X.sides_of(float(r[idx].max()), tb.kind), along0=along0, flag=flag, wide=wide,
                    end=end)


def stump(key, cut, how='cut', slope=None):
    """The stump of the tree export_p3d.wood laid last (keep): its trunk up to height `cut` (px over the foot; slope:
    (rise a px, the way it rises: a broken top aslant), its roots, the face there. {tubes, face, cut, reach, top}."""
    import render16 as G
    a = _rows
    tubes, face_ = [], None
    for k, tb in enumerate(a['tubes']):
        if tb.kind not in ('trunk', 'root'):
            continue
        C = tb.C - np.array([G.BX, 0.0, 0.0])
        flag = (1 if a.get('relief') and tb.kind == 'trunk' else 0) + int(a.get('flag', 0)) \
            + (ROOT_BIT if tb.kind == 'root' else 0)
        if tb.kind == 'root':
            tubes += _laid(k, tb, C, tb.r, tb.v, a.get('fit'), a.get('min_r'), flag, a.get('wide'))
            continue
        Cc, rc, vc = clip_up(C, tb.r, tb.v, cut)
        top = Cc[-1]
        nc = np.array([0.0, 1.0, 0.0]) if slope is None else unit([-slope[0] * slope[1][0], 1.0, -slope[0] * slope[1][1]])
        if slope is not None:
            # the plane through the axis at `cut`: the trunk goes on to the plane's highest point over its rim
            Cc, rc, vc = clip_up(C, tb.r, tb.v, cut + slope[0] * float(rc[-1]) + 1.0)
        tubes += _laid(k, tb, Cc, rc, vc, a.get('fit'), a.get('min_r'), flag, a.get('wide'), end=(top, nc))
        T = unit(Cc[-1] - Cc[-2])
        face_ = face(top, T, nc, float(np.interp(cut, C[:, 1], tb.r)), int(tb.seed) * 3 + 6, key, how)
    P = np.array([c[:3] for q in tubes for c in q])
    return dict(tubes=tubes, face=face_, cut=cut, reach=[BELOW, 0.1, 0.1],
                box=[float(np.hypot(P[:, 0], P[:, 2]).max()), float(P[:, 1].min()), float(P[:, 1].max())])


# ------------------------------------------------------------------ pieces lying in the woods
def piece_tubes(sc, key, flag=0, wide=False, palm=None):
    """A logs23 scene's tubes (Log, Fallen) in 3D as they are built: their dense points as logs23.Scene._points
    samples them (the rounded start cap0; its wobble left to the bark map), rings as export_p3d's (the first the trunk,
    the rest limbs), their cut and broken ends faces on their planes. palm: a palm's (export_p3d.palm_pieces: the
    trunk's scales round (n, phase) and the map's rows along (pv px a row of scales, rows), its bits; the rest, its
    fibres and stalks, spikes in the outline's tone down to SPIKE_THIN). (tubes, faces)"""
    import export_p3d as X
    tubes, faces = [], []
    for j, tb in enumerate(sc.tubes):
        t, C, T, l = tb.samples()
        r = tb.r(t)
        if tb.cap0 > 0:
            x = (l - l[0]) / tb.cap0
            r = r * np.where(x < 1, 0.5 + 0.5 * np.sqrt(np.clip(x, 0, 1)), 1.0)
        kind = 'trunk' if j == 0 else 'limb'
        idx = X.rings(C, r, *X.RING_STEP[kind])
        idx = idx[r[idx] >= (SPIKE_THIN if palm and j else X.TUBE_MIN_R)]
        if len(idx) < 2:
            continue
        ends = [None, None]
        for e, (end, i_, nc) in enumerate(((tb.end0, 0, tb.cut0), (tb.end1, -1, tb.cut1))):
            if end not in ('cut', 'broken') or idx[i_] != (0 if i_ == 0 else len(C) - 1):
                continue
            out_n = T[i_] * (1 if i_ == -1 else -1)
            nc_ = out_n if nc is None else unit(nc)
            ends[e] = (C[i_].copy(), nc_)
            faces.append(face(C[i_], out_n, nc_, float(r[i_]), tb.seed * 3 + e + 5, key,
                              'cut' if end == 'cut' else 'broken'))
        along0 = float(l[idx[0]]) + random.Random(int(tb.seed) * 7919 + j).randrange(X.BARK_ROWS)
        qs = tube_cut(C[idx], r[idx], X.sides_of(float(r[idx].max()), kind), along0=along0, flag=flag,
                      wide=wide, start=ends[0], end=ends[1])
        if palm and j == 0:
            qs = [[c[:6] + [c[6] * palm['n'] + palm['phase'], c[7] / palm['pv'] * palm['rows'], c[8],
                            c[9] + palm['bit']] for c in q] for q in qs]
        elif palm:
            qs = [[c[:8] + [max(c[8], palm['spike_r']), c[9] + palm['bit'] + palm['spike']] for c in q] for q in qs]
        tubes += qs
    return tubes, faces


def pieces(key):
    """The log and the fallen trunk of `key` (logs23 at PIECE_S): {kind: {tubes, faces, cards, reach, box}}."""
    import logs23 as LG, export_p3d as X
    out = {}
    # a pale bark's marks on them too (a tube's flag 1), or they are bare white strips
    bits = PIECE_TUBE_BITS + (1 if key in X.PALE else 0)
    for kind, cls in (('log', LG.Log), ('fallen', LG.Fallen)):
        # a fallen trunk's limbs that would stand up off it lie down (in 3D they stuck up across it, user 2026-11-29)
        # and a broadleaf's lying across it are left out (a conifer's whorls lie both ways along it, a fishbone)
        kw = {}
        if kind == 'fallen':
            kw = {'up_max': FALLEN_UP_MAX, 'along_min': None if key in WHORLED else FALLEN_ALONG_MIN, 'part_min': FALLEN_PART_MIN, 'fold_max': None if key in WHORLED else FALLEN_FOLD_MAX,
                  'limb_min': FALLEN_LIMB_MIN}
        p = cls(key, PIECE_S, **kw)
        # outlined down to the limbs' tips in the bark's tone, as the dead tree (tube bit 4, its wide twigs)
        tubes, faces = piece_tubes(p.sc, key, flag=bits, wide=True)
        out[kind] = dict(tubes=tubes, faces=faces, cards=[], reach=[BELOW, 0.1, 0.1], box=_box(tubes, faces))
    return out


def _box(tubes, faces, cards=()):
    P = np.array([c[:3] for q in tubes for c in q] + [c[:3] for f in faces for c in f['quad']]
                 + [c[:3] for c in cards])
    return [float(np.hypot(P[:, 0], P[:, 2]).max()) + 2.0, float(P[:, 1].min()), float(P[:, 1].max()) + 2.0]


def broken(key, kind, frond=None):
    """The broken trunk on the tree export_p3d.wood laid last (the middle look's): its stump cut at BROKEN's height
    aslant, the face torn, splinters up from the high side, a sprout (kind 'clumps': a broadleaf's or the oak's,
    'fronds': a conifer's seedling, None: none). {tubes, faces, cards, reach, box}"""
    import broken23 as BR
    import export_p3d as X
    P = BR.BROKEN
    rng = random.Random(sum(ord(c) * (i + 1) for i, c in enumerate(key)) * 5 + 1)
    trunk = [tb for tb in _rows['tubes'] if tb.kind == 'trunk'][0]
    r0 = float(np.interp(0.0, trunk.C[:, 1], trunk.r))
    hb = max(P['h_min'], int(round(P['h_k'] * 2 * r0)))
    side = rng.choice((-1, 1))
    sl = rng.uniform(*P['slope'])
    st = stump(key, float(hb), how='fresh', slope=(sl, (side, 0.0)))
    tubes, faces = list(st['tubes']), [st['face']]
    c = np.array(st['face']['quad'][0][:3])
    c = np.mean([q[:3] for q in st['face']['quad']], axis=0)
    rc = st['face']['r']
    # the splinters: the high side's wall (wide, at its rim) and two thinner, as BROKEN draws them
    for k in range(P['spikes']):
        if k == 0:
            wk = max(2.5, 2 * rc * rng.uniform(*P['main_w']))
            uk = side * (rc - wk / 2 + 0.5)
            hk = rc * rng.uniform(*P['spike_h']) * 1.15
        elif k < P['spikes'] - 1:
            uk = side * rc * rng.uniform(0.0, 0.5)
            hk = rc * rng.uniform(*P['spike_h']) * 0.7
            wk = rng.uniform(*P['spike_w'])
        else:
            uk = -side * rc * rng.uniform(0.2, 0.6)
            hk = rc * rng.uniform(*P['spike_h']) * 0.45
            wk = rng.uniform(*P['spike_w'])
        zk = -math.sqrt(max(0.0, (rc - wk / 3) ** 2 - uk * uk)) * rng.uniform(0.3, 0.9)
        y0 = c[1] + sl * side * uk - 1.0
        base = np.array([c[0] + uk, y0, c[2] + zk])
        tip = base + np.array([rng.uniform(-0.5, 0.5), hk + 1.0, rng.uniform(-0.5, 0.5)])
        n = max(2, int(math.ceil(hk / 2.0)) + 1)
        pts = np.array([base + (tip - base) * i / (n - 1) for i in range(n)])
        rs = np.array([max(0.35, wk / 2 * (1 - i / (n - 1)) ** 0.8) for i in range(n)])
        tubes += X.tube_quads(pts, rs, SPLINTER_SIDES, along0=rng.randrange(X.BARK_ROWS))
    cards = []
    low = -side
    if kind == 'clumps':
        # a short stem out of the low side, its clumps round its end (sprout23: away from the high splinter)
        a = rng.uniform(-0.6, 0.6)
        out = np.array([low * math.cos(a), 0.0, math.sin(a)])
        y = hb * rng.uniform(0.35, 0.55)
        p0 = np.array([out[0] * (rc - 1.0), y, out[2] * (rc - 1.0)])
        p1 = p0 + out * SPROUT_STEM[0] + np.array([0.0, SPROUT_STEM[0] * 0.6, 0.0])
        tubes += X.tube_quads(np.array([p0, (p0 + p1) / 2, p1]), np.array([SPROUT_STEM[1], 0.6, 0.45]), 3,
                              along0=rng.randrange(X.BARK_ROWS))
        n = rng.randint(*SPROUT_CLUMPS)
        for i in range(n):
            g = rng.uniform(0, math.tau)
            d = np.array([math.cos(g) * 3.0, rng.uniform(-1.0, 2.5), math.sin(g) * 3.0])
            nv = unit(d + out * 2.0 + np.array([0.0, 1.5, 0.0]))
            cards.append(['clump', *(p1 + d), *nv, rng.randrange(8), SPROUT_K])
    elif kind == 'bunches':
        # the willow's: a short stem out of the low side, small bunches of its own hanging from its end and its
        # middle (export_p3d.WILLOW_SMALL: a capped one atop, a strand under the middle), lit by the way out
        import export_p3d as X
        a = rng.uniform(-0.6, 0.6)
        out = np.array([low * math.cos(a), 0.0, math.sin(a)])
        y = hb * rng.uniform(0.35, 0.55)
        p0 = np.array([out[0] * (rc - 1.0), y, out[2] * (rc - 1.0)])
        p1 = p0 + out * SPROUT_STEM[0] + np.array([0.0, SPROUT_STEM[0] * 0.6, 0.0])
        tubes += X.tube_quads(np.array([p0, (p0 + p1) / 2, p1]), np.array([SPROUT_STEM[1], 0.6, 0.45]), 3,
                              along0=rng.randrange(X.BARK_ROWS))
        for at, (ln, cap) in ((p1 + np.array([0.0, 0.8, 0.0]), (14, True)), ((p0 + p1) / 2, (14, False))):
            j = X.willow_small(ln, rng.choice((0, 1, 2, 3)), rng.random() < 0.5, cap)
            nv = unit(out * 2.0 + np.array([0.0, 1.0, 0.0]))
            cards.append([*at, *nv, j, 0.0])
    elif kind == 'fronds':
        # a seedling on the ground beside the foot, on the low side: a leader and a ring of small fronds
        a = rng.uniform(-0.8, 0.8)
        out = np.array([low * math.cos(a), 0.0, math.sin(a)])
        f = SEEDLING
        root = out * (r0 + f['off'])
        tubes += X.tube_quads(np.array([root - [0, 1.0, 0], root + [0, f['high'], 0]]), np.array([0.6, 0.4]), 3,
                              along0=rng.randrange(X.BARK_ROWS))
        cards.append(['frond', *(root + [0, f['high'] - 1.0, 0]), 0.0, 1.0, 0.0, rng.uniform(*f['sc']) * 0.8, 1, 0, 0.9])
        n = rng.randint(*f['fronds'])
        g0 = rng.uniform(0, math.tau)
        for i in range(n):
            g = g0 + math.tau * i / n + rng.uniform(-0.3, 0.3)
            h = f['high'] * rng.uniform(0.25, 0.75)
            dv = unit([math.cos(g), -f['lean'] * rng.uniform(0.6, 1.2), math.sin(g)])
            cards.append(['frond', *(root + [0, h, 0]), *dv, rng.uniform(*f['sc']), 0, 0, 0.5])
    return dict(tubes=tubes, faces=faces, cards=cards, reach=[BELOW, 0.1, 0.1],
                box=_box(tubes, faces, [c_[0:3] if kind == 'bunches' else c_[1:4] for c_ in cards]))


def card_vertices(cards, tex, corners, frond_corners):
    """A piece's sprout as the game's mesh takes its cards (export_p3d.vertices: a clump of SPROUT_BIT, lit by its own
    normal with its curvature; a frond as the spruce's)."""
    pos, nrm, uv, cu = [], [], [], []
    rng = random.Random(len(cards) * 31 + 7)
    for c in cards:
        if c[0] == 'clump':
            _, x, y, z, nx, ny, nz, m, k = c
            r = rng.random()
            for u in corners:
                pos.append((x / tex, y / tex, z / tex)); nrm.append((nx, ny, nz)); uv.append(u)
                cu.append((0 + 8 * (m + SPROUT_BIT), k, r, y / tex))
        else:
            _, x, y, z, dx, dy, dz, sc, top, deep, a = c
            for u in frond_corners:
                pos.append((x / tex, y / tex, z / tex)); nrm.append((dx, dy, dz)); uv.append(u)
                cu.append((1 + 8 * (top + 2 * deep), sc, a, y / tex))
    return pos, nrm, uv, cu
