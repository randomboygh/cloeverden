"""What the frames of the collectible cards are drawn with: a card is a relief, each piece of its frame is a mask with a
height, a normal of its own relief, a material (a row of the palette) and a tone; shaders/card.gdshader lights it.
A pixel here is a pixel of the card. The canvas is the card of 192 x 272 with room round it for what sticks out, and
ROOM more at its left and right, where the tips of the gem's crystals reach: the coordinates go from -ROOM there."""
import math
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
from scipy.spatial import cKDTree

W, H = 224, 312
ROOM = 12
SIZE = (H, W + 2 * ROOM)      # of every array of a frame
X0, Y0, X1, Y1 = 16, 20, 208, 292
yy, xx = np.mgrid[:H, -ROOM:W + ROOM]
S4 = 4

# Rows of the palette, eight tones from the darkest to the lightest; the shader knows them by number.
MATS = ['none', 'paper', 'ink', 'copper', 'patina', 'silver', 'gold', 'enamel', 'crystal', 'dark', 'fibre', 'velvet', 'bone', 'steel']
RAMPS = {
    'none': ['#000000'] * 8,
    'paper': ['#5e4527', '#86673d', '#ab8a58', '#c4a872', '#d7bd8a', '#e6d3a5', '#f2e5c2', '#fffaea'],
    'ink': ['#21160f', '#2e2017', '#3d2b1e', '#524031', '#6a5644', '#86705a', '#a48d73', '#c4ae92'],
    'copper': ['#1f0b07', '#431a10', '#6f2d1a', '#9a4726', '#c06637', '#df8c50', '#f7b97f', '#ffe9c6'],
    'patina': ['#0b2424', '#153f3a', '#225b51', '#358071', '#57a48d', '#86c6ab', '#b8e2c7', '#e8f8e6'],
    'silver': ['#0e1220', '#262f45', '#465270', '#6c7a98', '#97a6bd', '#c1cddc', '#e6eef5', '#ffffff'],
    'gold': ['#210e03', '#4e2806', '#824d0d', '#b47817', '#dda62b', '#f6cd52', '#ffe992', '#fffce4'],
    'dark': ['#07060a', '#0f0d13', '#19161f', '#24202c', '#322c3a', '#453d4e', '#5d5468', '#7d7389'],
    'fibre': ['#8a6c42', '#b09164', '#cdb287', '#e0cba2', '#eedfbd', '#f7edd4', '#fdf7e6', '#ffffff'],
    'velvet': ['#0c0710', '#170d1e', '#24142d', '#331d3e', '#452a52', '#5c3a6a', '#7a5188', '#a077ab'],
    'bone': ['#3d2f22', '#6b5640', '#9a8262', '#bfa781', '#d9c6a0', '#ecdfc0', '#f8f0da', '#ffffff'],
    'steel': ['#0d0f14', '#1d222b', '#323a47', '#4d5867', '#6f7d8d', '#98a6b4', '#c6d1da', '#f2f7fa'],
}
# The categories in the order of Cards.CATEGORIES (src/shared/content/cards.gd): enamel, then crystal, three colours each.
CAT = {
    'place': ('#0a2b2c', '#1f7a6c', '#7fe6c4', '#02363a', '#12b39a', '#c9fff0'),
    'sky': ('#14153f', '#3f4bb4', '#a5bcff', '#12125a', '#4a62f0', '#d3e2ff'),
    'beast': ('#260e05', '#7c3f1a', '#eeb07a', '#3a1402', '#c8641a', '#ffe0ae'),
    'craft': ('#1c1f26', '#646e7c', '#c9d3de', '#1b2230', '#7f94ad', '#f3faff'),
    'fight': ('#38060f', '#ac2f47', '#f7969a', '#4a0312', '#ea2f50', '#ffc6c4'),
    'road': ('#062638', '#1c7aa4', '#9be2fa', '#032c48', '#12a0dc', '#ccf4ff'),
    'build': ('#340c08', '#96351f', '#f29a7c', '#480d06', '#d9472a', '#ffc9ae'),
    'food': ('#17300a', '#5d912c', '#c0e67c', '#0f3a08', '#6fcf2e', '#e6ffb4'),
    'find': ('#260f3d', '#7b43aa', '#d8a6f7', '#2c0a52', '#a046ea', '#f0d0ff'),
    'crew': ('#3b1030', '#a94886', '#f6a4d2', '#4a0c3a', '#ec4fae', '#ffd2ee'),
    # The collections (Cards.COLLECTIONS).
    'trophy': ('#2f1b05', '#a5701c', '#ffd98a', '#3c2002', '#f0a41e', '#fff0bc'),
    'insect': ('#22280a', '#7d8a1f', '#e2ec7c', '#2a3204', '#b4cc1e', '#f6ffb8'),
    'curio': ('#04262e', '#0f7a8a', '#8feef5', '#02303c', '#14bad0', '#cdfbff'),
    # A sign of its own on a shelf (a card's `sign`): the trophies of beasts beside the fish.
    'hunt': ('#2b140a', '#8f5526', '#f5c795', '#3a1a08', '#d8802c', '#ffe6c0'),
}
# The foils' sixteen colours of silver, gold and gem.
FOILS = [
    ['#7fe4ff', '#84c8ff', '#8facff', '#a596ff', '#c48cff', '#e68cf4', '#ff90d0', '#ffa0ac', '#ffba94', '#ffdc92', '#f6f79a', '#ccfba0', '#a0f8bc', '#88f4dc', '#80f0f6', '#7eeaff'],
    ['#fff8cc', '#ffe88a', '#ffd25a', '#ffb648', '#ff9a50', '#ff8468', '#ff7a90', '#f884bc', '#e098e4', '#b8a8ff', '#94c4ff', '#8ce4f4', '#9cf6cc', '#c0fa9c', '#e6fa88', '#fffaa0'],
    ['#ff4f8b', '#ff6a5a', '#ff9440', '#ffc53c', '#f8f04e', '#aef25a', '#5cf08a', '#3cebc4', '#40d8f6', '#4fb0ff', '#6c88ff', '#9470ff', '#c065ff', '#ee5cf2', '#ff56c6', '#ff4fa4'],
]
# The categories' signs.
SIGNS = {
    'place': ['....#......', '...###.....', '..#####.#..', '..##.#####.', '.##...##.#.', '.#.....#..#', '##.....##.#', '###########'],
    'sky': ['....#....', '....#....', '...###...', '#########', '.#######.', '..#####..', '..#####..', '.###.###.', '.#.....#.'],
    'beast': ['...##.##...', '...##.##...', '##.##.##.##', '##.......##', '##..###..##', '...#####...', '..#######..', '.#########.', '.#########.', '..###.###..'],
    'craft': ['.########.', '##########', '##########', '.########.', '....##....', '....##....', '....##....', '....##....', '....##....', '....##....'],
    'fight': ['#.......#', '##.....##', '.##...##.', '..##.##..', '...###...', '..##.##..', '#.#...#.#', '.#.....#.', '#.......#'],
    'road': ['......###.', '.....#####', '.....#####', '.....#####', '.###..###.', '#####.....', '#####.###.', '#####.###.', '.###......', '..........', '.###......', '.###......'],
    'build': ['....#....', '...###...', '..#####..', '.#######.', '#########', '.##...##.', '.##.#.##.', '.##.#.##.'],
    'food': ['......###', '....#####', '...##.###', '..###.##.', '..##.###.', '..#.###..', '...###...', '.#.......', '#........'],
    'find': ['.#######.', '##.#.#.##', '#########', '.#..#..#.', '..#.#.#..', '...###...', '....#....'],
    'crew': ['.##....##.', '.##....##.', '..........', '####..####', '####..####', '####..####', '.##....##.'],
    'trophy': ['...###....#', '.#######.##', '##.########', '###########', '.#######.##', '...###....#'],
    'insect': ['##.......##', '####...####', '#####.#####', '.#########.', '..#######..', '.####.####.', '.###...###.', '..#.....#..'],
    'curio': ['..#####..', '.##...##.', '##..#..##', '#..###..#', '#.##.##.#', '#.#..##.#', '#.##...##', '#..#####.', '##.......', '.####....'],
    'hunt': ['#..#...#..#', '#..#...#..#', '##.#...#.##', '.####.####.', '..###.###..', '...##.##...', '...#####...', '....###....', '....###....', '.....#.....'],
}


