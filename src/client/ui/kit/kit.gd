extends RefCounted
## The UI kit (decision of 2026-11-11, option Б): the ready pieces every window of the
## game is built from, so a new window is put together, not drawn anew. All static.
## Pieces: a window's title, a caption, a note; a window's button (plain, accent), a
## square button with an icon, a framed one of the game's screen, a switch (switch.gd); a text
## field and a box of several lines; a column and a row; a list that scrolls (by finger too) with the settings'
## insets; the big touch buttons' looks and a colour swatch; a paper tag, a balloon, a key's
## cap and a picture among words. With them: KitWindow (window.gd, a window over a shade of
## the screen), TwoTap (two_tap.gd, a button that asks first), ChoiceRows (choice_rows.gd,
## rows «name ‹ value ›»), SlotStrip (slot_strip.gd, cells between arrows: the hotbar, the
## build and farming palettes), FadingList (fading_list.gd, lines that come and go: the
## toasts, the chat, the server's notices) and Callouts (callouts.gd, words at the controls
## of the darkened screen). «Тестирование» → «Отладка» → «Витрина интерфейса» shows them
## all; a new piece goes there too (docs/systems/ui.md).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const TextField := preload("res://src/client/ui/kit/text_field.gd")
const Switch := preload("res://src/client/ui/kit/switch.gd")
const WordsEdge := preload("res://src/client/ui/kit/words_edge.gd")
const Dot := preload("res://src/client/ui/kit/dot.gd")
const Throbber := preload("res://src/client/ui/kit/throbber.gd")

## The height of a window's buttons and tabs, in UI pixels.
const BUTTON_H := 30
## A text field's height.
const FIELD_H := 26
## Letters a field takes that names no bound of its own: anything typed fits, a page pasted by mistake does not.
const FIELD_MOST := 512
## The room in a paper tag round its words (`paper`), and between its parts.
const PAPER_PAD := Vector4(7, 5, 7, 6)
const PAPER_GAP := 6
## The room round a page of words (`sheet`).
const SHEET_PAD := Vector4(12, 11, 12, 12)
## The least from a balloon's end to the middle of its tail (`point_tail`).
const TAIL_ROOM := 12
## The least a key's cap is wide and tall (`key_cap`).
const CAP := Vector2(19, 18)
## A square button's side (the rows' arrows, the trash).
const SQUARE := 32
## The share of a portrait screen's height a window's panel stands at most (user
## 2026-12-01: two thirds): a window that is longer scrolls inside that height, so the
## windows do not jump in height from one to the next. A landscape screen gives its whole
## height.
const WINDOW_SHARE := 2.0 / 3.0
## The windows' two widths (user 2026-12-15, «Две ширины, меню узкие»): every window is
## `WIDTH` wide, and a window of two parts (two columns of settings, the book's list and
## card, the bag's page and its side panel, the editors, the music window) `WIDTH_DOUBLE`
## on a landscape screen with room for it (`double_fits`). The pause menu and the main
## menu stay narrow columns of buttons.
## A row across a window: the settings' row (name 150, value 112, two arrows, gaps).
const ROW := 332
## The room between two columns of rows.
const COLUMN_GAP := 16
## A list's room beside its rows: BAR_GAP on each side and the scroll bar.
const BAR_ROOM := UiStyle.SCROLL_BAR + 2 * UiStyle.BAR_GAP
## A window's column, inside the panel's padding: one column of rows and a list's room.
const WIDTH := ROW + BAR_ROOM
## A window of two parts on a landscape screen: two columns of rows, the gap between them
## and a list's room.
const WIDTH_DOUBLE := 2 * ROW + COLUMN_GAP + BAR_ROOM


## Whether a window of two parts stands `WIDTH_DOUBLE` wide on a screen `screen` UI pixels
## large: on a landscape screen with room for it and the window's `margin` on each side.
static func double_fits(screen: Vector2, margin := 8.0) -> bool:
	return screen.x > screen.y and screen.x - 2 * margin - UiStyle.PAD.x - UiStyle.PAD.z >= WIDTH_DOUBLE


