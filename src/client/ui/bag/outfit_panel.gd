extends VBoxContainer
## What the panel at the window's foot shows of the outfit put on last (InventoryWindow, `told` "outfit:<number>"): its
## things, those found nowhere faint, and its buttons: forget it (the second tap), change its name and picture
## (OutfitWindow), and remember what is worn now in its place, while that is something else. It is as tall as the facts
## and the buttons of a thing (`custom_minimum_size`, set by the window), so the window does not move.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Items := preload("res://src/shared/content/items.gd")
const Outfits := preload("res://src/shared/game/player/outfits.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")

const SIDE := 30
## Seconds «Забыть» stays red waiting for its second tap.
const ASK_WAIT := 4.0

## The outfit is forgotten.
signal forgotten

var game
## The outfit's number.
var at := -1
var forget: Button
var rename: Button
var keep: Button
var things: HBoxContainer
var _asks := TwoTap.new(ASK_WAIT)


func _init(g) -> void:
	game = g
	add_theme_constant_override("separation", 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	things = Kit.row(2)
	things.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(things)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(gap)
	var line := Kit.row(4)
	add_child(line)
	_asks.paint = func(b: Button, on: bool) -> void:
		TabRow.light(b, on, on)
		b.tooltip_text = "[press_again_to_forget_it]" if on else "[forget_the_outfit]"
	forget = TabRow.icon_button(UiStyle.icon("trash"), "[forget_the_outfit]", _forget)
	rename = TabRow.icon_button(UiStyle.icon("pencil"), "[name_and_picture]", func() -> void: game.hud.open_outfit(at))
	for b: Button in [forget, rename]:
		b.custom_minimum_size = Vector2(SIDE, SIDE)
		line.add_child(b)
	var side := Control.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(side)
	keep = Kit.button("[remember_what_is_worn]", _keep)
	line.add_child(keep)


## Shows outfit `i`, its things being where `found` says (Outfits.find).
func show_outfit(i: int, found: Dictionary) -> void:
	if i != at:
		_asks.disarm()
	at = i
	var o: Dictionary = game.character.outfits[i]
	var worn: Array = Outfits.slots().filter(func(on: String) -> bool: return o.gear.has(on))
	while things.get_child_count() < worn.size():
		var s := HotbarSlot.new(SIDE)
		s.icon_size = Vector2(24, 24)
		s.mouse_filter = Control.MOUSE_FILTER_PASS
		things.add_child(s)
	for k in things.get_child_count():
		var s = things.get_child(k)
		s.visible = k < worn.size()
		if not s.visible:
			continue
		var g: Array = o.gear[worn[k]]
		s.texture = ItemIcons.dyed(g[0], g[1]) if g[1] != "" else ItemIcons.of_item(g[0])
		s.fade = 1.0 if found.get(worn[k]) != null else 0.35
		s.tooltip_text = Items.title(g[0])
	keep.disabled = Outfits.is_on(game.character.inventory, o)


func _forget() -> void:
	if _asks.ask(forget):
		game.net.request(Protocol.OUTFIT_FORGET, [at])
		forgotten.emit()


func _keep() -> void:
	var o: Dictionary = game.character.outfits[at]
	game.net.request(Protocol.OUTFIT_SAVE, [at, o.name, o.pic, true])
