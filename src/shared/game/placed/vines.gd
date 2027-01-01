extends RefCounted
## Grape vines on trellises (backlog 2ад item 12, content/plants/grapes): a thing set down whose item has `trellis` stands
## bare till a cutting (an item's `vine`, the grape it bears) is planted at its foot, in soil. The vine grows up in its grape's
## `vine.grows` days of the game and lives on year after year: leaves in spring, green bunches in summer, ripe ones from
## the middle of summer to the end of autumn, new ones `vine.ripens` days after each picking, bare wood in winter. Its record's
## `text` says it all, "<grape>|<day planted>|<day last picked, -1 never>", "" for no vine; the rest is worked out from
## that and the clock by whoever asks (stage), so nothing is told as it grows. A tap plants and picks (tap). Rules of the server; the
## client reads the look (look).

const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Ivy := preload("res://src/shared/game/placed/ivy.gd")

## The clock's seasons (Clock).
enum { SPRING, SUMMER, AUTUMN, WINTER }
## How far a vine is: no vine, a cutting just planted, a young one, a young one in winter, then a grown one through the year.
enum { BARE, PLANTED, YOUNG, YOUNG_WINTER, LEAVES, GREEN, RIPE, GOLD, RIPE_GOLD, SLEEPS }
## The ends of the names of the models drawn for each (`<model><end>.png`); the ripe ones have the grape's name after it.
const ENDS := ["", "_planted", "_young", "_sprig", "_leaves", "_green", "_ripe_", "_gold", "_ripe_gold_", "_winter"]
## A vine is a cutting with its first leaves for this share of its growing.
const CUTTING := 0.3
## Grapes ripen from this part of summer on, the leaves turn from this part of autumn on.
const RIPE_FROM := 0.5
const GOLD_FROM := 0.5
## The tools (`tool` of the item held) that cut a cutting off beside the harvest.
const BLADES := ["knife", "sickle", "shears"]
## The seconds of farming a planting and a picking teach.
const PLANT_LEARN := 2.0
const PICK_LEARN := 4.0


## How many harvests thing `e` bears at once, 0 for no trellis.
static func bears(e: Dictionary) -> int:
	return int(Items.get_item(str(e.get("item", ""))).get("trellis", 0))


static func is_trellis(e: Dictionary) -> bool:
	return bears(e) > 0


## The grape cutting `id` grows into, "" for what is no cutting.
static func grape_of(id: String) -> String:
	return str(Items.get_item(id).get("vine", {}).get("makes", "")) if id != "" else ""


## The words of a trellis's record as it keeps them ("" for no vine or a wrong one).
static func clean(text: String) -> String:
	var parts := text.split("|")
	if parts.size() != 3 or not parts[1].is_valid_int() or not parts[2].is_valid_int():
		return ""
	var grape := Items.canon(parts[0])
	if not Items.has(grape) or float(Items.get_item(grape).get("vine", {}).get("grows", 0.0)) <= 0.0:
		return ""
	return "%s|%d|%d" % [Items.get_item(grape).id, maxi(-1, parts[1].to_int()), maxi(-1, parts[2].to_int())]


## The grape on trellis `e`, "" for no vine.
static func grape_on(e: Dictionary) -> String:
	return str(e.get("text", "")).get_slice("|", 0)


## How far the vine of trellis `e` is on day `today` of season `season`, `part` of it gone (0..1). A day that is yet to come (a trellis
## out of another world) counts as long ago.
static func stage(e: Dictionary, today: int, season: int, part: float) -> int:
	var grape := grape_on(e)
	if grape == "":
		return BARE
	var rec := Items.get_item(grape)
	var planted := str(e.text).get_slice("|", 1).to_int()
	var picked := str(e.text).get_slice("|", 2).to_int()
	if planted >= 0 and planted <= today and today - planted < float(rec.vine.grows):
		if season == WINTER:
			return YOUNG_WINTER
		return PLANTED if today - planted < float(rec.vine.grows) * CUTTING else YOUNG
	if season == WINTER:
		return SLEEPS
	if season == SPRING:
		return LEAVES
	var ripe := (season == AUTUMN or part >= RIPE_FROM) and (picked < 0 or picked > today or today - picked >= float(rec.vine.ripens))
	if season == AUTUMN and part >= GOLD_FROM:
		return RIPE_GOLD if ripe else GOLD
	return RIPE if ripe else GREEN


