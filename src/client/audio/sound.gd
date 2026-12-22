extends Node
## The sound of the game on this device: the buses and their volumes from the settings,
## the ear that hears the world, one-off sounds from a place in the world or from the
## interface, the loops that go on by themselves (wind, rain) and the ones that sound
## from a place (a fire, a river), each brought up and down to the level asked for.
## The sounds are the mods' (Content `sounds`, files under content/<mod>/sounds), named
## by id; what each part of the game sounds like is in Nature, Steps, Voices and Music
## and in the calls the controls make (work, pick up, craft). `game` is the Main node.
## A browser keeps a page silent until the first tap or key (its autoplay rule), so
## nothing starts before `unlocked`: the loops fade in after it, and one-off sounds
## asked for before it are dropped rather than heard late. The files load a few a frame
## once the game can sound, and a sound asked for before its turn loads at once.
## The phone is kept light: a few voices for the world (VOICES), the one that has
## played longest taken over when all are busy, and a sound asked for again within
## MIN_GAP is not doubled.

const Journal := preload("res://src/shared/log/journal.gd")
const Content := preload("res://src/shared/content/content.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Placed := preload("res://src/shared/game/placed.gd")
const Nature := preload("res://src/client/audio/nature.gd")
const Steps := preload("res://src/client/audio/steps.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const Voices := preload("res://src/client/audio/voices.gd")
const Music := preload("res://src/client/audio/music.gd")
const SoundMarks := preload("res://src/client/common/sound_marks.gd")
const TouchButton := preload("res://src/client/input/touch_button.gd")

## The buses under Master: music, and the sounds with nature and the interface under
## them, so the sound volume turns all of them down at once.
const BUSES := [["Music", "Master"], ["Sounds", "Master"], ["Nature", "Sounds"], ["UI", "Sounds"]]
## Volume steps of the settings, «выкл» to «100%».
const STEPS := 5
## How many sounds from places in the world play at once, and from the interface.
const VOICES := 10
const UI_VOICES := 3
## Seconds within which the same sound is not started again.
const MIN_GAP := 0.05
## How far a sound from the world is heard, in world units (the screen is about 40
## wide), and up to how far it is as loud as it is.
const HEAR_RANGE := 22.0
const FULL_RANGE := 3.0
## A sound heard beyond HEAR_RANGE (far, a bell) plays from this many units from the ear towards it.
const FAR_SPOT := 6.0
## The least change of a loop's volume written to its player while it fades, in dB.
const VOLUME_STEP_DB := 0.3
## How fast a loop goes to the level asked for: the share of the way gone in a second.
const FADE_RATE := 1.5
## The loops the weather makes, held down under a peal of thunder (duck) so it is heard
## over them; how fast they go down and come back up (share of the way a second).
const DUCKED := ["rain", "hail", "wind", "blizzard"]
const DUCK_DOWN := 25.0
const DUCK_UP := 1.2
## A level this low is silent: the loop is stopped.
const SILENT := 0.001
## Files loaded a frame once the game can sound.
const LOADS_PER_FRAME := 3
## Seconds between two looks at the world round the player (the weather, the water,
## whether music is due); the animals are listened to a few a frame (Voices.SLICES).
const TICK := 0.25

var game
## The parts: the world around, the player's body, the animals, the music, and the
## marks of where an important sound came from.
var nature: Nature
var steps: Steps
var voices: Voices
var music: Music
var marks: SoundMarks
## Whether the browser lets the page sound yet (always on elsewhere).
var unlocked := not OS.has_feature("web")
## No sound can be heard (headless tests and tools): everything runs but nothing is
## started, so no playback is left in the AudioServer when they quit at once.
var mute := AudioServer.get_driver_name() == "Dummy"
## A sound loaded when first asked for (not by the loads in turn, see _process) this long (ms)
## or longer is told in the journal: that stops the frame where it is played.
const SLOW_MS := 20
## The sound records by id (Content `sounds`), the id of each bare name (see resolve), and
## the streams of those loaded.
var records := {}
var _by_name := {}
var _streams := {}
var _to_load: Array = []
## The loads in turn (_process) so far: how many, µs in all, the slowest µs and its id.
var _loads := [0, 0, 0, ""]
var _loading := false
var _voices: Array[AudioStreamPlayer3D] = []
var _ui_voices: Array[AudioStreamPlayer] = []
var _listener: AudioListener3D
## When each sound was last started, by id, in seconds of the clock below.
var _started := {}
var _time := 0.0
## The loops heard everywhere: id -> {"player", "level" (now), "want" (asked for)};
## and the ones from a place: id -> the same with an AudioStreamPlayer3D.
var _loops := {}
var _spots := {}
## One-off sounds waiting for their moment (the strike of a swing, thunder after the
## flash): [time, id, pos, volume, pitch, bus].
var _later: Array = []
var _tick := 0.0
## How loud the DUCKED loops are let be now (1 untouched), how low they are asked to
## go and until when (_time).
var _duck := 1.0
var _duck_to := 1.0
var _duck_until := 0.0


func _init(g) -> void:
	game = g
	name = "Sound"
	process_mode = Node.PROCESS_MODE_ALWAYS
	make_buses()
	read_records()
	# The interface's voices are there from the start: the main menu's buttons click
	# before the world (and its 3D voices, see build) is made.
	for i in UI_VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "UI"
		add_child(p)
		_ui_voices.append(p)


## Takes the sound records of the mods loaded (again after a hot reload, ModReload): the
## streams are loaded anew when next asked for. The loops playing play on.
func read_records() -> void:
	records = {}
	_by_name = {}
	_streams = {}
	_to_load = []
	for rec: Dictionary in Content.records("sounds"):
		records[rec.id] = rec
		_by_name[rec.id.get_slice(":", 1)] = rec.id
		_to_load.append(rec.id)


func _ready() -> void:
	# Every button of the interface clicks (the touch controls do not).
	get_tree().node_added.connect(_on_node_added)
	Journal.info("sound", "sound: driver %s, %d Hz, %d sounds%s" % [AudioServer.get_driver_name(), AudioServer.get_mix_rate(),
		records.size(), ", muted" if mute else ""])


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


## The volume of each bus the settings ask for, in dB, and how much of the world is heard
## (hush): a death muffles the world's sounds and the music (DeathFx), while the
## interface, which is under Sounds, is lifted back by as much (its own sounds, a death's
## among them, stay as loud).
static var _bus_db := {}
static var _hush_db := 0.0
const HUSHED := ["Sounds", "Music"]


## Turns the world's sounds and the music down to `level` (linear, 1 as set), in steps of
## HUSH_STEP_DB so a browser is not told of every small change.
static func hush(level: float) -> void:
	var db := snappedf(linear_to_db(clampf(level, 0.01, 1.0)), HUSH_STEP_DB)
	if db == _hush_db:
		return
	_hush_db = db
	for bus: String in ["Sounds", "Music", "UI"]:
		_set_bus(bus)


const HUSH_STEP_DB := 1.0
## While a piece of music plays the Nature bus (birds, wind, water, weather) is held down
## by MUSIC_DUCK_DB so the music is heard; it goes down in MUSIC_DUCK_IN seconds and
## comes back in MUSIC_DUCK_OUT.
const MUSIC_DUCK_DB := -10.0
const MUSIC_DUCK_IN := 1.5
const MUSIC_DUCK_OUT := 3.0
static var _music_duck_db := 0.0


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
	AudioServer.set_bus_volume_db(i, db)


## Eases the Nature bus down while music plays and back up after it (dB steps of
## HUSH_STEP_DB so the browser is not told of every small change).
func _duck_nature(delta: float) -> void:
	var to := MUSIC_DUCK_DB if music.playing() else 0.0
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


## Puts the ear and the voices into the 3D scene inside the view's SubViewport, the
## marks into the interface, and listens to what the game does.
func build(world_root: Node3D) -> void:
	game.view.listen_3d()
	_listener = AudioListener3D.new()
	world_root.add_child(_listener)
	_listener.make_current()
	for i in VOICES:
		_voices.append(_player_3d(world_root))
	nature = Nature.new(game)
	steps = Steps.new(game)
	voices = Voices.new(game)
	music = Music.new(game)
	marks = SoundMarks.new(game)
	game.hud.add_child(marks)
	# Under the rest of the interface, over the body's feedback.
	game.hud.move_child(marks, 1)
	game.actions.taken.connect(_on_taken)
	game.workshop.made.connect(_on_made)
	game.placed.lit_changed.connect(_on_lit)
	game.placed.opened.connect(_on_opened)
	for w: Control in [game.hud.bag, game.hud.map_view]:
		w.visibility_changed.connect(_on_window.bind(w))


func _player_3d(parent: Node) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "Sounds"
	p.unit_size = FULL_RANGE
	p.max_distance = HEAR_RANGE
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	parent.add_child(p)
	return p


## The first tap, click or key lets the browser sound.
func input(event: InputEvent) -> void:
	if unlocked:
		return
	if (event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey) \
			and event.is_pressed():
		unlocked = true
		Journal.info("sound", "sound: on after the first tap")


## The record id of sound `name`: a full id (`sounds:click`) as it is, a bare name (`chop`,
## what the code asks for) the sound of that name in the last mod that gives one, "" when
## no loaded mod has it (then nothing sounds).
func resolve(name: String) -> String:
	if records.has(name):
		return name
	return _by_name.get(name, "")


## The streams of sound `id` (loaded now if they were not yet), [] for an unknown one.
func streams(id: String) -> Array:
	id = resolve(id)
	if _streams.has(id):
		return _streams[id]
	if not records.has(id):
		return []
	var rec: Dictionary = records[id]
	var out := []
	if game != null and game.hud != null:
		game.perf.mark("sound")
	var t := Time.get_ticks_usec()
	var by_turn := _loading
	for path in Content.sound_files(rec):
		var s: AudioStream = Content.sound(path)
		if s == null:
			continue
		if rec.loop and s is AudioStreamWAV:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * s.mix_rate)
		out.append(s)
	_streams[id] = out
	var ms := (Time.get_ticks_usec() - t) / 1000
	if ms >= SLOW_MS and not by_turn:
		Journal.info("perf", "sound %s loaded when first played: %d ms" % [id, ms])
	return out


## Adds a load in turn (_process) of sound `id`, `us` long, to what is told once all are loaded:
## how many, in how long, the slowest.
func _note_load(id: String, us: int) -> void:
	_loads[0] += 1
	_loads[1] += us
	if us > _loads[2]:
		_loads[2] = us
		_loads[3] = id
	if _to_load.is_empty():
		Journal.info("perf", "sounds loaded: %d in %d ms, the slowest %s %d ms" % [_loads[0], _loads[1] / 1000,
			_loads[3], _loads[2] / 1000])
		_loads = [0, 0, 0, ""]


## Whether the ear can hear world point `pos` at all.
func in_range(pos: Vector3) -> bool:
	return _listener != null and pos.distance_to(_listener.global_position) <= HEAR_RANGE


## Plays sound `id` once from `pos` in the world (with the ear's distance and side),
## or from the interface when `pos` is INF; `volume` is linear on top of the sound's
## own, `pitch` the speed (a little random on top, so a sound repeated does not sound
## the same), `bus` where it goes (Sounds, the interface's UI for a sound from no
## place; or Nature for the birds and the weather). Returns which variant played and
## how fast, {"variant": i, "pitch": p, "from": s} (the thunder's vibration follows it), or
## {}. `variant` picks one (-1 any), `from` the second of it to start at.
func play(id: String, pos := Vector3.INF, volume := 1.0, pitch := 1.0, bus := "Sounds", variant := -1,
		from := 0.0) -> Dictionary:
	id = resolve(id)
	if id == "" or not unlocked or volume <= SILENT or _time - float(_started.get(id, -1.0)) < MIN_GAP:
		return {}
	# Out of the tree while the scene is being left (a handler of the same signal before this
	# one restarted it), no voice can play nor be placed.
	if pos != Vector3.INF and (not is_inside_tree() or not in_range(pos)):
		return {}
	var list := streams(id)
	if list.is_empty():
		return {}
	_started[id] = _time
	if variant < 0 or variant >= list.size():
		variant = randi() % list.size()
	var stream: AudioStream = list[variant]
	var db := linear_to_db(volume * records[id].volume)
	var p_scale := pitch * randf_range(0.94, 1.06)
	if pos == Vector3.INF:
		var u: AudioStreamPlayer = free_voice(_ui_voices)
		u.bus = "UI" if bus == "Sounds" else bus
		u.stream = stream
		u.volume_db = db
		u.pitch_scale = p_scale
		if not mute and u.is_inside_tree():
			u.play(from)
		return {"variant": variant, "pitch": p_scale, "from": from}
	if _voices.is_empty():
		return {}
	var v: AudioStreamPlayer3D = free_voice(_voices)
	v.stream = stream
	v.volume_db = db
	v.pitch_scale = p_scale
	v.bus = bus
	v.global_position = pos
	if not mute:
		v.play(from)
	return {"variant": variant, "pitch": p_scale, "from": from}


## Stops every voice of the world playing sound `id` now (a blow held on let go: its rising tone, WeaponAim).
func stop(id: String) -> void:
	id = resolve(id)
	if id == "":
		return
	var list := streams(id)
	for v: AudioStreamPlayer3D in _voices:
		if v.playing and v.stream in list:
			v.stop()


## Plays sound `id` from `pos` (world units) heard as far as `reach` units (a bell): within HEAR_RANGE
## as play does; farther, from FAR_SPOT units from the ear towards it (so its side is heard), as loud as at
## HEAR_RANGE fading to nothing at `reach`.
func far(id: String, pos: Vector3, reach: float) -> Dictionary:
	if _listener == null:
		return {}
	var ear := _listener.global_position
	var d := pos.distance_to(ear)
	if d <= HEAR_RANGE - 1.0:
		return play(id, pos)
	if d >= reach:
		return {}
	# The voice's own fall-off at FAR_SPOT (inverse distance from FULL_RANGE) brought to its fall-off at
	# HEAR_RANGE, then faded by the square root of what is left of the reach.
	var fade := sqrt(clampf((reach - d) / maxf(reach - HEAR_RANGE, 1.0), 0.0, 1.0))
	return play(id, ear + (pos - ear) / d * FAR_SPOT, FAR_SPOT / HEAR_RANGE * fade)


## Plays sound `id` (see play) `delay` seconds from now; `then` is called with what
## play returned, if it played.
func play_later(delay: float, id: String, pos := Vector3.INF, volume := 1.0, pitch := 1.0, bus := "Sounds",
		then := Callable()) -> void:
	id = resolve(id)
	if id == "" or not unlocked:
		return
	if delay <= 0.0:
		_then(play(id, pos, volume, pitch, bus), then)
	else:
		_later.append([_time + delay, id, pos, volume, pitch, bus, then])


static func _then(played: Dictionary, then: Callable) -> void:
	if not played.is_empty() and then.is_valid():
		then.call(played)


## A voice of `pool` that is not playing, or the one that has played longest.
static func free_voice(pool: Array) -> Variant:
	var best: Variant = pool[0]
	var best_t := -1.0
	for p in pool:
		if not p.playing:
			return p
		var t: float = p.get_playback_position()
		if t > best_t:
			best_t = t
			best = p
	return best


## Asks loop `id` (a sound with `loop`) to go to `level` (linear, 0 silent) on bus
## `bus`, heard the same everywhere; it fades there (see FADE_RATE).
func loop(id: String, level: float, bus := "Nature") -> void:
	id = resolve(id)
	if id == "":
		return
	if not _loops.has(id):
		if level <= SILENT or streams(id).is_empty():
			return
		var p := AudioStreamPlayer.new()
		p.bus = bus
		p.stream = streams(id)[0]
		add_child(p)
		_loops[id] = {"player": p, "level": 0.0, "want": 0.0, "gain": records[id].volume,
			"ducks": id in DUCKED, "duck": 1.0}
	_loops[id].want = level


## Holds the weather's loops (DUCKED) down to `depth` (0..1) for `seconds`, as a peal
## of thunder drowns out the rain; a deeper or longer ask wins over a running one.
func duck(depth: float, seconds: float) -> void:
	if _time >= _duck_until:
		_duck_to = depth
	else:
		_duck_to = minf(_duck_to, depth)
	_duck_until = maxf(_duck_until, _time + seconds)


## The game's own piece playing lets go (Music.let_go): the player listens to a melody of the main menu's editor
## over a running world (MusicDesk). Nothing when none plays or no world is loaded.
func still_music() -> void:
	if music != null:
		music.let_go()


## Asks loop `id` to sound from world point `pos` at `level` (see loop); the place may
## move each time it is asked.
func spot(id: String, pos: Vector3, level: float, bus := "Nature") -> void:
	id = resolve(id)
	if id == "":
		return
	if not _spots.has(id):
		if level <= SILENT or streams(id).is_empty() or _listener == null:
			return
		var p := _player_3d(_listener.get_parent())
		p.bus = bus
		p.stream = streams(id)[0]
		_spots[id] = {"player": p, "level": 0.0, "want": 0.0, "gain": records[id].volume}
	_spots[id].want = level
	if pos.is_finite():
		_spots[id].player.global_position = pos


## The sound of the hands' work `done` (a result of a WorldActions rule, see
## Controls._did) played as `kind` (one of player.yaml `works`), at the moment of its
## strike, `strike` of the way through the swing: a block set down thuds, a blade
## through grass or leaves mows, the material struck sounds its `hit`, a swing that
## strikes nothing whooshes.
func work(done: Dictionary, kind: String, strike: float) -> void:
	var at: Vector3 = done.at if done.at.is_finite() else game.player.position
	var stuff: int = done.get("stuff", -1)
	var id := ""
	if done.has("placed"):
		id = "place"
	elif done.get("hit", false):
		id = "knock"
	elif kind == "reach" and stuff < 0:
		return
	elif kind in ["mow", "slash"] and stuff in [Mat.GRASS, Mat.LEAVES]:
		id = "mow"
	elif stuff >= 0 and stuff < Mat.COUNT:
		id = Mat.RECORDS[stuff].hit
	if id == "":
		id = "swish"
	play_later(done.time * strike, id, at)


## Everything is stopped when the game goes, so no sound is left playing in the
## AudioServer past its stream.
func _exit_tree() -> void:
	for p in find_children("*", "AudioStreamPlayer", true, false) + _voices:
		p.stop()
	for l: Dictionary in _spots.values():
		l.player.stop()


func _on_taken(_id: String, from: Vector3, _by: Object = null) -> void:
	play("pickup", from)


func _on_made(_recipe: Dictionary) -> void:
	play("craft")


func _on_lit(e: Dictionary) -> void:
	if e.lit:
		play("ignite", Placed.center(e))


func _on_opened(e: Dictionary) -> void:
	play("knock", Placed.center(e))


func _on_window(w: Control) -> void:
	play("open" if w.visible else "close")


func _on_node_added(node: Node) -> void:
	# A button moved to another parent enters the tree again: connect it once.
	if node is BaseButton and not node is TouchButton and not node.pressed.is_connected(_on_button):
		node.pressed.connect(_on_button.bind(node))


func _on_button(b: BaseButton) -> void:
	play("tab" if b.toggle_mode else "click")
	# A button that buzzes its own pattern (OWN_BUZZ, the gallery's «Вибрация» tab) gives no
	# click: a phone's new buzz cuts the one going on.
	if not b.has_meta(OWN_BUZZ):
		Vibration.play(game, "click")


## The meta of a button that buzzes on its own (no click buzz, _on_button).
const OWN_BUZZ := &"own_buzz"


## The ear's place and turn last given to the listener (_process).
var _ear := Transform3D()


func _process(delta: float) -> void:
	var t := Time.get_ticks_usec()
	_time += delta
	if unlocked and not _to_load.is_empty():
		for i in mini(LOADS_PER_FRAME, _to_load.size()):
			var id: String = _to_load.pop_back()
			var at := Time.get_ticks_usec()
			_loading = true
			streams(id)
			_loading = false
			_note_load(id, Time.get_ticks_usec() - at)
		t = _part("sound loads", t)
	if _listener != null and game.player != null:
		# The ear stands at the player and turns with the camera, so a sound on the
		# right of the screen comes from the right.
		# Set only when it moved or turned: each set tells the audio server and the tree.
		var ear := Transform3D(game.view.camera_basis(), game.player.position)
		if ear != _ear:
			_ear = ear
			_listener.global_transform = ear
	if game.instruments != null:
		game.instruments.time_server()
	if unlocked and game.player != null and game.world != null:
		music.update(delta)
		if game.instruments != null:
			game.instruments.update(delta)
		_duck_nature(delta)
		t = _part("music", t)
		if game.ready_to_play:
			steps.update(delta)
			t = _part("steps", t)
			voices.update(delta)
			t = _part("animal voices", t)
		_tick += delta
		if _tick >= TICK:
			nature.update(_tick)
			t = _part("nature sounds", t)
			music.think(_tick)
			t = _part("music", t)
			_tick = 0.0
	var i := 0
	while i < _later.size():
		var l: Array = _later[i]
		if l[0] <= _time:
			_later.remove_at(i)
			_then(play(l[1], l[2], l[3], l[4], l[5]), l[6])
		else:
			i += 1
	var duck_to := _duck_to if _time < _duck_until else 1.0
	_duck = lerpf(_duck, duck_to, 1.0 - exp(-(DUCK_DOWN if duck_to < _duck else DUCK_UP) * delta))
	if absf(_duck - duck_to) < 0.005:
		_duck = duck_to
	var k := 1.0 - exp(-FADE_RATE * delta)
	for id in _loops:
		_fade(_loops[id], k)
	for id in _spots:
		_fade(_spots[id], k)
	_part("sound", t)


## Counts the time since `since` (Time usec) to part `what` of the game's code (PerfPanel:
## a freeze names its biggest parts, the benchmark the code by part; the Huawei's «sound 205
## ms» on arriving at a new place, 2026-12-11, was all of the sound in one); the time now.
func _part(what: String, since: int) -> int:
	var now := Time.get_ticks_usec()
	if game.hud != null and game.hud.perf != null:
		game.perf.note(what, since)
	return now


## Takes loop `l` (see _loops) a step `k` of the way to its level.
func _fade(l: Dictionary, k: float) -> void:
	var p: Node = l.player
	var want: float = l.want if unlocked else 0.0
	var duck: float = _duck if l.get("ducks", false) else 1.0
	if l.level == want and l.get("duck", 1.0) == duck and (p.playing or mute if want > SILENT else not p.playing):
		return
	l.duck = duck
	l.level = lerpf(l.level, want, k)
	if absf(l.level - want) < SILENT:
		l.level = want
	if l.level <= SILENT:
		if p.playing:
			p.stop()
		return
	# Written only when it changes audibly: in the browser each write sends the voice's
	# volumes to the page, a string and arrays for its garbage collector.
	var db := linear_to_db(l.level * l.gain * duck)
	if absf(p.volume_db - db) > VOLUME_STEP_DB or l.level == want and (duck == 1.0 or duck == _duck_to):
		p.volume_db = db
	if not p.playing and not mute:
		# A loop starts somewhere in the middle, so two of the same do not beat together.
		p.play(randf() * maxf(p.stream.get_length() - 0.1, 0.0))


# --- What the other modules ask of the sound's parts (UI-4) -------------------------------

## A thunder's sound (Nature.thunder).
func thunder(strength: float, struck := false) -> void:
	nature.thunder(strength, struck)


## How far the nearest fire is, world units (Nature.fire_d).
func fire_distance() -> float:
	return nature.fire_d


## Where the nearest fire burns (Nature.fire_at), INF for none.
func fire_position() -> Vector3:
	return nature.fire_at


## A sound's mark on the screen at `pos` (SoundMarks.show_at).
func mark_at(pos: Vector3) -> void:
	marks.show_at(pos)
