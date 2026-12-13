"""The 3D trees' crowns laid out to cost less on a GPU (tree_volume.gdshader; SHADERS-3B, the library's
plan/optimization_audit.md, queue row 5): each look of a volume.yaml (export_p3d.py, export_bush.py) gets
  - its crown's cards (its first `cards` quads: clumps, fronds, bunches, a palm's leaves) in the order of their places'
    height, the highest first, its core (kind 2 or 3) after them as it was. A crown is seen from above whatever the
    camera's turn, so the cards drawn first mostly stand in front of those drawn after, and a GPU that tests depth
    before the fragment (the phones' Mali, a PC's) throws the hidden pixels of the later ones away unshaded: an oak's
    crown worked 4.3 card fragments a pixel through the depth test in the export's order (about as many as in no
    order), 3.0 in this one (tools: a rasterizer of the cards, 2026-12-13). The picture stays the same: a crown's cards
    are opaque and stand apart in depth.
  - each leaf clump's card (kind 0) cut to its module's drawing: the box of the module's texels with a leaf or a disc
    (alpha & 48: the shader throws the rest away), with CAP_MARGIN rows over them for a dry crown's cap of snow; a
    sapling's leaf the box of its module and of its mirror (the shader swaps them by the leaf's side), a bush's clump
    of its module and, one with berries, of its berried copy (BUSH_BERRIES further). The card's UV are the box's
    corners over MODULE (the shader's corner = UV x MODULE), so the card covers what the shader would keep and no
    more: the same pixels, a quarter to nine tenths fewer fragments to throw away. The game's shadow casters take
    the cards whole again (TreeVolumes._whole_cards): a caster's corners each sink by their own place.
Run from the repo root after export_p3d.py and export_bush.py (which write volume.yaml without it):
    python3 tools/art/trees/src/order_crowns.py [key,...]       (all trees and bushes by default)
Run again it changes nothing; view_trees_test checks every look is so (_test_crowns_ordered)."""
import sys, re, glob, base64
import numpy as np

FIELDS = ('pos', 'nrm', 'uv', 'custom')
WIDTHS = (3, 3, 2, 4)
KIND_CLUMP = 0
KIND_CORE = (2, 3)
# A clump's bits (CUSTOM0.x = kind + 8 x bits; tree_volume.gdshader): a sapling's leaf or a bush's clump from LEAF_BIT
# (its row of modules x LEAF_BIT + its place), a ball of snow, a cushion of snow, a broken trunk's cushion.
LEAF_BIT = 256
NOT_LEAVES = 16 | 32 | 64
# A bush's clump with berries (BERRY_BIT, export_bush.py) shows its module's berried copy, this many further, while
# they are ripe (tree_volume.gdshader's BUSH_BERRIES).
BERRY_BIT = 128
BUSH_BERRIES = 16
# How many rows a dry crown's cap of snow may stand over its clump's leaves (tree_volume.gdshader: the cap's top is
# `floor(dep x CAP_LIFT + 0.35)` over them, dep at most 1.2 x 0.36 x the module's width: 4).
CAP_MARGIN = 4
LOOK = re.compile(r'^  - ')
FIELD = re.compile(r'^    ([a-z_]+): (.*)$')
HEAD = re.compile(r'^(codes|modules): \[(.*)\]$')


def dec(s, w):
    return np.frombuffer(base64.b64decode(s), dtype='<f4').reshape(-1, w).copy()


def enc(a):
    return base64.b64encode(np.ascontiguousarray(a, dtype='<f4').tobytes()).decode()


