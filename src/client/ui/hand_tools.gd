extends Node
## The list of tools a hand of the hotbar opens when held (backlog 2м item 9, decision 223):
## a press held on a hand's cell (HotbarSlot.holds) slides a column of what that hand may
## take up over the cell (choices: the tools that work what is in front first, then bare
## hands, the best tool of each class in the bag, lights, instruments, kites), its left
## edge on the hotbar's (user 2026-12-20); the finger,
## still down, slides to one and lets go to put it in that hand (Controls.put_in_hand: what
## the hand held goes back as with any change). Let go on the cell, the list stays for a tap;
## let go anywhere else, it closes. A tap on the cell while it is open closes it (Hud.tap_hand).
## The action button is left as it is. `game` is the Main node.

const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const HoldList := preload("res://src/client/ui/kit/hold_list.gd")

## The most rows of the list (its rows' look: HoldList).
const LIST_ROWS := 8
## How long a hand's cell is held to open the list, ms (user 2026-12-20: as the quick needs).
const HOLD_MS := 350
## The room between the list and the cell, UI px.
const GAP := 4
## The classes of tools that work a cell faced, by what digs it (Mat.RECORDS[m].dig).
const FOR_DIG := {"pickaxe": "pickaxe", "shovel": "shovel", "axe": "axe"}

var game
## Where the list goes (the HUD), so it lies over the rest.
var host: Control
## Whose left edge the list stands on (the hotbar's panel); null, the cell's.
var edge: Control
## The list (null when closed, HoldList: its rows' values are the items) and the hand it is of.
var list: HoldList
var hand := -1
## The hands' cells (HotbarSlot) by hand.
var _slots := {}
## The finger that holds the cell open (its touch index, -2 the mouse, -1 none).
var _finger := -1


func _init(g = null) -> void:
	game = g


## Hand `h`'s cell `slot` opens the list when held; its finger is followed from then on.
func attach(slot, h: int) -> void:
	_slots[h] = slot
	slot.on_release = true
	slot.holds = true
	slot.hold_ms = HOLD_MS
	slot.held.connect(_held.bind(h))
	slot.gui_input.connect(_on_slot_input.bind(slot))


func _held(h: int) -> void:
	open(h)


