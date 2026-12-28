# World data: cells, shapes, grass

Status: ACTIVE. A Russian copy: [world-data_RU.md](world-data_RU.md).

**Purpose.** To keep the world's cells by chunks and everything that stands and lies on them; to compute the
shapes of natural ground (curved slopes, corners cut along a curve) and to answer what meets a body.

**Files**
- `src/shared/world/world_cells.gd` — the cells in a `Chunk` by key (`chunk_at`, `chunk_key`; `>>` and `&`
  for negative coordinates); a missing chunk is read as air (below 0 — stone) and lets no bodies in. On the
  cells: trees, shrubs, `blockers` (the solid parts of things), `drops` (what lies), `grows` (what grows), the
  beds `fields` (chunk → the bed's cell → [the crop, days of growth, wet until] and for a wild sprout a fourth
  — the kind of tree; then the quality, a fertiliser's pace, a giant's part, the share the birds pecked off
  (`ActionsFarm.pecked_of`, the scarecrow), then the days its weeds have grown (`ActionsFarm.weeds_of`, 0 none), the harvests a lasting fertiliser has left
  (`lasts_of`) and how many times longer it stays wet (`keeps_of`: pumice in it), the fields at its end left out while
  they say nothing (`ActionsFarm._put`); `field_at` / `set_field`; `set_cell` removes the entry, they are saved in `pack_chunk`
  «fields»), trails, the steps on the ground `wear` (chunk → column → [steps, last walked, the material a path was; "" before it is one], `wear_at` / `set_wear`, a light mark, saved in `pack_chunk` «wear»; the trodden paths, `ActionsDig.wear`), the ground a forest fire scorched `scorch` (chunk → column → [when it burnt (`Clock.now`), the material it was], `scorch_at` / `set_scorch`, saved in `pack_chunk` «scorch»; it grows back by `ActionsNature.overgrow`); `track_edits` / `note_edit` (the players' change: the chunk is kept and saved) and
  `note_light` (a light mark — a thing lying its time, `lies_light`, what was gathered from a tree or bush: a
  chunk nobody changed is not kept for it, its marks wait in the light layer `nature`, `keep_light` / `put_light`,
  saved in world.json by `lights_to_list` / `lights_from_list`; audit DATA-102), `pack_chunk` / `unpack_chunk`
  for saving (with the chunk's `spring`: one read behind `WorldData.spring` has its records of what was gathered
  and its cut grass cleared, `spring_reset`; audit DATA-101).
- `src/shared/world/world_data.gd` (inherits) — shapes: `update_shapes` (slopes and corners by column), the
  surfaces of slopes (`surface_patch`, `ground_height`), what meets a body (`blocks_body`, `blocks_part`,
  `ground_part`). Natural ground has the curved slopes of #722 (once called «old slopes»; the blocky relief of
  2026-11-16 with flat triangles, half-blocks, rounded edges and the soft slopes of the parked combined mesher
  was taken out on 2026-11-20, every world, old saves and servers included, is drawn and walked with these; the
  world setting `slopes` no longer counts and is kept only for the saves' folders, `o1`). A slope's top has its
  low sides' corners down (`_slope_cell`, `RAMPS`; an inner corner where only a diagonal neighbour is lower; two
  opposite low sides or none stay a cube; leaves count as air in these rules (`_masks`' `low`, `_can_slope`,
  `_deep_corner`, `_patch_far`, and `SlopeMesher` alike), so the ground under a bush or a crown down on a
  hillside slopes like the rest, where it stood as cubes a player walks on) and is a smooth bicubic patch
  (`surface_patch`, `make_patch`, `patch_height`); an outer corner (one corner high) or an inner one (one corner low) rises along the diagonal across that corner instead of on a square (`PATCH_DIAG`, a 13th number, `diag_corner`, `_diag_height`: its sides keep their curves), so the water's line runs straight along a diagonal shore and a hillside on the diagonal runs straight, not in a stair of rounded squares (first at shores only; on every top since 2026-12-02, the user's pick); from the diagonal through the two corners beside (`diag_reach` 1) on, the top lies level with those corners, and the client splits that patch's grid along this diagonal (`Slopes.crease_flip`; split across it, the level ground dipped in teeth) and stands its normals straight up where it lies level (taken across the diagonal, they shaded the level half); a bank a level over water (a river or lake flush with the sea, or half a cell lower) is such a shore too when its low corners go on down under that water (`SlopeMesher.shore_top`: air beside over the water, the cell below going down; `diag_corner` takes the low corners all at 0 or all at -1), so the water's line along it runs straight as well, and the water's cell has no filled corner where such a slope beside goes down into its cell at that corner (`update_corners`: it stood in the water as a step of the shore); a top under water takes the same diagonal patch (`make_patch`'s `shore` with water over the cell, in `surface_patch` and `Slopes.patch` alike), so a bed's steps on the diagonal run straight under shallow water too, and the client draws an outer corner's level part in the bed's material beside it (`Slopes.level_bed_material`, the cut corner under it as well, `level_bed_under`), so a bank and a bed of another material meet on the diagonal, not in stairs round the cells; a corner may go down two levels into the covered cell below
  (`_update_deep`, `_deep_corner`, kept in that cell's shape bits 0..3; without it a ramp's foot against a cliff shows a step; the cell going down may be any wild ground, so scree over stone goes down round like sand, not cut sharp, `_deepable`), cut and filled corners take a triangle half a cell along each side and a cell may have several
  (`update_corners`, `in_corner`, `touches_corner`, `corner_at`; never over an open cell, a cave under a thin roof, where the cut would open a hole, unless the three columns beside are open from the level under it up to the sky: an overhang's roof is cut like its top, the inside of a cave is not; an open cell is filled at a corner only where its other two sides and the diagonal away from that corner are open on its level and, as far as the cell is open, on the two above, so a body nearly a cell wide steps aside of the fill with room to jump: in a passage or shaft one cell wide the fills closed the cell to it, 2026-12-05); `ground_height` and `body.gd` `_cell_top` follow the patch. `ground_height` is
  asked at every step of a beast and a body: it reads the cells and shapes of the column straight from the
  chunk and looks at the neighbouring columns only when the point is in a corner's triangle. A slope's patch is
  kept once worked out (`_patches`, by chunk; ~50 µs a patch on a PC); a change of shapes drops only the chunks
  within `PATCH_REACH` columns of it (`_drop_patches`, also when a chunk is made, read or forgotten): emptied whole
  at every change, it lost them to each chunk made while walking. The client draws
  slopes with `src/client/world/slope_mesher.gd` (the ground under a cut corner of a slope that goes down
  into the cell below follows the slope down, `cut_floor`; a slope's side towards a tree's trunk is drawn, the
  trunk being thinner than its cell: `ChunkMesher._trunk_sides`), `MeshFaces` (curved cut pieces `OLD_CUT`,
  `corner_curve` by `Mat.corner_shape`, `_diag_wall`), the water's lips and foam, and the shaders
  (`corner_distance`, `in_cell_corners`). An outer corner whose one high corner has the column across it lower
  (a ridge two cells wide on the diagonal) stays a cube cut at its corners, a straight diagonal wall as stone
  is, not a peak per cell (`_slope_cell`). A cut or fill that a fill or cut beside goes on from is drawn
  straight whatever the material's corner shape (`ChunkMesher._diag_shape`, `_cap_shape`; tops and foam by
  `MeshFaces.DIAG_STRAIGHT` and the foam's shape bits), so diagonal walls and waterlines run straight and only
  their ends are rounded. A cut or filled corner's wall has its own material's curve at its top and at its foot that of
  the wall it stands on (`ChunkMesher._shape_below`, `MeshFaces._joined_wall`): with each going straight down by its own,
  a slit up to a pixel wide stayed where the lower one reaches out farther (round sand under soft clay), and a column of
  earth a cell wide was seen through.
- `src/shared/world/grass.gd` — what grows on top of a ground cell (tiers of grass: bare, low, ordinary by the
  ground patch, and by the slow `meadow_noise` (`MEADOW_FREQ`, `MEADOW_TALL`) tall meadows and dense lawns of low
  grass two to three chunks wide; a tall meadow is a height map of that noise, `meadow_level` 0 at `MEADOW_EDGE` to 1
  at `MEADOW_FULL`: its tufts low, middling or tall (`tall_height`, `TALL_HEIGHTS`, the height the client's
  `foliage.gd` sends grass.gdshader), mixed by the level, thinning out to the ground's own grass at its rim; rare fields of ears as wide (`EAR_FREQ`, `EAR_FIELD`) on flat lowland; flowers, moss, the
  mods' plants `Plants`: on open grass, in the shade of crowns, in the woods — that shade and the grass
  `WOODS_EDGE` cells round it, `_near_crown` —, on banks, near water at the ground's level (`_near_water`,
  `near_water`, `water_cover`: sedge on the banks), on still water (`grows: water`, `on_water`: water lilies on a
  lake's, a pond's or a swamp's shallows up to `water_depth` cells deep, not the sea's or a river's; biomes by the
  land past the lake's sea biome and beach, `shore_biome`; the client's `foliage._float` lays them flat, grass.gdshader
  `lying`); on the floor of the sea under water (`grows: seafloor`: corals on the reef of far islands, and what a diver finds in the sea or, with `fresh_water`, in
  lakes, `dive`, taken only from under the water; from `water_from` and at most `water_depth`
  cells under the surface, on the grounds `on` names; `Grass.on_floor`, `sea_floor_under`; `foliage._column` stands them
  on the floor among the grass cards, hidden with «chunks: grass»; picked from the water's surface through
  `Grass.floating`); a frame `across` cards wide is one kind, its first
  column, which `foliage._column` draws as that many cards by `Plants.ACROSS`; fairy rings of the plant with
  `rings` on the open grass, one in that share of the `RING_GRID` squares, `fairy_ring`, `in_ring`; a plant with
  `group_grid` only in groups, one at most per square that wide: big ones in a share `groves`, small ones in `groups`,
  `in_group`, from the square alone so server and clients agree: cacti in oases of 5–10 and twos, threes), cloud noise
  for shadows. `solid_plant(w, x, y, z)` — a plant that stops a body (`Plants.SOLID`: its `solid`, a cactus) on
  the cell's top and its root where `Foliage._column` draws it (the same draws of the cell's random numbers);
  quick to say no off the ground and the biomes such plants grow in, and what it found is kept per cell while
  the cell, its shape and its turf stay (`_solid_seen`).