class Modules:
    """The leaf modules of a volume.yaml (its `codes` picture, its `modules`: x, y, MODULE, its middle's x and y, how
    many): each one's box."""

    def __init__(self, codes, modules):
        w, h = int(codes[0]), int(codes[1])
        self.img = np.frombuffer(base64.b64decode(codes[2]), dtype=np.uint8).reshape(h, w, 4)
        self.x, self.y, self.size, self.count = int(modules[0]), int(modules[1]), int(modules[2]), int(modules[5])
        self.cache = {}

    def box(self, m):
        """Module m's leaves' box [x0, y0, x1, y1) in its own pixels, None for one with none or past the modules."""
        if m not in self.cache:
            x0 = self.x + (m % 8) * self.size
            y0 = self.y + (m // 8) * self.size
            h, w = self.img.shape[:2]
            out = None
            if 0 <= m < self.count and x0 + self.size <= w and y0 + self.size <= h:
                ys, xs = np.nonzero(self.img[y0:y0 + self.size, x0:x0 + self.size, 3] & 48)
                if len(xs):
                    out = [int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1]
            self.cache[m] = out
        return self.cache[m]

    def card(self, bits, bush):
        """The box a clump of `bits` is cut to (its modules' boxes joined), None to leave it whole."""
        if bits & NOT_LEAVES and bits < LEAF_BIT:
            return None
        if bits < LEAF_BIT:
            ms = [bits % 8]
        elif bush:
            m = 8 * (bits // LEAF_BIT - 1) + bits % 8
            ms = [m, m + BUSH_BERRIES] if bits & BERRY_BIT else [m]
        else:
            m = 8 * (bits // LEAF_BIT) + bits % 8
            ms = [m, m ^ 4]
        boxes = [b for b in (self.box(m) for m in ms) if b is not None]
        if not boxes or self.box(ms[0]) is None:
            return None
        b = [min(x[0] for x in boxes), min(x[1] for x in boxes), max(x[2] for x in boxes), max(x[3] for x in boxes)]
        if bits < LEAF_BIT:
            b[1] = max(b[1] - CAP_MARGIN, 0)
        return b


def order(f, mods, bush):
    """Look `f` (its fields as volume.yaml has them) laid out as the top says; its new fields, or None for no crown."""
    if not all(k in f for k in FIELDS + ('quads', 'tubes')):
        return None
    pos, nrm, uv, cu = (dec(f[k], w) for k, w in zip(FIELDS, WIDTHS))
    quads = int(f['quads'])
    crown = quads - int(f['tubes'])
    if crown <= 0 or len(pos) != quads * 4:
        return None
    words = np.round(cu[::4, 0]).astype(np.int64)
    kinds = words % 8
    bits = words // 8
    core = np.isin(kinds[:crown], KIND_CORE)
    cards = int((~core).sum())
    if core[:cards].any():
        raise ValueError('a look whose cards are not first (size %s)' % f.get('size'))
    height = pos[:crown * 4, 1].reshape(-1, 4).mean(axis=1)
    new = np.concatenate([np.argsort(-height[:cards], kind='stable'), np.arange(cards, quads)])
    idx = (new[:, None] * 4 + np.arange(4)).reshape(-1)
    pos, nrm, uv, cu = pos[idx], nrm[idx], uv[idx], cu[idx]
    kinds, bits = kinds[new], bits[new]
    if mods is not None:
        size = float(mods.size)
        for q in range(cards):
            if kinds[q] != KIND_CLUMP:
                continue
            b = mods.card(int(bits[q]), bush)
            if b is None:
                continue
            c = uv[q * 4:q * 4 + 4]
            # Which corner each is (the far side of its quad's middle), whatever the card's box was.
            far = c > c.mean(axis=0)
            uv[q * 4:q * 4 + 4, 0] = np.where(far[:, 0], b[2], b[0]) / size
            uv[q * 4:q * 4 + 4, 1] = np.where(far[:, 1], b[3], b[1]) / size
    return {'pos': pos, 'nrm': nrm, 'uv': uv, 'custom': cu}


def run(path):
    """Lays out every look of volume.yaml `path`; how many looks changed."""
    lines = open(path).read().split('\n')
    bush = '/bush/' in path
    head = {}
    for ln in lines:
        m = HEAD.match(ln)
        if m:
            head[m.group(1)] = [x.strip().strip('"') for x in m.group(2).split(',')]
    mods = Modules(head['codes'], head['modules']) if 'codes' in head and 'modules' in head else None
    out = []
    block = []
    changed = 0

    def flush():
        nonlocal changed
        if not block:
            return
        f = {}
        for ln in block:
            m = FIELD.match(ln) or re.match(r'^  - ([a-z_]+): (.*)$', ln)
            if m:
                f[m.group(1)] = m.group(2).strip('"')
        res = order(f, mods, bush)
        for ln in block:
            m = FIELD.match(ln)
            if res is not None and m and m.group(1) in FIELDS:
                now = enc(res[m.group(1)])
                changed += now != f[m.group(1)]
                out.append('    %s: "%s"' % (m.group(1), now))
            else:
                out.append(ln)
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
    return changed


def main():
    keys = sys.argv[1].split(',') if len(sys.argv) > 1 else None
    for path in sorted(glob.glob('content/plants/*/tree/volume.yaml') + glob.glob('content/plants/*/bush/volume.yaml')):
        key = path.split('/')[2]
        if keys and key not in keys:
            continue
        print('%s: %d fields laid out anew' % (path, run(path)))


if __name__ == '__main__':
    main()
