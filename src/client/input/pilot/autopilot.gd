extends "res://src/client/input/pilot/pilot_house.gd"
## The autopilot of the test page («Тестирование → Игрок»): the player plays by itself, the way a person would, till it is
## turned off: the milestones of the first day (FirstDay), food laid by, tools, a chest, a hut by the ready blueprint, then the
## nearest steps of the knowledge book (NearestSteps), and between them walks into new land. The stick pushed takes the body over
## for a while; the autopilot goes on once it is let go. Everything it does is asked of the server as a player's own taps are, so
## it plays on a server too, where the playtest switches are allowed.

const NearestSteps := preload("res://src/shared/game/player/nearest_steps.gd")

## Seconds the autopilot keeps still after the player's own hand.
const YIELDS := 2.0
## How long an aim that cannot be come to is left alone, ms.
const AIM_LEFT_MS := 300000
## Food kept in the bag for the way, and the free slots under which the bag is emptied.
const FOOD_KEPT := 4
const FREE_SLOTS := 2
## The longest one job goes on, seconds.
const JOB_MOST := 200.0
## How many seconds of work go by between two looks round for nothing.
const IDLES := 45.0
## The kinds of tools it wants once the first day is done, in order.
const TOOLS := ["knife", "pickaxe", "shovel"]

var _yield := 0.0
var _steps: Array = []
var _steps_at := -1000000
var _idle_in := IDLES


func turn(to: bool) -> void:
	if on == to:
		return
	_stop_walk()
	_job = {}
	_skip = {}
	_looking = {}
	_wait = 0.6
	_yield = 0.0
	_sack = Vector3.INF
	_water_ring = -1
	_warming = false
	on = to
	goal = ""
	doing = ""
	doing_what = ""
	if to:
		# The tables of what gives what and the book's steps are made now, not at the first step.
		sources("")
		_steps_at = -1000000
		_book_steps()
		var lock = game.controls.work_lock
		lock.let_go()
		var fire := _placed_near(func(e: Dictionary) -> bool: return Placed.is_fire(e), 48.0)
		_camp = Placed.center(fire) if not fire.is_empty() and _on_open_land(fire.cell) else Vector3.INF
	Journal.info("game", "autopilot: %s" % ("on" if to else "off"))
	changed.emit()


## A frame of the game; called by Main whether the player plays, sleeps or lies dead (`playing`: no window of the menu holds it).
func step(delta: float, playing: bool) -> void:
	if not on:
		return
	if game.character.is_dead():
		_dead(delta)
		return
	_dead_for = 0.0
	if _vitals().asleep:
		_tell("[pilot_sleeps]")
		return
	if not playing:
		return
	if game.controls.steered() or game.controls.acts():
		if _yield <= 0.0:
			_stop_walk()
			_tell("[pilot_yields]")
		_yield = YIELDS
		return
	if _yield > 0.0:
		_yield -= delta
		return
	_spent += delta
	if not _job.is_empty() and _spent > JOB_MOST:
		_give_up("it takes too long")
		return
	if _wait > 0.0:
		_wait -= delta
		return
	if _needs(delta):
		return
	if not _job.is_empty():
		if _job.what == "build":
			_run_build(delta)
		else:
			_run(delta)
		return
	if _no_ways > 1:
		_climb_up()
		return
	_idle_in -= delta
	if _idle_in <= 0.0:
		_idle_in = _rng.randf_range(IDLES * 0.6, IDLES * 1.6)
		_look_about()
		return
	_next()


## A moment for nothing: the body looks another way.
func _look_about() -> void:
	var way := _rng.randf() * TAU
	game.player.facing = SpriteSheet.direction_of(Vector2(cos(way), sin(way)))
	_wait = _rng.randf_range(0.6, 1.6)


## What comes next: what lies about is picked up, the bag emptied, then the first of the aims that can be come nearer to.
func _next() -> void:
	if Time.get_ticks_msec() < _litter_until:
		var drop := _littered()
		if not drop.is_empty():
			_take_up(drop)
			return
		_litter_until = 0
	if not _looking.is_empty():
		# The look round goes on where it was.
		_seek(_looking.ids)
		return
	if _sets_station() or _empties_bag() or _dresses():
		return
	if _comes_nearer(_aims()) or _comes_nearer(_book_aims()):
		return
	if goal != "":
		goal = ""
		changed.emit()
	_wander()


## Works at the first of `aims` that can be come nearer to; false with none.
func _comes_nearer(aims: Array) -> bool:
	for aim: Array in aims:
		var key: String = "aim " + aim[0]
		if _left_alone(key):
			continue
		var how: String = aim[1].call()
		if how == "busy":
			if goal != aim[0]:
				goal = aim[0]
				changed.emit()
			return true
		_leave_alone(key, AIM_LEFT_MS if how == "no" else 3000)
	return false


## The aims in the order they are gone for: [the thing it is for (an item id, or a key), the work at it].
func _aims() -> Array:
	var out := []
	var first: Dictionary = FirstDay.next(game)
	if not first.is_empty() and first.item != "" and first.when != "dusk":
		out.append([_canon(first.item), _first_day.bind(first)])
	out.append(["[pilot_food]", _food])
	for kind: String in TOOLS:
		if Tools.best_of(game.character.inventory, kind) == "":
			var id := _simplest_tool(kind)
			if id != "":
				out.append([id, _get_thing.bind(id, 1)])
	var chest := _simplest_chest()
	if chest != "" and _placed_near(func(e: Dictionary) -> bool: return e.item == chest, STATION_FAR).is_empty():
		out.append([chest, _placed.bind(chest)])
	out.append(["[pilot_house]", _house])
	return out


