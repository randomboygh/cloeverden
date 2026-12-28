extends RefCounted
## The stones that fall from the sky (decision 239, backlog 2х item 8): a rare phenomenon that `waits` (Phenomena: the
## meteorite), when one comes and where. Once a year of the game, in another season each, its time begins (Calendar.waiting)
## and the sky waits for a clear night with somebody awake under it; as the days go by it asks for less, and at the end it
## comes to anybody. A place is looked for then in its biomes some hundreds of cells from the one who sees it, on level dry
## ground where nobody has been, laid out without making it (LandLayout.lay_out_apart, a try a tick); in some years, if they
## stand in such a land themselves, right before them, a little way off. It flies over everyone at once (`flew`: the clients
## draw it), and strikes when it is down: before somebody's eyes the wood falls in a wave at once, else the crater is laid as
## its land is made (Meteor). Then the calendar tells of it (Calendar.fallen): the news and, on the maps, a circle the crater
## lies somewhere in, never the place itself, which nobody but the server knows. The stone is hot till the next sunrise.
## What fell is saved with the world (to_saved) and forgotten a year later.

const WorldData := preload("res://src/shared/world/world_data.gd")
const StartSieve := preload("res://src/shared/world/start_sieve.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Meteor := preload("res://src/shared/game/nature/meteor.gd")
const Journal := preload("res://src/shared/log/journal.gd")

## One flies over the world now, `f` (a record of `falls`): the clients are told, each by where it is (PlayerLink).
signal flew(f: Dictionary)

const CELL := WorldData.CELL
## Seconds between two looks at the sky and at what fell.
const LOOK_EVERY := 1.0
## A night for it: the daylight, the clouds, what falls and the fog under these.
const DARK := 0.1
const CLEAR := 0.6
const DRY := 0.1
const FOG := 0.4
## On such a night it comes within so many days of the game on the average, so not at the first minute of it.
const SOON := 0.05
## From these shares of its time on it asks for less: any hour and weather with somebody awake, then anybody.
const LATE := 0.7
const LAST := 0.92
## The land of a far place is laid out this many columns apart, so many each way; it may be so uneven (levels), and so many
## of those columns may be of another land.
const STEP := 8
const SIDE := 5
const UNEVEN := 6
const OTHERS := 5
## The tries for a place at the distance its record says, then as many again at up to twice that; after both the sky waits
## for so many days of the game.
const TRIES := 600
const REST := 0.06
## No more of the way to it than this lies over the sea in the first tries: one walks there (looked at so many cells apart).
const SEA := 0.3
const WAY_STEP := 48
## No one is so near a far place (cells), and nobody has changed the land or set anything down so near any. One that strikes
## before somebody's eyes is told of as it is to all so near it, for its wood falls on their pictures (PlayerLink).
const APART := 120
const UNTOUCHED := 48
const WITNESS := 120
## Before somebody's eyes: how far off north or south of them, and at most how far aside (cells), so that it is on an upright
## phone's picture too; nobody stands so near its middle.
const NEAR := Vector2i(14, 17)
const NEAR_ASIDE := 6
const HARMLESS := 13
const NEAR_TRIES := 24
## How long it flies till it strikes (seconds): before somebody's eyes, and far off, past the edge of the picture.
const DROPS := 1.7
const FLIES := 9.2
## The news come so many seconds after the strike, when the thunder is over.
const TOLD_AFTER := 5.0
## The nearest the crater may be to the edge of its circle (cells).
const INSIDE := 24
## How near a crater one has come upon it (cells).
const SEEN := 26
## The stone is hot till the next sunrise, so many days at least.
const HOT_LEAST := 0.2
## The seasons what fell is kept for: a crater nobody came to in that time is not laid any more.
const KEPT := 4.0
## The most falls and chunks of one a save may hold.
const MOST := 16
const MOST_WOOD := 128

var world
var gen
var clock
var actions
var placed
var territory
var wildlife
var players: Array = []
var rng := Dice.fresh()
## What fell: {id, at: the middle column of the crater, seed, day: when it flew (Clock.now), circle: the middle of its circle,
## near: whether before somebody's eyes, cool: the day its stone is cold, told: whether the calendar tells of it, stone, wood,
## dug, level, cells (Meteor.fall)} each, the last one last.
var falls: Array = []
## The year (Clock.springs) each phenomenon came last: id -> year.
var came := {}
## The one a place is looked for: {id, who (whom it is to fly over), from: their column, near, tries, at (the place found, being
## asked after), way (how much of the way to it is looked at), sea}; {} for none.
var _search := {}
## The strike of the last of `falls` comes in so many seconds, and its news; below 0 for done.
var _strikes_in := -1.0
var _told_in := -1.0
var _look_in := 0.0
## The day of the game (Clock.now) till which the sky waits after a search in vain.
var _rests_till := -1.0
## Who was awake as the last of `falls` flew over: player's id -> true (met).
var _saw := {}
var _meteor: Meteor
## The rows of the land that may have the biomes looked for (StartSieve), and for which phenomenon.
var _sieve: StartSieve
var _sieve_of := ""


## Takes the world and its modules (Session).
func setup(s) -> void:
	world = s.world
	gen = s.gen
	clock = s.clock
	actions = s.actions
	placed = s.placed
	territory = s.territory
	wildlife = s.wildlife
	players = s.players
	_meteor = Meteor.new(world, actions, clock)


## Goes on for `delta` seconds: the flight and the strike, the place looked for, the craters nobody has seen yet, and once in
## LOOK_EVERY the sky and what fell.
func step(delta: float) -> void:
	if _strikes_in >= 0.0:
		_strikes_in -= delta
		if falls[-1].near:
			# The shape of the ground is worked out on its way down.
			for i in 3:
				_meteor.shape()
		if _strikes_in < 0.0:
			_strike()
	elif _told_in >= 0.0:
		if falls[-1].near:
			_set_beasts_down(falls[-1])
		_told_in -= delta
		if _told_in < 0.0:
			falls[-1].told = true
			_tell()
	_meteor.step(delta)
	if not _search.is_empty():
		_seek()
	_lay()
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_look()


## Whether it is a clear dark night.
func clear_night() -> bool:
	return clock.daylight() < DARK and clock.eclipse <= 0.0 and clock.clouds < CLEAR and clock.fog < FOG \
			and clock.rain + clock.hail + clock.snowing + clock.sand < DRY


## Whether `who` is up and awake.
static func awake(who) -> bool:
	return not who.is_dead() and not (who.get("vitals") != null and who.vitals.asleep)


## Whether `who` stands under the open sky.
func _outdoors(who) -> bool:
	var p: Vector3 = who.position / CELL
	return world.roof_level(floori(p.x), floori(p.z)) <= floori(p.y) + 1


## Looks once: whether one is to come now, whether a stone has cooled, what is forgotten.
func _look() -> void:
	_cool()
	var kept: float = KEPT * clock.season_length()
	if not falls.is_empty() and clock.now() - falls[0].day > kept and _meteor.fall != falls[0]:
		falls.pop_front()
	if not _search.is_empty() or _strikes_in >= 0.0 or _told_in >= 0.0 or gen == null or clock.now() < _rests_till:
		return
	for p: Array in clock.calendar.waiting:
		if came.get(p[0], -1) == clock.springs or not Phenomena.falls(Phenomena.get_record(p[0])):
			continue
		var who = _seen_by((clock.season_part() - p[1]) / (p[2] - p[1]))
		if who != null:
			look_for(p[0], who)
			return


## One of the players it may fly over now, `part` of its time gone; null while there is none.
func _seen_by(part: float) -> Variant:
	if part < LATE:
		if not clear_night() or rng.randf() > clock.days(LOOK_EVERY) / SOON:
			return null
	var those := players.filter(func(who) -> bool:
		return part >= LAST or awake(who) and (part >= LATE or _outdoors(who)))
	return those[rng.randi() % those.size()] if not those.is_empty() else null


## Begins to look for a place for phenomenon `id`, which is to fly over `who`; `near`: right before them, if their land is one
## of its own (by default in the share of the years its record says).
func look_for(id: String, who, near: Variant = null) -> void:
	var r := Phenomena.get_record(id)
	if not Phenomena.falls(r) or _strikes_in >= 0.0 or _told_in >= 0.0 or gen == null or not gen.has_method("lay_out_apart"):
		return
	var p: Vector3 = who.position / CELL
	_search = {"id": id, "who": who, "from": Vector2i(floori(p.x), floori(p.z)), "tries": 0,
		"near": near if near is bool else rng.randf() < float(r.get("before_eyes", 0.0))}
	if _sieve_of != id:
		_sieve_of = id
		var lands := Phenomena.lands_of(r)
		# In a function of its own: `lands.has` alone would read the key "has".
		_sieve = StartSieve.new(gen, func(b: int) -> bool: return lands.has(b), world.size_y - gen.sea)


## Goes on looking for the place, a try a call.
func _seek() -> void:
	var r := Phenomena.get_record(_search.id)
	if not players.has(_search.who) or r.is_empty():
		_search = {}
		return
	if _search.near:
		var at: Variant = _place_near(r)
		_search.tries += 1
		if at != null:
			_fly(at, true)
		elif _search.tries >= NEAR_TRIES:
			_search.near = false
			_search.tries = 0
		return
	if _search.has("at"):
		_look_along()
		return
	_search.tries += 1
	if _search.tries > 2 * TRIES:
		Journal.info("game", "no place for a stone from the sky round %s" % _search.from, true)
		_search = {}
		_rests_till = clock.now() + REST
		return
	var reach: Array = r.get("falls", [500, 1200])
	var most: float = reach[1] * (1.0 if _search.tries <= TRIES else 2.0)
	var far := sqrt(lerpf(float(reach[0]) * reach[0], most * most, rng.randf()))
	var col: Vector2i = _search.from + Vector2i((Vector2.RIGHT.rotated(rng.randf() * TAU) * far).round())
	if _good_land(col, Phenomena.lands_of(r)) and _untouched(col) and _nobody_near(col, APART):
		_search.at = col
		_search.way = 0
		_search.sea = 0


## Whether the land round column `col` is dry, level and whole, and its middle of the biomes `lands`, by the generator's
## layout: nothing of it need be made.
func _good_land(col: Vector2i, lands: Dictionary) -> bool:
	var x: int = col.x - STEP * (SIDE / 2)
	var z: int = col.y - STEP * (SIDE / 2)
	if not _sieve.may(gen, x, z, SIDE, SIDE, STEP):
		return false
	var lay: Dictionary = gen.lay_out_apart(x, z, SIDE, SIDE, STEP)
	var low := 1 << 20
	var high := -1
	var others := 0
	for j in SIDE * SIDE:
		var kind: int = lay.kind[j]
		if lay.water[j] >= 0 or lay.cut[j] != 0 or kind != gen.PLAIN and kind != gen.HIGHLAND:
			return false
		if not lands.has(lay.biome[j]) or lay.flags[j] & gen.ENTRANCE != 0:
			# Another land, or a cave's mouth: not in the middle, and not much of it round that.
			others += 1
			if others > OTHERS or maxi(absi(j % SIDE - SIDE / 2), absi(j / SIDE - SIDE / 2)) < 2:
				return false
		low = mini(low, lay.heights[j])
		high = maxi(high, lay.heights[j])
	return high - low <= UNEVEN


## Whether nobody has changed the land round column `col` or set anything down there, nobody claims it and no other stone
## fell there lately.
func _untouched(col: Vector2i) -> bool:
	for key in Meteor.chunks_round(col, UNTOUCHED):
		var c = world.chunks.get(key)
		if c != null and c.edited or gen.saved != null and gen.saved.has_chunk(key):
			return false
	return _unclaimed(col)


func _unclaimed(col: Vector2i) -> bool:
	if falls.any(func(f: Dictionary) -> bool: return Vector2(f.at - col).length() < 2.0 * Meteor.DOWN):
		return false
	var lo := col - Vector2i(UNTOUCHED, UNTOUCHED)
	var hi := col + Vector2i(UNTOUCHED, UNTOUCHED)
	return placed.near(lo, hi).is_empty() and not territory.any_claimed(Vector3i(lo.x, 0, lo.y), Vector3i(hi.x, world.size_y - 1, hi.y))


## Whether no player is within `reach` cells of column `col`.
func _nobody_near(col: Vector2i, reach: int) -> bool:
	return players.all(func(who) -> bool:
		return Vector2(who.position.x / CELL - col.x, who.position.z / CELL - col.y).length() >= reach)


## Looks at a column more of the way to the place found; with too much of the sea on it another place is looked for, at first.
func _look_along() -> void:
	var from: Vector2i = _search.from
	var to: Vector2i = _search.at
	var steps := maxi(1, int(Vector2(to - from).length()) / WAY_STEP)
	_search.way += 1
	if _search.way < steps:
		var col := Vector2i(Vector2(from).lerp(Vector2(to), float(_search.way) / steps).round())
		var lay: Dictionary = gen.lay_out_apart(col.x, col.y, 1, 1, STEP)
		_search.sea += int(lay.feature[0] == gen.OCEAN)
		return
	if float(_search.sea) / steps > SEA and _search.tries < TRIES:
		_search.erase("at")
		return
	_fly(to, false)


## A place of phenomenon `r` right before the one it is to fly over, on land that is made: null when this try finds none.
func _place_near(r: Dictionary) -> Variant:
	var p: Vector3 = _search.who.position / CELL
	var lands := Phenomena.lands_of(r)
	var side := 1 if _search.tries % 3 == 2 else -1
	var col := Vector2i(floori(p.x) + rng.randi_range(-NEAR_ASIDE, NEAR_ASIDE), floori(p.z) + side * rng.randi_range(NEAR.x, NEAR.y))
	if not lands.has(world.biome_at(col.x, col.y)):
		return null
	for key in Meteor.chunks_round(col, Meteor.DOWN):
		if not _meteor.made(key):
			return null
	if not _nobody_near(col, HARMLESS) or not _unclaimed(col) or _built_near(col):
		return null
	var low := 1 << 20
	var high := -1
	for dz in range(-Meteor.DIGS, Meteor.DIGS + 1, 2):
		for dx in range(-Meteor.DIGS, Meteor.DIGS + 1, 2):
			var y: int = world.surface_y(col.x + dx, col.y + dz)
			if y <= 0:
				return null
			if dx * dx + dz * dz <= Meteor.CREST * Meteor.CREST:
				var g: int = actions._ground_top(col.x + dx, col.y + dz)
				low = mini(low, g)
				high = maxi(high, g)
	if low < Meteor.DEEP + 1 or high - low > UNEVEN:
		return null
	return col


## Whether blocks people built stand round column `col` (WorldData.built), or a tame animal is there.
func _built_near(col: Vector2i) -> bool:
	for key in Meteor.chunks_round(col, Meteor.DOWN):
		for cell: Vector3i in world.built.get(key, {}):
			# A tree that grew there and a trunk that lies have a day of their own too.
			if world.tree_at(Vector2i(cell.x, cell.z)) < 0:
				return true
	return wildlife != null and wildlife.animals.any(func(a) -> bool:
		return a.owner >= 0 and Vector2(a.pos.x / CELL - col.x, a.pos.z / CELL - col.y).length() < HARMLESS)


## It flies: down to column `col`, before somebody's eyes or far off.
func _fly(col: Vector2i, near: bool) -> void:
	var r := Phenomena.get_record(_search.id)
	came[_search.id] = clock.springs
	var off := Vector2.RIGHT.rotated(rng.randf() * TAU) * sqrt(rng.randf()) * maxf(0.0, float(r.get("circle", 110)) - INSIDE)
	falls.append({"id": _search.id, "at": col, "seed": rng.randi() & 0xffffff, "day": clock.now(), "circle": col + Vector2i(off.round()),
		"near": near, "cool": _sunrise_after(clock.now() + HOT_LEAST), "told": false, "stone": "meteorite_hot", "wood": {}, "dug": false})
	if falls.size() > MOST:
		falls.pop_front()
	_search = {}
	_saw = {}
	for who in players:
		if awake(who):
			_saw[who.id] = true
	_strikes_in = DROPS if near else FLIES
	if near:
		_meteor.begin(falls[-1])
		# Its first row, and with it the level of the land there.
		_meteor.shape()
	Journal.info("game", "a stone falls from the sky at %s, %s" % [col, "before somebody's eyes" if near else "far off"], true)
	flew.emit(falls[-1])


## Whether the stone `f` strikes near `who`, so that they see it.
func strikes_by(f: Dictionary, who) -> bool:
	return f.near and Vector2(who.position.x / CELL - f.at.x, who.position.z / CELL - f.at.y).length() < WITNESS


## The next sunrise after day `t` of the game (Clock.now).
func _sunrise_after(t: float) -> float:
	var rise: float = clock.sunrise() / 24.0
	return floorf(t - rise) + 1.0 + rise


## The last of `falls` is down.
func _strike() -> void:
	_strikes_in = -1.0
	_told_in = TOLD_AFTER
	if falls[-1].near:
		if wildlife != null:
			wildlife.startle(Vector2(falls[-1].at) * CELL, Meteor.SPARED * CELL)
		_meteor.strike()


## The calendar tells of what fell lately.
func _tell() -> void:
	if not falls.is_empty():
		clock.calendar.last_fall = maxi(clock.calendar.last_fall, floori(falls[-1].day))
	clock.calendar.fallen = falls.filter(func(f: Dictionary) -> bool: return f.told).map(func(f: Dictionary) -> Array:
		return [f.id, f.day, f.circle.x, f.circle.y])
	clock.look_at_calendar()


## Lays a bit of a crater whose land is made (Meteor.lay), one that nobody has seen fall.
func _lay() -> void:
	if _meteor.striking() or _strikes_in >= 0.0:
		return
	for f: Dictionary in falls:
		if f.dug and f.get("whole", false):
			continue
		var around := []
		for who in players:
			around.append(Vector2(who.position.x, who.position.z) / CELL)
		if not Meteor.chunks_round(f.at, Meteor.SPARED).any(_meteor.made):
			continue
		if _meteor.fall != f:
			if clock.now() >= f.cool:
				f.stone = "meteorite"
			_meteor.begin(f)
		if _meteor.lay(around):
			f.whole = true
			_meteor.leave()
			_set_beasts_down(f)
		return


## The beasts that were where the ground was dug by `f` stand on it again.
func _set_beasts_down(f: Dictionary) -> void:
	if wildlife != null:
		wildlife.set_down((Vector2(f.at) + Vector2(0.5, 0.5)) * CELL, Meteor.DIGS * CELL)


## The stones whose sunrise has come are cold.
func _cool() -> void:
	for f: Dictionary in falls:
		if f.stone == "meteorite_hot" and clock.now() >= f.cool and f.has("cells"):
			cool(f)


## The stone of `f` is cold now, where its land is made; false when it is not.
func cool(f: Dictionary) -> bool:
	var hot: int = Mat.BY_ROLE.get("meteorite_hot", -1)
	var cold: int = Mat.BY_ROLE.get("meteorite", -1)
	if not Meteor.chunks_round(f.at, 2.0).all(_meteor.made):
		return false
	f.stone = "meteorite"
	var left: Array[Vector3i] = []
	for cell: Vector3i in f.cells:
		if world.get_cell(cell.x, cell.y, cell.z) == hot:
			left.append(cell)
	if cold >= 0 and not left.is_empty():
		actions.lay_natural(left, cold)
	return true


## The phenomena `who` has met by now (Notice, CardDeeds): they were awake as the last one flew over, once the news of it are
## out, or stand by where one lies.
func met(who) -> Array[String]:
	var out: Array[String] = []
	for i in falls.size():
		var f: Dictionary = falls[i]
		if f.told and i == falls.size() - 1 and _saw.has(who.id) \
				or f.dug and Vector2(who.position.x / CELL - f.at.x, who.position.z / CELL - f.at.y).length() < SEEN:
			out.append(f.id)
	return out


## What fell and in which year each came, for world.json (Session.to_saved).
func to_saved() -> Dictionary:
	return {"came": came.duplicate(), "last": clock.calendar.last_fall, "falls": falls.map(func(f: Dictionary) -> Dictionary:
		var out := {"id": f.id, "at": [f.at.x, f.at.y], "seed": f.seed, "day": f.day, "circle": [f.circle.x, f.circle.y], "cool": f.cool,
			"stone": f.stone, "dug": f.dug, "wood": f.wood.keys().map(func(k: Vector2i) -> Array: return [k.x, k.y])}
		if f.has("level"):
			out.level = f.level
		if f.has("cells"):
			out.cells = f.cells.map(func(c: Vector3i) -> Array: return [c.x, c.y, c.z])
		return out)}


## Takes back what world.json holds (to_saved): `saved` of any shape, what is wrong in it is left out. A flight saved in the
## middle has come down.
func from_saved(saved: Variant) -> void:
	falls = []
	came = {}
	clock.calendar.last_fall = -1
	if not saved is Dictionary:
		return
	if _number(saved.get("last")):
		clock.calendar.last_fall = maxi(-1, int(saved.last))
	if saved.get("came") is Dictionary:
		for id: Variant in saved.came:
			if id is String and Phenomena.BY_ID.has(id) and _number(saved.came[id]):
				came[id] = int(saved.came[id])
	for d: Variant in saved.get("falls") if saved.get("falls") is Array else []:
		if falls.size() < MOST and d is Dictionary:
			var f := _fall_from(d)
			if not f.is_empty():
				falls.append(f)
	_tell()


## The record of `falls` a save's `d` tells of, {} for one that is wrong.
func _fall_from(d: Dictionary) -> Dictionary:
	if not (d.get("id") is String and Phenomena.falls(Phenomena.get_record(d.id))):
		return {}
	for k: String in ["seed", "day", "cool"]:
		if not _number(d.get(k)):
			return {}
	if not (_column(d.get("at")) and _column(d.get("circle"))):
		return {}
	var f := {"id": d.id, "at": Vector2i(d.at[0], d.at[1]), "seed": int(d.seed), "day": float(d.day), "circle": Vector2i(d.circle[0], d.circle[1]),
		"near": false, "cool": float(d.cool), "told": true, "stone": "meteorite" if d.get("stone") == "meteorite" else "meteorite_hot",
		"wood": {}, "dug": d.get("dug") == true}
	if _number(d.get("level")):
		f.level = clampi(int(d.level), 0, world.size_y - 1)
	for k: Variant in d.get("wood") if d.get("wood") is Array else []:
		if _column(k) and f.wood.size() < MOST_WOOD:
			f.wood[Vector2i(k[0], k[1])] = true
	if d.get("cells") is Array:
		var cells: Array[Vector3i] = []
		for c: Variant in d.cells:
			if c is Array and c.size() == 3 and c.all(_number) and cells.size() < Meteor.STONE.size():
				cells.append(Vector3i(c[0], c[1], c[2]))
		f.cells = cells
	return f


static func _number(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(v) and absf(v) < float(1 << 30)


static func _column(v: Variant) -> bool:
	return v is Array and v.size() == 2 and v.all(_number)
