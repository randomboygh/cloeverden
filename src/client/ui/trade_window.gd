extends "res://src/client/ui/kit/window.gd"
## The window of a trade between two players (queue 2ж item 7; the rules are
## src/shared/game/trades.gd, the client's copy game.trade): what the player gives (a row of
## Trades.MOST cells), what the other gives, and the player's bag under them. A tap on a stack
## of the bag offers all of it and picks it; a tap on an offered stack picks it: the row under
## the offer then says how many of it go ([−] [+], «Всё») and takes it back («Убрать»). Each
## strip says whether its side agrees. «Обменять» agrees to the trade as it stands (pressed
## again, the agreement is taken back); when both agree the server swaps the things. Any
## change of an offer takes both agreements back. «Отменить» or Escape breaks the trade off.
## The HUD opens it when a trade starts and closes it when it ends (Hud._on_trade).

const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/inventory.gd")
const Trades := preload("res://src/shared/game/trades.gd")
const CardThings := preload("res://src/shared/game/card_things.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const HotbarSlot := preload("res://src/client/ui/hotbar_slot.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")

const WIDTH := Kit.WIDTH
const SLOT := 36
const COLUMNS := 8
const GAP := 4
## The rows of the bag shown before it scrolls.
const ROWS := 4

signal closed

var game
var _mine_strip: HBoxContainer
var _theirs_strip: HBoxContainer
var _mine_cells: Array = []
var _theirs_cells: Array = []
var _bag_cells: Array = []
var _bag_grid: GridContainer
var _bag_scroll: ScrollContainer
var _count_row: HBoxContainer
var _count: Label
var _note: Label
var _agree: Button
## The bag slot picked in the offer (-1 none).
var _chosen := -1


func _init(g) -> void:
	game = g


func _ready() -> void:
	var t: Dictionary = game.trade.trade
	build(Lang.f("[trade_with]", [str(t.get("name", ""))]), 6, WIDTH)
	_mine_strip = Kit.section("gift", "", "[trade_you_give]")
	box.add_child(_mine_strip)
	box.add_child(_grid(_mine_cells, Trades.MOST, _tap_mine))
	_count_row = Kit.row(4)
	_count_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_count_row.add_child(Kit.icon_button("minus", "[trade_fewer]", func() -> void: _step(-1)))
	_count = UiStyle.label("", UiStyle.INK)
	# On the shade of a choice row's value, between its arrows (ChoiceRows.value_shade).
	_count.custom_minimum_size = Vector2(96, Kit.SQUARE)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.add_theme_stylebox_override("normal", ChoiceRows.value_shade())
	_count_row.add_child(_count)
	_count_row.add_child(Kit.icon_button("plus", "[trade_more]", func() -> void: _step(1)))
	_count_row.add_child(Kit.button("[trade_all]", func() -> void: _step(1 << 20), 64))
	_count_row.add_child(Kit.button("[trade_take_back]", _take_back, 80))
	box.add_child(_count_row)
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
	if game.trade.offered(_chosen) == 0:
		_chosen = -1
	for k in Trades.MOST:
		_show(_mine_cells[k], shown, k, k < mine.size() and mine[k][0] == _chosen)
	var given := Inventory.new(Trades.MOST)
	for k in mini(theirs.size(), Trades.MOST):
		given.slots[k] = theirs[k]
	for k in Trades.MOST:
		_show(_theirs_cells[k], given, k, false)
	_grow(_bag_grid, _bag_cells, bag.slots.size(), _tap_bag)
	# As tall as the bag's rows, at most ROWS and half the next (it scrolls then).
	var rows := ceili(bag.slots.size() / float(COLUMNS))
	_bag_scroll.custom_minimum_size.y = rows * (SLOT + GAP) - GAP if rows <= ROWS else ROWS * (SLOT + GAP) + SLOT * 0.5
	for i in bag.slots.size():
		_show(_bag_cells[i], bag, i, i == _chosen)
		# What is offered whole shows faint in the bag.
		var s = bag.slots[i]
		if s != null and game.trade.offered(i) >= int(s[1]):
			_bag_cells[i].fade = 0.35
	_strip(_mine_strip, "[trade_you_give]", t.ready)
	_strip(_theirs_strip, Lang.f("[trade_gives]", [name]), t.their_ready)
	_count_row.visible = _chosen >= 0
	if _chosen >= 0:
		var all := int(bag.slots[_chosen][1]) if bag.slots[_chosen] != null else 0
		_count.text = Lang.f("[trade_n_of_m]", [game.trade.offered(_chosen), all])
	var empty: bool = mine.is_empty() and theirs.is_empty()
	_agree.text = "[trade_unagree]" if t.ready else "[trade_agree]"
	_agree.disabled = empty and not t.ready
	if t.ready:
		_note.text = Lang.f("[trade_waiting_for]", [name])
	elif t.their_ready:
		_note.text = Lang.f("[trade_they_agree]", [name])
	elif empty:
		_note.text = "[trade_tap_to_offer]"
	else:
		_note.text = "[trade_check_and_agree]"
	_note.add_theme_color_override("font_color", UiStyle.GOOD if t.their_ready and not t.ready else UiStyle.MUTED)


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


## A side's strip: its words, and «согласен» in green after them while that side agrees.
func _strip(strip: HBoxContainer, text: String, agrees: bool) -> void:
	var l: Label = strip.get_child(2) if strip.get_child_count() > 3 else null
	if l == null:
		l = UiStyle.label("", UiStyle.MUTED)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		strip.add_child(l)
		strip.move_child(l, 2)
	l.text = Lang.t(text) + (" · " + Lang.t("[trade_agrees]") if agrees else "")
	l.add_theme_color_override("font_color", UiStyle.GOOD if agrees else UiStyle.MUTED)


func _tap_bag(i: int) -> void:
	var bag = game.character.inventory
	if i >= bag.slots.size() or bag.slots[i] == null:
		return
	if game.trade.offered(i) == 0:
		var t: Dictionary = game.trade.trade
		if t.get("mine", []).size() >= Trades.MOST:
			game.hud.toast(Lang.f("[trade_at_most]", [Trades.MOST]))
			return
		game.trade.put(i, int(bag.slots[i][1]))
	_chosen = i
	refresh()


func _tap_mine(k: int) -> void:
	var t: Dictionary = game.trade.trade
	var mine: Array = t.get("mine", [])
	if k < mine.size():
		_chosen = -1 if _chosen == mine[k][0] else int(mine[k][0])
		refresh()


## What the other gives is only looked at: a collectible card on the whole screen.
func _tap_theirs(k: int) -> void:
	var t: Dictionary = game.trade.trade
	var theirs: Array = t.get("theirs", [])
	if k < theirs.size() and CardThings.is_card(theirs[k][0]):
		game.hud.show_card_of(Inventory.text_of(theirs[k]), Kit.place_of.bind(_theirs_cells[k]))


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
