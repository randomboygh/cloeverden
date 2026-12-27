extends Control
## A collectible card on the whole screen, alive (CardStage): from its page in the album, from a wall it hangs on, from
## the bag; one just put together shows first how it came to be (CardMaking), a tap hurries that on. A shade over what is
## behind, a light of its shelf's colour round the card, its name, its grade and (upright, where there is room) its
## description under it. A finger turns it; a tap beside it, Esc or the phone's «back» put it away: it flies to where it
## lies (`home`: its place on the page, its cell of the bag, the wall), turning over, or with none in sight away into the
## light, and the dark goes out meanwhile. It is a system window (Hud.SYSTEM_MENU): the world behind is blurred, and one of
## this device alone stands still.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Shade := preload("res://src/client/ui/kit/shade.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const CardFace := preload("res://src/client/ui/book/card_face.gd")
const CardMaking := preload("res://src/client/ui/book/card_making.gd")
const CardStage := preload("res://src/client/ui/book/card_stage.gd")

signal closed

const SHADE := Color(0.03, 0.03, 0.04, 0.62)
## A finger may still be on its way through the page it was opened from.
const GRACE := 0.35
const FADE_IN := 0.25
## The light behind a card of each shelf.
const GLOW := {"place": Color("12806e"), "sky": Color("3d49c0"), "beast": Color("8c4a18"), "craft": Color("5a6b80"),
	"fight": Color("a32440"), "road": Color("17729c"), "build": Color("9c3a22"), "food": Color("4f8f24"),
	"find": Color("7437ab"), "crew": Color("a33a7e"), "trophy": Color("a8741c"), "insect": Color("7d8a1f"), "curio": Color("0f7a8a")}
## The most of the screen the card takes, across and down: rocking it comes to the screen's sides and no further; the
## room under it for what is said, and how wide that is at most.
const SHARE := Vector2(0.97, 0.94)
const UNDER := 34.0
const SAID := 300.0
## Put away it leaves in OFF seconds, one just put together in OFF_MADE, turning over OVERS times (a row a grade). For the
## first BACK of the way it comes nearer, by NEARER of the card's own pixels, then it goes ever faster; with nowhere to go
## it ends AFAR, so small.
const OFF := 0.46
const OFF_MADE := 0.74
const OVERS := [1, 2, 2, 3, 3]
const BACK := 0.24
const NEARER := 70.0
const AFAR := 0.06
## Seconds a show broken off in the middle fades out in.
const BROKEN := 0.2

var stage := CardStage.new()
var _card := {}
var _grade := 0
## How many of it were put together just now (none: it is only looked at), and how that is shown.
var _made := 0
var _making: CardMaking
var _game
var _told := ""
var _glow: TextureRect
var _said: PanelContainer
var _about: Label
var _age := 0.0
## When the card put together came to rest.
var _rested_at := 0.0
var _gone := false
var _shade := Shade.new(SHADE)
## Where the card lies meanwhile: gives a rectangle of the canvas, an empty one when it is nowhere in sight.
var home := Callable()
## It has flown home (told by `closed`): it is not just gone.
var landed := false
## Seconds from its coming in which a press does nothing: of one that came by itself, the finger may have been at work.
var guard := 0.0
## Seconds since it began to leave, none below 0; where its middle was then and how large it was, and where it goes.
var _off := -1.0
var _from := Vector2.ZERO
var _from_zoom := 1.0
var _goal := Rect2()


## Card `card` (a record) in grade `grade`; `made`: how many of it were put together, or got, just now, which is shown first
## (`game`: whose sounds and buzzes it has); `told`: a line of its own about this very thing.
func _init(card: Dictionary, grade: int, made := 0, game = null, told := "") -> void:
	_card = card
	_told = told
	_grade = clampi(grade, 0, Cards.GRADES.size() - 1)
	_made = made
	_game = game


