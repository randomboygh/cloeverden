extends "res://tools/shot/shot_menus.gd"
## The company of a clip: other players who walk, hold things, gesture and talk through its frames (`company`), the
## player on a way and with doings of their own beside them (`walks`, `does`), the camera's way (`eye`) and the parts
## of the interface left on a clip without the rest of it (`hud_only`). Everything goes by the clip's frames, less than
## 0 in the run-up before it: what the game times by the real clock (a balloon, a gesture's icon, a call's mark) is
## set anew each frame, for a shot draws a few frames a second.
## A part of tools/shot.gd (its chain of parts is told there).


const Body := preload("res://src/shared/game/body.gd")
const Gestures := preload("res://src/shared/game/gestures.gd")
const WorldActions := preload("res://src/shared/game/world_actions.gd")

## The first number the company's players take (Main.others).
const COMPANY_ID := 10
## Frames a walk of `walks` takes to come to its full pace, and to stop.
const WALK_EASE := 12.0
## Seconds hands take to put a thing down or take it up ("reach").
const REACH_TIME := 0.7
## Frames the words over a head hang when their act does not say.
const SAY_FRAMES := 72
## Frames a finger stays on a button it taps.
const TAP_FRAMES := 4

## Where the clip's cells are counted from: the column's place of the player as the frames begin (x, z in cells),
## and the ground there (world units).
var _clip_from := Vector2.ZERO
var _clip_ground := 0.0
## What each of the company does now: {"hands", "work" [kind, seconds, count, at], "face", "gesture", "high"}.
var _company := []
## Who says something (its number, -1 the player) -> the frame it is gone.
var _said := {}
## Whose gesture goes (-1 the player) -> [its first frame, the frame it ends].
var _gesturing := {}
## The team's calls made in the clip: [the call's cell, its first frame].
var _called := []
## What hides the interface but its named parts before each frame is drawn (`hud_only`).
var _hud_hider := Callable()


## Whether shot `shot` has something of this script to move through its frames.
static func _has_company(shot: Dictionary) -> bool:
	return shot.has("company") or shot.has("walks") or shot.has("does") or shot.has("eye")


## The company set where it stands, before the shot's picture and its frames.
func _company_begin(shot: Dictionary) -> void:
	var p: Vector3 = main.player.position
	_clip_from = Vector2(p.x, p.z) / CELL
	_clip_ground = p.y
	_company.clear()
	_said.clear()
	_gesturing.clear()
	_called.clear()
	for who: Dictionary in shot.get("company", []):
		var face: Array = who.get("face", [0, 1])
		_company.append({"hands": ["", str(who.get("hold", ""))], "work": ["", 0.0, 0, Vector3.INF],
			"face": Vector2i(int(face[0]), int(face[1])), "gesture": "", "high": NAN,
			"gear": who.get("gear", {}).duplicate(), "dyes": who.get("dyes", {}).duplicate()})
	if shot.get("does", []).any(func(d: Array) -> bool: return str(d[1]) == "take"):
		main.settings.set_value("pickup", WorldActions.PICKUP_NONE)
	if shot.has("hud_only"):
		_hud_hider = _hide_hud_but.bind(shot.hud_only)
		RenderingServer.frame_pre_draw.connect(_hud_hider)
	if shot.get("company", []).any(func(who: Dictionary) -> bool: return who.has("strides")):
		RenderingServer.frame_pre_draw.connect(_glide_on)


## The skaters of the company between two pushes (`strides`) drawn as one's own figure glides: standing, turned the way
## it goes.
func _glide_on() -> void:
	for n in _company.size():
		if _company[n].get("glides", false) and main.others.people.has(COMPANY_ID + n):
			var f = main.others.people[COMPANY_ID + n].figure
			f.animate(Vector2.ZERO, 0.0, 0.0)
			f.place_sprite()


