extends SceneTree
## Makes the sounds of the game from noise and tones (tools/sound/synth.gd) and saves
## them as the bundles' sounds, which content/<bundle>/data/sounds.yaml lists:
## content/<bundle>/sounds/<name>.wav, or <name>_1.wav, <name>_2.wav ... for a sound with
## variants. A sound made or replaced by hand is named in its bundle's `hand` list and left
## as it is (tools/hand_art.gd); name the sounds to make or make them all:
## godot --headless --path . --script res://tools/make_sounds.gd -- <sound ...> | --all
## Each sound has its own seed: making it again gives the same file.

const Synth := preload("res://tools/sound/synth.gd")
const HandArt := preload("res://tools/hand_art.gd")
const ThunderBands := preload("res://tools/sound/thunder_bands.gd")
const BirdVoices := preload("res://tools/sound/bird_voices.gd")
const BlastBands := preload("res://tools/sound/blast_bands.gd")
const InstrumentNotes := preload("res://tools/sound/instrument_notes.gd")

## Seconds of the loops, and how much of their end is faded into their start.
const LOOP := 8.0
## How much nearer its peaks a thunder's roar is lifted (_thunder's limiter).
const THUNDER_LIMIT := 4.0
const OVERLAP := 1.0
## Kinds recorded from far off, where the air had dulled them: the n-th harmonic of theirs is n to this power times louder, as nearer by.
const NEARER := {"crane": 0.75}
## Kinds recorded in a crowd: most of what lies between the harmonics is the others' voices, only this share of it is theirs.
const OWN_BREATH := {"crane": 0.5, "swan": 0.4}
## An instrument's note: the highest its peak may come, and the moment after the stroke (seconds) its ringing is drawn out from.
const PEAK := 0.9
const RINGS_FROM := 0.05
## A struck note's noise: the moment from which it dies (seconds), and how fast (dB a second).
const NOISE_FROM := 0.06
const NOISE_FALL := 80.0
## name: [bundle folder under content/, variants, loop]; the sound is made by the method `_<name>`.
const SOUNDS := {
	# Nature: loops.
	"wind": ["sounds/nature", 1, true],
	"rain": ["sounds/nature", 1, true],
	"hail": ["sounds/nature", 1, true],
	"blizzard": ["sounds/nature", 1, true],
	"water": ["sounds/nature", 1, true],
	"spring": ["sounds/nature", 1, true],
	"whirl": ["sounds/nature", 1, true],
	"fire": ["sounds/nature", 1, true],
	"crickets": ["sounds/nature", 1, true],
	# Nature: one-off.
	"cricket": ["sounds/nature", 6, false],
	"thunder": ["sounds/nature", 6, false],
	# A meteor (MeteorView): it flies over, strikes far off or before the eye, its iron ticks as it cools, or hisses under water.
	"meteor_fly": ["sounds/nature", 1, false],
	"meteor_boom": ["sounds/nature", 2, false],
	"meteor_strike": ["sounds/nature", 1, false],
	"meteor_tick": ["sounds/nature", 4, false],
	"meteor_hiss": ["sounds/nature", 1, false],
	"bird": ["animals/sparrow", 5, false],
	# The player.
	"step_grass": ["sounds/player", 4, false],
	"step_dirt": ["sounds/player", 4, false],
	"step_stone": ["sounds/player", 4, false],
	"step_sand": ["resources/soil", 4, false],
	"step_snow": ["sounds/player", 4, false],
	"step_wood": ["plants/wood", 4, false],
	"step_water": ["sounds/player", 3, false],
	"swim": ["sounds/player", 3, false],
	"jump": ["sounds/player", 2, false],
	"land": ["sounds/player", 2, false],
	"land_snow": ["sounds/player", 2, false],
	"splash": ["sounds/player", 2, false],
	"ice_crack": ["sounds/player", 3, false],
	"skate": ["tools/skates", 4, false],
	"tool_break": ["sounds/player", 2, false],
	# Work.
	"chop": ["plants/wood", 3, false],
	"dig": ["sounds/player", 3, false],
	"hit_stone": ["sounds/player", 3, false],
	"rustle": ["plants/wood", 3, false],
	"knock": ["materials/planks", 2, false],
	"swish": ["tools/sword", 3, false],
	"shield_wood": ["tools/shield", 3, false],
	"shield_metal": ["tools/shield", 3, false],
	# A weapon drawn and shot (WeaponAim): the ticks of the draw, the bow let go, the shot's flight, its hit.
	"draw_tick": ["sounds/player", 1, false],
	"blow_charge": ["sounds/player", 1, false],
	"bow_loose": ["tools/bow", 2, false],
	"shot_fly": ["sounds/player", 2, false],
	"shot_hit": ["sounds/player", 2, false],
	"shot_land": ["sounds/player", 2, false],
	"bell_ring": ["tools/bell", 1, false],
	"bowl_ring": ["tools/meteorite", 1, false],
	# A wind chime rung by the wind (tools/wind_chime, WindChimes).
	"wind_chime": ["tools/wind_chime", 4, false],
	# A rubber ball kicked, or striking a wall or the ground (tools/rubber, BallView).
	"ball_kick": ["tools/rubber", 3, false],
	# A tall clock striking the hour (tools/mahogany, GardenDecor).
	"clock_strike": ["tools/mahogany", 1, false],
	# The hum of a beehive near (plants/beekeeping, Bees).
	"bees": ["plants/beekeeping", 3, false],
	# The angry buzz of a wasp nest's swarm (plants/wasp_nest, WaspSwarms).
	"wasps": ["plants/wasp_nest", 3, false],
	"mow": ["tools/scythe", 3, false],
	"place": ["sounds/player", 3, false],
	"pickup": ["sounds/player", 2, false],
	"craft": ["sounds/player", 1, false],
	"eat": ["sounds/player", 2, false],
	"whistle": ["sounds/player", 3, false],
	"ignite": ["sounds/player", 1, false],
	# A death (DeathFx): its moment, and each look's own sound.
	"death": ["sounds/player", 1, false],
	"death_light": ["sounds/player", 1, false],
	"death_dust": ["sounds/player", 1, false],
	"death_sepia": ["sounds/player", 1, false],
	"death_flowers": ["sounds/player", 1, false],
	"death_ghost": ["sounds/player", 1, false],
	"death_rings": ["sounds/player", 1, false],
	"death_night": ["sounds/player", 1, false],
	"death_moths": ["sounds/player", 1, false],
	"death_leaves": ["sounds/player", 1, false],
	"death_snow": ["sounds/player", 1, false],
	"death_stars": ["sounds/player", 1, false],
	"death_fog": ["sounds/player", 1, false],
	# The interface.
	"click": ["sounds/ui", 1, false],
	"tab": ["sounds/ui", 1, false],
	"open": ["sounds/ui", 1, false],
	"close": ["sounds/ui", 1, false],
	"level_up": ["sounds/ui", 1, false],
	# A teammate's call «Сюда» (Team.take_call): quiet, short, unlike the bell's peal.
	"call_here": ["sounds/ui", 1, false],
	"discovery": ["sounds/ui", 1, false],
	"ask": ["sounds/ui", 1, false],
	# A duel (DuelBar): the countdown's drum, the gong of «Бой!», the end's call for the winner and the beaten.
	"duel_count": ["sounds/ui", 1, false],
	"duel_fight": ["sounds/ui", 1, false],
	"duel_won": ["sounds/ui", 1, false],
	"duel_lost": ["sounds/ui", 1, false],
	# A collectible card put together (CardMaking): a part or a card lands (a part, a sketch, copper, silver, gold), they
	# gather, the burst of the new card (sketch, copper, silver, gold, gem); put away it flies off.
	"card_lands": ["sounds/ui", 5, false],
	"card_gather": ["sounds/ui", 1, false],
	"card_made": ["sounds/ui", 5, false],
	"card_off": ["sounds/ui", 1, false],
	# Animals.
	"rabbit": ["animals/rabbit", 2, false],
	"squirrel": ["animals/squirrel", 2, false],
	"cat": ["animals/cat", 2, false],
	"deer": ["animals/deer", 2, false],
	"wolf_howl": ["animals/wolf", 2, false],
	"wolf_growl": ["animals/wolf", 2, false],
	"sparrow": ["animals/sparrow", 3, false],
	"fox": ["animals/fox", 2, false],
	"boar": ["animals/boar", 2, false],
	"bear": ["animals/bear", 2, false],
	"hedgehog": ["animals/hedgehog", 2, false],
	"crow": ["animals/crow", 3, false],
	"owl": ["animals/owl", 2, false],
	"duck": ["animals/duck", 3, false],
	"goose": ["animals/flocks", 6, false],
	"bird_call": ["animals/flocks", 3, false],
	"crane": ["animals/flocks", 5, false],
	"swan": ["animals/flocks", 4, false],
	"frog": ["animals/frog", 3, false],
	"hen": ["animals/chicken", 4, false],
	"hen_alarm": ["animals/chicken", 2, false],
	"rooster": ["animals/chicken", 2, false],
	"chick": ["animals/chicken", 3, false],
	"sheep": ["animals/sheep", 4, false],
	"lamb": ["animals/sheep", 3, false],
	"goat": ["animals/goat", 4, false],
	"billy_goat": ["animals/goat", 3, false],
	"kid": ["animals/goat", 3, false],
	"cow": ["animals/cow", 4, false],
	"bull": ["animals/cow", 3, false],
	"bull_snort": ["animals/cow", 3, false],
	"calf": ["animals/cow", 3, false],
	"horse": ["animals/horse", 3, false],
	"horse_snort": ["animals/horse", 3, false],
	"foal": ["animals/horse", 3, false],
	"donkey": ["animals/donkey", 3, false],
	"donkey_snort": ["animals/donkey", 3, false],
	"donkey_foal": ["animals/donkey", 3, false],
	# A hoof of one ridden coming down (Horseback).
	"hoof": ["animals/horse", 4, false],
	# A jet of milk into the pail (Controls._did).
	"milk_jet": ["animals/milk", 4, false],
	# Music: notes the music plays at other pitches (src/client/audio/music.gd).
	"note_pluck": ["music", 4, false],
	"note_bell": ["music", 3, false],
	"pad": ["music", 1, true],
	"note_flute": ["music", 3, false],
	"note_kalimba": ["music", 3, false],
	"note_choir": ["music", 1, false],
	"drone": ["music", 1, true],
	# Instruments the players play (bundle tools/instruments): a note each at its own pitch.
	"pipe_note": ["tools/instruments", 3, false],
	"gusli_note": ["tools/instruments", 4, false],
	"ivory_note": ["tools/ivory", 3, false],
	"drum_boom": ["tools/instruments", 2, false],
	"drum_tap": ["tools/instruments", 2, false],
}

var rng := RandomNumberGenerator.new()


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	# Everything is drawn again only when asked for by `--all`: what was painted over
	# by hand would be lost.
	if only.is_empty():
		printerr("name what to make, or --all for everything (it overwrites what was painted by hand)")
		quit(1)
		return
	if only == PackedStringArray(["--all"]):
		only = PackedStringArray()
	var count := 0
	for name: String in SOUNDS:
		if not only.is_empty() and not name in only:
			continue
		var spec: Array = SOUNDS[name]
		var dir := "res://content/%s/sounds" % spec[0]
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		for v in spec[1]:
			var file := "%s/%s.wav" % [dir, name if spec[1] == 1 else "%s_%d" % [name, v + 1]]
			if HandArt.kept(file):
				continue
			rng.seed = hash(name) + v * 7919
			var b: PackedFloat32Array = call("_" + name, v)
			b = Synth.loopify(b, OVERLAP) if spec[2] else Synth.fade(b)
			if Synth.save(b, ProjectSettings.globalize_path(file)) != OK:
				push_error("could not save " + file)
			count += 1
	print("%d sounds made" % count)
	quit()


## A slow wave of `cycles` whole turns over the loop (so it joins at the seam), 0..1.
static func _wave(t: float, cycles: int, phase := 0.0) -> float:
	return 0.5 + 0.5 * sin(TAU * (t / (LOOP + OVERLAP) * cycles) + phase)


# --- Nature ----------------------------------------------------------------

func _wind(_v: int) -> PackedFloat32Array:
	var span := LOOP + OVERLAP
	var b := Synth.brown(span, rng)
	b = Synth.bandpass(b, func(t: float) -> float: return 260.0 + 300.0 * _wave(t, 3) + 120.0 * _wave(t, 7, 1.0), 0.9)
	var hiss := Synth.highpass(Synth.white(span, rng), 2500.0)
	b = Synth.mix(Synth.normalize(b, 1.0), Synth.normalize(hiss, 0.08))
	b = Synth.shape(b, func(t: float, _l: float) -> float: return 0.45 + 0.4 * _wave(t, 2) + 0.15 * _wave(t, 5, 2.0))
	return Synth.normalize(b, 0.8)


func _rain(_v: int) -> PackedFloat32Array:
	var span := LOOP + OVERLAP
	var bed := Synth.lowpass(Synth.highpass(Synth.white(span, rng), 900.0), 7000.0)
	var drops := Synth.grains(span, 90.0, 0.012, 3200.0, 2.0, rng, 3.0)
	var b := Synth.mix(Synth.normalize(bed, 0.5), Synth.normalize(drops, 0.6))
	return Synth.normalize(b, 0.7)


func _hail(_v: int) -> PackedFloat32Array:
	var span := LOOP + OVERLAP
	var bed := Synth.lowpass(Synth.highpass(Synth.white(span, rng), 1200.0), 6000.0)
	var ticks := Synth.grains(span, 160.0, 0.006, 4200.0, 3.0, rng, 1.5)
	var b := Synth.mix(Synth.normalize(bed, 0.25), Synth.normalize(ticks, 0.8))
	return Synth.normalize(b, 0.7)


func _blizzard(_v: int) -> PackedFloat32Array:
	var span := LOOP + OVERLAP
	var whistle := Synth.bandpass(Synth.white(span, rng), func(t: float) -> float: return 900.0 + 500.0 * _wave(t, 4) + 200.0 * _wave(t, 9, 0.5), 18.0)
	whistle = Synth.shape(Synth.normalize(whistle, 1.0), func(t: float, _l: float) -> float: return 0.3 + 0.7 * _wave(t, 3, 1.5))
	var bed := Synth.bandpass(Synth.brown(span, rng), func(t: float) -> float: return 500.0 + 300.0 * _wave(t, 5), 0.7)
	var b := Synth.mix(Synth.normalize(bed, 0.7), whistle, 0.35)
	return Synth.normalize(b, 0.8)


## Water flowing: a low murmur that swells and ebbs, the hiss of the current over it and
## now and then a soft low gurgle, not a pot boiling.
func _water(_v: int) -> PackedFloat32Array:
	var span := LOOP + OVERLAP
	var murmur := Synth.bandpass(Synth.brown(span, rng), func(t: float) -> float: return 520.0 + 200.0 * _wave(t, 5) + 100.0 * _wave(t, 11, 2.0), 0.8)
	murmur = Synth.shape(Synth.normalize(murmur, 1.0), func(t: float, _l: float) -> float: return 0.7 + 0.3 * _wave(t, 3, 0.7))
	var hiss := Synth.lowpass(Synth.lowpass(Synth.highpass(Synth.white(span, rng), 700.0), 1800.0), 1800.0)
	hiss = Synth.shape(Synth.normalize(hiss, 1.0), func(t: float, _l: float) -> float: return 0.6 + 0.4 * _wave(t, 4, 1.9))
	var b := Synth.mix(murmur, hiss, 0.22)
	for i in int(span * 3.0):
		var f := rng.randf_range(260.0, 620.0)
		var d := rng.randf_range(0.04, 0.09)
		var bub := Synth.tone(d * 3.0, func(t: float) -> float: return f * (1.0 + t / d * 0.15))
		bub = Synth.shape(bub, func(t: float, _l: float) -> float: return minf(t / 0.012, 1.0) * exp(-t / d))
		b = _add(b, bub, rng.randf_range(0.04, 0.12), rng.randf() * (span - d * 3.0))
	return Synth.normalize(Synth.lowpass(Synth.lowpass(b, 2400.0), 2400.0), 0.6)


## A spring welling up into its pool: only a thin trickle that swells and ebbs slowly (the user,
## 2026-12-21: no drops, the hiss alone, slower), nothing like a river's roar.
func _spring(_v: int) -> PackedFloat32Array:
	var span := LOOP + OVERLAP
	var trickle := Synth.bandpass(Synth.white(span, rng), func(t: float) -> float: return 1500.0 + 300.0 * _wave(t, 2) + 150.0 * _wave(t, 5, 1.1), 2.5)
	trickle = Synth.shape(Synth.normalize(trickle, 1.0), func(t: float, _l: float) -> float: return 0.55 + 0.45 * _wave(t, 2, 0.4))
	return Synth.normalize(Synth.lowpass(trickle, 3600.0), 0.55)


## A whirl of wind near: a soft breath that goes round and round, dry grains and leaves rustling in it.
func _whirl(_v: int) -> PackedFloat32Array:
	var span := LOOP + OVERLAP
	var breath := Synth.bandpass(Synth.brown(span, rng), func(t: float) -> float: return 520.0 + 180.0 * _wave(t, 8) + 90.0 * _wave(t, 3, 1.3), 0.9)
	breath = Synth.shape(Synth.normalize(breath, 1.0), func(t: float, _l: float) -> float: return 0.6 + 0.4 * _wave(t, 8, 0.8))
	var dry := Synth.normalize(Synth.grains(span, 160.0, 0.006, 3600.0, 1.0, rng, 2.0), 1.0)
	dry = Synth.shape(dry, func(t: float, _l: float) -> float: return 0.5 + 0.5 * _wave(t, 8, 2.0))
	return Synth.normalize(Synth.lowpass(Synth.mix(breath, dry, 0.3), 5200.0), 0.6)


func _fire(_v: int) -> PackedFloat32Array:
	var span := LOOP + OVERLAP
	var rumble := Synth.lowpass(Synth.brown(span, rng), 260.0)
	rumble = Synth.shape(Synth.normalize(rumble, 1.0), func(t: float, _l: float) -> float: return 0.6 + 0.4 * _wave(t, 5, 0.3))
	var crackle := Synth.grains(span, 70.0, 0.004, 2600.0, 0.8, rng, 4.0)
	var pops := Synth.grains(span, 6.0, 0.02, 900.0, 1.5, rng, 1.5)
	var b := Synth.mix(Synth.normalize(rumble, 0.35), Synth.normalize(crackle, 0.7))
	b = Synth.mix(b, Synth.normalize(pops, 0.5))
	return Synth.normalize(b, 0.75)


