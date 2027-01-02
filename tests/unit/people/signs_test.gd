extends "res://tests/unit/test_case.gd"
## Signs (decision 183): set down, written, turned and saved; the text cut to the sign's
## lines and letters and made safe; a board hangs only on a wall, its back to it; taken
## up, a sign keeps its words in the bag, on the ground and in a save, and says them set down again.
## Paintings (backlog 2в item 10): a picture's text read and written back, made safe; a canvas hangs
## only on a wall, a wide one along it; painted, the dyes it paints with anew are paid; taken down
## it keeps its picture; its frame chosen of the canvas's colours. The paint window: strokes, lines,
## rectangles and ovals, a brush wider, fill, undo and redo; «Сохранить» green once the canvas holds
## the picture, the cross asking a second tap over changes; the grid beside the rest on a wide screen.
## A canvas comes from the workbench painted with its picture (`canvas.picture`).
## Woven rugs (backlog 2г item 25): canvases that lie on the floor, woven with a pattern at the loom; an old
## rug (dyed or not) gets its pattern in its dye; a bare one keeps a ";"; tapped onto the side of a wall in the
## build mode it hangs there, and taken down it is the rug again with its pattern.
## Photos (backlog 2аг line 11): a picture of the photo mode put on a clean canvas of the bag for three dyes, in colours of
## its own; none of them painted by hand; the photo shrunk to the canvas's points, the largest fitting a slot's text.
## Books of one's own (backlog 2г item 27): a blank book written becomes a book by its writer, its title and
## text made safe and cut, its page's new dyes paid; only the writer changes it; on a bookcase it is read by
## anyone, set and taken where one may build, saved with it and given back when the bookcase is taken up.
## Notes of one's own (backlog 2о item 4): a blank note written becomes a note signed by its writer, its words
## made safe and cut; only the writer changes it; lying on the ground it is left by the feet and taken by a tap;
## it hangs on a wall or a tree trunk with its words, taken down by its writer or whoever may build there.
## Team banners (backlog 2г item 26): canvases on poles that neither hang nor lie (and a small one on a wall),
## made bare at the workbench; set down only on land claimed.
## The carved pole (backlog 2ad item 5): its beasts read, written and made safe; as high as they are, not cut higher
## under a roof; taken up and set down with them; its window picks them and asks the server.

