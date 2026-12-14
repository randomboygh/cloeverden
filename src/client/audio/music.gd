extends RefCounted
## Quiet music, now and then (decision 89): pieces composed anew each time
## (music_score.gd) from the themes of the mods (content/music/data/music.yaml, kind
## `music`, a theme a moment, by its bare id: the last loaded mod's wins) and played
## with their notes (note_pluck, note_bell, note_flute, note_kalimba, note_choir, pad,
## drone: a C each, played at other pitches).
##
## Moments call a piece of their own: an evening by a fire, a clear night under the
## stars, the first snow of a winter, the sky clearing after a storm, a cave, coming home
## after a long time away, the first morning of a season, a summit, a boat, falling
## asleep; and dawn, a new kind of land and the main menu. Each moment comes again only
## after its own rest (COOLDOWNS); between any two pieces lies at least QUIET. Music by
## itself, with no moment, comes only after a long gap, as long as the setting «Как
## часто» asks. A piece of a moment that ends (the player walks from the fire, out of
## the cave) or a blow to the player lets the piece go: no new notes, the held tone
## glides out. The notes are scheduled ahead and started on the frame they fall in,
## which a slow piece forgives. `game` is the Main node; Sound runs it each frame.

const Clock := preload("res://src/shared/game/clock.gd")
const Content := preload("res://src/shared/content/content.gd")
const Score := preload("res://src/client/audio/music_score.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## Minutes of silence at least between two pieces of music by itself, by the setting
## (rarely, sometimes, often), and the chance a minute of such a piece after that.
const GAPS := [12.0, 6.0, 3.0]
const BY_ITSELF := 0.08
## Seconds of silence at least between any two pieces.
const QUIET := 90.0
## Minutes before a moment's piece may come again (the first snow and a season once
## each, by their own rules).
const COOLDOWNS := {
	"fire": 10.0, "stars": 20.0, "after_storm": 20.0, "cave": 20.0, "home": 15.0,
	"summit": 20.0, "boat": 15.0, "sleep": 10.0, "dawn": 0.0, "place": 0.0,
}
## The seasons' themes, by Clock's season.
const SEASONS := ["spring", "summer", "autumn", "winter"]
## Note voices.
const VOICES := 8
## A lit fire this near (world units) at night, for this many seconds, is an evening by
## the fire; walking twice as far lets its piece go.
const FIRE_NEAR := 5.0
const FIRE_TIME := 8.0
## Seconds standing still under a clear night sky, on a summit; afloat in a boat.
const STARS_TIME := 60.0
const SUMMIT_TIME := 20.0
const BOAT_TIME := 30.0
## Seconds away from one's own land before coming back is coming home.
const AWAY_TIME := 600.0
## Seconds of a calm sky after a storm before its piece.
const CALM_TIME := 20.0
## A summit: at least this many cells over the sea, and the land round it at RING cells
## lower by DROP.
const SUMMIT_OVER_SEA := 8
const RING := 10
const DROP := 4
## Seconds a piece swells in, and a let-go piece's notes ring out.
const FADE_IN := 5.0
const LET_GO := 3.0

var game
var rng := RandomNumberGenerator.new()
## Seconds of play since the last piece ended (it starts as if a gap had passed, less a
## minute, so the first dawn or new land is heard).
var _since := 0.0
## The notes waiting: [time, voice id, semitones over the file's C, volume], in order.
var _notes: Array = []
var _time := 0.0
var _voices: Array[AudioStreamPlayer] = []
var _pad: AudioStreamPlayer
var _pad_level := 0.0
var _pad_want := 0.0
var _pad_target := 0.35
var _pad_rate := 0.15
## The held tone's note of the piece playing (pad, drone).
var _held := "pad"
var _end := -1.0
## The theme playing ("" none) and when each moment was last heard (_time).
var mood := ""
var _heard := {}
var _themes := {}
var _last_time_of_day := -1.0
var _biomes := {}
var _menu_heard := false
## What is watched for the moments: seconds by a fire, standing still, afloat, away
## from home, of a calm after a storm; where the player stood; the last health.
var _by_fire := 0.0
var _still := 0.0
var _still_at := Vector3.INF
var _afloat := 0.0
var _away := 0.0
var _home_known := false
var _storm := false
var _calm := 0.0
var _snow_done := true
var _season := -1
var _asleep := false
var _health := -1.0


func _init(g) -> void:
	game = g
	rng.randomize()
	_since = (GAPS[0] - 1.0) * 60.0
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		g.sound.add_child(p)
		_voices.append(p)
	_pad = AudioStreamPlayer.new()
	_pad.bus = "Music"
	g.sound.add_child(_pad)
	for rec: Dictionary in Content.records("music"):
		_themes[_bare(rec.id)] = rec


## The themes by their bare ids.
func themes() -> Dictionary:
	return _themes


## Whether a piece is playing.
func playing() -> bool:
	return _end >= 0.0


## Starts the notes due and fades the held tone; every frame.
func update(delta: float) -> void:
	_time += delta
	_play_due()
	_fade_pad(delta)
	if playing() and _time >= _end:
		_end = -1.0
		_since = 0.0
		mood = ""


## Looks whether a piece is due or its moment is over, `delta` seconds since the last look.
func think(delta: float) -> void:
	# The game's music keeps quiet while players' music is heard (decision 210).
	if game.instruments != null and game.instruments.playing():
		if playing():
			let_go()
		return
	var hurt := _hurt()
	var occasion := _occasion(delta)
	if playing():
		if hurt or not _lasts(mood):
			let_go()
		return
	_since += delta
	if occasion == "fire":
		# The same piece for everyone by this fire tonight.
		var at: Vector3 = game.sound.fire_position()
		start(occasion, hash([floori(at.x), floori(at.z), game.clock.day]) | 1)
	elif occasion != "":
		start(occasion)


## Starts a piece of theme `id` now; `seed` (0 none) makes the same piece every time.
func start(id: String, seed := 0) -> void:
	if not _themes.has(id):
		return
	var r := rng
	if seed != 0:
		r = RandomNumberGenerator.new()
		r.seed = seed
	var t: Dictionary = Score.full(_themes[id])
	var piece := Score.compose(t, r, _time)
	_notes = piece.notes
	# The piece swells in.
	for n: Array in _notes:
		n[3] *= clampf((n[0] - _time) / FADE_IN, 0.3, 1.0)
	_end = piece.end
	mood = id
	_heard[id] = _time
	_held = t.hold
	_pad_target = t.hold_level
	_pad_rate = 0.15
	_pad_want = 0.0


## Lets the piece go: no new notes, the held tone glides out, what rings rings out.
func let_go() -> void:
	if not playing():
		return
	_notes.clear()
	_pad_want = 0.0
	_pad_target = 0.0
	_pad_rate = 0.5
	_end = minf(_end, _time + LET_GO)


## Starts the notes whose time has come.
func _play_due() -> void:
	while not _notes.is_empty() and _notes[0][0] <= _time:
		var n: Array = _notes.pop_front()
		var pitch := pow(2.0, float(n[2]) / 12.0)
		var name: String = n[1]
		if name.begins_with(Score.HELD):
			_set_pad(name.substr(Score.HELD.length()), pitch)
			continue
		var list: Array = game.sound.streams(name)
		if list.is_empty():
			continue
		var p: AudioStreamPlayer = game.sound.free_voice(_voices)
		p.stream = list[0]
		p.pitch_scale = pitch
		p.volume_db = linear_to_db(n[3])
		if not game.sound.mute:
			p.play()


## Holds the held tone `name` at `pitch`; a new chord glides in under a short dip.
func _set_pad(name: String, pitch: float) -> void:
	var list: Array = game.sound.streams(name)
	if list.is_empty():
		return
	if _pad.stream != list[0]:
		_pad.stop()
		_pad.stream = list[0]
	if not _pad.playing and not game.sound.mute:
		_pad.volume_db = linear_to_db(0.001)
		_pad.play()
	_pad.pitch_scale = pitch
	_pad_level *= 0.6
	_pad_want = _pad_target


func _fade_pad(delta: float) -> void:
	if not playing() or _time > _end - 4.0:
		_pad_want = 0.0
	_pad_level = move_toward(_pad_level, _pad_want, delta * _pad_rate)
	if _pad.playing:
		if _pad_level <= 0.001 and _pad_want == 0.0:
			_pad.stop()
		else:
			_pad.volume_db = linear_to_db(maxf(_pad_level, 0.001))


## The theme of a piece due now, or "": watches the moments every look, and gives the
## first due of them (the main menu's apart).
func _occasion(delta: float) -> String:
	var clock = game.clock
	var menu = game.menu
	if menu != null and menu.is_open:
		if not _menu_heard and not playing():
			_menu_heard = true
			return "day" if clock.daylight() > 0.4 else "night"
		return ""
	var p: Vector3 = game.player.position
	var daylight: float = clock.daylight()
	# Standing still: within a step of where the player stood.
	if _still_at.is_finite() and p.distance_to(_still_at) < 0.5:
		_still += delta
	else:
		_still = 0.0
		_still_at = p
	var sun: float = clock.sun_time()
	var dawn: bool = _last_time_of_day >= 0.0 and _last_time_of_day < 0.24 and sun >= 0.24
	_last_time_of_day = sun
	var biome: int = clock.biome
	var new_place := biome >= 0 and not _biomes.has(biome)
	if biome >= 0:
		_biomes[biome] = true
	var fire := _fire_near(FIRE_NEAR)
	_by_fire = _by_fire + delta if fire and daylight < 0.3 else 0.0
	_afloat = _afloat + delta if game.player.riding != "" else 0.0
	var home := _at_home()
	var came_home: bool = home and _away >= AWAY_TIME
	_away = 0.0 if home else _away + delta
	# A storm, then the sky clearing.
	if clock.rain > 0.6 or clock.hail > 0.2 or clock.storm_wind > 1.2:
		_storm = true
		_calm = 0.0
	elif _storm and clock.rain < 0.05 and clock.hail <= 0.0 and clock.storm_wind < 0.8:
		_calm += delta
	var after_storm := _storm and _calm >= CALM_TIME
	if after_storm:
		_storm = false
	# The first snow of a winter: a winter the game started in has had it.
	var winter: bool = clock.season == Clock.WINTER
	if not winter:
		_snow_done = false
	var first_snow: bool = winter and not _snow_done and clock.snowing > 0.3
	if first_snow:
		_snow_done = true
	if _season < 0:
		_season = clock.season
		_snow_done = winter
	var new_season: bool = dawn and clock.season != _season
	if dawn:
		_season = clock.season
	var fell_asleep: bool = game.player.asleep and not _asleep
	_asleep = game.player.asleep
	if playing() or _since < QUIET:
		return ""
	if fell_asleep and _rested("sleep"):
		return "sleep"
	if _by_fire >= FIRE_TIME and _rested("fire"):
		return "fire"
	if _in_cave() and _rested("cave"):
		return "cave"
	if _afloat >= BOAT_TIME and _rested("boat"):
		return "boat"
	if _still >= SUMMIT_TIME and daylight > 0.3 and not game.chunks.indoor and _rested("summit") and _summit():
		return "summit"
	if came_home and _rested("home"):
		return "home"
	if after_storm and _rested("after_storm"):
		return "after_storm"
	if first_snow:
		return "first_snow"
	if new_season:
		return SEASONS[clampi(clock.season, 0, SEASONS.size() - 1)]
	if dawn and _since >= _gap():
		return "dawn"
	# The land the game starts in is not new.
	if new_place and _biomes.size() > 1 and _since >= _gap():
		return "place"
	if _still >= STARS_TIME and daylight < 0.15 and _clear_sky() and not game.chunks.indoor and not fire and _rested("stars"):
		return "stars"
	if _since >= _gap() and rng.randf() < BY_ITSELF * delta / 60.0:
		return "day" if daylight > 0.4 else "night"
	return ""


## Whether the moment of the piece `id` playing still lasts.
func _lasts(id: String) -> bool:
	match id:
		"fire":
			return _fire_near(FIRE_NEAR * 2.0)
		"cave":
			return _in_cave()
		"boat":
			return game.player.riding != ""
		"sleep":
			return game.player.asleep
		"summit":
			var p: Vector3 = game.player.position
			return _still_at.is_finite() and p.distance_to(_still_at) < 6.0
	return true


## Whether a moment's piece rested long enough since it was last heard.
func _rested(id: String) -> bool:
	return not _heard.has(id) or _time - _heard[id] >= COOLDOWNS.get(id, 0.0) * 60.0


## The gap of silence before music by itself, seconds.
func _gap() -> float:
	return GAPS[clampi(game.settings.value("music_often"), 0, GAPS.size() - 1)] * 60.0


## The player was hurt since the last look (watched at every look, playing or not).
func _hurt() -> bool:
	if game.character == null:
		return false
	var vitals = game.character.vitals
	var h: float = vitals.health
	var hurt := _health >= 0.0 and h < _health - 0.01
	_health = h
	return hurt


## A lit fire within `near` world units: Nature found it on the same tick, just before.
func _fire_near(near: float) -> bool:
	return game.sound.fire_distance() <= near


## The sky is clear: no rain, snow or fog, few clouds.
func _clear_sky() -> bool:
	var c = game.clock
	return c.clouds < 0.5 and c.rain < 0.1 and c.snowing < 0.1 and c.fog < 0.3


## The player stands on their own or their team's land.
func _at_home() -> bool:
	var land = game.land
	if land == null:
		return false
	var claim: Dictionary = land.here()
	return not claim.is_empty() and land.own(claim)


## The player is in a cave: the first roof over their head is natural ground.
func _in_cave() -> bool:
	if not game.chunks.indoor:
		return false
	var world = game.world
	var p: Vector3 = game.player.position
	var x := floori(p.x / WorldData.CELL)
	var z := floori(p.z / WorldData.CELL)
	for y in range(game.player.level() + 2, world.size_y):
		if Mat.is_roof(world.get_cell(x, y, z)):
			return world.is_natural(x, y, z)
	return false


## The player stands on a summit: high over the sea, the land round them well below.
func _summit() -> bool:
	var world = game.world
	var level: int = game.player.level()
	if level < world.sea_level + SUMMIT_OVER_SEA:
		return false
	var p: Vector3 = game.player.position
	var x := floori(p.x / WorldData.CELL)
	var z := floori(p.z / WorldData.CELL)
	for i in 8:
		var a := TAU * i / 8.0
		var top: int = world.surface_y(x + roundi(cos(a) * RING), z + roundi(sin(a) * RING))
		if top > level - DROP:
			return false
	return true


## An id without its mod: "music:fire" is "fire".
static func _bare(id: String) -> String:
	var i := id.find(":")
	return id if i < 0 else id.substr(i + 1)
