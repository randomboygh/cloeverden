"""What each card of the collections shows (pictures.py `still`): the thing itself (insects.py, fishes.py, finds.py), the scene far
behind it (shots.gd), what lies beside it (props.py)."""
import numpy as np
import finds, fishes, insects, props as p, trophies
from model import disc, dome, mix, noise, yy


def look(draw, shot, x, y, k=2, **more):
    return {'draw': draw, 'shot': shot, 'at': (x, y), 'k': k, **more}


def tail(thing):
    """Where a fish leaves the water: the foot of its tail."""
    ys, xs = np.where(thing.on)
    low = ys > ys.max() - 26
    return xs[low].mean(), min(ys.max() - 7, 190)


def leap(shot, x, y, draw, seed=1, r=27, tall=1.0, dark=(20, 52, 84), col=('#7fb7d4', '#c9e8f4', '#ffffff'), pads=(), leaves=(), **more):
    """A fish over the water it leaps out of: its rings, the crown before its tail; leaves lie on the water, a lily's or fallen ones."""
    def under(f):
        for q in pads:
            p.pad(f, *q)
        for a, b, c in leaves:
            p.leaf(f, a, b, 7, c, lobes=3, seed=int(a[0]))
    return look(draw, shot, x, y, under=under if pads or leaves else None, soft=1.1, shade=(9, 20, .6),
        wet=lambda a, t: p.ripples(a, *tail(t), [r * .9, r * 1.5, r * 2.2, r * 3.0], dark=dark),
        over=lambda f, t: p.splash(f, *tail(t), r, seed, tall, col), **more)


def cave(shot, x, y, draw, colour, light=.62, stones=('#3c3a4c', '#525066', '#6a6880'), seed=1, **more):
    """A gem in the dim hall it grew in, lit by it."""
    return look(draw, shot, x, y, light=light, vivid=.8, glow=(colour, 30.0, .9), soft=1.6, shade=(3, 7, .9),
        under=lambda f: p.pebbles(f, 13, seed, (0, 172, 184, 216), (6, 14), stones), **more)


VIOLET = ('#6a4bb0', '#9a7ae0', '#d8c6ff')
BLUE = ('#2b4fb8', '#5b8cf0', '#c4dcff')
WHITE = ('#e8e4ea', '#ffffff', '#ffffff')
CORN = {'n': 12, 'wide': .34, 'rings': 2, 'heart': ('#2a2a6a', '#6a5ad0')}
DAISY = {'n': 15, 'wide': .30, 'tip': .7}
AUTUMN = [('#8a2a18', '#d85a24', '#ffb04a'), ('#8a5a12', '#e0a42a', '#ffe27a'), ('#6a1a1e', '#b8322c', '#f07a4a')]
FROST = ('#8fb4d8', '#d6e8f6', '#ffffff')
SUNSET = ('#7a86c4', '#c6cdf2', '#fff4ea')

SAVANNA = ('#8a6a2c', '#c9a04a', '#f0d68a')

