extends RefCounted
## How far the drawn ground is moved aside so that its outlines run smooth: shores, lake beds and cliffs follow the columns'
## square corners, and each corner of the columns is drawn up to MOST of a cell off its place (worked out from the land's
## heights by OutlineShift with each chunk's mesh). Only the view: the cells, the bodies and the server know nothing of it.
## The shaders move the ground's and the water's corners and what stands on them (ground_way in common.gdshaderinc) by the
## map `land_layers`; what is placed on the picture by the code (the player, the animals) asks `way` for the same move.
##
## The world has no edge: the map holds WRAP by WRAP corners and repeats, as the roof map. It lies in LAYERS pictures of
## SIDE by SIDE corners, as only the ones that changed are sent to the renderer (flush). A corner has two texels: the move of
## the lower outline through it (r, g) and of the upper one (b, a), 1 / STEPS of a cell over 128; and SIDE texels down the
## level from which the upper one goes on (r) and the lowest level that is moved (g).
##
## Nothing moves under a thing set down (`held`), so what is built and set down stands on straight ground, and round
## it the move grows back over HOLD cells.

const PixelTextures := preload("res://src/client/common/pixel_textures.gd")

## The move of a corner is told in these parts of a cell.
const STEPS := 224.0
const WRAP := 512
const SIDE := 64
const ACROSS := WRAP / SIDE
const LAYERS := ACROSS * ACROSS
const CHUNK := 16
## A chunk keeps the corners of its columns and the first of the chunks after it: every cell of it finds its four.
const N := CHUNK + 1
## The bytes a corner takes in a chunk's record: the four of the move, the two levels.
const BYTES := 6
## How far (cells) from a cell that keeps the ground straight the move is whole again.
const HOLD := 3.0
const CELL := 0.5
## The strengths of the setting «Smooth shores and cliffs» (`outlines`): as the cells lie, softer, smooth.
const STRENGTHS := [0.0, 0.55, 1.0]

## How much of the move is drawn (STRENGTHS), 0 for none.
static var strength := 0.0
## Each shown chunk's record as its mesh was built (OutlineShift.of_chunk; empty where nothing moves), the same with what is
## `held`, and as it is drawn (its edges agreed with the chunks beside, _agree; none where nothing moves), by its key.
static var _made := {}
static var _own := {}
static var _drawn := {}
## The squares of the map that hold a chunk's record: slot -> its key.
static var _slots := {}
static var _images: Array[Image] = []
static var _texture: Texture2DArray
static var _stale := {}
## The columns things stand on (Array of Rect2i) between two corners of the land (Vector2i), set by Props.
static var held := Callable()


## An empty map for a new world, with the biomes' tints `tints` (RoofMap.tints, SIDE by 4 * SIDE) in the layers after its own:
## the grass's shader has no texture unit left for a map more (MAX_SAMPLERS in tools/lint.py).
static func prepare(tints: Image) -> void:
	_made.clear()
	_own.clear()
	_drawn.clear()
	_slots.clear()
	_stale.clear()
	_images.clear()
	for i in LAYERS:
		_images.append(_empty())
	for i in 2:
		_images.append(tints.get_region(Rect2i(0, i * 2 * SIDE, SIDE, 2 * SIDE)))
	_texture = Texture2DArray.new()
	_texture.create_from_images(_images)
	PixelTextures.set_global("land_layers", _texture)


static func _empty() -> Image:
	var img := Image.create_empty(SIDE, SIDE * 2, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(0, 0, SIDE, SIDE), Color8(128, 128, 128, 128))
	return img


## The setting's step `i` (STRENGTHS); whether the chunks have to be built again: those built with none have their level
## ground in long rows, which cannot bend.
static func set_strength(i: int) -> bool:
	var was := strength
	strength = STRENGTHS[clampi(i, 0, STRENGTHS.size() - 1)]
	RenderingServer.global_shader_parameter_set("shift_strength", strength)
	return was == 0.0 and strength > 0.0


