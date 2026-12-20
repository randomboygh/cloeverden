"""Compares the Godot view's pictures (tools/voxel_man_view.gd) with the prototype's render and the sprite:
compare.py <godot out dir> [turns]: per turn, pixels where Godot differs from the prototype, and from the sprite."""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lookdev as L
from sheet import load_model

if __name__ == '__main__':
    m, P, cfg = load_model()
    views = L.load_views(L.REF)
    turns = [float(a) for a in sys.argv[2:]] or [0.0, 90.0, 180.0, -90.0]
    for a in turns:
        g = np.array(Image.open(os.path.join(sys.argv[1], 'turn-%03d.png' % int(round(a % 360)))).convert('RGB'))
        py = L.RGB[L.shade(m, P, a)]
        d = (g != py).any(-1)
        line = f'turn {a:6.1f}: Godot vs prototype {int(d.sum())} px'
        if a in views:
            ref = L.RGB[views[a]]
            line += f', Godot vs sprite {int((g != ref).any(-1).sum())} px'
        print(line)
        if d.any():
            for j, i in zip(*np.nonzero(d)):
                print('   ', j, i, 'godot', tuple(g[j, i]), 'prototype', tuple(py[j, i]))
