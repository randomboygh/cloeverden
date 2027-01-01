extends RefCounted
## Drawings in chalk, charcoal and ochre (backlog 2аг item 8, decision 401): what players drew on the walls and the floors
## of the world. A face of a cell holds DOTS by DOTS points, each empty or of one of the three inks (an item's `ink`), two
## bits a point; only a material with `draws` takes them, on a whole face with open air before it. A piece of ink lasts
## for `ink.points` new points, erasing is free. Who may build at the wall may draw there and erase. Three rains wash a
## drawing under the open sky off, one under a roof or in a cave stays; it goes with its wall. The server holds the rules;
## a client keeps a copy (take), its look is DrawingsView's.

const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Lang := preload("res://src/shared/content/lang.gd")

const CELL := WorldData.CELL
## Points along a side of a face, and the bytes of all of them.
const DOTS := 8
const BYTES := DOTS * DOTS / 4
const INKS := 3
## The ways a face looks: the walls' four, then the floor's.
const TOP := 4
const WAYS: Array[Vector3i] = [Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), Vector3i(0, 1, 0)]
## What a rain leaves: a drawing is fresh (0), then paler twice, then gone.
const GONE := 3
## The most faces a request may bring (a canvas of 12 by 12 blocks), how far from the one drawing they may be (world
## units), and how many a chunk and a world hold.
const MOST := 144
const REACH := 9.0
const CHUNK_MOST := 700
const WORLD_MOST := 20000
## Seconds of rain that wash, how hard it must fall for it (no drizzle), seconds between two steps and chunks looked at in one.
const WASH_AFTER := 30.0
const WASH_RAIN := 0.2
const EVERY := 1.0
const LOOK := 6
## Faces of a chunk looked at in its turn, whether their walls still stand (what no signal told of).
const LOOK_FACES := 32
## The bytes of a face packed (pack): its column in the chunk, its level (two), its way and stage, its points.
const RECORD := 4 + BYTES

## The faces of chunk `key` that changed: Array of Vector4i(cell, way).
signal changed(key: Vector2i, faces: Array)

var world
var placed
var clock
var territory
## chunk -> {Vector4i(cell, way): [the points, the stage]}.
var chunks := {}
## How many faces there are in all.
var count := 0
## The rains the world has had that washed, and by chunk how many of them its drawings have been through.
var rains := 0
var seen := {}
var _wait := 0.0
var _rained := 0.0
var _next := 0
## Cells changed since the last step, whose faces are looked at in it.
var _dirty := {}


static func key_of(f: Vector4i) -> Vector2i:
	return WorldData.chunk_key(f.x, f.z)


static func front(f: Vector4i) -> Vector3i:
	return Vector3i(f.x, f.y, f.z) + WAYS[f.w]


## The way a face looks by the step out of its block, -1 for one nothing is drawn on (a ceiling).
static func way_of(normal: Vector3i) -> int:
	return WAYS.find(normal)


static func blank() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(BYTES)
	return out


## The ink (0 none) of point x, y of a face: from its left and its top, as one who looks at it sees it (a floor's from the
## north-west).
static func dot(points: PackedByteArray, x: int, y: int) -> int:
	var i := y * DOTS + x
	return points[i >> 2] >> ((i & 3) * 2) & 3


static func set_dot(points: PackedByteArray, x: int, y: int, ink: int) -> void:
	var i := y * DOTS + x
	var at := (i & 3) * 2
	points[i >> 2] = points[i >> 2] & ~(3 << at) & 255 | ink << at


static func is_blank(points: PackedByteArray) -> bool:
	return points.count(0) == points.size()


