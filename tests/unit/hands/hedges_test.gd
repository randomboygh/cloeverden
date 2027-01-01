extends "res://tests/unit/test_case.gd"
## Living hedges (backlog 2ад item 13, Hedges, HedgeModel, HedgeWindow): planted in a line on soil, grown and overgrown by the days
## alone, trimmed with shears one bush or whole, kept by the land's rights, taken up as they were; their cards and their window.

const Hedges := preload("res://src/shared/game/placed/hedges.gd")
const HedgeModel := preload("res://src/client/view/models/hedge_model.gd")
const HedgeWindow := preload("res://src/client/ui/things/hedge_window.gd")
const HedgeView := preload("res://src/client/game/hedge_view.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const Gathering := preload("res://src/client/game/gathering.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Decay := preload("res://src/shared/game/placed/decay.gd")
const SHRUB := "plants:shrub_hedge"
const JUNIPER := "plants:juniper_hedge"
const SHEARS := "tools:iron_shears"
const BRANCH := "resources:branch"


class Hand:
	var item := ""

	func held() -> String:
		return item


class Net:
	var asked := []

	func request(kind: String, args: Array) -> Dictionary:
		asked.append([kind, args])
		return {"done": true, "value": true}


class Hud:
	var opened := []

	func open_sign(e: Dictionary) -> void:
		opened.append(e.cell)


class Game:
	var land = null
	var clock
	var character := Hand.new()
	var net := Net.new()
	var hud := Hud.new()


class NoLand:
	func may_build_on(_cell: Vector3i) -> bool:
		return false


func run() -> void:
	_test_days()
	_test_text()
	_test_solid()
	_test_trim()
	_test_whole()
	_test_room()
	_test_line()
	_test_taken_up()
	_test_cards()
	_test_window()
	_test_taps()


func _shearer(placed) -> Builder:
	var who := Builder.new()
	who.placed = placed
	who.position = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	who.inventory.add(SHEARS, 1)
	who.item = SHEARS
	return who


func _ground() -> WorldData:
	var w := _flat()
	for x in range(0, 30):
		for z in range(0, 30):
			w.set_cell(x, 0, z, Mat.DIRT)
	w.build_day = 50
	return w


func _clock(day: int) -> Clock:
	var c := Clock.new()
	c.day = day
	return c


## A row of `n` hedges from (5, 8) along x, planted long ago and never trimmed.
func _row(placed, n: int, text := "") -> void:
	for x in range(5, 5 + n):
		placed.put(SHRUB, Vector3i(x, 1, 8), {"set_day": 10, "text": text})


func _test_days() -> void:
	var e := {"item": SHRUB, "set_day": 50, "text": ""}
	_check(Hedges.age(e, 50) == 0.0 and Hedges.high(e, 50) == Hedges.PLANTED and Hedges.age(e, 53) == 1.0 and Hedges.high(e, 53) == 17.0, "grown in three days")
	_check(Hedges.shag(e, 51) == Hedges.SHAGGY and Hedges.shag(e, 53) == Hedges.TRIMMED and Hedges.shag(e, 55) == Hedges.TRIMMED
		and Hedges.shag(e, 56) == Hedges.SHAGGY and Hedges.shag(e, 58) == Hedges.SHAGGY and Hedges.shag(e, 59) == Hedges.OVERGROWN, "shaggy after three days more, overgrown after six")
	e.text = "wave|2|70"
	_check(Hedges.shag(e, 72) == Hedges.TRIMMED and Hedges.shag(e, 73) == Hedges.SHAGGY and Hedges.shag(e, 76) == Hedges.OVERGROWN and Hedges.high(e, 72) == 28.0, "and so after a trimming")
	_check(Hedges.age({"item": SHRUB, "set_day": 90}, 20) == 1.0 and Hedges.shag({"item": SHRUB, "set_day": 90, "text": "flat|1|95"}, 20) == Hedges.OVERGROWN,
		"days yet to come are long gone ones")


func _test_text() -> void:
	_check(Hedges.clean("teeth|0|12") == "teeth|0|12" and Hedges.clean("flat|9|-7") == "flat|2|-1", "a hedge's text is kept in bounds")
	for bad: String in ["", "x", "flat|1", "square|1|2", "flat|a|2", "flat|1|2|3"]:
		_check(Hedges.clean(bad) == "", "no form: %s" % bad)
	var w := _ground()
	var placed = _placed(w)
	placed.put(JUNIPER, Vector3i(5, 1, 5), {"text": "cones|2|40", "set_day": 12})
	var other := Placed.new()
	other.world = w
	other.from_list(JSON.parse_string(JSON.stringify(placed.to_list())))
	var e: Dictionary = other.at(Vector3i(5, 1, 5))
	_check(e.text == "cones|2|40" and e.set_day == 12, "saved and read back")
	_check(not Decay.decays_thing(e) and Decay.decays_thing({"item": "tools:fence"}), "a hedge lives, it does not decay as a fence")


func _test_solid() -> void:
	var w := _ground()
	var placed = _placed(w)
	var e: Dictionary = placed.put(SHRUB, Vector3i(5, 1, 5))
	var top := func() -> float: return (w.blockers[Vector3i(5, 1, 5)][0] as AABB).size.y
	_check(is_equal_approx(top.call(), 0.75) and Placed.is_fence(e) and not Placed.movable(e), "low as it is planted")
	w.build_day = 53
	placed.grow_hedges()
	_check(is_equal_approx(top.call(), Placed.FENCE_TOP), "grown up, it is as high as a fence: %s" % top.call())
	placed.put(SHRUB, Vector3i(6, 1, 5))
	_check(placed.at(Vector3i(5, 1, 5)).join == 2 and w.blocker_part(5, 1, 5, 0.9, 1.0, 0.4, 0.6) > 0.9 and w.blocker_part(5, 1, 5, 0.0, 0.1, 0.4, 0.6) == 0.0,
		"it closes up to the next one")
	var low: Dictionary = placed.put(SHRUB, Vector3i(9, 1, 5), {"text": "flat|0|50", "set_day": 1})
	_check((placed.boxes_of(low)[0][0] as AABB).size.y < 1.45, "a low one is jumped over")


func _test_trim() -> void:
	var w := _ground()
	var placed = _placed(w)
	var who := _shearer(placed)
	_row(placed, 3)
	var at := Vector3i(5, 1, 8)
	who.item = ""
	_check(not Hedges.trim(placed, who, placed.at(at), "wave", 1, false, _clock(50)) and placed.at(at).text == "", "not with bare hands")
	who.item = "tools:flint_knife"
	_check(not Hedges.trim(placed, who, placed.at(at), "wave", 1, false, _clock(50)), "nor with a knife")
	who.item = SHEARS
	_check(Hedges.trim(placed, who, placed.at(at), "wave", 1, false, _clock(50)) and placed.at(at).text == "wave|1|50"
		and placed.at(Vector3i(6, 1, 8)).text == "" and placed.at(at).set_day == 10, "one bush is trimmed")
	_check(not Hedges.trim(placed, who, placed.at(at), "wave", 1, false, _clock(50)), "there is nothing left to trim")
	_check(Hedges.trim(placed, who, placed.at(at), "balls", 0, false, _clock(50)) and placed.at(at).text == "balls|0|50", "but another form is given at once")


func _test_whole() -> void:
	var w := _ground()
	var placed = _placed(w)
	var who := _shearer(placed)
	_row(placed, 20)
	placed.put(SHRUB, Vector3i(8, 1, 12), {"set_day": 10})
	placed.put(JUNIPER, Vector3i(5, 1, 9), {"set_day": 10, "text": "cones|2|20"})
	_check(Hedges.whole(placed, placed.at(Vector3i(5, 1, 8))).size() == 21, "all that is joined is one hedge")
	_check(Hedges.trim(placed, who, placed.at(Vector3i(7, 1, 8)), "teeth", 1, true, _clock(50)), "trimmed whole")
	_check(range(5, 25).all(func(x: int) -> bool: return placed.at(Vector3i(x, 1, 8)).text == "teeth|1|50") and placed.at(Vector3i(5, 1, 9)).text == "teeth|1|50"
		and placed.at(Vector3i(8, 1, 12)).text == "", "all of it and no other")
	var n: int = who.inventory.count(BRANCH)
	_check(n >= 3 and n <= 19, "about a branch from two overgrown bushes: %d" % n)
	placed.put(JUNIPER, Vector3i(5, 1, 9), {"set_day": 10, "text": "cones|2|20"})
	_check(Hedges.trim(placed, who, placed.at(Vector3i(7, 1, 8)), "", 0, true, _clock(56)) and placed.at(Vector3i(9, 1, 8)).text == "teeth|1|56",
		"trimmed as it was, each keeps its form")


func _test_room() -> void:
	var w := _ground()
	var placed = _placed(w)
	var who := _shearer(placed)
	_row(placed, 2)
	w.set_cell(5, 4, 8, Mat.STONE)
	_check(Hedges.trim(placed, who, placed.at(Vector3i(6, 1, 8)), "flat", 2, true, _clock(50)) and placed.at(Vector3i(6, 1, 8)).text == "flat|2|50"
		and placed.at(Vector3i(5, 1, 8)).text == "", "a high one needs room over it")


func _test_line() -> void:
	var w := _ground()
	for x in range(20, 30):
		w.set_cell(x, 0, 14, Mat.STONE)
	var placed = _placed(w)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var plans := Plans.new()
	actions.plans = plans
	var who := _shearer(placed)
	_check(Plans.is_fence(SHRUB), "a hedge is planted in the build mode as a fence is")
	_check(not plans._put_fence(actions, who, Vector3i(12, 1, 14), SHRUB, true, null).is_empty() and not placed.at(Vector3i(12, 1, 14)).is_empty(), "in soil")
	_check(plans._put_fence(actions, who, Vector3i(22, 1, 14), SHRUB, true, null).is_empty() and placed.at(Vector3i(22, 1, 14)).is_empty(), "not on stone")


func _test_taken_up() -> void:
	var w := _ground()
	var placed = _placed(w)
	var who := _shearer(placed)
	_row(placed, 1, "wave|1|40")
	_check(placed.take_up(who, placed.at(Vector3i(5, 1, 8))) and who.inventory.count(SHRUB) == 1 and not "wave" in JSON.stringify(who.inventory.to_dict()),
		"dug up, it is a piece of hedge as any other")


func _test_cards() -> void:
	if TreeVolumes.bush_looks.is_empty():
		TreeVolumes.setup()
	var w := _ground()
	var placed = _placed(w)
	for i in Hedges.FORMS.size():
		for id: String in [SHRUB, JUNIPER, "plants:rosehip_hedge"]:
			for x in range(3, 7):
				placed.put(id, Vector3i(x, 1, 2 + i * 3), {"set_day": 10, "text": "%s|%d|49" % [Hedges.FORMS[i], i % 3]})
			var job := TreeVolumes.PairJob.new()
			for x in range(3, 7):
				var e: Dictionary = placed.at(Vector3i(x, 1, 2 + i * 3))
				HedgeModel.lay(job, HedgeModel.spec(placed, e, 50), e.cell)
				placed.take_away(e)
			var a := job.quads
			_check(a > 80 and a < 800 and job.surfaces[0].quads > 0 and job.surfaces[2].quads > 0, "%s as %s: %d cards" % [id, Hedges.FORMS[i], a])
			_check(TreeVolumes.finish_pair(job)[0] != null, "makes a mesh")
	_row(placed, 3)
	var mid := HedgeModel.spec(placed, placed.at(Vector3i(6, 1, 8)), 50)
	_check(mid.sides == [0.0, 17.0, 0.0, 17.0] and mid.shag == Hedges.OVERGROWN and not mid.top, "it knows its neighbours: %s" % [mid])
	var clock := _clock(50)
	clock.season = 1
	clock.season_clock = 0.3 * clock.season_days
	_check(HedgeView.bloom_now(clock) == HedgeView.FLOWER_STEPS, "the roses flower in summer")
	clock.season = 2
	_check(HedgeView.bloom_now(clock) == 0, "and no longer in autumn")


func _test_window() -> void:
	for screen: Vector2 in [Vector2(400, 869), Vector2(869, 400)]:
		var game := Game.new()
		var host := Control.new()
		host.size = screen
		var win = HedgeWindow.new(game, {"cell": Vector3i(3, 1, 4), "item": SHRUB, "text": "wave|1|40"})
		host.add_child(win)
		win._ready()
		_check(win.form == 2 and win.high == 1 and win.whole and win._picture.texture != null and win.rows.text_of(0) != "", "the hedge as it is")
		win.rows.step(0, 1)
		win.rows.step(1, 1)
		win.rows.step(2, 1)
		win.save()
		_check(game.net.asked == [[Protocol.HEDGE_TRIM, [Vector3i(3, 1, 4), "teeth", 2, false]]] and win.is_queued_for_deletion(), "asks the server and closes: %s" % [game.net.asked])
		host.free()
	var other := Game.new()
	other.land = NoLand.new()
	var look := Control.new()
	look.size = Vector2(400, 869)
	var only = HedgeWindow.new(other, {"cell": Vector3i(3, 1, 4), "item": SHRUB, "text": ""})
	look.add_child(only)
	only._ready()
	_check(only.rows.rows.is_empty(), "on another's land one only looks")
	look.free()


func _test_taps() -> void:
	var game := Game.new()
	game.clock = _clock(50)
	var hands := Gathering.new(game)
	var e := {"item": SHRUB, "cell": Vector3i(5, 1, 8), "key": Vector3i(5, 1, 8), "set_day": 10, "text": "wave|1|20", "items": null}
	_check(not hands.gather({"prop": e}) and hands.act_of({"prop": e})[1] == "[the_hedge_needs_shears_n2]", "bare hands do nothing, the tip says what it needs")
	game.character.item = SHEARS
	_check(hands.act_of({"prop": e})[1] == "[trim_the_hedge_n2]" and hands.gather({"prop": e})
		and game.net.asked == [[Protocol.HEDGE_TRIM, [Vector3i(5, 1, 8), "", 1, true]]] and game.hud.opened.is_empty(), "overgrown, it is trimmed at once")
	e.text = "wave|1|49"
	_check(hands.gather({"prop": e}) and game.hud.opened == [Vector3i(5, 1, 8)] and game.net.asked.size() == 1, "a neat one opens the window")
	e.text = ""
	_check(hands.gather({"prop": e}) and game.hud.opened.size() == 2, "so does one with no form chosen")
