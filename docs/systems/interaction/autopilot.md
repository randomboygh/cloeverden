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
| `pilot_look.gd` | where the world gives a thing (`sources`, read off the content), the look round for the nearest one, `LOOK_USEC` a frame (`_look`) |
| `pilot_hands.gd` | the jobs (`_run`): pick up, gather, mow, fell, dig, climb out of a pit, hunt, set down, craft, roast, feed the fire, stow |
| `pilot_make.gd` | how a thing is come by (`_get_thing`): worked out anew each time from the bag, the recipes and `sources` |
| `pilot_body.gd` | what the body needs, before any work (`_needs`): a beast, wounds, thirst, hunger, cold, the night, death and the sack |
| `pilot_house.gd` | the first home: the smallest ready blueprint open from the start, laid near the camp and built `LOAD` blocks at a time |
| `autopilot.gd` | the switch, a frame of it (`step`), what comes next (`_next`, `_aims`, `_book_aims`), the bag emptied, clothes put on |

## What it goes for

1. The milestones of the first day (`FirstDay`), then food laid by, a knife, a pickaxe, a shovel, a chest, the hut.
2. The nearest steps of the knowledge book (`NearestSteps`).
3. With nothing to be come by, a walk into new land.

An aim that cannot be come nearer to is left for `AIM_LEFT_MS`, a place for `SKIP_MS`, a job goes on `JOB_MOST` seconds at the most: so
it never stands at one thing for good. Things are asked for by what the content says of them, no item is named in the code.

The stick or the action button takes the body over; it goes on `YIELDS` seconds after they are let go. The panel
(`src/client/ui/hud/pilot_panel.gd`) tells what it does and what for; its cross ends it.

## Pitfalls

- `TapWalk` measures its reach from the middle of the body: a place on the ground is given with `HANDS_UP`, else it is
  never reached.
- The first look into `NearestSteps` and the tables of `sources` take up to 0.1 s on a PC: both are made in `turn`.
- A house is built from two cells off its walls (`_stand_by`): a block does not go where a body stands.
- The land a server keeps round its start (`Peace`) is no one's to dig or build on: `_on_open_land`.

Tests: `autopilot_test.gd` (sources, the first day from the world alone, food), `save_test.gd` (`_autopilot`).
