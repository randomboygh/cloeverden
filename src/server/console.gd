extends RefCounted
## The terminal of a server run headless (plan/architecture/server.md, «Терминал»): a
## thread reads the standard input, since a read blocks, and `lines()` gives the lines
## that came in, for the server's commands (Server.command). The thread ends when the
## input ends (a pipe closed) or after a line that stops the server (STOP), when it can
## be joined; a server stopped another way quits with the thread still in its read, and
## the engine notes the thread was not joined (harmless at exit).

## The command that stops the server, after which the thread ends.
const STOP := "stop"
## Bytes read at a time. A read ends with the line typed on Windows alone: elsewhere it waits till it has them all, so
## there it is one, or a command would be done 4096 letters later.
const BUFFER := 4096

var _thread: Thread
var _mutex := Mutex.new()
var _lines: PackedStringArray = []
var _rest := PackedByteArray()
var _over := false


## Starts reading the input.
func start() -> void:
	_thread = Thread.new()
	_thread.start(_read)


## The lines that came in since the last call, without their line ends.
func lines() -> PackedStringArray:
	_mutex.lock()
	var out := _lines
	_lines = PackedStringArray()
	_mutex.unlock()
	return out


## Joins the thread if it is done; true when it was, or there is none.
func stop() -> bool:
	if _thread == null:
		return true
	if not _over:
		return false
	_thread.wait_to_finish()
	_thread = null
	return true


func _read() -> void:
	var most := BUFFER if OS.has_feature("windows") else 1
	while true:
		var got := OS.read_buffer_from_stdin(most)
		if got.is_empty() or _take(got):
			break
	_over = true


## Takes the bytes `got` of the input and keeps the lines they end; true when one of them stops the server.
func _take(got: PackedByteArray) -> bool:
	# On Windows the engine gives all it made room for: the line, then zeros.
	var over := got.find(0)
	_rest.append_array(got if over < 0 else got.slice(0, over))
	var stopped := false
	var end := _rest.find(10)
	while end >= 0:
		var line := _rest.slice(0, end).get_string_from_utf8().strip_edges()
		_rest = _rest.slice(end + 1)
		end = _rest.find(10)
		if line == "":
			continue
		_mutex.lock()
		_lines.append(line)
		_mutex.unlock()
		stopped = stopped or line == STOP
	return stopped
