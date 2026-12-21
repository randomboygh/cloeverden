extends StyleBox
## A frame drawn from a picture cut in nine (corners kept, sides and middle stretched),
## like StyleBoxTexture, but as nine plain rects of UiAtlas's page instead of one
## nine-patch: the renderer joins rects of one texture into one call with the icons and
## the frames round them, and starts a new call at every nine-patch (UiAtlas). Drawn
## alike to the pixel: a nine-patch maps each stretched part linearly, as a rect does.
## UiStyle makes them (_nine_patch); its callers set the margins, the middle and the tint.
## Its fields are exported so that `duplicate()` (a box padded anew) copies them.

## The picture, a region of UiAtlas's page.
@export var texture: Texture2D
## Pixels of the picture kept whole at each side.
@export var texture_margin_left := 0.0
@export var texture_margin_top := 0.0
@export var texture_margin_right := 0.0
@export var texture_margin_bottom := 0.0
## Whether the middle is drawn (off: only the border).
@export var draw_center := true
## The tint of the whole frame.
@export var modulate_color := Color.WHITE
## Whether the frame catches the sun's or the moon's light (UiLight): a short bright
## streak on the lighter band inside its outline, where the light falls (`_draw_glint`).
@export var glint := false

const UiLight := preload("res://src/client/common/ui_light.gd")
const UiAtlas := preload("res://src/client/common/ui_atlas.gd")
## The band the glint lies on: pixels in from the outline, and its width.
const BAND_IN := 2.0
const BAND := 2.0


func set_texture_margin_all(m: float) -> void:
	texture_margin_left = m
	texture_margin_top = m
	texture_margin_right = m
	texture_margin_bottom = m


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	draw_tinted(to_canvas_item, rect, Color.WHITE)


## Draws the frame on `to_canvas_item` with its tint times `tint`: a cell faded by its own
## colours rather than by its modulate, which would start a new call (HotbarSlot.fade).
func draw_tinted(to_canvas_item: RID, rect: Rect2, tint: Color) -> void:
	var color := modulate_color * tint
	if texture == null or color.a <= 0.0:
		return
	var src := Rect2(Vector2.ZERO, texture.get_size())
	var rid := texture.get_rid()
	if texture is AtlasTexture:
		src = (texture as AtlasTexture).region
	# A frame smaller than its corners shows a part of each, as a nine-patch does.
	var l := minf(texture_margin_left, rect.size.x * 0.5)
	var r := minf(texture_margin_right, rect.size.x - l)
	var t := minf(texture_margin_top, rect.size.y * 0.5)
	var b := minf(texture_margin_bottom, rect.size.y - t)
	var xs := [rect.position.x, rect.position.x + l, rect.end.x - r, rect.end.x]
	var ys := [rect.position.y, rect.position.y + t, rect.end.y - b, rect.end.y]
	var us := [src.position.x, src.position.x + texture_margin_left, src.end.x - texture_margin_right, src.end.x]
	var vs := [src.position.y, src.position.y + texture_margin_top, src.end.y - texture_margin_bottom, src.end.y]
	for j in 3:
		for i in 3:
			if i == 1 and j == 1 and not draw_center:
				continue
			var d := Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])
			if d.size.x <= 0.0 or d.size.y <= 0.0:
				continue
			var s := Rect2(us[i], vs[j], us[i + 1] - us[i], vs[j + 1] - vs[j])
			if d.size.x < s.size.x and (i != 1):
				# A corner cut short shows its outer pixels, as a nine-patch does.
				if i == 2:
					s.position.x = s.end.x - d.size.x
				s.size.x = d.size.x
			if d.size.y < s.size.y and (j != 1):
				if j == 2:
					s.position.y = s.end.y - d.size.y
				s.size.y = d.size.y
			RenderingServer.canvas_item_add_texture_rect_region(to_canvas_item, d, rid, s, color, false, true)
	if glint and UiLight.lit() and draw_center:
		_draw_glint(to_canvas_item, rect, tint.a * modulate_color.a)