def rgb(h):
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def ramp8(lo, mid, hi):
    a, b, c = rgb(lo), rgb(mid), rgb(hi)
    out = [a + (b - a) * (i / 3.5) if i <= 3.5 else b + (c - b) * ((i / 7 - .5) / .5) for i in range(8)]
    out[7] = out[7] * .6 + 255 * .4
    return np.array(out)


def palette(cat):
    """Seventeen rows of sixteen: the materials' eight tones, then the three foils."""
    out = np.zeros((17, 16, 3))
    for i, m in enumerate(MATS):
        p = ramp8(*CAT[cat][:3]) if m == 'enamel' else ramp8(*CAT[cat][3:]) if m == 'crystal' else np.array([rgb(c) for c in RAMPS[m]])
        out[i, :8], out[i, 8:] = p, p[7]
    out[14:] = [[rgb(c) for c in row] for row in FOILS]
    return np.uint8(np.clip(out, 0, 255))


# ---------------------------------------------------------------- noise and masks

def roomy(a, mode='edge'):
    """An array of the canvas alone with the room at its sides."""
    return np.pad(a, ((0, 0), (ROOM, ROOM)), mode)


def noise(cell, seed, shape=None):
    if shape is None:
        return roomy(noise(cell, seed, (H, W)))
    h, w = shape
    g = np.random.default_rng(seed).random((h // cell + 3, w // cell + 3))
    return ndi.zoom(g, cell, order=1)[:h, :w]


def grain(seed):
    return roomy(np.random.default_rng(seed).random((H, W)))


def shape(paint, scale=S4):
    """A shape drawn large and taken at each pixel's middle: even steps, no half pixels."""
    im = Image.new('L', (W * scale, H * scale))
    paint(ImageDraw.Draw(im), scale)
    return roomy(np.array(im.resize((W, H), Image.BOX)) > 127, 'constant')


def poly(pts):
    return shape(lambda d, s: d.polygon([(x * s, y * s) for x, y in pts], fill=255))


def disc(cx, cy, r, ry=None):
    ry = r if ry is None else ry
    return shape(lambda d, s: d.ellipse(((cx - r) * s, (cy - ry) * s, (cx + r) * s, (cy + ry) * s), fill=255))


def rect(x0, y0, x1, y1, cut=0):
    m = np.zeros(SIZE, bool)
    m[y0:y1, x0 + ROOM:x1 + ROOM] = True
    if cut:
        m &= np.minimum(xx - x0, x1 - 1 - xx) + np.minimum(yy - y0, y1 - 1 - yy) >= cut
    return m


def lines(many, width):
    """Lines of points, each `width` thick with round ends."""
    def paint(d, s):
        for pts in many:
            p = [(x * s, y * s) for x, y in pts]
            d.line(p, fill=255, width=int(width * s), joint='curve')
            r = width * s / 2
            for x, y in (p[0], p[-1]):
                d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    return shape(paint)


def curl(cx, cy, r0, r1, a0, a1, n=48):
    """The points of a spiral from the radius `r0` to `r1`."""
    out = []
    for i in range(n + 1):
        r, a = r0 + (r1 - r0) * i / n, math.radians(a0 + (a1 - a0) * i / n)
        out.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return out


def edt(m):
    return ndi.distance_transform_edt(np.pad(m, 1))[1:-1, 1:-1]


def cross(m):
    return ndi.binary_dilation(m, np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]]))


