extends Control
## DRAFT for the owner's review: the controls card in three looks over the real HUD:
## "list" (a picture and what it does), "marks" (words by the real buttons), "numbers" (a list
## and numbers on the real buttons).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Body := preload("res://src/shared/game/body.gd")
const HAND := preload("res://assets/ui/hand.png")
const CELL := 0.5

const FINGER := [
	"....kk........",
	"...kwwk.......",
	"...kwwk.......",
	"...kwwk.......",
	"...kwwkkk.....",
	"...kwwkwwkk...",
	"...kwwkwwkwk..",
	".kkkwwwwwwwwk.",
	"kwwkwwwwwwwwk.",
	"kwwwwwwwwwwwk.",
	".kwwwwwwwwwwk.",
	"..kwwwwwwwwwk.",
	"..kwwwwwwwwk..",
	"...kwwwwwwwk..",
	"...kmmmmmmmk..",
	"....kkkkkkk...",
]
const TREE := [
	"......kkkkk.......",
	"....kkgggggkk.....",
	"...kggggggggdk....",
	"..kgggGgggggddk...",
	"..kggggggggggdk...",
	".kgggggggGgggddk..",
	".kgGggggggggdddk..",
	".kgggggggggggddk..",
	"..kgggggggggddk...",
	"..kkddgggddddkk...",
	"....kkdddddkk.....",
	"......ktnkk.......",
	"......ktnk........",
	"......ktnk........",
	".....kttnnk.......",
	"......kkkk........",
]
const MOUSE := [
	"....kkkkkkkkk....",
	"..kkaaakkkaaakk..",
	".kaaaaakwkaaaaek.",
	".kaaaaakwkaaaaek.",
	"kaaaaaakwkaaaaaek",
	"kaaaaaakwkaaaaaek",
	"kaaaaaakkkaaaaaek",
	"kaaaaaaakaaaaaeek",
	"kkkkkkkkkkkkkkkkk",
	"kwwwwwwwwwwwwwwmk",
	"kwwwwwwwwwwwwwwmk",
	"kwwwwwwwwwwwwwwmk",
	"kwwwwwwwwwwwwwwmk",
	"kwwwwwwwwwwwwwwmk",
	"kwwwwwwwwwwwwwwmk",
	"kwwwwwwwwwwwwwmmk",
	".kwwwwwwwwwwwwmk.",
	".kwwwwwwwwwwwmmk.",
	"..kwwwwwwwwwmmk..",
	"...kkmmmmmmmkk...",
	".....kkkkkkk.....",
]
const INKS := {"k": "#0f0a06", "w": "#f3e7cc", "m": "#c9b896", "a": "#e9b44c", "e": "#b98a2c",
	"g": "#6f9e3f", "G": "#96c05a", "d": "#4c7a30", "t": "#8a5a32", "n": "#5f3c22"}

static var _made := {}
## What of the HUD has no words of its own: a tag goes over it only with no other room.
var _soft: Array[Rect2] = []

var hud
var look := "list"
var touch := true
var shade_a := 0.62
## The figure's middle and the hole of light round it (UI px).
var figure := Vector2.ZERO
var hole := 0.0
var _lit := {}
var _lines := []
var _panel: PanelContainer
var _taken: Array[Rect2] = []


func _init(h, l: String, t: bool) -> void:
	hud = h
	look = l
	touch = t


static func art(rows: Array) -> Texture2D:
	if not _made.has(rows):
		var img := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				if INKS.has(rows[y][x]):
					img.set_pixel(x, y, Color(INKS[rows[y][x]]))
		_made[rows] = ImageTexture.create_from_image(img)
	return _made[rows]


## `rows` with colour letters swapped as `swap` says.
static func art_as(rows_: Array, swap: Dictionary) -> Texture2D:
	return art(rows_.map(func(r: String) -> String:
		var o := ""
		for ch in r:
			o += String(swap.get(ch, ch))
		return o))


