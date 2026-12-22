extends SceneTree
## Headless unit tests, one file per topic under tests/unit/ (each extends test_case.gd).
## Run: godot --headless --path . --script res://tests/run_tests.gd [-- topic ...]
## Names as arguments run only those files, e.g. `-- body shapes`.

const FILES := ["generation", "decay", "mesher", "body", "shapes", "view", "view_trees", "view_build", "view_sprites", "view_camera", "view_effects", "view_creatures", "sound", "actions", "actions_water", "actions_placed", "actions_doors", "clock", "wildlife", "wildlife_feed", "wildlife_herds", "store", "content", "graph", "bundle_system", "character", "session", "net", "net_requests", "seal", "security", "territory", "plans", "skills", "steps", "quality", "farming", "boat", "properties", "balance", "fences", "signs", "marks", "placed_index", "shader_pairs", "chunk_job", "contact_shadow", "lang", "mod_files", "ui", "editor", "journal", "music", "hives", "wasps", "relocation", "ropes", "finds", "request_fuzz", "sacks"]


## Counts the runtime errors of scripts as failures (audit TEST-8).
const ScriptErrors := preload("res://tests/script_errors.gd")
const Content := preload("res://src/shared/content/content.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const Dice := preload("res://src/shared/game/dice.gd")

## The static state the tests change and put back by hand (audit TEST-2; not the caches the
## code fills by itself, such as Content._parsed or Journal._echo): a file that fails
## before its restore would leave it changed for every later file. The runner keeps each
## value before a file and puts back what the file left changed; when that touched the
## mods' data, the mods are read again. Script -> the static vars kept.
const KEPT := {
	"res://src/shared/content/content.gd": ["strict", "live", "built_parsed", "served_own", "test_mods"],
	"res://src/shared/content/lang.gd": ["code", "watching"],
	"res://src/client/settings.gd": ["path", "testing_unlocked"],
	"res://src/client/view/pixel_view.gd": ["up", "right", "squash", "slope", "box_views"],
	"res://src/shared/log/journal.gd": ["path", "_role", "_scrub"],
	"res://src/client/net/player_key.gd": ["path"],
}
## Where the unit tests write their temporary mods: folders starting with `_`.
const TEMP_MODS := "res://content"


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	var checks := 0
	var failures := 0
	var errors := ScriptErrors.new()
	OS.add_logger(errors)
	_remove_temp_mods()
	Content.test_mods = true
	# A test file left out of FILES would never run: each must be listed.
	for f in DirAccess.get_files_at("res://tests/unit"):
		if f.ends_with("_test.gd") and not f.trim_suffix("_test.gd") in FILES:
			printerr("FAIL: tests/unit/%s is not in FILES of run_tests.gd" % f)
			failures += 1
	for name in FILES:
		if not only.is_empty() and not name in only:
			continue
		var file: GDScript = load("res://tests/unit/%s_test.gd" % name)
		if file == null or not file.can_instantiate():
			printerr("FAIL: tests/unit/%s_test.gd does not load" % name)
			failures += 1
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
			printerr("FAIL: tests/unit/%s_test.gd hit %d script errors (see SCRIPT ERROR above)" % [name, errors.count - errors_before])
			failures += errors.count - errors_before
		_put_back(kept, name)
		tests = null
	OS.remove_logger(errors)
	_remove_temp_mods()
	print("%d checks, %d failed" % [checks, failures])
	quit(1 if failures > 0 else 0)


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
