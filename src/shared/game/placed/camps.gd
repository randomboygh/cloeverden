extends RefCounted
## The camps a traveller left (decision 226, backlog 2о item 10; the user, 2026-12-27: «очень далеко от точки старта и
## буквально один-два за долгое время игры»): a cold fire, a shelter, a chest with a few simple things and a note, one of the
## records of Camps. Once a player is farther than its `far` cells from the world's start, one is laid some way ahead of them,
## out of everybody's sight, on level open ground of its land that nobody has changed; the next one in this world comes no
## sooner than `rest` seasons after it. Nothing tells of it and no map marks it: one comes upon it or does not. It is ordinary
## things and blocks from then on: anyone takes them, and what is built of blocks decays as any building nobody tends (Decay).
## Saved with the world is only the day the last one was laid (to_saved).

const WorldData := preload("res://src/shared/world/world_data.gd")
const Records := preload("res://src/shared/content/camps.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Journal := preload("res://src/shared/log/journal.gd")

const CELL := WorldData.CELL
## Seconds between two looks at where the players are.
const LOOK_EVERY := 2.0
## A player goes on when they went so many cells since the last look; one is laid ahead of them only.
const GOES := 4.0
## Farther than this in that time is a move at once (a respawn), no way they go.
const JUMP := 60.0
## So many days of the game far out one goes on the average before one is laid.
const SOON := 0.5
## The places tried once it is time, one a step.
const TRIES := 80
## At least so many cells past the edge of every screen, and at most so many farther ahead.
const UNSEEN := 6
const AHEAD := 40
## How far aside of the way (radians each way).
const ASIDE := 0.6
## Nobody has built, claimed or set anything down so near (cells).
const UNTOUCHED := 24
## Open sky over it so many cells farther south, where a crown would hide it in the view at 3/4.
const OPEN_SOUTH := 4
## A trunk for the note stands at most so many cells round the camp.
const TRUNK := 4
## How many days ago its blocks and things were set.
const OLD := 40

var world
var gen
var clock
var actions
var placed
var territory
var players: Array = []
var rng := Dice.fresh()
## The day of the game (Clock.now) the last one was laid, below 0 for none yet, and the record it was laid by.
var last := -1.0
var last_id := ""
## Where each player was at the last look: player -> column.
var _were := {}
var _look_in := 0.0
## What a place is looked for: {from: column, way: direction, tries}; {} for nothing.
var _search := {}
## One was to be laid and found no place: the next one going on far out has it looked for at once.
var _owed := false


## Takes the world and its modules (Session).
func setup(s) -> void:
	world = s.world
	gen = s.gen
	clock = s.clock
	actions = s.actions
	placed = s.placed
	territory = s.territory
	players = s.players


func step(delta: float) -> void:
	if not _search.is_empty():
		_seek()
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_look()


## The world's start (a column), INF where none is known (the test worlds): no camps there.
func start() -> Vector2:
	if gen == null or not "spawn_known" in gen or not gen.spawn_known:
		return Vector2.INF
	return Vector2(gen.spawn_guess.x, gen.spawn_guess.z)


## The records that may be laid at column `at` now: far enough from the start, and the last one long enough ago.
func due(at: Vector2) -> Array:
	var home := start()
	if not home.is_finite():
		return []
	var gone: float = clock.now() - last
	return _records().filter(func(r: Dictionary) -> bool:
		return at.distance_to(home) >= r.far and (last < 0.0 or gone >= r.rest * clock.season_length()))


## The records laid by this rule: the camps on dry land (Wrecks has the others).
func _records() -> Array:
	return Records.on_land()


## Whether record `r` belongs where column `at` is: its land.
func _suits(r: Dictionary, at: Vector2i) -> bool:
	return r in Records.of_land(world.biome_at(at.x, at.y))


func _look() -> void:
	var were := _were
	_were = {}
	for who in players:
		var at := Vector2(who.position.x, who.position.z) / CELL
		_were[who] = at
		if not _search.is_empty() or who.is_dead() or not were.has(who):
			continue
		var went: Vector2 = at - were[who]
		if went.length() < GOES or went.length() > JUMP or due(at).is_empty():
			continue
		if _owed or rng.randf() < clock.days(LOOK_EVERY) / SOON:
			_search = {"from": at, "way": went.normalized(), "edge": who.view_half.length() / CELL if who.view_half.is_finite() else 0.0, "tries": 0}


## Tries one more place ahead of the one it is looked for.
func _seek() -> void:
	_search.tries += 1
	if _search.tries > TRIES:
		_search = {}
		_owed = true
		return
	var way: Vector2 = _search.way.rotated(rng.randf_range(-ASIDE, ASIDE))
	var middle := Vector2i((_search.from + way * (_search.edge + 2 * UNSEEN + rng.randf() * AHEAD)).floor())
	var those := due(Vector2(middle)).filter(func(r: Dictionary) -> bool: return _suits(r, middle))
	if those.is_empty():
		return
	var r: Dictionary = those[rng.randi() % those.size()]
	if _try(r, middle - Vector2i(r.size[0], r.size[1]) / 2):
		_search = {}


## Lays `r` with its north-west column at `corner` where it fits; whether it did.
func _try(r: Dictionary, corner: Vector2i) -> bool:
	var y := fits(r, corner)
	if y >= 0:
		lay(r, Vector3i(corner.x, y, corner.y))
	return y >= 0


## The level camp `r` would stand on with its north-west column at `corner`; -1 where it does not fit: the ground is not
## level, open and natural, its land is not made yet, somebody sees it or has been at work near.
func fits(r: Dictionary, corner: Vector2i) -> int:
	var end := corner + Vector2i(r.size[0], r.size[1])
	var y: int = world.surface_y(corner.x, corner.y)
	if y <= world.sea_level or y + 8 >= world.size_y:
		return -1
	for z in range(corner.y, end.y):
		for x in range(corner.x, end.x):
			if world.surface_y(x, z) != y or world.leaf_col(x, z) != 0 or not world.is_natural(x, y - 1, z) \
					or not world.is_solid(x, y - 1, z):
				return -1
	for z in range(end.y, end.y + OPEN_SOUTH):
		for x in range(corner.x, end.x):
			if world.leaf_col(x, z) != 0:
				return -1
	return y if _untouched(corner, end) else -1


## Whether the ground from `corner` to `end` is made, nobody has built, dug, claimed or set anything down near it, and
## nobody sees it.
func _untouched(corner: Vector2i, end: Vector2i) -> bool:
	var lo := corner - Vector2i(UNTOUCHED, UNTOUCHED)
	var hi := end + Vector2i(UNTOUCHED, UNTOUCHED)
	for cz in range(lo.y >> WorldData.SHIFT, (hi.y >> WorldData.SHIFT) + 1):
		for cx in range(lo.x >> WorldData.SHIFT, (hi.x >> WorldData.SHIFT) + 1):
			var c = world.chunks.get(Vector2i(cx, cz))
			var under := cx >= corner.x >> WorldData.SHIFT and cx <= end.x >> WorldData.SHIFT \
				and cz >= corner.y >> WorldData.SHIFT and cz <= end.y >> WorldData.SHIFT
			if c == null or not c.final:
				if under:
					return false
			elif c.edited:
				return false
	if not placed.near(lo, hi).is_empty() or territory.any_claimed(Vector3i(lo.x, 0, lo.y), Vector3i(hi.x, world.size_y - 1, hi.y)):
		return false
	return not _seen(corner, end)


## Whether the ground from `corner` to `end` is on somebody's screen, however it is turned, or nearly.
func _seen(corner: Vector2i, end: Vector2i) -> bool:
	return players.any(func(who) -> bool:
		var at := Vector2(who.position.x, who.position.z) / CELL
		var half: float = who.view_half.length() / CELL if who.view_half.is_finite() else 0.0
		return at.distance_to(at.clamp(Vector2(corner), Vector2(end))) < half + UNSEEN)


## Lays camp `r` with its north-west cell at `corner`, on the ground.
func lay(r: Dictionary, corner: Vector3i) -> void:
	last = clock.now()
	last_id = r.id
	_owed = false
	var set_day := maxi(0, clock.day - OLD)
	var cells: Array[Vector3i] = []
	for z in r.size[1]:
		for x in r.size[0]:
			var c := corner + Vector3i(x, 0, z)
			if world.bushes.has(c):
				world.remove_bush(c)
				cells.append(c)
	# The ground under its things levelled and mown, before a roof stands over them.
	for t: Dictionary in r.things:
		var at := corner + Vector3i(t.at[0], 0, t.at[1])
		placed.spot_near((Vector3(at) + Vector3(0.5, 0.0, 0.5)) * CELL)
		for dz in 2:
			for dx in 2:
				world.set_turf(at + Vector3i(dx, -1, dz), "")
				actions.grass_changed.emit(at + Vector3i(dx, -1, dz))
				cells.append(at + Vector3i(dx, -1, dz))
	for b: Dictionary in r.cells:
		var m := Mat.index(b.block)
		for y in range(b.from[1], b.to[1] + 1):
			for z in range(b.from[2], b.to[2] + 1):
				for x in range(b.from[0], b.to[0] + 1):
					var c := corner + Vector3i(x, y, z)
					world.set_cell(c.x, c.y, c.z, m)
					if b.ramp >= 0:
						world.set_form(c.x, c.y, c.z, WorldData.FORM_RAMP | b.ramp << 2)
					var key := WorldData.chunk_key(c.x, c.z)
					if world.built.has(key) and world.built[key].has(c):
						world.built[key][c] = set_day
					cells.append(c)
	var chest := {}
	for t: Dictionary in r.things:
		var at := corner + Vector3i(t.at[0], 0, t.at[1])
		var e: Dictionary = placed.put(t.item, at, {"turn": t.turn, "fuel": 0.0, "set_day": set_day})
		if chest.is_empty() and Items.is_chest(t.item):
			chest = e
	world.refresh_shapes()
	# The clients' copies take every cell (cells_set), one's own world is drawn anew column by column, from its lowest one.
	actions.cells_set.emit(cells)
	var cols := {}
	for c in cells:
		var col := Vector2i(c.x, c.z)
		if not cols.has(col) or c.y < cols[col].y:
			cols[col] = c
	for col: Vector2i in cols:
		actions.cell_changed.emit(cols[col])
	for d: Dictionary in r.lies:
		var at := (Vector3(corner) + Vector3(d.at[0] + 0.5, 0.0, d.at[1] + 0.5)) * CELL
		world.add_drop(d.item, at, rng.randf() * TAU)
		actions.drops_changed.emit(WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL)))
	if not chest.is_empty():
		_fill(r, chest)
	_leave_note(r, corner, chest)
	Journal.info("game", "a traveller's camp %s laid at %s" % [r.id, corner], true)


