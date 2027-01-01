extends Control
## The green cloth of the cards' window (CardWindow): the deck with the trump under it, how many cards are left and the
## trump's suit, and the cards thrown, each with the one that beat it; those the player may beat are framed, and a tap on
## one says so (`touched`). At poker the five cards of the middle, the bank and the blinds. Without a party five cards lie on it for show.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Party := preload("res://src/shared/game/people/card_party.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Poker := preload("res://src/shared/game/people/poker_rules.gd")
const Face := preload("res://src/client/ui/things/card_face.gd")

const CLOTH := Color("#2c4a36")
const RIM := Color("#1c100a")
const WOOD := Color("#6b4426")
const WOOD_LIT := Color("#8a5c36")
const PAPER := Color("#f4e8cc")
const EDGE := 8
const TALL := 212
const SHOW_TALL := 118
const POKER_TALL := 176
## What a chip of each kind is worth, and how many lie on a pile at most.
const WORTH := [1, 5, 25, 100]
const PILE := 5
const K := 2.0
## Where the pairs begin, right of the deck, and how the card that beats lies over the other.
const PAIRS_FROM := 112.0
const OVER := Vector2(12, 14)
const IN_ROW := 3
## The ten to the ace of hearts.
const SHOW := [34, 35, 36, 37, 38]

## The player touched card `card`, not beaten yet.
signal touched(card: int)

var look := Face.COURT
var _p: Dictionary = {}
var _lit: Array = []
## The cards on their way here are not drawn yet (CardFlights.hides).
var hides := func(_card: int) -> bool: return false


func _init(look_: int) -> void:
	look = look_
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(0, SHOW_TALL)


## Shows the table of party `p` ({} for none), its cards `lit` framed.
func show_table(p: Dictionary, lit: Array) -> void:
	_p = p
	_lit = lit
	custom_minimum_size.y = SHOW_TALL if p.is_empty() else (POKER_TALL if p.game == "poker" else TALL)
	queue_redraw()


## The corner of the deck.
func _deck_at() -> Vector2:
	return Vector2(20, floorf(size.y / 2.0) - 40)


## Where cards come from and go to on the cloth, each [the corner, how large] (CardFlights): the top of the deck (at poker the
## dealer's pack is nowhere drawn: over the middle), the card that lies as pair `i` or `over` it, card `i` of the
## middle, the bank, and off the table.
func deck_spot() -> Array:
	return [Vector2((size.x - Face.SIZE.x * K) / 2.0, -20.0) if _p.get("game") == "poker" else _deck_at() - Vector2(4, 4), K]


func pair_spot(i: int, over: bool) -> Array:
	return [_pair_at(i) + (OVER if over else Vector2.ZERO), K]


func board_spot(i: int) -> Array:
	return [_board_at(i), K]


func bank_spot() -> Array:
	return [Vector2(floorf(size.x / 2.0) - 18, size.y - EDGE - 30), K]


func off_spot() -> Array:
	return [Vector2(size.x - EDGE - Face.SIZE.x * K * 0.6, floorf(size.y / 2.0) - 34), K]


## Where pair `i` lies.
func _pair_at(i: int) -> Vector2:
	var wide := Face.SIZE.x * K + OVER.x
	var gap := maxf((size.x - EDGE * 2 - PAIRS_FROM - IN_ROW * wide) / (IN_ROW - 1.0), 0.0)
	return Vector2(PAIRS_FROM + (i % IN_ROW) * (wide + gap), EDGE + 10 + (i / IN_ROW) * floorf((size.y - 2 * EDGE - 8) / 2.0)).floor()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed or _p.get("game") != "durak":
		return
	for i in _p.table.size():
		if _p.table[i][1] == Party.NONE and Rect2(_pair_at(i), Face.SIZE * K).grow(6).has_point(event.position):
			touched.emit(_p.table[i][0])
			accept_event()
			return


