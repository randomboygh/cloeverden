extends RefCounted
## The body's state: health, satiety, water, energy and stamina, each 0..MAX (plan/design/
## character.md), its warmth (0..MAX, COMFORT in between), how wet it is (0..1) and
## whether it sleeps.
## Survival is soft: hunger first lowers stamina and its recovery, and only a long
## neglect hurts (a day without food). Stamina pays for jumps, swimming and work and
## comes back at rest. Time-bound changes run on game days, so a stopped clock stops
## hunger; cold works as hunger does (a lower stamina cap, then health on a long
## freezing night), and so does heat, mildly; stamina follows real seconds, as the hands and feet do. Shared, so the
## server can run the same rules; these numbers are the default difficulty.

const Illnesses := preload("res://src/shared/content/illnesses.gd")

const MAX := 100.0
## Health is counted in cells of CELL (the HUD draws them): the most health is MAX plus
## whole cells a skill adds (SkillSet.health_bonus, Character sets `most`).
const CELL := 10.0
## Golden health over the most (a hearty meal, a tea, sleep by a fire: `fortify`) is
## lost first and gone when its time runs out; there is at most EXTRA_MAX of it.
const EXTRA_MAX := 30.0
## The most health skills may add, whatever the mods say (the most a save keeps).
const MOST_ADDED := 200.0
## Satiety lost per game day, and what is left when hunger starts to show.
const HUNGER_PER_DAY := 60.0
const HUNGRY := 25.0
## With no satiety left health goes down this much per game day; with satiety above
## WELL_FED it comes back this much.
const STARVE_PER_DAY := 100.0
const WELL_FED := 50.0
const HEAL_PER_DAY := 50.0
## Sitting by a burning fire (`fireside`, Character._warm) the body heals at HEAL_PER_DAY
## with any satiety and water above nothing, its warmth and drying go FIRESIDE_PACE
## times as fast, its warmth goes at least to COLD and the frost does not hurt it (backlog 2н item 3).
const FIRESIDE_PACE := 2.0
## Water lost per game day (THIRST_HOT times that while hot), and what is left when
## thirst starts to show: as hunger, a lower stamina cap and no healing; with none left
## health goes down DRY_PER_DAY a game day.
const THIRST_PER_DAY := 70.0
const THIRST_HOT := 1.5
const THIRSTY := 25.0
const DRY_PER_DAY := 120.0
## Energy lost per game day awake, and what is left when sleepiness starts to show (as
## hunger: a lower stamina cap, slower rest); with none left the body walks slowly.
## Asleep it comes back SLEEP_GAIN a game day, times the sleep's rate (a roof, bedding),
## and stamina twice as fast; the body heals twice as fast. It sleeps only below
## SLEEP_BELOW, and wakes by itself once rested by day.
const TIRE_PER_DAY := 45.0
const SLEEPY := 25.0
const SLEEP_GAIN := 150.0
const SLEEP_BELOW := 90.0
## A good night (backlog 2н item 4): woken by itself, rested, after at least
## RESTED_SLEEP game days asleep in a bed under a roof (`slept_well`, Character.update
## counts it), the body has a «rested morning» for RESTED_DAYS game days: its work, jumps
## and swimming cost RESTED_SHARE less stamina (with a tea of strength too, never past VIGOR_MOST).
const RESTED_SLEEP := 0.25
const RESTED_DAYS := 0.5
## How many times longer that lasts for one who slept with a cat on the bed (`purred`, Cats).
const PURRED := 1.5
## And for one who slept by a burning scent (`scented`, an item's `scents`); with both, the longer of the two.
const SCENTED := 2.0
const RESTED_SHARE := 0.25
## A varied table (backlog 2n item 5): TABLE_DISHES different dishes (an item's `dish`)
## eaten within TABLE_DAYS of game time give a «hearty table» while it holds: stamina comes
## back TABLE_REST times as fast, and as it begins TABLE_GOLD golden health more (one cell)
## over what the food gave, up to EXTRA_MAX, lasting as long as the table. No penalty for
## the same food every day.
const TABLE_DISHES := 3
const TABLE_DAYS := 1.0
const TABLE_REST := 1.25
const TABLE_GOLD := 10.0
## Stamina back per second at rest, and its cap while hungry.
const REST := 12.0
const HUNGRY_CAP := 60.0
## Stamina per second while swimming; with none left a swimmer loses health this fast.
const SWIM_COST := 5.0
## What SWIM_COST is multiplied by: the swimming skill's `effort` (Character.update).
var swim_effort := 1.0
## What is worn holds the body up (a swimming vest, Character.buoyed): with no strength left it does not drown.
var floats := false
## Walking hard against the weather (`toil` 1: deep snow, a gale in the face and a blizzard
## together, Body.weather_pace at its floor) gives no rest and costs this much stamina a
## second; less toil, its share of that, and the rest back by what is left.
const TOIL_COST := 6.0
const DROWN := 8.0
## Seconds a diver's breath lasts (`air`) with no skill of swimming, at its last level twice that (Character.update sets
## `air_most`), and how many come back in a second with the head out of the water. With none left the body drowns (DROWN).
const AIR := 30.0
const AIR_BACK := 8.0
## Health a touch of a burning campfire takes: BURN_LOW from one about to go out, up to
## BURN_HIGH from one full of fuel (Placed.fuel_share).
const BURN_LOW := 0.5
const BURN_HIGH := 4.0
## A fall from more than FALL_SAFE levels hurts FALL_PER_LEVEL health for each level past
## them (Character._fall); water shallower than a level under the landing halves it.
## With 100 health a fall of 6 levels is safe and one of 19 kills.
const FALL_SAFE := 6.0
const FALL_PER_LEVEL := 8.0
## Visions (an item with `visions`, a glowing mushroom) last at most this many seconds,
## however many are eaten.
const VISIONS_MAX := 300.0
## A puffball's spores in the eyes last at most this many seconds, however many are stepped on.
const SPORES_MAX := 60.0
## Calm (an item with `calm`, a tea): asleep in it, sleep rests CALM_SLEEP times faster;
## drunk again, it adds up to CALM_MAX seconds.
const CALM_SLEEP := 1.5
const CALM_MAX := 600.0
## The longest the scent that hides one from beasts (an item with `masks`) lasts, seconds.
const MASKED_MOST := 4800.0
## The most a tea's warmth (degrees), its strength (a share) and their time (seconds) can be,
## as the item fields `warms`, `vigor` and their `_time` allow (content_schema.gd).
const TEA_MOST := 30.0
const VIGOR_MOST := 0.9
const TEA_TIME_MOST := 1800.0
## The longest rested morning, seconds (half of the longest game day, 80 minutes, with a scent).
const RESTED_MOST := 4800.0
## The longest a dish is remembered for the table, seconds (TABLE_DAYS of the longest game day, 80 minutes).
const TABLE_MOST := 4800.0
## The longest an illness can last (seconds): falling ill again adds its time up to this.
const SICK_MOST := 1800.0

