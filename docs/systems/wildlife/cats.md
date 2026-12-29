# The house cat and the mice

- `src/shared/game/beasts/wildlife_cats.gd` (`WildlifeCats`, a part of the chain of `wildlife.gd`): how a cat lives at home, hunts mice, runs off;
  `src/shared/game/beasts/cats.gd` (`Cats`, a step of the session): when mice come, the cat's return, the longer rested morning.
- `src/shared/game/beasts/cat_way.gd` (`CatWay` ← `way_in.gd`): its way into a house; `actions_tame.gd` (`won_over`): the taming.
- `content/animals/house_cat/` (the bundle joins begun worlds): the cat, the kitten, the mouse; `tame_food`, `tames_to` of
  `content/animals/cat/`; tests `tests/unit/beasts/cat_test.gd`.

Decision 401, line 6 of queue 2аг. A cat is a tame walker with `heals_days` like a dog ([dogs.md](dogs.md)) and `homely`; its other fields are in
[data.md](data.md). Trust, the name and the card are those of every tame animal ([bonds.md](bonds.md)), kittens those of the yard ([yard.md](yard.md)).

- **Won over.** A wild cat fed from the hand (`tame_feeds` meals) becomes the kind its species `tames_to`, of a coat by chance out of the six. Two at
  home have kittens.
- **At home** (told to stay; `_at_home`). At dusk it lies down by a burning fire within `HOME_SPAN`, at night on a bed there (two cats have room on one,
  `BED_SPOTS`), else by the fire. By day it walks about, washes (`washes`) and naps by turns (`_pastime`), and goes home when it is far off. No fence
  and no door stops it (`_floor_for`). It springs onto a bed from `HOPS_UP`. Called, it goes with its owner (`_heel`), and lies down on the bed they
  sleep in.
- **Mice.** By night, on average once in `VISIT_DAYS` of darkness for each player awake, a mouse comes out of the dark to a feeder, a trough or a ripe bed
  near them (`nibbles`), at most `MOST` at once; it eats one thing or a little of the bed (`Fare.crib`, [food.md](food.md)) and is gone. A cat with
  `mouses` creeps up, springs, and lays the mouse (`animals:caught_mouse`) by its owner; a kitten does not hunt.
- **Stroked** it stands, purrs and trusts more (`petted` frames, `Creatures.pet`, the sound `purrs`).
- **The rested morning.** One asleep on a bed with a cat of theirs or their team's on it has it `Vitals.PURRED` times as long.
- **Struck** it does not die and does not fight: it trusts less, bolts, hides (`Wildlife.housed`, `leaves` = "heal") and is home, whole, after `heals_days`.

On the bed the cat lies nearer the viewer than the sleeper; the sleeper's outline is not drawn through it (`Player.CAT_NEAR`). Its pictures are drawn by a
skeleton, `tools/art/animals/cat_joints.py`. A save keeps `lies`, `carries` and whether it hides (`Dogs.to_data`).
