extends PanelContainer
## The character's state in the top left corner, exactly a button tall (HEIGHT) and joined to its frame: health as a row
## of raised cells, Vitals.CELL of health each, then golden ones for the golden health over it (Vitals.extra), stamina as a
## row under it, both with their picture and number (the load is on the bag button). Beside them standing tiles, each
## filled from its foot, with a picture and a number (COLUMNS, in this order): the breath of a diver (`under`; red and
## blinking with little left), what is left of the protection after a death, satiety, water, the body's warmth (full at
## Vitals.COMFORT, blue below Vitals.COLD, red above Vitals.HOT) and its energy. Warmth shows while too cold or hot
## (`critical`), or while the bag is open (pinned). Satiety, water and energy show from SHOW_FROM down
## and while the bag is open, red under URGENT; a tap on their tile eats, drinks or lies down to sleep (QuickNeeds, which
## lies over them; the user's pick of 2026-12-27: no buttons beside the panel). Last, what acts on the body (DEBUFFS: ill,
## wet, out of breath, overloaded), two in a column, green under what helps and red under what hinders. The look is the
## user's pick of 2026-12-27. The panel is as wide as what it shows, its cells and tiles narrower where the room is
## short (`fit`). Shown only while something changes noticeably or is low (plan/design/ui.md: "indicator
## appears only on significant change or in a critical state"), or while pinned.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Vitals := preload("res://src/shared/game/player/vitals.gd")
const Illnesses := preload("res://src/shared/content/illnesses.gd")
const Content := preload("res://src/shared/content/content.gd")