## Drink that makes one drunk (an item's `strong`: cider, beer): what is drunk wears off at
## DRUNK_FADE a second (a mug in four minutes); past DRUNK_SWAY of it (more than three mugs
## in a row) the figure reels, and the camera with it (the client's CameraRig._reel), for as
## long as it takes to wear down to it again. DRUNK_MOST caps what is drunk.
const DRUNK_FADE := 1.0 / 240.0
const DRUNK_SWAY := 3.0
const DRUNK_MOST := 8.0
## Below this much stamina the body is tired and walks slower.
const TIRED := 10.0
const TIRED_PACE := 0.7
## The body's warmth while comfortable; how fast it goes towards what the air feels like
## (a share of the gap per game day); how warm it wants to be per degree of the feel off
## the comfortable band (Warmth.feel, degrees Celsius).
const COMFORT := 50.0
const WARM_PACE := 6.0
const COMFY_LOW := 12.0
const COMFY_HIGH := 26.0
const PER_DEGREE_COLD := 3.5
const PER_DEGREE_HOT := 4.0
## Below COLD the body is cold (stamina capped as by hunger, it does not heal); below
## FREEZING it freezes, losing FREEZE_PER_DAY health; over HOT it is hot (a lower cap).
const COLD := 30.0
const FREEZING := 12.0
const FREEZE_PER_DAY := 50.0
const HOT := 80.0
const HOT_CAP := 75.0
## Wetting per game day in rain of strength 1 under the open sky (snow wets
## SNOW_WETS of that), and drying per game day: in the open, under a roof, by a fire.
const RAIN_WETS := 25.0
const SNOW_WETS := 0.25
const DRY := 4.0
const DRY_ROOF := 8.0
const DRY_FIRE := 30.0
## What the actions cost (a skilled hand pays less of it: `spend` takes the share).
const COSTS := {"jump": 4.0, "dig": 3.0, "place": 1.0, "chop": 5.0, "cut": 1.0, "gather": 1.0, "pick_up": 0.5, "swing": 0.5, "block": 8.0, "dash": 12.0}
## After paying for a work worth at least WORK_COST the body is busy for BUSY seconds and
## rests at WORK_REST of its pace: stamina is spent on work, not on time. A hand that
## swings a tool whose cost a second is more than REST × WORK_REST tires, one that swings
## slower does not (docs/balance/GAME_BALANCE_DESIGN.md, «Выносливость»).
const WORK_COST := 1.0
const BUSY := 1.0
const WORK_REST := 0.6

