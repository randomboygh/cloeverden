extends "res://tests/unit/test_case.gd"
## A newcomer's first day (FirstDay, decision 242, backlog 2ш item 1): the game's own milestones one after another as a
## character comes to have their things, what is left of each (the raw things and where they come from, then the parts,
## the station, the thing itself), those of a server, of the dusk and of the morning after the first night; and the line
## that tells them on the screen (NextStep): its ticks and its last word, the day it lasts, what puts it off.

const FirstDay := preload("res://src/client/game/first_day.gd")
const NextStep := preload("res://src/client/ui/hud/next_step.gd")
const BookMarks := preload("res://src/client/ui/book/book_marks.gd")
const Notice := preload("res://src/shared/game/player/notice.gd")
const Character := preload("res://src/shared/game/player/character.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")

const BRANCHES := "[core.first_day.branches]"
const CAMPFIRE := "[core.first_day.campfire]"
const WORKBENCH := "[core.first_day.workbench]"
const AXE := "[core.first_day.axe]"
const POST := "[core.first_day.post]"
const BED := "[core.first_day.bed]"
const NIGHT := "[core.first_day.night]"


## What the rules and the line read of the game: a newcomer in a world of their own at noon.
class Game extends RefCounted:
	var workshop := Shop.new()
	var character := Person.new()
	var land := Land.new()
	var link := Link.new()
	var clock := Hour.new()
	var settings := Settings.new()
	var world_seed := 4711
	var world_options := {}


class Shop extends RefCounted:
	var knowledge := Knowledge.new()
	var knowledge_in := true
	var bag := Inventory.new()
	var near := {}

	func stock():
		return bag

	func stations() -> Dictionary:
		return near


class Person extends RefCounted:
	var respawns: Array = []
	var deaths := 0
	var born := 10.5


class Land extends RefCounted:
	var own := false

	func has_own() -> bool:
		return own


class Link extends RefCounted:
	var join_url := ""
	var player_name := "newcomer"

	func welcomed() -> bool:
		return join_url != ""


class Hour extends RefCounted:
	var day := 10.0
	var time_of_day := 0.5
	var light := 1.0
	var eclipse := 0.0

	func now() -> float:
		return day + time_of_day

	func daylight() -> float:
		return light


class Settings extends RefCounted:
	var values := {"first_steps": true}

	func value(key: String) -> Variant:
		return values[key]


func run() -> void:
	_test_road()
	_test_told()
	_test_server()
	_test_dusk()
	_test_words()
	_test_dawn()
	_test_line()
	_test_day()
	_test_room()


## A newcomer who has had the things `seen` and has `bag` now, the stations `near` by them.
static func _who(seen: Array, bag := {}, near: Array = []) -> Game:
	var g := Game.new()
	for id: String in seen:
		g.workshop.knowledge.seen[id] = true
	for id: String in bag:
		g.workshop.bag.add(id, bag[id])
	for id: String in near:
		g.workshop.near[id] = true
	return g


## The milestone that comes next to `g`, "" for none, and what is left of it.
static func _next(g: Game) -> String:
	return FirstDay.next(g).get("title", "")


static func _left(g: Game) -> Array:
	var l := FirstDay.left(FirstDay.next(g), g)
	return [l.do, l.item, l.get("have", 0), l.get("need", 0)]


