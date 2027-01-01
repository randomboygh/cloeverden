extends "res://src/shared/game/placed/placed_fires.gd"
## Things standing on cells that are not cells (an item's `prop`): chests
## with what they hold, workbenches, kilns and campfires, placed from the bag, and the
## camp a new world starts with next to the spawn (Starts: a campfire, a chest). What a
## thing does goes by its item's flags, not its class: `storage` (it holds things, a
## chest), `fire` (a campfire), `serves` (the stations it stands in for), `place_tool` (the
## tool it is set down with). They are solid (WorldData.blockers): bodies go round them
## or jump on them, and a burning fire burns a body that touches it (see burns). A thing
## that stores is taken up with what it holds; a fire cannot be carried, but it can be put
## out, lit again for a branch, and destroyed, what cooked at it left beside. A fire burns on fuel (its
## item's `fire.most`, see step): fed with branches, logs and the like, it goes out once
## they have burned, or in a downpour under the open sky; put out, it keeps what it has
## left. The rules take the one acting as `who` (see WorldActions) and tell what changed through signals: the
## client draws the things (Props) and rebuilds the chunks.
##
## A thing takes the square of cells its model's slices cover (`sizes`: two by two for a
## slice of 16 voxels, one cell for 8) and is turned to face the one who set it down
## (`turn`, quarters clockwise seen from above: 0 its front to the south, 1 west, 2
## north, 3 east); only the cells its voxels fill are solid and taken. A thing whose item
## has `steps` (stairs) is solid by the steps of its model, a quarter of a cell each, so
## a body walks up them.
##
## A fence (an item with `fence`, stage 1 building) stands in the middle of its cell and
## joins the fences, wickets and gates beside it on its level with rails (`join`, see
## joins), solid up to FENCE_TOP, over any jump; a wicket or a gate is a door with
## `fence`, its leaf in the middle of its cells and as high. A hatch (`hatch` with `door`)
## lies in a floor, solid shut, its lid swung up open. A ladder (`ladder`) is not solid:
## its cells are WorldData.ladders, where a body climbs (Body).
##
## A door, a window or a hatch (is_opening) set into the blocks of a building cuts its
## opening out of them (put_at) and remembers what it cut (`cut`, cut_of). In the build
## mode it is moved along the wall (move: its new cells cut, its old ones filled again
## with the blocks it took out, the user's pick, 2026-11-26) or taken back into the bag,
## which leaves ghost blocks of the blueprint in its hole (take_up).
##
## A sign (an item with `sign_lines`, decision 183) holds text (`text`, lines joined by
## "\n") whoever may build there writes (write) and those near read over it (SignLabels);
## one hung on a wall (`wall`, ON_WALL) rests by a solid cell beside it, its back to that
## cell; one on a post is turned a quarter at a time (turn_sign).
##
## A cross (an item with `grave`, core) is set down by the world, not from a bag, where a
## death's sack was once its days are up (put_grave): it holds who died there (`grave`,
## Character.grave_of), shown over it like a sign's text to those near (SignLabels); it is
## not written on, and taken up in the build mode it is gone, nothing goes into the bag.
##
## Lights (an item with `light` and no `prop`: a torch, a candle, a lantern) are set down
## on one cell of their own (`lights`, see put_light_from_bag): not solid, they burn out
## their Items.burns seconds where they stand (step) and are gone, as in a hand (also when
## their cell is filled or the ground under it dug); taken
## back, what has burned goes with them. They come and go by the same signals as the
## things, their records marked `light`.
##
## The file is a chain of parts, each calling only itself and those before it: placed_kinds.gd
## (kinds, shapes) ← placed_store.gd (the things, their index, saving) ← placed_spots.gd (where a
## thing fits) ← placed_build.gd (setting down, taking up, moving, openings) ← placed_fires.gd
## (fires, rain, melting, step) ← placed.gd (doors, signs, crosses, beds, seats).

## How near a seat a body still gets its rest (Placed.seat_near), in cells.
const SEAT_REACH := 0.6
## How far (cells) from a sack gone a cross is set down when its own cell is taken.
const GRAVE_REACH := 3


## `who` opens door `e` (or a window's shutters, tap_shutters) or shuts it, where the land lets them open doors (Territory); a
## door is not shut on a body in its way. True if it swung.
func swing(who, e: Dictionary) -> bool:
	if is_window(e):
		return tap_shutters(who, e)
	if is_door(e) and e.get("wreath", "") == "" and who != null and Items.get_item(who.held()).get("wreath", false):
		return hang_wreath(who, e)
	if not is_door(e) or not lets(who, e, "doors"):
		return false
	var closing: bool = e.open
	_unblock(e)
	e.open = not e.open
	if closing:
		for c: Vector3i in cells_of(e):
			if who.overlaps_cell(c) or who.overlaps_cell(c + Vector3i(0, 1, 0)):
				e.open = true
				break
	_block(e)
	if e.open == closing:
		return false
	opened.emit(e)
	world.note_edit(e.cell.x, e.cell.z)
	return true


## Door `e` standing open swings to by itself (Gates).
func shut(e: Dictionary) -> void:
	_unblock(e)
	e.open = false
	_block(e)
	opened.emit(e)
	world.note_edit(e.cell.x, e.cell.z)


## Whether `who` may open thing `e` that stores: one whose item anyone may open (its
## `open_to_all`: a box «для путников», backlog 2о item 1) or one where the land gives
## them its chests (Territory "chests"); false with a word to them.
func may_open(who, e: Dictionary) -> bool:
	return Items.get_item(e.item).open_to_all or lets(who, e, "chests")


## Seconds a bell sounds after a stroke: a touch while it still does is not a new one (ring).
const BELL_GAP := 2.0


## `who` rings bell `e` (is_bell), or the thing `top` that rings on table `e` (tap_top), at `now` (seconds), where the land
## lets them open doors (Territory "doors"); not again while it still sounds from the last stroke (BELL_GAP, the
## time kept on the thing, not saved). True if it rang (`rang`).
func ring(who, e: Dictionary, now: float, top := "") -> bool:
	if top == "" and not is_bell(e) or who == null or not lets(who, e, "doors"):
		return false
	if now - float(e.get("rung", -BELL_GAP)) < BELL_GAP:
		return false
	e.rung = now
	var id: Variant = who.get("id")
	rang.emit(e, id if id is int else 0, top if top != "" else str(e.item))
	return true


## The farthest (cells) the point a step of a body stopped short at (Body.bumped) is from
## the body's feet for a door there to open as it walks into it (walk_open): a client
## sends that point and is not believed further.
const WALK_OPEN_REACH := 1.5


