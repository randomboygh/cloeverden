"""The bushes grown as grow.py grows the trees: stems out of one foot arching over, twigs on them, a small spray of real
leaves on each twig's end; written in export_bush.py's format.  python3 grow_bush.py <repo> [keys]"""
import math, os, random, sys
import numpy as np
import export_p3d as E, export_bush as EB, p3d_bush as PB, p3d_ball as PBALL, where
import grow as G
from grow import Limb, Tree, UP, az, unit, side

# stems: how many; H, W: its height and half width, px; el: how steeply its stems rise; lift: how they bend over (- down);
# twigs: on each stem; gap: between sprays; low: no leaves under; r: a stem's radius
HABIT = {
    'raspberry': dict(stems=11, H=17.6, W=5.3, el=(1.05, 1.45), lift=(-.02, -.085), twigs=7, gap=3.5, max=62, low=4.5, r=.62),
    'currant': dict(stems=10, H=14.1, W=5.6, el=(.85, 1.4), lift=(.0, -.03), twigs=7, gap=3.3, max=56, low=4.5, r=.72),
    'rosehip': dict(stems=12, H=15.4, W=6.1, el=(.8, 1.4), lift=(-.01, -.11), twigs=8, gap=3.4, max=66, low=3.5, r=.68),
    'blueberry': dict(stems=14, H=8.4, W=4.8, el=(.45, 1.4), lift=(.03, .02), twigs=6, gap=2.9, max=54, low=2.5, r=.5),
    'shrub': dict(stems=11, H=12.3, W=5.3, el=(.6, 1.45), lift=(.02, -.02), twigs=7, gap=3.4, max=58, low=4.5, r=.62),
    'viburnum': dict(stems=9, H=19.4, W=6.1, el=(.95, 1.45), lift=(.0, -.035), twigs=8, gap=3.4, max=70, low=5.5, r=.85),
    'cocoa': dict(H=47, W=12.5, gap=5.4, max=70)}
JUNIPER = dict(H=16.7, W=8)

def grow(key, v):
    o = HABIT[key]; rng = random.Random(sum(map(ord, key)) * 5 + 41 * v); t = Tree(); a0 = rng.uniform(0, 6.28); H, W = o['H'], o['W'] * (.95 + .1 * v)
    if key == 'cocoa':
        tr = Limb([0, -2, 0], UP + az(a0, 0) * .05, H * .66, 2.1, 1.5, rng, wander=.03, kind='trunk'); t.limbs.append(tr); stems = []
        for i in range(6):
            stems.append(Limb(tr.at(1 if i < 4 else .78), az(a0 + i * 2.4 + rng.uniform(-.3, .3), rng.uniform(.45, .8)), W * rng.uniform(.85, 1.05), 1.0, .45, rng, lift=-.005, lift2=-.03, wander=.08))
        t.limbs += stems; n = 7
    else:
        stems = []; n = o['twigs']
        for i in range(o['stems']):
            f = (i + rng.uniform(0, .8)) / o['stems']; a = a0 + i * 2.399 + rng.uniform(-.3, .3); el = o['el'][1] + (o['el'][0] - o['el'][1]) * f
            L = (H * (1 - f) + math.hypot(W, H * .62) * f) * rng.uniform(.72, 1.22) * 1.06
            stems.append(Limb(az(a, 0) * rng.uniform(.6, 2.0) - UP * 1.5, az(a, el), L, o['r'], .3, rng, lift=o['lift'][0], lift2=o['lift'][1], wander=.07, taper=.7, wave=6))
        t.limbs += stems
    for b in stems:
        for j in range(n):
            u = .28 + .70 * (j + rng.uniform(.1, .8)) / n; dd = b.dir(u)
            tw = Limb(b.at(u), unit(dd * .6 + side(dd, rng.uniform(-.4, 1.2) if j % 2 else math.pi - rng.uniform(-.4, 1.2))), rng.uniform(2.5, 4.5) * (1.9 if key == 'cocoa' else 1), .42, .3, rng, lift=-.02, wander=.1)
            t.twigs.append(tw); t.tips.append((tw.at(1), 1.0))
        t.tips.append((b.at(1), 1.2)); t.tips.append((b.at(.6), .7))
    c = np.array([0, H * (.38 if key != 'cocoa' else .72), 0]); low = o.get('low', H * .5)
    tips = sorted(((float(np.linalg.norm((p - c) * [1, .9, 1])) * w * rng.uniform(.85, 1.15), tuple(p)) for p, w in t.tips if p[1] > low and math.hypot(p[0], p[2]) < W * 1.2), reverse=True)
    got = []
    for _, p in tips:
        p = np.array(p)
        if len(got) < o['max'] and not any(np.linalg.norm(p - q) < o['gap'] for q in got): got.append(p)
    return t, got, c, stems

