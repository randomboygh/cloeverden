extends RefCounted
## The looks a player picks for their character (plan/design/character.md «Настройка
## внешности»): what content/core/sprites/player.yaml `looks` offers, and a look made
## sound. A look is {"build": an id of `build`, "skin": place in `skin`, "hair": a style's id, "hair_colour": place in
## `hair_colour`, "eyes": place in `eyes`, "eye_gap": an id of `eye_gap`, "eye_shape": an id of
## `eye_shape`, "brows", "mouth", "beard", "face" (what is on its skin), "on_face": an id of that list or "", "tan": how many steps the sun has tanned the skin, 0..`tan_most`}:
## the tan is not picked but made by the life the character lives (LooksLife). A character keeps its look in the world it lives in (Character
## `looks`): the server takes the one a player comes with only for a new character, and
## makes it sound first (`clean`), as everything a socket sends.

const Yaml := preload("res://src/shared/content/yaml.gd")
const Content := preload("res://src/shared/content/content.gd")

## Where the looks are told.
static var PATH: String = Content.ROOT + "/core/sprites/player.yaml"
## The fields of a look; those that are places in a list of colours.
const FIELDS := ["build", "skin", "hair", "hair_colour", "eyes", "eye_gap", "eye_shape", "brows", "mouth", "beard", "face",
	"on_face"]
const COLOURS := ["skin", "hair_colour", "eyes"]
## The fields that may be left bare ("").
const BARE := ["brows", "mouth", "beard", "face", "on_face"]
## Those of them a look at random (random) has with the chance RARELY each, so few have them all at once.
const RARE := ["beard", "face", "on_face"]
const RARELY := 0.25
## The field of the tan (not picked: LooksLife sets it).
const TAN := "tan"
## The fields a mirror changes (the "Mirrors" bundle): the hair, the brows, the beard and the face; the body, the
## skin, the eyes and the mouth stay as the character was made.
const MIRROR := ["hair", "hair_colour", "brows", "beard", "face", "on_face"]

static var _data := {}
## The load of Content (Content.generation) _data was read from.
static var _read := -1


## player.yaml `looks`, read again after the mods change.
static func data() -> Dictionary:
	_load()
	return _data


## player.yaml `life`: how the looks follow the life lived (LooksLife), read again after
## the mods change.
static func life() -> Dictionary:
	_load()
	return _life


static var _life := {}


static func _load() -> void:
	if _read != Content.generation:
		_read = Content.generation
		var all: Variant = Yaml.new().parse(Content.text(PATH), "player.yaml")
		_data = all.looks if all is Dictionary and all.get("looks") is Dictionary else {}
		_life = all.life if all is Dictionary and all.get("life") is Dictionary else {}


## How many steps of tan there are (life `tan`: the skin's colours multiplied, a list per step).
static func tan_most() -> int:
	var t: Variant = life().get("tan")
	return t.size() if t is Array else 0


## How many options field `field` has (a list of colours, or the ids of the others).
static func count(field: String) -> int:
	var v: Variant = data().get(field)
	return v.size() if v is Array or v is Dictionary else 0


## The ids of the options of `field` (all but the colours), in order; "" first for those
## which may be left bare (BARE).
static func ids(field: String) -> Array:
	var v: Variant = data().get(field)
	var out: Array = [""] if field in BARE else []
	if v is Dictionary:
		out += v.keys()
	return out


## `v` as a look a player picked (clean): what the life lived makes (the tan) starts bare,
## whatever a newcomer sends.
static func picked(v: Variant) -> Dictionary:
	var out := clean(v)
	out[TAN] = 0
	return out


## When the looks `v` were picked for a character that has lived already («Изменить…» of «Персонаж»; `at`, unix seconds), 0 for
## those a character begins with: they go nowhere it has others (Character.take_looks).
static func picked_at(v: Variant) -> int:
	var at: Variant = v.get("at") if v is Dictionary else null
	return int(at) if (at is int or at is float) and at > 0 and at < 1e11 else 0


## The look of a character nobody picked one for.
static func default_look() -> Dictionary:
	return clean({})


## A look of options picked at random from `rng` (the bots', the button «Random»): what may be left bare
## (BARE) is so half the time, the RARE ones more often.
static func random(rng: RandomNumberGenerator) -> Dictionary:
	var out := {}
	for field: String in FIELDS:
		if field in COLOURS:
			out[field] = rng.randi_range(0, maxi(count(field) - 1, 0))
		else:
			var all := ids(field)
			out[field] = all[rng.randi_range(0, all.size() - 1)] if all.size() > 0 and (field not in BARE or rng.randf() < (RARELY if field in RARE else 0.5)) else ""
	return clean(out)


## `v` as a sound look: each field of the right type and among the options, else the
## default's (a face's fields: none; a look saved before a field was added gets its default). Anything else in `v` is left out.
static func clean(v: Variant) -> Dictionary:
	var d := data()
	var given := _beard_apart(v if v is Dictionary else {})
	var base: Dictionary = d.get("default", {}) if d.get("default") is Dictionary else {}
	var out := {}
	for field: String in FIELDS:
		var n := count(field)
		if field in COLOURS:
			var fallback := clampi(int(base.get(field, 0)) if base.get(field) is int else 0, 0, maxi(n - 1, 0))
			# A saved look read from JSON has its numbers as floats.
			var at: Variant = given.get(field)
			var whole: bool = at is int or at is float and is_finite(at) and at == floorf(at)
			out[field] = int(at) if whole and at >= 0 and at < n else fallback
		else:
			var known: Variant = d.get(field)
			var styles: Dictionary = known if known is Dictionary else {}
			var at: Variant = given.get(field)
			var fallback := "" if field in BARE else str(base.get(field, ""))
			out[field] = at if at is String and styles.has(at) else (fallback if styles.has(fallback) else "")
	var tan: Variant = given.get(TAN)
	out[TAN] = clampi(int(tan), 0, tan_most()) if (tan is int or tan is float and is_finite(tan)) else 0
	return out


## Look `v` with its beard in its own field: a look of before 2026-12-27 names it as its `face`.
static func _beard_apart(v: Dictionary) -> Dictionary:
	var beards: Variant = data().get("beard")
	if v.has("beard") or not beards is Dictionary or not beards.has(v.get("face")):
		return v
	return v.merged({"beard": v.face, "face": ""}, true)


## The dye a mirror takes to colour the hair colour `i` of `hair_colour` (its `dye`), "" for none named.
static func hair_dye(i: int) -> String:
	var all: Variant = data().get("hair_colour")
	if not all is Array or i < 0 or i >= all.size() or not all[i] is Dictionary:
		return ""
	return str(all[i].get("dye", ""))


## Look `now` with the fields a mirror changes (MIRROR) that `wanted` gives, each among the options, taken from it:
## what a mirror makes of a look asked for, the rest of the character's own kept (a field left out or not among the
## options stays as it was).
static func at_mirror(now: Dictionary, wanted: Variant) -> Dictionary:
	var out := clean(now)
	if not wanted is Dictionary:
		return out
	for field: String in MIRROR:
		if not wanted.has(field):
			continue
		var tried := out.duplicate()
		tried[field] = wanted[field]
		var made := clean(tried)
		# Sound only when clean kept what was asked (a colour's place may come as a float from JSON).
		if str(made[field]) == str(wanted[field]) or made[field] is int and (wanted[field] is float or wanted[field] is int) \
				and float(made[field]) == float(wanted[field]):
			out = made
	return out
