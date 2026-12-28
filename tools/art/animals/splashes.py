"""Draws the splashes the fish make on the water (src/client/view/effects/fish_splashes.gd) into assets/fish_splashes.png:
python3 -I -B tools/art/animals/splashes.py [another file]

They are made of what the game's own water is made of (WaterEffects.splash, water.gdshader `boat_waves`): drops of one pixel
thrown up and falling back by their weight, a broken ring of single pixels running out, pale churned water coming apart, and
behind a fish right under the surface the two arms of a boat's wake, small. Nothing is outlined, nothing filled. All of it is
white here: the game colours and fades it by its age as it does its own rings and drops.

One row of cells CELL a side. Each splash of KINDS, in the order of the sheet, has first what lies on the water, seen straight
from above, its middle in the middle of the cell, LIES pictures a second; then what flies over it, the point it is thrown from
FOOT rows under the middle, FLIES pictures a second. The wake comes last, going to the right and then up to the right (the game turns
it by quarters for the other ways). The table FRAMES of fish_splashes.gd says where each begins and how many pictures it has:
change both together (this prints them).
"""
import math
import os
import random
import sys

from PIL import Image

CELL = 40
MID = CELL // 2
FOOT = 7
LIES = 12
FLIES = 24
# Pixels a world unit, and how a thing falls, in units (WaterEffects._drops_emitter).
UNIT = 16.0
WEIGHT = 9.0
# How a ring slows down, in units a second each second.
DAMP = 0.5

# By kind: "lies" and "flies", for how many seconds; "drops", groups of them: [how many, the slowest and the fastest throw
# (units a second), the angles off straight up (degrees), how wide the spot they start from (pixels), when (seconds)];
# "rings": [how many pixels, how fast, when]; "churn": [how wide (pixels), how much of it at first, for how long].
KINDS = {
    # A salmon breaking out: drops drawn up after it.
    "leap": {"lies": 0.92, "flies": 0.67, "seed": 5, "drops": [[24, 1.7, 3.5, 0, 30, 3.0, 0.0, 0.05]],
             "rings": [[30, 0.85, 0.0]], "churn": [4.0, 0.9, 0.45]},
    # One falling back in: a ring of drops thrown up and out, more of them out of its middle as the water closes; two rings.
    "plunge": {"lies": 1.2, "flies": 0.85, "seed": 11,
               "drops": [[30, 2.1, 3.3, 12, 36, 3.0, 0.0, 0.04], [10, 3.0, 4.0, 0, 9, 1.5, 0.08, 0.14]],
               "rings": [[38, 1.05, 0.0], [26, 0.7, 0.2]], "churn": [5.5, 0.9, 0.7]},
    # Something small going in: a little fish, one diving away, the points of a leister.
    "dip": {"lies": 0.8, "flies": 0.45, "seed": 4, "drops": [[11, 1.2, 2.2, 0, 38, 1.5, 0.0, 0.04]],
            "rings": [[24, 0.65, 0.0]], "churn": [2.5, 0.9, 0.3]},
}
# The wake, as a boat's (water.gdshader `boat_waves`), small: how long a piece of it is seen and how many pictures of it a second,
# how long it is along the way and how many pixels a second its fish goes; its arms' ways out of the way at its fresh end and
# for each pixel the fish is on; its feathers, slanted inward and ahead, one every WAKE_STEP pixels, WAKE_WIDE pixels wide.
WAKE_LIFE = 1.125
WAKE_TICKS = 8
WAKE_LEN = 6
WAKE_PACE = 19.0
WAKE_BEGINS = 1.0
WAKE_SPREAD = 0.36
WAKE_STEP = 3
WAKE_WIDE = 3
# A crest is as white as the drops, the trough behind it this dark (the game's colours go over both), so a splash is seen on the
# foam under a fall too; so much of the churned water is pale.
CREST = (255, 255, 255, 255)
TROUGH = (70, 106, 112, 255)
CHURN_PALE = 0.62


def drops(rng, group):
    """The drops of `group` (KINDS): [x and y where it starts, its way there, up, when], pixels and units a second."""
    n, slow, fast, least, most, wide, early, late = group
    out = []
    for _ in range(n):
        round_ = rng.random() * math.tau
        off = math.radians(least + (most - least) * math.sqrt(rng.random()))
        v = slow + (fast - slow) * rng.random()
        r = wide * math.sqrt(rng.random())
        out.append((r * math.cos(round_), r * math.sin(round_), v * math.sin(off) * math.cos(round_),
                    v * math.sin(off) * math.sin(round_), v * math.cos(off), early + (late - early) * rng.random()))
    return out


