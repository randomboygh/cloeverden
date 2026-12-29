extends RefCounted
## Tells the server whether the player looks at the game (Presence), so the others near
## see it over the figure: the game in the background (Away), a line being written
## (Hud.typing), a system window over the world (Hud.system_menu_open: the pause menu, the
## settings, the book, the map, the editor; the bag, crafting and a chest are not), left
## alone Presence.IDLE_AFTER seconds (CameraRig.idle). Told only when it changes, at most
## every SPARE seconds but at once for the background, whose frames may stop right after
## (a hidden page). Every frame, the game paused or not (Main._build_while_paused).
## `game` is the Main node.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Presence := preload("res://src/shared/game/player/presence.gd")

## The least seconds between two tellings, and between two looks for a system window.
const SPARE := 0.5
const LOOK_EVERY := 0.25
## Seconds after which a state other than looking is told again.
const AGAIN := 30.0

var game
## What the server was last told, and when (Time.get_ticks_msec).
var told := ""
var _told_at := -100000
var _menu := false
var _looked_at := -100000


func _init(g) -> void:
	game = g


## Looks at the player once more and tells the server what changed (`now`: at once).
func step(now: bool = false) -> void:
	if game.net == null or not game.ready_to_play or game.hud == null or game.view == null:
		return
	var ms := Time.get_ticks_msec()
	if ms - _looked_at >= LOOK_EVERY * 1000.0 or now:
		_looked_at = ms
		_menu = game.hud.system_menu_open()
	var why := ""
	var ago := 0.0
	if game.away != null and game.away.away:
		why = "hidden"
	elif game.hud.typing():
		why = "typing"
	elif _menu:
		why = "menu"
	elif game.view.idle >= Presence.IDLE_AFTER:
		why = "idle"
		ago = game.view.idle
	# Told again now and then: a connection lost and made again leaves the server's "" (Presence.back).
	var again := why != "" and ms - _told_at >= AGAIN * 1000.0
	if (why == told and not again) or (not now and why != "hidden" and ms - _told_at < SPARE * 1000.0):
		return
	told = why
	_told_at = ms
	game.net.request(Protocol.PRESENCE, [why, ago])
	if now:
		# A hidden page draws no more frames: sent before it stops.
		game.link.flush()
