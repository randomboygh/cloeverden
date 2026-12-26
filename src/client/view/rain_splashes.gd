extends Node3D
## The rain where it lands (the user's pick, decision 323, items 5 and 6): drops breaking on the ground, the roofs and the
## stones, water running off the edges of roofs, and the drops that go on falling off roofs and crowns for a couple of
## minutes after the rain. Held by Effects (`splashes`), stepped by Sky.
## Two MultiMeshes of particle.gdshader (`drops`): each instance runs through its drop again and again in the vertex
## shader, so a frame costs the CPU nothing but the search for their places, BUDGET_US of it a frame, begun anew when the
## view has moved or LOOK_AGAIN seconds on (something may have been dug or built). A place keeps its drop from one search
## to the next: the splashes lie on a pattern repeated over the land, the drips' own numbers come of their cell.

const PixelView := preload("res://src/client/view/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const ParticleShader := preload("res://shaders/particle.gdshader")

const PX := 1.0 / 16.0
const CELL := WorldData.CELL
## Microseconds a frame the search for places may take, how far the view moves (world units) and how many seconds go by
## before it begins anew.
const BUDGET_US := 350
const LOOK_MOVE := 3.0
const LOOK_AGAIN := 4.0
## Splashes to a square world unit of the ground in the hardest rain, the most of them, and the seconds from one drop on
## a place to the next (least, most).
const SPLASH_DENSE := 2.4
const SPLASH_MOST := 2400
const SPLASH_EVERY := Vector2(1.3, 2.6)
## The share of the splashes under a crown that are left: it takes most of the rain.
const UNDER_CROWN := 0.25
## Drops to a cell of a roof's edge, and to a tree; the seconds from one to the next for the busiest and the laziest place.
const EAVE_DROPS := 6
const CROWN_DROPS := 20
## The drops off a crown fall beside its trunk: this share of its width to either side, and this far (cells) behind the
## trunk and before it; the crown's front hides them till they come out from under it.
const CROWN_WIDE := 0.8
const CROWN_DEEP := Vector2(-0.5, 1.2)
const DRIP_EVERY := Vector2(0.75, 3.6)
## A splash on a crown is drawn this much nearer the camera (world units, as much higher as keeps its place on the
## screen): the crown's drawn clumps stand out of its cells and would hide it.
const CROWN_FRONT := 5.0
## A roof's edge drips only where the land lies this many cells under it.
const EAVE_HIGH := 2
## The most drops at once off roofs and crowns.
const DRIPS_MOST := 1200
## Seconds of rain till the water runs off roofs and crowns in full, and seconds it goes on dripping after it.
const SOAKS := 12.0
const DRIPS_ON := 140.0
## The pictures of a drop, 7 by 5 pixels each, its foot in the middle below: hanging, falling, four of a splash on
## something hard, four of one on soft ground (particle.gdshader drop_now). x bright, o half as bright.
const SHAPES := [
	[".......", ".......", ".......", ".......", "...x..."],
	[".......", ".......", "...o...", "...x...", "...x..."],
	[".......", ".......", ".......", "...x...", "..xxx.."],
	[".......", "..x.x..", ".......", ".x...x.", "..oxo.."],
	[".x...x.", ".......", "x.....x", ".......", "..o.o.."],
	[".......", ".......", "o.....o", ".......", "x.....x"],
	[".......", ".......", ".......", ".......", "...x..."],
	[".......", ".......", ".......", "..o.o..", "...x..."],
	[".......", ".......", "..o.o..", ".......", ".o...o."],
	[".......", ".......", ".......", ".......", "o.....o"],
]
## Steps (a material's `step` sound) of ground a drop sinks into.
const SOFT_STEPS := ["step_dirt", "step_sand", "step_grass", "step_snow"]

const SPLASH_PART := "effects: rain splashes"
const DRIP_PART := "effects: drips off roofs and crowns"
var hidden := {}

var game
var fx
var splashes: MultiMeshInstance3D
var drips: MultiMeshInstance3D
## How much water runs off roofs and crowns, 0..1 (SOAKS, DRIPS_ON).
var dripping := 0.0
## The search going on: the splashes' numbers still to place, chunks still to look over for roofs' edges, trees still to
## look over; and what it has found, as MultiMesh buffers.
var _splash_next := -1
var _splash_count := 0
var _chunks: Array[Vector2i] = []
var _trees: Array[Vector2i] = []
var _splash_buf := PackedFloat32Array()
var _drip_buf := PackedFloat32Array()
var _busy := false
## The view the search goes round: its middle on the ground, half its size along the screen and into it.
var _home := Vector3.INF
var _up := Vector2.ZERO
var _half := Vector2.ZERO
var _since := 0.0
## The roofs' edges of the chunks looked over: key -> [hash of its cells, MultiMesh floats].
var _eaves := {}
var _soft := PackedByteArray()
var _light := -1.0
var _shares := {}


func _init(g, effects) -> void:
	game = g
	fx = effects


func _ready() -> void:
	var shape := _picture()
	splashes = _drops(shape, Color(0.8, 0.88, 1.0, 0.8))
	drips = _drops(shape, Color(0.82, 0.9, 1.0, 0.95))
	for m in Mat.RECORDS.size():
		_soft.append(1 if Mat.RECORDS[m].get("step", "") in SOFT_STEPS else 0)


static func _picture() -> ImageTexture:
	var img := Image.create_empty(7 * SHAPES.size(), 5, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for f in SHAPES.size():
		for y in 5:
			for x in 7:
				match SHAPES[f][y][x]:
					"x":
						img.set_pixel(f * 7 + x, y, Color(1, 1, 1))
					"o":
						img.set_pixel(f * 7 + x, y, Color(0.75, 0.75, 0.78))
	return ImageTexture.create_from_image(img)


func _drops(shape: Texture2D, tone: Color) -> MultiMeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = ParticleShader
	mat.set_shader_parameter("shape", shape)
	mat.set_shader_parameter("frames", SHAPES.size())
	mat.set_shader_parameter("drops", 1.0)
	mat.set_shader_parameter("sky_only", 1.0)
	mat.set_shader_parameter("brightness", 1.2)
	mat.set_shader_parameter("share", 0.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(7.0, 5.0) * PX
	quad.center_offset = Vector3(0.0, 2.5 * PX, 0.0)
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.set_meta(&"tone", tone)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 64.0
	node.visible = false
	add_child(node)
	return node


## The parts of the picture this draws, for «Что рисуется»: [name, Callable(hide)].
func parts() -> Array:
	return [SPLASH_PART, DRIP_PART].map(func(part: String) -> Array:
		return [part, _hide.bind(part)])


func _hide(hide: bool, part: String) -> void:
	hidden[part] = hide


func update(delta: float, clock, indoor: bool) -> void:
	var rain: float = clock.rain
	if rain > 0.15:
		dripping = minf(1.0, dripping + delta * rain / SOAKS)
	else:
		dripping = maxf(0.0, dripping - delta / DRIPS_ON)
	var on: bool = fx.enabled and game.world != null
	var wet: bool = on and not indoor and rain > 0.15 and not hidden.get(SPLASH_PART, false)
	var runs: bool = on and dripping > 0.0 and not hidden.get(DRIP_PART, false)
	splashes.visible = wet
	drips.visible = runs
	if not wet and not runs:
		_busy = false
		_home = Vector3.INF
		return
	_show(splashes, clampf(rain, 0.0, 1.0))
	# A last drop now and then for long, the most of them gone in the first half minute.
	_show(drips, dripping * dripping if rain <= 0.15 else dripping * (0.35 + 0.65 * rain))
	if fx._light_given != _light:
		_light = fx._light_given
		for n: MultiMeshInstance3D in [splashes, drips]:
			(n.multimesh.mesh as QuadMesh).material.set_shader_parameter("light", maxf(_light, 0.12))
	_since += delta
	if not _busy:
		var at := PixelView.world_at(game.view.cam_target, game.player.position.y)
		if _home.is_finite() and at.distance_to(_home) < LOOK_MOVE and _up == PixelView.up and _since < LOOK_AGAIN:
			return
		_begin(at)
	_search(Time.get_ticks_usec() + BUDGET_US)


func _show(n: MultiMeshInstance3D, share: float) -> void:
	share = snappedf(share, 0.01)
	if _shares.get(n, -1.0) != share:
		_shares[n] = share
		(n.multimesh.mesh as QuadMesh).material.set_shader_parameter("share", share)


func _begin(at: Vector3) -> void:
	_busy = true
	_since = 0.0
	_home = at
	_up = PixelView.up
	var size: Vector2 = Vector2(game.view.image_size) * PX * 0.5
	_half = Vector2(size.x + LOOK_MOVE, size.y / maxf(PixelView.squash, 0.3) + LOOK_MOVE + 3.0)
	_splash_next = 0
	_splash_count = mini(SPLASH_MOST, roundi(4.0 * _half.x * _half.y * SPLASH_DENSE)) if splashes.visible else 0
	_splash_buf = PackedFloat32Array()
	_drip_buf = PackedFloat32Array()
	_chunks.clear()
	_trees.clear()
	var w = game.world
	# The chunks the view's rectangle, turned as the camera is, can reach.
	var reach := Vector2(absf(PixelView.right.x) * _half.x + absf(_up.x) * _half.y, absf(PixelView.right.y) * _half.x + absf(_up.y) * _half.y) / CELL
	var c := Vector2(at.x, at.z) / CELL
	var a: Vector2i = w.chunk_key(floori(c.x - reach.x), floori(c.y - reach.y))
	var b: Vector2i = w.chunk_key(floori(c.x + reach.x), floori(c.y + reach.y))
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var key := Vector2i(x, z)
			if w.chunks.has(key):
				_chunks.append(key)
				_trees.append_array(w.tree_chunks.get(key, {}).keys())
	for key: Vector2i in _eaves.keys():
		if not key in _chunks:
			_eaves.erase(key)


func _search(until: int) -> void:
	while Time.get_ticks_usec() < until:
		if _splash_next < _splash_count:
			for i in 8:
				_splash(_splash_next)
				_splash_next += 1
		elif not _chunks.is_empty():
			_roof_edges(_chunks.pop_back())
		elif not _trees.is_empty():
			_crown(_trees.pop_back())
		else:
			_give(splashes, _splash_buf, SPLASH_MOST)
			_give(drips, _drip_buf, DRIPS_MOST)
			_busy = false
			return


static func _give(n: MultiMeshInstance3D, buf: PackedFloat32Array, most: int) -> void:
	var count := mini(buf.size() / 20, most)
	buf.resize(count * 20)
	n.multimesh.instance_count = count
	if count > 0:
		n.multimesh.buffer = buf


## An instance's floats: at (x, y, z), its colour, its custom data.
static func _put(buf: PackedFloat32Array, x: float, y: float, z: float, tone: Color, every: float, start: float, rank: float, fall: float) -> void:
	buf.append_array([1.0, 0.0, 0.0, x, 0.0, 1.0, 0.0, y, 0.0, 0.0, 1.0, z, tone.r, tone.g, tone.b, tone.a, every, start, rank, fall])


## A number 0..1 of place `i` of a sequence `salt` (the fraction of its multiples of an irrational: spread evenly).
static func _spread(i: int, k: float) -> float:
	return fposmod(0.5 + i * k, 1.0)


## Splash number `i`: its place in a pattern as large as the view, repeated over the land, where the view is now.
func _splash(i: int) -> void:
	var size := _half * 2.0
	var mid := Vector2(_home.x, _home.z)
	var c := Vector2(mid.dot(PixelView.right), mid.dot(_up))
	var p := Vector2(_spread(i, 0.7548776662), _spread(i, 0.5698402910)) * size
	p = p + ((c - p) / size).round() * size
	var at: Vector2 = PixelView.right * p.x + _up * p.y
	var x := floori(at.x / CELL)
	var z := floori(at.y / CELL)
	var w = game.world
	var y: int = w.surface_y(x, z)
	if y <= 0:
		return
	var rank := _spread(i, 0.6180339887)
	var leaves: int = w.leaf_col(x, z)
	if leaves != 0 and rank > UNDER_CROWN:
		_crown_splash(i, at, (w.top_level(leaves) + 1) * CELL, (rank - UNDER_CROWN) / (1.0 - UNDER_CROWN))
		return
	var m: int = w.get_cell(x, y - 1, z)
	if m < Mat.shader_bits.size() and Mat.shader_bits[m] >> Mat.GLOW_SHIFT & 15 != 0:
		return
	var high := y * CELL
	var fall := 0.0
	if w.slope_mask(x, y - 1, z) != 0 or w.form_at(x, y - 1, z) != WorldData.FORM_CUBE:
		high = w.ground_height(at.x / CELL, at.y / CELL) * CELL
		if high < 0.0:
			return
		fall = -1.0
	else:
		at = Vector2(x + 0.5, z + 0.5) * CELL
	var tone: Color = splashes.get_meta(&"tone")
	_put(_splash_buf, at.x, high + 0.02, at.y, tone, lerpf(SPLASH_EVERY.x, SPLASH_EVERY.y, _spread(i, 0.4142135)),
		_spread(i, 0.7320508) * 0.999 + _soft_at(m), rank, fall)


## Splash number `i` on the leaves at `at`, their top at height `high`.
func _crown_splash(i: int, at: Vector2, high: float, rank: float) -> void:
	at -= _up * CROWN_FRONT
	high += CROWN_FRONT * PixelView.squash / maxf(PixelView.slope, 0.1)
	var tone: Color = splashes.get_meta(&"tone")
	_put(_splash_buf, at.x, high, at.y, tone, lerpf(SPLASH_EVERY.x, SPLASH_EVERY.y, _spread(i, 0.4142135)),
		_spread(i, 0.7320508) * 0.999 + 1.0, rank, 0.0)


func _soft_at(m: int) -> float:
	return 1.0 if m < _soft.size() and _soft[m] == 1 else 0.0


## The edges of the roofs of chunk `key` that water runs off (_eave), looked for only when its cells have changed.
func _roof_edges(key: Vector2i) -> void:
	var w = game.world
	var c = w.chunks.get(key)
	if c == null:
		return
	var now := hash([c.air, w.form_chunks.get(key, {}).size()])
	var had: Array = _eaves.get(key, [])
	if had.is_empty() or had[0] != now:
		var buf := PackedFloat32Array()
		for col in c.air.size():
			var solid: int = ~(c.air[col] | c.water[col] | c.leaf[col]) & w.all_bits
			var top: int = w.top_level(solid)
			# Built, not grown.
			if top < EAVE_HIGH or c.wild[col] & (1 << top) != 0 or c.logs[col] & (1 << top) != 0:
				continue
			_eave(buf, key.x * w.CHUNK + col % w.CHUNK, key.y * w.CHUNK + col / w.CHUNK, top)
		had = [now, buf]
		_eaves[key] = had
	_drip_buf.append_array(had[1])


## The sides of built column (`x`, `z`) with its top at level `top` that its water runs off: down its slope, over
## land at least EAVE_HIGH cells lower, off a roof (air under it or under the column behind it), not off a bare wall.
func _eave(buf: PackedFloat32Array, x: int, z: int, top: int) -> void:
	var w = game.world
	var f: int = w.form_at(x, top, z)
	for d: Vector2i in WorldData.SIDES:
		var ex := 0.5 + d.x * 0.5
		var ez := 0.5 + d.y * 0.5
		if f != WorldData.FORM_CUBE and WorldData.form_top(f, ex, ex, ez, ez) > 0.3:
			continue
		if f == WorldData.FORM_CUBE and (_slopes(x + d.y, top, z + d.x) or _slopes(x - d.y, top, z - d.x)):
			# The end of a ridge: the water runs down the slopes beside it, not over the gable.
			continue
		var under: int = w.surface_y(x + d.x, z + d.y)
		var land := under
		if under < 0:
			land = w.top_level(w.water_col(x + d.x, z + d.y)) + 1
		if land <= 0 or top - land < EAVE_HIGH - 1:
			continue
		if not (_hollow(x, z, top) or _hollow(x - d.x, z - d.y, top + 1)):
			continue
		var h := hash(Vector3i(x, top, z)) ^ hash(d)
		var m: int = w.get_cell(x + d.x, land - 1, z + d.y)
		var from := (top if f != WorldData.FORM_CUBE else top + 1) * CELL
		for i in EAVE_DROPS:
			h = hash(h + i)
			var along := (i + 0.5) / EAVE_DROPS - 0.5
			# A pixel off the edge, so the wall does not hide it: seen right under the roof's last row of pixels.
			var at := Vector2(x + 0.5 + d.x * 0.5 + absf(d.y) * along, z + 0.5 + d.y * 0.5 + absf(d.x) * along) * CELL + Vector2(d) * PX
			_drip(buf, h, at, from, land * CELL + 0.02, _soft_at(m))


## Whether the block of column (`x`, `z`) at level `y` or under it is a ramp of a roof.
func _slopes(x: int, y: int, z: int) -> bool:
	var w = game.world
	return w.form_at(x, y, z) != WorldData.FORM_CUBE or w.form_at(x, y - 1, z) != WorldData.FORM_CUBE


## Whether column (`x`, `z`) has its highest solid cell at or just under level `most` and air under what it stands on.
func _hollow(x: int, z: int, most: int) -> bool:
	var w = game.world
	var solid: int = ~(w.air_col(x, z) | w.water_col(x, z) | w.leaf_col(x, z)) & w.all_bits
	var top: int = w.top_level(solid)
	if top < 3 or top > most + 1:
		return false
	# Within three cells: a roof two cells thick still counts.
	return ~solid & (7 << (top - 3)) != 0


func _drip(buf: PackedFloat32Array, h: int, at: Vector2, from: float, land: float, soft: float) -> void:
	var rank := (h & 1023) / 1023.0
	var every := lerpf(DRIP_EVERY.y, DRIP_EVERY.x, sqrt(rank)) * (0.85 + 0.3 * (h >> 10 & 255) / 255.0)
	# Time enough to hang, fall and break.
	every = maxf(every, 0.6 + sqrt(2.0 * (from - land) / 13.0))
	_put(buf, at.x, from, at.y, drips.get_meta(&"tone"), every, (h >> 18 & 1023) / 1024.0 + soft, rank * 0.999, from - land)


## The drops under the crown of the tree at `col`, from its underside as it is drawn (TreeVolumes.crown_rings) to the
## ground beside its trunk (CROWN_WIDE, CROWN_DEEP).
func _crown(col: Vector2i) -> void:
	var w = game.world
	var rings: PackedFloat32Array = TreeVolumes.crown_rings(w, col)
	var logs: int = w.log_col(col.x, col.y)
	if rings.size() < 3 or logs == 0:
		return
	var foot := WorldData.level_of(logs & -logs) * CELL
	var wide := 0.0
	for i in range(2, rings.size()):
		wide = maxf(wide, rings[i])
	var h := hash(col)
	for i in CROWN_DROPS:
		h = hash(h + i)
		var side := ((h & 255) / 255.0 * 2.0 - 1.0) * wide * CROWN_WIDE
		var deep := lerpf(CROWN_DEEP.x, CROWN_DEEP.y, (h >> 8 & 255) / 255.0) * CELL
		var at := (Vector2(col) + Vector2(0.5, 0.5)) * CELL + PixelView.right * side - PixelView.up * deep
		# The lowest ring that reaches so far out.
		var ring := 2
		while rings[ring] < absf(side):
			ring += 1
		var from := foot + rings[0] + (ring - 2) * rings[1]
		var x := floori(at.x / CELL)
		var z := floori(at.y / CELL)
		var land: int = w.surface_y(x, z)
		if land <= 0 or w.log_col(x, z) != 0 or from - land * CELL < CELL:
			continue
		_drip(_drip_buf, hash(h), at, from, land * CELL + 0.02, _soft_at(w.get_cell(x, land - 1, z)))
