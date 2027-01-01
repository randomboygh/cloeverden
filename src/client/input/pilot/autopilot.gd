extends "res://src/client/input/pilot/pilot_bag.gd"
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
## Food kept in the bag for the way.
const FOOD_KEPT := 4
## The longest one job goes on, seconds.
const JOB_MOST := 200.0
## How long one aim is worked at, seconds, before the next has its turn; how long nothing may come of anything, and how near one place
## the body is then, cells (_stuck).
const AIM_MOST := 420.0
const STUCK_MOST := 75.0
const STUCK_NEAR := 6.0
## How many seconds of work go by between two looks round for nothing.
const IDLES := 45.0
## The kinds of tools it wants once the first day is done, in order.
const TOOLS := ["knife", "pickaxe", "shovel"]

var _yield := 0.0
var _steps: Array = []
var _steps_at := -1000000
var _idle_in := IDLES
## How long the present aim is worked at, and the blocks its house lacked then.
var _aim_for := 0.0
var _aim_left := 0
## The watch over the body getting anywhere (_stuck): what it had come to and where it stood then, how long ago.
var _got := 0
var _got_at := Vector3.ZERO
var _got_for := 0.0


func turn(to: bool) -> void:
	if on == to:
		return
	_stop_walk()
	_job = {}
	_skip = {}
	_looking = {}
	_forget_thoughts()
	_shuts_bag(true)
	_wait = 0.6
	_yield = 0.0
	_sack = Vector3.INF
	_water_ring = -1
	_warming = false
	_water_legs = 0
	_no_water_until = 0
	_bad_banks = []
	_last_water = null
	_spurned = {}
	_heaps.clear()
	_uses_until = 0
	_emptying = false
	_got_for = 0.0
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
	_shuts_bag(false, delta)
	if game.controls.steered() or game.controls.acts():
		if _yield <= 0.0:
			_stop_walk()
			_shuts_bag(true)
			_tell("[pilot_yields]")
		_yield = YIELDS
		return
	if _yield > 0.0:
		_yield -= delta
		return
	_spent += delta
	_aim_for += delta
	if _stuck(delta):
		return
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


## Whether nothing has come of anything for STUCK_MOST seconds, the body about one place: nothing had or lost, no blow that told, no
## need met. Whatever it was at is left then, and it goes somewhere else.
func _stuck(delta: float) -> bool:
	var v = _vitals()
	var things: Array = game.placed.things
	var got := hash([game.character.slots().map(func(s: Variant) -> Variant: return [s[0], s[1]] if s is Array else null), game.controls.works,
		things.size(), _planned().size(), int(v.water / 4.0), int(v.warmth / 4.0), _queue().size()])
	if got != _got or _flat(_feet(), _got_at) > STUCK_NEAR * CELL or _job.get("what", "") in ["craft", "cook"]:
		_got = got
		_got_at = _feet()
		_got_for = 0.0
		return false
	_got_for += delta
	if _got_for < STUCK_MOST:
		return false
	_got_for = 0.0
	_think("[pilot_th_stuck]")
	Journal.info("game", "autopilot: stuck at %s %s for %s" % [doing, doing_what, goal], true)
	if not _job.is_empty():
		_give_up("nothing comes of anything here")
	if goal != "":
		_leave_alone("aim " + goal, AIM_LEFT_MS)
	_looking = {}
	_water_ring = -1
	_warming = false
	_no_water_until = Time.get_ticks_msec() + 30000
	_no_warmth_until = Time.get_ticks_msec() + 30000
	_wander()
	return true


## Whether aim `id` is the house and it has more blocks than when it was last asked about: building goes on as long as it gets on.
func _house_grows(id: String) -> bool:
	if id != "[pilot_house]" or _site == null:
		return false
	var left := _ghosts().size()
	if left == _aim_left:
		return false
	_aim_left = left
	_aim_for = 0.0
	return true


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
	var aims := _aims()
	_ahead = (aims + _book_aims().slice(0, 3)).map(func(a: Array) -> String: return a[0]).filter(func(id: String) -> bool: return not id.begins_with("["))
	if _sets_station() or _empties_bag() or _dresses():
		return
	if _comes_nearer(aims) or _comes_nearer(_book_aims()):
		return
	if goal != "":
		goal = ""
		changed.emit()
	_wander()


