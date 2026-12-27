extends SceneTree
## The base of the scene tests (frame_test, save_test, server_test, progress_test): the
## count of checks, the runtime errors of scripts counted as failures, and a watchdog
## (audit TEST-8). Each test ends with `_finish()`, never a bare `quit()`.
##
## A runtime error aborts only the function it is in. In the awaited `_run` of a scene test
## that function is the whole run: `_finish()` is never reached and Godot would wait for the
## runner's timeout. So once a script error is logged and no check comes for STALL seconds,
## the watchdog quits with 1. Every error also counts as a failure at `_finish()`, so a run
## by hand (`timeout 300 godot … | tail -30`) shows it in the exit code and the last line.

const ScriptErrors := preload("res://tests/script_errors.gd")
const SettingsFile := preload("res://src/client/ui/settings/settings.gd")
const BookMarks := preload("res://src/client/ui/book/book_marks.gd")
const KnownBiomes := preload("res://src/client/game/known_biomes.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Dice := preload("res://src/shared/game/dice.gd")
## Seconds without a new check after a script error before the run is given up.
const STALL := 30.0

var checks := 0
var failures := 0
var _errors: ScriptErrors
var _errors_seen := 0
var _checks_at_error := 0
var _error_ms := 0
var _finished := false


func _init() -> void:
	_errors = ScriptErrors.new()
	OS.add_logger(_errors)


func _check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: " + what)


## What every scene test starts with: no sleep between frames (without a screen the engine
## sleeps 6.9 ms a frame), its own settings file, marks of the knowledge book and known biomes apart from the
## game's and the tools' (shot.gd saves some) and from an earlier run's, in Russian, and every
## text shown checked for its English (Lang.seen).
func _test_settings() -> void:
	_seed_rolls()
	OS.low_processor_usage_mode_sleep_usec = 0
	SettingsFile.path = "user://test_settings.cfg"
	SettingsFile.language_override = "ru"
	Lang.watching = true
	DirAccess.remove_absolute(SettingsFile.path)
	# The copy a save keeps beside it is read in its place: it would bring the last run's settings back.
	DirAccess.remove_absolute(SettingsFile.path + ".bak")
	BookMarks.path = "user://test_book.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BookMarks.path))
	KnownBiomes.path = "user://test_biomes.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KnownBiomes.path))


## The same rolls on every run and machine (audit TEST-104): the dice and the global
## generator are seeded by the test's file name, so a world that is unlucky once is unlucky
## on the PR too, and a red main repeats by seed. `TEST_SEED=<n>` tries another seed; the
## seed is printed.
func _seed_rolls() -> void:
	var seeded := hash(get_script().resource_path.get_file())
	var env := OS.get_environment("TEST_SEED")
	if env.is_valid_int():
		seeded = env.to_int()
	Dice.reseed(seeded)
	seed(seeded)
	print("test seed: %d (TEST_SEED=<n> to try another)" % seeded)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## Waits `ms` by the clock (not by frames: in CI the frames are very fast).
func _wait_ms(ms: int) -> void:
	var end := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < end:
		await process_frame


## The watchdog: called by the engine every frame of the run.
func _process(_delta: float) -> bool:
	if _finished:
		return false
	if _errors.count > _errors_seen:
		_errors_seen = _errors.count
		_checks_at_error = checks
		_error_ms = Time.get_ticks_msec()
	elif _error_ms > 0 and checks == _checks_at_error and Time.get_ticks_msec() - _error_ms > STALL * 1000.0:
		printerr("FAIL: no check for %.0f s after a script error (see SCRIPT ERROR above): the run is stuck" % STALL)
		failures += 1
		_finish()
	elif checks > _checks_at_error:
		_error_ms = 0
	return false


## The engine is at its end: before _finish() only when the game quit under the test, with all that was still to check.
func _finalize() -> void:
	if not _finished:
		printerr("FAIL: the game quit before the test had come to its end")
		quit(1)


## Prints the counts and quits, 1 if a check failed or a script hit a runtime error.
func _finish(label := "") -> void:
	if _finished:
		return
	_finished = true
	if _errors.count > 0:
		printerr("FAIL: %d script errors (see SCRIPT ERROR above)" % _errors.count)
		failures += _errors.count
	print("%s%d checks, %d failed" % [label + ": " if label != "" else "", checks, failures])
	OS.remove_logger(_errors)
	quit(1 if failures > 0 else 0)
