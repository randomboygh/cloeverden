extends "res://src/client/input/controls_tip.gd"
## Input: keys, mouse and touch, and what they ask of the world (plan/design/ui.md,
## "Работа с ячейками"; plan/design/character.md, "Взаимодействие с миром"). Each hand
## holds any item of the bag or nothing (`hands`), and one of them is in use (`active`);
## blocks and parts of a house are built only in the build mode (BuildMode, `game.build`),
## whose strokes draw the blueprint's ghost and whose action button builds it; this
## keeps those strokes as it keeps the others. With a mouse the left button works with the left
## hand and the right button with the right one; a tap on a touch screen, the action
## button and F work with the hand in use. Both keep working while the button or finger
## is held: digging swings again at the cell under it as fast as the tool swings. What
## the hands do to the world (dig, chop, mow, gather, plant,
## the action button's work in front) is decided by the rules in WorldActions; here the
## swing waits and plays, a workbench or a campfire is set down (Props) and food eaten
## (Character). Also opening the bag, moving the cut and the playtest keys. Touch and
## mouse switch the interface layout. `game` is the Main node that owns the scene.
## A chain of parts by topic: controls_base ← _aim ← _acts ← _strokes ← _tip ← this one, the keys, taps and the frame.

const TubTrees := preload("res://src/shared/game/placed/tub_trees.gd")

## How long the cursor frame stays after a touch, in seconds.
const CURSOR_TIME := 0.6
## How long the debug hint stays after a tap on a touch screen, in seconds.
const TOUCH_TIP_TIME := 4.0

var last_touch_ms := -100000
var _action_was := false
## The next tap on the world calls the team there instead of acting (the gesture «Указать» in a
## team, Hud._wheel_gesture; call_at).
var pointing := false
var _cursor_clock := 0.0
## What the frame of the action button was worked out for (feet, facing, hand): it is
## worked out again only when that changes or the button acts, not every frame.
var _preview_for := []


## Touch and mouse switch the layout: the joystick and action buttons show after a
## touch, key hints and the pointer hint after the mouse moves. Browsers report a
## moving finger as mouse motion too, so motion counts as a mouse only while no finger
## is down and a while after the last touch.
func input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_gui_took_keys = false
	if event is InputEventScreenTouch:
		if event.pressed:
			fingers[event.index] = true
		else:
			fingers.erase(event.index)
		set_touch(true)
		last_touch_ms = Time.get_ticks_msec()
	elif event is InputEventScreenDrag:
		set_touch(true)
		last_touch_ms = Time.get_ticks_msec()
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if fingers.is_empty() and Time.get_ticks_msec() - last_touch_ms > 1000:
			set_touch(false)
		mouse_pos = event.position
	# Two fingers on the world turn and zoom the camera (CameraGestures); their lifts and moves.
	gestures.input(event)
	# A second finger while a thing is carried in the build mode turns it (BuildMode.second_finger).
	if (event is InputEventScreenTouch or event is InputEventScreenDrag) and game.build != null and game.build.on \
			and _thing_stroke(stroke) and stroke.held:
		game.build.second_finger(event, stroke)
	# A finger's press waiting for a second finger (CameraGestures.hold) acts as it lifts, before the lift.
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device == InputEvent.DEVICE_ID_EMULATION:
		var held: Variant = gestures.let_go()
		if held != null:
			tap(active, held, MOUSE_BUTTON_LEFT)
	# A stroke goes on wherever the button is let go, over the interface too.
	if event is InputEventMouseButton and not event.pressed and not stroke.is_empty() \
			and event.button_index == stroke.button:
		stroke.held = false
	press.input(event)


## Whether the playtest keys Z, X and T work: in developer mode (Settings.testing_unlocked)
## where the playtest switches do (Settings.may_cheat).
func _playtest_keys() -> bool:
	return game.settings.testing_unlocked and game.settings.may_cheat()


