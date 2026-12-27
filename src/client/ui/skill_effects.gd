extends RefCounted
## What a skill does to its work at a level (`facts`): in words, the lines of the character window's skill tooltip
## (person_panel.gd) and of the skill's card in the knowledge book (knowledge_book.gd), and as small wells of a picture and
## a number under a caption, for the panel under the character tab (person_hints.gd); by the same formulas as SkillSet
## (pace, effort, extra, blow, aim, quality, care, health_bonus, carry_bonus, mend_boost, cure_bonus, guard, trail_cells),
## from the skill's record alone.

const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Quality := preload("res://src/shared/game/quality.gd")
const SkillSet := preload("res://src/shared/game/skill_set.gd")
const Vitals := preload("res://src/shared/game/vitals.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")

## The shares a level adds to that are told in percents: the skill's field, the caption, the sign of the number, its line
## in words, the picture, the same as a thing's wells have for it (FactChips.item_groups).
const SHARES := [
	["speed", "[skill_speed]", "+", "[by]", "hammer"],
	["effort", "[skill_effort]", "-", "[less_strength_per_swing]", "bolt"],
	["yield", "[skill_yield]", "", "[one_more_piece_chance]", "plus"],
	["might", "[skill_might]", "+", "[strikes_harder]", "power"],
	["aim", "[skill_aim]", "-", "[fewer_misses]", "target"],
	["stealth", "[skill_stealth]", "+", "[stalks_nearer]", "eye_off"],
]
const LATER := [
	["care", "[skill_care]", "-", "[the_tool_does_not_wear]", "shield"],
	["mend", "[skill_mend]", "+", "[medicines_heal_more]", "act_heal"],
	["cure", "[skill_cure]", "-", "[illness_passes_sooner]", "sick"],
	["guard", "[skill_guard]", "-", "[falls_ill_less]", "sick"],
]
## Those of the pictures that are the body's (ItemIcons.picture), the others are the interface's (UiStyle.icon).
const BODY := ["bolt", "sick", "heart", "weight"]


## The lines of what skill `sk` (a Skills record) does at `level`, each starting with a new
## line; "" when it does nothing yet.
static func lines(sk: Dictionary, level: int) -> String:
	return "".join(facts(sk, level).map(func(f: Array) -> String: return f[3]))


## The same as groups of wells (FactChips.show_groups), a caption over each.
static func groups(sk: Dictionary, level: int) -> Array:
	return facts(sk, level).map(func(f: Array) -> Array: return [f[1], [[f[0], f[2], false, f[3].strip_edges()]]])


## What skill `sk` does at `level`: [picture, caption, number, line in words] each, none of what it does not yet.
static func facts(sk: Dictionary, level: int) -> Array:
	var share := clampf(float(level) / maxi(1, int(sk.levels)), 0.0, 1.0)
	var out := []
	_shares(out, sk, share, SHARES)
	var trail := roundi(SkillSet.trail_cells(sk, level))
	if trail > 0:
		var back := roundi(trail * WorldData.CELL)
		out.append([_pic("paw"), "[skill_trail]", Lang.f("[m]", [back]), Lang.f("[shows_trails]", [back])])
	var most := float(sk.get("quality", 0.0))
	var better := roundi(most * share)
	if sk.role in Quality.GETS and better > 0:
		out.append([_pic("star"), "[quality]", "+%d" % better, Lang.f("[quality_of_what_you_get]", [better])])
	elif Skills.is_hand(sk) and better > 0:
		out.append([_pic("star"), "[quality]", "+%d" % better, "\n" + Lang.f("[new_things_better_by]", [better])])
	elif sk.role in Quality.MAKES:
		var cap := Quality.skill_cap(share, most)
		out.append([_pic("star"), "[quality]", Lang.f("[up_to_n]", [cap]), Lang.f("[quality_of_what_you_make]", [cap])])
	var hardier := floori(float(sk.get("health", 0.0)) * share / Vitals.CELL + 0.0001) * roundi(Vitals.CELL)
	if hardier > 0:
		out.append([_pic("heart"), "[health_n2]", "+%d" % hardier, Lang.f("[more_health]", [hardier])])
	var stronger := snappedf(float(sk.get("carry", 0.0)) * share, 0.1)
	if stronger > 0.0:
		out.append([_pic("weight"), "[skill_carry]", Lang.f("[plus_kg_s]", [str(stronger).trim_suffix(".0")]), Lang.f("[carries_more_kg]", [stronger])])
	_shares(out, sk, share, LATER)
	return out


## Adds to `out` what of `rows` (SHARES) skill `sk` gives at `share` of its levels.
static func _shares(out: Array, sk: Dictionary, share: float, rows: Array) -> void:
	for r: Array in rows:
		var n := roundi(float(sk.get(r[0], 0.0)) * share * 100.0)
		if n <= 0:
			continue
		var values := [n]
		var picture: String = r[4]
		if r[0] == "speed":
			var swims: bool = sk.role == "swim"
			values.push_front("[swims_faster_n2]" if swims else "[works_faster_n2]")
			picture = "go" if swims else picture
		out.append([_pic(picture), r[1], "%s%d%%" % [r[2], n], Lang.f(r[3], values)])


static func _pic(name: String) -> Texture2D:
	return ItemIcons.picture(name) if name in BODY else UiStyle.icon(name)
