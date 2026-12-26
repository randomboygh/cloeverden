"""Draws the frost that grows over the screen's glass (shaders/grade.gdshader frost_at) into assets/glass_frost.png:
python3 -I -B tools/art/glass/frost.py [another file]

Plumes of ice as on a frozen window in the sun (the user's photo, 2026-12-26): fans of fine threads out of a narrow
foot, like an ostrich feather's, and small needles between them, all growing in from the edges; none runs over another.
The picture, in pixels of the game's own picture:
  0..255 × 0..63     a strip of an edge, which goes round (its row 0 is the screen's edge);
  0..127 × 64..191   a corner of the screen, its point at the top left;
  128..255 × 64..191 another corner.
Of a pixel:
  red    when it grows: 0 at once .. 254 last, 255 never;
  green  how bright it is, 0 none;
  blue   which way its thread runs, half a round in 0..255: as on brushed metal, the sun flashes where the threads lie across
         its light, so the flash runs round a fan of them as the light moves;
  alpha  255 less how much the sun burns there, 0..250: short streaks along the threads with a glow round them.
"""
import math
import os
import random
import sys

from PIL import Image

W, H = 256, 192
# The strip and the two corners: x, y, width, height, whether it goes round.
PARTS = [(0, 0, 256, 64, True), (0, 64, 128, 128, False), (128, 64, 128, 128, False)]
# The way, in pixels from the edge, that grows by the whole frost.
FULL = 80.0
SEED = 5


class Glass:
    """The picture and whose each of its pixels is."""

    def __init__(self):
        self.born = [[255] * W for _ in range(H)]
        self.light = [[0] * W for _ in range(H)]
        self.facet = [[0] * W for _ in range(H)]
        self.whose = [[0] * W for _ in range(H)]
        self.sun = [[0.0] * W for _ in range(H)]
        self.last = 0

    def put(self, part, x, y, way, light, who, run, gap=1):
        """Sets a pixel of `who` unless another's lies within `gap`; false where it can grow no further."""
        x0, y0, w, h, round_ = part
        xi, yi = math.floor(x), math.floor(y)
        if round_:
            xi %= w
        elif xi < 0:
            return True
        if yi < 0:
            return True
        if yi >= h or xi >= w:
            return False
        for dy in range(-gap, gap + 1):
            for dx in range(-gap, gap + 1):
                xx = (xi + dx) % w if round_ else xi + dx
                yy = yi + dy
                if 0 <= xx < w and 0 <= yy < h and self.whose[y0 + yy][x0 + xx] not in (0, who):
                    return False
        self.whose[y0 + yi][x0 + xi] = who
        if light * 255 > self.light[y0 + yi][x0 + xi]:
            self.light[y0 + yi][x0 + xi] = int(light * 255)
            self.facet[y0 + yi][x0 + xi] = int(run % math.pi / math.pi * 256) % 256
            self.born[y0 + yi][x0 + xi] = min(self.born[y0 + yi][x0 + xi], int(min(1.0, way / FULL) * 254))
        return True

    def burn(self, part, x, y, run, long):
        """A streak `long` pixels to a side along `run` where the sun burns, its glow round it."""
        x0, y0, w, h, round_ = part
        r = int(long + 6)
        for yi in range(max(0, int(y) - r), min(h, int(y) + r + 1)):
            for xi in range(int(x) - r, int(x) + r + 1):
                if not round_ and not 0 <= xi < w:
                    continue
                dx, dy = xi + 0.5 - x, yi + 0.5 - y
                along = abs(dx * math.cos(run) + dy * math.sin(run))
                off = abs(dy * math.cos(run) - dx * math.sin(run))
                core = 1.0 if along < long and off < 0.6 * (1.25 - along / long) else 0.0
                glow = 0.62 * max(0.0, 1.0 - math.hypot(along / (long + 4), off / 3.6)) ** 1.5
                k = max(core, glow)
                xx, yy = x0 + xi % w, y0 + yi
                if k > self.sun[yy][xx]:
                    self.sun[yy][xx] = k
                    self.facet[yy][xx] = int(run % math.pi / math.pi * 256) % 256


