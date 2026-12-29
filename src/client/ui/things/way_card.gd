extends "res://src/client/ui/kit/tap_card.gd"
## The card of a spot of the player's own that has a mark on the screen, opened by a tap on the mark (WayMarks): one's own
## sack (SackWay, backlog 2р item 5) or a point of the map kept on the screen (PointWay). It says how far the spot is and
## has two answers: walk there by itself (MarkerWalk) or put the mark away; it is brought back in the spot's window on
## the big map (MapView). It closes by itself after SHOW_TIME seconds, or when the spot is no more.

const WayTo := preload("res://src/client/ui/map/way_to.gd")

## Seconds the card shows, and how often the way left is written again, ms.
const SHOW_TIME := 10.0
const LOOK_EVERY := 500

var way: WayTo
## What the spot whose card it is is known by (WayTo.key): its index may change under the card.
var key: Variant
var _looked_at := 0


## Opens the card of spot `i` of `of` over `screen_pos` (screen pixels).
func show_way(of: WayTo, i: int, screen_pos: Vector2) -> void:
	way = of
	key = way.key(i)
	_fill(i)
	_open(screen_pos, SHOW_TIME)


func _fill(i: int) -> void:
	_clear()
	_looked_at = Time.get_ticks_msec()
	card = AskCard.new(way.picture(i), way.title(i), way.facts(i))
	# (A name the player gave is never read as a key.)
	card.head().auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(card)
	card.answers(way.hide_word, way.walk_word)
	card.answered.connect(_on_answer)


func _process(delta: float) -> void:
	super(delta)
	if not visible or Time.get_ticks_msec() - _looked_at < LOOK_EVERY:
		return
	_looked_at = Time.get_ticks_msec()
	var i := way.of_key(key)
	if i < 0:
		close()
	else:
		card.sub().text = way.facts(i)


func _on_answer(walk: bool) -> void:
	var i := way.of_key(key)
	if i >= 0:
		if walk:
			way.walk(i)
		else:
			way.put_off(i)
			game.hud.toast(way.hidden_word)
	close()
