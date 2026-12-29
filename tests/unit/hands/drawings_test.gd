extends "res://tests/unit/test_case.gd"
## Drawings in chalk, charcoal and ochre (backlog 2аг item 8, Drawings): drawn and rubbed out, what they cost, where they
## hold, whose land, three rains, gone with the wall, saved and told to the clients.

const Drawings := preload("res://src/shared/game/placed/drawings.gd")
const CHALK := "materials:chalk"
const COAL := "materials:charcoal"
const SOUTH := 2
## Somewhere on the wall (_walled).
const WALL := Vector3i(8, 3, 10)


func run() -> void:
	_test_dots()
	_test_drawing()
	_test_cost()
	_test_places()
	_test_refused()
	_test_rain()
	_test_wall_gone()
	_test_saved()


## A wall six high of stone at z 10, x 4..20; a roof of planks over x 14..20 before it; the ground of grass at z 14.
func _walled() -> WorldData:
	var w := _flat()
	for x in range(4, 21):
		for y in range(1, 7):
			w.set_cell(x, y, 10, Mat.STONE)
		if x >= 14:
			for z in range(10, 14):
				w.set_cell(x, 7, z, Mat.index("materials:planks"))
		w.set_cell(x, 0, 14, Mat.GRASS)
	for key in w.chunks:
		w.chunks[key].final = true
	return w


func _rules(w: WorldData) -> Drawings:
	var d := Drawings.new()
	d.world = w
	d.placed = _placed(w)
	d.clock = Clock.new()
	d.clock.weather = 0
	return d


func _artist(d: Drawings):
	var who := Who.new()
	who.position = Vector3(8.5, 1.0, 13.5) * WorldData.CELL
	who.inventory.add(CHALK, 2)
	who.inventory.add(COAL, 1)
	return who


## A face full of `ink` but for `less` points.
func _full(ink := 1, less := 0) -> PackedByteArray:
	var p := Drawings.blank()
	for i in 64 - less:
		Drawings.set_dot(p, i % 8, i / 8, ink)
	return p


func _face(c: Vector3i, way := SOUTH) -> Vector4i:
	return Vector4i(c.x, c.y, c.z, way)


func _rain(d: Drawings) -> void:
	d.clock.weather = Clock.WEATHERS.find_custom(func(r: Dictionary) -> bool: return r.id == "rain")
	for i in 40:
		d.step(1.0)
	d.clock.weather = 0
	for i in 4:
		d.step(1.0)


func _test_dots() -> void:
	var p := Drawings.blank()
	Drawings.set_dot(p, 7, 7, 3)
	Drawings.set_dot(p, 0, 1, 2)
	_check(Drawings.dot(p, 7, 7) == 3 and Drawings.dot(p, 0, 1) == 2 and Drawings.dot(p, 1, 1) == 0 and p.size() == 16, "a point is two bits")
	Drawings.set_dot(p, 7, 7, 1)
	Drawings.set_dot(p, 0, 1, 0)
	_check(Drawings.dot(p, 7, 7) == 1 and Drawings.dot(p, 0, 1) == 0, "and is drawn over and rubbed out")
	for k in range(1, Drawings.INKS + 1):
		_check(not Drawings.ink_item(k).is_empty(), "there is an item of ink %d" % k)


func _test_drawing() -> void:
	var d := _rules(_walled())
	var who = _artist(d)
	var told := []
	d.changed.connect(func(key: Vector2i, faces: Array) -> void: told.append([key, faces]))
	_check(d.draw(who, SOUTH, [WALL, WALL + Vector3i.UP], _full() + _full(2)) and d.count == 2, "two faces drawn on")
	_check(told.size() == 1 and told[0][0] == Vector2i(0, 0) and told[0][1].size() == 2, "and told of")
	_check(d.at(_face(WALL)) == [_full(), 0] and d.at(_face(WALL, 0)).is_empty(), "on that side of the wall alone")
	_check(d.draw(who, SOUTH, [WALL], Drawings.blank()) and d.count == 1 and d.at(_face(WALL)).is_empty(), "rubbed out")
	_check(d.draw(who, Drawings.TOP, [Vector3i(8, 0, 12)], _full()), "the floor is drawn on too")


func _test_cost() -> void:
	var d := _rules(_walled())
	var who = _artist(d)
	d.draw(who, SOUTH, [WALL], _full())
	_check(who.inks.get(CHALK) == 64 and who.inventory.count(CHALK) == 2, "a piece lasts for several drawings")
	d.draw(who, SOUTH, [WALL], _full(1, 60))
	_check(who.inks.get(CHALK) == 64, "rubbing out is free")
	d.draw(who, SOUTH, [WALL], _full(1, 50))
	_check(who.inks.get(CHALK) == 74, "only the new points are paid for")
	for i in 5:
		d.draw(who, SOUTH, [WALL + Vector3i(i + 1, 0, 0)], _full())
	_check(who.inventory.count(CHALK) == 1 and who.inks.get(CHALK) == 74 + 320 - 350, "a piece used up goes, the next one is begun: %s" % [who.inks])
	who.inventory.remove(CHALK, 1)
	_check(not d.draw(who, SOUTH, [WALL], _full()) and d.count == 6, "with none nothing is drawn")
	_check(Drawings.cost(_full(1, 32), 1, _full(1, 31))[1] == 33 and Drawings.cost(_full(1, 32), 1, _full(1, 40))[1] == 0,
		"a washed drawing is gone over whole, but rubbed out for nothing")


