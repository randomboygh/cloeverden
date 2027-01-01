extends "res://tests/unit/test_case.gd"
## The aquariums (an item with `tank`, Placed.tap_tank; docs/systems/crafting/placed.md): which fish go in, how they come out,
## what a save keeps, and how they swim in them (Aquariums).

const Aquariums := preload("res://src/client/game/aquariums.gd")
const CreaturePictures := preload("res://src/client/common/creature_pictures.gd")
const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const PlayerLink := preload("res://src/server/player_link.gd")

const CELL := WorldData.CELL
const TANK := "tools:aquarium"
const BOWL := "tools:fish_bowl"
const LARGE := "tools:large_aquarium"
const ROACH := "animals:roach"
const PIKE := "animals:pike"
const COD := "animals:cod"


func run() -> void:
	_test_let_in()
	_test_refused()
	_test_taken_up()
	_test_kept()
	_test_swim()
	_test_every_fish()


## Ground with a player in the middle of it: [the session, the player].
func _play() -> Array:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	s.placed.read_footprints()
	var link := PlayerLink.new(s)
	link.who.id = 1
	link.who.teleport(Vector3(20.5, 2.0, 20.5) * CELL)
	return [s, link.who]


## Sea and river fish are let in together, one a tap, and come out alive.
func _test_let_in() -> void:
	var p := _play()
	var placed: Placed = p[0].placed
	var who = p[1]
	var c := Vector3i(22, 2, 20)
	var e := placed.put(TANK, c, {"turn": 0})
	_check(Placed.is_tank(e) and e.top == ["", ""] and not Placed.is_tabletop(e) and not Placed.is_case(e), "aquarium: empty, room for two")
	_check(not placed.tap_tank(who, e), "aquarium: nothing goes in with an empty hand")
	who.inventory.add(ROACH, 1)
	who.inventory.add(COD, 1)
	who.hands = [ROACH, ""]
	_check(placed.tap_tank(who, placed.at(c)) and placed.at(c).top == [ROACH, ""] and who.inventory.count(ROACH) == 0, "aquarium: a live fish goes in")
	who.hands = [COD, ""]
	_check(placed.tap_tank(who, placed.at(c)) and placed.at(c).top == [ROACH, COD], "aquarium: and one of the sea beside it")
	e = placed.at(c)
	_check(not placed.take_off(who, e, 2) and not placed.take_off(who, e, -1) and Placed.find_in(e, 1) == [COD, ""], "aquarium: only a place there is")
	_check(placed.take_off(who, e, 0) and placed.at(c).top == ["", COD] and Fishing.live_slot(who.inventory, ROACH) >= 0, "aquarium: taken out it is alive")
	who.hands = [ROACH, ""]
	_check(placed.tap_tank(who, placed.at(c)) and placed.at(c).top == [ROACH, COD], "aquarium: and goes back into the empty place")


## None but a live fish, no trophy, none too large, none past the last place.
func _test_refused() -> void:
	var p := _play()
	var placed: Placed = p[0].placed
	var who = p[1]
	var c := Vector3i(22, 2, 20)
	placed.put(BOWL, c, {"turn": 0})
	who.inventory.add("resources:stone", 1)
	who.hands = ["resources:stone", ""]
	_check(not placed.tap_tank(who, placed.at(c)), "aquarium: a stone is no fish")
	who.inventory.add(PIKE, 1)
	who.hands = [PIKE, ""]
	_check(not placed.tap_tank(who, placed.at(c)) and who.inventory.count(PIKE) == 1, "aquarium: a pike is too big for the bowl")
	var old := int(Inventory.ROTTEN * 0.5)
	who.inventory.add(ROACH, 1, old)
	who.hands = [ROACH, ""]
	_check(not placed.tap_tank(who, placed.at(c)) and who.inventory.count(ROACH) == 1, "aquarium: a fish caught long ago is not alive")
	who.inventory.remove(ROACH, 1)
	who.inventory.add(ROACH, 1, 0, null, Inventory.NORMAL, "500|Ann")
	_check(not placed.tap_tank(who, placed.at(c)) and who.inventory.count(ROACH) == 1, "aquarium: a trophy is not let in")
	who.inventory.add(ROACH, 2)
	_check(placed.tap_tank(who, placed.at(c)) and not placed.tap_tank(who, placed.at(c)) and who.inventory.count(ROACH) == 2, "aquarium: the bowl holds one")


