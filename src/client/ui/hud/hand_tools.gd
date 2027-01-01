extends "res://src/client/ui/bag/slot_list.gd"
## The list a hand opens when held (SlotList; backlog 2м item 9, decision 223): on the hotbar over its cell, its left edge
## on the hotbar's (user 2026-12-20), and on the tab «Персонаж» by the hand's cell there. Two sections, each under its
## strip (the owner's ask 2026-12-23): the tools (`tools`: those that work what is in front first, then bare hands, the
## best tool of each class in the bag, lights, instruments, kites) and the weapons (`weapons`: the best of each class,
## faint without what they shoot, how much of it is in the bag at the row's end). The one picked is put in that hand
## (Controls.put_in_hand: what the hand held goes back as with any change). A tap on the cell while it is open closes it
## (Hud.tap_hand). The action button is left as it is.

const ItemIcons := preload("res://src/client/common/item_icons.gd")
const FactChips := preload("res://src/client/ui/bag/fact_chips.gd")
const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The most rows of the tools (their look: HoldList).
const LIST_ROWS := 8
## The classes of tools that work a cell faced, by what digs it or the deposit on it (WorldActions.dug_record).
const FOR_DIG := {"pickaxe": "pickaxe", "shovel": "shovel", "axe": "axe"}

## Whose left edge the list stands on over a cell of its own (the hotbar's panel); null, the cell's.
var edge: Control
## The hotbar's cells by hand.
var _bar := {}


## The hotbar's cell `slot` of hand `h` (attach: any other cell of it).
func attach_bar(slot, h: int) -> void:
	_bar[h] = slot
	attach(slot, h)


## Opens the list of hand `h` over its cell of the hotbar.
func open(h: int) -> void:
	if _bar.has(h):
		open_by(_bar[h], h)


func fill(into: HoldList, h: Variant) -> bool:
	var inv = game.character.inventory
	var held: String = game.controls.hands[h]
	var parts := [tools(inv, held, suited()), weapons(inv, held)]
	# Bare hands alone make no section: they stand with the weapons.
	var apart: bool = parts[0].size() > 1 and not parts[1].is_empty()
	if not apart:
		parts = [parts[0] + parts[1]]
	into.up = true
	for i in parts.size():
		if apart:
			into.add_section(["hammer", "duel"][i], ["[tools]", "[weapons]"][i])
		# The first choice lies nearest the finger: at the bottom, over the cell.
		for k in range(parts[i].size() - 1, -1, -1):
			var id: String = parts[i][k]
			var pic := ItemIcons.of_item(id) if id != "" else ItemIcons.picture("hand_left" if h == 0 else "hand")
			into.add_row(pic, Lang.t(Items.title(id) if id != "" else "[hands]"), id, id == held,
				ammo_of(inv, id), FactChips.unarmed(inv, id))
	return true


## What weapon `id` shoots and how much of it bag `inv` has, as a row's fact (HoldList.add_row); none for the rest.
static func ammo_of(inv, id: String) -> Array:
	var shoots: String = Items.get_item(id).get("ammo", "") if id != "" else ""
	if shoots == "" or Tools.weapon(id).is_empty():
		return []
	var n: int = inv.count(shoots)
	return [[ItemIcons.of_item(shoots), str(n) if n > 0 else "[no_n2]", n == 0]]


func over_window(slot: Control) -> bool:
	return not slot in _bar.values()


func place(at: Rect2, room: Rect2) -> void:
	if over_window(cell):
		super(at, room)
		return
	var left := at.position.x
	if edge != null and edge.is_visible_in_tree():
		left = (list.get_parent().get_global_transform().affine_inverse() * edge.get_global_rect()).position.x
	list.stand(at, room, [HoldList.OVER, HoldList.RIGHT, HoldList.LEFT], left)


## Puts item `id` ("" bare hands) into hand `h`.
func take(id: Variant, h: Variant) -> void:
	game.controls.put_in_hand(id, h)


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
			if game.world.get_cell(cell.x, cell.y, cell.z) != Mat.AIR:
				kind = FOR_DIG.get(game.actions.dug_record(cell).dig, "")
		if kind != "" and not kind in out:
			out.append(kind)
	return out


## The tools a hand may take up from bag `inv`, in order (the first nearest the finger): the best tool of each class in
## `kinds` (what works what is in front), bare hands (""), the best tool of every other class in the bag
## (Tools.WORLD_KINDS first; no weapons), then every light, instrument and kite; `held`, the hand's thing, among them
## even when not the best of its class. At most LIST_ROWS.
static func tools(inv, held: String, kinds: Array) -> Array:
	var out: Array = []
	for kind: String in kinds:
		var id := Tools.best_of(inv, kind)
		if id != "" and not id in out:
			out.append(id)
	out.append("")
	var arms := Tools.WEAPON_KINDS + [Tools.SHIELD]
	var classes: Array = Tools.WORLD_KINDS.filter(func(k: String) -> bool: return not k in Tools.WEAPON_KINDS)
	var others: Array = []
	for s in inv.slots:
		if s == null or not kept(s[0]) or Items.get_item(s[0]).get("tool", "none") in arms:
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
	if held != "" and not held in out and not Items.get_item(held).get("tool", "none") in arms:
		out.insert(mini(out.size(), LIST_ROWS - 1), held)
	if out.size() > LIST_ROWS:
		var keep := out.slice(0, LIST_ROWS)
		if held in out and not held in keep:
			keep[LIST_ROWS - 1] = held
		out = keep
	return out


## The weapons a hand may take up from bag `inv`, in order: the best of each class of Tools.WEAPON_KINDS and the best shield, and `held`,
## the hand's own one, after the best of its class when it is not that one.
static func weapons(inv, held: String) -> Array:
	var out: Array = []
	for kind: String in Tools.WEAPON_KINDS + [Tools.SHIELD]:
		var id := Tools.best_of(inv, kind)
		if id != "":
			out.append(id)
		if held != "" and held != id and Items.get_item(held).get("tool", "none") == kind:
			out.append(held)
	return out


## Whether item `id` is one a hand keeps holding (Controls._kept_in_hand): a tool, a light,
## a musical instrument, a kite, a bird call or a sky lantern.
static func kept(id: String) -> bool:
	var item := Items.get_item(id)
	return item.get("tool", "none") != "none" or item.get("light", 0.0) > 0.0 or item.get("instrument", {}).get("sound", "") != "" \
			or item.get("kite", {}).get("line", 0.0) > 0.0 or item.get("bird_call", 0) > 0 or item.get("sky_lantern", {}).get("kind", "") != ""