## A mouse with only one of its buttons lit.
static func mouse(right: bool) -> Texture2D:
	return art(MOUSE.map(func(r: String) -> String:
		var o := ""
		for i in r.length():
			var ch := r[i]
			if ch in ["a", "e"] and (i > 8) != right:
				ch = "w" if ch == "a" else "m"
			o += ch
		return o))


static func paper_finger() -> Texture2D:
	return art_as(FINGER, {"w": "a", "m": "e"})


## The rows: [id, title, about, the real control].
func rows() -> Array:
	if touch:
		return [
			["stick", "Ходить", "Веди стик туда, куда идти", hud.stick],
			["act", "Действие", "Рубить, копать, собирать перед собой", hud.action_button],
			["jump", "Прыжок", "Запрыгнуть на уступ", hud._jump],
			["tap", "Коснись дерева, куста, земли", "Персонаж сам подойдёт и сделает", null],
			["bag", "Сумка", "Вещи, крафт и одежда", hud._bag_button],
			["level", "Уровень", "Заглянуть в пещеру или под крышу", hud.level_shown()],
			["camera", "Камера", "Повернуть и наклонить вид", hud.cross_shown()],
			["hold", "Держи палец на кнопке", "Покажется её название", null],
		]
	return [
		["act", "Действие перед собой", "", null], ["slots", "Вещь с панели в руку", "", hud.hotbar],
		["bag", "Сумка и крафт", "", hud._bag_button], ["map", "Карта", "", hud.minimap],
		["level", "Уровень ниже и выше", "", hud.level_shown()], ["camera", "Повернуть камеру", "", hud.cross_shown()],
		["tip", "Что сделают руки", "", null], ["menu", "Меню", "", null],
	]


func open() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(self)
	size = hud.size
	_find_figure()
	var shade := Control.new()
	shade.size = size
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.draw.connect(_draw_shade.bind(shade))
	add_child(shade)
	match look:
		"list": _list(false)
		"numbers": _list(true)
		"marks": _marks()


func close() -> void:
	for c in _lit:
		c.z_index = _lit[c]
	get_parent().remove_child(self)
	queue_free()


func light(c: Control) -> void:
	if c != null and not _lit.has(c):
		_lit[c] = c.z_index
		c.z_index = 1


func rect_of(c: Control) -> Rect2:
	return get_global_transform().affine_inverse() * c.get_global_rect()


func _find_figure() -> void:
	var game = hud.game
	var up := get_global_transform().affine_inverse()
	var foot: Vector2 = up * (game.view.screen_of(game.player.position) as Vector2)
	var head: Vector2 = up * (game.view.screen_of(game.player.position + Vector3(0.0, Body.HEIGHT * CELL, 0.0)) as Vector2)
	figure = ((foot + head) * 0.5).floor()
	hole = roundf(absf(foot.y - head.y) * 0.5 + 18.0) if look == "marks" else 0.0


## Darkness over everything but an octagon of light round the figure, its edge in two steps.
func _draw_shade(c: Control) -> void:
	var dark := Color(0.03, 0.03, 0.04, shade_a)
	if hole <= 0.0:
		c.draw_rect(Rect2(Vector2.ZERO, size), dark)
		return
	var r := int(hole) + 6
	var top := figure.y - r
	c.draw_rect(Rect2(0, 0, size.x, top), dark)
	c.draw_rect(Rect2(0, figure.y + r, size.x, size.y - figure.y - r), dark)
	for y in range(-r, r):
		var row := figure.y + y
		var last := 0.0
		for step: Array in [[r, 1.0], [r - 3, 0.62], [r - 6, 0.3]]:
			var w := _oct_half(step[0], y)
			var col := Color(dark, dark.a * float(step[1]))
			if step[0] == r:
				c.draw_rect(Rect2(0, row, figure.x - w, 1), col)
				c.draw_rect(Rect2(figure.x + w, row, size.x - figure.x - w, 1), col)
			else:
				c.draw_rect(Rect2(figure.x - last, row, last - w, 1), col)
				c.draw_rect(Rect2(figure.x + w, row, last - w, 1), col)
			last = w