const PoleWindow := preload("res://src/client/ui/things/pole_window.gd")
const Statues := preload("res://src/shared/game/people/statues.gd")
const StatueModel := preload("res://src/client/view/models/statue_model.gd")
const StatueWindow := preload("res://src/client/ui/things/statue_window.gd")
const PoleModel := preload("res://src/client/view/models/pole_model.gd")
const VoxelShade := preload("res://src/client/view/models/voxel_shade.gd")
const PictureGrid := preload("res://src/client/ui/things/picture_grid.gd")
const RoomView := preload("res://src/client/ui/things/room_view.gd")
const PaintWindow := preload("res://src/client/ui/things/paint_window.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const PhotoPrint := preload("res://src/shared/game/people/photo_print.gd")
const PhotoPoints := preload("res://src/client/ui/photo/photo_points.gd")
const PhotoWindow := preload("res://src/client/ui/photo/photo_window.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Books := preload("res://src/shared/game/people/books.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")


## One who writes: a player's number and name (Books.write reads them).
class Writer extends Who:
	var id := 3
	var player_name := "Мира"
const Territory := preload("res://src/shared/game/people/territory.gd")
const Teams := preload("res://src/shared/game/people/teams.gd")


func run() -> void:
	_test_text()
	_test_write_and_turn()
	_test_wall()
	_test_taken_up()
	_test_pole()
	_test_pole_window()
	_test_statue()
	_test_statue_window()
	_test_picture_text()
	_test_canvas_on_wall()
	_test_paint()
	_test_photo()
	_test_photo_points()
	_test_photo_window()
	_test_picture_frame()
	_test_picture_grid()
	_test_paint_window()
	_test_room_view()
	_test_made_painted()
	_test_rugs()
	_test_rug_on_wall()
	_test_book_write()
	_test_book_copy()
	_test_note_write()
	_test_note_lying()
	_test_note_hung()
	_test_note_board()
	_test_bookcase()
	_test_guest_book()
	_test_banners()


func _test_text() -> void:
	_check(Placed.sign_text("tools:sign", "раз\nдва\nтри\nчетыре") == "раз\nдва\nтри", "a sign keeps its three lines, no more")
	_check(Placed.sign_text("tools:sign", "x".repeat(50)) == "x".repeat(20), "a line is cut to the sign's width")
	_check(Placed.sign_text("tools:signpost", "[tg.workshop.what]\nК озеру, 120 шагов на север") == "[tg.workshop.what]\nК озеру, 120 шаг",
		"a line that is a key longer than the sign's width stays whole, a written one is cut")
	_check(Placed.sign_text("tools:signpost", "[tg.furnish]\n[tg.furnish.what") == "[tg.furnish]\n[tg.furnish.what]"
		and Placed.sign_text("tools:signpost", "[tg.workshop.wha") == "[tg.workshop.what]", "a key an older save cut is whole again")
	_check(Placed.sign_text("tools:signpost", "[no.such.key.at_") == "[no.such.key.at_" and Placed.sign_text("tools:signpost", "[tg.furnish.wha")
		== "[tg.furnish.wha", "what is no cut key stays as written")
	_check(Placed.sign_text("tools:sign", "a\u202eb\tc\n\n\n") == "ab c", "marks that turn text around go, a tab is a space, empty lines at the end go")
	_check(Placed.sign_text("tools:notice_board", "1\n2\n3\n4\n5\n6\n7").split("\n").size() == 6, "a board keeps six")
	_check(Placed.sign_text("tools:sign", "\n\nниз") == "\n\nниз", "empty lines before text stay")


func _test_write_and_turn() -> void:
	var w := _flat(32)
	var placed := _placed(w)
	var who := Who.new()
	who.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	who.inventory.add("tools:signpost", 1)
	_check(placed.put_at(who, "tools:signpost", Vector3i(10, 1, 10), 40), "a signpost is set down")
	var e: Dictionary = placed.things[-1]
	_check(Placed.is_sign(e) and Placed.is_part(e) and e.get("text", "x") == "", "a sign, a part of a house, blank")
	var heard := []
	placed.added.connect(func(x: Dictionary) -> void: heard.append(x))
	_check(placed.write(who, e, "К озеру\nидти долго\nи ещё"), "written")
	e = placed.at(e.cell)
	_check(e.text == "К озеру\nидти долго" and heard.size() == 1, "two lines kept, the copies hear of it as a thing set down: %s" % [e.text])
	var turn: int = e.turn
	_check(placed.turn_sign(who, e), "turned")
	e = placed.at(e.cell)
	_check(e.turn == (turn + 1) % 4 and e.text == "К озеру\nидти долго", "a quarter on, the text kept")
	var again := _placed(w)
	again.from_list(placed.to_list())
	_check(again.things.size() == 1 and again.things[0].text == e.text and again.things[0].turn == e.turn, "saved and loaded with its text")


func _test_wall() -> void:
	var w := _flat(32)
	for x in range(8, 13):
		for y in range(1, 4):
			w.set_cell(x, y, 9, Mat.STONE)
	var placed := _placed(w)
	var who := Who.new()
	who.position = Vector3(20.5, 1.0, 22.5) * WorldData.CELL
	who.inventory.add("tools:notice_board", 2)
	_check(not placed.put_at(who, "tools:notice_board", Vector3i(20, 1, 20), 40), "a board is not set down on open ground")
	who.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	_check(placed.put_at(who, "tools:notice_board", Vector3i(10, 1, 10), 40), "a board hangs on a wall")
	var e: Dictionary = placed.things[-1]
	_check(e.cell.z == 10 and e.turn == 0, "in front of it, its back to the wall to the north: %s %d" % [e.cell, e.turn])
	_check(not placed.turn_sign(who, e), "a board on a wall is not turned")


const POLE := "tools:carved_pole"


func _test_pole() -> void:
	const Carvings := Placed.Carvings
	_check(Carvings.read(POLE, "") == {"beasts": ["bear", "wolf", "owl"], "painted": true}, "a pole as made: its first beasts, painted")
	_check(Carvings.clean(POLE, "owl,dog,hare,fox,bear|plain") == "owl,hare,fox|plain" and Carvings.clean(POLE, "") == ""
		and Carvings.clean("tools:sign", "owl") == "", "only beasts it has, no more than fit")
	for beast: String in Carvings.beasts(POLE):
		_check(Carvings.title(POLE, beast).begins_with("[tools.carvings."), "%s has a name" % beast)
		for painted in [true, false]:
			var m = PoleModel.carved(POLE, Carvings.write([beast], painted))
			_check(m != null and m.voxels.keys().any(func(v: Vector3i) -> bool: return v.y >= 10), "%s has a model, painted %s" % [beast, painted])
	for tile: Vector2i in VoxelShade.floor_of(PoleModel.carved(POLE, "deer,eagle,owl")):
		_check(maxi(absi(tile.x), absi(tile.y)) <= 1, "its shade on the floor stays within a cell of it, wings and all: %s" % tile)
	var w := _flat(32)
	var placed := _placed(w)
	var who := Who.new()
	who.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	who.inventory.add(POLE, 1)
	_check(placed.put_at(who, POLE, Vector3i(10, 1, 10), 40), "a pole is set down")
	var e: Dictionary = placed.things[-1]
	_check(placed.carve(who, e, "fox|plain"), "carved")
	e = placed.at(e.cell)
	var top := func() -> float:
		var high := 0.0
		for b: AABB in placed.boxes_of(placed.at(e.cell)):
			high = maxf(high, b.end.y)
		return high
	var low: float = top.call()
	w.set_cell(e.cell.x, e.cell.y + 3, e.cell.z, Mat.STONE)
	_check(e.text == "fox|plain" and not placed.carve(who, e, "fox,owl,bear") and placed.at(e.cell).text == "fox|plain", "no third beast into the roof")
	w.set_cell(e.cell.x, e.cell.y + 3, e.cell.z, Mat.AIR)
	_check(placed.carve(who, e, "fox,owl,bear") and top.call() > low + 0.5, "in the open it grows, and stands in the way as high")
	e = placed.at(e.cell)
	_check(placed.take_up(who, e) and placed.things.is_empty(), "taken up")
	var slot := -1
	for i in who.inventory.slots.size():
		if Inventory.text_of(who.inventory.slots[i]) == "fox,owl,bear":
			slot = i
	_check(slot >= 0 and placed.put_from_bag(who, POLE, slot, 40) and placed.things[-1].get("text", "") == "fox,owl,bear", "and set down with its beasts")


class PoleThings:
	var text := ""

	func by_key(_cell: Vector3i) -> Dictionary:
		return {"text": text}


class PoleGame:
	var land = null
	var placed := PoleThings.new()
	var net := Net.new()


class NoLand:
	func may_build_on(_cell: Vector3i) -> bool:
		return false


func _test_pole_window() -> void:
	for screen: Vector2 in [Vector2(400, 869), Vector2(869, 400)]:
		var game := PoleGame.new()
		game.placed.text = "fox,owl"
		var host := Control.new()
		host.size = screen
		var w = PoleWindow.new(game, {"cell": Vector3i(3, 1, 4), "item": POLE, "text": "fox,owl"})
		host.add_child(w)
		w._ready()
		_check(w.count == 2 and w.tiers.size() == 3 and w.text() == "fox,owl" and w._picture.texture != null and w.rows.text_of(0) == "2"
			and w.rows.text_of(3) != "", "the pole as it stands, with its picture and its words")
		w.rows.step(0, 1)
		w.rows.step(4, -1)
		_check(w.text() == "fox,owl,%s|plain" % w.tiers[2], "a beast more, bare wood: %s" % w.text())
		w.save()
		_check(game.net.asked == [[Protocol.CARVE, [Vector3i(3, 1, 4), "fox,owl,%s|plain" % w.tiers[2]]]] and w.is_queued_for_deletion(),
			"asks the server and closes")
		host.free()
	var other := PoleGame.new()
	other.land = NoLand.new()
	var look := Control.new()
	look.size = Vector2(400, 869)
	var only = PoleWindow.new(other, {"cell": Vector3i(3, 1, 4), "item": POLE, "text": ""})
	look.add_child(only)
	only._ready()
	_check(only.rows.rows.is_empty() and only._picture.texture != null, "on another's land one only looks")
	look.free()


const STATUE := "tools:stone_statue"


func _test_statue() -> void:
	var beasts := Statues.beasts()
	_check(beasts.size() > 50 and "animals:bear" in beasts and "animals:owl" in beasts and not "animals:bear_cub" in beasts and not "animals:perch" in beasts
		and not "animals:scorpion" in beasts and not "core:human" in beasts, "grown beasts and birds are cut, no young, fish or crawlers: %d" % beasts.size())
	for id: String in beasts:
		var text := Statues.write(id, "moss")
		var item := Statues.item_for(STATUE, text)
		for facing in [false, true]:
			var top := 0
			for p: Vector3i in StatueModel.cut(item, text, facing).voxels:
				top = maxi(top, p.y)
			_check(top + 1 >= Statues.TALL - 6 and top < 64, "%s stands on its plinth, facing %s: %d" % [id, facing, top])
		_check(Statues.title(id).begins_with("["), "%s has a name" % id)
	_check(Statues.clean("animals:bear|gold") == "animals:bear|grey" and Statues.clean("res://x|moss") == "" and Statues.clean("animals:perch") == ""
		and Placed.Carvings.clean(STATUE, "animals:owl|basalt") == "animals:owl|basalt", "only beasts there are, in one of three stones")
	_check(Statues.item_for(STATUE, "") == STATUE and Statues.item_for(STATUE, "animals:owl") == STATUE
		and Statues.item_for(STATUE, "animals:wolf") == STATUE + "_medium" and Statues.item_for(STATUE + "_medium", "animals:bear") == STATUE + "_large"
		and Statues.item_for(STATUE + "_large", "animals:owl") == STATUE, "a longer beast takes more cells")
	var w := _flat(40)
	var placed := _placed(w)
	var who := Who.new()
	who.position = Vector3(12.5, 1.0, 14.5) * WorldData.CELL
	who.inventory.add(STATUE, 1)
	_check(placed.put_at(who, STATUE, Vector3i(12, 1, 11), 40), "a block is set down")
	var e: Dictionary = placed.things[-1]
	var cells := func() -> int: return placed.cells_of(placed.things[-1]).size()
	_check(e.item == STATUE and cells.call() == 4, "on two cells by two")
	var met := ["animals:bear", "animals:owl"]
	_check(not placed.carve(who, e, "animals:wolf|grey", met) and placed.things[-1].get("text", "") == "", "a beast not met is not cut")
	_check(placed.carve(who, e, "animals:bear|moss", met), "one met is")
	e = placed.things[-1]
	_check(placed.things.size() == 1 and e.item == STATUE + "_large" and e.text == "animals:bear|moss" and cells.call() == 8, "it takes four cells by two")
	_check(placed.carve(who, e, "animals:bear|basalt", []) and placed.things[-1].text == "animals:bear|basalt", "the beast it is may have another stone")
	_check(placed.carve(who, placed.things[-1], "animals:owl|grey", met) and placed.things[-1].item == STATUE and cells.call() == 4, "a small one gives them back")
	e = placed.things[-1]
	for x in [e.cell.x - 1, e.cell.x + 2]:
		for z in [e.cell.z, e.cell.z + 1]:
			w.set_cell(x, 1, z, Mat.STONE)
	_check(not placed.carve(who, e, "animals:bear|grey", met) and placed.things.size() == 1 and placed.things[-1].text == "animals:owl|grey"
		and placed.things[-1].cell == e.cell, "with no room it stays as it was")
	for x in [e.cell.x - 1, e.cell.x + 2]:
		for z in [e.cell.z, e.cell.z + 1]:
			w.set_cell(x, 1, z, Mat.AIR)
	_check(placed.carve(who, placed.things[-1], "animals:bear|grey", met) and placed.take_up(who, placed.things[-1]) and placed.things.is_empty(), "taken up")
	_check(who.inventory.count(STATUE) == 1 and who.inventory.count(STATUE + "_large") == 0 and Placed.first_text(who.inventory, STATUE) == "animals:bear|grey",
		"the same thing in the bag, its beast kept")
	_check(placed.put_at(who, STATUE, Vector3i(12, 1, 11), 40) and placed.things[-1].item == STATUE + "_large" and placed.things[-1].text == "animals:bear|grey",
		"set down again on as many cells as its beast takes")


class Reader:
	func creature_ids() -> Array:
		return ["animals:owl", "animals:bear"]


class StatueGame extends PoleGame:
	var workshop := {"knowledge": Reader.new()}


func _test_statue_window() -> void:
	for screen: Vector2 in [Vector2(400, 869), Vector2(869, 400)]:
		var game := StatueGame.new()
		var host := Control.new()
		host.size = screen
		var w = StatueWindow.new(game, {"cell": Vector3i(3, 1, 4), "item": STATUE, "text": ""})
		host.add_child(w)
		w._ready()
		w.layout(screen)
		_check(w.beasts.slice(0, 2) == ["animals:bear", "animals:owl"] or w.beasts.slice(0, 2) == ["animals:owl", "animals:bear"], "those met come first")
		_check(w._done.disabled and w.panel.get_combined_minimum_size().y <= screen.y, "nothing is picked yet; it fits the screen %s: %s" % [screen, w.panel.get_combined_minimum_size()])
		w.pick("animals:wolf")
		_check(w.beast == "", "one not met is not picked")
		w.pick("animals:bear")
		w.rows.step(0, 1)
		_check(w.text() == "animals:bear|moss" and not w._done.disabled, "the bear in mossy stone: %s" % w.text())
		while not w._to_draw.is_empty():
			w._process(0.0)
		w.save()
		_check(game.net.asked == [[Protocol.CARVE, [Vector3i(3, 1, 4), "animals:bear|moss"]]] and w.is_queued_for_deletion(), "asks the server and closes")
		host.free()
	var other := StatueGame.new()
	other.land = NoLand.new()
	other.placed.text = "animals:wolf|grey"
	var look := Control.new()
	look.size = Vector2(400, 869)
	var only = StatueWindow.new(other, {"cell": Vector3i(3, 1, 4), "item": STATUE + "_medium", "text": "animals:wolf|grey"})
	look.add_child(only)
	only._ready()
	_check(only.rows.rows.is_empty() and only._grid == null and only._picture.texture != null, "on another's land one only looks")
	look.free()


func _test_taken_up() -> void:
	var w := _flat(32)
	var placed := _placed(w)
	var who := Who.new()
	who.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	who.inventory.add("tools:sign", 2)
	_check(placed.put_at(who, "tools:sign", Vector3i(10, 1, 10), 40), "a sign is set down")
	var e: Dictionary = placed.things[-1]
	placed.write(who, e, "Дом\nрыбака")
	e = placed.at(e.cell)
	_check(placed.take_up(who, e) and placed.things.is_empty(), "taken up")
	var inv: Inventory = who.inventory
	var written := -1
	for i in inv.slots.size():
		if inv.slots[i] != null and Inventory.text_of(inv.slots[i]) != "":
			written = i
	_check(written >= 0 and Inventory.text_of(inv.slots[written]) == "Дом\nрыбака" and inv.slots[written][1] == 1,
		"the written one lies apart from the blank one, with its words: %s" % [inv.slots])
	_check(inv.count("tools:sign") == 2, "both in the bag")
	var copy := Inventory.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	_check(Inventory.text_of(copy.slots[written]) == "Дом\nрыбака", "the words are saved with the bag")
	var data: Variant = Inventory.drop_data(inv.slots[written])
	_check(data is Dictionary and data.get("text", "") == "Дом\nрыбака", "and lie on the ground with it")
	var chest := Inventory.new(4)
	_check(inv.move_slot(written, chest) == 1 and Inventory.text_of(chest.slots[0]) == "Дом\nрыбака", "and go into a chest with it")
	chest.move_slot(0, inv)
	inv.sort("kind")
	_check(inv.count("tools:sign") == 2 and inv.slots.any(func(s) -> bool: return Inventory.text_of(s) == "Дом\nрыбака"),
		"sorting keeps the written one whole")
	var slot := -1
	for i in inv.slots.size():
		if Inventory.text_of(inv.slots[i]) != "":
			slot = i
	_check(placed.put_from_bag(who, "tools:sign", slot, 40), "set down again from its slot")
	_check(placed.things[-1].get("text", "") == "Дом\nрыбака", "it says what it said: %s" % [placed.things[-1].get("text", "")])


## A picture of `dyes` with the points `points` given (the rest bare) on canvas `item`.
func _picture(item: String, dyes: Array, points: Dictionary) -> String:
	var size := Picture.size_of(item)
	var bytes := PackedByteArray()
	bytes.resize(size.x * size.y)
	for i: int in points:
		bytes[i] = points[i]
	return Picture.write(PackedStringArray(dyes), bytes)


func _test_picture_text() -> void:
	_check(Picture.size_of("tools:canvas_wide") == Vector2i(32, 16) and Picture.size_of("tools:sign") == Vector2i.ZERO,
		"a canvas has its points across and down, a sign none")
	var text := _picture("tools:canvas_small", ["plants:dye_red", "plants:dye_blue", "plants:dye_green"], {0: 2, 17: 6, 255: 4})
	_check(text == "plants:dye_red,plants:dye_blue;2" + ".".repeat(16) + "6" + ".".repeat(237) + "4",
		"a picture names the dyes it uses, a letter a point: %s" % [text])
	var r := Picture.read("tools:canvas_small", text)
	_check(r.points.size() == 256 and r.points[0] == 2 and r.points[17] == 6 and r.points[255] == 4 and r.points[1] == 0,
		"read back point by point")
	_check(Picture.dyes_used("tools:canvas_small", text) == PackedStringArray(["plants:dye_red", "plants:dye_blue"]), "the dyes it paints with")
	_check(Picture.clean("tools:canvas_small", text) == text and Placed.sign_text("tools:canvas_small", text) == text,
		"a good picture stays as it is")
	_check(Picture.clean("tools:canvas_small", "plants:dye_red;2\u202e!z") == "plants:dye_red;2" + ".".repeat(255),
		"letters that are no point and points of no dye named are bare")
	_check(Picture.clean("tools:canvas_small", "plants:dye_red;" + "2".repeat(400)).length() == "plants:dye_red;".length() + 256,
		"a picture is cut to its canvas")
	_check(Picture.clean("tools:canvas_small", "plants:dye_nothing;" + "2".repeat(256)) == "" and Picture.clean("tools:sign", text) == "",
		"a dye there is not leaves its points bare; a sign holds no picture")


func _test_canvas_on_wall() -> void:
	var w := _flat(32)
	for x in range(6, 16):
		for y in range(1, 4):
			w.set_cell(x, y, 9, Mat.STONE)
	var placed := _placed(w)
	var who := Who.new()
	who.position = Vector3(20.5, 1.0, 22.5) * WorldData.CELL
	who.inventory.add("tools:canvas_wide", 2)
	_check(not placed.put_at(who, "tools:canvas_wide", Vector3i(20, 1, 20), 40), "a canvas is not set down on open ground")
	who.position = Vector3(10.5, 1.0, 13.5) * WorldData.CELL
	_check(placed.put_at(who, "tools:canvas_wide", Vector3i(10, 1, 10), 40), "a wide canvas hangs on a wall")
	var e: Dictionary = placed.things[-1]
	var cells: Array = placed.cells_of(e)
	_check(e.turn == 0 and cells.size() == 4 and cells.all(func(c: Vector3i) -> bool: return c.z == 10),
		"along the wall, its back to it to the north, four cells wide: %s %d %s" % [e.cell, e.turn, cells])
	who.position = Vector3(9.5, 1.0, 14.5) * WorldData.CELL
	who.facing = Vector2i(-1, 0)
	for z in range(6, 16):
		for y in range(1, 4):
			w.set_cell(5, y, z, Mat.STONE)
	_check(placed.put_at(who, "tools:canvas_wide", Vector3i(6, 1, 13), 40), "and on a wall to the west")
	e = placed.things[-1]
	cells = placed.cells_of(e)
	_check(e.turn == 3 and cells.size() == 4 and cells.all(func(c: Vector3i) -> bool: return c.x == 6),
		"its back to that wall, along it: %s %d %s" % [e.cell, e.turn, cells])
	_check(Placed.is_canvas(e) and not Placed.is_sign(e) and e.get("text", "x") == "", "a canvas, bare")


func _test_paint() -> void:
	var w := _flat(32)
	var placed := _placed(w)
	var who := Who.new()
	who.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	var e: Dictionary = placed.put("tools:canvas_small", Vector3i(10, 1, 10))
	var red := _picture("tools:canvas_small", ["plants:dye_red"], {0: 1, 1: 2, 2: 3})
	_check(not placed.paint(who, e, red) and placed.at(e.cell).get("text", "") == "" and who.said.size() == 1,
		"no dye in the bag: nothing is painted, and they are told which: %s" % [who.said])
	who.inventory.add("plants:dye_red", 2)
	who.inventory.add("plants:dye_blue", 1)
	_check(placed.paint(who, e, red) and placed.at(e.cell).text == red and who.inventory.count("plants:dye_red") == 1,
		"painted in three shades of red: one portion of it")
	e = placed.at(e.cell)
	var more := _picture("tools:canvas_small", ["plants:dye_red", "plants:dye_blue"], {0: 3, 5: 4})
	_check(placed.paint(who, e, more) and who.inventory.count("plants:dye_red") == 1 and who.inventory.count("plants:dye_blue") == 0,
		"painted again: only the new colour is paid")
	e = placed.at(e.cell)
	_check(not placed.paint(who, e, _picture("tools:canvas_small", ["plants:dye_green"], {9: 1})) and placed.at(e.cell).text == more,
		"without the new dye the picture stays")
	var again := _placed(w)
	again.from_list(placed.to_list())
	_check(again.things.size() == 1 and again.things[0].text == more, "saved and loaded with its picture")
	who.inventory.add("tools:canvas_small", 1)
	_check(placed.take_up(who, e) and placed.things.is_empty(), "taken down")
	var slot := -1
	for i in who.inventory.slots.size():
		if Inventory.text_of(who.inventory.slots[i]) == more:
			slot = i
	_check(slot >= 0 and who.inventory.count("tools:canvas_small") == 2, "the painting lies apart from the bare canvas, with its picture")
	var copy := Inventory.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(who.inventory.to_dict())))
	_check(Inventory.text_of(copy.slots[slot]) == more, "the picture is saved with the bag")
	_check(Placed.sign_text("tools:canvas_large", "x".repeat(Inventory.TEXT_MOST)) == "" and Picture.MOST_TEXT <= Inventory.TEXT_MOST,
		"a bag keeps the largest picture whole")


