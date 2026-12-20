"""Sheet: the four sprite views over the four renders, a third row marking the pixels that differ."""
import os
import sys, json
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lookdev as L
import fit as F


def load_model():
    cfg = json.load(open(L.OUT + '/fit.json'))
    z = np.load(L.OUT + '/model.npz')
    occ = z['occ']
    nrm = z['nrm'] if 'nrm' in z else L.normals(occ, cfg['s_n'])
    m = {'occ': occ, 'nrm': nrm, 'open': L.openness(occ, cfg['s_ao']), 'mat': z['mat'], 'cls': z['cls']}
    if 'head' in z:
        m['head'] = z['head']
    if os.path.exists(L.OUT + '/nrm.npy') and os.environ.get('GEO') != '1':
        m['nrm'] = np.load(L.OUT + '/nrm.npy')
    P = {k: (np.array(v) if isinstance(v, list) else v) for k, v in cfg['P'].items()}
    return m, P, cfg


if __name__ == '__main__':
    m, P, cfg = load_model()
    s = 8
    order = [0, -90, 180, 90]
    sheet = Image.new('RGB', (4 * L.W * s + 3 * 4, 3 * L.H * s + 2 * 4), (30, 30, 30))
    for k, a in enumerate(order):
        c = F.views[a]
        img = L.shade(m, P, a)
        diff = np.where(c != img, img, 0)
        dimg = L.to_rgb(c, s).convert('L').convert('RGB')
        dimg = Image.blend(dimg, Image.new('RGB', dimg.size, (0, 0, 0)), 0.6)
        red = np.zeros((L.H * s, L.W * s), bool)
        red[np.kron(c != img, np.ones((s, s), bool))] = True
        arr = np.array(dimg)
        arr[red] = np.array(L.to_rgb(img, s))[red]
        for r, im in enumerate([L.to_rgb(c, s), L.to_rgb(img, s), Image.fromarray(arr)]):
            sheet.paste(im, (k * (L.W * s + 4), r * (L.H * s + 4)))
    sheet.save(sys.argv[1])
