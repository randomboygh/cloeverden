extends "res://tests/scene_case.gd"
## Hands at random on the game's screen, a phone's fingers and a computer's mouse by turns: buttons and the world tapped and
## held, lists flung, a second finger, «back», keys, the wheel, letters typed, the screen turned. What they look for is a
## script's error. The engine the tests run on tells of one and goes on; a build for players is made without these checks,
## and there a call on nothing ends the game at once, with no word in any log (the book's «Cards» opened over a list
## scrolled down, 0.6.1767). The hands do what no test has thought of: they met that one in a minute or two.
##
## `--part world`: in the demo world with everything known, among its things, in every window of the game;
## `--part menu`: from the game's start, over the menu's pages, worlds made, played in, left and deleted.
## `--seconds N` of it (300).
##
## Played every night with that night's seed (nightly.yml), not on a pull request: what they find is seldom its own. With an
## error come the acts before it; with its TEST_SEED the hands do the same again, the game's frames not quite.
## They press «Delete» too, so only in a data folder of its own (XDG_DATA_HOME), which run_all.sh gives:
## TEST_SEED=7 tests/run_all.sh hands_world hands_menu

const Content := preload("res://src/shared/content/content.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const Keys := preload("res://src/client/input/keys.gd")
const ApartServer := preload("res://src/client/net/apart_server.gd")
const ROOT := "user://test_saves/hands"
## A phone held sideways.
const SCREEN := Vector2i(2244, 1080)
## Buttons shut to the hands: the end of the run, and the photo mode, which reads the world's picture: without a screen
## there is none.
const NEVER := ["[quit]", "[photo_mode]", "[tunnel_get]", "[tunnel_get_and_start]"]
const NEVER_KEYS := ["photo"]
## And these in the part `world`: out of it, by the death screen or by the pages of the main menu, which is the pause.
const STAY := ["[main_menu]", "[single_player]", "[multiplayer]", "[editors]"]
## What the hands do, and how often against the rest.
const ACTS := {"_press": 46, "_hold": 4, "_fling": 16, "_two_fingers": 5, "_back": 5, "_key": 6, "_wheel": 2, "_type": 3, "_turn": 2,
	"_tap_anywhere": 4, "_wait": 4, "_change_hands": 1}
## And in the part `world` besides.
const ACTS_IN_WORLD := {"_visit": 5, "_give": 3}
## How much of the time the mouse is in the hands, and how many of its presses are by the right button.
const BY_MOUSE := 0.35
const RIGHT := 0.2
## Of so many buttons met by chance the one pressed least is pressed, so that none is left out.
const CHOICE := 5
## What is typed into a field: figures, two alphabets, and what the game's own texts and files give a meaning to.
const LETTERS := "0123456789 abzАБя[]%\"\\-."
## The acts told with an error.
const TOLD := 12

var part := "world"
var seconds := 300
var _rng := RandomNumberGenerator.new()
## What can be done here, each as often as it should come.
var _acts: Array[String] = []
## The servers they started, each a process.
var _servers: Array[int] = []
## The last acts, with their time.
var _done := PackedStringArray()
## How many times each button and thing was taken.
var _taken := {}
## The things there are, for the bag.
var _items: Array[String] = []
## Places of the errors told already.
var _told := {}
## The mouse is in the hands (_change_hands), and its button held down last.
var _mouse := false
var _held := MOUSE_BUTTON_LEFT


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size() - 1:
		if args[i] == "--part":
			part = args[i + 1]
		elif args[i] == "--seconds":
			seconds = int(args[i + 1])
	if OS.get_environment("XDG_DATA_HOME") == "" or part not in ["world", "menu"]:
		_check(false, "--part world or menu, in a data folder of its own (XDG_DATA_HOME): tests/run_all.sh hands_world hands_menu")
		_finish()
		return
	_test_settings()
	node_added.connect(_shut)
	_rng.seed = hash([OS.get_environment("TEST_SEED"), part])
	# A link opens no browser here, a server's tunnel is not found (and not downloaded: NEVER).
	OS.set_environment("PATH", "/nowhere")
	var often: Dictionary = ACTS.merged(ACTS_IN_WORLD) if part == "world" else ACTS
	for act: String in often:
		for i: int in often[act]:
			_acts.append(act)
	_run()


func _run() -> void:
	WorldStore.erase_dir(ROOT)
	WorldStore.root = ROOT
	if part == "world":
		await _enter_world()
	else:
		# The menu's own scene, with a folder of saves given: without one it goes past itself for a run with words of its own.
		_show("res://scenes/start.tscn")
		await _frames(5)
	# Not before the first frames: without a screen the engine makes the window small in them.
	root.size = SCREEN
	await _frames(20)
	var until := Time.get_ticks_msec() + seconds * 1000
	while Time.get_ticks_msec() < until:
		await call(_acts[_rng.randi() % _acts.size()])
		if _rng.randf() < 0.5:
			await _frames(_rng.randi() % 8)
		checks += 1
		_tell()
		_note_server()
	_sum_up()
	for pid in _servers:
		if OS.is_process_running(pid):
			OS.kill(pid)
	_finish("hands (%s)" % part)


## A server started from the menu is a process of its own, which goes on when the game is closed: it is stopped at the end.
func _note_server() -> void:
	var pid: int = ApartServer.one.pid if ApartServer.one != null else -1
	if pid > 0 and pid not in _servers:
		_servers.append(pid)


## The demo world: a town with every station and store, a player who knows everything and has every card.
func _enter_world() -> void:
	WorldStore.write_current(WorldStore.DEMO_SEED, {})
	var main := _show("res://scenes/main.tscn", true)
	while not main.ready_to_play:
		await process_frame
	# Put beside things from afar.
	main.host.trust_client()
	main.view.turning = true
	for r: Dictionary in Content.records("items"):
		_items.append(r.id)
	for shop in [main.workshop, main.host.workshop]:
		shop.knowledge.from_dict({"seen": _items, "known": []})
	for album in [main.character.album, main.host.player.album]:
		for c: Dictionary in Cards.ALL:
			album.add_parts(c.id, 40, 1)
		for i in 5:
			album.add_wild()


## The scene `path` in play, with the saves in ROOT; `straight`: past the menu.
func _show(path: String, straight := false) -> Node:
	var scene: Node = load(path).instantiate()
	scene.save_root = ROOT
	if straight:
		scene.skip_setup = true
	root.add_child(scene)
	# Some windows start the game anew (Main.restart).
	current_scene = scene
	return scene


# --- What the hands do --------------------------------------------------------------

func _press() -> void:
	var b := _button()
	if b == null:
		await _tap_anywhere()
		return
	_say("tap %s" % _words(b))
	await _tap(_inside(b), 1 + _rng.randi() % 4)


func _hold() -> void:
	var b := _button()
	if b != null:
		_say("hold %s" % _words(b))
		await _tap(_inside(b), 20 + _rng.randi() % 50)


## A list flung, or the world turned; now and then something is tapped as the list still runs.
func _fling() -> void:
	var from := _anywhere()
	var by := Vector2(_rng.randf_range(-60, 60), _rng.randf_range(-700, 700))
	if _rng.randf() < 0.3:
		by = Vector2(by.y, by.x)
	_say("fling %s → %s" % [from.round(), (from + by).round()])
	await _swipe(from, from + by, 2 + _rng.randi() % 10)
	_touch(from + by, false)
	if _rng.randf() < 0.5:
		await _frames(_rng.randi() % 5)
		await _tap_anywhere()


func _two_fingers() -> void:
	if _mouse:
		await _wheel()
		return
	var from := _anywhere()
	var to := _anywhere()
	_say("two fingers %s → %s" % [from.round(), to.round()])
	await _swipe(from, to, 2 + _rng.randi() % 6)
	await _tap(_anywhere(), 1, 1)
	_touch(to, false)


## Android's «back».
func _back() -> void:
	_say("back")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)


