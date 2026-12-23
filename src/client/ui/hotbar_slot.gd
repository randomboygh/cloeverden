extends Control
## One item cell of the hotbar, a hand or the bag: a sunken well with an icon, a tag in
## the top left corner (which hand holds it: Л, П or Л+П), its key in the top right and
## a number (how many) in the bottom right, and a strip along the bottom for how much
## is left of a worn tool, of food going off, of water in a vessel or of a light held
## burning, or how full a bag is, its colour running by how much (strip_color), that of a tool
## about to break blinking at each stroke with it (blink), what a whetstone has ground off a tool
## for good grey at its right end (ground);
## the well faintly tinted by the grade of the thing's quality, stronger toward its edges
## the better the thing (Quality), or by a collectible card's grade;
## the picture faint when the thing cannot be used now (`inactive`); in the top right corner the small picture of what the
## thing is becoming in a station (`into`).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const UiAtlas := preload("res://src/client/common/ui_atlas.gd")
const NarrowDigits := preload("res://src/client/common/narrow_digits.gd")

signal pressed
## A finger (or the mouse) held on a slot that `holds` for HOLD_MS without moving off:
## its tap is not made then (the bag opens the thing's card in «Книга знаний»).
signal held

## The colour of the slot's number (its key).
const KEY_COLOR := Color("#7a6850")
## The picture of a thing that cannot be used now.
const INACTIVE := Color(0.55, 0.55, 0.55, 0.45)
## The picture of a recipe a level keeps closed.
const CLOSED := Color(0.8, 0.8, 0.8, 0.5)
## What the frame and a pixel inside it take of the cell's width: a number wider than the rest would reach over them.
const NUMBER_ROOM := 6

var texture: Texture2D:
	set(v):
		if v != texture:
			texture = v
			queue_redraw()
## Size the icon is drawn at; a whole multiple of the texture keeps its pixels square.
var icon_size := Vector2(24, 24)
var tag := "":
	set(v):
		if v != tag:
			tag = v
			queue_redraw()
## The tag's colour (the build palette's «need» of the blueprint: cold, or red when short).
var tag_color := UiStyle.ACCENT:
	set(v):
		if v != tag_color:
			tag_color = v
			queue_redraw()
var number := "":
	set(v):
		if v != number:
			number = v
			queue_redraw()
## Its number in digits half as wide (NarrowDigits): a cell too small for the font's (the craft queue's).
var narrow := false:
	set(v):
		if v != narrow:
			narrow = v
			queue_redraw()
var key := "":
	set(v):
		if v != key:
			key = v
			queue_redraw()
## How much is left of what the slot holds (strip_of, `strip` says of what), 0..1, drawn
## as a strip under the picture; below 0 none.
var fill := -1.0:
	set(v):
		if v != fill:
			fill = v
			if v < 0.0 or v > LOW:
				_stop_blink()
			queue_redraw()
## How much of a tool a whetstone has ground off for good (Inventory.ground_share), 0..1 of the strip, grey at its
## right end: so much of it does not come back till a workbench mends the tool.
var ground := 0.0:
	set(v):
		if v != ground:
			ground = v
			queue_redraw()
const GROUND_COLOR := Color("#7d7a80")
## What the strip shows, which picks its colours (STRIPS): what is left of a worn tool, how
## fresh food is, how full a bag or chest is, the water in a vessel, the fire of a light.
const STRIP_TOOL := 0
const STRIP_FOOD := 1
const STRIP_BAG := 2
const STRIP_WATER := 3
const STRIP_LIGHT := 4
const STRIP_BREW := 5
var strip := STRIP_FOOD:
	set(v):
		if v != strip:
			strip = v
			queue_redraw()
