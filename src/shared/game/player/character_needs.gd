extends "res://src/shared/game/player/character_hazards.gd"
## The character, part 4 (see character.gd): warmth, rain into the bag and spoiling under the
## weather, paying for actions, things given, eating and drinking, sleep, beds and seats,
## clothes worn, and throwing things away.

## The body warms or cools towards what the air feels like where it stands (Warmth):
## the biome, season, time and weather, a campfire near, a roof, the clothes worn, how
## wet it is; rain and snow wet it under the open sky, less through a tarred cloak
## (rain_guard); under the open sky by day the shade of a straw hat takes off some heat
## (sun_guard). Water with ice on it is icy (Warmth.ICE_WATER).
const Dishes := preload("res://src/shared/content/dishes.gd")
const Dew := preload("res://src/shared/game/nature/dew.gd")
## Walked at least this far (world units) between two looks, the feet are in the dew (_wade_dew); where they were then.
const DEW_STEP := 0.1
## A scent rubbed on (an item's `masks`) is rubbed on anew once no more than this share of it is left.
const MASK_AGAIN := 0.5
var _dew_at := Vector3.INF
## Under a tree crown the rain wets this share of what it does under the open sky.
const CROWN_RAIN := 0.4
## A roof's edge or a crown dripping after the rain (Clock.dripping) wets one under it as this much rain would.
const DRIP_WETS := 0.15
## The wettest and the coldest snowballs alone can make a body (pelted): short of being cold (Vitals.COLD).
const PELTED_WET := 0.35
const PELTED_WARMTH := 36.0
## A body taking a chill (Vitals.damp) that is no longer wet in the cold loses this many
## seconds of it a second, DAMP_EASE_FIRE times as many with a fire near (backlog 2н item 6:
## drying by the fire saves one from a cold).
const DAMP_EASE := 1.0
const DAMP_EASE_FIRE := 4.0
## A body warmed through over this (Vitals.warmth, over its COMFORT) takes no chill, however wet: out of a hot spring into
## the frost it has the time to get dry.
const WARMED := 54.0
## The least depth of a hot spring's water (cells) that warms the body in it, and how slowly (world units a second) one
## moves who rests there.
const BATH_DEEP := 0.3
const BATH_STILL := 0.15
var _bath_at := Vector3.INF
## A dance (Gestures.DANCES) warms: the cold is felt so many degrees less, never past the least comfortable.
const DANCE_WARMTH := 6.0
var _dance_warms := false


