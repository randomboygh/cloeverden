# The marks of the ground, the snow and things: the drawings as a program

What keeps the tiles of soil, rock, sand, ice and the rest from repeating before the eye: stones, cracks, roots,
lichens and stains strewn over the tops and the walls, and the layers in the walls; the ores' faces; the marks on winter's
snow, on beds and on the boards of things; what each land strews over its turf. A material names its kind in `marks`
(`Mat.MARKS`), a biome its own in a field of the same name (`Biomes.MARKS`); how the shader lays them is in
`docs/systems/rendering/marks.md`. Needs numpy and Pillow (`pip install numpy pillow`). From the repository's root:

```
python3 tools/art/ground_marks/make_ground_marks.py                      # content/core/textures/ground_marks.png
python3 tools/art/ground_marks/make_ground_marks.py --sheet <out.png>    # to look at: the marks on their tiles, x4
python3 tools/art/ground_marks/make_ground_marks.py --sheet <out.png> rock basalt                 # ... of two kinds
```

then `godot --headless --path . --import`. The same picture comes out every time: each drawing has a random seed of its
own, so a changed one leaves the others as they were.

- `art.py`: the kit. `Art` (a picture of factors of the ground's colour and of texels of their own colour), paths and
  patches, and the shapes the kinds share: a crack, a stone, a root, a lichen, a ledge, the wind's ripples.
- `soil.py` (soil, turf, moss, peat, mycelium), `rock.py` (rock, basalt, scree, reef), `sand.py` (sand, clay, salt, ash),
  `cold.py` (ice, snow): four functions a kind, `top_small`, `top_large`, `wall_small`, `wall_large`, which draw eight,
  four, eight and four pictures.
- `layers.py`: the layers of the walls by height.
- `ores.py`: a piece of each metal's ore for tops and one for walls, which goes on into itself on every side. Each texel
  says how rich the ore must be there for it to show, so that a deposit thins out into the rock.
- `snowfall.py` (the season's snow, whatever ground it lies on), `beds.py` (a tilled bed), `lands.py` (`needles`, `leaves`,
  `dry`, `lichen`: what a biome's `marks` strews over its turf and moss): tops only, eight large pictures and sixteen small.
- `things.py`: the marks on the boards of things set down, lettered by hand, 8 by 4 texels each.
- `slabs.py`: the six-sided tops of cut basalt, one for each set of open edges, their joints brought to those of the walls.
- `make_ground_marks.py`: packs them; its head says how the picture is laid out.

What the drawings keep to (the user's picks, 2026-12):

- Calm: a mark is a shade or two off its ground, most of them factors of its colour, so that they go with every tint,
  season and light. A colour of its own only for what lies on the ground (a stone, a root, a leaf).
- Nothing that reads as a thing to pick up: no twigs, mushrooms, corals or ends of logs; stones are sunk in the ground,
  their foot cut by it.
- Light from above left, a shadow of one texel under what stands out. What is lit from above says so (`Art.stands`:
  a stone, a hole, a cushion) and stays upright on the screen when the camera turns.
- The first texel and the picture's edges stay empty: marks are laid without a seam or a frame.
- On snow the shades do the drawing: it is nearly white in the sun, so a lighter texel does not show. On a bed a picture's
  rows meet the furrows' (row `y` lies on the tile's row `y % 4`).

A new kind of ground: its name in `Mat.MARKS` before the ores and in the enum of `materials_schema.gd`, its four functions in
a module's `KINDS`, a tile for the sheet in `TILES`, its layers in `layers.py` if it has any; in `world.gdshader` the
numbers after it (`MARKS_ORES`, `MARKS_BED`); the number of rows in `PixelTextures.MARKS_ROWS` and `ATLAS_MARKS`
(`shader_pairs_test` checks them all). A new land: its name at the end of `Biomes.MARKS` and `lands.LANDS`, its pictures in
`lands.py`. A material's five bits hold 32 kinds, of which 31 is the season's snow: 8 are free.