## Each strip's colours at a full strip, a half and an empty one, blended between
## (strip_color): each kind its own range, red only where it matters (a tool about to
## break, a light going out). A bag's strip is how full it is: its full end is lilac.
const STRIPS := [
	[Color("#8fcf6a"), Color("#e9b44c"), Color("#e0613f")],
	[Color("#f0d050"), Color("#d0913a"), Color("#a0603a")],
	[Color("#c070d0"), Color("#9a8ae8"), Color("#6ad1c0")],
	[Color("#9ad8f8"), Color("#5c9ef2"), Color("#4a6ee0")],
	[Color("#f8e07a"), Color("#f0a040"), Color("#e0613f")],
	# What ferments in a barrel: amber filling up as it gets ready.
	[Color("#f0b040"), Color("#c88a3a"), Color("#a06a3a")],
]
## A tool with this share of it left or less is about to break, and its strip blinks once at each stroke with it, in
## the hand and on the hotbar (Hud._blink_worn): no word, no sound, and never one that only lies in the bag (user's
## picks 2026-12-22, decision 235).
const LOW := 0.1
## A blink: for BLINK seconds the strip is red along its whole length (of a tool so worn 1–3 pixels are left, too few
## to see them blink) and what is left is pale on it (BLINK_REST). The next one begins BLINK_NEXT seconds after it or
## later: the strokes of a shovel, five a second and more, blink three times a second and do not run into one glow.
const BLINK := 0.2
const BLINK_NEXT := 0.35
const BLINK_REST := Color("#fff0c8")
## Seconds since the last blink began, by the frames' own time (a film taken at a steady pace shows it at its own),
## and till the one a stroke asked for (blink); INF: none.
var _blink_at := INF
var _blink_in := INF
## The strip drawn red now.
var _lit := false
## The strip's colour when it is not its kind's (a bag over its load: UiStyle.DANGER);
## transparent for its kind's (strip_color).
var fill_color := Color(0, 0, 0, 0):
	set(v):
		if v != fill_color:
			fill_color = v
			queue_redraw()
## The grade of the thing in the slot, of its quality or a collectible card's own (ItemIcons.glow_of), a faint inner glow
## of GRADE_TINTS from the well's sides toward its middle, under the icon; below 0 none.
var grade := -1:
	set(v):
		if v != grade:
			grade = v
			queue_redraw()
## A small gold cup in the well's top left corner: a trophy fish (Inventory.is_trophy, backlog 2г item 16).
var star := false:
	set(v):
		if v != star:
			star = v
			queue_redraw()
## A small red cross in the well's top left corner (beside a trophy's cup): things the pickup leaves lying («Не подбирать», backlog 2л.2).
var skipped := false:
	set(v):
		if v != skipped:
			skipped = v
			queue_redraw()
## A small gold star in the well's top left corner (after a trophy's cup and the cross): the player's favourite
## («Избранное», Settings.favourite).
var liked := false:
	set(v):
		if v != liked:
			liked = v
			queue_redraw()
## What the thing in the cell is becoming (work under way in a station, Inventory.works): its picture small in the well's
## top right corner, null for none.
var into: Texture2D:
	set(v):
		if v != into:
			into = v
			queue_redraw()
## The side of that picture, one pixel of it to a pixel of the interface.
const INTO := 12
const LIKED_PIXELS := ["..#..", ".###.", "#####", ".###.", ".#.#."]
const SKIP_PIXELS := ["#...#", ".#.#.", "..#..", ".#.#.", "#...#"]
const SKIP_RED := Color(1.0, 0.28, 0.22)
## The trophy cup's pixels (5×5, its top row first: bowl, stem, foot) and its colours.
const CUP_PIXELS := ["#####", "#####", ".###.", "..#..", ".###."]
const CUP_GOLD := Color(1.0, 0.82, 0.3)
const MARK_EDGE := Color(0.25, 0.15, 0.05)
## Poor, plain, normal, good, excellent: a colour and how much of it lies at the well's
## edges (the better, the more the edges glow).
const GRADE_TINTS := [[Color(0.85, 0.35, 0.25), 0.10], [Color(0.6, 0.6, 0.6), 0.06],
	[Color(1.0, 0.95, 0.8), 0.07], [Color(0.45, 0.85, 0.4), 0.20], [Color(0.95, 0.75, 0.3), 0.30],
	# A masterpiece (Quality.GRADES' last): gold, with corners (_draw_corners).
	[Color(1.0, 0.8, 0.3), 0.42],
	# From CARD_TINTS on the grades of a collectible card (Cards.GRADES, ItemIcons.glow_of) in the colours of their
	# frames: paper, copper, silver, gold, and a gem card's many round the cell.
	[Color("efe3c2"), 0.14], [Color("f07a3c"), 0.38], [Color("a4c8ff"), 0.40], [Color("ffc832"), 0.46],
	[[Color("ff5fae"), Color("b77bff"), Color("4fc3ff"), Color("6fffc4"), Color("ffe070")], 0.62]]
