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
## long it lasts; the price of each step of progress and what the skills' levels add to it,
## the blocks to a level of building and what each ready blueprint takes (balance_steps.gd);
## the food against a day's hunger. Run it after changing tools, trees, materials,
## creatures, skills, recipes, ready blueprints or the rules' numbers;
## tests/unit/content/balance_test.gd holds the limits the tables must keep within.

const Content := preload("res://src/shared/content/content.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")
const Workshop := preload("res://src/shared/game/craft/workshop.gd")
const Vitals := preload("res://src/shared/game/player/vitals.gd")
const Rules := preload("res://src/shared/game/rules.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const ContentGraph := preload("res://src/shared/content/content_graph.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Blueprints := preload("res://src/shared/content/blueprints.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Mastery := preload("res://src/shared/game/craft/mastery.gd")
const Steps := preload("res://tools/balance_steps.gd")

const OUT := "res://docs/balance/GAME_BALANCE_TABLES.md"
## The classes of tools the tables go through, in this order, and what they are called.
const CLASSES := {"axe": "Axes", "pickaxe": "Pickaxes", "shovel": "Shovels", "scythe": "Scythes", "sickle": "Sickles",
	"hoe": "Hoes", "sword": "Swords", "knife": "Knives", "spear": "Spears", "sling": "Slings", "bow": "Bows", "rod": "Fishing rods", "leister": "Fish spears", "cast_net": "Fishing nets"}
## What the hands do at each stamina cost (Vitals.COSTS) in the tables of stamina.
const WORK_OF := {"chop": ["chop", "axe"], "dig": ["dig", "pickaxe"], "swing": ["hunt", "sword"]}
## The steps of progress priced (_steps), each from the one before it: a set of tools of what it is named by.
const METALS := {"stone": "Stone tools", "copper": "Copper", "bronze": "Bronze", "iron": "Iron", "steel": "Steel"}
const TOOL_SET := ["axe", "pickaxe", "shovel", "scythe", "sword"]
## The house priced beside them, and the step it is built after: the first with a forge, for the glass of its windows.
const HOUSE := "core:house"
const HOUSE_AFTER := "copper"
## What is counted of a step, for each its row: [what, whether the levels of the skills are asked for, how many times
## in a row a recipe is made before other work comes between (Steps.batch)].
const ROADS := [["the recipes alone", false, Steps.TENS], ["with the levels, other work between", true, Steps.TENS], ["with the levels, in a row", true, 0]]
## The work of the hands repeated for a level, by the role of its skill.
const LESSONS := {"chop": "Blows of an axe at a tree", "dig": "Blows of a pickaxe at stone", "gather": "Swings at the grass", "build": "New blocks by the blueprint"}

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
	out.append("the bounds the tables must keep within: `tests/unit/content/balance_test.gd`. Time is seconds of real time,")
	out.append("«S0» no skill, «S5» and «S10» the fifth and the last level of the skill of the work; stamina out of %d." % roundi(Vitals.MAX))
	out.append("")
	out.append_array(_tools())
	out.append_array(_chopping())
	out.append_array(_digging())
	out.append_array(_hunting())
	out.append_array(_pvp())
	out.append_array(_skills())
	out.append_array(_mastery())
	out.append_array(_stamina())
	out.append_array(_economy())
	out.append_array(_steps())
	out.append_array(_building())
	out.append_array(_blueprints())
	out.append_array(_food())
	return "\n".join(out) + "\n"


## The tool items of class `kind`, weakest first (by power, then by swing the slower first, then the one that
## wears out sooner).
func _of_class(kind: String) -> Array:
	var out: Array = []
	for id in Items.IDS:
		var it := Items.get_item(id)
		if it.get("tool", "none") == kind:
			out.append(it)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.power != b.power:
			return a.power < b.power
		if a.swing != b.swing:
			return a.swing > b.swing
		return a.durability < b.durability)
	return out