func _test_places() -> void:
	var w := _walled()
	_check(Drawings.takes(w, _face(WALL)) and Drawings.takes(w, _face(Vector3i(16, 0, 12), Drawings.TOP)), "stone walls and floors take chalk")
	_check(not Drawings.takes(w, _face(Vector3i(8, 0, 14), Drawings.TOP)), "grass does not")
	_check(not Drawings.takes(w, _face(WALL, 1)) and not Drawings.takes(w, _face(Vector3i(8, 1, 12))), "nor a face shut in, nor the air")
	w.set_form(8, 6, 10, WorldData.FORM_RAMP)
	_check(not Drawings.takes(w, _face(Vector3i(8, 6, 10))), "nor a slope")
	for id in ["materials:brick", "materials:whitewash", "materials:planks", "core:stone", "resources:deepstone"]:
		_check(Mat.draws(Mat.index(id)), "%s takes it" % id)
	for id in ["core:dirt", "resources:sand", "resources:snow", "plants:leaves"]:
		_check(not Mat.draws(Mat.index(id)), "%s does not" % id)


func _test_refused() -> void:
	var d := _rules(_walled())
	var who = _artist(d)
	_check(not d.draw(who, SOUTH, [WALL], PackedByteArray()) and not d.draw(who, 5, [WALL], _full()) and not d.draw(who, SOUTH, [], PackedByteArray())
		and not d.draw(who, SOUTH, [WALL, WALL], _full() + _full()) and not d.draw(who, SOUTH, ["x"], _full()), "what is no drawing is refused")
	_check(not d.draw(who, SOUTH, [WALL, Vector3i(8, 1, 12)], _full() + _full()) and d.count == 0, "all of it or nothing")
	who.position.z += 12.0
	_check(not d.draw(who, SOUTH, [WALL], _full()), "not from afar")
	who.position.z -= 12.0
	d.territory = _held(7, Vector2i(0, 8), Vector2i(15, 15))
	_check(not d.draw(who, SOUTH, [WALL], _full()), "not on another's land")
	d.territory = null
	d.draw(who, SOUTH, [WALL], _full())
	d.territory = _held(7, Vector2i(0, 8), Vector2i(15, 15))
	_check(not d.draw(who, SOUTH, [WALL], Drawings.blank()) and d.count == 1, "nor rubbed out there")


func _test_rain() -> void:
	var d := _rules(_walled())
	var who = _artist(d)
	var roofed := Vector3i(16, 3, 10)
	d.draw(who, SOUTH, [WALL, roofed], _full() + _full())
	_rain(d)
	_check(d.rains == 1 and d.at(_face(WALL))[1] == 1 and d.at(_face(roofed))[1] == 0, "a rain makes it paler under the open sky")
	_rain(d)
	_check(d.at(_face(WALL))[1] == 2, "two rains more")
	_rain(d)
	_check(d.at(_face(WALL)).is_empty() and d.at(_face(roofed))[1] == 0 and d.count == 1, "the third washes it off, under a roof it stays")
	d.draw(who, SOUTH, [WALL], _full())
	_check(d.at(_face(WALL))[1] == 0, "one drawn after is fresh")


func _test_wall_gone() -> void:
	var w := _walled()
	var d := _rules(w)
	var who = _artist(d)
	d.draw(who, SOUTH, [WALL, WALL + Vector3i.UP], _full() + _full())
	w.set_cell(WALL.x, WALL.y, WALL.z, Mat.AIR)
	d.cell_changed(WALL)
	d.step(0.1)
	_check(d.count == 1 and d.at(_face(WALL)).is_empty(), "it goes with its wall")
	w.set_cell(WALL.x, WALL.y + 1, WALL.z + 1, Mat.STONE)
	d.step(1.0)
	_check(d.count == 0, "and under a block set against it, told of or not")


func _test_saved() -> void:
	var d := _rules(_walled())
	var who = _artist(d)
	d.draw(who, SOUTH, [WALL, Vector3i(18, 5, 10)], _full(1, 5) + _full(1, 9))
	_rain(d)
	var again := _rules(d.world)
	again.from_saved(JSON.parse_string(JSON.stringify(d.to_saved())))
	_check(again.count == 2 and again.rains == 1 and again.at(_face(WALL)) == [_full(1, 5), 1] and again.at(_face(Vector3i(18, 5, 10))) == [_full(1, 9), 0],
		"saved and read back")
	for bad: Variant in [null, [], {"chunks": 5}, {"chunks": [[0, 0, 0, "AAA="], [1], ["a", 0, 0, ""]]}]:
		again.from_saved(bad)
		_check(again.count == 0, "what is no save is dropped")
	var copy := Drawings.new()
	copy.world = d.world
	copy.take(Vector2i(0, 0), d.pack(Vector2i(0, 0)))
	_check(copy.at(_face(WALL)) == [_full(1, 5), 1] and copy.count == 1, "told to a client by its chunk")
	copy.take(Vector2i(0, 0), d.pack(Vector2i(0, 0), [Vector4i(1, 1, 1, 1), _face(WALL)]))
	copy.take(Vector2i(0, 0), PackedByteArray([1, 2, 3]))
	_check(copy.count == 1, "a face gone and no bytes of a face are nothing")
	copy.forget_chunk(Vector2i(0, 0))
	_check(copy.count == 0, "forgotten with its chunk")
	var saver := Survivor.new()
	saver.inks = {CHALK: 40}
	var back := Survivor.new()
	back.from_dict(JSON.parse_string(JSON.stringify(saver.to_dict())))
	_check(back.inks == {CHALK: 40}, "the piece begun is kept with the player")
