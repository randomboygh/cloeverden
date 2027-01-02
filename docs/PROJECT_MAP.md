# Project map

Status: ACTIVE. The full list of scripts with their purposes: [generated/code-index.md](generated/code-index.md).
A Russian copy: [PROJECT_MAP_RU.md](PROJECT_MAP_RU.md).

## Folders

```
project.godot            engine settings: the main scene, the stage version, global shader parameters
export_presets.cfg       export presets: Web (html head_include with loading styles), Windows Desktop, Linux, Android
default_bus_layout.tres  audio buses (the web build copies them at start: new buses only here)
scenes/start.tscn        the scene the game starts with: the main menu alone (src/client/start.gd); main.tscn — the game: the Main node with src/client/main.gd; server.tscn — the scene of a server from the terminal (--server)
src/shared/              the world and the rules of play; the server runs them; loads nothing from src/client/
  content/               the mod loader (content, yaml, mods) and the registries of data kinds
  world/                 cells and chunks, ground shapes, the layout and the generator, saves on disk, grass, snowdrifts (where they lie, what bodies stand on), the test world
  game/                  rules and the session: bag, strength, warmth, skills, character, body, the hands' actions, felling, blueprint, things on cells, crafting, clock, weather, storms, beasts, fishing, commands, territory, fights
                         a folder per topic; at its root only the session, the common rules (rules.gd), sweep.gd and dice.gd:
    hands/               what the hands do to the world (world_actions.gd and its parts actions_*), felling, fishing, crews, kites
    beasts/              wildlife and its parts, the farm yard, dogs, riding, hives and wasps, the beasts' ways
    placed/              things on cells (placed.gd and its parts), their loads and stock, rooms, vessels, sacks, camps, sunken boats, treasure, decay
    plans/               the blueprint
    craft/               the workshop, the queue of crafting, quality, mastery, marks, whetting
    player/              the character, the body, strength, warmth, skills, knowledge, the bag, sight, cards
    nature/              the clock, the calendar, storms, forest fires, ice, dew, meteorites, eclipses
    people/              teams, territory, fights, duels, trades, gestures, music, books, notes, pictures
  net/                   the client–server protocol: kinds of requests, messages to bytes; loads only content/
  log/                   the game's journal: entries with levels and categories, the run's file, the engine's messages (journal.gd, journal_logger.gd); loads nothing
src/server/              the server side: the node with the tick and generation under the tree's root (runner.gd), the player's character (player.gd), its link with events (player_link.gd), requests to the rules (requests.gd, a chain of parts requests_base ← requests_hands ← requests_things ← requests_plans ← requests_bags ← requests_social ← requests), the server over the network (server.gd, a chain of parts server_base ← server_access ← server_accounts ← server_mods ← server_commands ← server_handshake ← server: port, login, links, commands; server_main.gd — the root of the server scene, config.gd, console.gd, tunnel.gd — access from the internet through cloudflared, test_commands.gd — «/test»: bots and another world on any server; server_bot.gd — a bot the server plays itself (on a phone); playtest_host.gd — the term of a test server; cheats.gd — cheats; content_host.gd — the mods' files a server gives; real_weather.gd — the real weather; test_mod.gd — the test mod of a server); loads only src/shared/
src/client/              the picture, input and sound of this device; main.gd, start.gd (the menu's own scene, before the rest of the game is compiled) and rest.gd (loads it behind that menu), save_game.gd (its first part save_choice.gd: which world is played), map_keeper.gd, away.gd, mod_reload.gd
  common/                the helpers every client folder loads, loading no other client folder: the UI style and the icons' drawings (ui_icons_later.gd, read by path; the few the menu's own scene draws: ui_style.gd ← ui_icons.gd), the phone's buzz (vibration.gd, thunder_shape.gd), its tilt (tilt.gd), the clipboard (clipboard.gd), the phone's sharing (share.gd), the marks of sounds' directions (sound_marks.gd), the 3/4 view's arithmetic (pixel_view.gd), the atlas of materials (pixel_textures.gd), the pictures of things (item_icons.gd), the words of a death (death_words.gd); the folders' order is in ARCHITECTURE.md
  world/                 chunks on screen: the streamer, meshes (cells, slopes, water, trunks), grass and crowns, snowdrifts, tracks, the roof map, the cave view by layers (cave_layers.gd), the fog and clouds over the edge (edge_haze.gd)
  view/                  projection, camera, sky and light, fires and shadows, effects (a chain of parts effects_base ← effects_weather ← effects_fires ← effects_sparks ← effects), rays, voxel models, the player and its sheet, other players, land marking, shader warm-up
                         a folder per topic, nothing at its root:
    camera/              the camera, its tilt and the screen's effects (crt, tilt_shift, the view under water)
    light/               sky, lights, the shadows of fires and flocks, sun rays, eclipses
    effects/             effects.gd and its parts, snow, rain, ash, leaves, steam, splashes, blows
    models/              voxel models and their parts, boats, banners, signs, paintings, mirrors, the cards' and dishes' models
    figures/             the player, other players, their sheets, hands and outline
    marks/               marks on the ground: aim, land, blueprint, the way back
    shaders/             the shaders' warm-up and queue, what the world needs ahead, the frame's debug toggles
  input/                 keys, mouse, touches, the cursor frame, joystick and buttons
                         at its root the controls (controls.gd and its parts), the keys and the cursor; the rest by topic:
    building/            the build mode, the blueprint, carrying, copies, the farm mode
    work/                work with the hands: digging, fields, hauling, the locked action, weapons, a tool chosen by itself
    pilot/               walking by itself: to a tap, a mark or a player, the way search, the autopilot, the bot
    touch/               the stick, touch buttons, camera gestures, presses on things
  game/                  the client's parts of systems: the player's character, gathering, things and beasts on screen, map markers, the blueprint where it will stand (plan_view.gd), what was seen of others (seen.gd), the players hidden (hidden.gd)
  net/                   the connection to the server (connection.gd), the socket to a server over the network (socket.gd), joining, leaving and hosting a server (server_link.gd), the server inside the game (local_host.gd — the only one that loads src/server/), copies of the world (remote_gen.gd: chunks from the server), of the workshop, things on cells, the clock and beasts (mirror.gd, remote_*.gd), recent servers (server_list.gd), the mods' files taken from a server (mod_fetch.gd, mod_cache.gd), the playtest server (playtest.gd)
  audio/                 buses, the ear, nature, steps, voices, music
  ui/                    the interface, a folder per part; nothing lies at its root:
    menu/                the main menu's scene, «New world», the lists of worlds, loading
    server/              creating and joining a server, its card, backups, load, fights
    character/           the character's page and creator, the effects on the body, files of characters
    bag/                 the bag window, crafting, stations, chests
    book/                the knowledge book, the cards of things, collectible cards
    things/              the windows of things: books, notes, signs, mirror, paintings, instruments, a sack
    map/                 the minimap, the big map, their layers and marks
    people/              other players: team, land, trade, chat, duels, gestures
    hud/                 the screen of play: the panel, buttons, messages, hints, death and sleep
    photo/               the photo mode
    settings/            the settings (settings.gd, a chain of parts settings_base ← settings_store ← settings_apply ← settings_fullscreen ← settings_playtest ← settings; settings_menu.gd draws them, a chain too: settings_menu_base ← _options ← _test ← _files ← _debug ← _changes ← _list ← settings_menu), «Quality → Auto», keys, the consent, files of the device, a mod's zip (mod_import.gd)
    debug/               «Testing» and «Debug»: performance, statistics, reports, logs
    bench/               the benchmark
    editor/              the editors of the main menu's page «Editors»: the content editor (stage 2), models, music, pictures, books, the character, and the works kept on the device
    kit/                 the UI kit: ready parts of windows (window, buttons, fields, tabs, scrolling, «‹ ›» rows, two taps, the strip of cells, the list a hold opens, the dots of what is not seen)
shaders/                 3D shaders (the shared common.gdshaderinc), colour correction, the map, the interface
content/<mod>/           mods: mod.yaml, README, bundle folders with bundle.yaml, data/, sprites/, icons/, models/, textures/, sounds/, lang/ (translations); common/ shared assets
assets/                  the font, the splash, interface icons (ui/), the web page's icons (web/, not imported), the server's start scripts the PC release carries with the example of its settings and the Dockerfile (pc/: `run-server.sh`, `run-server.bat`, `server.example.cfg`, `Dockerfile`, not imported), the apps' icons (app/: Android, Windows), `nes_lut.png` (the 8 bit screen effect's palette), `fish_splashes.png` (the frames of the fish's splashes, `tools/art/animals/splashes.py`), `fishing_float.png` (the poses of the four floats, `tools/art/animals/fishing_float.py`), `snowflakes.png` (the near flakes of the falling snow, `tools/art/snowflakes/`)
tests/                   headless tests (run_tests + unit/<topic>/, save, progress, frame, server), the check in a browser, run_all.sh (all the checks)
tools/                   lint (lint.py), compiling all scripts (parse_check.gd), the pre-commit hook (hooks/), the library check (library_check.py), the validator, screenshots (shot + shot/), the game's presentation and the weekly video (promo/), the map, benches, the profile, makers of pictures, sounds, icons (hand_art: what they leave), what an export carries besides the project (content_cache.gd: the mods' data parsed; script_order.gd: the scripts in the order the menu loads them), what is changed in an exported page (web_patch.py; web_programs.js and web_texts.js, the page's own scripts, web_cache.py and web_cache.js, what the browser keeps of the engine and the pack, first_programs.mjs, the shader programs put beside it for a first start); art/, sound/
  art/                   the generators of pictures (make_*: sprites, icons, models, textures, paintings, plants, the splash) and, a folder per topic, the drawings kept as data with the generators that read them (animals/, trees/, plants/, icons/, voxels/, player/, things/, …)
.github/                 CI (workflows/build.yml), the long game every night (workflows/nightly.yml), the test server (workflows/playtest.yml), the Godot setup (actions/godot), the PR template, the form of a crash's report (ISSUE_TEMPLATE/crash.yml, filled by the game: `run_report.gd`)
docs/                    this documentation (history/ — what is over: audit/ reports of audits, plans/ finished and dropped plans, reports/weekly-audits/ — the weekly audits and open issues, TECH_DEBT.md — technical debt and where the plans are, balance/ — the balance model and tables, testing/ — how to check and CI,
                         security/ — the threat model, protocol defence, command rights, anti-cheat, security tests,
                         media/ — the README's pictures, not imported: the presentation's key art, GIF loops and screenshots, the weeks' videos with their posters (weeks/), the icons of the week in brief (icons/, generated),
                         readme/ — the README in the game's other languages (README.<lang>.md; the English one at the root is the main one))
ROADMAP.md               what is planned, told to players (the README links to it)
```

