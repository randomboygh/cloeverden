# Weekly audit 2026-12-04

A manual run of the weekly audit by the rules of the owner's `weekly_audit.md` in the narrowed form: the changes
since the previous audit and a re-check of [OPEN_ISSUES.md](OPEN_ISSUES.md). History, not instructions: the paths and
line numbers are those of the day.

## A. General information

| | |
|---|---|
| Date | 2026-12-04 |
| Commit | `c8933da` on main, «Audit low rows: interface, rendering, tests and CI» (#1125) |
| Previous audit | [2026-11-28](WEEKLY_AUDIT_2026-11-28.md), `e78f09f` (#958) |
| Period | 2026-11-28 → 2026-12-04. **The audit clone is shallow: its history starts at #1077 (`4db745a`, 2026-12-02)**, so `e78f09f..c8933da` could not be listed; the 50 commits #1077–#1125 were available and read. #959–#1076 were not read in the diff; the full audit and the green runs of main stand for them. |
| Method | Godot 4.5.1 installed in the container. Run: `tools/lint.py`, `tools/doc_index.py --check`, `tools/lang_check.py --strict en,ru`, `--import`, `parse_check`, and `run_all.sh validate run_tests save_test server_test` (section F). `frame_test` and the progress tests were left to CI. |
| Full audit | The [full audit of 2026-12-03](../../history/audit/full-audit-2026-12-03/AUDIT.md) (#1114) fell in the period and its fix queue was done in #1115–#1125. It is not repeated: for the code it covered, only the fixes were checked to hold. |

## B. Overall state

Stable. Every check run here passed. Nothing Critical, High or Medium is open.

| | Critical | High | Medium | Low | All |
|---|---|---|---|---|---|
| Found by this audit | 0 | 0 | 0 | 0 | 0 |
| Closed | 0 | 0 | 1 | 0 | 1 |
| Left open | 0 | 0 | 0 | 5 | 5 |

## C. Changes since the previous audit, and what was read

The 50 commits `4db745a..c8933da` (149 files in `src/`, +7 736 / −1 124 lines) carry these themes:

- **Wildlife and the hunt (#1079, #1086, #1076–#1078).** Districts keep the beasts' numbers (`wildlife_herds.gd`: kills leave a place short, the young come in spring, fear after a kill; saved as `herds`), stalking (a slow stick is quiet, `INPUT` grew to 19 fields). Read: the new field is type-checked in `Player.take_input` (index 18, a number or NaN falls back to the full stick) and `security_test.gd` has the case; the herds' loops run per kill or per step of 0.05 day, not per frame. No problem.
- **Knowledge book (#1099, #1103, #1105, #1111).** Client UI (`knowledge_book.gd`, `book_marks.gd`) over a shared `knowledge.gd`; the marks live in `user://book.cfg`. The menu dot is computed when the menu opens (`hud_menus.gd` `_update_menu`), not per frame. Text keys: `lang_check --strict en,ru` has 0 problems.
- **Network and requests (#1109, #1119).** New requests `KIT` and `CLEAR_LAND` (`requests_social.gd`): both need `may_cheat` (the server's playtest flag or the host's key, always on in one's own game), check `_fit(args, [])` and are flagged in the security log; `security_test.gd` has a test for them. Single player now goes through the socket's checks (`paced`, `WHILE_DEAD` in `requests_base.gd`). The join is cut in pieces (`PlayerLink` `PROPS_PIECE`), rejoins and INPUT are paced, the tunnel's door counts by name. Read: no problem found; the new limits have tests in `security_test.gd` and `net_requests_test.gd`.
- **Weather, snow, storms, ice (#1095, #1112, #1113, #1123).** Wash-ups on the shore (`storms.gd` `wash_up`: a few random columns per chunk per step), thin ice (`ice.gd`, players only). Read the rules: no map-sized loop per frame; `shore` looks at 49 columns per try.
- **Content as data (#1102, #1108, #1111).** Terrain numbers moved to `terrain.yaml`; herbal tea, fossils. `validate` passes with 3 warnings (WA-053).
- **Rendering flicker on Android (#1080, #1083, #1087, #1090, #1093, #1094, #1096).** A run of test switches ended with an empty shadow pass before the sun's (#1096). Not run on a phone here.
- **The full audit's fix queue (#1115–#1125).** Item loss, chunk pinning, the big-base server, indexes, phone frame costs, scene tests, low rows. The fixes are in place and their tests pass (section F); the audit's own report has the detail.

Layer rules, checked by grep over the whole of `src/`: `src/shared/` loads nothing from client or server, `src/server/` loads nothing from the client, the client loads `src/server/` only in `local_host.gd`; no `print` outside `journal.gd`.

## D. Problems found

None new.

## E. Fixes made

None needed: nothing confirmed and unfixed was found.

## F. Re-check of the open issues, and checks run

| ID | Result |
|---|---|
| WA-068 | **Closed.** `ActionsTame.trap_biome` (`actions_tame.gd:347`) asks `WorldGen.biome_of` and remembers the biome by cell; `wildlife_test.gd` `_test_forgotten_trap` covers a forgotten chunk; `run_tests` passes. It was fixed between #958 and #1077; the shallow clone cannot name the PR. |
| WA-053 | **Changed.** The berries no longer warn; now `core:rot`, `tools:bracelet` / `tools:copper_ring` and `plants:thyme_tea` / `plants:mint_tea` (new with #1108). |
| WA-047 | Open: `server_test` still ends with «1 RID of type CanvasItem was leaked» and «ObjectDB instances leaked at exit». |
| WA-067 | Open: `unlock_testing` still has no guard; not run. |
| WA-046 | Open: no `requirements.txt`. |
| WA-066 | Open: not re-run letter by letter; no commit of the period is known to reach it. |

| Check | Result |
|---|---|
| `tools/lint.py` | 4825 files, 0 problems |
| `tools/doc_index.py --check` | docs OK |
| `tools/lang_check.py --strict en,ru` | 4206 phrases, 0 problems |
| `godot --import`, `parse_check` | 494 scripts, 0 do not compile (the import log has four «Unicode parsing error … NUL» lines from the engine, no file found: a question, harmless so far) |
| `validate` | exit 0, 3 content warnings |
| `run_tests` | 9732 checks, 0 failed |
| `save_test` | 440 checks, 0 failed |
| `server_test` | 213 checks, 0 failed |

## G. Problems left open

5: 0 Critical, 0 High, 0 Medium, 5 Low (WA-046, WA-047, WA-053, WA-066, WA-067). See [OPEN_ISSUES.md](OPEN_ISSUES.md).

## H. Risks of the next week

- The shallow history makes `git log -S` blame useless (every line seems to come from #1077): the next audit should run on a full clone.
- The Android flicker was chased by test switches; #1096 is the fix kept, its look on a phone is unchecked here.

## I. Final assessment

Nothing Critical, High or Medium. The week's large feature work (wildlife districts, the book, thin ice, washed-up things) and the audit's fix queue held under the checks run.

## Areas not fully checked, and why

`frame_test` and the progress tests (CI covers them); #959–#1076 in the diff; rendering and shaders (read, not seen); the phone.
