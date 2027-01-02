extends "res://src/client/ui/kit/window.gd"
## «Витрина интерфейса»: every kind of element the game's windows are made of, on tabs,
## each working when tapped (the user's ask 2026-11-11), so a change to a shared piece
## (the UI kit in src/client/ui/kit/, UiStyle, TabRow, HotbarSlot, FactChips, IconTabs,
## ScrollColumn, the dots) is seen at once in all its looks, on a phone too. It is made of the kit
## itself: a KitWindow, Kit's buttons and fields, TwoTap, ChoiceRows, SlotStrip, FadingList, HoldList, HoldButton,
## StateButton, FoldStrip, FoldPart, HeadStrip, NotchPanel. Opened from «Тестирование» →
## «Отладка» (SettingsMenu), over a shade of the screen; the cross or Escape closes it.
## The line under the tabs' page tells what the last tap did. Nothing here changes the
## game: the rows' values, the weight and the slots' choice live in the window only.
## `game` is the Main node.

const Keys := preload("res://src/client/input/keys.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")
const SlotStrip := preload("res://src/client/ui/kit/slot_strip.gd")
const FadingList := preload("res://src/client/ui/kit/fading_list.gd")
const HoldList := preload("res://src/client/ui/kit/hold_list.gd")
const HoldButton := preload("res://src/client/ui/kit/hold_button.gd")
const StateButton := preload("res://src/client/ui/kit/state_button.gd")
const FoldStrip := preload("res://src/client/ui/kit/fold_strip.gd")
const FoldPart := preload("res://src/client/ui/kit/fold_part.gd")
const HeadStrip := preload("res://src/client/ui/kit/head_strip.gd")
const NotchPanel := preload("res://src/client/ui/kit/notch_panel.gd")
const PullSearch := preload("res://src/client/ui/kit/pull_search.gd")
const AskCard := preload("res://src/client/ui/kit/ask_card.gd")
const Dot := preload("res://src/client/ui/kit/dot.gd")
const ListSight := preload("res://src/client/ui/kit/list_sight.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const FactChips := preload("res://src/client/ui/bag/fact_chips.gd")
const IconTabs := preload("res://src/client/ui/kit/icon_tabs.gd")
const PersonEffects := preload("res://src/client/ui/character/person_effects.gd")
const ServerWords := preload("res://src/client/ui/server/server_words.gd")
const BodyState := preload("res://src/client/ui/character/body_state.gd")
const PersonPanel := preload("res://src/client/ui/character/person_panel.gd")
const CraftPanel := preload("res://src/client/ui/bag/craft_panel.gd")
const PickList := preload("res://src/client/ui/kit/pick_list.gd")
const PickRow := preload("res://src/client/ui/kit/pick_row.gd")
const Ago := preload("res://src/client/common/ago.gd")
const ScrollColumn := preload("res://src/client/ui/kit/scroll_column.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const CardThings := preload("res://src/shared/game/player/card_things.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const Sound := preload("res://src/client/audio/sound.gd")

## The tabs: key, name and picture (UiStyle.ICONS). More than three, so they are icon tabs
## as every such row: the one shown with its picture and name, the others their picture.
const SECTIONS := [["buttons", "[buttons]", "go"], ["tabs", "[tabs]", "menu"], ["rows", "[rows]", "sliders"],
	["slots", "[slots]", "cells"], ["dots", "[dots]", "dots"], ["fields", "[fields]", "keyboard"], ["lists", "[lists]", "log"],
	["windows", "[windows]", "device"], ["look", "[look]", "star"], ["vibration", "[vibration]", "vibration"]]
## The sample tabs of the «Вкладки» page: key, name, picture.
const SAMPLE_TABS := [["person", "[character]", "person"], ["bag", "[bag]", "backpack"], ["craft", "[craft]", "hammer"],
	["land", "[land]", "land"], ["team", "[team_n3]", "team"]]
## The height of the window's buttons and tabs (as the settings').
const BUTTON_H := Kit.BUTTON_H
## The settings' rows: a name, arrows and the value between (SettingsMenu).
const NAME_WIDTH := 150
const VALUE_WIDTH := 112
const ARROW := 32
const ROW_WIDTH := NAME_WIDTH + VALUE_WIDTH + 2 * ARROW + 3 * 2
## How long a two-tap button waits for its second tap, and a green one stays green.
const CONFIRM_WAIT := 4.0
const GREEN_TIME := 1.5
## The bag's limit the weight meter shows, in kg.
const LIMIT := 40
## What a part of the interface is lit for (NewsMarks.KINDS), by name.
const NEWS := {"new": "[new_n2]", "better": "[improved]", "changed": "[changed]", "fix": "[fixed]", "fast": "[optimized]"}

## The «Вибрация» tab: each pattern of Vibration.PATTERNS by its name, under the step of the
## setting «Вибрация» it needs (a new pattern gets a name here; ui_test checks it).
const VIBRATIONS := {
	"bite": "[vib_bite]", "tree": "[vib_tree]", "thunder": "[vib_thunder]", "level": "[vib_level]",
	"made": "[vib_made]", "warn": "[vib_warn]", "death": "[vib_death]", "heart": "[vib_heart]",
	"thud": "[vib_thud]", "lift": "[vib_lift]", "pickup": "[vib_pickup]", "full": "[vib_full]",
	"land": "[vib_land]", "click": "[vib_click]", "broke": "[vib_broke]", "fire": "[vib_fire]",
	"splash": "[vib_splash]", "shot": "[vib_shot]", "call": "[vib_call]", "wake": "[vib_wake]",
	"season": "[vib_season]", "strike": "[vib_strike]", "catch": "[vib_catch]", "lay": "[vib_lay]",
	"block": "[vib_block]", "notch": "[vib_notch]", "drawn": "[vib_drawn]", "lock": "[vib_lock]", "unlock": "[vib_unlock]",
	"whale_song": "[vib_whale_song]", "whale_clicks": "[vib_whale_clicks]", "whale_blow": "[vib_whale_blow]",
	"whale_rise": "[vib_whale_rise]", "whale_splash": "[vib_whale_splash]",
	"card_lands": "[vib_card_lands]", "card_turn": "[vib_card_turns]", "card_rest": "[vib_card_rests]",
	"card_glitter": "[vib_card_glitters]", "card_made_1": "[vib_card_sketch]", "card_made_2": "[vib_card_copper]",
	"card_made_3": "[vib_card_silver]", "card_made_4": "[vib_card_gold]", "card_made_5": "[vib_card_gem]",
}
## The steps of the setting a pattern needs, as the tab's captions.
const VIBRATION_STEPS := [[Vibration.IMPORTANT, "[vib_step_important]"], [Vibration.USUAL, "[vib_step_usual]"],
	[Vibration.ALL, "[vib_step_all]"]]
## The hurts the tab buzzes: points, name.
const VIBRATION_HURTS := [[2, "[vib_hurt_light]"], [8, "[vib_hurt_mid]"], [25, "[vib_hurt_hard]"]]

signal closed

var game
## The tab shown.
var section := "buttons"
var _tab_buttons := {}
var _scroll: ScrollContainer
var _list: VBoxContainer
var _said: Label
## The settings' rows of the «Строки» tab: the index chosen of each, by name, and the rows.
var _picked := {}
var _choices := ChoiceRows.new(NAME_WIDTH, VALUE_WIDTH, ARROW)
## The buttons that ask first.
var _asks := TwoTap.new(CONFIRM_WAIT)
## The weight on the meter of the «Ячейки» tab, and the meter.
var _weight := 25.0
var _meter: Control
## The slot chosen on the «Ячейки» tab and the chips that tell about its thing.
var _chosen: HotbarSlot = null
var _chips: FactChips
## The sample windows the «Окна» page opened (closed with the gallery).
var _samples: Array[Control] = []


func _init(g) -> void:
	game = g


func _ready() -> void:
	build("[ui_gallery]")
	# One height whatever page it shows (KitWindow.full) and one width (layout): the tabs never
	# move the frame.
	full = true
	var parts := []
	for s: Array in SECTIONS:
		parts.append([s[1], "", show_section.bind(s[0])])
	var tabs := TabRow.tabs(parts, BUTTON_H)
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(tabs)
	for i in SECTIONS.size():
		_tab_buttons[SECTIONS[i][0]] = tabs.get_child(i)
	_list = Kit.column(4)
	_scroll = Kit.scroll(_list)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_scroll)
	_said = UiStyle.label("[tap_anything]", UiStyle.MUTED)
	_said.clip_text = true
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_said)
	_choices.stepped.connect(_stepped)
	get_parent().resized.connect(fit)
	show_section(section)


