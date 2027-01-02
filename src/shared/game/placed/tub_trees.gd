extends RefCounted
## Little fruit trees in tubs (backlog 2ад item 14, content/plants/tub_tree): a thing set down whose item has `tub` stands empty till
## a fruit's seed (an item's `tub.fruit`) is planted in it. The tree grows up in the fruit's `tub.grows` days of the game with no
## watering and lives on year after year. Under the open sky it goes by the seasons: blossom in spring, green fruit in
## summer, ripe one from the middle of summer to the middle of autumn (an evergreen's till winter), asleep in winter. In a shut
## room (Rooms) it knows no winter: blossom and ripe fruit again `tub.ripens` days after each picking, all year. Its record's `text`
## says it all, "<fruit>|<day planted>|<day last picked, -1 never>|<1 in a shut room>", "" for no tree; the rest is worked out
## from that and the clock by whoever asks (stage). Only the server knows the rooms: its step tells the text anew when a tree comes
## home or is out in the open. The tub is carried with its tree, the text goes with it through the bag. A tap plants and
## picks (tap). Rules of the server; the client reads the look (look).

const Items := preload("res://src/shared/content/items.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## The clock's seasons (Clock).
enum { SPRING, SUMMER, AUTUMN, WINTER }
## How far a tree is: none, a seedling, a young one, a young one bare in winter, then a grown one through the year.
enum { BARE, PLANTED, YOUNG, YOUNG_WINTER, BLOOM, GREEN, RIPE, GOLD, SLEEPS }
## The ends of the names of the models drawn for each, after the fruit's name (`tub_tree_<fruit><end>.png`, look).
const ENDS := ["", "_planted", "_young", "_sprig", "_bloom", "_green", "_ripe", "_gold", "_winter"]
## What the names of the trees' models begin with.
const MODEL := "tub_tree"
## A tree is a seedling for this share of its growing.
const SEEDLING := 0.3
## Outside, fruit ripens from this part of summer on, the leaves turn from this part of autumn on.
const RIPE_FROM := 0.5
const GOLD_FROM := 0.5
## At home, blossom for this share of the days from a picking to the next ripe fruit.
const BLOOMS := 0.4
## The seconds of farming a planting and a picking teach.
const PLANT_LEARN := 2.0
const PICK_LEARN := 4.0
## Seconds between the looks at where the trees stand, and how many looks in a row must find no shut room round one under a roof
## before it is out in the open: a room is looked for over several steps, and a door left open for five minutes does no harm.
const LOOK := 2.0
const AIRED := 150

var placed
var rooms
var clock
var _wait := 0.0
## How many looks in a row found no shut room round the tree of each thing's key.
var _lost := {}


static func is_tub(e: Dictionary) -> bool:
	return Items.get_item(str(e.get("item", ""))).get("tub", {}).get("here", false)


## The fruit of the tree seed `id` grows into in a tub, "" for what is no such seed.
static func fruit_of(id: String) -> String:
	return str(Items.get_item(id).get("tub", {}).get("fruit", "")) if id != "" else ""


## The seed `who` (its hand and its bag) would plant now: the one in the hand, else the first in the bag; "" for none.
static func seed_of(who) -> String:
	if fruit_of(str(who.held())) != "":
		return str(who.held())
	for s in who.inventory.slots:
		if s != null and fruit_of(str(s[0])) != "":
			return str(s[0])
	return ""


## The words of a tub's record as it keeps them ("" for no tree or a wrong one).
static func clean(text: String) -> String:
	var parts := text.split("|")
	if parts.size() != 4 or not parts[1].is_valid_int() or not parts[2].is_valid_int() or not parts[3] in ["0", "1"]:
		return ""
	var fruit := Items.canon(parts[0])
	if not Items.has(fruit) or float(Items.get_item(fruit).get("tub", {}).get("grows", 0.0)) <= 0.0:
		return ""
	return told(Items.get_item(fruit).id, maxi(-1, parts[1].to_int()), maxi(-1, parts[2].to_int()), parts[3] == "1")


static func told(fruit: String, planted: int, picked: int, home: bool) -> String:
	return "%s|%d|%d|%d" % [fruit, planted, picked, int(home)]


## The fruit of the tree in tub `e`, "" for none.
static func fruit_on(e: Dictionary) -> String:
	return str(e.get("text", "")).get_slice("|", 0)


static func at_home(e: Dictionary) -> bool:
	return str(e.get("text", "")).get_slice("|", 3) == "1"


static func _day(e: Dictionary, i: int) -> int:
	return str(e.text).get_slice("|", i).to_int()


## How far the tree of tub `e` is on day `today` of season `season`, `part` of it gone (0..1). A day that is yet to come (a tub
## out of another world) counts as long ago.
static func stage(e: Dictionary, today: int, season: int, part: float) -> int:
	var fruit := fruit_on(e)
	if fruit == "":
		return BARE
	var rec := Items.get_item(fruit)
	var evergreen: bool = rec.get("tub", {}).get("evergreen", false)
	var home := at_home(e)
	var planted := _day(e, 1)
	var picked := _day(e, 2)
	if planted >= 0 and planted <= today and today - planted < float(rec.tub.grows):
		if season == WINTER and not home and not evergreen:
			return YOUNG_WINTER
		return PLANTED if today - planted < float(rec.tub.grows) * SEEDLING else YOUNG
	var since := INF if picked < 0 or picked > today else float(today - picked)
	if home:
		return RIPE if since >= float(rec.tub.ripens) else (BLOOM if since < float(rec.tub.ripens) * BLOOMS else GREEN)
	if season == WINTER:
		return SLEEPS
	if season == SPRING:
		return BLOOM
	if season == AUTUMN and part >= GOLD_FROM and not evergreen:
		return GOLD
	return RIPE if (season == AUTUMN or part >= RIPE_FROM) and since >= float(rec.tub.ripens) else GREEN


## The same by clock `clock`.
static func stage_by(e: Dictionary, clock) -> int:
	return stage(e, clock.day, clock.season, clock.season_part())


## The end of the name of the model the tree of tub `e` is drawn as at stage `at` (after MODEL), "" for no tree.
static func look(e: Dictionary, at: int) -> String:
	return "" if at == BARE else "_" + fruit_on(e).get_slice(":", 1) + ENDS[at]


## The ends of the names of all the trees' models (look).
static func looks() -> Array[String]:
	var out: Array[String] = []
	for id: String in Items.IDS:
		var rec := Items.get_item(id)
		if float(rec.get("tub", {}).get("grows", 0.0)) <= 0.0:
			continue
		for at in range(PLANTED, ENDS.size()):
			if not (rec.get("tub", {}).get("evergreen", false) and at in [YOUNG_WINTER, GOLD]):
				out.append("_" + id.get_slice(":", 1) + ENDS[at])
	return out


## `who` taps tub `e` in the world of `things` (Placed) by clock `clock`: plants a seed (seed_of), or picks what is ripe.
static func tap(things, who, e: Dictionary, clock) -> bool:
	if not is_tub(e) or clock == null:
		return false
	var at := stage_by(e, clock)
	if at == BARE:
		return _plant(things, who, e, clock)
	if at != RIPE or not things.lets(who, e, "harvest") or not who.act("cut", "farm"):
		return false
	var fruit := fruit_on(e)
	var rec := Items.get_item(fruit)
	var n: int = int(rec.tub.gives[0]) + Dice.below(int(rec.tub.gives[1]) - int(rec.tub.gives[0]) + 1)
	var nudge := 0.0
	var skills = who.get("skills")
	if skills != null:
		skills.gain("farm", PICK_LEARN)
		n += 1 if skills.extra("farm") else 0
		nudge = Quality.FARM_NUDGE * skills.share_of("farm")
	things.set_text(e, told(fruit, _day(e, 1), clock.day, at_home(e)))
	Inventory.give_or_lay(who, fruit, n, 0, Quality.crop(roundi(Quality.NORMAL + nudge), Dice.unit() * 2.0 - 1.0))
	return true


static func _plant(things, who, e: Dictionary, clock) -> bool:
	var seed := seed_of(who)
	if seed == "" or not things.lets(who, e, "build") or who.inventory.remove(seed, 1) < 1:
		return false
	var skills = who.get("skills")
	if skills != null:
		skills.gain("farm", PLANT_LEARN)
	things.set_text(e, told(Items.get_item(fruit_of(seed)).id, clock.day, -1, false))
	return true


## The session's step over `seconds`: which of the trees stand in a shut room.
func step(seconds: float) -> void:
	if placed == null or clock == null or rooms == null:
		return
	_wait -= seconds
	if _wait > 0.0:
		return
	_wait = LOOK
	if placed.tubs.is_empty():
		_lost.clear()
		return
	for e: Dictionary in placed.tubs.duplicate():
		if fruit_on(e) != "":
			_look_at(e)


func _look_at(e: Dictionary) -> void:
	var w = placed.world
	for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var chunk = w.chunk_at(e.cell.x + d.x * WorldData.CHUNK, e.cell.z + d.y * WorldData.CHUNK)
		if chunk == null or not chunk.final:
			# A land not made whole yet says nothing of its rooms.
			return
	var home := at_home(e)
	if w.roof_level(e.cell.x, e.cell.z) <= e.cell.y:
		_lost.erase(e.key)
		if home:
			_move(e, false)
		return
	var room = rooms.ask((Vector3(e.cell) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL)
	if room != null and room.shut:
		_lost.erase(e.key)
		if not home:
			_move(e, true)
	elif home:
		_lost[e.key] = int(_lost.get(e.key, 0)) + 1
		if _lost[e.key] >= AIRED:
			_lost.erase(e.key)
			_move(e, false)


## The tree of tub `e` comes home (`home`) or out into the open. One brought in with no ripe fruit on it wakes with its
## blossom and bears in its time, not at once.
func _move(e: Dictionary, home: bool) -> void:
	var was := stage_by(e, clock)
	var picked := _day(e, 2)
	var next := {"item": e.item, "text": told(fruit_on(e), _day(e, 1), picked, home)}
	if home and was != RIPE and stage_by(next, clock) == RIPE:
		picked = clock.day
	placed.set_text(e, told(fruit_on(e), _day(e, 1), picked, home))
