# Weekly audit 2026-12-11

A manual run of the weekly audit by the rules of the owner's `weekly_audit.md` in the narrowed form: the changes
since the previous audit and a re-check of [OPEN_ISSUES.md](OPEN_ISSUES.md). History, not instructions.

## A. General information

| | |
|---|---|
| Date | 2026-12-11 |
| Commit | `33aa200` on main, «Fallen leaves never lie under a roof» (#1249) |
| Previous audit | [2026-12-04](WEEKLY_AUDIT_2026-12-04.md), `c8933da` (#1125) |
| Range | `c8933da..33aa200`: 123 commits (#1126–#1249, #1127 is the previous audit), 370 files in `src content tests tools` (+13 357 / −2 013). The clone was shallow; `git fetch --deepen=200` made the range listable. |
| Method | Godot 4.5.1 was not in the container: fetched from the official release into `/tmp`. Read in full: everything under `src/server/`, `src/shared/game/session.gd` and the protocol-facing parts; the client diff was grepped for rule breaks (print, `push_error`, `FileAccess` on mods, untranslated texts, JS snippets with `arguments`), not read line by line. |

## B. Overall state

Stable. Every check passed. Nothing Critical, High or Medium is open.

| | Critical | High | Medium | Low | All |
|---|---|---|---|---|---|
| Found by this audit | 0 | 0 | 0 | 1 | 1 |
| Fixed in it | 0 | 0 | 0 | 1 | 1 |
| Closed | 0 | 0 | 0 | 0 | 0 |
| Left open | 0 | 0 | 0 | 5 | 5 |

## C. Changes, and what was read

The range is mostly rendering and shadows (fires, torches, trees, grass, sky), the benchmark and its own world
(`bench_land.gd`), shader warm-up, inventory and knowledge-book UI, web keyboard and focus work, weather and effects.
Server-side and protocol changes (all read):

- `PLAN` request: a tenth argument, the eraser's `Plans.ONLY_*`. Types by `_fit`, the range by `ONLY_ALL..ONLY_THINGS`; `security_test.gd:498` covers a bad type, a bad value and extra arguments.
- `BAG_MOVE` / `BAG_ALL` into a chest: what does not fit goes on into the other chests within reach (`requests_bags.gd` `_chests_beyond`). They come from `Placed.chests_near(…, who)`: the reach is the hand's, and land rights are checked by the territory «chests» right. Tested in `net_requests_test.gd:342`.
- `Player.take_input`: `body.bumped` kept across `_take_claim` (doors opened over the server); the value is the server's own, not the client's.
- Server config: `real_time`, `real_season`, `season_days` (clamped 1..91, NaN to the default); `security_test.gd:1008`. `apply_settings` is reached only from the hosting client (`server_link.gd`), not from a socket.
- `Runner.held`, `Journal.trace` calls (a no-op without a sink), `PlayerLink._on_plan` sends the whole blueprint on a reload.

## D. Problems found

| ID | Priority | Where | Description | Status |
|---|---|---|---|---|
| WA-069 | Low | `src/shared/world/bench_land.gd:43` | The benchmark world's plan read failure went to `push_error`, not `Journal` (CLAUDE.md: logs via `Journal`). | Fixed: `Journal.error("bench", …)`; the script parses. |

No layer, security, translation or frame-budget breaks were found in the range. `lint`, `lang_check` (4246 phrases) and the layer checks are clean.

## E. Fixes made

`src/shared/world/bench_land.gd`: `push_error` replaced by `Journal.error` (WA-069).

## F. Re-check of the open issues, and checks run

| Issue | Result |
|---|---|
| WA-046 | Still open: no `requirements*` file. |
| WA-047 | Still open: `server_test` ends with «1 RID of type CanvasItem was leaked» and «ObjectDB instances leaked at exit». |
| WA-053 | Kept: `validate` not re-run (little content data changed). |
| WA-066 | Kept: carried list, not re-opened. |
| WA-067 | Still open: `menu_backdrop.gd:417` still calls `unlock_testing`. |

Checks (Godot 4.5.1):

| Check | Result |
|---|---|
| `tools/lint.py` | pass, 4881 files, 0 problems |
| `tools/doc_index.py --check` | pass (run again after the doc changes) |
| `tools/lang_check.py --strict en,ru` | pass, 4246 phrases, 0 problems |
| `--import`, `parse_check` | pass, 505 scripts, 0 do not compile |
| `run_all.sh run_tests` | pass, 10 038 checks, 0 failed |
| `run_all.sh save_test` | pass, 482 checks, 0 failed |
| `run_all.sh server_test` | pass, 213 checks, 0 failed |
| `frame_test`, progress tests, `validate` | not run (CI) |

## G. Problems left open

Five Low: WA-046, WA-047, WA-053, WA-066, WA-067 ([OPEN_ISSUES.md](OPEN_ISSUES.md)).

## H. Risks of the next week

The rendering and shadow work is heavy and was verified here only by the unit tests and the layer rules; its frame cost and phone look rest on `frame_test` and the owner's playtests. The client diff (about 12 000 lines) was sampled, not read.

## I. Final assessment

Good. No Critical, High or Medium. One Low found and fixed.