## `who` walks into a shut door set in a wall (is_wall_door) and it opens by itself (user
## 2026-11-27), where the land lets them open doors (Territory "doors"); a tap shuts it
## again (swing) and it stays shut until walked into again. `who.body.bumped` is where
## their last step stopped short (world units). True if a door opened.
func walk_open(who) -> bool:
	if who == null or who.body == null or world == null or who.is_dead() or who.riding != "":
		return false
	var hit: Vector3 = who.body.bumped
	if not hit.is_finite() or hit.distance_to(who.position) > WALK_OPEN_REACH * CELL:
		return false
	var p := hit / CELL
	for y in range(floori(p.y + 0.001), floori(p.y + Body.HEIGHT) + 1):
		for x in range(floori(p.x - Body.HALF_WIDTH), floori(p.x + Body.HALF_WIDTH) + 1):
			for z in range(floori(p.z - Body.HALF_DEPTH), floori(p.z + Body.HALF_DEPTH) + 1):
				var c := Vector3i(x, y, z)
				if not world.blockers.has(c):
					continue
				var e := _shut_door_on(c)
				if e.is_empty():
					continue
				if not lets(who, e, "doors"):
					return false
				_unblock(e)
				e.open = true
				_block(e)
				opened.emit(e)
				world.note_edit(e.cell.x, e.cell.z)
				return true
	return false


## The shut door in a wall (is_wall_door) whose cells hold cell `c`, {} for none.
func _shut_door_on(c: Vector3i) -> Dictionary:
	for e: Dictionary in near(Vector2i(c.x, c.z), Vector2i(c.x, c.z)):
		if e.cell.y == c.y and not e.get("open", true) and is_door(e) and is_wall_door(Items.get_item(e.item)) \
				and cells_of(e).has(c):
			return e
	return {}


## `who` hangs the wreath in the hand in use (an item with `wreath`) on door `e`, where the
## land lets them build: a door holds one, drawn on its front and swinging with it (Props),
## given back with the door when it is taken up. True if it was hung.
func hang_wreath(who, e: Dictionary) -> bool:
	if not is_door(e) or e.get("wreath", "") != "" or not lets(who, e, "build"):
		return false
	var held: String = who.held()
	if held == "" or not Items.get_item(held).get("wreath", false) or who.inventory.remove(held, 1) < 1:
		return false
	e.wreath = held
	_renew(e)
	return true


## How far (cells) before a window the sky is looked for to tell which side of it is outside (_out_side): past the eaves.
const OUT_LOOK := 3


## `who` taps window `e`: the shutters in the hand in use (an item with `shutters`) are hung on it, where the land lets
## them build; those it has are shut or opened, where it lets them open doors. A window bears one pair, of any size, on
## the wall outside; it goes with the window as it moves and comes back with it taken up. True if anything was done.
func tap_shutters(who, e: Dictionary) -> bool:
	if not is_window(e) or who == null:
		return false
	if e.has("shutters"):
		if not lets(who, e, "doors"):
			return false
		e.shutters = e.shutters.merged({"shut": not e.shutters.shut}, true)
		opened.emit(e)
		world.note_edit(e.cell.x, e.cell.z)
		return true
	var held: String = who.held()
	if held == "" or not Items.get_item(held).get("shutters", false) or not lets(who, e, "build"):
		return false
	var took: Array = []
	if who.inventory.remove(held, 1, took) < 1:
		return false
	var dye: String = Marks.own(str(took[0][4])) if not took.is_empty() and took[0].size() > 4 else ""
	_renew(e, {"shutters": {"id": Items.get_item(held).id, "dye": dye, "back": _out_side(who, e), "shut": false}})
	return true


## Whether the outside of window `e` is the north side of its unturned model (`back`): the side with more open sky within
## OUT_LOOK cells of it; with as much on both, the one `who` stands on.
func _out_side(who, e: Dictionary) -> bool:
	var side := size_of(e.item) * 8
	var sky := [0, 0]
	for i in 2:
		for k in range(1, OUT_LOOK + 1):
			var at: Vector3i = turn_voxels([Vector3i(4, 0, 4 + 8 * k * (1 if i == 0 else -1))], side, e.get("turn", 0))[0]
			var x: int = e.cell.x + floori(at.x / 8.0)
			var z: int = e.cell.z + floori(at.z / 8.0)
			if world.roof_level(x, z) <= e.cell.y:
				sky[i] += 1
	if sky[0] != sky[1]:
		return sky[1] > sky[0]
	var mid: Vector3i = turn_voxels([Vector3i(4, 0, 4)], side, e.get("turn", 0))[0]
	var south: Vector3i = turn_voxels([Vector3i(4, 0, 12)], side, e.get("turn", 0))[0] - mid
	var to: Vector3 = who.position / CELL - Vector3(e.cell) - Vector3(mid) / 8.0
	return to.x * south.x + to.z * south.z < 0.0


## Things on a table (2026-11-29, the manor's additions): a table (an item with `tabletop`) bears one thing (an
## item with `on_table`) on each of its cells, kept in its record as `top` (an item id or "" a slot, slots by
## the cells of its unturned model: west to east, then north to south) and `top_lit` (a bit a slot, a thing
## with `top_light` lit). Props draws them on its top and lights the lit ones. A shelf (an item with `shelves`
## too, the carved figurines' shelf) bears one more on each cell at each of those levels: its slots go level by
## level, the cells of the lowest first.

## True for a table that bears things on its top (an item with `tabletop`).
static func is_tabletop(e: Dictionary) -> bool:
	return not is_light(e) and Items.get_item(e.get("item", "")).get("tabletop", 0) > 0


## How many things table `e` bears: one on each of its cells at each of its levels.
static func top_slots(e: Dictionary) -> int:
	var n := size_of(e.item)
	return n * n * top_levels(e.item).size() if is_tabletop(e) else 0


## The middle of slot `slot` of table `e` as a voxel of its turned square (8 a cell, see turn_voxels), y 0.
static func _top_voxel(e: Dictionary, slot: int) -> Vector3i:
	var n := size_of(e.item)
	var s := slot % (n * n)
	var p := Vector3i((s % n) * 8 + 4, 0, (s / n) * 8 + 4)
	return turn_voxels([p], n * 8, int(e.get("turn", 0)))[0]


## The lowest slot of table `e` on its cell `c` (any level), -1 for a cell not its own; the slots over it on the
## shelves follow it every `n * n`.
static func top_slot_at(e: Dictionary, c: Vector3i) -> int:
	var n := size_of(e.item)
	for slot in mini(top_slots(e), n * n):
		var q := _top_voxel(e, slot)
		if e.cell.x + q.x / 8 == c.x and e.cell.z + q.z / 8 == c.z:
			return slot
	return -1