## The interface back whole and the camera on the player again after the clip.
func _company_end(shot: Dictionary) -> void:
	if _hud_hider.is_valid():
		RenderingServer.frame_pre_draw.disconnect(_hud_hider)
		_hud_hider = Callable()
		for c in main.hud.get_children():
			if c is CanvasItem:
				(c as CanvasItem).modulate.a = 1.0
	if RenderingServer.frame_pre_draw.is_connected(_glide_on):
		RenderingServer.frame_pre_draw.disconnect(_glide_on)
	for n in _company.size():
		main.others.take_gone(COMPANY_ID + n)
	_company.clear()
	main.player.look_way = Vector2.ZERO
	main.instruments._pose_until = -1.0
	if shot.get("does", []).any(func(d: Array) -> bool: return str(d[1]) == "take"):
		main.settings.set_value("pickup", WorldActions.PICKUP_ALL)
	if shot.has("eye"):
		main.view.free_at = Vector3.INF


## Hides the interface but `parts`: "names" (the others' names and all the words over heads), "calls" (the team's
## marks in the world), "window" (a note, a sheet of notes, a trade), "asks" (the cards of asks), "chat", "bag".
func _hide_hud_but(parts: Array) -> void:
	var hud = main.hud
	var shown := {"names": [main.others._layer], "calls": [hud.here_marks], "window": [hud.sign_window, hud.trade_window],
		"asks": [hud.asks], "chat": [hud.chat], "bag": [hud.bag]}
	var keep := []
	for part: String in parts:
		keep.append_array(shown[part])
	for c in hud.get_children():
		if c is CanvasItem:
			(c as CanvasItem).modulate.a = 1.0 if c in keep else 0.0


## Where one who stands at `at` (cells) and goes `walks` is in frame `i`: [[first, last, [x, z], ...], ...], through
## those points between the two frames, the pace coming up and going down over WALK_EASE frames.
static func _way_at(at: Vector2, walks: Array, i: int) -> Vector2:
	var p := at
	for w: Array in walks:
		if i <= int(w[0]):
			break
		var points := [p]
		var long := 0.0
		for k in range(2, w.size()):
			var q := Vector2(w[k][0], w[k][1])
			long += points[-1].distance_to(q)
			points.append(q)
		var frames := float(w[1]) - float(w[0])
		var ease := minf(WALK_EASE, frames * 0.5)
		var t := minf(float(i) - float(w[0]), frames)
		var gone := t - ease * 0.5
		if t < ease:
			gone = t * t / (2.0 * ease)
		elif t > frames - ease:
			gone = frames - ease - (frames - t) * (frames - t) / (2.0 * ease)
		gone *= long / (frames - ease)
		p = points[-1]
		for k in points.size() - 1:
			var leg: float = points[k].distance_to(points[k + 1])
			if gone < leg:
				p = points[k].lerp(points[k + 1], gone / leg)
				break
			gone -= leg
	return p


## Everything of the company in frame `i` of the clip (less than 0 in the run-up before it).
func _company_step(shot: Dictionary, i: int) -> void:
	var list: Array = shot.get("company", [])
	for n in list.size():
		_step_one(list[n], n, i)
	for d: Array in shot.get("does", []):
		if int(d[0]) == i:
			_player_does(i, d)
		elif str(d[1]) == "tap" and int(d[0]) + int(d[3] if d.size() > 3 else TAP_FRAMES) == i:
			_tap(str(d[2]), false)
	if shot.has("walks") and main.bot != null:
		# The player pushed so that the next step ends on their way: the pace of the ground does not change it.
		var p := Vector2(main.player.position.x, main.player.position.z) / CELL
		var to := _clip_from + _way_at(Vector2.ZERO, shot.walks, i + 1) - p
		var most := Body.SPEED * root.get_process_delta_time()
		main.bot.way = Vector2.ZERO if to.length() < 0.02 else (to / most).limit_length(1.0)
	if shot.has("aurora_rise") and main.effects.air != null:
		# `aurora_rise` [first, last, from, to]: the northern lights come up through those frames.
		var ar: Array = shot.aurora_rise
		main.effects.air.held["aurora"] = lerpf(float(ar[2]), float(ar[3]), smoothstep(float(ar[0]), float(ar[1]), float(i)))
	if shot.has("eye"):
		var at := _clip_from + _way_at(Vector2(shot.eye.at[0], shot.eye.at[1]), shot.eye.get("walks", []), i)
		main.view.free_at = Vector3(at.x * CELL, _clip_ground + 0.5, at.y * CELL)
		main.view.cam_target = PixelView.screen_plane(main.view.free_at)
	_finish_figures()
	_keep_clocks(i)


