extends RefCounted
## The dash (plan/backlog.md 2ав item 2, idea 9): a short push of the whole body the way the player points, out of the way of
## a beast's blow or a player's. It costs strength (Vitals.COSTS "dash") and guards from nothing: a blow that meets the body
## on its way lands. The client pushes its own body at once and asks (Protocol.DASH); the server pays, and pushes the body it
## checks the walk with.

## The push (Body.shove, cells a second; it dies away by Body.SHOVE_DRAG: about three cells) and the hop with it.
const SPEED := 13.5
const HOP := 2.5
## Seconds between two dashes.
const EVERY := 0.6


## Whether the body of `who` may dash now, the strength aside: on its feet and awake, with nobody on its back.
static func able(who) -> bool:
	return not who.is_dead() and not who.asleep() and not who.body.swimming and who.riding == "" and who.steed == 0 \
		and who.carries == 0 and who.carried_by == 0


## Pushes `body` along `dir` (over the ground).
static func push(body, dir: Vector2) -> void:
	body.shove = dir.normalized() * SPEED
	if body.on_ground and body.velocity_y <= 0.0:
		body.velocity_y = HOP


## `who` dashes along `dir`; whether they did.
static func dash(who, dir: Vector2) -> bool:
	if not dir.is_finite() or dir.length() < 0.1 or not able(who):
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if now - who.dashed_at < EVERY * 0.8 or not who.vitals.spend("dash"):
		return false
	who.dashed_at = now
	push(who.body, dir)
	return true
