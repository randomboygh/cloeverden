extends RefCounted
## Living hedges (backlog 2ад item 13, content/plants/hedge): an item with `hedge`, the bush it is of, planted in a line as a
## fence is (`fence`: joined to the fences, wickets and gates beside it). It grows up in `hedge.grows` days of the game from the
## day it was set down (`set_day`), then stands trimmed for `hedge.shags` days, a little shaggy for as many more, overgrown
## after that: looks only, it never dies nor spreads. Shears (`tool: shears`) trim it, one bush or all that is joined to it, and
## give it one of FORMS and of HEIGHTS (trim). Its record's `text` is "<form>|<height>|<day last trimmed, -1>", "" while nobody
## chose a form. All else is worked out from the record and the day on both sides, so nothing is told as it grows. Statics read by
## the server and the client; owned by nobody.

const Items := preload("res://src/shared/content/items.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")

## The forms a hedge is trimmed to: flat, with rounded edges, in waves, in teeth, with balls or cones on its corners and ends.
const FORMS := ["flat", "round", "wave", "teeth", "balls", "cones"]
## How high it stands grown, in voxels (8 a cell): a border of beds, a fence, over a person's head.
const HEIGHTS := [10, 17, 28]
const FENCE_HIGH := 1
## As high as a bush just planted, in voxels.
const PLANTED := 6.0
const CELL_VOXELS := 8.0
## Its body is this far within its cell on the sides nothing joins (cells), and solid no higher than this (as Placed.FENCE_TOP).
const INSET := 0.19
const TOP := 2.0
## How overgrown it is (shag).
enum { TRIMMED, SHAGGY, OVERGROWN }
## The most bushes of one hedge a trimming goes over, as far as this along each axis from where it is begun (cells).
const WHOLE_MOST := 128
const WHOLE_FAR := 48
## Shears wear one swing for so many bushes; the chance an overgrown bush gives a branch, a shaggy one half of it; what is learnt of one.
const BUSHES_A_WEAR := 4
const GIVES := 0.5
const LEARN := 0.25
const SIDES: Array[Vector3i] = [Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(-1, 0, 0)]


## The bush item `id` makes a hedge of, "" for what is none.
static func bush_of(id: String) -> String:
	return str(Items.get_item(id).get("hedge", {}).get("bush", ""))


static func is_hedge(e: Dictionary) -> bool:
	return e.has("item") and bush_of(e.item) != ""


## Whether the item in the hand, record `item`, trims a hedge.
static func trims(item: Dictionary) -> bool:
	return item.get("tool", "") == "shears"


## The words of a hedge's record as it keeps them ("" for a wrong one).
static func clean(text: String) -> String:
	var parts := text.split("|")
	if parts.size() != 3 or not parts[0] in FORMS or not parts[1].is_valid_int() or not parts[2].is_valid_int():
		return ""
	return write(parts[0], parts[1].to_int(), parts[2].to_int())


static func write(form: String, high: int, day: int) -> String:
	return "%s|%d|%d" % [form, clampi(high, 0, HEIGHTS.size() - 1), maxi(-1, day)]


## What hedge `e` is trimmed to: {"form", "high" (of HEIGHTS), "day", "chosen": whether anybody chose it}.
static func read(e: Dictionary) -> Dictionary:
	var parts := str(e.get("text", "")).split("|")
	if parts.size() != 3:
		return {"form": FORMS[0], "high": FENCE_HIGH, "day": -1, "chosen": false}
	return {"form": parts[0], "high": parts[1].to_int(), "day": parts[2].to_int(), "chosen": true}


## How far hedge `e` has grown on day `today`, 0 to 1 (one of no known day, or of a day yet to come, in full).
static func age(e: Dictionary, today: int) -> float:
	var day := int(e.get("set_day", -1))
	var grows := float(Items.get_item(e.item).get("hedge", {}).get("grows", 0.0))
	return 1.0 if day < 0 or today < day or grows <= 0.0 else clampf((today - day) / grows, 0.0, 1.0)


## How overgrown hedge `e` is on day `today` (TRIMMED...); one still growing is a little shaggy.
static func shag(e: Dictionary, today: int) -> int:
	if age(e, today) < 1.0:
		return SHAGGY
	var rec := Items.get_item(e.item)
	var since: int = read(e).day
	var grown := int(e.get("set_day", -1))
	if grown >= 0 and grown <= today:
		since = maxi(since if since <= today else -1, grown + ceili(float(rec.get("hedge", {}).get("grows", 0.0))))
	if since < 0 or since > today:
		return OVERGROWN
	var days := float(rec.get("hedge", {}).get("shags", 3.0))
	return TRIMMED if today - since < days else SHAGGY if today - since < days * 2.0 else OVERGROWN


