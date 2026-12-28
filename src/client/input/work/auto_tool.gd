extends RefCounted
## The right tool from the bag goes into the hand by itself (backlog 2л.1, decision 222; the
## setting «Сам брать инструмент», `auto_tool`, on by default): a tap on a cell the hand's tool
## cannot work (a tree with a pickaxe, stone with a shovel, ore too hard for the pickaxe) or
## the action button with nothing for it to do in front takes the best tool of the bag that
## can (Tools.best_of), and a tool that broke or left the bag is followed by the best of its
## class. Only the hands that dig and fell change so: bare hands (and what works as them),
## an axe, a pickaxe, a shovel; a weapon, a rod, the farming tools and what is used
## wherever it is (blocks, seeds, food) are the player's choice and stay. A light in the
## hand in use stays lit: the tool goes into the other hand. Bare hands on soft ground
## take a shovel too (they dig it slowly). The client's own: the hands it tells the server
## (Mirror.send_input) before the request. `game` is the Main node.

const Tools := preload("res://src/shared/content/tools.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const PointerWords := preload("res://src/client/input/touch/pointer_words.gd")

## The classes of tools tried, by what digs the cell or the deposit on it (WorldActions.dug_record) or a tree.
const FOR_DIG := {"pickaxe": ["pickaxe"], "shovel": ["shovel", "pickaxe"], "axe": ["axe"]}
## The classes tried for the action button when the hand finds nothing to do in front.
const FOR_FRONT := ["pickaxe", "shovel", "axe"]
## The classes of tools that may be put away for another by themselves (with bare hands).
const SWAPPED := ["axe", "pickaxe", "shovel"]

var game


func _init(g) -> void:
	game = g


## Whether the setting is on.
func on() -> bool:
	return game.settings == null or bool(game.settings.value("auto_tool", true))


## A tap on `cell` (on its face `normal`): the best tool of the bag that works it goes into
## the hand when the hand's tool does not (finds). True when the hands changed.
func for_cell(cell: Vector3i, normal := Vector3i.UP) -> bool:
	var found := finds(cell, normal)
	return not found.is_empty() and _take(found[0], found[1])


## The tool of the bag a tap on `cell` (on its face `normal`) takes: [the hand it goes into, its id], [] for none, as when
## the hand's tool works the cell (but for bare hands, which dig slowly). With `anywhere` the cell may be out of reach:
## the body walks up to it first (FarTap).
func finds(cell: Vector3i, normal := Vector3i.UP, anywhere := false) -> Array:
	var c = game.controls
	if not on() or game.world == null or not swappable(c.held()):
		return []
	var asked: Callable = c.words.cell_word_anywhere if anywhere else c.words.cell_word
	var now: Array = asked.call(c.active, cell, normal)
	if now[1] and now[0] != PointerWords.slow_dig_word():
		return []
	var kinds: Array = ["axe"] if game.actions.tree_of(cell) != null \
		else FOR_DIG.get(game.actions.dug_record(cell).dig, [])
	var h := _hand()
	for kind in kinds:
		var id := Tools.best_of(game.character.inventory, kind, c.hands[1 - h])
		if id != "" and id != c.held(h) and with_tool(h, id, asked.bind(h, cell, normal))[1]:
			return [h, id]
	return []


## The action button: a cell faced before the body (at the feet, then the head) the tool
## in hand cannot work, or nothing at all for the hand to do in front (WorldActions.front_kind),
## takes the best tool of the bag that does. True when the hands changed.
func for_front() -> bool:
	var c = game.controls
	var who = game.character
	if not on() or game.world == null or who == null or not swappable(c.held()):
		return false
	var f: Vector3i = who.feet()
	var s: Vector2i = who.facing_step()
	# Bare hands have their own work round the body (berries, grass): they change only for nothing to do.
	for dy in ([0, 1] if c.tool_record().tool != "hand" else []):
		var ahead := Vector3i(s.x, 0, s.y)
		var cell := f + ahead + Vector3i(0, dy, 0)
		if game.world.get_cell(cell.x, cell.y, cell.z) != Mat.AIR and not c.words.cell_word(c.active, cell, -ahead)[1] \
				and for_cell(cell, -ahead):
			return true
	if game.actions.front_kind(who) != "":
		return false
	var h := _hand()
	for kind in FOR_FRONT:
		var id := Tools.best_of(who.inventory, kind, c.hands[1 - h])
		if id != "" and id != c.held(h) and with_tool(h, id, game.actions.front_kind.bind(who)) != "":
			return _take(h, id)
	return false


## Item `gone` left hand `h` (broke, thrown away, put away): the best tool of its class
## in the bag takes its place. True when it did.
func for_gone(h: int, gone: String) -> bool:
	var c = game.controls
	if not on() or game.character == null:
		return false
	var kind: String = Items.get_item(gone).get("tool", "none")
	if not kind in Tools.WORLD_KINDS:
		return false
	var id := Tools.best_of(game.character.inventory, kind, c.hands[1 - h])
	if id == "":
		return false
	c.hands[h] = id
	return true


## Whether item `id` in the hand in use may be put away for a tool by itself: bare hands
## and what works as them (no weapon, nothing used wherever it is), an axe, a pickaxe, a shovel.
static func swappable(id: String) -> bool:
	if id == "":
		return true
	if not Tools.weapon(id).is_empty() or Items.catches_to(id) != "":
		return false
	var t: Dictionary = Tools.of(id)
	if t.tool in SWAPPED:
		return true
	return t.tool == "hand" and Tools.use_of(id) == "hand"


## The hand a tool goes into: the one in use, unless it holds a light and the other does not.
func _hand() -> int:
	var c = game.controls
	if _lit(c.held(c.active)) and not _lit(c.held(1 - c.active)):
		return 1 - c.active
	return c.active


static func _lit(id: String) -> bool:
	return id != "" and Items.get_item(id).get("light", 0.0) > 0.0


## What `asked` answers with item `id` in hand `h` as the hand in use, the hands put back after.
func with_tool(h: int, id: String, asked: Callable) -> Variant:
	var c = game.controls
	var was_id: String = c.hands[h]
	var was_active: int = c.active
	c.hands[h] = id
	c.active = h
	var out: Variant = asked.call()
	c.hands[h] = was_id
	c.active = was_active
	return out


## Puts tool `id` into hand `h` and tells the server the hands at once (before the request).
func _take(h: int, id: String) -> bool:
	game.controls.put_in_hand(id, h)
	if game.get("mirror") != null:
		game.mirror.send_input()
	return true