- `src/shared/world/voxel_raycast.gd` — a ray through the grid of cells (Amanatides & Woo), for choosing a
  cell.

**Interface.** `get_cell` / `set_cell` / `set_material`, `is_natural`, `in_bounds`, `add_tree`, `remove_tree`,
`add_bush`, `add_drop` / `heap_drop` / `take_drop`, `tread` / `trail`, `column_masks`, `padded`, `biome_at`
(the column's biome from `Chunk.biome`, `NO_BIOME` without it), `peak_snow(y, x, z)` (the snow lying all year at
height `y` in a column: over `SNOW_LINE`, times the column's `Chunk.frost`, none in a desert's hills, none on a
built cell: a building up there wears only the season's snow); `is_solid`, `blocks_body`, `ground_height`,
`surface_height`, `corner_cuts`; `Grass.kinds`, `plants_on`, `has_tall`; `VoxelRaycast.cast`. Constants:
`CELL` (0.5 of a world unit, 8 px), `CHUNK` (16), `SNOW_LINE` (18).

**Who uses it.** Everything that touches the world: the generator writes, the meshes read, the rules
(`world_actions`, `body`, `wildlife`, `placed`) read and change. `world_data.gd` has 37 dependent files.

**Limits and pitfalls**
- Never use -1 as «none» for world coordinates: negative coordinates are real.
- A chunk is 16×16 cells for the whole height (48 levels); a chunk's serialization is `pack_chunk` /
  `unpack_chunk`, the format changes only with a conversion of old saves.
- The shapes are recomputed by columns and only for natural ground (`set_natural`). A placed block is a cube,
  or a shape of build mode (`forms`, `form_chunks`: `FORM_RAMP` a bevel from below, `FORM_UPPER` a bevel from
  above, `FORM_STAIRS` steps in two half-levels, `FORM_NOTCH` (bit 4) the upper quarter under a step of a band
  of stairs, `FORM_HIP` (bit 4 with a ramp) a hipped roof's outer corner rising toward its side and the next one
  clockwise, its top the lower of the two slopes (`form_top`; the body walks it as a ramp); `form_kind`; bits 2..3 — the side of the rise N, E, S, W): `set_form` /
  `form_at`, any `set_cell` returns a cube; they are saved in `pack_chunk` («forms»), over the network — in
  `CELLS` (`material | shape << 8`). The body and `ground_height` go by them through `form_top`.

**Tests.** `tests/unit/world/shapes_test.gd` (`corners`, `shapes`, diagonal ridges and shores, with the mesher's
patches), `tests/unit/player/body_test.gd` (`raycast`, `slopes`,
`steps`, `ground`), `tests/unit/world/generation_test.gd`.

**In more detail.** `plan/architecture/simulation.md` (the section «Storing the world»),
`plan/design/landscape.md`.
