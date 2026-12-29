# Fire shadows, materials, models, shaders

Part of [The picture](../rendering.md). Files: fire and sun shadows, the atlas, voxel models, shaders, shader globals.

- `src/client/view/light/fire_shadows.gd` — the shadows from fire drawn on the ground (in two passes: on what is not drawn
  low, and over what is, stencil 2: the grass, bushes, boats, a fish trap and the snowdrifts, as high in depth as the snowdrifts stand, `DRIFT_OVER` x `drift_size`, so a trunk's
  collar of snow takes its shadow instead of hiding it, and at least `GRASS_OVER`, so the grass standing in it goes
  dark too, the tall blades' tips lit, as in a real shadow: on the ground alone a meadow all but hid it; `over_low`;
  an animal's is thrown by `ANIMAL_TALL` of its picture's height and widens `ANIMAL_SPREAD` times at most, as its
  picture turned to the light throws its real one), and the lights nearest to the
  player for the shaders (`light_spots`: where they stand, their maps while the shadows are drawn, their glow in
  the fog, the first `fog_glows`; see the ground fog in [camera-effects.md](camera-effects.md)); `sun_rays.gd` — rays among
  trees, glints, dust. A shaft starts on the tree's middle plane (upright, through the trunk, across the sun's
  way) inside the crown's outline on it (a spruce's triangle; a tree drawn in 3D by its crown's rings,
  `TreeVolumes.crown_rings`, and from `BACK_IN` before where its way comes out of them, `_out_of_crown`, so it comes out of the leaves drawn and does not hang beside them; moved aside to the nearest spot of sun its crown's
  shadow lets through, `TreeVolumes.spot_near`, as wide as it), runs along the sun's light
  down to the ground
  (`_length`; drawn only where the ground it ends on or its middle shows in the picture, `_seen`, and `HIDDEN_KEPT` of the others, so a thick wood shows a few; which depends on the view, so a camera turn works the light out again), paler over its lower part, and a fleck of sun lies where it meets the ground (every shaft that meets it has one, user 2026-12-26; in its crown's shadow, 0.7 of the shaft and 5 pixels at least, crisp and ragged, stretched along the light, breathing with it; crowns in front hide it by depth; no other flecks; specks of dust glint along the shaft, `DUST_SPECKS`; new light never jumps in: it goes into the second of two sets of shafts and flecks and dissolves in texel by texel over `FADE` seconds while the old dissolves out, so a shaft in both stays as it was; the steps of light are dithered by the world's texels, `light_texel`, as `window_glow.gdshader` is, so the dither does not crawl as the camera moves), in bunches of 2–4 through one gap (one wide among narrow ones, bright beside pale), 3 to 13 pixels wide, slowly growing wider and paler and back in the shader; it is drawn at its own depth (lifted only `depth_lift`), so
  the leaves of its crown in front of it and the trees in front hide it: it shows coming out of the crown. `Sky._update_rays` shows them only under a clear sky (`RAYS_CLEAR`) and with the sun at a slant (`RAYS_SUN`, 20–48°, full 26–42°): a higher sun drops them under their own crowns, a lower one lays them along the ground. The light of each tree is counted once per position of the sun (anew when the sun has
  turned by `TURN`), a shaft at a time (`_plan`, `_shaft_step`, `_job_light`: a whole
  tree was 5–11 ms on a phone), within `WORK_US` a frame on average: one shaft can take longer on a phone,
  so a frame that runs over gives the frames after it that much less (`_owed`). A phone's browser never
  finishes a wood's light before the sun turns again, so the trees whose light showed in the picture are
  worked out first, then the rest, each time the nearest first. `_length` looks along a shaft every `COARSE` units until it comes near the
  height of the tree's foot, then a unit at a time. The trees near are counted again (a new or felled tree
  lays the light out anew) only when the world's trees (`WorldData.trees_changed`) or the chunks round the
  player change, and the materials get the light's amount, colour and way only when they change. A tree's light keeps its shafts and flecks as MultiMesh
  buffer data, so laying out copies whole trees whose box shows in the picture; at a player's step by `MOVE`
  the ready light is only laid out anew. Before, everything was counted whole in a frame and in a forest gave «engine» freezes
  of 100–200 ms on a phone. The time goes into the log as the part «rays».
