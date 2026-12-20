"""Voxel figure from four sprite views, lit and shaded to look like them (prototype of the shader).
The figure turns by `a` degrees about the vertical (0 front, 90 faces screen right, 180 back,
-90 faces screen left); camera orthographic, k > 0 tilts it down (tops foreshortened by k)."""
import os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REF = os.path.join(HERE, 'ref', 'chibi-four-views.gif')
OUT = os.environ.get('OUT', '/tmp/voxel_man')
os.makedirs(OUT, exist_ok=True)

PAL = {'.': (160, 194, 84), 'O': (145, 88, 65), 'o': (181, 110, 75), 's': (224, 150, 105), 'm': (233, 168, 122),
       'n': (236, 175, 129), 'b': (246, 193, 146), 'l': (251, 208, 171), 'h': (255, 226, 200), 'w': (241, 230, 214),
       'e': (65, 47, 47)}
CH = list(PAL)
IDX = {c: i for i, c in enumerate(CH)}
RGB = np.array([PAL[c] for c in CH], np.uint8)
W, H = 20, 17
K = float(os.environ.get('K', '0'))   # tops foreshortened by K (the game's camera: 1)
G = 16 if K == 0 else 24   # voxel grid; heights from -YOFF
YOFF = 0 if K == 0 else 6
VIEWS = {0: (34, 48, 12), 90: (51, 32, 10), 180: (34, 16, 12), -90: (19, 32, 10)}
HEAD_Y = 5          # voxel rows from here up are the head
RAMP_HEAD = [IDX[c] for c in 'smblh']
RAMP_BODY = [IDX[c] for c in 'snb']
# Voxel materials: lit skin (head or body by height) or a flat colour.
LIT, FLAT_W, FLAT_E, FLAT_H, FLAT_O = 0, 1, 2, 3, 4
FLAT_IDX = {FLAT_W: IDX['w'], FLAT_E: IDX['e'], FLAT_H: IDX['h'], FLAT_O: IDX['o']}


