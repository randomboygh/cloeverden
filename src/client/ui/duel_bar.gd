extends Control
## A duel on the screen as in a fighting game (Duels, queue 2ж item 8; the client's copy game.duel;
## the user's picks 2026-12-22): across the top a band (`band_height`, the HUD puts the rest of its
## top under it, HudLayout._place_top) with two long health bars, the player's on the left and the
## other's on the right, mirrored, each emptying towards the middle; the names under them; between
## them the time left, large, gold on a burgundy plate, and under it a clear burgundy «Сдаться» like the
## chat's phrases (Kit.glass_button); the names gold (UiStyle.DUEL, the user's pick 2026-12-22). A hit shakes a bar and flashes it, the health lost first stays pale and then
## runs down (`Gauge`), a bar under LOW turns burgundy and throbs. Before the first blow a big «3», «2»,
## «1» springs out in the middle of the screen, then «Бой!»; at the end «Победа!», «Поражение» or
## «Ничья» (Protocol.DUEL_OVER), the band held still for END_SHOWN, the beaten one's bar empty.
## Lies over the whole HUD and lets every touch through but its button's. Built by the HUD, run
## every frame only while a duel goes on or its end shows, and drawn anew only when it looks otherwise.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The band's widest (HUD pixels; a wide screen), a bar's height, the room between a bar and the
## time, between the band and the screen's edges.
const BAND_MOST := 440.0
const BAR_H := 12.0
const GAP := 4.0
## The time's and the big words' font sizes (whole steps of the pixel font's 8).
const TIME_FONT := 16
const COUNT_FONT := 56
const WORD_FONT := 40
## Seconds: how long «Бой!» stays, the end's word and the band held after the duel, a word's
## spring, a hit's shake and flash, the health lost held pale before it runs down.
const FIGHT_SHOWN := 1.0
const END_SHOWN := 2.2
const SPRING := 0.22
const SHAKE := 0.25
const FLASH := 0.1
const HOLD := 0.45
## The share of the bar the pale health runs down a second; under LOW of the most a bar is red.
const RUN_DOWN := 0.9
const LOW := 0.25
## The seconds left from which the time's plate blinks red, its digits white (HURRY_PLATE).
const HURRY := 10.0
const HURRY_PLATE := Color("#e0443a")
## The bars' colours: the health (its light top rows and dark bottom ones), low (the duel's burgundy,
## UiStyle.DUEL; the user's ask 2026-12-22), the health lost that runs down, the empty bar.
const FILL := Color("#e9c24c")
const FILL_LIGHT := Color("#fbe592")
const FILL_DARK := Color("#b98a2c")
const LOW_FILL := UiStyle.DUEL
const LOW_LIGHT := Color("#d4607a")
const LOW_DARK := UiStyle.DUEL_DARK
const TRAIL := Color("#f7ead2")
const EMPTY := Color("#3b1a12")
## The colours of the big words: the countdown, «Бой!», the ends; the ends' words.
const WORD_COLORS := {"count": Color("#f2c94c"), "fight": Color("#ff7a3d"), "won": Color("#f2c94c"),
	"lost": Color("#d9634a"), "draw": Color("#f3e7cc")}
const WORDS := {"won": "[duel_victory]", "lost": "[duel_defeat]", "draw": "[duel_draw]"}

var game
## The band's top (HUD pixels), set by the HUD's layout.
var top := 8.0:
	set(v):
		if v != top:
			top = v
			_layout()
var _band: Control
var _time: Label
var _mine_name: Label
var _their_name: Label
var _give_up: Button
var _big: Label
## The two bars: the player's and the other's.
var _mine := Gauge.new()
var _theirs := Gauge.new()
## The band's rectangles, laid out by `_layout`: each bar, the time's plate.
var _mine_rect := Rect2()
var _their_rect := Rect2()
var _plate := Rect2()
var _height := 0.0
## The big word now: its kind (WORD_COLORS) and when it came (seconds).
var _word := ""
var _word_at := 0.0
## While the end shows: until when (seconds); the band stands still meanwhile.
var _ending_until := 0.0
## The last number of the countdown shown, and whether «Бой!» was.
var _counted := -1
var _fought := false
## The duel's clock at the last frame (its steps run the pale health down).
var _last := 0.0
## The time's plate lit red now (its last HURRY seconds blink).
var _hurry_on := false
## What the band was last drawn by: the bars' shares, the plate's light, whether a bar moves (_process).
var _drawn := []


