extends RefCounted
## The animals' voices: each species says its `calls` now and then while it is up and
## about (by day, by night or always, as it is `active`), and cries its `alarm` when it
## starts to flee or to hunt. An animal is often heard before it is seen (decision 89):
## a voice of a meat eater big enough to be a danger (AiRules: heavier than DANGER) is
## heard from farther off, and when it comes from off the screen a faint mark at the
## screen's edge shows its side (SoundMarks). One that `crows` (a rooster) cries seldom and
## loud, most of all at daybreak. One with frames of its cry (`call`: a rooster, a sheep, a
## wolf) is seen crying (Creatures.cry) and so calls on the screen only as it stands in peace.
## `game` is the Main node; Sound runs it each frame.

const CELL := preload("res://src/shared/world/world_data.gd").CELL
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Creatures := preload("res://src/client/game/creatures.gd")
const Vibration := preload("res://src/client/common/vibration.gd")

## Seconds between two calls of one animal, about (a flock shares one voice, see
## FLOCK_SHARE).
const CALL_EVERY := 25.0
## A bird in a flock calls more, but the flock not louder: the chance of each is
## divided among about this many (so it is for each that is seen calling: a bleat is loud).
const FLOCK_SHARE := 4.0
## Bats on the wing squeak so much more often than one alone calls.
const WING_SHARE := 0.25
## One of the caves is not heard by who is so much higher or lower (world units), nor a frightened mole from farther than this.
const ROCK_BETWEEN := 4.0
const PEEK_HEARD := 3.0
## How many times oftener one that `sings` calls at daybreak.
const DAWN_SONG := 5.0
## No two bleats of a kept kind (its cry seen, `eats`) within this many seconds, by the voice: the sheep's, the lambs'.
const BLEAT_GAP := 30.0
## Seconds before an animal cries out again.
const ALARM_AGAIN := 4.0
## A meat eater this heavy (kg) is a danger to a person, and how far its voice carries
## (world units).
const DANGER := 20.0
const FAR_REACH := 60.0
## A flock on the wing (`aloft`) is heard from this far, before it comes into the view, by day and by night: each of its birds
## says something, a few calls long, about once in FLOCK_CALLS seconds, so the more of them the livelier (no two begin within GAP).
const FLOCK_REACH := 60.0
const FLOCK_CALLS := 6.0
## A beast warning one off nearer than this (world units) is felt (Vibration).
const WARN_FELT := 10.0
## At most one voice starts in this many seconds, but a growl at someone whenever it comes.
const GAP := 0.3
## Before a storm (Clock.storm_coming) the beasts are this much quieter.
const HUSH := 0.25
## Seconds between two cries of one that `crows`, about: by day, and at
## daybreak (_daybreak). It is heard from FAR_REACH, with no mark at the screen's edge.
const CRY_EVERY := 150.0
const DAWN_EVERY := 20.0
## However many of them there are, no two cry within this many seconds; at daybreak they answer
## one another.
const CRY_GAP := 40.0
const DAWN_GAP := 4.0
## What keeps one with frames of its cry from calling on the screen.
const BUSY := ["flee", "hunt", "eat", "warn", "charge", "circle", "windup", "rush", "bite", "spent", "held", "pit"]
## The animals are listened to over this many frames, a share each frame.
const SLICES := 8

var game
var rng := RandomNumberGenerator.new()
## The state each animal was in, and when it may cry out again.
var _state := {}
var _quiet := {}
var _gap := 0.0
var _time := 0.0
var _cursor := 0
## When one last cried, in seconds of _time, by the voice (`calls`).
var _cried := {}
## The round of its bout each male last clashed its horns in.
var _clashed := {}


func _init(g) -> void:
	game = g
	rng.randomize()


func update(delta: float) -> void:
	var wildlife = game.wildlife
	if wildlife == null:
		return
	_time += delta
	_gap -= delta
	var animals: Array = wildlife.animals
	if animals.is_empty():
		return
	var daylight: float = game.clock.daylight()
	var dawn: bool = game.clock.eclipse_passing() if game.clock.eclipse > 0.0 else _daybreak(game.clock.sun_time(), daylight)
	var ear: Vector3 = game.player.position
	# A share of the animals a frame, each listened to for the frames since its last turn.
	var n := ceili(float(animals.size()) / SLICES)
	var dt := delta * animals.size() / n
	for k in n:
		_cursor = (_cursor + 1) % animals.size()
		_listen(animals[_cursor], dt, daylight, dawn, ear)
	# Animals gone are let go of.
	if _cursor < n and _state.size() > animals.size() * 2:
		for a in _state.keys():
			if a.gone:
				_state.erase(a)
				_quiet.erase(a)
				_clashed.erase(a)


