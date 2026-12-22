extends PanelContainer
## The character's state in the top left corner, as tall as a button: health as a row
## of cells after a big heart, with stamina as a thinner bar under it (the load is on the
## bag button), and beside them standing bars under their pictures, in this order: satiety under a loaf,
## water under a mug, the body's warmth under a thermometer (full at Vitals.COMFORT, blue below
## Vitals.COLD, red above Vitals.HOT) and its energy under a moon. Warmth shows while too cold or hot
## (`critical`), or while the bag is open (pinned). Satiety, water and energy show from SHOW_FROM down
## to their URGENT level; below it the bar gives way to its quick button beside the panel
## (QuickNeeds), and the panel shows with it (the user's pick, 2026-12-19). Last, a column of what hinders the body (DEBUFFS: ill,
## wet, out of breath, overloaded; a second column past DEBUFF_ROWS). The panel is as wide as what it shows. Shown
## only while something changes noticeably or is low (plan/design/ui.md: "indicator
## appears only on significant change or in a critical state"), or while pinned.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const Vitals := preload("res://src/shared/game/vitals.gd")
const Illnesses := preload("res://src/shared/content/illnesses.gd")

## The panel's height inside its frame, and the horizontal bars: health, then stamina.
const HEIGHT := 28
const BAR_X := 15
## Health is a row of cells, CELL_HP of health each, CELL wide with GAP between them:
## as many as the body's most health holds (Vitals.most: 10 cells, more with hardiness),
## then golden ones for the golden health over it (Vitals.extra), so the row grows.
const CELL_HP := Vitals.CELL
const CELL := 5
const GAP := 1
const HEALTH := Rect2(BAR_X, 1, 0, 10)
const STAMINA := Rect2(BAR_X, 20, 50, 5)
const GOLD := UiStyle.ACCENT
## Where the pictures of the two rows stand: the big heart, then the bolt.
const HEALTH_Y := 0
const STAMINA_Y := 18
## The standing bars: how far after the health row the first starts, how far apart
## they are, how wide a bar is.
const COLUMN_GAP := 5
const COLUMN := 10
const COLUMN_BAR := 5
## The standing bars in their order: what, its picture, its colour.
const COLUMNS := [
	["shield", "shield", UiStyle.COLD],
	["satiety", "food", UiStyle.ACCENT],
	["water", "water", UiStyle.COLD],
	["warmth", "thermo", UiStyle.INK],
	["energy", "sleep", UiStyle.MUTED],
]
## Below this a need's bar shows in the panel (and keeps it shown)...
const SHOW_FROM := 40.0
## How many steps the shield's bar goes down in (its pixels).
const SHIELD_STEPS := 18
## ...and below this it is urgent: its quick button shows instead (the user's pick: bars 40..10,
## buttons under 10).
const QUICK_UNDER := 10.0
const URGENT := {"satiety": QUICK_UNDER, "water": QUICK_UNDER, "energy": QUICK_UNDER}
## How long the panel stays after a noticeable change, seconds; and what counts as one.
const LINGER := 3.0
const NOTICE := 4.0
## Below these the state is shown all the time (and the bar is red).
const LOW := {"health": 60.0, "satiety": SHOW_FROM, "stamina": 30.0, "water": SHOW_FROM, "energy": SHOW_FROM}
const WATCHED := ["health", "stamina", "satiety", "water", "warmth", "energy"]
## What hinders the body, by its picture, top to bottom of the last column.
## Sitting by a fire (Vitals.fireside, the person tab tells what it gives), a rested
## morning (Vitals.rested) and a hearty table (Vitals.table) stand among them, first. An
## illness with an icon of its own (a cold's) stands as that icon's name, not "sick".
const DEBUFFS := {"fireside": "fireside", "rested": "rested", "hearty": "hearty", "sick": "sick", "chilled": "chilled", "wet": "drop", "tired": "bolt", "heavy": "weight"}
## The pictures a column of them holds; more go on into the next column.
const DEBUFF_ROWS := 3
## Wetter than this shows the drop, and keeps the panel up.
const WET_SHOWN := 0.05
## How far apart the pictures of the last column stand, top to top.
const DEBUFF_ROW := 10

