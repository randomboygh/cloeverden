extends RefCounted
## What the people notice of the living world around them, for their knowledge (the
## knowledge book, decision 200; Knowledge.note): the animals near a player are seen, those
## running from them fled; the trees, bushes and herbs near their feet are seen. Each player
## looks round every EVERY seconds from when they came, only near themselves, never over the
## map, and at the herbs, by far the dearest part, a few columns a step (Look, _look_on).
## What is done to them (killed, bitten, tamed, gathered) the actions and the
## animals tell by their `met` and `bit` signals, which the session passes on here. The
## events of their lives that open the book's articles (Knowledge.EVENTS: the first night,
## hunger, thirst, cold, wet clothes, rain, snow, a wound, tiredness, a death, a campfire or a
## station had, autumn, winter, a fossil had, an insect had, a storm, thin ice cracking underfoot, the signs of rain or a weather vane had) are looked at in the same beat.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Items := preload("res://src/shared/content/items.gd")
const Vitals := preload("res://src/shared/game/player/vitals.gd")
const Places := preload("res://src/shared/game/player/places.gd")
const HeatLightning := preload("res://src/shared/game/nature/heat_lightning.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")

const CELL := WorldData.CELL

## Seconds between two looks.
const EVERY := 1.0
## How near an animal is seen, in world units.
const SEE := 10.0
## The daylight under which it is night, the wetness of clothes that counts as wet, the share
## of health under which one is hurt.
const NIGHT := 0.25
const WET := 0.5
const HURT := 0.7
## A wind this strong (Clock.storm_wind: a thunderstorm, a blizzard) is a storm.
const STORM := 1.5
## A forest fire this near (cells) is seen.
const FIRE_NEAR := 24
## How far a rare phenomenon must have come (Calendar.wave) for one in its land to have met it.
const COME := 0.4
## How near a tree or a bush is seen, and a herb by the feet, in cells.
const TREES_NEAR := 6
const HERBS_NEAR := 2
## What grows in a column is dear to work out (Grass.plants_on), and the first column of a step takes as long as the next
## two or three together: the 25 of a look are taken HERBS_A_STEP at a time, HERBS_EVERY seconds apart, the last ones
## before the next look.
const HERBS_A_STEP := 9
const HERBS_EVERY := EVERY / 4.0
## One who stays near a column looks at its herbs again after this many looks: they seldom change.
const HERBS_AGAIN := 10


## A player's look round.
class Look extends RefCounted:
	## Seconds till the next one begins.
	var wait := 0.0
	## The columns whose herbs are still to be looked at, by the cell at the level of the feet, and the herbs found in the
	## others (id -> true).
	var herbs: Array[Vector3i] = []
	var found := {}
	## Those of the last looks (cell -> true), forgotten every HERBS_AGAIN looks, and how many looks there were.
	var lately := {}
	var looks := 0

	## Seconds till it has anything to do: till its next herbs, or, with none left, till the next one begins.
	func due() -> float:
		return wait - HERBS_EVERY * ceilf(herbs.size() / float(HERBS_A_STEP))


## Each player's Look, by the instance id of their Knowledge.
var _looks := {}
## Seconds since the looks were last gone on with, and after how many the first of them has anything to do.
var _gone_by := 0.0
var _due := 0.0
## How many of a Knowledge's `seen` items (by its instance id) were looked at, and the last, for the
## events of the things seen (campfire, station, fossil): `seen` keeps the order items came
## in, so only the new ones are looked at, not every item once a second (audit GAME-110).
var _looked := {}
## The items food rots into (_rotten) and the content they were found for.
var _rot := {}
var _rot_for = null


