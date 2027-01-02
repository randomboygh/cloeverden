extends "res://src/shared/game/player/character_needs.gd"
## The one who plays, as the rules see them (plan/design/character.md): the bag
## (Inventory) and the body's state (Vitals), what the load and tiredness do to the
## pace, what actions cost, eating, throwing things away, what this life has done (for
## the death screen's statistics), and death: the bag's
## contents stay on the spot in a sack and the character lies dead until brought back
## at a respawn point. The death is kept in the save. A character new to the world starts
## with the bag of the start (Starts). The rules in src/shared/game/ take
## a character as `who`; where it stands, what its hands hold and how it speaks to the
## player its owner fills in by extending this (on the client
## src/client/game/character.gd).
##
## A chain of parts (character_base ← character_lights ← character_hazards ← character_needs ←
## character): this last one runs the body's state each frame (update) and holds death, the sack,
## the grave and coming back (die, revive, find_respawns), and the save (to_dict, also the
## network state; from_dict).

const Outfits := preload("res://src/shared/game/player/outfits.gd")


## Runs the body's state for `delta` seconds and sets the pace of the body.
func update(delta: float) -> void:
	if is_dead():
		return
	if born < 0.0:
		born = _now()
	var p := position
	var stride := Vector2(p.x - _last_at.x, p.z - _last_at.z).length() if _last_at.is_finite() else 0.0
	if stride < STRIDE_MAX:
		note("walked", stride)
	_last_at = p
	follow_pace(delta)
	# The body runs in short steps, so a long frame drowns or heals as short ones would.
	var share := inventory.load_share() if inventory.heavy else 0.0
	vitals.set_most(Vitals.MAX + skills.health_bonus())
	var was := vitals.health
	if vitals.asleep:
		vitals.sleep_rate = sleep_rate(p)
		if sleeps_well(p):
			vitals.slept_well += clock.days(delta)
		if in_fairy_ring(p) and vitals.visions < RING_DREAMS:
			vitals.see_visions(RING_DREAMS - vitals.visions)
	# The spot is asked of the world again only in another cell, after a bump or every SPOT_EVERY.
	var cell := Vector3i(floori(p.x / CELL), floori(p.y / CELL), floori(p.z / CELL))
	_spot_wait -= delta
	var look: bool = _spot_wait <= 0.0 or cell != _spot_cell or (body != null and body.bumped.is_finite())
	if look:
		_spot_cell = cell
		_spot_wait = SPOT_EVERY
		_spot_seat = placed.seat_near(p) if placed != null else 1.0
	vitals.rest_rate = (_spot_seat if placed != null else 1.0) * music_rest if stride < STILL else 1.0
	vitals.rest_rate *= ash_rest
	# Walking into the weather tires (Vitals.TOIL_COST): by how much it holds the body back.
	var toil := 0.0
	if stride >= STILL and body.move_input.length() > 0.1 and not body.swimming:
		toil = clampf((1.0 - body.weather_scale) / (1.0 - Body.WEATHER_FLOOR), 0.0, 1.0)
	walk_toil = toil
	vitals.air_most = Vitals.AIR * (1.0 + skills.share_of("swim"))
	var left := delta
	while left > 0.0:
		var d := minf(left, VITALS_STEP)
		vitals.step(d, clock.days(d), body.swimming, share, toil, body.under())
		left -= d
	_warm_wait += delta
	_warm_days += clock.days(delta)
	if _warm_wait >= WARM_EVERY:
		_spoil(p, _warm_days)
		_warm(p, _warm_days, _warm_wait)
		_rain_into_bag(p, _warm_wait)
		# A skill left unused fades very slowly, only while the character is in the world.
		skills.rest(_warm_days)
		# The looks follow the life lived: the build, the sun's tan, the hair and a beard.
		var sun := 0.0
		if clock != null and not _roofed(p):
			sun = clock.daylight() * lerpf(1.0, Warmth.SHADE_CLOUDED, clampf(clock.clouds, 0.0, 1.0))
		LooksLife.step(self, _warm_days, sun)
		_warm_wait = 0.0
		_warm_days = 0.0
	if vitals.asleep:
		if vitals.health < was - 0.5 or body.swimming:
			vitals.sleep(false)
			say("[you_woke_up]")
		elif vitals.energy >= vitals.MAX and clock.daylight() > 0.5:
			# Woken by itself after a good night: a rested morning (Vitals.RESTED_DAYS of game time).
			var per_second: float = clock.days(1.0)
			var purred := vitals.purred
			var scented := vitals.scented
			var good := vitals.wake_rested(Vitals.RESTED_DAYS / per_second if per_second > 0.0 else 0.0)
			vitals.sleep(false)
			say(("[rested_morning_scent]" if scented else "[rested_morning_cat]" if purred else "[rested_morning]") if good else "[you_slept_well]")
	_endure(delta)
	if steed == 0 and (carries != 0 or inventory.heavy and share >= CARRY_FROM) and stride > STILL and stride < STRIDE_MAX:
		skills.gain("carry", delta * (CARRY_OVER if share > 1.0 else 1.0))
	body.load_scale = load_pace()
	body.wheels = steed_cart
	fit_worn(body)
	body.swim_scale = skills.boost("swim")
	var held_up := buoyed()
	vitals.swim_effort = skills.effort("swim") * (1.0 - held_up) if steed == 0 else 0.0
	vitals.floats = held_up > 0.0
	body.vessel = vessel_pace()
	body.windage = windage()
	body.hull = hull()
	# Swimming somewhere, or rowing, is the work of the skill of swimming.
	if (body.swimming and steed == 0 or riding != "") and stride > STILL and stride < STRIDE_MAX:
		skills.gain("swim", delta)
	if body.jumped:
		note("jumps")
		if not body.air_jumps:
			vitals.spend("jump")
	_burn_wait = maxf(0.0, _burn_wait - delta)
	if look and placed != null and _burn_wait <= 0.0:
		_touch_fire(p)
	if look and _burn_wait <= 0.0:
		_touch_hot(p)
	if wildfire != null and _burn_wait <= 0.0:
		_touch_wildfire(p)
	_prick_wait = maxf(0.0, _prick_wait - delta)
	if look and _prick_wait <= 0.0:
		_touch_spines(p)
	_burn_light(delta)
	_fall(p, delta, stride >= STRIDE_MAX)
	_forget_old_sacks()
	# Not on land not made yet: the sack would have no ground to lie on and be lost.
	if vitals.is_dead() and (world == null or world.chunk_at(floori(p.x / CELL), floori(p.z / CELL)) != null):
		die()


