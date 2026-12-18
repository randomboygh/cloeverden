# Weekly audit 2026-12-18

A manual run of the weekly audit by the rules of the owner's `weekly_audit.md` in the narrowed form: the changes
since the previous audit and a re-check of [OPEN_ISSUES.md](OPEN_ISSUES.md). History, not instructions.

## A. General information

| | |
|---|---|
| Date | 2026-12-18 |
| Commit | `3cc4fa3` on main, «Progress test: fibre is cut from grass, not twisted of pulled weeds the bot is handed» (#1444) |
| Branch | `claude/project-thread-9vlgqv`, equal to `origin/main`; working tree clean at the start |
| Previous audit | [2026-12-11](WEEKLY_AUDIT_2026-12-11.md), `33aa200` (#1249) |
| Range | `33aa200..3cc4fa3`: 194 commits (#1250–#1444, #1253 is the previous audit), 2133 files in `src content tests tools .github` (+71 972 / −5 408, most of it new art, content data and tests). The clone was shallow; `git fetch --deepen=400` made the range listable. |
| Method | Godot 4.5.1 fetched from the official release. Read: the whole server and protocol diff (`protocol.gd`, `requests*.gd`, `cheats.gd`), the new requests' rules (`presence.gd`, `music.gd`, `workshop.gd` redye, `placed.dye`), `save_writer.gd` in full. The rest of the diff (about 70 000 lines, mostly content and client UI) was grepped for rule breaks (`print`, `push_error`, `FileAccess` on mods, `arguments` in JS, `template % values` in texts, new `static var` in the worker-thread files), not read line by line. |

## B. Overall state

Stable: every check passes and nothing Critical, High or Medium was found. Three Low found, none fixed.

| | Critical | High | Medium | Low | All |
|---|---|---|---|---|---|
| Found by this audit | 0 | 0 | 0 | 3 | 3 |
| Fixed in it | 0 | 0 | 0 | 0 | 0 |
| Closed | 0 | 0 | 0 | 0 | 0 |
| Left open | 0 | 0 | 0 | 8 | 8 |

## C. Changes, and what was read

The week is mostly content and features: fishing, farming and food (beekeeping, fermenting barrel, smokehouse, cellar,
compost, greenhouse, scarecrow, giant crops, weeds on beds, crossing flowers, fish pond, crayfish trap, trophy fish),
music (instruments, melody editor, ABC tunes, melodies in sync by the server's clock), books, paintings, rugs, banners,
photo mode, skills (Smithing, Physique, Herbalism, recipe levels), work in a group, wildfire and lightning, far islands
with coral reefs. Under them the optimization rows 5–26 (saves written by a worker thread, chunks and terrain built in
worker threads on PC and Android, light layers, frame pace limits), the benchmark and its `perf` check against main in CI
(`build.yml`), and the rename to Cloeverden (`PASSWORD_ENV` is now `CLOEVERDEN_PASSWORD`, saves folder follows the name).

Server and protocol (all read): `Protocol.VERSION` 4 → 6 (TIME, PRESENCE); new requests `REFUEL`, `OPEN`, `PROP_RING`,
`PROP_PLUCK`, `PIN_TAP`, `PAINT`, `BOOK_WRITE/SHELVE/TAKE`, `MELODY_*`, `PLAY_*`, `TIME`, `KITE`, `CREW_JOIN`,
`PRESENCE`, `REDYE_THING`; new cheat keys `noclip` and `wildfire`.

- Types are checked by `_fit` for each; lengths are bounded (`PAINT_MAX`, `BOOK_*_MAX`, `SIGN_MAX`, parts count, dye id length); slots by `_slot`; reach by `_near`; land rights by `territory.may` (redye, dye, turn). Tests in `security_test.gd` cover the music requests (lines 763–774) and others.
- Requests that take no hands' time but fan out to other players are rate-limited by the new `SPARING` list (6 per 2 s); the work ones joined `PACED`. `PLAY_NOTE` has its own per-second cap in `Music.note`.
- `Presence.tell`: a state from a fixed list, NaN refused, `ago` clamped to an hour.
- `Cheats.apply`: the new `wildfire` is bounded (`FIRE_TREES`, `FIRE_REACH`) and skipped for a dead player.
- `SaveWriter` (saves in a worker thread): the task touches only bytes made on the main thread and its own members; the owner `finish`es it before another save; `Journal` is thread-safe (mutexes), so the `push_error` in the store reaches it from the worker.
- Worker-thread rule: the new `static var`s in `grass.gd` are filled by the content-load function on the main thread (as `_rules_*` before them), not by `Foliage.step`.
- `build.yml`: a new `perf` job (pull requests only, not required) and artifact names renamed; actions are pinned by hash as before.

## D. Problems found

| ID | Priority | Where | Description | Status |
|---|---|---|---|---|
| WA-070 | Low | `tests/run_tests.gd`, `tests/save_test.gd` | `run_tests` ends with «69 resources still in use at exit», `save_test` with 4 leaked `DummyMesh` RIDs; both leak world scripts (`placed.gd`, `world_gen.gd`, `world_store.gd`…). WA-047 had said `run_tests` was clean. | Open: plan in OPEN_ISSUES |
| WA-071 | Low | `src/shared/world/world_store.gd:394…549`, `world_gen.gd:582…608`, 5 more sites | 15 `push_error` calls in `src/`, where CLAUDE.md asks for `Journal`. Nothing is lost (the logger forwards them) but the category is «engine». | Open: plan |
| WA-072 | Low | import / parse_check | Four «Unexpected NUL character» lines; no text file in the tree holds a NUL. | Open: plan |

No layer, security, translation or frame-budget break was found in what was read or grepped. `lint` and `lang_check` are clean.

## E. Fixes made

None. The three findings need a trace or a check of how the test runner counts engine errors first (plans in OPEN_ISSUES).

## F. Re-check of the open issues, and checks run

| Issue | Result |
|---|---|
| WA-046 | Still open: no `requirements*` file. |
| WA-047 | Still open, changed: `server_test` ends with the ObjectDB line only (the CanvasItem RID is gone); the rest moved to WA-070. |
| WA-053 | Still open, widened: `validate` gives 21 warnings (dead ends `blank_book`, `book`, `kite`; twelve placed things the station of no recipe; six twin groups from new content). No errors. |
| WA-066 | Kept: carried list, not re-opened. |
| WA-067 | Still open: `menu_backdrop.gd:417` still calls `unlock_testing`, which calls `_place`. |

Checks (Godot 4.5.1):

| Check | Result |
|---|---|
| `tools/lint.py` | pass, 6126 files, 0 problems |
| `tools/doc_index.py --check` | pass (run again after the doc changes) |
| `tools/lang_check.py --strict en,ru` | pass, 5988 phrases, 0 problems |
| `--import`, `parse_check` | pass, 588 scripts, 0 do not compile |
| `run_all.sh validate` | pass, 48 materials, 581 items, 447 recipes; 21 warnings (WA-053) |
| `run_all.sh report`, `balance` | pass, generated files fresh (no diff) |
| `run_all.sh run_tests` | pass, 16 484 checks, 0 failed, 347 s |
| `run_all.sh save_test` | pass, 592 checks, 0 failed (leak lines: WA-070) |
| `run_all.sh server_test` | pass, 213 checks, 0 failed |
| `frame_test`, progress tests, `perf` | not run (CI) |

## G. Problems left open

Eight Low: WA-046, WA-047, WA-053, WA-066, WA-067, WA-070, WA-071, WA-072 ([OPEN_ISSUES.md](OPEN_ISSUES.md)).

## H. Risks of the next week

The worker-thread work (chunks, terrain, saves) is covered here by the unit, save and server tests only; its behaviour on a
phone and the frame cost rest on `frame_test`, the new `perf` job and the owner's playtests. The client diff (the music,
photo mode and book windows, 1000 lines each) was sampled, not read. Twelve new placed things are the station of no
recipe (WA-053): harmless while they are only set down, a nag if the validator is ever made strict.

## I. Final assessment

Good. A very large week (194 commits) with the server side clean: every new request is typed, bounded, reach- and
rights-checked and mostly rate-limited. Three Lows found, all in test and tooling noise.