## Chunk `key` is drawn from now on by the record `made` (empty: nothing moves in it).
static func set_chunk(key: Vector2i, made: PackedByteArray) -> void:
	_made[key] = made
	_put(key)


static func forget(key: Vector2i) -> void:
	_made.erase(key)
	_own.erase(key)
	_drawn.erase(key)


## A thing came or went on the columns `cols`: the ground round it is straight now, or no more.
static func thing_changed(cols: Rect2i) -> void:
	if _made.is_empty():
		return
	var round_it := cols.grow(int(HOLD) + 1)
	for z in range(floori(float(round_it.position.y) / CHUNK), floori(float(round_it.end.y) / CHUNK) + 1):
		for x in range(floori(float(round_it.position.x) / CHUNK), floori(float(round_it.end.x) / CHUNK) + 1):
			if not _made.get(Vector2i(x, z), PackedByteArray()).is_empty():
				_put(Vector2i(x, z))


static func _put(key: Vector2i) -> void:
	var slot := Vector2i(key.x & (WRAP / CHUNK - 1), key.y & (WRAP / CHUNK - 1))
	var rec: PackedByteArray = _made.get(key, PackedByteArray())
	if rec.is_empty():
		_drawn.erase(key)
	else:
		if held.is_valid():
			var lo := key * CHUNK
			var by := Vector2i.ONE * (int(HOLD) + 1)
			rec = hold(rec, lo, held.call(lo - by, lo + Vector2i.ONE * CHUNK + by))
		_drawn[key] = rec
	_own[key] = rec
	var lay := not rec.is_empty() or _slots.has(slot)
	if lay:
		for z in range(1, CHUNK):
			for x in range(1, CHUNK):
				_draw(key * CHUNK + Vector2i(x, z), rec, (z * N + x) * BYTES)
	if rec.is_empty():
		_slots.erase(slot)
	else:
		_slots[slot] = key
	_agree(key, lay)


## The corners along the edges of chunk `key` are those of the chunks beside it too, and each has one place in the map. Their
## records may differ: one was built before the other's slopes were known, or before an edit there. The stillest one is drawn
## in all of them: a chunk that has a corner standing may have laid a long quad past it, which cannot bend, and the ground
## beside it bending showed as a black crack along the edge. `lay` false: nothing moves in it, nor did before.
static func _agree(key: Vector2i, lay: bool) -> void:
	var mine: PackedByteArray = _own[key]
	for e: Array in EDGES:
		var other: Variant = _own.get(key + e[0])
		var theirs: PackedByteArray = other if other != null else mine
		if not lay and theirs.is_empty():
			continue
		var i: int = e[1]
		var j: int = e[2] if other != null else i
		var step: int = e[3]
		var from: Vector2i = key * CHUNK + e[4]
		var along: Vector2i = e[5]
		# (Most often the two are alike.)
		for t in range(1, CHUNK):
			i += step
			j += step
			var u := NONE if mine.is_empty() else mine.decode_u32(i)
			var v := NONE if theirs.is_empty() else theirs.decode_u32(j)
			if u == v:
				_draw(from + along * t, mine, i)
				if other != null and _drawn.has(key + e[0]) and _drawn[key + e[0]].decode_u32(j) != v:
					_take(key + e[0], j, theirs, j)
			elif _far(mine, i) <= _far(theirs, j):
				_draw(from + along * t, mine, i)
				_take(key + e[0], j, mine, i)
			else:
				_draw(from + along * t, theirs, j)
				_take(key, i, theirs, j)
	for at: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i.ONE]:
		_agree_four(key + at, lay)


