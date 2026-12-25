#!/usr/bin/env python3
"""The pictures of the trees in «Книга знаний» (the user, 2026-12-05: a real tree on a tree's card, not its log).

Each species is shot in the game alone (tools/shot.gd, `Shots.pictured`: middle size, variant 0, its own turn 0,
the camera as in the game (the user 2026-12-05), no sun shadows, the player, the ground and the water hidden, the background magenta); the
shape not of the magenta in the middle of the shot, its holes filled, is the tree. The shot is
taken at a pixel scale of 1 (SCALE), so its pixels are the game's own; a tree taller than MOST is halved again, each
2x2 block taking its most common colour, so it fits the card's square (KnowledgeBook.HEAD less its frame, HEAD_PAD). A smaller tree keeps the game's own
pixels and stands smaller in the square (the card scales by whole steps only).
Written to content/plants/<species>/tree/book.png (src/where.py; the `book` field of trees.yaml).

From the repository's root, with a display (xvfb-run) and Godot as `godot`:

    python3 tools/art/trees/book_pictures.py [species ...]       # shoot and cut (~1 min a species)
    python3 tools/art/trees/book_pictures.py --cut <dir> [species ...]   # cut from shots already taken
"""
import os
import subprocess
import sys
from collections import Counter, deque

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "art", "trees", "src"))
import where
# The largest side of a picture, in the game's pixels (the card's square, 80, less its frame of 2).
MOST = 76
# The fewest screen pixels a tree's shape has.
BIG = 400
# The fewest a bush's shape has.
SMALL = 30
# The background with the ground hidden (shot.gd --magenta), and how far from it a tree's colour is (r+g+b).
MAGENTA = (255, 0, 255)
NEAR = 60
PINK = 60
# The sides of the shot left out, in screen pixels.
EDGE = 40
# The screen's pixels a game's pixel, and the shot's window: a computer's scale is picked from the window's
# height (PixelView.layout, 360 game pixels high), so a window under 540 high draws at x1 and shows the most
# world, room for the tallest tree.
SCALE = 1
SIZE = (400, 530)
NAME = "pics-{}-v0-t0-z1-e-n5-m-h50-G"


def species(kind: str = "trees") -> list:
    out = []
    for b in sorted(os.listdir(os.path.join(ROOT, "content", "plants"))):
        f = os.path.join(ROOT, "content", "plants", b, "data", kind + ".yaml")
        if os.path.exists(f):
            for line in open(f, encoding="utf-8"):
                if line.startswith("- id:"):
                    out.append((b, line.split(":", 1)[1].strip()))
    return out