# The plain shrub in the raspberry's leaves: the shader tells 16 leaf styles apart, and the pine took the 16th.
SHARED = {'shrub': 'raspberry'}

def sheet(key):
    """[POOL plain sprays, POOL with berries]: codes."""
    spec = PB.BUSHES[key]; berried = spec['berries'] is not None; rows = PB.POOL // 8; S = G.S; n = PB.leaf_pool(spec)
    out = EB.cuts(key)[0].copy() if 'pods' in spec else np.zeros(((2 if berried else 1) * rows * S, 8 * S, 4), np.uint8)
    rng = random.Random(sum(map(ord, key))); rb = random.Random(5 + len(key))
    for i in range(n):
        r, k = divmod(i, 8); cx = 13 if k < 4 else 16; im = G.spray(key, rng, cx); im[..., 3] &= 255 - 32
        im[(im[..., 3] & 16) == 0] = 0
        out[r * S:(r + 1) * S, k * S:(k + 1) * S] = im
        if berried:
            Y, X = np.nonzero(im[..., 3] & 16); px = im[Y, X].copy()
            if 'pods' not in spec: EB.berry_codes(px, X, Y, np.ones(len(X), bool), spec.get('hips', False), rb, spec.get('bunch', False))
            b = im.copy(); b[Y, X] = px; out[(rows + r) * S:(rows + r + 1) * S, k * S:(k + 1) * S] = b
    return out, [0, 0, S, 13, 14, (2 if berried else 1) * PB.POOL]

def tubes_of(ls):
    out = []; rng = random.Random(4)
    for l in ls:
        idx = E.rings_fit(l.P, l.R, .9, .9)
        if len(idx) < 2: continue
        out += E.tube_quads(l.P[idx], l.R[idx], 5 if l.kind == 'trunk' else 3, along0=float(rng.randrange(60)), wide=True)
    return out
def look(key, v):
    spec = PB.BUSHES[key]; t, got, c, stems = grow(key, v); rng = random.Random(3 + v); cards = []; last = -1
    k_ = max(1, min(4095, 1))
    for p in got:
        n = unit(unit((p - c) * [1, 1.15, 1]) + UP * .22 + np.array([rng.gauss(0, .5), rng.gauss(0, .3), rng.gauss(0, .5)])); m = rng.randrange(PB.leaf_pool(spec))
        while m == last: m = rng.randrange(PB.leaf_pool(spec))
        last = m; r, k = divmod(m, 8); berry = spec['berries'] is not None and rng.random() < spec['share'] * 1.6
        cards.append([*p, *n, EB.LEAF_BIT * (1 + r) + k + (EB.BERRY_BIT if berry else 0), .15 if key != 'cocoa' else .07])
    P = np.array(got); grow_ = G.LEAF[key]['reach'] * .75 + 1
    if 'pods' in spec:
        import types
        wood = [types.SimpleNamespace(C=l.P, r=l.R) for l in t.limbs]
        for j, (p, way) in enumerate(PB.pods_of(spec, wood, 11 + 7 * v)):
            r, k = divmod(PB.leaf_pool(spec) + j % len(PB.PODS), 8); cards.append([*p, *way, EB.LEAF_BIT * (1 + r) + k + EB.BERRY_BIT, .02])
    # the dark inside, small: the ground must not show through its middle
    core = []
    if key != 'cocoa':
        R = float(np.hypot(P[:, 0], P[:, 2]).mean()) * .32; y = float(P[:, 1].mean()); core = G.ball(np.array([0, y * .82, 0]), R, y * .55 / R, y * .6 / R, 8, 5)
    else:
        for s in stems[:4]: core += G.ball(s.at(.72) + UP, 4.6, .6, .5)
    A = P; tw = [x for x in t.twigs if np.linalg.norm(A - x.at(1), axis=1).min() < 4.5]
    return dict(size=1.0, variant=v, cards=cards, core=core, tubes=tubes_of(t.limbs + (tw[::3])), reach=E.tight_spheroid(P, grow=grow_))

