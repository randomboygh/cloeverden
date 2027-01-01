extends RefCounted
## What waits for a player at home (the page «Chores», backlog 2аг item 22; docs/systems/territory/home-chores.md): what
## wants care, what can be taken and what will be ready soon, worked out of the world as it is when the player asks
## (Protocol.HOME_CHORES); nothing of it is kept or saved. Home is all the land of the player and of their team
## (Territory.with); with no land at all, what stands within ROUND cells of the last bed they set down, but not in
## another's land and of the things only theirs and their team's. Their own tame animals count wherever they are, their
## team's on that land. Beds, bushes and trees are known only where the land is in memory: the changed land stays there
## since somebody first came near it.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Items := preload("res://src/shared/content/items.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Yard := preload("res://src/shared/game/beasts/yard.gd")
const Hives := preload("res://src/shared/game/beasts/hives.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const StationLoads := preload("res://src/shared/game/placed/station_loads.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")

const CELL := WorldData.CELL
## The parts of the list, in its order.
const CARE := "care"
const TAKE := "take"
const SOON := "soon"
const PARTS := [CARE, TAKE, SOON]
## What the lines of CARE say, the most pressing first: an animal that dies of hunger in `left` days, one that lies hurt,
## one hungry, thirsty, one that slept in the open, beds that want water, a fire gone out under what is made on it.
const NEEDS := ["dies", "heal", "food", "water", "roof", "dry", "out"]
## What a line's `id` is of: an item, a crop (Plants) or a species (AiRules).
const OF := ["item", "crop", "beast"]
## With no land, how far from the bed (cells) is home.
const ROUND := 48
## The most lines of a part.
const MOST := 40


## The lines for player `who` in the world of `s` (Session), each {"part", "of" (OF), "id", "n" how many, "at" the cell of
## the nearest of them to the player, and where it says something: "need" (NEEDS), "left" days till it is ready (till it
## dies), "share" done 0..1, "name" and "look" of one animal, "beast" its number}: those of a part by what presses most.
static func list(s, who) -> Array:
	var found := {}
	var me := Vector3i((who.position / CELL).floor())
	for place: Array in _places(s, who):
		_things(s, who, place, me, found)
		_beds(s, place, me, found)
		if place[2] != 0:
			_wild(s, place, me, found)
	_animals(s, who, me, found)
	var out := []
	for part: String in PARTS:
		var lines: Array = found.values().filter(func(l: Dictionary) -> bool: return l.part == part)
		lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _rank(a) < _rank(b))
		out.append_array(lines.slice(0, MOST))
	for l: Dictionary in out:
		l.erase("off")
	return out


## By what the lines of a part stand: what presses, then what is ready first, then the nearest.
static func _rank(l: Dictionary) -> Array:
	return [NEEDS.find(l.need) if l.has("need") else 0, l.get("left", 0.0), l.off, l.id]


## The home of `who`: [its least column, its last one, the claim (0: round the bed)] each.
static func _places(s, who) -> Array:
	var land = s.territory
	var out := []
	for id: int in land.claims:
		var claim: Dictionary = land.claims[id]
		if land.with(claim, who.id):
			var reach: int = (s.rules.territory_radius + 1) * Territory.SQUARE
			var mid := Vector2i(claim.center.x, claim.center.z)
			out.append([mid - Vector2i(reach, reach), mid + Vector2i(reach, reach), id])
	if not out.is_empty():
		return out
	var beds: Array = s.placed.beds
	for i in range(beds.size() - 1, -1, -1):
		if beds[i].get("by") == who.id and not s.placed.is_shelter(beds[i]):
			var at := Vector2i(beds[i].cell.x, beds[i].cell.z)
			return [[at - Vector2i(ROUND, ROUND), at + Vector2i(ROUND, ROUND), 0]]
	return []


## Whether cell `c` is of `place` (_places): of its claim, or round the bed and nobody's land.
static func _in(s, place: Array, c: Vector3i) -> bool:
	if c.x < place[0].x or c.x > place[1].x or c.z < place[0].y or c.z > place[1].y:
		return false
	return int(s.territory.claim_at(c).get("id", 0)) == place[2]


