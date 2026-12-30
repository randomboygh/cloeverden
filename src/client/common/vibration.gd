extends RefCounted
## The phone's vibration, as the setting «Вибрация» allows: «выкл», «только важное»
## (IMPORTANT: a hurt, death, a bite on the line, a full bag, a tool broken), «обычно»
## (USUAL: what happens now and then and is felt without the sound too) or «всё» (ALL:
## the frequent and the faint as well). Each pattern is a few short pulses with
## pauses between them, and a strength the Android build gives (Input.vibrate_handheld's
## amplitude); in the browser it goes through the Vibration API, which Android's browsers
## have and Safari has not (there nothing happens), with no strength. Browsers buzz only
## after the first tap on the page, which the game has by then. Who buzzes what: Haptics
## (what the body and the world do), BodyFeedback (a hurt), Controls._did (a strike, a tree
## felled, a shot that hits, a fish caught, a block set), Props (a thing set down lands),
## BuildMode (a thing taken up, a figure of the blueprint laid), Steps (a landing, water),
## Nature (thunder), WhaleFeel (a whale), LevelUp, Voices (a beast warns), Sound (buttons).

## The setting's steps (`vibration`).
const ThunderShape := preload("res://src/client/common/thunder_shape.gd")
const Journal := preload("res://src/shared/log/journal.gd")

const OFF := 0
const IMPORTANT := 1
const USUAL := 2
const ALL := 3

## Milliseconds of a strike's tick, and of a hurt: HURT_MS and HURT_PER_POINT more for
## each point, up to HURT_MOST.
const HIT_MS := 18
const HURT_MS := 40
const HURT_PER_POINT := 8
const HURT_MOST := 220

