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
## Whether the frame catches the sun's or the moon's light (UiLight): its lighter band
## inside the outline glows where the light falls and lies in shade away from it (`_draw_glint`).
@export var glint := false
## Pixels cut off each corner of the frame's shape (the octagon of the touch buttons): the glint
## keeps to the straight edges between.
@export var corner_cut := 0.0
## Pixels cut out of the frame's top right corner, none when zero: the outline goes round them, for a panel round
## what stands beside it (UiStyle.notched_well). Such a frame has no glint.
@export var notch := Vector2.ZERO

const UiLight := preload("res://src/client/common/ui_light.gd")
const UiAtlas := preload("res://src/client/common/ui_atlas.gd")
## The band the glint lies on: pixels in from the outline, and its width.
const BAND_IN := 2.0
const BAND := 2.0
## How bright the lit edges glow, as a share of the streak's see-through.
const RIM := 0.5
## The shade on the edges away from the light, at the light's full strength.
const SHADE := Color(0.0, 0.0, 0.0, 0.35)
## Steps of a button's light by its height in its panel, the least of it at the bottom, and a button's share at the top.
const NEAR_STEPS := 4.0
const NEAR_LEAST := 0.5
const BUTTON_LIGHT := 0.95
## UI pixels apart at most for buttons to count as side by side (_streak_here).
const NEAR := 12.0
## Metas of a list whose buttons count as one after another whatever words stand between them, and of what
## starts a new run in it (Kit.one_streak, Kit.section): _first_in_list.
const STREAK_LIST := "streak_list"
const STREAK_BREAK := "streak_break"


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
	if notch != Vector2.ZERO:
		_draw_notched(to_canvas_item, rect, src, rid, color)
		return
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


## The frame with its corner cut out (`notch`), part by part.
func _draw_notched(to_canvas_item: RID, rect: Rect2, src: Rect2, rid: RID, color: Color) -> void:
	for p: Array in notch_parts(rect.size, src.size):
		RenderingServer.canvas_item_add_texture_rect_region(to_canvas_item, Rect2(rect.position + p[0].position, p[0].size), rid,
			Rect2(src.position + p[1].position, p[1].size), color, false, true)


## The parts a frame `end` large with its corner cut out is drawn of, [where in the frame, where in its picture `n`
## large] each: those of the picture's nine laid along the cut's edges too, the outline turning round the cut's inner
## corner. No two of them lie over each other, as the fill may be see-through.
func notch_parts(end: Vector2, n: Vector2) -> Array:
	var lt := Vector2(texture_margin_left, texture_margin_top)
	var rb := Vector2(texture_margin_right, texture_margin_bottom)
	# The cut's inner corner, and the same less the frame's right side.
	var cut := Vector2(end.x - notch.x, notch.y)
	var tab := cut.x - rb.x
	# Each from its corner to the one across, in the frame and in the picture.
	var parts := [
		[Vector2.ZERO, lt, Vector2.ZERO, lt],
		[Vector2(lt.x, 0.0), Vector2(tab, lt.y), Vector2(lt.x, 0.0), Vector2(n.x - rb.x, lt.y)],
		[Vector2(tab, 0.0), Vector2(cut.x, lt.y), Vector2(n.x - rb.x, 0.0), Vector2(n.x, lt.y)],
		[Vector2(0.0, lt.y), Vector2(lt.x, end.y - rb.y), Vector2(0.0, lt.y), Vector2(lt.x, n.y - rb.y)],
		[lt, Vector2(tab, cut.y + lt.y), lt, n - rb],
		[Vector2(tab, lt.y), cut, Vector2(n.x - rb.x, lt.y), Vector2(n.x, n.y - rb.y)],
		# Past the inner corner the band beside the outline goes on down and the outline turns right.
		[Vector2(tab, cut.y), Vector2(cut.x - BAND_IN, cut.y + lt.y), Vector2(n.x - rb.x, lt.y), Vector2(n.x - BAND_IN, n.y - rb.y)],
		[Vector2(cut.x - BAND_IN, cut.y), Vector2(end.x - rb.x, cut.y + lt.y), Vector2(lt.x, 0.0), Vector2(n.x - rb.x, lt.y)],
		[Vector2(end.x - rb.x, cut.y), Vector2(end.x, cut.y + lt.y), Vector2(n.x - rb.x, 0.0), Vector2(n.x, lt.y)],
		[Vector2(lt.x, cut.y + lt.y), end - rb, lt, n - rb],
		[Vector2(end.x - rb.x, cut.y + lt.y), Vector2(end.x, end.y - rb.y), Vector2(n.x - rb.x, lt.y), Vector2(n.x, n.y - rb.y)],
		[Vector2(0.0, end.y - rb.y), Vector2(lt.x, end.y), Vector2(0.0, n.y - rb.y), Vector2(lt.x, n.y)],
		[Vector2(lt.x, end.y - rb.y), Vector2(end.x - rb.x, end.y), Vector2(lt.x, n.y - rb.y), Vector2(n.x - rb.x, n.y)],
		[end - rb, end, n - rb, n],
	]
	return parts.map(func(p: Array) -> Array: return [Rect2(p[0], p[1] - p[0]), Rect2(p[2], p[3] - p[2])]).filter(
		func(p: Array) -> bool: return p[0].size.x > 0.0 and p[0].size.y > 0.0)