THINGS = {
    # Insects.
    'butterfly_white': look(insects.white, 'poppies', 150, 300, under=lambda f: (p.poppy(f, 34, 176, 34, 1), p.poppy(f, 152, 186, 30, 3),
        p.poppy(f, 150, 38, 21, 5), p.poppy(f, 26, 52, 17, 2))),
    'butterfly_yellow': look(insects.yellow, 'tulips', 200, 250, under=lambda f: (p.leaf(f, (150, 220), (178, 120), 12, bend=8),
        p.flower(f, 146, 178, 32, VIOLET, 9, .5), p.flower(f, 36, 184, 27, VIOLET, 9, .5, seed=4), p.flower(f, 30, 44, 19, VIOLET, 9, .5, seed=6))),
    'butterfly_orange': look(insects.orange, 'feathers', 210, 250, under=lambda f: (p.flower(f, 40, 180, 32, BLUE, **CORN),
        p.flower(f, 150, 170, 27, BLUE, seed=5, **CORN), p.flower(f, 146, 36, 19, BLUE, seed=7, **CORN))),
    'butterfly_blue': look(insects.blue, 'steppe', 200, 180, under=lambda f: (p.flower(f, 38, 176, 33, WHITE, **DAISY),
        p.flower(f, 152, 182, 28, WHITE, seed=3, **DAISY), p.flower(f, 150, 40, 20, WHITE, seed=5, **DAISY))),
    'butterfly_purple': look(insects.purple, 'alpine_meadow', 140, 220, under=lambda f: (p.leaf(f, (20, 214), (74, 130), 25, lobes=4, bend=-8),
        p.leaf(f, (176, 210), (112, 150), 24, lobes=4, bend=9, seed=3), p.leaf(f, (4, 24), (66, 58), 20, lobes=4, seed=5),
        p.leaf(f, (182, 60), (120, 26), 19, lobes=4, seed=6), p.acorn(f, 92, 196, 24, 1.1))),
    'ladybird': look(insects.ladybird, 'steppe', 100, 270, under=lambda f: (p.stem(f, [(4, 222), (22, 186), (40, 172)], 5), p.leaf(f, (22, 206), (166, 14), 74, ('#245f2c', '#4d9a3a', '#a9d65c'), bend=-10, veins=6),
        [p.dew(f, *q) for q in ((46, 74, 6), (136, 164, 8), (150, 146, 4), (120, 34, 4.5), (38, 150, 3.5), (112, 184, 3.2))])),
    'stag_beetle': look(insects.stag, 'wood', 120, 240, under=lambda f: (p.leaf(f, (20, 34), (70, 6), 17, AUTUMN[1], lobes=4, seed=8), p.log(f, (-12, 146), (198, 92), 50),
        p.leaf(f, (178, 214), (118, 178), 20, lobes=4, bend=6, seed=3), p.leaf(f, (4, 206), (56, 180), 18, AUTUMN[0], lobes=4, seed=5), p.acorn(f, 156, 40, -30, 1.1))),
    'rose_chafer': look(insects.chafer, 'alpine_meadow', 300, 250, under=lambda f: (p.leaf(f, (92, 120), (2, 30), 26, teeth=2.5, bend=8), p.leaf(f, (92, 120), (184, 36), 26, teeth=2.5, bend=-8, seed=4),
        p.leaf(f, (92, 120), (14, 212), 26, teeth=2.5, bend=-8, seed=6), p.leaf(f, (92, 120), (176, 214), 24, teeth=2.5, bend=8, seed=7), p.rose(f, 92, 116, 88))),
    'grasshopper': look(insects.grasshopper, 'feathers', 110, 70, under=lambda f: (p.blade(f, (150, 226), (30, 6), 6, 14), p.blade(f, (20, 226), (64, 20), 6, -12), p.blade(f, (176, 226), (150, 40), 6, 9),
        p.blade(f, (-14, 196), (196, 122), 13, 14), p.flower(f, 154, 190, 21, WHITE, **DAISY), p.flower(f, 26, 40, 16, WHITE, seed=4, **DAISY))),
    'dragonfly': look(insects.dragonfly, 'lake_water', 262, 318, soft=1.6, under=lambda f: (p.pad(f, 34, 186, 34, 60), p.pad(f, 156, 196, 28, 140), p.pad(f, 160, 34, 22, 200), p.lily(f, 38, 176, 17),
        p.cattail(f, (112, 226), (66, -14), (.52, .86), 6.5), p.blade(f, (140, 226), (152, 70), 4, 8))),
    # Trophy fish.
    'roach': leap('lake_water', 262, 330, fishes.roach, 3),
    'perch': leap('lake_water', 214, 262, fishes.perch, 5),
    'pike': leap('lake_dawn', 236, 262, fishes.pike, 7, 30),
    'tench': leap('lake_dawn', 262, 330, fishes.tench, 9, pads=((28, 40, 22, 40), (158, 30, 26, 150), (24, 196, 24, 80))),
    'burbot': leap('winter_river', 130, 250, fishes.burbot, 11, col=FROST),
    'catfish': leap('lake_night', 250, 262, fishes.catfish, 13, 31, col=SUNSET, light=1.35),
    'salmon': leap('rapids', 300, 250, fishes.salmon, 15, 31, 1.2),
    'cod': leap('island', 436, 130, fishes.cod, 17, dark=(6, 34, 96)),
    'parrotfish': leap('island', 384, 240, fishes.parrotfish, 19, dark=(8, 74, 120)),
    'spawning_sockeye': leap('leaf_fall', 330, 70, fishes.ALL['spawning_sockeye'], 21, leaves=(((22, 30), (44, 44), AUTUMN[1]), ((160, 60), (142, 78), AUTUMN[0]), ((26, 150), (46, 140), AUTUMN[2]))),
    'roe_sockeye': leap('leaf_fall', 150, 72, fishes.ALL['roe_sockeye'], 23, leaves=(((160, 34), (142, 48), AUTUMN[1]), ((20, 90), (40, 98), AUTUMN[0]))),
    'spawning_atlantic': leap('waterfall', 150, 200, fishes.ALL['spawning_atlantic'], 25, 31, 1.2),
    'roe_atlantic': leap('waterfall', 150, 330, fishes.ALL['roe_atlantic'], 27, 30, 1.2),
    'spawning_pink': leap('river', 120, 170, fishes.ALL['spawning_pink'], 29),
    'roe_pink': leap('river', 330, 250, fishes.ALL['roe_pink'], 31),
    # Trophies of the hunt.
    'stag_antlers': look(trophies.stag_antlers, 'birch_grove', 240, 230, under=lambda f: (p.fern(f, (-6, 214), (62, 150), 26, -10), p.fern(f, (190, 214), (124, 152), 26, 10))),
    'moose_antlers': look(trophies.moose_antlers, 'swamp', 260, 290, under=lambda f: (p.cattail(f, (22, 226), (10, 96), (.55, .88), 5), p.blade(f, (44, 226), (34, 130), 5, -8),
        p.cattail(f, (164, 226), (176, 108), (.55, .88), 5), p.blade(f, (142, 226), (150, 140), 5, 8))),
    'ibex_horns': look(trophies.ibex_horns, 'mountain', 214, 356, under=lambda f: p.pebbles(f, 13, 4, (0, 176, 184, 216), (6, 14))),
    'gazelle_horns': look(trophies.gazelle_horns, 'savanna', 240, 110, under=lambda f: [p.blade(f, (x, 226), (x + b, 226 - h), 4, b, SAVANNA) for x, b, h in ((18, 14, 100), (34, -10, 74), (52, 12, 56), (132, -9, 60), (150, 12, 84), (168, -12, 104))]),
    'yak_horns': look(trophies.yak_horns, 'alpine_meadow', 256, 165, under=lambda f: (p.flower(f, 28, 188, 24, WHITE, **DAISY), p.flower(f, 156, 194, 21, VIOLET, 9, .5, seed=4), p.flower(f, 160, 20, 14, WHITE, seed=5, **DAISY))),
    'boar_tusks': look(trophies.boar_tusks, 'maple_wood', 330, 230, under=lambda f: (p.leaf(f, (12, 214), (52, 186), 18, AUTUMN[0], lobes=4, seed=5), p.leaf(f, (176, 218), (132, 196), 18, AUTUMN[1], lobes=4, seed=3),
        p.acorn(f, 92, 118, 24, 1.2), p.acorn(f, 72, 104, -30, 1.0))),
    'bear_claw': look(trophies.bear_claw, 'taiga', 240, 220, under=lambda f: (p.cone(f, 36, 176, 50, 15), p.cone(f, 154, 34, -30, 12), p.fern(f, (-6, 216), (60, 160), 24, -8))),
    'wolf_fang': look(trophies.wolf_fang, 'snow_field', 240, 210, light=.74, under=lambda f: (p.snow(f, 176, 5), p.cone(f, 150, 184, 30, 12))),
    'crocodile_skull': look(trophies.crocodile_skull, 'mangrove', 160, 240, under=lambda f: (p.pad(f, 24, 186, 24, 40), p.pad(f, 160, 192, 26, 150), p.pad(f, 162, 40, 18, 80), p.lily(f, 28, 178, 14))),
    'lion_mane': look(trophies.lion_mane, 'savanna', 240, 200, under=lambda f: [p.blade(f, (x, 226), (x + b, 226 - h), 4, b, SAVANNA) for x, b, h in ((14, 16, 120), (32, -12, 90), (150, 12, 96), (170, -14, 130))]),
    'ostrich_plume': look(trophies.ostrich_plume, 'savanna', 200, 300, light=.8, under=lambda f: p.pebbles(f, 9, 6, (0, 180, 184, 216), (4, 10), ('#c9a87a', '#e4cda0', '#a88a5c'))),
    'eagle_feather': look(trophies.eagle_feather, 'cliffs', 240, 210, under=lambda f: p.pebbles(f, 11, 8, (0, 178, 184, 216), (6, 13))),
    'viper_slough': look(trophies.viper_slough, 'wood_floor', 240, 210, under=lambda f: (p.fern(f, (190, 206), (122, 128), 28, 10), p.log(f, (-12, 60), (90, 20), 34), p.leaf(f, (8, 160), (44, 140), 16, AUTUMN[1], lobes=4, seed=3))),
    # Finds.
    'ammonite': look(finds.ammonite, 'island', 96, 200, under=lambda f: p.pebbles(f, 13, 3, (0, 168, 184, 214), (6, 14))),
    'fossil_bone': look(finds.fossil_bone, 'fossils', 210, 330, under=lambda f: p.pebbles(f, 12, 5, (0, 176, 184, 216), (5, 12), ('#a5855c', '#c4a274', '#8a6c4c', '#d8bd92'))),
    'leaf_fossil': look(finds.leaf_fossil, 'geode', 200, 330, under=lambda f: (p.fern(f, (-6, 200), (70, 120), 30, -10), p.fern(f, (190, 206), (122, 128), 30, 10), p.fern(f, (188, 14), (128, 60), 22, -8), p.fern(f, (-4, 10), (54, 52), 22, 8))),
    'lodestone': look(finds.lodestone, 'mountain', 214, 356, under=lambda f: p.pebbles(f, 14, 7, (0, 166, 184, 214), (5, 13), ('#4a4a56', '#666672', '#84848c', '#5a5148'))),
    'geode': look(finds.geode, 'geode', 262, 330, under=lambda f: p.pebbles(f, 13, 9, (0, 174, 184, 216), (6, 13))),
    'amber': look(finds.amber, 'amber', 300, 262, under=lambda f: (p.pebbles(f, 8, 4, (0, 180, 184, 216), (4, 9), ('#c89a5c', '#a88052', '#dcb880')), p.cone(f, 34, 176, 60, 15), p.cone(f, 156, 44, -30, 12), [p.blade(f, (150, 206), (118 + i * 13, 168 + abs(i - 2) * 5), 1.5, i - 2, ('#2c5a34', '#4f8a44', '#86b45a')) for i in range(5)])),
    'seashell': look(finds.seashell, 'sea_gifts', 240, 205, under=lambda f: (p.starfish(f, 150, 184, 25, 20), p.pebbles(f, 9, 6, (0, 178, 122, 216), (4, 10), ('#c9a88a', '#e4cdb0', '#a88a78', '#f0e4d4')))),
    'murex': look(finds.murex, 'island', 232, 262, under=lambda f: (p.starfish(f, 154, 46, 19, 50, ('#7a2a5a', '#c65a9a', '#ffb4d8')), p.pebbles(f, 9, 8, (0, 184, 184, 216), (4, 9), ('#e8d8b4', '#c4a884', '#f4ead0')))),
    'pearl': look(finds.pearl, 'river', 200, 170, soft=1.2, wet=lambda a, t: p.ripples(a, 92, 118, [74, 92, 112], squash=.62), under=lambda f: (p.pebbles(f, 16, 12, (0, 164, 184, 214), (6, 13)), p.blade(f, (20, 226), (34, 60), 5, 12), p.blade(f, (30, 226), (10, 90), 4, -9), p.blade(f, (170, 226), (158, 110), 5, -10))),
    'feather': look(finds.feather, 'wood', 110, 100, under=lambda f: (p.flower(f, 146, 176, 27, WHITE, **DAISY), p.flower(f, 160, 118, 15, WHITE, seed=8, **DAISY), p.flower(f, 34, 48, 21, VIOLET, 9, .5, seed=3), p.blade(f, (110, 226), (150, 60), 5, -14), p.blade(f, (12, 226), (24, 90), 5, 9))),
    'mammoth_tusk': look(finds.mammoth_tusk, 'snow_field', 240, 210, light=.74, under=lambda f: (p.snow(f, 176, 5), p.pebbles(f, 6, 3, (4, 186, 180, 212), (5, 10), ('#8a93a8', '#a9b2c4')))),
    # Gems.
    'crystal': cave('amethyst_cave', 266, 214, finds.crystal, (190, 214, 255)),
    'amethyst': cave('amethyst_cave', 236, 206, finds.amethyst, (190, 110, 255)),
    'emerald': cave('emerald_cave', 222, 214, finds.emerald, (70, 255, 160)),
    'topaz': cave('topaz_cave', 246, 214, finds.topaz, (255, 190, 80)),
    'ruby': cave('ruby_cave', 246, 208, finds.ruby, (255, 80, 130)),
    'turquoise': cave('turquoise_cave', 210, 176, finds.turquoise, (80, 230, 230)),
}