## The same of the one corner before chunk `key`, which four chunks share.
static func _agree_four(key: Vector2i, lay: bool) -> void:
	var best := PackedByteArray()
	var at := 0
	var least := 1 << 30
	for o: Vector2i in FOUR:
		var rec: Variant = _own.get(key + o)
		if rec == null:
			continue
		var i := (-o.y * CHUNK * N - o.x * CHUNK) * BYTES
		var far := _far(rec, i)
		lay = lay or far > 0
		if far < least:
			least = far
			best = rec
			at = i
	if not lay:
		return
	_draw(key * CHUNK, best, at)
	for o: Vector2i in FOUR:
		_take(key + o, (-o.y * CHUNK * N - o.x * CHUNK) * BYTES, best, at)


const FOUR: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i.ZERO]
## A chunk's edges: the chunk beside, the first byte of the edge in its own record and in the other's, the step from one
## corner to the next, the edge's first corner and the way along it.
const EDGES := [
	[Vector2i(-1, 0), 0, CHUNK * BYTES, N * BYTES, Vector2i.ZERO, Vector2i(0, 1)],
	[Vector2i(1, 0), CHUNK * BYTES, 0, N * BYTES, Vector2i(CHUNK, 0), Vector2i(0, 1)],
	[Vector2i(0, -1), 0, CHUNK * N * BYTES, BYTES, Vector2i.ZERO, Vector2i(1, 0)],
	[Vector2i(0, 1), CHUNK * N * BYTES, 0, BYTES, Vector2i(0, CHUNK), Vector2i(1, 0)],
]


## Has chunk `key` drawn with the corner at its byte `i` as byte `at` of record `rec` has it (empty: it stands).
static func _take(key: Vector2i, i: int, rec: PackedByteArray, at: int) -> void:
	if not _drawn.has(key):
		return
	var out: PackedByteArray = _drawn[key]
	var move := NONE if rec.is_empty() else rec.decode_u32(at)
	var levels := 0 if rec.is_empty() else rec.decode_u16(at + 4)
	if out.decode_u32(i) == move and (move == NONE or out.decode_u16(i + 4) == levels):
		return
	# (Written whole again: a packed array out of a dictionary may be a copy, and the record it began as stays.)
	out = out.duplicate()
	out.encode_u32(i, move)
	out.encode_u16(i + 4, levels)
	_drawn[key] = out


## How far record `rec` moves the corner at its byte `i`, both outlines together: 0 for one that stands.
static func _far(rec: PackedByteArray, i: int) -> int:
	if rec.is_empty() or rec.decode_u32(i) == NONE:
		return 0
	return absi(rec[i] - 128) + absi(rec[i + 1] - 128) + absi(rec[i + 2] - 128) + absi(rec[i + 3] - 128)


## Puts corner `c` of the land into the map as byte `i` of record `rec` has it (empty: it stands).
static func _draw(c: Vector2i, rec: PackedByteArray, i: int) -> void:
	if _images.is_empty():
		return
	var x := c.x & (WRAP - 1)
	var z := c.y & (WRAP - 1)
	var layer := z / SIDE * ACROSS + x / SIDE
	x %= SIDE
	z %= SIDE
	if rec.is_empty():
		_images[layer].set_pixel(x, z, Color8(128, 128, 128, 128))
	else:
		_images[layer].set_pixel(x, z, Color8(rec[i], rec[i + 1], rec[i + 2], rec[i + 3]))
		_images[layer].set_pixel(x, z + SIDE, Color8(rec[i + 4], rec[i + 5], 0, 255))
	_stale[layer] = true


## `rec` of the chunk from column `lo` on with the corners by the columns of `rects` left where they are.
static func hold(rec: PackedByteArray, lo: Vector2i, rects: Array) -> PackedByteArray:
	if rects.is_empty():
		return rec
	var out := rec.duplicate()
	var most := int(HOLD)
	for r: Rect2i in rects:
		for z in range(maxi(r.position.y - most, lo.y), mini(r.end.y + most, lo.y + CHUNK) + 1):
			for x in range(maxi(r.position.x - most, lo.x), mini(r.end.x + most, lo.x + CHUNK) + 1):
				var i := ((z - lo.y) * N + x - lo.x) * BYTES
				var k := keeps(x, z, r)
				for b in range(i, i + 4):
					# (Of two things near the straighter ground stays.)
					var v := 128.0 + (rec[b] - 128.0) * k
					if absf(v - 128.0) < absf(out[b] - 128.0):
						out[b] = roundi(v)
	return out