## The points of each ink (by its number, 0 unused) that turn a face from `was` (its points; null: bare) at `stage` into
## `now`. A washed drawing that gets anything new is gone over whole; only rubbing out is free and leaves it as pale.
static func cost(was: Variant, stage: int, now: PackedByteArray) -> PackedInt32Array:
	var fresh := PackedInt32Array([0, 0, 0, 0])
	var whole := PackedInt32Array([0, 0, 0, 0])
	var any := false
	for i in DOTS * DOTS:
		var ink := now[i >> 2] >> ((i & 3) * 2) & 3
		if ink == 0:
			continue
		whole[ink] += 1
		if was == null or was[i >> 2] >> ((i & 3) * 2) & 3 != ink:
			fresh[ink] += 1
			any = true
	return whole if any and stage > 0 else fresh


## The item of ink `ink` (1..INKS): {"id", "points"}, empty when no mod has it.
static func ink_item(ink: int) -> Dictionary:
	for id: String in Items.IDS:
		if int(Items.get_item(id).get("ink", {}).get("amount", 0)) == ink:
			return {"id": id, "points": maxi(1, int(Items.get_item(id).ink.points))}
	return {}


## Whether a face `f` of `w` takes a drawing: a material that `draws`, a whole block with its corners on, open air before it.
static func takes(w, f: Vector4i) -> bool:
	if f.w < 0 or f.w > TOP or f.y < 0 or f.y >= w.size_y:
		return false
	if not Mat.draws(w.get_cell(f.x, f.y, f.z)):
		return false
	var o := front(f)
	if o.y >= w.size_y or w.get_cell(o.x, o.y, o.z) != Mat.AIR:
		return false
	return w.form_at(f.x, f.y, f.z) == WorldData.FORM_CUBE and w.slope_mask(f.x, f.y, f.z) == WorldData.FULL \
		and w.corner_cuts(f.x, f.y, f.z) == 0 and w.corner_fills(o.x, o.y, o.z) == 0


## [points, stage] of face `f`, empty when nothing is drawn there.
func at(f: Vector4i) -> Array:
	return chunks.get(key_of(f), {}).get(f, [])


## `who` draws: `faces` (Vector3i cells) looking `way`, `points` the BYTES of each as they shall be. All of it or nothing:
## true when it is drawn, false with a word to them.
func draw(who, way: int, faces: Array, points: PackedByteArray) -> bool:
	if way < 0 or way > TOP or faces.is_empty() or faces.size() > MOST or points.size() != faces.size() * BYTES:
		return false
	var from: Vector3 = who.position
	var sum := PackedInt32Array([0, 0, 0, 0])
	var todo := {}
	var more := {}
	for i in faces.size():
		if not faces[i] is Vector3i:
			return false
		var c: Vector3i = faces[i]
		var f := Vector4i(c.x, c.y, c.z, way)
		if todo.has(f):
			return false
		if ((Vector3(c) + Vector3(0.5, 0.5, 0.5)) * CELL).distance_to(from) > REACH or world.chunk_at(c.x, c.z) == null:
			who.nag("draw", "[too_far]")
			return false
		var now := points.slice(i * BYTES, (i + 1) * BYTES)
		var had := at(f)
		if had.is_empty() and is_blank(now):
			continue
		if not is_blank(now) and not takes(world, f):
			who.nag("draw", "[draw_not_here]")
			return false
		if territory != null and not territory.may(who, c, "build"):
			return false
		var key := key_of(f)
		if seen.get(key, rains) < rains:
			_wash(key)
			had = at(f)
		var paid := cost(had[0] if not had.is_empty() else null, had[1] if not had.is_empty() else 0, now)
		for k in range(1, INKS + 1):
			sum[k] += paid[k]
		var kept: int = had[1] if not had.is_empty() and paid[1] + paid[2] + paid[3] == 0 else 0
		todo[f] = [now, kept]
		if had.is_empty():
			more[key] = more.get(key, 0) + 1
	var added := 0
	for key: Vector2i in more:
		added += more[key]
		if chunks.get(key, {}).size() + more[key] > CHUNK_MOST:
			who.nag("draw", "[draw_too_many]")
			return false
	if count + added > WORLD_MOST:
		who.nag("draw", "[draw_too_many]")
		return false
	if not _pay(who, sum):
		return false
	var told := {}
	for f: Vector4i in todo:
		_lay(f, todo[f][0], todo[f][1])
		var key := key_of(f)
		if not told.has(key):
			told[key] = []
		told[key].append(f)
	for key: Vector2i in told:
		changed.emit(key, told[key])
	return true


