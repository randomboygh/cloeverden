extends Logger
## Hands the engine's messages and errors to the journal (journal.gd): what `print` and
## `printerr` say from anywhere, the engine's errors and warnings, the scripts' runtime
## errors and the shaders' failures, each with where it happened. It may be called from
## any thread and must neither print nor log anything itself (that would come back here).

## The journal's entry point, Journal._from_engine(level, category, text).
var sink: Callable
## The thread that prints the journal's own entries just now (Journal.add), whose
## messages are already in it: they are not taken again.
var echo_thread := -1


func _log_message(message: String, error: bool) -> void:
	if OS.get_thread_caller_id() == echo_thread:
		return
	var text := message.strip_edges()
	if text != "":
		sink.call("W" if error else "I", "engine", text)


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
	var text := code if rationale == "" else "%s: %s" % [code, rationale]
	# Where: the script's frames when a script is running (push_error, a runtime error),
	# else the engine's source.
	var frames := []
	for bt: ScriptBacktrace in script_backtraces:
		for i in mini(bt.get_frame_count(), 3):
			frames.append("%s %s:%d" % [bt.get_frame_function(i), bt.get_frame_file(i).trim_prefix("res://"), bt.get_frame_line(i)])
		if not frames.is_empty():
			break
	if frames.is_empty():
		frames.append("%s %s:%d" % [function, file, line])
	var cat := "engine"
	if error_type == ERROR_TYPE_SCRIPT:
		cat = "script"
	elif error_type == ERROR_TYPE_SHADER:
		cat = "shader"
	sink.call("W" if error_type == ERROR_TYPE_WARNING else "E", cat, "%s (at %s)" % [text, " < ".join(frames)])