func _warm(p: Vector3, days: float, seconds := WARM_EVERY) -> void:
	var roofed := _roofed(p)
	ash_rest = 1.0 if roofed else Ashfall.rest(clock, world, p)
	var hearth := Warmth.fire_heat(placed, p)
	# Sitting by a burning fire (the gesture «sit», on the ground or a seat): warmth and
	# drying twice as fast, healing with any satiety (Vitals.fireside), golden health grows.
	vitals.fireside = hearth > 0.0 and Gestures.now_of(self, Time.get_ticks_msec() / 1000.0) == "sit"
	if vitals.asleep and not vitals.scented:
		vitals.scented = Warmth.scented(placed, p)
	# A lamp that warms a little (Warmth.lamp_heat) warms and dries as a weak fire does, but is no fireside.
	var fire := maxf(hearth, Warmth.lamp_heat(placed, p))
	var air := Warmth.air(world, clock, p, roofed)
	var worn := Warmth.clothes(inventory.gear, inventory.gear_quality())
	var feel := Warmth.feel(air, fire, worn, vitals.wet, roofed, body.swimming) + build_warmth
	if not roofed and not body.swimming:
		feel = Warmth.sun_shade(clock, sun_guard(), feel)
	# A shut room (Rooms) holds the warmth of its fires, and a little with none.
	var room = rooms.ask(p) if rooms != null and roofed and not body.swimming else null
	var gain := Warmth.room_gain(room, fire, feel)
	feel += gain
	var danced := _dance_warms
	_dance_warms = feel < Vitals.COMFY_LOW and Gestures.dancing(self, Time.get_ticks_msec() / 1000.0)
	if _dance_warms:
		feel = minf(Vitals.COMFY_LOW, feel + DANCE_WARMTH)
		if not danced:
			nag("dance", "[a_dance_warms_you]")
	# In a hot spring it is as warm as its water, whatever the air.
	var bath := _bath_heat(p)
	vitals.bathing = bath > 0.0
	vitals.bath_rest = bath > 0.0 and _bath_at.is_finite() and p.distance_to(_bath_at) < BATH_STILL * seconds
	_bath_at = p if bath > 0.0 else Vector3.INF
	if bath > 0.0:
		feel = bath
	elif body.swimming and world != null and world.icy():
		feel = minf(feel, Warmth.ICE_WATER)
	var rain := 0.0
	var snow := 0.0
	if not roofed and clock != null:
		var w: Dictionary = clock.felt_at(world, p)
		rain = w.get("rain", 0.0) * RainFront.rain_share(clock, p) + w.get("hail", 0.0) * 0.5
		rain = maxf(rain * _crown_share(p), _drips(p))
		snow = w.get("snow", 0.0)
		var guard := 1.0 - rain_guard()
		rain *= guard
		snow *= guard
	vitals.warm(days, feel, rain, snow, body.swimming, roofed, maxf(fire, room.heat) if room != null else fire)
	_wade_dew(p, roofed, seconds)
	_chill_through(feel - (vitals.sick_chill if vitals.cold_sick > 0.0 else 0.0), fire, seconds)
	_sneezes(seconds)
	felt = [air, fire, worn * lerpf(1.0, Warmth.WET_CLOTHES, vitals.wet),
		roofed, feel, body.swimming and bath <= 0.0, gain]
	if vitals.asleep and hearth > 0.0 and vitals.fortify(FIRE_SLEEP_GOLD, FIRE_SLEEP_TIME):
		sources.gold = ""
	if bath > 0.0:
		if not sources.has("bath"):
			nag("bath", "[the_hot_spring_warms_you]")
		sources.bath = "rest" if vitals.bath_rest else "in"
	else:
		sources.erase("bath")
	if vitals.fireside:
		sources.fireside = ""
	else:
		sources.erase("fireside")
	if vitals.fireside or vitals.bath_rest:
		# Up to FIRE_SLEEP_GOLD, a FIRESIDE_GOLD a second; a bigger golden health (a hearty
		# meal) is left as it is, its time too.
		if vitals.extra < FIRE_SLEEP_GOLD + 0.01 and vitals.fortify(minf(FIRE_SLEEP_GOLD, vitals.extra + FIRESIDE_GOLD * seconds), FIRE_SLEEP_TIME):
			sources.gold = ""


## How warm the hot spring is that the body at `p` is in (WorldCells.water_heat), at least BATH_DEEP cells deep; 0 in no
## spring, aboard a boat or on a steed.
func _bath_heat(p: Vector3) -> float:
	if world == null or body.water_depth < BATH_DEEP or riding != "" or steed != 0:
		return 0.0
	return world.water_heat(floori(p.x / WorldData.CELL), floori(p.z / WorldData.CELL))


