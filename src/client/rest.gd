extends RefCounted
## The rest of the game behind the main menu, from its first frames on: the scripts its own scene (start.gd) does without,
## some 170 000 lines to that scene's 25 000, then Main, made beside it unseen, a step a frame (Main.build_step), which has
## the menu from then on as it stands (Main.take_over), then what only the menu's windows and editors need. All on the main
## thread, a script or a step a frame (behind): a browser gives the game no threads, and elsewhere static variables read the
## mods' data as they are set, as the menu does. A world or a window asked for before it is all there waits for it behind
## the loading screen, which gives it the frames nearly whole (hurry).
##
## One by one the scripts would take four times as long as all at once: the engine forgets what it read of a script once
## nothing being compiled names it, and reads it again for the next that does. So it is kept from forgetting (_keep) by two
## small scripts in a loop, written before every export with the list of the scripts (tools/script_order.gd): NAMES names
## each of them and LOOP, LOOP names NAMES. Neither is ever compiled. Ours, which names one of the scripts through the two,
## has the engine read that one, and all it read stays as long as ours is there: some 70 MB in a browser, let go of when a
## world needs the room (let_go).
## A game run from its folder has no list: there the rest comes in GROUPS and only when asked for.
##
## The browser builds the last start's shaders meanwhile (tools/web_programs.js): behind the menu gently, by how long it is
## let be (Calm.patience), behind the loading screen as many as it takes.

const Journal := preload("res://src/shared/log/journal.gd")
const Calm := preload("res://src/client/common/calm.gd")

## What tools/script_order.gd writes into `dir`: the list, and the two scripts in a loop.
const ORDER := "rest_order.gd"
const NAMES := "rest_names.gd"
const LOOP := "rest_loop.gd"
const KEEPER := "extends RefCounted\nconst ALL := preload(\"%s\")\nstatic func keep(_one: ALL.LOOP.NAMES.N%d) -> void:\n\tpass\n"
## Without the list: each loads what its scripts name and the ones before it have not brought. Few of them, as each reads
## again what those named (these four take a sixth longer than all at once, seven or eleven two fifths).
const GROUPS := ["res://src/shared/game/session.gd", "res://src/client/net/local_host.gd", "res://src/client/ui/hud/hud.gd",
	"res://src/client/main.gd"]
const MAIN := "res://scenes/main.tscn"
## Microseconds a frame of the menu gives this, and one of the loading screen: a script or a step at least. Where drawing
## that screen is slow (a browser without a video card) it gives four times what the drawing took, up to HURRY_MOST_US.
const BEHIND_US := 8000
## One of the menu that the browser will not show, as a phone's builds a shader meanwhile (the page's `unseen`).
const UNSEEN_US := 40000
const HURRY_US := 100000
const HURRY_MOST_US := 500000
## The menu is in use this long after a tap, a key or the pointer moved (msec): nothing is loaded meanwhile.
const CALM_MS := 250
## What making Main counts for beside the scripts, in lines (fraction), and a group.
const MAIN_LINES := 12000
const GROUP_LINES := 45000

## Where the list is (a test writes its own).
static var dir := "res://"
## The scripts and their lines, how many of them the menu's own scene has brought (they are only kept read) and how many
## are there once Main has all it needs; the next one.
static var _list := PackedStringArray()
static var _lines := PackedInt32Array()
static var _own := 0
static var _main := 0
static var _next := 0
static var _keeper: GDScript = null
## The scripts loaded. The engine goes over its scripts at its end, the last loaded first, and stops short where dropping
## one drops the next, which here are what it names: held, none goes before all were gone over (582 leaked otherwise).
static var _held: Array[GDScript] = []

## Main, once the scripts it needs are there, and whether it is made whole.
var main: Node = null
var built := false
## What all of it took so far, in microseconds, the waits left out.
var took_us := 0
## The page's part in the shaders (window.cloeverden_ahead), null off the web, and the ms it was last told one may take: -1
## for as many as it takes, -2 before it was told anything.
var page = JavaScriptBridge.get_interface("cloeverden_ahead") if OS.has_feature("web") else null
var _may_take := -2
## The menu's own scene, null once Main has the menu.
var _start: Node
var _hurried_at := 0


func _init(start: Node) -> void:
	_start = start
	if not _list.is_empty():
		return
	if ResourceLoader.exists(dir.path_join(ORDER)):
		var order: GDScript = load(dir.path_join(ORDER))
		for row: String in order.LIST.split("\n"):
			_list.append(row.get_slice(" ", 0))
			_lines.append(int(row.get_slice(" ", 1)))
		_own = order.OWN
		_main = order.MAIN
	else:
		_in_groups()


