extends RefCounted
## «Обновить мир» (UpdateWorld): a world made before the land the game makes now goes over to it where it stands, by the
## same seed. A save keeps only the chunks that were changed, the generator makes the rest from the seed and the settings,
## so the world is updated by its settings and bundles alone; what must not change under the player is written down first
## (`_marked`): the chunks with things, plots, vessels, tamed animals, buried chests, ice holes and the players in them, and
## RING chunks round those and round the ones changed, as the old settings make them. All else is made anew when it is
## walked to.
##
## The new world is laid out beside the worlds (STAGE) and takes its folder in one move, its world.json written last; the old
## one is not touched till then, and stays when it is `keep`-ed (its folder is another: the settings are in the name).
## An object does one world, a little a `step`, over a generator of the old world (its bundles loaded, WorldGen.saved and
## number_by set), which is of no use to play in after it.

const WorldGen := preload("res://src/shared/world/world_gen.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const WorldOptions := preload("res://src/shared/world/world_options.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const RunMark := preload("res://src/shared/world/run_mark.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const Journal := preload("res://src/shared/log/journal.gd")

## The settings a player picks for their world on «Новый мир»: they stay as they are. All others are how the land is made.
const PICKED := ["size", "water", "mountains", "rivers", "biomes", "caves", "start"]
## Chunks round those kept that are kept too.
const RING := 1
## Added to WorldStore.root: where the new world is laid out.
const STAGE := "_updating"
## What of the old folder does not go along.
const LEFT := [WorldStore.WORLD, WorldStore.BACKUP, WorldStore.SUMMARY, WorldStore.HANDED, RunMark.FILE]
const LEFT_FOLDERS := [WorldStore.BACKUPS, WorldStore.RESTORED]
## Rows of chunks behind the one being made that stay in memory (a chunk's shapes take its neighbours).
const ROWS_KEPT := 3

## The update asked for on the menu, done by the scene that opens the world next (Main.start_world): {"dir", "settings",
## "mods", "keep"}, {} for none.
static var asked := {}
## The key of why the last one was not done, said by the list of worlds once.
static var failed := ""

## The folder of the world updated, and its settings.
var dir := ""
var settings := {}
## The key of what went wrong, "" for nothing.
var error := ""
## Chunks written down as they were.
var kept := 0
var _from := ""
var _keep := true
var _stage := ""
var _gen: WorldGen
var _meta := {}
var _mods: Array = []
var _keys: Array[Vector2i] = []
var _files := PackedStringArray()
var _at := 0
var _job = null
var _done := false


## The settings of a world of `old` settings made by the land of now, `now` (Settings.world_options).
static func newer(old: Dictionary, now: Dictionary) -> Dictionary:
	var out := old.duplicate()
	for k: String in WorldOptions.SETTING_KEYS:
		if not k in PICKED:
			out[k] = maxi(int(old.get(k, 0)), int(now.get(k, 0)))
	return out


## The bundles of the land and its life that a world with `mods` lacks of those switched on for new worlds (`on`), of the
## mods it plays with.
static func new_bundles(mods: Array, on: Array) -> Array:
	var have := Mods.expand(mods)
	var theirs := {}
	for b: String in have:
		theirs[Mods.mod_of(b)] = true
	return on.filter(func(b: String) -> bool: return theirs.has(Mods.mod_of(b)) and not b in have and not Mods.additive(b))


## Begins to update the world of folder `from` and world.json `meta` to `now` settings (`newer`) with the bundles `add`
## (new_bundles) besides its own, by its generator `gen`; with `keep` the old one stays.
func _init(gen: WorldGen, from: String, meta: Dictionary, now: Dictionary, add: Array, keep: bool) -> void:
	_gen = gen
	_from = from
	_meta = meta.duplicate()
	_keep = keep
	settings = now
	dir = WorldStore.world_dir(int(meta.seed), now)
	_stage = WorldStore.root + STAGE
	WorldStore.erase_dir(_stage)
	if WorldStore.new(dir).exists():
		error = "[update_world_there_already]"
		return
	var theirs := Mods.of_world(meta)
	_mods = Mods.resolve(theirs + add, theirs).order
	# What nature let fall and what was gathered goes back onto the chunks as they are made.
	_gen.world.lights_from_list(meta.get("nature"))
	var changed := {}
	for f in DirAccess.get_files_at(from + "/chunks") if DirAccess.dir_exists_absolute(from + "/chunks") else PackedStringArray():
		var p := f.get_basename().split("_")
		if f.ends_with(".bin") and p.size() == 2 and p[0].is_valid_int() and p[1].is_valid_int():
			changed[Vector2i(int(p[0]), int(p[1]))] = true
	var marked := _marked()
	marked.merge(changed)
	var wanted := {}
	for key: Vector2i in marked:
		for dz in range(-RING, RING + 1):
			for dx in range(-RING, RING + 1):
				var k := key + Vector2i(dx, dz)
				if not changed.has(k):
					wanted[k] = true
	_keys.assign(wanted.keys())
	_keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y if a.y != b.y else a.x < b.x)
	_list_files("")