def load_views(path):
    im = Image.open(path).convert('RGB').resize((80, 80), Image.NEAREST)
    back = {v: k for k, v in PAL.items()}
    out = {}
    for a, (x0, y0, w) in VIEWS.items():
        c = np.zeros((H, W), np.int8)
        for r in range(15):
            for u in range(w):
                c[r + 1, u + (W - w) // 2] = IDX[back[im.getpixel((x0 + u, y0 + r))]]
        out[a] = c
    return out


def neighbours_any(mask):
    n = np.zeros_like(mask)
    n[1:] |= mask[:-1]; n[:-1] |= mask[1:]; n[:, 1:] |= mask[:, :-1]; n[:, :-1] |= mask[:, 1:]
    return n


def neighbours_count(mask):
    n = np.zeros(mask.shape, int)
    n[1:] += mask[:-1]; n[:-1] += mask[1:]; n[:, 1:] += mask[:, :-1]; n[:, :-1] += mask[:, 1:]
    return n


def interior(c):
    """Figure pixels but the outer outline: an outline-coloured pixel beside the background, or
    beside two such pixels (the corner under an arm); the rest of the outline colour is drawn lines."""
    fig = c != 0
    line = (c == IDX['O']) | (c == IDX['o'])
    outer = line & neighbours_any(~fig)
    while True:
        more = outer | (line & (neighbours_count(outer) >= 2))
        if (more == outer).all():
            return fig & ~outer
        outer = more


def centres():
    g = np.indices((G, G, G)).astype(np.float32)
    return g[0] - G / 2 + 0.5, g[1] + 0.5 - YOFF, g[2] - G / 2 + 0.5


HEADV = None


def project(a, k=None):
    k = K if k is None else k
    """Pixel (column, row) of every voxel centre for turn a."""
    X, Y, Z = centres()
    ca, sa = np.cos(np.radians(a)), np.sin(np.radians(a))
    Xp = X * ca + Z * sa
    Zp = -X * sa + Z * ca
    return np.floor(Xp + W / 2).astype(int), np.floor(14.5 - (Y - k * Zp) + 0.5).astype(int)


def hull(views, p=2.0):
    occ = np.ones((G, G, G), bool)
    for a, c in views.items():
        inside = interior(c)
        i, j = project(a)
        ok = (i >= 0) & (i < W) & (j >= 0) & (j < H)
        keep = np.zeros_like(occ)
        keep[ok] = inside[j[ok], i[ok]]
        occ &= keep
    if p is None:
        return occ
    out = np.zeros_like(occ)
    for y in range(G):
        sl = occ[:, y, :]
        if not sl.any():
            continue
        lab = label2d(sl)
        for n in range(1, lab.max() + 1):
            xs, zs = np.nonzero(lab == n)
            x0, x1, z0, z1 = xs.min(), xs.max() + 1, zs.min(), zs.max() + 1
            xc, zc, rx, rz = (x0 + x1) / 2, (z0 + z1) / 2, (x1 - x0) / 2, (z1 - z0) / 2
            for x, z in zip(xs, zs):
                if abs((x + 0.5 - xc) / rx) ** p + abs((z + 0.5 - zc) / rz) ** p <= 1.0:
                    out[x, y, z] = True
    # Columns a view lost to the rounding get the voxel nearest the middle back.
    for a, c in views.items():
        inside = interior(c)
        img = render_hits(out, a)[0] >= 0
        for j, i in zip(*np.nonzero(inside & ~img)):
            i_, j_ = project(a)
            cand = np.argwhere(occ & (i_ == i) & (j_ == j))
            if len(cand) == 0:
                continue
            X, Y, Z = centres()
            best = min(cand, key=lambda v: X[tuple(v)] ** 2 + Z[tuple(v)] ** 2)
            out[tuple(best)] = True
    return out


def label2d(m):
    lab = np.zeros(m.shape, int)
    n = 0
    for s in zip(*np.nonzero(m)):
        if lab[s]:
            continue
        n += 1
        stack = [s]
        lab[s] = n
        while stack:
            x, z = stack.pop()
            for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                q = (x + dx, z + dz)
                if 0 <= q[0] < m.shape[0] and 0 <= q[1] < m.shape[1] and m[q] and not lab[q]:
                    lab[q] = n
                    stack.append(q)
    return lab


EPS = 1e-3   # the pixel centres are moved this much right, off the voxels' edges (Godot's camera too)
EPS_Y = float(os.environ.get('EPS_Y', '-1e-3'))   # and this much up (down if negative)


def render_hits(occ, a, k=None, faces=False):
    """The voxel each pixel centre sees first (flat index, -1 none) and its depth toward the camera: exact,
    each pixel's line against every voxel's cube (as the GPU rasterizes the cube faces)."""
    k = K if k is None else k
    ca, sa = np.cos(np.radians(a)), np.sin(np.radians(a))
    vox = np.argwhere(occ)
    X, Y, Z = centres()
    cx, cy, cz = X[occ], Y[occ], Z[occ]
    jj, ii = np.indices((H, W))
    px = (ii + 0.5 - W / 2 + EPS).reshape(-1)
    c = (14.5 - jj + EPS_Y).reshape(-1)
    # the line: Zp = t, Xp = px, Y = c + k t; in the figure's frame X = px ca - t sa, Z = px sa + t ca
    O = np.stack([px * ca, c, px * sa], -1)[:, None, :]          # pixels x 1 x 3
    D = np.array([-sa, k, ca])
    lo = np.stack([cx, cy, cz], -1)[None, :, :] - 0.5             # 1 x voxels x 3
    hi = lo + 1.0
    with np.errstate(divide='ignore', invalid='ignore'):
        inv = np.where(np.abs(D) > 1e-12, 1.0 / np.where(np.abs(D) > 1e-12, D, 1.0), np.inf)
        t1 = (lo - O) * inv
        t2 = (hi - O) * inv
    flatD = np.abs(D) <= 1e-12
    inside = ((O > lo) & (O < hi))                                 # a coordinate the line does not move in
    tmin = np.where(flatD, -np.inf, np.minimum(t1, t2))
    tmax = np.where(flatD, np.inf, np.maximum(t1, t2))
    ok_axes = np.where(flatD, inside, True).all(-1)
    enter = tmin.max(-1)
    leave = tmax.min(-1)
    hit = ok_axes & (enter < leave)
    depth = np.where(hit, leave, -np.inf)
    best = depth.argmax(1)
    any_ = hit.any(1)
    idx = np.ravel_multi_index(tuple(vox[best].T), occ.shape)
    flat = np.where(any_, idx, -1).reshape(H, W)
    dep = np.where(any_, depth.max(1), -99.0).reshape(H, W)
    if faces:
        # the face toward the camera is the voxel's top where the line leaves the cube through y's upper plane
        axis = tmax[np.arange(tmax.shape[0]), best].argmin(-1)
        top = (any_ & (axis == 1)).reshape(H, W)
        return flat, dep, top
    return flat, dep


def blur3(v, s):
    r = max(1, int(3 * s))
    k = np.exp(-0.5 * (np.arange(-r, r + 1) / s) ** 2)
    k /= k.sum()
    out = v.astype(np.float32)
    for ax in range(3):
        out = np.apply_along_axis(lambda m: np.convolve(np.pad(m, r), k, 'valid'), ax, out)
    return out


def normals(occ, s=1.2):
    d = blur3(occ, s)
    gx, gy, gz = np.gradient(d)
    n = -np.stack([gx, gy, gz], -1)
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
    return n.reshape(-1, 3)


def openness(occ, s=2.0):
    return (1.0 - blur3(occ, s)).reshape(-1)


def light_vec(az, el):
    """Light toward which faces turn bright, in the camera's frame (x right, y up, z to the camera)."""
    az, el = np.radians(az), np.radians(el)
    return np.array([np.sin(az) * np.cos(el), np.sin(el), np.cos(az) * np.cos(el)])


def shadows(occ, a, L, reach=10, nudge=0.6):
    """1 where the voxel's centre, nudged out along the light, is hidden from the light by the figure."""
    ca, sa = np.cos(np.radians(a)), np.sin(np.radians(a))
    Lm = np.array([L[0] * ca - L[2] * sa, L[1], L[0] * sa + L[2] * ca])   # camera frame -> figure frame
    X, Y, Z = [c.reshape(-1) for c in centres()]
    sh = np.zeros(X.size, bool)
    for t in np.arange(nudge + 0.5, reach, 0.5):
        xi = np.floor(X + Lm[0] * t + G / 2).astype(int)
        yi = np.floor(Y + Lm[1] * t + YOFF).astype(int)
        zi = np.floor(Z + Lm[2] * t + G / 2).astype(int)
        ok = (xi >= 0) & (xi < G) & (yi >= 0) & (yi < G) & (zi >= 0) & (zi < G)
        hit = np.zeros(X.size, bool)
        hit[ok] = occ[xi[ok], yi[ok], zi[ok]]
        sh |= hit
    return sh


def shift(m, dj, di):
    """m moved so that out[j, i] = m[j + dj, i + di] (False outside)."""
    out = np.zeros_like(m)
    H_, W_ = m.shape
    out[max(0, -dj):H_ - max(0, dj), max(0, -di):W_ - max(0, di)] = m[max(0, dj):H_ - max(0, -dj) if dj < 0 else H_, max(0, di):W_ - max(0, -di) if di < 0 else W_][:H_ - abs(dj), :W_ - abs(di)]
    return out


def clean(fig):
    """The silhouette without what a voxel's corner turned to the camera adds: lone pixels (fewer than two of
    four neighbours, one pass: the canvas shader of tools/voxel_man_view.gd does the same), and a nub of one or two pixels on a top (bottom) edge over (under) a row two pixels wider each way."""
    fig = fig & (neighbours_count(fig) >= 2)
    f = lambda dj, di: shift(fig, dj, di)
    nub = np.zeros_like(fig)
    for e in (-1, 1):   # a top edge (the row above empty), then a bottom one
        edge = fig & ~f(e, 0)
        wide = f(-e, 0) & f(-e, -2) & f(-e, 2)
        t = lambda dj, di: shift(edge, dj, di)
        first = edge & ~f(0, -1) & (~f(0, 1) | (t(0, 1) & ~f(0, 2)))
        second = edge & t(0, -1) & ~f(0, -2) & ~f(0, 1)
        nub |= (first | second) & wide
    return fig & ~nub


def shade(model, P, a, k=None, hits=None):
    """The picture (palette indices, 0 background) of the figure turned a, lit and outlined."""
    occ = model['occ']
    if hits is None or len(hits) < 3:
        hits = render_hits(occ, a, k, faces=True)
    flat, depth, top = hits
    ca, sa = np.cos(np.radians(a)), np.sin(np.radians(a))
    L = light_vec(P['az'], P['el'])
    Lm = np.array([L[0] * ca - L[2] * sa, L[1], L[0] * sa + L[2] * ca])
    v = model['nrm'] @ Lm + P['ao'] * (model['open'] - 0.5)
    # Facing the camera (k = 0: the figure frame's z turned toward it): rims darker.
    v = v + P.get('fc', 0.0) * (-model['nrm'][:, 0] * sa + model['nrm'][:, 2] * ca - 0.5)
    if P['sh'] > 0:
        v = v - P['sh'] * shadows(occ, a, L)
    fig = flat >= 0
    # A lone pixel sticking out of the silhouette (a voxel's corner when the figure turns) is left out.
    fig = clean(fig)
    f = np.where(fig, flat, 0)
    val = v[f]
    head = model['head'][f] if 'head' in model else HEADV[f]
    ih = np.searchsorted(np.sort(P['th_head']), val)
    ib = np.searchsorted(np.sort(P['th_body']), val)
    col = np.where(head, np.array(RAMP_HEAD)[ih], np.array(RAMP_BODY)[ib])
    mat = model['mat'][f]
    for m, ci in FLAT_IDX.items():
        # a flat colour on the voxel's sides only: its top shows the skin's light (an eye seen from above)
        col = np.where((mat == m) & ~top, ci, col)
    img = np.where(fig, col, 0).astype(np.int8)
    if P.get('neck', 0):
        # A drawn line where the body stands nearer the camera than the head right over it (under the jaw).
        hv = HEADV[f]
        up_head = np.zeros_like(fig); up_head[1:] = fig[:-1] & hv[:-1]
        near = np.zeros_like(fig); near[1:] = depth[1:] > depth[:-1] + 0.5
        img[fig & ~hv & up_head & near] = IDX['o']
    # Outline: background beside the figure (4 ways); O where a neighbour's voxel is of the dark class.
    cls = model['cls'][f]
    dark = fig & (cls == 1)
    ring = ~fig & neighbours_any(fig)
    img[ring] = IDX['o']
    img[ring & neighbours_any(dark)] = IDX['O']
    return img


def score(views, imgs, weighted=False):
    """Pixels where the render equals the sprite (of those either draws); weighted: eyes and lines count 3."""
    tot = ok = 0
    for a, c in views.items():
        m = (c != 0) | (imgs[a] != 0)
        w = np.where(np.isin(c, [IDX['w'], IDX['e'], IDX['O'], IDX['o']]), 3, 1) if weighted else 1
        tot += (m * w).sum()
        ok += ((m & (c == imgs[a])) * w).sum()
    return ok, tot


def to_rgb(img, scale=1):
    return Image.fromarray(RGB[img]).resize((W * scale, H * scale), Image.NEAREST)


HEADV = (centres()[1] >= 5 + 3 * K).reshape(-1)   # voxels of the head (its tone steps, its outline)