def juniper(v):
    """Upright flames of needles, leaning apart, one the tallest, the low ones sprawling."""
    rng = random.Random(61 + 9 * v); H, W = JUNIPER['H'], JUNIPER['W']; fr = []; stems = []; a0 = rng.uniform(0, 6.28)
    for i in range(7):
        a = a0 + i * 2.399; q = i / 6; L = H * (1 - .52 * q) * rng.uniform(.92, 1.05); el = 1.50 - .62 * q
        st = Limb(az(a, 0) * (1.5 + 2.6 * q) - UP * 1.5, az(a, el), L * .8, .5, .3, rng, lift=.03, wander=.03); stems.append(st)
        n = int(8 + 5 * (1 - q))
        for j in range(n):
            u = .12 + .82 * j / n; b = a + rng.uniform(-1.9, 1.9) + j * 2.4; d = unit(st.dir(u) * 1.15 + az(b, .05) * (1.0 - .45 * u))
            fr.append((st.at(u), d, (9.5 - 2.6 * u) * rng.uniform(.88, 1.12)))
        fr.append((st.at(.86), st.dir(1), 7.5))
    cards = []; tips = np.array([r + w * l for r, w, l in fr]); reach = float(np.hypot(tips[:, 0], tips[:, 2]).max()); hi = float(tips[:, 1].max()); cen = np.array([0, .45 * hi, 0]); rb = random.Random(v)
    for root, way, ln in fr:
        e = np.cross(way, UP); e = e / max(np.linalg.norm(e), 1e-6)
        if abs(way[1]) > .995: way = unit(way + [.12, 0, 0]); e = unit(np.cross(way, UP))
        o = [int(np.clip(round(float(x)), -128, 127)) for x in np.linalg.solve(np.stack([way, e, UP], 1), cen - root)]
        cards.append([*root, *way, ln / 32 * 1.0, 0.0, int(round(2 * reach)), int(round(reach + hi)), *o, EB.BERRY_BIT if rb.random() < PB.BUSHES['juniper']['share'] else 0])
    core = G.ball(np.array([0, hi * .30, 0]), reach * .24, hi * .30 / (reach * .24), .6, 8, 5)
    pts = [r + w * l * u for r, w, l in fr for u in (0, .5, 1)]
    return dict(size=1.0, variant=v, cards=cards, core=core, tubes=tubes_of(stems), reach=E.tight_spheroid(np.array(pts), grow=3.0))

def write(repo, key):
    path = os.path.join(where.folder(repo, key, 'bush'), 'volume.yaml'); old = open(os.path.join(where.folder(repo, key, 'bush'), 'volume.yaml')).read().split('\n')
    keep = {k: next((x for x in old if x.startswith(k + ':')), None) for k in ('ramp', 'evergreen', 'light')}
    if key == 'juniper': codes, place = G.frond('juniper'); looks = [juniper(v) for v in range(2)]
    else: codes, place = sheet(SHARED.get(key, key)); looks = [look(key, v) for v in range(2)]
    h, w = codes.shape[:2]; out = np.zeros((h + 1, w, 4), np.uint8); out[:h] = codes; out[h, 0] = (3, 0, 0, 255)
    L = ['# grown by grow_bush.py', 'codes: [%d, %d, "%s"]' % (w, h + 1, E.b64(out))]
    L += ['%s: [%s]' % ('frond' if key == 'juniper' else 'modules', ', '.join('%g' % round(float(x), 4) for x in place))]
    if key != 'juniper': L += ['style: bush3_%s' % SHARED.get(key, key), 'lift: %.4f' % ((G.LEAF[SHARED.get(key, key)]['reach'] * .75 + 1.5) / PBALL.LEAF_R)]
    L += [x for x in (keep['light'], keep['evergreen']) if x] + ['bark: [0, %d, 1, 1]' % h, keep['ramp'], 'looks:']
    for i, lk in enumerate(looks):
        a = EB.vertices(lk, 1000 * i + 7)
        L += ['  - size: 1.00', '    variant: %d' % i, '    reach: [%s]' % ', '.join('%.3f' % (x / E.TEX) for x in lk['reach']), '    quads: %d' % (len(lk['cards']) + len(lk['core']) + len(lk['tubes'])),
              '    cards: %d' % len(lk['cards']), '    tubes: %d' % len(lk['tubes'])] + ['    %s: "%s"' % (n, E.f32(q)) for n, q in zip(('pos', 'nrm', 'uv', 'custom'), a)]
        print(key, i, ' 1.0 ', 'cards', len(lk['cards']), 'core', len(lk['core']), 'tubes', len(lk['tubes']), 'reach', [round(float(x)) for x in lk['reach']])
    open(path, 'w').write('\n'.join(L) + '\n')
if __name__ == '__main__':
    for key in (sys.argv[2] if len(sys.argv) > 2 else 'raspberry,currant,rosehip,blueberry,shrub,viburnum,cocoa,juniper').split(','): write(os.path.abspath(sys.argv[1]), key)
