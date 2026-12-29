extends RefCounted
## The thanks for what players built as the server tells them (Protocol.THANKS; the rules are src/shared/game/people/thanks.gd):
## those said while the player was away come on a sheet as they enter (ThanksCard), one said while they play is a toast; what
## was shown is told to the server, so it is shown once. `game` is the Main node.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Items := preload("res://src/shared/content/items.gd")
const Rules := preload("res://src/shared/game/people/thanks.gd")

## More new thanks than this at once (a connection lost and back) come on a sheet too.
const TOASTS := 3

var game
## What the player thanked for: [[whose, cell]…].
var said: Array = []
## The thanks the sheet is to show, the newest last: [[number, item, on a bridge, who thanked, their name]…].
var waiting: Array = []
## How many thanks the player had in all.
var total := 0
var _came := false
var _last := 0


func _init(g) -> void:
	game = g


## The THANKS event's args (Thanks.view).
func take(news: Array, mine: Array, all: int) -> void:
	total = all
	said = mine.filter(func(e: Variant) -> bool: return e is Array and e.size() == 2 and e[0] is int and e[1] is Vector3i)
	var fresh := news.filter(func(e: Variant) -> bool:
		return e is Array and e.size() == 5 and e[0] is int and e[0] > _last and e[1] is String and Items.has(e[1]) and e[2] is bool \
			and e[3] is int and e[4] is String)
	var first := not _came
	_came = true
	if fresh.is_empty() or game.bot != null:
		return
	_last = fresh[-1][0]
	var seen := fresh.filter(func(e: Array) -> bool: return not game.hidden.has(e[3]))
	if seen.is_empty():
		_read()
	elif first or seen.size() > TOASTS or not waiting.is_empty():
		waiting.append_array(seen)
		game.hud.ask_thanks()
	else:
		for e: Array in seen:
			game.hud.toast(Lang.line("[s_thanks_you_for]", [Protocol.clean_text(e[4], Rules.WORDS), title(e)]))
		_read()


## The sheet was closed by the player.
func close() -> void:
	waiting.clear()
	_read()


func _read() -> void:
	game.net.request(Protocol.THANKS_READ, [_last])


## What thanks `e` is for: the bridge it stood on, else the thing.
static func title(e: Array) -> String:
	return "[the_bridge]" if e[2] else Items.title(e[1])


## The rows of the sheet: [[item, its words, [the names, the newest first]]…], the newest first.
func rows() -> Array:
	var out := []
	for i in range(waiting.size() - 1, -1, -1):
		var e: Array = waiting[i]
		var name := Protocol.clean_text(e[4], Rules.WORDS)
		var at := out.find_custom(func(r: Array) -> bool: return r[1] == title(e))
		if at < 0:
			out.append([e[1], title(e), [name]])
		elif not name in out[at][2]:
			out[at][2].append(name)
	return out


## Whether the player may thank for placed thing `e`, and whether they did already.
func may(e: Dictionary) -> bool:
	return Rules.may(e, game.link.my_id(0))


func done(e: Dictionary) -> bool:
	return said.any(func(t: Array) -> bool: return t[0] == int(e.get("by", 0)) and Rules.one_place(t[1], e.cell))


## Thanks for placed thing `e`.
func say(e: Dictionary) -> void:
	game.net.request(Protocol.THANK, [e.key])
	game.player.set_gesture("thanks")
	game.hud.toast("[thanks_told]")
