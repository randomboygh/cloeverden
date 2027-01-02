# The homes of the beasts and their young

Part of [Beasts](../wildlife.md). `src/shared/game/beasts/wildlife_homes.gd`, a part of the chain between the day and the company of birds (`wildlife_company.gd`);
the things are the bundle `animals/dens`, those of the dry lands, the swamps, the mountains and the caves in their beasts' own.

**Purpose.** A beast lives somewhere: a player learns where the wolves sleep, goes round a mother with young in spring and by a
bear's den on tiptoe in winter. The rules are one for all; a kind differs by its data (`den`, `winters`, `litter`, `young`,
`mother`, `bites_for_young`; an item's `lair`, `lair_inside`). The user's picks: the plan's decision 375.

- **A home** is a thing of the world (`Placed`, role `lairs`), saved as any. The lead of a family, or one alone, takes a free one of its
  kind within `HOME_REACH` cells or lays its own (`_settle_home`: one place a step of `HOMES_EVERY` s, `HOME_TRIES` at most):
  level natural ground clear of trees, `HOME_APART` cells from things, land and other homes, on nobody's screen (`home_fits`,
  `_seen_from`). Its mates and young sleep in the same one (`home_of`).
- **Going home** (`_goes_home`): at the hour the kind sleeps; one about day and night (`active: any`) in the deep of the night
  (`DEEP_NIGHT`). In a home with `lair_inside` it is in the state `den`: out of sight, `aloft()` to all that would reach it, heard by nobody.
  On a bed in the open it lies in the state `rest`. After `HOME_WALK` s on the way it lies down where it is; off every screen it is there at once.
- **With the land.** Where a home lived in stands, its family comes back with the chunk, at home (`_populate_chunk`, `_come_home`), and no
  other of its kind settles within its land (`_families`). Whether a family comes into a chunk goes by the chunk's own number (`_lot`), the same each time its land is made: with dice thrown at each coming, land walked again and again filled up to twice the kind's `count`. One whose own ground was forgotten while its home's was not goes home (`_leave`).
- **The winter's sleep** (`winters`: the bear): all the winter in the den, no hungrier. One with no place for a den leaves unseen.
- **Waking** (`_heard`, `wake`): somebody in full step (not `quiet()`) within `HEARS_STEP` of its side, or a stroke of the hands
  (`Character.worked_at`) within `HEARS_BLOW`. All inside come out at them; those that fear nobody and a mother with young go for them;
  they stay up `WOKEN` s.
- **The young** (`_have_young`, `bear`): in spring or summer, once a year (`Clock.springs`), `LITTERS` of the families have `litter` young,
  born unseen or in the den; how many goes by the home and the year. The `mother` names the breed that bears them. A young one
  (`AiRules.BORN`) never comes by the dice of a chunk; it follows its mother (`Animal.dam`, `litter`), and from autumn on, unseen, it is
  replaced by a grown one (`_grow`, `grows_to`). A kind with no `den` (the duck, the lion, the gazelle, the zebra, the ibex) has
  them where its family is, in a number that goes by the animal's own.
- **No blow hurts one** (`hurt`), nor does a beast hunt it (`_kept_one`): it runs, no farther than behind its mother (`_hides_behind`), and she, when within `YOUNG_NEAR`, charges who struck.
- **The mother** (`_guards`, `_from_young`, in `wildlife_fight.gd` and `wildlife_strikes.gd`) warns and then charges whoever comes within
  `GUARDS` of her or her young. A kind with `bites_for_young` (the deer) is a fighter only then, else it runs.
- **A mother that does not bite** (the hare, the fox, the gazelle…) runs with her young, no faster than the slowest of them by her
  (`_with_young`). One that flies (the duck) stays down with them till she is hurt.
- **A swimmer's home** (the beaver's lodge) is laid no farther than `HOME_SHORE` from open water.
- **A home kept** (`guards_den`: the ostrich): while something lies in it, the whole family keeps people off it as a mother does her
  young (`_kept_home`), but drives them no farther than `DRIVES` from it (`_driven_off`).
- **Eggs in it** (`lays`, `lays_days`, `clutch` of a wild kind whose home holds things): a new nest starts with some, then one more comes
  every `lays_days` up to `clutch` (`_lay_in`, the thing's `laid`). Anybody may take them.
- **An empty home** (`_count_empty`, the thing's `empty` days): counted while its land is kept; it is dug away with a shovel
  (`Placed.take_up`; not one lived in) and after a season has grown over.
- **On the map**: a home come within `Places.LAIR_SEE` cells of is a place found (`Places`, `Knowledge.places`), with a picture of
  its own (`PlaceMarks`); seen gone, it is forgotten. At most `Knowledge.LAIRS_MOST` are kept.

**On the screen.** While snow lies (`Props.LAIR_SNOW`) a home is drawn by its `<model>_snow`. Models: `tools/art/voxels/voxel_den_art.gd`.
The young are species of their own in their parents' bundles, drawn by the same writers.

**A pup taken away** (`raised`: the wolf's) grows into a dog: [dogs.md](dogs.md); a boar's into a pig: [pigs.md](pigs.md). It is one of `Animal.litter` of a mother, in her den
(`home_of`) or by her; `_remove` keeps both lists right, and the rest of the family goes for who took it.

**Test.** `tests/unit/beasts/wildlife_homes_test.gd`.