var health := MAX
## The most health the body can have now (MAX and the cells a skill adds).
var most := MAX
## Golden health over `most`, and seconds it still lasts (see fortify).
var extra := 0.0
var extra_time := 0.0
## Health (golden too) lost since the rules last asked (Character: hardiness grows by it).
var suffered := 0.0
var satiety := 80.0
var water := 80.0
var energy := 80.0
var stamina := MAX
## Health still to come back from a poultice (an item with `heal` and `heal_time`), and
## how much of it a second: it heals whatever the hunger or the cold (see mend).
var mending := 0.0
var mend_rate := 0.0
## Seconds of visions still to come (see see_visions): the client's picture swims and
## shifts colour while there are any.
var visions := 0.0
## Seconds of a puffball's spores in the eyes still to come (see spores_in): the client's picture swims and blurs.
var spores := 0.0
## Seconds of calm still left (see calm_down).
var calm := 0.0
## Seconds of a scent over one's own still left: beasts of prey do not go for one first (WildlifeStrikes).
var masked := 0.0
## A warming tea (see tea_warm): degrees the air feels warmer, and seconds it still lasts.
var tea_heat := 0.0
var tea_heat_time := 0.0
## A tea that gives strength (see invigorate): the share of stamina work costs less, and
## seconds it still lasts.
var vigor := 0.0
var vigor_time := 0.0
## A rested morning (see RESTED_DAYS): seconds left; and the game days slept well this sleep.
var rested := 0.0
var slept_well := 0.0
## Whether a cat lay on the bed this sleep (Cats, PURRED).
var purred := false
var scented := false
## The dishes eaten lately (id -> seconds until it drops out of the table, TABLE_DAYS), the
## seconds the hearty table still lasts (while TABLE_DISHES of them are remembered: the
## time of the one that drops out first among them) and how many different ones there are
## (the client's copy has these two from EFFECTS, not `dishes`).
var dishes := {}
var table := 0.0
var table_dishes := 0
## An illness (Illnesses, decision 210): its id, the seconds it still lasts, and while it
## does, how many times faster satiety goes (`sick_hunger`) and how many times more work,
## jumps and swimming cost (`sick_effort`). It never takes health and passes by itself.
var illness := ""
var sick := 0.0
var sick_hunger := 1.0
var sick_effort := 1.0
## A chill illness (one with `chill`, a cold) is held beside the other at the same time (the
## user's pick, backlog 2н item 6): its id, the seconds it still lasts and the degrees colder the
## air feels meanwhile.
var cold_illness := ""
var cold_sick := 0.0
var sick_chill := 0.0
## Seconds the body has been taking a chill, wet in the cold (Character._chill_through):
## at the cold's `damp_time` it catches the cold (the client's copy has it from EFFECTS).
var damp := 0.0
## What the body's build does (LooksLife.effects, set by the server every Character
## WARM_EVERY): how many times as fast satiety goes, and how many times as much a jump and
## swimming cost.
var build_hunger := 1.0
var build_effort := 1.0
## How much strong drink is in the body, in mugs (see drink_strong), and the seconds of
## swaying walk still to come (the client's copy has only this, told by Protocol VITALS).
var drunk := 0.0
var sway := 0.0
## Whether illnesses take (the test switch «Illness»).
var illnesses := true
## Asleep: energy comes back at `sleep_rate` (Character sets it: a roof, bedding).
var asleep := false
var sleep_rate := 1.0
## Awake and still, stamina comes back at `rest_rate` (Character sets it: a seat).
var rest_rate := 1.0
## Whether the body sits by a burning fire now (Character._warm sets it): see FIRESIDE_PACE.
var fireside := false
## In a hot spring (Character._warm): being afloat there costs no stamina; `bath_rest` while still in it: warmth goes
## FIRESIDE_PACE times as fast and the body heals as by a fire.
var bathing := false
var bath_rest := false
## Seconds of breath left and the most the lungs hold (AIR); under the water it goes instead of stamina.
var air := AIR
var air_most := AIR
## Whether satiety falls with time; a playtest switch turns it off.
var hunger := true
## Whether water falls with time; a playtest switch turns it off.
var thirst := true
## Whether the body tires: energy falls with time, stamina pays for work and swimming. A
## playtest switch turns it off: then nothing tires and nobody drowns.
var fatigue := true
## Whether the body feels the cold and the heat; a playtest switch turns it off (warmth
## stays at COMFORT, wetness still comes and goes).
var cold := true
## Whether a fall hurts (fall); a playtest switch turns it off.
var falls := true
## Whether health goes down at all (hunger, thirst, cold, fire, falls, water, blows,
## bites); the playtest switch «Неуязвимость» turns it off.
var harm := true
## Why health went down last ("hunger", "thirst", "water", "fire", "cold", "fall", "player:<name>"), for the
## message on death.
var hurt_by := ""
var warmth := COMFORT
var wet := 0.0
## Seconds the body is still busy with the last paid work (see WORK_REST).
var busy := 0.0


## `delta` seconds of holding the breath with the head `under` the water, or of getting it back. The playtest's switch of
## tiring stops it too: then nobody drowns.
func _breathe(delta: float, under: bool) -> void:
	if not under or not fatigue:
		air = minf(air_most, air + AIR_BACK * delta)
		return
	air = maxf(0.0, air - delta)
	if air <= 0.0:
		_hurt(DROWN * delta, "water")