## Walking barefoot over dewy grass wets the feet, up to Dew.WETS (the user's pick 2А, 2026-12-26); anything worn on the
## feet keeps them dry.
func _wade_dew(p: Vector3, roofed: bool, seconds: float) -> void:
	var went := p.distance_to(_dew_at) if _dew_at.is_finite() else 0.0
	_dew_at = p
	if went < DEW_STEP or roofed or body.swimming or riding != "" or world == null or clock == null \
			or inventory.gear.get("feet", "") != "" or vitals.wet >= Dew.WETS:
		return
	var c := Vector3i((p / WorldData.CELL).floor())
	if world.get_cell(c.x, c.y - 1, c.z) != Mat.GRASS and world.get_cell(c.x, c.y, c.z) != Mat.GRASS:
		return
	var dew := Dew.at(world, clock, p)
	if dew < Dew.WEB_SHOWS:
		return
	var was := vitals.wet
	vitals.wet = minf(Dew.WETS, was + Dew.WETS * dew * seconds / Dew.WETS_IN)
	# Said once, half way there.
	if was < Dew.WETS * 0.5 and vitals.wet >= Dew.WETS * 0.5:
		say("[the_dew_wets_bare_feet]")


## The share of the wetting of rain and snow what is worn keeps off: the best of its
## items' `rain_guard` (a tarred cloak); with none that does, below 0: how much more it
## takes up (a down jacket).
func rain_guard() -> float:
	var best := 0.0
	var soaks := 0.0
	for on: String in inventory.gear:
		var id: String = inventory.gear[on]
		if Items.has(id):
			var guard := float(Items.get_item(id).get("rain_guard", 0.0))
			best = maxf(best, guard)
			soaks = minf(soaks, guard)
	return best if best > 0.0 else soaks


## The degrees of the sun's heat the shade of what is worn takes off: the best of its
## items' `sun_guard` (a straw hat, Warmth.sun_shade).
func sun_guard() -> float:
	var best := 0.0
	for on: String in inventory.gear:
		var id: String = inventory.gear[on]
		if Items.has(id):
			best = maxf(best, float(Items.get_item(id).get("sun_guard", 0.0)))
	return best


## The rain falls into the bag's vessels for `seconds` while the body at `p` is under the
## open sky: into the first empty one (its `fills_to`) or one of fresh water not full
## (Inventory.pour), a whole unit at a time; not into one that keeps no amount.
func _rain_into_bag(p: Vector3, seconds: float) -> void:
	if clock == null or _roofed(p):
		return
	var rain: float = clock.felt_at(world, p).get("rain", 0.0) * RainFront.rain_share(clock, p) * _crown_share(p)
	if rain <= 0.0:
		return
	_bag_rain += BAG_RAIN * rain * seconds
	var n := floori(_bag_rain)
	if n <= 0:
		return
	_bag_rain -= n
	for i in inventory.slots.size():
		var s = inventory.slots[i]
		if s == null:
			continue
		var full: String = s[0] if Items.holds(s[0]) > 0 and Items.drink(s[0]) > 0.0 else Items.get_item(s[0]).get("fills_to", "")
		if full == "" or Items.holds(full) <= 0 or full == s[0] and Inventory.water_left(s) >= Items.holds(full):
			continue
		inventory.pour(i, full, n)
		return


## The share of the open-sky rain that reaches the body at `p`: CROWN_RAIN under a tree crown.
func _crown_share(p: Vector3) -> float:
	if world == null:
		return 1.0
	var c := (p / WorldData.CELL).floor()
	return CROWN_RAIN if world.crown_over(int(c.x), int(c.y), int(c.z)) else 1.0


## The rain (0..1) that what drips off a roof's edge or a tree's crown over the body at `p` comes to (DRIP_WETS).
func _drips(p: Vector3) -> float:
	if world == null or clock == null or clock.dripping <= 0.0:
		return 0.0
	var c := Vector3i((p / WorldData.CELL).floor())
	if Biomes.sandstorms(world.biome_at(c.x, c.z)):
		return 0.0
	return DRIP_WETS * clock.dripping if world.crown_over(c.x, c.y, c.z) or Eaves.over(world, c.x, c.y + 1, c.z) else 0.0


