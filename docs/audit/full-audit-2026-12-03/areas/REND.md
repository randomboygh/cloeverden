# REND audit, 2026-12-03, commit 5e87467

Read: src/client/world/ (streamer_jobs, streamer_nodes, streamer_edits, streamer_order head, drifts, tracks, foliage finish parts, tree_volumes build/set_leaves/set_fruit), src/client/view/ (sky._update_weather, water_effects, effects*, effects_fires lamps, window_glow, ice_view, camera_rig refit), shaders/grass.gdshader vertex(), tools/lint.py limits.
Run (Godot 4.5.1 headless, other reviewers' load on the box, so numbers are noisy upwards): bench_mesh x3, bench_turn x3, profile.gd (default scenes, spikes, hitches ~18000 frames, walk/forest-walk), scratch benches in scratchpad/work-REND/ (bench_parts, bench_trees, bench_drifts, bench_lamps, bench_keep, profile2).
Limits: no GPU (xvfb software GL took 19 s for a frame), so no draw-call counts, no vertex/fragment cost, no real phone.

## Findings

### REND-101 · High · Performance
- **What:** `Drifts.build` (snowdrifts) is the largest single atom of a chunk build and is built in every season, for every built chunk and every edit of a chunk, although the drifts are drawn only when `clock.snow > 0.3`.
- **Where:** src/client/world/foliage.gd:1096-1099 (`if i == 1: out.drifts = Drifts.build(...)`), src/client/world/drifts.gd:106-163, src/client/view/sky.gd (`game.drifts_root.visible = clock.snow > 0.3`).
- **Evidence:** bench_parts, 288 chunks, finishing parts one per frame (streamer_jobs.gd:525 `_finish_part()` then break): ChunkMesher part 0 median 0.17 ms / max 1.05 ms; Foliage part 0 median 0.03 / max 0.37; **Foliage part 1 (drifts) median 1.36 ms, p90 2.5, max 5.1**. bench_drifts (separate run, 256 chunks): median 1.1-1.7 ms, p90 1.8-5.8, max 6.6-9.0 ms, 2837 mounds. A column step is ~0.05 ms, so the budget (EDIT 9 / STREAM 3 ms) cannot cut this atom. Phone x10: 14 ms median, 50-90 ms worst, in one frame, for each new chunk, in summer too.
- **Why it matters:** The streaming budget promises steps of a column; this one step is 25-100 columns and its result is invisible 3 seasons of 4. Also repeated for the chunk on every edit (a placed block, a felled tree).
- **Proposed fix:** Do not build drifts while `snow` is 0 and no snow is forecast; build lazily as a paint-queue item (nearest first, like refresh_trees) when snow first passes 0.3, and cache the buffer per chunk (it depends on the cells; invalidate by `_remesh_around`). Or split by rows (4 rows a part). Remove the empty MultiMesh nodes' work in summer.
- **Effort:** M. **Risk:** low-medium (snow appearing in a few frames after the first flake). **Confidence:** high for the cost (measured), medium for the phone figure.

### REND-102 · Medium · Performance
- **What:** `Effects._near_lamps` sorts a copy of ALL placed lamps (candles, torches set down) with a comparator that calls `screen_plane` twice per comparison, every 0.09 s; the same loop code walks every lamp per frame (`shadow_opacity`) and `WindowGlow._pick` and `Sky`-side glints walk all lights. Cost grows with every lamp loaded, not with the 8 near ones.
- **Where:** src/client/view/effects_fires.gd:~329-336 (`near.sort_custom(... PixelView.screen_plane(a.at) ...)`), called from `_light_lamps` (effects.gd:~275, every flicker tick 0.09 s); per-frame loop effects.gd:268-269 `for rec in lamps: rec.light.shadow_opacity = opacity`; window_glow.gd:106-123.
- **Evidence:** bench_lamps (replica of the sort, 5 runs, median): 30 lamps 0.16 ms, 100 lamps 0.91 ms, 300 lamps 3.15 ms per call (box under load). Phone x10: 9 ms at 100 lamps, 30 ms at 300, about 11 times a second (and every lamp is a real `OmniLight3D` + `CPUParticles3D` node, effects_fires.gd:~255-264).
- **Why it matters:** A town with candles on tables (props.gd:407 adds one per candle) grows the cost without bound; a hitch every 90 ms.
- **Proposed fix:** Pick the nearest LAMP_LIGHTS in one pass (keep a small top-k, no sort, one `screen_plane` per lamp) or index lamps by chunk and look only at the chunks near the view; skip the per-frame opacity loop (set only the lit/near ones or on change).
- **Effort:** S-M. **Risk:** low. **Confidence:** high for the sort cost, medium that real bases reach 100+ lamps.

### REND-103 · Medium · Performance
- **What:** Drawing a chunk's 3D trees (`TreeVolumes.build_pair`) is one atom of up to ~3-5 ms on a PC (heavy forest chunk), run at the paint rate of one a frame, and it is repeated for all ~121 shown chunks at every leaf stage (3 stages through autumn, 2 back in spring) and at every season change (`set_fruit`) and after each felled tree.
- **Where:** src/client/world/streamer_nodes.gd:239-247 `_apply_volumes`, :258-260 `refresh_trees`; src/client/view/sky.gd:~680-688 (`set_leaves`, `set_fruit` then `game.chunks.refresh_trees()`); tree_volumes.gd:1017 `set_fruit` returns true whenever BERRY_AMOUNT of the season differs from the last season's.
- **Evidence:** bench_trees (256 chunks, after `TreeVolumes.setup()`): per chunk median 0.28-0.32 ms, p90 1.7-2.0, max 2.7-3.4 ms (up to 5.0 ms in a leaves-going run); total ~150 ms for 256 chunks. Phone x10: heavy chunks 17-50 ms in a single frame; a refresh spreads ~120 such frames over ~2 s (paint is 1 a frame, budget not consulted: streamer_jobs.gd 'lagging' branch also pairs a paint with a mesh step).
- **Why it matters:** A season/leaf change makes seconds of stutter in forests exactly when the world already looks busy (autumn). The paint is not charged to a budget the way mesh steps are.
- **Proposed fix:** Time-box paints: stop at 2 ms and continue the item next frame (build_pair is one call, so split by surface/tree range with a cursor), or skip refresh for chunks off screen until they come near. Let `set_fruit` return true only when a tree of the chunk actually bears fruit.
- **Effort:** M. **Risk:** low. **Confidence:** high (measured) / medium (phone figure).

### REND-104 · Medium · Performance
- **What:** The start of a camera turn still refits every culling box of every chunk in one frame (only the END of a turn was made gradual in #1052).
- **Where:** src/client/view/camera_rig.gd:204-218, 374-377, 409-412 call `game.chunks.refit_boxes()` (non-gradual); only :540 uses `refit_boxes(true)`; streamer_nodes.gd:281-294.
- **Evidence:** bench_turn x3: 84 chunks / 756 nodes, "one step" 1.37, 2.07, 1.66 ms; "three steps on the way" 1.57, 1.20, 1.32 ms (the same code also runs `props.refit_boxes`, `plan_things`). Spikes table in profile.gd: "camera turned a step" 2.69 ms call, next frame 2.99. Phone x10: 14-20 ms for 84 chunks, ~25-30 ms with the 121 of a normal zone; a hitch at every turn input. (WA-/REND-13 is half fixed.)
- **Proposed fix:** Fit the near ~40 chunks at once, the rest through `tighten_boxes`-like spreading in the other direction (loose = bigger box, never too small: the union box of the turn's views can be set cheaply by growing the last box), or fit boxes with a shared precomputed shear for the turn so each node costs one transform.
- **Effort:** M. **Risk:** low. **Confidence:** high (measured), medium (phone).

### REND-105 · Medium · Performance (cross-area: GAME/NET)
- **What:** The "player" piece of a frame costs 0.6-1.2 ms on a PC while walking (0.17-0.2 ms standing), of which about half is `mirror.send_input` (an INPUT message every frame the position changes; in single player this runs the local server's handling in the same call) and half `body.step` (more in woods: trunk rings `_trunk_near`).
- **Where:** tools/profile.gd:134 `_lap("player")` = player.gd:520 `step` + `character.update` + src/client/net/mirror.gd:55-70 `send_input` (builds an 18-element Array, compares, `game.net.send`); src/shared/game/body_trunks.gd:18-37.
- **Evidence:** profile.gd scenes: `walk` player 0.56 ms, `forest-walk` player 1.18 ms (day: 0.17-0.2). Split run (profile2.gd, forest-walk): body.step 0.37 ms, mirror.send_input 0.44 ms. In the 18000-frame `hitches` run the biggest piece of 4624 over-2 ms frames was "player" (game code 4.5 ms a frame average, 2.6 ms outside the budgets). Phone x10: 6-12 ms of a 16 ms frame.
- **Proposed fix:** Send INPUT at a fixed rate (20-30 Hz) or on change beyond a threshold, not every frame; measure body.step apart in forests. Left to the GAME/NET reviewers to confirm.
- **Effort:** S-M. **Risk:** low-medium (input latency). **Confidence:** medium (variance on a loaded box; split run once).

### REND-106 · Low · Headroom
- **What:** Shader limits pass lint (0 problems) but two shaders have no headroom: `grass.gdshader` 13/13 samplers and 13/14 varyings, `water.gdshader` 14/14 varyings (10 samplers), `tree_volume.gdshader` 12/14 varyings; `world` 12/13 samplers. REND-7 covers the tree/common split; the grass and water ones are not named there.
- **Where:** computed from tools/lint.py's own regexes: grass.gdshader (terrain_atlas, plant_texture, trample_map + common's 10), water.gdshader (varyings).
- **Why it matters:** The next grass feature (flowers by season and lilies already added in #1098, #1101) or water feature (thin ice, wash-up) fails lint or, worse, on an Adreno phone.
- **Proposed fix:** When REND-7 splits common.gdshaderinc, count grass as a target (the include with the biome/roof/heat samplers it does not use). Keep `flat` varyings packed (custom/kind/life/sky into one vec4).
- **Effort:** M. **Risk:** medium. **Confidence:** high.

### REND-107 · Low · Memory
- **What:** Kept jobs for patching hold ~0.4 MB per chunk x 121 chunks (KEEP_CHUNKS = ZONE 5) in the WASM heap on a phone.
- **Where:** src/client/world/streamer_jobs.gd:50 `const KEEP_CHUNKS := LOAD_RANGE` (comment says 0.25 MB, ~30 MB).
- **Evidence:** bench_keep: 100 chunks meshed + foliage + `ChunkMesher.keep`: 38.6 MB static (0.39 MB/chunk; includes the ArrayMesh CPU copies the headless dummy renderer keeps, so an upper bound); 121 chunks = ~47 MB, over the doc's 30 MB.
- **Proposed fix:** Keep only within 3 chunks (an edit rarely happens farther; the code already rebuilds whole), or keep the per-column buffers as PackedByteArray. Update the comment.
- **Effort:** S. **Risk:** low. **Confidence:** medium.

### REND-108 · Low · Performance
- **What:** Tracks texture upload and small per-frame leftovers: `texture.update(image)` of a 768x768 RGB8 image (1.7 MB) every 0.2 s while anything is dirty (snow, walking), `FireShadows` duplicates `_trunk_wedges` every frame at night (old REND-14, still open), water `_mirror` sets 4-5 shader parameters per mirrored figure every frame.
- **Where:** src/client/world/tracks.gd:98-114; src/client/view/fire_shadows.gd:207; src/client/view/water_effects.gd:~640-660.
- **Evidence:** read; profile scenes show each under 0.1 ms on a PC (tracks 0.01, fire_shadows 0.05).
- **Proposed fix:** Upload only the dirty rect (`texture.update` of the sub-image is not available; keep two 768x192 bands) or lower the rate to 0.33 s in snow; skip the duplicate when `_trunk_wedges` is unchanged.
- **Effort:** S. **Risk:** low. **Confidence:** low-medium.

## Old REND rows, checked in code

- Fixed: REND-1, 2 (streamer split, ChunkJob), 4 (atlas now ATLAS_W 2048, measured 1992 x 1270 RGBA8, 38 % height headroom; no height guard assertion but `view_trees_test.gd:62` checks rows), 5 (shader_pairs_test), 6 (tree_sprites.gd deleted), 9 (`gone` array, window_glow.gd:88-100), 12 (`buf: MeshBuffers` typed in 36 functions, quad4 exists), 14 (sky `_global` set only on change, effects.gd lean/light only on change).
- Partly fixed: REND-13 (end of turn gradual; start of turn not: REND-104).
- Still open: REND-14 (fire_shadows.gd:207 duplicate per frame, small). REND-3, 8, 10, 11, 15-18 not re-checked.

## Season switch, weather, teleport, seams (corner cases)

- Season switch does NOT remesh every chunk: flowers, grass, leaves and snow are global shader parameters (`Sky._global`, only on change); the only chunk-wide redraw is `refresh_trees` (REND-103), queued one chunk a frame, so no single-frame cliff. `dirty_chunks` is a Dictionary, not touched by season.
- Weather change: `ice_view` and `water_effects` look every 0.25 s and set shader parameters only on a change; fine.
- `_remesh_around` walks `dirty_chunks` three times and rebuilds the dict per changed cell (streamer_edits.gd:60-95): O(cells changed x dirty chunks). Not measured with a large batch (a storm, a flood): unverified, check with a 500-cell batch in `bench_edit.gd`.
- Teleport/jump: JUMP_BUDGET_US 30 ms for JUMP_SECONDS and `_forget_some` capped at 4 a frame; Tracks `_follow` fills the whole 768 map once; no unbounded step found.
- Chunk-border seams / neighbour rebuild: `_remesh_around` marks the rect around the cell clipped to each chunk (`ChunkMesher.reach`), and `regrow_cell` marks the 4 neighbours for stone moss; no gap found by reading, not verified visually.

## Healthy

- Steady frame is cheap: profile.gd day scenes 1.0-1.7 ms of game code, chunk jobs 0.05-0.09 ms when idle, turning 3 ms; sky/weather set globals only on change.
- Streaming holds its budgets: hitches run shows chunk jobs at exactly the budget (9.0 ms) and the column steps small (~0.05 ms); finishing parts are one per frame.
- Lint (samplers 13, varyings 14 incl. variants) passes with 0 problems; tree atlas 1992 x 1270 (well under 4096); 9 nodes per chunk plus 2 volume nodes.
- Windows glow erase-in-loop fixed; drifts/trees repaint spread through `paint_queue` nearest first.

## Not covered

- GPU side: draw calls and materials per chunk (DrawCensus needs a real GL context; software GL too slow), vertex cost of `grass.gdshader` vertex() (two gust_along + three texelFetch + heat_sway per vertex, unmeasured), overdraw of snow/rain on a phone, Adreno decoy shadow pass (Android only).
- bench_edit with a large cell batch, multiplayer figure counts (mirror/glints with 8+ players), long-session leaks of Effects lamp/fire nodes, pixel_textures.gd startup cost (+142 lines), thin-ice/wash-up/fossil visuals (server/game side).
- Side note for UI: `profile.gd spikes` printed "Rect2 size is negative" at src/client/ui/map_view.gd:539 via minimap.gd:96 on "open the map" (runtime error, would count as a failure in a test runner), and "open the menu" took 69.6 ms.
