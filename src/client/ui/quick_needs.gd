extends HBoxContainer
## The quick «поесть», «попить», «поспать» beside the state panel (VitalsPanel): a button
## for each need, shown only while that need is urgent (VitalsPanel.urgent: under 10), or all of them
## while the bag is open (`pinned`). Each holds the need's picture and a strip of how full
## it is. A tap eats one portion of the food that spoils soonest (best_food), drinks from a
## vessel of water or a plain drink (best_drink), or lies down to sleep (the server takes
## the body to its nearest bed, Character.sleep). A hold of «поесть» or «попить» opens a
## list of what the bag holds of it (choices): the finger slides to one and lets go to have
## it; let go on the button, the list stays for a tap. With the setting `auto_eat` the body
## eats and drinks by itself when hungry or thirsty (update). The user's picks, 2026-12-19.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const TabRow := preload("res://src/client/ui/tab_row.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/inventory.gd")
const Vitals := preload("res://src/shared/game/vitals.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const VitalsPanel := preload("res://src/client/ui/vitals_panel.gd")

## The needs in their order: what of the vitals, its picture, its strip's colour, its tip.
const NEEDS := [
	["satiety", "food", UiStyle.ACCENT, "[eat]"],
	["water", "water", UiStyle.COLD, "[drink]"],
	["energy", "sleep", UiStyle.MUTED, "[go_to_sleep]"],
]
## A button's width, in UI px (its height is the state panel's).
const WIDTH := 34
## The need's picture is drawn this many times its size, to be seen at a glance.
const ICON_SCALE := 2
## The strip at a button's bottom: its height and its room from the frame.
const STRIP := 4
const STRIP_PAD := 6
## How long a press must last to open the list, ms; how far the finger may slip meanwhile.
const HOLD_MS := 350
const HOLD_SLIP := 10.0
## The most rows of the list, and a row's height.
const LIST_ROWS := 8
const ROW_HEIGHT := 22
## Seconds between two bites or gulps the body takes by itself.
const AUTO_PAUSE := 3.0

var game
## Where the list goes (the HUD), so it lies over the rest and not in the row.
var host: Control
## Shows every button whatever the state (the bag open).
var pinned := false
## The needs whose button shows now (their keys, in the order of NEEDS).
var shown: Array = []
var _buttons := {}
var _values := {}
## The list opened by a hold: its panel (null when closed), what it is of, and its rows
## with the bag's slot each.
var list: PanelContainer
var _list_of := ""
var _rows: Array = []
## The press on a button: its need ("" none), the touch's index (-2 the mouse), where it
## began, which press it is (a timer of an older one does nothing).
var _down := ""
var _finger := -1
var _from := Vector2.ZERO
var _turn := 0
var _auto_wait := 0.0


func _init(g = null) -> void:
	game = g


func _ready() -> void:
	add_theme_constant_override("separation", -2)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for n: Array in NEEDS:
		var b := TabRow.small_button("", _none)
		b.tooltip_text = n[3]
		b.custom_minimum_size = Vector2(WIDTH, VitalsPanel.HEIGHT + 12)
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
		b.gui_input.connect(_on_input.bind(n[0], b))
		b.draw.connect(_draw_button.bind(n, b))
		b.visible = false
		add_child(b)
		_buttons[n[0]] = b
	visible = false


## Takes the state of `vitals` (and the bag, for the body eating by itself) for this
## moment, `delta` seconds after the last.
func update(vitals, delta: float) -> void:
	var now := []
	for n: Array in NEEDS:
		var v: float = vitals.get(n[0])
		if absf(v - _values.get(n[0], -100.0)) >= 1.0:
			_values[n[0]] = v
			_buttons[n[0]].queue_redraw()
		if pinned or VitalsPanel.urgent(n[0], v):
			now.append(n[0])
	if now != shown:
		shown = now
		for k: String in _buttons:
			_buttons[k].visible = k in shown
		if not _list_of in shown:
			close_list()
	visible = not shown.is_empty()
	_auto(vitals, delta)


## The body eats and drinks by itself when hungry or thirsty, one bite or gulp in AUTO_PAUSE
## (the setting «есть и пить самому», off by default; asleep it does not).
func _auto(vitals, delta: float) -> void:
	_auto_wait = maxf(0.0, _auto_wait - delta)
	if game == null or _auto_wait > 0.0 or not game.settings.value("auto_eat") or vitals.asleep or vitals.health <= 0.0:
		return
	var inv = game.character.inventory
	var i := -1
	if vitals.water < Vitals.THIRSTY:
		i = best_drink(inv)
	if i < 0 and vitals.satiety < Vitals.HUNGRY:
		i = best_food(inv)
	if i >= 0:
		game.net.request(Protocol.EAT, [i])
		_auto_wait = AUTO_PAUSE


## The need's picture at the top, its strip at the bottom (red when low).
func _draw_button(n: Array, b: Button) -> void:
	var tex := ItemIcons.picture(n[1])
	var side := tex.get_size() * ICON_SCALE
	b.draw_texture_rect(tex, Rect2(Vector2(floorf((b.size.x - side.x) / 2.0), 5.0), side), false)
	var v: float = _values.get(n[0], Vitals.MAX)
	var r := Rect2(STRIP_PAD, b.size.y - STRIP_PAD - STRIP - 2, b.size.x - 2 * STRIP_PAD, STRIP)
	b.draw_rect(r, UiStyle.WELL)
	var color: Color = UiStyle.DANGER if VitalsPanel.urgent(n[0], v) else n[2]
	b.draw_rect(Rect2(r.position, Vector2(roundf(r.size.x * clampf(v / Vitals.MAX, 0.0, 1.0)), STRIP)), color)


## A press, a slide and a let go on button `b` of need `what`: touches from any finger
## (the other thumb may walk), and the mouse's clicks that do not copy a touch.
func _on_input(event: InputEvent, what: String, b: Button) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _down == "":
			_press(what, event.index, b.get_global_transform() * event.position)
		elif not event.pressed and event.index == _finger:
			_let_go(what, b, b.get_global_transform() * event.position)
		b.accept_event()
	# The mouse's own clicks (not copies of a touch): the button still draws its press.
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.pressed and _down == "":
			_press(what, -2, b.get_global_transform() * event.position)
		elif not event.pressed and _finger == -2:
			_let_go(what, b, b.get_global_transform() * event.position)
	elif event is InputEventScreenDrag and event.index == _finger \
			or event is InputEventMouseMotion and _finger == -2 and event.device != InputEvent.DEVICE_ID_EMULATION:
		var at: Vector2 = b.get_global_transform() * event.position
		if list == null and at.distance_to(_from) > HOLD_SLIP * get_global_transform().get_scale().x:
			_turn += 1
		_light(at)


func _press(what: String, finger: int, at: Vector2) -> void:
	_down = what
	_finger = finger
	_from = at
	_turn += 1
	if what == _list_of:
		return
	close_list()
	if what != "energy":
		get_tree().create_timer(HOLD_MS / 1000.0, true).timeout.connect(_held.bind(_turn))


func _held(turn: int) -> void:
	if turn == _turn and _down != "":
		open_list(_down)


func _let_go(what: String, b: Button, at: Vector2) -> void:
	_down = ""
	_finger = -1
	_turn += 1
	if list != null:
		var row := _row_at(at)
		if row >= 0:
			_have(_rows[row][1])
			close_list()
		elif not b.get_global_rect().has_point(at):
			close_list()
		return
	if b.get_global_rect().has_point(at):
		act(what)


## Does the quick thing of need `what`: eats, drinks or lies down to sleep.
func act(what: String) -> void:
	if game == null:
		return
	if what == "energy":
		game.net.request(Protocol.SLEEP, [true])
		return
	var inv = game.character.inventory
	var i := best_food(inv) if what == "satiety" else best_drink(inv)
	if i < 0:
		game.character.nag("quick_" + what, "[nothing_to_eat]" if what == "satiety" else "[nothing_to_drink]")
		return
	_have(i)


func _have(slot: int) -> void:
	if game != null:
		game.net.request(Protocol.EAT, [slot])


## Opens the list of what the bag holds for need `what` under its button (choices); none,
## it says so.
func open_list(what: String) -> void:
	close_list()
	var slots := choices(game.character.inventory, what == "water") if game != null else []
	if slots.is_empty():
		if game != null:
			game.character.nag("quick_" + what, "[nothing_to_eat]" if what == "satiety" else "[nothing_to_drink]")
		return
	_list_of = what
	list = PanelContainer.new()
	list.add_theme_stylebox_override("panel", UiStyle.panel(Vector4(4, 4, 4, 4)))
	list.mouse_filter = Control.MOUSE_FILTER_STOP
	list.z_index = 2
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	list.add_child(column)
	var inv = game.character.inventory
	for i: int in slots.slice(0, LIST_ROWS):
		var s: Array = inv.slots[i]
		var row := Button.new()
		row.focus_mode = Control.FOCUS_NONE
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.custom_minimum_size = Vector2(0, ROW_HEIGHT)
		row.icon = ItemIcons.of_stack(s)
		row.text = "%s%s" % [Lang.t(Items.title(s[0])), " ×%d" % int(s[1]) if int(s[1]) > 1 else ""]
		row.add_theme_color_override("font_color", UiStyle.INK)
		row.add_theme_color_override("font_hover_color", UiStyle.INK)
		row.add_theme_constant_override("h_separation", 4)
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			row.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		row.pressed.connect(_pick.bind(i))
		column.add_child(row)
		_rows.append([row, i])
	(host if host != null else get_parent()).add_child(list)
	var r: Rect2 = _buttons[what].get_global_rect()
	list.reset_size()
	list.global_position = Vector2(r.position.x, r.end.y + 2.0 * get_global_transform().get_scale().y)
	_light(Vector2(-1, -1))


func _pick(slot: int) -> void:
	_have(slot)
	close_list()


func _none() -> void:
	pass


func close_list() -> void:
	if list != null:
		list.queue_free()
	list = null
	_list_of = ""
	_rows = []


## Lights the row under the finger.
func _light(at: Vector2) -> void:
	var lit := _row_at(at)
	for k in _rows.size():
		var row: Button = _rows[k][0]
		row.add_theme_stylebox_override("normal", UiStyle.slot(true) if k == lit else StyleBoxEmpty.new())


func _row_at(at: Vector2) -> int:
	for k in _rows.size():
		if _rows[k][0].get_global_rect().has_point(at):
			return k
	return -1


## Whether a tap at `p` (canvas pixels) is on the buttons or the list.
func covers(p: Vector2, room: float) -> bool:
	if list != null and list.get_global_rect().grow(room).has_point(p):
		return true
	return is_visible_in_tree() and get_global_rect().grow(room).has_point(p)


## Whether stack `s` is eaten for its food: it feeds more than it quenches, and brings
## no visions, no sickness, no drunkenness, no cure.
static func _food(id: String) -> bool:
	return Items.food(id) > 0.0 and Items.food(id) >= Items.drink(id) and Items.visions(id) <= 0.0 \
		and Items.sickens(id) <= 0.0 and Items.strong(id) <= 0.0 and Items.cures(id) <= 0.0


## Whether stack `s` is drunk for the water: a vessel holding some (Items.holds), or a drink
## that quenches more than it feeds, not strong, not a medicine.
static func _drink(s: Array) -> bool:
	var id: String = s[0]
	if Items.holds(id) > 0:
		return Items.drink(id) > 0.0 and Inventory.water_left(s) > 0 and Items.calm(id) <= 0.0 and Items.fortify(id) <= 0.0
	return Items.drink(id) > 0.0 and Items.drink(id) > Items.food(id) and Items.strong(id) <= 0.0 \
		and Items.cures(id) <= 0.0 and Items.heal(id) <= 0.0


## The bag's slot to eat from at a tap: the plain food that spoils soonest (Inventory.freshness;
## what never spoils last), -1 when there is none.
static func best_food(inv) -> int:
	var best := -1
	var best_fresh := INF
	for i in inv.slots.size():
		var s = inv.slots[i]
		if s == null or not _food(s[0]):
			continue
		var f: float = inv.freshness(i)
		f = 2.0 if f < 0.0 else f
		if f < best_fresh:
			best = i
			best_fresh = f
	return best


## The bag's slot to drink from at a tap: a vessel of water first (the emptiest, so it frees
## soonest), then a plain drink that spoils soonest; -1 when there is none.
static func best_drink(inv) -> int:
	var best := -1
	var best_score := INF
	for i in inv.slots.size():
		var s = inv.slots[i]
		if s == null or not _drink(s):
			continue
		var score: float
		if Items.holds(s[0]) > 0:
			score = Inventory.water_left(s) / float(Items.holds(s[0]))
		else:
			var f: float = inv.freshness(i)
			score = 10.0 + (2.0 if f < 0.0 else f)
		if score < best_score:
			best = i
			best_score = score
	return best


## The bag's slots offered by a hold: everything that feeds (`drinks` false) or quenches,
## the plain ones first by how soon they spoil, then the rest (raw, strong, healing).
static func choices(inv, drinks: bool) -> Array:
	var plain := []
	var other := []
	for i in inv.slots.size():
		var s = inv.slots[i]
		if s == null:
			continue
		var id: String = s[0]
		if drinks:
			if _drink(s):
				plain.append(i)
			elif Items.drink(id) > Items.food(id) and Items.holds(id) <= 0:
				other.append(i)
		elif _food(id):
			plain.append(i)
		elif Items.food(id) > 0.0 and Items.food(id) >= Items.drink(id):
			other.append(i)
	var fresh := func(a: int, b: int) -> bool:
		var fa: float = inv.freshness(a)
		var fb: float = inv.freshness(b)
		return (2.0 if fa < 0.0 else fa) < (2.0 if fb < 0.0 else fb)
	plain.sort_custom(fresh)
	other.sort_custom(fresh)
	return plain + other
