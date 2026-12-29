"""Draws the sheets of the wild beasts of beasts.py, beasts_dry.py, beasts_bog.py, beasts_high.py, beasts_cave.py, beasts_homecats.py and beasts_litters.py (content/animals/<beast>/sprites/creatures/<beast>.png) from their
parts as letters, moved by beast_moves.py, dry_moves.py, bog_moves.py, high_moves.py and cave_moves.py.

    python3 -I -B write_beasts.py [bear fox ...]

A sheet as Creatures reads it (the beast's data/creatures.yaml): its rows are the side (facing right), the front and the back,
its columns the states of STATES. The beast stands in the cell's middle, the outline under its paws on the cell's last row.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(1, os.path.join(HERE, "..", ".."))
from PIL import Image  # noqa: E402
import bog_moves  # noqa: E402, F401 (it puts its beasts among FRAMES)
import beasts_homecats  # noqa: E402 (it puts its beasts among FRAMES)
import cave_moves  # noqa: E402, F401 (it puts its beasts among FRAMES)
import dry_camel  # noqa: E402
import dry_moves  # noqa: E402, F401 (it puts its beasts among FRAMES)
import hand_art  # noqa: E402
import high_moves  # noqa: E402
from beast_kit import bounds, picture  # noqa: E402
from beast_moves import FRAMES  # noqa: E402
from beasts import PALETTES  # noqa: E402
from beasts_litters import LITTERS  # noqa: E402 (it puts its beasts among FRAMES)

CONTENT = os.path.join(HERE, "..", "..", "..", "content", "animals")
# The squirrel and the hedgehog have too little health to limp (Wildlife.LIMP_LEAST).
SMALL = ["stand", "walk", "idle", "kneel", "sleep", "run", "hurt", "death"]
QUIET = ["stand", "walk", "idle", "limp", "kneel", "sleep", "run", "hurt", "death"]
FIGHTS = ["stand", "walk", "idle", "attack", "limp", "kneel", "sleep", "run", "hurt", "death"]
NO_LIMP = [state for state in FIGHTS if state != "limp"]
STATES = {
    "bear": FIGHTS,
    "bear_cub": QUIET,
    # It fights for its fawn alone.
    "deer": FIGHTS,
    "fawn": QUIET,
    "boar": FIGHTS,
    "piglet": QUIET,
    "fox": QUIET,
    "rabbit": QUIET,
    "squirrel": SMALL,
    "cat": FIGHTS,
    "hedgehog": SMALL,
    # Its leap is the game's (`hops`: it lifts the frog itself), so its frames are those in the air alone, set on the
    # ground; nobody strikes it.
    "frog": ["stand", "leap", "idle"],
    "fennec": QUIET,
    "gazelle": QUIET,
    # Past these its columns are those under a rider (dry_camel.STEPS).
    "camel": QUIET,
    "camel_calf": QUIET,
    "zebra": FIGHTS,
    "lion": FIGHTS,
    "ostrich": FIGHTS,
    "monitor": FIGHTS,
    # Too little health to limp, as the small ones.
    "scorpion": NO_LIMP,
    "moose": FIGHTS,
    "moose_calf": QUIET,
    # `call`: it gnaws a twig.
    "beaver": ["stand", "walk", "idle", "limp", "call", "kneel", "sleep", "run", "hurt", "death"],
    "crocodile": FIGHTS,
    "turtle": SMALL,
    "grass_snake": SMALL,
    "viper": NO_LIMP,
    # A bird: its walk is in the air, its steps on the ground are its `hop` frames.
    "heron": ["stand", "fly", "idle", "walk", "kneel", "sleep", "hurt", "death"],
    "snow_leopard": FIGHTS,
    # `call`: it stands up, looks out and whistles.
    "marmot": ["stand", "walk", "idle", "call", "kneel", "sleep", "run", "hurt", "death"],
    # Past these its steps with hay in its mouth (`fetching`).
    "pika": [*SMALL, "carry"],
    "ibex": FIGHTS,
    "yak": FIGHTS,
    "yak_calf": QUIET,
    # Birds, as the heron is.
    "eagle": ["stand", "fly", "idle", "walk", "attack", "kneel", "sleep", "hurt", "death"],
    "ptarmigan": ["stand", "fly", "idle", "walk", "kneel", "sleep", "hurt", "death"],
    # Those of the caves have too little health to limp.
    "salamander": SMALL,
    # `dig`: it comes up out of the earth, looks round and is gone again.
    "mole": ["stand", "walk", "idle", "dig", "kneel", "sleep", "run", "hurt", "death"],
    "crayfish": NO_LIMP,
    "cave_spider": NO_LIMP,
    "centipede": NO_LIMP,
    # Standing, idle and asleep it hangs from the vault; its walk is in the air.
    "bat": ["stand", "fly", "idle", "sleep", "hurt", "death"],
    # Past these a cat sits up (its tail, then washing: `sits_up`), walks with a mouse in its mouth (`fetching`) and is stroked (`petted`).
    "house_cat": ["stand", "walk", "idle", "attack", "kneel", "sleep", "run", "hurt", "death", "sit", "carry", "pet"],
    "kitten": ["stand", "walk", "idle", "kneel", "sleep", "run", "hurt", "death", "sit", "pet"],
    "mouse": ["stand", "walk", "idle", "run", "hurt", "death"],
    # The young of beasts_litters.py.
    **dict.fromkeys(LITTERS, QUIET),
}
# The bundle of a young one is its mother's.
BUNDLES = {**LITTERS, "bear_cub": "bear", "fawn": "deer", "piglet": "boar", "camel_calf": "camel", "camel_tack": "camel", "moose_calf": "moose",
           "yak_calf": "yak", "yak_tack": "yak", "kitten": "house_cat", "mouse": "house_cat"}
# The drawings one under another in a sheet, a coat each (`breeds`).
LOOKS = {"deer": ["deer", "doe"], "lion": ["lion", "lioness"], "ostrich": ["ostrich", "ostrich_hen"],
         "moose": ["moose", "moose_cow"], "ibex": ["ibex", "ibex_nanny"], "ptarmigan": ["ptarmigan", "ptarmigan_white"],
         **{kind: ["%s %s" % (kind, coat) for coat in beasts_homecats.COATS] for kind in ("house_cat", "kitten")}}


def leaps(moves):
    """The frog's leap, all its frames set on the ground."""
    ground = bounds(moves["stand"])[3]
    out = []
    for frame in moves["leap"]:
        up = ground - bounds([frame])[3]
        out.append({(x, y + up): c for (x, y), c in frame.items()})
    return out


