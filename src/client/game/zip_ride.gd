extends RefCounted
## The player's own part of the zip lines (Zips, docs/systems/crafting/zip-lines.md) as the server tells it (Protocol.ZIP): the
## post the end of their rope is tied to (`tied`, drawn from there to their hand by ZipRopes) and the line they ride (the
## character's `zip`). The ride is worked out here as the server works it out (ZipLine.step), so it runs smoothly between the
## server's words; the server says when it ends and where the player stands then. A jump or the action button lets go.

const Protocol := preload("res://src/shared/net/protocol.gd")
const ZipLine := preload("res://src/shared/game/placed/zip_line.gd")
const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")

## How long the answer to letting go is waited for before asking again (ms).
const OFF_WAIT := 500

var game
## The tip (ZipLine.tip) the player's rope is tied to: [Vector3i], [] for none.
var tied: Array = []
var _off_asked := -1
## The jump was held as the ride began: it lets go only once pressed anew.
var _jump_was := false


## `g` is the Main node.
func _init(g = null) -> void:
	game = g


## The ZIP event's args: [[tip] or [], [from, to, cells gone] or []] (Zips.view).
func take(end: Array, ride_now: Array) -> void:
	tied = end if end.size() == 1 and end[0] is Vector3i else []
	var who = game.character
	if ride_now.size() == 3 and ride_now[0] is Vector3i and ride_now[1] is Vector3i and ride_now[2] is float and ride_now[0] != ride_now[1]:
		if who.zip.is_empty():
			_off_asked = -1
			_jump_was = true
			if game.get("controls") != null:
				game.controls.stop_walk()
		who.zip = ZipLine.start(ride_now[0], ride_now[1])
		who.zip.d = ride_now[2]
	else:
		who.zip = {}
	if game.get("hud") != null:
		game.hud.refresh_action()


func riding() -> bool:
	var who = game.character if game != null else null
	return who != null and not who.zip.is_empty()


## Whether the player's rope is tied to a post, and to the one whose tip is `tip`.
func holds_end() -> bool:
	return not tied.is_empty()


func tied_at(tip: Vector3i) -> bool:
	return tied == [tip]


## A frame of the ride: the player hangs on the rope where it has them. `jump` lets go.
func ride(delta: float, jump: bool) -> void:
	var r: Dictionary = game.character.zip
	ZipLine.step(r, delta)
	var hands := ZipLine.hands(game.world, r)
	var way := Vector2(r.to.x - r.from.x, r.to.z - r.from.z)
	game.player.hang(ZipLine.feet(game.world, hands), hands, SpriteSheet.direction_of(way), delta)
	if game.props != null:
		game.props.rope_ridden(r.from, r.to, float(r.d) / maxf(ZipLine.length(r.from, r.to), 0.01))
	if jump and not _jump_was:
		let_go()
	_jump_was = jump


## Asks the server to let go of the rope.
func let_go() -> void:
	if _off_asked < 0 or Time.get_ticks_msec() - _off_asked > OFF_WAIT:
		_off_asked = Time.get_ticks_msec()
		game.net.request(Protocol.ZIP_OFF, [])
