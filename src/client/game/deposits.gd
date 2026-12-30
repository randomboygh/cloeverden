extends RefCounted
## The deposits the player has seen (decision 404, queue 2аг line 21): ore, clay, salt, peat and what lies on the ground
## and is broken off with a tool (plants with `on_map`: obsidian, sulphur, pumice, soapstone). The maps mark them
## (Minimap.draw_deposits) and the whole map's search finds them (MapSearch). Only what was seen is known: a cell open to
## the eye within SIGHT cells of the player (_seen), never ore inside the stone.
##
## `look` (Hud, every state update) asks for a look round the player once they moved MOVE cells, or RELOOK ms after the
## last; `step` (Hud, every frame) does it over frames, BUDGET µs each. One cell of a kind is kept for each chunk and band
## of BAND levels (`known`), which is enough to find the place again; near ones are one mark (`marks`). What is gone as the
## player is by it again (dug out) is forgotten. Kept with the player's map (MapKeeper: pack, take_kept) and passed to a
## teammate near with it (MapShare: piece, take_piece). Nothing of it goes to the server.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Items := preload("res://src/shared/content/items.gd")
const Grass := preload("res://src/shared/world/grass.gd")

## How far the player sees a deposit, cells.
const SIGHT := 12
## Cells walked, and ms gone by, between two looks.
const MOVE := 3
const RELOOK := 4000
## The time of a look a frame, µs.
const BUDGET := 400
const BAND := 16
const BAND_SHIFT := 4
## The most levels a world may have (a column of it is the bits of a number).
const LEVELS := 64
## Every so many columns the ground is looked over for what lies on it: such deposits lie in groups.
const EVERY := 2
## Deposits of a kind nearer than this (cells) are one mark; those of COMMON lands farther, there are many of them.
const NEAR := 28
const NEAR_COMMON := 56
## The roles of materials that are deposits, and of them the ones met at every step: from afar the map leaves them out.
const ROLES := ["ore", "bank", "salt", "peat"]
const COMMON := ["bank", "peat"]
## The most kept; the ones seen first go first. And the most marks the player took off.
const MOST := 8192
const HIDDEN_MOST := 256
## A piece passed to a teammate: a square of so many cells; its band in the pieces' keys, over every band of the caves'
## (CaveMap), so an older game takes it for a cave's piece that is none.
const PIECE_PX := 64
const PIECE_SHIFT := 6
const PIECE_BAND := 15
## What a kept deposit's pin on the screen goes by (Markers.pin_place), before its item.
const PIN := "deposit:"

## {Vector3i(chunk x, band, chunk z): {item: [cell, the game day it was seen]}}.
var known := {}
## The marks the player took off: [item, cell] each; what lies NEAR one is not marked.
var hidden: Array = []
## How often each piece was changed (MapShare), as Minimap.stamps.
var stamps := {}

## What is known changed: the maps are drawn again.
signal changed

## The kinds: item -> material index, or the plant's id; and of what they were made.
var _kinds := {}
var _kinds_of: Variant = null
var _common := {}
var _marks: Variant = null
var _looked := Vector3i(1 << 30, 0, 0)
var _looked_at := 0
var _from := Vector3i.ZERO
var _world: WorldData = null
var _under := false
var _day := 0
## The look under way: what is left to do, [chunk key with its band, item] each, and where in a chunk's cells or columns
## the first goes on.
var _todo: Array = []
var _at := 0
var _found := false


## item -> material index or plant id of all that is a deposit in the mods loaded.
func kinds() -> Dictionary:
	if not is_same(_kinds_of, Mat.RECORDS):
		_kinds_of = Mat.RECORDS
		_kinds = {}
		_common = {}
		for i in Mat.RECORDS.size():
			var r: Dictionary = Mat.RECORDS[i]
			var item: String = r.get("item", "")
			if r.get("role", "none") in ROLES and Items.has(item):
				_kinds[item] = i
				if r.role in COMMON:
					_common[item] = true
		for id: String in Plants.BY_ID:
			var p: Dictionary = Plants.BY_ID[id]
			if p.get("on_map", false) and not p.get("breaks_to", {}).is_empty():
				_kinds[p.breaks_to.keys()[0]] = id
	return _kinds


## Whether `item` is met at every step (clay, peat).
func is_common(item: String) -> bool:
	return kinds().has(item) and _common.has(item)


func near_of(item: String) -> int:
	return NEAR_COMMON if is_common(item) else NEAR


# --- Looking -------------------------------------------------------------------------------------