## A window's column on screen `screen`: `WIDTH_DOUBLE` for a window of two parts
## (`double`) where it fits, else `WIDTH`; never wider than the screen less the margins.
static func window_width(screen: Vector2, double := false, margin := 8.0) -> float:
	var w := float(WIDTH_DOUBLE if double and double_fits(screen, margin) else WIDTH)
	return minf(w, screen.x - 2 * margin - UiStyle.PAD.x - UiStyle.PAD.z)


## The share of its size a window drawn smaller gives up, at most, to keep whole pixels (`shrink`).
const WHOLE_COST := 0.15


## The scale something `wide` UI pixels wide is drawn at where only `room` are for it: 1 where it
## fits; smaller where it does not, so its rows and cells keep the kit's widths and nothing stands
## past the screen's edges (a phone held upright with a large interface has fewer UI pixels across
## than a window takes: 300 and 240 of 367). `up` is how many screen pixels a UI pixel of its parent
## takes (`up_of`): where a whole number of them for a pixel of what is drawn costs no more than
## WHOLE_COST of its size, it is taken, so no line of a letter is thicker than the next.
static func shrink(wide: float, room: float, up := 1.0) -> float:
	if wide <= room or wide <= 0.0:
		return 1.0
	var k := maxf(room, 1.0) / wide
	# As good as whole counts as whole: 2.99 for 3.
	var whole := floorf(k * up + 0.02) / up
	return whole if whole >= k * (1.0 - WHOLE_COST) else k


## The scale a window whose column is `column` wide is drawn at on a screen `across` UI pixels wide, its
## frame's padding and `margin` on each side counted (`shrink`).
static func window_shrink(column: float, across: float, up := 1.0, margin := 8.0) -> float:
	return shrink(column + UiStyle.PAD.x + UiStyle.PAD.z + 2 * margin, across, up)


## Panel `p`, in no container, as small as its parts, and drawn smaller where only `room` UI pixels are
## for it (`shrink`); how large it then stands.
static func fit_panel(p: Control, room: Vector2) -> Vector2:
	p.reset_size()
	var up := up_of(p.get_parent() as CanvasItem)
	p.scale = Vector2.ONE * minf(shrink(p.size.x, room.x, up), shrink(p.size.y, room.y, up))
	return p.size * p.scale


## How many screen pixels a UI pixel of `c` takes (its own scale and its parents').
static func up_of(c: CanvasItem) -> float:
	return c.get_global_transform().get_scale().x if c != null else 1.0


## Where control `c` stands on the canvas; Rect2() once it is gone or out of sight.
static func place_of(c: Variant) -> Rect2:
	return c.get_global_transform() * Rect2(Vector2.ZERO, c.size) if is_instance_valid(c) and c.is_visible_in_tree() else Rect2()


## The tallest any window's panel stands on a screen `screen` UI pixels large (the room
## kept round it aside).
static func window_tall(screen: Vector2) -> float:
	return floorf(screen.y * WINDOW_SHARE) if screen.y > screen.x else screen.y


## The screen `screen` as a window lays itself out for it: as tall as the panel may stand
## (window_tall) and the window's `margin` above and below it, so every window sized by the
## screen's height stops at the same height. The panel is centred on the real screen.
static func window_screen(screen: Vector2, margin := 8.0) -> Vector2:
	return Vector2(screen.x, minf(screen.y, window_tall(screen) + 2 * margin))


## A window's title: big, amber, centred.
static func title(text: String) -> Label:
	var l := UiStyle.label(text, UiStyle.ACCENT)
	l.add_theme_font_size_override("font_size", UiStyle.FONT_SIZE_BIG)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## A muted line naming what follows (a field's name, «Недавние»).
static func caption(text: String) -> Label:
	return UiStyle.label(text, UiStyle.MUTED)


