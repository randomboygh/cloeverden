"""The evening landscape behind the logo on the link's card (tools/make_icon.py): a sunset over mountains and a
lake, spruces and autumn trees, a camp with a fire, the game's own deer and fox. Drawn pixel by pixel out of a few
tones, the tones run into each other by an ordered pattern; the same picture at every run."""
import math
import os
import random

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
BAYER = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
SKY = ("#1b1f47", "#262858", "#383168", "#543b75", "#77477c", "#9f567b", "#c76a72", "#e58767", "#f6ab66", "#fdcf7c", "#ffe7a3")
FAR = ("#7d5684", "#6b4b7e", "#594375")
NEAR = ("#54406f", "#473a68", "#3b3260")
SNOW = ("#ffd9a8", "#e9a596", "#a878a0")
WOODS = ("#3a3a62", "#2b3354", "#1f2b45")
GRASS = ("#7d8a3c", "#55703a", "#385434", "#25402f", "#182c28")
SPRUCE = ("#6f8f4a", "#3f6b45", "#28503f", "#1a3a36", "#11272b")
TREES = {
    "red": ("#f59a4c", "#dd6236", "#b03d32", "#7a2a35", "#4a1d30"),
    "gold": ("#ffd766", "#f0ab3c", "#c67a2e", "#8a4d2c", "#532f2b"),
}
BARK = ("#8a5a3c", "#5a3a30", "#38252a")
FIRE = ("#fff6c8", "#ffd95a", "#ff9a2e", "#e2501f")
INK = "#10151f"


def rgb(tone: str) -> tuple:
    return tuple(int(tone[i:i + 2], 16) for i in (1, 3, 5))


def tone(tones: tuple, at: float, x: int, y: int) -> tuple:
    """The tone `at` 0..1 of the way through `tones`; between two of them the pattern picks one or the other."""
    f = min(max(at, 0.0), 1.0) * (len(tones) - 1)
    i = int(f)
    if i < len(tones) - 1 and f - i > (BAYER[y % 4][x % 4] + 0.5) / 16:
        i += 1
    return rgb(tones[i])


def ridge(rng: random.Random, w: int, steps: tuple) -> list:
    """A line of heights over `w` columns: broken lines of the lengths and heights in `steps`, laid on each other."""
    out = [0.0] * w
    for length, high in steps:
        shift = rng.random() * length
        knots = [rng.random() * high for _ in range(int(w / length) + 3)]
        for x in range(w):
            k = (x + shift) / length
            i = int(k)
            out[x] += knots[i] + (knots[i + 1] - knots[i]) * (k - i)
    return out


