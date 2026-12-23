extends "res://tests/unit/test_case.gd"
## The pins telling what the chests near hold (ChestMarks, decision 236): the thing pictured, when they come and go with
## the bag open and shut, the chests that have none, and how those of crowded chests stand apart.

const ChestMarks := preload("res://src/client/ui/chest_marks.gd")
const Gathering := preload("res://src/client/game/gathering.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")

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

	func lit_chest() -> Dictionary:
		return lit


class _Chunks:
	var cut := 40
	## Something solid stands between the chests and the eye.
	var wall := false

	func top_level() -> int:
		return cut

	func covered(_at: Vector3) -> bool:
		return wall


class _Land:
	var shut: Array[Vector3i] = []

	func may_open(e: Dictionary) -> bool:
		return not e.cell in shut


class _Game:
	var player := {"position": Vector3.ZERO}
	var gathering := {"STORES_REACH": Gathering.STORES_REACH}
	var view := _View.new()
	var bag := _Bag.new()
	var chunks := _Chunks.new()
	var land = null
	var placed: Placed


var _now := 0


func run() -> void:
	_test_most_in()
	_test_near()
	_test_bag_open()
	_test_none()
	_test_apart()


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
		["tools:barrel", Vector3i(12, 1, 20), "plants:blueberry"], ["tools:chest", Vector3i(40, 1, 40), LOG]])
	var marks := ChestMarks.new(game, game.bag)
	_play(marks, 1500)
	_check(_shown(marks).is_empty(), "walking by a chest shows no pin")
	_play(marks, 1200)
	_check(_shown(marks) == [Vector2i(12, 20), Vector2i(20, 20)],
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
	_check(_shown(marks) == [Vector2i(12, 20)], "a chest emptied loses its pin")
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
