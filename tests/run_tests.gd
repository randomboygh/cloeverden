extends SceneTree
## Headless unit tests, one file per topic in the folders of tests/unit/ (each extends test_case.gd); a topic is asked for
## by its name alone, whatever folder it lies in.
## Run: godot --headless --path . --script res://tests/run_tests.gd [-- topic ...]
## Names as arguments run only those files, e.g. `-- body shapes`; `-- --part world` and
## `-- --part game` run the two parts of the whole that tests/run_all.sh plays side by side.

const FILES := ["generation", "river_net", "decay", "mesher", "wood_shade", "tree_sizes", "body", "shapes", "view", "view_trees", "crown_room", "view_build", "view_sprites", "view_camera", "view_effects", "view_creatures", "voxel_contour", "sound", "actions", "actions_water", "actions_placed", "actions_doors", "clock", "whirls", "wildlife", "wildlife_feed", "wildlife_herds", "yard", "yard_flock", "yard_sheep", "yard_cow", "yard_goat", "yard_view", "bonds", "raven", "dog", "drive", "pig", "store", "content", "graph", "bundle_system", "character", "looks_board", "session", "away_work", "net", "net_requests", "far_world", "map_keeper", "deposits", "known_biomes", "seal", "character_code", "own_characters", "security", "territory", "peace", "fight_log", "hidden", "plans", "skills", "steps", "first_day", "book_hint", "message_log", "quality", "farming", "boat", "properties", "balance", "fences", "mosaic", "signs", "marks", "placed_index", "shader_pairs", "chunk_job", "contact_shadow", "ground_shift", "lang", "mod_files", "ui", "server_rules", "editor", "journal", "music", "hives", "wasps", "relocation", "ropes", "zips", "finds", "volcanic", "northern", "request_fuzz", "sacks", "rooms", "phenomena", "sight", "duel_bot", "fire_arrow", "snowball", "shield", "cards", "album", "specimens", "aquarium", "report", "store_types", "autopilot", "work_lock", "walks", "measure", "camps", "thanks", "board_games", "card_games", "poker", "card_bots", "board_bots"]

## The files of the part `world`: the land, its meshes, the bodies and trees in it, the picture and
## its sounds, and the editor for the balance of time. The part `game` is every other file, so a new one is in it until named here. The two
## are even by time (docs/testing/CI_PIPELINE.md, «Time»): each file prints its seconds, and
## run_all.sh warns of a part past 3/4 of its limit.
const WORLD := ["generation", "river_net", "decay", "mesher", "wood_shade", "tree_sizes", "body", "shapes", "store", "chunk_job", "contact_shadow", "ground_shift", "things_shade", "glow_skin", "shader_pairs", "view", "view_trees", "crown_room", "view_build", "view_sprites", "view_camera", "view_effects", "view_creatures", "voxel_contour", "sound", "editor"]
const PARTS := ["world", "game"]

