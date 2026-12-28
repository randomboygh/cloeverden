extends RefCounted
## The bottles thrown into the sea (SeaPost) as they go: each plunges where it came down (Props.cast), comes up and
## floats on, its neck up, rocking on the waves and drifting out from the shore, rings going out from it and its glass
## glinting now and then. Within AFLOAT seconds it has drifted off the screen; one still seen then goes under. Each
## game draws those it saw thrown, its own player's and the others'; the server knows only that they sail
## (WorldData.sea_post), so nobody takes one out of the water.
## Owned by Props.

const WorldData := preload("res://src/shared/world/world_data.gd")
const SeaPost := preload("res://src/shared/game/placed/sea_post.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")

const CELL := WorldData.CELL
const PX := 1.0 / 16.0
## Seconds a bottle is afloat, how long before their end it begins to go under, and how deep it goes (world units).
const AFLOAT := 60.0
const GOES := 2.5
const GONE_DEEP := 2.0
## The plunge as it comes down: how deep at most (world units, about half of it), how fast it swings up and down
## (radians a second) and settles (a share a second).
const PLUNGE := 0.55
const PLUNGE_SWING := 4.8
const PLUNGE_CALM := 2.2
## How fast it drifts out (world units a second), how far the wind pushes it besides (for a wind of 1), and how soon it
## takes that way (a share a second).
const DRIFT := 0.35
const WIND_PUSH := 0.08
const TAKE := 0.7
## The way ahead is looked at every LOOK seconds, AHEAD columns on: where the sea ends there it turns aside.
const LOOK := 0.4
const AHEAD := 3
## The ways it tries, eighths of a turn off the one out.
const ASIDE: Array[int] = [0, 1, -1, 2, -2]
## How far it bobs (world units), how fast (radians a second), and how much more in a wind of 1.
const BOB := 1.2 * PX
const BOB_SPEED := 2.1
const BOB_WIND := 0.7
## How far its neck stands up out of the water (radians: about half upright, so that from any side the neck and the cork
## show over the glass below), how far it rocks about that and rolls, and turns to and fro.
const LEAN := 0.8
const ROCK := 0.2
const ROLL := 0.25
const VEER := 0.5
## The point of its model (its voxels, the neck to +x) that lies on the water's top: low on the glass, so that it stands
## well out of the water and shows against it.
const LINE := Vector3(-2.0, 0.5, 0.5)
## Seconds between the rings going out from it and between its glints (least, most), and where on it they glint.
const RINGS := Vector2(0.9, 1.6)
const GLINTS := Vector2(2.2, 4.8)
const GLASS := Vector3(-1.0, 3.0, 0.0)
## How far from its model's origin it reaches, and the margin of its culling box (world units).
const SPAN := 0.4
const FIT := 0.25

var game
## The bottles afloat: {node, at (its LINE on the water's top), out (the way it was thrown, x and z), way (the one it
## drifts now), flow (world units a second), age (seconds since it came down, below 0 in the air), turn, phase, ring,
## glint, look (its ages the next of them comes at)}.
var list: Array[Dictionary] = []


func _init(g) -> void:
	game = g


## A bottle of `mesh` comes down at `to` (world units) in `later` seconds, thrown from `from`: it floats on from there.
## None on ice or away from the sea.
func add(mesh: Mesh, from: Vector3, to: Vector3, later: float) -> void:
	var col := column(to)
	if not open(game.world, col.x, col.y):
		return
	var out := Vector2(to.x - from.x, to.z - from.z)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = game.world_mat
	# The sun shines through glass, and the open sea takes no shadows.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	game.world_root.add_child(node)
	list.append({"node": node, "at": Vector3(to.x, (game.world.sea_level + 1) * CELL, to.z), "out": out.normalized(),
		"way": out.normalized(), "flow": Vector2.ZERO, "age": -later, "turn": -out.angle(), "phase": randf() * TAU,
		"ring": randf_range(RINGS.x, RINGS.y), "glint": randf_range(GLINTS.x, GLINTS.y), "look": 0.0})


## The column world point `at` lies in.
static func column(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / CELL), floori(at.z / CELL))


