extends RefCounted
## What every unit test file under tests/unit/ extends: the shared scripts under test as consts
## (a file preloads the client and server scripts it tests itself, so a script that does not
## compile fails only the files that use it, audit TEST-16),
## `_check`, and the helpers more than one file needs. A file groups the tests of one topic
## and lists them in `run`; run_tests.gd runs the files and adds up the counts.

const Mat := preload("res://src/shared/content/materials.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const TestGround := preload("res://src/shared/world/test_manor.gd")
const VoxelRaycast := preload("res://src/shared/world/voxel_raycast.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Felling := preload("res://src/shared/game/hands/felling.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Yaml := preload("res://src/shared/content/yaml.gd")
const Content := preload("res://src/shared/content/content.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Items := preload("res://src/shared/content/items.gd")
const Starts := preload("res://src/shared/content/starts.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Storms := preload("res://src/shared/game/nature/storms.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const Workshop := preload("res://src/shared/game/craft/workshop.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const Wildlife := preload("res://src/shared/game/beasts/wildlife.gd")
const Rules := preload("res://src/shared/game/rules.gd")
const Session := preload("res://src/shared/game/session.gd")
const Vitals := preload("res://src/shared/game/player/vitals.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const CraftQueue := preload("res://src/shared/game/craft/craft_queue.gd")
const Knowledge := preload("res://src/shared/game/player/knowledge.gd")
const Finds := preload("res://src/shared/game/player/finds.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")

var checks := 0
var failures := 0


func run() -> void:
	pass


## Seeds the rules' dice and the global generator by `name` (a test function's): its
## statistics no longer move when another function before it draws more or fewer
## (audit TEST-108; run_tests seeds once a file).
static func reseed(name: String) -> void:
	preload("res://src/shared/game/dice.gd").reseed(hash(name))
	seed(hash(name))


func _check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: " + what)


## Writes `text` into the file at `path` (a temporary mod's data), making its folder.
func _write_file(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## Removes folder `dir` with all it holds (a temporary mod).
func _remove(dir: String) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_remove("%s/%s" % [dir, sub])
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute("%s/%s" % [dir, f])
	DirAccess.remove_absolute(dir)


## Brings a chunk to `stage` the way the game does: its own earlier stages first, then for
## its shapes the trees of the chunks around it (WorldGen.needed).
func _ensure_stage(gen, key: Vector2i, stage: int) -> void:
	if gen.stage_of(key) >= stage:
		return
	_ensure_stage(gen, key, stage - 1)
	if stage > WorldGen.PLANTED:
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				_ensure_stage(gen, key + Vector2i(dx, dz), stage - 1)
	gen.run(key, stage)


## A world of `seed` made at once over four by four chunks at its spawn: {"gen", "world",
## "area" (the chunk keys, row by row)}.
func _land(seed_value: int, options := {}) -> Dictionary:
	var gen := WorldGen.new(seed_value, 40, options)
	var from := WorldData.chunk_key(gen.spawn_guess.x, gen.spawn_guess.z) - Vector2i(2, 2)
	gen.generate_area(from, from + Vector2i(4, 4))
	var area := []
	for cz in range(from.y, from.y + 4):
		for cx in range(from.x, from.x + 4):
			area.append(Vector2i(cx, cz))
	return {"gen": gen, "world": gen.world, "area": area}


## True when the chunks `keys` have the same cells and shapes in both worlds.
func _same(a: WorldData, b: WorldData, keys: Array) -> bool:
	for key: Vector2i in keys:
		var ca: WorldData.Chunk = a.chunks.get(key)
		var cb: WorldData.Chunk = b.chunks.get(key)
		if ca == null or cb == null or ca.cells != cb.cells or ca.shapes != cb.shapes:
			return false
	return true


func _same_cells(a: WorldData, b: WorldData, keys: Array) -> bool:
	for key: Vector2i in keys:
		var ca: WorldData.Chunk = a.chunks.get(key)
		var cb: WorldData.Chunk = b.chunks.get(key)
		if ca == null or cb == null or ca.cells != cb.cells:
			return false
	return true


## The shapes the meshes of the shaped chunks among `keys` read: the chunk and a
## column around it (the shapes of a chunk not shaped yet are only a draft).
func _same_view(gen, a: WorldData, b: WorldData, keys: Array) -> bool:
	for key: Vector2i in keys:
		if gen.stage_of(key) < WorldGen.SHAPED:
			continue
		var x0 := key.x * WorldData.CHUNK
		var z0 := key.y * WorldData.CHUNK
		var x1 := x0 + WorldData.CHUNK
		var z1 := z0 + WorldData.CHUNK
		if a.padded(true, 0, x0 - 1, z0 - 1, x1 + 1, z1 + 1) != b.padded(true, 0, x0 - 1, z0 - 1, x1 + 1, z1 + 1):
			return false
	return true


## The one acting, for the rules in src/shared/game/ without the client (see WorldActions).
## A character standing at `at` (see Character).
class Survivor extends "res://src/shared/game/player/character.gd":
	var at := Vector3.ZERO
	var back_at := Vector3.ZERO
	## What the hands hold; the first is the hand in use.
	var hands := ["", ""]
	## What the character was told (say), in order.
	var said: Array[String] = []

	func _where() -> Vector3:
		return at

	func say(text: String) -> void:
		said.append(text)

	func in_hands() -> Array:
		return hands

	func _came_back(to: Vector3) -> void:
		back_at = to

	func feet() -> Vector3i:
		return Vector3i((at / WorldData.CELL).floor())

	func facing_step() -> Vector2i:
		return Vector2i(0, -1)

	func moving() -> bool:
		return false

	func overlaps_cell(_cell: Vector3i) -> bool:
		return false

	func held() -> String:
		return hands[0]

	func tool() -> Dictionary:
		return Tools.of(hands[0])

	func brush() -> Dictionary:
		return Tools.BRUSHES[0]

	func use_tool() -> void:
		pass


class Who extends RefCounted:
	var inventory := Inventory.new()
	var vitals := Vitals.new()
	var finds := Finds.new()
	var position := Vector3.ZERO
	## The fishing line's float, a bite at it and which float it is (Fishing).
	var line := Vector3.INF
	var bite := false
	var line_float := 1
	var held_back: Array[Vector3] = []
	var heavy_told := false
	## Points drawn with the piece of each ink begun (Drawings).
	var inks := {}
	var sacks: Array[Vector3] = []
	var item := ""
	var said: Array[String] = []
	## Till when it whistles (ActionsTame.whistle).
	var whistling_until := 0.0
	## Where it looks (see facing_step).
	var facing := Vector2i(0, -1)
	## The vessel it sits in (ActionsBoat): its item, id and seat.
	var riding := ""
	var vessel := 0
	var seat := 0
	## The brush it places with (Tools.BRUSHES).
	var brush_index := 0
	## A bed it reaps is sown again (ActionsFarm.resow): off here, farming_test._test_resow turns it on.
	var resow := false

	func feet() -> Vector3i:
		return Vector3i((position / WorldData.CELL).floor())

	func facing_step() -> Vector2i:
		return facing

	func moving() -> bool:
		return false

	func overlaps_cell(_cell: Vector3i) -> bool:
		return false

	func held() -> String:
		return item

	func tool() -> Dictionary:
		return Tools.of(item)

	func brush() -> Dictionary:
		return Tools.BRUSHES[brush_index]

	func act(_action: String, _role := "") -> bool:
		return true

	func is_dead() -> bool:
		return false

	func give(id: String, n: int, worn := 0, q := Inventory.NORMAL, text := "", _quiet := false) -> int:
		return inventory.add(id, n, worn, null, q, text)

	func note(_stat: String, _n: float = 1.0) -> void:
		pass

	func use_tool() -> void:
		pass

	## What was laid at the feet ([kind, data]).
	var laid: Array = []

	func lay(kind: String, data: Variant, _until := -1.0, _grave := {}) -> Vector3:
		laid.append([kind, data])
		return position

	# What was said as the player reads it (a Lang.line put together, in the source language).
	func nag(_reason: String, text: String) -> void:
		said.append(Lang.t(text))

	func say(text: String) -> void:
		said.append(Lang.t(text))

	func move_to(at: Vector3) -> void:
		position = at



## The one acting with a Placed of its own (the build rules reach it as `who.placed`).
class Builder extends Who:
	var placed


## `who` with one `id` in its bag.
func _with(who, id: String):
	who.inventory.add(id, 1)
	return who


## A world `size` cells square with a floor of stone at y 0 (the cells above are air).
func _flat(size := 48) -> WorldData:
	var w := WorldData.new(40, Vector2i(size, size))
	for z in size:
		for x in size:
			w.set_cell(x, 0, z, Mat.STONE)
	return w


## A shore of wild dirt going down into a lake steeper than a level a cell, east and south: the low corners of its
## blocks go on down into the cells below (WorldData._deep_corner). The lake lies over the sea, its surface half a cell
## lower than the sea's in its own cell: a body stands down there, where the sea would hold it up (Body.STAND_DEPTH).
func _steep_shore() -> WorldData:
	const LAKE := 8
	var w := WorldData.new(16, Vector2i(16, 16))
	w.sea_level = 4
	for z in 16:
		for x in 16:
			var land := clampi(floori(9.5 - (x - 8) - 1.5 * (z - 8)), 1, 14)
			for y in maxi(land, LAKE + 1):
				w.set_cell(x, y, z, Mat.DIRT if y < land else Mat.WATER)
				w.set_natural(x, y, z, y < land)
	w.refresh_shapes()
	return w


## The things set in world `w`, with the footprints read.
func _placed(w: WorldData) -> Placed:
	var placed := Placed.new()
	placed.world = w
	placed.read_footprints()
	return placed


## The land (Territory) where player `by` holds the cells from `lo` to `hi` (x and z, whole squares of two by two:
## `lo` even, `hi` odd) round level 1; the others may only walk there.
func _held(by: int, lo: Vector2i, hi: Vector2i):
	var land = load("res://src/shared/game/people/territory.gd").new()
	var id: int = land.add_claim(by, {"cell": Vector3i(lo.x, 1, lo.y)}, "Аня")
	var all := []
	for z in range(lo.y >> 1, (hi.y >> 1) + 1):
		for x in range(lo.x >> 1, (hi.x >> 1) + 1):
			all.append(Vector2i(x, z))
	land._assign(all, id)
	return land


## Body `body` (its world set) from `at` with the stick at `stick` for `secs` seconds, or till `there` (called with
## where its feet are) says it came: where its feet are then, in cells.
func _push(body, at: Vector3, stick: Vector2, secs: float, there := Callable()) -> Vector3:
	body.move_input = stick
	for i in int(secs * 60.0):
		at = body.step(at * WorldData.CELL, 1.0 / 60.0, false) / WorldData.CELL
		if there.is_valid() and there.call(at):
			break
	return at


## The ladders of world `w`, each [the cell of its foot, the level over its top link, the way to its back].
func _ladders(w: WorldData) -> Array:
	var out := []
	for foot: Vector3i in w.ladders:
		if w.ladders.has(foot + Vector3i.DOWN):
			continue
		var top := foot.y + 1
		while w.ladders.has(Vector3i(foot.x, top, foot.z)):
			top += 1
		var side: Vector3i = Placed.SIDES[w.ladders[foot]]
		out.append([foot, top, Vector2(side.x, side.z)])
	return out


## Up ladder `l` (_ladders) of world `w`: walked to from the cell before its foot, or from one beside it where there is
## no way from there, then the stick held toward it for `secs` seconds or till `there` (_push): [the body, where its
## feet are then].
func _up_ladder(w: WorldData, l: Array, secs: float, there := Callable()) -> Array:
	var body := Body.new()
	body.world = w
	body.on_ground = true
	var foot := Vector3(l[0]) + Vector3(0.5, 0.0, 0.5)
	for way: Vector2 in [l[2], l[2].orthogonal(), -l[2].orthogonal()]:
		var from := foot - Vector3(way.x, 0.0, way.y)
		if body.standing(from * WorldData.CELL) and not body._collides(from):
			var at := _push(body, from, way, 0.5, func(p: Vector3) -> bool: return p.floor() == foot.floor())
			return [body, _push(body, at, l[2], secs, there)]
	return [body, foot]


## The ladders of world `w` a body does not use by the stick alone, each told by its foot and where the body stopped on
## each way tried: up it from its foot (_up_ladder), off it at the top onto a floor on some side, back to it and down to
## the foot.
func _ladders_barred(w: WorldData) -> Array:
	var out := []
	for l: Array in _ladders(w):
		var foot: Vector3i = l[0]
		var top: int = l[1]
		var back: Vector2 = l[2]
		var secs := (top - foot.y) / Body.CLIMB_SPEED + 1.0
		var on_it := func(p: Vector3) -> bool: return floori(p.x) == foot.x and floori(p.z) == foot.z
		var stopped := []
		for way: Vector2 in [back, -back, back.orthogonal(), -back.orthogonal()]:
			var up := _up_ladder(w, l, secs, func(p: Vector3) -> bool: return p.y >= top)
			var body = up[0]
			var at: Vector3 = up[1]
			if at.y >= top:
				var off := func(p: Vector3) -> bool: return body.on_ground and not body.climbing and not on_it.call(p)
				at = _push(body, at, way, 0.6, off)
				if at.y >= top and off.call(at):
					at = _push(body, at, -way, 0.6, on_it)
					at = _push(body, at, -back, secs, func(p: Vector3) -> bool: return p.y <= foot.y)
					if at.y <= foot.y:
						break
			stopped.append(at)
		if stopped.size() == 4:
			out.append("%s of %d: %s" % [foot, top - foot.y, stopped])
	return out


## Grows a tree of species record `s` with its trunk on cell x, y, z in the shape trees had
## before they were drawn as pictures (a trunk of its most logs under a ball of crown
## points) and gives the crown's points for Growth.fill: an old world's tree, for the
## tests of its regrowth (Growth.regrow).
static func old_tree(w, x: int, y: int, z: int, s: Dictionary) -> Array[Vector3i]:
	var top: int = y + int(s.trunk[1]) + 2
	for i in range(y, top):
		w.set_cell(x, i, z, Mat.LOG)
	var mid := (top + 2) & ~1
	var points: Array[Vector3i] = []
	for dy in range(-2, 3, 2):
		for dz in range(-4, 5, 2):
			for dx in range(-4, 5, 2):
				if dx * dx + dz * dz + 2 * dy * dy <= 16:
					points.append(Vector3i(x + dx, mid + dy, z + dz))
	return points


## True when a body standing at `from` (in cells) walking north for two seconds gets north
## of z `past`.
func _walks_north(w: WorldData, from: Vector3, past: float) -> bool:
	var body := Body.new()
	body.world = w
	body.on_ground = true
	body.move_input = Vector2(0.0, -1.0)
	var at := from * WorldData.CELL
	for i in 120:
		at = body.step(at, 1.0 / 60.0, false)
	return at.z / WorldData.CELL < past


## The flights of steps in world `w` that lead nowhere, each told by its first step: `steps` is the cell of a step -> the
## side it rises to (Placed.SIDES). A body goes onto a flight from the cell before its first step, or jumps onto it from
## beside it (one that begins at a wall), walks up and at the top off it, ahead or to a side, onto a floor.
func _unclimbed(w: WorldData, steps: Dictionary) -> Array:
	var out := []
	for c: Vector3i in steps:
		var ahead: Vector3i = Placed.SIDES[steps[c]]
		if steps.get(c - ahead + Vector3i.DOWN, -1) == steps[c]:
			continue
		var n := 1
		while steps.get(c + (ahead + Vector3i.UP) * n, -1) == steps[c]:
			n += 1
		var aside := Vector3i(ahead.z, 0, ahead.x)
		if not [c - ahead, c + aside, c - aside].any(func(from: Vector3i) -> bool: return _climbs(w, c, ahead, n, from)):
			out.append("%d steps up from %s toward %s" % [n, c, ahead])
	return out


## Whether a body gets from cell `from` up the flight of `n` steps that begins at cell `c` and rises toward `ahead`, and
## off it (_unclimbed).
func _climbs(w: WorldData, c: Vector3i, ahead: Vector3i, n: int, from: Vector3i) -> bool:
	if w.is_solid(from.x, from.y, from.z) or w.blockers.has(from):
		return false
	var body := Body.new()
	body.world = w
	body.on_ground = true
	var at := (Vector3(from) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL
	var top := (c.y + n - 0.01) * WorldData.CELL
	var beside := from != c - ahead
	for i in 180:
		# From beside it to its middle line first, then along that.
		var off := Vector3(c) + Vector3(0.5, 0.0, 0.5) - at / WorldData.CELL
		var across := Vector2(off.x * absf(ahead.z), off.z * absf(ahead.x))
		beside = beside and across.length() > 0.06
		body.move_input = across.normalized() if beside else (Vector2(ahead.x, ahead.z) + across).limit_length(1.0)
		at = body.step(at, 1.0 / 60.0, beside)
		if body.on_ground and at.y >= top:
			break
	return at.y >= top and [ahead, Vector3i(ahead.z, 0, ahead.x), -Vector3i(ahead.z, 0, ahead.x)].any(func(way: Vector3i) -> bool:
		var off_it := Body.new()
		off_it.world = w
		off_it.on_ground = true
		off_it.move_input = Vector2(way.x, way.z)
		var p := at
		for i in 40:
			p = off_it.step(p, 1.0 / 60.0, false)
			if off_it.on_ground and absf(p.y - at.y) < 0.6 * WorldData.CELL and (p - at).dot(Vector3(way)) > 0.9 * WorldData.CELL:
				return true
		return false)
