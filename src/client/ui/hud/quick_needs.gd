extends Control
## «Поесть», «попить», «поспать» by a tap on the need's tile of the state panel (VitalsPanel, whose child it is): a clear
## part lies over each tile that shows (`place`), under SHOW_FROM or with the bag open. A tap eats one portion of the food
## that spoils soonest (best_food), drinks from a vessel of water or a plain drink (best_drink), or lies down to sleep (the
## server takes the body to its nearest bed, Character.sleep). A hold of the food or the water opens a
## list of what the bag holds of it (choices): the finger slides to one and lets go to have
## it; let go on the tile, the list stays for a tap. With the setting `auto_eat` the body
## eats and drinks by itself when hungry or thirsty (update). The user's picks, 2026-12-19; on the tiles and no buttons
## of their own: 2026-12-27.

const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Vitals := preload("res://src/shared/game/player/vitals.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const VitalsPanel := preload("res://src/client/ui/hud/vitals_panel.gd")
const Press := preload("res://src/client/common/press.gd")
const ButtonTips := preload("res://src/client/ui/kit/button_tips.gd")
const HoldList := preload("res://src/client/ui/kit/hold_list.gd")

## The needs in their order, each with its tip.
const NEEDS := {"satiety": "[eat]", "water": "[drink]", "energy": "[go_to_sleep]"}
## How long a press must last to open the list, ms; how far the finger may slip meanwhile.
const HOLD_MS := Press.HOLD_MS
const HOLD_SLIP := Press.SLIP
## The most rows of the list (its rows' look: HoldList).
const LIST_ROWS := 8
## Seconds between two bites or gulps the body takes by itself.
const AUTO_PAUSE := 3.0

var game
## Where the list goes (the HUD), so it lies over the rest and not in the row.
var host: Control
## The state's panel, whose tiles these are.
var panel: VitalsPanel
## The needs that can be tapped now (their keys, in the order of NEEDS).
var shown: Array = []
var _parts := {}
## The list opened by a hold (HoldList, null when closed; its rows' values are the bag's
## slots) and what it is of.
var list: HoldList
var _list_of := ""
## The press on a tile: its need ("" none), the touch's index (-2 the mouse), where it
## began, which press it is (a timer of an older one does nothing).
var _down := ""
var _finger := -1
var _from := Vector2.ZERO
var _turn := 0
var _auto_wait := 0.0


func _init(g = null, over: VitalsPanel = null) -> void:
	game = g
	panel = over


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for what: String in NEEDS:
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		c.tooltip_text = NEEDS[what]
		c.set_meta(ButtonTips.OWN_HOLD, true)
		c.gui_input.connect(_on_input.bind(what, c))
		c.visible = false
		add_child(c)
		_parts[what] = c
	if panel != null:
		panel.laid_out.connect(place)
	place()


## Lays the parts over the panel's tiles.
func place() -> void:
	shown = []
	for what: String in NEEDS:
		var r := panel.tile_rect(what) if panel != null else Rect2()
		var c: Control = _parts[what]
		c.visible = r.has_area()
		if c.visible:
			shown.append(what)
			c.position = r.position
			c.size = r.size
	if _list_of != "" and not _list_of in shown:
		close_list()


## The body eats and drinks by itself when hungry or thirsty, one bite or gulp in AUTO_PAUSE
## (the setting «есть и пить самому», off by default; asleep it does not).
func update(vitals, delta: float) -> void:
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


## A press, a slide and a let go on the tile `b` of need `what`: touches from any finger
## (the other thumb may walk), and the mouse's clicks that do not copy a touch.
func _on_input(event: InputEvent, what: String, b: Control) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _down == "":
			_press(what, event.index, b.get_global_transform() * event.position)
		elif not event.pressed and event.index == _finger:
			_let_go(what, b, b.get_global_transform() * event.position)
		b.accept_event()
	# The mouse's own clicks (not copies of a touch).
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.pressed and _down == "":
			_press(what, -2, b.get_global_transform() * event.position)
		elif not event.pressed and _finger == -2:
			_let_go(what, b, b.get_global_transform() * event.position)
		b.accept_event()
	elif event is InputEventScreenDrag and event.index == _finger \
			or event is InputEventMouseMotion and _finger == -2 and event.device != InputEvent.DEVICE_ID_EMULATION:
		var at: Vector2 = b.get_global_transform() * event.position
		if list == null and at.distance_to(_from) > HOLD_SLIP * get_global_transform().get_scale().x:
			_turn += 1


func _press(what: String, finger: int, at: Vector2) -> void:
	_down = what
	_finger = finger
	_from = at
	_turn += 1
	_light()
	if what == _list_of:
		return
	close_list()
	if what != "energy":
		Press.begin(self, get_viewport_transform() * at)
		get_tree().create_timer(HOLD_MS / 1000.0, true).timeout.connect(_held.bind(_turn))


func _held(turn: int) -> void:
	if turn == _turn and _down != "":
		open_list(_down)
		Press.end(self)
		if list != null:
			Press.done(self, game)
			list.follow(HoldList.MOUSE if _finger == -2 else _finger, _parts[_down])


func _let_go(what: String, b: Control, at: Vector2) -> void:
	_down = ""
	_finger = -1
	_turn += 1
	Press.end(self)
	_light()
	# An open list follows the finger itself (HoldList): its row, off it, or the list stays.
	if list != null:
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


## Opens the list of what the bag holds for need `what` under its tile (choices); none,
## it says so.
func open_list(what: String) -> void:
	close_list()
	var slots := choices(game.character.inventory, what == "water") if game != null else []
	if slots.is_empty():
		if game != null:
			game.character.nag("quick_" + what, "[nothing_to_eat]" if what == "satiety" else "[nothing_to_drink]")
		return
	_list_of = what
	_light()
	list = HoldList.new()
	list.picked.connect(_pick)
	list.left.connect(close_list)
	var inv = game.character.inventory
	for i: int in slots.slice(0, LIST_ROWS):
		var s: Array = inv.slots[i]
		list.add_row(ItemIcons.of_stack(s), "%s%s" % [Lang.t(Items.title(s[0])), " ×%d" % int(s[1]) if int(s[1]) > 1 else ""], i)
	(host if host != null else get_parent()).add_child(list)
	var r: Rect2 = _parts[what].get_global_rect()
	list.reset_size()
	list.global_position = Vector2(r.position.x, r.end.y + 2.0 * get_global_transform().get_scale().y)


func _pick(slot: int) -> void:
	_have(slot)
	close_list()


## The tile pressed, or whose list is open, is lit.
func _light() -> void:
	if panel != null:
		panel.pressed = _down if _down != "" else _list_of


func close_list() -> void:
	if list != null:
		list.queue_free()
	list = null
	_list_of = ""
	_light()


## Whether a tap at `p` (canvas pixels) is on the list (the tiles are the panel's).
func covers(p: Vector2, room: float) -> bool:
	return list != null and list.get_global_rect().grow(room).has_point(p)


## Whether stack `s` is eaten for its food: it feeds more than it quenches, and brings
## no visions, no sickness, no drunkenness, no cure.
static func _food(id: String) -> bool:
	return Items.food(id) > 0.0 and Items.food(id) >= Items.drink(id) and Items.visions(id) <= 0.0 \
		and Items.sickens(id) <= 0.0 and Items.strong(id) <= 0.0 and Items.cures(id) <= 0.0


## Whether stack `s` is drunk for the water: a vessel holding some (Items.holds), or a drink
## that quenches more than it feeds, not strong, not a medicine, nor one kept for tiredness (Items.wakes).
static func _drink(s: Array) -> bool:
	var id: String = s[0]
	if Items.holds(id) > 0:
		return Items.drink(id) > 0.0 and Inventory.water_left(s) > 0 and Items.calm(id) <= 0.0 and Items.fortify(id) <= 0.0
	return Items.drink(id) > 0.0 and Items.drink(id) > Items.food(id) and Items.strong(id) <= 0.0 \
		and Items.cures(id) <= 0.0 and Items.heal(id) <= 0.0 and Items.wakes(id) <= 0.0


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
