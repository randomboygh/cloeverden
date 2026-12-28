# Contributor rules and gotchas in full

Status: ACTIVE. The full text of the rules and gotchas that `CLAUDE.md` keeps in short form (moved here to keep
`CLAUDE.md` small: it is read at the start of every task). The rendering gotchas are in
[systems/rendering/pitfalls.md](systems/rendering/pitfalls.md), last section.

## Rules that must hold

- A new script goes into the folder of its layer. What happens in the game (a rule the server must
  decide) goes into `src/shared/game/`; how it is drawn or asked for goes into `src/client/`; what the
  client asks of a rule is a request of `src/shared/net/protocol.gd` done by `src/server/requests.gd`
  (`docs/systems/network.md`). `src/shared/` loads nothing from `src/client/` or `src/server/`
  (`content_test.gd` `_test_layers` fails otherwise); inside it, `content/` loads nothing else, `world/` and `net/` only
  `content/`; `src/server/` loads only `src/shared/`; the client loads `src/server/` only from
  `src/client/net/local_host.gd` (tested too). Inside `src/client/` the folders load in the order `common` ←
  `world` ← `view` ← `net` ← `game` ← `input` ← `audio` ← `ui` ← the root: a folder loads only from itself and
  the folders before it, a helper every folder needs goes into `common/` (`content_test.gd`, `CLIENT_LAYERS`).