## The sacks whose SACK_DAYS have passed are no longer marked on the maps (the world
## takes them off the ground where it holds their chunk, WorldActions.expire_sacks).
func _forget_old_sacks() -> void:
	if clock == null or sacks.is_empty():
		return
	var now: float = clock.now()
	var gone := false
	for i in range(sacks.size() - 1, -1, -1):
		if i < sack_ends.size() and sack_ends[i] <= now:
			sacks.remove_at(i)
			sack_ends.remove_at(i)
			gone = true
	if gone:
		state_changed.emit()


## The sack lying at `at` is gone (taken back whole, or its time is up): the maps no
## longer mark it.
func forget_sack(at: Vector3) -> void:
	for i in range(sacks.size() - 1, -1, -1):
		if sacks[i].distance_to(at) < 0.01:
			sacks.remove_at(i)
			if i < sack_ends.size():
				sack_ends.remove_at(i)
			state_changed.emit()


## Sack `i` of `sacks` lies at `to` now, taken on from where nobody gets to it (Sacks): the maps and the
## death screen follow it.
func sack_lies(i: int, to: Vector3) -> void:
	var last: Variant = death.get("sack")
	if last is Array and last.size() == 3 and Vector3(last[0], last[1], last[2]).distance_to(sacks[i]) < 0.01:
		death.sack = [to.x, to.y, to.z]
	sacks[i] = to
	state_changed.emit()


## What the cross where the sack of death `d` (see `death`) lay says of the one who died,
## once the sack is gone (Placed.put_grave): {"name" (their player's, "" none), "cause",
## "day", "days" lived, "life": the counts of `life` above 0}.
func grave_of(d: Dictionary) -> Dictionary:
	var called: Variant = get("player_name")
	var lived: Dictionary = d.get("life", {})
	var counts := {}
	for k: String in lived:
		if k != "days" and float(lived[k]) > 0.0:
			counts[k] = roundf(float(lived[k]))
	return {"name": str(called) if called != null else "", "cause": d.get("cause", ""), "day": d.get("day", 0),
		"days": snappedf(float(lived.get("days", 0.0)), 0.001), "life": counts}