## The slot a tap on cell `c` of table `e` reaches: `putting` (a thing for a table in the hand), the lowest empty
## one there; else the highest one with a thing on it; -1 for none.
static func top_slot_for(e: Dictionary, c: Vector3i, putting: bool) -> int:
	var first := top_slot_at(e, c)
	if first < 0:
		return -1
	var n := size_of(e.item)
	var levels := top_levels(e.item).size()
	if putting:
		for i in levels:
			if top_thing(e, first + i * n * n) == "":
				return first + i * n * n
		return -1
	for i in range(levels - 1, -1, -1):
		if top_thing(e, first + i * n * n) != "":
			return first + i * n * n
	return -1


## Where a thing on slot `slot` of table `e` stands, in world units: the middle of its cell on its level.
static func top_point(e: Dictionary, slot: int) -> Vector3:
	var q := _top_voxel(e, slot)
	var n := size_of(e.item)
	var levels := top_levels(e.item)
	var top: int = levels[mini(slot / (n * n), levels.size() - 1)] if not levels.is_empty() else 0
	return (Vector3(e.cell) + Vector3(q.x / 8 + 0.5, top / 8.0, q.z / 8 + 0.5)) * CELL


## The thing on slot `slot` of table `e`, "" for none.
static func top_thing(e: Dictionary, slot: int) -> String:
	var top: Array = e.get("top", [])
	return Specimens.parted(str(top[slot]))[0] if slot >= 0 and slot < top.size() else ""


## Whether the thing on slot `slot` of table `e` is lit.
static func top_lit(e: Dictionary, slot: int) -> bool:
	return slot >= 0 and int(e.get("top_lit", 0)) & (1 << slot) != 0


## Cases for insects (backlog 2г item 12): a thing hung on a wall whose item has `pins` holds that many insects
## (items with `insect`) pinned, kept in its record as `top` like a table's things (InsectCase draws them), a fine one
## (Specimens) with its size and its finder.

## True for a case for insects (an item with `pins`); the trophies of beasts go into it too (Specimens.pinned).
static func is_case(e: Dictionary) -> bool:
	return not is_light(e) and int(Items.get_item(e.get("item", "")).get("pins", 0)) > 0


## What a tap holding `held` does on case `e`: "pin" (the insect in the hand into its first empty place), "look" (at the
## card of the one tapped: no insect in the hand, or no place for it) or "" (nothing: none pinned).
static func pin_action(e: Dictionary, held: String) -> String:
	var top: Array = e.get("top", [])
	var most := int(Items.get_item(e.item).get("pins", 0))
	var used := 0
	for id in top:
		if str(id) != "":
			used += 1
	if held != "" and Specimens.pinned(held) and used < most:
		return "pin"
	return "look" if used > 0 else ""


## `who` pins the insect in the hand in use, the finest of its kind in the bag, in the first empty place of case `e`, where
## the land lets them build (pin_action). The case is set down anew with it, so every copy hears of it (removed, added).
## True if anything changed.
func tap_pin(who, e: Dictionary) -> bool:
	if not is_case(e) or not lets(who, e, "build"):
		return false
	var held: String = who.held() if who != null else ""
	if pin_action(e, held) != "pin":
		return false
	var one = who.inventory.use_slot(Specimens.finest(who.inventory.slots, Items.get_item(held).id), 1)
	if one == null:
		return false
	var top: Array = e.top.duplicate()
	top[top.find("")] = Specimens.joined(one[0], Inventory.text_of(one))
	_renew(e, {"top": top})
	return true


## `who` lets the live fish of the hand in use into aquarium `e` (is_tank), where the land lets them build: a fish caught a
## little while ago (Fishing.live_slot, as into a pond), no trophy, one the aquarium is large enough for; sea and river fish
## live there together, need no care and never die. The aquarium is set down anew with it, so every copy hears of it. True
## if it went in.
func tap_tank(who, e: Dictionary) -> bool:
	if not is_tank(e) or not lets(who, e, "build"):
		return false
	var held: String = who.held()
	if not is_tank_fish(held):
		return false
	held = Items.get_item(held).id
	var at: int = e.top.find("")
	if at < 0:
		who.nag("tank", "[the_aquarium_is_full]")
		return false
	if not goes_in_tank(e.item, held):
		who.nag("tank", "[the_fish_is_too_big_for_it]")
		return false
	var slot := Fishing.live_slot(who.inventory, held)
	if slot < 0:
		var trophy: bool = who.inventory.slots.any(func(s: Variant) -> bool: return s != null and s[0] == held and Inventory.is_trophy(s))
		who.nag("tank", "[a_trophy_is_not_let_in]" if trophy else "[the_fish_is_no_longer_alive]")
		return false
	who.inventory.use_slot(slot, 1)
	var top: Array = e.top.duplicate()
	top[at] = held
	_renew(e, {"top": top})
	return true


## What a thing on a wall or on the ground shows of the collections at its place `slot`: [its item, its text (Specimens)] of
## the insect pinned there in case `e`, of the fish in aquarium `e`, of the trophy on board `e` (place 0), of `e` itself
## set down (a fossil, place 0); [] for nothing.
static func find_in(e: Dictionary, slot: int) -> Array:
	if is_trophy_board(e):
		var on := trophy_of(e)
		return [on.fish, trophy_line(on)] if slot == 0 and not on.is_empty() else []
	if is_case(e) or is_tank(e):
		var top: Array = e.get("top", [])
		return Specimens.parted(top[slot]) if slot >= 0 and slot < top.size() and top[slot] != "" else []
	return [e.item, e.get("text", "")] if slot == 0 and not is_light(e) and not Specimens.sizes(e.item).is_empty() else []


## `who` takes what is in place `slot` of case `e`, or on trophy board `e` (place 0), back into the bag with its size and its
## finder, or the fish in place `slot` of aquarium `e`, alive as if just caught, where the land lets them build. The thing is
## set down anew without it. True if it went.
func take_off(who, e: Dictionary, slot: int) -> bool:
	var one := find_in(e, slot) if is_case(e) or is_trophy_board(e) or is_tank(e) else []
	if one.is_empty() or not lets(who, e, "build"):
		return false
	if who.give(one[0], 1, 0, Inventory.NORMAL, one[1]) < 1:
		who.nag("full", "[the_bag_is_full]")
		return false
	if is_trophy_board(e):
		_renew(e, {"text": ""})
	else:
		var top: Array = e.top.duplicate()
		top[slot] = ""
		_renew(e, {"top": top})
	return true