## A new thing in the hands or a new dress shown at once: the figure's sheet, built a step a frame, took two seconds
## of a clip.
func _finish_figures() -> void:
	var figures := [main.player]
	for n in _company.size():
		figures.append(main.others.people[COMPANY_ID + n].figure)
	for f in figures:
		while f != null and f.dressing():
			f.build_step()


## One of the company, `who` of the shot's list (its number `n`), in frame `i`: at the point of its way, doing what
## its `does` tells from this frame on.
func _step_one(who: Dictionary, n: int, i: int) -> void:
	var now: Dictionary = _company[n]
	var start := Vector2(who.at[0], who.at[1])
	var at := _way_at(start, who.get("walks", []), i)
	var next := _way_at(start, who.get("walks", []), i + 1)
	if who.has("strides"):
		# `strides` [frames, of them a push]: the legs go through the push, then the body glides on (_glide_on).
		now.glides = posmod(i + n * 7, int(who.strides[0])) >= int(who.strides[1])
	if at.distance_to(next) > 0.005:
		now.face = Vector2i(((next - at).normalized() * 1.3).round())
	for d: Array in who.get("does", []):
		if int(d[0]) == i:
			_does(n, i, d)
	var cell := _clip_from + at
	var floor_at: float = _floor(cell) * CELL
	now.high = floor_at if is_nan(now.high) else move_toward(now.high, floor_at, 4.0 * CELL * root.get_process_delta_time())
	var entry := [COMPANY_ID + n, str(who.get("name", "")), Vector3(cell.x * CELL, now.high, cell.y * CELL), now.face, now.hands, 1,
		false, false, true, now.work[0], now.work[1], now.work[2], now.work[3], now.gear, who.get("mate", false),
		Vector3.INF, "", now.gesture, who.get("looks", {}), now.dyes]
	if not main.others.people.has(COMPANY_ID + n):
		main.others.take_people([entry])
	# One place, this frame's: the others go between two told by the real clock (Others.DELAY).
	main.others.people[COMPANY_ID + n].snaps = [[0.0, entry]]


## What one of the company (its number `n`) does from frame `i`: [frame, what, ...], what being "face" [x, z], "hold"
## item ("" nothing), "wear" slot, item ("" taken off) and dye, "reach" [x, z] (their hands at that spot: a thing put
## in or taken), "gesture" name and frames, "say" words (a line or a `[key]`) and frames, "call" [x, z] (the team
## called there).
func _does(n: int, i: int, d: Array) -> void:
	var now: Dictionary = _company[n]
	match str(d[1]):
		"face":
			now.face = Vector2i(int(d[2][0]), int(d[2][1]))
		"hold":
			now.hands = ["", str(d[2])]
		"wear":
			now.gear.erase(str(d[2]))
			now.dyes.erase(str(d[2]))
			if str(d[3]) != "":
				now.gear[str(d[2])] = str(d[3])
			if d.size() > 4:
				now.dyes[str(d[2])] = str(d[4])
		"reach":
			now.work = ["reach", REACH_TIME, int(now.work[2]) + 1, _spot(d[2])]
		"gesture":
			now.gesture = str(d[2])
			_gesturing[n] = [i, i + _gesture_frames(d, 2)]
		"say":
			main.others.speak(COMPANY_ID + n, str(d[2]))
			_said[n] = i + int(d[3] if d.size() > 3 else SAY_FRAMES)
		"set", "hang", "light", "snow":
			_set_in_clip(d)
		"call":
			var c := Vector2i((_clip_from + Vector2(d[2][0], d[2][1])).floor())
			main.team.take_call(COMPANY_ID + n, main.others.name_of(COMPANY_ID + n), c, 30.0)
			_called.append([c, i])


