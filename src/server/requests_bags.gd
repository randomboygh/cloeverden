extends "res://src/server/requests_plans.gd"
## A player's requests on the server, part 5 (see requests.gd): the workshop and the bags: crafting,
## repair, sharpening, dyeing, moving things between bags and chests.


## Does request `kind` with `args` when it is one of this part's; what the rule gave
## back, null for another kind or args that do not fit.
func _rule_bags(kind: String, args: Array) -> Variant:
	match kind:
		Protocol.CRAFT:
			if _fit(args, [TYPE_STRING, TYPE_INT]) and Crafting.BY_ID.has(args[0]):
				return workshop.start(Crafting.get_recipe(args[0]), args[1])
			# What it makes dyed: the dye is checked by the workshop (in the bag, a dye, the
			# thing dyeable).
			if _fit(args, [TYPE_STRING, TYPE_INT, TYPE_STRING]) and Crafting.BY_ID.has(args[0]) and Items.has(args[2]):
				return workshop.start(Crafting.get_recipe(args[0]), args[1], Items.get_item(args[2]).id)
			# With the parts it lacks made first (the player's switch) or only those parts
			# (Workshop.PARTS_WITH, PARTS_ONLY): the dye "" for none.
			if _fit(args, [TYPE_STRING, TYPE_INT, TYPE_STRING, TYPE_INT]) and Crafting.BY_ID.has(args[0]) \
					and (args[2] == "" or Items.has(args[2])) and args[3] >= 0 and args[3] <= 2:
				return workshop.start(Crafting.get_recipe(args[0]), args[1], Items.get_item(args[2]).id if args[2] != "" else "", args[3])
		Protocol.CRAFT_FREE:
			if _fit(args, [TYPE_STRING]) and Crafting.BY_ID.has(args[0]):
				return workshop.give_free(Crafting.get_recipe(args[0]))
		Protocol.GIVE_ALL:
			if _fit(args, [TYPE_BOOL]):
				return workshop.give_all() if args[0] else workshop.take_back_all()
		Protocol.CRAFT_CANCEL:
			if _fit(args, [TYPE_INT]):
				workshop.cancel(args[0])
				return true
			# The whole row job i is in (one cell «×N» of the queue): [i, true].
			if _fit(args, [TYPE_INT, TYPE_BOOL]):
				if args[1]:
					workshop.cancel_row(args[0])
				else:
					workshop.cancel(args[0])
				return true
		Protocol.CRAFT_CANCEL_ALL:
			workshop.cancel_all()
			return true
		Protocol.CRAFT_PAUSE:
			if _fit(args, [TYPE_BOOL]):
				workshop.paused = args[0]
				return workshop.paused
		Protocol.REPAIR:
			if _fit(args, [TYPE_INT]) and _slot(who.inventory, args[0]):
				return workshop.repair(args[0])
		Protocol.SHARPEN:
			if _fit(args, [TYPE_INT]) and _slot(who.inventory, args[0]):
				return Whetstone.sharpen(who, args[0])
		Protocol.REDYE:
			if _fit(args, [TYPE_INT, TYPE_STRING]) and _slot(who.inventory, args[0]) and (args[1] == "" or Items.has(args[1])):
				return workshop.redye(args[0], Items.get_item(args[1]).id if args[1] != "" else "")
		Protocol.REDYE_THING:
			if _fit(args, [TYPE_VECTOR3I, TYPE_STRING]) and (args[1] == "" or Items.has(args[1])):
				# Within a vat's reach (Workshop.placed_to_redye), not the hand's.
				return workshop.redye_placed(session.placed.by_key(args[0]), Items.get_item(args[1]).id if args[1] != "" else "")
		Protocol.BAG_PUT:
			if args.size() == 4 and args[1] is int and args[3] is int:
				var from = _bag(args[0])
				var to = _bag(args[2])
				if from != null and to != null and _slot(from, args[1]) and _slot(to, args[3]):
					# A bag opened from the player's bag does not itself move.
					if from == who.inventory and _opened.has(args[1]) or to == who.inventory and _opened.has(args[3]):
						return false
					if from == to and (from.works.has(args[1]) or from.works.has(args[3])):
						from.swap_works(args[1], args[3])
						return true
					if from != to and _packed_station(args[2]):
						return false
					var into := _station(args[2])
					if from != to and not into.is_empty():
						return _out_of(args[0], StationLoads.lay(workshop, into, from, args[1], args[3])) > 0
					if from.works.has(args[1]):
						return _out_of(args[0], StationLoads.take_back(workshop, from, args[1], to, args[3])) > 0
					var moved: bool = from.slots[args[1]] != null
					var there: Variant = to.slots[args[3]]
					# What is ready in a station goes where there is room, not in the place of another thing: a station
					# takes that in only as a raw one (above).
					if from != to and moved and there != null and there[0] != from.slots[args[1]][0] and _of_station(args[0]):
						var n: int = from.move_slot(args[1], to)
						if n == 0:
							who.nag("lay full", "[no_room_in_the_bag]")
						return _out_of(args[0], n) > 0
					if not from.put_into(args[1], to, args[3]):
						return false
					if moved:
						_took_out(args[0])
						# The two stacks swapped: what lay there came out for it.
						if there != null and is_same(from.slots[args[1]], there):
							_took_out(args[2])
					return true
		Protocol.BAG_MOVE:
			if args.size() == 3 and args[1] is int:
				var from = _bag(args[0])
				var to = _bag(args[2])
				if from != null and to != null and _slot(from, args[1]):
					if from == who.inventory and _opened.has(args[1]):
						return 0
					if from != to and _packed_station(args[2]):
						return 0
					var into := _station(args[2])
					if from != to and not into.is_empty():
						return _out_of(args[0], StationLoads.lay(workshop, into, from, args[1]))
					if from.works.has(args[1]):
						return _out_of(args[0], StationLoads.take_back(workshop, from, args[1], to))
					var n := 0
					for bags: Array in _turns(args[2], to, from):
						n += from.move_slot_to(args[1], bags)
					return _out_of(args[0], n)
		Protocol.BAG_ALL:
			if (args.size() == 3 or args.size() == 4 and args[3] is Array) and args[2] is int:
				var from = _bag(args[0])
				var to = _bag(args[1])
				if from != null and to != null and from != to:
					if _packed_station(args[1]):
						return 0
					var stay := _favourites(args[3]) if args.size() == 4 else []
					var into := _station(args[1])
					if not into.is_empty():
						return _out_of(args[0], StationLoads.lay_all(workshop, into, from, maxi(0, args[2]), stay))
					var n := 0
					for bags: Array in _turns(args[1], to, from):
						n += from.move_all_to(bags, args[2], args[1] if from == who.inventory and args[1] is int else -1, stay)
					return _out_of(args[0], n)
		Protocol.BAG_SPREAD:
			if _fit(args, [TYPE_INT, TYPE_ARRAY, TYPE_BOOL]):
				return who.inventory.spread_to(_plain_chests(), args[0], _favourites(args[1]), args[2])
			# Into the one store named alone, only what lies there already.
			if args.size() == 4 and _fit(args.slice(0, 3), [TYPE_INT, TYPE_ARRAY, TYPE_BOOL]) and args[3] != null:
				var to = _bag(args[3])
				if to != null:
					var is_chest := _station(args[3]).is_empty() and not _packed_station(args[3])
					return who.inventory.spread_to([to] if is_chest else [], args[0], _favourites(args[1]), args[2], true)
		Protocol.OUTFIT_WEAR:
			if _fit(args, [TYPE_INT]):
				return _wear_outfit(args[0])
		Protocol.OUTFIT_SAVE:
			if _fit(args, [TYPE_INT, TYPE_STRING, TYPE_STRING, TYPE_BOOL]):
				return Outfits.save(who, args[0], Protocol.clean_text(args[1], Outfits.NAME_LONG), args[2], args[3])
		Protocol.OUTFIT_FORGET:
			if _fit(args, [TYPE_INT]):
				return Outfits.forget(who, args[0])
		Protocol.SORT:
			if (args.size() == 3 or args.size() == 4 and args[3] is Array) and args[1] is String and args[2] is int:
				var where = _bag(args[0])
				if where != null:
					where.sort(args[1], args[2], _favourites(args[3]) if args.size() == 4 else [])
					return true
		Protocol.WORK_TURN:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT, TYPE_STRING]) and Crafting.BY_ID.has(args[2]):
				var bag = _bag(args[0])
				var e := _station(args[0])
				if bag != null and not e.is_empty() and _slot(bag, args[1]):
					# What the old work took and the new does not goes to the one who turns it.
					return _out_of(args[0], int(StationLoads.turn(workshop, e, args[1], Crafting.get_recipe(args[2])))) > 0
		Protocol.POT_COOK:
			if _fit(args, [TYPE_VECTOR3I, TYPE_ARRAY]) and _products(args[1]):
				var e := _station(args[0])
				if _bag(args[0]) != null and not e.is_empty():
					return PotCook.cook(workshop, e, args[1])
		Protocol.BAG_DESTROY:
			if args.size() == 2 and args[1] is int:
				var where = _bag(args[0])
				if where != null and _slot(where, args[1]):
					_took_out(args[0])
					return where.take_slot(args[1], 1 << 20)
	return null


