extends "res://src/client/input/pilot/pilot_make.gd"
## The sixth part of the autopilot: what the body needs comes before any work (_needs): a beast that attacks is fought or
## run from, wounds are bound, thirst, hunger and cold are seen to, the night is slept through by the fire, the fallen come
## back to life and go for their sack.

const SelfCare := preload("res://src/client/input/work/self_care.gd")

## The bars (0 to 100) under which the body is seen to, and the one it drinks up to.
const THIRST := 40.0
const QUENCHED := 92.0
const HUNGER := 45.0
const STARVES := 22.0
const CHILLY := 38.0
const WARMED := 70.0
const WEARY := 88.0
## How near the fire it warms at, world units, and how near an angry beast is met, cells.
const BY_FIRE := 1.8
const DANGER := 9.0
## The health under which it runs from a beast rather than fights.
const WOUNDED := 35.0
## Seconds the fallen lie before they come back.
const LIES := 5.0
## How far from the place of the fall its sack may have come to lie, world units, and how many times it is gone for.
const SACK_NEAR := 3.0
const SACK_TRIES := 6
## The look for open water: how far, cells, and every how many of them.
const WATER_FAR := 60
const WATER_STEP := 2
## How far from a bank not come to no other is tried, cells, how many banks are kept in mind so, and how far water once drunk from is
## gone back to.
const BANK_NEAR := 7.0
const BANKS := 12
const WATER_KNOWN := 260.0

var _dead_for := 0.0
## Where the sack was left, INF for none.
var _sack := Vector3.INF
var _sack_tries := 0
## The body warms by the fire till it is WARMED.
var _warming := false
## The rings of the look for water: the one looked at now, -1 for no look going on.
var _water_ring := -1
var _no_water_until := 0
## The legs gone for water, the banks not come to: [cell, till when], and where water was last drunk, null for nowhere.
var _water_legs := 0
var _bad_banks := []
var _last_water: Variant = null
var _no_warmth_until := 0
var _no_sleep_until := 0
var _run_until := 0


## The bag's best food by hand: what fills most first when hungry; what does harm only when starving. -1 for none.
func _food_slot() -> int:
	var starves: bool = _vitals().satiety < STARVES
	return _slot(func(id: String) -> float:
		if Tools.use_of(id) != "eat" or Items.food(id) <= 0.0:
			return 0.0
		var bad: bool = _harms(id)
		return 0.0 if bad and not starves else Items.food(id) * (0.1 if bad else 1.0))


## Whether eating `id` as it is does harm: a poisonous mushroom.
static func _harms(id: String) -> bool:
	var item := Items.get_item(id)
	return float(item.get("sickens", 0.0)) > 0.0 or float(item.get("visions", 0.0)) > 0.0 or Items.heal(id) < 0.0


## What the body needs now, a frame of it: true while it is seen to and the work waits.
func _needs(delta: float) -> bool:
	return _fights(delta) or _binds() or _drinks(delta) or _eats() or _keeps_warm(delta) or _sleeps(delta) or _fetches_sack()


# --- Beasts -------------------------------------------------------------------------------


func _fights(delta: float) -> bool:
	var foe = null
	var near := DANGER * CELL
	var angry: Dictionary = _walk().beasts_near(true, DANGER)
	for a in game.wildlife.animals:
		if angry.has(a.id) and _flat(a.pos, _feet()) < near:
			near = _flat(a.pos, _feet())
			foe = a
	if foe == null:
		return false
	_shuts_bag(true)
	if not _job.is_empty() and _job.what != "hunt":
		_done()
		_wait = 0.0
	if _weapon() == "" or _vitals().health < WOUNDED or not _vitals().can("swing"):
		_flees(foe)
		return true
	_tell("[pilot_fights]")
	if near > BY_BEAST:
		if not _walk().walking() or _walked > 0.5:
			_walking = true
			_walked = 0.0
			_walk().start(foe.pos, BY_BEAST * 0.8, Vector3i((foe.pos / CELL).floor()), Callable(), true, false, false)
		_walked += delta
		return true
	_stop_walk()
	_face(foe.pos)
	_hold(_weapon())
	if game.controls.cooldown <= 0.0:
		game.controls.act_in_front()
	return true


