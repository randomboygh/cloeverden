"""The flight sheets: ten rows (the bird flying right, down right, down, up right, up the screen, then its shadow from above
likewise) of 8 beats, a glide and 4 beats of coming down with its feet out."""
import sys; sys.path.insert(0, '/tmp/w/birds')
from math import pi
from multiprocessing import Pool
import json
import numpy as np
from PIL import Image
import kinds, prev
WEIGHT = {'e': 2.0, 'o': 1.5, 'W': 1.1, 'O': 1.6}
DIRS = [0, pi/4, pi/2, -pi/4, -pi/2]
BEATS, BRAKES = 8, 4
COLS = BEATS + 1 + BRAKES
def one(job):
    kind, plan, r, i = job
    B = getattr(kinds, kind); yaw = DIRS[r]
    if i < BEATS: b = B(yaw, 2*pi*i/BEATS, plan=plan)
    elif i == BEATS: b = B(yaw, glide=True, plan=plan)
    else: b = B(yaw, 2*pi*(i-BEATS-1)/BRAKES + 0.3, land=1.0, legs=1.0, plan=plan)
    a = prev.clean(prev.down(b.sc, WEIGHT))
    if plan: return np.where(a != prev.DOT, ord('k'), prev.DOT).astype(np.uint8)
    a = prev.outline(prev.stamped(a, b.sc))
    return np.roll(a, -b.lift, 0)
def build(kind):
    jobs = [(kind, p, r, i) for p in (False, True) for r in range(5) for i in range(COLS)]
    with Pool(4) as p: fs = p.map(one, jobs)
    # the smallest frame all of them fit, the middle of the canvas its middle
    m = prev.W // 2; hx = hy = 0
    for f in fs:
        ys, xs = np.nonzero(f != prev.DOT)
        hx = max(hx, m - xs.min(), xs.max() + 1 - m); hy = max(hy, m - ys.min(), ys.max() + 1 - m)
    w, h = 2 * hx, 2 * hy
    pal = getattr(kinds, kind).PAL
    im = Image.new('RGBA', (w * COLS, h * 10))
    for n, f in enumerate(fs):
        im.paste(prev.picture(f[m-hy:m+hy, m-hx:m+hx], pal), ((n % COLS) * w, (n // COLS) * h))
    im.save('/tmp/w/birds/%s_flight.png' % kind.lower())
    print(kind, w, h, im.size)
    return im, w, h
if __name__ == '__main__':
    for kind in sys.argv[1:] or ['Goose', 'Crane', 'Swan']:
        im, w, h = build(kind)
        bg = Image.new('RGBA', im.size, (108, 142, 72, 255)); bg.alpha_composite(im)
        k = 3; bg.resize((bg.width * k, bg.height * k), Image.NEAREST).save('/tmp/w/birds/%s_flight_x3.png' % kind.lower())
