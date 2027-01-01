extends Node3D
## The rafts and boats on the water (Vessels on the server, told by Protocol.VESSELS,
## VESSEL, VESSEL_GONE): each its item's voxel model on the water, turned the way it last
## went, sliding to where the server last put it. The one the player sits in is drawn at
## the player's own body (its rower's place, or before the one carried, see
## ActionsBoat.seat_at), so it never lags behind them. One going leaves waves spreading
## in a wedge from its bow (water.gdshader `boat_wake`, WaterEffects.boat_wakes) along
## the way it went. A vessel of `oars` 2 has two at its
## oarlocks, swung in time with its rower's strokes (the `row` animation, see stroke), as fast as it goes (ROW_PERIOD)
## while it goes; one of `oars` 1 (a raft) is paddled with one short oar the rower holds
## (drawn in the figure's `paddle` frames, see paddle_stroke), its blade splashing on one
## side and then the other, each blade going in with rings and a few drops
## (WaterEffects.splash). `game` is the Main node.

const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const Items := preload("res://src/shared/content/items.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const ActionsBoat := preload("res://src/shared/game/hands/actions_boat.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const WaterEffects := preload("res://src/client/view/effects/water_effects.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const Vessels := preload("res://src/shared/game/placed/vessels.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const HullShade := preload("res://src/client/view/light/hull_shade.gd")

const CELL := WorldData.CELL
## The model of a vessel sits this far under the feet of those in it (world units): its
## lowest layer of voxels in the water.
const SINK := 1.0 / 16.0
## How fast a vessel drawn slides to where the server put it (a share a second).
const SLIDE := 12.0
## How much larger than the sheared box of a model its cull box is (world units).
const FIT_MARGIN := 0.25
## How high the copy of a vessel's keel that casts the shadow under it is (voxels of its model from the keel,
## _casters): under its floor's top, a half voxel over the water.
const KEEL_HIGH := 1.5
## How far past the lowest face it may shade (voxels along the light's height) the copy of the whole model that casts
## the vessel's long shadow is moved away from the light (_casters, _shade).
const CAST_CLEAR := 0.5
## How many faces of a vessel's model a frame looks at for its shadows on itself (HullShade.shaded): a boat's ~1,000
## in ~7 frames, at a few tenths of a millisecond a frame on a PC.
const SHADE_FACES := 160
## How long one stroke of the oars takes, in seconds, while the vessel goes at its own
## pace (its item's `vessel` times Body.SPEED): the rower's `row` animation and the oars
## go by the same clock, the vessel's `phase`, which runs as fast as the vessel really
## goes (a tail wind, the swimming skill and a load quicken or slow the strokes), as the
## walk goes as fast as the body (Player.gait).
const ROW_PERIOD := 1.0
## Where a vessel's cargo is seen when it carries anything: this share of the way from its
## middle to its bow (its model's length), before the rower; a sack (VoxelProps.sack) in a
## vessel at least CARGO_SACK_WIDE voxels wide, a small bundle in a narrower one (a raft).
const CARGO_AHEAD := 0.6
const CARGO_SACK_WIDE := 14
## Seconds the strokes' pace takes to follow the speed the vessel really goes at; the
## slowest and fastest it strokes, shares of ROW_PERIOD's pace (a vessel held against
## the wind still rows slowly; a jump of its position does not spin the oars).
const STROKE_EASE := 0.25
const STROKE_LEAST := 0.4
const STROKE_MOST := 2.0
## How far the oars swing forward and back from across, and how far their blades dip
## pulling and stay up coming back (radians), and lie on the water at rest.
const OAR_SWEEP := 0.55
const OAR_DIP := 0.42
const OAR_LIFT := 0.12
const OAR_REST := 0.3
## How fast a vessel goes to be seen rowed (world units a second), and how near its middle
## a body sits to be its rower (world units).
const GOING := 0.25
const AT_OARS := 0.3
## How far before its middle a vessel's bow is (cells), where its wake starts; a point
## of the wake's way is left every WAKE_STEP world units the bow goes, at most
## WaterEffects.WAKE_POINTS, each fading out over WAKE_LIFE seconds; how strong the
## wake at the bow is goes up and down with the vessel's going over WAKE_EASE seconds.
const BOW := 0.9
const WAKE_STEP := 0.8
const WAKE_LIFE := 5.0
const WAKE_EASE := 0.6
## A bow farther than this from the wake's last point (world units) jumped there: its old way is dropped.
const WAKE_JUMP := 2.0
## Where along an oar its blade splashes (voxels from the oarlock), and how loud the
## oars plash (Sound.play).
const OAR_BLADE := 12.0
const OAR_PLASH := 0.35
## Where one oar paddled splashes: this far to the side of the vessel's middle and ahead
## of it (cells).
const PADDLE_SIDE := 0.7
const PADDLE_AHEAD := 0.2
## The hulls farther than this from the player (world units) are left out of `keels`.
const KEELS_NEAR := 40.0

## A wave that rocks a vessel (rock): how far over at the most (radians), for how long, one swing of it, and how fast it goes (units a second).
const ROCK_TILT := 0.24
const ROCKS := 7.0
const ROCK_PERIOD := 1.9
const WAVE_PACE := 14.0

var game
## By vessel id: {"node": MeshInstance3D, "item", "at", "turn", "by"} as last told, and "store":
## what the bag window shows of its cargo (as a chest's entry: {"item", "items" (an
## Inventory of its `cargo` slots, filled by take_cargo; null for none), "cell" (how a
## request names it: the id as a String, Protocol.BAG_PUT), "vessel": id}).
var vessels := {}
## The HullShade of each item's model (its mesh, its shadows on itself) by item.
var _hulls := {}
## bench_high by item and seat.
static var _benches := {}
## The voxels of a drop's model (VoxelProps.drop) a cell long.
const DROP_VOXELS := 16
var _oar_mesh: Mesh
## Whether a wake was sent last (so the last one is cleared once).
var _wakes_sent := false


## `g` is the Main node (null in a unit test that gives only what it reads).
func _init(g = null) -> void:
	game = g


## Where the stroke of the oars is at `phase` (strokes rowed, a vessel's `phase`), 0 to 1:
## caught forward at 0, pulled through the water to 0.5, carried forward over it to 1
## (the `row` frames, drawn in tools/art/player_row_art.gd: the catch, pushed, the
## blades lifted, back).
static func stroke(phase: float) -> float:
	return fmod(phase, 1.0)


## Where the strokes of one oar paddled are at `phase`, 0 to 1: the first half a stroke
## on the rower's right side, the second on the left (the `paddle` frames,
## tools/art/player_paddle_art.gd), each as long as a stroke of a pair of oars.
static func paddle_stroke(phase: float) -> float:
	return fmod(phase, 2.0) / 2.0


## The strokes rowed by the vessel whose rower sits at `at` (world units), its `phase`;
## 0 when none is there.
func phase_at(at: Vector3) -> float:
	for id in vessels:
		var p: Vector3 = vessels[id].node.position
		if Vector2(p.x - at.x, p.z - at.z).length() < AT_OARS * CELL:
			return vessels[id].phase
	return 0.0


## The strokes rowed by vessel `id`, its `phase`; 0 for none.
func phase_of(id: int) -> float:
	return vessels[id].phase if vessels.has(id) else 0.0


## How fast the strokes of vessel `one` go on, a share of ROW_PERIOD's pace: as fast as
## the vessel `item` goes, `speed` cells a second, against its own pace, smoothed over
## STROKE_EASE; setting off, they start at once at that pace.
static func stroke_pace(one: Dictionary, item: String, speed: float, rowed: bool, delta: float) -> float:
	var own := Body.SPEED * float(Items.get_item(item).get("vessel", {}).get("speed", 0.0)) if Items.has(item) else 0.0
	var want := clampf(speed / own, STROKE_LEAST, STROKE_MOST) if own > 0.0 else 1.0
	if not one.rowed:
		one.pace = want
	one.pace = lerpf(one.pace, want, 1.0 - exp(-delta / STROKE_EASE))
	one.rowed = rowed
	return one.pace


## How a vessel of item `item` is rowed (its `oars`): 2 a pair at its oarlocks, 1 one oar
## paddled, 0 none.
static func oars_of(item: String) -> int:
	return int(Items.get_item(item).get("vessel", {}).get("oars", 0)) if item != "" and Items.has(item) else 0


## Whether a body at `at` (world units) sits at the oars of a vessel: at its middle.
func rower_at(at: Vector3) -> bool:
	for id in vessels:
		var p: Vector3 = vessels[id].node.position
		if Vector2(p.x - at.x, p.z - at.z).length() < AT_OARS * CELL:
			return true
	return false


## Takes the whole list (on joining): [[id, item, position, turn]…].
func take_all(list: Array) -> void:
	for id in vessels.keys():
		take_gone(id)
	for r in list:
		if r is Array:
			take(r)


## Takes one vessel launched, moved or rowed by another: [id, item, position, turn, whose] (Vessels.record).
func take(r: Array) -> void:
	if r.size() != 5 or not r[0] is int or not r[1] is String or not r[2] is Vector3 or not (r[3] is float or r[3] is int) or not r[4] is int:
		return
	var one: Dictionary = vessels.get(r[0], {})
	if one.is_empty():
		var hull = _hull(r[1])
		var node := MeshInstance3D.new()
		node.mesh = hull.mesh
		node.material_override = game.low_mat
		node.scale = Vector3.ONE / 16.0
		node.position = PixelView.snap(r[2] - Vector3(0.0, SINK, 0.0))
		node.rotation.y = float(r[3])
		node.layers = PixelView.LAYER_MOVING
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var casters := _casters(node, hull.mesh)
		add_child(node)
		var trail: Array[Vector4] = []
		one = {"node": node, "oars": _oars(node, r[1]), "stroke": 0.0, "phase": 0.0, "pace": 1.0, "rowed": false,
			"paddle": oars_of(r[1]) == 1,
			"trail": trail, "going": 0.0, "pos": r[2] - Vector3(0.0, SINK, 0.0),
			"hull": hull, "keel": casters[0], "cast": casters[1], "shade": -2, "faces": PackedInt32Array()}
		_shade(one, node)
		_fit(one)
		var n := Vessels.cargo_of(r[1])
		one.store = {"item": r[1], "items": Inventory.new(n) if n > 0 else null, "cell": str(r[0]), "vessel": r[0]}
		vessels[r[0]] = one
		set_process(true)
	one.item = r[1]
	one.at = r[2]
	one.turn = float(r[3])
	one.by = r[4]


## Takes what a vessel carries: [id, Inventory.to_dict()] (Protocol.VESSEL_CARGO).
func take_cargo(r: Array) -> void:
	if r.size() != 2 or not r[0] is int or not r[1] is Dictionary or not vessels.has(r[0]):
		return
	var one: Dictionary = vessels[r[0]]
	var inv = one.store.items
	if inv != null:
		inv.from_dict(r[1])
		_show_cargo(one)


## The cargo's meshes: a sack (true) and a bundle (false).
var _cargo_meshes := {}


func _cargo_mesh(wide: bool) -> Mesh:
	if not _cargo_meshes.has(wide):
		_cargo_meshes[wide] = (VoxelProps.sack() if wide else VoxelProps.bundle()).build_mesh()
	return _cargo_meshes[wide]


## The contour switched on or off (VoxelContour.on): the vessels, their oars and cargo take meshes with it or without.
func recontour() -> void:
	_hulls = {}
	_cargo_meshes = {}
	_oar_mesh = null
	for one: Dictionary in vessels.values():
		one.hull = _hull(one.item)
		one.erase("working")
		one.shade = -2
		one.faces = PackedInt32Array()
		one.node.mesh = one.hull.mesh
		_shade(one, one.node)
		for pivot: Node3D in one.oars:
			(pivot.get_child(0) as MeshInstance3D).mesh = _oar_shape()
		if one.has("sack"):
			one.sack.mesh = _cargo_mesh(one.sack.get_meta("wide"))


## A sack (a bundle on a narrow vessel) lies in vessel `one` toward its bow while it carries
## anything (CARGO_AHEAD), on its floor there (the top of its model's middle column at that row).
func _show_cargo(one: Dictionary) -> void:
	var laden: bool = one.store.items != null and not one.store.items.is_empty()
	var sack: MeshInstance3D = one.get("sack")
	if not laden:
		if sack != null:
			sack.visible = false
		return
	if sack == null:
		var box: AABB = one.node.mesh.get_aabb()
		var wide := box.size.x >= CARGO_SACK_WIDE
		var model = VoxelProps.drop(Items.get_item(one.item)) if Items.has(one.item) else null
		var row := floori(box.end.z * CARGO_AHEAD)
		var floor_y := 0
		if model != null:
			for p: Vector3i in model.voxels:
				if p.z == row and p.x >= -1 and p.x <= 0:
					floor_y = maxi(floor_y, p.y + 1)
		sack = MeshInstance3D.new()
		sack.mesh = _cargo_mesh(wide)
		sack.set_meta("wide", wide)
		sack.material_override = game.low_mat
		sack.layers = PixelView.LAYER_MOVING
		# Its shadow on the floor would flicker as the hull's did (HullShade): none.
		sack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sack.position = Vector3(0.0, floor_y, row)
		one.node.add_child(sack)
		one.sack = sack
		_fit(one)
	sack.visible = true


## The cargo of vessel `id` as the bag window shows it (its "store"), {} for none.
func store_of(id: int) -> Dictionary:
	var one: Dictionary = vessels.get(id, {})
	return one.store if not one.is_empty() and one.store.items != null else {}


## What draws vessel `id`: [its MeshInstance3D, the VoxelModel, how many of its lowest rows are in the water]; [] for none.
func model_drawn(id: int) -> Array:
	var one: Dictionary = vessels.get(id, {})
	return [one.node, one.hull.model, one.hull.sunk] if not one.is_empty() else []


## True when vessel `id` carries something (as last told).
func laden(id: int) -> bool:
	var e := store_of(id)
	return not e.is_empty() and not e.items.is_empty()


## The cargoes ("store" entries) of the vessels within `reach` world units of `at` (to the
## edge of the hull, Vessels.far_to), and the one sat in (`sat`, 0 for none), each with
## its distance: [[distance, entry]…].
func stores_near(at: Vector3, reach: float, sat: int) -> Array:
	var out := []
	for id: int in vessels:
		var e := store_of(id)
		if e.is_empty():
			continue
		var one: Dictionary = vessels[id]
		var d := Vessels.far_to({"item": one.item, "at": one.at, "turn": one.turn}, at)
		if id == sat or d <= reach and absf(one.at.y - at.y) < 2.0:
			out.append([0.0 if id == sat else d, e])
	return out


## The hulls drawn by the player, for `covers`: [middle, the way the bow points, how far the keel goes to each side of the
## middle, half the width round it] (world x and z).
func keels() -> Array:
	var out := []
	var by: Vector3 = game.player.position
	for one: Dictionary in vessels.values():
		var p: Vector3 = one.node.position
		if absf(p.x - by.x) < KEELS_NEAR and absf(p.z - by.z) < KEELS_NEAR:
			var hull: Vector3 = Vessels.hull_of(one.item) * CELL
			var turn: float = one.node.rotation.y
			out.append([Vector2(p.x, p.z), Vector2(sin(turn), cos(turn)), maxf(0.0, hull.y - hull.x), hull.x])
	return out


## Whether what is drawn at `at`, standing `tall` up the screen from there, comes within `past` of one of the hulls `by`
## (keels; world units).
static func covers(by: Array, at: Vector3, past: float, tall := 0.0) -> bool:
	for k: Array in by:
		var d: Vector2 = Vector2(at.x, at.z) - k[0]
		if absf(d.x) + absf(d.y) > (k[2] + k[3] + past + tall) * 1.5:
			continue
		for i in 3:
			var p: Vector2 = d + PixelView.up * (tall * i / 2.0)
			if (p - k[1] * clampf(p.dot(k[1]), -k[2], k[2])).length() < k[3] + past:
				return true
	return false


func take_gone(id: int) -> void:
	var one: Dictionary = vessels.get(id, {})
	if one.is_empty():
		return
	vessels.erase(id)
	one.node.queue_free()


## How far over the feet (the water's surface, Body.DECK) one on seat `seat` of a vessel of
## `item` sits, in cells: on the top of its model there (a boat's bench, a raft's deck), the
## model sunk by SINK. Read once an item and seat.
static func bench_high(item: String, seat: int) -> float:
	var key := "%s|%d" % [item, seat]
	if _benches.has(key):
		return _benches[key]
	var model = VoxelProps.drop(Items.get_item(item)) if Items.has(item) else null
	var high := 0.0
	if model != null:
		# The voxels are a sixteenth of a cell (a drop's model); the seat's row along it.
		var row := floori((0.0 if seat == 0 else -ActionsBoat.BACK_SEAT) * DROP_VOXELS)
		var top := 0
		for p: Vector3i in model.voxels:
			if p.z == row and p.x >= -1 and p.x <= 0:
				top = maxi(top, p.y + 1)
		high = maxf(0.0, top / float(DROP_VOXELS) - SINK / CELL)
	_benches[key] = high
	return high


## The HullShade of `item`'s model (a bundle for an item without one): its mesh and its shadows on itself.
func _hull(item: String):
	if not _hulls.has(item):
		var model = VoxelProps.drop(Items.get_item(item)) if Items.has(item) else null
		_hulls[item] = HullShade.new(model if model != null else VoxelProps.bundle(), SINK * PixelView.PIXELS_PER_UNIT)
	return _hulls[item]


func _process(delta: float) -> void:
	if vessels.is_empty():
		if not _wakes_sent:
			# Asleep until a vessel is launched (take).
			set_process(false)
			return
		_send_wakes([])
		return
	var mine: int = game.character.vessel
	for id in vessels:
		var one: Dictionary = vessels[id]
		var node: MeshInstance3D = one.node
		var at: Vector3 = one.at
		var turn: float = one.turn
		if id == mine and mine != 0:
			# The player's own: under them (before them when carried), turned their way.
			var p: Vector3 = game.player.position
			if game.character.seat == 0:
				at = p
				one.turn = game.player.heading()
				turn = one.turn
			else:
				at = p + Vector3(sin(turn), 0.0, cos(turn)) * ActionsBoat.BACK_SEAT * CELL
		var k := minf(1.0, SLIDE * delta) if id != mine else 1.0
		var was: Vector3 = one.pos
		one.pos = was.lerp(at - Vector3(0.0, SINK, 0.0), k)
		# Drawn on the world's pixel grid, as the figure in it is (Player.place_sprite): at a fraction of a pixel
		# its voxels fell on the screen's pixels each frame anew, the hull jerking against its rower and its
		# planks' dark lines flickering.
		node.position = PixelView.snap(one.pos)
		one.lies = lerp_angle(one.get("lies", node.rotation.y), turn, k)
		node.rotation = Vector3(0.0, one.lies, 0.0)
		if one.has("rock"):
			# (In the world's axes: the turn comes first.)
			var tilt := rocked(one, delta)
			node.basis = Basis(Vector3.RIGHT, tilt.x) * Basis(Vector3.BACK, tilt.y) * Basis(Vector3.UP, one.lies) * Basis.from_scale(node.scale)
		_shade(one, node)
		var going: bool = (one.pos - was).length() > GOING * delta
		if id == mine:
			going = game.player.glide_speed() > GOING
		_trail(one, node, going, delta)
		if not one.oars.is_empty() or one.paddle:
			var rowed := going
			if id == mine:
				# The player rows while pushing the stick, not while it coasts on.
				rowed = game.character.seat == 0 and game.player.steering()
			if rowed:
				var speed := Vector2(one.pos.x - was.x, one.pos.z - was.z).length() / CELL / maxf(delta, 0.001)
				one.phase += delta * stroke_pace(one, one.item, speed, rowed, delta) / ROW_PERIOD
			else:
				one.rowed = false
			if one.paddle:
				# A stroke a side: the blade goes in at each half's start.
				var h := fmod(paddle_stroke(one.phase) * 2.0, 1.0)
				if rowed and h < one.stroke:
					_dip_paddle(node, paddle_stroke(one.phase) < 0.5)
				one.stroke = h
			else:
				_swing(one.oars, rowed, one.phase)
				var t := stroke(one.phase)
				if rowed and t < one.stroke:
					_dip(one, node)
				one.stroke = t
		# Last: the oars are where this frame shows them.
		_fit(one)
	_wakes()


## A wave from `at` rocks the vessels within `reach` (world units), the more the nearer; `power` 1 throws one beside it well over.
func rock(at: Vector3, reach: float, power: float) -> void:
	for one: Dictionary in vessels.values():
		var off := Vector2(one.pos.x - at.x, one.pos.z - at.z)
		if off.length() < reach:
			# It comes to the farther ones later.
			one.rock = {"way": off.normalized().rotated(0.4), "power": power * sqrt(1.0 - off.length() / reach), "t": -off.length() / WAVE_PACE}


## How vessel `one` lies on such a wave `delta` seconds on: its tilt about x and about z (radians), dying away.
static func rocked(one: Dictionary, delta: float) -> Vector2:
	if not one.has("rock"):
		return Vector2.ZERO
	var r: Dictionary = one.rock
	r.t += delta
	if r.t <= 0.0:
		return Vector2.ZERO
	if r.t > ROCKS:
		one.erase("rock")
		return Vector2.ZERO
	var tilt: float = ROCK_TILT * r.power * sin(r.t * TAU / ROCK_PERIOD) * minf(r.t * 3.0, 1.0) * pow(1.0 - r.t / ROCKS, 1.5)
	return Vector2(r.way.y, -r.way.x) * tilt


## The wakes of the WaterEffects.BOAT_WAKES vessels nearest the player that leave one.
func _wakes() -> void:
	var near := []
	var p: Vector3 = game.player.position
	for id in vessels:
		var trail: Array[Vector4] = vessels[id].trail
		if not trail.is_empty():
			near.append([Vector2(trail[0].x - p.x, trail[0].y - p.z).length(), trail])
	if near.is_empty() and not _wakes_sent:
		return
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var list := []
	for n: Array in near.slice(0, WaterEffects.BOAT_WAKES):
		list.append(n[1])
	_send_wakes(list)


## Steps the way the bow of vessel `one` (drawn by `node`) went for its wake: the points
## fade, a new one is left every WAKE_STEP, the first is where the bow is now (x, z
## along the ground, how strong the wake there is, 0..1, the water's height).
func _trail(one: Dictionary, node: MeshInstance3D, going: bool, delta: float) -> void:
	one.going = move_toward(one.going, 1.0 if going else 0.0, delta / WAKE_EASE)
	var trail: Array[Vector4] = one.trail
	for i in range(trail.size() - 1, 0, -1):
		var p := trail[i]
		p.z -= delta / WAKE_LIFE
		if p.z <= 0.0:
			trail.remove_at(i)
		else:
			trail[i] = p
	var turn := node.rotation.y
	var bow := node.position + Vector3(sin(turn), 0.0, cos(turn)) * BOW * CELL
	var head := Vector4(bow.x, bow.z, one.going, node.position.y + SINK)
	# A vessel put somewhere else at once (launched, carried, a teleport) starts a new way:
	# joined to the old one it drew a long straight arm across the water.
	if trail.size() > 1 and Vector2(trail[1].x, trail[1].y).distance_to(Vector2(head.x, head.y)) > WAKE_JUMP:
		trail.clear()
	if trail.is_empty():
		if one.going <= 0.0:
			return
		trail.append(head)
	trail[0] = head
	if trail.size() == 1 or Vector2(trail[1].x, trail[1].y).distance_to(Vector2(head.x, head.y)) >= WAKE_STEP:
		if one.going > 0.0:
			trail.insert(1, head)
			if trail.size() > WaterEffects.WAKE_POINTS:
				trail.resize(WaterEffects.WAKE_POINTS)
	if one.going <= 0.0 and trail.size() == 1:
		trail.clear()


## Sends the wakes of the vessels going nearest the player (WaterEffects.boat_wakes).
func _send_wakes(list: Array) -> void:
	_wakes_sent = not list.is_empty()
	game.effects.boat_wakes(list)


## The blades of vessel `one`'s oars catch the water (each stroke): a splash at each
## and the plash of them, heard near.
func _dip(one: Dictionary, node: MeshInstance3D) -> void:
	for pivot: Node3D in one.oars:
		var blade: Vector3 = pivot.global_transform * Vector3(OAR_BLADE, 0.0, 0.0)
		game.effects.splash(blade, WaterEffects.DROPS)
	game.sound.play("swim", node.position, OAR_PLASH)


## The blade of one oar paddled from vessel `node` goes in (each stroke): a splash at its
## rower's right side (`right`) or left, a little ahead, and the plash of it. The figure
## faces the way the vessel points; drawn turned to the west the paddling is the east's
## mirrored, so its first stroke is on the left there.
func _dip_paddle(node: MeshInstance3D, right: bool) -> void:
	var turn := node.rotation.y
	var ahead := Vector3(sin(turn), 0.0, cos(turn))
	# Facing south (turn 0) the right hand is to the west.
	var side := Vector3(-cos(turn), 0.0, sin(turn))
	if _drawn_west(turn):
		right = not right
	var at := node.position + Vector3(0.0, 2.0 * SINK, 0.0) + (side if right else -side) * PADDLE_SIDE * CELL \
		+ ahead * PADDLE_AHEAD * CELL
	game.effects.splash(at, WaterEffects.DROPS)
	game.sound.play("swim", node.position, OAR_PLASH)


## Whether a figure facing world way `turn` (radians, 0 south) is drawn as one of the
## west directions, the east ones mirrored (Player.drawn_facing).
static func _drawn_west(turn: float) -> bool:
	var way := Vector2(sin(turn), cos(turn))
	if PixelView.up != Vector2(0.0, -1.0):
		way = PixelView.screen_dir(way)
	return SpriteSheet.direction_of(way) in ["sw", "w", "nw"]


func _oar_shape() -> Mesh:
	if _oar_mesh == null:
		_oar_mesh = _oar().build_mesh()
	return _oar_mesh


## The two oars of a vessel of `item` of `oars` 2, at its oarlocks (the ends of its
## widest row, a voxel under its top, a voxel and a half before its middle), children of
## its `node`: [right pivot, left pivot], or [] for a vessel without.
func _oars(node: MeshInstance3D, item: String) -> Array:
	if oars_of(item) != 2:
		return []
	var box := node.mesh.get_aabb()
	var out := []
	for side in 2:
		var pivot := Node3D.new()
		pivot.position = Vector3(box.end.x - 0.5 if side == 0 else box.position.x + 0.5, box.end.y - 0.5, box.get_center().z + 1.5)
		var oar := MeshInstance3D.new()
		oar.mesh = _oar_shape()
		oar.material_override = game.low_mat
		oar.layers = PixelView.LAYER_MOVING
		oar.position = -Vector3(0.5, 0.5, 0.5)
		pivot.add_child(oar)
		node.add_child(pivot)
		out.append(pivot)
	_swing(out, false, 0.0)
	return out


## Swings the oars to where the stroke is now (stroke) while the vessel is rowed, else lets
## them lie across on the water.
func _swing(oars: Array, going: bool, phase: float) -> void:
	var yaw := 0.0
	var dip := OAR_REST
	if going:
		# Caught forward, pulled back through the water, then carried forward over it.
		var t := stroke(phase)
		yaw = OAR_SWEEP * (4.0 * t - 1.0) if t < 0.5 else OAR_SWEEP * (3.0 - 4.0 * t)
		dip = OAR_DIP if t < 0.5 else OAR_LIFT
	for side in oars.size():
		var w := yaw if side == 0 else PI - yaw
		oars[side].basis = Basis.from_euler(Vector3(0.0, w, -dip))


## An oar along +x from its oarlock (the voxel at the origin): the handle inside, the
## shaft out over the water and the blade at its end. The handle has no grip of its own:
## the rower's fists are drawn at its end, over it (the `row` frames).
static func _oar() -> VoxelModel:
	var m := VoxelModel.new()
	var wood := Color(0.66, 0.5, 0.31)
	var blade := Color(0.56, 0.41, 0.24)
	for x in range(-2, 10):
		m.set_voxel(Vector3i(x, 0, 0), wood)
	for x in range(10, 14):
		for z in range(-1, 2):
			m.set_voxel(Vector3i(x, 0, z), blade)
	return m


## The copies of vessel `node`'s model (`mesh`) that cast its shadow in the sun, [keel, whole]: the model casts none,
## its shadows on itself are its faces shaded (HullShade, _shade). The sun's shadow map is laid on the world's
## texels and the hull glides over them: the shadows of its seats and sides on its own floor came and went there as
## dark spots. The keel's KEEL_HIGH voxels cast the shadow right under it, on any bed; the whole model, moved away
## from the light until it can reach nothing of itself (_shade), the shadow its sides throw farther over the bed and
## the shore when the sun is low.
func _casters(node: MeshInstance3D, mesh: Mesh) -> Array:
	var box: AABB = mesh.get_aabb()
	var out := []
	for keel: bool in [true, false]:
		var c := MeshInstance3D.new()
		c.name = "Keel" if keel else "Cast"
		c.mesh = mesh
		c.material_override = game.low_mat
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		c.layers = PixelView.LAYER_MOVING
		if keel:
			var k := minf(1.0, KEEL_HIGH / maxf(box.size.y, 0.001))
			c.scale = Vector3(1.0, k, 1.0)
			c.position.y = box.position.y * (1.0 - k)
		node.add_child(c)
		out.append(c)
	return out


## Shades the faces of vessel `one`'s model (drawn by `node`) it keeps the sun or the moon from (HullShade) for the
## way the light comes from now, turned as the vessel is, and moves the copy casting its long shadow (_casters) that
## far away from the light. The light shines in the drawn world (PixelView.light_dir): what stands in its way from a
## world point lies along that way unsheared.
func _shade(one: Dictionary, node: MeshInstance3D) -> void:
	var hull = one.hull
	var way: Vector3 = (node.basis.inverse() * PixelView.unshear_dir(PixelView.light_dir(game.sky.to_sun))).normalized()
	var key: int = HullShade.key_of(way)
	var cast: MeshInstance3D = one.cast
	cast.position = -way * ((hull.top - hull.low + CAST_CLEAR) / way.y) if key >= 0 and hull.low < INF else Vector3.ZERO
	# A way being worked out is finished first (SHADE_FACES a frame), then the newest is taken up.
	var working: int = one.get("working", -2)
	if working != -2:
		var done = hull.shaded(working, SHADE_FACES)
		if done == null:
			return
		one.erase("working")
		one.shade = working
		_shaded(one, node, done)
	if key == one.shade:
		return
	var faces = hull.shaded(key, SHADE_FACES)
	if faces == null:
		one.working = key
		return
	one.shade = key
	_shaded(one, node, faces)


## Draws vessel `one`'s model (by `node`) with faces `faces` shaded (HullShade.shaded).
func _shaded(one: Dictionary, node: MeshInstance3D, faces: PackedInt32Array) -> void:
	var hull = one.hull
	if faces == one.faces:
		return
	one.faces = faces
	if faces.is_empty():
		node.mesh = hull.mesh
		return
	var own: ArrayMesh = one.get("own_mesh")
	if own == null:
		own = ArrayMesh.new()
		one.own_mesh = own
	own.clear_surfaces()
	own.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, hull.shaded_arrays(faces))
	node.mesh = own