## A key of the game, or Esc.
func _key() -> void:
	var a: Array = Keys.ACTIONS[_rng.randi() % Keys.ACTIONS.size()]
	var code: int = a[3][0]
	if a[0] in NEVER_KEYS or _rng.randf() < 0.2:
		code = KEY_ESCAPE
	_say("key %s" % OS.get_keycode_string(code))
	_type_key(code, true)
	await _frames(1 + _rng.randi() % 20)
	_type_key(code, false)


func _wheel() -> void:
	var at := _anywhere()
	var up := _rng.randf() < 0.5
	_say("wheel %s at %s" % ["up" if up else "down", at.round()])
	for i in 1 + _rng.randi() % 4:
		for down: bool in [true, false]:
			_click(MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN, at, down)
		await process_frame


## The mouse taken, or the fingers. The game goes over to a mouse that moves a second after the last touch.
func _change_hands() -> void:
	_mouse = _rng.randf() < BY_MOUSE
	_say("by the mouse from now on" if _mouse else "by fingers from now on")
	var until := Time.get_ticks_msec() + (1100 if _mouse else 0)
	while Time.get_ticks_msec() < until:
		await process_frame


## Letters into the field that waits for them.
func _type() -> void:
	var field := root.gui_get_focus_owner()
	if not (field is LineEdit or field is TextEdit):
		await _press()
		return
	var text := ""
	for i in 1 + _rng.randi() % 6:
		text += LETTERS[_rng.randi() % LETTERS.length()]
	_say("type «%s»" % text)
	for letter in text:
		_type_key(KEY_NONE, true, letter.unicode_at(0))
		await process_frame
	if _rng.randf() < 0.5:
		_type_key(KEY_ENTER, true)
		_type_key(KEY_ENTER, false)