## One health bar: the share shown, the pale share of the health just lost, when it was lost, and
## when the last hit came (it shakes and flashes the bar).
class Gauge:
	var share := 1.0
	var trail := 1.0
	var lost_at := -100.0
	var hit_at := -100.0

	## Takes share `to` at `now`: a drop is a hit (the pale part held, the bar shaken), a rise just shows.
	func take(to: float, now: float) -> void:
		if to < share - 0.004:
			lost_at = now
			hit_at = now
		share = to
		trail = maxf(trail, share)

	## The pale part runs down after HOLD seconds.
	func step(now: float, delta: float) -> void:
		if trail > share and now - lost_at > HOLD:
			trail = maxf(share, trail - RUN_DOWN * delta)

	## Whether it is drawn otherwise each frame now: shaken by a hit, its pale part running down, throbbing low.
	func moves(now: float) -> bool:
		return now - hit_at < SHAKE or trail > share or share < LOW

	func reset() -> void:
		share = 1.0
		trail = 1.0
		lost_at = -100.0
		hit_at = -100.0


func _init(g) -> void:
	game = g


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_band = Control.new()
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.draw.connect(_draw_band)
	add_child(_band)
	_time = _outlined("0:00", TIME_FONT, UiStyle.DUEL_GOLD, 4)
	_band.add_child(_time)
	_mine_name = _outlined("", UiStyle.FONT_SIZE, UiStyle.DUEL_GOLD, 3)
	_band.add_child(_mine_name)
	_their_name = _outlined("", UiStyle.FONT_SIZE, UiStyle.DUEL_GOLD, 3)
	_band.add_child(_their_name)
	_give_up = Kit.glass_button("[give_up]", func() -> void: game.duel.give_up(), 20, UiStyle.DUEL, UiStyle.DUEL_GOLD)
	_band.add_child(_give_up)
	_big = _outlined("", COUNT_FONT, WORD_COLORS.count, 8)
	_big.add_theme_color_override("font_shadow_color", Color(UiStyle.EDGE, 0.6))
	_big.add_theme_constant_override("shadow_offset_x", 3)
	_big.add_theme_constant_override("shadow_offset_y", 3)
	_big.visible = false
	add_child(_big)
	game.duel.changed.connect(_on_duel)
	game.duel.over.connect(_on_over)
	resized.connect(_layout)
	set_process(false)


## The band's height while it shows (the HUD moves its top under it), 0 when it does not.
func band_height() -> float:
	return _height if visible else 0.0


func _on_duel() -> void:
	var now := _now()
	if game.duel.dueling():
		if not visible or _ending_until > now:
			# A new duel: full bars, the countdown from the start.
			_ending_until = 0.0
			_mine.reset()
			_theirs.reset()
			_counted = -1
			_fought = false
			_show_word("", "")
		_their_name.text = game.duel.rival()
		var me := str(game.link.player_name) if game.link != null else ""
		_mine_name.text = me if me != "" else Lang.t("[you]")
		_shown(true)
	elif visible and _ending_until <= now:
		# Ended with no word from the server yet: the band stays a moment, as at an end.
		_ending_until = now + END_SHOWN


## How the duel ended for the player: the big word, the beaten one's bar empty.
func _on_over(outcome: String) -> void:
	var now := _now()
	_ending_until = now + END_SHOWN
	if outcome == "won":
		_theirs.take(0.0, now)
	elif outcome == "lost":
		_mine.take(0.0, now)
	if WORDS.has(outcome):
		_show_word(outcome, Lang.t(WORDS[outcome]))
	if not visible:
		_shown(true)


func _shown(on: bool) -> void:
	var was := visible
	visible = on
	set_process(on)
	_layout()
	if on:
		_process(0.0)
	if was != on:
		_relayout_hud()