## How high hedge `e` stands on day `today`, in voxels.
static func high(e: Dictionary, today: int) -> float:
	return lerpf(PLANTED, HEIGHTS[read(e).high], age(e, today))


## The solid boxes of hedge `e` joining the sides of bits `join` (SIDES) on day `today`, in cell units.
static func boxes(e: Dictionary, join: int, today: int) -> Array:
	var top := minf(high(e, today) / CELL_VOXELS, TOP)
	var lo := Vector2(0.0 if join & 8 else INSET, 0.0 if join & 1 else INSET)
	var hi := Vector2(1.0 if join & 2 else 1.0 - INSET, 1.0 if join & 4 else 1.0 - INSET)
	var out: Array[AABB] = [AABB(Vector3(lo.x, 0.0, lo.y), Vector3(hi.x - lo.x, top, hi.y - lo.y))]
	return out


## The hedges joined to hedge `e` in the world of `things` (Placed), itself first, the nearest before the farther.
static func whole(things, e: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = [e]
	var seen := {e.cell: true}
	var i := 0
	while i < out.size() and out.size() < WHOLE_MOST:
		for d: Vector3i in SIDES:
			for up: int in [0, 1, -1]:
				var c: Vector3i = out[i].cell + d + Vector3i(0, up, 0)
				if seen.has(c) or absi(c.x - e.cell.x) > WHOLE_FAR or absi(c.z - e.cell.z) > WHOLE_FAR:
					continue
				seen[c] = true
				var n: Dictionary = things.fence_at(c)
				if not n.is_empty() and is_hedge(n) and out.size() < WHOLE_MOST:
					out.append(n)
		i += 1
	return out


## `who` trims hedge `e` in the world of `things` (Placed) by clock `clock` with the shears in the hand, `all` that is joined to
## it too: to `form` and height `to` of HEIGHTS, or with "" each as it was (one nobody chose a form for as `e`). Where the land
## does not let them build, and where a higher one has no room, a bush stays as it is. True if any was trimmed.
static func trim(things, who, e: Dictionary, form: String, to: int, all: bool, clock) -> bool:
	if clock == null or not is_hedge(e) or not trims(Items.get_item(str(who.held()))) or not things.lets(who, e, "build"):
		return false
	var own := read(e)
	var day: int = clock.day
	var due := []
	var cramped := false
	for h: Dictionary in whole(things, e) if all else [e] as Array[Dictionary]:
		var was := read(h)
		var now_form: String = form if form != "" else was.form if was.chosen else own.form
		var now_high: int = to if form != "" else was.high if was.chosen else own.high
		var at := shag(h, day) if age(h, day) >= 1.0 else TRIMMED
		if at == TRIMMED and was.chosen and was.form == now_form and was.high == now_high or not is_same(h, e) and not things.lets(who, h, "build", true):
			continue
		if now_high > was.high and not _room(things, h, now_high):
			cramped = true
			continue
		due.append([h, write(now_form, now_high, day), at])
	if due.is_empty():
		if cramped:
			who.nag("hedge", "[no_room_over_the_hedge]")
		return false
	if not who.act("cut", "farm"):
		return false
	var got := {}
	var shaggy := 0
	for d: Array in due:
		if d[2] != TRIMMED:
			shaggy += 1
			var gives := str(Items.get_item(d[0].item).get("hedge", {}).get("gives", ""))
			if gives != "" and Dice.unit() < GIVES * (1.0 if d[2] == OVERGROWN else 0.5):
				got[gives] = got.get(gives, 0) + 1
		things.set_text(d[0], d[1])
	for i in ceili(due.size() / float(BUSHES_A_WEAR)):
		who.use_tool()
	for id: String in got:
		Inventory.give_or_lay(who, id, got[id])
	var skills = who.get("skills")
	if skills != null and shaggy > 0:
		skills.gain("farm", LEARN * shaggy)
	return true


## Whether nothing is in the way of hedge `e` as high as `to` of HEIGHTS.
static func _room(things, e: Dictionary, to: int) -> bool:
	for y in range(1, ceili(HEIGHTS[to] / CELL_VOXELS)):
		var c: Vector3i = e.cell + Vector3i(0, y, 0)
		if things.world.is_solid(c.x, c.y, c.z) or things.world.blockers.has(c):
			return false
	return true
