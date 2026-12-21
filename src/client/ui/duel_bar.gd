extends Control
## The strip of a duel going on (Duels, queue 2ж item 8; the client's copy game.duel): at the top
## of the screen «Дуэль: Боря», the other's health as a bar and a number, the time left and
## «Сдаться»; while the duel counts down to its first blow a big «3», «2», «1» in the middle of
## the screen, then «Бой!» for a moment. Lies over the whole HUD and lets every touch through but
## its button's. Built by the HUD, run every frame only while a duel goes on.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Vitals := preload("res://src/shared/game/vitals.gd")

## The strip's top (HUD pixels), the health bar's size, and how long «Бой!» stays (seconds).
const TOP := 2.0
const BAR := Vector2(40, 6)
const FIGHT_SHOWN := 0.8

var game
var _panel: PanelContainer
var _name: Label
var _bar: Control
var _health: Label
var _time: Label
var _big: Label
var _shown := ""


func _init(g) -> void:
	game = g


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.panel(Vector4(6, 3, 4, 3)))
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var row := Kit.row(4)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(row)
	_name = UiStyle.label("", UiStyle.INK)
	row.add_child(_name)
	_bar = Control.new()
	_bar.custom_minimum_size = BAR
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	row.add_child(_bar)
	_health = UiStyle.label("", UiStyle.DANGER)
	row.add_child(_health)
	_time = UiStyle.label("", UiStyle.MUTED)
	row.add_child(_time)
	row.add_child(Kit.button("[give_up]", func() -> void: game.duel.give_up(), 0, 22))
	_big = UiStyle.label("", UiStyle.ACCENT)
	_big.add_theme_font_size_override("font_size", UiStyle.FONT_SIZE_BIG * 2)
	_big.add_theme_color_override("font_outline_color", UiStyle.EDGE)
	_big.add_theme_constant_override("outline_size", 4)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.set_anchors_preset(Control.PRESET_CENTER)
	add_child(_big)
	game.duel.changed.connect(_on_duel)
	set_process(false)


func _on_duel() -> void:
	var on: bool = game.duel.dueling()
	visible = on
	set_process(on)
	if on:
		_name.text = Lang.f("[duel_with]", [game.duel.rival()])
		_bar.queue_redraw()
		_process(0.0)


func _process(_delta: float) -> void:
	if not game.duel.dueling():
		return
	var wait: float = game.duel.countdown()
	var big := ""
	if wait > 0.0:
		big = str(ceili(wait))
	elif game.duel.just_began(FIGHT_SHOWN):
		big = Lang.t("[duel_fight]")
	if big != _shown:
		_shown = big
		_big.text = big
		_big.reset_size()
		_big.position = ((size - _big.size) * Vector2(0.5, 0.4)).floor()
	_health.text = str(game.duel.rival_health())
	var s := ceili(game.duel.left())
	_time.text = "%d:%02d" % [s / 60, s % 60]
	_panel.reset_size()
	_panel.position = _place(_panel.size)
	_bar.queue_redraw()


## Where the strip of size `box` goes: in the middle of the room left of the HUD's top buttons
## (Hud.top_row: the chat, gestures, bag, menu), or under them in the middle when it does not fit.
func _place(box: Vector2) -> Vector2:
	var row: Control = get_parent().get("top_row")
	if row == null or not row.visible:
		return Vector2(floorf((size.x - box.x) * 0.5), TOP)
	var room := row.position.x - 4.0
	if box.x <= room:
		return Vector2(floorf((room - box.x) * 0.5), TOP)
	return Vector2(floorf((size.x - box.x) * 0.5), row.position.y + row.size.y + 4.0)


func _draw_bar() -> void:
	var share := clampf(float(game.duel.rival_health()) / Vitals.MAX, 0.0, 1.0)
	_bar.draw_rect(Rect2(Vector2.ZERO, BAR), UiStyle.WELL)
	_bar.draw_rect(Rect2(Vector2(1, 1), Vector2(floorf((BAR.x - 2.0) * share), BAR.y - 2.0)), UiStyle.DANGER)
