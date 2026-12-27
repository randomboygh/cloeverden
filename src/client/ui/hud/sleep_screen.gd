extends Control
## The screen while the character sleeps (Vitals.asleep): clear, over the picture the
## camera dreams (CameraRig.dream). A tap on the world, a step of the stick or the keys,
## the jump or the action wakes them (Protocol.SLEEP); the HUD's buttons and windows lie
## over it and do not (the bag, the map, the menu). With every player asleep the night
## goes by fast (Session.sleep_speed). Built by the HUD under its buttons, run every frame.

const Protocol := preload("res://src/shared/net/protocol.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## Seconds between two asks to wake, while the answer is on its way.
const ASK_AGAIN := 0.5

## The most names of the players awake the line names; more are "and others".
const MOST_NAMES := 4

var game
var _wait := 0.0
## Who sleeps on a server with several players (Protocol.SLEEPERS): [asleep, all, [awake names]].
var _tally: Array = []
var _text: Label


## Takes who sleeps (Protocol.SLEEPERS); [] once the player is awake.
func take_sleepers(list: Array) -> void:
	if list.size() == 3 and list[0] is int and list[1] is int and list[2] is Array:
		_tally = list
	else:
		_tally = []
	_show_tally()


func _show_tally() -> void:
	if _text == null:
		return
	if _tally.is_empty() or _tally[1] < 2:
		_text.text = ""
		return
	var line := Lang.f("[sleepers_count]", [_tally[0], _tally[1]])
	var names := []
	for n: Variant in _tally[2]:
		if n is String and n != "":
			names.append(n)
	if not names.is_empty():
		var more := names.size() > MOST_NAMES
		var shown := ", ".join(names.slice(0, MOST_NAMES))
		line += "\n" + Lang.f("[sleepers_awake_more]" if more else "[sleepers_awake]", [shown])
	_text.text = line


func _init(g) -> void:
	game = g


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_text = UiStyle.label("", UiStyle.INK)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	_text.anchor_left = 0.0
	_text.anchor_right = 1.0
	_text.offset_left = 0.0
	_text.offset_right = 0.0
	_text.offset_top = 14.0
	add_child(_text)


## Shown while asleep; a step, a jump or the action wakes (the action then does nothing
## until let go: by a bed it would lie down again).
func update(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	visible = game.character.asleep() and not game.character.is_dead()
	if not visible:
		return
	if game.controls.acts():
		game.controls.hold_off_action()
		wake()
	elif game.controls.read_move().length() > 0.1 or game.controls.jump():
		wake()


func wake() -> void:
	if _wait > 0.0:
		return
	_wait = ASK_AGAIN
	game.net.request(Protocol.SLEEP, [false])


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed or event is InputEventScreenTouch and event.pressed:
		accept_event()
		wake()
