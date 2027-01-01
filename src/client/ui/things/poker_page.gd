extends RefCounted
## What the cards' window (CardWindow) shows of a party of poker: the others with their chips and bets, the player's strip, what is
## said, and the buttons: the bet to raise to with its quick sizes, giving up, raising, checking or calling. The rows stay where
## they are off one's turn, pale, so that a tap never meets another button. The rules are PokerRules; `w` is the window.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Party := preload("res://src/shared/game/people/card_party.gd")
const Poker := preload("res://src/shared/game/people/poker_rules.gd")
const Face := preload("res://src/client/ui/things/card_face.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")

const KINDS := ["[poker_high]", "[poker_pair]", "[poker_two_pairs]", "[poker_three]", "[poker_straight]", "[poker_flush]", "[poker_full_house]",
	"[poker_four]", "[poker_straight_flush]"]

## A cell on a landscape screen: narrow, so the cards laid open stand under the name.
const NARROW_TALL := 62

var w
## The bet to raise to, 0 for the least one.
var _raise := 0
var _raise_row: Control
var _raise_buttons: Array[Button] = []
var _acts: Array[Button] = []


func _init(window) -> void:
	w = window


# --- The seats ------------------------------------------------------------------------------------

## What seat `s` does now, in a word.
static func state(p: Dictionary, s: int) -> String:
	if p.gone[s]:
		return Lang.t("[card_has_left]")
	if not p.dealt[s]:
		return Lang.t("[poker_is_out]" if p.rule == "cup" and p.chips[s] == 0 else "[poker_next_hand]")
	if p.folded[s]:
		return Lang.t("[card_passes]")
	if p.chips[s] == 0 and p.street < Poker.SHOWN:
		return Lang.t("[poker_all_in]")
	return ""


## Whether the seat is out of this hand.
static func is_out(p: Dictionary, s: int) -> bool:
	return p.gone[s] or not p.dealt[s] or p.folded[s]


## What seat `s` got of the bank, once the cards that decide it have come (CardMoves.tells_later).
func _won(p: Dictionary, s: int) -> int:
	return p.won[s] if p.street == Poker.SHOWN and not w.moves.tells_later() else 0


## The chips seat `s` has, without the bank it is not seen to get yet.
func _has(p: Dictionary, s: int) -> int:
	return int(p.chips[s]) - (int(p.won[s]) if w.moves.tells_later() else 0)


## Where card `i` of a hand laid open lies in cell `c`.
func shown_at(c: Control, i: int) -> Vector2:
	return Vector2(8 + i * 25, 24) if c.size.x < 90.0 else Vector2(c.size.x - 46 + i * 15, 7)


func draw_cell(c: Control, s: int) -> void:
	var p: Dictionary = w._p
	var waited: bool = s == p.turn
	var won := _won(p, s)
	var out := is_out(p, s)
	c.draw_style_box(UiStyle.slot(waited or won > 0), Rect2(Vector2.ZERO, c.size))
	var ink := UiStyle.MUTED if out else UiStyle.INK
	var end := c.size.x - 8.0
	var shown: Array = p.shown[s]
	var narrow := c.size.x < 90.0
	if shown.size() == 2 and narrow:
		w._words_at(c, w._name(s), Vector2(8, 17), ink, end - 8)
		for i in 2:
			if not w.moves.flights.hides(shown[i]):
				Face.card(c, shown[i], shown_at(c, i), 1.0, w.hand.look, Color.WHITE, false)
		return
	if shown.size() == 2:
		for i in 2:
			if not w.moves.flights.hides(shown[i]):
				Face.card(c, shown[i], shown_at(c, i), 1.0, w.hand.look, Color.WHITE, false)
		end -= 42.0
	elif not out and not narrow:
		for i in 2:
			Face.card(c, Party.NONE, Vector2(c.size.x - 33 + i * 12, 24), 0.5, Face.PLAIN, Color.WHITE, false)
	if s == p.dealer and shown.is_empty():
		dealer(c, Vector2(end - 13, 6))
		end -= 17.0
	w._words_at(c, w._name(s), Vector2(8, 17), ink, maxf(end - 8, 10.0))
	var has := str(_has(p, s))
	var from := 23.0
	# Who bet all they had says so in the place of the chips.
	var all_in: bool = p.chips[s] == 0 and not out and p.street < Poker.SHOWN
	if all_in and UiStyle.text_width(Lang.t("[poker_all_in]")) <= c.size.x - 8 - (6.0 if narrow else 36.0):
		has = Lang.t("[poker_all_in]")
		from = 8.0
	else:
		Face.chip(c, 1, Vector2(7, 24))
	var more := "+%d" % (won if won > 0 else int(p.bet[s])) if won > 0 or p.bet[s] > 0 else ""
	# Beside the cards there is no room for both: what was won is told, else what one has.
	var room := c.size.x - (48.0 if shown.size() == 2 else 36.0) - from
	if more != "" and not narrow and UiStyle.text_width(has) + 6.0 + UiStyle.text_width(more) > room:
		if won > 0:
			has = ""
			from -= 6.0
		else:
			more = ""
	w._words_at(c, has, Vector2(from, 33), ink)
	from += UiStyle.text_width(has) + 6.0
	if more != "":
		if narrow:
			w._words_at(c, more, Vector2(23, 44), UiStyle.ACCENT)
		else:
			w._words_at(c, more, Vector2(from, 33), UiStyle.ACCENT)
	elif not narrow and shown.is_empty():
		var said := state(p, s) if out else ""
		if UiStyle.text_width(said) <= c.size.x - from - 6:
			w._words_at(c, said, Vector2(from, 33), UiStyle.MUTED)


