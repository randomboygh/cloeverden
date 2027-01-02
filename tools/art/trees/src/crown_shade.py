"""The 3D trees' crowns' baked shade (ambient occlusion): how little of the sky reaches each card of a crown through
the rest of it, written into volume.yaml as a look's `ao`: a byte a crown corner (0 open to the sky .. LEVELS - 1),
base64. The game packs it into the leaf word (TreeVolumes.ranked, AO_UNIT) and tree_volume.gdshader darkens the
drawing by it, nothing is reckoned while playing.
The crown is laid into a grid of how thick its leaves stand (a clump a ball of its size, a frond a line of them, a
bunch hanging down, a palm's leaf and the core along their quads); from each card's outer side DIRS rays go to the sky,
the more of them the more upward and the more along the card's outward way, and what the leaves let through is summed.
Run from the repo root after order_crowns.py: python3 tools/art/trees/src/crown_shade.py [key,...]
Run again it changes nothing."""
import sys, os, re, base64
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import where
import order_crowns as oc

LEVELS = 16
TEXELS = 16.0
DIRS = 96
CELL = 0.25          # the grid, world units
STEP = 0.25
START = 0.5          # how far out of a card its rays begin: its own leaves do not shade it
FAR = 9.0
THICK = 0.55         # how much a grid cell full of leaves takes of a ray over a world unit
SPAN = 0.62          # the least range of light (a share of the open's) the levels are spread over
NOT_LEAVES = 16 | 32


def rays():
    i = np.arange(DIRS) + 0.5
    y = 1.0 - 1.35 * i / DIRS      # down to a little under the horizon
    r = np.sqrt(1.0 - y * y)
    a = i * np.pi * (3.0 - np.sqrt(5.0))
    return np.stack([r * np.cos(a), y, r * np.sin(a)], 1)


def shade(f, frond):
    """The `ao` bytes of look `f` (a level a crown corner), None for no crown."""
    if not all(k in f for k in oc.FIELDS + ('quads', 'tubes')):
        return None
    pos, nrm, _, cu = (oc.dec(f[k], w) for k, w in zip(oc.FIELDS, oc.WIDTHS))
    n = int(f['quads']) - int(f['tubes'])
    if n <= 0:
        return None
    P = pos[:n * 4].reshape(n, 4, 3)
    N = nrm[:n * 4].reshape(n, 4, 3)
    N = N / np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-6)
    C = cu[:n * 4].reshape(n, 4, 4)
    UV = oc.dec(f['uv'], 2)[:n * 4].reshape(n, 4, 2)
    word = np.round(C[:, 0, 0]).astype(int)
    kind, bits = word % 8, word // 8
    leaves = ~((kind == 0) & ((bits & NOT_LEAVES) > 0) & (bits < 256))
    if ((kind == 0) & (bits >= 256)).any() or not leaves.any():
        return None                # a sapling's leaves one by one: nothing to shade
    blobs = []                     # x, y, z, radius
    at = P.copy()                  # where each corner's light is taken
    out = N.copy()
    for q in range(n):
        k = kind[q]
        if not leaves[q]:
            continue
        if k == 0:
            blobs.append((*P[q, 0], 0.62))
        elif k == 1:
            pine = bits[q] & 4
            sc = (int(round(C[q, 0, 1])) & 255) / 64.0 if pine else C[q, 0, 1]
            ln = frond[11] * sc / TEXELS
            tip = P[q, 0] + N[q, 0] * ln
            for s in np.linspace(0.1, 1.0, 5):
                blobs.append((*(P[q, 0] + N[q, 0] * ln * s), 0.3 * sc if sc < 1 else 0.3))
            for j in range(4):
                at[q, j] = P[q, 0] + (tip - P[q, 0]) * (0.15 if UV[q, j, 0] < 0.5 else 0.95)
                h = N[q, 0] * (1, 0, 1)
                out[q, j] = h * 0.5 + (0, 0.8, 0)
        elif k == 6:
            for s in np.linspace(0.0, 1.4, 5):
                blobs.append((P[q, 0, 0], P[q, 0, 1] - s, P[q, 0, 2], 0.4))
            for j in range(4):
                at[q, j] = P[q, 0] - (0, 0.1 if UV[q, j, 1] < 0.5 else 1.5, 0)
        elif k == 7:
            m = P[q].mean(0)
            blobs.append((*m, 0.25))
            out[q] = (0, 1, 0)
        else:
            blobs.append((*P[q].mean(0), 0.3))
    blobs = np.array(blobs)
    lo = blobs[:, :3].min(0) - 1.0
    size = np.ceil((blobs[:, :3].max(0) + 1.0 - lo) / CELL).astype(int)
    grid = np.zeros(size, np.float32)
    ax = [lo[i] + (np.arange(size[i]) + 0.5) * CELL for i in range(3)]
    for x, y, z, r in blobs:
        s = [slice(*np.searchsorted(ax[i], (v - r - CELL, v + r + CELL))) for i, v in enumerate((x, y, z))]
        d = np.sqrt((ax[0][s[0]][:, None, None] - x) ** 2 + (ax[1][s[1]][None, :, None] - y) ** 2
                    + (ax[2][s[2]][None, None, :] - z) ** 2)
        g = grid[s[0], s[1], s[2]]
        np.maximum(g, np.clip((r - d) / CELL + 0.5, 0, 1), out=g)
    D = rays()
    S = at.reshape(-1, 3)
    O = out.reshape(-1, 3)
    O = O / np.maximum(np.linalg.norm(O, axis=1, keepdims=True), 1e-6)
    w = np.maximum(D[:, 1] + 0.35, 0)[None] * (0.25 + np.maximum(O @ D.T, 0))
    dark = np.zeros((len(S), DIRS), np.float32)
    for t in np.arange(START, FAR, STEP):
        i = np.floor((S[:, None] + D[None] * t - lo) / CELL).astype(int)
        ok = ((i >= 0) & (i < size)).all(2)
        i = np.where(ok[..., None], i, 0)
        dark += np.where(ok, grid[i[..., 0], i[..., 1], i[..., 2]], 0)
    # The light against that of a card facing straight up in the open.
    full = (np.maximum(D[:, 1] + 0.35, 0) * (0.25 + np.maximum(D[:, 1], 0))).sum()
    v = (w * np.exp(-dark * STEP * THICK * 2.2)).sum(1) / full
    real = np.repeat(leaves & (kind != 2) & (kind != 3), 4)
    top = np.quantile(v[real], 0.9)
    low = min(np.quantile(v[real], 0.03), top - SPAN * top)
    a = np.clip((top - v) / (top - low), 0, 1).reshape(n, 4)
    a[~leaves] = 0
    for q in range(n):
        if kind[q] == 0 or kind[q] == 7:
            a[q] = a[q].mean()
    return np.round(a * (LEVELS - 1)).astype(np.uint8).reshape(-1)


