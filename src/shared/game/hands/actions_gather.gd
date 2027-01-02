extends "res://src/shared/game/hands/actions_base.gd"
## The rules of the hands, part two (world_actions.gd): trees (the trunk a cell belongs
## to, chopping and felling), gathering berries and branches off bushes and trees,
## digging a bush out, and taking the things that lie on the ground into the bag.

const Dew := preload("res://src/shared/game/nature/dew.gd")
const SeaPost := preload("res://src/shared/game/placed/sea_post.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Felling := preload("res://src/shared/game/hands/felling.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const Choices := preload("res://src/shared/game/player/choices.gd")
## Things lying this close to the one taken (world units) come along with it.
const PILE := 0.8
## Things lying this close to the feet (world units) are taken by themselves.
const PICKUP := 1.6
## A beast's body lying this close to the feet (world units) is taken by the action
## button (body_ahead): as far as one struck in melee falls (Wildlife.STRIKE_REACH and
## the beast's half), in the way it faces (BODY_CONE) unless it is right by them
## (BODY_CLOSE); the hands reach for it TAKE_SWING seconds.
const BODY_AHEAD := 2.0
const BODY_CLOSE := 0.5
const BODY_CONE := 0.35
const TAKE_SWING := 0.25
## Things shaken off a crown land this far from its trunk's middle (cells, least and most).
const SHAKE_FROM := 0.8
const SHAKE_TO := 2.4
## How far round from the side of the one shaking they land (radians either way).
const SHAKE_SIDE := 1.3
## Milliseconds a thing shaken off is not taken by itself (pick_up_near), so it is seen falling and lying
## first; a wasp nest waits while its swarm is out (its `swarm.time`).
const SHAKEN_WAIT_MS := 1500
## Where things shaken off lie -> until when (Time.get_ticks_msec) they are not taken by themselves.
var _settling := {}
## The beehives, whose bees pollinate the beds and fruit trees round them (Hives.pollen_at); null for none.
var hives
## The gardens (Gardens): the bushes planted, the crops that cross oftener.
var gardens
## The yard, which keeps the tame animals (Yard: fed and stroked by ActionsTame); null for none.
var yard
## Players on their own horses, and what those wear (Riding); null for none.
var riding
## The tame birds that keep their owners company (Companions).
var companions
## What is taken by themselves and how many ids are marked «Не подбирать» (Choices).
const PICKUP_ALL := Choices.PICKUP_ALL
const PICKUP_KNOWN := Choices.PICKUP_KNOWN
const PICKUP_FOOD := Choices.PICKUP_FOOD
const PICKUP_NONE := Choices.PICKUP_NONE
const PICKUP_SKIP_MAX := Choices.PICKUP_SKIP_MAX
const PICKUP_SKIP_ID := Choices.PICKUP_SKIP_ID
## Berries and branches knocked off a bush land this far from it at most (world units).
const SCATTER := 0.45
## What the action button gathers first (see front_choice): food, then seeds, then the
## rest, and only then it digs.
const FOOD_RANK := 0
const SEED_RANK := 1
const OTHER_RANK := 2
const DIG_RANK := 3
const SPRING := 0
const AUTUMN := 2
const WINTER := 3
## What is drawn on chunk `key` changed while its cells did not (berries picked, grass
## cut short, a bush planted).
signal looks_changed(key: Vector2i)
## Much of chunk `key` changed at once (a wood went down in a meteor's blow, its crater was struck: Meteor): it is drawn, put
## on the maps and sent to the clients again whole, not cell by cell.
signal chunk_changed(key: Vector2i)
## The grass of cell `cell` was cut short or a plant on it picked or crushed (WorldData.turf):
## only the columns about it are drawn again, the first of all (ChunkStreamer.regrow_cell).
signal grass_changed(cell: Vector3i)
## A puffball breathed out its spores at `at` (world units), picked or stepped on (the
## client's Effects.puff).
signal spores(at: Vector3)
## The things lying on the ground in chunk `key` (WorldData.drops) changed.
signal drops_changed(key: Vector2i)
## A thing lying at `from` flew into the bag of `by` by itself (see pick_up_near).
signal taken(id: String, from: Vector3, by: Object)
## A thing `id` that is `shaken_off` (a wasp nest) fell off a tree shaken, to lie at `at` (Wasps.stir).
signal shaken_off(id: String, at: Vector3)
## Damage each tree being chopped has taken, by its trunk's column (not saved).
var chops := {}
## Past this many trees chopped part-way, those gone are forgotten (audit GAME-112).
const CHOPS_KEPT := 64


func _is_trunk(cell: Vector3i) -> bool:
	return world.get_cell(cell.x, cell.y, cell.z) == Mat.LOG and world.trees.has(Vector2i(cell.x, cell.z))


## The trunk's column of the tree that `cell` is part of: a log of its trunk, or leaves
## of its crown (whose nearest trunk it is); null for anything else.
func tree_of(cell: Vector3i) -> Variant:
	var m: int = world.get_cell(cell.x, cell.y, cell.z)
	if m == Mat.LOG:
		return Vector2i(cell.x, cell.z) if world.trees.has(Vector2i(cell.x, cell.z)) else null
	if m != Mat.LEAVES:
		return null
	var best: Variant = null
	var best_d := Growth.TREE_REACH * Growth.TREE_REACH * 2 + 1
	var r := Growth.TREE_REACH
	for tz in range(cell.z - r, cell.z + r + 1):
		for tx in range(cell.x - r, cell.x + r + 1):
			var at := Vector2i(tx, tz)
			var d := (at - Vector2i(cell.x, cell.z)).length_squared()
			if d < best_d and world.trees.has(at) and world.log_col(tx, tz) != 0:
				best_d = d
				best = at
	return best


## The cell of tree `col`'s trunk an axe of `who` hits: the lowest log at the level of
## its feet or above, else the lowest.
func trunk_cell(who, col: Vector2i) -> Vector3i:
	var logs: int = world.log_col(col.x, col.y)
	var feet: Vector3i = who.feet()
	var from := maxi(0, feet.y - 1)
	var above := logs & ~((1 << from) - 1)
	var bits := above if above != 0 else logs
	return Vector3i(col.x, WorldData.level_of(bits & -bits), col.y)


## A hit with the axe at the tree whose trunk holds `cell`; it falls when the hits add
## up to its species' `hits`.
func chop(who, cell: Vector3i, power := 0) -> Dictionary:
	var t: Dictionary = who.tool()
	if power <= 0 and not Tools.can_chop(t):
		who.nag("tool", "[trees_are_chopped_with_an]")
		return {}
	if not _is_trunk(cell):
		return {}
	var struck: int = power if power > 0 else t.power
	var col := Vector2i(cell.x, cell.z)
	var s: Dictionary = Trees.SPECIES[world.trees[col]]
	if too_hard(cell, struck):
		who.nag("tool", Lang.line("[needs_this_or_better]", [s.title, Items.title(Tools.least_of("axe", int(s.hardness)))]))
		return {}
	if not _may(who, cell, "harvest") or not who.act("chop", "chop"):
		return {}
	who.use_tool()
	# The axe decides the blow (its power against the tree's `hits`); the skill of chopping
	# paces the swing, spares the stamina and now and then leaves one log more (fell).
	var blow := _blow(who, "chop", struck)
	if not chops.has(col) and chops.size() >= CHOPS_KEPT:
		_forget_chops()
	chops[col] = chops.get(col, 0) + blow
	var done := crewed(_work(skilled(who, "chop", t.swing), "", (Vector3(cell) + Vector3(0.5, 0.5, 0.5)) * CELL, Mat.LOG), "chop")
	# No word on the hits left (the user's ask, 2026-11-08): the tree shows it falling.
	# A stump is uprooted in half the blows its tree takes (Felling.uproot), and a piece of
	# wood lying in the woods chopped up so (Felling.cut_piece).
	var small := Growth.stump_look(world, col) >= 0 or Growth.piece_look(world, col) >= 0
	var hits: int = maxi(1, ceili(s.hits / 2.0)) if small else s.hits
	if chops[col] < hits:
		return done
	chops.erase(col)
	# The client feels it hit the ground (Vibration "tree").
	done.felled = fell(who, cell)
	return done


## Whether the tree whose trunk holds `cell` is too hard for a blow of `power` (its species' `hardness`: nothing under
## an iron axe takes mahogany, its stump and its wood lying in the forest either); a young tree is soft to any axe.
func too_hard(cell: Vector3i, power: int) -> bool:
	var i: int = world.trees.get(Vector2i(cell.x, cell.z), -1)
	return i >= 0 and power < int(Trees.SPECIES[i].hardness) and not young_tree(cell)


## Whether the trunk holding `cell` is a young tree (a planted sapling grown small, see
## ActionsFarm): felled, it gives only branches. None in this part.
func young_tree(_cell: Vector3i) -> bool:
	return false


## A young tree whose trunk held `cell` was felled (see young_tree). Nothing in this part.
func felled_young(_cell: Vector3i) -> void:
	pass


## Fells the tree whose trunk holds `cell`, away from `who`; false if it is no trunk of
## a tree.
func fell(who, cell: Vector3i) -> bool:
	var at: Vector3 = who.position
	var away := Vector2(cell.x + 0.5, cell.z + 0.5) * CELL - Vector2(at.x, at.z)
	var before := {}
	for key in world.drops:
		before[key] = world.drops[key].size()
	var tree: int = world.trees.get(Vector2i(cell.x, cell.z), -1)
	var young := young_tree(cell)
	var q := _got(who, "chop")
	var fruit := tree_fruits_left(Vector2i(cell.x, cell.z), Trees.SPECIES[tree]) if tree >= 0 and not young else 0
	var gone: Array[Vector3i] = Felling.fell(world, cell, away, young, q, fruit, _seed_luck(who), who.finds.found)
	if gone.is_empty():
		return false
	who.note("trees")
	if tree >= 0:
		met.emit(who, "plants", Trees.SPECIES[tree].id, "gathered")
	# A skilled chopper now and then gets one log more, by the stump (the skill's `yield`).
	var species: Dictionary = Trees.SPECIES[tree] if tree >= 0 else {}
	if young:
		felled_young(cell)
	elif species.get("log", "") != "" and _extra(who, "chop"):
		world.heap_drop(species.log, floor_under(cell), 1, Dice.angle(), q)
	_fallen(gone, before)
	return true


## A storm blows over the old tree standing with its trunk in `col` (Storms) toward `dir`
## (x, z): its stump stays and the tree lies whole beside it, a fallen trunk (Felling.
## blow_over), never on one of the people. True if it fell. Not `alone`, one of a wood that goes down (Meteor): it lies whole
## on gentle slopes too, and the land under them all is drawn again later (chunk_changed).
func blow_down(col: Vector2i, dir: Vector2, alone := true) -> bool:
	var before := {}
	for key in world.drops:
		before[key] = world.drops[key].size()
	var pieces: int = world.tree_pieces.size()
	var stand := people.map(func(who) -> Vector2: return Vector2(who.position.x, who.position.z) / CELL)
	var gone: Array[Vector3i] = Felling.blow_over(world, col, dir, not alone, stand)
	if gone.is_empty():
		return false
	_fallen(gone, before, alone)
	# The fallen trunk is a record of its chunk (WorldData.tree_pieces): the clients get the chunk again.
	if alone and world.tree_pieces.size() > pieces:
		looks_changed.emit(WorldData.chunk_key(gone[-1].x, gone[-1].z))
	return true


## Tells of the cells `gone` of a tree felled and of the chunks whose things on the
## ground changed (their counts `before`, by chunk key); of one of a wood (not `alone`) the drawing is not told (blow_down).
func _fallen(gone: Array[Vector3i], before: Dictionary, alone := true) -> void:
	# Each column once, at its lowest changed cell, is enough for the chunks, the roof
	# map and the minimap; the clients' copies of the world need every cell.
	cells_set.emit(gone)
	var cols := {}
	for c in gone if alone else []:
		var col := Vector2i(c.x, c.z)
		if not cols.has(col) or c.y < cols[col].y:
			cols[col] = c
	for col in cols:
		_changed(cols[col])
	for key in world.drops:
		if world.drops[key].size() != before.get(key, 0):
			drops_changed.emit(key)


# --- Digging and cutting the grass ----------------------------------------------------


## Gathers `target` with what is in the hand in use of `who`: {"drop": [chunk key, index]}
## takes a thing off the ground (with the ones lying close to it), {"tree": trunk's
## column} gathers from a standing tree, {"bush": cell} does what the tool does to a bush, {"web": cell} takes a spider's web (_take_web).
## True if anything was done. A target out of reach (a thing farther than HAND_REACH, a
## bush or a trunk beyond the tool's reach, each with its slack) or of another shape does nothing.
func gather(who, target: Dictionary) -> bool:
	if target.has("drop"):
		var d: Variant = target.drop
		return d is Array and d.size() == 2 and d[0] is Vector2i and d[1] is int and pick_up(who, d[0], d[1])
	var t: Dictionary = who.tool()
	if target.has("tree"):
		var col: Variant = target.tree
		if not col is Vector2i or not world.trees.has(col):
			return false
		# By its trunk, however wide the crown (the user's ask 2026-12-28: no shaking a tree from 7 m off).
		if too_far(who, trunk_cell(who, col), t.reach + 2):
			return false
		if not _may(who, trunk_cell(who, col), "harvest"):
			return false
		var species: String = Trees.SPECIES[world.trees[col]].id
		if not _from_tree(who, col):
			return false
		met.emit(who, "plants", species, "gathered")
		return true
	if target.has("web"):
		return _take_web(who, target.web)
	var bush: Variant = target.get("bush")
	if not bush is Vector3i or not world.bushes.has(bush) or too_far(who, bush, t.reach + 2):
		return false
	if not _may(who, bush, "harvest"):
		return false
	var kind: String = Bushes.TYPES[world.bushes[bush]].id
	if Tools.can_gather(t):
		if not _from_bush(who, target.bush):
			return false
		met.emit(who, "plants", kind, "gathered")
		return true
	var done := false
	if Tools.can_knock(t):
		done = _knock_berries(who, target.bush)
	elif Tools.can_chop(t):
		done = _fell_bush(who, target.bush)
	elif Tools.can_dig_out(t):
		done = _dig_out(who, target.bush)
	else:
		who.nag("bush", "[bush_hands_gather_an_axe]")
		return false
	if done:
		who.use_tool()
		met.emit(who, "plants", kind, "gathered")
	return done


## Whether gather(who, target) would do anything to the tree or bush of `target` with the
## hand in use now (the action button passes over the ones it would not).
func useful(who, target: Dictionary) -> bool:
	var t: Dictionary = who.tool()
	if target.has("tree"):
		if not Tools.can_gather(t) or not has_crown(target.tree):
			return false
		var s: Dictionary = Trees.SPECIES[world.trees[target.tree]]
		return tree_fruits_left(target.tree, s) > 0 or _tree_seeds_left(target.tree, s) > 0 \
			or _tree_twigs_left(target.tree, s) > 0
	var cell: Vector3i = target.bush
	if not world.bushes.has(cell):
		return false
	var b: Dictionary = Bushes.TYPES[world.bushes[cell]]
	if Tools.can_chop(t) or Tools.can_dig_out(t):
		return true
	if Tools.can_gather(t):
		return ripe(cell, b) or twigs_left(cell, b) > 0
	# The action button knocks berries off with a sword; a scythe mows past them.
	return t.tool == "sword" and ripe(cell, b)


## Takes by themselves the things lying near the feet of `who` that pickup `mode` wants
## (the setting); what it threw away waits until it has walked off. They are taken only
## as far as the bag's weight limit goes unless `past_limit` (a setting), so digging with the button held does not overload the body
## (which then cannot jump out of the pit it dug); the sack of a death is taken whole. The dead take nothing: their sack
## lies at their feet. A beast's body (a carcass naming it, ActionsFight._wound) lies till a hand takes it (pick_up).
## Things whose id is in `skip` («Не подбирать», marked in the bag; backlog 2л.2) and written notes (Notes) are
## left in every mode: a tap still takes them (pick_up).
func pick_up_near(who, mode := PICKUP_ALL, past_limit := false, skip: Array = []) -> void:
	if who.is_dead():
		return
	var feet: Vector3 = who.position
	var held_back: Array[Vector3] = who.held_back
	for i in range(held_back.size() - 1, -1, -1):
		if held_back[i].distance_to(feet) > PICKUP:
			held_back.remove_at(i)
	if mode == PICKUP_NONE:
		return
	var too_heavy := false
	var home := WorldData.chunk_key(floori(feet.x / CELL), floori(feet.z / CELL))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var key := home + Vector2i(dx, dz)
			var list: Array = world.drops.get(key, [])
			var took := false
			for i in range(list.size() - 1, -1, -1):
				var d: Array = list[i]
				if d[1].distance_to(feet) > PICKUP or _is_held_back(held_back, d[1]) or is_body(d) or _settling_at(d[1]):
					continue
				var most := -1
				if d[0] == Items.SACK:
					# A sack nothing of which fits is left lying, or each pickup would take it
					# and put it back (and the client redraw the chunk's drops).
					if not _sack_fits(who, d) or not may_take_sack(who, d):
						continue
				else:
					var id: String = Items.get_item(d[0]).get("id", d[0])
					# A written note is left for whoever comes (backlog 2о item 4): taken only by a tap.
					if who.inventory.room_like(stack_of(d)) == 0 or not _wanted(who.inventory, id, mode) or skip.has(id) or Notes.is_note(id):
						continue
					most = -1 if past_limit else _light_enough(who.inventory, id)
					if most == 0:
						too_heavy = true
						if not who.heavy_told:
							who.nag("heavy", "[the_bag_is_heavy_things]")
							who.heavy_told = true
						continue
				world.take_drop(key, i)
				var rest := _take(who, d, most, false)
				if not rest.is_empty():
					world.add_drop(rest[0], rest[1], rest[2], rest[3], rest[4] if rest.size() > 4 else -1.0, _grave(rest))
				if rest.is_empty() or str(rest[3]) != str(d[3]):
					taken.emit(d[0], d[1], who)
				took = true
				list = world.drops.get(key, [])
			if took:
				drops_changed.emit(key)
	# Said once while such a thing lies near, not all the while one stands by it (user 2026-12-26).
	if not too_heavy:
		who.heavy_told = false


## Whether `who` may take death's sack `d` (backlog 2р item 2): its owner and their team
## always; the others not in its first Character.SACK_SAFE seconds (its grave's `safe`, in
## game days), then not in land of the owner's or their team's, by the land's rights
## («chests», Territory) in another's, and anywhere out of every claim. A sack of an old save
## (no `by`) is anyone's. When kept from them and `tell`, `who` hears why.
func may_take_sack(who, d: Array, tell := false) -> bool:
	var g := _grave(d)
	var by: int = int(g.get("by", 0))
	var id: Variant = who.get("id")
	var me: int = id if id is int else 0
	if by == 0 or me == by or territory != null and territory.teams != null and territory.teams.together(by, me):
		return true
	var safe: bool = clock != null and float(g.get("safe", 0.0)) > clock.now()
	if not safe and territory != null:
		var cell := Vector3i(floori(d[1].x / CELL), floori(d[1].y / CELL + 0.01), floori(d[1].z / CELL))
		var claim: Dictionary = territory.claim_at(cell)
		safe = not claim.is_empty() and (territory.with(claim, by) or not territory.allowed(claim, me, "chests"))
	if safe and tell:
		who.nag("sack_kept", "[this_sack_is_kept_for_its]")
	return not safe


## Whether anything of sack `d` has room in the bag of `who`, or on them (_worn_in).
static func _sack_fits(who, d: Array) -> bool:
	var worn := _worn_in(who, d)
	for t: Array in d[3]:
		var id := str(t[0])
		if who.inventory.room_like([id] + t.slice(1)) > 0 or worn.has(id) and not who.inventory.gear.has(Items.wear_on(id)):
			return true
	return false


## The items `who` wore when they fell where sack `d` lies (Character.die, the rule «all»; its grave's `worn`):
## taken back, they go straight onto their body. [] for another player's sack.
static func _worn_in(who, d: Array) -> Array:
	var g := _grave(d)
	var id: Variant = who.get("id")
	if not g.get("worn") is Array or int(g.get("by", 0)) not in [0, id if id is int else 0]:
		return []
	return g.worn.map(func(w: Variant) -> String: return Items.canon(str(w)))


## Whether things of `id` are taken by themselves in pickup `mode`.
static func _wanted(inv, id: String, mode: int) -> bool:
	match mode:
		PICKUP_KNOWN:
			return inv.count(id) > 0
		PICKUP_FOOD:
			return Items.food(id) > 0.0
	return mode == PICKUP_ALL


## The sack at `at` was taken whole by `who`: if it was theirs, their maps no longer
## mark it.
static func _forget_sack(who, at: Vector3) -> void:
	if who.has_method("forget_sack"):
		who.forget_sack(at)
		return
	var sacks: Array[Vector3] = who.sacks
	for i in range(sacks.size() - 1, -1, -1):
		if sacks[i].distance_to(at) < 0.01:
			sacks.remove_at(i)


## Who died where sack `d` lies (its sixth, Character.grave_of), {} for a sack of an old
## save or a thing not a sack.
static func _grave(d: Array) -> Dictionary:
	return d[5] if d.size() > 5 and d[5] is Dictionary else {}


## The sacks of deaths whose day (the fifth of a drop, Character.SACK_DAYS) is past by
## `now` (Clock.now) are gone from the ground with what they hold, in the chunks the
## world holds (one forgotten keeps its sack until it is made again); the maps of
## `players` no longer mark them. Returns where each lay, who died there and whose it was, [[position
## (world units), Character.grave_of or {}, the player's number or 0]…]: a cross stands there (Session, Placed.put_grave).
## The bodies of beasts left by hunters with such a day (Wildlife._leave_body) rot away then too,
## and the sea takes back what a storm washed up (wash_up). The sacks still lying are put into `lying`,
## [where, its day] each (Sacks.look_round).
func expire_sacks(now: float, players: Array, lying := []) -> Array:
	var out := []
	# Only the chunks that hold such things (WorldData.timed), not every thing lying (audit SIM-102).
	for key: Vector2i in world.timed.keys():
		var list: Array = world.drops.get(key, [])
		var gone := false
		var left := false
		for i in range(list.size() - 1, -1, -1):
			var d: Array = list[i]
			if d.size() > 4 and (d[4] is float or d[4] is int) and d[4] > now:
				left = true
				if d[0] == Items.SACK:
					lying.append([d[1], float(d[4])])
				continue
			if d[0] == Items.SACK and d.size() > 4 and (d[4] is float or d[4] is int) and d[4] <= now:
				world.take_drop(key, i)
				for who in players:
					_forget_sack(who, d[1])
				# Whose the sack was, its time kept and what they wore are not in what the cross says (Character.die).
				var grave := _grave(d).duplicate()
				var by := int(grave.get("by", 0))
				for k: String in ["by", "safe", "worn"]:
					grave.erase(k)
				out.append([d[1], grave, by])
				gone = true
			elif (is_body(d) or washed(d)) and d.size() > 4 and (d[4] is float or d[4] is int) and d[4] <= now:
				# A hunter's kill rotted away (Wildlife.ROT_DAYS), or the sea took back what a
				# storm washed up (wash_up): a player's bottle sails on (SeaPost.back).
				SeaPost.back(world, world.take_drop(key, i), now)
				gone = true
		if not left:
			world.timed.erase(key)
		if gone:
			drops_changed.emit(key)
	return out


## How many of `id` the bag `inv` can take before its weight passes its limit.
static func _light_enough(inv, id: String) -> int:
	var each := Items.weight(id)
	if each <= 0.0 or not inv.heavy:
		return 1 << 30
	return maxi(0, floori((inv.weight_limit - inv.carried()) / each + 0.0001))


static func _is_held_back(held_back: Array[Vector3], at: Vector3) -> bool:
	for p in held_back:
		if p.distance_to(at) <= PILE:
			return true
	return false


## Takes thing `i` of chunk `key` off the ground into the bag of `who` with the things
## lying close to it, the one tapped before them; what does not fit stays where it lay.
func pick_up(who, key: Vector2i, i: int) -> bool:
	var list: Array = world.drops.get(key, [])
	if i < 0 or i >= list.size():
		return false
	var at: Vector3 = list[i][1]
	if not within_hand(who, at) or not who.act("pick_up"):
		return false
	var near: Array[int] = []
	for j in list.size():
		# A note lying by the thing tapped stays: it is taken only by a tap of its own; a sack
		# kept from `who` too (may_take_sack), with a word when it was the one tapped.
		if list[j][0] == Items.SACK and not may_take_sack(who, list[j], j == i):
			continue
		if j == i or list[j][1].distance_to(at) <= PILE and not Notes.is_note(str(list[j][0])):
			near.append(j)
	if near.is_empty():
		return false
	# The last index first, so the others stay right while things go.
	near.reverse()
	var lay: Array[Array] = []
	for j in near:
		var d: Array = world.take_drop(key, j)
		# The one tapped goes into the bag first: a heap round it would fill the last slots before it.
		if j == i:
			lay.push_front(d)
		else:
			lay.append(d)
	var took := false
	var left := []
	for d in lay:
		var rest := _take(who, d)
		took = took or rest.is_empty() or str(rest[3]) != str(d[3] if d.size() > 3 else 1)
		if not rest.is_empty():
			left.append(rest)
	for d: Array in left:
		world.add_drop(d[0], d[1], d[2], d[3], d[4] if d.size() > 4 else -1.0, _grave(d))
	drops_changed.emit(key)
	return took


## Puts what drop `d` holds into the bag of `who`, no more than `most` of it when given;
## returns what is left of it ([] for nothing). A sack tells what came of it: taken whole,
## or only part when the bag is full; when nothing at all fit, only a `tap` (pick_up) says
## so, and at most once in NAG_INTERVAL, since the pickup by the feet (pick_up_near) tries
## the sack again every PICKUP_INTERVAL while the player stands by it.
func _take(who, d: Array, most := -1, tap := true) -> Array:
	if d[0] == Items.SACK:
		var rest := []
		var moved := false
		var worn := _worn_in(who, d)
		for s: Array in d[3]:
			if worn.has(s[0]) and who.inventory.put_on(s):
				moved = true
				continue
			var got: int = who.inventory.add(s[0], s[1], s[2] if s.size() > 2 else 0, Inventory.held(s), Inventory.quality(s), Inventory.text_of(s))
			moved = moved or got > 0
			if got < s[1]:
				rest.append([s[0], s[1] - got] + s.slice(2))
		if moved and fights != null:
			fights.took_from(who, int(_grave(d).get("by", 0)))
		if rest.is_empty():
			who.say("[things_taken_from_the_sack]")
		elif moved:
			who.say("[not_everything_was_taken_the]")
		elif tap:
			who.nag("sack_full", "[not_everything_was_taken_the]")
		if rest.is_empty():
			_forget_sack(who, d[1])
			# A teammate brought it back: its owner's maps (and the team's) no longer mark it.
			for p in people:
				if p != who:
					_forget_sack(p, d[1])
		return [] if rest.is_empty() else [d[0], d[1], d[2], rest] + d.slice(4)
	var lies := stack_of(d)
	var id: String = lies[0]
	var n: int = lies[1]
	var worn := Inventory._worn(lies)
	var q := Inventory.quality(lies)
	var text := Inventory.text_of(lies)
	var got: int = who.give(id, n if most < 0 else mini(n, most), worn, q, text)
	if got > 0 and washed(d) and float(Items.get_item(id).get("washes_up", 0.0)) > 0.0:
		# A gift of the sea picked up on the shore.
		did.emit(who, "found", id)
	if got >= n:
		return []
	if got <= 0:
		# Nothing taken: it lies as it lay (a beast's body stays one, ActionsFight._wound).
		return d
	return [d[0], d[1], d[2], Inventory.drop_data(Inventory.stack(id, n - got, worn, null, q, text))]


## What drop `d` (no sack) is as a stack of the bag (Inventory.stack).
static func stack_of(d: Array) -> Array:
	var id: String = Items.get_item(d[0]).get("id", d[0])
	if d.size() < 4 or not d[3] is Dictionary:
		return Inventory.stack(id, count(d))
	return Inventory.stack(id, count(d), int(d[3].get("worn", 0)), null, int(d[3].get("q", Inventory.NORMAL)),
			str(d[3].get("text", "")).left(Inventory.TEXT_MOST))


## Whether drop `d` is a beast's body: a carcass naming the beast that lies there
## (ActionsFight._wound), drawn as the beast fallen (Creatures.show_bodies).
static func is_body(d: Array) -> bool:
	return d.size() > 3 and d[3] is Dictionary and d[3].has("body")


## The beast's body lying before `who` that the action button takes (take_body), as
## [chunk key, index] of WorldData.drops, [] for none: the nearest within BODY_AHEAD of
## the feet, the way it faces unless right by them.
func body_ahead(who) -> Array:
	var feet: Vector3 = who.position
	var way := Vector2(who.facing_step()).normalized()
	var home := WorldData.chunk_key(floori(feet.x / CELL), floori(feet.z / CELL))
	var best := []
	var best_d := BODY_AHEAD
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var key := home + Vector2i(dx, dz)
			var list: Array = world.drops.get(key, [])
			for i in list.size():
				var d: Array = list[i]
				if not is_body(d) or absf(d[1].y - feet.y) > 1.5:
					continue
				var off := Vector2(d[1].x - feet.x, d[1].z - feet.z)
				var far := off.length()
				if far > best_d or far > BODY_CLOSE and off.normalized().dot(way) < BODY_CONE:
					continue
				best = [key, i]
				best_d = far
	return best


## The action button takes beast's body `body` (body_ahead) into the bag of `who`, as a
## tap on it does (pick_up): the hands reach for it; when it stays (the bag full, the
## hands too tired) only a short swing at nothing.
func take_body(who, body: Array) -> Dictionary:
	var at: Vector3 = world.drops[body[0]][body[1]][1]
	if not pick_up(who, body[0], body[1]):
		return {"swing": TAKE_SWING}
	return _work(TAKE_SWING, "reach", at)


## How many items drop `d` is (see WorldData.drops): its count, or its "n" for a worn tool.
static func count(d: Array) -> int:
	if d.size() > 3 and d[3] is Dictionary:
		return d[3].get("n", 1)
	return d[3] if d.size() > 3 and d[3] is int else 1


## Berries off a ripe bush, otherwise a branch while it has any left this year.
func _from_bush(who, cell: Vector3i) -> bool:
	var b: Dictionary = Bushes.TYPES[world.bushes[cell]]
	if ripe(cell, b):
		if not who.act("gather", "gather"):
			return false
		if not _give_gathered(who, frosted(b.fruit, cell), berry_count(cell, b) + (1 if _extra(who, "gather") else 0),
				_got(who, "gather")):
			return false
		world.bush_picked[cell] = true
		world.note_light(cell.x, cell.z)
		looks_changed.emit(WorldData.chunk_key(cell.x, cell.z))
		return true
	if b.twig == "":
		who.nag("bush", Lang.line("[nothing_to_take_from_it]", [b.title]))
		return false
	if twigs_left(cell, b) <= 0:
		who.nag("bush", "[nothing_more_on_the_bush]")
		return false
	if not who.act("gather", "gather"):
		return false
	if not _give_gathered(who, b.twig, 1, _got(who, "gather")):
		return false
	world.bush_twigs[cell] = world.bush_twigs.get(cell, 0) + 1
	world.note_light(cell.x, cell.z)
	return true


## The spider's web told by the bush in `cell` (Dew.webs_of) taken by hand on a dewy morning: a fibre, what a tuft of
## grass gives (its `mow_gives`). False for a cell without one, one torn already or out of reach.
func _take_web(who, cell: Variant) -> bool:
	if not cell is Vector3i or not world.bushes.has(cell) or not Tools.can_gather(who.tool()) or Dew.torn(world, clock, cell):
		return false
	for web: Array in Dew.webs_of(world, WorldData.chunk_key(cell.x, cell.z)):
		if web[0] != cell:
			continue
		var at := Dew.middle(web)
		if not within_hand(who, at) or Dew.at(world, clock, at) < Dew.WEB_SHOWS or not _may(who, cell, "harvest"):
			return false
		var gives: Dictionary = Mat.RECORDS[Mat.GRASS].mow_gives
		if gives.is_empty() or not who.act("gather", "gather") or not _give_gathered(who, gives.keys()[0], 1, _got(who, "gather")):
			return false
		_tear_web(cell)
		return true
	return false


func _tear_web(cell: Vector3i) -> void:
	world.web_torn[cell] = Dew.morning(clock)
	world.note_light(cell.x, cell.z)
	looks_changed.emit(WorldData.chunk_key(cell.x, cell.z))


## `who` walking through a spider's web tears it (Dew.crossed); looked at as they come to another cell, on a dewy morning.
func brush_webs(who) -> void:
	if Dew.may_lie(clock) < Dew.WEB_SHOWS:
		return
	var p: Vector3 = who.position
	var last: Vector3 = who.webs_from
	if last.is_finite() and Vector3i((last / CELL).floor()) == Vector3i((p / CELL).floor()):
		return
	who.webs_from = p
	if not last.is_finite():
		return
	for web: Array in Dew.crossed(world, last, p):
		if not Dew.torn(world, clock, web[0]) and Dew.at(world, clock, p) >= Dew.WEB_SHOWS:
			_tear_web(web[0])


## A sword knocks the ripe berries off a bush: they fall on the ground around it.
func _knock_berries(who, cell: Vector3i) -> bool:
	var b: Dictionary = Bushes.TYPES[world.bushes[cell]]
	if not ripe(cell, b):
		who.nag("bush", "[no_berries_on_the_bush]" if b.fruit != "" else Lang.line("[without_berries]", [b.title]))
		return false
	if not who.act("cut", "gather"):
		return false
	blow_berries(cell)
	return true


## The ripe berries of the bush in `cell` fall on the ground around it (a sword; a storm,
## `by_wind`: then they lie their `lies_days`, see lies_until); true if it had any.
func blow_berries(cell: Vector3i, by_wind := false) -> bool:
	if not world.bushes.has(cell):
		return false
	var b: Dictionary = Bushes.TYPES[world.bushes[cell]]
	if not ripe(cell, b):
		return false
	var id := frosted(b.fruit, cell)
	_scatter(cell, id, berry_count(cell, b), Quality.NORMAL, lies_until(id) if by_wind else -1.0)
	world.bush_picked[cell] = true
	world.note_light(cell.x, cell.z)
	looks_changed.emit(WorldData.chunk_key(cell.x, cell.z))
	return true


## An axe fells a bush: it is gone, and the twigs it had left this year lie beside it.
func _fell_bush(who, cell: Vector3i) -> bool:
	var b: Dictionary = Bushes.TYPES[world.bushes[cell]]
	if not who.act("chop", "chop"):
		return false
	var n := maxi(1, twigs_left(cell, b))
	_remove_bush(cell)
	if b.twig != "":
		_scatter(cell, b.twig, n, _got(who, "chop"))
	return true


## A shovel digs the bush out whole: it lies on the ground as an item to plant again.
func _dig_out(who, cell: Vector3i) -> bool:
	var b: Dictionary = Bushes.TYPES[world.bushes[cell]]
	if not who.act("dig", "dig"):
		return false
	_remove_bush(cell)
	if b.item != "":
		_scatter(cell, b.item, 1, _got(who, "dig"))
	return true


func _remove_bush(cell: Vector3i) -> void:
	if not world.bushes.has(cell):
		return
	world.remove_bush(cell)
	_changed(cell)


## Lays `n` items `id` of quality `q` on the ground around the bush in `cell` (till day
## `until` when not below 0, see WorldData.heap_drop).
func _scatter(cell: Vector3i, id: String, n: int, q := Quality.NORMAL, until := -1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([cell, id, clock.day, n])
	var at := (Vector3(cell) + Vector3(0.5, 0.0, 0.5)) * CELL
	var p := at + Vector3(rng.randf_range(-SCATTER, SCATTER), 0.0, rng.randf_range(-SCATTER, SCATTER))
	world.heap_drop(id, Vector3(p.x, at.y, p.z), n, rng.randf() * TAU, q, until)
	drops_changed.emit(WorldData.chunk_key(floori(p.x / CELL), floori(p.z / CELL)))


## Hands at a standing tree shake it (backlog 2г.2, the user's pick: shaking, not picking): its species'
## `shake` [least, most] things fall off its crown (one more with the gathering skill's luck) of what it has
## left this year, the first there is of: its ripe fruit, in autumn its seeds, its twigs (as the action
## button ranks them, _gives); they lie under the crown their `lies_days` (lies_until). A crown in leaf outside winter now and then drops a thing that is
## `shaken_off` (a wasp nest) instead, at that item's chance a shake; its swarm comes out (Wasps).
func _from_tree(who, col: Vector2i) -> bool:
	if not world.trees.has(col) or not has_crown(col):
		return false
	var s: Dictionary = Trees.SPECIES[world.trees[col]]
	var left := [tree_fruits_left(col, s), _tree_seeds_left(col, s), _tree_twigs_left(col, s) if s.twig != "" else 0]
	if left[0] + left[1] + left[2] <= 0:
		if s.fruit == "" and s.seed == "" and s.twig == "":
			who.nag("tree", Lang.line("[nothing_to_take_from_it]", [s.title]))
		else:
			who.nag("tree", Lang.line("[nothing_more_until_spring]", [s.title]))
		return false
	if not who.act("gather", "gather"):
		return false
	var q := _got(who, "gather")
	var shake: Array = s.shake
	var n := int(Dice.between(float(shake[0]), float(shake[1]) + 0.999)) + (1 if _extra(who, "gather") else 0)
	for i in maxi(1, n):
		var k := 0 if left[0] > 0 else (1 if left[1] > 0 else 2)
		if left[k] <= 0:
			break
		left[k] -= 1
		var id: String = [frosted(s.fruit, _foot(col)), s.seed, s.twig][k]
		var map: Dictionary = [world.tree_fruits, world.tree_seeds, world.tree_twigs][k]
		map[col] = map.get(col, 0) + 1
		var many := 1
		# A herbalist now and then finds a seed more (SkillSet.seed_luck), not counted off the tree.
		if k == 1 and Dice.unit() < _seed_luck(who) - 1.0:
			many += 1
		# A tree the bees of a hive pollinate bears more: a fruit more now and then, not counted off it.
		if k == 0:
			many += pollen_more(1, pollen_at(col).y)
		_fall_off(col, id, many, q, who.position)
	if _in_leaf(col, s):
		for id: String in Items.shaken_off():
			if Dice.unit() < float(Items.get_item(id).shaken_off):
				var at := _fall_off(col, id, 1, Quality.NORMAL, who.position)
				if at.is_finite():
					shaken_off.emit(id, at)
				break
	world.note_light(col.x, col.y)
	return true


## Whether the crown of tree `col` (species `s`) is in leaf: broad leaves, a living tree, not winter.
func _in_leaf(_col: Vector2i, s: Dictionary) -> bool:
	return s.leaves == Trees.BROAD and not s.get("dead", false) and clock.season != WINTER


## Lays `n` of `id` of quality `q` fallen off the crown of tree `col` shaken by one standing at `by` (world
## units) on the ground under its edge, at random on that one's side of the trunk (SHAKE_SIDE either way: the
## crown hides what lies behind its trunk), not on a trunk nor into water, else by the trunk's foot; where it
## lies, INF if nowhere.
func _fall_off(col: Vector2i, id: String, n: int, q: int, by: Vector3) -> Vector3:
	if id == "":
		return Vector3.INF
	var at := Vector3.INF
	var toward := Vector2(by.x / CELL - col.x - 0.5, by.z / CELL - col.y - 0.5)
	var side := toward.angle() if toward.length() > 0.01 else Dice.angle()
	for i in 6:
		var a := side + Dice.between(-SHAKE_SIDE, SHAKE_SIDE)
		var off := Vector2(cos(a), sin(a)) * Dice.between(SHAKE_FROM, SHAKE_TO)
		var x := col.x + 0.5 + off.x
		var z := col.y + 0.5 + off.y
		if world.log_col(floori(x), floori(z)) != 0 or world.chunk_at(floori(x), floori(z)) == null:
			continue
		var y: int = world.surface_y(floori(x), floori(z))
		if y > 0 and world.water_col(floori(x), floori(z)) == 0:
			at = Vector3(x, y, z) * CELL
			break
	if not at.is_finite():
		var logs: int = world.log_col(col.x, col.y)
		if logs == 0:
			return Vector3.INF
		at = Vector3(col.x + 0.5, WorldData.level_of(logs & -logs), col.y + 1.1) * CELL
	world.heap_drop(id, at, n, Dice.angle(), q, lies_until(id))
	if _settling.size() > 64:
		_settling_at(Vector3.INF)
	var swarm := float(Items.get_item(id).get("swarm", {}).get("time", 0.0)) * 1000.0
	_settling[at] = Time.get_ticks_msec() + maxi(SHAKEN_WAIT_MS, roundi(swarm))
	drops_changed.emit(WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL)))
	return at


