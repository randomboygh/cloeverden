extends "res://src/client/input/pilot/pilot_base.gd"
## The second part of the autopilot: what it shows of itself. Its thoughts, one line at a time (_think; the panel PilotPanel tells them),
## and the bag's window, opened for what is done in it, as a player opens it: a thing is made on the craft tab before one's eyes,
## a slot is chosen before it is eaten, put on or thrown away.

## How many thoughts are kept, and how long the same one is not said again, ms.
const THOUGHTS := 30
const SAID_MS := 25000
## How long the window stands open before the hand does its work in it, and after it, seconds.
const LOOKS := 0.8
const LINGERS := 0.9

## What it thought, the last one last: [a key of the language, what is put into it: item ids, keys, numbers; metres as a float].
var thoughts: Array = []
## The newcomer's hint it follows (FirstDay): [its number, of how many, its title], [] for none.
var hint: Array = []
## The recipe the present aim is come by through, "" for none, and the aims after it.
var way := ""
var later: Array = []
var _said := {}
## The bag's window was opened by the autopilot, and how long it still stands open, seconds of play.
var _bag_mine := false
var _bag_for := 0.0


## Says thought `key` with `args`, once in a while.
func _think(key: String, args := []) -> void:
	var line := [key, args]
	# (The same told of with other numbers is the same.)
	var told := key + str(args.filter(func(v: Variant) -> bool: return v is String))
	if int(_said.get(told, 0)) > Time.get_ticks_msec():
		return
	_said[told] = Time.get_ticks_msec() + SAID_MS
	thoughts.append(line)
	if thoughts.size() > THOUGHTS:
		thoughts.pop_front()
	Journal.info("game", "autopilot thinks: %s %s" % line, true)
	changed.emit()


func _forget_thoughts() -> void:
	thoughts = []
	hint = []
	way = ""
	later = []
	_said = {}


func _bag_window():
	return game.hud.bag


## Opens the bag's window on `tab`, slot `slot` of the bag chosen: true when it was not open so and the eye is to be given a moment
## (LOOKS). A window the player has open is left as it is.
func _opens_bag(tab: String, slot := -1) -> bool:
	var bag = _bag_window()
	_bag_for = LINGERS
	var fresh: bool = not bag.visible
	if fresh:
		game.hud.toggle_bag()
		_bag_mine = true
		bag.show_tab(tab)
	if not _bag_mine:
		return false
	_bag_for += LOOKS
	if slot >= 0 and tab == "bag":
		fresh = bag.point_at(slot) or fresh
	if fresh:
		_wait = LOOKS
	return fresh


## The craft tab open on recipe `id`.
func _opens_craft(id: String) -> void:
	if _opens_bag("craft") or _bag_mine:
		game.hud.open_craft_at(id)
		_wait = LOOKS


## The window stays open a while more, if it is the autopilot's.
func _opens_bag_on() -> void:
	_bag_for = LINGERS


func _rethinks(why: String) -> void:
	_think("[pilot_th_no_way]" if why.begins_with("no way there") else "[pilot_th_vain]")


## Closes the window the autopilot opened, once its time is over (`delta` seconds of it gone by; `at_once`: now).
func _shuts_bag(at_once := false, delta := 0.0) -> void:
	_bag_for -= delta
	if not _bag_mine or not at_once and _bag_for > 0.0:
		return
	_bag_mine = false
	if game.hud.bag_open():
		game.hud.toggle_bag()
