extends "res://tests/unit/test_case.gd"
## The thanks for what another built (Thanks): who may be thanked and for what, once for a place, a bridge known by the water
## under it, what the builder is told and when it is shown to them no more, the save, and the client's sheet and toasts.

const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Thanks := preload("res://src/shared/game/people/thanks.gd")
const ClientThanks := preload("res://src/client/game/thanks.gd")
const ThanksCard := preload("res://src/client/ui/people/thanks_card.gd")

const CELL := WorldData.CELL


## What the client's module reads of Main.
class Game:
	extends RefCounted
	var bot = null
	var hidden := {}
	var hud = self
	var net = self
	var toasts: Array = []
	var sheets := 0
	var asked: Array = []

	func toast(text: String) -> void:
		toasts.append(text)

	func ask_thanks() -> void:
		sheets += 1

	func request(kind: String, args: Array) -> void:
		asked.append([kind, args])


func run() -> void:
	_test_may()
	_test_bridge()
	_test_told()
	_test_kept()
	_test_saved()
	_test_client()


func _who(id: int, called: String) -> PlayerLink:
	var link := PlayerLink.new(_s)
	link.who.id = id
	link.who.player_name = called
	link.who.teleport(Vector3(10.5, 1.0, 10.5) * CELL)
	return link


var _s: Session


func _thing(item: String, cell: Vector3i, by: int) -> Dictionary:
	return {"item": item, "cell": cell, "by": by}


func _test_may() -> void:
	var c := Vector3i(3, 1, 3)
	_check(Thanks.may(_thing("tools:wooden_bench", c, 2), 1) and Thanks.may(_thing("tools:travel_box", c, 2), 1), "a bench and a box of another's")
	_check(not Thanks.may(_thing("tools:wooden_bench", c, 1), 1) and not Thanks.may(_thing("tools:wooden_bench", c, 0), 1),
		"not one's own, nor nobody's")
	var none := 0
	for id: String in Items.IDS:
		var item := Items.get_item(id)
		if item.get("claims", false) or item.get("trap", 0.0) > 0.0 or item.get("big_trap", "") != "":
			_check(not Thanks.may(_thing(id, c, 2), 1), "no thanks for a post or a trap: %s" % id)
			none += 1
	_check(none >= 3, "posts and traps were looked at: %d" % none)


func _test_bridge() -> void:
	var w := _flat(64)
	var planks := Mat.index("materials:planks")
	_check(not Thanks.on_bridge(w, _thing("tools:fence", Vector3i(5, 1, 5), 2)), "a fence on the ground is on no bridge")
	w.set_cell(8, 0, 8, Mat.WATER)
	w.set_cell(8, 3, 8, planks)
	_check(Thanks.on_bridge(w, _thing("tools:fence", Vector3i(8, 4, 8), 2)), "one on a deck over water is")
	w.set_cell(9, 3, 9, planks)
	_check(not Thanks.on_bridge(w, _thing("tools:fence", Vector3i(9, 4, 9), 2)), "one on a floor over the ground is not")
	_check(not Thanks.on_bridge(w, _thing("tools:raft", Vector3i(8, 1, 8), 2)), "nor what floats on the water")


func _test_told() -> void:
	var w := _flat(64)
	_s = Session.new(w, null, Clock.new(), Rules.new(), _placed(w))
	var a := _who(1, "Аня")
	var b := _who(2, "Боря")
	a.flush()
	b.flush()
	var bench: Dictionary = _s.placed.put("tools:wooden_bench", Vector3i(11, 1, 10), {"by": 2})
	_check(a.requests.handle(Protocol.request(Protocol.THANK, 1, [bench.key]))[1] == true and a.who.gesture == "thanks", "she thanks him with a bow")
	_check(a.requests.handle(Protocol.request(Protocol.THANK, 2, [bench.key]))[1] == false, "once")
	var told := _of(b)
	_check(told.size() == 1 and told[0] == [[[1, "tools:wooden_bench", false, 1, "Аня"]], [], 1], "he is told: %s" % [told])
	var mine := _of(a)
	_check(mine.size() == 1 and mine[0] == [[], [[2, bench.cell]], 0], "she sees it said: %s" % [mine])
	# Come in again before their game showed it, they are told again; after, no more.
	b.leave()
	b = _who(2, "Боря")
	_check(_of(b)[0][0].size() == 1, "not shown yet, it is told at the next entry")
	_check(b.requests.handle(Protocol.request(Protocol.THANKS_READ, 1, [1]))[1] == true, "his game showed it")
	b.leave()
	b = _who(2, "Боря")
	_check(_of(b)[0] == [[], [], 1], "shown once, only counted")
	a.leave()
	b.leave()
	_s.close()
	_s = null