def run(path):
    lines = open(path).read().split('\n')
    frond = None
    for ln in lines:
        if ln.startswith('frond: ['):
            frond = [float(x) for x in ln[8:-1].split(',')]
    out, block, all_a = [], [], []
    part = ''              # the list the looks belong to (looks, young, sapling, stumps)

    def flush():
        if not block:
            return
        f = {}
        for ln in block:
            m = oc.FIELD.match(ln) or re.match(r'^  - ([a-z_]+): (.*)$', ln)
            if m:
                f[m.group(1)] = m.group(2).strip('"')
        # A sapling's sprout and shoot (stages 0, 1) are a few leaves one by one; its small trees have crowns.
        small = part == 'sapling' and int(f.get('stage', 0)) >= 2
        a = shade(f, frond) if part in ('looks', 'young') or small else None
        for ln in block:
            if ln.startswith('    ao: '):
                continue
            out.append(ln)
            if a is not None and ln.startswith('    custom: '):
                out.append('    ao: "%s"' % base64.b64encode(a.tobytes()).decode())
                all_a.append(a)
        block.clear()
    for ln in lines:
        if oc.LOOK.match(ln):
            flush()
            block.append(ln)
        elif block and ln.startswith('    '):
            block.append(ln)
        else:
            flush()
            m = re.match(r'^([a-z]+):', ln)
            part = m.group(1) if m else part
            out.append(ln)
    flush()
    open(path, 'w').write('\n'.join(out))
    return np.concatenate(all_a) if all_a else np.zeros(1)


def main():
    keys = sys.argv[1].split(',') if len(sys.argv) > 1 else None
    for _, path in where.volumes(keys):
        if '/bush' in path:
            continue
        a = run(path)
        print(path, 'levels', np.bincount(a.astype(int), minlength=LEVELS))


if __name__ == '__main__':
    main()
