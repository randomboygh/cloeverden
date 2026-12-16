extends RefCounted
## Recipes: what is made by hand, at a workbench, in a kiln, read from
## `content/*/data/recipes.yaml` (see Content; plan/design/crafting.md). A recipe makes
## `count` of item `makes`, and its by-products `also` each by its chance (see outputs),
## from the items of `needs`, used up, in `time` seconds, with the items of `keeps` in the
## bag, not used up, by hand or at the station `at` (an item with a `prop` that stores
## nothing, placed in the world; one that `serves` it does too), with a tool of each class
## of `tools` in the bag. A recipe is known once every item it needs has been in the bag
## and the skill of its work has reached its `level` (decision 202; see Knowledge), unless
## no item of the world is a tool it asks for (`possible`).
## Shared, so the server can check the same rules.

const Content := preload("res://src/shared/content/content.gd")
## The names of the seasons by index, as Clock.SEASON_IDS.
const SEASON_IDS := ["spring", "summer", "autumn", "winter"]
const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Skills := preload("res://src/shared/content/skills.gd")

## Records in the order of the data files, and by id.
static var RECIPES: Array = []
static var BY_ID := {}


static func _static_init() -> void:
	refresh()


static func refresh() -> void:
	RECIPES = Content.records("recipes")
	BY_ID = {}
	for r in RECIPES:
		BY_ID[r.id] = r


static func get_recipe(id: String) -> Dictionary:
	return BY_ID.get(id, {})


## Recipe id `id` as it is called now (the recipes' `was`, see Content.canon).
static func canon(id: String) -> String:
	return Content.canon("recipes", id)


## Whether recipe `r` can be made with the bundles loaded: some item is a tool of each
## class it asks for. A world without some bundles may have none (a recipe that needs a
## knife, without the knife's bundle); its station is always there, as `at` binds the
## recipe's bundle to the station's.
static func possible(r: Dictionary) -> bool:
	for kind: String in r.tools:
		if not Items.TOOL_TITLES.has(kind):
			return false
	return true


## The skill (SkillSet role) whose level opens recipe `r`: its `skill`, else the work's
## own (cooking for what is cooked, the craft for the rest; Workshop.role_of).
static func skill_role(r: Dictionary) -> String:
	var role: String = r.get("skill", "")
	if role != "":
		return role
	return work_role(r)


## The skill (SkillSet role) recipe `r` is the work of: its `skill` when that is a skill of
## making things (`group` make: a copper axe at the workbench is the smith's, a dye on a
## fire the craft's, salting the cook's), else cooking for what is cooked, else the skill
## of its station (the smith's at a forge, a bloomery, an anvil: the station's `skill`)
## when such a skill is loaded, else the craft. A recipe opened by a skill of getting
## things (gathering, chopping, digging) is still the work of its station.
static func work_role(r: Dictionary) -> String:
	var own: String = r.get("skill", "")
	if own != "" and Skills.of_role(own).get("group", "") == "make":
		return own
	if r.get("process", "craft") == "cook":
		return "cook"
	var at: String = r.get("at", "")
	if at != "":
		var role: String = Items.get_item(at).get("skill", "")
		if role != "" and not Skills.of_role(role).is_empty():
			return role
	return "craft"


## Whether skills `skills` (a SkillSet; null: no skills, as in tests of the bag alone) have
## reached the level recipe `r` opens at: the best level ever, so a faded skill keeps it.
static func level_reached(r: Dictionary, skills) -> bool:
	var need: int = r.get("level", 0)
	if need <= 0 or skills == null or Skills.of_role(skill_role(r)).is_empty():
		return true
	return skills.best_level_of(skill_role(r)) >= need


## Whether a character who has seen the items of `seen` (id -> true), with skills `skills`,
## knows recipe `r`: one that cannot be made in this world (`possible`) never is, nor shown.
static func is_known(r: Dictionary, seen: Dictionary, skills = null) -> bool:
	if not possible(r) or not level_reached(r, skills):
		return false
	for id in r.needs:
		if not seen.has(id):
			return false
	return true


## What bag `inv` lacks for recipe `r`, of what it uses up and what it keeps: item id ->
## how many more.
static func missing(r: Dictionary, inv) -> Dictionary:
	var wants: Dictionary = r.needs.duplicate()
	for id in r.keeps:
		wants[id] = wants.get(id, 0) + r.keeps[id]
	var out := {}
	for id in wants:
		var short: int = wants[id] - inv.count(id)
		if short > 0:
			out[id] = short
	return out


## The first class of tool recipe `r` needs that bag `inv` holds none of, "" when it holds
## one of each.
static func lacks_tool(r: Dictionary, inv) -> String:
	for kind: String in r.tools:
		if not Tools.holds(inv, kind):
			return kind
	return ""


