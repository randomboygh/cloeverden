extends "res://src/shared/game/placed/placed_spots.gd"
## Placed things, part 4 (see placed.gd): setting things down from the bag or a blueprint, taking
## them up, moving them in the build mode; the openings cut into walls and the blocks they took
## out (cut_of, _move_opening, _mend).

## The cells round an opening whose blocks tell what its wall is made of (cut_of): its
## sides and the one over it, not the floor under it.
const AROUND: Array[Vector3i] = [Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), Vector3i(0, 1, 0)]
## The blueprint (Plans), set by the session: an opening taken out of a wall, or moved
## off with too few blocks to fill its place, leaves ghost blocks there (take_up, move);
## null on a client's copy.
var plans
## The cells things and lights were taken up from (their north-west ones): what is set down there again teaches the skill of
## building nothing, as a block put back where one was dug out (WorldActions._undone). Not kept in the save; past LIFTED_KEPT
## cells the oldest is forgotten.
var _lifted := {}
const LIFTED_KEPT := 4096


## Whether a thing or a light set down at north-west cell `cell` is new work for the skill of building: none was taken up
## from there.
func is_fresh(cell: Vector3i) -> bool:
	return not _lifted.has(cell)


func _note_lifted(cell: Vector3i) -> void:
	_lifted[cell] = true
	if _lifted.size() > LIFTED_KEPT:
		_lifted.erase(_lifted.keys()[0])


## `down`: whether `who` has set a thing or a light down by hand at north-west cell `spot`. New work there (is_fresh) teaches
## building its `each`, as a block does (decision 255); the blueprint's teach by its swing (Plans._built_swing).
func _by_hand(who, spot: Vector3i, down: bool) -> bool:
	var sk = who.get("skills")
	if down and sk != null and is_fresh(spot):
		sk.gain_each("build")
	return down


## `who` places item `id` from the bag (from bag slot `slot` when given, else the first
## that holds it) on free cells of level ground in front (its square, see sizes; stairs
## also over air), turned to face `who` (to face the camera turned `view`, 0..3, when given
## and faces_view), at or below level `top`, with a tool of its `place_tool` class in the bag; a thing that stores brings back
## what it held. True if it was placed.
func put_from_bag(who, id: String, slot: int, top: int, view := -1) -> bool:
	var item := Items.get_item(id)
	var inv = who.inventory
	if slot < 0:
		for i in inv.slots.size():
			if slot < 0 and inv.slots[i] != null and inv.slots[i][0] == item.get("id", ""):
				slot = i
	if item.get("prop", "none") == "none" or slot < 0 or slot >= inv.slots.size() or inv.slots[slot] == null \
			or inv.slots[slot][0] != item.id:
		return false
	if item.place_tool != "none" and not Tools.holds(inv, item.place_tool):
		who.nag("put", Lang.line("[to_place_it_you_need]", [Items.tool_title(item.place_tool)]))
		return false
	# A statue of a large beast stands on more cells (Statues).
	item = Items.get_item(put_as(item.id, -1, Marks.own(Inventory.text_of(inv.slots[slot]))))
	var turn := view if view >= 0 and faces_view(item.id) else turn_facing(who.facing_step())
	var shape := _shape_of(item.id, turn)
	var n := size_of(item.id)
	var rest := rest_of(item.id)
	if rest == ON_TRUNK:
		var step: Vector2i = who.facing_step()
		var ahead: Vector3i = who.feet() + Vector3i(step.x, 0, step.y)
		var found := _trunk_spot(who, item.id, ahead, top, turn)
		if found[0] == null:
			who.nag("put", why_no_trunk(item.id, ahead))
			return false
		return _by_hand(who, found[0], _set_down(who, item, slot, found[0], found[1], shape.offsets))
	var spot: Variant = _spot_in_front(who, top, n, shape.offsets, rest, shape.high)
	if spot == null:
		who.nag("put", "[there_is_no_wall_in]" if rest == ON_WALL else "[ivy_needs_soil_by_a]" if rest == AT_FOOT else "[needs_shallow_water_in]" if rest == IN_WATER \
			else "[needs_a_pit]" if rest == OVER_PIT else Lang.line("[needs_a_level_space_in]", [n, n]) if rest != ANYWHERE else "[no_room_for_stairs_in]")
		return false
	if rest == ON_WALL or rest == AT_FOOT:
		turn = wall_turn(item.id, spot, turn)
	return _by_hand(who, spot, _set_down(who, item, slot, spot, turn, shape.offsets))