const MASTERPIECE := 5
const CARD_TINTS := 6
## A masterpiece's corner (_draw_corners), the top left one: rounded, its lit pixels ("h") and the rest ("l"), and the
## inks of both in the upper corners and in the lower ones, paler on the gold frame of a chosen cell. It lies CORNER_IN
## pixels off the cell's edge, so that it shows from under that frame (the user's pick, 2026-12-23).
const CORNER := [".hhhll", "hhlll", "hl", "hl", "ll", "l"]
const CORNER_IN := 1
const CORNER_INKS := [{"h": Color("#ffe9a0"), "l": Color("#f2c14b")}, {"h": Color("#f2c14b"), "l": Color("#c48f34")}]
const CORNER_CHOSEN := [{"h": Color("#fff1bd"), "l": Color("#fae19b")}, {"h": Color("#fae19b"), "l": Color("#e7cd92")}]
## How deep the glow reaches from a side, as a share of half the well (it fades out smoothly).
const GLOW_DEPTH := 0.7
## The glows' textures, made once (GLOW_SIDE pixels square).
const GLOW_SIDE := 48
static var _tints := []
## The well's frame, which the tint stays inside.
const TINT_INSET := 3.0
var selected := false:
	set(v):
		if v != selected:
			selected = v
			queue_redraw()
## A thing that cannot be used now (a weapon with nothing to shoot): its picture faint
## and grey, the slot and its marks as they are.
var inactive := false:
	set(v):
		if v != inactive:
			inactive = v
			queue_redraw()

## The skill level a recipe's cell waits for (the craft tab opened at a station), 0 for none: the
## well and its picture pale, and a star with the level in the bottom right corner, as bright as ever.
var closed := 0:
	set(v):
		if v != closed:
			closed = v
			queue_redraw()
## How opaque the whole cell is drawn (a thing that cannot be made, a slot of the bag
## sorted out): the cell's own colours are faded, never its `modulate`, which the
## words on their own canvas item (see _ink) would not follow, and which would cost the
## renderer a new call for the cell.
var fade := 1.0:
	set(v):
		if v != fade:
			fade = v
			queue_redraw()

## What its owner showed in it last (a list of the bag: InventoryWindow._show_slots), so a refresh can leave a cell
## that shows the same as it is; null for nothing yet.
var seen: Variant = null

## When set, a touch (or a click) picks the slot as the finger lifts over it, not as it
## lands (the hotbar and the lists that scroll, where a finger also drags the slots
## along); cancel_tap() forgets the touch.
var on_release := false
## When set (with on_release), a press held HOLD_MS still is `held`, not a tap.
var holds := false
const HOLD_MS := 500
## How long this slot's hold lasts, ms (HOLD_MS unless its owner asks another).
var hold_ms := HOLD_MS
## How far a held finger may move and still be held, in UI pixels.
const HOLD_SLIP := 8.0
var _hold_from := Vector2.ZERO
var _hold_turn := 0

var _box: UiStyle.PatchBox
var _touch_ms := -100000
var _down := -1
var _box_selected: UiStyle.PatchBox
static var _boxes := []
## The cell's words (its tag, key and number) on a canvas item of their own, a child of
## the cell's parent drawn after all the cells beside it (INK_INDEX): the renderer draws
## the frames and pictures of a row of cells in one call and all their words in another,
## where a cell drawing its own words between two frames would cost two calls a cell.
var _ink := RID()
## The ink's place among its parent's children: after every node.
const INK_INDEX := 1 << 20


func _init(side := 40) -> void:
	custom_minimum_size = Vector2(side, side)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	# One frame of each kind for every slot: a frame is drawn pixel by pixel.
	if _boxes.is_empty():
		_boxes = [UiStyle.wood_of(UiStyle.slot(false)), UiStyle.wood_of(UiStyle.slot(true))]
	_box = _boxes[0]
	_box_selected = _boxes[1]
	if UiStyle.glass:
		# Made while the interface is glass (UiStyle.set_glass): a cell on a window.
		set_glass_inside(true)
	set_notify_local_transform(true)


func _ready() -> void:
	# A node whose script has a _process is processed from here on: a cell is only while it blinks (blink).
	set_process(false)


## The blink of the last stroke (blink), a redraw as it comes and as it goes.
func _process(delta: float) -> void:
	_blink_at += delta
	_blink_in -= delta
	if _blink_at >= BLINK_NEXT:
		if _blink_in <= 0.0:
			_blink_at = 0.0
			_blink_in = INF
		elif is_inf(_blink_in):
			set_process(false)
	_light(_blink_at < BLINK)