## Whether recipe `r` can be started now with bag `inv` and the stations near
## (`stations`: station item id -> true); cheaper than why_not, for the craft grid.
static func can_make(r: Dictionary, inv, stations: Dictionary, season := -1) -> bool:
	return in_season(r, season) and (r.at == "" or stations.has(r.at)) and lacks_tool(r, inv) == "" and missing(r, inv).is_empty()


## Whether recipe `r` may be made in season `season` (an index of Clock.SEASON_IDS; -1 any):
## a recipe with `seasons` only in those.
static func in_season(r: Dictionary, season: int) -> bool:
	var only: Array = r.get("seasons", [])
	return season < 0 or only.is_empty() or only.has(SEASON_IDS[season])


## Why recipe `r` cannot be started now (a line, for the window); "" when it can.
static func why_not(r: Dictionary, inv, stations: Dictionary, season := -1) -> String:
	if not in_season(r, season):
		return Lang.line("[not_in_this_season]", [])
	if r.at != "" and not stations.has(r.at):
		return Lang.line("[needs_a_station]", [Items.title(r.at)])
	var kind := lacks_tool(r, inv)
	if kind != "":
		return Lang.line("[needs_a_tool]", [Items.tool_title(kind)])
	var short := missing(r, inv)
	if not short.is_empty():
		return Lang.line("[missing]", [amounts_text(short)])
	return ""


## "2 Ветка, 1 Верёвка" for a mapping of item ids to how many, as a line (Lang.line), so
## the reader sees the titles in their language.
static func amounts_text(amounts: Dictionary) -> String:
	var parts: PackedStringArray = []
	var values := []
	for id in amounts:
		parts.append("%d %s")
		values.append_array([amounts[id], Items.title(id)])
	return Lang.line(", ".join(parts), values)


## Takes the materials of recipe `r` out of bag `inv` (what it keeps stays); false (and
## nothing taken) when something is missing. With `took` (an Array) the stacks taken are
## noted in it as Inventory.remove notes them, with their wear and age.
static func take(r: Dictionary, inv, took: Variant = null) -> bool:
	if not missing(r, inv).is_empty():
		return false
	for id in r.needs:
		inv.remove(id, r.needs[id], took)
	return true


## The water a vessel recipe `r` makes holds (Items.holds of what it makes), from the
## water in the stacks its job took (`took`, as CraftQueue keeps them: [id, count, worn,
## quality]) less its `boils_off`, at least one; a job of an older save with no stacks
## kept makes it full.
static func water_out(r: Dictionary, took: Array) -> int:
	var most := Items.holds(r.makes) * int(r.count)
	var water := 0
	var any := false
	for t in took:
		if t is Array and t.size() > 0 and Items.holds(t[0]) > 0:
			any = true
			var worn: int = t[2] if t.size() > 2 else 0
			water += maxi(0, Items.holds(t[0]) - worn) * int(t[1])
	if not any:
		return most
	return clampi(roundi(water * (1.0 - float(r.get("boils_off", 0.0)))), 1, most)


## What the job of serial `n` (see CraftQueue) of recipe `r` gives: item id -> how many, its
## `count` of what it makes and each by-product that comes (see comes).
static func outputs(r: Dictionary, n: int) -> Dictionary:
	var out := {r.makes: r.count}
	for i in r.also.size():
		if comes(r, n, i):
			out[r.also[i].item] = out.get(r.also[i].item, 0) + r.also[i].count
	return out


## Whether by-product `i` of recipe `r` comes out of the job of serial `n`: under its
## chance by a hash of the recipe, the job and the entry, never by a random number, so the
## server and the client agree.
static func comes(r: Dictionary, n: int, i: int) -> bool:
	var chance: float = r.also[i].chance
	if chance >= 1.0:
		return true
	var h := (String(r.id).hash() + n * 374761393 + i * 668265263) & 0x7FFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
	h = (h ^ (h >> 16)) & 0xFFFFFF
	return h / float(1 << 24) < chance


## What is wrong with the loaded recipes for the engine: a station that is none, wear
## with no tool to wear. Whether each can be made from what the world gives is the
## content graph's (ContentGraph).
static func check() -> PackedStringArray:
	var out: PackedStringArray = []
	for r in RECIPES:
		if r.at != "" and not Items.is_station(r.at):
			out.append("recipes: %s.at: `%s` is no station (an item with a `prop` that stores nothing)" % [r.id, r.at])
		if r.wear > 0 and r.tools.is_empty():
			out.append("recipes: %s.wear: it needs no tool to wear (`tools`)" % r.id)
	return out