func _test_photo() -> void:
	var item := "tools:canvas_small"
	var ink := "#" + "102030" + "405060" + "708090"
	var photo := ink + ";" + "123".repeat(85) + "1"
	_check(Picture.clean(item, photo) == photo and Picture.is_photo(photo) and Picture.colour_of(2, [ink], Color.WHITE) == Color("#405060"),
		"a photo keeps colours of its own")
	_check(Picture.clean("tools:banner", photo.left(20) + "1".repeat(192)) == "" and Picture.clean("tools:rug", photo) == ";",
		"neither a banner nor a rug takes one")
	_check(Picture.clean(item, ink + ",plants:dye_red;" + "14".repeat(128)) == ink + ";" + "1.".repeat(128)
		and Picture.clean(item, "plants:dye_red," + ink + ";" + "14".repeat(128)) == "plants:dye_red;" + "1.".repeat(128),
		"dyes and colours of one's own are never on one picture")
	for bad: String in ["#", "#10203", "#10203040506070809g", "#1020304050607080901", "#+02030405060708090"]:
		_check(Picture.clean(item, bad + ";" + "1".repeat(256)) == "", "no colours: %s" % bad)
	var who := Who.new()
	var made := Picture.made(item)
	who.inventory.add(item, 2, 0, null, Inventory.NORMAL, made)
	_check(PhotoPrint.slot_of(who.inventory, item) == 0 and PhotoPrint.clean_of(who.inventory, item) == 2, "a canvas from the workbench takes a photo")
	_check(not PhotoPrint.put(who, 0, photo) and who.said.size() == 1 and who.inventory.count(item) == 2, "without the dyes nothing changes, and they are told")
	for dye: String in ["plants:dye_red", "plants:dye_yellow", "plants:dye_blue"]:
		who.inventory.add(dye, 2)
	_check(not PhotoPrint.put(who, 0, "plants:dye_red;1") and not PhotoPrint.put(who, 0, "") and not PhotoPrint.put(who, 1, photo)
		and not PhotoPrint.put(who, -1, photo) and who.inventory.count("plants:dye_red") == 2, "no photo, or no canvas in the slot")
	_check(PhotoPrint.put(who, 0, photo) and who.inventory.count("plants:dye_red") == 1 and who.inventory.count("plants:dye_blue") == 1
		and PhotoPrint.clean_of(who.inventory, item) == 1 and who.inventory.count(item) == 2, "one canvas of the stack becomes the picture, a portion of each dye paid")
	var at := -1
	for i in who.inventory.slots.size():
		if Inventory.text_of(who.inventory.slots[i]) == photo:
			at = i
	_check(at >= 0 and not PhotoPrint.put(who, at, photo), "a canvas with a photo takes no other")
	var painted := _picture(item, ["plants:dye_red"], {3: 1})
	who.inventory.add(item, 1, 0, null, Inventory.NORMAL, painted)
	_check(not Picture.untouched(item, painted) and Picture.untouched(item, "") and PhotoPrint.clean_of(who.inventory, item) == 1,
		"nor one painted by hand")
	var placed := _placed(_flat(32))
	who.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	var e: Dictionary = placed.put(item, Vector3i(10, 1, 10))
	_check(not placed.paint(who, e, photo) and placed.at(e.cell).get("text", "") == "", "a photo's colours are not painted on a hung canvas")
	var hung: Dictionary = placed.put(item, Vector3i(14, 1, 10), {"text": photo})
	_check(hung.text == photo and placed.paint(who, hung, photo + ";2") and placed.at(hung.cell).text == photo + ";2", "a hung photo changes its frame")
	_check(placed.paint(who, placed.at(hung.cell), "") and placed.at(hung.cell).get("text", "") == "", "and is wiped off")


