extends RefCounted

static var SHOTS := _shots()

static func _shots() -> Dictionary:
	var out := {}
	var base := {"season": 2, "weather": "clear", "hide": ["chunks: grass"], "warm": true, "hud": false, "touch": false, "lang": "ru", "time": 0.42, "beasts": [],
		"wear": ["animals:wool_sweater", "tools:leather_trousers", "tools:leather_boots"]}
	var bank := [1150, -492]
	# [kind, how many, down 1 over 0, how far on its way, way x, way z, over x, over z, water x, water z]
	var geese := base.duplicate(true)
	geese.merge({"at": bank, "film": {"send": [["animals:goose", 11, 1, 22.0, 0.05, 1.0, 9.0, 0.0, 10.0, -5.5]]}}, true)
	out["b-geese"] = geese
	var rise := geese.duplicate(true)
	rise.film.merge({"lead": 420, "rest": 0.6, "way": [-0.62, 0.78]}, true)
	out["b-rise"] = rise
	var swans := base.duplicate(true)
	swans.merge({"at": [33, -1078], "film": {"send": [["animals:swan", 6, 1, 22.0, -0.15, 1.0, 3.0, 0.0, 3.0, -6.5]]}}, true)
	out["b-swans"] = swans
	var over := base.duplicate(true)
	over.merge({"place": "meadow", "film": {"send": [["animals:goose", 15, 0, 18.0, -0.25, 1.0, 0.0, 0.0]]}}, true)
	out["b-over"] = over
	var cranes := base.duplicate(true)
	cranes.merge({"place": "meadow", "film": {"send": [["animals:crane", 9, 1, 24.0, 0.2, 1.0, 0.0, 0.0, 1.5, -3.5]]}}, true)
	out["b-cranes"] = cranes
	for k in [["p1", [14, -1081]], ["p3", [1150, -492]], ["p4", [-228, -822]], ["p5", [700, -1452]]]:
		var p := base.duplicate(true)
		p["at"] = k[1]
		out[k[0]] = p
	return out
