extends RefCounted
## The ropes of the zip lines (ZipLine, docs/systems/crafting/zip-lines.md): one strung between two posts sags between them,
## pulled into a corner where somebody hangs on it; its roller waits at the upper end, or where the last ride left it, and
## goes with the rider, rattling the faster it goes. The rope the player tied to a post and holds runs from there to their
## hand. Lines of the world's pixels, as the fishing line's, laid anew only when something about them changed. Owned by
## Props; with no post in sight a step is a look at an empty list.

const Items := preload("res://src/shared/content/items.gd")
const ZipLine := preload("res://src/shared/game/placed/zip_line.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const LineShader := preload("res://shaders/fishing_line.gdshader")
const FishingLine := preload("res://src/client/view/models/fishing_line.gd")

const ROPE := Color(0.8, 0.66, 0.44, 1.0)
const SHADE := Color(0.44, 0.33, 0.21, 1.0)
## Voxels of the roller under the middle of its wheel (tools/art/voxels/voxel_zip_art.gd WHEEL).
const WHEEL := 4.0
## A piece of the rope for so many cells, and how many at most.
const PIECE := 1.5
const PIECES := 40
## Farther than this from the player (world units) a line is not drawn.
const SEEN := 70.0
## How near a line (world units) one who rides must be told to be to hang on it.
const HOLD := 1.5
## The rope behind the player who carries its end: where the hand is over the feet, its sag as a share of the length.
const HAND := 0.55
const LOOSE_SAG := 0.09
## World units of the way between two rattles of the roller, and seconds between them at least.
const RATTLE_EVERY := 0.9
const RATTLE_LEAST := 0.09

var game
## The lines drawn, by [from, to] (voxels, the lesser first): {node, lines, roller, laid, rest (the share of the way the
## roller stands at), rider (the share somebody hangs at, -1 nobody), heard (the share it last rattled at), at (when)}.
var _lines := {}
## The rope from a post to the player's hand, {} for none drawn.
var _loose := {}
var _roller = null


func _init(g) -> void:
	game = g


## Somebody hangs on the line from `from` to `to` (voxels) this frame, at share `k` of the way.
func ridden(from: Vector3i, to: Vector3i, k: float) -> void:
	var key := _key(from, to)
	if _lines.has(key):
		_lines[key].rider = k if key[0] == from else 1.0 - k


## Where the hands of one riding a line are, by where their feet are told to be (another player): on the nearest line, which
## they hang on this frame; over the feet where none is near (not told of yet).
func hold(feet: Vector3) -> Vector3:
	var best := HOLD
	var out := feet + Vector3(0.0, ZipLine.HANG * ZipLine.CELL, 0.0)
	var on := []
	var share := 0.0
	for key: Array in _lines:
		var a := ZipLine.point(key[0])
		var b := ZipLine.point(key[1])
		var way := Vector2(b.x - a.x, b.z - a.z)
		var k := clampf((Vector2(feet.x - a.x, feet.z - a.z)).dot(way) / maxf(way.length_squared(), 0.001), 0.0, 1.0)
		var p := ZipLine.at(game.world, a, b, k, ZipLine.SAG_LADEN)
		var off := Vector2(p.x - feet.x, p.z - feet.z).length() + absf(maxf(0.0, feet.y - p.y))
		if off < best:
			best = off
			out = p
			on = key
			share = k
	if not on.is_empty():
		_lines[on].rider = share
	return out


## Each frame: lays the ropes strung in sight and the one the player holds, puts the rollers on them.
func update() -> void:
	if game.placed == null:
		return
	var posts: Dictionary = game.placed.posts
	var end: Array = game.zip.tied if game.get("zip") != null else []
	if posts.is_empty() and _lines.is_empty() and _loose.is_empty() and end.is_empty():
		return
	var seen := {}
	var me: Vector3 = game.player.position
	for tip: Vector3i in posts:
		var e: Dictionary = posts[tip]
		if not ZipLine.is_strung(e):
			continue
		var key := _key(tip, tip + e.zip)
		if seen.has(key) or not _near(me, key):
			continue
		seen[key] = true
		if not _lines.has(key):
			_lines[key] = _made(key)
		_lay_line(key, _lines[key])
	for key: Array in _lines.keys():
		if not seen.has(key):
			_drop(_lines[key])
			_lines.erase(key)
	if end.is_empty():
		if not _loose.is_empty():
			_drop(_loose)
			_loose = {}
		return
	if _loose.is_empty():
		_loose = _drawn()
	var from := ZipLine.point(end[0])
	var hand := me + Vector3(0.0, HAND, 0.0)
	_light(_loose)
	var by := [from, hand, PixelView.right, PixelView.slope]
	if by != _loose.laid:
		_loose.laid = by
		_lay(_loose, _curve(from, hand, LOOSE_SAG))


static func _key(a: Vector3i, b: Vector3i) -> Array:
	return [a, b] if a < b else [b, a]


## Whether any of line `key` is near enough to `me` to be drawn.
static func _near(me: Vector3, key: Array) -> bool:
	return Geometry3D.get_closest_point_to_segment(me, ZipLine.point(key[0]), ZipLine.point(key[1])).distance_to(me) < SEEN


func _drawn() -> Dictionary:
	var node := MeshInstance3D.new()
	var lines := ImmediateMesh.new()
	var m := ShaderMaterial.new()
	m.shader = LineShader
	node.mesh = lines
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (The view leans what is high up aside, as for the fishing line.)
	node.extra_cull_margin = PixelView.CULL_ANYWHERE
	game.world_root.add_child(node)
	return {"node": node, "lines": lines, "roller": null, "laid": []}


func _made(key: Array) -> Dictionary:
	var out := _drawn()
	var k := ZipLine.FROM_END / maxf(ZipLine.length(key[0], key[1]), 1.0)
	out.merge({"rest": k if key[0].y >= key[1].y else 1.0 - k, "rider": -1.0, "heard": -1.0, "at": 0.0})
	if _roller == null:
		for id: String in Items.IDS:
			if ZipLine.rope_of(id) > 0:
				_roller = VoxelProps.of_item(Items.get_item(id), true, "_wheel")
				break
	if _roller != null:
		var node := MeshInstance3D.new()
		node.mesh = _roller.build_merged_mesh()
		node.material_override = game.world_mat
		node.scale = Vector3.ONE / ZipLine.UNIT
		node.layers = PixelView.LAYER_THINGS
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.rotation.y = -atan2(key[1].z - key[0].z, key[1].x - key[0].x)
		game.world_root.add_child(node)
		out.roller = node
	return out


static func _drop(line: Dictionary) -> void:
	line.node.queue_free()
	if line.roller != null:
		line.roller.queue_free()


## Lays strung line `line` between the ends of `key`, the corner under its rider, and puts its roller where they hang.
func _lay_line(key: Array, line: Dictionary) -> void:
	_light(line)
	var k: float = line.rider
	line.rider = -1.0
	if k >= 0.0:
		line.rest = k
		_rattle(key, line)
	else:
		line.heard = -1.0
	var by := [k, line.rest, PixelView.right, PixelView.slope]
	if by == line.laid:
		return
	line.laid = by
	var a := ZipLine.point(key[0])
	var b := ZipLine.point(key[1])
	var hung := ZipLine.at(game.world, a, b, line.rest, ZipLine.SAG if k < 0.0 else ZipLine.SAG_LADEN)
	if k < 0.0:
		_lay(line, _curve(a, b, ZipLine.SAG))
	else:
		# Drawn tight on both sides of the one who hangs there: each side sags by its own share of the way.
		var out := _curve(a, hung, ZipLine.SAG * k)
		out.append_array(_curve(hung, b, ZipLine.SAG * (1.0 - k)))
		_lay(line, out)
	if line.roller != null:
		line.roller.position = hung - Vector3(0.0, WHEEL / ZipLine.UNIT, 0.0)
		game.props.fit(line.roller)


## The rope from `a` to `b` sagging `sag` of its length, over the ground it lies on.
func _curve(a: Vector3, b: Vector3, sag: float) -> PackedVector3Array:
	var n := clampi(ceili(a.distance_to(b) / ZipLine.CELL / PIECE), 2, PIECES)
	var out := PackedVector3Array()
	for i in n + 1:
		out.append(ZipLine.at(game.world, a, b, float(i) / n, sag))
	return out


## Draws rope `line` along `points`: two pixels thick, the lower one darker.
static func _lay(line: Dictionary, points: PackedVector3Array) -> void:
	var under := Vector3(0.0, -PixelView.height_drawn(1.0 / PixelView.PIXELS_PER_UNIT), 0.0)
	var lines: ImmediateMesh = line.lines
	lines.clear_surfaces()
	lines.surface_begin(Mesh.PRIMITIVE_LINES)
	for part: Array in [[SHADE, under], [ROPE, Vector3.ZERO]]:
		for i in points.size() - 1:
			for p: Vector3 in [points[i], points[i + 1]]:
				lines.surface_set_color(part[0])
				lines.surface_add_vertex(p + part[1])
	lines.surface_end()


func _light(line: Dictionary) -> void:
	var sky = game.sky
	var light := 1.0 if sky == null else clampf(maxf(sky.sky_light, sky.flash), 0.0, 1.0)
	PixelView.give(line.node.material_override, &"sky", FishingLine.NIGHT.lerp(Vector3.ONE, light))


## The roller of `line` rattles over the rope as it goes, higher the faster.
func _rattle(key: Array, line: Dictionary) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if line.heard < 0.0:
		line.heard = line.rest
		line.at = now
		return
	var way := absf(line.rest - line.heard) * ZipLine.length(key[0], key[1]) * ZipLine.CELL
	var gone: float = now - line.at
	if way < RATTLE_EVERY or gone < RATTLE_LEAST:
		return
	var pace := clampf(way / gone / (ZipLine.GLIDE_PACE * ZipLine.CELL), 0.0, 1.0)
	line.heard = line.rest
	line.at = now
	if game.get("sound") != null:
		game.sound.play("zip_roll", ZipLine.point(key[0]).lerp(ZipLine.point(key[1]), line.rest), lerpf(0.35, 1.0, pace),
			lerpf(0.75, 1.25, pace))