## A stroke wore the tool shown, about to break (LOW): its strip blinks once as the blow lands, `after` seconds from
## now, or as soon as the blink before is over.
func blink(after := 0.0) -> void:
	_blink_in = minf(_blink_in, after)
	set_process(true)


## No blink now, nor one to come: another thing lies here, or the tool was mended.
func _stop_blink() -> void:
	_blink_at = INF
	_blink_in = INF
	set_process(false)
	_light(false)


func _light(on: bool) -> void:
	if on != _lit:
		_lit = on
		queue_redraw()


## The colour of a strip of kind `kind` (STRIP_TOOL...) filled to `share`, 0..1.
static func strip_color(kind: int, share: float) -> Color:
	var c: Array = STRIPS[clampi(kind, 0, STRIP_BREW)]
	share = clampf(share, 0.0, 1.0)
	return c[1].lerp(c[0], share * 2.0 - 1.0) if share >= 0.5 else c[2].lerp(c[1], share * 2.0)


## Shows the strip of what lies in slot `i` of bag `inv` (an Inventory): the water in a
## vessel, what is left of a worn tool, how full a bag or chest is, how far a thing has
## fermented in a barrel, how fresh food is;
## none for the rest.
func strip_of(inv, i: int) -> void:
	var kind := STRIP_WATER
	var share: float = inv.water_share(i)
	if share < 0.0:
		kind = STRIP_TOOL
		share = inv.durability_left(i)
	if share < 0.0:
		kind = STRIP_BAG
		share = inv.fullness(i)
	if share < 0.0:
		kind = STRIP_BREW
		share = inv.brewing(i)
	if share < 0.0:
		kind = STRIP_FOOD
		share = inv.freshness(i)
	fill = share
	strip = kind
	ground = inv.ground_share(i) if kind == STRIP_TOOL else 0.0
	fill_color = Color(0, 0, 0, 0)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_ENTER_CANVAS:
			var p := get_parent() as CanvasItem
			if p == null:
				_drop_ink()
				return
			if not _ink.is_valid():
				_ink = RenderingServer.canvas_item_create()
				RenderingServer.canvas_item_set_default_texture_filter(_ink, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_NEAREST)
			RenderingServer.canvas_item_set_parent(_ink, p.get_canvas_item())
			RenderingServer.canvas_item_set_draw_index(_ink, INK_INDEX)
			RenderingServer.canvas_item_set_transform(_ink, get_transform())
			RenderingServer.canvas_item_set_visible(_ink, visible)
			queue_redraw()
		NOTIFICATION_EXIT_CANVAS:
			if _ink.is_valid():
				RenderingServer.canvas_item_set_parent(_ink, RID())
		NOTIFICATION_LOCAL_TRANSFORM_CHANGED:
			if _ink.is_valid():
				RenderingServer.canvas_item_set_transform(_ink, get_transform())
		NOTIFICATION_VISIBILITY_CHANGED:
			if _ink.is_valid():
				RenderingServer.canvas_item_set_visible(_ink, visible)
		NOTIFICATION_PREDELETE:
			_drop_ink()


func _drop_ink() -> void:
	if _ink.is_valid():
		RenderingServer.free_rid(_ink)
		_ink = RID()


func _gui_input(event: InputEvent) -> void:
	# Taps come as touches from any finger, so a slot can be picked while the other thumb
	# walks; mouse clicks that copy a tap are skipped.
	if event is InputEventScreenTouch:
		_touch_ms = Time.get_ticks_msec()
		if event.pressed and not on_release:
			pressed.emit()
		elif event.pressed:
			_down = event.index
			_start_hold(event.position)
		elif event.index == _down:
			_down = -1
			_hold_turn += 1
			if Rect2(Vector2.ZERO, size).has_point(event.position):
				pressed.emit()
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.device != InputEvent.DEVICE_ID_EMULATION and Time.get_ticks_msec() - _touch_ms > 1000:
			if event.pressed and not on_release:
				pressed.emit()
			elif event.pressed:
				_down = -2
				_start_hold(event.position)
			elif _down == -2:
				_down = -1
				_hold_turn += 1
				if Rect2(Vector2.ZERO, size).has_point(event.position):
					pressed.emit()
		accept_event()
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion) and _down != -1 \
			and event.position.distance_to(_hold_from) > HOLD_SLIP:
		# Moved off: a drag (the list scrolls), not a hold.
		_hold_turn += 1