## Whether a thing shaken off lying at `at` is still not taken by itself (SHAKEN_WAIT_MS); forgets the ones
## whose wait is over.
func _settling_at(at: Vector3) -> bool:
	if _settling.is_empty():
		return false
	var now := Time.get_ticks_msec()
	var waits := false
	for p: Vector3 in _settling.keys():
		if int(_settling[p]) <= now:
			_settling.erase(p)
		elif p.distance_to(at) < 0.05:
			waits = true
	return waits


## The wind breaks a branch off the tree with its trunk in `col` while it has any left
## this year: it lies at `at` (world units, on the ground under the crown) its
## `lies_days` (lies_until). True if one broke.
func blow_branch(col: Vector2i, at: Vector3, angle: float) -> bool:
	if not world.trees.has(col) or not has_crown(col):
		return false
	var s: Dictionary = Trees.SPECIES[world.trees[col]]
	if s.twig == "" or _tree_twigs_left(col, s) <= 0:
		return false
	world.tree_twigs[col] = world.tree_twigs.get(col, 0) + 1
	world.note_light(col.x, col.y)
	world.heap_drop(s.twig, at, 1, angle, Quality.NORMAL, lies_until(s.twig))
	drops_changed.emit(WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL)))
	return true


## A ripe fruit falls off the tree with its trunk in `col` by itself while it has any
## left (Storms): it lies at `at` (world units, on the ground under the crown) its
## `lies_days` (lies_until). True if one fell.
func drop_fruit(col: Vector2i, at: Vector3, angle: float) -> bool:
	if not world.trees.has(col) or not has_crown(col):
		return false
	var s: Dictionary = Trees.SPECIES[world.trees[col]]
	if tree_fruits_left(col, s) <= 0:
		return false
	world.tree_fruits[col] = world.tree_fruits.get(col, 0) + 1
	world.note_light(col.x, col.y)
	var id := frosted(s.fruit, _foot(col))
	var many := 1 + pollen_more(1, pollen_at(col).y)
	world.heap_drop(id, at, many, angle, Quality.NORMAL, lies_until(id))
	drops_changed.emit(WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL)))
	return true


