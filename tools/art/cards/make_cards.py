"""Makes the pictures of the collectible cards (docs/systems/cards.md):

    python3 tools/art/cards/make_cards.py frames              assets/ui/card_frame_1..5.png, assets/ui/card_palette.png
    python3 tools/art/cards/make_cards.py pictures <shots> [id ...]    content/core/cards/<id>.png from the shots there
    python3 tools/art/cards/make_cards.py things <shots> [id ...]    <bundle>/cards/<id>.png of the collections' cards (things.py)
    python3 tools/art/cards/make_cards.py fits [id ...]       tells how each thing goes whole into the frames' windows (things.py FITS)
    python3 tools/art/cards/make_cards.py minis               the `mini` of each card in every data/cards.yaml of content/
"""
import glob, os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
import fits, frames, gem, kit, looks, model, pictures, things

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
FRAMES = [frames.sketch, frames.copper, frames.silver, frames.gold, gem.gem]
SIGNS_AT = [(40, 270), (112, 32), (112, 27), (112, 33), (112, 34)]      # the middle of each frame's sign
BOX = 26


def frame(grade):
    """A grade's frame without a sign and, under it, the box of the sign as each category has it."""
    h, w = kit.SIZE
    base = FRAMES[grade](None).pack()
    out = np.zeros((h + BOX * -(-len(kit.CAT) // 5), w * 4, 3), np.uint8)
    out[:h] = base
    x0, y0 = kit.ROOM + SIGNS_AT[grade][0] - BOX // 2, SIGNS_AT[grade][1] - BOX // 2
    for i, cat in enumerate(kit.CAT):
        a = FRAMES[grade](cat).pack()
        changed = (a != base).any(2)
        for p in range(4):
            changed[y0:y0 + BOX, p * w + x0:p * w + x0 + BOX] = False
            x, y = p * w + i % 5 * BOX, h + i // 5 * BOX
            out[y:y + BOX, x:x + BOX] = a[y0:y0 + BOX, p * w + x0:p * w + x0 + BOX]
        assert not changed.any(), 'the sign of %s sticks out of its box' % cat
    path = os.path.join(ROOT, 'assets', 'ui', 'card_frame_%d.png' % (grade + 1))
    Image.fromarray(out).save(path, compress_level=9)
    return path


def make_frames():
    with Pool(2) as p:
        for path in p.imap(frame, range(5)):
            print(os.path.relpath(path, ROOT), os.path.getsize(path))
    path = os.path.join(ROOT, 'assets', 'ui', 'card_palette.png')
    Image.fromarray(np.vstack([kit.palette(c) for c in kit.CAT])).save(path, compress_level=9)
    print(os.path.relpath(path, ROOT), os.path.getsize(path))


def fish(name):
    for bundle in (name, 'fish'):
        path = os.path.join(ROOT, 'content', 'animals', bundle, 'sprites', 'creatures', name + '.png')
        if os.path.exists(path):
            return path


def card(job):
    folder, id = job
    l = dict(looks.LOOKS[id])
    name = l.pop('shot')
    need = [name + '-shown.png', name + '-depth.png'] + ([name + '-back-shown.png'] if l['how'] == 'back' else [])
    if not all(os.path.exists(os.path.join(folder, n)) for n in need):
        return id, 0
    if l.get('fish'):
        l['fish'] = fish(l['fish'])
    if l.get('find'):
        # One thing alone lies in the middle.
        things = [(l['find'], .5, .49, 4, 8)] if isinstance(l['find'], str) else l['find']
        l['find'] = [(os.path.join(ROOT, 'content', t[0] + '.png'), *t[1:]) for t in things]
    path = os.path.join(ROOT, 'content', 'core', 'cards', id + '.png')
    pictures.save(pictures.picture(folder, name, **l), path)
    return id, os.path.getsize(path)


def make_pictures(folder, ids):
    os.makedirs(os.path.join(ROOT, 'content', 'core', 'cards'), exist_ok=True)
    with Pool(2) as p:
        done = p.map(card, [(folder, id) for id in ids or looks.LOOKS], chunksize=1)
    print('no shot:', ' '.join(id for id, n in done if not n) or 'none')
    print(sum(1 for d in done if d[1]), 'pictures,', sum(d[1] for d in done) // 1024, 'KB')


def bundles():
    """Where the cards of the collections lie: id -> the folder of its bundle."""
    out = {}
    for path in sorted(glob.glob(os.path.join(ROOT, 'content', '*', '*', 'data', 'cards.yaml'))):
        for l in open(path, encoding='utf8'):
            if l.startswith('- id: '):
                out[l[6:].strip()] = os.path.dirname(os.path.dirname(path))
    return out


def thing(job):
    folder, id, to = job
    l = dict(things.THINGS[id])
    name, draw = l.pop('shot'), l.pop('draw')
    if not os.path.exists(os.path.join(folder, name + '-depth.png')):
        return id, 0
    os.makedirs(os.path.join(to, 'cards'), exist_ok=True)
    path = os.path.join(to, 'cards', id + '.png')
    model.seen_from(*things.FITS[id])
    seen = draw()
    model.seen_from()
    pictures.save(pictures.still(folder, name, thing=seen, **l), path)
    return id, os.path.getsize(path)


def make_things(folder, ids):
    to = bundles()
    with Pool(4) as p:
        done = p.map(thing, [(folder, id, to[id]) for id in ids or things.THINGS], chunksize=1)
    print('no shot:', ' '.join(id for id, n in done if not n) or 'none')
    print(sum(1 for d in done if d[1]), 'pictures,', sum(d[1] for d in done) // 1024, 'KB')


def tell_fits(ids):
    ids, seen = ids or list(things.THINGS), fits.windows(ROOT)
    with Pool(4) as p:
        for id, f in zip(ids, p.imap(fits.fit, [(id, seen) for id in ids])):
            print("'%s': %s," % (id, f))


def make_minis():
    """Writes the `mini` of each card that has a picture after its `picture` in its data/cards.yaml."""
    for path in sorted(glob.glob(os.path.join(ROOT, 'content', '**', 'data', 'cards.yaml'), recursive=True)):
        home = os.path.dirname(os.path.dirname(path))
        lines = [l for l in open(path, encoding='utf8').read().split('\n') if not l.startswith('  mini: ')]
        pics = {i: os.path.join(home, l.split(': ')[1]) for i, l in enumerate(lines) if l.startswith('  picture: ')}
        pics = {i: p for i, p in pics.items() if os.path.exists(p)}
        with Pool(4) as p:
            made = dict(zip(pics, p.map(pictures.mini, pics.values())))
        with open(path, 'w', encoding='utf8', newline='\n') as f:
            f.write('\n'.join(l + ('\n  mini: "%s"' % made[i] if i in made else '') for i, l in enumerate(lines)))
        print(os.path.relpath(path, ROOT), len(made), 'minis')


if __name__ == '__main__':
    what = sys.argv[1] if len(sys.argv) > 1 else ''
    if what == 'frames':
        make_frames()
    elif what == 'pictures' and len(sys.argv) > 2:
        make_pictures(sys.argv[2], sys.argv[3:])
    elif what == 'things' and len(sys.argv) > 2:
        make_things(sys.argv[2], sys.argv[3:])
    elif what == 'fits':
        tell_fits(sys.argv[2:])
    elif what == 'minis':
        make_minis()
    else:
        sys.exit(__doc__)