## The player stands on `level` at column `cell` of world `w`, `under` the ground or not, on game day `day`.
func look(w: WorldData, cell: Vector2i, level: int, under: bool, day: int) -> void:
	var at := Vector3i(cell.x, level, cell.y)
	var now := Time.get_ticks_msec()
	var off := (at - _looked).abs()
	if busy() or w == null or maxi(off.x, maxi(off.y, off.z)) < MOVE and now - _looked_at < RELOOK:
		return
	_looked = at
	_looked_at = now
	_world = w
	_from = at
	_under = under
	_day = day
	_at = 0
	_found = false
	for cz in range((at.z - SIGHT) >> WorldData.SHIFT, ((at.z + SIGHT) >> WorldData.SHIFT) + 1):
		for cx in range((at.x - SIGHT) >> WorldData.SHIFT, ((at.x + SIGHT) >> WorldData.SHIFT) + 1):
			if w.chunk_at(cx << WorldData.SHIFT, cz << WorldData.SHIFT) == null:
				continue
			var lies := _may_lie(w, cx << WorldData.SHIFT, cz << WorldData.SHIFT)
			for band in range(maxi(at.y - SIGHT, 0) >> BAND_SHIFT, (mini(at.y + SIGHT, w.size_y - 1) >> BAND_SHIFT) + 1):
				var key := Vector3i(cx, band, cz)
				for item: String in kinds():
					if lies or _kinds[item] is int or known.get(key, {}).has(item):
						_todo.append([key, item])


## Whether deposits may lie on the ground of the chunk from column (x0, z0) on, by its middle and its corners: in most
## lands none does, and their columns are not looked over.
static func _may_lie(w: WorldData, x0: int, z0: int) -> bool:
	var last := WorldData.CHUNK - 1
	for d: Vector2i in [Vector2i(last / 2, last / 2), Vector2i.ZERO, Vector2i(last, 0), Vector2i(0, last), Vector2i(last, last)]:
		var x := x0 + d.x
		var z := z0 + d.y
		if Grass.deposit_ground(w.get_cell(x, w.surface_y(x, z) - 1, z), w.biome_at(x, z)):
			return true
	return false


func busy() -> bool:
	return not _todo.is_empty()


## Goes on with the look under way for about `budget` µs.
func step(budget := BUDGET) -> void:
	if _todo.is_empty():
		return
	var until := Time.get_ticks_usec() + budget
	while not _todo.is_empty():
		var t: Array = _todo[-1]
		if _at > 0 or not _still(t[0], t[1]):
			var what: Variant = _kinds.get(t[1])
			var done := true
			if what is int:
				done = _look_cells(t[0], t[1], what, until)
			elif what is String:
				done = _look_ground(t[0], t[1], what, until)
			if not done:
				return
		_at = 0
		_todo.pop_back()
		if Time.get_ticks_usec() >= until:
			break
	if _todo.is_empty():
		_world = null
		if _found:
			_marks = null
			changed.emit()


## Whether the deposit of `item` known at `key` needs no look: it is there still, or too far to tell. One gone is
## forgotten.
func _still(key: Vector3i, item: String) -> bool:
	var e: Array = known.get(key, {}).get(item, [])
	if e.is_empty():
		return false
	var off: Vector3i = e[0] - _from
	if off.length_squared() > SIGHT * SIGHT:
		return true
	if _there(e[0], _kinds[item]):
		e[1] = _day
		return true
	_forget(key, item)
	_found = true
	return false


func _there(c: Vector3i, what: Variant) -> bool:
	return _world.get_cell(c.x, c.y, c.z) == what if what is int else what in Grass.plants_on(_world, c.x, c.y, c.z)


## Looks through the cells of material `m` in the chunk and band `key` from `_at` on for one the player sees; false when
## the time is up.
func _look_cells(key: Vector3i, item: String, m: int, until: int) -> bool:
	var ch: WorldData.Chunk = _world.chunk_at(key.x << WorldData.SHIFT, key.z << WorldData.SHIFT)
	if ch == null:
		return true
	var lo := maxi(key.y << BAND_SHIFT, _from.y - SIGHT) * WorldData.LAYER
	var end := (mini(((key.y + 1) << BAND_SHIFT) - 1, _from.y + SIGHT) + 1) * WorldData.LAYER
	var i := ch.cells.find(m, maxi(lo, _at))
	while i >= 0 and i < end:
		var c := Vector3i((key.x << WorldData.SHIFT) + (i & (WorldData.CHUNK - 1)), i / WorldData.LAYER,
			(key.z << WorldData.SHIFT) + ((i % WorldData.LAYER) >> WorldData.SHIFT))
		if (c - _from).length_squared() <= SIGHT * SIGHT and ch.natural[i] != 0 and _seen(c):
			_note(key, item, c, _day)
			return true
		if Time.get_ticks_usec() >= until:
			_at = i + 1
			return false
		i = ch.cells.find(m, i + 1)
	return true