func _flees(foe) -> void:
	_tell("[pilot_flees]")
	if Time.get_ticks_msec() < _run_until and _walk().walking():
		return
	var off := Vector2(_feet().x - foe.pos.x, _feet().z - foe.pos.z)
	_heading = off.angle() if off.length() > 0.01 else _rng.randf() * TAU
	var to := _leg_end()
	if to.is_finite():
		_run_until = Time.get_ticks_msec() + 4000
		_walking = true
		_walk().start(to, 2.0 * CELL, Vector3i((to / CELL).floor()), Callable(), true, false, true)


# --- Wounds, thirst, hunger ---------------------------------------------------------------


func _binds() -> bool:
	var i := SelfCare.medicine(game.character)
	if i < 0 or game.controls.cooldown > 0.0 or _left_alone("bind"):
		return false
	if _opens_bag("bag", i):
		return true
	_leave_alone("bind", 4000)
	_tell("[pilot_binds]")
	game.net.request(Protocol.EAT, [i])
	_wait = 1.2
	return true


func _eats() -> bool:
	var v = game.character.vitals
	if v.satiety > HUNGER or _left_alone("eat"):
		return false
	var i := _food_slot()
	if i < 0:
		return false
	_think("[pilot_th_hungry]", [int(v.satiety)])
	_stop_walk()
	if _opens_bag("bag", i):
		return true
	_leave_alone("eat", 2500)
	_tell("[pilot_eats]", game.character.slots()[i][0])
	game.net.request(Protocol.EAT, [i])
	_wait = 1.5
	return true


func _drinks(delta: float) -> bool:
	var v = game.character.vitals
	if _job.get("what", "") == "drink":
		_drink_on(delta)
		return true
	if v.water > THIRST or Time.get_ticks_msec() < _no_water_until:
		return false
	var i := _slot(func(id: String) -> float: return Items.drink(id) if Tools.use_of(id) == "eat" and Items.drink(id) > Items.food(id) else 0.0)
	_think("[pilot_th_thirsty]", [int(v.water)])
	if i >= 0 and not _left_alone("sip"):
		if _opens_bag("bag", i):
			return true
		_leave_alone("sip", 2500)
		_tell("[pilot_drinks]")
		game.net.request(Protocol.EAT, [i])
		_wait = 1.5
		return true
	if _left_alone("sip") and i >= 0:
		return false
	# On the way to where there may be water.
	if _job.get("for_water", false):
		_run(delta)
		return true
	# The work at hand is finished first, unless the thirst is great.
	if not _job.is_empty() and v.water > 25.0 and _job.what != "leg" and _job.what != "stroll":
		return false
	if _no_ways > 1:
		# In a pit no water is come to.
		_climb_up()
		_job.for_water = true
		return true
	if _water_ring < 0:
		if not _job.is_empty():
			_done()
		_water_ring = 0
	_tell("[pilot_looks_for_water]")
	var bank: Variant = _look_for_water()
	if bank == null:
		return true
	_water_ring = -1
	if bank is Dictionary:
		_water_legs = 0
		_take_up(bank)
	elif _last_water is Vector3i and _flat(_middle(_last_water), _feet()) > WATER_FAR * 0.6 * CELL and _flat(_middle(_last_water), _feet()) < WATER_KNOWN * CELL \
			and not _left_alone(_last_water):
		# Back to where it drank last.
		_go_for_water(_middle(_last_water), 24.0, _last_water)
	else:
		# None in sight: on into new land, and a look round from there.
		_water_legs += 1
		_think("[pilot_th_no_water]")
		var to := _leg_end()
		if _water_legs > LEGS or not to.is_finite():
			_water_legs = 0
			_no_water_until = Time.get_ticks_msec() + 60000
			return false
		_go_for_water(to, 3.0, Vector3i((to / CELL).floor()))
	return true


