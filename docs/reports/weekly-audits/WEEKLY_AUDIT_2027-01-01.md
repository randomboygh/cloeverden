# Weekly audit 2027-01-01

A run of the weekly audit by the rules of the owner's `weekly_audit.md` in the narrowed form: the changes since the
previous audit and a re-check of [OPEN_ISSUES.md](OPEN_ISSUES.md). History, not instructions.

## A. General information

| | |
|---|---|
| Date | 2027-01-01 |
| Commit | `70ad71da` on main, «A full bag no longer stops the game at each thing gathered» (#2082) |
| Branch | `claude/project-thread-utedlb`, moved to that commit; working tree clean at the start |
| Previous audit | [2026-12-25](WEEKLY_AUDIT_2026-12-25.md), `3ed9881` (#1769) |
| Range | `3ed9881..70ad71da`: 311 commits (#1770–#2082), 5093 files (+301 450 / −130 482); of them `src` 927 files (+111 182 / −26 632): `src/server` and `src/shared` 290, `src/client` 637. Many are moves into topic folders (#1998) |
| Method | Godot 4.5.1. The diff read by hand as section C says, the rest grepped for rule breaks or not looked at. A suspected bug was tried in a throwaway script or a check on the game's own classes, headless; each fix has a check that fails on the old rules and passes on the new ones. |

Main went on while the audit ran (#2083, #2084): not part of it.

## B. Overall state

Good for who plays, with one warning: the nightly run has been red since 2026-12-29, and no fix for it is in the range. Nothing
Critical or High was found; one Medium (slow growth in the browser, WA-090) is open. Two Low were fixed here.

| | Critical | High | Medium | Low | All |
|---|---|---|---|---|---|
| Found by this audit | 0 | 0 | 1 | 5 | 6 |
| Fixed in it | 0 | 0 | 0 | 2 | 2 |
| Closed as fixed by other pull requests | 0 | 0 | 0 | 0 | 0 |
| Left open | 0 | 0 | 1 | 12 | 13 |

## C. Changes, and what was read

`Protocol.VERSION` went 31 → 60.

- **Animals:** horses, donkeys with carts, dogs, cats, ravens, cows, pigs and goats to tame (#1771, #1945, #1952, #1957, #1960, #1967, #1974, #1979); beasts of the deserts, swamps, mountains and caves, with homes and young (#1963, #1984, #1990, #1999, #2008).
- **The look and the sky:** animals, trees, shores drawn anew (#1930, #1964, #1968, #1989, #1992); eclipse, meteorite, sea of fog (#1871, #1886, #2070).
- **Moving, fighting, hunting:** diving, shields, a dash, fire arrows, zip lines, cast nets, traps for large beasts (#1909, #1911, #1954, #1956, #1975, #2063, #2064).
- **Home and crafts:** mosaics, ivy, aquariums, trees in tubs, a music box, cooking out of anything, outfits (#2040, #2044, #2052, #2071, #2072, #2081).
- **Together:** chess, draughts, durak and poker, drawings, thanks, names for the land, sky lanterns (#1908, #1944, #2036, #2055, #2060, #2067).
- **Servers and saves:** a character's code between devices, backups, a tunnel by itself, a server apart from the game (#1783, #1812, #1814, #1857, #1947); an old world brought up to date (#2024).
- **Under it:** rules in topic folders (#1998), partial updates in the browser (#2038), hands at random and 16 players every night (#1832, #1854).

| Read by hand (the diff, or the whole of a new file) | Only grepped, or not looked at beyond the checks |
|---|---|
| `src/server`: all but `tunnel.gd`; of `server_load.gd` the start only | `tunnel.gd` |
| `src/shared/net`; `src/shared/world`: saves, holds, migrations, doors; `content/mod_zip`, `dishes` | the generator and `world_gen.gd`, `landforms`, `currents`, `grass`, `land_caves`; the rest of `content/` |
| `src/shared/game`: the things set down (`placed*`, `relocation`, `decay`, `rooms`), the bag, `own_player`, drawings, music boxes, board and card parties with poker's rules, zip lines, cast nets, lanterns, ivy, tubs, traps, riding and tack, companions, yard, chores, outfits, pot cooking, whetstone, whales, eclipses, meteorites, the actions (`actions_*`), session, trades, teams; of the beasts `wildlife_dog`, `drive`, `company`, `pack`, `homes`, parts of `cats` and `strikes` | the rules of durak, chess and draughts, `card_bots`, `carvings`, `statues`, `specimens`, `knowledge`, `notice`, `vitals`, `body*`, `clock`; of the beasts the caves, flight, heights, forage, day, hulls, garden, shore |
| `src/client`: `net` (the mirror, the local host, the copies of the server), saves and their file, `main.gd`, moving, chest marks; a part of the bag's window | the rest of `src/client` (about 600 files: `view`, `world`, `input`, nearly all of `ui`, `audio`), `shaders/`, `tools/`, `.github/`, the tests, the content's YAML (by `validate` only) |

What the rules ask, by `grep` over the whole diff of `src`:

- **Layers, prints, texts:** no layer break, no `print` outside the journal, no key with `%`, no player's text without a key, nothing read past `Content`.
- **Requests:** those read check types, reach and land rights; every kind of message the server sends is taken by the client's mirror. `security_test` and `request_fuzz_test` pass.
- **Ids in the code:** a few new ones in quotes (`tools:wooden_bow`, `tools:leather_sling`, `tools:iron_sword` and others); where they stand was not looked up.
- **Things set down:** every thing that carries a maker's mark was put down and taken up in a script with a mark, a quality and a dye: all came back but the heaps, hills and nests of beasts, which are dug away on purpose. `move` was checked by reading only.

**Players' reports:** none. No open issue is labelled `crash` or titled «Crash …» or «Freeze …»: the open list holds pull requests only, so there are no versions, devices or repeats to name.

## D. Problems found

| ID | Priority | Where | Description | Status |
|---|---|---|---|---|
| WA-087 | Low | `src/shared/game/player/own_player.gd:194` (`renumber`) | When two characters of a world become one, the notes, books and maps in a tame animal's saddlebags or cart and the names given to the land kept the old number: the player could no longer mend their own. Reproduced by the new checks. | Fixed |
| WA-088 | Low | `src/shared/game/placed/music_boxes.gd:56` (`put_in`) | A melody put into a music box wiped its maker's name. Since #2071. Reproduced. | Fixed |
| WA-089 | Low | `tools/long_server.py:62`, `src/server/server_load.gd:229` | The nightly job `server` is red: «things set down: +123.3 an hour, the limit is 100» (2026-12-29), +127.6 (12-30). Laps with 8 players: 26, 42, 59, 72, 80 things, against 5 on 12-28. They are the homes of beasts: after one lap here 31 of the 34 things in the save were dens, holes and nests (#1963). The limit is older than they are. | Open: backlog |
| WA-090 | Medium | `.github/workflows/nightly.yml`, job `browser` | The game in a browser grows with the time played: objects +3180 an hour (the limit is 2000), small blocks +13.2 and +15.5 MB (10) on 2026-12-29 and on the audited commit; on 12-30 +1850 and +7.1, within the limits. Before 12-29: +425 and +600 objects. Each lap of the same walk ends with more objects, more slowly towards the end. Not traced. | Open: needs plan |
| WA-091 | Low | `src/shared/game/placed/placed.gd:470` (`tap_top`), `placed_build.gd:343` (`take_up`) | A thing set on a table comes back of ordinary quality: a music box of 3 came back of 50 (reproduced); cocoa and chocolate go the same way by the code. Older than the range. | Open: backlog |
| WA-092 | Low | `tests/save_test.gd:10543` (`_line_aside`) | «And back in its place» failed once in three runs here: the line stood at a height of 135, not 84. The cause was not found; the left column may hold another line by then. | Open: backlog |

Looked at and found in order: the shortest rope given back by a zip line (documented), poker's chips, what a player who
leaves was carrying or casting, shutters taken down without their quality.

## E. Fixes made

They go into main in one pull request with this report. No protocol, save format or balance changed.

- **WA-087:** `renumber` goes into the animals' bags and the names of the land. Test `own_player_test` `_test_renumber`: 2 of 100 checks failed before, 0 after.
- **WA-088:** the box keeps the name after the melody, as other signed things do; a melody so long that the name has no room goes in without it. Test `music_boxes_test` `_test_marked`: 2 of 86 checks failed before, 0 after.
- Docs brought in line: `docs/systems/network/identity.md`, `docs/systems/crafting/music-box.md`.

## F. Re-check of the open issues, and checks run

| Issue | Result |
|---|---|
| WA-046 | Still open: no `requirements*` file. |
| WA-047 | Still open: `server_test` ends with 119 resources in use (78 last week). |
| WA-053 | Still open, widened: 57 warnings (27 last week), none an error. |
| WA-066 | Kept. Letters d, f, g, h, j, m looked up and still so; the others were not. |
| WA-070 | Still open, more: 135 (world) and 209 (game) resources in use after the unit tests, 121 and 174 after `save_test`. |
| WA-071 | Still open: 15 sites again, one of them new. |
| WA-083, WA-084 | Still open, the code is the same; not measured again. |
| WA-085 | Still open. Letter a is down to the counts of fights: what lies on the ground keeps its number on purpose (`identity.md`). |

Checks (Godot 4.5.1), after the last change of code; `parse` and the four below it ran side by side:

| Check | Result |
|---|---|
| `tools/lint.py` | pass, 9494 files, 0 problems |
| `tools/doc_index.py --check` | pass |
| `tools/lang_check.py --strict en,ru` | pass, 11 434 phrases, 0 problems |
| `--import`, `parse_check` | pass, 1345 scripts, 0 do not compile |
| `run_all.sh validate` | pass, 60 materials, 943 items, 616 recipes; 57 warnings (WA-053) |
| `run_all.sh run_tests` | pass, 52 106 checks (4208 world, 47 898 game), 0 failed, 596 and 575 s of the 750 allowed |
| `run_all.sh save_test` | **failed**: `story` 1 of 1420 checks (WA-092), `windows` cut off at its limit of 300 s. Played again alone both pass: 1420 and 7232 checks, 0 failed (`windows` in 222 s). Before the fixes both passed side by side, in 252 and 297 s |
| `run_all.sh server_test` | pass, 515 checks, 0 failed, 326 s |
| `frame_test`, `frame_browser`, progress tests, `report`, `balance`, `shaders_*`, `perf`, `phone` | not run here (CI): the fixes do not reach them |

CI: `build.yml` is green on `70ad71da` (run 53155888338) and on the ten runs of main before it. The nightly run was green on
2026-12-28, red on 12-29 (run 52423139496: `server`, `browser`) and 12-30 (52651453504: `server`). On the audited commit
(53157719527) `browser` is red and `hands` green; `server` had not ended when this was written.

## G. Problems left open

One Medium: WA-090. Twelve Low: WA-046, WA-047, WA-053, WA-066, WA-070, WA-071, WA-083, WA-084, WA-085, WA-089, WA-091,
WA-092 ([OPEN_ISSUES.md](OPEN_ISSUES.md)).

## H. Risks of the next week

- While the nightly run is red for the homes of beasts, a true leak on the server would not be noticed.
- The client was hardly read: about 600 changed files of it rest on the tests, the screenshots and play.
- The time limits of the tests are near: in this container `save_test` `windows` took 297 s of 300 on the audited commit, and the unit tests three quarters of theirs.
- A new field of a slot or of a thing set down is still easily forgotten where another system writes the slot anew (WA-088, WA-091).

## I. Final assessment

Good. The server's side and the rules read hold; what was found there is small. The one thing to take up first is the
growth in the browser (WA-090).