## The same for what lies on the ground (plant `id`): the tops of every EVERYth column.
func _look_ground(key: Vector3i, item: String, id: String, until: int) -> bool:
	var x0 := key.x << WorldData.SHIFT
	var z0 := key.z << WorldData.SHIFT
	var wide := WorldData.CHUNK / EVERY
	while _at < wide * wide:
		var x := x0 + _at % wide * EVERY
		var z := z0 + _at / wide * EVERY
		_at += 1
		var c := Vector3i(x, _world.surface_y(x, z) - 1, z)
		if c.y >> BAND_SHIFT == key.y and (c - _from).length_squared() <= SIGHT * SIGHT \
				and Grass.deposit_ground(_world.get_cell(x, c.y, z), _world.biome_at(x, z)) \
				and id in Grass.plants_on(_world, x, c.y, z) and _seen(c):
			_note(key, item, c, _day)
			return true
		if Time.get_ticks_usec() >= until:
			return _at >= wide * wide
	return true


const SIDES: Array[Vector3i] = [Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]


## Whether the player sees cell `c`: a side of it is open (air, water), and either the open sky is over that side, which
## the camera looks from, while the player is not under the ground, or nothing stands between it and the player's eyes.
func _seen(c: Vector3i) -> bool:
	for s in SIDES:
		var o := c + s
		if Mat.is_solid(_world.get_cell(o.x, o.y, o.z)) or _world.chunk_at(o.x, o.z) == null:
			continue
		if not _under and _open_sky(o) or _clear(o):
			return true
	return false


func _open_sky(o: Vector3i) -> bool:
	for y in range(o.y + 1, _world.size_y):
		if Mat.is_roof(_world.get_cell(o.x, y, o.z)):
			return false
	return true


## Whether nothing solid stands on the line from the player's eyes to the open cell `o`.
func _clear(o: Vector3i) -> bool:
	var from := Vector3(_from) + Vector3(0.5, 1.5, 0.5)
	var way := Vector3(o) + Vector3(0.5, 0.5, 0.5) - from
	var n := ceili(way.length() * 2.0)
	for i in range(1, n):
		var p := Vector3i((from + way * (float(i) / n)).floor())
		if p != o and Mat.is_solid(_world.get_cell(p.x, p.y, p.z)):
			return false
	return true


# --- What is known -------------------------------------------------------------------------------

func _note(key: Vector3i, item: String, c: Vector3i, day: int) -> void:
	if not known.has(key):
		while known.size() >= MOST:
			known.erase(known.keys()[0])
		known[key] = {}
	known[key][item] = [c, day]
	_bump(key)
	_found = true


func _forget(key: Vector3i, item: String) -> void:
	known[key].erase(item)
	if known[key].is_empty():
		known.erase(key)
	_bump(key)


func _bump(key: Vector3i) -> void:
	var p := _piece_of(key)
	stamps[p] = int(stamps.get(p, 0)) + 1


## The marks: {"item", "cell" (Vector3i), "day"} each, those of a kind near each other one, without those taken off.
func marks() -> Array:
	if _marks != null:
		return _marks
	_marks = []
	# The marks made so far by item and square of the item's reach: only those of the squares round it are looked at.
	var by := {}
	for key: Vector3i in known:
		for item: String in known[key]:
			var e: Array = known[key][item]
			var near := near_of(item)
			var c := Vector2i(e[0].x, e[0].z)
			var sq := Vector2i(floori(c.x / float(near)), floori(c.y / float(near)))
			var mine: Variant = null
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					for m: Dictionary in by.get([item, sq + Vector2i(dx, dz)], []):
						if _apart(m.cell, e[0]) < near:
							mine = m
			if mine != null:
				mine.day = maxi(mine.day, e[1])
			elif not _is_hidden(item, e[0], near):
				var m := {"item": item, "cell": e[0], "day": e[1]}
				_marks.append(m)
				if not by.has([item, sq]):
					by[[item, sq]] = []
				by[[item, sq]].append(m)
	return _marks


static func _apart(a: Vector3i, b: Vector3i) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