func _start_hold(at: Vector2) -> void:
	_hold_turn += 1
	if not holds:
		return
	_hold_from = at
	get_tree().create_timer(hold_ms / 1000.0, true).timeout.connect(_hold_done.bind(_hold_turn))


func _hold_done(turn: int) -> void:
	if turn == _hold_turn and _down != -1:
		_down = -1
		held.emit()


## The inner glow of grade `g`: its edge colour at the sides, fading smoothly toward the
## middle by the distance to the nearest side.
static func _tint(g: int) -> Texture2D:
	if _tints.is_empty():
		var half := GLOW_SIDE * 0.5
		for t: Array in GRADE_TINTS:
			var ring: Array = t[0] if t[0] is Array else [t[0]]
			var img := Image.create(GLOW_SIDE, GLOW_SIDE, false, Image.FORMAT_RGBA8)
			for y in GLOW_SIDE:
				for x in GLOW_SIDE:
					var side := minf(minf(x + 0.5, GLOW_SIDE - x - 0.5), minf(y + 0.5, GLOW_SIDE - y - 0.5))
					var k := 1.0 - smoothstep(0.0, 1.0, side / (half * GLOW_DEPTH))
					var turn := (atan2(y + 0.5 - half, x + 0.5 - half) / TAU + 0.5) * ring.size()
					var c: Color = ring[int(turn) % ring.size()].lerp(ring[(int(turn) + 1) % ring.size()], fposmod(turn, 1.0))
					img.set_pixel(x, y, Color(c, float(t[1]) * k * k))
			_tints.append(UiAtlas.add(img))
	return _tints[g]


func cancel_tap() -> void:
	_down = -1
	_hold_turn += 1


## The cell's frames in the HUD's «Стекло» style (HudGlass) or the wooden ones again.
func set_glass(on: bool) -> void:
	_box = UiStyle.glass_of(_boxes[0]) if on else _boxes[0]
	_box_selected = UiStyle.glass_of(_boxes[1]) if on else _boxes[1]
	queue_redraw()


## The cell's frames as glass on a window (the bag's cells, UiStyle.set_glass) or the wooden ones again.
func set_glass_inside(on: bool) -> void:
	_box = UiStyle.glass_of(_boxes[0], true) if on else _boxes[0]
	_box_selected = UiStyle.glass_of(_boxes[1], true) if on else _boxes[1]
	queue_redraw()


## Where the marks of the top left corner begin: after the cell's tag when it has one.
func _marks_from() -> float:
	return 4.0 if tag == "" else 7.0 + UiStyle.text_width(Lang.t(tag), UiStyle.FONT_SIZE, UiStyle.font())