## Does the next of the work for about `us` microseconds; true once over: well with no `error`.
func step(us: int) -> bool:
	var until := Time.get_ticks_usec() + us
	while error == "" and not _done and Time.get_ticks_usec() < until:
		if kept < _keys.size():
			_make()
		elif _at < _files.size():
			_copy(_files[_at])
			_at += 1
		else:
			_finish()
	if error != "":
		drop()
	return error != "" or _done


## How far it is, 0..100.
func percent() -> int:
	return 100 * (kept + _at) / maxi(1, _keys.size() + _files.size())


## Leaves off: the new world laid out so far goes, the old one is as it was.
func drop() -> void:
	WorldStore.erase_dir(_stage)


## The old world goes, unless it is to stay: once the new one is in its place and whoever played the old let it go.
func leave_old() -> void:
	if _done and not _keep:
		WorldStore.erase_dir(_from)


## A step of the chunk under way, or the chunk written once it is made.
func _make() -> void:
	var key := _keys[kept]
	if _job != null:
		if _gen.step(_job, 8):
			_job = null
		return
	var need := _gen.needed(key)
	if not need.is_empty():
		_job = _gen.start(need[0], need[1])
		if _job == null:
			error = "[update_world_failed]"
		return
	if not _write(WorldStore.chunk_path_at(_stage, key), _gen.pack(key)):
		return
	_gen.world.nature.erase(key)
	kept += 1
	if kept < _keys.size() and _keys[kept].y != key.y:
		_forget(_keys[kept].y - ROWS_KEPT)


## Lets go of the chunks north of row `row`: they are not needed any more.
func _forget(row: int) -> void:
	for k: Vector2i in _gen.stages.keys():
		if k.y < row:
			var c: WorldData.Chunk = _gen.world.chunks.get(k)
			if c != null:
				c.edited = false
			_gen.forget(k)


func _write(path: String, d: Dictionary) -> bool:
	if WorldStore.write_bytes_beside(path, var_to_bytes(d)) and DirAccess.rename_absolute(path + ".tmp", path) == OK:
		return true
	error = "[update_world_failed]"
	return false


func _list_files(under: String) -> void:
	for f in DirAccess.get_files_at(_from + "/" + under):
		if not under + f in LEFT and not f.ends_with(".tmp"):
			_files.append(under + f)
	for d in DirAccess.get_directories_at(_from + "/" + under):
		if not under + d in LEFT_FOLDERS:
			_list_files(under + d + "/")


func _copy(file: String) -> void:
	var to := _stage + "/" + file
	DirAccess.make_dir_recursive_absolute(to.get_base_dir())
	if DirAccess.copy_absolute(_from + "/" + file, to) != OK:
		error = "[update_world_failed]"