## The mark of who deals.
static func dealer(c: CanvasItem, at: Vector2) -> void:
	c.draw_rect(Rect2(at + Vector2(2, 0), Vector2(10, 14)), UiStyle.INK)
	c.draw_rect(Rect2(at + Vector2(0, 2), Vector2(14, 10)), UiStyle.INK)
	var letter := Lang.t("[poker_dealer]").left(1)
	c.draw_string(UiStyle.font(), at + Vector2(roundf(7 - UiStyle.text_width(letter) / 2.0), 11), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.DARK_INK)


## The player's strip left of its clock, whose words begin at `end`.
func draw_mine(c: Control, s: int, end: float) -> void:
	var p: Dictionary = w._p
	var won := _won(p, s)
	var more := "+%d" % (won if won > 0 else int(p.bet[s])) if won > 0 or p.bet[s] > 0 else state(p, s)
	end -= UiStyle.text_width(more)
	w._words_at(c, more, Vector2(end, 19), UiStyle.ACCENT if more.begins_with("+") else UiStyle.MUTED)
	end -= 10.0 if more != "" else 0.0
	var chips := str(_has(p, s))
	end -= UiStyle.text_width(chips)
	w._words_at(c, chips, Vector2(end, 19), UiStyle.INK)
	end -= 16.0
	Face.chip(c, 1, Vector2(end, 10))
	if s == p.dealer:
		end -= 18.0
		dealer(c, Vector2(end, 8))
	w._words_at(c, w._name(s), Vector2(9, 19), UiStyle.INK, end - 14)


# --- Words ----------------------------------------------------------------------------------------

func words() -> String:
	var p: Dictionary = w._p
	if p.street == Poker.SHOWN:
		return ended(p, w._name)
	var s: int = w._seat()
	if s >= 0 and not p.dealt[s] and p.rule == "free":
		return Lang.t("[poker_you_next_hand]")
	var mine := ""
	if s >= 0 and p.dealt[s] and not p.folded[s] and w.cards.size() == 2:
		mine = Lang.t(KINDS[Poker.kind(Poker.value(w.cards + p.board))])
	if p.turn < 0:
		return Lang.t("[poker_no_more_bets]")
	if p.turn == s:
		return Lang.f("[poker_your_turn]", [mine]) if mine != "" else Lang.t("[board_your_move]")
	var says := Lang.f("[durak_waits_for]", [w._name(p.turn)])
	return Lang.f("[poker_you_have]", [says, mine]) if mine != "" else says


## Who took the bank of the hand that is over; `name_of` a seat's name.
static func ended(p: Dictionary, name_of: Callable) -> String:
	var winners := range(p.who.size()).filter(func(s: int) -> bool: return p.won[s] > 0)
	if winners.is_empty():
		return ""
	winners.sort_custom(func(a: int, b: int) -> bool: return p.won[a] > p.won[b])
	var best: int = winners[0]
	if winners.size() > 1:
		return Lang.f("[poker_bank_shared]", [", ".join(winners.map(name_of))])
	if p.shown[best].size() == 2:
		return Lang.f("[poker_bank_with]", [name_of.call(best), int(p.won[best]), Lang.t(KINDS[Poker.kind(Poker.value(p.shown[best] + p.board))])])
	return Lang.f("[poker_bank]", [name_of.call(best), int(p.won[best])])