## Shows tab `key` (see SECTIONS).
func show_section(key: String) -> void:
	section = key
	for s: Array in SECTIONS:
		icon_tab(_tab_buttons[s[0]], s[1], s[2], s[0] == key)
	Kit.clear(_list)
	_chosen = null
	_chips = null
	_meter = null
	_choices.clear()
	_asks.disarm()
	match key:
		"buttons":
			_buttons_page()
		"tabs":
			_tabs_page()
		"rows":
			_rows_page()
		"slots":
			_slots_page()
		"dots":
			_dots_page()
		"fields":
			_fields_page()
		"lists":
			_lists_page()
		"windows":
			_windows_page()
		"look":
			_look_page()
		"vibration":
			_vibration_page()
	_scroll.scroll_vertical = 0
	fit()


## Scrolls the page shown to `y` UI pixels from its top (the shots of a long page's end).
func scroll_page(y: int) -> void:
	_scroll.scroll_vertical = y


func close() -> void:
	for w in _samples:
		if is_instance_valid(w):
			w.queue_free()
	closed.emit()
	queue_free()


func back() -> void:
	close()


## Tells under the page what the last tap did: `what` (a phrase) was pressed.
func say(what: String) -> void:
	_said.text = Lang.line("[pressed]", [what])


# --- The pages --------------------------------------------------------------------


func _buttons_page() -> void:
	_caption("[window_buttons_plain_main_disabled]")
	var row := _flow()
	row.add_child(Kit.button("[plain_n2]", say.bind("[plain_n2]")))
	var main := Kit.accent_button("[main]", say.bind("[main]"))
	row.add_child(main)
	var off := Kit.button("[disabled]", say.bind("[disabled]"))
	off.disabled = true
	row.add_child(off)
	# The main one: darker pressed, faded off, not lit under the cursor (a tap leaves it there).
	var main_off := Kit.accent_button("[disabled]")
	main_off.disabled = true
	row.add_child(main_off)
	# A window's row of buttons: the main one on the right, the others left of it.
	_caption("[main_button_on_the_right]")
	row = _flow()
	row.add_child(Kit.button("[cancel]", say.bind("[cancel]")))
	row.add_child(Kit.accent_button("[save]", say.bind("[save]")))
	# What is done with the thing picked in a list, as icons, and the main button in the rest of the line.
	_caption("[acts_in_one_line]")
	_list.add_child(Kit.acts_row([["pencil", "[change_dots]", say.bind("[change_dots]")], ["to_file", "[save_dots]", say.bind("[save_dots]")],
		["from_file", "[load_dots]", say.bind("[load_dots]")]], Kit.accent_button("[play]", say.bind("[play]"), 0, 36)))
	# A button of a menu that leads to another page in the same place: the arrow at its right end.
	_caption("[button_leads_on]")
	row = _flow()
	for b: Button in [Kit.button("[multiplayer]", say.bind("[multiplayer]"), 160), Kit.accent_button("[single_player]", say.bind("[single_player]"), 160)]:
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(Kit.leads(b))
	_caption("[risky_ones_take_two_taps]")
	row = _flow()
	var bin := Kit.button("[delete]")
	_asks.guard(bin, func() -> void:
		say("[delete]")
		_green(bin))
	row.add_child(bin)
	var copy := Kit.button("[copy]")
	copy.pressed.connect(func() -> void:
		say("[copy]")
		_green(copy))
	row.add_child(copy)
	_caption("[small_buttons_and_icon_buttons]")
	row = _flow()
	row.add_child(TabRow.small_button("[choice]", say.bind("[choice]")))
	for icon: String in ["sort_kind", "chest", "lock", "trash", "all"]:
		row.add_child(TabRow.icon_button(UiStyle.icon(icon), icon, say.bind(icon)))
	row.add_child(Kit.icon_button("dice", "dice", say.bind("dice")))
	_caption("[joined_buttons]")
	row = _flow()
	row.add_child(TabRow.split([[UiStyle.icon("prev"), "[back]", say.bind("[back]")],
		["[middle]", "", say.bind("[middle]")], [UiStyle.icon("next"), "[forward]", say.bind("[forward]")]]))
	var two := TabRow.split([["[place_n2]", "", say.bind("[place_n2]")], ["[take_n2]", "", say.bind("[take_n2]")]])
	UiStyle.accent(two.get_child(1))
	row.add_child(two)
	_caption("[action_pair_two_pictures_in]")
	row = _flow()
	# A fire's «put out | add fuel» (CraftPanel._fire_pair): two icon buttons edge to edge.
	var fire := HBoxContainer.new()
	fire.add_theme_constant_override("separation", -2)
	for p: Array in [["put_out", "[put_out]"], ["feed", "[add_fuel]"]]:
		var b := TabRow.icon_button(UiStyle.icon(p[0]), p[1], say.bind(p[1]))
		b.custom_minimum_size = Vector2(BUTTON_H, BUTTON_H)
		fire.add_child(b)
	row.add_child(fire)
	# The bag's wide amber «eat» with the narrow «set down» left of it (InventoryWindow._use_side).
	var use := HBoxContainer.new()
	use.add_theme_constant_override("separation", -2)
	var eat := Kit.accent_button("[eat_one]", say.bind("[eat_one]"))
	eat.icon = UiStyle.centred(UiStyle.icon("act_eat"))
	TabRow.dark_icon(eat, true)
	use.add_child(eat)
	var down := Kit.button("", say.bind("[place_in_front]"), BUTTON_H)
	down.icon = UiStyle.centred(UiStyle.icon("act_place"))
	down.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	down.tooltip_text = "[place_in_front]"
	use.add_child(down)
	use.move_child(down, 0)
	row.add_child(use)
	_caption("[corner_block_a_row_and]")
	row = _flow()
	var top := TabRow.split([["MAX", "", say.bind("MAX")], ["×5", "", say.bind("×5")]])
	var block := TabRow.block(top, ["[make]", "", say.bind("[make]")], TabRow.WIDE)
	UiStyle.accent(block.get_child(1))
	row.add_child(block)
	_caption("[land_colour_buttons]")
	row = _flow()
	for i in UiStyle.LAND_COLORS.size():
		var land := Kit.button(str(i + 1), say.bind(str(i + 1)))
		land.custom_minimum_size.x = BUTTON_H
		UiStyle.tint(land, UiStyle.LAND_COLORS[i])
		row.add_child(land)
	_caption("[game_screen_buttons_action_jump]")
	row = _flow()
	var act := Kit.button("[gather]", say.bind("[gather]"))
	Kit.octagon_look(act, UiStyle.ACCENT, UiStyle.ACCENT_DARK, UiStyle.DARK_INK)
	act.custom_minimum_size = Vector2(64, 48)
	row.add_child(act)
	var jump := Kit.button("", say.bind("[jump]"))
	jump.icon = UiStyle.icon("up")
	jump.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Kit.octagon_look(jump, UiStyle.BUTTON, UiStyle.BUTTON_SHADE, UiStyle.INK)
	jump.custom_minimum_size = Vector2(48, 48)
	row.add_child(jump)
	# The HUD's top buttons and the hotbar's arrows: in the panel's frame.
	row.add_child(Kit.framed_button("backpack", "[bag]", say.bind("[bag]")))
	row.add_child(Kit.framed_button("prev", "[back]", say.bind("[back]"), Vector2(20, 40)))
	var clear := Kit.button("+1", say.bind("+1"))
	Kit.see_through(clear)
	clear.custom_minimum_size = Vector2(BUTTON_H, BUTTON_H)
	row.add_child(clear)
	# Light buttons over the world, white and see-through (the chat's quick phrases).
	_caption("[light_buttons_over_the_world]")
	row = _flow()
	for key: String in ["[phrase_hello]", "[phrase_thanks]", "[phrase_by_the_fire]"]:
		row.add_child(Kit.glass_button(key, say.bind(key)))


