"""Draws the frost that grows over the screen's glass (shaders/grade.gdshader frost_at) into assets/glass_frost.png:
python3 -I -B tools/art/glass/frost.py [another file]

Feathers of ice, as on a frozen window, and straight needles of it between them, all growing in from the edges; none runs
over another. The picture, in pixels of the game's own picture:
  0..255 × 0..63     a strip of an edge, which goes round (its row 0 is the screen's edge);
  0..127 × 64..191   a corner of the screen, its point at the top left;
  128..255 × 64..191 another corner.
Of a pixel:
  red    when it grows: 0 at once .. 254 last, 255 never;
  green  how bright it is, 0 none;
  blue   how its facet is turned, once round in 0..255: facets turned alike flash in the sun together, and along a stem
         they turn bit by bit, so the flash runs over it.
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
        self.last = 0

    def put(self, part, x, y, way, light, who, facet, gap=1):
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
            self.facet[y0 + yi][x0 + xi] = int(facet % 1.0 * 256)
            self.born[y0 + yi][x0 + xi] = min(self.born[y0 + yi][x0 + xi], int(min(1.0, way / FULL) * 254))
        return True


def feather(glass, part, rnd, x, y, way, length):
    """A curling stem with twigs on both sides, each with barbs of its own."""
    glass.last += 1
    who = glass.last
    own = who * 0.618
    curl = rnd.choice((-1, 1)) * rnd.uniform(0.006, 0.05)
    stem = []
    s = 0.0
    while s < length and glass.put(part, x, y, s, 1.0, who, own + s * 0.012, 2 if s > 3 else 0):
        stem.append((x, y, way, s))
        way += curl * (0.2 + 2.4 * (s / length) ** 2)
        x += math.cos(way)
        y += math.sin(way)
        s += 1
    n = len(stem)
    step = 7 if n > 45 else 6 if n > 22 else 4
    wide = rnd.uniform(0.3, 0.4)
    side = rnd.choice((-1, 1))
    i = 2.0
    while i < n - 1:
        x, y, way, s = stem[int(i)]
        u = i / n
        twig = n * wide * (1 - u) ** 0.8 * min(1.0, 0.45 + u * 2.2) * rnd.uniform(0.8, 1.15)
        turned = own + s * 0.012 + (0.22 if side > 0 else -0.22)
        a = way + side * math.radians(rnd.uniform(48, 58))
        t = 0
        while t < twig:
            x += math.cos(a)
            y += math.sin(a)
            t += 1
            a -= side * 0.03
            if not glass.put(part, x, y, s + t * 1.1, 0.85 - 0.25 * t / twig, who, turned + t * 0.01):
                break
            if twig > 5 and t % 3 == 2:
                for turn in (-0.95, 0.95):
                    bx, by, v = x, y, 0
                    while v < min(3, (twig - t) * 0.45):
                        v += 1
                        bx += math.cos(a + turn)
                        by += math.sin(a + turn)
                        if not glass.put(part, bx, by, s + t * 1.1 + v, 0.5 - 0.06 * v, who,
                                         turned + t * 0.01 + (0.1 if turn > 0 else -0.1)):
                            break
        side = -side
        i += step / 2


def needle(glass, part, rnd, x, y, way, length, depth=0, before=0.0, who=0):
    """A straight blade of ice, thick at its foot, with smaller ones off it at 60 degrees."""
    if not who:
        glass.last += 1
        who = glass.last
    own = who * 0.618 + way * 0.35
    blade = []
    s = 0
    while s < length and glass.put(part, x, y, before + s, 1.0 if depth == 0 else 0.8, who, own + s * 0.008):
        if depth < 2:
            wide = (1 - s / length) * (3.2 if depth == 0 else 1.6)
            for k in range(1, int(wide) + 1):
                glass.put(part, x - math.sin(way) * k, y + math.cos(way) * k, before + s + k * 2,
                          0.55 - 0.12 * k, who, own + 0.3)
        blade.append((x, y, s))
        x += math.cos(way)
        y += math.sin(way)
        s += 1
    if depth < 2:
        i = rnd.randint(4, 8)
        while i < len(blade) - 3:
            bx, by, bs = blade[i]
            needle(glass, part, rnd, bx, by, way + rnd.choice((-1, 1)) * math.radians(60),
                   (len(blade) - i) * rnd.uniform(0.35, 0.7), depth + 1, before + bs, who)
            i += rnd.randint(4, 9)


def grown(part, rnd, corner):
    """What grows in a part, the largest first: [what, x, y, way, length]."""
    out = []
    if part[4]:
        for k in range(10):
            what = needle if k % 5 in (1, 3) else feather
            out.append([what, k * 25.6 + rnd.uniform(-7, 7), 0, math.pi / 2 + rnd.choice((-1, 1)) * rnd.uniform(0.35, 0.95),
                        rnd.uniform(24, 40)])
        for k in range(40):
            out.append([rnd.choice((needle, feather)), rnd.uniform(0, 256), 0, math.pi / 2 + rnd.uniform(-0.9, 0.9),
                        rnd.uniform(5, 15)])
        return out
    # One corner has a feather along its middle and needles at its sides, the other the other way about.
    big, small = (feather, needle) if corner == 0 else (needle, feather)
    out.append([big, 0, 0, 0.72 + rnd.uniform(-0.1, 0.1), 84])
    out.append([small, 7, 0, 1.2, 58])
    out.append([small, 0, 7, 0.32, 58])
    for k in range(7):
        far = 20 + k * 13
        length = (56 - k * 5) * rnd.uniform(0.7, 1.05)
        one, other = (feather, needle) if (k + corner) % 2 else (needle, feather)
        out.append([one, far + rnd.uniform(-4, 4), 0, math.pi / 2 - rnd.uniform(-0.1, 0.8), length])
        out.append([other, 0, far + rnd.uniform(-5, 5), rnd.uniform(-0.1, 0.8), length * 0.9])
    for k in range(26):
        what = rnd.choice((needle, feather))
        out.append([what, rnd.uniform(8, 120), 0, math.pi / 2 + rnd.uniform(-0.8, 0.8), rnd.uniform(5, 14)])
        out.append([what, 0, rnd.uniform(8, 120), rnd.uniform(-0.8, 0.8), rnd.uniform(5, 14)])
    return out


def main():
    rnd = random.Random(SEED)
    glass = Glass()
    for n, part in enumerate(PARTS):
        for what, x, y, way, length in grown(part, rnd, n - 1):
            what(glass, part, rnd, x, y, way, length)
    pic = Image.new("RGB", (W, H))
    pic.putdata([(glass.born[y][x], glass.light[y][x], glass.facet[y][x]) for y in range(H) for x in range(W)])
    here = os.path.dirname(os.path.abspath(__file__))
    path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "..", "..", "..", "assets", "glass_frost.png")
    pic.save(path)


if __name__ == "__main__":
    main()
