"""The frame of the fifth grade: cut from one stone in steps and facets, clusters of crystals at its corners, a crown over it."""
from kit import *


def crystal(f, x, y, ang, ln, wd, base, seed, foil=.9, rise=4.0, tone=0.0, mat='crystal', gl=.12, rim=True):
    """One pointed prism lying in the plane: three long faces and three of the point, each flat, each its own light."""
    r = np.random.default_rng(seed)
    a = math.radians(ang)
    ux, uy = math.cos(a), math.sin(a)
    px, py = xx + .5 - x, yy + .5 - y
    s = px * ux + py * uy                      # along
    q = -px * uy + py * ux                     # across
    w = wd / 2
    tip = wd * r.uniform(.8, 1.2)
    # It widens a little from the root to its shoulders.
    wide = w * np.clip(.72 + .28 * s / max(ln - tip, 1), .72, 1)
    lim = np.where(s > ln - tip, w * np.clip((ln - s) / tip, 0, 1), wide)
    m = (s >= 0) & (s < ln) & (np.abs(q) <= lim)
    if m.sum() < 6:
        return m
    e1, e2 = -w * r.uniform(.18, .5), w * r.uniform(.18, .5)
    if wd < 7:
        e1 = e2 = r.uniform(-.3, .3) * w
    pt = s > ln - tip * r.uniform(.85, 1.05) - np.abs(q) * .3
    face = np.where(q < e1, 0, np.where(q < e2, 1, 2)) + np.where(pt, 3, 0)
    nq = np.array([-.95, .05, .95, -.70, .05, .70])[face]
    ns = np.array([0.0, 0.0, 0.0, .55, .8, .55])[face]
    nx = nq * -uy + ns * ux
    ny = nq * ux + ns * uy
    jit = r.uniform(-.10, .10, 6)[face]
    ph = r.uniform(0, 1, 6)[face]
    hh = np.where(face % 3 == 1, rise, rise * (1 - (np.abs(q) - w * .33) / (w * 1.3)))
    hh = np.where(pt, hh * np.clip((ln - s) / tip, .25, 1), hh)
    if rim:
        ring = cross(m) & ~m
        f.put(ring, base - 1.5, mat, None, -.76, .1, .5)
    k = np.clip(s / ln, 0, 1)
    t = tone + jit + .20 * (k - .45)                              # clearer towards the point
    t = t + np.where((np.abs(q - e1) < .5) & ~pt, .34, 0)         # the light edge between two faces
    # A flaw inside: a slanting veil of light.
    v = np.abs(q * .8 + s - ln * r.uniform(.3, .55)) < .8
    t = t + np.where(v & ~pt, .2, 0)
    f.put(m, base, mat, None, t, foil, ph, (nx, ny), gl=gl)
    f.z[m] = np.round((base + hh)[m] * 2) / 2
    return m


def octagon(x0, y0, x1, y1, cut):
    """How deep inside the eight-sided shape each pixel lies, and which side is the nearest (0 east, by 45 degrees)."""
    k = .70710678
    ds = np.stack([x1 - xx - .5, ((x1 - xx - .5) + (y1 - yy - .5) - cut) * k, y1 - yy - .5, ((xx + .5 - x0) + (y1 - yy - .5) - cut) * k,
                   xx + .5 - x0, ((xx + .5 - x0) + (yy + .5 - y0) - cut) * k, yy + .5 - y0, ((x1 - xx - .5) + (yy + .5 - y0) - cut) * k])
    return ds.min(0), ds.argmin(0)