## Works at the first of `aims` that can be come nearer to; false with none.
func _comes_nearer(aims: Array) -> bool:
	for n in aims.size():
		var aim: Array = aims[n]
		var key: String = "aim " + aim[0]
		if _left_alone(key):
			continue
		if goal == aim[0] and _aim_for > AIM_MOST and not _house_grows(aim[0]):
			Journal.info("game", "autopilot: %s takes too long, left for a while" % aim[0], true)
			_looking = {}
			_aim_for = 0.0
			_leave_alone(key, AIM_LEFT_MS)
			continue
		_way_now = ""
		var said := thoughts.size()
		var how: String = aim[1].call()
		if how == "busy":
			if way != _way_now and _way_now != "":
				way = _way_now
				changed.emit()
			if goal != aim[0]:
				goal = aim[0]
				way = _way_now
				hint = aim[2] if aim.size() > 2 else []
				later = aims.slice(n + 1).filter(func(a: Array) -> bool: return not _left_alone("aim " + a[0]) and a[0] != goal).map(func(a: Array) -> String: return a[0])
				if hint.is_empty():
					_think("[pilot_th_aim]", [goal])
				else:
					_think("[pilot_th_hint]", hint)
				if said < thoughts.size():
					# What it is for comes before what was thought on the way to it.
					thoughts.insert(mini(said, thoughts.size() - 1), thoughts.pop_back())
				_aim_for = 0.0
				_aim_left = 0
				changed.emit()
			return true
		if how == "no":
			_think("[pilot_th_later]", [aim[0]])
		_leave_alone(key, AIM_LEFT_MS if how == "no" else 3000)
	return false


## The aims in the order they are gone for: [the thing it is for (an item id, or a key), the work at it].
func _aims() -> Array:
	var out := []
	var first: Dictionary = FirstDay.next(game)
	if not first.is_empty() and first.item != "":
		# The newcomer's hints come before everything of its own choice, in their order.
		var all := FirstDay.steps(game)
		out.append([_canon(first.item), _first_day.bind(first), [all.find(first) + 1, all.size(), first.title]])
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
	if s.when == "dusk":
		return _night_fire(id)
	return "have" if not _placed_near(func(e: Dictionary) -> bool: return e.item == id, STATION_FAR).is_empty() else _placed(id)


## The fire of the night: fire `id` set down by the camp and lit.
func _night_fire(id: String) -> String:
	var e := _fire_near()
	if e.is_empty():
		return _placed(id)
	if e.lit:
		return "have"
	if _fuel_slot(e) < 0:
		var fuel := _get_thing(_simplest_fuel(e), 2)
		return fuel if fuel == "busy" else "no"
	_take_up({"what": "fire", "at": Placed.center(e), "cell": e.cell, "item": e.item})
	return "busy"


## What the present aim takes: [item id, how many at hand, how many are needed], [] with nothing to count.
func parts() -> Array:
	var r := Crafting.get_recipe(way) if way != "" else {}
	var stock = game.workshop.stock()
	if r.is_empty():
		return []
	var out := []
	for key: String in Crafting.takes(r):
		var need := int(r.needs.get(key, r.get("any", {}).get(key.trim_prefix(Crafting.GROUP), 0)))
		var have: int = Crafting.group_count(r, key.trim_prefix(Crafting.GROUP), stock) if key.begins_with(Crafting.GROUP) else stock.count(key)
		out.append([_canon(Crafting.items_for(key)[0]), have, need])
	return out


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
		if way < best_way and not _in_heap(d[1]) and not _left_alone(d[1]) and not _left_alone("take " + _canon(d[0])) and absf(d[1].y - _feet().y) < 2.0 and _bag().room_for(d[0]) > 0 \
				and _worth_taking(_canon(d[0])):
			best_way = way
			best = {"what": "take", "at": d[1], "key": d[1], "cell": Vector3i((d[1] / CELL).floor()), "item": _canon(d[0])}
	return best


## A station made goes to its place in the camp at once.
func _sets_station() -> bool:
	if _left_alone("station"):
		return false
	_leave_alone("station", 3000)
	var i := _slot(func(id: String) -> float:
		return 1.0 if Crafting.works_at(id) and _station(id).is_empty() else 0.0)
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


## Clothes of the bag go on where nothing is worn yet.
func _dresses() -> bool:
	if _left_alone("dress"):
		return false
	_leave_alone("dress", 5000)
	var i := _slot(func(id: String) -> float: return 1.0 if _wears(id) and not _left_alone("wear " + id) else 0.0)
	if i < 0:
		return false
	var id: String = game.character.slots()[i][0]
	if _opens_bag("bag", i):
		_leave_alone("dress", 0)
		return true
	_leave_alone("wear " + id)
	_tell("[pilot_dresses]", id)
	game.net.request(Protocol.WEAR, [i])
	_wait = 1.0
	return true