func _of(link: PlayerLink) -> Array:
	return link.flush().map(func(m: PackedByteArray) -> Array: return Protocol.decode(m)).filter(
		func(e: Array) -> bool: return e[0] == Protocol.THANKS).map(func(e: Array) -> Variant: return e[1])


## A stand-in for a Character that thanks.
class Person:
	extends RefCounted
	var id := 1
	var player_name := "Аня"
	var gesture := ""
	var gesture_until := 0.0
	var riding := ""
	var body = null
	var vitals := {"asleep": false}

	func moving() -> bool:
		return false


func _test_kept() -> void:
	var w := _flat(64)
	var t := Thanks.new()
	var p := Person.new()
	_check(t.say(p, _thing("tools:stool", Vector3i(0, 1, 0), 2), w, 0.0) and not t.say(p, _thing("tools:fence", Vector3i(16, 1, -16), 2), w, 0.0)
		and t.say(p, _thing("tools:fence", Vector3i(17, 1, 0), 2), w, 0.0) and t.say(p, _thing("tools:fence", Vector3i(0, 1, 0), 3), w, 0.0),
		"one builder is thanked once for a place, another beside them too")
	for i in Thanks.KEPT + 5:
		p.id = 10 + i
		t.say(p, _thing("tools:stool", Vector3i(0, 1, 0), 2), w, 0.0)
	_check(t.view(2)[0].size() == Thanks.KEPT and t.view(2)[2] == Thanks.KEPT + 7 and t.view(3)[0].size() == 1, "the oldest go, all are counted")


func _test_saved() -> void:
	var t := Thanks.new()
	var p := Person.new()
	t.say(p, _thing("tools:stool", Vector3i(-3, 1, 4), 2), _flat(64), 0.0)
	var again := Thanks.new()
	again.from_saved(JSON.parse_string(JSON.stringify(t.to_saved())))
	_check(again.view(2) == t.view(2) and again.view(1) == t.view(1) and again.given[0].cell == Vector3i(-3, 1, 4), "saved and read: %s" % [again.given])
	for bad: Variant in [null, 5, {"given": 3, "counts": []}, {"given": [1, {}, {"from": "a"}, {"from": 1, "to": 2, "name": "x", "item": "y", "cell": [1, "2", 3]}],
			"counts": {"x": 1, "2": "many", "3": -1}}]:
		again.from_saved(bad)
		_check(again.given.is_empty() and again.counts.is_empty(), "a save written by hand gives none: %s" % [bad])


func _test_client() -> void:
	var g := Game.new()
	var c := ClientThanks.new(g)
	var bench := "tools:wooden_bench"
	c.take([[1, bench, false, 4, "Аня"], [2, "tools:fence", true, 5, "Мира"], [3, bench, false, 6, "Петя"], [4, bench, false, 7, "Аня"]], [[9, Vector3i(1, 1, 1)]], 4)
	_check(g.sheets == 1 and g.toasts.is_empty() and g.asked.is_empty(), "what was said while away waits for its sheet")
	_check(c.rows() == [[bench, Items.title(bench), ["Аня", "Петя"]], ["tools:fence", "[the_bridge]", ["Мира"]]], "a row for each thing: %s" % [c.rows()])
	_check(c.done(_thing("tools:stool", Vector3i(5, 1, 5), 9)) and not c.done(_thing("tools:stool", Vector3i(5, 1, 5), 8)), "it knows whom the player thanked")
	var card := ThanksCard.new()
	card.rows = c.rows()
	card.total = 20
	card.size = Vector2(360, 780)
	card.lay_out()
	_check(card.whole.size.x * card.whole.scale.x <= 360.0 and card.whole.position.y >= 0.0, "the sheet fits an upright phone")
	card.free()
	c.close()
	_check(g.asked == [[Protocol.THANKS_READ, [4]]] and c.waiting.is_empty(), "closed, it was shown")
	c.take([[4, bench, false, 7, "Аня"], [5, bench, false, 8, "Оля"]], [], 5)
	_check(g.toasts.size() == 1 and g.sheets == 1 and g.asked[-1] == [Protocol.THANKS_READ, [5]], "one said while they play is a toast")
	g.hidden[8] = true
	c.take([[6, bench, false, 8, "Оля"], ["x"], [7, 5, false, 8, "Оля"]], [3, ["a", 1]], 6)
	_check(g.toasts.size() == 1 and g.asked[-1] == [Protocol.THANKS_READ, [6]] and c.said.is_empty(), "a hidden player's is not shown, what does not fit is left out")