func _turn() -> void:
	# A window tells its size between two steps of the engine: one scene has the place of the other by then.
	if current_scene == null:
		return
	root.size = Vector2i(root.size.y, root.size.x)
	_say("the screen turned: %s" % root.size)


func _tap_anywhere() -> void:
	var at := _anywhere()
	_say("tap at %s" % at.round())
	await _tap(at, 1 + _rng.randi() % 3)


func _wait() -> void:
	_say("wait")
	await _frames(_rng.randi() % 40)


## A thing set down, of a kind met least so far, walked up to and tapped.
func _visit() -> void:
	if not _playing():
		return
	var main := current_scene
	var all: Array = main.placed.things
	if all.is_empty():
		return
	var e: Dictionary = all[_rng.randi() % all.size()]
	for i in CHOICE:
		var other: Dictionary = all[_rng.randi() % all.size()]
		if _taken.get(other.item, 0) < _taken.get(e.item, 0):
			e = other
	_taken[e.item] = _taken.get(e.item, 0) + 1
	_say("beside %s" % e.item)
	main.host.player.teleport(Vector3(e.cell) + Vector3(1.5, 1.0, 1.5))
	# The view comes after the body, not at once.
	for i in 60:
		await process_frame
		if current_scene != main or not _playing():
			return
		var at: Vector2 = main.view.container.global_position + main.view.image_of(main.placed.center(e)) * main.view.view_scale
		if Rect2(Vector2.ZERO, root.size).has_point(at):
			_say("tap it at %s" % at.round())
			await _tap(at, 2)
			return


func _give() -> void:
	if not _playing():
		return
	var id := _items[_rng.randi() % _items.size()]
	_say("given %s" % id)
	current_scene.host.player.inventory.add(id, 1 + _rng.randi() % 5)


## Whether there is a world in play (one is being made after a restart).
func _playing() -> bool:
	return current_scene != null and current_scene.get("host") != null and current_scene.ready_to_play


# --- What they are made of -----------------------------------------------------------

## A finger set down or lifted, or a button of the mouse, which has come there first.
func _touch(at: Vector2, down: bool, finger := 0) -> void:
	if _mouse:
		if down:
			_held = MOUSE_BUTTON_RIGHT if _rng.randf() < RIGHT else MOUSE_BUTTON_LEFT
			_point(at, Vector2.ZERO, 0)
		_click(_held, at, down)
		return
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = at
	e.pressed = down
	Input.parse_input_event(e)


func _tap(at: Vector2, frames: int, finger := 0) -> void:
	_touch(at, true, finger)
	await _frames(frames)
	_touch(at, false, finger)