## The road of the first day: each milestone comes once the one before it is done; what is left of one goes from
## what the world gives to the parts, then the station, then the thing itself.
func _test_road() -> void:
	_check(FirstDay.steps(_who([])).map(func(s: Dictionary) -> String: return s.title)
		== [BRANCHES, CAMPFIRE, WORKBENCH, AXE, BED, NIGHT], "a world of one's own has six milestones, without the post")
	_check(_next(_who([])) == BRANCHES and _left(_who([])) == [FirstDay.FIND, "resources:branch", 0, 1], "first a branch is to be found")
	var had := ["resources:branch"]
	var fire: Dictionary = FirstDay.recipe_of("core:campfire").needs
	var g := _who(had, {"resources:branch": 1})
	_check(_next(g) == CAMPFIRE and _left(g) == [FirstDay.FIND, "resources:branch", 1, fire["resources:branch"]], "then the fire's branches: %s" % [_left(g)])
	g = _who(had, {"resources:branch": fire["resources:branch"], "resources:fiber": 1})
	_check(_left(g) == [FirstDay.FIND, "resources:fiber", 1, fire["resources:fiber"]], "and its fibre: %s" % [_left(g)])
	g = _who(had, fire)
	_check(_left(g).slice(0, 2) == [FirstDay.MAKE, "core:campfire"], "with all of it the fire is to be made")
	_check(FirstDay.left(FirstDay.next(g), g).recipe == FirstDay.recipe_of("core:campfire").id, "by its recipe")
	had.append("core:campfire")
	var bench: Dictionary = FirstDay.recipe_of("tools:workbench").needs
	var cord: Dictionary = FirstDay.recipe_of("materials:cord")
	var fibre: int = cord.needs["resources:fiber"]
	g = _who(had, {"resources:branch": bench["resources:branch"], "resources:fiber": fibre})
	_check(_next(g) == WORKBENCH and _left(g) == [FirstDay.FIND, "resources:fiber", fibre, fibre * 2],
		"the workbench's cords are told as the fibre they take: %s" % [_left(g)])
	g = _who(had, {"resources:branch": bench["resources:branch"], "resources:fiber": fibre, "materials:cord": 1})
	_check(_left(g) == [FirstDay.PART, "materials:cord", 1, bench["materials:cord"]], "the fibre there, the cord is to be made first: %s" % [_left(g)])
	_check(FirstDay.left(FirstDay.next(g), g).recipe == cord.id, "by the cord's own recipe")
	had.append("tools:workbench")
	g = _who(had, {"resources:branch": 2, "materials:cord": 1})
	_check(_next(g) == AXE and _left(g) == [FirstDay.FIND, "resources:flint", 0, 1], "the axe waits for a flint")
	var stone := {"resources:branch": 2, "materials:cord": 1, "resources:flint": 1}
	_check(_left(_who(had, stone)).slice(0, 2) == [FirstDay.STAND, "tools:workbench"], "all there, one goes up to the workbench")
	_check(_left(_who(had, stone.merged({"tools:workbench": 1}))).slice(0, 2) == [FirstDay.SET, "tools:workbench"], "or sets down the one carried")
	_check(_left(_who(had, stone, ["tools:workbench"])).slice(0, 2) == [FirstDay.MAKE, "tools:stone_axe"], "by it the axe is made")
	var other: Array = Array(Items.IDS).filter(func(id: String) -> bool: return id != "tools:stone_axe" and Items.get_item(id).get("tool", "none") == "axe")
	_check(not other.is_empty() and _next(_who(had + [other[0]])) == BED, "a better axe does as well: %s" % [other])
	had.append("tools:stone_axe")
	g = _who(had)
	_check(_next(g) == BED and _left(g).slice(0, 2) == [FirstDay.FIND, "resources:fiber"], "then a mat to sleep on")
	g = _who(had + ["tools:grass_mat"], {"tools:grass_mat": 1})
	_check(_next(g) == BED and _left(g).slice(0, 2) == [FirstDay.SET, "tools:grass_mat"], "made, it is to be set down: that is what makes it one's own")
	g.character.respawns = [["[at_the_start]", Vector3.ZERO]]
	_check(_next(g) == BED, "the start is no bed")
	g.character.respawns.append(["[at_your_bed]", Vector3.ZERO])
	_check(_next(g) == NIGHT and _left(g)[0] == FirstDay.WORDS, "then only the night is left, told in its own words")
	g.workshop.knowledge.events["dawn"] = true
	_check(_next(g) == "" and FirstDay.next(g).is_empty(), "the morning come, nothing is left")