## Takes the ink of `sum` points out of the bag of `who`: a piece goes once all its points are drawn, what is gone of the
## one begun is kept with the player (Character.inks). False with a word when there is too little.
func _pay(who, sum: PackedInt32Array) -> bool:
	for k in range(1, INKS + 1):
		if sum[k] == 0:
			continue
		var item := ink_item(k)
		if item.is_empty() or int(who.inks.get(item.id, 0)) + sum[k] > who.inventory.count(item.id) * int(item.points):
			who.nag("draw", Lang.line("[draw_too_little]", [Items.title(item.id) if not item.is_empty() else ""]))
			return false
	for k in range(1, INKS + 1):
		if sum[k] == 0:
			continue
		var item := ink_item(k)
		var spent: int = int(who.inks.get(item.id, 0)) + sum[k]
		if spent >= item.points:
			who.inventory.remove(item.id, spent / int(item.points))
			spent %= int(item.points)
		who.inks[item.id] = spent
	return true


func _lay(f: Vector4i, points: PackedByteArray, stage: int) -> void:
	var key := key_of(f)
	if stage >= GONE or is_blank(points):
		if chunks.has(key) and chunks[key].erase(f):
			count -= 1
			if chunks[key].is_empty():
				chunks.erase(key)
				seen.erase(key)
		return
	if not chunks.has(key):
		chunks[key] = {}
		seen[key] = rains
	if not chunks[key].has(f):
		count += 1
	chunks[key][f] = [points, stage]


## A cell changed: the drawings on it and on what it stands before are looked at in the next step.
func cell_changed(c: Vector3i) -> void:
	if count > 0:
		_dirty[c] = true


func cells_set(cells: Array[Vector3i]) -> void:
	for c in cells:
		cell_changed(c)


## The drawings over `seconds` of play: those whose wall went go, a rain that has lasted WASH_AFTER seconds is counted, and
## LOOK chunks in their turn are gone over: what the rains since they were last seen left (one chunk washed a step).
func step(seconds: float) -> void:
	if clock != null:
		if clock.WEATHERS[clock.weather].get("rain", 0.0) > WASH_RAIN:
			var before := _rained
			_rained += seconds
			if before < WASH_AFTER and _rained >= WASH_AFTER:
				rains += 1
		else:
			_rained = 0.0
	if not _dirty.is_empty():
		_look_dirty()
	_wait -= seconds
	if _wait > 0.0 or chunks.is_empty():
		return
	_wait = EVERY
	var keys := chunks.keys()
	for i in mini(LOOK, keys.size()):
		_next = (_next + 1) % keys.size()
		var key: Vector2i = keys[_next]
		var c = world.chunk_at(key.x * WorldData.CHUNK, key.y * WorldData.CHUNK)
		if c == null or not c.final:
			continue
		var faces: Array = chunks[key].keys()
		var from := Dice.below(faces.size())
		_drop_lost(key, faces.slice(from, from + LOOK_FACES))
		if chunks.has(key) and seen.get(key, rains) < rains:
			_wash(key)
			return


## The faces drawn on in the chunk `key`.
func faces_in(key: Vector2i) -> Array:
	return chunks.get(key, {}).keys()


func _look_dirty() -> void:
	var by_chunk := {}
	for c: Vector3i in _dirty:
		for w in WAYS.size():
			for f: Vector4i in [Vector4i(c.x, c.y, c.z, w), Vector4i(c.x - WAYS[w].x, c.y - WAYS[w].y, c.z - WAYS[w].z, w)]:
				var key := key_of(f)
				if chunks.has(key) and chunks[key].has(f):
					if not by_chunk.has(key):
						by_chunk[key] = {}
					by_chunk[key][f] = true
	_dirty.clear()
	for key: Vector2i in by_chunk:
		_drop_lost(key, by_chunk[key].keys())


