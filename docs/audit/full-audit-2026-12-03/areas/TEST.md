# TEST area report (audit 2026-12-03, commit 5e87467)

Read: tests/run_tests.gd, scene_case, test files by grep, .github/workflows/build.yml + playtest.yml + actions/godot,
tools/lint.py, docs/testing/*, INDEX/SYSTEMS spot checks. CI data: `gh api` on the last 30 main runs (job durations,
step durations, two main failures, four PR failures) plus logs of the failed jobs. No Godot run, nothing edited.
(Note: `python3 tools/doc_index.py --help` rewrites docs/generated/code-index.md; it was byte-identical, git status clean.)

Old rows: still open: TEST-1 (split done, `other` still 85 %, see TEST-102), TEST-13 (reverted in #1048, exports ship tools/ and docs/),
TEST-15 (layering, FileAccess, rolls are linted; `%` on player text, `.connect(func` using self, -1 as none are not).
Fixed: TEST-2 (KEPT in run_tests.gd), 4 (Dice.reseed per file), 5, 6, 7, 8 (scene_case ScriptErrors), 9 (doc_index untested), 10, 11, 12, 14 partly (see TEST-107), 16 (37 preloads, runner reports a non-loading file).

### TEST-101 · Medium · CI
What: the unit runner is one serial process and runs at 92 % of its own 360 s kill limit on the slower runner class.
Where: tests/run_all.sh:35 `[run_tests]=360`; CI logs: run_tests 331 s (run 47029188091), 332 s (47015634892), 242 s (47072808818).
Evidence: log line "run_tests: took 331 s, over 3/4 of its limit of 360 s"; per file: generation 106.6 s, view_trees 39 s, body 28.7 s, shapes 24.7 s, editor 22.5 s, mod_files 22.1 s. tests job 188-436 s.
Why it matters: a quiet `timeout` kill makes main red (and blocks release/deploy) with no failing check; every new generation/view test adds to it. docs/testing/CI_PIPELINE.md says "~4 min".
Fix: run the runner in two shards side by side (it takes file names as arguments: generation+view_trees | the rest), or raise the limit to 600 s and keep the warning; shard by measured time.
Effort S. Risk low. Confidence high.

### TEST-102 · Medium · CI
What: `progress (other)` is still the long pole and 2.4x spread: 533-1268 s step time over 30 main runs (median 828) against 1500 s limit; `hunting` median 413, `metal` 484.
Where: tests/run_all.sh:36 `[progress_other]=1500`; build.yml:181 job limit 30 min; docs/testing/CI_PIPELINE.md:132.
Evidence: sorted step seconds of 30 runs: 533 ... 1060, 1206, 1236, 1268; 3 of 30 over the 75 % warning (1125 s). One PR run of #1108 took 1208 s.
Why it matters: 85 % of a hard limit at worst; TEST-1 was meant to end this. Runner speed varies 2x, so a few more recipes in `other` will time out main.
Fix: move the slowest recipes of `other` (the brick stations, smelting, glass, dyes per CI_PIPELINE.md) into a fourth part or into `metal`/`hunting`; target <=600 s each.
Effort S-M. Risk low. Confidence high.

### TEST-103 · Medium · Tests (timing)
What: `frame_test` idle limits are a share of a chunk's cost, and the margin is 0.1-0.2 ms; main failed once on it in 30 runs.
Where: tests/frame_test.gd:55 `IDLE_FLOOR := 1.25`, :1240 limit = max(chunk/20, floor).
Evidence: failed run 46941850902 (2026-12-02): "idle: 1.51 ms ... (limit 1.44, a chunk 28.9 ms)"; passing runs: 1.40 of 1.55, 1.14 of 1.39, 1.06 of 1.25, 0.81, 1.11 of 1.25. Chunk cost varies 23-31 ms between runs.
Why it matters: ~3 % of main runs red by noise, rerun-until-green habit; the flake table has the row (TEST_COVERAGE.md:72) but this recurrence (2026-12-02) is not logged, last table date 2026-11-28.
Fix: log it in the table; raise IDLE_FLOOR to ~1.8 ms (idle game parts are ~1.35 ms in CI, a real regression of >30 % still fails) or compare the median not the mean; do not allow one-hiccup fails.
Effort S. Risk low. Confidence high.

### TEST-104 · Medium · Tests (determinism)
What: only run_tests reseeds `Dice`; the scene tests (progress, server, save, frame) run with the clock-seeded dice, so their worlds' rolls differ per run. The same code passed on the PR and went red on main.
Where: tests/run_tests.gd:54 `Dice.reseed(hash(name))`; no `reseed` in tests/progress_test.gd, server_test.gd, save_test.gd, frame_test.gd (grep); src/shared/game/dice.gd:15.
Evidence: #1108 PR run 47012798519 progress (other) green; main run 47015634892 of the same merge red: "FAIL: [plants.items.thyme] does not come" (the bot cut one unreachable thyme cell 2000 times; fixed by #1110 for that symptom only). Also main red for same reason "SCRIPT ERROR: not all arguments converted" (progress_test.gd:512 message, fixed in #1110).
Why it matters: a red main that cannot be reproduced by seed; "pass on PR, fail on main" costs a thread each time. Progress step time spread (TEST-102) is partly this.
Fix: `Dice.reseed(<fixed>)` (and `seed()`) at the start of each scene test, print the seed; let an env/arg override it to reproduce.
Effort S. Risk low (may expose a fixed-seed unlucky world once). Confidence high on cause, medium that it is the only source.

### TEST-105 · Medium · Missing test
What: the knowledge book UI (stages 1-3, #1099/#1103/#1105) and other big windows have no automated test; only the screenshot tool `tools/shot` opens it.
Where: src/client/ui/knowledge_book.gd (892 lines, 55 funcs), book_marks.gd, craft_panel.gd (988), inventory_window.gd (1278), host_screen.gd (903); `python3 tools/doc_index.py untested` style scan: no `knowledge_book|KnowledgeBook|BookMarks` in tests/ (grep), only tools/shot/shot_screens.gd:10.
Evidence: tests only cover Knowledge (the rule) in content_test.gd and the save in save_test.gd; the UI build is not constructed by ui_test or the smoke test.
Why it matters: a parse-ok but runtime-failing window (null article, missing lang key, empty content) is found only by the owner; SCRIPT ERROR counting exists but nothing opens the window.
Fix: a ui_test that constructs the book over the core+all mods content, opens each tab and every article (and the craft panel / inventory window headless), expecting no script error and a lang key for every article.
Effort M. Risk low. Confidence high (that it is untested), medium on risk.

### TEST-106 · Low · CI triggers
What: the `progress` trigger regex lists only craft/content files; a rule change elsewhere that cuts the way to a recipe (vitals, character_needs, storms, wildlife, ice, clock, session, placed_*) runs it only on main.
Where: .github/workflows/build.yml:~80 `recipes='^(content/...|src/shared/game/(actions_[a-z_]+|world_actions|workshop|placed|craft_queue|inventory|felling|fishing|quality)\.gd$...'`
Evidence: `placed_fires.gd`/`placed_kinds.gd` (furnace fuel, #1066) and `storms.gd` (wash-up items "given" in progress_test.gd:229) are outside it; #1112 (storms) PR run 47083983396 did fail all three parts only because progress_test.gd was in the diff.
Why it matters: documented trade-off ("main catches it"), but the "given" lists in progress_test mean any storms/dig/fossil change alters what the test assumes. Low as stated, the cost is a red main.
Fix: add `placed_[a-z_]+`, `storms`, `actions_[a-z_]+` already, `vitals`, `character_needs` to the regex.
Effort S. Risk low. Confidence medium.

### TEST-107 · Low · Docs
What: stale numbers in docs/testing/TEST_COVERAGE.md systems table, no rows for newer systems.
Where: TEST_COVERAGE.md:~35-52: `content_test (17)` now 26 funcs, `character_test (19)` 25, `body_test (10)` 25, `skills_test (5)` 7, `wildlife_test (18)` 25, `ui_test (12)` 23, `generation_test (11)` 32, `save_test (84 checks)` 127, `server_test (182 checks)` 212 (grep -c). Row "Time, weather ... clock_test" has no mention of ice, storms, wash-up, fallen trees, wind seeds; no row for Knowledge book / Ice. docs/INDEX.md:50 says "19 files" (20 now). Flake table lacks 2026-12-02 frame_test recurrence, #1104 PR duck test failure ("a duck paddles ... flies seldom (19 of 2400 aloft)", wildlife_test.gd:~700, a seed-fragile statistic that shifted when idle code changed), #1105 PR "the graph knows every reference field: [guide.item]".
Fix: refresh the numbers (generate with the grep command already in the doc), add rows.
Effort S. Risk none. Confidence high.

### TEST-108 · Low · Tests (seed-fragile)
What: statistic asserts over thousands of steps from one seed (duck 2400 steps, `life.rng.seed = 4`) break whenever any earlier draw order changes, so any behaviour PR can need a "fix the seed" edit.
Where: tests/unit/wildlife_test.gd:700-720 (duck), :1396 `while Time.get_ticks_msec() - start < 20000` (a game-step loop bounded by wall clock: on a loaded runner fewer steps run before the bound).
Evidence: PR run 47001188031 failed it. Dice is reseeded once per file (run_tests.gd:54), not per `_test_*` function.
Fix: reseed `Dice` at the start of every `_test_*` (call from test_case `run` wrapper) and bound loops by step count, not ms.
Effort S. Risk low. Confidence medium.

### TEST-109 · Low · Missing test (scale)
What: no automated check of the server tick cost with many players / a big placed base; frame_test runs single player only.
Where: src/shared/game/session.gd:393 `step_things` (placed.step, step_fields, step_nature, step_herds, step_traps, ice.step_thin, territory, decay ...) and tests/server_test.gd (212 checks, none timing).
Evidence: grep for tick/usec/budget in server_test.gd, session_test.gd: nothing. Many mechanics were added into these steps since 4abe839 (wind seeds, storms, herds, thin ice).
Why it matters: server-side cost shows up only on the owner's playtest. Unverified cost: measure with tools/bench_turn.gd style bench of Session.step_things with 8 bots.
Fix: a CI `server_test` section that steps a session with N bot players and 1000 placed things for 300 ticks and asserts mean < a generous limit; print the parts.
Effort M. Risk low. Confidence medium (missing test), unverified (cost).

### TEST-110 · Low · CI
What: smaller workflow nits. (a) smoke job `npm install --no-save playwright-core@1.64.1` pulls at run time (unlocked transitive deps, network flake); (b) build.yml comment before `release` is cut mid-sentence ("The rolling prereleases / A merge of docs"); (c) `smoke (phone)` is 250-560 s (software WebGL, 2.2x spread), `deploy` once 323 s waiting for Pages; (d) a failed main still starts all 16 jobs per push (~54 job-min; public repo, so free).
Where: build.yml:~446, ~452.
Fix: cache node_modules by playwright version; fix the comment.
Effort S. Risk none. Confidence high.

## Mechanics added since 4abe839: test map
| Mechanic | unit | save round trip | security/net | notes |
|---|---|---|---|---|
| Tea (#1108) | character_test 1051-1091 | yes (:1067 vitals dict) | none needed (item use) | client vitals copy has no tea fields (display chips only) |
| Fossils (#1111) | actions_test (12 lines) | cells are generated; n/a | dig is an existing request | thin: one test |
| Storm wash-up (#1112) | clock_test `_test_wash_up`, progress `given` | placed things | - | ok |
| Thin ice (#1113) | clock_test `_test_thin_ice` | ice_holes saved (wildlife_test:578) | - | strain is per character, erased when a player leaves (ice.gd:151) |
| Music moments (#1107) | sound_test (themes, range, seed, rest) | n/a | n/a | trigger choice (which moment when) not tested |
| Knowledge book (#1099-1105) | content_test, save_test (16 refs) | yes | KNOWLEDGE event full dict | UI untested (TEST-105) |
| Herds by districts (#1079) | wildlife_herds_test (4, 139 lines) | yes (:132 JSON round trip + junk) | - | ok |
| Pack hunts (#1071) | wildlife_feed_test (5) | bodies not saved? (unverified) | - | ok |
| Sneaking (#1086) | character_test, wildlife_test | n/a | security_test: INPUT_SIZE 19 | ok |
| Wind-sown seeds (#1078) | clock_test `_test_wind_seeds` | cells | - | ok |
| Storm-fallen trees (#1076) | clock_test `_test_storm_fells` | placed | - | ok |
| Snowdrifts (#1095) | view_test (55 lines, Drifts._walls rng seeded in code) | n/a | - | ok |
| Apples (#1091/#1074) | clock_test `_test_fruit_falls`, actions_test | - | - | ok |
| Flowers by season (#1101) | view_test (25) | n/a | - | ok |
| Water lilies (#1098) | generation_test (50) | generated | - | ok |
| Ground by biome (#1092) | generation_test (26) + TERRAIN_GOLDEN land hash | generated | - | ok, old worlds keep terrain |
| NET-11 single player loop | net_requests_test, security_test +30, save_test, frame_test | yes | `_test_every_request_junk` covers KIT, CLEAR_LAND, VESSEL_JUMP, TOP_TAP | ok |

## Healthy
- Runner design: FILES must list every test file (runner fails otherwise), KEPT static state restored, ScriptErrors logger counts runtime errors in unit and scene tests, `Dice.reseed` per file, lint forbids bare randf/RandomNumberGenerator.new in rules.
- CI: actions pinned by SHA, Godot sums verified, ubuntu-26.04 pinned, per-merge concurrency group, one release at a time, docs-only merges build nothing, packages only on need, ruleset requires the checks on main; 30 main runs: 28 green, the 2 reds were a real test bug (#1108) and a timing flake; 4 PR failures were all real catches.
- Job times: checks 47 s, lint 10 s, export 51 s, frames 100 s (9 % of limit), pc/android <90 s, smoke 92-400 s (<=46 %).
- Every request fuzzed with junk (`_test_every_request_junk`), each new request (KIT, CLEAR_LAND, VESSEL_JUMP, TOP_TAP) has a security case, protocol version bumped to 4.
- Docs of the new mechanics (time-weather.md, wildlife/rules.md, bag-vitals.md) match the constants I spot-checked (WASH_*, ICE_THIN, BREAK_SECONDS).
- Golden land hash (generation_test.gd:52) guards old worlds' terrain.

## Not covered
- Did not run any Godot test or measure; the per-step server cost (TEST-109) and pack-hunt body persistence are unverified.
- tools/ generators (make_*.py/gd), hand_art, shot tool internals, content_report/balance_report, web_patch/web_cache beyond reading names.
- `lang_check.py`, `library_check.py`, `prune_releases.py`, `release_notes.py` logic not read.
- Per-system overview pages beyond time-weather, wildlife/rules, bag-vitals for contradictions; the RU copies.
- CI logs of failed PR runs read only for the first failing line.