# --- Buttons --------------------------------------------------------------------------------------

## The rows of a hand into `foot`, made once while the player sits there.
func rows(foot: Control) -> void:
	_raise_buttons.clear()
	_acts.clear()
	var row := Kit.row(4)
	foot.add_child(row)
	var less := Kit.icon_button("prev", "[poker_less]", _step.bind(-1), Kit.BUTTON_H)
	_raise_row = w._part(Kit.BUTTON_H, _draw_raise)
	var more := Kit.icon_button("next", "[poker_more]", _step.bind(1), Kit.BUTTON_H)
	for c: Control in [less, _raise_row, more]:
		row.add_child(c)
	var quick := Kit.row(4)
	foot.add_child(quick)
	quick.add_child(w._asking("[card_stand_up]", "leave"))
	var half: Button = w._button("[poker_half_bank]", _set_raise.bind(0.5))
	var whole: Button = w._button("[poker_whole_bank]", _set_raise.bind(1.0))
	var all: Button = w._button("[poker_all]", _set_raise.bind(INF))
	for b: Button in [half, whole, all]:
		quick.add_child(b)
	_raise_buttons.assign([less, more, half, whole, all])
	var acts := Kit.row(4)
	foot.add_child(acts)
	_acts.assign([w._button("[card_pass]", w._act.bind("fold")), w._button("[poker_raise]", _do_raise), w._button("[poker_check]", _stay, true)])
	for b in _acts:
		acts.add_child(b)


## What the buttons say and which of them work now.
func refresh() -> void:
	if _acts.is_empty() or not is_instance_valid(_acts[0]):
		return
	var p: Dictionary = w._p
	var s: int = w._seat()
	var on: bool = s >= 0 and p.turn == s
	var room := Poker.raise_to(p, s) if on else [0, 0]
	for b in _raise_buttons:
		b.disabled = room[1] == 0
	if not on:
		_raise = 0
	_acts[0].disabled = not on
	_acts[1].disabled = room[1] == 0
	_acts[2].disabled = not on
	var due := Poker.to_call(p, s) if s >= 0 else 0
	_acts[2].text = Lang.f("[poker_call]", [due]) if on and due > 0 else "[poker_check]"
	_raise_row.queue_redraw()


## The bet the arrows stand at, within what is allowed.
func raise_now() -> int:
	var s: int = w._seat()
	if s < 0 or w._p.turn != s:
		return 0
	var room := Poker.raise_to(w._p, s)
	return clampi(_raise, room[0], room[1])


func _draw_raise(c: Control) -> void:
	c.draw_style_box(ChoiceRows.value_shade(), Rect2(Vector2.ZERO, c.size))
	var n := raise_now()
	var says := Lang.f("[poker_raise_to]", [n]) if n > 0 else Lang.t("[poker_raise]")
	c.draw_string(UiStyle.font(), Vector2(0, 19), says, HORIZONTAL_ALIGNMENT_CENTER, c.size.x, UiStyle.FONT_SIZE, UiStyle.INK if n > 0 else UiStyle.MUTED)


func _step(way: int) -> void:
	_raise = raise_now() + way * int(w._p.big)
	_raise = raise_now()
	_raise_row.queue_redraw()


## A raise by `share` of the bank as it is after calling; INF all the chips.
func _set_raise(share: float) -> void:
	var p: Dictionary = w._p
	var s: int = w._seat()
	if s < 0:
		return
	_raise = Party.CHIPS if is_inf(share) else Poker.top_bet(p) + int((Poker.bank(p) + Poker.to_call(p, s)) * share)
	_raise = raise_now()
	_raise_row.queue_redraw()


func _do_raise() -> void:
	w.say("raise", raise_now())


## Checks, or calls where there is something to call.
func _stay() -> void:
	var s: int = w._seat()
	if s >= 0:
		w.say("call" if Poker.to_call(w._p, s) > 0 else "check")
