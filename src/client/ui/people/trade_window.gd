extends "res://src/client/ui/kit/window.gd"
## The window of a trade between two players (queue 2ж item 7; the rules are
## src/shared/game/people/trades.gd, the client's copy game.trade): what the player gives (a row of
## Trades.MOST cells), what the other gives, and the player's bag under them. A tap on a stack
## of the bag offers all of it and picks it; a tap on an offered stack picks it: the row under
## the offer then says how many of it go ([−] [+], «Всё») and takes it back («Убрать»). Each
## strip says whether its side agrees. «Обменять» agrees to the trade as it stands (pressed
## again, the agreement is taken back); when both agree the server swaps the things. Any
## change of an offer takes both agreements back. «Отменить» or Escape breaks the trade off.
## The HUD opens it when a trade starts and closes it when it ends (Hud._on_trade).
## The window stands still all that while, nothing in it moves from under a finger: with no stack
## picked the row of how many stays, dim, the note under the bag keeps the room of the longest of its
## hints (`_hints`), a long name is cut, and on a low screen the bag scrolls in what is left (`layout`).

const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Trades := preload("res://src/shared/game/people/trades.gd")
const CardThings := preload("res://src/shared/game/player/card_things.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")

const WIDTH := Kit.WIDTH
const SLOT := 36
const COLUMNS := 8
const GAP := 4
## The rows of the bag shown before it scrolls, and the least of it a low screen leaves: a row and half the next.
const ROWS := 4
const LEAST_BAG := SLOT * 1.5 + GAP
## The hints of the note under the bag (`_hints`): nothing is offered yet, the offers are to be looked at, the other
## agrees, the player does and waits.
enum Hint { OFFER, CHECK, THEY_AGREE, WAIT }

signal closed

var game
var _mine_strip: HBoxContainer
var _theirs_strip: HBoxContainer
var _mine_cells: Array = []
var _theirs_cells: Array = []
var _bag_cells: Array = []
var _bag_grid: GridContainer
var _bag_scroll: ScrollContainer
var _fewer: Button
var _count: Label
var _more: Button
var _all: Button
var _back: Button
var _note: Label
var _agree: Button
## The bag slot picked in the offer (-1 none).
var _chosen := -1
## The bag slot just offered, till the server has told of it (-1 none): picked meanwhile.
var _offering := -1


func _init(g) -> void:
	game = g


func _ready() -> void:
	var t: Dictionary = game.trade.trade
	build("", 6, WIDTH)
	var title := Kit.title(Lang.f("[trade_with]", [str(t.get("name", ""))]))
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(title)
	_mine_strip = Kit.section("gift", "", "[trade_you_give]")
	box.add_child(_mine_strip)
	box.add_child(_grid(_mine_cells, Trades.MOST, _tap_mine))
	var how_many := Kit.row(4)
	how_many.alignment = BoxContainer.ALIGNMENT_CENTER
	_fewer = Kit.icon_button("minus", "[trade_fewer]", func() -> void: _step(-1))
	how_many.add_child(_fewer)
	_count = UiStyle.label("", UiStyle.INK)
	# On the shade of a choice row's value, between its arrows (ChoiceRows.value_shade).
	_count.custom_minimum_size = Vector2(96, Kit.SQUARE)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.add_theme_stylebox_override("normal", ChoiceRows.value_shade())
	how_many.add_child(_count)
	_more = Kit.icon_button("plus", "[trade_more]", func() -> void: _step(1))
	how_many.add_child(_more)
	_all = Kit.button("[trade_all]", func() -> void: _step(1 << 20), 64)
	how_many.add_child(_all)
	_back = Kit.button("[trade_take_back]", _take_back, 80)
	how_many.add_child(_back)
	box.add_child(how_many)
	_theirs_strip = Kit.section("swap", "", "")
	box.add_child(_theirs_strip)
	box.add_child(_grid(_theirs_cells, Trades.MOST, _tap_theirs))
	box.add_child(Kit.section("backpack", "", "[trade_your_bag]"))
	_bag_grid = _grid(_bag_cells, 0, _tap_bag)
	_bag_scroll = Kit.scroll(_bag_grid, false)
	box.add_child(_bag_scroll)
	_note = Kit.note("", WIDTH)
	box.add_child(_note)
	var buttons := Kit.row(6)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_child(Kit.button("[cancel]", _cancel, (WIDTH - 6) / 2.0))
	_agree = Kit.accent_button("[trade_agree]", _toggle_agree, (WIDTH - 6) / 2.0)
	buttons.add_child(_agree)
	box.add_child(buttons)
	game.trade.changed.connect(refresh)
	game.character.state_changed.connect(refresh)
	refresh()
	show_fitted()


