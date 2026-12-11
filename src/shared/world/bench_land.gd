extends "res://src/shared/world/world_gen.gd"
## The benchmark's world (seed SEED, the user's ask 2026-12-10): the generator's own land of
## the plan's seed and settings (content/core/bench_world.yaml, BenchLand.plan), with the
## places the benchmark times its cases at (`places`: a forest, a meadow, a lake's shore, the
## sea, a campfire by a birch grove, another in a field of ears) within a few hundred cells
## of one another, so every run on every device draws the same land. The benchmark goes into
## it from wherever it is started and back (src/client/ui/benchmark.gd); it is made anew each
## time and never saved (SaveGame.bench_next). The plan sets down only its campfires, burning, and the lights by one.

const Content := preload("res://src/shared/content/content.gd")
const Items := preload("res://src/shared/content/items.gd")
const SEED := preload("res://src/shared/world/world_store.gd").BENCH_SEED
const PLAN := "core/bench_world.yaml"

static var _plan := {}


func _init(_seed_value := SEED, sy := 48, _options := {}) -> void:
	# The seed and settings are the plan's: no world setting counts.
	super(int(plan().get("seed", 1)), sy, plan().get("settings", {}), false)
	seeking = false
	var at := place("spawn")
	spawn_guess = Vector3i(at.x, ground_at(at.x, at.y) + 1, at.y)


## Nothing of it decays (Session.from_saved): it lives for one run.
func decays() -> bool:
	return false


## No camp of the start by the spawn (Session.from_saved): its campfire, burning in the
## meadow, would be timed with the meadow's cases.
func starts_camp() -> bool:
	return false


## The plan (PLAN), read once.
static func plan() -> Dictionary:
	if _plan.is_empty():
		var got: Variant = Content.parsed(Content.ROOT.path_join(PLAN))
		_plan = got if got is Dictionary else {"": []}
		if not got is Dictionary:
			Journal.error("bench", "benchmark world: cannot read %s" % PLAN)
	return _plan


## The names of the plan's places (`places`).
static func place_names() -> Array:
	var v: Variant = plan().get("places", {})
	return v.keys() if v is Dictionary else []


## The column of place `name` ("spawn" or one of `places`), (0, 0) when the plan lacks it.
static func place(name: String) -> Vector2i:
	var v: Variant = plan().get(name) if name == "spawn" else plan().get("places", {}).get(name)
	return Vector2i(int(v[0]), int(v[1])) if v is Array and v.size() == 2 else Vector2i.ZERO


## The ground's level at column x, z (the top cell's level).
func ground_at(x: int, z: int) -> int:
	return lay_out(x, z, 1, 1).heights[0]


## What the plan sets down (Placed.put_plan, a new world only): its campfires and lights (`fires`: [place,
## item, cells east, cells south]), each fire full of fuel, so they burn while the run lasts.
func plan_things() -> Array:
	var out := []
	var fires: Variant = plan().get("fires")
	for f: Variant in fires if fires is Array else []:
		if not f is Array or f.size() != 4 or not Items.has(str(f[1])):
			continue
		var id: String = Items.get_item(str(f[1])).id
		var c := place(str(f[0])) + Vector2i(int(f[2]), int(f[3]))
		var fuel := float(Items.get_item(id).get("fuel_max", 0.0))
		out.append([id, Vector3i(c.x, ground_at(c.x, c.y) + 1, c.y), 0] + ([fuel] if fuel > 0.0 else []))
	return out
