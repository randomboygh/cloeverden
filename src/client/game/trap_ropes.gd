extends RefCounted
## The ropes of the big snares that hold a beast (Placed.big_traps, Wildlife's `held`): from the top of the sprung stem
## (Placed.rope_from) to the beast's leg, sagging the more the nearer it stands, taut when it tugs. Which beast is in one is not
## told apart: it is the caught one within the rope's reach. Lines of the world's pixels, as the fishing line's. Owned by Props;
## without a sprung snare in sight a step is a look at a short list.

const Placed := preload("res://src/shared/game/placed/placed.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const LineShader := preload("res://shaders/fishing_line.gdshader")
const FishingLine := preload("res://src/client/view/models/fishing_line.gd")

const ROPE := Color(0.79, 0.65, 0.43, 1.0)
const SHADE := Color(0.42, 0.31, 0.2, 1.0)
## The states a caught beast may be in.
const CAUGHT := ["held", "windup", "bite"]
## How far (world units) from the stem a beast is held at most, how high up its leg the noose is, how far the rope sags with the
## beast at the stem, and the pieces it is drawn in.
const REACH := 1.8
const LEG := 0.12
const SAG := 0.3
const PIECES := 8

var game
## The snares with a rope drawn, by cell: {node, lines, beast, laid (what it was last laid by)}.
var _ropes := {}


func _init(g) -> void:
	game = g


## Each frame: lays the rope of every sprung snare with a beast in it, takes away the others.
func update() -> void:
	if game.placed == null:
		return
	var traps: Array = game.placed.big_traps
	if traps.is_empty() and _ropes.is_empty():
		return
	var held := {}
	for e: Dictionary in traps:
		if not e.sprung or Placed.is_pit(e):
			continue
		var from := Placed.rope_from(e)
		var beast = _ropes[e.cell].beast if _ropes.has(e.cell) else null
		if beast == null or beast.gone or not _caught(beast, from):
			beast = _beast_at(from)
		if beast == null:
			continue
		held[e.cell] = true
		if not _ropes.has(e.cell):
			_ropes[e.cell] = _made()
		_ropes[e.cell].beast = beast
		_lay(_ropes[e.cell], from, beast)
	for cell: Vector3i in _ropes.keys():
		if not held.has(cell):
			_ropes[cell].node.queue_free()
			_ropes.erase(cell)


static func _caught(a, from: Vector3) -> bool:
	return a.state in CAUGHT and Vector2(a.pos.x - from.x, a.pos.z - from.z).length() < REACH


func _beast_at(from: Vector3):
	if game.wildlife == null:
		return null
	for a in game.wildlife.animals:
		if not a.gone and _caught(a, from):
			return a
	return null


func _made() -> Dictionary:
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
	return {"node": node, "lines": lines, "beast": null, "laid": []}


## Lays rope `r` from the stem's top `from` to the leg of `beast`: two pixels thick, the lower one darker.
func _lay(r: Dictionary, from: Vector3, beast) -> void:
	var sky = game.sky
	var light := 1.0 if sky == null else clampf(maxf(sky.sky_light, sky.flash), 0.0, 1.0)
	PixelView.give(r.node.material_override, &"sky", FishingLine.NIGHT.lerp(Vector3.ONE, light))
	var to: Vector3 = beast.pos + Vector3(0.0, LEG, 0.0)
	var by := [from, to, PixelView.right, PixelView.slope]
	if by == r.laid:
		return
	r.laid = by
	var px := 1.0 / PixelView.PIXELS_PER_UNIT
	var under := Vector3(0.0, -px / maxf(PixelView.slope, 0.2), 0.0)
	var off := Vector2(to.x - from.x, to.z - from.z).length()
	var sag := SAG * clampf(1.0 - off / REACH, 0.0, 1.0)
	var lines: ImmediateMesh = r.lines
	lines.clear_surfaces()
	lines.surface_begin(Mesh.PRIMITIVE_LINES)
	for part: Array in [[SHADE, under], [ROPE, Vector3.ZERO]]:
		var last := from
		for i in range(1, PIECES + 1):
			var k := float(i) / PIECES
			var next := from.lerp(to, k) - Vector3(0.0, sag * 4.0 * k * (1.0 - k), 0.0)
			lines.surface_set_color(part[0])
			lines.surface_add_vertex(last + part[1])
			lines.surface_set_color(part[0])
			lines.surface_add_vertex(next + part[1])
			last = next
	lines.surface_end()
