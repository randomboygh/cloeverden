extends ScrollContainer
## The tab «Chores» of the inventory window (InventoryWindow; the user's picks 2026-12-30: 1А 2А 3А 4А 5А): what waits for
## the player at home (HomeChores), a line each: what wants care, what can be taken, what will be ready soon, those that
## press most first. A tap on a line closes the window and puts a mark on the screen that leads there (ChoreWay). Over them
## stands what the team needs, or the player alone (Errands): how much of each thing is gathered and left, errands in words,
## and «Add»; a tap on such a line opens its window. On a wide screen the needs stand beside the rest, or what can be taken
## while there are none (`set_side`). It asks the server anew every ASK_EVERY seconds while it
## shows. It scrolls when the screen is lower than it (InventoryWindow sets its height), its rows inset as the settings'.
## `game` is the Main node.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const DeathWords := preload("res://src/client/common/death_words.gd")
const HomeChores := preload("res://src/client/game/home_chores.gd")
const AnimalCard := preload("res://src/client/ui/things/animal_card.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const TeamPage := preload("res://src/client/ui/people/team_page.gd")
const Errands := preload("res://src/client/game/errands.gd")
const ErrandBar := preload("res://src/client/ui/people/errand_bar.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")

const ASK_EVERY := 5.0
const ROW_H := 34
## The picture's room: a thing's is drawn twice as large.
const PICTURE := Vector2(26, 24)
const SMALL := 13
const BAR := Vector2(56, 8)
## The least room of how much of a need is gathered and of what is left, so the bars before them stand on one line.
const GATHERED := 48
const LEFT := 54
## The least room of how far it is, so the needs before it stand on one line.
const FAR := 72
## The least room of the time left, so the bars before it stand on one line.
const TIME := 40
## The parts of the list: [picture, title] each.
const HEADS := {"care": ["warning", "[chores_care]"], "take": ["ready_tick", "[chores_take]"], "soon": ["clock", "[chores_soon]"]}
## What a line says of one and of several.
const NEEDS := {
	"dies": ["[chore_dies]", "[chore_dies_n]"],
	"heal": ["[chore_heal]", "[chore_heal_n]"],
	"food": ["[chore_food]", "[chore_food_n]"],
	"water": ["[chore_water]", "[chore_water_n]"],
	"roof": ["[chore_roof]", "[chore_roof_n]"],
	"dry": ["[chore_dry]", "[chore_dry]"],
	"out": ["[chore_out]", "[chore_out]"],
}

var game
## Called when what it shows changed, to lay the window out again.
var on_layout := Callable()
## Called when a line was tapped, to close the window.
var on_led := Callable()
var _box: VBoxContainer
var _side := false
var _wait := 0.0
## What is shown, to build it again only when that changes.
var _shown := ""
var _rows: Array[Button] = []
## The rows of the needs, as Errands.lines, and the button that adds one.
var needs: Array[Button] = []
var add_button: Button


func _init(g) -> void:
	game = g
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box = Kit.column(8)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(UiStyle.inset(_box, UiStyle.BAR_GAP))
	DragScroll.attach(self)


func _ready() -> void:
	game.home_chores.changed.connect(refresh)
	game.errands.changed.connect(refresh)


## The height the page would take whole.
func full_height() -> float:
	return get_child(0).get_combined_minimum_size().y


func set_side(on: bool) -> void:
	if _side != on:
		_side = on
		refresh()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 and is_visible_in_tree():
		_wait = ASK_EVERY
		game.home_chores.ask()


## The page was opened: the lines are asked for at once.
func opened() -> void:
	_wait = 0.0
	refresh()


## Builds the page again when it is shown and what it shows changed; not under a finger that holds a line.
func refresh() -> void:
	if not is_visible_in_tree():
		return
	var chores = game.home_chores
	if chores.came:
		chores.saw()
	var said: Array = chores.lines.map(func(l: Dictionary) -> Array: return [l.part, l.of, l.id, l.n, words(l), far(l)] + ([l.get("name"), l.get("look")]))
	var errands = game.errands
	var key := str([said, chores.came, _side, Lang.code, errands.lines, errands.lines.map(errands.carried), errands.team()])
	if key == _shown or (_rows + needs).any(func(b: Button) -> bool: return b.is_pressed()):
		return
	_shown = key
	_rows.clear()
	Kit.clear(_box)
	_fill(chores.lines)
	if on_layout.is_valid():
		on_layout.call_deferred()


func _fill(lines: Array) -> void:
	var parts := {}
	for l: Dictionary in lines:
		if not parts.has(l.part):
			parts[l.part] = Kit.column()
			parts[l.part].add_child(Kit.section(HEADS[l.part][0], "", HEADS[l.part][1]))
		_line(parts[l.part], l)
	var left: Control = _box
	var right: Control = _box
	var asked: Array = game.errands.lines
	var many := not asked.is_empty()
	if _side:
		var sides := Kit.row(Kit.COLUMN_GAP)
		_box.add_child(sides)
		left = Kit.column(8)
		right = Kit.column(8)
		for c: Control in [left, right]:
			# Halves: neither column asks for more than the other.
			c.custom_minimum_size.x = 1
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sides.add_child(c)
	_needs(left)
	if lines.is_empty():
		right.add_child(Kit.note("[chores_none]") if game.home_chores.came else Kit.throbber())
	for part: String in HEADS:
		if parts.has(part):
			(right if many or part == "take" else left).add_child(parts[part])


## What the team needs, or the player alone, and the button that adds to it.
func _needs(box: Control) -> void:
	var part := Kit.column()
	box.add_child(part)
	var errands = game.errands
	part.add_child(Kit.section("team" if errands.team() else "log", "", "[errands_team]" if errands.team() else "[errands_own]"))
	needs.clear()
	for l: Dictionary in errands.lines:
		var pic := ItemIcons.of_item(l.item) if l.item != "" else UiStyle.icon("tick" if l.done else "pencil")
		var row := _row(part, pic, Lang.t(HomeChores.Items.title(l.item)) if l.item != "" else l.text,
			game.hud.open_errand.bind(l.id), UiStyle.MUTED if l.done and l.item == "" else UiStyle.INK)
		needs.append(row.get_parent())
		if l.item != "":
			var bar := ErrandBar.new(BAR)
			bar.show_line(l, errands.carried(l))
			row.add_child(bar)
			_end(row, "%d/%d" % [l.need if l.done else l.have, l.need], UiStyle.MUTED, GATHERED)
			_end(row, "[errand_done]" if l.done else Lang.f("[errand_left]", [Errands.left(l)]), UiStyle.GOOD if l.done else UiStyle.ACCENT, LEFT)
		elif l.done:
			_end(row, "[errand_ticked]", UiStyle.GOOD, 0)
		elif errands.team():
			var by := _end(row, l.asks[0][1], UiStyle.MUTED, 0)
			by.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_button = Kit.button("[errand_add]", game.hud.open_errand_ask)
	add_button.icon = UiStyle.icon("plus")
	NewsMarks.watch(add_button, "home/errands")
	part.add_child(add_button)


## Words at the end of row `row`, at least `wide` across.
func _end(row: Control, text: String, ink: Color, wide: float) -> Label:
	var l := UiStyle.label(text, ink)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.custom_minimum_size.x = wide
	row.add_child(l)
	return l


## A line of the page in `box`: its picture and its name on a button that does `action`; the row its other parts go into.
func _row(box: Control, texture: Texture2D, title: String, action: Callable, ink := UiStyle.INK) -> HBoxContainer:
	var b := Kit.button("", action, 0, ROW_H)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(b)
	var row := Kit.row(6)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 5
	row.offset_right = -8
	row.offset_bottom = -2
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var pic := TextureRect.new()
	pic.texture = texture
	pic.custom_minimum_size = PICTURE
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var small: bool = texture != null and maxi(texture.get_width(), texture.get_height()) <= SMALL
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if small else TextureRect.STRETCH_KEEP_CENTERED
	pic.clip_contents = true
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var name_label := UiStyle.label(title, ink)
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	return row


func _line(box: Control, l: Dictionary) -> void:
	var row := _row(box, picture(l), Lang.t(HomeChores.title(l)) + (" ×%d" % l.n if l.n > 1 or l.of != "beast" and l.get("need") != "out" else ""), _lead.bind(l))
	_rows.append(row.get_parent())
	if l.part == "soon":
		var bar := Control.new()
		bar.custom_minimum_size = BAR
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.draw.connect(_draw_bar.bind(bar, clampf(l.share, 0.0, 1.0)))
		row.add_child(bar)
	if l.part != "take":
		var ink := UiStyle.INK if l.part == "soon" else (UiStyle.DANGER if l.need == "dies" else UiStyle.ACCENT)
		var said := UiStyle.label(words(l), ink)
		if l.part == "soon":
			said.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			said.custom_minimum_size.x = TIME
		row.add_child(said)
	if l.part != "soon":
		var away := UiStyle.label(far(l), UiStyle.MUTED)
		away.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		away.custom_minimum_size.x = FAR
		row.add_child(away)


func _draw_bar(bar: Control, share: float) -> void:
	UiStyle.draw_bar(bar, Rect2(Vector2.ZERO, BAR), share, UiStyle.ACCENT)


## What line `l` wants, or in how long it is ready.
static func words(l: Dictionary) -> String:
	match l.part:
		"care":
			var said: String = NEEDS[l.need][0 if l.n == 1 else 1]
			return Lang.f(said, [time(l.get("left", 0.0))]) if l.need == "dies" else said
		"soon":
			return time(l.left)
	return ""


## `days` of the game in few words: whole hours within a day, whole days over that.
static func time(days: float) -> String:
	var hours := ceili(maxf(days, 0.0) * 24.0)
	if hours <= 1:
		return DeathWords.lasts(maxf(days, 1.0 / 1440.0))
	if hours < 24:
		return Lang.f("[h]", [hours])
	var whole := roundi(hours / 24.0)
	return Lang.f(Lang.counted(whole, ["[chore_day_1]", "[chore_day_2]", "[chore_day_5]"]), [whole])


## How far line `l` is and to which side.
func far(l: Dictionary) -> String:
	var me: Vector3 = game.player.position / game.CELL
	return TeamPage.way(Vector2(l.at.x + 0.5 - me.x, l.at.z + 0.5 - me.z), game.CELL)


## The picture of line `l`: the thing's, or the animal's face.
static func picture(l: Dictionary) -> Texture2D:
	if l.of == "beast":
		return AnimalCard.drawn(AiRules.SPECIES[l.id], maxi(0, l.get("look", 0)))
	return ItemIcons.of_item(HomeChores.item_of(l))


## A mark on the screen leads to line `l`, and the window makes room for it.
func _lead(l: Dictionary) -> void:
	game.home_chores.lead(l)
	if on_led.is_valid():
		on_led.call()
