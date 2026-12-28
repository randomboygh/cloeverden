extends Node
## The scene the game starts with: the main menu alone, up in a third of the time the whole game takes to compile
## (docs/ARCHITECTURE.md «The menu's own scene»). It stands in for Main (main.gd): the menu and the settings read the
## same fields here, only those that have something to say before a world; the rest is null, as in Main before its
## modules are made. The rest of the game is loaded behind the menu as soon as it shows (rest.gd), Main made beside this
## scene, and the menu goes over to it as it stands (Main.take_over). What needs more than there is yet (a world, a window
## of the menu) waits for it behind the loading screen. Main is never left for this scene again.
## A server from the terminal and a start that asks for the game at once (`--join`, a link with `?server=`) go past it.

const Journal := preload("res://src/shared/log/journal.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const OldSaves := preload("res://src/client/old_saves.gd")
const SettingsScript := preload("res://src/client/ui/settings/settings.gd")
const SaveChoice := preload("res://src/client/save_choice.gd")
const UiFit := preload("res://src/client/common/ui_fit.gd")
const LoadTrace := preload("res://src/client/common/load_trace.gd")
const SoundBase := preload("res://src/client/audio/sound_base.gd")
const TouchGuard := preload("res://src/client/ui/kit/touch_guard.gd")
const Keys := preload("res://src/client/input/keys.gd")
const ButtonTips := preload("res://src/client/ui/kit/button_tips.gd")
const LastLog := preload("res://src/client/ui/debug/last_log.gd")
const StartTimes := preload("res://src/client/ui/debug/start_times.gd")
const MainMenu := preload("res://src/client/ui/menu/main_menu.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const MAIN := "res://scenes/main.tscn"
const SERVER := "res://scenes/server.tscn"
const REST := "res://src/client/rest.gd"
## Looks for a server of one's own left running apart from the game: on a computer, loaded there alone.
const APART_SERVER := "res://src/client/net/apart_server.gd"
## Frames the loading screen is shown before the rest of the game takes them.
const SHOW_FRAMES := 3

## When this script was compiled with every one it loads (StartTimes, as main.gd's).
static var _compiled_ms := Time.get_ticks_msec()


## The interface's place in Main's menu: its scale and the part of the screen it is fitted to (HudLayout.fit), nothing
## drawn.
class Place extends Control:
	var ui_size := 2
	var control_size := 2
	var minimap = null
	var perf = null
	## The pause's, never asked here (MenuPages.over_game).
	var froze := 0

	func fit(rect: Rect2, turning: bool, screen: Vector2) -> void:
		var s: float = UiFit.scales(rect, ui_size, turning, screen)[0]
		scale = Vector2(s, s)
		position = rect.position
		size = (rect.size / s).floor()

	func paint_news() -> void:
		pass

	func show_testing() -> void:
		pass

	func open_settings(_which: String) -> void:
		pass

	func open_report() -> void:
		pass

	func stats_key(_event: InputEventKey) -> bool:
		return false


## No server is joined or made in the game (ServerLink's fields the menu asks); one's own apart from it may run (`own`,
## ApartServer): it is joined from Main's menu.
class NoServer extends RefCounted:
	var join_url := ""
	var join_error := ""
	var hosted = null
	var own: Node = null

	func welcomed() -> bool:
		return false

	func leave_server() -> void:
		pass

	func apart() -> Node:
		return own

	func mine() -> Node:
		return null

	func made_here() -> Node:
		return own if own != null and own.up() else null

	func join_apart() -> void:
		pass


## What the player holds the game with: the menu lights the keyboard's button, the hints come, only without touch.
class Hands extends RefCounted:
	var touch := DisplayServer.is_touchscreen_available()


## Where a test keeps its saves ("" for the player's own), as Main's.
var save_root := ""
## Main's fields the menu, the settings and the choice of the world read or set.
var settings: SettingsScript
var save: SaveChoice
var link := NoServer.new()
var controls := Hands.new()
var hud: Place
var sound: SoundBase
var menu: MainMenu
var world_seed := 0
var world_options := {}
var world_mods: Array = []
var world_started := false
var ready_to_play := false
var cancelled := false
var auto_quality = null
var boats = null
var character = null
var chunks = null
var duel = null
var clock := {"gen": null, "day": 0}
var effects = null
var fight_fx = null
var fire_shadows = null
var host = null
var land = null
var map_keeper = null
var mod_reload = null
var net = null
## Main's; here there is none: PlayLog.of reads what the disk holds.
var play_log = null
var perf = null
var player = null
var props = null
var rules = null
var sky = null
var trip = null
var view = null
var warmup = null
var wildlife = null
var touch_guard := TouchGuard.new()
var _turning := UiFit.turns()
var _rect := Rect2()
var _rect_clock := 0.0
## The rest of the game on its way (rest.gd), null until the menu shows.
var rest = null
## Frames until the rest has them all, -1 while nothing waits for it, and since when it is waited for (msec).
var _wait := -1
var _asked_at := 0


func _ready() -> void:
	# The saves of the game's former name, moved before anything reads user:// (OldSaves).
	var moved := OldSaves.move()
	if "--server" in OS.get_cmdline_user_args():
		_leave_for(SERVER)
		return
	if save_root == "" and _straight_in():
		_leave_for(MAIN)
		return
	StartTimes.begin(_compiled_ms, true)
	LastLog.begin()
	LoadTrace.read_previous()
	var info := Protocol.build_info()
	Journal.begin("client", "%s %s · %s" % [Protocol.game_name(), info.get("version", "dev"), info.get("commit", "?")])
	if moved > 0:
		Journal.info("save", "moved %d files and folders of the saves from the game's former folder" % moved)
	settings = SettingsScript.new(self)
	settings.load()
	settings.use_page_quality()
	settings.use_language()
	settings.use_marks()
	sound = SoundBase.new(self)
	add_child(sound)
	save = SaveChoice.new(self)
	if save_root != "":
		WorldStore.root = save_root
	save.choose_world()
	if save_root == "" and OS.has_feature("pc"):
		load(APART_SERVER).watch(get_tree().root)
		link.own = load(APART_SERVER).one
	_build()
	StartTimes.mark("modules")


## The menu, over a place for the interface it is fitted to, and the buttons' hints, in layers as in Main.
func _build() -> void:
	hud = Place.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	SettingsScript.size_hud(hud, settings.values)
	get_viewport().size_changed.connect(_fit)
	_fit()
	var layer := CanvasLayer.new()
	layer.layer = 2
	# As Main's own (Main._build_menu), which this one becomes.
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	menu = MainMenu.new(self)
	menu.alone = true
	layer.add_child(menu)
	menu.open()
	var tips := CanvasLayer.new()
	tips.layer = 3
	add_child(tips)
	tips.add_child(ButtonTips.new(self))


## Whether this start goes past the menu's own scene: a server's address given to it, or any other word for Main.
static func _straight_in() -> bool:
	if not OS.get_cmdline_user_args().is_empty():
		return true
	if not OS.has_feature("web"):
		return false
	var v: Variant = JavaScriptBridge.eval("new URLSearchParams(location.search).get('server') || ''", true)
	return v is String and v != ""


func _leave_for(scene: String) -> void:
	set_process(false)
	get_tree().change_scene_to_file.call_deferred(scene)


func _fit() -> void:
	_rect = UiFit.seen_rect(get_viewport())
	hud.fit(_rect, _turning, get_viewport().get_visible_rect().size)


## As in Main: the engine crashes at its end on a translation still held. With the menu gone over to Main they are its.
func _exit_tree() -> void:
	if menu != null:
		Lang.drop()
		if rest != null:
			rest.let_go()


func _process(delta: float) -> void:
	if menu == null:
		return
	# The browser's bars come and go without a word (CameraRig.poll_safe_rect).
	_rect_clock += delta
	if _rect_clock >= 0.5:
		_rect_clock = 0.0
		if not UiFit.seen_rect(get_viewport()).is_equal_approx(_rect):
			_fit()
	if rest == null:
		if _wait >= 0 or StartTimes.marks.has("menu"):
			rest = load(REST).new(self)
		return
	if _wait > 0 and not rest.built:
		_wait -= 1
		return
	if _wait < 0:
		rest.behind()
	else:
		rest.hurry()
	if rest.built and (_wait >= 0 or not rest.in_use() and menu.setup_screen == null):
		_go_on()


func _input(event: InputEvent) -> void:
	if sound != null:
		sound.input(event)
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		controls.touch = true
	elif event is InputEventKey or (event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION):
		controls.touch = false
	touch_guard.input(event, get_viewport())


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		LastLog.running(false)
		if what == NOTIFICATION_WM_CLOSE_REQUEST:
			Journal.end()
		else:
			Journal.flush(true)
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		LastLog.running(true)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		Keys.press_back()


## The menu asks for a world, or for a window of its own (MainMenu.asked): the rest of the game first.
func begin_world() -> void:
	if _wait >= 0:
		return
	if menu.asked == "":
		StartTimes.mark("load")
	_asked_at = Time.get_ticks_msec()
	_wait = SHOW_FRAMES
	LoadTrace.begin("the rest of the game's scripts")


## Main starts again for another world; here none was made yet, and what asks for it (a window of the settings, a server
## left) is in Main's menu alone.
func restart(_go_in := true) -> void:
	begin_world()


## The loading left: what is loaded stays, for the next time.
func cancel_loading() -> void:
	_wait = -1
	LoadTrace.finish()
	StartTimes.marks.erase("load")
	menu.back_from_loading()


## The rest is here: Main has the menu from now on, as it stands.
func _go_on() -> void:
	StartTimes.rest_ms = rest.took_us / 1000
	if _wait >= 0:
		StartTimes.waited_ms = Time.get_ticks_msec() - _asked_at
		StartTimes.waited_apart = menu.asked != ""
	Journal.info("start", "the rest of the game is here: %.1f s of work%s" % [rest.took_us / 1000000.0,
		", waited for %.1f s" % (StartTimes.waited_ms / 1000.0) if _wait >= 0 else ""])
	var main: Node = rest.main
	rest.took_over()
	main.take_over(self)
	menu = null
	queue_free()


# --- What the loading screen asks (main_loading.gd) --------------------------

func loading_part() -> String:
	return "rest"


func loading_fraction() -> float:
	return rest.fraction() if rest != null else 0.0


func loading_phase() -> String:
	return "[loading_the_game]"
