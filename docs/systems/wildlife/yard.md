# The yard: kept animals

Part of [Beasts](../wildlife.md). How the tame animals that are kept live (decision 239, backlog 2х.10).

**Purpose.** A tame animal whose species `eats` is kept: it lives off what its owner sets down near the place where it
was told to stay, gives something by itself for good keeping, has its young there and sleeps there. Badly kept it gives
nothing, and a hen dies after a week with nothing to eat. The yard lives by the game's days gone by (`clock.now()`), not by
the frames: one far from every player, on ground not in memory, goes on the same, so a feeder filled for a week feeds for a
week.

**Files.** `src/shared/game/yard.gd` is the last of a chain (callers preload it): `yard_base.gd` (whether one is kept or
tended, food, water, the land round, the pace, what is told) ← `yard_flock.gd` (what it gives, its young) ← `yard.gd` (the
step, the night, the beast of the night). The session makes it (`session.yard`), steps it in `step_things` and joins its
signals: `changed` (an animal is to be told anew, `Protocol.TAME`), `drunk` (`Placed.water_changed`), `dropped`
(`WorldActions.drops_changed`). The hands' side is `actions_tame.gd`; the animals walk where the yard sends them by
`Wildlife` (`Animal.going`, `still`, `raid`). The things of the yard are found without a search: `Placed.feeders`,
`catchers`, `nests` hold them as they are set down and taken up.

**The step.** In rounds of `EVERY` 2 s each tame animal is looked at once (`_look`), a few of them at each step, so a big
yard takes no long frame (some 30 µs an animal on a PC); it lives the days gone by since its last look (`Animal.lived`),
a `SLICE` at a time (`live`), at most `DAYS_MOST` 30. One the players see (`near`) walks to what it wants first, one errand at a time
(`_comes`: there, or after `COMES` 12 s where it stands, a fence being in the way); the others are served at once.

