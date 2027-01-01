extends "res://src/server/requests_hands.gd"
## A player's requests on the server, part 3 (see requests.gd): the placed things: setting them down,
## taking, moving, fires, water, doors, bells, tabletops, signs.


## Does request `kind` with `args` when it is one of this part's; what the rule gave
## back, null for another kind or args that do not fit.
func _rule_things(kind: String, args: Array) -> Variant:
	var placed = session.placed
	match kind:
		Protocol.PROP_PUT:
			if _fit(args, [TYPE_STRING, TYPE_INT, TYPE_INT]):
				return placed.put_from_bag(who, args[0], args[1], args[2])
			if _fit(args, [TYPE_STRING, TYPE_INT, TYPE_INT, TYPE_INT]) and args[3] >= 0 and args[3] < 4:
				return placed.put_from_bag(who, args[0], args[1], args[2], args[3])
		Protocol.PROP_PUT_AT:
			if _fit(args, [TYPE_STRING, TYPE_VECTOR3I]):
				return placed.put_at(who, args[0], args[1], session.world.size_y)
			if _fit(args, [TYPE_STRING, TYPE_VECTOR3I, TYPE_INT]) and args[2] >= 0 and args[2] < 4:
				return placed.put_at(who, args[0], args[1], session.world.size_y, args[2])
			# The turn kept for things of its kind (BuildMode.kept_turns): taken by any thing.
			if _fit(args, [TYPE_STRING, TYPE_VECTOR3I, TYPE_INT, TYPE_BOOL]) and args[2] >= 0 and args[2] < 4:
				return placed.put_at(who, args[0], args[1], session.world.size_y, args[2], args[3])
			# And the side of the wall's face tapped (Placed.plane_turn), -1 for none.
			if _fit(args, [TYPE_STRING, TYPE_VECTOR3I, TYPE_INT, TYPE_BOOL, TYPE_INT]) and args[2] >= 0 and args[2] < 4 \
					and args[4] >= -1 and args[4] < 4:
				return placed.put_at(who, args[0], args[1], session.world.size_y, args[2], args[3], args[4])
		Protocol.LIGHT_PUT:
			if _fit(args, [TYPE_STRING, TYPE_INT]):
				return placed.put_light_from_bag(who, args[0], args[1])
			if _fit(args, [TYPE_STRING, TYPE_VECTOR3I, TYPE_INT]):
				return placed.put_light_at(who, args[0], args[1], args[2])
			if _fit(args, [TYPE_STRING, TYPE_VECTOR3I, TYPE_INT, TYPE_INT]) and args[3] >= 0 and args[3] < 4:
				return placed.put_light_at(who, args[0], args[1], args[2], args[3])
			# And how it hangs (Placed.HANG_NONE ... HANG_CEILING): the server checks its wall or ceiling.
			if _fit(args, [TYPE_STRING, TYPE_VECTOR3I, TYPE_INT, TYPE_INT, TYPE_INT]) and args[3] >= 0 and args[3] < 4 \
					and args[4] >= Placed.HANG_NONE and args[4] <= Placed.HANG_CEILING:
				return placed.put_light_at(who, args[0], args[1], args[2], args[3], args[4])
		Protocol.ROPE_THROW:
			if _fit(args, [TYPE_VECTOR3I]):
				return Ropes.throw(placed, who, args[0])
		Protocol.ZIP_TAP:
			if _fit(args, [TYPE_VECTOR3I]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and session.zips.tap(who, e)
		Protocol.ZIP_OFF:
			if _fit(args, []):
				return session.zips.let_go(who)
		Protocol.ZIP_TAKE:
			if _fit(args, [TYPE_VECTOR3I]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and session.zips.take_off(who, e, session.players)
		Protocol.PROP_TAKE:
			if _fit(args, [TYPE_VECTOR3I]) or _fit(args, [TYPE_VECTOR3I, TYPE_STRING]):
				var e: Dictionary = _near(args[0], args[1] if args.size() > 1 else "")
				if e.is_empty() and not placed.by_key(args[0]).is_empty():
					# Said, not left silent: the thing tapped stays where it stands.
					who.nag("take", "[too_far]")
				if e.is_empty() or not placed.take_up(who, e):
					return false
				_took(e)
				return true
		Protocol.PROP_MOVE:
			if _fit(args, [TYPE_VECTOR3I, TYPE_VECTOR3I, TYPE_INT]) and args[2] >= 0 and args[2] < 4:
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.move(who, e, args[1], args[2])
			# A door, a window or a hatch moved along its wall (Placed.move_opening): the wall's
			# cell pressed, its turn (found again by the server) and the side of the face, -1 for none.
			if _fit(args, [TYPE_VECTOR3I, TYPE_VECTOR3I, TYPE_INT, TYPE_INT]) and args[2] >= 0 and args[2] < 4 \
					and args[3] >= -1 and args[3] < 4:
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.move_opening(who, e, args[1], args[3])
		Protocol.PROP_FIRE:
			if _fit(args, [TYPE_VECTOR3I, TYPE_BOOL]):
				var e: Dictionary = _near(args[0])
				if not e.is_empty() and args[1] and Placed.is_light(e):
					return placed.refuel_light(who, e)
				if e.is_empty() or not placed.is_fire(e):
					return false
				if args[1]:
					return placed.feed(who, e)
				# Feeding helps anyone's fire; putting one out in a claim is the builders' (douse).
				return placed.douse(who, e)
		Protocol.PROP_DRINK:
			if _fit(args, [TYPE_VECTOR3I]):
				var e: Dictionary = _near(args[0])
				# Rain water caught in a claim, or a well's, is taken as from its chests (in the rule).
				if e.is_empty():
					return false
				if Placed.is_well(e):
					return placed.draw_from_well(who, e)
				return Placed.is_catcher(e) and placed.draw_water(who, e)
		Protocol.PROP_OPEN:
			if _fit(args, [TYPE_VECTOR3I]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.swing(who, e)
		Protocol.PROP_RING:
			if _fit(args, [TYPE_VECTOR3I]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.ring(who, e, _now())
		Protocol.BOARD_BEGIN:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT, TYPE_STRING, TYPE_INT, TYPE_INT, TYPE_INT]):
				# A bot is called only by one who may cheat here, as to the cards.
				if args[5] != session.board_games.ANYBODY:
					if not may_cheat:
						return false
					if log_cheats:
						flagged.emit("cheats", "board_bot")
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and session.board_games.begin(who, e, args[1], args[2], args[3], args[4], _now(), args[5])
		Protocol.BOARD_JOIN:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and session.board_games.join(who, e, args[1], _now())
		Protocol.BOARD_MOVE:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT, TYPE_INT, TYPE_STRING]) and args[3].length() <= BoardParty.MOVE_LONG:
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and session.board_games.move(who, e, args[1], args[2], args[3], _now())
		Protocol.BOARD_SAY:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT, TYPE_STRING]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and session.board_games.say(who, e, args[1], args[2])
		Protocol.CARD_BEGIN:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT, TYPE_STRING, TYPE_STRING, TYPE_INT, TYPE_INT]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and session.card_games.begin(who, e, args[1], args[2], args[3], args[4], args[5], _now())
		Protocol.CARD_JOIN:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT, TYPE_INT]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and session.card_games.join(who, e, args[1], args[2], _now())
		Protocol.CARD_ACT:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT, TYPE_INT, TYPE_STRING, TYPE_INT, TYPE_INT]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and session.card_games.act(who, e, args[1], args[2], args[3], args[4], args[5], _now())
		Protocol.CARD_BOT:
			if may_cheat and _fit(args, [TYPE_VECTOR3I, TYPE_INT]):
				if log_cheats:
					flagged.emit("cheats", "card_bot")
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and session.card_games.call_bot(who, e, args[1], _now())
			return false
		Protocol.CARD_HAND:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT]):
				var e: Dictionary = _near(args[0])
				return session.card_games.hand(who, e, args[1]) if not e.is_empty() else []
		Protocol.MUSIC_BOX_WIND:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT, TYPE_BOOL]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and session.music_boxes.wind(e, args[1], args[2], _now())
		Protocol.MUSIC_BOX_PUT:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT, TYPE_INT]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and session.music_boxes.put_in(who, e, args[1], args[2])
		Protocol.MUSIC_BOX_JOIN:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT]):
				return session.music_boxes.join(who, args[0], args[1])
		Protocol.THANK:
			if _fit(args, [TYPE_VECTOR3I]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and session.thanks.say(who, e, session.world, _now())
		Protocol.THANKS_READ:
			if _fit(args, [TYPE_INT]):
				return session.thanks.read(who.id, args[0])
		Protocol.HOME_CHORES:
			if args.is_empty():
				return HomeChores.list(session, who)
		Protocol.ERRAND_ASK:
			if _fit(args, [TYPE_ARRAY]):
				return session.errands.ask(who, args[0])
		Protocol.ERRAND_SAY:
			if _fit(args, [TYPE_STRING]):
				return session.errands.say(who, Protocol.clean_text(args[0], session.errands.WORDS))
		Protocol.ERRAND_TICK:
			if _fit(args, [TYPE_INT, TYPE_BOOL]):
				return session.errands.tick(who, args[0], args[1])
		Protocol.ERRAND_DROP:
			if _fit(args, [TYPE_INT]):
				return session.errands.drop(who, args[0])
		Protocol.NAME_PLACE:
			if _fit(args, [TYPE_STRING, TYPE_VECTOR2I, TYPE_STRING]):
				return session.place_names.name_it(who, args[0], args[1], args[2], session.clock.now())
		Protocol.UNNAME_PLACE:
			if _fit(args, [TYPE_STRING, TYPE_VECTOR2I]):
				return may_host and session.place_names.take_off(args[0], args[1])
		Protocol.TOP_TAP:
			if _fit(args, [TYPE_VECTOR3I, TYPE_VECTOR3I]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and Placed.is_tabletop(e) and placed.tap_top(who, e, args[1], _now())
		Protocol.PROP_PLUCK:
			if _fit(args, [TYPE_VECTOR3I]):
				var e: Dictionary = _near(args[0])
				if not e.is_empty() and Placed.is_cup(e):
					return placed.take_sap(who, e)
				if not e.is_empty() and Placed.Vines.is_trellis(e):
					return Placed.Vines.tap(placed, who, e, session.clock)
				if not e.is_empty() and Placed.TubTrees.is_tub(e):
					return Placed.TubTrees.tap(placed, who, e, session.clock)
				return not e.is_empty() and Placed.is_target(e) and placed.pluck(who, e)
		Protocol.PIN_TAP:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.take_off(who, e, args[1])
			if _fit(args, [TYPE_VECTOR3I]):
				var e: Dictionary = _near(args[0])
				if not e.is_empty() and Placed.is_trophy_board(e):
					return placed.tap_trophy(who, e)
				if not e.is_empty() and Placed.is_tank(e):
					return placed.tap_tank(who, e)
				return not e.is_empty() and Placed.is_case(e) and placed.tap_pin(who, e)
		Protocol.IVY_CUT:
			if _fit(args, [TYPE_VECTOR3I, TYPE_VECTOR2I]) and Ivy.within(args[1].x, args[1].y):
				var e: Dictionary = session.placed.by_key(args[0])
				return Ivy.is_ivy(e) and WorldActions.within_hand(who, (Vector3(Ivy.front(e, args[1].x, args[1].y)) + Vector3(0.5, 0.5, 0.5)) * Ivy.CELL) \
					and session.ivy.cut(who, e, args[1].x, args[1].y)
		Protocol.SKETCH:
			if _fit(args, [TYPE_INT, TYPE_ARRAY, TYPE_PACKED_BYTE_ARRAY]):
				return session.drawings.draw(who, args[0], args[1], args[2])
		Protocol.MIRROR_LOOKS:
			# A look is a few short fields (Looks.clean keeps only the known ones, each among the options).
			if _fit(args, [TYPE_VECTOR3I, TYPE_DICTIONARY]) and args[1].size() <= LOOKS_MOST:
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.at_mirror(who, e, args[1])
		Protocol.SIGN_WRITE:
			if _fit(args, [TYPE_VECTOR3I, TYPE_STRING]) and args[1].length() <= SIGN_MAX:
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.write(who, e, args[1])
		Protocol.PAINT:
			if _fit(args, [TYPE_VECTOR3I, TYPE_STRING]) and args[1].length() <= PAINT_MAX:
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.paint(who, e, args[1])
		Protocol.PHOTO_PRINT:
			if _fit(args, [TYPE_INT, TYPE_STRING]) and args[1].length() <= PAINT_MAX and _slot(who.inventory, args[0]):
				return PhotoPrint.put(who, args[0], args[1])
		Protocol.CARVE:
			if _fit(args, [TYPE_VECTOR3I, TYPE_STRING]) and args[1].length() <= Placed.Carvings.MOST_TEXT:
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.carve(who, e, args[1], workshop.knowledge.creature_ids())
		Protocol.HEDGE_TRIM:
			if _fit(args, [TYPE_VECTOR3I, TYPE_STRING, TYPE_INT, TYPE_BOOL]) and (args[1] == "" or args[1] in Placed.Hedges.FORMS) \
					and args[2] >= 0 and args[2] < Placed.Hedges.HEIGHTS.size():
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and Placed.Hedges.trim(placed, who, e, args[1], args[2], args[3], session.clock)
		Protocol.BOOK_WRITE:
			if _fit(args, [TYPE_INT, TYPE_STRING, TYPE_STRING, TYPE_STRING, TYPE_ARRAY, TYPE_STRING]) and args[1].length() <= BOOK_TITLE_MAX \
					and args[2].length() <= BOOK_BODY_MAX and args[3].length() <= PAINT_MAX and _slot(who.inventory, args[0]) \
					and args[4].size() <= Books.PARTS_MOST and args[4].all(func(x) -> bool: return x is int) and args[5].length() <= BOOK_DYE_MAX:
				return Books.write(who, args[0], args[1], args[2], args[3], args[4], args[5])
		Protocol.BOOK_SHELVE:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT]) and _slot(who.inventory, args[1]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.shelve(who, e, args[1])
		Protocol.BOOK_TAKE:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.unshelve(who, e, args[1])
		Protocol.BOOK_GUEST:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT, TYPE_BOOL]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.guest_book(who, e, args[1], args[2])
		Protocol.BOOK_SIGN:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT, TYPE_STRING, TYPE_ARRAY]) and args[2].length() <= BOOK_BODY_MAX \
					and args[3].size() <= Books.PARTS_MOST and args[3].all(func(x) -> bool: return x is int):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.sign_book(who, e, args[1], args[2], args[3])
		Protocol.BOOK_COPY:
			if _fit(args, [TYPE_INT]) and _slot(who.inventory, args[0]):
				return Books.copy_slot(who, args[0])
		Protocol.NOTE_WRITE:
			if _fit(args, [TYPE_INT, TYPE_STRING]) and args[1].length() <= NOTE_MAX and _slot(who.inventory, args[0]):
				return Notes.write(who, args[0], args[1])
		Protocol.NOTE_PIN:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT]) and _slot(who.inventory, args[1]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.pin_note(who, e, args[1])
		Protocol.NOTE_UNPIN:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.unpin_note(who, e, args[1])
		Protocol.MAP_WRITE:
			if _fit(args, [TYPE_INT, TYPE_STRING]) and args[1].length() <= NOTE_MAX and _slot(who.inventory, args[0]):
				return OwnTreasure.write(who, args[0], args[1])
		Protocol.BOOK_COPY_SHELF:
			if _fit(args, [TYPE_VECTOR3I, TYPE_INT]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.copy_book(who, e, args[1])
		Protocol.SIGN_TURN:
			if _fit(args, [TYPE_VECTOR3I]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.turn_sign(who, e)
		Protocol.PROP_DESTROY:
			if _fit(args, [TYPE_VECTOR3I]):
				var e: Dictionary = _near(args[0])
				return not e.is_empty() and placed.lets(who, e, "build") and placed.destroy(e)
	return null
