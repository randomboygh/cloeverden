extends RefCounted
## A finger, or a button of the mouse, pressed on something that has a menu: a thing set down, one lying on the ground, a boat
## (Gathering.target_at), a tame animal, another player (`begin_on`). What a tap on it does is done as the press lifts over it,
## as a button of the interface does: opened at the press, the bag had the rest of the touch, its list kept the finger (no glide
## to the chest, DragScroll.glide_to) and the slot under it was picked on the lift (the user's report of 2026-11-27). A far
## thing is walked to then (FarTap). Held still on it for Press.HOLD_MS, whatever the hand holds, the press opens its menu, all
## that can be done with it (ThingMenu, AnimalMenu, PersonMenu; decision 293 and the user's pick of 2026-12-29), the finger
## going on to a row of it, and the lift does nothing else. Slid off a thing near, the press does nothing as it lifts; off a
## far one it goes over to what is under the finger by then (FarTap.go: the ground there is walked to and followed).
## Only out of the modes: in the build mode a press takes the thing and drags it (BuildMode.start_stroke). A tree, a bush, the
## ground and a wild animal have none: a press on them is work that goes on while it is held. `game` is the Main node; Controls
## hands it the events and the frames.

const Press := preload("res://src/client/common/press.gd")

var game
## The thing pressed, {} for none, and what the lift does with it (called with the thing; not valid: a far one is walked to).
var target := {}
var _does := Callable()
## How far it was looked for, world units (Gathering.target_at; 0 the hands' reach).
var _most := 0.0
## Looks for what has no place in Gathering.target_at again: (screen point) -> {"animal"} or {"person"} as `target`, {}.
var _find := Callable()
var _button := 0
var _pos := Vector2.ZERO
## Since when the finger rests on it (msec), and whether it moved since it was looked at.
var _since := 0
var _moved := false


func _init(g) -> void:
	game = g


## A press of mouse `button` at screen point `pos` on `thing` (Gathering.target_at, looked for as far as `most`): `does` it as
## it lifts.
func begin(thing: Dictionary, button: int, pos: Vector2, does := Callable(), most := 0.0) -> void:
	target = thing
	_does = does
	_most = most
	_button = button
	_pos = pos
	_since = Time.get_ticks_msec()
	_moved = false
	_find = Callable()
	Press.begin(self, pos)


## A press on an animal or a player: `find` (screen point) gives {"animal": it} or {"person": [id, name]} under the finger.
func begin_on(what: Dictionary, button: int, pos: Vector2, find: Callable, does: Callable) -> void:
	begin(what, button, pos, does)
	_find = find


## The press came from one held `ms` already (the first-person view waits for a swipe first, LookSwipe).
func held_since(ms: int) -> void:
	_since = ms


## The press does nothing any more: a second finger turns the camera, a mode begins (Controls.cancel_stroke).
func drop() -> void:
	target = {}
	Press.end(self)


## The moves and the lift of the press, wherever they come (Controls.input, before the interface).
func input(event: InputEvent) -> void:
	if target.is_empty():
		return
	if event is InputEventMouseMotion:
		var c = game.controls
		# While a finger is down only its own motion counts (Controls.unhandled_input).
		if event.position != _pos and (c.fingers.is_empty() or event.device == InputEvent.DEVICE_ID_EMULATION):
			_pos = event.position
			_moved = true
			Press.move(self, _pos)
	elif event is InputEventMouseButton:
		if event.pressed:
			# A new press forgets one whose lift was lost.
			drop()
		elif event.button_index == _button:
			_lift(event.position)


## Each frame (Controls.update): the finger slid off the thing, or rested on it long enough.
func update() -> void:
	if target.is_empty():
		return
	if not _counts():
		drop()
		return
	var c = game.controls
	var now := Time.get_ticks_msec()
	if _moved:
		_moved = false
		if _under().is_empty():
			_since = now
			Press.begin(self, _pos)
			if _most > 0.0:
				drop()
				c.far_tap.go(_pos, _button)
				return
	if not c.held_on_world(_button):
		# A second finger, or a jump: the lift still counts, but the finger does not rest.
		_since = now
		Press.begin(self, _pos)
	elif now - _since >= Press.HOLD_MS:
		# Looked for once more: the view may have moved under the finger.
		var thing := _under()
		drop()
		if not thing.is_empty():
			_open(thing)


## The menu of `thing` opens under the finger, which goes on to a row of it.
func _open(thing: Dictionary) -> void:
	Press.done(self, game)
	var c = game.controls
	var finger: int = c.fingers.keys()[0] if not c.fingers.is_empty() else Press.MOUSE
	if thing.has("animal"):
		game.hud.show_beast(thing.animal, _pos, finger)
	elif thing.has("person"):
		game.hud.show_person(thing.person[0], thing.person[1], _pos, finger)
	else:
		game.hud.show_thing(thing, _pos, finger)


## Lifted at `pos`: the thing acts if it is under the finger still.
func _lift(pos: Vector2) -> void:
	_pos = pos
	var thing := _under() if _counts() else {}
	var does := _does
	drop()
	if thing.is_empty():
		return
	if does.is_valid():
		does.call(thing)
	elif _most > 0.0:
		var c = game.controls
		c.far_tap.go(pos, _button, true)


## Whether the press still counts: nothing has changed the hands' mode meanwhile, and no window lies under the finger.
func _counts() -> bool:
	return game.world != null and not game.character.is_dead() and not game.controls.mode().on and not game.hud.covers(_pos)


## The thing pressed as it is under the finger now, {} when it is not there.
func _under() -> Dictionary:
	if _find.is_valid():
		var there: Dictionary = _find.call(_pos)
		if target.has("animal"):
			return there if there.has("animal") and is_same(there.animal, target.animal) else {}
		if target.has("vessel"):
			return there
		return there if there.has("person") and there.person[0] == target.person[0] else {}
	var thing: Dictionary = game.gathering.target_at(_pos, _most)
	return thing if game.gathering.same(target, thing) else {}