func _draw() -> void:
	_draw_cloth()
	if _p.is_empty():
		var from := floorf((size.x - 4 * 40 - Face.SIZE.x * K) / 2.0)
		for i in SHOW.size():
			Face.card(self, SHOW[i], Vector2(from + i * 40, floorf((size.y - Face.SIZE.y * K) / 2.0)), K, look)
		return
	if _p.game == "poker":
		_draw_board()
		return
	_draw_deck()
	for i in Party.SEATS:
		var at := _pair_at(i)
		if i >= _p.table.size():
			if i < _p.most:
				Face.place(self, at, K, CLOTH.lightened(0.09))
			continue
		var pair: Array = _p.table[i]
		if hides.call(pair[0]):
			Face.place(self, at, K, CLOTH.lightened(0.09))
			continue
		Face.card(self, pair[0], at, K, look)
		if pair[1] != Party.NONE:
			if not hides.call(pair[1]):
				Face.card(self, pair[1], at + OVER, K, look)
		elif pair[0] in _lit:
			Face.frame(self, at, K, UiStyle.ACCENT)


## Where card `i` of the middle lies.
func _board_at(i: int) -> Vector2:
	var wide := Face.SIZE.x * K
	return Vector2(floorf((size.x - Poker.BOARD * wide - (Poker.BOARD - 1) * 7) / 2.0) + i * (wide + 7), 22)


func _draw_board() -> void:
	var from := _board_at(0).x
	for i in Poker.BOARD:
		var at := _board_at(i)
		if i < _p.board.size() and not hides.call(_p.board[i]):
			Face.card(self, _p.board[i], at, K, look)
		else:
			Face.place(self, at, K, CLOTH.lightened(0.12))
	var bank: int = Poker.bank(_p)
	var y := size.y - EDGE - 32
	_words(Lang.t("[poker_blinds]"), Vector2(from, y + 10), UiStyle.MUTED)
	_words("%d / %d" % [_p.big / 2, _p.big], Vector2(from, y + 24), UiStyle.INK)
	if bank == 0:
		return
	var mid := floorf(size.x / 2.0)
	var x := mid + 8
	for i in range(WORTH.size() - 1, -1, -1):
		var n: int = mini(ceili(bank / float(WORTH[i])) if i == 0 else bank / WORTH[i], PILE)
		bank -= n * int(WORTH[i])
		if n > 0:
			x -= 26
			for k in n:
				Face.chip(self, i, Vector2(x, y + 6 - k * 6), K)
	_words(Lang.t("[poker_the_bank]"), Vector2(mid + 18, y + 10), UiStyle.MUTED)
	_words(str(Poker.bank(_p)), Vector2(mid + 18, y + 24), UiStyle.ACCENT)


func _words(t: String, at: Vector2, ink: Color) -> void:
	draw_string(UiStyle.font(), at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, ink)


func _draw_deck() -> void:
	var y := _deck_at().y
	if _p.deck > 0:
		# The trump lies across under the deck.
		draw_set_transform(Vector2(104, y + 8), PI / 2.0)
		Face.card(self, _p.trump, Vector2.ZERO, K, look)
		draw_set_transform(Vector2.ZERO)
	if _p.deck > 1:
		for i in clampi(ceili(_p.deck / 6.0), 1, 4):
			Face.card(self, Party.NONE, Vector2(20 - i * 2, y - i * 2), K, look)
	var said := str(int(_p.deck)) if _p.deck > 0 else ""
	var w := UiStyle.text_width(said)
	if said != "":
		draw_string(UiStyle.font(), Vector2(44 - w, y + 92), said, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.INK)
	draw_rect(Rect2(50, y + 78, 18, 18), PAPER)
	draw_texture_rect_region(Face.SHEET, Rect2(52, y + 80, 14, 14), Face.small(Party.suit(_p.trump), look))


func _draw_cloth() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, RIM)
	draw_rect(r.grow(-2), WOOD)
	draw_rect(Rect2(2, 2, size.x - 4, 2), WOOD_LIT)
	draw_rect(r.grow(2 - EDGE), RIM)
	draw_rect(r.grow(-EDGE), CLOTH)
	var i := 0
	for y in range(EDGE + 2, int(size.y) - EDGE - 4, 4):
		for x in range(EDGE + 2 + (y * 7) % 12, int(size.x) - EDGE - 8, 14):
			i += 1
			draw_rect(Rect2(x + (i * 5) % 7 * 2 % 8, y, 2, 2), CLOTH.lightened(0.05) if i % 3 else CLOTH.darkened(0.1))
	draw_rect(Rect2(EDGE, EDGE, size.x - 2 * EDGE, 4), CLOTH.darkened(0.25))