## Takes away those of `faces` of chunk `key` that have no wall any more.
func _drop_lost(key: Vector2i, faces: Array) -> void:
	var lost := faces.filter(func(f: Vector4i) -> bool: return not takes(world, f))
	for f: Vector4i in lost:
		_lay(f, PackedByteArray(), GONE)
	if not lost.is_empty():
		changed.emit(key, lost)


## The rains chunk `key` has not been through wash what is under the open sky there; where it never rains they do nothing.
func _wash(key: Vector2i) -> void:
	var by: int = rains - seen.get(key, rains)
	seen[key] = rains
	var paler := []
	for f: Vector4i in chunks[key].keys():
		var o := front(f)
		if placed != null and placed.covered(o) or world.roof_level(o.x, o.z) > o.y:
			continue
		if Biomes.sandstorms(world.biome_at(f.x, f.z)):
			continue
		var had: Array = chunks[key][f]
		_lay(f, had[0], had[1] + by)
		paler.append(f)
		if not chunks.has(key):
			break
	if not paler.is_empty():
		changed.emit(key, paler)


## `faces` of chunk `key` (all of them for null) as bytes for the save and the clients: RECORD each, a face that is gone with
## the stage GONE.
func pack(key: Vector2i, faces: Variant = null) -> PackedByteArray:
	var out := PackedByteArray()
	var here: Dictionary = chunks.get(key, {})
	for f: Vector4i in (here.keys() if faces == null else faces):
		var had: Array = here.get(f, [blank(), GONE])
		out.append((f.z & WorldData.MASK) << 4 | (f.x & WorldData.MASK))
		out.append(f.y & 255)
		out.append(f.y >> 8)
		out.append(f.w << 2 | had[1])
		out.append_array(had[0])
	return out


## Puts the faces of `bytes` (pack) into chunk `key`: what a client is told, or a save. What does not fit is left out.
func take(key: Vector2i, bytes: PackedByteArray) -> void:
	if bytes.size() % RECORD != 0:
		return
	var told := []
	for i in range(0, bytes.size(), RECORD):
		var way := bytes[i + 3] >> 2
		if way > TOP:
			continue
		var f := Vector4i(key.x * WorldData.CHUNK + (bytes[i] & 15), bytes[i + 1] | bytes[i + 2] << 8, key.y * WorldData.CHUNK + (bytes[i] >> 4), way)
		_lay(f, bytes.slice(i + 4, i + RECORD), bytes[i + 3] & 3)
		told.append(f)
	if not told.is_empty():
		changed.emit(key, told)


## The client let go of chunk `key`.
func forget_chunk(key: Vector2i) -> void:
	if not chunks.has(key):
		return
	var faces: Array = chunks[key].keys()
	count -= faces.size()
	chunks.erase(key)
	seen.erase(key)
	changed.emit(key, faces)


func to_saved() -> Dictionary:
	var out := []
	for key: Vector2i in chunks:
		out.append([key.x, key.y, seen.get(key, rains), Marshalls.raw_to_base64(pack(key))])
	return {"rains": rains, "chunks": out}


func from_saved(saved: Variant) -> void:
	chunks = {}
	seen = {}
	count = 0
	rains = 0
	if not saved is Dictionary:
		return
	rains = maxi(0, int(saved.get("rains", 0)))
	var list: Variant = saved.get("chunks")
	for c: Variant in (list if list is Array else []):
		if not c is Array or c.size() != 4 or not c[3] is String or not (c[0] is float or c[0] is int) \
				or not (c[1] is float or c[1] is int) or not (c[2] is float or c[2] is int):
			continue
		var key := Vector2i(int(c[0]), int(c[1]))
		take(key, Marshalls.base64_to_raw(c[3]))
		if chunks.has(key):
			seen[key] = clampi(int(c[2]), 0, rains)