func _ready() -> void:
	theme = UiStyle.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate.a = 0.0
	add_child(_shade)
	var glow := TextureRect.new()
	var g := Gradient.new()
	var c: Color = GLOW.get(_card.get("category", ""), Color.WHITE)
	g.set_color(0, Color(c, 0.75))
	g.set_color(1, Color(c, 0.0))
	var light := GradientTexture2D.new()
	light.gradient = g
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1.0, 0.5)
	light.width = 96
	light.height = 96
	glow.texture = light
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow = glow
	if _made > 0:
		_making = CardMaking.new(_game, stage, _card, _grade)
		_making.add_child(glow)
		_making.move_child(glow, 1)
		add_child(_making)
	else:
		add_child(glow)
		add_child(stage)
	_said = PanelContainer.new()
	_said.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines := Kit.column(6)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_said.add_child(lines)
	var line := UiStyle.label(Lang.line("[card_and_grade]", [_card.get("title", ""), Cards.GRADE_NAMES[_grade]]), UiStyle.ACCENT)
	if _made > 1:
		line.text = Lang.t(line.text) + " ×%d" % _made
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lines.add_child(line)
	if _told != "":
		var own := UiStyle.label(_told, UiStyle.INK)
		own.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lines.add_child(own)
	_about = Kit.note(_card.get("description", ""), SAID, UiStyle.INK)
	_about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lines.add_child(_about)
	add_child(_said)
	resized.connect(_lay)
	_lay()
	if _made > 0:
		_said.modulate.a = 0.0
		_rested_at = INF
		_making.rested.connect(func() -> void: _rested_at = _age)
	else:
		stage.show_card(_card, _grade)


func _lay() -> void:
	if leaving():
		return
	_about.visible = size.y > size.x and _about.text != ""
	_about.custom_minimum_size.x = minf(SAID, size.x - 48.0)
	_said.reset_size()
	var under := maxf(UNDER, _said.get_combined_minimum_size().y + 8.0)
	var zoom := minf(size.x * SHARE.x / CardFace.CANVAS.x, (size.y - under) * SHARE.y / CardFace.CANVAS.y)
	stage.size = (CardFace.BODY * zoom).floor()
	stage.position = Vector2((size.x - stage.size.x) * 0.5, (size.y - under - stage.size.y) * 0.5).floor()
	_lay_glow()
	_said.position = Vector2((size.x - _said.size.x) * 0.5, minf(stage.position.y + stage.size.y + 2.0, size.y - under)).floor()


## The light of its shelf stands behind the card, where it is and as large as it is.
func _lay_glow() -> void:
	_glow.size = Vector2.ONE * stage.size.y * 1.5
	_glow.position = stage.position + stage.size * 0.5 - _glow.size * 0.5


func _process(delta: float) -> void:
	_age += delta
	if leaving():
		_leave(delta)
		return
	modulate.a = minf(1.0, _age / FADE_IN)
	if _made > 0:
		_said.modulate.a = clampf((_age - _rested_at) / FADE_IN, 0.0, 1.0)
		_glow.modulate.a = _making.light()


# --- Put away ---------------------------------------------------------------------


## Puts the card away: it leaves for where it lies (`home`), and asked for again on the way it is there at once. A show
## broken off in the middle only fades. `at_once`: all of it is gone at once.
func close(at_once := false) -> void:
	if _gone:
		return
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if at_once or not is_visible_in_tree():
		_let_go()
		_end()
	elif leaving():
		_carry(1.0)
		_arrive()
	else:
		_off = 0.0
		if _made > 0 and _making.going():
			_let_go()
			return
		_from = stage.position + stage.size * 0.5
		_from_zoom = stage.face.zoom()
		_goal = _home()
		if _made > 0:
			_making.leave()
		_say("card_off", 0, 1.0 if _made > 0 else 0.5, OFF_MADE / _way_off())


## Is it on its way off? What is behind is sharp again meanwhile (Hud.system_menu_open).
func leaving() -> bool:
	return _off >= 0.0


func _way_off() -> float:
	return OFF_MADE if _made > 0 else OFF


