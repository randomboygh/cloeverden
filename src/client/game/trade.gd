extends RefCounted
## The player's trade as the server tells it (Protocol.TRADE; the rules are
## src/shared/game/people/trades.gd): the askings waiting for an answer (`asks`: [[id, name]…]),
## the trade going on ({} none: "with", "name", "mine" [[slot, count]…], "theirs" [stack…],
## "ready" own agreement, "their_ready") and whom the player asked (`asked`, 0 none). Asks the
## server to ask, answer, offer, agree and cancel through `game.net`.

const Protocol := preload("res://src/shared/net/protocol.gd")

## The askings, the trade or its offers changed.
signal changed

var game
var asks: Array = []
var trade := {}
var asked := 0


## `g` is the Main node (null in a unit test that gives only what it reads).
func _init(g = null) -> void:
	game = g


## The TRADE event's args: [askings, trade, asked].
func take(waiting: Array, state: Array, to: int) -> void:
	asks = waiting.filter(func(e: Variant) -> bool: return e is Array and e.size() == 2 and e[0] is int and e[1] is String)
	asked = to
	var t := {}
	if state.size() == 6 and state[0] is int and state[1] is String and state[2] is Array and state[3] is Array \
			and state[4] is bool and state[5] is bool:
		t = {"with": state[0], "name": state[1], "ready": state[4], "their_ready": state[5],
			"mine": (state[2] as Array).filter(func(e: Variant) -> bool:
				return e is Array and e.size() == 2 and e[0] is int and e[1] is int),
			"theirs": (state[3] as Array).filter(func(e: Variant) -> bool:
				return e is Array and e.size() >= 2 and e[0] is String and e[1] is int)}
	trade = t
	changed.emit()


func trading() -> bool:
	return not trade.is_empty()


## How many of bag slot `slot` the player offers (0 none).
func offered(slot: int) -> int:
	for e: Array in trade.get("mine", []):
		if e[0] == slot:
			return e[1]
	return 0


func ask(id: int) -> void:
	game.net.request(Protocol.TRADE_ASK, [id])


func answer(id: int, yes: bool) -> void:
	game.net.request(Protocol.TRADE_ANSWER, [id, yes])


## Offers `count` of bag slot `slot` (0 takes it back).
func put(slot: int, count: int) -> void:
	game.net.request(Protocol.TRADE_PUT, [slot, count])


func agree(on: bool) -> void:
	game.net.request(Protocol.TRADE_READY, [on])


func cancel() -> void:
	game.net.request(Protocol.TRADE_CANCEL, [])