## The tools of class `kind`, one for each strength and pace of its blow: one that only lasts longer than the tool
## before it (an ivory handle) would say the same numbers again.
func _paces(kind: String) -> Array:
	var out: Array = []
	for it: Dictionary in _of_class(kind):
		if out.is_empty() or out[-1].power != it.power or out[-1].swing != it.swing:
			out.append(it)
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
	var axes := _paces("axe")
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
		var tools: Array = _paces(kind)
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
		weapons.append_array(_paces(kind))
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
		weapons.append_array(_paces(kind))
	for w: Dictionary in weapons:
		var dmg := maxi(1, w.power) * rules.pvp_damage
		var hits := ceili(Vitals.MAX / dmg)
		out.append("| %s | %d | %d | %d | %s |" % [Lang.t(w.title), w.power, dmg, hits, _f(hits * w.swing)])
	out.append("")
	return out


# --- Skills ---------------------------------------------------------------------------


func _skills() -> Array:
	var out: Array = ["## Skills: levels and their cost", "",
		"Points: seconds of useful work without the skill (a swing that did something; a recipe's time, the same one in a row less),",
		"or `each`: for a whole thing (an animal, a fish, a new block) or the least a recipe gives. The first level is `first` points, each",
		"next `growth` times dearer. The hours: the points as seconds of work, for building the swings of the blueprint that set so many",
		"blocks. What a level gives, as the share of levels of the skill's most: pace (×), cheaper in stamina, the chance of one more, a stronger blow, quality points (of what is got or the ceiling of what is made), care of the tool.", ""]
	out.append("| Skill | Work | Levels | first | growth | each | Points to 1 / 5 / 10 | Hours of work to 5 / 10 | At the last: pace | stamina | one more | blow | quality | care |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for sk: Dictionary in Skills.ALL:
		if Skills.is_hand(sk):
			continue
		out.append("| %s | %s | %d | %d | %s | %s | %d / %d / %d | %s / %s | ×%s | −%d%% | %d%% | +%d%% | +%d | %d%% |" % [Lang.t(sk.title), sk.role, sk.levels,
			roundi(sk.first), _f(sk.growth, 2), _f(sk.each) if sk.each > 0.0 else "—", roundi(Skills.need(sk, 1)), roundi(Skills.need(sk, 5)), roundi(Skills.need(sk, sk.levels)),
			_f(Steps.seconds_for(sk, Skills.need(sk, 5)) / 3600.0, 2), _f(Steps.seconds_for(sk, Skills.need(sk, sk.levels)) / 3600.0, 2), _f(1.0 + sk.speed, 2), roundi(sk.effort * 100.0),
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


func _mastery() -> Array:
	var out: Array = ["## Mastery of a kind of thing", "",
		"A thing made gives its kind a point and %s more for each level its recipe asks for; the same thing again gives less, as it gives" % _f(Mastery.PER_LEVEL, 2),
		"the skill of the work (down to %d%%). Counted here for things made in turn, none of the last %d again." % [roundi(SkillSet.REPEAT_LEAST * 100.0), SkillSet.REPEAT_MEMORY], ""]
	out.append("| Kind | Role | Recipes | Their levels | Things to hallmarks 1 / 2 / 3 / 4 / 5: the simplest | the hardest |")
	out.append("|---|---|---|---|---|---|")
	for kind: String in Mastery.KINDS:
		var sk := Skills.of_role(kind)
		var recipes := Crafting.RECIPES.filter(func(r: Dictionary) -> bool: return Mastery.kind_of(r.makes) == kind)
		var levels := recipes.map(func(r: Dictionary) -> int: return int(r.get("level", 0)))
		var counts := [levels.min(), levels.max()].map(func(level: int) -> String:
			var row := []
			for n in range(1, sk.levels + 1):
				row.append(str(ceili(Skills.need(sk, n) / Mastery.points_of({"level": level}))))
			return " / ".join(row))
		out.append("| %s | %s | %d | %d–%d | %s | %s |" % [Lang.t(sk.title), kind, recipes.size(), levels.min(), levels.max(), counts[0], counts[1]])
	out.append("")
	out.append("What a hallmark gives a thing of the best materials at the last level of the work's skill (%d without a hallmark; past %d a masterpiece," % [Quality.MAX, Quality.MAX])
	out.append("which swings no faster than one of %d, ×%s):" % [Quality.MAX, _f(Quality.faster(Quality.BEST), 2)])
	out.append("")
	out.append("| Hallmark | Better by | Quality | Lasts, warms |")
	out.append("|---|---|---|---|")
	var best := Skills.of_role(Mastery.KINDS[0])
	for n in int(best.levels) + 1:
		var q := Quality.MAX + roundi(best.quality * n / best.levels)
		out.append("| %s | +%d | %d | ×%s |" % ["—" if n == 0 else str(n), q - Quality.MAX, q, _f(Quality.lasts(q), 2)])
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
		var tools: Array = _paces(WORK_OF[action][1])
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


# --- The price of a step ---------------------------------------------------------------


func _steps() -> Array:
	var house := Blueprints.get_record(HOUSE)
	var out: Array = ["## The price of a step", "",
		"Minutes of the work itself: from bare hands to a set of tools of each metal (%s), step after step, and from" % ", ".join(TOOL_SET),
		"the %s step to the ready blueprint «%s». Walking, searching, carrying, eating and resting are not counted, nor the" % [METALS[HOUSE_AFTER].to_lower(), Lang.t(house.title)],
		"stations' fuel; how it is worked out: `tools/balance_steps.gd`.", "",
		"- The recipes alone: what the things take, as if every recipe were open.",
		"- With the levels: the work for the levels the recipes ask for is done on the way too. A recipe repeated teaches less",
		"  (×%s each time, down to ×%s) until other recipes come between: after every %d of it here, or never («in a row»)." % [_f(SkillSet.REPEAT_FADE, 2), _f(SkillSet.REPEAT_LEAST, 1), Steps.TENS],
		"- In stations: what a kiln, a forge, a bloomery or a rack does by itself with nobody by it, the minutes one slot of it is busy when",
		"  filled full each time (it has %d at once). No work of the player's, so it is not counted in all." % Items.get_item("tools:kiln").storage,
		"- Raw things: all that is used up; a bag carries %d kg. Tools worn out: in whole tools; a worn one is made again, which is counted." % roundi(Inventory.WEIGHT_LIMIT), ""]
	out.append("| Step | Counted | Gathering | Crafting | In stations | Building | In all, min | From the start | Raw things, kg (bags) | Tools worn out |")
	out.append("|---|---|---|---|---|---|---|---|---|---|")
	var legs := _legs()
	for step: String in legs:
		for i in ROADS.size():
			# A step that asks for no level costs the same whichever way it is gone.
			if ROADS[i][1] and legs[step][1].lessons.is_empty() and legs[step][2].lessons.is_empty():
				continue
			var leg: Dictionary = legs[step][i]
			out.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [step, ROADS[i][0], _min(leg.gather), _min(leg.craft), _min(leg.alone),
				_min(leg.build), _min(leg.all), _min(leg.start), _bags(leg.raw), _worn(leg.worn)])
	out.append("")
	out.append("### What the levels ask for on the way")
	out.append("")
	out.append("The work done only to open a level, before the step can go on; what it gives is kept and used where it can be.")
	out.append("")
	out.append("| Step | Level | Repeated for it | Times, other work between | Times in a row |")
	out.append("|---|---|---|---|---|")
	for step: String in legs:
		var rows := {}
		for i in [1, 2]:
			for l: Array in legs[step][i].lessons:
				var key := [l[0], l[2]]
				if not rows.has(key):
					rows[key] = [0, 0, 0]
				rows[key][0] = maxi(rows[key][0], l[1])
				rows[key][i] += l[3]
		for key: Array in rows:
			# A few more of what the step makes anyway are no price.
			if maxi(rows[key][1], rows[key][2]) >= Steps.TENS:
				out.append("| %s | %s %d | %s | %d | %d |" % [step, Lang.t(Skills.of_role(key[0]).title), rows[key][0],
					LESSONS[key[0]] if key[1] == "" else Lang.t(Crafting.get_recipe(key[1]).title), rows[key][1], rows[key][2]])
	out.append("")
	return out


## What each step costs: its name -> its _leg by each of ROADS.
func _legs() -> Dictionary:
	var out := {}
	var house := Blueprints.get_record(HOUSE)
	for metal: String in METALS:
		out[METALS[metal]] = []
	out[Lang.t(house.title)] = []
	for road: Array in ROADS:
		var p := _road(road)
		for metal: String in METALS:
			out[METALS[metal]].append(_leg(p, p.reach.bind(_set_of(metal))))
		p = _road(road)
		for metal: String in METALS.keys().slice(0, METALS.keys().find(HOUSE_AFTER) + 1):
			p.reach(_set_of(metal))
		out[Lang.t(house.title)].append(_leg(p, p.build.bind(house)))
	return out


## One starting out with bare hands, to go the way of `road` (ROADS).
func _road(road: Array) -> Steps:
	var p := Steps.new()
	p.levels = road[1]
	p.batch = road[2]
	return p


## What `go` costs `p`: its `spent` by kind, "all" and "start" (since bare hands) in seconds, "worn", "lessons".
func _leg(p: Steps, go: Callable) -> Dictionary:
	var spent := p.spent.duplicate()
	var worn := p.worn.duplicate()
	var before := p.seconds()
	p.lessons = []
	go.call()
	var out := {"all": p.seconds() - before, "start": p.seconds(), "worn": {}, "lessons": p.lessons}
	for kind: String in p.spent:
		out[kind] = p.spent[kind] - spent[kind]
	for kind: String in p.worn:
		out.worn[kind] = p.worn[kind] - worn.get(kind, 0.0)
	return out


## The set of tools of `metal`: what it makes none of, of wood.
func _set_of(metal: String) -> Array:
	return TOOL_SET.map(func(kind: String) -> String:
		var id := "tools:%s_%s" % [metal, kind]
		return id if Items.has(id) else "tools:wooden_" + kind)


func _min(sec: float) -> String:
	return _f(sec / 60.0)


func _bags(kg: float) -> String:
	return "%d (%s)" % [roundi(kg), _f(kg / Inventory.WEIGHT_LIMIT, 1 if kg < 10.0 * Inventory.WEIGHT_LIMIT else 0)]


func _worn(worn: Dictionary) -> String:
	var parts: PackedStringArray = []
	for kind: String in CLASSES:
		if worn.get(kind, 0.0) >= 0.05:
			parts.append("%s %s" % [CLASSES[kind].to_lower(), _f(worn[kind])])
	return ", ".join(parts) if not parts.is_empty() else "—"


# --- Building ------------------------------------------------------------------------


func _building() -> Array:
	var sk := Skills.of_role("build")
	var tiles := Crafting.get_recipe("materials:roof_tiles")
	var block := WorldActions.building_points(1)
	var out: Array = ["## Building: blocks to a level", "",
		"A block, a road, a fence or a thing set where none stood before gives %s point, by the blueprint and by hand alike. The lower ready" % _f(block),
		"blueprints: the blocks and things of all those opened below the level, each built once. The recipes of the trade teach it by their",
		"time: making %s once (%s s) is worth %s blocks, less when repeated." % [Lang.t(tiles.title).to_lower(), _f(tiles.time, 0), _f(Workshop.points_of(tiles) / block, 0)], ""]
	out.append("| Level | Points in all | Blocks | In the lower ready blueprints | Opens |")
	out.append("|---|---|---|---|---|")
	var lower := 0
	for n in int(sk.levels) + 1:
		var opens: PackedStringArray = []
		var own := 0
		for r: Dictionary in Blueprints.opened_at(n):
			opens.append(Lang.t(r.title))
			for count: int in Steps.materials_of(r).values():
				own += count
		for r: Dictionary in Crafting.RECIPES:
			if n > 0 and r.level == n and Crafting.skill_role(r) == "build":
				opens.append(Lang.t(r.title).to_lower())
		var points := Skills.need(sk, n)
		out.append("| %d | %d | %d | %d | %s |" % [n, roundi(points), ceili(points / block - 0.001), lower, ", ".join(opens)])
		lower += own
	out.append("")
	return out


func _blueprints() -> Array:
	var out: Array = ["## Ready blueprints: what a building takes", "",
		"All a blueprint is built of (walls, roof, doors, windows, hearth, lights; not the furniture), made from raw things with the stations",
		"standing, copper tools (a better one where copper does not take the ore) and no skill. The columns as in «The price of a step».", ""]
	out.append("| Blueprint | Level | Blocks and things | Raw things, kg (bags) | Gathering | Crafting | In stations | Building | In all, min |")
	out.append("|---|---|---|---|---|---|---|---|---|")
	var besides: PackedStringArray = []
	var all: Array = Blueprints.ALL.duplicate()
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.level < b.level or a.level == b.level and a.id < b.id)
	for r: Dictionary in all:
		var p := Steps.new()
		p.levels = false
		p.equipped = true
		p.skills.rate = 0.0
		p.give(_set_of("copper"))
		p.build(r)
		out.append("| %s | %d | %d | %s | %s | %s | %s | %s | %s |" % [Lang.t(r.title), r.level, p.swings.build, _bags(p.spent.raw),
			_min(p.spent.gather), _min(p.spent.craft), _min(p.spent.alone), _min(p.spent.build), _min(p.seconds())])
		for id: String in p.elsewhere:
			besides.append("%s ×%d (%s)" % [_title(id).to_lower(), ceili(p.elsewhere[id]), Lang.t(r.title)])
	out.append("")
	if not besides.is_empty():
		out.append("Not counted, as no recipe and no gathering gives it: %s." % ", ".join(besides))
		out.append("")
	return out


# --- Food -----------------------------------------------------------------------------


func _food() -> Array:
	var out: Array = ["## Food against hunger", "",
		"Satiety goes down by %d a game day (%d min of real time at the usual pace of the clock, 10 times slower than the 4-minute one)," % [roundi(Vitals.HUNGER_PER_DAY), roundi(Clock.DAY_LENGTH * Steps.CLOCK / 60.0)],
		"water by %d, healing %d a day with satiety above %d. A day: how many to eat in a game day so as not to go hungry." % [roundi(Vitals.THIRST_PER_DAY), roundi(Vitals.HEAL_PER_DAY), roundi(Vitals.WELL_FED)], ""]
	out.append("| Food | Satiety | Heals | Quenches | Weight | Spoils, days | A day | Satiety a kg |")
	out.append("|---|---|---|---|---|---|---|---|")
	var foods: Array = []
	for id in Items.IDS:
		var it := Items.get_item(id)
		if it.food > 0.0:
			foods.append(it)
	# Of one satiety by name: the sort keeps no order of its own, and a new food would shuffle them all.
	foods.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.food > b.food or (a.food == b.food and a.id < b.id))
	for it: Dictionary in foods:
		var spoils: float = it.get("spoils", 0.0)
		out.append("| %s | %d | %d | %d | %s | %s | %s | %d |" % [Lang.t(it.title), roundi(it.food), roundi(it.heal), roundi(it.get("drink", 0.0)),
			_f(it.weight, 2), _f(spoils, 1) if spoils > 0.0 else "never", _f(Vitals.HUNGER_PER_DAY / it.food, 1), roundi(it.food / maxf(0.01, it.weight))])
	out.append("")
	return out


## The name of item `id` in the language of the tables.
func _title(id: String) -> String:
	return Lang.t(Items.title(id))