## Muted text wrapped at `width` (none: as wide as its parent lets it).
static func note(text: String, width := 0.0, color := UiStyle.MUTED) -> Label:
	var l := UiStyle.label(text, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	if width <= 0.0:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## A window's button doing `action`, `width` × `height` at least (width 0: as its text).
static func button(text: String, action := Callable(), width := 0.0, height := BUTTON_H) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(width, height)
	if action.is_valid():
		b.pressed.connect(action)
	return b


## The button to press (amber, dark text): «Создать мир», «Подключиться», «Сохранить».
## In a row of buttons it is the last, on the right; «Назад», «Отмена» and the other helpers
## stand left of it (the owner's rule, 2026-12-20; docs/systems/ui/kit.md «Rows of buttons»).
static func accent_button(text: String, action := Callable(), width := 0.0, height := BUTTON_H) -> Button:
	var b := button(text, action, width, height)
	UiStyle.accent(b)
	return b


## The button to press when what it does changes the player's team («Принять» an invitation): as
## `accent_button`, in the team's green (UiStyle.team).
static func team_button(text: String, action := Callable(), width := 0.0, height := BUTTON_H) -> Button:
	var b := button(text, action, width, height)
	UiStyle.team(b)
	return b


## The button to press when it begins a duel («Принять» a challenge): as `accent_button`, in a duel's
## burgundy with gold letters (UiStyle.duel).
static func duel_button(text: String, action := Callable(), width := 0.0, height := BUTTON_H) -> Button:
	var b := button(text, action, width, height)
	UiStyle.duel(b)
	return b


## The arrow of a button that leads on (`leads`): the room to its right, as the words keep on their left, and how
## much of the words' colour it takes, so that they come first.
const LEAD_ROOM := 10
const LEAD_ALPHA := 0.6


## Gives button `b` of a menu the arrow «>» at its right end: a press leads to another page in the same panel or
## window («Одиночная игра», «Клавиши» of the settings). One that opens a window («Настройки» of the main menu),
## acts at once («Выход») or goes back has none (the user 2026-12-22; docs/systems/ui/kit.md «The arrow»).
## Drawn over the face, so the words keep their place, in their colour in every state. Returns `b`.
static func leads(b: Button) -> Button:
	b.draw.connect(_draw_lead.bind(b))
	return b


static func _draw_lead(b: Button) -> void:
	var word := "font_color"
	match b.get_draw_mode():
		BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED:
			word = "font_pressed_color"
		BaseButton.DRAW_HOVER:
			word = "font_hover_color"
		BaseButton.DRAW_DISABLED:
			word = "font_disabled_color"
	var c := b.get_theme_color(word)
	# The picture is drawn in INK: tinted by what is left to the words' colour.
	c = Color(c.r / UiStyle.INK.r, c.g / UiStyle.INK.g, c.b / UiStyle.INK.b, c.a * LEAD_ALPHA)
	var pic := UiStyle.icon("next")
	# In the middle of the face, where the words are: between the frame's own margins.
	var box := b.get_theme_stylebox("normal")
	var top := box.get_margin(SIDE_TOP)
	var high := b.size.y - top - box.get_margin(SIDE_BOTTOM)
	b.draw_texture(pic, Vector2(b.size.x - LEAD_ROOM - pic.get_width(), floorf(top + (high - pic.get_height()) * 0.5)), c)


## A square button with icon `icon` (a name of UiStyle.ICONS or a texture) and tooltip `tip`.
static func icon_button(icon: Variant, tip: String, action := Callable(), side := SQUARE) -> Button:
	var b := button("", action, side, side)
	b.icon = UiStyle.icon(icon) if icon is String else icon
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = tip
	return b


## The lower buttons of a window with a list in one line (the owner's pick, 2027-01-02): `acts`, [icon, hint, action] each, as
## joined squares on the left, and `main` in the rest of it, its words in two lines where they are long. The hint begins with the
## act's name (`named`): the button has no words, a finger held on it or the pointer tells them. The squares are the children of
## the row's first child, in order.
static func acts_row(acts: Array, main: Button) -> HBoxContainer:
	var line := row(6)
	var joined := TabRow.split(acts.map(func(a: Array) -> Array: return [UiStyle.icon(a[0]), a[1], a[2]]))
	for b: Button in joined.get_children():
		b.custom_minimum_size = Vector2(main.custom_minimum_size.y, main.custom_minimum_size.y)
	line.add_child(joined)
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_child(main)
	return line


## The hint of a button with an icon alone: its name and under it what it does (keys or words).
static func named(title: String, about: String) -> String:
	return Lang.t(title) + "\n" + Lang.t(about)


## A button in the corner of a window's or a menu's head: the arrow «Назад» on the left, the cross on the right.
static func head_button(icon: String, tip: String, action := Callable()) -> Button:
	var b := TabRow.icon_button(UiStyle.icon(icon), tip, action)
	b.custom_minimum_size = Vector2(BUTTON_H, BUTTON_H)
	return b


## A button of the game's screen in a panel's frame (the HUD's top buttons, the
## hotbar's arrows): icon `icon` (a name or a texture, none for ""), `size` large.
static func framed_button(icon: Variant, tip: String, action := Callable(), size := Vector2(40, 40)) -> Button:
	var b := button("", action, size.x, size.y)
	if not (icon is String and icon == ""):
		b.icon = UiStyle.icon(icon) if icon is String else icon
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = tip
	b.add_theme_stylebox_override("normal", UiStyle.panel())
	b.add_theme_stylebox_override("hover", UiStyle.panel())
	return b


## A switch (switch.gd: a pixel pill with a round knob, amber when on) with `text` left of it, on
## when `on` («Доступ из интернета»). Every setting that is only on or off is one: the
## rows «name ‹ value ›» make one of a row whose values are «выкл | вкл» (ChoiceRows).
static func check(text: String, on := false, width := 0.0, height := BUTTON_H) -> Switch:
	var c := Switch.new(text, on)
	c.custom_minimum_size = Vector2(width, height)
	return c


## The game's text field: `hint` while empty, at most `most` letters (0: FIELD_MOST), the
## caret and the web's tab switch of TextField.fit.
static func field(hint := "", width := 0.0, most := 0, height := FIELD_H) -> LineEdit:
	var f := LineEdit.new()
	f.placeholder_text = hint
	f.max_length = most if most > 0 else FIELD_MOST
	f.custom_minimum_size = Vector2(width, height)
	if width <= 0.0:
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	TextField.fit(f)
	return f


## A field of several lines, `width` × `height`, for words of the player's own (never read as a key): framed as `field`
## is, its lines wrapped, `hint` (in words) while empty, `most` the letters kept of it (TextBox). It stands in a list:
## TextField.fit_box.
static func text_box(hint: String, width: float, height: float, most: int) -> TextEdit:
	# Loaded as it is needed: the menu has no such box (ui_test, _test_start_alone).
	var b: TextEdit = load("res://src/client/ui/kit/text_box.gd").new(most)
	b.placeholder_text = hint
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	b.custom_minimum_size = Vector2(width, height)
	for state in ["normal", "focus", "read_only"]:
		b.add_theme_stylebox_override(state, UiStyle.field(state == "focus"))
	b.add_theme_color_override("font_color", UiStyle.INK)
	b.add_theme_color_override("font_placeholder_color", Color(UiStyle.MUTED, 0.6))
	return TextField.fit_box(b)


## Gives text `l` the room a list's rows keep from their sides (UiStyle.BAR_GAP), so
## words never stand closer to a window's frame than a row's name does. A window of the
## kit (window.gd) gives it to every text of its column by itself (WordsEdge); a text inside
## an inset list (UiStyle.inset) has that room already.
static func text_room(l: Label) -> void:
	WordsEdge.room(l)


## Holds the column `box` that fills a panel made by hand to the words' edge (WordsEdge), and gives it back.
static func words_edge(box: Container) -> Container:
	WordsEdge.keep(box, true, true, true)
	return box


## Looks anew at what the panel `box` fills begins and ends with (WordsEdge.ends_of), before it is measured.
static func words_ends(box: Container) -> void:
	WordsEdge.ends_of(box)


## Things one under another, `gap` apart.
static func column(gap := 4) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", gap)
	return c


## Things side by side, `gap` apart.
static func row(gap := 4) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	return r


## Takes everything out of `box` for it to be filled anew: at once, as what is only freed keeps its room till the frame ends.
static func clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


## The height of a section strip (`section`).
const SECTION_H := 14


## A strip between groups: a pale line across with a picture in its middle (an icon's
## name of UiStyle.ICONS, or a texture) and `text` beside it if given, `tip` on hover.
## It parts the bag from a chest in the inventory and the sections of the settings.
static func section(icon: Variant, tip := "", text := "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size.y = SECTION_H
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.tooltip_text = tip
	row.add_child(_section_bar())
	var pic := TextureRect.new()
	pic.texture = UiStyle.icon(icon) if icon is String else icon
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(pic)
	if text != "":
		var l := UiStyle.label(text, UiStyle.MUTED)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(l)
	row.add_child(_section_bar())
	return row


## A picture among words: icon `icon` (a name of UiStyle.ICONS, or a texture) at its own size.
static func picture(icon: Variant) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = UiStyle.icon(icon) if icon is String else icon
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


## A key's cap with the key's name `text` on it (Keys.names), cream and `side` pixels wide at least; `flat`: a plain
## scrap as tall as the letters, for a line that must stay thin (ActionTip).
static func key_cap(text: String, side := 0.0, flat := false) -> PanelContainer:
	var cap := PanelContainer.new()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var room := Vector4(2, 1, 2, 1) if flat else Vector4(6, 4, 5, 6)
	var box: StyleBox
	if flat:
		box = StyleBoxFlat.new()
		(box as StyleBoxFlat).bg_color = UiStyle.INK
	else:
		box = UiStyle.button_in("normal", UiStyle.INK).duplicate()
		cap.custom_minimum_size = Vector2(maxf(side, CAP.x), maxf(side, CAP.y))
	box.content_margin_left = room.x
	box.content_margin_top = room.y
	box.content_margin_right = room.z
	box.content_margin_bottom = room.w
	cap.add_theme_stylebox_override("panel", box)
	var l := UiStyle.label(text, UiStyle.DARK_INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap.add_child(l)
	return cap


## A paper tag: a cream scrap in a dark edge (the speech balloon's frame), its `parts` side by side: a control (a
## key's cap, a `picture`) or a text, broken into at most `lines` lines as even as its words allow. It says what
## a thing of the screen does (Callouts).
static func paper(parts: Array, lines := 1) -> PanelContainer:
	var r := row(PAPER_GAP)
	for part: Variant in parts:
		if part is Control:
			r.add_child(part)
			continue
		var l := UiStyle.label(UiStyle.text_balanced(part, lines), UiStyle.DARK_INK)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("line_spacing", 3)
		r.add_child(l)
	return sheet(r, PAPER_PAD)


## A sheet of the same paper with `content` on it, `pad` round it: a page of words (a server's rules, ServerCard). Its
## letters are DARK_INK, the faded ones PAPER_FADED.
static func sheet(content: Control, pad := SHEET_PAD) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UiStyle.balloon(UiStyle.INK, UiStyle.EDGE, pad))
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(content)
	return p


## A `paper` with a tail under its middle, whose tip points at what is spoken of (or at who speaks).
static func balloon(parts: Array, lines := 1) -> VBoxContainer:
	# The tail's top row lies over the paper's bottom edge: the two are one shape.
	var c := column(-1)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(paper(parts, lines))
	var room := MarginContainer.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(room)
	var tail := TextureRect.new()
	tail.texture = UiStyle.balloon_tail(UiStyle.INK, UiStyle.EDGE)
	tail.stretch_mode = TextureRect.STRETCH_KEEP
	tail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tail.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_child(tail)
	return c


## Puts the tail of `b` (`balloon`) `off` pixels right of its middle, never at its corners: a balloon moved aside still
## points at the same.
static func point_tail(b: VBoxContainer, off: int) -> void:
	var most := maxi(0, floori(b.get_child(0).get_combined_minimum_size().x * 0.5) - TAIL_ROOM)
	off = clampi(off, -most, most)
	# The tail is centred in what its room's margin leaves.
	b.get_child(1).add_theme_constant_override("margin_left", maxi(0, 2 * off))
	b.get_child(1).add_theme_constant_override("margin_right", maxi(0, -2 * off))


static func _section_bar() -> ColorRect:
	var bar := ColorRect.new()
	bar.color = UiStyle.HIGHLIGHT
	bar.custom_minimum_size = Vector2(0, 2)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


## The red dot of `c` (a button, a tab, a row, a cell): something of the game behind it is not seen yet (an entry of
## the knowledge book, a recipe, an ask missed, a newer build). Every rule of the dots is Dot's (dot.gd).
static func dot(c: Control, on: bool) -> void:
	Dot.mark(c, on)


## The throbber in the red dot's place on `c`: what there is behind it is still being asked for or loaded (Dot.busy).
static func busy(c: Control, on: bool) -> void:
	Dot.busy(c, on)


## A throbber by itself, beside the words that say what is awaited; hidden, it takes no room.
static func throbber() -> Control:
	return Throbber.new()


## Empty room `height` tall in a column.
static func gap(height := 8.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = height
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## A list that scrolls `content` up and down, by its bar and by a finger or the mouse
## dragged over it (DragScroll); `inset`: the rows keep BAR_GAP from its sides as the
## settings' do (UiStyle.inset). The kit's rule for every window: with no scroll the
## rows keep as much room on the right as on the left and reach it (rows fill their
## width, ChoiceRows); only a shown bar adds its own room. Without `inset` the rows stand flush with the window's
## other parts, and only while the list scrolls the bar and BAR_GAP before it get
## room of their own on the right (UiStyle.bar_room), so the bar never covers a row's
## end (a world's trash button); `content` that is a MarginContainer is that room itself.
static func scroll(content: Control, inset := true) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if inset:
		s.add_child(UiStyle.inset(content))
	else:
		var room: MarginContainer = content if content is MarginContainer else MarginContainer.new()
		if room != content:
			for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
				room.add_theme_constant_override(side, 0)
			room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			room.add_child(content)
		s.add_child(room)
		var bar := s.get_v_scroll_bar()
		bar.visibility_changed.connect(func() -> void: UiStyle.bar_room(room, bar.visible, s))
		# The bar's room counts in the list's width whether it shows or not, so the
		# window does not widen when the list starts to scroll: with no bar the rows
		# fill that room (the kit's rule: as much room on the right as on the left).
		var rows: Control = room.get_child(0)
		var keep := func() -> void:
			var w := bar.get_combined_minimum_size().x
			s.custom_minimum_size.x = rows.get_combined_minimum_size().x \
				+ room.get_theme_constant("margin_left") + UiStyle.BAR_GAP + 2 * w
		rows.minimum_size_changed.connect(keep)
		# A room inset by its owner after (UiStyle.inset_room) is counted then.
		room.minimum_size_changed.connect(keep)
		keep.call()
	DragScroll.attach(s)
	return s


## The look of a big touch button of the game's screen: an octagon of `fill` with a lip
## of `shade`, pressed down while held; `ink` for its words (the action, the jump).
static func octagon_look(b: Button, fill: Color, shade: Color, ink: Color) -> void:
	for state in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(state, UiStyle.octagon(fill, shade))
	for state in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, UiStyle.octagon(fill, shade, true))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, ink)


## A helper button framed like the others but see-through inside, so it hides little of
## the world (the level and camera buttons); its icon and its letters edged dark
## (UiStyle.outlined, outline_size) to read over any ground.
static func see_through(b: Button) -> void:
	b.icon = UiStyle.outlined(b.icon)
	for state in ["normal", "hover", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, UiStyle.frame())
	for state in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, UiStyle.frame(true))
	b.add_theme_color_override("font_outline_color", UiStyle.EDGE)
	b.add_theme_constant_override("outline_size", 4)
	b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.3))


## A light button over the world (the chat's quick phrases): white and see-through, a
## frame a little denser than its fill (UiStyle.glass_button), white letters edged dark,
## as wide as its text. `tint` and `ink` colour the glass and the letters (a duel's «Сдаться»).
static func glass_button(text: String, action := Callable(), height := 24.0, tint := Color.WHITE,
		ink := Color.WHITE) -> Button:
	var b := button(text, action, 0, height)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, UiStyle.glass_button(state, tint))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, ink)
	b.add_theme_color_override("font_outline_color", UiStyle.EDGE)
	b.add_theme_constant_override("outline_size", 4)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return b


## A square of `color` `side` across in a dark frame of a pixel (a marker's, a land's).
static func swatch(color: Color, side := 14.0) -> Control:
	var frame := ColorRect.new()
	frame.color = UiStyle.DARK_INK
	frame.custom_minimum_size = Vector2(side, side)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = color
	fill.position = Vector2(2, 2)
	fill.size = Vector2(side - 4, side - 4)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(fill)
	return frame
