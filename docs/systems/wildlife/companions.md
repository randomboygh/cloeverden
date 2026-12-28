# Birds that keep their owner company: the raven

- `src/shared/game/beasts/companions.gd` (`Companions`, a step of the session): what one brings, whom it warns of, how it heals.
- `src/shared/game/beasts/wildlife_company.gd` (`WildlifeCompany`, a part of the chain of `wildlife.gd`): how it moves, how a wild one is lured.
- `src/client/ui/map/beast_marks.gd` (`BeastMarks`): the mark of a beast it warns of.
- `content/animals/raven/`; tests `tests/unit/beasts/raven_test.gd`.

A companion is a tame flyer whose species has `brings`, `watches` or `heals_days` ([data.md](data.md)): another such bird is
data. Decision 375, line 12 of queue 2ав; the user's picks of 2026-12-28 are marked «pick». Taming, trust, the name and the card are
those of every tame animal ([bonds.md](bonds.md)).

- **Won over** (`_lured`). A wild one that sees somebody quiet hold its `tame_food` within its `sight` comes down out of the
  crowns to `LURE_AT` of them and stays while they hold it; it needs `tame_feeds` feedings, fewer of one who stands by calmly.
- **Keeps near** (`_keep_by_owner`), never on the player (pick). It stands and steps about within `FAR` of its owner on open ground, on a
  crown or a roof where there is none, flies after them when they are farther, and circles over them where there is
  nothing to stand on (water). Told to stay it lives round that place as others do. Its owner over `LOST` away (a death, a
  long ride): it comes to them as from a flight. It flees from nobody.
- **One at a time** (`one_of`): the one tamed or called goes with its owner, another that did stays where it is.
- **Brings** (pick: about once a day by itself). One that follows flies off out of sight in the light of day while its owner is under the open
  sky, about every `brings_days` × `SELDOM` (no trust) to `OFTEN` (whole trust) ± `CHANCE`; `AWAY` later it flies back with
  one of `brings` in its beak (by `share`, of those its trust is enough for) and lays it beside its owner, who is told. The thing
  is drawn by the species' `tack` sheet (`Tack.HOLDS`), so the client learns of it by `TAME`.
- **Warns** (pick: of beasts, never of players). Once a second: a beast that goes for people and is not `patient`, within `watches` of its
  owner, the nearest it did not warn of for `REMIND` seconds. It cries (`alarm`, the frames `call`), then circles over its owner for
  `CRIES` seconds. `WARNED` tells the owner alone which beast and where; the others who see the bird only that it cries. The owner sees a red
  mark with the beast's name and how far it is, at the screen's edge when it is off the screen, for `BeastMarks.SHOWN` seconds.
- **Wounded** (pick: it cannot die). A blow or a beast that catches it makes it fly away (`wound`); it is back whole after `heals_days`, less
  trusting when its owner struck it. A wild one dies as any.

Off or healing it is in `Wildlife.housed` with no coop (`Animal.leaves`, `back_at`), so it is saved and counted with the tame ones; the
save has `finds`, `away`, `carries` (`Companions.to_data`).