func unhandled_input(event: InputEvent) -> void:
	if game.view.first_person and look.input(event):
		return
	if event is InputEventScreenTouch and event.pressed and gestures.press(event):
		return
	# The turn keys, like the buttons, turn the camera on smoothly while held.
	if event is InputEventKey and not event.pressed:
		if Keys.hit(event, "turn_left"):
			game.view.release_turn(-1)
		elif Keys.hit(event, "turn_right"):
			game.view.release_turn(1)
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode
		# Undo and redo of the blueprint in the build mode (Ctrl+Z; Ctrl+Y, Ctrl+Shift+Z), fixed
		# keys (Keys.FIXED); the plain keys keep their own work.
		if game.build.on and event.is_command_or_control_pressed() and key in [KEY_Z, KEY_Y]:
			if key == KEY_Z and not event.shift_pressed:
				game.build.undo()
			else:
				game.build.redo()
			return
		var slot := Keys.slot_of(event)
		if slot >= 0 and slot < Inventory.HOTBAR:
			select_slot(slot)
		# The game's keys, as bound in «Клавиши» (Keys).
		match Keys.action_of(key):
			"cut_down":
				game.chunks.shift_cut(-1)
			"cut_up":
				game.chunks.shift_cut(1)
			"cut_reset":
				game.chunks.reset_view_level()
			"turn_left":
				game.view.hold_turn(-1)
			"turn_right":
				game.view.hold_turn(1)
			"tilt_down":
				game.view.tilt_by(-1)
			"tilt_up":
				game.view.tilt_by(1)
			"turn_reset":
				game.view.reset_turn()
			"bag":
				game.hud.toggle_bag()
			"tool":
				cycle_tool()
			"work_lock":
				work_lock.toggle()
			"leave_mode":
				mode().leave()
			"build_turn":
				# Turns the next lone slope or stairs drawn (the farming mode has none).
				if game.build.on:
					game.build.turn()
			# The playtest keys: only in developer mode where the switches work (2026-11-27
			# audit UI-5), so a stray key does not turn a player's season or clock.
			"next_season":
				if _playtest_keys() and game.session != null:
					var world_clock = game.session.clock
					world_clock.next_season()
			"rain":
				if _playtest_keys():
					game.settings.set_raining(not game.clock.raining)
			"fast_time":
				if _playtest_keys():
					var s = game.settings
					s.set_time_boost(1.0 if s.time_boost > 1.0 else s.FAST_FORWARD)
			"shadows":
				game.settings.toggle_shadows()
			"help":
				game.hud.toggle_help()
			"photo":
				game.hud.open_photo()
	elif event is InputEventMouseMotion:
		# While a finger is down only its own motion moves the stroke: a browser also sends
		# mouse motion of its own for a touch (a long press), not always where the finger is.
		if not stroke.is_empty() and (fingers.is_empty() or event.device == InputEvent.DEVICE_ID_EMULATION):
			stroke.pos = event.position
		if not far_tap.follow.is_empty() and (fingers.is_empty() or event.device == InputEvent.DEVICE_ID_EMULATION):
			far_tap.follow.pos = event.position
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			gestures.held_move(event.position)
	elif event is InputEventMouseButton and event.pressed:
		# A press that gave a control the keys (a text field tapped) was the interface's. On the
		# web the field's keyboard takes the page's focus from the canvas inside that press,
		# and the engine, told the window lost its focus, drops the press it was handing the
		# field (Viewport._drop_mouse_focus): it came on here and a tap on the craft window's
		# search dug the ground under the window (2026-12-05).
		if _gui_took_keys:
			return
		var things: Array = game.hud.duel_items
		var n: int = Inventory.HOTBAR if not game.hud.dueling else maxi(1, things.size())
		# A tap that just misses a button or a panel on the screen is not meant for the world.
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and game.hud.covers(event.position):
			return
		# While the camera is away with a shot (FightFx) a tap on the world only brings it back.
		if game.fight_fx != null and game.fight_fx.away():
			return
		# The wheel over a window or a panel (its list scrolled to the end, or none) is the
		# window's: Godot passes a wheel on past controls that stop clicks.
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and game.hud.wheel_taken():
			return
		# A finger's press on the world waits a little for a second finger while two fingers move
		# the camera (CameraGestures.hold): it acts in update (or as it lifts), unless they come.
		if event.button_index == MOUSE_BUTTON_LEFT and event.device == InputEvent.DEVICE_ID_EMULATION \
				and gestures.hold(event.position):
			return
		# The mouse button of the hand with a shield raises it while held.
		if not touch and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and not mode().on and not game.land.painting \
				and shield.press(event.button_index, 0 if event.button_index == MOUSE_BUTTON_LEFT else 1):
			return
		# With a mouse each button is a hand; a tap on a touch screen uses the hand in use.
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				tap(active if touch else 0, event.position, MOUSE_BUTTON_LEFT)
			MOUSE_BUTTON_RIGHT:
				tap(1, event.position, MOUSE_BUTTON_RIGHT)
			MOUSE_BUTTON_MIDDLE:
				# The build mode's eyedropper on a PC (BuildMode.pick_at); out of it a call
				# «Сюда» of the team to the spot (call_at).
				if game.build.on and not game.hud.covers(event.position):
					game.build.pick_at(event.position)
				elif not game.build.on and not game.hud.covers(event.position) and game.team.has_team():
					call_at(event.position)
			MOUSE_BUTTON_WHEEL_UP:
				# From a hand not on the hotbar (-1), up goes to the last slot.
				var at := _slot_index()
				select_slot(n - 1 if at < 0 else (at - 1 + n) % n)
			MOUSE_BUTTON_WHEEL_DOWN:
				select_slot((_slot_index() + 1) % n)


