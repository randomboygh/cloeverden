extends "res://tests/unit/test_case.gd"
## The leister, a fish spear (ActionsLeister, late game group Б item 6): which fish a thrust goes for, by the spot tapped or
## ahead, in shallow open water or up in a leap; how surely it takes one of the run and any other, more so with the skill;
## the fish goes into the bag as the points come down, never farther off than its reach, the others round it take fright; what
## a thrust with no fish, on dry land, into ice or too far does; how near a fish lets one come; the action button and a tap;
## how far the strike is drawn.

const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")
const Figure := preload("res://src/client/view/figures/figure.gd")
const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const LEISTER := "tools:bone_leister"
const CELL := WorldData.CELL
## The ground's top level round the water, and where the one thrusting stands, in cells: on the bank, looking east.
const GROUND := 8
const BANK := Vector3(7.5, 9.0, 12.5)
## The water: from SHORE east, shallow (2 cells deep) to DEEP, five cells deep past it.
const SHORE := 8
const DEEP := 14


## One acting that counts its deeds, wears its tool and has skills.
class Angler extends Who:
	var skills := SkillSet.new()
	var player_name := "Аня"
	var acts := []
	var used := 0
	var deeds := []
	var tired := false

	func act(action: String, role := "") -> bool:
		acts.append([action, role])
		return not tired

	func use_tool() -> void:
		used += 1

	func note(stat: String, _n: float = 1.0) -> void:
		deeds.append(stat)


func run() -> void:
	_test_which()
	_test_chance()
	_test_thrust()
	_test_missed()
	_test_no_fish()
	_test_near()
	_test_hands()
	_test_drawn()


## The bank and the water.
func _shore() -> WorldData:
	var w := WorldData.new(24, Vector2i(48, 24))
	w.sea_level = 0
	for z in 24:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			var bed := GROUND if x < SHORE else GROUND - 2 if x < DEEP else GROUND - 5
			for y in range(1, bed + 1):
				w.set_cell(x, y, z, Mat.DIRT)
			for y in range(bed + 1, GROUND + 1):
				w.set_cell(x, y, z, Mat.WATER)
	return w


## [the hands, the one acting on the bank with a leister, the animals].
func _case(w: WorldData) -> Array:
	var life := Wildlife.new()
	life.world = w
	life.density = 0.0
	var actions := WorldActions.new(w, {"season": 2, "day": 0}, Rules.new())
	actions.wildlife = life
	var who := Angler.new()
	who.position = BANK * CELL
	who.facing = Vector2i(1, 0)
	who.item = LEISTER
	who.inventory.add(LEISTER, 1)
	life.people = [who]
	return [actions, who, life]


## A fish of `kind` in `life` at column x, z (cells), `lift` world units up in a leap.
static func _fish(life: Wildlife, x: float, z := 12.5, kind := "animals:roach", lift := 0.0) -> Wildlife.Animal:
	var a := life._add(kind, Vector3(x, GROUND + 0.6, z) * CELL)
	a.lift = lift
	a.vel = Vector2.ZERO
	return a


func _test_which() -> void:
	var w := _shore()
	var c := _case(w)
	var life: Wildlife = c[2]
	var reach: float = Tools.of(LEISTER).reach * CELL
	var from: Vector3 = c[1].position
	var who: Angler = c[1]
	var ahead := func() -> Variant: return Fishing.leister_fish(life.animals, w, who.position, reach, Vector2(1.0, 0.0))
	_check(ahead.call() == null, "with no fish about none is chosen")
	var near := _fish(life, 9.0)
	var side := _fish(life, 8.8, 13.9)
	_check(ahead.call() == near, "the nearest ahead is chosen")
	_check(Fishing.leister_fish(life.animals, w, from, reach, Vector2(-1.0, 0.0)) == null, "none behind")
	_check(Fishing.leister_fish(life.animals, w, from, reach, Vector2(1.0, 0.0), Vector3(8.8, 9.0, 13.6) * CELL) == side,
		"the one nearest the spot tapped comes before a nearer one")
	_check(Fishing.leister_fish(life.animals, w, from, reach, Vector2(1.0, 0.0), Vector3(10.0, 9.0, 18.0) * CELL) == null,
		"a tap far from every fish chooses none")
	near.gone = true
	side.pos.z = 14.7 * CELL
	_check(is_equal_approx(reach, 2.0 * CELL) and ahead.call() == null, "one gone and one more than two cells off are not")
	life.animals.clear()
	who.position = Vector3(DEEP - 1.2, GROUND - 1, 12.5) * CELL
	var deep := _fish(life, DEEP + 0.5)
	_check(ahead.call() == null, "over deep water it is safe")
	deep.lift = 0.6
	_check(ahead.call() == deep, "but for its leap")
	deep.lift = Fishing.LEISTER_HIGH + 1.0
	_check(ahead.call() == null, "a leap too high is out of reach")
	life.animals.clear()
	var duck := _fish(life, DEEP - 0.5, 12.5, "animals:duck")
	_check(not duck.gone and ahead.call() == null, "a duck is no fish")
	var shallow := _fish(life, DEEP - 0.5)
	_check(ahead.call() == shallow, "one in the shallows beside the one wading")
	w.set_cell(DEEP - 1, GROUND + 1, 12, Mat.STONE)
	who.position.y = (GROUND + 2) * CELL
	_check(ahead.call() == null, "under a roof of stone it is not reached from over it")
	w.set_cell(DEEP - 1, GROUND + 1, 12, Mat.AIR)
	who.position.y = (GROUND - 1) * CELL
	w.water_frozen = true
	_check(ahead.call() == null, "nor under the ice")