## Whether a roof (a cave, a house: anything over the head that keeps the rain off,
## WorldData.roof_level; a tent the body is in, Placed.shelter_at) is over the body at `p`.
func _roofed(p: Vector3) -> bool:
	if world == null:
		return false
	var c := (p / WorldData.CELL).floor()
	if world.roof_level(int(c.x), int(c.z)) > int(c.y) + 1:
		return true
	return placed != null and (not placed.shelter_at(p).is_empty() \
		or not placed.greenhouse_at(int(c.x), int(c.y), int(c.z)).is_empty())


## The food in the bag spoils, slower in winter and under a roof (Inventory.spoil_rate).
func _spoil(p: Vector3, days: float) -> void:
	var roofed := _roofed(p)
	inventory.spoil(days, Inventory.spoil_rate(clock.season == clock.WINTER, roofed))


## Pays the stamina for `action` (see Vitals.COSTS), less of it by the skill of work
## `role` (SkillSet.effort) when given; says so and returns false when the character is
## too tired.
func act(action: String, role := "") -> bool:
	if vitals.spend(action, skills.effort(role) if role != "" else 1.0):
		worked_at = Time.get_ticks_msec()
		if COUNTED.has(action):
			note(COUNTED[action])
		return true
	nag("tired", "[no_strength_you_need_to]")
	return false


## A snowball (item record `item`) thrown by the player named `by` ("" for no name) broke on the body: it wets it by
## `shot.wets` up to PELTED_WET and takes `shot.chills` of its warmth, but never below PELTED_WARMTH: a game freezes no one,
## however many are thrown.
func pelted(item: Dictionary, by := "") -> void:
	vitals.wet = maxf(vitals.wet, minf(PELTED_WET, vitals.wet + float(item.get("shot", {}).get("wets", 0.0))))
	vitals.chill(minf(float(item.get("shot", {}).get("chills", 0.0)), maxf(0.0, vitals.warmth - PELTED_WARMTH)))
	nag("pelted", Lang.line("[a_snowball_from]", [by]) if by != "" else "[a_snowball_hit_you]")


## Puts `n` of item `id` (a tool worn by `worn` swings) of quality `q` into the bag and
## says what came in (not when `quiet`: the caller tells); returns how many fit.
func give(id: String, n: int, worn := 0, q := Inventory.NORMAL, text := "", quiet := false) -> int:
	var got := inventory.add(id, n, worn, null, q, text)
	note("got", got)
	if got > 0:
		if not quiet:
			say(Lang.line("+%d %s", [got, Items.title(id)]))
		if inventory.overloaded():
			nag("heavy", Lang.line("[overload_of_kg]", [inventory.weight(), inventory.weight_limit]))
	if got < n:
		nag("full", "[the_bag_is_full]")
	return got


## Drinks from the vessel of water in bag slot `i` (Items.holds) as much as the thirst
## takes, of what it holds: emptied, it becomes its `empties_to`.
func _drink_vessel(i: int) -> bool:
	var s: Array = inventory.slots[i]
	var left := Inventory.water_left(s)
	var gulp := minf(float(left), Vitals.MAX - vitals.water)
	if left <= 0 or not vitals.drink(gulp):
		nag("not_thirsty", "[not_thirsty]")
		return false
	note("drunk")
	if left - roundi(gulp) > 0:
		inventory.set_water(i, left - roundi(gulp))
		return true
	var empty := Items.get_item(s[0]).get("empties_to", "") as String
	inventory.use_slot(i, 1)
	if empty != "" and not inventory.endless:
		Inventory.give_or_lay(self, empty, 1)
	return true


