extends RefCounted
## What the characters do that gives them parts of collectible cards (Cards, decision 253). A deed is a word (the
## `event` of a card's ways) and what it was done with; `deed` finds the cards it is worth something for and puts the
## parts into the doer's album (Album.give keeps to a few a day of each card). Where the rules tell of a deed by a
## signal, the session passes it on here: an animal killed, tamed or biting, a plant gathered, a fish weighed
## (WorldActions.met, Wildlife.bit), a thing made (Workshop.made), a crop, a find, a new flower, a blow at a dummy
## (WorldActions.did), a trade, a duel, help at work, a melody played together. What nothing tells of, the weather, the
## land, the beasts near, the way walked, sailed or climbed, is looked at every LOOK seconds round each character.
## A ready blueprint laid out is remembered (`works` of the album) till none of its ghost cells is left: built it is a
## deed, rubbed out it is not. Runs on the server alone.

const Cards := preload("res://src/shared/content/cards.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Items := preload("res://src/shared/content/items.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Album := preload("res://src/shared/game/player/album.gd")
const Places := preload("res://src/shared/game/player/places.gd")
const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const Dice := preload("res://src/shared/game/dice.gd")

const CELL := WorldData.CELL
## The deeds that last (one stands in the wood, under the rain, sits by the fire): looked at again and again, unlike an
## act done once.
const STATES := ["land", "weather", "sky", "phenomenon", "near", "fire", "music", "whale"]
## Seconds between two looks round a character.
const LOOK := 2.0
## How near a beast is by one, in world units (as Notice sees it).
const NEAR := 10.0
## How near a burning column of a forest fire is seen, in cells each way.
const BY_FIRE := 24
## The share of the deeds paid that bring a part fitting any card too, and the most of those a day.
const WILD := 0.08
## How far a rare phenomenon must have come (Calendar.wave).
const COME := 0.4
## The light under which it is night on the road and in the sky, how much of the sky may be clouded for the northern
## lights, the snow lying, the leaves falling and the fog on the ground that count.
const NIGHT := 0.25
const DARK := 0.05
const CLEAR_SKY := 0.45
const SNOW := 0.35
const LEAVES := 0.35
const FOG := 0.35
## How long after rain a rainbow may stand, in days, and the light and the clouds it takes.
const RAINBOW_DAYS := 0.06
const RAINBOW_LIGHT := 0.2
const RAINBOW_CLOUDS := 0.7
## The way that is worth a deed, in world units, by how it is gone; what is climbed counts upwards alone.
const WAYS := {"walk": 260.0, "night": 160.0, "snow": 160.0, "rain": 120.0, "ice": 60.0, "under": 110.0, "heights": 140.0,
	"swim": 60.0, "ride": 320.0, "boat": 200.0, "raft": 160.0, "climb": 9.0}
## A step longer than this between two looks is no way gone (a new life, a bed, a cheat).
const LEAP := 40.0
## How many cells over the sea are the heights, and how far under the open ground is under the earth.
const HEIGHTS := 34
## How near others are together with one, in world units, and by one fire.
const TOGETHER := 8.0
## The blocks laid that are worth a deed.
const BLOCKS := 50
## The share of the cells of a ready blueprint that must stand when none of them is left a ghost.
const STANDS := 0.7

## Seconds until the next look; the players are looked at in turn.
var _wait := 0.0
var _turn := 0
## Player -> what the last look saw: {"at" (Vector3), "way" ({word -> world units}), "built" (blocks laid)}.
var _seen := {}
## How much is left of the last rain for a rainbow, in days.
var _after_rain := 0.0
var _day_seen := -1.0

## Player `who` got `n` parts of card `id` for a deed (0 parts and "" of a card: one that fits any).
signal paid(who, id: String, n: int)


## Player `who` with workshop `workshop` came into the session.
func join(who, workshop) -> void:
	if workshop != null and workshop.has_signal("made"):
		workshop.made.connect(_on_made.bind(who))
		workshop.beside.connect(_on_beside.bind(who))


func leave(who, workshop) -> void:
	_seen.erase(who)
	if workshop != null and workshop.has_signal("made") and workshop.made.is_connected(_on_made.bind(who)):
		workshop.made.disconnect(_on_made.bind(who))
		workshop.beside.disconnect(_on_beside.bind(who))


## `who` did `event` with `what` (a record's id, a word): the cards it is worth something for get their parts.
func deed(who, event: String, what := "", now := -1.0) -> void:
	var album = who.get("album") if who != null else null
	if album == null:
		return
	var at: float = now if now >= 0.0 else (who.clock.now() if who.get("clock") != null else 0.0)
	var came := false
	for c: Array in Cards.of(event, what):
		var n: int = album.give(c[0], c[1], at, not event in STATES)
		if n > 0:
			came = true
			paid.emit(who, c[0].id, n)
	if came and Dice.unit() < WILD and album.add_wild():
		paid.emit(who, "", 1)


## A thing was made in the workshop of `who`.
func _on_made(recipe: Dictionary, who) -> void:
	deed(who, "made", recipe.get("makes", ""))
	if recipe.get("at", "") != "":
		deed(who, "station", recipe.at)


## Thing `id` came out beside what `who` made (a pearl in a mussel).
func _on_beside(id: String, who) -> void:
	deed(who, "found", id)


## `who` met an animal or a plant (WorldActions.met, Wildlife.bit by "bit"): see Notice.met.
func met(who, kind: String, id: String, fact: String) -> void:
	match kind:
		"creatures":
			match fact:
				"killed":
					deed(who, "killed", id)
					var hand := Tools.weapon(who.held()) if who.has_method("held") else {}
					if not hand.is_empty():
						deed(who, "weapon", hand.tool)
				"tamed":
					deed(who, "tamed", id)
				"bit":
					deed(who, "bitten", id)
		"plants":
			if fact == "gathered":
				deed(who, "gathered", id)
		"records":
			if Items.get_item(id).get("trophy", 0.0) <= 0.0:
				# The size of another find (Specimens): its own deed is "caught" or "found".
				return
			deed(who, "fished", id)
			if fact.is_valid_int() and Fishing.is_trophy(id, int(fact)):
				deed(who, "fished", "trophy")


## A step of `seconds`: every LOOK seconds a look round each of the session's players, in turn.
func step(seconds: float, session) -> void:
	_rain(session.clock)
	var players: Array = session.players
	if players.is_empty():
		return
	_wait -= minf(seconds, LOOK)
	while _wait <= 0.0:
		_wait += LOOK / players.size()
		_turn = (_turn + 1) % players.size()
		var who = players[_turn]
		if not who.is_dead() and who.get("album") != null:
			look(who, session)


## How much is left of the last rain for a rainbow (as the client's sky reckons it, Sky.after_rain).
func _rain(clock) -> void:
	var now: float = clock.now()
	var d := clampf(now - _day_seen, 0.0, 1.0) if _day_seen >= 0.0 else 0.0
	_day_seen = now
	if clock.rain > 0.2:
		_after_rain = RAINBOW_DAYS
	else:
		_after_rain = maxf(0.0, _after_rain - d)


## What is round `who` now: the land, the weather, the sky, a rare phenomenon, the beasts near, the way since the last
## look, the others by the fire.
func look(who, session) -> void:
	var clock = session.clock
	var world = session.world
	var now: float = clock.now()
	var p: Vector3 = who.position / CELL
	var at := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var roofed: bool = Places.roofed(world, at)
	var biome: int = world.biome_at(at.x, at.z)
	var cave := Biomes.NONE
	if roofed and session.gen != null:
		cave = session.gen.cave_kind_at(at.x, at.y, at.z)
	var land := cave if cave != Biomes.NONE else (biome if not roofed else Biomes.NONE)
	if land != Biomes.NONE and land != WorldData.NO_BIOME and land < Biomes.IDS.size():
		deed(who, "land", Biomes.IDS[land], now)
	var under: bool = cave != Biomes.NONE
	if not roofed:
		_sky(who, clock, world, biome, now, at, session.wildfire.burning)
	_beasts(who, session.wildlife, now)
	for id: String in session.meteorites.met(who):
		deed(who, "phenomenon", id, now)
	for kind: String in session.whales.met(who):
		deed(who, "whale", kind, now)
	_way(who, clock, world, at, under, roofed, now)
	_together(who, session, now)


## The weather, the lights of the sky, the season and the columns of forest on fire (`fires`, Wildfire.burning) round
## `who` in cell `at` under the open sky.
func _sky(who, clock, world, biome: int, now: float, at: Vector3i, fires: Dictionary) -> void:
	deed(who, "weather", clock.felt_at(world, who.position).id, now)
	var light: float = clock.daylight()
	if _after_rain > 0.0 and clock.rain + clock.hail + clock.snowing < 0.15 and light > RAINBOW_LIGHT \
			and clock.clouds < RAINBOW_CLOUDS and clock.fog < 0.4:
		deed(who, "sky", "rainbow", now)
	if light < DARK and clock.season == clock.WINTER and clock.clouds < CLEAR_SKY and clock.fog < 0.4 \
			and clock.rain + clock.hail + clock.snowing + clock.sand < 0.1 \
			and biome != WorldData.NO_BIOME and Biomes.aurora(biome) > 0.0 \
			and clock.northern_lights(clock.night_of(clock.day, clock.time_of_day)) > 0.0:
		deed(who, "sky", "aurora", now)
	if clock.fireflies_out():
		deed(who, "sky", "fireflies", now)
	if clock.leaf_fall > LEAVES:
		deed(who, "sky", "leaf_fall", now)
	if clock.ground_fog().x > FOG and light > NIGHT:
		deed(who, "sky", "ground_fog", now)
	for col: Vector2i in fires:
		if absi(col.x - at.x) <= BY_FIRE and absi(col.y - at.z) <= BY_FIRE:
			deed(who, "sky", "wildfire", now)
			break
	for r: Array in clock.calendar.running:
		if clock.calendar.wave(r[0], clock) < COME:
			continue
		var record := Phenomena.get_record(r[0])
		if not Phenomena.kinds_of(record).is_empty() or Phenomena.falls(record):
			# Met by seeing one of those it brings (_beasts) or the stone itself (look), not by being where they come.
			continue
		var lands := Phenomena.lands_of(record)
		if lands.is_empty() or lands.has(biome):
			deed(who, "phenomenon", r[0], now)


## The wild beasts near `who` that do not flee; one that a rare phenomenon brought (Phenomena.BROUGHT) is that one met too.
func _beasts(who, wildlife, now: float) -> void:
	if wildlife == null:
		return
	var kinds := {}
	for a in wildlife.animals:
		if a.gone or not a.near or a.owner >= 0 or a.state == "flee" or kinds.has(a.kind) \
				or a.pos.distance_squared_to(who.position) > NEAR * NEAR:
			continue
		kinds[a.kind] = true
		deed(who, "near", a.kind, now)
		for id: String in Phenomena.bringing(a.kind, wildlife.clock):
			deed(who, "phenomenon", id, now)


## The way `who` went since the last look, by how it went, and the blocks laid.
func _way(who, clock, world, at: Vector3i, under: bool, roofed: bool, now: float) -> void:
	var s: Dictionary = _seen.get(who, {})
	var built := int(who.life.get("built", 0)) if who.get("life") is Dictionary else 0
	if s.is_empty():
		_seen[who] = {"at": who.position, "way": {}, "built": built}
		return
	var gone: Vector3 = who.position - s.at
	s.at = who.position
	if built - s.built >= BLOCKS or built < s.built:
		if built > s.built:
			deed(who, "blocks", "", now)
		s.built = built
	if gone.length() > LEAP:
		return
	var flat := Vector2(gone.x, gone.z).length()
	var body = who.get("body")
	var riding: String = str(who.get("riding")) if who.get("riding") != null else ""
	if riding != "":
		# By the thing one sails in: a boat, a raft (the word at the end of its id).
		_went(who, s, riding.get_slice(":", 1), flat, now)
		return
	if who.get("steed") is int and who.steed != 0:
		_went(who, s, "ride", flat, now)
		return
	if body != null and body.swimming:
		_went(who, s, "swim", flat, now)
		return
	if gone.y > 0.0 and body != null and body.on_ladder(who.position):
		_went(who, s, "climb", gone.y, now)
		return
	_went(who, s, "walk", flat, now)
	if under:
		_went(who, s, "under", flat, now)
	if roofed:
		return
	if clock.daylight() < NIGHT and clock.eclipse <= 0.0:
		_went(who, s, "night", flat, now)
	if clock.felt_at(world, who.position).get("rain", 0.0) > 0.0:
		_went(who, s, "rain", flat, now)
	if clock.snow > SNOW and world.peak_snow(who.position.y, at.x, at.z) >= 0.0:
		_went(who, s, "snow", flat, now)
	if at.y >= world.sea_level + HEIGHTS:
		_went(who, s, "heights", flat, now)
	if world.frozen_at(at.x, at.z):
		_went(who, s, "ice", flat, now)


func _went(who, s: Dictionary, how: String, far: float, now: float) -> void:
	if not WAYS.has(how) or far <= 0.0:
		return
	s.way[how] = float(s.way.get(how, 0.0)) + far
	if s.way[how] >= WAYS[how]:
		s.way[how] = fmod(s.way[how], WAYS[how])
		deed(who, "road", how, now)


## Others by one fire with `who`, a melody played by two.
func _together(who, session, now: float) -> void:
	if session.players.size() < 2:
		return
	var by_fire: bool = who.get("vitals") != null and who.vitals.fireside
	for other in session.players:
		if other == who or other.is_dead() or other.position.distance_to(who.position) > TOGETHER:
			continue
		if by_fire and other.vitals.fireside:
			deed(who, "fire", "", now)
		if session.music.playing.has(who.id) and session.music.playing.has(other.id):
			deed(who, "music", "", now)


## `who` laid out ready blueprint `id` over ghost cells `cells`.
func laid(who, id: String, cells: Array) -> void:
	var album = who.get("album")
	if album == null or cells.is_empty() or Cards.of("built", id).is_empty():
		return
	var lo: Vector3i = cells[0]
	var hi: Vector3i = cells[0]
	for c: Vector3i in cells:
		lo = lo.min(c)
		hi = hi.max(c)
	album.works.append({"id": id, "lo": lo, "hi": hi, "all": cells.size(), "left": cells.size(), "stands": 0})
	while album.works.size() > Album.WORKS_MOST:
		album.works.pop_front()


## Ghost cells `cells` are no more (Plans.changed with no item): built, or rubbed out. A blueprint none of whose cells is
## left is done, if enough of it stands: a deed of the one who laid it and of their teammates beside it.
func built(cells: Array, session) -> void:
	for who in session.players:
		var album = who.get("album")
		if album == null or album.works.is_empty():
			continue
		for w: Dictionary in album.works.duplicate():
			var hit := false
			for c: Vector3i in cells:
				if c.x < w.lo.x or c.y < w.lo.y or c.z < w.lo.z or c.x > w.hi.x or c.y > w.hi.y or c.z > w.hi.z:
					continue
				hit = true
				w.left -= 1
				if session.world.get_cell(c.x, c.y, c.z) != 0:
					w.stands += 1
			if hit and w.left <= 0:
				w.left = _ghosts_in(session.plans, w)
				if w.left == 0:
					album.works.erase(w)
					if w.stands >= w.all * STANDS:
						_done(who, w, session)


## How many ghost cells stand in the box of work `w`.
static func _ghosts_in(plans, w: Dictionary) -> int:
	var n := 0
	for y in range(w.lo.y, w.hi.y + 1):
		for z in range(w.lo.z, w.hi.z + 1):
			for x in range(w.lo.x, w.hi.x + 1):
				if plans.cells.has(Vector3i(x, y, z)):
					n += 1
	return n


## Work `w` that `who` laid out stands whole.
func _done(who, w: Dictionary, session) -> void:
	deed(who, "built", w.id)
	var box := AABB(Vector3(w.lo) * CELL, Vector3(w.hi - w.lo + Vector3i.ONE) * CELL).grow(TOGETHER)
	for other in session.players:
		if other != who and box.has_point(other.position) and session.teams.together(int(other.id), int(who.id)):
			deed(other, "built", w.id)
