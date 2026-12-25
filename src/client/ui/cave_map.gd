extends RefCounted
## The map of the caves (backlog 2к item 9): under the ground the minimap and the whole map show the
## passages the player has seen at their own level instead of the land from above. Where the player
## stands under a natural roof (in_cave), `look` walks the open columns round them within SIGHT cells
## (an open column joins its neighbour where their open cells at the levels near the feet touch, so a
## passage beyond a wall stays unseen) and paints, a pixel for every cell, the floor each one shows
## (its material's colour, water by depth) and the rock round them (WALL). The world's levels are
## cut in bands of BAND levels, each with its own regions of REGION chunks (keys Vector3i(x, band, z)),
## so caves one over another keep apart; a pixel's alpha says its level and whether it is rock
## (code_of), so the map's shader (map_ground.gdshader, `cave`) shows those within WINDOW levels of the
## player's, the lower ones darker, and dims those out to FAR. Kept in the save beside the map's regions
## (WorldStore.read_caves, SaveWriter.cave).

const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")

## Chunks along a region's side, and a region's pixels along it (a pixel a cell).
const REGION := 8
const REGION_SHIFT := 3
const REGION_PX := REGION * WorldData.CHUNK
## Cells along a side of a piece passed to a teammate (MapShare): its pixels are always under
## Teams.MAP_PIECE_MOST, packed or not.
const PIECE_PX := 64
const PIECE_SHIFT := 6
## How many regions the map holds before a teammate's piece opens no new one (take), as MapShare.REGIONS_MOST.
const TAKEN_MOST := 1024
## Levels in a band of regions.
const BAND := 8
const BAND_SHIFT := 3
## How far round the player the passages are seen, in cells.
const SIGHT := 10
## The levels under and over the feet whose open cells join the columns (a step up or down, a low roof).
const DOWN := 3
const UP := 3
## How many cells the player moves before they look again (a look sees SIGHT round them).
const MOVE := 2
## The four sides of a column.
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
## Levels from the player's whose pixels the map shows (as WINDOW in map_ground.gdshader; dimmed out to FAR).
const WINDOW := 4
const FAR := 10
## The rock round a passage.
const WALL := Color("#6b6258")
const SHALLOW := Color(0.36, 0.6, 0.68)
const DEEP := Color(0.12, 0.24, 0.42)

## The regions by key: {"image", "texture", "dirty"} as Minimap's.
var regions := {}
## The keys of the regions painted since they were saved.
var unsaved := {}
## How often each piece (Vector3i(x, band, z), PIECE_PX cells) was painted, as Minimap.stamps.
var stamps := {}
## The colours of the materials (Minimap.ground_color).
var color_of: Callable
## Where `look` looked last (x, level, z), so standing still looks no more.
var _looked := Vector3i(0, -1000, 0)
## The look under way (step): from where (x, level, z), the levels whose open cells join the columns, the columns
## to look at (x, z from `_from`, their open cells), how far it went, the columns met (1 seen, 2 rock beside), the
## world; and the look asked for next.
var _from := Vector3i.ZERO
var _window := 0
var _queue: Array[Vector3i] = []
var _head := 0
var _seen := PackedByteArray()
var _world: WorldData
var _pending := Vector3i.ZERO
var _has_pending := false
## The region painted last, which the next pixel most often wants again.
var _last_key := Vector3i(1 << 30, 0, 0)
var _last: Dictionary


## A pixel's alpha for level `level` (floor + 1, where one stands), rock or floor: 2 + 2 × level + rock,
## always under Minimap.PALE (the land's pixels), so the shader tells the two apart.
static func code_of(level: int, rock: bool) -> int:
	return 2 + 2 * clampi(level, 0, 62) + (1 if rock else 0)


## Whether a player standing on `level` at column (x, z) is in a cave: the first roof over their
## head is natural ground (a house's roof is not).
static func in_cave(w: WorldData, x: int, level: int, z: int) -> bool:
	for y in range(level + 2, w.size_y):
		if Mat.is_roof(w.get_cell(x, y, z)):
			return w.is_natural(x, y, z)
	return false


