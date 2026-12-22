"""Draws the sheets of the sheep's bundle: sheep, sheep_half, sheep_shorn, ram, ram_half, ram_shorn, lamb (for the shots each is a
species of its own). Columns: the rest, the walk's four, the idle's three, the bleat, lying awake and asleep, the run's four, dead;
rows: the side (mirrored to face right), the front, the back, once for each colour of colours.FLOCK."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE);
from PIL import Image
import proto, sheep, lamb, sheep_colours as C
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, '..', '..', '..', 'content', 'animals', 'sheep', 'sprites', 'creatures')
ORDER = ['rest', 'walk', 'idle', 'call', 'lie', 'run', 'dead']
def sheet(views, pals):
    rows = [[proto.render(f, p) for k in ORDER for f in v[k]] for p in pals for v in views]
    w = max(f.width for r in rows for f in r); w += w % 2; h = max(f.height for r in rows for f in r)
    out = Image.new('RGBA', (w * len(rows[0]), h * len(rows)))
    for y, r in enumerate(rows):
        for x, f in enumerate(r):
            if y % 3 == 0: f = f.transpose(Image.FLIP_LEFT_RIGHT)
            out.alpha_composite(f, (x * w + (w - f.width) // 2, y * h + h - f.height))
    return out
flock = [C.day(p) for _, p in C.FLOCK]
for ram in (False, True):
    for st in sheep.STAGES:
        n = ('ram' if ram else 'sheep') + ('' if st == 'full' else '_' + st)
        im = sheet((sheep.views_w(st, ram), sheep.views_s(st, ram), sheep.views_s(st, ram, True)), flock); im.save(os.path.join(OUT, n + '.png')); print(n, im.size)
im = sheet((lamb.views_w(), lamb.views_s(), lamb.views_s(True)), [C.day(p) for p in C.LAMB]); im.save(os.path.join(OUT, 'lamb.png')); print('lamb', im.size)