## The far chorus under the near crickets (Nature.crickets): many faint ones at their own
## pitch and pace, none of them heard on its own, so the loop has no rhythm to notice.
func _crickets(_v: int) -> PackedFloat32Array:
	var span := LOOP + OVERLAP
	var b := Synth.silence(span)
	for c in 9:
		var hz := rng.randf_range(3600.0, 4900.0)
		var period := rng.randf_range(0.45, 1.6)
		var level := rng.randf_range(0.15, 0.45)
		var pulses := rng.randi_range(1, 4)
		var gap := rng.randf_range(0.03, 0.06)
		var t := rng.randf() * 4.0
		while t < span - 0.3:
			var bout := t + rng.randf_range(1.0, 4.0)
			while t < minf(bout, span - 0.3):
				for p in pulses:
					var chirp := Synth.env(Synth.tone(0.025, hz * rng.randf_range(0.99, 1.01)), 0.005, 0.012)
					b = _add(b, chirp, level * rng.randf_range(0.6, 1.0), t + p * gap)
				t += period * rng.randf_range(0.8, 1.25)
			t += rng.randf_range(0.5, 3.0)
	return Synth.normalize(Synth.lowpass(b, 4500.0), 0.3)


## One phrase of a near cricket: a chirp of a few pulses, each variant its own count,
## pace and swell, or (the last) a short trill; Nature plays them at each cricket's pitch.
## The hum of a hive's bees, a second and a half: a few bees each a buzzing tone of its own
## (a low fundamental with many harmonics, its pitch wavering as it turns), swelling and fading.
func _bees(_v: int) -> PackedFloat32Array:
	var span := 1.6
	var b := Synth.silence(span)
	for k in 5:
		var hz := rng.randf_range(190.0, 260.0)
		var wob := rng.randf_range(3.0, 7.0)
		var depth := rng.randf_range(4.0, 12.0)
		var ph := rng.randf() * TAU
		var buzz := Synth.tone(span, func(t: float) -> float: return hz + sin(t * wob + ph) * depth,
			[[1.0, 1.0, 0.0], [2.0, 0.7, 0.0], [3.0, 0.5, 0.0], [4.0, 0.35, 0.0], [5.0, 0.25, 0.0], [7.0, 0.12, 0.0]])
		var at := rng.randf_range(0.0, 0.5)
		buzz = Synth.shape(buzz, func(t: float, length: float) -> float:
			return clampf(t / 0.35, 0.0, 1.0) * clampf((length - t) / 0.5, 0.0, 1.0) * (0.75 + 0.25 * sin(t * 23.0 + ph)))
		b = _add(b, buzz, rng.randf_range(0.4, 0.8), at * 0.3)
	return Synth.fade(Synth.normalize(Synth.lowpass(b, 2400.0), 0.35), 0.05, 0.3)


## The angry drone of a swarm of wasps, two and a half seconds (the user's pick А, 2026-12-17): ten wasps
## at once, each a buzzing tone of its own (a wingbeat with bright harmonics, its pitch wavering), swelling
## and sinking on its own, over a breath of rasping noise.
func _wasps(_v: int) -> PackedFloat32Array:
	var span := 2.5
	var b := Synth.silence(span)
	var harmonics := [[1.0, 1.0, 0.0], [2.0, 0.75, 0.0], [3.0, 0.55, 0.0], [4.0, 0.42, 0.0], [5.0, 0.3, 0.0], [6.0, 0.22, 0.0], [8.0, 0.12, 0.0]]
	for k in 10:
		var hz := rng.randf_range(170.0, 250.0)
		var wob := rng.randf_range(2.0, 6.0)
		var swell := rng.randf_range(1.0, 3.0)
		var ph := rng.randf() * TAU
		var w := Synth.tone(span, func(t: float) -> float: return hz + sin(t * wob + ph) * 9.0, harmonics)
		w = Synth.shape(w, func(t: float, _length: float) -> float: return 0.6 + 0.4 * sin(t * swell + ph))
		b = Synth.mix(b, w, rng.randf_range(0.5, 1.0))
	b = Synth.mix(b, Synth.bandpass(Synth.white(span, rng), 900.0, 1.2), 0.15)
	return Synth.fade(Synth.normalize(Synth.lowpass(b, 3000.0), 0.4), 0.15, 0.4)


func _cricket(v: int) -> PackedFloat32Array:
	var trill := v == 5
	var hz := rng.randf_range(4100.0, 4500.0)
	var pulses: int = rng.randi_range(9, 14) if trill else [2, 3, 3, 4, 5][v]
	var gap := rng.randf_range(0.024, 0.03) if trill else rng.randf_range(0.035, 0.06)
	var length := gap * 0.6
	var b := Synth.silence(pulses * gap + 0.05)
	for p in pulses:
		var x := float(p) / maxf(pulses - 1, 1)
		# The first pulses softer, then full, a trill fading at its end.
		var level := lerpf(0.55, 1.0, minf(x * 2.5, 1.0)) * (1.0 - 0.5 * x if trill else 1.0)
		var chirp := Synth.env(Synth.tone(length, hz * (1.0 + 0.01 * x)), 0.004, length * 0.4)
		b = _add(b, chirp, level * rng.randf_range(0.85, 1.0), p * gap)
	return Synth.normalize(Synth.lowpass(b, 6500.0), 0.6)


func _thunder(v: int) -> PackedFloat32Array:
	# Built from recorded peals' measurements (tools/sound/thunder_bands.gd): noise in each
	# band of frequencies, as loud as the recording was in that band every FRAME
	# seconds, so its rise, its jostling roar and its long roll are the recording's;
	# the same variant's envelope drives the vibration (ThunderShape).
	var bands: Array = ThunderBands.VARIANTS[v % ThunderBands.VARIANTS.size()]
	var frame: float = ThunderBands.FRAME
	var n: int = bands[0].size()
	var span := n * frame
	var b := Synth.silence(span)
	for k in ThunderBands.BANDS.size():
		var lo: float = ThunderBands.BANDS[k][0]
		var hi: float = ThunderBands.BANDS[k][1]
		var noise := Synth.bandpass(Synth.white(span, rng), sqrt(lo * hi), sqrt(lo * hi) / (hi - lo))
		noise = Synth.bandpass(noise, sqrt(lo * hi), sqrt(lo * hi) / (hi - lo))
		var rms := 0.0
		for x in noise:
			rms += x * x
		rms = sqrt(rms / maxf(noise.size(), 1.0))
		var level: Array = bands[k]
		noise = Synth.shape(noise, func(t: float, _l: float) -> float:
			var f := t / frame - 0.5
			var i := clampi(floori(f), 0, n - 1)
			return lerpf(level[i], level[mini(i + 1, n - 1)], clampf(f - i, 0.0, 1.0)) / maxf(rms, 1e-6))
		b = Synth.mix(b, noise)
	# The last half second fades, for a peal cut from a longer recording.
	b = Synth.shape(b, func(t: float, l: float) -> float: return minf((l - t) / 0.5, 1.0))
	# Held down by a limiter, as a loud recording is: the roar comes up THUNDER_LIMIT
	# times nearer its peaks, so the peal is much louder at the same peak.
	return Synth.normalize(_limit(Synth.normalize(b, 1.0), 1.0 / THUNDER_LIMIT, 0.15), 0.97)


## A blast that rolls away among hills, from a recorded one (tools/sound/blast_bands.gd): noise in each band of
## frequencies as loud as the recording was there, `slower` times as long; the bands over `dull` Hz are the quieter the
## higher, as the air takes them over a long way.
func _blast(slower: float, dull: float) -> PackedFloat32Array:
	var frame: float = BlastBands.FRAME * slower
	var n: int = BlastBands.LEVELS[0].size()
	var span := n * frame
	var b := Synth.silence(span)
	for k in BlastBands.BANDS.size():
		var lo: float = BlastBands.BANDS[k][0]
		var hi: float = BlastBands.BANDS[k][1]
		var mid := sqrt(lo * hi)
		var noise := Synth.bandpass(Synth.white(span, rng), mid, mid / (hi - lo))
		noise = Synth.bandpass(noise, mid, mid / (hi - lo))
		var rms := 0.0
		for x in noise:
			rms += x * x
		rms = sqrt(rms / maxf(noise.size(), 1.0))
		var part := minf(pow(dull / mid, 1.6), 1.0) / maxf(rms, 1e-6)
		var level: Array = BlastBands.LEVELS[k]
		noise = Synth.shape(noise, func(t: float, _l: float) -> float:
			var f := t / frame
			var i := clampi(floori(f), 0, n - 1)
			return lerpf(level[i], level[mini(i + 1, n - 1)], clampf(f - i, 0.0, 1.0)) * part)
		b = Synth.mix(b, noise)
	return b


## The push of a blast one feels more than hears: a tone that falls from `from` to `to` Hz in `seconds`, its octave with it
## for the small speakers of a phone.
func _thump(from: float, to: float, seconds: float) -> PackedFloat32Array:
	var fall := func(t: float) -> float: return to + (from - to) * exp(-t / (seconds * 0.3))
	return Synth.env(Synth.tone(seconds * 2.0, fall, [[1.0, 1.0, 0.0], [2.0, 0.6, 0.0], [3.0, 0.25, 0.0]]), 0.004, seconds * 0.4)


## A meteor strikes beyond the horizon: a heavy double blow, then more of them behind it, each rolling away among the hills,
## as those who heard the one of Chelyabinsk tell.
func _meteor_boom(v: int) -> PackedFloat32Array:
	var b := Synth.silence(8.5)
	var blows: Array = [[0.0, 1.0, 1.5], [0.3, 0.7, 1.35], [1.25, 0.34, 1.2], [1.7, 0.42, 1.3], [2.9, 0.2, 1.1]] if v == 0 \
		else [[0.0, 1.0, 1.6], [0.42, 0.55, 1.3], [0.95, 0.4, 1.2], [2.2, 0.3, 1.25]]
	for blow: Array in blows:
		b = Synth.mix(b, Synth.normalize(_blast(blow[2], 420.0), 1.0), blow[1], blow[0])
		b = Synth.mix(b, _thump(82.0, 40.0, 0.5), 0.75 * blow[1], blow[0])
	b = Synth.shape(b, func(t: float, l: float) -> float: return minf((l - t) / 1.5, 1.0))
	return Synth.normalize(_limit(Synth.normalize(b, 1.0), 0.34, 0.2), 0.95)


