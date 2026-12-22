"""The frames of the first four grades: torn parchment, hammered copper, engraved silver, gold with enamel (the fifth, a stone
cut in facets, is gem.py). Each has a silhouette, a window and a material of its own. The name is not drawn here: the
shader lays it on the plate from the game's own letters."""
from kit import *


# ---------------------------------------------------------------- 1. sketch: two torn sheets, one over the other

def sketch(cat):
    f = Frame()
    n = lambda c, s, a: (noise(c, s) - .5) * a
    edge = np.minimum.reduce([xx - X0, yy - Y0, X1 - 1 - xx, Y1 - 1 - yy]).astype(float)
    sheet = edge >= 3 + n(9, 3, 7) + n(4, 4, 3.4) + (grain(5) - .5) * 1.6
    # A corner torn away and one turned up a little.
    sheet &= (xx - X0) + (yy - Y0) * 1.3 > 17 + n(5, 8, 6)
    sheet &= (X1 - xx) * 1.1 + (Y1 - yy) > 13 + n(5, 9, 5)
    sheet = largest(sheet)
    pulp = noise(22, 1) * .5 + noise(7, 2) * .3 + grain(3) * .2
    stain = np.exp(-((np.hypot(xx - 168, yy - 262) - 21) / 2.6) ** 2) * (.6 + .4 * noise(6, 12))
    tone = (pulp - .5) * .34 - np.clip(1 - edge / 26, 0, 1) * .2 - stain * .14
    hh = noise(14, 31) * 1.6 + noise(5, 32) * .5
    # Folded once each way: the paper dips along the folds.
    fx, fy = 112 + n(20, 14, 3), 158 + n(20, 15, 3)
    hh = hh - 1.5 * np.exp(-((xx - fx) / 1.5) ** 2) - 1.5 * np.exp(-((yy - fy) / 1.5) ** 2)
    f.put(sheet, 0.0, 'paper', hh, tone, k=.55)
    f.z[sheet] = 0.0
    # The torn rim shows the paler fibre inside the sheet.
    rim = sheet & (edt(sheet) <= 1.6 + noise(6, 41) * 1.9)
    f.put(rim, 0.0, 'fibre', None, (grain(6) - .5) * .3 - .12, n=(np.zeros(SIZE), np.zeros(SIZE)))
    # The window: a hole torn in the upper sheet, the drawing on the lower one.
    d = np.minimum.reduce([xx - 33, yy - 42, 190 - xx, 234 - yy]).astype(float)
    hole = d >= n(12, 21, 7) + n(4, 22, 3.6) + (grain(23) - .5) * 1.2
    hole = largest(hole)
    lip = grow(hole, 1.8) & ~hole
    lip |= (ndi.distance_transform_edt(~hole) <= 1.2 + noise(5, 42) * 2.6) & ~hole
    f.put(lip & sheet, 0.0, 'fibre', None, (grain(24) - .5) * .3 + .02, n=(np.zeros(SIZE), np.zeros(SIZE)))
    f.cut_window(hole)
    # Four parts glued: the torn joins run in from the edges to the window, bridged by strips of paper.
    joins = np.zeros(SIZE, bool)
    r = np.random.default_rng(5)
    for way in range(4):
        w = np.cumsum(r.normal(0, .55, 80))
        for i in range(80):
            if way == 0:
                p = (int(round(112 + w[i])), Y0 + i)
            elif way == 1:
                p = (int(round(112 + w[i])), Y1 - 1 - i)
            elif way == 2:
                p = (X0 + i, int(round(150 + w[i])))
            else:
                p = (X1 - 1 - i, int(round(150 + w[i])))
            if 0 <= p[0] < W and 0 <= p[1] < H:
                joins[p[1], p[0] + ROOM] = True
    joins &= f.solid()
    f.shade(np.roll(joins, 1, 1) & f.solid(), .16)
    f.put(joins, 0.0, 'paper', None, -.62)
    f.z[joins] = -1.0
    for (cx, cy, a) in ((112, 33, 84), (24, 150, 3), (199, 150, -6)):
        a = math.radians(a)
        ux, uy = math.cos(a), math.sin(a)
        hw, hl = (6.0, 13.0)
        pts = [(cx + ux * i * hw - uy * j * hl * .5, cy + uy * i * hw + ux * j * hl * .5) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        m = poly(pts)
        if cy < 60:
            m = poly([(99, 27), (125, 26), (126, 37), (98, 38)])
        f.under(m, 2.2, .3)
        f.put(m, 1.0, 'fibre', None, -.12 + (grain(int(cx)) - .5) * .12)
        e = m & ~shrink(m, 1.0)
        f.shade(e, -.16)
    # The category's sign as a stamp in worn ink.
    ring = (np.abs(np.hypot(xx + .5 - 40, yy + .5 - 270) - 10.5) < .8) & (grain(52) < .84)
    e = emblem(cat, 40, 270) & (grain(53) < .9)
    f.put((ring | e) & sheet, 0.0, 'enamel', None, .08)
    for k in range(5):
        x = 112 + (k - 2) * 11
        dd = np.abs(xx + .5 - x) + np.abs(yy + .5 - 277)
        f.put((dd <= 4.2) & ((dd > 2.9) | (k < 1)) & sheet, 0.0, 'ink', None, -.2 if k < 1 else .25)
    # Strokes of the pencil gone past the drawing's edge.
    for (a, b, c2, d2) in ((27, 60, 27, 96), (29, 66, 29, 88), (196, 180, 196, 226), (194, 190, 194, 214)):
        s = (xx == a) & (yy >= b) & (yy <= d2) & (grain(a) < .8)
        f.put(s & f.solid(), 0.0, 'ink', None, .3)
    f.outline(-.2, 1.0)
    return f


# ---------------------------------------------------------------- 2. copper: four hammered straps, riveted

def copper(cat):
    f = Frame()
    wob = (noise(17, 61) - .5) * 2.4
    cell, ux, uy, near = dimples(8, 10.0)
    lum = np.random.default_rng(9).uniform(-.07, .07, cell.max() + 1)[cell]
    rust = noise(9, 71) * .6 + noise(4, 72) * .4
    # The back plate, dark with age, seen between the straps.
    back = rect(20, 24, 204, 288)
    f.put(back, -3.0, 'patina', None, -.22 + (noise(5, 77) - .5) * .3)

    def strap(m, base, green=.0, high=3.4):
        rim = dome(m, 4.2, high)
        f.under(m, 4.5, .42)
        g = ndi.gaussian_filter(rim, .6)
        gy, gx = np.gradient(g)
        flat = np.clip((edt(m) - 2.5) / 2.0, 0, 1)
        nx, ny = -gx - ux * .040 * flat, -gy - uy * .040 * flat
        t = -.03 + lum * flat + np.where((near < .9) & (flat > .5), .10, 0)
        f.put(m, base, 'copper', rim, t, n=(nx, ny))
        f.z[m] = np.round((base + rim) * 2)[m] / 2
        # Verdigris where water stands: along the edges and between the dents.
        g = m & (rust + np.clip(1 - edt(m) / 5, 0, 1) * .16 - np.clip(near / 9, 0, .2) > .70 - green)
        f.put(g, base, 'patina', rim, .02 + (grain(74) - .5) * .3, n=(nx * .6, ny * .6))
        f.z[g] = np.round((base + rim) * 2)[g] / 2
    top = (yy >= 18 + wob) & (yy < 48 + wob * .4) & (xx >= 13) & (xx < 211)
    bot = (yy >= 236 + wob * .4) & (yy < 295 + wob) & (xx >= 13) & (xx < 211)
    strap(top, 1.0)
    strap(bot, 1.0)
    left = (xx >= 11 + wob) & (xx < 40 + wob * .5) & (yy >= 14) & (yy < 299)
    cutc = (np.abs(xx - 26) + np.maximum(0, 28 - yy) * 1.0 < 19) & (np.abs(xx - 26) + np.maximum(0, yy - 285) < 19)
    left &= cutc
    strap(left, 4.0, .02)
    right = (xx >= 184 + wob * .5) & (xx < 213 + wob) & (yy >= 14) & (yy < 299)
    right &= (np.abs(xx - 198) + np.maximum(0, 28 - yy) < 19) & (np.abs(xx - 198) + np.maximum(0, yy - 285) < 19)
    strap(right, 4.0, .02)
    # Rivets: big ones at the joints, small ones down the straps.
    def rivet(cx, cy, rr, base):
        m = disc(cx, cy, rr)
        f.under(m, 3.0, .4)
        hh = np.sqrt(np.clip(1 - ((xx + .5 - cx) ** 2 + (yy + .5 - cy) ** 2) / (rr + .6) ** 2, 0, 1)) * rr * .8
        f.put(m, base, 'copper', hh, .1, k=1.3, soft=0)
    for cx in (26, 198):
        for cy in (33, 272):
            rivet(cx, cy, 6.2, 7.0)
        for cy in (76, 118, 160, 202, 238):
            rivet(cx, cy, 3.0, 7.0)
    for cx in (62, 162):
        rivet(cx, 33, 3.0, 4.0)
    # The window: a plain hole with cut corners and a thick lip.
    hole = rect(44, 54, 180, 232, 14)
    lip = rect(38, 48, 186, 238, 17) & ~hole
    f.under(rect(38, 48, 186, 238, 17), 3.5, .36)
    d = ndi.distance_transform_edt(~hole)
    f.put(lip, 2.0, 'copper', np.where(lip, np.sqrt(np.clip(1 - ((d - 3) / 3.4) ** 2, 0, 1)) * 3.4, 0), .02, k=1.1)
    f.cut_window(hole)
    # The plate the name is struck on.
    pl = rect(42, 246, 182, 268, 4)
    f.under(pl, 3.0, .4)
    hh = dome(pl, 2.2, 2.0) - np.where(edt(pl) > 4, .8, 0)
    f.put(pl, 4.0, 'copper', hh, np.where(edt(pl) > 4, -.52, .04), k=1.0)
    pips(f, 2, 112, 280, 'copper', base=4.5)
    medal(f, cat, 112, 32, 15, 'copper', 4.0, 0.0)
    f.outline(-.3, 1.5)
    return f


# ---------------------------------------------------------------- 3. silver: an engraved plaque with a round arch

def arch(x0, x1, y0, y1, rise, kind='round'):
    """A window with an arched top: `rise` how high the arch stands over its springing."""
    cx, half = (x0 + x1) / 2, (x1 - x0) / 2
    u = np.clip(np.abs(xx + .5 - cx) / half, 0, 1)
    if kind == 'round':
        top = y0 + rise * (1 - np.sqrt(np.clip(1 - u ** 2, 0, 1)))
    else:                                       # ogee: hollow by the tip, full below
        top = y0 + rise * np.where(u < .42, (u / .42) ** .72 * .52, .52 + .48 * (1 - np.sqrt(np.clip(1 - ((u - .42) / .58) ** 2, 0, 1))))
    return (xx >= x0) & (xx < x1) & (yy + .5 >= top) & (yy < y1)


def silver(cat):
    f = Frame()
    body = rect(X0 - 2, Y0 - 2, X1 + 2, Y1 + 2)
    for cx in (X0 - 2, X1 + 2):
        for cy in (Y0 - 2, Y1 + 2):
            body &= ~disc(cx, cy, 15)
    # A low gable over the arch.
    body |= poly([(66, 19), (88, 7), (136, 7), (158, 19)])
    out = edt(body)
    hole = arch(44, 180, 52, 226, 56)
    din = ndi.distance_transform_edt(~hole)
    # Guilloche: waves cut round the window, as on the back of a watch.
    a = angle(112, 120)
    wave = din + 2.2 * np.sin(a * 2 * math.pi * 26)
    cutw = (wave % 5.0) < 1.15
    hh = np.zeros(SIZE)
    f.put(body, 0.0, 'silver', hh, np.where(cutw, -.36, np.where((wave % 5.0) < 2.2, .10, -.10)), np.where(cutw, .25, .95), (a * 2 + din / 80.0))
    f.z[body] = 0.0
    # The rim: a rounded moulding, a groove, a thin raised line.
    rim = body & (out <= 6.5)
    f.under(rim, 2.5, .3)
    f.put(rim, 0.0, 'silver', np.where(rim, np.sqrt(np.clip(1 - ((out - 3.4) / 3.6) ** 2, 0, 1)) * 5.0, 0), .04, .25, a * 3, k=1.0)
    g = body & (out > 6.5) & (out <= 8.5)
    f.put(g, -1.0, 'steel', None, -.3)
    th = body & (out > 8.5) & (out <= 10.5)
    f.put(th, .5, 'silver', None, .2, .2, a)
    # Round the window: silver line, a band of enamel, the arch's own moulding.
    b1 = (din > 0) & (din <= 12.5) & body
    f.under(b1, 3.0, .34)
    f.put(b1, 1.0, 'silver', np.where(b1, np.sqrt(np.clip(1 - ((din - 11) / 1.8) ** 2, 0, 1)) * 2.0, 0), .05)
    en = (din > 5.5) & (din <= 10) & body
    f.put(en, 0.5, 'enamel', None, -.05, .35, din / 9.0 + a * 4)
    dots = en & (np.abs(((np.where(yy > 108, yy / 9.0, a * 44)) % 1) - .5) < .17) & (np.abs(din - 7.7) < 1.3)
    f.put(dots, 1.6, 'silver', None, .42)
    m1 = (din > 0) & (din <= 5.5) & body
    f.put(m1, 1.0, 'silver', np.where(m1, np.sqrt(np.clip(1 - ((din - 2.9) / 3.0) ** 2, 0, 1)) * 4.5, 0), .05, .2, a * 2, k=1.15)
    f.cut_window(hole)
    # Balls in the scooped corners.
    for cx in (X0 + 2, X1 - 2):
        for cy in (Y0 + 2, Y1 - 2):
            m = disc(cx, cy, 6.4)
            hh = np.sqrt(np.clip(1 - ((xx + .5 - cx) ** 2 + (yy + .5 - cy) ** 2) / 6.9 ** 2, 0, 1)) * 6.0
            f.put(m, 0.0, 'silver', hh, .06, k=1.3, soft=0)
    # Leaves engraved in the spandrels.
    for sx in (-1, 1):
        for (x, y, ang, ln) in ((58, 60, 215, 13), (52, 66, 250, 11), (66, 53, 190, 12)):
            aa = math.radians(ang)
            cx = 112 - sx * (112 - x)
            tip = (cx + sx * math.cos(aa) * ln, y + math.sin(aa) * ln)
            leaf = lines([[(cx, y), ((cx + tip[0]) / 2, (y + tip[1]) / 2), tip]], 3.4) & body & (din > 13.5) & (out > 11)
            f.under(leaf, 1.8, .3)
            f.put(leaf, 1.0, 'silver', dome(leaf, 1.8, 2.0), .16)
    pl = rect(36, 243, 188, 268) & ~disc(36, 243, 5) & ~disc(188, 243, 5) & ~disc(36, 268, 5) & ~disc(188, 268, 5)
    f.under(pl, 3.5, .4)
    f.put(pl, 2.0, 'silver', dome(pl, 2.6, 2.6), .08)
    inn = edt(pl) > 3.2
    f.put(inn, 2.0, 'steel', None, -.42 + .04 * ((yy % 3) == 0))
    f.shade(inn & ~np.roll(inn, 1, 0), -.2)
    pips(f, 3, 112, 279, 'silver', base=2.5)
    medal(f, cat, 112, 27, 18, 'silver', 4.0, .35, 2)
    f.outline(-.25, 1.5)
    return f


# ---------------------------------------------------------------- 4. gold: enamel, twisted columns, a ribbon, a crest

def ogee_hole():
    return arch(46, 178, 46, 230, 66, 'ogee')


def gold(cat):
    f = Frame()
    body = rect(X0 + 1, Y0 + 6, X1 - 1, Y1 - 4)
    # The top swells into a shell, the bottom into a drop; ball feet and finials at the corners.
    crest = disc(112, 28, 29, 25)
    wings = poly([(20, 27), (50, 25), (78, 14), (112, 6), (146, 14), (174, 25), (204, 27), (204, 44), (20, 44)])
    drop = poly([(74, 287), (150, 287), (130, 299), (112, 308), (94, 299)]) | disc(112, 296, 13)
    full = body | wings | crest | drop
    out = edt(full)
    hole = ogee_hole()
    din = ndi.distance_transform_edt(~hole)
    # The field: enamel over rays struck from the window's middle, each ray turning its own way in the light.
    cx, cy = 112, 132
    a = angle(cx, cy)
    ray = np.floor(a * 56)
    saw = (a * 56) % 1.0
    ph = (ray * .381966) % 1.0
    tan = (-np.sin(a * 2 * math.pi), np.cos(a * 2 * math.pi))
    tilt = (saw - .5) * .9
    f.put(full, -2.0, 'enamel', None, -.12 + .12 * (saw > .5) - np.clip(1 - din / 60.0, 0, 1) * -.10, .95, a, (tan[0] * tilt, tan[1] * tilt))
    # The outer moulding and a row of pearls inside it.
    rim = full & (out <= 6.5)
    f.put(rim, 0.0, 'gold', np.where(rim, np.sqrt(np.clip(1 - ((out - 3.4) / 3.7) ** 2, 0, 1)) * 5.5, 0), .04, .12, a * 2, k=1.05)
    groove = full & (out > 6.5) & (out <= 7.6)
    f.put(groove, -2.0, 'dark', None, -.3)
    # Pearls: walked along the line 10 px inside the edge.
    ring = full & (np.abs(out - 10.0) <= .71)
    pts = np.argwhere(ring) - (0, ROOM)
    if len(pts):
        ang = np.arctan2(pts[:, 0] - 156, pts[:, 1] - 112)
        order = np.argsort(ang)
        last = None
        for i in order:
            p = pts[i]
            if last is None or np.hypot(*(p - last)) >= 6.0:
                last = p
                m = disc(p[1] + .5, p[0] + .5, 2.3)
                hh = np.sqrt(np.clip(1 - ((xx - p[1]) ** 2 + (yy - p[0]) ** 2) / 2.9 ** 2, 0, 1)) * 2.4
                f.under(m, 1.6, .25)
                f.put(m, -1.0, 'gold', hh, .12, k=1.25, soft=0)
    # Filigree in the spandrels: scrolls ending in small leaves.
    def scroll(cx0, cy0, sx):
        m = lines([[(112 + sx * (x - 112), y) for x, y in curl(cx0, cy0, 11, 2.5, 200, 560)],
                   [(112 + sx * (x - 112), y) for x, y in [(cx0 - 10.5, cy0 - 3.5), (cx0 - 9, cy0 + 12), (cx0 - 3, cy0 + 24), (cx0 - 2, cy0 + 34)]],
                   [(112 + sx * (x - 112), y) for x, y in curl(cx0 + 20, cy0 - 9, 6.5, 1.5, 150, 430)],
                   [(112 + sx * (x - 112), y) for x, y in [(cx0 - 2, cy0 - 11), (cx0 + 8, cy0 - 14), (cx0 + 14.5, cy0 - 6)]]], 2.6)
        return m
    fil = (scroll(50, 62, 1) | scroll(50, 62, -1)) & full & (din > 7) & (out > 12)
    f.under(fil, 2.4, .42)
    f.put(fil, 0.0, 'gold', rod(fil, 2.4), .10, k=1.15)
    # The arch's moulding: a thick rounded band with a bead at the tip.
    band = (din > 0) & (din <= 7.0) & (yy < 236)
    f.under(band, 4.0, .45)
    f.put(band, 1.0, 'gold', np.where(band, np.sqrt(np.clip(1 - ((din - 3.6) / 3.8) ** 2, 0, 1)) * 5.5, 0), .04, k=1.05)
    ln = (np.abs(din - 7.4) < .6) & (yy < 236)
    f.put(ln, 1.0, 'dark', None, -.35)
    f.cut_window(hole)
    # Twisted columns on both sides, standing well out of the plane.
    for sx in (-1, 1):
        cxn = 112 + sx * 77
        m = (np.abs(xx + .5 - cxn) < 7.0) & (yy >= 112) & (yy < 226)
        f.under(m, 4.5, .5, 1, 1)
        u = (xx + .5 - cxn) / 7.0
        tw = (yy * .105 + u * .55 * 1.0) % 1.0
        hh = np.sqrt(np.clip(1 - u * u, 0, 1)) * 8.0 * m
        nx = u * 1.25
        ny = np.where(tw < .22, 1.3, np.where(tw > .78, -1.3, (0.5 - tw) * .5))
        nx = nx + np.where(tw < .22, -.5, np.where(tw > .78, .5, 0))
        f.put(m, 1.0, 'gold', hh, np.where((tw < .1) | (tw > .9), -.42, .06), n=(nx, ny))
        f.z[m] = np.round((1.0 + hh)[m])
        for (y0, y1, wd) in ((104, 113, 10), (225, 235, 10), (100, 104, 12), (235, 239, 12)):
            b = (np.abs(xx + .5 - cxn) < wd) & (yy >= y0) & (yy < y1)
            f.under(b, 2.5, .4)
            f.put(b, 8.0 if wd == 12 else 6.0, 'gold', dome(b, 2.6, 2.6), .06)
    # The ribbon with the name: it bows downwards and its folded ends stick out past the card.
    bow = lambda x: 5.0 * (1 - ((x - 112) / 100.0) ** 2)
    yb = yy + .5 - bow(xx + .5)
    for sx in (-1, 1):
        u = (xx + .5 - 112) * sx
        tail = (u > 84) & (u < 110) & (yb > 249) & (yb < 270) & ~((u > 100) & (np.abs(yb - 259.5) < (u - 100) * .95))
        f.under(tail, 2.5, .3)
        f.put(tail, 1.0, 'gold', None, -.26, n=(np.full(SIZE, sx * -.35), np.full(SIZE, .1)))
        fold = (u > 84) & (u < 95) & (yb > 263) & (yb < 270) & (u + (yb - 263) * 1.4 < 95)
        f.put(fold, 1.0, 'gold', None, -.62)
    rib = (np.abs(xx + .5 - 112) < 95) & (yb > 242) & (yb < 264)
    f.under(rib, 4.0, .5)
    u = (xx + .5 - 112) / 95.0
    f.put(rib, 9.0, 'gold', dome(rib, 2.0, 1.6), .0, .1, u, n=None)
    inn = shrink(rib, 2.6)
    f.put(inn, 9.0, 'enamel', None, -.42, .30, u * 2 + yb / 40.0, n=(u * .35, np.zeros(SIZE)))
    f.shade(inn & ~np.roll(inn, 1, 0), -.2)
    pips(f, 4, 112, 283, 'gold', base=2.5)
    # The crest: a shell of rays round the category's medal.
    a2 = angle(112, 32)
    sh = crest & (yy < 40)
    f.under(crest & (yy < 46), 4.0, .45)
    fl = (a2 * 26) % 1.0
    r2 = np.hypot(xx + .5 - 112, yy + .5 - 30)
    f.put(sh, 3.0, 'gold', dome(sh, 3.0, 3.0), np.where(np.abs(fl - .5) > .38, -.42, .06), k=1.0, n=None)
    k = (fl - .5) * 1.6
    f.nx[sh] += (-np.sin(a2 * 2 * math.pi) * k)[sh] * .8
    f.ny[sh] += (np.cos(a2 * 2 * math.pi) * k)[sh] * .8
    medal(f, cat, 112, 33, 19, 'gold', 7.0, .6, 2)
    for cxn in (X0 + 5, X1 - 5):
        for cyn, rr in ((26, 7.5), (289, 7.0)):
            m = disc(cxn, cyn, rr)
            f.under(m, 2.5, .4)
            hh = np.sqrt(np.clip(1 - ((xx + .5 - cxn) ** 2 + (yy + .5 - cyn) ** 2) / (rr + .5) ** 2, 0, 1)) * 6.5
            f.put(m, 2.0, 'gold', hh, .05, k=1.35, soft=0)
    m = disc(112, 300, 6.4)
    f.under(m, 2.5, .4)
    dd = np.hypot(xx + .5 - 112, yy + .5 - 300)
    f.put(m, 3.0, 'gold', dome(m, 2.5, 2.5), .05)
    g = disc(112, 300, 3.9)
    f.put(g, 5.0, 'crystal', (1 - (dd / 4) ** 2) * 3, .22, .6, .3, k=1.4, soft=0)
    f.outline(-.25, 1.5)
    return f