## Each pattern: its pulses and pauses in milliseconds (on, off, on…), the strength of
## each pulse 0..1 (one for all, or one a pulse) and the step of the setting it needs.
const PATTERNS := {
	# А: a fish bites, tap-tap, as the float goes under.
	"bite": [[25, 80, 25], 0.5, IMPORTANT],
	# Б: a felled tree hits the ground.
	"tree": [[110], 0.6, USUAL],
	# В: thunder near, a rumble (its strength scaled by how near); the thunder heard is
	# followed by its own long shape instead (rumble), this when its shape is unknown.
	"thunder": [[60, 40, 90, 60, 40], [0.5, 0.8, 0.4], USUAL],
	# Г: a skill's new level, a trill.
	"level": [[30, 60, 30, 60, 80], [0.5, 0.5, 0.8], USUAL],
	# Д: a thing made at the workshop.
	"made": [[20, 50, 20], 0.4, ALL],
	# Е: a beast near growls, warning one off.
	"warn": [[15, 120, 15, 120, 15], 0.3, ALL],
	# Ж: death, a long blow that fades.
	"death": [[200, 100, 120, 100, 60], [1.0, 0.6, 0.3], IMPORTANT],
	# З: low health, the heart (Haptics beats it).
	"heart": [[30, 120, 20], [0.5, 0.3], ALL],
	# И: a thing set down lands with its thud.
	"thud": [[25], 0.4, USUAL],
	# Й: a thing taken up in the build mode, a light tick (BuildMode, the user's pick of 2026-11-26).
	"lift": [[12], 0.3, USUAL],
	# К: something picked up off the ground.
	"pickup": [[10], 0.3, ALL],
	# Л: the bag is full, «no».
	"full": [[40, 60, 40], 0.6, IMPORTANT],
	# М: a landing that does not hurt (Steps scales it by the fall).
	"land": [[8], 0.12, ALL],
	# Н: a button of the interface.
	"click": [[8], 0.3, ALL],
	# П: a tool broke, a sharp snap.
	"broke": [[50], 0.9, IMPORTANT],
	# Р: a fire caught near, two soft pushes.
	"fire": [[15, 70, 30], 0.4, USUAL],
	# С: into the water.
	"splash": [[40], 0.4, USUAL],
	# Т: a shot hits what it was aimed at, «тунн»: a knock humming away (the user's ask 2026-12-21).
	"shot": [[40, 15, 30, 15, 22, 15, 14], [0.8, 0.55, 0.35, 0.2], USUAL],
	# Т2: a notch of a weapon drawn, a kitchen timer's dial turned (WeaponAim), and the last, drawn to the full.
	"notch": [[6], 0.15, ALL],
	"drawn": [[14], 0.35, ALL],
	# У: an invitation to a team, a line in the chat.
	"call": [[20, 100, 20], 0.4, USUAL],
	# Ф: woken from sleep.
	"wake": [[80], 0.3, USUAL],
	# Х: the season turns, a soft wave.
	"season": [[30, 60, 50, 60, 30], [0.2, 0.35, 0.2], ALL],
	# Ц: lightning strikes close.
	"strike": [[150], 1.0, ALL],
	# Ч: a fish pulled out, a crop reaped.
	"catch": [[25, 60, 40], [0.4, 0.6], ALL],
	# The lock on the action button snaps shut, and opens (WorkLock).
	"lock": [[14, 45, 34], [0.35, 0.7], USUAL],
	"unlock": [[20], 0.4, USUAL],
	# Ш: a figure of the blueprint laid, taken off or marked to replace, a ghost thing set in
	# it, the finger lifted (BuildMode, the user's pick of 2026-11-27, 6Б).
	"lay": [[14], 0.35, USUAL],
	# Щ: a block set, by the blueprint or by the brush, a faint tick at each (Controls._did;
	# «всё» only, the user's pick of 2026-11-27, 6В).
	"block": [[8], 0.2, ALL],
	# Э: a collectible card put together (CardMaking; while they gather it flutters by itself): a part or a card lands,
	# ringing a little; the new one turns over; the burst, by its grade: a page turned, then a blow and its echoes ever
	# richer, a gem's with a beat before it; the card comes to rest; a gold and a gem card's glitter afterwards.
	"card_lands": [[18, 34, 8], [0.5, 0.2], USUAL],
	"card_turn": [[13], 0.4, USUAL],
	"card_made_1": [[45, 50, 25], [0.7, 0.3], USUAL],
	"card_made_2": [[75, 45, 40, 45, 20], [0.85, 0.45, 0.25], USUAL],
	"card_made_3": [[90, 45, 50, 45, 35, 45, 20], [0.9, 0.55, 0.4, 0.25], USUAL],
	"card_made_4": [[120, 45, 70, 45, 50, 45, 35, 45, 20], [1.0, 0.65, 0.5, 0.35, 0.2], USUAL],
	"card_made_5": [[45, 40, 165, 40, 85, 40, 60, 40, 45, 40, 30, 40, 18], [0.7, 1.0, 0.75, 0.6, 0.45, 0.3, 0.2], USUAL],
	"card_rest": [[32], 0.6, USUAL],
	# A whale (WhaleFeel): the hum of a song and the clicks (only where the heard one's shape is unknown), its breath, out of the water, its fall.
	"whale_song": [[90, 70, 120, 70, 130, 70, 90], [0.12, 0.22, 0.3, 0.15], USUAL],
	"whale_clicks": [[8, 117, 8, 112, 8, 107, 8], 0.16, ALL],
	"whale_blow": [[45, 20, 35, 30, 20, 40, 10], [0.35, 0.25, 0.15, 0.1], ALL],
	"whale_rise": [[30, 40, 60, 30, 90], [0.2, 0.35, 0.5], USUAL],
	"whale_splash": [[170, 60, 130, 30, 110, 40, 70, 50, 40], [1.0, 0.6, 0.45, 0.25, 0.12], USUAL],
	"card_glitter": [[7, 80, 7, 50, 9, 110, 7, 60, 7, 130, 9, 70, 7, 120, 7], [0.35, 0.4, 0.45, 0.3, 0.3, 0.3, 0.2, 0.15], USUAL],
}


## True where the device can buzz at all.
static func supported() -> bool:
	if OS.has_feature("web"):
		# The browser hands a JS boolean back as an int; int == bool is a runtime error.
		return int(JavaScriptBridge.eval("typeof navigator.vibrate === 'function' ? 1 : 0", true)) == 1
	return OS.has_feature("android")