## Whatever a milestone takes from the world, the article says where it comes from, and every milestone has what tells
## it: a picture, a way to get its thing.
func _test_told() -> void:
	var g := _who([])
	g.link.join_url = "ws://somewhere"
	for s: Dictionary in FirstDay.steps(g):
		_check(s.item != "" or s.icon != "", "%s has a picture" % s.title)
		if s.line != "":
			continue
		var raw := {}
		if FirstDay.recipe_of(s.item).is_empty():
			raw[s.item] = 1
		else:
			FirstDay._take_apart(FirstDay.recipe_of(s.item), 1, g.workshop.bag, raw, [], 0)
		_check(not raw.is_empty(), "%s takes something from the world" % s.title)
		for id: String in raw:
			_check(FirstDay.where(id) != "", "%s: it is told where %s comes from" % [s.title, id])
	_check(FirstDay.where("tools:kiln") == "", "a thing the article says nothing of has no such words")


## On a server the boundary post comes after the axe, done by land of one's own (or the team's).
func _test_server() -> void:
	var had := ["resources:branch", "core:campfire", "tools:workbench", "tools:stone_axe"]
	var g := _who(had)
	_check(_next(g) == BED, "in a world of one's own no post is asked for")
	g.link.join_url = "ws://somewhere"
	_check(FirstDay.steps(g).size() == 7 and _next(g) == POST, "on a server it comes after the axe")
	_check(_left(g).slice(0, 2) == [FirstDay.FIND, "resources:log"], "of a log first")
	g.workshop.bag.add("tools:boundary_post", 1)
	g.workshop.knowledge.seen["tools:boundary_post"] = true
	_check(_next(g) == POST and _left(g).slice(0, 2) == [FirstDay.SET, "tools:boundary_post"], "made, it is to be set down")
	g.land.own = true
	_check(_next(g) == BED, "land of one's own does it")


## From the dusk on the night by the fire comes first, once a fire can be made.
func _test_dusk() -> void:
	var g := _who(["resources:branch", "core:campfire"])
	g.clock.light = 0.3
	g.clock.time_of_day = 0.3
	_check(_next(g) == WORKBENCH, "a dark morning is not the dusk")
	g.clock.time_of_day = 0.74
	_check(_next(g) == NIGHT, "as it gets dark the fire is thought of first")
	_check(_next(_dusk(_who(["resources:branch"]))) == CAMPFIRE, "with no fire yet, the fire itself is")
	g.workshop.knowledge.events["dawn"] = true
	_check(_next(g) == WORKBENCH, "the second evening goes on where the day was")


static func _dusk(g: Game) -> Game:
	g.clock.light = 0.3
	g.clock.time_of_day = 0.74
	return g


## What the line has no words of its own for is left to the milestone's: a tool that is missing (a mod's milestone).
func _test_words() -> void:
	var s: Dictionary = FirstDay.steps(_who([]))[1].duplicate()
	s.item = "tools:fur_bedroll"
	var r := FirstDay.recipe_of(s.item)
	_check(r.tools == ["needle"], "a bedroll is sewn with a needle")
	var g := _who([], r.needs)
	_check(FirstDay.left(s, g).do == FirstDay.WORDS and NextStep.words_of(s, FirstDay.left(s, g)) == Lang.t(s.description),
		"with no needle its own words are told")
	g.workshop.bag.add("tools:bone_needle", 1)
	_check(FirstDay.left(s, g).do == FirstDay.MAKE, "with one it is to be made: %s" % [FirstDay.left(s, g)])


## The morning after the first night is noted (Notice), and nothing else: not the day before it, not the night.
func _test_dawn() -> void:
	var who := Character.new()
	who.position = Vector3(20.5, 2.0, 20.5) * WorldData.CELL
	var clock := Clock.new()
	clock.world = WorldData.new(1)
	var knows := Knowledge.new()
	var notice := Notice.new()
	for at: Array in [[0.5, false, false], [0.0, true, false], [0.5, true, true]]:
		clock.time_of_day = at[0]
		notice._events(who, knows, clock)
		_check(knows.events.has("night") == at[1] and knows.events.has("dawn") == at[2],
			"at %s: a night %s, a morning after it %s: %s" % [at[0], at[1], at[2], knows.events.keys()])


