extends "res://src/server/requests_plans.gd"
## A player's requests on the server, part 5 (see requests.gd): the workshop and the bags: crafting,
## repair, dyeing, moving things between bags and chests.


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
		Protocol.REDYE:
			if _fit(args, [TYPE_INT, TYPE_STRING]) and _slot(who.inventory, args[0]) and (args[1] == "" or Items.has(args[1])):
				return workshop.redye(args[0], Items.get_item(args[1]).id if args[1] != "" else "")
		Protocol.BAG_PUT:
			if args.size() == 4 and args[1] is int and args[3] is int:
				var from = _bag(args[0])
				var to = _bag(args[2])
				if from != null and to != null and _slot(from, args[1]) and _slot(to, args[3]):
					# A bag opened from the player's bag does not itself move.
					if from == who.inventory and _opened.has(args[1]) or to == who.inventory and _opened.has(args[3]):
						return false
					return from.put_into(args[1], to, args[3])
		Protocol.BAG_MOVE:
			if args.size() == 3 and args[1] is int:
				var from = _bag(args[0])
				var to = _bag(args[2])
				if from != null and to != null and _slot(from, args[1]):
					if from == who.inventory and _opened.has(args[1]):
						return 0
					return from.move_slot_to(args[1], [to] + _chests_beyond(args[2], from))
		Protocol.BAG_ALL:
			if args.size() == 3 and args[2] is int:
				var from = _bag(args[0])
				var to = _bag(args[1])
				if from != null and to != null and from != to:
					return from.move_all_to([to] + _chests_beyond(args[1], from), args[2],
						args[1] if from == who.inventory and args[1] is int else -1)
		Protocol.SORT:
			if args.size() == 3 and args[1] is String and args[2] is int:
				var where = _bag(args[0])
				if where != null:
					where.sort(args[1], args[2])
					return true
		Protocol.BAG_DESTROY:
			if args.size() == 2 and args[1] is int:
				var where = _bag(args[0])
				if where != null and _slot(where, args[1]):
					return where.take_slot(args[1], 1 << 20)
	return null


## What does not fit into the chest at `where` goes on into the other things that store
## within the hand's reach that `who` may open (Territory "chests"), nearest first, but
## bag `from` (user 2026-12-07: «сундук полон» only when every chest near is full). None
## for a bag that is not a placed chest.
func _chests_beyond(where: Variant, from) -> Array:
	if not where is Vector3i:
		return []
	var here: Vector3 = who.position
	var r := (WorldActions.HAND_REACH + WorldActions.REACH_SLACK + 1.0) / WorldActions.CELL
	var c := here / WorldActions.CELL
	var lo := Vector2i(floori(c.x - r) - 1, floori(c.z - r) - 1)
	var hi := Vector2i(floori(c.x + r) + 1, floori(c.z + r) + 1)
	var found := []
	for e: Dictionary in session.placed.near(lo, hi):
		if e.items == null or e.items == from or e.cell == where or _near(e.cell).is_empty() \
				or not session.territory.may(who, e.cell, "chests"):
			continue
		found.append([session.placed.center(e).distance_squared_to(here), e])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return found.map(func(x: Array): return x[1].items)
