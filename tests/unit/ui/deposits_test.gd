extends "res://tests/unit/test_case.gd"
## The deposits the player has seen (Deposits, queue 2аг line 21): what a look finds and what it must not (ore inside the
## stone, behind a wall, out of sight, laid by hand), what is forgotten, the marks, what a file and a teammate give, and the
## whole map's window and search.

const Deposits := preload("res://src/client/game/deposits.gd")
const MapShare := preload("res://src/client/ui/map/map_share.gd")
const Minimap := preload("res://src/client/ui/map/minimap.gd")
const MapView := preload("res://src/client/ui/map/map_view.gd")
const MapSearch := preload("res://src/client/ui/map/map_search.gd")
const Markers := preload("res://src/client/game/markers.gd")

const COPPER := "materials:copper_ore"
const TIN := "materials:tin_ore"
const CLAY := "resources:clay"


func run() -> void:
	_test_kinds()
	_test_look()
	_test_cave()
	_test_marks()
	_test_kept()
	_test_passed()
	_test_map()


## A block of stone 48 by 48, its top cell on level 13.
func _stone() -> WorldData:
	var w := WorldData.new(40, Vector2i(48, 48))
	for y in 14:
		for z in 48:
			for x in 48:
				w.set_cell(x, y, z, Mat.STONE)
				w.set_natural(x, y, z, true)
	return w


func _put(w: WorldData, c: Vector3i, item: String, natural := true) -> void:
	w.set_cell(c.x, c.y, c.z, Deposits.new().kinds()[item])
	w.set_natural(c.x, c.y, c.z, natural)


func _look(d: Deposits, w: WorldData, at: Vector3i, under := false, day := 1) -> void:
	d._looked_at = -Deposits.RELOOK
	d.look(w, Vector2i(at.x, at.z), at.y, under, day)
	while d.busy():
		d.step(1 << 40)


static func _items(d: Deposits) -> Array:
	var out := d.marks().map(func(m: Dictionary) -> String: return m.item)
	out.sort()
	return out


func _test_kinds() -> void:
	var d := Deposits.new()
	var k := d.kinds()
	for item: String in [COPPER, TIN, "materials:iron_ore", CLAY, "resources:salt", "resources:peat"]:
		_check(k.get(item) is int, "%s is a deposit" % item)
	for item: String in ["resources:obsidian", "resources:sulfur", "resources:pumice", "resources:soapstone"]:
		_check(k.get(item) is String and Plants.BY_ID.has(k.get(item)), "%s lies on the ground" % item)
	_check(not k.has("resources:stone") and not k.has("resources:golden_root"), "stone and a root are none")
	_check(d.is_common(CLAY) and not d.is_common(COPPER) and not d.is_common("resources:salt"), "clay is met at every step")


func _test_look() -> void:
	var w := _stone()
	_put(w, Vector3i(20, 13, 20), COPPER)
	_put(w, Vector3i(24, 11, 20), TIN)
	_put(w, Vector3i(40, 13, 20), "materials:iron_ore")
	_put(w, Vector3i(18, 13, 18), CLAY, false)
	var d := Deposits.new()
	var told := [0]
	d.changed.connect(func() -> void: told[0] += 1)
	_look(d, w, Vector3i(22, 14, 20))
	_check(_items(d) == [COPPER] and told[0] == 1, "only the open ore near is seen, not one in the stone, far off or laid by hand: %s" % [_items(d)])
	_look(d, w, Vector3i(22, 14, 20), false, 3)
	_check(d.marks()[0].day == 1 or told[0] == 1, "looking again tells nothing new")
	d.look(w, Vector2i(23, 20), 14, false, 3)
	_check(not d.busy(), "a step aside looks no more")
	_look(d, w, Vector3i(34, 14, 20))
	_check(_items(d) == [COPPER, "materials:iron_ore"], "one come by later is added")
	# Over frames: with no time at all the look still goes on, a piece each time.
	var slow := Deposits.new()
	slow._looked_at = -Deposits.RELOOK
	slow.look(w, Vector2i(22, 20), 14, false, 1)
	var frames := 0
	while slow.busy() and frames < 10000:
		slow.step(0)
		frames += 1
	_check(frames > 10 and _items(slow) == [COPPER], "a look goes over frames: %d" % frames)
	# Dug out: forgotten once the player is by it, not from afar.
	w.set_cell(20, 13, 20, Mat.AIR)
	_look(d, w, Vector3i(40, 14, 20))
	_check(COPPER in _items(d), "from afar nobody knows it is gone")
	_look(d, w, Vector3i(22, 14, 20))
	_check(_items(d) == ["materials:iron_ore"], "by it one sees it is gone: %s" % [_items(d)])
	_put(w, Vector3i(20, 12, 20), COPPER)
	_look(d, w, Vector3i(22, 14, 20))
	_check(COPPER in _items(d), "what is dug free is seen")


