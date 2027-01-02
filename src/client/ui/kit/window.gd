extends Control
## A window of the UI kit (kit.gd): it covers the whole screen over a shade of what is
## behind, its panel in the middle, or at the top when the panel is taller than the
## screen. The phone's keyboard changes neither its size nor its layout: the window moves up for the field written in
## (KeysLift). A window extends this script, calls `build` in
## its `_ready` with its title, adds its parts to `box` and calls `show_fitted` last;
## it lays its parts out for the screen in `layout`. Its head (`make_head`) has the cross in the
## right corner, which closes it (`close`), and in the left one the arrow «Назад» while there is a screen of its own
## to go back to (`show_arrow`): what `back` does, Escape too. The parent is the screen: its size, in UI pixels, is the window's.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Shade := preload("res://src/client/ui/kit/shade.gd")
const KeysLift := preload("res://src/client/ui/kit/keys_lift.gd")
## By a name of its own: windows that write to the journal have a const `Journal`.
const KitJournal := preload("res://src/shared/log/journal.gd")

## The shade over what is behind.
const BACKDROP := Color(0.03, 0.03, 0.04, 0.55)
## The shade when the world behind is already blurred and darkened (Shade.over_blur):
## none, one darkening is enough (user 2026-11-21).
const BACKDROP_OVER_BLUR := Color(0.03, 0.03, 0.04, 0.0)
## The room kept round the panel.
const MARGIN := 8
## How often a window is fitted again in one frame, at most: one whose parts never agree is left as it stands, for the
## engine's queue of calls would grow until the game went down.
const REFITS := 16

## The shade this window puts over what is behind (set before `build`): a window that
## lies over a screen of its own (the content editor) takes none, so nothing behind it
## darkens twice (user 2026-12-01).
var backdrop := BACKDROP
## A window that stands at one size whatever it shows (set before `show_fitted`): as tall as
## the windows may stand (Kit.window_tall) and as wide as a window of two parts
## (Kit.window_width: Kit.WIDTH upright, Kit.WIDTH_DOUBLE on a landscape screen with room);
## its parts share that room (`full_size`). Every window of the content editor is
## so, its voxel editor too (user 2026-12-05).
var full := false
## A window as large as the screen but its margins, upright too (set before `build`): the whole map.
var fills := false
## The shade behind the panel; null where `backdrop` is none.
var shade: Shade
## The head's buttons (Kit.head_button) and the room between the head's parts.
const HEAD_SIDE := Kit.BUTTON_H
const HEAD_GAP := 4

## A window without the cross (set before `build`): one that asks a question, its «Отмена» beside the answer, and one
## with nothing to close (the pause's «Продолжить»).
var closes := true
## The head's title, the arrow back and the cross (`make_head`); null without a head.
var head_title: Label
var arrow: Button
var cross: Button
## Moves the window up over the phone's keyboard (`build`).
var lift: KeysLift
## The panel and the column of the window's parts in it.
var panel: PanelContainer
var box: VBoxContainer
## The scale the panel is drawn at: under 1 where the screen has less room than the window takes
## (`fit`). Set before `layout`, which gets the screen as much larger.
var drawn := 1.0
## The room another panel of the window's takes beside this one (x) or over it (y), as large as this one is drawn (set in
## `layout`): the panel is drawn smaller for the two to fit the screen. The window puts the other in its place (`place`).
var beside := Vector2.ZERO
## A part of the window is on the move and sizes the window's list frame by frame (FoldPart): meanwhile the window only
## follows its parts' size, its layout not asked.
var rides := false
## The panel's least size when it was last fitted: a part that asks for more or less
## room after it (a wrapped text measured anew at its width, a row added) fits it again.
var _fitted := Vector2(-1, -1)
var _refit_asked := false
## How often it was fitted again in frame `_refit_frame`.
var _refits := 0
var _refit_frame := -1


## Makes the panel with `heading` on top (none when empty), its parts `gap` apart, and
## returns the column to add them to. `width`: how wide the column is, whatever its parts
## say (a text shown, a list's bar), so the window never changes its width while open;
## its parts fill it (0: as wide as its widest part).
func build(heading := "", gap := 6, width := 0.0) -> VBoxContainer:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group(KeysLift.KeysFit.KEEPS_SIZE)
	lift = KeysLift.new(self)
	add_child(lift)
	# Over the whole window, the camera cutout too.
	if backdrop.a > 0.0:
		shade = Shade.new(backdrop)
		# Over a blurred and darkened world (a system window behind) it fades away.
		shade.over_blur = BACKDROP_OVER_BLUR
		add_child(shade)
	panel = PanelContainer.new()
	add_child(panel)
	box = Kit.column(gap)
	box.custom_minimum_size.x = width
	# The words of the column keep the rows' room from its sides, as every list's rows do.
	Kit.words_edge(box)
	panel.add_child(box)
	panel.minimum_size_changed.connect(_ask_refit)
	if heading != "":
		box.add_child(make_head(heading) if closes else Kit.title(heading))
	return box