- `src/client/view/light/shadow_refresh.gd` (held by `Effects`) — when the kept real shadows of the lights are drawn again: every
  0.1 s for the swaying plants, in every frame a player's figure moves in them (`follow`); it runs the shaders' clock too.
  `src/client/view/light/reach_layers.gd` (`Effects.reach_layers`) — a layer for each such light, so that it lights and casts only
  from what it reaches in the world. Both in [pitfalls.md](pitfalls.md).
- `src/client/common/pixel_textures.gd` — the atlas of materials from the mods' textures, bark as virtual
  materials after the real ones, the marks under them ([marks.md](marks.md)), grass, shrubs, cloud noise; `tint` — the mean colour for maps and particles.
- `src/client/view/models/voxel_model.gd`, `voxel_props.gd` — the voxel models of things from
  `content/<mod>/models/<model>.png` (`VoxelModel.from_image`), in the code only a lump of a block, a sack and
  a bundle. `build_mesh` draws a quad for every open voxel face; `build_merged_mesh` merges the open faces of one
  side, layer, colour and flag into rectangles (optimization row 16, DRAW-6A: all things' models 125,552 → 44,000
  triangles), with `shape_only` whatever their colour (13,236: a caster for the sun, DRAW-6C). A thing set down has its
  faces merged board by board (`voxel_boards.gd`, [marks.md](marks.md)).
