"""Fits the light, the tone steps, the outline classes and the few flat voxels of the look-dev figure."""
import sys, json, itertools, os
BASIC = os.environ.get('BASIC') == '1'   # light, rims off, no neck rule, no weights (the 82% run)
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lookdev as L

rng = np.random.default_rng(1)
views = L.load_views(L.REF)


SHAPE = os.environ.get('SHAPE') == '1'   # the rounded parts of shape.py instead of the visual hull


def make(p, s_n, s_ao):
    if SHAPE:
        import shape as S
        sh = S.load()
        occ, part = S.voxelize(sh)
        geo = S.part_normals(sh, part)
        # The parts' own normals, eased a little toward the whole figure's (s_n: how much)
        nrm = geo + s_n * L.normals(occ, 1.2)
        nrm /= np.maximum(np.linalg.norm(nrm, axis=-1, keepdims=True), 1e-9)
        m = {'occ': occ, 'nrm': nrm, 'open': L.openness(occ, s_ao), 'part': part.reshape(-1)}
    else:
        occ = L.hull(views, p)
        m = {'occ': occ, 'nrm': L.normals(occ, s_n), 'open': L.openness(occ, s_ao)}
    m['mat'] = np.zeros(L.G ** 3, np.int8)
    m['cls'] = L.HEADV.astype(np.int8)
    m['hits'] = {a: L.render_hits(occ, a) for a in views}
    return m


def evaluate(m, P):
    imgs = {a: L.shade(m, P, a, hits=m['hits'][a]) for a in views}
    return L.score(views, imgs, not BASIC)[0], imgs


def rand_p():
    return {'az': rng.uniform(-80, 20), 'el': rng.uniform(0, 80), 'ao': rng.uniform(0, 3), 'sh': rng.choice([0, rng.uniform(0, 1.5)]), 'fc': 0.0 if BASIC else rng.uniform(0, 1.5), 'neck': 0 if BASIC else int(rng.integers(0, 2)),
            'th_head': np.sort(rng.uniform(-1, 1.5, 4)), 'th_body': np.sort(rng.uniform(-1, 1.5, 2))}


def refine(m, P, best, rounds=4):
    keys = ['az', 'el', 'ao', 'sh'] + ([] if BASIC else ['fc', 'neck']) + [('th_head', i) for i in range(4)] + [('th_body', i) for i in range(2)]
    stepv = {'az': 8, 'el': 8, 'ao': 0.3, 'sh': 0.2, 'fc': 0.2, 'neck': 1, 'th': 0.08}
    for r in range(rounds):
        for key in keys:
            for d in (-2, -1, -0.5, 0.5, 1, 2):
                Q = {k: (v.copy() if isinstance(v, np.ndarray) else v) for k, v in P.items()}
                if isinstance(key, tuple):
                    Q[key[0]][key[1]] += d * stepv['th']
                else:
                    if key == 'neck':
                        Q[key] = 1 - Q[key]
                    else:
                        Q[key] = max(0.0, Q[key] + d * stepv[key]) if key in ('ao', 'sh', 'fc') else Q[key] + d * stepv[key]
                s, _ = evaluate(m, Q)
                if s > best:
                    best, P = s, Q
        for k in stepv:
            stepv[k] *= 0.6
    return P, best


def fit_classes(m, P):
    """Outline class per voxel by the votes of the outline pixels beside it."""
    votes = np.zeros((L.G ** 3, 2))
    for a, c in views.items():
        flat, _ = m['hits'][a]
        fig = flat >= 0
        ring = ~fig & L.neighbours_any(fig)
        for j, i in zip(*np.nonzero(ring)):
            want = 1 if c[j, i] == L.IDX['O'] else 0
            for dj, di in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                jj, ii = j + dj, i + di
                if 0 <= jj < L.H and 0 <= ii < L.W and flat[jj, ii] >= 0:
                    votes[flat[jj, ii], want] += 1
    seen = votes.sum(1) > 0
    m['cls'][seen] = (votes[seen, 1] > votes[seen, 0]).astype(np.int8)