## Puts outfit `i` of the player on out of their bag and the ordinary chests near; the ids of what is nowhere, false when
## nothing changed.
func _wear_outfit(i: int) -> Variant:
	if i < 0 or i >= who.outfits.size():
		return false
	var chests := _chests_open()
	var done := Outfits.put_on(who.inventory, chests.map(func(e: Dictionary) -> Variant: return e.items), who.outfits[i])
	if done.is_empty():
		who.nag("wear", "[no_free_slot_in_the]")
		return false
	for e: Dictionary in chests:
		if done.from.any(func(bag) -> bool: return is_same(bag, e.items)):
			_took(e)
	return done.lacks


## `n` things went out of the bag named `where` (_took_out); returns `n`.
func _out_of(where: Variant, n: int) -> int:
	if n > 0:
		_took_out(where)
	return n


## Whether `ids` names what a pot takes, one handful to four.
static func _products(ids: Array) -> bool:
	return ids.size() in range(1, Dishes.MOST + 1) and ids.all(func(id: Variant) -> bool: return id is String and Dishes.is_product(id))


## Something went out of the bag named `where` (_bag): out of a stranger's chest it is a theft (_took).
func _took_out(where: Variant) -> void:
	if where is Vector3i:
		_took(session.placed.by_key(where))


## The bags what the player puts into bag `to`, named `where`, goes into, in turns (each the
## bags of an Inventory.move_slot_to). A chest shares it with the ordinary chests near
## (_chests_beyond), its stacks and theirs topped up first. A store of another kind (a trap, a
## fermenting barrel, a box for travellers) was chosen for what it does: it takes all it has
## room for, and only the rest goes on into the chests.
func _turns(where: Variant, to, from) -> Array:
	var beyond := _chests_beyond(where, from)
	if beyond.is_empty() or Items.is_chest(session.placed.by_key(where).get("item", "")):
		return [[to] + beyond]
	return [[to], beyond]