## Keep it shown whatever the state.
var pinned := false
var _values := {}
var _shown := {}
var _linger := 0.0
## What hinders the body now (keys of DEBUFFS, in their order).
var debuffs: Array = []
## The standing bars shown now (their keys, in the order of COLUMNS).
var columns: Array = []
## The cells of health and of golden health drawn now.
var cells := 10
var gold_cells := 0
var _most := Vitals.MAX
var _extra := 0.0
## The share left of the protection after coming back to life (Fights.shield_left), 0 for none: its bar stands
## in the panel until it runs out.
var shield := 0.0
var _canvas: Control
## The panel's frame and fill, see-through while the game is left alone (set_frame).
var _frame_box: StyleBox
## The heart and the cells of health as white rims, clear inside (the always-on screen, set_frame).
var outlined := false
## Grey for the always-on screen (set_frame): the bars' colours turned to their brightness.
const GREY_SHADER := "shader_type canvas_item;\nuniform float grey = 0.0;\nvoid fragment() {\n" \
	+ "\tvec4 c = texture(TEXTURE, UV) * COLOR;\n\tCOLOR = vec4(mix(c.rgb, vec3(dot(c.rgb, vec3(0.299, 0.587, 0.114))), grey), c.a);\n}\n"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_frame_box = UiStyle.wood_of(UiStyle.panel(UiStyle.TIGHT))
	add_theme_stylebox_override("panel", _frame_box)
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_state)
	add_child(_canvas)
	_fit()
	visible = false


## Takes the state of `vitals` for this frame, and whether the bag is over its limit.
func update(vitals, delta: float, overloaded := false) -> void:
	var low := shield > 0.0
	if ceili(shield * SHIELD_STEPS) != ceili(_values.get("shield", 0.0) * SHIELD_STEPS):
		_canvas.queue_redraw()
	_values["shield"] = shield
	for k: String in WATCHED:
		var v: float = vitals.get(k)
		_values[k] = v
		if absf(v - _shown.get(k, v)) >= NOTICE:
			_linger = LINGER
		if absf(v - _shown.get(k, -100.0)) >= 1.0:
			_shown[k] = v
			_canvas.queue_redraw()
		low = low or critical(k, v)
	var wet: float = vitals.wet
	if absf(wet - _values.get("wet", 0.0)) >= 0.05 or (wet > 0.0) != (_values.get("wet", 0.0) > 0.0):
		_values["wet"] = wet
		_canvas.queue_redraw()
	var most: float = vitals.most
	var extra: float = vitals.extra
	if absf(extra - _extra) >= 1.0 or (extra > 0.0) != (_extra > 0.0) or most != _most:
		if extra > _extra + 0.5 or most > _most:
			_linger = LINGER
		_extra = extra
		_most = most
		_canvas.queue_redraw()
	var n_cells := ceili(most / CELL_HP - 0.001)
	var n_gold := ceili(extra / CELL_HP - 0.001)
	if n_cells != cells or n_gold != gold_cells:
		cells = n_cells
		gold_cells = n_gold
		_fit()
	var now := debuffs_of(vitals, overloaded)
	var shown_columns := []
	for c in COLUMNS:
		if shield > 0.0 if c[0] == "shield" else bar_shown(c[0], _values[c[0]], pinned):
			shown_columns.append(c[0])
	if now != debuffs or shown_columns != columns:
		debuffs = now
		columns = shown_columns
		_fit()
		_canvas.queue_redraw()
	low = low or not debuffs.is_empty()
	_linger = maxf(0.0, _linger - delta)
	visible = pinned or low or _linger > 0.0


## Whether need `what` (satiety, water, energy) at `value` is urgent: its quick button shows.
static func urgent(what: String, value: float) -> bool:
	return URGENT.has(what) and value < URGENT[what]


## Whether the panel shows the bar of `what` at `value`: warmth while critical or `pinned`, a need
## between SHOW_FROM and urgent (below, its quick button shows; pinned, the buttons all show).
static func bar_shown(what: String, value: float, pinned := false) -> bool:
	if not URGENT.has(what):
		return pinned or critical(what, value)
	return not pinned and critical(what, value) and not urgent(what, value)


## Whether `value` of state `what` is low enough to show all the time: hungry, thirsty,
## sleepy soon, too cold or hot.
static func critical(what: String, value: float) -> bool:
	if what == "warmth":
		return value < Vitals.COLD or value > Vitals.HOT
	return value < LOW[what]


