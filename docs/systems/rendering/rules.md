# Rules of the picture

Part of [The picture](../rendering.md). The rules a change of the picture keeps.

**Rules**
- A new 3D shader includes `shaders/common.gdshaderinc` (and after it `ground`, `lamp_shadows` or `layers.gdshaderinc` only for what it calls there: each costs samplers) and shears VERTEX like the others (in the default view
  `z -= y`, the camera looks straight down); fires are placed at `PixelView.shear(pos)`, the choice of a cell
  — through `PixelView.view_ray`. Its colour hints are `SRGB` (`uniform vec3 c SRGB = …`) or `SRGB_HINT` after other
  hints (`: filter_nearest SRGB_HINT`), never `source_color`, and its fragment() ends with `COMPAT_ALBEDO` (or
  `COMPAT_COLORS` if it sets EMISSION, `COMPAT_MUL` if it is `blend_mul`: Mobile halves what a shader gives, so a
  multiply would darken by half more): on Android the Mobile renderer (Vulkan) draws, which takes colours as linear,
  and these make it see them as Compatibility does ([android.md](../android.md)).
  A colour the code gives such a uniform is a `Vector3` or a `Vector4` (`PixelView.paint3`, `paint4`), not a `Color`: Mobile makes a `Color` linear on
  the way, whatever the hint, and the macro does it once more (the amber glow round the storages came out orange,
  2026-12-25; `tools/lint.py` looks at every one set by its name). Light blended with `blend_premul_alpha` is multiplied by its alpha after the macro.
- A 3D shader that draws a thing of the world also draws it for the always-on screen: under the global `aod_flat`
  its fragment() ends with `ALBEDO = 0` and `EMISSION = aod_flat_look(id, normal)`, one flat colour per thing, so
  the grade's outlines (`aod_line`) part things and not textures ([../ui/hud.md](../ui/hud.md), «Left alone»). At `aod_flat` 2 (the LCD looks) it gives its tone
  in `ALBEDO.r` and `lcd_look` in `EMISSION`; one blended over the picture leaves green and blue alone or is left out
  ([camera-effects.md](camera-effects.md)).
- With a turn and a tilt the shear goes up the picture (the globals `view_up`, `view_slope`, `view_squash`);
  vertical squares look into the camera through `face_view` (sprites and plants also through `stand_tall`);
  the open edges of cells are a light rim towards the sun or moon and an outline away from it (`light_side`);
  the texels on screen are counted through `screen_plane`.
