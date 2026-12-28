extends RefCounted
## The hands in another's world, where the server's answer to a work takes the ping to come (decision 227, backlog 2п.7):
## the swing begins with the press, and its sound, the bits that fly and the tree's shudder come at its strike, as
## foreseen (WorkForesight); what the work changes (the block gone, the tree fallen, a thing in the bag) comes with the
## answer alone, so nothing is ever taken back. The next swing is counted from the press too, so the ping does not slow
## the hands. Each ask is a Blow; Controls._did, playing the answer, leaves out what the blow has shown. Over the loop
## (single player) the answer is in at once and none of this is used.

const WorkForesight := preload("res://src/client/input/work/work_foresight.gd")

## A blow not answered for so long (ms) will not be: the connection was lost.
const LOST_MS := 10000


## A work asked of the server.
class Blow extends RefCounted:
	## When it was asked (Time.get_ticks_msec).
	var asked := 0
	## The work foreseen (WorkForesight), {} for none, and the body's work it plays.
	var seen := {}
	var kind := ""
	## Its strike was seen and heard before the answer.
	var shown := false

	## Seconds since it was asked.
	func age() -> float:
		return (Time.get_ticks_msec() - asked) / 1000.0


var game
var foresight: WorkForesight
## The blows waiting for their answers, oldest first.
var waiting: Array[Blow] = []
## The blow whose answer is being played now, null for none (the loop, a shot).
var answered: Blow = null
## The last blow asked.
var _last: Blow = null


func _init(g) -> void:
	game = g
	foresight = WorkForesight.new(g)


## Whether answers come later (a socket).
func on() -> bool:
	return game.link.socket != null


## A work is asked, foreseen as `seen`: the body swings now.
func begin(seen: Dictionary) -> Blow:
	var b := Blow.new()
	b.asked = Time.get_ticks_msec()
	b.seen = seen
	if not seen.is_empty():
		game.player.work(seen.work, seen.time, seen.at)
		b.kind = game.player.work_kind
	waiting.append(b)
	_last = b
	return b


## The answer to `b` came: `then` plays it, asking this object what is left to show.
func answer(done: Variant, b: Blow, then: Callable) -> void:
	waiting.erase(b)
	answered = b
	if then.is_valid():
		then.call(done)
	answered = null


## Shows, by `strike` (a Callable of a work), each foreseen blow that strikes at share `at` of its swing before its answer;
## called every frame.
func step(at: float, strike: Callable) -> void:
	while not waiting.is_empty() and waiting[0].age() * 1000.0 > LOST_MS:
		waiting.pop_front()
	for b in waiting:
		if not b.shown and not b.seen.is_empty() and b.age() >= b.seen.time * at:
			b.shown = true
			strike.call(b.seen, b.kind)


## Whether the swing of the answer played now is under way already.
func swung() -> bool:
	return answered != null and not answered.seen.is_empty()


## Whether its strike was shown already.
func shown() -> bool:
	return answered != null and answered.shown


## Seconds of the swing gone when its answer came: 0 for one that begins with it.
func late() -> float:
	return answered.age() if swung() else 0.0


## Seconds until the hands are free after a swing of `seconds` answered now, when they waited `cooldown` more: counted
## from the ask, and no shorter than a work asked after it holds them.
func rest(seconds: float, cooldown: float) -> float:
	if answered == null:
		return seconds
	var left := maxf(0.0, seconds - answered.age())
	return left if answered == _last else maxf(cooldown, left)