## Animal `a`, `delta` seconds since it was last listened to: an alarm when it starts
## to flee or hunt, warns one off or goes for them (a growl), now and then its call or its
## cry (`dawn`: the day breaks).
func _listen(a, delta: float, daylight: float, dawn: bool, ear: Vector3) -> void:
	var spec: Dictionary = AiRules.SPECIES.get(a.kind, {})
	if spec.is_empty() or a.gone:
		return
	var was: String = _state.get(a, "")
	_state[a] = a.state
	if AiRules.CAVERS.has(a.kind) and absf(a.pos.y - ear.y) > ROCK_BETWEEN:
		# The rock is between it and the ear.
		return
	var off: float = a.pos.distance_squared_to(ear)
	if a.flying and spec.get("aloft", "") != "":
		if spec.calls != "" and _gap <= 0.0 and off < FLOCK_REACH * FLOCK_REACH and rng.randf() < delta / FLOCK_CALLS:
			_gap = GAP
			game.sound.far(spec.calls, a.pos, FLOCK_REACH, "Nature")
		return
	var crows: bool = spec.get("crows", false)
	if crows and off <= FAR_REACH * FAR_REACH:
		_cry(a, spec, delta, daylight, dawn)
	if a.state == "spar" and not a.moving:
		_clash(a, spec)
	var reach: float = FAR_REACH if _danger(spec) or spec.sentry else game.sound.HEAR_RANGE
	if off > reach * reach:
		return
	# A beast warning one off close by is felt (Vibration "warn").
	if a.state == "warn" and was != "warn" and off < WARN_FELT * WARN_FELT:
		Vibration.play(game, "warn")
	if spec.sentry and a.state != "warn":
		if a.state == "whistle" and was != "whistle":
			# A sentry's whistle, seen and heard from far: somebody is near.
			_gap = 0.0
			game.creatures.cry(a, maxf(0.0, _say(spec.alarm, a.pos, spec)))
		return
	if was == "peek" and a.state == "den" and off < PEEK_HEARD * PEEK_HEARD:
		# A mole frightened back into the earth.
		_say(spec.alarm, a.pos, spec)
		return
	if a.state != was and a.state in ["flee", "hunt", "warn", "charge"] and spec.alarm != "" and _time >= float(_quiet.get(a, 0.0)):
		_quiet[a] = _time + ALARM_AGAIN
		if a.state in ["warn", "charge"]:
			# A growl at someone is not lost to a voice that has only just started.
			_gap = 0.0
		_say(spec.alarm, a.pos, spec)
		return
	if crows or spec.calls == "" or a.state in ["rest", "den", "freeze"] or not (_awake(spec, daylight) or spec.hangs) or spec.hangs and not a.flying:
		return
	var seen: bool = int(spec.get("call", 0)) > 0
	if seen and a.near and (a.moving or a.state in BUSY):
		return
	if seen and spec.swims and game.world.water_col(floori(a.pos.x / CELL), floori(a.pos.z / CELL)) != 0:
		# Its paws are busy as it swims.
		return
	# However many of them a yard holds, their bleats keep apart; a pack's howls answer one another.
	if seen and spec.eats > 0.0 and _since(spec.calls) < BLEAT_GAP:
		return
	var share: float = WING_SHARE if spec.hangs else FLOCK_SHARE if spec.flock[1] > 1 or seen else 1.0
	var hush: float = HUSH if game.clock.storm_coming() else 1.0
	if dawn and spec.sings:
		share /= DAWN_SONG
	if rng.randf() < delta * hush / (CALL_EVERY * share):
		_call(a, spec)


## The horns of two males at each other meet (Creatures.SPAR_ROUND): heard once a round, from the one of the two that looks east.
func _clash(a, spec: Dictionary) -> void:
	var round := int(Time.get_ticks_msec() * 0.001 / Creatures.SPAR_ROUND - Creatures.SPAR_MEETS)
	if spec.clash == "" or _clashed.get(a, -1) == round:
		return
	var first := not _clashed.has(a)
	_clashed[a] = round
	if first or a.facing < 0.0:
		return
	game.sound.play(spec.clash, a.pos, 1.0, 1.0, "Nature")


## Animal `a` that `crows`, awake and standing in peace, may cry now.
func _cry(a, spec: Dictionary, delta: float, daylight: float, dawn: bool) -> void:
	if a.moving or a.state in ["rest", "den", "flee"] or not _awake(spec, daylight):
		return
	if _since(spec.calls) < (DAWN_GAP if dawn else CRY_GAP) or rng.randf() >= delta / (DAWN_EVERY if dawn else CRY_EVERY):
		return
	_call(a, spec)


## Seconds since one last cried with voice `id`.
func _since(id: String) -> float:
	return _time - float(_cried.get(id, -INF))


## Animal `a` calls now; one with frames of its cry is seen crying for as long as the voice lasts.
func _call(a, spec: Dictionary) -> void:
	var lasts := _say(spec.calls, a.pos, spec)
	if lasts < 0.0:
		return
	_cried[spec.calls] = _time
	if int(spec.get("call", 0)) > 0:
		game.creatures.cry(a, lasts)


## Whether the day breaks: the sun is on its way up (`sun_time` of the clock) and it is not yet full day.
static func _daybreak(sun_time: float, daylight: float) -> bool:
	return sun_time < 0.5 and daylight < 1.0


## Whether a species is up and about at `daylight`.
static func _awake(spec: Dictionary, daylight: float) -> bool:
	match spec.active:
		"day":
			return daylight > 0.3
		"night":
			return daylight < 0.5
	return true


static func _danger(spec: Dictionary) -> bool:
	return "meat" in spec.diet and spec.mass >= DANGER


## Says sound `id` from `pos`: a far voice is heard from the edge of hearing, quieter. Returns how many
## seconds it sounds (0: the sound is off), -1 when another voice has only just started (GAP).
func _say(id: String, pos: Vector3, spec: Dictionary) -> float:
	if _gap > 0.0:
		return -1.0
	_gap = GAP
	var sound = game.sound
	var ear: Vector3 = game.player.position
	var d := pos.distance_to(ear)
	var at := pos
	var volume := 1.0
	var reach: float = sound.HEAR_RANGE * 0.9
	if d > reach:
		at = ear + (pos - ear) / d * reach
		volume = clampf(1.0 - (d - reach) / (FAR_REACH - reach), 0.15, 1.0) * 0.6
	var played: Dictionary = sound.play(id, at, volume, 1.0, "Nature")
	if _danger(spec) and game.sound.marks != null:
		game.sound.mark_at(pos)
	return sound.lasts(id, played)