## Sets the boxes the camera, the lights and the sun's shadow cull vessel `one` by to where the shaders draw it: its
## model's and those of all there is on it (the copies casting its shadow, its oars, its cargo). The shear moves each
## as far up the picture as it is high (PixelView.sheared_box), so on a lake, 10 world units up, a part left with its
## own box was culled wherever the picture shows less than that under the vessel. A box moves with its mesh over the
## water; it is fitted again only when the vessel turned, rose or sank, something on it did, or the view turned: every
## vessel of the world is here, most of them moored.
func _fit(one: Dictionary) -> void:
	var node: MeshInstance3D = one.node
	var now := [node.basis, node.position.y, node.get_child_count(), one.cast.position.y < 0.0,
		one.oars[0].basis if not one.oars.is_empty() else null, PixelView.box_views]
	if now == one.get("fitted"):
		return
	one.fitted = now
	_fit_boxes(node, node.transform)


func _fit_boxes(part: Node3D, to_world: Transform3D) -> void:
	var m := part as MeshInstance3D
	if m != null:
		m.custom_aabb = to_world.affine_inverse() * PixelView.sheared_box(to_world * m.mesh.get_aabb(), FIT_MARGIN)
	for c: Node3D in part.get_children():
		_fit_boxes(c, to_world * c.transform)
