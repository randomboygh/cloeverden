extends RefCounted
## What acts on the character now, for the «Состояние» strip of the person tab
## (person_effects.gd) and the panel under it, which tells of the one chosen (person_hints.gd): the timed effects of food and
## drink (golden health, a poultice, a warming tea or stew, a tea of strength, a rested morning, a hearty table (or the
## dishes towards one), calm, visions, spores in the eyes, a swaying walk after strong drink, an illness), the body's own state (fed,
## hungry, thirsty, sleepy, out of breath, overloaded, asleep) and the weather's (how warm
## it feels, cold or hot, the clothes, a campfire and sitting by it, a roof, wet, walking into the weather, ash falling).
## Read from the client's copy of the character: Vitals as VITALS and EFFECTS give them,
## the felt parts of its warmth (Character.felt), what gave each timed effect
## (Character.sources). Each is a dictionary (`state`).

const Vitals := preload("res://src/shared/game/player/vitals.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const Ashfall := preload("res://src/shared/game/nature/ashfall.gd")
const Items := preload("res://src/shared/content/items.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const Illnesses := preload("res://src/shared/content/illnesses.gd")
const CharacterBase := preload("res://src/shared/game/player/character_base.gd")

const GOOD := 1
const BAD := -1
const PLAIN := 0
## The keys a state may have; an article of «Книга знаний» names those it explains (`states` of a `guide` record).
const KEYS := ["gold", "mend", "warm", "vigor", "rested", "table", "calm", "masked", "visions", "spores", "drunk", "ill", "cold", "chilled",
	"sleep", "food", "water", "breath", "load", "feel", "swimming", "clothes", "fire", "fireside", "bath", "roof", "wet", "toil"]
## Degrees a part of the weather must give to be shown on its own.
const SHOWN_DEGREES := 1
## Wetter than this is shown (as VitalsPanel.WET_SHOWN).
const WET_SHOWN := 0.05
## The item field each timed effect comes from, for a picture when its thing is not known.
const FIELDS := {"gold": "fortify", "warm": "warms", "vigor": "vigor", "calm": "calm", "masked": "masks", "visions": "visions", "mend": "heal_time", "drunk": "strong"}


## The states of character `who` (the client's copy), in a fixed order: timed effects,
## the body, the weather.
static func list(who) -> Array:
	var out := []
	var v = who.vitals
	if v.is_dead():
		return out
	_timed(who, v, out)
	_body(who, v, out)
	_weather(who, v, out)
	return out


## One state: its `key` (KEYS; the same while it lasts, whatever its numbers), `kind` (GOOD, BAD, PLAIN), `picture`, the
## short `letters` of its well (with the time left, for one that has `seconds`), its `name` (a key), what it `does` (lines,
## the most needed first), the time `left` in words ("" for none), the thing it came `from` ("" for none known) and `tip`,
## all of it in words for a hint.
static func state(key: String, kind: int, picture: Texture2D, letters: String, name: String, does: Array,
		seconds := 0.0, from := "") -> Dictionary:
	var left := ""
	if seconds > 0.0:
		letters = (letters + " " + _clock(seconds)).strip_edges()
		left = Lang.f("[time_left_s]" if kind == GOOD else "[passes_in_s]", [_clock(seconds)])
	return {"key": key, "kind": kind, "picture": picture, "letters": letters, "name": name, "does": does, "left": left,
		"from": from, "tip": "\n".join([Lang.t(name)] + does + ([left] if left != "" else []))}


static func _timed(who, v, out: Array) -> void:
	if v.extra > 0.0:
		var n := roundi(v.extra)
		out.append(state("gold", GOOD, _picture(who, "gold", "heart_gold"), "+%d" % n, "[fx_gold]", [Lang.f("[fx_gold_does]", [n])],
			v.extra_time, _source(who, "gold")))
	if v.mending > 0.0:
		var n := roundi(v.mending)
		out.append(state("mend", GOOD, _picture(who, "mend", "heart"), "+%d" % n, "[fx_mend]", [Lang.f("[fx_mend_does]", [n])],
			v.mending / v.mend_rate if v.mend_rate > 0.0 else 0.0, _source(who, "mend")))
	if v.tea_heat_time > 0.0:
		var n := roundi(v.tea_heat)
		out.append(state("warm", GOOD, _picture(who, "warm", "thermo"), Measure.warmer(n), "[fx_warm]", [Lang.f("[fx_warm_does]", [n])],
			v.tea_heat_time, _source(who, "warm")))
	if v.vigor_time > 0.0:
		var n := roundi(v.vigor * 100.0)
		out.append(state("vigor", GOOD, _picture(who, "vigor", "bolt"), "-%d%%" % n, "[fx_vigor]", [Lang.f("[fx_vigor_does]", [n])],
			v.vigor_time, _source(who, "vigor")))
	if v.rested > 0.0:
		var n := roundi(Vitals.RESTED_SHARE * 100.0)
		out.append(state("rested", GOOD, ItemIcons.picture("rested"), "-%d%%" % n, "[fx_rested]", [Lang.f("[fx_rested_does]", [n])],
			v.rested))
	if v.table > 0.0:
		var faster := roundi((Vitals.TABLE_REST - 1.0) * 100.0)
		out.append(state("table", GOOD, ItemIcons.picture("hearty"), "+%d%%" % faster, "[fx_table]",
			[Lang.f("[fx_table_does]", [v.table_dishes, faster, roundi(Vitals.TABLE_GOLD)])], v.table))
	elif v.table_dishes > 0:
		var had := [v.table_dishes, Vitals.TABLE_DISHES]
		out.append(state("table", PLAIN, ItemIcons.picture("hearty"), "%d/%d" % had, "[fx_dishes]", [Lang.f("[fx_dishes_does]", had)]))
	if v.calm > 0.0:
		out.append(state("calm", GOOD, _picture(who, "calm", "sleep"), "", "[fx_calm]", [Lang.f("[fx_calm_does]", [str(Vitals.CALM_SLEEP)])],
			v.calm, _source(who, "calm")))
	if v.masked > 0.0:
		out.append(state("masked", GOOD, _picture(who, "masked", "sleep"), "", "[fx_masked]", [Lang.t("[fx_masked_does]")],
			v.masked, _source(who, "masked")))
	if v.visions > 0.0:
		out.append(state("visions", PLAIN, _picture(who, "visions", "sleep"), "", "[fx_visions]", [Lang.t("[fx_visions_does]")],
			v.visions, _source(who, "visions")))
	if v.spores > 0.0:
		out.append(state("spores", PLAIN, _picture(who, "spores", "sleep"), "", "[fx_spores]", [Lang.t("[fx_spores_does]")],
			v.spores, _source(who, "spores")))
	if v.sway > 0.0:
		out.append(state("drunk", PLAIN, _picture(who, "drunk", "sleep"), "", "[fx_drunk]", [Lang.t("[fx_drunk_does]")],
			v.sway, _source(who, "drunk")))
	if v.sick > 0.0:
		var ill := Illnesses.get_record(v.illness)
		out.append(state("ill", BAD, _illness(ill), "", ill.get("title", "[fx_ill]"),
			([Lang.f("[fx_ill_does]", [roundi((v.sick_hunger - 1.0) * 100.0), roundi((v.sick_effort - 1.0) * 100.0)])] \
				if v.sick_hunger > 1.0 or v.sick_effort > 1.0 or v.ill_heals() else []) \
				+ ([Lang.f("[fx_ill_slows]", [roundi((1.0 - v.ill_pace()) * 100.0)])] if v.ill_pace() < 1.0 else []) \
				+ ([] if v.ill_heals() else [Lang.t("[fx_ill_no_healing]")]), v.sick))
	# A cold, held beside the other (Vitals.cold_sick): the air colder.
	if v.cold_sick > 0.0:
		var ill := Illnesses.get_record(v.cold_illness)
		out.append(state("cold", BAD, _illness(ill), "", ill.get("title", "[fx_ill]"),
			[Lang.f("[fx_ill_chill_does]", [roundi(v.sick_chill)])], v.cold_sick))
	# Taking a chill, wet in the cold: how far towards a cold (Vitals.damp, its `damp_time`).
	var damp := Illnesses.of_damp()
	if not damp.is_empty() and v.damp > 0.0 and v.cold_sick <= 0.0:
		var share := roundi(clampf(v.damp / float(damp.damp_time), 0.0, 1.0) * 100.0)
		out.append(state("chilled", BAD, ItemIcons.picture("chilled"), "%d%%" % share, "[fx_chilled]", [Lang.f("[fx_chilled_does]", [share])]))


static func _body(who, v, out: Array) -> void:
	var cap := roundi(Vitals.HUNGRY_CAP)
	var slower := roundi((1.0 - Vitals.TIRED_PACE) * 100.0)
	if v.asleep:
		var pace := str(snappedf(v.sleep_rate, 0.1))
		out.append(state("sleep", GOOD, ItemIcons.picture("sleep"), "x%s" % pace, "[fx_asleep]", [Lang.f("[fx_asleep_does]", [pace])]))
	if v.satiety <= 0.0:
		out.append(_need("food", BAD, "[fx_starving]", Lang.t("[fx_starving_does]")))
	elif v.satiety < Vitals.HUNGRY:
		out.append(_need("food", BAD, "[fx_hungry]", Lang.f("[fx_hungry_does]", [cap])))
	elif v.satiety > Vitals.WELL_FED and v.water >= Vitals.THIRSTY and v.warmth >= Vitals.COLD:
		out.append(_need("food", GOOD, "[fx_fed]", Lang.t("[fx_fed_does]")))
	if v.water <= 0.0:
		out.append(_need("water", BAD, "[fx_parched]", Lang.t("[fx_parched_does]")))
	elif v.water < Vitals.THIRSTY:
		out.append(_need("water", BAD, "[fx_thirsty]", Lang.f("[fx_thirsty_does]", [cap])))
	if not v.asleep:
		if v.energy <= 0.0:
			out.append(_need("sleep", BAD, "[fx_exhausted]", Lang.f("[fx_exhausted_does]", [slower])))
		elif v.energy < Vitals.SLEEPY:
			out.append(_need("sleep", BAD, "[fx_sleepy]", Lang.f("[fx_sleepy_does]", [cap])))
	if v.stamina < Vitals.TIRED:
		out.append(_need("breath", BAD, "[fx_breath]", Lang.f("[fx_breath_does]", [slower]), "bolt"))
	var inv = who.inventory
	if inv.overloaded():
		var less := roundi((1.0 - inv.speed_factor()) * 100.0)
		out.append(state("load", BAD, ItemIcons.picture("weight"), "-%d%%" % less, "[fx_heavy]",
			[Lang.f("[fx_heavy_does]", [roundi(inv.weight()), roundi(inv.weight_limit), less])]))


## A need of the body: its letters are its name, its picture (ItemIcons.picture) is named as its key, or `picture`.
static func _need(key: String, kind: int, name: String, does: String, picture := "") -> Dictionary:
	return state(key, kind, ItemIcons.picture(picture if picture != "" else key), Lang.t(name), name, [does])


static func _weather(who, v, out: Array) -> void:
	var felt: Array = who.felt
	if felt.size() == CharacterBase.FELT_PARTS:
		var feel := int(felt[4])
		var kind := PLAIN
		var says := [Lang.f("[fx_feel_does]", [feel, roundi(Vitals.COMFY_LOW), roundi(Vitals.COMFY_HIGH)])]
		if v.warmth < Vitals.FREEZING:
			kind = BAD
			says.append(Lang.t("[fx_freezing]"))
		elif v.warmth < Vitals.COLD:
			kind = BAD
			says.append(Lang.f("[fx_cold]", [roundi(Vitals.HUNGRY_CAP)]))
		elif v.warmth > Vitals.HOT:
			kind = BAD
			says.append(Lang.f("[fx_hot]", [roundi(Vitals.HOT_CAP)]))
		elif feel >= Vitals.COMFY_LOW and feel <= Vitals.COMFY_HIGH:
			kind = GOOD
			says.append(Lang.t("[fx_comfy]"))
		says.append(Lang.f("[fx_air]", [int(felt[0])]))
		out.append(state("feel", kind, ItemIcons.picture("thermo"), Measure.heat(feel), "[fx_feel]", says))
		if bool(felt[5]):
			out.append(state("swimming", BAD, UiStyle.icon("drizzle"), "", "[fx_swimming]", [Lang.t("[fx_swimming_does]")]))
		var clothes := int(felt[2])
		if clothes >= SHOWN_DEGREES and not bool(felt[5]):
			out.append(state("clothes", GOOD, _warmest(who), Measure.warmer(clothes), "[fx_clothes]", [Lang.f("[fx_clothes_does]", [clothes])]))
		if who.sources.has("bath"):
			var still: bool = who.sources.bath == "rest"
			out.append(state("bath", GOOD, ItemIcons.picture("heart_gold" if still else "thermo"), "x%d" % roundi(Vitals.FIRESIDE_PACE) if still else "",
				"[fx_bath]", [Lang.f("[fx_bath_does]", [roundi(CharacterBase.FIRE_SLEEP_GOLD)])]))
		var fire := int(felt[1])
		if fire >= SHOWN_DEGREES:
			out.append(state("fire", GOOD, ItemIcons.of_item(Items.with_prop("campfire")), Measure.warmer(fire), "[fx_fire]",
				[Lang.f("[fx_fire_does]", [fire])]))
			if who.sources.has("fireside"):
				var pace := roundi(Vitals.FIRESIDE_PACE)
				out.append(state("fireside", GOOD, ItemIcons.picture("heart_gold"), "x%d" % pace, "[fx_fireside]",
					[Lang.f("[fx_fireside_does]", [pace, roundi(CharacterBase.FIRE_SLEEP_GOLD)])]))
		if bool(felt[3]):
			# In a shut room (Rooms) the roof's degrees and the room's are told as one.
			var room := int(felt[6])
			var roof := roundi(Warmth.ROOF) + room
			out.append(state("roof", GOOD, UiStyle.icon("roof"), Measure.warmer(roof), "[fx_room]" if room > 0 else "[fx_roof]",
				[Lang.f("[fx_room_does]" if room > 0 else "[fx_roof_does]", [roof])]))
	if v.wet > WET_SHOWN:
		out.append(state("wet", BAD, ItemIcons.picture("drop"), "%d%%" % roundi(v.wet * 100.0), "[fx_wet]",
			[Lang.f("[fx_wet_does]", [roundi(Warmth.WET_CHILL * v.wet)])]))
	if who.walk_toil > 0.05:
		out.append(state("toil", BAD, UiStyle.icon("wind"), "-%d%%" % roundi(who.walk_toil * 100.0), "[fx_toil]", [Lang.t("[fx_toil_does]")]))
	if who.ash_rest < 0.99:
		var ash := Ashfall.item()
		out.append(state("ash", BAD, ItemIcons.of_item(ash) if Items.has(ash) else UiStyle.icon("wind"), "-%d%%" % roundi((1.0 - who.ash_rest) * 100.0), "[fx_ash]",
			[Lang.t("[fx_ash_does]")]))


## Whole seconds as minutes and seconds, «8:05».
static func _clock(seconds: float) -> String:
	var s := ceili(seconds)
	return "%d:%02d" % [s / 60, s % 60]


## The thing that gave timed effect `effect` (Character.sources), "" for none known.
static func _source(who, effect: String) -> String:
	var id: String = who.sources.get(effect, "")
	return id if Items.has(id) else ""


## The picture of illness `ill` (its record).
static func _illness(ill: Dictionary) -> Texture2D:
	var icon: String = ill.get("icon", "")
	return ItemIcons.picture(icon if icon != "" else "sick")


## The picture of what gave timed effect `effect` (Character.sources), else of the first
## thing that gives it, else the interface's picture `fallback`.
static func _picture(who, effect: String, fallback: String) -> Texture2D:
	var id: String = who.sources.get(effect, "")
	if id == "" and FIELDS.has(effect) and not who.sources.has(effect):
		id = Items.first_with(FIELDS[effect])
	var tex: Texture2D = ItemIcons.of_item(id) if id != "" and Items.has(id) else null
	return tex if tex != null else ItemIcons.picture(fallback)


## The picture of the warmest thing worn.
static func _warmest(who) -> Texture2D:
	var best := ""
	var most := 0.0
	for on: String in who.inventory.gear:
		var w: float = Items.get_item(who.inventory.gear[on]).get("warmth", 0.0)
		if w > most:
			most = w
			best = who.inventory.gear[on]
	return ItemIcons.of_item(best) if best != "" else ItemIcons.picture("thermo")