func _test_cave() -> void:
	var w := _stone()
	for x in range(8, 40):
		for z in [20, 26]:
			for y in [5, 6]:
				w.set_cell(x, y, z, Mat.AIR)
	_put(w, Vector3i(24, 5, 21), COPPER)
	_put(w, Vector3i(24, 5, 25), TIN)
	_put(w, Vector3i(22, 13, 20), "materials:iron_ore")
	var d := Deposits.new()
	_look(d, w, Vector3i(20, 5, 20), true)
	_check(_items(d) == [COPPER], "in a cave its own walls are seen, not the passage behind them nor the land over it: %s" % [_items(d)])
	_look(d, w, Vector3i(20, 14, 20))
	_check(_items(d) == [COPPER, "materials:iron_ore"], "on the land nothing of a cave is: %s" % [_items(d)])


func _note(d: Deposits, item: String, c: Vector3i, day := 1) -> void:
	d._note(Deposits._key_of(c), item, c, day)
	d._marks = null


func _test_marks() -> void:
	var d := Deposits.new()
	_note(d, COPPER, Vector3i(0, 10, 0))
	_note(d, COPPER, Vector3i(20, 10, 0), 4)
	_note(d, COPPER, Vector3i(-60, 10, 0))
	_note(d, TIN, Vector3i(4, 10, 0))
	_check(_items(d) == [COPPER, COPPER, TIN] and d.marks()[0].day == 4, "those near each other are one mark, seen as the last of them")
	var pin := Deposits.pin_of(d.marks()[0])
	_check(Deposits.is_pin(pin) and Deposits.item_of(pin) == COPPER and d.holds(pin), "its pin knows it")
	d.hide(d.marks()[0])
	_check(_items(d) == [COPPER, TIN] and not d.holds(pin), "one taken off is not marked")
	_note(d, COPPER, Vector3i(17, 10, 17))
	_check(_items(d) == [COPPER, TIN], "nor is what is found beside it")
	var rows := MapSearch.deposit_rows([{"item": COPPER, "cell": Vector3i(30, 5, 40)}, {"item": COPPER, "cell": Vector3i(3, 5, 4)}], Vector2i.ZERO)
	_check(rows.size() == 1 and rows[0][2] == "×2" and rows[0][3] == 5.0, "the search has a row a kind, with the nearest: %s" % [rows])


func _test_kept() -> void:
	var d := Deposits.new()
	_note(d, COPPER, Vector3i(-3, 20, 40), 7)
	d.hidden.append([CLAY, Vector3i(1, 2, 3)])
	var back := Deposits.new()
	_check(back.pack().is_empty(), "nothing known is nothing to keep")
	back.take_kept(bytes_to_var(var_to_bytes(d.pack())))
	_check(back.known == d.known and back.hidden == d.hidden, "what was seen comes back")
	var key := Vector3i(0, 1, 0)
	back.take_kept({"known": {key: {COPPER: [Vector3i(90, 20, 4), 1], TIN: "x", 5: [], "no:such": [Vector3i(3, 20, 4), 1],
		CLAY: [Vector3i(3, 20, 4), 1]}, "a": {}, Vector3i(2, 2, 2): 4}, "hidden": [1, [CLAY], [CLAY, "x"]]})
	_check(back.known == {key: {CLAY: [Vector3i(3, 20, 4), 1]}} and back.hidden.is_empty(), "a spoiled file gives only what is right: %s" % [back.known])
	back.take_kept({"known": 4, "hidden": {}})
	_check(back.known.is_empty(), "or nothing")


