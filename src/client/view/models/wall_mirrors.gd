extends Node3D
## The figures seen in the mirrors hung on walls (the "Mirrors" bundle, an item with `mirror`): the player and the
## other players standing in front of a mirror, near the view, are drawn on its glass (sprite_wall_mirror.gdshader)
## as a mirror shows them: the frame of the way the figure faces turned back across the glass, flipped, a little
## deeper in the glass the farther the figure stands from it. Only the figures are drawn again, nothing of the room
## behind them (the glass's own colours are the model's): a copy of a sprite a figure in front of a mirror, at most
## MOST at once. Looked for a few times a second; the copies follow their figures' frames every frame. `game` is
## the Main node.

const Placed := preload("res://src/shared/game/placed/placed.gd")
const Items := preload("res://src/shared/content/items.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const BarkHang := preload("res://src/client/view/models/bark_hang.gd")
const WaterEffects := preload("res://src/client/view/effects/water_effects.gd")
const MirrorShader := preload("res://shaders/sprite_wall_mirror.gdshader")

const CELL := WorldData.CELL
## Voxels a world unit.
const VOXELS := 16.0
## How far in front of a mirror's glass a figure is seen in it, world units (five cells), and how far to its
## side past its edge.
const REACH := 2.5
const SIDE := 0.75
## How far from the view's middle a mirror is looked at, world units.
const NEAR_VIEW := 14.0
## The most figures drawn in mirrors at once.
const MOST := 6
## How much deeper in the glass than on the floor in front a figure is seen: a real mirror shows it as deep
## behind the glass as it stands in front (1), which in the 3/4 view put the head over the top of a mirror hung
## on a wall three cells high for anyone a cell away; at this share the whole figure shows from a few cells.
const DEPTH := 0.12
## How much lower than its feet a figure is seen, world units (a pixel and a half): standing at the glass, its
## feet at the glass's foot.
const DROP := 0.1
## Seconds between looks at who stands in front of which mirror.
const LOOK_EVERY := 0.2

var game
## Each mirror hung, by its record's cell: {"e": the record, "at": its glass's lower left corner seen from in
## front, "right": the way along the wall to its right, "out": the way out of the glass (both level, a unit
## long), "size": its width and height, "round", "tint"}.
var mirrors := {}
## Each figure seen now: [mirror cell, the figure (Player)] -> its copy (MeshInstance3D).
var _seen := {}
var _clock := 0.0


## `g` is the Main node.
func _init(g = null) -> void:
	game = g


## Shows the mirrors of `placed` (the client's copy of the things) as they come and go.
func watch(placed) -> void:
	placed.added.connect(_on_added)
	placed.removed.connect(_on_removed)
	for e: Dictionary in placed.things:
		_on_added(e)


## The glass of mirror `e` in the world (see `mirrors`): the item's `mirror` rectangle on the model's front face
## (the glass a voxel thick against the wall, so its face two voxels out), turned with the model about the middle
## of its square as Props turns it (Placed.turn_voxels), `off` from its cells (BarkHang).
static func glass_of(e: Dictionary, off := Vector3.ZERO) -> Dictionary:
	var item := Items.get_item(e.item)
	var r: Array = item.mirror.frame
	var side := float(Placed.size_of(e.item) * 8)
	var at := Vector2(r[0], 2.0)
	var right := Vector2(1.0, 0.0)
	var out := Vector2(0.0, 1.0)
	for i in posmod(int(e.get("turn", 0)), 4):
		at = Vector2(side - at.y, at.x)
		right = Vector2(-right.y, right.x)
		out = Vector2(-out.y, out.x)
	var origin := Vector3(e.cell) * CELL + off
	var tint: Variant = item.get("mirror", {}).get("tint")
	return {"e": e, "at": origin + Vector3(at.x, float(r[1]), at.y) / VOXELS, "right": Vector3(right.x, 0.0, right.y),
		"out": Vector3(out.x, 0.0, out.y), "size": Vector2(r[2], r[3]) / VOXELS, "round": item.get("mirror", {}).get("round", false),
		"tint": tint if tint is Color else Color.WHITE}


func _on_added(e: Dictionary) -> void:
	if not Placed.is_mirror(e):
		return
	mirrors[e.key] = glass_of(e, BarkHang.off_of(game.placed, e))
	set_process(true)


func _on_removed(e: Dictionary) -> void:
	mirrors.erase(e.key)
	_clock = 0.0


## Thing `e` hung on a trunk is drawn in another place now (Props.rehung): a mirror's glass goes with it, the figures
## in it are copied anew.
func renew(e: Dictionary) -> void:
	for key: Array in _seen.keys():
		if key[0] == e.cell:
			_seen[key].queue_free()
			_seen.erase(key)
	_on_removed(e)
	_on_added(e)


func _process(delta: float) -> void:
	if game == null or game.player == null:
		return
	_clock -= delta
	if _clock <= 0.0:
		_clock = LOOK_EVERY
		_look()
		if mirrors.is_empty() and _seen.is_empty():
			set_process(false)
			return
	var light := _light()
	for key: Array in _seen.keys():
		var figure = key[1]
		var m: MeshInstance3D = _seen[key]
		if not is_instance_valid(figure) or not mirrors.has(key[0]):
			m.queue_free()
			_seen.erase(key)
			continue
		_follow(m, mirrors[key[0]], figure, light)


## The figures in front of the mirrors near the view, nearest the glass first, MOST at most; copies made for
## those newly seen, dropped for those gone.
func _look() -> void:
	var want := []
	var view: Vector2 = game.view.cam_target if game.view != null else Vector2.ZERO
	var figures := [game.player]
	if game.others != null:
		for id in game.others.people:
			figures.append(game.others.people[id].figure)
	for cell: Vector3i in mirrors:
		var g: Dictionary = mirrors[cell]
		var mid: Vector3 = g.at + g.right * g.size.x * 0.5
		if PixelView.screen_plane(mid).distance_to(view) > NEAR_VIEW:
			continue
		for f in figures:
			if f == null or not is_instance_valid(f) or f.sprite == null or not f.sprite.is_visible_in_tree():
				continue
			var d: Vector3 = f.sprite.global_position - mid
			var ahead: float = d.dot(g.out)
			var aside: float = absf(d.dot(g.right))
			if ahead > 0.05 and ahead < REACH and aside < g.size.x * 0.5 + SIDE and absf(d.y) < 1.5:
				want.append([ahead, cell, f])
	want.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var keep := {}
	for one: Array in want.slice(0, MOST):
		keep[[one[1], one[2]]] = true
	for key: Array in _seen.keys():
		if not keep.has(key):
			_seen[key].queue_free()
			_seen.erase(key)
	for key: Array in keep:
		if not _seen.has(key):
			_seen[key] = _copy(mirrors[key[0]])


## A copy of a figure's sprite for the glass of mirror `g`.
func _copy(g: Dictionary) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = MirrorShader
	var tint: Color = g.tint
	mat.set_shader_parameter("glass_at", g.at)
	mat.set_shader_parameter("glass_right", g.right)
	mat.set_shader_parameter("glass_size", g.size)
	mat.set_shader_parameter("round", 1.0 if g.round else 0.0)
	mat.set_shader_parameter("glass_tint", Vector3(tint.r, tint.g, tint.b))
	# A polished metal shows the figure a little dimmer (dithered through) than glass.
	mat.set_shader_parameter("clear", 1.0 if tint.get_luminance() > 0.9 else 0.85)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = PixelView.LAYER_UNLIT
	add_child(m)
	# Its box: the glass's, sheared as it is drawn (the picture lies on it), back into the node's own.
	m.set_meta("box", AABB(g.at - Vector3.ONE * 0.1, Vector3.ZERO).expand(g.at + g.right * g.size.x
		+ Vector3(0.0, g.size.y, 0.0) + Vector3.ONE * 0.1))
	return m


## Copy `m` of `figure` on the glass of mirror `g`: its frame as the mirror shows it, where it is seen.
func _follow(m: MeshInstance3D, g: Dictionary, figure, light: float) -> void:
	var sprite: MeshInstance3D = figure.sprite
	m.visible = sprite.is_visible_in_tree()
	m.mesh = sprite.mesh
	var mat: ShaderMaterial = m.material_override
	var from: ShaderMaterial = sprite.material_override
	# (Asked for only once set: a null default is no default to get_meta, it errors.)
	if from != null and (not m.has_meta("from") or m.get_meta("from") != from):
		m.set_meta("from", from)
		mat.set_shader_parameter("sprite_texture", from.get_shader_parameter("sprite_texture"))
		WaterEffects._copy_looks(from, mat)
	elif from != null and from.get_meta("painted", 0) != mat.get_meta("painted", 0):
		WaterEffects._copy_looks(from, mat)
	var texture: Variant = from.get_shader_parameter("sprite_texture") if from != null else null
	if texture != null and (not mat.has_meta("texture") or mat.get_meta("texture") != texture):
		mat.set_meta("texture", texture)
		mat.set_shader_parameter("sprite_texture", texture)
	PixelView.give(mat, &"frame_uv", seen_frame(figure, g.out))
	PixelView.give(mat, &"light", light)
	var p: Vector3 = sprite.global_position
	var ahead: float = (p - g.at).dot(g.out)
	var at: Vector3 = p - g.out * ahead * (1.0 + DEPTH) - Vector3(0.0, DROP, 0.0)
	var view := Vector3(PixelView.up.x, PixelView.up.y, PixelView.slope)
	if at != m.position or m.get_meta("view", Vector3.ZERO) != view:
		m.set_meta("view", view)
		m.position = at
		m.scale = sprite.scale
		m.custom_aabb = m.transform.affine_inverse() * PixelView.sheared_box(m.get_meta("box"), 0.5)


## The frame of `figure`'s sheet a mirror whose glass looks out `out` (world, level) shows: seen from the glass the
## figure faces the way it faces turned back across it, and a mirror flips what it shows. On the screen (x right,
## y to the viewer) that is the way it faces mirrored across the glass, then across the screen's upright, the
## frame of that way flipped.
static func seen_frame(figure, out: Vector3) -> Vector4:
	var turn: float = SpriteSheet.COMPASS.find(figure.facing) / 8.0 * TAU
	var faces := PixelView.screen_dir(Vector2(-sin(turn), cos(turn)))
	var n := PixelView.screen_dir(Vector2(out.x, out.z)).normalized()
	var r := faces - 2.0 * faces.dot(n) * n
	var f: Vector4 = figure.sheet.frame_uv(SpriteSheet.direction_of(Vector2(-r.x, r.y)), figure.anim, figure.anim_time)
	return Vector4(f.x + f.z, f.y, -f.z, f.w)


func _light() -> float:
	var sky = game.sky
	return 1.0 if sky == null else clampf(maxf(sky.sky_light, sky.flash), 0.3, 1.0)