## The build mode (Protocol.PROP_PUT_AT): `who` sets thing `id` from the bag down at cell
## `aim` (the cell tapped, within the reach of placing), its front to them or turned as
## put_spot finds best (`face`: the side of the face tapped, -1 none): on the free
## cells nearest it at that level (or one up or down). A door or a window cuts its
## opening into a wall: the blocks put there (not natural ground) where it goes are taken
## out and fall as if dug. True if it was set down.
func put_at(who, id: String, aim: Vector3i, top: int, view := -1, kept := false, face := -1) -> bool:
	var item := Items.get_item(id)
	if item.get("prop", "none") == "none":
		return false
	var slot: int = -1
	var inv = who.inventory
	for i in inv.slots.size():
		if slot < 0 and inv.slots[i] != null and inv.slots[i][0] == item.id:
			slot = i
	if slot < 0:
		who.nag("put", Lang.line("[not_in_the_bag]", [Items.title(id)]))
		return false
	if item.place_tool != "none" and not Tools.holds(inv, item.place_tool):
		who.nag("put", Lang.line("[to_place_it_you_need]", [Items.tool_title(item.place_tool)]))
		return false
	if not in_reach(who, aim):
		who.nag("put", "[too_far]")
		return false
	# A rug tapped onto the side of a wall hangs there (put_as); the bag's rug is what is taken.
	item = Items.get_item(put_as(item.id, face, Marks.own(Inventory.text_of(inv.slots[slot]))))
	var found := put_spot(who, item.id, aim, top, view, kept, face)
	var spot: Variant = found[0]
	var turn: int = found[1]
	var rest := rest_of(item.id)
	var shape := _shape_of(item.id, turn)
	var cuts: bool = Items.cuts_wall(item)
	if spot == null:
		who.nag("put", why_no_trunk(item.id, aim) if rest == ON_TRUNK else "[needs_a_pit]" if rest == OVER_PIT else "[ivy_needs_soil_by_a]" if rest == AT_FOOT else Lang.line("[no_room_here]", [Items.title(id)]))
		return false
	if hangs_back(item.id):
		turn = wall_turn(item.id, spot, turn)
	var opening: Array[Vector3i] = []
	if cuts:
		opening = _opening_at(item.id, spot, turn)
	for c in opening:
		if territory != null and not territory.may(who, c, "build"):
			return false
	if not _swap_out_fences(who, item, spot, turn, shape.offsets):
		return false
	return _by_hand(who, spot, _set_down(who, item, slot, spot, turn, shape.offsets, opening))


## The pattern each player gave the last tile of a kind (paint): [Player.id, item] -> its picture; the next they lay is
## laid with it (_tile_text). Not saved.
var floor_patterns := {}


## Whether the land lets `who` build where thing `item` would stand at `spot` turned `turn`: in every cell it fills,
## and at its north-west corner, by which the requests name it (at). A word to them if not.
func _may_stand(who, item: String, spot: Vector3i, turn: int) -> bool:
	if territory == null or territory.all_open():
		return true
	for c in stands_on({"item": item, "cell": spot, "turn": turn}):
		if not territory.may(who, c, "build"):
			return false
	return true


## A wicket or a gate `item` set down at `spot` filling `offsets` into a fence: the segments
## where it goes back into the bag of `who`, only once the gate is sure to stand
## (2026-12-03 audit GAME-108: the land of the segments and of its cells, a claim it makes,
## room in the bag for them all, the hands' strength). False when one of these fails and
## nothing is taken; true for anything else.
func _swap_out_fences(who, item: Dictionary, spot: Vector3i, turn: int, offsets: Array) -> bool:
	var fences: Variant = _fences_under(who, item, spot, offsets)
	if fences == null:
		return false
	if fences.is_empty():
		return true
	if not _may_stand(who, item.id, spot, turn) or item.claims and territory != null and not territory.can_claim(who, spot):
		return false
	var vitals = who.get("vitals")
	if vitals != null and not vitals.can("place"):
		who.nag("tired", "[no_strength_you_need_to]")
		return false
	for f: Dictionary in fences:
		who.give(f.item, 1)
		_remove(f)
	return true


## A wicket or a gate `item` set down at `spot` filling `offsets` into a fence: the segments
## where it goes, to go back into the bag of `who` (none for anything else). Null when
## one may not be taken (the land's rights, no room in the bag for them all); nothing is
## taken here.
func _fences_under(who, item: Dictionary, spot: Vector3i, offsets: Array) -> Variant:
	var out: Array[Dictionary] = []
	if not (item.get("door", false) and item.get("fence", false)):
		return out
	var need := {}
	for o: Vector3i in offsets:
		var f: Dictionary = _fences.get(spot + o, {})
		if not f.is_empty() and is_fence(f) and not out.has(f):
			if territory != null and not territory.may(who, f.cell, "build"):
				return null
			out.append(f)
			need[f.item] = need.get(f.item, 0) + 1
	for id: String in need:
		if who.inventory.room_for(id) < need[id]:
			who.nag("full", "[the_bag_is_full]")
			return null
	return out


