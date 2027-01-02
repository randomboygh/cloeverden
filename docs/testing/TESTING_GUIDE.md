# How to check changes

Status: ACTIVE. What is covered by what — [TEST_COVERAGE.md](TEST_COVERAGE.md); how CI is built —
[CI_PIPELINE.md](CI_PIPELINE.md); the overview of the whole area — [../systems/testing.md](../systems/testing.md).
A Russian copy: [TESTING_GUIDE_RU.md](TESTING_GUIDE_RU.md).

## Preparation

Godot 4.5.1 (`godot` on PATH or `GODOT=path`). After cloning and after new assets:

```
godot --headless --path . --import
```

Without the import the HUD scripts fail with null errors that look like code bugs.

## Levels of checks

| Level | Command | Time | When |
|---|---|---|---|
| 1. Seconds, no Godot | `python3 tools/lint.py && python3 tools/doc_index.py --check` | ~1 s | after any edit; can be a hook before a commit: `git config core.hooksPath tools/hooks` |
| 2. Compilation and data | `GODOT=… tests/run_all.sh parse validate report balance` | ~15 s | any edit of code or data |
| 3. Unit tests | a topic: `godot --headless --path . --script res://tests/run_tests.gd -- topic …`; all of them: `tests/run_all.sh run_tests` (two parts side by side) | seconds; ~5 min | an edit of rules, the generator, meshes, data |
| 4. Scenarios | `tests/run_all.sh save_test server_test frame_test progress_hunting progress_metal progress_other`, then `frame_browser` alone | 2–20 min | see the table below |
| 5. Everything | `GODOT=… tests/run_all.sh` | ~20–30 min on 4 cores | before a big PR; CI does it on every push |
| 6. Browser | only in CI (`smoke`; `phone`: what a PR costs a weak phone; every night half an hour of the game, hands at random and the server with 16 players: `nightly.yml`) | 3–6 min | the client, shaders, export |

A unit-test topic is the file's name `tests/unit/<folder>/<topic>_test.gd` without the folder and `_test.gd` (no two files share a name): `-- graph properties`
runs two files. Each file prints its checks and seconds. In the tables below `run_tests` alone means all of them.

## What to run when a system changes