## A line of its own over `g`, told nothing of another test's day.
static func _line(g: Game) -> NextStep:
	_forget(g)
	return NextStep.new(g)


static func _forget(g: Game) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(NextStep.PATH) == OK and cfg.has_section(BookMarks.section_of(g)):
		cfg.erase_section(BookMarks.section_of(g))
		cfg.save(NextStep.PATH)


## The line says the milestone and what is left of it, a milestone done with its tick, then the next one; after the last
## its last word once. It waits while it is told to, and is gone with the setting off.
func _test_line() -> void:
	var g := _who([])
	var line := _line(g)
	line.look_again()
	_check(line.visible and line._title.text == Lang.f("[first_day_n]", [1, Lang.t(BRANCHES)]), "the first milestone with its number: %s" % line._title.text)
	_check(line._words.text == Lang.f("[first_day_find]", [Lang.t(Items.title("resources:branch")), 0, 1, Lang.t("[core.first_day.find_branch]")]),
		"how many of how many, and where from: %s" % line._words.text)
	_check(line._small.visible and line._recipe == "", "with the thing's picture; a tap opens the article")
	g.workshop.knowledge.seen["resources:branch"] = true
	line.look_again()
	_check(line.visible and line._title.text == Lang.f("[first_day_n]", [1, Lang.t(BRANCHES)])
		and line._words.text == Lang.t("[first_day_step_done]") and not line._small.visible, "done, it shows its tick")
	line.look_again()
	_check(line._words.text == Lang.t("[first_day_step_done]"), "a while")
	line._hold_until = 0
	line.look_again()
	_check(line._title.text == Lang.f("[first_day_n]", [2, Lang.t(CAMPFIRE)]), "then the next one comes")
	for id: String in FirstDay.recipe_of("core:campfire").needs:
		g.workshop.bag.add(id, FirstDay.recipe_of("core:campfire").needs[id])
	line.look_again()
	_check(line._words.text == Lang.t("[first_day_make]") and line._recipe == FirstDay.recipe_of("core:campfire").id,
		"with everything there a tap opens its recipe")
	var wait := [true]
	line.waits = func() -> bool: return wait[0]
	line.look_again()
	_check(not line.visible, "it waits for what matters more")
	wait[0] = false
	line.look_again()
	_check(line.visible, "and is back after it")
	g.settings.values.first_steps = false
	line.look_again()
	_check(not line.visible, "the setting puts it off")
	g.settings.values.first_steps = true
	for id: String in ["core:campfire", "tools:workbench", "tools:stone_axe"]:
		g.workshop.knowledge.seen[id] = true
	g.character.respawns = [["[at_your_bed]", Vector3.ZERO]]
	line.look_again()
	line._hold_until = 0
	line.look_again()
	_check(line._title.text == Lang.f("[first_day_n]", [6, Lang.t(NIGHT)]) and line._words.text == Lang.t("[core.first_day.night.line]"),
		"several done at once, the first of those left is told: %s" % line._title.text)
	g.workshop.knowledge.events["dawn"] = true
	line.look_again()
	_check(line.visible and line._words.text == Lang.t("[first_day_step_done]"), "the last one has its tick too")
	line._hold_until = 0
	line.look_again()
	_check(line.visible and line._title.text == Lang.t("[first_day_over]"), "then the last word")
	line._hold_until = 0
	line.look_again()
	_check(not line.visible, "and it is gone")
	line.free()
	line = _line(g)
	line.look_again()
	_check(not line.visible, "a world entered with all of them done has no line")
	line.free()
	_forget(g)


