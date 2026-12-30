extends RefCounted
## How a cast net goes, by the seconds since it was thrown (ActionsNet throws it; decision 409, the user's picks 2026-12-30): it
## leaves the hand, opens as it flies, lies on the water and sinks, is drawn back by its rope in PULLS pulls closing round
## what is in it, and is lifted out. The server moves the fish in it by this, the client draws it (CastNet) by the same.

## Seconds since the throw began: it leaves the hand, is on the water, has sunk, is drawn in, is up in the hand.
const LEAVES := 0.4
const FALLS := 1.0
const SUNK := 1.9
const DRAWN := 3.6
const LIFTED := 4.1
const PULLS := 3
## The share of the way to the hand it is drawn along the water, before it is lifted.
const NEAR := 0.72
## How high it flies at the middle of its way (world units), its share open as it leaves the hand, drawn in and lifted.
const HIGH := 0.55
const FOLDED := 0.16
const CLOSED := 0.3
const HANGS := 0.2


## The share of the way back it is drawn at `t`: each pull quick at first.
static func drawn(t: float) -> float:
	var k := clampf((t - SUNK) / (DRAWN - SUNK), 0.0, 1.0) * PULLS
	var n := floorf(k)
	return minf((n + smoothstep(0.0, 0.65, k - n)) / PULLS, 1.0)


## How many pulls have begun at `t`.
static func pulls(t: float) -> int:
	return clampi(ceili((t - SUNK) / (DRAWN - SUNK) * PULLS), 0, PULLS)


## Where its middle is at `t`, thrown from `from` onto the water at `at`, with the hand that draws it at `hand`.
static func middle(t: float, from: Vector3, at: Vector3, hand: Vector3) -> Vector3:
	if t < FALLS:
		var k := clampf((t - LEAVES) / (FALLS - LEAVES), 0.0, 1.0)
		return from.lerp(at, k) + Vector3(0.0, 4.0 * HIGH * k * (1.0 - k), 0.0)
	var near := at.lerp(Vector3(hand.x, at.y, hand.z), NEAR)
	return at.lerp(near, drawn(t)) if t < DRAWN else near.lerp(hand, smoothstep(DRAWN, LIFTED, t))


## How open it is at `t`, 0..1.
static func open(t: float) -> float:
	if t < FALLS:
		return lerpf(FOLDED, 1.0, ease(clampf((t - LEAVES) / (FALLS - LEAVES), 0.0, 1.0), 0.55))
	return lerpf(1.0, CLOSED, drawn(t)) if t < DRAWN else lerpf(CLOSED, HANGS, smoothstep(DRAWN, LIFTED, t))