func _draw() -> void:
	var ci := get_canvas_item()
	var faded := Color(1, 1, 1, fade)
	(_box_selected if selected else _box).draw_tinted(ci, Rect2(Vector2.ZERO, size), faded)
	if grade >= 0 and texture != null:
		draw_texture_rect(_tint(clampi(grade, 0, GRADE_TINTS.size() - 1)),
			Rect2(Vector2.ONE * TINT_INSET, size - Vector2.ONE * TINT_INSET * 2.0), false, faded)
		if grade == MASTERPIECE:
			_draw_corners(faded)
	if texture != null:
		draw_texture_rect(texture, Rect2(((size - icon_size) * 0.5).floor(), icon_size), false,
			CLOSED if closed > 0 else (INACTIVE if inactive else Color.WHITE) * faded)
	if into != null:
		var r := Rect2(size.x - INTO - 4.0, 4.0, INTO, INTO)
		for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_texture_rect(into, Rect2(r.position + d, r.size), false, Color(0, 0, 0, fade))
		draw_texture_rect(into, r, false, faded)
	if star:
		_draw_pixels(CUP_PIXELS, CUP_GOLD, Vector2(_marks_from(), 4.0), faded)
	var mark_x := _marks_from() + (7.0 if star else 0.0)
	if skipped:
		_draw_pixels(SKIP_PIXELS, SKIP_RED, Vector2(mark_x, 4.0), faded)
		mark_x += 7.0
	if liked:
		_draw_pixels(LIKED_PIXELS, CUP_GOLD, Vector2(mark_x, 4.0), faded)
	var font := UiStyle.font()
	var fs := UiStyle.FONT_SIZE
	if fill >= 0.0:
		var w := size.x - 8.0
		var r := Rect2(4.0, size.y - 6.0, w, 2.0)
		var white := UiAtlas.white()
		draw_texture_rect(white, r.grow(1.0), false, UiStyle.EDGE * faded)
		if _lit:
			draw_texture_rect(white, r, false, strip_color(strip, 0.0) * faded)
		elif ground > 0.0:
			var off := maxf(1.0, roundf(w * ground))
			draw_texture_rect(white, Rect2(r.end.x - off, r.position.y, off, r.size.y), false, GROUND_COLOR * faded)
		draw_texture_rect(white, Rect2(r.position, Vector2(maxf(1.0, roundf(w * fill)), r.size.y)),
			false, (BLINK_REST if _lit else (fill_color if fill_color.a > 0.0 else strip_color(strip, fill))) * faded)
	# The words, on the ink when the cell has one (see _ink), else on the cell itself.
	var on := ci
	if _ink.is_valid():
		on = _ink
		RenderingServer.canvas_item_clear(_ink)
	if tag != "":
		_text(on, font, Lang.t(tag), Vector2(4, 3 + font.get_ascent(fs)), tag_color * faded)
	if key != "":
		# The slot's number is a quiet mark: dim and without the outline.
		var kw := UiStyle.text_width(key, fs, font)
		font.draw_string(on, Vector2(size.x - 3 - kw, 3 + font.get_ascent(fs)).round(), key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, KEY_COLOR * faded)
	# Over the strip of what is becoming another thing, not across it: how far it has gone is what is looked for there.
	var foot := 8.0 if into != null and fill >= 0.0 else 3.0
	if number != "" and narrow:
		NarrowDigits.draw(on, NarrowDigits.fitted(number, size.x - NUMBER_ROOM), size - Vector2(3, foot), faded)
	elif number != "":
		var w := UiStyle.text_width(number, fs, font)
		_text(on, font, number, Vector2(size.x - 3 - w, size.y - foot - font.get_descent(fs)), UiStyle.INK * faded)
	if closed > 0:
		var level := str(closed)
		var w := UiStyle.text_width(level, fs, font)
		_text(on, font, level, Vector2(size.x - 3 - w, size.y - 3 - font.get_descent(fs)), UiStyle.INK)
		_draw_pixels(LIKED_PIXELS, CUP_GOLD, Vector2(size.x - 3 - w - 8, size.y - 10), Color.WHITE)


## The corners of a masterpiece's cell (CORNER), each the mirror image of the top left one, clear of the number, the strip
## and the picture; the lower ones darker.
func _draw_corners(faded: Color) -> void:
	var white := UiAtlas.white()
	var inks := CORNER_CHOSEN if selected else CORNER_INKS
	for right in 2:
		for down in 2:
			for y in CORNER.size():
				var row: String = CORNER[y]
				var x := 0
				while x < row.length():
					var last := x
					while last + 1 < row.length() and row[last + 1] == row[x]:
						last += 1
					if row[x] != ".":
						# A run of one ink in the row.
						var at := Vector2(CORNER_IN + x, CORNER_IN + y)
						if right:
							at.x = size.x - CORNER_IN - last - 1
						if down:
							at.y = size.y - CORNER_IN - y - 1
						draw_texture_rect(white, Rect2(at, Vector2(last - x + 1, 1)), false, inks[down][row[x]] * faded)
					x = last + 1


## A small mark (CUP_PIXELS, SKIP_PIXELS, LIKED_PIXELS) in `color` with its top left at `at`, a dark pixel round it.
func _draw_pixels(pixels: Array, color: Color, at: Vector2, faded: Color) -> void:
	var white := UiAtlas.white()
	for pass_i in 2:
		for y in pixels.size():
			var row: String = pixels[y]
			for x in row.length():
				if row[x] != "#":
					continue
				var r := Rect2(at + Vector2(x, y), Vector2.ONE)
				if pass_i == 0:
					draw_texture_rect(white, r.grow(1.0), false, MARK_EDGE * faded)
				else:
					draw_texture_rect(white, r, false, color * faded)


## Text with a one-pixel dark outline so it reads over any icon.
func _text(on: RID, font: Font, text: String, pos: Vector2, color: Color) -> void:
	var fs := UiStyle.FONT_SIZE
	pos = pos.round()
	var edge := UiStyle.EDGE * Color(1, 1, 1, fade)
	for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		font.draw_string(on, pos + d, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, edge)
	font.draw_string(on, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
