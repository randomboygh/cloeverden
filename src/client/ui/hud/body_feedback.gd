extends Control
## How the screen answers what happens to the body (plan/design/ui.md, section 4): a
## hurt reddens the edges of the screen, shakes the camera the more the bigger it is
## (unless the setting «Тряска экрана» is off), buzzes the phone (Vibration) and puts "-N" over the player's head, a heal
## does the same in green, and food in amber with "+N" by the food icon. It watches the
## character's Vitals each frame, so it shows whatever changed them (hunger, water,
## animals, fire, food, bandages). A slow loss (hunger, drowning) is gathered and shown
## once it adds up to a whole point; the slow healing of a fed body shows nothing.
## The edges also frost over blue while the body is cold, more the colder, and beat red
## like a heart while health is low.
## Drawn under the rest of the interface, over the whole screen. `game` is the Main node.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const Vitals := preload("res://src/shared/game/player/vitals.gd")
const BlowMarks := preload("res://src/client/ui/hud/blow_marks.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## What a change of each kind looks like: frame and number colour, and icon.
const KINDS := {
	"hurt": [UiStyle.DANGER, "heart"],
	"heal": [UiStyle.GOOD, "heart"],
	"food": [UiStyle.ACCENT, "food"],
}
## A gain at least this big in one frame is shown (eating, a bandage); less is the slow
## healing of a fed body.
const SUDDEN := 0.5
## Seconds between two numbers of one kind, so a slow loss shows a number now and then.
const EVERY := 0.4
## Seconds the frame takes to fade, and how far (UI px) and how long a number rises.
const FADE := 1.0
const RISE := 14.0
const FLOAT_TIME := 1.1
## The frame: bands of UI pixels along the edges, each fainter inwards, over a faint
## wash of the whole screen.
const BANDS := [0.9, 0.65, 0.45, 0.28, 0.14]
const BAND := 5.0
const WASH := 0.12
## The cold: an icy frame along the edges, growing from Vitals.COLD down to CHILL_FULL
## degrees of warmth below Vitals.FREEZING, eased by CHILL_EASE a second; it breathes
## while the body freezes.
const CHILL_COLOR := Color(0.55, 0.82, 1.0)
const CHILL_FULL := 6.0
const CHILL_EASE := 0.5
## Low health: below LOW_HEALTH the screen reddens and a dark crimson vignette, soft
## inwards and heavy in the corners (unlike the hurt's even bands), beats like a slow
## heart (HEART_BPM from LOW_HEALTH to 0): with each beat it jumps in HEART_REACH of the
## screen from every edge in HEART_HIT of the beat, then slides back out slowly, and the
## picture under it goes darker and harsher for that moment (grade `heart`).
const LOW_HEALTH := 30.0
const HEART_COLOR := Color(0.62, 0.0, 0.06)
const HEART_BPM := Vector2(15.0, 30.0)
const HEART_RINGS := 10
const HEART_REACH := 0.2
const HEART_HIT := 0.04
## The camera shakes by a low-res pixel for each this many points of a hurt, up to
## SHAKE_MOST pixels.
const SHAKE_PER := 4.0
const SHAKE_MOST := 6.0

var game
## Health and satiety last frame (none yet: -1).
var _health := -1.0
var _satiety := -1.0
## Change not shown yet and seconds since the last number, by kind.
var _pending := {"hurt": 0.0, "heal": 0.0, "food": 0.0}
var _since := {"hurt": EVERY, "heal": EVERY, "food": EVERY}
## How strong the frame is now (0..1), its colour and the seconds it fades in.
var frame := 0.0
var frame_color := UiStyle.DANGER
var _fade := FADE
## The way on the screen the hurt shown came from (hurt_from), ZERO none: that side alone reddens (the user's pick
## 2026-12-27), and when it was told (msec).
var _from := Vector2.ZERO
var _from_at := -10000
const FROM_MS := 700
## How strong that hurt was, 0 light..1 heavy (struck): how deep and how red that side goes, soft and bright
## (Settings `fight_fx`): [share of the screen's shorter side, its redness], light to heavy.
var _hard := 0.5
const SIDE_LOOKS := [[], [Vector2(0.06, 0.26), Vector2(0.45, 0.8)], [Vector2(0.1, 0.42), Vector2(0.7, 1.0)]]
## The marks of blows on the screen's edge (BlowMarks), drawn over the redness.
var marks := BlowMarks.new()
## How weak the body is (0 at LOW_HEALTH and over, 1 at none) and the heart's beat clock.
var _weak := 0.0
var _beat := 0.0
## How dark the picture is under the beat now (grade `heart`).
var _dark := 0.0
## How strong the icy frame of the cold is now, 0..1, and whether the body freezes.
var _chill := 0.0
var _freezing := false
## The numbers rising: {"node": HBoxContainer, "age": seconds}.
var floats := []
## Held on by the developer's «Эффекты и явления» window (ScreenEffects), whatever the body is:
## "heart" (the low health's beat) and "cold" (the icy frame), each 0..1.
var held := {}


func _init(g) -> void:
	game = g


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	var c = game.character
	if c == null:
		return
	var v = c.vitals
	if c.is_dead() or _health < 0.0:
		# Coming back to life is not a heal.
		_health = v.health
		_satiety = v.satiety
	else:
		_take("hurt", _health - v.health, 0.0)
		_take("heal", v.health - _health, SUDDEN)
		_take("food", v.satiety - _satiety, SUDDEN)
		_health = v.health
		_satiety = v.satiety
	for k in _pending:
		_since[k] += delta
		if _pending[k] >= 1.0 and _since[k] >= EVERY:
			_show(k, roundi(_pending[k]))
			_pending[k] = 0.0
			_since[k] = 0.0
	if frame > 0.0:
		frame = maxf(0.0, frame - delta / _fade)
		queue_redraw()
	_weak = 0.0 if c.is_dead() else clampf((LOW_HEALTH - v.health) / LOW_HEALTH, 0.0, 1.0)
	_weak = maxf(_weak, held.get("heart", 0.0))
	if _weak > 0.0:
		_beat = fmod(_beat + delta * lerpf(HEART_BPM.x, HEART_BPM.y, _weak) / 60.0, 1.0)
		queue_redraw()
	elif _beat != 0.0:
		_beat = 0.0
		queue_redraw()
	if marks.step(delta):
		queue_redraw()
	_dark_picture()
	var warmth: float = v.warmth if not c.is_dead() else Vitals.COMFORT
	var want := maxf(clampf((Vitals.COLD - warmth) / (Vitals.COLD - Vitals.FREEZING + CHILL_FULL), 0.0, 1.0),
		held.get("cold", 0.0))
	_freezing = warmth < Vitals.FREEZING or held.get("cold", 0.0) >= 1.0
	if want != _chill or _chill > 0.0:
		_chill = move_toward(_chill, want, delta * CHILL_EASE)
		queue_redraw()
	_move_floats(delta)


## The edges glow `color` and fade in `fade` seconds (a skill's new level, LevelUp),
## unless a hurt reddens them now.
func glow(color: Color, fade: float) -> void:
	if frame_color == UiStyle.DANGER and frame > 0.15:
		return
	frame_color = color
	frame = 1.0
	_fade = fade
	queue_redraw()


## Shows a change of `n` points of `kind` ("hurt", "heal", "food") as one of the body
## would: the developer's «Эффекты и явления» window (ScreenEffects).
func preview(kind: String, n: int) -> void:
	_show(kind, n)


## Gathers `amount` of change of `kind`; a gain smaller than `least` in one frame is
## let go.
func _take(kind: String, amount: float, least: float) -> void:
	if amount > 0.0 and amount >= least:
		_pending[kind] += amount


## A blow threw the body along `push` (world x, z): the hurt told now or next came from the other side.
func hurt_from(push: Vector2) -> void:
	if push.length() < 0.01:
		return
	_from = -PixelView.screen_dir(push).normalized()
	_from_at = Time.get_ticks_msec()


## A blow from `from` (world units) of `power` 0..1 hurt the body and left `mark` (HurtFx.mark_of) on that side.
func struck(from: Vector3, power: float, mark: String) -> void:
	hurt_from(Vector2(game.player.position.x - from.x, game.player.position.z - from.z))
	_hard = power
	if game.fight_fx.strength > 0 and _from != Vector2.ZERO:
		marks.add(mark, _from, power, game.fight_fx.strength == 2)
		queue_redraw()


## Shows a change of `n` points of `kind`: the frame, stronger for more, and its number.
func _show(kind: String, n: int) -> void:
	if n <= 0:
		return
	var strength := 0.6 + 0.4 * minf(n / 15.0, 1.0)
	if kind == "hurt" and n >= 2 and game.settings.value("shake"):
		game.view.shake(clampf(n / SHAKE_PER, 1.0, SHAKE_MOST))
	if kind == "hurt" and n >= 2:
		Vibration.hurt(game, n)
	# A hurt is not hidden by a heal shown at the same time.
	if kind == "hurt" or frame_color != UiStyle.DANGER or frame < 0.15:
		frame_color = KINDS[kind][0]
		frame = maxf(frame, strength)
		_fade = FADE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 2)
	var icon := TextureRect.new()
	icon.texture = ItemIcons.picture(KINDS[kind][1])
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)
	var label := UiStyle.label(("-%d" if kind == "hurt" else "+%d") % n, KINDS[kind][0])
	label.add_theme_color_override("font_outline_color", UiStyle.EDGE)
	label.add_theme_constant_override("outline_size", 4)
	row.add_child(label)
	add_child(row)
	# A number shown while others still rise stands above them.
	var young := floats.filter(func(f: Dictionary) -> bool: return f.age < FLOAT_TIME * 0.5).size()
	floats.append({"node": row, "age": 0.0, "lift": young * 12.0})
	_move_floats(0.0)


