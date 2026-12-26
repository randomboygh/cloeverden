extends RefCounted
## The front of a downpour or a thunderstorm (Clock.WEATHERS `front`): the rain does not begin everywhere at once, it comes
## over the land with the wind, dry before its line, thickest right behind it (the user's pick, decision 323, item 7).
## The clock keeps it (`front`, told to the clients with the clock's snapshot): how far the line has gone since it set out,
## where from and which way. So that those far apart need not wait for minutes, there is a line every APART world units, all
## going at one pace; each wets the land up to where the next one set out, and then the rain is everywhere and the front over.

## World units a second the line goes: a little slower than one runs.
const PACE := 3.4
## How far upwind of the first of the players it sets out, world units: the time to hear it coming.
const LEAD := 60.0
## World units between two lines, and how far behind a line the thick of the rain reaches (ten seconds of it).
const APART := 400.0
const THICK := 34.0
## How many times harder it rains there.
const THICK_RAIN := 3.0
## A weather that rains harder than this already has no front to come.
const RAINS := 0.3


## Sends a front on its way when the weather of `clock` has just changed to one that has it, and moves the one on its way
## `delta` seconds on; `players` are those of the session. With none there it simply rains.
static func step(clock, delta: float, players: Array) -> void:
	if clock.weather != clock.front_seen:
		var was: int = clock.front_seen
		clock.front_seen = clock.weather
		clock.front_gone = -1.0
		if was >= 0 and not players.is_empty() and clock.season != clock.WINTER and clock.WEATHERS[clock.weather].get("front", false) \
				and clock.WEATHERS[was].get("rain", 0.0) < RAINS and clock.rain < RAINS:
			clock.front_was = was
			clock.front_gone = 0.0
			clock.front_way = clock.wind_angle
			clock.front_from = INF
			for who in players:
				clock.front_from = minf(clock.front_from, along(clock, who.position) - LEAD)
	elif clock.front_gone >= 0.0:
		clock.front_gone += PACE * delta
		if clock.front_gone > APART + THICK:
			clock.front_gone = -1.0


static func on(clock) -> bool:
	return clock.front_gone >= 0.0


## How far along the way of the front point `p` lies (world units).
static func along(clock, p: Vector3) -> float:
	return Vector2(p.x, p.z).dot(Vector2.from_angle(clock.front_way))


## How far ahead of the line coming to it point `p` lies, world units; below 0 behind it, where it rains.
static func ahead(clock, p: Vector3) -> float:
	return fposmod(along(clock, p) - clock.front_from, APART) - clock.front_gone


## How many times the weather's rain falls at `p` now: none before the line, THICK_RAIN right behind it, else 1.
static func rain_share(clock, p: Vector3) -> float:
	if not on(clock):
		return 1.0
	var d := ahead(clock, p)
	return 0.0 if d > 0.0 else (THICK_RAIN if d > -THICK else 1.0)


## Whether the front has not come to the first of the players yet: till then the world's rain, its puddles and its wet wait.
static func waits(clock) -> bool:
	return on(clock) and clock.front_gone < LEAD
