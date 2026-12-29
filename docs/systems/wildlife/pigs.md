# Pigs raised from a boar's young one

- `src/shared/game/beasts/rooting.gd` (`Rooting`, a step of the session): when a tame pig roots, where, and what it finds.
- `src/shared/game/beasts/yard_flock.gd` (`_bear`, `_come_young`): several piglets at once (`bears`), of any coat (`mixes`);
  `wildlife_spawn.gd` (`_keep_by_owner`): the walk to the spot; `actions_tame.gd` (`_take_pup`): the piglet taken up.
- `content/animals/pig/` (the bundle joins begun worlds): the sow, the hog, the piglet, the lard, the truffle; tests `tests/unit/beasts/pig_test.gd`.

Decision 375, line 10 of queue 2ав; the user's picks of 2026-12-28 are marked «pick». Feeding, water, droppings, the wolf by night and
the roof are the yard's ([yard.md](yard.md)), trust, the name and the card those of every tame animal ([bonds.md](bonds.md)).

- **The piglet** (pick: carried off from the lair, as the dog's pup). The boar's young one (`animals:piglet`, `raised: pigling`) is taken up by
  its bed or its mother, and the family goes for who has it for `ROBBED` seconds. The wild one has no breeds, so the tame one gets the first
  of `breeds`: brown as a boar (pick). Two kinds, two ids: `piglet` is the boar's, `pigling` the pig's.
- **Litters.** With a hog in the yard a fed sow bears `bears` (2 to 4) piglets at once, no more than the `herd` has room for. `mixes: 1`: each
  is of any of the six coats (pick). Other animals keep `bears` [1, 1] and `mixes` 0.1.
- **Food.** `tame_food` is almost anything: rot, vegetables, mushrooms, acorns, fruit, plain cooked dishes.
- **Rooting** (pick: in the woods with its owner and at home). A species with `roots` and `roots_days` digs a thing up about once in `roots_days`
  days near where it stays, and `IN_WOOD` of that time when it follows its owner and a tree stands near the spot. By day, out of winter, fed
  and watered, not when hurt, asleep or on its way to the feeder. The spot is grass under the open sky it can walk to; the ground is
  not changed, so beds, floors and roads are safe. It roots `DIGS` seconds (state `root`, the last `root` frames of its sheet), then the
  thing lies there and the owner near is told. Its owner gone farther than `LEFT`, it leaves off and runs after them. One nobody sees finds
  one thing at most till its land is looked at again. A save has `rooted`: when it last dug something up.
- **What it finds.** One of `roots` by `share`; `wood` only with a tree within `WOOD` cells, `seasons` only in them. The truffle (pick) comes from
  there alone.
- **What it gives** (pick). `pig_carcass` holds more meat and fat than any other body, and lard: salted by hand (90 days) or smoked in the
  smokehouse (for ever).