## `who` taps trophy board `e` (backlog 2г item 16), where the land lets them build (trophy_action): the heaviest
## trophy of the fish in the hand in use is hung on it, the one there going back into the bag. The board is set down
## anew with it, so every copy hears of it. True if anything changed.
func tap_trophy(who, e: Dictionary) -> bool:
	if not is_trophy_board(e) or not lets(who, e, "build"):
		return false
	var held: String = who.held()
	var on := trophy_of(e)
	var text := ""
	match trophy_action(e, held, who.inventory):
		"hang":
			var i := best_trophy(who.inventory, held)
			if not on.is_empty() and who.give(on.fish, 1, 0, Inventory.NORMAL, trophy_line(on)) < 1:
				who.nag("full", "[the_bag_is_full]")
				return false
			var s: Array = who.inventory.take_slot(i, 1)
			var own := Inventory.text_of(s)
			text = Specimens.joined(s[0], own if own != "" else "0|")
		"lighter":
			who.nag("trophy", "[trophy_on_board_is_larger]" if Specimens.of_beast(held) else "[trophy_on_board_is_heavier]")
			return false
		_:
			return false
	_renew(e, {"text": text})
	return true


## `who` changes their hair and face at mirror `e` (the "Mirrors" bundle; anyone near may, the land's rights
## aside): look `wanted` gives only the fields a mirror changes (Looks.at_mirror; the body, the skin, the eyes
## stay). A new hair colour takes one dye of that colour from the bag (Looks.hair_dye), any dye when that dye is
## not in the game; without one nothing changes. True if the look changed; the character tells of it
## (state_changed), so the client and the others see it.
func at_mirror(who, e: Dictionary, wanted: Variant) -> bool:
	if not is_mirror(e) or not wanted is Dictionary:
		return false
	var now: Dictionary = Looks.clean(who.looks)
	var look := Looks.at_mirror(now, wanted)
	if look == now:
		return false
	if look.hair_colour != now.hair_colour:
		var dye := Looks.hair_dye(look.hair_colour)
		if not Items.has(dye):
			dye = ""
			for s: Variant in who.inventory.slots:
				if s != null and Items.is_dye(s[0]):
					dye = s[0]
					break
		if dye == "" or who.inventory.remove(dye, 1) < 1:
			who.nag("dye", "[mirror_needs_dye]")
			return false
	who.looks = look
	who.state_changed.emit()
	return true


## `who` taps cell `c` of table `e`, where the land lets them build: with a thing for a table in the hand in
## use and a slot there empty (the lowest, Placed.top_slot_for), it is set there; else the highest thing there:
## one that rings (`bell.reach`) does, whoever taps it (ring, at `now` seconds), one with `top_light` is lit or put out,
## another goes back into the bag. The table is set down anew with it, so every copy hears of it (removed, added). True if
## anything changed.
func tap_top(who, e: Dictionary, c: Vector3i, now := 0.0) -> bool:
	if top_slot_at(e, c) < 0:
		return false
	var held: String = who.held() if who != null else ""
	var putting: bool = held != "" and Items.get_item(held).get("on_table", false)
	var slot := top_slot_for(e, c, true) if putting else -1
	var there := top_thing(e, top_slot_for(e, c, false)) if slot < 0 else ""
	if there != "" and Items.get_item(there).get("bell", {}).get("reach", 0.0) > 0.0:
		return ring(who, e, now, there)
	if not lets(who, e, "build"):
		return false
	var top: Array = e.get("top", []).duplicate()
	var since: Array = e.get("top_since", []).duplicate()
	since.resize(top.size())
	var parties: Array = e.get("parties", []).duplicate()
	var tunes: Array = range(top.size()).map(func(i: int) -> Dictionary: return tune_at(e, i))
	var lit := int(e.get("top_lit", 0))
	if slot >= 0:
		var took := []
		if who.inventory.remove(held, 1, took) < 1:
			return false
		top[slot] = Items.get_item(held).id
		var words: String = took[0][4] if took[0].size() > 4 else ""
		since[slot] = plate_day(held, words)
		tunes[slot] = {"t": words}
		lit &= ~(1 << slot)
	else:
		slot = top_slot_for(e, c, false)
		if slot < 0:
			return false
		if slot < parties.size():
			if CardParty.busy(parties[slot]) if CardParty.is_cards(parties[slot]) else BoardParty.going(parties[slot]):
				who.nag("board", "[board_is_taken]")
				return false
			parties[slot] = {}
		if Items.get_item(there).get("top_light", 0.0) > 0.0:
			lit ^= 1 << slot
		else:
			if who.give(taken_as(there), 1, 0, Inventory.NORMAL, top_text(e, slot)) < 1:
				who.nag("full", "[the_bag_is_full]")
				return false
			top[slot] = ""
			tunes[slot] = {}
			lit &= ~(1 << slot)
	_renew(e, {"top": top, "top_lit": lit, "top_since": since, "parties": parties, "tunes": tunes})
	return true


## The party of the board game at place `slot` of `e` is now `p` ({} none): BoardGames changes it.
func set_party(e: Dictionary, slot: int, p: Dictionary) -> void:
	var parties: Array = e.parties.duplicate()
	parties[slot] = p
	_renew(e, {"parties": parties})


## The music box at place `slot` of `e` keeps `tune` now (MusicBoxes).
func set_tune(e: Dictionary, slot: int, tune: Dictionary) -> void:
	var tunes: Array = range(e.top.size()).map(func(i: int) -> Dictionary: return tune_at(e, i))
	tunes[slot] = tune
	_renew(e, {"tunes": tunes})


## Books on a bookcase (backlog 2г item 27, user's pick 1А): a bookcase (an item with `book_spots`) holds a
## written book (Books) on each of its spots, kept in its record as `books` (their texts, in the order set
## there), drawn as spines in their covers' colours (Props). Anyone near reads them (the client's copy of the
## record); whoever may build there sets them there and takes them back (user's pick 4А).
## A guest book (backlog 2о item 2): whoever may build there switches a book on it to be one (`guest`, a bit a
## place in `books`, off when set there); in a guest book anyone near writes a signed part of their own without
## taking it (Placed.sign_book), and whoever may build there takes others' parts away, its author's kept.

## `who` sets the written book in slot `i` of their bag on bookcase `e`, where the land lets them build, on its
## first free spot. The bookcase is set down anew with it, so every copy hears of it (removed, added). True if
## it stands there.
func shelve(who, e: Dictionary, i: int) -> bool:
	if not is_bookcase(e) or not lets(who, e, "build"):
		return false
	var inv = who.get("inventory")
	if inv == null or i < 0 or i >= inv.slots.size() or inv.slots[i] == null or not Books.is_book(inv.slots[i][0]):
		return false
	var books: Array = e.get("books", []).duplicate()
	if books.size() >= book_room(e.item):
		who.nag("book", "[bookcase_is_full]")
		return false
	var one = inv.take_slot(i, 1)
	if one == null:
		return false
	books.append(Inventory.text_of(one))
	_renew(e, {"books": books})
	return true