## The run is easier than the river's own fish; the skill takes a part of the misses away.
func _test_chance() -> void:
	var life := Wildlife.new()
	life.world = _shore()
	var own := Fishing.leister_chance(_fish(life, 9.0))
	var run := Fishing.leister_chance(_fish(life, 9.0, 12.5, "animals:roe_pink"))
	_check(own > 0.2 and own < 0.6 and run > own + 0.2 and run < 1.0, "one of the run is hit oftener: %.2f, %.2f" % [run, own])
	var who := Angler.new()
	_check(who.skills.aim("fish") == 1.0, "with no skill none of the misses are taken off")
	who.skills.points["core:fishing"] = 1e9
	who.skills._level("core:fishing")
	var skilled := Fishing.leister_chance(life.animals[0], who.skills.aim("fish"))
	_check(is_equal_approx(skilled, own + (1.0 - own) * 0.5), "the whole skill halves them: %.2f" % skilled)


## Thrust and hit: the fish is taken as the points come down, not before, and flies into the bag; the tool wears by one, the
## skill grows, its weight is told; the others round it flee, one farther off does not.
func _test_thrust() -> void:
	var was: float = AiRules.SPECIES["animals:roach"].speared
	AiRules.SPECIES["animals:roach"].speared = 1.0
	var c := _case(_shore())
	var actions: WorldActions = c[0]
	var who: Angler = c[1]
	var life: Wildlife = c[2]
	var fish := _fish(life, 9.0)
	fish.vel = Vector2(0.0, 1.0)
	var beside := _fish(life, 10.5, 13.5)
	var far := _fish(life, 13.5, 18.5)
	var flown := []
	actions.taken.connect(func(id: String, from: Vector3, by: Object) -> void: flown.append([id, from, by]))
	var t := Tools.of(LEISTER)
	var done := actions.thrust(who)
	_check(done.fish == fish.id and done.get("caught", false) and done.swing > done.time and done.time <= t.swing,
		"a thrust that hits says which fish, and the next waits till it is off the points: %s" % done)
	_check(done.at.y > GROUND * CELL and done.at.z > fish.pos.z and absf(done.at.x - fish.pos.x) < 0.01 and done.stuff == Mat.WATER,
		"it comes down on the water where the fish will be: %s" % done.at)
	_check(not fish.gone and who.inventory.count("animals:roach") == 0, "the fish swims on till then")
	actions.step_thrusts(done.time * 0.4)
	_check(not fish.gone, "and a little longer")
	actions.step_thrusts(done.time * 0.2)
	_check(fish.gone and who.inventory.count("animals:roach") >= 1, "then it is in the bag")
	_check(flown.size() == 1 and flown[0][0] == "animals:roach" and flown[0][1] == fish.pos and flown[0][2] == who, "flying there: %s" % [flown])
	_check(who.used == 1 and "fished" in who.deeds and who.acts == [["swing", "fish"]] and who.skills.points_of("core:fishing") > 0.0,
		"the tool wears by one, the skill grows")
	_check(not who.said.is_empty() and who.said.back().contains("kg"), "its weight is told: %s" % [who.said])
	_check(beside.hurt > 0.5 and beside.hurt_from == who.position and is_equal_approx(beside.think, done.time * WorldActions.LEISTER_LANDS)
		and far.hurt == 0.0, "the one beside takes fright as they come down, one far off does not")
	_check(actions._thrusts.is_empty(), "nothing is left of the thrust")
	# Two at one fish: the second finds it gone.
	var last := _fish(life, 9.0)
	life.animals.erase(beside)
	var two := Angler.new()
	two.position = who.position
	two.facing = who.facing
	two.item = LEISTER
	actions.thrust(who)
	actions.thrust(two)
	actions.step_thrusts(1.0)
	_check(last.gone and who.inventory.count("animals:roach") + two.inventory.count("animals:roach") >= 2
		and mini(who.inventory.count("animals:roach"), two.inventory.count("animals:roach") + 1) == 1, "one fish goes to one of two")
	# One swimming off: struck at the end of the reach, no farther.
	var off := _fish(life, 9.0)
	off.vel = Vector2(3.0, 0.0)
	var stretched := actions.thrust(who)
	_check(stretched.get("fish", 0) == off.id and absf(Vector2(stretched.at.x - who.position.x, stretched.at.z - who.position.z).length() - t.reach * CELL) < 0.001,
		"the points come down no farther than the reach: %s" % stretched)
	actions.step_thrusts(1.0)
	# No room for it.
	var full := _fish(life, 9.0)
	for i in who.inventory.slots.size():
		if who.inventory.slots[i] == null:
			who.inventory.slots[i] = ["materials:planks", 1, 0]
	who.inventory.remove("animals:roach", 1 << 20)
	who.inventory.add("materials:planks", 1 << 20)
	actions.thrust(who)
	actions.step_thrusts(1.0)
	_check(not full.gone and who.inventory.count("animals:roach") == 0, "with the bag full the fish stays")
	AiRules.SPECIES["animals:roach"].speared = was


