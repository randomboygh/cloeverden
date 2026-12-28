extends "res://tests/unit/test_case.gd"
## The hands over a socket, before the server's answer (src/client/input/work/hands_ahead.gd, decision 227): the swing begins
## with the ask, its strike shows once and only before a late answer, the next swing is counted from the ask; over the
## loop nothing changes. What is foreseen against what the server answers: server_test (_run_hands_ahead).

const HandsAhead := preload("res://src/client/input/work/hands_ahead.gd")

const SEEN := {"work": "", "time": 0.4, "at": Vector3.ONE, "stuff": 1}


class Body extends RefCounted:
	var works: Array = []
	var work_kind := ""

	func work(kind: String, seconds: float, _at: Vector3) -> void:
		works.append([kind, seconds])
		work_kind = "dig"


class Link extends RefCounted:
	var socket = null


class Game extends RefCounted:
	var link := Link.new()
	var player := Body.new()


var _struck: Array = []
var _told: Array = []


func _strike(seen: Dictionary, kind: String) -> void:
	_struck.append([seen, kind])


## A blow asked `ago` seconds ago.
func _asked(a: HandsAhead, seen: Dictionary, ago: float) -> HandsAhead.Blow:
	var b := a.begin(seen)
	b.asked -= int(ago * 1000.0)
	return b


## What the one playing an answer reads of it.
func _tell(done: Variant, a: HandsAhead, cooldown: float) -> void:
	_told = [done, a.swung(), a.shown(), a.late(), a.rest(0.5, cooldown)]


func run() -> void:
	var g := Game.new()
	var a := HandsAhead.new(g)
	_check(not a.on(), "over the loop the answers are in at once")
	g.link.socket = RefCounted.new()
	_check(a.on(), "over a socket they come later")
	_check(a.rest(0.5, 0.1) == 0.5 and not a.swung() and not a.shown() and a.late() == 0.0, "an answer of the loop is played whole")
	_late_answer(g, a)
	_early_answer(g, a)
	_two_asked(a)
	_lost(a)


func _late_answer(g: Game, a: HandsAhead) -> void:
	var b := _asked(a, SEEN, 0.1)
	_check(g.player.works == [["", 0.4]] and b.kind == "dig", "the body swings with the ask: %s" % [g.player.works])
	a.step(0.5, _strike)
	_check(_struck.is_empty(), "nothing is struck before the strike")
	b.asked -= 200
	a.step(0.5, _strike)
	a.step(0.5, _strike)
	_check(_struck == [[SEEN, "dig"]], "the strike shows once, before the answer: %s" % [_struck])
	a.answer("done", b, _tell.bind(a, 0.4))
	_check(_told[0] == "done" and _told[1] and _told[2] and absf(_told[3] - 0.3) < 0.05, "the answer knows what was shown: %s" % [_told])
	_check(absf(_told[4] - 0.2) < 0.05, "the hands wait what is left of the swing from the ask: %s" % [_told[4]])
	_check(a.answered == null and a.waiting.is_empty(), "and it is over")


func _early_answer(g: Game, a: HandsAhead) -> void:
	_struck.clear()
	var b := _asked(a, SEEN, 0.1)
	a.answer({}, b, _tell.bind(a, 0.4))
	_check(_told[1] and not _told[2], "an answer before the strike shows the strike itself")
	b.asked -= 1000
	a.step(0.5, _strike)
	_check(_struck.is_empty(), "a work refused before its strike is not heard")
	# Nothing foreseen: the swing begins with the answer, the hands are still paced from the ask.
	var n := g.player.works.size()
	b = _asked(a, {}, 0.3)
	a.step(0.5, _strike)
	a.answer("done", b, _tell.bind(a, 0.0))
	_check(g.player.works.size() == n and _struck.is_empty() and not _told[1] and _told[3] == 0.0 and absf(_told[4] - 0.2) < 0.05,
		"what is not foreseen begins with the answer, at the hands' own pace: %s" % [_told])
	b = _asked(a, SEEN, 0.9)
	a.answer("done", b, _tell.bind(a, 0.3))
	_check(_told[4] == 0.0, "after an answer later than the swing the hands are free at once")


func _two_asked(a: HandsAhead) -> void:
	var first := _asked(a, SEEN, 0.45)
	var second := _asked(a, SEEN, 0.05)
	a.answer("done", first, _tell.bind(a, 0.35))
	_check(_told[4] == 0.35, "an answer to an earlier ask does not free the hands from the later one: %s" % [_told[4]])
	a.answer("done", second, _tell.bind(a, 0.3))
	_check(absf(_told[4] - 0.45) < 0.05, "the later one's own does")


func _lost(a: HandsAhead) -> void:
	_struck.clear()
	_asked(a, SEEN, 60.0)
	a.step(0.5, _strike)
	_check(a.waiting.is_empty() and _struck.is_empty(), "a work asked of a server lost meanwhile is forgotten")