## What does not fit into the store at `where` goes on into the other ordinary chests near
## (_plain_chests), but bag `from` (user 2026-12-07: «сундук полон» only when every chest near
## is full). None for a bag that is not a placed chest.
func _chests_beyond(where: Variant, from) -> Array:
	if not where is Vector3i:
		return []
	var at: Dictionary = session.placed.by_key(where)
	var skip = at.get("items") if not at.is_empty() else null
	return _plain_chests().filter(func(c) -> bool: return c != from and c != skip)


## What the ordinary chests (Items.is_chest: never a drying rack, a trap or a box for
## travellers, decision 236) within a store's reach that `who` may open (Territory "chests")
## hold, nearest first: where things go without the player naming the store.
func _plain_chests() -> Array:
	return _chests_open().map(func(e: Dictionary) -> Variant: return e.items)


## Those chests themselves (Placed's entries).
func _chests_open() -> Array:
	return session.placed.stores_near(who.position + Vector3(0.0, 0.5, 0.0),
		WorldActions.STORE_REACH + WorldActions.REACH_SLACK, who, true)


## The favourites of the player a request brings (`given`, whatever a client sent): only ids, as
## many as Inventory takes.
static func _favourites(given: Array) -> Array:
	return given.slice(0, Inventory.FAVOURITES_MAX).filter(func(id: Variant) -> bool: return id is String)