## What hinders a body of `vitals` (keys of DEBUFFS, in their order): sitting by a fire
## first (Vitals.fireside, a help, not a hindrance), a rested morning (Vitals.rested, a help too), a hearty table (Vitals.table, too), ill (Vitals.sick; a cold beside it, Vitals.cold_sick, its own icon),
## taking a chill towards a cold (Vitals.damp past half its `damp_time`), wet, out of breath (it walks slower, Vitals.TIRED), carrying more than it can
## (`overloaded`).
static func debuffs_of(vitals, overloaded: bool) -> Array:
	var out := []
	if vitals.fireside:
		out.append("fireside")
	if vitals.rested > 0.0:
		out.append("rested")
	if vitals.table > 0.0:
		out.append("hearty")
	if vitals.sick > 0.0:
		out.append(_ill_icon(vitals.illness))
	if vitals.cold_sick > 0.0:
		var icon := _ill_icon(vitals.cold_illness)
		if not icon in out:
			out.append(icon)
	if chilled(vitals):
		out.append("chilled")
	if vitals.wet > WET_SHOWN:
		out.append("wet")
	if vitals.stamina < Vitals.TIRED:
		out.append("tired")
	if overloaded:
		out.append("heavy")
	return out


## The bars' key for illness `id`: its own icon (a cold's), else "sick".
static func _ill_icon(id: String) -> String:
	var icon: String = Illnesses.get_record(id).get("icon", "")
	return icon if icon != "" and icon != "sick" and ItemIcons.UI.has(icon) else "sick"


## Whether a body of `vitals` has taken more than half the chill that brings a cold
## (Vitals.damp against the cold's `damp_time`, Illnesses.of_damp).
static func chilled(vitals) -> bool:
	var r := Illnesses.of_damp()
	return not r.is_empty() and vitals.damp >= float(r.damp_time) * 0.5


## The panel as wide as its bars, the standing ones shown and, when something hinders
## the body, its column.
func _fit() -> void:
	var n := columns.size() + ceili(debuffs.size() / float(DEBUFF_ROWS))
	var w := BAR_X + _row_width() if n == 0 else _column_x() + (n - 1) * COLUMN + 9
	_canvas.custom_minimum_size = Vector2(w, HEIGHT)
	_canvas.size = _canvas.custom_minimum_size
	reset_size()


## The frame in the HUD's «Стекло» style (HudGlass) or the wooden one again; its fade kept.
func set_glass(on: bool) -> void:
	var alpha: float = _frame_box.get("modulate_color").a if _frame_box.get("modulate_color") is Color else 1.0
	var wood := UiStyle.wood_of(UiStyle.panel(UiStyle.TIGHT))
	# On glass a dark sheet (a window's look), so the bars read over any ground (user 2026-12-21).
	_frame_box = UiStyle.glass_of(wood, true) if on else wood
	_frame_box.modulate_color.a = alpha
	add_theme_stylebox_override("panel", _frame_box)


func _draw_state() -> void:
	var heart := ItemIcons.picture("heart_big")
	if outlined and UiStyle.rim_of(heart) != null:
		heart = UiStyle.rim_of(heart)
	_canvas.draw_texture(heart, Vector2(0, HEALTH_Y))
	_cells(_values.get("health", Vitals.MAX))
	var stamina: float = _values.get("stamina", Vitals.MAX)
	_row(STAMINA_Y, "bolt", STAMINA, stamina / Vitals.MAX, UiStyle.DANGER if stamina < Vitals.TIRED else UiStyle.GOOD)
	var x := _column_x()
	for c in COLUMNS:
		if not c[0] in columns:
			continue
		var v: float = _values.get(c[0], Vitals.MAX if c[0] != "warmth" else Vitals.COMFORT)
		var share := v / Vitals.MAX if c[0] != "shield" else v
		var color: Color = c[2]
		if c[0] == "warmth":
			share = v / Vitals.COMFORT
			if v < Vitals.COLD:
				color = UiStyle.COLD
			elif v > Vitals.HOT:
				color = UiStyle.DANGER
		_column(x, c[1], share, color)
		x += COLUMN
	for i in debuffs.size():
		var d: String = debuffs[i]
		# The drop is the clearer the wetter the body.
		var tint := Color(1, 1, 1, lerpf(0.4, 1.0, _values.get("wet", 0.0))) if d == "wet" else Color.WHITE
		var at := Vector2(x + (i / DEBUFF_ROWS) * COLUMN, (i % DEBUFF_ROWS) * DEBUFF_ROW)
		_canvas.draw_texture(ItemIcons.picture(DEBUFFS.get(d, d)), at, tint)


