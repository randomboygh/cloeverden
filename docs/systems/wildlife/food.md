# Beasts that come to food

Part of [Beasts](../wildlife.md). `src/shared/game/beasts/wildlife_forage.gd`, a part of the chain between the feeding
(`wildlife_feed.gd`) and the day.

**Purpose.** Food left lying and a ripe bed draw the bear, the boar and the fox from afar, so a player learns to keep meat in a
chest and to fence the beds, or uses the food to draw a beast. Nothing is broken: a beast only eats. The user's picks: the plan's
decision 375 (2ав line 5).

- **What draws.** A body, and an item whose `lures` is `meat` (raw and roasted meat, fish, carcasses) or `crops` (roots, fruit), lying
  on the ground. What nature let fall lies its time (`WorldData.lies_light`) and draws none: it is for those who gather. Nothing in a
  chest or a bag draws.
- **Who comes.** Every meat eater that is hungry (`SCAVENGE`) eats such meat within its sight (`_feeds`, `_food_near`), the crow too. A kind
  with a `nose` (cells) scents what it `forages` that far off, once in `SNIFF_EVERY` s (`_forages`, `_scent`): the bear and the boar both
  sorts, the fox meat. A flock goes behind its lead, each to food of its own.
- **Ripe beds** draw them from dusk to dawn (`BED_HOURS`); in the deep of the night those with a home sleep. One beast eats `crop_beds` (1) of
  them in `CROP_TIME` s each and with it `crop_takes` of the harvest: 1 leaves an empty bed (`ActionsFarm.peck`), of a giant half goes. A bed
  under a roof or one a crow has pecked is let be.
- **After it** no food draws it for `FULL_DAYS` of the game's days, after food it could not reach or a fright `GAVE_UP_DAYS`.
- **A heap** is eaten a thing at a time (`_eat_piece`, `PIECE_TIME`), as many as the beast is hungry for.
- **What keeps it off** (`_fit`): a fire's or a light's reach (`scares`), water over it, somebody it fears by it. A torch in the hand drives it from
  its meal as from anywhere. A fence stops it, the fox too: where the straight way is barred (`walks_to`) the way is looked for by
  `WayIn`, `FARE_LOOKS` cells a tick for one beast at a time (`step_fares`): in by a gap or an open gate, else round the fence for `PROWL` s and away.
- **The way** is the state `wander` with the cause `food` (`Fare`, `Animal.fare`), so it still looks up at who comes near; at the food it is `eat`,
  on the screen with its head down (`Creatures._frame`, the frames of `graze`).

**Mice.** A species with `nibbles` (the mouse) eats a piece out of a feeder or a trough (`Fare.crib`) or a little of a ripe bed, and is called
by `Cats`, not met in the land ([cats.md](cats.md)).

**Bait.** A trap that is to draw a large beast lays an item with `lures`, or gives the beast a `Fare` of its own.

**Test.** `tests/unit/beasts/wildlife_forage_test.gd`.