## Runs the body for `delta` real seconds in which `days` of game time passed.
## `swimming`: in deep water; `load_factor`: Inventory.load_share() (recovery halves
## past the limit); `under`: the head under water (Body.under); `toil` 0..1: how hard the weather makes the walking (see TOIL_COST).
## Health a blow or a bite took to the last since the last step does not come back: the body dies (Character.update).
func step(delta: float, days: float, swimming: bool, load_factor := 0.0, toil := 0.0, under := false) -> void:
	_breathe(delta, under)
	if hunger:
		satiety = maxf(0.0, satiety - HUNGER_PER_DAY * days * build_hunger * (sick_hunger if sick > 0.0 else 1.0))
	if thirst:
		water = maxf(0.0, water - THIRST_PER_DAY * days * (THIRST_HOT if warmth > HOT else 1.0))
	if asleep:
		energy = minf(MAX, energy + SLEEP_GAIN * sleep_rate * (CALM_SLEEP if calm > 0.0 else 1.0) * days)
	elif fatigue:
		energy = maxf(0.0, energy - TIRE_PER_DAY * days)
	if satiety <= 0.0:
		_hurt(STARVE_PER_DAY * days, "hunger")
	if water <= 0.0:
		_hurt(DRY_PER_DAY * days, "thirst")
	elif not is_dead() and ill_heals() and ((satiety > WELL_FED and water >= THIRSTY and warmth >= COLD) or ((fireside or bath_rest) and satiety > 0.0)):
		health = minf(most, health + HEAL_PER_DAY * days * (2.0 if asleep else 1.0))
	if visions > 0.0:
		visions = maxf(0.0, visions - delta)
	if spores > 0.0:
		spores = maxf(0.0, spores - delta)
	if calm > 0.0:
		calm = maxf(0.0, calm - delta)
	if masked > 0.0:
		masked = maxf(0.0, masked - delta)
	if tea_heat_time > 0.0:
		tea_heat_time = maxf(0.0, tea_heat_time - delta)
		if tea_heat_time <= 0.0:
			tea_heat = 0.0
	if vigor_time > 0.0:
		vigor_time = maxf(0.0, vigor_time - delta)
		if vigor_time <= 0.0:
			vigor = 0.0
	if rested > 0.0:
		rested = maxf(0.0, rested - delta)
	if not dishes.is_empty():
		for id: String in dishes.keys():
			dishes[id] -= delta
			if dishes[id] <= 0.0:
				dishes.erase(id)
		_set_table()
	if sick > 0.0:
		sick = maxf(0.0, sick - delta)
		if sick <= 0.0:
			_well()
	if cold_sick > 0.0:
		cold_sick = maxf(0.0, cold_sick - delta)
		if cold_sick <= 0.0:
			_cold_well()
	if drunk > 0.0:
		drunk = maxf(0.0, drunk - DRUNK_FADE * delta)
		sway = maxf(0.0, (drunk - DRUNK_SWAY) / DRUNK_FADE)
	if extra_time > 0.0:
		extra_time = maxf(0.0, extra_time - delta)
		if extra_time <= 0.0:
			extra = 0.0
	if mending > 0.0 and not is_dead():
		var got := minf(mending, mend_rate * delta)
		mending -= got
		health = minf(most, health + got)
		if health >= most:
			mending = 0.0
	if under:
		pass
	elif swimming and fatigue and not bathing:
		stamina = maxf(0.0, stamina - SWIM_COST * swim_effort * build_effort * _effort() * delta)
		if stamina <= 0.0 and not floats:
			_hurt(DROWN * delta, "water")
	else:
		var rest := REST * delta
		if busy > 0.0:
			busy = maxf(0.0, busy - delta)
			rest *= WORK_REST
		if _weak():
			rest *= 0.5
		if asleep:
			rest *= 2.0
		else:
			rest *= rest_rate
		if table > 0.0:
			rest *= TABLE_REST
		if load_factor > 1.0:
			rest *= 0.5
		if fatigue and toil > 0.0:
			rest = rest * (1.0 - toil) - TOIL_COST * toil * delta
		stamina = clampf(stamina + rest, 0.0, maxf(stamina, stamina_cap()) if rest < 0.0 else stamina_cap())


