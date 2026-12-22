extends RefCounted
## The rest of the game's scripts, compiled when the main menu's own scene (start.gd) is first asked for more than the
## menu: together they are some 145 000 lines, most of the seconds of the start, and the menu needs a seventh of that.
## In GROUPS, a frame between two, so the loading screen's strip moves and its cross is heard. Few of them: each load
## reads again what its scripts name of those loaded before (these four take a sixth longer than all at once, seven or
## eleven two fifths and stand still hardly less long, one by one four times as long). Not in a worker thread: static
## variables read the mods' data as they are set, and the menu reads it too.

## Each loads what its scripts name and the groups before it have not brought, the last is the game's scene itself; with
## the share of the time it takes.
const GROUPS := [
	["res://src/shared/game/session.gd", 0.2],
	["res://src/client/net/local_host.gd", 0.06],
	["res://src/client/ui/hud.gd", 0.37],
	["res://src/client/main.gd", 0.37],
]

## The groups loaded, kept here: until the game's scene is made nothing else holds them.
static var _held: Array[Script] = []


static func done() -> bool:
	return _held.size() == GROUPS.size()


## The script the next group is loaded by, "" with none left.
static func next() -> String:
	return "" if done() else GROUPS[_held.size()][0]


## Loads the next group.
static func step() -> void:
	if not done():
		_held.append(load(next()))


## How far it has gone, 0 to 1.
static func fraction() -> float:
	var at := 0.0
	for i in _held.size():
		at += GROUPS[i][1]
	return minf(at, 1.0)
