# Streamer and mesher

Part of [Chunks on screen](../chunks.md). The queue and budgets of chunk building, the chunk's mesh.

- The streamer is a chain of parts (each calls only itself and the parts before it; callers preload
  `chunk_streamer.gd`): `streamer_order.gd` (constants, the shared state, which chunks are wanted and in what
  order: `reach`, `wanted`, `next_chunk`, `_build_score`, `_check_lag`) ← `streamer_nodes.gd` (a chunk's nodes,
  `_apply_*`, culling boxes, the edge haze, the map's paint queue) ← `streamer_jobs.gd` (`run_jobs` and its
  budgets, the stash, `kept`, unloading) ← `streamer_edits.gd` (`on_cell_changed`, `set_holes`, `regrow_cell`,
  `remesh_chunk`) ← `streamer_cut.gd` (the level cut, the build mode's floors, layers, caps) ←
  `chunk_streamer.gd` (`prepare`, `build_near`).
- `src/client/world/chunk_job.gd` — one chunk being built (`ChunkStreamer.job`, the one set aside `stashed`,
  null for none): its key, why (`edit`, `keep`, `ground`), its mesh and plant jobs, `part` (`BUILD`,
  `PLANTS_ONLY`, then the finishing parts), the kept jobs an edit patches (`old_mesh`, `old_plants`) and the
  budget it had when set aside. The chunk being streamed is `has_target` with `target` (it may wait for the
  session, or start over after an edit drops its job); while a job is built, `has_target` holds exactly when
  it is neither an edit nor built to keep. `tests/unit/world/chunk_job_test.gd` drives `run_jobs` over a small
  world with a stand-in for Main (edit during a stream, unload during a job, lag then plants) and checks that
  invariant at every step.
- `src/client/world/chunk_workers.gd` — **worker threads** (optimization row 12a, WORLD-1A): on a PC and in the
  Android app (`ChunkWorkers.available()`: `TableLock.threads`, which everything working in threads asks: the engine
  has them, not the browser's build, two cores or more, and no `--no-threads` after `--`, the switch that plays the
  browser's way on a computer: `frame_test`'s run `frame_browser`) the
  columns of every chunk streamed in, built to keep or building its plants (never an edit's: those stay in steps on
  the main thread, on the real world, with the edit budget) are built by tasks of the engine's `WorkerThreadPool`,
  at most `SLOTS` (2) at once: a chunk's mesh and its plants side by side (`ChunkStreamer._build_away`; a chunk new
  on screen needs only its mesh to show its ground, its plants' task is not started while the screen lags). The main
  thread starts the job as before (`ChunkMesher.start`, `Foliage.start`), swaps the job's world for a copy of the
  chunk and the eight round it (`WorldData.snapshot`: cells, shapes, column masks, trees, forms, turf, beds, cracks,
  the columns of low grass, and the biomes of a ring more; ~0.25 ms on a PC, the arrays copied only when one side writes), and the task builds
  every column (`BATCH` 8 between two looks at the lock); the frame only asks whether it ended, takes the job back
  with the real world (`take`, before `finish_part`, `keep` or `patch`, which read `job.w`) and finishes it as before
  (meshes and nodes are made on the main thread only). The frame's budgets then go to the session's generation and
  the finishing parts. An edit in the chunk, the chunk freed or a jump drops the job as before (`_drop_job` →
  `ChunkWorkers.drop`: the task ends at its next columns, its result is never taken); the streamer waits for its
  tasks when it goes with its scene. `ChunkStreamer.threads` off (the browser, `chunk_job_test`'s counted steps, the
  benchmark's cases «without worker threads») is the stepped path below, unchanged; both give the same buffers
  (`chunk_job_test` `_test_threads`; 144 chunks of 3 worlds built both ways while the main thread kept changing the
  world, to the bit). **What a worker may touch** (`src/shared/content/table_lock.gd`): its job and its copy of the
  world are its own; the content tables (`Mat`, `Trees`, `Plants`, `Biomes`, the barks' numbers, `Grass`'s rules)
  are read between `TableLock.enter` and `leave`, and whoever replaces them on the main thread does it between
  `begin_change` and `end_change` (`Mods._refresh_registries`, `Caches.forget_materials`, `Main._build_materials`;
  the jobs begun before are started anew) or keeps the workers waiting (`pause`/`resume`: `LandMap` swaps the biomes
  for its rows each frame; the generator's worker, `WorldGen.Away`, waits with them at its slot `GEN_SLOT`); the caches filled as they are asked (`Growth._probes`, `Grass.fairy_ring`, the groups of
  the mods' plants) are under `TableLock.memo` on every thread; the tables made on first use are made on the main
  thread before a task starts (`ChunkWorkers.warm`); the cells drawn as holes are taken into the job at its start
  (`Job.holes`). New code reached from `ChunkMesher.step` or `Foliage.step` must keep to this: no static written, no
  cache filled on the way, nothing of the real world read.
- `src/client/world/chunk_streamer.gd` — the queue and the budgets: first those near the spawn (before the
  game: within `NEAR_CHUNKS` 3, on a phone only those of them on its screen with `SEEN_MARGIN`, `_is_near`, ~24
  instead of 49, as the screen shows them at the moment (`near_left`: it may turn while the world loads; the strip goes by
  `near_progress`, their stages and meshes), then the paints they queued, their trees in 3D among them, `build_near`; optimization row 25,
  WORLD-9A), then within `reach()` by the screen (no less than `LOAD_RANGE` = `Session.ZONE`, 5 chunks, on a phone
  (`phone`, `CameraRig.turns`) `PHONE_REACH` 4, the session still making and playing its zone of 5, WORLD-7A; a window
  wider than a phone's — farther, `Session.reach_for` from half the screen, up to `Session.ZONE_MOST` 10; the
  caps above the slice — by as much) in the order of `_build_score` (user 2026-11-15: from the player outwards,
  along the way first): the chunks the player's way has on the screen (`_screen_half`, the camera's; with `SEEN_MARGIN` 4
  round it, a crown's reach) within `LOOK_AHEAD` (1.5 s) of it, then those it brings there later (`COMING`), in both the
  sooner the earlier (`_seen_after`: how many world units before some of the chunk's square is there, however the camera
  is turned) and the ones beside the player's row as if `AHEAD_OF_SIDES` (4) later for each row, so where the building
  cannot keep up the hole is at the screen's side and not ahead (with all of the screen before what comes onto it a slow
  phone built the screen's far sides while the player walked onto land not built yet, 2026-12-25); then the rest
  (`OFF_SCREEN`); on the screen and in the rest by
  `_way_score`, from the middle of the player's chunk: the row of chunks along the player's way (`way`, the direction of `lead` once it is longer
  than `WAY_FROM`, taken again after a turn of about 20°, `WAY_TURN`) from the player's onwards, ahead before
  behind, then the rows beside it, one row further each time (before the player has moved — ring by ring
  round it); walking fast builds a narrow strip ahead, stopping fills in the sides nearest first. The scores are
  kept while the player stays in its chunk, the way and the screen stay, the camera turns less than about 6°
  (`SCORE_TURN`) and the player moves less than `SCORE_DRIFT`
  (`_scores_by`, `_score_of`), worked out afresh otherwise (`next_chunk`, `wanted`); picked again in the same frame (the chunk
  before not made yet), `next_chunk` takes the rest in the order it sorted them at the second pick (`_order`: each
  stage the generator makes clears `waiting`, and the chunks were gone through once for each pick, 3–8 ms of every
  other frame on a desktop after a jump into a cave, WA-034); each — when the session has made it (`WorldGen.needed` is empty; otherwise
  the chunk goes back into the queue, falls into `waiting`, and `next_chunk` takes another in the same frame
  until the generator has made something (`made`): over the network the ring at `LOAD_RANGE` never comes, and
  waiting for it held the near chunks at the sides of a narrow screen); **ground first**: a new chunk on
  screen (`ChunkJob.ground`) shows the ground and water as soon as their mesh is built (`_apply_ground`), and
  builds the grass, shrubs and crowns after (`ChunkJob.PLANTS_ONLY`) and shows them at the end (`_apply_plants`); such
  a chunk lies in `bare` to the end (if its building was interrupted — in the queue again); while the
  screen lags (below) its plants wait (`plants_wait`, with the mesh job kept for patching), the next hole gets
  its ground sooner, and they are built once the screen has its ground; **plants near the screen**: a chunk farther
  than `PLANTS_MARGIN` (2) chunks from the screen (`_plants_near`, seen from the player and from `lead`, or the
  focus) keeps its ground only, its plants and trees waiting in `parked` (in `plants_wait`, not pending) until
  the screen, the camera's turn, the player or the focus moves near (`_unpark`, run_jobs; WORLD-7B); the
  benchmark's «…as before» case builds every chunk's plants and a phone's zone of 5 (`as_before`,
  `set_as_before`). Note `_screen_score` ≤ 0 holds only within half a chunk's diagonal of the point whatever the
  screen; the new checks use `_in_view` (≤ 1: some of the chunk within the half size); **lag**: while
  there is a chunk without ground on screen (`lagging`, `_check_lag`), the building of such a chunk and the
  generation near the player take up to `lag_budget()` of the frame instead of 9 ms: `LAG_BUDGET_US` (16 ms),
  for `JUMP_SECONDS` (3 s) after a jump of more than a chunk (a teleport, a respawn) `JUMP_BUDGET_US` (30 ms) —
  the FPS on a run sags, there are fewer voids; once a chunk of the screen is made, the generation takes half
  of it, so the first ground comes before the last of the screen is made; a jump drops the chunk being built
  off the new screen (it went on a step a frame), and the maps are painted with what is left of a lagging
  frame (`paint_queue`, before: one chunk a frame held the ground back for some 240 frames after a
  teleport); and the frame goes to the screen alone: a chunk off the screen is not
  started (`_ready_on_screen`; one at a time, below, one already started is done with first), a chunk on it already
  started gets the lag budget at once, and the session
  makes only the first `WANTED_MOST` (4) pending chunks of the order it has not made (`wanted()` →
  `Session.wanted`, `wanted_only`; at other times they go first; so too in the browser behind the loading screen, till the
  chunks play starts with are built, `near_first`, those of the save with their neighbours last: by its rings the session made the whole zone first, twice as much on a
  phone; and in play there while any of the reach is not made); walking into new
  land a phone (4–5× slower than a PC here) needs about a second of building a second for the whole zone and
  has a third of it (2026-11-15), so the sides of the zone wait until the player stops; **the fog at the edge** (the setting «Fog at the edge», key `edge_mist`,
  on by default, `set_haze`; user 2026-11-16, before a haze of the sky's colour): `edge_haze.gd` covers the
  chunks on screen without ground with a dense white fog (towards the background at night, `NIGHT_KEEP`), its rim torn by
  noise, with no clouds; it lies along the camera's rays that end on a chunk not built (user 2026-11-16): one quad on the
  plane of the ground (`plane_y`: the land round about, `land_height`, the mean of the ground at the middles of the 5×5 chunks round
  the player, looked over again in another chunk and every `LAND_AGAIN_MS` 250, eased over `GROUND_EASE` 1 s; at the sea's
  top the fog of far chunks hid the land built near; its 25 heights every frame were a tenth of an idle frame) drawn over
  everything, so a jump does not move it; the shader (`shaders/edge_fog.gdshader`) keeps it whole over a missing chunk's square and `DENSE`
  (0.5) past it, thinning over `REACH` (3, squared) only into the built chunks beside, from a corner round (the 3×3 chunks round each pixel,
  by distance to their squares; the noise only scales fog that is there, so none shows where there is none); a missing chunk's fog is whole at once, a built one's dissolves over `DISSOLVE` (1.2 s),
  melting by dithering
  (`bayer4`); how much fog each chunk has (`amounts`) is a texel of a `GRID`² (32) texture round the player, written only
  while something changes; the quad covers the chunks with fog and one round them, made again only when that rect or the
  plane changes; its shader is built ahead (`haze_material`, ShaderWarmup); the chunks are not even looked over while
  `nodes_changes` (the changes of `chunk_nodes`), the screen and the plane they were looked over on stay and the screen's
  middle (the camera's) moved less than `LOOK_AGAIN` 0.5 (keyed by the quad's plane they were looked over every frame
  with no fog, as there was no quad; 2026-12-02); edits are built first (a new edit in a chunk that is already being
  rebuilt for an edit does not start it anew: the building goes to the end, the chunk stands in the queue once
  more — otherwise with frequent digging on a phone the relief was not updated); an edit does not wait for a
  chunk that is being built by the stream (or for the sake of `kept`): it is put aside (`stashed`) and
  continues from the same place when the edits are built; while edits wait, the frame gives them the whole
  budget of edits (`job_budget`), and the generation of far chunks — one step (`gen_budgets`) — otherwise at a
  new place a felled tree stood for seconds while a far chunk was being finished and the world made; **a
  partial rebuild**: each chunk within `KEEP_CHUNKS` (`LOAD_RANGE`) of the player keeps the finished jobs of
  the mesh and plants (`kept`, about 0.25 MB per chunk, up to ~40 MB in all; the far ones are forgotten when
  the player leaves; the chunks within `REFILL_CHUNKS` (1) that have none — built while the player was far —
  are rebuilt in idle, `keep_queue`, within the stream's budget and yielding to edits; before them, when a rare
  phenomenon begins or ends, the chunks with its biomes get their plants alone built anew on the ground that stands,
  `grow_again` → `regrow`, `ChunkJob.again`, the nearest first); an edit in such a
  chunk builds only the columns around the changed cells (`dirty_rects`; by how much around —
  `ChunkMesher.reach`: 3 at the ground, 1 for cells in the air and of a crown, `WoodShade.REACH` (3) for those of a
  tree's column, whose trunk shades the ground round it, but `Grass.WOODS_EDGE` where a column lost its last leaf or got
  its first: the plants of the woods follow the crowns, also in the chunk beside; `ChunkMesher.around` adds the ground
  shaded by a log or a fallen trunk lying from that column, now or as the kept job knew it, `Job.lying`) and
  glues them into the saved (`ChunkMesher.patch`, then a step later `Foliage.patch` — the plants also build
  the trunks of trees whose crown can reach the plot, `Foliage.part_columns`; only where a block was put in
  place of what may have been water, `wet_rects`, `WET_REACH` (3) more round it, for the plants growing
  `near_water`: optimization row 10, a dig's plants 169 → 49 columns, ~9 → ~6.5 ms a dig on a PC; benchmark
  cases `dig 10 tops` and `dig 10 tops, old way` in the «World» run, `plants_all_round`), the shadows of the chunk's
  trees are counted anew; `remesh_chunk` builds the chunk whole. The result equals a full rebuild buffer to
  buffer (`mesher_test` `_test_patch`); farther than `reach() + UNLOAD_EXTRA` (3) the meshes are freed (the
  cells farther than `Session.drop()` are forgotten by the session). The session's generation goes before the
  client's frame within the budgets given by `gen_budgets()` (loading and pause — `load_budget`: loading (`_load_time`),
  14 ms or as long as the rest of the frame took, up to `LOAD_MAX_US`, in the browser, whose one thread makes the world,
  `LOAD_SHARE` (4) times that up to `LOAD_LONG_US`: with 14 ms of frames of 25 a phone took 17 s over 10 s of work,
  2026-12-23; under the pause of a game being played `PAUSE_BUDGET_US`, 8 ms
  whatever came before, else the frame after a window was made takes as long once more, 0.3–0.9 s in a phone's browser,
  2026-12-23, `frame_test` `_run_paused`, and in the browser nothing while the menu is in use or something moves in it,
  `yields`, `Main._menu_first`; otherwise `EDIT_BUDGET_US` near the player and `stream_budget()` farther), and
  `run_jobs(spent)` subtracts what was spent from its budget (the frame's total price is the same) and counts it in
  `budget_us`. **What the screen waits for has the frame** (2026-12-25): a chunk is built at `EDIT_BUDGET_US` when it is
  due on the screen within `LOOK_AHEAD` (1.5 s) of the player's way (`_due`: `SOON`; the way is `lead`, `_track_motion`,
  no further than `LEAD_MOST`), else at `stream_budget()`, and one begun goes on by how soon it is due now, or the first
  of those that wait behind it (`_due_waiting`). In the browser, whose one thread makes the world, builds it and draws,
  `gen_budgets` gives the session as much only for what is due soon (`wanted_due`), and to the chunks the way never shows
  (`ASIDE`) `ASIDE_BUDGET_US` (1 ms) a frame of a walk; the land of the whole reach comes before the meshes nobody waits
  for yet, as the small map shows it. Until then the session had the whole near budget of every frame of a walk for the
  chunks round the player, most of them past a phone's narrow screen. **One chunk at a time there** (`_one_by_one`): the
  first of the order is made with the whole budget of the frame, `run_jobs` begins no lesser one meanwhile, then it is
  built with it while the session takes a step a frame (`made_first`), and the same with `lag_budget()` where the screen
  has a hole. Side by side the making of the next chunks left the one being built a step a frame, and one left behind the
  player held up the ground beside it for seconds on a phone twice as slow as the owner's. A client over a socket, which
  asks its session for no chunks, restores what came beside the building, as before. With the trees, the plants and the
  meshes made cheaper the same day a walk at a phone's pace went from 51 to 59 frames a second northwards and from 43 to
  45 sideways, where three frames of four had a chunk without ground at the edge of the screen and none has now (a model
  of the owner's phone in its browser, 0.6.1767); on one twice as slow the land straight ahead of the player, which
  lacked in 28–44 % of the frames, is there in all of them. The far chunks'
  budget `stream_budget()` is `StreamSlack.BASE_US` (3 ms) headless; elsewhere `slack`
  (`stream_slack.gd`) raises it up to `MOST_US` (12 ms; on a phone or a tablet `PHONE_MOST_US` 8 ms, keeping
  `PHONE_KEEP_SHARE` 35 % of the frame free: a slow phone's frame is mostly the CPU waiting on the GPU,
  optimization row 12) while the frame waits for something else (the GPU, the
  screen's refresh, a frame-rate limit): `Main._note_slack` tells it each frame's time and the CPU's part of it
  (the game's code, the engine, the input and frame end of the web, the viewports' measured render time on the
  CPU, the warm-up's view while it lives); it grows by a tenth of the room beyond a quarter of the frame (at
  least 2 ms; at most 0.4 ms a frame) only while the making and building use all of it (`full`), and shrinks by
  a fifth of what it grew a frame when the room is gone or the frame grew 15 % (+1 ms) past the frame at the
  base budget (`base_ms`), by half on a freeze. With it raised, a far or near chunk's finishing parts go on
  in a frame while the longest part of late fits (`_fits_part`), not one a frame. A PC whose frame waited
  ~15 ms for the GPU built its far ring ~100 s after the world was ready (2026-12-11); a headless run capped at
  40 fps built it in 10 s instead of 40, its frames unchanged. The benchmark times the far ring built again
  both ways and walks through new land both ways (group «World building»); while loading or paused
  the jobs get `load_budget` with no job started yet too (else the map's painting, a chunk a frame first, left no
  chunk started behind the menu until the maps were painted); while `hold` is set
  (the benchmark times a case, `src/client/ui/bench/benchmark.gd`) both give nothing: no chunk is made (`gen_budgets` below
  zero: with zero the session took a step a frame at the rings ahead of the player, 2026-12-25), built, painted on
  the map or let go of, `left_to_build()` tells how many chunks within reach are not built yet and
  `drop_beyond_reach()` lets go of a chunk being built past it (behind the menu the reach is farther), which would
  come in a step a case; `steady` (set for the whole run) keeps a pause from building past the reach of play
  and has it build and paint (`paint_queue`: the maps, the trees in 3D) while the loading budget lasts, not one a frame (at
  3 frames a second the cloud's forest base was timed with 474 paints waiting, 2026-12-13);
  `build_chunk` /
  `build_around` call `session.make_chunk` whole (`_whole`: the maps are painted at once; `build_around`
  first sends the server the body — `mirror.send_input`, so that the session makes and forgets around the new
  place — and lets go of the job under way: an edit's chunk goes back into `dirty_chunks`); the signal `WorldGen.made` → `_on_generated` (the roof map and the minimap); `take_work()` gives its
  «meshes» together with the kinds of the session's work; the slice of levels (`update_cut`, `_hiding_level`;
  under a roof, in a ravine and behind a hill the layers are turned on instead of the slice, how they look is
  decided by the shaders, see rendering.md), the caps (`update_caps`, the level — `cap_level`), `solid`
  (`solid_map.gd`, the map of solid cells for the slice of rock in layers), `refit_boxes` for the camera's
  turn and tilt (a chunk's 3D trees' box grown by `TreeVolumes.CARD_ROOM`, their shadows' sunk under it; it also
  refits the props and the blueprint's ghost things through `boxes_refit`; at the end of a turn `refit_boxes(true)`
  only queues the chunks, whose boxes held every view on the way, and `tighten_boxes` (from `update_caps`) narrows
  them nearest first within `TIGHTEN_BUDGET_US`; a refit shears each node's box kept since it got its mesh, `_bases`,
  `_refit_box`, and the camera writes the turn to the settings' file `CameraRig.SAVE_DELAY_MS` after it, REND-104), `on_cell_changed` /
  `remesh_chunk`; `set_holes` draws cells as air though they are solid (`ChunkMesher.holes`, copied into each job's
  cells with the faces round them made candidates, `_open_holes`, `_hole_cands`): the openings the doors and windows
  of the blueprint, or one held up, will cut into a wall, shown cut in the build mode (`PlanThings._show_holes`,
  2026-11-26); only the view, the world and picking keep the blocks; the columns round a cell that changed are
  built again (`_remesh_around`, as an edit); a chunk much of which changed at once (`WorldActions.chunk_changed`: a wood blown
  down, [phenomena.md](../phenomena.md) «A stone from the sky») is built and painted once whole (`on_chunk_changed`), its trees
  falling before that (`fell_trees`).
- `src/client/world/chunk_mesher.gd` — the chunk's mesh by column: cells, cut corners (a top drawn in
  quarters, `MeshFaces.quarter_kind`; the half of a side by a cut corner is gone, a curved wall instead; at a
  step of a diagonal cliff the side's other half, inside the ground between the cell and a corner fill of the open
  cell beside (`_filled_halves`), is drawn with that wall's normal and tile: its end stands 2 EPS out past the walls,
  which stand EPS inside the ground, and drawn as a side it blinked as a line down the cliff in camera turns), caps
  (`build_cap`; none over a sloping top; the caps lie `CAP_SINK` below the cells' top, otherwise their
  edge shows through the neighbouring slope as a black diagonal gap); the contact shadow of each face
  (`docs/systems/rendering/rules.md`), looked up only where the columns' masks say that something rises beside the cell
  (`Job.open_cols`, `whole_cols`: `_risen`, `_wall_beside`), by the shapes as that shadow sees them (`Job.lean`, the job's
  own copy of `sh`); it calls the parts that inherit
  `mesh_faces.gd` (the tables of faces, packed words, drawing primitives): `slope_mesher.gd` (the curved
  slopes, see `docs/systems/world-data.md`; the grids of their patches and their surfaces, a cut one's ~160 µs on a
  PC, are made once per job at the same patch and cuts (`grids`, its `&"surfaces"` as `Slopes.Surface` made at the
  origin) and copied to each cell in its own material, neighbours and contact shadow (`MeshBuffers.append_as`;
  optimization rows 10 and 11, WORLD-5A/C), and where one thread builds both the chunk's plants stand on the same patches
  (`ChunkMesher.Job.patches` → `Foliage.Job.patches`); `patch_grid` for the water over a shore; an outer corner's level part on the diagonal under water in the bed's material on its own copies of the grid's points, `_surface` and `_cut_surface` split along the diagonal by `crease_flip`, and the cut corner under it in the bed's too, `level_bed_under` from `ChunkMesher`), `water_mesher.gd` (the surface, half a cell under its cell's top but up to the top in the sea's level, so the sea lies flush with the sand at its level while lakes and rivers keep a bank (`WorldData.water_top`, `MeshFaces.water_top` with `sea_level` set from the world when a job starts; the bodies, boats, fishing and wildlife take the same height), the shore (`shore_water`; where it lies, `SlopeMesher.shore_top`, is the same rule as the one a body wades and swims there by, `WorldData.water_over`: change both; water flush with the land, a lake or river at the sea's level, covers a shore's slope up to the land's top, but on an inner corner on the diagonal (see `WorldData.PATCH_DIAG`) it stops on the diagonal through the corners beside, past which the ground lies level at the surface, its squares split as the ground's are (`Slopes.crease_flip`); its foam runs along the diagonal as wide as along a straight shore's land, and round an outer corner's high corner (corner shape 3 of the foam bits, `water.gdshader`), so a shore turning from straight to diagonal keeps one line of land and foam; a slope a level up going on down under the water beside it (`deep_shore`: a bank over a river or lake) gets the water's surface over it at that water's height (`shore_water` with `deep`), so its ground under the surface is not bare and the water's line is the ground's; whose shore a sloping top is, and on which level, `SlopeMesher.shore_top` tells for both by the columns its low corners meet, not by all eight round it: ground at the water's level between a bank and its water does not make it dry (a bank on the diagonal rising a level a column has such a strip a column wide; taken for something open, it left the water's edge in teeth, the user 2026-12-23), nor does what lies open behind the crest (a dam between two pools, a fall's lip), and leaves right over the water leave it open; that water (vertex alpha `DEEP_ALPHA`) is not roofed by the bank over it in `water.gdshader` (it lay in its shadow: grey triangles along the bank); seen from behind, the bank's top hides where its ground comes up through the surface, so neither it nor the water's cells beside (`foam` drops their half edges' foam toward it) draw that foam: the job keeps a key per bank cell in `water_banks` (`bank_key`) and `bank_faces` draws after the falls, also in `patch`, strips of foam `BANK_FOAM` cells wide out over the water from the contours of the bank's ground at `BANK_LEVELS` heights (its patch's grid split as the ground's is, the patches kept by key in `bank_patches`; the far side out down the grid's normals, so the pieces of a contour join where it turns), each sunk by `water.gdshader` down the view from where its contour is drawn to the water's surface (UV2.y below 0: how high the contour lies), so the land in front hides the strips behind its image and the foam shows in one band along the water's edge as drawn from any side, with no wedges at the bank's steps; the cells a level above such a bank draw strips too (`bank_over`, asked only where the job's copy has water a level or two under the cell, `Job.wet`), their crest standing out past the bank's own from behind, but none that go down past the water to lower ground; the key holds how many levels over the water the cell lies and how murky that water is (`murk_beside`), a swamp's foam being dimmer; the water's cells beside take the bank's corner at the bottom of their level for their depth (`_ground_at`)), waterfalls: `falls` keeps a key per fall in the job's `water_falls`, `fall_faces` draws them after the plain water rows, also in `patch`, so the foam and spray lie over the pool whichever of its cells came later; each fall is a sheet of white water (streaks running down, lit by `sheet_normal`, mostly up, as the river's surface is, so it is as bright as the water it pours from: an upright sheet facing away from the sun read as grey pillars, and its water's own colour and clearness made a fall seen from the side melt into the river, the user 2026-12-19) thrown out `fall_spread` from the step, farther the higher it falls (at most the cell it lands in), a tongue over the upper water `FALL_TONGUE` cells back from the lip (`_fall_tongue`: a sheet face whose UV2.y lies over its UV2.x; streaks running to the edge, a white line along it, so the river is seen running over the edge also where the sheet is seen edge on or hidden behind the step), foam on the pool spilling `FOAM_OUT` / `FOAM_SIDE` over the open water beside with a ragged edge that tears and mends, and an upright quad of drops and dithered mist at its foot that `water.gdshader` turns to the camera like the plants; a water cell's side under the open sky is not drawn, the sheet covers it; where a step runs diagonally its lip is straight: the upper water's corners with air on three sides are cut along the diagonal, as the bed under them is, the air cells whose three neighbours round a corner are the upper water get that corner of water (`lip_cuts`, `lip_fills`, `lip_fill`; such air cells are mesh candidates), and the water falls over the diagonal in a sheet of its own (`_diag_fall`, with its foam and spray) while the falls over the sides leave out the halves the diagonal covers (`trims`); the surf: over land whose top is at the sea's level within `SWASH_REACH` cells of the sea's waterline a thin sheet follows the top (its slope's where it slopes, never under the water's surface; `swash`, vertex alpha `SWASH_ALPHA`), each point carrying its distance from the waterline from `swash_map` (a chamfer distance over the job's columns, worked out in the job's first copy steps a part a step (`Swash`, `swash_step`, `SWASH_STEPS` 4 of `PREP_STEPS`: on a beach the whole took up to 2.3 ms on a desktop, a part up to some 0.8 ms; read straight from the chunks' column masks, the waterline looked for only between the first and the last land of the rows round each row), empty where no sea is near; it goes on out over the sea's water in its top level below 0, up to `SURF_OUT` 12 cells, kept apart from the land's so they never mix, water by the land that is not the sea's left out, and that water carries how far out it lies in its vertex green over `SURF_OUT` (`surf_corners`), its plain cells drawn one by one there (`surf_top`) instead of in plain rows); `water.gdshader` brings the sea's waves in over its water and runs them on up the sand (`common.gdshaderinc`, none under ice): each comes in from `SURF_OUT` out as a white comb (`surf_crest`: far out only a lighter swell, then a line of white texels as it nears its break (so no long white line crosses a wide reef far from the shore, the user 2026-12-20), thicker and whiter as it nears, its back a little lighter, its face darker; parallel to the shore, at `SURF_SPEED` 2.5 cells a second), breaks where the water gets shallow (a big wave farther out) into a band of white water that rolls on in (none where the band runs under 4.5 texels: a thin dashed white line rolled across wide reefs; over clear shallows the comb shows only just before it breaks, the user 2026-12-20), leaving lace that dissolves before the next, and as it reaches a ragged band up to `SWASH_BASE` 2 cells the sea always covers (so the waves never meet the sea's own water in a straight line) runs on up the sand up to `SWASH_REACH` 8 cells (`surf_wave`, the same wave: its phase is the crest's) in a sheet of the shallows' colour whose front is the foam line round the water (the sea's water in its top level draws no shore foam of its own, vertex alpha `SURF_ALPHA`, `surf_here`), leaving a line and lace of foam where it reached and the sand wet as far as this wave and the three before it ran (`surf_wet`), drying from the top down over `SURF_DRY` 3 waves' time; the waves come in sets of `SURF_SET` 7, the middle ones the biggest (`surf_size`), and the rougher the sea (the global `surf_sea`: its y from the weather's wind without its gusts, its x the waves' clock, both from `Sky.update_surf`), the oftener they come (every 7.5 s on a calm sea, 4.5 s in a storm, so the closer together), the bigger they are, the farther out they break and the more white water they make; the surf also covers a cut top's whole square and the filled corners of the sea's water (`swash_fills`), and under a cliff rising a level over the sea's flush water, the ground under the cliff's cut corners (level with the water) gets the sea's water up to the wall with its foam where the sea is beside (`cut_water`) and the surf's sheet where a beach is (`swash_cuts`), so no bare triangles of ground show at each step of a diagonal cliff, and land at the sea's level slopes down into the sea like the rest of the sand: `swash_map` gives such a slope beside the sea's water (also across a corner) `SWASH_UNDER` 0, so the waterline runs through it, straight along a diagonal shore; `shore_water` leaves it out and `_swash_under` lays one flat sheet over it at the water's surface (green `SWASH_UNDER_G`), which `water.gdshader` draws as the sea behind the waterline and as the surf beyond; the fills beside such a slope get no sheet; the sea's water at its top level keeps its shore foam along walls rising out of it (only those sides' bits are kept); the plankton lights its foam on glowing nights), `trunk_mesher.gd` (the bark of trunks; a log of a tree's column is bark even with ground on up to three
  sides, as a foot against a river's bank, and the ground beside it draws its face towards it; its top log under air, as a
  stump left by felling, gets a cut top, not a block of wood; the cut's UV is cells from its middle, by which
  `world.gdshader` centres the rings of the end grain on it), `wood_shade.gd` (the contact shadow round the bark of what
  draws its own body there, see [rules](../rendering/rules.md): the job lists the trees' columns whose shadow may reach
  its own, `find`, takes `TAKES` of them a step before its columns, `take` — a standing one by its rings, a lying one by
  the stretches of its axis on the ground — into `Job.near`, a column's index -> the woods by it, and into `Job.open`, the
  job's cells with theirs as air, by which the edges of walls and tops are told; `mark` then gives the tops round them
  the codes of the nearest two, or of a lying one; such a top is a quad of its own, not part of a row, 5 % more vertices
  in the densest wood; +7–10 % of the time of a chunk's mesh there, 1–2 % where there are no trees, no longer steps),
  `form_mesher.gd` (built blocks that are not a cube — `WorldData.forms`: a bevel from below, a bevel from
  above, steps, the notch under a step of a band of stairs, a hipped roof's corner (two slopes meeting on the diagonal); a shape is described as rising to the north and turned; a face on a cell's side is not drawn
  at a covering neighbour, nor between two shapes whose sides there have one outline (`hides`: two ramps side by side;
  drawn, it shows in single dark pixels along their joint); a cube next to a shape draws a face towards it if that side
  of the shape is not whole, `covers_side`; the cells at the shapes are candidates, `_take_forms`; `Job.levels` leaves the cells of some
  levels only as neighbours, so a copy held in the build mode is meshed in two parts that meet as one,
  `src/client/view/marks/copy_ghost.gd`), and the cells of a material with
  `models` (the druses of rock crystal and of the coloured gems): `_model_cell` draws one of its voxel models in place of the cube, picked and
  turned by the cell, standing on a floor or hanging under a roof with no floor, and, the cell covering its neighbours
  as a cube does, their faces toward it; the models' merged faces in cell units, each model's kept once, and the eight
  ways they are turned as they are laid (`MeshBuffers.append_turned`) are made on the main thread by
  `src/client/view/models/model_cells.gd` into `MeshFaces.model_cells` (`Caches.forget_materials`, `forget_files`), which the
  job copies as it starts and its workers only read; such a cell is never marked built
  (its colours are its voxels'). Such materials are numbered after all others and have no tile in the atlas (`Mat.TILED`),
  so no face may name one as its neighbour (`_side_tiles`, `_tile_beside`); a druse's faces carry in UV where in the cell
  they lie (`ModelCells.ways`), for the view in layers. `world.gdshader` lets a druse shine by its own light (`GEM_LIT` of
  what falls on it, `GEM_GLOW`; `MeshFaces.GLINT_VOXEL`, `VoxelModel.glints`) and gives it rare glints (`sparkle`).

## Smooth outlines

Shores, lake beds, slopes and cliffs run along the cells but are drawn in smooth lines (the user's pick 2026-12-28; the
setting `outlines`: 0 along the cells, 1 softer, 2 smooth, the default). Only vertices move, sideways and in the vertex
shaders ([rendering/rules.md](../rendering/rules.md)); cells, shapes, bodies and the server stay as they are.

- `outline_shift.gd` (`OutlineShift`) works out a chunk's corners inside the chunk's job, in small steps after the shapes:
  the heights round the chunk are blurred, each level's line is drawn towards where the blurred land has it, at most
  0.55 of a cell. A corner under a tall cliff keeps two outlines, its foot and its top. It reads only the job's copy of
  the world, so it runs in a worker thread too.
- `ground_shift.gd` (`GroundShift`) keeps the chunks' records, lays them into the global texture `land_layers` (`flush`,
  once a frame, only what changed) and answers for the CPU: `way`, `undone`. `set_chunk` comes with the chunk's mesh
  (`_apply_lit`), so a mesh and its outlines change in one frame.
- Corners by a dug or built cell and under things set down are held at the cells; the ground round them comes back to its
  smooth line over `HOLD` cells. An edit (`again`) only ever holds more corners, never moves new ones: `patch` need not
  break other rows than it does. What is dug is told by the natural ground beside standing at the level of the hole, so a
  block taken off right beside a higher wall counts as dug.
- A corner on a chunk's edge belongs to the chunks on both sides, and their records may differ (one built while the other
  was not SHAPED yet, or before an edit there). `GroundShift._agree` draws the stillest of them for all: a corner that
  stands in one record may lie along a long row there, and moved by the other's it opened a black crack.
- A cell with a moved corner is a quad of its own; `_plain_rows` and the caps merge only cells that do not move, else a
  long row would not bend with the ground beside it and a crack would open. Hence 7–19 % more vertices and, on natural
  land with many shores, 11–18 % more of a chunk's build.
- Turned on from «along the cells», every chunk shown is built anew (`set_outlines`), as its rows were merged without
  outlines; between the other two, and off, only `shift_strength` changes.
