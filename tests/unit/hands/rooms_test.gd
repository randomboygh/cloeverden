extends "res://tests/unit/test_case.gd"
## The warmth of a home (Rooms, backlog 2з item 8): a shut room is found over steps, warmer than a mere roof, warmed on by
## a fire in it, cools slowly with the fire out and fast with a door open; a hole in the roof, a hall too big and an open
## porch are no rooms; an inner door shares the warmth out; the feel is never taken past comfort.

const Rooms := preload("res://src/shared/game/placed/rooms.gd")
const HangingFlowers := preload("res://src/client/game/hanging_flowers.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")

var _w
var _things
var _rooms


func run() -> void:
	_test_shut()
	_test_not_rooms()
	_test_warms_and_cools()
	_test_inner_door()
	_test_gain()
	_test_felt()
	_test_cost()
	_test_hanging_flowers()


## A stone floor over 48 by 48 columns with a house on it: walls three high round x0..x1, z0..z1, a flat roof.
func _house(x0: int, x1: int, z0: int, z1: int) -> void:
	_w = WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			_w.set_cell(x, 0, z, Mat.STONE)
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			_w.set_cell(x, 4, z, Mat.STONE)
			if x == x0 or x == x1 or z == z0 or z == z1:
				for y in range(1, 4):
					_w.set_cell(x, y, z, Mat.STONE)
	_things = Placed.new()
	_things.world = _w
	_things.read_footprints()
	_rooms = Rooms.new()
	_rooms.world = _w
	_rooms.placed = _things
	for changed: Signal in [_things.added, _things.removed, _things.opened]:
		changed.connect(_rooms.touched)


func _at(x: float, z: float) -> Vector3:
	return Vector3(x + 0.5, 1.0, z + 0.5) * WorldData.CELL


## `seconds` go by with a body at `p` asking as Character._warm does; the room there at the end.
func _live(p: Vector3, seconds: float):
	var t := 0.0
	while t < seconds:
		_rooms.ask(p)
		_rooms.step(0.05)
		t += 0.05
	return _rooms.ask(p)


## Sets a door into the wall at `cell`, its opening cut, and shuts it; the door.
func _door(cell: Vector3i, turn: int) -> Dictionary:
	var e: Dictionary = _things.put("tools:door", cell, {"turn": turn})
	for c: Vector3i in _things.opening_cells(e):
		_w.set_cell(c.x, c.y, c.z, Mat.AIR)
	_open(e, false)
	return e


func _open(e: Dictionary, on: bool) -> void:
	e.open = on
	_things.opened.emit(e)


func _test_shut() -> void:
	_house(10, 16, 10, 16)
	var p := _at(13, 13)
	_check(_rooms.ask(p) == null, "a room is not known before it was looked for")
	_rooms.step(0.05)
	_check(_rooms.rooms.is_empty(), "nor found in one step")
	var r = _live(p, 3.0)
	_check(r != null and r.shut and r.size == 75, "a house shut all round is a room of its air: %s" % [r.size if r != null else 0])
	var door := _door(Vector3i(13, 1, 10), 0)
	r = _live(p, 5.0)
	_check(r != null and r.shut and r.size == 75, "a shut door is a wall")
	_open(door, true)
	r = _live(p, 2.0)
	_check(r != null and not r.shut, "an open door opens the room")
	_open(door, false)
	r = _live(p, 2.0)
	_check(r != null and r.shut, "shut again it is a room again")
	_w.set_cell(12, 4, 12, Mat.AIR)
	r = _live(p, Rooms.LOOK_HOME + 2.0)
	_check(r != null and not r.shut, "a hole in the roof opens it")
	_live(_at(30, 30), 30.0)
	_check(_rooms.rooms.is_empty(), "a cold room nobody is in is forgotten")