func _process(_delta: float) -> void:
	var now := _now()
	var delta := clampf(now - _last, 0.0, 0.1)
	_last = now
	var duel = game.duel
	var ending := _ending_until > now
	if not duel.dueling() and not ending:
		_shown(false)
		return
	if duel.dueling() and not ending:
		_take_health(now)
		var wait: float = duel.countdown()
		if wait > 0.0:
			var n := ceili(wait)
			if n != _counted:
				_counted = n
				_show_word("count", str(n))
				_sound("duel_count")
		elif not _fought:
			_fought = true
			_show_word("fight", Lang.t("[duel_fight]"))
			_sound("duel_fight")
		var s := ceili(duel.left())
		_time.text = "%d:%02d" % [s / 60, s % 60]
		var lit: bool = wait <= 0.0 and duel.left() <= HURRY and fmod(now, 1.0) < 0.6
		if lit != _hurry_on:
			_hurry_on = lit
			_time.add_theme_color_override("font_color", Color.WHITE if lit else UiStyle.DUEL_GOLD)
	_give_up.visible = duel.dueling() and not ending
	_mine.step(now, delta)
	_theirs.step(now, delta)
	_animate_word(now)
	# The band is drawn anew only when it looks otherwise: most of a duel's frames it stands still.
	var looks := [_mine.share, _theirs.share, _hurry_on, _mine.moves(now) or _theirs.moves(now)]
	if looks[3] or looks != _drawn:
		_drawn = looks
		_band.queue_redraw()


## The bars take the player's health (the character's copy) and the other's (Protocol.DUEL).
func _take_health(now: float) -> void:
	var v = game.character.vitals if game.get("character") != null else null
	if v != null:
		_mine.take(clampf((float(v.health) + float(v.extra)) / maxf(1.0, float(v.most)), 0.0, 1.0), now)
	_theirs.take(clampf(float(game.duel.rival_health()) / float(maxi(1, game.duel.rival_most())), 0.0, 1.0), now)


## Shows big word `text` of kind `kind` (WORD_COLORS) from now; "" none.
func _show_word(kind: String, text: String) -> void:
	_word = kind
	_word_at = _now()
	_big.text = text
	_big.add_theme_font_size_override("font_size", COUNT_FONT if kind == "count" else WORD_FONT)
	_big.add_theme_color_override("font_color", WORD_COLORS.get(kind, UiStyle.INK))
	_big.scale = Vector2.ONE
	_big.reset_size()
	_big.pivot_offset = (_big.size * 0.5).floor()
	_big.visible = text != ""
	if kind in ["won", "lost", "draw"]:
		_sound("duel_won" if kind == "won" else "duel_lost")


## The big word springs out (from large to its size, a little past it and back), stays, and fades
## away growing: a number within its second, «Бой!» in FIGHT_SHOWN, an end's in END_SHOWN.
func _animate_word(now: float) -> void:
	if _word == "" or not _big.visible:
		return
	var life := 1.0 if _word == "count" else (FIGHT_SHOWN if _word == "fight" else END_SHOWN)
	var t := now - _word_at
	if t >= life:
		_big.visible = false
		return
	var k := 1.0
	var a := 1.0
	if t < SPRING:
		k = lerpf(2.6 if _word == "count" else 3.2, 1.0, _back(t / SPRING))
		a = clampf(t / (SPRING * 0.5), 0.0, 1.0)
	elif t > life - 0.25:
		var u := (t - (life - 0.25)) / 0.25
		k = 1.0 + 0.35 * u
		a = 1.0 - u
	_big.scale = Vector2(k, k)
	_big.modulate.a = a
	var at := (size * Vector2(0.5, 0.4) - _big.size * 0.5).floor()
	if _word == "fight" and t < SHAKE:
		at.x += roundf(sin(t * 90.0) * 3.0 * (1.0 - t / SHAKE))
	_big.position = at


## Eases out past the end and back (a spring): 0 → 1.
static func _back(x: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)


## The band laid out for the HUD's width: the time in the middle on its plate, a bar each side of
## it, the names under the bars, «Сдаться» under the time.
func _layout() -> void:
	if _band == null:
		return
	var w := minf(size.x - 2.0 * GAP, BAND_MOST)
	var x0 := floorf((size.x - w) * 0.5)
	_time.reset_size()
	var tw := maxf(_time.size.x, 40.0)
	var mid := floorf(size.x * 0.5)
	_plate = Rect2(mid - floorf(tw * 0.5) - 3.0, top, tw + 6.0, _time.size.y)
	var bar_y := top + floorf((_plate.size.y - BAR_H) * 0.5)
	_mine_rect = Rect2(x0, bar_y, _plate.position.x - GAP - x0, BAR_H)
	_their_rect = Rect2(_plate.end.x + GAP, bar_y, x0 + w - _plate.end.x - GAP, BAR_H)
	_time.position = Vector2(mid - floorf(_time.size.x * 0.5), top)
	_mine_name.reset_size()
	_their_name.reset_size()
	_mine_name.position = Vector2(_mine_rect.position.x + 1.0, _mine_rect.end.y + 1.0)
	_their_name.position = Vector2(_their_rect.end.x - 1.0 - _their_name.size.x, _their_rect.end.y + 1.0)
	_give_up.reset_size()
	_give_up.position = Vector2(mid - floorf(_give_up.size.x * 0.5), _plate.end.y + 2.0)
	_height = maxf(_give_up.position.y + _give_up.size.y, _mine_name.position.y + _mine_name.size.y) - top
	_band.position = Vector2.ZERO
	_band.size = size
	_band.queue_redraw()