## Taken up, it gives its fish back apart.
func _test_taken_up() -> void:
	var p := _play()
	var placed: Placed = p[0].placed
	var who = p[1]
	var e := placed.put(LARGE, Vector3i(22, 2, 20), {"turn": 0, "top": [ROACH, "", PIKE]})
	_check(placed.take_up(who, e) and who.inventory.count(LARGE) == 1 and who.inventory.count(ROACH) == 1 and who.inventory.count(PIKE) == 1,
		"aquarium: taken up, it and its fish are in the bag")


## A save and a copy sent keep the fish, and drop what cannot be in it.
func _test_kept() -> void:
	var p := _play()
	var placed: Placed = p[0].placed
	var e := placed.put(LARGE, Vector3i(22, 2, 20), {"turn": 1, "top": [COD, "", PIKE]})
	var again := Placed.new()
	again.world = p[0].world
	again.read_footprints()
	again.from_list(JSON.parse_string(JSON.stringify([Placed.record(e)])))
	_check(again.at(e.cell).top == [COD, "", PIKE], "aquarium: a save keeps the fish: %s" % [again.at(e.cell).top])
	var odd := placed.put(BOWL, Vector3i(26, 2, 26), {"top": [PIKE, ROACH, 7]})
	_check(odd.top == [""], "aquarium: no fish too large for it, none past its places: %s" % [odd.top])
	odd = placed.put(TANK, Vector3i(30, 2, 26), {"top": ["resources:stone", "x|y|z"]})
	_check(odd.top == ["", ""], "aquarium: nothing but fish: %s" % [odd.top])


## A fish keeps within its tank, swims both ways, and never leaps.
func _test_swim() -> void:
	for id: String in [TANK, BOWL, LARGE]:
		var item := Items.get_item(id)
		var room: Array = item.tank.room
		for slot in int(item.tank.holds):
			for wide in [10, 12, 14, 18]:
				if wide > room[1] - room[0] + 1:
					continue
				var ways := {}
				var jump := 0.0
				var out := false
				var was: Vector3 = Aquariums.swim(room, slot, item.tank.holds, wide, 3.0, 0.3, 0.0)[0]
				for i in 1200:
					var s: Array = Aquariums.swim(room, slot, item.tank.holds, wide, 3.0, 0.3, i / 20.0)
					var at: Vector3 = s[0]
					ways[s[1]] = true
					jump = maxf(jump, at.distance_to(was))
					was = at
					out = out or at.x - wide / 2 < room[0] - 1 or at.x + wide / 2 > room[1] + 2 or at.y < room[2] or at.y > room[3] \
						or at.z < room[4] or at.z > room[5]
				_check(ways.size() == 2 and jump < 1.5 and not out, "aquarium: a fish %d long in %s, place %d, swims to and fro inside: %s, %.1f, %s"
					% [wide, id, slot, ways.keys(), jump, out])


## Every fish of the game has a picture to swim by, and the largest fits between the walls of the tanks it is let into.
func _test_every_fish() -> void:
	var odd := []
	var most := 0
	for id: String in Items.IDS:
		var kind := Fishing.fish_kind(id)
		if not Placed.is_tank_fish(id):
			continue
		most += 1
		var spec: Dictionary = AiRules.SPECIES[kind]
		var tex := CreaturePictures.picture(spec)
		if tex == null:
			odd.append([id, "no picture"])
			continue
		for tank: String in [TANK, BOWL, LARGE]:
			var room: Array = Items.get_item(tank).tank.room
			if Placed.goes_in_tank(tank, id) and tex.get_width() / int(spec.frames) > room[1] - room[0] + 1:
				odd.append([id, tank])
	_check(not Placed.is_tank_fish("tools:crayfish") and not Placed.is_tank_fish(""), "aquarium: a crayfish is no fish")
	_check(most >= 12 and odd.is_empty(), "aquarium: %d kinds of fish fit: %s" % [most, odd])
	var pike: Dictionary = AiRules.SPECIES[Fishing.fish_kind(PIKE)]
	var img := CreaturePictures.picture(pike).get_image()
	if img != null and img.is_compressed():
		img.decompress()
	var side = Aquariums.model_of(img, pike, 1, false)
	var turned = Aquariums.model_of(img, pike, 1, true)
	_check(side.voxels.size() > 40 and turned.voxels.size() > 10 and turned.voxels.size() < side.voxels.size(), "aquarium: a fish turning is narrower")
