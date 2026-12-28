# Project overview

Status: ACTIVE, checked against the code on 2026-12-28 (#1991). A Russian copy:
[PROJECT_OVERVIEW_RU.md](PROJECT_OVERVIEW_RU.md).

## The game

Cloeverden is a meditative survival sandbox: a big procedural world of levels in 3D pixel art seen at 3/4,
one character, gathering, crafting, building, a living world with beasts and seasons, teams, territories
and PvP on a server. It runs in the browser and on PC (Windows, Linux) and Android; multiplayer goes
through its own authoritative server (the same executable, decision 153). The idea: `plan/design/overview.md`
and `plan/design/mvp-design.md` in the library; what is done by area — `README.md` in the root.

## State

- Stages 0 (the technical prototype), 1 (the MVP) and 2 are closed, stage 3 «The depth of the world» is going, see
  `plan/mvp.md`. The browser build: https://randomboygh.github.io/cloeverden/ (built from `main`), the Android and
  PC builds — the GitHub releases `v<stage>.<PR>`, one per merge that changes the game (`<stage>` is
  `config/version` in `project.godot`).
- The world: without an edge, made from noise by a generator whose numbers are data (`terrain.yaml`): mountains,
  caves of several kinds, rivers, swamps, a sea to dive in, biomes as data; time, seasons, weather, sky phenomena,
  fire that spreads, ditches that carry water.
- The character: a bag and worn bags, clothes, strengths (satiety, water, vigour and sleep, body warmth and
  getting wet), illnesses, death and the way back to one's things, skills, cards found in the world, a book of
  knowledge.
- Work: digging, chopping, mowing, gathering, fishing, hunting, farming by seasons and moisture, crafting at
  stations with a queue, food that spoils, light as a consumable, the quality of things 1–100, music on
  instruments.
- Building: a mode of its own with a palette and shapes, doors, furniture, fences, ready blueprints
  opened by the skill, copies of what stands, warm closed rooms, buildings that wear and crumble with nobody by
  (decision 191).
- Beasts and fish with their own lives (homes, young, fear of fire, hunting); some are tamed, kept in a yard
  (hens, sheep, goats, cows), ridden or loaded (horses, donkeys, camels), a dog, a raven. Rafts and boats.
- Multiplayer: a server by the same executable (decision 153), on a PC or an Android phone, a tunnel from the
  internet, single player through a server in the same process; one character on all one's devices by a code
  (decision 245); teams, land plots with rights, trade, duels, PvP by the server's modes.
- Mods: everything above is data in bundles that switch off; one's own mods lie beside the game or in the app's
  folder, a server sends its own to those who join, an editor in the game makes them
  ([systems/content.md](systems/content.md)).
- How many records of each kind there are is counted in [generated/content-index.md](generated/content-index.md),
  not here.
- Not there: scripts in mods, weather as data, people of the game's own to talk to with a story (the travellers of
  camps are all there is); experiments in crafting were cancelled (decisions 181, 202). What is planned —
  `plan/mvp.md` and `plan/backlog.md` in the library, in a player's words [`../ROADMAP.md`](../ROADMAP.md).

## Technology and limits

- Godot 4.5.1, the GL Compatibility renderer (WebGL 2), web export without threads, pure GDScript: scripts
  are connected by `preload` constants, `class_name` is not used, there are no autoloads or plugins.
- A phone browser is about 10 times slower than a computer, so nothing the size of a map or a chunk is done
  in one frame (jobs by columns and rows within a frame budget, `tests/frame_test.gd`).
- CI renders in software: its FPS means nothing, the numbers come only from the user's phone (F3).
- Everything that describes content is the mods' data (`content/<mod>/…/data/*.yaml`), not code constants;
  the code asks for content by role, not by id (except the ids of the core, `core:`).
- The rules of the game (`src/shared/`) are separate from the picture and input (`src/client/`), so that a
  server can run them.
- Language: the game speaks ten languages, English by default; every text a player reads is a key in
  square brackets that each language translates ([TRANSLATION.md](TRANSLATION.md)); the README and the
  documents in `docs/` are in English with Russian copies `_RU.md`, the documents in `plan/` are in Russian;
  code, comments, commits and PRs are in English.

## Where next

[ARCHITECTURE.md](ARCHITECTURE.md) — how the code is built, [SYSTEMS.md](SYSTEMS.md) — where each system
is, [DATA_MODEL.md](DATA_MODEL.md) — data and mods.