## world.json, and the new world into its place.
func _finish() -> void:
	_meta.settings = settings
	_meta.mods = _mods
	_meta.known = Mods.all()
	_meta.numberings = _gen.numberings
	# What lies on the land that is made anew is not where it lay.
	_meta.nature = []
	var start: Array = _gen.start_to_saved()
	if not start.is_empty():
		_meta.spawn = start
	if not WorldStore.write_json_at(_stage + "/" + WorldStore.WORLD, _meta):
		error = "[update_world_failed]"
		return
	# A folder there with no world in it.
	WorldStore.erase_dir(dir)
	if DirAccess.rename_absolute(_stage, dir) != OK:
		error = "[update_world_failed]"
		return
	_done = true
	Journal.info("world", "world %s updated to %s: %d chunks kept as they were, %d files, %d bundles; the old one %s" % [_from, dir,
		kept, _files.size(), _mods.size(), "stays" if _keep else "is gone"], true)


# --- What is not to change ------------------------------------------------------------------------

## The chunks (as keys) that hold what the world's save names by its place.
func _marked() -> Dictionary:
	var out := {}
	for e: Variant in _list(_meta.get("placed")):
		if e is Dictionary:
			_mark(out, e.get("cell"), 1.0)
	for e: Variant in _list(_meta.get("plans")):
		var cell: Variant = Plans.cell_of(e[0] if e is Array and not e.is_empty() else (e.get("cell") if e is Dictionary else null))
		if cell is Vector3i:
			out[WorldData.chunk_key(cell.x, cell.z)] = true
	if _meta.get("meteorites") is Dictionary:
		for e: Variant in _list(_meta.meteorites.get("falls")):
			if e is Dictionary and e.get("at") is Array and e.at.size() == 2:
				_mark(out, [e.at[0], 0, e.at[1]], 1.0)
	var land: Variant = _meta.get("territory")
	if land is Dictionary:
		for c: Variant in _list(land.get("claims")):
			if c is Dictionary:
				_mark(out, c.get("center"), 1.0)
		for s: Variant in _list(land.get("squares")):
			if s is Array and s.size() >= 2:
				_mark(out, [s[0], 0, s[1]], Territory.SQUARE)
	for e: Variant in _list(_meta.get("tame")) + _list(_meta.get("vessels")):
		if e is Dictionary:
			_mark(out, e.get("at"), 1.0 / WorldData.CELL)
			_mark(out, e.get("stay"), 1.0 / WorldData.CELL)
	for e: Variant in _list(_meta.get("buried")) + _list(_meta.get("ice_holes")):
		if e is Array and e.size() >= 2:
			_mark(out, [e[0], 0, e[1]], 1.0)
	if _meta.get("drawings") is Dictionary:
		for c: Variant in _list(_meta.drawings.get("chunks")):
			if c is Array and c.size() >= 2:
				_mark(out, [c[0], 0, c[1]], WorldData.CHUNK)
	_mark(out, _gen.start_to_saved(), 1.0)
	var players := _from + "/" + WorldStore.PLAYERS
	for f in DirAccess.get_files_at(players) if DirAccess.dir_exists_absolute(players) else PackedStringArray():
		if f.ends_with(".json"):
			_mark(out, WorldStore.read_json_at(players + "/" + f).get("position"), 1.0 / WorldData.CELL)
	return out


static func _list(v: Variant) -> Array:
	return v if v is Array else []


## The chunk of place `at` ([x, y, z], `scale` cells each) into `out`, when it is one.
static func _mark(out: Dictionary, at: Variant, scale: float) -> void:
	if at is Array and at.size() == 3 and (at[0] is float or at[0] is int) and (at[2] is float or at[2] is int):
		out[WorldData.chunk_key(floori(at[0] * scale), floori(at[2] * scale))] = true