## Sets out for `at`, `reach` cells near it, to look for water there.
func _go_for_water(at: Vector3, reach: float, cell: Vector3i) -> void:
	_take_up({"what": "stroll", "at": at, "cell": cell, "reach": reach, "for_water": true})
	_tell("[pilot_looks_for_water]")


## Whether water `cell` lies by a bank that could not be come to a while ago.
func _bad_bank(cell: Vector3i) -> bool:
	return _bad_banks.any(func(b: Array) -> bool: return b[1] > Time.get_ticks_msec() and Vector3(b[0]).distance_to(Vector3(cell)) < BANK_NEAR)


## Looks for fresh open water with ground to stand on beside it, a frame of it: null while it looks, a job, false for none.
func _look_for_water() -> Variant:
	var w = game.world
	var until := Time.get_ticks_usec() + LOOK_USEC
	while _water_ring <= WATER_FAR:
		for i in range(0, maxi(1, 8 * _water_ring), WATER_STEP):
			var col := _col() + WorkField.ring_col(_water_ring, i)
			if w.chunk_at(col.x, col.y) == null:
				continue
			var top: int = w.surface_y(col.x, col.y)
			if top < 1 or w.get_cell(col.x, top - 1, col.y) == Mat.WATER or absf(top - _feet().y / CELL) > 14.0 or w.trees.has(col):
				continue
			for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				var x := col.x + step.x
				var z := col.y + step.y
				for y in [top - 1, top - 2]:
					if w.get_cell(x, y, z) == Mat.WATER and not w.frozen_at(x, z) and not _bad_bank(Vector3i(x, y, z)) \
							and game.actions.fresh_water((Vector3(x, y, z) + Vector3(0.5, 0.5, 0.5)) * CELL):
						return {"what": "drink", "cell": Vector3i(col.x, top, col.y), "key": Vector3i(x, y, z), "at": _top_of(Vector3i(col.x, top - 1, col.y)),
							"water": _middle(Vector3i(x, y, z)), "was": 0.0, "sips": 0}
		_water_ring += WATER_STEP if _water_ring > 8 else 1
		if Time.get_ticks_usec() > until:
			return null
	return false


func _drink_on(delta: float) -> void:
	var bank: Vector3i = _job.key
	var there := _go(_job.at, 1.2 * CELL, _job.cell, delta)
	if _job.is_empty():
		_no_bank(bank)
		return
	if not there:
		return
	var v = game.character.vitals
	if v.water >= QUENCHED:
		_last_water = bank
		_done(0.6)
		return
	if game.controls.cooldown > 0.0:
		return
	if v.water <= _job.was + 0.5:
		_job.sips += 1
		if _job.sips > 4:
			_give_up("the water is not reached")
			_no_bank(bank)
			return
	else:
		_job.sips = 0
	_job.was = v.water
	_face(_job.water)
	_hold("")
	game.controls.act_in_front()


func _no_bank(cell: Vector3i) -> void:
	_bad_banks.append([cell, Time.get_ticks_msec() + SKIP_MS])
	if _bad_banks.size() > BANKS:
		_bad_banks.pop_front()


# --- Cold and the night -------------------------------------------------------------------


func _fire_near() -> Dictionary:
	return _placed_near(func(e: Dictionary) -> bool: return Placed.is_fire(e), STATION_FAR * 2.0)


func _keeps_warm(delta: float) -> bool:
	var v = game.character.vitals
	if not _warming and v.warmth > CHILLY or Time.get_ticks_msec() < _no_warmth_until:
		return false
	var e := _fire_near()
	if v.warmth > WARMED or e.is_empty():
		_warming = false
		return false
	if not _warming:
		_warming = true
		_think("[pilot_th_cold]")
		if not _job.is_empty():
			_done()
	return _by_fire(e, delta, "[pilot_warms]")