In detail by layers and links: [ARCHITECTURE.md](ARCHITECTURE.md); by systems: [SYSTEMS.md](SYSTEMS.md).

## Key files

| File | Why it matters |
|---|---|
| `src/client/main.gd` (← `main_base`, `main_scene`, `main_loading`, `main_world`, `main_frame`) | builds the scene and all modules, runs the frame; modules get Main as `game` |
| `src/shared/content/content.gd` | the mods' data: the schemas of all kinds (`content_schema.gd`, a file a kind in `src/shared/content/schema/`), reading and checking fields (`content_fields.gd`), mods and bundles on disk, dependencies (`content_mods.gd`), loading a set and patches |
| `src/shared/content/materials.gd`, `items.gd` | the most used registries (over 100 dependent files, `python3 tools/doc_index.py uses <path>`) |
| `src/shared/world/world_data.gd` | the world, its cells and shapes (some 200 dependents) |
| `src/shared/world/world_gen.gd` | the generator by stages and jobs |
| `src/client/world/chunk_streamer.gd` | what is built and when in a frame: budgets, the slice of levels |
| `src/shared/game/hands/world_actions.gd` | everything the hands do to the world (parts by topic — `actions_*.gd`, see [systems/interaction.md](systems/interaction.md)) |
| `src/shared/game/session.gd` | the world session: the rules over the world, players, the tick (what the server runs) |
| `src/shared/net/protocol.gd` | the protocol: kinds of the client's requests to the rules and messages to bytes |
| `src/client/save_game.gd` | when and what is saved (conversions of old saves — `world_store.gd`); the player's map, in any world — `map_keeper.gd` |
| `shaders/common.gdshaderinc` | shared shader code: the 3/4 shear, light, the roof; `ground`, `lamp_shadows`, `layers.gdshaderinc` hold the parts only a few shaders read |
| `tests/run_all.sh`, `.github/workflows/build.yml` | all the checks locally and in CI |