## `seconds` passed: every EVERY a player looks around (see the top). `session` gives
## the players, their workshops (with their Knowledge), the world and the animals.
func step(seconds: float, session) -> void:
	# Most steps have nothing to look at and only count the time, unless somebody has just come in.
	_gone_by += seconds
	if _gone_by < _due and _looks.size() == session.players.size():
		return
	var passed := _gone_by
	_gone_by = 0.0
	for i in session.players.size():
		var who = session.players[i]
		var knows = session.workshops[i].knowledge
		var look: Look = _looks.get(knows.get_instance_id())
		if look == null:
			look = Look.new()
			# What went by before they came is not theirs, or their looks would fall in with those of the others.
			look.wait = passed - seconds
			_looks[knows.get_instance_id()] = look
		if not _look_on(look, knows, session.world, passed) or who.is_dead():
			continue
		_animals(who, knows, session.wildlife)
		_plants(who, knows, session.world, look)
		_events(who, knows, session.clock)
		Places.look(who, knows, session.world, session.gen, session.placed)
		_phenomena(who, knows, session.world, session.clock)
		var meteorites = session.get("meteorites")
		for id: String in meteorites.met(who) if meteorites != null else []:
			if not knows.events.has(id):
				knows.note("events", id, "seen")
		var whales = session.get("whales")
		if not knows.events.has("whale") and whales != null and not whales.met(who).is_empty():
			knows.note("events", "whale", "seen")
		if not knows.events.has("thin_ice") and session.ice.on_thin(who):
			knows.note("events", "thin_ice", "seen")
		if not knows.events.has("path") and _on_path(who, session.world):
			knows.note("events", "path", "seen")
		if not knows.events.has("wildfire") and _fire_near(who, session.get("wildfire")):
			knows.note("events", "wildfire", "seen")
		var crews = session.get("crews")
		if not knows.events.has("crew") and crews != null and crews.involved(who):
			knows.note("events", "crew", "seen")
		if not knows.events.has("afloat") and who.get("vessel") is int and who.vessel != 0:
			knows.note("events", "afloat", "seen")
		var body = who.get("body")
		if not knows.events.has("climb") and body != null and body.climbing:
			knows.note("events", "climb", "seen")
	_due = EVERY
	for look: Look in _looks.values():
		_due = minf(_due, look.due())


## The rare phenomena that run (Calendar) and have come far enough are met by `who` in their biomes (anywhere for one
## that names none), under the open sky; one that brings animals (Phenomena.kinds_of) by seeing one of them (_animals),
## not by being where they come, and one that falls from the sky by seeing it fly or finding it (Meteorites.met). Noted once
## each by their id, which opens the article that names them.
static func _phenomena(who, knows, world, clock) -> void:
	if clock == null or clock.calendar.running.is_empty():
		return
	var p: Vector3 = who.position / CELL
	var at := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	for r: Array in clock.calendar.running:
		if knows.events.has(r[0]) or clock.calendar.wave(r[0], clock) < COME:
			continue
		var rec := Phenomena.get_record(r[0])
		if not Phenomena.kinds_of(rec).is_empty() or Phenomena.falls(rec):
			continue
		var lands := Phenomena.lands_of(rec)
		if (lands.is_empty() or lands.has(world.biome_at(at.x, at.z))) and not Places.roofed(world, at):
			knows.note("events", r[0], "seen")


## Whether a forest fire (Wildfire) burns within FIRE_NEAR cells of `who`.
static func _fire_near(who, fire) -> bool:
	if fire == null or fire.burning.is_empty():
		return false
	var p: Vector3 = who.position / CELL
	for col: Vector2i in fire.burning:
		if Vector2(col.x + 0.5 - p.x, col.y + 0.5 - p.z).length_squared() <= FIRE_NEAR * FIRE_NEAR:
			return true
	return false


## Whether `who` stands on a trodden path (a material some ground is trodden into, its `tread`).
static func _on_path(who, world) -> bool:
	var p: Vector3 = who.position / CELL
	var m: int = world.get_cell(floori(p.x), floori(p.y - 0.5), floori(p.z))
	return m > 0 and Mat.tread_to.has(m)


## The animals near `who` are seen, and with one that a rare phenomenon brought (Phenomena.BROUGHT) that is met.
func _animals(who, knows, wildlife) -> void:
	if wildlife == null:
		return
	var at: Vector3 = who.position
	var see2 := SEE * SEE
	for a in wildlife.animals:
		# Those far from every screen are not looked at (Wildlife.look_from keeps `near`).
		if a.gone or not a.near or a.owner >= 0 or a.state == "den":
			continue
		var d2: float = a.pos.distance_squared_to(at)
		if d2 > see2:
			continue
		knows.note("creatures", a.kind, "seen")
		for id: String in Phenomena.bringing(a.kind, wildlife.clock):
			knows.note("events", id, "seen")
		if a.state == "flee" and a.cause == "person":
			knows.note("creatures", a.kind, "fled")


