extends Control
## The breath of one under the water (Vitals.air): a row of bubbles over the figure's head, bursting one by one, red and
## blinking with little left. It stays till the breath is back.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Body := preload("res://src/shared/game/body.gd")

const BUBBLES := 10
## Under this share of the breath the bubbles blink.
const LITTLE := 0.3
const STEP := 9.0
const OVER_HEAD := 14.0

var game
var _shown := -1
var _red := false


func _init(g) -> void:
	game = g
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(BUBBLES * STEP, 9)
	visible = false


func _process(_delta: float) -> void:
	if game.get("character") == null or game.player == null or not game.ready_to_play:
		return
	var v = game.character.vitals
	visible = not game.character.is_dead() and (game.player.dived() or v.air < v.air_most - 0.5)
	if not visible:
		return
	var head: Vector2 = game.view.screen_of(game.player.position + Vector3(0.0, Body.HEIGHT * 0.5, 0.0))
	var k: Vector2 = game.hud.scale
	position = (head / k - Vector2(size.x * 0.5, OVER_HEAD + size.y)).round()
	var n := ceili(BUBBLES * v.air / maxf(v.air_most, 1.0))
	var red: bool = v.air < v.air_most * LITTLE and fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.3
	if n != _shown or red != _red:
		_shown = n
		_red = red
		queue_redraw()


func _draw() -> void:
	for i in BUBBLES:
		var at := Vector2(i * STEP, 0)
		if i >= _shown:
			# A burst one: a faint dot.
			draw_rect(Rect2(at + Vector2(3, 3), Vector2(2, 2)), Color(0.75, 0.92, 0.97, 0.35))
			continue
		var rim := UiStyle.DANGER if _red else Color("#bfeaf5")
		draw_rect(Rect2(at + Vector2(1, 0), Vector2(6, 8)), Color("#12303f"))
		draw_rect(Rect2(at + Vector2(0, 1), Vector2(8, 6)), Color("#12303f"))
		draw_rect(Rect2(at + Vector2(2, 1), Vector2(4, 6)), rim)
		draw_rect(Rect2(at + Vector2(1, 2), Vector2(6, 4)), rim)
		draw_rect(Rect2(at + Vector2(3, 2), Vector2(3, 3)), rim.darkened(0.25))
		draw_rect(Rect2(at + Vector2(2, 2), Vector2(2, 1)), Color.WHITE)