func _test_photo_points() -> void:
	var photo := Image.create(240, 520, false, Image.FORMAT_RGB8)
	for y in 520:
		for x in 240:
			photo.set_pixel(x, y, Color(x / 240.0, y / 520.0, fposmod((x * 7 + y * 3) / 97.0, 1.0)))
	photo.fill_rect(Rect2i(118, 258, 4, 4), Color.WHITE)
	for item: String in ["tools:canvas_huge", "tools:canvas_upright", "tools:canvas_mini"]:
		var points := Picture.size_of(item)
		var steps := PhotoPoints.steps(photo, points)
		_check(steps[0] == 1.0 and is_equal_approx(steps[-1], minf(240.0 / points.x, 520.0 / points.y)), "from a pixel a point to the whole photo: %s" % [steps])
		for step in steps:
			var img := PhotoPoints.cut(photo, points, step, Vector2(2.0, -1.0))
			var text := PhotoPoints.text_of(img, 7)
			_check(img.get_size() == points and text.length() <= Picture.MOST_TEXT and Picture.read(item, text).points.count(0) == 0
				and Picture.clean(item, text).length() == text.length(), "%s at %s: every point has a colour, the text fits (%d)" % [item, step, text.length()])
	var near := PhotoPoints.cut(photo, Vector2i(32, 24), 1.0, Vector2(0.5, 0.5))
	_check(near.get_pixel(16, 12) == Color.WHITE and near.get_pixel(0, 0) == photo.get_pixel(104, 248), "full size: the photo's own pixels")
	var r := Picture.read("tools:canvas_large", PhotoPoints.text_of(near))
	_check(Picture.colour_of(r.points[12 * 32 + 16], r.dyes, Color.BLACK).get_luminance() > 0.95, "a small bright thing keeps its colour")
	var plain := Image.create(8, 8, false, Image.FORMAT_RGB8)
	plain.fill(Color("#336699"))
	_check(PhotoPoints.text_of(plain) == "#336699336699336699;" + "1".repeat(64), "one colour: one ink")
	var tiny := Image.create(20, 10, false, Image.FORMAT_RGB8)
	_check(PhotoPoints.cut(tiny, Vector2i(32, 24), PhotoPoints.steps(tiny, Vector2i(32, 24))[0], Vector2(0.5, 0.5)).get_size() == Vector2i(32, 24),
		"a photo smaller than the canvas is stretched over it")


class Maker:
	var character := Who.new()


func _test_photo_window() -> void:
	var game := Maker.new()
	var host := Control.new()
	host.size = Vector2(400, 869)
	var photo := Image.create(240, 520, false, Image.FORMAT_RGB8)
	photo.fill_rect(Rect2i(0, 0, 120, 520), Color.RED)
	var inv = game.character.inventory
	for id: String in ["tools:canvas_broad", "plants:dye_red", "plants:dye_yellow"]:
		inv.add(id, 1)
	var w = PhotoWindow.new(game, photo)
	host.add_child(w)
	w._ready()
	_check(w.canvases[0] == "tools:canvas_huge" and w.item == "tools:canvas_broad" and w.canvases.size() == 10,
		"the canvases, the largest first; the one in the bag chosen: %s" % [w.canvases])
	_check(w._make.disabled, "no blue dye: nothing to press")
	inv.add("plants:dye_blue", 1)
	_check(not w._make.disabled, "the dye comes: the picture can be made")
	w.go_nearer(99)
	_check(w.step == 0 and w._nearer.disabled and not w._farther.disabled, "nearer to a pixel a point, no more")
	w._moved(Vector2(-10000, 0))
	_check(w.middle.x < 1.0 and is_equal_approx(w.middle.x, 1.0 - 24.0 / 240.0), "dragged no farther than the photo's edge")
	w.choose("tools:canvas_huge")
	_check(w.step == 0 and w._make.disabled, "another canvas as near; none of it in the bag")
	for screen: Vector2 in [Vector2(400, 869), Vector2(869, 400), Vector2(640, 360)]:
		w.layout(Kit.window_screen(screen, PhotoWindow.MARGIN))
		_check(w._parts.vertical == (screen.x < screen.y) and w.preview.custom_minimum_size.y >= 100.0, "the preview over the rest upright, beside it on a wide screen")
	w.back()
	_check(w.is_queued_for_deletion(), "shut")
	host.free()


func _test_picture_frame() -> void:
	var item := "tools:canvas_small"
	var frames := Picture.frames_of(item)
	_check(frames.size() > 2 and Picture.frame_colour(item, 2) == frames[2] and Picture.frame_colour(item, 99) == frames[0],
		"a canvas names its frame's colours; one it has not is the first")
	var text := _picture(item, ["plants:dye_red"], {0: 2})
	var r := Picture.read(item, text)
	var framed := Picture.write(r.dyes, r.points, 2)
	_check(framed == text + ";2" and Picture.read(item, framed).frame == 2 and Picture.clean(item, framed) == framed,
		"the frame is written after the points and read back: %s" % [framed.right(6)])
	_check(Picture.read(item, text).frame == 0 and Picture.clean(item, text + ";z") == text,
		"no frame or one the canvas has not: the first")
	var bare := PackedByteArray()
	bare.resize(256)
	var empty := Picture.write([], bare, 3)
	_check(empty == ";" + ".".repeat(256) + ";3" and Picture.read(item, empty).frame == 3 and Picture.dyes_used(item, empty).is_empty()
		and Picture.write([], bare) == "", "a bare canvas keeps a frame chosen, else no text")
	_check(Picture.shade_colour("plants:dye_red", 1) != Color(Items.dye_shades("plants:dye_red")[1]),
		"a dye paints a canvas in its own paint colours, not the shades it dyes things")


