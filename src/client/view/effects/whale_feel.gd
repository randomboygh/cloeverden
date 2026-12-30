extends RefCounted
## A whale felt in the phone (Vibration), as the thunder is: its song a low quiet tremble that swells and sinks with the voice heard, a
## sperm whale's clicks as many faint knocks, its blow a soft breath, a leap a push out of the water and the heavy fall that rolls away.
## The farther it is the fainter, and past its reach nothing. The setting «Vibration» rules it: the song and the leap from «usual» on,
## the breaths and the clicks only at «all».

const Vibration := preload("res://src/client/common/vibration.gd")

## How loud each variant of the song is, a number for each STEP ms of it (measured off content/animals/whale/sounds/whale_song_*.wav).
const SONGS := [
	[0.5, 0.7, 0.8, 0.7, 0.9, 0.8, 0.7, 0.6, 0.5, 0.5, 0.5, 0.3, 0.3, 0.6, 1.0, 0.6, 0.6, 0.4, 0.3, 0.2],
	[0.5, 0.4, 0.4, 0.5, 0.6, 0.8, 0.5, 0.5, 0.4, 0.4, 0.4, 0.4, 0.7, 1.0, 0.8, 1.0, 0.7, 0.6, 0.4, 0.3, 0.2, 0.2],
	[0.4, 0.7, 0.9, 1.0, 0.8, 0.6, 0.4, 0.4, 0.3, 0.2, 0.4, 0.7, 0.7, 0.8, 0.9, 0.9, 0.7, 0.6, 0.6, 0.6, 0.4, 0.3, 0.2],
]
const STEP := 200
## The song's pulse in each STEP: its length (ms) and strength, at the voice's lowest and its loudest. A browser has no strength, so
## there the pulses are short ones instead.
const HUM_MS := Vector2(60.0, 130.0)
const HUM_MS_WEB := Vector2(10.0, 32.0)
const HUM_STRONG := Vector2(0.08, 0.3)
## Below this share of its loudest the voice is not felt.
const HUSH := 0.25
## The clicks: ms from one to the next as the row begins and as it ends, how many, and how strong.
const CLICKS_APART := Vector2(125.0, 98.0)
const CLICKS := 23
const CLICK_MS := 8
const CLICK_STRONG := 0.16
## How far each is felt (world units).
const REACH := {"whale_song": 60.0, "whale_clicks": 45.0, "whale_blow": 34.0, "whale_rise": 55.0, "whale_splash": 70.0}
## Milliseconds a voice is felt alone: a calf's beside its mother's does not cut it off.
const ALONE := 5000

static var _voice_at := -100000


## Sound `id` of a whale has just been heard from `d` away, as `played` tells (Sound.play; empty: it was not).
static func heard(game, id: String, played: Dictionary, d: float) -> void:
	var near := near_of(id, d)
	if played.is_empty() or near <= 0.0:
		return
	if not id in ["whale_song", "whale_clicks"]:
		Vibration.play(game, id, 0.0, near)
		return
	var now := Time.get_ticks_msec()
	if not Vibration.allows(game, Vibration.PATTERNS[id][2]) or now - _voice_at < ALONE:
		return
	_voice_at = now
	var v: int = played.get("variant", -1)
	if id == "whale_song" and (v < 0 or game.sound.streams(id).size() != SONGS.size()):
		# A mod's song: its shape is not known.
		Vibration.play(game, id, 0.0, near)
		return
	var pitch: float = played.get("pitch", 1.0)
	var steps := song_steps(v, pitch, near, OS.has_feature("web")) if id == "whale_song" else click_steps(pitch, near)
	Vibration.pulses(game, steps[0], steps[1])


## How strongly sound `id` from `d` away is felt, 0..1.
static func near_of(id: String, d: float) -> float:
	return sqrt(clampf(1.0 - d / REACH[id], 0.0, 1.0))


## The pulses (on, off… ms) and their strengths of song `v` at speed `pitch`, as strong as `near` (0..1); `web`: for a browser.
static func song_steps(v: int, pitch: float, near: float, web := false) -> Array:
	var steps := []
	var strengths := []
	var long := HUM_MS_WEB * lerpf(0.6, 1.0, near) if web else HUM_MS
	var beat := STEP / pitch
	for loud: float in SONGS[v]:
		if loud < HUSH:
			if not steps.is_empty():
				steps[-1] += roundi(beat)
			continue
		var ms := roundi(lerpf(long.x, long.y, loud))
		steps.append_array([ms, roundi(beat) - ms])
		strengths.append(clampf(lerpf(HUM_STRONG.x, HUM_STRONG.y, loud) * near, 0.05, 1.0))
	steps.pop_back()
	return [steps, strengths]


## The same of a sperm whale's clicks: an even row that quickens.
static func click_steps(pitch: float, near: float) -> Array:
	var steps := []
	for i in CLICKS:
		steps.append_array([CLICK_MS, roundi(lerpf(CLICKS_APART.x, CLICKS_APART.y, i / (CLICKS - 1.0)) / pitch) - CLICK_MS])
	steps.pop_back()
	return [steps, [clampf(CLICK_STRONG * near, 0.05, 1.0)]]
