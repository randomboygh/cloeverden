extends Control
## The team's calls «Сюда» in the world (queue 2ж item 5; Team.calls): over the spot a mark of
## the team's colour with an arrow down (TeamMarksDraw.HERE_MARK), bobbing a little over a thin
## beam from the ground, and under it how far it is and who called («38 м · Аня»); a spot off the
## screen keeps the mark at the screen's edge, on the way to it. Over the whole interface rect,
## under the rest of it, as SoundMarks; asleep while no call is shown. `game` is the Main node.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const TeamMarksDraw := preload("res://src/client/ui/team_marks_draw.gd")

## UI pixels a pixel of the mark; how far over the spot it hangs (world units up the picture, at any tilt of the camera) and
## how much it bobs (UI pixels) and how fast (a whole bob in seconds); the beam's width and how strong it is.
const PX := 2
const RISE := 2.2
const BOB := 2.0
const BOB_TIME := 1.6
const BEAM := 2.0
const BEAM_ALPHA := 0.45
## UI pixels kept between a mark held at the edge and the screen's edge.
const INSET := 14.0
## Seconds a call's beam and words fade in after it came and out before it ends.
const FADE := 0.4

var game


func _init(g) -> void:
	game = g


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	game.team.calls_changed.connect(_wake)


func _wake() -> void:
	set_process(game.team.has_calls())
	queue_redraw()


func _process(_delta: float) -> void:
	if game.team.calls_now().is_empty():
		set_process(false)
	queue_redraw()


## Where world point `pos` is on this control.
func _local(pos: Vector3) -> Vector2:
	var t := get_global_transform()
	return (game.view.screen_of(pos) - t.origin) / t.get_scale()


func _draw() -> void:
	if game.view == null or game.player == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var screen := Rect2(Vector2.ZERO, size)
	var n: int = (TeamMarksDraw.HERE_MARK[0] as String).length() * PX
	for c: Array in game.team.calls:
		var ground: Vector3 = game.call_point(c[2])
		var fade := clampf(minf(now - float(c[4]), float(c[3]) - now) / FADE, 0.0, 1.0)
		if fade <= 0.0:
			continue
		var foot := _local(ground)
		var bob := sin((now - float(c[4])) / BOB_TIME * TAU) * BOB
		var top := _local(ground + PixelView.up_drawn(RISE)) + Vector2(0, bob)
		var inside := screen.grow(-INSET).has_point(top)
		var mid := top
		if not inside:
			# On the way from the screen's middle to the spot, at the edge.
			var centre := size * 0.5
			var dir := (top - centre).normalized()
			var half := centre - Vector2(INSET + n * 0.5, INSET + n * 0.5)
			var k := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
			mid = (centre + dir * k).floor()
		elif screen.has_point(foot):
			draw_line(foot, top + Vector2(0, n * 0.5), Color(UiStyle.TEAM, BEAM_ALPHA * fade), BEAM)
			draw_rect(Rect2(foot - Vector2(2, 1), Vector2(5, 3)), Color(UiStyle.TEAM, 0.8 * fade))
		var box := TeamMarksDraw.draw_here(self, screen, mid, PX, now - float(c[4]))
		var metres := Vector2(ground.x, ground.z).distance_to(Vector2(game.player.position.x, game.player.position.z))
		var text := Measure.distance(metres) + (" · %s" % c[1] if c[1] != "" else "")
		var font := UiStyle.font()
		var w := UiStyle.text_width(text)
		var at := Vector2(clampf(floorf(box.get_center().x - w * 0.5), 2.0, size.x - w - 2.0), box.end.y + UiStyle.FONT_SIZE + 2)
		if at.y > size.y - 2.0:
			at.y = box.position.y - 4.0
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, 4, Color(UiStyle.DARK_INK, fade))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, Color(UiStyle.TEAM, fade))