| What changed | Required | Plus |
|---|---|---|
| only the interface (`src/client/ui/`, HUD), the UI kit (`src/client/ui/kit/`) | 1, 2, `run_tests -- ui` | screenshots (`tools/shot.gd`), `save_test` (opens every window and tab at three screen sizes: no key left, every panel on the screen) |
| texts and languages (`lang/*.yaml`, `lang.gd`, a new key) | `python3 tools/lang_check.py --strict en,ru`, 1, `run_tests -- lang` | `save_test` (no raw `[key]` on screen), `tools/shot.gd -- <dir> --keys` after a big UI change |
| signs, paintings, gestures, chat (`placed.gd`, `picture.gd`, `gestures.gd`, `sign_window.gd`, `paint_window.gd`) | 1, 2, `run_tests -- signs net security view` | `server_test` |
| fences, gates, hatches, ladders | 1, 2, `run_tests -- fences actions plans`; climbing (`Body._climb`) also `body ropes security` | `save_test` |
| rafts and boats (`actions_boat.gd`, `vessels.gd`, `boats.gd`) | 1, 2, `run_tests -- boat body` | `save_test` |
| farming, nature, growth (`actions_farm.gd`, `actions_nature.gd`, `farm_mode.gd`) | 1, 2, `run_tests -- farming clock` | `progress_other` |
| the mods' files a server sends, the mod cache, zip import (`mod_files.gd`, `content_host.gd`, `mod_fetch.gd`, `mod_cache.gd`, `mod_import.gd`) | 1, 2, `run_tests -- mod_files content net` | `server_test` |
| a mod's data, recipes, stations, tools, materials | 1, 2 (`validate`, `report` — after an edit run `tools/content_report.gd` without `--check`), `run_tests -- content graph bundle_system properties` | `progress_hunting progress_metal progress_other` |
| hands, gathering, crafting, `world_actions.gd`, `workshop.gd`, `placed.gd` | 1, 2, `run_tests` | `progress_*`, `save_test` |
| building: blueprint, doors, windows, stairs, furniture (`plans.gd`, the things' flags in `placed.gd`) | 1, 2, `run_tests -- actions actions_water actions_placed actions_doors plans` | `save_test`, screenshots `build-*` |
| shaders, light, the cave view (`shaders/`, `src/client/view/`) | 1, 2, `run_tests -- view view_effects view_camera view_sprites view_trees`, `tests/run_all.sh shaders_android shaders_gl` (every shader drawn once on both renderers: headless does not compile them) | `frame_test`; screenshots under xvfb or `smoke` in CI |
| the generator, the world, chunks, meshes, the streamer | 1, 2, `run_tests -- generation mesher contact_shadow chunk_job shapes store` | `frame_test` and `frame_browser` (each alone, with no other processes), `save_test` |
| saves (`save_game.gd`, `world_store.gd`) | 1, 2, `run_tests -- store` | `save_test` |
| network, server, protocol, rights, anti-cheat | 1, 2, `run_tests -- net net_requests far_world sight session security request_fuzz` | `server_test` ([../security/SECURITY_TESTING.md](../security/SECURITY_TESTING.md)) |
| beasts, weather, clock, territories, skills | 1, 2, `run_tests -- wildlife clock territory skills` | `progress_*` for hunting |
| what goes every frame (light, fires, shadows, beasts on screen) | 1, 2, `run_tests` | `frame_test` |
| CI, `tests/run_all.sh`, `tools/*.py` | 1 | a run in CI |

CI runs everything all the same; the table is so as not to wait for the extra locally.

## How to read the result

- `run_all.sh` prints each check's log under the line `=== name: N s, exit code` and at the end `All passed`
  or `Failed: …`. `exit 124` — the check did not fit its limit (`limit` in the script). Printing whole logs (CI,
  `VERBOSE=1`), it repeats the failing checks' `FAIL:` and `SCRIPT ERROR` lines under `What failed:` just before
  `Failed: …`, so they are in the tail of a job's log (the GitHub API gives only its last 5000 lines).
- A `SCRIPT ERROR` line in a log is a failure, even with code 0: a runtime error cuts off a test's function.
- `ERROR: content: _test…` in `run_tests` and RID leaks at exit — deliberately broken data and an old
  harmless noise of the engine.
- `LOGS=folder` saves each check's log.

## How to add a test

- **A rule of the game** — a function `_test_<what>()` in `tests/unit/<folder>/<topic>_test.gd` (it inherits
  `tests/unit/test_case.gd`: `_check(condition, "what must be")`, a temporary mod `_write_file`/`_remove`,
  a world `_land(seed)`), a call in its `run()`. A new file is found by
  `tests/run_tests.gd` itself, after those of its `FILES`; it goes with the part `game`, one of the land or the picture
  is named in `WORLD` there. A test does not depend on order: it returns the active
  set of bundles and deletes its temporary mods (`content/_<name>/`).
- **A long scenario** (one world, steps that build on each other) — not one function of hundreds of lines:
  a list function calling named parts in order (`_test_requests` → `_test_requests_dig`, `_test_requests_chest`,
  …; a scene test's `_run` → `_run_<part>`), with what the parts share as the file's members declared above
  it. A runtime error then skips only its part, and the failure names it. A topic past ~1,000 lines gets
  files of its own named `<topic>_<subtopic>_test.gd` (`view_trees_test`, `actions_doors_test`).
- **A generative test** — `tests/unit/content/properties_test.gd`: random cases from pinned seeds, a check of what is
  always true; on a failure the seed and the step are printed.
- **A regression of a bug** — a test that fails on the old code, in the topic's file; in the description —
  what broke.
- **A scenario in the game** (`save_test`, `progress_test`, `frame_test`, `server_test`) — wait by
  `Time.get_ticks_msec()` *and* by the number of frames: on a busy machine a frame can take seconds.
  Check what a wait says (`_check(await _until(…), …)`): one that always runs out costs its whole time in every run and
  tells nobody. A player `server_test` moves over a socket walks (`_walks`): a place told farther off than a body gets in
  that time is refused.
  It reaches the HUD, the windows and the input through their public members (`hud.hotbar_strip`,
  `controls.stroke`, `bag.tap_slot(i)`, `log_page.copy_tab`; audit UI-9): when a test needs a part of a
  window that is private, make that member public (without the `_`) under a name no local in its chain uses,
  rather than reach into `_fields` — a private name stays free to change.
- **A new check of data** — in the registry's `check()` (`src/shared/content/<kind>.gd`) or in
  `src/shared/content/content_graph.gd` (then — a description in `CHECK_TEXT` of `tools/content_report.gd`);
  `tools/validate.gd` collects them all.

## How to check the game's data

```
godot --headless --path . --script res://tools/validate.gd          # everything and each bundle separately
godot --headless --path . --script res://tools/content_report.gd    # regenerate the reports
```

`validate` checks the schemas (types, limits, required fields, amounts — whole from 1), the uniqueness and
the references of ids (hard and soft), that a recipe's station is a station, that an item has the tool class,
pictures, sounds, models, textures, the atlas, eras, and the content graph of the full set: everything is
reachable from the start, there are no blocking cycles, no item without a source, no recipe that cannot be
made, no era earlier than its path, no ready blueprint that asks for what no one can make or find. Each bundle
is loaded separately with what it cannot do without. A message names the kind, the record's id and the field:
`recipes: tools:axe.at: \`tools:rock\` is no station`.
Warnings (dead ends, twins, stations of one recipe, a station and its recipes whose skill levels do not meet, long
chains, profitable circles) are printed and do not fail; `graph_test` fails if the game's own content has one about
the levels. What was found, with an explanation and how to fix it — `docs/generated/content-checks.md`.

## Diagnostics

- `frame_test` failed on idle — the line prints the chunk's measure taken right before the measuring, the walk over
  the memory (`_light_cost`) taken on both sides of it, the frame's median and the parts of the game (`player`,
  `sky`, `animals` …): one sees which part grew. All of them alike is the machine, not the code. The limit is the
  share of a chunk, but not less than `IDLE_FLOOR` / `NIGHT_FLOOR` ms (1.8 / 2.0) (on GitHub's fast machines the share
  of a chunk is less than an idle frame), and more while the machine's memory is slow (`LIGHT_SHARE` of the walk).
  Over it the scenario is played again, three times in all (`LIGHT_TRIES`), so a failure is no passing hiccup.
- `frame_test` failed on `[time: <scenario>, <what>]` — it was over in two passes one after the other: where only such
  checks (`_check_time`) fail, `run_all.sh` plays the whole test once more and fails on what was over both times. In CI
  what was over both times in `frames-first` is judged by `frames` on another machine (`SLOW_LATER`, `SLOW_BEFORE` of
  `run_all.sh`), and only what is over there too is red: that is the code, no rerun. A run that passes so has a warning
  that names it: the same name coming often is a frame grown dearer. Count the frames over in the logs of the last
  runs by the hour before calling it the machine (2026-12-29: 1 a walk had become 5 in a day of merges).
- `frame_browser` failed and `frame_test` did not — the frame does whole what a PC gives to a worker thread, so a
  phone's browser freezes there and a PC does not. The line names the frame and its parts (`world`: the land,
  `chunks`: meshes and plants, `save`): the step without a budget is in the one that grew.