# How each thing goes whole into the windows of all the frames (model.py `seen_from`: how large, how turned, moved by), found by
# `make_cards.py fits`.
FITS = {
    'butterfly_white': (1, 0, (3, 20)), 'butterfly_yellow': (1, 0, (-4, 26)), 'butterfly_orange': (1, 0, (-1, 9)), 'butterfly_blue': (1, 0, (0, 14)),
    'butterfly_purple': (1, 0, (-1, 10)), 'ladybird': (.9, 0, (0, 11)), 'stag_beetle': (.82, 6, (1, 13)), 'rose_chafer': (.88, 0, (0, 8)),
    'grasshopper': (.82, 8, (-2, 1)), 'dragonfly': (.8, -12, (1, 13)), 'roach': (1, -18, (3, 3)), 'perch': (1, 0, (-14, 11)),
    'pike': (.9, -18, (-5, 1)), 'tench': (1, 0, (-14, 16)), 'burbot': (1, 2, (16, 23)), 'catfish': (.94, 16, (1, 14)), 'salmon': (.94, -18, (-4, 0)),
    'cod': (1, 0, (-12, 17)), 'parrotfish': (1, 0, (11, 16)), 'spawning_sockeye': (.9, 18, (0, 5)), 'roe_sockeye': (.96, -18, (-4, 2)),
    'spawning_atlantic': (.9, 18, (5, 2)), 'roe_atlantic': (.96, -18, (-6, 0)), 'spawning_pink': (.92, 0, (-17, 11)), 'roe_pink': (.98, -18, (-1, 3)),
    'ammonite': (1, 0, (-9, 17)), 'fossil_bone': (1, 0, (-5, 8)), 'leaf_fossil': (.98, 0, (-5, 8)), 'lodestone': (1, 0, (-1, 10)),
    'geode': (1, 0, (0, 12)), 'amber': (1, 0, (-1, 10)), 'seashell': (.94, 0, (0, 12)), 'murex': (1, 0, (4, 20)), 'pearl': (1, 0, (-1, 5)),
    'feather': (.96, -2, (-15, -1)), 'mammoth_tusk': (.94, -4, (-2, -1)), 'crystal': (1, 0, (-2, -9)), 'amethyst': (.98, 0, (-1, -12)),
    'emerald': (1, 0, (-1, -6)), 'topaz': (1, 0, (0, -9)), 'ruby': (1, 0, (0, -10)), 'turquoise': (1, 0, (-1, -1)),
    'stag_antlers': (0.78, 0, (-1, 11)), 'moose_antlers': (0.72, 0, (-1, 15)), 'ibex_horns': (0.76, 0, (0, 4)), 'gazelle_horns': (0.84, 0, (-1, 5)),
    'yak_horns': (0.72, 0, (0, -3)), 'boar_tusks': (0.78, 0, (0, -4)), 'bear_claw': (0.88, 0, (9, 17)), 'wolf_fang': (1.0, 0, (21, 12)),
    'crocodile_skull': (0.84, 0, (-1, 3)), 'lion_mane': (0.86, 0, (-1, 8)), 'ostrich_plume': (0.8, 0, (-25, 14)), 'eagle_feather': (0.92, 0, (-18, 0)),
    'viper_slough': (0.84, 0, (-14, 8)),
}