## The sea washes thing `id` up at `at` (world units, on the shore's sand; Storms.wash_up):
## it lies there its `washed_days` (expire_sacks takes it then), unless chunk's shore holds
## `most` such things already. True if it came.
func wash_up(id: String, at: Vector3, angle: float, most: int) -> bool:
	var key := WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL))
	var lying := 0
	for d: Array in world.drops.get(key, []):
		if washed(d) and float(Items.get_item(d[0]).get("washes_up", 0.0)) > 0.0:
			lying += 1
	if lying >= most:
		return false
	var until: float = clock.now() + float(Items.get_item(id).get("washed_days", 3.0))
	var text: String = Specimens.come(id, Dice.unit())[1]
	if world.add_drop(id, at, angle, 1 if text == "" else {"n": 1, "text": text}, until).is_empty():
		return false
	drops_changed.emit(key)
	return true


## Whether thing `d` lying on the ground (WorldData.drops) is one that goes in its time but
## not a body: what the sea washed up (wash_up) or nature dropped (lies_until), an item
## with the day it is gone.
static func washed(d: Array) -> bool:
	return d.size() > 4 and d[0] != Items.SACK and not is_body(d) and (d[4] is float or d[4] is int)


## The day (Clock.now) thing `id` nature drops (a storm's branch, fruit fallen, berries
## knocked off) is gone by: its `lies_days` from now (audit DATA-102: it rots, the grass
## hides it).
func lies_until(id: String) -> float:
	var now: float = clock.now() if clock is Object else float(clock.get("day", 0))
	return now + float(Items.get_item(id).get("lies_days", 3.0))