## Where the card lies, in this control's own pixels.
func _home() -> Rect2:
	var at: Rect2 = home.call() if home.is_valid() else Rect2()
	return get_global_transform().affine_inverse() * at if at.has_area() else at


func _leave(delta: float) -> void:
	if _gone:
		if stage.visible:
			modulate.a -= delta / BROKEN
			if modulate.a <= 0.0:
				_end()
		elif not _making.flying():
			_end()
		return
	_off += delta
	var u := minf(_off / _way_off(), 1.0)
	var left := 1.0 - smoothstep(0.08, 0.8, u)
	_shade.modulate.a = left
	_glow.modulate.a = left
	_said.modulate.a = minf(_said.modulate.a, 1.0 - smoothstep(0.0, 0.3, u))
	_carry(u)
	if _made > 0:
		_making.shed(Rect2(stage.position, stage.size), delta, left)
	if u >= 1.0:
		_arrive()


## The card `u` of its way: a little nearer first, then ever faster to its place; it has turned over a little before it is
## there, each time with a tick.
func _carry(u: float) -> void:
	var goal := _home()
	if goal.has_area() and _goal.has_area():
		_goal = goal
	var way := pow(clampf((u - BACK) / (1.0 - BACK), 0.0, 1.0), 1.9)
	var small := AFAR
	var at := _from
	if _goal.has_area():
		small = minf(_goal.size.x / CardFace.BODY.x, _goal.size.y / CardFace.BODY.y) / _from_zoom
		at = _from.lerp(_goal.get_center(), way)
		at.x += signf(_goal.get_center().x - _from.x) * size.x * 0.06 * sin(PI * way)
	else:
		# Back into the light it came out of.
		stage.face.lit = Color(CardMaking.LIGHTS[_grade][0], 0.75 * smoothstep(0.45, 1.0, u))
	stage.size = CardFace.BODY * _from_zoom * pow(small, way)
	stage.position = at - stage.size * 0.5
	stage.nearer = NEARER * sin(PI * minf(u / (BACK * 2.0), 1.0))
	var was := roundf(stage.aside / PI)
	stage.aside = PI * OVERS[_grade] * smoothstep(BACK * 0.5, 0.93, u)
	if roundf(stage.aside / PI) != was:
		_feel("card_turn", 0.7)
	_lay_glow()


## The end of its way: it lies where it lies again, with a knock, and one just put together throws its last sparks there.
func _arrive() -> void:
	landed = _goal.has_area()
	_let_go()
	if landed:
		_say("card_lands", mini(_grade + 1, 4), 0.9 if _made > 0 else 0.45, 0.88)
		_feel("card_lands", 1.0 + 0.1 * _grade if _made > 0 else 0.6)
		if _made > 0 and _grade >= 3:
			_feel("card_glitter", 0.4 + 0.2 * (_grade - 3), 0.18)
	if _made > 0:
		stage.visible = false
		_making.land(Rect2(stage.position, stage.size), landed)
	else:
		_end()


## The card is no longer here: whoever showed it has it again. What is left of the show takes no more taps.
func _let_go() -> void:
	_gone = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	closed.emit()


func _end() -> void:
	visible = false
	queue_free()


func _say(id: String, variant: int, volume: float, pitch := 1.0) -> void:
	if _game is Node and _game.get("sound") != null:
		_game.sound.play(id, Vector3.INF, volume, pitch, "UI", variant)


func _feel(id: String, strength: float, later := 0.0) -> void:
	Vibration.play(_game, id, later, strength)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _age < guard:
			return
		if leaving():
			if event.pressed:
				close()
		elif _made > 0 and _making.going():
			if event.pressed:
				_making.hurry()
		elif not event.pressed and _age >= GRACE and _age >= _rested_at + GRACE:
			close()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not _gone:
		get_viewport().set_input_as_handled()
		if event.physical_keycode != KEY_ESCAPE and _age < guard:
			return
		if event.physical_keycode != KEY_ESCAPE and _made > 0 and _making.going():
			_making.hurry()
		else:
			close()
