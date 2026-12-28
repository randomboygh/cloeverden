## Draws the New Year hat worn on the corner of the last letter of the game's name in the
## main menu, 15 December to 15 January (src/client/ui/menu/menu_glint.gd): drawn by hand as
## letters, leaning outwards, with a two-pixel dark outline as the name's letters have.
##   python3 tools/art/player/santa_hat.py [hat.png]   (default: assets/ui/santa_hat.png)
import os, sys
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
# R red, H its lit edge, D shade, K the crease where the tip folds, W fur, G fur in shade.
COLORS = {'R': (200, 46, 46), 'H': (232, 96, 80), 'D': (150, 30, 38), 'K': (100, 16, 28),
    'W': (246, 242, 232), 'G': (186, 182, 176)}
OUTLINE = (15, 10, 6)  # UiStyle.EDGE
PAD = 2
HAT = [
    '...........RRR.............',
    '.........HRRRRDD...........',
    '........HRRRRRRDDD.........',
    '.......HHRRRRRRKDDDD.......',
    '......HHRRRRRRRRKDDDDD.....',
    '.....HHRRRRRRRRRKDDDDDD....',
    '....HHRRRRRRRRRRRKDDDDDD...',
    '..WWHRRRRRRRRRRRRRKDDDDD...',
    'WWWWWWWRRRRRRRRRRRKDDDDD...',
    'WWWWWWWWWWWRRRRRRRRK.DDDD..',
    'GWWWWWWWWWWWWWRRRRRK..DDD..',
    '.GGWWWWWWWWWWWWWWRRRK.WWWW.',
    '...GGGWWWWWWWWWWWWWRK.WWWWW',
    '......GGGGWWWWWWWWWWW.WWWWW',
    '..........GGGGWWWWWWW.GWWWG',
    '..............GGGGWWW..GGG.',
    '..................GG.......',
]
w = max(len(r) for r in HAT) + 2 * PAD
h = len(HAT) + 2 * PAD
img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
inside = set()
for y, row in enumerate(HAT):
    for x, c in enumerate(row):
        if c in COLORS:
            img.putpixel((x + PAD, y + PAD), COLORS[c] + (255,))
            inside.add((x + PAD, y + PAD))
for y in range(h):
    for x in range(w):
        if (x, y) not in inside and any((x + dx, y + dy) in inside
                for dx in range(-PAD, PAD + 1) for dy in range(-PAD, PAD + 1)):
            img.putpixel((x, y), OUTLINE + (255,))
sys.path.insert(0, os.path.join(HERE, '..', '..'))
import hand_art  # noqa: E402  (the pictures made by hand are left as they are)
hand_art.save(img, sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, '../../../assets/ui/santa_hat.png'))