## Whether the tree with its trunk in `col` still has its crown (a felled one leaves a
## stump): leaves on the columns around the top of its trunk.
func has_crown(col: Vector2i) -> bool:
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if world.leaf_col(col.x + dx, col.y + dz) != 0:
				return true
	return false


func _tree_twigs_left(col: Vector2i, s: Dictionary) -> int:
	return s.twigs - world.tree_twigs.get(col, 0)


## How much more column `col` gives for the bees of the hives round it (Hives.pollen_at): x the
## share more of a bed's harvest, y of a fruit tree's fruit; zero without hives.
func pollen_at(col: Vector2i) -> Vector2:
	return hives.pollen_at(col) if hives != null else Vector2.ZERO


## How many more of `n` things a share `more` of pollination adds (the whole part, and the
## rest by chance).
static func pollen_more(n: int, more: float) -> int:
	if more <= 0.0 or n <= 0:
		return 0
	var extra := float(n) * more
	return floori(extra) + (1 if Dice.unit() < extra - floorf(extra) else 0)


## How much fruit the tree with its trunk in `col` (of species `s`) has left to pick now:
## while it is ripe (the seasons of a bush's berries), its `fruits` a year less what was
## picked; 0 for a species without fruit.
func tree_fruits_left(col: Vector2i, s: Dictionary) -> int:
	var share := Bushes.ripe_share(s, clock.season)
	if s.fruit == "" or share <= 0.0:
		return 0
	return maxi(0, roundi(s.fruits * share) - world.tree_fruits.get(col, 0))


