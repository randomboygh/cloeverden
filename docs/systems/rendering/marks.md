# Marks: what keeps the pictures from repeating

Part of [The picture](../rendering.md). The marks laid over the ground, the ores, the snow, things, trunks, fields and
water, so that no tile, plank, trunk or stalk is the same as the one beside it.

The user's taste in them (picks of 2026-12-22): light, calm and rare; how many there are is by chance for each stretch of
ground; nothing that looks like a thing to pick up (no twigs, mushrooms, corals). Pictures of all of it, before and after, are
in the library: `cloeverden-builds/world/natural-marks/`, `world/variety/`.

**What they cost and where they lie**
- Most are texels of one picture, `content/core/textures/ground_marks.png`, drawn by `tools/art/ground_marks/` (its README has
  the rules of the drawing). `PixelTextures.build_atlas` lays it under the tiles of the terrain atlas: a texture more would have
  been the 13th. No mark takes a texture, a varying, a draw call or a polygon of its own.
- A material names its kind in `marks` (`Mat.MARKS`, bits 25–29 of `Mat.shader_bits`) when it is natural ground, an ore or a
  bed, and in `wear` (`Mat.WEARS`, bits 23, 24 and 30) when it is laid by hand; a biome names its own in `marks`
  (`Biomes.MARKS`), a tree species in `bark_marks`, a thing in `weathers`.
- `shader_pairs_test` holds the numbers of `world.gdshader` to those of the tables, and the picture to its size.

**Natural ground**
- Stones, cracks, roots, lichens and stains are strewn over the tops and the walls, and the walls have layers (15 kinds, `soil`
  to `reef`). `ground_marks` in `world.gdshader` strews them by two grids, large pictures (32 texels) and small ones (16)
  between them, one picture at a chance place in a square; how many squares have one is by chance for each stretch of about 18
  cells (`MARKS_LARGE`, `MARKS_SMALL`, `MARKS_STRETCH`: rare here, twice as many there).
- A picture's texel is a factor of the ground's colour (a crack, a stain) or a colour of its own (a stone, a root; on turf it
  takes neither the biome's tint nor the season's).
- Each plane of walls, each level of ground and the slopes of each way have marks of their own, so none goes on over a corner
  or a crease; what is lit from above (the alpha of a picture's first texel says so) stands upright in the view the camera
  rests at.
- `wall_layer` moves and mirrors a wall's tile and tones it by the layer it lies in: layers go by height, bent along the wall,
  so they run on along a whole hillside; a tile with the top's colour along its upper edge (`MARKS_CAPPED`: soil, turf, moss,
  snow, salt, mycelium) is only mirrored, and basalt's columns are each moved by their own.

**Borders between grounds** (`world.gdshader`, the loop over the cells beside; the user's ask of 2026-12-25: every ground meets
another in a ragged edge that suits it, none along the cells)
- A noise strays the border up to `BORDER_MOST` texels to either side of the cells' edge, the same seen from both cells. How it
  strays is the look of the looser of the two grounds, the later in `Mat.BORDERS`: `chips` of rock and ice in steps, round
  `lobes` of clay, moss and snow, `crumbs` of soil and peat, `pebbles` of scree, `grains` of sand, `tufts` of turf, `dust` of
  salt and ash, long `waves` of a path and a burn. The numbers of each are in the shader's `border_way`.