## Half the width of an octagon of half-side `r` on the row `y` from its middle.
static func _oct_half(r: int, y: int) -> float:
	var a := absf(y + 0.5)
	if a >= r:
		return 0.0
	var k := roundf(r * 0.58)
	return float(r) if a <= r - k else floorf(r - (a - (r - k)))


# --- Pictures ------------------------------------------------------------------------

func pic(id: String, side := 34) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(side, side)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(_draw_pic.bind(c, id))
	return c


func _oct(c: Control, at: Vector2, r: float, color: Color) -> void:
	var k := roundf(r * 0.4)
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-r + k, -r), at + Vector2(r - k, -r), at + Vector2(r, -r + k),
		at + Vector2(r, r - k), at + Vector2(r - k, r), at + Vector2(-r + k, r), at + Vector2(-r, r - k), at + Vector2(-r, -r + k)]), color)


func _tex(c: Control, t: Texture2D, at: Vector2, k := 1.0) -> void:
	c.draw_texture_rect(t, Rect2((at - t.get_size() * k * 0.5).floor(), t.get_size() * k), false)


func _say(c: Control, text: String, at: Vector2, color: Color) -> void:
	c.draw_string(UiStyle.font(), (at - Vector2(text.length() * 4, -4)).floor(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, color)


## Three strokes over a fingertip at `at`: a tap.
func _ripple(c: Control, at: Vector2, color := UiStyle.ACCENT) -> void:
	c.draw_rect(Rect2(at + Vector2(-1, -5), Vector2(2, 3)), color)
	for s: int in [-1, 1]:
		for i in 2:
			c.draw_rect(Rect2(at + Vector2((4 + i) * s - (1 if s < 0 else 0), -2 - i), Vector2(1, 1)).grow_individual(0, 0, 0 if s > 0 else 0, 1), color)


func _draw_pic(c: Control, id: String) -> void:
	var m := (c.size * 0.5).floor()
	var full := Rect2(Vector2.ZERO, c.size)
	match id:
		"stick":
			_oct(c, m, 17, UiStyle.EDGE)
			_oct(c, m, 15, UiStyle.HIGHLIGHT)
			_oct(c, m, 13, UiStyle.BUTTON)
			_oct(c, m, 9, UiStyle.WELL_SHADE)
			_oct(c, m + Vector2(3, -2), 7, UiStyle.EDGE)
			_oct(c, m + Vector2(3, -2), 6, Color("#8f7d5c"))
			_oct(c, m + Vector2(3, -3), 5, UiStyle.MUTED)
		"act":
			c.draw_style_box(UiStyle.octagon(UiStyle.ACCENT, UiStyle.ACCENT_DARK), full)
			_tex(c, HAND, m + Vector2(0, -1))
		"jump":
			c.draw_style_box(UiStyle.octagon(UiStyle.BUTTON, UiStyle.BUTTON_SHADE), full.grow(-2))
			_tex(c, UiStyle.icon("up"), m + Vector2(0, -1))
		"bag":
			c.draw_style_box(UiStyle.panel(), full)
			_tex(c, UiStyle.icon("backpack"), m)
		"level":
			c.draw_style_box(UiStyle.panel(), full)
			_say(c, "Ур.", m + Vector2(1, -5), UiStyle.INK)
			_say(c, "24", m + Vector2(1, 6), UiStyle.INK)
		"camera":
			c.draw_style_box(UiStyle.panel(), full.grow_individual(0, -4, 0, -4))
			_say(c, "0°", m + Vector2(2, 0), UiStyle.INK)
		"tap":
			_tex(c, art(TREE), Vector2(13, 13), 1.0)
			_tex(c, art(FINGER), Vector2(22, 24))
		"hold":
			c.draw_style_box(UiStyle.balloon(UiStyle.INK, UiStyle.EDGE), Rect2(1, 0, 32, 11))
			for i in 4:
				c.draw_rect(Rect2(7 + i * 6, 4, 3, 2), UiStyle.DARK_INK)
			c.draw_style_box(UiStyle.panel(), Rect2(4, 13, 26, 20))
			_tex(c, art(FINGER), Vector2(20, 26))
		"finger":
			_tex(c, art(FINGER), m + Vector2(0, 0))


## A key's cap with `text` on it, `side` px at least.
func cap(text: String, side := 0, dark := true) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: StyleBox = UiStyle.button_in("normal", UiStyle.INK).duplicate()
	box.content_margin_left = 6
	box.content_margin_right = 5
	box.content_margin_top = 4
	box.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", box)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.custom_minimum_size = Vector2(maxi(side, 19), maxi(side, 18))
	var l := UiStyle.label(text, UiStyle.DARK_INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


func picture(t: Texture2D, k := 1.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = t.get_size() * k
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: c.draw_texture_rect(t, Rect2(Vector2.ZERO, t.get_size() * k), false))
	return c


func keys_of(id: String) -> Array:
	match id:
		"walk": return ["W", "A", "S", "D"]
		"jump": return ["Пробел"]
		"act": return ["F"]
		"slots": return ["1", "–", "8"]
		"bag": return ["I"]
		"map": return ["M"]
		"level": return ["Q", "E"]
		"camera": return ["[", "]"]
		"tip": return ["Alt"]
		"menu": return ["Esc"]
		"help": return ["H"]
	return []


func keys_row(id: String, on_cream := false) -> HBoxContainer:
	var r := Kit.row(2)
	for k: String in keys_of(id):
		if k == "–":
			r.add_child(UiStyle.label("–", UiStyle.DARK_INK if on_cream else UiStyle.MUTED))
		else:
			r.add_child(cap(k))
	return r


## A round number on amber.
func badge(n: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(18, 18)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		_oct(c, Vector2(9, 9), 9, UiStyle.EDGE)
		_oct(c, Vector2(9, 9), 7, UiStyle.ACCENT)
		c.draw_string(UiStyle.font(), Vector2(5, 13), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.DARK_INK))
	return c


# --- The list ------------------------------------------------------------------------

func _window() -> VBoxContainer:
	_panel = PanelContainer.new()
	_panel.z_index = 2
	add_child(_panel)
	var box := Kit.column(8)
	_panel.add_child(box)
	return box


func _list(numbers: bool) -> void:
	var box := _window()
	box.add_child(Kit.title("Управление"))
	if not touch:
		_keys_window(box)
		box.add_child(Kit.accent_button("Понятно", close))
		return
	var two: bool = (not hud.portrait) and not numbers
	var grid := GridContainer.new()
	grid.columns = 2 if two else 1
	grid.add_theme_constant_override("h_separation", Kit.COLUMN_GAP)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(UiStyle.inset(grid))
	var list := rows()
	if two:
		list = _down(list)
	var n := 0
	for r: Array in list:
		var row := Kit.row(10)
		row.custom_minimum_size.x = Kit.ROW
		if numbers:
			if r[3] != null:
				n += 1
				row.add_child(badge(n))
				light(r[3])
				var on := badge(n)
				on.z_index = 3
				add_child(on)
				var at: Rect2 = rect_of(r[3])
				on.position = (at.position + (Vector2(at.size.x * 0.5 - 9, -5) if r[0] == "stick" else Vector2(-7, -7))).floor()
			else:
				row.add_child(pic("finger", 18))
		else:
			row.add_child(pic(r[0]))
		row.add_child(_words(r[1], r[2]))
		grid.add_child(row)
	box.add_child(Kit.accent_button("Понятно", close))


## `list` in the order of a grid of two columns read down.
static func _down(list: Array) -> Array:
	var half := ceili(list.size() / 2.0)
	var by := []
	for i in half:
		by.append(list[i])
		if i + half < list.size():
			by.append(list[i + half])
	return by


func _words(title: String, about: String) -> VBoxContainer:
	var words := Kit.column(3)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(UiStyle.label(title))
	if about != "":
		words.add_child(UiStyle.label(about, UiStyle.MUTED))
	return words


func _center_note(t: String, color := UiStyle.MUTED) -> Label:
	var l := UiStyle.label(t, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## The keys under the left hand as they lie: W over A S D, the space bar under them.
func _wasd(side := 24) -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var step := side + 2
	c.custom_minimum_size = Vector2(step * 3 - 2, step * 2 - 2)
	for k: Array in [["W", 1, 0], ["A", 0, 1], ["S", 1, 1], ["D", 2, 1]]:
		var key := cap(k[0], side)
		key.position = Vector2(k[1] * step, k[2] * step)
		key.size = Vector2(side, side)
		c.add_child(key)
	return c


func _keys_window(box: VBoxContainer) -> void:
	var halves := Kit.row(Kit.COLUMN_GAP)
	box.add_child(UiStyle.inset(halves))
	var left := Kit.column(5)
	left.custom_minimum_size.x = Kit.ROW
	halves.add_child(left)
	left.add_child(Kit.section("person", "", "Движение"))
	left.add_child(_key_line(_wasd(), "Ходить"))
	var space := cap("Пробел", 20)
	space.custom_minimum_size.x = 76
	left.add_child(_key_line(space, "Прыжок на уступ"))
	left.add_child(Kit.section("menu", "", "Окна"))
	for r: Array in [["bag", "Сумка и крафт"], ["map", "Карта"], ["menu", "Меню"], ["help", "Эта карточка"]]:
		left.add_child(_key_line(keys_row(r[0]), r[1]))
	var right := Kit.column(5)
	right.custom_minimum_size.x = Kit.ROW
	halves.add_child(right)
	right.add_child(Kit.section("take", "", "Руки"))
	right.add_child(_key_line(picture(mouse(false), 2.0), "Левая рука", "Рубить, копать, собирать"))
	right.add_child(_key_line(picture(mouse(true), 2.0), "Правая рука", "То же самое другой вещью"))
	right.add_child(_key_line(keys_row("act"), "Действие перед собой"))
	right.add_child(_key_line(keys_row("slots"), "Вещь с панели в руку"))
	right.add_child(Kit.section("turn_right", "", "Камера"))
	right.add_child(_key_line(keys_row("level"), "Заглянуть ниже и выше"))
	right.add_child(_key_line(keys_row("camera"), "Повернуть вид"))


func _key_line(keys: Control, title: String, about := "") -> Control:
	var row := Kit.row(12)
	var hold := CenterContainer.new()
	hold.custom_minimum_size.x = 76
	hold.add_child(keys)
	row.add_child(hold)
	row.add_child(_words(title, about))
	return row


# --- Words by the real buttons -------------------------------------------------------

const TAG := {
	"stick": ["Ходить", ["up", "right"]],
	"act": ["Рубить, копать, собирать", ["up", "left"]],
	"jump": ["На уступ", ["up", "left"]],
	"bag": ["Сумка и крафт", ["left"]],
	"level": ["Заглянуть ниже и выше", ["left"]],
	"camera": ["Повернуть камеру", ["left"]],
	"slots": ["Вещь с панели в руку", ["up"]],
	"map": ["Карта", ["left"]],
	"menu": ["Меню", ["left", "down"]],
}


## A cream tag of `parts` (controls, or texts).
func paper(parts: Array) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UiStyle.balloon(UiStyle.INK, UiStyle.EDGE, Vector4(7, 5, 7, 6)))
	p.z_index = 2
	var r := Kit.row(6)
	p.add_child(r)
	for part: Variant in parts:
		if part is Control:
			r.add_child(part)
			continue
		var l := UiStyle.label(part, UiStyle.DARK_INK)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("line_spacing", 3)
		r.add_child(l)
	add_child(p)
	p.reset_size()
	return p


func _marks() -> void:
	var list := rows().filter(func(r: Array) -> bool: return r[3] != null)
	for r: Array in list:
		light(r[3])
		_taken.append(rect_of(r[3]).grow(2))
	for c: Control in [hud.hotbar, hud.clock_panel, hud._bag_meter, hud.minimap]:
		if c != null and c.is_visible_in_tree() and not _lit.has(c):
			_soft.append(rect_of(c).grow(1))
	if touch:
		_middle_touch()
	else:
		_middle_keys()
	var screen := Rect2(Vector2.ZERO, size).grow(-4)
	for r: Array in list:
		var t := paper(([] if touch else [keys_row(r[0], true)]) + [TAG[r[0]][0]])
		var at := rect_of(r[3])
		var done := false
		for try: Array in [[9.0, true], [6.0, true], [20.0, true], [32.0, true], [9.0, false], [20.0, false], [32.0, false], [44.0, false], [58.0, false], [74.0, false]]:
			var gap: float = try[0]
			for side: String in TAG[r[0]][1]:
				var spot := _spot(at, t.size, side, gap, (_taken + _soft) if try[1] else _taken, screen)
				if not spot.is_empty():
					t.position = spot[0]
					_taken.append(Rect2(spot[0], t.size).grow(3))
					_lines.append([spot[1], spot[2]])
					done = true
					break
			if done:
				break
		if not done:
			print("no room for ", r[0])
			t.visible = false
	var lines := Control.new()
	lines.z_index = 2
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.draw.connect(_draw_lines.bind(lines))
	add_child(lines)


func _draw_lines(c: Control) -> void:
	for l: Array in _lines:
		var a: Vector2 = l[0]
		var b: Vector2 = l[1]
		var box := Rect2(a, Vector2.ZERO).expand(b)
		c.draw_rect(box.grow(2), UiStyle.EDGE)
		c.draw_rect(Rect2(b, Vector2.ZERO).grow(4), UiStyle.EDGE)
		c.draw_rect(box.grow(1), UiStyle.INK)
		c.draw_rect(Rect2(b, Vector2.ZERO).grow(3), UiStyle.ACCENT)


## A paper with its tail's tip at `at`, over (or, `under`, below) it.
func balloon(parts: Array, at: Vector2, k := 1.0) -> PanelContainer:
	var p := paper(parts)
	p.scale = Vector2(k, k)
	var tail := TextureRect.new()
	tail.texture = UiStyle.balloon_tail(UiStyle.INK, UiStyle.EDGE)
	tail.scale = p.scale
	tail.z_index = 2
	add_child(tail)
	var h := float(UiStyle.BALLOON_TAIL / 2)
	p.position = (at - Vector2(p.size.x * 0.5, p.size.y + h) * k).floor()
	tail.position = Vector2(at.x - UiStyle.BALLOON_TAIL / 2 * k, p.position.y + (p.size.y - 1.0) * k).floor()
	_taken.append(Rect2(p.position, p.size * k).grow(4))
	return p


func _middle_touch() -> void:
	var top := figure - Vector2(0, hole + 8)
	balloon([picture(paper_finger()), "Коснись дерева, куста, земли:\nперсонаж сам подойдёт и сделает"], top)
	var y := figure.y + hole + 14
	var hold := paper([picture(paper_finger()), "Держи палец на кнопке:\nпокажется её название"])
	var ok: Button = Kit.accent_button("Понятно", close)
	ok.z_index = 2
	add_child(ok)
	ok.custom_minimum_size.x = hold.size.x
	ok.reset_size()
	hold.position = Vector2(figure.x - hold.size.x * 0.5, y).floor()
	ok.position = Vector2(figure.x - ok.size.x * 0.5, y + hold.size.y + 6).floor()
	_taken.append(Rect2(hold.position, hold.size).grow(4))
	_taken.append(Rect2(ok.position, ok.size).grow(4))


## The keys round the lit figure: where each leads it, twice as large as the rest.
func _middle_keys() -> void:
	var k := 2.0
	var r := hole + 8.0
	for key: Array in [["W", Vector2(0, -1)], ["A", Vector2(-1, 0)], ["S", Vector2(0, 1)], ["D", Vector2(1, 0)]]:
		var c := cap(key[0], 22)
		c.z_index = 2
		add_child(c)
		c.reset_size()
		c.scale = Vector2(k, k)
		c.position = (figure + (key[1] as Vector2) * (r + c.size.x * k * 0.5) - c.size * k * 0.5).floor()
	var at := figure - Vector2(0, r + 22 * k + 8)
	balloon(["Нажми на дерево, куст, землю:\nперсонаж сам подойдёт и сделает"], at, k)
	for right in [false, true]:
		var words := "Правая\nрука" if right else "Левая\nрука"
		var p := paper([picture(mouse(right), 1.0), words] if right else [words, picture(mouse(right), 1.0)])
		p.scale = Vector2(k, k)
		var x := r + 22 * k + 14
		p.position = (figure + Vector2(x if right else -x - p.size.x * k, -p.size.y * k * 0.5)).floor()
		_taken.append(Rect2(p.position, p.size * k).grow(4))
	var y := figure.y + r + 22 * k + 12
	var pair: Array[PanelContainer] = []
	var wide := 0.0
	for row: Array in [["jump", "Прыжок на уступ"], ["act", "Действие перед собой"]]:
		var p := paper([keys_row(row[0], true), row[1]])
		p.scale = Vector2(k, k)
		pair.append(p)
		wide += p.size.x * k
	wide += 12
	var x2 := figure.x - wide * 0.5
	for p in pair:
		p.position = Vector2(x2, y).floor()
		x2 += p.size.x * k + 12
		_taken.append(Rect2(p.position, p.size * k).grow(4))
	y += pair[0].size.y * k + 12
	var ok: Button = Kit.accent_button("Понятно", close)
	ok.z_index = 2
	add_child(ok)
	ok.custom_minimum_size.x = 160
	ok.reset_size()
	ok.scale = Vector2(k, k)
	ok.position = Vector2(figure.x - ok.size.x * k * 0.5, y).floor()


## Where a tag `s` large goes on `side` of `at`, `gap` from it: [its corner, the line's ends]; [] with no room.
func _spot(at: Rect2, s: Vector2, side: String, gap: float, taken: Array[Rect2], screen: Rect2) -> Array:
	for step in range(0, 60):
		for sign in [1, -1]:
			var d: float = step * 3 * sign
			var p := Vector2.ZERO
			var a := Vector2.ZERO
			var b := Vector2.ZERO
			if side == "left" or side == "right":
				p.y = clampf(at.get_center().y - s.y * 0.5 + d, screen.position.y, screen.end.y - s.y)
				p.x = at.position.x - gap - s.x if side == "left" else at.end.x + gap
				var y := clampf(at.get_center().y, p.y + 5, p.y + s.y - 5)
				if y < at.position.y + 4 or y > at.end.y - 4:
					continue
				a = Vector2(p.x + s.x if side == "left" else p.x, y)
				b = Vector2(at.position.x if side == "left" else at.end.x, y)
			else:
				p.x = clampf(at.get_center().x - s.x * 0.5 + d, screen.position.x, screen.end.x - s.x)
				p.y = at.position.y - gap - s.y if side == "up" else at.end.y + gap
				var x := clampf(at.get_center().x, p.x + 5, p.x + s.x - 5)
				if x < at.position.x + 4 or x > at.end.x - 4:
					continue
				a = Vector2(x, p.y + s.y if side == "up" else p.y)
				b = Vector2(x, at.position.y if side == "up" else at.end.y)
			p = p.floor()
			var r := Rect2(p, s)
			if not screen.encloses(r):
				continue
			var line := Rect2(a, Vector2.ZERO).expand(b).grow(2)
			var ok := true
			for t: Rect2 in taken:
				if t.intersects(r) or (t.intersects(line) and not t.encloses(at)):
					ok = false
					break
			if ok:
				return [p, a.floor(), b.floor()]
	return []


## Puts the panel of the list in the middle once it knows its size.
func settle() -> void:
	if _panel == null:
		return
	_panel.reset_size()
	_panel.position = ((size - _panel.size) * 0.5).floor()
	if hud.portrait and look == "numbers":
		_panel.position.y = floorf((rect_of(hud.cross_shown()).end.y + hud.hotbar.position.y - _panel.size.y) * 0.5)