- A rule takes the one acting as `who` (on the server `src/server/player.gd`, which extends
  `src/shared/game/player/character.gd`: the body, the hands, the bag; `src/client/game/character.gd` is the
  client's copy of it) and tells what it changed through signals the client's views connect to
  (`world_actions.gd`, `placed.gd`, `wildlife.gd`).
- The server trusts nothing a socket sends (`docs/security/`): a new request checks its args' types and
  bounds (slots, sizes, corners), reach and land rights, and goes into `Requests.PACED` if it takes the
  hands' time; a new `input` field is derived or clamped on the server; a new command gets its role in
  `Server.COMMANDS`; text a player typed goes through `Protocol.clean_text`. Each fix gets a check in
  `tests/unit/net/security_test.gd` or `server_test.gd` `_security`.
  Reach is the request's (`Requests._near`); land rights are the rule's (`territory.may` inside `placed.gd`:
  `douse`, `draw_water`, `swing`, `take_up`), so a bot or a console that calls the rule is held to them too.
  A rule asks of `who` only what `character_base.gd` declares (`held`, `feet`, `teleport`, ...), with no `has_method`.
- `main.gd` only builds the scene and runs the frame; client modules get the Main node as `game` and ask a
  neighbour one step deep (`game.character.count(id)`, not `game.character.inventory.count`; `tools/lint.py`). New
  state goes into the module it belongs to; a new system is a new module. The rules over the world are
  run by the session (`src/shared/game/session.gd`, the server's tick): a rule that goes on in time is a
  step of the session, which `main.gd` calls, not code in `_process` (`docs/systems/session.md`).
- Content is data: numbers that describe content go into the YAML of a mod and the schema in
  `src/shared/content/content_schema.gd`, not into constants. The engine asks for content by role, never by
  id (`Items.with_prop`, `Plants.of_kind`, `Mat.of_role`, `Biomes.tree`); the only ids code names are
  core's (`Mat.GRASS`, `Placed.CAMPFIRE`). Details: `docs/DATA_MODEL.md`.
- Nothing map-sized or chunk-sized runs in one frame: chunks are generated a row at a time and meshed
  a column at a time through jobs run by `chunk_streamer.gd` within per-frame budgets
  (`tests/frame_test.gd` enforces it). The phone browser is about 10× slower than a desktop in
  GDScript; CI renders in software, so only the user's phone numbers count (stats panel, F3).
- New 3D shaders include `shaders/common.gdshaderinc` and shear VERTEX like the others; lights go at
  `PixelView.shear(pos)`, picking uses `PixelView.view_ray`; colour hints are `SRGB`/`SRGB_HINT`, not
  `source_color`, and fragment() ends with `COMPAT_ALBEDO` (Android draws with Vulkan; `docs/systems/rendering/rules.md`).
- Nothing sounds before the first tap or key (`Sound.unlocked`); sounds are asked for by bare name;
  keep the loops few (`docs/systems/audio.md`).
- The game's lines go to the journal, never `print` (`tools/lint.py`): `Journal.info/warn/error/debug(category,
  text, detail)` (`src/shared/log/journal.gd`, categories in `Journal.CATS`), in English; an entry that tells of
  the player (the seed, the place, the server's address, the actions, names) passes `detail = true`, so only
  «Help improve the game» shows it; the player's own words (chat, signs) are never written. What the windows
  show without the player's consent: nothing ([systems/logs.md](systems/logs.md), [PRIVACY.md](PRIVACY.md)).
- Never delete or move a file only because nothing names it: data, assets and unit tests are found by
  path conventions (`content/<mod>/<bundle>/data/<kind>.yaml`, `sprites/`, `models/`, `tests/unit/`).
  Moving a script means changing every `preload` path; moving content changes ids and needs the
  rename maps (`Items.canon`, `Mods.RENAMED`, `Mat.RENAMED`) for old saves.

- **Worker threads.** On a PC and in the Android app the columns of a chunk's mesh and plants are built in worker
  threads (`ChunkWorkers`, optimization row 12a), from a copy of the chunk and its neighbours (`WorldData.snapshot`).
  GDScript has no locks of its own: a Dictionary or an Array one thread writes while another reads is a rare crash.
  So code reached from `ChunkMesher.step` or `Foliage.step` writes no static and fills no cache on the way (make the
  table on the main thread in `ChunkWorkers.warm`, keep it in the job, or guard it with `TableLock.memo` on every
  thread that reads it), reads the world only through the job's `w`, and touches no node, resource or engine
  singleton. Whoever replaces a content table the workers read does it between `TableLock.begin_change` and
  `end_change`. A new member of the world that the meshers read is copied in `WorldData.snapshot`. Details:
  `docs/systems/chunks/streamer-mesher.md`. The terrain stage of a new chunk (`WorldGen._terrain_step`: the layout
  and the cells) runs in a worker too, on a twin generator with noises, caches and a world of its own
  (optimization row 12b, `docs/systems/world-generation.md`): what it reaches writes no static either, keeps what
  it remembers in the generator, and a new number the generator takes when it is made is copied in `_make_twin`.

## Gotchas

Each in one line; the system's context doc has the detail.
- Rendering gotchas (shaders, lights, MultiMesh data, atlas limits, phone GPU artefacts, stencil, headless shader errors, mesh winding): `docs/systems/rendering/pitfalls.md`, last section.
- A static func named like a method of `Script` (`reload`, `get_class`, `is_tool`) is shadowed:
  `Mat.reload()` recompiles the script. Hence `Mods.rescan`.
- A server from the terminal: `godot --headless --path . -- --server [--port N] [--seed N | --world <dir>]`
  (from a PC build `Cloeverden.console.exe --headless -- --server` or `./Cloeverden.x86_64 …`)
  (`src/server/server_main.gd`, `docs/systems/network.md`); the test world is `--seed -1`. A client joins
  it with `-- --join ws://host:port [--name X]`, from the menu by «Мультиплеер» → «Присоединиться»
  (`?server=ws://host:port` in the browser opens that screen filled in). The server
  saves every 10 s and on `stop` (`src/server/server_store.gd`); Ctrl+C kills Godot at once, no hook.
- Big scripts are chains of parts by topic (decisions 145, 168; `world_actions.gd` ← `actions_*.gd`, `content_*`,
  `menu_*`, `hud_*`): a part calls only itself and earlier parts (else a parse error); callers preload the last.
  The few functions of a later part an earlier one cannot do without it declares empty, and the later part's own takes
  their place (`settings_menu_base.gd`: `_fill`, `refresh`).
- Per-frame work that has nothing to do sleeps or is skipped (optimization row 7, CPU-3A/6/9, UIAUDIO-7): nodes idle
  most of the time (`TreeHits`, `Boats`, `SignLabels`, `SoundMarks`, `RealWeather`, `Benchmark`) call
  `set_process(false)` in `_process` and the method that gives them work calls `set_process(true)`: a new way
  to give one work must wake it. Shader parameters set every frame go through `PixelView.give` (or the
  module's own cache: `Sky._global`, `CameraRig.send_player_pos`), as each set repacks the material; a code
  that sets `player_pos` behind the camera's back resets `CameraRig.player_pos_sent` (`tools/shot.gd`).
- A lambda that uses `self`, connected to a signal of something the object holds, makes a cycle a
  RefCounted is never freed from: connect a method (`src/shared/game/player/character.gd`).
- `var i := expr` with a Variant `expr` is a parse error: type it. `typed_array = expr if c else []`
  is a runtime error that silently aborts the function. A self-typed return (`-> VoxelModel`) without
  `class_name` is a parse error that hangs the `make_*` tools: `--check-only` first.
- A player's text is a key (`"[bag_is_full]"`, a record's title `[<mod>.<kind>.<id>]`), never a phrase: a new
  key needs its English and Russian in `lang/en.yaml` and `ru.yaml` beside it (`python3 tools/lang_check.py
  --write en`, `--write ru`); internal texts (logs, console, F3) are plain English. The server sends
  `Lang.line(template, values)`, the client formats with `Lang.f` and takes the words by `Lang.t`, never
  `template % values` or glued pieces (`docs/systems/lang.md`).
- A mod's file is read only through `Content` (`real`, `text`, `file_exists`, `files_at`, `picture`, `sound`), never
  by `FileAccess` at `Content.ROOT`: on a server with other mods the file is one taken from it (decision 189,
  `Content.serve`). `enter` (`Socket.hello`'s `mods`) names the hash of the mods' files.
- Art: the source of a drawing (the frames as rows of letters, the generator that turns them into a table or a
  picture) lives in `tools/art/<topic>/` with a README of its commands, never only in the library, which keeps the
  references and the reviews. A picture or sound made or finished by hand is named in its bundle's `hand` list
  (`bundle.yaml`, `mod.yaml`, `assets/hand.yaml`): the generators of `tools/` leave it as it is (`tools/hand_art.gd`,
  `tools/hand_art.py`).
- Never use -1 as "none" for world coordinates: negative ones are real.
- A rule's randomness rolls through `src/shared/game/dice.gd` (never the global `randf()`), so unit tests repeat
  (lint checks it).
- Tests of time-based behaviour wait by `Time.get_ticks_msec`, not frames. A per-frame flag computed
  before a state-changing update is stale in that frame.
- Material numbers follow the load order: a world's bundle set must not change; old saves go through
  `Mat.remap`.
- Audio buses live in `default_bus_layout.tres` (a bus added later is silent on the web);
  `tools/web_patch.py` patches the web audio loop, the garbage the engine makes each frame (time, names) and a fault of
  its 2D renderer (`index.wasm`), `tools/android_patch.py` the engine's shaders in the APK: re-check both on an engine
  upgrade.
- The engine's own physics is off (`physics/2d/physics_engine`, `physics/3d/physics_engine` = `Dummy` in
  `project.godot`): its bodies, areas, shapes and rays do nothing. The game walks its own bodies
  (`src/shared/game/player/body.gd`), and in a build without worker threads, the browser's, the engine never frees the group
  tasks it starts, four at every step of its physics: some 65 MB more an hour (2026-12-22). For the same reason the
  browser culls in one piece (`threaded_cull_minimum_instances.web`).
- `rendering/gl_compatibility/item_buffer_size` is 2048 in a browser (`.web`), the engine's own 16 384 on a PC. The
  renderer of both writes the things each canvas of a frame draws (a layer, a viewport; a letter is a thing), 128 bytes
  each, into a buffer of that canvas's own, and keeps as many of those as the graphics card is behind by: in a browser 21
  to 31 (2026-12-23), at 2 MB each up to 60 MB of video memory. A canvas with more things than fit goes on in another
  buffer and looks the same to the pixel. But Godot 4.5.1 loses a canvas whose last thing takes the last place of a
  buffer (2048 things exactly, 4096, 6144): it is not drawn, the main menu was an empty grey screen, and the canvas after
  it can stop the engine («FATAL: Index p_index = 4 is out of bounds»; the releases of 2026-12-23 to 25). In a browser
  `tools/web_patch.py` mends that in the engine's own code (`NOTHING_LEFT`); a PC's engine is as it came, so nothing
  there may come near 16 384. The fullest windows draw 4000 to 6000 things (2026-12-25; `viewport_get_render_info`,
  `VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME` counts them), so a picture made of thousands of rectangles goes as one list of
  triangles, as the menu's sky does (`MenuBackdrop._make_sky`: it was 15 400 things on a 4K screen). Android's renderer
  has no such fault.
- A cache filled as new land, kinds or pictures are met has a limit (`LandBase.MESA_TIERS_KEPT`): a browser's tab gives
  no memory back while it lives. What grows with the time played is watched every night
  ([The nightly run](testing/CI_PIPELINE.md#the-nightly-run)).
- A JS snippet run from GDScript must be strict and must not touch `arguments` in a wrapper with named
  params: that makes an object per call.
- Web touch also arrives as mouse motion: `controls.input` treats it as a mouse only with no finger
  down and 1 s after the last touch.
- `tools/shot.gd` and `tools/profile.gd` save `user://settings.cfg`; the scene tests read their own
  `user://test_settings.cfg` (`Settings.path`), so a tool no longer changes what they play.
- A runtime error in a test aborts only its function: `run_tests` and the scene tests (`tests/scene_case.gd`)
  count each as a failure, and `run_all.sh` fails any log with `SCRIPT ERROR`.
- A runtime error in a build for players has no message: the release engine is made without GDScript's checks. A call on
  null ends the game at once with nothing in any log (the book's tab over a list scrolled down, 0.6.1767); other errors
  may go on with a wrong value. A setter that calls back in the middle of a change is the usual way there: `scroll_vertical
  = 0` runs the list's `value_changed` before the next line. `tests/hands_test.gd` looks for them every night.