## The glint: the edges facing the light glow faintly (the top band, and the band on the
## light's side when it is well to one side), with a brighter streak, a gap and a short
## tail (`==== ==`) on the top band, slid along it towards the light's side of the screen,
## a spark (a little star flaring up and out, UiLight.spark_arm) on the outline at its lit end when the time of
## day turns, the sparks of the screen one after another,
## and a short upright streak on the lit side, lower as the light is lower. The edges away
## from the light (the bottom, and the far side) lie in a faint shade. Whole pixels of one
## colour each (the art's rule: no gradients), drawn from UiAtlas's white pixel: the same
## page as the frame, so the same call. Ten rects at most a frame drawn anew.
func _draw_glint(to_canvas_item: RID, rect: Rect2, alpha: float) -> void:
	var w := floorf(rect.size.x)
	var h := floorf(rect.size.y)
	if w < 16.0 or h < 12.0:
		return
	var full := UiLight.color()
	full.a *= alpha
	var c := Color(full, full.a * _nearness(rect))
	var tex := UiAtlas.white()
	var rid := tex.get_rid()
	var white := (tex as AtlasTexture).region if tex is AtlasTexture else Rect2(Vector2.ONE, Vector2.ONE)
	var left := floorf(rect.position.x)
	var top := floorf(rect.position.y)
	var inner := BAND_IN + BAND
	var right := UiLight.side >= 0.5
	var far := absf(UiLight.side - 0.5) >= 0.2
	var lit_x := left + w - BAND_IN - BAND if right else left + BAND_IN
	var dark_x := left + BAND_IN if right else left + w - BAND_IN - BAND
	var rim := Color(c, minf(1.0, c.a * RIM))
	var shade := Color(SHADE, SHADE.a * UiLight.strength * alpha)
	# A frame with cut corners (corner_cut) lights only its straight edges.
	var hx := maxf(BAND_IN, corner_cut)
	var vy := maxf(inner, corner_cut)
	_add(to_canvas_item, Rect2(left + hx, top + BAND_IN, w - 2.0 * hx, BAND), rid, white, rim)
	_add(to_canvas_item, Rect2(left + hx, top + h - inner, w - 2.0 * hx, BAND), rid, white, shade)
	if corner_cut > 0.0:
		_draw_cut_corners(to_canvas_item, left, top, w, h, rid, white, rim, shade)
	if far:
		_add(to_canvas_item, Rect2(lit_x, top + vy, BAND, h - 2.0 * vy), rid, white, rim)
		_add(to_canvas_item, Rect2(dark_x, top + vy, BAND, h - 2.0 * vy), rid, white, shade)
	if not _streak_here():
		return
	var streak := clampf(roundf(w * 0.16), 4.0, 14.0)
	var tail := 2.0
	var run := streak + 2.0 + tail
	var sx := maxf(inner, corner_cut)
	var room := w - 2.0 * sx - run
	if room >= 0.0:
		var at := left + sx + roundf(room * UiLight.side)
		var y := top + BAND_IN
		# Mirrored when the light is on the right: the tail points away from it.
		if right:
			_add(to_canvas_item, Rect2(at, y, tail, BAND), rid, white, c)
			_add(to_canvas_item, Rect2(at + tail + 2.0, y, streak, BAND), rid, white, c)
		else:
			_add(to_canvas_item, Rect2(at, y, streak, BAND), rid, white, c)
			_add(to_canvas_item, Rect2(at + streak + 2.0, y, tail, BAND), rid, white, c)
		if UiLight.sparking():
			_draw_spark(to_canvas_item, at + run - 1.0 if right else at, top + 1.0, full, rid, white)
	if not far:
		return
	var tall := clampf(roundf(h * 0.18), 3.0, 10.0)
	if h - 2.0 * vy - tall < 0.0:
		return
	var drop := roundf((h - 2.0 * vy - tall) * 0.5 * (1.0 - UiLight.height))
	_add(to_canvas_item, Rect2(lit_x, top + vy + drop, BAND, tall), rid, white, c)


