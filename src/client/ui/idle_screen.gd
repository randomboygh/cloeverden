extends Control
## The «always on display» screen of a game left alone (HudFade, the setting `fade_hud` 2; the
## user's picks 2026-12-20). Over the world, which the grade turns black with grey outlines
## (grade.gdshader `aod`), it draws the player as a ghost (its frame's pixels: a pale rim and a
## sparse dither inside, as DeathFx's ghost), the interface's parts as bare outlines of their own shapes
## (a pixel wide, cut from their frames' pictures), and at the top
## the time of the device large, the game's name over it and the season, the air, the day and the
## game's time under it, smaller and paler. The first tap or key on it is taken here and only wakes
## the game (HudFade.wake); the screen then fades away and the next one acts.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const PatchBox := preload("res://src/client/common/patch_box.gd")
const UiAtlas := preload("res://src/client/common/ui_atlas.gd")

## The colours: the lines of the frames, the time, the paler words; the ghost's rim and inside.
const LINE := Color(0.5, 0.5, 0.5, 0.8)
const TIME_INK := Color(0.85, 0.85, 0.85)
const PALE := Color(0.5, 0.5, 0.5)
const GHOST_RIM := Color(0.88, 0.94, 1.0, 0.8)
const GHOST_FILL := Color(0.78, 0.86, 1.0, 0.5)
## The time's letters are this many times the font's size, the words over and under it this many.
const TIME_SCALE := 5
const WORDS_SCALE := 1
## The time's middle stands this far down the screen.
const TIME_AT := 0.16
## Seconds between redraws while the screen stands (the time and the player's place).
const REDRAW_EVERY := 0.5
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

var fade
var dark := 0.0
## The player's frame as the screen came: its pixels off the foot, in world pixels, and which are its rim.
var _body: Array[Vector2i] = []
var _rim: Array[bool] = []
## Whether a press was taken here, and its release is taken too.
var _taking := false
var _left := 0.0
## The outlines made of the frames' pictures (_outline_of), by the picture's id; the plain one.
static var _rims := {}
static var _plain: StyleBoxFlat


func _init(f) -> void:
	fade = f
	name = "IdleScreen"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Over the toasts (Hud.TOASTS_Z) and the windows.
	z_index = 2
	visible = false


func set_dark(value: float) -> void:
	if value > 0.0 and dark == 0.0:
		_read_body()
	dark = value
	visible = dark > 0.0
	modulate.a = dark
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_left -= delta
	if _left <= 0.0:
		_left = REDRAW_EVERY
		queue_redraw()


## The first press on the standing screen only wakes the game, and its release goes with it.
func _input(event: InputEvent) -> void:
	var pointer := event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey \
		or event is InputEventJoypadButton
	if _taking:
		if pointer or event is InputEventScreenDrag or event is InputEventMouseMotion:
			get_viewport().set_input_as_handled()
			if pointer and not event.is_pressed():
				_taking = false
		return
	if pointer and event.is_pressed() and not event.is_echo() and fade.on_display():
		get_viewport().set_input_as_handled()
		_taking = true
		fade.wake()


## The player's frame as it stands now, read once as the screen comes (an image off the GPU).
func _read_body() -> void:
	_body.clear()
	_rim.clear()
	var player = fade.hud.game.get("player") if fade.hud.game != null else null
	if player == null or player.sheet == null or player.sheet.texture == null:
		return
	var img: Image = player.sheet.texture.get_image()
	if img == null:
		return
	var size: Vector2i = player.sheet.frame_size
	var f: Vector4 = player.sheet.frame_uv(player.drawn_facing(), player.anim, player.anim_time)
	var flip := f.z < 0.0
	var x0 := roundi((f.x + f.z if flip else f.x) * img.get_width())
	var y0 := roundi(f.y * img.get_height())
	var solid := {}
	for y in size.y:
		for x in size.x:
			var sx := size.x - 1 - x if flip else x
			if img.get_pixel(x0 + sx, y0 + y).a >= 0.5:
				solid[Vector2i(x, y)] = true
	var top := Vector2i(-size.x / 2, -size.y)
	for p: Vector2i in solid:
		_body.append(top + p)
		_rim.append(not (solid.has(p + Vector2i.LEFT) and solid.has(p + Vector2i.RIGHT)
			and solid.has(p + Vector2i.UP) and solid.has(p + Vector2i.DOWN)))


func _draw() -> void:
	if dark <= 0.0:
		return
	var back := get_global_transform_with_canvas().affine_inverse()
	_draw_ghost(back)
	for c: Control in fade.parts():
		if c.visible:
			_outlines(c, back)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_time()


## The player as a ghost where it stands on the screen.
func _draw_ghost(back: Transform2D) -> void:
	var game = fade.hud.game
	var view = game.get("view")
	if view == null or _body.is_empty():
		return
	var foot: Vector2 = (PixelView.screen_plane(game.player.position) * PixelView.PIXELS_PER_UNIT).round()
	var s: float = view.view_scale
	var size: Vector2 = back.get_scale() * s
	for i in _body.size():
		var w := foot + Vector2(_body[i])
		var o: float = (BAYER[posmod(int(w.y), 4) * 4 + posmod(int(w.x), 4)] + 0.5) / 16.0
		if not _rim[i] and o >= 0.4:
			continue
		var at: Vector2 = back * (view.container.position + (w - view.origin_px) * s)
		draw_rect(Rect2(at, size), GHOST_RIM if _rim[i] else GHOST_FILL)