## A ghost thing `t` of the blueprint (Plans.things) set down for real from the bag of `who`
## where it stands, turned as it is, when it fits there now (as put_at would set it: its
## cells free but for the blocks an opening takes out, the ground under it ready, `who` not
## in its way): Plans.build. A door or a window remembers the ghost blocks it took the
## place of as cut (its `wall`), so moved or taken it walls its place up with them. 1 set
## down, 0 not now (not in the bag, no tool, no room yet, not allowed), -1 the hands too tired.
func put_ghost(who, t: Dictionary) -> int:
	var item := Items.get_item(t.item)
	var inv = who.inventory
	var slot := -1
	for i in inv.slots.size():
		# (A statue of a beast too long for the ghost's cells is not the one meant.)
		if slot < 0 and inv.slots[i] != null and inv.slots[i][0] == item.get("id", "") \
				and put_as(item.id, -1, Marks.own(Inventory.text_of(inv.slots[i]))) == item.id:
			slot = i
	if slot < 0 or item.get("prop", "none") == "none":
		return 0
	if item.place_tool != "none" and not Tools.holds(inv, item.place_tool):
		who.nag("put", Lang.line("[to_place_it_you_need]", [Items.tool_title(item.place_tool)]))
		return 0
	var spot: Vector3i = t.cell
	var turn: int = posmod(int(t.turn), 4)
	var shape := _shape_of(item.id, turn)
	var cuts: bool = Items.cuts_wall(item)
	# Its own cells are cut, never the floor under it (a hatch: the floor it goes into).
	_reset_search()
	_swap_fences = item.get("door", false) and item.get("fence", false)
	var fits := _fits(who, spot, world.size_y, shape.offsets, rest_of(item.id), shape.high, spot.y if cuts else NO_CUT)
	_swap_fences = false
	if not fits:
		return 0
	if hangs_back(item.id):
		turn = wall_turn(item.id, spot, turn)
	var opening: Array[Vector3i] = []
	if cuts:
		opening = _opening_at(item.id, spot, turn)
	if not _may_stand(who, item.id, spot, turn):
		return 0
	for c in opening:
		if territory != null and not territory.may(who, c, "build"):
			return 0
	if item.claims and territory != null and not territory.can_claim(who, spot):
		return 0
	if not _swap_out_fences(who, item, spot, turn, shape.offsets):
		return 0
	var had := {}
	var wall: Dictionary = t.get("wall", {})
	for o: Vector3i in wall:
		var m := Mat.index(Items.get_item(wall[o]).get("place", ""))
		if m > 0:
			had[o] = Mat.IDS[m]
	return 1 if _set_down(who, item, slot, spot, turn, shape.offsets, opening, had) else -1


## Takes the block put in cell `c` out for an opening: it falls on the ground there as if
## dug, or with `drop` false it is the caller's (_move_opening). The id of its material,
## "" where there was none.
func _cut(c: Vector3i, drop := true) -> String:
	var m: int = world.get_cell(c.x, c.y, c.z)
	if m == Mat.AIR or m == Mat.WATER:
		return ""
	var back: String = Mat.RECORDS[m].item
	world.set_cell(c.x, c.y, c.z, Mat.AIR)
	world.note_edit(c.x, c.z)
	if drop and back != "":
		world.heap_drop(back, (Vector3(c) + Vector3(0.5, 0.0, 0.5)) * CELL, 1)
		drops_changed.emit(WorldData.chunk_key(c.x, c.z))
	cell_changed.emit(c)
	return Mat.IDS[m]