func _draw_band() -> void:
	var now := _now()
	_draw_bar(_mine_rect, _mine, false, now)
	_draw_bar(_their_rect, _theirs, true, now)
	# The time's plate between the bars: burgundy, lit on top and shaded at the bottom; red blinking at the end.
	var plate: Color = HURRY_PLATE if _hurry_on else UiStyle.DUEL
	_band.draw_rect(_plate, UiStyle.EDGE)
	_band.draw_rect(_plate.grow(-1.0), plate)
	_band.draw_rect(Rect2(_plate.position + Vector2(1, 1), Vector2(_plate.size.x - 2.0, 1.0)), plate.lightened(0.3))
	_band.draw_rect(Rect2(_plate.position.x + 1.0, _plate.end.y - 2.0, _plate.size.x - 2.0, 1.0), UiStyle.DUEL_DARK)


## A bar in rectangle `r` for side `side`, its end at the time slanted (the top row the longest), drawn a
## row at a time: from its outer edge (the right one when `right`) the health, then the pale part just
## lost, the rest empty; its top rows light and bottom ones dark; shaken and flashed after a hit, burgundy
## and throbbing when low.
func _draw_bar(r: Rect2, side: Gauge, right: bool, now: float) -> void:
	if r.size.x < 12.0:
		return
	var since := now - side.hit_at
	if since < SHAKE:
		r.position.x += roundf(sin(since * 80.0) * 2.0 * (1.0 - since / SHAKE))
	var low := side.share < LOW
	var fill := LOW_FILL if low else FILL
	var light := LOW_LIGHT if low else FILL_LIGHT
	var dark := LOW_DARK if low else FILL_DARK
	if low:
		fill = fill.lerp(LOW_LIGHT, 0.35 * (0.5 + 0.5 * sin(now * 9.0)))
	if since < FLASH:
		fill = fill.lerp(Color.WHITE, 0.8)
		light = Color.WHITE
		dark = dark.lerp(Color.WHITE, 0.6)
	var h := int(r.size.y)
	for y in h:
		# The row's span, cut by the slant at the end by the time.
		var a := r.position.x + (float(y) if right else 0.0)
		var b := r.end.x - (0.0 if right else float(y))
		var row_y := r.position.y + y
		_band.draw_rect(Rect2(a, row_y, b - a, 1.0), UiStyle.EDGE)
		if y == 0 or y == h - 1:
			continue
		var x0 := a + 1.0
		var full := b - a - 2.0
		_band.draw_rect(Rect2(x0, row_y, full, 1.0), EMPTY)
		var health := floorf(full * side.share)
		var pale := floorf(full * side.trail)
		if pale > health:
			var px := x0 + full - pale if right else x0 + health
			_band.draw_rect(Rect2(px, row_y, pale - health, 1.0), TRAIL)
		if health > 0.0:
			var c := light if y <= 2 else (dark if y >= h - 3 else fill)
			_band.draw_rect(Rect2(x0 + full - health if right else x0, row_y, health, 1.0), c)


## Plays UI sound `id` (Sound: nothing before the first tap).
func _sound(id: String) -> void:
	if game.get("sound") != null:
		game.sound.play(id, Vector3.INF, 0.8, 1.0, "UI")


## The HUD goes into a duel's look or out of it (Hud.set_dueling): the band came or went.
func _relayout_hud() -> void:
	var hud := get_parent()
	if hud != null and hud.has_method("set_dueling"):
		hud.set_dueling(visible)


static func _outlined(text: String, font: int, color: Color, outline: int) -> Label:
	var l := UiStyle.label(text, color)
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_outline_color", UiStyle.EDGE)
	l.add_theme_constant_override("outline_size", outline)
	return l


## The duel's clock (Duel.now: a shot films it frame by frame).
func _now() -> float:
	return game.duel.now()