static func _in_groups() -> void:
	_list = PackedStringArray(GROUPS)
	_lines.resize(GROUPS.size())
	_lines.fill(GROUP_LINES)
	_own = 0
	_main = GROUPS.size()
	_next = 0
	_keeper = null


## Whether the scripts come one by one: a group would hold the menu for seconds.
static func by_one() -> bool:
	return _list.size() != GROUPS.size()


## A frame of the menu with nothing asked for: a script or a step, several where they are small, none while the menu is in
## use or something moves in it (Calm): one script may take a tenth of a second in a phone's browser.
func behind() -> void:
	var takes := 0 if Calm.moving() else Calm.patience(_calm())
	if page != null and takes != _may_take:
		_may_take = takes
		page.behind(takes, true)
	var unseen: bool = page != null and page.unseen
	if unseen:
		# Drawn, it would only lengthen what the browser's graphics process has to do.
		RenderingServer.render_loop_enabled = false
		(Engine.get_main_loop() as SceneTree).process_frame.connect(RenderingServer.set_render_loop_enabled.bind(true), CONNECT_ONE_SHOT)
	if not by_one() or built and _start == null and not left():
		return
	# Made whole and waiting for the menu to go over too: the birds would set off then, and hold what follows for their 11 s.
	Calm.work(page != null and page.building)
	if built and _start != null or in_use() or Calm.moving():
		return
	if done():
		let_go()
		return
	_go(UNSEEN_US if unseen else BEHIND_US)


## A frame of the loading screen.
func hurry() -> void:
	if page != null and _may_take != -1:
		_may_take = -1
		page.begin()
	var drawn := Time.get_ticks_usec() - _hurried_at if _hurried_at > 0 else 0
	_go(clampi(4 * drawn, HURRY_US, HURRY_MOST_US))
	_hurried_at = Time.get_ticks_usec()


## Whether the menu is in use (CALM_MS).
func in_use() -> bool:
	return _calm() < CALM_MS


func _calm() -> int:
	return Calm.ms((_start if _start != null else main).get_viewport())


## How far it has gone, 0 to 1 once Main is made.
func fraction() -> float:
	if built:
		return 1.0
	var all := MAIN_LINES
	var gone := 0
	for i in _main:
		all += _lines[i]
		if i < _next:
			gone += _lines[i]
	return float(gone) / all


## Nothing is left, for the menu's windows and editors neither.
static func done() -> bool:
	return _next == _list.size()


## Whether behind() has something to do yet: scripts to load, then what the engine read of them to let go of, so that a world
## has the room at once.
static func left() -> bool:
	return not done() or _keeper != null


## Main has the menu: what is left goes on under it.
func took_over() -> void:
	_start = null


## Lets go of what the engine read (some 0.3 s in a browser): the scripts loaded stay, those left come as they are asked for.
static func let_go() -> void:
	_keeper = null
	_next = _list.size()


## Goes on for `us` microseconds: the scripts Main needs, Main, and once it has the menu the scripts left.
func _go(us: int) -> void:
	var from := Time.get_ticks_usec()
	while Time.get_ticks_usec() - from < us:
		if _next < _main or _start == null and not done():
			_load_next()
		elif _start != null and not built:
			_make_main(us)
		else:
			break
	took_us += Time.get_ticks_usec() - from


## Main beside the menu's own scene, under its picture: the node, then a step of it each time.
func _make_main(us: int) -> void:
	if main != null:
		built = not main.build_step(us)
		return
	Journal.trace("the game's own scene")
	main = load(MAIN).instantiate()
	main.behind = _start
	main.save_root = _start.save_root
	var root := _start.get_tree().root
	root.add_child(main)
	# Before the menu's scene in the tree: that one has the keys first.
	root.move_child(main, _start.get_index())


static func _load_next() -> void:
	var i := _next
	Journal.trace("compile %s" % _list[i])
	if by_one() and not _keep(i):
		_in_groups()
		return
	_next += 1
	if i < _own:
		return
	var script := load(_list[i]) as GDScript
	# The engine may have made it already for one that names it, not compiled: `load` gives it as it is.
	if script != null and not script.can_instantiate():
		script.reload(true)
	_held.append(script)


## Has the engine read script `i` and keep what it read (see above); false when it cannot, the list being of other scripts
## than those here.
static func _keep(i: int) -> bool:
	if _keeper == null:
		_keeper = GDScript.new()
		# With a path, the one the engine makes up too, it would be compiled with all it names: every script at once.
		_keeper.resource_path = ""
	_keeper.source_code = KEEPER % [dir.path_join(NAMES), i]
	if _keeper.reload() == OK:
		return true
	Journal.error("start", "%s cannot be read with the list of the scripts: they come in groups" % _list[i])
	return false
