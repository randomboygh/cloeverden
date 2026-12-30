# The yard: kept animals

Part of [Beasts](../wildlife.md). How the tame animals that are kept live (decision 239, backlog 2х.10; the sheep: 2х.11,
decision 271; the cows: 2х.12, decision 288; the horses: 2х.13, ridden: [riding.md](riding.md);
the goats: 2ав.9).

**Purpose.** A tame animal whose species `eats` is kept: it lives off what its owner sets down near the place where it
was told to stay, gives something by itself for good keeping, has its young there and sleeps there. Badly kept it gives
nothing, and a hen dies after a week with nothing to eat. The yard lives by the game's days gone by (`clock.now()`), not by
the frames: one far from every player, on ground not in memory, goes on the same, so a feeder filled for a week feeds for a
week.

**Files.** `src/shared/game/beasts/yard.gd` is the last of a chain (callers preload it): `yard_base.gd` (whether one is kept or
tended, food, water, the land round, the pace, what is told) ← `yard_flock.gd` (what it gives, its young) ← `yard.gd` (the
step, the night, the beast of the night). Ways with corners are looked for by `way_in.gd` (a wolf's, through a gap in the
fence) and its kin `way_home.gd` (a sheep's, to a place under a roof and out again). The session makes the yard
(`session.yard`), steps it in `step_things`, twice a second, and joins its signals: `changed` (an animal is to be told anew, `Protocol.TAME`), `drunk` (`Placed.water_changed`), `dropped`
(`WorldActions.drops_changed`). The hands' side is `actions_tame.gd`; the animals walk where the yard sends them by
`Wildlife` (`Animal.going`, `still`, `raid`). The things of the yard are found without a search: `Placed.feeders`,
`catchers`, `nests` hold them as they are set down and taken up.

**The step.** In rounds of `EVERY` 2 s each tame animal is looked at once (`_look`), a few of them at each step, so a big
yard takes no long frame (some 30 µs an animal on a PC); it lives the days gone by since its last look (`Animal.lived`),
a `SLICE` at a time (`live`), at most `DAYS_MOST` 30. One the players see (`near`) walks to what it wants first, one errand at a time
(`_comes`: there, or after `COMES` 12 s where it stands, a fence being in the way); the others are served at once. The
ways are looked for apart from the rounds, `WAY_LOOKS` 12 cells with every tick of the animals (`look_for_ways` in
`Session.step_wildlife`): with the yard's own two steps a second a wolf would not find the gap before it has to go home.

- **Food.** `Animal.food` is the days it still has enough for: `eats` portions of its `tame_food` a day, less what it
  finds itself (`grazes` × the share of grass round it, none in winter). At `PECKISH` half a day it goes to a feeder (an
  item's `feeder`: a trough, a hay stack) within `REACH` 6 units of where it stays; a hand feeds it too.
- **Water.** `drinks` a day, out of open fresh water near or a rain catcher (`rain_water`: a waterer, a barrel). A full drink lasts
  `dry_days` (1; a camel 5), and it drinks for all of them at once.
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
- **Wool** (`wool`, `wool_days`, `wool_most`): grows whole in `wool_days` by the pace, from the day it was last shorn
  (`Animal.shorn_at`). Shears (an item whose `tool` is `shears`) take all `wool_most` pieces off, a knife half of them
  (`Tools.wool_off`), a `tend_swing` for each, with shears `SHEARS_PACE` a third of that. A species with `wool_looks` 3 is
  seen in it (`Wildlife.wool_of`, told as the tenths grown, `gives`): its picture has the breeds' rows once for the whole
  fleece, once for one half grown, once for one just shorn. A wild one, and one tamed just now, has it whole.
- **Milk** (`milk`, `milk_days`, `milk_most`: the cow, the goat) grows by the same meter as wool (`AiRules.grown`, `grown_days`), calf or
  no calf. A bucket that `milks` (an item's field: the empty one) in the hand takes all of it, a `tend_swing` for each jug: the
  jugs go into the bag, the bucket stays empty. `wool_looks` 2 are her udder full and milked.
  One thing grows on one kind: of the goats she gives milk, the billy goat his down (`wool: goat_down`, `wool_looks` 2: long and
  combed).
- **Droppings** (`dung`, an item; `Animal.dung`): a piece grows in `dung_days` of good keeping, none while it sits on
  eggs. It leaves the whole ones once a night, after midnight (`_foul`): one that sleeps in a coop, or would, in the heap
  beside that coop (`_heap_by`: the first free side of `DUNG_SIDES`, on the coop's level), any other where it lies. One heap
  grows (`WorldData.heap_drop` joins what lies nearer than `HEAP`) up to `DUNG_HEAP` 60 pieces and lies `lies_days` of the
  item after the last came. On land not in memory they wait, no more of them than lie so long (`dung_most`).
- **Growing up.** A young one (`grows_to`) becomes one of those kinds after `grows_days` of good keeping, by chance: a
  kind named twice is twice as likely. It is another animal then (`Wildlife.grow_up`), of the same breed and owner.
- **Brooding.** With a `clutch` of its eggs left in a nest or a coop near and its `mate` in the family (`family`: the
  kept ones of its owner and their team round there), in spring or with a fire burning within `HEARTH` 4 units of the nest,
  one sits down on them (`BROODY` times a day on average), sits `broods_days` warm and fed days and lays nothing. Then
  as many `young` hatch, each of her breed or the mate's, or of any by the species' `mixes`, a tenth of them. The eggs taken, the nest
  gone, struck or called away, she gets up (`get_up`). None sits down where the family would grow past `herd`.
- **Young born alive** (`bears_days`: the sheep, the goats, the cows, the horses, the pigs). With its `mate` (another of its own kind for a horse) in the family and room for one more (`herd`) a kept one
  carries its next `young` (`Animal.bears`, days of good keeping): in spring anywhere, in the other seasons only after a
  night under a roof (not `rough`). After `bears_days` of them one is born beside it, of a breed as those hatched, or
  as many as the species `bears` ([pigs.md](pigs.md)); the owner is told.
- **The tame hares** breed fed from the hand (`breed_days`, `step_herds` in `actions_tame.gd`): what is born is the kind's `young`, a
  leveret, which eats less and grows up after `grows_days` well fed; both count in the `herd`. A wild leveret is not tamed.
- **The night of the birds** (a species whose `roost` is `coop`). Out of its waking hours one told to stay goes into the nearest coop
  with room (`Wildlife.house`: out of `animals`, into `housed`; to the players it is gone, and comes back with the same
  number in the morning, one a look: `let_out`); the young take no room. Else it sleeps by a nest under a roof, else
  where it is. At midnight it is seen whether a roof is over it (`roofed`); if not it is `rough` till the next midnight:
  half the pace, and it wants a roof (`needs`).
- **The night of the sheep, the goats, the cows and the horses** (`roost: fold`). At dusk one told to stay goes to the nearest place under a roof and lies
  down there (`_fold`, `Animal.home_way`: `WayHome`): over the ground it walks, round a hay stack, in by a doorway or an
  open door, not through a shut one, within 16 cells of where it stays. Its whole body lies under the roof and clear of the
  walls and of the others, where there is such a place (`_end`, `is_free`). With no roof it lies down where it is; that
  does it no harm but for the lambs. In the morning it goes out again to where it was told to stay, unless that is under a
  roof too. The way is looked for toward the nearest roof first (`_sees_roof`, `WorldData.roofed_floors`): no roof costs
  nothing, an open shed a tick or two, a doorway on the far side of a barn some 40 ticks; one sheep's after another's,
  over floors looked up once for all of them (`Yard.floors`). What comes to stand in the way sends it round anew.
- **Light.** A tame animal is used to fire: a lamp in its shed, its owner's torch or a campfire does not frighten it, as it does a
  wild one (`_fire_near`); it only strolls no farther than the flames (`_in_flames`).
- **Room.** A tame one wanders only to where its body has room on all sides (`Wildlife.roomy`, `has_room`), so it does not
  stand with its head through the fence.
- **The beast of the night.** While a player within `RAID_NEAR` 24 units is awake, a wild beast of a kind that `raids`,
  hunts such prey and lives there comes for one asleep in the open: once in `RAID_DAYS` a day of darkness on average (or
  its species' `raid_days`), once a night at most to one owner, never in the night the world was opened in, and for none
  lighter than its `raid_least`. One about unseen comes, else one is called from out of sight (`Wildlife.come`). It breaks
  into a run at `RAID_RUSH`. Prey light enough it carries off without a body (`Wildlife.carried_off`), some of what it
  sheds stays; what is too heavy (`carries_off`) it kills and eats there. The owner is told. A person, a fire or a blow
  frightens it off for that night. No other beast hunts a kept animal.
  - The fox comes for birds and passes any fence (`Animal.over_fences`).
  - The wolf comes for sheep, goats and their young, one night in four of those a fox would come in, and a fence stops it
    (`raid_fenced`): it goes in only by a gap or an open gate (`WayIn`), looked for from the sheep outwards; a gate shut
    before its nose makes it look anew. With no way in it goes round outside the fence and gives up after `RAID_TIME` 45 s.
    Of the cattle it takes the calves alone: a cow and a bull are too heavy for it, as they are for its pack in the wild.

**Asking an animal.** The action button (`ActionsTame.tend_kind`, `tend`): a free hand strokes first, then tells it to
stay or to follow; its food in the hand feeds it; shears or a knife shear grown wool, an empty bucket milks a full udder. Of those in front the button takes
one the thing in the hand is for, if there is one (`tended`, `by_hand`). The request `tend` [id, "hand" / "stroke" / "stay"
/ "follow" / "take"] asks one by its number (`ActionsTame.ask`), "hand" being what the thing in the hand does to it, so in
a flock a tap shears the very sheep tapped (`Controls.tended_at`: the nearest body under the finger, not the cell behind
it): `ASKS` are the reaches, a tame one obeys its owner and their team
(`keeps`), a stranger may only stroke it on the owner's land with the right «animals». Taken alive (`trapped`) it keeps
its breed, food, water, growth, hungry days and what binds it to its owner in the item's text (`carried`). How it comes to
trust, its name and its nature: [bonds.md](bonds.md).

**The whistle** (backlog 2х.10а; the user's picks 1А–4А of 2026-12-22, decision 266) calls all of one's own at once: a gesture that `calls`
(`Gestures.LIST`, the request `gesture`, so nothing new in the protocol), made in the wheel, on the animal's card or with
the key J, while walking too. `ActionsTame.whistle` asks each of the whistler's own (not their team's) within its species'
`whistle_reach` (40 cells, farther for one that trusts): those that wait somewhere come and follow; when none waits, those within `HERE` 6 units stay
where they are, so a second whistle leaves the flock. One on its eggs or shut in the coop does not come. The whistler is
told how many come or stay, or that none hears; a whistle within the one going on (`whistling_until`) calls nobody. Its
sound (`sound` of the gesture, bundle "Sounds" `player/`) is heard by the others near (`Sound.gesture`).

**A dog drives them home** to where each last lived by a feeder: [dogs.md](dogs.md).

**What the players see of it.** `Yard.shown` in `Protocol.TAME` (food, water, what it wants, stroked, how far what it
gives has grown, how far its eggs are, in how many days it starves, what binds it to its owner), told when it changes and once it comes near; the client's copy keeps it
(`RemoteWildlife.take_tame`, the signal `tended`). From it, the user's picks of 2026-12-22 (decision 251, 8А):

- **Marks** (`src/client/game/yard_marks.gd`, `YardMarks`, owned by `Props`): over the player's own animals and their
  team's within `REACH` 10 cells a small bubble says what one `wants` (a grain, a drop, a roof), an egg for `EGG_TIME`
  after it laid one (`gives` fell from ripe to bare), a tuft of wool or a pail for `WOOL_TIME` as its fleece grows whole or its
  udder fills (gone once it is shorn or milked), a heart for `HEART_TIME` after a stroke, a note for `NOTE_TIME`
  over one that waited and comes to a call, as far as the screen shows (`CALL_REACH`). Pictures of letters (`SIGNS`), drawn
  at once by `PixelMarks`.
- **The menu** (`animal_menu.gd`, `AnimalMenu`, a `HoldMenu` of the [kit](../ui/kit.md)): a finger held on a tame animal
  (`Controls.tame_at`), whatever the hand holds, opens it: everything that may be asked of it (`AnimalCard.asks`), the whistle and
  «Details». Its amber row is what a tap does, the same as the action button by it (`Controls.tame_main`): what the hand holds
  is for (its food, shears, a bucket), else getting on or off, a stroke, a call or «stay». With a weapon in the hand a tap opens the menu.
- **The card** (`src/client/ui/things/animal_card.gd`, `AnimalCard`, a [kit](../ui/kit.md) card over the finger): «Details» of the
  animal's menu opens it: its picture, name, breed, trust, nature and parents ([bonds.md](bonds.md)), whose it is, bars of its food, its water and what it is busy with (its next egg, the eggs it sits on, its
  growth, its wool, its milk), what it wants or in how many days it dies, and buttons for what may be asked (`tend`): the body
  walks up to it first where the hand is needed (`Controls.tend`). With two or more of the player's own within hearing one
  more button whistles to them all (`whistled`), named by what the whistle would do now.
- **The gestures' button** shows in single player too once one of the animals told of is the player's own (`Hud.watch`),
  whatever «Chat and gestures» says.
- **The things** (`Props._held_look`): a nest is drawn with the eggs in it and a hay stack as high as it is full (an
  item's `fill_models`: models `<model>_1` … `_n`), a feeder with its feed in the trough, a little or to the rim, in the colours of that food's own model
  (`_with_feed`); drawn anew as the store changes.
- **The heap of droppings** grows as it is drawn: an item with `heap_models` [4, 12] has the models `<model>_2` from 4
  pieces lying together, `<model>_3` from 12 (`Props.heap_look`). Round lumps, since what lies is turned as it fell.
- **A bird at rest** sits (`sit` frames): on her eggs awake, on the straw's top and drawn `NEST_FORWARD` nearer the
  camera, so the nest's rim does not hide her; asleep with her head under her wing.

**Saving.** With the tame ones in the world's `tame` (`Wildlife.tamed_list`, `add_tamed`): food, drink, hungry, stroked, land,
good, due, rough, the droppings not left yet (`dung`), the days it bears (`bears`), the nest it broods in with the days, the
coop it is in, its bond (`bond`). The state of a raid and the ways are not saved.

**A new kept animal** is data: `eats` and what it gives in its `creatures.yaml` (`dung: animals:manure` and `dung_days` for
droppings; it hears the whistle by itself, `whistle_reach`), a store with `feeder`, `nest` or `coop` for its things. In a bundle whose `bundle.yaml` says `joins: true` it comes into the worlds already begun.

**Tests.** `tests/unit/beasts/yard_view_test.gd` (the card and its whistle, the marks, the nest and the feeder, the heap, the crumbs on
a bed, the brooding hen), `tests/unit/beasts/wildlife_test.gd` (`_test_whistle`), `save_test.gd`
(`_yard_by_tap`: the tap, the menu and the card in the game; `_shear_by_button`: a sheep shorn by the button and by a tap, fed by a
tap; `_milk_by_button`: a cow milked by both), `tests/unit/beasts/yard_sheep_test.gd` (shears, the fleece, lambs, the fold and the ways to it, the wolf and the fence, the
hay stack), `tests/unit/beasts/yard_cow_test.gd` (milking, the udder, the wild herd, taming, calves, the bull, what a wolf takes, a big body's way into a barn), `tests/unit/beasts/yard_goat_test.gd` (milk and down, the wild flock, taming, kids, the ledges, the fence, the billy goat), `tests/unit/net/session_test.gd` (`_test_yard_ways`), `tests/unit/beasts/yard_test.gd` (food, water, the hare), `tests/unit/beasts/yard_flock_test.gd` (eggs, droppings, hunger, growing up,
brooding, breeds, the coop, the roof, the beast, saving; kinds of its own, so the game's numbers may change),
`net_requests_test.gd` (`tame`, `tend`), `security_test.gd` (`requests_tend`).