- A material's look follows from its `marks` (`Mat.BORDER_OF`); `fray` over 0 makes it dust and `wavy` waves. A new kind of
  `marks` for a natural ground needs a line there (`shader_pairs_test`). Any other material of a `priority` (a boardwalk, paving,
  crystal, lava, a mod's ground without `marks`) is `laid`: it lies a texel or two over the ground beside.
- The one of the higher `priority` lies over the other and reaches a little over the edge; of two alike the one of the later
  number. No `priority` (built blocks) keeps the border straight. On walls both must have a `side_fray` over 0. An ore's border
  with other ground is the stone's. What comes down a wall over the edge is drawn as the texels above it, mirrored (`hung`), or the
  turf and the snow that hang from the top of their tiles would hang under it.
- The noise is looked up on the border itself, not at the texel: along the cells' edge, or along the diagonal where the border
  goes round a corner of the cells. So what strays over the edge is one piece, with no islands beside it. Only the side the texel is
  by is looked at: a side farther off once drew its own noise there as a straight edge, half a cell long.
- A cell knows the four beside it, not those across its corners, so its face says across which of them its own ground goes on
  (`MeshFaces.OWN_CORNERS`, four bits of the flag): there the border turns. Without it thin curls of the other ground stood at the
  corners of patches.

**Lands.** Over turf and moss three marks in four are the land's (`LAND_SHARE` of `world.gdshader`): `needles` with roots in the
spruce and pine woods, old `leaves` in the woods of broad leaves, `dry` tussocks and bare crust in the steppes, savannas and deserts,
`lichen` with sorted stones in the tundras. The kind stands in the alpha of the biome's tint at grass (`RoofMap`), the land is
looked up at the mark's middle, so one mark is never of two.

**Ores**
- An ore is rock: its tile, its cracks and its layers are the stone's, and over them the metal is drawn whole (`ore_texel`): a
  piece of 128 by 64 texels for tops and one for walls that goes on into itself on every side, so nothing repeats inside a
  deposit. Copper lies in nests under a green crust, tin in black crystals, iron in rusty bands, silver grows in twigs, gold
  sits in veins of quartz, platinum in beads in dark rock.
- A texel says how rich the ore must be there for it to show. The ore is rich inside a deposit and poorer toward its edge and
  on for `ORE_REACH` texels in the rock beside, so a deposit thins out instead of ending along the cells; some are richer.

**Winter's snow.** The snow of the season and of the heights has marks of its own whatever lies under it (kind 31,
`MARKS_SNOWFALL`, no material's): hollows, crusts, mounds over tussocks, tips of dry grass, and in some stretches the ridges
the wind cut (`snow_ridges`). In clear sun snow is nearly white, so its marks are shades, turned blue by `snow_shade`.

**Beds and fields**
- A tilled bed (`marks: bed`) has crumbled ridges, clods, pebbles and cracks; its furrows run on from tile to tile, a stretch of
  one now and then a texel off its line. Its sides are the soil's.
- Crops and wild ears (`grass.gdshader`, the fourth looks texel, `PixelTextures.crop_texel`): each plant stands a texel or a few
  lower than the tallest, lower together on a field's poorer patches (`CROP_LOW`); one growing plant in eight is a stage behind
  (`LAGGARDS`); grown straw (`mown`) lies laid over in places, all of a patch one way (`LAID`); a field is darker and lighter
  by turns (`field_tone`). Only what is drawn: what a bed holds and gives does not change.

**What is laid by hand.** `wear` keeps a pattern's tiles as drawn and lays `wear_mark` over them ([camera-effects.md](camera-effects.md),
«A laid pattern»); how it grows with the block's age is in [respawn-pvp.md](../territory/respawn-pvp.md), «Wear with age».
`lime` (whitewashed stone) yellows and greys in patches, has runs of rain down its walls, and comes off here and there down to the
stone; `metal` (blocks of silver, gold and platinum) is plates each of its own tone, some dented or scratched, tarnished in patches.
A wall of logs gives each log a tone of its own.