## The head of a window: `text` in the middle, the cross in the right corner (it does `on_close`, `close` unless said),
## the buttons `parts` left of it, and in the left corner the room of the arrow «Назад», shown by `show_arrow`.
func make_head(text: String, on_close := Callable(), parts: Array[Button] = []) -> HBoxContainer:
	var head := Kit.row(HEAD_GAP)
	var left := Control.new()
	# As much room as on the right, so the title stands in the middle of the window.
	left.custom_minimum_size = Vector2(HEAD_SIDE + parts.size() * (HEAD_SIDE + HEAD_GAP), HEAD_SIDE)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(left)
	arrow = Kit.head_button("prev", "[back]", func() -> void: back())
	arrow.visible = false
	arrow.size = arrow.custom_minimum_size
	left.add_child(arrow)
	head_title = Kit.title(text)
	head_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if full or fills or box.custom_minimum_size.x > 0.0:
		# A long name is cut, it does not widen the window.
		head_title.clip_text = true
		head_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		head_title.resized.connect(_fit_title)
	head.add_child(head_title)
	for b in parts:
		b.custom_minimum_size = Vector2(HEAD_SIDE, HEAD_SIDE)
		head.add_child(b)
	cross = Kit.head_button("close", "[close]", on_close if on_close.is_valid() else func() -> void: close())
	head.add_child(cross)
	return head


## A title too long for its room between the head's buttons is written in the usual letters instead of the big ones.
func _fit_title() -> void:
	if head_title == null or not head_title.clip_text or head_title.size.x <= 0.0:
		return
	var big := UiStyle.text_width(head_title.text, UiStyle.FONT_SIZE_BIG) <= head_title.size.x
	var letters := UiStyle.FONT_SIZE_BIG if big else UiStyle.FONT_SIZE
	if head_title.get_theme_font_size("font_size") != letters:
		head_title.add_theme_font_size_override("font_size", letters)


## Shows the arrow «Назад» in the head's left corner (`on`): there is a screen of the window's own to go back to.
func show_arrow(on: bool) -> void:
	arrow.visible = on


## Lays the window out now and again whenever the screen changes size.
func show_fitted() -> void:
	get_parent().resized.connect(fit)
	fit()


## A part asked for other room: the window is fitted again once its containers have
## sorted (a wrapped text knows its height only at its width), until it holds still.
func _ask_refit() -> void:
	if _refit_asked or not is_inside_tree():
		return
	_refit_asked = true
	_refit.call_deferred()


func _refit() -> void:
	_refit_asked = false
	if _refit_frame != Engine.get_process_frames():
		_refit_frame = Engine.get_process_frames()
		_refits = 0
	if panel.get_combined_minimum_size() != _fitted or panel.size != _fitted:
		_refits += 1
		if _refits > REFITS:
			if _refits == REFITS + 1:
				KitJournal.warn("ui", "a window does not hold still: %s asks for %s, stands at %s" % [get_script().resource_path.get_file(),
					panel.get_combined_minimum_size(), _fitted])
			return
		# A window opened over this one stays over it.
		var at := get_index()
		fit()
		get_parent().move_child(self, at)


## Fits the window to the screen, over every other one.
func fit() -> void:
	if rides:
		panel.reset_size()
		stand()
		return
	_lay()
	_fit_title()
	move_to_front()


## Covers the screen, sizes the panel for it (`shape`) and puts it in its place (`stand`).
func _lay() -> void:
	var screen: Vector2 = get_parent().size
	position = Vector2(0.0, -lift.up if lift != null else 0.0)
	size = screen
	shape(screen)
	stand()


