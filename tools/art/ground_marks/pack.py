"""Packs the marks: a row of ramps (16 px), then 48 px a kind: 8 large (4 tops, 4 walls), 16 small (8, 8)."""
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, '/tmp/work/art')
import make_marks as M, kinds2, kinds3, kinds4
from ramps import RAMPS
KINDS = ["none", "soil", "turf", "moss", "sand", "clay", "rock", "basalt", "ice", "snow", "salt", "peat", "ash", "scree", "mycelium", "reef"]
out = np.zeros((16 + 48 * 15, 256, 4), np.uint8)
out[..., :3] = 128; out[..., 3] = 128
for i, k in enumerate(KINDS):
    out[i, :, :3] = np.clip(np.round(RAMPS[k] * 128), 0, 255)
for i, k in enumerate(KINDS[1:]):
    s = M.strip(k); y = 16 + 48 * i
    for n, a in enumerate(s["tl"] + s["wl"]):
        out[y:y + 32, n * 32:n * 32 + 32] = a.rgba()
    for n, a in enumerate(s["ts"] + s["ws"]):
        out[y + 32:y + 48, n * 16:n * 16 + 16] = a.rgba()
Image.fromarray(out).save(sys.argv[1]); print(out.shape)
