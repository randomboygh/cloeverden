extends "res://tests/unit/test_case.gd"
## The sunken boats (Wrecks): the records, where one fits, the boat and its chest whichever way they are turned, that it comes
## ahead of one going far out over the water and by itself of the camps, that nobody carries the boat off, that a diver opens
## the chest and takes it home, and what a save keeps.

const Wrecks := preload("res://src/shared/game/placed/wrecks.gd")
const Records := preload("res://src/shared/content/camps.gd")
const Stock := preload("res://src/shared/game/placed/stock.gd")
const LocalHost := preload("res://src/client/net/local_host.gd")

const SIZE := 160
const BED := 2
const TOP := 6


## Stands for the generator of a world whose start is known, `spawn_guess` far to the west.
class Start:
	extends RefCounted
	var spawn_known := true
	var spawn_guess := Vector3i(-6000, 2, 80)


func run() -> void:
	_test_records()
	_test_laid()
	_test_kept_off()
	_test_ahead()
	_test_chest()
	_test_save()


## A session of a level bed under four cells of water, the sea's or a lake's, somebody swimming in its middle:
## [LocalHost, Session].
func _game(sea := true) -> Array:
	var w := WorldData.new(40, Vector2i(SIZE, SIZE))
	w.sea_level = TOP
	for z in SIZE:
		for x in SIZE:
			w.set_cell(x, 0, z, Mat.STONE)
			for y in range(1, BED + 1):
				w.set_cell(x, y, z, Mat.BEACH)
				w.set_natural(x, y, z, true)
			for y in range(BED + 1, TOP + 1):
				w.set_cell(x, y, z, Mat.WATER)
				w.set_natural(x, y, z, true)
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
		w.chunks[key].edited = false
		if sea:
			for y in range(BED + 1, TOP + 1):
				for col in WorldData.LAYER:
					w.chunks[key].natural[y * WorldData.LAYER + col] |= WorldData.SEA_WATER
	w.track_edits = true
	var s := Session.new(w, null, Clock.new(), Rules.of({}), _placed(w))
	s.wrecks.gen = Start.new()
	var host := LocalHost.new(s)
	host.join()
	host.trust_client()
	host.player.at = Vector3(80.5, TOP, 80.5) * WorldData.CELL
	host.player.view_half = Vector2(6.0, 6.0)
	return [host, s]


func _test_records() -> void:
	_check(Records.sunken().size() == 3 and Records.check().is_empty(), "nothing is wrong with the boats: %s" % [Records.check()])
	_check(Records.sunken().all(func(r: Dictionary) -> bool: return r.far >= 5000 and r.rest >= 4.0), "as far and as seldom as a camp")
	_check(Records.sunken().filter(func(r: Dictionary) -> bool: return "lake" in r.water).size() == 1, "one of them lies in lakes")


func _test_laid() -> void:
	for i in Records.sunken().size():
		var r: Dictionary = Records.sunken()[i]
		var g := _game()
		var s: Session = g[1]
		for turn in 4:
			_check(s.wrecks.fits(r, Vector2i(110, 100), turn) == BED + 1, "%s fits on a level bed turned %d" % [r.id, turn])
			for col: Vector2i in s.wrecks._columns(r, Vector2i(110, 100), turn):
				_check(Rect2i(110, 100, r.size[0], r.size[1]).has_point(col), "%s turned %d keeps to its square: %s" % [r.id, turn, col])
		s.wrecks.lay(r, Vector3i(110, BED + 1, 100), i + 1)
		_check(s.placed.wrecks.size() == 1 and s.placed.stores.size() == 1, "%s and its chest lie there" % r.id)
		var chest: Dictionary = s.placed.stores[0]
		var n: int = chest.items.slots.filter(func(t: Variant) -> bool: return t != null).size()
		_check(n >= 1 and n <= 5, "its chest holds a few things: %d" % n)
		_check(s.wrecks.last >= 0.0 and s.camps.last < 0.0, "the camps' own day is left alone")
		_check(s.wrecks.due(Vector2(80, 80)).is_empty() and s.wrecks.fits(r, Vector2i(130, 100)) < 0, "no other soon, nor near it")
		_check(not s.placed.take_up(g[0].player, s.placed.wrecks[0]) and s.placed.wrecks.size() == 1, "nobody takes the boat")


func _test_kept_off() -> void:
	var g := _game()
	var s: Session = g[1]
	var r: Dictionary = Records.sunken().filter(func(x: Dictionary) -> bool: return x.id == "tools:sunken_longboat_lies")[0]
	_check(s.wrecks.fits(r, Vector2i(80, 78)) < 0, "none on somebody's screen")
	_check(_game(false)[1].wrecks.fits(r, Vector2i(110, 100)) < 0, "a fishing boat lies in no lake")
	s.world.set_cell(114, BED + 1, 104, Mat.BEACH)
	_check(s.wrecks.fits(r, Vector2i(110, 100)) < 0, "none on an uneven bed")
	for i in 400:
		s.wrecks.step(Wrecks.LOOK_EVERY)
	_check(s.placed.wrecks.is_empty(), "none for one who stays where they are")


func _test_ahead() -> void:
	for sea: bool in [true, false]:
		var g := _game(sea)
		var s: Session = g[1]
		s.wrecks.rng.seed = 5
		var home: Vector3 = g[0].player.at
		for i in 4000:
			g[0].player.at = home + Vector3((i % 2) * 5.0, 0.0, 0.0) * WorldData.CELL
			s.wrecks._were[g[0].player] = Vector2(g[0].player.at.x, g[0].player.at.z) / WorldData.CELL - Vector2(5.0, 0.0)
			s.wrecks.step(Wrecks.LOOK_EVERY)
		_check(s.placed.wrecks.size() == 1 and s.placed.wrecks[0].cell.x > 90, "one boat lies ahead of the one who goes")
		if not sea and s.placed.wrecks.size() == 1:
			_check(s.placed.wrecks[0].item == "tools:sunken_rowboat", "in a lake it is the rowing boat")


## One who dived by the chest has it among the stores at hand, and takes it home.
func _test_chest() -> void:
	var g := _game()
	var s: Session = g[1]
	var who = g[0].player
	var r: Dictionary = Records.sunken()[0]
	s.wrecks.lay(r, Vector3i(110, BED + 1, 100), 0)
	var chest: Dictionary = s.placed.stores[0]
	who.at = Placed.center(chest) + Vector3(0.0, 0.2, 1.4)
	_check(s.placed.stores_near(who.position, Stock.REACH, who).any(func(e: Dictionary) -> bool: return is_same(e, chest)), "a diver opens the chest")
	chest.items.take_all()
	_check(s.placed.take_up(who, chest) and who.inventory.count("tools:sunken_chest") == 1, "empty, it goes home in the bag")
	_check(s.placed.wrecks.size() == 1, "the boat stays")


func _test_save() -> void:
	var a: Wrecks = _game()[1].wrecks
	_check(a.to_saved().is_empty(), "nothing to keep before the first")
	a.clock.day = 30
	a.last = 12.5
	a.last_id = "tools:sunken_ribs_lies"
	var b: Wrecks = _game()[1].wrecks
	b.clock.day = 30
	b.from_saved(JSON.parse_string(JSON.stringify(a.to_saved())))
	_check(b.last == 12.5 and b.last_id == a.last_id, "the day of the last one is kept")
