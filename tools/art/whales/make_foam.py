#!/usr/bin/env python3
"""The froth of the whales (shaders/whale_foam.gdshader): assets/whale_foam.png, a tile of SIDE by SIDE pixels.

Red: how early the froth goes at this point, 0 the last threads between its bubbles, 1 the middle of a bubble. Green: how
high it stands where it is thick, in round lumps. Run: python3 -I tools/art/whales/make_foam.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

SIDE = 256
rng = np.random.default_rng(11)


def cells(n, jitter=0.9):
	"""The distances to the nearest and the second nearest of n by n points, the tile going round."""
	step = SIDE / n
	at = (np.stack(np.meshgrid(np.arange(n), np.arange(n), indexing="ij"), -1) + 0.5 + (rng.random((n, n, 2)) - 0.5) * jitter) * step
	y, x = np.mgrid[0:SIDE, 0:SIDE] + 0.5
	# The threads wind a little.
	wave = 2 * np.pi / SIDE
	y, x = y + 1.6 * np.sin(x * wave * 9) + 1.1 * np.sin(x * wave * 21 + 2), x + 1.6 * np.sin(y * wave * 8 + 1) + 1.1 * np.sin(y * wave * 19)
	best = np.full((2, SIDE, SIDE), 1e9)
	for p in at.reshape(-1, 2):
		dy, dx = np.abs(y - p[0]) % SIDE, np.abs(x - p[1]) % SIDE
		d = np.hypot(np.minimum(dy, SIDE - dy), np.minimum(dx, SIDE - dx))
		best[1] = np.where(d < best[0], best[0], np.minimum(best[1], d))
		best[0] = np.minimum(best[0], d)
	return best / step


big, small = cells(17), cells(36)
gap = np.clip((big[1] - big[0]) * 1.25, 0, 1)
fine = np.clip((small[1] - small[0]) * 1.2, 0, 1)
lace = np.clip(np.minimum(gap, 0.45 + 0.55 * fine) * 0.85 + 0.15 * fine, 0, 1)
# The lumps: a round dome to each, some great and some small.
lumps = np.maximum(np.sqrt(np.clip(1 - (cells(26)[0] / 0.66) ** 2, 0, 1)) * 0.7, np.sqrt(np.clip(1 - (cells(15)[0] / 0.52) ** 2, 0, 1)))
out = np.zeros((SIDE, SIDE, 3), np.uint8)
out[..., 0] = np.round(lace * 32) * 7.96
out[..., 1] = np.round(np.clip(lumps, 0, 1) * 16) * 15.9
Image.fromarray(out).save(Path(__file__).resolve().parents[3] / "assets/whale_foam.png", optimize=True)
