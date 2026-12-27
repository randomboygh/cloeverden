extends PanelContainer
## Performance statistics for playtests, shown by the chart button or F3: frame rate
## (now, average, 1% low), frame time, freezes (over 50 / over 100 ms) and what took
## their time or came just before them (mark), drops below 30 FPS, a graph of the last frames and what the renderer draws. Counters run from
## the start or the last reset. The game paused (its menu open), they go on: every frame is counted (Main._count_frame).
## The numbers are coloured like the graph's bars: green is fine, amber is below 60 FPS
## or a slow frame, red is below 30 FPS or a freeze.

const Journal := preload("res://src/shared/log/journal.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const GlWatch := preload("res://src/client/ui/debug/gl_watch.gd")
const FigurePreview := preload("res://src/client/ui/character/figure_preview.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const LastLog := preload("res://src/client/ui/debug/last_log.gd")
const Keys := preload("res://src/client/input/keys.gd")
const FrameLoad := preload("res://src/client/ui/debug/frame_load.gd")

## Frames kept for the graph and the 1% low; the graph shows as many of the newest as
## it is pixels wide.
const HISTORY := 300
## Narrowest the graph gets, in UI pixels (one pixel per frame), and how tall it is.
const GRAPH_MIN := 150
const GRAPH_HEIGHT := 20
## The panel's width beside the buttons on a wide screen, in UI pixels: always the
## same, so it does not jump as the numbers change. Its longest lines fit in it (and
## across a phone held upright, where the panel takes the whole top).
const WIDTH := 372
## A frame longer than this is a freeze (three frames lost at 60 FPS).
## Frames not counted after the page was hidden or shown again.
const AWAY_FRAMES := 2
## A frame this long that was all the browser's time is taken as the page being away.
const AWAY_GAP_MS := 5000.0
const FREEZE_MS := 50.0
const BIG_FREEZE_MS := 100.0
## A freeze this long is told of to the player (`stalled`); one longer than SLEPT_MS is a computer that slept.
const STALL_MS := 5000.0
const SLEPT_MS := 120000.0
## A freeze made on purpose (try_stall): how long it is, what its part is called in the log and so in the report's title
## (RunReport.signature), and the frames the game goes on for first.
const TRY_MS := STALL_MS + 1000.0
const TRY := "a test of the report"
const TRY_FRAMES := 30
const DROP_FPS := 30.0
const REFRESH := 0.5
## The parts of a frame beside the game's code noted, timed from the engine's
## signals: its own work before drawing (the other nodes, the interface's layout, the
## things freed), the drawing, and the rest of the frame. In the browser the rest is
## split by the page's frame callback (GlWatch): before the frame in the callback
## (the input events dispatched, the physics), between the callbacks (the page, its
## garbage collection, the compositor waiting for the GPU and the screen) and after
## the drawing in the callback (the sound, the engine's end of its frame); elsewhere
## it is all REST.
const ENGINE := "engine"
const DRAW := "drawing"
const INPUT := "input"
const REST := "browser"
const AFTER := "frame end"
## Parts of a freeze written to the log and shown in the panel, the biggest first.
const FREEZE_PARTS := 3
const PANEL_FREEZE_PARTS := 2
## Freezes are written to the log at most this often (milliseconds), so a device that
## cannot keep up does not fill the log every frame.
const FREEZE_LOG_EVERY := 1000
## Longest line of the panel, in letters of the pixel font: as many as WIDTH holds inside its frame (an upright
## phone's width holds one more); a longer line wraps.
const LINE := 44
## What a freeze with no mark before it is counted as.
const NO_MARK := "nothing"
## Freezes the log keeps (_drop_freeze).
const LOG_SIZE := 100
## A change of video memory (textures and meshes sent to the GPU) or of the objects
## drawn from one frame to the next that is marked.
const VIDEO_JUMP := 256 * 1024
const OBJECTS_JUMP := 40
## Time the browser spent sending data to the GPU in a frame that is marked, ms.
const SEND_MS := 4.0
## The engine's part of a frame told by where it went (_engine_split) from this long, ms (and twice the usual one).
const ENGINE_MARK_MS := 4.0
## The panel's _process comes after every other node's (the frame's scripts end there, _engine_split).
const LAST := 1 << 30
## The time between the frames off the web told by where it went (_rest_split) from this long, ms (and twice the usual).
const REST_MARK_MS := 4.0
## The mark of a full garbage collection of the page, and how late after a freeze (ms)
## the page may tell of the one that made it (see mark_last_freeze).
const GARBAGE := "garbage"
const GC_LATE := 3000.0
## The mark of a long wait between two frames of the page, with what it was (_waited).
const BETWEEN := "between frames"
## The mark of a frame of the paused game (its menu open, Main._count_frame): counted like any other, a freeze in it told
## with the mark, but left out of what is told of the game itself, its average rate, its ordinary frame (usual) and its
## memory by the minute: the reports are copied from under the pause, where the frames are lighter than the game's.
const PAUSE := "pause"
## The parts the steps of the server's tick are where the server is in the game, by Runner.took_us; "world" is the world made.
const SERVER_PARTS := {"clock": "server clock", "players": "server players", "things": "server things", "wildlife": "server animals",
	"storms": "server storms", "fires": "server fires", "world": "world"}
## The freezes within so many seconds of each other are told as one on the page (freezes).
const GATHER := 30.0
## How far an ordinary frame pulls the average of ordinary frames (see usual).
const USUAL_PULL := 0.02
## Room kept between the panel and the right edge of the screen, in UI pixels.
const EDGE := 8.0
## The arrow's from the panel's right edge: in its padding, so no line reaches it.
const LEAD_EDGE := 3

## The game stood still for `seconds`, STALL_MS at least (the page hidden or the app put away does not count: `away`).
signal stalled(seconds: int)
## The panel was tapped: the page of all the numbers (StatsWindow) is asked for.
signal opened

## The panel's width the HUD sets (WIDTH, or across the top of the screen), else 0: as
## wide as the longest line, up to the screen's edge.
var width := 0.0

var world_ms := 0
## The last minutes and what a frame goes on, for that page.
var meter := FrameLoad.new()
## Told of every frame while set (the benchmark, Benchmark): its length in ms, its parts
## (see _parts) and the game's code noted in it (what: microseconds).
var on_frame := Callable()
## The line of the graphics quality the game picks itself (AutoQuality.summary), "" off.
var auto_quality := ""
var chunks := 0

var _frames := PackedFloat32Array()
var _next := 0
var _total_time := 0.0
var _total_frames := 0
var _freezes := 0
var _big_freezes := 0
var _drops := 0
var _in_drop := false
## Microseconds each part of the game's code took in the frame under way, by name
## (see note).
var work := {}
## What the frame under way sent the engine or the browser to do beyond the game's
## code (a mesh or a texture to the renderer, a file to write, a fire's shadow
## switched), which lands in REST: told beside a freeze, which it may have caused.
var _marks := {}
## The freezes kept for the log in «Отладка» (see freeze_log.gd), the newest last:
## [seconds since the start, ms, parts, marks with what they say, draw calls, scene].
var freeze_log := []
## What is around the player now, as FreezeLog.scene tells it (once a second): kept with
## each freeze, so its log says where it came without asking the player.
var scene := ""
## Video memory and objects drawn in the frame before, to mark a jump (see _engine_marks).
var _video := 0.0
var _objects := 0.0
## The interface page's sends (UiAtlas.sends) and the glyphs of the interface's font (_glyph_count, counted only while
## a benchmark takes the frames) as of the frame before, to mark what went to the graphics card.
var _atlas_sends := 0
var _glyphs := 0
## The bag's figure's building time (FigurePreview.built_us) and its pictures sent to its textures (FigurePreview.sends,
## send_us) as of the frame before.
var _preview_us := 0
var _figure_sends := 0
var _figure_send_us := 0
## When the frame's scripts ended (this panel's _process, the last of them; Time.get_ticks_usec).
var _scripts_end := 0
## When the first input event and the first physics step came after the drawing of the frame before
## (Time.get_ticks_usec): the time between the frames splits there (_rest_split).
var _input_at := 0
var _physics_at := 0
## A handler of the player's input timed (begin_handler … end_handler; the bag's tap, InventoryWindow._tap_person), ""
## while none is: its name, its start (Time.get_ticks_usec), its steps open (step_in … step_out: [name, start, µs of
## the steps inside it]) and each step's µs without the steps inside it. A PC's tap in the bag held a frame ~90 ms in
## «rest: input» once a run (v0.5.1379, v0.5.1434) that no cloud run shows: its steps tell where.
var _handling := ""
var _handling_from := 0
var _open_steps := []
var _steps := {}
## The last handler timed: [start, end (Time.get_ticks_usec), name] (_rest_split: a piece of its own).
var _handler := [0, 0, ""]
## A handler is marked from this long, ms, with at most HANDLER_STEPS of its steps (the longest).
const HANDLER_MARK_MS := 4.0
const HANDLER_STEPS := 3
## The engine's clock in the frame under way and the one before (Time.get_ticks_usec):
## its process began, its drawing began and ended.
var _away_frames := 0
## The last press or lift of a finger or a mouse button: [msec, what was under it
## (tap_text)]. A freeze within TAP_MS after it is marked "tap" with it, so the log tells
## what the player did (a button, a window's row, the world) beside the freeze.
var _tap := [0, ""]
const TAP := "tap"
const TAP_MS := 1000
var _frame_at := 0
var _last_frame_at := 0
var _draw_at := 0
var _drawn_at := 0
var _gl := GlWatch.new()
## The page's full garbage collections since the reset (GlWatch; none off the web).
var collections := 0
## The page's clock (ms) subtracted from the engine's ticks (ms), as of the last look.
var _page_offset := 0.0
## On the engine's clock: when the page's frame callback under way began and when the
## last one ended (GlWatch; 0 off the web).
var _callback_at := 0
var _callback_end := 0
## The page's long frames not yet told beside a freeze: [start on the engine's clock
## (ms), ms, what ran] (see attach_long_frames).
var long_frames := []
## An ordinary frame (not a freeze nor one of the paused game, PAUSE), averaged over the last few seconds, ms: the frame,
## the game's code, the engine's work, the drawing, before the frame, between the
## callbacks, after the drawing (see ENGINE).
var usual := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
## The last frame counted (add_frame), freeze or not, in the same seven, ms; empty after
## a frame not counted (the app away): what the chunks' stream budget follows (StreamSlack).
var last := PackedFloat32Array()
## The viewports whose drawing the renderer times on the CPU (Main._note_slack; none headless), and what they took, ms, the
## last time it told: it tells a frame's time some frames later (5 on GL), so set it against several frames' drawing, never
## against one's. The rest of the drawing waited for the GPU and the screen (a phone's app: 45 of 55 ms). The frame's whole
## drawing where nothing is timed.
var viewports: Array[RID] = []
var rendered := 0.0
## The memory once a minute since the game started, the last MEMORY_KEPT (resets keep it):
## [seconds since the start, the page's heap in use MB, the engine's memory MB (web only), video
## memory MB, objects]. A phone's browser held a heap of 0.7-1.3 GB that the collections did not
## shrink (2026-12-15): this tells what grows and when.
var memory: Array = []
const MEMORY_EVERY_MS := 60000
const MEMORY_KEPT := 30
var _memory_at := MEMORY_EVERY_MS
## How many freezes each mark came before since the reset (NO_MARK: none).
var freeze_marks := {}
## The last freeze and the longest one: [ms, [[part, ms], ...] biggest first], or [].
var last_freeze := []
var worst_freeze := []
var _freeze_logged := -FREEZE_LOG_EVERY
var _second_time := 0.0
var _second_frames := 0
var _refresh := 0.0
## The finger or the mouse is down on the panel (_gui_input).
var _held := false
var text_label: RichTextLabel
var _graph: Control


func _ready() -> void:
	process_priority = LAST
	mouse_filter = Control.MOUSE_FILTER_STOP
	draw.connect(_draw_lead)
	visibility_changed.connect(func() -> void: meter.parts = visible)
	set_process_input(true)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	add_child(box)
	text_label = RichTextLabel.new()
	text_label.bbcode_enabled = true
	text_label.fit_content = true
	text_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	text_label.scroll_active = false
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_label.add_theme_color_override("default_color", UiStyle.INK)
	# Lines close together (each line is a paragraph here), to keep the panel low.
	text_label.add_theme_constant_override("paragraph_separation", 1)
	box.add_child(text_label)
	_graph = Control.new()
	_graph.custom_minimum_size = Vector2(GRAPH_MIN, GRAPH_HEIGHT)
	_graph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_graph.draw.connect(_draw_graph)
	_graph.resized.connect(_graph.queue_redraw)
	box.add_child(_graph)
	get_tree().physics_frame.connect(_on_physics_frame)
	RenderingServer.frame_pre_draw.connect(_on_pre_draw)
	RenderingServer.frame_post_draw.connect(_on_post_draw)
	reset()


## The last of the frame's _process (process_priority LAST): the engine's part splits there (_engine_split).
func _process(_delta: float) -> void:
	_scripts_end = Time.get_ticks_usec()


## The page opens when the finger comes up over the panel, as the map does over the minimap; one dragged off it opens nothing.
func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if event.pressed:
		_held = true
	elif _held:
		_held = false
		if Rect2(Vector2.ZERO, size).has_point(event.position):
			opened.emit()
	accept_event()


## The arrow «>» at the right end, beside the words: a tap opens a page (the kit's rule for what has no button's look).
func _draw_lead() -> void:
	var pic := UiStyle.icon("next")
	draw_texture(pic, Vector2(size.x - LEAD_EDGE - pic.get_width(), floorf((size.y - pic.get_height()) * 0.5)), UiStyle.ACCENT)


func _on_pre_draw() -> void:
	_draw_at = Time.get_ticks_usec()


func _on_post_draw() -> void:
	_drawn_at = Time.get_ticks_usec()


func _on_physics_frame() -> void:
	if _physics_at < _drawn_at:
		_physics_at = Time.get_ticks_usec()


func reset() -> void:
	_frames.resize(HISTORY)
	_frames.fill(0.0)
	_next = 0
	_total_time = 0.0
	_total_frames = 0
	_freezes = 0
	_big_freezes = 0
	_drops = 0
	_in_drop = false
	last_freeze = []
	worst_freeze = []
	freeze_marks.clear()
	freeze_log.clear()
	_marks.clear()
	collections = 0
	long_frames.clear()
	usual.fill(0.0)
	meter.reset()


## Notes the first event after a drawing (_rest_split), the presses and lifts (see _tap) and the game's keys, for the report
## of a crash; the event goes on as it was.
func _input(event: InputEvent) -> void:
	if _input_at < _drawn_at:
		_input_at = Time.get_ticks_usec()
	if event is InputEventKey:
		var field := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
		var key := key_text(event, field is LineEdit or field is TextEdit)
		if key != "":
			LastLog.pressed("key " + key)
		return
	var down: bool
	if event is InputEventScreenTouch:
		down = event.pressed
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		down = event.pressed
	else:
		return
	var vp := get_viewport()
	if vp != null:
		_tap = [Time.get_ticks_msec(), ("press " if down else "lift ") + tap_text(vp.gui_get_hovered_control())]
		LastLog.pressed(_tap[1])


## What key `event` does in the game, for the report of a crash: "back" (Android's), "Esc", an action's id ("book"). "" for one
## not told: let go or held on, of walking (they would push out the rest), and any but the first two while the player
## writes (`writing`).
static func key_text(event: InputEventKey, writing: bool) -> String:
	if not event.pressed or event.echo:
		return ""
	if event.physical_keycode == KEY_ESCAPE:
		return "back" if event.has_meta("back") else "Esc"
	var id := "" if writing else Keys.action_of(event.physical_keycode)
	return "" if id == "" or Keys.action(id)[1] == "move" else id


## What a tap on `c` (the control under it, null for none) was on, for the log: its
## tip or a button's text and the names round it, "world" with none. Only the game's own
## words (a key, "[menu]"): others may name a player, a server or a world, and the
## freezes are told to anyone («Отправить отчёт»).
static func tap_text(c: Control) -> String:
	if c == null:
		return "world"
	# What the control says it is: the tip of an icon button ("[menu]", the HUD's top
	# row), else a button's own text (a label's text is left out: it may be what a
	# player wrote, a chat, a sign); the first control up the tree with either names a
	# slot or a row tapped inside it.
	var what := ""
	var n: Node = c
	for i in 4:
		if n == null or not n is Control:
			break
		var tip: String = (n as Control).tooltip_text
		if tip.begins_with("[") and tip.ends_with("]"):
			what = tip
		elif n is Button and n.text.begins_with("[") and n.text.ends_with("]"):
			what = n.text
		if what != "":
			break
		n = n.get_parent()
	# The nearest names given in the code (the engine's own start with @), at most two.
	var names: Array[String] = []
	n = c
	while n != null and n is Control and names.size() < 2:
		if not String(n.name).begins_with("@"):
			names.push_front(String(n.name))
		n = n.get_parent()
	var where := "/".join(names) if not names.is_empty() else c.get_class()
	what = what.replace("\n", " ").strip_edges()
	return (where + (" «" + what.left(32) + "»" if what != "" else "")).replace(",", " ")


## Marks that the frame under way made the engine or the browser do `what` outside
## the game's code (see _marks), or that the game did it (a jump, dusk); `detail` is
## shown with it in the log.
func mark(what: String, detail := "") -> void:
	_marks[what] = detail


## The warm-up ahead is over: the shaders built from now on are told in the log. Its frames
## stood behind the loading screen, like the world's building (Main resets then too), and its
## slow ones are in its own summary (ShaderWarmup.summary): they are not the game's freezes
## (a phone's browser listed two dozen of up to 1.9 s as the first minute's, 2026-12-15).
func warmed_up() -> void:
	reset()
	_gl.started()


## Marks what the renderer's counters show of the frame before (`ms` long): much sent
## to the video memory, many things drawn more or fewer; in the browser, shaders built
## and data sent to the GPU, garbage collected, and what ran in the page's long frames
## (GlWatch).
func _engine_marks(ms := 0.0) -> void:
	var video := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
	var objects := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	if _video > 0.0 and absf(video - _video) >= VIDEO_JUMP:
		mark("video", Lang.f("%+d KB", [roundi((video - _video) / 1024.0)]))
	if _objects > 0.0 and absf(objects - _objects) >= OBJECTS_JUMP:
		mark("objects", "%+d" % roundi(objects - _objects))
	_video = video
	_objects = objects
	# What the interface sent to the graphics card while the GPU may still draw from it (a frame that waited after a tap in
	# the bag on a PC: «engine» up, «draw» down, 2026-12-13): its page of pictures, a glyph its font drew anew.
	var atlas: int = UiStyle.UiAtlas.sends
	if atlas != _atlas_sends:
		mark("ui atlas", "%d in %.1f ms" % [atlas - _atlas_sends, UiStyle.UiAtlas.send_us / 1000.0])
		_atlas_sends = atlas
	if on_frame.is_valid():
		var glyphs := _glyph_count()
		if _glyphs > 0 and glyphs > _glyphs:
			mark("glyphs", "+%d" % (glyphs - _glyphs))
		_glyphs = glyphs
	# The bag's figure built anew after a hand's thing changed (its _process; its picture sent at the end).
	var preview: int = FigurePreview.built_us
	if preview != _preview_us:
		mark("figure preview", "%.1f ms" % ((preview - _preview_us) / 1000.0))
		_preview_us = preview
	# Its picture sent to a texture of its ring (a sheet built before: in the tap's own handler, «rest: input»).
	if FigurePreview.sends != _figure_sends:
		mark("figure picture", "%d in %.1f ms" % [FigurePreview.sends - _figure_sends,
			(FigurePreview.send_us - _figure_send_us) / 1000.0])
		_figure_sends = FigurePreview.sends
		_figure_send_us = FigurePreview.send_us
	var gl := _gl.take()
	if not gl.is_empty():
		if gl.programs > 0.0 or gl.build_ms >= 1.0:
			var what: String = "" if gl.late.is_empty() else ": " + "; ".join(gl.late)
			mark("shaders", Lang.f("%d in %d ms%s", [roundi(gl.programs), roundi(gl.build_ms), what]))
		if gl.send_ms >= SEND_MS:
			mark("upload", Lang.f("%d KB in %d ms", [roundi(gl.sent), roundi(gl.send_ms)]))
		if gl.collections > 0:
			var heap := "" if gl.heap_after <= 0.0 else Lang.f("%d → %d MB", [roundi(gl.heap_peak), roundi(gl.heap_after)])
			mark(GARBAGE, heap)
			collections += gl.collections
			if ms <= FREEZE_MS:
				mark_last_freeze(GARBAGE + (" " + heap if heap != "" else ""))
		if gl.wait > 0.0 and ms > FREEZE_MS:
			mark(BETWEEN, _waited(gl.wait, gl.wait_busy, gl.wait_gpu))
		_page_offset = Time.get_ticks_msec() - gl.now
		if gl.callback > 0.0:
			_callback_at = roundi((gl.callback + _page_offset) * 1000.0)
			_callback_end = roundi((gl.callback_end + _page_offset) * 1000.0)
		for f: Array in gl.frames:
			long_frames.append([f[0] + _page_offset, f[1], f[2]])
		attach_long_frames()


## What the page did in the `wait` ms between two callbacks of the engine's frame (GlWatch): its thread was at work for
## `busy` of them (the browser's own tasks: no script of the game runs there), else it waited for the browser to ask
## for a frame, and `gpu` says whether that was the GPU's process, behind with what it was sent (0: not asked, -1: it was
## not done yet when the frame came).
static func _waited(wait: float, busy: float, gpu: float) -> String:
	if busy * 2.0 > wait:
		return "the page busy %d of %d ms" % [roundi(busy), roundi(wait)]
	var line := "the page waited %d of %d ms" % [roundi(wait - busy), roundi(wait)]
	if gpu != 0.0:
		line += ", the GPU done %s" % ("after %d ms" % roundi(gpu) if gpu > 0.0 else "later")
	return line


## Marks where a long engine's part `engine` (ms) of the frame before went (ENGINE_MARK_MS, and twice the usual one):
## «engine scripts», the other nodes' _process (the interface's own scripts, a coroutine woken by the frame), or
## «engine redraws», what the engine did after them up to the drawing (deferred calls, the redraws (_draw), layout, nodes
## freed, textures sent then), with its ms: a PC's taps in the bag held ~15 ms there that no cloud run shows (2026-12-13).
func _engine_split(engine: float) -> void:
	if engine < maxf(ENGINE_MARK_MS, usual[2] * 2.0) or _scripts_end < _last_frame_at or _scripts_end > _draw_at:
		return
	var after := (_draw_at - _scripts_end) / 1000.0
	var scripts := maxf(engine - after, 0.0)
	if scripts >= after:
		mark("engine scripts", "%.1f of %.1f ms" % [scripts, engine])
	else:
		mark("engine redraws", "%.1f of %.1f ms" % [after, engine])


## Marks where a long time between the frame before and this one went off the web (REST_MARK_MS, and twice the usual):
## «rest: frame end» (the engine's end of that frame, the sound's update, the system's own messages, before the first
## input event), «rest: input» (the events handled: a tap's own scripts) or «rest: physics» (the physics steps and the
## calls deferred to them, such as a message shown after a tap), the longest with its ms. A PC held a frame ~75 ms
## there after one tap in the bag that no cloud run shows (2026-12-14). A handler timed in it (begin_handler) is a
## piece of its own, left out of «input»: when it is the longest, its own mark tells it (handled). The browser splits
## it by its own callbacks.
func _rest_split(rest: float) -> void:
	if OS.has_feature("web") or rest < maxf(REST_MARK_MS, usual[5] * 2.0) or _drawn_at <= 0 or _drawn_at > _frame_at:
		return
	# A frame timed by the engine's delta (the first after a scene was loaded) had its rest mostly before the stamps
	# here: no part of it is told (a menu's «rest: frame end 1.1 of 136.3 ms», 2026-12-16).
	if (_frame_at - _drawn_at) / 1000.0 < rest * 0.5:
		return
	# Each piece lasts from its start to the next one's; the pieces of a kind are summed.
	var starts := [[_drawn_at, "frame end"]]
	if _input_at >= _drawn_at and _input_at <= _frame_at:
		starts.append([_input_at, "input"])
	if _physics_at >= _drawn_at and _physics_at <= _frame_at:
		starts.append([_physics_at, "physics"])
	var handler: String = _handler[2]
	if handler != "" and _handler[0] >= _drawn_at and _handler[1] <= _frame_at and _handler[1] >= _handler[0]:
		starts.append([_handler[0], handler])
		starts.append([_handler[1], "input"])
	starts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	starts.append([_frame_at, ""])
	var took := {}
	var top := ""
	for i in starts.size() - 1:
		var what: String = starts[i][1]
		took[what] = took.get(what, 0) + starts[i + 1][0] - starts[i][0]
		if top == "" or took[what] > took[top]:
			top = what
	if top != handler:
		mark("rest: " + top, "%.1f of %.1f ms" % [took[top] / 1000.0, rest])


## Starts timing `what`, a handler of the player's input (the bag's tap): its steps are timed by step_in … step_out
## till end_handler.
func begin_handler(what: String) -> void:
	_handling = what
	_handling_from = Time.get_ticks_usec()
	_open_steps.clear()
	_steps = {}


## Step `what` of the handler being timed begins (nothing while none is); step_out ends it.
func step_in(what: String) -> void:
	if _handling != "":
		_open_steps.append([what, Time.get_ticks_usec(), 0])


func step_out() -> void:
	if _handling == "" or _open_steps.is_empty():
		return
	var s: Array = _open_steps.pop_back()
	var us: int = Time.get_ticks_usec() - s[1]
	_steps[s[0]] = _steps.get(s[0], 0) + us - s[2]
	if not _open_steps.is_empty():
		_open_steps[-1][2] += us


## The handler begun by begin_handler is over (handled).
func end_handler() -> void:
	if _handling == "":
		return
	handled(_handling, _handling_from, Time.get_ticks_usec(), _steps)
	_handling = ""
	_open_steps.clear()
	_steps = {}


## Handler `what` ran from `from_us` to `to_us` (Time.get_ticks_usec) with `steps` (name: µs, each without the steps
## inside it): kept for _rest_split, and from HANDLER_MARK_MS marked with its longest steps, the time in none of them
## as «other» («bag tap» «65.2 ms: window 60.1, figure 3.0, other 2.1»).
func handled(what: String, from_us: int, to_us: int, steps := {}) -> void:
	_handler = [from_us, to_us, what]
	var us := to_us - from_us
	if us < HANDLER_MARK_MS * 1000.0:
		return
	var each := []
	var named := 0
	for k: String in steps:
		each.append([k, steps[k]])
		named += steps[k]
	each.append(["other", us - named])
	each.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var told := []
	for s: Array in each.slice(0, HANDLER_STEPS):
		if s[1] >= 50:
			told.append("%s %.1f" % [s[0], s[1] / 1000.0])
	mark(what, "%.1f ms%s" % [us / 1000.0, ": " + ", ".join(told) if not told.is_empty() else ""])


## The glyphs the interface's font holds drawn, at every size it was drawn at: one drawn anew is sent to the graphics
## card when the text is drawn.
static func _glyph_count() -> int:
	var ts := TextServerManager.get_primary_interface()
	var n := 0
	for rid: RID in UiStyle.font().get_rids():
		for size: Vector2i in ts.font_get_size_cache_list(rid):
			n += ts.font_get_glyph_list(rid, size).size()
	return n


## The marks of the frame under way, by name with what they say (see mark): on_frame reads them before they go.
func marks_now() -> Dictionary:
	return _marks.duplicate()


## Tells `what` beside the last freeze kept, when that ended within GC_LATE ms and
## nothing of the kind is told there yet: the page tells of a collection in a task of
## its own, frames after the pause it made, which was a freeze with nothing to say.
func mark_last_freeze(what: String) -> void:
	if freeze_log.is_empty():
		return
	var e: Array = freeze_log.back()
	if Time.get_ticks_msec() - e[0] * 1000.0 > GC_LATE:
		return
	for told: String in e[3]:
		if told.begins_with(GARBAGE):
			return
	e[3].append(what)


## Tells what ran in the page's long frames (GlWatch) beside the freezes they were:
## the one the frame overlaps most. A long frame newer than the last freeze kept
## waits for its freeze to be recorded; one older than any freeze is dropped.
func attach_long_frames() -> void:
	var left := []
	for f: Array in long_frames:
		var start: float = f[0]
		var end: float = start + f[1]
		var best := -1
		var best_overlap := 0.0
		for i in range(freeze_log.size() - 1, maxi(-1, freeze_log.size() - 6), -1):
			var e: Array = freeze_log[i]
			var e_end: float = e[0] * 1000.0
			var overlap := minf(end, e_end) - maxf(start, e_end - e[1])
			if overlap > best_overlap:
				best_overlap = overlap
				best = i
		if best >= 0:
			freeze_log[best][3].append(Lang.f("page %d ms: %s", [roundi(f[1]), f[2]]))
		elif freeze_log.is_empty() or end > freeze_log.back()[0] * 1000.0:
			if Time.get_ticks_msec() - end < 2000.0:
				left.append(f)
	long_frames = left


## Adds the time from `since` (Time.get_ticks_usec) until now to part `what` of the
## game's code in this frame; returns now, where the next part starts.
func note(what: String, since: int) -> int:
	var now := Time.get_ticks_usec()
	if Journal.trace_sink.is_valid():
		# A load that hangs shows the part of the frame after the last one done (LoadTrace).
		Journal.trace("frame: %s done" % what)
	work[what] = work.get(what, 0) + now - since
	return now


## Adds `us` microseconds to part `what` of the game's code in this frame: work done
## before Main's frame (the server's loop).
func add(what: String, us: int) -> void:
	if us > 0:
		work[what] = work.get(what, 0) + us


## The app or window came back: the next frames are not counted (see add_frame).
func away() -> void:
	_away_frames = AWAY_FRAMES


## Makes the game stand still for TRY_MS, once the window it was asked from is gone from the screen («Try the report» of
## «Debug»): a freeze like any other, so what is told of one, its report and GitHub's page can be tried on a device.
func try_stall() -> void:
	for i in TRY_FRAMES:
		await get_tree().process_frame
	var t := Time.get_ticks_usec()
	OS.delay_msec(int(TRY_MS))
	note(TRY, t)


## The server's tick before this frame took `took` (us by step, Runner.took_us): each step is a part of the frame under a
## name of its own, beside what the client does of the same kind.
func add_server(took: Dictionary) -> void:
	for step: String in took:
		add(SERVER_PARTS.get(step, step), took[step])
	meter.rules(took)


## Records the frame that is over; called first thing in every one (Main._count_frame), the game paused or not, also
## while the panel is hidden. `delta` is the time of the frame before, whose work was noted.
func add_frame(delta: float) -> void:
	_last_frame_at = _frame_at
	_frame_at = Time.get_ticks_usec()
	var paused := _marks.has(PAUSE)
	# The frame's time on the clock where it is known: the engine's delta is smoothed
	# toward whole frames of the screen and comes out shorter after a long frame.
	var ms := maxf(delta * 1000.0, (_frame_at - _last_frame_at) / 1000.0 if _last_frame_at > 0 else 0.0)
	# Frames right after the page was hidden or the app put away carry the time it was
	# away (a 37 s «freeze» in the log): they are not counted. Some browsers tell nothing
	# of it, so a long frame that was all the browser's own time is such a gap too.
	if _away_frames > 0 or (ms > AWAY_GAP_MS and _parts(ms)[4] > ms * 0.9):
		_away_frames = maxi(_away_frames - 1, 0)
		_engine_marks(0.0)
		work.clear()
		_marks.clear()
		last = PackedFloat32Array()
		return
	_engine_marks(ms)
	var p := _parts(ms)
	_engine_split(p[1])
	_rest_split(p[4])
	last = PackedFloat32Array([ms, p[0], p[1], p[2], p[3], p[4], p[5]])
	rendered = _render_time(p[2])
	_frames[_next] = ms
	_next = (_next + 1) % HISTORY
	if not paused:
		_total_time += ms / 1000.0
		_total_frames += 1
	if ms > FREEZE_MS:
		_freezes += 1
		_record_freeze(ms)
	elif not paused:
		var first := usual[0] == 0.0
		for i in last.size():
			usual[i] = last[i] if first else lerpf(usual[i], last[i], USUAL_PULL)
	if not paused:
		meter.note(ms, p, work, rendered)
	if on_frame.is_valid():
		on_frame.call(ms, _parts(ms), work)
	work.clear()
	_marks.clear()
	if ms > BIG_FREEZE_MS:
		_big_freezes += 1
	_second_time += ms / 1000.0
	_second_frames += 1
	if _second_time >= 1.0:
		var fps := _second_frames / _second_time
		if fps < DROP_FPS and not _in_drop:
			_drops += 1
		_in_drop = fps < DROP_FPS
		_second_time = 0.0
		_second_frames = 0
	var now := Time.get_ticks_msec()
	if now >= _memory_at and not paused:
		_memory_at = now + MEMORY_EVERY_MS
		_note_memory(now)
	_refresh += delta
	if visible and _refresh >= REFRESH:
		refresh()


## Adds the memory at `now` (ms since the start) to `memory`.
func _note_memory(now: int) -> void:
	var page := _gl.memory()
	memory.append([now / 1000, page[0] if page.size() > 0 else 0.0, page[2] if page.size() > 2 else 0.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, int(Performance.get_monitor(Performance.OBJECT_COUNT))])
	if memory.size() > MEMORY_KEPT:
		memory.pop_front()


## What the engine holds now, for the line F3 prints (Main.print_debug): "chunks 121, video 215.3 MB (textures
## 120.1), objects 52034, nodes 8123".
func held() -> String:
	return "chunks %d, video %.1f MB (textures %.1f), objects %d, nodes %d" % [chunks,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]


## The memory by minute in one line for the report: "Memory by minute (page heap, engine, video
## MB; objects, thousands): 1:00 712 256 215 52 · 2:00 …", or "" before the first minute.
func memory_line() -> String:
	if memory.is_empty():
		return ""
	var web := OS.has_feature("web")
	var items := PackedStringArray()
	for m: Array in memory:
		var at: int = m[0]
		var item := "%d:%02d " % [at / 60, at % 60]
		if web:
			item += "%d %d " % [roundi(m[1]), roundi(m[2])]
		items.append(item + "%d %d" % [roundi(m[3]), roundi(m[4] / 1000.0)])
	return ("Memory by minute (page heap, engine, video MB; objects, thousands): " if web
		else "Memory by minute (video MB; objects, thousands): ") + " · ".join(items)


## The frame of `ms` before in six parts, ms: the game's code, the engine's work, the
## drawing (0 for both when the engine's signals did not come in it), and the rest in
## three: before the frame in the page's callback, between the callbacks, after the
## drawing (all in the middle one off the web, see ENGINE).
func _parts(ms: float) -> PackedFloat32Array:
	var game_ms := 0.0
	for what: String in work:
		game_ms += work[what] / 1000.0
	var engine := 0.0
	var draw := 0.0
	if _draw_at >= _last_frame_at and _drawn_at >= _draw_at and _last_frame_at > 0:
		engine = maxf((_draw_at - _last_frame_at) / 1000.0 - game_ms, 0.0)
		draw = (_drawn_at - _draw_at) / 1000.0
	var rest := maxf(ms - game_ms - engine - draw, 0.0)
	var before := 0.0
	var after := 0.0
	if _callback_at > 0 and draw > 0.0:
		before = clampf((_frame_at - _callback_at) / 1000.0, 0.0, rest)
		after = clampf((_callback_end - _drawn_at) / 1000.0, 0.0, rest - before)
	return PackedFloat32Array([game_ms, engine, draw, before, rest - before - after, after])


## The renderer's own work on the CPU as it told it last (see `viewports`), `draw` ms where it is not timed.
func _render_time(draw: float) -> float:
	var out := 0.0
	for rid in viewports:
		out += RenderingServer.viewport_get_measured_render_time_cpu(rid)
	return out if out > 0.0 else draw


## Keeps what took the time of a freeze of `ms`, the parts of the game's code noted
## and the rest, and writes it to the log.
func _record_freeze(ms: float) -> void:
	var parts := []
	for what: String in work:
		parts.append([what, work[what] / 1000.0])
	var four := _parts(ms)
	if four[1] > 0.0 or four[2] > 0.0:
		parts.append([ENGINE, four[1]])
		parts.append([DRAW, four[2]])
	if four[3] > 0.0:
		parts.append([INPUT, four[3]])
	parts.append([REST, four[4]])
	if four[5] > 0.0:
		parts.append([AFTER, four[5]])
	parts.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	if _tap[1] != "" and Time.get_ticks_msec() - int(_tap[0]) <= TAP_MS:
		mark(TAP, _tap[1])
	var marks: Array = _marks.keys()
	marks.sort()
	for m: String in marks if not marks.is_empty() else [NO_MARK]:
		freeze_marks[m] = freeze_marks.get(m, 0) + 1
	last_freeze = [ms, parts.slice(0, FREEZE_PARTS), marks]
	var told := []
	for m: String in marks:
		told.append(m + (" " + _marks[m] if _marks[m] != "" else ""))
	freeze_log.append([Time.get_ticks_msec() / 1000.0, ms, parts.slice(0, FREEZE_PARTS), told,
		roundi(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), scene])
	if freeze_log.size() > LOG_SIZE:
		_drop_freeze()
	if not long_frames.is_empty():
		attach_long_frames()
	if worst_freeze.is_empty() or ms > worst_freeze[0]:
		worst_freeze = last_freeze
	if Time.get_ticks_msec() - _freeze_logged >= FREEZE_LOG_EVERY:
		_freeze_logged = Time.get_ticks_msec()
		Journal.info("perf", "freeze %s" % freeze_text([ms, last_freeze[1], told], FREEZE_PARTS, 0))
	if ms >= STALL_MS and ms < SLEPT_MS:
		stalled.emit(int(ms / 1000.0))


## Lets go of the oldest freeze kept, one of the paused game first: the log is read and copied from under the pause, while
## the world is built farther round in longer frames (ChunkStreamer.PAUSE_RANGE), which would push the game's own out.
func _drop_freeze() -> void:
	for i in freeze_log.size():
		if PAUSE in freeze_log[i][3]:
			freeze_log.remove_at(i)
			return
	freeze_log.pop_front()


## A freeze as "84 ms: drawing 52, chunks 30 · mesh", with its `parts` biggest
## parts and what was marked before it: as many marks as fit `room` letters (the panel's line after "Freeze "), all of
## them with 0 (the journal's line, with what each mark says).
static func freeze_text(f: Array, parts_shown := FREEZE_PARTS, room := LINE - 7) -> String:
	var parts := []
	for p: Array in f[1].slice(0, parts_shown):
		parts.append("%s %d" % [p[0], roundi(p[1])])
	var text := Lang.f("%d ms: %s", [roundi(f[0]), ", ".join(parts)])
	if f.size() > 2:
		for i in f[2].size():
			var item: String = (" · " if i == 0 else ", ") + f[2][i]
			if room > 0 and text.length() + item.length() > room:
				break
			text += item
	return text


## What is measured here, for the page (StatsWindow adds what the game holds): FrameLoad.told, the last `most` freezes, the
## picture as it was drawn last and the bytes of video memory.
func told(most: int) -> Dictionary:
	return meter.told().merged({"freezes": freezes(most), "video": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
		"calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"triangles": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))})


## From now on `counts` is asked each second what was sent and got till then (FrameLoad.counts); an empty one, no longer.
func count_bytes(counts: Callable) -> void:
	meter.counts = counts


## The last `most` freezes of the running game, the newest first, those within GATHER seconds of each other as one, the
## longest told: [{"at" (unix time), "ms", "parts" (names, the biggest first), "more" (others beside it)}].
func freezes(most: int) -> Array:
	var out := []
	var start := Time.get_unix_time_from_system() - Time.get_ticks_msec() / 1000.0
	var till := INF
	for i in range(freeze_log.size() - 1, -1, -1):
		var f: Array = freeze_log[i]
		if PAUSE in f[3]:
			continue
		if not out.is_empty() and till - f[0] <= GATHER:
			out.back().more += 1
			if f[1] <= out.back().ms:
				continue
		elif out.size() == most:
			break
		else:
			out.append({"more": 0})
			till = f[0]
		out.back().merge({"at": int(start + f[0]), "ms": f[1], "parts": f[2].map(func(p: Array) -> String: return p[0])}, true)
	return out


## The memory the game holds here, bytes; -1 where neither the page nor the system says.
func memory_now() -> int:
	var page := _gl.memory()
	return int((page[0] + page[2]) * 1048576.0) if page.size() > 2 else -1


## What came before the freezes, the most frequent first, as many as fit a line:
## "Freezes after: mesh 30, save 12, nothing 8".
func marks_text() -> String:
	var marks: Array = freeze_marks.keys()
	marks.sort_custom(func(a: String, b: String) -> bool: return freeze_marks[a] > freeze_marks[b])
	var text := "Freezes after:"
	for i in marks.size():
		var item := "%s %s %d" % ["" if i == 0 else ",", marks[i], freeze_marks[marks[i]]]
		if text.length() + item.length() > LINE:
			break
		text += item
	return text


func refresh() -> void:
	_refresh = 0.0
	text_label.text = summary(true, true)
	_fit(summary(true))
	_graph.queue_redraw()


## Keeps the panel within the screen: as wide as its longest line where that fits,
## the lines wrapped to the screen's edge where it does not (a phone held upright).
func _fit(plain: String) -> void:
	var font := text_label.get_theme_font("normal_font")
	var font_size := text_label.get_theme_font_size("normal_font_size")
	var widest := 0.0
	for line in plain.split("\n"):
		widest = maxf(widest, UiStyle.text_width(line, font_size, font))
	var frame := get_theme_stylebox("panel").get_minimum_size().x if has_theme_stylebox("panel") else 0.0
	# On the screen, where the HUD may be drawn scaled.
	var on_screen := get_global_transform_with_canvas()
	var room := (get_viewport_rect().size.x - on_screen.origin.x) / on_screen.get_scale().x - EDGE - frame
	if width > 0.0:
		room = width - frame
	var wrap := widest + 1.0 > room
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	text_label.custom_minimum_size.x = floorf(room) if wrap or width > 0.0 else 0.0


## The statistics as text; `full` adds the renderer lines, `colored` marks the numbers
## with BBCode colours for the panel (the log gets plain text).
func summary(full := false, colored := false) -> String:
	var recent := _recent()
	var worst := 0.0
	for ms in recent:
		worst = maxf(worst, ms)
	var sorted := recent.duplicate()
	sorted.sort()
	var low_ms: float = sorted[int(sorted.size() * 0.99)] if not sorted.is_empty() else 0.0
	var avg := _total_frames / _total_time if _total_time > 0.0 else 0.0
	var last: float = _frames[(_next - 1 + HISTORY) % HISTORY]
	var now := roundi(Engine.get_frames_per_second())
	var low := roundi(1000.0 / low_ms) if low_ms > 0.0 else 0
	var c := func(text: String, color: Color) -> String:
		return "[color=#%s]%s[/color]" % [color.to_html(false), text] if colored else text
	# Few short lines, so the panel is low and fits across a phone held upright
	# (WIDTH): LINE letters of the pixel font at most.
	var lines := [
		Lang.f("FPS %s · avg %s · 1%% %s · frame %s ms", [c.call(str(now), fps_color(now)),
			c.call(str(roundi(avg)), fps_color(avg)), c.call(str(low), fps_color(low)),
			c.call("%.1f" % last, frame_color(last))]),
		Lang.f("Max %s ms · freezes %s / %s · <30 FPS %s", [c.call("%.0f" % worst, frame_color(worst)),
			c.call(str(_freezes), UiStyle.GOOD if _freezes == 0 else UiStyle.ACCENT),
			c.call(str(_big_freezes), UiStyle.GOOD if _big_freezes == 0 else UiStyle.DANGER),
			c.call(str(_drops), UiStyle.GOOD if _drops == 0 else UiStyle.DANGER)]),
	]
	var parts := PANEL_FREEZE_PARTS if colored else FREEZE_PARTS
	if not last_freeze.is_empty():
		# With marks the panel shows the biggest part alone, so the line fits.
		var marked: bool = last_freeze.size() > 2 and not last_freeze[2].is_empty()
		lines.append(Lang.f("Freeze %s", [freeze_text(last_freeze, 1 if full and marked else parts)]))
		lines.append(marks_text() if full else Lang.f("Worst %s", [freeze_text(worst_freeze, parts)]))
	if full:
		var p := Performance
		lines.append(Lang.f("Calls %d · objects %d · tris %dk", [
			p.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			p.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			roundi(p.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0)]))
		var video := p.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
		var world := Lang.f("World in %.1f s · chunks %d", [world_ms / 1000.0, chunks])
		# The memory is counted in debug builds alone (not in the browser's).
		var memory := p.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
		if memory > 0.0:
			lines.append(world)
			lines.append(Lang.f("Video %d MB · memory %d MB", [roundi(video), roundi(memory)]))
		else:
			lines.append(world + Lang.f(" · video %d MB", [roundi(video)]))
		if auto_quality != "":
			lines.append(auto_quality)
	return "\n".join(lines)


## Colour of a frame rate: green from 55 FPS, amber from 30, red below.
static func fps_color(fps: float) -> Color:
	if fps >= 55.0:
		return UiStyle.GOOD
	return UiStyle.ACCENT if fps >= DROP_FPS else UiStyle.DANGER


## Colour of a frame time, the same as the graph's bars.
static func frame_color(ms: float) -> Color:
	if ms > FREEZE_MS:
		return UiStyle.DANGER
	return UiStyle.ACCENT if ms > 1000.0 / DROP_FPS else UiStyle.GOOD


## Frame times of the last HISTORY frames that have been recorded.
func _recent() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for ms in _frames:
		if ms > 0.0:
			out.append(ms)
	return out


## One bar per frame across the whole width, newest on the right; lines at 60 and
## 30 FPS. Bars over 50 ms (freezes) are red, over 33 ms amber. A graph wider than
## HISTORY pixels draws the bars wider, so they still reach the left edge.
func _draw_graph() -> void:
	var h := _graph.size.y
	var scale := h / 66.0
	var n := mini(floori(_graph.size.x), HISTORY)
	if n <= 0:
		return
	var step := _graph.size.x / n
	_graph.draw_rect(Rect2(Vector2.ZERO, _graph.size), Color(0, 0, 0, 0.35))
	for i in n:
		var ms: float = _frames[(_next - n + i + HISTORY) % HISTORY]
		if ms <= 0.0:
			continue
		var bar := minf(h, ceilf(ms * scale))
		var x := floorf(i * step)
		_graph.draw_rect(Rect2(x, h - bar, floorf((i + 1) * step) - x, bar), frame_color(ms))
	for fps in [60.0, 30.0]:
		var y := floorf(h - 1000.0 / fps * scale)
		_graph.draw_rect(Rect2(0, y, _graph.size.x, 1), Color(UiStyle.INK, 0.45))


## The chunks shown counted again (ChunkStreamer.counted).
func set_chunks(n: int) -> void:
	chunks = n
