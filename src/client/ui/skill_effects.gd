extends RefCounted
## What a skill does to its work at a level, in words: the lines of the character window's
## skill tooltip (person_panel.gd) and of the skill's card in the knowledge book
## (knowledge_book.gd), by the same formulas as SkillSet (pace, effort, extra, blow, aim,
## quality, care, health_bonus, carry_bonus, mend_boost, cure_bonus, guard, trail_cells), from the skill's record alone.

const Lang := preload("res://src/shared/content/lang.gd")
const Quality := preload("res://src/shared/game/quality.gd")
const SkillSet := preload("res://src/shared/game/skill_set.gd")
const Vitals := preload("res://src/shared/game/vitals.gd")
const Skills := preload("res://src/shared/content/skills.gd")


## The lines of what skill `sk` (a Skills record) does at `level`, each starting with a new
## line; "" when it does nothing yet.
static func lines(sk: Dictionary, level: int) -> String:
	var share := clampf(float(level) / maxi(1, int(sk.levels)), 0.0, 1.0)
	var text := ""
	var faster := roundi(float(sk.get("speed", 0.0)) * share * 100.0)
	if faster > 0:
		text += Lang.f("[by]", ["[swims_faster_n2]" if sk.role == "swim" else "[works_faster_n2]", faster])
	var cheaper := roundi(float(sk.get("effort", 0.0)) * share * 100.0)
	if cheaper > 0:
		text += Lang.f("[less_strength_per_swing]", [cheaper])
	var more := roundi(float(sk.get("yield", 0.0)) * share * 100.0)
	if more > 0:
		text += Lang.f("[one_more_piece_chance]", [more])
	var harder := roundi(float(sk.get("might", 0.0)) * share * 100.0)
	if harder > 0:
		text += Lang.f("[strikes_harder]", [harder])
	var surer := roundi(float(sk.get("aim", 0.0)) * share * 100.0)
	if surer > 0:
		text += Lang.f("[fewer_misses]", [surer])
	var nearer := roundi(float(sk.get("stealth", 0.0)) * share * 100.0)
	if nearer > 0:
		text += Lang.f("[stalks_nearer]", [nearer])
	var trail := roundi(SkillSet.trail_cells(sk, level))
	if trail > 0:
		text += Lang.f("[shows_trails]", [trail])
	var most := float(sk.get("quality", 0.0))
	var better := roundi(most * share)
	if sk.role in Quality.GETS and better > 0:
		text += Lang.f("[quality_of_what_you_get]", [better])
	elif Skills.is_hand(sk) and better > 0:
		text += "\n" + Lang.f("[new_things_better_by]", [better])
	elif sk.role in Quality.MAKES:
		text += Lang.f("[quality_of_what_you_make]", [Quality.skill_cap(share, most)])
	var spared := roundi(float(sk.get("care", 0.0)) * share * 100.0)
	if spared > 0:
		text += Lang.f("[the_tool_does_not_wear]", [spared])
	var hardier := floori(float(sk.get("health", 0.0)) * share / Vitals.CELL + 0.0001) * roundi(Vitals.CELL)
	if hardier > 0:
		text += Lang.f("[more_health]", [hardier])
	var stronger := snappedf(float(sk.get("carry", 0.0)) * share, 0.1)
	if stronger > 0.0:
		text += Lang.f("[carries_more_kg]", [stronger])
	var mends := roundi(float(sk.get("mend", 0.0)) * share * 100.0)
	if mends > 0:
		text += Lang.f("[medicines_heal_more]", [mends])
	var cures := roundi(float(sk.get("cure", 0.0)) * share * 100.0)
	if cures > 0:
		text += Lang.f("[illness_passes_sooner]", [cures])
	var guarded := roundi(float(sk.get("guard", 0.0)) * share * 100.0)
	if guarded > 0:
		text += Lang.f("[falls_ill_less]", [guarded])
	return text