## Eats one item from bag slot `i`, drinks it (a full waterskin, which becomes its
## `empties_to`), or puts it on the wounds when it heals (a bandage); false if it is
## none of these, the character is full, not thirsty or not hurt.
func eat(i: int) -> bool:
	var s = inventory.slots[i]
	if s == null:
		return false
	# What it gives: a dish of a pot by what it is of (Dishes).
	var id := Dishes.id_of(s[0], Inventory.text_of(s))
	# Better food fills, heals and quenches more (Quality.lasts).
	var k := Quality.lasts(Inventory.quality(s))
	var heal := Items.heal(id) * k
	# A medicine (a bandage, a poultice, a salve; a healing tea) heals more and cures sooner with
	# the herbalism skill (SkillSet.mend_boost, cure_bonus).
	var cures := Items.cures(id)
	if cures > 0.0:
		cures = minf(1.0, cures + skills.cure_bonus())
	if Items.heal(id) > 0.0 and (cures > 0.0 or Items.food(id) <= 0.0):
		heal *= skills.mend_boost()
	if Items.heal(id) > 0.0 and Items.food(id) <= 0.0 and Items.drink(id) <= 0.0:
		if Items.heal_time(id) > 0.0 and vitals.mending > 0.0:
			nag("mending", "[the_poultice_is_still_healing]")
			return false
		var given := _medicine(id, heal)
		var cured := vitals.cure(cures)
		if given <= 0.0 and not cured:
			nag("not_hurt", "[health_is_already_full]")
			return false
		inventory.use_slot(i, 1)
		note("healed")
		if given > 0.0 and Items.heal_time(id) > 0.0:
			say(Lang.line("[health_over_s]", [roundi(heal), roundi(Items.heal_time(id))]))
		elif given > 0.0:
			say(Lang.line("[health]", [roundi(heal)]))
		if cured:
			say("[the_illness_eases]" if vitals.ill() else "[the_illness_is_gone]")
		return true
	var masks: float = Items.get_item(id).get("masks", 0.0)
	if masks > 0.0:
		# Rubbed on, over a bit that is left of the last.
		var a_second: float = clock.days(1.0) if clock != null else 0.0
		if a_second <= 0.0 or vitals.masked > MASK_AGAIN * masks / a_second:
			nag("masked", "[the_scent_still_holds]")
			return false
		vitals.masked = minf(Vitals.MASKED_MOST, masks / a_second)
		sources["masked"] = s[0]
		inventory.use_slot(i, 1)
		say("[beasts_do_not_scent_you]")
		return true
	if Items.holds(id) > 0 and Items.drink(id) > 0.0 and Items.calm(id) <= 0.0 and Items.fortify(id) <= 0.0:
		return _drink_vessel(i)
	# A drink is what quenches more than it feeds (a tea, kvass, beer): drunk, any food in it eaten too.
	if Items.drink(id) > 0.0 and Items.food(id) < Items.drink(id):
		# A tea that calms, warms or gives strength, and a strong drink, are drunk thirsty or not.
		var calm := Items.calm(id)
		var gold := Items.fortify(id) > 0.0 and vitals.fortify(Items.fortify(id) * k, Items.fortify_time(id))
		var warmed := Items.warms(id) > 0.0 and vitals.tea_warm(Items.warms(id) * k, Items.warms_time(id))
		var strong := Items.vigor(id) > 0.0 and vitals.invigorate(Items.vigor(id), Items.vigor_time(id) * k)
		var woken := vitals.wake_up(Items.wakes(id) * k)
		var cured := vitals.cure(cures)
		var healed := Items.heal(id) > 0.0 and _medicine(id, heal) > 0.0
		var tipsy := Items.strong(id) > 0.0
		var quenched := vitals.drink(Items.drink(id) * k)
		var fed := Items.food(id) > 0.0 and vitals.eat(Items.food(id) * k)
		# A handful of snow, berries in ice quench a little but cool the body (only when they quenched, or the body is hot).
		var hot := vitals.warmth > Vitals.HOT
		var cooled := (quenched or fed or hot) and vitals.chill(Items.chills(id))
		if cooled:
			say("[the_heat_lets_go]" if hot else "[the_cold_goes_through_you]")
		if not quenched and not fed and not cooled and calm <= 0.0 and not gold and not warmed and not strong and not woken \
				and not cured and not healed and not tipsy:
			nag("not_thirsty", "[not_thirsty]")
			return false
		if tipsy:
			sources.drunk = s[0]
			if vitals.drink_strong(Items.strong(id)):
				say("[the_head_spins]")
		if calm > 0.0:
			vitals.calm_down(calm)
		if warmed:
			say("[warmth_spreads_through_the_body]")
		if strong:
			say("[strength_comes_back]")
		if woken:
			say("[sleep_is_driven_off]")
		if cured:
			say("[the_illness_eases]" if vitals.ill() else "[the_illness_is_gone]")
		_gave(s[0], gold, warmed, strong, calm > 0.0, false)
		var empty := Items.get_item(id).get("empties_to", "") as String
		_catch_from_food(i)
		inventory.use_slot(i, 1)
		if empty != "" and not inventory.endless:
			Inventory.give_or_lay(self, empty, 1)
		note("drunk")
		return true
	if Items.food(id) <= 0.0:
		return false
	# What brings visions, or eases an illness one has (a jam with `cures`), is eaten full or not: it is not eaten for the
	# satiety.
	var visions := Items.visions(id)
	var eased := vitals.cure(cures)
	if not vitals.eat(Items.food(id) * k) and visions <= 0.0 and not eased:
		nag("full_belly", "[you_dont_want_any_more]")
		return false
	if eased:
		say("[the_illness_eases]" if vitals.ill() else "[the_illness_is_gone]")
	if visions > 0.0:
		vitals.see_visions(visions)
	# Good food also heals a little and quenches thirst (its `heal` and `drink`).
	if Items.heal(id) > 0.0:
		vitals.heal(heal)
	if Items.drink(id) > 0.0:
		vitals.drink(Items.drink(id) * k)
	# A hearty meal gives golden health over the most for a while (Vitals.fortify).
	var fed_gold := Items.fortify(id) > 0.0 and vitals.fortify(Items.fortify(id) * k, Items.fortify_time(id))
	# A hot stew warms like a tea (Vitals.tea_warm).
	var fed_warm := Items.warms(id) > 0.0 and vitals.tea_warm(Items.warms(id) * k, Items.warms_time(id))
	if fed_warm:
		say("[warmth_spreads_through_the_body]")
	# Chocolate drives a little sleep off (Vitals.wake_up).
	if vitals.wake_up(Items.wakes(id) * k):
		say("[a_little_less_sleepy]")
	_gave(s[0], fed_gold, fed_warm, false, false, visions > 0.0)
	# Different dishes within a game day make a hearty table (Vitals.eat_dish).
	if Items.dish(s[0]) and clock != null and clock.days(1.0) > 0.0:
		if vitals.eat_dish(s[0], Vitals.TABLE_DAYS / clock.days(1.0)):
			sources.gold = ""
			say("[hearty_table]")
	_catch_from_food(i)
	var eaten: String = s[0]
	inventory.use_slot(i, 1)
	_pips(eaten)
	note("eaten")
	return true


