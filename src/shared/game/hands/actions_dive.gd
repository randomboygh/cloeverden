extends "res://src/shared/game/hands/actions_boat.gd"
## What the hands do under the water (diving; docs/systems/character/body.md «Diving»): the action button takes what lies or
## grows on the bed nearest the diver (Grass.on_bed: mussels, seaweed, shells, corals) into the bag, or thrusts a leister at
## a fish (ActionsLeister). Nothing is drunk, dug, built nor set down there.

## How far over the bed from the middle of the body a diver reaches, in cells.
const BED_REACH := 1.7
## Seconds a thing is picked off the bed.
const BED_SWING := 0.6


## Whether `who` is under the water with the head (Body.under).
static func dived(who) -> bool:
	return who.get("body") != null and who.body.under()


## The top water cell over the thing on the bed `who`, dived, would take now: the nearest one within BED_REACH whose bed
## the hands reach down to, those ahead first; NONE for none.
func bed_find(who) -> Vector3i:
	var p: Vector3 = who.position / CELL
	var way := Vector2(who.facing_step()).normalized()
	var best := NO_BED
	var least := INF
	var r := ceili(BED_REACH)
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var x := floori(p.x) + dx
			var z := floori(p.z) + dz
			var off := Vector2(x + 0.5 - p.x, z + 0.5 - p.z)
			if off.length() > BED_REACH:
				continue
			var top: int = world.open_water(x, z, floori(p.y))
			if top < 0:
				continue
			var bed := Grass.sea_floor_under(world, x, top, z)
			if bed < 0 or absf(bed + 1.0 - p.y) > BED_REACH:
				continue
			var d := off.length() - 0.5 * off.normalized().dot(way)
			if d < least and not in_season(Grass.on_bed(world, x, top, z), Vector3i(x, top, z)).is_empty():
				least = d
				best = Vector3i(x, top, z)
	return best


const NO_BED := Vector3i(1 << 30, 0, 0)


## The action button of `who` under the water; {"swing"} as act_in_front gives.
func dive_work(who) -> Dictionary:
	if leisters(who):
		return thrust(who)
	var cell := bed_find(who)
	if cell == NO_BED:
		return {"swing": IDLE_SWING}
	var asked: Array[Vector3i] = [cell]
	if _allowed(who, asked, "harvest").is_empty() or not who.act("gather", "gather"):
		return {"swing": IDLE_SWING}
	var plants := in_season(Grass.on_bed(world, cell.x, cell.y, cell.z), cell)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([cell, clock.day if clock != null else 0])
	var luck: float = who.skills.seed_luck() if who.get("skills") != null else 1.0
	var gives: Dictionary = Plants.harvest(plants, rng, luck, func(id: String, chance: float) -> bool: return who.finds.found(id, chance))
	for id: String in plants:
		met.emit(who, "plants", id, "gathered")
	_pull_plants(cell, plants)
	var bed := Grass.sea_floor_under(world, cell.x, cell.y, cell.z)
	var at := Vector3(cell.x + 0.5, bed + 1.2, cell.z + 0.5) * CELL
	for id: String in gives:
		Inventory.give_or_lay(who, id, gives[id])
		taken.emit(id, at, who)
	return _work(skilled(who, "gather", BED_SWING), "reach", at)