- `phone` is red — its table names what grew and the log has both builds' own lines. Under the table stand the kinds
  of files that grew in the pack. The seconds to the menu are mostly the scripts of the menu's own scene compiled,
  those to the world in all the rest of the scripts, then the land and its meshes made in steps; more programs of the
  warm-up are new kinds of a shader (`docs/systems/rendering/`); a frame standing is what runs every frame, a frame
  walking that and the land streamed in. Again at home: `perf_compare.py --browser` (below, «Tools»).
- The nightly run (`Nightly`) is red — its summary names what grew an hour and the merges since the last green night are
  the suspects. The engine's memory: the sizes of the blocks that grew the most name what piles up. A block is what was
  asked for and 4 bytes, rounded up to 8: 8200 and 6152 together were pages of 256 records of 32 and 24 bytes, the
  engine's group tasks; a packed array or a string is a power of two and 16 bytes (4120: 4096 bytes of data); an entry
  of a Dictionary is 64. Some 140 more of 4120 stand there every night and are no leak: the lines of F3 the script
  itself asks for, which the journal keeps. Nor are some of the land's arrays, 8216 to 131096: they come and go by a few
  megabytes a lap. The video memory: the textures have a column of their own among the minutes; the meshes are told by
  the sizes of the buffers that grew. A thing's mesh has three of them: the places of its corners, four a face and 16
  bytes a corner, their pictures and colours, 20 bytes a corner, and the order they go in; many things in one mesh make
  a multiple of one's (the branches of a storm).
  The page's memory: a heap snapshot at the beginning and at the end, compared by constructor. Objects or nodes:
  something made anew each lap and never freed. The rows and the console are in the artifact `long-session`. Again at
  home, on a build of the PR: `long_session.mjs` (below, «Tools»).
- The nightly run's job `server` is red — its summary names the measure and the merges since the last green night are the
  suspects. A tick's work: the table tells it step by step (`Runner.took_us`; `requests` is what the players ask,
  `sending` what goes out to them), the step that grew against a green night's is the place. Long ticks: `slow tick:` in
  `server.log` says what took each. The memory: with the chunks, animals or things grown beside it, it is the land that is
  not let go (`Session.forget_far`); alone, a list kept by player, by chunk or by tick. The artifact `long-server` has the
  rows of every ten seconds and both logs. Again at home: `long_server.py` (below, «Tools»), and against main's tree on
  the same machine, as machines differ twofold.
