extends "res://src/client/ui/bench/bench_scene.gd"
## The benchmark's part (Benchmark) that measures: walks, turns, digs and opens windows as the case asks, and sums the
## frames' times up.

const Mat := preload("res://src/shared/content/materials.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const CASE_BUILT_MOST_MS := 60000
## The walk through new land (_walk): the way it pushes on the screen (up), and its steps aside where it is stopped:
## fewer than STUCK_CELLS cells in STUCK_MS, then SIDE_MS aside.
const WALK_WAY := Vector2(0.0, -1.0)
const STUCK_MS := 500
const STUCK_CELLS := 0.5
const SIDE_MS := 700
const FREEZE_TIMES := 2.0
## The frames of a case whose renderer's times are left out (_summed): they come this many frames late.
const RENDER_LAG := 6

var measure_ms := MEASURE_MS
var built_most_ms := CASE_BUILT_MOST_MS
## The frames being collected (see _on_frame), each [ms, its six parts, the game's code by part (µs), calls,
## objects, prims, its biggest part and what came before it (PerfPanel's, for a frame over FREEZE_MS), the drawing's
## CPU and GPU ms, its marks (PerfPanel.marks_now: name -> what it says), the yardstick's us (0 in a frame without it)].
var _collect := false
var _rows: Array = []
## The case that goes by turns (_by_turns), its turns so far (BenchPace.sides) and when the last one began (msec).
var _turned := {}
var _turns: Array = []
var _turned_at := 0
## The far chunks' budget over the frames timed: [sum of microseconds, frames].
var _budgets := [0, 0]
## The case a stop of the frame under way is told by (_note_stop), "" while the benchmark itself hides or changes a part of
## the picture, and the frame till which the frames build the world or shaders with the run waiting for it: no stops of the game's.
var _stop_case := ""
var _own_doing := false
## Frames timed with a chunk on the screen not built yet (ChunkStreamer.lagging).
var _holes := 0
## The walk's look for being stopped (_steer): [when it looked last, where the player was then, till when it steps
## aside, which side (1 right, -1 left)].
var _stuck: Array = [0, Vector3.ZERO, 0, 1.0]
## The way the walk pushes (WALK_WAY, or back the other way).
var _way := WALK_WAY
## The dig cases' tops still to dig and those dug ([cell, material] each), and when the last was dug (msec).
var _to_dig: Array[Vector3i] = []
var _dug: Array = []
var _dug_at := 0
## The windows' cases: the next step (_window_step), when the last was made (msec), whether the bag was grown for them
## (the playtest's «Бесплатные предметы», put back after) and the settings' section shown before.
var _window_at := 0
var _window_last := 0
## The camera's case: the next step (TURN_STEPS) and when the last was made (msec).
var _turn_at := 0
var _turn_last := 0
## The viewports whose drawing is timed on the CPU and the GPU while a run is under way (_measure_drawing).
var _drawn: Array = []

# --- Timing ----------------------------------------------------------------------------


## The walk through new land (WORLD-1, -8): the player walks `way` on the screen (up: north, as the camera looks on arriving)
## for `ms`, as with the keys held, the world built as in play, through everything where the server takes cheats
## (Body.noclip, set by _apply), else a step aside where something stops them (_steer: and where land not made yet
## holds them); the frames timed meanwhile, those with a hole on the screen counted (_holes). Then waits for the
## screen to be whole (_whole_most at most). A case `turned` goes by turns on the way (_by_turns): [the frames (_summed), cells walked, ms till whole (-1: not in time)].
func _walk(way: Vector2, ms: int, turned := {}) -> Array:
	var player = game.player
	var from: Vector3 = player.position
	_stuck = [Time.get_ticks_msec(), from, 0, 1.0]
	_way = way
	game.controls.bench_move = way
	var r: Dictionary
	if turned.is_empty():
		r = await _measure("", false, ms, _steer)
	else:
		r = await _by_turns(turned, ms, func() -> void:
			_steer()
			_turn())
	game.controls.bench_move = Vector2.ZERO
	var cells: float = Vector2(player.position.x - from.x, player.position.z - from.z).length() / game.CELL \
		if _in_world() else 0.0
	var stopped := Time.get_ticks_msec()
	await get_tree().process_frame
	while game.chunks.lagging and Time.get_ticks_msec() - stopped < _whole_most() and _in_world() and not _stop:
		await get_tree().process_frame
	var took := Time.get_ticks_msec() - stopped
	return [r, cells, took if not game.chunks.lagging else -1]


## The longest wait after a walk for the screen to be whole (ms).
func _whole_most() -> int:
	return built_most_ms if _quick() else WHOLE_MOST_MS


## Each frame of the walk: where the player has hardly moved for STUCK_MS (land not made yet; without the walk through
## everything also a trunk, a rock, a slope too steep), a step aside for SIDE_MS, the other side each time, then up the
## screen again.
func _steer() -> void:
	var now := Time.get_ticks_msec()
	var at: Vector3 = game.player.position
	if now < _stuck[2]:
		return
	game.controls.bench_move = _way
	if now - _stuck[0] < STUCK_MS:
		return
	var moved: float = Vector2(at.x - _stuck[1].x, at.z - _stuck[1].z).length() / game.CELL
	if moved < STUCK_CELLS:
		_stuck[3] = -_stuck[3]
		_stuck[2] = now + SIDE_MS
		game.controls.bench_move = Vector2(_stuck[3], 0.3 * -signf(_way.y))
	_stuck[0] = now
	_stuck[1] = at


## DIGS tops round the player, 3 to 6 cells off, none under a crown or a trunk, nearest first.
func _tops_to_dig() -> Array[Vector3i]:
	var w = game.world
	var at: Vector3 = game.player.position / game.CELL
	var out: Array[Vector3i] = []
	for r in range(3, 7):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r or out.size() >= DIGS:
					continue
				var x := floori(at.x) + dx
				var z := floori(at.z) + dz
				var y: int = w.surface_y(x, z) - 1
				var m: int = w.get_cell(x, y, z)
				if y > 0 and m != Mat.AIR and m != Mat.WATER and m != Mat.LEAVES and m != Mat.LOG and w.leaf_col(x, z) == 0 \
						and w.log_col(x, z) == 0:
					out.append(Vector3i(x, y, z))
	return out


## Each frame of a windows' case: the next step (WINDOW_STEPS) once SWITCH_MS went by since the last; true when one
## was made (its frames are timed after it, _after).
func _window_step() -> bool:
	var now := Time.get_ticks_msec()
	if now - _window_last < SWITCH_MS:
		return false
	_window_last = now
	var hud = game.hud
	var step := _window_at % WINDOW_STEPS
	_window_at += 1
	match step:
		0, 2:
			hud.toggle_bag()
		1:
			# A thing for nothing (Protocol.CRAFT_FREE) where the switches allow it; else the bag shown anew as it is.
			if _cheats and game.settings.free_items:
				game.net.request(Protocol.CRAFT_FREE, [Crafting.RECIPES[0].id])
			else:
				hud.refresh_bag()
		3:
			hud.open_settings("settings")
		4, 5, 6, 7, 8, 9:
			hud.settings_window.show_section(WINDOW_SECTIONS[step - 4])
		10:
			hud.settings_window.close()
		11:
			hud.open_book()
			# Timed over the running game, as the other windows.
			get_tree().paused = false
		12:
			hud.book_window.go_tab("creatures")
		13:
			hud.book_window.close()
	return true


## Each frame of the camera's case: the next of its steps (the turn buttons pressed and let go, a step to the right,
## back, to the left, back, the camera put back, HUD's buttons) once SWITCH_MS / 2 went by since the last; true when
## one was made (its frames are timed after it, _after).
func _turn_step() -> bool:
	var now := Time.get_ticks_msec()
	if now - _turn_last < SWITCH_MS / 2:
		return false
	_turn_last = now
	var view = game.view
	var step := _turn_at % 9
	_turn_at += 1
	# Right, left, left, right: back where it began after each four taps.
	var dir: int = [1, -1, -1, 1][mini(step / 2, 3)]
	if step == 8:
		view.reset_turn()
	elif step % 2 == 0:
		view.hold_turn(dir)
	else:
		view.release_turn(dir)
	return true


## Each frame of a dig case: the next top dug once MEASURE_MS / DIGS went by since the last (straight on the world,
## the client's and the server's in single player, told as an action's change: ChunkStreamer.on_cell_changed).
func _dig() -> void:
	var now := Time.get_ticks_msec()
	if _to_dig.is_empty() or now - _dug_at < measure_ms / DIGS:
		return
	_dug_at = now
	var cell: Vector3i = _to_dig.pop_front()
	_dug.append([cell, game.world.get_cell(cell.x, cell.y, cell.z)])
	game.world.set_cell(cell.x, cell.y, cell.z, Mat.AIR)
	game.actions.cell_changed.emit(cell)


## The tops the dig case dug filled again, as they were (but built: WorldData.set_cell).
func _fill_dug() -> void:
	for d: Array in _dug:
		var cell: Vector3i = d[0]
		game.world.set_cell(cell.x, cell.y, cell.z, d[1])
		game.actions.cell_changed.emit(cell)
	_dug = []
	_to_dig = []


## Times MEASURE_MS of frames (_summed). With `switch` (an item's id) puts it in the left hand and takes it out
## again every SWITCH_MS, with `tap` by a press and, half that later, a lift of the mouse on the figure's right hand
## in the bag's window (InventoryWindow._tap_person: the first tap makes it the hand in use, the next gives it the
## next tool); what each cost is `switches` (_after).
func _measure(switch := "", tap := false, ms := -1, each := Callable()) -> Dictionary:
	var timed := measure_ms if ms < 0 else ms
	_rows = []
	_collect = true
	# A part hidden is not looked for again meanwhile (found while the case settled).
	game.render_toggles.still = true
	var from := Time.get_ticks_msec()
	var gone := _time_away()
	var cut := false
	var switched := from
	var pressed := false
	var marks := []
	while (Time.get_ticks_msec() - from - (_time_away() - gone) < timed or _turns_short()) and not _stop and _in_world():
		# Sent to the background (another window, the app put away; Away opens no menu over a run), the case stands:
		# neither its frames (_on_frame) nor its clock count till the game is back, and it goes on from there.
		if _away():
			cut = true
			await get_tree().process_frame
			continue
		# A step that made something to time after (a window opened) says so.
		if each.is_valid() and each.call() == true:
			marks.append(_rows.size())
		if tap and Time.get_ticks_msec() - switched >= SWITCH_MS / 2:
			switched = Time.get_ticks_msec()
			pressed = not pressed
			_click(game.hud.figure_hand(), pressed)
			marks.append(_rows.size())
		elif switch != "" and not tap and Time.get_ticks_msec() - switched >= SWITCH_MS:
			switched = Time.get_ticks_msec()
			game.controls.put_in_hand("" if game.controls.hands[0] == switch else switch, 0, false)
			marks.append(_rows.size())
		await get_tree().process_frame
		_take_yardstick()
	# The frames of the last switch.
	for i in SWITCH_FRAMES if not marks.is_empty() else 0:
		await get_tree().process_frame
	_collect = false
	game.render_toggles.still = false
	if cut:
		_cut += 1
	var sides := Pace.sides(_rows, _turns)
	var r := _summed(sides[0] if not sides[0].is_empty() else _rows)
	if not sides[1].is_empty():
		r.shown = _summed(sides[1])
		r.change = Pace.change(_rows, _turns, maxf(r.freeze_at, r.shown.freeze_at))
	var hz := DisplayServer.screen_get_refresh_rate()
	if hz > 0.0:
		# The system says the screen's rate now (a browser does not).
		r.quick = 1000.0 / hz
	if not marks.is_empty():
		r.switches = _after(_rows, marks)
		r.switches.what = "taps" if tap else "switches"
	return r


## The yardstick (BenchPace.work) in one of every few frames timed, by turns in each: a turn has few. _on_frame takes it out
## of the game's code.
func _take_yardstick() -> void:
	if not _turns.is_empty() or Engine.get_process_frames() % Pace.EVERY == 0:
		var from := Time.get_ticks_usec()
		Pace.work()
		game.perf.note(Pace.YARDSTICK, from)


## Times case `c` by turns: the part it goes without hidden and shown again (_turn), its frames without it set against those
## with it (`shown` of the result, `change` what the part changes; BenchPace). A walk has its own time and step (_walk).
func _by_turns(c: Dictionary, ms := -1, each := _turn) -> Dictionary:
	_turned = c
	_turns = [[0, not c.has("values"), -1]]
	_turned_at = Time.get_ticks_msec()
	var r := await _measure("", false, ms if ms > 0 else Quick.turns_of(c) * _turn_ms(Quick.TURN_MS), each)
	if not _turns.back()[1]:
		# As _undo expects it.
		_hide_part(c, true)
	_turns = []
	return r


## The case `c` that goes by turns as it is set: the picture's settings as they are, for the world to be built for both
## pictures; what it hides hidden, which takes a search of the world.
static func _whole(c: Dictionary) -> Dictionary:
	var out := c.duplicate()
	out.erase("values")
	return out


## The next turn, once the last one has lasted (Quick.TURN_MS): the part hidden or shown the other way. A turn's first
## frames settle its picture and are not told: the renderer's times come some frames late, the things come back a few a frame.
func _turn() -> void:
	var turn: Array = _turns.back()
	var gone := Time.get_ticks_msec() - _turned_at
	if turn[2] < 0:
		if gone >= _turn_ms(Quick.TURN_HEAD_MS) and _rows.size() - turn[0] >= RENDER_LAG \
				and (not game.props.redressing() or gone >= GIVEN_MOST_MS):
			turn[2] = _rows.size()
	elif gone >= _turn_ms(Quick.TURN_MS) and _rows.size() - turn[2] >= Pace.TURN_LEAST:
		_hide_part(_turned, not turn[1])
		_turns.append([_rows.size(), not turn[1], -1])
		_turned_at = Time.get_ticks_msec()


## `ms` of a turn, less where a case is timed for less than the quick check's (a test).
func _turn_ms(ms: int) -> int:
	return ms * measure_ms / Quick.MEASURE_MS


## The case's turns are too few yet to set one side against the other: a slow device goes on past its time.
func _turns_short() -> bool:
	return not _turns.is_empty() and (_turns.size() < 2 or _turns[1][2] < 0 or _rows.size() - _turns[1][2] < Pace.TURN_LEAST)


## Hides what case `c` goes without, or shows it again, in one frame: nodes known already (RenderToggles.let_through), the
## things left out, the real shadows of the lights after the nearest, the picture's settings.
func _hide_part(c: Dictionary, hide: bool) -> void:
	if c.has("hide"):
		game.render_toggles.let_through(not hide)
	if c.has("leave_out"):
		game.props.leave_out(game.placed, c.leave_out, game.player.position, NOVELTIES_REACH, hide)
	if c.has("one_shadow"):
		game.effects.nearest_alone(hide)
	if c.has("values"):
		var s = game.settings
		s.values.merge(c.values if hide else _base_values, true)
		s.apply()


## What each switch of a case cost: after each (the index of `rows`, the case's frames, when it was made, `at_frames`),
## the slowest of the SWITCH_FRAMES frames from it on (the frame it was made in, those that drew it and built what it
## needed): {count, ms (their average), worst, parts, work (avg ms, as _summed's), marks (in how many of those frames
## each of PerfPanel's marks came), usual (the median frame)}.
static func _after(rows: Array, at_frames: Array) -> Dictionary:
	var parts := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var work := {}
	var marks := {}
	var total := 0.0
	var worst := 0.0
	var n := 0
	for m: int in at_frames:
		var at := -1
		for i in range(m, mini(m + SWITCH_FRAMES, rows.size())):
			if at < 0 or rows[i][0] > rows[at][0]:
				at = i
		if at < 0:
			continue
		var row: Array = rows[at]
		n += 1
		total += row[0]
		worst = maxf(worst, row[0])
		var p: PackedFloat32Array = row[1]
		for k in mini(p.size(), parts.size()):
			parts[k] += p[k]
		var w: Dictionary = row[2]
		for k: String in w:
			work[k] = work.get(k, 0.0) + w[k]
		for k: String in (row[10] if row.size() > 10 else {}):
			marks[k] = marks.get(k, 0) + 1
	if n == 0:
		return {}
	for k in parts.size():
		parts[k] /= n
	for k: String in work:
		work[k] = work[k] / 1000.0 / n
	var sorted := PackedFloat32Array()
	for row: Array in rows:
		sorted.append(row[0])
	sorted.sort()
	return {"count": n, "ms": total / n, "worst": worst, "parts": parts, "work": work, "marks": marks,
		"usual": sorted[sorted.size() / 2]}


## A press (`down`) or a lift of the left mouse button over the middle of `cell`, as the player's.
static func _click(cell: Control, down: bool) -> void:
	if cell == null or not cell.is_visible_in_tree():
		return
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = cell.get_global_rect().get_center()
	e.global_position = e.position
	Input.parse_input_event(e)


## The frames `rows` of a case (see _rows): {fps, all_fps (of every frame), low (the 1 % worst, as a rate), ms,
## parts (avg ms of each of PerfPanel's six), work (the game's code by part, avg ms), calls, objects, prims (avg a
## frame), draw_cpu, draw_gpu (the drawing timed on the CPU and the GPU, avg ms, 0 where not timed), freezes, freeze_ms, freeze_list ([ms, biggest part, marks] each), freeze_at, frames,
## uneven (the share of frames off the median by more than a quarter), quick (a tenth of the frames were no longer:
## where frames wait for the screen, its own interval, however dear the case), yard (the yardstick's us, BenchPace.yard)}. A frame over
## freeze_at (FREEZE_MS, or FREEZE_TIMES the usual frame where that is longer) is a freeze, counted apart: the
## averages are of the other frames (a freeze of a second would swell the mean of 3 s of frames by ~20 ms,
## 2026-12-02), so at least half of them.
static func _summed(rows: Array) -> Dictionary:
	var sorted := PackedFloat32Array()
	for row: Array in rows:
		sorted.append(row[0])
	sorted.sort()
	var freeze_at := maxf(FREEZE_MS, FREEZE_TIMES * sorted[sorted.size() / 2]) if not sorted.is_empty() else FREEZE_MS
	var smooth := 0
	var total := 0.0
	var smooth_total := 0.0
	var freeze_total := 0.0
	var parts := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var work := {}
	var counts := [0.0, 0.0, 0.0]
	var drawn := [0.0, 0.0, 0]
	var freezes := []
	for at in rows.size():
		var row: Array = rows[at]
		var ms: float = row[0]
		total += ms
		if ms > freeze_at:
			freeze_total += ms
			freezes.append([ms, row[6], row[7], _said(row[7], row[10] if row.size() > 10 else {})])
			continue
		smooth += 1
		smooth_total += ms
		var p: PackedFloat32Array = row[1]
		for i in mini(p.size(), parts.size()):
			parts[i] += p[i]
		var w: Dictionary = row[2]
		for k: String in w:
			work[k] = work.get(k, 0.0) + w[k]
		for i in 3:
			counts[i] += row[3 + i]
		# The renderer's times come some frames late (5 on GL, 2026-12-13): those of the case's first frames are of
		# the frames that settled it, and one as long as a freeze is a freeze's of before.
		if row.size() > 9 and at >= RENDER_LAG and row[8] <= freeze_at:
			drawn[0] += row[8]
			drawn[1] += row[9]
			drawn[2] += 1
	var worst := mini(maxi(1, ceili(sorted.size() * 0.01)), sorted.size())
	var low_ms := 0.0
	for i in worst:
		low_ms += sorted[sorted.size() - 1 - i]
	low_ms /= maxi(worst, 1)
	# Frames off the usual one by more than a quarter (shown for 1, 2 and 3 refreshes in turn: a judder).
	var usual: float = sorted[sorted.size() / 2] if not sorted.is_empty() else 0.0
	var uneven := 0
	for f: float in sorted:
		if f > usual * 1.25 or f < usual * 0.8:
			uneven += 1
	var n := maxi(smooth, 1)
	for i in parts.size():
		parts[i] /= n
	for k: String in work:
		work[k] = work[k] / 1000.0 / n
	var ms := smooth_total / n
	return {"fps": 1000.0 / ms if ms > 0.0 else 0.0, "all_fps": 1000.0 * sorted.size() / total if total > 0.0 else 0.0,
		"low": 1000.0 / low_ms if low_ms > 0.0 else 0.0, "ms": ms, "parts": parts, "work": work,
		"calls": counts[0] / n, "objects": counts[1] / n, "prims": counts[2] / n, "draw_cpu": drawn[0] / maxi(drawn[2], 1),
		"draw_gpu": drawn[1] / maxi(drawn[2], 1), "freezes": freezes.size(),
		"freeze_ms": freeze_total, "freeze_list": freezes, "freeze_at": freeze_at, "frames": sorted.size(),
		"uneven": float(uneven) / maxi(sorted.size(), 1), "quick": sorted[sorted.size() / 10] if not sorted.is_empty() else 0.0,
		"yard": Pace.yard(rows)}


## A frame between the quick check's cases (one set or undone, its picture settling) that held the game for Quick.STOP_MS or
## more, as the player would feel it: the first snow, the night laid out, a menu made. Not one that built the world or the
## shaders while the run waited for them (_building_till: a frame is told in the next one), nor the benchmark's own work.
func _note_stop(ms: float) -> void:
	if _quick() and _stop_case != "" and ms >= Quick.STOP_MS and Engine.get_process_frames() > _building_till and not _away():
		var f: Array = game.perf.last_freeze
		_stops.append([_stop_case, ms, f[1][0][0] if f.size() > 1 and not f[1].is_empty() else "",
			_said(f[2], game.perf.marks_now()) if f.size() > 2 else []])


## A frame from the statistics (PerfPanel.on_frame), told as the next one begins, while a case is timed; between them only a
## stop is noted.
func _on_frame(ms: float, parts: PackedFloat32Array, work: Dictionary) -> void:
	if not _collect:
		_note_stop(ms)
	_stop_case = "" if _own_doing else case_name
	if not _collect or _away():
		return
	_budgets[0] += game.chunks.stream_budget()
	_budgets[1] += 1
	if game.chunks.lagging:
		_holes += 1
	# The drawing's time on the CPU and on the GPU (the frame before's: the GPU's comes later), 0 where not timed.
	var cpu := 0.0
	var gpu := 0.0
	var on_gpu := times_gpu(RenderingServer.get_current_rendering_driver_name(), OS.has_feature("web") or OS.has_feature("mobile"))
	for rid in _drawn:
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		if on_gpu:
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	# A frame over FREEZE_MS PerfPanel has just kept (add_frame, before on_frame): its biggest part and its marks.
	var f: Array = game.perf.last_freeze if ms > FREEZE_MS else []
	# The yardstick is the benchmark's, not the game's: what it took is the frame's rest.
	var own: int = work.get(Pace.YARDSTICK, 0)
	var p := parts.duplicate()
	p[0] -= own / 1000.0
	p[4] += own / 1000.0
	var code := work.duplicate()
	code.erase(Pace.YARDSTICK)
	_rows.append([ms, p, code, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		f[1][0][0] if f.size() > 1 and not f[1].is_empty() else "", f[2] if f.size() > 2 else [], cpu, gpu,
		game.perf.marks_now(), own])
