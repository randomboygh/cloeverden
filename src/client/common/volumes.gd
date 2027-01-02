extends RefCounted
## The sound's buses: made, set to the volumes of the settings, turned down for a death (hush) and, the nature's, under
## the music. Apart from sound.gd, as the settings set them before the main menu, whose scene loads no more of the sound
## (src/client/start.gd).

## The buses under Master: music, and the sounds with nature and the interface under
## them, so the sound volume turns all of them down at once; the last two echo (CaveEcho).
const BUSES := [["Music", "Master"], ["Sounds", "Master"], ["Nature", "Sounds"], ["UI", "Sounds"],
	["Grotto", "Sounds"], ["Hall", "Sounds"]]
## Volume steps of the settings, «выкл» to «100%».
const STEPS := 5
const HUSHED := ["Sounds", "Music"]
const HUSH_STEP_DB := 1.0
## While a piece of music plays the Nature bus (birds, wind, water, weather) is held down
## by MUSIC_DUCK_DB so the music is heard; it goes down in MUSIC_DUCK_IN seconds and
## comes back in MUSIC_DUCK_OUT.
const MUSIC_DUCK_DB := -10.0
const MUSIC_DUCK_IN := 1.5
const MUSIC_DUCK_OUT := 3.0
## The volume of each bus the settings ask for, in dB, and how much of the world is heard
## (hush): a death muffles the world's sounds and the music (DeathFx), while the
## interface, which is under Sounds, is lifted back by as much (its own sounds, a death's
## among them, stay as loud).
static var _bus_db := {}
static var _hush_db := 0.0
static var _music_duck_db := 0.0
## A heavy blow dulls the world and the music (daze) by up to DAZE_DB for DAZE_HOLD seconds, back in DAZE_BACK.
const DAZE_DB := -16.0
const DAZE_HOLD := 0.35
const DAZE_BACK := 1.1
static var _daze_db := 0.0
static var _daze_most := 0.0
static var _daze_time := INF


## Adds the buses of BUSES that are not there yet. They are all in default_bus_layout.tres,
## which the engine loads at start: in the browser the sounds play as Web Audio samples
## through a copy of the buses made then, and a bus added later is silent there.
static func make_buses() -> void:
	for b: Array in BUSES:
		if AudioServer.get_bus_index(b[0]) >= 0:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, b[0])
		AudioServer.set_bus_send(i, b[1])


## Sets bus `bus` to volume step `step` of STEPS (0 mutes it).
static func set_volume(bus: String, step: int) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_mute(i, step <= 0)
	_bus_db[bus] = linear_to_db(float(maxi(step, 1)) / STEPS)
	_set_bus(bus)


## Turns the world's sounds and the music down to `level` (linear, 1 as set), in steps of
## HUSH_STEP_DB so a browser is not told of every small change.
static func hush(level: float) -> void:
	var db := snappedf(linear_to_db(clampf(level, 0.01, 1.0)), HUSH_STEP_DB)
	if db == _hush_db:
		return
	_hush_db = db
	for bus: String in ["Sounds", "Music", "UI"]:
		_set_bus(bus)


## Eases the Nature bus down while music plays (`playing`) and back up after it (dB steps of
## HUSH_STEP_DB so the browser is not told of every small change).
static func duck_nature(playing: bool, delta: float) -> void:
	var to := MUSIC_DUCK_DB if playing else 0.0
	var secs := MUSIC_DUCK_IN if to < _music_duck_db else MUSIC_DUCK_OUT
	if _music_duck_db == to:
		return
	var now := move_toward(_music_duck_db, to, absf(MUSIC_DUCK_DB) / secs * delta)
	if absf(now - to) < 0.01:
		now = to
	if snappedf(now, HUSH_STEP_DB) == snappedf(_music_duck_db, HUSH_STEP_DB) and now != to:
		_music_duck_db = now
		return
	_music_duck_db = now
	_set_bus("Nature")


## How far down the music holds the Nature bus now, in dB: for a sound of nature that goes through another bus.
static func nature_duck() -> float:
	return _music_duck_db


## A blow of `power` (0..1) dazes the player.
static func daze(power: float) -> void:
	_daze_most = DAZE_DB * clampf(power, 0.0, 1.0)
	_daze_time = 0.0
	step_daze(0.0)


static func step_daze(delta: float) -> void:
	if _daze_time == INF:
		return
	_daze_time += delta
	var k := 1.0 - smoothstep(DAZE_HOLD, DAZE_HOLD + DAZE_BACK, _daze_time)
	if k <= 0.0:
		_daze_time = INF
	var db := snappedf(_daze_most * k, HUSH_STEP_DB)
	if db != _daze_db:
		_daze_db = db
		_set_bus("Nature")
		_set_bus("Music")


static func _set_bus(bus: String) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0 or not _bus_db.has(bus):
		return
	var db: float = _bus_db[bus]
	if bus in HUSHED:
		db += _hush_db
	elif bus == "UI":
		db -= _hush_db
	if bus == "Nature":
		db += _music_duck_db
	if bus in ["Nature", "Music"]:
		db += _daze_db
	AudioServer.set_bus_volume_db(i, db)
