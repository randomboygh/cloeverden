extends "res://src/client/ui/kit/window.gd"
## The window a tap on a board for draughts and chess opens (BoardGames, decision 403): the game table, or a board lying on a
## common table. Its pages by what stands on the board: none or one that is over, and «New game» was asked for: which game,
## against whom (a player who comes, or one of three bots where «Testing» lets them be called), with what clock and which side, and sitting down; one waiting: the empty seat taken by whoever comes; one that
## goes on or is over: the line of its moves on top (MovesLine; a tap on one, or its arrows, shows the board as it was then), the players'
## strips over and under the board (what each has taken, their clock), what happens now in words, giving up, offering a
## draw and answering one. Who does not play looks on. A party nobody moved in for BoardGames.STALE days anybody may close;
## who may build there takes a board off its table here. Every ask goes to the server, which knows the rules (BOARD_BEGIN,
## BOARD_JOIN, BOARD_MOVE, BOARD_SAY); the window follows its copy of the thing as it comes anew. On a landscape screen
## the board stands left and the rest beside it. `game` is the Main node; it stands in Hud.sign_window.

const Items := preload("res://src/shared/content/items.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const BoardGames := preload("res://src/shared/game/placed/board_games.gd")
const Party := preload("res://src/shared/game/people/board_party.gd")
const Chess := preload("res://src/shared/game/people/chess_rules.gd")
const BoardPlay := preload("res://src/client/game/board_play.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const Look := preload("res://src/client/ui/things/board_look.gd")
const MovesLine := preload("res://src/client/ui/things/moves_line.gd")

const GAMES := {"chess": "[board_chess]", "russian": "[board_russian]", "english": "[board_english]"}
const CLOCKS := {0: "[board_no_clock]", 5: "[board_5_minutes]", 10: "[board_10_minutes]", 30: "[board_30_minutes]"}
## The rivals one sits down to play against: whoever comes, then the bots (BoardParty.BOTS).
const RIVALS := ["[board_rival_player]", "[board_rival_easy]", "[board_rival_medium]", "[board_rival_strong]"]
const SIDES := ["[board_light]", "[board_dark]", "[board_any_side]"]
const ENDS := {"mate": "[board_end_mate]", "stalemate": "[board_end_stalemate]", "bare": "[board_end_bare]", "quiet": "[board_end_quiet]",
	"repeated": "[board_end_repeated]", "no_moves": "[board_end_no_moves]", "resign": "[board_end_resign]", "time": "[board_end_time]",
	"agreed": "[board_end_agreed]", "closed": "[board_end_closed]", "long": "[board_end_long]"}
const STRIP := 32
## Seconds left at which a clock goes red.
const HURRY := 20.0
const HURRY_INK := Color("#ff8a6a")
## Seconds between two looks at the clocks and at whether the board still stands there.
const LOOK := 0.25

## What was picked for the last new game, kept while the game runs.
static var _game := 0
static var _mins := 0
static var _side := 2
static var _rival := 0

signal closed

var game
## What names the thing (Placed.key_at) and the board's place on it (BoardGames).
var cell: Vector3i
var slot := 0
var line: MovesLine
var board: Look
## The players' strips, the upper one first.
var strips: Array[Control] = []
var _line_row: Control
var _back: Button
var _on: Button
var _says: Label
var _foot: VBoxContainer
var _choices: ChoiceRows
var _ask := TwoTap.new(4.0)
## The party as last shown, and what the buttons were made for.
var _p: Dictionary = {}
var _made_for := ""
## A new game is being set up over one that is over.
var _anew := false
## The move the board is shown after, -1 the last.
var _at := -1
## The move sent and not answered yet: the board shows it made.
var _sent := ""
var _since := 0.0
var _wide := false


func _init(g, e: Dictionary, at: int) -> void:
	game = g
	cell = Placed.key_of(e)
	slot = at


func _ready() -> void:
	var screen := size if size.x > 0.0 else get_viewport_rect().size
	_wide = Kit.double_fits(screen)
	build(Lang.t("[board_game]"), 4, Kit.window_width(screen, true))
	line = MovesLine.new()
	line.picked.connect(_look_back)
	_back = Kit.icon_button("prev", "[board_move_back]", _step.bind(-1), MovesLine.HEIGHT)
	_on = Kit.icon_button("next", "[board_move_on]", _step.bind(1), MovesLine.HEIGHT)
	_line_row = Kit.row(4)
	for c: Control in [_back, line, _on]:
		_line_row.add_child(c)
	board = Look.new()
	board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	board.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	board.made.connect(_move)
	for i in 2:
		strips.append(_strip(i))
	_says = UiStyle.label("", UiStyle.ACCENT)
	_says.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_says.custom_minimum_size.y = 24
	_foot = Kit.column(4)
	_foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _wide:
		var row := Kit.row(12)
		box.add_child(row)
		row.add_child(board)
		var beside_it := Kit.column(6)
		beside_it.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(beside_it)
		_says.size_flags_vertical = Control.SIZE_EXPAND_FILL
		for c: Control in [_line_row, strips[0], _says, strips[1], _foot]:
			beside_it.add_child(c)
	else:
		for c: Control in [_line_row, strips[0], board, strips[1], _says, _foot]:
			box.add_child(c)
	refresh()
	game.placed.added.connect(_on_thing)
	game.placed.renewed.connect(_on_renewed)
	show_fitted()


## As tall as the screen lets it: the board is as large as there is room for.
func _lay_out(at: Vector2) -> void:
	layout(at)
	panel.reset_size()


func layout(screen: Vector2) -> void:
	board.set_side(Look.LEAST)
	var block: Control = board.get_parent() if _wide else board
	var rest := panel.get_combined_minimum_size().y - block.get_combined_minimum_size().y
	board.set_side(clampi(floori((screen.y - 2 * MARGIN - rest - 2 * Look.EDGE) / 8.0), Look.LEAST, Look.MOST))


## The thing the board is of, as it stands now; {} when it is gone, or no board lies there any more.
func _thing() -> Dictionary:
	var e: Dictionary = game.placed.by_key(cell)
	return e if not e.is_empty() and Placed.is_board(e, slot) else {}


func _me() -> int:
	return game.link.my_id(0)


## Whether a new game is being set up.
func _setting_up() -> bool:
	return _p.is_empty() or _anew and _p.end != ""


## The side seen from: the player's own, light for who looks on.
func _near() -> int:
	if _setting_up():
		return 1 if _side == 1 else 0
	return maxi(Party.side_of(_p, _me()), 0)


## The party and the window's parts anew.
func refresh() -> void:
	var e := _thing()
	if e.is_empty():
		close.call_deferred()
		return
	var p := BoardPlay.party_of(e, slot, _me())
	if Party.moves(p).size() != Party.moves(_p).size() or p.get("who") != _p.get("who"):
		_at = -1
		_sent = ""
	if not p.is_empty() and p.end == "":
		_anew = false
	_p = p
	_show()


func _show() -> void:
	var setting := _setting_up()
	var of: String = Party.GAMES[_game] if setting else _p.game
	var made := PackedStringArray() if setting else Party.moves(_p)
	var n := made.size() if _at < 0 else _at
	var s := Party.first(of) if setting else Party.position(_p, n)
	var last := made[n - 1] if n > 0 else ""
	var mine := -1 if setting else Party.side_of(_p, _me())
	var may := not setting and _at < 0 and _sent == "" and Party.going(_p) and mine == Party.turn(_p)
	if _sent != "" and _at < 0:
		s = Party.rules(of).after(s, _sent)
		last = _sent
	board.show_position(of, s, last, may, _near() == 1)
	# Who lost a game of chess has their king fallen.
	board.fall(1 - int(_p.won) if not setting and _at < 0 and _p.won >= 0 else -1)
	line.show_moves(PackedStringArray() if setting else Party.said(_p), n)
	_line_row.visible = not setting
	_back.disabled = n == 0
	_on.disabled = _at < 0
	if head_title != null:
		head_title.text = Lang.t(GAMES[of] if not setting else "[board_game]")
	_says.text = _words(mine, n)
	_buttons(mine)
	for c in strips:
		c.queue_redraw()


## What happens now, in words.
func _words(mine: int, n: int) -> String:
	if _setting_up():
		return Lang.t("[board_for_two]" if _level() == BoardGames.ANYBODY else "[board_with_bot]")
	if _at >= 0:
		return Lang.f("[board_looking_back]", [n, Party.moves(_p).size()])
	if _p.end != "":
		var why := Lang.t(ENDS[_p.end])
		if _p.end == "closed":
			return why
		return Lang.f("[board_won_by]", [why, _name(_p.won)]) if _p.won >= 0 else Lang.f("[board_drawn]", [why])
	if Party.waiting(_p):
		return Lang.t("[board_waiting]" if mine >= 0 else "[board_seat_free]")
	if mine >= 0 and _p.offer == 1 - mine:
		return Lang.f("[board_draw_offered]", [_name(1 - mine)])
	var turn := Party.turn(_p) if _sent == "" else 1 - Party.turn(_p)
	var says := Lang.t("[board_your_move]") if turn == mine else Lang.f("[board_move_of]", [_name(turn)])
	if _p.game == "chess" and _sent == "" and Chess.in_check(Party.position(_p)):
		says = Lang.f("[board_check]", [says])
	if mine >= 0 and _p.offer == mine:
		says += "\n" + Lang.t("[board_draw_awaits]")
	return says


## The name of who plays side `side`.
func _name(side: int) -> String:
	return Party.name_of(_p, side)


## The buttons under it all, made anew only when they are to be others.
func _buttons(mine: int) -> void:
	var on: bool = _on_table() and game.land.may_build_on(cell)
	var free: bool = _setting_up() or _p.end != ""
	var stale := not free and BoardGames.may_close(_p, mine, game.clock.now())
	var for_what := str([_setting_up(), free, mine >= 0, Party.waiting(_p), _p.get("offer", -1) if mine >= 0 else -1, mine, stale, on, _may_call_bots()])
	if for_what == _made_for:
		return
	_made_for = for_what
	_ask.disarm()
	Kit.clear(_foot)
	var row := Kit.row(4)
	if _setting_up():
		_rows_of_choices()
		if on:
			row.add_child(_button("[board_take_off]", _take_off))
		row.add_child(_button("[board_sit_down]", _begin, true))
	elif free:
		if on:
			row.add_child(_button("[board_take_off]", _take_off))
		row.add_child(_button("[board_new_game]", _new_game, true))
	elif Party.waiting(_p):
		if stale:
			row.add_child(_button("[board_stand_up]" if mine >= 0 else "[board_close]", _say.bind("close")))
		if mine < 0:
			row.add_child(_button("[board_play]", _join, true))
	elif mine >= 0 and _p.offer == 1 - mine:
		row.add_child(_button("[decline]", _say.bind("no_draw")))
		row.add_child(_button("[board_agree_to_draw]", _say.bind("draw"), true))
	else:
		if stale:
			row.add_child(_asking("[board_close]", "close"))
		if mine >= 0:
			row.add_child(_asking("[give_up]", "resign"))
			var draw := _button("[board_offer_draw]", _say.bind("draw"))
			draw.disabled = _p.offer == mine
			row.add_child(draw)
	if row.get_child_count() > 0:
		_foot.add_child(row)
	else:
		row.free()
	if is_inside_tree() and panel != null and panel.is_inside_tree():
		fit.call_deferred()


func _button(text: String, action: Callable, main := false) -> Button:
	var b := Kit.accent_button(text, action) if main else Kit.button(text, action)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


## A button that says `what` to the server at the second tap.
func _asking(text: String, what: String) -> Button:
	var b := _button(text, Callable())
	return _ask.guard(b, _say.bind(what))


## Which game, with what clock, on which side.
func _rows_of_choices() -> void:
	var room := (_foot.size.x if _wide and _foot.size.x > 0.0 else 332.0)
	var value := 150.0
	_choices = ChoiceRows.new(room - value - 2 * Kit.BUTTON_H - 6, value, Kit.BUTTON_H)
	_choices.add(_foot, "[board_which_game]", Party.GAMES.map(func(g: String) -> String: return GAMES[g]), func() -> int: return _game,
		func(i: int) -> void: _game = i)
	if _may_call_bots():
		_choices.add(_foot, "[board_rival]", RIVALS, func() -> int: return _rival, func(i: int) -> void: _rival = i)
	_choices.add(_foot, "[board_clock]", Party.MINUTES.map(func(m: int) -> String: return CLOCKS[m]), func() -> int: return _mins,
		func(i: int) -> void: _mins = i)
	_choices.add(_foot, "[board_you_play]", SIDES, func() -> int: return _side, func(i: int) -> void: _side = i)
	_choices.stepped.connect(func(_i: int) -> void: _show())
	_choices.refresh()


## Whether the board lies on a common table (else it is the table).
func _on_table() -> bool:
	return not Items.get_item(_thing().get("item", "")).get("board_game", false)


## The strip of a player: the upper is who plays against the side seen from.
func _strip(i: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, STRIP)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(_draw_strip.bind(c, i))
	return c


func _draw_strip(c: Control, i: int) -> void:
	var side := _near() if i == 1 else 1 - _near()
	var setting := _setting_up()
	var on_move := not setting and Party.going(_p) and Party.turn(_p) == side
	c.draw_style_box(UiStyle.slot(on_move), Rect2(Vector2.ZERO, c.size))
	var of: String = Party.GAMES[_game] if setting else _p.game
	Look.piece(c, of, 1 + (Chess.DARK if side == 1 else 0), Vector2(8, STRIP - 5 - Look.PIECE.y), false, 1.0)
	var line_y := floorf(STRIP / 2.0) + 3
	var end := c.size.x - 9.0
	if not setting and _p.mins > 0:
		var left := Party.left(_p, side, game.instruments.server_now(), _p.run)
		var t := "%d:%02d" % [int(ceilf(left)) / 60, int(ceilf(left)) % 60]
		end -= UiStyle.text_width(t)
		_words_at(c, t, Vector2(end, line_y), HURRY_INK if left < HURRY else (UiStyle.ACCENT if on_move else UiStyle.INK))
		end -= 8.0
	var name := Lang.t(["[board_light_side]", "[board_dark_side]"][side]) if setting else (Lang.t("[board_empty_seat]") if _p.who[side] == Party.EMPTY else _name(side))
	_words_at(c, name, Vector2(32, line_y), UiStyle.MUTED if setting or _p.who[side] == Party.EMPTY else UiStyle.INK, 130.0)
	if setting:
		return
	# What this side has taken, the strongest first.
	var took := taken(of, Party.position(_p, _at), 1 - side)
	var from := 32.0 + minf(UiStyle.text_width(name), 130.0) + 8.0
	var step := minf(12.0, (end - from - Look.PIECE.x) / maxf(took.size() - 1, 1.0))
	for k in took.size():
		Look.piece(c, of, took[k], Vector2(floorf(end - Look.PIECE.x - (took.size() - 1 - k) * step), STRIP - 5 - Look.PIECE.y), false, 1.0)


func _words_at(c: Control, t: String, at: Vector2, ink: Color, most := -1.0) -> void:
	c.draw_string(UiStyle.font(), at, t, HORIZONTAL_ALIGNMENT_LEFT, most, UiStyle.FONT_SIZE, ink)


## The pieces of side `side` gone from position `s` of game `of`, the strongest first (a pawn that became another counts as itself).
static func taken(of: String, s: Dictionary, side: int) -> Array[int]:
	var left := {}
	for p: int in s.b:
		if p != 0 and (1 if p & Chess.DARK else 0) == side:
			left[p & 7] = left.get(p & 7, 0) + 1
	var out: Array[int] = []
	if of != "chess":
		for i in 12 - left.get(1, 0) - left.get(2, 0):
			out.append(1 + side * Chess.DARK)
		return out
	var more := 0
	for kind: Array in [[Chess.QUEEN, 1], [Chess.ROOK, 2], [Chess.BISHOP, 2], [Chess.KNIGHT, 2]]:
		var gone: int = kind[1] - left.get(kind[0], 0)
		more += maxi(-gone, 0)
		for i in gone:
			out.append(kind[0] + side * Chess.DARK)
	for i in 8 - left.get(Chess.PAWN, 0) - more:
		out.append(Chess.PAWN + side * Chess.DARK)
	return out


## Whether a bot may be picked for a rival: the switch of «Testing» is on, and the player may cheat here.
func _may_call_bots() -> bool:
	return game.settings != null and game.settings.card_bots and game.settings.may_cheat()


## The bot picked for a rival (BoardParty.BOTS), BoardGames.ANYBODY for whoever comes.
func _level() -> int:
	return _rival - 1 if _may_call_bots() else BoardGames.ANYBODY


func _begin() -> void:
	game.net.request(Protocol.BOARD_BEGIN, [cell, slot, Party.GAMES[_game], Party.MINUTES[_mins], _side, _level()])


func _join() -> void:
	game.net.request(Protocol.BOARD_JOIN, [cell, slot])


func _say(what: String) -> void:
	game.net.request(Protocol.BOARD_SAY, [cell, slot, what])


func _new_game() -> void:
	_anew = true
	_at = -1
	_show()


func _move(made: String) -> void:
	_sent = made
	_show()
	game.net.request(Protocol.BOARD_MOVE, [cell, slot, Party.moves(_p).size(), made]).then(_moved.bind(made))


## The server's answer: a move it refused goes back.
func _moved(done: Variant, made: String) -> void:
	if not is_instance_valid(self) or is_queued_for_deletion():
		return
	if not (done is bool and done) and _sent == made:
		_sent = ""
		_show()


## The board off its table and into the bag.
func _take_off() -> void:
	var e := _thing()
	if not e.is_empty():
		game.net.request(Protocol.TOP_TAP, [cell, Vector3i((Placed.top_point(e, slot) / Placed.CELL).floor())])


func _step(by: int) -> void:
	var most := Party.moves(_p).size()
	_look_back((most if _at < 0 else _at) + by)


## Shows the board as it stood after move `n`.
func _look_back(n: int) -> void:
	_at = clampi(n, 0, Party.moves(_p).size())
	if _at == Party.moves(_p).size():
		_at = -1
	_show()


func _process(delta: float) -> void:
	_since += delta
	if _since < LOOK:
		return
	_since = 0.0
	if _thing().is_empty():
		close()
	elif Party.ticks(_p):
		for c in strips:
			c.queue_redraw()


func _on_thing(e: Dictionary) -> void:
	if Placed.key_of(e) == cell:
		refresh()


func _on_renewed(e: Dictionary, _whose: bool) -> void:
	_on_thing(e)


## No field of its own has the keys (Hud.typing).
func typing() -> bool:
	return false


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