## Puts into chest `e` some of the things of `r.loot`, each kind once.
func _fill(r: Dictionary, e: Dictionary) -> void:
	var kinds: Array = r.loot.keys().filter(func(id: String) -> bool: return Items.has(id))
	for k in mini(kinds.size(), rng.randi_range(r.loot_count[0], r.loot_count[1])):
		var id: String = kinds.pop_at(rng.randi() % kinds.size())
		e.items.add(id, rng.randi_range(1, int(r.loot[id])))


## The note: on a post of the camp (`note_at`), else on the trunk nearest to it, else in its chest.
func _leave_note(r: Dictionary, corner: Vector3i, chest: Dictionary) -> void:
	if r.note == "" or not Items.has(r.note) or r.notes.is_empty():
		return
	# Nobody of the world wrote it (0), and its words are keys: each reads them in their own language (Notes.shown).
	var text := Notes.make(r.note, 0, r.author, r.notes[rng.randi() % r.notes.size()])
	var at: Variant = null
	if r.note_at.size() == 3:
		at = corner + Vector3i(r.note_at[0], r.note_at[1], r.note_at[2])
	else:
		at = _trunk_by(r, corner)
	if at != null:
		placed.put(r.note, at, {"turn": placed.wall_turn(r.note, at, 0), "text": text})
	elif not chest.is_empty():
		chest.items.add(r.note, 1, 0, null, Items.NORMAL_QUALITY, text)