## The events that pass and come again, the needs of the body, the night and the weather: event -> whether it is on now
## with `who`. The client asks them of its own copies too (BookHint: a line about the rain waits for the rain).
static func states(who, clock) -> Dictionary:
	var v = who.vitals
	var on := {
		"hungry": v.hunger and v.satiety < Vitals.HUNGRY,
		"thirsty": v.thirst and v.water < Vitals.THIRSTY,
		"cold": v.cold and v.warmth < Vitals.COLD,
		"wet": v.wet >= WET,
		"hurt": v.health < v.most * HURT,
		"tired": v.fatigue and v.energy < Vitals.SLEEPY,
		"ill": v.ill(),
	}
	if clock != null:
		var weather: Dictionary = clock.felt_at(clock.world, who.position)
		on["night"] = clock.daylight() < NIGHT and clock.eclipse <= 0.0
		on["rain"] = float(weather.get("rain", 0.0)) > 0.0
		on["snow"] = float(weather.get("snow", 0.0)) > 0.0
		on["storm"] = clock.storm_wind >= STORM
	return on


## The events of `who`'s life now (see the top), each noted once.
func _events(who, knows, clock) -> void:
	var ev := states(who, clock)
	ev["death"] = who.deaths > 0
	ev["skill"] = who.get("skills") != null and who.skills.total() > 0
	if clock != null:
		# The day after a night lived through (the milestone of «Первый день»).
		ev["dawn"] = not ev.night and knows.events.has("night")
		ev["autumn"] = clock.season == clock.AUTUMN
		ev["winter"] = clock.season == clock.WINTER
		# The signs of rain to come (Clock.rain_coming: smoke lying low, birds flying low; HeatLightning).
		ev["weather_signs"] = clock.rain_coming() or HeatLightning.plays(clock)
	for e: String in ev:
		if ev[e] and not knows.events.has(e):
			knows.note("events", e, "seen")
	if not knows.events.has("campfire") or not knows.events.has("station") or not knows.events.has("fossil") \
			or not knows.events.has("weather_signs") or not knows.events.has("spoiled") or not knows.events.has("insect") \
			or not knows.events.has("fish") or not knows.events.has("crossing"):
		var ids: Array = knows.seen.keys()
		var was: Array = _looked.get(knows.get_instance_id(), [0, ""])
		var from: int = was[0]
		# The knowledge read anew (from_dict): look at all of it again.
		if from > ids.size() or from > 0 and ids[from - 1] != was[1]:
			from = 0
		_looked[knows.get_instance_id()] = [ids.size(), ids[-1] if not ids.is_empty() else ""]
		for i in range(from, ids.size()):
			var id: String = ids[i]
			var item := Items.get_item(id)
			if Items.is_station(id):
				knows.note("events", "station", "seen")
			if item.get("fire", {}).get("here", false):
				knows.note("events", "campfire", "seen")
			if item.get("fossil", false):
				knows.note("events", "fossil", "seen")
			if item.get("vane", false):
				knows.note("events", "weather_signs", "seen")
			if item.get("insect", {}).get("here", false):
				knows.note("events", "insect", "seen")
			# What spoilt food turns into (_rotten) in the bag: the article on cellars.
			if _rotten().has(id):
				knows.note("events", "spoiled", "seen")
			if AiRules.CATCHES.has(id):
				knows.note("events", "fish", "seen")
			# Seeds of a crop that crosses (Plants.CROSSES, flowers): the article on crossing.
			if Plants.CROSSES.has(item.get("crop", "")):
				knows.note("events", "crossing", "seen")


## The items spoilt food turns into (Items.rots_to of any item) that are no food themselves (milk only turns sour)
## -> true, found again when the content is read anew.
func _rotten() -> Dictionary:
	if not is_same(_rot_for, Items.BY_ID):
		_rot_for = Items.BY_ID
		_rot = {}
		for id: String in Items.IDS:
			var into := Items.rots_to(id)
			if into != "" and Items.food(into) <= 0.0:
				_rot[into] = true
	return _rot


