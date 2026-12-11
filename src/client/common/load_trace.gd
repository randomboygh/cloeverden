extends RefCounted
## Where the loading of a world got to, kept where a page that hangs leaves it. In a phone's
## browser a load of a saved world stood still at 18 % with the seconds stopped (2026-12-09),
## and nothing told where: the journal's file goes to the browser's store a minute at a time
## (Journal.WEB_FLUSH_MS), so a page that hangs before that loses the whole run. So while a
## world loads on the web, each step about to begin (Journal.trace: the server's steps, the
## chunks made and meshed, the parts of the frame, the warm-up) goes at once into the page's
## localStorage, which the browser keeps even when the page is closed hung; the next start
## reads it (previous) and «Подробные данные → Прошлый запуск» shows it. A load that ends
## (finish) takes it away, so only a load that never ended leaves one.

const Journal := preload("res://src/shared/log/journal.gd")

## The page's localStorage key.
const KEY := "cloeverden_load_trace"
## How many of the last steps are kept: a frame of the loading tells about 20.
const KEEP := 40

## The steps the last load before this start left unfinished, the oldest first ([] when it
## ended, or off the web).
static var previous := PackedStringArray()
static var _read := false
static var _storage: JavaScriptObject = null
static var _lines := PackedStringArray()
static var _began := 0
static var _last := ""


## Reads what a load before this start of the page left (previous), once a start.
static func read_previous() -> void:
	if _read or not OS.has_feature("web"):
		return
	_read = true
	_storage = JavaScriptBridge.get_interface("localStorage")
	if _storage == null:
		return
	var kept: Variant = _storage.getItem(KEY)
	if kept is String and kept != "":
		previous = (kept as String).split("\n", false)
	_storage.removeItem(KEY)


## A world begins to load: its steps are kept from now on (`what`, the first step).
static func begin(what: String) -> void:
	read_previous()
	if _storage == null:
		return
	_lines.clear()
	_last = ""
	_began = Time.get_ticks_msec()
	Journal.trace_sink = Callable(load("res://src/client/common/load_trace.gd"), "step")
	step(what)


## The step `what` begins: kept with the seconds since the load began, written at once (the
## same step again only when another came between, so a frame's repeats do not crowd the rest out).
static func step(what: String) -> void:
	if _storage == null or what == _last:
		return
	_last = what
	_lines.append("%.2f s %s" % [(Time.get_ticks_msec() - _began) / 1000.0, what])
	if _lines.size() > KEEP:
		_lines = _lines.slice(_lines.size() - KEEP)
	_storage.setItem(KEY, "\n".join(_lines))


## The load is over (the world shown, or the load left for the menu): nothing is kept.
static func finish() -> void:
	if Journal.trace_sink.is_valid():
		Journal.trace_sink = Callable()
	if _storage != null:
		_storage.removeItem(KEY)
	_lines.clear()
