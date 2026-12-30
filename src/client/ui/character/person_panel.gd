extends PanelContainer
## The tab «Персонаж» of the inventory window (plan/mvp.md stage 3, «Решения по
## персонажу»; plan/design/ui.md, «Инвентарь»): the character drawn big in the middle
## (FigurePreview on its stand, in what it wears and its looks, Figure.dressed, with what
## its hands hold, Hands.look, its short shadow to the north-west), turned through the
## eight directions by a finger or the mouse dragged across it, a tap on a half of it or
## the arrows by the stand, as big as on the «Персонаж» tab of a new game (FigureStage);
## round it the slots of what is worn (the head, body, legs and feet down the left, as
## high as they are on the figure, the left hand under them) and of the head's ornament,
## the neck, the wrists, the bag on the back and the right hand down the right, the quiver in the corner of the stand (its number: the arrows in it), in the other corner
## the hanger that opens the list of outfits (`outfits_asked`, OutfitList), a strip of the bag's load along the bottom of the back's slot. Under it
## what acts on the character now (PersonEffects: food, drink, the body, the weather), then the
## skills (Skills, the character's SkillSet), in three columns, each under a section strip; on a wide screen
## (`set_wide`) both beside it, the skills in one column, the figure a little smaller (the window's height is
## short there): bars of a division per level in a panel of their own, a thin line along
## the bottom for the way to the next level. Under the skills of making stands a row of the masteries of the kinds of
## things (Mastery), each a picture and the maker's hallmark. The bar shows the skill alone: what the tool
## in hand does is its own power (the item's chips, FactChips), not divisions of the
## skill, so the two are never mixed (docs/balance/GAME_BALANCE_DESIGN.md,
## «Отображение»); the tooltip tells what the level does to the work (faster, cheaper in
## stamina, one more now and then, a harder blow, longer-lasting things) and which held
## tool the skill paces. A tap on a slot says which with `picked` as the finger lifts
## (on a very short screen the tab scrolls, InventoryWindow): a slot of Inventory.WEAR_SLOTS, or "hand0" /
## "hand1". A tap on a bar, a mastery's cell or a state asks for its hint with `asked` (SKILL and the skill's id, STATE
## and the state's key), which the panel at the window's foot tells (`hint`, PersonHints); the one `told` is lit.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const FigurePreview := preload("res://src/client/ui/character/figure_preview.gd")
const FigureStage := preload("res://src/client/ui/character/figure_stage.gd")
const Figure := preload("res://src/client/view/figures/figure.gd")
const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Mastery := preload("res://src/shared/game/craft/mastery.gd")
const SkillEffects := preload("res://src/client/ui/character/skill_effects.gd")
const FactChips := preload("res://src/client/ui/bag/fact_chips.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Hallmarks := preload("res://src/client/common/hallmarks.gd")
const PersonEffects := preload("res://src/client/ui/character/person_effects.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const Dot := preload("res://src/client/ui/kit/dot.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const PersonHints := preload("res://src/client/ui/character/person_hints.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const TapWell := preload("res://src/client/ui/kit/tap_well.gd")

signal picked(slot: String)
signal asked(what: String)
## The hanger was tapped: the list of outfits is asked for (OutfitList).
signal outfits_asked
## The state told of changed: its time runs, or it is over.
signal told_changed

## What `asked` begins with.
const SKILL := "skill:"
const STATE := "state:"
## An outfit told of (its number): asked for by the list, not by a part of this panel.
const OUTFIT := "outfit:"

## The slots left of the figure, from the top (as high as they are on it), and right of it.
const LEFT := ["head", "body", "legs", "feet", "hand0"]
const RIGHT := ["ornament", "neck", "wrists", "back", "hand1"]
const TITLES := {
	"head": "[head]", "body": "[body]", "legs": "[legs]", "feet": "[feet]", "back": "[bag_on_the_back]",
	"neck": "[neck]", "wrists": "[wrists]", "ornament": "[head_ornament]",
	"quiver": "[quiver]", "hand0": "[left_hand]", "hand1": "[right_hand]",
}
## Room between the slots of a column (the column fits the window of a phone on its side,
## TARGET_SIDE tall), and between the columns and the figure.
const GAP_Y := 3
const GAP_X := 6
## How far the quiver's slot stands off the corner of the figure's frame.
const CORNER := 3
## The side of the hanger, the button of the outfits in the other corner.
const HANGER := 34
## The groups of skills (a skill's `group`), each under its section strip: the group, the
## strip's icon and its title.
const GROUPS := [["gain", "take", "[skills_gain]"], ["make", "hammer", "[skills_make]"], ["body", "person", "[skills_body]"]]
## The columns of skills under the figure and beside it.
const COLUMNS_UNDER := 3
const COLUMNS_BESIDE := 1
## The lines of states the window keeps room for (full_height) under the figure and beside it, where fewer stand in one.
const STATES_UNDER := 2
const STATES_BESIDE := 4
## The least height of the state and the skills under the figure: a short window draws the figure smaller before it.
const SIDE_LEAST := 60
## The room inside the panel's frame, and between the figure and the skills.
const PAD := 4
const SEP := 6
## A skill bar's height (under the figure, and lower beside it: the column as tall as the
## figure's), the fill of the skill's own levels, of what the things held and
## worn add, and of the line of the way to the next level.
const BAR := 14
const BAR_BESIDE := 12
## A mastery's cell: its height, the picture and the hallmark side by side, and one over the other in a narrow column.
const HAND_CELL := 18
const HAND_CELL_TALL := 31
const BAR_FILL := Color("#6b4a2f")
const NEXT_FILL := Color("#d9b45a")

var game
var slot := 40
## The slot chosen in the window ("" for none), lit.
var chosen := "":
	set(v):
		chosen = v
		refresh()
## The skill or the state the window tells about (as `asked` gives it, "" for none), lit.
var told := "":
	set(v):
		if v == told:
			return
		told = v
		if effects != null:
			effects.chosen = v.trim_prefix(STATE) if v.begins_with(STATE) else ""
		for bar: Control in _bars:
			bar.queue_redraw()
var preview: FigurePreview
## The hanger in the corner of the figure's frame: lit while what is worn is one of the outfits.
var hanger: Button
var _stage: FigureStage
var _layout: BoxContainer
var _columns: Array[VBoxContainer] = []
var _cells := {}
## The column after the figure: what acts on the character (PersonEffects), then the skills.
var _side: VBoxContainer
## The side column's own scroll: the figure and its slots stand still and only the state and
## the skills scroll, beside it in its height (the user's pick, 2026-12-13) or under it in
## the room the window leaves (the user's ask, 2026-12-27).
var _side_scroll: ScrollContainer
var _side_drag: DragScroll
var effects: PersonEffects
## The section strips over the state and the skills, lit while their hints are new.
var _strips: Array[Control] = []
var _grids := {}
## The groups' parts (a section strip and a well of bars), by group, each shown once a skill stands in it.
var _parts := {}
## The masteries of the kinds of things (Mastery), a row of cells under the skills of making (_draw_hand).
var _hands: HBoxContainer
var _bars := []
## The tool held of each skill's work: role -> the thing's id (named in the tooltip).
var _tool := {}
## The hands the figure was last given, "left|right|hand in use" (see _hold).
var _held := ""


func _init(g) -> void:
	game = g


func _ready() -> void:
	var frame := UiStyle.well()
	add_theme_stylebox_override("panel", _padded(frame, PAD))
	_layout = BoxContainer.new()
	_layout.vertical = true
	_layout.add_theme_constant_override("separation", SEP)
	add_child(_layout)
	# The figure in the middle, the slots in a column on each side of it.
	var figure := HBoxContainer.new()
	figure.alignment = BoxContainer.ALIGNMENT_CENTER
	figure.add_theme_constant_override("separation", GAP_X)
	_layout.add_child(figure)
	var left := _column(LEFT)
	figure.add_child(left)
	# The figure as big as on the «Персонаж» tab of a new game (FigureStage).
	_stage = FigureStage.new()
	figure.add_child(_stage)
	preview = _stage.preview
	# The quiver stands with no other: in the upper corner of the figure's own frame.
	var corner := _cell_of("quiver")
	preview.add_child(corner)
	corner.set_anchors_preset(Control.PRESET_TOP_RIGHT, true)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.offset_left = -CORNER
	corner.offset_right = -CORNER
	corner.offset_top = CORNER
	corner.offset_bottom = CORNER
	hanger = TabRow.icon_button(UiStyle.icon("hanger"), "[outfits]", func() -> void: outfits_asked.emit())
	hanger.custom_minimum_size = Vector2(HANGER, HANGER)
	hanger.position = Vector2(CORNER, CORNER)
	preview.add_child(hanger)
	figure.add_child(_column(RIGHT))
	# What acts on the character, then the skills in a panel of their own, columns of bars,
	# each under its section strip.
	_side_scroll = ScrollContainer.new()
	_side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_layout.add_child(_side_scroll)
	_side_drag = DragScroll.attach(_side_scroll)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", SEP)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side_scroll.add_child(_side)
	effects = PersonEffects.new(game)
	effects.picked.connect(func(key: String) -> void: _ask(STATE + key))
	effects.changed.connect(func() -> void:
		if told.begins_with(STATE):
			told_changed.emit())
	_side.add_child(effects)
	_strips.append(effects.strip)
	var well := _padded(UiStyle.well(), 3)
	for group: Array in GROUPS:
		var part := VBoxContainer.new()
		part.add_theme_constant_override("separation", 2)
		_side.add_child(part)
		_strips.append(Kit.section(group[1], group[2], group[2]))
		part.add_child(_strips[-1])
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", well)
		part.add_child(box)
		var grid := GridContainer.new()
		grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_theme_constant_override("h_separation", 2)
		grid.add_theme_constant_override("v_separation", 2)
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rows := VBoxContainer.new()
		rows.add_theme_constant_override("separation", 3)
		rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(rows)
		rows.add_child(grid)
		if group[0] == "make":
			_hands = HBoxContainer.new()
			_hands.add_theme_constant_override("separation", 2)
			_hands.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rows.add_child(_hands)
		_grids[group[0]] = grid
		_parts[group[0]] = part
		part.visible = false
	# The bars and the masteries' cells in the skills' order (so `_bars[i]` is `Skills.ALL[i]`), each in its group.
	var masters := false
	for sk: Dictionary in Skills.ALL:
		var hand := Skills.is_hand(sk)
		var bar := TapWell.new()
		bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.tapped.connect(_ask.bind(SKILL + str(sk.id)))
		if hand:
			# A mastery nothing in this world belongs to has no cell to show.
			var thing := Mastery.sample(sk)
			bar.visible = thing != ""
			masters = masters or bar.visible
			bar.draw.connect(_draw_hand.bind(bar, sk, thing))
		else:
			bar.draw.connect(_draw_bar.bind(bar, sk))
		(_hands if hand else _grids[sk.group]).add_child(bar)
		if bar.visible:
			_parts["make" if hand else sk.group].visible = true
		_bars.append(bar)
	_hands.visible = masters
	var skills = game.character.skills
	skills.changed.connect(_on_skills)
	set_wide(false)
	set_slot(slot)


## A tap on a bar or a state: not one that scrolled the column beside the figure (the window asks its own scroll).
func _ask(what: String) -> void:
	if _side_drag == null or _side_drag.take_tap():
		asked.emit(what)


## Whether what the window tells about is still there: a skill always is, a state passes.
func lasts() -> bool:
	if told.begins_with(OUTFIT):
		return outfit() < game.character.outfit_count()
	return told.begins_with(SKILL) or not effects.state(told.trim_prefix(STATE)).is_empty()


## The number of the outfit told of, -1 for none.
func outfit() -> int:
	return int(told.trim_prefix(OUTFIT)) if told.begins_with(OUTFIT) else -1


## What the window tells about `told` while it `lasts` (PersonHints).
func hint() -> Dictionary:
	if told.begins_with(OUTFIT):
		return PersonHints.outfit(game, outfit())
	if told.begins_with(SKILL):
		return PersonHints.skill(game, Skills.BY_ID[told.trim_prefix(SKILL)])
	return PersonHints.state(game, effects.state(told.trim_prefix(STATE)))


## A copy of `box` (shared, UiStyle.well) with `pad` inside.
static func _padded(box: StyleBox, pad: int) -> StyleBox:
	var b: StyleBox = box.duplicate()
	b.set_content_margin_all(pad)
	return b


## A column of the slots `keys`, top down.
func _column(keys: Array) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", GAP_Y)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for k: String in keys:
		col.add_child(_cell_of(k))
	_columns.append(col)
	return col


## The slot of the figure `k`, kept in `_cells`.
func _cell_of(k: String) -> Control:
	var s = HotbarSlot.new(slot)
	s.on_release = true
	s.pressed.connect(func() -> void: picked.emit(k))
	s.tooltip_text = TITLES[k]
	_cells[k] = s
	return s


## Skill bar `bar` of skill `sk`: its name inside, a division of its `levels` filled for
## each level learned; along the bottom a line of the way to the next level.
func _draw_bar(bar: Control, sk: Dictionary) -> void:
	var skills = game.character.skills
	var level: int = skills.level(sk.id)
	var segments: int = sk.levels
	var r := Rect2(Vector2.ZERO, bar.size)
	var inner := r.grow(-1)
	bar.draw_rect(r, UiStyle.ACCENT if told == SKILL + str(sk.id) else UiStyle.EDGE)
	bar.draw_rect(inner, UiStyle.WELL)
	var step := inner.size.x / segments
	for i in mini(level, segments):
		# Each division apart by a pixel of the well.
		var x0 := inner.position.x + roundf(i * step)
		var x1 := inner.position.x + roundf((i + 1) * step) - (1.0 if i < segments - 1 else 0.0)
		bar.draw_rect(Rect2(x0, inner.position.y, x1 - x0, inner.size.y), BAR_FILL)
	if level < segments:
		var w := roundf(inner.size.x * skills.progress(sk.id))
		if w > 0.0:
			bar.draw_rect(Rect2(inner.position.x, inner.end.y - 1.0, w, 1.0), NEXT_FILL)
	var title: String = sk.title
	var font := UiStyle.font()
	var fs := UiStyle.FONT_SIZE
	var y := floorf((r.size.y - font.get_height(fs)) * 0.5) + font.get_ascent(fs)
	# A name longer than the bar (some languages) is cut with a dot.
	var shown := Lang.t(title)
	var room := r.size.x - 6.0
	if UiStyle.text_width(shown, fs, font) > room:
		while shown.length() > 1 and UiStyle.text_width(shown + ".", fs, font) > room:
			shown = shown.left(-1)
		shown += "."
	bar.draw_string(font, Vector2(4, y), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiStyle.INK)


## Cell `cell` of mastery `sk` (Mastery): the picture of its kind of things, `thing` (Mastery.sample), beside the hallmark
## the hand puts on them, an empty one while it has none; along the bottom a line of the way to the next.
func _draw_hand(cell: Control, sk: Dictionary, thing: String) -> void:
	var skills = game.character.skills
	var level: int = skills.level(sk.id)
	var r := Rect2(Vector2.ZERO, cell.size)
	var inner := r.grow(-1)
	cell.draw_rect(r, UiStyle.ACCENT if told == SKILL + str(sk.id) else UiStyle.EDGE)
	cell.draw_rect(inner, UiStyle.WELL)
	# Side by side, or in a cell higher than wide one over the other.
	var side := 12.0
	var next := Vector2(0.0, side + 2.0) if r.size.y > r.size.x else Vector2(side + 4.0, 0.0)
	var at := ((r.size - next - Vector2(side, side)) * 0.5).floor()
	var pic := ItemIcons.of_item(thing)
	if pic != null:
		cell.draw_texture_rect(pic, Rect2(at, Vector2(side, side)), false)
	cell.draw_texture(Hallmarks.icon(level), at + next)
	if level < sk.levels:
		var w := roundf(inner.size.x * skills.progress(sk.id))
		if w > 0.0:
			cell.draw_rect(Rect2(inner.position.x, inner.end.y - 1.0, w, 1.0), NEXT_FILL)


## The figure's right hand (the benchmark's taps, Benchmark._click), null before it is built.
func hand_cell() -> Control:
	return cell("hand1")


## The cell of slot `k` (of TITLES), null before it is built.
func cell(k: String) -> Control:
	return _cells.get(k)


## Lays the figure out for slots `side` UI pixels large.
func set_slot(side: int) -> void:
	slot = side
	for c: Control in _cells.values():
		c.custom_minimum_size = Vector2(slot, slot)


## The skills beside the figure (`wide`, a screen wider than tall), or under it; the
## figure as large as it is drawn there.
func set_wide(wide: bool) -> void:
	if _layout == null:
		return
	_layout.vertical = not wide
	for grid: GridContainer in _grids.values():
		grid.columns = COLUMNS_BESIDE if wide else COLUMNS_UNDER
		grid.add_theme_constant_override("v_separation", 1 if wide else 2)
	for bar: Control in _bars:
		if bar.get_parent() == _hands:
			bar.custom_minimum_size.y = HAND_CELL_TALL if wide else HAND_CELL
		else:
			bar.custom_minimum_size.y = BAR_BESIDE if wide else BAR
	_side_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Under the figure the column takes all the height the figure leaves.
	_side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.set_wide(wide)


## The side column's height (it scrolls what does not fit; InventoryWindow.layout gives it the room
## the window has): beside the figure any, under it no less than SIDE_LEAST.
func side_height(h: float) -> void:
	if _side_scroll != null:
		_side_scroll.custom_minimum_size.y = maxf(minf(SIDE_LEAST, side_full()) if _layout.vertical else 0.0, h)


## The height the side column would take to show all it holds.
func side_full() -> float:
	return _side.get_combined_minimum_size().y if _side != null else 0.0


## The height the tab takes whole, with room for a usual number of states and not for those of the moment, so the window,
## as tall as this tab on every tab (InventoryWindow.whole_tall), does not change its height as they come and go.
func full_height() -> float:
	if _layout == null:
		return 0.0
	var beside := not _layout.vertical
	var side := side_full() - effects.get_combined_minimum_size().y + effects.tall(STATES_BESIDE if beside else STATES_UNDER)
	var figure := maxf(_stage.get_combined_minimum_size().y, _columns[0].get_combined_minimum_size().y)
	return 2 * PAD + (maxf(figure, side) if beside else figure + SEP + side)


## The figure drawn a step smaller, the window having no room for it; whether it could be
## (not when the slots beside it are as tall: a smaller figure saves no room then).
func shrink() -> bool:
	if _stage == null or _stage.get_combined_minimum_size().y <= _columns[0].get_combined_minimum_size().y:
		return false
	return _stage.shrink()


## The hands followed while the tab shows, as Hands.update follows them for the world's
## figure: the hand in use changed, or a hand emptied as its last thing is used up,
## refreshes no bag.
func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_hold()


## The figure given what the hands hold (Controls.hands, Hands.look) when they change.
func _hold() -> void:
	var c = game.controls
	var key := "%s|%s|%d" % [c.hands[0], c.hands[1], c.active]
	if key == _held:
		return
	_held = key
	preview.hold(game.hands.look(c.hands[0]), game.hands.look(c.hands[1]), "left" if c.active == 0 else "right")


## What is worn and held now, the chosen slot lit; the bag's slots on its tooltip.
func refresh() -> void:
	if _layout == null or not is_inside_tree():
		return
	var inv = game.character.inventory
	# The figure in what it wears and its looks, with what its hands hold, as in the world
	# (Hands.update).
	var looks: Dictionary = game.character.looks
	preview.dress(Figure.dressed(inv.gear_shown(), looks))
	_hold()
	preview.paint(looks, inv.gear, inv.gear_dye)
	for s: Control in _strips:
		NewsMarks.paint(s, "figure/hints", "fill")
	# The slots are lit while the lists they open when held are new.
	var news := NewsMarks.kind("figure/slots")
	for k: String in TITLES:
		var c = _cells[k]
		Dot.light(c, news)
		c.selected = k == chosen
		c.icon_size = Vector2(24, 24)
		c.number = ""
		c.fade = 1.0
		c.grade = -1
		if k.begins_with("hand"):
			var h := int(k.right(1))
			var id: String = game.controls.hands[h]
			c.texture = ItemIcons.of_item(id) if id != "" else ItemIcons.picture("hand_left" if h == 0 else "hand")
			c.inactive = FactChips.unarmed(inv, id)
			c.tag = "[l]" if h == 0 else "[r]"
			c.key = "•" if game.controls.active == h else ""
			continue
		var worn: String = inv.gear.get(k, "")
		c.inactive = false
		c.tag = ""
		c.key = ""
		if worn != "":
			c.texture = ItemIcons.dyed(worn, inv.gear_dye[k]) if inv.gear_dye.has(k) else ItemIcons.of_item(worn)
			# What is worn has left the bag: its quality is shown here, as on a bag's cell.
			c.grade = Quality.grade(inv.gear_quality()[k])
		else:
			# The picture of what goes there (on the back, the bag the character always has),
			# grey and faint.
			c.texture = ItemIcons.picture("slot_" + k)
			c.fade = 0.6
	var on: bool = game.character.wears_outfit()
	TabRow.light(hanger, on)
	TabRow.dark_icon(hanger, on)
	NewsMarks.paint(hanger, "figure/outfits")
	var shots := 0
	for s in inv.quiver.slots if inv.quiver != null else []:
		shots += s[1] if s != null else 0
	_cells.quiver.number = str(shots) if inv.quiver != null else ""
	# Under the bag, a strip of its load, as a bag's in a slot; red past the limit.
	var share: float = inv.load_share()
	var back = _cells.back
	back.fill = clampf(share, 0.0, 1.0)
	back.strip = HotbarSlot.STRIP_BAG
	back.fill_color = UiStyle.DANGER if share > 1.0 else Color(0, 0, 0, 0)
	var taken := 0
	for s in inv.slots:
		if s != null:
			taken += 1
	back.tooltip_text = Lang.f("[bag_slots_of_taken_of]", [inv.base,
		(Lang.f("[more]", [Lang.t(Items.title(inv.gear.back)), Items.bag_slots(inv.gear.back)])) if inv.gear.has("back") else "",
		taken, inv.slots.size(), inv.weight(), inv.weight_limit])
	_show_skills(inv)
	effects.refresh()


## The skills changed: the bars drawn again with their tooltips.
func _on_skills() -> void:
	if _layout != null and is_inside_tree():
		_show_skills(game.character.inventory)
		if told.begins_with(SKILL):
			told_changed.emit()


## The bars drawn again, each with a short hint of its own: the level and the way to the next, what the level does to the
## work (SkillEffects), the tool in hand that the skill paces, named, and that it fades. The window tells more (`hint`).
func _show_skills(inv) -> void:
	_tool.clear()
	for id: String in [game.controls.hands[0], game.controls.hands[1]]:
		if id == "" or FactChips.unarmed(inv, id):
			continue
		var role := Tools.role_of(id)
		if role != "" and not _tool.has(role):
			_tool[role] = id
	var skills = game.character.skills
	for i in mini(_bars.size(), Skills.ALL.size()):
		var sk: Dictionary = Skills.ALL[i]
		var level: int = skills.level(sk.id)
		var text := Lang.f("[level_of_n2]", [sk.title, level, sk.levels])
		if Skills.is_hand(sk):
			# A mastery by the hallmark it gives, «Tools: bronze hallmark», then its level.
			text = Lang.f("[hallmark_of]", [sk.title, Hallmarks.title(level)]) + "\n" + Lang.f("[level_of]", [level, sk.levels])
		if level < sk.levels:
			text += Lang.f("[to_the_next]", [floori(skills.progress(sk.id) * 100.0)])
		text += SkillEffects.lines(sk, level)
		if _tool.has(sk.role):
			text += Lang.f("[in_hand]", [Lang.t(Items.title(_tool[sk.role]))])
		var fades := PersonHints.fading(skills, sk)
		if fades != "":
			text += "\n" + fades
		_bars[i].tooltip_text = text
		_bars[i].queue_redraw()
