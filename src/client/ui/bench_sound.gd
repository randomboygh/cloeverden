extends RefCounted
## The benchmark's sound case (Benchmark, the case «sound: loads, first plays, buzzes»): what
## the sound and the vibration ask of the device once, which the frames timed do not show. The
## Huawei's log (2026-12-11) had frames stopped 145 and 205 ms in the sound's code on arriving
## at a new place; on a PC the whole sound takes under 3 ms there. So each thing the sound does
## once is timed here on the device itself: every sound read from its import again (a sound is
## loaded on its first play, Sound.streams), every sound started for the first time on a voice
## of its own, unheard, and a few short weak buzzes (Android asks its system for the permission
## and the vibrator on the game's thread). A frame passes between any two, so the run does not
## stop for long. The report's line (`line`) is internal text, in English.

const Content := preload("res://src/shared/content/content.gd")
const Vibration := preload("res://src/client/common/vibration.gd")

## How many buzzes are timed, how long each (ms) and how strong (0..1).
const BUZZES := 3
const BUZZ_MS := 10
const BUZZ_STRENGTH := 0.05
## How loud the first plays are (dB): unheard.
const UNHEARD_DB := -80.0


## Times it all with `game` (the Main node) and returns the report's line.
static func line(game) -> String:
	var tree: SceneTree = game.get_tree()
	var sound = game.sound
	var loads := Spread.new()
	var plays := Spread.new()
	for id: String in sound.records:
		var t := Time.get_ticks_usec()
		for path in Content.sound_files(sound.records[id]):
			Content.sound(path, true)
		loads.add(id, Time.get_ticks_usec() - t)
		await tree.process_frame
	for id: String in sound.records:
		var list: Array = sound.streams(id)
		var p: AudioStreamPlayer3D = sound.new_voice()
		if list.is_empty() or p == null:
			continue
		p.volume_db = UNHEARD_DB
		p.stream = list[0]
		if game.player != null:
			p.global_position = game.player.position
		var t := Time.get_ticks_usec()
		p.play(randf() * maxf(p.stream.get_length() - 0.1, 0.0))
		plays.add(id, Time.get_ticks_usec() - t)
		await tree.process_frame
		p.stop()
		p.queue_free()
	var text := "Sounds read anew: %s; started for the first time: %s." % [loads.text(), plays.text()]
	if not Vibration.supported() or not Vibration.allows(game, Vibration.IMPORTANT):
		return text + " No buzz timed (none on this device, or the vibration is off)."
	var buzzes := Spread.new()
	for i in BUZZES:
		var t := Time.get_ticks_usec()
		Vibration.pulse(BUZZ_MS, BUZZ_STRENGTH)
		buzzes.add("", Time.get_ticks_usec() - t)
		await tree.create_timer(0.2).timeout
	return text + " A buzz asked for: %s." % buzzes.text()


## Times of a kind: how many, the average, the slowest and what it was.
class Spread:
	var n := 0
	var all := 0
	var most := 0
	var most_id := ""

	func add(id: String, us: int) -> void:
		n += 1
		all += us
		if us >= most:
			most = us
			most_id = id

	func text() -> String:
		if n == 0:
			return "none"
		var out := "%d, %.2f ms each, the slowest %.2f ms" % [n, all / 1000.0 / n, most / 1000.0]
		return out + (" (%s)" % most_id if most_id != "" else "")