- `src/client/view/models/voxel_contour.gd` — the contour round every thing of voxels: placed, hung, held up in the build mode,
  lying, thrown, a vessel with its oars and cargo, a campfire's logs (the user's ask 2026-12-22). A line a pixel of the
  picture wide where the thing ends on the screen, of the colour of the voxels it runs along: 0.57 of it, 0.78 on the
  side of the sun or the moon (`CONTOUR_DARK`, `CONTOUR_LIT` of `world.gdshader`, his pick of three).
  - It is part of the model's own mesh (`VoxelContour.add`, at the end of `build_mesh` and `merged_faces`), so a thing
    with it is one draw call with the world's material as before; no pass over the screen, no texture, no varying more. A
    yard of 440 things: 598 draw calls with it and without, 82,668 → 110,214 triangles.
  - A voxel model's outline runs only along its sharp edges, where a face that is seen meets one that is not. Each such
    edge is a strip of no width (flag `MeshFaces.CONTOUR` on material 63); `vertex()` pushes its outer corners a pixel out
    of the thing in the views that see the one face and not the other. Any other shader draws nothing of it.
  - No line where the thing itself goes on less than `STEP` 4 voxels behind the edge (a lid's rim, a hoop, a board's
    step), nor in a gap of a pixel or two: looked up once a model along the lines of sight of the eight resting views
    (`_sight`), five bits a strip (`LOOKS`). None where the thing goes on past its cells (`VoxelModel.goes_on`: a fence's
    rails, a window set in a wall) nor under a vessel's waterline (`sunk`).
  - Toward a torch, a fire or a lamp, in the hand too, the line takes the light of the face turned to it, seen or not, and
    gleams a little (`CONTOUR_OWN`, `CONTOUR_GLEAM`; `light()`, by the varying of the snowdrifts' lean): at night a dark
    thing shows its shape by the fire. The frame costs the same (110 ms with and without on the software renderer).
  - None on the always-on screen (`aod_flat`: it draws outlines of its own), in the first-person view, on the blueprint's
    ghosts, on a window's glow; the models that are cells of the land (`ModelCells`: crystals) are part of the rock.
  - «Object outlines» in «Graphics» (Settings `contour`, `VoxelContour.on`) off: the meshes are made without the strips,
    what is drawn already is made anew, the nearest first (`Props.recontour`, `Boats.recontour`). In the heat, where a
    thing sways row by row, its strips are a voxel long (`EACH`).
  - `tests/unit/view/voxel_contour_test.gd` reads the strips as the shader does and lays them on a picture of the model: the
    line is unbroken in the four straight views and all but unbroken in the four aslant (a pixel or two at a corner).
- `src/client/view/effects/found_glow.gd` (`shaders/found_glow.gdshader`) — the glow round the storages that hold what the search in
  the bag looks for (the user's pick, 2026-12-25; which and when: [hud.md](../ui/hud.md)): an amber light `WIDE` 6 pixels
  of the picture out of the thing, `FALL` of it left a pixel farther, that begins past the contour and leaves it as it is.
  - Each has a twin with a mesh of its own: the strips of the model's contour (`VoxelContour.lay`, whether outlines are on
    or not) and at their ends a triangle for each half of a corner. `vertex()` pushes them out as the contour's are, only
    farther (`shader_pairs_test.gd` holds the copy to `world.gdshader`). A draw call a storage, no pass over the screen and
    no picture read back, so it is as cheap in the browser; nothing at all with no search.
  - The mesh is drawn `WIDE` times in one place (`rings_of`, a MultiMesh), a ring each from the thing outwards, and a pixel
    keeps the first ring that comes to it: the shader marks 8 in the stencil and draws where 8 is not. The strips of a
    round thing lie over one another at every step of it: added up, they made a kiln and a barrel twice as bright as a
    chest. The first ring is the contour's: with outlines on it only marks, so the glow lies over none of the thing's lines.
  - The view is a straight look down on the sheared world: a corner raised by as many pixels as it goes up the picture
    stays over the wall or the ground behind. A storage hidden from the eye has the same mesh drawn right under the eye
    (`over_all`), `HIDDEN` as strong.
  - One mesh a model, made one a frame and kept. A boat's twin follows it.
  - It is unshaded on `PixelView.LAYER_UNLIT` and casts nothing, so it is one program for all; `ShaderWarmup` draws its
    copy, a MultiMesh too.
- `src/client/view/figures/sprite_outline.gd` (`shaders/sprite_outline.gdshader`) — the line round a figure: a twin of its sprite a
  pixel wider, behind it, that follows its mesh, place, frame, depth and water (`follow`); round the one a weapon is aimed
  at (`AimMarks`) and, in blue, round a player nobody may hit (`Others`).
- `src/client/view/light/flock_shades.gd` (`shaders/flock_shade.gdshader`) — the soft shadows of the birds high in the air ([client.md](../wildlife/client.md)).
  The map of the sun's shadows has sharp ones only, so a bird out of focus casts none there and is given to `FlockShades` each frame
  (`begin`, `add`, `finish`): its picture from above laid flat where the sun or the moon throws it, blurred by `BLUR_RISE` pixels a unit
  of its height (`BLUR_MOST` 7.7, more than the bird itself), multiplied into the ground, the water and what stands low there; fainter
  under clouds, none with the light lower than `LOW` or with the shadows off. All of a kind are one MultiMesh, not drawn with none in the
  air. The bird itself out of focus is `shaders/sprite_soft.gdshader`: `sprite.gdshader`'s light, see-through at its edges, no depth
  written (so no silhouette of the player behind it). Both blur by `shaders/soft.gdshaderinc` (`soft_frame`: sixteen looks at the
  picture round the point, the quad `SOFT_REACH` 8 pixels larger than the frame).
- `src/client/view/light/hull_shade.gd` — the shadows a vessel's model throws on itself in the sun or the moon (`Boats`): a
  face turned to the light is in shade where a ray from its middle toward the light meets a voxel of the model
  (`_blocked`, cell by cell), worked out once per quantized way of the light in the model's own space (`key_of`,
  `AZ_STEPS` 64 round, `EL_STEPS` 32 up; `CACHE` ways kept), only for the faces some voxel stands before (`_open`:
  not the hull's outside nor the gunwale's top), `Boats.SHADE_FACES` faces a frame (a boat's ~1,000 in ~7 frames).
  The vessel's own mesh carries the shaded faces as `MeshFaces.SHADED_VOXEL` (flag 128 on material 63), which
  `world.gdshader`'s `light()` takes as in the sun's shadow. The sun's shadow map could not draw them: laid on the
  world's texels, the shadows of the seats and sides on a hull gliding over them came and went as dark spots
  (2026-12-20). So the model casts no shadow itself; two shadows-only copies do (`Boats._casters`): its keel's
  `KEEL_HIGH` 1.5 voxels (under its floor's top: the shadow right under it, on any bed) and the whole model moved
  away from the light (along the unsheared drawn light, `PixelView.unshear_dir`) until its top is below the lowest
  face it may shade over the water (`low`, `top`, `CAST_CLEAR`): the long shadow its sides throw on the bed when the
  sun is low. The water's surface takes no shadow under the open sky (`water.gdshader` `light()`), so what shows is
  the bed's. The hull is drawn on the world's pixel grid as its rower is (`PixelView.snap`, the unsnapped place in
  `pos`): at a fraction of a pixel it jerked against the rower and its planks' lines were drawn anew each frame.
- `src/client/game/prop_meshes.gd` — the placed things' meshes, one of each per model (`Props.meshes`, DRAW-6B): the
  merged one drawn, a child `Caster` (shadows only) of the shape alone casting, the thing itself casting none. In the
  heat (`Effects.heat_haze` above 0: the world shader's `heat_sway` moves each corner by its own row of the picture, so
  a merged face would lean as one) and for the benchmark's `Props.unmerged` they are drawn and cast unmerged, as
  before, the things drawn anew `Props.REDRESS_US` a frame (`Props._follow_heat`). Things cut by the build mode's cut
  of the floors are cut merged too; the caster keeps casting the whole thing. What lies on the ground takes the same
  faces, merged or for the heat (`lying`, `lying_turned`): `Props.show_drops` lays those of all a chunk's things into
  one mesh (`mesh_of`: four corners a face and an index), which casts its shadow itself. Sixty branches after a storm
  are 80 thousand vertices and 3.6 MB so; of unmerged faces, six corners each, they were 143 thousand and 5.6 MB
  (2026-12-22).
- `src/client/view/models/voxel_shade.gd`, `src/client/game/floor_shade.gd`, `src/client/view/light/floor_shade_mesh.gd`
  (`shaders/floor_shade.gdshader`): the contact shadow of what is set down, in its creases and on the floor at its feet
  ([rules.md](rules.md), «What is set down»). The floor's: a
  quad a cell whose corners carry the cell's 8 x 8 steps as eight numbers (`rows_of`: `CUSTOM0`, `CUSTOM1`; a row a number, 3
  bits a texel), so no picture is kept and nothing is asked of the ground's shader. A chunk is laid anew when a thing on it or
  beside it comes, goes or changes its look and when its ground changes, one a frame in play, all of them in its
  first, behind the loading screen yet. A yard of 32 things and a fence has 4 % more triangles by the creases and a draw
  call a chunk (2026-12-25).
- `src/client/view/figures/player.gd`, `figure.gd`, `hands.gd`, `sprite_sheet.gd` — the player's sprite (see
  [character.md](../character.md)).