## Whether the setting lets buzzes of `level` through.
static func allows(game, level: int) -> bool:
	# A test's stand-in for Main (a Dictionary) buzzes nothing.
	return game is Node and game.settings != null and int(game.settings.value("vibration")) >= level


## Buzzes for `ms` milliseconds after `delay` seconds at `strength` (0..1, -1 the
## device's own), if the setting lets `level` through.
static func buzz(game, ms: int, delay := 0.0, strength := -1.0, level := USUAL) -> void:
	if allows(game, level):
		_later(game, [ms], [strength], delay)


## Plays pattern `id` of PATTERNS after `delay` seconds, its strength times `scale`.
static func play(game, id: String, delay := 0.0, scale := 1.0) -> void:
	var p: Array = PATTERNS[id]
	if not allows(game, p[2]):
		return
	var strengths: Array = p[1] if p[1] is Array else [p[1]]
	if scale != 1.0:
		strengths = strengths.map(func(s: float) -> float: return clampf(s * scale, 0.05, 1.0))
	_later(game, p[0], strengths, delay)


## The longest a buzz took to ask the device for so far (µs); a longer one than this and
## SLOW_MS is told in the journal (Android asks its system for the permission and the
## vibrator on the game's thread: a stop of the frame, if it is slow, is named there).
static var slowest := 0
const SLOW_MS := 20


## One pulse of `ms` at `strength` on Android, timed (_timed).
static func _buzz_now(ms: int, strength: float) -> void:
	var t := Time.get_ticks_usec()
	Input.vibrate_handheld(ms, strength)
	_timed(t)


## Tells a buzz asked for since `since` (Time µs) in the journal if it was slow (see slowest).
static func _timed(since: int) -> void:
	var us := Time.get_ticks_usec() - since
	if us > slowest and us >= SLOW_MS * 1000:
		Journal.info("perf", "vibration: a buzz took %d ms to ask for" % (us / 1000))
	slowest = maxi(slowest, us)


## A thunder's «ту»: the sharp pulse as the peal comes up, and the pause after; its «дууух»
## at most and at least this long, in BOOM_PARTS pulses fading by BOOM_FADE; and no
## thunder is felt sooner than THUNDER_AGAIN seconds after the last one (a storm
## flashes every few seconds).
const HIT_PULSE := 60
## The pulse of a peal whose bolt is on the screen (as the "strike" pattern's).
const STRIKE_PULSE := 150
const HIT_GAP := 90
## A peal is «loud» while its envelope is above this (ThunderShape).
const LOUD := 0.45
const BOOM_MS := Vector2i(400, 1000)
const BOOM_FADE := [1.0, 0.75, 0.5, 0.3]
const THUNDER_AGAIN := 8.0
## The most pulses a browser takes in one pattern (Chrome refuses a longer one).
const WEB_MOST := 99

## When a thunder was last felt (Time ms).
static var _thunder_at := -100000


## The thunder heard (Sound.play's result: variant `played.variant` at speed
## `played.pitch` from second `played.from`) felt as «ту-дууух» (ThunderShape: a pulse as
## the peal turns loud, then its boom), its strength times `scale`; `struck` when the
## bolt is on the screen and the peal starts at its loudest, the pulse then the strike's.
## A thunder of a mod with other variants than the made ones buzzes the short pattern.
static func rumble(game, played: Dictionary, scale: float, struck := false) -> void:
	var p: Array = PATTERNS.thunder
	if not allows(game, p[2]):
		return
	var now := Time.get_ticks_msec()
	if now - _thunder_at < THUNDER_AGAIN * 1000.0:
		if struck:
			play(game, "strike", 0.0, scale)
		return
	_thunder_at = now
	var v: int = played.get("variant", -1)
	var count: int = game.sound.streams("thunder").size() if game.get("sound") != null else 0
	if v < 0 or count != ThunderShape.ENVELOPES.size():
		play(game, "thunder", 0.0, scale)
		return
	var steps := rumble_steps(ThunderShape.of(v), float(played.get("pitch", 1.0)), scale,
		float(played.get("from", 0.0)), struck)
	_pulses(game, steps[0], steps[1])


