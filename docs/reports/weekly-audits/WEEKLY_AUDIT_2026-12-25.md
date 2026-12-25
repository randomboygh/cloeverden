# Weekly audit 2026-12-25

A scheduled run of the weekly audit by the rules of the owner's `weekly_audit.md` in the narrowed form: the changes
since the previous audit and a re-check of [OPEN_ISSUES.md](OPEN_ISSUES.md). History, not instructions.

## A. General information

| | |
|---|---|
| Date | 2026-12-25 |
| Commit | `3ed9881` on main, «Gem caves under the far lands, their druses and ornaments» (#1769) |
| Branch | `claude/project-thread-tme57p`, equal to `origin/main`; working tree clean at the start |
| Previous audit | [2026-12-18](WEEKLY_AUDIT_2026-12-18.md), `3cc4fa3` (#1444) |
| Range | `3cc4fa3..3ed9881`: 322 commits (#1445–#1769), 2303 files in `src content tests tools .github` (+164 411 / −15 123); of them `src/server` and `src/shared` 190 files (+25 409 / −2 735), `src/client` 347 files (+52 277 / −7 504) |
| Method | Godot 4.5.1. The diff read by hand as section C says, the rest grepped for rule breaks. A suspected bug was tried in a throwaway script on the game's own classes (headless, called as the server and the client call them, not over a socket); each fix has a check that fails on the old rules and passes on the new ones. |

Main went on while the audit ran (#1770–#1781). They are not part of it. Several of them fix bugs that were in the
audited commit and that this audit did not find itself, the weightiest: clothes lost when put on out of a backpack (#1772),
a body held by the block it dug last (#1775), a tap over the head in a tunnel that drank the lake above or dug the wall
behind (#1777), names and marks off their place at a tilted camera (#1778), walking on along the bottom down a sloping bed
until the water closed over the head (#1779).

## B. Overall state

Good. Nothing Critical or High was found. Four Medium and six Low were found and fixed here, one more Low is fixed by #1782, three new Low stay open.
Every check passes but the frame timing, which is at its edge in this container: after the fixes `frame_test` missed 1 of its
150 checks in two runs, another one each time, and none in the third; `frame_browser` missed 1, then none (section F). CI's
`frames` has the last word.

| | Critical | High | Medium | Low | All |
|---|---|---|---|---|---|
| Found by this audit | 0 | 0 | 4 | 10 | 14 |
| Fixed in it (WA-072 of the last audit with them) | 0 | 0 | 4 | 7 | 11 |
| Closed as fixed by other pull requests (WA-067, WA-086) | 0 | 0 | 0 | 2 | 2 |
| Left open | 0 | 0 | 0 | 9 | 9 |

## C. Changes, and what was read

A very large week (322 commits, 194 the week before); `Protocol.VERSION` went 6 → 31, the stage to 0.6.

- **Servers and people:** a sealed connection and an identity by the device's key pair (#1662), one's own world's character on one's server (#1737, #1755), servers found on the local network (#1558), the greeting and the rules of fights shown before joining (#1698), restart after a crash (#1588), a peaceful circle (#1715), the fight journal (#1743). A client is told only what its screen shows (#1663, #1668, #1681).
- **Together:** trades (#1566), duels (#1635), team invitations, calls and the shared map (#1573, #1594).
- **Work:** stations that work by themselves (#1491, #1675, #1736, #1756), the craft queue with parts and while away (#1509, #1554, #1697), mastery (#1753), the whetstone (#1741), marks of makers (#1561).
- **Building:** blueprints, copies of buildings, roof shapes, lights on walls (#1623, #1680, #1612, #1563, #1544), pits water fills (#1464).
- **World:** a yard of hens and sheep and beasts by night (#1701), the salmon run, dry lands, springs, gem caves, finds of the jungle, the cold and the volcanoes, rare phenomena, bottles by sea (#1586), cards (#1711).
- **Under it:** the menu before the scripts (#1674), a smaller web build (#1667), the `phone` job (#1653), a nightly half-hour run (#1694), shader checks (#1658), browser memory (#1683, #1764).

| Read in full (the diff, or the whole of a new file) | Only grepped, or covered by the checks alone |
|---|---|
| `src/server` (25 files); `src/shared/net` (6); `src/shared/game` (about 115); of `src/shared/world`, `content`, `log` 33 files: saves, migrations, tables, generator, content loading, items, crafting | of `src/shared`: `content_schema`, `content_graph`, `content_fields`, the demo and test worlds, `lang`, `illnesses`, `voxel_raycast`, `plants`, `world_options`, `land_relief`, `bushes`, `skills`, `content_mods`, `terrain` |
| `src/client`: the root (18), `net` (15), `game` (28), `input` (21), `world` (21); of `ui` 20 files, those with requests, saves or files first (the bag's window, the map and its sharing, trades, joining, hosting, worlds, saves file, crafting, land, team) | the rest of `ui` (about 93 files: the book, the settings, the whole map's window, the HUD and the build bar among them), `view`, `audio`, `common`, `shaders/` |
| `.github` (3); `lint`, `lang_check`, `doc_index`, `web_patch`, `android_patch`, `build_info`, `content_cache`, `content_report`, `run_all.sh`, `run_tests.gd` | the drawing, shot, promo and balance tools; `tests/` |
| | content data (363 YAML files besides `lang`): `validate`, `report`, `balance`, the unit tests |

What the rules ask, over the whole diff of `src`:

- **Requests:** each request the client sends was set against the server's `_fit` shape: all fit; types, lengths, slots, reach and land rights are checked, the ones that take the hands' time are in `PACED`. Two holes were in the rules behind them: WA-074, WA-076.
- **Layers, prints, texts, ids:** no layer break, no `print`, no text of a player without a key, no `text % values` on a key; item ids in the code only for icons, the benchmark and the gallery; `push_error` at the same 15 sites (WA-071).
- **Worker threads:** what the mesher, the foliage and the terrain stage read is written on the main thread; no new static or cache is filled by a worker.
- **Saves:** new fields have a default, old saves and old bottles read; `save_test` covers the migrations.
- **One frame:** WA-083, WA-084. Known before (the owner agreed on 2026-12-25 to spread it over ticks, a task of its own): `Notice._plants` (`src/shared/game/notice.gd`), 169 columns round each player once a second, 1–5 ms on a PC.

**Players' reports:** none. No issue is labelled `crash` or titled «Crash …» or «Freeze …»; the only open one is #1419, a greeting, last touched on 2026-12-18.

## D. Problems found

Lines are those of `3ed9881`. «Reproduced»: seen in a run of the old code.

| ID | Priority | Where | Description | Status |
|---|---|---|---|---|
| WA-073 | Medium | `src/shared/game/sea_post.gd:165` (`unseal`), `:112` (`why_not`) | A written book put into a bottle for the sea was lost: the bottle's text is split at the signs the book's own text has in it, and a text over 2900 letters was cut. The finder got the note and no book, and the thrower's was gone. Since #1586. Reproduced. | Fixed |
| WA-074 | Medium | `src/shared/game/trades.gd:338` (`_key_of`) | A trade knew of a chest or a bag offered only that it holds things. Emptied after the other player had agreed, it still went through and the agreement was not asked again: a way to cheat in a trade. Since #1566. Reproduced. | Fixed |
| WA-075 | Medium | `src/shared/game/craft_plan.gd:125` (`_make`) | Making a thing with its parts did not count what a recipe takes of a group (`any`, 23 recipes: «three of any wool»). With an empty bag beside a loom six recipes could be started: a rug queued 11 jobs, all of them called off for want of materials, and «Make missing blocks» of the build mode asked for it again every 3 s. #1509 with #1609. Reproduced. | Fixed |
| WA-076 | Medium | `src/client/ui/map_share.gd:232`, `cave_map.gd:320` (`take`) | A teammate's changed game, standing within 6 units, could send map pieces of any far places: `Teams.pass_map` (`teams.gd:278`) counts bytes only, a piece packs to 25 bytes and opens a region of 256 KB. Ten seconds of it took 754 MB, were kept with the map and opened again at each start; a phone's tab would not come up (inferred). #1573, #1594. Reproduced by calls of both ends' own functions. | Fixed |
| WA-077 | Low | `src/shared/game/placed_fires.gd:210` (`refuel_light`) | A lantern hanging on a wall fell to the ground when it was filled again. Since #1544. Reproduced. | Fixed |
| WA-078 | Low | `placed_fires.gd:176` (`feed_from`) | A cold forge lit by charcoal laid into it kept the time it was lit before, so the queue's work while away was credited with hours it had been cold. #1736 with #1697. Reproduced. | Fixed |
| WA-079 | Low | `src/shared/game/placed_build.gd:413` (`move`) | Moved in the build mode, a warm soapstone stove was cold, a fire forgot when it was lit, a half melted snowman was whole. #1700, #1697; the snowman older. Reproduced. | Fixed |
| WA-080 | Low | `src/shared/game/relocation.gd:498` (`apply`) | «Moving house» (a playtest action) set hung lights down on the ground. #1505 with #1544. Reproduced. | Fixed |
| WA-081 | Low | `src/client/settings_playtest.gd:22` (`set_testing`) | Ten taps on the sparrow in the menu's own scene pushed the settings into modules that scene has not (`settings_apply.gd:266`, a script error in a debug run, passed over in a release). Since #1674. Reproduced. | Fixed |
| WA-082 | Low | `src/shared/game/vessels.gd:79` (`_hold`) | A raft's cargo takes laden chests and laden rafts, one in another without end (the weight counts); past about 50 levels what the innermost hold is cut off. Since #1531. Reproduced. | Fixed: the owner's pick |
| WA-083 | Low | `src/shared/game/decay.gd:427` (`to_dict`) | The day of each built cell is gathered in one frame at each autosave (`save_game.gd:349` every 30 s, the server's too): 20 000 built cells took 14–17 ms on this PC, 172 KB of `world.json`. Since #1630. Measured. | Open: needs plan |
| WA-084 | Low | `src/shared/game/actions_dig.gd:62` (`flood_cells`), `:243` (`dig_targets`) | Before a wall between a lake and a big hollow the look of the action button, 4 times a second, floods up to 256 cells for each cell it may not dig: 37–49 ms in a place set up for it (0.2–1 ms elsewhere). In the worlds of 4 seeds one had such a place, up to 12 ms. Since #1464. Measured. | Open: backlog |
| WA-085 | Low | various | Small ones, letters a–g in [OPEN_ISSUES.md](OPEN_ISSUES.md): the numbers of two characters made one, the copies of buildings left out of the saves' file, CI's list for `progress`, and others. Read, not reproduced. | Open: backlog |
| WA-086 | Low | `tests/save_test.gd:3001` (`_album_by_hand`) | The check of the dots on the shelves of cards fails when a wolf, a bear or a boar comes near just then: it gives a card of its own (`card_deeds.gd:242`), so a third shelf has a dot. Since #1723. Main's run of `94cd25b8` (after the audited commit) is red for it. Reproduced. | Fixed by #1782 |

Suspected and disproved: a tool's slot written over while a station is loaded (no tool that wears stacks), a craft plan
of 20 times in one request (3–5 ms at worst), a drawn weapon held through a change of hands (gives nothing more), the
player's key in the saves' file (the window says it is there and not to give it away), the search of old keys at joining
(once a connection).

## E. Fixes made

They are in the working tree with this report and go in with its pull request. No protocol, save format or balance changed.

- **WA-073:** `unseal` splits at the first mark only and puts the thing's own text together again; bottles sealed before read as they did. `why_not` refuses a thing whose text would not fit («only one small light thing fits in the bottle»). Test `actions_test` `_test_sea_post`.
- **WA-074:** the key has a copy of what the chest or bag holds, so one changed since goes out of the offer and both agreements are taken back. Test `session_test` `_test_trades`.
- **WA-075:** `_find_all` counts the group's things too, and a plan that lacks them is none. Test `character_test` `_test_parts`.
- **WA-076:** a piece opens no new region once the map holds 512 (`MapShare.REGIONS_MOST`; the caves 1024, `CaveMap.TAKEN_MOST`), an area of about 5800 by 5800 units, far over what two players walk; the same flood takes 128 MB now. Test `ui_test` `_test_map_share_most`.
- **WA-077, WA-080:** the light is put back with its `hang`. Tests `actions_placed_test` `_test_hung_lights`, `relocation_test` `_test_hung`.
- **WA-078:** one `_kindle` lights a fire, by hand or by what is laid in. Test `away_work_test` `_test_fire_times`.
- **WA-079:** `move` keeps the fire's times, the stove's warmth, the melting. Test `actions_placed_test` `_test_moved_keeps`.
- **WA-081:** the settings are pushed only where the modules are; a world begun applies them all. Test `save_test` `_start_alone`.
- **WA-072** (of the last audit): the «Unexpected NUL character» lines came from `"\u0000"` in `src/client/ui/hud_layout.gd:50` (since #1114; a Godot string holds no NUL, each read of the script printed it). It is `"-"` now; the import, `parse_check` and the tests print none.
- **WA-082** (the owner's pick, 2026-12-25): a cargo takes a laden chest, but no laden raft or boat, nor what holds one (`Inventory.hulls`); what a save has stays till it is taken out. Test `boat_test`.
- **WA-086** is not fixed here: #1782 does it at the root, stopping the world's own cards while the check runs. With a wolf's card come just before, the old check fails with the same two lines as in CI.
- A comment of `settings_store.gd` that stood over another function was put back over its own.
- Docs brought in line: `teams-land.md`, `workshop.md`, `placed.md`, `furniture-openings.md`, `time-weather.md`, `saving.md`.

## F. Re-check of the open issues, and checks run

| Issue | Result |
|---|---|
| WA-046 | Still open: no `requirements*` file. |
| WA-047 | Still open: `server_test` ends with «ObjectDB instances leaked at exit» and «78 resources still in use at exit». |
| WA-053 | Still open, widened: `validate` gives 27 warnings (21 last week), none an error. |
| WA-066 | Kept. Letters d, e, f, g, h, j, m looked up again and still so; the others cannot be told by reading. |
| WA-067 | Closed: since #1674 the menu has a scene of its own and the sparrow no longer reaches the HUD. The browser smoke test (phone) of `3ed9881` blows it up with no engine error after it. |
| WA-070 | Still open, a little more: the unit tests end with 92 (world) and 132 (game) resources in use and 11 CanvasItem RIDs, `save_test` with 78 and 2 texture RIDs. |
| WA-071 | Still open: the same 15 sites, new lines in OPEN_ISSUES. |
| WA-072 | Fixed in this audit (section E). |

Checks (Godot 4.5.1):

| Check | Result |
|---|---|
| `tools/lint.py` | pass, 7511 files, 0 problems |
| `tools/doc_index.py --check` | pass (run again after the doc changes) |
| `tools/lang_check.py --strict en,ru` | pass, 8400 phrases, 0 problems |
| `--import`, `parse_check` | pass, 868 scripts, 0 do not compile |
| `run_all.sh validate` | pass, 55 materials, 741 items, 490 recipes; 27 warnings (WA-053) |
| `run_all.sh report`, `balance` | pass, generated files fresh |
| `run_all.sh run_tests` | pass, 30 318 checks (3213 world, 27 105 game), 0 failed, 254 and 418 s side by side |
| `run_all.sh save_test` | pass, 3351 checks, 0 failed, 194 s |
| `run_all.sh server_test` | pass, 357 checks, 0 failed, 157 s |
| `frame_test`, alone | before the fixes pass, 150 checks. After them three runs: 1 of 150 failed (crafting a cord, five frames over 12.5 ms where four are allowed, one of them 12.7 ms); 1 failed (walking, in a run the whole of which was slower); 150 checks, 0 failed. Taken for this container's noise; CI's `frames` decides |
| `frame_browser`, alone | before the fixes pass, 150 checks (2 failed in a run with other work beside it). After them 1 of 150 failed (crafting at a workbench, three frames over 13.0 ms where two are allowed), 0 in the next run |
| progress tests, `shaders_*`, `perf`, `phone` | not run here (CI) |

CI: the run of `3ed9881` is green in every job (run 51805096277; `perf` and `phone` do not run on main), and so is the
nightly run on it (51806521310). Of main's later runs that of `94cd25b8` (#1774, 51814732731) is red, `save_test` by WA-086, so
its `deploy` and `release` were skipped; in the next, of `4e96821f` (#1776, 51816590810), the tests are green again (WA-086 comes
and goes), `release` and `deploy` were still queued when this was written.

The fixes on a newer main: put together with `4e96821f` in a copy, `run_tests` (30 935 checks), `save_test` (3466) and
`server_test` (357) pass, 0 failed; with `55deda6f` (#1781) the files merge without a conflict, the checks were not run on it. On `c8401d44` (#1794), with WA-082 fixed too, `run_tests`
(31 853 checks), `save_test` (4015) and `server_test` (366) pass, 0 failed.

## G. Problems left open

Nine Low: WA-046, WA-047, WA-053, WA-066, WA-070, WA-071, WA-083, WA-084, WA-085 ([OPEN_ISSUES.md](OPEN_ISSUES.md)).

## H. Risks of the next week

- Many of this week's systems meet for the first time (stations with slots, work while away, hung lights, moving, trades). Nearly all the bugs fixed here, but the map's, were at such a meeting: a new field or a new scene that older code did not know of. A field added to a thing set down should be looked for in `Placed.move`, `Placed.more_of`, `Relocation` and the bag at once.
- What a teammate's or another player's game sends on to a client is bounded on the server by bytes only; the client's own limits are what holds (WA-076).
- The book, the settings, the HUD, the whole map's window and the drawing were not read; they rest on the unit tests, the screenshots and the owner's play.
- The frame cost of a phone is known from CI's `phone` and `perf` jobs only.

## I. Final assessment

Good. A very large week, and the server side holds: every request is typed, bounded and checked for reach and rights.
What was found is at the seams between new systems; all that could lose a thing in ordinary play or cheat another player is fixed and has a test.