## What appears in the world at frame `d[0]`, as the server sets it: "set" item [x, z] {more} (a thing or a light stands
## there), "hang" item [x, z] (on the wall by that cell), "light" item [x0, z0, x1, z1] item (the lights of that kind in
## the box give way to the other: a lantern lit), "snow" [x, z] (snow flying up there, as from hands that gather it).
func _set_in_clip(d: Array) -> void:
	var placed = main.session.placed
	match str(d[1]):
		"set":
			var c := Vector3i((_spot(d[3]) / CELL).floor())
			if Placed.is_light_item(str(d[2])):
				placed.put_light(str(d[2]), c)
			else:
				placed.put(str(d[2]), c, d[4] if d.size() > 4 else {})
		"hang":
			var c := Vector3i((_spot(d[3]) / CELL).floor())
			if Placed.is_light_item(str(d[2])):
				placed.put_light(str(d[2]), c + Vector3i(0, 1, 0), 0.0, 0, 1)
			else:
				placed.put(str(d[2]), c, {"turn": placed.wall_turn(str(d[2]), c, 0)})
		"light":
			var from := (_clip_from + Vector2(d[3][0], d[3][1])).floor()
			var to := (_clip_from + Vector2(d[3][2], d[3][3])).floor()
			for e: Dictionary in placed.lights.duplicate():
				if e.item == str(d[2]) and e.cell.x >= from.x and e.cell.x <= to.x and e.cell.z >= from.y and e.cell.z <= to.y:
					placed._remove(e)
					placed.put_light(str(d[4]), e.cell)
		"snow":
			main.effects.burst(_spot(d[2]), Mat.index("resources:snow"))


## The frames a gesture named at `d[at]` goes: the number after it, else its own time.
func _gesture_frames(d: Array, at: int) -> int:
	if d.size() > at + 1:
		return int(d[at + 1])
	return roundi(float(Gestures.of(str(d[at])).get("time", 3.0)) / root.get_process_delta_time())


## The level one stands on at `cell` (x, z in cells): the ground's top, or in a house its floor, not the roof over it.
func _floor(cell: Vector2) -> int:
	var x := floori(cell.x)
	var z := floori(cell.y)
	var top: int = main.world.surface_y(x, z)
	var here := roundi(_clip_ground / CELL)
	return here if top > here + 2 and main.world.is_solid(x, here - 1, z) and not main.world.is_solid(x, here, z) else top


## The point `off` cells off the clip's start, on the ground.
func _spot(off: Array) -> Vector3:
	var c := _clip_from + Vector2(off[0], off[1])
	return Vector3(c.x, _floor(c) + 0.5, c.y) * CELL


## What the game times by the real clock kept on the clip's: the words over heads, the gestures and their icons, the
## team's calls.
func _keep_clocks(i: int) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var step := root.get_process_delta_time()
	for n: int in _said:
		var one: Dictionary = main.others._own if n < 0 else main.others.people.get(COMPANY_ID + n, {})
		if not one.is_empty():
			one.until = now + 60.0 if i < _said[n] else 0.0
	for n: int in _gesturing:
		var f = main.player if n < 0 else main.others.people[COMPANY_ID + n].figure
		f._gesture_from = now - (i - int(_gesturing[n][0])) * step
		if i == int(_gesturing[n][1]):
			if n < 0:
				main.instruments._pose_until = -1.0
				main.player.set_gesture("")
			else:
				_company[n].gesture = ""
	for c: Array in _called:
		for call: Array in main.team.calls:
			if call[2] == c[0]:
				call[3] = now + 30.0
				call[4] = now - (i - int(c[1])) * step