## The pulses (on, off… ms) and their strengths of thunder shape `s` played at speed
## `pitch` from second `from`, as strong as `scale` (see rumble): a sharp pulse as the
## peal comes up (the strike's, `struck`), a short pause, then the boom fading over the
## time the peal stays loud.
static func rumble_steps(s: Dictionary, pitch: float, scale: float, from := 0.0, struck := false) -> Array:
	var env: Array = s.env.slice(clampi(floori(from / ThunderShape.STEP), 0, s.env.size() - 1))
	var step := ThunderShape.STEP * 1000.0 / pitch
	var up := 0
	while up < env.size() - 1 and env[up] < LOUD:
		up += 1
	var loud := up
	while loud < env.size() and env[loud] >= LOUD:
		loud += 1
	var steps := [1, maxi(roundi(up * step), 1), STRIKE_PULSE if struck else HIT_PULSE, HIT_GAP]
	var strengths := [0.05, 1.0 if struck else clampf(scale, 0.1, 1.0)]
	var boom := clampi(roundi((loud - up) * step) - HIT_PULSE - HIT_GAP, BOOM_MS.x, BOOM_MS.y)
	for i in BOOM_FADE.size():
		if i > 0:
			steps.append(0)
		steps.append(boom / BOOM_FADE.size())
		strengths.append(clampf(BOOM_FADE[i] * scale, 0.05, 1.0))
	return [steps, strengths]


## Plays pattern `id` of PATTERNS whatever the setting lets through (the «Вибрация» tab of
## «Витрина интерфейса», where one taps a pattern to feel it).
static func feel(game, id: String) -> void:
	var p: Array = PATTERNS[id]
	_pulses(game, p[0], p[1] if p[1] is Array else [p[1]])


## One pulse of `ms` at `strength` (-1 the device's own) whatever the setting (see feel).
static func feel_pulse(game, ms: int, strength := -1.0) -> void:
	_pulses(game, [ms], [strength])


## The buzz of a hurt of `points`.
static func hurt(game, points: int) -> void:
	buzz(game, hurt_ms(points), 0.0, -1.0, IMPORTANT)


## How long the buzz of a hurt of `points` is (ms).
static func hurt_ms(points: int) -> int:
	return mini(HURT_MS + HURT_PER_POINT * points, HURT_MOST)


## The tick of a swing that strikes, `delay` seconds from now.
static func hit(game, delay: float) -> void:
	buzz(game, HIT_MS, delay)


## Pulses worked out by who asks (WhaleFeel), who has asked `allows` first: see _pulses.
static func pulses(game, steps: Array, strengths: Array) -> void:
	_pulses(game, steps, strengths)


static func _later(game, steps: Array, strengths: Array, delay: float) -> void:
	if delay > 0.0:
		game.get_tree().create_timer(delay).timeout.connect(_pulses.bind(game, steps, strengths))
	else:
		_pulses(game, steps, strengths)


## Pulses `steps` (on, off, on… ms): the browser takes the whole pattern at once; the
## Android build buzzes each pulse in its turn at its strength (the last strength
## for the pulses past the list).
static func _pulses(game, steps: Array, strengths: Array) -> void:
	if OS.has_feature("web"):
		var ms := PackedStringArray()
		for s in steps.slice(0, WEB_MOST):
			ms.append(str(int(s)))
		var t := Time.get_ticks_usec()
		JavaScriptBridge.eval("navigator.vibrate && navigator.vibrate([%s])" % ",".join(ms), true)
		_timed(t)
	elif OS.has_feature("android"):
		var at := 0
		for i in range(0, steps.size(), 2):
			var strength: float = strengths[mini(i / 2, strengths.size() - 1)]
			if at == 0:
				_buzz_now(int(steps[i]), strength)
			else:
				game.get_tree().create_timer(at / 1000.0).timeout.connect(
					_buzz_now.bind(int(steps[i]), strength))
			at += int(steps[i]) + (int(steps[i + 1]) if i + 1 < steps.size() else 0)
