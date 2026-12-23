extends RefCounted

static var SHOTS := _shots()

static func _shots() -> Dictionary:
	var out := {}
	var base := {"season": 2, "weather": "clear", "hide": ["chunks: grass"], "warm": true, "hud": false, "touch": false, "lang": "ru", "time": 0.42, "beasts": [],
		"wear": ["tools:leather_vest", "tools:leather_trousers", "tools:high_boots", "tools:leather_hat"]}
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
	cranes.merge({"place": "meadow", "film": {"send": [["animals:crane", 9, 1, 24.0, -0.1, 1.0, -5.0, 0.0, -6.5, -4.8]]}}, true)
	out["b-cranes"] = cranes
	var night := over.duplicate(true)
	night.merge({"time": 0.93, "moon": 1.0, "effects": {"fire": true}}, true)
	out["b-night"] = night
	var dusk := over.duplicate(true)
	dusk.merge({"time": 0.735}, true)
	out["b-dusk"] = dusk
	var spring := over.duplicate(true)
	spring.merge({"season": 0, "time": 0.36, "south": false, "at": [33, -1060], "film": {"send": [["animals:crane", 11, 0, 17.0, 0.35, -1.0, 0.0, 0.0]]}}, true)
	spring.erase("place")
	out["b-spring"] = spring
	var fa := base.duplicate(true)
	fa.merge({"at": bank, "film": {"wait": 40, "lead": 45, "send": [["animals:goose", 13, 1, 22.0, 0.05, 1.0, 9.0, 0.0, 9.5, -2.2]]}}, true)
	out["f-geese"] = fa
	var fb := base.duplicate(true)
	fb.merge({"at": bank, "film": {"wait": 40, "lead": 420, "rest": 0.7, "way": [-0.62, 0.78], "send": [["animals:goose", 13, 1, 22.0, 0.05, 1.0, 9.0, 0.0, 9.5, -2.2]]}}, true)
	out["f-rise"] = fb
	var fc := base.duplicate(true)
	fc.merge({"place": "meadow", "time": 0.45, "film": {"wait": 40, "lead": 70, "send": [["animals:crane", 9, 1, 24.0, -0.1, 1.0, -5.0, 0.0, -7.4, -0.8]]}}, true)
	out["f-cranes"] = fc
	var fd := base.duplicate(true)
	fd.merge({"at": [33, -1078], "film": {"wait": 40, "lead": 48, "send": [["animals:swan", 6, 1, 22.0, -0.15, 1.0, 3.0, 0.0, 3.0, -6.5]]}}, true)
	out["f-swans"] = fd
	var fe := base.duplicate(true)
	fe.merge({"place": "meadow", "time": 0.93, "moon": 1.0, "film": {"wait": 40, "lead": 14, "fire": [1.6, 0.4], "send": [["animals:goose", 15, 0, 18.0, -0.25, 1.0, 0.5, 0.0]]}}, true)
	out["f-night"] = fe
	var row := base.duplicate(true)
	row.merge({"place": "meadow", "time": 0.45, "settings": {"pixel_scale": 4}, "film": {"wait": 10},
		"beasts": [["animals:hen", -8, 1, "wander"], ["animals:duck", -5, 1, "wander"], ["animals:goose", 4, 1, "wander"], ["animals:swan", 9, 1, "wander"], ["animals:crane", 14, 1, "wander"], ["animals:wolf", -13, 1, "wander"]]}, true)
	row.erase("place")
	row["at"] = [836, -1107]
	out["row"] = row
	for n: int in [9, 15, 25]:
		var w := base.duplicate(true)
		w.merge({"place": "meadow", "film": {"wait": 10, "send": [["animals:goose", n, 0, 2.0, 0.0, 1.0, 0.0, 13.5]]}}, true)
		out["w-%d" % n] = w
	for n: int in [9, 15, 25]:
		var ph := base.duplicate(true)
		ph.merge({"place": "meadow", "hud": true, "touch": true, "phone": true, "film": {"send": [["animals:goose", n, 0, 2.5, 0.0, 1.0, 0.4, 16.5]], "wait": 260}}, true)
		out["ph-%d" % n] = ph
	for k in [["p1", [14, -1081]], ["p3", [1150, -492]], ["p4", [-228, -822]], ["p5", [700, -1452]]]:
		var p := base.duplicate(true)
		p["at"] = k[1]
		out[k[0]] = p
	return out