## Runs the body's warmth and wetness for `days` of game time: it goes towards what air
## that feels `feel` degrees calls for (Warmth.feel), is wet by `rain` and `snow` falling
## on it (strengths 0..1) or fully when swimming, and dries, faster under a roof or by a
## fire giving `fire` degrees, both FIRESIDE_PACE times as fast sitting by it (`fireside`).
## A body freezing loses health.
func warm(days: float, feel: float, rain := 0.0, snow := 0.0, swimming := false, roofed := false, fire := 0.0) -> void:
	var want := COMFORT
	# A cold: the air feels colder.
	feel -= sick_chill if cold_sick > 0.0 else 0.0
	# A warming tea: the cold is felt less, the heat not more.
	if tea_heat > 0.0:
		feel = maxf(feel, minf(feel + tea_heat, COMFY_HIGH))
	if feel < COMFY_LOW:
		want = COMFORT - (COMFY_LOW - feel) * PER_DEGREE_COLD
	elif feel > COMFY_HIGH:
		want = COMFORT + (feel - COMFY_HIGH) * PER_DEGREE_HOT
	want = clampf(want, 0.0, MAX)
	# Sitting by a fire the body is never left cold: warmth goes at least to COLD and the
	# frost does not hurt (the user's pick, backlog 2н item 3).
	var sat_by_fire := fireside and fire > 0.0
	if sat_by_fire:
		want = maxf(want, COLD)
	if not cold:
		want = COMFORT
		warmth = COMFORT
	var pace := FIRESIDE_PACE if sat_by_fire or bath_rest else 1.0
	warmth += (want - warmth) * minf(1.0, WARM_PACE * pace * days)
	if swimming:
		wet = 1.0
	elif rain > 0.0 or snow > 0.0:
		wet = minf(1.0, wet + RAIN_WETS * (rain + SNOW_WETS * snow) * days)
	else:
		var dry := DRY_FIRE * clampf(fire / 15.0, 0.0, 1.0) + (DRY_ROOF if roofed else DRY)
		wet = maxf(0.0, wet - dry * pace * days)
	if warmth < FREEZING and not sat_by_fire:
		_hurt(FREEZE_PER_DAY * days, "cold")


## The body touched a burning fire.
func burn(share := 1.0) -> void:
	_hurt(lerpf(BURN_LOW, BURN_HIGH, clampf(share, 0.0, 1.0)), "fire")


## The body takes a wound of `amount` health (a blow of another player), `why` for the
## message on death.
func wound(amount: float, why: String) -> void:
	_hurt(amount, why)


## Golden health goes first, then health.
func _hurt(amount: float, why: String) -> void:
	if amount > 0.0 and harm:
		suffered += amount
		var gold := minf(extra, amount)
		extra -= gold
		if extra <= 0.0:
			extra_time = 0.0
		health = maxf(0.0, health - (amount - gold))
		hurt_by = why


## The most stamina the body can have now: less while hungry, thirsty, sleepy or cold, a
## little less while hot.
func stamina_cap() -> float:
	var cap := MAX
	if _weak():
		cap = HUNGRY_CAP
	elif warmth > HOT:
		cap = HOT_CAP
	return cap


## Pays for `action` (see COSTS, `share` of it: SkillSet.effort of the skilled) if there
## is stamina enough; false when too tired. A work worth WORK_COST keeps the body busy.
func spend(action: String, share := 1.0) -> bool:
	if not fatigue:
		return true
	var cost := cost_of(action, share) * _effort() * (build_effort if action == "jump" else 1.0)
	if stamina < cost:
		return false
	stamina -= cost
	if COSTS.get(action, 0.0) >= WORK_COST:
		busy = BUSY
	return true


## What `action` costs at `share` of its price (see spend).
static func cost_of(action: String, share := 1.0) -> float:
	return float(COSTS.get(action, 0.0)) * clampf(share, 0.0, 1.0)


func can(action: String, share := 1.0) -> bool:
	return not fatigue or stamina >= cost_of(action, share) * _effort() * (build_effort if action == "jump" else 1.0)


## What stamina costs now as a share of its price: less with a tea of strength (vigor) and
## on a rested morning (rested; together never under 1 - VIGOR_MOST), more while ill (sick_effort).
func _effort() -> float:
	var less := (1.0 - vigor) * (1.0 - RESTED_SHARE if rested > 0.0 else 1.0)
	return maxf(1.0 - VIGOR_MOST, less) * (sick_effort if sick > 0.0 else 1.0)


## Wakes from a good night: a rested morning of `seconds` (RESTED_DAYS of game time, the
## caller's clock), if it slept well RESTED_SLEEP game days; true if it began.
func wake_rested(seconds: float) -> bool:
	var good := slept_well >= RESTED_SLEEP
	slept_well = 0.0
	if not good or seconds <= 0.0:
		return false
	rested = minf(RESTED_MOST, seconds * maxf(PURRED if purred else 1.0, SCENTED if scented else 1.0))
	purred = false
	scented = false
	return true


## Remembers dish `id` eaten now for the table, for `seconds` (TABLE_DAYS of game time, the
## caller's clock); true when the hearty table begins with it, which also gives TABLE_GOLD
## golden health over what there is (up to EXTRA_MAX), lasting at least as long as the table.
func eat_dish(id: String, seconds: float) -> bool:
	if id == "" or seconds <= 0.0:
		return false
	var was := table > 0.0
	dishes[id] = minf(TABLE_MOST, seconds)
	_set_table()
	if was or table <= 0.0:
		return false
	extra = minf(EXTRA_MAX, extra + TABLE_GOLD)
	extra_time = maxf(extra_time, table)
	return true


## Counts the dishes remembered: the table lasts while TABLE_DISHES of them are, so as long
## as the TABLE_DISHES-th longest of their times.
func _set_table() -> void:
	table_dishes = dishes.size()
	if table_dishes < TABLE_DISHES:
		table = 0.0
		return
	var times: Array = dishes.values()
	times.sort()
	table = float(times[times.size() - TABLE_DISHES])