func _test_not_rooms() -> void:
	_house(10, 16, 10, 16)
	for y in range(1, 4):
		for x in range(11, 16):
			_w.set_cell(x, y, 10, Mat.AIR)
	_check(_live(_at(13, 13), 4.0) == null, "a porch without a wall is no room")
	_check(_live(_at(30, 30), 4.0) == null, "nor is the open")
	_house(5, 40, 5, 40)
	_check(_live(_at(20, 20), 6.0) == null, "nor is a hall over MAX_COLUMNS")


func _test_warms_and_cools() -> void:
	_house(10, 16, 10, 16)
	var p := _at(13, 13)
	var door := _door(Vector3i(13, 1, 10), 0)
	_rooms._age = Rooms.YOUNG
	var r = _live(p, 3.0)
	_check(r.heat == 0.0, "with no fire it holds nothing")
	var fire: Dictionary = _things.put("core:campfire", Vector3i(11, 1, 14), {"lit": true})
	fire.fuel = Items.get_item("core:campfire").fire.most
	r = _live(p, 30.0)
	var soon: float = r.heat
	r = _live(p, 400.0)
	var full: float = r.heat
	_check(soon > 1.0 and soon < full * 0.5 and full > Rooms.HEAT * 0.9, "a fire warms the room slowly: %.1f, then %.1f" % [soon, full])
	fire.lit = false
	fire.erase("warm")
	r = _live(p, 120.0)
	_check(r.heat > full * 0.75 and r.heat < full, "with the fire out it cools slowly: %.1f" % r.heat)
	var before: float = r.heat
	_open(door, true)
	r = _live(p, 30.0)
	_check(r.heat < before * 0.4, "an open door lets the warmth out: %.1f" % r.heat)
	# A session just begun finds the room as warm as its fire makes it.
	_open(door, false)
	fire.lit = true
	_rooms.rooms.clear()
	_rooms._age = 0.0
	_check(_live(p, 3.0).heat > Rooms.HEAT * 0.9, "a world loaded has its warm rooms warm")


## Two rooms with a door between: shut, each keeps its own warmth; open, it is shared out.
func _test_inner_door() -> void:
	_house(10, 22, 10, 16)
	for y in range(1, 4):
		for z in range(11, 16):
			_w.set_cell(16, y, z, Mat.STONE)
	var door := _door(Vector3i(16, 1, 13), 1)
	_rooms._age = Rooms.YOUNG
	_live(_at(13, 13), 3.0)
	var b = _live(_at(19, 13), 3.0)
	# A look makes the room anew.
	var a = _rooms.ask(_at(13, 13))
	_check(a != null and b != null and a != b and a.size == 75 and b.size == 75, "a shut door parts two rooms")
	_live(_at(13, 13), 1.0).heat = 10.0
	_check(_live(_at(19, 13), 1.0).heat < 0.1, "the one beside stays cold")
	_open(door, true)
	var both = _live(_at(19, 13), 4.0)
	_check(both.shut and both.size > 150 and both.heat > 4.0 and both.heat < 5.1, "open, the two are one: %.1f" % both.heat)
	_open(door, false)
	b = _live(_at(19, 13), 4.0)
	a = _live(_at(13, 13), 4.0)
	_check(a != b and a.heat > 4.0 and b.heat > 4.0, "parted again both keep their warmth: %.1f, %.1f" % [a.heat, b.heat])


func _test_gain() -> void:
	var r := Rooms.Room.new()
	_check(Warmth.room_gain(null, 0.0, 0.0) == 0.0 and Warmth.room_gain(r, 0.0, 0.0) == Warmth.ROOM_SHUT, "a shut room without a fire is a little warmer")
	r.heat = 10.0
	_check(Warmth.room_gain(r, 0.0, 0.0) == Warmth.ROOM_SHUT + 10.0 and Warmth.room_gain(r, 20.0, 0.0) == Warmth.ROOM_SHUT,
		"by the fire itself its warmth is not counted twice")
	_check(Warmth.room_gain(r, 0.0, Vitals.COMFY_HIGH - 2.0) == 2.0 and Warmth.room_gain(r, 0.0, 40.0) == 0.0, "it never makes one hot")
	r.shut = false
	_check(Warmth.room_gain(r, 0.0, 0.0) == 10.0, "with a door open only what is still held")


