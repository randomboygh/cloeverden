extends RefCounted
## Work in a group as the server tells it (Protocol.CREW, CREW_SWING; the rules are
## src/shared/game/hands/crews.gd): the works near the player may join ([[lead id, kind, at], …]
## nearest first), whom they help (0 nobody), how many times faster the job at their own
## station goes and how many help them. The action button turns green and says the work's
## word while the player helps, or there is a work near to join and the hand holds its tool
## (`offered`; the user's pick 2026-12-16, as music's «Вступить»); pressed, it asks the
## server to join or leave (`press`). The player's figure swings along with the one helped
## (`swing`).

const Protocol := preload("res://src/shared/net/protocol.gd")
const Crews := preload("res://src/shared/game/hands/crews.gd")

## What may be joined or the help changed (the button follows).
signal changed

var game
var near: Array = []
var helping := 0
var pace := 1.0
var helpers := 0


## `g` is the Main node (null in a unit test that gives only what it reads).
func _init(g = null) -> void:
	game = g


## Takes a CREW event's args (checked for their shape, see Protocol.CREW).
func take(args: Array) -> void:
	if args.size() != 4 or not args[0] is Array or not args[1] is int or not (args[2] is float or args[2] is int) \
			or not args[3] is int:
		return
	var list := []
	for e: Variant in args[0]:
		if e is Array and e.size() == 3 and e[0] is int and e[1] is String and e[1] in Crews.KINDS \
				and e[2] is Vector3 and e[2].is_finite():
			list.append(e)
	near = list
	helping = args[1]
	pace = clampf(float(args[2]), 1.0, Crews.PACE[-1])
	helpers = clampi(args[3], 0, Crews.PACE.size() - 1)
	if game != null and game.character != null:
		game.character.crew_pace = pace
	changed.emit()


## The work the button names: the one helped, else the nearest to join; [] for none.
func shown() -> Array:
	for e: Array in near:
		if e[0] == helping:
			return e
	if helping != 0:
		return []
	return near[0] if not near.is_empty() else []


## Whether the action button joins or leaves a work now (see the top): not in the build or the
## farming mode.
func offered() -> bool:
	if helping != 0:
		return true
	var e := shown()
	if e.is_empty() or game == null or game.build.on or game.farm.on:
		return false
	return Crews.fits(game.controls.tool_record(), e[1])


## The button's word for work `kind` (Crews.KINDS).
static func word(kind: String) -> String:
	match kind:
		"chop":
			return "[chop]"
		"dig":
			return "[dig]"
		"build":
			return "[build]"
	return "[crew_make]"


## The button was pressed: joins the work it shows, or leaves the one helped.
func press() -> void:
	var e := shown()
	var lead: int = helping if helping != 0 else (int(e[0]) if not e.is_empty() else 0)
	if lead != 0 and game != null:
		game.net.request(Protocol.CREW_JOIN, [lead])


## The figure swings along with the one helped (Protocol.CREW_SWING: [kind, seconds, at]).
func swing(args: Array) -> void:
	if args.size() != 3 or not args[0] is String or not args[1] is float or not args[2] is Vector3 \
			or not args[2].is_finite() or game == null or game.player == null:
		return
	var seconds := clampf(args[1], 0.05, 10.0)
	game.player.work(args[0], seconds, args[2])
	game.sound.work({"at": args[2], "time": seconds}, game.player.work_kind, game.controls.STRIKE)
