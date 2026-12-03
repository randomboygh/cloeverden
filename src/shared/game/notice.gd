extends RefCounted
## What the people notice of the living world around them, for their knowledge (the
## knowledge book, decision 200; Knowledge.note): the animals near a player are seen, those
## running from them fled; the trees, bushes and herbs near their feet are seen. Looked at
## once every EVERY seconds, only around the players (a few hundred lookups a player), never
## over the map. What is done to them (killed, bitten, tamed, gathered) the actions and the
## animals tell by their `met` and `bit` signals, which the session passes on here.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")

const CELL := WorldData.CELL

## Seconds between two looks.
const EVERY := 1.0
## How near an animal is seen, in world units.
const SEE := 10.0
## How near a tree or a bush is seen, and a herb by the feet, in cells.
const TREES_NEAR := 6
const HERBS_NEAR := 2

var _wait := 0.0


## `seconds` passed: every EVERY the players look around (see the top). `session` gives
## the players, their workshops (with their Knowledge), the world and the animals.
func step(seconds: float, session) -> void:
	_wait -= seconds
	if _wait > 0.0:
		return
	_wait = EVERY
	for i in session.players.size():
		var who = session.players[i]
		if who.is_dead():
			continue
		var knows = session.workshops[i].knowledge
		_animals(who, knows, session.wildlife)
		_plants(who, knows, session.world)


func _animals(who, knows, wildlife) -> void:
	if wildlife == null:
		return
	var at: Vector3 = who.position
	var see2 := SEE * SEE
	for a in wildlife.animals:
		# Those far from every screen are not looked at (Wildlife.look_from keeps `near`).
		if a.gone or not a.near or a.owner >= 0:
			continue
		var d2: float = a.pos.distance_squared_to(at)
		if d2 > see2:
			continue
		knows.note("creatures", a.kind, "seen")
		if a.state == "flee" and a.cause == "person":
			knows.note("creatures", a.kind, "fled")


func _plants(who, knows, world) -> void:
	if world == null:
		return
	var foot := Vector3i((who.position / CELL).floor())
	for dz in range(-TREES_NEAR, TREES_NEAR + 1):
		for dx in range(-TREES_NEAR, TREES_NEAR + 1):
			var col := Vector2i(foot.x + dx, foot.z + dz)
			var tree: int = world.trees.get(col, -1)
			if tree >= 0 and tree < Trees.SPECIES.size():
				knows.note("plants", Trees.SPECIES[tree].id, "seen")
			for dy in range(-2, 2):
				var bush: int = world.bushes.get(Vector3i(col.x, foot.y + dy, col.y), -1)
				if bush >= 0 and bush < Bushes.TYPES.size():
					knows.note("plants", Bushes.TYPES[bush].id, "seen")
	for dz in range(-HERBS_NEAR, HERBS_NEAR + 1):
		for dx in range(-HERBS_NEAR, HERBS_NEAR + 1):
			# The herbs grow on the ground cell under the feet's level, or one lower on a slope.
			for dy in [-1, -2]:
				var on: Array = Grass.plants_on(world, foot.x + dx, foot.y + dy, foot.z + dz)
				for id: String in on:
					if id != Plants.TUFT and Plants.BY_ID.has(id):
						knows.note("plants", id, "seen")
				if not on.is_empty():
					break


## One of the people, `who`, met `id` (kind "creatures" or "plants") by `fact` (the
## actions' and the animals' word): noted in their knowledge.
func met(session, who, kind: String, id: String, fact: String) -> void:
	var i: int = session.players.find(who)
	if i >= 0 and id != "" and id != AiRules.HUMAN:
		session.workshops[i].knowledge.note(kind, id, fact)