## A standing bar at `x` under picture `icon`, filled `share` from the bottom.
func _column(x: int, icon: String, share: float, color: Color) -> void:
	if icon == "shield":
		_canvas.draw_texture(UiStyle.icon(icon), Vector2(x + 0, 1))
	else:
		_canvas.draw_texture(ItemIcons.picture(icon), Vector2(x, 0))
	var top := 10
	var r := Rect2(x + 2, top, COLUMN_BAR, HEIGHT - top)
	UiStyle.draw_bar(_canvas, r, share, color, true, true)


## Health as cells left to right: full ones, the one being lost filled from the left
## in proportion, then empty ones; a lit top line on what is filled. A cell's corner
## pixels are left out, so it reads rounded.
func _cells(health: float) -> void:
	for i in cells:
		var top := minf(CELL_HP, _most - i * CELL_HP)
		_cell(i, clampf((health - i * CELL_HP) / top, 0.0, 1.0), UiStyle.DANGER)
	for i in gold_cells:
		_cell(cells + i, clampf((_extra - i * CELL_HP) / CELL_HP, 0.0, 1.0), GOLD)


## Cell `i` of the row, filled `share` from the left in `color`, with a lit top line.
func _cell(i: int, share: float, color: Color) -> void:
	var r := Rect2(HEALTH.position.x + i * (CELL + GAP), HEALTH.position.y, CELL, HEALTH.size.y)
	if outlined:
		_cell_rim(r, Color.WHITE if share > 0.0 else UiStyle.MUTED.darkened(0.4))
		return
	_rounded(r, CELL, UiStyle.WELL)
	var w := roundf(CELL * share)
	if w <= 0.0:
		return
	_rounded(r, w, color)
	if w > 1.0:
		_canvas.draw_rect(Rect2(r.position.x + 1, r.position.y, minf(w, CELL - 1) - 1, 1), color.lightened(0.3))


## The rim of cell `r` a pixel wide, its corner pixels left out as the filled cell's are (the always-on screen).
func _cell_rim(r: Rect2, color: Color) -> void:
	_canvas.draw_rect(Rect2(r.position.x + 1, r.position.y, r.size.x - 2, 1), color)
	_canvas.draw_rect(Rect2(r.position.x + 1, r.end.y - 1, r.size.x - 2, 1), color)
	_canvas.draw_rect(Rect2(r.position.x, r.position.y + 1, 1, r.size.y - 2), color)
	_canvas.draw_rect(Rect2(r.end.x - 1, r.position.y + 1, 1, r.size.y - 2), color)


## How wide the row of health is, golden cells too.
func _row_width() -> int:
	return (cells + gold_cells) * (CELL + GAP) - GAP


## Where the first standing bar starts.
func _column_x() -> int:
	return BAR_X + _row_width() + COLUMN_GAP


## The left `w` pixels of cell `r` without its corner pixels.
func _rounded(r: Rect2, w: float, color: Color) -> void:
	_canvas.draw_rect(Rect2(r.position.x, r.position.y + 1, w, r.size.y - 2), color)
	var top := minf(w, CELL - 1) - 1
	if top > 0.0:
		_canvas.draw_rect(Rect2(r.position.x + 1, r.position.y, top, 1), color)
		_canvas.draw_rect(Rect2(r.position.x + 1, r.end.y - 1, top, 1), color)


## A lying bar `bar` with picture `icon` at height `y` left of it, filled `share`.
func _row(y: int, icon: String, bar: Rect2, share: float, color: Color) -> void:
	_canvas.draw_texture(ItemIcons.picture(icon), Vector2(0, y))
	UiStyle.draw_bar(_canvas, bar, share, color, false, true)


## The game left alone (HudFade): the frame and the fill shown `alpha` (the bars stay whole), and
## the bars' colours `grey` of the way to grey (the always-on screen).
func set_frame(alpha: float, grey: float) -> void:
	if _frame_box.get("modulate_color") is Color and _frame_box.modulate_color.a != alpha:
		_frame_box.modulate_color.a = alpha
		queue_redraw()
	if grey > 0.0 and _canvas.material == null:
		var sh := Shader.new()
		sh.code = GREY_SHADER
		_canvas.material = ShaderMaterial.new()
		_canvas.material.shader = sh
	if _canvas.material != null:
		_canvas.material.set_shader_parameter("grey", grey)
	if outlined != (grey > 0.0):
		outlined = grey > 0.0
		_canvas.queue_redraw()
