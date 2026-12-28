extends Control
## The beasts the player's tame bird warns of (Companions.warned, Protocol.WARNED), for SHOWN seconds each: over the beast a
## red mark with an exclamation, bobbing, and under it what it is and how far («Wolf · 22 m»); a beast off the screen has
## the mark at the screen's edge, on the way to it. One the client sees is followed, another is marked where it was. Over the
## whole interface rect, under the rest of it, as HereMarks; asleep while there is none. `game` is the Main node.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Measure := preload("res://src/client/common/measure.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## Seconds a mark is shown, and of them those it comes and goes in.
const SHOWN := 8.0
const FADE := 0.3
## UI pixels a pixel of the mark; how far over the beast it hangs (world units up the picture); how much it bobs (UI pixels) and
## how fast (a whole bob in seconds); the pixels between a mark held at the edge and the screen's edge, and more of them at its
## top, where the panels are.
const PX := 2
const RISE := 1.6
const BOB := 2.0
const BOB_TIME := 0.8
const INSET := 14.0
const INSET_TOP := 40.0
const MARK := [
	".....#.....",
	"....#r#....",
	"...#rrr#...",
	"...#rwr#...",
	"..#rrwrr#..",
	"..#rrwrr#..",
	".#rrrwrrr#.",
	".#rrrrrrr#.",
	"#rrrrwrrrr#",
	"#rrrrrrrrr#",
	".#########.",
]

var game
## The beasts shown: [its id, its kind, where it was last seen (world units), when the warning came (seconds)].
var _beasts := []


func _init(g) -> void:
	game = g


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	if game.has_signal("warned_of"):
		game.warned_of.connect(warn)


## The bird warns of beast `id` of `kind` at `at`.
func warn(id: int, kind: String, at: Vector3) -> void:
	_beasts = _beasts.filter(func(b: Array) -> bool: return b[0] != id)
	_beasts.append([id, kind, at, _now()])
	set_process(true)
	queue_redraw()


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _process(_delta: float) -> void:
	var now := _now()
	_beasts = _beasts.filter(func(b: Array) -> bool: return now - b[3] < SHOWN)
	for b: Array in _beasts:
		var a = game.wildlife.by_id(b[0]) if game.wildlife != null else null
		if a != null:
			b[2] = a.pos
	if _beasts.is_empty():
		set_process(false)
	queue_redraw()


## The middle of the mark for a point of this control `at`: there, or at the edge of a control of `room` on the way to it.
static func held(at: Vector2, room: Vector2) -> Vector2:
	var half := Vector2((MARK[0] as String).length(), MARK.size()) * PX * 0.5
	var inside := Rect2(INSET, INSET_TOP, room.x - INSET * 2.0, room.y - INSET_TOP - INSET).grow_individual(-half.x, -half.y, -half.x, -half.y)
	if inside.has_point(at):
		return at
	var centre := inside.get_center()
	var way := at - centre
	var k := minf(inside.size.x * 0.5 / maxf(absf(way.x), 0.001), inside.size.y * 0.5 / maxf(absf(way.y), 0.001))
	return centre + way * minf(k, 1.0)


func _draw() -> void:
	if game.view == null or game.player == null:
		return
	var now := _now()
	var t := get_global_transform()
	for b: Array in _beasts:
		var since: float = now - b[3]
		var fade := clampf(minf(since, SHOWN - since) / FADE, 0.0, 1.0)
		var at: Vector2 = (game.view.screen_of(b[2] + PixelView.up_drawn(RISE)) - t.origin) / t.get_scale()
		var mid := (held(at, size) + Vector2(0.0, sin(since / BOB_TIME * TAU) * BOB)).floor()
		var corner := mid - (Vector2((MARK[0] as String).length(), MARK.size()) * PX * 0.5).floor()
		for y in MARK.size():
			var row: String = MARK[y]
			for x in row.length():
				if row[x] != ".":
					var color: Color = UiStyle.DARK_INK if row[x] == "#" else (UiStyle.DANGER if row[x] == "r" else Color.WHITE)
					draw_rect(Rect2(corner + Vector2(x, y) * PX, Vector2(PX, PX)), Color(color, fade))
		var far := Vector2(b[2].x, b[2].z).distance_to(Vector2(game.player.position.x, game.player.position.z))
		var text := "%s · %s" % [Lang.t(AiRules.SPECIES[b[1]].title), Measure.distance(far)]
		var words := Vector2(clampf(floorf(mid.x - UiStyle.text_width(text) * 0.5), 2.0, maxf(2.0, size.x - UiStyle.text_width(text) - 2.0)),
			corner.y + MARK.size() * PX + UiStyle.FONT_SIZE + 2)
		if words.y > size.y - 2.0:
			words.y = corner.y - 4.0
		draw_string_outline(UiStyle.font(), words, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, 4, Color(UiStyle.DARK_INK, fade))
		draw_string(UiStyle.font(), words, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, Color(1.0, 1.0, 1.0, fade))