## Where to put new things

| What | Where |
|---|---|
| A rule of the game (what the server decides) | its topic's folder of `src/shared/game/` (world data — `src/shared/world/`, loading data — `src/shared/content/`) |
| A new client request to a rule | the kind and args in `src/shared/net/protocol.gd`, a branch in `src/server/requests.gd`, a `game.net.request` call on the client ([systems/network.md](systems/network.md)) |
| How to show, ask for or sound it | the layer's folder in `src/client/`, in `view/` and `input/` the topic's folder there (never a folder called `build`: git ignores it) |
| A line for the log | `Journal.info/warn/error/debug(category, text, detail)` (`src/shared/log/journal.gd`), never `print` (lint): [systems/logs.md](systems/logs.md) |
| A new system | a new module script; Main creates it and passes itself as `game`; a row in [SYSTEMS.md](SYSTEMS.md) |
| Numbers and records of content | the mod's YAML and the kind's schema in `src/shared/content/schema/`, not code constants ([DATA_MODEL.md](DATA_MODEL.md)) |
| A new creature, plant, tool, biome | a bundle folder in its mod (`content/animals/<name>/` …), see the mod's README |
| A 3D shader | `shaders/`, with `#include "res://shaders/common.gdshaderinc"` ([systems/rendering.md](systems/rendering.md)) |
| A test of a rule | `tests/unit/<folder>/<topic>_test.gd`, found by `tests/run_tests.gd` itself; a generative one — `tests/unit/content/properties_test.gd` ([testing/TESTING_GUIDE.md](testing/TESTING_GUIDE.md)) |
| A development tool | `tools/` (drawing tools — `tools/art/`, sound — `tools/sound/`) |
| The source of a drawing (frames as rows of letters, a generator in Python) | `tools/art/<topic>/` with a README of its commands and `.gdignore` (Godot neither imports nor exports it); never only in the library |
| A picture or sound made or finished by hand | its bundle's `hand` list (`bundle.yaml`, `mod.yaml`, `assets/hand.yaml`): the generators leave it as it is (`tools/hand_art.gd`, `tools/hand_art.py`) |
| A window or an interface element | from the parts of the kit `src/client/ui/kit/` ([systems/ui.md](systems/ui.md), «UI kit»); a new shared part goes into the kit and into the «Interface gallery»; a new window goes into its part's folder of `src/client/ui/` |
| An interface picture | `assets/ui/` |
| A document about the code | `docs/` (a system — `docs/systems/`) |
| Game design, a decision, a task | the library: `plan/design/`, the journal in `plan/decisions/<topic>.md` (its list in `plan/decisions.md`), `plan/backlog.md` |
| A screenshot | the library: `cloeverden-builds/<section>/<topic>/` and a row in the section's README |
| A finished video of the week | the library, and a light copy for the README: `tools/promo/week_media.py`, a line in [WEEKLY_NEWS.md](WEEKLY_NEWS.md) |