## The body feels it (Character._warm), and the client's copy is told.
func _test_felt() -> void:
	_house(10, 16, 10, 16)
	var ch := Survivor.new()
	ch.body = Body.new()
	ch.world = _w
	ch.placed = _things
	ch.at = _at(13, 13)
	ch._warm(ch.at, 0.01)
	var roof: float = ch.felt[4]
	_live(ch.at, 3.0)
	ch.rooms = _rooms
	ch._warm(ch.at, 0.01)
	var room: float = ch.felt[4]
	var most := maxf(0.0, Vitals.COMFY_HIGH - roof)
	_check(is_equal_approx(room - roof, minf(Warmth.ROOM_SHUT, most)) and ch.felt.size() == Survivor.FELT_PARTS,
		"a shut room is felt: %.1f, %.1f" % [roof, room])
	var copy := Survivor.new()
	copy.take_effects(ch.effects_now())
	_check(copy.felt.size() == Survivor.FELT_PARTS and copy.felt[6] == roundi(ch.felt[6]), "and told to the client")


## A look goes on a few columns a step, so no step takes long.
func _test_cost() -> void:
	_house(10, 28, 10, 28)
	var p := _at(19, 19)
	var worst := 0
	var whole := 0
	for i in 200:
		_rooms.ask(p)
		var t := Time.get_ticks_usec()
		_rooms.step(0.05)
		var us := Time.get_ticks_usec() - t
		whole += us
		worst = maxi(worst, us)
	_check(_rooms.ask(p) != null, "a hall of 17 by 17 is a room")
	print("    rooms: a step of a look at a hall of 289 columns: %d us at most, %d us on average" % [worst, whole / 200])


## What HangingFlowers asks of the game, and of Props.
class Yard:
	var world
	var placed
	var clock
	var drawn := 0

	func redraw_light(_e: Dictionary) -> void:
		drawn += 1


## The hanging baskets of flowers in winter: one in a shut room blooms, one under a porch and one on a wall outside stand
## bare; in spring all bloom.
func _test_hanging_flowers() -> void:
	_house(10, 16, 10, 16)
	for x in range(10, 17):
		_w.set_cell(x, 4, 17, Mat.STONE)
	var yard := Yard.new()
	yard.world = _w
	yard.placed = _things
	yard.clock = Clock.new()
	yard.clock.season = 1
	var flowers := HangingFlowers.new(yard, yard)
	var inside := Vector3i(13, 3, 13)
	var porch := Vector3i(13, 3, 17)
	var wall := Vector3i(9, 3, 13)
	for c: Vector3i in [inside, porch, wall]:
		flowers.add(_things.put_light("plants:hanging_basket", c, 0.0, 0, 2 if c == wall else Placed.HANG_CEILING))
	flowers.add(_things.put_light("tools:lantern", Vector3i(12, 3, 13), 0.0, 0, Placed.HANG_CEILING))
	var bare := func() -> Array: return [inside, porch, wall].map(flowers.is_bare)
	_pass_time(flowers, 10.0)
	_check(bare.call() == [false, false, false] and yard.drawn == 0, "in summer all bloom")
	yard.clock.season = Clock.WINTER
	_pass_time(flowers, 10.0)
	_check(bare.call() == [false, true, true] and yard.drawn == 2, "in winter only the one in the room blooms: %s" % [bare.call()])
	_w.set_cell(13, 2, 10, Mat.AIR)
	_pass_time(flowers, 20.0)
	_check(bare.call() == [false, true, true], "a while in the open air does no harm")
	_pass_time(flowers, 30.0)
	_check(bare.call() == [true, true, true], "a hole in the wall lets the winter in: %s" % [bare.call()])
	yard.clock.season = Clock.SPRING
	_pass_time(flowers, 2.0)
	_check(bare.call() == [false, false, false], "in spring the flowers come back")


func _pass_time(flowers, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		flowers.update(0.05)
		t += 0.05
