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