## The first day is a game day played from the first look at a character just made, on this device; its end, a character
## of old or one that died before has no line, a death within the day does not end it.
func _test_day() -> void:
	var g := _who([])
	var line := _line(g)
	line.look_again()
	g.clock.day += 0.7
	line.look_again()
	_check(line.visible and is_equal_approx(line._left, 0.3), "the line lasts through the day: %s left" % line._left)
	line.free()
	# The game is closed and opened again: days have passed on the server meanwhile, the character has died once.
	g.clock.day += 5.0
	g.character.deaths = 1
	line = NextStep.new(g)
	line.look_again()
	_check(line.visible and line._left > 0.25 and line._left < 0.35, "what is left of the day is kept, the time away does not count: %s" % line._left)
	g.clock.day += 0.4
	line.look_again()
	_check(not line.visible and line._left == 0.0, "the day over, so are the hints")
	line.free()
	line = NextStep.new(g)
	line.look_again()
	_check(not line.visible, "and stay so")
	line.free()
	for c: Array in [[0, 5.0, "a character of old"], [1, 16.0, "one that died before"], [0, -1.0, "one whose birth is not known"]]:
		g.character.deaths = c[0]
		g.character.born = c[1]
		line = _line(g)
		line.look_again()
		_check(not line.visible, "%s has no line" % c[2])
		line.free()
	# The world is still being made for them: when their life began is told a moment later.
	line = _line(g)
	line.look_again()
	g.character.born = g.clock.now()
	line.look_again()
	_check(line.visible and line._left > 0.99, "told of it, the first day begins: %s" % line._left)
	line.free()
	g.workshop.knowledge_in = false
	g.character.born = g.clock.now()
	line = _line(g)
	line.look_again()
	_check(not line.visible and line._left < 0.0, "nothing is looked at before the character's knowledge has come")
	line.free()
	_forget(g)


## On a phone held upright (246 UI pixels beside the buttons) whatever the line says of the game's own milestones goes in
## its two lines, in English and in Russian; with less room it wraps, the number left out first.
func _test_room() -> void:
	var g := _who([])
	g.link.join_url = "ws://somewhere"
	var line := _line(g)
	var was := Lang.code
	for code: String in ["en", "ru"]:
		Lang.use(code)
		line.fit(246.0)
		var steps := FirstDay.steps(g)
		for i in steps.size():
			var s: Dictionary = steps[i]
			var told: Array = [{"do": FirstDay.WORDS}] if s.line != "" else [{"do": FirstDay.MAKE}, {"do": FirstDay.SET, "item": s.item}]
			var r := FirstDay.recipe_of(s.item)
			if s.line == "" and not r.is_empty():
				var raw := {}
				var parts: Array = []
				FirstDay._take_apart(r, 1, g.workshop.bag, raw, parts, 0)
				for id: String in raw:
					told.append({"do": FirstDay.FIND, "item": id, "have": 0, "need": raw[id]})
				for p: Dictionary in parts:
					told.append(p.merged({"do": FirstDay.PART}))
				if r.at != "":
					told.append({"do": FirstDay.STAND, "item": r.at})
			for left: Dictionary in told:
				line._lay(i + 1, Lang.t(s.title), Color.WHITE,
					UiStyle.icon("tick") if left.do in [FirstDay.FIND, FirstDay.PART] else null, NextStep.words_of(s, left), Color.WHITE)
				_check(line._title.text == line._numbered and line._title.autowrap_mode == TextServer.AUTOWRAP_OFF
					and line._words.autowrap_mode == TextServer.AUTOWRAP_OFF, "%s: «%s» «%s» in two lines" % [code, line._numbered, line._words.text])
		line._say_over()
		_check(line._title.autowrap_mode == TextServer.AUTOWRAP_OFF and line._words.autowrap_mode == TextServer.AUTOWRAP_OFF, "%s: the last word too" % code)
		line._lay(4, Lang.t(AXE), Color.WHITE, UiStyle.icon("tick"), "", Color.WHITE)
		line.fit(146.0)
		_check(line._title.text == Lang.t(AXE) and line._wide == 146.0 and line._panel.scale == Vector2.ONE, "%s: with less room the number is left out" % code)
		line.fit(85.0)
		_check(line._panel.scale.x < 1.0 and line._wide * line._panel.scale.x <= 85.5, "%s: with hardly any the line is drawn smaller: %s of %s" % [code, line._panel.scale.x, line._wide])
	if was != "":
		Lang.use(was)
	else:
		TranslationServer.remove_translation(Lang._table)
		Lang._table = null
		Lang.code = ""
	line.free()
	_forget(g)
