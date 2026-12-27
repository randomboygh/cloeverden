extends RefCounted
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

const Mat := preload("res://src/shared/content/materials.gd")
const Quality := preload("res://src/shared/game/quality.gd")
const VoxelRaycast := preload("res://src/shared/world/voxel_raycast.gd")
const WorldActions := preload("res://src/shared/game/world_actions.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const CaveLayers := preload("res://src/client/world/cave_layers.gd")
const BarkHang := preload("res://src/client/view/bark_hang.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const SpriteSheet := preload("res://src/client/view/sprite_sheet.gd")
const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Inventory := preload("res://src/shared/game/inventory.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Territory := preload("res://src/shared/game/territory.gd")
const BuildMode := preload("res://src/client/input/build_mode.gd")
const FarmMode := preload("res://src/client/input/farm_mode.gd")
const Plans := preload("res://src/shared/game/plans.gd")
const Placed := preload("res://src/shared/game/placed.gd")
const Whetstone := preload("res://src/shared/game/whetstone.gd")
const Gestures := preload("res://src/shared/game/gestures.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const LookSwipe := preload("res://src/client/input/look_swipe.gd")
const CameraGestures := preload("res://src/client/input/camera_gestures.gd")
const Keys := preload("res://src/client/input/keys.gd")
const PointerWords := preload("res://src/client/input/pointer_words.gd")
const AutoTool := preload("res://src/client/input/auto_tool.gd")
const FarTap := preload("res://src/client/input/far_tap.gd")
const ThingPress := preload("res://src/client/input/thing_press.gd")
const MarkerWalk := preload("res://src/client/input/marker_walk.gd")
const WeaponAim := preload("res://src/client/input/weapon_aim.gd")
const FishAim := preload("res://src/client/input/fish_aim.gd")
const WaterAim := preload("res://src/client/input/water_aim.gd")
const WorkLock := preload("res://src/client/input/work_lock.gd")
const FollowWalk := preload("res://src/client/input/follow_walk.gd")
const SelfCare := preload("res://src/client/input/self_care.gd")
const Autopilot := preload("res://src/client/input/autopilot.gd")

## The share of the walking pace the keys walk at while the key of stalking is held
## (Keys "sneak"): under Character.QUIET_PACE, so the step is quiet.
const SNEAK := 0.4
const CELL := WorldData.CELL
## How often the hint under the mouse pointer is updated, in seconds.
const TIP_INTERVAL := 0.1
## How long the cursor frame stays after a touch, in seconds.
const CURSOR_TIME := 0.6
## How long the debug hint stays after a tap on a touch screen, in seconds.
const TOUCH_TIP_TIME := 4.0
## The share of a swing at which the tool strikes: the bits fly then (Effects.burst).
const STRIKE := 0.5
## Seconds from the blow that fells a tree to its thud on the ground (Vibration "tree").
const TREE_DOWN := 0.35
## How many of the hands' last works are kept (last_works).
const WORKS_KEPT := 8
## The keys or the stick let go this long ago still count as pushing (steered), ms.
const STEERED_MS := 150

var game
var touch := false
var jump_held := false:
	set(on):
		_jump_tapped = _jump_tapped or on and not jump_held
		jump_held = on
## The jump button was pressed since the last frame, be it let go already (dive: on a slow phone a short tap is over within
## a frame).
var _jump_tapped := false
var show_help := true
var tip_clock := 0.0
var mouse_pos := Vector2(-1, -1)
## The hint by the pointer of what the mouse's buttons and the action key do (PointerWords): shown after the pointer
## stays WORDS_WAIT_MS in one frame of the cursor (with the same hands), when `action_hints` (the setting
## «Подсказки действий»); the hint key shows it at once either way.
var action_hints := true
## The right tool from the bag into the hand by itself (AutoTool, the setting `auto_tool`).
var auto_tool: AutoTool
## Walking to what was tapped beyond the reach (TapWalk, the setting `tap_walk`), to a marker far off («Идти сюда» on the
## map, MarkerWalk) and after another player (FollowWalk), and its way this frame.
var tap_walk: MarkerWalk
var _walk_dir := Vector2.ZERO
## What a tap on what is far leads to (FarTap).
var far_tap: FarTap
var words
const WORDS_WAIT_MS := 1000
var _words_key := []
var _words_since := 0
var last_touch_ms := -100000
## Touch indices now on the screen.
var fingers := {}
## What the left and the right hand hold: item ids ("" for nothing, a block by its
## item), and the hand in use (0 left, 1 right). Saved with the player.
var hands: Array[String] = ["", ""]
var active := 0
## The brush of Tools.BRUSHES the server places blocks with (WorldActions.place_at): the
## first, one cell; the client places none itself any more (BuildMode).
var brush := 0
## Whether the action button is held, and whether it (or its key) was last frame: a rod
## acts once a press (a cast, then a pull), not again and again while held.
var action_held := false
## The way the benchmark walks the player on the screen (Benchmark._walk; zero but then).
var bench_move := Vector2.ZERO
var _action_was := false
## The action that woke the character (SleepScreen) does nothing until it is let go.
var _hold_off := false
## Whether the action button, held, has done something since it was pressed: held on so
## it does not take a beast's body (front_body), which wants a press of its own.
var held_on := false
## A button or finger held on the world: {"button", "hand", "dig", "pos", "held", "pending"
## (not worked yet), "normal", "first", "last" (the plane and the first and last cells
## of a placing stroke) and "axis" (the way a line goes, -1 until it has moved)}; a
## stroke of the build mode's blueprint has "plan" (the shape's kind, BuildMode.start_stroke)
## and draws when it ends.
var stroke := {}
## A press on a thing (a chest, a station, a door, a sign, what lies on the ground, a boat: see tap), which acts as it lifts,
## or held opens the thing's card (ThingPress).
var press: ThingPress
## The next tap on the world calls the team there instead of acting (the gesture «Указать» in a
## team, Hud._wheel_gesture; call_at).
var pointing := false
## Seconds until the hands can swing again.
var cooldown := 0.0
var _cursor_clock := 0.0
## What the frame of the action button was worked out for (feet, facing, hand): it is
## worked out again only when that changes or the button acts, not every frame.
var _preview_for := []
## That the action button would take the beast's body ahead (front_kind «take»), as
## looked for the feet, the facing, the hand and the body of `_body_for`, kept LABEL_TIME
## (till `_body_until`, msec) while it waits for the body: front_kind is too much for
## every frame on a phone.
var _body_for := []
var _body_until := 0
var _touch_tip_clock := 0.0
## Swipes that turn the first-person view (CameraRig.first_person), and its taps.
var look: LookSwipe
## Two fingers on the world that turn and zoom the camera from above.
var gestures: CameraGestures
## A weapon drawn and aimed, the one aimed at locked on and outlined (WeaponAim).
var aim: WeaponAim
## The fish a leister in the hand would be thrust at, outlined (FishAim).
var fish_aim: FishAim
## The water under the finger that a tap drinks from, fills a vessel or washes a pan at (WaterAim).
var water_aim: WaterAim
## The lock on the action button: the work it was at goes on by itself (WorkLock).
var work_lock: WorkLock
## Blunt tools, the dark and wounds seen to by themselves (SelfCare).
var self_care: SelfCare
## The player plays by itself (the test page's «Автопилот»).
var pilot: Autopilot
## What the hands did last, newest first, WORKS_KEPT of it: {"at" (world units), "stuff" (the material struck), "by" (the
## thing in the hand), "ms"}; and how many works they have done: one asked for that does not count was done in vain
## (WorkLock).
var last_works: Array[Dictionary] = []
var works := 0
## When the keys or the stick last pushed the body, ms (steered).
var _steered_ms := -100000
## The interface gave a control the keys while it had the press being handled: set between
## `input` (before the interface) and `unhandled_input` (after it), see unhandled_input.
var _gui_took_keys := false


func _init(g) -> void:
	game = g
	look = LookSwipe.new(g)
	gestures = CameraGestures.new(g)
	words = PointerWords.new(g)
	auto_tool = AutoTool.new(g)
	tap_walk = FollowWalk.new(g)
	aim = WeaponAim.new(g)
	fish_aim = FishAim.new(g)
	water_aim = WaterAim.new(g)
	far_tap = FarTap.new(g)
	press = ThingPress.new(g)
	work_lock = WorkLock.new(g)
	self_care = SelfCare.new(g)
	pilot = Autopilot.new(g)
	touch = DisplayServer.is_touchscreen_available()
	show_help = not touch
	if g.is_inside_tree():
		g.get_viewport().gui_focus_changed.connect(_on_gui_focus)


## What the hands hold, kept with the player: in the build mode what they held before it.
func to_dict() -> Dictionary:
	if game.build != null and game.build.on:
		return game.build.saved_hands()
	if game.farm != null and game.farm.on:
		return game.farm.saved_hands()
	return {"hands": hands.duplicate(), "active": active}


func from_dict(d: Dictionary) -> void:
	var held_ids: Variant = d.get("hands")
	if held_ids is Array and held_ids.size() == 2:
		for h in 2:
			var id: Variant = Items.canon(held_ids[h]) if held_ids[h] is String else ""
			hands[h] = id if id == "" or Items.has(id) else ""
	active = clampi(int(d.get("active", 0)), 0, 1)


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


## The interface gave `_control` the keys (Viewport.gui_focus_changed).
func _on_gui_focus(_control: Control) -> void:
	_gui_took_keys = true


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
## stay held): another player there opens their card (PersonCard), a tame animal its own (AnimalCard, tame_at), else
## something to take or open there first (a thing on the ground or set on it with any hand, as the press lifts, or held its card, ThingPress;
## a bush with a tool that fells or digs it out), else what the hand's item is for (see Tools.use_of): a tool or bare hands
## work the cell (or the bush) as the action button works in front, in its order (WorldActions.dig_at).
func tap(hand: int, pos: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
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
	if game.others != null and game.others.anyone():
		var ray := _ray(pos)
		var person: Array = game.others.person_at(ray[0] * CELL, ray[1])
		if not person.is_empty():
			game.hud.show_person(person[0], person[1], pos)
			return
	if game.player.dived() and fish_aim.cell_at(pos) == null and not mode().on:
		# Under the water a tap is the action button's work, turned to the place tapped (ActionsDive).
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
	var tame: Variant = tame_at(pos)
	if tame != null:
		# Before the post: a hen in its square is the smaller thing under the finger.
		game.hud.show_animal(tame, pos)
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
		# The land beside it is worked by the action button, or by a tap farther from it; held, its card opens.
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
		"bird_call":
			_blow_bird_call()
		"rope":
			_throw_rope(pos)
		"set":
			_set_held(pos)
		_:
			_start_stroke(button, pos, true)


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


## Gathers or opens `target` (see Gathering.gather) with the hand in use, its swing
## played, unless the hands still wait for the last one.
func _gather(target: Dictionary) -> void:
	if cooldown <= 0.0 and game.gathering.gather(target):
		if target.has("bush") or target.has("tree"):
			_worked(target.at, Mat.LEAVES)
		cooldown = _hasted(tool_record().swing)
		game.player.work("", cooldown, target.at)
		if target.has("bush") or target.has("tree"):
			game.effects.burst(target.at, Mat.LEAVES, cooldown * STRIKE)
		if target.has("tree") and target.tree is Vector2i and game.effects.trees != null:
			game.effects.tree_shaken_at(target.tree, cooldown * STRIKE, game.player.position)
		game.sound.play_later(0.0 if target.has("drop") else cooldown * STRIKE, _gather_sound(target), target.at)


## Does `work` at `thing` (Gathering.target_at): now with the hands at it, else walked up to it first (FarTap.do_at). For the
## buttons of its card (ThingCard).
func do_at(thing: Dictionary, work: Callable) -> void:
	far_tap.do_at(thing, work)


## Does with `thing` (Gathering.target_at) what a tap on it does, the hand in use at it already.
func use_thing(thing: Dictionary) -> void:
	_gather(thing)


## What gathering `target` sounds like: a thing taken off the ground, an axe into a
## bush, hands or a blade through leaves.
func _gather_sound(target: Dictionary) -> String:
	if target.has("drop"):
		return "pickup"
	return "chop" if tool_record().tool == "axe" and target.has("bush") else "rustle"


## Runs the held strokes and the action button for a frame; called while playing.
func update(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	_cursor_clock = maxf(0.0, _cursor_clock - delta)
	_check_hands()
	# A finger's press that waited for a second finger in vain acts now (CameraGestures.due).
	var held: Variant = gestures.due()
	if held != null:
		tap(active, held, MOUSE_BUTTON_LEFT)
	if game.view.first_person:
		look.update()
	if tap_walk.walking() and (_own_jump() or mode().on):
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
		var acted := cooldown <= 0.0 and not (_action_was and Tools.can_fish(tool_record())) and not aim.drawing \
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


## The build mode's stroke on a thing now (a thing set down, "prop", one new from the bag,
## "put", or a ghost thing of the blueprint, "ghost_thing"; held, BuildMode.drag, or let go
## and not yet released), {} for none.
func dragging() -> Dictionary:
	return stroke if _thing_stroke(stroke) else {}


## Whether the stroke now holds the copy of a building or a ready blueprint (BuildMode._copy_stroke).
func holding_copy() -> bool:
	return stroke.has("paste")


## Where on the screen a stroke of a blueprint's figure is led now, null with none (StrokeSize).
func figure_point() -> Variant:
	return stroke.pos if stroke.has("plan") else null


## Whether stroke `s` is the build mode's on a thing (see dragging).
static func _thing_stroke(s: Dictionary) -> bool:
	return s.has("prop") or s.has("put") or s.has("ghost_thing")


func set_touch(on: bool) -> void:
	if on != touch:
		touch = on
		game.hud.set_touch(on)
		if on:
			game.hud.show_tip(Vector2.ZERO, "")
			if game.cursor != null:
				game.cursor.show_cells([], true)


## Makes hand `hand` (0 left, 1 right) the hand in use.
func set_active(hand: int) -> void:
	active = hand
	game.hud.refresh_hands()


## The item in hand `hand` (the hand in use for -1), "" for nothing.
func held(hand := -1) -> String:
	return hands[active if hand < 0 else hand]


## The record of what hand `hand` holds as a tool (see Tools.of): bare hands for
## anything that is no tool.
func tool_record(hand := -1) -> Dictionary:
	var id := held(hand)
	var who = game.get("character")
	return Quality.tool_record(Tools.of(id), who.inventory.tool_quality(id) if id != "" and who != null else Quality.NORMAL)


## What the item in hand `hand` is used for (see Tools.use_of).
func use_of(hand := -1) -> String:
	return Tools.use_of(held(hand))


## Puts item `id` ("" for nothing) into hand `hand` (the hand in use for -1), which is
## then the hand in use; a tool the bag holds one of leaves the other hand. What the weapon in the other hand shoots
## (Tools.loads: an arrow by a bow) lies ready beside it, the weapon's hand in use still; taken so again (-1), it is
## put away.
func put_in_hand(id: String, hand := -1, say := true) -> void:
	var h := active if hand < 0 else hand
	if hand < 0 and Tools.loads(id, hands[active]):
		h = 1 - active
		if hands[h] == id:
			id = ""
	var loaded := Tools.loads(id, hands[1 - h]) or hand < 0 and h != active
	if id != "" and hands[1 - h] == id and _kept_in_hand(id) and game.character.count(id) < 2:
		hands[1 - h] = ""
	hands[h] = id
	active = 1 - h if loaded else h
	game.hud.refresh_hands()
	game.hud.refresh_bag()
	if say:
		game.hud.toast(Lang.line("%s: %s", ["[left_hand]" if h == 0 else "[right_hand]", Items.title(id) if id != "" else "[empty_n2]"]))


## Takes item `id` from the bag into the hand in use (the bag's «В руку»).
func hold(id: String) -> void:
	put_in_hand(id)


## Takes what lies in slot `i` of the hotbar (the bag's first row) into the hand in
## use; an empty slot empties the hand.
func select_slot(i: int) -> void:
	# A duel's hotbar holds the bag's weapons and medicine (Hud.duel_items) in place of its first row.
	if game.hud.dueling:
		var things: Array = game.hud.duel_items
		if i < things.size():
			put_in_hand(things[i], -1, false)
		return
	var s = game.character.slots()[i]
	var id: String = s[0] if s != null else ""
	if BuildMode.builds_with(id):
		game.build.enter(id)
		return
	if FarmMode.sows(id):
		game.farm.enter(id)
		return
	put_in_hand(id, -1, false)


## The hotbar slot holding what the hand in use holds, -1 for none.
func _slot_index() -> int:
	if game.hud.dueling:
		var things: Array = game.hud.duel_items
		return things.find(held())
	var slots: Array = game.character.slots()
	for i in Inventory.HOTBAR:
		if slots[i] != null and slots[i][0] == held():
			return i
	return -1


## What has left the bag (the last block placed, the last seed sown, a tool thrown
## away or broken) leaves the hand, which is bare then; a tool the bag holds one of is
## in one hand only.
func _check_hands() -> void:
	var inv = game.character.inventory
	var changed := false
	for h in 2:
		if hands[h] != "" and inv.count(hands[h]) == 0:
			# The last empty jar caught fireflies: the hand keeps the full one (Items.catches_to).
			var caught := Items.catches_to(hands[h])
			var gone: String = hands[h]
			hands[h] = caught if caught != "" and inv.count(caught) > 0 else ""
			# A tool that broke: the best of its class from the bag takes its place (AutoTool).
			if hands[h] == "":
				auto_tool.for_gone(h, gone)
			changed = true
	if hands[0] != "" and hands[0] == hands[1] and _kept_in_hand(hands[0]) and inv.count(hands[0]) < 2:
		hands[1 - active] = ""
		changed = true
	if changed:
		game.hud.refresh_hands()


## The next tool or light in the bag into the hand in use, after the last one nothing again.
func cycle_tool() -> void:
	var ids: Array = [""]
	for s in game.character.slots():
		if s != null and _kept_in_hand(s[0]) and not ids.has(s[0]):
			ids.append(s[0])
	var at := ids.find(held())
	put_in_hand(ids[(at + 1) % ids.size()])


## An instrument in the hand (decision 210): ends the melody the player plays (their own
## or one played along with, user 2026-12-15), else joins the melody someone near plays, else
## opens the music window.
func _play() -> void:
	if game.instruments != null and game.instruments.mine_playing():
		game.net.request(Protocol.PLAY_STOP, [])
		return
	var lead: int = game.instruments.lead_near() if game.instruments != null else 0
	if lead != 0:
		game.net.request(Protocol.PLAY_JOIN, [lead])
	else:
		game.hud.open_music(held())


## The rope with a hook in the hand thrown at the cliff under `pos` (Ropes.throw): the server finds its edge and
## where it hangs, or says why not.
func _throw_rope(pos: Vector2) -> void:
	if cooldown > 0.0:
		return
	var hit := pick(pos)
	if hit.is_empty():
		return
	cooldown = 0.5
	var cell: Vector3i = hit.cell
	if game.player != null:
		game.player.face_point((Vector3(cell) + Vector3(0.5, 0.5, 0.5)) * CELL)
	game.net.request(Protocol.ROPE_THROW, [cell])


## A thing set down straight from the hand (Tools.use_of "set") at `pos`: a cup on the trunk of the tree tapped, its
## crown tapped too; a ball on the cell tapped.
func _set_held(pos: Vector2) -> void:
	var cell: Variant = set_aim(pos)
	if cell != null:
		set_at(cell)


func set_at(cell: Vector3i) -> void:
	if cooldown > 0.0:
		return
	cooldown = 0.5
	if game.player != null:
		game.player.face_point((Vector3(cell) + Vector3(0.5, 0.5, 0.5)) * CELL)
	game.net.request(Protocol.PROP_PUT_AT, [held(), cell, game.props.view_turn(), false, -1])


## The cell a thing in the hand set down with no build mode is aimed at by a tap at `pos`, null for none: for a cup the
## trunk of the tree tapped (its crown too), for a ball the open cell before the face tapped.
func set_aim(pos: Vector2) -> Variant:
	var on_trunk := Placed.rest_of(held()) == Placed.ON_TRUNK
	var trunk: Variant = _sap_trunk_at(pos) if on_trunk else null
	if trunk != null:
		return trunk
	var hit := pick(pos)
	if hit.is_empty():
		return null
	var tree: Variant = game.actions.tree_of(hit.cell) if on_trunk else null
	return game.actions.trunk_cell(game.character, tree) if tree != null else hit.cell + hit.normal


## How near to a trunk's middle line (image pixels) a tap is on it, how high the trunk is tapped (cells), and how far
## from the player it is looked for (cells).
const TRUNK_TAP := 14.0
const TRUNK_HIGH := 5.0
const TRUNK_LOOK := 16


## The cell of the trunk giving sap (Placed.sap_trunks) drawn under screen point `pos`, null for none: a trunk is thicker
## than its cells, and its crown hangs before it.
func _sap_trunk_at(pos: Vector2) -> Variant:
	var view = game.view
	var at: Vector2 = (pos - view.container.global_position) / view.view_scale
	var best: Variant = null
	var best_d := TRUNK_TAP
	for col: Vector2i in game.placed.sap_trunks(Vector3i((game.player.position / CELL).floor()), TRUNK_LOOK):
		var foot: Vector3i = game.actions.trunk_cell(game.character, col)
		var low: Vector2 = view.image_of((Vector3(foot) + Vector3(0.5, 0.0, 0.5)) * CELL)
		var high: Vector2 = view.image_of((Vector3(foot) + Vector3(0.5, TRUNK_HIGH, 0.5)) * CELL)
		var d := Geometry2D.get_closest_point_to_segment(at, low, high).distance_to(at)
		if d < best_d:
			best_d = d
			best = foot
	return best


## A kite in the hand (Kites): launches it, or reels it in when it is up.
func _fly_kite() -> void:
	if cooldown > 0.0:
		return
	cooldown = 0.5
	game.net.request(Protocol.KITE, [])


## The bird call in the hand blown (Gestures.BIRD_CALL): a flock on its way that hears it comes down near.
func _blow_bird_call() -> void:
	if cooldown > 0.0:
		return
	cooldown = float(Gestures.BIRD_CALL.time)
	game.hud.make_gesture(Gestures.BIRD_CALL.name)


## Whether item `id` is one a hand keeps holding: a tool (of any class), a light (a torch),
## a musical instrument, a kite or a bird call.
func _kept_in_hand(id: String) -> bool:
	var item := Items.get_item(id)
	return item.get("tool", "none") != "none" or item.get("light", 0.0) > 0.0 or item.get("note_sound", "") != "" \
			or item.get("kite_line", 0.0) > 0.0 or item.get("bird_call", 0) > 0


## The walk by itself (TapWalk) ends.
func stop_walk() -> void:
	tap_walk.stop()


## The brush the server places blocks with (one of Tools.BRUSHES).
func brush_record() -> Dictionary:
	return Tools.BRUSHES[brush]


## What the action button does with the hand in use, for its label: what it would do in
## front of the player now (WorldActions.front_kind: drink at the water, gather berries
## with a torch in hand, dig once all round is gathered), else what the hand's tool is for.
func action_name() -> String:
	if game.carry != null and game.carry.busy():
		return game.carry.word()
	if work_lock.on:
		return "[stop]"
	if game.build.on:
		if game.build.auto:
			return "[stop]"
		# Blocks the eraser marked are taken down first (Plans.build): «Разобрать».
		if game.plans.taking_down(game.actions, game.character):
			return "[take_down]"
		return "[level]" if game.build.stroke_kind() == "flatten" else "[build]"
	if game.farm.on:
		return game.farm.button_name()
	if game.crew != null and game.crew.offered():
		return game.crew.word(game.crew.shown()[1]) if not game.crew.shown().is_empty() else "[stop]"
	match pond_kind():
		"pour":
			return "[pour_water]"
		"release":
			return "[release]"
	var said := use_word()
	if said != "":
		return said
	var item := Items.get_item(held()) if held() != "" else {}
	var tool: String = item.get("tool", "none")
	var kind := ""
	if game.actions != null and game.character != null:
		kind = game.actions.front_kind(game.character)
	match kind:
		"drink":
			return "[have_a_drink]"
		"fill":
			return "[fill_with_water]"
		"catch":
			return "[catch_fireflies]"
		"pan":
			return "[wash_sand]"
		"hit":
			return "[hit]"
		"take":
			return "[pick_up]"
		"chop":
			return "[chop]"
		"gather":
			return "[gather]"
		"mow":
			# Bare hands and what works as them pull the grass up; a blade cuts it.
			return "[mow]" if Tools.mows(Tools.of(held())) and tool != "none" else "[gather]"
		"dig":
			return "[dig]"
		"till":
			return "[till]"
		"water":
			return "[water_plants]"
		"reap":
			return "[reap]"
		"weed":
			return "[weed]"
		"feed", "shear", "milk":
			return TENDED[kind]
		"stroke":
			return "[stroke]"
		"stay":
			return "[stay]"
		"follow":
			return "[call]"
		"release":
			return "[release]"
		"launch":
			return "[launch]"
		"board":
			return "[sit]"
		"ashore":
			return "[ashore]"
	match tool:
		"axe":
			return "[chop]"
		"sword":
			return "[hit]"
		"scythe":
			return "[mow]"
		"pickaxe", "shovel":
			return "[dig]"
		"hoe":
			return "[till]"
		"can":
			return "[water_plants]"
		"sickle":
			return "[reap]"
		"ice":
			return "[cut_ice]"
		"rod":
			if game.character.bite:
				return "[hook]"
			return "[reel_in]" if game.character.line_cast() else "[cast]"
		"spear":
			return "[throw]"
		"snowball":
			return "[throw_snowball]"
		"bow", "sling":
			return "[shoot]"
	# Bare hands, and what works as them (a knife, a needle, a torch, a stick).
	return "[gather]"


## The word of what the hand in use does wherever it is used (see use_of: built, planted, set down, eaten,
## played...), "" for a tool or the bare hand, whose work is what is tapped or in front.
func use_word() -> String:
	match use_of():
		"place":
			return "[build]"
		"plant", "sow":
			return "[plant]"
		"prop":
			return "[place]"
		"set":
			return "[hang_it]" if Placed.rest_of(held()) == Placed.ON_TRUNK else "[place]"
		"eat":
			return "[drink]" if Items.food(held()) <= 0.0 else "[eat]"
		"heal":
			return "[bandage_up]"
		"sharpen":
			return "[sharpen]"
		"play":
			if game.instruments != null and game.instruments.mine_playing():
				return "[finish_playing]"
			return "[join_in]" if game.instruments != null and game.instruments.lead_near() != 0 else "[play_music]"
		"kite":
			return "[reel_in_kite]" if game.character.kite_up else "[fly_kite]"
		"bird_call":
			return "[blow_the_bird_call]"
	return ""


## The action button's label follows what is in front (action_name), this often in
## seconds: front_kind looks round the player, too much for every frame on a phone.
const LABEL_TIME := 0.25
var _label_clock := 0.0


## Sharpens the tool of the bag nearest to breaking with the whetstone in the hand in use (Whetstone.worst); with
## none that needs it, says so.
func _sharpen() -> void:
	if cooldown > 0.0:
		return
	cooldown = 0.5
	var i := Whetstone.worst(game.character.inventory, held())
	if i >= 0:
		game.net.request(Protocol.SHARPEN, [i])
	else:
		game.character.nag("sharpen", "[nothing_to_sharpen]")


## Eats one of the food in the hand in use from the bag, or puts on a bandage.
func _eat_held() -> void:
	if cooldown > 0.0:
		return
	var slots: Array = game.character.slots()
	for i in slots.size():
		if slots[i] != null and slots[i][0] == held():
			game.net.request(Protocol.EAT, [i]).then(_ate)
			cooldown = _hasted(0.5)
			game.player.work("", cooldown)
			return
	game.character.nag("no_food", Lang.line("[not_in_the_bag]", [Items.title(held())]))


## Whether the jump key or the jump button is held.
func jump() -> bool:
	return _own_jump() or tap_walk.jump()


## The jump button of a swimmer: a press of it dives, the next one comes up (the user's pick 2026-12-27), and it does not
## jump there. `jump`: what the body would be told; returns what it is told now. Under a window or the menu (`playing`
## false) nothing changes: the breath still goes.
func dive(jump: bool, playing: bool) -> bool:
	var pressed := _own_jump() and playing
	var fresh := (pressed or _jump_tapped and playing) and not _dive_was
	_jump_tapped = false
	_dive_was = pressed
	var body = game.player.body
	if not body.swimming or game.character.riding != "":
		return jump
	if fresh:
		if body.dives:
			body.dives = false
		elif body.can_dive(game.player.position):
			body.dives = true
		elif body.floats_up > 0.0:
			game.character.nag("dive", "[the_vest_keeps_you_up]")
		else:
			game.character.nag("dive", "[too_shallow_to_dive]")
	return false


var _dive_was := false


## Whether the player's own jump key or button is held (not the walk to a tap's).
func _own_jump() -> bool:
	return (Keys.held("jump") and not _typing()) or jump_held


## Whether the action key or the action button is held.
func acts() -> bool:
	return action_held or (Keys.held("act") and not _typing())


## The action held now does nothing until it is let go (it woke the character).
func hold_off_action() -> void:
	_hold_off = true


## Whether the player's own keys or stick push the body now.
func steered() -> bool:
	return Time.get_ticks_msec() - _steered_ms < STEERED_MS


## The hands struck bits of `stuff` off at `at` (world units; last_works).
func _worked(at: Vector3, stuff: int) -> void:
	last_works.push_front({"at": at, "stuff": stuff, "by": held(), "ms": Time.get_ticks_msec()})
	if last_works.size() > WORKS_KEPT:
		last_works.pop_back()
	works += 1


## A text field has the keys, the chat's, a sign's or a search over a window's list: they do not walk, jump or work.
## (Hud.typing is of the first two alone: the others are told by it that someone writes, PresenceWatch.)
func _typing() -> bool:
	if game.hud == null:
		return false
	var field: Control = game.get_viewport().gui_get_focus_owner()
	return game.hud.typing() or field is TextEdit or field is LineEdit and (field as LineEdit).is_editing()


func read_move() -> Vector2:
	var v := Vector2.ZERO
	if _typing():
		var stick: Vector2 = game.hud.stick_value() if touch else v
		if tap_walk.following():
			# A player followed is gone after while one writes to them, till the stick is pushed.
			if stick == Vector2.ZERO:
				return _walk_dir
			tap_walk.stop()
		return PixelView.world_dir(stick)
	if Keys.held("walk_left"):
		v.x -= 1.0
	if Keys.held("walk_right"):
		v.x += 1.0
	if Keys.held("walk_up"):
		v.y -= 1.0
	if Keys.held("walk_down"):
		v.y += 1.0
	if Keys.held("sneak"):
		# Held, the keys walk slowly: a quiet step the wary beasts notice nearer
		# (Character.QUIET_PACE, stalking).
		v = v.limit_length(1.0) * SNEAK
	if touch:
		v += game.hud.stick_value()
	# The benchmark's walk through new land (Benchmark._walk), as the keys would.
	v += bench_move
	# The keys and the stick stop a walk to a tap (TapWalk); without them it walks.
	if v != Vector2.ZERO:
		_steered_ms = Time.get_ticks_msec()
		far_tap.follow = {}
		if tap_walk.walking():
			tap_walk.stop()
			_walk_dir = Vector2.ZERO
	elif tap_walk.walking():
		return _walk_dir
	# The keys and the stick push the way they point on the screen, however the
	# camera is turned.
	return PixelView.world_dir(v)


## The cell the player's feet are in.
func feet() -> Vector3i:
	var p: Vector3 = game.player.position
	return Vector3i(floori(p.x / CELL), game.player.level(), floori(p.z / CELL))


## The column step the player faces (one of 8 ways).
func step() -> Vector2i:
	var turn: float = SpriteSheet.COMPASS.find(game.player.facing) / 8.0 * TAU
	return Tools.step_of(Vector2(-sin(turn), cos(turn)))


## The view ray through a screen point, in cells: [origin, direction] (for the build mode too).
func ray(screen_pos: Vector2) -> Array:
	return _ray(screen_pos)


func _ray(screen_pos: Vector2) -> Array:
	var view = game.view
	var vp_pos: Vector2 = (screen_pos - view.container.global_position) / view.view_scale
	if view.perspective:
		var through: Array = view.first_person_ray(vp_pos)
		return [through[0] / CELL, through[1]]
	var center: Vector2 = PixelView.plane_of(Vector2(view.camera.global_position.x, view.camera.global_position.z))
	var ray: Array = PixelView.view_ray(center, vp_pos - Vector2(view.image_size) * 0.5, game.world.size_y * CELL + 1.0)
	return [ray[0] / CELL, ray[1]]


## The cell under a screen point, as VoxelRaycast.cast returns it (empty if none); the bed under water, or the water's
## own surface with `water`. With `past_leaves` the cells of the crowns are passed through: they hang lower than the
## leaves are drawn (WorldData.blocks_body), before the trunk seen under them.
func pick(screen_pos: Vector2, past_leaves := false, water := false) -> Dictionary:
	if not game.ready_to_play:
		return {}
	var ray := _ray(screen_pos)
	var max_level: int = mini(game.chunks.cut_level, game.world.size_y - 1)
	# What the cut or the layers leave out lets the finger through to what shows behind it.
	var seen: Callable = game.chunks.seen_through()
	var w = game.world
	var skip := seen if not past_leaves else func(c: Vector3i) -> bool:
		return w.get_cell(c.x, c.y, c.z) == Mat.LEAVES or seen.is_valid() and seen.call(c)
	return VoxelRaycast.cast(w, ray[0], ray[1], 500.0, max_level, skip, water)


## The cell under a screen point the hand works (digs) there, as `pick`. In the view in layers the rock over a tunnel is cut
## away, and a dark slice of it shows over the wall behind the player: there the finger is on the tunnel's ceiling
## (CaveLayers.ceiling_at), met from below, when the hand reaches it, so a tap over the head digs up (the user's report
## 2026-12-23: since the cut moved behind the player, #1465, it dug the wall under the slice). `seen` is then the cell of
## that wall, whose top the frame goes round: the ceiling's own is cut away. With `anywhere` the ceiling may be out of
## reach. Water a tap is for (WaterAim) is met before its bed, unless `water` is false: {"cell": the water's top cell the
## hands go for, "normal", "seen": the one under the finger, "water": true}.
func pick_work(screen_pos: Vector2, water := true, anywhere := false) -> Dictionary:
	var wet: Dictionary = water_aim.at(screen_pos) if water else {}
	if not wet.is_empty():
		return {"cell": wet.cell, "normal": Vector3i.UP, "seen": wet.seen, "water": true}
	var hit := pick(screen_pos)
	if hit.is_empty() or not game.chunks.layers_on or hit.normal != Vector3i.UP:
		return hit
	var over: Vector3i = hit.cell + Vector3i.UP
	if not Mat.is_roof(game.world.get_cell(over.x, over.y, over.z)):
		return hit
	var reach: int = tool_record().reach
	var ceiling: Variant = CaveLayers.ceiling_at(game.world, hit.cell, reach)
	if ceiling == null or not anywhere and game.actions.too_far(game.character, ceiling, reach):
		return hit
	return {"cell": ceiling, "normal": Vector3i.DOWN, "seen": hit.cell}


## The cell under a screen point in the layer of cells across `normal` that holds
## `ref`, or null when the view does not cross it.
func on_plane(screen_pos: Vector2, ref: Vector3i, normal: Vector3i) -> Variant:
	return _on_plane(screen_pos, ref, normal)


func _on_plane(screen_pos: Vector2, ref: Vector3i, normal: Vector3i) -> Variant:
	var ray := _ray(screen_pos)
	var o: Vector3 = ray[0]
	var d: Vector3 = ray[1]
	var axis := 0 if normal.x != 0 else (1 if normal.y != 0 else 2)
	if absf(d[axis]) < 0.001:
		return null
	var p := o + d * ((ref[axis] + 0.5 - o[axis]) / d[axis])
	var cell := Vector3i(p.floor())
	cell[axis] = ref[axis]
	return cell


## A stroke of the hand with mouse `button` from screen point `pos`: digging (and all a tap
## on a cell does, `dig`) or placing; a digging one keeps to cell `at` when given (a bush), tapped on its `face`.
func _start_stroke(button: int, pos: Vector2, dig: bool, at: Variant = null, face := Vector3i.UP) -> void:
	stroke = {"button": button, "dig": dig, "pos": pos, "held": true, "pending": true, "normal": null,
		"first": Vector3i.ZERO, "last": Vector3i.ZERO, "axis": -1}
	if at is Vector3i:
		stroke.at = at
		stroke.face = face
	if cooldown <= 0.0:
		_run_stroke()


## A stroke of painting the land (Land.painting): the first square tapped says whether
## the stroke paints (not the player's land yet) or clears (theirs); each square the
## finger then goes over is painted or cleared alike.
func _start_paint(button: int, pos: Vector2) -> void:
	var hit := pick(pos)
	if _on_post_square(pos, hit):
		# One's own post or anything in its first square: ends painting.
		game.land.toggle_painting(false)
		return
	if hit.is_empty():
		return
	var sq := Territory.square_of(hit.cell)
	var claim: Dictionary = game.land.claim_of(sq)
	stroke = {"button": button, "dig": false, "pos": pos, "held": true, "pending": false, "paint": not game.land.own(claim),
		"square": sq}
	game.land.paint(sq, stroke.paint)


## Whether a tap at `pos`, on `target` (Gathering.target_at), starts marking the land: on one's own post or in its
## first square, on the ground or on what only stands there (a wall, a lamp). A chest, a door, a thing lying there
## answers its own tap.
func marks_land(pos: Vector2, target: Dictionary) -> bool:
	return game.land.has_own() and not game.gathering.answers(target) and _on_post_square(pos, pick(pos))


## Whether a tap at `pos` (`hit` the cell picked there) falls in the first square of a
## post of the player's (or their team's): on its ground, on the post, or on anything
## standing in the square up to the post's height, unless the world hides it.
func _on_post_square(pos: Vector2, hit: Dictionary) -> bool:
	if not hit.is_empty() and game.land.is_post_square(hit.cell):
		return true
	var ray := _ray(pos)
	var far := INF if hit.is_empty() else _enter(ray[0], ray[1], hit.cell)
	return game.land.hits_post_square(ray[0], ray[1], far)


func _run_stroke() -> void:
	stroke.pending = false
	if stroke.has("plan"):
		var on: Variant = _on_plane(stroke.pos, stroke.first, Vector3i.UP)
		if on != null:
			stroke.last = on
		return
	if stroke.has("paint"):
		var hit := pick(stroke.pos)
		if not hit.is_empty():
			var sq := Territory.square_of(hit.cell)
			if sq != stroke.square:
				stroke.square = sq
				game.land.paint(sq, stroke.paint)
		return
	if stroke.dig:
		# A rod casts or pulls once a tap, however long it is held.
		if stroke.get("once", false):
			return
		var hit := {}
		if stroke.has("at"):
			hit = {"cell": stroke.at, "normal": stroke.face}
		else:
			# A finger held on goes on with what it began: a drink does not turn into digging the bed once the thirst is
			# gone, nor digging into a drink.
			hit = pick_work(stroke.pos, stroke.get("water", true))
			if not stroke.has("water"):
				stroke.water = hit.has("water")
			elif stroke.water and not hit.has("water"):
				return
		var beast: Variant = shot_at(stroke.pos)
		if beast == null:
			beast = fish_aim.cell_at(stroke.pos)
		if beast != null:
			hit = {"cell": beast, "normal": Vector3i.UP}
		if not hit.is_empty():
			dig_at(hit.cell, hit.normal)
			stroke.once = Tools.can_fish(tool_record())
		return
	if stroke.normal == null:
		var hit := pick(stroke.pos)
		if hit.is_empty():
			return
		var normal: Vector3i = hit.normal
		var cell: Vector3i = hit.cell + normal
		stroke.normal = normal
		stroke.first = cell
		stroke.last = cell
		place_at(cell, normal)
		return
	var on: Variant = _on_plane(stroke.pos, stroke.last, stroke.normal)
	if on == null:
		return
	var to: Vector3i = _on_line(on)
	# A finger moves faster than a cell a frame: every cell on the way gets the brush.
	var from: Vector3i = stroke.last
	var steps: int = maxi(maxi(absi(to.x - from.x), absi(to.y - from.y)), absi(to.z - from.z))
	for i in range(1, steps + 1):
		var cell := Vector3i((Vector3(from) + Vector3(to - from) * (float(i) / steps)).round())
		stroke.last = cell
		place_at(cell, stroke.normal)


## Drops the stroke held, if any (the build mode coming or going).
func cancel_stroke() -> void:
	stroke = {}
	press.drop()
	if game.cursor != null:
		game.cursor.show_cells([], true)


## The fingers on the world are let go of with what they do: a card has come over the game and hears of their lifts from now
## on (Hud._let_go).
func let_go() -> void:
	fingers.clear()
	gestures.forget()
	cancel_stroke()


## The build mode's action button, down: builds one ghost cell near the player (the
## server picks it, Plans.build), at the pace of the hands.
func build_step() -> void:
	if cooldown > 0.0:
		return
	cooldown = WorldActions.IDLE_SWING
	game.net.request(Protocol.BUILD, []).then(_did_front)


## The farming mode's action button, down: does the work of one mark near the player
## (the server picks it, Plans.farm), at the pace of the hands; stops when nothing near
## can be done now.
func farm_step() -> void:
	if cooldown > 0.0:
		return
	cooldown = WorldActions.IDLE_SWING
	game.net.request(Protocol.FARM_WORK, []).then(_did_farm)


func _did_farm(done: Variant) -> void:
	if done is Dictionary and done.get("idle", false):
		game.farm.stop()
	_did_front(done)


## The mode the world's taps draw in: the farming mode when it is on, else the build
## mode (on or not).
func mode():
	return game.farm if game.farm != null and game.farm.on else game.build


## The nearest ghost cell of the blueprint under screen point `pos`, before the cell the
## view meets there and not above the cut; null for none.
func ghost_at(pos: Vector2) -> Variant:
	var cells: Dictionary = game.plans.cells
	if cells.is_empty():
		return null
	var ray := _ray(pos)
	var o: Vector3 = ray[0]
	var d: Vector3 = ray[1]
	var hit := pick(pos)
	var far := INF if hit.is_empty() else _enter(o, d, hit.cell)
	var best: Variant = null
	var top: int = game.chunks.top_level()
	for c: Vector3i in cells:
		if c.y > top or Plans.is_mark(cells[c]):
			continue
		var t := _enter(o, d, c)
		if t < far:
			far = t
			best = c
	return best


## pick with the blueprint's ghost blocks standing as blocks (BuildMode: a thing set down by
## the blueprint goes onto, against or into them, Placed.ghost_spot): the nearer of what the
## view meets and the ghost block the ray enters first (not above the cut), with the face it
## enters by as the normal.
func pick_planned(pos: Vector2, past_leaves := false) -> Dictionary:
	var hit := pick(pos, past_leaves)
	if game.plans.cell_count() == 0:
		return hit
	var ray := _ray(pos)
	var o: Vector3 = ray[0]
	var d: Vector3 = ray[1]
	var far := INF if hit.is_empty() else _enter(o, d, hit.cell)
	var best: Variant = null
	var top: int = game.chunks.top_level()
	for c: Vector3i in game.plans.cells:
		if c.y <= top and game.plans.block_at(c):
			var t := _enter(o, d, c)
			if t < far:
				far = t
				best = c
	if best == null:
		return hit
	return {"cell": best, "normal": BuildMode.face_in(Vector3(best), o, d)}


## The ghost thing of the blueprint (Plans.things) under screen point `pos`: one of its cells
## the ray enters before (or in) the cell the view meets there, not above the cut; {} for none.
func ghost_thing_at(pos: Vector2) -> Dictionary:
	if game.plans.no_things():
		return {}
	var ray := _ray(pos)
	var o: Vector3 = ray[0]
	var d: Vector3 = ray[1]
	var ends := _view_ends(pos, o, d)
	var nearest := INF
	var best := {}
	var top: int = game.chunks.top_level()
	for t: Dictionary in game.plans.things:
		# One to hang on a trunk is drawn out of its bark, off its cells (PlanThings).
		var off := BarkHang.off_of(game.placed, t)
		var end := _end_for(ends, t)
		for c: Vector3i in t.cells:
			if c.y > top:
				continue
			# A ghost door in a wall built fills the very cells the view meets.
			var at := _enter(o - off / CELL, d, c)
			if at <= minf(end, nearest) and at < INF:
				nearest = at
				best = t
	return best


## The thing set down (a placed thing or a light, within the hands' reach) under screen
## point `pos` in the build mode: one of the cells it fills (as high as it stands, a door's
## too) the ray enters before (or in) the cell the view meets there, not above the cut;
## {"prop": it, "at"} or {} for none. Not by a finger's radius on the screen as gathering
## is (Gathering.target_at): a tap beside a door does not take the door (user 2026-11-26).
func placed_at(pos: Vector2) -> Dictionary:
	var ray := _ray(pos)
	var o: Vector3 = ray[0]
	var d: Vector3 = ray[1]
	var ends := _view_ends(pos, o, d)
	var nearest := INF
	var best := {}
	var top: int = game.chunks.top_level()
	var me: Vector3 = game.player.position + Vector3(0.0, 0.5, 0.0)
	for e: Dictionary in game.placed.things + game.placed.lights:
		var mid: Vector3 = game.placed.center(e)
		if mid.distance_to(me) > WorldActions.HAND_REACH:
			continue
		# One hung on a trunk is drawn out of its bark, off its cells (Props.off_of).
		var off: Vector3 = game.props.off_of(e)
		# Never `typed = [..] if c else typed`: the untyped literal aborts the function, so a
		# light within reach left every thing untouchable in the build mode (the user's report,
		# 2026-11-29: nothing is taken up or moved).
		var cells: Array[Vector3i] = [e.cell]
		if not Placed.is_light(e):
			cells = game.placed.volume_of(e.item, e.cell, int(e.get("turn", 0)))
		var end := _end_for(ends, e)
		for c: Vector3i in cells:
			if c.y > top:
				continue
			var at := _enter(o - off / CELL, d, c)
			if at <= minf(end, nearest) and at < INF:
				nearest = at
				best = {"prop": e, "at": mid + off}
	return best


## How far along ray `o`, `d` of screen point `pos` (in cells) the view goes: [to the cell it meets, to the first one that
## is no crown's leaves] (pick); INF where it meets none.
func _view_ends(pos: Vector2, o: Vector3, d: Vector3) -> PackedFloat64Array:
	var hit := pick(pos)
	var end := INF if hit.is_empty() else _enter(o, d, hit.cell)
	if hit.is_empty() or game.world.get_cell(hit.cell.x, hit.cell.y, hit.cell.z) != Mat.LEAVES:
		return PackedFloat64Array([end, end])
	hit = pick(pos, true)
	return PackedFloat64Array([end, INF if hit.is_empty() else _enter(o, d, hit.cell)])


## Which of `ends` (_view_ends) the thing `e` is seen before: the cells of a crown do not hide one on a trunk.
func _end_for(ends: PackedFloat64Array, e: Dictionary) -> float:
	return ends[1] if ends[1] != ends[0] and BarkHang.on_trunk(game.placed, e) else ends[0]


## How far along ray `o`, `d` (in cells) it enters cell `c`; INF when it misses it.
static func _enter(o: Vector3, d: Vector3, c: Vector3i) -> float:
	var t0 := -INF
	var t1 := INF
	for axis in 3:
		var lo := float(c[axis])
		var hi := lo + 1.0
		if absf(d[axis]) < 0.000001:
			if o[axis] < lo or o[axis] > hi:
				return INF
			continue
		var a := (lo - o[axis]) / d[axis]
		var b := (hi - o[axis]) / d[axis]
		t0 = maxf(t0, minf(a, b))
		t1 = minf(t1, maxf(a, b))
	return t0 if t0 <= t1 and t1 >= 0.0 else INF


## A placing stroke with the line brush keeps to the way it first moved from its first
## cell; other brushes go anywhere in the plane.
func _on_line(cell: Vector3i) -> Vector3i:
	if not brush_record().get("line", false):
		return cell
	var d: Vector3i = cell - stroke.first
	if stroke.axis < 0:
		if d == Vector3i.ZERO:
			return cell
		var a := Vector3(absi(d.x), absi(d.y), absi(d.z))
		stroke.axis = 0 if a.x >= a.y and a.x >= a.z else (1 if a.y >= a.z else 2)
	var out: Vector3i = stroke.first
	out[stroke.axis] = cell[stroke.axis]
	return out


## `seconds` of a swing the client times itself, at the playtest pace of work
## (Character.haste; the server's replies come at it already, see Requests._do).
func _hasted(seconds: float) -> float:
	return seconds / maxf(1.0, game.character.haste)


## Takes on what a rule of WorldActions did with the hands: the wait until they swing
## again and the work the body plays. True if it did anything.
## When in a wash of a gold pan (shares of its time) the water splashes again, after the first (_did).
const WASH_SPLASHES := [0.45, 0.65, 0.85]


func _did(done: Variant, drawn := false) -> bool:
	if not done is Dictionary or done.is_empty():
		return false
	cooldown = done.swing
	# An arrow leaves the bow as it is loosed, on the third frame of the shot (STRIKE); a
	# thing thrown or a fish pulled out flies at once; a weapon drawn (WeaponAim, `drawn`) is loosed at once.
	var loosed := 0.0
	if done.has("work") and game.player.work_kind_for(done.work) == "aim" and not drawn:
		loosed = done.time * STRIKE
	var flying: Node3D = null
	if done.has("shot"):
		flying = game.props.fly_shot(done.shot, loosed)
		if done.get("caught", false):
			work_lock.caught(done.shot[0])
		if drawn and done.shot.size() > 3:
			_shot_sounds(done)
		elif done.get("hit", false) and done.shot.size() > 3:
			Vibration.play(game, "shot", loosed + float(done.shot[3]))
	# The animal struck flinches as the blow meets it, or as the shot reaches it (an arrow
	# leaves the bow `loosed` later).
	if done.has("animal") and game.creatures != null and game.wildlife != null:
		var a = game.wildlife.by_id(int(done.animal))
		var lands := _blow_lands(done) + (loosed if done.has("shot") else 0.0)
		if a != null:
			game.creatures.flinch(a, lands, game.player.position)
		else:
			# Gone already: the blow killed it, and its body falls as the blow lands.
			game.creatures.felled(int(done.animal), lands, game.player.position)
	if done.has("work"):
		if done.at.is_finite():
			_worked(done.at, int(done.stuff))
		game.player.work(done.work, done.time, done.at, STRIKE if drawn else 0.0)
		if game.fight_fx != null:
			game.fight_fx.struck(done, _blow_lands(done) + (loosed if done.has("shot") else 0.0), aim.last_share if held_on else 0.0, flying)
		if not (drawn and done.has("shot")):
			game.sound.work(done, game.player.work_kind, STRIKE)
		# Milk drums into the pail, two jets a jug.
		for k in 2 * int(done.get("milked", 0)):
			game.sound.play_later(done.time * (k + 0.5) / (2.0 * done.milked), "milk_jet", done.at)
		if done.stuff >= 0 and done.at.is_finite():
			if game.player.work_kind == "thrust" and done.stuff == Mat.WATER:
				game.effects.thrust(done.at, done.time * STRIKE, done.get("caught", false))
			else:
				game.effects.burst(done.at, done.stuff, done.time * STRIKE)
			if not done.has("placed"):
				Vibration.hit(game, done.time * STRIKE)
			else:
				Vibration.play(game, "block", done.time * STRIKE)
			# A gold pan swirled in the river splashes all through the wash (backlog 2г.31).
			if done.get("wash", false):
				for k: float in WASH_SPLASHES:
					game.effects.burst(done.at, done.stuff, done.time * k)
			# Hands shake a tree: its crown sways, leaves and what it had fall off (backlog 2г.2).
			if done.get("shake", false) and game.effects.trees != null:
				game.effects.tree_shaken(done.at, done.time * STRIKE, game.player.position)
			# Ore hidden behind the stone struck may glint through it (the miner's sense, OreSense).
			if not done.has("placed") and Mat.RECORDS[done.stuff].get("dig", "") == "pickaxe":
				game.props.ore_struck(Vector3i((done.at / CELL).floor()), done.time * STRIKE)
			# A tree shudders and drops a few leaves as the axe meets its trunk.
			if done.stuff == Mat.LOG and not done.has("placed") and game.effects.trees != null:
				game.effects.tree_hit(done.at, done.time * STRIKE, game.player.position)
		# A tree felled thuds down a moment after the last blow; a fish out, a crop in.
		if done.get("felled", false):
			Vibration.play(game, "tree", done.time * STRIKE + TREE_DOWN)
		if done.get("caught", false) or done.get("reaped", false):
			Vibration.play(game, "catch", done.time * STRIKE)
	return true


## The sounds of a drawn weapon's shot (`done`, its reply), let go now: a bow's string (a sling, a spear: their swing),
## the breath of its flight midway, and as it strikes home its soft crump, felt as a «тунн» (Vibration "shot").
func _shot_sounds(done: Dictionary) -> void:
	var from: Vector3 = done.shot[1]
	var to: Vector3 = done.shot[2]
	game.sound.play("bow_loose" if Tools.weapon(held()).get("tool", "") == "bow" else "swish", from)
	game.sound.play("shot_fly", from.lerp(to, 0.5), 1.0, clampf(1.4 - float(done.shot[3]), 0.8, 1.3))
	if done.get("hit", false):
		var lands := _blow_lands(done)
		game.sound.play_later(lands, "shot_hit", done.at if done.at.is_finite() else to)
		Vibration.play(game, "shot", lands)
	elif not Tools.bursts(Items.get_item(done.shot[0])):
		# (A snowball is heard as it breaks up: Props.fly_shot.)
		game.sound.play_later(float(done.shot[3]), "shot_land", to)


## A drawn weapon's shot came back (WeaponAim.release): played as any work, loosed at once.
func shot_done(done: Variant) -> void:
	if not _did(done, true):
		cooldown = WorldActions.IDLE_SWING


## Seconds until blow `done` (a reply of WorldActions.strike or shoot) meets the animal:
## at STRIKE of the swing, or, for a shot, when it flies past it on its way to where it
## lands (Props.fly_shot).
static func _blow_lands(done: Dictionary) -> float:
	if not done.has("shot") or done.shot.size() < 4 or not done.at.is_finite():
		return done.time * STRIKE
	var from: Vector3 = done.shot[1]
	var whole: float = from.distance_to(done.shot[2])
	return float(done.shot[3]) * (from.distance_to(done.at) / whole if whole > 0.001 else 1.0)


## How near the point on the screen an animal must be drawn for a tap with a bow, a sling or
## a spear to shoot at it, in pixels of the world image (a finger, a mouse pointer).
const SHOT_FINGER := 16.0
const SHOT_POINTER := 9.0


## The cell of the animal drawn nearest screen point `pos` within the range of the weapon
## in hand, for a tap that shoots at it, or null: one up a tree is drawn high over its
## foot, and the cell the tap finds there is the ground behind it, the other way.
func shot_at(pos: Vector2) -> Variant:
	var a = animal_at(pos)
	return Vector3i((a.pos / CELL).floor()) if a != null else null


## The animal (of the client's Wildlife) drawn nearest screen point `pos` within the range of the weapon that
## shoots in hand (see shot_at), null for none.
func animal_at(pos: Vector2):
	var arm := Tools.weapon(held())
	if not Tools.shoots(arm) or game.wildlife == null or game.player == null:
		return null
	var view = game.view
	var vp_pos: Vector2 = (pos - view.container.global_position) / view.view_scale
	var me: Vector3 = game.player.position
	var reach: float = float(arm.range) * CELL
	var best: Variant = null
	var best_d: float = SHOT_FINGER if touch else SHOT_POINTER
	for a in game.wildlife.animals:
		if a.gone or a.flying or Vector2(a.pos.x - me.x, a.pos.z - me.z).length() > reach:
			continue
		var d: float = view.image_of(a.pos + Vector3(0.0, a.lift + 0.3, 0.0)).distance_to(vp_pos)
		if d < best_d:
			best_d = d
			best = a
	return best


## How near the point on the screen (pixels of the world image) an animal's middle must be drawn for a tap to be a tap
## on it (tame_at, tended_at), by a finger or a pointer: nearer than for a shot, so the ground of a yard full of hens
## is still tapped. The middle of a small one is a point BEAST_MIDDLE (world units) over its feet, of a bigger one as
## much of its body as is farther than that from its edges.
const BEAST_FINGER := 12.0
const BEAST_POINTER := 8.0
const BEAST_MIDDLE := 0.3


## The animal tapped at screen point `pos`, of those `may` (a call of one) lets through: the one whose middle is drawn
## nearest, null for none and where a thing to take or open is drawn nearer the point.
func _beast_at(pos: Vector2, may: Callable):
	# A server's animals are there before play begins, their pictures only from then on (Creatures.watch).
	if game.wildlife == null or game.player == null or not game.ready_to_play:
		return null
	var view = game.view
	var vp_pos: Vector2 = (pos - view.container.global_position) / view.view_scale
	var best: Variant = null
	var best_d: float = BEAST_FINGER if touch else BEAST_POINTER
	for a in game.wildlife.animals:
		if a.gone or a.flying:
			continue
		var body: Vector2 = game.creatures.looks[a.kind].body
		var low: Vector2 = view.image_of(a.pos + Vector3(0.0, a.lift + BEAST_MIDDLE, 0.0))
		var top: Vector2 = view.image_of(a.pos + Vector3(0.0, a.lift + maxf(BEAST_MIDDLE, body.y - BEAST_MIDDLE), 0.0))
		var half := maxf(0.0, body.x * 0.5 - BEAST_MIDDLE) * PixelView.PIXELS_PER_UNIT
		# Of two bodies under the finger the one whose middle is nearer.
		var d := vp_pos.distance_to(Vector2(clampf(vp_pos.x, low.x - half, low.x + half), clampf(vp_pos.y, top.y, low.y))) \
				+ 0.01 * vp_pos.distance_to((low + top) * 0.5)
		if d < best_d and may.call(a):
			best_d = d
			best = a
	if best == null:
		return null
	var thing: Dictionary = game.gathering.target_at(pos)
	if thing.has("at") and view.image_of(thing.at).distance_to(vp_pos) < best_d:
		return null
	return best


## The tame animal under screen point `pos` whose card a tap there opens (AnimalCard), null for none. Not with a
## weapon in the hand or what acts on the animal (tended_at).
func tame_at(pos: Vector2):
	if not Tools.weapon(held()).is_empty():
		return null
	var a: Variant = _beast_at(pos, func(b) -> bool: return b.owner >= 0)
	return a if a != null and by_hand(a) == "" else null


## The animal under screen point `pos` a tap there tends with what the hand in use holds (by_hand), null for none. A wild
## one only within the hand's reach: walked up to, it runs.
func tended_at(pos: Vector2):
	return _beast_at(pos, func(b) -> bool: return by_hand(b) != "" and (b.owner >= 0 or not _beyond(b, WorldActions.ASKS.hand)))


## The words of what a hand does to an animal (by_hand).
const TENDED := {"feed": "[feed]", "shear": "[shear]", "milk": "[to_milk]"}


## What the hand in use does to animal `a` (WorldActions.by_hand): "feed", "shear", "milk" or "".
func by_hand(a) -> String:
	return game.actions.by_hand(game.character, a) if game.actions != null else ""


## Whether animal `a` stands farther from the player than `reach` (world units over the ground, past its body).
func _beyond(a, reach: float) -> bool:
	return Vector2(a.pos.x - game.player.position.x, a.pos.z - game.player.position.z).length() - a.radius > reach


## Asks `what` (WorldActions.ASKS) of animal `a`: a hand wanted (stroked, taken up, given what it holds) beyond its
## reach, the body walks up to it first (TapWalk).
func tend(a, what: String) -> void:
	var reach: float = WorldActions.ASKS[what]
	if reach <= WorldActions.TOUCH_REACH and _beyond(a, reach) and tap_walk.worth(a.pos, reach):
		tap_walk.start(a.pos, reach, Vector3i((a.pos / CELL).floor()), _tend_now.bind(a.id, what))
		return
	_tend_now(a.id, what)


func _tend_now(id: int, what: String) -> void:
	_wait_reply()
	game.net.request(Protocol.TEND, [id, what]).then(_did)


## The cell a tap on training thing `target` (Placed.trains) works at: a target's middle with a weapon that shoots,
## a dummy's with a weapon or the bare hand; null for anything else.
func training_aim(target: Dictionary) -> Variant:
	if not target.has("prop") or not Placed.trains(target.prop):
		return null
	var arm := Tools.weapon(held())
	var mid := Vector3i((Placed.center(target.prop) / CELL).floor())
	if Placed.is_target(target.prop):
		return mid if Tools.shoots(arm) else null
	return mid if not arm.is_empty() or tool_record().tool == "hand" else null


## Works at `cell`, tapped on its face `normal`, with the hand in use (see
## WorldActions.dig_at). True if anything was done.
func dig_at(cell: Vector3i, normal: Vector3i) -> bool:
	_wait_reply()
	auto_tool.for_cell(cell, normal)
	var r = game.net.request(Protocol.DIG, [cell, normal]).then(_did)
	return r.done and r.value is Dictionary and not r.value.is_empty()


## Mends cracked built cell `cell` with a swing of the hand's tool (building decay, see
## Decay.mend). True if it was mended.
func mend(cell: Vector3i) -> bool:
	_wait_reply()
	var r = game.net.request(Protocol.MEND, [cell]).then(_did)
	return r.done and r.value is Dictionary and not r.value.is_empty()


## Places the block in the hand in use with the brush around `center`, across face
## `normal`, below the cut (see WorldActions.place_at). Returns how many were placed.
func place_at(center: Vector3i, normal: Vector3i) -> int:
	_wait_reply()
	var r = game.net.request(Protocol.PLACE, [center, normal, game.chunks.top_level()]).then(_did)
	return r.value.get("placed", 0) if r.done and r.value is Dictionary else 0


## Over a socket the reply with the swing's wait comes later: until it does, a held
## stroke waits as long as it takes to try again, rather than asking every frame (the
## server would refuse those anyway, Requests.paced). Over the loop the reply sets it at once.
func _wait_reply() -> void:
	if game.link.socket != null:
		cooldown = maxf(cooldown, WorldActions.IDLE_SWING)


func _can_place(cell: Vector3i) -> bool:
	return game.actions.can_place(game.character, cell, game.chunks.top_level())


## The player told of as number `was` till now, a shape in the dark, is player `id` (Mirror): a weapon aimed at them stays so.
func known_as(was: int, id: int) -> void:
	aim.known_as(was, id)


## A blow of a sword or a knife held on (WeaponAim.begin_blow) let go: struck as a press of the action button.
func blow_now() -> void:
	if game.character == null or game.player == null:
		return
	held_on = true
	act_in_front()


## The action button: works in front of the player with the hand in use (see
## WorldActions.act_in_front); a workbench or a campfire is set down, food eaten.
func act_in_front() -> void:
	# A full bucket over a pit, a fish over water: the server's pond work (WorldActions.pond_work), not a drink or a meal.
	if pond_kind() != "":
		cooldown = WorldActions.IDLE_SWING
		game.net.request(Protocol.FRONT, [game.chunks.cut_level]).then(_did_front)
		return
	match use_of():
		"prop":
			game.build.enter(held())
			cooldown = 0.5
			return
		"plant", "sow":
			game.farm.enter(held())
			cooldown = 0.5
			return
		"eat", "heal":
			_eat_held()
			return
		"sharpen":
			_sharpen()
			return
		"play":
			_play()
			cooldown = 0.5
			return
		"kite":
			_fly_kite()
			return
		"bird_call":
			_blow_bird_call()
			return
		"set":
			game.net.request(Protocol.PROP_PUT, [held(), -1, game.chunks.top_level(), game.props.view_turn()])
			cooldown = 0.5
			return
	if fish_aim.thrust():
		return
	if aim.shoots() and front_body() != "lies" and aim.begin(WeaponAim.ACTION):
		# A bow, a sling or a spear is drawn while the button is held and shoots as it is let go (WeaponAim).
		return
	# A sword's strong blow is the sword's (WorldActions.strong_blow): no axe taken for the tree before it.
	# Nor is the tool changed in the middle of a fight.
	if not (aim.strong() and aim.last_share >= WorldActions.STRONG_FROM) and not aim.melee_locked():
		auto_tool.for_front()
	aim.last_share = 0.0
	# Until the reply (at once over the loop), as long as it takes to try again, not every frame.
	cooldown = WorldActions.IDLE_SWING
	game.net.request(Protocol.FRONT, [game.chunks.cut_level]).then(_did_front)


## What a click at screen point `pos` does with a pond (pond_kind: "pour", "release" or "") with the player turned
## to the cell under it, a cell or two away: a full bucket poured into the pit there, a live fish let out into the
## water (the user's pick 2026-12-17: the mouse does it as the action button does). With `keep` the player is left
## turned that way when there is pond work, else the way they faced is put back.
func pond_at(pos: Vector2, keep := false) -> String:
	if game.actions == null or game.character == null or game.player == null or held() == "" or use_of() != "eat":
		return ""
	var hit := pick(pos)
	if hit.is_empty():
		return ""
	# The open cell before the face under the pointer: a pit's floor is mostly hidden by its near rim, its far wall shows.
	var at: Vector3i = hit.cell + hit.normal
	var p: Vector3 = game.player.position / CELL
	var to := Vector2(at.x + 0.5 - p.x, at.z + 0.5 - p.z)
	if to.length() < POND_CLICK_NEAR or to.length() > POND_CLICK_FAR:
		return ""
	var was: String = game.player.facing
	game.player.facing = SpriteSheet.direction_of(to)
	var kind := pond_kind()
	if not keep or kind == "":
		game.player.facing = was
	return kind


## How far from the player's middle, in cells, a click with a bucket or a fish may be for pond work (pond_at).
const POND_CLICK_NEAR := 0.3
const POND_CLICK_FAR := 2.5


## A click at `pos` with pond work there (pond_at): the player turns to it, the server hears the new way at once
## (it judges the pit in front by it), then the action button's pond work goes.
func _pond_click(pos: Vector2) -> void:
	if cooldown > 0.0 or pond_at(pos, true) == "":
		return
	game.mirror.send_input()
	act_in_front()


## What the action button does with a pond in front (WorldActions.pond_kind): "pour", "release" or "".
func pond_kind() -> String:
	if game.actions == null or game.character == null or held() == "" or use_of() != "eat":
		return ""
	return game.actions.pond_kind(game.character)


## What the action button would do to a beast's body before the feet (WorldActions.take_body):
## "lies" it takes it, "falls" it waits for it (its death still drawn, Creatures.falling),
## "" it does something else.
func front_body() -> String:
	if game.actions == null or game.character == null:
		return ""
	var who = game.character
	var body: Array = game.actions.body_ahead(who)
	if body.is_empty():
		return ""
	var key := [who.feet(), who.facing_step(), held(), body]
	var now := Time.get_ticks_msec()
	if key != _body_for or now >= _body_until:
		if game.actions.front_kind(who) != "take":
			_body_for = []
			return ""
		_body_for = key
		_body_until = now + int(LABEL_TIME * 1000.0)
	if game.creatures != null and game.creatures.falling(body[0], game.world.drops[body[0]][body[1]]):
		return "falls"
	return "lies"


## What the action button did (see act_in_front).
func _did_front(done: Variant) -> void:
	if not _did(done):
		# Too tired to swing: try again a little later, not every frame.
		cooldown = WorldActions.IDLE_SWING


## Something was eaten (or not: `done` false).
func _ate(done: Variant) -> void:
	if done is bool and done:
		game.sound.play("eat", game.player.position)


## The cells the action button would work on now, for the cursor frame.
func _front_preview() -> Array[Vector3i]:
	var actions = game.actions
	var who = game.character
	match use_of():
		"place":
			var ghost: Array[Vector3i] = game.plans.near(who)
			if not ghost.is_empty():
				return [ghost[0]]
			for cell: Vector3i in actions.front_place_cells(who):
				if _can_place(cell):
					return [cell]
			return []
		"plant", "sow":
			var spot: Variant = actions.plant_spot(who, held())
			var cells: Array[Vector3i] = []
			if spot != null:
				cells.append(spot)
			return cells
		"prop", "eat", "heal", "sharpen", "play", "set":
			return []
	if front_body() != "":
		# A beast's body before the feet is taken up (WorldActions.take_body), no cell worked.
		return []
	var work: Dictionary = actions.front_choice(who)
	if work.has("trunk"):
		return [work.trunk]
	if work.has("bush"):
		return [work.bush]
	if work.has("tree"):
		return [actions.trunk_cell(who, work.tree)]
	var out: Array[Vector3i] = []
	out.assign(work.get("mow", work.get("dig", [])))
	return out


## Frames what a tap at `screen_pos` would work on: the cells to dig, cut or fill, red
## when nothing can be done there.
func _show_preview(screen_pos: Vector2, dig: bool) -> void:
	if stroke.has("prop") or stroke.has("ghost_thing"):
		# A thing dragged frames where it goes itself (BuildMode.drag).
		return
	if stroke.has("plan"):
		mode().show_stroke(stroke)
		return
	if stroke.has("paint"):
		# The land marked is seen by its own lines (LandView).
		game.cursor.show_cells([], true)
		return
	if stroke.is_empty() and not mode().on and not aim.shoots() and fish_aim.cell_at(screen_pos) == null:
		var far := far_tap.plan(screen_pos)
		if not far.is_empty():
			# What a tap there walks to.
			game.cursor.show_cells([far.cell], far.word[1], far.top)
			return
	var hit := pick_work(screen_pos) if dig and not mode().on else pick(screen_pos)
	if hit.is_empty():
		game.cursor.show_cells([], true)
		return
	if mode().on:
		# Where a stroke would begin.
		var at: Dictionary = mode().start_hit(screen_pos, hit) if mode() == game.build else hit
		game.cursor.show_boxes([mode().start_cell(at if not at.is_empty() else hit)], [])
		return
	var actions = game.actions
	var who = game.character
	var cell: Vector3i = hit.cell
	if use_of() == "set":
		var aimed: Variant = set_aim(screen_pos)
		if aimed != null:
			var spot: Variant = game.placed.put_spot(who, held(), aimed, game.chunks.top_level(), game.props.view_turn())[0]
			var there: Array[Vector3i] = [spot if spot != null else aimed]
			game.cursor.show_cells(there, spot != null and Placed.in_reach(who, aimed))
		return
	if hit.has("water"):
		game.cursor.show_cells([hit.seen], true, true)
		return
	if dig:
		var t := tool_record()
		var m: int = game.world.get_cell(cell.x, cell.y, cell.z)
		var near: bool = not actions.too_far(who, cell, t.reach)
		var tree: Variant = actions.tree_of(cell)
		if tree != null and (t.tool in ["axe", "hand"] or m == Mat.LOG):
			var trunk: Vector3i = actions.trunk_cell(who, tree)
			if Tools.can_chop(t):
				near = not actions.too_far(who, trunk, t.reach)
			var ok: bool = near and (t.tool == "axe" and not actions.too_hard(trunk, int(t.power))
				or t.tool == "hand" and actions.useful(who, {"tree": tree}))
			game.cursor.show_cells([trunk if t.tool == "axe" else cell], ok)
			return
		if Tools.mows(t) and actions.can_mow(cell, t):
			# Typed: `actions` is untyped, so a bare [cell] reaches it as an untyped Array.
			var order: Array[Vector3i] = [cell]
			var mown: Array[Vector3i] = actions.mow_targets(who, order, t)
			game.cursor.show_cells(mown if not mown.is_empty() else [cell], not mown.is_empty())
			return
		var cells: Array[Vector3i] = actions.dig_targets(who, Tools.area_cells(cell, hit.normal), t)
		var ok: bool = m != Mat.AIR and actions.works(t, cell) and near and cell.y > 0
		if hit.has("seen"):
			game.cursor.show_cells([hit.seen], ok, true)
		else:
			game.cursor.show_cells(cells if ok else [cell], ok)
		return
	var normal: Vector3i = hit.normal
	if not stroke.is_empty() and stroke.normal != null:
		normal = stroke.normal
		var on: Variant = _on_plane(screen_pos, stroke.last, normal)
		if on == null:
			return
		cell = on
	else:
		cell += normal
	var cells: Array[Vector3i] = []
	for c in Tools.brush_shape(cell, normal, brush_record()):
		if _can_place(c):
			cells.append(c)
	game.cursor.show_cells(cells if not cells.is_empty() else [cell], not cells.is_empty())


## With a mouse, frames what the hand in use would work on and, with the playtest switch
## «debug_tips», names the cell under the pointer and what the buttons do with it. On a touch screen the debug hint of a tap
## (see tap) goes away after a while.
func update_tip(delta: float) -> void:
	tip_clock += delta
	if touch:
		if _touch_tip_clock > 0.0:
			_touch_tip_clock -= delta
			if _touch_tip_clock <= 0.0 or not game.settings.debug_tips:
				_touch_tip_clock = 0.0
				game.hud.show_tip(Vector2.ZERO, "")
		return
	if tip_clock < TIP_INTERVAL or mouse_pos.x < 0.0:
		return
	tip_clock = 0.0
	_show_preview(mouse_pos, stroke.dig if not stroke.is_empty() else use_of() != "place")
	# The cell hint over the ground only with the playtest switch; else the words of the mouse's buttons and the
	# action key once the pointer has stayed a second in one frame, or at once while the hint key (Alt) is held
	# (the user's picks 2026-12-17; «Подсказки действий» off: only with the key).
	game.hud.show_tip(mouse_pos, _tip_text(mouse_pos) if game.settings.debug_tips else "")
	var frame: Array = game.cursor.framed()
	var key := [frame, hands.duplicate(), active, mode().on]
	var now := Time.get_ticks_msec()
	if key != _words_key:
		_words_key = key
		_words_since = now
	var due := Keys.held("action_hint") or action_hints and now - _words_since >= WORDS_WAIT_MS
	var shown: bool = due and not frame.is_empty() and stroke.is_empty() and not mode().on \
		and not game.settings.debug_tips and not game.hud.covers(mouse_pos)
	game.hud.show_action_tip(words.at(mouse_pos) if shown else {})


## The hint for screen point `pos`: the thing to gather there, else the cell and what the
## hands do with it, with the debug lines when the playtest switch is on.
func _tip_text(pos: Vector2) -> String:
	var target: Dictionary = game.gathering.target_at(pos)
	var hit := pick_work(pos)
	var lines := []
	if not target.is_empty():
		lines.append(game.gathering.describe(target))
	elif not hit.is_empty():
		var cell: Vector3i = hit.cell
		var m: int = game.world.get_cell(cell.x, cell.y, cell.z)
		lines.append(Lang.f("[level_n2]", [Mat.NAMES[m], cell.y]))
		for h in 2:
			lines.append(Lang.f("[lmb_s]" if h == 0 else "[rmb_s]", [words.cell_word(h, cell, hit.normal)[0]]))
	if game.settings.debug_tips:
		if not target.is_empty():
			lines.append(Lang.f("[target]", [", ".join(target.keys())]))
		if not hit.is_empty():
			lines.append_array(_debug_lines(hit.cell, hit.normal))
	return "\n".join(lines)


## What the rules see at `cell` (tapped on face `normal`) for the hand in use, for the
## debug hint: the cell, what grows on it, and each check WorldActions.dig_at goes through.
func _debug_lines(cell: Vector3i, normal: Vector3i) -> Array:
	var w = game.world
	var actions = game.actions
	var who = game.character
	var m: int = w.get_cell(cell.x, cell.y, cell.z)
	var up: int = w.get_cell(cell.x, cell.y + 1, cell.z)
	var out := [Lang.f("[v_face_v]", [cell, normal]), Lang.f("[above_it]", [Mat.RECORDS[m].id, Mat.RECORDS[up].id])]
	var plants: Array = actions.Grass.plants_on(w, cell.x, cell.y, cell.z)
	if not plants.is_empty():
		out.append(Lang.f("[growing]", [", ".join(plants)]))
	var turf: Variant = w.turf_at(cell)
	if turf != null:
		out.append(Lang.f("[turf]", [("[mown]" if turf == "" else turf)]))
	var tree: Variant = actions.tree_of(cell)
	if tree != null:
		out.append(Lang.f("[tree_v]", [tree]))
	var t := tool_record()
	var mow: bool = Tools.mows(t) and actions.can_mow(cell, t)
	out.append(Lang.f("[reach_cut_dig]", [t.id if t.has("id") else t.tool,
		"[yes_n2]" if actions.too_far(who, cell, t.reach) else "[no_n2]", "[yes_n2]" if mow else "[no_n2]",
		actions.mow_targets(who, [cell] as Array[Vector3i], t).size() if mow else 0,
		"[yes_n2]" if m != Mat.AIR and actions.works(t, cell) else "[no_n2]", actions.dig_targets(who, Tools.area_cells(cell, normal), t).size()]))
	return out