## `who` takes book `k` (its place in the bookcase's `books`) off bookcase `e` into their bag, where the land
## lets them build. True if it was taken.
func unshelve(who, e: Dictionary, k: int) -> bool:
	if not is_bookcase(e) or not lets(who, e, "build"):
		return false
	var books: Array = e.get("books", []).duplicate()
	if k < 0 or k >= books.size():
		return false
	var book := Books.written_item()
	if book == "" or who.give(book, 1, 0, Inventory.NORMAL, books[k]) < 1:
		who.nag("full", "[the_bag_is_full]")
		return false
	books.remove_at(k)
	var guest := int(e.get("guest", 0))
	e.guest = (guest & ((1 << k) - 1)) | ((guest >> (k + 1)) << k)
	_renew(e, {"books": books})
	return true


## `who`, near, copies book `k` of bookcase `e` onto a blank book of their bag, leaving it on the shelf: anyone
## near may, where they may not build too (Books.copy). True if the copy is made.
func copy_book(who, e: Dictionary, k: int) -> bool:
	var books: Array = e.get("books", [])
	if not is_bookcase(e) or k < 0 or k >= books.size():
		return false
	return Books.copy(who, books[k])


## Whether book `k` of bookcase `e` is a guest book (Placed.sign_book).
static func is_guest_book(e: Dictionary, k: int) -> bool:
	return k >= 0 and k < 30 and int(e.get("guest", 0)) & (1 << k) != 0


## `who` makes book `k` of bookcase `e` a guest book (`on`) or not, where the land lets them build. True if it
## is so.
func guest_book(who, e: Dictionary, k: int, on: bool) -> bool:
	if not is_bookcase(e) or not lets(who, e, "build"):
		return false
	if k < 0 or k >= e.get("books", []).size():
		return false
	if is_guest_book(e, k) == on:
		return true
	var guest := int(e.get("guest", 0)) ^ (1 << k)
	_renew(e, {"guest": guest})
	return true


## `who`, near, writes in guest book `k` of bookcase `e` without taking it: their own part `body` (Books.with_part:
## changed, added, or gone when empty); where the land lets them build, also the parts of the writers numbered
## in `drop` taken away, but never the author's. Its title, author and page stay. True if the book says it.
func sign_book(who, e: Dictionary, k: int, body: String, drop: Array = []) -> bool:
	if not is_bookcase(e) or not is_guest_book(e, k):
		return false
	var books: Array = e.get("books", []).duplicate()
	if k >= books.size():
		return false
	var old := Books.read(books[k])
	var may_drop := not drop.is_empty() and lets(who, e, "build")
	var parts: Variant = Books.with_part(who, old, body, drop.filter(func(by) -> bool: return by != old.by) if may_drop else [])
	if parts == null:
		return false
	var text := Books.make_parts(Books.written_item(), old.cover, old.by, old.author, old.title, parts, old.picture)
	if text == books[k]:
		return true
	books[k] = text
	_renew(e, {"books": books})
	return true


## A board for notes (backlog 2о item 9): an item with `note.spots` holds a written note (Notes) in each of its places,
## kept in its record as `notes` (their texts, "" an empty place, so the others stay where they hang), drawn as sheets
## (Props). Anyone near reads them and pins notes there: whoever may build there any written one while there is room, a
## passer-by only their own, the board's `note.each` at once (the user's pick 2026-12-27, 2Б). A note is taken off by its
## writer and by whoever may build there.

## `who`, near, pins the written note in slot `i` of their bag on board `e`, in its first empty place. The board is set
## down anew with it, so every copy hears of it (removed, added). True if it hangs there.
func pin_note(who, e: Dictionary, i: int) -> bool:
	if not is_note_board(e):
		return false
	var inv = who.get("inventory")
	if inv == null or i < 0 or i >= inv.slots.size() or inv.slots[i] == null or Notes.body_of(inv.slots[i]) == "":
		return false
	var notes: Array = e.get("notes", []).duplicate()
	var k := notes.find("")
	if k < 0:
		who.nag("note", "[note_board_is_full]")
		return false
	if not lets(who, e, "build", true):
		if not Notes.is_writer(who, Inventory.text_of(inv.slots[i])):
			who.nag("note", "[note_board_own_only]")
			return false
		if notes_left(e, Notes.read(Inventory.text_of(inv.slots[i])).by) <= 0:
			who.nag("note", "[note_board_no_more]")
			return false
	var one = inv.take_slot(i, 1)
	if one == null:
		return false
	notes[k] = Inventory.text_of(one)
	_renew(e, {"notes": notes})
	return true


## How many more notes writer `by`, who may not build there, may pin on board `e` (its `note.each`, its empty places).
static func notes_left(e: Dictionary, by: int) -> int:
	var notes: Array = e.get("notes", [])
	var most: int = Items.get_item(e.item).get("note", {}).get("each", 0)
	var theirs := notes.filter(func(t: String) -> bool: return t != "" and Notes.read(t).by == by).size()
	return mini(notes.count(""), most - theirs) if most > 0 else notes.count("")


## `who` takes the note in place `k` of board `e` into their bag: its writer, or one the land lets build there. True if
## it was taken.
func unpin_note(who, e: Dictionary, k: int) -> bool:
	var notes: Array = e.get("notes", []).duplicate()
	if not is_note_board(e) or k < 0 or k >= notes.size() or notes[k] == "":
		return false
	if not Notes.is_writer(who, notes[k]) and not lets(who, e, "build"):
		return false
	if who.give(Notes.written_item(), 1, 0, Inventory.NORMAL, notes[k]) < 1:
		who.nag("full", "[the_bag_is_full]")
		return false
	notes[k] = ""
	_renew(e, {"notes": notes})
	return true


## How many cells up from its floor a training thing is hit by a blow or a shot (a dummy, a target).
const TRAINING_HIGH := 3


## The training thing (Placed.trains) filling cell `c`'s column within TRAINING_HIGH cells over its floor, {} for none:
## what a blow or a shot through `c` meets (ActionsFight).
func training_at(c: Vector3i) -> Dictionary:
	for e: Dictionary in near(Vector2i(c.x, c.z), Vector2i(c.x, c.z)):
		if not trains(e) or c.y < e.cell.y or c.y >= e.cell.y + TRAINING_HIGH:
			continue
		for k: Vector3i in cells_of(e):
			if k.x == c.x and k.z == c.z:
				return e
	return {}


## Shot `ammo` sticks in target `e` (Placed.is_target): false when it holds as many as its item's `target` already. The
## target is set down anew with it, so every copy hears of it (removed, added) and draws it there (Props).
func stick(e: Dictionary, ammo: String) -> bool:
	var stuck: Array = e.get("stuck", [])
	if not is_target(e) or stuck.size() >= int(Items.get_item(e.item).target):
		return false
	_renew(e, {"stuck": stuck + [ammo]})
	return true


