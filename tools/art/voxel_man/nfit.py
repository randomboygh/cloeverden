"""Per-voxel normals (a normal map) fitted so the light gives each view's tone, kept near the shape's own."""
import os
import sys, json
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lookdev as L
import fit as F
from sheet import load_model


def sphere(n=6000):
    i = np.arange(n) + 0.5
    phi = np.arccos(1 - 2 * i / n)
    th = np.pi * (1 + 5 ** 0.5) * i
    return np.stack([np.cos(th) * np.sin(phi), np.cos(phi), np.sin(th) * np.sin(phi)], -1)


def fit_normals(m, P, geo, max_dev=70.0):
    cand = sphere()
    L_ = L.light_vec(P['az'], P['el'])
    cons = {}   # voxel -> list of (light in figure frame, extra, lo, hi)
    for a, c in F.views.items():
        flat, _ = m['hits'][a]
        ca, sa = np.cos(np.radians(a)), np.sin(np.radians(a))
        Lm = np.array([L_[0] * ca - L_[2] * sa, L_[1], L_[0] * sa + L_[2] * ca])
        extra = P['ao'] * (m['open'] - 0.5) - (P['sh'] * L.shadows(m['occ'], a, L_) if P['sh'] > 0 else 0)
        for j, i in zip(*np.nonzero(flat >= 0)):
            v = flat[j, i]
            ramp, th = (L.RAMP_HEAD, np.sort(P['th_head'])) if L.HEADV[v] else (L.RAMP_BODY, np.sort(P['th_body']))
            if c[j, i] not in ramp:
                continue
            r = ramp.index(c[j, i])
            lo = th[r - 1] if r > 0 else -9.0
            hi = th[r] if r < len(th) else 9.0
            cons.setdefault(v, []).append((Lm, float(np.asarray(extra)[v]) if np.ndim(extra) else 0.0, lo, hi))
    nrm = m['nrm'].copy()
    cosmax = np.cos(np.radians(max_dev))
    for v, cs in cons.items():
        Ls = np.array([q[0] for q in cs]); ex = np.array([q[1] for q in cs])
        lo = np.array([q[2] for q in cs]); hi = np.array([q[3] for q in cs])
        val = cand @ Ls.T + ex[None, :]
        ok = ((val > lo[None, :]) & (val <= hi[None, :])).sum(1)
        near = cand @ geo[v]
        ok = np.where(near >= cosmax, ok, -1)
        best = ok.max()
        pick = np.argmax(np.where(ok == best, near, -9))
        cur = ((geo[v] @ Ls.T + ex > lo) & (geo[v] @ Ls.T + ex <= hi)).sum()
        if best > cur:
            nrm[v] = cand[pick]
    return nrm


if __name__ == '__main__':
    os.environ['GEO'] = '1'   # start from the shape's own normals, not an earlier fit
    m, P, cfg = load_model()
    m['hits'] = {a: L.render_hits(m['occ'], a) for a in F.views}
    geo = m['nrm'].copy()
    s0, _ = F.evaluate(m, P)
    for dev in (30, 50, 70, 90):
        m['nrm'] = fit_normals(m, P, geo, dev)
        F.fit_flats(m, P, allow=(L.FLAT_W, L.FLAT_E, L.FLAT_O))
        s1, imgs = F.evaluate(m, P)
        print('max normal turn', dev, 'deg: match', s0, '->', s1, 'of 532', flush=True)
    np.save(L.OUT + '/nrm.npy', m['nrm'])
    np.savez(L.OUT + '/model.npz', occ=m['occ'], mat=m['mat'], cls=m['cls'], nrm=geo)
