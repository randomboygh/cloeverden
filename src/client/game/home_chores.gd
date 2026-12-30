extends RefCounted
## What waits for the player at home, as the server tells it when asked (Protocol.HOME_CHORES; the rules are
## src/shared/game/people/home_chores.gd): the lines of the page «Chores» (HomePage), the one a mark on the screen leads
## to (ChoreWay), and how many of the player's animals die of hunger soon, which the server tells by itself (STARVING): a
## dot on the bag's button and on the tab till the page was seen. `game` is the Main node.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Rules := preload("res://src/shared/game/people/home_chores.gd")
const Items := preload("res://src/shared/content/items.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Bonds := preload("res://src/shared/game/beasts/bonds.gd")

## Told when the lines came anew.
signal changed
## Told when a dot is due or no longer.
signal news

var game
## The lines (HomeChores.list), and whether any answer came yet.
var lines: Array = []
var came := false
## The line the mark on the screen leads to, {} for none.
var led := {}
## How many animals die soon, and how many of them the player saw on the page.
var starving := 0
var _seen := 0
var _asking := false


func _init(g) -> void:
	game = g


## Asks the server for the lines, unless an answer is still awaited.
func ask() -> void:
	if _asking:
		return
	_asking = true
	game.net.request(Protocol.HOME_CHORES, []).then(_take)


func _take(got: Variant) -> void:
	_asking = false
	if not got is Array:
		return
	came = true
	lines = got.filter(_fits)
	changed.emit()


## Whether line `l` is one the page can show: a server may be of another mind.
static func _fits(l: Variant) -> bool:
	if not (l is Dictionary and l.get("part") is String and l.part in Rules.PARTS and l.get("of") is String and l.get("id") is String
			and l.get("n") is int and l.get("at") is Vector3i):
		return false
	for k: String in ["left", "share"]:
		if l.has(k) and not l[k] is float:
			return false
	if l.part == Rules.CARE and not l.get("need", "") in Rules.NEEDS or l.part == Rules.SOON and not (l.has("left") and l.has("share")):
		return false
	if l.has("name") and not l.name is String or l.has("look") and not l.look is int or l.has("beast") and not l.beast is int:
		return false
	match l.of:
		"item":
			return Items.has(l.id)
		"crop":
			return Plants.BY_ID.has(l.id) and not Plants.BY_ID[l.id].get("gives", {}).is_empty()
		"beast":
			return AiRules.SPECIES.has(l.id)
	return false


## The item line `l` is shown by: a crop's harvest; "" for an animal.
static func item_of(l: Dictionary) -> String:
	return "" if l.of == "beast" else (Plants.BY_ID[l.id].gives.keys()[0] if l.of == "crop" else l.id)


## What line `l` is called: the name of one animal, else of its kind.
static func title(l: Dictionary) -> String:
	if l.of != "beast":
		return Items.title(item_of(l))
	return Protocol.clean_text(l.name, Bonds.NAME_MOST) if l.has("name") else AiRules.SPECIES[l.id].title


## A mark on the screen leads to line `l` from now on.
func lead(l: Dictionary) -> void:
	led = l


func leave() -> void:
	led = {}


## The STARVING event's count.
func take_starving(n: int) -> void:
	starving = maxi(n, 0)
	_seen = mini(_seen, starving)
	news.emit()


## Whether an animal dies soon that the player was not shown on the page.
func alarming() -> bool:
	return starving > _seen


## The page showed them all.
func saw() -> void:
	if alarming():
		_seen = starving
		news.emit()