## The panel's height inside its frame's padding. What is drawn goes BLEED past it on every side, up to the frame.
const HEIGHT := 28
const BLEED := 2
const TOP := -BLEED
const DEEP := HEIGHT + 2 * BLEED
## Health is a row of cells, CELL_HP of health each, a cell CELL wide with the gap after it:
## as many as the body's most health holds (Vitals.most: 10 cells, more with hardiness),
## then golden ones for the golden health over it (Vitals.extra), so the row grows. In a short
## room all the tiles narrow alike (the user's pick of 2026-12-27), TILE, wide enough for a finger, to TILE_SHORT, then the
## cells down to CELL_LEAST, and then the tiles again, to TILE_LEAST.
const CELL_HP := Vitals.CELL
const CELL := 8
const CELL_LEAST := 4
const TILE := 32
const TILE_SHORT := 24
const TILE_LEAST := 20
## The rows are at least this wide: a picture and three digits.
const ROWS_LEAST := 48
## The heights of the rows: health, a line, stamina.
const HEALTH_TALL := 18
const STAMINA_TALL := DEEP - HEALTH_TALL - 1
## The standing tiles in their order: what, its picture (PICTURES), its ramp.
const COLUMNS := [
	["air", "air", AIR],
	["shield", "shield", STEEL],
	["steed", "steed", GREEN],
	["satiety", "food", ORANGE],
	["water", "water", BLUE],
	["warmth", "warmth", ORANGE],
	["energy", "energy", VIOLET],
]
## The colours of what fills: dark, middle, light.
const RED := [Color("#8c2230"), Color("#d8434a"), Color("#ff8d7e")]
const GREEN := [Color("#4a7d35"), Color("#83c25a"), Color("#c4ec8e")]
const AMBER := [Color("#8a4a1c"), Color("#e08a35"), Color("#ffc774")]
const GOLD := [Color("#a8741c"), Color("#f0b93f"), Color("#ffe89a")]
const ORANGE := [Color("#8f4f1f"), Color("#e09040"), Color("#ffcb80")]
const BLUE := [Color("#2c5a94"), Color("#5aa2e2"), Color("#aee0ff")]
const VIOLET := [Color("#574a8c"), Color("#9a88dc"), Color("#d4c8ff")]
const STEEL := [Color("#4d6a86"), Color("#9dbfd8"), Color("#e4f6ff")]
const AIR := [Color("#2b6f86"), Color("#6cc6e2"), Color("#c9f3ff")]
const LINE := Color("#0f0a06")
## The empty ground of a row and a tile, the lit foot of an empty cell, the health just lost.
const GROUND := Color("#1d1510")
const GROUND_LIT := Color("#3a2b21")
const LOST := Color("#f6dcc0")
## The light over a tile that is pressed.
const PRESSED := Color(1.0, 0.95, 0.8, 0.28)
## The pictures and the digits (tools/art/vitals/make_vitals.py): a row of cells SHEET_CELL wide, then the digits.
const SHEET := "res://assets/ui/state_panel.png"
const SHEET_CELL := 18
const PICTURES := ["heart", "bolt", "bolt_tired", "air", "shield", "food", "water", "warmth", "warmth_cold", "warmth_hot", "energy", "steed"]
## A digit's picture with its outline, and how far the next one stands.
const DIGIT := 10
const DIGIT_STEP := 8
## Below this a need's tile shows in the panel (and keeps it shown)...
const SHOW_FROM := 40.0
## ...and below this it is urgent: red.
const URGENT := {"satiety": 10.0, "water": 10.0, "energy": 10.0}
## How long the panel stays after a noticeable change, seconds; and what counts as one.
const LINGER := 3.0
const NOTICE := 4.0
## Below these the state is shown all the time (stamina's row is amber).
const LOW := {"health": 60.0, "satiety": SHOW_FROM, "stamina": 30.0, "water": SHOW_FROM, "energy": SHOW_FROM}
const WATCHED := ["health", "stamina", "satiety", "water", "warmth", "energy"]
## Health just lost stays pale this long, seconds, and then goes this fast, health a second.
const LOST_STAYS := 0.6
const LOST_GOES := 40.0
## Under this share of the breath its tile is red, blinking twice in BLINK seconds.
const LITTLE_AIR := 0.3
const BLINK := 0.6
## What hinders the body, by its picture, top to bottom of the last column.
## Sitting by a fire (Vitals.fireside, the person tab tells what it gives), a rested
## morning (Vitals.rested) and a hearty table (Vitals.table) stand among them, first. An
## illness with an icon of its own (a cold's) stands as that icon's name, not "sick".
const DEBUFFS := {"fireside": "fireside", "bath": "heart_gold", "rested": "rested", "hearty": "hearty", "sick": "sick", "chilled": "chilled", "wet": "drop", "tired": "bolt", "heavy": "weight"}
## What of them helps the body.
const HELPS := ["fireside", "bath", "rested", "hearty"]
## A tile of what acts on the body, the next one EFFECT_STEP away (two clear pixels between), EFFECT_ROWS in a column.
const EFFECT := 13
const EFFECT_STEP := EFFECT + 2
const EFFECT_ROWS := 2
## Wetter than this shows the drop, and keeps the panel up.
const WET_SHOWN := 0.05

## The tiles stand anew (QuickNeeds lies over them).
signal laid_out

static var _pictures := {}

## Keep it shown whatever the state.
var pinned := false
var _values := {}
var _shown := {}
var _linger := 0.0
## What hinders the body now (keys of DEBUFFS, in their order).
var debuffs: Array = []
## The standing tiles shown now (their keys, in the order of COLUMNS).
var columns: Array = []
## The cells of health and of golden health drawn now.
var cells := 10
var gold_cells := 0
var _most := Vitals.MAX
var _extra := 0.0
## Health just lost, still drawn pale after what is left, and how long it stays so.
var _lost := 0.0
var _lost_stays := 0.0
## The share left of the protection after coming back to life (Fights.shield_left), 0 for none: its tile stands
## in the panel until it runs out; and its seconds.
var shield := 0.0
var shield_left := 0
## Whether the breath is to be seen: the head is under the water, or the breath is not back yet.
var under := false
## The share of its strength the horse under the player has (Horseback), -1 for one on foot; whether it is spent.
var steed := -1.0
var steed_spent := false
## The panel's room across, frame and all (fit), and what came of it: a cell's and a tile's width, and whether what acts
## on the body stands in a row under the rest, the last way out on a large interface.
var _room := INF
var _cell_wide := CELL
var _tile_wide := TILE
var _effects_below := false
var _canvas := Control.new()
## The panel's frame and fill, see-through while the game is left alone (set_frame).
var _frame_box: StyleBox
var _ground := 1.0
## The need whose tile is pressed ("" none), lit (QuickNeeds).
var pressed := "":
	set(what):
		if what != pressed:
			pressed = what
			_canvas.queue_redraw()
