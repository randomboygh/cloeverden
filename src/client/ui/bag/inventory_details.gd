extends "res://src/client/ui/bag/inventory_moves.gd"
## The bag window's part (InventoryWindow) with the panel at the bottom: the picked stack's name, facts and buttons, or
## what is told of a skill or a state.

const TubTrees := preload("res://src/shared/game/placed/tub_trees.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const ThingLink := preload("res://src/client/ui/bag/thing_link.gd")
const BookMarks := preload("res://src/client/ui/book/book_marks.gd")
const Dot := preload("res://src/client/ui/kit/dot.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Treasure := preload("res://src/shared/game/placed/treasure.gd")
const Books := preload("res://src/shared/game/people/books.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const Whetstone := preload("res://src/shared/game/craft/whetstone.gd")
const CraftPanel := preload("res://src/client/ui/bag/craft_panel.gd")
const PersonPanel := preload("res://src/client/ui/character/person_panel.gd")
const PersonHints := preload("res://src/client/ui/character/person_hints.gd")
const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
const HoldButton := preload("res://src/client/ui/kit/hold_button.gd")
const BuildMode := preload("res://src/client/input/building/build_mode.gd")
const FarmMode := preload("res://src/client/input/building/farm_mode.gd")
const Dishes := preload("res://src/shared/content/dishes.gd")
const StationLoads := preload("res://src/shared/game/placed/station_loads.gd")
## The width of the wide button of the panel at the bottom (as three small ones joined).
const USE_WIDTH := TabRow.WIDE
## What the wide button does: its picture and tooltip.
const USES := {
	"take": ["act_take", "[take_in_hand]"], "eat": ["act_eat", "[eat_one]"], "drink": ["act_drink", "[drink]"], "heal": ["act_heal", "[bandage_wounds]"], "rub": ["act_heal", "[rub_it_on]"],
	"refuel": ["act_refuel", "[refuel_with_tar_or_fat]"],
	"place": ["act_place", "[place_nearby]"], "plant": ["act_plant", "[plant_in_front]"],
	"wear": ["act_wear", "[put_on_the_character]"], "build": ["hammer", "[build_build_mode]"],
	"farm": ["act_plant", "[garden_farming_mode]"], "till": ["farm_till", "[garden_farming_mode]"],
	"water": ["farm_water", "[garden_farming_mode]"], "reap": ["farm_reap", "[garden_farming_mode]"], "set": ["act_place", "[build_build_mode]"],
	"launch": ["act_launch", "[launch_on_the_water]"], "off": ["act_off", "[take_off]"], "free": ["act_free", "[free_the_hand]"],
	"open": ["act_open", "[open_it]"], "read": ["act_read", "[read_it]"],
	"write_book": ["pencil", "[write_in_the_book]"], "write_note": ["pencil", "[write_the_note]"],
	"hang_note": ["act_hang", "[hang_the_note]"],
	"album": ["cards", "[album_put]"], "sharpen": ["act_sharpen", "[sharpen_the_most_worn_tool]"],
	"bury": ["act_bury", "[bury_the_treasure]"], "write_hint": ["pencil", "[write_the_hint]"],
	"cast": ["act_cast", "[throw_into_the_sea]"], "out": ["from_chest", "[take_from_the_chest]"],
	"fly": ["act_fly", "[let_the_lantern_go]"],
	"pot": ["to_chest", "[into_the_pot]"], "cook": ["campfire", "[cook_it]"], "unpot": ["from_chest", "[out_of_the_pot]"],
	"back": ["undo", "[take_back_unfinished]"], "lay": ["to_chest", "[lay_into_the_station]"], "ready": ["from_chest", "[take_out_ready]"],
	"feed": ["feed", "[add_fuel]"], "light": ["light", "[light_the_fire]"],
}

## The tab «Персонаж», in a list that scrolls only where the window is short of room for
## it with the least of the skills (a very short screen, a large interface), and the drag that scrolls it.
var person: PersonPanel
## The lists the body's slots there open when held (WearList); the hands' is the HUD's (HandTools).
var wear: WearList
## The list of outfits the hanger over the figure opens (OutfitList), and the one told of in the panel at the bottom.
var outfits: OutfitList
var _outfit: OutfitPanel
var _person_drag: DragScroll
## The panel at the bottom (the chosen stack or slot of the figure), under the bag and
## the character; right of them on a wide screen (see fit), as the craft tab's recipe.
var _bottom: NotchPanel
## The panel's width inside the window: the bag's on a tall screen, the side panel's beside it.
var _details_width := 0
## On a wide screen it stands as tall as the page beside it: this room keeps its buttons
## at its foot.
var _details_gap: Control
## The bag's slot the last thing worn by a tap on the figure's chosen slot came from,
## where what was worn before came off: the next tap wears the next thing past it.
var _wear_from := -1
var craft: CraftPanel
var _info: Label
## What the switches are at, in words, in place of a thing's facts while nothing is chosen.
var _state_words: Label
var _repair: Button
## What the button that mends does now: true sharpens with a whetstone of the bag, false repairs at a station (_show_mend);
## and when that was last looked at, -1 while the button is hidden.
var _whets := false
var _mend_look := -1
## Sets a light (a torch, a candle) down in front; the wide button takes it in hand.
var _set_down: Button
## The panel's line of buttons (_build_actions), and the main one with repair and «поставить» joined to it.
var _use_side: HBoxContainer
## The line of buttons at the panel's foot; a skill or a state told of has none, its words stand there.
var _actions: HBoxContainer
## The other things that can be made of what lies in the station's slot chosen (StationSlots.show_others).
var _others: HBoxContainer
## Whether the main button lays the chosen thing of the bag into the station opened (_station).
var _lays_in := false
## Whether it puts a handful of the chosen thing into the pot (StationPot).
var _pots := false
var _destroy: Button
## The names of the icons on the main button and on «поставить» now, for the menu of the chosen stack.
var _use_icon := "act_take"
var _set_icon := "act_place"
## Throws the chosen stack away; held, one of it or half.
var _drop: HoldButton
## The chosen stack's picture by its name (_info): both are a button that opens its card in «Книга знаний», with «?» till
## that was opened once (_marks).
var _link: ThingLink
## At the right of the name: the level of the skill told of and the way to the next, the time a state has left.
var _aside: Label
var _icon: TextureRect
var _marks: BookMarks


## The panel under every tab: the chosen stack, its facts and what can be done with it.
func _build_details() -> void:
	# The switches say how the bag works, not the chosen thing: they stand on the window itself, the panel goes round them
	# (the owner's ask, 2026-12-22).
	switches = BagSwitches.new(game, get_parent() as Control)
	switches.turned.connect(_turned)
	_bottom = NotchPanel.new(switches)
	_body.add_child(_bottom)
	var info := _bottom.rows
	_build_name_row(_bottom.head)
	_facts = FactChips.new()
	_facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(_facts)
	_state_words = UiStyle.label("", UiStyle.MUTED)
	_state_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_state_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_state_words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(_state_words)
	_outfit = OutfitPanel.new(game)
	_outfit.forgotten.connect(func() -> void:
		let_go()
		refresh())
	_outfit.visible = false
	info.add_child(_outfit)
	_details_gap = Control.new()
	_details_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_details_gap.visible = false
	info.add_child(_details_gap)
	_build_actions(info)


## The chosen stack's picture and name, a button that opens its card in «Книга знаний».
func _build_name_row(name_row: HBoxContainer) -> void:
	_marks = BookMarks.new(game)
	_link = ThingLink.new("[knowledge_book]", _ask_book)
	_icon = _link.picture
	_info = _link.words
	name_row.add_child(_link)
	_aside = UiStyle.label("", UiStyle.MUTED)
	_aside.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_aside.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aside.visible = false
	name_row.add_child(_aside)


## The line of buttons at the panel's foot, each for one thing (the owner's layout, 2026-12-22): on the left destroy
## the chosen stack (the second tap), throw it away, put into the storages near what the switch says, take all out of
## them; on the right (Kit's rule, the owner's pick 2026-12-20) the main one, wide and amber with the picture of what
## it does (take in hand, eat, set down, plant...), «починить» for a worn tool and «поставить» for a light joined to it.
func _build_actions(info: VBoxContainer) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 4)
	line.custom_minimum_size.y = LINE_TALL
	info.add_child(line)
	_actions = line
	_asks.paint = func(b: Button, on: bool) -> void: TabRow.light(b, on, on)
	_destroy = TabRow.icon_button(UiStyle.icon("trash"), "[destroy]", func() -> void:
		if _asks.ask(_destroy):
			destroy_chosen()
		else:
			refresh())
	_drop = HoldButton.new(UiStyle.icon("drop_all"), "[drop_all]")
	_drop.layer = get_parent() as Control
	_drop.rows = _drop_rows
	_drop.tapped.connect(_throw.bind(1 << 20))
	_drop.chosen.connect(func(i: int) -> void: _throw(_drop_counts()[i]))
	_put_in = TabRow.icon_button(null, "", func() -> void: put_in(chest_entry if switches.state("put") != BagSwitches.PUT_SPREAD else {}))
	_all_out = TabRow.icon_button(UiStyle.icon("from_chest_all"), "[take_everything_from_near]", take_all_out)
	for b: Button in [_destroy, _drop, _put_in, _all_out]:
		b.custom_minimum_size = Vector2(30, 30)
		line.add_child(b)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(gap)
	_use_side = HBoxContainer.new()
	_use_side.add_theme_constant_override("separation", -2)
	line.add_child(_use_side)
	# Mend a worn tool: at a station that mends, with what it is mended with, or with a whetstone of the bag (_show_mend).
	_repair = TabRow.icon_button(UiStyle.icon("act_repair"), "[repair_at_a_repair_station]", func() -> void:
		if _whets:
			NewsMarks.see("mend/whetstone")
		game.net.request(Protocol.SHARPEN if _whets else Protocol.REPAIR, [_at]))
	_repair.custom_minimum_size = Vector2(30, 30)
	_use_side.add_child(_repair)
	# A light (a torch, a candle) is taken into the hand by the wide part, and set down in the
	# build mode (its «Свет» tab, carried as a thing is) by the narrow part joined to it (the
	# user's ask, 2026-12-20).
	_set_down = _button("", func() -> void:
		var id: String = taken_from.slots[_at][0]
		# A written note, a collectible card is hung on the wall (or the trunk) in front, as a picture is set down
		# (backlog 2о item 4).
		if Notes.is_note(id) or CardThings.is_card(id):
			if game.props.put_from_bag(id, _at):
				close()
			return
		close()
		game.build.enter(id))
	_set_down.icon = UiStyle.centred(UiStyle.icon(USES.set[0]))
	_set_down.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_down.tooltip_text = USES.set[1]
	_use_side.add_child(_set_down)
	_build_use()
	# What else can be made of what lies in a station's slot, joined, beside the main button.
	_others = HBoxContainer.new()
	_others.add_theme_constant_override("separation", -2)
	_others.visible = false
	line.add_child(_others)
	line.move_child(_others, _use_side.get_index())


## The wide amber button: take in hand, wear, eat, plant, build, set down...
func _build_use() -> void:
	_use = _button("", func() -> void:
		if _worn != "":
			_use_worn()
			return
		var id: String = taken_from.slots[_at][0]
		if taken_from == pot.bag and _at == StationPot.RESULT:
			pot.cook()
		elif _pots:
			_put_in_pot()
		elif _takes_out:
			_take_out()
		elif _lays_in:
			if _use_icon == USES.lay[0]:
				NewsMarks.see("station/lay")
			_put_chosen(_station())
		elif CardThings.is_card(id):
			game.net.request(Protocol.ALBUM_PUT, [_at])
		elif Books.any_book(id):
			game.hud.open_written(_at)
		elif Notes.any_note(id):
			game.hud.open_own_note(_at)
		elif Items.wear_on(id) != "":
			# Worn, it leaves the bag for its slot of the figure, which is chosen then: the
			# button turns to «Снять».
			game.net.request(Protocol.WEAR, [_at])
			let_go()
			_worn = Items.wear_on(id)
			_wear_from = -1
			refresh()
		elif Items.food(id) > 0.0 or Items.drink(id) > 0.0 or Items.heal(id) > 0.0 or Items.get_item(id).get("masks", 0.0) > 0.0:
			game.net.request(Protocol.EAT, [_at])
		elif Items.refills_to(id) != "":
			game.net.request(Protocol.REFUEL, [_at])
		elif SeaPost.casts(id):
			_cast(_at)
		elif SkyLanterns.is_lantern(id):
			_let_go_lantern(_at)
		elif Whetstone.is_stone(id):
			var worst := Whetstone.worst(game.character.inventory, id)
			if worst >= 0:
				game.net.request(Protocol.SHARPEN, [worst])
		elif Treasure.opens(id):
			game.net.request(Protocol.OPEN, [_at])
		elif _buries(_at):
			_bury(_at)
		elif OwnTreasure.is_map(id):
			game.hud.open_treasure_map(taken_from, _at)
		elif Treasure.reads(id):
			game.hud.open_note(taken_from.slots[_at].duplicate())
		elif FarmMode.farms_with(id):
			close()
			game.farm.enter(id)
		elif _launchable(id):
			game.net.request(Protocol.VESSEL_LAUNCH, [id])
			close()
		elif _plantable(id):
			game.net.request(Protocol.PLANT, [id])
		elif BuildMode.builds_with(id):
			close()
			game.build.enter(id)
		elif _placeable(id):
			if game.props.put_from_bag(id, _at):
				close()
		else:
			game.controls.hold(id))
	_use.custom_minimum_size.x = USE_WIDTH
	_use.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.accent(_use)
	for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
		_use.add_theme_color_override(c, UiStyle.DARK_INK)
	_use.add_theme_color_override("icon_disabled_color", Color(UiStyle.DARK_INK, 0.5))
	_use_side.add_child(_use)


## Switch `what` of the panel was turned (BagSwitches): the bag is put in the order it says at once, with nothing chosen,
## so the panel tells that order in words. The lock waits for the next change of the bag: taps past its other states must
## not shuffle the hotbar.
func _turned(what: String) -> void:
	if what == "sort" or what == "manual" and switches.sorts():
		let_go()
	if what in ["sort", "manual", "mark"]:
		_order_due = true
		_stores.forget()
	refresh()


## A tap on a skill or a state of the character (PersonPanel.asked): the panel tells about it, its name there opening its
## page in «Книга знаний», and the next tap lets it go.
func _tell_of(what: String) -> void:
	if not _person_drag.take_tap():
		return
	if wear.is_open():
		wear.close()
	var again := _told == what
	let_go()
	if not again:
		_told = what
	refresh()


## The switches and the line of buttons as what is chosen and what is near let them work; nothing of them moves. The
## character's tab has no storages beside it, so none of what is about them.
func _show_line(inv) -> void:
	_outfit.visible = _told.begins_with(PersonPanel.OUTFIT)
	var s = taken_from.slots[_at] if taken_from != null else null
	var bag := _bag_page.visible
	_actions.visible = _told == ""
	if _told != "":
		return
	_aside.visible = false
	switches.visible = bag
	switches.show_now(s[0] if s != null else "")
	_facts.visible = s != null or not bag
	_state_words.visible = not _facts.visible
	_state_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _state_words.visible:
		_state_words.text = ("[not_near_see_book]" if _in_book else "") if _nowhere \
			else "[the_pot_takes_what_is_bright]" if pot.open() and pot.ids().is_empty() \
			else StationSlots.hint(_station()) if not _station().is_empty() \
			else "\n".join(switches.words().map(func(w: String) -> String: return Lang.t(w)))
	_destroy.disabled = s == null or taken_from == pot.bag or taken_from.works.has(_at)
	_destroy.tooltip_text = "[press_again_to_destroy_it]" if _asks.armed == _destroy else "[destroy]"
	_drop.disabled = s == null or taken_from != inv
	_put_in.visible = bag
	_all_out.visible = bag
	if bag:
		_show_put(_put_in, chest_entry if switches.state("put") != BagSwitches.PUT_SPREAD else {}, _any_to_put(inv))
		_all_out.disabled = _to_empty().is_empty()
		_all_out.tooltip_text = "[press_again_to_take_all]" if _asks.armed == _all_out else "[take_everything_from_near]"


## The panel at the bottom: the chosen stack, its weight and what it is, and the
## buttons for what can be done with it.
func _show_info(inv) -> void:
	_takes_out = false
	_lays_in = false
	_pots = false
	_others.visible = false
	if _told != "":
		_show_told()
		return
	if _worn != "":
		_show_worn(inv)
		return
	var s = taken_from.slots[_at] if taken_from != null else null
	if s != null and taken_from.works.has(_at) and _show_work():
		return
	if s != null and taken_from == pot.bag and _at == StationPot.RESULT:
		_show_bowls(s)
		return
	var mine: bool = s != null and taken_from == inv
	if s == null:
		_info.text = "[nothing_found]" if _nowhere else "[pick_thing_skill_state]" if _person_scroll.visible else "[pick_an_item]" if not inv.is_empty() else "[empty_pick_up_branches_and]"
		_facts.show_groups([])
	else:
		var id: String = s[0]
		# The count only for more than one.
		# Where it lies the window shows by itself: no «в сундуке» after the name.
		var dye := Inventory.dye_of(s)
		# A fine thing of a collection, a trophy fish among them: its size and who got it, on a line of their own (_fit_name).
		var trophy := Specimens.line(id, Inventory.text_of(s), ", ")
		if trophy != "":
			trophy = "\n" + trophy
		# A live animal of a species with breeds: its breed (a hen caught or taken up).
		var breed := Inventory.breed_of(s)
		_info.text = "%s%s%s" % [Lang.t(Items.title(id)), " ×%d" % s[1] if s[1] > 1 else "",
			Lang.t("[with_things]") if taken_from.contents(_at) != null else Lang.f("[dyed_with_s]", [Lang.t(Items.title(dye))]) if dye != "" \
				else Lang.f("[with_tree_s]", [Lang.t(Items.title(TubTrees.fruit_on({"text": Inventory.text_of(s)})))]) if Items.get_item(id).get("tub", {}).get("here", false) and Inventory.text_of(s) != "" \
				else trophy if trophy != "" else Lang.f("[of_breed_s]", [Lang.t(AiRules.breed_title(breed))]) if breed != "" \
				else Lang.f("[fell_on_day]", [int(Placed.plate_day(id, Inventory.text_of(s)))]) if Placed.plate_day(id, Inventory.text_of(s)) >= 0.0 \
				else Lang.t("[with_writing]") if Marks.own(Inventory.text_of(s)) != "" and not Treasure.reads(id) and not Books.is_book(id) and not Notes.is_note(id) \
					and Fishing.float_of(s) == 0 and not Dishes.is_dish(id) else ""]
		if Books.title_of(s) != "":
			# A written book by its title (Books).
			_info.text = Lang.f("[book_named]", [Lang.t(Items.title(id)), Books.title_of(s)])
		elif Notes.is_note(id) and Notes.read(Inventory.text_of(s)).author != "":
			# A note by who signed it (Notes).
			_info.text = Lang.f("[note_named]", [Lang.t(Items.title(id)), Notes.shown(Inventory.text_of(s)).author])
		elif OwnTreasure.is_map(id) and OwnTreasure.read(Inventory.text_of(s)).author != "":
			_info.text = Lang.f("[note_named]", [Lang.t(Items.title(id)), OwnTreasure.read(Inventory.text_of(s)).author])
		elif CardThings.is_card(id) and CardThings.title(Inventory.text_of(s)) != "":
			# A collectible card by its name and its grade.
			_info.text = Lang.t(CardThings.title(Inventory.text_of(s)))
		var shoots: String = Items.get_item(id).get("ammo", "")
		var station := _station() if not pot.open() else {}
		_facts.show_groups((StationSlots.becomes_groups(game, station, s) if not station.is_empty() and taken_from != station.items else [])
			+ FactChips.item_groups(Dishes.id_of(id, Inventory.text_of(s)), s[1], taken_from.worn(_at), Inventory.stack_weight(s),
			game.character.burn_left(id) if mine else 1.0, taken_from.freshness(_at), inv.count(shoots) if shoots != "" else -1,
			taken_from.quality_at(_at), Inventory.maker_of(s), Inventory.ground_of(s)))
	_info.add_theme_color_override("font_color", UiStyle.INK if s != null else UiStyle.MUTED)
	_icon.texture = ItemIcons.of_stack(s)
	_show_mend(inv if mine else null)
	var card: bool = s != null and CardThings.is_card(s[0])
	_set_down.visible = mine and (Placed.is_light_item(s[0]) and not Placed.hangs_only(s[0]) or Notes.is_note(s[0]) or card)
	var down := "hang_note" if card or s != null and Notes.is_note(s[0]) else "set"
	_set_icon = USES[down][0]
	_set_down.icon = UiStyle.centred(UiStyle.icon(_set_icon))
	_set_down.tooltip_text = USES[down][1]
	var drinks: bool = s != null and Items.is_drink(s[0])
	var heals: bool = s != null and not drinks and Items.heal(s[0]) > 0.0 and Items.food(s[0]) <= 0.0
	var rubs: bool = s != null and Items.get_item(s[0]).get("masks", 0.0) > 0.0
	var food: bool = s != null and (Items.food(s[0]) > 0.0 or Items.drink(s[0]) > 0.0) or heals or rubs
	var build: bool = s != null and BuildMode.builds_with(s[0])
	var put: bool = s != null and _placeable(s[0]) and not build
	var farm: bool = s != null and not food and FarmMode.farms_with(s[0])
	var plant: bool = s != null and not food and _plantable(s[0]) and not farm
	var wear: bool = s != null and Items.wear_on(s[0]) != ""
	var vessel: bool = s != null and _launchable(s[0])
	var refuel: bool = s != null and Items.refills_to(s[0]) != ""
	if card:
		_show_use("album")
		_use.disabled = not mine or CardThings.read(Inventory.text_of(s)).is_empty()
	elif s != null and Books.any_book(s[0]):
		# A book is written in its window (BookWindow) by whoever holds it (Books.may_write).
		_show_use("write_book")
		_use.disabled = not mine
	elif s != null and Notes.any_note(s[0]):
		# A blank note, or one the player wrote, is written in its window (OwnNoteWindow); anyone else's read there.
		_show_use("write_note" if Notes.is_blank(s[0]) or Notes.read(Inventory.text_of(s)).by == game.link.my_id(0) else "read")
		_use.disabled = not mine
	elif refuel:
		_show_use("refuel")
		_use.disabled = not mine or Items.lamp_oil_in(inv, s[0]) == ""
	elif s != null and SeaPost.casts(s[0]):
		# A bottle of one's own goes into the sea, only by it (SeaPost): looked for as a raft's water is.
		_show_use("cast")
	elif s != null and SkyLanterns.is_lantern(s[0]):
		# A sky lantern is let go under the open sky (SkyLanterns); why it may not go is said at the tap.
		_show_use("fly")
		_use.disabled = not mine
	elif s != null and Whetstone.is_stone(s[0]):
		# A whetstone sharpens the tool of the bag nearest to breaking (Whetstone.worst).
		_show_use("sharpen")
		_use.disabled = not mine or Whetstone.worst(inv, s[0]) < 0
	elif s != null and mine and _buries(_at):
		# A little chest with things in it goes into the ground under the player (OwnTreasure); an empty one is set down.
		_show_use("bury")
		_use.disabled = false
	elif s != null and OwnTreasure.is_map(s[0]):
		_show_use("write_hint" if mine and OwnTreasure.read(Inventory.text_of(s)).by == game.link.my_id(0) else "read")
		_use.disabled = false
	elif s != null and (Treasure.opens(s[0]) or Treasure.reads(s[0])):
		# A bottle is opened, a note or a piece of a map read (Treasure).
		_show_use("open" if Treasure.opens(s[0]) else "read")
		_use.disabled = not mine and Treasure.opens(s[0])
	else:
		_show_use("wear" if wear else ("launch" if vessel else ("heal" if heals else "rub" if rubs else (("drink" if drinks else "eat") if food else (_build_use_of(s[0]) if build else (_farm_use(s[0]) if farm else ("place" if put else ("plant" if plant else "take"))))))))
		_use.disabled = not mine or not wear and not food and not put and not plant and not build and not farm and not vessel \
			and game.controls.held() == s[0]
	_launch_look = -1
	if (vessel or s != null and SeaPost.casts(s[0])) and mine:
		_launch_item = s[0]
		_check_launch()
	elif s != null and SeaPost.casts(s[0]):
		_use.disabled = true
	if s == null:
		return
	if taken_from == pot.bag:
		_takes_out = true
		_show_use("unpot")
		_use.disabled = false
		return
	# With the pot open a product goes into it; into the fire's own slots it is dragged, or goes by «в хранилище».
	_pots = pot.open() and Dishes.is_product(s[0])
	if _pots:
		_show_use("pot")
		_use.disabled = not pot.can_take(s[0])
		return
	# With a station opened what it makes something of goes into it.
	var into := _station()
	_lays_in = not into.is_empty() and taken_from != into.items and taken_from.contents(_at) == null \
		and StationLoads.fits(game.workshop, into, s[0])
	if _lays_in:
		# What only its fire burns feeds or lights it.
		var on_fire := StationLoads.is_fuel(game.workshop, into, s[0], StationLoads.picks(game.workshop, into, s[0]))
		_show_use("lay" if not on_fire else "feed" if into.lit else "light")
		_use.disabled = on_fire and StationSlots.fire_full(into)
		if _use.disabled:
			_use.tooltip_text = Lang.t("[add_fuel]") + Lang.t("[full]")
		return
	# An arrow shot in place of the plain one is taken in hand out of the quiver as out of the bag.
	if taken_from == inv.quiver and Items.get_item(s[0]).get("stands_for", "") != "":
		_show_use("take")
		_use.disabled = game.controls.held() == s[0]
		return
	# A thing in a chest that only the bag's own could be used for: the main button takes it out.
	_takes_out = not mine and _use.disabled
	if _takes_out:
		# What a station has done comes out of it ready.
		_show_use("ready" if chests.any(func(c: Dictionary) -> bool: return is_same(c.items, taken_from) and StationSlots.is_station(c)) else "out")
		_use.disabled = false


## What of USES the main button does with `id`, a thing of the build mode: blocks are built with, anything else is set down.
static func _build_use_of(id: String) -> String:
	return "build" if BuildMode.tab_of(id) == "blocks" else "set"


## What of USES the main button does with `id`, a thing of the farming mode: the work a tool does there, what is sown planted.
static func _farm_use(id: String) -> String:
	var work := FarmMode.work_of(id)
	return work if work != "" else "farm"


## The panel at the bottom with what lies unfinished in a station chosen: what it becomes and in how many hours, the
## other things to make of it, and the main button takes it back. Whether the station is one of those shown.
func _show_work() -> bool:
	var k := chests.find_custom(func(c: Dictionary) -> bool: return is_same(c.items, taken_from))
	if k < 0:
		return false
	var e: Dictionary = chests[k]
	_info.text = StationSlots.title(e, _at)
	_info.add_theme_color_override("font_color", UiStyle.INK)
	_facts.show_groups(StationSlots.work_groups(game, e, _at))
	var dish := StationPot.dish_in(taken_from, _at)
	_icon.texture = ItemIcons.of_stack(taken_from.slots[_at]) if dish == "" else ItemIcons.of_item(dish)
	_repair.visible = false
	_set_down.visible = false
	StationSlots.show_others(game, _others, e, _at)
	_launch_look = -1
	_takes_out = true
	_show_use("back")
	_use.disabled = not taken_from.works[_at].has("recipe")
	return true


## The panel at the bottom with what comes of the pot chosen: the dish, what it takes, what a bowl gives, and the main button
## puts the pot on the fire.
func _show_bowls(s: Array) -> void:
	_info.text = "%s ×%d" % [Lang.t(Items.title(s[0])), s[1]]
	_info.add_theme_color_override("font_color", UiStyle.INK)
	_facts.show_groups(pot.groups())
	_icon.texture = ItemIcons.of_stack(s)
	_repair.visible = false
	_set_down.visible = false
	_launch_look = -1
	_show_use("cook")
	var why := pot.why_not()
	_use.disabled = why != ""
	if why != "":
		_use.tooltip_text = Lang.t(why)


## The panel at the bottom with a slot of the figure chosen: what is worn or held
## there, «Снять» (or «Убрать» for a hand).
func _show_worn(inv) -> void:
	var hand := _worn.begins_with("hand")
	var id := _worn_item()
	var title: String = PersonPanel.TITLES[_worn]
	if id != "":
		# What it adds (slots, warmth) is in the facts under the name.
		_info.text = "%s: %s" % [Lang.t(title), Lang.t(Items.title(id))]
		var h := int(_worn.right(1))
		# A light in the second hand is the second one lit when the first holds one too.
		var k := 1 if hand and h == 1 and game.controls.hands[0] == id and inv.count(id) > 1 else 0
		var q: int = inv.tool_quality(id) if hand else inv.gear_quality().get(_worn, Inventory.NORMAL)
		var by: String = inv.tool_maker(id) if hand else inv.gear_by.get(_worn, "")
		# A tool in the hand as worn as the one of the bag that wears next.
		var at: int = inv.next_of(id) if hand else -1
		_facts.show_groups(FactChips.item_groups(id, 1, inv.worn(at) if at >= 0 else 0, Items.weight(id),
			game.character.burn_left(id, k) if hand else 1.0, -1.0, -1, q, by, Inventory.ground_of(inv.slots[at]) if at >= 0 else 0))
	elif _worn == "back":
		_info.text = Lang.f("[bag_slots_always_with_you]", [inv.base])
		_facts.show_groups([])
	else:
		_info.text = Lang.f("[empty]", [title])
		_facts.show_groups([])
	_info.add_theme_color_override("font_color", UiStyle.INK if id != "" else UiStyle.MUTED)
	_icon.texture = ItemIcons.of_item(id) if id != "" else null
	_show_mend(null)
	_set_down.visible = false
	_show_use("free" if hand else "off")
	_use.disabled = id == ""


## The panel at the bottom telling about the skill or the state chosen (PersonHints), in the room the facts and the
## buttons take for a thing.
func _show_told() -> void:
	_hint = person.hint()
	_info.text = _hint.name
	_info.add_theme_color_override("font_color", UiStyle.INK)
	_icon.texture = _hint.picture
	_aside.text = "\n".join(_hint.side)
	_aside.visible = _aside.text != ""
	_facts.visible = not _hint.groups.is_empty()
	_facts.show_groups(_hint.groups)
	if _hint.has("found"):
		_outfit.custom_minimum_size.y = _under_name()
		_outfit.show_outfit(person.outfit(), _hint.found)
	_fit_told()


## As many words of what is told of as the panel has room for now: a screen turned since has room for others.
func _fit_told() -> void:
	var wide := float(_details_width - 2 * UiStyle.WELL_PAD)
	var line := UiStyle.text_tall(["1\n1"], wide) - UiStyle.text_tall(["1"], wide)
	_state_words.text = PersonHints.words(_hint, wide, floori((_told_tall(wide) + 3.0) / line))
	_state_words.visible = _state_words.text != ""
	_state_words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	# At once, or the window is measured by the lines they took in the width before.
	_state_words.size.x = wide


## The state told of changed (its time runs) or is over.
func _told_ran() -> void:
	if not visible or _told == "" or not _person_scroll.visible:
		return
	if not person.lasts():
		let_go()
		refresh()
	else:
		_show_told()
		_fit_name()


## The button that mends the tool chosen in bag `inv` (null: none of it is chosen), one for both ways, its picture
## saying which: the wrench where a station can repair it now and where no whetstone would do, else the whetstone of the
## bag (Whetstone), lit while that is new. One and not two: beside a chest with things in it the row has no room for
## another on a phone.
func _show_mend(inv) -> void:
	var s = inv.slots[_at] if inv != null else null
	_repair.visible = s != null and (inv.worn(_at) > 0 or Inventory.ground_of(s) > 0)
	_mend_look = Time.get_ticks_msec() if _repair.visible else -1
	if not _repair.visible:
		return
	_whets = inv.worn(_at) > 0 and Whetstone.stone_for(inv, s[0]) != "" and game.workshop.why_not_repair(_at) != ""
	_repair.icon = UiStyle.centred(UiStyle.icon("act_sharpen" if _whets else "act_repair"))
	_repair.tooltip_text = "[sharpen_with_a_whetstone]" if _whets else "[repair_at_a_repair_station]"
	Dot.light(_repair, NewsMarks.kind("mend/whetstone") if _whets else "")


## The wide button doing `what` (see USES): its picture and tooltip; laying into a station it is lit while that is new.
func _show_use(what: String) -> void:
	_use_icon = USES[what][0]
	_use.icon = UiStyle.centred(UiStyle.icon(_use_icon))
	_use.tooltip_text = USES[what][1]
	Dot.light(_use, NewsMarks.kind("station/lay") if what == "lay" else "")


## The panel keeps room for `n` lines of facts whatever is chosen, and as much for the switches' words, so choosing a
## thing moves nothing (few things have a third line).
func _keep_lines(n: int) -> void:
	_facts.keep_lines(n)
	_state_words.custom_minimum_size.y = _facts.custom_minimum_size.y
	if _told == "":
		return
	# What is told of takes the room of the facts and the buttons of a thing, with its words or without.
	var left := _told_tall(_details_width - 2 * UiStyle.WELL_PAD) if _body.vertical else 0.0
	_state_words.custom_minimum_size.y = maxf(left, 0.0)
	if _facts.visible and not _state_words.visible:
		_facts.custom_minimum_size.y = _under_name()


## The name wraps in what its picture and the cut for the switches leave of the panel, the switches' words in the whole
## of it. A collectible card has no page in «Книга знаний»: it opens itself.
func _fit_name() -> void:
	var room := _details_width - 2 * UiStyle.WELL_PAD
	_state_words.custom_minimum_size.x = room
	if _told != "":
		if _aside.visible:
			room -= ceili(_aside.get_combined_minimum_size().x) + NotchPanel.PARTS
		var page: Array = _hint.page
		_link.fit(room, not page.is_empty(), not page.is_empty() and not _marks.visited(BookMarks.page(page[0], page[1])))
		return
	var id := _named()
	var says: Array[String] = [_info.text]
	var s = taken_from.slots[_at] if _worn == "" and taken_from != null else null
	if s != null and not taken_from.works.has(_at) and Specimens.size_in(id, Inventory.text_of(s)) > 0:
		says = names_of_find(id, Inventory.text_of(s))
	_link.fit_first(says, room - int(_bottom.cut().x), id != "" or _in_book, id == "" or not CardThings.is_card(id) and not _marks.visited(id))


## The names of thing `id` of text `text`, a fine one of a collection (Specimens; a trophy fish too), from the fullest to the
## shortest: with its size and who got it on a line of their own, with no word of who, the name alone.
static func names_of_find(id: String, text: String) -> Array[String]:
	var title := Lang.t(Items.title(id))
	return [title + "\n" + Specimens.line(id, text, ", "), title + "\n" + Specimens.told(id, Specimens.size_in(id, text)), title]


## «Книга знаний» over the window is closed (Hud._book_closed): what was opened in it loses its «?».
func book_closed() -> void:
	if visible:
		_fit_name()
		craft.fit_title()