## The cell before the south side of the trunk nearest to the camp, at the height of the eyes; null for none near.
func _trunk_by(r: Dictionary, corner: Vector3i) -> Variant:
	var best: Variant = null
	var middle := Vector2(corner.x + r.size[0] / 2.0, corner.z + r.size[1] / 2.0)
	for z in range(corner.z - TRUNK, corner.z + r.size[1] + TRUNK):
		for x in range(corner.x - TRUNK, corner.x + r.size[0] + TRUNK):
			var y: int = corner.y + 2
			if world.get_cell(x, y, z) != Mat.LOG or world.get_cell(x, y, z + 1) != Mat.AIR or world.surface_y(x, z + 1) != corner.y:
				continue
			if best == null or middle.distance_to(Vector2(x, z)) < middle.distance_to(Vector2(best.x, best.z)):
				best = Vector3i(x, y, z + 1)
	return best


## The day the last one was laid and which it was, for world.json; [] while there was none.
func to_saved() -> Array:
	return [last, last_id] if last >= 0.0 else []


## What to_saved gave, checked.
func from_saved(saved: Variant) -> void:
	if saved is Array and saved.size() == 2 and (saved[0] is float or saved[0] is int) and is_finite(saved[0]) and saved[1] is String:
		last = clampf(float(saved[0]), 0.0, clock.now())
		last_id = saved[1]