def fit_flats(m, P, allow=(L.FLAT_W, L.FLAT_E, L.FLAT_H, L.FLAT_O), penalty=0.5):
    """A voxel takes a flat colour only where that matches more pixels of the views than its light does."""
    gain = {}
    m['mat'][:] = L.LIT
    _, imgs = evaluate(m, P)
    for a, c in views.items():
        flat, _ = m['hits'][a]
        for j, i in zip(*np.nonzero(flat >= 0)):
            v = flat[j, i]
            g = gain.setdefault(v, {L.LIT: 0, **{f: 0 for f in allow}})
            wt = 3 if c[j, i] in (L.IDX['w'], L.IDX['e'], L.IDX['O'], L.IDX['o']) else 1
            g[L.LIT] += wt * (imgs[a][j, i] == c[j, i])
            for f in allow:
                g[f] += wt * (L.FLAT_IDX[f] == c[j, i])
    n = 0
    for v, g in gain.items():
        best = max(allow, key=lambda f: g[f])
        if g[best] - penalty > g[L.LIT] and (best not in (L.FLAT_W, L.FLAT_E) or L.HEADV[v]):
            m['mat'][v] = best
            n += 1
    return n


if __name__ == '__main__':
    results = []
    combos = itertools.product([2.0, 2.5, 3.0, None] if BASIC else [2.5, 3.0, None], [0.8, 1.2, 1.6] if BASIC else [1.0, 1.4], [1.5, 2.5])
    if SHAPE:
        combos = itertools.product([None], [0.0, 0.5, 1.0], [1.5, 2.5])
    for p, s_n, s_ao in combos:
        m = make(p, s_n, s_ao)
        best, P = -1, None
        for t in range(400):
            Q = rand_p()
            s, _ = evaluate(m, Q)
            if s > best:
                best, P = s, Q
        P, best = refine(m, P, best)
        results.append((best, p, s_n, s_ao, P))
        print('p', p, 's_n', s_n, 's_ao', s_ao, 'lit only:', best, flush=True)
    results.sort(key=lambda r: -r[0])
    best, p, s_n, s_ao, P = results[0]
    m = make(p, s_n, s_ao)
    tot = L.score(views, {a: L.shade(m, P, a, hits=m['hits'][a]) for a in views})[1]
    fit_classes(m, P)
    s1, _ = evaluate(m, P)
    P, s1 = refine(m, P, s1, 3)
    nflat = fit_flats(m, P, allow=(L.FLAT_W, L.FLAT_E, L.FLAT_O))
    s2, imgs = evaluate(m, P)
    P, s2 = refine(m, P, s2, 3)
    nflat = fit_flats(m, P, allow=(L.FLAT_W, L.FLAT_E, L.FLAT_O))
    s2, imgs = evaluate(m, P)
    print('best shape p', p, 's_n', s_n, 's_ao', s_ao)
    print('plain match', L.score(views, imgs)[0], '| weighted: lit only', best, '| + outline classes', s1, '| + flat voxels', s2, 'of', tot, '| flat voxels', nflat)
    for a, c in views.items():
        mm = (c != 0) | (imgs[a] != 0)
        print(' view', a, 'match', int((mm & (c == imgs[a])).sum()), 'of', int(mm.sum()),
              '| outline px wrong', int(((c == L.IDX['O']) | (c == L.IDX['o']) | (imgs[a] == L.IDX['O']) | (imgs[a] == L.IDX['o'])).__and__(c != imgs[a]).sum()))
    P = {k: (v.tolist() if isinstance(v, np.ndarray) else float(v)) for k, v in P.items()}
    json.dump({'p': p, 's_n': s_n, 's_ao': s_ao, 'P': P}, open(L.OUT + '/fit.json', 'w'))
    np.savez(L.OUT + '/model.npz', occ=m['occ'], mat=m['mat'], cls=m['cls'], nrm=m['nrm'])