func _tabs_page() -> void:
	_caption("[tabs_one_group_the_chosen]")
	var row := _flow()
	var tabs := TabRow.tabs([["[one]", "", _nothing], ["[two]", "", _nothing], ["[three]", "", _nothing]], BUTTON_H)
	for b: Button in tabs.get_children():
		b.pressed.connect(_pick_tab.bind(tabs, b))
	TabRow.light(tabs.get_child(0), true)
	row.add_child(tabs)
	_caption("[more_than_three_tabs_pictures]")
	row = _flow()
	row.add_child(_icon_tabs(SAMPLE_TABS, {}))
	_caption("[a_count_beside_the_picture]")
	row = _flow()
	row.add_child(_icon_tabs([["system", "[system_tab]", "device"], ["freezes", "[freezes_tab]", "snow"],
		["errors", "[errors_tab]", "warning"], ["last", "[last_run_tab]", "clock"]], {"freezes": 3, "errors": 1}))
	_caption("[short_of_room_the_tabs]")
	row = _flow()
	var tight := TabRow.tabs([["[one]", "", _nothing], ["[two]", "", _nothing], ["[three]", "", _nothing]], BUTTON_H)
	for b: Button in tight.get_children():
		TabRow.set_pad(b, 2)
		b.pressed.connect(_pick_tab.bind(tight, b))
	TabRow.light(tight.get_child(0), true)
	row.add_child(tight)
	_caption("[item_kinds_in_a_column]")
	row = _flow()
	var kinds := IconTabs.new()
	var have := {}
	for k: String in Items.CATEGORIES:
		have[k] = true
	var k3: Array = IconTabs.kinds(have)
	kinds.set_tabs(k3[0], k3[1], k3[2])
	kinds.picked.connect(func(key: String) -> void: say(k3[2].get(key, key)))
	row.add_child(kinds)


func _rows_page() -> void:
	_caption("[setting_row_arrows_step_through]")
	_choice_row("[size]", ["[small_ui]", "[normal_ui]", "[large_ui]"], 1)
	# Only off and on: a switch in place of the arrows.
	_choice_row("[sound]", ["[off]", "[on]"], 1)
	_choice_row("[time_of_day]", ["[night]", "[morning]", "[day_n5]", "[evening]"], 2)
	# One that stops at its ends: the arrow towards the end it is at is off.
	_choice_row("[volume]", ["[off]", "25%", "50%", "75%", "100%"], 4, {"stop": true})
	# One that cannot change now: faded, its arrows off.
	_choice_row("[weather]", ["[by_itself]", "[clear_n2]", "[rain_n2]"], 0, {"works": func() -> bool: return false})
	_caption("[what_it_does_under_its_name]")
	_choice_row("[real_weather]", ["[off]", "[on]"], 1, {"about": "[real_weather_about]"})
	_choice_row("[over_the_load]", ["[dont_take]", "[take]"], 0, {"about": "[over_the_load_about]"})
	# A text for each value, said as the value is.
	_choice_row("[what_is_lost]", ServerWords.LOSSES.values(), 1, {"about": ServerWords.LOSSES_MEAN.values()})
	# What a button does, under the button.
	_list.add_child(ChoiceRows.told(Kit.button("[reload_mod_data]", say.bind("[reload_mod_data]"), ROW_WIDTH, ARROW),
		"[reload_mod_data_about]", ROW_WIDTH))
	_choices.refresh()
	_choices.set_focus(0)
	_caption("[a_switch_with_its_name]")
	var sw := Kit.check("[access_from_the_internet]", false, ROW_WIDTH, ARROW)
	sw.toggled.connect(func(on: bool) -> void: say("[on]" if on else "[off]"))
	_list.add_child(sw)
	_caption("[action_row_and_a_two]")
	_list.add_child(Kit.button("[go_to_the_test_world]", say.bind("[go_to_the_test_world]"), ROW_WIDTH, ARROW))
	_list.add_child(_asks.guard(Kit.button("[clear_all_data]", Callable(), ROW_WIDTH, ARROW),
		say.bind("[clear_all_data]")))
	_caption("[section_strip]")
	var strip := Kit.section("clock", "[time_and_weather]", "[time_and_weather]")
	strip.custom_minimum_size.x = ROW_WIDTH
	_list.add_child(strip)
	# A picture alone parts the bag from a nearby chest (the inventory).
	var chest := Kit.section("chest", "[nearby]")
	chest.custom_minimum_size.x = ROW_WIDTH
	_list.add_child(chest)
	_caption("[note]")
	var note := Kit.note(Lang.f("[no_markers_put_them_on]", [Keys.names("map")]), ROW_WIDTH)
	note.custom_minimum_size.y = ARROW
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_list.add_child(note)
	_caption("[place_colour_name_button]")
	for i in 2:
		var place := Kit.row(6)
		place.custom_minimum_size = Vector2(ROW_WIDTH, ARROW)
		_list.add_child(place)
		place.add_child(Kit.swatch(UiStyle.LAND_COLORS[i]))
		var where := UiStyle.label(Lang.f("[marker_x_y]", [i + 1, 12 * (i + 1), -40 + 7 * i]))
		where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		where.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		where.clip_text = true
		place.add_child(where)
		place.add_child(Kit.button("[go]", say.bind("[go]"), 0, ARROW))


func _slots_page() -> void:
	var things := _sample_items()
	_caption("[slots_empty_with_a_thing]")
	var row := _flow()
	_slot(row, "")
	for i in mini(4, things.size()):
		var s := _slot(row, things[i])
		match i:
			1:
				s.number = "12"
			2:
				s.tag = "[l]"
			3:
				s.key = "3"
	_caption("[small_cells_narrow_digits]")
	row = _flow()
	for count: String in ["×7", "×25", "×200", "×1600"]:
		var s := _slot(row, things[0] if not things.is_empty() else "")
		s.custom_minimum_size = Vector2.ONE * CraftPanel.JOB_SLOT
		s.narrow = true
		s.number = count
	_caption("[a_strip_of_cells_between]")
	_add_strip(things)
	_caption("[strip_light_burning_food_fresh]")
	row = _flow()
	# Each kind of strip full, at half and nearly gone (a bag's: nearly empty, half, full).
	for kind in HotbarSlot.STRIP_LIGHT + 1:
		for share: float in [1.0, 0.5, 0.1]:
			var s := _slot(row, things[kind % things.size()] if not things.is_empty() else "")
			s.fill = share
			s.strip = kind
	_caption("[quality_poor_plain_normal_good]")
	row = _flow()
	for g in HotbarSlot.CARD_TINTS:
		var s := _slot(row, things[0] if not things.is_empty() else "")
		s.grade = g
	_caption("[gallery_card_grades]")
	row = _flow()
	for g in range(HotbarSlot.CARD_TINTS, HotbarSlot.GRADE_TINTS.size()):
		var s := _slot(row, CardThings.item())
		s.grade = g
	_caption("[character_slots_what_goes_there]")
	row = _flow()
	_figure_slots(row)
	_caption("[faded_the_thing_cant_be]")
	row = _flow()
	var pale := _slot(row, things[things.size() - 1] if not things.is_empty() else "")
	pale.inactive = true
	_caption("[what_it_is_chips_of]")
	_chips = FactChips.new()
	_chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(_chips)
	if not things.is_empty():
		_chips.show_groups(FactChips.item_groups(things[0], 1))
	_caption("[state_chips_green_helps_red]")
	var state := PersonEffects.new(game)
	state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Given before it is in the tree: it never looks at a character.
	state.show_list(_sample_state())
	state.picked.connect(func(key: String) -> void: state.chosen = "" if state.chosen == key else key)
	_list.add_child(state)
	_caption("[bag_weight_red_when_overloaded]")
	row = _flow()
	_meter = Control.new()
	_meter.custom_minimum_size = Vector2(UiStyle.weight_width(LIMIT), 16)
	_meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_meter.draw.connect(_draw_meter)
	row.add_child(_meter)
	row.add_child(TabRow.split([["-5", "", _add_weight.bind(-5.0)], ["+5", "", _add_weight.bind(5.0)]]))