## `who` takes back what sticks in target `e` into the bag (what does not fit lies at the feet). False with nothing
## there.
func pluck(who, e: Dictionary) -> bool:
	var stuck: Array = e.get("stuck", [])
	if stuck.is_empty():
		return false
	for id: String in stuck:
		Inventory.give_or_lay(who, id, 1)
	_renew(e, {"stuck": []})
	return true


## `who` takes the whole portions of sap in cup `e` (is_cup, Taps) into the bag: what does not fit stays in it, and it
## fills up again. False, with a word, while none has run in yet; the land lets them as it lets them gather.
func take_sap(who, e: Dictionary) -> bool:
	if not lets(who, e, "harvest"):
		return false
	var sap := sap_beside(e.cell, e.turn)
	if sap == "" or sap_in(e) < 1:
		who.nag("sap", Lang.line("[the_sap_is_still_running]", [Items.title(e.item)]))
		return false
	var got: int = who.give(sap, sap_in(e))
	if got < 1:
		who.nag("full", "[the_bag_is_full]")
		return false
	e.sap -= got
	water_changed.emit(e)
	return true


## Ivy `e` was cut (Ivy.cut): `text` says the cells it is off now.
func cut_ivy(e: Dictionary, text: String) -> void:
	_renew(e, {"text": text})


## The words of thing `e` are `text` from now on (a trellis's vine or a tub's tree planted or picked, Vines, TubTrees).
func set_text(e: Dictionary, text: String) -> void:
	_renew(e, {"text": text})


## Where the ball in `cell` lies: the middle of its cell on the ground, which may slope there (world units).
func ball_rest(cell: Vector3i) -> Vector3:
	var y: float = world.ground_height(cell.x + 0.5, cell.z + 0.5, cell.y)
	return Vector3(cell.x + 0.5, y if y > cell.y - 2.0 else float(cell.y), cell.z + 0.5) * CELL


## Ball `e` came to rest in `cell` (Balls.resting): its record goes there, told as a thing taken up and set down.
func roll_to(e: Dictionary, cell: Vector3i) -> void:
	if cell == e.cell:
		return
	var more := more_of(record(e))
	_remove(e)
	put(e.item, cell, more)
	world.note_edit(cell.x, cell.z)


## Sets thing `e` down anew where it stands as its record says (a save's: what it holds, says and burns, who made it and
## how good it is), but for what `changed` says otherwise (see put). The thing as it stands now.
func _renew(e: Dictionary, changed := {}) -> Dictionary:
	var more := more_of(saved(e))
	more.merge(changed, true)
	_forget(e)
	var now := put(e.item, e.cell, more)
	world.note_edit(e.cell.x, e.cell.z)
	return now


## As a plan sets things down (PlacedStore.put_plan), and with `strung` in what it says of one a zip line runs from it to the
## post set down before it (the benchmark's rows).
func put_plan(t: Array) -> void:
	super(t)
	if t.size() < 5 or not t[4] is Dictionary or not t[4].get("strung", false) or posts.size() < 2:
		return
	var tips: Array = posts.keys().slice(-2)
	tie_line(posts[tips[0]], tips[1] - tips[0])
	tie_line(posts[tips[1]], tips[0] - tips[1])


## The rope of a zip line is tied to post `e`, its way to the other end `way` (voxels, ZipLine), or taken off it (ZERO); the
## post turns its front along it where it has the room to. The post as it stands now.
func tie_line(e: Dictionary, way: Vector3i) -> Dictionary:
	var changed := {"zip": [way.x, way.y, way.z] if way != Vector3i.ZERO else []}
	var turn := turn_facing(-Vector2i(way.x, way.z))
	if way != Vector3i.ZERO and turn != e.turn and _turns(e, turn):
		changed.turn = turn
	return _renew(e, changed)


## Whether thing `e` has the room to stand turned `turn` where it is: the cells it would fill besides its own are free.
func _turns(e: Dictionary, turn: int) -> bool:
	var own := cells_of(e)
	for o: Vector3i in _shape_of(e.item, turn).offsets:
		var c: Vector3i = e.cell + o
		if not c in own and not (bare(c) and at(c).is_empty()):
			return false
	return true


## Trap `e` for large beasts (is_big_trap) goes off, beast `held` (held_of) in it.
func spring(e: Dictionary, held: Dictionary) -> Dictionary:
	return _renew(e, {"sprung": true, "held": held})


## `who` lays something into trap `e` or takes it out: a noose that went off, nobody in it, is set again. The trap as it is now.
func set_again(who, e: Dictionary) -> Dictionary:
	if not is_big_trap(e) or not e.sprung or not e.held.is_empty() or is_pit(e) or not lets(who, e, "build", true):
		return e
	who.say("[noose_set_again]")
	return _renew(e, {"sprung": false})


## What wilts on the tables (an item's `wilts`, game days; a vase of flowers) goes on at game day `now` (Clock.now):
## a thing whose day it was set there is not known yet (just set, or a save's from before) is stamped with `now`;
## one there `wilts` days or more turns into its `wilts_to` (stamped anew), and the table is set down anew with
## it, so every copy hears of it. The session calls it every few seconds (Session.SLOW_THINGS). The tables that
## changed.
func wilt(now: float) -> Array:
	var changed := []
	for e: Dictionary in tables.duplicate():
		var top: Array = e.get("top", [])
		var since: Array = e.get("top_since", [])
		var turned := false
		for slot in mini(top.size(), since.size()):
			var rec := Items.get_item(str(top[slot])) if top[slot] != "" else {}
			if float(rec.get("wilts", 0.0)) <= 0.0:
				continue
			if since[slot] < 0.0:
				since[slot] = now
			elif now - since[slot] >= rec.wilts and str(rec.get("wilts_to", "")) != "":
				top[slot] = Items.get_item(rec.wilts_to).id
				since[slot] = -1.0
				turned = true
		if turned:
			changed.append(_renew(e, {"top": top, "top_since": since}))
	return changed


## Sets a grave (one of the items with `grave` by chance: a cross, a headstone, a cairn;
## none without one) facing the camera's first turn (south) down where a death's sack
## lay at `at` (world units), saying who died there (`grave`, Character.grave_of): in the
## sack's cell, or the nearest free one within GRAVE_REACH (at its level, one up, one
## down) that is air on solid ground, no other thing or light there and none of the bodies
## of `people` in it; nowhere when there is none. It is player `by`'s, who died there: marked on
## their map wherever they are. Returns the grave, or {}. The ones already standing keep their look.
func put_grave(at: Vector3, grave: Dictionary, people: Array = [], by := 0) -> Dictionary:
	var kinds := Items.graves()
	if kinds.is_empty():
		return {}
	var item: String = kinds[Dice.below(kinds.size())]
	var home := Vector3i((at / CELL).floor())
	for r in GRAVE_REACH + 1:
		for dy: int in [0, 1, -1]:
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if maxi(absi(dx), absi(dz)) != r:
						continue
					var c := home + Vector3i(dx, dy, dz)
					if _grave_fits(c, people):
						var e := put(item, c, {"grave": grave, "by": by})
						world.note_edit(c.x, c.z)
						return e
	return {}