## Sits down by fire `e`, burning: true while it goes on.
func _by_fire(e: Dictionary, delta: float, say: String) -> bool:
	if not _job.is_empty():
		_run(delta)
		return true
	if not e.lit or float(e.get("fuel", 99.0)) < 20.0:
		if _fuel_slot(e) >= 0 and not _left_alone(e.cell):
			_take_up({"what": "fire", "at": Placed.center(e), "cell": e.cell, "item": e.item})
			return true
		if not e.lit:
			if _get_thing(_simplest_fuel(e), 2) != "busy":
				# None to be had, or it lies in a chest: the fire does not burn now.
				_warming = false
				_no_warmth_until = Time.get_ticks_msec() + 60000
				return false
			return true
	_tell(say)
	if _flat(Placed.center(e), _feet()) > BY_FIRE:
		_take_up({"what": "home", "at": Placed.center(e), "cell": e.cell, "reach": BY_FIRE / CELL - 0.4})
		return true
	_face(Placed.center(e))
	if not _left_alone("sit"):
		_leave_alone("sit", 20000)
		_gesture("sit")
	_wait = 0.5
	return true


func _is_night() -> bool:
	return _walk().daylight() < 0.3


## In the dark the body goes to its camp and sleeps there; not tired yet, it works on by the light it has.
func _sleeps(delta: float) -> bool:
	var v = game.character.vitals
	if not (_is_night() and v.energy < WEARY or v.energy < 20.0) or Time.get_ticks_msec() < _no_sleep_until:
		return false
	_think("[pilot_th_night]")
	if not _job.is_empty():
		if _job.what in ["leg", "stroll"]:
			_done()
		else:
			return false
	var bed := _placed_near(func(e: Dictionary) -> bool: return Placed.is_bed(e) and not game.placed.strangers(game.character, e), 120.0)
	if bed.is_empty() and not _left_alone("bed"):
		# A bed of the bag is laid out for the night.
		_leave_alone("bed", 60000)
		var i := _slot(func(id: String) -> float: return float(Items.get_item(id).get("bedding", 1.0)) if _is_bed(id) else 0.0)
		if i >= 0 and _set_down(game.character.slots()[i][0]):
			return true
	var to := bed if not bed.is_empty() else _fire_near()
	if not to.is_empty() and _flat(Placed.center(to), _feet()) > 3.0 * CELL:
		_take_up({"what": "home", "at": Placed.center(to), "cell": to.cell, "reach": 2.6})
		return true
	_tell("[pilot_sleeps]")
	_no_sleep_until = Time.get_ticks_msec() + 20000
	game.net.request(Protocol.SLEEP, [true])
	_wait = 1.5
	return true


# --- Death --------------------------------------------------------------------------------


## The fallen lie a while, then come back at their fire, as the button of the death screen does.
func _dead(delta: float) -> void:
	_tell("[pilot_fell]")
	if _dead_for == 0.0:
		_sack = _feet()
		_sack_tries = 0
		_done()
	_dead_for += delta
	if _dead_for > LIES and _dead_for < 900.0:
		_dead_for = 1000.0
		game.net.request(Protocol.REVIVE, [game.character.respawn_points()[0][1]])
	elif _dead_for > 1004.0:
		_dead_for = LIES


## Goes for the sack of the last death by day: up to it, then takes it by hand, SACK_TRIES times at the most.
func _fetches_sack() -> bool:
	if not _sack.is_finite() or not _job.is_empty() or _is_night() or _left_alone("sack"):
		return false
	var lies := {}
	for d: Array in game.world.drops_at(WorldData.chunk_key(floori(_sack.x / CELL), floori(_sack.z / CELL))):
		if d[0] == Items.SACK and _flat(d[1], _sack) < SACK_NEAR:
			lies = {"what": "take", "at": d[1], "cell": Vector3i((d[1] / CELL).floor()), "item": Items.SACK}
	_sack_tries += 1
	if _sack_tries > SACK_TRIES or lies.is_empty() and _flat(_sack, _feet()) < SACK_NEAR:
		_sack = Vector3.INF
		return false
	_leave_alone("sack", 1500)
	_take_up(lies if not lies.is_empty() else {"what": "sack", "at": _sack + HANDS_UP, "cell": Vector3i((_sack / CELL).floor())})
	_tell("[pilot_sack]")
	return true