- `src/client/view/shaders/shader_warmup.gd` — the shader warm-up; `shader_queue.gd` — in the browser, its programs asked for as the
  making of the world begins and built beside it (the page's part: `tools/web_programs.js`; `tools/web_texts.js` keeps
  them for the next start, whose page builds them before the engine is there); `world_ahead.gd` — the materials
  and, in the browser and on Android's renderer, the shaders they bring made behind the main menu; `build_queue.gd` — tells when
  the engine's worker threads have come to the shaders given them (Android's renderer); `shader_entries.gd` — the entries without programs laid into
  the engine's shader cache on a PC, so that a first start builds only the programs drawn with ([pitfalls.md](pitfalls.md);
  their names: `tools/shader_names.gd`), what earlier versions left there is cleared by `src/client/ui/debug/leftovers.gd`;
  `draw_census.gd` — the count of draw calls; `render_toggles.gd` — «Testing» → «Debug» → «What is drawn»: hides a part of the picture (a census group, everything drawn with one shader, the lights, the sun's shadow, fog, glow) until shown again or the world is left, to find which part draws a fault on a device (parts that come later, new chunks, are hidden as they come); its row «environment: background magenta» draws the background magenta (`Sky.magenta`) so a hole in the ground shows bright, also `tools/shot.gd --magenta`.
- `src/client/world/cave_layers.gd` — the cave view by layers for choosing cells (the same as the shaders
  hide), `src/client/world/solid_map.gd` — the map of solid cells around the player for the slice of rock
  with which the layers fill what is removed; `plan_view.gd` — the blueprint's ghost
  ([interaction.md](../interaction.md)); `land_view.gd` — the borders of plots ([territory.md](../territory.md)).
- What a lamp's light does besides (`light()` of `world`, `grass`, `sprite`; user 2026-12-26):
  - A side of a set-down thing turned away from a lamp is not black: it takes `THING_BOUNCE` of the light as if it looked
    at it, asked for (`light_hidden`) from `THING_OVER` above, so a chest does not shade itself but a wall does. Not the
    outer side of a door or a window (`outer_side`): the room's lamp would have it glow in the street.
  - By day a lamp in a dark room burns at full, and its light out of a window lay yellow on a sunny meadow: under the open
    sky and a roof's edge only `lamp_open` of it shows (`lamp_seen`; `Sky.LAMP_OPEN_DAY` by day, all of it from dusk on), in
    rooms and in the depth all of it. The drawn shadows from fires (`fire_shadow`) fade with it.
- `shaders/` — `common.gdshaderinc` (the shear, light, the roof, the slice, layers, shared functions), with the
  parts only a few shaders read in includes of their own (`ground.gdshaderinc`: fire warmth, biome tints, prints;
  `lamp_shadows.gdshaderinc`: what keeps a lamp's light off; `layers.gdshaderinc`: the layers' rock section and
  the things of a room they leave whole), and `noise.gdshaderinc` (`noise_at`: the clouds' and the ground's noise, for
  `common` and `grade`),
  `world`, `water`, `grass` (from «high» of «Shadow quality», Settings `shadow_quality`, the default since 2026-12-10, plants cast their own through a shadows-only twin of their chunk part, `ChunkStreamer._caster_twin`: the grass's only from a fire, the torch or a lamp with a real shadow, never into the sun's and the moon's map (`Sky.SUN_CASTERS`), and only the tall grass and the ears, the rest folded to a point in the shadow pass (user 2026-12-10: a meadow lay in its own shade by day); every other texel in a checker so it is lighter than a tree's; the crowns' and bushes' twins cast from the sun and the moon only), `leaves`, `leaf_shadow` (the discs of crowns' shadow lie flat, a shrub's disc
  stands, turned to the light, like a sprite's shadow, so that its shadow at sunset begins at the shrub; a
  shrub drops its leaves and the shadow whole, by the world's column, and its back tufts are not moved back
  as in a crown, otherwise the shrub hangs over its shadow), `tree` and `tree_shadow` (the trees drawn as
  pictures and their shadows on the ground and on each other, see [chunks.md](../chunks.md)), `sprite` (people, animals, tumbleweeds; under
  the sun and the moon it casts its shadow as it is drawn, facing the camera, so the light lays the picture
  on the ground skewed, each row moved away from the light by its height, and it falls on slopes and walls
  like any real shadow, always from the feet; when the shadow of its height falls along the picture's width
  (the camera turned east or west, the sun about south) the width turns the shorter way about the middle
  column, `side_spread`, so the columns never fall on one line (`SIDE_SPREAD`, the least sine kept), and the
  turned card slides along the light to lie nearly flat a pixel over the foot (`lay_flat`, `CARD_LIFT`; `CARD_RISE` lifts its
  far end over ground that is higher there), so the
  picture takes none of its own shadow (it no longer climbs a wall then); a fire's light still finds it
  turned to face the fire), `sprite_water`, `sprite_xray`,
  `particle`, `blown_snow` (a ground blizzard's trickles), `snowfall` (the falling snow), `near_fall` (rain, hail, sand and ash before the viewer), `track`, `fire_shadow`, `sun_rays`, `eclipse_suns`, `grade` (colour correction), `map_ground` (the map), `map_sky` (the stars round its explored land),
  `cursor` (and the blueprint's ghost), `land` (the plots' borders), `floor_shade` (the shade on the floor round a thing).
  And `glow_skin` (the light of lava and crystals on the ground).
- `project.godot`, the section `[shader_globals]`: the global parameters the code changes (`cut_height`,
  `snow_amount`, `wind`, `view_up`, `view_slope`, `rest_view`, `view_squash`, `light_side`, `wrap_size` and
  others). A global texture is set by `PixelTextures.set_global`, which keeps the one it replaces while
  that scene and the next `HOLD_SCENES` (2) run: Vulkan (Android) drew garbage after a new scene (rejoining a server, reloading mods) when the
  old one was freed at once. A global texture that changes during play is drawn again in place
  (`ImageTexture.update`), never made anew: the fires' heat map (`Effects.heat_map`) once made one for each fire
  that came, several in a row while joining a server with camps.