func _test_passed() -> void:
	var a := Deposits.new()
	_note(a, COPPER, Vector3i(70, 20, -5))
	_note(a, TIN, Vector3i(300, 20, -5))
	var p := Vector3i(1, Deposits.PIECE_BAND, -1)
	_check(p in a.pieces() and a.pieces().size() == 2 and a.stamps[p] == 1, "a piece holds a square of the land: %s" % [a.pieces()])
	var mm := Minimap.new()
	mm.deposits = Deposits.new()
	var share := MapShare.new()
	share.minimap = mm
	_check(share.take(2, p, a.piece(p)) and _items(mm.deposits) == [COPPER], "a teammate's goes to the player's")
	_check(not share.take(2, p, a.piece(p)), "once")
	_check(mm.caves.regions.is_empty(), "it is no cave")
	var b := Vector3i(0, Deposits.PIECE_BAND, 0)
	for bad: Variant in [4, "x", [], [4], [[COPPER]], [[COPPER, 3]], [[3, Vector3i(1, 1, 1)]], [["no:such", Vector3i(1, 1, 1)]],
			[[COPPER, Vector3i(500, 1, 1)]], [[COPPER, Vector3i(1, -1, 1)]], [[COPPER, Vector3i(1, 5000, 1)]]]:
		_check(not share.take(2, b, var_to_bytes(bad)), "what is no deposit there is not taken: %s" % [bad])
	_check(not share.take(2, b, PackedByteArray([1, 2, 3])), "nor what is no word at all")
	mm.free()
	share.free()


func _test_map() -> void:
	var screen := Control.new()
	screen.size = Vector2(400, 820)
	var map := MapView.new()
	map.minimap = Minimap.new()
	map.touch = true
	map.markers = Markers.new()
	screen.add_child(map)
	map._ready()
	map.visible = true
	map.fit()
	map.well.size = Vector2(320, 700)
	var mm: Minimap = map.minimap
	mm.deposits = Deposits.new()
	mm.deposits.changed.connect(map.deposits_changed)
	_note(mm.deposits, COPPER, Vector3i(10, 10, 10))
	_note(mm.deposits, TIN, Vector3i(-40, 10, 10))
	map.markers.add(Vector2i(30, 0), 0, "home", "Дом")
	var rows := func() -> Array:
		return map.search._list.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion())
	map.toggle_search()
	_check(map.search.visible and rows.call().size() == 3, "the search has every deposit and marker: %d" % rows.call().size())
	map.search._field.text = "copper"
	map.search._fill()
	_check(rows.call().size() == 1, "its words leave what has them")
	rows.call()[0].pressed.emit()
	_check(mm.find == COPPER and not map.search.visible, "a kind picked is looked for")
	map.toggle_search()
	_check(mm.find == "" and not map.search.visible, "the glass then shows everything again")
	map.toggle_search()
	map._on_found("marker", map.markers.list[0])
	_check(map.editing == 0 and map.centre == Vector2(30, 0), "a marker found has its window opened")
	map._hide_popup()
	var m: Dictionary = mm.deposits.marks()[0]
	map._show_deposit(m)
	_check(map.editing == -7 and map._sign_text.text.begins_with(Lang.t("[materials.materials.copper_ore]")) and not map._apply.visible
		and map._remove.visible and map._cell_edited() == Vector2i(10, 10), "a deposit's window says what it is: %s" % map._sign_text.text)
	map._toggle_pin()
	_check(map.markers.is_pinned_place(Deposits.pin_of(m)), "it is kept on the screen")
	map._remove_marker()
	_check(map.editing == -2 and _items(mm.deposits) == [TIN] and not map.markers.is_pinned_place(Deposits.pin_of(m)), "the bin takes it off")
	map._look_for(TIN)
	mm.deposits.hide(mm.deposits.marks()[0])
	_check(mm.find == "", "with none left it is looked for no more")
	mm.free()
	screen.free()