## Rims alone, clear inside (the always-on screen, set_frame).
var outlined := false
## Grey for the always-on screen (set_frame): the bars' colours turned to their brightness. COLOR comes with the
## picture in it: multiplied by it again, the pictures stayed darker after the first always-on screen.
const GREY_SHADER := "shader_type canvas_item;\nuniform float grey = 0.0;\nvoid fragment() {\n" \
	+ "\tCOLOR.rgb = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))), grey);\n}\n"


func _init() -> void:
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_state)
	add_child(_canvas)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_frame_box = UiStyle.panel(UiStyle.TIGHT)
	add_theme_stylebox_override("panel", _frame_box)
	_fit()
	visible = false


## Takes the state of `vitals` for this frame, and whether the bag is over its limit.
func update(vitals, delta: float, overloaded := false) -> void:
	var low := shield > 0.0 or under or steed >= 0.0
	var before: float = _values.get("health", vitals.health)
	for k: String in WATCHED:
		var v: float = vitals.get(k)
		_tell(k, v, 1.0)
		if absf(v - _shown.get(k, v)) >= NOTICE:
			_linger = LINGER
		if absf(v - _shown.get(k, -100.0)) >= 1.0:
			_shown[k] = v
		low = low or critical(k, v)
	_tell("wet", vitals.wet, 20.0)
	_tell("shield", shield, DEEP)
	_tell("steed", steed * Vitals.MAX, 1.0)
	_tell("shield_left", shield_left, 1.0)
	if under:
		_tell("air", vitals.air, 1.0)
		_tell("air_most", vitals.air_most, 1.0)
		# A blink: the redraw comes with the half of it.
		_tell("blink", floorf(Time.get_ticks_msec() / 1000.0 / BLINK * 2.0) if _little_air() else 0.0, 1.0)
	_lose(before - vitals.health, delta)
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
	var now := debuffs_of(vitals, overloaded)
	var shown_columns := []
	for c in COLUMNS:
		var on: bool
		match c[0]:
			"air": on = under
			"shield": on = shield > 0.0
			"steed": on = steed >= 0.0
			_: on = bar_shown(c[0], _values[c[0]], pinned)
		if on:
			shown_columns.append(c[0])
	if n_cells != cells or n_gold != gold_cells or now != debuffs or shown_columns != columns:
		cells = n_cells
		gold_cells = n_gold
		debuffs = now
		columns = shown_columns
		_fit()
		_canvas.queue_redraw()
	low = low or not debuffs.is_empty()
	_linger = maxf(0.0, _linger - delta)
	visible = pinned or low or _linger > 0.0


## Keeps `value` of `what`; drawn anew when it differs in its `steps` parts of one (a number: whole ones).
func _tell(what: String, value: float, steps: float) -> void:
	if not _values.has(what) or ceili(value * steps) != ceili(_values[what] * steps):
		_canvas.queue_redraw()
	_values[what] = value


## Health went down by `drop` (up, below nothing): what is lost stays pale a moment, then goes.
func _lose(drop: float, delta: float) -> void:
	var was := _lost
	if drop >= 1.0:
		_lost += drop
		_lost_stays = LOST_STAYS
	else:
		_lost = maxf(0.0, _lost + minf(drop, 0.0))
		_lost_stays -= delta
		if _lost_stays <= 0.0:
			_lost = maxf(0.0, _lost - LOST_GOES * delta)
	if _lost != was:
		_canvas.queue_redraw()


## Whether little breath is left.
func _little_air() -> bool:
	return _values.get("air", 1.0) < _values.get("air_most", 1.0) * LITTLE_AIR


## Whether need `what` (satiety, water, energy) at `value` is urgent.
static func urgent(what: String, value: float) -> bool:
	return URGENT.has(what) and value < URGENT[what]


