"""Fits every voxel's look at once: its material (skin lit by the head's or the body's tone steps, eye white,
eye dark, line) and, for skin, its normal (a normal map), so that the light gives each view's pixel; the
normal nearest the shape's own wins among equals, which keeps the turns between the views smooth.
The tone steps are fixed and even, the light is searched on a grid. Writes OUT/model.npz, fit.json, nrm.npy."""
import os
import sys
import json
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lookdev as L
import shape as S
from nfit import sphere

EYES = [L.IDX['w'], L.IDX['e']]
EYE_WEIGHT = float(os.environ.get('EYE_WEIGHT', '3'))
TH_HEAD = np.array([-0.6, -0.2, 0.2, 0.6])
TH_BODY = np.array([-1 / 3, 1 / 3])
views = L.load_views(L.REF)


# The eyes: the sprite's side view shows each eye on the side of the head (white behind, dark in front) a row
# higher than the front view shows it on the face. Where the round head lacks the voxel at the front corner
# beside an eye, the front view sees the side eye's dark voxel at the face's edge and the side view sees the
# front eye's white voxel; a voxel at the corner (skin) keeps the two eyes apart, each seen by its own view.
# And one over the side eye's dark voxel, or the side view sees that voxel's top too (a dark pixel above the eye).
EYE_CORNERS = [(sx * 3.5, y, 3.5) for sx in (-1, 1) for y in (8.5, 9.5)]


def geometry():
    sh = S.load()
    occ, part = S.voxelize(sh)
    X, Y, Z = L.centres()
    for c in EYE_CORNERS:
        v = (int(round(c[0] - 0.5 + L.G / 2)), int(round(c[1] - 0.5 + L.YOFF)), int(round(c[2] - 0.5 + L.G / 2)))
        assert abs(X[v] - c[0]) < 1e-6 and abs(Y[v] - c[1]) < 1e-6 and abs(Z[v] - c[2]) < 1e-6
        if not occ[v]:
            occ[v] = True
            part[v] = S.PART_ID['head']
    geo = S.part_normals(sh, part)
    return occ, part.reshape(-1), geo


def seen_by(occ):
    """voxel -> [(view, row, column, sees its top)] of the pixels where a view sees it."""
    out = {}
    hits = {a: L.render_hits(occ, a, faces=True) for a in views}
    for a in views:
        flat, _, top = hits[a]
        fig = L.clean(flat >= 0)
        for j, i in zip(*np.nonzero(fig)):
            out.setdefault(int(flat[j, i]), []).append((a, j, i, bool(top[j, i])))
    return out, hits


def light_in(a, Lc):
    ca, sa = np.cos(np.radians(a)), np.sin(np.radians(a))
    return np.array([Lc[0] * ca - Lc[2] * sa, Lc[1], Lc[0] * sa + Lc[2] * ca])   # camera frame -> figure frame


def solve(occ, geo, seen, Lc, cand):
    """Best material and normal of every seen voxel; returns mat, head (ramp), nrm, matched pixels."""
    n = geo.shape[0]
    mat = np.zeros(n, np.int8)
    head = L.HEADV.copy()
    nrm = geo.copy()
    total = 0
    nears = []
    ramps = ((True, np.array(L.RAMP_HEAD), TH_HEAD), (False, np.array(L.RAMP_BODY), TH_BODY))
    for v, px in seen.items():
        want = np.array([views[a][j, i] for a, j, i, _ in px])
        tops = np.array([t for _, _, _, t in px])
        wt = np.where(np.isin(want, EYES), EYE_WEIGHT, 1.0)  # the eyes count more than a step of skin
        Ls = np.array([light_in(a, Lc) for a, _, _, _ in px])
        vals = cand @ Ls.T                                  # candidates x pixels
        near = cand @ geo[v]
        best = (-1, -9.0, None)                             # (matches, nearness, choice)
        for is_head, ramp, th in ramps:
            tone = ramp[np.searchsorted(th, vals)]
            ok = ((tone == want[None, :]) * wt[None, :]).sum(1)
            # the head's steps on the head, the body's below: a small preference, not a rule
            pref = 0.25 if is_head == bool(L.HEADV[v]) else 0.0
            score = ok + pref
            k = np.argmax(score * 10 + near)                # most matches, then nearest the shape's normal
            cur = (ok[k] + pref, near[k], ('lit', is_head, k))
            if cur[:2] > best[:2]:
                best = cur
        # a flat colour shows on the voxel's sides; its top keeps the skin's light through the shape's normal
        ramp, th = (np.array(L.RAMP_HEAD), TH_HEAD) if L.HEADV[v] else (np.array(L.RAMP_BODY), TH_BODY)
        top_tone = ramp[np.searchsorted(th, geo[v] @ Ls.T)]
        for f in (L.FLAT_W, L.FLAT_E, L.FLAT_O):
            shown = np.where(tops, top_tone, L.FLAT_IDX[f])
            ok = float(((want == shown) * wt).sum())
            if ok - 0.5 > best[0]:                          # a flat colour only where it clearly wins
                best = (ok - 0.5, -9.0, ('flat', f))
        ch = best[2]
        nears.append(best[1] if ch[0] == 'lit' else 1.0)
        if ch[0] == 'lit':
            head[v] = ch[1]
            nrm[v] = cand[ch[2]]
        else:
            mat[v] = ch[1]
        total += float(best[0])
    # what the light is judged by: the pixels, then how little the normals had to turn (smooth turns)
    return mat, head, nrm, total + 10.0 * float(np.mean(nears))


