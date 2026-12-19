# Open issues

The problems found by the weekly audits that are not fixed yet, the most urgent first. Each audit
adds the new ones, checks the old ones again, closes those fixed and changes a priority when there is
a reason; the history of each status stays in the weekly reports ([INDEX.md](INDEX.md)).

Last checked: 2026-12-18 ([WEEKLY_AUDIT_2026-12-18.md](WEEKLY_AUDIT_2026-12-18.md)), at commit `3cc4fa3` (#1444);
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

| Critical | High | Medium | Low | All |
|---|---|---|---|---|
| 0 | 0 | 0 | 8 | 8 |

Statuses: «needs plan» — the fix touches what the rules say to plan first (architecture, protocol,
saves, data formats, balance formulas); «user decision» — a choice of the owner's; «owner action» —
a repository setting or a step in GitHub; «playtest», «needs phone data» — waits for playing or
measuring on the phone; «backlog» — small, done when the area is next touched. The due dates are
recommendations.

### WA-046 · Low · Dependencies

- **Description:** The Python tools' dependencies (Pillow, NumPy) have no pinned versions.
- **Cause:** There is no `requirements.txt`; `THIRD_PARTY.md` says so itself. (The licence and the list of external components were added since 2026-11-14: `LICENSE`, `LICENSE-ASSETS`, `LICENSING.md`, `THIRD_PARTY.md`.)
- **Confirmation:** `ls requirements*` finds nothing; `THIRD_PARTY.md` last line; the CI job installs Pillow by name.
- **Files and systems:** the repository root, `.github/workflows/build.yml`
- **Consequences:** A new machine may get other versions than CI.
- **Recommended fix:** A `requirements.txt` with the versions CI uses.
- **Status:** Open: backlog; narrowed 2026-11-28; first found 2026-11-14 (new); due backlog.

### WA-047 · Low · Tests

- **Description:** `server_test` still leaks a little at exit (`run_tests` no longer does).
- **Cause:** Found 2026-11-16: `RemoteGen` held itself in `saved` (a reference cycle: fixed, `_kept()`), and the camera test's player node was never freed (fixed). Left in `server_test`: two suspended `await`s (`GDScriptFunctionState`) of requests still waiting when the server stops, one CanvasItem RID, and the engine's «Thread exited with errno: 10» line from a process check.
- **Confirmation:** Run: `godot --headless --verbose --script res://tests/server_test.gd` lists them at the end. Seen again 2026-12-04 and 2026-12-11 without `--verbose`: «1 RID of type CanvasItem was leaked», «ObjectDB instances leaked at exit».
- **Files and systems:** `tests/server_test.gd`
- **Consequences:** Noise at exit; a real leak would hide among the three lines.
- **Recommended fix:** Resolve or drop the pending requests before the server stops, free the UI node of the main scene the test builds.
- **Status:** Open: backlog; first found 2026-11-14 (new); re-checked 2026-12-18 (`server_test` now ends only with «ObjectDB instances leaked at exit», the CanvasItem RID is gone; `run_tests` and `save_test` leak too: WA-070); narrowed 2026-11-16; narrowed 2026-12-13 (the game's own leak at exit, the players ↔ wildfire cycle, fixed by `Session.close()`; the CanvasItem RID was a shader warm-up's canvas left when the game ended during the warm-up, freed now; left: the two suspended `await`s); due backlog.

### WA-053 · Low · Content

- **Description:** The validator warns of a dead end and two pairs of twins.
- **Cause:** `core:rot` is only what food spoils into; `tools:bracelet` and `tools:copper_ring` do and need the same; `plants:thyme_tea` and `plants:mint_tea` (new with #1108) do and need the same. (The blueberry and currant twins of 2026-11-14 no longer warn.)
- **Confirmation:** Run 2026-12-04: `tools/validate.gd`, 3 warnings (not re-run 2026-12-11: the diff changed little content data) (`logs/validate.log` of `run_all.sh`).
- **Files and systems:** `content/core`, `content/tools`, `content/plants`
- **Consequences:** Harmless now.
- **Recommended fix:** A design choice: a use for rot (compost), different rings, a different effect for each tea.
- **Status:** Open: user decision; first found 2026-11-14 (new); changed 2026-12-04; widened 2026-12-18 (`validate` now gives 21 warnings, none an error: dead ends `tools:blank_book`, `tools:book`, `tools:kite`; twelve placed things that are "the station of no recipe" (weather vane, three banners, greenhouse, bell, scarecrow, pumpkin scarecrow, sundial, straw target and dummy, wind chime); and six twin groups (the two traveller papers, the beads and pendant, the butterflies, the four rings, the wreaths, the teas) from the 2026-12 content waves; to be told apart by the owner as design, or silenced in the validator by a mark); due backlog.

### WA-066 · Low · Various

- **Description:** Lows carried from the stage audits (one entry, letters a–o).
- **Cause:** Deferred on purpose or waiting for the user.
- **Confirmation:** Re-checked by grep at the cited places.
- **Files and systems:** see the list
- **Consequences:** Small each.
- **Recommended fix:** (a) `progress_test` bloomery placement flake; (b) digging yield, fishing each/yield, crafting growth; (c) content-7, `+` on quantities replaces; (d) game-5, `can_mow` ignores the season; (e) ui-big-8, two double-tap confirmations; (f) tests-tools-13, any label reruns CI; (g) tests-tools-3, HUD checks inside `frame_test`; (h) the security log lives only in memory, the move tolerance is 2.5 cells, limits by address are shared behind the tunnel; (i) changed far chunks stay in memory; (j) CLAUDE.md lacks the paragraph on the order of PRs; (k) `plan/architecture/` docs never checked against the code, decision 163; (l) performance items deferred in stage 5; (m) the ground → role dictionary twice, the `server.cfg` path; (n) weather «as in life» unchecked on a phone; (o) T5 and T6 constants by design.
- **Status:** Open: backlog; first found 2026-11-14 (stage audits); due backlog.

### WA-067 · Low · Code

- **Description:** Blowing up the menu's sparrow prints an engine error.
- **Cause:** Not traced; likely `HUD._place` run from `unlock_testing` while the HUD is outside the tree in the main menu.
- **Confirmation:** Run: the local browser smoke test (phone) logs `ERROR: Condition "!is_inside_tree()" is true` at `Node::can_process` right after «easter egg: the sparrow blew up».
- **Files and systems:** `src/client/ui/menu_backdrop.gd` `_explode`, `src/client/ui/hud_menus.gd` `unlock_testing`
- **Consequences:** An error line on the phone's console; harmless so far.
- **Recommended fix:** Find which call meets a node outside the tree and guard it.
- **Status:** Open: backlog; first found 2026-11-14 (new); due backlog.

### WA-070 · Low · Tests

- **Description:** `run_tests` and `save_test` leak at exit.
- **Cause:** Not traced. WA-047 recorded that `run_tests` left nothing since 2026-11-16 and 2026-12-13; at this commit it does not.
- **Confirmation:** Run 2026-12-18: `run_tests` ends with «ObjectDB instances leaked at exit» and «ERROR: 69 resources still in use at exit»; `save_test` with «ERROR: 4 RID allocations of type 'N13RendererDummy9DummyMeshE' were leaked at exit» and the ObjectDB line (`--verbose` lists `placed.gd`, `world_gen.gd`, `world_store.gd`, `world_data.gd`, `land_layout.gd`, `world_actions.gd` scripts: a world kept by a reference cycle or a static). Logs of `run_all.sh`. The tests still pass.
- **Files and systems:** `tests/run_tests.gd`, `tests/save_test.gd`, the game's close path (`Session.close()`)
- **Consequences:** Noise at exit; a real leak would hide in it. The exit paths of #1314 and #1254 may have a hole that a later feature opened.
- **Recommended fix:** `godot --headless --verbose --script res://tests/save_test.gd`, find what still holds the world's scripts (a `static var` of a new feature holding a node or a script, a signal connection), then free it in the close path.
- **Status:** Open: backlog; first found 2026-12-18 (new); due backlog.

### WA-071 · Low · Code

- **Description:** `push_error` is used in `src/` where the rules ask for `Journal`.
- **Cause:** Fifteen sites: `world_store.gd` (394, 435, 440, 496, 508, 525, 549: file write failures), `world_gen.gd` (582, 585, 608: job order), `test_ground.gd:289`, `demo_land.gd:70`, `content.gd:312`, `yaml.gd:10`, `remote_gen.gd:70`. The save writer runs `world_store` writes in a worker thread (#1311); `Journal` is thread-safe (mutexes).
- **Confirmation:** `grep -rn push_error src` (the engine's logger hands them to the journal anyway, `journal_logger.gd`, so no line is lost; the loss is the category and the `detail`).
- **Files and systems:** `src/shared/world/world_store.gd`, `src/shared/world/world_gen.gd`, the other sites above, `docs/systems/logs.md`
- **Consequences:** The journal shows these under the category «engine» with a script frame, not «save» or «world»; `tests/script_errors.gd` may count them as failures, a `Journal.error` would not.
- **Recommended fix:** Move them to `Journal.error("save", …)` / `("world", …)` with the path as `detail`, checking first how `script_errors.gd` and `save_test` read a write failure.
- **Status:** Open: backlog; first found 2026-12-18 (new); due backlog.

### WA-072 · Low · Tooling

- **Description:** The engine prints «Unicode parsing error … Unexpected NUL character» four times in `--import` and `parse_check`.
- **Cause:** Not found: no `.gd`, `.json`, `.yaml`, `.cfg`, `.md`, `.uid` file in the working tree holds a NUL byte (`grep -rlaP '\x00'`), and `git grep -I` finds none.
- **Confirmation:** `/tmp` log of `godot --headless --path . --import` and `parse_check` 2026-12-18, 4 lines.
- **Files and systems:** unknown (a resource or a `.godot` cache entry)
- **Consequences:** None seen; noise.
- **Recommended fix:** Run `--import --verbose` and see which resource is read when the line comes.
- **Status:** Open: backlog; first found 2026-12-18 (new); due backlog.
