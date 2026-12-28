"""Draws the burning stone of the meteor (src/client/view/effects/meteor_view.gd, shaders/meteor.gdshader) into assets/meteor.png:
python3 -I -B tools/art/meteor/meteor.py [another file]

A stone broken along flat faces, with the thumb marks of its flight in them, turning over: TURNS pictures of SIZE pixels a
side in a row, each seen straight. Every face has one flat tone by how it is turned to the light, and the seams between them
glow along a part of their length, as the hot stone in the crater does (tools/art/voxels/voxel_meteor_art.gd). Of a pixel:
  red    the number of its tone × 32: 0 is out of the stone, 1..4 the crust from the dark to the light, 5 the crust beside
         a seam, 6 a seam, 7 the middle of one (CRUST in the shader gives them their colours);
  green  how far it lies out of the stone × 20, in pixels, FAR at most: the fire hugs the stone by it.
"""
import os
import sys

import numpy as np
from PIL import Image

SIZE = 44
TURNS = 12
FAR = 12.0
SEED = 23
# Half of the stone's sizes, how many faces it is cut by, how many dents it has.
HALF = np.array([14.5, 11.5, 12.5])
FACES = 13
DENTS = 5
# What it turns about.
AXIS = np.array([0.35, 1.0, 0.25])
# How wide a seam is (pixels), and how the light falls on it: from the left, from above, from the eye.
SEAM = 0.9
LIGHT = np.array([-0.35, 0.55, 0.45])
# The light a face needs for the tones 4, 3 and 2.
TONES = (0.62, 0.25, -0.1)


def turned(axis, angle):
    """The matrix that turns by `angle` about `axis`."""
    x, y, z = axis / np.linalg.norm(axis)
    c, s = np.cos(angle), np.sin(angle)
    return np.array([[c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s],
                     [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s],
                     [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)]])


def faces():
    """The planes that cut the stone: their normals and how far each is from its middle."""
    rng = np.random.RandomState(SEED)
    normals, far = [], []
    for i in range(FACES):
        y = 1 - 2 * (i + 0.5) / FACES
        a = i * 2.399963 + rng.rand() * 0.7
        r = np.sqrt(1 - y * y)
        n = np.array([np.cos(a) * r, y, np.sin(a) * r]) + rng.randn(3) * 0.12
        n /= np.linalg.norm(n)
        normals.append(n)
        far.append(rng.uniform(0.84, 1.0) / np.linalg.norm(n / HALF))
    return np.array(normals), np.array(far)


def dents():
    """The thumb marks: the middle and the radius of each ball taken out of the stone."""
    rng = np.random.RandomState(SEED + 9)
    out = []
    for _ in range(DENTS):
        n = rng.randn(3)
        out.append((n / np.linalg.norm(n) * HALF * 1.05, rng.uniform(3.2, 4.6)))
    return out


def tone(q, back, normals, far, balls):
    """The number of the tone at the point `q` of the stone's surface, the stone turned by `back`."""
    over = normals @ q - far
    first, second = np.argsort(-over)[:2]
    n, dent = normals[first], False
    for middle, r in balls:
        d = np.linalg.norm(q - middle)
        if d < r + 0.9:
            n, dent = (middle - q) / max(d, 1e-6), True
    lit = back @ n @ LIGHT
    out = 4 if lit > TONES[0] else (3 if lit > TONES[1] else (2 if lit > TONES[2] else 1))
    if dent:
        return out
    # A seam glows along a part of its length, here wide and there thin.
    glow = 0.5 + 0.5 * np.sin(q[0] * 0.42 + first * 1.7) * np.sin(q[1] * 0.5 + second * 2.3) + 0.35 * np.sin(q[2] * 0.6 + 1.0)
    seam = (over[first] - over[second]) / SEAM
    if seam < 1.0 and glow > 0.34:
        return 7 if seam < 0.5 and glow > 0.62 else 6
    if seam < 1.9 and glow > 0.2 and out > 1:
        return 5
    return 1 if seam < 0.5 else out


def picture(turn, normals, far, balls):
    """The tones of the stone turned `turn` of TURNS."""
    back = turned(AXIS, 2 * np.pi * turn / TURNS)
    mid = (SIZE - 1) / 2
    ys, xs = np.mgrid[0:SIZE, 0:SIZE]
    # Rays from the eye into the stone, half a pixel a step.
    zs = np.arange(16, -17, -0.5)
    deep = (len(zs), SIZE, SIZE)
    points = np.stack([np.broadcast_to(xs - mid, deep), np.broadcast_to(mid - ys, deep),
                       np.broadcast_to(zs[:, None, None], deep)], -1) @ back
    solid = (points @ normals.T <= far).all(-1)
    for middle, r in balls:
        solid &= np.linalg.norm(points - middle, axis=-1) > r
    out = np.zeros((SIZE, SIZE), np.uint8)
    first = solid.argmax(0)
    for y, x in zip(*np.nonzero(solid.any(0))):
        out[y, x] = tone(points[first[y, x], y, x], back, normals, far, balls)
    # Its rim is dark but where a seam runs out over it.
    full = np.pad(out > 0, 1)
    inner = full[:-2, 1:-1] & full[2:, 1:-1] & full[1:-1, :-2] & full[1:-1, 2:]
    out[(out > 0) & ~inner & (out <= 5)] = 1
    return out


def outside(tones):
    """How far each pixel lies out of the stone, FAR at most."""
    ys, xs = np.nonzero(tones)
    gy, gx = np.mgrid[0:SIZE, 0:SIZE]
    return np.minimum(np.sqrt((gy[..., None] - ys) ** 2 + (gx[..., None] - xs) ** 2).min(-1), FAR)


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "..", "..", "..", "assets", "meteor.png")
    normals, far = faces()
    balls = dents()
    sheet = np.zeros((SIZE, SIZE * TURNS, 3), np.uint8)
    for turn in range(TURNS):
        tones = picture(turn, normals, far, balls)
        at = np.s_[:, turn * SIZE:(turn + 1) * SIZE]
        sheet[..., 0][at] = tones * 32
        sheet[..., 1][at] = np.round(outside(tones) * 20)
    Image.fromarray(sheet).save(path)
    print("wrote %s: %d turns of %d pixels" % (os.path.normpath(path), TURNS, SIZE))


if __name__ == "__main__":
    main()