## Puts medicine `id` to work: `amount` health back at once, or over its `heal_time` (a
## poultice, Vitals.mend; sources.mend tells which). Returns the health it will give back
## (none when not hurt or a poultice is still healing), and grows the herbalism skill (role
## `heal`) by a point for each.
func _medicine(id: String, amount: float) -> float:
	var given := minf(amount, vitals.most - vitals.health)
	if given <= 0.0:
		return 0.0
	if Items.heal_time(id) > 0.0:
		if not vitals.mend(amount, Items.heal_time(id)):
			return 0.0
		sources.mend = id
	elif not vitals.heal(amount):
		return 0.0
	skills.gain("heal", given)
	return given


## What is left of a fruit `id` eaten now and then (its `pips`: an apple's seeds, a cherry's pit), into the bag
## or at the feet when it is full.
func _pips(id: String) -> void:
	var pips: Dictionary = Items.get_item(id).get("pips", {})
	for pip: String in pips:
		if Dice.unit() < float(pips[pip]):
			Inventory.give_or_lay(self, pip, 1)


## Food from bag slot `i` gone stale (or raw, its `sickens`) may make one ill as it is
## eaten (Illnesses.from_food).
func _catch_from_food(i: int) -> void:
	var s = inventory.slots[i]
	var id := Illnesses.from_food(inventory.freshness(i), Items.sickens(s[0]), randf, skills.guard())
	if id != "":
		fall_ill(id)


