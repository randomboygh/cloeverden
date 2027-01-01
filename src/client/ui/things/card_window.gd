extends "res://src/client/ui/kit/window.gd"
## The window a tap on a table for cards or on a pack laid on a common table opens (CardGames, decision 403). Its pages by
## what goes on there: nobody plays and «Sit down» asks for the game, its rule, the chips of poker and the time a move has; the seats are being taken;
## the party goes on: the others with their cards' backs on top, the cloth with the deck, the trump and the pairs thrown and
## beaten (CardCloth), the player's own hand (CardHand) with the cards that may be played raised, and what is asked of them in words; it is
## over: who was left the fool, and the next one. Who does not play looks on. The rules are the shared ones (DurakRules) and
## the server asks them again (CARD_BEGIN, CARD_JOIN, CARD_ACT); a hand is known only to its own player, who asks the server
## for it (CARD_HAND) whenever the party says it changed (`drawn`). On a landscape screen the table stands left and the
## hand beside it. Cards and chips go from place to place before one's eyes (CardMoves). What of a party of poker looks its own way is PokerPage's. `game` is the Main node; it stands in Hud.sign_window.

const Items := preload("res://src/shared/content/items.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const BoardGames := preload("res://src/shared/game/placed/board_games.gd")
const CardGames := preload("res://src/shared/game/placed/card_games.gd")
const Party := preload("res://src/shared/game/people/card_party.gd")
const Durak := preload("res://src/shared/game/people/durak_rules.gd")
const Poker := preload("res://src/shared/game/people/poker_rules.gd")
const PokerPage := preload("res://src/client/ui/things/poker_page.gd")
const BoardPlay := preload("res://src/client/game/board_play.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const Face := preload("res://src/client/ui/things/card_face.gd")
const Cloth := preload("res://src/client/ui/things/card_cloth.gd")
const Hand := preload("res://src/client/ui/things/card_hand.gd")
const Flights := preload("res://src/client/ui/things/card_flights.gd")
const Moves := preload("res://src/client/ui/things/card_moves.gd")

const NAMES := {"durak": "[durak]", "poker": "[poker]"}
const RULES := {"throw": "[durak_throw]", "pass": "[durak_pass]", "free": "[poker_free]", "cup": "[poker_cup]"}
const TIMES := {30: "[card_30_seconds]", 60: "[card_60_seconds]", 0: "[card_no_clock]"}
## The order they are offered in.
const SECS := [60, 30, 0]
const CELL_TALL := 48
const STRIP := 30
## How many of the others stand in a row.
const IN_ROW := 3
const HURRY := 10.0
const HURRY_INK := Color("#ff8a6a")
## Seconds between two looks at the clock, at whether the table still stands and at whether the hand is the right one.
const LOOK := 0.25

## What was picked for the last new party, kept while the game runs.
static var _game := 0
static var _rule := {"durak": 0, "poker": 0}
static var _sum := 50
static var _stake := 0
static var _secs := 0

signal closed

var game
## What names the thing (Placed.key_at) and the cards' place on it (BoardGames).
var cell: Vector3i
var slot := 0
var cloth: Cloth
var hand: Hand
var moves: Moves
## The player's own cards, as the server told them last, and the number they went by.
var cards: Array = []
var _drawn := -1
var _asking_hand := false
## The card played and not answered yet, and the one picked to beat one of several or to hand the attack on with.
var _sent := Party.NONE
var _picked := Party.NONE
var _others: VBoxContainer
var _mine: Control
var _says: Label
var _foot: VBoxContainer
var _choices: ChoiceRows
var _poker: PokerPage
## Where the chips to sit down with are written.
var _sum_field: LineEdit
var _ask := TwoTap.new(4.0)
var _p: Dictionary = {}
var _made_for := ""
var _cells_for := ""
## The cell of each seat shown over the table.
var _cell_of := {}
## A new party is being set up over one that is over.
var _anew := false
var _since := 0.0
var _wide := false


func _init(g, e: Dictionary, at: int) -> void:
	game = g
	cell = Placed.key_of(e)
	slot = at


func _ready() -> void:
	var screen := size if size.x > 0.0 else get_viewport_rect().size
	_wide = Kit.double_fits(screen)
	build(Lang.t("[card_games]"), 6, Kit.window_width(screen, true))
	var look := Face.look_of(game.settings)
	_others = Kit.column(4)
	cloth = Cloth.new(look)
	cloth.touched.connect(_beat_on)
	hand = Hand.new(look)
	hand.touched.connect(play)
	_mine = _part(STRIP, _draw_mine)
	_says = UiStyle.label("", UiStyle.ACCENT)
	_says.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_says.custom_minimum_size.y = 24
	_foot = Kit.column(4)
	_poker = PokerPage.new(self)
	_foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _wide:
		var row := Kit.row(12)
		box.add_child(row)
		for list: Array in [[_others, cloth], [_mine, _says, hand, _foot]]:
			var col := Kit.column(6)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.size_flags_stretch_ratio = 1.0
			row.add_child(col)
			for c: Control in list:
				col.add_child(c)
		_says.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		for c: Control in [_others, cloth, _mine, _says, hand, _foot]:
			box.add_child(c)
	var flights := Flights.new(look)
	add_child(flights)
	flights.set_anchors_preset(Control.PRESET_FULL_RECT)
	flights.landed.connect(_on_landed)
	cloth.hides = flights.hides
	hand.hides = flights.hides
	moves = Moves.new(self, flights)
	refresh()
	game.placed.added.connect(_on_thing)
	game.placed.renewed.connect(_on_renewed)
	show_fitted()


func _part(tall: float, draw: Callable) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, tall)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(draw.bind(c))
	return c


## The thing played on, as it stands now; {} when it is gone, or no cards lie there any more.
func _thing() -> Dictionary:
	var e: Dictionary = game.placed.by_key(cell)
	return e if not e.is_empty() and Placed.is_card_place(e, slot) else {}


func _me() -> int:
	return game.link.my_id(0)


func _setting_up() -> bool:
	return _p.is_empty() or _anew and _p.stage == "over"


## The seat of the player in a party that goes on and that they have not left, else -1.
func _seat() -> int:
	var s := Party.seat_of(_p, _me())
	return s if s >= 0 and Party.going(_p) and not _p.gone[s] else -1


## The party and the window's parts anew.
func refresh() -> void:
	var e := _thing()
	if e.is_empty():
		close.call_deferred()
		return
	var p := BoardPlay.party_of(e, slot, _me())
	if p.get("n") != _p.get("n"):
		_picked = Party.NONE
	if not p.is_empty() and p.stage != "over":
		_anew = false
	var was := _p
	_p = p
	moves.became(was, p)
	if not Party.going(p):
		cards = []
		_drawn = -1
		_sent = Party.NONE
	_ask_hand()
	_show()


## A card came to its place.
func _on_landed() -> void:
	cloth.queue_redraw()
	hand.queue_redraw()
	for s: int in _cell_of:
		_cell_of[s].queue_redraw()
	if not moves.flights.busy():
		_says.text = _words()
		_mine.queue_redraw()


## The cell of seat `s` over the table, null for none.
func cell_of(s: int) -> Control:
	return _cell_of.get(s)


## Asks for the player's own cards where they are not those the party speaks of.
func _ask_hand() -> void:
	var s := _seat()
	if s < 0 or _asking_hand or _p.drawn[s] == _drawn:
		return
	_asking_hand = true
	game.net.request(Protocol.CARD_HAND, [cell, slot]).then(_got_hand)


func _got_hand(told: Variant) -> void:
	if not is_instance_valid(self) or is_queued_for_deletion():
		return
	_asking_hand = false
	if not told is Array or told.size() != 2 or not told[1] is Array or not told[1].all(func(c: Variant) -> bool: return c is int and c >= 0 and c < Party.CARDS):
		return
	_drawn = int(told[0])
	moves.hand_came(cards, told[1])
	cards = told[1]
	_sent = Party.NONE
	_show()


## The hand as it is shown: by suits, the trumps last, without what lies on the table already.
func _held() -> Array:
	if _p.get("game") == "poker":
		return cards.duplicate()
	var out := cards.filter(func(c: int) -> bool: return c != _sent and not _p.table.any(func(pair: Array) -> bool: return c in pair)) if Party.going(_p) else []
	var trump: int = Party.suit(_p.trump) if Party.going(_p) else 0
	out.sort_custom(func(a: int, b: int) -> bool:
		var x := posmod(Party.suit(a) - trump - 1, 4) * Party.RANKS + Party.rank(a)
		return x < posmod(Party.suit(b) - trump - 1, 4) * Party.RANKS + Party.rank(b))
	return out


## The cards of the hand that may be played now.
func playable() -> Array:
	var s := _seat()
	if s < 0 or _sent != Party.NONE or _p.game != "durak":
		return []
	var held := _held()
	if s != _p.def:
		return Durak.can_throw(_p, s, held)
	return held.filter(func(c: int) -> bool: return not Durak.can_beat(_p, s, c).is_empty() or Durak.can_pass(_p, s, c))


func _show() -> void:
	var on := Party.going(_p) and not _setting_up()
	if head_title != null:
		head_title.text = Lang.t("[card_games]" if _setting_up() else NAMES[_p.game])
	_cells()
	var durak: bool = on and _p.game == "durak"
	cloth.show_table(_p if on else moves.end_table, Durak.can_beat(_p, _seat(), _picked) if _picked != Party.NONE else (Durak.unbeaten(_p) if durak else []))
	hand.large = on and not durak
	_mine.visible = _seat() >= 0
	hand.visible = _seat() >= 0
	hand.show_cards(_held(), playable(), _picked, _seat() in Durak.waits(_p) if durak or not on else _seat() >= 0 and not _p.folded[_seat()])
	if not moves.tells_later() and not moves.tells_hand_later():
		_says.text = _words()
	_buttons()
	_mine.queue_redraw()


# --- The others -----------------------------------------------------------------------------------

## The seats shown over the table: the others from the player's left on, everyone for who looks on, all six while they are taken.
func _seats() -> Array:
	if _setting_up():
		return []
	if _p.stage == "seats":
		return range(Party.SEATS)
	var n: int = _p.who.size()
	var s := _seat()
	return range(1, n).map(func(i: int) -> int: return (s + i) % n) if s >= 0 else range(n)


func _cells() -> void:
	var list := _seats()
	var for_what := str([list, _p.get("stage"), _p.get("game")])
	if for_what != _cells_for:
		_cells_for = for_what
		Kit.clear(_others)
		_cell_of.clear()
		var in_row := list.size() if _wide else IN_ROW
		var row: HBoxContainer = null
		for i in list.size():
			# Four stand two and two.
			if i % (2 if list.size() == 4 and not _wide else in_row) == 0:
				row = Kit.row(4)
				_others.add_child(row)
			var c := _part(STRIP if _p.stage != "play" else (PokerPage.NARROW_TALL if _wide and _p.game == "poker" else CELL_TALL), _draw_cell.bind(list[i]))
			_cell_of[list[i]] = c
			row.add_child(c)
		_others.visible = not list.is_empty()
	for row in _others.get_children():
		for c in row.get_children():
			c.queue_redraw()


func _draw_cell(c: Control, s: int) -> void:
	if _p.is_empty() or _setting_up() or not Party.going(_p) and s >= _p.who.size() and _p.stage != "seats":
		return
	var taken: bool = s < _p.who.size()
	if _p.stage == "play" and _p.game == "poker":
		_poker.draw_cell(c, s)
		return
	var waited: bool = s in Durak.waits(_p)
	var out: bool = _p.stage == "play" and not Durak.plays(_p, s)
	c.draw_style_box(UiStyle.slot(waited or _p.stage == "over" and _p.fool == _p.who[s] and _p.fool != 0), Rect2(Vector2.ZERO, c.size))
	var ink := UiStyle.INK if taken and not out else UiStyle.MUTED
	if not Party.going(_p) or out:
		var name := _name(s) if taken else Lang.t("[card_seat_free]")
		_words_at(c, name, Vector2(8, floorf(c.size.y / 2.0) + (3 if not out else -5)), ink, c.size.x - 14)
		if out and UiStyle.text_width(state(_p, s)) <= c.size.x - 12:
			_words_at(c, state(_p, s), Vector2(8, 34), UiStyle.MUTED)
		return
	var many := str(int(_p.count[s]))
	var end := c.size.x - 8 - UiStyle.text_width(many)
	_words_at(c, _name(s), Vector2(8, 17), ink, end - 12)
	_words_at(c, many, Vector2(end, 17), UiStyle.ACCENT)
	# The backs of the cards held, closer the more there are; none in a narrow cell.
	var from := 8.0
	if c.size.x > 90.0:
		var n: int = _p.count[s]
		var step := minf(5.0, 32.0 / maxf(n - 1, 1.0))
		for i in n:
			Face.card(c, Party.NONE, Vector2(8 + floorf(i * step), 23), 0.5, Face.PLAIN, Color.WHITE, false)
		from += 13.0 + floorf((n - 1) * step) + 6.0
	_words_at(c, state(_p, s), Vector2(from, 36), UiStyle.ACCENT if waited else UiStyle.MUTED, c.size.x - from - 4)


## What seat `s` does now, in a word.
static func state(p: Dictionary, s: int) -> String:
	if p.gone[s]:
		return Lang.t("[card_has_left]")
	if not Durak.plays(p, s):
		return Lang.t("[durak_is_out]")
	if s == p.def:
		return Lang.t("[durak_takes]" if p.taking else "[durak_beats]")
	if p.table.is_empty():
		return Lang.t("[durak_leads]") if s == p.att else ""
	if s in Durak.waits(p):
		return Lang.t("[durak_more]")
	if p.said[s] or p.count[s] == 0:
		return Lang.t("[card_passes]")
	return Lang.t("[durak_leads]") if s == p.att else ""


func _name(s: int) -> String:
	return Party.name_of(_p, s)


func _words_at(c: Control, t: String, at: Vector2, ink: Color, most := -1.0) -> void:
	c.draw_string(UiStyle.font(), at.round(), t, HORIZONTAL_ALIGNMENT_LEFT, most, UiStyle.FONT_SIZE, ink)


## The player's own strip: the name, what they do, the time those waited for have left.
func _draw_mine(c: Control) -> void:
	var s := _seat()
	if s < 0:
		return
	var waited: bool = s in CardGames.rules(_p).waits(_p)
	c.draw_style_box(UiStyle.slot(waited), Rect2(Vector2.ZERO, c.size))
	var end := c.size.x - 9.0
	var left := CardGames.left(_p, game.instruments.server_now(), _p.run)
	if left >= 0.0:
		var t := "%d:%02d" % [int(ceilf(left)) / 60, int(ceilf(left)) % 60]
		end -= UiStyle.text_width(t)
		_words_at(c, t, Vector2(end, 19), HURRY_INK if waited and left < HURRY else (UiStyle.ACCENT if waited else UiStyle.INK))
		end -= 12.0
	if _p.game == "poker":
		_poker.draw_mine(c, s, end)
		return
	var does := state(_p, s)
	end -= UiStyle.text_width(does)
	_words_at(c, does, Vector2(end, 19), UiStyle.MUTED)
	_words_at(c, _name(s), Vector2(9, 19), UiStyle.INK, end - 16)


# --- Words and buttons ----------------------------------------------------------------------------

func _words() -> String:
	if _setting_up():
		if Party.GAMES[_game] == "durak":
			return Lang.t("[card_how_many]")
		return _of_branches() if _rule.poker == 0 else Lang.f("[poker_cup_costs]", [CardGames.STAKES[_stake], _branches()])
	if _p.stage == "seats" and _p.game == "poker" and Party.seat_of(_p, _me()) < 0 and _p.who.size() < Party.SEATS:
		return Lang.f("[poker_cup_costs]", [_p.stake, _branches()]) if _p.rule == "cup" else _of_branches()
	if _p.stage == "seats":
		if Party.seat_of(_p, _me()) < 0:
			return Lang.t("[card_seats_free]" if _p.who.size() < Party.SEATS else "[card_seats_taken]")
		return Lang.t("[card_waiting]" if _p.who.size() < Party.LEAST else "[card_may_start]")
	if _p.stage == "over":
		return ended(_p)
	if _p.game == "poker":
		return _poker.words() if _seat() >= 0 or not _may_join() else _of_branches()
	var s := _seat()
	var waited := Durak.waits(_p)
	if s in waited:
		if _p.table.is_empty():
			return Lang.t("[durak_your_lead]")
		if s == _p.def:
			var to := _picked if _picked != Party.NONE else -1
			if to >= 0:
				var pass_it := Durak.can_pass(_p, s, to)
				return Lang.t("[durak_pass_it]" if Durak.can_beat(_p, s, to).is_empty() else ("[durak_beat_or_pass]" if pass_it else "[durak_beat_which]"))
			return Lang.t("[durak_beat_or_take]")
		return Lang.t("[durak_throw_after]" if _p.taking else "[durak_throw_or_done]")
	if waited.is_empty():
		return ""
	if waited.size() > 1:
		return Lang.t("[durak_others_throw]")
	return Lang.f("[durak_waits_for]", [_name(waited[0])])


## How party `p` ended, in words.
static func ended(p: Dictionary) -> String:
	if p.end == "draw":
		return Lang.t("[durak_nobody_lost]")
	var s := Party.seat_of(p, p.fool)
	if p.end == "cup" and s >= 0:
		return Lang.f("[poker_cup_won]", [Party.name_of(p, s), int(p.won[s])])
	if s < 0:
		return Lang.t("[board_end_closed]")
	return Lang.f("[card_left_the_party]" if p.end == "left" else "[durak_fool]", [Party.name_of(p, s)])


## The buttons under it all, made anew only when they are to be others.
func _buttons() -> void:
	var on: bool = _on_table() and game.land.may_build_on(cell)
	var setting := _setting_up()
	var s := _seat()
	var sits := Party.seat_of(_p, _me()) >= 0
	var stale := not setting and CardGames.may_close(_p, game.clock.now())
	var poker: bool = not setting and _p.game == "poker"
	var waited: bool = s >= 0 and not poker and s in Durak.waits(_p)
	var may_pass: bool = _picked != Party.NONE and Durak.can_pass(_p, s, _picked)
	var for_what := str([setting, _p.get("stage"), s >= 0, sits, stale, on, _p.who.size() if not setting else 0, waited, waited and s == _p.def, waited and _p.table.is_empty(), waited and _p.taking, may_pass,
		[_game, _rule.values()] if setting else [], _may_join(), _may_call_bots()])
	if for_what == _made_for:
		_poker.refresh()
		return
	_made_for = for_what
	_ask.disarm()
	Kit.clear(_foot)
	_sum_field = null
	var row := Kit.row(4)
	if setting:
		_rows_of_choices()
		if on:
			row.add_child(_button("[card_take_deck]", _take_off))
		row.add_child(_button("[card_sit_down]", _begin, true))
	elif _p.stage == "over":
		row.add_child(_button("[board_new_game]", _new_game, not sits))
		if sits:
			row.add_child(_button("[card_again]", _act.bind("again"), true))
	elif _p.stage == "seats":
		if stale and not sits:
			row.add_child(_button("[board_close]", _act.bind("close")))
		if sits:
			row.add_child(_button("[card_stand_up]", _act.bind("leave")))
			if _may_call_bots() and _p.who.size() < Party.SEATS:
				row.add_child(_button("[card_call_bot]", _call_bot))
			var start := _button("[card_start]", _act.bind("start"), true)
			start.disabled = _p.who.size() < Party.LEAST
			row.add_child(start)
		elif _may_join():
			if poker and _p.rule == "free":
				_row_of_sum()
			row.add_child(_button("[card_sit_down]", _join, true))
	elif poker:
		if stale:
			row.add_child(_asking("[board_close]", "close"))
		if s >= 0:
			_poker.rows(_foot)
		elif _may_join():
			_row_of_sum()
			row.add_child(_button("[card_sit_down]", _join, true))
	else:
		if stale:
			row.add_child(_asking("[board_close]", "close"))
		if s >= 0:
			row.add_child(_asking("[card_leave]", "leave"))
		if waited and s == _p.def:
			row.add_child(_button("[durak_take]", _act.bind("take"), not may_pass))
			if may_pass:
				row.add_child(_button("[durak_pass_on]", func() -> void: _act("pass", _picked), true))
		elif waited and not _p.table.is_empty():
			row.add_child(_button("[card_pass]" if _p.taking else "[durak_done]", _act.bind("done"), true))
	if row.get_child_count() > 0:
		_foot.add_child(row)
	else:
		row.free()
	_poker.refresh()
	if is_inside_tree() and panel != null and panel.is_inside_tree():
		fit.call_deferred()


func _button(text: String, action: Callable, main := false) -> Button:
	var b := Kit.accent_button(text, action) if main else Kit.button(text, action)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


## A button that says `what` to the server at the second tap.
func _asking(text: String, what: String) -> Button:
	var b := _button(text, Callable())
	return _ask.guard(b, _act.bind(what))


## By which rule, with how long for a move.
func _rows_of_choices() -> void:
	var room := (_foot.size.x if _wide and _foot.size.x > 0.0 else 332.0)
	var value := 150.0
	_choices = ChoiceRows.new(room - value - 2 * Kit.BUTTON_H - 6, value, Kit.BUTTON_H)
	var of: String = Party.GAMES[_game]
	_choices.add(_foot, "[board_which_game]", Party.GAMES.map(func(g: String) -> String: return NAMES[g]), func() -> int: return _game,
		func(i: int) -> void: _game = i)
	_choices.add(_foot, "[card_rules]", Party.RULES[of].map(func(r: String) -> String: return RULES[r]), func() -> int: return _rule[of],
		func(i: int) -> void: _rule[of] = i)
	if of == "poker" and _rule.poker == 0:
		_row_of_sum()
	elif of == "poker":
		_choices.add(_foot, "[poker_each_has]", CardGames.STAKES.map(func(n: int) -> String: return Lang.f("[poker_branches]", [n])),
			func() -> int: return _stake, func(i: int) -> void: _stake = i)
	_choices.add(_foot, "[card_time]", SECS.map(func(s: int) -> String: return TIMES[s]), func() -> int: return _secs,
		func(i: int) -> void: _secs = i)
	# After the step is done: other rows may come.
	_choices.stepped.connect(func(_i: int) -> void: _show.call_deferred())
	_choices.refresh()


## How many chips to sit down with: any number, written or stepped by tens.
func _row_of_sum() -> void:
	var row := Kit.row(2)
	_foot.add_child(row)
	var l := UiStyle.label("[poker_chips]", UiStyle.INK)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(Kit.icon_button("prev", "[poker_less]", _step_sum.bind(-1), Kit.BUTTON_H))
	_sum_field = Kit.field("", 150, 5, Kit.BUTTON_H)
	_sum_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sum_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_sum_field.text = str(sum_now())
	_sum_field.text_changed.connect(func(t: String) -> void: _sum = maxi(t.to_int(), 0))
	_sum_field.focus_exited.connect(func() -> void: _sum_field.text = str(sum_now()))
	row.add_child(_sum_field)
	row.add_child(Kit.icon_button("next", "[poker_more]", _step_sum.bind(1), Kit.BUTTON_H))


## The chips to sit down with, no more than the bag has branches.
func sum_now() -> int:
	return clampi(mini(_sum, _branches()), CardGames.LEAST_SUM, CardGames.MOST_SUM)


func _step_sum(way: int) -> void:
	var now := sum_now()
	_sum = (now / 10 + 1) * 10 if way > 0 else ceili(now / 10.0 - 1.0) * 10
	_sum = sum_now()
	_sum_field.text = str(_sum)


func _branches() -> int:
	return game.character.count(CardGames.chip())


func _of_branches() -> String:
	return Lang.f("[poker_of_branches]", [_branches()])


## Whether there is a seat for the player here now.
func _may_join() -> bool:
	return not _setting_up() and Party.seat_of(_p, _me()) < 0 and _p.who.size() < Party.SEATS \
		and (_p.stage == "seats" or _p.stage == "play" and _p.game == "poker" and _p.rule == "free")


## Whether bots may be called to the table: the switch of «Testing» is on, and the player may cheat here.
func _may_call_bots() -> bool:
	return game.settings != null and game.settings.card_bots and game.settings.may_cheat()


func _call_bot() -> void:
	game.net.request(Protocol.CARD_BOT, [cell, slot])


## Whether the pack lies on a common table (else it is the table).
func _on_table() -> bool:
	return not Items.get_item(_thing().get("item", "")).get("card_game", false)


# --- What is asked --------------------------------------------------------------------------------

func _begin() -> void:
	var of: String = Party.GAMES[_game]
	var rule: String = Party.RULES[of][_rule[of]]
	game.net.request(Protocol.CARD_BEGIN, [cell, slot, of, rule, SECS[_secs], 0 if of == "durak" else (sum_now() if rule == "free" else CardGames.STAKES[_stake])])


func _join() -> void:
	game.net.request(Protocol.CARD_JOIN, [cell, slot, sum_now() if _p.game == "poker" else 0])


func _new_game() -> void:
	_anew = true
	_show()


func _act(what: String, card := Party.NONE, on := Party.NONE) -> void:
	if card != Party.NONE:
		moves.play(card, on)
		_sent = card
		_picked = Party.NONE
		_show()
	game.net.request(Protocol.CARD_ACT, [cell, slot, int(_p.get("n", 0)), what, card, on]).then(_done.bind(card))


## Says `what` at poker, a raise to `amount`.
func say(what: String, amount := -1) -> void:
	game.net.request(Protocol.CARD_ACT, [cell, slot, int(_p.get("n", 0)), what, amount, -1])


## The server's answer: a card it refused goes back into the hand.
func _done(ok: Variant, card: int) -> void:
	if not is_instance_valid(self) or is_queued_for_deletion():
		return
	if not (ok is bool and ok) and card != Party.NONE and _sent == card:
		_sent = Party.NONE
		moves.refused(card)
		_show()


## The player touched card `card` of their hand: it is played where there is one way to, else picked.
func play(card: int) -> void:
	if not card in playable():
		_picked = Party.NONE
		_show()
		return
	var s := _seat()
	if s != _p.def:
		_act("throw", card)
		return
	var on := Durak.can_beat(_p, s, card)
	if on.size() == 1 and not Durak.can_pass(_p, s, card):
		_act("beat", card, on[0])
		return
	_picked = card if _picked != card else Party.NONE
	_show()


## The player touched card `on` of the table: the picked one beats it, or the only one that can.
func _beat_on(on: int) -> void:
	var s := _seat()
	if s < 0 or s != _p.def:
		return
	var with := [_picked] if _picked != Party.NONE else playable()
	with = with.filter(func(c: int) -> bool: return on in Durak.can_beat(_p, s, c))
	if with.size() == 1:
		_act("beat", with[0], on)


## The pack off its table and into the bag.
func _take_off() -> void:
	var e := _thing()
	if not e.is_empty():
		game.net.request(Protocol.TOP_TAP, [cell, Vector3i((Placed.top_point(e, slot) / Placed.CELL).floor())])


func _process(delta: float) -> void:
	if moves.end_passed(delta):
		_show()
	_since += delta
	if _since < LOOK:
		return
	_since = 0.0
	if _thing().is_empty():
		close()
		return
	_ask_hand()
	if Party.going(_p) and _p.secs > 0:
		_mine.queue_redraw()


func _on_thing(e: Dictionary) -> void:
	if Placed.key_of(e) == cell:
		refresh()


func _on_renewed(e: Dictionary, _whose: bool) -> void:
	_on_thing(e)


## Whether a field of the window has the keys (Hud.typing).
func typing() -> bool:
	return _sum_field != null and is_instance_valid(_sum_field) and _sum_field.has_focus()


func close() -> void:
	if is_queued_for_deletion():
		return
	for link: Array in [[game.placed.added, _on_thing], [game.placed.renewed, _on_renewed]]:
		if link[0].is_connected(link[1]):
			link[0].disconnect(link[1])
	closed.emit()
	queue_free()


func back() -> void:
	close()