- What hangs over a figure, a beast or a crop (a name, a balloon, a gesture's icon, a mark, a number) goes as many pixels
  over it at any tilt of the camera: `PixelView.up_drawn(far)`, never `Vector3(0, far, 0)`. The tilt draws a height of the
  world 0.25 to 2 times as tall while a picture keeps its size, so a sign put so many units up slid onto the face or flew
  off two bodies high. Over a thing of the world (a sign, a sack) it is the thing's true top and `up_drawn` of the room
  over it. Small pictures in the world go through `PixelMarks`: each stands at its thing's own point, so the cut of the
  levels takes it only with the thing. Particles at a figure's mouth or round its head (breath, midges) stand at their own
  height and tell `particle.gdshader` it, `over_feet`. `over_heads_test` measures them all at every tilt.
- The outlines of the natural ground (shores, lake beds, cliffs, slopes) are drawn smooth by the vertex shaders alone: the
  cells, the bodies, the picking and the server know nothing of it. `ground_way(p)` in `common.gdshaderinc` tells how far
  aside (x and z, under 0.55 of a cell) a point of the land is drawn, from the layers 0–63 of the global `land_layers`:
  a texel for every corner of the columns, wrapping at 512, with two outlines a corner (the lower and the upper one of a
  tall cliff) and the levels they stand on. A mesh of the land moves vertex by vertex, a thing whole with the ground under
  it; whatever is drawn ON the ground adds the same way, or it slides off its cell. `world_pos` and every look-up by
  place stay the cells' own, so the patterns and the maps do not move. On the CPU the twin is `GroundShift.way` (figures'
  sprites), and picking a cell casts the ray through `GroundShift.undone`. A turned wall is lit by the way it is drawn, taken
  in the fragment from `dFdx`/`dFdy` of VERTEX (a vertex's normal belongs to two walls at once and gave dark stripes).
  `shift_strength` 0 is the setting «Shores and
  cliffs» off. How the map is worked out: [streamer-mesher.md](../chunks/streamer-mesher.md) «Smooth outlines».
- Ambient occlusion (the contact shadow) is baked into the chunk mesh, never a screen pass (Compatibility and Mobile
  have no SSAO) nor a texture (`world.gdshader` is at 12 of 13 samplers). A face carries it in two places: the edge code
  `CONTACT` (`MeshFaces`, 2 bits an edge in `UV2.x`) along its straight creases, and a code of 6 bits in the blue of its
  vertex colour (`MeshFaces.shaded`, laid out at `SHADE_SHAPE`; counted down from 255 on natural faces, up from 0 on built
  ones, none on bark and on the dark caps) for what an edge does not tell: a corner that is filled, cut back, stands there
  alone or runs out beside a slope; of a wall, a foot going up along a slope or a ramp, or over a ledge.
  `contact_shadow` in the shader turns both into texels to the nearest crease and a tone in seven steps: less of the
  sky's light, and the colour itself darker, so a corner reads in full sun too (`CONTACT_DARK`; the user's picks
  2026-12-22). The shadows of two walls multiply; round a filled corner there is but one. An outline runs on through it no
  darker than it is itself.