## A button of the mouse pressed or let go, or a notch of its wheel.
func _click(button: MouseButton, at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.position = at
	e.global_position = at
	e.pressed = down
	Input.parse_input_event(e)


## The mouse moved by `by` to `at` with the buttons `held` down.
func _point(at: Vector2, by: Vector2, held: int) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.relative = by
	e.button_mask = held
	Input.parse_input_event(e)


## A finger, or the mouse, drawn from `from` to `to` over `steps` frames and left there.
func _swipe(from: Vector2, to: Vector2, steps: int) -> void:
	_touch(from, true)
	await process_frame
	for i in steps:
		if _mouse:
			_point(from.lerp(to, float(i + 1) / steps), (to - from) / steps, 1 << (_held - 1))
			await process_frame
			continue
		var e := InputEventScreenDrag.new()
		e.position = from.lerp(to, float(i + 1) / steps)
		e.relative = (to - from) / steps
		e.velocity = e.relative * 60.0
		Input.parse_input_event(e)
		await process_frame


func _type_key(code: int, down: bool, letter := 0) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.unicode = letter
	e.pressed = down
	Input.parse_input_event(e)


func _anywhere() -> Vector2:
	return Vector2(_rng.randf() * root.size.x, _rng.randf() * root.size.y)


## A point of `c` on the screen, not at its edge.
func _inside(c: Control) -> Vector2:
	return c.get_global_transform_with_canvas() * (c.size * Vector2(_rng.randf_range(0.2, 0.8), _rng.randf_range(0.2, 0.8)))


## A button on the screen, of some taken by chance the one pressed least; null where there is none.
func _button() -> BaseButton:
	var all: Array[BaseButton] = []
	_collect(root, all)
	if all.is_empty():
		return null
	var out := all[_rng.randi() % all.size()]
	for i in CHOICE:
		var other := all[_rng.randi() % all.size()]
		if _taken.get(_words(other), 0) < _taken.get(_words(out), 0):
			out = other
	_taken[_words(out)] = _taken.get(_words(out), 0) + 1
	return out


func _collect(n: Node, out: Array[BaseButton]) -> void:
	if n is CanvasItem and not n.is_visible_in_tree():
		return
	if n is BaseButton and not n.disabled:
		var box: Rect2 = n.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, n.size)
		if box.intersects(Rect2(Vector2.ZERO, root.size)):
			out.append(n)
	for k in n.get_children():
		_collect(k, out)


## A button the hands must not press is shut as it comes, once it has its words: a tap at random finds it too.
func _shut(n: Node) -> void:
	if n is BaseButton:
		_shut_by_words.call_deferred(n.get_instance_id())


func _shut_by_words(id: int) -> void:
	var b := instance_from_id(id) as BaseButton
	if b == null:
		return
	for words: String in [b.tooltip_text, b.text if b is Button else ""]:
		if words in NEVER or part == "world" and words in STAY:
			b.disabled = true


## A button by its key: "Button «[cards]»".
static func _words(b: BaseButton) -> String:
	return "%s «%s»" % [b.get_class(), b.tooltip_text if b.tooltip_text != "" or not b is Button else b.text]


# --- What is told --------------------------------------------------------------------

func _say(act: String) -> void:
	_done.append("%.3f %s" % [Time.get_ticks_msec() / 1000.0, act])
	if _done.size() > TOLD:
		_done.remove_at(0)


## An error the first time it comes from its place, with the acts before it in the same line, for all that shows a FAIL line.
func _tell() -> void:
	for place: String in _errors.places():
		if not _told.has(place):
			_told[place] = true
			printerr("FAIL: %s · a window of %d×%d, the acts before it, seconds from the start: %s"
				% [place, root.size.x, root.size.y, " · ".join(_done)])


## Each error once with its count; the engine's own too, no failure by themselves: a script gave it what it does not take.
func _sum_up() -> void:
	var places: Dictionary = _errors.places()
	for place: String in places:
		print("script error, %d times: %s" % [places[place], place])
	var engine := {}
	for text: String in _errors.engine:
		engine[text] = engine.get(text, 0) + 1
	for text: String in engine:
		print("the engine's error, %d times: %s" % [engine[text], text])