## Wet in the cold (Illnesses.chilling of the cold, air that feels `feel` degrees), not sat by
## a fire and not ill with it already, the body takes a chill for `seconds` (Vitals.damp; the
## herbalism skill's guard slows it): it catches the cold at its `damp_time` (the bars show the
## chill from half on, VitalsPanel.chilled; no line is said, the user's pick). Otherwise the chill eases, faster with a fire near (`fire` degrees).
func _chill_through(feel: float, fire: float, seconds: float) -> void:
	var r := Illnesses.of_damp()
	if r.is_empty() or not vitals.illnesses or not vitals.cold:
		vitals.damp = 0.0
		return
	var need := float(r.damp_time)
	if Illnesses.chilling(r, vitals.wet, feel) and not vitals.fireside and vitals.warmth <= WARMED and vitals.cold_sick <= 0.0:
		vitals.damp += seconds * (1.0 - clampf(skills.guard(), 0.0, 0.9))
		if vitals.damp >= need:
			fall_ill(r.id)
			vitals.damp = 0.0
	else:
		vitals.damp = maxf(0.0, vitals.damp - seconds * (DAMP_EASE_FIRE if fire > 0.0 else DAMP_EASE))


## Ill with an illness that sneezes (its `sneeze`), the body sneezes once in a while
## (Gestures.sneeze: those near see it); a sneeze that cannot be made now waits for the next.
func _sneezes(seconds: float) -> void:
	var r := Illnesses.get_record(vitals.cold_illness) if vitals.cold_sick > 0.0 else {}
	var gap := Illnesses.sneeze_gap(r, Dice.unit()) if not r.is_empty() else 0.0
	if gap <= 0.0:
		_sneeze_in = 0.0
		return
	if _sneeze_in <= 0.0:
		_sneeze_in = gap
		return
	_sneeze_in -= seconds
	if _sneeze_in <= 0.0:
		Gestures.sneeze(self, Time.get_ticks_msec() / 1000.0)
		_sneeze_in = gap


## Falls ill with illness `id` (Illnesses, Vitals.fall_ill) and says so.
func fall_ill(id: String) -> bool:
	var r := Illnesses.get_record(id)
	if r.is_empty() or not vitals.fall_ill(id, float(r.time), float(r.hunger), float(r.effort), float(r.get("chill", 0.0))):
		return false
	say(Lang.line("[you_fell_ill_s]", [r.title]))
	note("ill")
	return true


## Notes thing `id` as what gave the timed effects it just gave (sources).
func _gave(id: String, gold: bool, warm: bool, vigor: bool, calm: bool, visions: bool) -> void:
	for pair: Array in [["gold", gold], ["warm", warm], ["vigor", vigor], ["calm", calm], ["visions", visions]]:
		if pair[1]:
			sources[pair[0]] = id


## Lies down to sleep (`on`), or wakes; false, and says why, if not. Off a bed, the body
## goes to lie in the nearest one within BED_REACH cells (`to_bed`) that it may reach
## (Placed.reaches: its land, no wall between), else sleeps where it is. Asleep the body
## stays put, rests faster, and with every player asleep the night goes by fast
## (Session.sleep_speed).
func sleep(on: bool, to_bed := true) -> bool:
	if on and body.swimming:
		nag("sleep", "[you_cant_fall_asleep_in]")
		return false
	var why := vitals.sleep(on)
	if why == "rested":
		nag("sleep", "[not_sleepy]")
		return false
	if on and to_bed and placed != null and placed.bed_under(position).is_empty():
		var bed: Dictionary = placed.nearest_bed(position, BED_REACH, self)
		if not bed.is_empty():
			_came_back(placed.lying_spot(bed))
	return true


