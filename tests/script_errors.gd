extends Logger
## Counts the runtime errors of scripts. One aborts the function it is in, and the test goes
## on without the checks after it (or, in an awaited function, never reaches its end), so the
## test runners count each as a failure (run_tests.gd, scene_case.gd; audit TEST-8).

var count := 0
var _mutex := Mutex.new()


func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
		_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_SCRIPT:
		_mutex.lock()
		count += 1
		_mutex.unlock()


func _log_message(_message: String, _error: bool) -> void:
	pass