## The cell's own touches: a press notes its finger; once the list is open, a slide
## lights the row under it and the let go picks it.
func _on_slot_input(event: InputEvent, slot: Control) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_finger = event.index
		elif event.index == _finger:
			_finger = -1
			_let_go(slot, slot.get_global_transform() * event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.pressed:
			_finger = -2
		elif _finger == -2:
			_finger = -1
			_let_go(slot, slot.get_global_transform() * event.position)
	elif list != null and (event is InputEventScreenDrag and event.index == _finger \
			or event is InputEventMouseMotion and _finger == -2 and event.device != InputEvent.DEVICE_ID_EMULATION):
		list.light(slot.get_global_transform() * event.position)


func _let_go(slot: Control, at: Vector2) -> void:
	if list == null:
		return
	var row := list.row_at(at)
	if row >= 0:
		pick(list.rows[row][1])
	elif not slot.get_global_rect().has_point(at):
		close()


## A press elsewhere than the list and the cell closes the list.
func _input(event: InputEvent) -> void:
	if list == null or not (event is InputEventScreenTouch or event is InputEventMouseButton) or not event.pressed:
		return
	var at: Vector2 = event.position
	if list.get_global_rect().has_point(at) or _slots.has(hand) and _slots[hand].get_global_rect().has_point(at):
		return
	close()


## Opens the list of hand `h` over its cell.
func open(h: int) -> void:
	close()
	if game == null or not _slots.has(h):
		return
	hand = h
	var held: String = game.controls.hands[h]
	var ids := choices(game.character.inventory, held, suited())
	list = HoldList.new()
	list.picked.connect(pick)
	# The first choice lies nearest the finger: at the bottom, over the cell.
	for k in range(ids.size() - 1, -1, -1):
		var id: String = ids[k]
		var pic := ItemIcons.of_item(id) if id != "" else ItemIcons.picture("hand_left" if h == 0 else "hand")
		list.add_row(pic, Lang.t(Items.title(id) if id != "" else "[hands]"), id, id == held)
	(host if host != null else get_parent()).add_child(list)
	list.reset_size()
	var r: Rect2 = _slots[h].get_global_rect()
	var gap := GAP * list.get_global_transform().get_scale().y
	var screen: Vector2 = list.get_viewport_rect().size
	var scale: Vector2 = list.get_global_transform().get_scale()
	var w := list.size.x * scale.x
	var left: float = edge.get_global_rect().position.x if edge != null and edge.is_visible_in_tree() else r.position.x
	var x := clampf(left, 0.0, maxf(0.0, screen.x - w))
	list.global_position = Vector2(x, maxf(0.0, r.position.y - list.size.y * scale.y - gap)).floor()


## Puts item `id` ("" bare hands) into the list's hand and closes the list.
func pick(id: String) -> void:
	var h := hand
	close()
	if game != null and h >= 0:
		game.controls.put_in_hand(id, h)


func close() -> void:
	if list != null:
		list.queue_free()
	list = null
	hand = -1


func is_open() -> bool:
	return list != null


## Whether a tap at `p` (canvas pixels) is on the list.
func covers(p: Vector2, room: float) -> bool:
	return list != null and list.get_global_rect().grow(room).has_point(p)


## The classes of tools that work what the body faces now: a tree an axe, a cell by
## what digs it (at the feet, then the head).
func suited() -> Array:
	var out: Array = []
	var who = game.character if game != null else null
	if who == null or game.world == null:
		return out
	var f: Vector3i = who.feet()
	var s: Vector2i = who.facing_step()
	for dy in [0, 1]:
		var cell := f + Vector3i(s.x, dy, s.y)
		var kind := ""
		if game.actions.tree_of(cell) != null:
			kind = "axe"
		else:
			var m: int = game.world.get_cell(cell.x, cell.y, cell.z)
			if m != Mat.AIR:
				kind = FOR_DIG.get(Mat.RECORDS[m].dig, "")
		if kind != "" and not kind in out:
			out.append(kind)
	return out


## What a hand may take up from bag `inv`, in order (the first nearest the finger): the best
## tool of each class in `kinds` (what works what is in front), bare hands (""), the best
## tool of every other class in the bag (Tools.WORLD_KINDS first), then every light,
## instrument and kite; `held`, the hand's thing, among them even when not the best of its
## class. At most LIST_ROWS.
static func choices(inv, held: String, kinds: Array) -> Array:
	var out: Array = []
	for kind: String in kinds:
		var id := Tools.best_of(inv, kind)
		if id != "" and not id in out:
			out.append(id)
	out.append("")
	var classes: Array = Tools.WORLD_KINDS.duplicate()
	var others: Array = []
	for s in inv.slots:
		if s == null or not kept(s[0]):
			continue
		var kind: String = Items.get_item(s[0]).get("tool", "none")
		if kind != "none":
			if not kind in classes:
				classes.append(kind)
		elif not s[0] in others:
			others.append(s[0])
	for kind: String in classes:
		var id := Tools.best_of(inv, kind)
		if id != "" and not id in out:
			out.append(id)
	for id: String in others:
		if not id in out:
			out.append(id)
	if held != "" and not held in out:
		out.insert(mini(out.size(), LIST_ROWS - 1), held)
	if out.size() > LIST_ROWS:
		var keep := out.slice(0, LIST_ROWS)
		if held != "" and not held in keep:
			keep[LIST_ROWS - 1] = held
		out = keep
	return out


## Whether item `id` is one a hand keeps holding (Controls._kept_in_hand): a tool, a light,
## a musical instrument or a kite.
static func kept(id: String) -> bool:
	var item := Items.get_item(id)
	return item.get("tool", "none") != "none" or item.get("light", 0.0) > 0.0 or item.get("note_sound", "") != "" \
			or item.get("kite_line", 0.0) > 0.0