- The nightly run's job `hands` is red — a script's error, seldom of the commit played: the hands go another way each
  night. The line `FAIL: <function> (<file>:<line>): …` names the place and the acts before it, the last one mostly the
  cause. Again at home: `TEST_SEED=<the run's number> tests/run_all.sh hands_world` (or `hands_menu`); the frames come
  otherwise, so it may take another seed, or the last acts made by hand in the editor's build. Is it a crash for
  players too? The same acts in a release build (`--export-release`, the engine without its checks): it ends with 139.
  The place is mended and gets a test of its own, as the hands may not come by for weeks.
- A scene test (`save_test`, `server_test`, `progress_test`, `frame_test`) prints `test seed: N` and seeds its rolls by its file name, so a failure repeats; `TEST_SEED=<n>` tries another seed.
- `progress_test` failed — the first `FAIL:` is the cause; after it come `made: …` of all the unfinished
  recipes. A message about the camp draws a map around (`#` — a thing, `T` — a tree), about hunting — where
  the beast fell and where the nearest carcass is at the client and at the host. A recipe of some seasons
  only (`seasons`, the snowman's winter) is started with the clock set to the first of them, then set back.
- It hangs — an error in a script with `await`: everything in `run_all.sh` is under `timeout`.
- The pitfalls of the engine — `CLAUDE.md`, the Gotchas section; of tests — the section above.

## The test files (`tests/`)

| File | What it checks | Limit |
|---|---|---|
| `run_tests.gd` + `unit/<topic>_test.gd` | unit tests by the topics of `FILES` (generation, mesher, body, shapes, view, actions, clock, wildlife, store, content, graph, bundle_system, character, session, net, security, territory, peace, plans, skills, quality, farming, boat, properties, balance, fences, signs, lang, mod_files, ui; a `*_test.gd` file that is not in `FILES` runs after them); each file inherits `unit/test_case.gd` (`_check` and helpers) and prints its checks and seconds; `-- topic …` runs only them (a name that is no file fails); `-- --part world` — the land, its meshes, the bodies in it, the picture (`WORLD`), `-- --part game` — the rest: the content, the rules, the network, the interface (in `run_all.sh` — `run_tests_world` and `run_tests_game`, side by side, both by the name `run_tests`); `properties` are generative: the bag under random actions and the graph of recipes on random sets from pinned seeds, `request_fuzz` too: a hacked client's requests ([../security/SECURITY_TESTING.md](../security/SECURITY_TESTING.md)) | 750 s per part |
| `save_test.gd` | plays, saves, starts again: digging, the place, the clock, things, the map, markers, the modules' parts, old saves; `-- --part story` — the menus before a world and a player's life in one (played, saved and read again, died in, walked through, the hints and the knowledge book), `-- --part windows` — every window at three sizes of screen, the build mode, the stations, the animals, the taps on far things (in `run_all.sh` — `save_test_story` and `save_test_windows`, side by side, both by the name `save_test`); each part has a world of its own | 300 s per part |
| `progress_test.gd` | a new world with an empty bag (of 24 places, as with a backpack): the path to every recipe through the game's own calls (what a new world does not give, a crop of a garden bed, what a storm washes up, a plant of a forest fire's burn, is put in the bag with its reason, `given …`: their own tests play those); on a failure says what cannot be got; `-- --part hunting` — only the recipes that need something got from an animal (a beast's carcass, hides, fur, bones, fat; a fish caught), `-- --part metal` — of the rest those that need ore (bars, metal tools, what is made of them), `-- --part other` — the rest (in `run_all.sh` — `progress_hunting`, `progress_metal`, `progress_other`, in CI — on three machines); ends with the recipes that took longest (`slowest: …`), for the next split; waits go both by the clock and for no fewer than 30 frames | 1500 s per part |
| `hands_test.gd` | hands at random on the game's screen, a phone's fingers and a computer's mouse by turns, for what no test has thought of: buttons and the world tapped and held, lists flung, a second finger, «back», keys, the wheel, letters, the screen turned; the button pressed least goes first. Fails on a script's error, told with the twelve acts before it: a build for players is made without the engine's checks and ends there without a word (0.6.1767). `-- --part world` — in the demo world among its things, everything known and any thing given; `-- --part menu` — from the main menu on, worlds made, left and deleted; `--seconds N` (300); `TEST_SEED=<n>` — other hands. The photo mode is left out: it reads the world's picture, and there is none without a screen. Every night (`nightly.yml`), in `run_all.sh` only by name; by hand after work on windows: `TEST_SEED=7 tests/run_all.sh hands_world hands_menu` | 600 s |
| `frame_test.gd` | plays scenarios without a screen and fails if work the size of a chunk got into one frame; the scenarios include walking, digging, the cut, a camera turn and tilt (the culling boxes narrowed again after it), a storm, crafting; idle and idle by the campfire are judged by the frame's median against a share of a chunk measured right before the measuring, and print the parts of the game's frame; the timings are noisy on a busy machine — rerun alone; `-- --no-threads` (`frame_browser` in `run_all.sh`) plays it as the browser does, with nothing made in worker threads, and checks that nothing was | 600 s |
| `server_test.gd` | the scene of a headless server in the same process on port 7791 and bots through `socket.gd`: login and refusals (version, password, a full server, no hello), the login events, chunks, a request through the socket, a cut link and a return by the device's key; the game itself enters a server (`join_url`): a world from the sent chunks, edits of cells, other players' figures with names, the server's check of movement (a jump across half the world is put back, a step — not); the goodbye, the commands who / say / kick / stop; one's own server from the menu (`LocalHost.host`: listens at once, a second on the same port — «busy», `stopped`) and the host's commands give / tp / ban / unban / whitelist; a restart of the server over a saved world, at another port — the unfinished is removed, the cell and things are the same, Anya returns to her character, Borya to his by a key of before protocol 16; a copy of the world's folder — Anya's character there too | 450 s |
| `browser_smoke.mjs` | the web build in headless Chrome as PC, as a phone (DPR 3, touches; its page left in play and the game opened once more in the same browser, which finds the engine, the first start's shaders and the player where they stood) and as an upright phone by the link `?server=` («Character», then the «Join» screen, an unsuccessful login; then its page is killed and the report of that is sent, GitHub's page answered by the test: `reportAfterCrash`); the screen kept on by the browser's lock on the PC and by a film on the phone (`keptOn`); a machine for each; fails on SCRIPT ERROR, SHADER ERROR, Parse Error and `Invalid call/access/get/set`, prints the loading time and a snapshot | in CI |
| `web_programs_test.mjs` | the page's scripts that decide which shader programs the browser builds and when (`tools/web_programs.js`) and keep them for the next start or take those that come with the build (`tools/web_texts.js`, `tools/first_programs.mjs`), with a stand-in for WebGL and for the browser's store in Node: nothing of a program put off reaches WebGL while others are asked for, no question is asked on the way, what the engine set of it is done once it is built; behind the menu one at a time, the lightest first; the last start's from the first frame, each the engine's as it asks, the set after an update, another setting and in play; a loading left, a program refused, a page that died, a lost context | a second (CI's `lint`) |
| `web_draft_test.mjs` | the page's draft of the files not saved yet (`tools/web_draft.js`) and the browser's store as `tools/web_patch.py` patches it, with a stand-in for the engine's files, IndexedDB and localStorage in Node: a page left before, during and after a pass to the store, a pass that fails, an older draft, a folder moved, no room, a torn draft | a second (CI's `lint`) |
| `web_cache_test.mjs` | the page's script that keeps the engine's wasm and the game's pack on the device and asks for the changed parts alone (`tools/web_cache.py`, `web_cache.js`), with a stand-in for the browser's Cache Storage and the network in Node: a first start, the next one, an update of the engine's script alone, a new wasm, a cache of versions before, a download cut off, no store; an update of the pack in parts, from the page and from the running game, parts the site has no more, another build there by now, a part spoiled or half a pack in the store | a second (CI's `lint`) |
| `run_all.sh` | `parse`, `validate`, `report` (freshness of the content reports), `run_tests` (its two parts), `save_test`, `progress_hunting`, `progress_metal`, `progress_other`, `server_test` in parallel, each with its own `user://` (`XDG_DATA_HOME`), the unit tests each in a copy of the tree (`copy_tree`: their temporary mods are in it alone), then `frame_test` alone and `frame_browser` (the same without worker threads) alone; `GODOT=path`; names as arguments — only them (`progress_test` — the whole path in one run); `LOGS=folder` — logs there; in Actions — a table into the run's summary and `::error`; a check that passes past 3/4 of its time limit is warned of (`::warning` in Actions) | — |