## Whether column (x, z) of `world` is the open sea, not under ice.
static func open(world, x: int, z: int) -> bool:
	return SeaPost.is_sea(world, x, z) and not world.frozen_at(x, z)


## Each frame, `delta` seconds of it.
func update(delta: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		var b: Dictionary = list[i]
		b.age += delta
		if not is_instance_valid(b.node):
			list.remove_at(i)
		elif b.age >= AFLOAT:
			b.node.queue_free()
			list.remove_at(i)
		elif b.age >= 0.0:
			_float(b, delta)


## Moves bottle `b` on the water and sets it as it lies now.
func _float(b: Dictionary, delta: float) -> void:
	var clock = game.clock
	var blow: float = clampf(clock.storm_wind, 0.0, 2.0) if clock != null else 0.0
	var age: float = b.age
	if age >= b.look:
		b.look = age + LOOK
		b.way = _way(b.at, b.out)
	var to: Vector2 = b.way * DRIFT
	if clock != null and b.way != Vector2.ZERO:
		to += Vector2(cos(clock.wind_angle), sin(clock.wind_angle)) * WIND_PUSH * blow
	b.flow = (b.flow as Vector2).lerp(to, 1.0 - exp(-delta * TAKE))
	var next: Vector3 = b.at + Vector3(b.flow.x, 0.0, b.flow.y) * delta
	var col := column(next)
	if col == column(b.at) or open(game.world, col.x, col.y):
		b.at = next
	else:
		b.flow = Vector2.ZERO
	b.node.transform = pose(b, blow)
	b.node.visible = true
	b.node.custom_aabb = b.node.transform.affine_inverse() * PixelView.sheared_box(AABB(b.node.position, Vector3.ZERO).grow(SPAN), FIT)
	var fx = game.get("effects")
	if fx == null or age > AFLOAT - GOES:
		return
	if age >= b.ring:
		b.ring = age + randf_range(RINGS.x, RINGS.y)
		fx.ring(b.at)
	if age >= b.glint:
		b.glint = age + randf_range(GLINTS.x, GLINTS.y)
		fx.glint(b.node.transform * GLASS)


## How bottle `b` lies on the water at its age in a wind of `blow`.
static func pose(b: Dictionary, blow: float) -> Transform3D:
	var t: float = b.age
	var ph: float = b.phase
	# It comes to rest leaning as the plunge calms down.
	var calm := 1.0 - exp(-t * PLUNGE_CALM)
	var high := -PLUNGE * exp(-t * PLUNGE_CALM) * sin(t * PLUNGE_SWING)
	high += (sin(t * BOB_SPEED + ph) + 0.4 * sin(t * BOB_SPEED * 1.7 + ph * 2.0)) * BOB * (1.0 + BOB_WIND * blow) * calm
	high -= GONE_DEEP * smoothstep(AFLOAT - GOES, AFLOAT, t)
	var lean := (LEAN + ROCK * sin(t * BOB_SPEED * 0.8 + ph + 1.0)) * calm
	var roll := ROLL * sin(t * BOB_SPEED * 0.6 + ph * 3.0) * calm
	var turn: float = b.turn + VEER * sin(t * 0.45 + ph) * calm - VEER * sin(ph) * calm
	var basis := (Basis(Vector3.UP, turn) * Basis(Vector3.BACK, lean) * Basis(Vector3.RIGHT, roll)).scaled(Vector3.ONE * PX)
	return Transform3D(basis, b.at + Vector3(0.0, high, 0.0) - basis * LINE)


## The way a bottle at `at` thrown out the way `out` goes on: out, or as little aside as the sea goes on; none where it
## is shut in.
func _way(at: Vector3, out: Vector2) -> Vector2:
	for k in ASIDE:
		var way := out.rotated(k * TAU / 8.0)
		var clear := true
		for d in range(1, AHEAD + 1):
			if not open(game.world, floori(at.x / CELL + way.x * d), floori(at.z / CELL + way.y * d)):
				clear = false
				break
		if clear:
			return way
	return Vector2.ZERO