## Health is gone: the bag's things stay in a sack where the character fell, with what they wore or nothing
## at all as the world's rule says (Rules.death_loss); with no sack to leave a cross stands there at once
## (Placed.put_grave). The character lies dead until revive().
func die() -> void:
	var at := position
	# The vessel ridden stays where it floats.
	riding = ""
	vessel = 0
	seat = 0
	var loss: String = rules.death_loss if rules != null else "bag"
	var stacks: Array = []
	var fell_in := {}
	if loss != "nothing":
		dying.emit()
		stacks = inventory.take_all()
	if loss == "all" and not inventory.gear.is_empty():
		fell_in = {"gear": inventory.gear.duplicate(), "dyes": inventory.gear_dyes()}
		# What was worn lies first, so it is back on its owner before the bag fills (ActionsGather._take).
		stacks = inventory.strip() + stacks
	var lived := maxf(0.0, _now() - born) if born >= 0.0 else 0.0
	var summary := life.duplicate()
	summary.days = lived
	var sack: Variant = null
	var grave := grave_of({"life": summary, "cause": vitals.hurt_by, "day": clock.day})
	if not stacks.is_empty():
		var ends: float = clock.now() + SACK_DAYS
		# Whose it is, till when only they and their team take it (may_take_sack) and what of it they
		# wore; the cross leaves these out (expire_sacks).
		var kept := grave.duplicate()
		var own: Variant = get("id")
		if own is int and own != 0:
			kept.by = own
			kept.safe = clock.now() + clock.days(SACK_SAFE)
		if not fell_in.is_empty():
			kept.worn = fell_in.gear.values()
		sack = lay(Items.SACK, stacks, ends, kept)
		sacks.append(sack)
		sack_ends.append(ends)
	elif placed != null:
		# Nothing to leave in a sack: the cross stands at once, beside the body.
		placed.put_grave(at, grave, [self], int(get("id")) if get("id") is int else 0)
	deaths += 1
	fell_at = at
	death = {
		"life": summary,
		"deaths": deaths,
		"best": best_days,
		"cause": vitals.hurt_by,
		"day": clock.day,
		"time": clock.time_of_day,
		"at": [at.x, at.y, at.z],
		"sack": [sack.x, sack.y, sack.z] if sack is Vector3 else null,
		"sack_days": SACK_DAYS,
		"lost": stacks.map(func(st: Array) -> Array: return [st[0], st[1]]),
		"loss": loss,
	}
	if not fell_in.is_empty():
		death.worn = fell_in
	body.velocity_y = 0.0
	best_days = maxf(best_days, lived)
	_fell()
	state_changed.emit()


## The owner's part of a death (on the client: the body is no longer drawn).
func _fell() -> void:
	pass


## The places the character may come back at, best first, as [title, position in
## world units]: their bed, the fires of theirs and of their team (respawns), then the
## spawn's campfire.
func respawn_points() -> Array:
	return respawns + [["[at_the_starting_campfire]", home]]


## Finds the places the character may come back at (respawns) among the things of `camp`
## (Placed) with the teams `teams` (Teams, null for none): the last bed they set down
## first (they come back lying in it; not a tent, Placed.is_shelter), then the last fire they made themselves, then
## the last of each member of their team, at most RESPAWNS_MAX; a fire put out counts
## too. True when the list changed.
func find_respawns(camp, teams) -> bool:
	var me: Variant = get("id")
	var id: int = me if me is int else 0
	var out: Array = []
	var seen := {}
	var bed: Array = []
	var beds: Array = camp.beds
	for i in range(beds.size() - 1, -1, -1):
		if beds[i].get("by") == id and not camp.is_shelter(beds[i]):
			bed = ["[at_your_bed]", camp.lying_spot(beds[i])]
			break
	# The role lists keep the order of `things` (audit GAME-109: not every thing).
	var fires: Array = camp.fires
	for i in range(fires.size() - 1, -1, -1):
		var e: Dictionary = fires[i]
		if not e.has("by") or seen.has(e.by):
			continue
		var by: int = e.by
		if by != id and (teams == null or not teams.together(by, id)):
			continue
		seen[by] = true
		var title := "[at_your_campfire]" if by == id else Lang.line("[at_s_campfire]", [str(teams.names.get(by, "?"))])
		var at: Vector3 = camp.stand_by(e)
		if by == id:
			out.push_front([title, at])
		else:
			out.append([title, at])
	if not bed.is_empty():
		out.push_front(bed)
	out.resize(mini(out.size(), RESPAWNS_MAX))
	if out == respawns:
		return false
	respawns = out
	return true


