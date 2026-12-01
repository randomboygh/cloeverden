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
