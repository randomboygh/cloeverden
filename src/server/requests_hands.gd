extends "res://src/server/requests_base.gd"
## A player's requests on the server, part 2 (see requests.gd): things done by the hands and the body:
## digging, setting, gathering, vessels, sowing, eating, gestures, mending, gear, sleep and seats,
## fights and coming back.


const Dashes := preload("res://src/shared/game/player/dashes.gd")


## Does request `kind` with `args` when it is one of this part's; what the rule gave
## back, null for another kind or args that do not fit.
func _rule_hands(kind: String, args: Array) -> Variant:
	var actions = session.actions
	match kind:
		Protocol.DIG:
			if _fit(args, [TYPE_VECTOR3I, TYPE_VECTOR3I]) and _is_face(args[1]):
				return actions.dig_at(who, args[0], args[1])
		Protocol.PLACE:
			if _fit(args, [TYPE_VECTOR3I, TYPE_VECTOR3I, TYPE_INT]) and _is_face(args[1]):
				return actions.place_at(who, args[0], args[1], args[2])
		Protocol.FRONT:
			if _fit(args, [TYPE_INT]):
				return actions.act_in_front(who, args[0])
		Protocol.DASH:
			if _fit(args, [TYPE_VECTOR2]):
				return Dashes.dash(who, args[0])
		Protocol.GUARD:
			if _fit(args, [TYPE_BOOL]):
				return session.guards.raise(who, args[0])
		Protocol.DRAW:
			if _fit(args, [TYPE_BOOL]):
				return actions.draw(who, args[0])
		Protocol.SHOOT:
			# The aim only gives the way (and the height of a straw target's middle): the shot's reach is the weapon's.
			if _fit(args, [TYPE_VECTOR3]) and args[0].is_finite():
				return actions.shoot(who, args[0])
		Protocol.TEND:
			if _fit(args, [TYPE_INT, TYPE_STRING]):
				return actions.ask(who, args[0], args[1])
		Protocol.NAME_ANIMAL:
			if _fit(args, [TYPE_INT, TYPE_STRING]) and args[1].length() <= NAME_LONG:
				return actions.name_animal(who, args[0], args[1])
		Protocol.GATHER:
			if _fit(args, [TYPE_DICTIONARY]):
				return actions.gather(who, args[0])
		Protocol.PICKUP:
			# [mode, past_limit] or [mode, past_limit, ids not to take] («Не подбирать»).
			if _fit(args, [TYPE_INT, TYPE_BOOL]):
				actions.pick_up_near(who, args[0], args[1])
				return true
			if _fit(args, [TYPE_INT, TYPE_BOOL, TYPE_ARRAY]) and _skip_list(args[2]):
				actions.pick_up_near(who, args[0], args[1], args[2])
				return true
		Protocol.VESSEL_TAKE:
			if _fit(args, [TYPE_INT]):
				return actions.take_vessel(who, args[0])
		Protocol.VESSEL_BOARD:
			if _fit(args, [TYPE_INT]):
				return actions.board_vessel(who, args[0])
		Protocol.VESSEL_JUMP:
			if _fit(args, []):
				return actions.jump_off(who)
		Protocol.VESSEL_LAUNCH:
			if _fit(args, [TYPE_STRING]):
				return actions.launch_from_bag(who, args[0])
		Protocol.PLANT:
			if _fit(args, [TYPE_STRING]):
				return actions.plant(who, args[0])
		Protocol.PLANT_AT:
			if _fit(args, [TYPE_STRING, TYPE_VECTOR3I]):
				return actions.plant_at(who, args[0], args[1])
		Protocol.EAT:
			if _fit(args, [TYPE_INT]) and _slot(who.inventory, args[0]):
				return who.eat(args[0])
		Protocol.REFUEL:
			if _fit(args, [TYPE_INT]) and _slot(who.inventory, args[0]):
				return who.refuel(args[0])
		Protocol.OPEN:
			if _fit(args, [TYPE_INT]) and _slot(who.inventory, args[0]) and who.inventory.slots[args[0]] != null:
				var what: String = who.inventory.slots[args[0]][0]
				if not Treasure.open(who, args[0], session.world, session.territory, session.gen):
					return false
				# A bottle opened is a find of its own (the card of messages in bottles).
				session.deeds.deed(who, "found", what)
				return true
		Protocol.SEA_CAST:
			if _fit(args, [TYPE_INT]) and _slot(who.inventory, args[0]):
				return SeaPost.cast(who, args[0], session.world, session.clock)
		Protocol.SKY_LANTERN:
			if _fit(args, [TYPE_INT]) and (args[0] == -1 or _slot(who.inventory, args[0])):
				var flight := SkyLanterns.let_go(who, args[0], session.world, session.clock)
				if not flight.is_empty():
					session.lantern_flew.emit(flight)
				return not flight.is_empty()
		Protocol.BURY:
			if _fit(args, [TYPE_INT]) and _slot(who.inventory, args[0]):
				return actions.bury(who, args[0])
		Protocol.THROW:
			if _fit(args, [TYPE_INT, TYPE_INT]) and _slot(who.inventory, args[0]):
				who.throw_away(args[0], args[1])
				return true
		Protocol.GESTURE:
			if _fit(args, [TYPE_STRING]):
				if not Gestures.make(who, args[0], _now()):
					return false
				var made := Gestures.of(args[0])
				if made.get("calls", false):
					actions.whistle(who, _now())
				elif made.get("lures", false):
					session.wildlife.blow_bird_call(who, _now())
				return true
		Protocol.MEND:
			if _fit(args, [TYPE_VECTOR3I]):
				return session.decay.mend(who, args[0])
		Protocol.WEAR:
			if _fit(args, [TYPE_INT]) and _slot(who.inventory, args[0]):
				return who.wear(args[0])
		Protocol.TAKE_OFF:
			if _fit(args, [TYPE_STRING]):
				return who.take_off(args[0])
		Protocol.SLEEP:
			if _fit(args, [TYPE_BOOL]):
				return who.sleep(args[0])
		Protocol.LIE_IN:
			if _fit(args, [TYPE_VECTOR3I]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and Placed.is_bed(e) and who.lie_in(e)
		Protocol.SIT_ON:
			if _fit(args, [TYPE_VECTOR3I]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and Placed.is_seat(e) and who.sit_on(e, _now())
		Protocol.FIGHT_BRAVE:
			if _fit(args, []):
				return session.fights.give_up(who.id)
		Protocol.REVIVE:
			# Only the dead come back, at one of their places (the nearest to the one
			# asked for: the fires are looked at anew), or where they fell with the
			# playtest switches or in one's own game (see _revive_at).
			if _fit(args, [TYPE_VECTOR3]) and who.is_dead():
				who.revive(_revive_at(args[0]))
				session.fights.shield(who.id)
				return true
		Protocol.PREPARE:
			# Where the player is about to go: as REVIVE would take it while dead, a
			# teleport's place (Cheats «at», within its bounds) only with the playtest
			# switches' right (`may_cheat`: always in one's own game, LocalHost).
			if _fit(args, [TYPE_VECTOR3]) and args[0].is_finite():
				var at: Vector3 = args[0]
				if who.is_dead():
					at = _revive_at(at)
				elif may_cheat:
					at = at.clamp(-Vector3.ONE * Cheats.MOST_FAR, Vector3.ONE * Cheats.MOST_FAR)
				else:
					return false
				who.going = at
				who.going_ms = Time.get_ticks_msec()
				return true
			return false
	return null


## Where the dead `who` comes back when asking for `at`: the respawn point nearest to it,
## or `at` itself when it is where they fell (the test page's «и где упали») and the
## playtest switches' right allows it (`may_cheat`: always in one's own game); else a
## crafted client would come back beside its sack (2026-11-27 audit NET-6).
func _revive_at(at: Vector3) -> Vector3:
	who.find_respawns(session.placed, session.teams)
	var fell: Array = who.death.get("at", [])
	if may_cheat and fell.size() == 3 and at.distance_to(Vector3(fell[0], fell[1], fell[2])) < REVIVE_NEAR:
		return at
	var best: Vector3 = who.home
	for p: Array in who.respawn_points():
		if at.distance_to(p[1]) < at.distance_to(best):
			best = p[1]
	return best


## Whether `ids` is a list a pickup request may carry as the ids not to take («Не подбирать»): at most
## WorldActions.PICKUP_SKIP_MAX strings, none longer than PICKUP_SKIP_ID (the server trusts no socket).
static func _skip_list(ids: Array) -> bool:
	if ids.size() > WorldActions.PICKUP_SKIP_MAX:
		return false
	for id: Variant in ids:
		if typeof(id) != TYPE_STRING or id.length() > WorldActions.PICKUP_SKIP_ID:
			return false
	return true