func _test_picture_grid() -> void:
	var g := PictureGrid.new()
	var bytes := PackedByteArray()
	bytes.resize(16 * 16)
	g.show_picture(Vector2i(16, 16), bytes, Picture.palette())
	g.ink = 5
	g.tool = PictureGrid.Tool.PAINT
	g.press(Vector2i(0, 0))
	g.drag(Vector2i(5, 0))
	g.lift(Vector2i(5, 0))
	_check(_painted(g) == 6 and g.history.size() == 1, "a drag paints every point between its touches: %d" % [_painted(g)])
	g.brush = 3
	g.press(Vector2i(8, 8))
	g.lift(Vector2i(8, 8))
	_check(_painted(g) == 15 and g.points[7 * 16 + 7] == 5 and g.points[9 * 16 + 9] == 5, "a brush 3 wide paints a square of 9")
	g.brush = 1
	g.undo()
	g.undo()
	_check(_painted(g) == 0 and g.future.size() == 2, "undone twice: bare again")
	g.redo()
	_check(_painted(g) == 6 and g.future.size() == 1, "redone once")
	g.undo()
	g.tool = PictureGrid.Tool.LINE
	g.press(Vector2i(0, 0))
	g.drag(Vector2i(15, 15))
	g.drag(Vector2i(3, 3))
	_check(_painted(g) == 4, "a line follows the finger, the one before gone: %d" % [_painted(g)])
	g.lift(Vector2i(15, 15))
	_check(_painted(g) == 16 and g.future.is_empty(), "laid down where it lifts, nothing to redo after it")
	g.undo()
	g.tool = PictureGrid.Tool.RECT
	g.press(Vector2i(2, 2))
	g.lift(Vector2i(6, 5))
	_check(_painted(g) == 14, "a rectangle's outline: %d" % [_painted(g)])
	g.undo()
	g.solid = true
	g.press(Vector2i(2, 2))
	g.lift(Vector2i(6, 5))
	_check(_painted(g) == 20, "filled: %d" % [_painted(g)])
	g.undo()
	g.tool = PictureGrid.Tool.OVAL
	g.press(Vector2i(0, 0))
	g.lift(Vector2i(8, 8))
	var oval := _painted(g)
	g.undo()
	g.solid = false
	g.press(Vector2i(0, 0))
	g.lift(Vector2i(8, 8))
	_check(oval > _painted(g) and _painted(g) > 16 and g.points[0] == 0 and g.points[4 * 16 + 4] == 0 and g.points[4] == 5,
		"an oval filled and outlined, its corners and middle bare: %d %d" % [oval, _painted(g)])
	g.tool = PictureGrid.Tool.FILL
	g.ink = 7
	g.press(Vector2i(4, 4))
	_check(g.points[4 * 16 + 4] == 7 and g.points[0] == 0 and g.points[4] == 5, "fill paints the patch inside the outline only")
	g.free()


## The points of grid `g` painted.
func _painted(g) -> int:
	var n := 0
	for p in g.points:
		if p > 0:
			n += 1
	return n


class Bag:
	func count(_id: String) -> int:
		return 1


class Body:
	var inventory := Bag.new()


class PlacedStub:
	signal added(e: Dictionary)


class Net:
	var asked := []

	func request(kind: String, args: Array) -> void:
		asked.append([kind, args])


class Game:
	var land = null
	var character := Body.new()
	var placed := PlacedStub.new()
	var net := Net.new()


## A canvas in its place: every point of its picture is a pixel of the room, by day in its own colour where it lies, by
## evening darker; a banner's cloth waves before its house.
func _test_room_view() -> void:
	var room := RoomView.new()
	for item: String in Items.IDS:
		if not Picture.is_canvas(item) or Picture.is_mosaic(item) or Items.get_item(item).get("prop", "none") == "none":
			continue
		var size := Picture.size_of(item)
		var bytes := PackedByteArray()
		bytes.resize(size.x * size.y)
		bytes.fill(2)
		var text := Picture.write(Picture.palette(), bytes, 0, item)
		room.evening = false
		room._item = ""
		room.show_canvas(item, text)
		var img := room.picture
		var c := Picture.shade_colour(Picture.palette()[0], 1)
		if not Picture.lies(item):
			c = Color(c * RoomView.FRONT, 1.0)
		var found := _pixels_of(img, c)
		if Items.get_item(item).get("banner", false):
			_check(found > size.x * size.y / 3, "%s waves before its house: %d points" % [item, found])
		else:
			# The frame's upper rail stands out a voxel and hides the row under it, as in the world.
			# The sun from the window lies over a part of a rug.
			_check(found >= size.x * (size.y - 1) * (0.75 if Picture.lies(item) else 1.0), "%s is whole in its room: %d of %d points" % [item, found, size.x * size.y])
		_check(img.get_width() == RoomView.WIDE and img.get_height() * 1.0 <= RoomView.least_for(RoomView.WIDE, item) + 8, "%s: the room's size" % item)
	room.fill(Vector2i(RoomView.WIDE * 3, 390))
	_check(room.picture.get_height() == 130, "the room takes all the height given: %d" % room.picture.get_height())
	var day := room.picture.get_pixel(3, 3).get_luminance()
	room.set_evening(true)
	_check(room.picture.get_pixel(3, 3).get_luminance() < day, "it is darker in the evening")
	for i in RoomView.WALLS.size():
		room.set_walls(i)
		_check(room.walls == i and room.pictures()[i] != null, "walls %d" % i)
	room.free()


## How many pixels of `img` are of colour `c`.
func _pixels_of(img: Image, c: Color) -> int:
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if absf(p.r - c.r) + absf(p.g - c.g) + absf(p.b - c.b) < 0.02:
				n += 1
	return n


func _test_paint_window() -> void:
	# Before the first frame, out of the tree: the window is made by hand.
	var game := Game.new()
	var host := Control.new()
	host.size = Vector2(400, 869)
	var e := {"cell": Vector3i(3, 1, 4), "item": "tools:canvas_small", "text": ""}
	var w = PaintWindow.new(game, e)
	host.add_child(w)
	w._ready()
	_check(not w.changed() and w._undo.disabled and w._redo.disabled and w.grid.ink > 0, "a bare canvas: nothing to undo, a colour at hand")
	# Out of the tree the containers do not sort again: the grid's room is checked.
	for screen: Vector2 in [Vector2(400, 869), Vector2(869, 400), Vector2(640, 360)]:
		w.layout(Kit.window_screen(screen, PaintWindow.MARGIN))
		var g: Vector2 = w.grid.custom_minimum_size
		var wide := screen.x > screen.y
		var fits := g.y <= PaintWindow.GRID_MOST if not wide else g.x + PaintWindow.WIDTH + Kit.COLUMN_GAP <= screen.x - 36 and g.y <= screen.y - 60
		_check(w._parts.vertical != wide and fits and g.x >= 16 * PaintWindow.POINT_LEAST,
			"the grid over the rest upright, beside it on a wide screen, in the room left at %s: %s" % [screen, g])
	w.layout(Kit.window_screen(Vector2(400, 869), PaintWindow.MARGIN))
	w.grid.press(Vector2i(1, 1))
	w.grid.lift(Vector2i(1, 1))
	_check(w.changed() and not w._undo.disabled and w.due().size() == 1, "a point painted: one dye to pay")
	w.back()
	_check(is_instance_valid(w) and not w.is_queued_for_deletion(), "the cross over changes asks a second tap first")
	w.set_frame(2)
	_check(w.picture_text().ends_with(";2") and w.grid.frame == Picture.frames_of(e.item)[2], "a frame chosen goes with the picture")
	w.show_room(true)
	_check(w.room.visible and not w.grid.visible and not w.tools.visible and w.room._text == w.picture_text(), "the house shows the picture in its room")
	w.set_frame(1)
	_check(w.room._text.ends_with(";1"), "a frame chosen there is seen at once")
	w.set_frame(2)
	w.show_room(false)
	_check(not w.room.visible and w.grid.visible and w.tools.visible, "the house again: the grid")
	w.save()
	var sent: String = w._sent
	_check(game.net.asked.size() == 1 and game.net.asked[0][0] == Protocol.PAINT and game.net.asked[0][1] == [e.cell, sent],
		"«Сохранить» asks the server to paint it")
	game.placed.added.emit({"cell": e.cell, "item": e.item, "text": "x"})
	_check(w._sent == sent and w.changed(), "another picture there: not saved yet")
	game.placed.added.emit({"cell": e.cell, "item": e.item, "text": sent})
	_check(w._sent == "" and not w.changed() and w.due().is_empty(), "the canvas holds it: saved, nothing more to pay")
	w.undo()
	_check(w.changed(), "undone after the save: changed again")
	w.redo()
	w.back()
	_check(w.is_queued_for_deletion(), "nothing unsaved: the cross closes it at once")
	host.free()


const CANVASES := ["tools:canvas_small", "tools:canvas_wide", "tools:canvas_tall", "tools:canvas_large",
	"tools:canvas_mini", "tools:canvas_mini_wide", "tools:canvas_mini_tall"]


func _test_made_painted() -> void:
	for id: String in CANVASES:
		var made := Picture.made(id)
		_check(made != "" and Picture.clean(id, made) == made and Picture.dyes_used(id, made).size() >= 3,
			"%s comes painted with a picture of its own size" % id)
	_check(Picture.size_of("tools:canvas_mini") == Vector2i(8, 8) and Picture.size_of("tools:canvas_mini_wide") == Vector2i(16, 8)
		and Picture.size_of("tools:canvas_mini_tall") == Vector2i(8, 16), "canvases of one cell, two across and two up")
	var w := _flat(32)
	var placed := _placed(w)
	var who := Who.new()
	who.position = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	placed.put("tools:workbench", Vector3i(12, 1, 10))
	var shop := Workshop.new(who, placed, Rules.of({"instant_craft": true}))
	who.inventory.add("materials:cloth", 1)
	who.inventory.add("materials:planks", 1)
	_check(shop.start(Crafting.get_recipe("tools:canvas_mini")) == 1, "tiny canvases started at the workbench")
	shop.update(0.01)
	var painted := 0
	for st in who.inventory.slots:
		if st != null and st[0] == "tools:canvas_mini" and Inventory.text_of(st) == Picture.made("tools:canvas_mini"):
			painted += st[1]
	_check(painted == 4, "four tiny canvases made of a cloth and a plank, painted with their picture: %d" % painted)


const RUGS := ["tools:rug", "tools:rug_mat", "tools:rug_wide", "tools:rug_large", "tools:rug_runner"]