## Whether the panel shows the bar of `what` at `value`: while critical or `pinned`.
static func bar_shown(what: String, value: float, pinned := false) -> bool:
	return pinned or critical(what, value)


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
	if vitals.bath_rest:
		out.append("bath")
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


## Gives the panel `room` UI px across, its frame counted: the cells and then the tiles narrow to fit in it. Whether it fits.
func fit(room: float) -> bool:
	if room != _room:
		_room = room
		_fit()
	return get_combined_minimum_size().x <= room


## The panel as wide as what it shows, or as much less as its room asks for.
func _fit() -> void:
	var inside := _room - _frame_box.get_minimum_size().x
	var was := [_cell_wide, _tile_wide, _effects_below]
	_effects_below = false
	_narrow(inside)
	if _wide() > inside and not debuffs.is_empty():
		_effects_below = true
		_narrow(inside)
	_canvas.custom_minimum_size = Vector2(_wide(), HEIGHT + (EFFECT_STEP + 1 if _effects_below else 0))
	_canvas.size = _canvas.custom_minimum_size
	if was != [_cell_wide, _tile_wide, _effects_below]:
		_canvas.queue_redraw()
	reset_size()
	laid_out.emit()


## The tiles and the cells as wide as they fit in `inside`.
func _narrow(inside: float) -> void:
	_cell_wide = CELL
	_tile_wide = TILE
	while _wide() > inside and _tile_wide > TILE_SHORT:
		_tile_wide -= 1
	while _wide() > inside and _cell_wide > CELL_LEAST:
		_cell_wide -= 1
	while _wide() > inside and _tile_wide > TILE_LEAST:
		_tile_wide -= 1


## How wide the panel is inside its padding with the cells and tiles as they are now.
func _wide() -> float:
	var x := _effects_x()
	if debuffs.is_empty() or _effects_below:
		return maxf(x - BLEED, debuffs.size() * EFFECT_STEP - 2)
	return x + 3 + ceili(debuffs.size() / float(EFFECT_ROWS)) * EFFECT_STEP - 2


## How wide the two rows are.
func _rows_wide() -> int:
	return maxi((cells + gold_cells) * _cell_wide, ROWS_LEAST)


## Where the tiles end.
func _effects_x() -> int:
	return -BLEED + _rows_wide() + columns.size() * _tile_wide


## Lays `c` over the tiles (QuickNeeds): in what they are drawn on, as the panel itself, a container, would lay it out.
func over_tiles(c: Control) -> void:
	_canvas.add_child(c)


## Where the tile of `what` stands in what `over_tiles` lays over, with the frame over and under it; an empty one while it
## is not shown.
func tile_rect(what: String) -> Rect2:
	if not what in columns:
		return Rect2()
	var x := -BLEED + _rows_wide() + columns.find(what) * _tile_wide
	var pad := _frame_box.get_minimum_size().y / 2.0
	return Rect2(x, -pad, _tile_wide, HEIGHT + 2.0 * pad)


