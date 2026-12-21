extends RefCounted
## What acts on the character now, for the «Состояние» strip of the person tab
## (person_effects.gd): the timed effects of food and drink (golden health, a poultice, a
## warming tea or stew, a tea of strength, a rested morning, a hearty table (or the dishes towards one), calm, visions, a swaying walk after strong drink, an illness), the body's own state (fed,
## hungry, thirsty, sleepy, out of breath, overloaded, asleep) and the weather's (how warm
## it feels, cold or hot, the clothes, a campfire and sitting by it, a roof, wet, walking into the weather).
## Read from the client's copy of the character: Vitals as VITALS and EFFECTS give them,
## the felt parts of its warmth (Character.felt), what gave each timed effect
## (Character.sources). Each entry: [picture, short letters, kind (GOOD, BAD, PLAIN), tooltip].

const Vitals := preload("res://src/shared/game/vitals.gd")
const Warmth := preload("res://src/shared/game/warmth.gd")
const Items := preload("res://src/shared/content/items.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Illnesses := preload("res://src/shared/content/illnesses.gd")
const CharacterBase := preload("res://src/shared/game/character_base.gd")

const GOOD := 1
const BAD := -1
const PLAIN := 0
## Degrees a part of the weather must give to be shown on its own.
const SHOWN_DEGREES := 1
## Wetter than this is shown (as VitalsPanel.WET_SHOWN).
const WET_SHOWN := 0.05
## The item field each timed effect comes from, for a picture when its thing is not known.
const FIELDS := {"gold": "fortify", "warm": "warms", "vigor": "vigor", "calm": "calm", "visions": "visions", "mend": "heal_time", "drunk": "strong"}


## The entries for character `who` (the client's copy), in a fixed order: timed effects,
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


static func _timed(who, v, out: Array) -> void:
	if v.extra > 0.0:
		var left := _clock(v.extra_time)
		out.append([_picture(who, "gold", "heart_gold"), "+%d %s" % [roundi(v.extra), left], GOOD,
			Lang.f("[fx_gold]", [roundi(v.extra), left])])
	if v.mending > 0.0:
		var left := _clock(v.mending / v.mend_rate if v.mend_rate > 0.0 else 0.0)
		out.append([_picture(who, "mend", "heart"), "+%d %s" % [roundi(v.mending), left], GOOD,
			Lang.f("[fx_mend]", [roundi(v.mending), left])])
	if v.tea_heat_time > 0.0:
		var left := _clock(v.tea_heat_time)
		out.append([_picture(who, "warm", "thermo"), "+%d° %s" % [roundi(v.tea_heat), left], GOOD,
			Lang.f("[fx_warm]", [roundi(v.tea_heat), left])])
	if v.vigor_time > 0.0:
		var left := _clock(v.vigor_time)
		out.append([_picture(who, "vigor", "bolt"), "-%d%% %s" % [roundi(v.vigor * 100.0), left], GOOD,
			Lang.f("[fx_vigor]", [roundi(v.vigor * 100.0), left])])
	if v.rested > 0.0:
		var left := _clock(v.rested)
		out.append([ItemIcons.picture("rested"), "-%d%% %s" % [roundi(Vitals.RESTED_SHARE * 100.0), left], GOOD,
			Lang.f("[fx_rested]", [roundi(Vitals.RESTED_SHARE * 100.0), left])])
	if v.table > 0.0:
		var left := _clock(v.table)
		var faster := roundi((Vitals.TABLE_REST - 1.0) * 100.0)
		out.append([ItemIcons.picture("hearty"), "+%d%% %s" % [faster, left], GOOD,
			Lang.f("[fx_table]", [v.table_dishes, faster, roundi(Vitals.TABLE_GOLD), left])])
	elif v.table_dishes > 0:
		out.append([ItemIcons.picture("hearty"), "%d/%d" % [v.table_dishes, Vitals.TABLE_DISHES], PLAIN,
			Lang.f("[fx_table_count]", [v.table_dishes, Vitals.TABLE_DISHES])])
	if v.calm > 0.0:
		var left := _clock(v.calm)
		out.append([_picture(who, "calm", "sleep"), left, GOOD, Lang.f("[fx_calm]", [str(Vitals.CALM_SLEEP), left])])
	if v.visions > 0.0:
		var left := _clock(v.visions)
		out.append([_picture(who, "visions", "sleep"), left, PLAIN, Lang.f("[fx_visions]", [left])])
	if v.sway > 0.0:
		var left := _clock(v.sway)
		out.append([_picture(who, "drunk", "sleep"), left, PLAIN, Lang.f("[fx_drunk]", [left])])
	if v.sick > 0.0:
		var left := _clock(v.sick)
		var ill := Illnesses.get_record(v.illness)
		var name: String = Lang.t(ill.get("title", "[fx_ill_word]"))
		var tip := Lang.f("[fx_ill]", [name, roundi((v.sick_hunger - 1.0) * 100.0), roundi((v.sick_effort - 1.0) * 100.0), left])
		out.append([ItemIcons.picture(ill.get("icon", "sick") if ill.get("icon", "") != "" else "sick"), left, BAD, tip])
	# A cold, held beside the other (Vitals.cold_sick): the air colder.
	if v.cold_sick > 0.0:
		var left := _clock(v.cold_sick)
		var ill := Illnesses.get_record(v.cold_illness)
		var name: String = Lang.t(ill.get("title", "[fx_ill_word]"))
		out.append([ItemIcons.picture(ill.get("icon", "sick") if ill.get("icon", "") != "" else "sick"), left, BAD,
			Lang.f("[fx_ill_chill]", [name, roundi(v.sick_chill), left])])
	# Taking a chill, wet in the cold: how far towards a cold (Vitals.damp, its `damp_time`).
	var damp := Illnesses.of_damp()
	if not damp.is_empty() and v.damp > 0.0 and v.cold_sick <= 0.0:
		var share := roundi(clampf(v.damp / float(damp.damp_time), 0.0, 1.0) * 100.0)
		out.append([ItemIcons.picture("chilled"), "%d%%" % share, BAD, Lang.f("[fx_chilled]", [share])])


static func _body(who, v, out: Array) -> void:
	var cap := roundi(Vitals.HUNGRY_CAP)
	if v.asleep:
		out.append([ItemIcons.picture("sleep"), "x%s" % str(snappedf(v.sleep_rate, 0.1)), GOOD,
			Lang.f("[fx_asleep]", [str(snappedf(v.sleep_rate, 0.1))])])
	if v.satiety <= 0.0:
		out.append([ItemIcons.picture("food"), Lang.t("[fx_starving_word]"), BAD, Lang.t("[fx_starving]")])
	elif v.satiety < Vitals.HUNGRY:
		out.append([ItemIcons.picture("food"), Lang.t("[fx_hungry_word]"), BAD, Lang.f("[fx_hungry]", [cap])])
	elif v.satiety > Vitals.WELL_FED and v.water >= Vitals.THIRSTY and v.warmth >= Vitals.COLD:
		out.append([ItemIcons.picture("food"), Lang.t("[fx_fed_word]"), GOOD, Lang.t("[fx_fed]")])
	if v.water <= 0.0:
		out.append([ItemIcons.picture("water"), Lang.t("[fx_parched_word]"), BAD, Lang.t("[fx_parched]")])
	elif v.water < Vitals.THIRSTY:
		out.append([ItemIcons.picture("water"), Lang.t("[fx_thirsty_word]"), BAD, Lang.f("[fx_thirsty]", [cap])])
	if not v.asleep:
		if v.energy <= 0.0:
			out.append([ItemIcons.picture("sleep"), Lang.t("[fx_exhausted_word]"), BAD,
				Lang.f("[fx_exhausted]", [roundi((1.0 - Vitals.TIRED_PACE) * 100.0)])])
		elif v.energy < Vitals.SLEEPY:
			out.append([ItemIcons.picture("sleep"), Lang.t("[fx_sleepy_word]"), BAD, Lang.f("[fx_sleepy]", [cap])])
	if v.stamina < Vitals.TIRED:
		out.append([ItemIcons.picture("bolt"), Lang.t("[fx_breath_word]"), BAD,
			Lang.f("[fx_breath]", [roundi((1.0 - Vitals.TIRED_PACE) * 100.0)])])
	var inv = who.inventory
	if inv.overloaded():
		var slower := roundi((1.0 - inv.speed_factor()) * 100.0)
		out.append([ItemIcons.picture("weight"), "-%d%%" % slower, BAD,
			Lang.f("[fx_heavy]", [roundi(inv.weight()), roundi(inv.weight_limit), slower])])


static func _weather(who, v, out: Array) -> void:
	var felt: Array = who.felt
	if felt.size() == 6:
		var feel := int(felt[4])
		var kind := PLAIN
		var tip := Lang.f("[fx_feel]", [feel, roundi(Vitals.COMFY_LOW), roundi(Vitals.COMFY_HIGH)])
		tip += "\n" + Lang.f("[fx_air]", [int(felt[0])])
		if v.warmth < Vitals.FREEZING:
			kind = BAD
			tip += "\n" + Lang.t("[fx_freezing]")
		elif v.warmth < Vitals.COLD:
			kind = BAD
			tip += "\n" + Lang.f("[fx_cold]", [roundi(Vitals.HUNGRY_CAP)])
		elif v.warmth > Vitals.HOT:
			kind = BAD
			tip += "\n" + Lang.f("[fx_hot]", [roundi(Vitals.HOT_CAP)])
		elif feel >= Vitals.COMFY_LOW and feel <= Vitals.COMFY_HIGH:
			kind = GOOD
			tip += "\n" + Lang.t("[fx_comfy]")
		out.append([ItemIcons.picture("thermo"), "%d°" % feel, kind, tip])
		if bool(felt[5]):
			out.append([UiStyle.icon("drizzle"), "", BAD, Lang.t("[fx_swimming]")])
		var clothes := int(felt[2])
		if clothes >= SHOWN_DEGREES and not bool(felt[5]):
			out.append([_warmest(who), "+%d°" % clothes, GOOD, Lang.f("[fx_clothes]", [clothes])])
		var fire := int(felt[1])
		if fire >= SHOWN_DEGREES:
			out.append([ItemIcons.of_item(Items.with_prop("campfire")), "+%d°" % fire, GOOD, Lang.f("[fx_fire]", [fire])])
			if who.sources.has("fireside"):
				out.append([ItemIcons.picture("heart_gold"), "x%d" % roundi(Vitals.FIRESIDE_PACE), GOOD,
					Lang.f("[fx_fireside]", [roundi(Vitals.FIRESIDE_PACE), roundi(CharacterBase.FIRE_SLEEP_GOLD)])])
		if bool(felt[3]):
			out.append([UiStyle.icon("roof"), "+%d°" % roundi(Warmth.ROOF), GOOD, Lang.f("[fx_roof]", [roundi(Warmth.ROOF)])])
	if v.wet > WET_SHOWN:
		out.append([ItemIcons.picture("drop"), "%d%%" % roundi(v.wet * 100.0), BAD,
			Lang.f("[fx_wet]", [roundi(v.wet * 100.0), roundi(Warmth.WET_CHILL * v.wet)])])
	if who.walk_toil > 0.05:
		out.append([UiStyle.icon("wind"), "-%d%%" % roundi(who.walk_toil * 100.0), BAD, Lang.t("[fx_toil]")])


## Whole seconds as minutes and seconds, «8:05».
static func _clock(seconds: float) -> String:
	var s := ceili(seconds)
	return "%d:%02d" % [s / 60, s % 60]


## The picture of what gave timed effect `effect` (Character.sources), else of the first
## thing that gives it, else the interface's picture `fallback`.
static func _picture(who, effect: String, fallback: String) -> Texture2D:
	var id: String = who.sources.get(effect, "")
	if id == "" and not who.sources.has(effect):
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
