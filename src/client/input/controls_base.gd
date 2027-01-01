extends RefCounted
## The controls' first part (Controls, a chain of parts by topic): the fields, what is held and taken in hand, the ray
## from the screen into the world and the cell under it.

const Mat := preload("res://src/shared/content/materials.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const VoxelRaycast := preload("res://src/shared/world/voxel_raycast.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const GroundShift := preload("res://src/client/common/ground_shift.gd")
const Tack := preload("res://src/shared/game/beasts/tack.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const CaveLayers := preload("res://src/client/world/cave_layers.gd")
const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Drawings := preload("res://src/shared/game/placed/drawings.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const BuildMode := preload("res://src/client/input/building/build_mode.gd")
const FarmMode := preload("res://src/client/input/building/farm_mode.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const LookSwipe := preload("res://src/client/input/touch/look_swipe.gd")
const CameraGestures := preload("res://src/client/input/touch/camera_gestures.gd")
const Keys := preload("res://src/client/input/keys.gd")
const PointerWords := preload("res://src/client/input/touch/pointer_words.gd")
const AutoTool := preload("res://src/client/input/work/auto_tool.gd")
const FarTap := preload("res://src/client/input/pilot/far_tap.gd")
const ThingPress := preload("res://src/client/input/touch/thing_press.gd")
const MarkerWalk := preload("res://src/client/input/pilot/marker_walk.gd")
const WeaponAim := preload("res://src/client/input/work/weapon_aim.gd")
const FishAim := preload("res://src/client/input/work/fish_aim.gd")
const WaterAim := preload("res://src/client/input/work/water_aim.gd")
const WorkLock := preload("res://src/client/input/work/work_lock.gd")
const FollowWalk := preload("res://src/client/input/pilot/follow_walk.gd")
const Shield := preload("res://src/client/input/work/shield.gd")
const Dash := preload("res://src/client/input/work/dash.gd")
const Guards := preload("res://src/shared/game/people/guards.gd")
const SelfCare := preload("res://src/client/input/work/self_care.gd")
const Autopilot := preload("res://src/client/input/pilot/autopilot.gd")
## The share of the walking pace the keys walk at while the key of stalking is held
## (Keys "sneak"): under Character.QUIET_PACE, so the step is quiet.
const SNEAK := 0.4
const CELL := WorldData.CELL
## The keys or the stick let go this long ago still count as pushing (steered), ms.
const STEERED_MS := 150

var game
var touch := false
var show_help := true
## The right tool from the bag into the hand by itself (AutoTool, the setting `auto_tool`).
var auto_tool: AutoTool
## Walking to what was tapped beyond the reach (TapWalk, the setting `tap_walk`), to a marker far off («Идти сюда» on the
## map, MarkerWalk) and after another player (FollowWalk), and its way this frame.
var tap_walk: MarkerWalk
var _walk_dir := Vector2.ZERO
## What a tap on what is far leads to (FarTap).
var far_tap: FarTap
var words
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
## The action that woke the character (SleepScreen) does nothing until it is let go.
var _hold_off := false
## A press on a thing (a chest, a station, a door, a sign, what lies on the ground, a boat: see tap), which acts as it lifts,
## or held opens the thing's card (ThingPress).
var press: ThingPress
## Swipes that turn the first-person view (CameraRig.first_person), and its taps.
var look: LookSwipe
## Two fingers on the world that turn and zoom the camera from above.
var gestures: CameraGestures
## A weapon drawn and aimed, the one aimed at locked on and outlined (WeaponAim).
var aim: WeaponAim
## The shield in a hand raised and lowered (Shield).
var shield: Shield
## The dash out of a blow's way (Dash).
var dash: Dash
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
	shield = Shield.new(g)
	dash = Dash.new(g)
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


## The interface gave `_control` the keys (Viewport.gui_focus_changed).
func _on_gui_focus(_control: Control) -> void:
	_gui_took_keys = true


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
## put away. So does a shield go into the hand beside the weapon's, which stays in use.
func put_in_hand(id: String, hand := -1, say := true) -> void:
	var h := active if hand < 0 else hand
	if hand < 0 and (Tools.loads(id, hands[active]) or Guards.share_of(id) > 0.0):
		h = 1 - active
		if hands[h] == id:
			id = ""
	var loaded := Tools.loads(id, hands[1 - h]) or hand < 0 and h != active or Guards.share_of(id) > 0.0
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


## Whether item `id` is one a hand keeps holding: a tool (of any class), a light (a torch),
## a musical instrument, a kite, a bird call or a sky lantern.
func _kept_in_hand(id: String) -> bool:
	var item := Items.get_item(id)
	return item.get("tool", "none") != "none" or item.get("light", 0.0) > 0.0 or item.get("instrument", {}).get("sound", "") != "" \
			or item.get("kite", {}).get("line", 0.0) > 0.0 or item.get("bird_call", 0) > 0 or item.get("sky_lantern", {}).get("kind", "") != ""


## The walk by itself (TapWalk) ends.
func stop_walk() -> void:
	tap_walk.stop()


## The brush the server places blocks with (one of Tools.BRUSHES).
func brush_record() -> Dictionary:
	return Tools.BRUSHES[brush]


## Whether the action key or the action button is held.
func acts() -> bool:
	return action_held or (Keys.held("act") and not _typing())


## The action held now does nothing until it is let go (it woke the character).
func hold_off_action() -> void:
	_hold_off = true


## Whether the player's own keys or stick push the body now.
func steered() -> bool:
	return Time.get_ticks_msec() - _steered_ms < STEERED_MS


## A text field has the keys, the chat's, a sign's or a search over a window's list: they do not walk, jump or work.
## (Hud.typing is of the first two alone: the others are told by it that someone writes, PresenceWatch.)
func _typing() -> bool:
	if game.hud == null:
		return false
	var field: Control = game.get_viewport().gui_get_focus_owner()
	return game.hud.typing() or field is TextEdit or field is LineEdit and (field as LineEdit).is_editing()


## The stick and the walking keys as they are pushed on the screen (Dash).
func pushed() -> Vector2:
	var v: Vector2 = game.hud.stick_value() if touch else Vector2.ZERO
	if not _typing():
		v += Vector2(float(Keys.held("walk_right")) - float(Keys.held("walk_left")),
			float(Keys.held("walk_down")) - float(Keys.held("walk_up")))
	return v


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
	var hit: Dictionary = VoxelRaycast.cast(w, ray[0], ray[1], 500.0, max_level, skip, water)
	if hit.is_empty() or GroundShift.strength <= 0.0:
		return hit
	# The ground is drawn aside there (GroundShift): the cell whose picture is under the finger, not the one that lies there.
	var axis := 0 if hit.normal.x != 0 else (1 if hit.normal.y != 0 else 2)
	if is_zero_approx(ray[1][axis]):
		return hit
	var met: Vector3 = ray[0] + ray[1] * ((hit.cell[axis] + (1.0 if hit.normal[axis] > 0 else 0.0) - ray[0][axis]) / ray[1][axis])
	var off := GroundShift.undone(met * CELL) / CELL - met
	if off.is_zero_approx():
		return hit
	var moved: Dictionary = VoxelRaycast.cast(w, ray[0] + off, ray[1], 500.0, max_level, skip, water)
	return hit if moved.is_empty() else moved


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


## The mode the world's taps draw in: the farming mode when it is on, else the build
## mode (on or not).
func mode():
	return game.farm if game.farm != null and game.farm.on else game.build


func _can_place(cell: Vector3i) -> bool:
	return game.actions.can_place(game.character, cell, game.chunks.top_level())


## The player told of as number `was` till now, a shape in the dark, is player `id` (Mirror): a weapon aimed at them stays so.
func known_as(was: int, id: int) -> void:
	aim.known_as(was, id)


## What the action button does with a pond in front (WorldActions.pond_kind): "pour", "release" or "".
func pond_kind() -> String:
	if game.actions == null or game.character == null or held() == "" or use_of() != "eat":
		return ""
	return game.actions.pond_kind(game.character)
