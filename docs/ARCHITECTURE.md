# Architecture

Status: ACTIVE, checked against the code of `main` on 2026-12-28 (PR #1991). Only what exists is here; the
ideas (mods' scripts) are in the library, `plan/architecture/`. A Russian copy:
[ARCHITECTURE_RU.md](ARCHITECTURE_RU.md).

## Layers

```mermaid
graph TD
  client["src/client/ — picture, input, sound, UI, saving on the device"]
  server["src/server/ — the server side: the player's character, its requests and events"]
  net["src/shared/net/ — the protocol: kinds of requests, messages to bytes"]
  game["src/shared/game/ — the rules of play"]
  world["src/shared/world/ — the world, the generator, the world's files"]
  content["src/shared/content/ — the mod loader and registries"]
  data["content/ — the mods' data and assets"]
  client -. only net/local_host.gd .-> server
  client --> net
  client --> game
  client --> world
  client --> content
  server --> net
  server --> game
  net --> content
  game --> world
  game -. protocol.gd .-> net
  game --> content
  world --> content
  content -. reads .-> data
```

- `src/shared/` is what the server runs. It loads nothing from `src/client/` and `src/server/`: `_test_layers`
  in `tests/unit/content/content_test.gd` checks it, a violation fails CI.
- Inside `src/shared/`: `content/` loads no other folder of `src/`, `world/` loads only `content/`, `net/`
  only `content/`, `game/` — `content/`, `world/` and `net/protocol.gd` (a sign's text is cleaned by
  `Protocol.clean_text`, PR #452). The same `_test_layers` checks this (it has no ban for `game/`).
- `src/server/` loads only `src/shared/`; the client loads `src/server/` only from
  `src/client/net/local_host.gd` — the server inside the game for single player (decision 153). What the
  client asks of the rules goes as protocol requests through `game.net`; the player's character and
  workshop live on the server, the client holds their copies by the server's events
  ([systems/network.md](systems/network.md)).
- The folders of `src/client/` load in one order: `common` ← `world` ← `view` ← `net` ← `game` ← `input` ←
  `audio` ← `ui` ← the root (`main.gd`, `start.gd`); a folder loads only from itself and the folders before
  it. `common/` holds the helpers every folder takes: the UI style and the icons' drawings (`ui_style.gd`,
  `ui_icons.gd`, `ui_icons_later.gd`), the phone's buzz (`vibration.gd`, `thunder_shape.gd`), its tilt (`tilt.gd`), the marks of sounds' directions
  (`sound_marks.gd`), the 3/4 view's arithmetic (`pixel_view.gd`), the atlas of materials (`pixel_textures.gd`), the
  pictures of things (`item_icons.gd`), the words of a death (`death_words.gd`); it loads nothing else from the client.
  `tests/unit/content/content_test.gd` (`CLIENT_LAYERS`) fails on a load against the order.
- Scripts are connected by a `preload("res://…")` constant with the full path, with no `class_name`; a base
  script is extended by `extends "res://…"`. When a file is moved only the paths change.
- Everything `main.gd` loads through `preload` is compiled at every start before the menu (this is most of
  the start, `start_times.gd`). So screens that are not opened at once load by path on first opening:
  `load(CONST_PATH)` instead of `preload` (2026-11-01: the settings `hud.settings_menu()` and
  `main_menu.settings_menu()`, choosing and creating a world, «Join», «Create a server», the server
  `local_host.gd`, the test world's plan: it is asked for by `WorldStore.TEST_SEED`). A new such screen is
  made the same way.

The graph by folders from the code: [DEPENDENCIES.md](DEPENDENCIES.md).

## Entry points

| Entry | What it starts |
|---|---|
| `scenes/start.tscn` (the main scene in `project.godot`) | `src/client/start.gd` — the main menu alone, then `main.tscn` ([below](#the-menus-own-scene)) |
| `scenes/main.tscn` | `src/client/main.gd` — the game |
| `godot --headless --path . -- --server [--port N] [--seed N \| --world <folder>]` (from a PC build — `Cloeverden.console.exe --headless -- --server`) | `scenes/server.tscn` with `src/server/server_main.gd` — a server without a window ([systems/network.md](systems/network.md)) |
| `godot --path . -- --join ws://host:port [--name X] [--bot]` | the game joining a server at once; with `--bot` it plays itself (`src/client/input/pilot/bot.gd`) |
| The Android APK (the preset `Android` in `export_presets.cfg`) | the same scenes; Android draws with Vulkan (decision 188, [systems/android.md](systems/android.md)) |
| `godot --headless --path . --script res://tests/<name>.gd` | the tests, each `extends SceneTree` |
| `godot … --script res://tools/<name>.gd` | tools: the validator, screenshots, the map, benches, asset makers |
| `python3 tools/<name>.py` | the build's version, the patch of the web build, Pillow drawing tools, the document index |
| `.github/workflows/build.yml` | CI: lint, checks, tests, the freeze test, web, PC and Android export, the check in Chrome, publishing to Pages and to a GitHub release per merge ([testing/CI_PIPELINE.md](testing/CI_PIPELINE.md)) |
| `.github/workflows/nightly.yml` | once a night, half an hour of main's web build in Chrome, for what grows with the time played (`tools/long_session.mjs`), hands at random (`tests/hands_test.gd`) and the server with 4, 8 and 16 players (`tools/long_server.py`) |

The tests and tools start the game's scene: they create `main.tscn`, set `main.skip_setup = true` (no «New
world» menu) and, when needed, `save_root` (their own saves).

## Main and the modules

`main.gd` only builds the scene and runs the frame; the work lives in modules. It is a chain of parts
(`main_base.gd` the scripts and fields ← `main_scene.gd` the interface, materials and 3D scene ← `main_loading.gd`
the loading's progress ← `main_world.gd` the menu and the ways into a world ← `main_frame.gd` the frame's helpers ←
`main.gd` `_ready`, the frame, input); callers preload `main.gd`. A client module gets the Main
node as `game` (`Controls.new(self)`, `ChunkStreamer.new(self)`…) and through it sees its neighbours
(`game.world`, `game.clock`, `game.settings`). Main does not know the shared modules: they are handed only
what they need (`Workshop.new(character, placed, rules)`). The rules over the world are held by the session
(`src/shared/game/session.gd`): it makes `WorldActions`, `Storms`, `Wildfire` and `Wildlife`, takes in characters and
makes the tick (every frame of the server node: in the game it is the client's frame, on a server without a
window up to 60 times a second, `FPS` in `src/server/server_main.gd`), and orders the world (generation
around the players within a budget, forgetting far chunks); it is run by the server node
`src/server/runner.gd` under the tree's root, before Main in every frame
([systems/session.md](systems/session.md)). The session runs on the server inside the game; the client's
views read the copies (`game.character`, `game.workshop`, `game.placed`, `game.clock`, `game.wildlife`) that
`src/client/net/mirror.gd` feeds with the protocol's events ([systems/network.md](systems/network.md)).

A module asks a neighbour one step deep: `game.character.count(id)`, `game.settings.value("shadows")`,
`game.link.my_id()`, `game.hud.typing()`, never through the neighbour's parts (`game.character.inventory.count`,
`game.hud.chat.typing`) or its private fields (`game.controls._ray`); a neighbour that is asked such a thing gets a
small function for it (audit UI-4). `tools/lint.py` checks it in `src/client/`: `game.a.b` is the deepest, a
signal's or a vector's last step aside (`game.land.changed.connect`, `game.player.position.x`). The
performance panel is Main's own (`game.perf`, made before any module and shown by the HUD), so a module marks
its work in it from its first frame.

### The menu's own scene

The game starts with `scenes/start.tscn` (`src/client/start.gd`): the main menu with a small part of the game's 850 scripts,
because compiling them all was seven of the ten seconds to the menu, and the seconds grow with every line written. The
scene stands in for Main: `MainMenu`, `Settings`, `SaveChoice` (which world «Continue» is, the first part of
`save_game.gd`) and `SoundBase` (the clicks, the first part of `sound.gd`) take it as `game` and find there the same
fields, those of the modules not made yet null.

The rest of the game is loaded behind that menu as soon as it shows (`Rest`, `src/client/rest.gd`), so that its windows
and a world open without a wait:

1. the scripts Main needs, one by one;
2. Main, made beside the menu's scene and under its picture, a step a frame (`Main.build_step`); till it has the menu it
   gets neither the frame nor the input (`Main.behind`, the menu's scene);
3. the menu goes over to Main as it stands, the same nodes under another parent (`Main.take_over`, `MainMenu.go_over`), and
   the scene it started in is gone. Not while a finger or the pointer is busy with it, nor under a window of that scene;
4. the scripts only the menu's windows and editors need.

A frame of the menu gives this 8 ms, or one script or step where that is longer (up to 0.3 s in a phone's browser), so
nothing is done until the menu has stood untouched for a quarter of a second, nor while something moves in it. What moves
by itself comes in short turns meanwhile (`Calm`, `src/client/common/calm.gd`): the sparrow sits a second or more after each hop,
the glint crosses the name every 12 s, the birds set off once all is made, and each begins only when no program is being
built. So the picture stands only where nobody can see that it does. The pages of the menu turn meanwhile; a button that needs more than there is yet
(`MainMenu.asked`), and the world itself, wait for it behind the loading screen (the part `rest` of its strip), which gives
the rest nearly the whole frame, and go on in Main. A world begun, nothing more is loaded ahead.

In the browser the page builds the shaders of the last start meanwhile, at a player's first one those that came with the
build, and has since before the engine was there (`tools/web_programs.js`); `Rest` tells it how long the menu has been let be, and when a loading waits
([pitfalls.md](systems/rendering/pitfalls.md)).

With nothing left to load Main goes on to what every world needs (`WorldAhead`, `src/client/view/shaders/world_ahead.gd`), a part a
frame and only while the menu is let be and still (`Calm`): the materials (`Main.materials_step`), then in the browser the shader
programs they bring, built by the page one at a time, the lightest first and a heavy one only once the menu has stood
untouched for 3 s or 10 s, as a phone's picture stands while it is built; on Android's renderer the engine's worker threads
build them ([pitfalls.md](systems/rendering/pitfalls.md)). A world asked for makes what is left behind its loading screen
(`_build_materials`, `ShaderQueue`). The pictures made of the mods' and the changed copies of the shaders are static
(`PixelTextures`, `main_scene.gd` `_copy`, `TreeVolumes.variant`): Main started again draws with the same ones, and makes the
pictures anew only when the mods were read again (`Content.generation`).

One by one the scripts would cost four times what they cost at once: the engine forgets what it parsed of a script when
nothing being compiled names it any more, and parses it again for the next that does. So `tools/script_order.gd`, run
with `tools/content_cache.gd` before every export, writes beside `project.godot` the list of the scripts, each after all
it names (`rest_order.gd`), and two scripts that name one another (`rest_names.gd`, `rest_loop.gd`), through which all that
was parsed is kept until a world begins (`Rest.let_go`; 70 MB in a browser). None of the three is in git: a game run
from its folder has no list and loads the rest in four groups, only when it is asked for.

Main never goes back to this scene: leaving a world starts Main again on its own menu. A server from the terminal goes
straight to `server.tscn`; a start with a server's address (`--join`, `?server=`) or any other word goes straight to Main.

So a script the menu or the settings preload is compiled before anything is seen: what they need only in a window or a
world comes by path or from a small file both sides share (`choices.gd`, `world_options.gd`, `ui_fit.gd`, `map_frame.gd`,
`volumes.gd`, `world_kinds.gd`). `ui_test` holds the scene under `START_LINES` lines, checks that it has every field of Main
those scripts name (`_test_start_alone`) and that the list has every script after those it names (`_test_script_order`);
`save_test` goes through the ways out of the scene, asked for (`_start_alone`) and unasked (`_start_behind`).

### The build order

Main builds the game in listed phases (`Phase` in `main_base.gd`); each step may use what the steps before it
made, and `BUILT_BY` names the fields each phase makes, so the order is checked, not only written: `_reach`
logs an error for a field still null, `missing(p)` lists them, and `save_test` checks that the phases come in
order with nothing missing. A module that knows Main takes it in its constructor, `X.new(game)` (one shape:
the views made with the scene too); a module that needs only some parts is given them (`Workshop.new(character,
placed, rules)`, `creatures.world`), never Main.

| Phase | Made by | What it makes |
|---|---|---|
| `MODULES` | `build_step`, all of it in `_ready` or a step a frame behind the menu's own scene: `_make_input_and_settings` (the links, input, the build and farm modes, the settings read), `_open_world_or_server` (sound, the save and the world chosen, its bundles activated, the socket), `Placed.read_shapes` (the things' shapes), `_make_game_modules` (rules, camera, chunk streamer, sky, the client's copies, character, gathering, hands, workshop, markers, the viewport) | `perf`, `team`, `land`, `controls`, `settings`, `sound`, `save`, `view`, `chunks`, `sky`, `clock`, `placed`, `character`, `workshop`, `mirror`, ... |
| `UI` | `_build_ui` | `hud`, `death_screen`, `freeze_log`, ...; the main menu follows (`_build_menu`) |
| `WORLD` | `start_world` (or `_join_world` over a socket): the generator (`WorldGen` or `TestGround`) with the save's map of materials, the world and the session (beasts, the hands' actions, storms; the character enters it with the workshop), the host with the server node under the tree's root, then `_build_scene` | `gen`, `world`, `actions`, `player`, `effects`, `creatures`, `others`, `plan_view`, ... |
| `PLAY` | the frame, once the place around the start is built (`ready_to_play`) | `shaders` |

The game's phase is `phase`; `phase_reached(p)` tells a module that waits for one. A node the scene makes (`_build_scene`) runs only from `WORLD` on, so it asks for the modules of
`MODULES`, `UI` and `WORLD` without a null guard (`ice_view.gd`, `plan_view.gd`, `boats.gd`...); a guard stays for
what may really be missing: `host` and `session` over a socket, `bot`, `menu` without the menu, `shaders` before
`PLAY`, and a unit test's fake Main.

The frame: the server node (before Main): the session's steps — the clock, characters and workshops, beasts,
storms — and generation of chunks within the client's budget; Main's `_process`: while the world is not
ready, the near chunks are finished, in the browser the shaders beside them (`ShaderQueue`), then the spawn, things, beasts, shader warm-up → the clock's copy and
the sky → the tick's events (`host.flush`), the player's body, input, gathering, hands, `input` to the
server → tracks, autosave → the slice of levels, chunk meshes (minus the generation time), roofs, budgets to
the node for the next frame → the roof map and the minimap → camera, warm-up, the freeze log → HUD and the
death screen; then `auto_quality.update` («Quality → Auto», `src/client/ui/settings/auto_quality.gd`: it counts
the frames in windows of 5 s and moves the graphics settings a step down or up,
[systems/rendering.md](systems/rendering.md)). The time of each step is noted by `perf.note` / `perf.add`
(the F3 panel). The menu's pause
stops Main and the session's steps but not the node: the world keeps being finished
(`_build_while_paused`) and the F3 panel goes on: each frame is counted as the next one begins
(`_count_frame`), both by the tree's `process_frame`, which comes while paused too. So does the shaders'
warm-up, which the loading screen waits for.

## How the rules talk to the picture

- A rule gets the one acting as `who` (on the client — `src/client/game/character.gd`: body, hands, bag,
  messages to the player) and asks it only for what it needs.
- What changed, the rule tells by signals, and the client connects its views to them:
  `WorldActions.cell_changed` / `looks_changed` / `drops_changed` / `taken` → chunks and things on the
  ground; `Placed.added` / `removed` / `lit_changed` / `fuel_changed` / `cell_changed` → `props.gd`, fires,
  chunks; `Wildlife.born` / `gone` / `stepped` → `creatures.gd`, tracks, voices; `Inventory.changed`,
  `Workshop.changed` / `made`, `Knowledge.learned`, `SkillSet.leveled`, `Clock.season_changed`,
  `Character.state_changed` → the interface and sound. On the server `player_link.gd` is connected to them
  and sends events to the client; the copies on the client (`src/client/net/remote_*.gd`) give the views the
  same signals.
- The rules the host sets for everyone (free building, wear, instant crafting) are read by the rules from
  the shared object `rules.gd`; in single player `settings.gd` fills it, on a server — the `[rules]` section
  of its config (`src/server/config.gd`).
- `WorldActions` is a chain of parts by topic (`actions_base` ← `actions_gather` ← `actions_fight` ←
  `actions_water` ← `actions_dig` ← `actions_build` ← `actions_farm` ← `actions_nature` ← `actions_tame` ←
  `actions_catch` ← `actions_leister` ← `actions_pond` ← `actions_boat` ←
  `actions_dive`, decision 168): building by blueprint and build mode (`plans.gd`), farming and farm mode
  (decision 169), nature growing over and spreading in the warm seasons, taming, rafts and boats
  (`vessels.gd` keeps the vessels on the water, decision 178). Gestures and signs are kept on the server too
  (`gestures.gd`, `placed.gd`, decision 183) and told to the others in their `people` entries and events.
- A signal is connected by a method, not by a lambda with `self`: a lambda holds the object, and a
  RefCounted is not freed (see `src/shared/game/player/character_base.gd`).

## Work by frames

Nothing the size of a map or a chunk is done in one frame:
- the generator makes a chunk in three stages (`TERRAIN` → `PLANTED` → `SHAPED`), each as a job by a row or
  a tree (`WorldGen.start` / `step`);
- chunk meshes and plants are built by a column of cells (`ChunkMesher`, `Foliage`);
- generation is run by the session (`Session.make_chunks`) before the frame, meshes — by
  `chunk_streamer.gd` within the frame's budgets minus generation (edits, then far chunks, then roofs);
- autosave takes its snapshot in a frame and a worker thread writes the files (`SaveWriter`; the browser: a file a
  frame), the minimap paints a chunk, the shader warm-up goes by a step.

A violation is caught by `tests/frame_test.gd`. Details of the budgets: `plan/architecture/performance.md`.

## Data and content

The code asks for content by role (`Items.with_prop("workbench")`, `Plants.of_kind("ears")`,
`Mat.of_role("ore", …)`, `Biomes.tree(b, roll)`), not by id; only the core's records are named by id
(`Mat.GRASS`, `Placed.CAMPFIRE`). The registries fill their static variables when the class loads and are
rebuilt by `Mods.activate` / `refresh`. In detail: [DATA_MODEL.md](DATA_MODEL.md).

The game's text: every text for a player is a key `[…]` (decision 186); the translations lie in
`lang/<code>.yaml` in a mod and a bundle, the server sends a key or `Lang.line`, the client translates it
itself (decision 183, [systems/lang.md](systems/lang.md)). When run from the project folder,
`content_watch.gd` notices the changed files of mods, and the module `mod_reload.gd` rereads the registries,
pictures and sounds (decision 184, [systems/content.md](systems/content.md)).

The mods' files go from the server to the game (decision 189): `enter` carries the hash of the game's mod
files (`mod_files.gd`); when it is not the server's, the server refuses with `mods` and gives its files
(`src/server/content_host.gd`); the game takes the missing ones (`src/client/net/mod_fetch.gd`), keeps them
by hash in `user://mod_cache/` (`mod_cache.gd`, the oldest go past the limit) and plays with them through
`Content.serve`: every mod file is read through `Content` (`real`, `text`, `file_exists`…), never by
`FileAccess`. On a phone one's own mods come from a zip (`src/client/ui/settings/mod_import.gd`).

## The interface

Windows are assembled from the kit (`src/client/ui/kit/`: `kit.gd` static parts, `window.gd`, `switch.gd`,
`choice_rows.gd`, `slot_strip.gd`, `fading_list.gd`, `two_tap.gd`, `shade.gd`) with the shared style
`common/ui_style.gd`; a new window is made from the kit, and a new shared part goes into the kit and the
«Interface gallery» («Testing → Debug», `tests/unit/ui/ui_test.gd`). Details: [systems/ui.md](systems/ui.md).

## Testing on a server

A server's host can add bots the server plays itself (`src/server/server_bot.gd`, stepped by
`test_commands.gd`, «/test …» in the chat), switch on a test mod that checks the sending of mod files
(`test_mod.gd`) and run a playtest server for a term (`playtest_host.gd`); the game's own bot
(`--bot`) plays through a socket like a player ([systems/network.md](systems/network.md)).

## Saving

Each shared system gives and takes its own state itself (`to_dict` / `from_dict`, `to_list`); the client's
`save_game.gd` decides when to write and registers the player's parts by `save.track(name, object)`; the
files are written and old saves converted by the shared `world_store.gd` (`materials_of`, `CONTENT`). The player's map
is their game's own, on a server too (`map_keeper.gd`): a server keeps none. In
detail: [systems/saving.md](systems/saving.md).

## How to extend

1. A new system is a new module in the folder of its layer; Main creates it and, if needed, calls it in the
   frame. A rule that goes on in time (for all players) is a step of the session (`session.gd`), not
   `_process`.
2. A rule goes into `src/shared/game/`; its view and input — into `src/client/`; the link is the rule's
   signals.
3. New numbers of content are a schema field in `src/shared/content/schema/<kind>_schema.gd` and the mod's YAML,
   not a constant.
4. A new station or class of tool is only data: `items.prop` and `items.tool` are open classes, what a thing
   does is said by its flags (decision 152, [specifications/BUNDLE_SYSTEM.md](specifications/BUNDLE_SYSTEM.md));
   work in the world exists only for the classes of `Tools.WORLD_KINDS`. The closed roles
   (`plants.kind`, `materials.role`, `biomes.where`, `biomes.zone`) need code for a new value.
5. Work the size of a chunk is a job by parts within the budget of `chunk_streamer.gd`.
6. A text for a player is a key `[…]`; a new key or record needs its English and Russian in `lang/en.yaml`
   and `ru.yaml` beside it (`tools/lang_check.py --write en`, `--write ru`).
7. After an edit — the checks from `CLAUDE.md`; rules, stations, recipes, tools — `progress_test` too.

The decisions this rests on, with reasons: [DECISIONS.md](DECISIONS.md).