## Counts the runtime errors of scripts as failures (audit TEST-8).
const ScriptErrors := preload("res://tests/script_errors.gd")
const Content := preload("res://src/shared/content/content.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The static state the tests change and put back by hand (audit TEST-2; not the caches the
## code fills by itself, such as Content._parsed or Journal._echo): a file that fails
## before its restore would leave it changed for every later file. The runner keeps each
## value before a file and puts back what the file left changed; when that touched the
## mods' data, the mods are read again. Script -> the static vars kept.
const KEPT := {
	"res://src/shared/content/content.gd": ["strict", "live", "built_parsed", "served_own", "test_mods"],
	"res://src/shared/content/lang.gd": ["code", "watching"],
	"res://src/shared/content/units.gd": ["imperial"],
	"res://src/client/common/measure.gd": ["half_day", "dates"],
	"res://src/client/ui/settings/settings.gd": ["path", "testing_unlocked"],
	"res://src/client/ui/settings/main_options.gd": ["all"],
	"res://src/client/common/pixel_view.gd": ["up", "right", "squash", "slope", "box_views"],
	"res://src/client/view/models/voxel_contour.gd": ["on"],
	"res://src/shared/log/journal.gd": ["path", "_role", "_scrub"],
	"res://src/client/net/player_key.gd": ["path"],
	"res://src/client/map_keeper.gd": ["root"],
	"res://src/client/game/known_biomes.gd": ["path"],
	"res://src/shared/world/world_store.gd": ["root"],
	"res://src/shared/world/server_note.gd": ["path"],
	"res://src/client/net/apart_server.gd": ["one"],
}
## Where the unit tests write their temporary mods: folders starting with `_`.
const TEMP_MODS := "res://content"

var failures := 0
var _found := {}


func _init() -> void:
	var checks := 0
	var errors := ScriptErrors.new()
	OS.add_logger(errors)
	_remove_temp_mods()
	Content.test_mods = true
	for name: String in _asked():
		var path: String = _unit_files()[name]
		var file: GDScript = load(path)
		if file == null or not file.can_instantiate():
			_fail("%s does not load" % path.trim_prefix("res://"))
			continue
		var kept := _keep()
		# The same rolls on every run and machine, and whatever files run before (audit TEST-4).
		Dice.reseed(hash(name))
		seed(hash(name))
		var tests = file.new()
		var errors_before := errors.count
		var started := Time.get_ticks_msec()
		tests.run()
		checks += tests.checks
		failures += tests.failures
		# What each file costs, so a slow one is seen (docs/testing/TEST_COVERAGE.md).
		print("%s: %d checks, %d failed, %.1f s" % [name, tests.checks, tests.failures, (Time.get_ticks_msec() - started) / 1000.0])
		if errors.count > errors_before:
			printerr("FAIL: %s hit %d script errors (see SCRIPT ERROR above)" % [path.trim_prefix("res://"), errors.count - errors_before])
			failures += errors.count - errors_before
		_put_back(kept, name)
		tests = null
	OS.remove_logger(errors)
	_remove_temp_mods()
	print("%d checks, %d failed" % [checks, failures])
	quit(1 if failures > 0 else 0)


func _fail(what: String) -> void:
	failures += 1
	printerr("FAIL: " + what)


## The test files by topic: name -> path, from every folder of tests/unit/ in the order of the names.
func _unit_files() -> Dictionary:
	if _found.is_empty():
		var paths := {}
		for dir in DirAccess.get_directories_at("res://tests/unit"):
			for f in DirAccess.get_files_at("res://tests/unit/" + dir):
				if f.ends_with("_test.gd"):
					var name := f.trim_suffix("_test.gd")
					if paths.has(name):
						_fail("two unit tests are called `%s`: %s and tests/unit/%s" % [name, paths[name], dir])
					paths[name] = "res://tests/unit/%s/%s" % [dir, f]
		var names := paths.keys()
		names.sort()
		for name: String in names:
			_found[name] = paths[name]
	return _found


## The files the arguments ask for, in the order of FILES, then those of the folder it does not name: the topics
## named, one of PARTS (`--part world`), or all of them. A name that is neither fails the run, which would pass
## with nothing checked.
func _asked() -> Array:
	var args := Array(OS.get_cmdline_user_args())
	var files := FILES.duplicate()
	for name: String in _unit_files():
		if not name in FILES:
			files.append(name)
	for name: String in FILES:
		if not _unit_files().has(name):
			_fail("FILES of run_tests.gd names `%s`, which is no file of tests/unit" % name)
			files.erase(name)
	for name in WORLD:
		if not name in files:
			_fail("WORLD of run_tests.gd names `%s`, which is no file of tests/unit" % name)
	var at := args.find("--part")
	if at >= 0:
		var part: String = args[at + 1] if at + 1 < args.size() else ""
		if not part in PARTS:
			_fail("--part is one of %s, not `%s`" % [PARTS, part])
			return []
		files = files.filter(func(name: String) -> bool: return (name in WORLD) == (part == "world"))
		args = args.slice(0, at) + args.slice(at + 2)
	# The others with `--` are the game's own (`--no-threads`).
	var topics := args.filter(func(a: String) -> bool: return not a.begins_with("--"))
	for name: String in topics:
		if not name in files:
			_fail("no unit tests `%s` to run (tests/unit/)" % name)
	return files if topics.is_empty() else files.filter(func(name: String) -> bool: return name in topics)


## The values of KEPT now: [script, var, value] each.
func _keep() -> Array:
	var out := []
	for path: String in KEPT:
		var script: Script = load(path)
		for v: String in KEPT[path]:
			out.append([script, v, script.get(v)])
	return out


## Puts back what test file `name` left changed and reads the mods again when that touched them.
func _put_back(kept: Array, name: String) -> void:
	var changed: Array[String] = []
	var content := false
	for k: Array in kept:
		var now = k[0].get(k[1])
		var same: bool = typeof(now) == typeof(k[2]) and (is_equal_approx(now, k[2]) if now is float
			else now.is_equal_approx(k[2]) if now is Vector2 else str(now) == str(k[2]) if now is Array
			else now == k[2])
		if same:
			continue
		changed.append("%s.%s (%s, was %s)" % [k[0].resource_path.get_file().get_basename(), k[1], now, k[2]])
		if k[1] == "served_own" and k[2]:
			Content.serve({})
		k[0].set(k[1], k[2])
		content = content or k[0] == Content
	# No language in use, yet its table is still in the TranslationServer: every later file
	# would speak it, and the engine would crash on its way out (Lang.drop).
	if Lang.code == "" and Lang._table != null:
		changed.append("the table of a language")
		Lang.drop()
	var left := DirAccess.get_directories_at(TEMP_MODS)
	for d in left:
		if d.begins_with("_"):
			changed.append("content/%s" % d)
			content = true
	if changed.is_empty():
		return
	# Not a failure by itself: the file's own checks say what went wrong before its restore.
	print("%s: left %s changed, put back" % [name, ", ".join(changed)])
	_remove_temp_mods()
	if content:
		Mods.rescan()


## Removes the temporary mods (content/_*), left by a test that failed before its clean-up.
func _remove_temp_mods() -> void:
	for d in DirAccess.get_directories_at(TEMP_MODS):
		if d.begins_with("_"):
			_remove("%s/%s" % [TEMP_MODS, d])


func _remove(dir: String) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_remove("%s/%s" % [dir, sub])
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute("%s/%s" % [dir, f])
	DirAccess.remove_absolute(dir)
