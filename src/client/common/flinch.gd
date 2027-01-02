extends RefCounted
## How the picture of one struck moves and reddens, an animal's (Creatures) and a person's (Player.struck) alike: it
## jerks UP pixels up, down again over JERK seconds, and PX pixels along the screen away from the blow, then shakes to
## and fro, HZ times a second, dying away by DAMP, still after TIME seconds (the user's ask 2026-11-20). A strong blow
## shoves it up to SHOVE pixels farther, from where it comes back by SHOVE_TIME (the user's pick 2027-01-02). It flashes
## red (2026-11-21): wholly for FLASH_HOLD seconds, then fading by PixelView.FLASH_STEPS steps, gone after FLASH_TIME.

const PixelView := preload("res://src/client/common/pixel_view.gd")

const PX := 2.0
const UP := 2.0
const JERK := 0.1
const HZ := 7.0
const DAMP := 7.0
const TIME := 0.25
const SHOVE := 4.0
const SHOVE_TIME := 0.4
const FLASH_HOLD := 0.08
const FLASH_TIME := 0.22
## The one a blow kills is white for so many seconds after the standstill it brings (FightFx.freeze; the user's ask 2027-01-02).
const WHITE_TIME := 0.06


## How far one struck `t` seconds ago is moved, in whole pixels: x along the screen away from the blow (less than 0: back
## toward it), y up; `power` 0..1 how strong the blow was past a plain one.
static func px(t: float, power := 0.0) -> Vector2:
	var out := Vector2(PX * exp(-t * DAMP) * cos(t * HZ * TAU), UP * maxf(0.0, 1.0 - t / JERK)) if t < TIME else Vector2.ZERO
	if power > 0.0 and t < SHOVE_TIME:
		# Out over the jerk, back slowly.
		out.x += SHOVE * power * (t / JERK if t < JERK else 1.0 - smoothstep(JERK, SHOVE_TIME, t))
	return out.round()


## How red one struck `t` seconds ago is, in PixelView.FLASH_STEPS-ths.
static func red(t: float) -> int:
	if t < 0.0 or t >= FLASH_TIME:
		return 0
	var left := clampf((FLASH_TIME - t) / (FLASH_TIME - FLASH_HOLD), 0.0, 1.0)
	return ceili(PixelView.FLASH_STEPS * left)


## Seconds it all lasts after a blow of `power`.
static func lasts(power: float) -> float:
	return SHOVE_TIME if power > 0.0 else TIME


## The clock the white goes by, seconds: the real one, as the world stands still meanwhile.
static func clock() -> float:
	return Time.get_ticks_msec() * 0.001