## Eats something worth `food` satiety; false when already full.
func eat(food: float) -> bool:
	if satiety >= MAX - 0.5:
		return false
	satiety = minf(MAX, satiety + food)
	return true


## Drinks something worth `amount` water; false when not thirsty at all.
func drink(amount: float) -> bool:
	if water >= MAX - 0.5:
		return false
	water = minf(MAX, water + amount)
	return true


## Puts back `amount` health (a bandage); false when not hurt.
func heal(amount: float) -> bool:
	if health >= most - 0.5:
		return false
	health = minf(most, health + amount)
	return true


## Starts giving back `amount` health over `seconds` (a poultice); false when not hurt
## or while one is still at work.
func mend(amount: float, seconds: float) -> bool:
	if health >= most - 0.5 or mending > 0.0 or amount <= 0.0:
		return false
	mending = amount
	mend_rate = amount / maxf(seconds, 0.001)
	return true


## Golden health: tops it up to `amount` (at most EXTRA_MAX) and makes it last at least
## `seconds`; it does not add up, so two meals give no more than the better one. False
## when it changes nothing.
func fortify(amount: float, seconds: float) -> bool:
	var to := minf(EXTRA_MAX, amount)
	if to <= 0.0 or seconds <= 0.0 or (extra >= to - 0.01 and extra_time >= seconds - 0.5):
		return false
	extra = maxf(extra, to)
	extra_time = maxf(extra_time, seconds)
	return true


## Sets the most health (Character: MAX and the cells a skill adds); health over it is
## cut back.
func set_most(value: float) -> void:
	most = maxf(1.0, value)
	health = minf(health, most)


## Adds `seconds` of visions (something eaten that brings them), up to VISIONS_MAX.
func see_visions(seconds: float) -> void:
	visions = clampf(visions + seconds, 0.0, VISIONS_MAX)


## Spores got into the eyes for `seconds` more, up to SPORES_MAX.
func spores_in(seconds: float) -> void:
	spores = clampf(spores + seconds, 0.0, SPORES_MAX)


## Hungry, thirsty, cold or sleepy: stamina comes back slower and has a lower most,
## unless a tea gives strength (vigor).
func _weak() -> bool:
	return vigor_time <= 0.0 and (satiety < HUNGRY or water < THIRSTY or warmth < COLD or energy < SLEEPY)


## A warming tea: for `seconds` the air feels `degrees` warmer, never past COMFY_HIGH (see
## warm). Another one does not add up: it tops up the degrees and the time; false when it
## changes nothing.
func tea_warm(degrees: float, seconds: float) -> bool:
	if degrees <= 0.0 or seconds <= 0.0 or (tea_heat >= degrees - 0.01 and tea_heat_time >= seconds - 0.5):
		return false
	tea_heat = minf(TEA_MOST, maxf(tea_heat, degrees))
	tea_heat_time = minf(TEA_TIME_MOST, maxf(tea_heat_time, seconds))
	return true


## Something cold eaten or drunk (a handful of snow): the body's warmth drops by `amount` at
## once (not while the body does not feel the cold); false when it changes nothing.
func chill(amount: float) -> bool:
	if amount <= 0.0 or not cold:
		return false
	warmth = maxf(0.0, warmth - amount)
	return true


## A tea that drives sleep off gives `amount` of energy back at once; false when there is less than half a point of
## room for it, the body rested.
func wake_up(amount: float) -> bool:
	if amount <= 0.0 or energy > MAX - 0.5:
		return false
	energy = minf(MAX, energy + amount)
	return true


## A tea that gives strength: for `seconds` work, swimming and jumps cost `share` less
## stamina and being weak (_weak) does not lower its most; stamina fills to its most now.
## Another one does not add up; false when it changes nothing.
func invigorate(share: float, seconds: float) -> bool:
	if share <= 0.0 or seconds <= 0.0:
		return false
	var had := stamina >= MAX - 0.5 and vigor >= share - 0.01 and vigor_time >= seconds - 0.5
	vigor = clampf(maxf(vigor, share), 0.0, VIGOR_MOST)
	vigor_time = minf(TEA_TIME_MOST, maxf(vigor_time, seconds))
	stamina = maxf(stamina, stamina_cap())
	return not had


## A strong drink (an item's `strong`) adds `strength` mugs to what is drunk, up to
## DRUNK_MOST; true when that makes the walk sway (past DRUNK_SWAY) and it did not before.
func drink_strong(strength: float) -> bool:
	if strength <= 0.0:
		return false
	var was := sway > 0.0
	drunk = minf(DRUNK_MOST, drunk + strength)
	sway = maxf(0.0, (drunk - DRUNK_SWAY) / DRUNK_FADE)
	return sway > 0.0 and not was


