extends RefCounted
## Asks at the door of a world of this computer (Door) whether somebody plays it: a server without a window, the server
## made in another window of the game, single player there. Asked before the world is opened, since only one may write it;
## `poll` every frame until it is known, `wait` where nothing else goes on. The line stays open for more asks (ApartServer).
##
## Nobody plays a world without a mark (RunMark), or with one that names no door (a phone's, one of a game before this); nor
## one whose door is shut or opened by a stranger, who takes the word for nonsense: the port of a process long dead may be
## another program's now. One who lets in and says nothing is busy when their mark is new (a server making its world), else
## a stranger too.

const Door := preload("res://src/shared/world/door.gd")
const RunMark := preload("res://src/shared/world/run_mark.gd")

enum {ASKING, FREE, TAKEN}

## Seconds a door is given to answer, and a mark cut short, as one is written just now, to become whole.
const WAIT := 3.0
const WRITTEN := 0.5
## Seconds since a mark was written that its writer may be busy for (WorldHold.TOUCH_EVERY, the longest start of a server).
const FRESH := 60.0

var dir := ""
var state := ASKING
## What the one who plays the world says of themselves (Door.card), the mark's word for it when they are busy.
var card := {}
var line: Door.Line
## WAIT and FRESH, less in a test.
var patience := WAIT
var fresh := FRESH
var _since := Time.get_ticks_msec()


func _init(folder: String) -> void:
	dir = folder


func poll() -> int:
	if state != ASKING:
		return state
	var late := (Time.get_ticks_msec() - _since) / 1000.0
	if line == null:
		_look(late)
		return state
	line.stream.poll()
	var status := line.stream.get_status()
	if status == StreamPeerTCP.STATUS_CONNECTED and line.poll():
		var said: Variant = line.take()
		if said != null:
			_known(said if said.get("who") is String else {})
		elif late > patience:
			_busy()
	elif status == StreamPeerTCP.STATUS_CONNECTING:
		if late > patience:
			_busy()
	else:
		_known({})
	return state


## Asks till it is known, everything else standing meanwhile; whether the world is taken.
func wait() -> bool:
	while poll() == ASKING:
		OS.delay_msec(2)
	return state == TAKEN


func close() -> void:
	if line != null:
		line.close()
		line = null


## Reads the mark and goes to the door it names.
func _look(late: float) -> void:
	var mark := RunMark.read(dir)
	if mark.is_empty() and FileAccess.file_exists(dir.path_join(RunMark.FILE)) and late < WRITTEN:
		return
	var word: Variant = mark.get("word")
	var port: Variant = mark.get("port")
	if not word is String or word.length() != Door.WORD or not port is float or port < 1.0 or port > 65535.0:
		_known({})
		return
	if not Door.here(word).is_empty():
		_known(Door.here(word))
		return
	var stream := StreamPeerTCP.new()
	if stream.connect_to_host(Door.HERE, int(port)) != OK:
		_known({})
		return
	line = Door.Line.new(stream, Door.ANSWER_MOST)
	line.known = true
	line.put_bytes(word.to_ascii_buffer())
	line.put({"ask": Door.WHO})


## Whoever plays the world says `what` of themselves, {} for nobody.
func _known(what: Dictionary) -> void:
	card = what
	state = FREE if what.is_empty() else TAKEN
	if state == FREE:
		close()


func _busy() -> void:
	var mark := RunMark.read(dir)
	_known({"who": str(mark.get("who", "")), "busy": true} if RunMark.age(dir) < fresh else {})
	close()