## How fast sleep at `p` rests the body: ROOF_SLEEP under a roof, RING_SLEEP in a fairy
## ring, times the `bedding` of the bed lain on (Placed.bed_under: a mat, a bedroll set down).
func sleep_rate(p: Vector3) -> float:
	var rate := ROOF_SLEEP if _roofed(p) else 1.0
	if in_fairy_ring(p):
		rate *= RING_SLEEP
	var bed: Dictionary = placed.bed_under(p) if placed != null else {}
	if not bed.is_empty():
		rate *= Items.get_item(bed.item).get("bedding", 1.0)
	return rate


## Whether sleep at `p` is a good night's (Vitals.RESTED_SLEEP): in a bed (Placed.bed_under:
## a mat, a bedroll, a bed, a tent) under a roof (a tent is one).
func sleeps_well(p: Vector3) -> bool:
	return placed != null and not placed.bed_under(p).is_empty() and _roofed(p)


## True when world point `p` lies inside a fairy ring (Grass.fairy_ring) on the open
## ground: not under a roof.
func in_fairy_ring(p: Vector3) -> bool:
	var c := (p / CELL).floor()
	return Grass.in_ring(int(c.x), int(c.z)) < 1.0 and not _roofed(p)


## Lies down in bed `e` (Placed: a thing with `bedding`) to sleep: the body is put on it
## (_came_back) and falls asleep; not sleepy (Vitals.sleepy), it is told so (a bed is
## taken up only in the build mode). False if it did not lie down.
func lie_in(e: Dictionary) -> bool:
	if not vitals.asleep and not vitals.sleepy():
		nag("sleep", "[not_sleepy_yet]")
		return false
	var spot: Vector3 = placed.lying_spot(e)
	if not placed.reaches(self, position, e, spot) or not sleep(true, false):
		return false
	_came_back(spot)
	return true


## Sits down on seat `e` (Placed: a thing with `seat`, a stool) at `now` (seconds): the
## body is put on its block (Placed.sit_spot, a bench's place nearest it) and makes the gesture "sit" (Gestures) until it moves.
## False if it did not sit down (asleep, afloat, a wall or a claim between: Placed.reaches).
func sit_on(e: Dictionary, now: float) -> bool:
	if vitals.asleep or riding != "":
		return false
	var spot: Vector3 = placed.sit_spot(e, position)
	if not placed.reaches(self, position, e, spot):
		return false
	_came_back(spot)
	return Gestures.make(self, "sit", now)


## Puts on what lies in bag slot `i` (see Inventory.wear); false, and says why, if not.
func wear(i: int) -> bool:
	var why := inventory.wear(i)
	if why == "inside":
		nag("wear", "[a_bag_cant_be_worn]")
	elif why == "full":
		nag("wear", "[no_free_slot_in_the]")
	return why == ""


## Takes off what is worn in body slot `on` (see Inventory.take_off); false, and says
## why, if not.
func take_off(on: String) -> bool:
	var why := inventory.take_off(on)
	if why == "full" and on == "back":
		# It may be nearly empty itself, but its slots go with it.
		nag("take_off_bag", Lang.line("[no_free_slot_for_the_bag]", [inventory.base]))
	elif why == "full":
		nag("take_off", "[no_free_slot_in_the]")
	return why == ""


## Throws `n` items of bag slot `i` on the ground at the feet; not a chest with
## things in it (it is put down instead).
func throw_away(i: int, n: int) -> void:
	if inventory.contents(i) != null:
		nag("throw", "[a_chest_with_things_cant]")
		return
	var taken = inventory.take_slot(i, n)
	if taken == null:
		return
	held_back.append(position)
	lay(taken[0], Inventory.drop_data(taken))