## How many times as often `who` finds seeds (SkillSet.seed_luck: the herbalism skill); 1 for one with no skills.
static func _seed_luck(who) -> float:
	return who.skills.seed_luck() if who != null and who.get("skills") != null else 1.0


func _tree_seeds_left(col: Vector2i, s: Dictionary) -> int:
	if clock.season != AUTUMN or s.seed == "":
		return 0
	return s.seeds - world.tree_seeds.get(col, 0)


## How many berries the bush in `cell` gives today.
func berry_count(cell: Vector3i, b: Dictionary) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([cell, clock.day])
	var share := Bushes.ripe_share(b, clock.season)
	return maxi(1, roundi(rng.randi_range(b.fruit_count[0], b.fruit_count[1]) * share))


## Whether the bush in `cell` has ripe berries to pick.
func ripe(cell: Vector3i, b: Dictionary) -> bool:
	return b.fruit != "" and not world.bush_picked.has(cell) and Bushes.ripe_share(b, clock.season) > 0.0


## The item fruit `id` picked off its plant in `cell` is (backlog 2д.4): its `frosted` one once the mornings there are
## frosty (Warmth.frosty: rowan, rose hip, guelder rose, cranberry sweeter after the frost), else itself.
func frosted(id: String, cell: Vector3i) -> String:
	var f: String = str(Items.get_item(id).get("frosted", "")) if id != "" else ""
	return f if f != "" and clock is Object and Warmth.frosty(world, clock, Vector3(cell) * CELL) else id


## The cell over the trunk's foot of the tree in column `col` (where its frost is asked).
func _foot(col: Vector2i) -> Vector3i:
	return Vector3i(col.x, world.surface_y(col.x, col.y), col.y)


## How many branches the bush in `cell` has left this year.
func twigs_left(cell: Vector3i, b: Dictionary) -> int:
	return b.twigs - world.bush_twigs.get(cell, 0)


# --- Planting ---------------------------------------------------------------------------


## Forgets the blows on trees no longer standing (felled by a storm, burnt, grown over).
func _forget_chops() -> void:
	for col: Vector2i in chops.keys():
		if not world.trees.has(col):
			chops.erase(col)