func layout(screen: Vector2) -> void:
	_note.custom_minimum_size.y = UiStyle.text_tall(_hints(), WIDTH - 2 * UiStyle.BAR_GAP)
	# As tall as the bag's rows, at most ROWS and half the next (it scrolls then), less what the screen has no room for.
	var rows := ceili(_bag_cells.size() / float(COLUMNS))
	var tall: float = rows * (SLOT + GAP) - GAP if rows <= ROWS else ROWS * (SLOT + GAP) + SLOT * 0.5
	_bag_scroll.custom_minimum_size.y = tall
	panel.reset_size()
	var over := maxf(panel.size.y + 2 * MARGIN - screen.y, 0.0)
	_bag_scroll.custom_minimum_size.y = maxf(tall - over, minf(tall, LEAST_BAG))


func _grid(cells: Array, n: int, tap: Callable) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grow(grid, cells, n, tap)
	return grid


func _grow(grid: GridContainer, cells: Array, n: int, tap: Callable) -> void:
	while cells.size() > n:
		var last: Control = cells.pop_back()
		grid.remove_child(last)
		last.queue_free()
	while cells.size() < n:
		var i := cells.size()
		var s := HotbarSlot.new(SLOT)
		s.on_release = true
		s.pressed.connect(func() -> void: tap.call(i))
		grid.add_child(s)
		cells.append(s)


## Shows the trade as game.trade holds it now.
func refresh() -> void:
	var t: Dictionary = game.trade.trade
	if t.is_empty():
		return
	var bag = game.character.inventory
	var mine: Array = t.mine
	var theirs: Array = t.theirs
	var name := str(t.name)
	# The offer, as stacks of the bag of the counts offered.
	var shown := Inventory.new(Trades.MOST)
	for k in mini(mine.size(), Trades.MOST):
		var s = bag.slots[mine[k][0]] if mine[k][0] < bag.slots.size() else null
		if s != null:
			var part: Array = s.duplicate(true)
			part[1] = mine[k][1]
			shown.slots[k] = part
	var n: int = game.trade.offered(_chosen)
	if n > 0:
		_offering = -1
	elif _chosen != _offering:
		_chosen = -1
	for k in Trades.MOST:
		_show(_mine_cells[k], shown, k, k < mine.size() and mine[k][0] == _chosen)
	var given := Inventory.new(Trades.MOST)
	for k in mini(theirs.size(), Trades.MOST):
		given.slots[k] = theirs[k]
	for k in Trades.MOST:
		_show(_theirs_cells[k], given, k, false)
	if _bag_cells.size() != bag.slots.size():
		_grow(_bag_grid, _bag_cells, bag.slots.size(), _tap_bag)
		if is_node_ready():
			# Another bag put on the back: the window is laid out for its rows.
			_lay()
	for i in bag.slots.size():
		_show(_bag_cells[i], bag, i, i == _chosen)
		# What is offered whole shows faint in the bag.
		var s = bag.slots[i]
		if s != null and game.trade.offered(i) >= int(s[1]):
			_bag_cells[i].fade = 0.35
	_strip(_mine_strip, "[trade_you_give]", t.ready)
	_strip(_theirs_strip, Lang.f("[trade_gives]", [name]), t.their_ready)
	var picked = bag.slots[_chosen] if _chosen >= 0 and _chosen < bag.slots.size() else null
	var all := int(picked[1]) if picked != null else 0
	_count.text = Lang.f("[trade_n_of_m]", [n, all]) if n > 0 else ""
	_fewer.disabled = n <= 1
	_more.disabled = n == 0 or n >= all
	_all.disabled = _more.disabled
	_back.disabled = n == 0
	var empty: bool = mine.is_empty() and theirs.is_empty()
	_agree.text = "[trade_unagree]" if t.ready else "[trade_agree]"
	_agree.disabled = empty and not t.ready
	var hint := Hint.CHECK
	if t.ready:
		hint = Hint.WAIT
	elif t.their_ready:
		hint = Hint.THEY_AGREE
	elif empty:
		hint = Hint.OFFER
	_note.text = _hints()[hint]
	_note.add_theme_color_override("font_color", UiStyle.GOOD if hint == Hint.THEY_AGREE else UiStyle.MUTED)