## The glint: on the top band a streak, a gap and a short tail (`==== ==`), slid along
## the edge towards the light's side of the screen; on the side the light comes from a
## short upright streak, lower as the light is lower. Whole pixels of one colour (the art's
## rule: no gradients), drawn from UiAtlas's white pixel: the same page as the frame, so the
## same call. Five rects at most a frame drawn anew.
func _draw_glint(to_canvas_item: RID, rect: Rect2, alpha: float) -> void:
	var w := floorf(rect.size.x)
	var h := floorf(rect.size.y)
	if w < 16.0 or h < 12.0:
		return
	var look := UiLight.look
	var c := UiLight.color()
	c.a *= alpha
	if look == 1:
		c.a = minf(1.0, c.a / UiLight.MOST)
	var tex := UiAtlas.white()
	var rid := tex.get_rid()
	var white := (tex as AtlasTexture).region if tex is AtlasTexture else Rect2(Vector2.ONE, Vector2.ONE)
	var left := floorf(rect.position.x)
	var top := floorf(rect.position.y)
	var inner := BAND_IN + BAND
	var right := UiLight.side >= 0.5
	var far := absf(UiLight.side - 0.5) >= 0.2
	if look == 3:
		# The whole lit edge glows faintly: the top band and the band on the light's side.
		var rim := Color(c, minf(1.0, c.a * 0.7))
		_add(to_canvas_item, Rect2(left + BAND_IN, top + BAND_IN, w - 2.0 * BAND_IN, BAND), rid, white, rim)
		if far:
			var rx := left + w - BAND_IN - BAND if right else left + BAND_IN
			_add(to_canvas_item, Rect2(rx, top + inner, BAND, h - inner - BAND_IN), rid, white, rim)
	var streak := clampf(roundf(w * (0.28 if look == 1 else 0.16)), 6.0 if look == 1 else 4.0, 24.0 if look == 1 else 14.0)
	var tail := 3.0 if look == 1 else 2.0
	var run := streak + 2.0 + tail + (3.0 if look == 1 else 0.0)
	var room := w - 2.0 * inner - run
	var lit_x := -1.0
	if room >= 0.0:
		var at := left + inner + roundf(room * UiLight.side)
		var y := top + BAND_IN
		# Mirrored when the light is on the right: the tail points away from it.
		var parts := [streak, 2.0, tail]
		if look == 1:
			parts.append_array([2.0, 1.0])
		if right:
			parts.reverse()
		var x := at
		for k in parts.size():
			if (k % 2 == 0):
				_add(to_canvas_item, Rect2(x, y, parts[k], BAND), rid, white, c)
			x += parts[k]
		lit_x = at + run - 1.0 if right else at
	if look == 2 and lit_x >= 0.0:
		# A little four-pointed star on the outline at the streak's lit end.
		var star := Color(c, minf(1.0, c.a / UiLight.MOST))
		var cx := lit_x
		var cy := top + 1.0
		_add(to_canvas_item, Rect2(cx - 2.0, cy, 5.0, 1.0), rid, white, star)
		_add(to_canvas_item, Rect2(cx, cy - 2.0, 1.0, 5.0), rid, white, star)
	# The side streak only when the light is well to one side.
	if not far:
		return
	var tall := clampf(roundf(h * (0.3 if look == 1 else 0.18)), 3.0, 16.0 if look == 1 else 10.0)
	if h - 2.0 * inner - tall < 0.0:
		return
	var drop := roundf((h - 2.0 * inner - tall) * 0.5 * (1.0 - UiLight.height))
	var sx := left + w - BAND_IN - BAND if right else left + BAND_IN
	_add(to_canvas_item, Rect2(sx, top + inner + drop, BAND, tall), rid, white, c)


static func _add(to_canvas_item: RID, d: Rect2, rid: RID, s: Rect2, c: Color) -> void:
	RenderingServer.canvas_item_add_texture_rect_region(to_canvas_item, d, rid, s, c, false, true)