static func is_ripe(at: int) -> bool:
	return at == RIPE or at == RIPE_GOLD


## The same by clock `clock`.
static func stage_by(e: Dictionary, clock) -> int:
	return stage(e, clock.day, clock.season, clock.season_part())


## The end of the name of the model trellis `e` is drawn as at stage `at`.
static func look(e: Dictionary, at: int) -> String:
	return ENDS[at] + (grape_on(e).get_slice(":", 1) if is_ripe(at) else "")


## The ends of the names of all the models a trellis is drawn as (look).
static func looks() -> Array[String]:
	var out: Array[String] = []
	for at in ENDS.size():
		if not is_ripe(at):
			out.append(ENDS[at])
			continue
		for id: String in Items.IDS:
			if float(Items.get_item(id).get("vine", {}).get("grows", 0.0)) > 0.0:
				out.append(ENDS[at] + id.get_slice(":", 1))
	return out


## Whether soil a vine takes root in lies under trellis `e` in the world of `things` (Placed).
static func rooted(things, e: Dictionary) -> bool:
	return things.stands_on(e).any(func(c: Vector3i) -> bool: return Ivy.earth(things.world, c + Vector3i.DOWN))


## `who` taps trellis `e` in the world of `things` (Placed) by clock `clock`: plants the cutting in the hand, or picks what is ripe.
static func tap(things, who, e: Dictionary, clock) -> bool:
	if not is_trellis(e) or clock == null:
		return false
	var at := stage_by(e, clock)
	if at == BARE:
		return _plant(things, who, e, clock)
	if not is_ripe(at) or not things.lets(who, e, "harvest") or not who.act("cut", "farm"):
		return false
	var grape := grape_on(e)
	var rec := Items.get_item(grape)
	var n := 0
	for i in bears(e):
		n += int(rec.vine.gives[0]) + Dice.below(int(rec.vine.gives[1]) - int(rec.vine.gives[0]) + 1)
	var nudge := 0.0
	var skills = who.get("skills")
	if skills != null:
		skills.gain("farm", PICK_LEARN)
		n += 1 if skills.extra("farm") else 0
		nudge = Quality.FARM_NUDGE * skills.share_of("farm")
	var blade: bool = Items.get_item(str(who.held())).get("tool", "") in BLADES
	things.set_text(e, "%s|%s|%d" % [grape, str(e.text).get_slice("|", 1), clock.day])
	Inventory.give_or_lay(who, grape, n, 0, Quality.crop(roundi(Quality.NORMAL + nudge), Dice.unit() * 2.0 - 1.0))
	if blade:
		Inventory.give_or_lay(who, rec.vine.cutting, 1)
	return true


static func _plant(things, who, e: Dictionary, clock) -> bool:
	var cutting := str(who.held())
	var grape := grape_of(cutting)
	if grape == "" or not things.lets(who, e, "build"):
		return false
	if clock.season == WINTER:
		who.nag("plant", "[vines_are_not_planted_in_winter]")
		return false
	if not rooted(things, e):
		who.nag("plant", "[a_vine_needs_soil]")
		return false
	if who.inventory.remove(cutting, 1) < 1:
		return false
	var skills = who.get("skills")
	if skills != null:
		skills.gain("farm", PLANT_LEARN)
	things.set_text(e, "%s|%d|-1" % [Items.get_item(grape).id, clock.day])
	return true


## The cutting trellis `e` gives back as it is taken down, "" for no vine on it.
static func cutting_on(e: Dictionary) -> String:
	var grape := grape_on(e) if is_trellis(e) else ""
	return str(Items.get_item(grape).get("vine", {}).get("cutting", "")) if grape != "" else ""