func clear() -> void:
	regions.clear()
	unsaved.clear()
	stamps.clear()
	_looked = Vector3i(0, -1000, 0)
	_queue.clear()
	_head = 0
	_has_pending = false
	_world = null
	_last_key = Vector3i(1 << 30, 0, 0)


## Puts back the regions of a save (WorldStore.read_caves): their pixels by key.
func load_regions(saved: Dictionary) -> void:
	_last_key = Vector3i(1 << 30, 0, 0)
	for key: Vector3i in saved:
		var data: PackedByteArray = saved[key]
		if data.size() != REGION_PX * REGION_PX * 4:
			continue
		regions[key] = {"image": Image.create_from_data(REGION_PX, REGION_PX, false, Image.FORMAT_RGBA8, data),
			"texture": null, "dirty": true}


## The pixels of region `key` for the save, and it is no longer unsaved.
func save_region(key: Vector3i) -> PackedByteArray:
	unsaved.erase(key)
	var r: Dictionary = regions.get(key, {})
	return PackedByteArray() if r.is_empty() else (r.image as Image).get_data()


func region(key: Vector3i) -> Dictionary:
	if not regions.has(key):
		var img := Image.create_empty(REGION_PX, REGION_PX, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		regions[key] = {"image": img, "texture": null, "dirty": true}
	return regions[key]


## Sends the changed regions to the renderer; true when it did.
func flush() -> bool:
	var changed := false
	for r: Dictionary in regions.values():
		if r.dirty:
			r.dirty = false
			changed = true
			if r.texture == null:
				r.texture = ImageTexture.create_from_image(r.image)
			else:
				r.texture.update(r.image)
	return changed


## The open cells (air, water) of column (x, z) within the levels of `window`, 0 where no chunk is kept.
static func _open(w: WorldData, x: int, z: int, window: int) -> int:
	var ch: WorldData.Chunk = w.chunk_at(x, z)
	if ch == null:
		return 0
	var col := WorldData.col_of(x, z)
	return (ch.air[col] | ch.water[col]) & window


## Asks to look round a player standing on `level` at column (x, z) of world `w` in a cave (see the script's
## comment) once they moved MOVE cells or a level since the last look; `step` does it over frames.
func look(w: WorldData, x: int, level: int, z: int) -> void:
	var at := Vector3i(x, level, z)
	if at.y == _looked.y and absi(at.x - _looked.x) < MOVE and absi(at.z - _looked.z) < MOVE:
		return
	_looked = at
	_world = w
	_pending = at
	_has_pending = true


## Whether a look is under way or waits.
func busy() -> bool:
	return _has_pending or _head < _queue.size()


## Goes on with the look under way for about `budget` µs (the one asked for next once it ends): paints what the
## player sees. True when anything new was painted.
func step(budget: int) -> bool:
	var until := Time.get_ticks_usec() + budget
	var changed := false
	while true:
		if _head >= _queue.size():
			if not _has_pending:
				return changed
			_has_pending = false
			if not _begin(_world, _pending):
				continue
		var w := _world
		var wide := 2 * SIGHT + 1
		while _head < _queue.size():
			var q := _queue[_head]
			_head += 1
			var open := q.z
			if _paint_floor(w, _from.x + q.x, _from.z + q.y, open, _from.y):
				changed = true
			var reach := open | (open << 1) | (open >> 1)
			for d: Vector2i in SIDES:
				var n := Vector2i(q.x, q.y) + d
				if n.x * n.x + n.y * n.y > SIGHT * SIGHT:
					continue
				var i := (n.y + SIGHT) * wide + n.x + SIGHT
				if _seen[i] == 1:
					continue
				var their := _open(w, _from.x + n.x, _from.z + n.y, _window)
				if their & reach != 0:
					_seen[i] = 1
					_queue.append(Vector3i(n.x, n.y, their))
				elif _seen[i] == 0:
					_seen[i] = 2
			if Time.get_ticks_usec() >= until and _head < _queue.size():
				return changed
		for j in wide * wide:
			if _seen[j] == 2 and _paint_rock(_from.x + j % wide - SIGHT, _from.z + j / wide - SIGHT, _from.y):
				changed = true
		if Time.get_ticks_usec() >= until:
			return changed
	return changed


## Starts a look from `at` (x, level, z): false when the player's column has nothing open.
func _begin(w: WorldData, at: Vector3i) -> bool:
	var lo := maxi(at.y - DOWN, 0)
	var hi := mini(at.y + 1 + UP, w.size_y - 1)
	_window = ((1 << (hi - lo + 1)) - 1) << lo
	_from = at
	_queue.clear()
	_head = 0
	var start := _open(w, at.x, at.z, _window)
	if start == 0:
		return false
	var wide := 2 * SIGHT + 1
	_seen = PackedByteArray()
	_seen.resize(wide * wide)
	_seen[SIGHT * wide + SIGHT] = 1
	_queue.append(Vector3i(0, 0, start))
	return true


## Paints the floor of column (x, z) whose open cells near the feet are `open`: the run of open cells
## nearest to `level`, standing on its lowest; true when the pixel changed.
func _paint_floor(w: WorldData, x: int, z: int, open: int, level: int) -> bool:
	var y := level
	for d in DOWN + UP + 2:
		if level - d >= 0 and open & (1 << (level - d)) != 0:
			y = level - d
			break
		if open & (1 << (level + d)) != 0:
			y = level + d
			break
	var ch: WorldData.Chunk = w.chunk_at(x, z)
	var col := WorldData.col_of(x, z)
	var all: int = ch.air[col] | ch.water[col]
	while y > 0 and all & (1 << (y - 1)) != 0:
		y -= 1
	var c: Color
	var water: int = ch.water[col]
	if water & (1 << y) != 0:
		var top := y
		while water & (1 << (top + 1)) != 0:
			top += 1
		c = SHALLOW.lerp(DEEP, clampf((top - y) / 4.0, 0.0, 1.0))
	elif y > 0:
		c = color_of.call(ch.cells[(y - 1) * WorldData.LAYER + col])
	else:
		c = WALL
	return _put(x, z, y, c, false)


## Paints column (x, z) as rock beside a passage at `level`, where nothing of its band shows yet.
func _paint_rock(x: int, z: int, level: int) -> bool:
	return _put(x, z, level, WALL, true, true)


## Sets the pixel of column (x, z) in the band of `level`: colour `c`, alpha code_of; with
## `only_empty` only where the pixel shows nothing. True when it changed.
func _put(x: int, z: int, level: int, c: Color, rock: bool, only_empty := false) -> bool:
	var span := REGION * WorldData.CHUNK
	var key := Vector3i(x >> (REGION_SHIFT + WorldData.SHIFT), level >> BAND_SHIFT, z >> (REGION_SHIFT + WorldData.SHIFT))
	if key != _last_key:
		_last_key = key
		_last = region(key)
	var r := _last
	var img: Image = r.image
	var px := x & (span - 1)
	var pz := z & (span - 1)
	var was := img.get_pixel(px, pz)
	if only_empty and was.a8 != 0:
		return false
	c.a8 = code_of(level, rock)
	if was.to_rgba32() == c.to_rgba32():
		return false
	img.set_pixel(px, pz, c)
	r.dirty = true
	unsaved[key] = true
	var piece := Vector3i(x >> PIECE_SHIFT, key.y, z >> PIECE_SHIFT)
	stamps[piece] = int(stamps.get(piece, 0)) + 1
	return true


## The pieces of the regions seen (keys as `stamps`).
func pieces() -> Array[Vector3i]:
	var per := REGION_PX / PIECE_PX
	var out: Array[Vector3i] = []
	for k: Vector3i in regions:
		for z in per:
			for x in per:
				out.append(Vector3i(k.x * per + x, k.y, k.z * per + z))
	return out


## The region of piece `p` and where the piece starts in it.
static func _piece_at(p: Vector3i) -> Array:
	var per := REGION_PX / PIECE_PX
	var key := Vector3i(floori(p.x / float(per)), p.y, floori(p.z / float(per)))
	return [key, Vector2i((p.x - key.x * per) * PIECE_PX, (p.z - key.z * per) * PIECE_PX)]


## The pixels of piece `p`, null where nothing of its region was seen.
func piece_image(p: Vector3i) -> Image:
	var at := _piece_at(p)
	if not regions.has(at[0]):
		return null
	return (regions[at[0]].image as Image).get_region(Rect2i(at[1], Vector2i(PIECE_PX, PIECE_PX)))


## Lays piece `p` of a teammate's map of the caves (`raw`, its pixels) under the player's own: only where they have
## seen nothing of that band. True when it showed anything new.
func take(p: Vector3i, raw: PackedByteArray) -> bool:
	if raw.size() != PIECE_PX * PIECE_PX * 4:
		return false
	var at := _piece_at(p)
	var had := regions.has(at[0])
	if not had and regions.size() >= TAKEN_MOST:
		return false
	var r := region(at[0])
	var img: Image = r.image
	var own := img.get_region(Rect2i(at[1], Vector2i(PIECE_PX, PIECE_PX))).get_data()
	var changed := false
	for i in range(3, raw.size(), 4):
		# Only a cave's codes (CaveMap.code_of): never the land's.
		if own[i] == 0 and raw[i] >= 2 and raw[i] < 150:
			own[i - 3] = raw[i - 3]
			own[i - 2] = raw[i - 2]
			own[i - 1] = raw[i - 1]
			own[i] = raw[i]
			changed = true
	if not changed:
		if not had:
			regions.erase(at[0])
		return false
	img.blit_rect(Image.create_from_data(PIECE_PX, PIECE_PX, false, Image.FORMAT_RGBA8, own),
		Rect2i(0, 0, PIECE_PX, PIECE_PX), at[1])
	r.dirty = true
	unsaved[at[0]] = true
	stamps[p] = int(stamps.get(p, 0)) + 1
	return true


## Draws the caves seen near level `level` on `canvas` inside `rect`, the column `centre` in the
## middle, `zoom` UI pixels per pixel of the land's map (Minimap.STEP cells): the bands within FAR
## levels, the farther under the nearer, so where two overlap the player's shows.
func draw(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, step: int, level: int) -> void:
	var span := REGION * WorldData.CHUNK
	var mid := rect.get_center()
	var scale := zoom / step
	var half := rect.size * 0.5 / scale
	var from := Vector2i(((centre - half) / span).floor())
	var to := Vector2i(((centre + half) / span).floor())
	var band := level >> BAND_SHIFT
	var bands: Array[int] = []
	for b in range((level - FAR) >> BAND_SHIFT, ((level + FAR) >> BAND_SHIFT) + 1):
		if b != band:
			bands.append(b)
	bands.sort_custom(func(a: int, b: int) -> bool: return absi(a - band) > absi(b - band))
	bands.append(band)
	for b in bands:
		for rz in range(from.y, to.y + 1):
			for rx in range(from.x, to.x + 1):
				var r: Dictionary = regions.get(Vector3i(rx, b, rz), {})
				if r.is_empty() or r.texture == null:
					continue
				var at := (mid + (Vector2(rx, rz) * span - centre) * scale).floor()
				var full := Rect2(at, Vector2(REGION_PX, REGION_PX) * scale)
				var shown := full.intersection(rect)
				if shown.size.x <= 0.0 or shown.size.y <= 0.0:
					continue
				canvas.draw_texture_rect_region(r.texture, shown, Rect2((shown.position - at) / scale, shown.size / scale))