## Keeps the numbers over the player's head, rising and fading.
func _move_floats(delta: float) -> void:
	if floats.is_empty():
		return
	var head: Vector3 = game.player.position + PixelView.up_drawn(Body.HEIGHT * WorldData.CELL + 0.25)
	var at: Vector2 = (game.view.screen_of(head) - get_global_transform().origin) / get_global_transform().get_scale()
	for f in floats.duplicate():
		f.age += delta
		var row: HBoxContainer = f.node
		if f.age >= FLOAT_TIME:
			floats.erase(f)
			row.queue_free()
			continue
		var t: float = f.age / FLOAT_TIME
		row.reset_size()
		row.position = (at + Vector2(-row.size.x * 0.5, -row.size.y - f.lift - RISE * t)).floor()
		row.modulate.a = 1.0 if t < 0.6 else 1.0 - (t - 0.6) / 0.4


## The frame: bands along every edge of the whole screen (past the safe rect), the
## outer ones stronger.
func _draw() -> void:
	var s := get_global_transform().get_scale()
	var full := Rect2(-get_global_transform().origin / s, get_viewport_rect().size / s).grow(1)
	if _chill > 0.0:
		# The cold's frame: wider the colder, breathing while the body freezes.
		var k := _chill * (0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.003) if _freezing else 1.0)
		var bands := 2 + int(round(_chill * 4.0))
		for i in bands:
			_band(full.grow(-i * BAND), Color(CHILL_COLOR, 0.55 * k * (1.0 - float(i) / bands)))
	if _weak > 0.0:
		_heart(full)
	_reddens(full)
	marks.draw(self, full)