**Courses over the edges** (`bond` in `world.gdshader`, the user's ask 2026-12-29). A brick at an edge of a block is one brick seen
from both sides:
- Along an open edge of a top lies the first course of the wall under it, folded over: the same texels of the sides' tile, so the
  joints meet and none runs along the edge itself. At a corner the course to the north or the south goes through. In a wall a cell
  thick both its courses lie so, joint to joint. Farther in the top keeps its own tile.
- Walls to the east and the west go half a brick on, so a whole brick of one side shows its end round the corner.
- `wear: block` (cut basalt) is stone in blocks a cell large each way, six-sided on top: its walls run on unmoved, and a top is
  one of the 128 pictures of 8 by 8 texels in the last rows of the marks (`tools/art/ground_marks/slabs.py`), by its open
  edges, its cell and its level. Near an open edge the six-sided slabs are bent or cut short so that their joints come out on
  the wall's; inside they lie as they are.
- Parquet (`materials:parquet`) is framed by it: its tops are the pattern, its sides courses of red and light boards by turns,
  and the course folded over an open edge is always a red one.
- Not for metal, a tree's logs, roads (they have a `priority`) and slopes, which are laid in their own plane (`plane_uv`).

**Things set down** (chests, tables, fences: whatever has a `prop`)
- Each has a tone of its own, by the place it stands at, and each of its boards another, with knots, cracks and scratches on some
  (`board_look`). They are laid on the voxels, whichever way the thing is turned.
- `VoxelBoards` tells the boards: strips of the wood's one colour on the thing's own model, a byte in the alpha of every face
  (`VoxelModel.boards`). What of a model is wood (its browns) and iron (its bluish greys) goes by its colours and by its item's
  `weathers`: [] for stone, clay, hide, straw, bone and bronze, whose colours are the like of these. A new thing of such a stuff
  needs that field, or it goes grey or rusts. What stands or hangs on it (food, books, a picture) and a dye are never wood.
- They grow old by the game day they were set down on (`set_day` of the record, [placed.md](../crafting/placed.md)) as built
  cells do: `WorldData.wear_step_of`, 8 steps in 60 days, two for one of no known day. Wood is fresh and yellow at first, then
  greyer, under the open sky far more than under a roof, and damp at its foot; iron rusts.
- The age goes to the shader in the scale of the thing's node (`Props._worn_scale`, `WEAR_SCALE`): Compatibility on the web has
  no per-instance uniforms, and a colour would mean a mesh a thing. A node at the bare sixteenth (held, dropped, a ghost of the
  blueprint) is drawn as its model is, so whatever sets the scale of a placed thing's node must keep it (a ball alone, turned and
  pressed by `BallView`, shows no age: `Props._show_age`). `Props._follow_days` goes over them once a game day, `WEAR_LOOKS` a
  frame. `decay_test`.

**Trunks, stumps and logs** (`bark_life` in `tree_volume.gdshader`): each tree has a tone of its own; moss climbs from its foot,
higher on one side, and lies along the top of a fallen trunk; lichens; knots, resin running from some; a hollow in a thick
trunk now and then; and each cut wood its own tone. How much of each a species has is its `bark_marks` (moss, lichen, resin,
hollows, each 0 to 1). It is worked out in the bark's own texels round and along the wood, only on wood thick enough to show
its bark: `BARK_THICK` px in radius, `RELIEF_LOW` for the pine's trunk and the birch's, its log and fallen trunk too (bit 1 of a
tube), which plain were bare white strips. On wood that thin keep the moss low (the birch's 0.1): it lies on the bark in patches
as wide as the trunk and breaks its outline up.

**Salt and peat.** Their tiles are calm grains, and what tells one place from another is marks: a busy tile hid them (the
user's pick of 2026-12-26). Salt has rosy brine pans in white rims, plates with raised white edges, swells and cracks; its
tile is kept below white (0.71), or the sun burns the marks out. Peat has wet hollows, carpets of sphagnum in three colours,
dried plates and roots.

**Water**
- Clear water (lakes, rivers, the sea; `water_stretch` in `water.gdshader`) differs by the stretch, by slow noises of the place:
  glassy stretches with next to no ripple lines, more of them on lakes than at sea; soft bands of a darker and a lighter tone;
  and meadows of water weed over a bed down to `WEED_DEEP` cells, their blades swaying a texel. How much weed there is, is the
  user's pick («half of what was shown», 2026-12-26: 1–5 % of a picture with water). None of it in murky water or under ice.
- Duckweed (`duckweed` in `water.gdshader`) lies in rafts on the pools of swamps and, thinner, of bogs, much here and none there
  by the stretch of water; none on lakes, ponds, rivers and the sea (the user's pick): the murk in COLOR.b (`WaterMesher.kind`)
  says where. It comes with the leaves in spring, thins out in autumn, sways a texel and parts before a swimmer or a boat
  (`trample.gdshaderinc`, as the water lilies do).
- In spring the petals of the blossoming trees lie on the water under their crowns as on the ground there (`water_leaves.gd`, in
  the place of autumn's leaves).