## The dots by their one rule (kit.md, «Dots»): the colours, several reasons at once, the throbber before it is known
## whether there is one, the way a dot leads (DotsWay) and the light of a part itself new.
func _dots_page() -> void:
	_caption("[dots_colours]")
	var row := _flow()
	row.add_child(_dotted("[knowledge_book]", true, []))
	for k: String in NEWS:
		row.add_child(_dotted(NEWS[k], false, [k]))
	_caption("[dots_in_a_stack]")
	row = _flow()
	row.add_child(_dotted("[craft]", true, ["new"]))
	row.add_child(_dotted("[whats_new]", true, NEWS.keys()))
	_caption("[dots_while_asked]")
	row = _flow()
	var asked := Kit.button("[whats_new]")
	Kit.busy(asked, true)
	asked.pressed.connect(_answer.bind(asked))
	row.add_child(asked)
	var line := Kit.row(5)
	line.add_child(Kit.throbber())
	line.add_child(UiStyle.label("[checking_for_updates]", UiStyle.MUTED))
	row.add_child(line)
	_caption("[dots_lead_to_the_place]")
	var way := DotsWay.new()
	way.told.connect(say)
	_list.add_child(way)
	_caption("[dots_new_part_is_lit]")
	_choice_row("[size]", ["[small_ui]", "[normal_ui]", "[large_ui]"], 1)
	_choices.refresh()
	NewsMarks.light_row(_choices.rows[0].row, "new")
	row = _flow()
	for k: String in NEWS:
		var b := Kit.button(NEWS[k], say.bind(NEWS[k]))
		Dot.light(b, k)
		row.add_child(b)


## A button with something behind it: not seen in the game (`unread`), novelties of the interface of kinds `news`. A tap
## sees one, that of the top dot; with none left it puts them back.
func _dotted(title: String, unread: bool, news: Array) -> Button:
	var b := Kit.button(title)
	Dot.mark(b, unread)
	Dot.lead(b, news)
	b.pressed.connect(_see_dot.bind(b, title, unread, news))
	return b


func _see_dot(b: Button, title: String, unread: bool, news: Array) -> void:
	var shown := Dot.shown(b)
	if shown.is_empty():
		Dot.mark(b, unread)
		Dot.lead(b, news)
	elif shown[0] == "unread":
		Dot.mark(b, false)
	else:
		Dot.lead(b, shown.slice(1))
	say(title)


## A tap on the button with the throbber: the answer comes and leaves the red dot, the next tap sees it, one more asks
## again.
func _answer(b: Button) -> void:
	var shown := Dot.shown(b)
	Kit.busy(b, shown.is_empty())
	Kit.dot(b, shown == ["busy"])
	say(b.text)


func _fields_page() -> void:
	_caption("[text_field_what_you_type]")
	var who := _field("[name]", 24)
	who.text_changed.connect(func(t: String) -> void: _said.text = Lang.line("[typed]", [t]))
	_caption("[a_field_with_a_caption]")
	_list.add_child(Kit.caption("[server_address]"))
	_field("[wss_or_ws_address_port]", 0)
	_caption("[password]")
	var secret := _field("[password]", 32)
	secret.secret = true
	_caption("[at_most_eight_letters]")
	_field("[up_to_8_letters]", 8)
	_caption("[field_and_button_in_a]")
	var row := Kit.row(6)
	_list.add_child(row)
	var line := Kit.field("[ws_address_port]")
	row.add_child(line)
	row.add_child(Kit.button("[enter]", func() -> void: say(line.text if line.text != "" else "[enter]")))
	_caption("[a_field_of_several_lines]")
	_list.add_child(Kit.text_box(Lang.t("[write_here_several_lines]"), 0.0, 60.0, 300))


