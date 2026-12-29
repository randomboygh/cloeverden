extends MultiMeshInstance3D
## The suns on the ground in the shade of the trees while the moon goes over the sun (Clock.eclipse): each gap in the
## leaves draws the sun's own picture, so under every crown lie dozens of little suns, all bitten from the same side,
## then crescents, then slivers. SunRays owns it, makes it with the first eclipse and tells it how the light falls; each is
## where a point inside a crown comes down to along the light, laid out a few trees a frame. Drawn by eclipse_suns.gdshader,
## which leaves out what of them lies outside the drawn shadow.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const EclipseSunsShader := preload("res://shaders/eclipse_suns.gdshader")

const CELL := WorldData.CELL
## How many suns lie under a tree, for each world unit its crown reaches from the trunk, and the most of them in all.
const A_UNIT := 30.0
const MOST := 2400
## The share of the crown's reach its suns come through: its shadow's edge is left without them.
const INNER := 0.62
## No two suns lie closer than this, in world units (their light would add up).
const APART := 0.5
## How wide a sun is, in world units.
const WIDTH := Vector2(0.4, 0.62)
## Microseconds a frame spends on laying them out.
const WORK_US := 500
## Laid out anew as the player has moved so far (world units), or the light has turned so much (1 - the dot of its ways).
const MOVED := 4.0
const TURNED := 0.0008
## How far past the picture's edges a tree is looked for (its crown's light reaches into it from there), and the farthest
## from the player, in world units.
const REACH := 12.0
const FARTHEST := 40.0
## The farthest the light goes from a crown, in world units, when it meets no ground (out over a cliff).
const LONGEST := 48.0
## The step it is looked along at high over the ground (_length), in world units.
const COARSE := 3.0
## Levels a crown is looked for above the foot of its trunk.
const CROWN_LEVELS := 24
## Columns from the trunk a crown is looked for at the middle of its height.
const CROWN_REACH := 8
## Crowns remembered before the memory is cleared.
const MAX_CROWNS := 4096

var rays
var _mat: ShaderMaterial
var _at := Vector3.INF
var _way := Vector3.ZERO
var _trees := []
var _data := PackedFloat32Array()
## The squares of APART units with a sun in them: where it lies.
var _taken := {}
## The crowns found: {column: Vector3(foot, top, radius) in world units}.
var _crowns := {}
var _rng := RandomNumberGenerator.new()


## `r` is the SunRays that owns it.
func _init(r = null) -> void:
	rays = r


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = EclipseSunsShader
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = rays._quad()
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0


## Each frame there is light: how much of the sun is covered (0 none: nothing is drawn), and whether the moon
## is on its way out.
func update(eclipse: float, passing := false) -> void:
	visible = eclipse > 0.0
	if not visible:
		_at = Vector3.INF
		return
	var down := shadow_way(rays.to_sun)
	_mat.set_shader_parameter("eclipse", eclipse)
	_mat.set_shader_parameter("moon_side", -1.0 if passing else 1.0)
	_mat.set_shader_parameter("amount", rays.amount)
	_mat.set_shader_parameter("light_color", PixelView.paint3(rays.color))
	_mat.set_shader_parameter("light_down", rays._shaft_way())
	var p: Vector3 = rays.game.player.position
	if p.distance_to(_at) > MOVED or down.dot(_way) < 1.0 - TURNED:
		_at = p
		_way = down
		_trees = _trees_near(p)
		_trees.reverse()
		_data = PackedFloat32Array()
		_taken = {}
	if _trees.is_empty():
		return
	var t := Time.get_ticks_usec()
	while not _trees.is_empty() and Time.get_ticks_usec() - t < WORK_US:
		_lay_under(_trees.pop_back())
		if _data.size() >= MOST * rays.INSTANCE_FLOATS:
			_data.resize(MOST * rays.INSTANCE_FLOATS)
			_trees = []
	if _trees.is_empty():
		rays._fill(multimesh, _data, MOST)


## The way the drawn shadows run down through the world for a sun toward `to_sun` (PixelView.light_dir: the light stands in
## the sheared world, so they reach farther up the picture than the light's own way does).
static func shadow_way(to_sun: Vector3) -> Vector3:
	var y := maxf(to_sun.y, 0.05)
	return Vector3(-to_sun.x / y, -1.0, -1.0 - to_sun.z / y).normalized()


## Lays the suns under the tree with its trunk in column `col`: the same every time.
func _lay_under(col: Vector2i) -> void:
	var w = rays.game.world
	var crown := _crown(w, col)
	if crown.x <= -INF:
		return
	var rings: PackedFloat32Array = TreeVolumes.crown_rings(w, col)
	var mid := Vector2((col.x + 0.5) * CELL, (col.y + 0.5) * CELL)
	_rng.seed = hash(col)
	for i in roundi(crown.z * A_UNIT):
		var up := _rng.randf_range(0.2, 0.97)
		var a := _rng.randf() * TAU
		var share := sqrt(_rng.randf()) * INNER
		var wide := _rng.randf_range(WIDTH.x, WIDTH.y)
		var look := Color(wide, 0.0, _rng.randf(), _rng.randf_range(0.55, 1.0))
		var height := (crown.y - crown.x) * up
		var reach := crown.z
		if not rings.is_empty():
			height = rings[0] + (rings.size() - 2) * rings[1] * up
			reach = _ring_reach(rings, height)
		if reach <= 0.0:
			continue
		var top := Vector3(mid.x + cos(a) * share * reach, crown.x + height, mid.y + sin(a) * share * reach)
		var length := _length(w, top, crown.x, _way)
		var foot: Vector3 = top + _way * length
		var square := Vector2i(floori(foot.x / APART), floori(foot.z / APART))
		if _near_one(square, foot):
			continue
		if length < LONGEST and rays._seen(w, foot, 2.0):
			_taken[square] = foot
			rays._put(_data, foot, look)