## Brings the dead character back at `at` (world units) with part of their health.
func revive(at: Vector3) -> void:
	death = {}
	life = {}
	going = Vector3.INF
	born = _now()
	_last_at = Vector3.INF
	forget_fall()
	vitals.revive(REVIVE_HEALTH)
	body.velocity_y = 0.0
	_came_back(at)
	state_changed.emit()


## Puts the body at `at` (world units; a vessel launched or left, ActionsBoat).
func move_to(at: Vector3) -> void:
	_came_back(at)


## How the character died, for the death screen: a title and a line under it.
static func cause_text(cause: String) -> Array:
	if cause.begins_with("player:"):
		var by := cause.substr(7)
		return ["[you_were_killed]", Lang.line("[player]", [by]) if by != "" else "[another_player]"]
	if cause.begins_with("animal:"):
		var spec: Dictionary = AiRules.SPECIES.get(cause.substr(7), {})
		return ["[an_animal_mauled_you]", str(spec.get("title", ""))]
	if cause.begins_with("plant:"):
		return ["[you_were_pricked_to_death]", str(Plants.BY_ID.get(cause.substr(6), {}).get("title", ""))]
	match cause:
		"hunger":
			return ["[you_died]", "[of_hunger]"]
		"water":
			return ["[you_drowned]", "[you_ran_out_of_strength]"]
		"fire":
			return ["[you_burned]", "[in_the_campfires_flames]"]
		"cold":
			return ["[you_froze]", "[a_night_without_fire_or]"]
		"thirst":
			return ["[you_died]", "[of_thirst]"]
		"fall":
			return ["[you_crashed]", "[fell_from_a_great_height]"]
	return ["[you_perished]", ""]


## What acts on the body now, for the person tab's state (Protocol.EFFECTS): the timed
## effects of Vitals (whole seconds left, their strength), the sleep's pace, the weather's
## parts (felt), the toil of walking into it, what gave each timed effect (sources) and
## the illness ([id, seconds left, hunger and effort in hundredths], [] when well), the seconds
## left of a rested morning (Vitals.rested), of a hearty table (Vitals.table), how many different
## dishes it counts (Vitals.table_dishes), the chill taken towards a cold (Vitals.damp, whole
## seconds), the chill illness held beside the other ([id, seconds left, degrees], [] none) and the seconds left of a scent
## that hides one from beasts (Vitals.masked).
## Rounded, so it changes about once a second.
func effects_now() -> Array:
	var v := vitals
	var weather := []
	if felt.size() == FELT_PARTS:
		weather = [roundi(felt[0]), roundi(felt[1]), roundi(felt[2]), felt[3], roundi(felt[4]), felt[5], roundi(felt[6])]
	return [ceili(v.extra_time) if v.extra > 0.0 else 0, roundi(v.tea_heat), ceili(v.tea_heat_time), roundi(v.vigor * 100.0),
		ceili(v.vigor_time), ceili(v.calm), roundi(v.mending), ceili(v.mending / v.mend_rate) if v.mending > 0.0 and v.mend_rate > 0.0 else 0,
		snappedf(v.sleep_rate, 0.1), weather, roundi(walk_toil * 100.0), sources.duplicate(),
		[v.illness, ceili(v.sick), roundi(v.sick_hunger * 100.0), roundi(v.sick_effort * 100.0)] if v.sick > 0.0 else [],
		ceili(v.rested), ceili(v.table), v.table_dishes, ceili(v.damp),
		[v.cold_illness, ceili(v.cold_sick), roundi(v.sick_chill)] if v.cold_sick > 0.0 else [], ceili(v.masked)]


