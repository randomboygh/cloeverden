# Bag, vitals, warmth

Part of [The character: bag, strengths, skills, body, death, sprite](../character.md). The bag, health and the other vitals, warmth.

- `src/shared/game/player/inventory.gd` — the bag: `SLOTS` 16 (`base`), the first `HOTBAR` 8 — the bar below;
  stacks, weight (40 kg with no slowing, more with strength), sorting (`sort(by, from, first)`: the stacks of the
  ids in `first` go before the rest — the player's «Избранное», a list kept on the device (`Settings.favourites`, at
  most `FAVOURITES_MAX`), marked by the bag's switch of marks (`BagSwitches`) and nowhere else, drawn as a gold star on
  the cell (`HotbarSlot.liked`), first in the palettes of the build and the farming modes too ([../interaction/build-mode.md](../interaction/build-mode.md));
  the `SORT` request carries it), moving into a chest, wear (`wear_tool`, `mend`, `sharpen`;
  `durability_left(i)` — what is left of a used tool, the strip on its cell; `durability_left_of(id)` — of the one
  that wears next (`next_of(id)`), the hand's strip; `ground_of(s)` — the strokes a whetstone has ground off it for good
  ([../crafting/workshop.md](../crafting/workshop.md)), `whole_of(s)` — those it was made with, `ground_share` — the
  grey right end of the strip); spending (`remove`, `use_slot` for a slot eaten, drunk, thrown or put down,
  `take_slot` for one moved or thrown away; with `endless`, the playtest «Endless resources», what is spent stays); the signal
  `changed`. A rule giving something it must not lose (a craft's result, a door's wreath, dug ground, bait, a catch,
  an emptied vessel) calls `Inventory.give_or_lay(who, …)`: what does not fit is laid at the feet; berries, fruit,
  seeds and twigs gathered go by `WorldActions._give_gathered` (none fitting — not gathered, a part — the rest laid). Quality (decision 181): a stack has a number 1–100, a masterpiece up to 120 (`quality(s)`, `quality_at(i)`; `NORMAL` 50 —
  what was before quality and at old saves), the cell's fifth field `[id, n, wear, things or null, quality]`
  only when it is not 50 (`stack` builds the cell, `held(s)` — the chest's things); stacks of one thing merge
  with the mean by number (`blend`, in `add`, `put_into`, `sort`), `remove` writes the quality of what was
  taken into `took`, `drop_data` puts it on the ground (`{"n", "worn", "q"}`, heaps merge the same way —
  `WorldData.heap_drop`), `tool_quality(id)` — the quality of the tool at work (the stack that wears first),
  `gear_quality()` — of what is worn. Food spoiling (`spoil(days, rate)`): food with `spoils` (game days) has
  in the cell's third field how much it has spoiled (out of `ROTTEN`), stacks merge at any age with the mean;
  time accumulates and lies by steps `SPOIL_STEP`, `changed` — once per `TELL_AGE`; spoiled food becomes
  `rots_to` (`core:rot`, «Rot»). In winter and under a roof slower (`spoil_rate`: `WINTER_RATE`, `ROOF_RATE`);
  the bag is spoiled by the character's step, chests — by `Placed.step_spoil` in the session's
  slow step (every `SLOW_THINGS` s): the chests within `SPOIL_NEAR` cells of a player each time, the others a
  share at a time (`Sweep`, all once in `SPOIL_FAR` s), catching up the days since their last time (GAME-10);
  `Placed.spoil` spoils every chest at once.
  A chest's pace is `Placed.keep_rate`: under cover (`Placed.covered`: a cell over it, a cave's vault, or a hatch
  over its pit) `Inventory.cellar_rate(depth)` — `ROOF_RATE` at one cell deep or less, down to `DEEP_RATE` (0.2) at
  `CELLAR_DEPTH` (6); `Placed.cellar_depth` is the wild earth over the chest or, the second highest of four, over
  the first non-air cell each way within `CELLAR_ROOM` (the pit's or room's walls; built walls are not earth,
  `WorldData.earth_above`); times the item's `keeps` (the cellar bin of `tools/cellar_bin` 0.6, hives 0). The
  storage strip in the bag shows it as a pale «(clock ×N)» (`InventoryWindow._keeps_longer`); food first gone
  off (an item some food `rots_to` seen) opens the book's article «Cellar» (event `spoiled`).
  Fermenting (the fermenting barrel of `plants/fermenting`, an item with `brews`, `Placed` sets `Inventory.brews`
  on its chest): there what has `ferments` and `ferments.to` does not spoil, its age (the same third field) grows
  by `ferment(days)` at the full pace whatever the season and roof, and at `ROTTEN` the slot turns into as many
  `ferments.to` of its quality, fresh (`_turned`: the step's spoiling passes it over); out of the barrel the same
  age counts as spoiling. `brews` holds which store it is, and `Items.ferments_at(store, id)` in how many days a thing turns
  there: one with a store of its own (`ferments.inside`: a young cheese the cheese press of `animals/milk`) in that one alone,
  and a store that is `brews_picky` (the press) works on nothing else, so no kvass comes out of a press and no cheese out
  of a barrel. What came of it may go on there (`Items.comes_of`: a cheese left in the press becomes an aged one). `brewing(i)` — the amber strip on the barrel's cells (`HotbarSlot.STRIP_BREW`).
  `freshness(i)` — the strip on a cell and «Freshness» in the description; `worn(i)` of food is 0 (it is not
  repaired). What is worn (`gear`: a body slot → an item, `WEAR_SLOTS` head, body, legs, feet, back, and for looks only neck, wrists and
  ornament: a feather in the hair; `gear_dye` its dye, `gear_q` its quality when not normal) has left the bag's cells
  for its body slot (user's pick 2026-12-13, decision 157 changed): `wear(i)` takes one of cell `i` out of the bag, and
  what was worn in that slot comes off into cell `i` when it is left empty, else into the first free cell
  (`"full"` when there is none, for a stack of more than one: both things stay where they were); `take_off(slot)` puts
  it into the first free cell, those of the bag on the back too, `"full"` (the character's nag «No free slot in the
  bag») when there is none. Only the bag on the back itself needs one of the `base` cells, as its own go with it (a
  nag that says so). Until 2026-12-24 everything taken off needed one of those, and `wear` did not look at the refusal:
  a cloak put on out of a backpack with the character's own cells full was gone, the shirt stayed on. The tools in the
  hands still stay in their cells. What is worn weighs with the bag (`weight`), is not counted by `count` nor
  taken by `remove` (recipes), `gear_stack(slot)` gives it as a cell would hold it. A bag on the back (`wear_on:
  back`, `bag_slots`) adds cells after `base` (`grow(n)` makes `base` `n` wider for the playtest's free items,
  `grown`, saved; narrowed, what the cells taken away held goes into free ones); it is not put on from its own
  cells (`"inside"`); taken off, it carries its things away in itself (like a taken chest, `contents`) and returns
  them when it is put on again; the weight does not change: `stack_weight` counts the things of bags lying in the
  bag too, to any depth. Saved in `to_dict` (`gear`, `gear_dyes`, `gear_q`, and `gear_out` true: a save without it
  is of when the worn lay in a cell, and `from_dict` takes one of the first stack of each worn thing out of the
  cells, `_out_of_slots`; a thing found in none was worn apart already). At death what is worn stays on the
  character (`take_all` takes every cell, the bag on the back's too). A bag or a chest lying in a cell (not a bag on the back) is opened by `open(k)`
  as a separate bag (`room_of`: `bag_slots` or `storage`, a chest with things is not taken), `close(k, bag)`
  puts its things back into the cell's `contents`.
  **The quiver** (`wear_on: quiver`, `quiver_slots`, `quiver_of`; decision 436): worn in a slot of its own beside the
  bag on the back, `Inventory.quiver` is a bag of its own (null when none is worn) and not cells of `slots`, as many rules
  walk those by number. It takes only its shot and what stands for it (`fits`: an arrow, a fire arrow). `add` puts arrows into it
  first and the rest into the cells, `remove` takes them out of it first, `count`, `room_for`, `weight`, `stacks` and `take_all`
  go over both; taken out by hand they stay in the cells (`add_own`). Put on, it takes the arrows lying in the bag and those of the
  quiver worn before (`_fill_quiver`, `pour_over`); taken off, it keeps its own in itself, as a bag does. At death it stays on the
  character and the arrows go into the sack. Requests name it `"quiver"` (`BAG_PUT`), the save keeps it in `quiver`, and
  `gear_shown` adds `shots` to `gear` while there are arrows in it, so others see their feathers.
- A client's copy of the bag (`Inventory.copied`) is filled anew at each change of the server's: stacks that came through
  `_read` as they were are remembered (`_whole`), so only new ones are looked over. What asks the weight often asks
  `carried` (summed once a change), not `weight`. The HUD's tab of the bag draws only its divisions on the screen.
- `src/shared/game/player/outfits.gd` — the outfits (`Outfits`, decision 439): up to `MOST` 6 sets of clothes the character
  remembers (`Character.outfits`, saved and told with its state), each `{"name", "pic", "gear": {slot: [id, dye]}}`; a name of
  "" is said by the picture, in the reader's language. An outfit is of every slot of the body, the quiver's too, but never of the
  bag on the back (`LEFT_OUT`). `find` looks for its things: what is worn stays, then the bag, then the ordinary chests near,
  one of the very dye before another, of alike ones the better made. `put_on` puts on what was found and takes off what the
  outfit has nothing for; a slot whose thing is nowhere stays as it is, and the reply names the thing. It works on the whole at once: when
  what comes off has no room in the bag, nothing changes. A quiver changed for another hands its arrows over (`Inventory.pour_over`).
- `src/shared/game/player/vitals.gd` — health, satiety, water, vigour, stamina (0..`MAX`), the price of actions
  (`spend`, `can`). Vigour `energy` falls by `TIRE_PER_DAY` per game day of being awake; below `SLEEPY` — like
  hunger (stamina up to `HUNGRY_CAP`, rest slower), at zero the body goes slowly (`speed_factor`), does not
  wound. `sleep(on)` (one can fall asleep below `SLEEP_BELOW`); asleep (`asleep`) vigour grows by
  `SLEEP_GAIN` × `sleep_rate`, stamina and healing twice as fast. `Character.sleep` (the request `sleep`, not
  in water; not on a bed — the body lies down on the nearest within `BED_REACH` cells that it may reach,
  `Placed.nearest_bed`/`reaches`: the bed's claim lets it open doors and no wall stands between; the same for
  `lie_in` and a seat's `sit_on`),
  `Character.sleep_rate` (a roof `ROOF_SLEEP`, × the `bedding` of the bed one lies on: `Placed.bed_under`).
  A tent (an item with `shelter`, the bundle `tools/tent`) is a bed and a roof: `Character._roofed` counts the
  body in its square (`Placed.shelter_at`) as under a roof for the rain, the snow, the warmth, the spoiling and
  `ROOF_SLEEP`; only its floor is solid (`PlacedStore.SHELTER_FLOOR`, bodies walk in); the sleeper in it is hidden
  (`Player.sheltered`, set by Main) under the canvas, only the letters "z" show; it is never a respawn
  (`Character.find_respawns` skips `Placed.is_shelter`).
  Walking into the weather tires: `step(..., toil)` with `toil` 0..1 — how far `Body.weather_pace` holds the
  walking body back towards `Body.WEATHER_FLOOR` (deep snow, a head wind, a blizzard; `Character.update`) — rests
  only `1 - toil` of the rest and spends `TOIL_COST` × `toil` a second.
  A bed (`prop: bed`, an item with `bedding`) is placed on the ground, like a station; a tap on it is the
  request `lie_in` (`Character.lie_in`: fall asleep and lie on it, `Placed.lying_spot`, to the client —
  `TELEPORT`; one who does not want to sleep, `Vitals.sleepy`, is told so; a bed that is furniture, the
  wooden bed, is a bed before a part of the house, `Gathering.gather`); in
  the bag it does not work. A bed with posts (the canopy bed) is solid only up to its mattress (`PlacedStore._mattress`)
  and asks for the room of its whole height where it is set down (`highs`). On screen the sleeper lies on their side with closed eyes (the sheet's frame
  `sleep`, `Figure._lay_down`: its own column, drawn standing with the eyes shut and the legs pressed
  together, turned on its side; in a bed it lies along it, its head to the bed's head, `Placed.head_of`, a row
  of the column for each way: on its side head west or east, upright head north, upside down head south;
  `Player.bed_head`, set by Main from `Placed.bed_under`; on the ground head to the screen's left), above them
  small letters «z» rise, grow and melt in turn (`player.gd` `snore`, `_snore`); one wakes up by oneself
  when rested by day, from a wound or in water. While all sleep, the night
  goes `Session.SLEEP_SPEED` times faster. `fatigue` off — the test switch «Fatigue»: energy does not fall,
  work and swimming spend no strength (`spend`, `can`), one cannot drown. A swimming vest worn (`buoys`, `Character.buoyed`)
  takes its share of what swimming costs off, and with no strength left one floats and does not drown (`Vitals.floats`).
  Under the water with the head (`Body.under`) the breath goes (`air`, `Vitals._breathe`: `AIR` 30 s, with the Swimming
  skill up to a minute, `air_most`); there strength is neither spent nor comes back; with no breath left health goes as in
  drowning. Over the water it comes back in a few seconds (`AIR_BACK`). The client gets both as the 16th and 17th fields of
  `VITALS`; the state panel shows them as a tile (`VitalsPanel.under`).
  A poultice (`heal` with `heal_time`,
  the «Plants» bundle `plants/moss`: moss and a bandage by a campfire): `Vitals.mend` returns its health
  little by little over `heal_time` seconds (`mending`, `mend_rate`, in the save) — to the hungry and the
  frozen too; a second is not laid while the first is healing (nettle salve, the healing balm alike). A bandage
  (`heal` without `heal_time`; puffball powder) heals at once. A body whose health a blow or a bite took to nothing heals no
  more, neither by itself nor from a poultice (`Vitals.step`): the next `Character.update` is its death, however well fed. Herbalism makes every medicine heal more and a cure
  take more off (`SkillSet.mend_boost`, `cure_bonus`, `skills.md`). Illnesses (decision 210, kind `illnesses`, `content/core/data/illnesses.yaml`, `Illnesses`): food eaten
  past `stale_below` of its freshness (`Inventory.freshness`) or with `sickens` (raw), and a gulp of raw water by
  hand (`ActionsWater.drink`: a lake or a river `water_chance`, a swamp `marsh_chance`, `marsh_water`; a vessel, a
  well, a spring (`spring_water`, `LandLayout.spring_at`), rain and boiled water are safe) may make one ill, less with herbalism (`SkillSet.guard`; `Character.fall_ill` → `Vitals.fall_ill`: `illness`,
  `sick` seconds, `sick_hunger`, `sick_effort`, in the save). Ill, satiety goes `sick_hunger` times faster and
  work, jumps and swimming cost `sick_effort` times more (`_effort`); health is never taken; one with a `pace` (a scorpion's sting) slows the step
  (`Vitals.ill_pace`), with one whose `heals` is false (a viper's venom) health does not come back by itself (`ill_heals`; it holds over the others); it passes by itself,
  ill again adds the time (up to `SICK_MOST`) and the stronger holds. A drink with `cures` (the herbal teas; the healing balm put on;
  a food with it, cloudberry jam of `plants/northern`, eaten by one ill though full)
  takes that share of the time off (`Vitals.cure`), drunk thirsty or not; death ends it; the test switch
  «Illness» (`illnesses`, cheat `illnesses`) keeps one well. A cold (`core:cold`, backlog 2н item 6): a body at least
  `damp_wet` wet in air that feels under `damp_below` degrees, not sat by a fire and not ill with it, takes a chill
  (`Vitals.damp`, seconds, in the save; `Character._chill_through` every `WARM_EVERY`, slowed by herbalism's guard); the
  bars show it from half on (no line is said), at `damp_time` it catches the cold; dry or warm again the chill eases by
  `DAMP_EASE` a second, `DAMP_EASE_FIRE` with a fire near. An illness with `chill` is held beside the other at once
  (`cold_illness`, `cold_sick`, `sick_chill`, in the save; `Vitals.ill()` is either; a cure takes its share off both): the air
  feels `chill` degrees colder (`Vitals.warm`), and it sneezes once in `sneeze`
  seconds (`Character._sneezes` → `Gestures.sneeze`, others see it; the own figure keeps gaps of its own,
  client `Character._sneeze_here`). The client gets it as the 13th field of `EFFECTS`
  ([id, seconds, hunger and effort in hundredths]; the chill taken is the 17th field, the cold [id, seconds, degrees] the 18th); the bars show the picture `sick` or the illness's own icon (`sneezy`), `chilled` past half the chill (`VitalsPanel.DEBUFFS`), the
  person tab's state its time (`BodyState`), an item card a stale or raw food's risk and a tea's cure
  (`FactChips._risk`); the book's article opens with the event `ill`. Visions (`visions` of an item, the glowing mushroom of `plants/mushrooms`): `Vitals.see_visions` adds
  its seconds (`visions`, up to `VISIONS_MAX`, in the save; eaten even when full), they run out in real
  seconds and end with death; the client gets their whole seconds as the 11th field of `VITALS` and the
  picture swims and shifts colour (`CameraRig.visions` → `trip` of `grade.gdshader`). A puffball stepped on (a plant's `crush`) puts its spores in the eyes
  instead: `Vitals.spores_in` adds seconds (`spores`, up to `SPORES_MAX`, in the save; the 15th field of `VITALS`, the state `spores`), and the picture
  swims and blurs with no colours (`CameraRig.spores`). Strong drink (`strong` of an item, cider and beer of `plants/fermenting`, drunk thirsty or not; a drink is what has
  more `drink` than `food`, its food eaten with it): `Vitals.drink_strong` adds mugs to `drunk` (up to
  `DRUNK_MOST`, in the save), wearing off at `DRUNK_FADE` a second; past `DRUNK_SWAY` one reels for `sway`
  seconds: the client gets the whole seconds as the 14th field of `VITALS`, the figure is drawn aside across the
  way it goes, on the ground, and on the screen the land the other way in time with it (`CameraRig._reel` → `Player.reel`; the walk itself and the
  facing stay straight; a wall, fence or trunk beside the way holds the drawn figure off it as it would the body,
  `CameraRig._reel_room` on a probe `Body`, and the land swings as much less); standing still only the camera swings, narrower; the picture blurs (`grade.gdshader` `drunk`), creeping up slower than the swing; the person tab shows the time (`BodyState`,
  `[fx_drunk]`). Calm (`calm` of an item, the
  primrose tea of `plants/evening_primrose`, drunk thirsty or not): `Vitals.calm_down` adds its seconds (up to
  `CALM_MAX`, in the save); asleep in it, sleep rests `CALM_SLEEP` times faster. A scent rubbed on (`masks`) and one burning by the bed (`scents`): [whales.md](../whales.md). The herbal teas of
  `plants/herbal_tea`, drunk thirsty or not: thyme tea and hot food (stews, soups, roasts, fried and baked dishes: `warms`, `warms_time`, eaten like the tea; hot cocoa of `plants/cocoa` the longest, 20 minutes) → `Vitals.tea_warm`: while
  `tea_heat_time` lasts, `warm` feels the air `tea_heat` degrees warmer, never past `COMFY_HIGH`; mint tea
  (`vigor`, `vigor_time`) → `Vitals.invigorate`: stamina fills to its most, and while `vigor_time` lasts work,
  jumps and swimming cost `vigor` less (`spend`, `can`, `step`) and `_weak` (hungry, thirsty, cold, sleepy)
  neither slows stamina nor lowers its most; a tea of golden root (`plants/northern`, `wakes`) → `Vitals.wake_up`: that much
  energy at once, drunk by one tired thirsty or not; chocolate (`plants/cocoa`) wakes up a little too, as a food: eaten hungry. Thyme's and mint's do not add up (a second cup tops up), both are in the save and
  end with death; the item card shows them as chips (`FactChips.item_groups`). Something cold (`chills` of an item, a handful of
  snow of `resources/snow`, `drink` 4; berries in ice of `tools/ice_carving`, food too) quenches as a drink does and, when it quenched or fed or the
  body is over `HOT` (then neither thirst nor hunger is asked), `Vitals.chill` takes that much
  `warmth` at once (not with the cold switch off; `[the_cold_goes_through_you]`, hot `[the_heat_lets_go]`, a chip `[cools_the_body]`). Golden health (`fortify` and
  `fortify_time` of an item: roasted meat 20 for 10 min, roasted fish and primrose tea 10; asleep by a fire
  `Character.FIRE_SLEEP_GOLD` for `FIRE_SLEEP_TIME`; sitting by one it grows `FIRESIDE_GOLD` a second up to the same):
  `Vitals.fortify` tops `extra` up to the amount (at most
  `EXTRA_MAX`, two meals do not add up) and makes it last `extra_time` seconds (both in the save); a wound
  takes it first (`_hurt`), it is gone when its time runs out or at death. The most health `Vitals.most` is
  `MAX` plus the cells the skills add (`SkillSet.health_bonus`, set each frame by `Character.update` →
  `Vitals.set_most`); healing reaches `most`, a save keeps health up to `MAX + MOST_ADDED` until the skills cut
  it back. `VITALS` carries `most` and `extra` as its 12th and 13th fields; the HUD draws health as cells of
  `Vitals.CELL`, golden ones after the red (`docs/systems/ui/hud.md`). Asleep inside a fairy ring
  (`Character.in_fairy_ring`, `Grass.fairy_ring`) sleep rests `RING_SLEEP` times faster and leaves at least
  `RING_DREAMS` seconds of visions. Sitting by a burning fire (the gesture `sit` on the ground or a seat, `Gestures.now_of`, and
  `Warmth.fire_heat` over 0; `Character._warm` sets `Vitals.fireside`): warmth and drying go `FIRESIDE_PACE` times as
  fast, warmth goes at least to `COLD` and the frost does not hurt, the body heals at `HEAL_PER_DAY` with any satiety and water above nothing, golden health grows as above;
  `sources.fireside` tells the person tab (`[fx_fireside]`, `body_state.gd`). A good night (backlog 2н item 4): asleep in a bed under a
  roof (`Character.sleeps_well`: `Placed.bed_under` and a roof; a tent is both) adds the game days to `Vitals.slept_well`;
  woken by itself (full energy, daylight) after at least `RESTED_SLEEP` of them, `Vitals.wake_rested` gives a rested
  morning, `rested` seconds of `RESTED_DAYS` game time (`[rested_morning]`): work, jumps and swimming cost
  `RESTED_SHARE` less stamina (`_effort`, with a tea of strength never past `VIGOR_MOST`). It is in the save, `EFFECTS`
  carries its seconds as the 14th field; the HUD shows the rising sun `rested` by the bars, the person tab `[fx_rested]`. A varied table (backlog 2н item 5):
  a food with `dish` (cooked, dried, salted, jams, flatbread; not raw finds nor drinks) eaten (`Character.eat`) is
  remembered in `Vitals.dishes` for `TABLE_DAYS` of game time (`eat_dish`, seconds by the caller's clock); while
  `TABLE_DISHES` different ones are remembered the body has a hearty table (`table`: seconds until the first of them
  drops out; `table_dishes` counts them): stamina comes back `TABLE_REST` times as fast, and as it begins `TABLE_GOLD`
  golden health more (up to `EXTRA_MAX`, lasting as long as the table; `[hearty_table]`). No penalty for one food. The
  dishes are in the save; `EFFECTS` carries `table` and `table_dishes` as its 15th and 16th fields; the HUD shows the
  steaming bowl `hearty` by the bars, the person tab `[fx_table]` or, with fewer dishes, «2/3» (`[fx_dishes]`), a
  dish's card the bowl (`[a_dish_for_a_hearty_table]`). Water `water` falls by `THIRST_PER_DAY` per game day (in heat `THIRST_HOT` times faster); below
  `THIRSTY` — like hunger (no healing, rest twice as slow, stamina up to `HUNGRY_CAP`), at zero it wounds
  (`hurt_by` "thirst", «You died of thirst»). `drink(amount)`; `thirst` off — the test switch «Thirst». One
  drinks at fresh water with an empty hand or any tool or thing of the hand (not a vessel, bow, food, rod, pan or net; `_drinks_bare`, backlog 2н.2) (`WorldActions.drink`: the action button facing water within
  `DRINK_REACH` with air over it up to the body's level, so not a cave lake under the ground nor a lake over the tunnel one is in, `water_ahead`, or a tap on the water anywhere on a lake
  (decision 293; `water_tapped`, `reaches_water`: `DRINK_REACH` + 1 cells, off a high bank across the ground; farther, the client walks up to
  its edge first, `water_aim.gd`), which is for the water (`wants_water`, `water_meant`) with a vessel that takes it, an empty hand or
  a light, and with a tool only while `thirsty`: else the tool works the bed, as the action button does; `fresh_water` — a lake, a river, a swamp, not the sea; `water_first`: a tree or a
  bush to gather in front, no farther than the water, comes first, and the sea is only called salty, `salty_ahead`,
  once there is nothing to gather), an empty vessel in
  the hand (`fills_to`) is filled there too; a full one (`drink`, `empties_to`) is drunk as food
  (`Character.eat`). A vessel of water (`holds`: a waterskin 60) keeps in its slot how much is missing
  (`Inventory.water_left`, `set_water`, `pour`; a blue strip on the slot, `water_share`): it is drunk in gulps
  as much as the thirst takes (`_drink_vessel`), emptied it becomes `empties_to`; topped up at water
  (`Inventory.vessel_for`). At the sea an empty one becomes its `fills_salty_to` (a waterskin of sea water,
  not drunk), boiled fresh at a campfire (recipes with `boils_off`: right in the waterskin half is lost, in a clay
  pot a tenth, `Crafting.water_out`). Under the open sky the rain fills the first empty or not full vessel of
  the bag (`_rain_into_bag`, `BAG_RAIN` a second in a downpour; under a tree crown, leaves over the cell, `WorldData.crown_over`, rain wets and fills `CROWN_RAIN` 0.4 as much; under a crown or a roof's edge still dripping after it one is wetted as by `DRIP_WETS` 0.15 of a rain); rain catchers set down: [crafting.md](../crafting.md). Body warmth `warmth` (0..`MAX`, comfortable `COMFORT` 50) and getting wet `wet` (0..1):
  `warm(days, feel, …)` pulls the warmth to what follows from the felt temperature (between `COMFY_LOW` and
  `COMFY_HIGH` — comfortable), below `COLD` there is no healing, rest is twice as slow, stamina up to
  `HUNGRY_CAP`; below `FREEZING` frost wounds (`hurt_by` "cold"); above `HOT` stamina up to `HOT_CAP`. Rain and
  snow wet, water — through at once, it dries in air, under a roof faster, by a fire fastest. `cold` off — the
  test switch «Cold and heat». Warmth and the spoiling of food are worked out every `Character.WARM_EVERY`
  (0.5 s) with the days gone since.
- `src/shared/game/player/warmth.gd` — how many degrees where the body stands: `air` (the middle of the biome's
  `warmth` window between `COLDEST` and `WARMEST`, the season `SEASON`, the hour `daily` (warmest at `WARMEST_AT` of the sun's time, about 15:00, coldest at sunrise,
  `DAY_SWING` degrees apart, less under clouds), rain/snow/wind and the hail lying on the ground (`HAIL_CHILL`) without a
  roof; «Testing» → «World» → «Temperature» pins `Clock.air_pin` in place of the biome and season, the same
  everywhere, still cooled by night and weather, on the server's
  clock: `Settings.AIR_TEMPS`, cheat `air_temp`; «Wind strength» and «Wind direction» next to it pin `Clock.wind_pin` and `Clock.wind_dir_pin` the same way, cheats `wind`, `wind_dir`), `fire_heat` (a burning campfire within `FIRE_REACH`, weaker as the fuel runs out, `strength`; a stove whose stone took the heat in, `Placed.stone_warmth`, after its fire is out: `STONE_HEAT` of a fire's), `lamp_heat` (a lamp set down that warms a little, its item's `heats` degrees at the flame, nothing `LAMP_REACH` off: the greater of it and the fire's counts, but a lamp is no fireside), `clothes` (the sum
  of the `warmth` of what is worn), `feel` (fire, clothes — wet by half, a wet body −`WET_CHILL`, a roof
  +`ROOF`, in water colder than air). Counted by the character's step (`_warm`; rain and snow wet the body less by the best `rain_guard` worn, `Character.rain_guard`: a tarred cloak, a bear cloak by less; one below 0 takes the rain up, a down jacket: half as wet again, but under a cloak; under the open sky by day the best `sun_guard` worn takes that many degrees of heat off, less under clouds, never below `COMFY_HIGH`, `Warmth.sun_shade`: a straw hat); the tile with a thermometer
  and the drop in `vitals_panel.gd`.
- Bathing in a hot spring (`character_needs.gd`, `_bath_heat`): a body at least `BATH_DEEP` cells deep in water with a
  biome's `water_heat` feels that heat whatever the air, so it warms up in winter as well; swimming there costs no
  stamina. Keeping still (slower than `BATH_STILL`, `Vitals.bath_rest`) rests it as by a fire: it heals and gains golden
  health. A body warmed through (`warmth` over `WARMED`) takes no chill while wet, so it has time to dry in the frost.
  The state `bath` (`Character.sources`, "in" or "rest") is a tile of the panel. Not aboard a boat nor on a steed.
  Test `volcanic_test._test_bath`.
- `src/shared/game/placed/rooms.gd` — the warmth of a home (`Session.rooms`, the server's alone, not saved). A room is the air
  shut in round a body: a flood through the columns' bits from its cell, stopped by blocks, water and shut doors, windows and
  hatches (`Placed.near_role("openings")`, `opening_cells`); where it reaches the open sky (leaves hold nothing in) or goes
  over `MAX_COLUMNS` it is no room. It goes on `COLUMNS_A_STEP` columns a step, one look at a time: as `Character._warm`
  asks (`ask`, only under a roof), again every `LOOK_HOME` / `LOOK_AWAY` seconds for the walls and at once when an opening
  near changes (`touched`). A look makes the `Room` anew and shares the held warmth out by cells, so an inner door opened
  mixes two rooms and shut parts them; do not keep a `Room` between steps. The fires in it (`Warmth.strength`: burning, or
  a stove's warm stone) warm it up to `HEAT` 14° in `COZY` 160 cells of air, less in a bigger one, over `WARMS` 90 s; with the
  fires out it cools over `COOLS` 600 s, with a door open over `LEAKS` 20 s. `Warmth.room_gain` is what the body feels of
  it over the roof: `ROOM_SHUT` 3° in any shut room, and the held warmth over what a fire beside gives already, never past
  `COMFY_HIGH`; the held warmth dries as a fire's does. It is the seventh part of `Character.felt`, told with the
  roof's as one tile of the person tab (`BodyState`, `[fx_room]`). `Warmth.warm_room` is the client's own rough guess
  for steam and prints. In a session younger than `YOUNG` 60 s a room is found as warm as its fire makes it.
