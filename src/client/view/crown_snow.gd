extends Node
## Snow off the crowns (the user's pick, 2026-12-05): when the trees hold snow (the snow cover
## past SNOW_FIRST, as tree_seasons.gdshaderinc grows it on them), a burst of snow comes down
## off a crown
## - struck with the axe (TreeHits._land, for one's own blows and other players' alike), the
##   most snow;
## - in a strong gust of wind (Sky.wind_now past GUST_WIND): crowns round the player in turn,
##   the snow blown along the wind, the more often the stronger the gust;
## - brushed past: the player walking in under a snowy crown shakes it a little (TreeHits.shake)
##   and the snow comes down round them, once a tree till they have left it.
## The snow is the trees' own snow's light steps (SNOW), small clumps (SHAPES) falling fast with a
## few slow ones drifting (damping), drawn by particle.gdshader. Nothing goes over the net and
## the crowns' own snow stays drawn (a picture of a moment). Cheap: a pool of BURSTS small
## one-shot emitters; the trees round the player are looked for SCAN_ROWS rows a frame and only
## while the trees hold snow. Under the setting «Эффекты» (Effects.enabled); the gusts and the
## brushing also under «Жизнь в воздухе» (NatureEffects.on). Held by TreeHits (`snow`).

const Trees := preload("res://src/shared/content/trees.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
const PX := 1.0 / 16.0
## The snow on the trees comes as the snow cover grows: from SNOW_FIRST, all of it at
## SNOW_FULL (tree_seasons.gdshaderinc SEASON_SNOW_FIRST, SEASON_SNOW_FULL: keep them alike).
## A crown drops snow only from SNOW_DROPS of it.
const SNOW_FIRST := 0.05
const SNOW_FULL := 0.6
const SNOW_DROPS := 0.25
## The snow's lightest steps (tree_seasons.gdshaderinc SEASON_SNOW 5 and lighter: the user's ask, 2026-12-05,
## clean white, not grey), a clump each.
const SNOW := [Color(0.88, 0.94, 0.95), Color(0.941, 0.988, 0.988), Color(1.0, 1.0, 1.0)]
## A clump of snow is drawn in SHAPE_PX pixels: a frame of SHAPES each (`o` its lit top, `#` its
## middle, `v` its lightly shaded underside, so it shows on the snowy crowns; the last frames
## specks of powder), turning over FLIPS frames
## in its flight. TONES: how light each mark is, times the snow's step.
const SHAPE_PX := 4
const SHAPES := [
	[".oo.", "o##o", "#vv#", ".vv."],
	["....", ".oo.", "o#v.", ".v.."],
	["....", "oo..", "#v..", "...."],
	["....", ".o#.", ".vv.", "...."],
	["....", ".o..", ".v..", "...."],
	["....", "..o.", "....", "...."],
]
const FLIPS := 3.0
const TONES := {"o": 1.0, "#": 0.95, "v": 0.82}
## Specks of snow off a crown in full snow: struck with the axe, brushed past, in a gust.
const CHOP_FLAKES := 25
const BRUSH_FLAKES := 18
const GUST_FLAKES := 12
## How far toward the camera from the crown's middle the specks start (world units), as much
## higher as keeps them where the crown is on the screen, so the crown's own needles and leaves
## (drawn in 3D, depth-tested) do not hide them (as Effects.TORN_FRONT).
const FRONT := 3.0
## How long a speck flies at most (seconds; each burst ends at the ground under it, _burst), its
## pull down, and how much the air holds the slow ones.
const FLAKE_TIME := 2.0
const FLAKE_FALL := 5.0
const FLAKE_HOLD := Vector2(0.5, 4.0)
const BURSTS := 6
## How wide a burst flies apart (degrees round its push).
const SPREAD := 25.0
## A gust this strong (Sky.wind_now's length) shakes snow off the crowns round the player: one
## crown every GUST_EVERY.x seconds at GUST_FULL and over, every GUST_EVERY.y at GUST_WIND, the
## more snow off it the stronger (GUST_MORE: times GUST_FLAKES at GUST_WIND and at GUST_FULL), so a
## calm takes none and a blizzard a lot (the user's ask, 2026-12-15; then half as much at every wind).
const GUST_WIND := 1.0
const GUST_FULL := 3.5
const GUST_EVERY := Vector2(0.5, 5.0)
const GUST_MORE := Vector2(0.5, 1.6)
## The trees round the player the gusts take snow off: looked for SCAN_REACH cells round it
## the player (about the screen's half, wider than high), again when they have moved SCAN_MOVE
## world units.
const SCAN_REACH := Vector2i(14, 20)
const SCAN_MOVE := 4.0
const SCAN_ROWS := 6
## The player brushes a tree whose trunk stands within BRUSH_REACH cells of them under a
## crown (its cells over their column); the same tree again only after BRUSH_AGAIN seconds
## away from it. The crown leans BRUSH_SHAKE of an axe's blow.
const BRUSH_REACH := 2
const BRUSH_AGAIN := 4.0
const BRUSH_SHAKE := 0.35
## How far round the player the brushed snow comes down (cells each way, the column's middle
## counted), and how wide it flies apart (degrees round straight down).
const BRUSH_WIDE := 3.0
const BRUSH_SPREAD := 55.0
## How far round its trunk a crown's cells are looked for (cells each way, a gust's crown).
const CROWN_REACH := 2

var game
var hits
var _emitters: Array[CPUParticles3D] = []
var _next := 0
## The trees found round the player (columns), where they were, and the row the search has come
## to (past SCAN_REACH.y: done).
var _trees: Array[Vector2i] = []
var _found: Array[Vector2i] = []
var _home := Vector2.INF
var _row := 1 << 20
var _gust_in := 0.0
## The column the player stood on last, and the trees brushed lately: column -> seconds left.
var _col := Vector2i(1 << 20, 0)
var _brushed := {}


func _init(g, tree_hits) -> void:
	game = g
	hits = tree_hits


## How much snow the trees hold now (0..1, as tree_seasons.gdshaderinc's snow_grown).
func held() -> float:
	var clock = game.get("clock")
	if clock == null:
		return 0.0
	return clampf((clock.snow - SNOW_FIRST) / (SNOW_FULL - SNOW_FIRST), 0.0, 1.0)


## Whether the tree of `species` on column `col` holds snow (not a tree of the hot zones).
static func holds(species: int, col: Vector2i) -> bool:
	if species < 0 or species >= Trees.SPECIES.size():
		return false
	return TreeVolumes.year_of(species, col) != TreeVolumes.YEAR_HOT


## The snow off the crown of the tree of column `col` struck with the axe from `from`.
func chop(col: Vector2i, species: int, from: Vector3) -> void:
	var snow := held()
	if not _on(false) or snow < SNOW_DROPS or not holds(species, col):
		return
	var box := _crown(col, CROWN_REACH + 1)
	if box.is_empty():
		return
	var away := Vector2(col.x + 0.5 - from.x / CELL, col.y + 0.5 - from.z / CELL).normalized()
	_burst(box, roundi(CHOP_FLAKES * snow), Vector3(away.x * 0.4, -0.3, away.y * 0.4), 1.0, _foot(col))


func _process(delta: float) -> void:
	for col: Vector2i in _brushed.keys():
		_brushed[col] -= delta
		if _brushed[col] <= 0.0:
			_brushed.erase(col)
	var snow := held()
	if snow < SNOW_DROPS or not _on(true) or game.get("player") == null or game.get("view") == null:
		return
	if game.get("chunks") != null and game.chunks.indoor:
		return
	_brush(snow)
	var p: Vector3 = game.player.position
	_scan(Vector2(p.x, p.z))
	var sky = game.get("sky")
	if sky == null:
		return
	var wind: Vector2 = sky.wind_now
	var strength := wind.length()
	if strength < GUST_WIND or _trees.is_empty():
		_gust_in = minf(_gust_in, GUST_EVERY.y * 0.5)
		return
	_gust_in -= delta
	if _gust_in > 0.0:
		return
	var k := clampf((strength - GUST_WIND) / (GUST_FULL - GUST_WIND), 0.0, 1.0)
	_gust_in = lerpf(GUST_EVERY.y, GUST_EVERY.x, k) * randf_range(0.6, 1.4)
	var col: Vector2i = _trees[randi() % _trees.size()]
	var w = game.world
	var sp: int = w.trees.get(col, -1)
	if not holds(sp, col) or Trees.SPECIES[sp].dead and randf() < 0.5:
		return
	var box := _crown(col, CROWN_REACH)
	if box.is_empty():
		return
	var along := wind.normalized() * (1.5 + 1.5 * k)
	_burst(box, roundi(GUST_FLAKES * snow * lerpf(GUST_MORE.x, GUST_MORE.y, k)), Vector3(along.x, -0.4, along.y), 0.6, _foot(col))


## Whether the snow comes off now: the effects on, and for the gusts and the brushing
## (`air`) the life in the air too.
func _on(air: bool) -> bool:
	var fx = hits.fx
	if fx == null or not fx.enabled:
		return false
	return not air or fx.nature == null or fx.nature.on


## The player walking in under a snowy crown shakes snow off it round them.
func _brush(snow: float) -> void:
	var p: Vector3 = game.player.position
	var col := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	if col == _col:
		return
	_col = col
	var w = game.world
	var over: int = w.leaf_col(col.x, col.y)
	if over == 0:
		return
	var low := WorldData.level_of(over & -over)
	if low * CELL < p.y:
		return
	for dz in range(-BRUSH_REACH, BRUSH_REACH + 1):
		for dx in range(-BRUSH_REACH, BRUSH_REACH + 1):
			var tree := col + Vector2i(dx, dz)
			if _brushed.has(tree):
				_brushed[tree] = BRUSH_AGAIN
				return
			var sp: int = w.trees.get(tree, -1)
			if sp < 0 or w.log_col(tree.x, tree.y) == 0 or not holds(sp, tree):
				continue
			_brushed[tree] = BRUSH_AGAIN
			var logs: int = w.log_col(tree.x, tree.y)
			var foot := Vector3(tree.x + 0.5, WorldData.level_of(logs & -logs), tree.y + 0.5) * CELL
			hits.shake(foot, p, BRUSH_SHAKE)
			# Round the player, from the crown's underside over them, spread wide (the user's ask, 2026-12-05).
			var box := [Vector3(col.x - BRUSH_WIDE + 1.0, low, col.y - BRUSH_WIDE + 1.0) * CELL,
				Vector3(col.x + BRUSH_WIDE, low + 1.0, col.y + BRUSH_WIDE) * CELL]
			_burst(box, roundi(BRUSH_FLAKES * snow), Vector3(0.0, -0.8, 0.0), 1.0, p.y, BRUSH_SPREAD)
			return


## Looks for the trees round the player at `view` (x, z) once they have moved,
## SCAN_ROWS rows of columns a frame, the old ones kept meanwhile.
func _scan(view: Vector2) -> void:
	var w = game.world
	if _row > SCAN_REACH.y:
		if _home.distance_to(view) < SCAN_MOVE:
			return
		_home = view
		_row = -SCAN_REACH.y
		_found = []
	var c := Vector2i(floori(_home.x / CELL), floori(_home.y / CELL))
	var last := mini(_row + SCAN_ROWS, SCAN_REACH.y + 1)
	for dz in range(_row, last):
		for dx in range(-SCAN_REACH.x, SCAN_REACH.x + 1):
			var col := Vector2i(c.x + dx, c.y + dz)
			if w.trees.has(col) and w.log_col(col.x, col.y) != 0:
				_found.append(col)
	_row = last
	if _row > SCAN_REACH.y:
		_trees = _found
		_found = []


## The box of the crown round column `col`'s trunk, its cells `reach` cells each way:
## [its low corner, its high corner] (world units), or [] for none.
func _crown(col: Vector2i, reach: int) -> Array:
	var w = game.world
	var bits := 0
	var x0 := INF
	var x1 := -INF
	var z0 := INF
	var z1 := -INF
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var b: int = w.leaf_col(col.x + dx, col.y + dz)
			if b == 0:
				continue
			bits |= b
			x0 = minf(x0, col.x + dx)
			x1 = maxf(x1, col.x + dx + 1)
			z0 = minf(z0, col.y + dz)
			z1 = maxf(z1, col.y + dz + 1)
	if bits == 0:
		return []
	var low := WorldData.level_of(bits & -bits)
	var high := low
	for k in range(low + 1, 63):
		if bits & (1 << k) != 0:
			high = k
	return [Vector3(x0, low, z0) * CELL, Vector3(x1, high + 1, z1) * CELL]


## `n` specks of snow off the crown box `box` (_crown), pushed `push` (world units a second),
## from its top (no higher, the user's ask 2026-12-05) down `depth` of its height, at its side
## toward the camera so the crown does not hide them, flying apart `spread` degrees; none flies on below `ground` (the height
## of the ground under the tree), the burst's life cut to the fastest speck's fall to it.
func _burst(box: Array, n: int, push: Vector3, depth: float, ground: float, spread := SPREAD) -> void:
	if n < 1:
		return
	var a: Vector3 = box[0]
	var b: Vector3 = box[1]
	var mid := (a + b) * 0.5
	var size := b - a
	# Drawn nearer the camera in depth alone (particle.gdshader `behind`): it falls by its tree, to the ground there. A cell
	# before the trunk, out of its own column, whose ground is the trunk's top to the shader.
	var front := maxf(FRONT, size.z * 0.5 + 0.5)
	var near: Vector2 = -PixelView.up * CELL
	var top := clampf(depth, 0.1, 1.0)
	var high := b.y - PX * SHAPE_PX
	var low := maxf(high - size.y * top, ground + PX * SHAPE_PX)
	if high <= low:
		return
	var p := _emitter()
	p.amount = n
	p.position = Vector3(mid.x + near.x, (high + low) * 0.5, mid.z + near.y)
	p.emission_box_extents = Vector3(size.x * 0.3, (high - low) * 0.5, minf(size.z * 0.15, CELL * 0.4))
	p.direction = push.normalized() if push.length() > 0.01 else Vector3.DOWN
	p.spread = spread
	p.initial_velocity_min = push.length() * 0.5
	p.initial_velocity_max = push.length() * 1.2 + 0.3
	# The fastest speck (pulled down the most, held the least, thrown down the hardest) from the
	# box's middle reaches the ground when its life ends; the slower ones end over it.
	var fall := maxf(0.05, (high + low) * 0.5 - ground)
	var pull := FLAKE_FALL - FLAKE_HOLD.x
	var v0 := maxf(0.0, -p.direction.y) * p.initial_velocity_max
	p.lifetime = clampf((-v0 + sqrt(v0 * v0 + 2.0 * pull * fall)) / pull, 0.3, FLAKE_TIME)
	var sky = game.get("sky")
	var light := clampf(maxf(sky.sky_light, sky.flash), 0.12, 1.0) if sky != null else 1.0
	((p.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("light", light)
	((p.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("behind", -front)
	p.restart()


## The height of the foot of the trunk of column `col`'s tree (world units).
func _foot(col: Vector2i) -> float:
	var logs: int = game.world.log_col(col.x, col.y)
	return WorldData.level_of(logs & -logs) * CELL if logs != 0 else game.player.position.y


func _emitter() -> CPUParticles3D:
	if _emitters.size() < BURSTS:
		var fx = hits.fx
		var e: CPUParticles3D = fx._emitter(CHOP_FLAKES, FLAKE_TIME, Vector2(SHAPE_PX * PX, SHAPE_PX * PX), 1.0)
		fx.remove_child(e)
		add_child(e)
		e.one_shot = true
		e.explosiveness = 0.7
		e.randomness = 0.5
		e.lifetime_randomness = 0.3
		e.gravity = Vector3(0.0, -FLAKE_FALL, 0.0)
		# Clumps drop, powder drifts: the air holds some far more than others.
		e.damping_min = FLAKE_HOLD.x
		e.damping_max = FLAKE_HOLD.y
		e.color_initial_ramp = fx._ramp(SNOW)
		e.scale_amount_min = 1.0
		e.scale_amount_max = 1.5
		e.anim_offset_min = 0.0
		e.anim_offset_max = 1.0
		var mat := (e.mesh as QuadMesh).material as ShaderMaterial
		mat.set_shader_parameter("sky_only", 0.0)
		mat.set_shader_parameter("shape", _shapes())
		mat.set_shader_parameter("frames", SHAPES.size())
		mat.set_shader_parameter("flips", FLIPS)
		_emitters.append(e)
	var p := _emitters[_next]
	_next = (_next + 1) % BURSTS
	return p


## The picture of SHAPES, its frames side by side, grey by TONES.
static var _shape_tex: ImageTexture


static func _shapes() -> ImageTexture:
	if _shape_tex != null:
		return _shape_tex
	var img := Image.create_empty(SHAPES.size() * SHAPE_PX, SHAPE_PX, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for f in SHAPES.size():
		for y in SHAPE_PX:
			for x in SHAPE_PX:
				var mark := str(SHAPES[f][y])[x]
				if TONES.has(mark):
					var t: float = TONES[mark]
					img.set_pixel(f * SHAPE_PX + x, y, Color(t, t, t, 1.0))
	_shape_tex = ImageTexture.create_from_image(img)
	return _shape_tex
