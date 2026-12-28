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
## Each chunk's record as its mesh was built (OutlineShift.of_chunk) and as it is drawn (with what is `held`), by its key;
## a chunk with nothing to move has none.
static var _made := {}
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
	if made.is_empty():
		_made.erase(key)
	else:
		_made[key] = made
	_put(key)


static func forget(key: Vector2i) -> void:
	_made.erase(key)
	_drawn.erase(key)


## A thing came or went on the columns `cols`: the ground round it is straight now, or no more.
static func thing_changed(cols: Rect2i) -> void:
	if _made.is_empty():
		return
	var round_it := cols.grow(int(HOLD) + 1)
	for z in range(floori(float(round_it.position.y) / CHUNK), floori(float(round_it.end.y) / CHUNK) + 1):
		for x in range(floori(float(round_it.position.x) / CHUNK), floori(float(round_it.end.x) / CHUNK) + 1):
			if _made.has(Vector2i(x, z)):
				_put(Vector2i(x, z))


static func _put(key: Vector2i) -> void:
	var slot := Vector2i(key.x & (WRAP / CHUNK - 1), key.y & (WRAP / CHUNK - 1))
	var rec: PackedByteArray = _made.get(key, PackedByteArray())
	if rec.is_empty():
		_drawn.erase(key)
		if not _slots.has(slot):
			return
		_slots.erase(slot)
	else:
		if held.is_valid():
			var lo := key * CHUNK
			var by := Vector2i.ONE * (int(HOLD) + 1)
			rec = hold(rec, lo, held.call(lo - by, lo + Vector2i.ONE * CHUNK + by))
		_drawn[key] = rec
		_slots[slot] = key
	if _images.is_empty():
		return
	# (The last row and column of corners are the next chunks' own: drawn there too, so an edge is whole before they are.)
	for z in N:
		for x in N:
			var at := Vector2i((key.x * CHUNK + x) & (WRAP - 1), (key.y * CHUNK + z) & (WRAP - 1))
			var layer := at.y / SIDE * ACROSS + at.x / SIDE
			at = Vector2i(at.x % SIDE, at.y % SIDE)
			if rec.is_empty():
				if x < CHUNK and z < CHUNK:
					_images[layer].set_pixelv(at, Color8(128, 128, 128, 128))
					_stale[layer] = true
				continue
			var i := (z * N + x) * BYTES
			_images[layer].set_pixelv(at, Color8(rec[i], rec[i + 1], rec[i + 2], rec[i + 3]))
			_images[layer].set_pixel(at.x, at.y + SIDE, Color8(rec[i + 4], rec[i + 5], 0, 255))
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
	return rec != null and cell_moves(rec, posmod(x, CHUNK), posmod(z, CHUNK))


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