## Sets thing `item` from bag slot `slot` of `who` down at north-west cell `spot`, turned
## `turn`, filling `offsets` from it, the blocks of `opening` taken out first (a door, a
## window), remembered by it (`cut`; and the material of `had`, offset -> material id, in a
## cell with none: a ghost door's ghost wall, put_ghost), the blueprint's ghost blocks and
## ghost things in its cells taken off: the land's rights, the hands' stamina, the ground
## under it levelled. True if it was set down.
func _set_down(who, item: Dictionary, slot: int, spot: Vector3i, turn: int, offsets: Array, opening: Array[Vector3i] = [],
		had := {}) -> bool:
	var inv = who.inventory
	if not _may_stand(who, item.id, spot, turn):
		return false
	# A crayfish trap (`night_catch.item`) catches in fresh water only: not set down in the sea's.
	if item.get("night_catch", {}).get("item", "") != "" and world.sea(spot.x, spot.y, spot.z):
		who.nag("put", "[needs_fresh_water_not_the_sea]")
		return false
	if item.claims and territory != null and not territory.can_claim(who, spot):
		return false
	# A banner stands only on land claimed (backlog 2г item 26: on one's own land; territory.may has let them build).
	if item.get("banner", false) and territory != null and territory.claim_at(spot).is_empty():
		who.nag("put", "[a_banner_stands_only_on_your_land]")
		return false
	if not who.act("place"):
		return false
	var cut := {}
	for c in opening:
		var m := _cut(c)
		if m != "":
			cut[c - spot] = m
		elif had.has(c - spot):
			cut[c - spot] = had[c - spot]
	var taken: Array = inv.use_slot(slot, 1)
	if rest_of(item.id) == OVER_PIT:
		var broken := broken_cover(spot)
		if not broken.is_empty():
			_clear_cover(broken)
	_ready_ground(item.id, offsets.map(func(o: Vector3i) -> Vector3i: return spot + o))
	var by: Variant = who.get("id")
	# A sign taken up with words on it says them again (Inventory.text_of); a thing keeps its maker's name apart (Marks).
	var e := put(item.id, spot, {"items": taken[3] if taken.size() > 3 else null, "by": by if by is int else 0, "turn": turn,
		"text": _tile_text(who, item.id, Marks.own(Inventory.text_of(taken))), "mark": Inventory.maker_of(taken), "quality": Inventory.quality(taken), "cut": cut})
	if plans != null:
		# Set into a hole the blueprint was to wall up (one left by an opening taken out),
		# it takes the ghost blocks' place; where ghost things stood it takes theirs.
		if is_opening(item.id):
			plans.drop_ghosts(_opening_at(item.id, spot, turn))
		plans.drop_things_in(_opening_at(item.id, spot, turn))
	world.note_edit(spot.x, spot.z)
	if item.claims and territory != null:
		territory.add_claim(who.get("id") if who.get("id") != null else 0, e, str(who.get("player_name") if who.get("player_name") != null else ""))
	return true


## The picture tile `item` of the floor is laid with by `who`, its slot's text being `text`: one bare in the bag is laid with
## the pattern they gave the last tile of its kind (floor_patterns), a handful of each of its pebbles taken from their bag;
## bare when some are missing (they are told which). Any other thing keeps its text.
func _tile_text(who, item: String, text: String) -> String:
	if text != "" or rest_of(item) != ON_FLOOR:
		return text
	var pattern: String = floor_patterns.get([who.get("id"), item], "")
	if pattern == "":
		return ""
	var due := Picture.dyes_used(item, pattern)
	var none := PackedStringArray()
	for id in due:
		if who.inventory.count(id) < 1:
			none.append(Items.title(id))
	if not none.is_empty():
		who.nag("paint", Lang.line("[mosaic_needs_pebbles]", [none[0]]))
		return ""
	for id in due:
		who.inventory.remove(id, 1)
	return pattern