func _lists_page() -> void:
	_caption("[a_list_scrolled_by_finger]")
	var rows := Kit.column(4)
	var inner := Kit.scroll(rows)
	inner.custom_minimum_size = Vector2(0, 140)
	# Pulled down past its top, it shows «Поиск» inside its top (PullSearch).
	var search := PullSearch.new(DragScroll.of(inner))
	_list.add_child(inner)
	search.mount()
	for i in 20:
		var label := Lang.f("[line_n3]", [i + 1])
		var b := Kit.button(label, say.bind(label))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows.add_child(b)
	search.changed.connect(func() -> void:
		for b: Button in rows.get_children():
			b.visible = search.matches(b.text))
	# The kit's rule (UiStyle.inset): with no scroll as much room on the right as on the left.
	_caption("[a_short_list_that_does]")
	var few := Kit.column(4)
	var short := Kit.scroll(few)
	short.custom_minimum_size = Vector2(0, 80)
	_list.add_child(short)
	for i in 2:
		var label := Lang.f("[line_n3]", [i + 1])
		var b := Kit.button(label, say.bind(label))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		few.add_child(b)
	# One of its rows is picked (PickList): the worlds, the characters, the servers.
	_caption("[a_list_one_is_picked_from]")
	var picks := PickList.new()
	_list.add_child(picks)
	var bins := TwoTap.new()
	bins.paint = PickRow.arm
	for i in 3:
		var label := Lang.f("[line_n3]", [i + 1])
		var line := PickRow.new(func() -> void:
			bins.disarm()
			for other: PickRow in picks.rows.get_children():
				other.light(other.get_index() == i)
			say(label))
		picks.rows.add_child(line)
		line.write(label, Ago.unix(1, 1 + 3600 * (i + 1)), Lang.f("[line_n3]", [i + 11]))
		line.add_star(i == 0, "[star_the_world]", say.bind("[star_the_world]"))
		bins.guard(line.add_bin("[delete]"), say.bind("[delete]"))
		line.light(i == 1)
	_caption("[button_column_with_arrows]")
	var column := ScrollColumn.new(28)
	var buttons := []
	var names: Array = load(UiStyle.LATER).ICONS.keys().slice(0, 12)
	for n: String in names:
		var b := TabRow.icon_button(UiStyle.icon(n), n, say.bind(n))
		b.custom_minimum_size = Vector2(28, 26)
		buttons.append(b)
	column.set_items(buttons)
	var row := _flow()
	row.add_child(column)
	_caption("[lines_that_come_and_go]")
	var fading := FadingList.new()
	var area := Control.new()
	area.custom_minimum_size = Vector2(0, 3 * 30)
	area.add_child(fading)
	var told := [0]
	_list.add_child(Kit.button("[add_a_line]", func() -> void:
		told[0] += 1
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiStyle.panel(UiStyle.TIGHT))
		p.add_child(UiStyle.label(Lang.f("[line_n3]", [told[0]])))
		var holder := fading.add(p)
		holder.create_tween().tween_callback(fading.drop.bind(holder)).set_delay(3.0)
		var shown := fading.shown()
		while shown.size() > 3:
			fading.drop(shown.pop_front())
		say("[add_a_line]")))
	_list.add_child(area)
	# The list a held button opens (HoldList): the hand's tools and weapons, two sections, what a bow and a sling
	# shoot at their rows' ends.
	_caption("[a_list_a_hold_opens]")
	var held := HoldList.new()
	held.z_index = 0
	held.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	held.add_section("hammer", "[tools]")
	for id: String in ["tools:iron_axe", "tools:copper_pickaxe", "tools:torch", ""]:
		held.add_row(ItemIcons.of_item(id) if id != "" else ItemIcons.picture("hand"),
			Lang.t(Items.title(id) if id != "" else "[hands]"), id, id == "tools:copper_pickaxe")
	held.add_section("duel", "[weapons]")
	held.add_row(ItemIcons.of_item("tools:iron_sword"), Lang.t(Items.title("tools:iron_sword")), "tools:iron_sword")
	held.add_row(ItemIcons.of_item("tools:wooden_bow"), Lang.t(Items.title("tools:wooden_bow")), "tools:wooden_bow", false,
		[[ItemIcons.of_item("tools:arrow"), "24", false]])
	held.add_row(ItemIcons.of_item("tools:leather_sling"), Lang.t(Items.title("tools:leather_sling")), "tools:leather_sling", false,
		[[ItemIcons.of_item("tools:sling_stone"), "[no_n2]", true]], true)
	held.light_row(0)
	held.picked.connect(_held_picked)
	_list.add_child(held)
	held.fit_in(Kit.ROW)
	# A button that does its thing by a tap and lists its other ways by a hold (HoldButton), and those of several
	# states (StateButton): lit but for the first state, or never lit.
	_caption("[buttons_of_several_states]")
	var holds := _flow()
	var drop := HoldButton.new(UiStyle.icon("drop_all"), "[drop_all]")
	drop.layer = self
	drop.rows = func() -> Array: return [[UiStyle.icon("drop_one"), "[drop_one]"], [UiStyle.icon("drop_all"), "[drop_all]"]]
	drop.tapped.connect(say.bind("[drop_all]"))
	drop.chosen.connect(func(i: int) -> void: say(["[drop_one]", "[drop_all]"][i]))
	holds.add_child(drop)
	for sample: Array in [[[["lock_off", "[lock_off]"], ["lock_row", "[lock_the_first_row]"], ["lock_liked", "[lock_the_favourites]"]], 0],
			[[["sort_kind", "[sort_by_kind]"], ["sort_weight", "[sort_by_weight]"], ["sort_quality", "[sort_by_quality]"]], -1]]:
		var states: Array = sample[0].map(func(s: Array) -> Array: return [s[0], s[1], s[1]])
		var b := StateButton.new(states, sample[1])
		b.layer = self
		b.turned.connect(func(k: int) -> void:
			b.show_state(k)
			say(states[k][1]))
		holds.add_child(b)
	# A strip that folds what is under it (FoldStrip), its buttons at its end; the part opens and folds with a movement (FoldPart).
	_caption("[a_strip_that_folds]")
	var strip := FoldStrip.new("chest", Items.title("tools:chest"))
	strip.tell("3/24")
	strip.add_button("to_chest_all", "[move_everything_to_the_chest]", say.bind("[move_everything_to_the_chest]"))
	strip.add_button("from_chest_all", "[take_everything_from_the_chest]", say.bind("[take_everything_from_the_chest]"))
	_list.add_child(_unfolds(strip, [UiStyle.label("[what_the_strip_folds]", UiStyle.MUTED)]))
	_caption("[a_part_that_unfolds]")
	var more := FoldStrip.new("sliders", "[more_settings]")
	more.tell("3")
	_list.add_child(_unfolds(more, ["[music]", "[nature]", "[interface]"].map(func(name: String) -> Control:
		return Kit.button(name, say.bind(name), ROW_WIDTH, ARROW))))
	# The heading over several of them (HeadStrip), its part holding theirs: folded, it shows small pictures of what lies under it.
	_caption("[a_heading_over_strips]")
	var head := HeadStrip.new("hammer", "[crafting]")
	head.tell("2")
	head.show_done(3)
	head.show_folded({"kiln": false, "drying_rack": false})
	head.add_button("from_chest_all", "[take_what_is_ready]", say.bind("[take_what_is_ready]"))
	_list.add_child(_unfolds(head, ["kiln", "drying_rack"].map(func(name: String) -> Control:
		return _unfolds(FoldStrip.new(name, Items.title("tools:" + name)), [UiStyle.label("[what_the_strip_folds]", UiStyle.MUTED)]))))


## Strip `strip` with the part it folds, whose rows are `rows`, open.
func _unfolds(strip: FoldStrip, rows: Array) -> Control:
	var part := FoldPart.new(strip, 2, 2)
	for row: Control in rows:
		part.column.add_child(row)
	part.put(true)
	strip.turned.connect(func(on: bool) -> void: part.turn(on, self, _scroll))
	return part.boxed()


func _held_picked(id: String) -> void:
	say(Items.title(id) if id != "" else "[hands]")


func _windows_page() -> void:
	_caption("[a_window_over_a_shade]")
	_list.add_child(Kit.button("[open_a_window]", open_sample.bind(false), ROW_WIDTH, ARROW))
	_caption("[a_full_window_one_size]")
	_list.add_child(Kit.button("[open_a_full_window]", open_sample.bind(true), ROW_WIDTH, ARROW))
	_caption("[one_streak_to_a_line]")
	_list.add_child(Kit.button("[open_a_window_in_the_light]", open_light, ROW_WIDTH, ARROW))
	_caption("[this_window_is_full_too]")
	# Words at the controls themselves (Callouts), here at the gallery's own.
	_caption("[words_at_the_controls]")
	_list.add_child(Kit.button("[show_the_words]", open_callouts, ROW_WIDTH, ARROW))
	# The cards of asks from other players (AskCard): a team, a trade, a duel, each with the line
	# of time left, then a player's card of actions.
	_caption("[asks_from_other_players]")
	for a: Array in [["team", Lang.f("[invites_you_to_their_team]", ["Gena"]), [14, 30, 6], 1.0],
			["swap", Lang.f("[offers_you_a_trade]", ["Borya"]), [9, 21, 4], 0.6],
			["duel", Lang.f("[challenges_you_to_a_duel]", ["Vova"]), [3, 8, 0], 0.2]]:
		var card := AskCard.new(a[0], a[1], Lang.f("[player_stats]", a[2]))
		card.answers("[decline]", "[accept]", a[0])
		card.answered.connect(func(yes: bool) -> void: say("[accept]" if yes else "[decline]"))
		_list.add_child(card)
		card.timed(30.0, a[3])
	_caption("[a_player_s_card]")
	var person := AskCard.new("person", "Vova", Lang.f("[player_stats]", [3, 8, 0]))
	person.action("[invite_to_the_team]", say.bind("[invite_to_the_team]"))
	person.action("[offer_a_trade]", say.bind("[offer_a_trade]"))
	UiStyle.duel(person.action("[challenge_to_a_duel]", say.bind("[challenge_to_a_duel]")))
	_list.add_child(person)


## Opens a sample KitWindow over the gallery: a short one sized round its parts, or a
## `full` one (KitWindow.full) as large as the windows may stand.
func open_sample(whole: bool) -> Control:
	var w := SampleWindow.new(whole)
	# A system window as the gallery is (Hud.SYSTEM_MENU): opened after it, it stands over it
	# (Hud.keep_system_on_top lifts the system windows over the others).
	w.add_to_group("system_menu")
	_samples.append(w)
	w.closed.connect(say.bind("[close]"))
	get_parent().add_child(w)
	say("[open_a_full_window]" if whole else "[open_a_window]")
	return w


## Opens a sample of the words at the controls (Callouts) over the gallery, saying what its tabs and its button are.
func open_callouts() -> Control:
	var c := SampleCallouts.new(_tab_buttons.values(), cross)
	c.add_to_group("system_menu")
	_samples.append(c)
	c.closed.connect(say.bind("[got_it]"))
	get_parent().add_child(c)
	return c


## Opens the sample window of the streaks of light (LightWindow) over the gallery.
func open_light() -> Control:
	var w := LightWindow.new()
	w.add_to_group("system_menu")
	_samples.append(w)
	w.closed.connect(say.bind("[close]"))
	get_parent().add_child(w)
	say("[open_a_window_in_the_light]")
	return w


