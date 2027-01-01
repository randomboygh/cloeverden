extends RefCounted
## What the player's team, or the player alone, needs gathered and done, as the server tells it (Protocol.ERRANDS; the rules
## are src/shared/game/people/errands.gd): the lines of the page «Chores» (HomePage) and those the player pinned on
## the game's screen (PinnedErrands), kept on this device by the world. What a teammate asked for and what was gathered
## come as toasts. `game` is the Main node.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Rules := preload("res://src/shared/game/people/errands.gd")
const Items := preload("res://src/shared/content/items.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const WorldSection := preload("res://src/client/game/world_section.gd")

const PATH := "user://pinned_errands.cfg"
## The most pinned at once, and the most news told by toasts at once (a team joined brings all of its list).
const PINNED_MOST := 5
const TOASTS := 3

## The lines or the pins changed.
signal changed

var game
## The lines: {"id", "item" ("" for words), "text", "asks": [[player, name, how many]…], "have", "need", "done"}.
var lines: Array = []
var came := false
## The lines pinned on the screen, by number, in the order they were pinned.
var pins: Array[int] = []
## The last line told of, and whose list it was.
var _last := 0
var _team := 0


func _init(g) -> void:
	game = g


## The ERRANDS event's lines.
func take(list: Array) -> void:
	var was := {}
	for l: Dictionary in lines:
		was[l.id] = l.done
	lines.clear()
	for e: Variant in list.slice(0, Rules.MOST):
		var l := _line_of(e)
		if not l.is_empty():
			lines.append(l)
	var crew: Dictionary = game.team.view
	var key: int = crew.get("id", 0)
	if came and key == _team:
		_tell(was)
	for l: Dictionary in lines:
		_last = maxi(_last, l.id)
	_team = key
	if not came:
		came = true
		_read_pins()
	changed.emit()


## Line `e` as it came, {} when it is none: a server may be of another mind.
static func _line_of(e: Variant) -> Dictionary:
	if not (e is Array and e.size() == 6 and e[0] is int and e[1] is String and e[2] is String and e[3] is Array and e[4] is int
			and e[5] is bool) or e[1] != "" and not Items.has(e[1]):
		return {}
	var need := 0
	var asks := []
	for a: Variant in e[3]:
		if not (a is Array and a.size() == 3 and a[0] is int and a[1] is String and a[2] is int):
			return {}
		asks.append([a[0], Protocol.clean_text(a[1], Rules.NAME_MOST), a[2]])
		need += a[2]
	if asks.is_empty() or e[1] != "" and need <= 0:
		return {}
	return {"id": e[0], "item": e[1], "text": Protocol.clean_text(e[2], Rules.WORDS), "asks": asks,
		"have": clampi(e[4], 0, need), "need": need, "done": e[5]}


## Tells what others put on the list since, and the things gathered.
func _tell(was: Dictionary) -> void:
	if game.hud == null or game.get("bot") != null:
		return
	var me: int = game.link.my_id(-1)
	var said := []
	for l: Dictionary in lines:
		var by: Array = l.asks[0]
		if l.id > _last and not l.done and team() and by[0] != me and not game.hidden.has(by[0]):
			said.append(Lang.line("[errand_asked]", [by[1], words(l)]))
		elif l.item != "" and l.done and not was.get(l.id, true):
			said.append(Lang.line("[errand_gathered]", [words(l)]))
	for text: String in said.slice(0, TOASTS):
		game.hud.toast(text)


## Whether the list is a team's, not the player's alone.
func team() -> bool:
	return game.team.has_team()


## Line `id`, {} for none.
func line(id: int) -> Dictionary:
	for l: Dictionary in lines:
		if l.id == id:
			return l
	return {}


## What line `l` is called, with how many for a thing.
static func words(l: Dictionary) -> String:
	return l.text if l.item == "" else "%s ×%d" % [Lang.t(Items.title(l.item)), l.need]


## How many of line `l` are still to gather.
static func left(l: Dictionary) -> int:
	return 0 if l.done else maxi(l.need - l.have, 0)


## How many of its things the player carries.
func carried(l: Dictionary) -> int:
	return 0 if l.item == "" or l.done else game.character.count(l.item)


## Whether the player may take line `l` off, or their share in it (Errands.drop).
func may_drop(l: Dictionary) -> bool:
	return not team() or game.team.leads() or l.asks.any(func(a: Array) -> bool: return a[0] == game.link.my_id(-1))


func ask(wants: Array) -> void:
	game.net.request(Protocol.ERRAND_ASK, [wants])


func say(text: String) -> void:
	game.net.request(Protocol.ERRAND_SAY, [text])


func tick(id: int, on: bool) -> void:
	game.net.request(Protocol.ERRAND_TICK, [id, on])


func drop(id: int) -> void:
	game.net.request(Protocol.ERRAND_DROP, [id])


## What recipe `r` lacks, as `ask` takes it: a thing the bag and the chests near are short of, as many as should lie in
## the chests with those of the bag; of a group (any fish) the first of it.
func lacks(r: Dictionary) -> Array:
	var out := []
	var stock = game.workshop.stock()
	for id: String in r.get("needs", {}):
		if stock.count(id) < int(r.needs[id]):
			out.append([id, int(r.needs[id]) - game.character.count(id)])
	for g: String in r.get("any", {}):
		var kinds: Array = Items.in_group(g)
		if not kinds.is_empty() and Crafting.group_count(r, g, stock) < int(r.any[g]):
			out.append([kinds[0], int(r.any[g]) - Crafting.group_count(r, g, stock)])
	return out


func is_pinned(id: int) -> bool:
	return pins.has(id)


## The lines pinned that are still there.
func pinned() -> Array:
	return pins.map(line).filter(func(l: Dictionary) -> bool: return not l.is_empty())


func pin(id: int, on: bool) -> void:
	pins.erase(id)
	if on:
		pins.append(id)
	pins.assign(pins.filter(func(p: int) -> bool: return not line(p).is_empty()).slice(-PINNED_MOST))
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	var section := WorldSection.of(game)
	if not pins.is_empty():
		cfg.set_value(section, "lines", pins)
	elif cfg.has_section(section):
		cfg.erase_section(section)
	cfg.save(PATH)
	changed.emit()


func _read_pins() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	var had: Variant = cfg.get_value(WorldSection.of(game), "lines", [])
	if had is Array:
		pins.assign(had.filter(func(p: Variant) -> bool: return p is int))
