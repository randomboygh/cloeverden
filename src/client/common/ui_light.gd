extends RefCounted
## Where the sun or the moon stands as the screen sees it, for whatever on the interface
## catches its light: the glint on the wooden panels and buttons (PatchBox) now, the glass
## HUD later. The sky (sky.gd) aims it each time it aims its light (`aim`); a reader takes
## `side`, `color`, `strength`, which change only in whole steps (STEPS, the
## kinds of light, LEVELS), so the interface is drawn anew a few times a game hour and at a
## turn of the camera, never every frame. `version` grows at each change: whoever draws
## the light redraws when it differs from the one it drew (Hud.catch_light).
## Before a world is shown (the main menu) the light stands as at a clear morning.
## In a film (tools/shot/film.gd) a day passes in seconds, where the steps show as jerks: `smooth` leaves them out.

## Steps of the light's place across the screen (from the left edge to the right).
const STEPS := 16
## Steps of its strength.
const LEVELS := 4
## How far to one side of the middle the light is when the frames' sides are lit too (`far`).
const FAR := 0.2
## The sun and the moon cross the sky a little off the south (Sky: at noon the shadows fall to a side and stay seen):
## how far off, and the half of their way across the sky; the sines of their height as they rise and at their highest.
const NOON_OFF := deg_to_rad(25.0)
const HALF_WAY := deg_to_rad(45.0)
const LOWEST := sin(deg_to_rad(14.0))
const HIGHEST := sin(deg_to_rad(52.0))

## The kinds of light and their colours (whole pixel colours, no blend between them).
enum Kind { NONE, DAY, LOW, MOON }
const COLORS := {
	Kind.DAY: Color("#fff4d6"),
	Kind.LOW: Color("#ffc27a"),
	Kind.MOON: Color("#c9dcff"),
}
## The glint's own see-through at full strength: it lies over the frame's lighter band.
const MOST := 0.55

## Where the light is across the screen: 0 far left, 1 far right (in STEPS steps).
static var side := 0.3
## The same with no steps, and how high the light has risen: 0 where it rises and sets, 1 at its highest. The streaks
## go by them (GlintLines), a pixel at a time; they do not raise `version`.
static var place := 0.3
static var rise := 0.6
## How strong the glint is, 0..1 (in LEVELS steps); 0 draws none.
static var strength := 0.75
static var kind := Kind.DAY
## Grows at each change of the above.
static var version := 0
## A film's: the light goes without steps, its colour and what is lit or not pass smoothly one into the other, and the
## interface is drawn anew each frame.
static var smooth := false
## The light's colour then, going over to each new kind's by this much a frame.
static var _tint := Color.WHITE
const TINT_EASE := 0.12
## When the time of day last turned (the kind of light changed: sunrise, sunset, moonrise), in
## msec: the sparks on the interface's glints flare one after another for SPARK_SPREAD + SPARK_FLASH.
static var spark_ms := -1000000
## Milliseconds from the first spark to the last (from the light's side of the screen across).
const SPARK_SPREAD := 900
## How long one spark lasts, and its arm's length in pixels through it (0 is a dot).
const SPARK_FLASH := 450
const SPARK_ARMS := [0, 1, 2, 2, 1, 0]
## Whether a kind was aimed yet: the first light of a world sparks nothing.
static var _aimed := false
## Test-only (preview shots): a factor the sparks are slowed by, and they repeat (0: off).
static var spark_slow := 0.0


## Milliseconds a spark's look holds: the interface is drawn anew at most this often while they flare.
const SPARK_TICK := SPARK_FLASH / 6


## The step of the sparks' flaring now (SPARK_TICK): what is drawn changes only when it does.
static func spark_tick() -> int:
	if spark_slow > 0.0:
		return int(Time.get_ticks_msec() / spark_slow / SPARK_TICK)
	return int((Time.get_ticks_msec() - spark_ms) / SPARK_TICK)