## The frame of a hurt, a heal or food.
func _reddens(full: Rect2) -> void:
	if frame <= 0.0:
		return
	if frame_color == UiStyle.DANGER and _from != Vector2.ZERO and Time.get_ticks_msec() - _from_at < FROM_MS + 1000.0 * _fade \
			and game.fight_fx.strength > 0:
		_side(full)
		return
	draw_rect(full, Color(frame_color, WASH * frame))
	for i in BANDS.size():
		_band(full.grow(-i * BAND), Color(frame_color, BANDS[i] * frame))


## The side of `full` the hurt came from reddens, thick there and gone toward the corners' far ends; the others keep a trace.
func _side(full: Rect2) -> void:
	var how: Array = SIDE_LOOKS[clampi(game.fight_fx.strength, 1, 2)]
	var deep := minf(full.size.x, full.size.y) * lerpf(how[0].x, how[0].y, _hard)
	var most := lerpf(how[1].x, how[1].y, _hard) * frame
	var clear := Color(frame_color, 0.0)
	var c := [full.position, Vector2(full.end.x, full.position.y), full.end, Vector2(full.position.x, full.end.y)]
	var ins := [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)]
	for i in 4:
		var k := maxf(0.0, _from.dot(-ins[i]))
		if k < 0.05:
			continue
		var col := Color(frame_color, most * k)
		var d: Vector2 = ins[i] * deep * k
		var a: Vector2 = c[i]
		var b: Vector2 = c[(i + 1) % 4]
		var m := (a + b) * 0.5
		# Two halves, strongest at the middle of the side.
		var weak := Color(frame_color, most * k * 0.35)
		draw_polygon(PackedVector2Array([a, m, m + d, a + d * 0.4]), PackedColorArray([weak, col, clear, clear]))
		draw_polygon(PackedVector2Array([m, b, b + d * 0.4, m + d]), PackedColorArray([col, weak, clear, clear]))


