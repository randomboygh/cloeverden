extends SceneTree
## Writes docs/balance/GAME_BALANCE_TABLES.md, the tables of the game's balance, from the data
## of every mod as the game loads it and by the same formulas the rules use (Tools.swing_time,
## Tools.hits_to, SkillSet.pace / effort / blow, Vitals.COSTS), so the tables say what the
## game does (docs/balance/GAME_BALANCE_DESIGN.md), and checks they are fresh:
##     godot --headless --path . --script res://tools/balance_report.gd             writes it
##     godot --headless --path . --script res://tools/balance_report.gd -- --check  fails when it is stale
## The tables: the tools by class and tier; the tree × axe × skill matrix (hits, seconds,
## stamina); the cell × pickaxe and × shovel matrices; the beast × weapon matrix at no skill
## and at the last level; players fighting; the skills' levels (points, hours of work, what
## each level does); the stamina of sustained work; what a tool costs to make against how
## long it lasts; the food against a day's hunger. Run it after changing tools, trees,
## materials, creatures, skills or the rules' numbers; tests/unit/balance_test.gd holds the
## limits the tables must keep within.

const Content := preload("res://src/shared/content/content.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const SkillSet := preload("res://src/shared/game/skill_set.gd")
const Vitals := preload("res://src/shared/game/vitals.gd")
const Rules := preload("res://src/shared/game/rules.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Clock := preload("res://src/shared/game/clock.gd")
const ContentGraph := preload("res://src/shared/content/content_graph.gd")
const Lang := preload("res://src/shared/content/lang.gd")

const OUT := "res://docs/balance/GAME_BALANCE_TABLES.md"
## The classes of tools the tables go through, in this order, and what they are called.
const CLASSES := {"axe": "Axes", "pickaxe": "Pickaxes", "shovel": "Shovels", "scythe": "Scythes", "sickle": "Sickles",
	"hoe": "Hoes", "sword": "Swords", "knife": "Knives", "spear": "Spears", "sling": "Slings", "bow": "Bows", "rod": "Fishing rods"}
## What the hands do at each stamina cost (Vitals.COSTS) in the tables of stamina.
const WORK_OF := {"chop": ["chop", "axe"], "dig": ["dig", "pickaxe"], "swing": ["hunt", "sword"]}

var graph: ContentGraph


func _init() -> void:
	var check := "--check" in OS.get_cmdline_user_args()
	graph = ContentGraph.new()
	# Titles are keys (`[tools.items.stone_axe]`, docs/systems/lang.md); the tables are
	# written in English (docs are, audit TEST-17), so the names are put into English words.
	Lang.use("en")
	var text := _report()
	# A scripted table left in the TranslationServer crashes the engine on the way out.
	Lang.drop()
	if check:
		if FileAccess.get_file_as_string(OUT) != text:
			printerr("stale: %s (run tools/balance_report.gd)" % OUT)
			quit(1)
			return
		print("fresh: %s" % OUT)
	else:
		DirAccess.make_dir_recursive_absolute(OUT.get_base_dir())
		var f := FileAccess.open(OUT, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("wrote %s" % OUT)
	quit(0)


func _report() -> String:
	var out: Array = []
	out.append("# Balance tables")
	out.append("")
	out.append("Written by `tools/balance_report.gd` from the data of every mod by the same formulas as the game's rules; do not")
	out.append("edit by hand (`-- --check` checks it is fresh). The formulas and what they mean: [GAME_BALANCE_DESIGN.md](GAME_BALANCE_DESIGN.md);")
	out.append("the bounds the tables must keep within: `tests/unit/balance_test.gd`. Time is seconds of real time,")
	out.append("«S0» no skill, «S5» and «S10» the fifth and the last level of the skill of the work; stamina out of %d." % roundi(Vitals.MAX))
	out.append("")
	out.append_array(_tools())
	out.append_array(_chopping())
	out.append_array(_digging())
	out.append_array(_hunting())
	out.append_array(_pvp())
	out.append_array(_skills())
	out.append_array(_stamina())
	out.append_array(_economy())
	out.append_array(_food())
	return "\n".join(out) + "\n"


## The tool items of class `kind`, weakest first (by power, then by swing the slower first).
func _of_class(kind: String) -> Array:
	var out: Array = []
	for id in Items.IDS:
		var it := Items.get_item(id)
		if it.get("tool", "none") == kind:
			out.append(it)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.power != b.power:
			return a.power < b.power
		return a.swing > b.swing)
	return out


func _era(id: String) -> String:
	var n: Variant = graph.era.get("items/" + id)
	return "—" if n == null else str(n)


func _f(x: float, digits := 1) -> String:
	return ("%." + str(digits) + "f") % x


## A skill set at level `n` of every skill.
func _at(n: int) -> SkillSet:
	var s := SkillSet.new()
	for sk: Dictionary in Skills.ALL:
		if n > 0:
			s.gain(sk.role, Skills.need(sk, n))
	return s


# --- Tools ---------------------------------------------------------------------------


func _tools() -> Array:
	var out: Array = ["## Tools by class", "",
		"Power: how much toughness a blow takes off (a tree, stone, a beast); for digging tools a blow on a cell tougher than",
		"the power lasts toughness/power times longer. Era: the step of progress by the content graph (0 hands, 1 stone, 3 copper, 4 bronze, 5 iron, 6 steel).", ""]
	out.append("| Class | Item | Power | Blow, s | Cells | Reach | Durability, blows | Era | Weight |")
	out.append("|---|---|---|---|---|---|---|---|---|")
	var hand: Dictionary = Tools.HAND
	out.append("| hands | %s | %d | %s | %d | %d | — | 0 | — |" % [Lang.t(hand.title), hand.power, _f(hand.swing, 2), hand.area, hand.reach])
	for kind: String in CLASSES:
		for it: Dictionary in _of_class(kind):
			var extra := ""
			if it.get("range", 0) > 0:
				extra = " (throw %d)" % it.range
			out.append("| %s | %s | %d | %s | %d | %d%s | %s | %s | %s |" % [CLASSES[kind], Lang.t(it.title), it.power, _f(it.swing, 2),
				it.area, it.reach, extra, str(it.durability) if it.durability > 0 else "—", _era(it.id), _f(it.weight, 1)])
	out.append("")
	return out


# --- Chopping -------------------------------------------------------------------------


func _chopping() -> Array:
	var out: Array = ["## Felling: tree × axe × skill", "",
		"Blows = ⌈the tree's toughness / the axe's power⌉; time = blows × the axe's blow × the skill's pace (S10 twice as fast);",
		"stamina = blows × the swing's cost (%d) × the skill's share (S10 %d%% cheaper). The felling skill does not change the blows:" % [roundi(Vitals.COSTS.chop), roundi(Skills.of_role("chop").effort * 100.0)],
		"the axes differ the same at any level, and the levels the same with any axe.", ""]
	var axes := _of_class("axe")
	var s0 := _at(0)
	var s10 := _at(Skills.of_role("chop").levels)
	var head := "| Tree | Toughness |"
	var line := "|---|---|"
	for a: Dictionary in axes:
		head += " %s: blows / s S0 / s S10 / stamina S0 / stamina S10 |" % Lang.t(a.title).replace(" axe", "")
		line += "---|"
	out.append(head)
	out.append(line)
	var species: Array = Trees.SPECIES.duplicate()
	species.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.hits < b.hits or (a.hits == b.hits and a.id < b.id))
	for sp: Dictionary in species:
		var row := "| %s | %d |" % [Lang.t(sp.title), sp.hits]
		for a: Dictionary in axes:
			var hits := Tools.hits_to(sp.hits, a.power)
			row += " %d / %s / %s / %s / %s |" % [hits, _f(hits * a.swing * s0.pace("chop")), _f(hits * a.swing * s10.pace("chop")),
				_f(hits * Vitals.cost_of("chop", s0.effort("chop")), 0), _f(hits * Vitals.cost_of("chop", s10.effort("chop")), 0)]
		out.append(row)
	out.append("")
	# The matrix the task asks for (section 14): one tree, every axe, every level.
	var oak: Dictionary = Trees.SPECIES[Trees.first(Trees.BROAD)]
	out.append("### Control table: %s (toughness %d), every axe at every level of felling" % [Lang.t(oak.title), oak.hits])
	out.append("")
	out.append("Seconds a tree (blows). The spec's sample check, a tree of toughness 8 with axes of 2/4/6, would give 4/2/2 blows:")
	out.append("a toughness of 8 is too small against the best axe, so the trees' goes from %d to %d." % [species[0].hits, species[-1].hits])
	out.append("")
	var chop := Skills.of_role("chop")
	head = "| Level | Pace |"
	line = "|---|---|"
	for a: Dictionary in axes:
		head += " %s (power %d) |" % [Lang.t(a.title).replace(" axe", ""), a.power]
		line += "---|"
	out.append(head)
	out.append(line)
	for n in chop.levels + 1:
		var s := _at(n)
		var row := "| %d | ×%s |" % [n, _f(s.boost("chop"), 2)]
		for a: Dictionary in axes:
			var hits := Tools.hits_to(oak.hits, a.power)
			row += " %s (%d) |" % [_f(hits * a.swing * s.pace("chop")), hits]
		out.append(row)
	out.append("")
	return out


# --- Digging --------------------------------------------------------------------------


func _digging() -> Array:
	var out: Array = ["## Digging: cell × tool × skill", "",
		"Seconds a cell = blow × max(1, toughness / power) × the skill's pace; «—» the tool does not take it (hardness above",
		"the power, or not the class). Hands dig soft ground %s times slower than their swing." % _f(Tools.HAND.slow, 1), ""]
	for kind in ["pickaxe", "shovel"]:
		var tools: Array = _of_class(kind)
		if kind == "shovel":
			tools.push_front(Tools.HAND)
		var s0 := _at(0)
		var s10 := _at(Skills.of_role("dig").levels)
		var head := "| Cell | Hardness | Toughness |"
		var line := "|---|---|---|"
		for t: Dictionary in tools:
			head += " %s: s S0 / s S10 |" % Lang.t(t.title)
			line += "---|"
		out.append("### %s" % ("With a pickaxe" if kind == "pickaxe" else "With a shovel and the hands"))
		out.append("")
		out.append(head)
		out.append(line)
		for m in Mat.COUNT:
			var rec: Dictionary = Mat.RECORDS[m]
			if rec.dig != kind:
				continue
			var row := "| %s | %d | %s |" % [Lang.t(rec.title), rec.hardness, _f(Tools.toughness(m), 0)]
			for t: Dictionary in tools:
				if Tools.can_dig(t, m):
					row += " %s / %s |" % [_f(Tools.swing_time(t, m) * s0.pace("dig"), 2), _f(Tools.swing_time(t, m) * s10.pace("dig"), 2)]
				else:
					row += " — |"
			out.append(row)
		out.append("")
	return out


# --- Hunting --------------------------------------------------------------------------


func _hunting() -> Array:
	var hunt := Skills.of_role("hunt")
	var out: Array = ["## Hunting: beast × weapon × skill", "",
		"Blow = the weapon's power, with the hunting skill × (1 + %s × the share of levels), rounded; blows = ⌈health / blow⌉; time: blows" % _f(hunt.might, 2),
		"in a row × swing × pace (no chase: a wounded beast flees %s s). Beasts do not hit the player: a fight with them is time and a chase." % _f(8.0, 0), ""]
	var weapons: Array = []
	for kind in ["sword", "knife", "spear", "sling", "bow"]:
		weapons.append_array(_of_class(kind))
	weapons.push_front(Tools.HAND)
	var s0 := _at(0)
	var s10 := _at(hunt.levels)
	var head := "| Beast | Health |"
	var line := "|---|---|"
	for w: Dictionary in weapons:
		head += " %s: blows S0 (s) / blows S10 (s) |" % Lang.t(w.title)
		line += "---|"
	out.append(head)
	out.append(line)
	var kinds: Array = AiRules.SPECIES.keys()
	kinds.sort_custom(func(a: String, b: String) -> bool: return AiRules.SPECIES[a].health < AiRules.SPECIES[b].health)
	for kind: String in kinds:
		var a: Dictionary = AiRules.SPECIES[kind]
		if a.health <= 0:
			continue
		var row := "| %s | %d |" % [Lang.t(a.title), a.health]
		for w: Dictionary in weapons:
			var h0 := Tools.hits_to(a.health, s0.blow("hunt", w.power))
			var h10 := Tools.hits_to(a.health, s10.blow("hunt", w.power))
			row += " %d (%s) / %d (%s) |" % [h0, _f(h0 * w.swing * s0.pace("hunt")), h10, _f(h10 * w.swing * s10.pace("hunt"))]
		out.append(row)
	out.append("")
	return out


# --- PvP ------------------------------------------------------------------------------


func _pvp() -> Array:
	var rules := Rules.new()
	var out: Array = ["## Player against player", "",
		"Damage = the weapon's power × `pvp_damage` (%d) of %d health; skills do not change a blow on a player, there is no armour. Blows to death and" % [rules.pvp_damage, roundi(Vitals.MAX)],
		"seconds of blows in a row (each one hit).", ""]
	out.append("| Weapon | Power | Damage | Blows | Seconds |")
	out.append("|---|---|---|---|---|")
	var weapons: Array = [Tools.HAND]
	for kind in ["sword", "knife", "spear", "sling", "bow"]:
		weapons.append_array(_of_class(kind))
	for w: Dictionary in weapons:
		var dmg := maxi(1, w.power) * rules.pvp_damage
		var hits := ceili(Vitals.MAX / dmg)
		out.append("| %s | %d | %d | %d | %s |" % [Lang.t(w.title), w.power, dmg, hits, _f(hits * w.swing)])
	out.append("")
	return out


# --- Skills ---------------------------------------------------------------------------


func _skills() -> Array:
	var out: Array = ["## Skills: levels and their cost", "",
		"Points: seconds of useful work without the skill (a swing that did something; a recipe's time, the same one in a row less;",
		"a whole thing `each`). The first level is `first` points, each next `growth` times dearer. What a level gives, as the share",
		"of levels of the skill's most: pace (×), cheaper in stamina, the chance of one more, a stronger blow, quality points (of what is got or the ceiling of what is made), care of the tool.", ""]
	out.append("| Skill | Work | Levels | first | growth | Points to 1 / 5 / 10 | Hours of work to 5 / 10 | At the last: pace | stamina | one more | blow | quality | care |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for sk: Dictionary in Skills.ALL:
		out.append("| %s | %s | %d | %d | %s | %d / %d / %d | %s / %s | ×%s | −%d%% | %d%% | +%d%% | +%d | %d%% |" % [Lang.t(sk.title), sk.role, sk.levels,
			roundi(sk.first), _f(sk.growth, 2), roundi(Skills.need(sk, 1)), roundi(Skills.need(sk, 5)), roundi(Skills.need(sk, sk.levels)),
			_f(Skills.need(sk, 5) / 3600.0, 2), _f(Skills.need(sk, sk.levels) / 3600.0, 2), _f(1.0 + sk.speed, 2), roundi(sk.effort * 100.0),
			roundi(sk.yield * 100.0), roundi(sk.might * 100.0), roundi(sk.quality), roundi(sk.care * 100.0)])
	out.append("")
	var chop := Skills.of_role("chop")
	out.append("### The curve of one skill (%s)" % Lang.t(chop.title))
	out.append("")
	out.append("| Level | Points in all | Minutes of work | Pace | Stamina a swing | Chance of one more | Care |")
	out.append("|---|---|---|---|---|---|---|")
	for n in chop.levels + 1:
		var s := _at(n)
		out.append("| %d | %d | %s | ×%s | %d%% | %d%% | %d%% |" % [n, roundi(Skills.need(chop, n)), _f(Skills.need(chop, n) / 60.0, 0),
			_f(s.boost("chop"), 2), roundi(s.effort("chop") * 100.0), roundi(s.extra_chance("chop") * 100.0), roundi(s.care_chance("chop") * 100.0)])
	out.append("")
	return out


# --- Stamina --------------------------------------------------------------------------


func _stamina() -> Array:
	var out: Array = ["## Stamina of work without a break", "",
		"Rest %s/s, while working (%s s after a paid swing) %s/s. Spent a second = the swing's cost × the skill's share /" % [_f(Vitals.REST, 0), _f(Vitals.BUSY, 1), _f(Vitals.REST * Vitals.WORK_REST, 0)],
		"the swing's time; work that spends less than the rest gives does not tire at all («∞»). Seconds to zero: from a full %d. A better" % roundi(Vitals.MAX),
		"tool does more a swing, it does not spend less: the cost of one tree or cell falls with the tool (fewer blows) and the skill (a cheaper swing).", ""]
	out.append("| Work | Tool | Swing cost S0 / S10 | Blow, s | Spent a s S0 / S10 | Seconds to zero S0 / S10 |")
	out.append("|---|---|---|---|---|---|")
	for action: String in WORK_OF:
		var role: String = WORK_OF[action][0]
		var tools: Array = _of_class(WORK_OF[action][1])
		if action != "chop":
			tools.push_front(Tools.HAND)
		var s0 := _at(0)
		var s10 := _at(Skills.of_role(role).levels)
		for t: Dictionary in tools:
			var swing: float = t.swing
			if action == "dig":
				swing = Tools.swing_time(t, Mat.STONE if t.tool == "pickaxe" else Mat.DIRT)
			var c0 := Vitals.cost_of(action, s0.effort(role))
			var c10 := Vitals.cost_of(action, s10.effort(role))
			var d0 := c0 / (swing * s0.pace(role)) - Vitals.REST * Vitals.WORK_REST
			var d10 := c10 / (swing * s10.pace(role)) - Vitals.REST * Vitals.WORK_REST
			out.append("| %s | %s | %s / %s | %s | %s / %s | %s / %s |" % [action, Lang.t(t.title), _f(c0), _f(c10), _f(swing, 2),
				_f(d0), _f(d10), _f(Vitals.MAX / d0, 0) if d0 > 0.0 else "∞", _f(Vitals.MAX / d10, 0) if d10 > 0.0 else "∞"])
	out.append("")
	return out


# --- Economy --------------------------------------------------------------------------


func _economy() -> Array:
	var out: Array = ["## A tool's cost against its life", "",
		"The first recipe of each tool: what it takes, where and how many seconds; depth: steps of making from the start (the graph);",
		"blows a thing of the recipe: durability / the number of things taken (how much work each thing of the recipe buys).", ""]
	out.append("| Item | The recipe takes | Station | Time, s | Depth | Durability | Blows a thing of the recipe | Mended |")
	out.append("|---|---|---|---|---|---|---|---|")
	for kind: String in CLASSES:
		for it: Dictionary in _of_class(kind):
			var r := {}
			for rec: Dictionary in Crafting.RECIPES:
				if rec.makes == it.id:
					r = rec
					break
			if r.is_empty():
				continue
			var needs: Array = []
			var n := 0
			for id: String in r.needs:
				needs.append("%s ×%d" % [_title(id), r.needs[id]])
				n += int(r.needs[id])
			var repair: Array = []
			for id: String in it.repair:
				repair.append("%s ×%d" % [_title(id), it.repair[id]])
			var depth: Variant = graph.reached.get("items/" + it.id)
			out.append("| %s | %s | %s | %s | %s | %d | %d | %s |" % [Lang.t(it.title), ", ".join(needs), _title(r.at) if r.at != "" else "hands",
				_f(r.time, 0), str(depth) if depth != null else "—", it.durability, it.durability / maxi(1, n), ", ".join(repair) if not repair.is_empty() else "—"])
	out.append("")
	return out


# --- Food -----------------------------------------------------------------------------


func _food() -> Array:
	var out: Array = ["## Food against hunger", "",
		"Satiety goes down by %d a game day (%d min of real time at the usual pace of the clock, 10 times slower than the 4-minute one)," % [roundi(Vitals.HUNGER_PER_DAY), roundi(Clock.DAY_LENGTH * 10.0 / 60.0)],
		"water by %d, healing %d a day with satiety above %d. A day: how many to eat in a game day so as not to go hungry." % [roundi(Vitals.THIRST_PER_DAY), roundi(Vitals.HEAL_PER_DAY), roundi(Vitals.WELL_FED)], ""]
	out.append("| Food | Satiety | Heals | Quenches | Weight | Spoils, days | A day | Satiety a kg |")
	out.append("|---|---|---|---|---|---|---|---|")
	var foods: Array = []
	for id in Items.IDS:
		var it := Items.get_item(id)
		if it.food > 0.0:
			foods.append(it)
	foods.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.food > b.food)
	for it: Dictionary in foods:
		var spoils: float = it.get("spoils", 0.0)
		out.append("| %s | %d | %d | %d | %s | %s | %s | %d |" % [Lang.t(it.title), roundi(it.food), roundi(it.heal), roundi(it.get("drink", 0.0)),
			_f(it.weight, 2), _f(spoils, 1) if spoils > 0.0 else "never", _f(Vitals.HUNGER_PER_DAY / it.food, 1), roundi(it.food / maxf(0.01, it.weight))])
	out.append("")
	return out


## The name of item `id` in the language of the tables.
func _title(id: String) -> String:
	return Lang.t(Items.title(id))