## `who` takes placed thing `e` back into the bag, a thing that stores with what it holds
## (its weight and theirs go to the bag), a sign with its words, a note with its words (its writer too, where
## they may not build), an opening leaving ghost
## blocks in its hole; not a campfire (see put_out and destroy), and a
## fireplace only put out (is_hearth). True if it was taken.
func take_up(who, e: Dictionary) -> bool:
	# A note hung up is taken down by whoever may build there and by its writer (backlog 2о item 4, user's pick).
	var writer := is_note(e) and Notes.is_writer(who, e.get("text", ""))
	# A rope left hanging is taken back by its thrower too (Ropes), a ball by its owner wherever it rolled (Balls).
	writer = writer or (is_rope(e) or is_ball(e)) and who.get("id") is int and int(e.get("by", 0)) == who.id and who.id != 0
	if not writer and not lets(who, e, "build"):
		return false
	if is_light(e):
		return take_light(who, e)
	if e.has("zip"):
		who.nag("take", "[take_the_rope_off_first]")
		return false
	if is_grave(e):
		_remove(e)
		who.say("[cross_removed]")
		return true
	if is_lair(e):
		return _dig_away(who, e)
	if is_wreck(e):
		return false
	if is_big_trap(e) and e.sprung:
		if not e.held.is_empty():
			who.nag("take", "[a_beast_is_in_it]")
			return false
		if is_pit(e):
			# What is left of the cover is good for nothing.
			_clear_cover(e)
			who.say("[broken_cover_cleared]")
			return true
	if is_fire(e) and not is_hearth(e):
		who.nag("take", Lang.line("[cant_be_carried_put_it]", [Items.title(e.item)]))
		return false
	if is_fire(e) and e.lit:
		who.nag("take", Lang.line("[is_burning_put_it_out]", [Items.title(e.item)]))
		return false
	# A thing of snow is taken up only whole (the user's pick, 2026-11-23).
	if melt_stage(e) > 0:
		who.nag("take", Lang.line("[1_is_melting_it_cant_be_taken]", [Items.title(e.item)]))
		return false
	var inv = who.inventory
	# What cooks at a fireplace is not carried off in it: it lies beside, as at a campfire destroyed (decision 279).
	var cooks: bool = e.items != null and Items.quick(e.item)
	var full: bool = e.items != null and not cooks and not e.items.is_empty()
	# A sign keeps its words in the bag (Inventory.text_of): set down again, it says them. A trophy board gives
	# its fish back apart (below). A rug hung on a wall is a rug again (taken_down_as), its pattern kept.
	var trophy := trophy_of(e)
	var back := taken_down_as(e.item)
	var text: String = "" if is_trophy_board(e) or Ivy.is_ivy(e) else Marks.join(back, "" if Vines.is_trellis(e) or Hedges.is_hedge(e) else e.get("text", ""), e.get("mark", ""))
	var quality: int = e.get("quality", Inventory.NORMAL)
	if (inv.add(back, 1, 0, e.items.to_dict(), quality, text) if full else who.give(back, 1, 0, quality, text)) < 1:
		who.nag("full", "[the_bag_is_full]")
		return false
	if full:
		who.say(Lang.line("[1_with_things]", [Items.title(e.item)]))
	if cooks:
		lay_beside(e, e.items.take_all())
	if Vines.cutting_on(e) != "":
		# The vine is dug up: a cutting of it is left (Vines).
		Inventory.give_or_lay(who, Vines.cutting_on(e), 1)
	if e.get("wreath", "") != "":
		Inventory.give_or_lay(who, e.wreath, 1)
	if e.has("shutters"):
		Inventory.give_or_lay(who, e.shutters.id, 1, 0, Inventory.NORMAL, e.shutters.dye)
	if not trophy.is_empty():
		Inventory.give_or_lay(who, trophy.fish, 1, 0, Inventory.NORMAL, trophy_line(trophy))
	var on: Array = e.get("top", []) + e.get("stuck", [])
	for i in on.size():
		if on[i] != "":
			# (An insect pinned has its size and its finder with it, a thing on a table the day of its plate.)
			var one := Specimens.parted(on[i])
			Inventory.give_or_lay(who, taken_as(one[0]), 1, 0, Inventory.NORMAL, one[1] if one[1] != "" else top_text(e, i))
	# What has run into a cup goes along (take_sap).
	if sap_in(e) > 0 and sap_beside(e.cell, e.turn) != "":
		Inventory.give_or_lay(who, sap_beside(e.cell, e.turn), sap_in(e))
	# The books on a bookcase go into the bag with their words (Placed.shelve).
	var book := Books.written_item()
	for t: String in e.get("books", []):
		if book != "":
			Inventory.give_or_lay(who, book, 1, 0, Inventory.NORMAL, t)
	# So do the notes on a board (Placed.pin_note).
	var note := Notes.written_item()
	for t: String in e.get("notes", []):
		if t != "" and note != "":
			Inventory.give_or_lay(who, note, 1, 0, Inventory.NORMAL, t)
	# A door or a window taken out of a wall leaves ghost blocks of the wall's in its hole
	# (the user's pick, 2026-11-26, 6А): built by the action button, the wall is whole again.
	var hole := cut_of(e) if is_opening(e.item) else {}
	_remove(e)
	_note_lifted(e.cell)
	_leave_ghosts(hole)
	if Ivy.is_ivy(e) and ivy != null:
		ivy.note_cleared(e.cell)
	return true


## `who` digs away the home of a beast (is_lair) that nobody lives in, with a shovel in the hand.
func _dig_away(who, e: Dictionary) -> bool:
	if float(Items.get_item(e.item).get("web", {}).get("share", 0.0)) > 0.0:
		return _clear_web(who, e)
	if float(e.get("empty", 0.0)) <= 0.0:
		who.nag("take", "[somebody_lives_here]")
		return false
	if Tools.of(str(who.held())).tool != "shovel":
		who.nag("take", "[dug_away_with_a_shovel]")
		return false
	_remove(e)
	who.say("[home_dug_away]")
	return true


## `who` cuts web `e` with a knife into threads for the bag, or burns it with a fire in the hands.
func _clear_web(who, e: Dictionary) -> bool:
	var it := Items.get_item(e.item)
	var lit: bool = who.has_method("lights_held") and who.lights_held().any(func(id: String) -> bool: return Items.get_item(id).get("scares", 0.0) > 0.0)
	var cuts: bool = Tools.of(str(who.held())).tool == "knife"
	if not lit and not cuts:
		who.nag("take", "[web_needs_a_knife_or_fire]")
		return false
	_remove(e)
	if not cuts:
		who.say("[web_burnt]")
		return true
	if Items.has(it.web.gives):
		Inventory.give_or_lay(who, it.web.gives, int(it.web.count))
	who.say("[web_cut]")
	return true


