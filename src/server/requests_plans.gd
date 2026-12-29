extends "res://src/server/requests_things.gd"
## A player's requests on the server, part 4 (see requests.gd): the build mode and the farm: the
## blueprint, its things, undo and redo, building, the field works.


## Does request `kind` with `args` when it is one of this part's; what the rule gave
## back, null for another kind or args that do not fit.
func _rule_plans(kind: String, args: Array) -> Variant:
	var actions = session.actions
	match kind:
		Protocol.PLAN:
			# The earthwork flag (8th), the replace flag (9th) and what the eraser touches
			# (10th, Plans.ONLY_*) may be left out: the ground is then taken as it lies, the
			# shape drawn, and the eraser takes blocks and things alike; the door flag (11th:
			# a room drawn gets a ghost door from the bag, Plans.room_door) too, and the palette
			# tab whose things the eraser touches (12th, Plans.TABS).
			var plan_types := [TYPE_STRING, TYPE_VECTOR3I, TYPE_VECTOR3I, TYPE_INT, TYPE_INT, TYPE_BOOL, TYPE_INT]
			for i in range(7, mini(args.size(), 9)):
				plan_types.append(TYPE_BOOL)
			if args.size() >= 10:
				plan_types.append(TYPE_INT)
			if args.size() >= 11:
				plan_types.append(TYPE_BOOL)
			if args.size() >= 12:
				plan_types.append(TYPE_STRING)
			if _fit(args, plan_types) and args[0] in Plans.KINDS and args[6] >= 0 and args[6] < 64 \
					and (args.size() < 10 or args[9] >= Plans.ONLY_ALL and args[9] <= Plans.ONLY_THINGS) \
					and (args.size() < 12 or args[11] in Plans.TABS):
				var replace_it: bool = args.size() >= 9 and args[8]
				var only: int = args[9] if args.size() >= 10 else Plans.ONLY_ALL
				var tab: String = args[11] if args.size() >= 12 else ""
				var drawn: int = session.plans.draw(actions, who, args[0], args[1], args[2], args[3], args[4], args[5],
					args[6], args.size() >= 8 and args[7], replace_it, only, tab)
				if drawn > 0 and args.size() >= 11 and args[10] and args[0] == "cube" and not args[5] and not replace_it:
					session.plans.room_door(actions, who, args[1], args[2], args[3], args[4])
				if args[5] and not replace_it and only != Plans.ONLY_BLOCKS and Plans.within_reach(who, args[1]) \
						and Plans.within_reach(who, args[2]):
					drawn += _take_things_in(args[0], args[1], args[2], args[3], args[4], tab)
				return drawn
		Protocol.BUILD:
			if _fit(args, []):
				return session.plans.build(actions, who)
		Protocol.PLAN_CLEAR:
			if _fit(args, []):
				return session.plans.clear(actions, who)
		Protocol.PLAN_TURN:
			if _fit(args, [TYPE_VECTOR3I]):
				return session.plans.turn_form(actions, who, args[0])
		Protocol.PLAN_UNDO:
			if _fit(args, []):
				return history.undo(actions, who)
		Protocol.PLAN_REDO:
			if _fit(args, []):
				return history.redo(actions, who)
		Protocol.PLAN_THING:
			if _fit(args, [TYPE_STRING, TYPE_VECTOR3I, TYPE_INT, TYPE_BOOL, TYPE_INT]) and args[2] >= 0 and args[2] < 4 \
					and args[4] >= -1 and args[4] < 4:
				return session.plans.put_thing(actions, who, args[0], args[1], args[2], args[3], args[4])
		Protocol.PLAN_THING_MOVE:
			if _fit(args, [TYPE_VECTOR3I, TYPE_VECTOR3I, TYPE_INT, TYPE_INT]) and args[2] >= 0 and args[2] < 4 \
					and args[3] >= -1 and args[3] < 4:
				return session.plans.move_thing(actions, who, args[0], args[1], args[2], args[3])
		Protocol.PLAN_THING_TAKE:
			if _fit(args, [TYPE_VECTOR3I]):
				return session.plans.erase_thing(actions, who, args[0])
		Protocol.PLAN_COPY:
			if _fit(args, [TYPE_VECTOR3I, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_ARRAY, TYPE_BOOL,
					TYPE_BOOL]):
				var copy := Plans.read_copy(args[1], args[2], args[3], session.placed)
				if not copy.is_empty():
					return session.plans.paste(actions, who, args[0], copy, args[4], int(args[5]))
		Protocol.PLAN_BLUEPRINT:
			if _fit(args, [TYPE_VECTOR3I, TYPE_STRING, TYPE_INT, TYPE_BOOL, TYPE_INT, TYPE_DICTIONARY, TYPE_BOOL, TYPE_BOOL]) \
					and args[2] >= 0 and args[2] < 4 and args[4] >= 0 and args[4] <= Plans.Blueprints.MOST_REPEATS \
					and args[5].size() <= 8:
				return session.plans.lay_ready(actions, who, args[0], args[1], args[2], args[3], args[4], args[5], args[6],
					args[7])
		Protocol.FARM:
			if _fit(args, [TYPE_STRING, TYPE_VECTOR3I, TYPE_VECTOR3I, TYPE_BOOL, TYPE_BOOL]) and args[0] in Plans.WORKS:
				return session.plans.mark(actions, who, args[0], args[1], args[2], args[3], args[4])
		Protocol.FARM_WORK:
			if _fit(args, []):
				return session.plans.farm(actions, who)
		Protocol.FARM_CLEAR:
			if _fit(args, []):
				return session.plans.clear(actions, who, true)
	return null


## The eraser's stroke (Protocol.PLAN with the erase flag): the things set down in the box
## of the figure (Plans.erase_box, as high as set) go into the bag, as a tap takes each
## (Placed.take_up: a door or a window leaves its hole's ghost; a grave and a fire are
## left; the user's pick, 2026-11-30). Another player's things on land nobody claimed only
## within the hand's reach, as a tap (Placed.strangers): a stroke emptied a camp with no
## post from 32 m off, through its walls (2026-12-22). How many were taken.
func _take_things_in(kind: String, a: Vector3i, b: Vector3i, height: int, thick: int, tab := "") -> int:
	var p: Vector3 = who.position
	var box := {}
	for c: Vector3i in Plans.erase_box(kind, a, b, height, Vector2(p.x, p.z), thick):
		box[c] = true
	if box.is_empty():
		return 0
	var placed = session.placed
	var lo := Vector2i(mini(a.x, b.x) - Plans.MAX_THICK, mini(a.z, b.z) - Plans.MAX_THICK)
	var hi := Vector2i(maxi(a.x, b.x) + Plans.MAX_THICK, maxi(a.z, b.z) + Plans.MAX_THICK)
	var found := []
	for e: Dictionary in placed.near(lo, hi) + placed.lights:
		if Placed.is_grave(e) or Placed.is_lair(e) or Placed.is_wreck(e) or Placed.is_fire(e) and not Placed.is_hearth(e) or not Plans.in_tab(e.item, tab):
			continue
		var cells: Array[Vector3i] = [e.cell]
		if not Placed.is_light(e):
			cells = placed.cells_of(e)
		for c: Vector3i in cells:
			if box.has(c):
				found.append(e)
				break
	var taken := 0
	for e: Dictionary in found:
		if placed.strangers(who, e) and not WorldActions.within_hand(who, placed.center(e)):
			who.nag("strangers", "[come_closer_for_strangers_things]")
		elif placed.take_up(who, e):
			taken += 1
	return taken