def gem(cat):
    f = Frame()
    r = np.random.default_rng(23)
    out, so = octagon(20, 26, 204, 288, 32)
    inn, si = octagon(53, 60, 171, 226, 26)
    slab = out > 0
    hole = inn > 0
    # Crystals behind the frame, at its corners, past the card's edge.
    fans = []
    for sx in (-1, 1):
        for (cx, cy, mid, spread, many, ln0, ln1) in ((30, 44, 225, 74, 7, 26, 47), (28, 268, 132, 82, 8, 26, 50)):
            for j in range(many):
                k = j / (many - 1) - .5
                an = mid + k * spread * 1.0 + r.uniform(-5, 5)
                ln = (ln1 - (ln1 - ln0) * abs(k) * 1.7) * r.uniform(.86, 1.1)
                wd = r.uniform(10, 16) * (1.1 - abs(k) * .7)
                x, y = cx + r.uniform(-4, 4), cy + r.uniform(-4, 4)
                if sx > 0:
                    x, an = W - x, 180 - an
                fans.append((abs(k) + r.uniform(-.1, .1), x, y, an, ln, wd))
    # The crown's rays over the top, and small shards at the sides.
    for j, (dx, an, ln, wd) in enumerate(((-15, -118, 34, 11), (15, -62, 34, 11), (-28, -134, 27, 9), (28, -46, 27, 9), (-6, -100, 32, 11), (6, -80, 32, 11))):
        fans.append((.8 - j * .1, 112 + dx, 38, an, ln, wd))
    fans.sort(key=lambda p: -p[0])
    for i, (_, x, y, an, ln, wd) in enumerate(fans):
        crystal(f, x, y, an, ln, wd, -7.0 + i * .05, 700 + i, rise=5.5, tone=-.02)
    # The stone itself: a girdle, facets of the crown, the flat table, the slope down into the window.
    u = np.clip(out / np.maximum(out - inn, 1e-3), 0, 1)          # 0 at the outer edge, 1 at the window's
    a8 = so * math.pi / 4
    dx8, dy8 = np.cos(a8), np.sin(a8)
    ax8, ay8 = -dy8, dx8
    along = (xx + .5 - 112) * ax8 + (yy + .5 - 157) * ay8
    P = 23.0
    s = along / P + .5
    tri = np.abs((s % 1.0) - .5) * 2                              # 0 at the middle of a facet, 1 at its ends
    lr = np.where((s % 1.0) < .5, -1.0, 1.0)
    idf = np.floor(s) * 7 + so * 131
    nx = np.zeros((H, W)); ny = np.zeros((H, W)); t = np.zeros((H, W)); z = np.zeros((H, W)); ph = np.zeros((H, W)); fs = np.full((H, W), .9)
    def facet(m, slope, aside, tone, key, high):
        nx[m] = (dx8 * slope + ax8 * aside)[m]
        ny[m] = (dy8 * slope + ay8 * aside)[m]
        h = np.sin((idf * 12.9898 + key * 78.233)) * 43758.5453
        h = h - np.floor(h)
        t[m] = (tone + (h - .5) * .22)[m]
        ph[m] = h[m]
        z[m] = high[m] if isinstance(high, np.ndarray) else high
    g = slab & ~hole
    facet(g & (out <= 3.4), 1.15, 0, .02, 1, out)
    c0, c1 = 3.4, 14.0
    v = np.clip((out - c0) / (c1 - c0), 0, 1)
    band = g & (out > c0) & (out <= c1)
    up = v > tri                                                   # triangles standing on the table, and those between them
    facet(band & up, .62, 0, .06, 2, 3 + v * 4)
    facet(band & ~up & (lr < 0), .58, -.62, .0, 3, 3 + v * 4)
    facet(band & ~up & (lr > 0), .58, .62, .0, 4, 3 + v * 4)
    table = g & (out > c1)
    facet(table, 0, 0, -.12, 5, 7.0)
    # The table is cracked like ice: cells of the foil, each with its own turn.
    cell, qx, qy, near = dimples(31, 15.0)
    hc = np.sin(cell * 12.9898) * 43758.5453
    hc = hc - np.floor(hc)
    hd = np.sin(cell * 78.233) * 43758.5453
    hd = hd - np.floor(hd)
    ph[table] = hc[table]
    t[table] = (-.16 + (hd - .5) * .30 + np.where(near < 1.0, .30, 0))[table]
    nx[table] = ((hc - .5) * .5)[table]
    ny[table] = ((hd - .5) * .5)[table]
    fs[table] = 1.0
    a8 = si * math.pi / 4
    dx8, dy8 = -np.cos(a8), -np.sin(a8)
    ax8, ay8 = -dy8, dx8
    along = (xx + .5 - 112) * ax8 + (yy + .5 - 143) * ay8
    s = along / 17.0 + .5
    idf = np.floor(s) * 5 + si * 57
    lipw = 9.0
    slope = g & (-inn <= lipw)
    kk = np.clip(-inn / lipw, 0, 1)
    facet(slope, .85, 0, .10, 6, 1 + kk * 6)
    edge = g & (np.abs(out - c1) < .75)
    f.under(slab, 4.0, .5)
    f.put(g, 0.0, 'crystal', None, t, fs, ph, (nx, ny), gl=.12)
    f.z[g] = np.round(z[g] * 2) / 2
    seam = band & (np.abs(v - tri) < .10)
    f.shade(seam, .26)
    # Gold wire: round the table's outer edge and at the window's.
    f.put(edge, 8.0, 'gold', None, .22, .1, 0, (dx8 * 0, dy8 * 0))
    w2 = g & (-inn > lipw) & (-inn <= lipw + 2.2)
    f.put(w2, 7.5, 'gold', np.where(w2, np.sqrt(np.clip(1 - ((-inn - lipw - 1.1) / 1.3) ** 2, 0, 1)) * 2.0, 0), .10)
    f.cut_window(hole)
    # Small crystals grown over the window's lower lip and hanging from the upper one.
    druse = []
    for sx in (-1, 1):
        for (x, y, an, ln, wd) in ((64, 231, -80, 21, 9), (57, 224, -58, 24, 10), (52, 214, -36, 19, 8), (72, 232, -94, 15, 7), (80, 232, -84, 11, 6),
                                   (50, 205, -20, 12, 6), (52, 80, 30, 14, 7), (60, 68, 55, 17, 8), (69, 58, 78, 12, 6), (88, 232, -97, 8, 5)):
            x, y = x + 5, y - 4 if y > 140 else y + 4
            if sx > 0:
                x, an = W - x, 180 - an
            druse.append((ln * r.uniform(.8, 1.2), x + r.uniform(-1, 1), y, an + r.uniform(-9, 9), wd))
    druse.sort(key=lambda p: -p[0])
    for i, (ln, x, y, an, wd) in enumerate(druse):
        crystal(f, x, y, an, ln, wd, 2.0 + i * .15, 900 + i, rise=4.0, tone=.08)
    f.window &= ~(f.mat > 0)
    f.mat[f.window] = 0
    # Large ones before the frame at the lower corners.
    front = []
    for sx in (-1, 1):
        for (x, y, an, ln, wd, b) in ((36, 262, 150, 34, 15, 8), (38, 268, 118, 33, 14, 8.5), (38, 256, -168, 27, 12, 7.5), (44, 270, 92, 24, 11, 8), (38, 262, 134, 38, 17, 9.5),
                                      (40, 50, 232, 27, 13, 8), (44, 48, 262, 22, 10, 7.5), (38, 56, 200, 22, 10, 7.5)):
            if sx > 0:
                x, an = W - x, 180 - an
            front.append((b, x, y, an + r.uniform(-4, 4), ln * r.uniform(.94, 1.06), wd))
    front.sort(key=lambda p: p[0])
    for i, (b, x, y, an, ln, wd) in enumerate(front):
        crystal(f, x, y, an, ln, wd, b, 1100 + i, rise=6.0, tone=.06)
    # The plate of the name: a dark stone in a gold rim.
    pl = rect(38, 243, 186, 269, 8)
    f.under(pl, 4.0, .55)
    f.put(pl, 12.0, 'gold', dome(pl, 3.0, 3.0), .06, .15, np.arctan2(yy - 256, xx - 112) / 6.283)
    ii = edt(pl) > 3.4
    f.put(ii, 12.0, 'velvet', None, -.30, .55, noise(9, 95) + xx / 90.0)
    f.shade(ii & ~np.roll(ii, 1, 0), -.2)
    pips(f, 5, 112, 279, 'gold', base=9.0)
    # The crown: a great round stone in gold claws, the category's sign inside it.
    m = disc(112, 34, 22)
    f.under(m, 4.5, .5)
    f.put(m, 9.0, 'gold', dome(m, 4.0, 4.0), .05, .2, np.arctan2(yy - 34, xx - 112) / 3.14)
    st = disc(112, 34, 17.6)
    a3 = np.arctan2(yy + .5 - 34, xx + .5 - 112) / (2 * math.pi)
    r3 = np.hypot(xx + .5 - 112, yy + .5 - 34)
    table = r3 < 11.5
    fac = np.floor((a3 * 12 + (r3 > 14.5) * .5) % 12)
    mid = (fac + .5 - (r3 > 14.5) * .5) / 12 * 2 * math.pi
    sl3 = np.where(table, 0, np.where(r3 > 14.5, .95, .6))
    f.put(st, 11.0, 'crystal', None, np.where(table, -.22, .06 + ((fac % 2) - .5) * .18), 1.0, (fac * .381966) % 1.0, (np.cos(mid) * sl3, np.sin(mid) * sl3), gl=.15)
    f.z[st] = np.round(11.0 + np.clip((17.6 - r3) / 1.6, 0, 4))[st]
    e = emblem(cat, 112, 34, 2)
    f.shade(np.roll(np.roll(e, 1, 0), 1, 1) & st & ~e, -.4)
    f.put(e, 16.0, 'bone', None, .6, gl=.4)
    for k in range(8):
        a = math.radians(22.5 + 45 * k)
        c = disc(112 + 19.6 * math.cos(a), 34 + 19.6 * math.sin(a), 2.8)
        f.put(c, 14.0, 'gold', dome(c, 2.4, 2.4), .16)
    f.outline(-.2, 1.5)
    return f