func _test_rugs() -> void:
	for id: String in RUGS:
		var made := Picture.made(id)
		var hung := Placed.put_as(id, 0)
		_check(Picture.lies(id) and Picture.is_rug(id) and made.contains(";") and Picture.dyes_used(id, made).size() >= 2
			and hung != id and not Picture.lies(hung) and Picture.is_rug(hung) and Picture.size_of(hung) == Picture.size_of(id)
			and Placed.taken_down_as(hung) == id and Placed.put_as(id, -1) == id,
			"%s lies on the floor woven with a pattern, and hangs on a wall as %s" % [id, hung])
		var r := Crafting.get_recipe(id)
		_check(not r.is_empty() and Items.get_item(r.at).id == "tools:loom", "%s is woven on the loom" % id)
	_check(Picture.size_of("tools:rug_mat") == Vector2i(16, 8) and Picture.size_of("tools:rug") == Vector2i(16, 16),
		"the little rug is two cells by one, the rug two by two")
	_check(Picture.clean("tools:rug", "") == Picture.made("tools:rug"), "an old rug gets its pattern")
	var green := Picture.clean("tools:rug", "plants:dye_green")
	_check(Picture.dyes_used("tools:rug", green).has("plants:dye_green") and not Picture.dyes_used("tools:rug", green).has("plants:dye_red")
		and Picture.read("tools:rug", green).points == Picture.read("tools:rug", Picture.made("tools:rug")).points,
		"an old rug dyed in a vat keeps its colour in the pattern: %s" % [Picture.dyes_used("tools:rug", green)])
	_check(Picture.clean("tools:rug", ";" + ".".repeat(256)) == ";" and Picture.clean("tools:rug", ";") == ";"
		and Picture.clean("tools:canvas_small", "") == "", "a rug woven bare keeps a \";\", a canvas stays empty")
	var canvas: Dictionary = Items.get_item("tools:rug").canvas
	var pattern: String = canvas.picture
	canvas.picture = "plants:dye_nothing;" + "2".repeat(256)
	_check(Picture.clean("tools:rug", "") == ";", "an old rug whose pattern's dyes are gone is bare")
	canvas.picture = pattern
	var w := _flat(32)
	var placed := _placed(w)
	var e: Dictionary = placed.put("tools:rug", Vector3i(10, 1, 10), {"text": "plants:dye_blue"})
	_check(Placed.is_canvas(e) and Picture.dyes_used(e.item, e.text).has("plants:dye_blue") and placed.cells_of(e).size() == 4,
		"an old dyed rug set down from a save: a canvas of four cells, its pattern in its dye")


func _test_rug_on_wall() -> void:
	var w := _flat(32)
	for x in range(6, 16):
		for y in range(1, 4):
			w.set_cell(x, y, 9, Mat.STONE)
	var placed := _placed(w)
	var who := Who.new()
	who.position = Vector3(10.5, 1.0, 13.5) * WorldData.CELL
	var made := Picture.made("tools:rug_wide")
	who.inventory.add("tools:rug_wide", 1, 0, {}, Inventory.NORMAL, made)
	_check(placed.put_at(who, "tools:rug_wide", Vector3i(10, 1, 10), 40, 0, false, 2), "a rug tapped onto the side of a wall")
	var e: Dictionary = placed.things[-1]
	var cells: Array = placed.cells_of(e)
	_check(e.item == "tools:rug_wide_hung" and e.text == made and who.inventory.count("tools:rug_wide") == 0
		and cells.all(func(c: Vector3i) -> bool: return c.z == 10),
		"hangs on it with its pattern, along the wall: %s %s" % [e.item, cells])
	_check(placed.take_up(who, e) and placed.things.is_empty() and who.inventory.count("tools:rug_wide") == 1
		and who.inventory.count("tools:rug_wide_hung") == 0, "taken down it is the rug again")
	var slot := -1
	for i in who.inventory.slots.size():
		if who.inventory.slots[i] != null and who.inventory.slots[i][0] == "tools:rug_wide":
			slot = i
	_check(slot >= 0 and Inventory.text_of(who.inventory.slots[slot]) == made, "with its pattern")
	who.position = Vector3(20.5, 1.0, 22.5) * WorldData.CELL
	_check(placed.put_at(who, "tools:rug_wide", Vector3i(20, 1, 20), 40) and placed.things[-1].item == "tools:rug_wide",
		"tapped onto the floor it lies there")
func _test_book_write() -> void:
	var who := Writer.new()
	who.inventory.add("tools:blank_book", 1, 0, null, Inventory.NORMAL, "plants:dye_red")
	var i := 0
	_check(Books.is_blank(who.inventory.slots[i][0]) and Books.cover_of(who.inventory.slots[i]) == "plants:dye_red",
		"a blank book, its cover dyed red")
	var page := _picture("tools:book", ["plants:dye_blue"], {0: 2, 30: 2})
	_check(not Books.write(who, i, "Клад", "текст", page) and Books.is_blank(who.inventory.slots[i][0]) and who.said.size() == 1,
		"no blue dye in the bag: the book stays blank, and they are told: %s" % [who.said])
	who.inventory.add("plants:dye_blue", 2)
	_check(Books.write(who, i, "Клад\u202e у реки" + "!".repeat(40), "Иди\tна юг\n\nтри камня\n\n\n", page), "written")
	var s = who.inventory.slots[i]
	var b := Books.read(Inventory.text_of(s))
	_check(Books.is_book(s[0]) and b.title == "Клад у реки" + "!".repeat(Books.TITLE_MOST - 11) and Books.text_of(b) == "Иди на юг\n\nтри камня" and Books.parts_of(b).size() == 1
		and b.author == "Мира" and b.by == 3 and b.cover == "plants:dye_red" and b.picture == page
		and who.inventory.count("plants:dye_blue") == 1, "a book by its writer, made safe and cut, the cover kept, the blue paid: %s" % [b])
	_check(Books.write(who, i, "Клад", "x".repeat(5000), page) and Books.text_of(Books.read(Inventory.text_of(who.inventory.slots[i]))).length() == Books.BODY_MOST
		and who.inventory.count("plants:dye_blue") == 1, "written again: the text cut to its most, the same page paid nothing")
	Books.write(who, i, "Клад", "Иди на юг", page)
	var other := Writer.new()
	other.id = 5
	other.player_name = "Лёва"
	other.inventory.slots[0] = who.inventory.slots[i].duplicate()
	var b2 := {}
	if Books.write(other, 0, "Моё", "Был там — пусто", "") and Books.write(other, 0, "Моё", "Был там — пусто!", ""):
		b2 = Books.read(Inventory.text_of(other.inventory.slots[0]))
	var parts := Books.parts_of(b2) if not b2.is_empty() else []
	_check(b2.get("title") == "Клад" and b2.get("by") == 3 and b2.get("author") == "Мира" and b2.get("picture") == page
		and parts.size() == 2 and parts[0].text == "Иди на юг" and parts[1] == {"by": 5, "author": "Лёва", "text": "Был там — пусто!"},
		"another player holding it adds a part of their own and changes only it; not the title nor the cover: %s" % [parts])
	_check(Books.write(other, 0, "", "", "", [3]) and Books.parts_of(Books.read(Inventory.text_of(other.inventory.slots[0]))).size() == 1,
		"they take their own part away, never the author's")
	other.inventory.slots[0] = who.inventory.slots[i].duplicate()
	Books.write(other, 0, "", "Был там", "")
	who.inventory.slots[i] = other.inventory.slots[0].duplicate()
	var b3 := {}
	if Books.write(who, i, "Клад", "Иди на юг", page, [5]):
		b3 = Books.read(Inventory.text_of(who.inventory.slots[i]))
	_check(Books.parts_of(b3).size() == 1 and Books.text_of(b3) == "Иди на юг", "the author takes another's part away")
	_check(Books.write(who, i, "Клад", "Иди на юг", page, [], "plants:dye_blue")
		and Books.cover_of(who.inventory.slots[i]) == "plants:dye_blue" and who.inventory.count("plants:dye_blue") == 1,
		"the author recolours the cover, free as a painting's frame")
	other.inventory.slots[0] = who.inventory.slots[i].duplicate()
	Books.write(other, 0, "", "Был там", "", [], "plants:dye_red")
	_check(Books.cover_of(other.inventory.slots[0]) == "plants:dye_blue", "another writer does not")
	var full := Writer.new()
	var many: Array = []
	for n in Books.PARTS_MOST:
		many.append({"by": 10 + n, "author": "x", "text": "y"})
	full.inventory.slots[0] = Inventory.stack("tools:book", 1, 0, null, Inventory.NORMAL, Books.make_parts("tools:book", "", 10, "x", "T", many, ""))
	_check(not Books.write(full, 0, "", "ещё", "") and full.said.size() == 1, "a book of PARTS_MOST writers takes no more: %s" % [full.said])
	var copy := Inventory.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(who.inventory.to_dict())))
	_check(Inventory.text_of(copy.slots[i]) == Inventory.text_of(who.inventory.slots[i]) and Books.MOST_TEXT <= Inventory.TEXT_MOST,
		"the book is saved with the bag whole")
	_check(Books.read("").title == "" and Books.read("broken").cover == "broken" and Books.read("broken").by == -1,
		"a text that does not read reads as empty fields")