## Falls ill with illness `id` (Illnesses) for `seconds`: satiety goes `hunger` times
## faster and stamina costs `effort` times more until it passes; one with a `chill` (a cold)
## instead makes the air feel that many degrees colder, held beside the other (cold_illness),
## its own hunger and effort unused. Ill again with the same kind, the time adds up (to
## SICK_MOST) and the stronger holds; false with illnesses off.
func fall_ill(id: String, seconds: float, hunger: float, effort: float, chill := 0.0) -> bool:
	if not illnesses or seconds <= 0.0:
		return false
	if chill > 0.0:
		if cold_sick <= 0.0 or chill >= sick_chill:
			cold_illness = id
			sick_chill = chill
		cold_sick = minf(SICK_MOST, cold_sick + seconds)
		damp = 0.0
		return true
	if sick <= 0.0:
		illness = ""
	# One the body does not mend with (`heals`) holds over the others, which add what they cost to it.
	var mends := bool(Illnesses.get_record(id).get("heals", true))
	var venom := not mends or not ill_heals()
	if sick <= 0.0 or not mends or (not venom and hunger + effort >= sick_hunger + sick_effort):
		illness = id
	if sick <= 0.0 or venom or hunger + effort >= sick_hunger + sick_effort:
		sick_hunger = maxf(maxf(1.0, hunger), sick_hunger if venom else 1.0)
		sick_effort = maxf(maxf(1.0, effort), sick_effort if venom else 1.0)
	sick = minf(SICK_MOST, sick + seconds)
	return true


## Whether any illness holds now (the other or a chill one).
func ill() -> bool:
	return sick > 0.0 or cold_sick > 0.0


## Takes `share` of each illness's time left off (a herbal tea); false when not ill.
func cure(share: float) -> bool:
	if not ill() or share <= 0.0:
		return false
	var keep := 1.0 - clampf(share, 0.0, 1.0)
	sick *= keep
	cold_sick *= keep
	if sick < 1.0:
		_well()
	if cold_sick < 1.0:
		_cold_well()
	return true


## Every illness is over.
func get_well() -> void:
	_well()
	_cold_well()


## The illness without a chill is over.
func _well() -> void:
	illness = ""
	sick = 0.0
	sick_hunger = 1.0
	sick_effort = 1.0


## The chill illness (a cold) is over.
func _cold_well() -> void:
	cold_illness = ""
	cold_sick = 0.0
	sick_chill = 0.0


## Adds `seconds` of calm (a tea drunk), up to CALM_MAX.
func calm_down(seconds: float) -> void:
	calm = clampf(calm + seconds, 0.0, CALM_MAX)


## A fall of `levels` levels hurts past FALL_SAFE, half as much into shallow water
## (`soft`); returns the health it took (none with `falls` off).
func fall(levels: float, soft := false) -> float:
	if not falls or not harm:
		return 0.0
	var hurt := maxf(0.0, levels - FALL_SAFE) * FALL_PER_LEVEL * (0.5 if soft else 1.0)
	_hurt(hurt, "fall")
	return hurt


## The pace the body allows: slower when tired or with no energy left, and with an illness that slows (its `pace`).
func speed_factor() -> float:
	return (TIRED_PACE if stamina < TIRED or energy <= 0.0 else 1.0) * ill_pace()


## The share of its pace the illness that holds leaves (its record's `pace`), 1 when well.
func ill_pace() -> float:
	return float(Illnesses.get_record(illness).get("pace", 1.0)) if sick > 0.0 else 1.0


## Whether the body mends by itself with the illness that holds (its record's `heals`: not with a viper's venom).
func ill_heals() -> bool:
	return sick <= 0.0 or bool(Illnesses.get_record(illness).get("heals", true))


## Lies down to sleep (`on`) or wakes; "" or why not ("rested": not sleepy enough).
func sleep(on: bool) -> String:
	if on and not asleep and not sleepy():
		return "rested"
	if on != asleep:
		slept_well = 0.0
		purred = false
		scented = false
	asleep = on
	return ""


## Whether the body may fall asleep: its energy under SLEEP_BELOW.
func sleepy() -> bool:
	return energy < SLEEP_BELOW


func is_dead() -> bool:
	return health <= 0.0


## A gentle death for the test of dying: health 1, and food, water, warmth, energy and
## stamina at their least, so the body is dead in a few seconds of hunger, thirst and
## cold (a body that cannot be harmed, `harm` off, does not die).
func slow_death() -> void:
	health = 1.0
	extra = 0.0
	extra_time = 0.0
	mending = 0.0
	satiety = 0.0
	water = 0.0
	energy = 0.0
	stamina = 0.0
	warmth = 0.0
	asleep = false


## A fresh body after death, at `share` of full health.
func revive(share: float) -> void:
	health = most * share
	stamina = MAX
	extra = 0.0
	extra_time = 0.0
	satiety = maxf(satiety, HUNGRY + 10.0)
	water = maxf(water, THIRSTY + 10.0)
	energy = maxf(energy, SLEEPY + 10.0)
	asleep = false
	warmth = maxf(warmth, COMFORT)
	wet = 0.0
	mending = 0.0
	visions = 0.0
	spores = 0.0
	calm = 0.0
	masked = 0.0
	tea_heat = 0.0
	tea_heat_time = 0.0
	vigor = 0.0
	vigor_time = 0.0
	rested = 0.0
	slept_well = 0.0
	dishes = {}
	table = 0.0
	table_dishes = 0
	drunk = 0.0
	sway = 0.0
	damp = 0.0
	get_well()
	hurt_by = ""