## `who` writes `text` on sign `e` (lines joined by "\n", see sign_text), where the land
## lets them build: the sign is set down anew with it, so every copy hears of it as of a
## thing placed (removed, added). True if it was written.
func write(who, e: Dictionary, text: String) -> bool:
	if not is_sign(e) or not lets(who, e, "build"):
		return false
	var clean := sign_text(e.item, text)
	if clean == e.get("text", ""):
		return true
	_renew(e, {"text": clean})
	return true


## `who` paints picture `text` (Picture) on canvas `e`, where the land lets them build: a portion
## of each dye the new picture paints with and the old one did not is taken from their bag
## (backlog 2в item 10, user's pick 3А: a dye a picture, whatever its size; 5А: painted again,
## only the new colours are paid). Nothing changes when a dye is missing: they are told which.
## True if the canvas holds the picture.
func paint(who, e: Dictionary, text: String) -> bool:
	if not is_canvas(e) or not lets(who, e, "build"):
		return false
	var clean := sign_text(e.item, text)
	var old: String = e.get("text", "")
	if is_tile(e):
		floor_patterns[[who.get("id"), e.item]] = clean
	if clean == old:
		return true
	var had := Picture.dyes_used(e.item, old)
	var due: PackedStringArray = []
	for dye in Picture.dyes_used(e.item, clean):
		if not dye in had:
			due.append(dye)
	var inv = who.get("inventory")
	for dye in due:
		if Picture.is_ink(dye):
			# The colours of a photo are put on a canvas in the bag alone (PhotoPrint).
			return false
		if inv == null or inv.count(dye) < 1:
			who.nag("paint", Lang.line("[mosaic_needs_pebbles]" if is_tile(e) else "[paint_needs_dye]", [Items.title(dye)]))
			return false
	for dye in due:
		inv.remove(dye, 1)
	_renew(e, {"text": clean})
	return true


## `who` carves pole `e` anew with the beasts of `text` (Carvings), for nothing, where the land lets them build; a higher one
## needs room over it. True if the pole has them.
## A statue (Statues) shows only a beast of `met` (Knowledge.creature_ids) or the one it has.
func carve(who, e: Dictionary, text: String, met: Array = []) -> bool:
	if not is_carved(e) or not lets(who, e, "build"):
		return false
	if Statues.is_statue(e.item):
		return _cut_statue(who, e, Statues.clean(text), met)
	var clean := sign_text(e.item, text)
	if clean == e.get("text", ""):
		return true
	var c: Vector3i = e.cell
	for y in range(ceili(Carvings.height(e.item, e.get("text", ""))), ceili(Carvings.height(e.item, clean))):
		var over := c + Vector3i(0, y, 0)
		if world.is_solid(over.x, over.y, over.z) or world.blockers.has(over):
			who.nag("carve", "[no_room_over_the_pole]")
			return false
	_renew(e, {"text": clean})
	return true


## Statue `e` is cut anew to say `clean`. A beast longer or shorter than its plinth has it stand on another twin of the
## item, as near its old middle as there is room; none, and it stays as it was.
func _cut_statue(who, e: Dictionary, clean: String, met: Array) -> bool:
	if clean == e.get("text", ""):
		return true
	var beast: String = Statues.read(clean).beast
	if beast == "" or beast != Statues.read(e.get("text", "")).beast and not beast in met:
		return false
	var item := Statues.item_for(e.item, clean)
	var turn: int = e.get("turn", 0)
	var was: Dictionary = {"item": e.item, "cell": e.cell, "more": more_of(saved(e))}
	var shift: Vector2 = middles[Items.get_item(e.item).prop][turn] - middles[Items.get_item(item).prop][turn]
	var near := Vector3i(roundi(shift.x), 0, roundi(shift.y))
	_forget(e)
	_reset_search()
	var probe := {"item": item, "cell": Vector3i.ZERO, "turn": turn, "text": clean}
	var offsets := cells_of(probe)
	var high := maxi(1, ceili(Statues.height(clean) - 0.01))
	var spot: Variant = null
	for d: Vector3i in [Vector3i.ZERO, Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1)]:
		if item == was.item and d != Vector3i.ZERO:
			break
		var at: Vector3i = was.cell + near + d
		if _fits(who, at, world.size_y, offsets, rest_of(item), high) and _may_stand(who, item, at, turn):
			spot = at
			break
	if spot == null:
		put(was.item, was.cell, was.more)
		who.nag("carve", "[no_room_for_this_beast]")
		return false
	for o: Vector3i in offsets:
		_level_ground(spot + o + Vector3i(0, -1, 0))
		_remove_bush(spot + o)
	was.more.text = clean
	put(item, spot, was.more)
	world.note_edit(was.cell.x, was.cell.z)
	world.note_edit(spot.x, spot.z)
	return true


## `who` dyes thing `e` set down (one that can be dyed, Items.dyeable) with dye `dye`, or washes it back
## to its own colours (`dye` ""), where the land lets them build; what it costs is the caller's
## (Workshop.redye_placed). True if it changed.
func dye(who, e: Dictionary, dye: String) -> bool:
	if is_light(e) or not Items.dyeable(e.item) or dye != "" and not Items.is_dye(dye) \
			or not lets(who, e, "build") or e.get("text", "") == dye:
		return false
	_renew(e, {"text": dye})
	return true


## `who` turns sign `e` a quarter clockwise seen from above (a signpost's arrow points
## another way), where the land lets them build; one hung on a wall is not turned. True
## if it turned.
func turn_sign(who, e: Dictionary) -> bool:
	if not is_sign(e) or Items.get_item(e.item).get("wall", false) or not lets(who, e, "build"):
		return false
	_renew(e, {"turn": e.turn + 1})
	return true


## The bed a body with its feet at `p` (world units) lies on, {} for none: its feet over
## the bed's square of cells, no higher than a level above them.
func bed_under(p: Vector3) -> Dictionary:
	var c := p / CELL
	for e: Dictionary in role_round("beds", c, 0.0):
		var at: Vector3i = e.cell
		var n := size_of(e.item)
		if c.x >= at.x and c.x < at.x + n and c.z >= at.z and c.z < at.z + n \
				and c.y >= at.y - SINGE and c.y <= at.y + 1.0:
			return e
	return {}