func _test_bookcase() -> void:
	var w := _flat(32)
	var placed := _placed(w)
	var who := Writer.new()
	who.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	var e: Dictionary = placed.put("tools:wall_shelf", Vector3i(10, 1, 10))
	_check(Placed.is_bookcase(e) and Placed.book_room("tools:wall_shelf") == 4 and Placed.book_room("tools:bookcase") == 8
		and Placed.book_room("tools:wide_bookcase") == 16 and not Placed.is_bookcase(placed.put("tools:sign", Vector3i(4, 1, 4))),
		"the bookcases hold 8, 16 and the wall shelf 4 books; a sign none")
	for k in 5:
		who.inventory.add("tools:book", 1, 0, null, Inventory.NORMAL, Books.make("tools:book", "", 3, "Мира", "Т%d" % k, "", ""))
	var blank := who.inventory.add("tools:blank_book", 1)
	_check(blank == 1 and not placed.shelve(who, e, _slot_of(who, "tools:blank_book")), "a blank book is not set on a bookcase")
	for k in 4:
		_check(placed.shelve(who, placed.at(e.cell), _slot_of(who, "tools:book")), "a book set there")
	e = placed.at(e.cell)
	_check(e.books.size() == 4 and who.inventory.count("tools:book") == 1 and Books.read(e.books[0]).title == "Т0",
		"four books on the shelf, in the order set there")
	_check(not placed.shelve(who, e, _slot_of(who, "tools:book")) and who.inventory.count("tools:book") == 1, "a full shelf takes no more")
	var again := _placed(w)
	again.from_list(placed.to_list())
	_check(again.at(e.cell).get("books", []) == e.books, "saved and loaded with its books")
	_check(placed.unshelve(who, e, 1) and Books.title_of(who.inventory.slots[_last_book(who)]) != "" and placed.at(e.cell).books.size() == 3
		and Books.read(placed.at(e.cell).books[1]).title == "Т2", "a book taken back into the bag with its words")
	_check(not placed.unshelve(who, placed.at(e.cell), 9), "no book where there is none")
	who.inventory.add("tools:wall_shelf", 0)
	_check(placed.take_up(who, placed.at(e.cell)) and who.inventory.count("tools:book") == 5 and who.inventory.count("tools:wall_shelf") == 1,
		"taken up, the shelf gives its books back")
	again.put_plan(["tools:bookcase", Vector3i(20, 1, 20), 0, -1.0, {"books": ["plants:dye_red", "", "plants:dye_blue"]}])
	var planned: Array = again.at(Vector3i(20, 1, 20)).get("books", [])
	_check(planned.size() == 3 and Books.read(planned[0]).cover == "plants:dye_red" and Books.read(planned[2]).title == "3",
		"a planned bookcase (the benchmark's novelties) stands with its books: %s" % [planned])



## A guest book (backlog 2о item 2): off when set on a bookcase; whoever may build there switches it on; then
## anyone near writes their own signed part without taking it, the title, author and page kept; whoever may build
## there takes others' parts away but never the author's; it stays a guest book when saved, and its mark moves
## with the books when one before it is taken.
func _test_guest_book() -> void:
	var w := _flat(32)
	var placed := _placed(w)
	var t := Territory.new()
	t.rules = Rules.new()
	t.teams = Teams.new()
	placed.territory = t
	var guest := Writer.new()
	guest.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	var host := Writer.new()
	host.id = 0
	host.player_name = "Аня"
	var first := Books.make("tools:book", "", 0, "Аня", "Первая", "", "")
	var book := Books.make("tools:book", "plants:dye_red", 0, "Аня", "Гости", "Добро пожаловать", "")
	var e: Dictionary = placed.put("tools:bookcase", Vector3i(10, 1, 10), {"books": [first, book]})
	t.add_claim(0, {"cell": Vector3i(10, 1, 10)}, "Аня")
	_check(not Placed.is_guest_book(e, 1) and not placed.sign_book(guest, e, 1, "Привет") and placed.at(e.cell).books[1] == book,
		"a book set there is no guest book: nobody writes in it there")
	_check(not placed.guest_book(guest, e, 1, true) and not Placed.is_guest_book(placed.at(e.cell), 1),
		"one who may not build there does not make it a guest book")
	_check(placed.guest_book(host, placed.at(e.cell), 1, true) and Placed.is_guest_book(placed.at(e.cell), 1)
		and not Placed.is_guest_book(placed.at(e.cell), 0) and not placed.guest_book(host, placed.at(e.cell), 5, true),
		"whoever may build there makes it one; a place with no book is none")
	_check(placed.sign_book(guest, placed.at(e.cell), 1, "Привет\u202e, путник", [0]), "a guest writes in it without taking it")
	var b := Books.read(placed.at(e.cell).books[1])
	var parts := Books.parts_of(b)
	_check(b.title == "Гости" and b.author == "Аня" and b.cover == "plants:dye_red" and parts.size() == 2
		and parts[0].text == "Добро пожаловать" and parts[1].by == 3 and parts[1].author == "Мира" and parts[1].text == "Привет, путник",
		"their part signed and made safe after the author's, which they cannot take away: %s" % [parts])
	_check(placed.sign_book(guest, placed.at(e.cell), 1, "Привет ещё раз") and Books.parts_of(Books.read(placed.at(e.cell).books[1])).size() == 2,
		"writing again changes their own part")
	var again := _placed(w)
	again.from_list(placed.to_list())
	_check(Placed.is_guest_book(again.at(e.cell), 1) and not Placed.is_guest_book(again.at(e.cell), 0), "saved and loaded a guest book")
	_check(placed.sign_book(host, placed.at(e.cell), 1, "Добро пожаловать", [3, 0])
		and Books.parts_of(Books.read(placed.at(e.cell).books[1])).size() == 1
		and Books.parts_of(Books.read(placed.at(e.cell).books[1]))[0].by == 0, "whoever may build there takes a guest's part away")
	_check(placed.unshelve(host, placed.at(e.cell), 0) and Placed.is_guest_book(placed.at(e.cell), 0)
		and Books.read(placed.at(e.cell).books[0]).title == "Гости", "a book before it taken, it stays the guest book")
	_check(placed.guest_book(host, placed.at(e.cell), 0, false) and not Placed.is_guest_book(placed.at(e.cell), 0)
		and not placed.sign_book(guest, placed.at(e.cell), 0, "Ещё"), "switched off, no one writes in it there")

func _test_book_copy() -> void:
	var w := _flat(32)
	var placed := _placed(w)
	var who := Writer.new()
	var text := Books.make_parts("tools:book", "plants:dye_red", 0, "Аня", "Карта", [{"by": 0, "author": "Аня", "text": "на юг"}, {"by": 5, "author": "Лёва", "text": "и вброд"}], "")
	who.inventory.slots[0] = Inventory.stack("tools:book", 1, 0, null, Inventory.NORMAL, text)
	_check(not Books.copy_slot(who, 0) and who.said.size() == 1 and Inventory.text_of(who.inventory.slots[0]) == text,
		"no blank book: nothing copied, they are told")
	who.inventory.add("tools:blank_book", 2, 0, null, Inventory.NORMAL, "plants:dye_blue")
	_check(Books.copy_slot(who, 0), "copied onto a blank book")
	var books := 0
	var blanks := 0
	for s in who.inventory.slots:
		if s != null and Books.is_book(s[0]):
			books += 1
			_check(Inventory.text_of(s) == text, "the copy has the same cover, authors, parts")
		elif s != null and Books.is_blank(s[0]):
			blanks += s[1]
	_check(books == 2 and blanks == 1, "one blank book used up, the original kept: %d books, %d blank" % [books, blanks])
	_check(not Books.copy_slot(who, 5) and not Books.copy_slot(who, 3), "a slot with no written book copies nothing")
	var e: Dictionary = placed.put("tools:bookcase", Vector3i(10, 1, 10), {"books": [text]})
	_check(placed.copy_book(who, e, 0) and not placed.copy_book(who, e, 1) and placed.at(e.cell).books == [text],
		"a book on a shelf is copied by anyone near, and stays; a place with no book is none")
	_check(not placed.copy_book(who, e, 0), "the last blank book used up: no third copy")

func _slot_of(who, id: String) -> int:
	for i in who.inventory.slots.size():
		if who.inventory.slots[i] != null and who.inventory.slots[i][0] == Items.get_item(id).id:
			return i
	return -1


func _last_book(who) -> int:
	var at := -1
	for i in who.inventory.slots.size():
		if who.inventory.slots[i] != null and Books.is_book(who.inventory.slots[i][0]):
			at = i
	return at


const BANNERS := {"tools:banner_small": [Vector2i(12, 8), 3], "tools:banner": [Vector2i(16, 12), 5],
	"tools:banner_large": [Vector2i(24, 16), 7]}