func to_dict() -> Dictionary:
	return {"health": health, "satiety": satiety, "water": water, "energy": energy, "stamina": stamina, "warmth": warmth, "wet": wet,
		"mending": mending, "mend_rate": mend_rate, "visions": visions, "spores": spores, "calm": calm, "masked": masked, "extra": extra, "extra_time": extra_time,
		"tea_heat": tea_heat, "tea_heat_time": tea_heat_time, "vigor": vigor, "vigor_time": vigor_time,
		"rested": rested, "slept_well": slept_well, "dishes": dishes.duplicate(),
		"illness": illness, "sick": sick, "sick_hunger": sick_hunger, "sick_effort": sick_effort, "cold_illness": cold_illness, "cold_sick": cold_sick, "sick_chill": sick_chill, "damp": damp, "drunk": drunk}


func from_dict(d: Dictionary) -> void:
	# The most is not known yet (the skills give it): set_most cuts health back later.
	health = clampf(float(d.get("health", MAX)), 1.0, MAX + MOST_ADDED)
	satiety = clampf(float(d.get("satiety", satiety)), 0.0, MAX)
	water = clampf(float(d.get("water", water)), 0.0, MAX)
	energy = clampf(float(d.get("energy", energy)), 0.0, MAX)
	stamina = clampf(float(d.get("stamina", MAX)), 0.0, MAX)
	warmth = clampf(float(d.get("warmth", COMFORT)), 0.0, MAX)
	wet = clampf(float(d.get("wet", 0.0)), 0.0, 1.0)
	mending = clampf(float(d.get("mending", 0.0)), 0.0, MAX)
	mend_rate = maxf(0.0, float(d.get("mend_rate", 0.0)))
	visions = clampf(float(d.get("visions", 0.0)), 0.0, VISIONS_MAX)
	spores = clampf(float(d.get("spores", 0.0)), 0.0, SPORES_MAX)
	calm = clampf(float(d.get("calm", 0.0)), 0.0, CALM_MAX)
	masked = clampf(float(d.get("masked", 0.0)), 0.0, MASKED_MOST)
	tea_heat = clampf(float(d.get("tea_heat", 0.0)), 0.0, TEA_MOST)
	tea_heat_time = clampf(float(d.get("tea_heat_time", 0.0)), 0.0, TEA_TIME_MOST)
	vigor = clampf(float(d.get("vigor", 0.0)), 0.0, VIGOR_MOST)
	vigor_time = clampf(float(d.get("vigor_time", 0.0)), 0.0, TEA_TIME_MOST)
	if tea_heat_time <= 0.0:
		tea_heat = 0.0
	if vigor_time <= 0.0:
		vigor = 0.0
	rested = clampf(float(d.get("rested", 0.0)), 0.0, RESTED_MOST)
	slept_well = clampf(float(d.get("slept_well", 0.0)), 0.0, 1.0)
	dishes = {}
	var ate: Variant = d.get("dishes", {})
	if ate is Dictionary:
		for id: Variant in ate:
			if id is String and (ate[id] is float or ate[id] is int) and float(ate[id]) > 0.0:
				dishes[id] = minf(TABLE_MOST, float(ate[id]))
	_set_table()
	extra = clampf(float(d.get("extra", 0.0)), 0.0, EXTRA_MAX)
	extra_time = clampf(float(d.get("extra_time", 0.0)), 0.0, 1800.0)
	if extra_time <= 0.0:
		extra = 0.0
	illness = str(d.get("illness", ""))
	sick = clampf(float(d.get("sick", 0.0)), 0.0, SICK_MOST)
	sick_hunger = clampf(float(d.get("sick_hunger", 1.0)), 1.0, 5.0)
	sick_effort = clampf(float(d.get("sick_effort", 1.0)), 1.0, 5.0)
	cold_illness = str(d.get("cold_illness", ""))
	cold_sick = clampf(float(d.get("cold_sick", 0.0)), 0.0, SICK_MOST)
	sick_chill = clampf(float(d.get("sick_chill", 0.0)), 0.0, 20.0)
	damp = clampf(float(d.get("damp", 0.0)), 0.0, 3600.0)
	if sick <= 0.0:
		_well()
	if cold_sick <= 0.0:
		_cold_well()
	var was_drunk: Variant = d.get("drunk", 0.0)
	drunk = clampf(float(was_drunk), 0.0, DRUNK_MOST) if (was_drunk is float or was_drunk is int) and is_finite(float(was_drunk)) else 0.0
	sway = maxf(0.0, (drunk - DRUNK_SWAY) / DRUNK_FADE)