def rows_of(name, looks=None):
    """The rows of beast `name`: [its frames, its middle column, the row under its feet, its palette]; `looks`: what it is drawn
    as, by the names of FRAMES."""
    rows = []
    for look in looks or LOOKS.get(name, [name]):
        for moves in FRAMES[look]:
            left, _top, right, ground = bounds(FRAMES[name][len(rows) % 3]["stand"] if looks else moves["stand"])
            frames = [f for state in STATES[name] for f in (leaps(moves) if state == "leap" else moves[state])]
            if name in BUNDLES and BUNDLES[name] == "house_cat" or name == "house_cat":
                # A head lowered toward the one who looks comes below the paws.
                frames = [{at: c for at, c in f.items() if at[1] < ground} for f in frames]
            rows.append([frames, (left + right) // 2, ground, PALETTES[name if looks else look]])
    return rows


def ridden(rows, gear):
    """The camel's three `rows` with its columns under a rider in `gear`: the side's hold the head alone, where it is from the front."""
    aside, down = rows[0][1] - rows[1][1], rows[0][2] - rows[1][2]
    rows[0][0] += [{(x + aside, y + down): c for (x, y), c in f.items()} for f in dry_camel.heads()]
    for view in (1, 2):
        rows[view][0] += dry_camel.under_rider(gear, view)
    return rows


def sheet_of(rows, others=()):
    """The sheet of `rows`, its cells large enough for `others` too."""
    half, high = 0, 0
    for frames, middle, ground, _palette in [*rows, *others]:
        left, top, right, bottom = bounds(frames)
        assert bottom == ground, "a frame off the ground"
        half = max(half, middle - left, right - middle)
        high = max(high, ground - top)
    sheet = Image.new("RGBA", (half * 2 * len(rows[0][0]), high * len(rows)), (0, 0, 0, 0))
    for v, (frames, middle, ground, palette) in enumerate(rows):
        for i, frame in enumerate(frames):
            cell = picture(frame, palette, (middle - half, ground - high, middle + half, ground))
            sheet.paste(cell, (i * half * 2, v * high))
    return sheet


def worn(bare, dressed):
    """What the `dressed` sheet has that the `bare` one has not."""
    out = Image.new("RGBA", bare.size, (0, 0, 0, 0))
    seen, under = dressed.load(), bare.load()
    for y in range(bare.height):
        for x in range(bare.width):
            if seen[x, y] != under[x, y] and seen[x, y][3]:
                out.putpixel((x, y), seen[x, y])
    return out


def camels():
    """The camel's sheet and that of its gear, in cells alike: the rows of the views for the saddle, the bags and the harness."""
    plain = ridden(rows_of("camel"), ())
    looks = []
    for gear in dry_camel.GEAR:
        dry_camel.camel("camel_worn", gear)
        looks.append(ridden(rows_of("camel", ["camel_worn"]), gear))
    every = [row for look in looks for row in look] + plain
    own = sheet_of(plain, every)
    gear = Image.new("RGBA", (own.width, own.height * len(looks)), (0, 0, 0, 0))
    for i, look in enumerate(looks):
        gear.paste(worn(own, sheet_of(look, every)), (0, i * own.height))
    return own, gear


def yaks():
    """The yak's sheet and that of its packs, in cells alike."""
    plain, laden = rows_of("yak"), rows_of("yak", [high_moves.laden_yak()])
    own = sheet_of(plain, laden)
    return own, worn(own, sheet_of(laden, plain))


GEARED = {"camel": camels, "yak": yaks}


def icons():
    """The kitten in the arms by its coats, the first of them for any, and a caught mouse: 12 by 12 pictures of the bag."""
    out = {}
    for i, coat in enumerate(beasts_homecats.COATS):
        moves = FRAMES["kitten " + coat][1]
        _, top, _, ground = bounds(moves["sit"])
        left, _, right, _ = bounds(moves["stand"])
        out["live_kitten_" + coat] = picture(moves["sit"][0], PALETTES["kitten " + coat], ((left + right) // 2 - 6, ground - 12, (left + right) // 2 + 6, ground))
        if i == 0:
            out["live_kitten"] = out["live_kitten_" + coat]
    dead = FRAMES["mouse"][0]["death"][-1]
    left, top, right, bottom = bounds([dead])
    middle, low = (left + right) // 2, (top + bottom) // 2 + 6
    out["caught_mouse"] = picture(dead, PALETTES["mouse"], (middle - 6, low - 12, middle + 6, low))
    for file, im in out.items():
        hand_art.save(im, os.path.join(CONTENT, "house_cat", "icons", file + ".png"))


def write(name):
    sheets = dict(zip((name, name + "_tack"), GEARED[name]())) if name in GEARED else {name: sheet_of(rows_of(name))}
    for file, sheet in sheets.items():
        hand_art.save(sheet, os.path.join(CONTENT, BUNDLES.get(file, file), "sprites", "creatures", file + ".png"))
        print(file, sheet.size)
    if name == "kitten":
        icons()


for beast in sys.argv[1:] or STATES:
    write(beast)
