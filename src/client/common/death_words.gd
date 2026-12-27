extends RefCounted
## The words of a death and of the life it ended, for whatever tells of them: a cross on the ground
## (SignLabels), the death screen, the host's journal of fights (FightsPage), «Testing» (PlayPage), the way to the
## sack (SackWay).

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const Plants := preload("res://src/shared/content/plants.gd")

## The statistics shown, in order, as [name in Character.life, caption, the forms of
## the noun counted (one, two, five), the cross's phrase with the value as %s]; "days"
## and "walked" always, the rest when there are any.
const STATS := [["days", "[lived]", [], ""], ["walked", "[walked]", [], "[walked_s]"],
	["dug", "[dug]", ["[block_1]", "[block_2]", "[block_5]"], "[dug_s]"],
	["built", "[built]", ["[block_1]", "[block_2]", "[block_5]"], "[built_s]"],
	["trees", "[chopped]", ["[tree_1]", "[tree_2]", "[tree_5]"], "[chopped_s]"],
	["got", "[mined]", ["[item_1]", "[item_2]", "[item_5]"], "[mined_s]"],
	["crafted", "[crafted]", ["[item_1]", "[item_2]", "[item_5]"], "[crafted_s]"],
	["eaten", "[ate]", ["[time_1]", "[time_2]", "[time_5]"], "[ate_s]"],
	["jumps", "[jumped]", ["[time_1]", "[time_2]", "[time_5]"], "[jumped_s]"]]
## The causes of death (Vitals.hurt_by) as a cross names them (grave_text).
const GRAVE_CAUSES := {"hunger": "[hunger_n2]", "thirst": "[thirst_n2]", "cold": "[cold]", "fire": "[fire]",
	"water": "[water_n2]", "fall": "[a_fall_from_a_height]"}


## What a cross says of the one who died there (`g`, Placed.grave_record), in the language
## in use: their name, the day they died and how long they lived, the cause, how far they
## walked, then the two largest counts of that life on a line. A cross no death is known of
## (day 0: one set down by a world's plan, the demo world's churchyard) names only a traveller.
static func grave_text(g: Dictionary) -> String:
	var called := str(g.get("name", ""))
	var lines: Array[String] = [Lang.f("[here_lies]", [called]) if called != "" else Lang.t("[here_lies_a_traveller]")]
	if int(g.get("day", 0)) <= 0 and called == "":
		return lines[0]
	lines.append(Lang.f("[day_lived]", [int(g.get("day", 0)), lasts(float(g.get("days", 0.0)))]))
	lines.append(Lang.f("[cause]", [cause_word(str(g.get("cause", "")))]))
	var life: Dictionary = g.get("life", {})
	var counts: Array = []
	for st: Array in STATS:
		if st[0] != "days" and st[0] != "walked" and float(life.get(st[0], 0.0)) > 0.0:
			counts.append(st)
	counts.sort_custom(func(a: Array, b: Array) -> bool: return float(life[a[0]]) > float(life[b[0]]))
	if float(life.get("walked", 0.0)) > 0.0:
		lines.append(Lang.f(STATS[1][3], [value("walked", float(life.walked), [])]))
	var said: Array[String] = []
	for st: Array in counts.slice(0, 2):
		said.append(Lang.f(st[3], [value(st[0], float(life[st[0]]), st[2])]))
	if not said.is_empty():
		lines.append(" · ".join(said))
	return "\n".join(lines)


## The cause of a death (Vitals.hurt_by) as a cross and the host's journal (FightsPage) say it, a noun: «голод», «волк»,
## «игрок «Имя»».
static func cause_word(cause: String) -> String:
	if cause.begins_with("player:"):
		var by := cause.substr(7)
		return Lang.f("[player]", [by]) if by != "" else Lang.t("[another_player]")
	if cause.begins_with("animal:"):
		var spec: Dictionary = AiRules.SPECIES.get(cause.substr(7), {})
		return Lang.t(str(spec.get("title", "[beast]"))).to_lower()
	if cause.begins_with("plant:"):
		return Lang.t(str(Plants.BY_ID.get(cause.substr(6), {}).get("title", "[unknown]"))).to_lower()
	return Lang.t(GRAVE_CAUSES.get(cause, "[unknown]"))


## A statistic `v` of `name` as it is shown: time lived, a distance, else a count of
## the noun in `forms`.
static func value(name: String, v: float, forms: Array) -> String:
	match name:
		"days":
			return lasts(v)
		"walked":
			return Measure.distance(v)
	var n := roundi(v)
	return "%d %s" % [n, Lang.t(Lang.counted(n, forms))]


## `d` game days as "2 дн 5 ч", "5 ч 20 мин" or "40 мин".
static func lasts(d: float) -> String:
	var minutes := roundi(d * 24.0 * 60.0)
	if minutes >= 24 * 60:
		return Lang.f("[d_h]", [minutes / (24 * 60), (minutes / 60) % 24])
	if minutes >= 60:
		return Lang.f("[h_min]", [minutes / 60, minutes % 60])
	return Lang.f("[min]", [minutes])