def grow(m, r):
    return ndi.distance_transform_edt(~m) <= r


def shrink(m, r):
    return edt(m) > r


def largest(m):
    n, c = ndi.label(m)
    return n == 1 + int(np.argmax(ndi.sum(m, n, range(1, c + 1))))


def angle(cx, cy):
    return np.arctan2(yy + .5 - cy, xx + .5 - cx) / (2 * math.pi)


# ---------------------------------------------------------------- a frame

class Frame:
    def __init__(self):
        self.z = np.full(SIZE, -99.0)
        self.nx = np.zeros(SIZE)
        self.ny = np.zeros(SIZE)
        self.t = np.zeros(SIZE)
        self.mat = np.zeros(SIZE, int)
        self.fs = np.zeros(SIZE)
        self.fp = np.zeros(SIZE)
        self.gl = np.zeros(SIZE)
        self.window = np.zeros(SIZE, bool)

    def put(self, m, z, mat, hh=None, t=0.0, fs=0.0, fp=0.0, n=None, k=1.0, soft=.6, gl=0.0):
        """Lays a piece: `hh` its relief over the base `z`; its light comes from that relief alone (`k` how strongly),
        `fs` and `fp` the foil's strength and its own turn, `gl` how much it glows."""
        hh = np.zeros(SIZE) if hh is None else hh
        g = ndi.gaussian_filter(np.where(m, hh, 0.0), soft) if soft else hh
        gy, gx = np.gradient(g)
        self.z[m] = (z + hh)[m]
        self.nx[m] = (-gx * k)[m] if n is None else n[0][m]
        self.ny[m] = (-gy * k)[m] if n is None else n[1][m]
        self.mat[m] = MATS.index(mat)
        for a, v in ((self.t, t), (self.fs, fs), (self.fp, fp), (self.gl, gl)):
            a[m] = v[m] if isinstance(v, np.ndarray) else v

    def shade(self, m, by):
        self.t[m] += by[m] if isinstance(by, np.ndarray) else by

    def under(self, m, reach=3.0, by=.22, dx=1, dy=2):
        """The shade a raised piece throws on what lies under it, before it is laid."""
        d = ndi.distance_transform_edt(~(np.roll(np.roll(m, dy, 0), dx, 1) | m))
        self.t -= np.clip(1 - d / reach, 0, 1) * by * ~m

    def cut_window(self, m):
        self.window |= m
        self.mat[m] = 0
        self.z[m] = -99.0

    def solid(self):
        return (self.mat > 0) & ~self.window

    def outline(self, t=-.45, drop=1.5):
        """A dark edge a pixel wide round the whole card."""
        s = ndi.binary_fill_holes(self.solid() | self.window)
        e = cross(s) & ~s
        self.put(e, 0.0, 'dark', None, t)
        self.z[e] = -drop
        self.fs[e] = 0

    def pack(self):
        """Four pictures side by side: normal and tone; material, foil's strength and phase; height, kind (128 the window,
        255 the frame), glow; how far the window's edge is from outside it and from inside it."""
        n = np.dstack([self.nx, self.ny, np.ones(SIZE)])
        n /= np.linalg.norm(n, axis=2, keepdims=True)
        q = lambda a: np.uint8(np.clip(np.round(a), 0, 255))
        s = self.solid()
        t = np.where(s, self.t, 0)
        kind = np.where(self.window, 128, np.where(s, 255, 0))
        # What is not seen is the same everywhere, so the picture packs well.
        n = np.where(s[..., None], n, (0, 0, 1))
        fp = np.where(s & (self.fs > 0), self.fp % 1.0, 0)
        far, near = ndi.distance_transform_edt(~self.window), ndi.distance_transform_edt(self.window)
        return np.hstack([np.dstack([q(n[..., 0] * 127 + 128), q(n[..., 1] * 127 + 128), q(t * 127 + 128)]),
                          np.dstack([q(np.where(s, self.mat, 0) * 8), q(np.where(s, self.fs, 0) * 255), q(fp * 255)]),
                          np.dstack([q(np.where(s, (self.z + 48) * 3, 0)), q(kind), q(np.where(s, self.gl, 0) * 255)]),
                          np.dstack([q(far * 4), q(near * 4), np.zeros(SIZE, np.uint8)])])


