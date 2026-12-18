extends RefCounted
## Glints on the glass lying near the player (the user's note on the message bottle,
## 2026-12-17): a thing on the ground whose item has a `glint` (a washed-up bottle) twinkles
## now and then, a little white star on its glass (Effects.glint), while the player walks
## within REACH of it. The things lying round are looked over every LOOK seconds, only the
## chunks round the player (WorldData.drops). Owned by Props.

const Items := preload("res://src/shared/content/items.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
const PX := 1.0 / 16.0
## How near (world units) the player walks for a thing to glint.
const REACH := 3.0
## Seconds between looks over what lies round the player.
const LOOK := 0.3
## Seconds before the first glint once near, and between glints (least, most).
const FIRST := Vector2(0.15, 0.6)
const AGAIN := Vector2(0.9, 2.4)
## How far along its length (pixels each way of its middle) a glint is on the glass.
const ALONG := 2.5

var game
## The glinting things near the player: their place (the drop's) -> the second the next
## glint comes, the point it starts from, the way along the thing, its height (world units).
var _near := {}
var _look_at := 0.0
## Seconds of the game's frames gone by (their time, as the stars' own; Main's frame time).
var _time := 0.0
## The items that glint, id -> their `glint`, and how many items the content had when they
## were picked out (picked again once the mods loaded change).
var _kinds := {}
var _kinds_of := -1


func _init(g) -> void:
	game = g


## Each frame: what lies near the player looked over now and then, and each thing near whose
## moment has come glints.
func update() -> void:
	var world = game.world
	var player = game.player
	var fx = game.get("effects")
	if world == null or player == null or fx == null:
		_near.clear()
		return
	if _kinds_of != Items.IDS.size():
		_kinds_of = Items.IDS.size()
		_kinds = {}
		for id: String in Items.IDS:
			if int(Items.get_item(id).get("glint", 0)) > 0:
				_kinds[id] = int(Items.get_item(id).glint)
	if _kinds.is_empty():
		return
	_time += (game as Node).get_process_delta_time() if game is Node else 0.0
	var now := _time
	if now >= _look_at:
		_look_at = now + LOOK
		_look(world, player.position, now)
	for at: Vector3 in _near:
		var g: Array = _near[at]
		if now < g[0]:
			continue
		g[0] = now + randf_range(AGAIN.x, AGAIN.y)
		fx.glint(g[1] + g[2] * randf_range(-ALONG, ALONG) * PX + Vector3(0.0, g[3], 0.0))


## The glinting things within REACH of world point `me` become those near; one just come near
## glints soon (FIRST).
func _look(world, me: Vector3, now: float) -> void:
	var found := {}
	var mine := WorldData.chunk_key(floori(me.x / CELL), floori(me.z / CELL))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			for d: Array in world.drops_at(mine + Vector2i(dx, dz)):
				if not _kinds.has(d[0]):
					continue
				var at: Vector3 = d[1]
				if Vector2(at.x - me.x, at.z - me.z).length() > REACH:
					continue
				if _near.has(at):
					found[at] = _near[at]
					continue
				# Along the thing as Props draws it, turned in steps of 45 degrees.
				var way := Basis(Vector3.UP, -snappedf(float(d[2]), PI / 4.0)) * Vector3.RIGHT
				found[at] = [now + randf_range(FIRST.x, FIRST.y), at, way, float(_kinds[d[0]]) * PX]
	_near = found
