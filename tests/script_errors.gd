extends Logger
## Counts the runtime errors of scripts. One aborts the function it is in, and the test goes
## on without the checks after it (or, in an awaited function, never reaches its end), so the
## test runners count each as a failure (run_tests.gd, scene_case.gd; audit TEST-8).

var count := 0
## What the engine's own errors said, no failure by themselves: a test that must bring none of a kind looks for it here.
var engine := PackedStringArray()
## Where the scripts' errors came from ("<function> (<file>:<line>): <error>") and how many times (places).
var _places := {}
var _mutex := Mutex.new()


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	_mutex.lock()
	if error_type == ERROR_TYPE_SCRIPT:
		count += 1
		var place := "%s (%s:%d): %s" % [function, file, line, code]
		_places[place] = _places.get(place, 0) + 1
	elif error_type == ERROR_TYPE_ERROR:
		engine.append(rationale if rationale != "" else code)
	_mutex.unlock()


## Place of an error → how many came from it, a copy: an error may come from any thread.
func places() -> Dictionary:
	_mutex.lock()
	var out := _places.duplicate()
	_mutex.unlock()
	return out


func _log_message(_message: String, _error: bool) -> void:
	pass