## `who` moves thing `e` to `corner` (see move_spot) turned `turn` (the same cell and a
## quarter more: turned where it stands), within their reach of placing and where the land
## lets them build at both ends; what it holds, burns or says goes with it, and every copy
## hears of it as of a thing taken and placed (removed, added). An opening is only turned
## the other way round where it stands here (its own cell, its turn + 2); it goes along
## its wall by move_opening. True if it moved.
func move(who, e: Dictionary, corner: Vector3i, turn: int) -> bool:
	if is_light(e):
		return _move_light(who, e, corner, posmod(turn, 4))
	if is_opening(e.item):
		turn = posmod(turn, 4)
		return corner == e.cell and turn == (int(e.get("turn", 0)) + 2) % 4 and _move_opening(who, e, corner, turn, -1)
	if not movable(e) or not lets(who, e, "build"):
		return false
	if e.has("zip"):
		who.nag("put", "[take_the_rope_off_first]")
		return false
	turn = posmod(turn, 4)
	var spot: Variant = move_spot(who, e, corner, turn)
	if spot == null:
		who.nag("put", Lang.line("[no_room_here]", [Items.title(e.item)]))
		return false
	var p: Vector3 = who.position / CELL
	var to := center({"item": e.item, "cell": spot, "turn": turn}) / CELL
	if Vector2(to.x - p.x, to.z - p.z).length() > Tools.PLACE_REACH or absf(to.y - 0.5 - p.y) > Tools.PLACE_REACH:
		who.nag("put", "[too_far]")
		return false
	if hangs_back(e.item):
		turn = wall_turn(e.item, spot, turn)
	if not _may_stand(who, e.item, spot, turn):
		return false
	if not who.act("place"):
		return false
	var items: Variant = e.items.to_dict() if e.items != null else null
	var more := {"items": items, "lit": e.lit, "fuel": e.get("fuel", -1.0), "by": e.get("by"), "turn": turn,
		"text": e.get("text", ""), "mark": e.get("mark", ""), "quality": e.get("quality", Inventory.NORMAL), "grave": e.get("grave", {}), "top": e.get("top", []), "top_lit": e.get("top_lit", 0),
		"top_since": e.get("top_since", []), "stuck": e.get("stuck", []), "books": e.get("books", []), "notes": e.get("notes", []), "parties": e.get("parties", []), "tunes": e.get("tunes", []), "guest": e.get("guest", 0), "water": e.get("water", 0.0), "sap": e.get("sap", 0.0), "honey": e.get("honey", 0.0), "bloom": e.get("bloom", 0.0),
		"set_day": e.get("set_day", -1)}
	for k: String in FIRE_TIMES + ["warm", "melt"]:
		if e.has(k):
			more[k] = e[k]
	_remove(e)
	_ready_ground(e.item, _shape_of(e.item, turn).offsets.map(func(o: Vector3i) -> Vector3i: return spot + o))
	put(e.item, spot, more)
	if plans != null:
		plans.drop_things_in(_opening_at(e.item, spot, turn))
	world.note_edit(spot.x, spot.z)
	return true


## The build mode (Protocol.PROP_MOVE with a face): `who` moves opening `e` (a door, a
## window, a hatch) along its wall to the wall's cell `aim` pressed, `face` the side of
## that face (-1 none), its old place walled up again (_move_opening). True if it moved.
func move_opening(who, e: Dictionary, aim: Vector3i, face := -1) -> bool:
	return is_opening(e.get("item", "")) and _move_opening(who, e, aim, -1, face)


## The blocks opening `e` took out of the wall it is set into, which fill its cells again
## when it leaves them (_move_opening, take_up): world cell -> material id. One set down
## before openings remembered them (a save without `cut`) took those of the wall round
## it: the material most of the blocks put beside and over its cells are of, in each of
## its cells; none in the open.
func cut_of(e: Dictionary) -> Dictionary:
	var out := {}
	if e.has("cut"):
		for o: Vector3i in e.cut:
			out[e.cell + o] = e.cut[o]
		return out
	var cells := opening_cells(e)
	var count := {}
	for c in cells:
		for d: Vector3i in AROUND:
			var n: Vector3i = c + d
			var m: int = world.get_cell(n.x, n.y, n.z)
			if cells.has(n) or m == Mat.AIR or m == Mat.WATER or world.is_natural(n.x, n.y, n.z):
				continue
			count[m] = count.get(m, 0) + 1
	var best := -1
	for m: int in count:
		if best < 0 or count[m] > count[best]:
			best = m
	if best >= 0:
		for c in cells:
			out[c] = Mat.IDS[best]
	return out