The lines `ERROR: content: _test…` in the output of `run_tests` are deliberately broken data of the loader's
checks; the warnings about RID leaks at the exit of `save_test` and `progress_test` are old and harmless.

## Pitfalls of tests

- Tests of behaviour in time wait by `Time.get_ticks_msec`, not by frames: in CI the frames are very fast. A
  frame's flag counted before the state's update is stale in that frame.
- Wrap a headless run in `timeout`: an error in a script with `await` can leave Godot hanging (the scene
  tests give up by themselves 30 s after a script error with no new check).
- `--check-only --script res://x.gd` only parses the script.
- `tools/shot.gd` and `tools/profile.gd` write `user://settings.cfg`; the scene tests read their own
  `user://test_settings.cfg` (`Settings.path`, deleted at the start of a test) and the knowledge book's marks
  `user://test_book.cfg` (`BookMarks.path`, deleted too), the biomes known `user://test_biomes.json` (`KnownBiomes.path`), `server_test` —
  `user://test_server.cfg` (`Config.file`), so the tools no longer change what the tests play.
- A runtime error of a script cuts off only its own function, and the test goes on without the checks after
  it: `run_tests.gd` and the scene tests count each such error as a failure (the `Logger` of
  `tests/script_errors.gd`), so the exit code and the last line show it also in a run by hand; `run_all.sh`
  also fails a check whose log has `SCRIPT ERROR`.
