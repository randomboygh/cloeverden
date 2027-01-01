# The autopilot

A page of the system [interaction.md](../interaction.md): the player that plays by itself, for testing. The user's ask of
2026-12-26, the look approved 2026-12-27.

«Testing» → «Player» → «Autopilot» (`SettingsMenu._pilot_rows` → `set_autopilot` of `src/client/ui/settings/settings_playtest.gd`; for whoever
may cheat, `may_cheat`). It is not kept in the settings: a new start of the game begins with it off. Everything it does goes
the way a tap goes: the body walks by `TapWalk`, the hands ask by `Controls` and the requests of the protocol. The server sees a
player at work, nothing is new in the protocol and no rule is bent for it, so it plays on a server too.

## The parts

One chain in `src/client/input/`; a part calls only itself and earlier parts. `Controls.pilot` is the last one, `Main` calls its
`step` once a frame after the hands.

| Script | What is in it |
|---|---|
| `pilot_base.gd` | what it says (`goal`, `doing`, `changed`), the job at hand, what is left alone for a while (`_leave_alone`), the way to a place (`_go`) |
| `pilot_show.gd` | its thoughts (`_think`, keys `[pilot_th_…]` with item ids and numbers) and the bag's window it opens for what is done there (`_opens_bag`, `_opens_craft`, `_shuts_bag`) |
| `pilot_look.gd` | where the world gives a thing (`sources`, read off the content), the look round for the nearest one, `LOOK_USEC` a frame (`_look`) |
| `pilot_hands.gd` | the jobs (`_run`): pick up, gather, mow, fell, dig, climb out of a pit, hunt, set down, craft, roast, feed the fire, stow |
| `pilot_make.gd` | how a thing is come by (`_get_thing`): worked out anew each time from the bag, the recipes and `sources` |
| `pilot_body.gd` | what the body needs, before any work (`_needs`): a beast, wounds, thirst, hunger, cold, the night, death and the sack |
| `pilot_house.gd` | the first home: the smallest ready blueprint open from the start, laid near the camp and built `LOAD` blocks at a time |
| `pilot_bag.gd` | what is worth carrying (`_worths`), the bag emptied (`_empties_bag`), what was thrown away and is not picked up again (`spurned`) |
| `autopilot.gd` | the switch, a frame of it (`step`), what comes next (`_next`, `_aims`, `_book_aims`), the watch over getting nowhere (`_stuck`), clothes put on |

## What it goes for

1. The newcomer's hints in their order: the milestones of the first day (`FirstDay`), the fire of the night from the dusk on among
   them (`_night_fire`); then food laid by, a knife, a pickaxe, a shovel, a chest, the hut.
2. The nearest steps of the knowledge book (`NearestSteps`).
3. With nothing to be come by, a walk into new land.

An aim that cannot be come nearer to is left for `AIM_LEFT_MS`, a place for `SKIP_MS`, a job goes on `JOB_MOST` seconds at the most: so
it never stands at one thing for good. An aim has `AIM_MOST` seconds before the next has its turn (a house as long as it grows), and when
nothing comes of anything for `STUCK_MOST` seconds about one place (`_stuck`) it leaves what it was at and goes elsewhere. Things are asked for by what the content says of them, no item is named in the code.

The bag: under `FREE_SLOTS` free slots it is emptied up to `FREE_WANTED`. What an aim takes (`_uses_now`), the best tool of a kind, the
best `FOODS` kinds of food, a bed and a station are of use; the rest goes into a chest by the camp or on the ground. Junk thrown away is
kept from the pickup (`Gathering.update` sends it with «Не подбирать»), and nothing is taken by hand by the heap, as a hand takes all
that lies close together.

Thirst: fresh water is looked for `WATER_FAR` cells round; with none there it goes back to where it last drank or on into new land, `LEGS`
legs at the most (`for_water` marks such a walk, which the thirst does not break off), then works on for a while. A bank not come to
rules out the water `BANK_NEAR` cells round it.

The stick or the action button takes the body over; it goes on `YIELDS` seconds after they are let go. The panel
(`src/client/ui/hud/pilot_panel.gd`) tells what it does and what for, by which of the newcomer's hints, what the aim takes and how much of it is there (`parts`), what comes
after and the last thoughts; a tap folds it to its first lines, its cross ends it. Over the bag's window it keeps to two lines.

Nothing is done behind the player's back: a thing is made on the craft tab opened on its recipe (`LOOKS` seconds to see it, the button
lit, the queue running), what is eaten, put on or thrown away is chosen in the bag first, a chest is opened before it is filled. A
window the player has opened by hand is left alone.

## Pitfalls

- A field of an item has the schema's default, not an empty one: `prop` is «none», `bedding` 1.0. Asked as `!= ""` or `> 0` every thing is
  a station and a bed.
- The walk comes nearer than asked (`TapWalk.NEAR`) and a thick trunk takes the cells beside it: under 3 cells (`BY_TRUNK`) there is no way
  to it on open ground.

- `TapWalk` measures its reach from the middle of the body: a place on the ground is given with `HANDS_UP`, else it is
  never reached.
- The first look into `NearestSteps` and the tables of `sources` take up to 0.1 s on a PC: both are made in `turn`.
- Out of a pit (`_run_climb`): a step that looks a cell high may be too steep to get up (the ground slopes to its neighbours), and a wall over 3
  cells is out of the hands' reach at its top: the one is cut away, in the other a niche is cut first.
- A house is built from two cells off its walls (`_stand_by`): a block does not go where a body stands.
- The land a server keeps round its start (`Peace`) is no one's to dig or build on: `_on_open_land`.

Tests: `autopilot_test.gd` (sources, the first day from the world alone, food), `save_test.gd` (`_autopilot`).
