"""From the Godot view's pictures (tools/voxel_man_view.gd, N even turns): a GIF of the figure turning with the
four sprite views beside it, and a sheet of the four views: sprite, Godot, and the pixels that differ.
godot_gif.py <godot out dir> <out.gif> <out sheet.png> [scale]"""
import os
import sys
import glob
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lookdev as L

if __name__ == '__main__':
    src, gif, sheet = sys.argv[1:4]
    s = int(sys.argv[4]) if len(sys.argv) > 4 else 10
    views = L.load_views(L.REF)
    names = sorted(f for f in glob.glob(os.path.join(src, 'turn-*.png')) if 'pass1' not in f)
    names.sort(key=lambda f: int(os.path.basename(f)[5:8]))
    half = s // 2
    refs = Image.new('RGB', (2 * L.W * half, 2 * L.H * half), tuple(L.PAL['.']))
    for k, a in enumerate((0, -90, 180, 90)):
        refs.paste(L.to_rgb(views[a], half), ((k % 2) * L.W * half, (k // 2) * L.H * half))
    frames = []
    for f in names:
        im = Image.open(f).convert('RGB').resize((L.W * s, L.H * s), Image.NEAREST)
        fr = Image.new('RGB', (L.W * s + refs.width + 8, L.H * s), (30, 30, 30))
        fr.paste(im, (0, 0))
        fr.paste(refs, (L.W * s + 8, (L.H * s - refs.height) // 2))
        frames.append(fr.quantize(colors=64))
    frames[0].save(gif, save_all=True, append_images=frames[1:], duration=120, loop=0)
    # the sheet: columns front, left side, back, right side; rows sprite, Godot, differences in red
    k = 8
    out = Image.new('RGB', (4 * L.W * k + 3 * 4, 3 * L.H * k + 2 * 4), (30, 30, 30))
    for col, a in enumerate((0, -90, 180, 90)):
        g = np.array(Image.open(os.path.join(src, 'turn-%03d.png' % (a % 360))).convert('RGB'))
        ref = L.RGB[views[a]]
        diff = (g != ref).any(-1)
        grey = (ref.mean(-1, keepdims=True) * 0.35).astype(np.uint8).repeat(3, -1)
        grey[diff] = g[diff]
        for row, pic in enumerate((ref, g, grey)):
            im = Image.fromarray(pic).resize((L.W * k, L.H * k), Image.NEAREST)
            if row == 2:
                d = ImageDraw.Draw(im)
                for j, i in zip(*np.nonzero(diff)):
                    d.rectangle([i * k, j * k, i * k + k - 1, j * k + k - 1], outline=(255, 60, 60))
            out.paste(im, (col * (L.W * k + 4), row * (L.H * k + 4)))
        print('view', a, 'pixels differing from the sprite', int(diff.sum()), 'of', int(((views[a] != 0) | (g != ref).any(-1)).sum()))
    out.save(sheet)