def shoot(names: list, out: str) -> None:
    cmd = ["xvfb-run", "-a", "-s", "-screen 0 1280x2000x24", "godot", "--path", ROOT, "--rendering-driver",
        "opengl3", "--resolution", "%dx%d" % SIZE, "--script", "res://tools/shot.gd", "--", out, "--magenta"]
    subprocess.run(cmd + names, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def cut(shot: Image.Image, at: tuple, empty: Image.Image = None) -> Image.Image:
    """The tree of `shot`: the shape not of the background's magenta nearest `at`, where it stands on the screen
    (the fog over land not built yet lies along a side of some shots, larger than the tree). With `empty` (the
    same place without it, a bush's row): what differs from it (the trees round the row sway, so they differ too)."""
    a = shot.convert("RGB")
    w, h = a.size
    pa = a.load()
    pe = empty.convert("RGB").load() if empty is not None else None
    # (The shot's sides carry a dithered strip of the screen's edge fade: left out.)
    # (A pixel blended with the magenta at a leaf's edge, far more red and blue than green, is background too.)
    differs = [[EDGE <= x < w - EDGE
        and sum(abs(i - j) for i, j in zip(pa[x, y], MAGENTA if pe is None else pe[x, y])) > NEAR
        and sum(abs(i - j) for i, j in zip(pa[x, y], MAGENTA)) > NEAR
        and min(pa[x, y][0], pa[x, y][2]) - pa[x, y][1] < PINK for x in range(w)] for y in range(h)]
    tried = [[False] * w for _ in range(h)]
    least = BIG if empty is None else SMALL
    best = []
    far = 1 << 30
    for y in range(h):
        for x in range(w):
            if differs[y][x] and not tried[y][x]:
                shape = _shape(differs, tried, (x, y))
                d = min((px - at[0]) ** 2 + (py - at[1]) ** 2 for px, py in shape)
                if len(shape) >= least and d < far:
                    best, far = shape, d
    if not best:
        raise SystemExit("nothing in the shot")
    keep = [[False] * w for _ in range(h)]
    for px, py in best:
        keep[py][px] = True
    xs = [x for x, _ in best]
    ys = [y for _, y in best]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    if y1 >= h - 2 or y0 <= 1 or x0 <= EDGE or x1 >= w - EDGE - 1:
        raise SystemExit("the tree runs off the shot")
    # What the outside does not reach within the box is the tree's (the background seen through it stays clear).
    bw, bh = x1 - x0 + 3, y1 - y0 + 3
    outside = [[False] * bw for _ in range(bh)]
    todo = deque([(0, 0)])
    outside[0][0] = True
    while todo:
        x, y = todo.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < bw and 0 <= ny < bh and not outside[ny][nx]:
                gx, gy = nx + x0 - 1, ny + y0 - 1
                if 0 <= gx < w and 0 <= gy < h and keep[gy][gx]:
                    continue
                outside[ny][nx] = True
                todo.append((nx, ny))
    # The game's own pixels: one in SCALE, aligned to the blocks the shot drew.
    ox, oy = _phase(a)
    gx0, gy0 = (x0 - ox) // SCALE, (y0 - oy) // SCALE
    gx1, gy1 = (x1 - ox) // SCALE, (y1 - oy) // SCALE
    pic = Image.new("RGBA", (gx1 - gx0 + 1, gy1 - gy0 + 1), (0, 0, 0, 0))
    pp = pic.load()
    for gy in range(gy0, gy1 + 1):
        for gx in range(gx0, gx1 + 1):
            votes = 0
            for sy in range(SCALE):
                for sx in range(SCALE):
                    x, y = ox + gx * SCALE + sx, oy + gy * SCALE + sy
                    lx, ly = x - x0 + 1, y - y0 + 1
                    if 0 <= lx < bw and 0 <= ly < bh and not outside[ly][lx] and differs[y][x]:
                        votes += 1
            if votes * 2 >= SCALE * SCALE:
                pp[gx - gx0, gy - gy0] = pa[ox + gx * SCALE, oy + gy * SCALE] + (255,)
    return pic


def _shape(differs: list, tried: list, seed: tuple) -> list:
    """The differing pixels joined to `seed`; gaps of up to two pixels between leaves (the background seen
    through the crown) are bridged."""
    h, w = len(differs), len(differs[0])
    out = [seed]
    tried[seed[1]][seed[0]] = True
    todo = deque([seed])
    while todo:
        x, y = todo.popleft()
        for dy in range(-3, 4):
            for dx in range(-3, 4):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and not tried[ny][nx] and differs[ny][nx]:
                    tried[ny][nx] = True
                    out.append((nx, ny))
                    todo.append((nx, ny))
    return out


def _phase(img: Image.Image) -> tuple:
    """Where the game's pixel blocks begin in the shot (0 or 1 each way)."""
    p = img.load()
    w, h = img.size
    best = (0, 0)
    score = -1
    for ox in range(SCALE):
        for oy in range(SCALE):
            same = 0
            for y in range(oy, h - SCALE, 37):
                for x in range(ox, w - SCALE, SCALE):
                    same += p[x, y] == p[x + 1, y]
            if same > score:
                best, score = (ox, oy), same
    return best


def halve(pic: Image.Image) -> Image.Image:
    """Half as large: each 2x2 block its most common colour (see-through where most of it is)."""
    w, h = (pic.width + 1) // 2, (pic.height + 1) // 2
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    p, o = pic.load(), out.load()
    for y in range(h):
        for x in range(w):
            c = Counter()
            for dy in range(2):
                for dx in range(2):
                    if 2 * x + dx < pic.width and 2 * y + dy < pic.height:
                        c[p[2 * x + dx, 2 * y + dy]] += 1
            seen = [(n, k) for k, n in c.items() if k[3] > 0]
            if sum(n for n, _ in seen) >= 2:
                o[x, y] = max(seen)[1]
    return out


# The bushes: shot as a row of one (Shots.bushes, `-o<id>`), and the row without it to tell it apart.
BUSH = "bushes-v0-t0-h50-n-e-o{}-G"
# Where the bush stands on the screen: the player stands 10 cells south of it, a cell 8 pixels, drawn
# 0.9 of that north on the screen at the game's camera.
BUSH_AT = (0.5, 0.5, 10 * 8 * 0.9)


def main() -> None:
    args = sys.argv[1:]
    shots = None
    if args[:1] == ["--cut"]:
        shots = args[1]
        args = args[2:]
    trees = [(b, s) for b, s in species() if not args or s in args]
    bushes = [(b, s) for b, s in species("bushes") if not args or s in args]
    if shots is None:
        shots = "/tmp/book_pictures"
        os.makedirs(shots, exist_ok=True)
        shoot([NAME.format(s) for _, s in trees] + [BUSH.format("none")] + [BUSH.format(s) for _, s in bushes], shots)
    for _, s in trees:
        shot = Image.open(os.path.join(shots, NAME.format(s) + ".png"))
        _save(cut(shot, (shot.width // 2, shot.height // 2)), "tree", s)
    for _, s in bushes:
        shot = Image.open(os.path.join(shots, BUSH.format(s) + ".png"))
        at = (int(shot.width * BUSH_AT[0]), int(shot.height * BUSH_AT[1] - BUSH_AT[2]))
        _save(cut(shot, at, Image.open(os.path.join(shots, BUSH.format("none") + ".png"))), "bush", s)


def _save(pic: Image.Image, kind: str, s: str) -> None:
    while max(pic.size) > MOST:
        pic = halve(pic)
    pic = pic.crop(pic.getbbox())
    folder = where.folder(ROOT, s, kind)
    os.makedirs(folder, exist_ok=True)
    out = os.path.join(folder, "book.png")
    pic.save(out)
    print(s, pic.size, out)


if __name__ == "__main__":
    main()