## What the player does, or is done with the interface, from frame `i` (`does`): [frame, what, ...], what being "hold"
## item (in the right hand; "" nothing), "wear" slot, item and dye, "reach" [x, z], "gesture" name and frames, "say"
## words and frames, as the company's; "lay" item [x, z] (it lies there, as dropped), "take" (what lies by them is picked up from here on,
## nothing before); "note" (the hung note nearest opens), "tune"
## number (a sheet of notes opens), "shut" (that window closes); "tap" text and frames (a finger on the button that
## shows it, a `[key]` or a tooltip's, let go after them); "ask" name (that one of the company asks to trade);
## "trade" [name, mine, theirs, i agree, they agree] (the trade as the server tells it, things as [item, count], mine
## out of the bag), "trade" [] (it is over).
func _player_does(i: int, d: Array) -> void:
	match str(d[1]):
		"face":
			main.player.look_way = Vector2(d[2][0], d[2][1])
		"hold":
			main.controls.put_in_hand(str(d[2]), 1, false)
			main.controls.set_active(1)
		"wear":
			var bag = main.host.player.inventory
			if str(d[3]) == "":
				bag.take_off(str(d[2]))
			else:
				bag.add(str(d[3]), 1)
				bag.wear(bag.slots.find_custom(func(st) -> bool: return st != null and st[0] == str(d[3])))
			if d.size() > 4:
				bag.gear_dye[str(d[2])] = str(d[4])
				bag.changed.emit()
		"reach":
			main.player.work("reach", REACH_TIME, _spot(d[2]))
		"gesture":
			main.player.set_gesture(str(d[2]))
			_gesturing[-1] = [i, i + _gesture_frames(d, 2)]
			if str(d[2]).begins_with("play_"):
				# The figure plays while its instrument sounds (Instruments._pose_own): here all through the gesture.
				main.instruments._pose_item = main.controls.hands[1]
				main.instruments._pose_until = INF
		"say":
			main.others.speak(-1 if main.link == null else main.link.my_id(-1), str(d[2]))
			_said[-1] = i + int(d[3] if d.size() > 3 else SAY_FRAMES)
		"set", "hang", "light", "snow":
			_set_in_clip(d)
		"lay":
			var at := _spot(d[3])
			at.y -= 0.5 * CELL
			var c := Vector3i((at / CELL).floor())
			main.world.heap_drop(str(d[2]), at, 1, 0.0)
			main.session.actions.drops_changed.emit(WorldData.chunk_key(c.x, c.z))
		"take":
			main.settings.set_value("pickup", WorldActions.PICKUP_ALL)
		"note":
			var near := Vector3i.ZERO
			var best := INF
			for e: Dictionary in main.session.placed.things:
				var far: float = Vector3(e.cell).distance_to(main.player.position / CELL)
				if Placed.is_note(e) and far < best:
					best = far
					near = e.cell
			main.hud.open_own_note(near)
		"tune":
			main.hud.open_note(Inventory.stack("resources:sea_tune", 1, 0, null, Inventory.NORMAL, str(d[2])))
		"shut":
			if main.hud.sign_window != null:
				main.hud.sign_window.close()
		"tap":
			_tap(str(d[2]), true)
		"ask":
			main.trade.take([[_number_of(str(d[2])), str(d[2])]], [], 0)
		"trade":
			main.trade.take([], _trade_told(d[2]), 0)
		_:
			push_warning("shot: nothing to do as " + str(d[1]))


## The number of the one of the company named `called` (Main.others).
func _number_of(called: String) -> int:
	for id: int in main.others.people:
		if main.others.name_of(id) == called:
			return id
	return COMPANY_ID


## The trade's state as the server tells it (Protocol.TRADE), of `t` [name, mine, theirs, i agree, they agree].
func _trade_told(t: Array) -> Array:
	if t.is_empty():
		return []
	var bag = main.character.inventory
	var mine := []
	for m: Array in t[1]:
		for s in bag.slots.size():
			if bag.slots[s] != null and bag.slots[s][0] == m[0] and not mine.any(func(e: Array) -> bool: return e[0] == s):
				mine.append([s, int(m[1])])
				break
	return [_number_of(str(t[0])), str(t[0]), mine, t[2], bool(t[3]), bool(t[4])]


## A finger put on the middle of the interface's button that shows `text` (its words or its tooltip), or let go of it.
func _tap(text: String, down: bool) -> void:
	var b := _button_showing(main.hud, text)
	if b == null:
		push_warning("shot: no button shows " + text)
		return
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = b.get_global_transform_with_canvas() * (b.size * 0.5)
	e.global_position = e.position
	root.push_input(e, true)
	if not down:
		# The finger gone: no tooltip of a pointer left over the button.
		var away := InputEventMouseMotion.new()
		away.position = Vector2(-10.0, -10.0)
		away.global_position = away.position
		root.push_input(away, true)


static func _button_showing(under: Node, text: String) -> BaseButton:
	for c in under.get_children():
		if c is CanvasItem and not (c as CanvasItem).visible:
			continue
		if c is BaseButton and (str(c.get("text")) == text or (c as BaseButton).tooltip_text == text):
			return c
		var deeper := _button_showing(c, text)
		if deeper != null:
			return deeper
	return null