class Scene:
    def __init__(self, w: int, h: int) -> None:
        self.w, self.h = w, h
        self.img = Image.new("RGB", (w, h))
        self.px = self.img.load()
        self.rng = random.Random(11)
        # The lake's far shore, its near one, the sun's column and the fire's place.
        self.shore, self.bank = round(h * 0.7), round(h * 0.855)
        self.sun = round(w * 0.6)
        self.fire = (round(w * 0.27), h - 17)

    def put(self, x: int, y: int, c) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[x, y] = rgb(c) if isinstance(c, str) else c

    def sky(self) -> None:
        for y in range(self.shore):
            for x in range(self.w):
                near = math.hypot((x - self.sun) / 1.9, y - self.shore + 12) / self.shore
                self.put(x, y, tone(SKY, 1.04 - near * 1.25, x, y))
        for i in range(90):
            x, y = self.rng.randrange(self.w), int(self.rng.random() ** 1.6 * self.h * 0.42)
            self.put(x, y, "#fff3d0" if i % 3 else "#b9a6d8")
            if i % 15 == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    self.put(x + dx, y + dy, "#8d7fbf")
        for y in range(-11, 12):
            for x in range(-11, 12):
                if x * x + y * y < 125:
                    self.put(self.sun + x, self.shore - 14 + y, "#fff6d2")
        self.cloud(0.53, 0.60, 66, 5)
        self.cloud(0.68, 0.535, 74, 6)
        self.cloud(0.27, 0.12, 64, 4, True)
        self.cloud(0.71, 0.085, 84, 5, True)

    def cloud(self, cx: float, cy: float, long: int, high: int, dim: bool = False) -> None:
        """A flat cloud of heaps, lit from under by the low sun."""
        tones = ("#4b3b78", "#3c3369", "#302c5d") if dim else ("#ffc98a", "#ee8f7a", "#b9668a", "#84508a")
        cx, cy = round(cx * self.w), round(cy * self.h)
        heaps = [(cx + (self.rng.random() - 0.5) * long * 0.8, self.rng.uniform(0.5, 1.0)) for _ in range(9)]
        for x in range(cx - long // 2, cx + long // 2 + 1):
            edge = 1 - abs(x - cx) / (long / 2)
            top = max(max(0.0, 1 - ((x - at) / (long * 0.13)) ** 2) ** 0.5 * size for at, size in heaps) * high * min(1.0, edge * 2.5)
            under = min(1.0, edge * 2) * high * 0.3
            for y in range(round(cy - top), round(cy + under) + 1):
                self.put(x, y, tone(tones, (cy + under - y) / (high * 1.3), x, y))

    def peak(self, cx: int, high: int, wide: int, tones: tuple, snow: float) -> None:
        """A mountain: its crest comes down from the top in a broken line, the side to the sun lit, the other in the shade."""
        rng = self.rng
        left, right = (ridge(rng, high + 2, ((9, 5), (3, 2))) for _ in range(2))
        crest, at = [], 0.0
        way = rng.choice((-1, 1))
        for y in range(high + 2):
            if rng.random() < 0.16:
                way = -way
            at += way * rng.uniform(0.2, 1.1)
            crest.append(at)
        spurs = [(rng.uniform(-0.8, 0.8), rng.uniform(0.25, 0.6)) for _ in range(7)]
        lit_left = self.sun < cx
        for y in range(high + 1):
            grown = (y / high) ** 0.88 * wide / 2
            x0, x1 = cx - grown - left[y] * min(1, y / 6), cx + grown + right[y] * min(1, y / 6)
            for x in range(round(x0), round(x1) + 1):
                lit = (x < cx + crest[y]) == lit_left
                shade = 0.12 if lit else 0.68
                for u, down in spurs:
                    # Lesser crests: each a slanting seam that is lit on one side.
                    seam = cx + u * grown + crest[y] * 0.6
                    if y > down * high and 0 <= (x - seam) * (1 if lit_left else -1) < 2 + (y - down * high) * 0.3:
                        shade += 0.3 if lit else -0.2
                        break
                yy = self.shore - high + y
                if snow and y < snow * high + (x * 5 % 7) * 0.8 + abs(x - cx) * 0.12:
                    self.put(x, yy, SNOW[0 if lit and shade < 0.3 else 1 if lit else 2])
                else:
                    self.put(x, yy, tone(tones, shade + y / high * 0.2, x, yy))

    def mountains(self) -> None:
        w = self.w
        for x, high, wide, snow in ((0.13, 47, 120, 0.3), (0.31, 58, 140, 0.36), (0.44, 38, 96, 0.2), (0.9, 60, 150, 0.36),
                                    (0.76, 40, 90, 0.22), (1.0, 44, 100, 0.25), (0.0, 40, 90, 0.2), (0.22, 40, 84, 0.2)):
            self.peak(round(x * w), high, wide, FAR, snow)
        for x, high, wide in ((0.05, 30, 110), (0.2, 24, 90), (0.37, 27, 110), (0.5, 15, 80), (0.71, 17, 80), (0.83, 29, 110), (0.97, 25, 90)):
            self.peak(round(x * w), high, wide, NEAR, 0.0)
        # Mist over the water, then the far wood in two rows.
        for y in range(self.shore - 16, self.shore):
            for x in range(self.w):
                if (y - self.shore + 16) / 22 > (BAYER[y % 4][x % 4] + 0.5) / 16:
                    self.put(x, y, "#c97f86" if abs(x - self.sun) < 70 else "#8d6088")
        for row, (tall, foot) in enumerate(((7, -2), (10, 1))):
            hill = ridge(self.rng, self.w, ((60, 5), (17, 3)))
            x = -3
            while x < self.w + 4:
                tip = tall * self.rng.uniform(0.55, 1.0) + hill[min(max(x, 0), self.w - 1)] * 0.7
                # The wood opens where the sun goes down.
                tip *= 0.45 + 0.55 * min(1.0, abs(x - self.sun) / 75)
                for y in range(round(tip) + 1):
                    half = 0.4 + (y % 4) * 0.35 + y * 0.2
                    for dx in range(-round(half), round(half) + 1):
                        if self.shore + foot - round(tip) + y < self.shore + 1:
                            self.put(x + dx, self.shore + foot - round(tip) + y, WOODS[row + (dx > 0)])
                x += self.rng.randint(3, 5)

    def lake(self) -> None:
        """What stands over the far shore, upside down, darker and torn by ripples, with the sun's path over it."""
        high = self.h - self.shore
        above = self.img.copy().load()
        for y in range(self.shore, self.h):
            deep = (y - self.shore) / high
            sway = math.sin(y * 1.9) * (0.6 + deep * 2.5)
            for x in range(self.w):
                from_y = self.shore - 1 - int((y - self.shore) * 1.7)
                r, g, b = above[min(max(round(x + sway), 0), self.w - 1), max(from_y, 0)]
                self.put(x, y, (int(r * 0.78 + 6), int(g * 0.8 + 12), int(b * 0.84 + 20)))
        for _ in range(230):
            y = self.shore + 1 + int(self.rng.random() ** 1.3 * (high - 2))
            deep = (y - self.shore) / high
            x = round(self.rng.gauss(self.sun, 9 + deep * 26))
            for i in range(self.rng.randint(2, 4 + int(deep * 8))):
                self.put(x + i, y, "#ffe9a8" if abs(x - self.sun) < 12 else "#f8b56e")
        for _ in range(110):
            x, y = self.rng.randrange(self.w), self.rng.randrange(self.shore + 2, self.h)
            for i in range(self.rng.randint(3, 9)):
                self.put(x + i, y, "#a86f93" if y % 2 else "#5a4a80")

    def ground(self) -> None:
        """The near bank: higher at the picture's sides, lit by the fire, grass along its edge."""
        line = ridge(self.rng, self.w, ((40, 4), (11, 2)))
        self.top = []
        for x in range(self.w):
            side = abs(x / self.w - 0.56) * 2
            self.top.append(round(self.bank + 8 - side ** 2 * 17 - line[x]))
        fx, fy = self.fire
        for x in range(self.w):
            for y in range(self.top[x], self.h):
                glow = max(0.0, 1 - math.hypot((x - fx) / 1.9, y - fy) / 25)
                shade = 0.42 + (y - self.top[x]) / 60 + (0.12 if (x * 13 + y * 7) % 11 == 0 else 0) - glow * 0.75
                self.put(x, y, tone(GRASS, shade, x, y))
                if glow > 0.45 and (x + y * 3) % 5 == 0:
                    self.put(x, y, "#c99a45")
            if x % 2 == 0 or self.rng.random() < 0.4:
                for i in range(self.rng.randint(1, 4)):
                    self.put(x, self.top[x] - i, GRASS[1] if abs(x - self.sun) < 90 or i == 0 else GRASS[2])
        for _ in range(70):
            x = self.rng.randrange(self.w)
            y = self.rng.randrange(self.top[x] + 2, self.h)
            c = self.rng.choice(("#e86a4a", "#f3c14e", "#d9d2e8", "#c06bb0"))
            self.put(x, y, c)
            self.put(x, y + 1, GRASS[3])

    def reeds(self, cx: int, many: int) -> None:
        for _ in range(many):
            x = cx + self.rng.randint(-9, 9)
            tall = self.rng.randint(7, 14)
            for i in range(tall):
                self.put(x + (i > tall * 0.7), self.top[min(max(x, 0), self.w - 1)] + 2 - i, GRASS[2] if i < 5 else GRASS[1])
            if tall > 9:
                for i in range(3):
                    self.put(x + 1, self.top[min(max(x, 0), self.w - 1)] + 1 - tall + i, BARK[1])

    def spruce(self, cx: int, foot: int, tall: int, from_right: bool) -> None:
        """Boughs in tiers, drooping, the side to the sun lit, a dark line round the whole."""
        cells = {}
        for i in range(4):
            for dx in (-1, 0, 1):
                cells[cx + dx, foot - i] = BARK[1 if (dx > 0) == from_right else 2]
        tiers = max(4, tall // 7)
        for t in range(tiers):
            top = foot - 3 - tall + t * tall * 0.86 / tiers
            deep = tall / tiers * 1.6
            wide = 1.5 + (t + 1) * tall * 0.27 / tiers
            for j in range(int(deep) + 1):
                half = wide * (j / deep) ** 0.8
                for dx in range(-round(half), round(half) + 1):
                    # The hem of a tier is toothed.
                    if j > deep - 2 and (dx + t) % 3 == 0:
                        continue
                    u = dx / max(half, 1) * (1 if from_right else -1)
                    shade = 0.5 - u * 0.42 + (0.28 if j < deep * 0.3 and t else 0) - (0.12 if j > deep * 0.75 else 0)
                    x, y = cx + dx, round(top + j)
                    cells[x, y] = tone(SPRUCE, shade, x, y)
        self.stamp(cells)

    def tree(self, cx: int, foot: int, tall: int, kind: str, from_right: bool) -> None:
        """An autumn tree: a trunk with boughs, a crown of round clumps of leaves, each lit on its own."""
        tones = TREES[kind]
        cells = {}
        for i in range(round(tall * 0.6)):
            half = 2.2 - i / tall * 2 + (1.5 if i < 2 else 0)
            for dx in range(-round(half), round(half) + 1):
                cells[cx + dx + round(math.sin(i / 7) * 1.2), foot - i] = BARK[0 if (dx > 0) == from_right and dx else 1 if dx == 0 else 2]
        r = tall * 0.36
        clumps = []
        for i in range(26):
            a, d = self.rng.random() * math.tau, self.rng.random() ** 0.6
            clumps.append((cx + math.cos(a) * d * r * 1.05, foot - tall * 0.66 + math.sin(a) * d * r * 0.8, r * self.rng.uniform(0.3, 0.46)))
        clumps.sort(key=lambda c: -c[1])
        side = 0.75 if from_right else -0.75
        for x0, y0, size in clumps:
            for y in range(int(y0 - size), int(y0 + size) + 1):
                for x in range(int(x0 - size), int(x0 + size) + 1):
                    u, v = (x - x0) / size, (y - y0) / size
                    if u * u + v * v > 1 - 0.22 * ((x * 5 + y * 3) % 4 == 0):
                        continue
                    whole = (x - cx) / r * side * 0.22 - (y - foot + tall * 0.66) / r * 0.16
                    cells[x, y] = tone(tones, 0.5 - (u * side - v * 0.6) * 0.38 - whole, x, y)
        self.stamp(cells)
        for _ in range(tall // 3):
            x = cx + self.rng.randint(-tall // 2, tall // 2)
            if 0 <= x < self.w:
                self.put(x, min(self.h - 1, max(self.top[x], foot + self.rng.randint(-1, 7))), tones[self.rng.randint(0, 2)])

    def stamp(self, cells: dict) -> None:
        for x, y in cells:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) not in cells:
                    self.put(x + dx, y + dy, INK)
        for (x, y), c in cells.items():
            self.put(x, y, c)

    def cabin(self, x0: int, foot: int) -> None:
        """A log cabin with lit windows, its roof of red tiles as the game's."""
        cells = {}
        wide, wall, roof = 44, 15, 14
        for y in range(wall):
            for x in range(wide):
                c = "#a8693f" if y % 4 == 0 else "#8a5236" if y % 4 < 3 else "#4e2f2b"
                if x in (0, 1, wide - 2, wide - 1):
                    c = "#c48a55" if y % 4 < 2 else "#7a4a33"
                cells[x0 + x, foot - wall + 1 + y] = c
        for x1, w1, h1, y1 in ((7, 9, 7, 4), (28, 9, 7, 4)):
            for y in range(-1, h1 + 1):
                for x in range(-1, w1 + 1):
                    frame = x in (-1, w1 // 2, w1) or y in (-1, h1 // 2, h1)
                    cells[x0 + x1 + x, foot - wall + y1 + y] = "#4a2b26" if frame else "#ffe489" if y < h1 // 2 else "#ffbe4d"
        for y in range(11):
            for x in range(7):
                cells[x0 + 19 + x, foot - 10 + y] = "#5d382d" if x in (0, 6) or y == 0 else "#734734" if x % 2 else "#64402f"
        cells[x0 + 24, foot - 5] = "#ffd95a"
        for y in range(roof):
            inset = round((roof - 1 - y) * 0.55)
            for x in range(-4 + inset, wide + 4 - inset):
                tile = (x + (y // 3) * 2) % 5 == 0 or y % 3 == 2
                cells[x0 + x, foot - wall - roof + 1 + y] = "#5f2530" if tile else "#b5473a" if y < 4 else "#96383a"
        for y in range(9):
            for x in range(6):
                cells[x0 + 32 + x, foot - wall - roof - 5 + y] = "#8f8792" if (x + y // 2 * 3) % 5 else "#5f5a6b"
        self.stamp(cells)
        x, y = x0 + 35.0, foot - wall - roof - 8
        for i in range(17):
            size = 1 + i * 0.16
            for dy in range(-round(size), round(size) + 1):
                for dx in range(-round(size), round(size) + 1):
                    if dx * dx + dy * dy <= size * size and (i < 7 or (BAYER[int(y + dy) % 4][int(x + dx) % 4] > i - 5)):
                        self.put(round(x + dx), round(y + dy), "#c9a3b4" if dy < 0 else "#9c7ba0")
            x += 0.5 + math.sin(i * 0.8) * 0.8
            y -= 1.7
        # The windows' light on the grass.
        for x1 in (11, 32):
            for y in range(1, 7):
                for x in range(-3 - y // 2, 4 + y // 2):
                    if (x + y) % 2:
                        self.put(x0 + x1 + x, foot + y, "#b98d44")

    def camp(self) -> None:
        fx, fy = self.fire
        cells = {}
        for i in range(-6, 7):
            for j in range(2):
                cells[fx + i, fy + j - round(abs(i) * 0.25)] = BARK[0] if j == 0 else BARK[1]
        for i in (-8, -5, -2, 2, 5, 8):
            for dx in range(3):
                cells[fx + i + dx - 1, fy + 2 + (abs(i) < 6)] = "#a39aa2" if dx < 2 else "#6b6472"
                cells[fx + i + dx - 1, fy + 3 + (abs(i) < 6)] = "#5a5463"
        self.stamp(cells)
        for shift, tall, wide in ((-3, 8, 2.6), (3, 9, 2.6), (0, 15, 3.8)):
            for j in range(tall):
                t = j / tall
                half = wide * math.sin(math.pi * (0.28 + 0.72 * t)) ** 0.8
                for dx in range(-round(half), round(half) + 1):
                    u = abs(dx) / (half + 0.5)
                    at = max(u * 0.75, t * 0.8)
                    self.put(fx + shift + dx + round(math.sin(j * 0.7) * t * 1.4), fy - 1 - j, FIRE[min(3, int(at * 4))])
        for _ in range(16):
            x, y = fx + self.rng.randint(-8, 9), fy - self.rng.randint(16, 40)
            self.put(x, y, FIRE[self.rng.randint(1, 2)])
        # A log to sit on.
        cells = {}
        for i in range(17):
            for j in range(4):
                cells[fx + 15 + i, fy + 1 + j] = BARK[0] if j == 0 else BARK[1] if j < 3 else BARK[2]
        for j in range(4):
            cells[fx + 15, fy + 1 + j] = "#e0b27a"
            cells[fx + 16, fy + 1 + j] = "#c08a58" if j in (1, 2) else "#e0b27a"
        self.stamp(cells)

    def beast(self, name: str, frames: int, frame: int, x: int, foot: int, left: bool) -> None:
        """An animal of the game, seen from its side."""
        sheet = Image.open(os.path.join(ROOT, "content", "animals", name, "sprites", "creatures", name + ".png")).convert("RGBA")
        w, h = sheet.width // frames, sheet.height // 3
        one = sheet.crop((frame * w, 0, (frame + 1) * w, h))
        one = one.crop(one.getbbox())
        if left:
            one = one.transpose(Image.FLIP_LEFT_RIGHT)
        self.img.paste(one, (x, foot - one.height + 1), one)

    def birds(self) -> None:
        for x, y in ((0.46, 0.53), (0.485, 0.51), (0.51, 0.525), (0.535, 0.505)):
            x, y = round(x * self.w), round(y * self.h)
            for dx, dy in ((-2, -1), (-1, 0), (0, 1), (1, 0), (2, -1)):
                self.put(x + dx, y + dy, "#3a2c50")


def landscape(w: int, h: int) -> Image.Image:
    s = Scene(w, h)
    s.sky()
    s.mountains()
    s.lake()
    s.ground()
    s.birds()
    at = lambda x: round(x * w)
    s.reeds(at(0.44), 12)
    s.reeds(at(0.67), 9)
    s.spruce(at(0.985), h - 26, 62, False)
    s.spruce(at(0.735), h - 23, 38, False)
    s.tree(at(0.925), h - 25, 50, "gold", False)
    s.cabin(at(0.775), h - 17)
    s.spruce(at(0.015), h - 26, 66, True)
    s.spruce(at(0.165), h - 27, 42, True)
    s.tree(at(0.09), h - 20, 56, "red", True)
    s.beast("deer", 20, 0, at(0.555), h - 13, True)
    s.beast("fox", 20, 0, at(0.40), h - 5, True)
    s.camp()
    s.spruce(at(0.985), h - 4, 34, False)
    return s.img
