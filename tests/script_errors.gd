extends Logger
## Counts the runtime errors of scripts. One aborts the function it is in, and the test goes
## on without the checks after it (or, in an awaited function, never reaches its end), so the
## test runners count each as a failure (run_tests.gd, scene_case.gd; audit TEST-8).

var count := 0
## What the engine's own errors said, no failure by themselves: a test that must bring none of a kind looks for it here.
var engine := PackedStringArray()
var _mutex := Mutex.new()


func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	_mutex.lock()
	if error_type == ERROR_TYPE_SCRIPT:
		count += 1
	elif error_type == ERROR_TYPE_ERROR:
		engine.append(rationale if rationale != "" else code)
	_mutex.unlock()


func _log_message(_message: String, _error: bool) -> void:
	pass