## It strikes before the eye: a crack that takes the breath, the ground heaves, the roar goes over the wood and rolls off,
## earth patters down.
func _meteor_strike(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(7.0)
	for at: float in [0.0, 0.085]:
		var crack := Synth.env(Synth.highpass(Synth.white(0.5, rng), 350.0), 0.0005, 0.035)
		b = Synth.mix(b, Synth.normalize(crack, 1.0), 0.9 - at * 3.0, at)
	b = Synth.mix(b, _thump(120.0, 34.0, 1.1), 1.0, 0.01)
	b = Synth.mix(b, Synth.normalize(_blast(1.25, 3000.0), 1.0), 1.0)
	b = Synth.mix(b, Synth.normalize(_blast(1.4, 900.0), 1.0), 0.55, 0.22)
	var roar := Synth.env(Synth.lowpass(Synth.brown(3.0, rng), 900.0), 0.12, 0.7)
	b = Synth.mix(b, Synth.normalize(roar, 1.0), 0.6, 0.05)
	var clods := Synth.mix(Synth.grains(3.6, 60.0, 0.03, 420.0, 1.1, rng, 3.0), Synth.grains(3.6, 90.0, 0.012, 1500.0, 1.3, rng, 3.0), 0.6)
	clods = Synth.shape(clods, func(t: float, l: float) -> float: return minf(t / 0.5, 1.0) * pow(1.0 - t / l, 1.4))
	b = Synth.mix(b, Synth.normalize(clods, 1.0), 0.3, 0.9)
	b = Synth.shape(b, func(t: float, l: float) -> float: return minf((l - t) / 1.2, 1.0))
	return Synth.normalize(_limit(Synth.normalize(b, 1.0), 0.3, 0.25), 0.97)


## When in its sound a meteor passes over the one who hears it (MeteorView starts it so).
const FLY_OVER := 3.6


## A meteor flies over: a hiss out of nowhere that sizzles and swells into a roar, and falls in pitch as it goes off.
func _meteor_fly(_v: int) -> PackedFloat32Array:
	var span := 8.4
	# How it swells and dies: `wide` seconds before it is over the hearer, more behind.
	var near := func(t: float, wide: float) -> float: return 1.0 / (1.0 + pow((t - FLY_OVER) / (wide if t < FLY_OVER else wide * 1.5), 2.0) * 1.8)
	var pitch := func(t: float) -> float: return 1.0 - 0.34 * tanh((t - FLY_OVER) / 0.7)
	var roar := Synth.bandpass(Synth.brown(span, rng), func(t: float) -> float: return 210.0 * pitch.call(t), 0.7)
	roar = Synth.shape(roar, func(t: float, _l: float) -> float: return pow(near.call(t, 1.0), 1.5))
	var flame := Synth.bandpass(Synth.white(span, rng), func(t: float) -> float: return 640.0 * pitch.call(t), 0.8)
	flame = Synth.shape(flame, func(t: float, _l: float) -> float: return pow(near.call(t, 0.8), 1.7) * (0.8 + 0.2 * sin(t * 47.0) * sin(t * 31.0)))
	var hiss := Synth.bandpass(Synth.white(span, rng), func(t: float) -> float: return 3000.0 * pitch.call(t), 1.4)
	hiss = Synth.shape(hiss, func(t: float, _l: float) -> float: return near.call(t, 1.1))
	var sizzle := Synth.mix(Synth.grains(span, 70.0, 0.006, 3400.0, 1.6, rng, 2.5), Synth.grains(span, 26.0, 0.014, 1500.0, 2.0, rng, 2.5))
	sizzle = Synth.shape(sizzle, func(t: float, _l: float) -> float: return near.call(t, 1.4))
	var b := Synth.gain(Synth.normalize(roar, 1.0), 1.0)
	b = Synth.mix(b, Synth.normalize(flame, 1.0), 0.6)
	b = Synth.mix(b, Synth.normalize(hiss, 1.0), 0.16)
	b = Synth.mix(b, Synth.normalize(sizzle, 1.0), 0.3)
	b = Synth.shape(b, func(t: float, l: float) -> float: return minf(t / 0.8, 1.0) * minf((l - t) / 1.2, 1.0))
	return Synth.normalize(_limit(Synth.normalize(b, 1.0), 0.55, 0.12), 0.85)


## Hot iron cools: a short dry tick with a thin ring, each a little other.
func _meteor_tick(v: int) -> PackedFloat32Array:
	var hz: float = [2350.0, 3120.0, 1880.0, 2700.0][v % 4]
	var b := Synth.tone(0.35, hz, [[1.0, 1.0, 0.05], [2.41, 0.5, 0.025], [3.9, 0.25, 0.015]])
	var click := Synth.env(Synth.bandpass(Synth.white(0.03, rng), 3800.0, 1.2), 0.0002, 0.003)
	b = Synth.mix(Synth.env(b, 0.0005, 0.05), Synth.normalize(click, 1.0), 0.8)
	if v % 2 == 1:
		b = Synth.mix(b, b.duplicate(), 0.5, 0.09)
	return Synth.normalize(b, 0.4)


## A bucket of water on hot iron: it bursts into steam, spits and bubbles, and the hiss dies away.
func _meteor_hiss(_v: int) -> PackedFloat32Array:
	var span := 2.8
	var steam := Synth.highpass(Synth.white(span, rng), 2600.0)
	steam = Synth.shape(steam, func(t: float, _l: float) -> float: return minf(t / 0.02, 1.0) * (0.8 * exp(-t / 0.22) + 0.4 * exp(-t / 0.85)))
	var breath := Synth.bandpass(Synth.white(span, rng), func(t: float) -> float: return 1500.0 - 260.0 * t, 0.8)
	breath = Synth.shape(breath, func(t: float, _l: float) -> float: return minf(t / 0.05, 1.0) * exp(-t / 0.5))
	var spit := Synth.grains(span, 64.0, 0.008, 2600.0, 1.8, rng, 2.5)
	spit = Synth.shape(spit, func(t: float, _l: float) -> float: return minf(t / 0.12, 1.0) * exp(-t / 0.7))
	var boil := Synth.grains(span, 30.0, 0.035, 480.0, 2.6, rng, 2.0)
	boil = Synth.shape(boil, func(t: float, _l: float) -> float: return minf(t / 0.2, 1.0) * exp(-t / 0.8))
	var b := Synth.gain(Synth.normalize(steam, 1.0), 0.8)
	b = Synth.mix(b, Synth.normalize(breath, 1.0), 0.5)
	b = Synth.mix(b, Synth.normalize(spit, 1.0), 0.35)
	b = Synth.mix(b, Synth.normalize(boil, 1.0), 0.4)
	b = Synth.shape(b, func(t: float, l: float) -> float: return minf((l - t) / 0.5, 1.0))
	return Synth.normalize(b, 0.7)


## Sound `b` with its loudness held at most `ceiling` (0..1 of its peak): the gain falls
## at once (a block ahead) and comes back over `release` seconds.
static func _limit(b: PackedFloat32Array, ceiling: float, release: float) -> PackedFloat32Array:
	var block := 64
	var blocks := ceili(b.size() / float(block))
	var peaks := PackedFloat32Array()
	peaks.resize(blocks)
	for i in b.size():
		peaks[i / block] = maxf(peaks[i / block], absf(b[i]))
	var gains := PackedFloat32Array()
	gains.resize(blocks + 1)
	var back := exp(-block / (release * Synth.RATE))
	var g := 1.0
	for k in blocks:
		var top := maxf(peaks[k], peaks[mini(k + 1, blocks - 1)])
		if k > 0:
			top = maxf(top, peaks[k - 1])
		var want := minf(1.0, ceiling / maxf(top, 1e-6))
		g = want if want < g else want + (g - want) * back
		gains[k] = g
	gains[blocks] = g
	var out := PackedFloat32Array()
	out.resize(b.size())
	for i in b.size():
		var k := i / block
		out[i] = b[i] * lerpf(gains[k], gains[k + 1], float(i % block) / block)
	return out


func _bird(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.05)
	var t := 0.0
	var base := rng.randf_range(2600.0, 4200.0)
	var notes := rng.randi_range(2, 6)
	var kind := rng.randi() % 3
	for n in notes:
		var d := rng.randf_range(0.05, 0.13)
		var f0 := base * rng.randf_range(0.85, 1.2)
		var f1 := f0 * (rng.randf_range(1.1, 1.5) if kind == 0 else rng.randf_range(0.6, 0.9) if kind == 1 else 1.0)
		var trill := 30.0 if kind == 2 else 0.0
		var note := Synth.tone(d, func(x: float) -> float: return lerpf(f0, f1, x / d) + sin(x * TAU * trill) * 200.0,
			[[1.0, 1.0, 0.0], [2.0, 0.15, 0.0]])
		note = Synth.shape(note, func(x: float, l: float) -> float: return sin(PI * x / l))
		b = _add(b, note, 1.0, t)
		t += d + rng.randf_range(0.02, 0.09)
	return Synth.normalize(b, 0.6)


func _owl(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.1)
	var hoots := [0.0, 0.55, 0.8] if rng.randf() < 0.5 else [0.0, 0.7]
	var f := rng.randf_range(340.0, 420.0)
	for h: float in hoots:
		var d := 0.35 if h == 0.0 else 0.22
		var hoot := Synth.tone(d, func(x: float) -> float: return f * (1.0 - 0.06 * x / d), [[1.0, 1.0, 0.0], [2.0, 0.08, 0.0]])
		hoot = Synth.shape(hoot, func(x: float, l: float) -> float: return sin(PI * x / l) * sin(PI * x / l))
		var breath := Synth.env(Synth.bandpass(Synth.white(d, rng), f * 2.0, 2.0), 0.05, d * 0.5)
		b = _add(b, Synth.mix(hoot, breath, 0.05), 1.0, h)
	return Synth.normalize(b, 0.6)


# --- The player --------------------------------------------------------------

## A step: a low thud and a band of crunch.
func _step(thud_hz: float, crunch_hz: float, crunch: float, length: float, grain_rate: float) -> PackedFloat32Array:
	var thud := Synth.env(Synth.lowpass(Synth.white(length, rng), thud_hz), 0.003, length * 0.2)
	var grit := Synth.grains(length, grain_rate, 0.01, crunch_hz, 1.2, rng, 1.5)
	grit = Synth.env(grit, 0.005, length * 0.35)
	return Synth.normalize(Synth.mix(Synth.normalize(thud, 1.0), Synth.normalize(grit, 1.0), crunch), 0.6)


## A soft step on earth: a muffled thump of the foot that rises gently rather than
## knocks, and a hush of what is pressed under it (`lo`..`hi` Hz) a little behind it,
## with a few quiet grains (`grit`) of soil or grass blades.
func _soft_step(length: float, thump_hz: float, lo: float, hi: float, hush: float, grit_hz: float, grit: float) -> PackedFloat32Array:
	var thump := Synth.lowpass(Synth.lowpass(Synth.white(length, rng), thump_hz), thump_hz)
	thump = Synth.shape(Synth.normalize(thump, 1.0), func(t: float, l: float) -> float: return smoothstep(0.0, 0.02, t) * exp(-t / (l * 0.2)))
	var press := Synth.lowpass(Synth.lowpass(Synth.highpass(Synth.white(length, rng), lo), hi), hi)
	press = Synth.shape(Synth.normalize(press, 1.0), func(t: float, l: float) -> float: return smoothstep(0.0, l * 0.25, t) * smoothstep(l, l * 0.3, t))
	var grains := Synth.grains(length, 90.0, 0.008, grit_hz, 0.9, rng, 2.5)
	grains = Synth.shape(Synth.normalize(grains, 1.0), func(t: float, l: float) -> float: return smoothstep(0.0, l * 0.2, t) * smoothstep(l, l * 0.4, t))
	var b := Synth.mix(thump, press, hush)
	return Synth.normalize(Synth.lowpass(Synth.mix(b, grains, grit), hi), 0.35)


func _step_grass(_v: int) -> PackedFloat32Array:
	return _soft_step(0.24, 140.0, rng.randf_range(600.0, 800.0), 2200.0, 0.55, 1800.0, 0.12)


func _step_dirt(_v: int) -> PackedFloat32Array:
	return _soft_step(0.18, 170.0, 300.0, rng.randf_range(1100.0, 1500.0), 0.35, 900.0, 0.2)


func _step_stone(_v: int) -> PackedFloat32Array:
	var click := Synth.env(Synth.bandpass(Synth.white(0.08, rng), rng.randf_range(1400.0, 2000.0), 3.0), 0.001, 0.015)
	return Synth.normalize(Synth.mix(_step(500.0, 3000.0, 0.15, 0.08, 60.0), click, 0.8), 0.6)


func _step_sand(_v: int) -> PackedFloat32Array:
	var shh := Synth.highpass(Synth.white(0.2, rng), rng.randf_range(2500.0, 3500.0))
	shh = Synth.shape(shh, func(t: float, l: float) -> float: return sin(PI * t / l) * exp(-t * 8.0))
	return Synth.normalize(Synth.mix(_step(260.0, 2000.0, 0.2, 0.2, 80.0), shh, 0.6), 0.5)


## A step in snow: a soft, muffled crump of the snow pressed down, low and slow to rise,
## with only a faint dull squeak of the crystals inside it, nothing that clicks.
func _step_snow(_v: int) -> PackedFloat32Array:
	var b := _soft_step(0.3, 110.0, 250.0, rng.randf_range(900.0, 1200.0), 0.7, 1000.0, 0.12)
	var squeak := Synth.grains(0.3, 160.0, 0.012, rng.randf_range(1100.0, 1400.0), 1.5, rng, 2.0)
	squeak = Synth.shape(Synth.normalize(Synth.lowpass(squeak, 1600.0), 1.0), func(t: float, l: float) -> float:
		return smoothstep(0.03, l * 0.35, t) * smoothstep(l, l * 0.45, t))
	return Synth.normalize(Synth.lowpass(Synth.mix(b, squeak, 0.12), 1300.0), 0.35)


func _step_wood(_v: int) -> PackedFloat32Array:
	var f := rng.randf_range(160.0, 220.0)
	var body := Synth.tone(0.12, f, [[1.0, 1.0, 0.04], [2.3, 0.5, 0.025], [4.1, 0.25, 0.012]])
	var click := Synth.env(Synth.bandpass(Synth.white(0.03, rng), 2500.0, 2.0), 0.0005, 0.006)
	return Synth.normalize(Synth.mix(body, click, 0.4), 0.6)


func _spray(length: float, hz: float) -> PackedFloat32Array:
	var noise := Synth.bandpass(Synth.white(length, rng), func(t: float) -> float: return hz * (1.0 + t * 1.5), 0.8)
	noise = Synth.shape(noise, func(t: float, l: float) -> float: return minf(t / 0.01, 1.0) * exp(-t / (l * 0.25)))
	var b := Synth.normalize(noise, 0.8)
	for i in int(length * 30.0):
		var f := rng.randf_range(500.0, 1500.0)
		var bub := Synth.env(Synth.tone(0.08, func(t: float) -> float: return f * (1.0 + t * 8.0)), 0.002, 0.02)
		b = _add(b, bub, rng.randf_range(0.1, 0.4), rng.randf() * length * 0.6)
	return Synth.normalize(b, 0.6)


## A skate's push on ice (picked by the owner, 2026-12-18): a soft bite of the blade's edge, a band of hush sliding
## up from round 1.5-1.8 kHz and a scrape of fine grains, fading over a third of a second.
func _skate(_v: int) -> PackedFloat32Array:
	var l := rng.randf_range(0.26, 0.32)
	var hz := rng.randf_range(1500.0, 1800.0)
	var bite := 0.03
	var hush := Synth.bandpass(Synth.white(l, rng), func(t: float) -> float: return hz * (1.0 + 0.5 * t / l), 1.4)
	hush = Synth.shape(Synth.normalize(hush, 1.0), func(t: float, ll: float) -> float: return minf(t / bite, 1.0) * exp(-t / (ll * 0.3)))
	var grit := Synth.grains(l, 220.0, 0.006, hz * 2.2, 1.4, rng, 2.0)
	grit = Synth.shape(Synth.normalize(grit, 1.0), func(t: float, ll: float) -> float: return minf(t / bite, 1.0) * exp(-t / (ll * 0.22)))
	return Synth.normalize(Synth.lowpass(Synth.mix(hush, grit, 0.55), 5000.0), 0.6)


func _step_water(_v: int) -> PackedFloat32Array:
	return _spray(0.22, rng.randf_range(900.0, 1300.0))


## A stroke: water pushed by the arms, a soft whoosh that swells and falls back, with a
## gurgle or two low under it; no slap at its start.
func _swim(_v: int) -> PackedFloat32Array:
	var length := 0.6
	var hz := rng.randf_range(650.0, 850.0)
	var push := Synth.bandpass(Synth.white(length, rng), func(t: float) -> float: return hz * (1.0 - 0.45 * t / length), 0.7)
	push = Synth.lowpass(push, 1600.0)
	push = Synth.shape(Synth.normalize(push, 1.0), func(t: float, l: float) -> float: return smoothstep(0.0, 0.16, t) * smoothstep(l, 0.2, t))
	var b := push
	for i in rng.randi_range(1, 2):
		var f := rng.randf_range(280.0, 480.0)
		var bub := Synth.tone(0.12, func(t: float) -> float: return f * (1.0 + t * 1.5))
		bub = Synth.shape(bub, func(t: float, _l: float) -> float: return minf(t / 0.015, 1.0) * exp(-t / 0.035))
		b = _add(b, bub, rng.randf_range(0.08, 0.15), rng.randf_range(0.2, 0.4))
	return Synth.normalize(b, 0.5)


func _jump(_v: int) -> PackedFloat32Array:
	var w := Synth.bandpass(Synth.white(0.18, rng), func(t: float) -> float: return 500.0 + t * 6000.0, 1.0)
	w = Synth.shape(w, func(t: float, l: float) -> float: return sin(PI * t / l))
	return Synth.normalize(w, 0.3)


## A landing on the ground: a low, rounded thud with a soft swell instead of a knock, and
## a muffled step under it; everything above ~900 Hz is taken off so it is never sharp.
func _land(_v: int) -> PackedFloat32Array:
	var thud := Synth.env(Synth.lowpass(Synth.white(0.22, rng), 150.0), 0.012, 0.07)
	var b := Synth.mix(Synth.normalize(thud, 1.0), _step_dirt(0), 0.4)
	return Synth.normalize(Synth.lowpass(Synth.lowpass(b, 900.0), 900.0), 0.5)


## A landing in snow: a deep, soft whump that swells rather than knocks, and the snow
## settling round the feet a moment after.
func _land_snow(_v: int) -> PackedFloat32Array:
	var whump := Synth.lowpass(Synth.lowpass(Synth.white(0.4, rng), 120.0), 120.0)
	whump = Synth.shape(Synth.normalize(whump, 1.0), func(t: float, _l: float) -> float: return smoothstep(0.0, 0.03, t) * exp(-t / 0.08))
	var settle := _step_snow(0)
	return Synth.normalize(Synth.lowpass(Synth.mix(whump, settle, 0.7, 0.02), 1100.0), 0.55)


func _splash(_v: int) -> PackedFloat32Array:
	return _spray(0.7, rng.randf_range(600.0, 800.0))


## Thin ice cracking underfoot (Steps, WorldCells.thin_ice): a few sharp snaps close
## together and the twang of the ice sheet after them, a whistle falling in pitch.
func _ice_crack(_v: int) -> PackedFloat32Array:
	var length := 0.7
	var b := Synth.silence(length)
	var at := 0.0
	for i in rng.randi_range(3, 5):
		var snap := Synth.env(Synth.bandpass(Synth.white(0.05, rng), rng.randf_range(1800.0, 3200.0), 2.5), 0.0005, 0.008)
		b = Synth.mix(b, snap, rng.randf_range(0.5, 1.0), at)
		at += rng.randf_range(0.015, 0.06)
	var top := rng.randf_range(1600.0, 2200.0)
	var twang := Synth.tone(0.5, func(t: float) -> float: return lerpf(top, 380.0, minf(t / 0.35, 1.0)),
		[[1.0, 1.0, 0.12], [2.01, 0.3, 0.06]])
	twang = Synth.env(twang, 0.002, 0.14)
	b = Synth.mix(b, Synth.normalize(twang, 1.0), 0.35, at)
	return Synth.normalize(Synth.lowpass(b, 6000.0), 0.55)


## A tool breaking in the hand (Character.say on «[broke]»): the haft snapping with a dry
## crack and splinters after it, and the head dropping with a short dull clink.
func _tool_break(_v: int) -> PackedFloat32Array:
	var length := 0.6
	var b := Synth.silence(length)
	var crack := Synth.env(Synth.bandpass(Synth.white(0.08, rng), rng.randf_range(1100.0, 1500.0), 1.2), 0.0005, 0.018)
	b = Synth.mix(b, Synth.normalize(crack, 1.0), 1.0)
	var thump := Synth.env(Synth.lowpass(Synth.white(0.12, rng), 260.0), 0.001, 0.03)
	b = Synth.mix(b, Synth.normalize(thump, 1.0), 0.6)
	var at := 0.02
	for i in rng.randi_range(4, 7):
		var splinter := Synth.env(Synth.bandpass(Synth.white(0.03, rng), rng.randf_range(2200.0, 4200.0), 3.0), 0.0003, 0.006)
		b = Synth.mix(b, splinter, rng.randf_range(0.25, 0.6) * (1.0 - i * 0.1), at)
		at += rng.randf_range(0.012, 0.04)
	var f := rng.randf_range(900.0, 1200.0)
	var clink := Synth.tone(0.3, f, [[1.0, 1.0, 0.05], [2.4, 0.5, 0.03], [3.9, 0.25, 0.02]])
	var drop := rng.randf_range(0.26, 0.32)
	b = Synth.mix(b, Synth.normalize(Synth.env(clink, 0.001, 0.06), 1.0), 0.3, drop)
	var knock := Synth.env(Synth.lowpass(Synth.white(0.08, rng), 400.0), 0.001, 0.02)
	b = Synth.mix(b, Synth.normalize(knock, 1.0), 0.35, drop)
	return Synth.normalize(Synth.lowpass(b, 7000.0), 0.7)


# --- Work ------------------------------------------------------------------

## A knock on wood: a click and the wood's body ringing a moment at `hz`.
func _wood_hit(hz: float, ring: float) -> PackedFloat32Array:
	var body := Synth.tone(ring * 4.0, hz, [[1.0, 1.0, ring], [2.1, 0.6, ring * 0.6], [3.7, 0.35, ring * 0.35], [5.3, 0.2, ring * 0.2]])
	var click := Synth.env(Synth.bandpass(Synth.white(0.04, rng), 3000.0, 1.5), 0.0005, 0.005)
	var thunk := Synth.env(Synth.lowpass(Synth.white(0.1, rng), 200.0), 0.002, 0.025)
	var b := Synth.mix(Synth.normalize(body, 1.0), Synth.normalize(click, 1.0), 0.5)
	return Synth.normalize(Synth.mix(b, Synth.normalize(thunk, 1.0), 0.6), 0.75)


func _chop(_v: int) -> PackedFloat32Array:
	return _wood_hit(rng.randf_range(210.0, 280.0), 0.05)


func _knock(_v: int) -> PackedFloat32Array:
	return Synth.gain(_wood_hit(rng.randf_range(320.0, 420.0), 0.03), 0.8)


func _dig(_v: int) -> PackedFloat32Array:
	var thud := Synth.env(Synth.lowpass(Synth.white(0.3, rng), 500.0), 0.004, 0.06)
	var grit := Synth.env(Synth.grains(0.3, 300.0, 0.01, 1400.0, 1.0, rng, 1.5), 0.01, 0.09)
	var scrape := Synth.env(Synth.bandpass(Synth.white(0.3, rng), 2600.0, 6.0), 0.01, 0.05)
	var b := Synth.mix(Synth.normalize(thud, 1.0), Synth.normalize(grit, 1.0), 0.7)
	return Synth.normalize(Synth.mix(b, Synth.normalize(scrape, 1.0), 0.15), 0.7)


func _hit_stone(_v: int) -> PackedFloat32Array:
	var f := rng.randf_range(1500.0, 2100.0)
	var ping := Synth.tone(0.5, f, [[1.0, 1.0, 0.09], [1.73, 0.6, 0.06], [2.62, 0.4, 0.04], [3.9, 0.2, 0.02]])
	var click := Synth.env(Synth.highpass(Synth.white(0.05, rng), 2000.0), 0.0003, 0.004)
	var gravel := Synth.env(Synth.grains(0.3, 120.0, 0.008, 2500.0, 1.5, rng, 2.0), 0.02, 0.08)
	var b := Synth.mix(Synth.normalize(ping, 0.5), Synth.normalize(click, 1.0), 0.7)
	return Synth.normalize(Synth.mix(b, Synth.normalize(gravel, 1.0), 0.4), 0.7)


func _rustle(_v: int) -> PackedFloat32Array:
	var n := Synth.highpass(Synth.white(0.35, rng), 1800.0)
	var flutter := rng.randf_range(18.0, 30.0)
	n = Synth.shape(n, func(t: float, l: float) -> float: return sin(PI * t / l) * (0.5 + 0.5 * absf(sin(TAU * flutter * t))))
	var leaves := Synth.grains(0.35, 200.0, 0.006, 4000.0, 1.0, rng, 2.0)
	return Synth.normalize(Synth.mix(Synth.normalize(n, 1.0), Synth.normalize(leaves, 1.0), 0.5), 0.5)


## A blow taken on boards: a short hollow knock with the crack of the stroke over it.
func _shield_wood(_v: int) -> PackedFloat32Array:
	var hz := rng.randf_range(165.0, 200.0)
	var b := Synth.env(Synth.tone(0.3, hz, [[1.0, 1.0, 0.07], [2.3, 0.5, 0.04], [3.9, 0.25, 0.02]]), 0.001, 0.1)
	var crack := Synth.env(Synth.bandpass(Synth.white(0.1, rng), 1300.0, 1.0), 0.0005, 0.018)
	return Synth.fade(Synth.normalize(Synth.mix(Synth.normalize(b, 1.0), Synth.normalize(crack, 1.0), 0.5), 0.7))


## A blow taken on metal: the knock of the stroke and a plate's ringing, partials out of tune, soon over.
func _shield_metal(_v: int) -> PackedFloat32Array:
	var hz := rng.randf_range(520.0, 610.0)
	var b := Synth.env(Synth.tone(0.7, hz, [[1.0, 1.0, 0.16], [1.58, 0.6, 0.13], [2.41, 0.45, 0.1], [3.77, 0.25, 0.06], [5.2, 0.12, 0.03]]), 0.001, 0.3)
	var knock := Synth.env(Synth.lowpass(Synth.white(0.12, rng), 900.0), 0.0005, 0.03)
	return Synth.fade(Synth.normalize(Synth.mix(Synth.normalize(b, 1.0), Synth.normalize(knock, 1.0), 0.8), 0.6), 0.001, 0.1)


func _swish(_v: int) -> PackedFloat32Array:
	var up := rng.randf_range(2000.0, 3500.0)
	var w := Synth.bandpass(Synth.white(0.22, rng), func(t: float) -> float: return 400.0 + up * sin(PI * t / 0.22), 1.5)
	w = Synth.shape(w, func(t: float, l: float) -> float: return pow(sin(PI * t / l), 2.0))
	return Synth.normalize(w, 0.45)


## One notch of a draw, as a kitchen timer's dial is turned: a very soft, rounded, light tick, more a tap than a
## click (the user's picks 2026-12-21; the game plays it higher as the draw goes on, WeaponAim).
func _draw_tick(_v: int) -> PackedFloat32Array:
	var tip := Synth.env(Synth.tone(0.05, 1300.0, [[1.0, 1.0, 0.01]]), 0.003, 0.01)
	var tap := Synth.env(Synth.lowpass(Synth.white(0.04, rng), 1800.0), 0.002, 0.006)
	return Synth.normalize(Synth.lowpass(Synth.mix(Synth.normalize(tip, 1.0), Synth.normalize(tap, 1.0), 0.2), 2200.0), 0.2)


## A blow of a sword or a knife held on (WeaponAim.begin_blow): a gust of air gathering, rising as long as the
## strongest blow takes to gather (0.8 s), with a faint low hum of tension under it; stopped as the blow is struck
## (the user's picks 2026-12-21).
func _blow_charge(_v: int) -> PackedFloat32Array:
	var length := 1.1
	var rise := 0.8
	var gather := func(t: float, l: float) -> float: return clampf(t / 0.08, 0.0, 1.0) * clampf((l - t) / 0.2, 0.0, 1.0) \
		* (0.5 + 0.5 * minf(t / rise, 1.0))
	var air := Synth.bandpass(Synth.white(length, rng), func(t: float) -> float: return 500.0 + 1900.0 * t / length, 3.0)
	air = Synth.shape(air, gather)
	var hz := func(t: float) -> float: return 110.0 + 170.0 * pow(minf(t / rise, 1.0), 0.8)
	var hum := Synth.tone(length, hz, [[1.0, 1.0, 0.0], [2.0, 0.5, 0.0], [3.0, 0.33, 0.0], [4.0, 0.25, 0.0], [5.0, 0.2, 0.0], [6.0, 0.17, 0.0]])
	hum = Synth.lowpass(Synth.lowpass(hum, 900.0), 900.0)
	hum = Synth.shape(hum, func(t: float, l: float) -> float: var k := minf(t / rise, 1.0); return gather.call(t, l) \
		* (1.0 + 0.15 * k * sin(TAU * (6.0 + 10.0 * k) * t)))
	var b := Synth.mix(Synth.gain(Synth.normalize(air, 1.0), 0.94), Synth.normalize(hum, 1.0), 0.06)
	return Synth.normalize(b, 0.3)


## A bow let go: a short thwack of the string with a crisp snap on top, a little brighter than a draw's tick, no
## ringing tone (the user's picks 2026-12-21).
func _bow_loose(_v: int) -> PackedFloat32Array:
	var thwack := Synth.env(Synth.lowpass(Synth.white(0.08, rng), rng.randf_range(600.0, 800.0)), 0.001, 0.016)
	var snap := Synth.env(Synth.bandpass(Synth.white(0.03, rng), rng.randf_range(3200.0, 3800.0), 2.5), 0.0003, 0.005)
	return Synth.normalize(Synth.mix(Synth.normalize(thwack, 1.0), Synth.normalize(snap, 1.0), 0.7), 0.55)


## A shot flying past: a barely heard whistle with some air in it, falling as it passes (the user's picks 2026-12-21).
func _shot_fly(_v: int) -> PackedFloat32Array:
	var length := 0.3
	var hi := rng.randf_range(2300.0, 2500.0)
	var w := Synth.bandpass(Synth.white(length, rng), func(t: float) -> float: return hi - 800.0 * t / length, 4.5)
	w = Synth.shape(w, func(t: float, l: float) -> float: return pow(sin(PI * t / l), 2.0))
	return Synth.normalize(w, 0.06)


## A shot striking home: a soft, low thump with a hint of wood and a light rustle (the user's picks 2026-12-21,
## between a wooden thock and a dull thump).
func _shot_hit(_v: int) -> PackedFloat32Array:
	var length := 0.25
	var hz := rng.randf_range(100.0, 110.0)
	var wood := Synth.tone(length, func(t: float) -> float: return hz * (1.0 + 0.3 * exp(-t / 0.01)), [[1.0, 1.0, 0.05]])
	wood = Synth.env(wood, 0.001, 1000.0)
	var thump := Synth.env(Synth.lowpass(Synth.lowpass(Synth.white(length, rng), 280.0), 280.0), 0.0015, 0.03)
	var rustle := Synth.env(Synth.lowpass(Synth.white(length, rng), 2500.0), 0.002, 0.03)
	var b := Synth.mix(Synth.gain(wood, 0.35), Synth.gain(thump, 5.0))
	b = Synth.mix(b, rustle, 0.04)
	return Synth.normalize(Synth.lowpass(b, 600.0), 0.6)


## A shot that missed going into the ground: a quiet, short dull tick, lighter than a hit (the user's pick 2026-12-21).
func _shot_land(_v: int) -> PackedFloat32Array:
	var length := 0.12
	var tick := Synth.env(Synth.lowpass(Synth.lowpass(Synth.white(length, rng), rng.randf_range(900.0, 1100.0)), 1000.0), 0.0005, 0.012)
	var thud := Synth.env(Synth.lowpass(Synth.lowpass(Synth.white(length, rng), 250.0), 250.0), 0.001, 0.02)
	var b := Synth.mix(Synth.normalize(tick, 1.0), Synth.normalize(thud, 1.0), 0.6)
	return Synth.normalize(Synth.lowpass(b, 1400.0), 0.35)


func _mow(_v: int) -> PackedFloat32Array:
	var cut := Synth.env(Synth.grains(0.25, 500.0, 0.005, 3500.0, 1.0, rng, 1.3), 0.03, 0.06)
	return Synth.normalize(Synth.mix(_swish(0), Synth.normalize(cut, 1.0), 0.6), 0.55)


func _place(_v: int) -> PackedFloat32Array:
	var thud := Synth.env(Synth.lowpass(Synth.white(0.15, rng), rng.randf_range(250.0, 400.0)), 0.002, 0.03)
	var click := Synth.env(Synth.bandpass(Synth.white(0.03, rng), 1200.0, 1.5), 0.0005, 0.008)
	return Synth.normalize(Synth.mix(Synth.normalize(thud, 1.0), Synth.normalize(click, 1.0), 0.4), 0.6)


func _pickup(_v: int) -> PackedFloat32Array:
	var f := rng.randf_range(560.0, 680.0)
	var pop := Synth.tone(0.25, func(t: float) -> float: return f * (1.0 + minf(t / 0.05, 1.0) * 0.5), [[1.0, 1.0, 0.05], [2.0, 0.3, 0.03]])
	return Synth.normalize(Synth.env(pop, 0.003, 0.06), 0.4)


## A soft bell at `hz`, ringing `ring` seconds.
func _bell(hz: float, ring: float) -> PackedFloat32Array:
	return Synth.env(Synth.tone(ring * 4.0, hz, [[1.0, 1.0, ring], [2.0, 0.4, ring * 0.5], [3.01, 0.15, ring * 0.3], [4.2, 0.08, ring * 0.2]]), 0.003, ring * 2.0)


## A bronze bell struck once: a church bell's partials over its strike note (the hum an octave below, the minor third,
## the fifth, the nominal an octave above and the upper ones), each slightly out of tune and dying the faster the
## higher it is, the hum ringing longest; a dull knock of the clapper at the start and a slow beat in the hum.
func _bell_ring(_v: int) -> PackedFloat32Array:
	var hz := 392.0
	var parts := [[0.5, 0.9, 2.6], [1.0, 1.0, 1.6], [1.19, 0.55, 1.1], [1.5, 0.35, 0.9], [2.0, 0.6, 0.8],
		[2.51, 0.3, 0.5], [2.99, 0.22, 0.4], [4.07, 0.12, 0.25], [5.4, 0.06, 0.15]]
	var b := Synth.tone(5.0, hz, parts)
	var beat := Synth.tone(5.0, hz * 0.503, [[1.0, 0.25, 2.4]])
	b = Synth.mix(b, beat, 1.0)
	b = Synth.env(b, 0.002, 30.0)
	var knock := Synth.env(Synth.bandpass(Synth.white(0.08, rng), 1800.0, 2.0), 0.0005, 0.012)
	b = Synth.mix(Synth.normalize(b, 1.0), Synth.normalize(knock, 1.0), 0.25)
	return Synth.fade(Synth.normalize(b, 0.8), 0.001, 0.4)


## A singing bowl touched with its striker: the partials of a bowl (1, 2.71, 5.1, 8.1), each of two tones a hair apart, for no
## bowl is quite round, so it sings in slow waves; the low one rings on for long.
func _bowl_ring(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(9.0)
	for part: Array in [[1.0, 1.0, 4.2, 1.1], [2.71, 0.55, 2.6, 1.9], [5.1, 0.22, 1.2, 3.1], [8.1, 0.08, 0.5, 4.3]]:
		var hz: float = 261.6 * part[0]
		var two := Synth.tone(9.0, hz, [[1.0, 0.55, part[2]]])
		two = Synth.mix(two, Synth.tone(9.0, hz + part[3], [[1.0, 0.45, part[2] * 1.1]]))
		b = Synth.mix(b, two, part[1])
	b = Synth.env(b, 0.012, 30.0)
	var touch := Synth.env(Synth.bandpass(Synth.white(0.06, rng), 700.0, 1.4), 0.001, 0.012)
	b = Synth.mix(Synth.normalize(b, 1.0), Synth.normalize(touch, 1.0), 0.12)
	return Synth.fade(Synth.normalize(b, 0.7), 0.002, 1.5)


## A wind chime rung by a gust: two to four of its copper tubes struck by the clapper a moment apart, each a
## free bar's partials (1, 2.76, 5.4) tuned to a pentatonic note, ringing a few seconds, the higher ones shorter.
func _wind_chime(v: int) -> PackedFloat32Array:
	var notes := [1046.5, 1174.7, 1318.5, 1568.0, 1760.0, 2093.0]
	var b := Synth.silence(4.0)
	var at := 0.0
	for i in 2 + (v + rng.randi_range(0, 2)) % 3:
		var hz: float = notes[rng.randi_range(0, notes.size() - 1)] * rng.randf_range(0.995, 1.005)
		var ring := rng.randf_range(1.2, 2.0) * 1100.0 / hz
		var t := Synth.tone(3.0, hz, [[1.0, 1.0, ring], [2.76, 0.3, ring * 0.35], [5.4, 0.1, ring * 0.15]])
		t = Synth.env(t, 0.002, ring * 1.5)
		b = Synth.mix(b, Synth.normalize(t, 1.0), rng.randf_range(0.5, 1.0), at)
		at += rng.randf_range(0.12, 0.45)
	return Synth.fade(Synth.normalize(b, 0.5), 0.001, 0.5)


## A rubber ball struck: a dull hollow thump whose pitch falls, a short slap of the skin over it.
func _ball_kick(_v: int) -> PackedFloat32Array:
	var hz := rng.randf_range(118.0, 142.0)
	var fall := func(t: float) -> float: return hz * (1.0 + 0.9 * exp(-t * 38.0))
	var body := Synth.env(Synth.tone(0.32, fall, [[1.0, 1.0, 0.09], [2.3, 0.28, 0.035], [3.7, 0.1, 0.02]]), 0.002, 0.075)
	var slap := Synth.env(Synth.bandpass(Synth.white(0.1, rng), rng.randf_range(700.0, 950.0), 0.9), 0.001, 0.014)
	var b := Synth.mix(Synth.normalize(body, 1.0), Synth.normalize(slap, 1.0), 0.3)
	return Synth.fade(Synth.normalize(b, 0.7), 0.001, 0.06)


## A tall clock's stroke: a small hammer on a coiled gong, a low soft note with the uneven upper ones of a struck rod,
## ringing long, a slow beat in it, the hammer's felt at the start.
func _clock_strike(_v: int) -> PackedFloat32Array:
	var hz := 233.1
	var b := Synth.tone(4.2, hz, [[1.0, 1.0, 1.5], [2.0, 0.35, 0.9], [2.76, 0.4, 0.7], [5.4, 0.14, 0.3], [8.9, 0.05, 0.12]])
	b = Synth.mix(b, Synth.tone(4.2, hz * 1.006, [[1.0, 0.5, 1.4]]), 1.0)
	b = Synth.env(b, 0.004, 30.0)
	var felt := Synth.env(Synth.lowpass(Synth.white(0.08, rng), 500.0), 0.001, 0.018)
	b = Synth.mix(Synth.normalize(b, 1.0), Synth.normalize(felt, 1.0), 0.3)
	return Synth.fade(Synth.normalize(b, 0.55), 0.001, 0.6)


func _craft(_v: int) -> PackedFloat32Array:
	var b := Synth.mix(_bell(659.26, 0.25), _bell(987.77, 0.35), 0.8, 0.12)
	return Synth.normalize(b, 0.45)


func _eat(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.5)
	for bite in rng.randi_range(2, 3):
		var crunch := Synth.env(Synth.grains(0.12, 400.0, 0.006, rng.randf_range(1200.0, 2000.0), 1.0, rng, 1.5), 0.005, 0.03)
		b = _add(b, crunch, 1.0, bite * rng.randf_range(0.14, 0.2))
	return Synth.normalize(b, 0.5)


## A whistle with the lips that calls one's animals (the gesture «Whistle»), three turns of it: notes that slide, nearly
## pure, a little breath round them.
func _whistle(v: int) -> PackedFloat32Array:
	# A note: [seconds, its pitch at the start, two fifths in and at the end (Hz), level].
	var notes: Array = [
		[[0.15, 1450.0, 1900.0, 2350.0, 0.8], [0.15, 1450.0, 1900.0, 2350.0, 0.85], [0.46, 1600.0, 2480.0, 1980.0, 1.0]],
		[[0.32, 2300.0, 1950.0, 1620.0, 0.85], [0.44, 1700.0, 2250.0, 2620.0, 1.0]],
		[[0.1, 1950.0, 2200.0, 2300.0, 0.75], [0.1, 1950.0, 2200.0, 2300.0, 0.8], [0.1, 1950.0, 2200.0, 2300.0, 0.85], [0.5, 2150.0, 2560.0, 1750.0, 1.0]],
	][v]
	var b := Synth.silence(0.1)
	var t := 0.0
	for n: Array in notes:
		var d: float = n[0] * rng.randf_range(0.96, 1.05)
		var hz := func(x: float) -> float:
			var at := x / d
			var f: float = lerpf(n[1], n[2], smoothstep(0.0, 0.4, at)) if at < 0.4 else lerpf(n[2], n[3], smoothstep(0.4, 1.0, at))
			return f * (1.0 + 0.006 * sin(TAU * 7.0 * x))
		var tone := Synth.tone(d, hz, [[1.0, 1.0, 0.0], [2.0, 0.07, 0.0], [3.0, 0.02, 0.0]])
		var breath := Synth.normalize(Synth.bandpass(Synth.white(d, rng), hz, 6.0), 0.12)
		var note := Synth.shape(Synth.mix(tone, breath), func(x: float, l: float) -> float:
			return smoothstep(0.0, 0.025, x) * smoothstep(l, l - 0.06, x) * (0.92 + 0.08 * sin(TAU * 7.0 * x + 1.0)))
		b = _add(b, note, n[4], t)
		t += d + 0.045
	return Synth.normalize(b, 0.5)


func _ignite(_v: int) -> PackedFloat32Array:
	var whoosh := Synth.bandpass(Synth.white(0.8, rng), func(t: float) -> float: return 300.0 + t * 1500.0, 0.8)
	whoosh = Synth.shape(whoosh, func(t: float, l: float) -> float: return minf(t / 0.15, 1.0) * exp(-t * 3.0))
	var crackle := Synth.env(Synth.grains(0.8, 50.0, 0.004, 2600.0, 0.8, rng, 3.0), 0.1, 0.4)
	return Synth.normalize(Synth.mix(Synth.normalize(whoosh, 1.0), Synth.normalize(crackle, 1.0), 0.7), 0.6)


# --- The interface -----------------------------------------------------------

func _tick(hz: float, length: float) -> PackedFloat32Array:
	var t := Synth.env(Synth.tone(length * 4.0, hz, [[1.0, 1.0, 0.0], [2.7, 0.3, 0.0]]), 0.001, length)
	return Synth.normalize(t, 0.35)


func _click(_v: int) -> PackedFloat32Array:
	return _tick(1600.0, 0.012)


func _tab(_v: int) -> PackedFloat32Array:
	return Synth.gain(_tick(1100.0, 0.015), 0.8)


func _open(_v: int) -> PackedFloat32Array:
	var b := Synth.mix(_wood_hit(330.0, 0.025), _wood_hit(440.0, 0.025), 0.8, 0.06)
	return Synth.normalize(b, 0.35)


func _close(_v: int) -> PackedFloat32Array:
	var b := Synth.mix(_wood_hit(440.0, 0.025), _wood_hit(330.0, 0.025), 0.8, 0.06)
	return Synth.normalize(b, 0.35)


## A call «Сюда» of the team: two soft glassy notes a fifth apart, the second higher and a little
## longer (a «here!»), quiet and short beside the bell (_bell_ring).
func _call_here(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.9)
	var notes := [[783.99, 0.18], [1174.66, 0.35]]
	for i in notes.size():
		var n := Synth.tone(0.8, notes[i][0], [[1.0, 1.0, 1.6], [2.0, 0.18, 0.8], [3.0, 0.05, 0.5]])
		n = Synth.env(n, 0.006, notes[i][1])
		b = Synth.mix(b, n, 0.8 if i == 0 else 1.0, i * 0.13)
	return Synth.fade(Synth.normalize(b, 0.4), 0.002, 0.15)


## A skill's new level: four soft bell notes rising (C, E, G, C), the last held.
func _level_up(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(1.8)
	var notes := [523.25, 659.25, 783.99, 1046.5]
	for i in notes.size():
		var n := Synth.tone(1.8 - i * 0.09, notes[i], [[1.0, 1.0, 1.4], [2.0, 0.3, 0.7], [3.0, 0.08, 0.4], [4.07, 0.04, 0.25]])
		n = Synth.env(n, 0.004, 0.45 if i < notes.size() - 1 else 1.0)
		b = Synth.mix(b, n, 0.8 if i < notes.size() - 1 else 1.0, i * 0.09)
	return Synth.fade(Synth.normalize(b, 0.5), 0.002, 0.2)


## Another player asks (AskList: an invitation, an asking to trade): two soft knocks on wood, as on a
## door, then a quiet bell, a third over the knocks' note; shorter and softer than the call «Сюда».
func _ask(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.9)
	b = Synth.mix(b, _wood_hit(392.0, 0.03), 0.7, 0.0)
	b = Synth.mix(b, _wood_hit(392.0, 0.03), 0.6, 0.14)
	b = Synth.mix(b, _bell(987.77, 0.45), 0.45, 0.3)
	return Synth.fade(Synth.normalize(b, 0.32), 0.002, 0.2)


## A place discovered (Places): two soft bells a fourth apart, G then C, and a faint shimmer, quiet.
func _discovery(_v: int) -> PackedFloat32Array:
	var b := Synth.mix(_bell(783.99, 0.5), _bell(1046.5, 0.6), 0.75, 0.16)
	var shimmer := Synth.shape(Synth.grains(1.4, 24.0, 0.01, 5500.0, 2.0, rng, 3.0),
		func(t: float, l: float) -> float: return minf(t / 0.3, 1.0) * (1.0 - t / l))
	b = Synth.mix(b, Synth.normalize(shimmer, 0.1), 1.0, 0.12)
	return Synth.fade(Synth.normalize(b, 0.35), 0.002, 0.4)


# --- A duel -------------------------------------------------------------------

## A number of a duel's countdown: a big low drum struck hard, its skin dropping in pitch, a dry slap on top.
func _duel_count(_v: int) -> PackedFloat32Array:
	var f := func(t: float) -> float: return 70.0 + 75.0 * exp(-t / 0.05)
	var b := Synth.env(Synth.tone(0.7, f, [[1.0, 1.0, 0.0], [1.6, 0.35, 0.1], [2.3, 0.12, 0.05]]), 0.002, 0.22)
	var slap := Synth.env(Synth.lowpass(Synth.white(0.12, rng), 1400.0), 0.0005, 0.018)
	b = Synth.mix(Synth.normalize(b, 1.0), Synth.normalize(slap, 0.6))
	return Synth.fade(Synth.normalize(b, 0.8), 0.001, 0.08)


## «Бой!»: the drum struck once more with a gong over it, its bronze partials out of tune with each other,
## the low ones ringing longest, and a hiss of the metal at the strike.
func _duel_fight(_v: int) -> PackedFloat32Array:
	var gong := Synth.tone(2.2, 196.0, [[1.0, 1.0, 1.1], [1.47, 0.7, 0.8], [2.09, 0.55, 0.6], [2.76, 0.4, 0.45],
		[3.43, 0.3, 0.35], [4.21, 0.2, 0.25], [0.51, 0.5, 1.4]])
	gong = Synth.env(gong, 0.004, 8.0)
	var hiss := Synth.env(Synth.highpass(Synth.white(0.6, rng), 3000.0), 0.001, 0.12)
	var b := Synth.mix(Synth.normalize(gong, 1.0), Synth.normalize(hiss, 0.25))
	b = Synth.mix(b, Synth.normalize(_duel_count(0), 0.9), 0.9)
	return Synth.fade(Synth.normalize(b, 0.85), 0.001, 0.3)


## A duel won: a short bright call rising, G C E and the high G held, as of a horn.
func _duel_won(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(1.5)
	var notes := [[392.0, 0.1], [523.25, 0.1], [659.25, 0.1], [783.99, 0.7]]
	for i in notes.size():
		var n := Synth.tone(0.9, notes[i][0], [[1.0, 1.0, 0.0], [2.0, 0.5, 0.0], [3.0, 0.3, 0.0], [4.0, 0.15, 0.0], [5.0, 0.08, 0.0]])
		n = Synth.env(n, 0.012, notes[i][1] * 1.4)
		b = Synth.mix(b, n, 0.75 if i < notes.size() - 1 else 1.0, i * 0.11)
	return Synth.fade(Synth.normalize(b, 0.5), 0.002, 0.25)


## A duel lost (or drawn): two soft low notes falling, E then C, over a faint drum.
func _duel_lost(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(1.4)
	var notes := [[329.63, 0.25], [261.63, 0.6]]
	for i in notes.size():
		var n := Synth.tone(1.0, notes[i][0], [[1.0, 1.0, 0.0], [2.0, 0.3, 0.3], [3.0, 0.1, 0.2]])
		n = Synth.env(n, 0.02, notes[i][1])
		b = Synth.mix(b, n, 1.0, i * 0.22)
	b = Synth.mix(Synth.normalize(b, 1.0), Synth.normalize(_duel_count(0), 0.4), 1.0, 0.22)
	return Synth.fade(Synth.normalize(b, 0.4), 0.002, 0.25)


# --- A collectible card --------------------------------------------------------

## A part of a card or a whole one lands: a scrap of paper, a sheet of it, a plate of copper, of silver, of gold; the
## richer the metal the clearer it rings and the longer.
func _card_lands(v: int) -> PackedFloat32Array:
	if v < 2:
		var pat := Synth.env(Synth.bandpass(Synth.white(0.16, rng), 1500.0 if v == 0 else 900.0, 0.9), 0.002, 0.022 if v == 0 else 0.035)
		var rustle := Synth.env(Synth.grains(0.22, 160.0, 0.004, 4200.0 if v == 0 else 3000.0, 1.4, rng, 2.0), 0.01, 0.06)
		var b := Synth.mix(Synth.normalize(pat, 0.8), Synth.normalize(rustle, 0.35))
		return Synth.fade(Synth.normalize(b, 0.4), 0.001, 0.04)
	var hz: float = [622.25, 1174.66, 880.0][v - 2]
	var ring: float = [0.07, 0.24, 0.42][v - 2]
	# A free plate's partials, out of tune with one another.
	var b := Synth.env(Synth.tone(ring * 5.0, hz, [[1.0, 1.0, ring], [2.76, 0.5, ring * 0.6], [1.51, 0.3, ring * 0.7], [5.4, 0.2, ring * 0.3]]), 0.001, ring * 2.0)
	var knock := Synth.env(Synth.bandpass(Synth.white(0.05, rng), 2600.0, 1.2), 0.0005, 0.008)
	b = Synth.mix(Synth.normalize(b, 0.8), Synth.normalize(knock, 0.5))
	return Synth.fade(Synth.normalize(b, 0.38), 0.001, 0.06)


## They gather: a breath of air that rises and grows, a tone climbing two octaves under it that beats faster and faster,
## a glitter coming up; it breaks off where the burst takes over.
func _card_gather(_v: int) -> PackedFloat32Array:
	var length := 1.75
	var up := func(t: float) -> float: return pow(t / length, 1.9)
	var air := Synth.bandpass(Synth.white(length, rng), func(t: float) -> float: return 280.0 + 3400.0 * up.call(t), 1.6)
	air = Synth.shape(air, func(t: float, _l: float) -> float: return 0.08 + 0.92 * up.call(t))
	var beat := [0.0]
	var tone := Synth.tone(length, func(t: float) -> float: return 146.83 * pow(2.0, 2.0 * up.call(t)), [[1.0, 1.0, 0.0], [1.5, 0.5, 0.0], [2.0, 0.35, 0.0], [3.0, 0.12, 0.0]])
	tone = Synth.shape(tone, func(t: float, _l: float) -> float:
		beat[0] += TAU * (5.0 + 22.0 * up.call(t)) / Synth.RATE
		return (0.1 + 0.9 * up.call(t)) * (0.65 + 0.35 * sin(beat[0])))
	var glitter := Synth.shape(Synth.grains(length, 60.0, 0.008, 6000.0, 2.0, rng, 3.0), func(t: float, _l: float) -> float: return up.call(t))
	var b := Synth.mix(Synth.normalize(air, 0.7), Synth.normalize(tone, 0.55))
	b = Synth.mix(b, Synth.normalize(glitter, 0.3))
	return Synth.fade(Synth.normalize(b, 0.42), 0.02, 0.03)


## The burst of the new card: a deep thump, the air driven out, and bells over it, the more of them and the higher the
## richer the card: a sketch has two soft ones and a leaf of paper turned, a gem runs up three octaves in a rain of glitter.
func _card_made(v: int) -> PackedFloat32Array:
	var chords := [[523.25, 783.99], [392.0, 523.25, 659.25], [523.25, 659.25, 783.99, 1046.5],
		[392.0, 523.25, 659.25, 783.99, 1046.5, 1318.5], [523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98, 2093.0, 2637.0]]
	var notes: Array = chords[v]
	var length: float = [1.1, 1.6, 2.0, 2.6, 3.4][v]
	var b := Synth.silence(length)
	var drop := func(t: float) -> float: return 42.0 + (70.0 + 14.0 * v) * exp(-t / 0.06)
	var thump := Synth.env(Synth.tone(0.9, drop, [[1.0, 1.0, 0.0], [2.0, 0.25, 0.1]]), 0.002, 0.10 + 0.05 * v)
	b = Synth.mix(b, Synth.normalize(thump, 0.35 + 0.13 * v))
	var out := Synth.bandpass(Synth.white(0.9, rng), func(t: float) -> float: return 500.0 + 4200.0 * exp(-t / 0.16), 0.8)
	b = Synth.mix(b, Synth.normalize(Synth.env(out, 0.003, 0.07 + 0.045 * v), 0.3 + 0.05 * v))
	if v == 0:
		var leaf := Synth.shape(Synth.bandpass(Synth.white(0.3, rng), func(t: float) -> float: return 1400.0 + 9000.0 * t, 1.1),
			func(t: float, l: float) -> float: return sin(PI * t / l))
		b = Synth.mix(b, Synth.normalize(leaf, 0.3), 1.0, 0.05)
	for i in notes.size():
		var last := i == notes.size() - 1
		var n := _bell(notes[i], (0.34 + 0.07 * v) * (1.25 if last else 1.0))
		b = Synth.mix(b, Synth.normalize(n, (0.5 if last else 0.36) * (1.0 - 0.03 * i)), 1.0, 0.02 + i * (0.085 if v < 4 else 0.075))
	if v >= 2:
		var rain := Synth.shape(Synth.grains(length - 0.2, [0.0, 0.0, 22.0, 34.0, 60.0][v], 0.012, 6200.0, 2.2, rng, 3.0),
			func(t: float, l: float) -> float: return minf(t / 0.15, 1.0) * pow(1.0 - t / l, 1.5))
		b = Synth.mix(b, Synth.normalize(rain, 0.10 + 0.05 * (v - 2)), 1.0, 0.1)
	if v == 4:
		# A second run of the bells, softer, as if from farther away.
		for i in 5:
			b = Synth.mix(b, Synth.normalize(_bell(notes[7 - i] * 1.0, 0.5), 0.13), 1.0, 0.95 + i * 0.12)
	return Synth.fade(Synth.normalize(b.slice(0, Synth.frames(length)), 0.5 + 0.05 * v), 0.001, 0.35)


## A card put away (CardViewer) flies off, turning over: a breath as it is drawn back, then the air it cuts, louder and
## higher the faster it goes, beating as its edge and its face go by; it breaks off where the card lands.
func _card_off(_v: int) -> PackedFloat32Array:
	var length := 0.74
	var fast := func(t: float) -> float: return clampf((t / length - 0.2) / 0.7, 0.0, 1.0)
	var way := func(t: float, _l: float) -> float:
		var back := 0.2 * sin(PI * clampf(t / (length * 0.36), 0.0, 1.0))
		return back + pow(fast.call(t), 1.25) * (0.7 + 0.3 * cos(TAU * 2.0 * t / length))
	var air := Synth.shape(Synth.bandpass(Synth.white(length, rng), func(t: float) -> float: return 520.0 + 2100.0 * fast.call(t), 1.2), way)
	var low := Synth.shape(Synth.bandpass(Synth.white(length, rng), func(t: float) -> float: return 240.0 + 420.0 * fast.call(t), 0.9), way)
	var b := Synth.mix(Synth.normalize(air, 0.7), Synth.normalize(low, 0.5))
	return Synth.fade(Synth.normalize(b, 0.42), 0.01, 0.06)


# --- A death ------------------------------------------------------------------

## The moment of death: a soft low thump and a falling breath.
func _death(_v: int) -> PackedFloat32Array:
	var thump := Synth.env(Synth.tone(1.2, func(t: float) -> float: return 90.0 - 35.0 * minf(t / 0.8, 1.0),
		[[1.0, 1.0, 0.5], [2.0, 0.3, 0.2]]), 0.01, 0.35)
	var breath := Synth.lowpass(Synth.bandpass(Synth.white(1.6, rng), func(t: float) -> float: return 900.0 - 500.0 * t / 1.6, 0.7), 2500.0)
	breath = Synth.shape(breath, func(t: float, l: float) -> float: return minf(t / 0.25, 1.0) * pow(1.0 - t / l, 2.0))
	var b := Synth.mix(Synth.normalize(thump, 1.0), Synth.normalize(breath, 0.35), 1.0, 0.05)
	return Synth.fade(Synth.normalize(b, 0.55), 0.002, 0.3)


## A small light rising: two soft bells, the second higher, and a shimmer.
func _death_light(_v: int) -> PackedFloat32Array:
	var b := Synth.mix(_bell(659.26, 0.6), _bell(987.77, 0.7), 0.7, 0.35)
	b = Synth.mix(b, _bell(1318.5, 0.5), 0.35, 0.8)
	var shimmer := Synth.shape(Synth.grains(2.5, 30.0, 0.01, 6000.0, 2.0, rng, 3.0),
		func(t: float, l: float) -> float: return minf(t / 0.5, 1.0) * (1.0 - t / l))
	b = Synth.mix(b, Synth.normalize(shimmer, 0.15), 1.0, 0.2)
	return Synth.fade(Synth.normalize(b, 0.45), 0.002, 0.5)


## Dust blown away: an airy rising hiss and fine sparkles.
func _death_dust(_v: int) -> PackedFloat32Array:
	var air := Synth.bandpass(Synth.white(2.6, rng), func(t: float) -> float: return 1500.0 + 2500.0 * t / 2.6, 1.2)
	air = Synth.shape(air, func(t: float, l: float) -> float: return sin(PI * t / l) * 0.8)
	var sparks := Synth.shape(Synth.grains(2.6, 45.0, 0.008, 7000.0, 2.5, rng, 3.0),
		func(t: float, l: float) -> float: return 1.0 - t / l)
	var b := Synth.mix(Synth.normalize(air, 0.6), Synth.normalize(sparks, 0.35))
	return Synth.fade(Synth.normalize(b, 0.35), 0.01, 0.4)


## An old photograph: three music-box notes falling, with the crackle of an old record.
func _death_sepia(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(2.8)
	var notes := [880.0, 698.46, 587.33]
	for i in notes.size():
		var n := Synth.tone(1.8, notes[i], [[1.0, 1.0, 0.7], [3.0, 0.25, 0.2], [5.2, 0.08, 0.1]])
		b = _add(b, Synth.env(n, 0.002, 0.5), 0.7, i * 0.5)
	var crackle := Synth.grains(2.8, 25.0, 0.003, 3000.0, 1.0, rng, 4.0)
	b = Synth.mix(Synth.normalize(b, 1.0), Synth.normalize(Synth.lowpass(crackle, 5000.0), 0.15))
	return Synth.fade(Synth.normalize(b, 0.4), 0.002, 0.4)


## Flowers coming up: soft plucks rising in a pentatonic run.
func _death_flowers(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(3.0)
	var notes := [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5]
	for i in notes.size():
		var n := Synth.lowpass(Synth.pluck(notes[i], 1.4, 0.5, rng), 3500.0)
		b = _add(b, Synth.env(n, 0.003, 0.5), 0.8 - i * 0.07, i * 0.28 + rng.randf_range(0.0, 0.05))
	return Synth.fade(Synth.normalize(b, 0.4), 0.002, 0.4)


## A ghost rising: a breathy tone sliding up with a slow tremble.
func _death_ghost(_v: int) -> PackedFloat32Array:
	var tone := Synth.tone(3.0, func(t: float) -> float: return 330.0 + 160.0 * t / 3.0 + 6.0 * sin(TAU * 5.0 * t),
		[[1.0, 1.0, 0.0], [2.0, 0.2, 0.0], [3.0, 0.05, 0.0]])
	var breath := Synth.bandpass(Synth.white(3.0, rng), func(t: float) -> float: return 700.0 + 300.0 * t, 1.5)
	var b := Synth.mix(Synth.normalize(tone, 1.0), Synth.normalize(breath, 0.6))
	b = Synth.shape(b, func(t: float, l: float) -> float: return sin(PI * t / l) * (0.7 + 0.3 * sin(TAU * 0.8 * t)))
	return Synth.fade(Synth.normalize(b, 0.3), 0.01, 0.4)


## Rings on water: a singing bowl struck once, its two close tones beating.
func _death_rings(_v: int) -> PackedFloat32Array:
	var a := Synth.tone(4.0, 220.0, [[1.0, 1.0, 2.2], [2.76, 0.4, 1.2], [5.4, 0.15, 0.6]])
	var b := Synth.tone(4.0, 221.6, [[1.0, 0.8, 2.0], [2.76, 0.3, 1.0]])
	var bowl := Synth.env(Synth.mix(a, b), 0.004, 1.6)
	return Synth.fade(Synth.normalize(bowl, 0.45), 0.002, 0.6)


## Night falling: a low soft chord swelling and dying away.
func _death_night(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(3.5)
	for f: float in [98.0, 146.83, 196.0, 293.66]:
		b = Synth.mix(b, Synth.tone(3.5, f + rng.randf_range(-0.4, 0.4), [[1.0, 1.0, 0.0], [2.0, 0.15, 0.0]]), 0.5)
	b = Synth.lowpass(b, 1200.0)
	b = Synth.shape(b, func(t: float, l: float) -> float: return minf(t / 1.0, 1.0) * pow(1.0 - t / l, 1.5))
	return Synth.fade(Synth.normalize(b, 0.35), 0.01, 0.5)


## Moths: soft flutters of wings and a high twinkle.
func _death_moths(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(2.8)
	for i in 6:
		var flap := Synth.bandpass(Synth.white(0.35, rng), rng.randf_range(1800.0, 2600.0), 1.0)
		var rate := rng.randf_range(18.0, 26.0)
		flap = Synth.shape(flap, func(t: float, l: float) -> float: return absf(sin(PI * rate * t)) * sin(PI * t / l))
		b = _add(b, flap, rng.randf_range(0.5, 1.0), 0.2 + i * 0.35)
	b = Synth.mix(Synth.normalize(b, 1.0), _bell(1567.98, 0.4), 0.25, 0.4)
	return Synth.fade(Synth.normalize(b, 0.3), 0.002, 0.4)


## Leaves falling: dry rustles here and there.
func _death_leaves(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(3.0)
	for i in 9:
		var r := Synth.bandpass(Synth.white(0.25, rng), rng.randf_range(2500.0, 4500.0), 0.8)
		r = Synth.env(r, 0.02, 0.07)
		b = _add(b, r, rng.randf_range(0.3, 1.0), rng.randf_range(0.1, 2.6))
	return Synth.fade(Synth.normalize(b, 0.3), 0.002, 0.3)


## Snow: a hush of wind and a few tiny bells far off.
func _death_snow(_v: int) -> PackedFloat32Array:
	var air := Synth.lowpass(Synth.highpass(Synth.white(3.5, rng), 600.0), 3000.0)
	air = Synth.shape(air, func(t: float, l: float) -> float: return sin(PI * t / l))
	var b := Synth.normalize(air, 0.35)
	for i in 4:
		b = Synth.mix(b, _bell([1760.0, 2093.0, 2349.3, 2637.0][i], 0.35), 0.12, 0.4 + i * 0.6 + rng.randf_range(0.0, 0.2))
	return Synth.fade(Synth.normalize(b, 0.3), 0.01, 0.5)


## Stars coming out: high bells one by one, as the stars light.
func _death_stars(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(3.2)
	var notes := [1318.5, 1567.98, 1760.0, 2093.0, 1760.0, 2349.3, 2637.0, 3135.96]
	for i in notes.size():
		b = _add(b, _bell(notes[i], 0.45), 0.6, 0.3 + i * 0.18)
	return Synth.fade(Synth.normalize(b, 0.3), 0.002, 0.6)


## Fog: a low slow whoosh, falling.
func _death_fog(_v: int) -> PackedFloat32Array:
	var b := Synth.bandpass(Synth.brown(3.5, rng), func(t: float) -> float: return 500.0 - 300.0 * t / 3.5, 0.6)
	b = Synth.shape(b, func(t: float, l: float) -> float: return sin(PI * t / l))
	return Synth.fade(Synth.normalize(b, 0.4), 0.01, 0.5)


# --- Animals -----------------------------------------------------------------

## A voice: harmonics of a pitch that moves by `hz(t)`, its brightness `bright` (how
## much of the higher harmonics), a share of breath `noise`, shaped by `amp(t, l)`.
func _voice(seconds: float, hz: Callable, bright: float, noise: float, amp: Callable) -> PackedFloat32Array:
	var harm := []
	for h in range(1, 8):
		harm.append([float(h), pow(bright, h - 1), 0.0])
	var v := Synth.tone(seconds, hz, harm)
	var breath := Synth.bandpass(Synth.white(seconds, rng), 1200.0, 0.8)
	v = Synth.mix(Synth.normalize(v, 1.0), Synth.normalize(breath, 1.0), noise)
	return Synth.shape(v, amp)


func _rabbit(_v: int) -> PackedFloat32Array:
	var f := rng.randf_range(1800.0, 2400.0)
	var d := rng.randf_range(0.07, 0.11)
	var b := _voice(d, func(t: float) -> float: return f + 300.0 * sin(TAU * 40.0 * t), 0.2, 0.1,
		func(t: float, l: float) -> float: return sin(PI * t / l))
	return Synth.normalize(b, 0.4)


func _squirrel(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.7)
	var t := 0.0
	while t < 0.6:
		var f := rng.randf_range(2800.0, 3600.0)
		var chirp := _voice(0.03, func(x: float) -> float: return f * (1.0 - x * 5.0), 0.3, 0.3,
			func(x: float, l: float) -> float: return sin(PI * x / l))
		b = _add(b, chirp, rng.randf_range(0.6, 1.0), t)
		t += rng.randf_range(0.06, 0.1)
	return Synth.normalize(b, 0.45)


func _cat(_v: int) -> PackedFloat32Array:
	var d := rng.randf_range(0.5, 0.75)
	var f0 := rng.randf_range(420.0, 520.0)
	var b := _voice(d, func(t: float) -> float:
		var x := t / d
		return f0 * (1.0 + 0.5 * sin(PI * minf(x * 1.4, 1.0)) - 0.15 * x), 0.55, 0.05,
		func(t: float, l: float) -> float: return sin(PI * t / l) * (0.6 + 0.4 * sin(PI * t / l)))
	# "Me-ow": the mouth opens and closes, a band that moves.
	b = Synth.bandpass(b, func(t: float) -> float: return 800.0 + 1400.0 * sin(PI * clampf(t / d, 0.0, 1.0)), 0.9)
	return Synth.normalize(b, 0.5)


func _deer(_v: int) -> PackedFloat32Array:
	var d := rng.randf_range(0.2, 0.3)
	var f := rng.randf_range(280.0, 360.0)
	var b := _voice(d, func(t: float) -> float: return f * (1.0 - 0.3 * t / d), 0.6, 0.5,
		func(t: float, l: float) -> float: return minf(t / 0.01, 1.0) * exp(-t / (l * 0.4)))
	return Synth.normalize(Synth.lowpass(b, 2500.0), 0.55)


func _wolf_howl(_v: int) -> PackedFloat32Array:
	var d := rng.randf_range(2.2, 3.0)
	var lo := rng.randf_range(330.0, 380.0)
	var hi := lo * rng.randf_range(1.5, 1.8)
	var b := _voice(d, func(t: float) -> float:
		var x := t / d
		var f := lerpf(lo, hi, smoothstep(0.0, 0.25, x)) * (1.0 - 0.2 * smoothstep(0.6, 1.0, x))
		return f * (1.0 + 0.012 * sin(TAU * 5.0 * t) * smoothstep(0.2, 0.4, x)), 0.35, 0.04,
		func(t: float, l: float) -> float: return smoothstep(0.0, 0.3, t) * smoothstep(l, l * 0.7, t))
	return Synth.normalize(Synth.lowpass(b, 3000.0), 0.6)


func _wolf_growl(_v: int) -> PackedFloat32Array:
	var d := rng.randf_range(0.7, 1.0)
	var f := rng.randf_range(80.0, 110.0)
	var b := _voice(d, func(t: float) -> float: return f * (1.0 + 0.1 * sin(TAU * 3.0 * t)), 0.8, 0.6,
		func(t: float, l: float) -> float: return sin(PI * t / l) * (0.6 + 0.4 * sin(TAU * 28.0 * t)))
	return Synth.normalize(Synth.lowpass(b, 1500.0), 0.6)


func _sparrow(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.05)
	var t := 0.0
	for n in rng.randi_range(1, 3):
		var f := rng.randf_range(3800.0, 4600.0)
		var d := rng.randf_range(0.04, 0.07)
		var chirp := Synth.tone(d, func(x: float) -> float: return f * (1.0 + 0.4 * sin(PI * x / d)), [[1.0, 1.0, 0.0], [2.0, 0.2, 0.0]])
		chirp = Synth.shape(chirp, func(x: float, l: float) -> float: return sin(PI * x / l))
		b = _add(b, chirp, 1.0, t)
		t += d + rng.randf_range(0.03, 0.08)
	return Synth.normalize(b, 0.5)


## A fox's bark: two or three short hoarse yaps.
func _fox(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.1)
	var t := 0.0
	for n in rng.randi_range(2, 3):
		var f := rng.randf_range(700.0, 900.0)
		var d := rng.randf_range(0.08, 0.12)
		var yap := _voice(d, func(x: float) -> float: return f * (1.0 + 0.4 * sin(PI * x / d)), 0.6, 0.5,
			func(x: float, l: float) -> float: return minf(x / 0.01, 1.0) * exp(-x / (l * 0.35)))
		b = _add(b, yap, 1.0, t)
		t += d + rng.randf_range(0.12, 0.2)
	return Synth.normalize(Synth.lowpass(b, 3500.0), 0.5)


## A boar's grunt: low, rough, with a snort of breath.
func _boar(_v: int) -> PackedFloat32Array:
	var d := rng.randf_range(0.25, 0.4)
	var f := rng.randf_range(90.0, 130.0)
	var b := _voice(d, func(t: float) -> float: return f * (1.0 + 0.15 * sin(TAU * 22.0 * t)), 0.75, 0.7,
		func(t: float, l: float) -> float: return minf(t / 0.02, 1.0) * sin(PI * t / l))
	return Synth.normalize(Synth.lowpass(b, 1200.0), 0.6)


## A bear's roar: a long low growl that rises, then falls.
func _bear(_v: int) -> PackedFloat32Array:
	var d := rng.randf_range(1.0, 1.4)
	var f := rng.randf_range(70.0, 95.0)
	var b := _voice(d, func(t: float) -> float:
		var x := t / d
		return f * (1.0 + 0.5 * sin(PI * minf(x * 1.3, 1.0))) * (1.0 + 0.05 * sin(TAU * 24.0 * t)), 0.85, 0.5,
		func(t: float, l: float) -> float: return smoothstep(0.0, 0.15, t) * smoothstep(l, l * 0.6, t))
	return Synth.normalize(Synth.lowpass(b, 1400.0), 0.7)


## A hedgehog's snuffle: a few quick puffs of breath.
func _hedgehog(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.1)
	var t := 0.0
	for n in rng.randi_range(3, 5):
		var d := rng.randf_range(0.04, 0.07)
		var puff := Synth.env(Synth.bandpass(Synth.white(d, rng), rng.randf_range(900.0, 1400.0), 1.2), 0.005, d * 0.6)
		b = _add(b, puff, 1.0, t)
		t += d + rng.randf_range(0.05, 0.1)
	return Synth.normalize(b, 0.35)


## A crow's caw: hoarse and flat, one to three.
func _crow(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.1)
	var t := 0.0
	for n in rng.randi_range(1, 3):
		var d := rng.randf_range(0.18, 0.26)
		var f := rng.randf_range(560.0, 680.0)
		var caw := _voice(d, func(x: float) -> float: return f * (1.0 - 0.15 * x / d), 0.8, 0.6,
			func(x: float, l: float) -> float: return minf(x / 0.015, 1.0) * smoothstep(l, l * 0.5, x))
		caw = Synth.bandpass(caw, 1500.0, 0.6)
		b = _add(b, caw, 1.0, t)
		t += d + rng.randf_range(0.15, 0.3)
	return Synth.normalize(b, 0.5)


## A duck's quack, a few in a row, each shorter than the last.
func _duck(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.1)
	var t := 0.0
	var d := rng.randf_range(0.16, 0.2)
	for n in rng.randi_range(2, 4):
		var f := rng.randf_range(300.0, 380.0)
		var quack := _voice(d, func(x: float) -> float: return f * (1.0 + 0.25 * sin(PI * x / d)), 0.8, 0.3,
			func(x: float, l: float) -> float: return minf(x / 0.01, 1.0) * smoothstep(l, l * 0.4, x))
		quack = Synth.bandpass(quack, 1100.0, 0.7)
		b = _add(b, quack, 1.0, t)
		t += d + 0.06
		d *= 0.85
	return Synth.normalize(b, 0.5)


## Call `i` of a bird of `kind` as a real one was measured (tools/sound/bird_voices.gd), `pitch` times as high and `slow` times
## as long: the harmonics of its gliding pitch and the breath between them, each as loud as it was every HOP seconds. All calls
## come out equally loud.
func _call(kind: String, i: int, pitch: float, slow: float) -> PackedFloat32Array:
	var calls: Array = BirdVoices.CALLS[kind]
	var real: Dictionary = calls[i % calls.size()]
	var hz: Array = real.hz
	var last := hz.size() - 1
	# Samples from one measured moment to the next.
	var step: float = BirdVoices.HOP * slow * Synth.RATE
	var end := 0.02
	var b := Synth.silence(last * step / Synth.RATE + end)
	var turns := PackedFloat32Array()
	turns.resize(b.size())
	var turn := 0.0
	for s in b.size():
		var m := mini(int(s / step), last)
		turn += TAU * pitch / Synth.RATE * lerpf(hz[m], hz[mini(m + 1, last)], clampf(s / step - m, 0.0, 1.0))
		turns[s] = turn
	for k in real.tones.size():
		if hz.max() * pitch * (k + 1) > Synth.RATE * 0.47:
			break
		var loud := _loudness(real.tones[k], pow(k + 1, NEARER.get(kind, 0.0)))
		var from := rng.randf() * TAU
		for s in b.size():
			var m := mini(int(s / step), last)
			b[s] += sin(turns[s] * (k + 1) + from) * lerpf(loud[m], loud[mini(m + 1, last)], clampf(s / step - m, 0.0, 1.0))
	for k in BirdVoices.BANDS.size():
		var lo: float = BirdVoices.BANDS[k][0] * pitch
		var hi: float = BirdVoices.BANDS[k][1] * pitch
		var loud := _loudness(real.noise[k], OWN_BREATH.get(kind, 1.0))
		var breath := _band_noise(b.size(), lo, hi)
		for s in b.size():
			var m := mini(int(s / step), last)
			b[s] += breath[s] * lerpf(loud[m], loud[mini(m + 1, last)], clampf(s / step - m, 0.0, 1.0))
	return _even(Synth.fade(b, 0.003, end))


## How loud a measured row of letters is at each moment, `most` for a letter as loud as the loudest harmonic of the call.
static func _loudness(letters: String, most := 1.0) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for letter in letters:
		var level := BirdVoices.LEVELS.find(letter)
		out.append(most * db_to_linear(level - BirdVoices.LEVELS.length() + 1) if level > 0 else 0.0)
	return out


## `size` samples of noise from `lo` to `hi` Hz, its root mean square 1.
func _band_noise(size: int, lo: float, hi: float) -> PackedFloat32Array:
	var mid := sqrt(lo * hi)
	var q := mid / (hi - lo)
	var b := Synth.bandpass(Synth.bandpass(Synth.white(float(size) / Synth.RATE + 0.05, rng), mid, q), mid, q)
	return _even(b.slice(b.size() - size))


## Sound `b` made as loud as any other: its root mean square 1.
static func _even(b: PackedFloat32Array) -> PackedFloat32Array:
	var power := 0.0
	for x in b:
		power += x * x
	return Synth.gain(b, sqrt(b.size() / maxf(power, 1e-9)))


## The open air behind a voice: its echoes off the land, faint, dull and without a beat, for a third of a second.
func _open_air(b: PackedFloat32Array, level: float) -> PackedFloat32Array:
	var dull := Synth.lowpass(b, 1500.0)
	var out := b.duplicate()
	for i in 14:
		var at := rng.randf_range(0.03, 0.34)
		out = Synth.mix(out, dull, level * exp(-at / 0.13) * (1.0 if i % 2 == 0 else -1.0), at)
	return out


## What a bird of `kind` says on the wing: the calls `says` (their numbers in BirdVoices.CALLS), about `rest` seconds between
## them (below 0: the next begins as the last dies away); another says `far` meanwhile farther off, duller, higher or lower.
func _on_the_wing(kind: String, says: Array, rest: float, far: Array) -> PackedFloat32Array:
	var b := Synth.silence(0.05)
	var at := 0.0
	var pitch := rng.randf_range(0.94, 1.08)
	var slow := rng.randf_range(0.95, 1.1)
	for i: int in says:
		var one := _call(kind, i, pitch * rng.randf_range(0.98, 1.02), slow)
		b = _add(b, one, rng.randf_range(0.8, 1.0), at)
		at += one.size() / float(Synth.RATE) + rest * rng.randf_range(0.3, 1.7)
	pitch = rng.randf_range(0.88, 1.14)
	at = rng.randf_range(0.08, 0.25)
	for i: int in far:
		var one := Synth.lowpass(_call(kind, i, pitch, 1.0), 2600.0)
		b = _add(b, one, 0.4, at)
		at += one.size() / float(Synth.RATE) + rest * rng.randf_range(0.5, 2.0)
	return Synth.normalize(_open_air(b, 0.06), 0.5)


## A goose on the wing: one to four honks in a row.
func _goose(v: int) -> PackedFloat32Array:
	var says: Array = [[0], [1, 2], [3, 4, 5], [6, 7], [8, 9, 10], [5, 2, 7, 0]][v % 6]
	return _on_the_wing("goose", says, 0.07, [[], [], [], [3, 1], [6, 0], [9, 4]][v % 6])


## A bird call blown: a goose's honk out of a wooden pipe, hollower, longer and more even than the bird's, two or three in a row.
func _bird_call(v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.05)
	var at := 0.0
	var pitch := rng.randf_range(0.9, 0.96)
	for i in 2 + v % 2:
		var honk := _call("goose", v * 3 + i, pitch * rng.randf_range(0.985, 1.015), rng.randf_range(1.15, 1.3))
		honk = Synth.mix(Synth.bandpass(honk, 800.0, 0.9), Synth.bandpass(honk, 1600.0, 1.2), 0.7)
		b = _add(b, honk, 1.0, at)
		at += honk.size() / float(Synth.RATE) + rng.randf_range(0.06, 0.12)
	return Synth.normalize(b, 0.5)


## Cranes on the wing, heard for miles: one's rolling trumpet, "kur-", and its mate's a third higher right after it, "-ly", as
## they were heard in the recording.
func _crane(v: int) -> PackedFloat32Array:
	var says: Array = [[5, 6], [0], [1, 2, 3, 4], [7, 8], [9]][v % 5]
	return _on_the_wing("crane", says, -0.015, [[], [9], [], [4], [1, 2]][v % 5])


## Swans on the wing: two or three notes of a soft horn, each rising and falling, and the others' behind them.
func _swan(v: int) -> PackedFloat32Array:
	var says: Array = [[0, 1], [2, 4, 3], [5, 0], [1, 3, 4]][v % 4]
	return _on_the_wing("swan", says, 0.07, [[4], [1, 5], [2, 3], [0, 2, 5]][v % 4])


## A frog's croak: a low rattle of pulses.
func _frog(_v: int) -> PackedFloat32Array:
	var d := rng.randf_range(0.3, 0.5)
	var f := rng.randf_range(180.0, 240.0)
	var rate := rng.randf_range(18.0, 26.0)
	var b := _voice(d, func(t: float) -> float: return f * (1.0 - 0.1 * t / d), 0.7, 0.2,
		func(t: float, l: float) -> float: return sin(PI * t / l) * (0.5 + 0.5 * absf(sin(PI * rate * t))))
	return Synth.normalize(Synth.lowpass(b, 1800.0), 0.5)


## One cluck of a hen: a short soft knock of the voice that drops at once, `long` drawn out and rising at its end.
func _cluck(f: float, d: float, long := false) -> PackedFloat32Array:
	var b := _voice(d, func(x: float) -> float:
		var at := x / d
		return f * (1.25 - 0.4 * minf(at * 3.0, 1.0) + (0.45 * smoothstep(0.55, 1.0, at) if long else 0.0)), 0.62, 0.18,
		func(x: float, l: float) -> float: return minf(x / 0.006, 1.0) * smoothstep(l, l * 0.35, x))
	return Synth.bandpass(b, 950.0 if not long else 1150.0, 0.8)


## A hen clucking to herself as she pecks about: two to four clucks, unevenly; every other time the last is drawn out.
func _hen(v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.1)
	var t := 0.0
	var n := rng.randi_range(2, 4)
	for i in n:
		var long: bool = v % 2 == 1 and i == n - 1
		var d := rng.randf_range(0.3, 0.4) if long else rng.randf_range(0.07, 0.1)
		b = _add(b, _cluck(rng.randf_range(400.0, 480.0), d, long), rng.randf_range(0.7, 1.0), t)
		t += d + rng.randf_range(0.1, 0.26)
	return Synth.normalize(b, 0.42)


## A hen startled: quick clucks running into a loud squawk, twice.
func _hen_alarm(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.1)
	var t := 0.0
	for round in 2:
		for i in rng.randi_range(2, 3):
			b = _add(b, _cluck(rng.randf_range(500.0, 580.0), 0.07), 0.75, t)
			t += rng.randf_range(0.11, 0.14)
		var d := rng.randf_range(0.3, 0.38)
		var f := rng.randf_range(620.0, 700.0)
		var squawk := _voice(d, func(x: float) -> float:
			var at := x / d
			return f * (1.0 + 0.45 * smoothstep(0.0, 0.3, at) - 0.35 * smoothstep(0.5, 1.0, at)), 0.75, 0.35,
			func(x: float, l: float) -> float: return minf(x / 0.012, 1.0) * smoothstep(l, l * 0.6, x))
		b = _add(b, Synth.bandpass(squawk, 1700.0, 0.7), 1.0, t)
		t += d + rng.randf_range(0.08, 0.14)
	return Synth.normalize(b, 0.55)


## A rooster's crow, four syllables: two short, one up high, the last long and falling.
func _rooster(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.1)
	var t := 0.0
	var f := rng.randf_range(520.0, 570.0)
	for part: Array in [[0.15, 1.0, 1.25, 0.8], [0.13, 1.35, 1.5, 0.85], [0.26, 1.55, 1.85, 1.0], [0.78, 1.75, 1.15, 0.95]]:
		var d: float = part[0] * rng.randf_range(0.95, 1.08)
		var from: float = f * part[1]
		var to: float = f * part[2]
		var note := _voice(d, func(x: float) -> float:
			var at := x / d
			return lerpf(from, to, smoothstep(0.0, 1.0, at)) * (1.0 + 0.012 * sin(TAU * 26.0 * x)), 0.78, 0.14,
			func(x: float, l: float) -> float: return minf(x / 0.02, 1.0) * smoothstep(l, l * 0.7, x))
		b = _add(b, Synth.bandpass(note, 1900.0, 0.55), part[3], t)
		t += d + 0.025
	return Synth.normalize(b, 0.55)


## A chick's peeps, thin and high, each sliding down.
func _chick(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.1)
	var t := 0.0
	for i in rng.randi_range(2, 4):
		var f := rng.randf_range(3400.0, 4000.0)
		var d := rng.randf_range(0.06, 0.09)
		var peep := _voice(d, func(x: float) -> float: return f * (1.0 + 0.16 * sin(PI * x / d) - 0.22 * x / d), 0.12, 0.03,
			func(x: float, l: float) -> float: return sin(PI * x / l))
		b = _add(b, peep, rng.randf_range(0.7, 1.0), t)
		t += d + rng.randf_range(0.09, 0.2)
	return Synth.normalize(b, 0.35)


## A bleat, «be-e-e», of pitch `f`, `d` seconds long: a voice rich in overtones and a little breath through a throat with
## four bands of its own (an open «e»; `throat` times higher in a short one). It opens from a hum with the mouth shut,
## rises, and sinks to its end, shaking `shakes` times a second in pitch and in loudness, the more the longer it goes on.
func _bleat(f: float, d: float, throat: float, shakes: float) -> PackedFloat32Array:
	var harm := []
	for h in range(1, int(4600.0 / f)):
		harm.append([float(h), pow(h, -0.75), 0.0])
	var phase := rng.randf() * TAU
	var rough := rng.randf() * TAU
	# Slower toward the end, as the breath runs out.
	var shake := func(t: float) -> float: return sin(TAU * shakes * (t - 0.12 * t * t / d) + phase)
	var from := 0.12 * d
	var hz := func(t: float) -> float:
		var x := t / d
		var bend := 0.86 + 0.2 * smoothstep(0.0, 0.22, x) - 0.17 * smoothstep(0.45, 1.0, x)
		return f * bend * (1.0 + 0.045 * smoothstep(from, 3.0 * from, t) * shake.call(t) + 0.012 * sin(TAU * 37.0 * t + rough))
	var amp := func(t: float, l: float) -> float:
		var deep := 0.72 * smoothstep(from, 3.5 * from, t)
		var beat := 1.0 - deep * pow(0.5 - 0.5 * shake.call(t), 1.4)
		return beat * (0.35 * smoothstep(0.0, 0.03, t) + 0.65 * smoothstep(0.04, 0.13, t)) * smoothstep(l, l - 0.14, t) * (1.0 - 0.3 * t / l)
	var breath := Synth.highpass(Synth.white(d, rng), 500.0)
	var voice := Synth.mix(Synth.normalize(Synth.tone(d, hz, harm), 1.0), Synth.normalize(breath, 1.0), 0.16)
	voice = Synth.shape(voice, amp)
	var b := Synth.gain(Synth.lowpass(voice, 420.0), 0.22)
	# The bands: where they stand with the mouth shut and open, how narrow and how loud each is.
	for band: Array in [[340.0, 720.0, 5.0, 1.0], [1050.0, 1620.0, 8.0, 0.75], [2200.0, 2650.0, 9.0, 0.4], [3300.0, 3650.0, 9.0, 0.16]]:
		var stands := func(t: float) -> float: return throat * lerpf(band[0], band[1], smoothstep(0.03, 0.14, t))
		b = Synth.mix(b, Synth.bandpass(voice, stands, band[2]), band[3])
	return b


## A sheep's bleat: long or short, every other time with a short one after it.
func _sheep(v: int) -> PackedFloat32Array:
	var f := rng.randf_range(185.0, 215.0)
	var b := _bleat(f, rng.randf_range(0.75, 1.0), 1.0, rng.randf_range(7.5, 8.8))
	if v % 2 == 1:
		b = _add(b, _bleat(f * 0.95, rng.randf_range(0.42, 0.52), 1.0, rng.randf_range(8.0, 9.0)), 0.8, float(b.size()) / Synth.RATE + 0.16)
	return Synth.normalize(b, 0.5)


## A lamb's: higher, thinner and shorter.
func _lamb(_v: int) -> PackedFloat32Array:
	var b := _bleat(rng.randf_range(370.0, 420.0), rng.randf_range(0.45, 0.62), 1.32, rng.randf_range(9.0, 10.5))
	return Synth.normalize(b, 0.42)


## A goat's bleat, «me-e-e»: higher than a sheep's, harder and more shaken; every other time two short ones.
func _goat(v: int) -> PackedFloat32Array:
	var f := rng.randf_range(255.0, 295.0)
	if v % 2 == 1:
		var b := _bleat(f, rng.randf_range(0.34, 0.42), 1.16, rng.randf_range(11.0, 12.5))
		b = _add(b, _bleat(f * 1.05, rng.randf_range(0.5, 0.62), 1.16, rng.randf_range(11.5, 13.0)), 0.9, float(b.size()) / Synth.RATE + 0.1)
		return Synth.normalize(b, 0.48)
	return Synth.normalize(_bleat(f, rng.randf_range(0.7, 0.95), 1.16, rng.randf_range(11.0, 13.0)), 0.48)


## A billy's: low and hoarse.
func _billy_goat(_v: int) -> PackedFloat32Array:
	return Synth.normalize(_bleat(rng.randf_range(150.0, 172.0), rng.randf_range(0.6, 0.85), 1.04, rng.randf_range(10.0, 11.5)), 0.5)


## A kid's: thin and short, almost a cry.
func _kid(_v: int) -> PackedFloat32Array:
	return Synth.normalize(_bleat(rng.randf_range(480.0, 560.0), rng.randf_range(0.36, 0.5), 1.42, rng.randf_range(12.0, 14.0)), 0.42)


## A low, «m-mu-u-u», of pitch `f`, `d` seconds long: a hum through the nose that opens, `opens` of the way through, into a
## round «u», its pitch climbing past the middle and sinking to the end; `rough`: how much the voice growls (a bull's). The
## bands of the throat stand `throat` times higher in a small one.
func _moo(f: float, d: float, throat: float, opens: float, rough: float) -> PackedFloat32Array:
	var harm := []
	for h in range(1, int(3800.0 / f)):
		harm.append([float(h), pow(h, -0.8), 0.0])
	var a := rng.randf() * TAU
	var hz := func(t: float) -> float:
		var x := t / d
		var bend := 0.74 + 0.28 * smoothstep(0.02, 0.6, x) - 0.2 * smoothstep(0.72, 1.0, x)
		return f * bend * (1.0 + 0.01 * sin(TAU * 4.6 * t + a) + 0.035 * rough * sin(TAU * 27.0 * t + a))
	# The mouth: shut, then open, shutting a little again as the breath runs out.
	var mouth := func(t: float) -> float: return smoothstep(opens - 0.12, opens + 0.14, t / d) * (1.0 - 0.35 * smoothstep(0.8, 1.0, t / d))
	var breath := Synth.lowpass(Synth.white(d, rng), 1500.0)
	var voice := Synth.mix(Synth.normalize(Synth.tone(d, hz, harm), 1.0), Synth.normalize(breath, 1.0), 0.05 + 0.08 * rough)
	voice = Synth.shape(voice, func(t: float, l: float) -> float:
		var growl := 1.0 - 0.4 * rough * (0.5 + 0.5 * sin(TAU * 27.0 * t + a))
		return growl * smoothstep(0.0, 0.14, t) * smoothstep(l, l - 0.3, t) * lerpf(0.45, 1.0, mouth.call(t)))
	var b := Synth.gain(Synth.lowpass(voice, 240.0 * throat), 0.45)
	# The bands: where they stand with the mouth shut and open, how narrow each is, how loud with it shut and open.
	for band: Array in [[250.0, 440.0, 3.5, 0.8, 1.0], [620.0, 820.0, 6.0, 0.12, 0.8], [1250.0, 1500.0, 7.0, 0.03, 0.34], [2300.0, 2500.0, 7.0, 0.0, 0.14]]:
		var stands := func(t: float) -> float: return throat * lerpf(band[0], band[1], mouth.call(t))
		b = Synth.mix(b, Synth.shape(Synth.bandpass(voice, stands, band[2]),
			func(t: float, _l: float) -> float: return lerpf(band[3], band[4], mouth.call(t))))
	return b


## A cow's moo: a long one, every other a shorter and lower one, hardly opening its mouth.
func _cow(v: int) -> PackedFloat32Array:
	if v % 2 == 1:
		return Synth.normalize(_moo(rng.randf_range(128.0, 140.0), rng.randf_range(1.0, 1.2), 1.0, 0.55, 0.12), 0.42)
	return Synth.normalize(_moo(rng.randf_range(150.0, 172.0), rng.randf_range(1.6, 1.95), 1.0, 0.3, 0.12), 0.5)


## A bull's bellow: deeper, from a bigger chest, with a growl in it.
func _bull(_v: int) -> PackedFloat32Array:
	return Synth.normalize(_moo(rng.randf_range(96.0, 108.0), rng.randf_range(1.3, 1.7), 0.86, 0.26, 0.75), 0.52)


## A calf's: high, short and thin.
func _calf(_v: int) -> PackedFloat32Array:
	return Synth.normalize(_moo(rng.randf_range(262.0, 300.0), rng.randf_range(0.7, 0.95), 1.42, 0.24, 0.1), 0.42)


## A bull that warns one off: a snort through its nostrils, then the hoof scrapes the ground, twice, and it snorts again.
func _bull_snort(_v: int) -> PackedFloat32Array:
	var b := Synth.silence(0.1)
	var snort := func(d: float, level: float, at: float) -> void:
		var flutter := rng.randf_range(24.0, 30.0)
		var puff := Synth.mix(Synth.bandpass(Synth.white(d, rng), 620.0, 1.6), Synth.bandpass(Synth.white(d, rng), 1500.0, 1.4), 0.55)
		puff = Synth.shape(puff, func(t: float, l: float) -> float:
			return smoothstep(0.0, 0.03, t) * pow(1.0 - t / l, 1.3) * (0.62 + 0.38 * sin(TAU * flutter * t)))
		b = _add(b, Synth.normalize(puff, 1.0), level, at)
	var scrape := func(at: float) -> void:
		var d := rng.randf_range(0.16, 0.2)
		var dirt := Synth.mix(Synth.bandpass(Synth.white(d, rng), 900.0, 0.9), Synth.lowpass(Synth.brown(d, rng), 300.0), 0.8)
		b = _add(b, Synth.normalize(Synth.shape(dirt, func(t: float, l: float) -> float: return pow(sin(PI * t / l), 1.4)), 1.0), 0.42, at)
	snort.call(rng.randf_range(0.34, 0.42), 1.0, 0.0)
	scrape.call(0.5)
	scrape.call(1.0)
	snort.call(rng.randf_range(0.26, 0.32), 0.7, 1.22)
	return Synth.normalize(b, 0.5)


## A whinny of highest pitch `f`, `d` seconds long: it leaps up from the throat, hangs there and comes down shaking, the
## shake (`shakes` a second) wider and slower the lower it is, breathier to the end, where it is only a nicker; the bands of
## the throat and the nose stand `throat` times higher in a small one.
func _whinny(f: float, d: float, throat: float, shakes: float) -> PackedFloat32Array:
	var harm := []
	for h in range(1, 13):
		harm.append([float(h), pow(h, -0.55), 0.0])
	var a := rng.randf() * TAU
	var wide := rng.randf_range(0.9, 1.15)
	# How far the shake has gone at `t`: it slows down, so its phase is summed up, not its rate multiplied by the time.
	var turn := func(t: float) -> float: return TAU * shakes * (t - 0.16 * t * t / d) + a
	var hz := func(t: float) -> float:
		var x := t / d
		var at := lerpf(0.46, 1.0, smoothstep(0.0, 0.13, x)) * (1.0 - 0.12 * smoothstep(0.2, 0.45, x) - 0.5 * smoothstep(0.4, 1.0, x))
		return f * at * (1.0 + 0.075 * wide * smoothstep(0.1, 0.4, x) * sin(turn.call(t)))
	var voice := Synth.normalize(Synth.tone(d, hz, harm), 1.0)
	# A second, higher voice of the same throat on top of the first, as horses have, gone before the end.
	var second := Synth.tone(d, func(t: float) -> float: return hz.call(t) * 2.72, [[1.0, 1.0, 0.0], [2.0, 0.3, 0.0]])
	voice = Synth.mix(voice, Synth.shape(Synth.normalize(second, 1.0), func(t: float, l: float) -> float:
		return smoothstep(0.05, 0.2, t / l) * smoothstep(0.7, 0.4, t / l)), 0.16)
	var breath := Synth.shape(Synth.normalize(Synth.highpass(Synth.white(d, rng), 700.0), 1.0), func(t: float, l: float) -> float:
		return 0.5 + 0.9 * smoothstep(0.45, 1.0, t / l))
	voice = Synth.mix(voice, breath, 0.13)
	voice = Synth.shape(voice, func(t: float, l: float) -> float:
		var x := t / l
		# In the shake the voice nearly stops at the bottom of each swing.
		var beat := 1.0 - 0.72 * smoothstep(0.15, 0.6, x) * (0.5 - 0.5 * sin(turn.call(t) + 0.5))
		return beat * smoothstep(0.0, 0.05, t) * smoothstep(1.0, 0.72, x) * (0.6 + 0.4 * smoothstep(0.0, 0.18, x)))
	var b := Synth.gain(Synth.lowpass(voice, 420.0 * throat), 0.3)
	for band: Array in [[760.0, 2.2, 0.8], [1450.0, 3.0, 1.0], [2550.0, 4.0, 0.55], [3900.0, 5.0, 0.25]]:
		b = Synth.mix(b, Synth.bandpass(voice, band[0] * throat, band[1]), band[2])
	return b


## A horse's: a whole whinny, or every third time a low nicker, with its lips hardly open.
func _horse(v: int) -> PackedFloat32Array:
	if v % 3 == 2:
		return Synth.normalize(_nicker(rng.randf_range(100.0, 118.0), rng.randf_range(0.7, 0.85), 1.0), 0.45)
	return Synth.normalize(_whinny(rng.randf_range(820.0, 960.0), rng.randf_range(1.5, 1.9), 1.0, rng.randf_range(11.0, 13.0)), 0.5)


## A foal's: shorter, higher and thinner.
func _foal(_v: int) -> PackedFloat32Array:
	return Synth.normalize(_whinny(rng.randf_range(1250.0, 1450.0), rng.randf_range(0.8, 1.05), 1.28, rng.randf_range(14.0, 16.0)), 0.42)


## A nicker of pitch `f`: soft pulses through the nose, a dozen or so a second, up and down again.
func _nicker(f: float, d: float, throat: float) -> PackedFloat32Array:
	var harm := []
	for h in range(1, 20):
		harm.append([float(h), pow(h, -0.9), 0.0])
	var rate := rng.randf_range(13.0, 15.5)
	var hz := func(t: float) -> float: return f * (0.9 + 0.22 * sin(PI * t / d))
	var voice := Synth.mix(Synth.normalize(Synth.tone(d, hz, harm), 1.0), Synth.normalize(Synth.lowpass(Synth.white(d, rng), 1300.0), 1.0), 0.22)
	voice = Synth.shape(voice, func(t: float, l: float) -> float:
		return pow(0.5 + 0.5 * sin(TAU * rate * t - PI * 0.5), 1.6) * smoothstep(0.0, 0.16, t) * smoothstep(l, l * 0.6, t))
	var b := Synth.gain(Synth.lowpass(voice, 300.0 * throat), 0.8)
	for band: Array in [[430.0, 3.0, 0.8], [980.0, 4.0, 0.4], [1900.0, 5.0, 0.14]]:
		b = Synth.mix(b, Synth.bandpass(voice, band[0] * throat, band[1]), band[2])
	return b


## A horse blows through its nose: one long puff, its nostrils fluttering slower and slower.
func _horse_snort(_v: int) -> PackedFloat32Array:
	var d := rng.randf_range(0.6, 0.8)
	var flutter := rng.randf_range(27.0, 32.0)
	var puff := Synth.mix(Synth.bandpass(Synth.white(d, rng), 480.0, 1.3), Synth.bandpass(Synth.white(d, rng), 1700.0, 1.1), 0.7)
	puff = Synth.mix(puff, Synth.highpass(Synth.white(d, rng), 3200.0), 0.12)
	return Synth.normalize(Synth.shape(puff, func(t: float, l: float) -> float:
		var beat := 0.5 + 0.5 * sin(TAU * flutter * (t - 0.22 * t * t / l))
		return smoothstep(0.0, 0.05, t) * pow(1.0 - t / l, 1.2) * lerpf(1.0, 0.18 + 0.82 * beat * beat, smoothstep(0.05, 0.22, t))), 0.48)


## A donkey's bray: it saws in and out, a thin squeal of the breath drawn in ("hee") and a loud hoarse bark of the breath let out
## ("haw"), `times` over, the first ones held back, the last ones dying away; `f` the pitch of the squeal, `throat` as in _whinny.
func _bray(f: float, times: int, throat: float) -> PackedFloat32Array:
	var b := Synth.silence(0.1)
	var at := 0.0
	for i in times:
		var x := float(i) / maxi(1, times - 1)
		var level := smoothstep(-0.35, 0.3, x) * lerpf(1.0, 0.45, smoothstep(0.55, 1.0, x))
		var hee := rng.randf_range(0.2, 0.26) * lerpf(0.85, 1.1, x)
		b = _add(b, _saw(f * rng.randf_range(0.96, 1.04), hee, 0.12, 0.55, throat), 0.5 * level, at)
		at += hee + 0.02
		var haw := rng.randf_range(0.3, 0.38) * lerpf(1.0, 0.9, x)
		b = _add(b, _saw(f * 0.47 * rng.randf_range(0.97, 1.03) * lerpf(1.0, 0.9, x), haw, -0.2, 0.2, throat), level, at)
		at += haw + 0.04
	return b


## One stroke of a bray: a hoarse voice of pitch `f` that slides by share `slide` of it in `d` seconds, `air` of it breath.
func _saw(f: float, d: float, slide: float, air: float, throat: float) -> PackedFloat32Array:
	var harm := []
	for h in range(1, 17):
		harm.append([float(h), pow(h, -0.4), 0.0])
	var rough := rng.randf_range(58.0, 70.0)
	var a := rng.randf() * TAU
	var hz := func(t: float) -> float: return f * (1.0 + slide * (t / d - 0.3)) * (1.0 + 0.035 * sin(TAU * rough * t + a))
	var voice := Synth.normalize(Synth.tone(d, hz, harm), 1.0)
	voice = Synth.mix(voice, Synth.normalize(Synth.bandpass(Synth.white(d, rng), 1500.0 * throat, 0.8), 1.0), air)
	voice = Synth.shape(voice, func(t: float, l: float) -> float:
		return (0.72 + 0.28 * sin(TAU * rough * 0.5 * t + a)) * smoothstep(0.0, 0.035, t) * smoothstep(l, l * 0.72, t))
	var b := Synth.gain(Synth.lowpass(voice, 380.0 * throat), 0.35)
	for band: Array in [[720.0, 2.4, 1.0], [1250.0, 3.0, 0.9], [2300.0, 4.0, 0.45], [3300.0, 5.0, 0.2]]:
		b = Synth.mix(b, Synth.bandpass(voice, band[0] * throat, band[1]), band[2])
	return Synth.normalize(b, 1.0)


## A donkey's: the whole bray, or every third time only a couple of strokes of it.
func _donkey(v: int) -> PackedFloat32Array:
	return Synth.normalize(_bray(rng.randf_range(560.0, 640.0), 2 if v % 3 == 2 else 4, 1.0), 0.5)


## A donkey's foal's: higher, thinner and short.
func _donkey_foal(_v: int) -> PackedFloat32Array:
	return Synth.normalize(_bray(rng.randf_range(840.0, 940.0), 2, 1.3), 0.42)


## A donkey startled: it blows through its nose as a horse does, shorter.
func _donkey_snort(v: int) -> PackedFloat32Array:
	var puff := _horse_snort(v)
	return Synth.normalize(Synth.shape(puff, func(t: float, l: float) -> float: return smoothstep(0.7 * l, 0.35 * l, t)), 0.45)


## A hoof on the ground: a dull thud, the hollow knock of the horn over it, a little earth.
func _hoof(v: int) -> PackedFloat32Array:
	var low := [78.0, 86.0, 72.0, 92.0][v % 4] as float
	var thud := Synth.env(Synth.tone(0.16, func(t: float) -> float: return low * (1.0 + 0.9 * exp(-t / 0.012))), 0.002, 0.034)
	var knock := Synth.env(Synth.bandpass(Synth.white(0.1, rng), 520.0 + 45.0 * v, 5.0), 0.001, 0.016)
	var earth := Synth.env(Synth.bandpass(Synth.white(0.14, rng), 1500.0, 0.8), 0.004, 0.026)
	var b := Synth.mix(Synth.normalize(thud, 1.0), Synth.normalize(knock, 1.0), 0.5)
	return Synth.normalize(Synth.fade(Synth.mix(b, Synth.normalize(earth, 1.0), 0.14)), 0.55)


## A jet of milk into the pail: a hiss that rises a little, the staves of the pail ringing under it.
func _milk_jet(v: int) -> PackedFloat32Array:
	var d := rng.randf_range(0.2, 0.26)
	var from := 2500.0 + 220.0 * (v % 2)
	var hiss := Synth.bandpass(Synth.white(d, rng), func(t: float) -> float: return from * (1.0 + 0.5 * t / d), 1.3)
	var pail := Synth.bandpass(Synth.white(d, rng), 480.0 + 50.0 * v, 4.0)
	var b := Synth.mix(Synth.normalize(hiss, 1.0), Synth.normalize(pail, 1.0), 0.4)
	return Synth.normalize(Synth.shape(b, func(t: float, l: float) -> float: return smoothstep(0.0, 0.05, t) * smoothstep(l, 0.5 * l, t)), 0.42)


# --- Music -----------------------------------------------------------------

## The game's low strings, the lyre in a player's hands: a harp's gut string, softly plucked. Notes an octave apart (the
## record's `pitches`), as a string sounds high or low, not one note played faster.
func _note_pluck(v: int) -> PackedFloat32Array:
	return _instrument("lyre", -12 + 12 * v, [4.0, 3.6, 3.0, 2.4][v], {"dull": 0.8, "rings": 1.2, "loud": -16.5})


## Little bells on a rail, struck with a soft mallet: the first partial long, the metal's high ones a glint at the stroke.
func _note_bell(v: int) -> PackedFloat32Array:
	return _instrument("bells", 12 * v, [4.0, 3.6, 3.0][v], {"first": 14.0, "dull": 1.5, "noise": 0.4, "loud": -13.0})


## A soft held tone of two voices a little apart, which the music holds under a phrase.
func _pad(_v: int) -> PackedFloat32Array:
	var span := LOOP + OVERLAP
	var b := Synth.silence(span)
	for detune: float in [0.997, 1.003]:
		var v := Synth.tone(span, 130.81 * detune, [[1.0, 1.0, 0.0], [2.0, 0.35, 0.0], [3.0, 0.12, 0.0], [4.0, 0.05, 0.0]])
		b = Synth.mix(b, v, 0.5)
	b = Synth.shape(b, func(t: float, _l: float) -> float: return 0.8 + 0.2 * _wave(t, 3))
	return Synth.normalize(Synth.lowpass(b, 1200.0), 0.5)


## A wooden flute blown across: the breath over the tone, its own slow tremble.
func _note_flute(v: int) -> PackedFloat32Array:
	return _instrument("flute", 12 * v, 4.0, {"dull": 0.5, "noise": 1.3, "soft": 0.03, "sinks": 2.5, "loud": -14.0})


## A kalimba: an iron tongue over a wooden box, plucked by a thumb.
func _note_kalimba(v: int) -> PackedFloat32Array:
	return _instrument("kalimba", 12 * v, [3.0, 2.6, 2.0][v], {"first": 5.0, "dull": 0.5, "rings": 1.8, "ring": [1.3, 1.0, 0.7][v], "loud": -15.0})


## A far choir singing «ah»: three voices a little apart, each a buzz of harmonics
## shaped by the vowel's formants, swelling in slowly and dying away.
func _note_choir(_v: int) -> PackedFloat32Array:
	var d := 4.5
	var b := Synth.silence(d)
	for k in 3:
		var detune: float = [0.995, 1.0, 1.006][k]
		var rate: float = [4.3, 5.1, 4.7][k]
		var f := func(t: float) -> float: return 261.63 * detune * (1.0 + 0.004 * sin(TAU * rate * t + k))
		var harm := []
		for h in range(1, 14):
			harm.append([float(h), 1.0 / h, 0.0])
		var v := Synth.tone(d, f, harm)
		var vowel := Synth.mix(Synth.bandpass(v, 750.0, 2.5), Synth.bandpass(v, 1150.0, 3.0), 0.6)
		vowel = Synth.mix(vowel, Synth.bandpass(v, 2700.0, 4.0), 0.15)
		b = Synth.mix(b, Synth.normalize(vowel, 1.0), 0.33)
	b = Synth.shape(b, func(t: float, l: float) -> float:
		return smoothstep(0.0, 0.9, t) * smoothstep(l, l - 1.6, t))
	return Synth.normalize(Synth.lowpass(b, 3200.0), 0.5)


## A low held tone for dark places: an octave under the pad, with a hollow fifth
## above it that breathes in and out, and slow beating between two voices.
func _drone(_v: int) -> PackedFloat32Array:
	var span := LOOP + OVERLAP
	var b := Synth.silence(span)
	for detune: float in [0.996, 1.004]:
		var v := Synth.tone(span, 130.81 * detune, [[1.0, 1.0, 0.0], [2.0, 0.5, 0.0], [3.0, 0.3, 0.0], [5.0, 0.08, 0.0]])
		b = Synth.mix(b, v, 0.5)
	var air := Synth.bandpass(Synth.brown(span, rng), 260.0, 1.5)
	b = Synth.mix(Synth.normalize(b, 1.0), Synth.normalize(air, 1.0), 0.12)
	b = Synth.shape(b, func(t: float, _l: float) -> float: return 0.7 + 0.3 * _wave(t, 2))
	return Synth.normalize(Synth.lowpass(b, 700.0), 0.5)


# --- Instruments --------------------------------------------------------------

## A shepherd's pipe with a whistle's mouth.
func _pipe_note(v: int) -> PackedFloat32Array:
	return _instrument("pipe", 12 * v, 4.0, {"dull": 0.3, "noise": 1.2, "sinks": 4.0, "loud": -13.0})


## The ivory flute: a breathy end-blown one that speaks slowly.
func _ivory_note(v: int) -> PackedFloat32Array:
	return _instrument("ivory", 12 * v, 4.0, {"noise": 1.0, "sinks": 4.0, "loud": -12.5})


## A gusli's wire string over a hollow board.
func _gusli_note(v: int) -> PackedFloat32Array:
	return _instrument("gusli", -12 + 12 * v, [4.0, 3.8, 3.2, 2.6][v], {"dull": 0.4, "pair": 0.0011, "rings": 1.7, "loud": -18.0})


## A hide drum struck in the middle by the hand: a skin's own tones, out of tune with each other, the low one sinking as
## the skin slackens, the wooden hoop answering; loud enough at 150-400 Hz to be heard from a phone, which has no lows.
func _drum_boom(v: int) -> PackedFloat32Array:
	var b := _skin(1.1, 92.0 + v * 1.5, [[1.0, 1.0, 0.24], [1.59, 0.55, 0.16], [2.14, 0.4, 0.12], [2.3, 0.35, 0.11], [2.65, 0.2, 0.08],
		[2.92, 0.22, 0.07], [3.5, 0.12, 0.05], [4.06, 0.09, 0.04]], 0.12)
	var hoop := Synth.env(Synth.bandpass(Synth.white(0.3, rng), 230.0, 2.5), 0.002, 0.05)
	var hand := Synth.env(Synth.lowpass(Synth.white(0.08, rng), 1300.0), 0.0012, 0.009)
	b = Synth.mix(Synth.normalize(b, 1.0), Synth.normalize(hoop, 0.22))
	return Synth.normalize(Synth.mix(b, Synth.normalize(hand, 0.4)), 0.75)


## The same drum struck at its rim by the fingers: hardly any low tone, the skin's high ones and a dry slap.
func _drum_tap(v: int) -> PackedFloat32Array:
	var b := _skin(0.6, 95.0 + v * 2.0, [[1.0, 0.18, 0.1], [1.59, 0.3, 0.12], [2.14, 0.45, 0.1], [2.65, 0.4, 0.085], [3.16, 0.4, 0.07],
		[3.6, 0.45, 0.065], [4.15, 0.35, 0.05], [5.1, 0.3, 0.04], [6.2, 0.24, 0.03], [7.6, 0.16, 0.022]], 0.03)
	var slap := Synth.env(Synth.bandpass(Synth.white(0.12, rng), 2300.0, 0.7), 0.0006, 0.011)
	var wood := Synth.env(Synth.bandpass(Synth.white(0.12, rng), 780.0, 4.0), 0.0006, 0.018)
	b = Synth.mix(Synth.normalize(b, 1.0), Synth.normalize(slap, 0.6))
	return Synth.normalize(Synth.mix(b, Synth.normalize(wood, 0.3)), 0.6)


## A drum's skin of pitch `hz`: `tones` [times the pitch, loudness, seconds it fades in] each, all starting `drop` higher
## and settling as the skin slackens after the stroke.
func _skin(seconds: float, hz: float, tones: Array, drop: float) -> PackedFloat32Array:
	var b := Synth.silence(seconds)
	for tone: Array in tones:
		var turn := 0.0
		var level: float = tone[1] * rng.randf_range(0.85, 1.15)
		for s in b.size():
			var t := float(s) / Synth.RATE
			turn += TAU * hz * tone[0] * (1.0 + drop * exp(-t / 0.035)) / Synth.RATE
			b[s] += sin(turn) * level * exp(-t / tone[2]) * minf(t / 0.0015, 1.0)
	return b


## A note `semis` semitones over C4 of instrument `kind`, `length` seconds, built from the note measured nearest to it
## (tools/sound/instrument_notes.gd): each partial as loud as it was at each moment, ringing on at the pace it was dying when
## the measured note ends (a blown one goes on by its own middle, there and back), and the noise between them. `how`: `dull`
## dB an octave the partials over the first are softened by, `first` dB the first is raised by, `noise` how much of the
## noise, `ring` the seconds the first partial fades in after the measured part (as measured without it), `pair`
## how far apart the two strings of a course are tuned (a share of the pitch, 0 one string), `rings` times longer
## than the measured one its partials ring once struck, `soft` seconds a blown note swells in, `sinks` the seconds its
## breath fades in, `loud` its loudness over the first half second (dB, the root mean square; its peak never over PEAK).
func _instrument(kind: String, semis: int, length: float, how := {}) -> PackedFloat32Array:
	var want := 261.63 * pow(2.0, semis / 12.0)
	var real: Dictionary = InstrumentNotes.NOTES[kind][0]
	for note: Dictionary in InstrumentNotes.NOTES[kind]:
		if absf(log(note.hz / want)) < absf(log(real.hz / want)):
			real = note
	var blown: bool = real.has("cents")
	var b := Synth.silence(length)
	var count: int = real.tones[0].length()
	# Which measured moment each sample falls on, as a number between two of them.
	var at := PackedFloat32Array()
	at.resize(b.size())
	var m := 0
	for s in b.size():
		var t := float(s) / Synth.RATE
		if blown:
			var x := t / InstrumentNotes.HOP
			var from := count * 0.3
			at[s] = x if x < count - 1 else count - 1 - pingpong(x - (count - 1), count - 1 - from)
			continue
		while m < count - 1 and InstrumentNotes.TIMES[m + 1] <= t:
			m += 1
		var gap: float = InstrumentNotes.TIMES[m + 1] - InstrumentNotes.TIMES[m] if m + 1 < count else 1.0
		at[s] = m + (t - InstrumentNotes.TIMES[m]) / gap
	var turns := PackedFloat32Array()
	turns.resize(b.size())
	var turn := 0.0
	for s in b.size():
		var bend := 1.0
		if blown:
			var i := mini(int(at[s]), count - 2)
			bend = pow(2.0, lerpf(real.cents[i], real.cents[i + 1], at[s] - i) / 1200.0)
		turn += TAU * want * bend / Synth.RATE
		turns[s] = turn
	var pair: float = how.get("pair", 0.0)
	for k in real.tones.size():
		var ratio: float = k + 1.0 if blown else real.ratios[k] / real.ratios[0]
		if want * ratio > Synth.RATE * 0.46:
			continue
		var lift: float = -how.get("dull", 0.0) * log(ratio) / log(2.0) if k > 0 else how.get("first", 0.0)
		var loud := _note_levels(real.tones[k], lift)
		if not blown:
			_ring_on(loud, how.get("rings", 1.0))
		var last := _note_fall(loud, how.get("ring", 0.0) if k == 0 else 0.0) if not blown else 0.0
		var from := rng.randf() * TAU if blown else 0.0
		for s in b.size():
			var i := int(at[s])
			var db: float
			if i < count - 1:
				db = lerpf(loud[i], loud[i + 1], at[s] - i)
			else:
				db = loud[count - 1] - last * (at[s] - (count - 1))
				if db < -84.0:
					break
			var x := sin(turns[s] * ratio + from)
			if pair > 0.0:
				x = 0.65 * x + 0.35 * sin(turns[s] * ratio * (1.0 + pair))
			b[s] += x * db_to_linear(db)
	for k in InstrumentNotes.BANDS.size():
		var loud := _note_levels(real.noise[k], linear_to_db(how.get("noise", 1.0)))
		# What is under a note's lowest tone is the recording's own hum.
		if blown and InstrumentNotes.BANDS[k][1] < real.hz:
			continue
		var hiss := _band_noise(b.size(), InstrumentNotes.BANDS[k][0], InstrumentNotes.BANDS[k][1])
		for s in b.size():
			var i := int(at[s])
			if blown:
				b[s] += hiss[s] * db_to_linear(lerpf(loud[i], loud[mini(i + 1, count - 1)], at[s] - i))
				continue
			# After the stroke's own noise what is left is the strings' beating, not a hiss: it dies soon.
			var late := maxf(float(s) / Synth.RATE - NOISE_FROM, 0.0) * NOISE_FALL
			if i >= count - 1 or late > 60.0:
				break
			b[s] += hiss[s] * db_to_linear(lerpf(loud[i], loud[i + 1], at[s] - i) - late)
	if blown:
		var soft: float = how.get("soft", 0.012)
		var sinks: float = how.get("sinks", 4.0)
		b = Synth.shape(b, func(t: float, l: float) -> float:
			return smoothstep(0.0, soft, t) * exp(-maxf(t - 0.6, 0.0) / sinks) * smoothstep(l, l - 0.5, t))
	else:
		b = Synth.fade(b, 0.0006, 0.4)
	var power := 0.0
	var first := mini(b.size(), Synth.frames(0.5))
	for s in first:
		power += b[s] * b[s]
	var gain: float = db_to_linear(how.loud) / sqrt(power / first)
	for x in b:
		gain = minf(gain, PEAK / maxf(absf(x), 1e-9))
	return Synth.gain(b, gain)


## Makes a struck note's partial `loud` fade `times` slower from its first moments on (RINGS_FROM seconds).
static func _ring_on(loud: PackedFloat32Array, times: float) -> void:
	var from := 0
	while InstrumentNotes.TIMES[from] < RINGS_FROM:
		from += 1
	for i in range(from + 1, loud.size()):
		if loud[i] > -90.0:
			loud[i] = loud[from] + (loud[i] - loud[from]) / times


## A measured row of letters in dB (InstrumentNotes.LEVELS), `lift` added.
static func _note_levels(letters: String, lift: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for letter in letters:
		var level := InstrumentNotes.LEVELS.find(letter)
		out.append((level - InstrumentNotes.LEVELS.length() + 1) * InstrumentNotes.STEP + lift if level > 0 else -90.0)
	return out


## dB a second a partial goes on fading at past its last measured moment: to e in `ring` seconds, else as over the
## measured note's second half.
static func _note_fall(loud: PackedFloat32Array, ring: float) -> float:
	if ring > 0.0:
		return 8.686 / ring
	var last := loud.size() - 1
	var from := last
	while from > 0 and InstrumentNotes.TIMES[from] > InstrumentNotes.TIMES[last] * 0.5:
		from -= 1
	return clampf((loud[from] - loud[last]) / (InstrumentNotes.TIMES[last] - InstrumentNotes.TIMES[from]), 5.0, 90.0)


## Adds `src` times `level` into `dst` from `at` seconds, in place (growing it).
static func _add(dst: PackedFloat32Array, src: PackedFloat32Array, level: float, at: float) -> PackedFloat32Array:
	var o := Synth.frames(at)
	if dst.size() < o + src.size():
		dst.resize(o + src.size())
	for i in src.size():
		dst[o + i] += src[i] * level
	return dst