## Whether the sparks are flaring now (the interface is drawn anew at each SPARK_TICK meanwhile, Hud.catch_light).
static func sparking() -> bool:
	return spark_slow > 0.0 or Time.get_ticks_msec() - spark_ms < SPARK_SPREAD + SPARK_FLASH


## The arm of the spark `across` the screen (0 left .. 1 right) now, in pixels (0 a dot), or
## -1 while it is not lit: they flare in turn from the light's side.
static func spark_arm(across: float) -> int:
	var t := float(Time.get_ticks_msec() - spark_ms)
	if spark_slow > 0.0:
		t = fmod(Time.get_ticks_msec() / spark_slow, SPARK_SPREAD + SPARK_FLASH + 300.0)
	var turn := across if side < 0.5 else 1.0 - across
	t -= turn * SPARK_SPREAD
	if t < 0.0 or t >= SPARK_FLASH:
		return -1
	return SPARK_ARMS[mini(int(t / SPARK_FLASH * SPARK_ARMS.size()), SPARK_ARMS.size() - 1)]


## The light's colour with the glint's see-through for its strength.
static func color() -> Color:
	return Color(_tint if smooth else COLORS.get(kind, Color.WHITE), MOST * strength)


## Whether a glint is drawn at all.
static func lit() -> bool:
	return kind != Kind.NONE and strength > 0.0


## Whether the light is well to one side: the frames' sides facing it are lit then too.
static func far() -> bool:
	return aside() > 0.0


## How much of their light the frames' sides have then: none or all (`smooth`: or between).
static func aside() -> float:
	var off := absf(side - 0.5)
	return smoothstep(FAR - 0.1, FAR + 0.1, off) if smooth else float(off >= FAR)


## Which end of a streak its short tail is at, away from the light: 0 the right, 1 the left (`smooth`: or between).
static func turned() -> float:
	return smoothstep(0.4, 0.6, side) if smooth else float(side >= 0.5)


## `x` in the interface's whole pixels (`smooth`: as it is, so that a streak slides on).
static func whole(x: float) -> float:
	return x if smooth else roundf(x)


## Aims the light: `over` its way over the ground as the screen sees it (x to the screen's right, y towards the
## viewer), `elevation` its height over the horizon (the world's up part of the direction, 0..1), `light` how bright
## it is 0..1, `moon` whether it is the moon, `low` whether the sun is low and warm.
static func aim(over: Vector2, elevation: float, light: float, moon: bool, low: bool) -> void:
	# By the light's bearing round the view, not its height. From the middle of its way across the sky, where it
	# stands at noon, over the middle of the screen, to where it rises and sets at the screen's edges.
	if over.length() > 0.001:
		place = clampf(0.5 + 0.5 * over.normalized().rotated(NOON_OFF).x / sin(HALF_WAY), 0.0, 1.0)
	rise = clampf((elevation - LOWEST) / (HIGHEST - LOWEST), 0.0, 1.0)
	var new_side := place
	var new_strength := clampf(light, 0.0, 1.0)
	if not smooth:
		new_side = roundf(new_side * STEPS) / STEPS
		new_strength = roundf(new_strength * LEVELS) / LEVELS
	var new_kind := Kind.NONE
	if new_strength > 0.0:
		new_kind = Kind.MOON if moon else (Kind.LOW if low else Kind.DAY)
	if smooth and new_kind != Kind.NONE:
		_tint = _tint.lerp(COLORS[new_kind], TINT_EASE) if lit() else COLORS[new_kind]
	elif new_side == side and new_strength == strength and new_kind == kind:
		return
	# Only as the day turns by itself: the low sun comes or goes (sunrise, sunset, the moon after
	# dusk). A jump of the clock (a setting, the benchmark's night) goes from day to night at once.
	if new_kind != kind and new_kind != Kind.NONE and _aimed and (kind == Kind.LOW or new_kind == Kind.LOW):
		spark_ms = Time.get_ticks_msec()
	_aimed = true
	side = new_side
	strength = new_strength
	kind = new_kind
	version += 1
