"""How the things of the collections go whole into the windows of the frames (things.py FITS): each as large as it can be, turned as
little as it may, near the middle of the window. A gem's window is left out: there the thing stands before the frame."""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
import kit, model, pictures, things

# How far a thing may be turned (degrees): a fish leaps this way or that, a butterfly sits straight.
FISH = 18
TURNS = {'stag_beetle': 8, 'dragonfly': 14, 'grasshopper': 10, 'feather': 10, 'mammoth_tusk': 6, 'fossil_bone': 10, 'murex': 6}
OUT = .004          # so much of it may be cut
S = 512


def windows(root):
    """What of a picture is seen in the frames of the first four grades, a pixel in from their edges."""
    h, w = kit.SIZE
    seen = np.ones(model.SIZE, bool)
    for g in range(4):
        a = np.array(Image.open(os.path.join(root, 'assets', 'ui', 'card_frame_%d.png' % (g + 1))).convert('RGB'))
        x, y = pictures.ORIGIN[0] + kit.ROOM + 2 * w, pictures.ORIGIN[1]
        seen &= a[y:y + model.H, x:x + model.W, 1] == 128
    return ndi.binary_erosion(seen)


def fit(job):
    """[how large, how turned, moved by] of thing `id`; None where nothing fits."""
    id, seen = job
    top, left = S // 2 - model.H // 2, S // 2 - model.W // 2
    hidden = np.ones((S, S))
    hidden[top:top + model.H, left:left + model.W] = ~seen
    hidden = np.fft.rfft2(hidden)
    middle = np.array([v.mean() for v in np.where(seen)])[::-1]
    fish = id != 'pearl' and 'wet' in things.THINGS[id]
    model.seen_from()
    ys, xs = np.where(things.THINGS[id]['draw']().on)
    p = np.stack([xs + .5 - model.W / 2, ys + .5 - model.H / 2], 1)
    foot = p[:, 1] >= p[:, 1].max() - 20 if fish else np.zeros(len(p), bool)      # in the splash
    most = FISH if fish else TURNS.get(id, 0)
    dy, dx = np.mgrid[:S, :S] - S // 2
    for k in np.arange(1.0, .6, -.02):
        best = None
        for turn in range(-most, most + 1, 2):
            a = np.radians(turn)
            q = p @ np.array([[np.cos(a), np.sin(a)], [-np.sin(a), np.cos(a)]]) * k
            g = np.zeros((S, S))
            at = np.floor(q[~foot] + S / 2).astype(int)
            np.add.at(g, (at[:, 1], at[:, 0]), 1 / len(at))
            cut = np.roll(np.fft.irfft2(hidden * np.conj(np.fft.rfft2(g)), (S, S)), (S // 2, S // 2), (0, 1))
            ok = (cut < OUT) & (np.hypot(dx, dy) < 70)
            if fish:
                x, y = q[foot, 0].mean() + model.W / 2 + dx, q[:, 1].max() + model.H / 2 + dy
                ok &= (x > 50) & (x < 134) & (y > 176) & (y < 200)
            if ok.any():
                x, y = q.mean(0) + (model.W / 2, model.H / 2)
                cost = np.where(ok, np.hypot(x + dx - middle[0], (y + dy - middle[1]) * .6) + abs(turn) * .4, 1e9)
                j = np.unravel_index(cost.argmin(), cost.shape)
                if best is None or cost[j] < best[0]:
                    best = cost[j], (round(float(k), 2), turn, (int(dx[j]), int(dy[j])))
        if best:
            return best[1]