## The outlines of control `c` and of the buttons, cells and panels in it, each its own shape.
func _outlines(c: Control, back: Transform2D) -> void:
	var box := _box_of(c)
	if box == null and c == fade.hud.minimap:
		box = _plain_outline()
	if box != null or c == fade.hud.stick:
		draw_set_transform_matrix(back * c.get_global_transform_with_canvas())
		if c == fade.hud.stick:
			_stick_outline(c)
		else:
			_outline_of(box).draw(get_canvas_item(), Rect2(Vector2.ZERO, c.size))
		if not c is PanelContainer:
			return
	for k in c.get_children():
		if k is Control and k.visible:
			_outlines(k, back)


## The frame control `c` is drawn with: a cell's own, a button's, a panel's.
static func _box_of(c: Control) -> StyleBox:
	var own = c.get("_box")
	if own is PatchBox:
		return own
	if c is Button:
		return c.get_theme_stylebox("normal")
	if c is PanelContainer:
		return c.get_theme_stylebox("panel")
	return null


## The outline of frame `box`: a frame of the same picture cut to its rim (its opaque pixels beside a
## clear one or the picture's edge), a pixel wide, in LINE; made once for each picture. A frame not
## drawn from a picture is outlined as its rect.
static func _outline_of(box: StyleBox) -> StyleBox:
	if not box is PatchBox or box.texture == null:
		return _plain_outline()
	var tex: Texture2D = box.texture
	var key := tex.get_instance_id()
	if _rims.has(key):
		return _rims[key]
	var img: Image = UiAtlas.image_of(tex)
	if img == null:
		img = tex.get_image()
	var out: StyleBox = _plain_outline()
	if img != null:
		var rim := Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
		rim.fill(Color(0, 0, 0, 0))
		var w := img.get_width()
		var h := img.get_height()
		for y in h:
			for x in w:
				if img.get_pixel(x, y).a < 0.5:
					continue
				var edge := x == 0 or y == 0 or x == w - 1 or y == h - 1
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					if not edge and img.get_pixel(x + d.x, y + d.y).a < 0.5:
						edge = true
				if edge:
					rim.set_pixel(x, y, Color.WHITE)
		var pb := PatchBox.new()
		pb.texture = UiAtlas.add(rim)
		pb.texture_margin_left = box.texture_margin_left
		pb.texture_margin_top = box.texture_margin_top
		pb.texture_margin_right = box.texture_margin_right
		pb.texture_margin_bottom = box.texture_margin_bottom
		pb.modulate_color = LINE
		out = pb
	_rims[key] = out
	return out


static func _plain_outline() -> StyleBox:
	if _plain == null:
		_plain = StyleBoxFlat.new()
		_plain.draw_center = false
		_plain.set_border_width_all(1)
		_plain.border_color = LINE
	return _plain


## The stick's octagon and its knob's, as TouchStick draws them, a pixel wide.
func _stick_outline(stick: Control) -> void:
	var c: Vector2 = (stick.size * 0.5).floor()
	_octagon_line(c, stick.RADIUS)
	_octagon_line((c + stick.value * stick.RADIUS).floor(), stick.RADIUS * 0.4 + 2.0)


func _octagon_line(c: Vector2, r: float) -> void:
	r = roundf(r)
	var k := roundf(r * 0.4)
	var h := Vector2(0.5, 0.5)
	var pts := PackedVector2Array([c + Vector2(-r + k, -r), c + Vector2(r - k, -r), c + Vector2(r, -r + k),
		c + Vector2(r, r - k), c + Vector2(r - k, r), c + Vector2(-r + k, r), c + Vector2(-r, r - k),
		c + Vector2(-r, -r + k), c + Vector2(-r + k, -r)])
	for i in pts.size():
		pts[i] += h
	draw_polyline(pts, LINE, 1.0)


## The time of the device, the game's name over it, the season, the air, the day and the game's time under it.
func _draw_time() -> void:
	var font := UiStyle.font()
	var now := Time.get_time_dict_from_system()
	var time := "%02d:%02d" % [now.hour, now.minute]
	var big := UiStyle.FONT_SIZE * TIME_SCALE
	var small := UiStyle.FONT_SIZE * WORDS_SCALE
	var mid := Vector2(size.x / 2.0, size.y * TIME_AT)
	var w := UiStyle.text_width(time, big)
	draw_string(font, Vector2(mid.x - w / 2.0, mid.y + big / 2.0), time, HORIZONTAL_ALIGNMENT_LEFT, -1, big, TIME_INK)
	var title := Lang.t("[game_name]")
	w = UiStyle.text_width(title, small)
	draw_string(font, Vector2(mid.x - w / 2.0, mid.y - big / 2.0 - small), title, HORIZONTAL_ALIGNMENT_LEFT, -1, small, PALE)
	var stats: String = fade.hud.clock_text()
	w = UiStyle.text_width(stats, small)
	draw_string(font, Vector2(mid.x - w / 2.0, mid.y + big / 2.0 + small * 3.0), stats, HORIZONTAL_ALIGNMENT_LEFT, -1, small, PALE)