## The web (an item's `web`) a body with its feet at `p` (world units) stands in, {} for none.
func web_at(p: Vector3) -> Dictionary:
	if lairs.is_empty():
		return {}
	var c := p / CELL
	for e: Dictionary in role_round("lairs", c, 0.0):
		var n := size_of(e.item)
		if c.x >= e.cell.x and c.x < e.cell.x + n and c.z >= e.cell.z and c.z < e.cell.z + n and absf(c.y - e.cell.y) <= 1.0 \
				and float(Items.get_item(e.item).get("web", {}).get("share", 0.0)) > 0.0:
			return e
	return {}


## The bed nearest to a body with its feet at `p` (world units) whose middle is within
## `reach` cells of it across the ground and that stands on its level or one above or
## below, {} for none. With `who`, only a bed it may reach (see reaches).
func nearest_bed(p: Vector3, reach: float, who = null) -> Dictionary:
	var c := p / CELL
	var best := {}
	var best_d := reach
	for e: Dictionary in role_round("beds", c, reach):
		if absf(float(e.cell.y) - c.y) > 1.0 + SINGE:
			continue
		var half := size_of(e.item) * 0.5
		var d := Vector2(e.cell.x + half - c.x, e.cell.z + half - c.z).length()
		if d <= best_d and (who == null or reaches(who, p, e, lying_spot(e))):
			best_d = d
			best = e
	return best


## Whether `who` standing at `from` (world units) may be put on thing `e` at `to` (a bed
## lain in, a seat sat on): the land of `e` lets it open the doors there, and no wall
## stands between: no solid cell, nor a thing set down as high as half a cell, at chest
## height along the straight line (the thing itself and the cell stood in aside). Else
## the bed or the seat would carry the body through walls into a shut house
## (2026-12-03 audit GAME-102).
func reaches(who, from: Vector3, e: Dictionary, to: Vector3) -> bool:
	if not lets(who, e, "doors", true):
		return false
	if world == null:
		return true
	var a := from / CELL
	var b := to / CELL
	var n := size_of(e.item)
	var start := Vector3i(floori(a.x), 0, floori(a.z))
	var steps := maxi(1, ceili(Vector2(b.x - a.x, b.z - a.z).length() * 3.0))
	for i in steps + 1:
		var q := a.lerp(b, float(i) / steps)
		var x := floori(q.x)
		var z := floori(q.z)
		if x == start.x and z == start.z:
			continue
		if x >= e.cell.x and x < e.cell.x + n and z >= e.cell.z and z < e.cell.z + n:
			continue
		var y := floori(q.y + 0.01) + 1
		if Mat.is_solid(world.get_cell(x, y, z)) or world.blocker_top(x, y, z) >= 0.5:
			return false
	return true


## Where a body lies in bed `e` (or sits on a seat, world units): over its middle, on
## the top of its widest box (the mattress, not the posts of a headboard); in a shelter (a
## tent) on its hay, the body hidden under the canvas (Player.sheltered).
func lying_spot(e: Dictionary) -> Vector3:
	var top := 0.0
	var widest := -1.0
	for box in boxes_of(e):
		for b: AABB in (box if box is Array else [box]):
			var area := b.size.x * b.size.z
			if area > widest + 0.0001 or absf(area - widest) <= 0.0001 and b.end.y > top:
				widest = area
				top = b.end.y
	var half := size_of(e.item) * 0.5
	return (Vector3(e.cell) + Vector3(half, top, half)) * CELL


## The shelter (a tent, its item's `shelter`) a body with its feet at `p` (world units) is
## in, {} for none: as bed_under, the square it stands or lies on.
func shelter_at(p: Vector3) -> Dictionary:
	var e := bed_under(p)
	return e if not e.is_empty() and is_shelter(e) else {}


## The greenhouse (an item's `greenhouse`) over column `x`, `z` standing on level `y` (the
## level over a bed's cell, or a body's feet), {} for none.
func greenhouse_at(x: int, y: int, z: int) -> Dictionary:
	for e: Dictionary in near_role("greenhouses", Vector2i(x, z), Vector2i(x, z)):
		var at: Vector3i = e.cell
		var n := size_of(e.item)
		if x >= at.x and x < at.x + n and z >= at.z and z < at.z + n and y == at.y:
			return e
	return {}


## Whether any greenhouse is set down.
func has_greenhouses() -> bool:
	return not _role_chunks.greenhouses.is_empty()


## How fast the crops on bed `cell` grow under a greenhouse, as a share of their pace (ActionsFarm):
## in `winter` its item's `greenhouse`, else its `greenhouse_warm`; 0 for none over it.
func greenhouse_over(cell: Vector3i, winter := true) -> float:
	var e := greenhouse_at(cell.x, cell.y + 1, cell.z)
	if e.is_empty():
		return 0.0
	var rec := Items.get_item(e.item)
	return float(rec.greenhouse) if winter else float(rec.get("greenhouse_warm", 1.0))


## Where a body sits on seat `e` (world units): in the cell nearest `near` that has a seat (a
## bench's nearest place), over the middle of the seat there (in front of a chair's back), on
## its top (the seat's boxes are as high as it, _seat_boxes). Its middle, as a bed's, for a
## kind not read (lying_spot).
func sit_spot(e: Dictionary, near: Vector3) -> Vector3:
	var kind: String = Items.get_item(e.item).get("prop", "")
	if not sit_spots.has(kind):
		return lying_spot(e)
	var spots: Array = sit_spots[kind][e.get("turn", 0)]
	var n := size_of(e.item)
	var best := Vector3.INF
	for i in spots.size():
		var s: Vector3 = spots[i]
		if s == Vector3.INF:
			continue
		var at := (Vector3(e.cell) + Vector3(i % n + s.x, s.y, i / n + s.z)) * CELL
		if best == Vector3.INF or Vector2(at.x - near.x, at.z - near.z).length() < Vector2(best.x - near.x, best.z - near.z).length():
			best = at
	return best if best != Vector3.INF else lying_spot(e)


## How much faster a body with its feet at `p` (world units) gets its stamina back by the
## seats round it: the best `seat` of a thing it stands on or within SEAT_REACH cells of,
## on its level; 1 for none.
func seat_near(p: Vector3) -> float:
	var best := 1.0
	if seats.is_empty():
		return best
	var c := p / CELL
	for e: Dictionary in role_round("seated", c, SEAT_REACH):
		var seat: float = seats.get(e.item, 1.0)
		if seat <= best or absf(float(e.cell.y) - c.y) > 1.0:
			continue
		var n := size_of(e.item)
		var dx := maxf(maxf(e.cell.x - c.x, c.x - (e.cell.x + n)), 0.0)
		var dz := maxf(maxf(e.cell.z - c.z, c.z - (e.cell.z + n)), 0.0)
		if dx <= SEAT_REACH and dz <= SEAT_REACH:
			best = seat
	return best
