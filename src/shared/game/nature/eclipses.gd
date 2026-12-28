extends RefCounted
## The eclipses of the sun (backlog 2я item 16): a rare phenomenon that `darkens` (Phenomena), when one comes. Once in some years
## of the game, in another season each time, its time begins (Calendar.waiting), and it waits for a clear day with somebody
## awake; late in that time it clears the sky itself, at the end it comes under any. It is told of a little before the moon
## touches the sun (Calendar.eclipse: the news), goes over it for the hours its record says (Clock.eclipse_at) and the weather
## holds till it is over. What it does is not here: the daylight and the warmth follow the share of the sun covered
## (Clock.eclipse), and with them the animals, the fish, who sees whom, the light and the sounds.
## The one that goes on and the years they came are saved with the world (to_saved).

const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Meteorites := preload("res://src/shared/game/nature/meteorites.gd")
const Dice := preload("res://src/shared/game/dice.gd")

## Seconds between two looks at the sky.
const LOOK_EVERY := 1.0
## A day for it: the clouds and what falls or hangs in the air under these.
const CLEAR := 0.35
const DRY := 0.1
## It begins with the sun (Clock.sun_time) past the first, and is over by the second: the sun is high enough all the while.
const HOURS := Vector2(0.34, 0.7)
## In such hours it comes within so many days of the game on the average, so not at the first minute of them.
const SOON := 0.08
## From these shares of its time on: the weather clears for it, and it comes under any sky.
const LATE := 0.6
const LAST := 0.85
## The hours of the game between the news and the moon's first touch: two minutes at the default pace.
const WARNS := 1.2
## How long after the hour of its end the weather still holds (days).
const HOLDS := 0.02
## The hour the test page's one begins at when the sun is not up for it.
const CALLED_AT := 0.42

var clock
var players: Array = []
var rng := Dice.fresh()
## The year (Clock.springs) each came last: id -> year.
var came := {}
## The one that goes on was called up by the test page (call_up).
var _called := false
var _look_in := 0.0


## Takes the world's modules (Session).
func setup(s) -> void:
	clock = s.clock
	players = s.players


## Looks once in LOOK_EVERY whether one is over, or is to come now.
func step(delta: float) -> void:
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOK_EVERY
	if clock.eclipse_at >= 0.0:
		# A day put back by the test page or the device's clock (Clock.real_time) ends it too.
		if clock.now() >= clock.eclipse_at + clock.eclipse_days or clock.now() < clock.eclipse_at - 1.0:
			_end()
		return
	for p: Array in clock.calendar.waiting:
		var r := Phenomena.get_record(p[0])
		if not Phenomena.darkens(r) or came.get(p[0], -1) == clock.springs:
			continue
		if _due(r, (clock.season_part() - p[1]) / (p[2] - p[1])):
			came[p[0]] = clock.springs
			_begin(r, WARNS / 24.0)
			return


## Whether eclipse `r` is to come now, `part` of its time gone.
func _due(r: Dictionary, part: float) -> bool:
	var ends: float = clock.time_of_day + (WARNS + float(r.darkens[0])) / 24.0
	if clock.sun_time() < HOURS.x or ends >= 1.0 or clock.sun_time_at(ends) > HOURS.y or not players.any(Meteorites.awake):
		return false
	if part < LAST and not _clear():
		if part >= LATE and clock.weather_auto and clock.real_wind < 0.0 and clock.weather != clock.CLEAR:
			clock.set_weather(clock.CLEAR, true)
		return false
	return part >= LATE or rng.randf() < clock.days(LOOK_EVERY) / SOON


## Whether the sky is clear.
func _clear() -> bool:
	return clock.clouds < CLEAR and clock.rain + clock.hail + clock.snowing + clock.sand + clock.fog < DRY


## Eclipse `r` is told of now and begins in `ahead` days.
func _begin(r: Dictionary, ahead: float) -> void:
	clock.eclipse_days = float(r.darkens[0]) / 24.0
	clock.eclipse_dark = float(r.darkens[1]) / 24.0
	clock.eclipse_at = clock.now() + ahead
	clock.weather_left = maxf(clock.weather_left, ahead + clock.eclipse_days + HOLDS)
	clock.calendar.eclipse = r.id
	_called = false


func _end() -> void:
	clock.eclipse_at = -1.0
	clock.calendar.eclipse = ""
	_called = false


## Eclipse `id` begins at once, by day under a clear sky (the test page, Cheats).
func call_up(id: String) -> void:
	var r := Phenomena.get_record(id)
	if not Phenomena.darkens(r):
		return
	if clock.sun_time() < HOURS.x or clock.sun_time_at(clock.time_of_day + float(r.darkens[0]) / 24.0) > HOURS.y:
		clock.time_of_day = CALLED_AT
	if clock.weather_auto and clock.real_wind < 0.0 and not _clear():
		clock.set_weather(clock.CLEAR, true)
		clock.settle_weather()
	_begin(r, 0.0)
	_called = true


## Ends the one the test page called up; one that came by itself goes on.
func put_off() -> void:
	if _called:
		_end()


## The years they came and the one that goes on, for world.json (Session.to_saved).
func to_saved() -> Dictionary:
	return {"came": came.duplicate(), "id": clock.calendar.eclipse if clock.eclipse_at >= 0.0 else "", "at": clock.eclipse_at}


## Takes back what world.json holds (to_saved): `saved` of any shape, what is wrong in it is left out.
func from_saved(saved: Variant) -> void:
	came = {}
	_end()
	if not saved is Dictionary:
		return
	if saved.get("came") is Dictionary:
		for id: Variant in saved.came:
			if id is String and Phenomena.BY_ID.has(id) and _number(saved.came[id]):
				came[id] = int(saved.came[id])
	if not (saved.get("id") is String and _number(saved.get("at"))):
		return
	var r := Phenomena.get_record(saved.id)
	var ahead := float(saved.at) - float(clock.now())
	if Phenomena.darkens(r) and ahead <= WARNS / 24.0 and ahead > -float(r.darkens[0]) / 24.0:
		_begin(r, ahead)


static func _number(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(v) and absf(v) < float(1 << 30)