## Lets the window lay its parts out for a screen `screen` large (`layout`) and finds how large it is drawn. A screen
## with less room than the window takes (a large interface on a phone: 300 or 240 UI pixels on its short side)
## is laid out for as if it were larger, and the panel drawn as much smaller (Kit.shrink): its rows keep
## the kit's widths (Kit.WIDTH) and nothing of it is past the screen's edges. Where the screen is made lower for the
## chat's keyboard, that takes room from `layout` alone: the letters stay as large.
func shape(screen: Vector2) -> void:
	var up := Kit.up_of(self)
	var tall := maxf(screen.y, get_viewport_rect().size.y / up) if is_inside_tree() else INF
	# The width the window is known to take, then what its parts laid out ask for.
	drawn = Kit.window_shrink(Kit.WIDTH if full else box.custom_minimum_size.x, screen.x, up, MARGIN)
	for i in 3:
		_lay_out(screen / drawn)
		var k := _shrunk(screen.x, tall, up)
		if k < drawn or i > 0:
			# A wrapped text no container has laid out yet asks for a letter a line, and one of another layout (halves side
			# by side that stood one over the other) for the lines it had there: before the window is taken for too large,
			# or for one that fits, its parts are laid out and measured again (`layout` may have given a list what was left
			# of the screen under such a text).
			_sort_now(panel)
			_lay_out(screen / drawn)
			k = _shrunk(screen.x, tall, up)
		if k >= drawn:
			break
		drawn = k


## Draws the panel as large as `shape` found, in its place on the screen.
func stand() -> void:
	_fitted = panel.size
	panel.scale = Vector2.ONE * drawn
	panel.position = place(size, panel.size * drawn)


## Where the panel, drawn `s` large, stands on a screen `screen` large: in the middle, or at the top when it is taller.
func place(screen: Vector2, s: Vector2) -> Vector2:
	var margin := floorf(MARGIN * drawn)
	return Vector2(floorf((screen.x - s.x) * 0.5),
		floorf((screen.y - s.y) * 0.5) if s.y + 2 * margin <= screen.y else margin)


## The scale the panel as it stands fits a room `wide` × `tall` UI pixels large at (Kit.shrink).
func _shrunk(wide: float, tall: float, up: float) -> float:
	return minf(Kit.shrink(panel.size.x + beside.x + 2 * MARGIN, wide, up), Kit.shrink(panel.size.y + beside.y + 2 * MARGIN, tall, up))


## Lays out the containers from `c` down at once, as the engine does by the end of the frame: every wrapped text
## shown under it gets its width, so it knows its height.
static func _sort_now(c: Control) -> void:
	if c is Container:
		c.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for part in c.get_children():
		if part is Control and part.visible:
			_sort_now(part)
	if c is Label and c.autowrap_mode != TextServer.AUTOWRAP_OFF:
		c.update_minimum_size()


## Lays the window out for a screen `at` large, no taller than the windows' common height
## (Kit.window_tall).
func _lay_out(at: Vector2) -> void:
	var room := at if fills else Kit.window_screen(at, MARGIN)
	Kit.words_ends(box)
	if fills:
		panel.custom_minimum_size = room - 2 * Vector2(MARGIN, MARGIN)
	elif full:
		panel.custom_minimum_size = full_size(room)
	layout(room)
	# What it showed or hid may have changed the last line.
	Kit.words_ends(box)
	panel.reset_size()


## Sizes the window's parts for a screen `screen` UI pixels large (a list's height); the
## panel is placed after. `screen` is no taller than Kit.window_tall and the margins.
func layout(_screen: Vector2) -> void:
	pass


## The panel of a `full` window on screen `screen` (as `layout` gets it): its padding in.
static func full_size(screen: Vector2) -> Vector2:
	return Vector2(Kit.window_width(screen, true, MARGIN) + UiStyle.PAD.x + UiStyle.PAD.z, screen.y - 2 * MARGIN)


## The width of a `full` window's column on screen `screen`, inside the panel's padding.
static func full_width(screen: Vector2) -> float:
	return full_size(screen).x - UiStyle.PAD.x - UiStyle.PAD.z


## What the arrow «Назад» and Escape do: a screen of the window's own back, from its first one the window closes.
func back() -> void:
	pass


## What the cross does: closes the window from wherever it is. A window whose `back` always closes it needs none of its own.
func close() -> void:
	back()


## Opens `window` over this one, which hides and hears no keys till it is left (`_uncover`).
func _cover(window: Control) -> void:
	visible = false
	set_process_unhandled_input(false)
	get_parent().add_child(window)


## Window `window` opened over this one is left.
func _uncover(window: Control) -> void:
	window.queue_free()
	visible = true
	set_process_unhandled_input(true)
	_fit_back.call_deferred()


## Fits the window that is back, unless another one was opened over it at once.
func _fit_back() -> void:
	if visible:
		fit()


func _unhandled_input(event: InputEvent) -> void:
	# A window kept hidden to be shown again («Книга знаний») hears no keys meanwhile.
	if not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		back()
