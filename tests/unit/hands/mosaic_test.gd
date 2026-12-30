extends "res://tests/unit/test_case.gd"
## The mosaic floor (backlog 2ад item 6, bundle tools/mosaic): a tile lies in the top of a floor, flush with it and in
## nobody's way; the small ones turn to the walls by themselves, a row goes on with no gap; its picture is laid of pebbles,
## not of dyes, a handful a colour, and the next tile is laid with the same; its floor gone, it comes loose with its picture.

const Plans := preload("res://src/shared/game/plans/plans.gd")
const SMALL := "tools:mosaic_small"
const TILE := "tools:mosaic"
const LARGE := "tools:mosaic_large"


func run() -> void:
	_test_laid()
	_test_border()
	_test_pictures()
	_test_pebbles()
	_test_no_floor()


## One in the middle of the flat land who holds tiles of each size.
func _mason(placed) -> Who:
	var who := _who(placed)
	who.position = Vector3(12.5, 1.0, 12.5) * WorldData.CELL
	for id: String in [SMALL, TILE, LARGE]:
		who.inventory.add(id, 4)
	return who


func _test_laid() -> void:
	var w := _flat()
	var placed := _placed(w)
	var who := _mason(placed)
	_check(placed.put_at(who, TILE, Vector3i(12, 1, 12), 40), "a tile is laid under one's own feet, aimed at the air over the floor")
	var e: Dictionary = placed.things[-1]
	_check(Placed.is_tile(e) and e.cell.y == 0 and placed.cells_of(e).size() == 4 and placed.cells_of(e).has(Vector3i(12, 0, 12)),
		"in the floor's own cells: %s" % [placed.cells_of(e)])
	_check(w.blockers.is_empty(), "it stops nobody")
	who.position = Vector3(16.5, 1.0, 12.5) * WorldData.CELL
	who.inventory.add("tools:table", 1)
	_check(placed.put_at(who, "tools:table", Vector3i(12, 1, 12), 40), "furniture stands on it")
	_check(placed.put_at(who, TILE, Vector3i(14, 1, 12), 40) and placed.things[-1].cell == e.cell + Vector3i(2, 0, 0),
		"the next one beside it lies edge to edge: %s %s" % [e.cell, placed.things[-1].cell])
	_check(placed.tile_cells.size() == 8 and not placed._tiled(e.cell), "no two tiles in one cell")
	_check(placed.put_at(who, LARGE, Vector3i(17, 1, 16), 40) and placed.cells_of(placed.things[-1]).size() == 16, "a large one takes four by four")
	w.set_cell(20, 1, 12, Mat.STONE)
	who.position = Vector3(18.5, 1.0, 12.5) * WorldData.CELL
	_check(not placed._tiled(Vector3i(20, 0, 12)), "none under a block")
	# Moved and turned where it lies, taken up.
	var at: Vector3i = e.cell
	who.position = Vector3(12.5, 1.0, 14.5) * WorldData.CELL
	_check(placed.move(who, e, at, 1) and placed.tile_cells[at].turn == 1 and placed.tile_cells[at].cell == at, "turned where it lies")
	var n: int = who.inventory.count(TILE)
	_check(placed.take_up(who, placed.tile_cells[at]) and who.inventory.count(TILE) == n + 1 and not placed.tile_cells.has(at), "taken up")
	# Not a thing of the blueprint.
	var plans := Plans.new()
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	_check(not plans.put_thing(actions, who, TILE, Vector3i(12, 1, 14)) and plans.things.is_empty(), "never a ghost of the blueprint")
	w.set_cell(12, 0, 17, Mat.GRASS)
	_check(placed.put_at(who, SMALL, Vector3i(12, 1, 17), 40) and w.get_cell(12, 0, 17) == Mat.DIRT and not w.is_natural(12, 0, 17), "no grass is left to grow through one")
	var again := _placed(w)
	again.from_list(placed.to_list())
	_check(again.tile_cells.size() == placed.tile_cells.size() and again.tiles.size() == placed.tiles.size(), "saved and loaded")


func _test_border() -> void:
	var w := _flat()
	# A room of eight by eight cells: the walls at 9 and 18.
	for i in range(9, 19):
		for c: Vector3i in [Vector3i(i, 1, 9), Vector3i(i, 1, 18), Vector3i(9, 1, i), Vector3i(18, 1, i)]:
			w.set_cell(c.x, c.y, c.z, Mat.STONE)
	var placed := _placed(w)
	var who := _mason(placed)
	who.inventory.add(SMALL, 8)
	who.position = Vector3(14.0, 1.0, 14.0) * WorldData.CELL
	var turns := {}
	for c: Vector3i in [Vector3i(13, 1, 10), Vector3i(17, 1, 13), Vector3i(13, 1, 17), Vector3i(10, 1, 13), Vector3i(10, 1, 10), Vector3i(17, 1, 10), Vector3i(17, 1, 17), Vector3i(10, 1, 17)]:
		if placed.put_at(who, SMALL, c, 40, 2):
			turns[placed.things[-1].cell + Vector3i.UP] = placed.things[-1].turn
	_check(turns.values() == [0, 1, 2, 3, 0, 1, 2, 3] and turns.has(Vector3i(17, 1, 17)), "a border's sides and corners turn to their walls: %s" % [turns])
	_check(placed.put_at(who, SMALL, Vector3i(14, 1, 14), 40, 3, true) and placed.things[-1].turn == 3, "a turn given by the player is kept")