## What the note may say, by Hint.
func _hints() -> Array[String]:
	var t: Dictionary = game.trade.trade
	var name := str(t.get("name", ""))
	return ["[trade_tap_to_offer]", "[trade_check_and_agree]", Lang.line("[trade_they_agree]", [name]),
		Lang.line("[trade_waiting_for]", [name])]


func _show(cell, inv, i: int, chosen: bool) -> void:
	var s = inv.slots[i] if i < inv.slots.size() else null
	cell.texture = ItemIcons.of_stack(s)
	cell.grade = ItemIcons.glow_of(s)
	cell.tag = ""
	cell.number = "×%d" % s[1] if s != null and s[1] > 1 else ""
	cell.strip_of(inv, i)
	cell.selected = chosen
	cell.fade = 1.0
	cell.star = Inventory.is_trophy(s)
	cell.liked = s != null and game.settings.favourite(s[0])


## A side's strip: its words, and «согласен» in green after them while that side agrees; no wider than the window's column.
func _strip(strip: HBoxContainer, text: String, agrees: bool) -> void:
	var l: Label = strip.get_child(2) if strip.get_child_count() > 3 else null
	if l == null:
		l = UiStyle.label("", UiStyle.MUTED)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		strip.add_child(l)
		strip.move_child(l, 2)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.text = Lang.t(text) + (" · " + Lang.t("[trade_agrees]") if agrees else "")
	var gaps := (strip.get_child_count() - 1) * strip.get_theme_constant("separation")
	l.custom_minimum_size.x = ceilf(minf(UiStyle.text_width(l.text), WIDTH - gaps - strip.get_child(1).get_combined_minimum_size().x))
	l.add_theme_color_override("font_color", UiStyle.GOOD if agrees else UiStyle.MUTED)


func _tap_bag(i: int) -> void:
	var bag = game.character.inventory
	if i >= bag.slots.size() or bag.slots[i] == null:
		return
	if game.trade.offered(i) == 0:
		var t: Dictionary = game.trade.trade
		if t.get("mine", []).size() >= Trades.MOST:
			game.hud.toast(Lang.line("[trade_at_most]", [Trades.MOST]))
			return
		_offering = i
		game.trade.put(i, int(bag.slots[i][1]))
	_chosen = i
	refresh()


func _tap_mine(k: int) -> void:
	var t: Dictionary = game.trade.trade
	var mine: Array = t.get("mine", [])
	if k < mine.size():
		_chosen = -1 if _chosen == mine[k][0] else int(mine[k][0])
		refresh()


## What the other gives is only looked at: a collectible card, that of a thing of a collection on the whole screen.
func _tap_theirs(k: int) -> void:
	var t: Dictionary = game.trade.trade
	var theirs: Array = t.get("theirs", [])
	if k >= theirs.size():
		return
	var text := Inventory.text_of(theirs[k])
	var home := Kit.place_of.bind(_theirs_cells[k])
	if CardThings.is_card(theirs[k][0]):
		game.hud.show_card_of(text, home)
	else:
		game.hud.show_find(theirs[k][0], text, home)


## How many of the stack picked go: `by` more (fewer below 0), at least one.
func _step(by: int) -> void:
	var bag = game.character.inventory
	if _chosen < 0 or bag.slots[_chosen] == null:
		return
	var n := clampi(game.trade.offered(_chosen) + by, 1, int(bag.slots[_chosen][1]))
	game.trade.put(_chosen, n)


func _take_back() -> void:
	if _chosen >= 0:
		game.trade.put(_chosen, 0)
		_chosen = -1


func _toggle_agree() -> void:
	var t: Dictionary = game.trade.trade
	game.trade.agree(not t.get("ready", false))


func _cancel() -> void:
	game.trade.cancel()
	close()


## Nothing here is typed into: the keys stay the game's (Hud.typing).
func typing() -> bool:
	return false


func back() -> void:
	_cancel()


func close() -> void:
	if game.character.state_changed.is_connected(refresh):
		game.character.state_changed.disconnect(refresh)
	closed.emit()
	queue_free()