## The fills first, then the pictures and digits: each kind is drawn from one texture, so the renderer joins them.
func _draw_state() -> void:
	var wide := _rows_wide()
	var stamina: float = _values.get("stamina", Vitals.MAX)
	var tired: bool = stamina < LOW.stamina
	var ink: Color = GOLD[2] if gold_cells > 0 else Color.WHITE
	_ground_of(Rect2(-BLEED, TOP, wide, DEEP))
	_cells(_values.get("health", Vitals.MAX))
	if not outlined:
		_canvas.draw_rect(Rect2(-BLEED, TOP + HEALTH_TALL, wide, 1), LINE)
	_filled_row(Rect2(-BLEED, TOP + HEALTH_TALL + 1, wide, STAMINA_TALL), stamina / Vitals.MAX, AMBER if tired else GREEN)
	var x := -BLEED + wide
	for c in COLUMNS:
		if c[0] in columns:
			_ground_of(Rect2(x, TOP, _tile_wide, DEEP))
			if not outlined:
				_canvas.draw_rect(Rect2(x, TOP, 1, DEEP), LINE)
			_filled_tile(Rect2(x + 1, TOP, _tile_wide - 1, DEEP), _share(c[0]), _ramp(c[0], c[2]))
			if c[0] == pressed:
				_canvas.draw_rect(Rect2(x + 1, TOP, _tile_wide - 1, DEEP), PRESSED)
			x += _tile_wide
	if not debuffs.is_empty() and not columns.is_empty() and not outlined:
		_canvas.draw_rect(Rect2(x, TOP, 1, DEEP), LINE)
	for i in debuffs.size():
		_effect_ground(_effect_at(i), debuffs[i] in HELPS)
	_picture("heart", Vector2(1, TOP + 1))
	_picture("bolt_tired" if tired else "bolt", Vector2(3, TOP + HEALTH_TALL + 1))
	_number(_values.get("health", Vitals.MAX) + _extra, wide - BLEED - 3, TOP + 5, ink)
	_number(stamina, wide - BLEED - 3, TOP + HEALTH_TALL + 3)
	x = -BLEED + wide
	for c in COLUMNS:
		if c[0] in columns:
			_tile_words(x + 1, c)
			x += _tile_wide
	for i in debuffs.size():
		var d: String = debuffs[i]
		# The drop is the clearer the wetter the body; the bolt of one out of breath is amber.
		var tint := Color.WHITE
		if d == "wet":
			tint.a = lerpf(0.4, 1.0, _values.get("wet", 0.0))
		elif d == "tired":
			tint = Color(1.6, 0.75, 0.5)
		_canvas.draw_texture(ItemIcons.picture(DEBUFFS.get(d, d)), _effect_at(i) + Vector2(2, 2), tint)


## How full the tile of `what` is.
func _share(what: String) -> float:
	match what:
		"air": return _values.get("air", 0.0) / maxf(_values.get("air_most", 1.0), 1.0)
		"shield": return shield
		"steed": return maxf(steed, 0.0)
		"warmth": return _values.get("warmth", Vitals.COMFORT) / Vitals.COMFORT
	return _values.get(what, Vitals.MAX) / Vitals.MAX


## The colours of the tile of `what`, `own` when nothing is wrong with it.
func _ramp(what: String, own: Array) -> Array:
	if what == "air" and _little_air():
		return RED if int(_values.get("blink", 0.0)) % 2 == 0 else AMBER
	if what == "warmth":
		var v: float = _values.get("warmth", Vitals.COMFORT)
		return BLUE if v < Vitals.COLD else (RED if v > Vitals.HOT else own)
	if what == "steed":
		return AMBER if steed_spent else own
	return RED if urgent(what, _values.get(what, Vitals.MAX)) else own


## The picture and the number of tile `c` (of COLUMNS) that begins at `x`.
func _tile_words(x: int, c: Array) -> void:
	var picture: String = c[1]
	var value: float = shield_left if c[0] == "shield" else _values.get(c[0], 0.0)
	if c[0] == "warmth":
		var v: float = _values.get("warmth", Vitals.COMFORT)
		picture = "warmth_cold" if v < Vitals.COLD else ("warmth_hot" if v > Vitals.HOT else picture)
	var wide := _tile_wide - 1
	var side := _picture_of(picture).get_size()
	_picture(picture, Vector2(x + floorf((wide - side.x) / 2.0), TOP + 2 + floorf((17 - side.y) / 2.0)))
	var long := str(ceili(value)).length() * DIGIT_STEP + 2
	_number(value, x + floori((wide + long) / 2.0) - 1, TOP + 21, RED[2] if urgent(c[0], value) else Color.WHITE)


## The dark ground under `r`; none on the always-on screen, fainter with the frame.
func _ground_of(r: Rect2) -> void:
	if not outlined and _ground > 0.0:
		_canvas.draw_rect(r, Color(GROUND, _ground))


