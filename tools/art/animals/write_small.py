"""Draws the sheets of the animals into content/animals/*/sprites/creatures/ from their drawings as letters: the wolf, the horse
with the foal and its gear, the cattle, the sheep, the goats, the pigs, the dogs, the hens, the birds of the flocks and of the land, the fish, the butterfly.

    python3 -I -B write_small.py [sheet ...]

The names are those of the pictures (`wolf`, `horse_tack`, `goose_flight`, ...), all of them if none is given. A sheet as
Creatures reads it (creatures.yaml of its bundle): a row for the side (facing right), the front and the back, once for each of
`breeds` in their order, and all those once for each of `wool_looks`; the columns in the order of COLUMNS of the module that
draws the animal. A beast stands on the cell's last row, the middle of its body in the cell's middle. The birds of the flocks
have a second sheet for the air: a row for each of the five ways they fly, then their shadow from right above for each.
Takes numpy for the flights, half a minute in all.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(1, os.path.join(HERE, "..", ".."))
from PIL import Image  # noqa: E402

import flight_birds  # noqa: E402
import hand_art  # noqa: E402
import inks  # noqa: E402
import small_birds  # noqa: E402
import small_dogs  # noqa: E402
import small_donkey  # noqa: E402
import small_fish  # noqa: E402
import small_moves  # noqa: E402
import small_rider  # noqa: E402
from small_kit import OUTLINE  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "..", "content", "animals")
# The bundle of each sheet, where it is not called as the sheet.
BUNDLES = {
    "wolf_pup": "wolf", "horse_tack": "horse", "foal": "horse", "donkey_tack": "donkey", "donkey_foal": "donkey", "bull": "cow", "calf": "cow", "ram": "sheep", "lamb": "sheep", "buck": "goat", "kid": "goat",
    "hen": "chicken", "rooster": "chicken", "chick": "chicken", "raven_catch": "raven", "dog_pup": "dog", "duckling": "duck", "ostrich_chick": "ostrich", "sow": "pig", "hog": "pig", "pigling": "pig",
    "tit": "songbirds", "robin": "songbirds", "bullfinch": "songbirds", "goldfinch": "songbirds",
}
FLOCKS = list(flight_birds.FLOCKS)
RUN = ["%s_%s" % (look, kind) for kind in small_fish.RUN for look in ("spawning", "roe")]
FISH = [name for name in small_fish.FISH] + RUN
# The drawings one under another in a sheet, by what grows on the animal (of the dogs, the `breeds` of each look).
LOOKS = {"cow": ["cow", "milked"], "goat": ["goat doe", "goat milked"], "buck": ["buck downy", "buck combed"],
    "sheep": ["sheep full", "sheep half", "sheep shorn"], "ram": ["ram full", "ram half", "ram shorn"],
    "dog": ["dog " + look for look in small_dogs.LOOKS], "dog_pup": ["dog_pup " + look for look in small_dogs.LOOKS]}


def box(cells):
    """The columns and the rows `cells` take: the first ones and those past the last."""
    xs, ys = [x for x, _ in cells], [y for _, y in cells]
    return min(xs), min(ys), max(xs) + 1, max(ys) + 1


def picture(out, cells, palette, x, y):
    for (i, j), letter in cells.items():
        out.putpixel((x + i, y + j), tuple(int(palette[letter][k:k + 2], 16) for k in (1, 3, 5)) + (255,))


class Row:
    """The frames of a row and the point of them that is put on the middle of the cell's lower edge."""

    def __init__(self, frames, palette, middle, bottom):
        self.frames, self.palette, self.middle, self.bottom = frames, palette, middle, bottom