# ---------------------------------------------------------------- pieces the frames share

def dome(m, width, high):
    """The relief of a piece whose edges fall away: how high each spot stands."""
    u = np.clip(edt(m) / width, 0, 1)
    return np.where(m, np.sqrt(np.clip(1 - (1 - u) ** 2, 0, 1)) * high, 0.0)


def rod(m, high):
    """A band rounded across: highest along its middle."""
    d = edt(m)
    u = np.clip(d / np.maximum(ndi.maximum_filter(d, 9), .5), 0, 1)
    return np.where(m, np.sqrt(np.clip(1 - (1 - u) ** 2, 0, 1)) * high, 0.0)


def twice(on):
    """Scale2x of a mask: twice as large with its slants kept smooth."""
    p = np.pad(on, 1)
    c, u, d, l, r = p[1:-1, 1:-1], p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
    out = np.zeros((on.shape[0] * 2, on.shape[1] * 2), bool)
    out[0::2, 0::2] = np.where((l == u) & (l != d) & (u != r), u, c)
    out[0::2, 1::2] = np.where((u == r) & (u != l) & (r != d), r, c)
    out[1::2, 0::2] = np.where((d == l) & (d != r) & (l != u), l, c)
    out[1::2, 1::2] = np.where((r == d) & (r != u) & (d != l), r, c)
    return out