## The lighter band along the cut corners' diagonals (the octagon of UiStyle._pixel: the outline
## where x + y < 9 from a corner, the band where it is 9 or 10): a step of two pixels a row, lit at
## the top corners, in shade at the bottom ones.
func _draw_cut_corners(to_canvas_item: RID, left: float, top: float, w: float, h: float, rid: RID, white: Rect2,
		rim: Color, shade: Color) -> void:
	var cut := int(corner_cut)
	for y in range(int(BAND_IN), cut - 1):
		var x := float(cut - y)
		if x < BAND_IN:
			continue
		_add(to_canvas_item, Rect2(left + x, top + y, BAND, 1.0), rid, white, rim)
		_add(to_canvas_item, Rect2(left + w - x - BAND, top + y, BAND, 1.0), rid, white, rim)
		_add(to_canvas_item, Rect2(left + x, top + h - 1.0 - y, BAND, 1.0), rid, white, shade)
		_add(to_canvas_item, Rect2(left + w - x - BAND, top + h - 1.0 - y, BAND, 1.0), rid, white, shade)


## How strongly the frame drawn now catches the light (user 2026-12-21): a window's or a panel's
## own frame fully; a button inside one the less the lower it stands in it, away from the light
## (one at its top at BUTTON_LIGHT, one at its bottom hardly at all); a button in no panel at
## BUTTON_LIGHT. In NEAR_STEPS whole steps, so buttons side by side match.
func _nearness(rect: Rect2) -> float:
	var item := get_current_item_drawn()
	if not item is BaseButton:
		return 1.0
	var frame := item.get_parent()
	for k in 8:
		if frame == null or frame is PanelContainer or frame is Panel:
			break
		frame = frame.get_parent()
	if not (frame is PanelContainer or frame is Panel):
		return BUTTON_LIGHT
	var box := (frame as Control).get_global_rect()
	var y := (item.get_global_transform() * (rect.position + rect.size * 0.5)).y
	var down := clampf((y - box.position.y) / maxf(1.0, box.size.y), 0.0, 1.0)
	return BUTTON_LIGHT * clampf(roundf((1.0 - down) * NEAR_STEPS) / NEAR_STEPS, NEAR_LEAST, 1.0)


## The spark at (`x`, `y`) of the frame drawn now: a dot, then a cross growing and shrinking
## in whole pixels, at its turn by where it stands across the screen (UiLight.spark_arm).
func _draw_spark(to_canvas_item: RID, x: float, y: float, c: Color, rid: RID, white: Rect2) -> void:
	var item := get_current_item_drawn()
	var across := 0.5
	if item != null:
		var at := item.get_global_transform() * Vector2(x, y)
		across = clampf(at.x / maxf(1.0, item.get_viewport_rect().size.x), 0.0, 1.0)
	var arm := UiLight.spark_arm(across)
	if arm < 0:
		return
	var star := Color(c, minf(1.0, c.a / UiLight.MOST))
	_add(to_canvas_item, Rect2(x - arm, y, 2.0 * arm + 1.0, 1.0), rid, white, star)
	if arm > 0:
		_add(to_canvas_item, Rect2(x, y - arm, 1.0, 2.0 * arm + 1.0), rid, white, star)