## Health as raised cells left to right: full ones, the one being lost filled from the left in proportion, what was just
## lost pale after it, then empty wells.
func _cells(health: float) -> void:
	if outlined:
		# One rim round all there is, one round the golden health: a rim a cell crossed the heart and the number.
		var full := roundf(cells * _cell_wide * clampf(health / _most, 0.0, 1.0))
		_rim(Rect2(-BLEED, TOP, maxf(full, 1.0), HEALTH_TALL), Color.WHITE)
		_rim(Rect2(-BLEED + cells * _cell_wide, TOP, roundf(gold_cells * _cell_wide * _extra / maxf(gold_cells * CELL_HP, 1.0)), HEALTH_TALL), Color.WHITE)
		return
	for i in cells:
		var top := minf(CELL_HP, _most - i * CELL_HP)
		var from := i * CELL_HP
		_cell(i, clampf((health - from) / top, 0.0, 1.0), clampf((health + _lost - from) / top, 0.0, 1.0), RED)
	for i in gold_cells:
		var share := clampf((_extra - i * CELL_HP) / CELL_HP, 0.0, 1.0)
		_cell(cells + i, share, share, GOLD)


## Cell `i` of the row, filled `share` from the left and pale up to `lost`: lit from above and the left, dark at its foot and
## its right side, a shine on it; empty, a well with a lit foot.
func _cell(i: int, share: float, lost: float, ramp: Array) -> void:
	var c := _canvas
	var r := Rect2(-BLEED + i * _cell_wide, TOP, _cell_wide - 1, HEALTH_TALL)
	var w := roundf(r.size.x * share)
	c.draw_rect(Rect2(r.end.x, r.position.y, 1, r.size.y), LINE)
	if w < r.size.x:
		c.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), LINE)
		c.draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), GROUND_LIT)
		var pale := roundf(r.size.x * lost) - w
		if pale > 0.0:
			c.draw_rect(Rect2(r.position + Vector2(w, 0), Vector2(pale, r.size.y)), LOST)
	if w <= 0.0:
		return
	var tall := r.size.y
	c.draw_rect(Rect2(r.position, Vector2(w, tall)), ramp[1])
	c.draw_rect(Rect2(r.position + Vector2(0, tall - 6), Vector2(w, 3)), ramp[0].lerp(ramp[1], 0.55))
	c.draw_rect(Rect2(r.position + Vector2(0, tall - 3), Vector2(w, 3)), ramp[0])
	if w > 2.0:
		c.draw_rect(Rect2(r.position + Vector2(w - 1, 1), Vector2(1, tall - 1)), ramp[0])
		c.draw_rect(Rect2(r.position + Vector2(0, 1), Vector2(1, tall - 4)), ramp[1].lerp(ramp[2], 0.6))
	c.draw_rect(Rect2(r.position, Vector2(w, 1)), ramp[2])
	if w > 4.0:
		c.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(w - 2, 2)), ramp[1].lerp(ramp[2], 0.45))
		c.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(1, 5)), ramp[2].lightened(0.35))


## Row `r` filled `share` from the left, its end lit.
func _filled_row(r: Rect2, share: float, ramp: Array) -> void:
	var w := roundf(r.size.x * clampf(share, 0.0, 1.0))
	if outlined:
		_rim(Rect2(r.position, Vector2(maxf(w, 1.0), r.size.y)), UiStyle.MUTED)
		return
	if w <= 0.0:
		return
	_canvas.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), ramp[0].lerp(ramp[1], 0.6))
	_canvas.draw_rect(Rect2(r.position.x, r.end.y - 2, w, 2), ramp[0])
	_canvas.draw_rect(Rect2(r.position, Vector2(w, 1)), ramp[2])
	if w < r.size.x:
		_canvas.draw_rect(Rect2(r.position.x + w - 1, r.position.y, 1, r.size.y), ramp[2])


## Tile `r` filled `share` from its foot, the level lit.
func _filled_tile(r: Rect2, share: float, ramp: Array) -> void:
	var h := roundf(r.size.y * clampf(share, 0.0, 1.0))
	if share > 0.0:
		h = maxf(h, 1.0)
	var fill := Rect2(r.position.x, r.end.y - h, r.size.x, h)
	if outlined:
		_rim(fill, UiStyle.MUTED)
	elif h > 0.0:
		_canvas.draw_rect(fill, ramp[0].lerp(ramp[1], 0.55))
		_canvas.draw_rect(Rect2(fill.position, Vector2(fill.size.x, 1)), ramp[2])


