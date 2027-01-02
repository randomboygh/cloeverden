extends Node
## The first part of the game's sound (sound.gd): the mods' sound records and their files, a sound played once from the
## interface or from a place, and the clicks of the interface's buttons. The main menu's own scene (start.gd) has no
## more than this. `game` is the Main node or that scene.

const Journal := preload("res://src/shared/log/journal.gd")
const Content := preload("res://src/shared/content/content.gd")
const Volumes := preload("res://src/client/common/volumes.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const TouchButton := preload("res://src/client/input/touch/touch_button.gd")

## How many sounds from the interface play at once: a card put together (CardMaking) has as many ringing one over another.
const UI_VOICES := 5
## Seconds within which the same sound is not started again.
const MIN_GAP := 0.05
## How far a sound from the world is heard, in world units (the screen is about 40
## wide), and up to how far it is as loud as it is.
const HEAR_RANGE := 22.0
const FULL_RANGE := 3.0
## A level this low is silent: the loop is stopped.
const SILENT := 0.001
## A sound loaded when first asked for (not by the loads in turn, Sound._process) this long (ms)
## or longer is told in the journal: that stops the frame where it is played.
const SLOW_MS := 20
## The meta of a button that buzzes on its own (no click buzz, _on_button).
const OWN_BUZZ := &"own_buzz"

var game
## The page was tapped in this scene or one before it: the browser lets it sound from then on.
static var _tapped := false
## Whether the browser lets the page sound yet (always on elsewhere).
var unlocked := not OS.has_feature("web") or _tapped
## No sound can be heard (headless tests and tools): everything runs but nothing is
## started, so no playback is left in the AudioServer when they quit at once.
var mute := AudioServer.get_driver_name() == "Dummy"
## The sound records by id (Content `sounds`), the id of each bare name (see resolve), and
## the streams of those loaded.
var records := {}
var _by_name := {}
var _streams := {}
var _to_load: Array = []
## The loads in turn (_process) so far: how many, µs in all, the slowest µs and its id.
var _loads := [0, 0, 0, ""]
var _loading := false
var _ui_voices: Array[AudioStreamPlayer] = []
var _voices: Array[AudioStreamPlayer3D] = []
var _listener: AudioListener3D
## The cave the player stands in, whose echo the voices of the world have (CaveEcho, sound.gd build).
var echo = null
## When each sound was last started, by id, in seconds of the clock below.
var _started := {}
## Sound -> the variant of it heard last (_any_of).
var _heard := {}
var _time := 0.0


func _init(g) -> void:
	game = g
	name = "Sound"
	process_mode = Node.PROCESS_MODE_ALWAYS
	Volumes.make_buses()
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


## The first tap, click or key lets the browser sound.
func input(event: InputEvent) -> void:
	if unlocked:
		return
	if (event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey) \
			and event.is_pressed():
		unlocked = true
		_tapped = true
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
	if game != null and game.hud != null and game.perf != null:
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
		variant = _any_of(id, list.size())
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
	v.volume_db = db + (Volumes.nature_duck() if echo_bus(bus) != bus and bus == "Nature" else 0.0)
	v.pitch_scale = p_scale
	v.bus = echo_bus(bus)
	v.global_position = pos
	if not mute:
		v.play(from)
	return {"variant": variant, "pitch": p_scale, "from": from}


## Any of the `count` variants of sound `id`; of three and more never the one heard last, so steps do not stutter.
func _any_of(id: String, count: int) -> int:
	var last: int = _heard.get(id, -1)
	var variant := randi() % count
	if count > 2 and last >= 0 and last < count:
		variant = (last + 1 + randi() % (count - 1)) % count
	_heard[id] = variant
	return variant


## The bus a sound from a place meant for `bus` goes through: the cave's round the player, if they are in one.
func echo_bus(bus: String) -> String:
	return bus if echo == null or echo.bus == "" else echo.bus


## How many seconds sound `id` sounds as `play` just answered (`played`), 0 when it did not.
func lasts(id: String, played: Dictionary) -> float:
	return 0.0 if played.is_empty() else (streams(id)[played.variant].get_length() - played.from) / played.pitch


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


func _on_node_added(node: Node) -> void:
	# A button moved to another parent enters the tree again: connect it once. Only a button of this scene: Main is made
	# beside the main menu's own (rest.gd), each has its sound.
	if node is BaseButton and not node is TouchButton and get_parent().is_ancestor_of(node) \
			and not node.pressed.is_connected(_on_button):
		node.pressed.connect(_on_button.bind(node))


func _on_button(b: BaseButton) -> void:
	play("tab" if b.toggle_mode else "click")
	# A button that buzzes its own pattern (OWN_BUZZ, the gallery's «Вибрация» tab) gives no
	# click: a phone's new buzz cuts the one going on.
	if not b.has_meta(OWN_BUZZ):
		Vibration.play(game, "click")


func _process(delta: float) -> void:
	_time += delta