def classes(occ, hits):
    """Outline class of every voxel by the votes of the outline pixels beside it (1 = the dark outline)."""
    votes = np.zeros((occ.size, 2))
    for a, c in views.items():
        flat = hits[a][0]
        fig = L.clean(flat >= 0)
        ring = ~fig & L.neighbours_any(fig)
        for j, i in zip(*np.nonzero(ring)):
            want = 1 if c[j, i] == L.IDX['O'] else 0
            for dj, di in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                jj, ii = j + dj, i + di
                if 0 <= jj < L.H and 0 <= ii < L.W and fig[jj, ii]:
                    votes[flat[jj, ii], want] += 1
    cls = L.HEADV.astype(np.int8)
    seen = votes.sum(1) > 0
    cls[seen] = (votes[seen, 1] > votes[seen, 0]).astype(np.int8)
    return cls


if __name__ == '__main__':
    occ, part, geo = geometry()
    seen, hits = seen_by(occ)
    cand = sphere(4000)
    best = None
    # The light of the drawing: its highlight is up and left on every view, so the sun stands in front, left, high.
    for az in range(-75, -9, 10):
        for el in range(20, 71, 10):
            Lc = L.light_vec(az, el)
            r = solve(occ, geo, seen, Lc, cand)
            if best is None or r[3] > best[0][3]:
                best = (r, az, el)
    (mat, head, nrm, tot), az, el = best
    print('light az', az, 'el', el, 'skin and eye pixels matched + 10 x normals kept', round(tot, 2), flush=True)
    cand = sphere(12000)
    for daz in (-8, -4, 0, 4, 8):
        for de in (-8, -4, 0, 4, 8):
            r = solve(occ, geo, seen, L.light_vec(az + daz, el + de), cand)
            if r[3] > best[0][3]:
                best = (r, az + daz, el + de)
    (mat, head, nrm, tot), az, el = best
    print('light az', az, 'el', el, 'skin and eye pixels matched + 10 x normals kept', round(tot, 2), flush=True)
    cls = classes(occ, hits)
    P = {'az': float(az), 'el': float(el), 'ao': 0.0, 'sh': 0.0, 'fc': 0.0, 'neck': 0,
         'th_head': TH_HEAD.tolist(), 'th_body': TH_BODY.tolist()}
    json.dump({'p': None, 's_n': 0.0, 's_ao': 2.0, 'P': P}, open(L.OUT + '/fit.json', 'w'))
    np.savez(L.OUT + '/model.npz', occ=occ, mat=mat, cls=cls, nrm=geo, head=head, part=part)
    np.save(L.OUT + '/nrm.npy', nrm)
    m = {'occ': occ, 'nrm': nrm, 'open': L.openness(occ, 2.0), 'mat': mat, 'cls': cls, 'head': head}
    imgs = {a: L.shade(m, {**P, 'th_head': TH_HEAD, 'th_body': TH_BODY}, a, hits=hits[a]) for a in views}
    ok, totp = L.score(views, imgs)
    print('match', ok, 'of', totp)
    for a, c in views.items():
        line = (c == L.IDX['O']) | (c == L.IDX['o']) | (imgs[a] == L.IDX['O']) | (imgs[a] == L.IDX['o'])
        print(' view', a, 'wrong', int(((c != imgs[a]) & ((c != 0) | (imgs[a] != 0))).sum()),
              '| outline pixels wrong', int((line & (c != imgs[a])).sum()))