## The rim of `r` a pixel wide, nothing in it (the always-on screen).
func _rim(r: Rect2, color: Color) -> void:
	if r.size.x < 1.0 or r.size.y < 1.0:
		return
	_canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), color)
	_canvas.draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), color)
	_canvas.draw_rect(Rect2(r.position, Vector2(1, r.size.y)), color)
	_canvas.draw_rect(Rect2(r.end.x - 1, r.position.y, 1, r.size.y), color)


## Where the tile of effect `i` stands: two in a column after the rest, one alone in the middle; or in a row under it.
func _effect_at(i: int) -> Vector2:
	if _effects_below:
		return Vector2(i * EFFECT_STEP, HEIGHT + 4)
	var y := (i % EFFECT_ROWS) * EFFECT_STEP if debuffs.size() > 1 else (HEIGHT - EFFECT) / 2
	return Vector2(_effects_x() + 3 + (i / EFFECT_ROWS) * EFFECT_STEP, y)


## The ground of an effect's tile: green when it `helps`, else red.
func _effect_ground(at: Vector2, helps: bool) -> void:
	if outlined:
		return
	var edge: Color = GREEN[1] if helps else UiStyle.DANGER
	_canvas.draw_rect(Rect2(at + Vector2(1, 0), Vector2(EFFECT - 2, EFFECT)), edge.darkened(0.35))
	_canvas.draw_rect(Rect2(at + Vector2(0, 1), Vector2(EFFECT, EFFECT - 2)), edge.darkened(0.35))
	_canvas.draw_rect(Rect2(at + Vector2.ONE, Vector2(EFFECT - 2, EFFECT - 2)), Color("#1c2414") if helps else Color("#2c1612"))
	_canvas.draw_rect(Rect2(at + Vector2(1, EFFECT - 1), Vector2(EFFECT - 2, 1)), edge)


## Picture `name` (of PICTURES) at `at`; its rim on the always-on screen.
func _picture(name: String, at: Vector2) -> void:
	var tex := _picture_of(name)
	if outlined and UiStyle.rim_of(tex) != null:
		tex = UiStyle.rim_of(tex)
	_canvas.draw_texture(tex, at)


## `value` in whole ones, its last digit ending at `right`, its top at `y`.
func _number(value: float, right: float, y: float, color := Color.WHITE) -> void:
	var text := str(maxi(ceili(value), 0))
	var x := right - text.length() * DIGIT_STEP
	for d in text:
		_canvas.draw_texture(_picture_of(d), Vector2(x, y - 1), color)
		x += DIGIT_STEP


## The picture of PICTURES or the digit `name`, cut from the sheet once into the interface's page.
static func _picture_of(name: String) -> Texture2D:
	if _pictures.is_empty():
		var sheet := Content.picture(SHEET)
		if sheet == null:
			sheet = Image.create_empty(SHEET_CELL * PICTURES.size(), SHEET_CELL + DIGIT, false, Image.FORMAT_RGBA8)
			sheet.fill(Color.MAGENTA)
		for i in PICTURES.size():
			var img := sheet.get_region(Rect2i(i * SHEET_CELL, 0, SHEET_CELL, SHEET_CELL))
			_keep(PICTURES[i], img.get_region(img.get_used_rect()))
		for i in 10:
			_keep(str(i), sheet.get_region(Rect2i(i * DIGIT, SHEET_CELL, DIGIT, DIGIT)))
	return _pictures[name]


static func _keep(name: String, img: Image) -> void:
	var tex := UiStyle.UiAtlas.add(img, "state:" + name)
	UiStyle.remember(tex, img)
	_pictures[name] = tex


## The game left alone (HudFade): the frame, the fill and the ground of the rows shown `alpha` (what fills them stays whole), and
## the bars' colours `grey` of the way to grey (the always-on screen).
func set_frame(alpha: float, grey: float) -> void:
	if _frame_box.get("modulate_color") is Color and _frame_box.modulate_color.a != alpha:
		_frame_box.modulate_color.a = alpha
		queue_redraw()
	if _ground != alpha:
		_ground = alpha
		_canvas.queue_redraw()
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
