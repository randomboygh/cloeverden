"""GIF of the look-dev figure turning round (the prototype renderer), with the four sprite views beside it."""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lookdev as L
import fit as F
from sheet import load_model

m, P, cfg = load_model()
s, steps = 10, int(sys.argv[2]) if len(sys.argv) > 2 else 32
refs = Image.new('RGB', (2 * L.W * s // 2, 2 * L.H * s // 2), (160, 194, 84))
for k, a in enumerate((0, -90, 180, 90)):
    refs.paste(L.to_rgb(F.views[a], s // 2), ((k % 2) * L.W * s // 2, (k // 2) * L.H * s // 2))
frames = []
for i in range(steps):
    a = 360.0 * i / steps
    img = L.shade(m, P, ((a + 180) % 360) - 180)
    f = Image.new('RGB', (L.W * s + refs.width + 8, L.H * s), (30, 30, 30))
    f.paste(L.to_rgb(img, s), (0, 0))
    f.paste(refs, (L.W * s + 8, (L.H * s - refs.height) // 2))
    frames.append(f.quantize(colors=64))
frames[0].save(sys.argv[1], save_all=True, append_images=frames[1:], duration=110, loop=0)
