extends "res://src/shared/world/world_gen.gd"
## The benchmark's world (seed SEED, the user's ask 2026-12-10): the generator's own land of
## the plan's seed and settings (content/core/bench_world.yaml, BenchLand.plan), with the
## places the benchmark times its cases at (`places`: a forest, a meadow, a lake's shore, the
## sea, a campfire by a birch grove, another in a field of ears) within a few hundred cells
## of one another, and a town of things in rows in a clearing (`town`), so every run on every device draws the
## same land. The benchmark goes into
## it from wherever it is started and back (src/client/ui/benchmark.gd); it is made anew each
## time and never saved (SaveGame.bench_next). The plan sets down its campfires, burning, the lights by one and the town's things.

const Content := preload("res://src/shared/content/content.gd")
const Items := preload("res://src/shared/content/items.gd")
const SEED := preload("res://src/shared/world/world_store.gd").BENCH_SEED
const PLAN := "core/bench_world.yaml"

static var _plan := {}
## The town's clearing (_town_box), kept clear of the wild trees.
var _clearing := Rect2i()


func _init(_seed_value := SEED, sy := 48, _options := {}) -> void:
	# The seed and settings are the plan's: no world setting counts.
	super(int(plan().get("seed", 1)), sy, plan().get("settings", {}), false)
	seeking = false
	_clearing = _town_box()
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
## item, cells east, cells south]), each fire full of fuel, so they burn while the run lasts, and the town's things.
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
	for t: Array in _town():
		out.append([t[0], Vector3i(t[1].x, ground_at(t[1].x, t[1].y) + 1, t[1].y), 0])
	return out


## The town's things (`town`: rows of things round the place «town»): [item, north-west column], in the plan's
## order along the rows.
static func _town() -> Array:
	var out := []
	var town: Variant = plan().get("town")
	if not town is Dictionary or not town.get("rows") is Array or town.rows.size() != 5 or not town.get("things") is Array:
		return out
	var r: Array = town.rows
	var things: Array = town.things.filter(func(id: Variant) -> bool: return Items.has(str(id)))
	if things.is_empty():
		return out
	var at := place("town") + Vector2i(int(r[0]), int(r[1]))
	for j in int(r[3]):
		for i in int(r[2]):
			out.append([Items.get_item(str(things[(j * int(r[2]) + i) % things.size()])).id,
				at + Vector2i(i, j) * int(r[4])])
	return out


## The cells round the town's things kept clear of the wild trees (`town`'s `margin`; a thing stands on 2 by 2).
static func _town_box() -> Rect2i:
	var list := _town()
	if list.is_empty():
		return Rect2i()
	var box := Rect2i(list[0][1], Vector2i(2, 2))
	for t: Array in list:
		box = box.merge(Rect2i(t[1], Vector2i(2, 2)))
	var town: Dictionary = plan().town
	return box.grow(int(town.get("margin", 4)))


## The wild trees of a chunk off the town's clearing (WorldGen's).
func _tree_candidates(key: Vector2i, lay: Dictionary) -> Array:
	if _clearing.has_area():
		return super(key, lay).filter(func(t: Array) -> bool: return not _clearing.has_point(Vector2i(t[0], t[1])))
	return super(key, lay)
