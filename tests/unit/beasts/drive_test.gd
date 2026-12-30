extends "res://tests/unit/beasts/dog_test.gd"
## The dog drives the flock home (WildlifeDrive; decision 404): round behind them, through a shut gate it pushes open and that
## swings to after the last, to where each lived; what it does not take, and what ends a drive.

const Gates := preload("res://src/shared/game/placed/gates.gd")

const SHEEP := "animals:sheep"
const FEEDER := "animals:feeder"


func run() -> void:
	_test_drives_home()
	_test_not_driven()
	_test_foreign_gate()
	_test_ended()
	_test_driven_saved()


## A pen of 14 by 12 cells round its owner's yard, its wicket shut to the south, a feeder in it; the dog and six sheep out on the grass.
func _farm() -> Dictionary:
	var made := _dog_made()
	var life: Wildlife = made[3]
	var who: Master = made[2]
	var placed := _placed(life.world)
	life.placed = placed
	var c := Vector3i((who.position / WorldData.CELL).floor()) + Vector3i(0, 0, -30)
	for x in range(-7, 8):
		for z in range(-6, 7):
			if absi(x) == 7 or absi(z) == 6:
				placed.put("tools:wicket" if x == 3 and z == 6 else "tools:fence", c + Vector3i(x, 0, z), {"turn": 0 if absi(z) == 6 else 1})
	var gate: Dictionary = placed.at(c + Vector3i(3, 0, 6))
	var actions := WorldActions.new(life.world, made[4], Rules.new())
	actions.wildlife = life
	actions.placed = placed
	var yard := Yard.new()
	yard.world = life.world
	yard.placed = placed
	yard.clock = made[4]
	yard.wildlife = life
	yard.actions = actions
	actions.yard = yard
	life.kept_otherwise.connect(yard.tell)
	var gates := Gates.new()
	gates.placed = placed
	gates.wildlife = life
	placed.opened.connect(gates.swung)
	life.drove_through.connect(gates.behind)
	placed.put(FEEDER, c + Vector3i(-2, 0, -3), {})
	var home := (Vector3(c) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL
	var flock := []
	for i in 6:
		var a := _tame_dog(life, who.position + Vector3([-6, -3, 4, 8, 1, 5][i], 0.0, [3, 5, 6, 1, 8, -2][i]), SHEEP)
		a.lived_at = home
		a.stay = a.pos
		flock.append(a)
	return {"made": made, "life": life, "who": who, "dog": made[1], "placed": placed, "gate": gate, "gates": gates, "actions": actions, "yard": yard,
		"flock": flock, "home": home}


func _inside(f: Dictionary, a) -> bool:
	return absf(a.pos.x - f.home.x) < 3.5 and absf(a.pos.z - f.home.z) < 3.0


func _run_farm(f: Dictionary, seconds: float) -> void:
	for i in roundi(seconds * 30.0):
		f.made[4].time_of_day += f.made[4].days(1.0 / 30.0)
		f.life.update(1.0 / 30.0)
		if i % 15 == 0:
			f.gates.step([f.who], 0.5)
			f.yard.step(0.5)


func _test_drives_home() -> void:
	var f := _farm()
	_check(not f.actions.ask(f.who, f.dog.id, "drive").is_empty() and f.dog.drive != null, "told to, the dog sets off")
	var opened := [false]
	f.placed.opened.connect(func(e: Dictionary) -> void: opened[0] = opened[0] or e.open)
	var t := 0.0
	while t < 120.0 and f.dog.drive != null:
		_run_farm(f, 1.0)
		t += 1.0
	_check(f.flock.all(func(a) -> bool: return _inside(f, a) and a.stay == f.home), "all are home in %d s and live there: %s" % [t, f.flock.map(func(a) -> Vector3: return a.pos - f.home)])
	_check(opened[0], "the dog pushed the shut wicket open")
	_run_farm(f, 12.0)
	_check(not f.gate.open, "and it swung to behind the last")
	_check(_off(f.dog, f.who) < 3.5, "the dog is back by its owner: %.1f" % _off(f.dog, f.who))


## Hungry, or lying hurt, the dog does not go; nobody out, or nowhere to live, there is nobody to drive.
func _test_not_driven() -> void:
	var f := _farm()
	f.dog.food = 0.0
	_check(f.actions.ask(f.who, f.dog.id, "drive").is_empty() and f.dog.drive == null, "a hungry dog drives nobody")
	f.dog.food = 1.0
	_check(f.actions.ask(f.who, f.flock[0].id, "drive").is_empty(), "nor does a sheep")
	for a in f.flock:
		a.stay = f.home
		a.pos = f.home
	_check(f.actions.ask(f.who, f.dog.id, "drive").is_empty() and f.dog.drive == null, "with all at home there is nobody to drive")
	for a in f.flock:
		a.stay = f.who.position
		a.pos = f.who.position
	f.placed._remove(f.placed.feeders[0])
	_check(f.actions.ask(f.who, f.dog.id, "drive").is_empty() and f.dog.drive == null, "nor with no feeder left to live by")


## Another's gate is a fence to the dog: the flock stays where it was.
func _test_foreign_gate() -> void:
	var f := _farm()
	f.gate.by = OWNER + 5
	f.actions.ask(f.who, f.dog.id, "drive")
	_run_farm(f, 30.0)
	_check(not f.gate.open and f.dog.drive == null, "another's gate is not pushed, and the drive is over")
	_check(f.flock.all(func(a) -> bool: return not _inside(f, a) and a.stay.is_finite() and a.drive == null), "they stay out")


## Told to stay, or whistled for, they are driven no more; the dog called off leaves them where they stand.
func _test_ended() -> void:
	var f := _farm()
	f.actions.ask(f.who, f.dog.id, "drive")
	_run_farm(f, 5.0)
	var one = f.flock[0]
	f.actions._bid(one, "stay")
	_check(one.drive == null and one.stay == one.pos and not f.dog.drive.flock.has(one), "one told to stay is driven no more")
	f.actions._bid(f.dog, "follow")
	_check(f.dog.drive == null and f.flock.all(func(a) -> bool: return a.drive == null and a.stay.is_finite()), "the dog called off, all stay where they are")


## A save in the midst of a drive: they wait where they were, and still know their yard.
func _test_driven_saved() -> void:
	var f := _farm()
	f.actions.ask(f.who, f.dog.id, "drive")
	_run_farm(f, 5.0)
	var made := _made()
	var life: Wildlife = made[3]
	life._started = true
	var was: int = life.animals.size()
	life.add_tamed(JSON.parse_string(JSON.stringify(f.life.tamed_list())))
	var back := life.animals.slice(was).filter(func(a) -> bool: return a.kind == SHEEP)
	_check(back.size() == 6 and back.all(func(a) -> bool: return a.stay.is_finite() and a.lived_at.distance_to(f.home) < 0.01), "kept in a save")
	f.life.end_drive(f.dog)