def plume(glass, part, rnd, x, y, way, length, bend=None, spread=0.8):
    """A fan of fine threads out of one narrow foot, as an ostrich feather's: side by side at first, then ever wider apart
    (`spread` radians to a side) with their tips curling over; the whole of it bends by `bend`. Light and dark threads lie
    close, more of them where the fan is wider; short streaks on some are where the sun burns."""
    glass.last += 1
    who = glass.last
    if bend is None:
        bend = rnd.choice((-1, 1)) * rnd.uniform(0.3, 0.9)
    # A tuft of threads ends together, so the fan's edge is ragged.
    tufts = [rnd.uniform(0.66, 1.0) for _ in range(16)]
    shades = [rnd.random() for _ in range(4096)]
    streaks = []
    many = int(length * 5)
    order = list(range(many))
    order.sort(key=lambda k: abs(k - many / 2))
    for k in order:
        v = 2.0 * k / (many - 1) - 1.0
        reach = length * (1.0 - 0.42 * v * v) * tufts[int((v + 1) * 7.99)] * (0.93 + 0.07 * shades[k])
        px, py = x - math.sin(way) * v * 1.6, y + math.cos(way) * v * 1.6
        s = 0.0
        while s < reach:
            u = s / length
            a = way + bend * (1.9 * u * u - 0.35 * u) + v * spread * min(1.0, 0.12 + u * 1.5) + v * abs(v) * 1.6 * u ** 2.2
            # The fan is as wide here as its threads have gone apart: one light thread in about three pixels.
            wide = 3.2 + 2.0 * spread * s * min(1.0, 0.2 + u)
            bands = 2 ** max(1, round(math.log2(max(2.0, wide / 2.3))))
            at = (v + 1) * 0.5 * bands
            band = min(bands - 1, int(at))
            crest = 1.0 - abs(at - band - 0.5) * 2.0
            shade = shades[(bands * 37 + band) % 4096]
            light = 0.27 + crest ** 1.7 * (0.12 + 0.62 * shade) + 0.25 * max(0.0, 1.0 - s / 14.0)
            # Thinner towards its end, the dark ones first.
            light *= min(1.0, 0.15 + (reach - s) / (length * (0.2 + 0.25 * (1.0 - crest))))
            if not glass.put(part, px, py, s, min(1.0, light), who, a):
                break
            if crest > 0.8 and rnd.random() < 0.006 + 0.03 * max(0.0, 1.0 - u * 2.5) ** 2:
                streaks.append((px, py, a, rnd.uniform(3, 5) + length * 0.045))
            px += math.cos(a) * 0.7
            py += math.sin(a) * 0.7
            s += 0.7
    rnd.shuffle(streaks)
    # The sun burns on one fan in three: on all of them there were too many groups of glints (the user, 2026-12-27).
    if who % 3 != 1:
        return
    taken = []
    for sx, sy, a, long in streaks:
        if len(taken) < length / 7 and all(math.hypot(sx - tx, sy - ty) > 8 for tx, ty in taken):
            taken.append((sx, sy))
            glass.burn(part, sx, sy, a, long)


def needle(glass, part, rnd, x, y, way, length, depth=0, before=0.0, who=0):
    """A straight blade of ice, with smaller ones off it at 60 degrees."""
    if not who:
        glass.last += 1
        who = glass.last
    blade = []
    s = 0
    while s < length and glass.put(part, x, y, before + s, 0.85 if depth == 0 else 0.6, who, way):
        blade.append((x, y, s))
        x += math.cos(way)
        y += math.sin(way)
        s += 1
    if depth < 2:
        i = rnd.randint(2, 4)
        while i < len(blade) - 2:
            bx, by, bs = blade[i]
            needle(glass, part, rnd, bx, by, way + rnd.choice((-1, 1)) * math.radians(60),
                   (len(blade) - i) * rnd.uniform(0.35, 0.7), depth + 1, before + bs, who)
            i += rnd.randint(2, 5)


def grown(part, rnd, corner):
    """What grows in a part, the largest first: [what, x, y, way, length, ...]."""
    out = []
    up = math.pi / 2
    if part[4]:
        for k, (length, lean) in enumerate(((56, 0.5), (37, -0.3), (49, -0.6), (37, 0.4), (60, -0.4), (42, 0.5), (54, 0.6))):
            # Each leans one way and curls over the same way.
            out.append([plume, 16 + k * 36.5 + rnd.uniform(-4, 4), 0, up - lean, length, -lean * 2.0, 0.47])
        for k in range(12):
            out.append([plume, 4 + k * 21.3 + rnd.uniform(-5, 5), 0, up + rnd.uniform(-0.9, 0.9), rnd.uniform(15, 29), rnd.choice((-1.5, 1.5)), 0.4])
        for k in range(30):
            out.append([needle, rnd.uniform(0, 256), 0, up + rnd.uniform(-0.8, 0.8), rnd.uniform(5, 14)])
        return out
    # A sheaf out of the corner's point, as on the photo, its plumes curling away from each other.
    if corner == 0:
        out += [[plume, 0, 0, 0.95, 106, 0.75, 0.33], [plume, 5, 0, 0.44, 103, -0.7, 0.29], [plume, 0, 34, 0.9, 62, 1.0, 0.36]]
    else:
        out += [[plume, 0, 0, 0.72, 116, -0.8, 0.33], [plume, 0, 8, 1.1, 97, 0.8, 0.27], [plume, 34, 0, 0.6, 62, -1.0, 0.36]]
    for k in range(5):
        far = 46 + k * 17 + rnd.uniform(-4, 4)
        length = 54 - k * 5
        out.append([plume, far, 0, up - rnd.uniform(0.1, 0.6), length, -1.1, 0.47])
        out.append([plume, 0, far + 5, rnd.uniform(0.1, 0.6), length, 1.1, 0.47])
    for k in range(30):
        what = needle if k % 3 else plume
        out.append([what, rnd.uniform(8, 122), 0, up + rnd.uniform(-0.8, 0.8), rnd.uniform(5, 13)])
        out.append([what, 0, rnd.uniform(8, 122), rnd.uniform(-0.8, 0.8), rnd.uniform(5, 13)])
    return out


def main():
    rnd = random.Random(SEED)
    glass = Glass()
    for n, part in enumerate(PARTS):
        for what, *how in grown(part, rnd, n - 1):
            what(glass, part, rnd, *how)
    pic = Image.new("RGBA", (W, H))
    pic.putdata([(glass.born[y][x], glass.light[y][x], glass.facet[y][x], 255 - int(glass.sun[y][x] * 250)) for y in range(H) for x in range(W)])
    here = os.path.dirname(os.path.abspath(__file__))
    path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "..", "..", "..", "assets", "glass_frost.png")
    pic.save(path)


if __name__ == "__main__":
    main()