- The unit files of a part share one process. After each file `run_tests.gd` puts back the static settings it left
  changed (`KEPT`: `Content.strict/live/…`, `Lang.code/watching`, `Settings.path/testing_unlocked`,
  `PixelView.up/…/box_views`, `Journal.path/…`; the table of a language left in the `TranslationServer`, which
  crashes the engine on its way out, `Lang.drop`), prints `<file>: left … changed, put back` and reads the mods
  again if they were touched; a file still restores what it changes itself. Temporary mods go to
  `content/_<name>/` (git ignores `content/_*/`); the runner removes leftovers at its start, after each file and
  at its end, and only it (`Content.test_mods`) lets the scan read `_` folders, so `validate` or `report`
  running beside it never sees them. Two runs of `run_tests.gd` by hand in one checkout remove each other's, and
  `server_test` beside one counts them among the server's files: `run_all.sh` gives the unit tests copies of the tree.
- Randomness: the rules in `src/shared/game/` roll through `dice.gd` (`Dice.unit/between/below/angle`, and
  `Dice.fresh()` for a rule object's own generator: Wildlife, Clock, Fishing, Storms, traps, bots); `lint.py`
  rejects a bare `randf()`/`randi()` there and an RNG not seeded on the next line. `run_tests.gd` reseeds the
  dice (and the global generator) with the file's name before each file, so a unit test's rolls repeat on every
  run, whatever ran before it; a test that needs particular rolls still seeds its own (`life.rng.seed = N`).
- The four scene tests extend `tests/scene_case.gd`: `checks`, `failures`, `_check`, the error count and a
  watchdog (quits with 1 when no check comes for 30 s after a script error, where the awaited `_run` died).
  A scene test ends with `_finish()`, never a bare `quit()`.
- One scene of a scene test alone while it is being written (`save_test`: ~20 s instead of minutes): a script outside the
  repo that `extends "res://tests/save_test.gd"` and whose `_run` is `WorldStore.new(ROOT).erase()`, `main = await
  _start()` (for the part `windows` both are `main = await _start_settled()`), the scene and `_finish()`; the part it is
  in still runs once before the push. A scene takes away what it set down: the next ones build on the same ground.

## Tools (`tools/`)

- `lint.py` — seconds, no Godot: no `class_name`, autoloads, plugins; trailing spaces, CRLF, the end of a
  file, conflict markers; no `get_meta` with a null default (it errors when the meta is not set); the paths
  `load("res://…")` and of scenes' resources exist; Python compiles, shell
  — `bash -n`, the scripts for Node and the page — `node --check`, JSON and workflow are parsed. `parse_check.gd` —
  compiles every script (also those that no test loads) without creating objects. `hooks/pre-commit` —
  `lint.py` and `doc_index.py --check` before a commit, turned on by `git config core.hooksPath tools/hooks`.
- `shader_check.gd` — draws every shader once and fails on any the renderer does not build, `shaders_android` on
  Android's (Vulkan, by a copy of the engine with the shaders the APK gets, `android_patch.py`), `shaders_gl` on the
  browser's and the PC's (in CI too). On Android's it also looks over the
  programs the shaders are built into by Vulkan's own rules: one that breaks them is drawn right here and may be drawn
  anyhow by a phone. Then it looks at one picture: the plants' cards with their edges in the middles of pixels, none of
  which may show a texel outside its own plant. Needs a screen and Mesa's drivers: `apt-get install xvfb
  mesa-vulkan-drivers libgl1-mesa-dri` (a cloud session has them), and `spirv-tools` for the programs (without it that
  part is left out, with a line that says so).

- `validate.gd` — the check of all mods' data (in CI too): schemas, references, each bundle separately, the
  sounds' files, pictures, textures, models, the reachability of recipes, the place in the atlas; names
  against the rules it prints as warnings, without failing.
- `shot.gd` (+ `shot/shots.gd` — the table of shots, `shot/places.gd` — places and scenes) — screenshots
  without a GPU: `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3
  --resolution 1280x720 --script res://tools/shot.gd -- <folder> [--phone] [names]` (slow, in the background;
  the shots share one world, a shot with an edit of cells returns them; `ground-*` — in the test world;
  `place` with a biome's name puts the player in its middle, not on the near edge, `places.inland`). The tool is a
  chain of parts (`shot/shot_base.gd` ← `shot_draw` ← `shot_hands` ← `shot_touch` ← `shot_scene` ← `shot_acts` ←
  `shot_screens` ← `shot_bag` ← `shot_build` ← `shot_menus` ← `shot_company` (other players in a clip) ←
  `shot_build_clip` (building inside a clip) ← `shot.gd`, TEST-3): `_run` takes each shot as a row
  of steps (`_set_sky`, `_go_to_place`, `_lay_out_ground`, `_set_view`, `_settle`, `_act`, `_show_overlays`,
  `_open_screens`, `_open_bag`, `_build_and_farm`, `_gesture_and_death`, `_open_setup_and_menus`,
  `_take_pictures`, `_clear_after`); a new shot key goes into the step of its family. What shows only under a finger
  is shot with the press kept (`_finger`, a touch or the mouse's button; let go by `_clear_after`), not with a stroke
  put into the controls: that one ends at the next frame, and the picture shows what the release left.
- `promo/make_promo.py` (+ `promo/promo.json`) — the game's presentation from the shots `promo-*`: `shoot`
  renders them (four runs of `shot.gd` at once, `--fixed-fps 30`: clips at the game's own pace), `build` makes the
  teaser (16:9 and 9:16; a shot's `tall` keys set the narrower view), the screenshots, the key art and the GIF loops
  with Pillow and ffmpeg ([tools/promo/README.md](../../tools/promo/README.md)).
- `map.gd` — the map of the terrain round the spawn from above; `profile.gd` — the time of each module of
  the frame headless and the draw calls under xvfb (`-- spikes` — one-off actions); `bench_gen.gd`,
  `bench_mesh.gd`, `bench_edit.gd`, `bench_turn.gd` — measurements; `bench_content.gd [bundles]` — reading and
  loading the mods' data, the registries and the graph, now and with an invented mod added.
- What a change costs, against main: `perf_compare.py <godot> . <main tree>` runs `perf_probe.gd` by turns in both
  trees (the CI job `perf`: the data, the chunks, the start, a frame standing and a frame walking);
  `perf_compare.py --browser <web build> <main's web build>` plays both builds in headless Chrome slowed down to a
  weak phone (`perf_browser.mjs`, the job `phone`; needs `playwright-core` and `CHROME_PATH`, some seven minutes;
  one build alone: `node tools/perf_browser.mjs <web build> [seconds of walking]`, `PERF_TELL=1` shows its console).
- What grows with the time played: `node tools/long_session.mjs <web build> [minutes] [folder]` (the nightly run; the
  same needs, half an hour, less than 20 minutes is too short to tell). Both scripts start and walk the game by
  `browser_game.mjs`.
- How the server bears many players: `python3 tools/long_server.py <godot> [laps] [folder]` (the nightly run, 43 minutes;
  `LAP=60` with 3 laps is a try of 5 minutes: it tells how the server keeps up, not what grows). Its players:
  `server_bots.gd`.
- Assets: `make_sprites.gd` (the player and the tools held; the animals: `art/animals/README.md`), `make_models.gd`, `make_icons.gd` (the items' icons in the style of the user's reference sheets:
  `art/icon_art.gd` holds the ramps, the outline and the interface's pictures, its parts `art/icon_nature_art.gd`,
  `icon_material_art.gd`, `icon_tool_art.gd`, `icon_wear_art.gd` (also the bare hands and the empty slots of the character),
  `icon_build_art.gd` the pictures), `make_textures.gd` (the drawing tools in
  `art/*.gd`), `make_sounds.gd` (the bricks in `sound/synth.gd`) — make only the named ones (`-- <name> …`),
  everything at once only with `-- --all`: what was drawn by hand is overwritten too; `sheet.gd` (the player's
  sheet to PNG); Python with Pillow: `make_icon.py` (the icon and `assets/web/`; the `og:` tags of the link
  preview are in `html/head_include` of the preset `export_presets.cfg`), `make_splash.py` (the splash); both
  write the game's name from `project.godot`; `rename.py "Name"` — rename the game
  ([RENAMING.md](../RENAMING.md)), `make_plant_art.py` (bark, plants, fruit of the new
  plants). What is drawn can be corrected by hand.
- `build_info.py` — the version and «What's new» for the build (CI); `web_patch.py` — the patch of the web
  build for sound, the phone's keyboard, its screen kept on, a fault of the engine's 2D renderer and the shaders built
  beside the world and before it (`web_programs.js`, `web_texts.js`) and the files not saved yet as the page goes (`web_draft.js`; CI, after export); `first_programs.mjs` — the shader
  programs of a player's first start put beside the web build (CI, last of all: it plays the build in headless Chrome;
  needs `playwright-core` and `CHROME_PATH`; a build without them only starts slower the first time, and the smoke test
  says so); `android_patch.py` — the engine's
  shaders in the APK's template (CI, before the export, [android.md](../systems/android.md)); `web_cache.py` — after
  the web's patch: the
  engine's files get a name by content (`engine-<hash>.*`), and the page itself (its own `fetch`) keeps the wasm in the
  browser's Cache Storage, so after a deploy a phone does not download 9 MB of engine again. It is kept under a name of
  its own bytes (`wasm-<hash>`): a change of `index.js` by `web_patch.py` renames all the engine's files and leaves it
  there (a new wasm — a new name, the old cache is deleted; the service worker of #304 is removed: because of it the page
  waited 10 s, `engine.sw.js` now only deletes itself). The game's pack is kept too (`pack-<hash>`), and after an update only what changed in it is downloaded: the tool
  cuts it into some 1600 parts named by their bytes (`parts/<hash>.pck` on the site, their list in the page), and the
  page (`web_cache.js`) puts the new pack together of the parts it has and those it asks for: 0.6 MB between two versions
  in a row, 10 of 28 after a day of them (2026-12-29); `index.pck` stays for a first start and for when anything is amiss; `doc_index.py` — the index of scripts for `docs/` and the
  check of paths in documents (`uses` sees both the `.tscn` scenes and the scripts that load them);
  `content_report.gd` — reports on content from the loaded data: the registry of entities
  `docs/generated/content-index.md`, the graph `content-graph.md`, the registry of recipes
  `content-recipes.md`, what the checks found `content-checks.md` (`-- --check` — only check freshness, CI
  runs it so). `balance_report.gd` — the balance tables `docs/balance/GAME_BALANCE_TABLES.md` from the same
  data and the rules' formulas (tools, tree × axe × skill, cells, beasts, PvP, skills, stamina, price and
  term, the price of a step of progress — counted by `balance_steps.gd` —, ready blueprints, food; `-- --check` —
  freshness); run it after editing tools, trees, materials, creatures, skills, recipes, ready blueprints.
  `start_check.gd` — the starts of new worlds over many seeds, kinds of world and biomes: in how many a place fit for one
  is found, how far water, clay, woods and food are, how long the search takes; run it after a change of the biomes, the
  climate or the start's numbers (about a minute for 20 worlds; `-- --kinds 0 --biomes taiga --rows`: only those, every start).
- Smaller ones, each with its use in its first lines. Looking: `cave_map.gd` (the caves of a patch of land),
  `escape_map.gd` (places a body falls into and cannot walk out of), `music_preview.gd` (pieces of music to WAV).
  Making: `make_paintings.gd` (the pictures canvases come with), `make_sown_art.gd`, `make_curio_art.py`,
  `make_dye_art.py` (plants, curiosities, the dyes' sources), `make_nes_lut.py` (the colours of «8 bit»), `tree_fit.gd`
  (a tree's `look.yaml` from its 3D looks); `hand_art.gd` keeps them all off what was finished by hand. The build:
  `content_cache.gd` (the mods' YAML parsed ahead), `script_order.gd` (the order the menu loads the scripts in),
  `shader_names.gd` (the engine's names for the shaders' programs). CI and the repository: `docs_only.py` (does a merge
  need a release), `release_notes.py`, `prune_releases.py`, `readme_news.py` (the README's news, called by
  `doc_index.py`), `library_check.py` (what is out of order in the project's library).