def flying(thrown, t):
    """The pixels of the drops `thrown` (drops) at `t` seconds, from the point they are thrown from."""
    out = set()
    for x, y, vx, vy, up, when in thrown:
        s = t - when
        high = up * s - 0.5 * WEIGHT * s * s
        if s >= 0.0 and high >= 0.0:
            out.add((math.floor(x + vx * s * UNIT), math.floor(y + (vy * s - high) * UNIT)))
    return out


def ring(ways, pace, s):
    """A ring `s` seconds old that left for `ways` (angles) at `pace`: {pixel: its colour}, here and there the trough within."""
    if s < 0.0:
        return {}
    r = (pace * s - 0.5 * DAMP * s * s) * UNIT
    on = {}
    for i, a in enumerate(ways):
        on[math.floor(r * math.cos(a)), math.floor(r * math.sin(a))] = CREST
        if i % 2 and r > 3.0:
            on.setdefault((math.floor((r - 1.5) * math.cos(a)), math.floor((r - 1.5) * math.sin(a))), TROUGH)
    return on


def churn(rng, wide, share, k):
    """Churned water within `wide` pixels, `share` of them at first, share `k` of its time gone: {pixel: its colour}."""
    on = {}
    for y in range(-MID, MID):
        for x in range(-MID, MID):
            d = math.hypot(x + 0.5, y + 0.5) / (wide * (0.75 + 0.5 * k))
            u, pale = rng.random(), rng.random() < CHURN_PALE
            if d < 1.0 and u < share * (1.0 - k) * (1.0 - 0.55 * d):
                on[x, y] = CREST if pale else TROUGH
    return on


def wake(age, corner):
    """A piece of wake `age` seconds old, its fish gone to the right, up to the right with `corner`: {pixel: its colour}."""
    rng = random.Random(3)
    out = {}
    left = 1.0 - age / WAKE_LIFE
    for back in range(0, WAKE_LEN, WAKE_STEP):
        away = WAKE_BEGINS + WAKE_SPREAD * (WAKE_PACE * age + back)
        for side in (-1, 1):
            # Its outer end, then on ahead and inward pixel by pixel, the trough a pixel behind.
            x, y = WAKE_LEN / 2.0 - back, side * away
            ahead, behind = (1, -side), (-1, 0)
            if corner:
                x, y = (x + y) * math.sqrt(0.5), (y - x) * math.sqrt(0.5)
                ahead, behind = ((1, 0), (0, 1)) if side < 0 else ((0, -1), (-1, 0))
            for i in range(WAKE_WIDE + corner):
                at = (math.floor(x) + ahead[0] * i, math.floor(y) + ahead[1] * i)
                seen, shade = rng.random(), rng.random()
                if seen < 0.2 + 1.1 * left:
                    out[at] = CREST
                if shade < 0.1 + 0.9 * left:
                    out.setdefault((at[0] + behind[0], at[1] + behind[1]), TROUGH)
    return out


def cell(pixels, down=0):
    """A cell with `pixels` ({pixel: its colour}) round a point `down` rows under its middle."""
    im = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    for x, y in pixels:
        if 0 <= MID + x < CELL and 0 <= MID + down + y < CELL:
            im.putpixel((MID + x, MID + down + y), pixels[x, y])
    return im


def pictures():
    """The sheet's cells and its table: {kind: [first cell of what lies, how many, first of what flies, how many]}."""
    cells, table = [], {}
    for kind, k in KINDS.items():
        rng = random.Random(k["seed"])
        thrown = [d for group in k["drops"] for d in drops(rng, group)]
        rings = [([rng.random() * math.tau for _ in range(n)], pace, when) for n, pace, when in k["rings"]]
        wide, share, lasts = k["churn"]
        lies, flies = round(k["lies"] * LIES), round(k["flies"] * FLIES)
        table[kind] = [len(cells), lies, len(cells) + lies, flies]
        for i in range(lies):
            t = (i + 0.5) / LIES
            on = churn(rng, wide, share, t / lasts) if t < lasts else {}
            for ways, pace, when in rings:
                on.update(ring(ways, pace, t - when))
            cells.append(cell(on))
        for i in range(flies):
            cells.append(cell(dict.fromkeys(flying(thrown, (i + 0.5) / FLIES), CREST), FOOT))
    n = round(WAKE_LIFE * WAKE_TICKS)
    table["wake"] = [len(cells), n, len(cells) + n, n]
    for corner in (False, True):
        cells += [cell(wake((i + 0.5) / WAKE_TICKS, corner)) for i in range(n)]
    return cells, table


def main():
    cells, table = pictures()
    sheet = Image.new("RGBA", (CELL * len(cells), CELL), (0, 0, 0, 0))
    for i, c in enumerate(cells):
        sheet.paste(c, (i * CELL, 0))
    here = os.path.dirname(os.path.abspath(__file__))
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "..", "..", "..", "assets", "fish_splashes.png")
    sheet.save(out)
    print("%d cells: %s" % (len(cells), table))


if __name__ == "__main__":
    main()