## The aims after all those: the nearest steps of the knowledge book.
func _book_aims() -> Array:
	return _book_steps().map(func(s: Dictionary) -> Array: return [_canon(s.item), _get_thing.bind(_canon(s.item), 1)])


## The milestone `s` of the first day: its thing had, or set down too where the milestone is done by that.
func _first_day(s: Dictionary) -> String:
	var id := _canon(s.item)
	if s.done == "had":
		return _get_thing(id, 1)
	return "have" if not _placed_near(func(e: Dictionary) -> bool: return e.item == id, STATION_FAR).is_empty() else _placed(id)


## Thing `id` made and set down by the camp.
func _placed(id: String) -> String:
	if _has(id) > 0:
		return "busy" if _set_down(id) or not _job.is_empty() else "no"
	return _get_thing(id, 1)


## Something to eat laid by: what is ripe near, meat or mushrooms roasted.
func _food() -> String:
	var n := 0
	for s: Variant in game.character.slots():
		if s is Array and Tools.use_of(s[0]) == "eat" and Items.food(s[0]) > 0.0 and not _harms(s[0]):
			n += int(s[1])
	if n >= FOOD_KEPT:
		return "have"
	sources("")
	# A beast taken is cut up and roasted.
	for r: Dictionary in _roasts:
		if not _left_alone(r.id) and _roasts[r].any(func(id: String) -> bool: return _has(id) > 0):
			return _get_thing(r.makes, _has(r.makes) + 1)
	var raw := _found_food.filter(func(id: String) -> bool:
		return not _left_alone(id) and not _harms(id) and (sources(id).has("fruits") or sources(id).has("plants")))
	if _weapon() != "":
		raw.append_array(_beast_things.filter(func(id: String) -> bool: return not _left_alone(id)))
	return _seek(raw) if not raw.is_empty() else "no"


## The nearest steps of the knowledge book, looked up anew every half a minute.
func _book_steps() -> Array:
	if Time.get_ticks_msec() - _steps_at > 30000:
		_steps_at = Time.get_ticks_msec()
		_steps = NearestSteps.of(game.workshop.knowledge, 8)
	return _steps


## Whatever lies within LITTER_FAR of the body.
func _littered() -> Dictionary:
	var best := {}
	var best_way := LITTER_FAR * CELL
	for d: Array in game.world.drops_at(WorldData.chunk_key(_col().x, _col().y)):
		var way := _flat(d[1], _feet())
		if way < best_way and not _left_alone(d[1]) and not _left_alone("take " + _canon(d[0])) and absf(d[1].y - _feet().y) < 2.0 and _bag().room_for(d[0]) > 0:
			best_way = way
			best = {"what": "take", "at": d[1], "key": d[1], "cell": Vector3i((d[1] / CELL).floor()), "item": _canon(d[0])}
	return best


## A station made goes to its place in the camp at once.
func _sets_station() -> bool:
	if _left_alone("station"):
		return false
	_leave_alone("station", 3000)
	var i := _slot(func(id: String) -> float:
		return 1.0 if Crafting.works_at(id) and str(Items.get_item(id).get("prop", "")) != "" and _station(id).is_empty() else 0.0)
	return i >= 0 and _set_down(game.character.slots()[i][0])


# --- The bag and the clothes --------------------------------------------------------------


func _simplest_chest() -> String:
	var best := ""
	var most := INF
	sources("")
	for id: String in _of_class.get("chest", []):
		var room := int(Items.get_item(id).get("storage", 0))
		if room > 0 and room < most and not _ways_to(id).is_empty():
			best = id
			most = room
	return best


## The bag is nearly full or too heavy: what is no tool and no food goes into the chests by the camp; with none there the largest stack of
## what the ground gives is thrown away.
func _empties_bag() -> bool:
	var slots: Array = game.character.slots()
	if slots.count(null) >= FREE_SLOTS and not _bag().overloaded() or _left_alone("bag"):
		return false
	_leave_alone("bag", 20000)
	var chest := _placed_near(func(e: Dictionary) -> bool: return str(Items.get_item(e.item).get("prop", "")) == "chest", STATION_FAR)
	if not chest.is_empty():
		var stays := []
		for s: Variant in slots:
			if s is Array and not stays.has(s[0]) and (Items.food(s[0]) > 0.0 or Items.get_item(s[0]).get("tool", "none") != "none" or str(Items.get_item(s[0]).get("prop", "")) != ""):
				stays.append(s[0])
		_take_up({"what": "stow", "at": Placed.center(chest), "cell": chest.cell, "stays": stays.slice(0, 16)})
		return true
	var worst := -1
	var most := 0
	for i in slots.size():
		if slots[i] is Array and int(slots[i][1]) > most and sources(_canon(slots[i][0])).keys() == ["dig"]:
			worst = i
			most = int(slots[i][1])
	if worst < 0:
		return false
	_tell("[pilot_throws]", slots[worst][0])
	_leave_alone(_canon(slots[worst][0]), 1000)
	game.net.request(Protocol.THROW, [worst, most])
	_litter_until = 0
	_wait = 1.0
	return true


## Clothes of the bag go on where nothing is worn yet.
func _dresses() -> bool:
	if _left_alone("dress"):
		return false
	_leave_alone("dress", 5000)
	var worn: Dictionary = _bag().gear
	var i := _slot(func(id: String) -> float:
		var on_what := Items.wear_on(id)
		return 1.0 if on_what != "" and worn.get(on_what) == null and not _left_alone("wear " + id) else 0.0)
	if i < 0:
		return false
	var id: String = game.character.slots()[i][0]
	_leave_alone("wear " + id)
	_tell("[pilot_dresses]", id)
	game.net.request(Protocol.WEAR, [i])
	_wait = 1.0
	return true