## A thrust that misses: the fish stays and flees, the tool wears all the same.
func _test_missed() -> void:
	var was: float = AiRules.SPECIES["animals:roach"].speared
	AiRules.SPECIES["animals:roach"].speared = 0.0
	var c := _case(_shore())
	var actions: WorldActions = c[0]
	var who: Angler = c[1]
	var fish := _fish(c[2], 9.0)
	var done := actions.thrust(who)
	_check(done.fish == fish.id and not done.has("caught") and done.swing == done.time, "a miss tells of no catch")
	actions.step_thrusts(1.0)
	_check(not fish.gone and fish.hurt > 0.0 and who.used == 1 and who.inventory.count("animals:roach") == 0, "the fish flees")
	_check(who.said.size() == 1, "a word of it: %s" % [who.said])
	who.tired = true
	_check(actions.thrust(who) == {"swing": WorldActions.IDLE_SWING} and who.used == 1 and actions._thrusts.is_empty(), "too tired, nothing is thrust")
	AiRules.SPECIES["animals:roach"].speared = was


## No fish there: into the water all the same, for nothing; from the dry land, into the ice and too far not at all.
func _test_no_fish() -> void:
	var w := _shore()
	var c := _case(w)
	var actions: WorldActions = c[0]
	var who: Angler = c[1]
	var idle := {"swing": WorldActions.IDLE_SWING}
	var done := actions.thrust(who)
	_check(done.at.is_finite() and not done.has("fish") and absf(done.at.x / CELL - SHORE) < 1.0 and who.acts.size() == 1,
		"with no fish it goes into the water ahead: %s" % done)
	_check(who.used == 0 and who.skills.points_of("core:fishing") == 0.0 and who.said.is_empty(), "for nothing: no wear, no skill")
	var tapped := actions.thrust(who, Vector3(9.0, 8.5, 13.5) * CELL)
	_check(tapped.at.is_finite() and Vector2(tapped.at.x, tapped.at.z).is_equal_approx(Vector2(9.0, 13.5) * CELL), "a tap thrusts it there: %s" % tapped)
	var past := actions.thrust(who, Vector3(9.9, 8.5, 12.5) * CELL)
	_check(past.at.is_finite() and is_equal_approx(past.at.x, 9.5 * CELL), "a little past the reach it comes down at its end: %s" % past)
	_check(actions.thrust(who, Vector3(10.5, 8.5, 12.5) * CELL) == idle and who.said.size() == 1, "three cells off it does not: %s" % [who.said])
	w.water_frozen = true
	_check(actions.thrust(who) == idle and who.said.size() == 2, "nor into the ice: %s" % [who.said])
	w.water_frozen = false
	who.facing = Vector2i(-1, 0)
	_check(actions.thrust(who) == idle and who.said.size() == 3 and who.acts.size() == 3, "nor on dry land: %s" % [who.said])
	actions.wildlife = null
	who.facing = Vector2i(1, 0)
	_check(actions.thrust(who).at.is_finite(), "in a world without animals it splashes too")