## How much of its move the corner x, z keeps by columns `r` that hold the ground: none at them, all HOLD cells away.
static func keeps(x: int, z: int, r: Rect2i) -> float:
	var off := Vector2(maxi(maxi(r.position.x - x, x - r.end.x), 0), maxi(maxi(r.position.y - z, z - r.end.y), 0))
	return minf(off.length() / HOLD, 1.0)


## Sends the pictures of the map that changed to the renderer; true when any did.
static func flush() -> bool:
	if _stale.is_empty() or _texture == null:
		return false
	for layer: int in _stale:
		_texture.update_layer(_images[layer], layer)
	_stale.clear()
	return true


## Whether any corner of the column x, z is moved, whatever holds it now.
static func moves(x: int, z: int) -> bool:
	var rec: Variant = _made.get(Vector2i(floori(float(x) / CHUNK), floori(float(z) / CHUNK)))
	return rec != null and not rec.is_empty() and cell_moves(rec, posmod(x, CHUNK), posmod(z, CHUNK))


## Whether any corner of column lx, lz of the chunk of record `rec` is moved.
static func cell_moves(rec: PackedByteArray, lx: int, lz: int) -> bool:
	var i := (lz * N + lx) * BYTES
	var j := i + N * BYTES
	return rec.decode_u32(i) != NONE or rec.decode_u32(i + BYTES) != NONE or rec.decode_u32(j) != NONE \
		or rec.decode_u32(j + BYTES) != NONE


## The four bytes of a corner that does not move.
const NONE := 0x80808080


## How far world point `p` is drawn from its place, along the ground (ground_way of the shaders).
static func way(p: Vector3) -> Vector3:
	if strength <= 0.0:
		return Vector3.ZERO
	var x := p.x / CELL
	var z := p.z / CELL
	var key := Vector2i(floori(x / CHUNK), floori(z / CHUNK))
	var found: Variant = _drawn.get(key)
	if found == null:
		return Vector3.ZERO
	var rec: PackedByteArray = found
	x -= key.x * CHUNK
	z -= key.y * CHUNK
	var lx := mini(int(x), CHUNK - 1)
	var lz := mini(int(z), CHUNK - 1)
	if not cell_moves(rec, lx, lz):
		return Vector3.ZERO
	x -= lx
	z -= lz
	var y := p.y / CELL
	var i := (lz * N + lx) * BYTES
	var d := _corner(rec, i, y).lerp(_corner(rec, i + BYTES, y), x).lerp(
		_corner(rec, i + N * BYTES, y).lerp(_corner(rec, i + (N + 1) * BYTES, y), x), z)
	return Vector3(d.x, 0.0, d.y) * (CELL * strength)


static func _corner(rec: PackedByteArray, i: int, y: float) -> Vector2:
	var low := Vector2(rec[i] - 128.0, rec[i + 1] - 128.0)
	var up := Vector2(rec[i + 2] - 128.0, rec[i + 3] - 128.0)
	return low.lerp(up, clampf(y - rec[i + 4], 0.0, 1.0)) * (clampf(y - rec[i + 5] + 1.0, 0.0, 1.0) / STEPS)


## The world point drawn at `p`: `way` undone (a finger's or the pointer's place on the ground).
static func undone(p: Vector3) -> Vector3:
	var at := p
	if strength <= 0.0:
		return at
	# (Half steps: by a sharp bend whole ones jump to and fro.)
	for i in 8:
		at = (at + p - way(at)) * 0.5
	return at