## Whether this frame gets the streaks: of buttons side by side (a row of tabs or of small
## buttons, a column of them; found by where they stand, since a window's corner buttons
## have parents of their own) only one does (the user 2026-12-21): in a row the one as far
## along it as the light is across the screen, so the streak moves along with the sun; in
## a column the top one. In a list marked STREAK_LIST only the first row of buttons of each section does.
func _streak_here() -> bool:
	var item := get_current_item_drawn()
	if not item is BaseButton:
		return true
	var list := item.get_parent()
	for k in 8:
		if list == null or list.has_meta(STREAK_LIST):
			break
		list = list.get_parent()
	if list != null and list.has_meta(STREAK_LIST):
		if not first_in_list(item, list):
			return false
		# A row of its own, whatever stands next to it; in a card its row of buttons picks one, below.
		if item.get_parent() == list:
			return true
	# In a box of buttons the order of its children says it, laid out or not (a menu's column
	# draws before it is laid out, and nothing redraws it after).
	var box := item.get_parent() as BoxContainer
	if box != null:
		# The shown children only: a hidden button between two (the pause menu's «Тестирование»
		# out of developer mode) does not part them.
		var kids := box.get_children().filter(func(n: Node) -> bool: return n is CanvasItem and (n as CanvasItem).visible)
		var i := kids.find(item)
		var a := i
		while a > 0 and kids[a - 1] is BaseButton:
			a -= 1
		var b := i
		while b < kids.size() - 1 and kids[b + 1] is BaseButton:
			b += 1
		if a < b:
			return i == a if box.vertical else i == a + roundi(UiLight.side * (b - a))
	var me := (item as Control).get_global_rect()
	var up := item.get_parent()
	if up != null and up.get_parent() != null:
		up = up.get_parent()
	if up == null:
		return true
	var row: Array[Rect2] = [me]
	var column: Array[Rect2] = [me]
	_near(up, item, me, row, column, 2)
	_chain(row, me, true)
	_chain(column, me, false)
	if row.size() > 1:
		row.sort_custom(func(p: Rect2, q: Rect2) -> bool: return p.position.x < q.position.x)
		return row[roundi(UiLight.side * (row.size() - 1))] == me
	for r in column:
		if r.position.y < me.position.y:
			return false
	return true


## Whether no button that catches the light stands before `item`'s row in the marked `list`, back to the
## list's top or the section strip over it: words between two buttons do not part them, nor does a card's
## frame (the user 2026-12-22). By the tree's order, so laid out or not.
static func first_in_list(item: Node, list: Node) -> bool:
	var row := item
	while row.get_parent() != list:
		row = row.get_parent()
	for i in range(row.get_index() - 1, -1, -1):
		var before := list.get_child(i)
		if before.has_meta(STREAK_BREAK):
			return true
		if _has_button(before):
			return false
	return true


## Whether a shown button in use (a disabled one catches no light) is `n` or under it.
static func _has_button(n: Node) -> bool:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return false
	if n is BaseButton:
		return not (n as BaseButton).disabled
	return n.get_children().any(_has_button)


## Buttons under `n` (`depth` levels down) standing in a row or a column with `me`, beside
## it, added to `row`, `column` (_chain keeps those joined to it).
static func _near(n: Node, item: Node, me: Rect2, row: Array[Rect2], column: Array[Rect2], depth: int) -> void:
	for c in n.get_children():
		if not c is Control or not (c as Control).visible:
			continue
		if c is BaseButton and c != item:
			var r := (c as Control).get_global_rect()
			if absf(r.position.y - me.position.y) <= 1.0 and absf(r.size.y - me.size.y) <= 1.0:
				row.append(r)
			elif absf(r.position.x - me.position.x) <= 1.0 and absf(r.size.x - me.size.x) <= 1.0:
				column.append(r)
		elif depth > 1:
			_near(c, item, me, row, column, depth - 1)


## Keeps in `rects` only those joined to `me` by gaps of NEAR pixels at most.
static func _chain(rects: Array[Rect2], me: Rect2, across: bool) -> void:
	if rects.size() < 2:
		return
	var axis := 0 if across else 1
	rects.sort_custom(func(p: Rect2, q: Rect2) -> bool: return p.position[axis] < q.position[axis])
	var at := rects.find(me)
	var a := at
	while a > 0 and rects[a].position[axis] - rects[a - 1].end[axis] <= NEAR:
		a -= 1
	var b := at
	while b < rects.size() - 1 and rects[b + 1].position[axis] - rects[b].end[axis] <= NEAR:
		b += 1
	var kept := rects.slice(a, b + 1)
	rects.clear()
	rects.append_array(kept)


static func _add(to_canvas_item: RID, d: Rect2, rid: RID, s: Rect2, c: Color) -> void:
	RenderingServer.canvas_item_add_texture_rect_region(to_canvas_item, d, rid, s, c, false, true)
