extends "res://tests/unit/test_case.gd"
## An old world updated to the land of now (WorldUpdate): what the player has made and set down stays with the land round it,
## the rest is made by the new settings; the old world stays, or goes when asked; one that cannot be done leaves nothing.
const WorldUpdate := preload("res://src/shared/world/world_update.gd")
const WorldOptions := preload("res://src/shared/world/world_options.gd")
const UpdateWorld := preload("res://src/client/ui/menu/update_world.gd")
const Numbering := preload("res://src/shared/world/numbering.gd")

const SEED := 4711
const ROOT := "user://test_world_update"


func run() -> void:
	var was := WorldStore.root
	WorldStore.root = ROOT
	_wipe()
	_test_newer()
	_test_update()
	_wipe()
	WorldStore.root = was


func _wipe() -> void:
	WorldStore.erase_dir(ROOT)
	WorldStore.erase_dir(ROOT + WorldUpdate.STAGE)


## The settings a world is made with now, as «Новый мир» has them.
func _now() -> Dictionary:
	var out := WorldOptions.DEFAULT_SETTINGS.duplicate()
	for k: String in out:
		if out[k] == 0 and k != "start":
			out[k] = 1
	out.cave_shape = 2
	out.caves = 0
	return out


func _test_newer() -> void:
	var old := WorldOptions.DEFAULT_SETTINGS.duplicate()
	old.merge({"mountains": 2, "caves": 1, "start": 3}, true)
	var new := WorldUpdate.newer(old, _now())
	_check(new.smooth == 1 and new.landscape == 1 and new.cave_shape == 2, "the land's settings are those of now")
	_check(new.mountains == 2 and new.caves == 1 and new.start == 3, "what the player picked stays")
	_check(UpdateWorld.old({"seed": 5, "settings": old}) and not UpdateWorld.old({"seed": 5, "settings": new})
		and not UpdateWorld.old({"seed": WorldStore.TEST_SEED, "settings": old}), "the button is there for an old world alone")
	# A setting of the land made after this window tells nothing of itself until it has a line there.
	for k: String in new:
		if old[k] != new[k] and not k in ["relief", "climate", "slopes", "shores", "hillsides", "edges", "grounds"]:
			_check(UpdateWorld.LAND.any(func(l: Array) -> bool: return l[0] == k), "«Обновить мир» says what %s brings" % k)


func _gen_of(dir: String, settings: Dictionary, meta: Dictionary) -> WorldGen:
	var gen := WorldGen.new(SEED, 48, settings, false)
	gen.seeking = false
	gen.saved = WorldStore.new(dir)
	gen.number_by(Numbering.of_world(meta))
	return gen


func _test_update() -> void:
	var old := WorldOptions.DEFAULT_SETTINGS.duplicate()
	var dir := WorldStore.world_dir(SEED, old)
	var first := _gen_of(dir, old, {})
	first.generate_area(Vector2i(0, 0), Vector2i(1, 1))
	var y := first.world.surface_y(5, 5)
	first.world.set_cell(5, y, 5, Mat.STONE)
	first.world.set_cell(5, y + 1, 5, Mat.STONE)
	var store := WorldStore.new(dir)
	store.write_chunk(Vector2i.ZERO, first.pack(Vector2i.ZERO))
	var meta := {"format": WorldStore.FORMAT, "content": WorldStore.CONTENT, "seed": float(SEED), "settings": old, "mods": Mods.all(),
		"known": Mods.all(), "numberings": first.numberings, "saved": "2026-10-01T10:00:00", "sky": {"day": 9},
		"placed": [{"item": "core:chest", "cell": [100, 20, 5]}], "plans": ["x", [], ["(5, 3, 90)", 1]],
		"tame": [{"at": [-60.0, 8.0, 3.0], "stay": null}], "nature": 5, "territory": {"squares": [[60, 2, 1], "?"]}}
	store.write_world(meta)
	store.write_json("players/local.json", {"position": [4.0, 9.0, 60.0]})
	store.write_json("backups/one/world.json", {})
	var now := WorldUpdate.newer(old, _now())
	var gen := _gen_of(dir, old, meta)
	var job := WorldUpdate.new(gen, dir, meta, now, [], true)
	var t := Time.get_ticks_msec()
	var turns := 0
	while not job.step(4000):
		turns += 1
	_check(job.error == "" and turns > 3, "updated, a little a step (%d steps, %d chunks, %d ms, %s)" % [turns, job.kept,
		Time.get_ticks_msec() - t, job.error])
	_check(job.dir != dir and WorldStore.new(dir).exists(), "the old world stays in its own folder")
	_check(not DirAccess.dir_exists_absolute(ROOT + WorldUpdate.STAGE), "nothing is left where it was laid out")
	var new_store := WorldStore.new(job.dir)
	var got: Dictionary = new_store.open_world().meta
	_check(WorldStore.settings_of(got) == now and got.sky.day == 9 and got.placed.size() == 1, "its settings are new, the rest as saved")
	_check(FileAccess.file_exists(job.dir + "/players/local.json") and not DirAccess.dir_exists_absolute(job.dir + "/backups"),
		"the player goes along, the backups do not")
	# The chunk changed, the ones round it, of the chest, the plan, the animal, the plot and the player.
	for key: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(6, 0), Vector2i(7, 1), Vector2i(0, 5), Vector2i(-8, 0),
			Vector2i(7, 0), Vector2i(0, 7)]:
		_check(new_store.has_chunk(key), "chunk %s stays" % key)
	_check(not new_store.has_chunk(Vector2i(3, 3)), "one with nothing in it does not")
	var again := _gen_of(job.dir, now, got)
	again.generate_area(Vector2i(0, 0), Vector2i(2, 1))
	_check(again.world.get_cell(5, y + 1, 5) == Mat.STONE, "what was built stands")
	var plain := WorldGen.new(SEED, 48, old, false)
	plain.seeking = false
	plain.generate_area(Vector2i(1, 0), Vector2i(2, 1))
	var a: WorldData.Chunk = again.world.chunks[Vector2i(1, 0)]
	var b: WorldData.Chunk = plain.world.chunks[Vector2i(1, 0)]
	_check(a.cells == b.cells, "the land round it is the old one, cell for cell")
	var twice := WorldUpdate.new(_gen_of(dir, old, meta), dir, meta, now, [], true)
	_check(twice.step(1000) and twice.error == "[update_world_there_already]" and new_store.exists(), "not over one updated before")
	WorldStore.erase_dir(job.dir)
	var gone := WorldUpdate.new(_gen_of(dir, old, meta), dir, meta, now, [], false)
	while not gone.step(100000):
		pass
	gone.leave_old()
	_check(gone.error == "" and not DirAccess.dir_exists_absolute(dir) and WorldStore.new(gone.dir).exists(), "without keeping, the old one goes")