func _is_hidden(item: String, c: Vector3i, near: int) -> bool:
	return hidden.any(func(h: Array) -> bool: return h[0] == item and _apart(h[1], c) < near)


## Takes mark `m` off the maps for good.
func hide(m: Dictionary) -> void:
	if hidden.size() >= HIDDEN_MOST:
		hidden.pop_front()
	hidden.append([m.item, m.cell])
	_marks = null
	changed.emit()


## The pin of mark `m` for Markers.pin_place, whether pin `p` is one, and its item.
static func pin_of(m: Dictionary) -> Array:
	return [PIN + m.item, m.cell.x, m.cell.z]


static func is_pin(p: Array) -> bool:
	return str(p[0]).begins_with(PIN)


static func item_of(p: Array) -> String:
	return str(p[0]).trim_prefix(PIN)


## Whether a deposit of pin `p` is known there still.
func holds(p: Array) -> bool:
	var item := item_of(p)
	return marks().any(func(m: Dictionary) -> bool: return m.item == item and _apart(m.cell, Vector3i(p[1], 0, p[2])) < near_of(item))


# --- Kept between the visits (MapKeeper), passed to a teammate (MapShare) ------------------------

func pack() -> Dictionary:
	return {} if known.is_empty() and hidden.is_empty() else {"known": known, "hidden": hidden}


## Takes what the earlier visits left (pack, read from a file: every word of it is checked).
func take_kept(d: Dictionary) -> void:
	known.clear()
	hidden.clear()
	var all: Variant = d.get("known")
	for key: Variant in all if all is Dictionary else {}:
		if not (key is Vector3i and all[key] is Dictionary) or known.size() >= MOST:
			continue
		for id: Variant in all[key]:
			var e: Variant = all[key][id]
			var item := Items.canon(id) if id is String else ""
			if e is Array and e.size() == 2 and e[0] is Vector3i and e[1] is int and _key_of(e[0]) == key and kinds().has(item):
				if not known.has(key):
					known[key] = {}
				known[key][item] = [e[0], e[1]]
	var off: Variant = d.get("hidden")
	for h: Variant in off if off is Array else []:
		if h is Array and h.size() == 2 and h[0] is String and h[1] is Vector3i and hidden.size() < HIDDEN_MOST:
			hidden.append([Items.canon(h[0]), h[1]])
	_marks = null
	changed.emit()


static func _key_of(c: Vector3i) -> Vector3i:
	return Vector3i(c.x >> WorldData.SHIFT, c.y >> BAND_SHIFT, c.z >> WorldData.SHIFT)


static func _piece_of(key: Vector3i) -> Vector3i:
	var by := PIECE_SHIFT - WorldData.SHIFT
	return Vector3i(key.x >> by, PIECE_BAND, key.z >> by)


## The pieces that hold anything.
func pieces() -> Array:
	var out := {}
	for key: Vector3i in known:
		out[_piece_of(key)] = true
	return out.keys()


## Piece `p` for a teammate: [item, cell] each as bytes, empty for none.
func piece(p: Vector3i) -> PackedByteArray:
	var out := []
	var by := PIECE_SHIFT - WorldData.SHIFT
	for z in 1 << by:
		for x in 1 << by:
			for band in range(LEVELS >> BAND_SHIFT):
				var e: Dictionary = known.get(Vector3i((p.x << by) + x, band, (p.z << by) + z), {})
				for item: String in e:
					out.append([item, e[item][0]])
	return PackedByteArray() if out.is_empty() else var_to_bytes(out)


## Takes piece `p` of a teammate's (`data`, what another's game sent: every word of it is checked) as seen on game day
## `day`; true when anything of it is new.
func take_piece(p: Vector3i, data: PackedByteArray, day: int) -> bool:
	var all: Variant = bytes_to_var(data) if data.size() >= 8 else null
	if not all is Array:
		return false
	var new := false
	for e: Variant in all:
		if not (e is Array and e.size() == 2 and e[0] is String and e[1] is Vector3i and kinds().has(e[0])):
			continue
		var c: Vector3i = e[1]
		var key := _key_of(c)
		if c.y < 0 or c.y >= LEVELS or _piece_of(key) != p or known.get(key, {}).has(e[0]) \
				or not known.has(key) and known.size() >= MOST:
			continue
		if not known.has(key):
			known[key] = {}
		known[key][e[0]] = [c, day]
		new = true
	if new:
		stamps[p] = int(stamps.get(p, 0)) + 1
		_marks = null
		changed.emit()
	return new
