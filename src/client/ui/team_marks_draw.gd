extends RefCounted
## How the team's marks are drawn on the maps (queue 2ж item 5): a call «Сюда» (Team.calls) as a
## ring of the team's colour with an arrow down in it, light waves running out of it for a moment
## after it came, and a marker a teammate shows the team (Team.marks) as the player's own pin
## (Markers.pin_image) with a corner of the team's colour. The minimap and the whole map
## (Minimap.draw_heres, draw_team_markers) give the points; the world shows a call by
## HereMarks.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Markers := preload("res://src/client/game/markers.gd")

## The call's mark: rows of pixels, `#` the dark outline, `g` the team's colour, `l` its light
## side, `w` the white arrow pointing down at the spot.
const HERE_MARK := [
	"....#####....",
	"..##lllgg##..",
	".#llg###ggg#.",
	".#lg#www#gg#.",
	"#lg##www##gg#",
	"#g#wwwwwww#g#",
	"#g##wwwww##g#",
	"#gg##www##gg#",
	".#gg##w##gg#.",
	".#ggg###ggg#.",
	"..##ggggg##..",
	"....#####....",
]
const HERE_LIGHT := Color("#d4f5b8")
## The waves round a call after it came: seconds they run, how many, seconds between them, and
## the radius (pixels of the mark) a wave starts at and grows to as it fades.
const WAVE_TIME := 2.4
const WAVES := 3
const WAVE_GAP := 0.5
const WAVE_FROM := 6.0
const WAVE_TO := 18.0

## The pixels of a ring of each radius (ring_pixels).
static var _rings := {}


## Draws a call's mark on `canvas` with its middle at `p`, `px` pixels a pixel of it, kept
## inside `rect` (at its edge while the spot is beyond it); `since` seconds after it came, with
## `waves` the waves round it then. The box it took.
static func draw_here(canvas: CanvasItem, rect: Rect2, p: Vector2, px: int, since: float, waves := true) -> Rect2:
	var n := Vector2((HERE_MARK[0] as String).length(), HERE_MARK.size())
	var box := Rect2((p - n * px * 0.5).floor(), n * px)
	box.position = box.position.clamp(rect.position, rect.end - box.size)
	if waves and since < WAVE_TIME:
		var mid := (box.position + box.size * 0.5).floor()
		for k in WAVES:
			var t := (since - k * WAVE_GAP) / (WAVE_TIME - (WAVES - 1) * WAVE_GAP)
			if t < 0.0 or t >= 1.0:
				continue
			var color := Color(HERE_LIGHT, 0.9 * (1.0 - t))
			for q: Vector2i in ring_pixels(roundi(lerpf(WAVE_FROM, WAVE_TO, t) * px)):
				var at := mid + Vector2(q)
				if rect.has_point(at):
					canvas.draw_rect(Rect2(at, Vector2.ONE * maxi(1, px - 1)), color)
	for y in HERE_MARK.size():
		var row: String = HERE_MARK[y]
		for x in row.length():
			var ch := row[x]
			if ch == ".":
				continue
			var color := UiStyle.DARK_INK if ch == "#" else (UiStyle.TEAM if ch == "g" else (HERE_LIGHT if ch == "l" else Color.WHITE))
			canvas.draw_rect(Rect2(box.position + Vector2(x, y) * px, Vector2(px, px)), color)
	return box


## Draws a marker a teammate shows the team: on the whole map (`pin`) its pin with its tip at `p`
## and a square of the team's colour on the plate's top right; on the minimap its picture in its
## colour (a diamond without one) on a dark square ringed in the team's colour, kept at the edge.
## The box it took, an empty one when it was left out (a pin beyond the map).
static func draw_shared(canvas: CanvasItem, rect: Rect2, p: Vector2, color: Color, icon: String, pin: bool) -> Rect2:
	if pin:
		var tex := Markers.pin_image(icon, color)
		var box := Rect2(Vector2(p.x - floorf(tex.get_width() * 0.5), p.y - tex.get_height() + 1), tex.get_size())
		if not rect.encloses(box):
			return Rect2()
		canvas.draw_texture(tex, box.position)
		draw_corner(canvas, box)
		return box
	var tex: Texture2D = Markers.dot_image(icon, color) if icon != "" else null
	var inner := tex.get_size() if tex != null else Vector2(5, 5)
	var box := Rect2(p - (inner * 0.5).floor() - Vector2(2, 2), inner + Vector2(4, 4))
	box.position = box.position.clamp(rect.position, rect.end - box.size)
	canvas.draw_rect(box, UiStyle.TEAM)
	canvas.draw_rect(box.grow(-1), UiStyle.DARK_INK)
	if tex != null:
		canvas.draw_texture(tex, box.position + Vector2(2, 2))
	else:
		canvas.draw_rect(Rect2(box.position + Vector2(2, 2), Vector2(5, 5)), color)
	return box


## The square of the team's colour on the top right of a pin's box `box`: a marker the team sees.
static func draw_corner(canvas: CanvasItem, box: Rect2) -> void:
	var corner := Rect2(box.position + Vector2(box.size.x - 4, -1), Vector2(5, 5))
	canvas.draw_rect(corner, UiStyle.DARK_INK)
	canvas.draw_rect(corner.grow(-1), UiStyle.TEAM)


## The pixels of a ring `r` pixels round its middle (a midpoint circle: one pixel wide, no gaps).
static func ring_pixels(r: int) -> Array:
	if not _rings.has(r):
		var out := {}
		var x := r
		var y := 0
		var err := 1 - r
		while x >= y:
			for p: Vector2i in [Vector2i(x, y), Vector2i(y, x), Vector2i(-y, x), Vector2i(-x, y),
					Vector2i(-x, -y), Vector2i(-y, -x), Vector2i(y, -x), Vector2i(x, -y)]:
				out[p] = true
			y += 1
			if err < 0:
				err += 2 * y + 1
			else:
				x -= 1
				err += 2 * (y - x) + 1
		_rings[r] = out.keys()
	return _rings[r]