## The keys of the chunks `place` reaches into.
static func _chunks(place: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cz in range(place[0].y >> WorldData.SHIFT, (place[1].y >> WorldData.SHIFT) + 1):
		for cx in range(place[0].x >> WorldData.SHIFT, (place[1].x >> WorldData.SHIFT) + 1):
			out.append(Vector2i(cx, cz))
	return out


## Adds `n` of `id` at cell `at` to the line of `part` it belongs to (one for the same need of the same in the same
## place), with what else it says (`more`).
static func _add(found: Dictionary, place: int, part: String, of: String, id: String, n: int, at: Vector3i, me: Vector3i, more := {}) -> void:
	if n <= 0:
		return
	var off := Vector3(at).distance_to(Vector3(me))
	var key := [place, part, of, id, more.get("need", "")]
	if not found.has(key):
		found[key] = {"part": part, "of": of, "id": id, "n": n, "at": at, "off": off}
		found[key].merge(more)
		return
	var l: Dictionary = found[key]
	l.n += n
	if off < l.off:
		l.off = off
		l.at = at
		if more.has("beast"):
			l.beast = more.beast
	# Of several it tells the one ready first.
	if more.has("left") and more.left < l.get("left", INF):
		l.left = more.left
		if more.has("share"):
			l.share = more.share
	for k: String in ["name", "look"]:
		if l.get(k) != more.get(k):
			l.erase(k)


## The things set down: eggs in the nests, combs in the hives, sap in the cups, grapes on the trellises, fruit in the tubs, what the stations
## that work by themselves and the barrels made and are making, and the fires gone out under it.
static func _things(s, who, place: Array, me: Vector3i, found: Dictionary) -> void:
	var placed = s.placed
	for e: Dictionary in placed.near(place[0], place[1]):
		if e.get("items") == null and not Placed.is_cup(e) and not Placed.Vines.is_trellis(e) and not Placed.TubTrees.is_tub(e):
			continue
		if not _in(s, place, e.cell):
			continue
		if place[2] == 0 and not s.teams.together(int(e.get("by", 0)), who.id):
			continue
		var in_it: bool = e.get("items") != null
		if not placed.lets(who, e, "chests" if in_it else "harvest", true):
			continue
		if not in_it:
			if Placed.is_cup(e):
				_add(found, place[2], TAKE, "item", placed.sap_beside(e.cell, e.turn), Placed.sap_in(e), e.cell, me)
			elif Placed.TubTrees.is_tub(e):
				if Placed.TubTrees.stage_by(e, s.clock) == Placed.TubTrees.RIPE:
					var fruit: String = Placed.TubTrees.fruit_on(e)
					_add(found, place[2], TAKE, "item", fruit, int(Items.get_item(fruit).tub.gives[0]), e.cell, me)
			elif Placed.Vines.is_ripe(Placed.Vines.stage_by(e, s.clock)):
				_add(found, place[2], TAKE, "item", Placed.Vines.grape_on(e), Placed.Vines.bears(e), e.cell, me)
		elif Yard.is_nest(e) or Yard.is_coop(e):
			_of_store(found, place[2], e, me, _eggs())
		elif Hives.is_hive(e):
			_of_store(found, place[2], e, me, {Items.get_item(e.item).get("hive", {}).get("comb", ""): true})
		elif StationLoads.takes(e) or e.items.brews != "":
			_station(placed, place[2], e, me, found)


## What store `e` holds of the items `ids`.
static func _of_store(found: Dictionary, place: int, e: Dictionary, me: Vector3i, ids: Dictionary) -> void:
	for slot: Variant in e.items.slots:
		if slot != null and ids.has(slot[0]):
			_add(found, place, TAKE, "item", slot[0], slot[1], e.cell, me)


## The eggs the animals people keep lay (a wild one leaves other things).
static func _eggs() -> Dictionary:
	var out := {}
	for id: String in AiRules.SPECIES:
		var egg: String = AiRules.SPECIES[id].get("lays", "")
		if egg != "" and not AiRules.SPECIES[id].tame_food.is_empty():
			out[egg] = true
	return out


## What station or barrel `e` made and is making. What came of a thing put there is ready, though it goes on into another
## (cider into vinegar).
static func _station(placed, place: int, e: Dictionary, me: Vector3i, found: Dictionary) -> void:
	var inv = e.items
	var cold: bool = Placed.is_fire(e) and not e.lit
	var waits := false
	var pace: float = placed.blown(e)
	for i: int in inv.slots.size():
		var slot: Variant = inv.slots[i]
		if slot == null:
			continue
		var share: float = inv.brewing(i)
		if not inv.works.has(i) and not Crafting.put_there(e.item, slot[0]):
			_add(found, place, TAKE, "item", slot[0], slot[1], e.cell, me)
		elif cold:
			waits = true
		elif inv.works.has(i):
			var made: Array = inv.made_of(i)
			_add(found, place, SOON, "item", made[0], made[1], e.cell, me, {"left": inv.work_left(i) / maxf(pace, 0.01), "share": share})
		elif share >= 0.0:
			_add(found, place, SOON, "item", Items.ferments_to(slot[0]), slot[1], e.cell, me,
				{"left": Items.ferments_at(inv.brews, slot[0]) * (1.0 - share), "share": share})
	if waits:
		_add(found, place, CARE, "item", e.item, 1, e.cell, me, {"need": "out"})


## The crops on beds and sown wild: ripe, dry, growing.
static func _beds(s, place: Array, me: Vector3i, found: Dictionary) -> void:
	var acts = s.actions
	var winter: bool = s.clock.season == s.clock.WINTER
	for key: Vector2i in _chunks(place):
		var beds: Dictionary = s.world.fields_in(key)
		for cell: Vector3i in beds:
			var f: Array = beds[cell]
			if f[0] == "" or not Plants.is_crop(f[0]) or not _in(s, place, cell):
				continue
			if Plants.ripe(f[0], f[1]):
				_add(found, place[2], TAKE, "crop", f[0], 1, cell, me)
				continue
			var glass: float = acts.under_glass(cell, winter)
			if winter and glass <= 0.0:
				continue
			if not acts.wet_at(cell):
				_add(found, place[2], CARE, "crop", f[0], 1, cell, me, {"need": "dry"})
				continue
			var days := float(Plants.BY_ID[f[0]].grow_days)
			var pace: float = acts.fed_of(f) * (glass if glass > 0.0 else 1.0) * acts.weed_pace(f)
			_add(found, place[2], SOON, "crop", f[0], 1, cell, me,
				{"left": (days - f[1]) / maxf(pace, 0.01), "share": clampf(f[1] / days, 0.0, 1.0)})


## The ripe bushes and fruit trees of a claim (not round a bed: there they are the woods').
static func _wild(s, place: Array, me: Vector3i, found: Dictionary) -> void:
	var acts = s.actions
	var w = s.world
	for key: Vector2i in _chunks(place):
		for cell: Vector3i in w.bush_chunks.get(key, {}):
			var b: Dictionary = Bushes.TYPES[w.bushes[cell]]
			if acts.ripe(cell, b) and _in(s, place, cell):
				_add(found, place[2], TAKE, "item", acts.frosted(b.fruit, cell), acts.berry_count(cell, b), cell, me)
		for col: Vector2i in w.trees_in(key):
			var spec: Dictionary = Trees.SPECIES[w.tree_at(col)]
			var n: int = acts.tree_fruits_left(col, spec)
			if n <= 0 or not acts.has_crown(col):
				continue
			var logs: int = w.log_col(col.x, col.y)
			var foot := Vector3i(col.x, w.level_of(logs & -logs), col.y)
			if logs != 0 and _in(s, place, foot) and not Growth.young_at(w, col.x, foot.y, col.y):
				_add(found, place[2], TAKE, "item", acts.frosted(spec.fruit, foot), n, foot, me)


## The tame animals: what they want, the wool and the milk that has grown.
static func _animals(s, who, me: Vector3i, found: Dictionary) -> void:
	var life = s.wildlife
	if life == null:
		return
	for a in life.animals + life.housed:
		if not Yard.tended(a):
			continue
		var at := Vector3i((a.pos / CELL).floor()) if a.coop == null else Vector3i(a.coop)
		if a.owner != who.id and not (s.teams.together(a.owner, who.id) and s.territory.with(s.territory.claim_at(at), who.id)):
			continue
		var spec: Dictionary = AiRules.SPECIES[a.kind]
		var one := {"look": a.tint, "beast": a.id}
		if a.name != "":
			one.name = a.name
		if Yard.kept(a) or a.lies_till >= 0.0:
			var left := Yard.dies_in(a)
			var need: String = "dies" if left >= 0.0 else Yard.needs(a)
			if need != "":
				var more := one.duplicate()
				more.need = need
				if left >= 0.0:
					more.left = left
				_add(found, 0, CARE, "beast", a.kind, 1, at, me, more)
		var grows := AiRules.grown(spec)
		if grows != "" and s.clock.now() - a.shorn_at >= AiRules.grown_days(spec):
			_add(found, 0, TAKE, "item", grows, int(spec.wool_most if spec.get("wool", "") != "" else spec.milk_most), at, me, {"beast": a.id})
