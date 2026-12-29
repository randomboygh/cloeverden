# Pitfalls of the picture

Part of [The picture](../rendering.md). What goes wrong on the GPUs, the web and the light.

**Pitfalls**
- A `CPUParticles3D` made with emitting off draws all its `amount` instances from a buffer nothing wrote
  until it first emits: after a scene is made anew (single player, then a server) that memory holds the last
  scene's data, drawn as big coloured wedges and lines. Every emitter goes through `PixelView.blank_particles`
  after its `amount` is set (2026-11-15).
- Phone GPUs flip pixels whose centres lie exactly on the edges of texels or lines of geometry:
  `floor(world_pos * TEXELS)` on non-axial faces needs a shift by a part of a texel; headless does not see it
  — render with ±eps and compare the shots.
- Nodes scaled 1/16 (voxel models) need `extra_cull_margin` × 16, otherwise the shear culls them.
- The shear draws a node y units up `PixelView.slope` × y north (slope 2 at tilt -4): a fixed `extra_cull_margin` loses it high up in a low view (the player on a roof at level 36; the kite and the campfires on a peak, 2026-12-29). What stands somewhere gets `PixelView.cull_margin(its top)` (÷ its scale) or a sheared box; what goes about anywhere, unshaded and casting no shadow, `PixelView.CULL_ANYWHERE`. Not a huge margin for what is lit: the lights pair by the same box.
- A mesh put on another one is culled, and lit by the lights near it, by its own box, not by its parent's: the sack at a boat's bow and the oars were gone wherever the picture shows less than the lake's height (10 units) under the boat (a phone held across, a low tilt, 2026-12-22), and the sack that showed was black by a torch. `Boats._fit` fits every mesh under the vessel's node. Look at a thing on another one with `tools/shot.gd` at a phone's size too (`--phone`, 2608x1200): 1280x720 showed the sack by a hair.
- A thing in flight (`Props.fly_shot`: an arrow, a fish pulled out, a bottle thrown into the sea; `Props.fly`: a thing taken up on its way to the player) gets the sheared box of its whole way (`_fit_way`), grown by its length (the old 24-unit margin lost it over the sea at level 20, only its shadow showed).
- A mesh's custom channels in the Compatibility renderer (Godot 4.5.1) as halves (`ARRAY_CUSTOM_RGBA_HALF`) are read
  with their first two values only (z 0, w 1), with no error: the 3D trees went dark (the spruce's fronds lost
  their slope, the shadow pass sank the corners by a wrong spheroid and foot). Custom channels stay floats
  (`tree_volumes.gd`, 2026-11-28); a byte channel was not checked alone. Compare shots before and after a change
  of a vertex format.
