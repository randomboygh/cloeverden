extends RefCounted
## The player's duel as the server tells it (Protocol.DUEL; the rules are
## src/shared/game/duels.gd): the challenges waiting for an answer (`asks`: [[id, name]…]), the
## duel going on ({} none: "with", "name", "health" the other's, and "start" and "end", local
## seconds of its first blow and of its end) and whom the player challenged (`asked`, 0 none).
## Asks the server to challenge, answer and give up through `game.net`.

const Protocol := preload("res://src/shared/net/protocol.gd")

## The challenges or the duel changed.
signal changed

var game
var asks: Array = []
var duel := {}
var asked := 0


## `g` is the Main node (null in a unit test that gives only what it reads).
func _init(g = null) -> void:
	game = g


## The DUEL event's args: [challenges, duel, asked].
func take(waiting: Array, state: Array, to: int) -> void:
	asks = waiting.filter(func(e: Variant) -> bool: return e is Array and e.size() == 2 and e[0] is int and e[1] is String)
	asked = to
	var d := {}
	if state.size() == 5 and state[0] is int and state[1] is String and (state[2] is float or state[2] is int) \
			and (state[3] is float or state[3] is int) and state[4] is int:
		var now := _now()
		d = {"with": state[0], "name": state[1], "health": state[4],
			"start": now + clampf(float(state[2]), 0.0, 10.0), "end": now + clampf(float(state[2]) + float(state[3]), 0.0, 600.0)}
	duel = d
	changed.emit()


func dueling() -> bool:
	return not duel.is_empty()


## The other duellist's name ("" with no duel).
func rival() -> String:
	return str(duel.get("name", ""))


## The other duellist's health (whole units, 0 with no duel).
func rival_health() -> int:
	return int(duel.get("health", 0))


## Seconds to the duel's first blow (0 once it goes on).
func countdown() -> float:
	return maxf(0.0, float(duel.get("start", 0.0)) - _now())


## Whether the duel's first blow came less than `seconds` ago.
func just_began(seconds: float) -> bool:
	var since := _now() - float(duel.get("start", 0.0))
	return dueling() and since >= 0.0 and since < seconds


## Seconds left of the duel.
func left() -> float:
	return maxf(0.0, float(duel.get("end", 0.0)) - maxf(_now(), float(duel.get("start", 0.0))))


func ask(id: int) -> void:
	game.net.request(Protocol.DUEL_ASK, [id])


func answer(id: int, yes: bool) -> void:
	game.net.request(Protocol.DUEL_ANSWER, [id, yes])


## Gives the duel up, or takes the challenge back.
func give_up() -> void:
	game.net.request(Protocol.DUEL_YIELD, [])


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
