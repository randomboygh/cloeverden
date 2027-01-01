extends RefCounted
## The fish that swim in the aquariums set down (an item with `tank`, backlog 2ад item 9; Placed.tap_tank keeps them as the
## record's `top`). A fish is the side view of its own species' picture (sprites/creatures/), each frame of its swimming
## stood up as a flat model of voxels, so it is of the size and the look it has in the river: it goes to and fro between the
## walls of the tank (`tank.room`), turns there edge on, beats its tail and drifts up and down, on whole voxels. A bubble
## rises now and then. All hang on the thing's node, so they go with it as the build mode carries and turns it. Where a fish
## is follows from the time alone (`swim`): nothing is kept, and an aquarium set down anew with one more goes on as it was.
## Owned by Props, which tells it of the things as they come and go.

const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const CreaturePictures := preload("res://src/client/common/creature_pictures.gd")
const Pictures := preload("res://src/shared/content/pictures.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const VoxelContour := preload("res://src/client/view/models/voxel_contour.gd")

## Fish farther than this from the player (world units) stand still: they are off the screen or a few pixels.
const NEAR := 24.0
## Voxels a second a fish swims, by its species' own speed, at least and at most.
const PACE := Vector2(2.2, 4.5)
const PACE_SHARE := 1.2
## The least way there and back, voxels: a long fish in a short tank still takes its time to turn.
const LEAST_WAY := 6.0
## Its pace swells and falls by this share, this fast (radians a second).
const LAZY := 0.45
const LAZY_SPEED := 0.4
## How near the end of its way (a share of it) a fish turning is seen edge on, and how much narrower it is then.
const TURNING := 0.05
const EDGE_ON := 0.55
## How far it drifts up and down, in voxels, and how fast (radians a second).
const DRIFT := 1.2
const DRIFT_SPEED := 0.5
## Frames of its tail a second.
const TAIL := 9.0
## The water over its colours: its dark outline is the water's own dark, the rest a little of it.
const DEEP := Color(0.12, 0.36, 0.46)
const OUTLINE := 0.12
const IN_WATER := Vector2(0.55, 0.08)
## A bubble: its colour, the seconds from one to the next and those it rises.
const BUBBLE := Color(0.86, 0.97, 0.98)
const BUBBLE_EVERY := 5.0
const BUBBLE_RISES := 2.2
## The box a fish is culled by, in voxels: wide, for the view's shear (as GardenDecor.PART_BOX).
const BOX := AABB(Vector3(-320.0, -320.0, -320.0), Vector3(640.0, 640.0, 640.0))

var game
## The aquariums set down, by cell: {e, node, fish: [{node, slot, wide, spec, kind, seed}], bubble (its node)}.
var _tanks := {}
## The meshes of a species' frames: "<kind>/<frame>/<edge on>" -> Mesh, made as they are first shown.
var _meshes := {}
var _bubble: Mesh = null
## The pictures of the species seen, by kind, and whether a frame was made in this frame of the game (one at most: _frame).
var _pictures := {}
var _made := false


func _init(g) -> void:
	game = g


## Aquarium `e`, drawn as `node`, was set down, or its fish changed.
func add(e: Dictionary, node: MeshInstance3D) -> void:
	_clear(e.key)
	var fish := []
	for slot in e.top.size():
		var kind := Fishing.fish_kind(e.top[slot]) if e.top[slot] != "" else ""
		if kind == "":
			continue
		var spec: Dictionary = AiRules.SPECIES[kind]
		var tex := CreaturePictures.picture(spec)
		if tex == null:
			continue
		var n := _hang(node)
		fish.append({"node": n, "slot": slot, "wide": tex.get_width() / maxi(1, int(spec.frames)), "spec": spec, "kind": kind,
			"seed": float(posmod(hash([e.key, slot, kind]), 1000)) / 1000.0})
	var bubble := _hang(node)
	if _bubble == null:
		var m := VoxelModel.new()
		m.set_voxel(Vector3i.ZERO, BUBBLE)
		_bubble = _mesh_of(m)
	bubble.mesh = _bubble
	_tanks[e.key] = {"e": e, "node": node, "fish": fish, "bubble": bubble}
	_show(_tanks[e.key], Time.get_ticks_msec() / 1000.0)


## The thing at `cell` was taken away (its node goes with what hangs on it).
func remove(cell: Vector3i) -> void:
	_tanks.erase(cell)


## Each frame: the fish of the aquariums near the player swim on.
func update() -> void:
	if _tanks.is_empty():
		return
	_made = false
	var now := Time.get_ticks_msec() / 1000.0
	for cell: Vector3i in _tanks.keys():
		var t: Dictionary = _tanks[cell]
		if not is_instance_valid(t.node):
			_tanks.erase(cell)
		elif game.player == null or t.node.position.distance_squared_to(game.player.position) < NEAR * NEAR:
			_show(t, now)


## Where the fish in place `slot` of aquarium `e` is seen now, in world units; the middle of its water for none.
func point(e: Dictionary, slot: int) -> Vector3:
	var t: Dictionary = _tanks.get(e.key, {})
	for f: Dictionary in t.get("fish", []):
		if f.slot == slot and is_instance_valid(f.node):
			return t.node.position + f.node.position / VoxelModel.RES
	var r: Array = Items.get_item(e.item).tank.room
	var side: float = Placed.size_of(e.item) * WorldData.CELL * VoxelModel.RES
	return Vector3(e.cell) * WorldData.CELL + _turned(Vector3(r[0] + r[1], r[2] + r[3], r[4] + r[5]) * 0.5, side, int(e.get("turn", 0))) / VoxelModel.RES


## Where a fish `wide` voxels long that swims at `pace` in room `room` (an item's `tank.room`) in place `slot` of `most` is
## at `now` seconds, `phase` (0..1) its own: [the middle of it in whole voxels, whether it swims back (to the left), whether
## it is seen edge on]. Each place has its own height and depth, so two that meet pass one before the other.
static func swim(room: Array, slot: int, most: int, wide: int, pace: float, phase: float, now: float) -> Array:
	var lo: float = room[0] + wide / 2.0
	var hi: float = room[1] + 1 - wide / 2.0
	if hi < lo:
		lo = (room[0] + room[1] + 1) / 2.0
		hi = lo
	var whole := maxf(hi - lo, LEAST_WAY) * 2.0 / pace
	var t := now + LAZY / LAZY_SPEED * sin(now * LAZY_SPEED + phase * TAU)
	var k := fposmod(t / whole + phase, 1.0)
	var back := k >= 0.5
	var u := 2.0 - k * 2.0 if back else k * 2.0
	u = smoothstep(0.0, 1.0, u)
	var share := 0.5 if most < 2 else float(slot) / (most - 1)
	var at := Vector3(roundf(lerpf(lo, hi, u)), roundf(lerpf(room[3], room[2], share) + DRIFT * sin(now * DRIFT_SPEED + phase * 40.0)),
		roundf(lerpf(room[4], room[5], share)))
	at.y = clampf(at.y, room[2], room[3])
	return [at, back, minf(fposmod(k, 0.5), 0.5 - fposmod(k, 0.5)) < TURNING * 0.5]


func _show(t: Dictionary, now: float) -> void:
	var item := Items.get_item(t.e.item)
	var room: Array = item.tank.room
	var side: float = Placed.size_of(t.e.item) * WorldData.CELL * VoxelModel.RES
	# (Held up in the build mode it is turned before the record is: Props._turn_model.)
	var turn := int(t.node.get_meta("turn", t.e.get("turn", 0)))
	for f: Dictionary in t.fish:
		var pace := clampf(float(f.spec.speed) * PACE_SHARE, PACE.x, PACE.y)
		var s := swim(room, f.slot, int(item.tank.holds), f.wide, pace, f.seed, now)
		var beats := maxi(1, CreaturePictures.walk_frames(f.spec))
		var mesh := _frame(f.kind, f.spec, 1 + int(now * TAIL + f.seed * beats) % beats, s[2])
		if mesh != null:
			f.node.mesh = mesh
		# (Turned right about its own edge it is a voxel farther back.)
		f.node.position = _turned(s[0] + (Vector3(0.0, 0.0, 1.0) if s[1] else Vector3.ZERO), side, turn)
		f.node.rotation.y = -turn * PI / 2.0 + (PI if s[1] else 0.0)
	var k := fposmod(now + float(posmod(hash(t.e.key), 100)) / 20.0, BUBBLE_EVERY) / BUBBLE_RISES
	t.bubble.visible = k < 1.0
	if k < 1.0:
		var at := Vector3(roundf(lerpf(room[0], room[1], 0.3)) + int(k * 9.0) % 2, roundf(lerpf(room[2] - 2, room[3] + 2, k)), room[4])
		t.bubble.position = _turned(at + Vector3(0.5, 0.0, 0.5), side, turn)


## The mesh of frame `n` of species `kind`'s side view, its middle at the origin, its head to the east; `edge_on` narrower. Made as it
## is first shown, one a frame of the game: null for one whose turn has not come (the fish keeps the frame it has).
func _frame(kind: String, spec: Dictionary, n: int, edge_on: bool) -> Mesh:
	var key := "%s/%d/%s" % [kind, n, edge_on]
	if not _meshes.has(key):
		if _made:
			return null
		_made = true
		if not _pictures.has(kind):
			var img := Pictures.image_of(CreaturePictures.picture(spec))
			if img != null and img.is_compressed():
				img.decompress()
			_pictures[kind] = img
		_meshes[key] = _mesh_of(model_of(_pictures[kind], spec, n, edge_on))
	return _meshes[key]


## Frame `n` of the side view in species `spec`'s picture `img` as a flat model a voxel thick.
static func model_of(img: Image, spec: Dictionary, n: int, edge_on: bool):
	var m := VoxelModel.new()
	if img == null:
		return m
	var w := img.get_width() / maxi(1, int(spec.frames))
	var h := img.get_height() / CreaturePictures.rows_of(spec)
	# The middle of its body in its first frame, the same for all: its tail beats, it does not hop.
	var body := img.get_region(Rect2i(0, 0, w, h)).get_used_rect()
	var mid := body.position.y + body.size.y / 2
	var wide := roundi(w * EDGE_ON) if edge_on else w
	for y in h:
		for x in wide:
			var c := img.get_pixel(mini(n, int(spec.frames) - 1) * w + mini(w - 1, int((x + 0.5) * w / wide)), y)
			if c.a < 0.5:
				continue
			c = c.lerp(DEEP, IN_WATER.x if c.get_luminance() < OUTLINE else IN_WATER.y)
			c.a = 1.0
			m.set_voxel(Vector3i(x - wide / 2, mid - y, 0), c)
	return m


## (Its picture has its outline: no contour of the things' is laid round it.)
static func _mesh_of(m) -> Mesh:
	m.marks = ChunkMesher.ROOM_VOXEL
	return m.build_merged_mesh(false, VoxelContour.NONE)


func _hang(node: MeshInstance3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.material_override = game.world_mat
	n.layers = PixelView.LAYER_THINGS
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta("own_box", true)
	n.custom_aabb = BOX
	node.add_child(n)
	return n


func _clear(cell: Vector3i) -> void:
	var t: Dictionary = _tanks.get(cell, {})
	_tanks.erase(cell)
	if t.is_empty():
		return
	for n in t.fish.map(func(f: Dictionary) -> Variant: return f.node) + [t.bubble]:
		if is_instance_valid(n):
			n.queue_free()


## Point `at` in the voxels of a thing `side` of them wide, turned `turn` quarters with its model (Placed.turn_voxels).
static func _turned(at: Vector3, side: float, turn: int) -> Vector3:
	for i in posmod(turn, 4):
		at = Vector3(side - at.z, at.y, at.x)
	return at
