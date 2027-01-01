extends "res://tests/unit/test_case.gd"
## The autopilot of the test page (src/client/input/pilot/autopilot.gd): where it takes things from (PilotLook.sources), that every
## milestone of a newcomer's first day can be come by from the world alone, what it hunts, roasts and does not eat, the hut it
## builds. The body at work is played by the whole game (save_test `_autopilot`).

const Autopilot := preload("res://src/client/input/pilot/autopilot.gd")
const FirstDay := preload("res://src/client/game/first_day.gd")
const Blueprints := preload("res://src/shared/content/blueprints.gd")

var pilot: Autopilot


func run() -> void:
	pilot = Autopilot.new(null)
	_test_sources()
	_test_first_day()
	_test_food()
	_test_house()
	_test_bag()
	pilot = null


func _test_sources() -> void:
	_check(pilot.sources("resources:fiber").has("mow"), "fibre is mown")
	_check(pilot.sources("resources:branch").has("twigs"), "branches are broken off trees")
	_check(pilot.sources("resources:log").has("logs"), "logs come of trees felled")
	_check(pilot.sources("resources:flint").has("dig"), "flint is dug")
	_check(pilot.sources("animals:small_carcass").has("beasts"), "a small carcass is hunted")
	_check(pilot.sources("materials:planks").is_empty() and pilot.sources("materials:wattle").is_empty(),
		"what is only made is not looked for in the world, though a block of it can be dug")


func _test_first_day() -> void:
	for s: Dictionary in FirstDay.article().get("steps", []):
		if s.item != "" and s.when != "server":
			var id: String = pilot._canon(s.item)
			_check(_comes(id, []), "%s of the first day can be come by from the world" % id)
	for kind: String in Autopilot.TOOLS:
		_check(pilot._of_class.get(kind, []).any(func(id: String) -> bool: return _comes(id, [])), "a %s can be made" % kind)


## Whether `id` is given by the world or made of what is.
func _comes(id: String, trail: Array) -> bool:
	if not pilot.sources(id).is_empty():
		return true
	if id in trail or trail.size() > Autopilot.DEEP_MOST:
		return false
	return pilot._made_by.get(id, []).any(func(r: Dictionary) -> bool:
		return Crafting.takes(r).all(func(key: String) -> bool:
			return Crafting.items_for(key).any(func(i: String) -> bool: return _comes(pilot._canon(i), trail + [id]))))


func _test_food() -> void:
	_check(not pilot._found_food.is_empty(), "something is eaten as it is found")
	_check(pilot._roasts.keys().any(func(r: Dictionary) -> bool: return r.makes == "animals:roasted_meat"), "meat is roasted")
	var bad: Array = Array(Items.IDS).filter(func(id: String) -> bool: return float(Items.get_item(id).get("sickens", 0.0)) > 0.0)
	_check(not bad.is_empty() and bad.all(func(id: String) -> bool: return Autopilot._harms(id)), "what sickens is told from food: %s" % [bad])


func _test_house() -> void:
	var homes := Blueprints.of_kind("home").filter(func(r: Dictionary) -> bool: return int(r.level) == 0 and Blueprints.possible(r))
	_check(not homes.is_empty(), "a home is open to build from the start")


## What is not told apart by a schema's own default: nothing but a bed is a bed, nothing but a garment is worn.
func _test_bag() -> void:
	_check(Autopilot._is_bed("tools:grass_mat") and not Autopilot._is_bed("plants:moss"), "a mat is slept on, moss is not")
	_check(pilot.spurned(64).is_empty(), "off, it keeps nothing from being picked up")
	pilot._heaps.append(Vector3.ZERO)
	_check(pilot._in_heap(Vector3(0.5, 0.0, 0.0)) and not pilot._in_heap(Vector3(5.0, 0.0, 0.0)), "what lies by its heap is left there")
	pilot._heaps.clear()