## The heart beating at low health over `full`: the vignette jumps in with the beat and
## eases back out; the screen reddens with it.
func _heart(full: Rect2) -> void:
	var k := _beat_push()
	draw_rect(full, Color(0.7, 0.0, 0.05, (0.04 + 0.12 * k) * (0.4 + 0.6 * _weak)))
	# Between beats a thin frame stays; at the beat it reaches HEART_REACH of each side.
	var reach := lerpf(0.05 + 0.03 * _weak, HEART_REACH, k)
	var depth := full.size * reach
	for i in HEART_RINGS:
		var t := float(i) / HEART_RINGS
		var a := (1.0 - t) * (1.0 - t) * (0.4 + 0.45 * k) * (0.5 + 0.5 * _weak)
		var col := Color(HEART_COLOR, a * 0.5)
		var w := depth / HEART_RINGS
		var r := full.grow_individual(-t * depth.x, -t * depth.y, -t * depth.x, -t * depth.y)
		draw_rect(Rect2(r.position, Vector2(r.size.x, w.y)), col)
		draw_rect(Rect2(r.position.x, r.end.y - w.y, r.size.x, w.y), col)
		draw_rect(Rect2(r.position.x, r.position.y + w.y, w.x, r.size.y - 2 * w.y), col)
		draw_rect(Rect2(r.end.x - w.x, r.position.y + w.y, w.x, r.size.y - 2 * w.y), col)
		# The corners heavier: a disc in each, inside the rings.
		var cr := minf(depth.x, depth.y) * (1.0 - t) * 0.9
		for corner: Vector2 in [full.position, Vector2(full.end.x, full.position.y), full.end, Vector2(full.position.x, full.end.y)]:
			draw_circle(corner, cr, Color(HEART_COLOR, a * 0.35))


## How far the heart's beat has pushed in now, 0..1: up fast in HEART_HIT of the beat,
## then back down smoothly over the rest.
func _beat_push() -> float:
	if _weak <= 0.0:
		return 0.0
	if _beat < HEART_HIT:
		return smoothstep(0.0, 1.0, _beat / HEART_HIT)
	var back := (_beat - HEART_HIT) / (1.0 - HEART_HIT)
	return (1.0 - back) * (1.0 - back) * (1.0 - back * 0.5)


## The picture under the beat goes darker and harsher (grade `heart`), set only when it
## changes.
func _dark_picture() -> void:
	var k := snappedf(_beat_push() * (0.5 + 0.5 * _weak), 0.01)
	if k == _dark or game.view == null:
		return
	_dark = k
	game.view.set_grade("heart", k)


## One band of a frame, BAND wide, along the inside of `r`.
func _band(r: Rect2, col: Color) -> void:
	draw_rect(Rect2(r.position, Vector2(r.size.x, BAND)), col)
	draw_rect(Rect2(r.position.x, r.end.y - BAND, r.size.x, BAND), col)
	draw_rect(Rect2(r.position.x, r.position.y + BAND, BAND, r.size.y - 2 * BAND), col)
	draw_rect(Rect2(r.end.x - BAND, r.position.y + BAND, BAND, r.size.y - 2 * BAND), col)
