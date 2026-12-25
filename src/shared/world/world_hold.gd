extends Node
## A world held by this process while it plays it (2ю item 5): its mark (RunMark) and, on a computer, its door (Door), so
## that no other process here opens the world meanwhile (Knock) and writes over what this one saves. A server holds the
## world it plays, its own or made in the game (ServerMain); in single player the game does (SaveGame). Under the tree, so
## the door is answered every frame, the game paused or not.

const RunMark := preload("res://src/shared/world/run_mark.gd")
const Door := preload("res://src/shared/world/door.gd")
const Knock := preload("res://src/shared/world/knock.gd")

## Who holds it (Door.card): a server of its own, the server made in the game, the game itself.
const SERVER := "server"
const HOSTED := "hosted"
const GAME := "game"
## Seconds between two writings of a server's mark (Knock.FRESH); the game, which has frames to keep, writes its own once.
const TOUCH_EVERY := 20.0

var dir := ""
var mark: RunMark
## Null on a phone, whose games do not see each other's files.
var door: Door
var _who := ""
var _clock := 0.0


## Holds the world of folder `folder` as `who`, a game of the version `build`; what is asked at its door besides who that is
## `answer` answers (Door.answer).
func _init(folder: String, who: String, build: String, answer := Callable()) -> void:
	name = "WorldHold"
	process_mode = PROCESS_MODE_ALWAYS
	# Before the server's sockets: what the game tells at the door as it leaves comes before its leaving.
	process_priority = -1
	dir = folder
	_who = who
	var more := {}
	if OS.has_feature("pc"):
		door = Door.new()
		if door.open(who, build):
			door.answer = answer
			more = {"who": who, "port": door.port, "word": door.word}
		else:
			door = null
	mark = RunMark.new(folder)
	mark.begin(build, more)


func _process(delta: float) -> void:
	if door == null:
		return
	door.poll()
	_clock += delta
	if _who == SERVER and _clock >= TOUCH_EVERY:
		_clock = 0.0
		mark.touch()


func _exit_tree() -> void:
	release()


## Whether somebody on this computer plays the world of folder `at` now, this process or another (Knock, all else standing
## meanwhile): then it is not deleted, nor another put in its place. Never on a phone or in a browser.
static func taken(at: String) -> bool:
	if not OS.has_feature("pc"):
		return false
	var knock := Knock.new(at)
	var yes := knock.wait()
	knock.close()
	return yes


## Lets the world go, everything of it written: another process may open it from now on.
func release() -> void:
	if door != null:
		door.close()
		door = null
	mark.end()