## Every fish of the game's lets one who steps quietly come within the leister's reach before it takes fright, and none
## who walks at the full pace.
func _test_near() -> void:
	var c := _case(_shore())
	var life: Wildlife = c[2]
	var who := Stalker.new()
	var reach: float = Tools.of(LEISTER).reach * CELL
	for kind: String in AiRules.SPECIES:
		var a := Wildlife.Animal.new()
		a.kind = kind
		if Fishing.catch_of(a) == "" or not AiRules.is_threat(kind, AiRules.HUMAN):
			continue
		var sight: float = AiRules.SPECIES[kind].sight
		who.hush = true
		_check(life.notice(a, sight, who) <= reach * 0.75, "%s is struck by one quiet: %.2f" % [kind, life.notice(a, sight, who)])
		who.hush = false
		_check(life.notice(a, sight, who) > reach * 1.5, "and not by one in a hurry")


class Stalker extends Who:
	var hush := true

	func quiet() -> bool:
		return hush


## The action button strikes ahead, a tap at the cell; its word is that of a blow; another tool does none of it.
func _test_hands() -> void:
	var c := _case(_shore())
	var actions: WorldActions = c[0]
	var who: Angler = c[1]
	var near := _fish(c[2], 9.0)
	var side := _fish(c[2], 8.6, 13.8)
	_check(actions.front_kind(who) == "hit", "the button says so")
	_check(actions.act_in_front(who, 20).get("fish", 0) == near.id, "it strikes the one ahead")
	_check(actions.dig_at(who, Vector3i(8, GROUND, 13), Vector3i.UP).get("fish", 0) == side.id, "a tap the one tapped")
	_check(who.act("x") and actions.world.get_cell(8, GROUND, 13) == Mat.WATER, "and digs nothing")
	who.item = "tools:flint_spear"
	_check(not WorldActions.leisters(who), "a spear is no leister")


## A thrust as drawn (player.yaml `thrust`): every leister is in the hand in all its frames, and in the third, as the points
## come down, it points the way faced and reaches no farther from the body than the rule lets it.
func _test_drawn() -> void:
	var fig := Figure.data()
	var cell := Vector2i(fig.held.cell[0], fig.held.cell[1])
	var grip := Vector2i(fig.held.grip[0], fig.held.grip[1])
	var columns: Array = fig.works.thrust.columns
	_check(fig.animations.thrust.frames == columns, "the body plays the frames it is drawn for")
	var kinds := 0
	for id: String in Items.IDS:
		if not Tools.spears_fish(Tools.of(id)):
			continue
		kinds += 1
		var item := Items.get_item(id)
		var sheet := Figure.held_sheet(Content.asset(item, "sprites/held/%s.png" % item.sprite))
		for row in fig.directions.size():
			var dir: String = fig.directions[row]
			for i in columns.size():
				var picture := sheet.get_region(Rect2i(Vector2i(i + 1, row) * cell, cell))
				_check(picture.get_used_rect().has_area(), "%s is seen facing %s in frame %d" % [id, dir, i])
			var strike := sheet.get_region(Rect2i(Vector2i(3, row) * cell, cell))
			var hand: Vector2i = Figure.anchors()[row][int(columns[2])].right.at
			var way := Vector2.DOWN.rotated(SpriteSheet.COMPASS.find(dir) * TAU / 8.0)
			var ahead := -INF
			var out := 0.0
			for y in cell.y:
				for x in cell.x:
					if strike.get_pixel(x, y).a > 0.0:
						ahead = maxf(ahead, Vector2(Vector2i(x, y) - grip).dot(way))
						out = maxf(out, absf(hand.x + x - grip.x + 0.5 - fig.frame[0] / 2.0))
			_check(ahead > 4.0 and out <= Tools.of(id).reach * CELL * 16.0, "%s strikes %s, %.1f px from the middle" % [id, dir, out])
	_check(kinds > 0, "there is a leister")