- Silhouettes behind geometry are `render_mode depth_test_inverted`; the player's silhouette is seen only
  where the stencil marks solid (1: the world, sprites, and the low things set down: a chest, a campfire, a lamp,
  drops; since 2026-12-15 they share the world's material, `Main.low_mat` being a Shader of its own that the browser
  built ~11 programs for at a phone's start, so the silhouette shows over a chest's lid right in front of the player)
  or nothing (0), not low (2: grass, shrubs, the boats and their oars, a thing set down in water, the snowdrifts:
  the player's reflection, `sprite_mirror.gdshader`, has no depth test and keeps off a boat by this mark alone; at 1
  it was drawn over the hull's inside under the rower) and not crowns (3: they are cleared around the player; on the APK, Mobile, the 3D trees' crowns mark
  nothing, so it shows through them there: optimization row 13) nor the 3D trees' wood (4: its outline pass
  draws only where no wood marked it, `tree_volume.gdshader`); a trunk is cleared above the player, except
  the butt (the faces' vertex alpha says which cell of the trunk it is). A pass that reads what other things
  marked must come after them all: a transparent one (writing `ALPHA`), as the x-ray and the 3D trees' outline.
  A transparent pass gets no sun shadow in Compatibility (Godot 4.5.1: its `light()` never sees `ATTENUATION`
  under 1 from the sun, checked 2026-11-29), so what it draws cannot take a step darker in a shadow.
- Light with shadows is added in sRGB, not in linear light: on top of other light it is brighter. The first
  light with a shadow (the sun, or its decoy `Sky._decoy`, even at zero energy) shares the base pass; each
  further one (a fire's, the torch's) draws a pass of its own (`rasterizer_scene_gles3.cpp:1499-1500, 3068-3077`
  in Godot 4.5.1; the optimization audit of 2026-12-12; the positional lights' passes come first, so a fire's shares
  the base and the sun's follows). Hence the sun is put out while it gives no light at all, a moonless night
  (`Sky.hide_dark`, Compatibility only; the warm-up builds the mixes without it, `ShaderWarmup.wanted`). For the same reason the moon gives up its shadow while a fire's or the torch's real one is drawn (`Sky.moon_yields`, Compatibility only, on «medium» alone: from «high» it keeps it; the warm-up builds the moon lit without a shadow beside a fire's). Fires and the torch scale the energy (`Effects.SHADOW_ENERGY`) and give shadows only
  at night; what casts a shadow from which light is decided by the layers (`PixelView.LAYER_*`,
  `shadow_caster_mask`). The shadow of a point light dual-paraboloid does not work in Compatibility; a cube
  shadow with a pass costs ~+400 draw calls, so every shadow is set by one row, «Shadow quality» (Settings
  `shadow_quality`, user 2026-12-11): «off» none (neither the sun's and the moon's nor the lights'); «low» the
  sun's and the moon's, and every fire, lamp and torch draws its shadows on the ground (`fire_shadows.gd`: the
  player's, the animals', the campfires', the trunks' and the bushes' wedges, and the sprites standing in them darker; the wedges
  lie over the grass in depth too, `FireShadows.GRASS_OVER`, or the grass standing in them stayed lit);
  «medium» the light nearest the view casts a real shadow of everything too (`Effects.shadows`, `FIRE_CASTERS`;
  the old «real», and the hidden «mixed» of the player and the trees alone is gone); «high» (the default, the old
  «realistic») adds the crowns' and bushes' own shadows from the sun (`shadows_all`) and the next nearest fire or light set down near
  the view (`Effects.REAL_ALL_REACH`) whose light reaches the view casts a real shadow of the player alone
  (`Effects.real_all`, `PLAYER_CASTERS`; user 2026-12-08: from everything each cost ~+200 draw calls on a meadow) and
  draws the rest of its shadows (`FireShadows._real`), as the lights after it draw all of theirs. Two real ones in all,
  the torch's among them (`NEAR_REAL`; user 2026-12-27, it was every light near): a light with a real shadow draws all it
  lights once more, so a camp of six lights took 442 draw calls with four of them, 402 with two, and is a little dimmer
  with fewer (a real shadow's pass adds light). The second keeps its own till another is nearer by `REAL_KEEPS`;
  on «medium» and «high» the player's own torch gives its real shadow of everything to a fire or a light set down
  only where the player stands in that light (`Effects.lights_view`, its reach in the world; user 2026-12-11: a
  campfire 24 units off, out of the screen, took it a step or two on and the grass round the player lost its shadows);
  «very high» every one of those casts a real shadow of everything (`Effects.all_real`), the torch beside a fire too
  (`Sky._update_torch`), the grass casts in the lights' maps (`grass_shadows`, below; user 2026-12-11: on «high» the
  torch's map redrawn with every blade near took a third of its draw calls), and the sun's map is drawn at 2048 at the least (`Settings.VERY_HIGH_MAP`, `map_side`).
  The lights in the other players' hands (`Effects.other_torches`, from `Others`) draw their shadows as the torch
  does, the player's too, and from «high» join the near lights with a real one of all but the other players (on
  «high» after the fires, the lights set down and the player's own torch: with none of those the nearest casts from
  everything, the rest the player's alone; the player's torch gives way to a fire, not to another's torch):
  their figures stand on `PixelView.LAYER_OTHERS`, left out of `Effects.OTHERS_TORCH_CASTERS`, or the one holding
  it would throw its own dark shape behind it (as `Player.TORCH_CASTERS` leaves the player out of their torch's).
  With the shadows off the clouds cast none either (`cloud_light` returns 1 while `sun_shadowed` is 0).
  Every light without a real shadow draws its shadows on the ground; a light with one draws none, as it throws
  them itself. On «very high» (`ChunkStreamer.grass_shadows`) the tall grass and the ears cast from a light with a real shadow too (the low tufts, flowers, reeds and herbs not, and no grass from the sun or the moon) (`PixelView.LAYER_PLANT_CASTER` joined to its
  casters by `PixelView.plant_casters`): grass.gdshader turns each card to the light, lays it at most `OMNI_TALL` high
  and under the light, every other texel in a checker. The drawn shadows
  are counted by the map of cells around each fire (`FireShadows._maps`): blocks and placed things
  (`WorldData.blockers`) hold the light for the thing's whole height (a door of two or three cells), windows
  (`Placed.lets_light`, an item with `window`) let it through; an open door is not solid and lets light
  through, and the maps follow when it opens and closes (`Placed.opened`). A map is made `MAP_ROWS` rows a frame, but a
  changed cell's columns are mended at once (`_mend`), on the map in use and on one being made: rock laid bare by a blow
  was black for some frames while the old map still held the block (2026-12-26). So the campfires, the torch in
  the hand and the placed fires (lanterns, candles, `Effects.lamps`, those that shine now) are counted: they
  have no real shadow there, and without a map their light went through walls. The maps are made and handed to the
  shaders (world, grass, sprite: `light_blocked`) whatever the shadows setting, by day too: on «medium» only one light
  has a cube shadow and the torch none while a fire has it, and with the shadows off none has one, so before
  2026-12-08 the torch, the other fires and the lamps lit through walls there. From «medium» the light nearest the
  view may be a light set down with a model of its own (`Effects.pick_shadow_fires`; a candle on a table never):
  its flame burns just over the model's top, which threw a dark ring metres round it and drew black in its own
  shadow, so the models of the lights set down stand on `PixelView.LAYER_LAMP`, left out of a lamp's casters
  (`Effects.LAMP_CASTERS`) and lit by the twin. What cooks at a fire (`CookingModel`) stands on `PixelView.LAYER_COOKING`,
  left out of every fire's casters: a pot on its bar right under the lamp laid the whole camp in its shadow. The fire's shadows from trunks
  are remembered by chunk and dropped when a trunk is felled: a felled tree stays in `WorldData.trees` (a
  stump), so the key includes the log columns of trees too (`_fire_trunks`, `_standing`). A drawn trunk shadow is
  as wide as the trunk's bark drawn in 3D half the fire's height up (`FireShadows._girth`, `TRUNK_AT`; the tree's
  look, grown its own height), not as its cells: the species' grown girth made a young or middling tree's shadow
  up to twice its width. The bushes near throw drawn shadows too (`_bushes`: by the reach of their 3D look, ragged at the
  sides, narrower once bare) and the wood lying in the woods from along its bark (`_lying`; it threw a standing trunk's).
  Two wedges of one light over each other take its light back twice, a blot darker than the night, so the trunks, bushes and
  logs are cast nearest first, each only past the sides of the shadows before it (`_cast_past`). The wedges bend over the
  slopes: their mesh is cut in pieces (`WEDGE_PIECES`) whose corners take the ground's height from the light's map
  (`ground_under` in fire_shadow.gdshader), for casters up to `SAME_GROUND` over or under the light. A window casts no
  shadow either from the sun and moon or from fires with a real shadow (`Props`, `cast_shadow` off).
  `toon_light` lights a face by the sun and the moon in bands (`SUN_EDGES`, `SUN_BANDS`), each coming in over `SUN_BLEND`
  of the cosine: with hard edges all the flat ground jumped a band in one frame, morning and evening (2026-12-26).
  `toon_light` must return 0 where ATTENUATION is 0, otherwise the light's far edge lights whole chunks. The shaders
  read the distance to a torch or a fire from ATTENUATION (`light_share`), and Android's Mobile renderer hands it
  over in half precision: with no falloff of its own (`omni_attenuation` 0) it was `(1 - x^4)^2`, which reads 1
  within an eighth of the range, the distance 0, a bright disc with an edge round the player, wider the lower the
  camera (2026-12-05; lavapipe shows it: `--rendering-method mobile`). So every omni light goes through
  `PixelView.set_light_range`: it falls off as the square of the distance (`LIGHT_DECAY` 2) and carries its drawn
  range in `light_specular` (`/ RANGE_CODE`, SPECULAR_AMOUNT is twice it), from which `light_share` solves the
  distance exactly; a light set up otherwise is lit wrong. Light falling almost
  along a face (the cosine below `LIGHT_GRAZE` 0.05: a lantern in a pit a little above its edge) is counted
  the farther the flatter it is, and fades out dithered; before, such a face was lit by an even
  disc with a sharp edge (the shot `ground-lantern-pit`). The light of torches and fires is no longer flat rings
  but a gradient (`light_ring`: `(1 - d) ^ LIGHT_FALLOFF` 1.7 in `LIGHT_STEPS` 5 steps dithered into each other); a
  face met at a slant gets down to 0.7 of it smoothly, inside the steps (a hard step at a slant of 0.2 drew a
  disc with an edge round a lantern held over flat ground, 2026-12-04). `shadow_enabled`, `omni_range` and
  `shadow_caster_mask` of fires and the torch are written only on a change (`Sky._update_torch`,
  `Effects.pick_shadow_fires`): each write re-links the light and marks its cube shadow for redrawing;
  `light_energy` may be written every frame.
- A real (cube) shadow is kept between changes (2026-12-11): Godot draws an omni light's shadow again only when
  the light moves, a caster it lights moves or changes material, or a shadow parameter changes, but every frame
  while any caster's shader reads `TIME` (an "animated" material). So the world's 3D shaders read the global
  `game_time` (`ShadowRefresh.tick`, wrapped at 3600 s like `TIME`), never `TIME`; the canvas shaders
  (`grade`, `sun_rays`) may. The swaying plants in a kept shadow are caught up every `ShadowRefresh.REFRESH`
  (0.1 s) by nudging the light's normal bias (`Effects.refresh_shadows`, each light at its own moment). A
  dirty light costs two frames (a pass culled to the view, then a full one), so a torch carried moves every
  frame: moving it 20 times a second cost as much and stepped its light. The players' figures do not move the shadows
  they stand in (the twin lights them, below), so those are marked by hand in every frame a figure has moved or changed
  its frame in (`ShadowRefresh.follow`; `Main` asks right after the camera has placed the figure,
  `Effects.follow_figures`; user 2026-12-25: at 0.1 s the shadow stood for up to six frames while the feet went on):
  the two nearest lights, and one of the others in turn. Marked frame after frame a light costs its first pass alone,
  the full one comes once the marks stop, so every second frame would cost no less. A material
  written every frame re-links the instance and redraws every shadow it is in: write `material_override` only on
  a change (`Creatures._show`). Measure with `viewport_get_render_info(…, TYPE_SHADOW, PRIMITIVES_IN_FRAME)`.
- No more than `rendering/limits/opengl/max_lights_per_object` (32) point fires per object; a chunk's mesh is
  one object.
- A fire or torch with a real shadow itself lights only the ground, the world's walls and grass (the layer
  `PixelView.LAYER_GROUND`: the chunks' meshes, the caps of the layer view, tufts of grass); everything else
  is lit by its twin without a shadow — a child light `Twin` (`PixelView.real_shadow`, `twin_follow`; the
  twin's brightness is as of a fire without a shadow). Light with a shadow after the sun's draws its own pass,
  and for each kind of thing the renderer assembled the shaders under it anew: on a phone ~50 programs of
  150–600 ms stopped the game at dusk (2026-11-08). Now there are a few, only for ground, walls and grass (in
  software GL 21.7 → 5.6 s); the fire's shadow does not fall on foliage and trees. Things on the ground
  (placed, what lies) stand on the layer `PixelView.LAYER_THINGS`: wherever there is a real
  shadow («Shadow quality» from medium, `PixelView.shadow_on_things`) light with a shadow lights them too, and
  the player's shadow falls on them; their shaders of the shadow pass are assembled by the warm-up at loading
  (`ShaderWarmup`: a face of `world_mat` on this layer; the copy marked low, `low_mat`, has one on the ground's
  layer for the snowdrifts; on this one it is built ahead only where a boat or a fish trap is around, else at its first
  drawing).
- What moves on its own (beasts and their carcasses, boats and oars, tumbleweeds, the thing held for placing) stands
  on `PixelView.LAYER_MOVING`, which only the twin lights, as the player's figure (optimization row 24, DRAW-5A): the
  engine pairs a geometry with a light by the light's cull mask and marks that light's shadow dirty whenever a
  shadow-casting geometry paired with it moves (Godot 4.5.1 `renderer_scene_cull.cpp:181`, `:1701`), so a beast
  walking by a campfire redrew its whole cube every frame (town at night +313,700 shadow primitives, +207 draws; in the
  cloud by a campfire with the kept shadows held +62..93k primitives, +100 draws a frame). Casting is picked by the
  light's `shadow_caster_mask` alone, so they still cast, caught up by `ShadowRefresh`; the fire's real shadows (a
  wall's, the player's) no longer fall on them.
- A light's range is `PixelView.light_reach` (1.6) times as far as it lights in the world, every way, as the world is
  drawn sheared, and the engine goes by the range: a fire with a real shadow lit in its pass of its own, every frame, and
  drew into its cube, at every redrawing, about three times what its light touches. So each fire and light set down with a
  real shadow has a layer of its own (`src/client/view/light/reach_layers.gd`, `PixelView.LAYERS_REACH`, 7 of them) and lights
  and casts from the ground, the things and the trees by that alone (`PixelView.within`): what stands round it is put on
  it or off it by its box in the world as the light gets its shadow (`ChunkStreamer.standing_in`, `Props.standing_in`), a
  chunk's part built anew by itself (`part_fitted`). By a campfire and two lanterns among a base's things a frame of a
  phone's picture took 491 draw calls instead of 562, a redrawing of the campfire's cube 154 instead of 215, the picture
  the same (2026-12-25). The renderer alone is told of these layers (`PixelView.reach_by`); a node is on all of them from
  when it enters the tree (`PixelView.unlit`), so what nobody tells of is only drawn needlessly. Hence: give a node its
  `layers` before it enters the tree (written after, they take it off every light's own layer, and no fire lights it), and
  one that is carried off goes back on all of them (`Props.hold_at`). The 20 layers a camera sees are all given out now: a
  new one is taken from the lights' (`PixelView.REACH_LIGHTS`).
- The first drawing of a material under a new combination of fires compiles shaders: on a phone 100 ms and
  more, in software GL 10 s. `shader_warmup.gd` draws one of each kind under the combinations of fires
  (without fire, fire without a shadow, and fire with a shadow — by the setting of fire shadows, with the
  layers that cast a shadow, two such lights at once: Compatibility lights a thing in a pass of its own for each
  light with a shadow, and the second, without the base pass, has variants of its own; with one light here they
  were built at the first dusk by a fire, when the player's torch casts too: 1.5 s on a PC, 2026-12-11; seen by
  diffing the variants in `user://shader_cache`; everything under the sun with a shadow by the setting; the sun in the game does
  not go out — at night its brightness is 0, but the shaders are the same). On Compatibility a light of no energy
  is always there (`Sky.ever_light`: no shadow, a range over the whole world, far under it), so nothing lit is drawn
  without a positional light: the engine builds a thing's programs without the omni lights (`DISABLE_LIGHT_OMNI`)
  only while no omni light is paired with it, whatever that light's energy (`rasterizer_scene_gles3.cpp:3302` in
  Godot 4.5.1), so the warm-up builds only the combinations with the torch's light, half as many
  (`ShaderWarmup.wanted`; the three without it took 7.8 s of a phone browser's 22.8 s, 23 programs of 180,
  2026-12-16). Each `light()` skips a light without colour at once (a `light()` may not `return`: its body stands
  under an `if`), so that light costs each lit pixel a turn of the engine's omni loop and nothing of ours (the
  benchmark's case «forest, day: light of no energy off», `Sky.show_ever_light`). From «Shadow quality» «High» every
  light by a fire casts its own shadow, each in a pass of its own, so before this light the things there had no omni
  light left for their first pass (`DISABLE_LIGHT_OMNI`); with it that pass holds the omni loop beside the shadowed
  light's code, a bigger program: a PC's GTX 1650 drew the campfire's night ~6 ms slower on the GPU at «High» from
  v0.5.1379 to v0.5.1434, under 1 ms at «Medium» (2026-12-17; «fire, night: light of no energy off» in the shadows'
  run tells whether it is this light). It is left out of the draw census
  and of «light: fires and torches» in Testing. All this is behind the loading
  screen (`step`, each frame marked «warm-up» in the freeze log: in the browser the first combination builds
  ~160 programs and the next three ~14, 6 and 3, checked 2026-12-04). Each combination's kinds are drawn a few
  a frame, only the frame's own shown, by the length of the shader code they are the first to draw with (`_weigh`,
  `_frame_end`): a shader takes about as long to build as its code is long. One over `MOST_CODE` characters (the
  trees' crown, their wood and its outline, each a kind of its own, the ground, the water, the grass, the leaves) is
  alone in its frame and is drawn a program more each frame (`_stages`: its shadow, then where each light with a
  shadow has a pass of its own, Compatibility, the first fire's, the second's and the sun's), smaller ones go together up to that much after a frame under `QUICK_MS` or one that built no
  program and one at a time after a slower one, a kind whose shaders are built already goes beside any, at most `MOST`
  (8) a frame (all at once under software GL, `GlWatch.software()`: CI). Before, all at once the
  first combination was one frame of 24 s in a phone's browser (2026-12-04) with the loading strip standing, and
  counted by kinds, not code, up to four a frame, a PC's first start after an update (cold shader cache) still had
  frames of 14.4 s (the crown and the wood in one) and 7.2 s: Windows takes a window that stands 5 s for hung
  (2026-12-17, 2026-12-22).
  The frames over `SLOW_MS` are logged with their kinds and what WebGL built (GlWatch's `totals`), and
  `ShaderWarmup.summary` («Analytics» → «System», after «Loading») and the kept start line tell the warm-up's
  time and programs. Godot's Compatibility renderer builds, at a shader's first draw, its four variants with
  the default specialization (`USE_RADIANCE_MAP`, the sky's), which the game never draws with (no Sky): in the
  browser the page (`tools/web_programs.js`) never has those programs built (112 of 184, half the warm-up's WebGL time,
  2026-12-05); a Sky in an environment would need it off (a stub drawn is a SHADER ERROR). On a PC the engine leaves
  them out of a shader it finds a file of in `user://shader_cache`, even one that holds no program, so
  `ShaderEntries.lay` puts such an entry of 28 bytes there for each of the game's shaders before the first drawing
  (112 of a first start's 152 programs, two thirds of its time, 2026-12-22); the files' names, hashes of the GLSL, come
  from `res://shader_names.txt`, which `tools/shader_names.gd` writes by drawing every 3D shader once when CI makes the
  PC builds. The warm-up's line says how it went: «entries laid 32, built into 27, shaders not listed 0»; a shader not
  listed only costs its four programs as before. Behind the menu the
  world is not drawn, so nothing is left for the
  first frames of the game. In the game (`update`, `main.shaders`) only what the settings asked for (the sun's
  shadow, fire shadows), one kind at a time once per `PACE`, every frame while a menu or the settings are open
  (`update(hurry)`: turning the sun's shadows off left some 20 stops to the game, 2026-12-05), every frame too with
  `rush` (the benchmark builds them before it times a case, `Benchmark._warm`); a mix the settings no longer ask for
  (a setting tried and put back) is left, not built on. By day the night's mixes (a fire's real shadow, the sun put
  out: `ShaderWarmup.night_mix`) are left out ahead (`night_near`: from the sun's time `EVENING` till the morning, or
  before the server's clock came) and built in the game, every frame while a menu or the settings are open, a kind
  every `PACE` while the player stands still `STILL_S` seconds (`CameraRig.idle`) or once the evening comes
  (`_night_now`): a start shorter by their 6.5 s on a phone, for a few stops of 0.2-1 s at the first evening
  where no menu was opened (the user's pick «А+Б», 2026-12-16; the browser builds all of them beside the world now, the
  next point). A PC and the APK keep what they built, so there the
  first start since the shaders or the driver changed (`StartTimes.shaders_anew`, never in the browser) builds every
  combination ahead, the night's too, and the loading screen says so in place of its tips
  (`MenuLoading._say_anew`): left to the game they were a dozen stops of up to 5 s in its first minutes
  (2026-12-22). The snowdrifts are one plain mesh a chunk (`Drifts.mesh_of`), not a
  MultiMesh: instanced they took programs of their own, 2-3 s of a phone browser's loading, and left out of it till
  snow came they stopped the game for 4 s at the first snow (2026-12-24). Now `low_mat` on the ground's layer
  (`ShaderWarmup._add_faces`) is their one program, and it has the text of one the world's ground builds already. A copy
  here must be drawn as the thing itself is, else its program is another one and the thing's own is built in the game
  at its first sight: the same layer (a thing the light does not change on `LAYER_UNLIT`), its shadow cast or not, one
  mesh or instanced (2026-12-25: the world's edge, the reflection in the water and the bees' specks were built so in
  the browser). The check: the web build in headless Chrome with a wrapper of `linkProgram`, snow and the rare things
  brought on; nothing is to be built after the loading. A new kind of fire or a material that appears
  later is added there (the HUD is hidden by the menu at that time, so the interface's elements are on the
  world's canvas; the shaders of its windows, `WINDOWS`, on a dot of it each, in a frame of the loading of their own:
  a knowledge card's stopped a phone's browser for 0.45 s as the book first opened, 2026-12-23). Without the menu (`skip_setup`) the world is drawn during loading, and the warm-up is
  shorter. `update` does not go while `step` goes: until 2026-11-08 with the menu open it went alongside,
  turned the hidden kind into «draw once», and in the browser only the first combination was assembled; the
  rest (without fire, fire's shadow) were assembled in the game — the first camera turn by day cost 140–440 ms
  on a phone. Without the menu (tests, tools, xvfb) this is not seen: the check is the web build in headless
  Chrome with a wrapper of `linkProgram`. `MESA_SHADER_DUMP_PATH=dir` (with `MESA_SHADER_CACHE_DISABLE=true`)
  under xvfb writes each assembled shader; the engine on PC stores the assembled programs in
  `user://shader_cache` — for a measurement take a clean `XDG_DATA_HOME`.
- What the engine (4.5) keeps of the shaders on the disk only grows. In `user://shader_cache` a file is named by a
  hash of the shader's code, so an update leaves the changed ones' there for good (all changed: up to 32 MB on a PC, 5
  MB in the APK, 2026-12-22); a phone's pipelines are one file in `user://vulkan`, loaded whole at every start and
  written whole again, those of every version before in it. `Leftovers.clear` (`src/client/ui/debug/leftovers.gd`) deletes
  what is over once a run, after the warm-up, by a task beside the game, never what was written within a day (two
  versions played by turns). On a PC those are the files not in `shader_names.txt`. Where the names are not known (the
  APK, a PC that draws through ANGLE) all of them go, only at the first start since the shaders changed and past
  `MOST` (100 MB, the pipelines' limit too: far above what one version builds, 7 MB of the APK's shaders and as much of
  pipelines, else every update costs two long starts, as 16 MB did a Huawei whose three versions of one day took 35 MB,
  2026-12-24); the next start then builds them anew and says so
  (`StartTimes.forget_shaders`). Erasing `user://vulkan` in a run is safe: the engine, which would write the old
  pipelines again, finds no folder and writes nothing, and makes it as it next starts; so the shaders' own folders are
  left in place, only their files go. The engine writes the pipelines at a clean exit or once they grew by
  `rendering_device/pipeline_cache/save_chunk_size_mb` (0.5 MB in `project.godot`, 3 by default): a phone's system ends
  the game in the background with no exit, and what a start built after the last write would be built again. The report tells how much there is and what went («Analytics» → «System»,
  «Disk»).
- The unlit (unshaded: particles, the cursor, the fishing line, tracks, rays, captions) without a shadow of
  its own is moved by `PixelView.unlit` to the layer `LAYER_UNLIT` as soon as it enters the tree
  (`SceneTree.node_added`), and for fires and torches (OmniLight3D) it sets `light_cull_mask = LIT_BY_FIRES`
  without this layer and without the shadow discs under crowns: the light does not change it, but the engine
  assembled its shaders anew under each combination of fires (on 2026-11-06 −10 programs of ~150, a quarter
  of what the warm-up built itself). A new unlit kind with a shadow stays on layer 1. A shader counts as unlit only
  when every `render_mode` in its code says `unshaded` (tree_volume's CASTER copy alone does: judged by the
  first, the warm-up's tree and the falling trees went where no torch lights them, and the lit tree programs
  were built in the game, a 1.4 s stop at dusk, 2026-12-05).
- `instance uniform` in the web build reads as 0.
- `world.gdshader` reads `material_bits[]` and `corner_shapes[]` by material (`Mat.shader_bits`, set by
  `main.gd`: priority, `DRAINS`, the kind of patches, `TRUNK`, from bit 8 — the look of its borders with other
  ground (`Mat.BORDERS`, the fourth bit apart; [marks.md](marks.md)); from bit 11 — `side_fray`, over 0 where
  those borders are ragged on the sides of cells too: ore in the rock, stone under soil; 0 for built blocks,
  whose sides stay straight both ways; from bit 14 — `glow` × 15, how
  brightly the material shines by itself: lava and crystals are lit in the dark, `GLOW_GAIN`; the rest are listed in
  `materials.gd`, only bit 31 is free); the size is a constant of the
  shader (63 = `PixelTextures.MOST_MATERIALS`), raise it together with the atlas.
- In the mesh's UV2.x is the number of the material (6 bits, 63 — the vertex's colour), not of the tile: the
  sides' tile is set by bit 1 of the flag, the underside's — by a face looking down (`MeshFaces.pack`), so a test
  of the flag masks the bits it means (`(flag & 14) == 4`: a slope), never compares the whole of it; the
  neighbours in UV2.y are materials too: on a top the tops beside, on a wall the cells beside it on its
  plane whose own side shows (above, below, along: `ChunkMesher._side_tiles`). The atlas is 16×12 tiles (`ATLAS_COLUMNS`, `ATLAS_ROWS` in
  `common.gdshaderinc`, `PixelTextures.TILES`, `ROWS`), under them the marks of natural ground (`ATLAS_MARKS`,
  `MARKS_ROWS`: rows of a tile's height).
- Static variables survive a scene's restart, and another world may load other bundles with other numbering
  of materials: `main._ready` after `Mods.activate` calls `PixelTextures.forget()` and `MeshFaces.forget()`,
  and the atlas is built before `RoofMap.prepare` and the maps (the biomes' tones and the map's colours are
  taken from the atlas's mean colours; with the old ones the sand came out violet).
- Global shader parameters survive a scene's restart too: a module that sends one only when its own state
  changes must send its starting value when made. `ChunkStreamer._init` turns `layer_view` off; left on from
  the last world (the player under a roof there), the new one drew the crowns in front of the player cut away
  and the trunks as the dark rock section (the empty solid map counts as solid, 2026-11-21).
- Compatibility's depth prepass draws every opaque thing in view once more before the picture, depth only,
  and the render info (draw calls, primitives, the benchmark's and the F3 panel's counts) does not count it:
  on GL they are 30-40 % short (a PC forest ~700 real draws for 464 shown, +32-39 % primitives; the optimization
  audit of 2026-12-12). The project turns the setting off (`rendering/driver/depth_prepass/enable`, 2026-12-10),
  but that changed nothing: the engine forces the prepass back on whenever an opaque shader writes the stencil
  (`rasterizer_scene_gles3.cpp:2513` in Godot 4.5.1, `used_opaque_stencil`), and `world`, `grass`, `leaves`,
  `sprite`, `edge_fog` and `tree_volume` mark it for the player's silhouette and the fires' drawn shadows. A
  transparent shader writing the stencil does not force it. The benchmark's case «stencil marks off» (`BenchShaders`)
  times what it costs on a device: nothing on a PC's GTX 1650 nor a phone browser's Adreno (2026-12-13). Mobile
  (the APK) has no such pass, only sorts the opaque stencil users apart (`render_forward_mobile.cpp:892`), yet a
  Huawei's Mali-G76 gained 10.6 ms from the marks off (2026-12-13; why is not known). «Graphics» split them: the
  3D trees' crowns' mark (3) alone −8.8 ms, their wood's (4) −1.0 (noise 1.3), the control −3.8 (v0.5.1310), so
  `tree_volume.gdshader` leaves the crowns' mark out on Mobile (`#if CURRENT_RENDERER != RENDERER_MOBILE`); the
  wood keeps its 4 for its outline.

## Gotchas moved from CLAUDE.md

One-line forms of the rules; the detail is above and in the other pages of this system.

- New 3D shaders include `shaders/common.gdshaderinc` and shear VERTEX like the others; lights go at
  `PixelView.shear(pos)`, picking uses `PixelView.view_ray`; colour hints are `SRGB`/`SRGB_HINT`, not
  `source_color`, and fragment() ends with `COMPAT_ALBEDO` (Android draws with Vulkan).
- No `const` array at a shader's top level: Godot 4.5's parser leaks its initializer (a `memnew`'d `ConstantNode`
  in `shader_language.cpp`) on every parse, printed at exit as «Orphan StringName: <name>» and «unclaimed string
  names» (each recompile of the benchmark adds one). Declare it inside the function that reads it, or a small
  function that returns `NAME[i]`; `tools/lint.py` refuses a top-level one.
- Godot front faces wind clockwise; a hand-built mesh wound counter-clockwise is inside out.
- A `CPUParticles3D` made not emitting draws garbage from an unwritten buffer till it emits (seen after a
  scene switch): call `PixelView.blank_particles` after setting `amount`.
- MultiMesh instance data is half float on GLES3/web: new per-instance data goes in COLOR. Vertex
  COLOR is 8-bit. Packed float words stay below 2^23, or are read with `round()`, never `+ 0.5`
  (UV2.y of the world mesh reaches 2^24: `+ 0.5` turned an odd material into the next). `instance uniform` reads 0 in the web build.
- Phone GPUs flip pixels on texel edges and geometry lines: bias, overlap (`ChunkMesher.EPS`), no walls
  under 1 px; headless shows none of it.
- A picture cut out of a larger one is read by the number of its texel, kept inside it (`texelFetch` at
  `corner + clamp(floor(at + 0.002), …)`), not by `texture()` at `(corner + at) / size`. Where the edge of a card runs
  through the middles of pixels, `UV` comes out a hair outside the card, and the texel is the neighbour's or, as a
  sampler repeats by default, the one at the other end of the texture. The plants of `grass.gdshader` stand so in every
  gust (their tips lean by a pixel and a half): when #1700 brought the texels of the looks (`looks_texel`) in the last row
  of the plants' texture under the columns of the commonest herbs, each meadow got black and violet dots. The 0.002 is
  for the points between two texels: by rounding alone they went now to one, now to the other as the camera moved by a
  pixel, and some 3 % of the picture shimmered in a storm. `tools/shader_check.gd` (`_plants`) draws such cards on both
  renderers and counts the pixels that show what is not their plant's.
- A face inside the ground whose end stands out past a wall set EPS inside it (a cut cube's half side at a
  diagonal cliff's step) is a sliver under a pixel wide: it shows as a line that comes and goes while the camera
  turns. Left out, the ground behind it may have a hole; draw it as the wall it ends at (`ChunkMesher._cut_side`).
- What snaps to the picture's pixels or counts its texels on the screen plane counts from `grid_origin`
  (`grid_plane`, `light_texel`, `PixelView.snap_grid`), not the world's origin: the plane turns about the origin,
  so in a turn each such snap took a new fraction of a pixel every frame (trees jumped a pixel to and fro).
- A round thing drawn as a prism is lit and textured as the round thing under each pixel, not by its faces'
  interpolation (`tree_volume` `round_normal`): across six faces each pixel saw another place of a trunk each
  frame of a turn, and its bark rippled. A picture on it that must turn with the camera moves a whole screen pixel
  at once and stands still between (`round_bark`: a strip a pixel a cell, one step count for the whole trunk); read
  through a turning angle, each pixel took another texel every few frames, unevenly.
- Nodes scaled 1/16 (voxel models) need `extra_cull_margin` × 16 or the shear culls them.
- A shader that stands a picture 1/slope taller (`stand_tall`) needs its culling box that much taller for the
  steepest of `box_views` (the trees' pictures had `stand_box`); a MultiMesh's box does not follow a later change
  of its mesh's `custom_aabb`, so grow the node's box instead.
- Silhouettes and the player's x-ray go by the stencil values.
- Lights with shadows add in sRGB and cost a pass; Compatibility lights a mesh with at most 32 omni
  lights; `toon_light` returns 0 where ATTENUATION is 0.
- In the browser the shaders are built while the world is made, not after it (`ShaderQueue`, 2026-12-23). A phone's
  graphics process builds a program after another, 80 of them for 16.4 s (Adreno 840: the ground's lit ones 1 s each,
  the trees' 0.6, most under 0.15), and nothing makes that shorter but shorter shaders, while the page waits for an
  answer about each. So as the making of the world begins, `ShaderWarmup.ask` draws the kinds known before any chunk is
  built, and those the chunks will bring (`ChunkStreamer.make_parts`), under every mix, the night's too, 12 kinds a
  frame; the page (`tools/web_programs.js`, put into it by `web_patch.py`) tells the engine at once that each program is
  built, leaves out the draws with it, gives the uniforms numbers of its own and keeps what is set of them, has the
  browser build the programs one after another, asks WebGL nothing till a fence says all are done, and then does what
  was kept. The world is ready once the land and the last program are; the warm-up then draws every kind under every mix
  (the day's alone where the browser draws without a graphics card), as many a frame as it takes (`FEW` at first), its
  programs found, and what the things of a saved world brought is put off in the same frames and drawn once more.
  A question to WebGL, or a program built outright, on the way waits for the programs given before (about a second of
  them, `AT_ONCE`): keep new ones out of the loading. While a program is built the screen stands, a second and more on a phone: the page
  gives the engine a frame by a timer then, which is not drawn (`ahead.unseen`) and goes to the chunks
  (`UNSEEN_BUDGET_US`). For the same reason nothing is put off in play. A frame that only asks draws nothing, not even
  with a program built by then (`ahead.asking`): the first drawing with one takes software GL a second. The interface's
  programs are never put off, as the loading screen draws with them. The loading's first frame asks for the windows'
  (`ShaderQueue.made_frame`), so it is drawn even where the browser will not show it. A kind of thing the loading does not
  know of is built outright as before. `?noahead` in the page's address turns it off, to compare; the line «Shaders beside the
  world» («Analytics» → «System») tells how it went, `tests/web_programs_test.mjs` plays the page's part with a stand-in
  for WebGL.
- Behind the main menu let be, the same goes gently (`WorldAhead`, 2026-12-25): the ground's, the water's, the grass's, the
  leaves' and the trees' programs, which need the materials alone and are 14 of those 16 s. The page builds one at a time
  (`ahead.behind(ms)`: only one thought to take `ms` at most, by its weight and the time a unit of it took of late),
  settles each at once and lets three frames of the menu pass between two. None is given while something moves in the menu,
  and nothing begins to move while one is under way (`Calm`, `ahead.building`). `ahead.begin()` gives a loading full speed, and
  `ShaderWarmup.ask` finds the programs there: the same Shader object has the same programs, so nothing on the way may make
  another copy of a shader. A page that died while one was built leaves a mark in the browser's store
  (`cloeverden_menu_shaders`), and none are built behind the menu there for a week. The line «Behind the menu» («Analytics» →
  «System») tells what was made.
- Android's renderer (Mobile) builds a shader's code as soon as a material has it and the driver's programs (pipelines) once
  a thing drawn with it is in a view being drawn, hidden or not, both on worker threads. A frame that draws with one not
  yet built stands till it is: 14 s in the warm-up's first frame at the first start after an update (Mali-G76,
  2026-12-28). So the hidden view is made behind the menu and nothing is shown of it (`WorldAhead._ask_engine`), and the
  warm-up shows its first kinds only when the threads have come to the last of what they were given (`BuildQueue`: a task
  that does nothing, put behind the rest). The view itself is drawn only once the code is built, or its first drawing waits
  for that. A part of the materials waits for the last one's shaders likewise. The warm-up's line tells the wait.
- Every `Shader` object is built by itself, though its text be the same as another's: what is made out of another shader's
  text is made once and kept (`PlanBlocks.ghost_shader`), and its material is among the warm-up's kinds. The build mode's
  first ghost had a copy of the ground's of its own and stopped the phone for 7.6 s.
- The last start's programs are built from the page's first seconds on, before the engine is there (`tools/web_texts.js`,
  `tools/web_programs.js`, 2026-12-26): the browser lets go of them with the page, so who pressed «Play» at once waited for
  all of them, some 25 s on a phone. A start asks for the same ones until an update changes a shader or the player a
  setting. So the texts of what the engine asked for up to the first world stay in the browser's IndexedDB
  (`cloeverden_shaders`: 95 programs, 11.7 million characters, 1.2 with each line kept once), what only play asked for
  marked apart (`times` 0). The next page asks for the context of the engine's canvas itself, in its first animation frame
  and with the attributes the engine will ask for (`WANTED`: a canvas has one context for good; an engine that would have
  another is told of as a SHADER ERROR), and has the programs built there: what the time left of the download allows, none
  over 150 ms while the engine starts (`LIGHT`), one at a time behind the menu by its patience (told by `Rest`, then by
  `WorldAhead`), as many as the browser takes behind the loading screen while the rest of the game is compiled. The
  engine links a program with the same texts (told by a hash of each): the finished one gets its number (`twin`,
  `LINK_TWIN` in `web_patch.py`). So a shader's text must be the same at every start: with a number in it that changes, a
  time or a count, its program is built twice.
  The loading waits for what the last one asked for. A program of the world's that was not kept ends that (`same`: an
  update, another setting): it then waits for what the engine asks alone, and what is left over is let go of; one that no
  start asked for goes after two of them (`IDLE`). While programs are under way the page answers `checkFramebufferStatus`
  itself: each answer waited for them, 3 s a loading. The mark of a page that died over a program counts here too, and a
  context lost before the engine came leaves it a new canvas. Software drawing with one program at a time, as a phone's,
  «Play» pressed at once: a world is ready after 22 s where it took 34, after 12 s in the menu 10 where it took 27; on the
  phone after 15 to 20 where it took 25. The line «Shaders beside the world» tells how many of the last start's were given
  to the browser before the menu, how many were asked for, and how many others.
- A player's first start has nothing kept, nor has the first one after an update that changed a shader what it needs: these
  take the programs that come with the build (`tools/first_programs.mjs`, 2026-12-26). CI's `export` plays the build once in
  headless Chrome, from an empty browser to its first world, with the default picture and with the lightest (the shadows off,
  whose programs are others), on a WebGL that builds and draws nothing, and puts the texts of what the engine asked for
  beside it: `programs-<hash>.json`, 120 programs, 0.2 MB as the site sends it. The page knows its name
  (`cloeverden_first`), asks for it only where nothing is kept or what is kept came with another file, and has them built as
  the last start's: such a start downloads the game for some 10 s, in which a phone's graphics process has nothing else to
  do. What else is kept comes after them and nobody waits for it: the old texts of what changed, and what only play or a
  world of the player's asks for. The texts are the same on every device, by what was tried (Mesa's GL, SwiftShader, a
  phone's page and a computer's: 87 of 87), so nothing of the device, of its window or of the time may come into one. The
  line «Shaders beside the world» says «of the build's» then. The same machine, the game downloaded in 10 s, «Play» pressed
  at once: a world is ready after 13 s where it took 23.
- A shader's build takes as long as its code, whatever part of it the pass needs: 0.6 s of a phone's for the ground's
  shadow and depth passes, 0.5 of it for the pattern nobody sees there. `world.gdshader` ends such a pass at the last
  `discard` by a constant (`no_picture`: `IN_SHADOW_PASS` in the shadows' passes; the page sets it in the pass before the
  picture, which the engine does not tell apart): the driver drops what stands under a constant that is false. The
  constant stands in `fragment()`: outside of a function the shader's language does not know `IN_SHADOW_PASS`. What
  decides whether a point is there at all (the cut, the corners, the snow's shape) stays above it.
- How long that code is, is counted in instructions with every function written out at its every call and every loop
  turn by turn, not in lines: 97 of the game's programs measured on an Adreno 840 (2026-12-25) fit 9 ms + 13 ms a
  thousand of the text's own instructions + 20 ms a thousand of those written out + 19 ms a thousand of those left
  once the unused ones are dropped. A `hash12`, a `noise_at` or a `bayer4` asked for by one more line is about a
  millisecond in each of the ground's five lit programs, a `ground_patch` 3.5. So branches pick arguments and not
  calls, and what two places need is worked out once (`dither`, `light_at`). A loop whose count is known ahead saves next
  to nothing of it: by the phone's times the driver writes its turns out again. Counted by the bench in
  `cloeverden-builds/performance/shader-warmup/src/bench/` of the library. By that measure the ground's five lit programs
  came from 5.2 s of building on the owner's phone to 4.3.
- What such a text saves once at the build it may take back from every frame. The first one of the ground's built a third
  faster and ran 7 % more instructions a point by day, 13 % more in snow and in caves, and no timer here showed it for certain
  (software drawing, ±10 %). So what every turn of a loop would work out alike stands before it, a random number is asked for
  inside the branch that needs it (`fire_warmth`), and where most points pass (`ground_patch`, `biome_tint`, the glints of
  snow) the calls stay written out. Counted by the bench too (`dyn/`: each program is made to paint how many instructions it
  ran at a point, whole, by function or by line). Count a scene of every weather: in fog alone a text ran 10 % more when all
  the others were down.
- A shader rewritten for that is seen drawn on a phone before it goes into the game. The ground's shorter text (#1794) was
  built on the owner's phone without a fault and drew the right picture on a PC, in Chrome and by Android's renderer here,
  yet in that phone's browser v0.6.1800 showed the grey background where the land should be, and the older text had to come
  back the same night (#1818). A page that draws a frame of the game's land there with any number of texts tells a right one
  from a wrong one in a minute (`replay/` of the same bench: the frame's draws, buffers, pictures and uniform values, taken
  out of the browser build).
- What an `if` asks for late in a big shader is held as a number and asked anew there (`snow`, `floods` and `anew` in
  `world.gdshader`), not as a yes or no found out before the loops. The driver of the Adreno 840 loses such a `bool`: found
  out before the loops over the marks, the borders and the edges, it was another by the time it was asked for. One text laid
  the bluish outline snow has at its foot over the whole land (that was the grey of v0.6.1800), another painted the stones
  and stalks that lie on snow like the snow, a third left out the puddles (of the points where water stands one in seventeen
  entered the branch). Which of them comes depends on how the loops and the branches are laid: a loop, a branch or one more
  number held far from the place turned one into another, while 106 harmless edits, the registers and the instructions had no
  say in it. The number alone does not help, the compiler makes the yes or no of it again: `anew` adds a nought to it that
  the compiler cannot know. All 38 texts that asked for the snow and the puddles so were right on that phone, 30 of them with
  loops and branches put in at random. A PC, Chrome on one and Mesa's driver for the same chips draw every one of the wrong
  texts right, so nothing here warns of it: `shader_pairs_test` only holds the questions that are known to be lost.
- A loop is written out turn by turn by that driver, so what its turns read at once is held at once: a local table of
  `vec4`s took the ground from 44.6 registers to 52.6 of 48, the same numbers packed four to an `int` (`BORDERS` in
  `border_way`, `PATCHES` in `wear_mark`, taken out by `bytes_of`) to 46.
- Two texts of one shader that should draw the same may still differ in a handful of points: a hash blows up the last
  digit, and the compiler works out a constant argument more exactly than the card does, so a pebble or a glint is
  another. To tell that from a real change compare them inside one frozen frame with the number the hashes multiply by
  made unknown to the compiler in both (`0.1031 + min(game_time, 0.0)`): every point is the same then, or something
  has changed.
- The engine gives each lit program the curves of all its tonemappers, twice. The game's is the linear one, which gives a
  colour back as it is, so the page takes `#define APPLY_TONEMAPPING` out of the text (6 % of these programs' build time,
  2026-12-25). Whoever sets `Environment.tonemap_mode` puts it back (`TONEMAPPED` in `tools/web_programs.js`; `view_test` checks).
- A new kind of light or a material shown only later goes into `shader_warmup.gd`, or its first draw
  compiles shaders mid-game (100 ms+ on a phone).
- The material atlas holds 63 materials and barks together (`PixelTextures.MOST_MATERIALS`,
  `material_bits[63]` in `world.gdshader`): the mesh packs the material in 6 bits, the sides' tile as
  flag bit 1, the underside's by a face looking down (`MeshFaces.pack`); 58 are used (49 materials and
  9 barks, 2026-12-23). One drawn as models of voxels (`models`: druses) takes none: such are numbered after the
  others (`Mat.TILED`), where the atlas has the barks, so nothing but `ModelCells` may draw one (its colour on the
  map and in a cube of it is `PixelTextures.tint`).
- Models of voxels that shine by themselves (`GEM_GLOW`) ran to white by a lamp and in the moon's light, their own light
  on top of what fell on them, their facets gone: such a voxel takes only `GEM_LIT` of the light on it.
- Headless runs never compile shaders: a shader error (a varying named like a uniform or a local)
  shows only in a real render. `tests/run_all.sh shaders_android shaders_gl` (`tools/shader_check.gd`, in CI too) draws
  every shader once on Android's renderer and on the browser's and the PC's, about a minute together. A shader
  made in a script (a copy of a file with other code, as the trees' `TUBES`) is added to its list (`_made`).
- A parameter or a local of an include's function must not be called like a uniform of a shader that includes it.
  Godot looks a name up among the shader's uniforms first and on Android (Vulkan) writes the uniform in its place;
  its parser refuses the name only where the uniform is declared first, which an include at the top never sees, and
  the browser and the PC (Compatibility) draw it right. With other types the shader does not compile there and
  nothing of it is drawn: `layer_keeps(…, bool light)` against `particle.gdshader`'s `uniform float light` left the
  APK without sparks, smoke, rain and every other particle (v0.6.1643 to v0.6.1652). With the same type it is drawn
  with the uniform's value and no error says so: `veil(…, float fade)` took `sprite.gdshader`'s `fade`, so on
  Android the figure of a player gone from the game, which only thins out, went dark as well. `tools/lint.py`
  (`shader_name_clashes`) finds both kinds in the functions a shader calls.
- No branch inside a texture call. `texelFetch(atlas, at + ivec2(half ? size - 1 - q.x : q.x, q.y), 0)`: for Android
  (Vulkan) the compiler takes the texture before the branch and reads it after, which the rules of its programs
  (SPIR-V) forbid, so a phone's driver may draw anything, and neither Godot nor Mesa says a word. The same with an `&&`
  or an `||`; a choice between two names or numbers (`half ? a : b`) needs no branch. Work the place out in a line of
  its own before the call. `tools/lint.py` (`shader_branches`) finds it, and `shaders_android` looks over the programs of
  every shader by Vulkan's own rules (`spirv-val`).
- On the Adreno 8xx a picture is read by another's settings. With Qualcomm's driver (Vulkan, seen on an Adreno 840) some
  groups of 64 or 128 points, which the chip draws at a time, read a picture through the wrong sampler, others each frame:
  the picture is the right one, its filter, its repeat and its comparing are another's. It strikes long shaders most, so in a
  view standing still the land and the chests (`world.gdshader`) flickered in blocks, in two ways one after the other:
  - A shadow map is asked by a sampler that compares (`sampler2DShadow`, the engine's own way). Through one that does not the
    answer is 0, "in shadow" (v0.6.1716 to v0.6.1748). `tools/android_patch.py` changes the engine's text in the APK
    ([../android.md](../android.md)) to four plain reads the shader compares itself; a shader of ours that reads a depth map
    there does it so too. In % of the picture's points that changed on the phone: 64 as the engine asks, 3 so.
  - A picture that repeats is asked by a sampler that does. Through one that does not every place beyond the picture is its
    corner: of `cloud_noise` that is 0.55, so blocks of sunny ground lost their patches and lay in a cloud's shade, and as many
    points flickered under a half clouded sky as before (v0.6.1761). Those 3 % were this under a clear one. So such a picture
    is read by its texels, wrapped by hand: `texelFetch` asks no sampler. `tools/lint.py` lets no `repeat_enable` in.

  No picture made here shows it by itself. To see what such a block looks like, and that a shader does not mind, let the
  engine read everything by one sampler: lay `#define SAMPLER_LINEAR_REPEAT SAMPLER_NEAREST_CLAMP` and the like, spaces after
  them to the same length, over the `SAMPLER_…` declarations in the scene shader's text of a copy of Godot (as `android_patch.py`
  does with its own), and take the same shot by both. No cure: fewer registers held (#1738), whole precision, one sun instead
  of two, the land and the things in programs of their own, no arrays, no `discard`, no stencil. Others met it on the
  Adreno 8xx too, and with Mesa's driver for the chip it is gone.
- What is held beyond the registers goes through the phone's memory, which is slow, so the longest shaders are to hold
  little. What keeps them there: work a value out where it is used, not at the top of `fragment()`; no
  local array read by a changing index (all of it is held: a function of the index instead, `edge_distance`); call a big
  function in one place, not in both sides of a branch (`ground_marks`, `crack_mark`); what lies over a texel first, down to
  one colour, and only then the texel itself with all that goes on it (`ground_marks` and `ore_over` before `tile_texel`: the
  marks of #1732 took 61 registers after it, 43 before it), and one loop over the sizes rather than a call for each. A loop
  that gathers several numbers for later holds them all till then (four random ones in `wear_mark`: 3 registers), and so is
  held all that is found out before the longest work and asked for after it only. A text that builds faster and runs fewer
  instructions a point may still hold more, so count it before the merge, 8 seconds a shader by Mesa's compiler for the
  Adreno (`cloeverden-builds/performance/shader-registers/` of the library); `where.sh` there names the place that holds
  the most.
- To see the game as Android draws it, without a phone, on Mesa's software Vulkan (`apt-get install
  mesa-vulkan-drivers`): `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path .
  --rendering-method mobile --rendering-driver vulkan --script res://tools/shot.gd -- …`. Not the phone's own driver:
  what only an Adreno does wrong it does not show.
- Varyings are few on phone GPUs: Godot's Mobile renderer (Android) starts a shader's varyings at slot 14
  and refuses a shader past the GPU's limit, 28 on an Adreno 840 (`Too many varyings used in shader`, in the
  log only). Each varying is a slot (a float as a vec4), light()'s fragment-to-light ones too. `water.gdshader`
  with 16 compiled on the desktop and in the browser but drew the water plain grey on Android (#752; fixed by
  packing it into `swash`); the pictured trees' shader with the felling's 16 drew no tree there (v0.5.912 to
  v0.5.919), then its falling trees' copy no falling tree (to v0.5.929; packed into `fall_tile`). `tools/lint.py` holds
  every 3D shader to `MAX_VARYINGS` (14), all its `#ifdef` variants counted together. Pack a new value into an
  existing varying of the same interpolation instead of adding one: `water` and `grass` share vec4s named by
  `#define`s (`water_here`, `water_face`, `water_sky`; `fog_gust`, `plant_here`; 8 and 9 slots since REND-106).
  A vertex-written varying cannot share a vec4 with a fragment-to-light one.
- Godot 4.5.1's Mobile renderer (Android) writes the first shadow pass of a frame into the scene uniform buffer
  its main pass then writes again and reads (index 0; 4.6 gives every pass its own). On an Adreno 840 (Vulkan) single
  frames came out wrong while the camera turned, walls drawn through the roofs over them and no cut dither, only
  when the sun's pass drew casters (2026-12-02; not with an empty pass, nor on desktop GL or lavapipe). Sky's decoy
  (`Sky._decoy`, #1094) is a shadowed directional light that casts and lights nothing, joined to the world before
  the sun (directional lights are listed in the order they joined it), so its empty pass takes that buffer; the two
  share the shadow map side by side, drawn twice as wide. The warm-up's hidden view (`ShaderWarmup`) has a decoy too:
  the Mobile renderer picks its shaders by the number of directional lights (none, one, more). An omni light's cube
  shadow still starts its own pass at index 0. Ruled out on the way: frames overlapping (a GPU wait each frame), the sun's aim, the culling boxes, the
  shaders' stencil marks, a 32-bit or larger map, the soft filter, 2x MSAA, separate opaque and transparent passes
  (flickered most), the player's silhouette. The atlas's layout shows with `Viewport.debug_draw =
  DEBUG_DRAW_DIRECTIONAL_SHADOW_ATLAS` (the first light's map on the left).
- The sun's map covers the camera's whole box, not the screen (Godot 4.5.1 `renderer_scene_cull.cpp`,
  `_light_instance_setup_directional_shadow`): its side is the box's diagonal and the casters kept are those inside
  the box's outline seen from the sun; `directional_shadow_max_distance` does nothing for an orthographic camera.
  The camera looks straight down from `CAMERA_HEIGHT` 48 with near 1 and far 58 (the shear makes the 3/4 view), so the
  box is 57 units deep for a screen of about 11 × 24 units on a phone. Fitting near and far to the heights on the
  screen (optimization row 14, 2026-12-13, benchmark cases of #1303, removed by the PR that closed the row) cut the
  shadow pass's primitives by 16 % in a forest and 37 % on a meadow (llvmpipe, phone screen), but the map gets about
  twice as fine (llvmpipe's forest frame 292 → 408 ms at 2048: more texels filled). On the devices it gave nothing:
  phone browser 13.8 → 13.9 ms (−8 % primitives), PC GPU 8.0 → 7.9 ms; the ground casting no sun shadow at all
  13.8 → 14.1 ms and 8.0 → 7.7 ms, so a lighter ground caster is not worth it either. Row 14 closed without a change.
  A fitted depth would also need `directional_shadow_fade_start` 1 (the low ground lost its shadow at 0.8).
- Godot's Mobile renderer (Android) lights a mesh by at most 8 point lights (`MAX_RDL_CULL`): the first 8 of those
  that reach its box and its layers, in no order; the rest are left out, with no error. A light of no energy that is
  visible counts too. The player's box reaches far (its cull margin), so by a campfire near glowing mushrooms and
  crystals the sprite took eight glows and not the fire and stood dark (2026-12-07), while GL Compatibility (32 by
  `limits/opengl/max_lights_per_object`) lit it. Hide lights of no energy, and keep the point lights near the view
  at 8 or fewer (`PixelView.MOBILE_LIGHTS`, `Effects.warm_lights`). Repro: lavapipe Mobile and a shot by a fire
  with glows near; list the visible OmniLight3D nodes, and paint a colour per light in `light()` to see which reach.
- Samplers are few in the browser: every sampler a shader declares (its includes' too, used or
  not) takes a texture unit from 0, and the Compatibility renderer keeps the top ones for its own
  (`texunit:-3` in Godot's scene.glsl is the sun's shadow atlas). WebGL has 16 units, so
  `grass.gdshader` with a 14th sampler (`trample_map`, #754) shared unit 13 with the shadow atlas and
  the browser drew no grass at all, while the desktop (32 units) and Android (Vulkan) were fine.
  `tools/lint.py` holds every shader to `MAX_SAMPLERS` (13); declare a sampler only one shader reads
  in that shader, not in `common.gdshaderinc`, and one a few
  read in an include of its own after `common`: `ground.gdshaderinc` (`heat_map`, `biome_map`,
  `print_map`), `lamp_shadows.gdshaderinc` (`light_blocks`), `layers.gdshaderinc`
  (`solid_map`) (REND-7, 2026-12-11: `common` holds 4, `world` is at 11, `grass` at 12). Two tables of numbers may share one
  `sampler2DArray` (`land_layers`: the ground's outlines and, in its last layers, the biomes' tints).
- A question to WebGL in a frame's way stops the page till the browser's graphics process has done every call sent
  before it: `getParameter` of what Chrome does not keep on the page's side (the scissor, blending, the masks;
  `isEnabled` it does keep), `checkFramebufferStatus`, `readPixels`, `getBufferSubData`. The engine's own page asked one
  at the end of every frame, before it copied the engine's picture to the canvas; since 2026-12-23 the engine draws to
  the canvas itself (`tools/web_patch.py` `OWN_PICTURE`) and a frame asks nothing, 13 % shorter in headless Chrome. To
  look for another: Chrome's trace with the category `gpu`, `CommandBufferHelper::Finish` inside `FireAnimationFrame`.
- A sprite's sun shadow cast by a card that stands off the drawn one shades the picture itself: grazed by the
  light, points of it a little nearer the light lay a dither over the far half (a wide picture lit from behind
  over its face). Move such a card only along the light (that keeps its shadow on the ground) and below the
  picture: `sprite.gdshader` `lay_flat` lays the card turned by `side_spread` a pixel over the foot. The rows
  once leaned along `view_up` (`lean_shadow`, removed 2026-11-26) lifted the feet's shadow to the shoulders with
  the camera turned east or west. Things drawn as pictures (`Props._add_sprite`, the snowman) set
  `sun_shadow_free`.
- To move where a picture takes the sun's shadow, move `VERTEX` in the vertex and draw it by `POSITION`:
  Compatibility works the shadow's coordinates out in the vertex stage, so `LIGHT_VERTEX` cannot move them
  (and its scene shader of 4.5.1 has no `light_vertex` at all). The lamps light the moved `VERTEX` too
  (their rings by `light_xz`, set before the move): a bush's leaves in `tree_volume.gdshader` (as the pictured
  trees' crown lean, `CROWN_LEAN`, did) move only by day, and slide back along the light to the point's own depth,
  so nothing that stood behind it in the light starts shading it.
- Don't make textures in play where a same-size picture can be drawn into the one there: `ImageTexture.update`
  draws over it, while `create_from_image` and `set_image` make a new one (glGenTextures), which a PC's GL driver
  can hold the frame for while the GPU is busy (each change of the hands made the bag's figure one: ~40 ms of
  «engine scripts» on a GTX 1650, 2026-12-13; `SpriteSheet.show` updates in place). The cloud never shows such
  waits (llvmpipe has no frames queued); an apitrace of a container run (`apt-get install apitrace`, then
  `xvfb-run apitrace trace --api gl godot --rendering-driver opengl3 …`, `apitrace dump --grep=…`) lists the GL
  objects a frame makes.
- A picture that holds data, not colours, is imported with `process/fix_alpha_border` on (every `.import`, not
  committed): in an RGBA8 picture each texel under alpha 20 gets the colour of the nearest texel with more
  within 4 px, and an exported game reads the import (`Content.picture`, `Pictures.imported`). The
  trees' old frames lost their bark steps by the leaves so (#881-#888; their codes under 128 were stored 64
  higher, `frame_code`, until the pictures were removed). Keep a data texel's alpha 20 or more, or use LA8, which the import leaves alone.
