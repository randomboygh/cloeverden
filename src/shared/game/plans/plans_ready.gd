extends "res://src/shared/game/plans/plans_copy.gd"
## The blueprint, part 7 (see plans.gd): the ready blueprints (decision 231, Blueprints). One is a copy of a
## building kept in the content (ready_copy: Plans.capture's shape), turned and mirrored as a copy is, laid as a
## copy is (paste) by Protocol.PLAN_BLUEPRINT: the server builds it from its own record by id, so a client names
## only the blueprint, its stretch, its swapped parts and where it goes. Its blocks marked «down» run down to the
## ground under them (founded: a foundation, a bridge's piles), only one opened at the building skill's level of
## the one who lays it is laid; building it after is anyone's, as any ghost.

const Blueprints := preload("res://src/shared/content/blueprints.gd")

## `who` laid ready blueprint `id` out: its blocks are ghosts in cells `laid` now.
signal ready_laid(who, id: String, laid: Array)


## Ready blueprint `r` (Blueprints) as a copy (capture's shape) with its «down» blocks in "down" ([[offset, item, how
## many levels its pile may run down: to the copy's next block under it, at most DOWN_MOST]]): its middle laid
## `repeats` times, `swaps` (part → block) taken, its furniture with `furnish`; a light as a ghost light hung as its
## `hang` says, each thing's cells found in `placed` (Placed.cells_of a probe).
static func ready_copy(r: Dictionary, repeats := 1, swaps := {}, furnish := false, placed = null) -> Dictionary:
	if r.is_empty():
		return {}
	var got := Blueprints.cells(r, repeats, swaps, furnish)
	var out := {"blocks": [], "things": [], "size": got.size, "sunk": got.sunk, "down": [], "ready": r.id}
	var own := {}
	for e: Array in got.blocks:
		out.blocks.append([e[0], e[1], e[2]])
		own[e[0]] = true
	for e: Array in got.blocks:
		if e[3]:
			var free := 0
			while free < DOWN_MOST and not own.has(e[0] - Vector3i(0, free + 1, 0)):
				free += 1
			out.down.append([e[0], e[1], free])
	for t: Array in got.things:
		var light := Placed.is_light_item(t[0])
		var cs: Array = placed.cells_of({"item": t[0], "cell": t[1], "turn": t[2]}) if placed != null and not light else [t[1]]
		out.things.append([t[0], t[1], t[2], cs, t[3] if light and Placed.hangs_on(t[0], t[3]) else 0])
	return out


## The blocks that run down from the «down» blocks of copy `copy` (ready_copy, turned or not) laid with its lowest
## corner at `at` in `world`: through air and water to the ground, at most DOWN_MOST levels, each as an entry of the
## copy's blocks; none for a copy without "down" or standing on the ground.
static func piles(world, copy: Dictionary, at: Vector3i) -> Array:
	var out: Array = []
	if world == null:
		return out
	for e: Array in copy.get("down", []):
		var c: Vector3i = at + e[0]
		for d in range(1, mini(e[2], c.y - 1) + 1):
			var m: int = world.get_cell(c.x, c.y - d, c.z)
			if m != Mat.AIR and m != Mat.WATER:
				break
			out.append([e[0] - Vector3i(0, d, 0), e[1], 0])
	return out


## Copy `copy` (ready_copy, turned or not) laid with its lowest corner at `at` in `world`, its «down» blocks run down
## to the ground (piles; the size and corner stay: what runs down lies under the copy's lowest level). A copy that
## needs none comes back as it is.
static func founded(world, copy: Dictionary, at: Vector3i) -> Dictionary:
	var under := piles(world, copy, at)
	if under.is_empty():
		return copy
	var out := copy.duplicate()
	out.blocks = copy.blocks + under
	return out


## Copy `copy` (capture's shape) as paste takes it (read_copy's shape): {"blocks": offset → [item, form], "things":
## [[item, offset, turn, hang]]}.
static func laid_copy(copy: Dictionary) -> Dictionary:
	var out := {"blocks": {}, "things": []}
	for e: Array in copy.blocks:
		out.blocks[e[0]] = [e[1], e[2]]
	for t: Array in copy.things:
		out.things.append([t[0], t[1], t[2], int(t[4]) if t.size() > 4 else 0])
	return out


## Lays ready blueprint `id` for `who` with its lowest corner at `at` (Protocol.PLAN_BLUEPRINT): its middle laid
## `repeats` times, `swaps` taken, mirrored east for west with `mirror` and then turned `turns` quarters (as the
## build mode shows it), its furniture with `furnish`, run down to the ground (founded) and laid as a copy (paste);
## the ground under it levelled with `level` (always when it goes deeper into the ground than its floor, never over
## water: a bridge's river is not filled). Only one `who` has opened (the building skill at its level) and whose items are all loaded.
## How many cells and things it laid.
func lay_ready(actions, who, at: Vector3i, id: String, turns: int, mirror: bool, repeats: int, swaps: Dictionary,
		furnish: bool, level: bool) -> int:
	var r := Blueprints.get_record(id)
	if r.is_empty() or not Blueprints.possible(r) or not Blueprints.swaps_fit(r, swaps):
		return 0
	var skills = who.get("skills")
	if skills != null and skills.level_of("build") < int(r.level):
		who.nag("plan_locked", "[this_blueprint_is_not_open_yet]")
		return 0
	var placed = who.get("placed")
	var copy := ready_copy(r, repeats, swaps, furnish, placed)
	if mirror:
		copy = mirrored(copy, placed)
	copy = turned(copy, turns, placed)
	copy = founded(actions.world if actions != null else null, copy, at)
	# A floor in place of the top ground cell goes in as a figure's does (sunk); deeper, the pit is dug (levelled).
	var sunk := int(copy.sunk)
	var count := paste(actions, who, at, laid_copy(copy), (level or sunk > 1) and r.kind != "water", sunk)
	if count > 0:
		var laid: Array = copy.blocks.map(func(e: Array) -> Vector3i: return at + e[0])
		ready_laid.emit(who, r.id, laid.filter(func(c: Vector3i) -> bool: return cells.has(c)))
	return count