func _look_page() -> void:
	_caption("[text_colours]")
	var row := _flow()
	for c: Array in [["[main_n2]", UiStyle.INK], ["[muted]", UiStyle.MUTED], ["[accent]", UiStyle.ACCENT],
			["[danger]", UiStyle.DANGER], ["[success]", UiStyle.GOOD], ["[cold_n2]", UiStyle.COLD], ["[team_n3]", UiStyle.TEAM]]:
		row.add_child(UiStyle.label(c[0], c[1]))
	_caption("[big_heading_font]")
	var big := UiStyle.label("[heading]", UiStyle.ACCENT)
	big.add_theme_font_size_override("font_size", UiStyle.FONT_SIZE_BIG)
	_list.add_child(big)
	_caption("[panel_text_well_field]")
	row = _flow()
	for b: Array in [["[panel]", UiStyle.panel(UiStyle.TIGHT)], ["[well]", UiStyle.well()], ["[field]", UiStyle.field()],
			["[slot]", UiStyle.slot(true)], ["[stage]", UiStyle.stage()], ["[frame]", UiStyle.frame()]]:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", b[1])
		var l := UiStyle.label(b[0])
		if b[0] == "[slot]":
			p.custom_minimum_size = Vector2(0, 40)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p.add_child(l)
		row.add_child(p)
	# Buttons of the window itself in the corner of a panel, which goes round them (NotchPanel).
	_caption("[a_panel_with_a_cut]")
	var corner := HBoxContainer.new()
	corner.add_theme_constant_override("separation", -2)
	for icon: String in ["lock_row", "sort_kind"]:
		corner.add_child(TabRow.icon_button(UiStyle.icon(icon), icon, say.bind(icon)))
	var cut := NotchPanel.new(corner)
	cut.head.add_child(UiStyle.label("[heading]"))
	cut.rows.add_child(UiStyle.label("[what_the_panel_shows]", UiStyle.MUTED))
	_list.add_child(cut)
	_caption("[speech_balloon]")
	row = _flow()
	row.add_child(Kit.balloon(["[hello]"]))
	row.add_child(Kit.balloon([Kit.picture("finger"), "[controls_card_tap]"], 3))
	# What a part of the screen does (Kit.paper), a finger, a key's cap or a mouse before the words.
	_caption("[paper_tags]")
	row = _flow()
	row.add_child(Kit.paper(["[controls_card_level]"]))
	row.add_child(Kit.paper([Kit.picture("finger"), "[controls_card_hold]"], 2))
	row.add_child(Kit.paper([Kit.key_cap(Keys.names("act")), "[controls_card_front]"], 2))
	row.add_child(Kit.paper(["[left_hand]", Kit.picture("mouse_big_left")], 2))
	row.add_child(Kit.paper([Kit.picture("mouse_big_right"), "[right_hand]"], 2))
	# A page of words on the same paper (Kit.sheet).
	var page := Kit.column(5)
	page.add_child(UiStyle.label("[heading]", UiStyle.DARK_INK))
	page.add_child(UiStyle.label("[controls_card_hold]", UiStyle.PAPER_FADED))
	row.add_child(Kit.sheet(page))
	# Keys as the player has them bound (Kit.key_cap): alone, of one width in a row, flat in a thin line.
	_caption("[key_caps]")
	row = _flow()
	for id: String in ["walk_up", "walk_left", "walk_down", "walk_right"]:
		row.add_child(Kit.key_cap(Keys.names(id), 22.0))
	row.add_child(Kit.key_cap(Keys.names("jump")))
	row.add_child(Kit.key_cap(Keys.names("act"), 0.0, true))
	_caption("[icons_a_tap_names_the]")
	row = _flow()
	row.add_theme_constant_override("h_separation", 2)
	row.add_theme_constant_override("v_separation", 2)
	for n: String in UiStyle.ICONS.keys() + load(UiStyle.LATER).ICONS.keys():
		row.add_child(TabRow.icon_button(UiStyle.icon(n), n, say.bind(n)))


# --- Pieces -----------------------------------------------------------------------


## A muted line naming what follows.
func _vibration_page() -> void:
	_caption("[vib_tap_to_feel]" if Vibration.supported() else "[vib_not_here]")
	for step: Array in VIBRATION_STEPS:
		_caption(step[1])
		var row := _flow()
		for id: String in Vibration.PATTERNS:
			if Vibration.PATTERNS[id][2] == step[0]:
				row.add_child(_own_buzz(Kit.button(VIBRATIONS[id], feel.bind(id))))
		if step[0] == Vibration.IMPORTANT:
			for h: Array in VIBRATION_HURTS:
				row.add_child(_own_buzz(Kit.button(h[1], feel_hurt.bind(h[0], h[1]))))
		elif step[0] == Vibration.USUAL:
			row.add_child(_own_buzz(Kit.button("[vib_hit]", feel_hit)))


## Button `b` buzzing its own pattern, without the click every button buzzes (Sound.OWN_BUZZ:
## the phone's new buzz would cut it).
static func _own_buzz(b: Button) -> Button:
	b.set_meta(Sound.OWN_BUZZ, true)
	return b


## Buzzes pattern `id` of Vibration.PATTERNS whatever the setting, and tells its name.
func feel(id: String) -> void:
	Vibration.feel(game, id)
	say(VIBRATIONS[id])


## Buzzes a hurt of `points` (`title` its name) whatever the setting.
func feel_hurt(points: int, title: String) -> void:
	Vibration.feel_pulse(game, Vibration.hurt_ms(points))
	say(title)


## Buzzes the tick of a strike that hits whatever the setting.
func feel_hit() -> void:
	Vibration.feel_pulse(game, Vibration.HIT_MS)
	say("[vib_hit]")