## `who` moves opening `e` (a door, a window, a hatch) to the wall's cell `aim` pressed
## (move; `face` the side of its face, -1 none): set into the wall there as a new one is
## (opening_spot), within their reach of placing. The blocks of its new cells are cut, and
## those it had cut (cut_of) fill its old cells again, the user's pick (2026-11-26, 5А):
## the blocks just cut pay for them first, then those in the bag; a cell none is left for,
## or one they stand in, becomes a ghost block of the blueprint (plans). What was cut and
## is not put back goes to the bag, or on the ground at their feet when it is full; ghost
## blocks in its new cells are taken off the blueprint. `aim`
## its own cell and `turn` the other way round (move; -1 for none): turned where it
## stands, its front to the other side. One swing; the land's rights at both ends. True
## if it moved.
func _move_opening(who, e: Dictionary, aim: Vector3i, turn: int, face: int) -> bool:
	if not lets(who, e, "build"):
		return false
	var was_turn := int(e.get("turn", 0))
	var spot: Variant = null
	if aim == e.cell and turn == (was_turn + 2) % 4:
		spot = flip_spot(e, turn)
	else:
		if not in_reach(who, aim):
			who.nag("put", "[too_far]")
			return false
		var found := opening_spot(who, e, aim, face)
		spot = found[0]
		turn = found[1]
	if spot == null:
		who.nag("put", Lang.line("[no_room_here]", [Items.title(e.item)]))
		return false
	if spot == e.cell and turn == was_turn:
		return false
	var old := opening_cells(e)
	var cells := _opening_at(e.item, spot, turn)
	for c in cells:
		if territory != null and not territory.may(who, c, "build"):
			return false
	if not who.act("place"):
		return false
	var was := cut_of(e)
	var cut := {}
	# The blocks just cut and not yet put back, by material id.
	var spare := {}
	for c in cells:
		if old.has(c):
			if was.has(c):
				cut[c - spot] = was[c]
			continue
		var m := _cut(c, false)
		if m != "":
			cut[c - spot] = m
			spare[m] = spare.get(m, 0) + 1
	_remove(e)
	var ghosts := {}
	for c in old:
		if cells.has(c) or not was.has(c) or world.get_cell(c.x, c.y, c.z) != Mat.AIR:
			continue
		var id: String = was[c]
		var m := Mat.index(id)
		if m < 0:
			continue
		var item: String = Mat.RECORDS[m].item
		if who.overlaps_cell(c):
			ghosts[c] = id
		elif spare.get(id, 0) > 0:
			spare[id] -= 1
			_mend(c, m)
		elif item != "" and who.inventory.remove(item, 1, null, Inventory.PLAIN) == 1:
			_mend(c, m)
		else:
			ghosts[c] = id
	put(e.item, spot, {"by": e.get("by"), "turn": turn, "wreath": e.get("wreath", ""), "shutters": e.get("shutters"), "cut": cut, "set_day": e.get("set_day", -1)})
	if plans != null:
		plans.drop_ghosts(cells)
		plans.drop_things_in(cells)
	world.note_edit(spot.x, spot.z)
	for id: String in spare:
		var item: String = Mat.RECORDS[Mat.index(id)].item
		var n: int = spare[id]
		if n > 0 and item != "":
			n -= who.give(item, n)
			if n > 0:
				world.heap_drop(item, who.position, n)
				drops_changed.emit(WorldData.chunk_key(floori(who.position.x / CELL), floori(who.position.z / CELL)))
	_leave_ghosts(ghosts)
	return true


## Puts material `m` back into cell `c` as a block a player built, a cube (an opening's
## old place filled, _move_opening).
func _mend(c: Vector3i, m: int) -> void:
	world.set_cell(c.x, c.y, c.z, m)
	world.set_form(c.x, c.y, c.z, 0)
	world.note_edit(c.x, c.z)
	cell_changed.emit(c)


## Leaves ghost blocks of the blueprint (plans) in the cells of `hole` (cell -> material
## id) that stand empty, of each material a block in a bag builds (_placer).
func _leave_ghosts(hole: Dictionary) -> void:
	if plans == null or hole.is_empty():
		return
	var ghosts := {}
	for c: Vector3i in hole:
		var item := _placer(hole[c])
		if item != "" and world.get_cell(c.x, c.y, c.z) == Mat.AIR:
			ghosts[c] = item
	plans.put_ghosts(ghosts)


## Stacks `stacks` (slot arrays) lie on the ground beside thing `e`.
func lay_beside(e: Dictionary, stacks: Array) -> void:
	for s: Array in stacks:
		var spot := stand_by(e)
		world.add_drop(s[0], spot, Dice.angle(), Inventory.drop_data(s))
		drops_changed.emit(WorldData.chunk_key(floori(spot.x / CELL), floori(spot.z / CELL)))