New top-level folders are not created without need.

## What not to read without need

- `.godot/`, `*.import`, `*.uid`, `build/`, `build_info.json`: caches and the build, not in git.
- `content/**/sounds/*.wav`, `content/**/*.png`, `assets/`: binary assets; `tools/make_*` make them, except those a `hand` list names.
- `tools/art/animals/`, `tools/art/trees/`, `tools/art/ground_marks/`, `tools/art/cards/`, `tools/art/board/`: the drawings as data and their generators (their READMEs say what each makes).
- `tools/art/make_sown_art.gd`: the crops sown from the wild plants' seeds (`sown_<plant>`, four stages from the wild plant's picture) and their seeds' models.
- `tools/art/icons/icon_art.gd` with its parts `tools/art/icons/icon_*_art.gd` (nature, materials, tools, wear, build; `icon_layer_art.gd`: pictures laid of several drawings, a heap of seeds under its plant, a cup with its herb): the items' icons, drawn by `tools/art/make_icons.gd`.
- `tools/art/voxels/voxel_trophy_art.gd`: the beasts' trophies, small as they lie and hang in a frame, and as large as their icons (`icon_trophy_art.gd`) on a trophy board.
- `tools/art/voxels/voxel_insect_art.gd`: the insects caught with the net (letter grids), the net and the cork back of a case for them (backlog 2г item 12).
- `tools/art/things/painting_art.gd`: the pictures canvases come painted with, written into their `canvas.picture` by `tools/art/make_paintings.gd`.
- `tools/art/make_*`, `tools/art/{icons,voxels,player,things}/`: asset drawing tools, big tables of pixels (the animals are drawn in `tools/art/animals/`).
- `src/shared/world/test_ground.gd`: the test world's sites, needed only for them.
- `src/shared/world/test_showcase.gd`: the test world's grounds of v0.3 and later, its paths and signs.
- `src/shared/world/test_manor.gd`: the test world's manor, a big furnished house with a yard (the last part).
- `tools/shot/places.gd`, `tools/shot/shots.gd`: the places and the table of screenshots.
- `tools/shot/shot_*.gd`: the parts of `tools/shot.gd` (a chain, `shot_base` first; see `docs/systems/testing.md`).
- `tools/art/vitals/`: the pictures and digits of the state's panel (`assets/ui/state_panel.png`).
- `tools/art/biomes/`: the biomes' pictures of the page «Start» of «New world»: the spots (`spots.json`), their shots in the game (`shoot.gd`), the pictures made of them (`pictures.py`).
- `tools/promo/`: the game's presentation (teaser, screenshots, key art, the GitHub page's GIFs) made from the shots `promo-*` by `make_promo.py` after `promo.json` (its README has the commands); the weekly 9:16 video of the week's novelties by `make_weekly.py`, a week a pair of files in `tools/promo/weekly/` (`<date>.json` scenes and captions, `<date>.gd` its shots, `tools/shot.gd --shots`), and its copy for the README by `week_media.py`.
- `assets/fonts/PressStart2P.ttf`, `assets/fonts/OFL.txt`: the font and its licence.
- In the library: `plan/history/` (the history of closed topics), `cloeverden-builds/` (pictures), `uploads/`.
