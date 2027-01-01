# Open issues

The problems found by the weekly audits that are not fixed yet, the most urgent first. Each audit
adds the new ones, checks the old ones again, closes those fixed and changes a priority when there is
a reason; the history of each status stays in the weekly reports ([INDEX.md](INDEX.md)).

Last checked: 2027-01-01 ([WEEKLY_AUDIT_2027-01-01.md](WEEKLY_AUDIT_2027-01-01.md)), at commit `70ad71da` (#2082);
before it 2026-12-25 ([WEEKLY_AUDIT_2026-12-25.md](WEEKLY_AUDIT_2026-12-25.md)), at commit `3ed9881` (#1769);
before it 2026-12-18 ([WEEKLY_AUDIT_2026-12-18.md](WEEKLY_AUDIT_2026-12-18.md)), at commit `3cc4fa3` (#1444);
before it 2026-12-11 ([WEEKLY_AUDIT_2026-12-11.md](WEEKLY_AUDIT_2026-12-11.md)), at commit `33aa200` (#1249);
before it 2026-12-04 ([WEEKLY_AUDIT_2026-12-04.md](WEEKLY_AUDIT_2026-12-04.md)), at commit `c8933da` (#1125);
before it 2026-11-28 ([WEEKLY_AUDIT_2026-11-28.md](WEEKLY_AUDIT_2026-11-28.md)), at commit `e78f09f` (#958);
before it 2026-11-14 ([WEEKLY_AUDIT_2026-11-14.md](WEEKLY_AUDIT_2026-11-14.md)), at commit `b35d371` with that audit's fixes in the working tree. The fixes went into `main` on top of `e395528`: of the
four pull requests merged in between (#577–#580), #579 and #578 reach WA-031 and WA-043, noted there.
Closed since: WA-031 (#579, both main runs after it green), WA-040, WA-041, WA-042, WA-043, WA-045 (#583),
WA-048 (`balance_report --check` in CI and `run_all.sh`), WA-028, WA-029, WA-054, WA-055, WA-056 (#585),
WA-012, WA-013, WA-014, WA-015, WA-016, WA-017, WA-019, WA-022 (#587; WA-018 in part),
WA-024 (#586: `src/client/net/server_link.gd`, no forwarding left on Main),
WA-027 (the twelve uncalled functions deleted; the palettes' filters of the build and farming modes stay: kept with the player and tested, waiting for their buttons),
WA-026 (`work_mode.gd` under the build and farming modes, `bot_brain.gd` under the two bots, the server's roles used directly).
WA-049, WA-050 (the owner picked option A for each), WA-064 (the owner's playtest: the numbers kept).
WA-021 (#584), WA-020, WA-023, WA-057 (#596).
WA-033, WA-035, WA-036, WA-037, WA-038, WA-062, WA-063 (#589, checked in the code on 2026-11-15: the mods' files are stepped 12 a frame while the game is in front, fires are kept in a list, the haze skips its scan, `UiStyle.forget`, `Server._prune`, far animals left out of snapshots, the bag lays out only itself).
WA-030 (the owner picked the YAML mark: a creature field `menu`, `AiRules.menu_species`), WA-051 (`quality: 0` for building and swimming).
WA-047 in part (`run_tests` leaves nothing at exit now: `RemoteGen` no longer holds itself in `saved`, the camera test frees its node).
WA-018 (the owner, 2026-11-16: the password stays in `server.cfg` as it is; a hash would need typing it at each start, as the host and the bots join with it).
WA-052 (the owner picked "move now": vessels' `seats`/`board_swing`, seeds' `sow_swing`, cans' `water_swing`, creatures' `tend_swing`, trees' and bushes' `seeding`/`seed_reach`/`seed_tries`, trees' `seed_room`, biomes' `grass_back`; defaults equal the old constants).
WA-058 (the owner, 2026-11-15: keep ws:// on a local network, TLS only through the tunnel), WA-059 (the owner: no player accounts).
WA-025 (#696: `settings_menu._section_rows` one function per tab, `hud._ready` eight build steps, `land_layout._layout_row` two passes `_water_row` and `_cover_row`, the layout byte-identical and as fast on a bench).
WA-060 (checked 2026-11-15 on the `main protection` ruleset: a pull request and the checks lint, checks, tests, progress (hunting), progress (other), frames, export, pc, android are required).
Closed 2026-11-28: WA-044 (no queued run is left), WA-065 (the phone list was gone through by the owner on 2026-11-10, closed in the backlog 2026-11-16); WA-046 narrowed to the pinned Python versions.
Closed 2026-12-02: WA-039 without a change (the `main protection` ruleset requires the checks on an up-to-date branch,
`strict_required_status_checks_policy` on; the admin bypass stays by the owner's choice, so threads check that `main`
has not moved since the green run before merging).
Closed 2026-12-03: WA-032, WA-034 (#1104: the frames after a jump lost their unbudgeted chunk picks, glow-light picks,
view refit and animal settling; the idle frame its per-frame roof ray of the trembling air, weather material sets and fall
check), WA-061 (explained: the "browser" frames come from `progress_test`'s own searches between frames, e.g. `_fish`'s
400×400 `gen.lay_out`, not from the game).
Closed 2026-12-11: none (WA-069 found and fixed the same day: `bench_land.gd` logged through `push_error`, now `Journal.error`).
Closed 2026-12-04: WA-068 (fixed in main between #958 and #1077: `ActionsTame.trap_biome` asks the generator's `WorldGen.biome_of` and
remembers the biome by cell; `wildlife_test.gd` `_test_forgotten_trap` covers a trap whose chunk is forgotten; the audit clone's
history starts at #1077, so the exact PR is not named).
Closed 2026-12-25: WA-067 (#1674: the menu has a scene of its own, the sparrow no longer reaches the HUD; the browser smoke
test of `3ed9881` blows it up with no engine error after it), WA-072 (traced and fixed in that audit: `"\u0000"` in
`hud_layout.gd`, which a Godot string cannot hold, was told of at each read of the script). WA-073…WA-082 were found and
fixed the same day, WA-086 by #1782: a written book lost in a bottle, a chest emptied after a trade was agreed on, a craft plan blind to
groups of materials, a teammate's map without end, hung lights, fires' times and a stove's warmth lost on the way, a check of `save_test` a wolf near could fail, rafts one in another without end.
Closed 2027-01-01: none of the old ones. WA-087 (an animal's bags and the names of the land kept the old number of a player) and WA-088
(a melody wiped a music box's maker's name) were found and fixed the same day.

| Critical | High | Medium | Low | All |
|---|---|---|---|---|
| 0 | 0 | 1 | 12 | 13 |

Statuses: «needs plan» — the fix touches what the rules say to plan first (architecture, protocol,
saves, data formats, balance formulas); «user decision» — a choice of the owner's; «owner action» —
a repository setting or a step in GitHub; «playtest», «needs phone data» — waits for playing or
measuring on the phone; «backlog» — small, done when the area is next touched. The due dates are
recommendations.

### WA-090 · Medium · Performance

- **Description:** The game in a browser grows with the time played.
- **Cause:** Not traced. It began between `1579b94f` (2026-12-28) and `f6bc3450` (2026-12-29), when new beasts, their homes and the trees drawn anew came in.
- **Confirmation:** The nightly job `browser`, 32 minutes of the same walk over and over: objects +3180 an hour (the limit is 2000) and small blocks +13.2 MB (10) on 2026-12-29 (run 52423139496); +1850 and +7.1 on 12-30, within the limits; +3180 and +15.5 on `70ad71da` (run 53157719527). On 12-28: +425 and +600 objects.
- **Files and systems:** `.github/workflows/nightly.yml`, `tools/long_session.mjs`, `src/client`
- **Consequences:** Small in half an hour (about 7 MB between the middles of the laps); a long game on a phone may run out of memory (inferred).
- **Recommended fix:** Play the nightly on the commits between the two (Actions → Nightly → Run workflow, on a branch) to find the one, then count the objects by class at the same place of two laps. Raise the limit only if what grows is a store with a bound.
- **Status:** Open: needs plan; first found 2027-01-01 (new); due 2027-01-08.

### WA-046 · Low · Dependencies

- **Description:** The Python tools' dependencies (Pillow, NumPy) have no pinned versions.
- **Cause:** There is no `requirements.txt`; `THIRD_PARTY.md` says so itself. (The licence and the list of external components were added since 2026-11-14: `LICENSE`, `LICENSE-ASSETS`, `LICENSING.md`, `THIRD_PARTY.md`.)
- **Confirmation:** `ls requirements*` finds nothing; `THIRD_PARTY.md` last line; the CI job installs Pillow by name.
- **Files and systems:** the repository root, `.github/workflows/build.yml`
- **Consequences:** A new machine may get other versions than CI.
- **Recommended fix:** A `requirements.txt` with the versions CI uses.
- **Status:** Open: backlog; narrowed 2026-11-28; first found 2026-11-14 (new); re-checked 2027-01-01; due backlog.

### WA-047 · Low · Tests

- **Description:** `server_test` still leaks a little at exit (`run_tests` no longer does).
- **Cause:** Found 2026-11-16: `RemoteGen` held itself in `saved` (a reference cycle: fixed, `_kept()`), and the camera test's player node was never freed (fixed). Left in `server_test`: two suspended `await`s (`GDScriptFunctionState`) of requests still waiting when the server stops, one CanvasItem RID, and the engine's «Thread exited with errno: 10» line from a process check.
- **Confirmation:** Run: `godot --headless --verbose --script res://tests/server_test.gd` lists them at the end. Seen again 2026-12-04 and 2026-12-11 without `--verbose`: «1 RID of type CanvasItem was leaked», «ObjectDB instances leaked at exit».
- **Files and systems:** `tests/server_test.gd`
- **Consequences:** Noise at exit; a real leak would hide among the three lines.
- **Recommended fix:** Resolve or drop the pending requests before the server stops, free the UI node of the main scene the test builds.
- **Status:** Open: backlog; first found 2026-11-14 (new); re-checked 2026-12-18 (`server_test` now ends only with «ObjectDB instances leaked at exit», the CanvasItem RID is gone; `run_tests` and `save_test` leak too: WA-070) and 2026-12-25 (the same line and «78 resources still in use at exit») and 2027-01-01 (119 resources); narrowed 2026-11-16; narrowed 2026-12-13 (the game's own leak at exit, the players ↔ wildfire cycle, fixed by `Session.close()`; the CanvasItem RID was a shader warm-up's canvas left when the game ended during the warm-up, freed now; left: the two suspended `await`s); due backlog.

### WA-053 · Low · Content

- **Description:** The validator warns of a dead end and two pairs of twins.
- **Cause:** `core:rot` is only what food spoils into; `tools:bracelet` and `tools:copper_ring` do and need the same; `plants:thyme_tea` and `plants:mint_tea` (new with #1108) do and need the same. (The blueberry and currant twins of 2026-11-14 no longer warn.)
- **Confirmation:** Run 2026-12-04: `tools/validate.gd`, 3 warnings (not re-run 2026-12-11: the diff changed little content data) (`logs/validate.log` of `run_all.sh`).
- **Files and systems:** `content/core`, `content/tools`, `content/plants`
- **Consequences:** Harmless now.
- **Recommended fix:** A design choice: a use for rot (compost), different rings, a different effect for each tea.
- **Status:** Open: user decision; first found 2026-11-14 (new); changed 2026-12-04; widened 2026-12-18 (`validate` now gives 21 warnings, none an error: dead ends `tools:blank_book`, `tools:book`, `tools:kite`; twelve placed things that are "the station of no recipe" (weather vane, three banners, greenhouse, bell, scarecrow, pumpkin scarecrow, sundial, straw target and dummy, wind chime); and six twin groups (the two traveller papers, the beads and pendant, the butterflies, the four rings, the wreaths, the teas) from the 2026-12 content waves; to be told apart by the owner as design, or silenced in the validator by a mark); widened 2026-12-25 (27 warnings, none an error: five dead ends, new `tools:grapple` and `tools:blank_note`; the same twelve of "the station of no recipe"; ten twin groups, new `plants:mushroom` and `plants:honey_fungus`, `tools:live_rabbit` and `animals:live_rooster`, `animals:salmon` and `animals:spawning_pink`, the three bottles `resources:message_bottle`, `post_bottle`, `sealed_bottle`); widened 2027-01-01 (57 warnings, none an error: 30 dead ends, among them thirteen trophies of beasts (antlers, horns, claws, feathers), the saddle, saddlebags, packs and cart, the fire arrow and eight hanging baskets; 15 of "the station of no recipe", new the three sunken boats; 12 twin groups, new the dishes of the pot, the sky lanterns and the papers); due backlog.

### WA-066 · Low · Various

- **Description:** Lows carried from the stage audits (one entry, letters a–o).
- **Cause:** Deferred on purpose or waiting for the user.
- **Confirmation:** Re-checked by grep at the cited places; on 2026-12-25 d (`actions_dig.gd:468`), e, f (`build.yml:24`), g, h (`server_base.gd:329`, `player.gd:30`), j and m (`biomes.gd:395` and `world_gen.gd:315`, `config.gd:21` and `host_screen.gd:246`), all still so; on 2027-01-01 d (`src/shared/game/hands/actions_dig.gd:650`), f, g, h (`server_base.gd:343`, `player.gd:30`), j and m (`biomes.gd:401`, `world_gen.gd:315`, `config.gd:22`, `server_note.gd:9`), all still so; the others cannot be told by reading.
- **Files and systems:** see the list
- **Consequences:** Small each.
- **Recommended fix:** (a) `progress_test` bloomery placement flake; (b) digging yield, fishing each/yield, crafting growth; (c) content-7, `+` on quantities replaces; (d) game-5, `can_mow` ignores the season; (e) ui-big-8, two double-tap confirmations; (f) tests-tools-13, any label reruns CI; (g) tests-tools-3, HUD checks inside `frame_test`; (h) the security log lives only in memory, the move tolerance is 2.5 cells, limits by address are shared behind the tunnel; (i) changed far chunks stay in memory; (j) CLAUDE.md lacks the paragraph on the order of PRs; (k) `plan/architecture/` docs never checked against the code, decision 163; (l) performance items deferred in stage 5; (m) the ground → role dictionary twice, the `server.cfg` path; (n) weather «as in life» unchecked on a phone; (o) T5 and T6 constants by design.
- **Status:** Open: backlog; first found 2026-11-14 (stage audits); due backlog.

### WA-070 · Low · Tests

- **Description:** `run_tests` and `save_test` leak at exit.
- **Cause:** Not traced. WA-047 recorded that `run_tests` left nothing since 2026-11-16 and 2026-12-13; at this commit it does not.
- **Confirmation:** Run 2026-12-18: `run_tests` ends with «ObjectDB instances leaked at exit» and «ERROR: 69 resources still in use at exit»; `save_test` with «ERROR: 4 RID allocations of type 'N13RendererDummy9DummyMeshE' were leaked at exit» and the ObjectDB line (`--verbose` lists `placed.gd`, `world_gen.gd`, `world_store.gd`, `world_data.gd`, `land_layout.gd`, `world_actions.gd` scripts: a world kept by a reference cycle or a static). Logs of `run_all.sh`. The tests still pass.
- **Files and systems:** `tests/run_tests.gd`, `tests/save_test.gd`, the game's close path (`Session.close()`)
- **Consequences:** Noise at exit; a real leak would hide in it. The exit paths of #1314 and #1254 may have a hole that a later feature opened.
- **Recommended fix:** `godot --headless --verbose --script res://tests/save_test.gd`, find what still holds the world's scripts (a `static var` of a new feature holding a node or a script, a signal connection), then free it in the close path.
- **Status:** Open: backlog; first found 2026-12-18 (new); re-checked 2026-12-25 (the unit tests' part `world` leaves 92 resources, `game` 132 with 11 CanvasItem RIDs, a texture, 4 materials, a shader and a font; `save_test` 78 and 2 texture RIDs) and 2027-01-01 (`world` 135, `game` 209, `save_test` 121 and 174); due backlog.

### WA-071 · Low · Code

- **Description:** `push_error` is used in `src/` where the rules ask for `Journal`.
- **Cause:** Fifteen sites: `world_store.gd` (110, 478, 552, 557, 613, 625, 642, 666: file failures), `world_gen.gd` (588, 591, 614: job order), `test_ground.gd:287`, `demo_land.gd:70`, `content.gd:320`, `remote_gen.gd:71`. The save writer runs `world_store` writes in a worker thread (#1311); `Journal` is thread-safe (mutexes).
- **Confirmation:** `grep -rn push_error src` (the engine's logger hands them to the journal anyway, `journal_logger.gd`, so no line is lost; the loss is the category and the `detail`).
- **Files and systems:** `src/shared/world/world_store.gd`, `src/shared/world/world_gen.gd`, the other sites above, `docs/systems/logs.md`
- **Consequences:** The journal shows these under the category «engine» with a script frame, not «save» or «world»; `tests/script_errors.gd` may count them as failures, a `Journal.error` would not.
- **Recommended fix:** Move them to `Journal.error("save", …)` / `("world", …)` with the path as `detail`, checking first how `script_errors.gd` and `save_test` read a write failure.
- **Status:** Open: backlog; first found 2026-12-18 (new); re-checked 2026-12-25 (the same fifteen) and 2027-01-01 (fifteen: `world_store.gd:110` is new, the line in `yaml.gd` is only a comment); due backlog.

### WA-083 · Low · Performance

- **Description:** The days of all built cells are gathered in one frame at each autosave.
- **Cause:** `Decay.to_dict` walks `world.built`, every cell the players built with the day it was built (since #1630), and puts it into `world.json`.
- **Confirmation:** Measured 2026-12-25 on a PC with 20 000 built cells: 9.7–12 ms to gather, 4.3–4.8 ms to write as JSON, 172 KB of the file.
- **Files and systems:** `src/shared/game/placed/decay.gd:428`, `src/client/save_game.gd:424` (every 30 s), `src/server/server_store.gd:434`
- **Consequences:** A hitch at each save, growing with what is built; on a phone about ten times as long (inferred): 40 ms with 5000 cells, 150 ms with 20 000.
- **Recommended fix:** A plan, as the save's format changes: the days kept in the chunks' own files, written only for the chunks changed; or gathered some chunks a frame before the save.
- **Status:** Open: needs plan; first found 2026-12-25 (new); re-checked 2027-01-01 (the code is the same, not measured again); due backlog.

### WA-084 · Low · Performance

- **Description:** Before a wall between water and a big hollow the look of the action button takes tens of milliseconds, four times a second.
- **Cause:** `dig_targets` asks `water_holds` for each diggable cell round the player till one may be dug; a refusal looks through `FLOOD_MOST` 256 cells (2–4 ms on a PC) and is not kept, as deposits and the ranks of mowing are (`DEPOSIT_KEPT_MS`). Since #1464.
- **Confirmation:** Measured 2026-12-25: in a place set up for it (a wall between a lake and a cave) 37–49 ms a look against 0.2–1 ms elsewhere, a swing 18–30 ms. In the made worlds of 4 seeds (144–784 chunks each) one had such a place, up to 12 ms.
- **Files and systems:** `src/shared/game/hands/actions_dig.gd:101` (`flood_cells`), `:93` (`water_holds`), `:391` (`dig_targets`)
- **Consequences:** Rare: a cellar of more than 256 cells dug beside a lake, a cave under one. On a phone the game would stutter there (inferred).
- **Recommended fix:** Keep the refusals of `water_holds` 2 s a cell (`dig` asks `flood_cells` anew, so nothing is decided by them), and look through a hollow once for all the cells of one look that open into it.
- **Status:** Open: backlog; first found 2026-12-25 (new); re-checked 2027-01-01 (the code is the same, not measured again); due backlog.

### WA-085 · Low · Various

- **Description:** Small ones of the audit of 2026-12-25 (one entry, letters a–g).
- **Cause:** New systems meeting older ones; read in the code, not reproduced.
- **Confirmation:** The cited places.
- **Files and systems:** see the list
- **Consequences:** Small each.
- **Recommended fix:** (a) `own_player.gd:194` `renumber`: when two characters become one, the counts of fights (`fight_log.gd` `counts`) keep the old number (what lies on the ground does so on purpose, `docs/systems/network/identity.md`); (b) `saves_file.gd:59` `KEPT` lacks `building_copies.json` (#1612), `pinned.cfg` and `first_day.cfg`: they do not go to another device with the saves, against the comment over it; it needs a rule how the copies of two devices join (at most 20); (c) `.github/workflows/build.yml:81`: the list `recipes` lacks `station_loads`, `away_work`, `craft_plan`, `stock`, `knowledge`, `mastery`, `pot_cook`, `whetstone`, so a pull request with only those does not run `progress` (main does after the merge); (d) `BAG_DESTROY` of an empty slot answers null and is noted as malformed (`requests_bags.gd:163`); (e) a raft or a boat put on the water and taken back is of ordinary quality again (`vessels.gd` knows no quality); (f) `ActionsFarm._auto_next` (`actions_farm.gd:115`) never forgets the beds gone; (g) `prop_meshes.gd:149` `ready`: a worker's finished task may stay unawaited when the heat's colours are switched on meanwhile.
- **Status:** Open: backlog; first found 2026-12-25 (new); narrowed 2027-01-01 (letter a); due backlog.

### WA-089 · Low · Tests

- **Description:** The nightly job `server` is red by its limit of things set down.
- **Cause:** The homes of beasts (#1963) are things set down: each family near the players lays one. The limit of 100 an hour (#1854) is older.
- **Confirmation:** +123.3 an hour on 2026-12-29 (run 52423139496), +127.6 on 12-30 (52651453504), laps of 26, 42, 59, 72, 80 things; 5 on 12-28. The same server with 8 players for one lap here: 31 of the 34 things in `world.json` were homes.
- **Files and systems:** `tools/long_server.py:62`, `src/server/server_load.gd:229`, `src/shared/game/beasts/wildlife_homes.gd`
- **Consequences:** A true leak of things would not be told from it. Whether the homes stop growing in number in a longer run was not tried; each lap adds fewer.
- **Recommended fix:** Tell the homes apart in `load` (`placed.lairs`) and keep the limit of 100 for the rest; a limit of their own for the homes after one run of two hours.
- **Status:** Open: backlog; first found 2027-01-01 (new); due 2027-01-08.

### WA-091 · Low · Mechanics

- **Description:** A thing set on a table comes back of ordinary quality.
- **Cause:** `tap_top` and the taking up of a table give the thing as `Inventory.NORMAL`; the table keeps no quality of what stands on it. Older than the music box.
- **Confirmation:** 2027-01-01, a script: a music box of quality 3 set on a table and taken came back of 50. Cocoa and chocolate go the same way (read).
- **Files and systems:** `src/shared/game/placed/placed.gd` (`tap_top`), `placed_build.gd` (`take_up`)
- **Consequences:** Food finer than ordinary loses by it, poorer gains.
- **Recommended fix:** A list of qualities beside `top`, kept as `tunes` is: in the record, `more_of`, `move`, `Relocation` and the client's copy. It adds a field to the saves and the protocol.
- **Status:** Open: needs plan; first found 2027-01-01 (new); due backlog.

### WA-092 · Low · Tests

- **Description:** A check of `save_test` fails now and then: the line of a freeze «and back in its place».
- **Cause:** Not found. Perhaps another line has come into the left column by then, and the list's place goes with it.
- **Confirmation:** 2027-01-01, one of three runs: height 135 against 84 before, with other tests beside it. Alone it passed.
- **Files and systems:** `tests/save_test.gd:10543` (`_line_aside`)
- **Consequences:** A red run with no fault in the change.
- **Recommended fix:** Print what stands in the column when it fails, then wait for the column to be still or compare with the place of the day's state above it.
- **Status:** Open: backlog; first found 2027-01-01 (new); due backlog.
