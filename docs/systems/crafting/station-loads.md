# What is laid into a station

Part of [Crafting, stations and things on cells](../crafting.md). Stations that work by themselves, as a barrel does:
a thing laid into a slot turns there into what is made of it (decision 273).

**Which stations.** An item with `alone` and `storage` (`Items.alone`, `StationLoads.takes`): the kiln, the forge, the
bloomery, the drying rack, the smokehouse, the compost bin. Nobody stands by them: nothing made at one goes into the
craft queue (`Workshop.works_alone`), a group does not speed it up (`Crews`), bellows do (`Placed.blown`). A fire works
only while it burns; what lies in a cold one waits.

**Rules: `src/shared/game/station_loads.gd`** (static functions: the workshop of the one acting, the station).

- *What goes in.* A thing goes in as what some recipe of the station is made of above all (`Crafting.main_need`: the
  first of its `needs`, so the order in the recipe's data matters; `Crafting.made_at`, `is_main`). `picks` puts the
  recipes in order: what else they take at hand first, then the one made here last of the same thing
  (`Inventory.last_made`), then the plainest. A thing that only goes in beside another (tin for bronze, fat for leather)
  starts that recipe (`beside`); what nothing is made of but the fire burns goes on the fire (`Placed.feed_from`);
  anything else is refused in words (`why_nothing`, `why_short`).
- *Laying in.* `lay` (a slot of the bag or of a chest), `lay_all` (all that something comes of, never what only burns),
  `fill` (a recipe so many times: the craft tab, `Workshop.leave`). The materials are taken at once: the main one lies in
  the slot, the rest (charcoal, a dye, honey) comes from the bag and the chests near and is kept with the work. A slot
  takes a full stack of what is made (`Workshop.times_a_slot`); the same work of the same player goes on into the slot it
  is in, and what is under way and what comes to it are then as far as both together.
- *How long.* A full slot takes `Workshop.alone_days` (the recipe's `time` at the skill's pace × `alone`, in game time);
  less in it takes the share of a full slot it fills, a quarter at the least (`share_of`).
- *Taking back, another thing.* `take_back` gives all that went in back, worn or gone off as it was, or nothing when
  there is no room for all. `turn` makes another thing of the same (tiles of the clay laid in for bricks); the days it
  has had count.
- *Done.* The slot turns into what the recipe makes, with its by-products and the skill's chance of one more
  (`Inventory.work`). The quality, the maker's name with the hallmark of their hand (`mastery.gd`) and the points are those
  of the one who laid it in; the points come when it is done (`Inventory.finished` keeps them for one away,
  `Session._pay_makers`, `reward`), not when it is laid in, so laying in and taking back teaches nothing.

**What a slot keeps** (`Inventory.works`, slot → work, saved with the store): `days` it takes, `recipe`, `times`,
`gives` ([item, how many, chance] each), `with` (what went in besides), `was` (how worn the main thing was), `q`, `text`,
`by` (the player's number). The slot itself holds the raw thing, how far it is in its wear (`brewing` 0..1, `work_left`
days, `made_of`). Such a slot is not counted, crafted from, sorted, joined or spoilt. A save from before has only the
days: the slot holds what is made already and is done as it would have been. The players near are told of the works,
not whose they are (`Placed.told`, `Inventory.nameless`): `by` is -1 in a client's copy, where any work of the same thing
counts as the player's own for the room in it (`has_room`).

**Time.** The stores' walk (`PlacedFires._spoil_chest`) works the slots on in game time with nobody near, at the plain
pace in every season (winter slows only spoiling), faster with bellows. `Placed.worked` tells of a station with something
done.

**Parts of a thing.** With «Делать вместе с заготовками» on, for «>|» and for «Создавать недостающие блоки» of the
build mode a part made in a station near at work is laid into it (`Workshop.start` → `_start_chain`). What is made of it
is not queued but waits till it is ready: `getting_ready` counts what is under way, `parts_coming` keeps the same from being
laid in twice, and the auto build asks again when it is there (`build_need.gd`). What is ready in a station near is
crafted and built from without taking it out (`Stock`).

**Requests** (`requests_bags.gd`, [the server's checks](../network/server.md)): the bag's own `bag_move`, `bag_put` and
`bag_all` with a station's cell lay in and take back; `work_turn` [cell, slot, recipe id] makes another thing. What is
ready goes out to where there is room, never in the place of another thing, which would lie there raw. A station lying in
the bag takes nothing in, but gives back what is in it.

**The window** (`inventory_window.gd`, `station_slots.gd`): a tap on such a station opens its slots over the bag's (its
recipes, when the player's skills open none of them and it is empty). The strip over the slots tells the hours its fire
burns on, with the button that feeds or lights it, and has the hammer that leads to its recipes. A slot at work shows the
raw thing, the small picture of what it becomes in the corner and a strip of how far it is (`HotbarSlot.into`). What
nothing comes of here is dim in the bag. The main button lays the chosen thing in; for a slot at work it takes it back,
and joined pictures beside it make another thing. The craft tab of such a recipe shows game hours, «×N» of a full slot in
the place of «×5», and a line for each station near it is laid into (`StationWork`): its slots, the hours its fire burns
on and a button that takes what is ready.

**Tests**: `tests/unit/station_loads_test.gd`; `actions_placed_test` (`_test_alone_station`, `_test_laid_into_furnaces`);
`net_requests_test` and `security_test` (`_test_requests_station`); `save_test` (`_kiln_by_hand`, `_batch_by_button`,
`_station_recipes`).
