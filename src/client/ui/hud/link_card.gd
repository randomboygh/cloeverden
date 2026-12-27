extends "res://src/client/ui/kit/tap_card.gd"
## The card of the connection to the server, opened by a tap on the clock while it has the mark (LinkMark): how it stands in
## words, the ping, and what a slow one means. The numbers go on while it shows; it closes by itself, by a second tap on the
## clock, or as a window opens.

const LinkMark := preload("res://src/client/ui/hud/link_mark.gd")

const SHOW_TIME := 8.0
const LOOK_EVERY := 500
const HEADS := ["[link_measuring]", "[link_good]", "[link_slow]", "[link_bad]", "[link_lost]"]
const ABOUT := ["", "[link_good_about]", "[link_slow_about]", "[link_bad_about]", "[link_lost_about]"]

var _looked_at := 0
var _mark: LinkMark


## Opens over `screen_pos` (screen pixels), or closes when it shows.
func toggle(screen_pos: Vector2) -> void:
	if visible:
		close()
		return
	var t := LinkMark.told(game)
	if t.is_empty():
		return
	_clear()
	card = AskCard.new("server", " ", " ")
	_mark = LinkMark.new()
	card.head().get_parent().add_child(_mark)
	add_child(card)
	_show(t)
	_open(screen_pos, SHOW_TIME)


func _show(t: Dictionary) -> void:
	_looked_at = Time.get_ticks_msec()
	_mark.show_link(t)
	card.head().text = HEADS[t.state]
	card.sub().text = words(t)


## The line under the head: the ping (or how long the server is silent), and what it means for the game.
static func words(t: Dictionary) -> String:
	if t.state == LinkMark.LOST:
		return Lang.f("%s\n%s", [Lang.f("[link_silent]", [int(t.quiet)]), ABOUT[t.state]])
	if t.state == LinkMark.UNKNOWN:
		return "[load_measuring]"
	return Lang.f("%s\n%s", [Lang.f("[link_ping]", [t.ms]), ABOUT[t.state]])


func _process(delta: float) -> void:
	super(delta)
	if not visible or Time.get_ticks_msec() - _looked_at < LOOK_EVERY:
		return
	var t := LinkMark.told(game)
	if t.is_empty():
		close()
	else:
		_show(t)
