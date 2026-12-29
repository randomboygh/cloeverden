extends RefCounted
## One player on another's back as the server tells it (Protocol.CARRY; the rules are src/shared/game/people/carries.gd): the
## askings waiting for an answer (`asks`: [[id, name]…]), and in the player's character who carries them (`carried_by`)
## and whom they carry (`carries`). Asks the server to take up, answer and put down through `game.net`.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The askings, or who carries whom, changed.
signal changed

var game
var asks: Array = []
## Whether the stick was let go since the player was taken up: only then a push of it gets off, so one taken up as they
## walk stays on.
var _let_go := false
## Asked to get off, not yet answered (msec, -1 not).
var _off_asked := -1
## How long the answer is waited for before asking again (ms).
const OFF_WAIT := 500


## `g` is the Main node (null in a unit test that gives only what it reads).
func _init(g = null) -> void:
	game = g


## The CARRY event's args: [askings, who carries the player, their name, whom the player carries].
func take(waiting: Array, by: int, by_name: String, whom: int) -> void:
	asks = waiting.filter(func(e: Variant) -> bool: return e is Array and e.size() == 2 and e[0] is int and e[1] is String)
	var who = game.character
	if by != 0 and who.carried_by == 0:
		_let_go = false
		_off_asked = -1
		if game.get("controls") != null:
			game.controls.stop_walk()
		if game.get("hud") != null:
			game.hud.toast(Lang.line("[s_carries_you]", [by_name]))
	who.carried_by = by
	who.carries = whom
	if game.get("hud") != null:
		game.hud.refresh_action()
	changed.emit()


## Whether the player carries another or is carried.
func busy() -> bool:
	return game != null and game.character != null and (game.character.carries != 0 or game.character.carried_by != 0)


func carried() -> bool:
	return game.character.carried_by != 0


## The word of the action button while `busy`.
func word() -> String:
	return "[get_off]" if carried() else "[put_down]"


## The figure of the one who carries the player, null when it is not here (yet).
func carrier():
	return game.others.figure_of(game.character.carried_by) if carried() else null


## A frame of being carried: `stick` pushed or `jump` gets off.
func ride(stick: Vector2, jump: bool) -> void:
	if stick == Vector2.ZERO:
		_let_go = true
	if jump or _let_go and stick != Vector2.ZERO:
		if _off_asked < 0 or Time.get_ticks_msec() - _off_asked > OFF_WAIT:
			_off_asked = Time.get_ticks_msec()
			put_down()


func ask(id: int) -> void:
	game.net.request(Protocol.CARRY_ASK, [id])


func answer(id: int, yes: bool) -> void:
	game.net.request(Protocol.CARRY_ANSWER, [id, yes])


## Puts down the one carried, or gets off.
func put_down() -> void:
	game.net.request(Protocol.CARRY_DOWN, [])
