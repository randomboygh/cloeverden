extends "res://src/client/audio/sound_base.gd"
## The sound of the game on this device (its one-off sounds and the buttons' clicks are in
## its first part, sound_base.gd): the buses and their volumes from the settings,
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

const Mat := preload("res://src/shared/content/materials.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Gestures := preload("res://src/shared/game/people/gestures.gd")
const Nature := preload("res://src/client/audio/nature.gd")
const Steps := preload("res://src/client/audio/steps.gd")
const CaveEcho := preload("res://src/client/audio/cave_echo.gd")
const Voices := preload("res://src/client/audio/voices.gd")
const Music := preload("res://src/client/audio/music.gd")
const SoundMarks := preload("res://src/client/common/sound_marks.gd")

## How many sounds from places in the world play at once.
const VOICES := 10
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
## Files loaded a frame once the game can sound.
const LOADS_PER_FRAME := 3
## Seconds between two looks at the world round the player (the weather, the water,
## whether music is due); the animals are listened to a few a frame (Voices.SLICES).
const TICK := 0.25

## The parts: the world around, the player's body, the animals, the music, and the
## marks of where an important sound came from.
var nature: Nature
var steps: Steps
var voices: Voices
var music: Music
var marks: SoundMarks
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
## Sound -> the variant of it heard last (_any_of).
var _heard := {}


## Any of the `count` variants of sound `id`; of three and more never the one heard last, so steps do not stutter.
func _any_of(id: String, count: int) -> int:
	var last: int = _heard.get(id, -1)
	var variant := randi() % count
	if count > 2 and last >= 0 and last < count:
		variant = (last + 1 + randi() % (count - 1)) % count
	_heard[id] = variant
	return variant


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
	echo = CaveEcho.new(game)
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
func far(id: String, pos: Vector3, reach: float, bus := "Sounds") -> Dictionary:
	if _listener == null:
		return {}
	var ear := _listener.global_position
	var d := pos.distance_to(ear)
	if d <= HEAR_RANGE - 1.0:
		return play(id, pos, 1.0, 1.0, bus)
	if d >= reach:
		return {}
	# The voice's own fall-off at FAR_SPOT (inverse distance from FULL_RANGE) brought to its fall-off at
	# HEAR_RANGE, then faded by the square root of what is left of the reach.
	var fade := sqrt(clampf((reach - d) / maxf(reach - HEAR_RANGE, 1.0), 0.0, 1.0))
	return play(id, ear + (pos - ear) / d * FAR_SPOT, FAR_SPOT / HEAR_RANGE * fade, 1.0, bus)


## Gesture `name` (Gestures) begins at `pos`, with thing `held` in the hand in use: its `sound`, for one that has any.
func gesture(name: String, pos: Vector3, held := "") -> void:
	var id := Gestures.sound_of(name, held)
	if id != "":
		play(id, pos)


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
		Volumes.duck_nature(music.playing(), delta)
		t = _part("music", t)
		if game.ready_to_play:
			steps.update(delta)
			t = _part("steps", t)
			voices.update(delta)
			t = _part("animal voices", t)
		_tick += delta
		if _tick >= TICK:
			echo.update()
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