## Whether a sun lies closer than APART to `foot`, in square `square` of _taken or one beside it.
func _near_one(square: Vector2i, foot: Vector3) -> bool:
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var other: Vector3 = _taken.get(square + Vector2i(dx, dz), Vector3.INF)
			if other.distance_squared_to(foot) < APART * APART:
				return true
	return false


## The trunk columns whose suns can show in the picture round a player at `p`, nearest to the player first.
func _trees_near(p: Vector3) -> Array:
	var reach := minf(FARTHEST, rays._picture(p).size.length() * 0.5 / minf(PixelView.squash, 1.0) + REACH)
	var cols := []
	# Sorted as whole numbers: the distance squared (64ths of a unit) over the index.
	var keys := PackedInt64Array()
	var here := Vector2(p.x, p.z)
	var from := Vector2i(((here - Vector2(reach, reach)) / CELL).floor())
	var to := Vector2i(((here + Vector2(reach, reach)) / CELL).floor())
	for kz in range(from.y >> WorldData.SHIFT, (to.y >> WorldData.SHIFT) + 1):
		for kx in range(from.x >> WorldData.SHIFT, (to.x >> WorldData.SHIFT) + 1):
			for col: Vector2i in rays.game.world.trees_in(Vector2i(kx, kz)):
				var d := ((Vector2(col) + Vector2(0.5, 0.5)) * CELL - here).length_squared()
				if d < reach * reach:
					keys.append((int(d * 64.0) << 24) | cols.size())
					cols.append(col)
	keys.sort()
	var out := []
	out.resize(keys.size())
	for i in keys.size():
		out[i] = cols[keys[i] & 0xFFFFFF]
	return out


## How far the light from `top` runs along the light (`way`) before it meets the ground (or
## water), LONGEST at most. Until it comes down near the height of the tree's foot
## `foot` only a hill can stop it, so it is looked at every COARSE units there and a
## unit at a time below; then halved down to a 16th of a unit, so the sun lies on
## the ground. (A unit at a time all the way was 20-40 looks at the ground each, up
## to a millisecond a tree on a PC: a phone's frame of 5-11 ms, 2026-11-15.)
func _length(w, top: Vector3, foot: float, way: Vector3) -> float:
	var drop := -way.y
	var level := (top.y - foot) / drop if drop > 0.01 else LONGEST
	var above := 0.0
	var length := 1.0
	while not _under(w, top + way * length):
		above = length
		length += COARSE if length + COARSE < level - 1.0 else 1.0
		if length >= LONGEST:
			return LONGEST
	while length - above > 1.0 / 16.0:
		var half := (above + length) * 0.5
		if _under(w, top + way * half):
			length = half
		else:
			above = half
	return length


## World point `p` is under the ground (or the water's top).
func _under(w, p: Vector3) -> bool:
	var ground: float = rays._ground(w, Vector2(p.x, p.z))
	return ground <= -INF or p.y <= ground


## The crown of the tree with its trunk in column `col`: Vector3(the foot of the trunk,
## the top of the crown, how far it reaches from the trunk) in world units, x -INF
## when no trunk is there; looked for once.
func _crown(w, col: Vector2i) -> Vector3:
	if _crowns.has(col):
		return _crowns[col]
	if _crowns.size() > MAX_CROWNS:
		_crowns.clear()
	var found := Vector3(-INF, 0.0, 0.0)
	# The column's top is the trunk's (crowns are left out): down it to the foot.
	var base := floori(w.ground_height(col.x + 0.5, col.y + 0.5))
	if w.get_cell(col.x, base - 1, col.y) != Mat.LOG:
		base = -1
	while base > 0 and w.get_cell(col.x, base - 1, col.y) == Mat.LOG:
		base -= 1
	if base >= 0:
		var top := base
		while top < base + CROWN_LEVELS and w.get_cell(col.x, top, col.y) != Mat.AIR:
			top += 1
		var middle := (base + top) / 2
		var reach := 1
		for d in range(1, CROWN_REACH):
			if w.get_cell(col.x + d, middle, col.y) == Mat.AIR and w.get_cell(col.x - d, middle, col.y) == Mat.AIR \
					and w.get_cell(col.x, middle, col.y + d) == Mat.AIR and w.get_cell(col.x, middle, col.y - d) == Mat.AIR:
				break
			reach = d + 1
		found = Vector3(base * CELL, top * CELL, reach * CELL)
	_crowns[col] = found
	return found



## How far crown rings `rings` (TreeVolumes.crown_rings) reach from the trunk `height` over the foot: 0 above and
## under the crown.
static func _ring_reach(rings: PackedFloat32Array, height: float) -> float:
	var i := floori((height - rings[0]) / rings[1])
	return rings[i + 2] if i >= 0 and i < rings.size() - 2 else 0.0