## Takes what effects_now gave (the client's copy): an entry of the wrong kind is left out.
func take_effects(a: Array) -> void:
	if a.size() < 12:
		return
	for i in 9:
		if not (a[i] is int or a[i] is float):
			return
	var v := vitals
	v.extra_time = float(a[0])
	v.tea_heat = float(a[1])
	v.tea_heat_time = float(a[2])
	v.vigor = float(a[3]) / 100.0
	v.vigor_time = float(a[4])
	v.calm = float(a[5])
	v.mending = float(a[6])
	v.mend_rate = v.mending / float(a[7]) if float(a[7]) > 0.0 else 0.0
	v.sleep_rate = float(a[8])
	felt = a[9] if a[9] is Array and a[9].size() == FELT_PARTS else []
	walk_toil = float(a[10]) / 100.0 if a[10] is int or a[10] is float else 0.0
	sources = {}
	if a[11] is Dictionary:
		for k: Variant in a[11]:
			if a[11][k] is String:
				sources[str(k)] = a[11][k]
	v.fireside = sources.has("fireside")
	v.bathing = sources.has("bath")
	v.bath_rest = sources.get("bath") == "rest"
	v.get_well()
	var ill: Variant = a[12] if a.size() > 12 else []
	if ill is Array and ill.size() == 4 and ill[0] is String and (ill[1] is int or ill[1] is float) \
			and (ill[2] is int or ill[2] is float) and (ill[3] is int or ill[3] is float):
		v.illness = ill[0]
		v.sick = float(ill[1])
		v.sick_hunger = float(ill[2]) / 100.0
		v.sick_effort = float(ill[3]) / 100.0
	var rested: Variant = a[13] if a.size() > 13 else 0
	v.rested = clampf(float(rested), 0.0, Vitals.RESTED_MOST) if rested is int or rested is float else 0.0
	var table: Variant = a[14] if a.size() > 14 else 0
	v.table = clampf(float(table), 0.0, Vitals.TABLE_MOST) if table is int or table is float else 0.0
	var dishes: Variant = a[15] if a.size() > 15 else 0
	v.table_dishes = clampi(int(dishes), 0, 99) if dishes is int or dishes is float else 0
	var damp: Variant = a[16] if a.size() > 16 else 0
	v.damp = clampf(float(damp), 0.0, 3600.0) if damp is int or damp is float else 0.0
	var cold: Variant = a[17] if a.size() > 17 else []
	if cold is Array and cold.size() == 3 and cold[0] is String and (cold[1] is int or cold[1] is float) \
			and (cold[2] is int or cold[2] is float):
		v.cold_illness = cold[0]
		v.cold_sick = clampf(float(cold[1]), 0.0, Vitals.SICK_MOST)
		v.sick_chill = clampf(float(cold[2]), 0.0, 20.0)
	var masked: Variant = a[18] if a.size() > 18 else 0
	v.masked = clampf(float(masked), 0.0, Vitals.MASKED_MOST) if masked is int or masked is float else 0.0


## The looks `asked` the player comes into the world with (ServerList.player_looks; anything from a socket) go to a new character,
## to one saved before there were looks, and to one of looks picked earlier: a character looks the same in every world once
## the player changed it («Персонаж»), and what its life has made of its looks since stays otherwise.
func take_looks(asked: Variant) -> void:
	var at := Looks.picked_at(asked)
	if looks.is_empty() or at > looks_at:
		looks = Looks.picked(asked)
		looks_at = at
		looks_life = {}