- `ChunkMesher` sets it on level tops (`_top_edges`, `_top_corners`, `_ramp_sides`; under cut corners `_exposed_tops`,
  `_fill_faces`), on walls (`_column`; across cut corners `_foot`, `_ledge`) and on sloping tops by a wall (`_slope_shade`).
  Of a cliff on the diagonal only the lowest level has a foot. A curved slope rising beside a level top casts none on it
  (the user's pick 2026-12-18), nor do a voxel model in its cell (a crystal) and an upturned ramp (`Job.lean`). Shots in
  the library's `cloeverden-builds/light/ambient-occlusion/`; `contact_shadow_test` reads the codes back from meshes.
- Wood that draws a body of its own in its cells of log (a grown tree, a stump, a broken trunk, a young tree, a log or a
  fallen trunk lying in the woods) is no wall for the contact shadow, as its bark stands well inside the cell or far out
  of it (`Job.open`, the cells without it: what asks where a wall stands or an edge is open reads those, what asks what
  covers a face `Job.c`). The tops round it carry where the bark is, over their `UV`, and the shader counts the texels from
  the bark itself (`src/client/world/wood_shade.gd`, `wood_gap`). It goes by how thick the wood is: some 3 texels out from a twig, 10.5
  from the thickest trunk (a wall's 7), and paler round a thin one (`wood_tone_gap`, `WoodShade.fade`, the same numbers in
  both; the user's pick 2026-12-28); by a wall that shadow and the wall's multiply, as two
  walls' do. So does the ground under a player's pillar of logs, a texel narrower than its cell. Only a top may be marked so,
  never a face with material 63 or a trunk's cut, which read their `UV`.
- What is set down (furniture, stations, stores, fences, doors) has its contact shadow baked too, in two places, none of
  them in `world.gdshader` (the user's pick 2026-12-25: a little weaker than by a wall):
  - its own creases, a face darker the deeper it lies under a rim, between shelves, by a leg, at the foot: `VoxelShade`
    counts how deep (`depth`, 3 voxels each way) and `VoxelModel` multiplies the voxel's colour by `TONES`, before the faces
    are merged and after the boards are told by the wood's own colours. By the model alone, as all things of a kind share a
    mesh: no wall and no other thing darkens a thing, nor does a thing darken what stands on it;
  - the floor round it and under it: `VoxelShade.floor_of` lays the shade of the whole model out by cells once a model (a cell
    past its own at most, beside a wall of it the seven steps of the ground's own `CONTACT_REACH`), `FloorShade` puts the
    cells of a chunk's things together (the deeper of two stays) into one mesh a chunk, multiplied onto what is drawn there by
    `floor_shade.gdshader`. It lies only on flat whole floors in the open (not over a slope, a hole or water, nor on a rug);
    it fades with the fog and the veil of the levels below, and on snow only the sky's part of it is left, as by a wall. It
    is drawn while its chunk is (`ChunkStreamer.chunk_shown`, `chunk_freed`): things are known all over the world, their
    land only round the player.
  Which has what is `VoxelModel.creases`, set by `Props._model` alone: `STANDS` both, `HUNG` (on a wall, in water) the creases,
  `NONE` pictures and rugs, and whatever is drawn in the hands, as an icon or lying. A thing of a new kind needs nothing for it.
- A picture that repeats (the noise, the maps over the world) is read by its texels with `texelFetch`, never with
  `texture()`, and declared without `repeat_enable` (`tools/lint.py` holds it; why: [pitfalls.md](pitfalls.md), «a picture is
  read by another's settings»): `noise_at(uv)` for `cloud_noise`, `column(col)` and `roof_level(xz)` for `roof_map`,
  `fallen_there(xz)` for the crowns that shed leaves, blended, and the kind of the leaves, `land_of(col)` for `biome_map`, `heat_texel(xz)` for `heat_map`, `low_land(xz)`
  for `ground_low`.
- The texture maps over the world (the roof, heat, biomes) wrap every `RoofMap.WRAP` cells (`wrap_size`). A chunk
  `RoofMap.SLOTS` chunks away fills the same texels, and a chunk the player changed is kept in memory, not made
  again on the way back: the roof map remembers whose each slot is (`RoofMap.owns`), the streamer fills a chunk anew
  when it shows it over another place's slot (`_check_roof`, `_roof_of`), and `touch`/`cover` skip such a chunk.
- The colour of soil and water by biome (white sand, the turquoise water of the tropics, the yellow grass of a
  savanna) is `biome_tint(mat, xz)` in `ground.gdshaderinc`: the column's biome from `biome_map`, the
  multiplier from `biome_tint_of` (a texel material × biome, in linear colour, divided by 4, in the last two layers of
  `land_layers`); at a border of
  biomes the column is taken with a random shift of a texel, so the colours pass by dithering. It is called by
  `world` (tiles) and `grass` (blades). Water takes its colour from `water_tint` in `water.gdshader` instead: the
  biome's tint with the body's (sea, river, lake) and a slow shading, a texel per `RoofMap.LOW`² columns in
  `ground_low`'s g, b, a, filtered, so two waters blend smoothly over a few cells.
- A bevel (flag 4) lays the tile by the screen's texels turned back to the world's sides (`rest_ground`: the
  point carried down the view to the ground's plane, so on a turned camera a bevel's planks run as the tops'
  beside it), and the patterns of soil (patches,
  specks, bald spots, the biome's tint, snow) — by `gp` in `world.gdshader`: a world point shifted up the
  picture by the height above the level line under it. So on a bevel towards the camera the patterns are not
  stretched into stripes and stay a pixel to a texel; on every level line they jump, and the seam is hidden
  by a shadow by dithering towards the foot of each level — by it one also sees how many levels there are in a
  bevel. The shots: `steep-beach`, `steep-tropical`. «The screen» here is the view of the step at which the
  camera stands or to which it is nearest (the global `rest_view`, set by `PixelView.set_view`; `rest_ground`,
  `rest_plane` in `common.gdshaderinc`), not the shown one: while the camera turns or tilts between steps, the tile, the
  patterns and the shadow at the foot of the levels hold on the slope and do not crawl over it (before, they
  crawled); in the middle between steps the pattern jumps once to the view of the next step.
- A built bevel (a roof's pitch, a ramp or a hip of any built material) and an upright diagonal wall (built or a
  cliff's cut corner) lay the tile in their own plane instead (`plane_texel` in `world.gdshader`): x along the
  level line, y down the slope (down the height on a wall), so roof tiles, bricks and stone courses lie along the
  slope and keep a wall's courses level with its top edge. The texels keep their size on screen (not stretched to
  the slope's true length): a slope is unrolled cell by cell, a cell's run taking the whole number of texels
  nearest to the rows it covers in the rest view, so the courses start at a cell's edge. Natural ground bevels keep the screen's texels. Shots: `build-roofs`, `build-roofs-turned`, `cliffs`.
- What keeps the tiles and the things from repeating before the eye (stones and cracks on natural ground, the ores' faces, the
  boards of a chest, moss on a trunk) is marks of texels drawn over them, never a second tile, texture or mesh: the page
  [marks.md](marks.md). A new material, biome, tree or thing names its kind of them in its YAML.
- Depth darkens from the sea's surface (the globals `sea_top` and `depth_steps.x`, «Darkening per level» on
  the page «Caves», 12 %): each level below the sea gets that much less of the sun's and sky's light, down to
  full black (`sea_bright` in `common.gdshaderinc`), in caves and in the sea's depth; the colour is dark, and
  the light of torches and campfires rises back (`lamp_gain` from `sea_undo` in `light()`), so below one sees
  only what they light. Compatibility counts ALBEDO as an sRGB colour and converts it into linear (Godot's
  polynomial `srgb_to_linear`), so a simple division by `sea_bright` does not return the brightness:
  `sea_undo` counts the multiplier through the same polynomial. There is no tick below the feet any more. A
  torch in the hand, campfires and placed fires burn the brighter the darker it is around (`Sky.lamp_gain`):
  the light around is `sky_light` (over snow by night `lamp_sky`, `lamps_sky`: the moon the snow gives back does not put
  the fires out; how dark it is to the eye is `Sky.darkness`) multiplied by `Sky._sea_bright` in linear form (the power 2.2, as the colour
  darkens); by day there is no torch, and campfires and fires at `Effects.DAY_LAMP`, towards dusk
  (`DUSK_LIGHT` → `FULL_LIGHT`) full strength, towards full darkness (a moonless night, the depth of a cave)
  up to `DARK_GAIN` times brighter; under a roof no less than at dusk, so with depth the light only grows.
  «Under a roof» (`Effects.sheltered`, for the player's torch, others' lights, campfires and placed fires) is
  `WorldCells.roof_level` above their cell and above at least `SHELTER_MIN` (6) of the 8 cells `SHELTER_REACH`
  (2) round it: a room or a cave, not a porch's eaves over the sunlit yard (a lantern by the door lit it yellow
  at noon). A torch and a placed fire dim as they burn
  down (`Sky.charge_gain`, to the end `BURNT_GAIN`; a cold light, an item's `cold_light`, shines steady in its colour,
  a flame with a `flame_tint`, burning sulphur's blue, in its own: `Items.light_tint`, `Player.light_of`), a campfire — by the remaining fuel (`Effects`
  `fire.base`). With no light held, a thing worn that glows (an item's `worn_light` with its `cold_light`: a
  crystal pendant, `Character.light_worn`, `Items.worn_glow`) widens the player's faint glow to its reach in its
  colour at `Sky.WORN_ENERGY`, steady and with no shadow; the others' glow the same (`Others._light_hands`).
  A light's trail on the water by it is of its colour too (`water.gdshader` `fire_glint_colors`, from
  `WaterEffects.glint_color`: the tint with its brightest channel at 1, a common flame's `FLAME_GLINT`).
- The slice of levels (`cut_height`, set by `ChunkStreamer.update_cut` at once, without delay) is only the one
  chosen by the level buttons (`manual_level`): the levels above it melt as a ghost, a step per level, and
  darker (`ghost_share`, `depth_fade`), around the player a clean window with an edge melting by dithering
  (`WINDOW_IN`..`WINDOW_OUT`). The shaders hide only through the shared functions of `common.gdshaderinc`:
  `above_cut` / `cut_hides` and `gone_above` (small things: grass, particles, rays — by the same ghost as the
  ground: the slice removes nothing from the surface).
- The build cut of the floors (build mode, `ChunkStreamer.build_cut`, the global `build_cut`, 1000 for none):
  only what is built is left out above it, at once, with no ghost: the faces of a cell the generator did not leave
  in place (not `WorldData.WILD`) have the blue of their vertex colour near `ChunkMesher.BUILT_BLUE`, natural ones near 1
  (it holds the contact shadow's code; the shader draws the green for it; plain tops of built and natural cells are never
  one quad, `PLAIN_BUILT`), and `world.gdshader`
  discards them and the things of voxels above `build_cut` (`above_build_cut`; snow drifts stay); the plan
  shaders too. Natural ground, trees, grass, water and sprites are not cut; the cut that follows the player and the
  layers look only at natural ground meanwhile, and are off while another floor is looked at. Its caps close only
  built cells (`build_cap(..., built)`, `ChunkStreamer.BUILT_CAPS`), and the natural ground the built cells left
  out covered: the mesher draws no face between two solid cells, so a floor laid on the ground or in it left a
  hole to the sky; the tops of natural cells over the cut under such a cell and their sides toward one beside them
  get dark caps too (`ChunkMesher._uncovered`, whole natural cubes, no trunks; the user's ask, 2026-11-27). The
  player standing above it (on a floor over
  the one looked at) is drawn see-through, every other texel by `bayer4` (`sprite.gdshader`).
- The cave view is one — layers (`src/client/world/cave_layers.gd`; decision 168: the «slice of levels», the
  «cut by the camera» and the «sphere» were removed together with the setting «Cave view» `cave_mode`, saved
  old values are not read, everyone has layers). Where an automatic slice would cut the view (under a roof;
  where the ground hides the player's body from the camera: in a pit, in a ravine across the gaze or slantwise
  to it (the far wall is looked for behind the player straight and at both diagonals), behind a sheer wall; but not in a gorge along the gaze, where walls at the sides hide nothing), nothing is cut:
  `ChunkStreamer.update_cut` turns on the global `layer_view` (on and the cell of the player's feet; in the air the level the jump began
  at, swimming or in a boat the body's own, `level_kept`, else the water round a swimmer is thinned out), and
  `cut_hides` / `gone_above` hide by dithering (`layer_alpha`, `bayer4` by the texels of the screen's plane)
  only a quarter of the view at the side: what is before the player and not below the line (`layer_line` of
  levels above the feet: 0 feet, +1 belt, +2 head) — by vertical slices of a cell across the camera's gaze
  and by levels from the line upward, the lesser is taken; the slices count from `layer_back` slices behind
  the player (setting «Cut behind», by default 4: under a roof the roof over the room's back and an upper
  floor are thinned too); behind that (and the ceiling there) and below the line everything is seen. The first layers are drawn with the density `layer_density`, the next
  melt by the «stretch» of layers (`layer_fade`: x, y — the slices ahead, z, w — the levels from above; the
  test settings «Caves», by default the line +2, ahead the first 2 and the stretch 2, from above the first −2
  and the stretch 4, density 100 %, darkening 12 % per level). A face of the world is counted as the cell it
  covers (a point a little inward along the normal). Where the layers removed a face's texel, and behind it
  along the gaze's ray go only solid cells removed at the same texel, up to a solid cell that the layers leave
  (it has no face there) — instead of a hole into the background a slice of rock is drawn in a dark colour
  (`layer_fills` by `solid_map` — a bit map of 64×64 columns × 32 levels around the player,
  `src/client/world/solid_map.gd`, led by `ChunkStreamer.update_cut` while layers are on; the changed cells go
  into the texture with one `flush` per frame; the colour is dark stone, `SECTION` in `world.gdshader`, in blocks of three tones (`section_stone`,
  `SECTION_GRAIN`, `SECTION_TONES`), with no colour of the material, fading to black toward the screen's corners in
  dithered steps (`section_fade`, `SECTION_NEAR`..`SECTION_FAR`), so lit halls stand out of the dark (the user's pick
  2026-12-08; a warm brown before); at the edges where the slice ends — the
  material of the cut cell, as dark as the stone round it, melting by dithering for `SECTION_RIM` texels, `section_rim`: a cell's edge is
  counted the edge of the slice if the neighbouring cell is open, left by the layers or the gaze's ray from it
  goes out into the void, `layer_fills`). If the ray goes out into the void earlier, the face is removed and
  one sees what is behind it; an open cell the ray only grazes at a corner (shorter than `LAYER_GRAZE`, in a
  diagonal view the rays of a row of pixels run along the corners of a diagonal rock face) does not count,
  or a line of single pixels showed the background there. The background under any slice is black, as the slice of rock far from the player
  (`sky.gd`). The «first layers» can be less than zero too (`Choices.LAYER_FIRSTS` from −4): then the layers
  begin to melt earlier than the first. The choice of cells passes through the cells drawn at less than
  `SEEN_SHARE` (`ChunkStreamer.seen_through`, `CaveLayers.share`, `VoxelRaycast.cast(..., skip)`). So the ceiling over
  the head, cut away with the slices behind the player (#1465), is never met by the ray: the hand's own choice,
  `Controls.pick_work`, takes a finger on the dark slice over the wall behind (the top of a cell with rock on it) for the
  ceiling before that wall (`CaveLayers.ceiling_at`) while the hand reaches it, and the frame goes round the slice, where the
  finger is (`seen`; `Cursor.show_cells` with `tops`). Without it nothing two cells over the feet could be dug by a tap.
- What is set down or hung is no rock to the layers (user 2026-12-22: a step from the wall the lamps under a ceiling and
  a mirror's top turned to black scraps). A wall's face counts as the wall's own cell, but a thing hung on it as the open
  cell before it, a slice nearer: it was thinned out while its wall still stood, and the section of rock was painted
  over the texels left out. So a voxel's face says by a flag whose it is (`VoxelModel.marks`, `UV2.x`), and `layer_keeps_thing`
  (`shaders/layers.gdshaderinc`) decides where the layers thin out its cell:
  - a thing of a room (`ChunkMesher.ROOM_VOXEL`: all that `Props._model` draws but the category «building» of
    `Items.prop_category`, `GardenDecor`'s moving parts, a banner's cloth) stays whole but in front of the player,
    where it goes with the walls;
  - a light set down or hung (`ChunkMesher.LIGHT_VOXEL`, `Props._light_mesh`) stays in front of them too (higher than a
    room only under a roof), all of it at once: `vertex()` asks for its cell and takes the flag off one that does not. Its
    flame goes with it (`particle.gdshader`, `foot_cut`);
  - a druse (both flags, `ModelCells`) stays as a light does, all of it at once: cut across, its crystals showed hollow. It
    is a part of its chunk's mesh, so `vertex()` finds the middle of its cell by its UV;
  - both only over the player's own floor (`layer_room`: nothing solid under them down to the line); on a storey up they
    go with its floor;
  - with no flag, cell by cell as the walls: a part of a building (a door, a window, a hatch, a ladder, steps, a fence, a
    claim's post), what lies on the ground.
  No voxel shows the section of rock: it is for faces of solid cells alone. The flag goes onto a copy of the model
  (`VoxelModel.marked`): those `VoxelProps` reads are drawn lying on the ground and in the hands too.

## A number held by GDScript and a shader

A constant written on both sides (the atlas size, the surf's reach, the prints' map, the wood's row of the tree ramp, the fire light's falloff, the flags of a voxel's face, the contact shadow's code and its steps on the floor by a thing) is checked by `tests/unit/view/shader_pairs_test.gd`, which reads the shader as text. A new pair of this kind goes into that test.