- **Food.** `Animal.food` is the days it still has enough for: `eats` portions of its `tame_food` a day, less what it
  finds itself (`grazes` × the share of grass round it, none in winter). At `PECKISH` half a day it goes to a feeder (an
  item's `feeder`) within `REACH` 6 units of where it stays; a hand feeds it too.
- **Water.** `drinks` a day, out of open fresh water near or a rain catcher (`rain_water`: a waterer, a barrel).
- **Hunger.** One whose species `starves_days` (a hen 7, a hare none) dies after so many days with nothing to eat
  (`Animal.hungry`; a portion eaten and it begins anew; thirst alone never kills). Only the days its owner or one of their
  team is in the world count (`attended`): a server's clock goes on with nobody in it, and a night away would be half a
  week. The owner is told `STARVING` 2 days before, once in `WARN_EVERY` a day for all of theirs, and when one dies; its
  body lies where it was (`Wildlife.die`), by the coop for one shut in it.
- **The pace** (`pace_of`): 0 hungry or thirsty, 1 looked after, ×`STROKED_PACE` 1.2 for a day after it was stroked,
  ×`ROUGH_PACE` 0.5 after a night in the open. By it the days of good keeping (`Animal.good`) and the wool grow.
- **What it gives.** Its egg (`lays`) every `lays_days` of good keeping: into a nest or a coop near (an item's `nest`,
  `coop`: a store), on the ground where none stands; with no room in any it waits (`due`) and the next does not grow. What
  it `sheds` every `sheds_days`, where it goes. The things on the ground are taken as nature's (`lies_until`).
- **Growing up.** A young one (`grows_to`) becomes one of those kinds after `grows_days` of good keeping, by chance: a
  kind named twice is twice as likely. It is another animal then (`Wildlife.grow_up`), of the same breed and owner.
- **Brooding.** With a `clutch` of its eggs left in a nest or a coop near and its `mate` in the family (`family`: the
  kept ones of its owner and their team round there), in spring or with a fire burning within `HEARTH` 4 units of the nest,
  one sits down on them (`BROODY` times a day on average), sits `broods_days` warm and fed days and lays nothing. Then
  as many `young` hatch, each of her breed or the mate's, `NEW_BREED` a tenth of them of any. The eggs taken, the nest
  gone, struck or called away, she gets up (`get_up`). None sits down where the family would grow past `herd`.
- **The night** (a species whose `roost` is `coop`). Out of its waking hours one told to stay goes into the nearest coop
  with room (`Wildlife.house`: out of `animals`, into `housed`; to the players it is gone, and comes back with the same
  number in the morning, one a look: `let_out`); the young take no room. Else it sleeps by a nest under a roof, else
  where it is. At midnight it is seen whether a roof is over it (`roofed`); if not it is `rough` till the next midnight:
  half the pace, and it wants a roof (`needs`).
- **The beast of the night.** While a player within `RAID_NEAR` 24 units is awake, a wild beast of a kind that `raids`
  (the fox), hunts such prey and lives there comes for one asleep in the open: once in `RAID_DAYS` a day of darkness on
  average, once a night at most to one owner, never in the night the world was opened in. One about unseen comes, else one
  is called from out of sight (`Wildlife.come`). It passes any fence (`Animal.over_fences`), breaks into a run at
  `RAID_RUSH`, and carries the bird off without a body (`Wildlife.carried_off`); feathers stay, the owner is told. A
  person, a fire or a blow frightens it off for that night. No other beast hunts a kept animal.

**Asking an animal.** The action button (`ActionsTame.tend_kind`, `tend`): a free hand strokes first, then tells it to
stay or to follow; its food in the hand feeds it; a knife shears. The request `tend` [id, "stroke" / "stay" / "follow" /
"take"] asks one by its number (`ActionsTame.ask`): `ASKS` are the reaches, a tame one obeys its owner and their team
(`keeps`), a stranger may only stroke it on the owner's land with the right «animals». Taken alive (`trapped`) it keeps
its breed, food, water, growth and hungry days in the item's text (`carried`).

**What the players see of it.** `Yard.shown` in `Protocol.TAME` (food, water, what it wants, stroked, how far what it
gives has grown, how far its eggs are, in how many days it starves), told when it changes and once it comes near; the client's copy keeps it
(`RemoteWildlife.take_tame`, the signal `tended`). From it, the user's picks of 2026-12-22 (decision 251, 8А):

- **Marks** (`src/client/game/yard_marks.gd`, `YardMarks`, owned by `Props`): over the player's own animals and their
  team's within `REACH` 10 cells a small bubble says what one `wants` (a grain, a drop, a roof), an egg for `EGG_TIME`
  after it laid one (`gives` fell from ripe to bare), a heart for `HEART_TIME` after a stroke. Pictures of letters
  (`SIGNS`), drawn at once by `PixelMarks`.
- **The card** (`src/client/ui/animal_card.gd`, `AnimalCard`, a [kit](../ui/kit.md) card over the finger): a tap on a tame
  animal (`Controls.tame_at`; not with a weapon, its food or shears for grown wool in the hand, those act on it) opens it:
  its breed and whose it is, bars of its food, its water and what it is busy with (its next egg, the eggs it sits on, its
  growth, its wool), what it wants or in how many days it dies, and buttons for what may be asked (`tend`): the body
  walks up to it first where the hand is needed (`Controls.tend`).
- **The things** (`Props._held_look`): a nest is drawn with the eggs in it (an item's `fill_models`: models `<model>_1` …
  `_n`), a feeder with its feed in the trough, a little or to the rim, in the colours of that food's own model
  (`_with_feed`); drawn anew as the store changes.
- **A bird at rest** sits (`sit` frames): on her eggs awake, on the straw's top and drawn `NEST_FORWARD` nearer the
  camera, so the nest's rim does not hide her; asleep with her head under her wing.

**Saving.** With the tame ones in the world's `tame` (`Wildlife.tamed_list`, `add_tamed`): food, drink, hungry, stroked, land,
good, due, rough, the nest it broods in with the days, the coop it is in. The state of a raid is not saved.

**A new kept animal** is data: `eats` and what it gives in its `creatures.yaml`, a store with `feeder`, `nest` or `coop`
for its things. In a bundle whose `bundle.yaml` says `joins: true` it comes into the worlds already begun.

**Tests.** `tests/unit/yard_view_test.gd` (the card, the marks, the nest and the feeder, the brooding hen), `save_test.gd`
(`_yard_by_tap`: the card by a tap in the game), `tests/unit/yard_test.gd` (food, water, the hare), `tests/unit/yard_flock_test.gd` (eggs, hunger, growing up,
brooding, breeds, the coop, the roof, the beast, saving; kinds of its own, so the game's numbers may change),
`net_requests_test.gd` (`tame`, `tend`), `security_test.gd` (`requests_tend`).
