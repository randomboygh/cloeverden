extends RefCounted
## The hanging baskets of flowers (an item's `bare_model`): outside in winter their flowers fall and only the greenery is
## left, in spring they come back; in a shut room they bloom all year. Only a look, worked out by each client: a room is
## found as the warmth of a home finds one (Rooms), a few columns a frame and in winter alone. Owned by Props, which tells
## it of the lights as they come and go.

const Items := preload("res://src/shared/content/items.gd")
const Rooms := preload("res://src/shared/game/placed/rooms.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## Seconds between the looks at the baskets, and how many looks in a row must find no room round one under a roof before
## its flowers fall (a room is looked for over several frames); in a room already found, how many must find it open: a door
## left open for a while does no harm.
const LOOK := 1.0
const SURE := 4
const AIRED := 30

var game
var props
## The baskets hung, by key: [their record, bare now, looks in a row that found no shut room, whether one was found].
var _hung := {}
var _rooms: Rooms
var _wait := 0.0


func _init(g, p) -> void:
	game = g
	props = p


## Light `e` came: kept when it is a basket, bare at once in winter with no roof over it.
func add(e: Dictionary) -> void:
	if Items.get_item(e.item).get("bare_model", "") != "":
		_hung[e.key] = [e, _winter() and not _roofed(e), 0, false]


func remove(key: Vector3i) -> void:
	_hung.erase(key)


## Whether the basket of `key` stands without its flowers now.
func is_bare(key: Vector3i) -> bool:
	return _hung.has(key) and _hung[key][1]


func update(delta: float) -> void:
	if _hung.is_empty():
		_rooms = null
		return
	if not _winter():
		_rooms = null
	elif _rooms != null:
		_rooms.step(delta)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOK
	look()


## Looks at each basket once: which of them bloom.
func look() -> void:
	var winter := _winter()
	if winter and _rooms == null:
		_rooms = Rooms.new()
		_rooms.world = game.world
		_rooms.placed = game.placed
		_rooms.lost_wait = 0.0
	for b: Array in _hung.values():
		var bare := false
		if winter and not _roofed(b[0]):
			bare = true
		elif winter:
			var c: Vector3i = b[0].cell
			var room = _rooms.ask((Vector3(c) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL)
			var inside: bool = room != null and room.shut
			b[2] = 0 if inside else b[2] + 1
			b[3] = b[3] or inside
			bare = not inside and (b[1] or b[2] >= (AIRED if b[3] else SURE))
		else:
			b[2] = 0
			b[3] = false
		if bare != b[1]:
			b[1] = bare
			props.redraw_light(b[0])


func _winter() -> bool:
	return game.clock != null and game.clock.season == game.clock.WINTER


func _roofed(e: Dictionary) -> bool:
	return game.world.roof_level(e.cell.x, e.cell.z) > e.cell.y
