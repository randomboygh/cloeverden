extends "res://src/client/ui/kit/window.gd"
## The bag window's first part (InventoryWindow, a chain of parts by topic): its fields and what every part asks: what is
## picked, the station it stands at, the item's name and picture, how wide the window and its parts are.

const IconTabs := preload("res://src/client/ui/kit/icon_tabs.gd")
const Items := preload("res://src/shared/content/items.gd")
const FactChips := preload("res://src/client/ui/bag/fact_chips.gd")
const ButtonTips := preload("res://src/client/ui/kit/button_tips.gd")
const StackRows := preload("res://src/client/ui/bag/stack_rows.gd")
const SlotDrag := preload("res://src/client/ui/bag/slot_drag.gd")
const FoldPart := preload("res://src/client/ui/kit/fold_part.gd")
const NotchPanel := preload("res://src/client/ui/kit/notch_panel.gd")
const StationSlots := preload("res://src/client/ui/bag/station_slots.gd")
const StoreHeads := preload("res://src/client/ui/bag/store_heads.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
## Room kept free at the bottom of the screen for the hotbar (its frame and the tab
## with the bag's load on it).
const HOTBAR := 68

## Where the window stands (`low`).
enum { MIDDLE, OVER_BAR, TO_BOTTOM }

## The gap between the columns of tabs and the slots.
const GAP := 4
## Slots across; and the side of a slot, the larger when the window fits the screen.
const COLUMNS := 8
## The height of the line of buttons at the panel's foot.
const LINE_TALL := 30
## The least width of the craft tab's column of the recipe and the queue beside the cells on
## a wide screen, in UI pixels; it takes what the page leaves of a window of two parts
## (Kit.WIDTH_DOUBLE, `_side_width`).
const CRAFT_SIDE := 300

var game
var _person_scroll: ScrollContainer
## The bag's or the character's page and that panel: one under the other on a tall screen,
## side by side on a wide one; `_pages` holds the two pages.
var _body: BoxContainer
## The slot of the figure chosen (a slot of Inventory.WEAR_SLOTS, "hand0", "hand1"), "" for none.
var _worn := ""
var _own_part: FoldPart
## For each storage within reach, in the order of chests: its grid and cells, the strip over them, the part it folds
## (FoldPart), the box of the two and the strip's buttons «put» (null for a station), «out» and «lift» (null for one that is not taken up), and a station's fire
## (StationSlots.fit_strip).
var chest_grids := []
## The headings over the storages of each type near, and the ways to them at the end of the bag's strip.
var heads: StoreHeads
var _facts: FactChips
## A finger (or the mouse) carries a stack to another cell of the bag or a chest (see _build_bag).
var slot_drag: SlotDrag
## The chosen stack: the bag it is in (the character's or a chest's) and its slot.
var taken_from = null
var _at := -1
## The chests within reach (records of Props.placed), type by type (StoreTypes), in each the nearest first; the one the
## chest buttons work on (of the stack chosen last in a chest, else the nearest), and what they were at the last look (to
## notice walking up to one or away).
var chests: Array = []
## A refresh is asked for this frame (see _refresh_later).
var _refresh_due := false
var chest_entry := {}
## The player chose chest_entry (a tap in it or on it in the world); else it is the nearest ordinary chest, or the nearest
## storage of another kind with none (`_nearest`; of those a search shows, _follow_search).
var _chest_chosen := false


func _init(g) -> void:
	game = g


## A bush dug up: its wide button plants it in front of the player instead of taking
## it in hand.
static func _plantable(id: String) -> bool:
	return Items.get_item(id).get("plant", "") != ""


## Whether `id` is a raft or a boat, launched by the wide button (see refresh).
func _launchable(id: String) -> bool:
	return game.actions != null and game.actions.vessel_of(id) > 0.0


## A thing set down on the ground (a chest, a station, a campfire): its wide button
## puts it down instead of taking it in hand.
static func _placeable(id: String) -> bool:
	return Items.get_item(id).get("prop", "none") != "none"

## Where the window stands on a phone held upright («Интерфейс» → «Окна»;
## Hud.set_low_windows): MIDDLE of the room over the hotbar; OVER_BAR at the bottom,
## LOW_GAP over the hotbar; or TO_BOTTOM, over the hotbar too. At the bottom it is no taller
## than half the screen, and the view moves the character up into the room above it when
## the window would cover them (Hud.lift_view). A landscape screen has it in the middle.
var low := MIDDLE
## Whether the hotbar stands at the very bottom of the screen (the HUD sets it). Not on a wide
## phone with a large interface: there it is over the stick, in the middle of the screen, where
## the window lies over it whatever, so the window takes the whole height.
var bar_low := true


## The room kept at the bottom of a screen `screen` of the window's own pixels for the hotbar.
func _bar_room(screen: Vector2) -> float:
	return HOTBAR / drawn if bar_low or screen.y > screen.x else 0.0


## The width inside the window's frame with slots `side` across.
static func _width(side: int) -> int:
	return IconTabs.SIDE + 2 * GAP + COLUMNS * (side + 4) - 4 + UiStyle.SCROLL_BAR


## The side panel's width on a wide screen for cells `side` large: the page and it make a
## window of two parts (Kit.WIDTH_DOUBLE), CRAFT_SIDE at least.
static func _side_width(side: int) -> int:
	return maxi(CRAFT_SIDE, Kit.WIDTH_DOUBLE - 6 - _width(side))


## Whether the window stands at the bottom of a screen `screen` (`low`: an upright one).
func _at_bottom(screen: Vector2) -> bool:
	return low != MIDDLE and screen.y > screen.x


## Whether something names slots of the bag by where they are now: a finger on one, the menu of a held
## one (CellMenu), the list of what to eat or drink (QuickNeeds), a trade's offers (Trades).
func _held() -> bool:
	var trade = game.get("trade")
	var hud = game.get("hud")
	var quick = hud.get("quick") if hud != null else null
	var menu = hud.get("cell_menu") if hud != null else null
	return slot_drag.pressed() or menu != null and menu.is_open() \
		or quick != null and quick.list != null or trade != null and trade.trading()


## How a request names bag `inv` (Protocol): null for the player's own, what names the
## chest that holds it (Placed.key_at).
func _where(inv) -> Variant:
	if inv == game.character.inventory:
		return null
	for e: Dictionary in chests:
		if e.get("items") == inv:
			return Placed.key_of(e)
	return Placed.key_of(chest_entry)


## The station the player opened (a tap on it, or on its slots), {} for none: the bag shows what goes into it.
func _station() -> Dictionary:
	return chest_entry if _chest_chosen and StationSlots.is_station(chest_entry) else {}


## The bag, the state or a chest changed: the window is shown anew at the end of the
## frame, once however many of the server's events changed it.
func _refresh_later() -> void:
	if not _refresh_due:
		_refresh_due = true
		refresh.call_deferred()


## The statistics panel (Main's PerfPanel), null where the window stands without it (tests).
func _perf():
	return game.get("perf") if game != null else null


## The item worn or held in the slot of the figure chosen, "" for an empty one.
func _worn_item() -> String:
	if _worn.begins_with("hand"):
		return game.controls.hands[int(_worn.right(1))]
	var inv = game.character.inventory
	return inv.gear.get(_worn, "")


## The room the words of what is told have under its wells, `wide` across: with them as much as the facts of a thing and
## the line of buttons, on a wide screen what the page beside gives.
func _told_tall(wide: float) -> float:
	var under := _under_name()
	if not _body.vertical:
		under = maxf(under, _person_scroll.custom_minimum_size.y - 2 * UiStyle.WELL_PAD - LINE_TALL - NotchPanel.LINES)
	return under - (_facts.lines_at(wide) * (_facts.line_height() + NotchPanel.LINES) if _facts.visible else 0.0)


## The height of what stands under the name in the panel: a line of facts and the line of buttons.
func _under_name() -> float:
	return _facts.line_height() + NotchPanel.LINES + LINE_TALL


## The thing the panel names, the one chosen: of a stack, or worn or held in the slot of the figure; "" for none.
func _named() -> String:
	if _worn != "":
		return _worn_item()
	var s = taken_from.slots[_at] if taken_from != null else null
	return s[0] if s != null else ""


## The parts of the list that show, folded or open: the bag's own, the types' and the storages'.
func _parts() -> Array:
	var out := [_own_part]
	for h: Dictionary in heads.heads.values():
		if h.box.visible:
			out.append(h.part)
	for g: Dictionary in chest_grids:
		if g.box.visible:
			out.append(g.part)
	if get("pot") != null and get("pot").box != null and get("pot").box.visible:
		out.append(get("pot").part)
	return out


## The schematic picture of storage `e` (UiStyle.icon): of its kind when UiStyle draws one by its `prop` (a cupboard, a
## barrel) or, for a bag in the bag, by its `icon` (a basket, a backpack), else a chest's (a sack's for a bag in the bag).
static func _picture_of(e: Dictionary) -> String:
	var rec: Dictionary = Items.get_item(e.item)
	# A raft's or boat's cargo (or one in the bag): a boat under sail.
	if e.has("vessel") or int(rec.get("cargo", {}).get("places", 0)) > 0:
		return "boat"
	if e.has("beast"):
		return "sack"
	if int(rec.get("quiver_slots", 0)) > 0:
		return "quiver"
	for kind: String in [rec.get("prop", "none"), rec.get("icon", "none")]:
		if UiStyle.has_icon(kind):
			return kind
	return "chest" if Items.bag_slots(e.item) <= 0 else "sack"


func _button(text: String, action: Callable) -> Button:
	return Kit.button(text, action, 0, 30)


## Shows the bag and the chest as they are now (InventoryWindow).
func refresh() -> void:
	pass
