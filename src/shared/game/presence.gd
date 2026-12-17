extends RefCounted
## Whether a player looks at the game, told to the others near (their PERSON entry) so they
## know who will not answer now: left alone IDLE_AFTER seconds (no key, tap or mouse), the
## game minimised or its page hidden (or the connection lost, the character lingering),
## the pause menu, the settings or another window over the whole world open, a line being
## written in the chat. The client says it when it changes (Protocol.PRESENCE: [why, ago],
## `ago` the seconds it has been so); the server keeps it on the character (`presence`,
## since `presence_at` on its clock), not in the save. Others draw it over the figure
## (Player.set_away): clouds round the head over a window, dots for the chat; one left
## alone or gone from the game fades the longer they are, and after TIMER_AFTER a clock
## and the time show under the name (Others).

## What a player may be doing instead of looking ("" looks).
const STATES := ["", "idle", "hidden", "menu", "typing"]
## Seconds without a key, a tap or the mouse after which a player is left alone ("idle").
const IDLE_AFTER := 60.0
## Seconds a player is "idle" or "hidden" before the others see for how long.
const TIMER_AFTER := 60.0
## The most seconds a client may say it has been so already.
const MOST_AGO := 3600.0


## `who` (a Character) tells why they do not look at the game (`why`, STATES) since `ago`
## seconds before `now`: false for a state that is none or the same.
static func tell(who, why: String, ago: float, now: float) -> bool:
	if not why in STATES or is_nan(ago):
		return false
	if why == who.presence:
		return false
	who.presence = why
	who.presence_at = now - clampf(ago, 0.0, MOST_AGO) if why != "" else 0.0
	return true


## `who`'s connection was lost (the character lingers): gone from the game since `now`,
## unless they already said so.
static func lost(who, now: float) -> void:
	if who.presence != "hidden":
		who.presence = "hidden"
		who.presence_at = now


## `who` came (back) into the game: looking until they say otherwise.
static func back(who) -> void:
	who.presence = ""
	who.presence_at = 0.0