func _caption(text: String) -> void:
	var l := UiStyle.label(text, UiStyle.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _list.get_child_count() > 0:
		# A little room after the elements above.
		var gap := Control.new()
		gap.custom_minimum_size.y = 6
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_list.add_child(gap)
	_list.add_child(l)


## A row whose elements go on the next line when they do not fit.
func _flow() -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(row)
	return row


## Lights `b` green for a moment: what it did worked.
func _green(b: Button) -> void:
	UiStyle.succeed(b, true)
	get_tree().create_timer(GREEN_TIME, true).timeout.connect(func() -> void:
		if is_instance_valid(b):
			UiStyle.succeed(b, false))


func _nothing() -> void:
	pass


## Tab `b` of an icon row (more than three tabs, the user's rule 2026-12-08): the one
## shown (`on`, lit) with picture `icon` and name `title`, the others their picture alone,
## the name on hover; `count` (0: none) beside either («Фризы 3», as «Аналитика»).
static func icon_tab(b: Button, title: String, icon: String, on: bool, count := 0) -> void:
	var words := ([Lang.t(title)] if on else []) + ([str(count)] if count > 0 else [])
	b.text = " ".join(words)
	b.icon = UiStyle.centred(UiStyle.icon(icon))
	b.expand_icon = false
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if not words.is_empty() else HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = title
	b.custom_minimum_size.x = BUTTON_H
	TabRow.light(b, on)
	TabRow.dark_icon(b, on)


## A row of icon tabs `parts` (key, name, picture), the first shown; `counts` by key.
func _icon_tabs(parts: Array, counts: Dictionary) -> HBoxContainer:
	var tabs := TabRow.tabs(parts.map(func(p: Array) -> Array: return [p[1], "", _nothing]), BUTTON_H)
	var relabel := func(at: int) -> void:
		for i in parts.size():
			icon_tab(tabs.get_child(i), parts[i][1], parts[i][2], i == at, counts.get(parts[i][0], 0))
	for i in parts.size():
		var b: Button = tabs.get_child(i)
		b.pressed.connect(func() -> void:
			relabel.call(i)
			say(parts[i][1]))
	relabel.call(0)
	return tabs


## Lights tab `b` of row `tabs`, the others not.
func _pick_tab(tabs: HBoxContainer, b: Button) -> void:
	for t: Button in tabs.get_children():
		TabRow.light(t, t == b)
	say(b.text)


## A settings' row of the kit (ChoiceRows): `title` over `values`, `at` chosen.
func _choice_row(title: String, values: Array, at: int, opts := {}) -> void:
	_picked[title] = at
	var o := {"wrap": true}
	o.merge(opts)
	_choices.add(_list, title, values, func() -> int: return _picked[title],
		func(i: int) -> void: _picked[title] = i, o)


## A row was stepped: tells the value shown.
func _stepped(index: int) -> void:
	say(_choices.text_of(index))


## A cell with the picture of thing `id` ("" for none) in `parent`; a tap chooses it and
## shows what the thing is under the cells.
## A strip of the kit (SlotStrip) of all `things`, three cells shown: the arrows and a
## finger move them along.
func _add_strip(things: Array) -> void:
	var strip := SlotStrip.new()
	_list.add_child(strip)
	strip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var cells: Array[HotbarSlot] = []
	for i in 3:
		var c := HotbarSlot.new(SlotStrip.SLOT)
		c.on_release = true
		c.pressed.connect(func() -> void:
			var at: int = strip.first + i
			say(Items.title(things[at]) if at < things.size() else "[empty_n2]"))
		strip.cells.add_child(c)
		cells.append(c)
	var show := func() -> void:
		for i in cells.size():
			var at: int = strip.first + i
			var id: String = things[at] if at < things.size() else ""
			cells[i].texture = ItemIcons.of_item(id) if id != "" else null
			cells[i].key = str(at + 1)
	strip.scrolled.connect(show)
	strip.scrolled.connect(func() -> void: say(Lang.f("[from]", [strip.first + 1])))
	strip.set_counts(things.size(), 3)
	show.call()


func _slot(parent: Node, id: String) -> HotbarSlot:
	var s := HotbarSlot.new(40)
	if id != "":
		s.texture = ItemIcons.of_item(id)
	s.pressed.connect(_choose.bind(s, id))
	parent.add_child(s)
	return s


func _choose(s: HotbarSlot, id: String) -> void:
	if _chosen != null and is_instance_valid(_chosen):
		_chosen.selected = false
	_chosen = s
	s.selected = true
	if id == "":
		say("[empty_n2]")
		return
	say(Items.title(id))
	if _chips != null:
		_chips.show_groups(FactChips.item_groups(id, 1))


## The cells beside the character's figure (PersonPanel): empty ones show what goes there,
## grey and faint; what is worn has its quality; a hand shows its letter and, in use, a dot.
func _figure_slots(row: Node) -> void:
	var worn := ""
	for id: String in Items.IDS:
		if Items.wear_on(id) == "body":
			worn = id
			break
	for k: String in ["head", "body", "back"]:
		var s := _slot(row, "")
		s.icon_size = Vector2(24, 24)
		s.tooltip_text = PersonPanel.TITLES[k]
		if k == "body" and worn != "":
			s.texture = ItemIcons.of_item(worn)
			# Good quality (HotbarSlot.GRADE_TINTS).
			s.grade = 3
		else:
			s.texture = ItemIcons.picture("slot_" + k)
			s.fade = 0.6
	var hand := _slot(row, "")
	hand.icon_size = Vector2(24, 24)
	hand.texture = ItemIcons.picture("hand")
	hand.tag = "[r]"
	hand.key = "•"


## A sample of the «Состояние» chips (BodyState.state): what helps edged green, what hinders red, a plain one in the
## window's edge; a tap lights one, the pointer or a finger held on it shows its hint.
func _sample_state() -> Array:
	var out := []
	var tea := Items.first_with("warms")
	if tea != "":
		out.append(BodyState.state("warm", BodyState.GOOD, ItemIcons.of_item(tea), "+5°", "[fx_warm]", [Lang.f("[fx_warm_does]", [5])], 270.0))
	out.append(BodyState.state("food", BodyState.GOOD, ItemIcons.picture("food"), Lang.t("[fx_fed]"), "[fx_fed]", [Lang.t("[fx_fed_does]")]))
	out.append(BodyState.state("roof", BodyState.GOOD, UiStyle.icon("roof"), "+4°", "[fx_roof]", [Lang.f("[fx_roof_does]", [4])]))
	out.append(BodyState.state("feel", BodyState.PLAIN, UiStyle.icon("sun"), "18°", "[fx_feel]", [Lang.f("[fx_feel_does]", [18, 10, 26])]))
	out.append(BodyState.state("wet", BodyState.BAD, UiStyle.icon("rain"), "40%", "[fx_wet]", [Lang.f("[fx_wet_does]", [3])]))
	out.append(BodyState.state("water", BodyState.BAD, ItemIcons.picture("water"), Lang.t("[fx_thirsty]"), "[fx_thirsty]", [Lang.f("[fx_thirsty_does]", [60])]))
	return out


## A thing of each kind there is (Items.CATEGORIES), the first loaded of each.
func _sample_items() -> Array:
	var out := []
	for k: String in Items.CATEGORIES:
		var id := Items.of_category(k)
		if id != "":
			out.append(id)
	return out


## A text field in the list: `hint` while empty, at most `most` letters (0: any).
func _field(hint: String, most: int) -> LineEdit:
	var f := Kit.field(hint, 0, most)
	_list.add_child(f)
	return f


func _draw_meter() -> void:
	UiStyle.draw_weight(_meter, Rect2(Vector2.ZERO, _meter.size), _weight, LIMIT)


func _add_weight(kg: float) -> void:
	_weight = clampf(_weight + kg, 0.0, LIMIT * 2.0)
	say(Lang.f("[kg_n3]", [roundi(_weight), LIMIT]))
	if _meter != null:
		_meter.queue_redraw()


# --- Window -----------------------------------------------------------------------


## A `full` window as tall (the page takes the height left), but only as wide as the
## settings' one column of rows, as the windows it shows the parts of (user 2026-12-15: an
## editor's width stood wider than «Настройки» and «Тестирование»).
func layout(_screen: Vector2) -> void:
	panel.custom_minimum_size.x = 0.0
	box.custom_minimum_size.x = ROW_WIDTH + 2 * UiStyle.BAR_GAP + UiStyle.SCROLL_BAR
	_scroll.custom_minimum_size = Vector2(0, 80)


## The sample of Callouts: the gallery's tabs and its button lit in the shade with their tags, a light in the middle
## with a balloon over it.
class SampleCallouts extends "res://src/client/ui/kit/callouts.gd":
	var _tabs: Array
	var _close_button: Control

	func _init(tabs: Array, close_button: Control) -> void:
		_tabs = tabs
		_close_button = close_button

	func explain() -> void:
		var middle := (size * 0.5).floor()
		shade.light(middle, 40)
		var here := Rect2(middle, Vector2.ZERO).grow(40)
		say("light", func(n: int) -> Control: return Kit.balloon(["[a_light_in_the_shade]"], n), here, ["up"],
			{"line": false, "gaps": [4.0], "lines": [2, 3], "tail": true})
		say("ok", func(_n: int) -> Control: return Kit.accent_button("[got_it]", close), here, ["down"],
			{"line": false, "gaps": [10.0]})
		for c: Control in _tabs:
			light(c)
		light(_close_button)
		say("tab", func(n: int) -> Control: return Kit.paper(["[tabs]"], n), _tabs[1], ["down", "up"])
		say("close", func(n: int) -> Control: return Kit.paper([Kit.key_cap("Esc"), "[close]"], n), _close_button, ["up", "down"])


## A sample window of the «Окна» page: a title and a line; `whole`: a `full` one.
class SampleWindow extends "res://src/client/ui/kit/window.gd":
	signal closed
	var _whole := false

	func _init(whole: bool) -> void:
		_whole = whole
		full = whole

	func _ready() -> void:
		build("[full_window]" if _whole else "[window]")
		var l := UiStyle.label("[a_full_window_one_size]" if _whole else "[a_window_over_a_shade]", UiStyle.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 200
		box.add_child(l)
		if _whole:
			box.add_child(Kit.gap())
			box.get_child(box.get_child_count() - 1).size_flags_vertical = Control.SIZE_EXPAND_FILL
		show_fitted()

	## The full one as large as the gallery that opens it (UiGallery.layout): as tall as the windows
	## may stand, as wide as the settings' column.
	func layout(_screen: Vector2) -> void:
		if _whole:
			panel.custom_minimum_size.x = 0.0
			box.custom_minimum_size.x = ROW_WIDTH + 2 * UiStyle.BAR_GAP + UiStyle.SCROLL_BAR

	func back() -> void:
		closed.emit()
		queue_free()


## The way a dot leads, alive as in the bag and the craft tab: a tab, a kind of things, a cell. The door open has none;
## a cell tapped is seen at once, one that was on the screen once the kind or the tab is left.
class DotsWay extends VBoxContainer:
	## A cell was tapped: its thing's name.
	signal told(title: String)

	## The kinds shown, the most things of each, and how tall the list stands: two rows of cells.
	const KINDS := 4
	const MOST := 18
	const CELL := 40
	const TALL := 2 * CELL + 4

	var _tabs: HBoxContainer
	var _body: HBoxContainer
	var _nothing: Label
	var _kinds := IconTabs.new()
	var _cells := HFlowContainer.new()
	var _list: ScrollContainer
	var _sight: ListSight
	## The things by kind, and the ones not seen yet (id -> its kind).
	var _things := {}
	var _fresh := {}

	func _init() -> void:
		add_theme_constant_override("separation", 6)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tabs = TabRow.tabs([["[bag]", "", show_tab.bind(0)], ["[craft]", "", show_tab.bind(1)]], BUTTON_H)
		add_child(_tabs)
		var room := Control.new()
		room.custom_minimum_size.y = KINDS * (IconTabs.SIDE - 2) + (KINDS - 1) * 2
		add_child(room)
		_nothing = Kit.note("[dots_nothing_new_here]", ROW_WIDTH)
		room.add_child(_nothing)
		_body = Kit.row(6)
		_body.set_anchors_preset(Control.PRESET_FULL_RECT)
		room.add_child(_body)
		_body.add_child(_kinds)
		_cells.add_theme_constant_override("h_separation", 4)
		_cells.add_theme_constant_override("v_separation", 4)
		_list = Kit.scroll(_cells, false)
		_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_list.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_list.custom_minimum_size.y = TALL
		_body.add_child(_list)
		_sight = ListSight.new(_list)
		for id: String in Items.IDS:
			var same: Array = _things.get_or_add(Items.category(id), [])
			if same.size() < MOST:
				same.append(id)
		var kinds := IconTabs.kinds(_things)
		var keys: Array = kinds[0].slice(1).filter(func(k: String) -> bool: return _things[k].size() > 4).slice(0, KINDS)
		_kinds.set_tabs(keys, kinds[1], kinds[2])
		_kinds.picked.connect(_pick)
		# Not seen: one at the head of a list and one at its end, out of sight, and one of another kind.
		for at: Array in [[1, 1], [1, -1], [2, 2]]:
			if keys.size() > at[0]:
				_fresh[_things[keys[at[0]]][at[1]]] = keys[at[0]]
		show_tab(0)

	func show_tab(i: int) -> void:
		_saw()
		for j in _tabs.get_child_count():
			TabRow.light(_tabs.get_child(j), j == i)
		_nothing.visible = i == 0
		_body.visible = i == 1
		_fill()

	func _pick(_kind: String) -> void:
		_saw()
		_fill()
		_list.scroll_vertical = 0

	## The list goes: what was on the screen of it is seen.
	func _saw() -> void:
		for id: String in _sight.take():
			_fresh.erase(id)

	func _fill() -> void:
		Kit.clear(_cells)
		var watched := {}
		for id: String in _things.get(_kinds.chosen, []):
			var cell := HotbarSlot.new(CELL)
			cell.on_release = true
			cell.texture = ItemIcons.of_item(id)
			cell.pressed.connect(_tapped.bind(cell, id))
			_cells.add_child(cell)
			Dot.mark(cell, _fresh.has(id))
			if _fresh.has(id):
				watched[id] = cell
		_sight.watch(watched)
		_mark()

	func _tapped(cell: HotbarSlot, id: String) -> void:
		_fresh.erase(id)
		Dot.mark(cell, false)
		_mark()
		told.emit(Items.title(id))

	func _mark() -> void:
		var kinds := {}
		for id: String in _fresh:
			kinds[_fresh[id]] = true
		_kinds.mark(kinds)
		Dot.mark(_tabs.get_child(1), not _fresh.is_empty())


## The sample window of the rule «one streak to a line» (GlintLines, docs/systems/ui/kit.md) on frames of every kind: a
## row with the upper edges on one line, a flight of steps with a line to each, and three frames whose right sides stand
## on one line and whose left ones do not. The time of day («Тестирование» → «Мир») moves the streaks.
class LightWindow extends "res://src/client/ui/kit/window.gd":
	signal closed

	func _ready() -> void:
		build("[light_on_the_frames]", 6, Kit.WIDTH)
		box.add_child(Kit.caption("[light_one_line]"))
		var row := _row()
		var tabs := TabRow.tabs([[UiStyle.icon("person"), "", _nothing], [UiStyle.icon("backpack"), "", _nothing],
			[UiStyle.icon("hammer"), "", _nothing]], BUTTON_H)
		TabRow.light(tabs.get_child(1), true)
		TabRow.dark_icon(tabs.get_child(1), true)
		_add(row, tabs)
		_add(row, Kit.button("[plain_n2]"))
		row.add_child(_card("[panel]"))
		row.add_child(_octagon("up", UiStyle.BUTTON, UiStyle.BUTTON_SHADE, UiStyle.INK))
		_add(row, Kit.framed_button("backpack", ""))
		box.add_child(Kit.caption("[light_lines_apart]"))
		row = _row()
		var hammer := _octagon("hammer", UiStyle.ACCENT, UiStyle.ACCENT_DARK, UiStyle.DARK_INK)
		TabRow.dark_icon(hammer, true)
		var step := _card("[panel]")
		var main := Kit.accent_button("[main]")
		main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bin := Kit.icon_button("trash", "")
		UiStyle.arm(bin, true)
		var tall := 48
		for c: Control in [hammer, step, main, bin]:
			c.custom_minimum_size.y = tall
			c.size_flags_vertical = Control.SIZE_SHRINK_END
			row.add_child(c)
			tall -= 6
		box.add_child(Kit.caption("[light_sides]"))
		var wide := 1.0
		for c: Control in [_card("[light_morning]"), Kit.button("[light_evening]"), Kit.accent_button("[light_three]")]:
			c.custom_minimum_size = Vector2(roundf(Kit.WIDTH * wide), BUTTON_H)
			c.size_flags_horizontal = Control.SIZE_SHRINK_END
			box.add_child(c)
			wide -= 0.3
		show_fitted()

	func _row() -> HBoxContainer:
		var row := Kit.row(4)
		box.add_child(row)
		return row

	## Puts `c` into `row` as tall as it is, its top level with the others'.
	func _add(row: HBoxContainer, c: Control) -> void:
		c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(c)

	## A panel of `words`, as wide as there is room for.
	func _card(words: String) -> PanelContainer:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiStyle.panel(UiStyle.TIGHT))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := UiStyle.label(words, UiStyle.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p.add_child(l)
		return p

	func _octagon(icon: String, fill: Color, shade: Color, ink: Color) -> Button:
		var b := Kit.button("", Callable(), 48, 48)
		b.icon = UiStyle.icon(icon)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		Kit.octagon_look(b, fill, shade, ink)
		return b

	static func _nothing() -> void:
		pass

	func back() -> void:
		closed.emit()
		queue_free()
