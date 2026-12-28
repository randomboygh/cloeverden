extends "res://tests/unit/test_case.gd"
## The pins telling what the chests near hold (ChestMarks, decision 236): the thing pictured, when they come and go with
## the bag open and shut, the chests that have none, and how those of crowded chests stand apart; and with the search in
## the bag (StoreSeek) the storages that hold what it looks for: which, for how long, through walls or not, the glow round
## them (FoundGlow) and what its mesh is made of.

const ChestMarks := preload("res://src/client/ui/bag/chest_marks.gd")
const Gathering := preload("res://src/client/game/gathering.gd")
const StoreSeek := preload("res://src/client/ui/bag/store_seek.gd")
const KnowledgeBook := preload("res://src/client/ui/book/knowledge_book.gd")
const PullSearch := preload("res://src/client/ui/kit/pull_search.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const FoundGlow := preload("res://src/client/view/effects/found_glow.gd")
const VoxelContour := preload("res://src/client/view/models/voxel_contour.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")

const CELL := WorldData.CELL
const LOG := "resources:log"
const STONE := "resources:stone"
## Milliseconds of a frame here.
const FRAME := 50


class _View:
	var perspective := false
	var image_size := Vector2i(320, 180)
	var view_scale := 4.0

	func screen_of(p: Vector3) -> Vector2:
		return PixelView.screen_plane(p) * PixelView.PIXELS_PER_UNIT * view_scale


class _Bag:
	var visible := false
	var lit := {}
	## Its search as typed, the words of it and the kind of things chosen (InventoryWindow.sought).
	var search := ["", "", ""]

	func lit_chest() -> Dictionary:
		return lit

	func sought() -> Array:
		return search


class _Chunks:
	var cut := 40
	## Something solid stands between the chests and the eye.
	var wall := false

	func top_level() -> int:
		return cut

	func shows_thing(c: Vector3i) -> bool:
		return c.y <= cut

	func covered(_at: Vector3) -> bool:
		return wall


class _Land:
	var shut: Array[Vector3i] = []

	func may_open(e: Dictionary) -> bool:
		return not e.cell in shut

	func mine(by: int) -> bool:
		return by == 1


class _Walk:
	var goal := Vector3.INF

	func walking() -> bool:
		return goal.is_finite()


## What draws the things set down: a model a kind.
class _Props:
	var _models := {}

	func model_drawn(e: Dictionary) -> Array:
		if not _models.has(e.item):
			_models[e.item] = VoxelProps.prop(Items.get_item(e.item).prop)
		return [null, _models[e.item]]


class _Boats:
	var vessels := {}

	func store_of(id: int) -> Dictionary:
		return vessels[id].store

	func model_drawn(id: int) -> Array:
		return [vessels[id].node, vessels[id].hull.model, 2]


class _Game:
	var player := {"position": Vector3.ZERO}
	var view := _View.new()
	var bag := _Bag.new()
	var chunks := _Chunks.new()
	var land = null
	var placed: Placed
	var controls := {"tap_walk": _Walk.new()}
	var props := _Props.new()
	var boats := _Boats.new()
	var world_root := Node3D.new()


var _now := 0


func run() -> void:
	_test_most_in()
	_test_near()
	_test_bag_open()
	_test_none()
	_test_apart()
	_test_seek()
	_test_in_book()
	_test_found()
	_test_found_hidden()
	_test_found_after()
	_test_found_boat()
	_test_glow_mesh()


func _test_most_in() -> void:
	_check(ChestMarks.most_in([]) == null and ChestMarks.most_in([null, null]) == null, "nothing stands for an empty chest")
	var slots := [["b", 90], ["a", 3], null, ["a", 7], ["a", 1]]
	_check(ChestMarks.most_in(slots) == ["a", 7], "what takes most slots stands for the chest, its biggest stack, not the most pieces")
	_check(ChestMarks.most_in([["a", 3], ["b", 5]]) == ["b", 5], "in as many slots, what there are more of")
	_check(ChestMarks.most_in([["a", 5], ["b", 5]]) == ["a", 5], "of as many pieces too, what lies first")


## A game on a flat land, the player standing at column (22, 23), with chest `[item, its cell, what it holds]` set down for
## each of `chests`.
func _game(chests: Array) -> _Game:
	var game := _Game.new()
	game.placed = _placed(_flat(64))
	game.player.position = Vector3(22.5, 1.0, 23.5) * CELL
	for c: Array in chests:
		var e: Dictionary = game.placed.put(c[0], c[1], {"turn": 0})
		if c[2] != "":
			e.items.add(c[2], 5)
	_now = 1000
	return game


## Plays `ms` milliseconds of `marks`.
func _play(marks, ms: int) -> void:
	for i in ms / FRAME:
		_now += FRAME
		marks.step(_now, FRAME / 1000.0)


## The columns of the chests whose pins are shown whole, west to east.
func _shown(marks) -> Array:
	var out := []
	for p: Dictionary in marks._order:
		if p.alpha >= 1.0:
			out.append(Vector2i(p.e.cell.x, p.e.cell.z))
	out.sort()
	return out


func _test_near() -> void:
	var game := _game([["tools:chest", Vector3i(20, 1, 20), LOG], ["tools:chest", Vector3i(24, 1, 20), ""],
		["tools:barrel", Vector3i(14, 1, 20), "plants:blueberry"], ["tools:chest", Vector3i(40, 1, 40), LOG]])
	# A tap opens a chest from as far as its pin shows and the bag lists it; a station is walked up to.
	_check(Gathering.reach_of(game.placed.at(Vector3i(20, 1, 20))) == ChestMarks.SHOWN and Gathering.STORES_REACH == ChestMarks.SHOWN
		and Gathering.reach_of(game.placed.put("tools:workbench", Vector3i(40, 1, 30))) == Gathering.REACH, "a chest is opened from as far as its pin shows")
	var marks := ChestMarks.new(game, game.bag)
	_play(marks, 1500)
	_check(_shown(marks).is_empty(), "walking by a chest shows no pin")
	_play(marks, 1200)
	_check(_shown(marks) == [Vector2i(14, 20), Vector2i(20, 20)],
		"standing by one shows what those near hold, but none over an empty one nor one far away: %s" % [_shown(marks)])
	var chest: Dictionary = game.placed.at(Vector3i(20, 1, 20))
	var pin: Dictionary = marks._pins[chest.cell]
	_check(pin.picture == ItemIcons.of_item(LOG), "the pin shows the thing inside")
	_check(is_equal_approx(pin.at.x, game.placed.center(chest).x) and pin.at.y > 1.5 * CELL and pin.at.y < 3.0 * CELL,
		"its tip is on the middle of the lid: %s" % pin.at)
	for i in 3:
		chest.items.slots[4 + i] = [STONE, 1, 0]
	_play(marks, 500)
	_check(pin.picture == ItemIcons.of_item(STONE), "and changes by itself with what takes more slots")
	chest.items.take_all()
	_play(marks, 500)
	_check(_shown(marks) == [Vector2i(14, 20)], "a chest emptied loses its pin")
	chest.items.add(LOG, 5)
	# Off to another chest: the pins stay for the way there, then go.
	for i in 40:
		game.player.position.x += 0.2 * CELL
		_play(marks, FRAME)
	_check(Vector2i(20, 20) in _shown(marks), "the pins stay a while as the player walks on")
	game.player.position = Vector3(22.5, 1.0, 31.0) * CELL
	for i in 60:
		game.player.position.x += 0.2 * CELL * (1 if i % 8 < 4 else -1)
		_play(marks, FRAME)
	_check(_shown(marks).is_empty() and marks._pins.is_empty(), "and go once they have walked for longer: %s" % [_shown(marks)])
	_play(marks, 3000)
	_check(_shown(marks).is_empty(), "a player standing farther off than a few steps sees none")
	marks.free()


func _test_bag_open() -> void:
	var game := _game([["tools:chest", Vector3i(20, 1, 20), LOG], ["tools:chest", Vector3i(40, 1, 40), STONE],
		["tools:chest", Vector3i(60, 1, 60), STONE], ["plants:compost_bin", Vector3i(26, 1, 26), "resources:fiber"]])
	var marks := ChestMarks.new(game, game.bag)
	game.bag.visible = true
	_play(marks, 600)
	_check(_shown(marks) == [Vector2i(20, 20), Vector2i(40, 40)],
		"with the bag open every ordinary chest on the screen shows what it holds at once: %s" % [_shown(marks)])
	game.bag.lit = game.placed.at(Vector3i(20, 1, 20))
	_play(marks, FRAME)
	_check(is_same(marks._lit, game.bag.lit), "the storage lit in the window has its pin lit")
	marks.waits = func() -> bool: return true
	_play(marks, 600)
	_check(marks._pins.is_empty(), "under another window they go")
	marks.waits = Callable()
	_play(marks, 600)
	_check(_shown(marks).size() == 2, "and are back once it closes")
	# Shut, by a player who has just come up.
	game.player.position.x += 1.0
	game.bag.visible = false
	marks.look_again()
	_play(marks, 300)
	_check(marks._pins.is_empty() and marks._lit.is_empty(), "shut, the pins go: %s" % [_shown(marks)])
	marks.free()


func _test_none() -> void:
	var cell := Vector3i(20, 1, 20)
	var chests := [["tools:chest", cell, LOG]]
	var over := func(change: Callable) -> bool:
		var game := _game(chests)
		var marks := ChestMarks.new(game, game.bag)
		change.call(game, marks)
		_play(marks, 3000)
		var any: bool = not _shown(marks).is_empty()
		marks.free()
		return any
	_check(over.call(func(_game: _Game, _marks) -> void: pass), "a pin comes where nothing keeps it off")
	_check(not over.call(func(_game: _Game, marks) -> void: marks.waits = func() -> bool: return true),
		"none while the interface keeps them off")
	_check(not over.call(func(game: _Game, _marks) -> void: game.view.perspective = true), "none in the first-person view")
	_check(not over.call(func(game: _Game, _marks) -> void: game.chunks.cut = 0), "none above the level cut")
	_check(not over.call(func(game: _Game, _marks) -> void: game.chunks.wall = true), "none over a chest behind a wall")
	_check(not over.call(func(game: _Game, _marks) -> void:
		game.land = _Land.new()
		game.land.shut.append(cell)), "none over a chest the land keeps from the player")


## Barrels a cell apart, in a row and in a file, seen from the north and from the east: no plate over another.
func _test_apart() -> void:
	var game := _game([])
	for i in 4:
		game.placed.put("tools:barrel", Vector3i(18 + i, 1, 18), {"turn": 0}).items.add(LOG, 1)
		if i > 0:
			game.placed.put("tools:barrel", Vector3i(18, 1, 18 + i), {"turn": 0}).items.add(STONE, 1)
	var marks := ChestMarks.new(game, game.bag)
	game.bag.visible = true
	for turn in 2:
		PixelView.set_view(turn * PI / 2.0, 0.0)
		_play(marks, 1000)
		var mids: Array[Vector2] = []
		var least := INF
		for p: Dictionary in marks._order:
			var mid: Vector2 = p.spot + p.off
			for m in mids:
				least = minf(least, m.distance_to(mid))
			mids.append(mid)
		_check(mids.size() == 7 and least >= ChestMarks.APART, "crowded pins stand apart, turned %d: %d of them, %.1f px" % [turn, mids.size(), least])
	PixelView.set_view(0.0, 0.0)
	marks.free()


## Types `words` into the search of `game`'s bag, with kind `kind` chosen over it.
func _search(game: _Game, words: String, kind := "") -> void:
	game.bag.visible = true
	game.bag.search = [words.capitalize(), words, kind]


## The search in the bag: by the words and the kind chosen, over as the bag has been shut for a while.
func _test_seek() -> void:
	var seek := StoreSeek.new()
	_check(not seek.follow(["", "", "resources"]) or not seek.on(), "a kind chosen alone looks for nothing")
	_check(seek.follow(["Log ", "log", ""]) and seek.on() and seek.typed == "Log " and not seek.follow(["Log", "log", ""]),
		"another word is another search, the same word is not")
	_check(seek.finds(LOG) and not seek.finds(STONE), "it finds things by their names")
	var slots := [[LOG, 3, 0], null, [STONE, 2, 0], [LOG, 1, 0]]
	_check(seek.found_in(slots) == [[LOG, 3, 0], [LOG, 1, 0]], "in the slots of a storage: %s" % [seek.found_in(slots)])
	var kind := Items.category(LOG)
	_check(StoreSeek.fits(LOG, "log", kind) and not StoreSeek.fits(LOG, "log", kind + "s") and StoreSeek.fits(LOG, "", kind) and StoreSeek.fits(LOG, "", ""),
		"among the things of the kind chosen")
	_check(not seek.ends(5000) and not seek.ends(5000 + StoreSeek.LASTS - 1) and seek.on(), "with the bag shut it goes on for a while")
	seek.hold(5000 + StoreSeek.LASTS - 1)
	_check(not seek.ends(5000 + StoreSeek.LASTS) and seek.on(), "longer on the way to what is found")
	_check(seek.ends(5000 + StoreSeek.LASTS + StoreSeek.ON_THE_WAY) and not seek.on() and not seek.ends(90000), "then it is over, told once")
	seek.follow(["log", "log", ""])
	seek.ends(100000)
	seek.follow(["log", "log", ""])
	_check(not seek.ends(200000) and seek.on(), "the bag opened again counts anew")


## The search that finds nothing sends to «Книга знаний» for what the book lists (KnowledgeBook._things), of any kind, and
## for nothing else: things had, those a known recipe makes, those nearly known.
func _test_in_book() -> void:
	var knows := Knowledge.new()
	knows.from_dict({"seen": [LOG, STONE, "resources:branch", "resources:fiber"]})
	var book := KnowledgeBook.new(null)
	book._knows = knows
	for r: Dictionary in knows.recipes():
		book._known[r.id] = true
	book._almost = knows.almost()
	book._locked = knows.locked()
	book._gather_recipes()
	var names: Array = book._things().map(func(id: String) -> String: return PullSearch.haystack(Items.title(id)))
	var seek := StoreSeek.new()
	var asked := {true: 0, false: 0}
	var wrong := []
	for i in range(0, Items.IDS.size(), 7):
		var words := Lang.t(Items.title(Items.IDS[i])).to_lower()
		seek.follow([words, words, "food"])
		var told: bool = seek.in_book(knows)
		asked[told] += 1
		if told != names.any(func(n: String) -> bool: return n.contains(words)):
			wrong.append(words)
	_check(wrong.is_empty() and asked[true] > 0 and asked[false] > 0, "the book lists what the search says it does: %s, not for %s" % [asked, wrong])
	_check(knows.seen.size() == 4 and knows.almost().size() == book._almost.size(), "asking changes nothing of what is known")
	book.free()


## With a search in the open bag: the storages on the screen that hold it have an amber pin with what is found and how many
## of it there are, and glow; no other pin is shown. Whatever they hold most of, of any kind, none the land shuts.
func _test_found() -> void:
	var game := _game([["tools:chest", Vector3i(20, 1, 20), LOG], ["tools:chest", Vector3i(24, 1, 20), STONE],
		["tools:kiln", Vector3i(28, 1, 20), LOG], ["tools:chest", Vector3i(32, 1, 20), LOG], ["tools:chest", Vector3i(16, 1, 20), ""]])
	var marks := ChestMarks.new(game, game.bag)
	game.bag.visible = true
	_play(marks, 600)
	_check(_shown(marks) == [Vector2i(20, 20), Vector2i(24, 20), Vector2i(32, 20)] and marks.glow == null,
		"with no search every ordinary chest tells what it holds, none glows: %s" % [_shown(marks)])
	var chest: Dictionary = game.placed.at(Vector3i(24, 1, 20))
	for i in 3:
		chest.items.slots[3 + i] = [LOG, i + 2, 0]
	chest.items.slots[7] = [LOG, 1, 0]
	game.land = _Land.new()
	game.land.shut.append(Vector3i(32, 1, 20))
	_search(game, "log")
	_play(marks, 900)
	_check(_shown(marks) == [Vector2i(20, 20), Vector2i(24, 20), Vector2i(28, 20)],
		"with one every storage that holds it, of any kind, none the land shuts: %s" % [_shown(marks)])
	_check(marks._pins[chest.cell].picture == ItemIcons.of_item(LOG) and marks._pins[chest.cell].many == 10 and marks._is_lit(marks._pins[chest.cell]),
		"amber, with what is found in it and how many there are: %d" % marks._pins[chest.cell].many)
	_check(marks.glow != null and _glows(marks) == [Vector2i(20, 20), Vector2i(24, 20), Vector2i(28, 20)] and is_equal_approx(marks.glow._shown, 1.0),
		"and they glow: %s" % [_glows(marks)])
	_check(marks.glow._meshes.size() == 2 and marks.glow._due.is_empty(), "chests share one mesh")
	_search(game, "log", "food")
	_play(marks, 600)
	_check(_shown(marks).is_empty() and _glows(marks).is_empty(), "none of them among the things of another kind")
	_search(game, "stone", "")
	_play(marks, 600)
	_check(Vector2i(24, 20) in _shown(marks) and not Vector2i(20, 20) in _glows(marks), "another word lights others: %s" % [_glows(marks)])
	# What is found is taken out: with the next look the storage is dark.
	chest.items.take_all()
	_play(marks, 600)
	_check(not Vector2i(24, 20) in _shown(marks) and not Vector2i(24, 20) in _glows(marks), "a storage it was taken from glows no more")
	game.bag.search = ["", "", ""]
	_play(marks, 900)
	_check(_shown(marks) == [Vector2i(20, 20)] and marks._pins[Vector3i(20, 1, 20)].many == 0 and marks.glow._all.is_empty() and marks.glow._due.is_empty(),
		"the search emptied, the pins are as they were and nothing is left of the glow: %s" % [_shown(marks)])
	marks.free()
	game.world_root.free()


## The columns of the storages that glow, west to east.
func _glows(marks) -> Array:
	var out: Array = marks.glow._all.keys().map(func(c: Vector3i) -> Vector2i: return Vector2i(c.x, c.z))
	out.sort()
	return out


## Out of sight only the storages of the player and their team are told of, paler; on another floor with an arrow.
func _test_found_hidden() -> void:
	var game := _game([["tools:chest", Vector3i(20, 1, 20), LOG], ["tools:chest", Vector3i(24, 1, 20), LOG], ["tools:chest", Vector3i(28, 6, 20), LOG]])
	for c: Vector3i in [Vector3i(20, 1, 20), Vector3i(28, 6, 20)]:
		game.placed.at(c).by = 1
	game.placed.at(Vector3i(24, 1, 20)).by = 2
	game.land = _Land.new()
	var marks := ChestMarks.new(game, game.bag)
	_search(game, "log")
	_play(marks, 900)
	var pin := func(x: int, y: int) -> Dictionary: return marks._pins[Vector3i(x, y, 20)]
	_check(_shown(marks).size() == 3 and pin.call(24, 1).clear and pin.call(28, 6).floor == 0
		and marks.glow._all.values().all(func(one: Dictionary) -> bool: return one.twin.material_override == marks.glow._seen),
		"in sight anyone's are told of, with no arrow")
	game.chunks.wall = true
	_play(marks, ChestMarks.SIGHT_MSEC + 900)
	_check(_shown(marks) == [Vector2i(20, 20), Vector2i(28, 20)] and _glows(marks) == [Vector2i(20, 20), Vector2i(28, 20)],
		"behind a wall another's is not: %s" % [_shown(marks)])
	_check(not pin.call(20, 1).clear and pin.call(20, 1).floor == 0 and pin.call(28, 6).floor == 1
		and marks.glow._all.values().all(func(one: Dictionary) -> bool: return one.twin.material_override == marks.glow._hidden),
		"one's own glows through, and tells of the floor over the player")
	game.player.position.y = 12.0 * CELL
	marks._pins[Vector3i(20, 1, 20)].asked = -ChestMarks.SIGHT_MSEC
	_play(marks, ChestMarks.SIGHT_MSEC + 900)
	_check(pin.call(20, 1).floor == -1, "or under them")
	game.bag.search = ["", "", ""]
	_play(marks, 900)
	_check(_shown(marks).is_empty(), "with no search nothing is told of out of sight")
	marks.free()
	game.world_root.free()


## The bag shut, what was found glows on for a while, and as long as the player walks to one of them by themselves; it
## opens with the same search. Not under a window nor in the first person.
func _test_found_after() -> void:
	var game := _game([["tools:chest", Vector3i(20, 1, 20), LOG], ["tools:chest", Vector3i(40, 1, 40), LOG], ["tools:chest", Vector3i(24, 1, 20), STONE]])
	# Farther from them than the pins come for with no search.
	game.player.position = Vector3(30.5, 1.0, 30.5) * CELL
	var marks := ChestMarks.new(game, game.bag)
	var chest: Dictionary = game.placed.at(Vector3i(40, 1, 40))
	_search(game, "log")
	_play(marks, 900)
	_check(marks.sought_in(chest) == "Log" and marks.sought_in(game.placed.at(Vector3i(24, 1, 20))) == "" and marks.sought_in({}) == "",
		"a storage lit opens with the search as it was typed, a dark one with none")
	game.bag.visible = false
	game.bag.search = ["", "", ""]
	marks.look_again()
	_play(marks, StoreSeek.LASTS - 500)
	_check(_shown(marks) == [Vector2i(20, 20), Vector2i(40, 40)] and _glows(marks).size() == 2, "shut, those found are lit for a while: %s" % [_shown(marks)])
	marks.waits = func() -> bool: return true
	_play(marks, 400)
	_check(_shown(marks).is_empty() and _glows(marks).is_empty() and marks.sought_in(chest) == "", "under a window they are not")
	marks.waits = Callable()
	_play(marks, 900)
	_check(_shown(marks).is_empty() and marks.glow._all.is_empty() and marks._pins.is_empty(), "then no more")
	# On the way to one of them it is lit all the way.
	_search(game, "log")
	_play(marks, 900)
	game.bag.visible = false
	game.controls.tap_walk.goal = game.placed.center(chest) + Vector3(0.0, 0.2, 0.0)
	_play(marks, StoreSeek.LASTS + 4000)
	_check(Vector2i(40, 40) in _shown(marks) and marks.sought_in(chest) == "Log", "but as long as the player walks to one of them")
	game.controls.tap_walk.goal = Vector3.INF
	_play(marks, StoreSeek.ON_THE_WAY + 900)
	_check(_shown(marks).is_empty() and not marks.seek.on(), "and there it is over")
	# Walking elsewhere holds nothing.
	_search(game, "log")
	_play(marks, 900)
	game.bag.visible = false
	game.controls.tap_walk.goal = Vector3(3.0, 1.0, 3.0)
	_play(marks, StoreSeek.LASTS + 900)
	_check(_shown(marks).is_empty(), "walking elsewhere does not keep them lit")
	marks.free()
	game.world_root.free()


## A boat with what is looked for in its cargo is lit too, and its pin goes with it.
func _test_found_boat() -> void:
	var game := _game([])
	var items := Inventory.new(8)
	items.add(LOG, 3)
	var node := Node3D.new()
	node.position = Vector3(12.0, 0.4, 12.0)
	game.world_root.add_child(node)
	game.boats.vessels[7] = {"by": 1, "at": node.position, "node": node, "hull": {"top": 14.0, "model": VoxelProps.prop("chest")},
		"store": {"item": "tools:boat", "cell": "boat 7", "items": items, "vessel": 7}}
	var marks := ChestMarks.new(game, game.bag)
	game.bag.visible = true
	_play(marks, 600)
	_check(marks._pins.is_empty(), "a boat has no pin with no search")
	_search(game, "log")
	_play(marks, 900)
	var pin: Dictionary = marks._pins.get("boat 7", {})
	_check(not pin.is_empty() and pin.alpha == 1.0 and pin.many == 3 and marks.glow.has("boat 7"), "a boat's cargo is searched too: %s" % [marks._pins.keys()])
	_check(pin.at.is_equal_approx(node.position + Vector3(0.0, 14.0 / PixelView.PIXELS_PER_UNIT, 0.0)), "its pin stands over the middle of it: %s" % pin.at)
	node.position += Vector3(1.0, 0.0, -0.5)
	_play(marks, FRAME)
	_check(is_equal_approx(pin.at.x, 13.0) and is_equal_approx(pin.at.z, 11.5), "and goes with it")
	game.boats.vessels.clear()
	_play(marks, 900)
	_check(marks._pins.is_empty() and not marks.glow.has("boat 7"), "a boat gone leaves nothing")
	marks.free()
	game.world_root.free()


## The mesh of a glow: every strip of the thing's contour, whether the contour is drawn or not, as wide as the shader makes
## it, and a triangle at each end of one where the outline may turn a corner.
func _test_glow_mesh() -> void:
	var model = VoxelProps.prop("chest")
	var strips := MeshBuffers.new()
	VoxelContour.lay(model, strips, VoxelContour.LONG)
	var ends := 0
	for i in range(0, strips.verts.size(), 4):
		ends += int(strips.uvs[i].y != 0.0) + int(strips.uvs[i + 1].y != 0.0)
	var on: bool = VoxelContour.on
	VoxelContour.on = false
	var mesh := FoundGlow.mesh_of(model)
	VoxelContour.on = on
	var arrays := mesh.surface_get_arrays(0)
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var corners := Array(colours).filter(func(c: Color) -> bool: return c.g > 0.5).size()
	var past := Array(colours).filter(func(c: Color) -> bool: return c.r > 0.5).size()
	_check(strips.verts.size() > 0 and ends > 0 and colours.size() == strips.verts.size() + ends * 3 and corners == ends * 3 and past == ends,
		"%d strips and the %d corners between them: %d corners of triangles, %d of them out" % [strips.verts.size() / 4, ends, corners, past])
	# A triangle has no width before the shader draws it out, so it is seen only as wide as the glow.
	var flat := true
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, indices.size(), 3):
		var a: Vector3 = arrays[Mesh.ARRAY_VERTEX][indices[i]]
		var b: Vector3 = arrays[Mesh.ARRAY_VERTEX][indices[i + 1]]
		var c: Vector3 = arrays[Mesh.ARRAY_VERTEX][indices[i + 2]]
		flat = flat and (b - a).cross(c - a).length() < 0.0001
	_check(flat, "with no width of their own")
	# Drawn once for each ring of the light, all in one place, and by a pixel's first ring alone: what makes a round thing's
	# glow as even as a chest's (the draws of one call go in their order).
	var rings := FoundGlow.rings_of(mesh)
	var moved := range(rings.instance_count).filter(func(i: int) -> bool: return rings.get_instance_transform(i) != Transform3D.IDENTITY)
	_check(rings.mesh == mesh and rings.instance_count == FoundGlow.WIDE and moved.is_empty()
		and FoundGlow.glow_material().shader.code.contains("stencil_mode read, write, compare_not_equal, "),
		"%d rings in one place, a pixel lit by the first that comes" % rings.instance_count)
	var low := func(sunk: int) -> float: return FoundGlow.mesh_of(model, sunk).get_aabb().position.y
	_check(is_zero_approx(low.call(0)) and is_equal_approx(low.call(3), 3.0), "round a thing in the water it begins at the water's face: %.1f" % low.call(3))
