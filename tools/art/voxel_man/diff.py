"""Prints each view: the sprite, the render, and where they differ (render char shown)."""
import os
import sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lookdev as L
import fit as F
from sheet import load_model
m, P, cfg = load_model()
for a in (0, -90, 180, 90):
    c = F.views[a]; img = L.shade(m, P, a)
    rows = []
    for j in range(1, 16):
        s1 = ''.join(L.CH[x] for x in c[j, 3:17]); s2 = ''.join(L.CH[x] for x in img[j, 3:17])
        s3 = ''.join((L.CH[img[j, i]] if img[j, i] != c[j, i] else ' ') for i in range(3, 17))
        rows.append(f'{s1}  {s2}  {s3}')
    print('view', a, 'differ', int((c != img).sum()))
    print('\n'.join(rows))
