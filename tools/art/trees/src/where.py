"""Where a species' drawings are (the exporters, book_pictures.py): in `tree/` (a bush's in `bush/`) of the bundle of its
own name, content/plants/oak/tree/; one that lives in another's bundle (the hevea in the ceiba's: a new tree comes into
worlds already begun only in a bundle they have) in `tree_<species>/` of it, content/plants/ceiba/tree_hevea/."""
import glob, os


def folder(repo, key, kind='tree'):
    """The folder of species `key` (`kind`: tree, bush) under the repo root `repo`."""
    record = '- id: %s\n' % key
    plants = os.path.join(repo, 'content', 'plants')
    if not os.path.exists(os.path.join(plants, key, 'data', _data(kind))):
        for path in sorted(glob.glob(os.path.join(plants, '*', 'data', _data(kind)))):
            if record in open(path, encoding='utf-8').read():
                return os.path.join(os.path.dirname(os.path.dirname(path)), '%s_%s' % (kind, key))
    return os.path.join(plants, key, kind)


def _data(kind):
    return 'trees.yaml' if kind == 'tree' else 'bushes.yaml'


def volumes(keys=None):
    """[(species, volume.yaml's path from the repo root)] of every tree and bush there is (of `keys` alone when given)."""
    out = []
    for path in sorted(glob.glob('content/plants/*/tree*/volume.yaml') + glob.glob('content/plants/*/bush*/volume.yaml')):
        bundle, name = path.split('/')[2:4]
        key = name.partition('_')[2] or bundle
        if not keys or key in keys:
            out.append((key, path))
    return out
