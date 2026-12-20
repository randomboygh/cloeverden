extends RefCounted
## The looks follow the life the character lives (the user's picks of 2026-12-20): kept
## hungry the body grows thinner, kept full stockier, else it goes back to the build it
## began with; the sun under the open sky tans the skin; the hair grows a style longer and
## a beard grows, until cut at a mirror (a style picked there restarts the growth). The
## numbers are player.yaml `life` (Looks.life). The server runs it in Character.update
## (every WARM_EVERY, with the game days gone by); what it keeps is the character's
## `looks_life` (in the save): "weight" (a place along `builds`), "home" (the build begun
## with), "sun" (the sun's average), "hair_seen"/"hair_days", "face_seen"/"face_days" and
## "beardy" (1 once the face has had a beard). A build also acts on the body (`effects`):
## Vitals.build_hunger, Vitals.build_effort and Character.build_warmth.

const Looks := preload("res://src/shared/content/looks.gd")

## The faces that are a beard: one who has worn one grows it again when shaven.
const BEARDS := ["stubble", "moustache", "beard", "long_beard"]


## Runs `days` of game time on `who`'s looks, `sun` the sunlight on the skin (0..1). Says
## when the build changed; emits `state_changed` when the looks did, so the owner's client
## (Protocol.YOU) and the others (PERSON) draw them anew.
static func step(who, days: float, sun: float) -> void:
	var cfg := Looks.life()
	if who.looks.is_empty() or cfg.is_empty() or days <= 0.0:
		return
	var life: Dictionary = who.looks_life
	var looks: Dictionary = who.looks.duplicate()
	var said := _build(cfg, life, looks, who.vitals.satiety if who.vitals.hunger else -1.0, days)
	_tan(cfg, life, looks, sun, days)
	_grow(cfg, life, looks, days)
	effects(who, str(looks.get("build", "")))
	if looks != who.looks:
		who.looks = looks
		who.state_changed.emit()
	if said != "":
		who.say(said)


## Sets what `build` does to `who`'s body (`effects`; none: as the normal build).
static func effects(who, build: String) -> void:
	var all: Variant = Looks.life().get("effects")
	var e: Dictionary = all.get(build, {}) if all is Dictionary and all.get(build) is Dictionary else {}
	who.vitals.build_hunger = clampf(_num(e.get("hunger"), 1.0), 0.25, 4.0)
	who.vitals.build_effort = clampf(_num(e.get("effort"), 1.0), 0.25, 4.0)
	who.build_warmth = clampf(_num(e.get("warmth"), 0.0), -10.0, 10.0)


## The build drifts by satiety (-1: hunger is off, it only goes home); the text to say
## when it changed, else "".
static func _build(cfg: Dictionary, life: Dictionary, looks: Dictionary, satiety: float, days: float) -> String:
	var builds: Array = cfg.get("builds", []) if cfg.get("builds") is Array else []
	var now := builds.find(looks.get("build", ""))
	if now < 0:
		return ""
	var home := clampi(int(_num(life.get("home"), now)), 0, builds.size() - 1)
	life.home = home
	var w := clampf(_num(life.get("weight"), now), 0.0, builds.size() - 1.0)
	var step_days := maxf(_num(cfg.get("build_days"), 3.0), 0.01)
	if satiety >= 0.0 and satiety < _num(cfg.get("hungry"), 25.0):
		w -= days / step_days
	elif satiety >= _num(cfg.get("full"), 80.0):
		w += days / step_days
	else:
		w = move_toward(w, home, days / maxf(_num(cfg.get("return_days"), 6.0), 0.01))
	w = clampf(w, 0.0, builds.size() - 1.0)
	life.weight = w
	# A build changes once the drift has come (all but `build_margin`) to the next one, so it
	# takes `build_days` and never flickers between two.
	var reach := 1.0 - clampf(_num(cfg.get("build_margin"), 0.05), 0.0, 0.5)
	var to := now
	if w <= now - reach:
		to = now - 1
	elif w >= now + reach:
		to = now + 1
	if to == now:
		return ""
	looks.build = builds[to]
	return "[looks_thinner]" if to < now else "[looks_stockier]"


## The sun's average over `sun_days` tans or fades the skin a step at a time.
static func _tan(cfg: Dictionary, life: Dictionary, looks: Dictionary, sun: float, days: float) -> void:
	var at: Array = cfg.get("tan_at", []) if cfg.get("tan_at") is Array else []
	var most := mini(at.size(), Looks.tan_most())
	var avg := _num(life.get("sun"), 0.0)
	avg += (clampf(sun, 0.0, 1.0) - avg) * minf(days / maxf(_num(cfg.get("sun_days"), 4.0), 0.01), 1.0)
	life.sun = avg
	var t := clampi(int(looks.get(Looks.TAN, 0)), 0, most)
	var margin := _num(cfg.get("tan_margin"), 0.03)
	while t < most and avg >= _num(at[t], 2.0):
		t += 1
	while t > 0 and avg < _num(at[t - 1], 0.0) - margin:
		t -= 1
	looks[Looks.TAN] = t


## The hair and a beard grow a step every `hair_days` / `beard_days`; a style changed by
## anything else (a mirror) starts its time again.
static func _grow(cfg: Dictionary, life: Dictionary, looks: Dictionary, days: float) -> void:
	var face := str(looks.get("face", ""))
	if face in BEARDS:
		life.beardy = 1.0
	_grow_field(life, looks, "hair", cfg.get("hair_grows"), _num(cfg.get("hair_days"), 6.0), days, true)
	_grow_field(life, looks, "face", cfg.get("beard_grows"), _num(cfg.get("beard_days"), 3.0), days,
		face != "" or _num(life.get("beardy"), 0.0) > 0.0)


static func _grow_field(life: Dictionary, looks: Dictionary, field: String, grows: Variant, every: float, days: float, may: bool) -> void:
	var now := str(looks.get(field, ""))
	if str(life.get(field + "_seen", "")) != now or not life.has(field + "_seen"):
		life[field + "_seen"] = now
		life[field + "_days"] = 0.0
		return
	if not grows is Dictionary or not grows.get(now) is String or not may:
		return
	var styles: Variant = Looks.data().get(field)
	var next: String = grows[now]
	if not styles is Dictionary or not styles.has(next):
		return
	var grown := _num(life.get(field + "_days"), 0.0) + days
	if grown < maxf(every, 0.01):
		life[field + "_days"] = grown
		return
	looks[field] = next
	life[field + "_seen"] = next
	life[field + "_days"] = 0.0


## `v` as a number (YAML and a save's JSON give ints or floats), else `fallback`.
static func _num(v: Variant, fallback: float) -> float:
	return float(v) if (v is int or v is float) and is_finite(float(v)) else fallback


## The looks' state from a save, sound: numbers stay numbers, the seen styles strings.
static func clean(v: Variant) -> Dictionary:
	var out := {}
	if not v is Dictionary:
		return out
	for k: String in ["weight", "home", "sun", "hair_days", "face_days", "beardy"]:
		if v.has(k):
			out[k] = _num(v[k], 0.0)
	for k: String in ["hair_seen", "face_seen"]:
		if v.get(k) is String:
			out[k] = v[k]
	return out