func _test_pictures() -> void:
	for id: String in [SMALL, TILE, LARGE]:
		var patterns := Picture.patterns_of(id)
		_check(patterns.size() >= 2 and patterns.all(func(t: String) -> bool:
			return t != "" and Picture.clean(id, t) == t and t.length() <= Picture.MOST_TEXT and not Picture.read(id, t).points.has(0)),
			"%s: its ready patterns read whole" % id)
	_check(Picture.palette(TILE).size() == 8 and Picture.palette().size() > 0 and not Items.is_pebbles(Picture.palette()[0]), "pebbles for a mosaic, dyes for a canvas")
	var dyed := "plants:dye_red;" + "2".repeat(256)
	_check(Picture.clean(TILE, dyed) == "" and Picture.clean("tools:canvas_small", "tools:red_pebbles;" + "2".repeat(256)) == "", "no dye on a mosaic, no pebbles on a canvas")
	var light := Picture.clean(TILE, "tools:red_pebbles;" + "1".repeat(256))
	_check(light == "tools:red_pebbles;" + "2".repeat(256), "a pebble's shade is its place's, never sent")
	var shades := {}
	for i in 256:
		shades[Picture.point_colour(TILE, 2, ["tools:red_pebbles"], Vector2i(i % 16, i / 16), Color.WHITE)] = true
	_check(shades.size() == 3, "its three shades show")


func _test_pebbles() -> void:
	var w := _flat()
	var placed := _placed(w)
	var who := _mason(placed)
	placed.put_at(who, TILE, Vector3i(12, 1, 12), 40)
	var e: Dictionary = placed.things[-1]
	var star: String = Picture.patterns_of(TILE)[0]
	_check(not placed.paint(who, e, star) and who.said.size() == 1, "no pebbles in the bag: they are told which: %s" % [who.said])
	placed.floor_patterns.clear()
	for id in Picture.dyes_used(TILE, star):
		who.inventory.add(id, 2)
	_check(placed.paint(who, e, star) and placed.tile_cells[e.cell].text == star, "a pattern is laid for a handful a colour")
	_check(placed.put_at(who, TILE, Vector3i(14, 1, 12), 40) and placed.things[-1].text == star
		and Array(Picture.dyes_used(TILE, star)).all(func(id: String) -> bool: return who.inventory.count(id) == 0),
		"the next tile is laid with it, its pebbles taken too")
	_check(placed.put_at(who, TILE, Vector3i(12, 1, 15), 40) and placed.things[-1].text == "" and who.said.size() == 2, "no pebbles left: the next is bare, and they are told")
	_check(placed.put_at(who, SMALL, Vector3i(9, 1, 12), 40) and placed.things[-1].text == "", "another size keeps its own pattern")
	# Taken up it keeps its picture and is laid again free of cost.
	var with: Dictionary = placed.tile_cells[e.cell]
	_check(placed.take_up(who, with), "taken up")
	var texts: Array = who.inventory.slots.filter(func(s: Variant) -> bool: return s != null and s[0] == TILE).map(func(s: Array) -> String: return Inventory.text_of(s))
	_check(texts.has(star), "its picture goes into the bag with it")


func _test_no_floor() -> void:
	var w := _flat()
	w.set_cell(12, 1, 12, Mat.STONE)
	var placed := _placed(w)
	var who := _mason(placed)
	who.position = Vector3(12.5, 1.0, 14.5) * WorldData.CELL
	placed.put_at(who, SMALL, Vector3i(12, 2, 12), 40)
	var text: String = Picture.patterns_of(SMALL)[7]
	for id in Picture.dyes_used(SMALL, text):
		who.inventory.add(id, 1)
	placed.paint(who, placed.things[-1], text)
	w.chunk_at(12, 12).final = true
	placed.step(0.1)
	_check(placed.tiles.size() == 1 and placed.tiles[0].cell == Vector3i(12, 1, 12), "it lies while its floor does")
	w.set_cell(12, 1, 12, Mat.AIR)
	placed.step(0.1)
	var drops: Array = w.drops.get(WorldData.chunk_key(12, 12), [])
	_check(placed.tiles.is_empty() and placed.tile_cells.is_empty() and drops.size() == 1 and drops[0][0] == SMALL and drops[0][3].text == text,
		"its floor dug, it lies there loose with its picture: %s" % [drops])


func _who(placed: Placed) -> Builder:
	var who := Builder.new()
	who.placed = placed
	who.facing = Vector2i(0, -1)
	return who
