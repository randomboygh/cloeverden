extends "res://src/client/ui/kit/window.gd"
## A line of the list of needs (Errands) tapped on the page «Chores»: of a thing how much is left, how many lie in the
## chests and in the bag and who asked, with the way to its recipe; of an errand in words who asked and the button that
## ticks it off. Any may pin it on the screen; who asked, or the team's lead, takes it off. It follows the line and closes
## with it.

const Lang := preload("res://src/shared/content/lang.gd")
const Items := preload("res://src/shared/content/items.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const Errands := preload("res://src/client/game/errands.gd")
const ErrandBar := preload("res://src/client/ui/people/errand_bar.gd")

const PICTURE := 32
const BAR := Vector2(120, 10)
## The most names said of who asked.
const NAMES := 4

signal closed

var game
var id := 0
var _body: VBoxContainer
var _seen := ""


func _init(g, line_id: int) -> void:
	game = g
	id = line_id


func _ready() -> void:
	build("[errands_team]" if game.errands.team() else "[errands_own]", 6, Kit.WIDTH)
	_body = Kit.column(6)
	box.add_child(_body)
	refresh()
	game.errands.changed.connect(refresh)
	var bag = game.character.inventory
	bag.changed.connect(refresh)
	show_fitted()


func refresh() -> void:
	if is_queued_for_deletion():
		return
	var l: Dictionary = game.errands.line(id)
	if l.is_empty():
		close()
		return
	var pinned: bool = game.errands.is_pinned(id)
	var key := str([l, pinned, game.errands.carried(l), game.errands.may_drop(l)])
	if key == _seen:
		return
	_seen = key
	Kit.clear(_body)
	if l.item != "":
		_thing(l)
	else:
		var said := Kit.note(l.text, 0.0, UiStyle.INK)
		said.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_body.add_child(said)
		if game.errands.team():
			_body.add_child(_asked(l))
	var acts := Kit.row(6)
	_body.add_child(acts)
	if game.errands.may_drop(l):
		_act(acts, "trash", "[errand_drop]", func() -> void:
			game.errands.drop(id)
			close())
	TabRow.light(_act(acts, "pin", "[unpin]" if pinned else "[pin_it]", func() -> void: game.errands.pin(id, not pinned)), pinned)
	if l.item == "":
		_act(acts, "undo" if l.done else "tick", "[errand_again]" if l.done else "[errand_tick]", func() -> void:
			game.errands.tick(id, not l.done)
			close(), not l.done)
	elif not l.done:
		var recipe := recipe_of(l.item)
		if recipe != "":
			_act(acts, "hammer", "[errand_make]", func() -> void:
				close()
				game.hud.open_craft_at(recipe), true)


func _thing(l: Dictionary) -> void:
	var head := Kit.row(8)
	_body.add_child(UiStyle.inset(head))
	var pic := TextureRect.new()
	pic.texture = ItemIcons.of_item(l.item)
	pic.custom_minimum_size = Vector2(PICTURE, PICTURE)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(pic)
	var words := Kit.column(4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(words)
	var left := Lang.f("[errand_all_there]", [Items.title(l.item), l.need]) if l.done \
		else Lang.f("[errand_left_of]", [Items.title(l.item), Errands.left(l), l.need])
	words.add_child(Kit.note(left, 0.0, UiStyle.GOOD if l.done else UiStyle.INK))
	if game.errands.team():
		words.add_child(_asked(l))
	var bar := ErrandBar.new(BAR)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.show_line(l, game.errands.carried(l))
	_body.add_child(bar)
	if l.done:
		return
	_body.add_child(_count("chest", "[errand_in_chests]", l.have, UiStyle.ACCENT))
	_body.add_child(_count("backpack", "[errand_in_bag]", game.errands.carried(l), UiStyle.INK))


## Who asked for line `l`, how many each where they are several.
func _asked(l: Dictionary) -> Label:
	var names: Array = l.asks.slice(0, NAMES).map(func(a: Array) -> String:
		var one: String = Lang.t("[you]") if a[0] == game.link.my_id(-1) else a[1]
		return one if l.asks.size() == 1 or l.item == "" else "%s %d" % [one, a[2]])
	return Kit.note(Lang.f("[errand_by]", [", ".join(names) + ("…" if l.asks.size() > NAMES else "")]), 0.0, UiStyle.TEAM)


func _count(icon: String, text: String, n: int, ink: Color) -> Control:
	var row := Kit.row(6)
	row.add_child(Kit.picture(icon))
	var said := UiStyle.label(text, UiStyle.MUTED)
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(said)
	row.add_child(UiStyle.label(str(n), ink))
	return UiStyle.inset(row)


func _act(row: Control, icon: String, text: String, action: Callable, main := false) -> Button:
	var b := Kit.accent_button(text, action) if main else Kit.button(text, action)
	b.icon = UiStyle.icon(icon)
	if main:
		TabRow.dark_icon(b, true)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	return b


## The recipe the player knows that makes `item`, "" for none.
func recipe_of(item: String) -> String:
	var known = game.workshop.knowledge
	for r: Dictionary in Crafting.RECIPES:
		if r.makes == item and known.knows(r):
			return r.id
	return ""


## No field here takes the keys.
func typing() -> bool:
	return false


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()


func back() -> void:
	close()
