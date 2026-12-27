extends "res://src/client/ui/kit/tap_card.gd"
## The card of one's own sack, opened by a tap on its mark on the screen (SackMarks; backlog 2р item 5): how far it
## lies and for how long, and two answers: walk there by itself (MarkerWalk, «Идти к мешку») or put the mark away; it
## is brought back in the sack's window on the big map (MapView). It closes by itself after SHOW_TIME seconds, or when
## the sack is taken.

const SackWay := preload("res://src/client/ui/map/sack_way.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")

## Seconds the card shows, and how often the way left is written again, ms.
const SHOW_TIME := 10.0
const LOOK_EVERY := 500

var way: SackWay
## The last day of the sack whose card it is (SackWay.ends): its index may change under the card.
var day := INF
var _looked_at := 0


## Opens the card of sack `i` over `screen_pos` (screen pixels).
func show_sack(i: int, screen_pos: Vector2) -> void:
	day = way.ends(i)
	_fill(i)
	_open(screen_pos, SHOW_TIME)


func _fill(i: int) -> void:
	_clear()
	_looked_at = Time.get_ticks_msec()
	card = AskCard.new(ItemIcons.picture("sack"), "[your_sack]", way.facts(i))
	add_child(card)
	card.answers("[hide_the_mark]", "[walk_to_the_sack]")
	card.answered.connect(_on_answer)


func _process(delta: float) -> void:
	super(delta)
	if not visible or Time.get_ticks_msec() - _looked_at < LOOK_EVERY:
		return
	_looked_at = Time.get_ticks_msec()
	var i := way.of_day(day)
	if i < 0:
		close()
	else:
		card.sub().text = way.facts(i)


func _on_answer(walk: bool) -> void:
	var i := way.of_day(day)
	if i >= 0:
		if walk:
			way.walk(i)
		else:
			way.put_off(i)
			game.hud.toast("[mark_back_on_the_map]")
	close()