func _test_banners() -> void:
	for id: String in BANNERS:
		var r := Crafting.get_recipe(id)
		var wall: bool = Items.get_item(id).get("wall", false)
		_check(Picture.is_canvas(id) and Picture.size_of(id) == BANNERS[id][0] and not Picture.lies(id)
			and not Picture.is_rug(id) and Picture.made(id) == "" and wall == (id == "tools:banner_small"),
			"%s is a bare cloth to paint, on a pole (the small one on a wall)" % id)
		_check(not r.is_empty() and Items.get_item(r.at).id == "tools:workbench" and int(r.level) == BANNERS[id][1],
			"%s is made at the workbench at Crafting %d" % [id, BANNERS[id][1]])
		var h: Array = Items.get_item(id).get("banner_hoist", [])
		_check(h.size() == 3, "%s has the point its cloth hangs from" % id)
	var w := _flat(32)
	var placed := _placed(w)
	var t := Territory.new()
	t.rules = Rules.new()
	t.teams = Teams.new()
	placed.territory = t
	var who := Who.new()
	who.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	who.inventory.add("tools:banner", 1)
	_check(not placed.put_at(who, "tools:banner", Vector3i(10, 1, 10), 40) and placed.things.is_empty()
		and who.inventory.count("tools:banner") == 1 and who.said.has(Lang.t("[a_banner_stands_only_on_your_land]")),
		"a banner is not set down on land no one claimed: %s" % [who.said])
	t.add_claim(0, {"cell": Vector3i(10, 1, 10)}, "Аня")
	_check(placed.put_at(who, "tools:banner", Vector3i(10, 1, 10), 40) and placed.things.size() == 1
		and Placed.is_banner(placed.things[0]) and Placed.is_canvas(placed.things[0]) and who.inventory.count("tools:banner") == 0,
		"on one's own land it stands, a canvas to paint")


func _test_note_write() -> void:
	var who := Writer.new()
	who.inventory.add("tools:blank_note", 3)
	var i := _slot_of(who, "tools:blank_note")
	_check(not Notes.write(who, i, "  \n "), "no words: nothing is written")
	_check(Notes.write(who, i, "Вода\u202e за холмом\n" + "x".repeat(400)), "a blank note written")
	var note := _slot_of(who, "tools:note")
	var n := Notes.read(Inventory.text_of(who.inventory.slots[note]))
	_check(who.inventory.count("tools:blank_note") == 2 and who.inventory.count("tools:note") == 1, "one blank used up")
	_check(n.by == 3 and n.author == "Мира" and n.body.begins_with("Вода за холмом\n") and n.body.length() <= Notes.letters("tools:note"),
		"signed by its writer, its words made safe and cut: %s" % [n])
	var other := Writer.new()
	other.id = 7
	other.inventory.slots[0] = who.inventory.slots[note].duplicate()
	_check(not Notes.write(other, 0, "Моё") and Notes.read(Inventory.text_of(other.inventory.slots[0])).body == n.body,
		"another's note is only read")
	_check(Notes.write(who, note, "Вода у ели") and Notes.read(Inventory.text_of(who.inventory.slots[note])).body == "Вода у ели",
		"its writer changes it")
	_check(Notes.clean_text("tools:note", "broken") == "" and Notes.read("a\u001eb").body == "", "a broken text has no words")


## A board for notes (backlog 2о item 9): whoever may build there pins any written note while there is room; a passer-by
## only their own, `note.each` at once, on another's land too; a note is taken off by its writer and by whoever may build
## there, the others stay in their places; the board keeps its notes when saved and gives them back taken up.
func _test_note_board() -> void:
	for id: String in ["tools:note_board", "tools:wall_note_board"]:
		_check(Placed.note_room(id) == 12 and Items.get_item(id).note.each == 3, "%s has 12 places, 3 for a passer-by" % id)
	var w := _flat(32)
	var placed := _placed(w)
	var t := Territory.new()
	t.rules = Rules.new()
	t.teams = Teams.new()
	placed.territory = t
	var guest := Writer.new()
	guest.position = Vector3(10.5, 1.0, 12.5) * WorldData.CELL
	var host := Writer.new()
	host.id = 0
	host.player_name = "Аня"
	host.position = guest.position
	var at := Vector3i(10, 1, 10)
	placed.put("tools:note_board", at)
	t.add_claim(0, {"cell": at}, "Аня")
	var note := func(by: int, words: String) -> Array:
		return Inventory.stack("tools:note", 1, 0, null, Inventory.NORMAL, Notes.make("tools:note", by, "x", words))
	guest.inventory.add("tools:blank_note", 1)
	_check(not placed.pin_note(guest, placed.at(at), _slot_of(guest, "tools:blank_note")), "a blank note is not pinned")
	guest.inventory.slots[0] = note.call(7, "чужая")
	_check(not placed.pin_note(guest, placed.at(at), 0) and guest.inventory.slots[0] != null, "a passer-by pins no note of another's")
	for k in 4:
		guest.inventory.slots[0] = note.call(3, "Т%d" % k)
		_check(placed.pin_note(guest, placed.at(at), 0) == (k < 3), "a passer-by pins three of their own: %d" % k)
	_check(guest.inventory.slots[0] != null and Placed.notes_left(placed.at(at), 3) == 0 and Placed.notes_left(placed.at(at), 8) == 3,
		"the fourth stays in the bag, another has places yet")
	host.inventory.slots[0] = note.call(7, "найдена")
	_check(placed.pin_note(host, placed.at(at), 0) and Notes.read(placed.at(at).notes[3]).body == "найдена",
		"whoever may build there pins any note")
	_check(not placed.unpin_note(guest, placed.at(at), 3) and not placed.unpin_note(guest, placed.at(at), 5), "a passer-by takes no other's note off")
	guest.inventory.slots[0] = null
	_check(placed.unpin_note(guest, placed.at(at), 1) and guest.inventory.count("tools:note") == 1 and placed.at(at).notes[1] == ""
		and Notes.read(placed.at(at).notes[2]).body == "Т2", "but their own, the others stay in their places")
	_check(placed.unpin_note(host, placed.at(at), 0) and host.inventory.count("tools:note") == 1, "whoever may build there takes any off")
	for k in 10:
		host.inventory.slots[0] = note.call(0, "Х%d" % k)
		_check(placed.pin_note(host, placed.at(at), 0), "the host fills the board: %d" % k)
	host.inventory.slots[0] = note.call(0, "лишняя")
	_check(not placed.pin_note(host, placed.at(at), 0) and placed.at(at).notes.size() == 12, "a full board takes no more")
	var again := _placed(w)
	again.from_list(JSON.parse_string(JSON.stringify(placed.to_list())))
	_check(again.at(at).get("notes", []) == placed.at(at).notes, "saved and loaded with its notes")
	var before: int = host.inventory.count("tools:note")
	var lying := func() -> int:
		var n := 0
		for key: Vector2i in w.drops:
			n += w.drops_at(key).filter(func(d: Array) -> bool: return d[0] == "tools:note").size()
		return n
	_check(placed.take_up(host, placed.at(at)) and host.inventory.count("tools:note") + lying.call() == before + 12,
		"taken up, it gives its notes back")
	again.put_plan(["tools:note_board", Vector3i(20, 1, 20), 0, -1.0, {"notes": 5}])
	_check(again.at(Vector3i(20, 1, 20)).notes.count("") == 7, "a planned board (the benchmark's novelties) stands with its notes")


func _test_note_lying() -> void:
	var w := _flat(32)
	var who := Writer.new()
	who.position = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	var text := Notes.make("tools:note", 5, "Лёва", "Привет")
	var at := Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	w.add_drop("tools:note", at, 0.0, Inventory.drop_data(Inventory.stack("tools:note", 1, 0, null, Inventory.NORMAL, text)))
	w.add_drop("resources:branch", at + Vector3(0.1, 0.0, 0.0), 0.0)
	var acts := WorldActions.new(w, Clock.new(), Rules.new())
	acts.pick_up_near(who)
	var key := WorldData.chunk_key(10, 10)
	_check(who.inventory.count("tools:note") == 0 and who.inventory.count("resources:branch") == 1 and w.drops.get(key, []).size() == 1,
		"the feet take the branch, the note is left")
	w.add_drop("resources:branch", at + Vector3(0.1, 0.0, 0.0), 0.0)
	var branch := -1
	for j in w.drops[key].size():
		if w.drops[key][j][0] == "resources:branch":
			branch = j
	_check(acts.pick_up(who, key, branch) and who.inventory.count("tools:note") == 0, "a tap on a branch by it leaves the note too")
	_check(acts.pick_up(who, key, 0) and who.inventory.count("tools:note") == 1
		and Inventory.text_of(who.inventory.slots[_slot_of(who, "tools:note")]) == text, "a tap on the note takes it with its words")


func _test_note_hung() -> void:
	var w := _flat(32)
	for y in range(1, 6):
		w.set_cell(10, y, 9, Mat.LOG)
	var placed := _placed(w)
	var t := Territory.new()
	t.rules = Rules.new()
	t.teams = Teams.new()
	placed.territory = t
	var who := Writer.new()
	who.position = Vector3(10.5, 1.0, 11.5) * WorldData.CELL
	var text := Notes.make("tools:note", 3, "Мира", "Здесь была стоянка")
	who.inventory.slots[0] = Inventory.stack("tools:note", 1, 0, null, Inventory.NORMAL, text)
	_check(placed.put_from_bag(who, "tools:note", 0, 40), "a note hangs on a tree trunk")
	var e: Dictionary = placed.things[-1]
	_check(Placed.is_note(e) and e.get("text", "") == text and e.cell.z == 10, "with its words, by the trunk: %s" % [e.cell])
	t.add_claim(0, {"cell": e.cell}, "Аня")
	var stranger := Writer.new()
	stranger.id = 9
	stranger.position = who.position
	_check(not placed.take_up(stranger, placed.at(e.cell)) and not placed.things.is_empty(), "a stranger may not take it down on another's land")
	_check(placed.take_up(who, placed.at(e.cell)) and placed.things.is_empty() and who.inventory.count("tools:note") == 1
		and Inventory.text_of(who.inventory.slots[_slot_of(who, "tools:note")]) == text, "its writer takes it down there, its words kept")