## What is left of the cover `e` of a pit goes, the bait in it lies on the pit's edge.
func _clear_cover(e: Dictionary) -> void:
	lay_beside({"item": e.item, "cell": e.cell + Vector3i.UP}, e.items.take_all())
	_remove(e)


## Destroys campfire `e` that has been put out: nothing is left of it (a fireplace is
## taken up instead, see take_up) but what lay in its slots, on the ground beside it.
func destroy(e: Dictionary) -> bool:
	if not is_fire(e) or e.lit or is_hearth(e):
		return false
	if e.items != null:
		lay_beside(e, e.items.take_all())
	_remove(e)
	return true


## `who` moves light `e` to `cell` (see light_move_spot), within their reach of placing and
## where the land lets them build at both ends; what it has burned goes with it, and every
## copy hears of it as of a light taken and set down (removed, added); the same cell with
## another `turn` turns it. True if it moved.
func _move_light(who, e: Dictionary, cell: Vector3i, turn: int) -> bool:
	if not lets(who, e, "build"):
		return false
	var spot: Variant = light_move_spot(who, e, cell)
	if spot == null:
		who.nag("put", "[nowhere_to_place_it_needs]")
		return false
	var p: Vector3 = who.position / CELL
	var to := center({"item": e.item, "cell": spot, "light": true}) / CELL
	if Vector2(to.x - p.x, to.z - p.z).length() > Tools.PLACE_REACH or absf(to.y - 0.5 - p.y) > Tools.PLACE_REACH:
		who.nag("put", "[too_far]")
		return false
	if territory != null and not territory.may(who, spot, "build"):
		return false
	if spot == e.cell and turn == int(e.get("turn", 0)):
		return true
	if not who.act("place"):
		return false
	var hang := moved_hang(e, spot)
	_remove(e)
	put_light(e.item, spot, float(e.burnt), turn, hang)
	world.note_edit(spot.x, spot.z)
	return true


## `who` sets light `id` from the bag down in front (see light_spot), at or below level
## `top`: the one burning in a hand first, with what it has burned (Character.burning).
## True if it was set down.
func put_light_from_bag(who, id: String, top: int) -> bool:
	if not is_light_item(id) or who.inventory.count(id) < 1:
		return false
	if hangs_only(id):
		who.nag("put", "[hang_it_on_a_wall_or]")
		return false
	var spot: Variant = light_spot(who, top, Items.get_item(id).get("floats", false))
	if spot == null:
		who.nag("put", "[needs_open_water_in_front]" if Items.get_item(id).get("floats", false) else "[nowhere_to_place_it_needs]")
		return false
	return _by_hand(who, spot, _light_down(who, id, spot))


## `who` sets light `id` from the bag down at cell `aim` in the build mode (carried there as a
## thing is, from its «Свет» tab): the cell or the one below or above it that fits
## (light_put_spot), at or below level `top`, within reach, turned `turn` quarters. True if it
## was set down.
func put_light_at(who, id: String, aim: Vector3i, top: int, turn := 0, hang := HANG_NONE) -> bool:
	if not is_light_item(id) or who.inventory.count(id) < 1:
		return false
	if not in_reach(who, aim):
		who.nag("put", "[too_far]")
		return false
	var spot: Variant = light_put_spot(who, id, aim, top, hang)
	if spot == null:
		who.nag("put", Lang.line("[no_room_here]", [Items.title(id)]))
		return false
	return _by_hand(who, spot, _light_down(who, id, spot, turn, hang))


## Light `id` of the bag of `who` set down at `spot` (put_light_from_bag, put_light_at) if the
## land and the hands' strength let them: the one burning in a hand first, with what it has
## burned. True if it was set down.
func _light_down(who, id: String, spot: Vector3i, turn := 0, hang := HANG_NONE) -> bool:
	if territory != null and not territory.may(who, spot, "build"):
		return false
	if not who.act("place"):
		return false
	var burnt := 0.0
	if "burning" in who:
		var lit: Array = who.burning.get(id, [])
		if not lit.is_empty():
			burnt = float(lit.pop_front())
	if who.inventory.remove(id, 1) < 1:
		return false
	put_light(id, spot, burnt, turn, hang)
	world.note_edit(spot.x, spot.z)
	return true


## `who` takes light `e` back into the bag; what it has burned goes with it (it burns
## after the ones already lit, see Character.burning). True if it was taken.
func take_light(who, e: Dictionary) -> bool:
	if who.give(e.item, 1) < 1:
		who.nag("full", "[the_bag_is_full]")
		return false
	if "burning" in who and float(e.burnt) > 0.0:
		var lit: Array = who.burning.get(e.item, [])
		lit.append(float(e.burnt))
		who.burning[e.item] = lit
		who.state_changed.emit()
	_remove(e)
	_note_lifted(e.cell)
	return true
