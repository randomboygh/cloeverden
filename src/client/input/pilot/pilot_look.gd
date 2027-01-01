extends "res://src/client/input/pilot/pilot_base.gd"
## The second part of the autopilot: where the world gives a thing (sources) and the look for the nearest one there is, a few
## columns a frame (_look), as a player looks round: a branch on a bush, a tree to fell, a plant, ground to dig, a beast. With
## nothing in sight the body goes on into land not seen yet (_wander).

const Trees := preload("res://src/shared/content/trees.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Workshop := preload("res://src/shared/game/craft/workshop.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const WorkField := preload("res://src/client/input/work/work_field.gd")
const WorkSearch := preload("res://src/client/input/work/work_search.gd")

## How far round the body a thing is looked for, cells, and the time a frame spends on it, µs.
const FAR := 44
const LOOK_USEC := 1200
## How deep under the top of the ground a stone is known to lie: a player digs down for it.
const DEEP := 4
## What one level down costs in cells of way.
const LEVEL := 5.0
## A leg of the way into new land, cells, and how many of them are gone for one thing before it is left for another.
const LEG := 26
const LEGS := 7
## Beasts that bite harder than this are not hunted, nor those hardier than this.
const BITE_MOST := 12.0
const HARDY := 60
## The kinds of plants not picked: sown ones, and what grows on beds.
const SOWN := ["crop", "giant", "weed", "sapling"]

## How near the place where something was thrown away nothing is picked up by hand, world units, and how many such places are kept in mind.
const HEAP_NEAR := 1.6
const HEAPS := 16

var search: WorkSearch
## Where things were thrown away (PilotBag._empties_bag).
var _heaps: Array[Vector3] = []
## Item id -> its sources (sources), for the content loaded.
var _sources := {}
var _sources_of: Array = []
## Item id -> the recipes that make it.
var _made_by := {}
## The tools and chests that can be made, by class (Items `tool`; "chest"), and what is eaten as it is found.
var _of_class := {}
var _found_food: Array[String] = []
## What beasts leave, and the recipes a fire roasts it by itself with -> the things of the bag that lead to them.
var _beast_things: Array[String] = []
var _roasts := {}
## The look going on: {"ids": what is looked for, "from": the column, "ring", "at", "best": a job, "cost"}.
var _looking := {}
## Which way new land is gone into, and the legs gone for the present thing.
var _heading := 0.0
var _legs := 0


func _init(g) -> void:
	super(g)
	search = WorkSearch.new(g)
	_heading = _rng.randf() * TAU


static func _canon(id: String) -> String:
	return str(Items.get_item(id).get("id", id)) if id != "" else ""


## Where the world gives item `id`: {"twigs", "fruits": true, "logs": {species: true}, "plants": {id: true}, "mow", "dig":
## {material: true}, "beasts": {kind: true}}, those there are; {} for a thing only made.
func sources(id: String) -> Dictionary:
	if not is_same(_sources_of, Crafting.RECIPES):
		_sources_of = Crafting.RECIPES
		_sources = {}
		_made_by = {}
		for r: Dictionary in Crafting.RECIPES:
			if Crafting.possible(r) and not Crafting.puts(r):
				if not _made_by.has(r.makes):
					_made_by[r.makes] = []
				_made_by[r.makes].append(r)
		_read_sources()
		_read_classes()
	return _sources.get(id, {})


func _read_classes() -> void:
	_of_class = {}
	_found_food = []
	_beast_things = []
	_roasts = {}
	for id: String in Items.IDS:
		var item := Items.get_item(id)
		var kind := "chest" if str(item.get("prop", "")) == "chest" else str(item.get("tool", "none"))
		if _made_by.has(id) and kind != "none":
			_of_class.get_or_add(kind, []).append(id)
		if _sources.has(id) and Items.food(id) >= 4.0:
			_found_food.append(id)
		if sources(id).has("beasts"):
			_beast_things.append(id)
	for r: Dictionary in Crafting.RECIPES:
		if not Workshop.works_alone(r) or Items.food(r.makes) <= 0.0 or not Crafting.possible(r):
			continue
		for meat: String in r.needs:
			var cut: Array = _made_by.get(meat, []).filter(func(c: Dictionary) -> bool: return c.needs.keys().any(func(k: String) -> bool: return _canon(k) in _beast_things))
			if not cut.is_empty():
				_roasts[r] = [meat] + cut.map(func(c: Dictionary) -> String: return _canon(c.needs.keys()[0]))


func _gives(id: String, by: String, what: Variant) -> void:
	id = _canon(id)
	if id == "":
		return
	if not _sources.has(id):
		_sources[id] = {}
	if not _sources[id].has(by):
		_sources[id][by] = {}
	_sources[id][by][what] = true


func _read_sources() -> void:
	for i in Trees.SPECIES.size():
		var s: Dictionary = Trees.SPECIES[i]
		_gives(s.twig, "twigs", i)
		_gives(s.log, "logs", i)
	for i in Bushes.TYPES.size():
		_gives(Bushes.TYPES[i].twig, "bush_twigs", i)
		_gives(Bushes.TYPES[i].fruit, "fruits", i)
	for p: Dictionary in Plants.BY_ID.values():
		if p.kind in SOWN or p.get("phenomenon", false):
			continue
		for id: String in p.gives:
			_gives(id, "plants", p.id)
	for m in Mat.RECORDS.size():
		var rec: Dictionary = Mat.RECORDS[m]
		for id: String in rec.mow_gives:
			_gives(id, "mow", m)
		# (Not what is dug only where somebody built with it: planks, bricks.)
		if not _made_by.has(_canon(Items.dug[m])):
			_gives(Items.dug[m], "dig", m)
		_gives(rec.bonus, "dig", m)
	for kind: String in AiRules.SPECIES:
		var spec: Dictionary = AiRules.SPECIES[kind]
		if kind != AiRules.HUMAN and not spec.flies and not spec.swims and spec.carcass != "" \
				and int(spec.health) > 0 and int(spec.health) <= HARDY and float(spec.get("bite", 0.0)) <= BITE_MOST:
			_gives(spec.carcass, "beasts", kind)


## Whether a thing lying at `at` lies by what was thrown away: a hand takes all that lies close together (ActionsGather.PILE).
func _in_heap(at: Vector3) -> bool:
	return _heaps.any(func(h: Vector3) -> bool: return _flat(h, at) < HEAP_NEAR)


# --- The look round -----------------------------------------------------------------------


## Looks for the nearest place that gives one of `ids`, a frame of it: null while it looks, a job (PilotHands) once it is
## found, {} when there is none round here.
func _look(ids: Array) -> Variant:
	if _looking.is_empty() or _looking.ids != ids:
		_begin_look(ids)
	var until := Time.get_ticks_usec() + LOOK_USEC
	while _looking.ring <= FAR and float(_looking.ring) < _looking.cost:
		if Time.get_ticks_usec() > until:
			return null
		var col: Vector2i = _looking.from + WorkField.ring_col(_looking.ring, _looking.at)
		_look_at(col, _looking.ring)
		_looking.at += 1
		if _looking.at >= 8 * _looking.ring:
			_looking.ring += 1
			_looking.at = 0
	var best: Dictionary = _looking.best
	_looking = {}
	return best


func _begin_look(ids: Array) -> void:
	_looking = {"ids": ids, "from": _col(), "ring": 0, "at": 0, "best": {}, "cost": INF, "plants": {}, "mow": {}, "dig": {}}
	var drop := _lying(ids)
	if not drop.is_empty():
		_offer(drop, _flat(drop.at, _feet()) / CELL)
	var twigs := {}
	var fruits := {}
	var logs := {}
	for id: String in ids:
		var s := sources(id)
		for by in ["plants", "mow", "dig"]:
			for k: Variant in s.get(by, {}):
				_looking[by][k] = id
		twigs.merge(s.get("twigs", {}))
		twigs.merge(s.get("bush_twigs", {}))
		fruits.merge(s.get("fruits", {}))
		logs.merge(s.get("logs", {}))
		for kind: String in s.get("beasts", {}):
			_look_for_beast(kind, id)
	if not fruits.is_empty() or not twigs.is_empty():
		_look_at_bushes(twigs, fruits)
	if not twigs.is_empty():
		_look_at_trees(func(col: Vector2i) -> bool:
			return game.actions.has_crown(col) and _twigs_on(col) > 0, "tree")
	if not logs.is_empty() and Tools.best_of(game.character.inventory, "axe") != "":
		var power := int(Tools.of(Tools.best_of(game.character.inventory, "axe")).power)
		_look_at_trees(func(col: Vector2i) -> bool:
			var trunk: Vector3i = game.actions.trunk_cell(game.character, col)
			return logs.has(game.world.trees[col]) and Growth.stump_look(game.world, col) < 0 and Growth.piece_look(game.world, col) < 0 \
				and game.actions.has_crown(col) and not game.actions.too_hard(trunk, power) and not game.actions.young_tree(trunk), "fell")


## Job `job`, `cost` cells of way off, is the one to do when it is the nearest so far.
func _offer(job: Dictionary, cost: float) -> void:
	if cost < _looking.cost:
		_looking.best = job
		_looking.cost = cost


## The nearest thing of `ids` lying on the ground near, as a job; {} for none.
func _lying(ids: Array) -> Dictionary:
	var best := {}
	var best_way := 24.0 * CELL
	var home := WorldData.chunk_key(_col().x, _col().y)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var key := home + Vector2i(dx, dz)
			for d: Array in game.world.drops_at(key):
				var way := _flat(d[1], _feet())
				if way < best_way and _canon(d[0]) in ids and not _in_heap(d[1]) and not _left_alone(d[1]) and not _left_alone("take " + _canon(d[0])) and _bag().room_for(d[0]) > 0 and absf(d[1].y - _feet().y) < 4.0:
					best_way = way
					best = {"what": "take", "at": d[1], "key": d[1], "cell": Vector3i((d[1] / CELL).floor()), "item": _canon(d[0])}
	return best


## The branches still to be broken off the tree in column `col`.
func _twigs_on(col: Vector2i) -> int:
	var torn: Dictionary = game.world.tree_twigs
	return int(Trees.SPECIES[_trees()[col]].twigs) - int(torn.get(col, 0))


func _look_at_bushes(twigs: Dictionary, fruits: Dictionary) -> void:
	var cell: Variant = search.bush(func(c: Vector3i) -> bool:
		if _left_alone(c) or not _may(c):
			return false
		var type: int = game.world.bushes[c]
		var ripe: bool = game.actions.ripe(c, Bushes.TYPES[type])
		return ripe and fruits.has(type) or not ripe and twigs.has(type) and game.actions.twigs_left(c, Bushes.TYPES[type]) > 0, FAR)
	if cell != null:
		var item: String = _canon(Bushes.TYPES[game.world.bushes[cell]].fruit if not fruits.is_empty() else Bushes.TYPES[game.world.bushes[cell]].twig)
		_offer({"what": "bush", "cell": cell, "at": (Vector3(cell) + Vector3(0.5, 0.4, 0.5)) * CELL, "item": item},
			WorkSearch.way_to(_feet() / CELL, Vector3(cell)))


func _look_at_trees(fits: Callable, what: String) -> void:
	var col: Variant = search.tree(func(c: Vector2i) -> bool:
		var trunk: Vector3i = game.actions.trunk_cell(game.character, c)
		return not _left_alone(trunk) and game.world.log_col(c.x, c.y) != 0 and _may(trunk) and fits.call(c), FAR)
	if col == null:
		return
	var cell: Vector3i = game.actions.trunk_cell(game.character, col)
	var s: Dictionary = Trees.SPECIES[game.world.trees[col]]
	_offer({"what": what, "cell": cell, "col": col, "at": _middle(cell), "item": _canon(s.twig if what == "tree" else s.log)},
		WorkSearch.way_to(_feet() / CELL, Vector3(cell)))


## The nearest beast of kind `kind` on the ground, hunted only with something to hunt with.
func _look_for_beast(kind: String, item: String) -> void:
	if _weapon() == "":
		return
	for a in game.wildlife.animals:
		if a.kind == kind and not a.gone and a.owner < 0 and not a.aloft() and not _left_alone(a.id):
			_offer({"what": "hunt", "id": a.id, "key": a.id, "at": a.pos, "item": item, "kind": kind}, _flat(a.pos, _feet()) / CELL)


## The strongest blade of the bag ("" for none): what throws or shoots is not for the autopilot.
func _weapon() -> String:
	var i := _slot(func(id: String) -> float:
		var w := Tools.weapon(id)
		return float(w.power) if Tools.hunts(w) and not Tools.shoots(w) else 0.0)
	return game.character.slots()[i][0] if i >= 0 else ""


## Looks at column `col`, `ring` cells off, for the plants and the ground looked for.
func _look_at(col: Vector2i, ring: int) -> void:
	var w = game.world
	if w.chunk_at(col.x, col.y) == null or w.trees.has(col):
		return
	var top: int = w.surface_y(col.x, col.y) - 1
	var m: int = w.get_cell(col.x, top, col.y) if top >= 1 else Mat.AIR
	if m == Mat.AIR or m == Mat.WATER or absf(top - _feet().y / CELL) > 14.0:
		return
	var cell := Vector3i(col.x, top, col.y)
	if _left_alone(cell):
		return
	if not _looking.plants.is_empty() or not _looking.mow.is_empty():
		_look_at_plants(cell, m, ring)
	if not _looking.dig.is_empty():
		_look_under(cell, ring)


func _look_at_plants(cell: Vector3i, m: int, ring: int) -> void:
	var acts = game.actions
	if not acts.can_mow(cell, Tools.HAND) or acts.crop_on(cell) != "" or acts.snow_gathered(cell, Tools.HAND) != "" or not _may(cell):
		return
	var item: String = _looking.mow.get(m, "")
	if not _looking.plants.is_empty():
		for id: String in acts.in_season(Grass.plants_on(game.world, cell.x, cell.y, cell.z), cell):
			item = _looking.plants.get(id, item)
	if item != "":
		_offer({"what": "mow", "cell": cell, "at": _top_of(cell), "item": item}, ring)


## The ground of the column whose top is `cell`, down to DEEP levels: what is looked for lying there, the tools at hand digging
## all that is over it.
func _look_under(cell: Vector3i, ring: int) -> void:
	var w = game.world
	var up := cell + Vector3i.UP
	# Not where the camp stands, nor what somebody built, nor right under the body.
	if not w.is_natural(cell.x, cell.y, cell.z) or w.bushes.has(up) or ring < 2 or not _may(cell, "build") \
			or not _placed_near(func(e: Dictionary) -> bool: return _flat(Placed.center(e), _top_of(cell)) < 6.0 * CELL, ring + 8.0).is_empty():
		return
	for down in DEEP:
		var c := cell + Vector3i.DOWN * down
		var m: int = w.get_cell(c.x, c.y, c.z)
		if c.y < 1 or m == Mat.WATER or m == Mat.AIR or _digger(m) == "-" or game.actions.water_holds(c):
			return
		if _looking.dig.has(m):
			_offer({"what": "dig", "cell": cell, "to": c, "at": _top_of(cell), "item": _looking.dig[m]}, ring + down * LEVEL)
			return


## The item of the bag that digs material `m` ("" for bare hands), "-" for none: a shovel or a pickaxe before the hands.
func _digger(m: int) -> String:
	var kinds: Array = {"pickaxe": ["pickaxe"], "shovel": ["shovel", "pickaxe"]}.get(Mat.RECORDS[m].dig, ["shovel", "pickaxe"])
	for kind: String in kinds:
		var id := Tools.best_of(game.character.inventory, kind)
		if id != "" and Tools.can_dig(Tools.of(id), m):
			return id
	return "" if Tools.can_dig(Tools.HAND, m) else "-"


# --- New land -----------------------------------------------------------------------------


## The end of the next leg into land not seen: dry ground some LEG cells on, the way the body goes already unless water or a
## cliff turns it; Vector3.INF with none.
func _leg_end() -> Vector3:
	_heading += _rng.randf_range(-0.3, 0.3)
	for turn in [0.0, 0.5, -0.5, 1.0, -1.0, 1.7, -1.7, 2.5, -2.5, PI]:
		for far in [LEG, LEG * 0.6]:
			var way: float = _heading + turn
			var col := _col() + Vector2i(roundi(cos(way) * far), roundi(sin(way) * far))
			var y: int = game.world.surface_y(col.x, col.y) if game.world.chunk_at(col.x, col.y) != null else -1
			if y < 1 or _trees().has(col) or game.world.get_cell(col.x, y - 1, col.y) == Mat.WATER \
					or absf(y - _feet().y / CELL) > 16.0 or _left_alone(Vector3i(col.x, y, col.y)):
				continue
			_heading = way
			return _top_of(Vector3i(col.x, y - 1, col.y))
	return Vector3.INF