## Goes on with `look`, `seconds` later: its herbs go a few columns at a time, evenly till the next one. True when that
## is due: then the herbs found are noted, all in one step and with what the next look notes at once, as the client is
## told the whole knowledge anew in every step that adds to it.
static func _look_on(look: Look, knows, world, seconds: float) -> bool:
	look.wait -= seconds
	for i in look.herbs.size() - HERBS_A_STEP * maxi(0, floori(look.wait / HERBS_EVERY)):
		_herbs(look.herbs.pop_back(), world, look.found)
	if look.wait > 0.0:
		return false
	for id: String in look.found:
		knows.note("plants", id, "seen")
	look.found.clear()
	# Counted from when it was due, not from now: a long step, in which several players' looks fall due, would else leave
	# them looking all in one step from then on.
	look.wait = EVERY - fposmod(-look.wait, EVERY)
	return true


## Lets go of what is kept of the player of `knows`, who left.
func forget(knows) -> void:
	_looks.erase(knows.get_instance_id())
	_looked.erase(knows.get_instance_id())


## The trees and the bushes near `who` are seen, by the lists of their chunks, and the columns of herbs round their feet
## left for the look's next steps, but for those looked at lately.
static func _plants(who, knows, world, look: Look) -> void:
	if world == null:
		return
	var foot := Vector3i((who.position / CELL).floor())
	for cz in range((foot.z - TREES_NEAR) >> WorldData.SHIFT, ((foot.z + TREES_NEAR) >> WorldData.SHIFT) + 1):
		for cx in range((foot.x - TREES_NEAR) >> WorldData.SHIFT, ((foot.x + TREES_NEAR) >> WorldData.SHIFT) + 1):
			for col: Vector2i in world.tree_chunks.get(Vector2i(cx, cz), {}):
				var tree: int = world.trees.get(col, -1)
				if absi(col.x - foot.x) <= TREES_NEAR and absi(col.y - foot.z) <= TREES_NEAR and tree >= 0 and tree < Trees.SPECIES.size():
					knows.note("plants", Trees.SPECIES[tree].id, "seen")
			for cell: Vector3i in world.bush_chunks.get(Vector2i(cx, cz), {}):
				var bush: int = world.bushes.get(cell, -1)
				if absi(cell.x - foot.x) <= TREES_NEAR and absi(cell.z - foot.z) <= TREES_NEAR and cell.y >= foot.y - 2 and cell.y <= foot.y + 1 \
						and bush >= 0 and bush < Bushes.TYPES.size():
					knows.note("plants", Bushes.TYPES[bush].id, "seen")
	if look.looks % HERBS_AGAIN == 0:
		look.lately.clear()
	look.looks += 1
	for dz in range(-HERBS_NEAR, HERBS_NEAR + 1):
		for dx in range(-HERBS_NEAR, HERBS_NEAR + 1):
			var cell := foot + Vector3i(dx, 0, dz)
			if not look.lately.has(cell):
				look.lately[cell] = true
				look.herbs.append(cell)


## The herbs of the column of `foot`, a cell at the level of the feet, into `found`: they grow on the ground cell under
## that level, or one lower on a slope.
static func _herbs(foot: Vector3i, world, found: Dictionary) -> void:
	for dy in [-1, -2]:
		var on: Array = Grass.plants_on(world, foot.x, foot.y + dy, foot.z)
		for id: String in on:
			# A deposit (obsidian on basalt) is no plant of the book's.
			if id != Plants.TUFT and Plants.BY_ID.has(id) and Plants.BY_ID[id].breaks_to.is_empty():
				found[id] = true
		if not on.is_empty():
			break


## One of the people, `who`, met `id` (kind "creatures" or "plants") by `fact` (the
## actions' and the animals' word): noted in their knowledge.
func met(session, who, kind: String, id: String, fact: String) -> void:
	var i: int = session.players.find(who)
	if i >= 0 and id != "" and id != AiRules.HUMAN:
		session.workshops[i].knowledge.note(kind, id, fact)