## The death and this life's statistics, kept in the player's save (see SaveGame.track).
func to_dict() -> Dictionary:
	return {"death": death.duplicate(true), "life": life.duplicate(), "born": born, "deaths": deaths,
		"best_days": best_days, "sacks": sacks.map(func(p: Vector3) -> Array: return [p.x, p.y, p.z]),
		"sack_ends": Array(sack_ends).map(func(t: float) -> Variant: return t if is_finite(t) else null),
		"fell_at": [fell_at.x, fell_at.y, fell_at.z] if fell_at.is_finite() else null,
		"burning": burning.duplicate(true), "riding": riding, "vessel": vessel, "seat": seat,
		"looks": looks.duplicate(), "looks_at": looks_at, "looks_life": looks_life.duplicate(),
		"inks": inks.duplicate(), "outfits": outfits.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	life = {}
	var saved_life: Variant = d.get("life")
	if saved_life is Dictionary:
		for k: Variant in saved_life:
			life[str(k)] = float(saved_life[k])
	inks = {}
	var begun: Variant = d.get("inks")
	if begun is Dictionary:
		for k: Variant in begun:
			var id := Items.canon(str(k))
			if Items.has(id) and (begun[k] is int or begun[k] is float):
				inks[id] = clampi(int(begun[k]), 0, int(Items.get_item(id).get("ink", {}).get("points", 1)) - 1)
	outfits = Outfits.clean(d.get("outfits"))
	born = float(d.get("born", -1.0))
	burning = {}
	var lit: Variant = d.get("burning")
	if lit is Dictionary:
		for k: Variant in lit:
			var id := Items.canon(str(k))
			if Items.has(id) and lit[k] is Array:
				burning[Items.get_item(id).id] = Array(lit[k]).map(func(t: Variant) -> float: return float(t))
	looks = Looks.clean(d.looks) if d.get("looks") is Dictionary and not d.looks.is_empty() else {}
	looks_at = Looks.picked_at({"at": d.get("looks_at")})
	looks_life = LooksLife.clean(d.get("looks_life"))
	riding = str(d.get("riding", ""))
	if riding != "":
		riding = Items.canon(riding)
		riding = riding if Items.has(riding) else ""
	vessel = int(d.get("vessel", 0)) if riding != "" else 0
	seat = clampi(int(d.get("seat", 0)), 0, 1) if riding != "" else 0
	deaths = int(d.get("deaths", 0))
	best_days = float(d.get("best_days", 0.0))
	var fell: Variant = d.get("fell_at")
	fell_at = Vector3(fell[0], fell[1], fell[2]) if fell is Array and fell.size() == 3 else Vector3.INF
	sacks.clear()
	sack_ends.clear()
	var ends: Variant = d.get("sack_ends", [])
	var saved_sacks: Variant = d.get("sacks", [])
	for k in (saved_sacks.size() if saved_sacks is Array else 0):
		var p: Variant = saved_sacks[k]
		if p is Array and p.size() == 3:
			sacks.append(Vector3(float(p[0]), float(p[1]), float(p[2])))
			var t: Variant = ends[k] if ends is Array and k < ends.size() else null
			sack_ends.append(float(t) if t is float or t is int else INF)
	var saved: Variant = d.get("death")
	death = {}
	if saved is Dictionary and not saved.is_empty():
		death = saved.duplicate(true)
		# Counts come back from JSON as floats.
		var lost := []
		for st: Variant in death.lost if death.get("lost") is Array else []:
			if st is Array and st.size() >= 2 and Items.has(Items.canon(str(st[0]))):
				lost.append([Items.canon(str(st[0])), int(st[1])])
		death.lost = lost
		var fell_in: Variant = death.get("worn")
		if not (fell_in is Dictionary and fell_in.get("gear") is Dictionary and fell_in.get("dyes") is Dictionary):
			death.erase("worn")


## Sets on body `b` what is worn does to its going: on the feet (Items `snow_walk`: snowshoes; `skate`, `skate_land`:
## skates; `wade_walk`: rubber boots), and a swimming vest (buoyed): here in update, and on the client by Main for its own body.
func fit_worn(b) -> void:
	var feet: Dictionary = Items.get_item(inventory.gear.feet) if Items.has(inventory.gear.get("feet", "")) else {}
	b.snow_grip = float(feet.get("snow_walk", 0.0))
	b.skate = float(feet.get("skate", 0.0))
	b.skate_land = float(feet.get("skate_land", 1.0))
	b.wade_grip = float(feet.get("wade_walk", 0.0))
	b.floats_up = Body.BUOYED if buoyed() > 0.0 else 0.0


## The share of the strength swimming costs what is worn on the body takes off (Items `buoys`: a swimming vest), 0
## for nothing that holds one up.
func buoyed() -> float:
	var on: String = inventory.gear.get("body", "")
	return float(Items.get_item(on).get("buoys", 0.0)) if Items.has(on) else 0.0