def emblem(cat, cx, cy, big=1):
    m = np.zeros(SIZE, bool)
    if cat is None:
        return m
    on = np.array([[c == '#' for c in row] for row in SIGNS[cat]])
    if big > 1:
        on = twice(on)
    h, w = on.shape
    m[cy - h // 2:cy - h // 2 + h, ROOM + cx - w // 2:ROOM + cx - w // 2 + w] = on
    return m


def dimples(seed, cell=9.0):
    """Marks of a round hammer: which dent each pixel lies in, the way to its middle, how near the next dent is."""
    r = np.random.default_rng(seed)
    pts, row, y = [], 0, -cell
    while y < H + cell:
        x = -cell + (row % 2) * cell / 2
        while x < W + cell:
            pts.append((y + r.uniform(-.3, .3) * cell, x + r.uniform(-.3, .3) * cell))
            x += cell
        y += cell * .87
        row += 1
    pts = np.array(pts)
    d, i = cKDTree(pts).query(np.dstack([yy + .5, xx + .5]).reshape(-1, 2), 2)
    i0 = i[:, 0].reshape(SIZE)
    return i0, xx + .5 - pts[i0][..., 1], yy + .5 - pts[i0][..., 0], (d[:, 1] - d[:, 0]).reshape(SIZE)


def pips(f, n, cx, cy, mat, base=1.0):
    """The grade in lozenges: as many cut stones as the grade is, the rest empty sockets."""
    for k in range(5):
        x = cx + (k - 2) * 11
        d = np.abs(xx + .5 - x) + np.abs(yy + .5 - cy)
        f.put(d <= 5.0, base, mat, np.clip(5.0 - d, 0, 1.5), .02)
        m = d <= 3.3
        if k < n:
            sx, sy = np.sign(xx + .5 - x), np.sign(yy + .5 - cy)
            f.put(m, base + 1.5, 'crystal', np.clip(3.3 - d, 0, 3), .1 + .16 * (sy < 0) + .1 * (sx < 0), .25, .15 * k, (sx * .5, sy * .5))
        else:
            f.put(m, base - 1.0, 'dark', None, -.2)


def medal(f, cat, cx, cy, r, mat, base=2.0, foil=0.0, big=1):
    """A round of the category's enamel in a ring of the card's metal, its sign raised on it."""
    ring, inner = disc(cx, cy, r), disc(cx, cy, r - 3.2)
    f.under(ring, 3.5, .3)
    f.put(ring, base, mat, dome(ring, 3.2, 3.0), .02)
    d = np.hypot(xx + .5 - cx, yy + .5 - cy) / r
    f.put(inner, base + .5, 'enamel', (1 - d ** 2) * 3.0, .02 - .16 * (d > .62), foil, angle(cx, cy))
    e = emblem(cat, cx, cy, big)
    f.shade(np.roll(np.roll(e, 1, 0), 1, 1) & inner & ~e, -.3)
    f.put(e, base + 3.0, mat if mat in ('silver', 'gold') else 'bone', None, .34)