## Calls the team to the column under screen point `pos` (Team.call_here; queue 2ж item 5): the
## cell the view meets there, the figure turned to it pointing; true when asked.
func call_at(pos: Vector2) -> bool:
	var hit := pick(pos)
	if hit.is_empty():
		return false
	var cell: Vector3i = hit.cell
	if not game.team.call_here(Vector2i(cell.x, cell.z)):
		return false
	var at := (Vector3(cell) + Vector3(0.5, 0.0, 0.5)) * CELL
	if game.player != null:
		game.player.face_point(at)
		if game.player.gesture != "point":
			game.hud.make_gesture("point")
	return true


## A tap or a click at `pos` with hand `hand` (pressed with mouse `button`, which may
## stay held): another player there opens their menu (PersonMenu; in a fight a weapon strikes them), a tame animal is
## tended as the action button does (tame_main) or, held, opens its own (AnimalMenu), else
## something to take or open there first (a thing on the ground or set on it with any hand, as the press lifts, or held its menu, ThingPress;
## a bush with a tool that fells or digs it out), else what the hand's item is for (see Tools.use_of): a tool or bare hands
## work the cell (or the bush) as the action button works in front, in its order (WorldActions.dig_at).
func tap(hand: int, pos: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	if shield.up:
		# The hands hold a shield up: no work meanwhile.
		return
	if pointing:
		# After the gesture «Указать» in a team the tap calls the team there, the hands do nothing.
		pointing = false
		call_at(pos)
		return
	if hand != active:
		set_active(hand)
	# A tap stops a walk to the last one (TapWalk).
	tap_walk.stop()
	far_tap.follow = {}
	game.hud.close_cards()
	if touch and game.settings.debug_tips:
		game.hud.show_tip(pos, _tip_text(pos), true)
		_touch_tip_clock = TOUCH_TIP_TIME
	var person := _person_at(pos)
	if not person.is_empty():
		_tap_person(person, button, pos)
		return
	if game.player.dived() and fish_aim.cell_at(pos) == null and not mode().on:
		# Under the water a tap opens the chest under it (Wrecks), else it is the action button's work, turned to the place
		# tapped (ActionsDive).
		var chest: Dictionary = game.gathering.target_at(pos)
		if chest.has("prop") and not game.gathering.idle(chest):
			if Input.is_mouse_button_pressed(button):
				press.begin(chest, button, pos, _gather)
			else:
				_gather(chest)
			return
		var bed := pick(pos)
		if not bed.is_empty():
			game.player.facing = SpriteSheet.direction_of(Vector2(bed.cell.x + 0.5, bed.cell.z + 0.5)
				- Vector2(game.player.position.x, game.player.position.z) / CELL)
			game.mirror.send_input()
		act_in_front()
		return
	if game.settings.ai_debug and game.ai_debug != null:
		# The AI's debug: a tap on an animal chooses it (AiDebug.pick), the hands do nothing.
		var through := _ray(pos)
		if game.ai_debug.pick(through[0] * CELL, through[1]):
			return
	if game.land.painting:
		_start_paint(button, pos)
		return
	if game.farm != null and game.farm.on:
		# Seeds in the hand turn the farming mode on: a tap on an empty tub plants the one chosen in it (TubTrees).
		var tub: Dictionary = game.gathering.target_at(pos)
		if tub.has("prop") and TubTrees.is_tub(tub.prop) and TubTrees.fruit_on(tub.prop) == "" and TubTrees.fruit_of(held()) != "":
			_gather(tub)
			return
	if mode().on:
		if _thing_stroke(stroke):
			# A second press while a thing is dragged (another finger, or a press the
			# browser or the phone adds to a long one) lets the thing go first: dropped
			# unreleased, it stayed held up in the air.
			game.build.release(stroke)
		stroke = mode().start_stroke(button, pos)
		if touch and stroke.has("plan"):
			mode().show_stroke(stroke)
		return
	var tame := _tame_under(pos)
	if not tame.is_empty():
		# Before the post: a hen in its square is the smaller thing under the finger.
		if Input.is_mouse_button_pressed(button):
			press.begin_on(tame, button, pos, _tame_under, _tap_tame.bind(pos))
		else:
			_tap_tame(tame, pos)
		return
	var tended: Variant = tended_at(pos)
	if tended != null:
		tend(tended, "hand")
		return
	var beast: Variant = animal_at(pos)
	if beast != null:
		# A bow, a sling or a spear at an animal under the finger is drawn at it, locked on, and shoots it as the
		# finger lifts (WeaponAim; up a tree too), before anything to take lying round it.
		if not aim.begin(button, Vector3.INF, beast):
			_start_stroke(button, pos, true)
		return
	var own := own_vessel_at(pos)
	if not own.is_empty() and Input.is_mouse_button_pressed(button):
		# The boat sat in: a tap is the action button's, held it opens the boat's menu.
		press.begin_on(own, button, pos, own_vessel_at, func(_boat: Dictionary) -> void: act_in_front())
		return
	var target: Dictionary = game.gathering.target_at(pos)
	if marks_land(pos, target):
		if target.is_empty() or not Input.is_mouse_button_pressed(button):
			game.land.toggle_painting(true)
		else:
			press.begin(target, button, pos, func(_thing: Dictionary) -> void: game.land.toggle_painting(true))
		return
	var use := use_of()
	var trains: Variant = training_aim(target)
	if trains != null:
		# A bow, a sling or a spear at a straw target is drawn at its middle; a weapon or the bare hand at a straw
		# dummy strikes it (WorldActions.dig_at), held as long as the finger is.
		if not aim.shoots() or not aim.begin(button, (Vector3(trains) + Vector3(0.5, 0.5, 0.5)) * CELL):
			_start_stroke(button, pos, true, trains)
		return
	# What only stands there (a fence, a lamp) does not keep the tap from what is aimed at, far or water beside it.
	var idle: bool = game.gathering.idle(target)
	if idle and aim.shoots():
		# A bow, a sling or a spear pressed on the ground is drawn toward it, following the finger or the pointer.
		var hit := pick(pos)
		if not hit.is_empty() and aim.begin(button, (Vector3(hit.cell) + Vector3(0.5, 1.6, 0.5)) * CELL):
			return
	if idle and fish_aim.cell_at(pos) != null:
		# A leister at the fish under the finger, or into the water there, as long as it is held (_run_stroke).
		_start_stroke(button, pos, true)
		return
	if idle and far_tap.go(pos, button):
		return
	if idle and target.is_empty() and ink_held() > 0:
		var wall := pick(pos)
		if not wall.is_empty() and sketch(wall.cell, wall.normal):
			return
	if target.has("bush") and tool_record().tool in ["hand", "sword"]:
		# Hands and a sword at a bush work as at any cell, as the action button does: what is
		# worth most there and round it first (WorldActions.dig_at, tap_choice).
		_start_stroke(button, pos, true, target.bush)
		return
	if not idle and (use in ["tool", "hand"] or not target.has("bush")):
		if not target.has("bush") and not target.has("web") and Input.is_mouse_button_pressed(button):
			# A thing acts as the press lifts over it; a tap that came as the press lifted (the
			# first-person view's, LookSwipe) acts at once.
			press.begin(target, button, pos, _gather)
			return
		_gather(target)
		return
	if pond_at(pos) != "":
		_pond_click(pos)
		return
	if idle and not water_aim.at(pos).is_empty():
		# A finger on the water means the water: a skin not full is filled there, not drunk from.
		_start_stroke(button, pos, true)
		return
	if idle and not target.is_empty():
		# The land beside it is worked by the action button, or by a tap farther from it; held, its menu opens.
		press.begin(target, button, pos)
		return
	match use:
		"place":
			# Built only in the build mode.
			game.build.enter(held())
		"plant", "sow":
			# Sown and planted only in the farming mode.
			game.farm.enter(held())
		"prop":
			# Set down only in the build mode.
			game.build.enter(held())
		"eat", "heal":
			_eat_held()
		"sharpen":
			_sharpen()
		"play":
			_play()
		"kite":
			_fly_kite()
		"sky_lantern":
			_let_go_lantern()
		"bird_call":
			_blow_bird_call()
		"rope":
			_throw_rope(pos)
		"zip":
			# Only a tap on a post does anything with it (Gathering.gather).
			game.hud.toast(Lang.t("[post_wants_a_rope_tap]"))
		"set":
			_set_held(pos)
		_:
			_start_stroke(button, pos, true)


## The player whose figure is under screen point `pos`: [id, name], [] for none.
func _person_at(pos: Vector2) -> Array:
	if game.others == null or not game.others.anyone():
		return []
	var ray := _ray(pos)
	return game.others.person_at(ray[0] * CELL, ray[1])


func _person_under(pos: Vector2) -> Dictionary:
	var person := _person_at(pos)
	return {"person": person} if not person.is_empty() else {}


## A tap on `person` (_person_at): in a duel or a fight a weapon strikes or is drawn at them; else their menu opens, as the
## press lifts or as it is held.
func _tap_person(person: Array, button: int, pos: Vector2) -> void:
	if aim.at_war(person[0]):
		var at: Vector3 = game.others.position_of(person[0])
		if aim.shoots():
			if aim.begin(button, at + Vector3(0.0, 0.5, 0.0)):
				return
		elif at.is_finite():
			game.player.face_point(at)
			game.mirror.send_input()
			act_in_front()
			return
	if Input.is_mouse_button_pressed(button):
		press.begin_on({"person": person}, button, pos, _person_under,
			func(who: Dictionary) -> void: game.hud.show_person(who.person[0], who.person[1], pos))
	else:
		game.hud.show_person(person[0], person[1], pos)


## The tame animal under screen point `pos` that has a menu (tame_at): {"animal": it}, {} for none.
func _tame_under(pos: Vector2) -> Dictionary:
	var a: Variant = tame_at(pos)
	return {"animal": a} if a != null else {}


## A tap on tame animal `tame` (_tame_under): what the action button does by it, or, with nothing to do, its menu.
func _tap_tame(tame: Dictionary, pos: Vector2) -> void:
	var main := tame_main(tame.animal)
	if main.is_empty():
		game.hud.show_beast(tame.animal, pos)
	elif main[0] == "off":
		game.horseback.off()
	else:
		tend(tame.animal, main[0])


## What a tap on tame animal `a` does, as the action button by it (ActionsTame.tend_kind): [what (WorldActions.ASKS, or "off":
## got off it), the word for it]; [] for nothing: with a weapon in the hand, another player's not to be stroked now.
func tame_main(a) -> Array:
	if a.id == game.character.steed:
		return ["off", "[get_off]" if a.tack >= Tack.CARTED else "[dismount]"]
	var kind := by_hand(a)
	if kind != "":
		return ["hand", TENDED[kind]]
	if not Tools.weapon(held()).is_empty():
		return []
	var mine: bool = game.land.mine(a.owner)
	if mine and Tack.carries(AiRules.SPECIES[a.kind], a.tack):
		return ["mount", "[get_on_the_cart]" if a.tack >= Tack.CARTED else "[get_on]"]
	if a.food >= 0 and not a.stroked and (mine or game.hud.lets_tend(a)):
		return ["stroke", "[stroke]"]
	if not mine:
		return []
	return ["follow", "[call]"] if a.waits else ["stay", "[stay]"]


## Whether the press of mouse `button` on the world is held on: a finger still down, no second one, no jump and no mode
## meanwhile (the ground under it is followed, FarTap.update).
func held_on_world(button: int) -> bool:
	return Input.is_mouse_button_pressed(button) and not (touch and fingers.is_empty()) and fingers.size() <= 1 \
		and not mode().on and not _own_jump()


## Walked to thing `at` (world units) tapped with hand `hand`: taps it again where it is on the screen now, if it is
## there still (a thing lying there may have flown into the bag on the way).
func tap_again(hand: int, at: Vector3) -> void:
	var pos: Vector2 = game.view.screen_of(at)
	var target: Dictionary = game.gathering.target_at(pos)
	if not target.is_empty() and target.at.distance_to(at) < CELL:
		tap(hand, pos)


## Walked to cell `cell` tapped on its face `normal` with hand `hand`: works it once, as a tap near does.
func work_again(hand: int, cell: Vector3i, normal := Vector3i.UP) -> void:
	if game.world == null or game.world.get_cell(cell.x, cell.y, cell.z) == Mat.AIR:
		return
	if hand != active:
		set_active(hand)
	var center := (Vector3(cell) + Vector3(0.5, 0.5, 0.5)) * CELL
	_start_stroke(MOUSE_BUTTON_LEFT, game.view.screen_of(center), true, cell, normal)


## Does `work` at `thing` (Gathering.target_at): now with the hands at it, else walked up to it first (FarTap.do_at). For the
## buttons of its card (ThingMenu).
func do_at(thing: Dictionary, work: Callable) -> void:
	far_tap.do_at(thing, work)


## Runs the held strokes and the action button for a frame; called while playing.
func update(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	ahead.step(STRIKE, _show_strike.bind(0.0))
	_cursor_clock = maxf(0.0, _cursor_clock - delta)
	_check_hands()
	# A finger's press that waited for a second finger in vain acts now (CameraGestures.due).
	var held: Variant = gestures.due()
	if held != null:
		tap(active, held, MOUSE_BUTTON_LEFT)
	if game.view.first_person:
		look.update()
	if tap_walk.walking() and (_own_jump() or _own_dive() or mode().on):
		tap_walk.stop()
	press.update()
	far_tap.update(delta)
	_walk_dir = tap_walk.move(delta)
	game.build.update(delta)
	game.farm.update(delta)
	_label_clock -= delta
	if _label_clock <= 0.0 and touch:
		_label_clock = LABEL_TIME
		game.hud.refresh_action()
	# Under a sign's window the world is not worked: a stroke ends, the action button
	# held when it opened does nothing.
	var covered: bool = game.hud.sign_window != null
	if not acts():
		_hold_off = false
	var act_down: bool = acts() and not _hold_off
	if work_lock.on and not covered and stroke.is_empty() and press.target.is_empty():
		act_down = work_lock.step(act_down, delta)
	game.cursor.show_site(work_lock.marks())
	self_care.step(delta)
	shield.step(delta, not covered)
	dash.step(delta, not covered and not mode().on)
	if shield.up:
		act_down = false
	aim.update(act_down and not covered)
	fish_aim.update(delta)
	if _thing_stroke(stroke):
		# A thing of the build mode dragged or held up (BuildMode.drag), or let go.
		# On a touch screen it is let go with the last finger too (a lift the mouse's
		# emulation missed).
		if stroke.held and (covered or not Input.is_mouse_button_pressed(stroke.button) or (touch and fingers.is_empty())):
			stroke.held = false
		if stroke.held:
			game.build.drag(stroke)
		else:
			game.build.release(stroke)
			stroke = {}
	elif not stroke.is_empty():
		if stroke.held and (covered or not Input.is_mouse_button_pressed(stroke.button)):
			stroke.held = false
		if cooldown <= 0.0 and (stroke.held or stroke.pending):
			_run_stroke()
		if touch:
			_show_preview(stroke.pos, stroke.dig)
			_cursor_clock = CURSOR_TIME
		if not stroke.held and not stroke.pending:
			if stroke.has("plan"):
				mode().end_stroke(stroke)
			stroke = {}
	elif act_down and game.carry != null and game.carry.busy():
		# The action button puts down the one on the back, or gets off it, once a press.
		if not covered and not _action_was:
			game.carry.put_down()
		_action_was = true
		_hold_off = true
	elif act_down and game.zip != null and game.zip.riding():
		# The action button lets go of the zip line, once a press.
		if not covered and not _action_was:
			game.zip.let_go()
		_action_was = true
		_hold_off = true
	elif act_down and game.horseback != null and game.horseback.busy() and not game.horseback.eats():
		# The action button gets off the horse, once a press.
		if not covered and not _action_was:
			game.horseback.off()
		_action_was = true
		_hold_off = true
	elif mode().on:
		# The action button of the build or the farming mode is pressed once: it works
		# until the last cell.
		var down: bool = act_down
		if down and not _action_was:
			mode().toggle_auto()
		_action_was = down
		held_on = down
	elif not covered and act_down and not work_lock.on and game.crew != null and game.crew.offered():
		# The action button joins the work near or leaves it (Crew), once a press.
		game.crew.press()
		_hold_off = true
	elif not covered and act_down:
		# A beast's body before the feet is taken only once it lies, and by a press, not by
		# the button held on from what it did (the blow that killed it): a press made while
		# it still falls waits for it (Creatures.falling).
		if not _action_was and not aim.drawing:
			# A fresh press with a sword or a knife locks on the beast or the player near ahead (WeaponAim.melee), and
			# held on charges the blow, struck as it is let go (WeaponAim.begin_blow, blow_now); a sword charges so at
			# no one too, for a strong blow at what is before it (WeaponAim.strong). A tool locked on in a fight strikes
			# at once: the server hears first the way the body turned.
			if (aim.melee() or aim.strong()) and cooldown <= 0.0 and not aim.begin_blow():
				game.mirror.send_input()
		var acted := cooldown <= 0.0 and not (_action_was and (Tools.can_fish(tool_record()) or Tools.casts_net(tool_record()))) and not aim.drawing \
			and not aim.charging
		var body := front_body() if acted else ""
		acted = acted and body != "falls" and not (held_on and body == "lies")
		_action_was = true
		if acted:
			held_on = true
			act_in_front()
		var key := [game.character.feet(), game.character.facing_step(), held()]
		if acted or key != _preview_for or _cursor_clock <= 0.0:
			_preview_for = key
			game.cursor.show_cells(_front_preview(), true)
		_cursor_clock = CURSOR_TIME
	else:
		_preview_for = []
		_action_was = false
		held_on = false
	if touch and _cursor_clock <= 0.0:
		game.cursor.show_cells([], true)

var _label_clock := 0.0
