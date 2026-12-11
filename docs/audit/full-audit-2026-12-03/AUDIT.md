# Full audit: bottlenecks and corner cases (2026-12-03)

Status: REPORT. A read-only audit of `main` at `5e87467` (after #1113), done by the method of the library's
`plan/deep_audit.md`. Nothing in the code was changed. This page lists the findings by importance and the order to fix
them. The evidence for every row (places in the code, quotes, measurements, the proposed fix) is in the seven area
reports in [areas/](areas/): `NET.md` (server, protocol, security), `DATA.md` (saves, world, content), `GAME.md` (the
rules of a player's actions), `SIM.md` (seasons, weather, ice, wildlife, plants), `REND.md` (chunks, picture,
shaders), `UI.md` (main, settings, interface, sound), `TEST.md` (tests, CI, tools, docs). The previous full audit is
[../full-audit-2026-11-27/AUDIT.md](../full-audit-2026-11-27/AUDIT.md); ids here start at 101 per area.

## How it was done and what it cannot tell

- Godot 4.5.1 ran in the container. About 20 bugs are backed by a failing scratch test (not committed), and costs were
  measured (median of 5) on a synthetic load: 1,500 chests and 3,000 fences, 2,700 placed things, 10,000–50,000 drops,
  up to 17 bots. "Phone" numbers are desktop ×10, an estimate.
- Baseline on `main`: parse, validate, report, balance, run_tests (9,602 checks), save_test (405), server_test (212),
  lint, doc_index, lang_check: all green.
- Not covered: a real phone or browser (FPS, sound after a hidden tab, soft keyboard, rotation), GPU cost (draw calls,
  overdraw), a real long-lived save, desync at the thin-ice rim seen live.
- Not reported again: NET-3 rest, REND-7, UI-9 step 4 and the Join screen, WA-061, TEST-17 (done: step 2 merged, step 3 left), and
  WA-046/047/053/066/067/068 (`docs/reports/weekly-audits/OPEN_ISSUES.md`).

## The picture in short

68 new findings: 10 High, 29 Medium, 26 Low, 3 design questions; no Critical. Of the 2026-11-27 audit, still open
(small): GAME-7, 9, 11, 13, 16, DATA-2 (live mod reload), DATA-17, DATA-18, NET-10, NET-19, REND-14, UI-12, UI-16,
TEST-13, TEST-15.

| Theme | What |
|---|---|
| A. The world grows without bound | Nature's own events mark chunks as edited by a player: they are never dropped and always saved, and the branches and fruit they lay never expire. |
| B. Holes and edge states | A dead player acts; Sleep and sit move the body through walls; items lost on a partial fit; spring skips far chunks; ice melts in 23 real seconds. |
| C. The server under a big base | A join sends every placed thing in one frame (over 4 MB nobody can join); unlimited rejoins slow the server for all. |
| D. Work that grows with the world | Scans of every seat, bed, fire, trap and drop; changes broadcast to every player wherever they are. |
| E. One heavy frame on the phone | Snowdrifts in every chunk all year; tree volumes; knowledge book search; the start of a camera turn. |
| F. Tests and CI at their limits | Scene tests are not reseeded; run_tests at 92 % of its limit, progress (other) at 85 %, frame_test margins 0.1 ms. |

## High (10)

| Id | What | Where | Confidence |
|---|---|---|---|
| DATA-102 (= SIM-101, SIM-102) | Storm branches, fruit fall, wash-up, wind seeds and animal kills call `note_edit`: the chunk is pinned and saved for good, and the drops never expire. 3 stormy years on 289 chunks: 148 pinned, 3,736 drops (+1,200/year). `expire_sacks` scans every drop every 2 s: 4.8 ms at 10k, 35 ms at 50k desktop. | `actions_gather.gd:652-693`, `world_cells.gd:978-985`, `world_gen.gd:254-256`, `actions_gather.gd:371` | high, measured + failing test |
| DATA-101 (+ SIM-104) | Spring resets picked berries, twigs, seeds, fruit and cut grass only in loaded chunks; an unloaded saved chunk stays picked for good. The reset runs in one frame: 20 ms at 20k cells, 97 ms at 80k. | `world_actions.gd:563-586`, `world_cells.gd:1083-1094` | high, failing test |
| GAME-101 | A dead player's requests are carried out: over a socket they pick up their own death sack (undoing #947), dig, strike and walk, unseen. | `requests.gd:41` | high, failing test |
| GAME-102 | Sleep moves the body to the nearest bed within 8 cells through walls, into a claim whose doors are shut to them; `sit_on` passes a one-block wall. | `character_needs.gd:200-203`, `placed.gd:303` | high, failing test |
| NET-101 | A join or rejoin sends all placed things with chest contents in one PROPS frame: 1 MB takes 48–92 ms to build; over 4 MB the server closes 4005, the client retries forever, nobody can join. | `player_link.gd:401-404`, `server_accounts.gd:119` | high, measured |
| NET-102 | A keyed client may rejoin every frame without limit, each rejoin rebuilding the whole join: server frame 16.7 → 54.6 ms median (96 max). | `server_handshake.gd:84-94,179`, `player_link.gd:244` | high, measured |
| GAME-103 | Every frame each player scans every seat in the world, a sleeper every bed, each player every fire: 0.54 ms a call at 400 seats desktop. | `character.gd:38`, `placed.gd:288,357`, `placed_fires.gd:67` | high, measured |
| REND-101 | `Drifts.build` runs for every chunk build and edit in every season: median 1.4 ms, 5–9 ms peaks desktop (14–90 ms phone frame); the heaviest finishing step. | `foliage.gd:1096-1099`, `drifts.gd:106` | high, measured |
| UI-101 | The knowledge book rebuilds its whole list on every search key and tab: 108–130 ms desktop (~0.5–1.2 s phone); a texture per row outside UiAtlas. | `knowledge_book.gd:132,458-488` | high desktop, medium phone |
| TEST-104 | Scene tests (progress, server, save, frame) never call `Dice.reseed`: the same code is green on a PR and red on main (thyme, #1108 → #1110). | `tests/run_tests.gd:54` is the only call | high |

## Medium (29)

Edge states and items: GAME-105 (craft queue survives death), GAME-106 (partial fit loses the rest: berries, fruit,
seeds, twigs), GAME-107 (blocks cut by a door or window dropped without telling clients), GAME-108 (a gate on a fence
takes the fence before its checks), SIM-110 = GAME-111 (fossil re-rolled on a placed stone after a reload; check
`is_natural`), SIM-105 (wild sapling roots under a placed thing), SIM-106 (storm-felled trunk lies in a placed thing's
cell), SIM-108 (spring melts snow and ice by real seconds: all ice gone ~23 s into spring), SIM-109 (nature's regrowth
5× slower than designed, lost past ~1,200 kept chunks), UI-103 (the benchmark saves a moved player and a frozen clock
if cut midway; freezes guests' clock), UI-102 (music plays all due notes after a hidden tab).

Server and network: NET-103 (INPUT every frame uncapped; over 300 msgs/s requests are dropped unanswered), NET-104
(behind the tunnel three ways to lock newcomers out; extends NET-2), NET-105 (a world move gives returning players new
keys and drops roles), NET-106 (world-copy changes and DROPS go to every player wherever they are), NET-107 (a flush
does work growing with the world: ~1 ms for 10 players), NET-108 (far animals' snapshots go stale), DATA-103 (single
player writes pretty-printed world.json in one frame: 14.2 ms at 600 chests; input to NET-3), GAME-104 (`_grow_beds`
marks chunks unsaved on every look; input to NET-3).

Work growing with the world: GAME-109 = SIM-103 (traps, wear, respawn search scan every placed thing), GAME-110
(knowledge notice rescans all seen items every second), REND-102 (sort of all lamps every 0.09 s), REND-103 (tree
volumes 3–5 ms a chunk, all ~121 chunks again on a season change), REND-104 (start of a camera turn refits all boxes;
half of REND-13), REND-105 (walking 0.6–1.2 ms vs 0.2 standing).

Tests and CI: TEST-101 (run_tests 242–332 s of 360), TEST-102 (progress other up to 85 %; TEST-1 still open),
TEST-103 (frame_test idle margin 0.1–0.2 ms, failed on main 2026-12-02), TEST-105 (knowledge book, craft panel,
inventory, host screen untested).

## Low (26)

GAME-112 (dictionaries that only grow), GAME-113 (jobs of a vanished recipe lose their materials), GAME-115 (two
functions over 80 lines), SIM-111 (snow trails cleared at once at the 4,096 cap), SIM-113 (wildlife 0.17 ms with 24
animals), DATA-104 (single-player save order: crash window), DATA-105 (stale save docs), DATA-106 (world list parses
each whole world.json), DATA-107 (knowledge facts not read through `was`), NET-109 (flood doc vs code), NET-110 (two
full flushes a frame in single player), NET-111 (bots keep changed-chunk lists), UI-104 (book picture cache and
UiAtlas never freed on mod reload), UI-105 (craft panel re-sorts all recipes), UI-106 (GlWatch for every web player),
UI-107 (settings.cfg written in place), UI-108 (every setting runs the full `apply()`), UI-109 (`Kit.title` big title
in 6 windows), REND-106 (grass and water shaders without headroom), REND-107 (kept jobs 47 MB vs 30 MB in the
comment), REND-108 (tracks upload, wedge copy, per-figure params), TEST-106…110 (CI trigger regex, stale coverage
table, single-seed wildlife stats, no server load test, workflow nits).

## Design questions (3)

SIM-107 (server weather follows the first player's biome), SIM-112 (what happens to things on ice at the thaw),
GAME-114 (crafting at a station inside another player's claim).

## Healthy

Saves are atomic in both writers with a `.bak` fallback; a world with a missing bundle is refused; every numbered kind
has an id table; the server's world.json cache (#1097) cannot go stale. Every request checks types, reach and land
rights; the new kinds have security cases; backpressure and the silent-connection close work. All rule randomness
goes through `Dice`; catch-up after a pause is clamped; storms work one chunk near a player per tick; a season change
does not remesh chunks. Nothing sounds before the first tap; developer keys are gated. Every mechanic added since the
last audit has unit tests, and its saved state a round trip.

## The order to fix them (recommended)

1. Holes and item loss (S): GAME-101, 102, 105–108, SIM-110, SIM-105, SIM-106, SIM-108; each with a failing test.
2. World growth (M): DATA-102, DATA-101 (+ SIM-104).
3. The server under a big base (M): NET-101, 102, 103, 104, 105.
4. Indexes instead of full scans (M): GAME-103, 109, 110, NET-106, 107, REND-102, drops by chunk.
5. One frame on the phone (M, measured before/after): REND-101, UI-101, REND-103, 104.
6. Tests and CI (S): TEST-104, 101, 103, 105.
7. Low rows alongside neighbouring changes.

## Progress

- Step 1 done (2026-12-03, #1115): GAME-101, 102, 105, 106, 107, 108, SIM-105, 106, 108,
  110, with the owner's picks GAME-114 (stations in a claim need its chests right) and SIM-112 (what lies on the ice
  sinks to the bottom at the thaw; things are never set down on ice and blocks stand by their neighbours, not by
  the ice, so only the drops move). SIM-108: snow melts at `Clock.SNOW_MELT` 1 a game day, the ice going over
  about half a day.
- Step 2 done (2026-12-03): DATA-102 (= SIM-101, SIM-102 in part), DATA-101, SIM-104, with the owner's pick:
  nature's marks are light (`WorldData.note_light`): a storm's branches, fallen fruit and knocked berries lie their
  item's `lies_days` (3), what was gathered from trees and bushes and the things lying their time keep no chunk;
  a chunk nobody changed is forgotten as usual and its marks wait in the light layer (`WorldData.nature`, world.json
  `nature`). The wind and nature's regrowth green bare ground only in chunks the players changed (the generator's
  bare ground stays bare). A full summer storm day round a player: 19 of 169 chunks kept before, 0 after (a tree
  the storm fells is still the land's change and keeps its chunk). Spring: chunks keep their `spring`, the held
  ones are cleared 8 a step (`step_spring`), a saved one when read. Not done here: the index of timed drops
  (SIM-102's scan, step 4); chunks kept by nature in saves made before this stay kept.
- Step 3 done (2026-12-03): NET-101 (the things placed go on joining nearest the body first, in pieces of
  `PlayerLink.PROPS_PIECE` 128, `PROPS_PIECES` 2 a flush from the stream's room: no frame grows with the world, a
  thing taken out before its piece is not told; chest contents still go with their chests), NET-102 (a key let in
  says hello again `REJOIN_BURST` 4 times in a row, then once a `REJOIN_GAP` 2 s; the encoded-PROPS cache was not needed once the join is spread),
  NET-103 (the client sends the frame's INPUT at most once in 16 ms, `Mirror.tick_input`; the server counts INPUT
  apart, `INPUT_RATE` 120, and lets the extra go without touching a request's room), NET-104 (behind a tunnel wrong
  passwords count by name, all of them past `PASSWORD_TRIES_LOCAL` 40; new players per address, `NEW_PLAYERS_LOCAL`
  30 from this machine; a fetch of the mods' files lives `FETCH_LIFE` + its size at 16 KB/s and only a piece
  keeps it from `FETCH_IDLE`), NET-105 (a key of the server's shape is taken as it comes; the keys here at a
  world move count as known, `Server.moved_keys`). Left: behind a tunnel one person can still hold the door
  with 40 wrong passwords or 30 newcomers a minute (the tunnel shows every connection as this machine's).
- Step 4 done (2026-12-03): GAME-103 (seats, beds and fires round a body by their own chunks of the index,
  `Placed.near_role`/`role_round`; 2,700 things, desktop: `seat_near` 588 → 3 µs, `bed_under` 184 → 2, `burning`
  100 → 3, `nearest_bed` 211 → 4), GAME-109 = SIM-103 (`Placed.traps` kept like the other role lists; the traps' step
  ~335 → 14 µs; `Decay._wear_things` over `near` of its chunk; `find_respawns` over `beds` and `fires`, 3.2 ms → 56
  µs), GAME-110 (`Notice` looks only at the items new in `Knowledge.seen`, `_looked`), NET-106 (DROPS only for
  the chunks the client holds; a thing's state, PROP_LIT/OPENED/FUEL/WATER/MELT and CHEST, held for a chunk the
  client lacks and told after it, `_held`/`_tell_held`), NET-107 (LAND on claims/squares/teams/skills changes, else
  once a second; the zone's rings and the `_sent` sweep skipped while the zone is whole, `_zone_full`), REND-102
  (the nearest lamps in one pass, one `screen_plane` a lamp; shadow opacity written on a change), drops by chunk
  (SIM-102: `WorldData.timed`, the chunks holding things with a day they go; `expire_sacks` looks only there).
  Left: PROP/PROP_GONE, VESSEL, ANIMAL and the blueprint's events still go to every player (the map and the
  client's lists hold every thing and boat); PEOPLE still goes over all players per player (cheap for those out
  of the zone); an event is still encoded once per link.
- Step 5 done (2026-12-03): REND-101 (snowdrifts only while snow lies or falls, `ChunkStreamer.drifts_on`; a chunk
  built without them gets them when snow comes, a band of rows a paint; built with a chunk, a band a finishing part,
  `Drifts.BANDS` 4: a part 1.3 → 0.3 ms median, 3.0 → 1.35 ms worst, desktop), UI-101 (each tab's list built once
  while the book is open, the search hides rows; recipes by thing and the tabs' ids gathered once; pictures in
  `UiAtlas`: a letter typed 19-188 → 0.2-0.5 ms, the things' tab 184-242 → 2 ms, opening the book again 280-320 →
  65-75 ms, 324 things), REND-103 (a chunk's 3D trees laid `VOLUME_STEP_US` 1.5 ms a paint, the meshes made at the
  next: the worst frame 8 → ~4 ms; a leaves' stage redraws only the chunks with something going bare, 116 of 196
  near the spawn, the ripe share only those with a tree picked), REND-104 (the boxes kept since a node got its mesh
  are only sheared again, and the turn is written to the settings' file 2 s after it: a turn's first frame 1.9 → 0.6-1.1
  ms with ~730 nodes). Left: building the things' tab of ~300 rows at the book's opening (65 ms on a PC) is still one
  frame; a tree look's meshes (`finish_pair`) up to ~4 ms in a thick wood.

- Step 6 done (2026-12-03): TEST-104 (scene tests seed `Dice` and the global generator by the file's name in
  `scene_case.gd`, the seed is printed, `TEST_SEED=<n>` tries another), TEST-101 (`run_tests` limit 360 → 600 s; not
  sharded: two runners in one checkout share `content/_*` temp mods), TEST-103 (`IDLE_FLOOR` 1.25 → 1.8 ms, the
  recurrence logged in TEST_COVERAGE), TEST-105 (save_test opens every card of every tab of the knowledge book: content
  and no raw key; the craft panel and inventory window are already opened by `_every_window`).

- Step 7, SIM-107 done (2026-12-03): one weather for the world by the ordinary climate (`Clock.step` takes no
  place, `_next_weather` never picks sand); a biome with `sandstorms` feels a weather's `desert` instead
  (`Clock.felt`: dry clear, overcast or partly cloudy for rain, snow and fog, a sand storm for a downpour,
  thunderstorm, hail or blizzard), on the server for the walk, getting wet and chilled, rain into the bag, fires
  and rain catchers and the events noticed, on the client's `RemoteClock` for the sky, the effects and the sounds
  (blended over 5 s at the desert's edge; its own `biome` for the music). The snow lying and the ice stay the
  world's.
- Step 7, low rows of rules, saves and the network done (2026-12-03): GAME-112 (a player's `_trod` and blueprint
  `_last_built` forgotten in `Session.remove_player`; `chops` past 64 drop trees gone, `_bred` drops animals gone,
  `_built`/`_undone` drop their oldest half at 16,384), GAME-113 (a job of a gone recipe gives its materials back,
  from the queue and from a save: `CraftQueue.lost`, `Workshop.update`), GAME-115 (`Body._step_cells` split into
  `_move_flat` and `_rise_fall`; `PlansBlueprint.draw` into `_erase_drawn` and `_add_drawn`), SIM-111 (trails kept in
  the order walked, the oldest quarter forgotten at `TRAILS`), DATA-104 (single player packs the chunks and takes
  world.json and the player at a save's start, writes them over frames), DATA-105 (the docs of ice holes and
  world.json's fields), DATA-106 (`summary.json` beside world.json for the list of worlds), DATA-107 (knowledge of
  plants and creatures read through `was`), NET-109 (refused messages fade `FLOOD_FADE` ¼ of `MSG_RATE` a second: a
  steady 450 a second is put out in ~16 s), NET-110 (single player flushes as a socket: after a request only, with no
  room), NET-111 (`drop_events` lets go the chunks and cells marked for a link with no connection). SIM-113 is left
  (animals paused by the owner).
- Step 7, low rows of the interface, rendering, tests and CI done (2026-12-03): UI-104 (the knowledge book's
  pictures forgotten with the mods' files, `KnowledgeBook.forget` in `Caches.forget_files`; a picture added to
  `UiAtlas` again by its key takes its old place, so the page no longer grows a set of icons a reload), UI-105 (the
  craft panel sorts the recipes by kind only when the list known changes, and looks at the stations near 4 times a
  second, not every frame), UI-106 (`?nogl` in the page's address leaves WebGL unwrapped, to measure the watch's cost
  on a phone; it stays on by default for the freezes' log), UI-107 (settings.cfg written beside and moved, the one
  before kept as `.bak` and read when the file is broken), UI-108 (the playtest switches go to the server only when
  they or the server changed), UI-109 (the rule of titles written in `docs/systems/ui/kit.md`: no big title on a
  tab's page; `Kit.title` is a window's own heading), REND-107 (`KEEP_CHUNKS` 3: ~19 MB instead of ~47), REND-108
  (the fires' trunk wedges no longer copied every frame; the tracks' upload and the mirrored figures' parameters
  left, each under 0.1 ms), TEST-106 (`progress` also runs on `placed_*`, `storms`, `vitals`, `character_needs`),
  TEST-107 (TEST_COVERAGE's counts and rows, INDEX's 20 system files), TEST-108 (the shore test seeds its own dice,
  the boar's bites wait a count of steps), TEST-109 (`session_test._test_load`: 8 players, ~1,000 things, 300 ticks,
  ~1 ms a tick on a PC against a 15 ms limit), TEST-110 (the npm install tried 3 times, the release comment
  mended; a cache of node_modules not added: it needs a pinned action this session could not look up). Left:
  REND-106 (with REND-7's split of common.gdshaderinc, the audit debt queue), SIM-113 (animals paused).

## The owner's answers

- 2026-12-03 17:03 MSK: put this report into the repo as a docs PR — yes.
- 2026-12-03 17:03 MSK, SIM-107: one weather for the world by the ordinary climate; in a desert the player gets dry
  weather or a sandstorm locally instead of rain and snow.
- 2026-12-03 17:03 MSK, SIM-112: at the thaw everything on the ice falls into the water: drops, placed blocks and
  things sink to the bottom.
- 2026-12-03 17:03 MSK, GAME-114: a station inside a claim works only for those with rights on that land (the owner,
  their team, those let in), like chests and doors.
- 2026-12-03 17:04 MSK, the fix order: as recommended above, one thread at a time, the next when the previous merges.
- 2026-12-03 17:04 MSK, DATA-102: nature no longer pins chunks; its marks are kept in a light layer of their own, the
  chunk is dropped as usual, and fallen branches and fruit vanish after a few days.
