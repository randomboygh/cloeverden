"""Writes the fitted figure for the Godot view (tools/voxel_man_view.gd): OUT/voxel_man.json with every voxel
(position, normal, openness, material, tone steps, outline class) and the camera, light, steps and palette."""
import os
import sys
import json
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lookdev as L
from sheet import load_model

if __name__ == '__main__':
    m, P, cfg = load_model()
    occ = m['occ']
    head = m['head'] if 'head' in m else L.HEADV
    X, Y, Z = [c.reshape(-1) for c in L.centres()]
    vox = []
    for v in np.nonzero(occ.reshape(-1))[0]:
        n = m['nrm'][v]
        vox.append([float(X[v]), float(Y[v]), float(Z[v]), round(float(n[0]), 5), round(float(n[1]), 5), round(float(n[2]), 5),
                    round(float(m['open'][v]), 5), int(m['mat'][v]), int(bool(head[v])), int(m['cls'][v])])
    out = {
        'w': L.W, 'h': L.H, 'k': L.K, 'eps': L.EPS,
        'light': L.light_vec(P['az'], P['el']).tolist(), 'ao': float(P['ao']),
        'th_head': sorted(map(float, P['th_head'])), 'th_body': sorted(map(float, P['th_body'])),
        'ramp_head': L.RAMP_HEAD, 'ramp_body': L.RAMP_BODY,
        'flat': {str(k): v for k, v in L.FLAT_IDX.items()},
        'outline': [L.IDX['o'], L.IDX['O']],
        'palette': [list(L.PAL[c]) for c in L.CH],
        'voxels': vox,
    }
    json.dump(out, open(L.OUT + '/voxel_man.json', 'w'))
    print('voxels', len(vox))