def standing(frames, palette, stand=None):
    """The row of a beast on its feet: a bird's have no outline under them, so lying it is lower and is put up."""
    left, _, right, bottom = box(stand or frames[0])
    out = []
    for cells in frames:
        under = max(0, box(cells)[3] - bottom)
        assert under <= 4, "below the ground"
        out.append({(x, y - under): letter for (x, y), letter in cells.items()} if under else cells)
    return Row(out, palette, (left + right) // 2, bottom)


def sheet(table):
    """The picture of the Rows `table`, in the smallest cells all their frames fit."""
    half = high = 0
    for row in table:
        for cells in row.frames:
            if cells:
                left, up, right, down = box(cells)
                assert down <= row.bottom, "below the ground"
                half, high = max(half, row.middle - left, right - row.middle), max(high, row.bottom - up)
    count = len(table[0].frames)
    out = Image.new("RGBA", (2 * half * count, high * len(table)))
    for j, row in enumerate(table):
        assert len(row.frames) == count
        for i, cells in enumerate(row.frames):
            picture(out, cells, row.palette, (2 * i + 1) * half - row.middle, (j + 1) * high - row.bottom)
    return out


def beast(name):
    """The rows of a beast or a bird of small_moves.py."""
    out = []
    for look in LOOKS.get(name, [name]):
        for breed in small_moves.BREEDS[name]:
            views = small_moves.build(look, breed)
            palette = inks.of(look, breed)
            out += [standing([f for state in small_moves.COLUMNS[name] for f in view[state]], palette) for view in views]
    return out


def horse(gear=""):
    """The horse's rows in each coat, its last columns under a rider: from the front and from behind in the saddle, its head
    lower; in the side's row the head alone from the front, laid over the rider. `gear`: what the "saddle", the "bags" (with
    the saddle) or the "harness" lay over those rows of any coat."""
    if gear:
        out = [ridden("wild", view, gear) for view in range(3)]
        for row, under in zip(out, [ridden("wild", view, "") for view in range(3)]):
            row.frames = [{at: c for at, c in f.items() if g.get(at) != c} for f, g in zip(row.frames, under.frames)]
            if gear == "harness":
                # Its driver sits on the cart: nothing of it is seen in the columns under a rider.
                own = sum(len(small_rider.horse("wild", 0, "")[0][state]) for state in small_moves.COLUMNS["horse"])
                row.frames[own:] = [{} for _ in row.frames[own:]]
            letters = {c for f in row.frames for c in f.values()}
            assert letters <= set(inks.GEAR) | {OUTLINE}, "a coat's ink in the gear"
        return out
    return [ridden(breed, view, "") for breed in small_moves.HORSES for view in range(3)]


def ridden(breed, view, gear):
    palette = dict(inks.of("horse", breed), **inks.GEAR)
    states = small_rider.horse(breed, view, gear)[0]
    stand = small_rider.horse(breed, view, "")[0]["stand"][0]
    frames = [f for state in small_moves.COLUMNS["horse"] for f in states[state]]
    out = standing(frames, palette, stand)
    if view:
        out.frames += small_rider.under_rider(breed, view, gear or "saddle")
        return out
    # The heads are where they are on the horse from the front.
    front = standing(small_rider.horse(breed, 1, "")[0]["stand"], palette)
    aside, down = out.middle - front.middle, out.bottom - front.bottom
    out.frames += [{(x + aside, y + down): c for (x, y), c in f.items()} for f in small_rider.heads(breed)]
    return out


def donkey_gear():
    """The rows of what the donkey wears (small_donkey.GEAR), laid over any coat in every column."""
    out = []
    palette = dict(inks.of("donkey", "wild"), **inks.GEAR)
    for gear in small_donkey.GEAR.values():
        bare, worn = small_moves.build("donkey", "wild"), small_moves.build("donkey", "wild", gear)
        for view, under in zip(worn, bare):
            stand = under["stand"][0]
            row = standing([f for state in small_moves.COLUMNS["donkey"] for f in view[state]], palette, stand)
            plain = standing([f for state in small_moves.COLUMNS["donkey"] for f in under[state]], palette, stand)
            row.frames = [{at: c for at, c in f.items() if g.get(at) != c} for f, g in zip(row.frames, plain.frames)]
            out.append(row)
    return out


def fish(name):
    """A fish's rows: all its ways of lying about one middle, the lowest frame of its swimming on the cell's last row."""
    out = []
    swims = len(small_fish.BEATS) + (1 if name in small_fish.FISH else 0)
    for view in small_fish.build(name):
        left, _, right, _ = box(view[0])
        bottom = max(box(f)[3] for f in view[:swims])
        frames = [{(x, y - max(0, box(f)[3] - bottom)): c for (x, y), c in f.items()} for f in view]
        out.append(Row(frames, inks.of(name, ""), (left + right) // 2, bottom))
    return out


def land_bird(name):
    out = []
    for view in small_birds.build(name):
        columns = small_birds.COLUMNS_OF.get(name, small_birds.COLUMNS)
        # In the air it is as low as it may be over the ground.
        sunk = max(0, max(box(f)[3] for f in view["fly"]) - box(view["stand"][0])[3])
        view["fly"] = [{(x, y - sunk): c for (x, y), c in f.items()} for f in view["fly"]]
        out.append(standing([f for state in columns for f in view[state]], inks.of(name, "")))
    return out


def catch():
    """The rows of a thing in the raven's beak (its `tack`), laid over it in every column: a small light trifle under the tip of the beak from
    the side and the front, nothing from behind and where it lies dead."""
    out = []
    beats, falls = [len(small_birds.build("raven")[0][state]) for state in ("fly", "dead")]
    for v, row in enumerate(land_bird("raven")):
        frames = []
        for i, cells in enumerate(row.frames):
            # Its feet are in the beak's inks; in the air they are drawn up.
            flies = 0 < i <= beats
            beak = [at for at, c in cells.items() if c in "Nn" and (flies or at[1] < row.bottom - 4)]
            if v == 2 or not beak or i >= len(row.frames) - falls:
                frames.append({})
                continue
            if v == 0:
                x, y = max(beak)
                x -= 1
            else:
                y = max(y for _, y in beak)
                xs = [x for x, at in beak if at == y]
                x = min(xs) + (len(xs) - 1) // 2
            thing = {(x, y): "A", (x + 1, y): "a", (x, y + 1): "a", (x + 1, y + 1): "d"}
            frames.append({at: c for at, c in thing.items() if at[1] < row.bottom})
        out.append(Row(frames, dict(row.palette, **inks.CATCH), row.middle, row.bottom))
    return out


def flight(name):
    """A bird of the flocks in the air: its middle in the middle of the cell."""
    palette = inks.of(name, "")
    ways = flight_birds.flight(name) + [[{at: OUTLINE for at in f} for f in way] for way in flight_birds.flight(name, True)]
    half = 0
    for way in ways:
        for cells in way:
            _, up, _, down = box(cells)
            half = max(half, -up, down)
    out = sheet([Row(way, palette, 0, half) for way in ways] + [Row([{(0, -half): OUTLINE}] * len(ways[0]), palette, 0, half)])
    return out.crop((0, 0, out.width, out.height * len(ways) // (len(ways) + 1)))


def drawn(name):
    """The picture of the sheet `name`."""
    if name.endswith("_flight"):
        return flight(name[:-7])
    if name == "horse":
        return sheet(horse())
    if name == "horse_tack":
        # In the cells of the horse's own sheet.
        bare = horse()
        both = sheet(bare + horse("saddle") + horse("bags") + horse("harness"))
        assert both.height % (len(bare) + 9) == 0
        cell = both.height // (len(bare) + 9)
        return both.crop((0, cell * len(bare), both.width, both.height))
    if name == "donkey_tack":
        # In the cells of the donkey's own sheet.
        bare = beast("donkey")
        both = sheet(bare + donkey_gear())
        cell = both.height // (len(bare) + 9)
        return both.crop((0, cell * len(bare), both.width, both.height))
    if name == "donkey":
        bare = beast("donkey")
        both = sheet(bare + donkey_gear())
        return both.crop((0, 0, both.width, both.height // (len(bare) + 9) * len(bare)))
    if name == "raven_catch":
        # In the cells of the raven's own sheet.
        bare = land_bird("raven")
        both = sheet(bare + catch())
        return both.crop((0, both.height // 2, both.width, both.height))
    if name == "raven":
        both = sheet(land_bird(name) + catch())
        return both.crop((0, 0, both.width, both.height // 2))
    if name in small_birds.BIRDS:
        # The drake, then the duck.
        return sheet(land_bird(name) + (land_bird("duck_hen") if name == "duck" else []))
    if name == "butterfly":
        return sheet([standing(small_fish.build(name)[0], inks.of(name, ""))])
    return sheet(fish(name) if name in FISH else beast(name))


def young_icons(sheet_name, bundle, item, names):
    """The young one in the arms (the icon of its live item), from the front: one for each of its breeds `names`, in the order
    of the sheet's, and one for them all."""
    im = drawn(sheet_name)
    high = im.height // (len(names) * 3)
    wide = im.width // len(sheet_columns(sheet_name))
    for i, name in enumerate(names):
        cell = im.crop((0, (i * 3 + 1) * high, wide, (i * 3 + 2) * high))
        x0, y0, x1, _ = cell.getbbox()
        icon = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
        icon.paste(cell.crop((x0, y0, x1, y0 + 12)), ((12 - x1 + x0) // 2, max(0, 12 - high + y0) // 2))
        for file in [item + "_" + name] + ([item] if i == 0 else []):
            hand_art.save(icon, os.path.join(OUT, bundle, "icons", file + ".png"))


def pup_icons():
    young_icons("dog_pup", "dog", "live_pup", ["%s_%s" % (look, coat) for look in small_dogs.LOOKS for coat in small_moves.BREEDS["dog_pup"]])


def pigling_icons():
    """The breeds are called as in creatures.yaml: a boar's brown one first."""
    names = ["jack_brown" if breed == "wild" else "jack_" + breed for breed in small_moves.PIGS]
    young_icons("pigling", "pig", "live_pigling", names)


def sheet_columns(name):
    """The frames of a row of the sheet of beast `name`."""
    states = small_moves.build(LOOKS.get(name, [name])[0])[0]
    return [f for state in small_moves.COLUMNS[name] for f in states[state]]


def main():
    names = ["horse_tack", "donkey_tack", "raven_catch"] + list(small_moves.COLUMNS) + [name + "_flight" for name in FLOCKS] + list(small_birds.BIRDS) + FISH
    names = [name for name in names + ["butterfly"] if name not in ("milked", "duck_hen")]
    for name in sys.argv[1:] or names:
        kind = name.replace("_flight", "")
        bundle = "flocks" if kind in FLOCKS else "fish" if name in FISH and name not in ("perch", "cave_fish") else BUNDLES.get(name, name)
        im = drawn(name)
        hand_art.save(im, os.path.join(OUT, bundle, "sprites", "creatures", name + ".png"))
        print(name, im.size)
        if name == "dog_pup":
            pup_icons()
        if name == "pigling":
            pigling_icons()


if __name__ == "__main__":
    main()
