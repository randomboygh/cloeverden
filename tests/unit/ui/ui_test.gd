extends "res://tests/unit/test_case.gd"
## The interface's own pieces, built headless: the UI kit (src/client/ui/kit/: a button
## that asks first, rows «name ‹ value ›», a window, a strip of cells), and «Витрина интерфейса»
## (ui_gallery.gd), which makes every tab without a script error, its elements answering a tap.

const SaveWriter := preload("res://src/shared/world/save_writer.gd")
const UiGallery := preload("res://src/client/ui/debug/ui_gallery.gd")
const PageEnd := preload("res://src/client/ui/kit/page_end.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Dot := preload("res://src/client/ui/kit/dot.gd")
const Throbber := preload("res://src/client/ui/kit/throbber.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const UiAtlas := preload("res://src/client/common/ui_atlas.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const PickList := preload("res://src/client/ui/kit/pick_list.gd")
const PickRow := preload("res://src/client/ui/kit/pick_row.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")
const KitWindow := preload("res://src/client/ui/kit/window.gd")
const SlotStrip := preload("res://src/client/ui/kit/slot_strip.gd")
const ScrollRow := preload("res://src/client/ui/kit/scroll_row.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const FactChips := preload("res://src/client/ui/bag/fact_chips.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const NarrowDigits := preload("res://src/client/common/narrow_digits.gd")
const FadingList := preload("res://src/client/ui/kit/fading_list.gd")
const ChatBox := preload("res://src/client/ui/people/chat_box.gd")
const VitalsPanel := preload("res://src/client/ui/hud/vitals_panel.gd")
const QuickNeeds := preload("res://src/client/ui/hud/quick_needs.gd")
const ButtonLines := preload("res://src/client/ui/hud/button_lines.gd")
const InventoryWindow := preload("res://src/client/ui/bag/inventory_window.gd")
const HandTools := preload("res://src/client/ui/hud/hand_tools.gd")
const WearList := preload("res://src/client/ui/bag/wear_list.gd")
const Press := preload("res://src/client/common/press.gd")
const HoldList := preload("res://src/client/ui/kit/hold_list.gd")
const HoldButton := preload("res://src/client/ui/kit/hold_button.gd")
const StateButton := preload("res://src/client/ui/kit/state_button.gd")
const FoldStrip := preload("res://src/client/ui/kit/fold_strip.gd")
const FoldPart := preload("res://src/client/ui/kit/fold_part.gd")
const NotchPanel := preload("res://src/client/ui/kit/notch_panel.gd")
const AskCard := preload("res://src/client/ui/kit/ask_card.gd")
const GlintLines := preload("res://src/client/common/glint_lines.gd")
const UiLight := preload("res://src/client/common/ui_light.gd")
const AskList := preload("res://src/client/ui/people/ask_list.gd")
const Hud := preload("res://src/client/ui/hud/hud.gd")
const UiFit := preload("res://src/client/common/ui_fit.gd")
const MapView := preload("res://src/client/ui/map/map_view.gd")
const Minimap := preload("res://src/client/ui/map/minimap.gd")
const CaveMap := preload("res://src/client/ui/map/cave_map.gd")
const MapShare := preload("res://src/client/ui/map/map_share.gd")
const Markers := preload("res://src/client/game/markers.gd")
const Trail := preload("res://src/client/game/trail.gd")
const Seen := preload("res://src/client/game/seen.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const MenuBackdrop := preload("res://src/client/ui/menu/menu_backdrop.gd")
const MenuGlint := preload("res://src/client/ui/menu/menu_glint.gd")
const LogoPlaces := preload("res://src/client/ui/menu/logo_places.gd")
const Calm := preload("res://src/client/common/calm.gd")
const Crt := preload("res://src/client/view/camera/crt.gd")
const TiltShift := preload("res://src/client/view/camera/tilt_shift.gd")
const CameraRig := preload("res://src/client/view/camera/camera_rig.gd")
const PhotoMode := preload("res://src/client/ui/photo/photo_mode.gd")
const Settings := preload("res://src/client/ui/settings/settings.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const ScreenEffects := preload("res://src/client/ui/settings/screen_effects.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Calendar := preload("res://src/shared/game/nature/calendar.gd")
const Whales := preload("res://src/shared/game/nature/whales.gd")
const DeathFx := preload("res://src/client/view/effects/death_fx.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const Covered := preload("res://src/client/common/covered.gd")
const SlotDrag := preload("res://src/client/ui/bag/slot_drag.gd")
const PullSearch := preload("res://src/client/ui/kit/pull_search.gd")
const CraftPanel := preload("res://src/client/ui/bag/craft_panel.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const MainOptions := preload("res://src/client/ui/settings/main_options.gd")
const ListSight := preload("res://src/client/ui/kit/list_sight.gd")
const ScrollKeep := preload("res://src/client/ui/kit/scroll_keep.gd")
const Updates := preload("res://src/client/net/updates.gd")
const SettingsMenu := preload("res://src/client/ui/settings/settings_menu.gd")
const RunReport := preload("res://src/client/ui/debug/run_report.gd")
const StartTimes := preload("res://src/client/ui/debug/start_times.gd")
const ScriptOrder := preload("res://tools/script_order.gd")
const Leftovers := preload("res://src/client/ui/debug/leftovers.gd")
const ModZip := preload("res://src/shared/content/mod_zip.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const WorldFile := preload("res://src/client/ui/menu/world_file.gd")
const PhotoFile := preload("res://src/client/ui/photo/photo_file.gd")
const Share := preload("res://src/client/common/share.gd")
const TouchGuard := preload("res://src/client/ui/kit/touch_guard.gd")
const Ago := preload("res://src/client/common/ago.gd")
const Keys := preload("res://src/client/input/keys.gd")
const Benchmark := preload("res://src/client/ui/bench/benchmark.gd")
const RenderToggles := preload("res://src/client/view/shaders/render_toggles.gd")
const PerfPanel := preload("res://src/client/ui/debug/perf_panel.gd")
const TouchStick := preload("res://src/client/input/touch/touch_stick.gd")
const StickZone := preload("res://src/client/input/touch/stick_zone.gd")
const HudFade := preload("res://src/client/ui/hud/hud_fade.gd")
const Duel := preload("res://src/client/game/duel.gd")
const MenuLoading := preload("res://src/client/ui/menu/menu_loading.gd")
const KnowledgeBook := preload("res://src/client/ui/book/knowledge_book.gd")


func run() -> void:
	_test_cave_map()
	_test_cave_share()
	_test_dots()
	_test_throbber()
	_test_first_frames()
	_test_news_marks()
	_test_main_options()
	_test_tips()
	_test_pick_row()
	_test_two_tap()
	_test_world_ago()
	_test_week_groups()
	_test_choice_rows()
	_test_window()
	_test_words_edge()
	_test_large_interface()
	_test_button_lines()
	_test_two_lines()
	_test_scroll_keep()
	_test_strip()
	_test_scroll_row()
	_test_cell_strips()
	_test_ground_chips()
	_test_strip_blinks()
	_test_narrow_digits()
	_test_vitals()
	_test_fact_chips()
	_test_quick_choice()
	_test_hand_tools()
	_test_wear_choices()
	_test_hold_list()
	_test_hold_menu()
	_test_hold_button()
	_test_state_button()
	_test_fold_strip()
	_test_notch_panel()
	_test_ask_card()
	_test_glint_lines()
	_test_ask_list()
	_test_duel_things()
	_test_gallery()
	_test_screen_effects()
	_test_lcd_looks()
	_test_tilt_shift()
	_test_fading_list()
	_test_chat_lines()
	_test_chat_phrases()
	_test_pc_scales()
	_test_saved_size()
	_test_kept_test_switches()
	_test_bag_switches_kept()
	_test_dropped_setting()
	_test_simple_mode()
	_test_simple_mode_before_works()
	_test_floating_stick()
	_test_hud_fade()
	_test_ui_light()
	_test_menu_sparrow()
	_test_menu_sky()
	_test_menu_glint()
	_test_menu_moves()
	_test_map_fit()
	_test_map_layers()
	_test_map_draft()
	_test_map_crowns()
	_test_minimap_release()
	_test_compass_homes()
	_test_map_seen()
	_test_trail()
	_test_map_share()
	_test_map_relief()
	_test_map_sky()
	_test_bell_calls()
	_test_vibration()
	_test_fling()
	_test_pull_search()
	_test_craft_search()
	_test_updates()
	_test_typed_coords()
	_test_last_log_errors()
	_test_start_kept()
	_test_start_alone()
	_test_icons_alike()
	_test_use_icons()
	_test_script_order()
	_test_leftovers()
	_test_touch_guard()
	_test_field_on_lift()
	_test_slot_drag()
	_test_covered_lists()
	_test_keys()
	_test_atlas_reload()
	_test_bench_work_change()
	_test_bench_torch()
	_test_bench_kinds()
	_test_bench_lots()
	_test_bench_history()
	_test_bench_quick()
	_test_bench_pace()
	_test_bench_fire()
	_test_bench_wildfire()
	_test_bench_switches()
	_test_freezes_kept()
	_test_bench_freezes()


## The most lines the menu's own scene may compile (some 27 140 of the game's 240 000): each thousand is 0.05 s of a
## computer's start and several times that of a phone's.
const START_LINES := 27600


## The menu's own scene (start.gd) is up before the rest of the game's scripts are compiled: what it loads stays small, a
## window or a rule it needs only later comes by path; and it stands in for Main with every field its scripts name.
## The icons not 12 by 12: arrows in a line or a low button, what is drawn for paper or over the world (docs/systems/ui/kit.md).
const ICONS_APART := ["next", "prev", "ask", "up", "down", "prev_up", "next_down", "lock_way", "minus", "build_height", "build_thick", "finger",
	"mouse_big_left", "mouse_big_right", "work_lock", "work_lock_open"]


## Every icon of the interface has one size and only the letters of the palette.
func _test_icons_alike() -> void:
	var other := []
	for table: Dictionary in [UiStyle.ICONS, load(UiStyle.LATER).ICONS]:
		for name: String in table:
			var rows: Array = table[name]
			var side := UiStyle.GESTURE_SIDE if name.begins_with("g_") else UiStyle.ICON_SIDE
			if name not in ICONS_APART and (rows.size() != side or UiStyle.icon(name).get_size() != Vector2(side, side)):
				other.append("%s: size" % name)
			for row: String in rows:
				if row.length() != rows[0].length() or Array(row.split("")).any(func(c: String) -> bool: return c != "." and not UiStyle.PALETTE.has(c)):
					other.append("%s: %s" % [name, row])
	_check(other.is_empty(), "the interface's icons are 12 by 12 (a gesture's 16), in the palette's letters: %s" % [other])


## The bag's main button shows what it does with the thing: each act has a drawn picture, and one act never wears another's.
func _test_use_icons() -> void:
	var uses: Dictionary = InventoryWindow.USES
	var later: Dictionary = load(UiStyle.LATER).ICONS
	var missing := uses.keys().filter(func(k: String) -> bool: return not UiStyle.ICONS.has(uses[k][0]) and not later.has(uses[k][0]))
	_check(missing.is_empty(), "every act of the bag's main button has a picture: %s" % [missing])
	var apart := ["take", "eat", "drink", "heal", "refuel", "wear", "off", "free", "build", "set", "launch", "hang_note", "read", "write_note", "till", "water", "reap", "farm", "lay", "out", "back", "feed", "light"]
	var seen := {}
	for k: String in apart:
		seen[uses[k][0]] = true
	_check(seen.size() == apart.size(), "different acts have different pictures: %d of %d" % [seen.size(), apart.size()])
	var drunk := ["tools:waterskin_full", "plants:rosehip_tea", "plants:kvass", "animals:milk", "animals:milk_cocoa"]
	var eaten := ["plants:apple", "animals:meat_stew", "resources:snow", "tools:berry_ice", "plants:bandage"]
	_check(drunk.all(Items.is_drink) and not eaten.any(Items.is_drink), "what is drunk is told from what is eaten: %s, %s" % [
		drunk.map(Items.is_drink), eaten.map(Items.is_drink)])
	_check(InventoryWindow._build_use_of("resources:stone") == "build" and InventoryWindow._build_use_of("tools:chest") == "set",
		"blocks are built with, a chest is set down")
	_check(InventoryWindow._farm_use("tools:stone_hoe") == "till" and InventoryWindow._farm_use("tools:iron_sickle") == "reap" \
		and InventoryWindow._farm_use("plants:carrot_seeds") == "farm", "a farming tool shows its own work, seeds are planted")


func _test_start_alone() -> void:
	var loaded := {}
	var ways := ["res://src/client/start.gd"]
	var links := RegEx.create_from_string("(?m)^[^#\\n]*?(?:preload\\(|^extends )\"(res://[^\"]+\\.gd)\"")
	var lines := 0
	while not ways.is_empty():
		var path: String = ways.pop_back()
		if loaded.has(path):
			continue
		loaded[path] = FileAccess.get_file_as_string(path)
		lines += loaded[path].count("\n")
		for m in links.search_all(loaded[path]):
			ways.append(m.get_string(1))
	_check(loaded.size() > 60 and lines < START_LINES, "the menu's own scene compiles %d scripts, %d lines: under %d" % [
		loaded.size(), lines, START_LINES])
	# An icon of the other table would have the menu read all of them.
	var drawn := RegEx.create_from_string("(?:UiStyle\\.icon|Kit\\.icon_button|Kit\\.section|Kit\\.picture)\\(\"([a-z0-9_]+)\"")
	var other := {}
	var icons := 0
	for path: String in loaded:
		for m in drawn.search_all(loaded[path]):
			icons += 1
			if not UiStyle.ICONS.has(m.get_string(1)):
				other["%s: %s" % [path.get_file(), m.get_string(1)]] = true
	_check(icons >= 2 and other.is_empty(), "the menu's own scene draws the icons of ui_icons.gd alone: %d, but %s" % [icons, other.keys()])
	for heavy: String in ["client/main_base", "client/ui/hud/hud", "client/ui/settings/settings_menu", "shared/game/session",
			"shared/world/world_gen", "server/server"]:
		_check(FileAccess.file_exists("res://src/%s.gd" % heavy) and not loaded.has("res://src/%s.gd" % heavy),
			"the menu's own scene does without %s.gd" % heavy)
	var start: Node = load("res://src/client/start.gd").new()
	var missing := {}
	for path: String in loaded:
		if path.begins_with("res://src/client/"):
			for m in _asked_of_game(loaded[path], "([a-z_]+)"):
				var field := m.get_string(1)
				if not field in start and not start.has_method(field):
					missing["%s: game.%s" % [path.get_file(), field]] = true
	_check(missing.is_empty(), "the menu's own scene has every field of Main its scripts name: %s" % [missing.keys()])
	_start_objects(start, loaded)
	start.free()


## The list the rest of the scripts is loaded by behind the menu (tools/script_order.gd, rest.gd): each after all it
## names, Main with all of its own before the scripts of the menu's windows, and those are all there.
func _test_script_order() -> void:
	var order := ScriptOrder.made()
	var at := {}
	for row: Array in order.list:
		at[row[0]] = at.size()
	var early := {}
	for path: String in at:
		for other: String in ScriptOrder._links(path).needs:
			# One of the menu's own the rest does not name is left out: it is there.
			if at.get(other, at.size() if at[path] >= order.own else -1) >= at[path]:
				early["%s before %s" % [path, other]] = true
	_check(at.size() == order.list.size() and early.is_empty(), "every script comes once, after all it names: %s" % [early.keys()])
	_check(at.get(ScriptOrder.MAIN, -1) == order.main - 1 and order.own < order.main and order.own > 30,
		"Main is there after %d scripts, %d of them the menu's own" % [order.main, order.own])
	var menu: Dictionary = load(ScriptOrder.MENU).get_script_constant_map()
	var windows: Array = [menu.CHARACTERS, menu.SETTINGS_MENU, menu.WORLD_LIST, menu.JOIN_SCREEN, menu.HOST_SCREEN,
		menu.REPORT_WINDOW, menu.CONSENT_WINDOW] + menu.EDITORS.map(func(e: Array) -> String: return e[2])
	_check(windows.all(func(path: String) -> bool: return at.has(path)), "the windows and the editors of the menu are in the list: %s" % [
		windows.filter(func(path: String) -> bool: return not at.has(path))])


## What the menu asks of the save, the link and the rest of the stand-in's own objects is there too: «Quit» asked the
## save to be written, and the game stayed (2026-12-22). The settings' scripts are left out: what they reach for is asked
## by their window, which Main opens.
func _start_objects(start: Node, loaded: Dictionary) -> void:
	var script: GDScript = start.get_script()
	var objects := {"save": script.SaveChoice.new(start), "link": start.link, "hud": script.Place.new(),
		"controls": start.controls, "sound": script.SoundBase.new(start)}
	# Asked by the menu's windows, open in Main alone.
	var in_main := ["link.join_server", "save.replace_world", "save.switch_world"]
	var missing := {}
	var asked := 0
	for path: String in loaded:
		if not path.begins_with("res://src/client/") or path.get_file().begins_with("settings"):
			continue
		for m in _asked_of_game(loaded[path], "(%s)\\.([a-z_]+)" % "|".join(objects.keys())):
			asked += 1
			var what := m.get_string(2)
			var o: Object = objects[m.get_string(1)]
			if not what in o and not o.has_method(what) and not "%s.%s" % [m.get_string(1), what] in in_main:
				missing["%s: game.%s.%s" % [path.get_file(), m.get_string(1), what]] = true
	_check(asked > 20 and missing.is_empty(), "what the menu asks of the save, the link and the rest is there in its own scene: %s" % [
		missing.keys()])
	objects.hud.free()
	objects.sound.free()


## Where the script `text` names `what` (a pattern) after `game.`, its comments left out.
func _asked_of_game(text: String, what: String) -> Array[RegExMatch]:
	var named := RegEx.create_from_string("\\bgame\\." + what)
	var out: Array[RegExMatch] = []
	for line: String in text.split("\n"):
		out.append_array(named.search_all(line.get_slice("#", 0)))
	return out


## What earlier versions and runs cut short left in the player's folder goes (Leftovers), and nothing else: with the names
## of today's shaders known (a PC) the other ones, without them (a phone) all, past a limit and after an update only.
func _test_leftovers() -> void:
	_check(Leftovers.PASSING.map(func(n: String) -> String: return Leftovers.USER + n) == [ModZip.COPY, ModZip.PACKED,
		"user://mod_stage", SavesFile.COPY, SavesFile.PACKED, WorldFile.STAGE, PhotoFile.SHOT, Benchmark.SAVE_DIR, Share.LENT], "the files in passing are their owners'")
	var root := "user://test_leftovers"
	var list := {"version": 3, "variants": 4, "names": PackedStringArray(["today", "today2", "never_drawn"])}
	var later := int(Time.get_unix_time_from_system()) + 60
	var files := {"saves/world/world.json": 500, "settings.cfg": 500, "photo.png": 50, "mod_stage/a/b.yaml": 50,
		"shader_cache/SceneShaderGLES3/now/today.cache": 100, "shader_cache/SceneShaderGLES3/now/today2.cache": 100,
		"shader_cache/SceneShaderGLES3/now/never_drawn.cache": 28, "shader_cache/SceneShaderGLES3/now/old.cache": 100,
		"shader_cache/SceneShaderGLES3/driver_before/old.cache": 100, "shader_cache/CanvasShaderGLES3/now/menu.cache": 100,
		"vulkan/pipelines.cache": Leftovers.MOST}
	_lay_out(root, files)
	var gone: Dictionary = Leftovers.clear_in(root, list, later - Leftovers.DAY, false, 0)
	_check(gone == {"files": 0, "bytes": 0, "anew": false}, "what was written today stays: %s" % gone)
	gone = Leftovers.clear_in(root, list, later, true, 0)
	_check(gone == {"files": 4, "bytes": 300, "anew": false}, "on a PC an update's leftovers go, nothing is built anew: %s" % gone)
	var rest := files.keys().filter(func(f: String) -> bool: return not ("old" in f or "photo" in f or "stage" in f))
	rest.sort()
	_check(_left_in(root) == rest, "the rest is there: %s" % [_left_in(root)])
	_check(DirAccess.dir_exists_absolute(root + "/shader_cache/SceneShaderGLES3/driver_before"), "the engine's folders too")

	list.names = PackedStringArray(["another", "gpu", "names"])
	_check(Leftovers.clear_in(root, list, later, true, 428).files == 0, "a list that does not fit this device names nothing to go")
	_check(Leftovers.clear_in(root, {}, later, false, 0).files == 0, "without a list nothing goes at a usual start")
	gone = Leftovers.clear_in(root, {}, later - Leftovers.DAY, true, 327)
	_check(gone == {"files": 0, "bytes": 0, "anew": false},
		"past the limit but all written within a day: none goes, so the next start has nothing to build anew: %s" % gone)
	gone = Leftovers.clear_in(root, {}, later, true, 327)
	_check(gone == {"files": 4, "bytes": 328, "anew": true}, "past the limit after an update all shaders go: %s" % gone)
	_lay_out(root, {"vulkan/pipelines.cache": Leftovers.MOST + 1})
	_check(Leftovers._kept(root) == "shaders 0.0 MB in 0 files, the driver's pipelines 100.0 MB", "told: " + Leftovers._kept(root))
	_check(Leftovers.clear_in(root, {}, later, false, 0).files == 0, "the pipelines stay at a usual start")
	gone = Leftovers.clear_in(root, {}, later, true, 0)
	_check(gone == {"files": 1, "bytes": Leftovers.MOST + 1, "anew": true}
		and not DirAccess.dir_exists_absolute(root + "/vulkan"), "past theirs after an update they go with their folder: %s" % gone)
	_check(_left_in(root) == ["saves/world/world.json", "settings.cfg"], "never the player's own: %s" % [_left_in(root)])
	Leftovers._erase(root, gone)


## Files of so many bytes in the folder `root`.
func _lay_out(root: String, files: Dictionary) -> void:
	for path: String in files:
		DirAccess.make_dir_recursive_absolute(root.path_join(path).get_base_dir())
		var f := FileAccess.open(root.path_join(path), FileAccess.WRITE)
		f.seek(files[path] - 1)
		f.store_8(0)
		f.close()


## The files in the folder `root` and those in it, sorted.
func _left_in(root: String, at := "") -> Array:
	var out := Array(DirAccess.get_files_at(root.path_join(at))).map(func(f: String) -> String: return at.path_join(f))
	for d in DirAccess.get_directories_at(root.path_join(at)):
		out.append_array(_left_in(root, at.path_join(d)))
	out.sort()
	return out


## A start is kept once the menu shows (StartTimes.keep), so a benchmark begun from the menu, whose world comes in a
## second scene, tells it in its report; what comes later is added to its line once.
func _test_start_kept() -> void:
	var file := FileAccess.get_file_as_string(StartTimes.FILE) if FileAccess.file_exists(StartTimes.FILE) else ""
	var was := [StartTimes.marks, StartTimes.compiled_ms, StartTimes.again, StartTimes._kept]
	StartTimes._kept = {}
	StartTimes.marks = {}
	StartTimes.begin(-1)
	StartTimes.marks = {"scene": 1000, "modules": 1500, "menu": 2000}
	var before := StartTimes.past().size()
	StartTimes.keep()
	StartTimes.keep()
	var at_menu := str(StartTimes.past()[0])
	_check(StartTimes.past().size() == mini(before + 1, StartTimes.KEEP) and "to menu 2.0 s (" in at_menu,
		"a start is kept once, when the menu shows: %s" % at_menu)
	_check(not at_menu in StartTimes.before(), "its own scene tells it as its loading, not among the earlier ones")
	StartTimes.begin(-1)
	StartTimes.marks = {"scene": 5000, "load": 6000, "world": 9000}
	StartTimes.keep_world("benchmark's world")
	StartTimes.add_to_kept("warm-up", ", warm-up 4.0 s")
	StartTimes.add_to_kept("warm-up", ", warm-up 1.0 s")
	var line := str(StartTimes.past()[0])
	_check(StartTimes.again and line == at_menu + ", benchmark's world 3.0 s, warm-up 4.0 s",
		"a world of a second scene and its warm-up are added to the start's line, once each: %s" % line)
	_check(StartTimes.before()[0] == line, "and a scene started again tells the line among the starts")
	StartTimes.rest_ms = 4000
	StartTimes.waited_ms = 2000
	var inside := StartTimes.line()
	StartTimes.waited_apart = true
	_check("the rest behind the menu 4.0, world 3.0 (wait for the rest 2.0, spawn" in inside
		and "wait for the rest 2.0, world 3.0 (spawn" in StartTimes.line(),
		"the wait for the rest of the game is a part of the world that asked for it, and apart where a window did: %s" % inside)
	StartTimes.begin(-1)
	StartTimes.marks = was[0]
	StartTimes.compiled_ms = was[1]
	StartTimes.again = was[2]
	StartTimes._kept = was[3]
	if file == "":
		DirAccess.remove_absolute(StartTimes.FILE)
	else:
		FileAccess.open(StartTimes.FILE, FileAccess.WRITE).store_string(file)


## The benchmark's report names the parts of the game's code that grew in a case whose code
## takes longer than its base's, the most first; nothing for a case no slower in its code.
func _test_bench_work_change() -> void:
	var base := {"parts": [3.0, 1.0, 2.0, 0.0, 0.0, 0.0], "work": {"sky": 0.5, "sun rays": 0.2, "chunks": 1.0}}
	var night := {"parts": [3.6, 1.0, 2.0, 0.0, 0.0, 0.0], "work": {"sky": 0.6, "sun rays": 0.2, "chunks": 1.0, "fires": 0.4}}
	_check(Benchmark._work_change(night, base) == "fires +0.4, sky +0.1",
		"the benchmark names the code that grew in a slower case: %s" % Benchmark._work_change(night, base))
	var same := {"parts": [3.1, 1.0, 2.0, 0.0, 0.0, 0.0], "work": {"sky": 0.6, "sun rays": 0.2, "chunks": 1.0}}
	_check(Benchmark._work_change(same, base) == "" and Benchmark._work_change(night, {}) == "",
		"and nothing where the code is as fast")


## A case's freezes are frames over 50 ms, or over twice its usual frame where that is longer: a phone whose every
## frame takes over 50 ms still gets its fps and parts (a Huawei's cases came out at 0 fps, 2026-12-11).
func _test_bench_freezes() -> void:
	var row := func(ms: float, biggest := "") -> Array:
		return [ms, PackedFloat32Array([ms * 0.2, 1.0, ms * 0.7, 0.0, 0.0, 0.0]), {"sky": 500.0}, 100.0, 400.0, 2000.0,
			biggest, []]
	var slow := []
	for i in 40:
		slow.append(row.call(55.0 + i % 3))
	slow.append(row.call(140.0, "chunks"))
	var r: Dictionary = Benchmark._summed(slow)
	_check(r.freezes == 1 and r.freeze_list[0][1] == "chunks" and is_equal_approx(r.freeze_at, 112.0)
		and absf(r.ms - 56.0) < 0.1 and absf(r.fps - 1000.0 / 56.0) < 0.1 and absf(r.parts[2] - 56.0 * 0.7) < 0.1
		and is_equal_approx(r.work.sky, 0.5) and is_equal_approx(r.calls, 100.0) and r.frames == 41,
		"on a slow phone a case's frames over twice its usual one are its freezes, the rest timed: %s" % [r])
	var fast := []
	for i in 60:
		fast.append(row.call(16.0))
	fast.append(row.call(60.0))
	r = Benchmark._summed(fast)
	_check(r.freezes == 1 and r.freeze_at == Benchmark.FREEZE_MS and is_equal_approx(r.ms, 16.0)
		and Benchmark._marks(r).begins_with(" · 1 freezes, 60 ms"),
		"elsewhere a frame over 50 ms is: %s" % Benchmark._marks(r))
	r = Benchmark._summed(slow)
	_check(Benchmark._marks(r).begins_with(" · 1 freezes over 112 ms, 140 ms: 140 chunks"),
		"and the report says when the line was raised: %s" % Benchmark._marks(r))
	_check(Benchmark._summed([]).fps == 0.0 and Benchmark._summed([]).frames == 0 and Benchmark._summed([]).quick == 0.0,
		"no frames, no rate")
	# A freeze's marks say what they say (their frame's PerfPanel.marks_now, cut), the tap's not: the case names it.
	var tapped: Array = row.call(88.1, "browser")
	tapped[7] = ["rest: input", "tap"]
	tapped.append_array([0.0, 0.0, {"rest: input": "85.3 of 88.1 ms", "tap": "lift bag/hand1"}])
	fast[-1] = tapped
	var said := Benchmark._marks(Benchmark._summed(fast))
	_check(said == " · 1 freezes, 88 ms: 88 browser after rest: input 85.3 of 88.1 ms, tap",
		"a freeze's line tells what its marks say: %s" % said)
	_test_bench_screen_rate()
	_test_bench_rate_fell()


## The benchmark's screen rate: the usual rate the pause menu's frames came near (a browser does not say its own: the
## phone browser of 2026-12-13 ran the menu at 90 where 60 had been taken), none where nothing caps them, the
## system's where the menu was not timed.
func _test_bench_screen_rate() -> void:
	var bench = Benchmark.new(_BenchGame.new())
	bench._results = [{"group": "places", "fps": 66.0}, {"group": "menu", "fps": 89.4}, {"group": "menu", "fps": 88.6}]
	_check(bench._screen_rate() == 90.0, "a menu at 89 a second: a 90 Hz screen")
	bench._results = [{"group": "places", "fps": 58.9}, {"group": "menu", "fps": 59.6}]
	_check(bench._screen_rate() == 60.0, "at 60: a 60 Hz screen")
	bench._results = [{"group": "places", "fps": 210.0}, {"group": "menu", "fps": 420.0}]
	_check(bench._screen_rate() == 0.0, "frames not capped (vsync off): no screen rate")
	bench._results = [{"group": "places", "fps": 66.0}]
	_check(bench._screen_rate() == maxf(DisplayServer.screen_get_refresh_rate(), 0.0),
		"no menu timed: what the system says")
	# At the screen's rate the GPU's time sets the cases apart (_by_gpu): the most changed first, within half the
	# bases' spread marked ≈, a case not timed by the GPU or as its base left out.
	var base := {"draw_gpu": 8.0}
	var bases := [base, {"draw_gpu": 9.0}]
	var others := [{"group": "graphics", "name": "a little", "draw_gpu": 8.4, "ref": base},
		{"group": "hidden", "name": "trees", "draw_gpu": 3.0, "ref": base},
		{"group": "graphics", "name": "same", "draw_gpu": 8.1, "ref": base},
		{"group": "menu", "name": "untimed", "draw_gpu": 0.0, "ref": base}]
	bench.lines = []
	bench._by_gpu(others, bases)
	var texts: Array = bench.lines.map(func(l: Array) -> String: return l[0])
	_check(texts.size() == 4 and texts[0] == "By the GPU" and bench.lines[0][1] == "strip"
		and texts[2] == "hidden · trees: GPU 3.0 ms (-5.0)" and texts[3] == "graphics · a little: GPU 8.4 ms (+0.4) ≈",
		"vsync-capped, the cases by the GPU's ms: %s" % [texts])
	_check(bench.times_gpu("vulkan", true) and bench.times_gpu("opengl3", false) and not bench.times_gpu("opengl3", true)
		and not bench.times_gpu("opengl3_angle", false), "a browser's and a phone's GL time no GPU: what they say of it is not read")
	bench.free()


## A screen gone down to fewer frames a second in the middle of a run (_rate_fell), as a phone's browser from 90 to 60 at
## case 85 of 165 (2026-12-24): the case it began at is found, the later ones are set against no more frames than it then
## showed, and nothing is told of a run whose later cases are only dear or whose screen held its rate.
func _test_bench_rate_fell() -> void:
	var bench = Benchmark.new(_BenchGame.new())
	var case_of := func(ms: float, quick: float, group := "places") -> Dictionary:
		return {"group": group, "name": "%.1f ms" % ms, "ms": ms, "fps": 1000.0 / ms, "quick": quick, "base": false, "ref": {}}
	var day: Dictionary = case_of.call(11.9, 11.0)
	var dear: Dictionary = case_of.call(24.0, 11.3)
	var begun := [day, case_of.call(11.3, 11.0, "menu"), dear]
	var lit := [17.3, 17.0, 17.6, 22.3, 16.9, 17.2].map(func(ms: float) -> Dictionary: return case_of.call(ms, 16.2))
	var night: Dictionary = case_of.call(20.7, 16.4)
	for r: Dictionary in lit:
		r.ref = day
	lit[5].ref = night
	dear.ref = day
	bench._results = begun + lit
	var fell: Dictionary = bench._rate_fell()
	_check(fell == {"at": 3, "from": 90.0, "to": 60.0, "ms": 16.9}, "the screen went from 90 to 60 at the fourth case: %s" % fell)
	bench._against_fallen(fell)
	_check(is_equal_approx(lit[0].ref.ms, 16.9) and is_equal_approx(lit[0].ref.fps, 1000.0 / 16.9) and lit[0].ref.name == day.name
		and lit[5].ref == night and dear.ref == day and day.ms == 11.9,
		"a later case is set against the 60 the screen showed, not against 84: %s" % [lit[0].ref])
	# As dear, with the first rate's frames among them: the screen held, the cases cost it.
	bench._results = begun + lit.map(func(r: Dictionary) -> Dictionary: return case_of.call(r.ms, 11.2))
	_check(bench._rate_fell().is_empty(), "later cases that are only dear are no fall")
	# Each at a time of its own, none of them a screen's.
	bench._results = begun + [21.0, 24.0, 27.0, 30.0, 34.0, 38.0].map(func(ms: float) -> Dictionary: return case_of.call(ms, ms - 1.0))
	_check(bench._rate_fell().is_empty(), "nor cases that run at no screen's rate")
	bench._results = begun + lit.slice(0, 3)
	_check(bench._rate_fell().is_empty(), "nor a few at the end")
	bench._results = [day, dear]
	_check(bench._screen_rate() > 0.0 or bench._rate_fell().is_empty(), "nor a run whose rate nothing says")
	bench.free()


## The benchmark's torch in hand at night, away from fires (BenchPlans._all): after the forest's night in the weather's
## run; each other step of «Качество теней» with it in the shadows' run, with the night and the torch it is set
## against; the torch given for nothing only when the bag has none («Бесплатные предметы» on for that one ask), put in
## the left hand alone, and the hands put back after.
func _test_bench_torch() -> void:
	var g := _BenchGame.new()
	var bench = Benchmark.new(g)
	bench._cheats = true
	var held := func(c: Dictionary) -> bool: return c.get("hold", "") == Benchmark.HELD_LIGHT
	var names := func(plan: Array) -> Array: return plan.map(func(c: Dictionary) -> String: return c.name)
	bench._kinds = ["weather"]
	var plan: Array = bench._plan()
	var at: int = names.call(plan).find("forest, night")
	var torch := plan.filter(held)
	_check(at > 0 and plan[at].anchor and torch.size() == 1 and plan[at + 1] == torch[0]
		and torch[0].name == "forest, night, torch in hand" and torch[0].hour == 0.0,
		"the weather's run times a torch in hand after the forest's night: %s" % [names.call(plan)])
	bench._kinds = ["shadows"]
	plan = bench._plan()
	torch = plan.filter(held)
	at = names.call(plan).find("forest, night, torch in hand")
	_check(torch.size() == 5 and at > 0 and plan[at - 1].name == "forest, night" and torch[0].anchor
		and torch.slice(1).all(func(c: Dictionary) -> bool:
			return c.group == "shadows" and c.hour == 0.0 and c.values.shadow_quality != 3 and c.of == "shadows"),
		"the shadows' run times each other step with it, after the night and the torch it is set against: %s"
			% [names.call(plan)])
	bench.stay = true
	for kinds: Array in [["weather"], ["shadows"], Benchmark.KINDS]:
		bench._kinds = kinds
		_check(bench._plan().filter(held).is_empty(), "but not where the player stands (the bag would keep the torch)")
	g.controls.hands[0] = "tools:stone_axe"
	g.controls.hands[1] = "tools:lantern"
	g.controls.active = 1
	var asked: bool = bench._give(Benchmark.HELD_LIGHT)
	_check(asked and g.said == [["cheats", {"free_items": true}], ["ask", Benchmark.Protocol.CRAFT_FREE, [Benchmark.HELD_LIGHT]],
		["cheats", {}]], "the torch is asked for with free items on for that ask alone: %s" % [g.said])
	bench._take(Benchmark.HELD_LIGHT)
	_check(g.controls.hands[0] == Benchmark.HELD_LIGHT and g.controls.hands[1] == "" and g.controls.active == 0,
		"and put in the left hand alone: %s %d" % [g.controls.hands, g.controls.active])
	bench._undo({"hold": Benchmark.HELD_LIGHT}, {"hold": Benchmark.HELD_LIGHT})
	bench._take(Benchmark.HELD_LIGHT)
	_check(g.controls.hands[0] == Benchmark.HELD_LIGHT and bench._saved_hands == ["tools:stone_axe", "tools:lantern", 1],
		"it stays there for the next case holding it: %s, before %s" % [g.controls.hands, bench._saved_hands])
	bench._undo({"hold": Benchmark.HELD_LIGHT})
	_check(g.controls.hands[0] == "tools:stone_axe" and g.controls.hands[1] == "tools:lantern" and g.controls.active == 1
		and bench._saved_hands.is_empty(), "the hands go back as they were: %s %d" % [g.controls.hands, g.controls.active])
	g.said.clear()
	_check(not bench._give(Benchmark.HELD_LIGHT) and g.said.is_empty(), "a torch in the bag is not asked for again")
	bench.free()


## The benchmark's runs (BenchPlans, the user's asks 2026-12-13): each case in one run alone, none timed twice when they go
## together; every run with one base, the first, in the forest where it comes into its world, the anchors its cases are set
## against timed with them, the base timed again every few cases; what «Бенчмарк» counts.
func _test_bench_kinds() -> void:
	var g := _BenchGame.new()
	var bench = Benchmark.new(g)
	bench._cheats = true
	var names := func(plan: Array) -> Array: return plan.map(func(c: Dictionary) -> String: return c.name)
	var plan_of := func(kinds: Array) -> Array:
		bench._kinds = kinds
		return bench._plan()
	var own := {}
	for k: String in Benchmark.KINDS:
		var plan: Array = plan_of.call([k])
		_check(plan[0].name == "forest, day" and plan.filter(func(c: Dictionary) -> bool: return c.get("base", false)) == [plan[0]],
			"the run %s begins with its one base: %s" % [k, names.call(plan)])
		own[k] = names.call(plan.filter(func(c: Dictionary) -> bool: return c.of == k))
	var all: Array = plan_of.call(Benchmark.KINDS)
	var seen := {}
	var twice := []
	for c: Dictionary in all:
		if seen.has(c.name):
			twice.append(c.name)
		seen[c.name] = true
	var count := 0
	for k: String in Benchmark.KINDS:
		count += own[k].size()
		for m: String in Benchmark.KINDS:
			if k < m:
				twice.append_array(own[k].filter(func(x: String) -> bool: return x in own[m]))
	_check(twice.is_empty() and own.values().all(func(o: Array) -> bool: return not o.is_empty())
		and all.filter(func(c: Dictionary) -> bool: return c.of != "").size() == count,
		"no case is in two runs, and together they time each run's cases once: %s" % [twice])
	var shadows: Array = names.call(plan_of.call(["shadows"]))
	_check(shadows.has("forest, night") and shadows.has("forest, night, torch in hand") and shadows.has("fire, night")
		and shadows.has("fire in ears, night: shadows very high") and not shadows.has("fire in ears, night: shadows low")
		and shadows.has("forest, day: shadows off") and not shadows.has("trees") and not shadows.has("rain"),
		"a run times the anchors its cases are set against, nothing else of the others': %s" % [shadows])
	var world: Array = names.call(plan_of.call(["world"]))
	_check(world == ["forest, day", "far chunks built again", "autosave", "windows opened", "map open",
		"world turned and the camera put back", "dig 10 tops", "walk 30 s through new land", "cave, torch in hand",
		"cave, 12 of its beasts"], "the world's run: %s" % [world])
	var graphics: Array = plan_of.call(["graphics"])
	var gn: Array = names.call(graphics)
	_check(gn.has("trees") and gn.has("tree shadows") and gn.has("pause menu") and gn.has("vsync off") and gn.has("town, day")
		and gn.has("grass and bushes") and graphics[gn.find("grass and bushes")].hide == ["chunks: grass", "chunks: bushes"]
		and gn.has("pixel ×3") and gn.has("pixel ×1.5") and gn.has("preset low") and gn.has("preset medium")
		and not gn.has("preset high"), "the graphics' run: %s" % [gn])
	# What only hides a part goes by turns; a smaller pixel, with land of its own to build, does not.
	var turned: Array = graphics.filter(Benchmark.Quick.by_turns)
	_check(names.call(turned) == ["trees", "tree shadows", "ground", "grass and bushes", "animals, player and effects", "pixel ×3"],
		"parts of the picture go by turns in the long runs too: %s" % [names.call(turned)])
	var weather: Array = names.call(plan_of.call(["weather"]))
	_check(["rain", "storm", "blizzard", "dense fog", "forest fire", "forest, morning", "forest, night, torch in hand"].all(
		func(n: String) -> bool: return weather.has(n)), "the weather's run: %s" % [weather])
	var water: Array = plan_of.call(["water"])
	var night: Array = water.filter(func(c: Dictionary) -> bool: return c.get("night_water", false))
	_check(night.size() == 1 and night[0].name == "water, night" and night[0].anchor
		and names.call(water).has("water hidden at night") and names.call(water).has("water effects off"),
		"the water's run times the lake by day, then at night: %s" % [names.call(water)])
	# The base timed again every few cases set against it, at its place by day.
	var agains := all.filter(func(c: Dictionary) -> bool: return c.group == "base")
	var longest := 0
	var run := 0
	for c: Dictionary in all:
		if c.get("base", false) or c.group == "base":
			run = 0
		elif c.get("anchor", false) or c.get("ref", "") == "first":
			break
		elif c.group != "world":
			run += 1
			longest = maxi(longest, run)
	_check(not agains.is_empty() and agains[0].name.begins_with("forest, day, again before ") and longest <= Benchmark.AGAIN_AFTER
		and agains.all(func(c: Dictionary) -> bool: return c.place == "forest" and c.anchor and not c.has("hour")),
		"the base is timed again every few cases: %s" % [names.call(agains)])
	var was: Array = bench._kinds
	var est: Array = Benchmark.KINDS.map(func(k: String) -> Array: return bench.estimate([k]))
	var est_all: Array = bench.estimate(Benchmark.KINDS)
	_check(est.all(func(e: Array) -> bool: return e[0] <= 24 and e[1] >= 2 and e[1] <= 4) and est_all[0] == all.size()
		and est_all[0] <= 80 and est_all[1] <= 10 and bench._kinds == was,
		"no run is longer than 4 minutes, all of them 10: %s %s" % [est, est_all])
	var r := {"work": {"world": 3.0, "chunks": 1.3, "sky": 0.5}, "parts": [8.0, 1.0, 16.3, 1.0, 0.0, 0.0],
		"draw_cpu": 4.1, "draw_gpu": 0.0}
	_check(Benchmark._budgeted(r) == " (budgeted 4.3)" and Benchmark._drawn_line(r) == " (CPU 4.1, GPU ?, waiting 12.2)"
		and Benchmark._budgeted({"work": {}}) == "" and Benchmark._drawn_line({"parts": [0, 0, 5.0]}) == "",
		"a case's code says what of it is budgeted, its drawing what the CPU and the GPU took and what waited")
	bench.free()


## The novelties' run (the user's asks 2026-12-17 and 2026-12-29): all the things left out at once and what may be held on
## there in lots; a lot that costs is parted, the things by halves down to one, the held by each, so the one that costs is found
## however many came at once; a lot that does not is left at that.
func _test_bench_lots() -> void:
	var bench = Benchmark.new(_BenchGame.new())
	var Plans := Benchmark
	bench._cheats = true
	bench._kinds = ["new"]
	var plan: Array = bench._plan()
	var kinds := {}
	for t: Array in Benchmark.BenchLand.things_of("novelties"):
		kinds[t[0]] = true
	var listed: Array = Benchmark.BenchLand.plan().novelties.things
	_check(kinds.size() == listed.size(), "every thing of the novelties' list has a place in their rows: %d of %d" % [kinds.size(), listed.size()])
	var out: Array = plan.filter(func(c: Dictionary) -> bool: return c.has("leave_out"))
	_check(out.size() == 2 and out[0].leave_out.size() == kinds.size() and out[1].hour == 0.0 and "plants:pumpkin_lantern" in out[1].leave_out
		and not "tools:sundial" in out[1].leave_out, "all of them are left out by day, their lights at night")
	_check(plan.size() == 5 + Plans.NOVELTIES.size() + Plans.NOVELTIES_NIGHT.size(), "a case a lot: %d" % plan.size())
	# Down to each single thing.
	var single := {}
	var left := [out[0]]
	while not left.is_empty():
		var c: Dictionary = left.pop_back()
		if c.leave_out.size() == 1:
			single[c.leave_out[0]] = true
		var halves: Array = Plans.split_of(c)
		_check(halves.is_empty() == (c.leave_out.size() == 1) and halves.all(func(h: Dictionary) -> bool:
			return h.of == "new" and h.place == "novelties" and h.at == "novelties, day"), "halves till one is left")
		left.append_array(halves)
	_check(single.size() == kinds.size(), "each thing is reached: %d of %d" % [single.size(), kinds.size()])
	for lots: Array in [Plans.NOVELTIES, Plans.NOVELTIES_NIGHT]:
		for lot: Array in lots:
			var c: Dictionary = plan.filter(func(x: Dictionary) -> bool: return x.name.ends_with(": " + lot[0]))[0]
			var parts: Array = Plans.split_of(c)
			_check(parts.size() == (lot[1].size() if lot[1].size() > 1 else 0) and parts.all(func(p: Dictionary) -> bool:
				return Plans.split_of(p).is_empty() and p.get("hour", 12.0) == c.get("hour", 12.0)), "the lot «%s» is parted once" % lot[0])
			for part: Array in lot[1]:
				for k: String in part[1]:
					var has: bool = c.has(k) and (not part[1][k] is Dictionary or part[1][k].keys().all(func(x: String) -> bool: return c[k].has(x)))
					_check(has, "«%s» holds %s" % [lot[0], part[0]])
	var ref := {"ms": 20.0, "yard": 0.0, "parts": [6.0, 1.0, 5.0, 2.0, 0.0, 0.0], "draw_cpu": 2.0, "draw_gpu": 8.0}
	var lot := {"parts": [1, 2]}
	var alike: Dictionary = ref.merged({"ref": ref, "ms": 21.0}, true)
	_check(not bench._tells(lot, alike) and bench._tells(lot, alike.merged({"ms": 24.0}, true))
		and bench._tells(lot, alike.merged({"draw_gpu": 12.0}, true)) and not bench._tells({}, alike.merged({"ms": 40.0}, true)),
		"a lot is looked into where the frame or the GPU takes longer with it")
	var turned: Dictionary = alike.merged({"yard": 400.0, "change": {"frame": [-3.0, 0.5], "work": [0.0, 0.1]}}, true)
	_check(bench._tells({"leave_out": ["a", "b"]}, turned) and not bench._tells({"leave_out": ["a", "b"]},
		turned.merged({"change": {"frame": [-3.0, 3.5], "work": [0.0, 0.1]}}, true)), "by turns, only where it is more than it is off")
	bench.free()


## What the benchmark keeps on the device (BenchHistory): the last quick checks and the last report; a file spoiled is none.
func _test_bench_history() -> void:
	var History := Benchmark.History
	var path := "user://test_bench_history.json"
	DirAccess.remove_absolute(path)
	_check(History.kept(path).checks.is_empty() and History.kept(path).lines.is_empty(), "nothing is kept before a run")
	var scene: String = History.SCENES[0][0]
	var check: Dictionary = History.check_of([{"scene": scene, "all_fps": 59.6}, {"scene": "", "all_fps": 9.0}], "0.6.1", 60.2)
	_check(check.fps == {scene: 60} and check.hz == 60 and check.version == "0.6.1", "a check is its scenes' frames a second: %s" % [check])
	for i in History.MOST + 2:
		History.keep([["Run %d" % i, "ink", ""]], check.merged({"version": str(i)}, true), path)
	History.keep([["Another run", "ink", ""]], {}, path)
	var kept: Dictionary = History.kept(path)
	_check(kept.checks.size() == History.MOST and kept.checks[-1].version == str(History.MOST + 1) and kept.lines[0][0] == "Another run",
		"the last checks are kept, and the last report of any run")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{\"checks\": 3, \"lines\": [1], \"at\": \"x\"}")
	f.close()
	_check(History.kept(path).checks.is_empty() and History.kept(path).lines.is_empty(), "a spoiled file is no history")
	DirAccess.remove_absolute(path)
	var at := func(fps: int, hz: int) -> Dictionary: return {"hz": hz, "fps": {scene: fps}}
	_check(History.change(at.call(80, 90), at.call(70, 90), scene) == 1 and History.change(at.call(60, 90), at.call(70, 90), scene) == -1
		and History.change(at.call(71, 90), at.call(70, 90), scene) == 0 and History.change(at.call(59, 60), at.call(85, 90), scene) == 0
		and History.change(at.call(59, 60), {}, scene) == 0, "faster and slower are told, not of screens at other rates")
	var game := _BenchGame.new()
	var bench = Benchmark.new(game)
	bench._cheats = true
	bench._kinds = [Benchmark.Quick.KIND]
	var told: Array = bench._plan().filter(func(c: Dictionary) -> bool: return c.has("scene")).map(func(c: Dictionary) -> String: return c.scene)
	_check([scene] + told == History.SCENES.map(func(x: Array) -> String: return x[0]), "the page has every scene of the quick check: %s" % [told])
	bench.free()


## The benchmark's quick check (BenchQuick, the user's ask 2026-12-26): the cases marked for it in the long runs, under
## their names, and its own, in two places, none twice; three minutes at the most, a slow device leaving out what may be
## spared and nothing else, the least telling first; none of its own in the other runs; its summary.
func _test_bench_quick() -> void:
	var Quick := Benchmark.Quick
	var bench = Benchmark.new(_BenchGame.new())
	var names := func(plan: Array) -> Array: return plan.map(func(c: Dictionary) -> String: return c.name)
	bench._cheats = true
	bench._kinds = [Quick.KIND]
	var plan: Array = bench._plan()
	_check(bench._quick() and Benchmark.short_of(["graphics"]) == "", "it goes as a short check, a detailed run does not")
	var forest := ["forest, day", "trees", "tree shadows", "pause menu", "autosave", "windows opened, the bag as it is",
		"forest, day, again before world turned and the camera put back", "world turned and the camera put back", "dig 10 tops",
		"walk 10 s through new land to the camp"]
	var camp := ["day", "day, storm", "day, blizzard", "night, torch in hand", "night, small lights hidden",
		"night, the nearest light's real shadow alone", "night, trees hidden", "night, water hidden", "night, latest things left out",
		"night, storm", "night, pixel ×3"]
	_check(names.call(plan) == forest + camp and plan.all(func(c: Dictionary) -> bool:
			return c.place == ("camp" if c.name in camp else "forest")) and plan[0].base and plan[9].to == "camp",
		"the quick check times the forest's day, a walk to the camp, its day and its night: %s" % [names.call(plan)])
	var alone: Dictionary = plan[plan.size() - 6]
	bench.game.effects.nearest_alone(true)
	bench._hide_part(alone, false)
	var many: bool = bench.game.effects.alone
	bench._hide_part(alone, true)
	many = not many and bench.game.effects.alone
	bench._undo(alone)
	bench.game.settings.values.shadow_quality = 2
	_check(many and not bench.game.effects.alone and Quick.by_turns(alone) and names.call(bench._plan()) == forest + camp.filter(
			func(n: String) -> bool: return n != alone.name),
		"the lights after the nearest lose their real shadows by turns, where they have any («высокое»)")
	bench.game.settings.values.shadow_quality = 3
	bench._cheats = false
	_check(names.call(bench._plan()) == forest + ["day"], "without cheats no weather and no night: %s" % [names.call(bench._plan())])
	bench._cheats = true
	bench._kinds = Benchmark.KINDS
	var long: Array = bench._plan()
	var shared := plan.filter(func(c: Dictionary) -> bool: return not c.of in ["", Quick.KIND])
	_check(shared.size() == 6 and shared.all(func(c: Dictionary) -> bool: return c.name in names.call(long))
		and long.all(func(c: Dictionary) -> bool: return c.of != Quick.KIND), "its cases of the long runs are theirs, none of its own is in them")
	# A device's run: [the cases left out, ms from the tap to the report], its world in play `come` ms after the tap, each
	# case taking `slow` times what a phone is counted at.
	var played := func(come: int, back: int, slow: float) -> Array:
		var gone := come
		var out := []
		for i in plan.size():
			if Quick.is_late(plan, i, gone, back):
				out.append(plan[i])
			else:
				gone += roundi(Quick.ms_of(plan[i]) * slow)
		return [out, gone + back]
	# (A version's first start in a phone's browser, the slowest there: 2026-12-26.)
	var quick: Array = played.call(17000, 10000, 1.0)
	var est: Array = bench.estimate([Quick.KIND])
	_check(quick[0].is_empty() and quick[1] <= Quick.MOST_MS and est == [plan.size(), 3] and bench._kinds == Benchmark.KINDS,
		"a phone times them all in %.0f s, «%s» minutes: %s" % [quick[1] / 1000.0, est[1], names.call(quick[0])])
	var slower: Array = played.call(30000, 17000, 1.15)
	var slow: Array = played.call(75000, 5000, 1.3)
	_check(not slower[0].is_empty() and slower[0].all(func(c: Dictionary) -> bool: return c.spare == 2) and slower[1] <= 180000
		and slow[0].size() > slower[0].size() and slow[0].all(func(c: Dictionary) -> bool: return c.get("spare", 0) > 0)
		and slow[1] <= 180000, "a slower one leaves out the least telling (%s, %d s), a slow one all it may (%s, %d s)" % [
			names.call(slower[0]), slower[1] / 1000, names.call(slow[0]), slow[1] / 1000])
	var day := {"name": "forest, day", "case": "forest, day", "scene": "the forest by day", "part": "", "ref": {}, "fps": 80.0,
		"all_fps": 78.0, "ms": 12.5, "parts": [4.0, 1.0, 5.0, 2.0, 0.5, 0.0], "speed": 1.0, "even": 10.0,
		"freeze_list": [[210.0, "drawing", ["shaders"], ["shaders 3 in 180 ms"]], [60.0, "sky", [], []]]}
	# Timed on a slower processor than the forest's day was, its own frames with the trees beside it as slow.
	var bare := {"name": "trees", "case": "hidden: trees", "scene": "", "part": "without trees", "ms": 13.0, "speed": 0.6,
		"even": 7.5, "change": {"frame": [-3.5, 0.4]}, "asks": [-2.4, 0.3], "freeze_list": [], "ref": day.merged({"ms": 16.4}, true)}
	var shade: Dictionary = bare.merged({"name": "tree shadows", "part": "without tree shadows", "change": {"frame": [-0.3, 0.4]},
		"asks": [-0.1, 0.2]}, true)
	# Too slow a device for turns enough to say how sure it is.
	var few: Dictionary = bare.merged({"part": "without small lights", "change": {"frame": [0.0, -1.0]}, "asks": [0.0, -1.0]}, true)
	var told: Array = Quick.summary([day, shade, few, bare], 410.0, [["camp: day, blizzard", 900.0, "chunks", []]], 90.0, 17200,
		[["forest", 60, 5100]]).map(func(l: Array) -> String: return l[0])
	_check(told == ["Frames a second: the forest by day 78.",
		"The processor's part of a frame (game, engine, draw) had it gone at its best speed all along, ms: the forest by day 10.0. It went at 60-100 % of that speed (the yardstick 0.41 ms at the best), the slowest in «hidden: trees».",
		"The forest by day: 12.5 ms a frame (game 4.0, engine 1.0, draw 5.0, rest 2.5); by turns without trees -3.5 ±0.4 ms (the processor's -2.4 ±0.3), without small lights -3.4 ms, without tree shadows ≈ -0.3 ±0.4 ms (the processor's ≈ -0.1 ±0.2).",
		"Stops of 150 ms or more, in a case and as one was set: 2, 1.1 s in all; the longest: 900 ms «camp: day, blizzard» (chunks), 210 ms «forest, day» (drawing after shaders 3 in 180 ms).",
		"Its world was in play 17.2 s after the tap; round the forest 60 chunks built in 5.1 s."], "its report begins with the whole in a few lines: %s" % [told])
	bench._kinds = ["graphics"]
	bench.free()


## The benchmark on a device whose processor changes its speed as it runs (BenchPace): a part hidden by turns, set against its
## own frames with it, comes out at what it costs, and so do two cases timed one after the other told as at one speed.
func _test_bench_pace() -> void:
	var Pace := Benchmark.Pace
	var turns := []
	var rows := _bench_frames(func(at: float) -> float: return 1.0 if at < 1300.0 else 0.6 if at < 2900.0 else 0.85, turns)
	var sides: Array = Pace.sides(rows, turns)
	var settling: int = rows.size() - sides[0].size() - sides[1].size()
	_check(turns.size() == Benchmark.Quick.TURNS and turns.size() % 2 == 1 and settling > 30 and sides[0].size() > 60 and sides[1].size() > 60
		and sides[0].all(func(row: Array) -> bool: return row[3] == 100) and sides[1].all(func(row: Array) -> bool: return row[3] == 200),
		"a turn's frames are told on their own side, those its picture settles in on neither: %d, %d and %d" % [
			sides[0].size(), sides[1].size(), settling])
	var jumps: Dictionary = Pace.change(rows, turns, 50.0)
	# The yardstick takes 0.4 ms at the best speed.
	var of_work: Array = jumps.work.map(func(yards: float) -> float: return yards * 0.4)
	_check(absf(jumps.frame[0] + 2.6) < jumps.frame[1] and absf(of_work[0] + 2.0) < 0.3 and of_work[1] > 0.0 and of_work[1] < 0.4,
		"what takes 2 ms of the best speed saves %.1f ±%.1f ms a frame without it as the speed jumps, %.1f ±%.1f of the work" % [
			-jumps.frame[0], jumps.frame[1], -of_work[0], of_work[1]])
	# A processor slowing down evenly as the case goes on slows both sides alike.
	var cooling := []
	var tired: Dictionary = Pace.change(_bench_frames(func(at: float) -> float: return 1.0 - at * 0.0001, cooling), cooling, 50.0)
	_check(absf(tired.frame[0] + 2.6) < 0.3 and tired.frame[1] > 0.0 and tired.frame[1] < 0.6,
		"slowing down evenly to 0.55 of its speed, it takes %.1f ±%.1f ms" % [-tired.frame[0], tired.frame[1]])
	# Half a second of a slow device within one turn (the fourth, the part shown): that turn says nothing, the others all.
	var held := []
	var slow: Dictionary = Pace.change(_bench_frames(func(at: float) -> float: return 0.5 if at >= 1500.0 and at < 2000.0 else 1.0, held), held, 50.0)
	var told := Benchmark.Quick.turns_told({"change": slow})
	_check(slow.slowed == [3] and absf(slow.frame[0] + 2.0) < 0.2 and slow.frame[1] < 0.3 and slow.turns.size() == Benchmark.Quick.TURNS
		and told.begins_with("its turns, without it first, ms: 10.") and told.count("(2") == 1 and told.count(" (") == 1,
		"a turn the device was slow in is left out: %.1f ±%.1f ms, %s" % [slow.frame[0], slow.frame[1], told])
	# The same one after the other, the processor slower the second time: the frames without the part are the longer ones.
	var first := Benchmark._summed(_bench_frames(func(_at: float) -> float: return 1.0, [], false))
	var then := Benchmark._summed(_bench_frames(func(_at: float) -> float: return 0.6, [], true))
	var least: float = Pace.best([first, then])
	var work: float = Pace.even(then, least) - Pace.even(first, least)
	_check(then.ms > first.ms + 2.0 and is_equal_approx(least, first.yard) and absf(least / then.yard - 0.6) < 0.01 and absf(work + 2.0) < 0.1,
		"told as at one speed, what a part asks is seen where the frames say the opposite: %+.1f ms a frame, %+.1f of its work" % [
			then.ms - first.ms, work])
	var took := func(us: Array) -> float: return Pace.yard(us.map(func(t: int) -> Array:
		return [16.0, null, {}, 0, 0, 0, "", [], 0.0, 0.0, {}, t]))
	var broken: float = took.call([400, 0, 400, 500, 400, 0, 500, 400, 9000, 400, 500])
	var few: Dictionary = Pace.change(rows, turns.slice(0, 2), 50.0)
	_check(is_equal_approx(broken, 437.5) and took.call([400, 400, 400]) == 0.0
		and few.frame == [0.0, -1.0] and few.work == [0.0, -1.0] and Pace.even(first.merged({"yard": 0.0}, true), least) == Pace.asked(first),
		"a yardstick broken into is left out (%.1f us), too few tell nothing" % broken)
	# A part hidden is shown for a turn by its nodes, one the game itself does not show stays so.
	var toggles := RenderToggles.new(null)
	var lamp := Node3D.new()
	var unlit := Node3D.new()
	toggles.still = true
	toggles._nodes = {lamp: true, unlit: false}
	lamp.visible = false
	unlit.visible = false
	var seen := []
	for on: bool in [false, true, false]:
		toggles.let_through(on)
		toggles._process(0.0)
		seen.append([lamp.visible, unlit.visible])
	unlit.visible = true
	toggles._process(0.0)
	toggles.let_through(true)
	seen.append([lamp.visible, unlit.visible])
	_check(seen == [[false, false], [true, false], [false, false], [true, true]], "a part hidden comes and goes by turns: %s" % [seen])
	for n: Node in [toggles, lamp, unlit]:
		n.free()


## The frames of a case by turns' time on a processor going at `speed` (of the ms since its start: a share of its best): 10
## ms of work each, 2 of them a part's, and 2 of waiting. The part goes by turns, told in `turns`, the first frames of each
## longer; or it is `hidden` all along, or shown. A frame without it draws 100 calls, one with it 200, one that settles none.
func _bench_frames(speed: Callable, turns: Array, hidden = null) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var rows := []
	var at := 0.0
	var began := 0.0
	var hide: bool = hidden != false
	if hidden == null:
		turns.append([0, true, -1])
	while at < Benchmark.Quick.TURNS * Benchmark.Quick.TURN_MS:
		if hidden == null:
			if turns[-1][2] < 0:
				if at - began >= Benchmark.Quick.TURN_HEAD_MS:
					turns[-1][2] = rows.size()
			elif at - began >= Benchmark.Quick.TURN_MS:
				hide = not hide
				turns.append([rows.size(), hide, -1])
				began = at
		var settles: bool = hidden == null and turns[-1][2] < 0
		var share: float = speed.call(at)
		var code := 8.0 / share + rng.randf_range(-0.5, 0.5)
		var part := 0.0 if hide else 2.0 / share
		var ms := code + part + (6.0 if settles else 2.0)
		rows.append([ms, PackedFloat32Array([code, 0.0, part, 0.0, ms - code - part, 0.0]), {}, 0 if settles else 100 if hide else 200,
			0, 0, "", [], part, 0.0, {}, roundi(400.0 / share * rng.randf_range(0.9, 1.1)) if hidden == null or rows.size() % 2 == 0 else 0])
		at += ms
	return rows


## The benchmark's cases by the campfire at night (Benchmark._fire_cases): the nearest light's real shadow alone, the player's
## drawn every frame, a figure walking round, a torch switched in the hand, after the other steps of «Качество теней» there in
## the whole run and in the shadows' run, never where the player stands; each put back after.
func _test_bench_fire() -> void:
	var g := _BenchGame.new()
	var bench = Benchmark.new(g)
	bench._cheats = true
	var names := func(plan: Array) -> Array: return plan.map(func(c: Dictionary) -> String: return c.name)
	var fire := ["fire, night: the nearest light's real shadow alone", "fire, night: shadows drawn every frame, as for one walking",
		"fire, night: a figure walking round", "fire, night: torch in hand switched"]
	for kinds: Array in [["shadows"], Benchmark.KINDS]:
		bench._kinds = kinds
		var plan: Array = bench._plan()
		var at: int = names.call(plan).find(fire[0])
		var alike := func(c: Dictionary) -> bool:
			return c.place == "fire" and c.hour == 0.0 and c.group == "shadows" and not c.has("anchor")
		_check(at > 0 and names.call(plan).slice(at, at + 4) == fire and plan[at - 1].name == "fire, night: shadows very high"
			and plan.slice(at, at + 4).all(alike) and plan[at].one_shadow and plan[at + 1].follow and plan[at + 2].walker
			and plan[at + 3].switch == Benchmark.HELD_LIGHT, "the campfire's night has its cases: %s" % [names.call(plan)])
	bench.stay = true
	_check(not names.call(bench._plan()).any(func(n: String) -> bool: return n.contains("night:")),
		"but not where the player stands")
	bench.stay = false
	g.effects.follow_always(true)
	bench._undo({"follow": true})
	_check(not g.effects.always, "the shadows are drawn as before after")
	bench.free()


## The benchmark's forest fire (BenchPlans._all, the user's rule: what only a device shows gets a case): in the weather's
## run alone, after its weathers, by day in the forest, only with the right to cheat; set by the cheat «wildfire» and
## put out by it once after its case (or when a run ends in it), with the time it takes in «Другое»'s count.
func _test_bench_wildfire() -> void:
	var g := _BenchGame.new()
	var bench = Benchmark.new(g)
	bench._cheats = true
	var names := func(plan: Array) -> Array: return plan.map(func(c: Dictionary) -> String: return c.name)
	var plan_of := func(kinds: Array) -> Array:
		bench._kinds = kinds
		return bench._plan()
	var weather: Array = plan_of.call(["weather"])
	var n: Array = names.call(weather)
	var fires := weather.filter(func(c: Dictionary) -> bool: return c.get("wildfire", false))
	_check(fires.size() == 1 and fires[0].name == "forest fire" and fires[0].of == "weather" and fires[0].group == "weather"
		and fires[0].place == "forest" and not fires[0].has("hour") and not fires[0].has("weather")
		and n.find("forest fire") > n.find("dense fog") and n.find("dense fog") > 0,
		"the weather's run times a forest fire after its weathers, by day in the forest: %s" % [n])
	var others: Array = names.call(plan_of.call(["shadows", "graphics", "water", "world", "new"]))
	_check(not others.has("forest fire"), "and no other run does: %s" % [others])
	var was: Array = bench.estimate(["weather"])
	bench._cheats = false
	_check(not names.call(plan_of.call(["weather"])).has("forest fire"), "nor a run without the right to cheat")
	bench._cheats = true
	var without := 0
	for c: Dictionary in weather:
		if not c.get("wildfire", false):
			without += 1
	_check(was[0] == weather.size() and was[0] == without + 1, "«Другое» counts it: %s" % [was])
	bench._fire_lit = true
	bench._undo({"wildfire": true})
	_check(g.said == [["cheats", {"wildfire": false}]] and not bench._fire_lit,
		"the fire is put out after its case: %s" % [g.said])
	g.said.clear()
	bench._undo({})
	_check(g.said.is_empty(), "once: %s" % [g.said])
	# A walk goes through everything (Body.noclip, set by _apply where the server takes cheats), off again after it;
	# the run keeps it off otherwise and puts the player's own back at its end (SAFE).
	g.settings.noclip = true
	bench._undo({"walk": true})
	_check(not g.settings.noclip and g.said == [["apply", false]] and Benchmark.SAFE.get("noclip") == false,
		"the walk through everything is off after a walk, and in the other cases: %s" % [g.said])
	bench._kinds = ["graphics"]
	bench.free()


## What each switch of a case cost (Benchmark._after): the slowest of the frames from it on, their parts and the game's
## code, against the usual frame.
func _test_bench_switches() -> void:
	var row := func(ms: float, player := 0.0) -> Array:
		return [ms, PackedFloat32Array([2.0 + player, ms - 4.0 - player, 2.0, 0.0, 0.0, 0.0]), {"player": player * 1000.0},
			100.0, 400.0, 2000.0, "", []]
	var rows := []
	for i in 20:
		rows.append(row.call(20.0))
	# Switches at frames 2 and 10: the first costs 50 ms two frames on, the second 30 ms at once; past the last
	# frames of a switch, a slow frame is not its.
	rows[4] = row.call(50.0, 6.0)
	rows[10] = row.call(30.0, 2.0)
	rows[16] = row.call(90.0)
	var a: Dictionary = Benchmark._after(rows, [2, 10])
	_check(a.count == 2 and is_equal_approx(a.ms, 40.0) and is_equal_approx(a.worst, 50.0) and is_equal_approx(a.usual, 20.0)
		and is_equal_approx(a.parts[0], 6.0) and is_equal_approx(a.work.player, 4.0),
		"each switch costs the slowest of its frames, with its parts and code: %s" % [a])
	a.what = "switches"
	var line := Benchmark._switch_line({"switches": a})
	_check(line.begins_with("After each of its 2 switches, the slowest of the next 4 frames: 40.0 ms on average")
		and line.contains("the usual frame 20.0") and line.ends_with("the game's code in it: player 4.0"),
		"and the report says so in a line: %s" % line)
	_check(Benchmark._after(rows, []).is_empty(), "no switch, no line")
	# The marks of the frames it took (PerfPanel.marks_now, the row's last): a PC's taps held the frame waiting for the
	# GPU (2026-12-13), and what went to the graphics card in those frames tells why.
	rows[4].append_array([0.0, 0.0, {"glyphs": "+12", "objects": "+60"}])
	rows[10].append_array([0.0, 0.0, {"glyphs": "+3"}])
	rows[3].append_array([0.0, 0.0, {"ui atlas": "1 in 0.4 ms"}])
	var m: Dictionary = Benchmark._after(rows, [2, 10])
	m.what = "taps"
	var with_marks := Benchmark._switch_line({"switches": m})
	_check(m.marks == {"glyphs": 2, "objects": 1} and with_marks.ends_with("; marks in them: glyphs 2, objects 1"),
		"the marks of the slowest frames are counted and told, not those of the frames passed over: %s" % with_marks)
	# A long engine's part is marked by where it went, split where the panel's own _process (the frame's last) ran.
	var perf := PerfPanel.new()
	perf._last_frame_at = 1000000
	perf._scripts_end = 1003000
	perf._draw_at = 1015000
	perf._engine_split(14.0)
	var split := perf.marks_now()
	perf._marks.clear()
	perf._scripts_end = 1012000
	perf._engine_split(14.0)
	var scripts := perf.marks_now()
	perf._marks.clear()
	perf.usual[2] = 4.0
	perf._engine_split(7.0)
	var short := perf.marks_now()
	perf._marks.clear()
	_check(split == {"engine redraws": "12.0 of 14.0 ms"} and scripts == {"engine scripts": "11.0 of 14.0 ms"}
		and short.is_empty(), "a long engine's part says where it went, a usual one nothing: %s %s %s" % [split, scripts, short])
	# A long wait between two callbacks of the page says whether its thread was at work, or the browser asked for no frame,
	# and what the GPU did then: a phone's «browser 120 ms» told nothing of it (2026-12-23).
	_check(PerfPanel._waited(120.4, 100.0, 30.0) == "the page busy 100 of 120 ms"
		and PerfPanel._waited(120.4, 8.0, 95.0) == "the page waited 112 of 120 ms, the GPU done after 95 ms"
		and PerfPanel._waited(120.4, 0.0, -1.0) == "the page waited 120 of 120 ms, the GPU done later"
		and PerfPanel._waited(40.0, 0.0, 0.0) == "the page waited 40 of 40 ms", "a long wait of the page's says what it was")
	# The memory once a minute: kept MEMORY_KEPT, through resets, in one line (off the web without the page's).
	for i in PerfPanel.MEMORY_KEPT + 2:
		perf._note_memory(60000 * (i + 1))
	perf.reset()
	var memory := perf.memory_line()
	_check(perf.memory.size() == PerfPanel.MEMORY_KEPT and memory.begins_with("Memory by minute (video MB; objects, thousands): 3:00 ")
		and memory.ends_with("32:00 %d %d" % [roundi(perf.memory[-1][3]), roundi(perf.memory[-1][4] / 1000.0)]),
		"the memory by minute keeps the last %d, told in one line: %s" % [PerfPanel.MEMORY_KEPT, memory])
	# What the engine holds now, in the words the browser's long session reads (tools/long_session.mjs, writeRow).
	perf.set_chunks(121)
	var held := RegEx.create_from_string("^chunks 121, video [\\d.]+ MB \\(textures [\\d.]+\\), objects [1-9]\\d*, nodes \\d+$")
	_check(held.search(perf.held()) != null, "F3's line tells what the engine holds: %s" % perf.held())
	# A long time between the frames (off the web) is marked by where it went: the frame's end, the input events, the
	# physics steps with the calls deferred to them, split at the first event and the first step after the drawing.
	perf._drawn_at = 2000000
	perf._input_at = 2001000
	perf._physics_at = 2003000
	perf._frame_at = 2074000
	perf.usual[5] = 0.3
	perf._rest_split(74.0)
	var deferred := perf.marks_now()
	perf._marks.clear()
	perf._physics_at = 2070000
	perf._rest_split(74.0)
	var input := perf.marks_now()
	perf._marks.clear()
	perf._input_at = 1990000
	perf._physics_at = 1990000
	perf._rest_split(74.0)
	var end := perf.marks_now()
	perf._marks.clear()
	perf._rest_split(3.0)
	var usual := perf.marks_now()
	# A frame timed by the engine's delta, its rest mostly before the stamps (the first after a scene was loaded).
	perf._frame_at = 2001100
	perf._rest_split(136.3)
	var unstamped := perf.marks_now()
	perf._marks.clear()
	_check(deferred == {"rest: physics": "71.0 of 74.0 ms"} and input == {"rest: input": "69.0 of 74.0 ms"}
		and end == {"rest: frame end": "74.0 of 74.0 ms"} and usual.is_empty() and unstamped.is_empty(),
		"a long time between the frames says where it went, a usual one or one mostly before the stamps nothing: %s %s %s %s %s"
		% [deferred, input, end, usual, unstamped])
	# A tap's handler timed (begin_handler) is a piece of its own: when it took the time, its own mark tells it with its
	# longest steps (the time in none as «other»); a quick one is not marked, and the input's time is without it.
	perf._input_at = 2001000
	perf._physics_at = 2070000
	perf._frame_at = 2074000
	perf.handled("bag tap", 2002000, 2068000, {"window": 1000, "figure": 60000, "hotbar": 500, "action name": 20})
	perf._rest_split(74.0)
	var slow_tap := perf.marks_now()
	perf._marks.clear()
	perf.handled("bag tap", 2002000, 2003000, {"window": 900})
	perf._rest_split(74.0)
	var quick_tap := perf.marks_now()
	perf._marks.clear()
	_check(slow_tap == {"bag tap": "66.0 ms: figure 60.0, other 4.5, window 1.0"}
		and quick_tap == {"rest: input": "68.0 of 74.0 ms"},
		"a tap's handler that took the time tells its steps, a quick one leaves the input's: %s %s" % [slow_tap, quick_tap])
	# Its steps are timed without the steps inside them, only while a handler is timed.
	perf.step_in("window")
	var idle: bool = perf._open_steps.is_empty()
	perf.begin_handler("bag tap")
	perf._handling_from -= 20000
	perf.step_in("window")
	perf._open_steps[-1][1] -= 10000
	perf.step_in("figure")
	perf._open_steps[-1][1] -= 6000
	perf.step_out()
	perf.step_out()
	var steps: Dictionary = perf._steps.duplicate()
	perf.end_handler()
	var told: String = perf.marks_now().get("bag tap", "")
	perf._marks.clear()
	_check(idle and steps.figure >= 6000 and steps.window >= 4000 and steps.window < 6000 and perf._handler[2] == "bag tap"
		and perf._handling == "" and told.begins_with("20.") and told.contains("figure 6.") and told.contains("window 4."),
		"a handler's steps are timed each without those inside it: %s %s" % [steps, told])
	perf.free()


## The statistics' log of freezes lets those of the paused game go first, so its menu's frames do not push out the
## game's own (the log is copied from under the pause); a freeze's line holds the marks that fit the panel unwrapped.
func _test_freezes_kept() -> void:
	var perf := PerfPanel.new()
	perf.visible = false
	perf.reset()
	var most := PerfPanel.LOG_SIZE
	var kept := func(what: String) -> int:
		return perf.freeze_log.filter(func(f: Array) -> bool: return what in f[3]).size()
	for i in most + 10:
		perf.mark(PerfPanel.PAUSE if i >= 20 and i < 50 else "mesh")
		perf.add_frame(0.06)
	var full: Array = [perf.freeze_log.size(), kept.call(PerfPanel.PAUSE), kept.call("mesh")]
	for i in 25:
		perf.mark("cells")
		perf.add_frame(0.06)
	var after: Array = [perf.freeze_log.size(), kept.call(PerfPanel.PAUSE), kept.call("mesh"), kept.call("cells")]
	_check(full == [most, 20, most - 20] and after == [most, 0, most - 25, 25],
		"a full log of freezes lets the paused game's go first, then the oldest: %s, %s" % [full, after])
	perf.free()
	var line := "Freeze " + PerfPanel.freeze_text([123.0, [["drawing", 86.0]], ["mesh", "pause", "video"]], 1)
	var theme := UiStyle.theme()
	var longest := UiStyle.text_width("0".repeat(PerfPanel.LINE), theme.get_font_size("normal_font_size", "RichTextLabel"),
		theme.get_font("normal_font", "RichTextLabel"))
	var room := PerfPanel.WIDTH - theme.get_stylebox("panel", "PanelContainer").get_minimum_size().x
	_check(line == "Freeze 123 ms: drawing 86 · mesh, pause" and longest <= room,
		"a freeze's marks end where the panel's line does: %s, %.0f px of %.0f" % [line, longest, room])
	line = PerfPanel.freeze_text([123.0, [["drawing", 86.0]], ["mesh", "video +512 KB", "between frames the page waited 90 of 99 ms"]], 1, 0)
	_check(line == "123 ms: drawing 86 · mesh, video +512 KB, between frames the page waited 90 of 99 ms",
		"the log's line has them all: %s" % line)


## The saved-worlds list says when a world was played in words.
func _test_world_ago() -> void:
	var now := "2026-12-10T12:00:00"
	var cases := {"2026-12-10T11:59:50": "[ago_now]", "2026-12-10T11:30:00": "[ago_minutes]",
		"2026-12-10T10:00:00": "[ago_hours]", "2026-12-10T03:00:00": "[ago_today]",
		"2026-12-09T23:00:00": "[ago_yesterday]", "2026-12-06T08:00:00": "[ago_days]",
		"2026-12-01T08:00:00": "[ago_last_week]", "2026-11-20T08:00:00": "[ago_weeks]",
		"2026-10-25T08:00:00": "[ago_last_month]", "2026-06-10T08:00:00": "[ago_months]",
		"2025-01-01T08:00:00": "[ago_long]"}
	for saved in cases:
		var got: String = Ago.text(saved, now)
		_check(got != "" and Lang.t(cases[saved]) != got or cases[saved] in ["[ago_now]", "[ago_today]", "[ago_yesterday]", "[ago_last_week]", "[ago_last_month]", "[ago_long]"] and got == Lang.t(cases[saved]),
			"ago %s -> %s" % [saved, got])
	_check(Ago.text("", now) == "", "no time, no words")


## «Итоги недели» tells the weeks as «Все изменения» tells changes: coming with the update, new
## since the build run before, earlier.
func _test_week_groups() -> void:
	var week := func(from: String, to: String) -> Dictionary:
		return {"from": from, "to": to, "texts": {"en": from}}
	var mine := [week.call("2026-12-07", "2026-12-13"), week.call("2026-11-30", "2026-12-06"),
		week.call("2026-11-23", "2026-11-29")]
	var latest := [week.call("2026-12-14", "2026-12-20"), mine[0]]
	var got: Array = SettingsMenu.week_groups(mine, latest, "2026-12-13T21:00:00Z", "2026-12-05T12:00:00Z")
	var groups := got.map(func(w: Dictionary) -> String: return "%s %s" % [w.from, w.group])
	_check(groups == ["2026-12-14 coming", "2026-12-07 new", "2026-11-30 new", "2026-11-23 old"],
		"weeks coming, new and earlier: %s" % [groups])
	got = SettingsMenu.week_groups(mine, [], "2026-12-13T21:00:00Z", "")
	_check(got.size() == 3 and got.all(func(w: Dictionary) -> bool: return w.group == "old"),
		"no build run before and no newer one: every week the same")


## The tips: the loading screen shows those the book keeps in «Советы», by topics open from the start; each is told
## once, has a picture that shows (an unknown name leaves an empty square) and is short enough for the loading card, as
## the lines are that stand there while the shaders are built anew.
func _test_tips() -> void:
	var topics := Content.records("guide").filter(func(r: Dictionary) -> bool: return r.section == "tips")
	_check(topics.size() > 5 and topics.all(func(r: Dictionary) -> bool: return r.opens == "start" and not r.tips.is_empty()),
		"the tips stand by topics open from the start")
	_check(topics.all(func(r: Dictionary) -> bool: return KnowledgeBook.tab_of("guide", r.id) == "tips"), "a topic's tab is that of the tips")
	_check(KnowledgeBook.tab_of("guide", "core:night") == "world", "the articles of the world stay in theirs")
	var tips := MenuLoading.tips()
	var once := {}
	for t: String in tips:
		once[t] = true
	_check(tips.size() > 100 and once.size() == tips.size(), "the loading screen has the book's tips, none twice: %d of %d" % [once.size(), tips.size()])
	var blind := []
	for r: Dictionary in Content.records("guide"):
		for t: Dictionary in [r] + r.tips:
			if not (Items.has(str(t.item)) or UiStyle.has_icon(t.icon) or t.icon in ItemIcons.UI):
				blind.append(t.description if t.description != "" else r.id)
	_check(blind.is_empty(), "every article and tip has a picture: %s" % [blind])
	var long := []
	for l: Array in Lang.LANGS:
		var words := Lang.phrases(l[0])
		for t: String in tips + [MenuLoading.ANEW_FIRST, MenuLoading.ANEW_UPDATED]:
			var lines := UiStyle.text_lines(str(words.get(t, "")), MenuLoading.WIDTH - 2 * UiStyle.WELL_PAD)
			if lines > MenuLoading.TIP_LINES:
				long.append("%s %s %d" % [l[0], t, lines])
	_check(long.is_empty(), "a tip takes at most %d lines of the loading card: %s" % [MenuLoading.TIP_LINES, long])


## The dots (Dot, kit.md «Dots»): a dot for every reason, the red one above those of the novelties, one a kind, in the
## order of their kinds; the light of a new part hides none; none on an open door (the tab shown, a button whose window
## is on the screen); «выкл» hides them all.
func _test_dots() -> void:
	var marks_were := NewsMarks.marks
	NewsMarks.marks = {"a/fix": ["fix", "2026-12-21"], "a/new": ["new", "2026-12-22"], "a/new/part": ["better", "2026-12-22"],
		"a/again": ["new", "2026-12-20"]}
	NewsMarks.all_shown = true
	var b := Button.new()
	b.size = Vector2(60, 30)
	Kit.dot(b, false)
	NewsMarks.paint(b, "none", "dot")
	_check(b.get_child_count() == 0 and Dot.shown(b).is_empty(), "nothing behind it: nothing added to a control")
	NewsMarks.paint(b, "a", "dot")
	_check(Dot.shown(b) == ["new", "better", "fix"], "new parts of the interface behind it: a dot for each kind, the more important above: %s" % [Dot.shown(b)])
	Kit.dot(b, true)
	_check(Dot.shown(b) == ["unread", "new", "better", "fix"] and b.get_child_count() == 1, "the red one above them all, in one mark")
	NewsMarks.paint(b, "a/new")
	_check(Dot.lit_in(b) == "new" and Dot.shown(b) == ["unread", "better"], "itself new it is lit, with the dots of what is behind it: %s" % [Dot.shown(b)])
	Kit.dot(b, false)
	NewsMarks.paint(b, "a/fix")
	_check(Dot.lit_in(b) == "fix" and Dot.shown(b).is_empty() and b.get_node(Dot.NODE).visible, "nothing behind it, the light alone shows")
	TabRow.light(b, true)
	_check(Dot.lit_in(b) == "fix" and b.get_node(Dot.NODE).visible, "also while it is the tab shown")
	NewsMarks.paint(b, "none")
	Kit.dot(b, true)
	_check(Dot.shown(b).is_empty() and not b.get_node(Dot.NODE).visible, "the tab shown has no dot: what is new stands on it")
	TabRow.light(b, false)
	_check(Dot.shown(b) == ["unread"] and b.get_node(Dot.NODE).visible, "left with something not seen, it has it again")
	Dot.opened(b, true)
	_check(Dot.shown(b).is_empty() and Dot.is_unread(b), "nor has the button of a window on the screen")
	Dot.opened(b, false)
	_check(Dot.shown(b) == ["unread"], "closed, it has it again")
	var plain := Button.new()
	Dot.opened(plain, true)
	_check(plain.get_child_count() == 0, "a button with nothing behind it gets no mark of its own for being open")
	Kit.dot(plain, true)
	_check(Dot.shown(plain).is_empty(), "what comes while its window is on the screen lights no dot")
	Dot.opened(plain, false)
	_check(Dot.shown(plain) == ["unread"], "and does once it closes, not seen there")
	# A column's arrow leads to the kinds out of sight: the dots of them all, one a colour.
	var arrow := Button.new()
	var bare := Button.new()
	NewsMarks.paint(plain, "a", "dot")
	Dot.gather(arrow, [b, bare, plain])
	_check(Dot.shown(arrow) == ["unread", "new", "better", "fix"], "the way to several has the dots of them all: %s" % [Dot.shown(arrow)])
	Dot.opened(plain, true)
	Dot.gather(arrow, [b, plain])
	_check(Dot.shown(arrow) == ["unread"], "but not of an open one")
	Dot.gather(arrow, [])
	_check(Dot.shown(arrow).is_empty(), "and none with nothing there")
	arrow.free()
	bare.free()
	plain.free()
	Dot.enabled = false
	Dot.renew(b)
	_check(Dot.shown(b).is_empty() and not b.get_node(Dot.NODE).visible, "«выкл» hides the red dots too")
	Dot.enabled = true
	b.free()
	# The stack stays on its control, each dot of it to be seen.
	var most := Dot.KINDS.size() + 1
	var out := []
	for w in [24.0, 28.0, 34.0, 60.0, 200.0]:
		for n in range(1, most + 1):
			if Dot.SIDE + (n - 1) * Dot.step_of(n, w) > w - 2 * Dot.INSET or Dot.step_of(n, w) < 2:
				out.append([w, n])
	_check(out.is_empty() and Dot.step_of(2, 24.0) == Dot.STEP, "a stack fits a control 24 wide and shows every dot: %s" % [out])
	# Every reason has its picture, in tones of its own from the dark to the light.
	_check(Dot.TONES.keys() == ["unread"] + Dot.KINDS.keys(), "a dot of its own for every reason: %s" % [Dot.TONES.keys()])
	_check(Dot.BEAD.size() == Dot.SIDE and Dot.BEAD.all(func(row: String) -> bool: return row.length() == Dot.SIDE), "a dot is as wide as it is tall")
	for reason: String in Dot.TONES:
		var tones: Array = Dot.TONES[reason].map(func(c: String) -> float: return Color(c).get_luminance())
		var rising := tones.duplicate()
		rising.sort()
		_check(tones.size() == Dot.TONE_LETTERS.length() and tones == rising, "the tones of %s from the outline to the shine: %s" % [reason, tones])
		var img := UiStyle.UiAtlas.image_of(Dot.bead(reason))
		_check(img.get_size() == Vector2i(Dot.SIDE, Dot.SIDE) and img.get_pixel(0, 0).a == 0.0 and img.get_pixel(4, 4).is_equal_approx(Color(Dot.TONES[reason][2])),
			"the dot of %s is round and in its colour" % reason)
	NewsMarks.all_shown = false
	NewsMarks.marks = marks_were


## The loading screen lets the world be seen once its frames are even, on a slow phone too, and not over a stop.
func _test_first_frames() -> void:
	var menu: GDScript = load("res://src/client/ui/menu/menu_loading.gd")
	var slow := PackedFloat32Array([0.062, 0.058, 0.066, 0.098, 0.052, 0.06, 0.064, 0.058, 0.07, 0.061, 0.059, 0.066])
	_check(menu.even(slow), "a slow phone's even frames are calm")
	_check(not menu.even(slow.slice(1)), "so many of them are waited for")
	slow[5] = 0.14
	_check(not menu.even(slow), "a stop among them is waited out")
	slow.fill(0.2)
	_check(not menu.even(slow), "and frames so long are still the shaders' or the world's building")


## The throbber (kit.md «Dots»): in the red dot's place on a door while what is behind it is still asked for, over the
## dots of the novelties; none where there are no dots (an open door, «выкл»). Its light runs round clockwise, once in
## all its steps.
func _test_throbber() -> void:
	var b := Button.new()
	b.size = Vector2(60, 30)
	Kit.busy(b, false)
	_check(b.get_child_count() == 0, "nothing awaited: nothing added to a control")
	Kit.busy(b, true)
	var mark: Control = b.get_node(Dot.NODE)
	var ring: Control = mark.get_child(0)
	_check(Dot.shown(b) == ["busy"] and mark.visible and ring.visible, "asked for: a throbber")
	Kit.dot(b, true)
	Dot.lead(b, ["new"])
	_check(Dot.shown(b) == ["busy", "new"] and ring.visible, "in the red dot's place, the novelties' under it: %s" % [Dot.shown(b)])
	Dot.opened(b, true)
	_check(Dot.shown(b).is_empty() and not mark.visible, "none on an open door")
	Dot.opened(b, false)
	Dot.enabled = false
	Dot.renew(b)
	_check(Dot.shown(b).is_empty() and not mark.visible, "nor with the dots off")
	Dot.enabled = true
	Kit.busy(b, false)
	_check(Dot.shown(b) == ["unread", "new"] and mark.visible and not ring.visible, "the answer here, the red dot stands there: %s" % [Dot.shown(b)])
	Kit.busy(b, true)
	_check(ring.visible and mark.get_child_count() == 1, "asked for again: the same throbber")
	b.free()
	var alone := Kit.throbber()
	_check(alone is Throbber and alone.get_combined_minimum_size() == Vector2(Dot.SIDE, Dot.SIDE), "beside words it is as large as a dot")
	alone.free()
	var img := UiStyle.UiAtlas.image_of(Throbber.strip())
	var side := Throbber.SIDE
	var steps := Throbber.TRAIL.length()
	_check(side == Dot.SIDE and img.get_size() == Vector2i(side * steps, side), "its steps lie side by side in one picture")
	var turned := 0.0
	var least := PI
	var was := 0.0
	for i in steps + 1:
		var head := Vector2.ZERO
		for y in side:
			for x in side:
				if img.get_pixel(i % steps * side + x, y).is_equal_approx(Throbber.TONES.d):
					head += Vector2(x + 0.5, y + 0.5) - Vector2.ONE * side * 0.5
		if i > 0:
			var by := wrapf(head.angle() - was, -PI, PI)
			turned += by
			least = minf(least, by)
		was = head.angle()
	_check(is_equal_approx(turned, TAU) and least > 0.0, "its light runs round once, clockwise, further at every step (%.2f, the least %.2f)" % [turned, least])


## The main options (MainOptions): the rows of a page in two, those named there under their strips and the rest under
## strips of its own; a page of none has no tab, one not named is not parted, nor is any while every option is asked for.
func _test_main_options() -> void:
	var was := MainOptions.all
	var weather := {"section": "sun_cloud", "title": "[weather]"}
	var time := {"section": "clock", "title": "[time]"}
	var land := {"section": "flag", "title": "[land]"}
	var rows := [{"note": "[a_note]", "main": true}, weather, {"note": "[a_note]"}, ["[moon]", [], Callable(), Callable()], time,
		["[season]", [], Callable(), Callable()], ["[hour]", [], Callable(), Callable()], null, land, {"action": "[clear_territory]"}]
	MainOptions.all = false
	var parts: Array = SettingsMenu.split_rows("test/world", rows)
	_check(parts[0] == [rows[0], time, rows[5]], "the main options under their strips, a strip of none left out with its notes: %s" % [parts[0]])
	_check(parts[1] == [weather, rows[2], rows[3], time, rows[6], null, land, rows[9]] and SettingsMenu.options_of(parts[1]) == 3,
		"the rest under strips of its own, its options counted: %s" % [parts[1]])
	_check(SettingsMenu.split_rows("test/world", [time, rows[5], null, rows[6], null]) == [[time, rows[5]], [time, rows[6], null]],
		"a gap parts only what has something before it")
	_check(SettingsMenu.split_rows("test/marks", rows) == [rows, []], "a page not named is main as a whole")
	_check(MainOptions.shows("test/world", "season") and not MainOptions.shows("test/world", "moon") and MainOptions.shows("person", "duel"),
		"an option stands in its place if it is a main one or its page is not named")
	_check(MainOptions.has_page("test/world") and MainOptions.has_page("test/marks") and not MainOptions.has_page("test/caves"), "a page of none has no tab")
	MainOptions.all = true
	_check(SettingsMenu.split_rows("test/world", rows) == [rows, []] and MainOptions.has_page("test/caves") and MainOptions.shows("test/world", "moon"),
		"with all of them asked for each stands in its place")
	_check(MainOptions.MAIN.values().all(func(keys: Array) -> bool: return keys.size() <= 11 and keys.all(func(k: String) -> bool: return k == MainOptions.bare(k))),
		"few to a page, their keys without brackets")
	MainOptions.all = was


## The novelty marks (NewsMarks): shown to a device that ran an older build, until seen or
## AGE_DAYS old; the way to one has a dot in its kind's colour, the part itself a light;
## «Новинки» off hides them, and «выкл» the red dots too.
func _test_news_marks() -> void:
	var today := Time.get_date_string_from_system(true)
	var old := Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) - (NewsMarks.AGE_DAYS + 2) * 86400)
	var before := Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) - 3 * 86400)
	NewsMarks.marks = {"a/b/new": ["new", today], "a/b/fix": ["fix", before], "a/c/old": ["better", old],
		"z/top": ["changed", today]}
	NewsMarks.path = "user://test_news.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(NewsMarks.path))
	var cfg := ConfigFile.new()
	cfg.set_value("news", "start", Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) - 5 * 86400))
	cfg.save(NewsMarks.path)
	NewsMarks.forget()
	_check(NewsMarks.kind("a/b/new") == "new" and NewsMarks.kind("a/b/fix") == "fix", "marks since the build run before show")
	_check(NewsMarks.kind("a/c/old") == "", "a mark older than AGE_DAYS does not")
	_check(NewsMarks.kind("x") == "", "a part not in the table has none")
	_check(NewsMarks.under("a") == ["new", "fix"] and NewsMarks.under("a/c").is_empty() and NewsMarks.under("a/b/ne").is_empty(),
		"the way has the kinds of the marks that show under it")
	_check(NewsMarks.under("a/b/new") == ["new"] and NewsMarks.under("a/b/new", false).is_empty(), "a part's own mark is asked for or not")
	var b := Button.new()
	b.size = Vector2(60, 30)
	NewsMarks.watch(b, "a/b/new")
	_check(Dot.lit_in(b) == "new" and Dot.shown(b).is_empty(), "a marked button is lit")
	var row := HBoxContainer.new()
	NewsMarks.paint(row, "a/b/fix", "fill")
	_check(row.get_meta("news") == "fix" and row.get_child_count() == 0, "a row is lit behind its parts, nothing added to its layout")
	b.pressed.emit()
	NewsMarks.forget()
	_check(NewsMarks.kind("a/b/new") == "" and NewsMarks.kind("a/b/fix") == "fix", "pressed is seen, kept in the file; the rest stays")
	NewsMarks.see("a")
	NewsMarks.forget()
	_check(NewsMarks.under("a").is_empty() and NewsMarks.under("") == ["changed"], "a tab seen sees all under it")
	_check(NewsMarks.under("a|z") == ["changed"] and NewsMarks.under("a|b").is_empty(), "a way to several parts has a dot while a mark of any of them shows")
	NewsMarks.enabled = false
	_check(NewsMarks.kind("z/top") == "" and NewsMarks.under("").is_empty(), "«Новинки» not «все»: no marks")
	NewsMarks.enabled = true
	# A page with a part folded under a strip: the strip has the dots of what is new in it, which waits there unseen; a mark
	# with no row on the page at all is seen at once.
	NewsMarks.marks = {"z/top": ["changed", today], "p/in_sight": ["new", today], "p/folded": ["fix", today], "p/not_here": ["better", today]}
	var list := ScrollContainer.new()
	var sight := ListSight.new(list)
	var strip := FoldStrip.new("sliders", "More")
	var first := HBoxContainer.new()
	first.set_meta("news_id", "p/in_sight")
	NewsMarks.lead(strip, ["p/folded"])
	NewsMarks.paint_page([first], "p", sight, ["p/folded"])
	_check(Dot.shown(strip) == ["fix"] and first.get_meta("news") == "new" and NewsMarks.under("p") == ["new", "fix"],
		"the strip leads to what is folded, a mark with no row is seen: %s" % [NewsMarks.under("p")])
	sight._seen = {"p/in_sight": true, "p/folded": true}
	NewsMarks.saw(sight, ["p/folded"])
	_check(NewsMarks.kinds(["p/in_sight", "p/folded"]) == ["new"] and sight._seen.keys() == ["p/in_sight"], "the part folded again, what was seen of it is, the page's rows wait")
	NewsMarks.saw(sight)
	NewsMarks.lead(strip, ["p/folded"])
	_check(NewsMarks.under("p").is_empty() and Dot.shown(strip).is_empty(), "the page left, they are seen too")
	for c: Node in [list, strip, first]:
		c.free()
	# A fresh install: no build before, nothing marked.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(NewsMarks.path))
	NewsMarks.forget()
	_check(NewsMarks.kind("z/top") == "", "a fresh install starts with nothing marked")
	b.free()
	row.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(NewsMarks.path))
	NewsMarks.path = NewsMarks.PATH
	NewsMarks.marks = NewsMarks.MARKS
	NewsMarks.forget()


func _test_pick_row() -> void:
	var list := PickList.new()
	var asks := TwoTap.new()
	asks.paint = PickRow.arm
	var done := [0]
	for i in 2:
		var row := PickRow.new()
		list.rows.add_child(row)
		row.write("[lists]", "", "under")
		row.add_star(i == 0, "", Callable())
		asks.guard(row.add_bin(""), func() -> void: done[0] += 1)
	var a: PickRow = list.rows.get_child(0)
	var b: PickRow = list.rows.get_child(1)
	_check(not a.bin.visible and not b.bin.visible and a.star.self_modulate.a == 1.0 and b.star.self_modulate.a < 1.0,
		"no row picked shows no trash, a star not lit is pale")
	b.light(true)
	_check(not a.bin.visible and b.bin.visible and b._name.get_theme_color("font_color") == UiStyle.ACCENT, "the one picked alone has its trash")
	var plain := b.bin.get_theme_stylebox("normal")
	b.bin.pressed.emit()
	_check(done[0] == 0 and b.bin.get_theme_stylebox("normal") != plain, "it asks in red")
	asks.disarm()
	_check(b.bin.get_theme_stylebox("normal") == plain and b.said() == "[lists]\nunder", "and stands without a frame again")
	list.free()


func _test_two_tap() -> void:
	var asks := TwoTap.new()
	var a := Kit.button("a")
	var b := Kit.button("b")
	var done := [0]
	asks.guard(a, func() -> void: done[0] += 1)
	asks.guard(b, func() -> void: done[0] += 10)
	a.pressed.emit()
	_check(done[0] == 0 and asks.armed == a, "the first tap only asks")
	b.pressed.emit()
	_check(done[0] == 0 and asks.armed == b, "a tap on another asks with that one instead")
	b.pressed.emit()
	_check(done[0] == 10 and asks.armed == null, "the second tap on the same one does it")
	# Taps by turns (the editor's «Back» and cross): a wait started for an earlier arming
	# does not put out a later one; only the latest arming's wait does.
	var timed := TwoTap.new(3.0)
	timed.ask(a)
	var first := timed._armings
	timed.ask(b)
	timed.ask(a)
	timed._expire(a, first)
	_check(timed.armed == a, "an earlier arming's wait leaves the button armed again red")
	timed._expire(a, timed._armings)
	_check(timed.armed == null, "its own wait puts it out")
	a.free()
	b.free()


func _test_choice_rows() -> void:
	var rows := ChoiceRows.new()
	var box := VBoxContainer.new()
	var v := {"a": 0, "b": -1, "c": 0, "d": 1}
	rows.add(box, "A", ["x", "y", "z"], func() -> int: return v.a, func(i: int) -> void: v.a = i, {"skip": 2})
	rows.add(box, "B", ["x", "y"], func() -> int: return v.b, func(i: int) -> void: v.b = i, {"other": "своё"})
	rows.add(box, "C", ["off", "on"], func() -> int: return v.c, func(i: int) -> void: v.c = i,
		{"works": func() -> bool: return false})
	rows.add(box, "D", ["off", "on"], func() -> int: return v.d, func(i: int) -> void: v.d = i, {"direct": true})
	rows.refresh()
	_check(rows.rows[1].label.text == "своё", "a row shows its other text when none of its values is chosen")
	_check(rows.rows[2].left.disabled and rows.rows[2].row.modulate.a < 1.0, "a row that cannot change is faded, its arrows off")
	rows.step(0, 1)
	rows.step(0, 1)
	_check(v.a == 0, "the arrows pass over the value to skip, round the ends (%d)" % v.a)
	rows.step(1, -1)
	_check(v.b == 1 and rows.rows[1].label.text == "y", "from none, left picks the last")
	rows.step(2, 1)
	_check(v.c == 0, "a row that cannot change does not")
	rows.step(3, 1)
	_check(v.d == 1, "a direct row goes straight to the last, not round")
	var stepped := [-1]
	rows.stepped.connect(func(i: int) -> void: stepped[0] = i)
	rows.set_focus(-1)
	_check(rows.focus == 3, "the focus goes round the ends")
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.physical_keycode = KEY_LEFT
	_check(rows.key(ev) and v.d == 0 and stepped[0] == 3, "left steps the row in focus and tells it")
	# The last two in a part that folds: the focus goes round the rest, and their values wait for it to open.
	rows.fold(2)
	_check(rows.rows.size() == 2 and rows.folded.size() == 2 and rows.focus == 1, "the rows of a folded part leave, the focus goes to the last of the rest: %d" % rows.focus)
	rows.set_focus(2)
	_check(rows.focus == 0, "it goes round without them")
	v.d = 1
	rows.refresh()
	rows.unfold()
	_check(rows.rows.size() == 4 and rows.folded.is_empty() and rows.rows[3].name.text == "D" and rows.rows[3].label.text == "on", "open again they are back in their places, their values as they are now")
	box.free()
	_test_switch_rows()
	_test_about_rows()


## What an option does, said under its name (the option "about"): a part of a switch's button, and as the value is where
## each has a text of its own.
func _test_about_rows() -> void:
	var rows := ChoiceRows.new()
	var box := VBoxContainer.new()
	var v := {"on": 0, "kind": 2, "dead": 0}
	rows.add(box, "On", ["[off]", "[on]"], func() -> int: return v.on, func(i: int) -> void: v.on = i, {"about": "Does this"})
	rows.add(box, "Kind", ["x", "y", "z"], func() -> int: return v.kind, func(i: int) -> void: v.kind = i,
		{"about": ["Is x", "Is y", "Is z"]})
	rows.add(box, "Dead", ["[off]", "[on]"], func() -> int: return v.dead, func(i: int) -> void: v.dead = i,
		{"about": "Does that", "works": func() -> bool: return false})
	rows.add(box, "Plain", ["x", "y"], func() -> int: return 0, func(_i: int) -> void: pass)
	rows.refresh()
	_check(rows.rows[0].words.text == "Does this" and rows.rows[1].words.text == "Is z" and rows.rows[3].words == null,
		"what an option does stands under its name, none where none is given")
	rows.step(1, 1)
	_check(v.kind == 0 and rows.rows[1].words.text == "Is x", "a text for each value follows the value")
	for i in 3:
		_check(rows.boxes()[i].is_ancestor_of(rows.rows[i].words) and rows.boxes()[i].is_ancestor_of(rows.rows[i].name),
			"a row's box holds its words with its name: a novelty mark lights both (%d)" % i)
		rows.rows[i].words.size = Vector2(100, 20)
	_tap_name(rows.rows[0].words, Vector2(10, 10), Vector2(12, 10))
	_check(v.on == 1 and rows.rows[0].switch.button_pressed, "a tap on the words under a switch's name turns it")
	_tap_name(rows.rows[0].words, Vector2(10, 10), Vector2(10, 40))
	_check(v.on == 1, "a finger dragged from them turns nothing")
	_tap_name(rows.rows[2].words, Vector2(10, 10), Vector2(10, 10))
	_check(v.dead == 0, "nor does a tap on those of a switch that cannot change")
	box.free()


## A row of only off and on is a switch; a row that stops at its ends has the arrow
## towards the end it is at off.
func _test_switch_rows() -> void:
	var rows := ChoiceRows.new()
	var box := VBoxContainer.new()
	var v := {"on": 1, "flip": 0, "vol": 0, "dead": 1}
	rows.add(box, "On", ["[off]", "[on]"], func() -> int: return v.on, func(i: int) -> void: v.on = i)
	rows.add(box, "Flip", ["[on]", "[off]"], func() -> int: return v.flip, func(i: int) -> void: v.flip = i)
	rows.add(box, "Vol", ["[off]", "50%", "100%"], func() -> int: return v.vol, func(i: int) -> void: v.vol = i, {"stop": true})
	rows.add(box, "Dead", ["[off]", "[on]"], func() -> int: return v.dead, func(i: int) -> void: v.dead = i,
		{"works": func() -> bool: return false})
	rows.refresh()
	_check(rows.rows[0].has("switch") and rows.rows[0].left == null and rows.rows[0].switch.button_pressed,
		"a row of off and on is a switch, lit when on")
	_check(rows.rows[1].switch.button_pressed and rows.rows[1].on == 0, "on first in the values is lit too")
	_check(not rows.rows[2].has("switch"), "a row of more values keeps its arrows")
	var told := [-1]
	rows.stepped.connect(func(i: int) -> void: told[0] = i)
	rows.rows[0].switch.button_pressed = false
	_check(v.on == 0 and told[0] == 0 and rows.text_of(0) == "[off]", "a tap on the switch turns the value and tells it")
	rows.step(1, 1)
	_check(v.flip == 0, "right on a switch that is on leaves it on")
	rows.step(1, -1)
	_check(v.flip == 1 and not rows.rows[1].switch.button_pressed, "left turns it off")
	rows.rows[3].switch.button_pressed = false
	_check(v.dead == 1 and rows.rows[3].switch.button_pressed and rows.rows[3].switch.disabled,
		"a switch that cannot change stays and is off for taps")
	_check(rows.rows[2].left.disabled and not rows.rows[2].right.disabled, "at the first value the left arrow of a stopping row is off")
	rows.step(2, 1)
	rows.step(2, 1)
	_check(v.vol == 2 and rows.rows[2].right.disabled and not rows.rows[2].left.disabled, "at the last the right one")
	# A tap on a switch row's name turns it too; a finger that moved (scrolled) does not.
	var name: Label = rows.rows[0].name
	name.size = Vector2(100, 20)
	_tap_name(name, Vector2(10, 10), Vector2(12, 10))
	_check(v.on == 1 and rows.rows[0].switch.button_pressed, "a tap on the name of a switch's row turns it")
	_tap_name(name, Vector2(10, 10), Vector2(10, 40))
	_check(v.on == 1, "a finger dragged from the name turns nothing")
	rows.rows[3].name.size = Vector2(100, 20)
	_tap_name(rows.rows[3].name, Vector2(10, 10), Vector2(10, 10))
	_check(v.dead == 1, "nor does a tap on the name of a switch that cannot change")
	var sw := Kit.check("A", true)
	_check(sw.button_pressed and sw.text == "A", "the kit's switch carries its name and value")
	sw.free()
	box.free()


## The kit's ScrollKeep: where lists stood, kept by page and put back once; nothing kept, nothing moves.
func _test_scroll_keep() -> void:
	var lists: Array = []
	for i in 2:
		var s := ScrollContainer.new()
		# Out of the tree nothing is laid out: the bars' room is set by hand.
		s.get_v_scroll_bar().max_value = 1000
		s.get_v_scroll_bar().page = 200
		lists.append(s)
	var keep := ScrollKeep.new()
	lists[0].scroll_vertical = 120
	lists[1].scroll_vertical = 40
	keep.keep("test", lists)
	lists[0].scroll_vertical = 0
	lists[1].scroll_vertical = 0
	_check(not keep.restore("settings", lists) and lists[0].scroll_vertical == 0, "nothing kept for a page: its lists stay")
	_check(keep.restore("test", lists) and lists[0].scroll_vertical == 120 and lists[1].scroll_vertical == 40,
		"a page kept: each of its lists back where it stood")
	lists[0].scroll_vertical = 0
	_check(not keep.restore("test", lists) and lists[0].scroll_vertical == 0, "put back once, then forgotten")
	keep.keep("a", [lists[0]])
	keep.keep("b", [lists[1]])
	keep.forget("a")
	_check(not keep.has("a") and keep.has("b"), "one page forgotten")
	keep.forget()
	_check(not keep.has("b"), "everything forgotten (the window closed)")
	for s: ScrollContainer in lists:
		s.free()


func _test_window() -> void:
	for tall in [true, false]:
		var host := Control.new()
		host.size = Vector2(300, 200)
		var w := Control.new()
		w.set_script(KitWindow)
		host.add_child(w)
		var box: VBoxContainer = w.build("Окно")
		var inside := Control.new()
		inside.custom_minimum_size = Vector2(100, 400 if tall else 20)
		box.add_child(inside)
		w.fit()
		_check(w.size == host.size, "a window covers the screen")
		if tall:
			_check(w.panel.position.y == KitWindow.MARGIN, "a panel taller than the screen stands at its top")
		else:
			_check(absf(w.panel.position.y - (host.size.y - w.panel.size.y) * 0.5) <= 1.0, "a short one stands in the middle")
		host.free()
	# Over the phone's keyboard a window moves up whole (KeysLift): in its place where it is clear of it, wholly in sight
	# where it fits, else its top or its field, never farther than the keyboard is high.
	for c: Array in [["clear", 100, 300, 200, 600, 0], ["fits", 150, 650, 300, 600, 58], ["tall, field high", 100, 900, 200, 600, 92],
			["tall, field low", 100, 900, 800, 600, 238], ["no keyboard", 100, 900, 800, 1000, 0], ["at the end", 100, 990, 980, 600, 400]]:
		var up: float = KitWindow.KeysLift.lift(Rect2(0, c[1], 300, c[2] - c[1]), Rect2(10, c[3], 200, 30), Rect2(0, 0, 300, c[4]), 1000.0)
		_check(is_equal_approx(up, c[5]), "a window over the keyboard, %s: %s up, wanted %s" % [c[0], up, c[5]])
	# A window of a set width keeps it whatever it shows (a long note, a list's bar),
	# and a text straight in its column keeps the rows' room from the frame.
	var screen := Control.new()
	screen.size = Vector2(400, 600)
	var win := Control.new()
	win.set_script(KitWindow)
	screen.add_child(win)
	var column: VBoxContainer = win.build("Окно", 6, 200.0)
	var note := Kit.note("")
	column.add_child(note)
	var rows := Kit.column(4)
	var row := Kit.button("ряд", Callable(), 150, 30)
	rows.add_child(row)
	var list := Kit.scroll(rows, false)
	column.add_child(list)
	win.fit()
	var wide: float = win.panel.size.x
	note.text = "Очень длинная надпись, которая не помещается в одну строку окна и переносится"
	win.fit()
	_check(win.panel.size.x == wide, "a long note wraps: the window keeps its width")
	_check(note.get_theme_stylebox("normal").content_margin_left == UiStyle.BAR_GAP,
		"a text in a window's column keeps the rows' room from the frame")
	var room: MarginContainer = list.get_child(0)
	var before := list.get_combined_minimum_size().x
	UiStyle.bar_room(room, true, list)
	_check(list.get_combined_minimum_size().x == before, "a list is as wide with its bar shown as without")
	UiStyle.bar_room(room, false, list)
	screen.free()


## The words' edge (WordsEdge): in a column of a panel words that begin a line stand BAR_GAP in, however deep in rows and
## columns and whenever they came; words in the middle of a line do not.
func _test_words_edge() -> void:
	var box := Kit.words_edge(Kit.column())
	var said := func(l: Control) -> Array:
		var b := l.get_theme_stylebox("normal")
		return [b.get_margin(SIDE_LEFT), b.get_margin(SIDE_RIGHT)]
	var gap := float(UiStyle.BAR_GAP)
	var line := Kit.row()
	var first := UiStyle.label("one")
	var middle := UiStyle.label("two")
	var last := UiStyle.label("three")
	for l: Label in [first, middle, last]:
		line.add_child(l)
	box.add_child(line)
	_check(said.call(first) == [gap, 0.0] and said.call(last) == [0.0, gap] and said.call(middle)[0] <= 0.0, "a line's ends keep the room")
	var halves := BoxContainer.new()
	box.add_child(halves)
	for i in 2:
		halves.add_child(Kit.column())
	var late := UiStyle.label("late")
	halves.get_child(1).add_child(late)
	_check(said.call(late) == [gap, gap], "a half of a window keeps both its sides, whatever comes later")
	var sw := Kit.check("switch")
	box.add_child(sw)
	_check(sw.get_theme_stylebox("normal").get_margin(SIDE_LEFT) == gap, "a switch's caption too")
	var listed := UiStyle.label("listed")
	box.add_child(UiStyle.inset(listed))
	_check(not listed.has_theme_stylebox_override("normal"), "an inset part has its room already")
	var rooms := func() -> Array: return [box.get_child(0, true).visible, box.get_child(-1, true).visible]
	_check(rooms.call() == [true, true], "bare words keep the room at the top and the bottom")
	var button := Kit.button("last", box.queue_redraw)
	box.add_child(button)
	_check(rooms.call() == [true, false], "a button at the bottom stands on the pad")
	button.visible = false
	_check(rooms.call() == [true, true], "and the words over it have the room once it is hidden")
	# A row filled after it was added, a list and a page in it that end the panel, an empty row.
	var row := Kit.row()
	box.add_child(row)
	row.add_child(Kit.button("filled later", box.queue_redraw))
	Kit.words_ends(box)
	_check(rooms.call() == [true, false], "a button put later into a row at the bottom stands on the pad")
	row.visible = false
	var page := Kit.column(4)
	page.add_child(Kit.button("row", box.queue_redraw))
	page.add_child(UiStyle.label("the list's last words"))
	_check(PageEnd.lacks(page) == 6.0, "a page not shown yet tells the room it is to get")
	box.add_child(Kit.scroll(page))
	_check(rooms.call() == [true, false] and page.get_child(-1, true).visible and page.get_child(-1, true).custom_minimum_size.y == 2.0
		and PageEnd.lacks(page) == 0.0, "a list at the bottom has the room under its own last words")
	page.add_child(Kit.button("last of the list", box.queue_redraw))
	Kit.words_ends(box)
	_check(not page.get_child(-1, true).visible, "and none under a button")
	box.free()


## A phone with a large interface has fewer UI pixels across than a window takes (300 and 240 of 383 on
## 1200 px): what does not fit is drawn smaller, by whole screen pixels where that costs little.
func _test_large_interface() -> void:
	_check(Kit.shrink(383.0, 383.0) == 1.0, "what fits is drawn as it is")
	_check(is_equal_approx(Kit.shrink(383.0, 300.0, 2.0), 300.0 / 383.0), "whole pixels not taken where they cost too much")
	for size in [2, 3, 4]:
		var up: float = 3.0 * Hud.UI_SIZES[size]
		for px: Vector2 in [Vector2(1200, 2608), Vector2(2608, 1200)]:
			var screen := (px / up).floor()
			var k := InventoryWindow.fit_scale(screen, up)
			_check(is_equal_approx(k * up, 3.0), "the bag is drawn as large as at the usual size on %s: %.2f" % [screen, k * up])
	_check(InventoryWindow.fit_scale(Vector2(640, 360), 3.0) == 1.0, "a computer's screen holds the bag as it is")
	# Its lower windows (a browser's on 1080 px, a small laptop's): two screen pixels of three.
	for screen: Vector2 in [Vector2(640, 313), Vector2(455, 256), Vector2(426, 240)]:
		_check(is_equal_approx(InventoryWindow.fit_scale(screen, 3.0) * 3.0, 2.0),
			"the bag drawn in whole pixels on a low window %s: %.2f" % [screen, InventoryWindow.fit_scale(screen, 3.0) * 3.0])
	# A window of the kit: laid out for a screen as much larger, inside the real one.
	for full in [false, true]:
		var host := Control.new()
		host.size = Vector2(239, 520)
		var w := Control.new()
		w.set_script(KitWindow)
		w.full = full
		host.add_child(w)
		w.build("Окно", 6, 0.0 if full else float(Kit.WIDTH))
		w.fit()
		var ends: float = w.panel.position.x + w.panel.size.x * w.panel.scale.x
		_check(w.drawn < 1.0 and is_equal_approx(w.panel.scale.x, w.drawn) and w.panel.size.x >= Kit.WIDTH and w.panel.position.x >= 0.0 and ends <= 239.0,
			"a window keeps its width and stays on a narrow screen: ends at %.1f, drawn %.2f" % [ends, w.drawn])
		_check(not full or absf(w.panel.size.y * w.drawn - 520.0 * Kit.WINDOW_SHARE) < 2.0,
			"a whole window takes its share of the screen's height: %.0f" % (w.panel.size.y * w.drawn))
		host.size = Vector2(400, 869)
		w.fit()
		_check(w.drawn == 1.0 and w.panel.scale == Vector2.ONE, "as large as the kit draws it on a wider one")
		host.free()


## The buttons along the top: in one line, or in two with the bag and the menu in the first.
func _test_button_lines() -> void:
	var row := ButtonLines.new()
	var buttons: Array[Control] = []
	for i in 6:
		var b := Control.new()
		b.custom_minimum_size = Vector2(36, 36)
		b.visible = i > 1
		row.add(b)
		buttons.append(b)
	var lines := func() -> Array:
		return buttons.map(func(b: Control) -> int: return b.get_parent().get_index())
	row.fit(200.0)
	_check(lines.call() == [0, 0, 0, 0, 0, 0], "one line where it has the room")
	row.fit(110.0)
	_check(lines.call().slice(2) == [1, 1, 0, 0], "the chat's buttons under the bag and the menu: %s" % [lines.call()])
	for i in 2:
		buttons[2 + i].visible = false
	row.fit(110.0)
	_check(lines.call().slice(4) == [0, 0] and not row.get_child(1).visible, "no empty line left")
	row.fit(400.0)
	_check(buttons.map(func(b: Control) -> int: return b.get_index()) == [0, 1, 2, 3, 4, 5], "one line again, in their order")
	row.free()


## A button of two lines (a world, a server) has a label's room between them: the pixel font has none of its own, and
## the letters of one line stood on the next.
func _test_two_lines() -> void:
	var t := UiStyle.theme()
	var gap: int = t.get_constant("line_spacing", "Button")
	_check(gap > 0 and gap == t.get_constant("line_spacing", "Label"), "room between a button's lines: %d" % gap)


func _test_strip() -> void:
	var strip := SlotStrip.new()
	var moved := [0]
	strip.scrolled.connect(func() -> void: moved[0] += 1)
	strip.set_counts(8, 8)
	_check(not strip.prev.visible, "a strip whose things all fit has no arrows")
	strip.set_counts(8, 3)
	_check(strip.prev.visible and strip.prev.disabled and not strip.next.disabled, "else arrows, the first one off")
	for i in 9:
		strip.next.pressed.emit()
	_check(strip.first == 5 and strip.next.disabled and moved[0] == 5 and strip.is_shown(7) and not strip.is_shown(4),
		"the arrows move a cell at a time and stop at the end (first %d)" % strip.first)
	strip.set_counts(4, 3)
	_check(strip.first == 1, "fewer things keep the first in range")
	_check(SlotStrip.fitting(8 * 44.0, 8, 8) == 8 and SlotStrip.fitting(200.0, 8, 4) == 3,
		"as many cells as fit: all of them, or between the arrows")
	strip.free()


## A row of small buttons (the craft tab's dyes): as many as fit the width it is given, never
## more width than that; the rest paged by arrows a button at a time, stopping at the ends.
func _test_scroll_row() -> void:
	var row := ScrollRow.new(20, 4)
	for i in 13:
		var cell := Button.new()
		cell.custom_minimum_size = Vector2(20, 20)
		row.box.add_child(cell)
	row.size = Vector2(13 * 24 - 4, 20)
	row.refresh()
	_check(row.shown == 13 and not row.scrolls(), "all fit: no arrows")
	row.size = Vector2(200, 20)
	row.refresh()
	_check(row.scrolls() and row.shown == 7 and row.prev.disabled and not row.next.disabled,
		"fewer fit: the arrows, as many between them as fit (%d), the first one off" % row.shown)
	_check(row.get_combined_minimum_size().x <= 200.0, "the row asks no more width than it has")
	for i in 20:
		row.next.pressed.emit()
	_check(row.first == 6 and row.next.disabled and row.box.get_child(12).visible and not row.box.get_child(5).visible,
		"the arrows move a button at a time and stop at the end (first %d)" % row.first)
	row.reveal(0)
	_check(row.first == 0 and row.box.get_child(0).visible, "a button revealed comes into view")
	row.box.get_child(12).set_meta("hidden", true)
	row.reveal(11)
	_check(row.first == 5 and not row.box.get_child(12).visible, "a hidden one is out of the count")
	# A button that asks more than the side (the dye ticked): the line still fits the row.
	(row.box.get_child(8) as Control).custom_minimum_size.x = 26
	var over := 0.0
	for k in 13:
		row.reveal(k)
		var used := 2.0 * (row.prev.get_combined_minimum_size().x + 4.0) - 4.0 if row.scrolls() else -4.0
		for c: Control in row.box.get_children():
			if c.visible:
				used += c.custom_minimum_size.x + 4.0
		over = maxf(over, used - row.size.x)
	_check(over <= 0.0, "with a wider button the buttons and arrows never pass the row's end (%.0f px over)" % over)
	row.free()


## The strip at a cell's foot: of what it shows (water, a used tool, how full a bag is, food),
## none for the rest, coloured by its kind's three colours as it runs down.
func _test_cell_strips() -> void:
	var inv := Inventory.new()
	var axe := "tools:stone_axe"
	var lasts: int = Items.get_item(axe).get("durability", 0)
	inv.slots[0] = Inventory.stack(axe, 1)
	inv.slots[1] = Inventory.stack(axe, 1, roundi(lasts * 0.25))
	inv.slots[2] = Inventory.stack("animals:roasted_meat", 2, roundi(Inventory.ROTTEN * 0.5))
	inv.slots[3] = Inventory.stack("tools:waterskin_full", 1, 15)
	inv.slots[4] = Inventory.stack("tools:wicker_bag", 1, 0, {"slots": [["resources:stone", 1], null, null, null]})
	inv.slots[5] = Inventory.stack("resources:stone", 3)
	_check(inv.durability_left(0) < 0.0 and is_equal_approx(inv.durability_left(1), 0.75),
		"a tool not used yet shows no strip, a used one what is left: %.2f" % inv.durability_left(1))
	_check(is_equal_approx(inv.durability_left_of(axe), 0.75), "in the hand, the one that wears next")
	var cell := HotbarSlot.new()
	var kinds := [HotbarSlot.STRIP_TOOL, HotbarSlot.STRIP_FOOD, HotbarSlot.STRIP_WATER, HotbarSlot.STRIP_BAG]
	for i in kinds.size():
		cell.strip_of(inv, i + 1)
		_check(cell.strip == kinds[i] and cell.fill > 0.0 and cell.fill < 1.0, "cell %d shows a strip of kind %d: %d, %.2f"
			% [i + 1, kinds[i], cell.strip, cell.fill])
	cell.strip_of(inv, 5)
	_check(cell.fill < 0.0, "a stone has no strip")
	cell.strip_of(inv, 0)
	_check(cell.fill < 0.0, "nor does a new tool")
	# What a whetstone has ground off stays at the strip's end, the rest is what is left; on a tool worn no more too.
	inv.slots[6] = Inventory.stack(axe, 1, roundi(lasts * 0.25), null, Inventory.NORMAL, Marks.join(axe, "", "", roundi(lasts * 0.5)))
	cell.strip_of(inv, 6)
	_check(is_equal_approx(cell.fill, 0.25) and is_equal_approx(cell.ground, 0.5), "half ground off, a quarter worn: %.2f, %.2f" % [cell.fill, cell.ground])
	inv.mend(6)
	cell.strip_of(inv, 6)
	_check(cell.fill < 0.0 and cell.ground == 0.0, "mended at a workbench, it shows none")
	inv.slots[6] = Inventory.stack(axe, 1, 0, null, Inventory.NORMAL, Marks.join(axe, "", "", roundi(lasts * 0.5)))
	cell.strip_of(inv, 6)
	_check(is_equal_approx(cell.fill, 0.5) and is_equal_approx(cell.ground, 0.5), "just sharpened, it shows a strip all the same")
	cell.strip_of(inv, 3)
	_check(cell.ground == 0.0, "the next thing in the cell has none of it")
	for k in HotbarSlot.STRIPS.size():
		var c: Array = HotbarSlot.STRIPS[k]
		_check(HotbarSlot.strip_color(k, 1.0) == c[0] and HotbarSlot.strip_color(k, 0.5) == c[1]
			and HotbarSlot.strip_color(k, 0.0) == c[2], "kind %d runs from its full colour by the half's to the empty one" % k)
	cell.free()


## The facts of a tool sharpened with a whetstone: the strokes left of those it has now, and beside them what is ground off;
## the whetstone's own wear is told in sharpenings.
func _test_ground_chips() -> void:
	var axe := "tools:stone_axe"
	var d: int = Items.get_item(axe).durability
	var chips := func(id: String, worn: int, ground: int) -> Array:
		return FactChips.item_groups(id, 1, worn, -1.0, 1.0, -1.0, -1, Inventory.NORMAL, "", ground).filter(
			func(g: Array) -> bool: return g[0] == "[durability]")[0][1]
	var shown: Array = chips.call(axe, 100, 60)
	_check(shown.size() == 2 and shown[0][1] == "%d/%d" % [d - 160, d - 60] and shown[1][1] == "-60", "a ground axe: %s" % [shown.map(func(c: Array) -> String: return c[1])])
	shown = chips.call(axe, 100, 0)
	_check(shown.size() == 1 and shown[0][1] == "%d/%d" % [d - 100, d], "one never sharpened: %s" % [shown.map(func(c: Array) -> String: return c[1])])
	_check(chips.call("tools:whetstone", 3, 0)[0][3] != shown[0][3], "a whetstone's uses are not called strokes")


## The craft queue's counts, in narrow digits, stay inside their small cells' frames, whatever a recipe makes at once and
## however many are queued (user, 2026-12-22).
func _test_narrow_digits() -> void:
	for ch: String in "×0123456789":
		var rows: Array = NarrowDigits.PIXELS.get(ch, [])
		_check(rows.size() == NarrowDigits.HEIGHT and rows.all(func(r: String) -> bool: return r.length() == rows[0].length()),
			"«%s» is drawn, in rows of one width: %s" % [ch, rows])
	var room := CraftPanel.JOB_SLOT - HotbarSlot.NUMBER_ROOM
	var wide := []
	for r: Dictionary in Crafting.RECIPES:
		var most := NarrowDigits.fitted("×%d" % (int(r.count) * CraftPanel.MOST), room)
		if NarrowDigits.width(most) > room:
			wide.append("%s %s" % [r.id, most])
	_check(wide.is_empty(), "a full queue of any recipe says its count inside the cell: %s" % [wide])
	_check(NarrowDigits.fitted("×200", room) == "×200" and NarrowDigits.fitted("×888", room) == "×888"
		and NarrowDigits.fitted("×1600", room) == "1600", "a count of three digits keeps its «×», a longer one goes without it")


## A tool about to break blinks once at each stroke (HotbarSlot.blink), steadily at strokes faster than a blink;
## mended or gone from the cell, it stops at once. Which tool that is: Hud._blink_worn (save_test).
func _test_strip_blinks() -> void:
	var cell := HotbarSlot.new()
	cell.fill = 0.08
	var seen := _blinks(cell, 10.0, 0.5)
	var red := HotbarSlot.BLINK * 16.0
	_check(seen[0] == 20 and seen[1] >= 20 * int(red) and seen[1] <= 20 * ceili(red),
		"a stroke every half a second for 10 s: a blink at each, red for %.1f s (%s)" % [HotbarSlot.BLINK, seen])
	seen = _blinks(cell, 5.0, INF)
	_check(seen == [0, 0] and not cell.is_processing(), "none once the work stops, and the cell takes no step a frame: %s" % [seen])
	seen = _blinks(cell, 6.0, 0.125)
	_check(seen[0] >= 14 and seen[0] <= 18, "eight strokes a second for 6 s: not one glow, up to three blinks a second: %s" % [seen])
	seen = _blinks(cell, 5.0, INF)
	_check(seen[0] <= 1 and not cell.is_processing(), "the last of them blinks yet, and that is all: %s" % [seen])
	cell.blink(0.25)
	seen = [_blinks(cell, 0.1875, INF), _blinks(cell, 1.0, INF)]
	_check(seen[0][0] == 0 and seen[1][0] == 1, "a blow that lands in a quarter of a second blinks then: %s" % [seen])
	for other: float in [0.5, -1.0]:
		cell.fill = 0.08
		seen = _blinks(cell, 0.125, 1.0)
		_check(seen[0] == 1 and cell._lit, "red just after a stroke")
		cell.fill = other
		_check(not cell._lit and not cell.is_processing(), "with %.1f of a tool in the cell it stops at once" % other)
	cell.free()


## `cell` led for `seconds` in steps of a sixteenth of one, with a stroke of its tool at the start and every `every`
## seconds (INF: none at all): how many times its strip turned red, and how many steps it was red.
func _blinks(cell: HotbarSlot, seconds: float, every: float) -> Array:
	var out := [0, 0]
	for k in int(seconds * 16.0):
		if every < INF and fmod(k / 16.0, every) == 0.0:
			cell.blink()
		var was: bool = cell._lit
		cell._process(1.0 / 16.0)
		out[0] += int(cell._lit and not was)
		out[1] += int(cell._lit)
	return out


## The choice from the bag of a need's tile: a tap eats the food that spoils soonest, drinks from the vessel
## of water; a hold lists all the food, the stalest first.
func _test_quick_choice() -> void:
	var inv := Inventory.new()
	inv.slots[0] = Inventory.stack("animals:roasted_meat", 3)
	inv.slots[1] = Inventory.stack("plants:apple", 2)
	inv.slots[2] = Inventory.stack("plants:raspberry", 5, roundi(Inventory.ROTTEN * 0.6))
	inv.slots[3] = Inventory.stack("tools:stone_axe", 1)
	_check(QuickNeeds.best_food(inv) == 2, "a tap eats the food nearest to spoiling")
	_check(QuickNeeds.best_drink(inv) == -1, "nothing to drink")
	var listed := QuickNeeds.choices(inv, false)
	_check(listed.size() == 3 and listed[0] == 2 and not listed.has(3), "the hold lists the food, the stalest first, no tool")
	inv.slots[4] = Inventory.stack("tools:waterskin_full", 1)
	_check(QuickNeeds.best_drink(inv) == 4 and QuickNeeds.choices(inv, true) == [4], "drinks from the waterskin")


## What a held hand offers (HandTools). The tools: what works what is in front first, then bare hands, the best of each
## class, lights; the hand's worse tool still among them. The weapons apart: the best of each class, the hand's worse one
## beside it, and how much of what they shoot is in the bag.
func _test_hand_tools() -> void:
	var inv := Inventory.new()
	inv.slots[0] = Inventory.stack("tools:stone_axe", 1)
	inv.slots[1] = Inventory.stack("tools:iron_axe", 1)
	inv.slots[2] = Inventory.stack("tools:copper_pickaxe", 1)
	inv.slots[3] = Inventory.stack("tools:torch", 2)
	inv.slots[4] = Inventory.stack("plants:raspberry", 5)
	var ids := HandTools.tools(inv, "", ["pickaxe"])
	_check(ids == ["tools:copper_pickaxe", "", "tools:iron_axe", "tools:torch"],
		"the tool for what is in front, hands, the best axe, the torch; no food: %s" % [ids])
	_check(HandTools.weapons(inv, "tools:iron_axe") == [], "no weapon in the bag, none offered")
	ids = HandTools.tools(inv, "tools:stone_axe", [])
	_check(ids[0] == "" and ids.has("tools:stone_axe") and ids.has("tools:iron_axe"), "the held worse axe is listed: %s" % [ids])
	inv.slots[13] = Inventory.stack("tools:wooden_bow", 1)
	inv.slots[14] = Inventory.stack("tools:iron_sword", 1)
	inv.slots[15] = Inventory.stack("tools:bronze_sword", 1)
	_check(HandTools.tools(inv, "tools:bronze_sword", []) == ["", "tools:iron_axe", "tools:copper_pickaxe", "tools:torch"],
		"no weapon among the tools, not even the one in the hand: %s" % [HandTools.tools(inv, "tools:bronze_sword", [])])
	var arms := HandTools.weapons(inv, "")
	_check(arms.size() == 2 and arms.has("tools:iron_sword") and arms.has("tools:wooden_bow"), "the best sword and the bow: %s" % [arms])
	arms = HandTools.weapons(inv, "tools:bronze_sword")
	_check(arms.size() == 3 and arms.find("tools:bronze_sword") == arms.find("tools:iron_sword") + 1,
		"the held worse sword after the best one: %s" % [arms])
	var arrows := HandTools.ammo_of(inv, "tools:wooden_bow")
	_check(arrows.size() == 1 and arrows[0][1] == "[no_n2]" and arrows[0][2], "a bow without arrows says so: %s" % [arrows])
	inv.slots[4] = Inventory.stack(Items.get_item("tools:wooden_bow").ammo, 7)
	arrows = HandTools.ammo_of(inv, "tools:wooden_bow")
	_check(arrows[0][1] == "7" and not arrows[0][2], "with arrows how many: %s" % [arrows])
	_check(HandTools.ammo_of(inv, "tools:iron_sword") == [] and HandTools.ammo_of(inv, "") == [], "a sword and bare hands shoot nothing")
	for i in 8:
		inv.slots[5 + i] = Inventory.stack(["tools:pipe", "tools:drum", "tools:gusli", "tools:fishing_rod", "tools:flint_knife",
			"tools:wooden_shovel", "tools:kite", "tools:lantern"][i], 1)
	ids = HandTools.tools(inv, "tools:stone_axe", [])
	_check(ids.size() == HandTools.LIST_ROWS and ids.has("tools:stone_axe"), "at most LIST_ROWS, the held one kept: %s" % [ids])


## What a slot of the body offers (WearList.choices): the things of the bag for it and the one worn, the warmest first (for
## the back the most slots), things alike once, dyed ones apart; a bag lying in the slots of the one on the back is not
## offered, as it cannot be put on from there.
func _test_wear_choices() -> void:
	var inv := Inventory.new()
	var of := func(k: String) -> Array: return WearList.choices(inv, k).map(func(s: Array) -> String: return s[0])
	_check(WearList.choices(inv, "body") == [], "nothing worn and nothing to wear, nothing offered")
	inv.put_on(Inventory.stack("tools:linen_shirt", 1))
	inv.slots[0] = Inventory.stack("tools:linen_shirt", 1)
	inv.slots[1] = Inventory.stack("tools:fur_coat", 1)
	inv.slots[2] = Inventory.stack("animals:wool_sweater", 1)
	inv.slots[3] = Inventory.stack("animals:wool_sweater", 1)
	inv.slots[4] = Inventory.stack("tools:leather_hat", 1)
	inv.slots[5] = Inventory.stack("tools:iron_axe", 1)
	_check(of.call("body") == ["tools:fur_coat", "animals:wool_sweater", "tools:linen_shirt"],
		"the coat, the sweater once, the shirt worn; no hat and no axe: %s" % [of.call("body")])
	_check(of.call("head") == ["tools:leather_hat"] and of.call("feet") == [], "the hat for the head, nothing for the feet")
	inv.slots[6] = Inventory.stack("animals:wool_sweater", 1, 0, null, Inventory.NORMAL, "plants:dye_teal")
	_check(of.call("body").count("animals:wool_sweater") == 2, "a dyed one is a row of its own: %s" % [of.call("body")])
	inv.slots[7] = Inventory.stack("tools:wicker_bag", 1)
	inv.slots[8] = Inventory.stack("tools:canvas_backpack", 1)
	_check(of.call("back") == ["tools:canvas_backpack", "tools:wicker_bag"], "the bag with the most slots first: %s" % [of.call("back")])
	inv.put_on(Inventory.stack("tools:leather_bag", 1))
	inv.slots[7] = null
	inv.slots[inv.base + 1] = Inventory.stack("tools:wicker_bag", 1)
	_check(of.call("back") == ["tools:canvas_backpack", "tools:leather_bag"],
		"the one worn among them, the one lying in it not: %s" % [of.call("back")])


## The list a held button opens (HoldList): rows of one height, the row under the finger lit
## and only it, a hover or a press lights a row too, a tap sends its value.
func _test_hold_list() -> void:
	var list := HoldList.new()
	for v in ["a", "b", "c"]:
		list.add_row(null, v, v, v == "b")
	var rows := list.rows
	_check(rows.size() == 3 and rows[0][0].custom_minimum_size.y == HoldList.ROW_HEIGHT, "three rows of one height")
	_check(rows[1][0].get_theme_color("font_color") == UiStyle.ACCENT, "the current row's name is amber")
	list.light_row(2)
	_check(list.lit == 2 and rows[2][0].get_theme_stylebox("normal") is not StyleBoxEmpty
		and rows[0][0].get_theme_stylebox("normal") is StyleBoxEmpty, "only the row under the finger has the lit frame")
	list.light_row(-1)
	_check(list.lit == -1 and rows[2][0].get_theme_stylebox("normal") is StyleBoxEmpty, "off the rows none is lit")
	_check(rows[0][0].get_theme_stylebox("pressed") is not StyleBoxEmpty and rows[0][0].get_theme_stylebox("hover") is not StyleBoxEmpty,
		"a pressed or hovered row is lit too")
	var got := []
	list.picked.connect(got.append)
	rows[0][0].pressed.emit()
	_check(got == ["a"], "a tap on a row sends its value")
	list.free()


## The menu of a hold (HoldMenu's list): its head is no row, a row that cannot be done now is off; and the one ring of a press.
func _test_hold_menu() -> void:
	var list := HoldList.new()
	list.add_head("chest", "Chest", "2 of 16")
	list.add_row(null, "Open", "tap", true)
	list.add_row(null, "Spread", "spread")
	list.bar_row(1)
	_check(list.rows.size() == 2 and list.head_line.text == "2 of 16", "the head is no row, its line of facts is kept to be written anew")
	_check(not list.rows[0][0].disabled and list.rows[1][0].disabled, "only what can be done now is pressed")
	list.free()
	_check(Press.share_of(Press.RING_MS - 1) < 0.0 and Press.share_of(Press.RING_MS) == 0.0 and Press.share_of(Press.HOLD_MS) == 1.0,
		"the ring shows after a moment and is full as the menu opens")
	var who := RefCounted.new()
	var other := RefCounted.new()
	Press.begin(who, Vector2(5, 5))
	Press.move(other, Vector2(9, 9))
	Press.end(other)
	_check(Press.waiting() and Press.at() == Vector2(5, 5), "another's press ends no ring")
	Press.end(who)
	_check(not Press.waiting() and Press.share() < 0.0, "the lift ends it")


## A button with a list under a hold (HoldButton): a tap is `tapped`, a finger that rests opens the list and hands it on,
## one that slides away does neither, and the end of a hold is no tap.
func _test_hold_button() -> void:
	var layer := Control.new()
	layer.size = Vector2(300, 300)
	var b := HoldButton.new(null, "tip")
	b.layer = layer
	b.rows = func() -> Array: return [[null, "one"], [null, "all"]]
	b.position = Vector2(290, 200)
	b.size = Vector2(30, 30)
	layer.add_child(b)
	var said := []
	b.tapped.connect(func() -> void: said.append("tap"))
	b.chosen.connect(said.append)
	var press := InputEventScreenTouch.new()
	press.index = 1
	press.pressed = true
	press.position = Vector2(15, 15)
	b._gui_input(press)
	b._process(0.0)
	_check(b.list == null and b._finger == 1, "a finger just put down opens nothing yet")
	b._finger = -1
	b.pressed.emit()
	_check(said == ["tap"], "lifted soon, it is a tap")
	b._gui_input(press)
	b._down_ms -= HoldButton.HOLD_MS
	b._process(0.0)
	_check(b.list != null and b.list.rows.size() == 2 and b.list.finger == 1 and b.list.get_parent() == layer,
		"resting on it a moment, it opens the list and hands the finger to it")
	_check(b.list.position.y + b.list.size.y <= b.position.y and b.list.position.x + b.list.size.x <= layer.size.x,
		"the list stands over the button and within the layer: %s, %s" % [b.list.position, b.list.size])
	b.pressed.emit()
	_check(said == ["tap"], "the end of a hold is no tap")
	b.list.picked.emit(1)
	_check(said == ["tap", 1] and b.list == null, "a row picked is told by its number, the list shut")
	b._gui_input(press)
	var slide := InputEventScreenDrag.new()
	slide.index = 1
	slide.position = Vector2(15, 60)
	b._gui_input(slide)
	b._down_ms -= HoldButton.HOLD_MS
	b._process(0.0)
	_check(b.list == null, "a finger that slid away opens nothing")
	b.rows = func() -> Array: return []
	b.open()
	_check(b.list == null, "nor does a hold with nothing to offer")
	layer.free()


## A button of several states (StateButton): a tap asks for the next round, the list has the one it is in marked, and it
## is lit in all but its «off» state; a choice of alike ones never is.
func _test_state_button() -> void:
	var states := [["lock_off", "off", "tip 0"], ["lock_row", "row", "tip 1"], ["no_pickup", "both", "tip 2", "no_pickup_on"]]
	var b := StateButton.new(states, 0)
	var asked := []
	b.turned.connect(asked.append)
	_check(b.state == 0 and not b.get_meta("lit") and b.tooltip_text == "tip 0", "it starts in its first state, off")
	b.pressed.emit()
	_check(asked == [1] and b.state == 0, "a tap asks for the next state, which its owner shows")
	b.show_state(2)
	_check(b.get_meta("lit") and b.tooltip_text == "tip 2", "in another it is lit")
	b.pressed.emit()
	_check(asked == [1, 0], "past the last it goes round to the first")
	b.back = 1
	b.pressed.emit()
	b.show_state(1)
	b.pressed.emit()
	_check(asked == [1, 0, 1, 2], "or to the one its owner says, and from there on as always: %s" % [asked])
	b.show_state(2)
	asked.assign([1, 0])
	b.chosen.emit(1)
	_check(asked == [1, 0, 1], "one picked from the list is asked for at once")
	_check(b.rows.call().map(func(r: Array) -> Array: return [r[1], r[2]]) == [["off", false], ["row", false], ["both", true]],
		"the list names them all, the one it is in marked")
	b.show_state(0)
	_check(not b.get_meta("lit"), "back in the first it is not lit")
	b.set_off(true)
	_check(b.disabled, "with nothing to turn it is off")
	b.free()
	# Out of the tree a button is measured once: one for each. The sorting's pictures are the widest.
	var wide := []
	for off in [false, true]:
		var sorts := StateButton.new([["sort_kind", "kind", ""], ["sort_weight", "weight", ""]])
		sorts.set_off(off)
		wide.append(sorts.get_combined_minimum_size())
		sorts.free()
	_check(wide == [Vector2(30, 30), Vector2(30, 30)], "off or not it is as large, so nothing beside it moves: %s" % [wide])
	var alike := StateButton.new(states)
	alike.show_state(1)
	_check(not alike.get_meta("lit"), "a choice of alike ones is never lit")
	alike.free()


## The strip that folds a part of a list (FoldStrip): a tap asks to fold or open it, its own buttons do only theirs, and
## a name too long for what the rest leaves is cut.
func _test_fold_strip() -> void:
	var f := FoldStrip.new("chest", "A chest with a very long name of its own")
	var asked := []
	f.turned.connect(asked.append)
	f.pressed.emit()
	f.show_open(false)
	f.pressed.emit()
	_check(asked == [false, true], "a tap folds the open part and opens the folded one")
	var did := [0]
	var b := f.add_button("take", "take it", func() -> void: did[0] += 1)
	b.pressed.emit()
	_check(did[0] == 1 and asked.size() == 2 and b.custom_minimum_size.y == f.custom_minimum_size.y, "a button at its end does its own thing, as tall as the strip")
	f.lean(0.0)
	var right: float = f._arrow.rotation
	f.lean(1.0)
	_check(is_equal_approx(right, -PI * 0.5) and f._arrow.rotation == 0.0, "its arrow turns from the right down")
	f.lean(0.4)
	f.show_open(false)
	_check(f._arrow.rotation == 0.0 and f._arrow.texture == UiStyle.icon("next"), "and stands straight once the part does")
	# Its part (FoldPart), opened and folded at once; the movement is tried in the game (save_test, _part_unfolds).
	var part := FoldPart.new(f)
	var row := Control.new()
	row.custom_minimum_size = Vector2(120, 40)
	part.column.add_child(row)
	_check(not part.open and not f.open and part.get_minimum_size() == Vector2(120, 0), "a part starts folded, no taller than its strip, as wide as its rows")
	part.put(true)
	_check(part.open and f.open and part.get_minimum_size() == Vector2(120, 40) and not part.moving(), "put open, it is as tall as its rows, the strip's arrow down")
	part.put(false)
	_check(not part.open and not f.open and part.get_minimum_size().y == 0.0, "put away, it is folded again")
	part.free()
	f.free()
	# In one box with its strip, a room under that; its rows sleep while it is folded.
	var slots := FoldPart.new(FoldStrip.new("chest", "A chest"), 0, 4)
	slots.sleep = true
	var cell := Control.new()
	cell.custom_minimum_size = Vector2(40, 40)
	slots.column.add_child(cell)
	var box: Control = slots.boxed()
	_check(box.get_children() == [slots.strip, slots] and box.get_theme_constant("separation") == 0, "the strip and its part stand in one box, nothing between them")
	_check(not slots.column.visible and slots.get_minimum_size().y == 0.0 and slots.folded_away() == 44.0, "folded, its rows sleep, and it tells how much taller it is open")
	slots.put(true)
	_check(slots.column.visible and slots.get_minimum_size().y == 44.0 and slots.folded_away() == 0.0, "open, they stand under the strip, a room between")
	slots.strip.visible = false
	_check(slots.get_minimum_size().y == 40.0, "with no strip shown there is none")
	box.free()
	# Out of the tree a strip is measured once: one for each width.
	var wide := {}
	for w: float in [1000.0, 200.0]:
		var g := FoldStrip.new("chest", "A chest with a very long name of its own")
		g.tell("3/24")
		g.size.x = w
		g._fit()
		wide[w] = g._name.custom_minimum_size.x
		g.free()
	var whole := ceilf(UiStyle.text_width("A chest with a very long name of its own"))
	_check(wide[1000.0] == whole and wide[200.0] < 200.0 and wide[200.0] > 0.0, "the name takes the room the rest leaves, no more than its words: %s of %.0f" % [wide, whole])


## A panel with its corner cut out for controls beside it (NotchPanel): the cut follows them, there is none while they are
## hidden. The frame's parts fill all of it but the cut, each once.
func _test_notch_panel() -> void:
	var corner := Control.new()
	corner.custom_minimum_size = Vector2(60, 30)
	var p := NotchPanel.new(corner)
	var notch := func() -> Vector2: return p.get_theme_stylebox("panel").notch
	_check(p.cut() == Vector2(66, 36) and notch.call() == p.cut(), "the cut is as large as what stands in it and a gap: %s" % p.cut())
	var pads := range(4).map(func(side: int) -> float: return p.get_theme_stylebox("panel").get_content_margin(side))
	_check(pads == range(4).map(func(side: int) -> float: return UiStyle.well().get_content_margin(side)), "its pads are a well's: %s" % [pads])
	corner.visible = false
	_check(p.cut() == Vector2.ZERO and notch.call() == Vector2.ZERO, "with that hidden the panel is whole")
	corner.visible = true
	_check(notch.call() == Vector2(66, 36), "shown again, it is cut again")
	p.free()
	var box := UiStyle.notched_well(Vector2(66, 36))
	for size: Vector2 in [Vector2(200, 90), Vector2(80, 60)]:
		var parts := box.notch_parts(size, Vector2(12, 12)).map(func(r: Array) -> Rect2: return r[0])
		var filled := 0.0
		var apart := true
		for i in parts.size():
			filled += parts[i].get_area()
			apart = apart and Rect2(Vector2.ZERO, size).encloses(parts[i]) and not parts[i].intersects(Rect2(size.x - 66, 0, 66, 36))
			for j in i:
				apart = apart and not parts[i].intersects(parts[j])
		_check(apart and is_equal_approx(filled, size.x * size.y - 66 * 36), "a frame of %s is filled but for its cut, no part over another" % size)


## The chips of a thing's card (FactChips.item_groups) of every item loaded: each has a picture, and words or a number
## beside it or in its tip. What a thing is made for is told: how a bed and a seat rest one, how fast a boat goes and what
## it carries.
func _test_fact_chips() -> void:
	var bare := []
	for id: String in Items.IDS:
		for group: Array in FactChips.item_groups(id, 1):
			for chip: Array in group[1]:
				if not chip[0] is Texture2D or chip[3] == "":
					bare.append([id, group[0], chip[1]])
	_check(bare.is_empty(), "every chip has its picture and its tip: %s" % str(bare.slice(0, 5)))
	var told := func(id: String, title: String) -> Array:
		for group: Array in FactChips.item_groups(id, 1):
			if group[0] == title:
				return group[1].map(func(chip: Array) -> String: return chip[1])
		return []
	for of: Array in [["tools:canopy_bed", "[field.items.bedding]", ["×3.5"]], ["tools:rocking_chair", "[field.items.seat]", ["×3"]],
			["tools:canoe", "[field.items.vessel]", [Lang.f("[m_s]", ["4.2"]), "3"]], ["tools:latex_cup", "[field.items.taps]", ["2", Lang.f("[d]", ["1.0"])]],
			["tools:stone_axe", "[field.items.bedding]", []], ["tools:stone_axe", "[field.items.seat]", []]]:
		_check(told.call(of[0], of[1]) == of[2], "%s, %s: %s" % [of[0], of[1], str(told.call(of[0], of[1]))])


## The state panel: what hinders the body, and the panel widening for its column.
func _test_vitals() -> void:
	var v := Vitals.new()
	_check(VitalsPanel.debuffs_of(v, false).is_empty(), "a rested dry body has nothing hindering it")
	v.wet = 0.5
	v.stamina = 2.0
	_check(VitalsPanel.debuffs_of(v, true) == ["wet", "tired", "heavy"], "wet, out of breath, overloaded, in order")
	v.fireside = true
	_check(VitalsPanel.debuffs_of(v, true) == ["fireside", "wet", "tired", "heavy"], "sitting by a fire comes first")
	v.rested = 10.0
	_check(VitalsPanel.debuffs_of(v, true) == ["fireside", "rested", "wet", "tired", "heavy"], "then a rested morning")
	v.table = 10.0
	_check(VitalsPanel.debuffs_of(v, true) == ["fireside", "rested", "hearty", "wet", "tired", "heavy"], "then a hearty table")
	v.fireside = false
	v.rested = 0.0
	v.table = 0.0
	var panel := VitalsPanel.new()
	panel._ready()
	var canvas: Control = panel._canvas
	var narrow := canvas.custom_minimum_size.x
	panel.update(v, 0.1, true)
	_check(canvas.custom_minimum_size.x > narrow and panel.visible, "the panel widens for the column and shows")
	panel.update(Vitals.new(), 0.1, false)
	_check(is_equal_approx(canvas.custom_minimum_size.x, narrow) and panel.columns.is_empty(),
		"and shrinks back to the health bar: nothing low shows no standing bar")
	var thirsty := Vitals.new()
	thirsty.water = 30.0
	panel.update(thirsty, 0.1, false)
	_check(panel.columns == ["water"], "a low one shows alone")
	thirsty.water = 8.0
	panel.update(thirsty, 0.1, false)
	_check(panel.columns == ["water"] and panel.visible and panel._ramp("water", VitalsPanel.BLUE) == VitalsPanel.RED, "urgent, it stays and is red")
	_check_needs_tapped(panel, thirsty)
	panel.pinned = false
	var hardy := Vitals.new()
	panel.update(hardy, 0.1, false)
	var ten := canvas.custom_minimum_size.x
	hardy.set_most(120.0)
	hardy.fortify(15.0, 60.0)
	panel.update(hardy, 0.1, false)
	_check(panel.cells == 12 and panel.gold_cells == 2 and canvas.custom_minimum_size.x == ten + 4 * VitalsPanel.CELL,
		"a hardier body has more cells, golden health more after them, and the row grows")
	_check_vitals_air(panel)
	_check_vitals_fit(panel)
	panel.free()


## «Поесть», «попить», «поспать» on the tiles of the state panel: each part lies right over its tile, and only over those shown.
func _check_needs_tapped(panel: VitalsPanel, thirsty: Vitals) -> void:
	var quick := QuickNeeds.new(null, panel)
	panel.over_tiles(quick)
	quick._ready()
	_check(quick.shown == ["water"], "the need shown can be tapped, it alone")
	panel.pinned = true
	panel.update(thirsty, 0.1, false)
	_check(quick.shown.size() == 3 and panel.columns == ["satiety", "water", "warmth", "energy"], "the bag open: every need and the warmth")
	var end := 0.0
	for what: String in quick.shown:
		var part: Control = quick._parts[what]
		_check(part.visible and Rect2(part.position, part.size) == panel.tile_rect(what) and part.position.x >= end and part.size.x == VitalsPanel.TILE
			and part.size.y == VitalsPanel.HEIGHT + 12, "a part lies over the tile of %s, as tall as the panel" % what)
		end = part.position.x + part.size.x
	quick._press("energy", -2, Vector2.ZERO)
	_check(panel.pressed == "energy", "the tile under the finger is lit")
	quick._let_go("energy", quick._parts.energy, Vector2(-500, -500))
	_check(panel.pressed == "", "and goes out let go off it")


## The breath of a diver on the state panel: its tile while under the water, red and drawn anew with little left.
func _check_vitals_air(panel: VitalsPanel) -> void:
	var diver := Vitals.new()
	diver.air_most = 60.0
	diver.air = 40.0
	panel.under = true
	panel.update(diver, 0.1, false)
	_check(panel.columns == ["air"] and panel.visible and is_equal_approx(panel._share("air"), 40.0 / 60.0), "under the water the breath stands in the panel")
	_check(panel._ramp("air", VitalsPanel.AIR) == VitalsPanel.AIR, "in its own colour while there is enough")
	diver.air = 60.0 * VitalsPanel.LITTLE_AIR - 1.0
	panel.update(diver, 0.1, false)
	_check(panel._ramp("air", VitalsPanel.AIR) in [VitalsPanel.RED, VitalsPanel.AMBER], "and red with little left")
	panel.under = false
	panel.update(diver, 0.1, false)
	_check(panel.columns.is_empty(), "gone with the breath back")


## The state panel in a short room: a button tall whatever it shows, its tiles narrower first, then its cells, and what acts on
## the body goes under it last.
func _check_vitals_fit(panel: VitalsPanel) -> void:
	var worst := Vitals.new()
	worst.set_most(150.0)
	worst.fortify(30.0, 60.0)
	for k: String in ["satiety", "water", "energy"]:
		worst.set(k, 30.0)
	worst.warmth = 10.0
	worst.wet = 0.5
	worst.stamina = 2.0
	panel.under = true
	panel.update(worst, 0.1, true)
	panel.fit(INF)
	var frame: Vector2 = panel._frame_box.get_minimum_size()
	var whole := panel._wide()
	_check(panel._canvas.custom_minimum_size.y == VitalsPanel.HEIGHT and panel._cell_wide == VitalsPanel.CELL, "with room enough all is whole, a button tall")
	panel.fit(whole + frame.x - 20.0)
	_check(panel._cell_wide == VitalsPanel.CELL and panel._tile_wide < VitalsPanel.TILE and panel._tile_wide >= VitalsPanel.TILE_SHORT,
		"in a shorter room the tiles come first, all alike: %d" % panel._tile_wide)
	whole -= panel.columns.size() * (VitalsPanel.TILE - VitalsPanel.TILE_SHORT)
	panel.fit(whole + frame.x - 20.0)
	_check(panel._cell_wide < VitalsPanel.CELL and panel._tile_wide == VitalsPanel.TILE_SHORT and panel._wide() <= whole - 20.0 and not panel._effects_below,
		"then the cells of health: %d" % panel._cell_wide)
	panel.fit(whole + frame.x - 85.0)
	_check(panel._cell_wide == VitalsPanel.CELL_LEAST and panel._tile_wide < VitalsPanel.TILE_SHORT and not panel._effects_below, "then the tiles again: %d" % panel._tile_wide)
	panel.fit(150.0)
	_check(panel._effects_below and panel._canvas.custom_minimum_size.y > VitalsPanel.HEIGHT, "last, the effects go under the rest")
	panel.fit(INF)
	_check(panel._wide() == whole + panel.columns.size() * (VitalsPanel.TILE - VitalsPanel.TILE_SHORT) and not panel._effects_below, "and all comes back with the room")


## «Эффекты и явления»: every effect has a name; a switch holds its effect on its owner and lets
## it go; a death look is shown and let go; closing lets everything go.
## The LCD looks among the screen effects (Crt.LCD): which are inverted, by day and at night, and an old file's palettes.
func _test_lcd_looks() -> void:
	var limits := Settings._index_limits()
	_check(int(limits.crt) == PhotoMode.CRT_LOOKS.size(), "the photo mode names every screen effect")
	_check(not Crt.is_lcd(3) and Crt.is_lcd(Crt.LCD) and Crt.is_lcd(Crt.LCD + 1) and not Crt.is_lcd(Crt.LOOKS.size()), "the last looks are the LCD's")
	_check(Crt.is_lcd(Crt.INK_DRAWING) and Crt.is_lilac(Crt.INK_DRAWING) and not Crt.is_lilac(Crt.LCD) and not Crt.lcd_inverted(Crt.INK_DRAWING, 1.0, false),
		"the ink drawing is one of them, in its own colours and never inverted")
	_check(int(limits.palette) == PhotoMode.PALETTES.size() and Crt.PALETTES[Crt.RETRO_LILAC] == "lilac", "the photo mode names every palette")
	_check(not Crt.lcd_inverted(Crt.LCD, 1.0, false), "the plain one is never inverted")
	_check(Crt.lcd_inverted(Crt.LCD + 1, 1.0, false) and not Crt.lcd_inverted(Crt.LCD + 1, 0.0, true), "the other is by day and not at night")
	var mid := (Crt.LCD_NIGHT.x + Crt.LCD_NIGHT.y) * 0.5
	_check(Crt.lcd_inverted(Crt.LCD + 1, mid, true) and not Crt.lcd_inverted(Crt.LCD + 1, mid, false), "at dusk it stays as it was, without flicker")


## The tilt shift (TiltShift): its passes are drawn only while it is on, the grade reads their picture then, and an LCD
## look and the always-on screen go without it.
func _test_tilt_shift() -> void:
	_check(int(Settings._index_limits().tilt_shift) == TiltShift.LEVELS.size(), "a level of the tilt shift the game has not falls back")
	var fake := FakeGame.new()
	# No sky, no world: the light is whole.
	fake.sky = null
	var rig := CameraRig.new(fake)
	var host := Node.new()
	rig.build(host)
	var passes: Array[SubViewport] = [rig.tilt_shift.across, rig.tilt_shift.down]
	var drawn := func() -> bool: return passes.all(func(v: SubViewport) -> bool: return v.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE)
	var still := func() -> bool: return passes.all(func(v: SubViewport) -> bool: return v.render_target_update_mode == SubViewport.UPDATE_DISABLED)
	_check(still.call() and rig.graded.texture == rig.viewport.get_texture(), "without the tilt shift the grade reads the 3D view's own picture")
	rig.set_look(0, 0, 0)
	rig.set_tilt(2)
	_check(drawn.call() and rig.graded.texture == passes[1].get_texture(), "with it, the blurred one")
	_check(rig.grade_mat.get_shader_parameter("crt_view") == passes[1].get_texture(), "the grade's filtered picture is the blurred one too")
	_check(rig.container.material == rig.tilt_shift.glass_mat and not rig.grade_whole, "its pixels melt together on the screen")
	rig.set_look(2, 0, 0)
	_check(drawn.call() and rig.container.material == rig.grade_mat, "under the tube the grade melts them")
	rig.set_look(Crt.LCD, 0, 0)
	_check(still.call() and rig.graded.texture == rig.viewport.get_texture(), "an LCD look goes without it")
	rig.set_look(0, 1, 0)
	_check(drawn.call() and rig.grade_mat.get_shader_parameter("tilt").w == 0.0, "after it the tilt shift is back; a palette keeps its pixels square")
	rig.show_aod(true)
	_check(still.call(), "the always-on screen goes without it")
	rig.show_aod(false)
	rig.set_tilt(0)
	_check(still.call() and rig.container.material == null, "off, nothing of it is drawn")
	host.free()


func _test_screen_effects() -> void:
	var fake := FakeGame.new()
	var host := Control.new()
	host.size = Vector2(400, 860)
	var w = ScreenEffects.new(fake)
	host.add_child(w)
	w._ready()
	var unnamed := DeathFx.LOOKS.filter(func(l: String) -> bool: return not ScreenEffects.LOOK_NAMES.has(l))
	_check(unnamed.is_empty(), "every death look has a name in the effects window (%s)" % [unnamed])
	var plays := []
	for g: Array in ScreenEffects.GROUPS:
		for e: Array in g[2]:
			if e[0] == "once":
				plays.append(e[2])
				_check(w.has_method(e[2]), "the effects window plays %s" % e[2])
			elif e[0] == "hold":
				w.hold(e[2], true)
				if e[2][0] == "scene":
					_check(fake.effects.scenes.get(e[2][1]) == (true if e[2][2] is bool else e[2][2]), "the effects window holds %s" % [e[2]])
					continue
				if e[2][0] == "pin":
					_check(fake.sky.get(e[2][1]) == e[2][2], "the effects window pins %s" % [e[2]])
					continue
				var owner = w._owner(e[2][0])
				_check(owner != null and owner.held.get(e[2][1]) == e[2][2], "the effects window holds %s" % [e[2]])
	_check(not plays.is_empty() and w._switches.size() > 10, "the effects window has buttons and switches")
	# The rare phenomena: each of the mods' has its button or switch, asked of the server; the switches show what the world holds.
	var lasting := Phenomena.ALL.filter(func(r: Dictionary) -> bool: return Phenomena.waits(r) <= 0.0)
	_check(w._rare.size() == lasting.size() and w._rare_calls().size() == Phenomena.ALL.size() - lasting.size() + ScreenEffects.WHALES.size(),
		"the effects window has every rare phenomenon")
	_check(ScreenEffects.WHALES.keys() == Whales.KINDS, "and every whale")
	fake.effects.wildfire = {Vector2i.ZERO: {}}
	w._process(1.0)
	_check(w._fire.button_pressed, "the fire's switch shows what burns")
	fake.effects.wildfire = {}
	w._process(1.0)
	_check(not w._fire.button_pressed, "and that it went out")
	w._rare[lasting[0].id].toggled.emit(true)
	w.call_whale("sperm")
	_check(fake.settings.asked == [{"phenomenon": lasting[0].id}, {"whale": "sperm"}], "both are asked of the server (%s)" % [fake.settings.asked])
	fake.clock.calendar.take([[lasting[0].id, -1.0]])
	_check(w._rare[lasting[0].id].button_pressed and not w._rare[lasting[1].id].button_pressed, "the switch of the one held is on")
	w.show_death("snow")
	_check(fake.death_fx.preview and fake.death_fx.force == "snow", "a death look is shown while alive")
	w.close()
	_check(fake.settings.asked.size() == 2 and fake.effects.scenes.values().all(func(v: Variant) -> bool: return v is bool and not v or v == Vector3.INF)
		and [fake.sky.dust_pin, fake.sky.hoar_pin, fake.sky.dew_pin] == [-1.0, -1.0, -1.0], "closing leaves the world what was called into it")
	w.all_off()
	_check(fake.settings.asked[-1] == {"phenomenon": ""}, "«all off» ends the phenomenon held")
	_check(fake.view.held.is_empty() and fake.sky.held.is_empty() and fake.effects.air.held.is_empty()
		and fake.hud.feedback.held.is_empty() and fake.hud.fader.held.is_empty() and not fake.death_fx.preview, "closing the effects window lets every effect go")
	host.free()


## What the effects window reaches of the game: each owner's `held`, DeathFx's preview.
class FakeHeld:
	var held := {}
	# What Effects.hold_… and the pins of Sky were given last.
	var scenes := {}
	var wildfire := {}
	var dust_pin := -1.0
	var hoar_pin := -1.0
	var dew_pin := -1.0
	var slow_now := false
	var preview := false
	var force := ""
	var look := ""
	var air: FakeHeld
	var feedback: FakeHeld
	var fader: FakeHeld

	func stop() -> void:
		look = ""


class FakeEffects:
	extends FakeHeld

	func hold_fall_bow(to: Vector3) -> void:
		scenes.hold_fall_bow = to

	func hold_whirls(to: Vector3) -> void:
		scenes.hold_whirls = to

	func hold_crater(to: Vector3) -> void:
		scenes.hold_crater = to

	func hold_wisps(on: bool) -> void:
		scenes.hold_wisps = on

	func hold_ash(on: bool) -> void:
		scenes.hold_ash = on

	func hold_wall(on: bool) -> void:
		scenes.hold_wall = on

	func hold_land_steam(on: bool) -> void:
		scenes.hold_land_steam = on

	func hold_blown(on: bool) -> void:
		scenes.hold_blown = on


class FakeAsked:
	var asked := []

	func may_cheat() -> bool:
		return true

	func send_cheats(d: Dictionary) -> void:
		asked.append(d)

	func set_phenomenon(id: String) -> void:
		asked.append({"phenomenon": id})


class FakeClock:
	var calendar := Calendar.new()


class FakeGame:
	var settings := FakeAsked.new()
	var clock := FakeClock.new()
	var player := Node3D.new()
	var view := FakeHeld.new()
	var sky := FakeHeld.new()
	var effects := FakeHeld.new()
	var hud := FakeHeld.new()
	var death_fx := FakeHeld.new()

	func _init() -> void:
		effects = FakeEffects.new()
		effects.air = FakeHeld.new()
		hud.feedback = FakeHeld.new()
		hud.fader = FakeHeld.new()


func _test_gallery() -> void:
	# The tests run before the tree's first frame: the window is built out of it, its
	# _ready called by hand.
	var host := Control.new()
	host.size = Vector2(400, 860)
	var gallery = UiGallery.new(null)
	host.add_child(gallery)
	gallery._ready()
	for s: Array in UiGallery.SECTIONS:
		gallery.show_section(s[0])
		_check(gallery.section == s[0], "the gallery shows tab %s" % s[0])
		_check(gallery._list.get_child_count() > 1, "tab %s has elements" % s[0])
		_check(gallery.panel.position.x >= 0.0 and gallery.panel.position.y >= 0.0, "tab %s sits on the screen" % s[0])
	# The «Вибрация» page names every pattern of Vibration (a new one needs its name there).
	var unnamed := Vibration.PATTERNS.keys().filter(func(id: String) -> bool: return not UiGallery.VIBRATIONS.has(id))
	_check(unnamed.is_empty(), "the gallery's vibration tab names every pattern (%s)" % [unnamed])
	gallery.show_section("vibration")
	gallery.feel("bite")
	_check(gallery._said.text.contains("[vib_bite]"), "a vibration button tells its name")
	# Its buttons buzz no click over their pattern (a phone's new buzz cuts the one going on).
	var clicking: Array = gallery._list.find_children("*", "Button", true, false).filter(
		func(b: Button) -> bool: return not b.has_meta(UiGallery.Sound.OWN_BUZZ))
	_check(clicking.is_empty(), "the vibration tab's buttons buzz no click")
	# The «Окна» page opens a sample window over the gallery, a full one too; both go with it.
	gallery.show_section("windows")
	var sample: Control = gallery.open_sample(true)
	_check(sample.get_parent() == host and sample.full, "the windows tab opens a full sample window")
	sample.back()
	_check(sample.is_queued_for_deletion(), "the sample window closes")
	var light: Control = gallery.open_light()
	light._ready()
	_check(light.get_parent() == host and light.box.get_child_count() > 4, "the windows tab opens the test window of the light")
	light.back()
	_check(light.is_queued_for_deletion(), "the light's test window closes")
	# Its words at the controls themselves (Callouts): each has room, the tabs are lit; read, they go and it is told.
	# (Out of the tree every tab stands in the window's corner: the screen a little wider, a tag has room beside it.)
	host.size.x = 440
	gallery.fit()
	var words = gallery.open_callouts()
	words._ready()
	words.set_anchors_preset(Control.PRESET_TOP_LEFT)
	words.size = host.size
	words.lay_out()
	var lit: Control = gallery._tab_buttons.values()[1]
	_check(words._rects.size() == words._said.size() and words._said.size() == 4, "all the sample says has room (%s)" % [words._rects])
	_check(lit.z_index > 0, "the gallery's tabs are lit while it speaks of them")
	words.close()
	_check(words.is_queued_for_deletion() and lit.z_index == 0, "read, it goes, the tabs in their own places")
	_check(gallery._said.text.contains("[got_it]"), "and the line under the page tells it")
	# A settings row: its right arrow steps the value and tells it.
	gallery.show_section("rows")
	var row: HBoxContainer = null
	for c in gallery._list.get_children():
		if c is HBoxContainer and c.get_child_count() == 4:
			row = c
			break
	_check(row != null, "the rows tab has a settings row")
	if row != null:
		var before: String = (row.get_child(2) as Label).text
		(row.get_child(3) as Button).pressed.emit()
		_check((row.get_child(2) as Label).text != before, "the right arrow changes the value")
		_check(gallery._said.text.contains((row.get_child(2) as Label).text), "and the line under the page tells it")
	# The dots: a tap takes the top one off its stack, with none left they come back; the way leads by a tab and a kind
	# to a cell.
	gallery.show_section("dots")
	var both: Button = gallery._list.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "[whats_new]")[0]
	var all: Array = ["unread"] + Dot.KINDS.keys()
	var shown := []
	for i in all.size() + 2:
		shown.append(Dot.shown(both))
		both.pressed.emit()
	_check(shown == range(all.size() + 1).map(func(i: int) -> Array: return all.slice(i)) + [all],
		"every dot at once, a tap takes the top one off, after the last they are back: %s" % [shown])
	_check(UiGallery.NEWS.keys() == Dot.KINDS.keys(), "the gallery has a name for each kind")
	var asked: Button = gallery._list.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return Dot.shown(b) == ["busy"])[0]
	shown = []
	for i in 4:
		shown.append(Dot.shown(asked))
		asked.pressed.emit()
	_check(shown == [["busy"], ["unread"], [], ["busy"]], "a throbber: a tap brings the answer, the next sees it, one more asks again: %s" % [shown])
	var way: Control = gallery._list.get_children().filter(func(c: Node) -> bool: return c is UiGallery.DotsWay)[0]
	var tab: Control = way._tabs.get_child(1)
	_check(Dot.shown(tab) == ["unread"] and not way._body.visible, "the sample's closed tab has a dot")
	way.show_tab(1)
	var kinds: Dictionary = way._kinds._buttons
	var dotted := kinds.keys().filter(func(k: String) -> bool: return Dot.shown(kinds[k]) == ["unread"])
	_check(Dot.shown(tab).is_empty() and dotted.size() == 2, "opened, its kinds have them: %s" % [dotted])
	way._kinds.pick(dotted[1])
	var cells: Array = way._cells.get_children().filter(func(c: Control) -> bool: return Dot.shown(c) == ["unread"])
	_check(cells.size() == 1 and Dot.shown(kinds[dotted[1]]).is_empty(), "a kind open, its cell not seen has one")
	cells[0].pressed.emit()
	way._kinds.pick(dotted[0])
	_check(Dot.shown(cells[0]).is_empty() and Dot.shown(kinds[dotted[1]]).is_empty(), "the cell tapped is seen, nothing leads to its kind")
	# A slot tapped is chosen.
	gallery.show_section("slots")
	gallery._add_weight(100.0)
	_check(gallery._weight == UiGallery.LIMIT * 2.0, "the weight stops at twice the bag's limit")
	var closed := [false]
	gallery.closed.connect(func() -> void: closed[0] = true)
	gallery.close()
	_check(closed[0], "«Закрыть» tells it closed")
	host.free()


## A list of lines that come and go (FadingList), built out of the tree as the tests
## are: there nothing moves, a line is there at once and one dropped is gone.
func _test_fading_list() -> void:
	var list := FadingList.new()
	var first := list.add(Label.new())
	var second := list.add(Label.new())
	var top := list.add(Label.new(), first)
	_check(list.get_child(0) == top and list.get_child(1) == first and list.get_child(2) == second,
		"a line put before another comes in above it")
	_check(first.get_child(0) is Label and first.modulate.a == 1.0 and first.custom_minimum_size.y == (first.get_child(0) as Control).get_combined_minimum_size().y + list.gap
		and first.size_flags_horizontal == Control.SIZE_SHRINK_BEGIN, "a line is in a holder as tall as it and the room under it")
	list.drop(first)
	_check(list.shown() == [top, second] and list.get_child_count() == 2, "a line dropped is gone")
	list.clear()
	_check(list.get_child_count() == 0, "clear takes every line at once")
	list.free()


## The card of an ask (AskCard): its answers (the main one on the right, amber, green for the team or
## burgundy with gold letters for a duel), its actions, and its line of time left turning red towards its end.
func _test_ask_card() -> void:
	var card := AskCard.new("swap", "Боря", "9")
	var row := card.answers()
	_check(row.get_child_count() == 2 and (row.get_child(1) as Button).text == "[accept]"
		and (row.get_child(1) as Button).get_theme_stylebox("normal") != (row.get_child(0) as Button).get_theme_stylebox("normal"),
		"an ask's main answer stands on the right in a colour of its own")
	var said := []
	card.answered.connect(func(yes: bool) -> void: said.append(yes))
	(row.get_child(0) as Button).pressed.emit()
	(row.get_child(1) as Button).pressed.emit()
	_check(said == [false, true], "the answers say no, then yes")
	_check(row.get_child(0).custom_minimum_size.y == Kit.BUTTON_H, "an ask's buttons are the kit's height")
	_check(card.left() == 1.0, "a card with no time set has all of it")
	card.timed(30.0, 0.5)
	_check(absf(card.left() - 0.5) < 0.02, "a card given half its time has half left")
	_check(AskCard.bar_color(1.0) == UiStyle.ACCENT and AskCard.bar_color(0.0) == UiStyle.DANGER
		and AskCard.bar_color(0.5) == UiStyle.ACCENT, "the line of time left turns red only at its end")
	var team := AskCard.new("team", "Гена")
	var trow := team.answers("[decline]", "[accept]", "team")
	_check((trow.get_child(1) as Button).get_theme_stylebox("normal") != (row.get_child(1) as Button).get_theme_stylebox("normal"),
		"an answer that changes the team is in the team's colour, not amber")
	var duel := AskCard.new("duel", "Вова")
	var yes: Button = duel.answers("[decline]", "[accept]", "duel").get_child(1)
	_check(not [row, trow].any(func(r: Node) -> bool:
			return (r.get_child(1) as Button).get_theme_stylebox("normal") == yes.get_theme_stylebox("normal"))
		and yes.get_theme_color("font_color") == UiStyle.DUEL_GOLD,
		"the answer that begins a duel is in a duel's burgundy with gold letters")
	card.free()
	team.free()
	duel.free()


## One streak of light to a line of edges (GlintLines): the upper edges on one level share one, the lit sides on one
## upright another, any other edge has its own, and it runs through its whole line as the light goes over the sky.
func _test_glint_lines() -> void:
	var light := [UiLight.place, UiLight.rise, UiLight.side]
	var tab := _glint_frame(Rect2(10, 10, 60, 30))
	var card := _glint_frame(Rect2(74, 12, 100, 48))
	var close := _glint_frame(Rect2(200, 10, 30, 30))
	var step := _glint_frame(Rect2(240, 16, 40, 30))
	var low := _glint_frame(Rect2(10, 80, 220, 30))
	var frames := [low, close, tab, step, card] as Array[GlintLines.Frame]
	GlintLines._shown = frames
	GlintLines._lines = []
	GlintLines._right = true
	GlintLines._part(frames)
	var lines := func(upright: bool) -> Array:
		return GlintLines._lines.filter(func(l: GlintLines.Line) -> bool: return l.upright == upright).map(
			func(l: GlintLines.Line) -> Array: return l.frames)
	_check(lines.call(false) == [[tab, card, close], [step], [low]], "the upper edges on one level are one line, any other its own")
	_check(lines.call(true) == [[tab], [card], [close, low], [step]], "the sides on one upright are one line, any other its own")
	# The light over the whole sky: every line has one streak all the way, and every frame of it has it in its turn.
	UiLight.side = 1.0
	var had := {}
	var lengths := {}
	for i in 101:
		UiLight.place = 1.0 - i / 100.0
		UiLight.rise = i / 100.0
		GlintLines._put()
		for l in GlintLines._lines:
			var long := 0.0
			for f in l.frames:
				for piece in (f.upright if l.upright else f.across):
					long += piece.size.y if l.upright else piece.size.x
					had[[l, f]] = true
			lengths[l] = lengths.get(l, []) + ([] if long in lengths.get(l, []) else [long])
	_check(lengths.values().all(func(a: Array) -> bool: return a.size() == 1 and a[0] > 0.0),
		"every line has one streak of one length wherever the light is: %s" % [lengths.values()])
	_check(GlintLines._lines.all(func(l: GlintLines.Line) -> bool: return l.frames.all(
		func(f: GlintLines.Frame) -> bool: return had.has([l, f]))), "and it runs through every frame of the line")
	_check(frames.filter(func(f: GlintLines.Frame) -> bool: return f.tip.is_finite()).size() == 3,
		"a line across has one lit end, for the spark")
	# Overhead the sides are not lit.
	UiLight.side = 0.5
	GlintLines._put()
	_check(frames.all(func(f: GlintLines.Frame) -> bool: return f.upright.is_empty()),
		"no streak down a side while the light is overhead")
	# A list scrolled up under its top: the row whose upper edge is out of sight has no streak on it.
	low.place.clip = Rect2(0, 90, 400, 400)
	GlintLines._find(low, Transform2D())
	GlintLines._lines = []
	GlintLines._part(frames)
	GlintLines._put()
	_check(low.top.y == 0.0 and low.side.y > 0.0 and low.across.is_empty(), "an edge scrolled out of sight has no streak")
	_check(GlintLines._layers([tab, card, low] as Array[GlintLines.Frame]).size() == 1
		and GlintLines._layers([low, _glint_frame(Rect2(0, 60, 90, 90))] as Array[GlintLines.Frame]).size() == 2,
		"a window over a window is lit by itself")
	GlintLines._shown = []
	GlintLines._lines = []
	_test_glint_alone()
	UiLight.place = light[0]
	UiLight.rise = light[1]
	UiLight.side = light[2]


## The state's panel comes up level with the top buttons as the bag opens: the buttons' streak stays where it was.
func _test_glint_alone() -> void:
	var kept := [GlintLines._standing, GlintLines._passing, GlintLines._alone]
	var screen := Control.new()
	var column := Control.new()
	screen.add_child(column)
	var state := _glint_frame(Rect2(8, 8, 216, 40))
	var book := _glint_frame(Rect2(260, 8, 40, 40))
	var bag := _glint_frame(Rect2(306, 8, 40, 40))
	GlintLines.set_screen([screen], [], [column])
	for f: GlintLines.Frame in [state, book, bag]:
		f.item = Control.new()
		(column if f == state else screen).add_child(f.item)
		f.place = GlintLines._place_in(f.item.get_parent(), {})
	var lit := func(shown: Array[GlintLines.Frame]) -> Array:
		GlintLines._shown = shown
		GlintLines._lines = []
		GlintLines._sort(shown)
		GlintLines._put()
		return [book.across.duplicate(), bag.across.duplicate()]
	var before: Array = lit.call([book, bag] as Array[GlintLines.Frame])
	var after: Array = lit.call([state, book, bag] as Array[GlintLines.Frame])
	_check(before == after and before != [[], []] and not state.across.is_empty(),
		"the state's panel has a streak of its own and leaves the buttons' where it was: %s, %s" % [before, after])
	screen.free()
	GlintLines._standing = kept[0]
	GlintLines._passing = kept[1]
	GlintLines._alone = kept[2]
	GlintLines._shown = []
	GlintLines._lines = []


## A frame that catches the light at `rect` of the screen.
func _glint_frame(rect: Rect2) -> GlintLines.Frame:
	var f := GlintLines.Frame.new()
	f.rect = rect
	f.ends = Vector2(4, 4)
	GlintLines._find(f, Transform2D())
	return f


## The asks over the game (AskList): an invitation, an asking to trade and a challenge to a duel come as
## cards, the newest on top, MOST at most and «ещё N» for the rest; an answer goes to the server's copy and
## takes the card away; one run out of time waits as missed while the server holds it.
func _test_ask_list() -> void:
	var team := _AskTeam.new()
	var trade := _AskTrade.new()
	var duel := _AskDuel.new()
	var game := {"team": team, "trade": trade, "duel": duel, "settings": null, "sound": null}
	var asks := AskList.new(game)
	asks._ready()
	team.invites = [[4, "Гена"]]
	team.changed.emit()
	trade.asks = [[2, "Боря"], [3, "Вова"], [5, "Даша"]]
	trade.changed.emit()
	var cards := asks.list.get_children().filter(func(h: Node) -> bool: return h.get_child(0) is AskCard)
	_check(cards.size() == AskList.MOST, "at most MOST asks show at once")
	_check(asks._more != null and asks._more.text.contains("1"), "the rest are told as «ещё N»")
	_check(asks.waiting().size() == 4, "every ask waiting is listed (the tab «Команда»)")
	var top: AskCard = asks.list.get_child(0).get_child(0)
	_check(top.head().text.contains("Даша"), "the newest ask stands on top")
	top.answered.emit(true)
	_check(trade.said == [[5, true]], "an answer goes to the server's copy")
	trade.asks = [[2, "Боря"], [3, "Вова"]]
	trade.changed.emit()
	_check(asks._more == null and asks._asks.size() == 3, "an ask answered goes, one waiting shows in its place")
	asks._ran_out("team:4")
	_check(asks.missed() and not asks._asks.has("team:4"), "an ask run out of time is missed while the server holds it")
	team.invites = []
	team.changed.emit()
	_check(not asks.missed(), "an ask the server let go is no longer missed")
	team.invites = [[4, "Гена"]]
	team.changed.emit()
	asks._ran_out("team:4")
	asks.saw()
	team.changed.emit()
	_check(not asks.missed() and asks.waiting().size() == 3, "seen on the tab «Команда», it waits on and lights no dot any more")
	team.invites = []
	team.changed.emit()
	_check(asks.place_name() == "top", "the asks stand at the top by default")
	asks.place(800.0, Vector2(300, 12), 380.0, Vector2(8, 8))
	_check(asks.position == Vector2(300, 12), "at the top the asks stand where the HUD puts them")
	_check(asks.at_top(), "the toasts wrap short of the asks while any wait")
	trade.asks = []
	trade.changed.emit()
	_check(not asks.at_top(), "the toasts have their room back once no ask waits")
	duel.asks = [[7, "Рома"]]
	duel.changed.emit()
	var challenge: AskCard = asks.list.get_child(0).get_child(0)
	_check(challenge.head().text == Lang.f("[challenges_you_to_a_duel]", ["Рома"]) and asks.waiting() == [["duel", 7, "Рома"]],
		"a challenge to a duel is an ask too")
	_check(challenge.find_children("*", "Label", true, false).any(func(l: Label) -> bool:
			return Lang.t(l.text).contains(Lang.t("[duel_rules_short]"))), "a challenge says a duel's rules")
	challenge.answered.emit(true)
	_check(duel.said == [[7, true]] and asks._asks.is_empty(), "the answer to a challenge goes to the duels")
	trade.asks = [[2, "Боря"]]
	trade.changed.emit()
	duel.asks = []
	duel.on = true
	duel.changed.emit()
	team.invites = [[4, "Гена"]]
	team.changed.emit()
	_check(asks._asks.is_empty() and asks.list.shown().is_empty() and asks.missed() and asks.waiting().size() == 2,
		"in a duel no card stands over the fight: the asks wait in the tab")
	duel.on = false
	duel.changed.emit()
	team.invites = [[4, "Гена"], [5, "Даша"]]
	team.changed.emit()
	_check(asks._asks.keys() == ["team:5"], "after it a new ask is a card again")
	# The game's own offer among them (HudMenus: the report of a long freeze).
	asks.saw()
	var own := AskCard.new("warning", "a")
	asks.offer("stall", own, 20.0)
	_check(asks.list.get_child(0).get_child(0) == own and asks.waiting().size() == 3, "the game's own offer is a card too, and no ask of a player")
	asks._ran_out("stall")
	_check(not asks._asks.has("stall") and not asks.missed(), "its time run out, nothing is missed")
	own = AskCard.new("warning", "b")
	asks.offer("stall", own, 20.0)
	own.answered.emit(true)
	_check(not asks._asks.has("stall"), "answered, it goes")
	asks.offer("stall", AskCard.new("warning", "c"), 20.0)
	duel.on = true
	duel.changed.emit()
	_check(asks._asks.is_empty() and not asks._missed.has("stall"), "a duel takes it away for good")
	duel.on = false
	asks.free()


## What a duel's hotbar shows of the bag (Duel.things): its weapons, then its medicine, each once, no more
## than the hotbar's cells, the medicine kept before the last weapons.
func _test_duel_things() -> void:
	var bag := [["resources:branch", 5], null, ["plants:bandage", 2], ["tools:wooden_sword", 1], ["plants:apple", 3],
		["tools:wooden_sword", 1]]
	_check(Duel.things(bag, 8) == ["tools:wooden_sword", "plants:bandage"],
		"a duel's hotbar shows the bag's weapons, then its medicine: %s" % [Duel.things(bag, 8)])
	_check(Duel.things([["tools:stone_axe", 1], ["plants:bandage", 2], ["resources:branch", 5]], 8) == ["tools:stone_axe", "plants:bandage"],
		"with no weapon the tools that may fight stand there")
	_check(Duel.things([["tools:wicker_shield", 1], ["plants:bandage", 2], ["tools:iron_shield", 1], ["tools:wooden_sword", 1]], 8)
		== ["tools:wooden_sword", "tools:iron_shield", "plants:bandage"], "the best shield stands beside the weapons")
	var arms := Array(Items.IDS).filter(func(id: String) -> bool: return not Tools.weapon(id).is_empty())
	var full := arms.map(func(id: String) -> Array: return [id, 1]) + [["plants:bandage", 1]]
	var shown := Duel.things(full, 8)
	_check(arms.size() > 8 and shown.size() == 8 and shown.back() == "plants:bandage",
		"no more than its cells, the medicine among them: %s of %d" % [shown, arms.size()])


class _AskTeam:
	signal changed
	var invites := []
	var said := []

	func stats_of(_id: int) -> Array:
		return [3, 8, 0]

	func accept(id: int) -> void:
		said.append([id, true])

	func decline(id: int) -> void:
		said.append([id, false])


class _AskTrade:
	signal changed
	var asks := []
	var said := []

	func answer(id: int, yes: bool) -> void:
		said.append([id, yes])


class _AskDuel extends _AskTrade:
	var on := false

	func dueling() -> bool:
		return on


## The chat's lines in its list: the last SHOWN heard show, the newest at the bottom.
func _test_chat_lines() -> void:
	var chat = ChatBox.new({"link": _ChatLink.new()})
	chat._ready()
	chat.place(Vector2(8, 300), 400)
	var watching := Lang.watching
	Lang.watching = false
	for i in ChatBox.SHOWN + 2:
		chat.hear(2, "Боря", "строка %d" % i)
	Lang.watching = watching
	var shown: Array = chat._list.shown()
	_check(shown.size() == ChatBox.SHOWN and chat._shown.size() == ChatBox.SHOWN,
		"the chat shows its last %d lines: %d" % [ChatBox.SHOWN, shown.size()])
	_check(not shown.is_empty() and (shown.back().get_child(0) as Label).text == "Боря: строка %d" % (ChatBox.SHOWN + 1)
		and (shown.front().get_child(0) as Label).text == "Боря: строка 2", "the newest at the bottom, the older ones gone")
	chat.free()


## The interface's scale on a computer (UiFit.pc_scale): smaller than on a phone, ×1 on a
## 1080 px screen, only whole numbers, and each size from «обычный» up larger than the
## one before, the smaller ones too where the screen has room for them.
func _test_pc_scales() -> void:
	_check(UiFit.pc_scale(1080, 2) == 1.0, "a 1080 px screen gets x1 at the normal size")
	_check(UiFit.pc_scale(1080, 3) == 2.0 and UiFit.pc_scale(1080, 4) == 3.0, "x2 and x3 above it")
	_check(UiFit.pc_scale(2160, 2) == 2.0 and UiFit.pc_scale(2160, 0) == 1.0, "a 2160 px screen gets x2, x1 at the smallest")
	_check(UiFit.pc_scale(768, 2) == 1.0, "a 768 px laptop gets x1")
	for side in [720, 1080, 1440, 2160]:
		var last := UiFit.pc_scale(side, 2)
		for size in [3, 4]:
			var s := UiFit.pc_scale(side, size)
			_check(s > last and s == roundf(s), "size %d is larger than the one before on %d px" % [size, side])
			last = s
	for size in 5:
		var big := UiFit.pc_scale(4320, size)
		_check(size == 0 or big > UiFit.pc_scale(4320, size - 1), "every size differs on a large screen")
	_check(UiFit.pc_scale(300, 0) == 1.0, "never under a screen pixel per UI pixel")


## The HUD made for a new scene (the main menu after a world, or the game's start)
## takes the sizes the settings keep, so the menu, fitted to the HUD's scale, is as
## small or as large as the player chose.
func _test_saved_size() -> void:
	var hud := Hud.new()
	var saved := {"ui_size": 0, "control_size": 4}
	_check(Settings.size_hud(hud, saved) and hud.ui_size == 0 and hud.control_size == 4,
		"the HUD takes the saved sizes")
	_check(not Settings.size_hud(hud, saved), "the same sizes again change nothing")
	hud.free()


## The switches of the bag's panel (BagSwitches) are kept by the device as the player set them; one saved by a later build
## with more states, or written by hand, is as the game comes.
func _test_bag_switches_kept() -> void:
	var was: String = Settings.path
	Settings.path = "user://test_bag_switches.cfg"
	var s := Settings.new(null)
	var states := func(of) -> Array: return ["lock", "manual", "sort", "auto", "put"].map(of.bag_switch)
	var comes: Array = states.call(s)
	_check(comes == [3, 0, 0, 1, 0], "as the game comes the first row and the favourites stay, the bag sorts itself by kind: %s" % [comes])
	for what: String in ["lock", "manual", "sort", "put"]:
		s.set_bag_switch(what, 1)
	s.set_bag_switch("auto", 0)
	var next := Settings.new(null)
	next.load()
	_check(states.call(next) == [1, 1, 1, 0, 1], "each is kept: %s" % [states.call(next)])
	var cfg := ConfigFile.new()
	cfg.load(Settings.path)
	cfg.set_value("game", "bag_lock", 9)
	cfg.set_value("game", "bag_sort", -1)
	cfg.set_value("game", "bag_auto", 0)
	cfg.set_value("game", "bag_put", "all")
	cfg.save(Settings.path)
	next = Settings.new(null)
	next.load()
	_check(states.call(next) == [3, 1, 0, 1, 0], "a state there is none of is as the game comes: %s" % [states.call(next)])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	Settings.path = was


## A benchmark plays with the settings and the playtest switches as the game comes, all but those that cost no frame
## (BenchSettings); a save meanwhile keeps the player's own, and they come back after, the switches never saved too.
func _test_settings_aside() -> void:
	var Aside := Benchmark.BenchSettings
	var was: String = Settings.path
	Settings.path = "user://test_settings_aside.cfg"
	var s := Settings.new(null)
	var mine := {"auto_quality": false, "pixel_scale": 4, "shadow_quality": 0, "fps_limit": 3, "outlines": 0, "ui_size": 4,
		"auto_torch": true, "camera_turn": 3, "crt": 2, "language": "ru", "sound_volume": 0, "window_mode": 2, "world_seed": 7}
	s.values.merge(mine, true)
	s.shadow_map = 3
	s.player_speed = 4.0
	s.no_hunger = true
	var own: Dictionary = s.values.duplicate(true)
	Aside.set_aside(s)
	var kept: Array = mine.keys().filter(func(k: String) -> bool: return s.values[k] == mine[k])
	_check(kept == ["language", "sound_volume", "window_mode", "world_seed"] and s.values.pixel_scale == Settings.DEFAULTS.pixel_scale
		and s.shadow_map == Settings.default_shadow_map() and s.player_speed == 1.0 and not s.no_hunger,
		"what tells on the frames is as the game comes: kept %s" % [kept])
	_check(Aside.differing(s).size() == mine.size() - kept.size() + 3 and Aside.differing(s).pixel_scale == 4 and Aside.differing(s).shadow_map == 3,
		"the report knows what was the player's: %s" % [Aside.differing(s)])
	s.values.pixel_scale = 0
	s.save()
	Aside.set_aside(s)
	var next := Settings.new(null)
	next.load()
	_check(next.values == own, "a save in the middle of a run keeps the player's own")
	Aside.take_back(s)
	_check(s.values == own and s.shadow_map == 3 and s.player_speed == 4.0 and s.no_hunger and s.saved_over.is_empty()
		and Aside.differing(s).is_empty(), "and all are back after the run")
	_check(Aside.KEPT.all(func(k: String) -> bool: return Settings.DEFAULTS.has(k)), "every setting kept is one there is")
	# By the benchmark's world: the game starts anew there and back, the switches of before are carried over.
	Aside.leave(s)
	next = Settings.new(null)
	next.load()
	Aside.set_aside(next)
	_check(not Aside.next and next.shadow_map == Settings.default_shadow_map() and Aside.differing(next).shadow_map == 3,
		"in its world the switches of before are known")
	var game := {"menu": {"alone": true}}
	Aside.take_back(next)
	next = Settings.new(game)
	var dev: bool = Settings.testing_unlocked
	Settings.testing_unlocked = true
	Aside.give_back(next)
	Settings.testing_unlocked = dev
	_check(next.shadow_map == 3 and next.player_speed == 4.0 and Aside._left.is_empty(), "and given back where it was started")
	for file: String in [Settings.path, Settings.path + ".bak"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	Settings.path = was


## A setting the game no longer has, left in a player's file by an older version: passed by with the rest read as
## it was, and gone from the file once it is saved again.
func _test_dropped_setting() -> void:
	var was: String = Settings.path
	Settings.path = "user://test_dropped_setting.cfg"
	var s := Settings.new(null)
	s.values.ui_size = 3
	s.save()
	var cfg := ConfigFile.new()
	cfg.load(Settings.path)
	cfg.set_value("game", "dropped_long_ago", true)
	cfg.save(Settings.path)
	var next := Settings.new(null)
	next.load()
	_check(not next.values.has("dropped_long_ago") and next.values.ui_size == 3, "a setting there is none of is passed by")
	next.save()
	cfg = ConfigFile.new()
	cfg.load(Settings.path)
	_check(not cfg.has_section_key("game", "dropped_long_ago") and cfg.get_value("game", "ui_size") == 3,
		"it leaves the file with the next save")
	for file: String in [Settings.path, Settings.path + ".bak"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	Settings.path = was


## «Упрощённый режим» turns every automation and the pickup on or off at once, and is lit only while all
## of them are on (Settings.simple_mode, set_simple_mode).
func _test_simple_mode() -> void:
	# The settings without a game: applying and saving left out.
	var quiet := GDScript.new()
	quiet.source_code = "extends \"res://src/client/ui/settings/settings.gd\"\nfunc apply() -> void:\n\tpass\nfunc save() -> void:\n\tpass\n"
	quiet.reload()
	var s = quiet.new(null)
	_check(s.simple_mode() == -1, "as the game comes some automations are on and some off")
	s.set_simple_mode(true)
	_check(s.simple_mode() == 1 and s.values.pickup == Settings.SIMPLE_PICKUP_ON
		and Settings.AUTOMATIONS.all(func(k: String) -> bool: return s.values[k] == true), "on: every one on")
	s.values.resow = false
	_check(s.simple_mode() == -1, "one turned off by hand: no longer all")
	s.set_simple_mode(false)
	_check(s.simple_mode() == 0 and s.values.pickup == Settings.SIMPLE_PICKUP_OFF
		and Settings.AUTOMATIONS.all(func(k: String) -> bool: return s.values[k] == false), "off: every one off")
	s.values.pickup = 0
	_check(s.simple_mode() == -1, "the pickup on alone: not all off")
	_check(Settings.AUTOMATIONS.all(func(k: String) -> bool: return Settings.DEFAULTS.has(k)),
		"every automation is a saved setting")
	# «Автоматическая работа» has a switch over its own (WORKS), and leaves the other automations be.
	s.set_works(true)
	_check(s.works_on() and Settings.WORKS.all(func(k: String) -> bool: return s.values[k] == true) and s.values.resow == false,
		"the switch over the works turns on every one of them alone")
	s.values.work_seeds = false
	_check(not s.works_on(), "one turned off by hand: it is no longer lit")
	s.set_works(false)
	_check(Settings.WORKS.all(func(k: String) -> bool: return s.values[k] == false) and Settings.WORKS.all(
		func(k: String) -> bool: return Settings.AUTOMATIONS.has(k)), "off: every one off; the simple mode is over them too")


## The simple mode turned on in a build before «Автоматическая работа» had its switches stays on in this one, with them; any
## automation off there, and they come as the game does.
func _test_simple_mode_before_works() -> void:
	var was: String = Settings.path
	Settings.path = "user://test_simple_mode_before.cfg"
	for all_on: bool in [true, false]:
		var before := ConfigFile.new()
		for k: String in Settings.AUTOMATIONS:
			if k == "work_lock" or not k in Settings.WORKS:
				before.set_value("game", k, true)
		before.set_value("game", "resow", all_on)
		before.set_value("game", "pickup", Settings.SIMPLE_PICKUP_ON)
		before.save(Settings.path)
		var s := Settings.new(null)
		s.load()
		_check((s.simple_mode() == 1) == all_on and s.values.auto_torch == all_on and s.values.work_quarry == true,
			"the simple mode %s in the build before: %d, a light by itself %s" % ["on" if all_on else "not whole", s.simple_mode(), s.values.auto_torch])
		# Turned off since, it stays so.
		s.values.auto_torch = false
		s.save()
		s = Settings.new(null)
		s.load()
		_check(s.values.auto_torch == false, "a switch turned off since stays off")
	for file: String in [Settings.path, Settings.path + ".bak"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	Settings.path = was


## «Сохранить» of «Тестирование» keeps the playtest switches for the next start, in their own
## section of the settings' file; a value the page does not offer is not taken back.
func _test_kept_test_switches() -> void:
	var was: String = Settings.path
	Settings.path = "user://test_kept_switches.cfg"
	var s := Settings.new(null)
	_check(not s.test_kept() and s.survival_on(), "never saved, nothing is kept and survival is as it comes")
	s.no_hunger = true
	s.invulnerable = true
	s.player_speed = 4.0
	_check(not s.survival_on(), "a survival switch off: «all survival» is off")
	s.save_test()
	_check(s.test_kept(), "saved, the switches are as kept")
	s.no_hunger = false
	_check(not s.test_kept(), "changed, they are not")
	var cfg := ConfigFile.new()
	cfg.load(Settings.path)
	cfg.set_value("test", "skill_rate", 7.0)
	cfg.save(Settings.path)
	var unlocked: bool = Settings.testing_unlocked
	Settings.testing_unlocked = false
	var plain := Settings.new(null)
	plain.load()
	_check(not plain.no_hunger and not plain.invulnerable and plain.player_speed == 1.0 and plain.survival_on(),
		"outside the developer mode the saved switches are not used")
	plain.set_testing(true)
	_check(plain.no_hunger and plain.invulnerable and plain.player_speed == 4.0,
		"the developer mode turned on uses them at once")
	plain.set_testing(false)
	_check(not plain.no_hunger and plain.player_speed == 1.0 and plain.survival_on(), "turned off, they go back")
	Settings.testing_unlocked = true
	var next := Settings.new(null)
	next.load()
	_check(next.no_hunger and next.invulnerable and next.player_speed == 4.0 and next.skill_rate == 1.0
		and next.values.shake == Settings.DEFAULTS.shake, "the next start loads them, a speed not offered left as it comes")
	Settings.testing_unlocked = unlocked
	DirAccess.remove_absolute(Settings.path)
	Settings.path = was


## The explored map shared with a teammate near (backlog 2к item 7): the pieces seen are passed to a teammate within
## reach, nearest first, once each until painted again; a piece that comes shows only where nothing was seen, kept
## for the save; what is not a piece is left.
func _test_map_share() -> void:
	var a := Minimap.new()
	var b := Minimap.new()
	var px: int = Minimap.PIECE_PX
	# Аня saw the west half of piece (0, 0) red, Боря its north half blue.
	a.region(Vector2i.ZERO).image.fill_rect(Rect2i(0, 0, px / 2, px), Color.RED)
	b.region(Vector2i.ZERO).image.fill_rect(Rect2i(0, 0, px, px / 2), Color.BLUE)
	a.bump(Vector2i.ZERO)
	var game := _ShareGame.new()
	game.team.mates = [[2, "Боря", Vector2i(3, 0)], [3, "Гена", Vector2i(400, 0)]]
	var share := MapShare.new()
	share.minimap = a
	share.game = game
	share.step(100.0)
	var asked: Array = game.net.asked
	_check(asked.size() == 1 and asked[0][1][0] == 2 and asked[0][1][1] == Vector2i.ZERO,
		"the piece seen goes to the teammate near, not to one far, nor the empty ones: %s" % [asked.map(func(e: Array) -> Array: return [e[1][0], e[1][1]])])
	share.step(100.5)
	_check(game.net.asked.size() == 1, "and once")
	var into := MapShare.new()
	into.minimap = b
	_check(into.take(1, Vector2i.ZERO, asked[0][1][2]), "a piece that comes shows what was not seen")
	var img: Image = b.regions[Vector2i.ZERO].image
	_check(img.get_pixel(1, 1) == Color.BLUE and img.get_pixel(px - 1, 1) == Color.BLUE, "the player's own map stays")
	_check(img.get_pixel(1, px - 1) == Color(1, 0, 0, Minimap.PALE / 255.0) and img.get_pixel(px - 1, px - 1).a == 0.0,
		"the teammate's shows only where nothing was seen, marked pale: %s" % img.get_pixel(1, px - 1))
	_check(b.unsaved.has(Vector2i.ZERO) and b.stamps.get(Vector2i.ZERO, 0) == 1 and into.got.has(1),
		"it is kept for the save and passed on as painted")
	_check(not into.take(1, Vector2i.ZERO, asked[0][1][2]), "the same piece again adds nothing")
	_check(not into.take(1, Vector2i(9, 9), PackedByteArray([1, 2, 3])) and not b.regions.has(Vector2i(2, 2)),
		"bytes that are no piece are left")
	a.bump(Vector2i.ZERO)
	share.step(105.5)
	_check(game.net.asked.size() == 2, "a piece painted again goes again")
	game.net.answer = false
	a.bump(Vector2i.ZERO)
	share.step(106.0)
	_check(not share.sent[2].has(Vector2i.ZERO), "one the server did not pass is to go again")
	game.net.answer = true
	share.step(111.5)
	_check(game.net.asked.size() == 4 and share.sent[2].has(Vector2i.ZERO), "and goes: %d asked" % game.net.asked.size())
	game.team.mates = [[3, "Гена", Vector2i(400, 0)]]
	share.step(112.0)
	game.team.mates = [[2, "Боря", Vector2i(3, 0)]]
	share.step(117.5)
	_check(game.net.asked.size() == 4, "a teammate gone and back keeps their map: nothing goes again")
	_test_map_share_kept(a, share, game)
	_test_map_share_most(b, into)
	for o: Object in [a, b, share, into]:
		o.free()


## The relief of the map: a step up towards the light (the north-west) is lighter than flat land, one that falls away
## darker, what lies behind a tower is in its shadow; a cell changed repaints the relief beside it as a whole painting does.
func _test_map_relief() -> void:
	var w := WorldData.new(40, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			for y in 5:
				w.set_cell(x, y, z, Mat.STONE)
	var map := Minimap.new()
	map.paint_chunk(w, Vector2i.ZERO)
	var img: Image = map.regions[Vector2i.ZERO].image
	var flat := img.get_pixel(4, 4)
	_check(flat == img.get_pixel(1, 6) and flat.a == 1.0, "flat land has no relief: %s" % flat)
	# A tower on the pixel (3, 3), a pit on (6, 1).
	for z in Minimap.STEP:
		for x in Minimap.STEP:
			for y in range(5, 13):
				w.set_cell(3 * Minimap.STEP + x, y, 3 * Minimap.STEP + z, Mat.STONE)
			w.set_cell(6 * Minimap.STEP + x, 4, 1 * Minimap.STEP + z, Mat.AIR)
	map.touch(w, Vector3i(3 * Minimap.STEP, 12, 3 * Minimap.STEP))
	map.touch(w, Vector3i(6 * Minimap.STEP, 4, 1 * Minimap.STEP))
	_check(img.get_pixel(4, 4).v < flat.v and img.get_pixel(2, 2).v < flat.v,
		"the land behind a tower is in its shadow: %s, %s" % [img.get_pixel(4, 4), img.get_pixel(2, 2)])
	_check(img.get_pixel(6, 1).v < flat.v and img.get_pixel(7, 2).v > flat.v, "a pit is dark, its far side in the light")
	_check(img.get_pixel(4, 3) == flat, "what is not on the way of the light stays")
	var whole := Minimap.new()
	whole.paint_chunk(w, Vector2i.ZERO)
	var same := true
	for at: Vector2i in [Vector2i(2, 2), Vector2i(3, 3), Vector2i(4, 4), Vector2i(6, 1), Vector2i(7, 2)]:
		var anew: Color = whole.regions[Vector2i.ZERO].image.get_pixelv(at)
		# A chunk's bytes are rounded, a pixel's cut off: one step apart.
		same = same and absi(anew.r8 - img.get_pixelv(at).r8) <= 1 and absi(anew.g8 - img.get_pixelv(at).g8) <= 1
	_check(same, "a cell changed gives the relief of the land painted anew")
	_check(not map.regions.has(Vector2i(-1, -1)), "nor does it open the map beside")
	map.free()
	whole.free()


## The starry sky of the maps (MapFrame.Stars) knows the chunks explored: painted, come from the save or from a
## teammate; it is turned with the ground and gets darker by steps.
func _test_map_sky() -> void:
	var w := WorldData.new(40, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
	var map := Minimap.new()
	var seen := func(m: Minimap, key: Vector2i) -> bool:
		# As if what was just explored had come up long ago.
		m.flush()
		for k: Vector2i in m._fresh:
			m._fresh[k] = Time.get_ticks_msec() - Minimap.FADE_MS
		return m.explored(Rect2i(key - Vector2i(2, 2), Vector2i(5, 5))).get_pixel(2, 2).a > 0.5
	_check(not seen.call(map, Vector2i.ZERO), "nothing is explored at first")
	map.paint_chunk(w, Vector2i.ZERO)
	var round_it := Rect2i(-2, -2, 5, 5)
	_check(map.explored(round_it).get_pixel(2, 2).a == 0.0 and map.fading(round_it), "a chunk just painted is still under the stars")
	map.flush()
	map._fresh[Vector2i.ZERO] = Time.get_ticks_msec() - Minimap.FADE_MS / 2
	var half := map.explored(round_it).get_pixel(2, 2).a
	_check(half > 0.3 and half < 0.8 and map.fading(round_it) and not map.fading(Rect2i(5, 5, 3, 3)), "it comes up smoothly: %s" % half)
	_check(seen.call(map, Vector2i.ZERO) and not seen.call(map, Vector2i(1, 0)) and not seen.call(map, Vector2i(-1, -1)),
		"a chunk painted is explored, those beside it are not")
	_check(not map.fading(round_it) and map._fresh.is_empty(), "then the sky rests")
	var stamp := map.explored_stamp
	map.paint_chunk(w, Vector2i.ZERO)
	_check(map.explored_stamp == stamp, "painted again it changes nothing")
	map.paint_chunk(w, Vector2i(1, 0))
	_check(map.explored_stamp > stamp and seen.call(map, Vector2i(1, 0)), "the next one does")
	var next := Minimap.new()
	stamp = next.explored_stamp
	next.load_regions({Vector2i.ZERO: map.save_region(Vector2i.ZERO)})
	_check(next.explored_stamp > stamp and seen.call(next, Vector2i(1, 0)), "what comes from the save is explored")
	var share := MapShare.new()
	share.minimap = next
	var px: int = Minimap.PIECE_PX
	var theirs := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	theirs.fill(Color.GREEN)
	stamp = next.explored_stamp
	_check(share.take(1, Vector2i.ZERO, theirs.get_data().compress(FileAccess.COMPRESSION_ZSTD))
		and next.explored_stamp > stamp and next.fading(round_it) and not next._fresh.has(Vector2i.ZERO),
		"what a teammate saw comes up too, not what was seen before")
	_check(seen.call(next, Vector2i(0, 1)), "and is explored")
	map.set_view_up(Vector2(1.0, 0.0))
	_check(map._sky.material.get_shader_parameter("turn") == map._ground.material.get_shader_parameter("turn")
		and map._sky.position == map._ground.position, "the sky turns with the ground")
	var drawn := [0]
	map.painted.connect(func() -> void: drawn[0] += 1)
	map.set_night(0.5)
	map.set_night(0.51)
	_check(drawn[0] == 1 and is_equal_approx(map.night, 0.5), "the night comes by steps: %s, drawn %d" % [map.night, drawn[0]])
	for o: Object in [map, next, share]:
		o.free()


## Another's game sends what it likes: the pieces of a teammate open no new region of a map that holds REGIONS_MOST
## (the caves' TAKEN_MOST), those of a region it has are still laid. `b`'s map holds region (0, 0).
func _test_map_share_most(b: Minimap, into: MapShare) -> void:
	var px: int = Minimap.PIECE_PX
	var land := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	land.fill(Color.GREEN)
	var cave := Image.create_empty(CaveMap.PIECE_PX, CaveMap.PIECE_PX, false, Image.FORMAT_RGBA8)
	cave.fill(Color8(0, 200, 0, CaveMap.code_of(5, false)))
	var bytes := land.get_data().compress(FileAccess.COMPRESSION_ZSTD)
	var cave_bytes := cave.get_data().compress(FileAccess.COMPRESSION_ZSTD)
	var far := Vector2i(4000, 0)
	_check(into.take(1, Vector3i(0, 0, 0), cave_bytes) and into.take(1, far, bytes) and b.regions.size() == 2, "a piece far away opens its region")
	for i in MapShare.REGIONS_MOST:
		b.regions[Vector2i(-1 - i, 9)] = {}
	for i in CaveMap.TAKEN_MOST:
		b.caves.regions[Vector3i(-1 - i, 0, 9)] = {}
	var had := [b.regions.size(), b.caves.regions.size()]
	_check(not into.take(1, far * 2, bytes) and not into.take(1, Vector3i(4000, 0, 0), cave_bytes)
		and had == [b.regions.size(), b.caves.regions.size()], "a map that holds the most opens no more of them")
	_check(into.take(1, far + Vector2i(1, 0), bytes) and into.take(1, Vector3i(1, 0, 0), cave_bytes), "a region it has is still filled")


## What the teammates were passed goes with the player's map from visit to visit (MapShare.to_dict, MapKeeper), so a
## whole map does not go anew at each: only what was painted since, all of it once more after a week, in case the
## teammate's game lost it; what is remembered is of MATES_MOST teammates at most, and words that are not it are left.
func _test_map_share_kept(a: Minimap, was: MapShare, game: _ShareGame) -> void:
	var px: int = Minimap.PIECE_PX
	var next := func(d: Dictionary) -> Array:
		# The next visit: the same picture, nothing painted yet, and what was kept.
		var map := Minimap.new()
		map.region(Vector2i.ZERO).image.blit_rect(a.regions[Vector2i.ZERO].image, Rect2i(0, 0, px * 2, px), Vector2i.ZERO)
		var share := MapShare.new()
		share.minimap = map
		share.game = game
		share.from_dict(d)
		game.net.asked.clear()
		return [map, share]
	var kept := func(share: MapShare) -> Dictionary:
		return bytes_to_var(var_to_bytes(share.to_dict()))
	var one: Array = next.call(kept.call(was))
	one[1].step(200.0)
	_check(game.net.asked.is_empty(), "the next visit passes nothing the teammate has")
	one[0].region(Vector2i.ZERO).image.fill_rect(Rect2i(px, 0, px, px), Color.GREEN)
	one[0].bump(Vector2i(1, 0))
	one[1].step(205.5)
	_check(game.net.asked.size() == 1 and game.net.asked[0][1][1] == Vector2i(1, 0), "but what was painted since: %s"
		% [game.net.asked.map(func(e: Array) -> Variant: return e[1][1])])
	var old: Dictionary = kept.call(was)
	old.since[2] -= MapShare.REMEMBER
	var two: Array = next.call(old)
	two[1].step(300.0)
	_check(game.net.asked.size() == 1 and two[1].since[2] > old.since[2], "all of it goes once more after a week")
	var three: Array = next.call({"sent": {"2": {}, 5: 1}, "since": {5: "now"}, "land": {"x": 1}, "caves": {Vector2i.ZERO: 2}})
	_check(three[1].sent.is_empty() and three[0].stamps.is_empty() and three[0].caves.stamps.is_empty(), "what is not such a memory is left")
	_check(three[1].to_dict().is_empty(), "nothing is kept while nobody was passed anything")
	for i in MapShare.MATES_MOST + 3:
		three[1]._send_to(100 + i, 0)
		three[1].since[100 + i] = 1000 + i
	_check(three[1].sent.size() == MapShare.MATES_MOST and not three[1].sent.has(102) and three[1].sent.has(103),
		"what the teammate met longest ago was passed goes first")
	for pair: Array in [one, two, three]:
		pair[0].free()
		pair[1].free()


## The map of the caves goes to a teammate near with the land's (backlog 2к item 9): a cave piece (Vector3i) is
## passed, laid only where the teammate saw nothing of that band, and land's pixels in it are left.
func _test_cave_share() -> void:
	var a := Minimap.new()
	var b := Minimap.new()
	a.caves._put(5, 7, 12, Color.RED, false)
	b.caves._put(6, 7, 12, Color.BLUE, false)
	var game := _ShareGame.new()
	game.team.mates = [[2, "Боря", Vector2i(3, 0)]]
	var share := MapShare.new()
	share.minimap = a
	share.game = game
	share.step(100.0)
	var asked: Array = game.net.asked
	_check(asked.size() == 1 and asked[0][1][1] == Vector3i(0, 1, 0), "the piece of the caves seen is passed: %s"
		% [asked.map(func(e: Array) -> Variant: return e[1][1])])
	var into := MapShare.new()
	into.minimap = b
	_check(into.take(1, asked[0][1][1], asked[0][1][2]), "and shows what the teammate did not see")
	var img: Image = b.caves.regions[Vector3i(0, 1, 0)].image
	_check(img.get_pixel(5, 7).to_rgba32() == a.caves.regions[Vector3i(0, 1, 0)].image.get_pixel(5, 7).to_rgba32()
		and img.get_pixel(6, 7).b > 0.9 and b.caves.unsaved.has(Vector3i(0, 1, 0)), "their own stays, kept for the save")
	_check(not into.take(1, asked[0][1][1], asked[0][1][2]), "the same piece again adds nothing")
	var land := Image.create_empty(CaveMap.PIECE_PX, CaveMap.PIECE_PX, false, Image.FORMAT_RGBA8)
	land.fill(Color(0, 1, 0, 1))
	_check(not into.take(1, Vector3i(4, 1, 4), land.get_data().compress(FileAccess.COMPRESSION_ZSTD))
		and not b.caves.regions.has(Vector3i(2, 1, 2)), "the land's pixels are no cave")
	for o: Object in [a, b, share, into]:
		o.free()


class _ShareGame:
	var team := _ShareTeam.new()
	var net := _ShareNet.new()
	var hud = null


class _ShareTeam:
	var mates: Array = []


class _ShareNet:
	var asked: Array = []
	var answer: Variant = true

	func request(kind: String, args: Array) -> _ShareReply:
		asked.append([kind, args])
		return _ShareReply.new(answer)


class _ShareReply:
	var value: Variant

	func _init(v: Variant) -> void:
		value = v

	func then(cb: Callable) -> void:
		cb.call(value)


## The map of the caves (backlog 2к item 9): in a tunnel under natural rock the player sees its floor and the rock
## beside it, not a tunnel behind a wall, nor one a band lower; the alpha says the level; a house's roof is no cave;
## the regions go through the save and back.
func _test_cave_map() -> void:
	var w := WorldData.new(40, Vector2i(48, 48))
	for y in 14:
		for z in 48:
			for x in 48:
				w.set_cell(x, y, z, Mat.STONE)
				w.set_natural(x, y, z, true)
	# A tunnel along x at z 20..21 (floor on level 4, standing on 5), another behind two cells of rock at z 24..25,
	# and a hall far under the first at levels 0..1.
	for x in range(8, 40):
		for z in [20, 21, 24, 25]:
			for y in [5, 6]:
				w.set_cell(x, y, z, Mat.AIR)
		w.set_cell(x, 1, 20, Mat.AIR)
	var caves := CaveMap.new()
	caves.color_of = func(_m: int) -> Color: return Color(0.5, 0.5, 0.5)
	_check(CaveMap.in_cave(w, 20, 5, 20) and not CaveMap.in_cave(w, 20, 14, 20), "under natural rock is a cave, on top is not")
	caves.look(w, 20, 5, 20)
	_check(caves.busy() and caves.step(1 << 40) and not caves.busy(), "a look paints over frames")
	caves.look(w, 21, 5, 20)
	_check(not caves.busy(), "a step aside looks no more")
	var pixel := func(x: int, z: int, band: int) -> Color:
		var r: Dictionary = caves.regions.get(Vector3i(0, band, 0), {})
		return Color(0, 0, 0, 0) if r.is_empty() else (r.image as Image).get_pixel(x, z)
	_check(int(pixel.call(25, 20, 0).a8) == CaveMap.code_of(5, false) and int(pixel.call(20, 21, 0).a8) == CaveMap.code_of(5, false),
		"the tunnel's floor is seen, standing on level 5")
	_check(int(pixel.call(25, 22, 0).a8) == CaveMap.code_of(5, true), "the rock beside it too")
	_check(pixel.call(25, 24, 0).a8 == 0 and pixel.call(25, 23, 0).a8 == 0, "the tunnel behind the wall is not")
	_check(pixel.call(20 + CaveMap.SIGHT + 2, 20, 0).a8 == 0, "nor what is beyond sight")
	_check(CaveMap.code_of(5, false) < Minimap.PALE, "a cave's alpha never reads as the land's")
	w.set_natural(20, 7, 20, false)
	_check(not CaveMap.in_cave(w, 20, 5, 20), "a roof built over the head is no cave")
	var dir := "user://test_cave_map"
	var writer := SaveWriter.new(WorldStore.new(dir))
	for key: Vector3i in caves.unsaved.keys():
		writer.cave(key, caves.save_region(key))
	writer.run()
	var back := CaveMap.new()
	back.load_regions(WorldStore.new(dir).read_caves())
	_check(caves.unsaved.is_empty() and back.regions.size() == caves.regions.size()
		and (back.regions[Vector3i(0, 0, 0)].image as Image).get_pixel(25, 20) == pixel.call(25, 20, 0)
		and WorldStore.new(dir).read_maps().is_empty(), "the caves are saved beside the map, which does not read them")
	_remove(dir)


## The minimap opens the map like a kit button: on release over it, not on press, and a press
## let go outside opens nothing.
func _test_minimap_release() -> void:
	var mm := Minimap.new()
	mm.size = Vector2(60, 60)
	var opened := [0]
	mm.open_map.connect(func() -> void: opened[0] += 1)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = Vector2(30, 30)
	mm._gui_input(down)
	_check(opened[0] == 0, "the minimap does not open the map on press")
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = Vector2(30, 30)
	mm._gui_input(up)
	_check(opened[0] == 1, "the minimap opens the map on release over it")
	mm._gui_input(down)
	var off := up.duplicate() as InputEventMouseButton
	off.position = Vector2(200, 30)
	mm._gui_input(off)
	_check(opened[0] == 1, "a press dragged off the minimap opens nothing")
	mm.free()


## A chunk painted on the map takes the crowns grown into it later (`leaves_only`):
## its columns under a crown are drawn again, the others keep what they showed.
func _test_map_crowns() -> void:
	var w := WorldGen.generate(20261018, Vector2i(3, 3))
	var mm := Minimap.new()
	mm.sea = w.sea_level
	mm.top = w.size_y
	# The middle chunk, else the first other one with columns both under a crown and in the open where the map
	# samples them (which ones those are is up to how the trees happen to stand).
	var key := Vector2i(-1, -1)
	var leafy := Vector2i(-1, -1)
	var bare := Vector2i(-1, -1)
	for k: Vector2i in [Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(2, 1),
			Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]:
		var cols := _map_columns(w, k)
		if cols[0].x >= 0 and cols[1].x >= 0:
			key = k
			leafy = cols[0]
			bare = cols[1]
			break
	_check(key.x >= 0, "the chunk has columns under a crown and in the open")
	if key.x < 0:
		mm.free()
		return
	mm.paint_chunk(w, key)
	var img: Image = mm.regions[Vector2i.ZERO].image
	var crown := img.get_pixelv(leafy)
	img.set_pixelv(bare, Color.RED)
	img.set_pixelv(leafy, Color.BLUE)
	mm.paint_chunk(w, key, true)
	var drawn := img.get_pixelv(leafy)
	_check(Vector3(drawn.r - crown.r, drawn.g - crown.g, drawn.b - crown.b).length() < 0.02,
		"a crown grown in is drawn on the map: %s, %s" % [drawn, crown])
	_check(img.get_pixelv(bare) == Color.RED, "a column in the open keeps what the map showed")
	mm.free()


## Land as the minimap reads it for a compass: player 7's things and claims are the player's own.
class OwnLand:
	var copy := {"claims": {}}

	func mine(by: int) -> bool:
		return by == 7

	func own(claim: Dictionary) -> bool:
		return mine(claim.by)

	func color(_claim: Dictionary) -> Color:
		return Color.GREEN


## A compass keeps at the minimap's edge the nearest of each kind of the player's own things
## (not another's) while none of that kind is on the map, and their land while none of it is;
## without a compass, nothing.
func _test_compass_homes() -> void:
	var mm := Minimap.new()
	mm.land = OwnLand.new()
	_check(Minimap.home_kind("tools:workbench") == "station" and Minimap.home_kind("tools:chest") == "chest"
		and Minimap.home_kind("tools:grass_mat") == "bed" and Minimap.home_kind("core:campfire") == "fire"
		and Minimap.home_kind("tools:compass") == "", "a compass knows beds, fires, chests and stations")
	mm.set_marks([{"item": "tools:workbench", "cell": Vector3i(300, 10, 0), "by": 7},
		{"item": "tools:workbench", "cell": Vector3i(100, 10, 0), "by": 7},
		{"item": "tools:grass_mat", "cell": Vector3i(-100, 10, 0), "by": 3},
		{"item": "tools:chest", "cell": Vector3i(-300, 10, 0), "by": 7},
		{"item": "tools:chest", "cell": Vector3i(10, 10, 10), "by": 7}])
	_check(mm.homes.size() == 4, "only the player's own things are kept for a compass: %s" % [mm.homes])
	mm.land.copy.claims[1] = {"by": 7, "center": Vector3i(0, 10, 200)}
	mm.land.copy.claims[2] = {"by": 3, "center": Vector3i(0, 10, -150)}
	var rect := Rect2(0, 0, 78, 78)
	var edge := mm.edge_homes(rect, Vector2.ZERO, 1.0)
	_check(edge.size() == 2 and edge.all(func(h: Array) -> bool: return not rect.has_point(h[0])),
		"the nearest workbench and the own land are kept at the edge, the chest on the map is not: %s" % [edge])
	_check(edge.any(func(h: Array) -> bool: return h[0].x > 78.0 and h[0].x < 100.0)
		and edge.any(func(h: Array) -> bool: return h[0].y > 78.0 and h[1] == Color.GREEN),
		"towards the nearer workbench to the east and the own land to the south: %s" % [edge])
	# The wind rose: its north ray red at the top when turned north up, at the right turned a quarter.
	var up := Minimap.rose_image(0.0)
	var right := Minimap.rose_image(PI / 2.0)
	var mid := (Minimap.ROSE_SIDE - 1) / 2
	_check(up.get_pixel(mid, mid - 4) in Minimap.ROSE_NORTH and up.get_pixel(mid, mid + 4) in Minimap.ROSE_SOUTH
		and right.get_pixel(mid + 4, mid) in Minimap.ROSE_NORTH and right.get_pixel(mid - 4, mid) in Minimap.ROSE_SOUTH
		and up.get_pixel(0, 0).a == 0.0, "the wind rose's north ray points the way it is turned")
	var even := true
	for y in Minimap.ROSE_SIDE:
		for x in Minimap.ROSE_SIDE:
			even = even and (up.get_pixel(x, y).a > 0.0) == (up.get_pixel(Minimap.ROSE_SIDE - 1 - y, x).a > 0.0)
	_check(even, "the wind rose's rays are all as long, its shape the same turned a quarter")
	# The water compass keeps only the bed and the fire, and shows no rose (`compass.keeps`, `compass.rose`).
	var water := Items.get_item("tools:water_compass")
	_check(water.get("compass", {}).get("points", false) and water.get("compass", {}).get("keeps", []) == ["bed", "fire"] and not water.get("compass", {}).get("rose", true)
		and Items.get_item("tools:compass").get("compass", {}).get("keeps", ["x"]).is_empty(), "the water compass keeps the bed and the fire only")
	mm.set_compass(true, ["bed", "fire"], false)
	_check(mm.edge_homes(rect, Vector2.ZERO, 1.0).is_empty(), "a compass of the bed and the fire keeps no workbench nor land")
	mm.set_marks([{"item": "tools:grass_mat", "cell": Vector3i(-200, 10, 0), "by": 7}])
	_check(mm.edge_homes(rect, Vector2.ZERO, 1.0).size() == 1, "but keeps the own bed far off")
	mm.free()


## What earlier visits of a server's world saw of others (Seen) is on the maps as what is told now, under it: the marks,
## the banners and the signs' words, never kept at the edge for a compass; what is forgotten goes from them.
func _test_map_seen() -> void:
	var mm := Minimap.new()
	mm.land = OwnLand.new()
	mm.seen = Seen.new()
	mm.seen.take({"things": {Vector2i(0, 0): [["tools:chest", Vector3i(4, 10, 6), 3], ["tools:sign", Vector3i(8, 10, 6), 3, "Beware"],
		["tools:banner", Vector3i(2, 10, 2), 3]], Vector2i(5, 0): [["tools:chest", Vector3i(84, 10, 6), 3]]}})
	var bench := {"item": "tools:workbench", "cell": Vector3i(300, 10, 0), "by": 7}
	var raft := ["tools:raft", Vector3(10.0, 0.0, 20.0), false]
	mm.set_marks([bench], [], [raft])
	_check(mm.marks == [[Vector2i(5, 7), "tools:chest"], [Vector2i(9, 7), "tools:sign"], [Vector2i(85, 7), "tools:chest"],
		[Vector2i(301, 1), "tools:workbench"], [Vector2i(20, 40), "tools:raft", false]], "what was seen is marked, under what is told: %s" % [mm.marks])
	_check(mm.signs == [[Vector2i(9, 7), "Beware"]] and mm.banners == [Vector3i(2, 10, 2)] and mm.homes.size() == 1,
		"with the words of a sign and the banners, none of it the player's own: %s, %s, %s" % [mm.signs, mm.banners, mm.homes])
	mm.seen.take_told(Vector2i(0, 0))
	mm.set_marks([bench])
	_check(mm.marks == [[Vector2i(85, 7), "tools:chest"], [Vector2i(301, 1), "tools:workbench"]] and mm.signs.is_empty() and mm.banners.is_empty(),
		"what the server told anew is not remembered any more: %s" % [mm.marks])
	mm.free()


## The way walked lately (Trail): a straight walk is one piece of line, a turn adds a point, a jump starts a new
## piece, points older than KEEP go, and the save gives the same line back.
func _test_trail() -> void:
	var t := Trail.new()
	for x in 41:
		t.walk(1.0, Vector2i(x, 0))
	_check(t.cells.size() == 2, "a straight walk is one piece of line: %s" % [t.cells])
	for z in range(1, 21):
		t.walk(1.0, Vector2i(40, z))
	_check(t.cells.size() == 3 and t.cells[1] == Vector2(40.5, 0.5), "a turn adds a point: %s" % [t.cells])
	t.walk(1.0, Vector2i(400, 400))
	_check(t.cells.size() == 4 and t.starts[3] == 1 and t.runs(4).size() == 2, "a jump starts a new piece")
	# The map's pixels: from (40.5, 0.5) to (40.5, 20.5) is map pixels (20, 0)..(20, 10), the first one the line
	# before has; dotted 2 on, 2 off.
	_check(t.pixels[2].size() == 20 and t.pixels[2][0] == Vector2(20, 1.5) and t.pixels[2][19] == Vector2(21, 10.5)
		and t.dashed[2].size() == 10, "the line from a point lays the map's pixels to it, the dots every other two: %s" % [t.pixels[2]])
	t.walk(1.0, Vector2i(410, 400))
	_check(t.runs(4).size() == 2 and t.runs(4, Trail.KEEP, true).size() == 2, "two pieces: %s" % [t.runs(4)])
	var back := Trail.new()
	back.from_dict(JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(back.cells == t.cells and back.starts == t.starts and back.pixels == t.pixels, "the save gives the trail back")
	t.walk(Trail.KEEP + 1.0, Vector2i(410, 404))
	t.walk(1.0, Vector2i(410, 410))
	_check(t.cells.size() == 2 and t.starts[0] == 1 and t.pixels[0].size() == 2, "points older than half an hour go, the first left its own pixel: %s" % [t.cells])
	_check(back.runs(4).all(func(r: Array) -> bool: return (r[0] as PackedVector2Array).size() % 2 == 0 and r[1] >= 0.0 and r[1] <= 1.0),
		"each run has a line and an age")


## A bell rung by the player or a teammate (Main.bell_rang) is marked on the maps for its time: rung
## again it is one mark kept longer, and gone once its time is over.
func _test_bell_calls() -> void:
	var mm := Minimap.new()
	var at := Vector3(100.25, 3.0, -40.75)
	mm.call_at(at, 60.0)
	mm.call_at(at, 90.0)
	var now := Time.get_ticks_msec() / 1000.0
	_check(mm.calls.size() == 1 and mm.calls[0][0] == Vector2i(200, -82) and mm.calls[0][1] > now + 80.0,
		"a bell rung twice is one mark, kept for the later time: %s" % [mm.calls])
	_check(mm.is_processing(), "its waves are drawn each frame while they run")
	var ring: Array = Minimap.TeamMarksDraw.ring_pixels(5)
	_check(ring.has(Vector2i(5, 0)) and ring.has(Vector2i(0, -5)) and ring.all(func(q: Vector2i) -> bool:
		return absf(Vector2(q).length() - 5.0) < 1.0), "a wave is a ring of pixels round the bell")
	mm.calls[0][2] = now - 10.0
	mm._process(0.0)
	_check(not mm.is_processing(), "and the minimap sleeps again once they are over")
	mm.calls[0][1] = now - 1.0
	mm._drop_calls()
	_check(mm.calls.is_empty(), "and forgotten once its time is over")
	_check(Minimap.BELL_MARK.all(func(row: String) -> bool: return row.length() == Minimap.BELL_MARK.size()),
		"the bell's mark is square")
	mm.free()


## The map's pixels of chunk `key` of `w` (its columns Minimap.STEP apart): [the last under a crown, the last in the
## open], (-1, -1) for none.
func _map_columns(w: WorldData, key: Vector2i) -> Array:
	var leafy := Vector2i(-1, -1)
	var bare := Vector2i(-1, -1)
	var ch = w.chunk_at(key.x * WorldData.CHUNK, key.y * WorldData.CHUNK)
	for z in range(0, WorldData.CHUNK, Minimap.STEP):
		for x in range(0, WorldData.CHUNK, Minimap.STEP):
			var px := Vector2i(key.x * Minimap.CHUNK_PX + x / Minimap.STEP, key.y * Minimap.CHUNK_PX + z / Minimap.STEP)
			if ch.leaf[WorldData.col_of(key.x * WorldData.CHUNK + x, key.y * WorldData.CHUNK + z)] != 0:
				leafy = px
			else:
				bare = px
	return [leafy, bare]


## The whole map open on a touch screen `phone` UI pixels large.
func _whole_map(phone: Vector2) -> MapView:
	var screen := Control.new()
	screen.size = phone
	var map := MapView.new()
	map.minimap = Minimap.new()
	map.touch = true
	screen.add_child(map)
	map._ready()
	map.visible = true
	map.fit()
	# Out of the tree no container gives its parts their sizes.
	map.well.size = phone - Vector2(80, 120)
	return map


## The whole map's window takes the screen, and its fingers: a pinch, a finger alone (what stands where in it:
## save_test, _whole_map).
func _test_map_fit() -> void:
	var map := _whole_map(Vector2(400, 820))
	var screen: Control = map.get_parent()
	_check(map.panel.size == screen.size - 2 * Vector2(MapView.MARGIN, MapView.MARGIN) and map.drawn == 1.0,
		"the map's window is as large as the screen: %s" % map.panel.size)
	# A pinch, then the fingers lifted one after the other: the one left a moment
	# longer does not drag the map.
	var a := Vector2(150, 400)
	var b := Vector2(250, 400)
	_touch(map, 0, a, true)
	_touch(map, 1, b, true)
	_drag(map, 0, a + Vector2(-40, 0))
	_drag(map, 1, b + Vector2(40, 0))
	_touch(map, 1, b + Vector2(40, 0), false)
	var held := map.centre
	_drag(map, 0, a + Vector2(-40, 60))
	_touch(map, 0, a + Vector2(-40, 60), false)
	_check(map.centre == held, "the finger left after a pinch does not move the map")
	# One finger alone drags it by as far as it moved.
	_touch(map, 0, a, true)
	_drag(map, 0, a + Vector2(20, 0))
	_drag(map, 0, a + Vector2(40, 0))
	_touch(map, 0, a + Vector2(40, 0), false)
	_check(map.centre.x < held.x and is_equal_approx(map.centre.y, held.y), "one finger drags the map")
	map.minimap.free()
	screen.free()
	# A key is measured as its words in the player's language.
	_check(UiStyle.text_width("[a_tap_places_a_marker]") == UiStyle.text_width(Lang.t("[a_tap_places_a_marker]")),
		"a key measures as its words")


## What the maps show (backlog 2к item 6): a kind switched off in the map's window is left off the maps (signs are
## not tapped), told to be kept in the settings, and the setting's value is read back without unknown ids; a new
## marker placed while the markers are off switches them on again.
func _test_map_layers() -> void:
	var map := _whole_map(Vector2(400, 820))
	var mm: Minimap = map.minimap
	_check(MapView.MapLayers.KINDS.all(func(k: Array) -> bool: return mm.shows(k[0])), "everything is shown at first")
	var told := []
	map.layers.changed.connect(func(off: Array) -> void: told.assign(off))
	map.toggle_layers()
	_check(map.layers.visible, "its button opens the window")
	map.layers.set_shown("signs", false)
	map.layers.set_shown("trail", false)
	_check(told == ["signs", "trail"] and not mm.shows("signs") and not mm.shows("trail") and mm.shows("markers"),
		"the kinds switched off go off the maps: %s" % [told])
	mm.signs = [[Vector2i(10, 10), "Дом"]]
	var r := Rect2(0, 0, 200, 200)
	_check(mm.sign_at(Minimap.to_screen(Vector2(10, 10), r, Vector2(10, 10), 1.0), r, Vector2(10, 10), 1.0).is_empty(),
		"a sign switched off is not tapped")
	_check(Minimap.kind_of_mark([Vector2i.ZERO, Items.SACK, true]) == "sacks"
		and Minimap.kind_of_mark([Vector2i.ZERO, "core:raft", true]) == "boats"
		and Minimap.kind_of_mark([Vector2i.ZERO, "core:campfire"]) == "things"
		and Minimap.kind_of_mark([Vector2i.ZERO, "core:grave_headstone"]) == "graves", "each mark has its kind")
	var kinds := {"tools:door": "parts", "tools:window": "parts", "tools:fence": "parts", "tools:wicket": "parts", "tools:stairs": "parts",
		"tools:table": "decor", "tools:rug": "decor", "tools:scarecrow": "decor", "tools:chest": "things", "tools:cupboard": "things",
		"tools:workbench": "things", "tools:wooden_bed": "things", "tools:bell": "things", "animals:fox_den": "lairs",
		"animals:molehill": "lairs", "tools:sign": "signs", "tools:boundary_post": "land"}
	for id: String in kinds:
		_check(Minimap.kind_of_thing(id) == kinds[id], "%s is of the kind %s, not %s" % [id, kinds[id], Minimap.kind_of_thing(id)])
	var at_first: Array = MapView.MapLayers.parse(Settings.DEFAULTS.map_hidden)
	_check(at_first == ["lairs", "parts", "decor"] and ",".join(at_first) == Settings.DEFAULTS.map_hidden,
		"at first the maps leave out what matters little: %s" % [at_first])
	_check(MapView.MapLayers.parse("trail,,nothing,bells") == ["trail", "bells"], "the setting keeps only known kinds")
	map.tap(Vector2(5, 5))
	_check(not map.layers.visible, "a tap on the map closes the window")
	map.markers = Markers.new()
	map.layers.set_shown("markers", false)
	map.tap(map.well.size * 0.5)
	_check(mm.shows("markers"), "a new marker brings the markers back")
	map.minimap.free()
	map.get_parent().free()


## What the names of the land (PlaceNames) and the map read of Main.
class NamesGame:
	extends RefCounted
	var place_names = null
	var markers = null
	var player = null
	var settings = null
	var bot = null
	var hud = null
	var link = self
	var clock = self
	var net = self
	var asked: Array = []

	func my_id(_none: int) -> int:
		return 1

	func now() -> float:
		return 5.0

	func request(kind: String, args: Array) -> void:
		asked.append([kind, args])


## The window of a spot of the map: what is changed in it is a draft until «Apply», which is off while there is nothing to
## apply or it may not be; the bin puts all back; shown to everyone a marker becomes a name of the land.
func _test_map_draft() -> void:
	var map := _whole_map(Vector2(400, 820))
	var game := NamesGame.new()
	var marks := Markers.new()
	game.markers = marks
	game.place_names = MapView.PlaceNames.new(game)
	map.game = game
	map.markers = marks
	var mid := map.well.size * 0.5
	map.tap(mid)
	_check(map.editing == -1 and not map._apply.disabled and map._remove.disabled, "a new spot may be set at once")
	map._pick_icon("home")
	map._on_name("Home")
	map._pick_color(2)
	_check(marks.count() == 0 and not map._remove.disabled, "what is changed is a draft")
	map.tap(mid)
	_check(map.editing == -2 and marks.count() == 0, "a tap aside leaves it")
	map.tap(mid)
	_check(map._name.text == "" and map._draft.icon == "", "and forgets it")
	map._pick_icon("home")
	map._on_name("Home")
	map.apply()
	_check(marks.count() == 1 and marks.list[0].name == "Home" and marks.list[0].icon == "home" and map.editing == -2,
		"«Apply» sets it all: %s" % [marks.list])
	map._show_popup(0)
	_check(map._apply.disabled, "a marker as it is has nothing to apply")
	map._on_name("House")
	_check(not map._apply.disabled and marks.list[0].name == "Home", "a changed one has")
	map._on_name("Home")
	_check(map._apply.disabled, "put back, nothing again")
	map._on_name("House")
	map._toggle_pin()
	_check(marks.list[0].pinned and marks.list[0].name == "Home" and not map._apply.disabled, "the pin acts at once, the rest waits")
	map._on_name("Home")
	_check(map._apply.disabled, "and the pin alone leaves nothing to apply")
	map._pick_who(MapView.ALL)
	_check(map._apply.disabled and map._note.text == Lang.t("[name_only_where_you_are]") and not map._icon_grid.visible, "a name only where one is")
	var cell: Vector2i = marks.list[0].cell
	var p := Vector2i(floori(cell.x / 4.0), floori(cell.y / 4.0))
	game.place_names.take_here([["lake", cell, true, p, 1, PackedByteArray([1])]], false)
	map.names_changed()
	_check(not map._apply.disabled and map._note.text == Lang.t("[becomes_the_lakes_name]"), "by a lake with none it may be: " + map._note.text)
	map.apply()
	_check(game.asked.size() == 1 and game.asked[0][1] == ["lake", cell, "Home"] and marks.count() == 1, "the server is asked")
	game.place_names.take([["lake", cell, 4, "Home", 2, "Bo", 5.0]], false)
	map._show_land(game.place_names.given.keys()[0])
	_check(map._sign_text.text == "Lake Home" and not map._name.visible and not map._remove.visible and map._apply.disabled,
		"another's name is told, and nothing may be done but pinning: " + map._sign_text.text)
	map._toggle_pin()
	_check(map._apply.disabled and marks.place_pins.size() == 1, "which is done at once")
	# A sign's long line goes on to the next one: the window stays as large as with a short one, its words all in it.
	map._sign = [cell, "Meadow\nTall grass, clover, sedge, sundew, mimosa, puffballs, a fairy ring of mushrooms"]
	map.editing = -3
	map._begin()
	var long := map._sign_text.custom_minimum_size
	_check(map._sign_text.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART and long.x < map.WORDS_WIDTH + 20
		and long.y >= 4 * UiStyle.font().get_height(UiStyle.FONT_SIZE), "a sign's long words are wrapped, with room for each line: %s" % long)
	map._sign = [cell, "Meadow"]
	map._begin()
	_check(map._sign_text.autowrap_mode == TextServer.AUTOWRAP_OFF and map._sign_text.custom_minimum_size == Vector2.ZERO,
		"a short one takes its own room")
	map._hide_popup()
	map._show_popup(0)
	map._remove_marker()
	_check(marks.count() == 0 and map.editing == -1 and map._name.text == "" and not map._draft.pin, "the bin takes the marker off, the window is a new spot's")
	map._pick_icon("ore")
	map._toggle_pin()
	_check(marks.count() == 1 and marks.list[0].pinned and marks.list[0].icon == "ore" and map.editing == 0 and map._apply.disabled,
		"a new spot pinned is set as the window has it")
	map.minimap.free()
	map.get_parent().free()


## Where each test finger is, so a drag carries its `relative` as the engine's do.
var _at := {}


## A left click on `label` pressed at `from` and let go at `to` (its own pixels).
func _tap_name(label: Label, from: Vector2, to: Vector2) -> void:
	for at: Vector2 in [from, to]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = at == from and not label.has_meta("tap_at")
		e.position = at
		e.global_position = at
		label.gui_input.emit(e)


## Finger `index` put on the whole map at `at` (its well's pixels) or lifted there.
func _touch(map: MapView, index: int, at: Vector2, down: bool) -> void:
	_at[index] = at
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = down
	map._input(e)
	map.well.gui_input.emit(e)


func _drag(map: MapView, index: int, at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = at
	e.relative = at - (_at.get(index, at) as Vector2)
	_at[index] = at
	map.well.gui_input.emit(e)


## The glint over the menu's name keeps going on its own clock with no landscape behind
## (it froze once the landscape faded), and the New Year hat is worn 15 December to 15 January.
func _test_menu_glint() -> void:
	var title := TextureRect.new()
	title.texture = load("res://assets/ui/logo.png")
	title.size = LogoPlaces.SIZE
	MenuGlint.hat_override = 0
	# A test before it may have worked behind the menu in this very frame.
	Calm._worked_in = -10
	var glint = MenuGlint.new(title)
	var seen := {}
	for i in 40:
		glint.advance(0.1)
		seen[glint.logo_material.get_shader_parameter("sweep") >= 0.0] = true
	_check(seen.has(true) and seen.has(false), "the glint crosses the name and rests, frame after frame")
	_check(title.get_child_count() == 0, "no hat out of its season")
	_check(title.texture.get_size() == LogoPlaces.SIZE and load(MenuGlint.LETTERS_PICTURE).get_size() == LogoPlaces.SIZE
		and glint.size == ((LogoPlaces.SIZE + Vector2.ONE * 2.0 * LogoPlaces.GLOW_PAD) / 4.0).ceil() * 4.0,
		"the logo, its letters and their light are of one make: %s, %s" % [title.texture.get_size(), glint.size])
	MenuGlint.hat_override = 1
	var worn = MenuGlint.new(title)
	worn.advance(0.1)
	_check(title.get_child_count() == 1 and title.get_child(0).position.x > LogoPlaces.LETTERS.end.x - 1.0,
		"in its season the hat is on the board's end, past the letters: %s" % [title.get_children().map(func(n: Node) -> Vector2: return n.position)])
	worn.free()
	for d: Array in [[12, 14, false], [12, 15, true], [12, 31, true], [1, 1, true], [1, 15, true], [1, 16, false], [7, 1, false]]:
		_check(MenuGlint.hat_season({"month": d[0], "day": d[1]}) == d[2], "the hat on %d.%d: %s" % [d[1], d[0], d[2]])
	MenuGlint.hat_override = -1
	glint.free()
	title.free()


## With work going on behind the menu (Calm) its sparrow and its glint begin only once the work has seen that they are about
## to and the browser builds no program, and the sparrow sits a while after each move.
func _test_menu_moves() -> void:
	var title := TextureRect.new()
	title.texture = load("res://assets/ui/logo.png")
	title.size = LogoPlaces.SIZE
	var menu = MenuBackdrop.new(null)
	menu._title = title
	menu._sparrow = Control.new()
	menu._sparrow_hit = Control.new()
	var glint = MenuGlint.new(title)
	var swept := func() -> bool: return glint.logo_material.get_shader_parameter("sweep") >= 0.0
	Calm._moved_in = -10
	Calm.work(true)
	menu._bird_do = "gone"
	menu._move_sparrow(60.0)
	_check(menu._bird_do == "gone" and Calm.moving(), "the sparrow tells it is about to move, and waits")
	menu._move_sparrow(0.1)
	_check(menu._bird_do == "gone", "as long as a program is under way")
	glint.advance(60.0)
	_check(not swept.call(), "so does the glint")
	Calm._built_in = -10
	menu._move_sparrow(0.1)
	glint.advance(0.0)
	_check(menu._bird_do == "fly" and swept.call(), "then both go")
	menu._move_sparrow(60.0)
	_check(menu._bird_do == "sit" and menu._bird_left >= 1.0, "the sparrow sits after it, for the work to go on")
	Calm._worked_in = -10
	Calm._moved_in = -10
	var did := {}
	for i in 200:
		menu._move_sparrow(3.0)
		did[menu._bird_do] = true
	_check(did.has("hop") and did.has("peck") and Calm.moving(), "with no work it moves as it likes: %s" % [did.keys()])
	Calm._moved_in = -10
	for n: Node in [menu._sparrow, menu._sparrow_hit, glint, menu, title]:
		n.free()


## The sparrow on the menu's name (the way into the playtest switches) stays when the world
## chosen was played without the sparrow's bundle: the menu then finds no such creature
## loaded, at the start too (the record is read from the bundle on disk), and after.
func _test_menu_sparrow() -> void:
	MenuBackdrop._sparrow_kept = []
	var cold = MenuBackdrop.new(null)
	cold._take_sparrow({})
	_check(cold._sparrow_picture != null and cold._sparrow_frames > 1 and cold._sparrow_views == 3,
		"the menu's sparrow comes from the bundle on disk with no sparrow loaded")
	MenuBackdrop._sparrow_kept = []
	var first = MenuBackdrop.new(null)
	first._take_sparrow(AiRules.menu_species())
	_check(first._sparrow_picture != null and first._sparrow_frames == cold._sparrow_frames
		and first._sparrow_walk == cold._sparrow_walk, "the menu's sparrow from the creatures loaded is the one on disk")
	var again = MenuBackdrop.new(null)
	again._take_sparrow({})
	_check(again._sparrow_picture == first._sparrow_picture and again._sparrow_views == first._sparrow_views,
		"the menu's sparrow stays with no sparrow in the creatures loaded")
	# Its hop is made with the wings folded: crouched, up in the air as it sits, crouched again.
	_check(first._sparrow_crouch == 19 and cold._sparrow_crouch == 19 and again._sparrow_crouch == 19,
		"the sparrow crouches in the first frame of its hop: %d, %d, %d" % [first._sparrow_crouch, cold._sparrow_crouch, again._sparrow_crouch])
	first._bird_do = "hop"
	var ground: float = LogoPlaces.BOARD.position.y + MenuBackdrop.FEET
	var shown := []
	for part: float in [0.05, 0.3, 0.5, 0.7, 0.95]:
		first._bird_left = MenuBackdrop.HOP_TIME * (1.0 - part)
		var place: Array = first._bird_place()
		shown.append([place[1], place[0].end.y < ground])
	_check(shown == [[19, false], [0, true], [0, true], [0, true], [19, false]],
		"the sparrow on the logo hops with no beat of its wings: [frame, in the air] %s" % [shown])
	for m in [cold, first, again]:
		m.free()


## The menu's painted sky is one list of triangles. Each of its rectangles drawn by itself was a thing of the canvas, 1650
## on a phone and 15 400 on a 4K screen, and a canvas that fills its buffer to the last place is lost and may stop the
## engine (docs/CONTRIBUTOR_RULES.md, `item_buffer_size`): mended in the browser's engine alone, so a PC's buffers keep
## the engine's own room. The sky is made here with nothing to draw on: a rectangle that goes past the list is an error.
func _test_menu_sky() -> void:
	var menu = MenuBackdrop.new(null)
	for full: Rect2 in [Rect2(-2, -2, 1924, 1084), Rect2(-2, -23, 404, 872)]:
		for h: float in [12.0, 23.0]:
			menu._sky_hour = h
			menu._sky = MenuBackdrop.sky_at(h)
			menu._make_sky(full)
			var corners: PackedVector2Array = menu._sky_points
			var box := Rect2(corners[0], Vector2.ZERO)
			for p in corners:
				box = box.expand(p)
			_check(box.encloses(full), "the menu's sky at %.0f o'clock covers the window %s: %s" % [h, full, box])
			_check(menu._sky_colors.size() == corners.size() and menu._sky_indices.size() * 4 == corners.size() * 6
				and Array(menu._sky_indices).max() == corners.size() - 1, "two triangles a rectangle of the menu's sky")
			_check(corners.size() / 4 > full.size.x * 3.5 and corners.size() / 4 < full.size.x * 4.5,
				"the sky is made anew, not added to the last: %d rectangles %.0f wide" % [corners.size() / 4, full.size.x])
	menu.free()
	const ROOM := "rendering/gl_compatibility/item_buffer_size"
	_check(ProjectSettings.get_setting(ROOM) == 16384 and ProjectSettings.get_setting(ROOM + ".web") == 2048,
		"a canvas has buffers for 2048 things in a browser alone, where tools/web_patch.py draws the full ones: %s, %s" % [
		ProjectSettings.get_setting(ROOM), ProjectSettings.get_setting(ROOM + ".web")])


## Each vibration pattern is pulses and pauses that start and end with a pulse, short,
## with strengths in 0..1 and a step of the setting; the old on/off setting turned off
## stays off as a step.
func _test_vibration() -> void:
	var bad := []
	for id: String in Vibration.PATTERNS:
		var p: Array = Vibration.PATTERNS[id]
		var steps: Array = p[0]
		var strengths: Array = p[1] if p[1] is Array else [p[1]]
		var total := 0
		for ms in steps:
			total += int(ms)
		if steps.size() % 2 == 0 or total > 700 or steps.any(func(ms: int) -> bool: return ms <= 0) \
				or strengths.any(func(a: float) -> bool: return a <= 0.0 or a > 1.0) \
				or not p[2] in [Vibration.IMPORTANT, Vibration.USUAL, Vibration.ALL]:
			bad.append(id)
	_check(bad.is_empty(), "the vibration patterns are short pulses with strengths and a step (%s)" % [bad])
	_check(not Vibration.allows({}, Vibration.IMPORTANT), "a stand-in for the game buzzes nothing")
	var rumbles := []
	for v in Vibration.ThunderShape.ENVELOPES.size():
		var r: Array = Vibration.rumble_steps(Vibration.ThunderShape.of(v), 1.0, 1.0)
		var total := 0
		for ms in r[0]:
			total += int(ms)
		rumbles.append(total)
		_check(r[0].size() % 2 == 1 and r[0].size() <= Vibration.WEB_MOST and r[1].size() == (r[0].size() + 1) / 2
			and r[0][2] == Vibration.HIT_PULSE and r[1][1] >= r[1][-1],
			"thunder %d is felt as a sharp pulse and a boom that fades (%s)" % [v, r[0]])
	_check(rumbles.min() >= 500 and rumbles.max() <= 2000,
		"the thunders are felt short, «ту-дууух» (%s ms)" % [rumbles])
	var struck := []
	for v in Vibration.ThunderShape.ENVELOPES.size():
		var shape: Dictionary = Vibration.ThunderShape.of(v)
		var at: float = Vibration.ThunderShape.peak(v)
		var r: Array = Vibration.rumble_steps(shape, 1.0, 0.5, at, true)
		if at < 0.0 or at >= shape.span or r[0][1] > 1 or r[0][2] != Vibration.STRIKE_PULSE or r[1][1] != 1.0:
			struck.append(v)
	_check(struck.is_empty(), "a thunder whose bolt is on the screen is felt at full strength at once (%s)" % [struck])
	var was: String = Settings.path
	Settings.path = "user://test_vibration.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("game", "vibrate", false)
	cfg.save(Settings.path)
	var s := Settings.new(null)
	s.load()
	_check(s.values.vibration == Vibration.OFF, "the vibration turned off before its steps stays off")
	cfg = ConfigFile.new()
	cfg.set_value("game", "vibration", 9)
	cfg.save(Settings.path)
	s = Settings.new(null)
	s.load()
	_check(s.values.vibration == Settings.DEFAULTS.vibration, "a step not offered is left as it comes")
	DirAccess.remove_absolute(Settings.path)
	Settings.path = was


## «Поиск» inside a list's top (the user's plan, 2026-12-05): hidden until the list is pulled
## down; out, the rows make room under it and the list keeps its size; empty, it goes once
## scrolled past the top; with words, it stays; it matches a name in the game's language, in
## English and by its key; a cross empties it. Built out of the tree: the bar's bounds by hand.
func _test_pull_search() -> void:
	var parent := VBoxContainer.new()
	var list := ScrollContainer.new()
	list.size = Vector2(200, 200)
	list.custom_minimum_size = Vector2(200, 200)
	parent.add_child(list)
	var rows := Control.new()
	rows.custom_minimum_size = Vector2(200, 1000)
	list.add_child(rows)
	var bar := list.get_v_scroll_bar()
	bar.max_value = 1000
	bar.page = 200
	var drag = DragScroll.new()
	list.add_child(drag)
	drag._ready()
	var field = PullSearch.new(drag)
	field.mount()
	var told := [0]
	field.changed.connect(func() -> void: told[0] += 1)
	var box: Control = parent.get_child(0)
	_check(box.get_child(0) == list and field.get_parent().get_parent() == box and list.custom_minimum_size.y == 200.0,
		"the field stands over the list, in its frame: the list keeps its height")
	_check(not field.open and field.matches("Stone axe") and drag.short_pull, "it starts hidden, hides nothing, a short list is pulled too")
	field.text = "axe"
	_check(field.words() == "" and field.matches("Bone needle"), "words in a hidden field search nothing")
	field.text = ""
	drag.pulled.emit()
	var room: MarginContainer = rows.get_parent()
	_check(field.open and told[0] == 1 and room.get_theme_constant("margin_top") == PullSearch.ROOM,
		"a pull brings it out, the rows make room under it (%d)" % told[0])
	# Turned up by a wheel nothing was stretched: the rows stay where they were, the list just past the field.
	field._scrolled()
	_check(field.open and list.scroll_vertical == PullSearch.ROOM, "and it is not put away on its way out (%d)" % list.scroll_vertical)
	field.text = " AXE "
	_check(field.matches("Stone axe") and field.matches("Axe handle") and not field.matches("Bone needle"),
		"it matches a name anywhere, regardless of case and spaces")
	_check(field.pinned(), "with words it is pinned")
	# Out of the tree the bar tells nobody it moved: the scroll is told by hand.
	list.scroll_vertical = 300
	field._scrolled()
	_check(field.open, "with words, the list scrolled down keeps it")
	field.text = ""
	list.scroll_vertical = 0
	list.scroll_vertical = PullSearch.ROOM - 10
	field._scrolled()
	_check(field.open, "empty, it scrolls with the rows while part of it shows")
	list.scroll_vertical = PullSearch.ROOM + 30
	field._scrolled()
	_check(not field.open and room.get_theme_constant("margin_top") == 0 and list.scroll_vertical == 30,
		"empty, scrolled past the top it goes and the rows keep their place (%d)" % list.scroll_vertical)
	drag.pulled.emit()
	field.text = "axe"
	field.put_away()
	_check(not field.open and field.text == "", "put away, it empties and hides")
	_check(field.clear_button_enabled, "a cross at its end empties it")
	field.enabled = false
	drag.pulled.emit()
	_check(not field.open and not drag.short_pull, "turned off, a pull shows nothing")
	# Found by its English name and by its key in any language.
	var was := Lang.code
	Lang.use("ru")
	var hay := PullSearch.haystack("[materials.items.iron_ore]")
	_check(hay.contains("iron ore") and hay.contains("железн"), "a name is found in the game's language, in English and by its key: %s" % hay.replace("\n", " | "))
	if was != "":
		Lang.use(was)
	else:
		TranslationServer.remove_translation(Lang._table)
		Lang._table = null
		Lang.code = ""
	parent.free()


## The craft tab's search, over every recipe this world can make, in English and Russian: a
## thing a recipe makes is found by its name (also when the recipe is named otherwise: «Стрелы»
## for «стрела»), a thing one becomes finds that recipe (cider: the apple juice fermented in the
## barrel), a thing no recipe makes finds the recipes that take it, and a thing neither makes
## nor takes is told to be in «Книга знаний».
func _test_craft_search() -> void:
	var was := Lang.code
	var recipes: Array = Crafting.RECIPES.filter(func(r: Dictionary) -> bool: return Crafting.possible(r))
	for code: String in ["en", "ru"]:
		Lang.use(code)
		var makes := {}
		var takes := {}
		for r: Dictionary in recipes:
			makes[r.makes] = true
			for key: String in r.needs:
				if not key.begins_with(Crafting.GROUP):
					takes[key] = true
		var lost := []
		for id: String in Items.IDS:
			var words := Lang.t(Items.title(id)).to_lower()
			var hits := CraftPanel.search_hits(recipes, words)
			var ok := false
			for r: Dictionary in recipes:
				if not hits.has(r.id):
					continue
				if makes.has(id) and (r.makes == id or Lang.t(r.title).to_lower().contains(words)):
					ok = true
				elif not makes.has(id) and (r.needs.has(id) or CraftPanel.search_names(r).any(
						func(t: String) -> bool: return Lang.t(t).to_lower().contains(words))):
					ok = true
			if not ok and (makes.has(id) or takes.has(id)):
				lost.append("%s «%s»" % [id, words])
		_check(lost.is_empty(), "%s: every thing is found by its name in the craft tab: %s" % [code, ", ".join(lost.slice(0, 12))])
	Lang.use("ru")
	var cider := CraftPanel.search_hits(recipes, "сидр")
	_check(recipes.any(func(r: Dictionary) -> bool: return cider.has(r.id) and r.makes == "plants:apple_juice"),
		"«сидр» finds the apple juice that ferments into it: %s" % [cider.keys()])
	_check(CraftPanel.search_hits(recipes, "cider").size() == cider.size(), "and «cider» the same")
	if was != "":
		Lang.use(was)
	else:
		TranslationServer.remove_translation(Lang._table)
		Lang._table = null
		Lang.code = ""


## A list flicked flies on and slows to a stop; pulled past an end it stretches less than
## the finger went and springs back; a flick into an end bounces and comes back to rest
## there; the wheel glides; a list whose rows fit neither scrolls nor stretches. Built
## out of the tree: the bar's bounds are set by hand, time is stepped by hand.
func _test_fling() -> void:
	var list := ScrollContainer.new()
	list.size = Vector2(200, 200)
	var rows := Control.new()
	rows.custom_minimum_size = Vector2(200, 1000)
	list.add_child(rows)
	var bar := list.get_v_scroll_bar()
	bar.max_value = 1000
	bar.page = 200
	var drag = DragScroll.new()
	list.add_child(drag)
	drag._ready()
	drag.now_ms = 1000
	# A flick up by 120 px in 60 ms.
	drag._finger = 0
	drag.dragged = true
	drag._scroll_from = 100.0
	for i in 7:
		drag.now_ms = 1000 + i * 10
		drag._drag_to(100.0 + i * 20.0)
	drag._finger = -1
	drag._lift()
	_check(drag.moving() and drag._speed > 1000.0, "a flick flies on (%.0f px/s)" % drag._speed)
	var at := list.scroll_vertical
	for i in 30:
		drag.step(1.0 / 60.0)
	_check(list.scroll_vertical > at + 100, "the list goes on after the finger lifts (%d → %d)" % [at, list.scroll_vertical])
	for i in 300:
		drag.step(1.0 / 60.0)
	_check(not drag.moving() and list.scroll_vertical <= 800, "and slows to a stop within the list (%d)" % list.scroll_vertical)
	# Pulled 100 px past the top: stretched less, back to 0 when let go; the lift tells
	# `pulled` (PullSearch shows its field), a short pull does not.
	var pulls := [0]
	drag.pulled.connect(func() -> void: pulls[0] += 1)
	list.scroll_vertical = 0
	drag._finger = 0
	drag.dragged = true
	drag._drag_to(-20.0)
	drag._finger = -1
	drag._lift()
	_check(pulls[0] == 0, "a short pull down tells nothing (%d)" % drag.stretch())
	drag._stop()
	drag._finger = 0
	drag.dragged = true
	drag.now_ms = 5000
	drag._drag_to(-100.0)
	_check(drag.stretch() < 0 and drag.stretch() > -100 and rows.position.y > 0.0,
		"pulled past the top the list stretches less than the finger went (%d)" % drag.stretch())
	_check(list.scroll_vertical == 0, "and its scroll stays at the top")
	drag.now_ms = 5200
	drag._finger = -1
	drag._lift()
	for i in 120:
		drag.step(1.0 / 60.0)
	_check(drag.stretch() == 0 and not drag.moving() and is_zero_approx(rows.position.y),
		"let go, it springs back (%d)" % drag.stretch())
	_check(pulls[0] == 1, "and a long pull down tells `pulled` once (%d)" % pulls[0])
	# A fast flick into the end bounces a little past it and rests at the end.
	list.scroll_vertical = 700
	drag._fly(4000.0, DragScroll.FRICTION)
	var most := 0
	for i in 180:
		drag.step(1.0 / 60.0)
		most = maxi(most, drag.stretch())
	_check(most > 0 and most <= roundi(DragScroll.BOUNCE * 200.0) + 1, "a flick into the end bounces a little (%d px)" % most)
	_check(list.scroll_vertical == 800 and drag.stretch() == 0 and not drag.moving(), "and rests at the end")
	# The wheel glides an eighth of the list a notch.
	list.scroll_vertical = 0
	drag.wheel(1.0)
	for i in 120:
		drag.step(1.0 / 60.0)
	_check(absi(list.scroll_vertical - 25) <= 2, "a notch of the wheel glides an eighth of the list (%d)" % list.scroll_vertical)
	# glide_to: smoothly to the row, slowing as it comes, never past it; a touch stops it.
	list.scroll_vertical = 0
	drag.glide_to(500.0)
	var path := []
	for i in 90:
		drag.step(1.0 / 60.0)
		path.append(list.scroll_vertical)
	_check(int(path[2]) > 0 and int(path[2]) < 500 and int(path[9]) < 500, "glide_to moves on over several frames (%s)" % [path.slice(0, 10)])
	_check(path.max() == 500 and list.scroll_vertical == 500 and drag.stretch() == 0 and not drag.moving(), "and rests at its row (%d)" % list.scroll_vertical)
	drag.glide_to(5000.0)
	for i in 120:
		drag.step(1.0 / 60.0)
	_check(list.scroll_vertical == 800 and not drag.moving(), "a row past the end glides only to the end (%d)" % list.scroll_vertical)
	drag.glide_to(0.0)
	drag.step(1.0 / 60.0)
	drag._stop()
	var held := list.scroll_vertical
	drag.step(1.0 / 60.0)
	_check(held > 0 and held < 800 and list.scroll_vertical == held and not drag.moving(), "a touch stops the glide where it is (%d)" % held)
	# Rows that fit: no scroll, no stretch.
	bar.max_value = 200
	list.scroll_vertical = 0
	drag._finger = 0
	drag._drag_to(-80.0)
	drag._drag_to(80.0)
	_check(list.scroll_vertical == 0 and drag.stretch() == 0, "a list whose rows fit neither scrolls nor stretches")
	drag._finger = -1
	drag._lift()
	drag._stop()
	# With `short_pull` (a PullSearch) it stretches down past its top and tells `pulled`.
	drag.short_pull = true
	var shown: int = pulls[0]
	drag._finger = 0
	drag.dragged = true
	drag._scroll_from = 0.0
	drag._drag_to(-120.0)
	_check(drag.stretch() < 0 and list.scroll_vertical == 0, "with short_pull a short list stretches down (%d)" % drag.stretch())
	drag._finger = -1
	drag._lift()
	_check(pulls[0] == shown + 1, "and the pull tells `pulled`")
	for i in 120:
		drag.step(1.0 / 60.0)
	drag._drag_to(80.0)
	_check(drag.stretch() == 0, "but not up")
	drag.short_pull = false
	# A drag let go lower than it took hold tells `went_down`; one up does not.
	bar.max_value = 1000
	var downs := [0]
	drag.went_down.connect(func() -> void: downs[0] += 1)
	list.scroll_vertical = 300
	drag._finger = 0
	drag.dragged = true
	drag._scroll_from = 300.0
	drag._track = [[drag.now_ms, 300.0]]
	drag._drag_to(250.0)
	drag._finger = -1
	drag._lift()
	drag._stop()
	_check(downs[0] == 0, "a drag up tells no `went_down`")
	drag._finger = 0
	drag.dragged = true
	drag._scroll_from = 250.0
	drag._track = [[drag.now_ms, 250.0]]
	drag._drag_to(320.0)
	drag._finger = -1
	drag._lift()
	drag._stop()
	_check(downs[0] == 1, "a drag down tells `went_down` (%d)" % downs[0])
	bar.max_value = 200
	drag._finger = -1
	drag._lift()
	_check(not drag.moving(), "nor flies")
	list.free()


## «Что нового»: the build run before this one is remembered, the changes since it are new, a
## build merged later is newer and brings the changes merged after this one.
func _test_updates() -> void:
	var keep := [Updates.path, Updates.latest, Updates.before, Updates.before_version, Updates.seen, Updates._asked]
	Updates.path = "user://test_versions.cfg"
	DirAccess.remove_absolute(Updates.path)
	var c1 := {"pr": 1, "merged": "2026-11-01T10:00:00Z", "text": "a"}
	var c2 := {"pr": 2, "merged": "2026-11-02T10:00:00Z", "text": "b"}
	var c3 := {"pr": 3, "merged": "2026-11-03T10:00:00Z", "text": "c"}
	var old := {"version": "0.3.1", "merged": c1.merged, "changes": [c1]}
	var now := {"version": "0.3.2", "changes": [c2, c1]}
	Updates._noted = false
	Updates.note_run(old)
	_check(Updates.before == "" and not Updates.is_new(c1, old), "the first run has nothing new")
	Updates._noted = false
	Updates.note_run(now)
	_check(Updates.merged_of(now) == c2.merged, "a build without \"merged\" takes its newest change's")
	_check(Updates.before_version == "0.3.1" and Updates.is_new(c2, now) and not Updates.is_new(c1, now),
		"the change since the build run before is new, the older one is not")
	Updates._noted = false
	Updates.note_run(now)
	_check(Updates.before_version == "0.3.1" and Updates.is_new(c2, now), "a second run of the same build keeps it")
	Updates.latest = {}
	_check(not Updates.take({"version": "0.3.1", "merged": c1.merged, "changes": [c1]}, now)
		and not Updates.newer(), "an older build is no update")
	_check(not Updates.take(null, now) and not Updates.take({"merged": c3.merged}, now), "a broken file is no update")
	_check(Updates.take({"version": "0.3.3", "merged": c3.merged, "changes": [c3, c2, c1]}, now)
		and Updates.newer(), "a build merged later is an update")
	var coming := Updates.coming(now)
	_check(coming.size() == 1 and coming[0].pr == 3, "the update brings only the changes after this build")
	_check(Updates.unseen(), "an update the player has not looked at has a dot on the way to it")
	Updates.see()
	_check(Updates.newer() and not Updates.unseen(), "«Что нового» opened, the update is still there and its dot is out")
	Updates.seen = ""
	Updates.forget()
	Updates.note_run(now)
	_check(not Updates.unseen(), "in the next run too")
	Updates.take({"version": "0.3.4", "merged": "2026-11-04T10:00:00Z", "changes": [c3]}, now)
	_check(Updates.unseen(), "a build newer yet lights it again")
	# Asked for till the answer, or till there is none: a menu gone first leaves the asking to the next one.
	Updates._asked = false
	var asks := Updates.new()
	Updates._asker = asks
	_check(Updates.asking() and Updates.busy(), "a newer build is asked for")
	asks.free()
	_check(not Updates.busy() and not Updates._asked, "the menu gone before the answer, none is awaited and the next one asks")
	asks = Updates.new()
	Updates._asker = asks
	var told := [0]
	asks.answered.connect(func() -> void: told[0] += 1)
	asks._on_answer(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())
	_check(told[0] == 1 and not Updates.busy() and Updates._asked, "no answer is told too, and asked for no more in this run")
	asks.free()
	Updates.loading = true
	_check(Updates.busy() and not Updates.asking(), "nor is all there while the newer build loads")
	Updates.loading = false
	DirAccess.remove_absolute(Updates.path)
	Updates.path = keep[0]
	Updates.latest = keep[1]
	Updates.before = keep[2]
	Updates.before_version = keep[3]
	Updates.seen = keep[4]
	Updates._asked = keep[5]
	Updates._noted = false


func _test_typed_coords() -> void:
	_check(SettingsMenu.parse_coords("-2627", "-1974") == Vector2i(-2627, -1974), "typed coordinates are read")
	_check(SettingsMenu.parse_coords("x -2627, y -1974", "") == Vector2i(-2627, -1974), "a pasted line fills both")
	_check(SettingsMenu.parse_coords("5", "") == null, "one number is not a place")
	_check(SettingsMenu.parse_coords("", "abc") == null, "letters are not a place")
	_check(SettingsMenu.parse_coords("99999999", "1") == null, "too far is refused")
	_check(SettingsMenu.parse_coords("4294967301", "1") == null, "a number longer than a cell holds too")


## «Данные для теста» shows the errors of the last run's log logged before its last lines
## (RunReport.engine_errors): each once, with the engine's "at:" line under it, at most ENGINE_ERRORS.
func _test_last_log_errors() -> void:
	var lines := PackedStringArray(["Godot Engine v4.5.1.stable.official",
		"Vulkan 1.4.295 - Forward Mobile - Using Device #0: Qualcomm - Adreno (TM) 840",
		"ERROR: vkCreateGraphicsPipelines failed with error -13.",
		"   at: render_pipeline_create (drivers/vulkan/rendering_device_driver_vulkan.cpp:5000)",
		"fps 60",
		"ERROR: vkCreateGraphicsPipelines failed with error -13.",
		"   at: render_pipeline_create (drivers/vulkan/rendering_device_driver_vulkan.cpp:5000)",
		"SHADER ERROR: Unknown identifier in expression: 'tile'.",
		"fps 61"])
	var found := RunReport.engine_errors(lines)
	_check(found.size() == 3 and found[0].begins_with("ERROR: vkCreateGraphicsPipelines") and found[1].strip_edges().begins_with("at:")
		and found[2].begins_with("SHADER ERROR:"), "the last run's errors come once each, with where they were: %s" % [found])
	var many := PackedStringArray()
	for i in RunReport.ENGINE_ERRORS + 5:
		many.append("ERROR: error %d" % i)
	_check(RunReport.engine_errors(many).size() == RunReport.ENGINE_ERRORS, "at most ENGINE_ERRORS of the last run's errors are shown")
	_check(RunReport.engine_errors(PackedStringArray(["fps 60", "main menu shown"])).is_empty(), "a log with no error shows none")


## A button that removes itself at a tap (a page rebuilt) is still the GUI's control of
## that finger: the touch's drags and release are kept from the GUI, so the engine does not
## ask the removed control `can_process()` («!is_inside_tree()», v0.5.1005), and only till
## the finger is up; a finger that went down on no control, or on one already freed, is
## the GUI's. (The tests run before the tree: a control kept in it is not tried here.)
func _test_touch_guard() -> void:
	var guard := TouchGuard.new()
	var box := VBoxContainer.new()
	var b := Button.new()
	box.add_child(b)
	var t := InputEventScreenTouch.new()
	t.index = 1
	t.pressed = true
	var pressed := guard.held(t, b)
	box.remove_child(b)
	var d := InputEventScreenDrag.new()
	d.index = 1
	var dragged := guard.held(d, null)
	var up := t.duplicate() as InputEventScreenTouch
	up.pressed = false
	_check(not pressed and dragged and guard.held(up, null) and not guard.held(up, null),
		"a touch on a control removed under the finger is kept from the GUI till it is up")
	guard.held(t, null)
	_check(not guard.held(d, null) and not guard.held(up, null), "a touch on no control is the GUI's")
	guard.held(t, b)
	b.free()
	_check(not guard.held(d, null) and not guard.held(up, null), "a touch on a control freed is the GUI's")
	var m := InputEventMouseButton.new()
	m.pressed = true
	var b2 := Button.new()
	box.add_child(b2)
	var m_pressed := guard.held(m, b2)
	box.remove_child(b2)
	var m_up := m.duplicate() as InputEventMouseButton
	m_up.pressed = false
	_check(not m_pressed and guard.held(m_up, null) and not guard.held(m_up, null),
		"a click on a control removed under the mouse is kept from the GUI till it is up")
	b2.free()
	box.free()


## A text field takes the keys as the press lifts over it, as a button acts (TextField's
## cover, a Button acting at the lift, away while the field is edited); a lift on its cross
## empties it. Built out of the tree: the engine's press and lift are the cover's own.
func _test_field_on_lift() -> void:
	var f := Kit.field("", 120.0)
	f.clear_button_enabled = true
	f.size = Vector2(120, 24)
	var cover: Button = f.get_child(0, true)
	_check(cover != null and cover.action_mode == BaseButton.ACTION_MODE_BUTTON_RELEASE
		and cover.focus_mode == Control.FOCUS_NONE and cover.visible, "a field not edited is under a cover acting at the lift")
	f.focus_entered.emit()
	_check(not cover.visible, "the cover is away while the field is edited")
	f.focus_exited.emit()
	_check(cover.visible, "and back once it lets the keys go")
	f.text = "axe"
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = true
	m.position = Vector2(20, 12)
	cover.gui_input.emit(m)
	cover.pressed.emit()
	_check(f.text == "axe", "a lift on the text keeps it")
	m.position = Vector2(f.size.x - 3, 12)
	cover.gui_input.emit(m)
	cover.pressed.emit()
	_check(f.text == "", "a lift on the cross empties the field")
	f.free()
	# In a list that scrolls by finger, a drag from the field being edited keeps its caret.
	var list := ScrollContainer.new()
	list.add_child(DragScroll.new())
	var g := Kit.field("", 120.0)
	list.add_child(g)
	g.text = "stone axe"
	g.caret_column = 3
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.global_position = Vector2(50, 50)
	g.gui_input.emit(press)
	g.caret_column = 7
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.global_position = Vector2(50, 50 + DragScroll.DEADZONE + 4)
	g.gui_input.emit(move)
	_check(g.caret_column == 3 and not g.has_selection(), "a drag from a field in a list keeps its caret where it was")
	g.caret_column = 5
	var lift := press.duplicate() as InputEventMouseButton
	lift.pressed = false
	g.gui_input.emit(lift)
	_check(g.caret_column == 3, "and its lift too")
	g.caret_column = 6
	g.gui_input.emit(press)
	g.gui_input.emit(lift)
	_check(g.caret_column == 6, "a tap on it is the field's own")
	list.free()


## A window over a list that scrolls by finger keeps the touch (the user, 2026-12-21: the bag
## scrolled under the settings): a later sibling that takes the mouse, a parent's later
## sibling, a canvas layer above; one that ignores the mouse, or stands beside, does not.
func _test_covered_lists() -> void:
	var top := Node.new()
	var layer := CanvasLayer.new()
	top.add_child(layer)
	var hud := Control.new()
	hud.size = Vector2(400, 400)
	layer.add_child(hud)
	var bag := Control.new()
	bag.size = Vector2(400, 400)
	hud.add_child(bag)
	var list := ScrollContainer.new()
	list.size = Vector2(200, 200)
	bag.add_child(list)
	var at := Vector2(100, 100)
	_check(not Covered.at(list, at), "a free list takes the finger")
	var settings := PanelContainer.new()
	settings.position = Vector2(50, 50)
	settings.size = Vector2(300, 300)
	hud.add_child(settings)
	_check(Covered.at(list, at), "a window over it keeps the touch")
	_check(not Covered.at(list, Vector2(20, 20)), "beside the window the list is free")
	settings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_check(not Covered.at(list, at), "a window ignoring the mouse lets it through")
	var button := Button.new()
	button.position = Vector2(-10, -10)
	button.size = Vector2(40, 40)
	settings.add_child(button)
	_check(Covered.at(list, Vector2(45, 45)) and not Covered.at(list, at), "its button takes the touch where it stands")
	settings.clip_contents = true
	_check(not Covered.at(list, Vector2(45, 45)), "but not where its clipped window hides it")
	settings.free()
	var shade := Control.new()
	shade.size = Vector2(400, 400)
	shade.visible = false
	hud.add_child(shade)
	_check(not Covered.at(list, at), "a hidden shade covers nothing")
	shade.visible = true
	_check(Covered.at(list, at), "the pause's shade over the bag keeps every touch")
	shade.free()
	var under := Control.new()
	under.size = Vector2(400, 400)
	hud.add_child(under)
	hud.move_child(under, 0)
	_check(not Covered.at(list, at), "a window under the bag covers nothing")
	under.free()
	var above := CanvasLayer.new()
	above.layer = layer.layer + 1
	top.add_child(above)
	var death := Control.new()
	death.size = Vector2(400, 400)
	above.add_child(death)
	_check(Covered.at(list, at), "a canvas layer above keeps it")
	above.layer = layer.layer - 1
	_check(not Covered.at(list, at), "one below does not")
	above.layer = layer.layer
	_check(Covered.at(list, at), "and one of the same layer added later does")
	top.free()

## SlotDrag (sorting the bag by hand): a press that moves at once is the list's; one held
## still for LIFT_MS on a full cell takes the stack up (the list lets go of the finger) and
## drops it on the cell under it; held at the foot the list glides down, armed only once the
## finger went toward it; a drop off the cells drops nothing; a cell outside the list (`far`)
## takes a drop too.
func _test_slot_drag() -> void:
	_check(SlotDrag.edge_speed(60.0, 120.0, true, true) == 0.0, "no glide in the middle of the list")
	_check(SlotDrag.edge_speed(0.0, 120.0, true, true) == -SlotDrag.EDGE_SPEED
		and SlotDrag.edge_speed(130.0, 120.0, true, true) == SlotDrag.EDGE_SPEED, "the fastest at the edges and past them")
	var mid := SlotDrag.edge_speed(120.0 - 15.0, 120.0, true, true)
	_check(mid > 0.0 and mid < SlotDrag.EDGE_SPEED * 0.5, "slower nearer the middle (%.0f)" % mid)
	_check(SlotDrag.edge_speed(0.0, 120.0, false, true) == 0.0, "never toward an edge not armed")
	var list := ScrollContainer.new()
	list.size = Vector2(200, 120)
	var rows := Control.new()
	rows.custom_minimum_size = Vector2(200, 400)
	list.add_child(rows)
	var cells := []
	for k in 10:
		var c = HotbarSlot.new(40)
		c.position = Vector2(0, 40 * k)
		c.size = Vector2(40, 40)
		rows.add_child(c)
		cells.append(c)
	var bar := list.get_v_scroll_bar()
	bar.max_value = 400
	bar.page = 120
	var scroll = DragScroll.new()
	list.add_child(scroll)
	scroll._ready()
	var drag = SlotDrag.new()
	drag.cells = func() -> Array: return cells
	# Cells 0..4 hold something.
	drag.can_lift = func(c: Control) -> bool: return cells.find(c) < 5
	list.add_child(drag)
	drag._ready()
	var drops := []
	drag.dropped.connect(func(a: Control, b: Control) -> void: drops.append([cells.find(a), cells.find(b)]))
	var at := func(p: Vector2) -> Vector2: return list.get_global_transform() * p
	var t := [1000]
	var wait := func(ms: int) -> void:
		t[0] += ms
		drag.now_ms = t[0]
		drag.step(ms / 1000.0)
	drag.now_ms = t[0]
	# Moved at once: the list's drag.
	scroll.dragged = false
	drag.press(-2, at.call(Vector2(20, 20)), false)
	drag.move(-2, at.call(Vector2(20, 40)))
	wait.call(SlotDrag.LIFT_MS + 10)
	_check(not drag.carrying(), "a press that moves at once scrolls, it takes nothing up")
	drag.release(-2, at.call(Vector2(20, 40)))
	# Beside the cells, or on an empty one: nothing to take up.
	scroll.dragged = false
	drag.press(-2, at.call(Vector2(20, 220)), false)
	_check(not drag.pressed(), "a press on an empty cell holds nothing where it is")
	wait.call(SlotDrag.LIFT_MS + 10)
	_check(not drag.carrying(), "an empty cell takes nothing up")
	drag.release(-2, at.call(Vector2(20, 220)))
	# Held: taken up, carried down a cell and dropped.
	scroll._finger = -2
	scroll.dragged = false
	drag.press(-2, at.call(Vector2(20, 20)), false)
	wait.call(SlotDrag.LIFT_MS - 50)
	_check(not drag.carrying() and drag.pressed(), "not before LIFT_MS, though the cells keep their stacks from the press on")
	wait.call(60)
	_check(drag.carrying() and scroll._finger == -1 and scroll.dragged, "held still it takes the stack up, the list lets the finger go")
	drag.move(-2, at.call(Vector2(20, 70)))
	drag.release(-2, at.call(Vector2(20, 70)))
	_check(drops == [[0, 1]] and not drag.pressed(), "dropped on the cell under it (%s)" % [drops])
	# Taken up and let go where it was: nothing.
	drops.clear()
	scroll.dragged = false
	drag.press(-2, at.call(Vector2(20, 20)), false)
	wait.call(SlotDrag.LIFT_MS + 10)
	drag.release(-2, at.call(Vector2(20, 20)))
	_check(drops.is_empty() and not drag.carrying(), "let go on its own cell it goes nowhere")
	# A touch carries the copy a little above the finger: the cell under the copy is the target.
	scroll.dragged = false
	drag.press(0, at.call(Vector2(20, 60)), true)
	wait.call(SlotDrag.LIFT_MS + 10)
	drag.move(0, at.call(Vector2(20, 100)))
	drag.release(0, at.call(Vector2(20, 100)))
	_check(drops.is_empty(), "a touch aims with the copy above the finger: 40 px lower it is still over its own cell (%s)" % [drops])
	# Held at the foot after going toward it: the list glides down.
	list.scroll_vertical = 0
	scroll.dragged = false
	drag.press(-2, at.call(Vector2(20, 60)), false)
	wait.call(SlotDrag.LIFT_MS + 10)
	drag.move(-2, at.call(Vector2(20, 118)))
	for i in 30:
		wait.call(16)
	_check(list.scroll_vertical > 50, "held at the foot the list glides down (%d)" % list.scroll_vertical)
	drag.move(-2, at.call(Vector2(150, 60)))
	drag.release(-2, at.call(Vector2(150, 60)))
	_check(drops.is_empty() and not drag.carrying(), "let go off the cells it drops nothing")
	# Taken from the foot row: no glide until the finger went toward the foot.
	list.scroll_vertical = 0
	scroll.dragged = false
	drag.press(-2, at.call(Vector2(20, 110)), false)
	wait.call(SlotDrag.LIFT_MS + 10)
	drag.move(-2, at.call(Vector2(24, 110)))
	wait.call(500)
	_check(drag.carrying() and list.scroll_vertical == 0, "a stack taken at the foot does not set the list gliding at once")
	drag.cancel()
	# A cell outside the list (the HUD's hotbar, `far`): a stack carried there drops on it,
	# and the list does not glide while the finger is over it, past the list's foot.
	var holder := Control.new()
	var bar_cell = HotbarSlot.new(40)
	bar_cell.position = Vector2(0, 200)
	bar_cell.size = Vector2(40, 40)
	holder.add_child(bar_cell)
	drag.far = func() -> Array: return [bar_cell]
	var far_drops := []
	drag.dropped.connect(func(_a: Control, b: Control) -> void: far_drops.append(b))
	list.scroll_vertical = 0
	scroll.dragged = false
	drag.press(-2, at.call(Vector2(20, 20)), false)
	wait.call(SlotDrag.LIFT_MS + 10)
	drag.move(-2, at.call(Vector2(20, 100)))
	drag.move(-2, at.call(Vector2(20, 220)))
	for i in 10:
		wait.call(16)
	_check(list.scroll_vertical == 0, "over a cell outside the list it does not glide (%d)" % list.scroll_vertical)
	_check(not drag._lift_cell(at.call(Vector2(20, 220))), "nothing is taken up from a cell outside the list")
	drag.release(-2, at.call(Vector2(20, 220)))
	_check(far_drops == [bar_cell], "dropped on the cell outside the list (%s)" % [far_drops])
	# A cell cut off by the part of the list it folds with (FoldPart) is not there, whatever lies under it is.
	list.scroll_vertical = 0
	var folded := Control.new()
	folded.clip_contents = true
	folded.size = Vector2(200, 10)
	rows.add_child(folded)
	var cut = HotbarSlot.new(40)
	cut.size = Vector2(40, 40)
	folded.add_child(cut)
	var hit := func(y: float) -> Control: return SlotDrag._under(at.call(Vector2(20, y)), [cut, cells[0]])
	_check(hit.call(5) == cut and hit.call(20) == cells[0], "past the part's edge its cells take no stack")
	list.free()
	holder.free()

## The key table (Keys): the defaults, a rebinding taking the key from its other action, an
## emptied place, the hotbar keys, the names in the help, and the bindings kept and read back.
func _test_keys() -> void:
	Keys.reset()
	_check(Keys.action_of(KEY_W) == "walk_up" and Keys.action_of(KEY_UP) == "walk_up", "W and Up walk up")
	_check(Keys.action_of(KEY_ESCAPE) == "", "Esc is in no action")
	_check(Keys.action_of(KEY_K) == "book", "K opens the knowledge book")
	var seen := {}
	var twice := []
	for a: Array in Keys.ACTIONS:
		for k: int in a[3]:
			if seen.has(k):
				twice.append(k)
			seen[k] = true
	_check(twice.is_empty(), "no key is a default of two actions (%s)" % str(twice))
	var press := InputEventKey.new()
	press.pressed = true
	press.physical_keycode = KEY_3
	_check(Keys.slot_of(press) == 2 and Keys.hit(press, "slot_3"), "3 picks the third slot")
	_check(Keys.help().begins_with("WASD"), "the help starts with WASD")
	# F to jump: taken from «Рукой перед собой», which is left with none.
	var taken := Keys.bind("jump", 0, KEY_F)
	_check(taken == "act" and Keys.keys_of("act").is_empty(), "a key bound is taken from its other action")
	_check(Keys.keys_of("jump") == [KEY_F, KEY_SPACE], "the new key goes into its place, the old one moves on")
	_check(Keys.bind("jump", 0, KEY_ESCAPE) == "" and not KEY_ESCAPE in Keys.keys_of("jump"), "Esc is never bound")
	Keys.bind("jump", 1, KEY_NONE)
	_check(Keys.keys_of("jump") == [KEY_F], "an emptied place is gone")
	Keys.bind("slot_1", 0, KEY_K)
	press.physical_keycode = KEY_K
	_check(Keys.slot_of(press) == 0 and Keys.names("slot_1") == "K", "a slot's key rebound picks it and names it")
	var cfg := ConfigFile.new()
	Keys.save_to(cfg)
	Keys.reset()
	_check(Keys.are_defaults() and Keys.keys_of("jump") == [KEY_SPACE], "back to the defaults")
	cfg.set_value("keys", "nonsense", [KEY_Q])
	cfg.set_value("keys", "map", "M")
	Keys.load_from(cfg)
	_check(Keys.keys_of("jump") == [KEY_F] and Keys.keys_of("act").is_empty() and Keys.action_of(KEY_K) == "slot_1",
			"the bindings are read back")
	_check(Keys.keys_of("book").is_empty(), "a key bound by the player is not taken back by the knowledge book, K by default")
	_check(Keys.keys_of("map") == [KEY_M], "a broken binding is left out")
	Keys.reset()


## The game as the benchmark's plan and its torch in hand see it: the settings, a bag, the hands, the cheats and
## the asks sent (`said`, in order; an ask for a thing puts it in the bag).
class _BenchGame:
	var said: Array = []
	var bag := {}
	var settings := _BenchSettings.new(said)
	var net := _BenchNet.new(said, bag)
	var character := _BenchCharacter.new(bag)
	var controls := _BenchHands.new()
	var hud := _BenchHud.new()
	var effects := _BenchEffects.new()
	## Single player: the server in this process (the dig cases).
	var host := RefCounted.new()


class _BenchEffects:
	var always := false
	var alone := false

	func follow_always(on: bool) -> void:
		always = on

	func nearest_alone(on: bool) -> void:
		alone = on


class _BenchSettings:
	var said: Array
	var values := {"shadow_quality": 3, "pixel_scale": 2, "water_fx": 1, "sun_rays": true}
	var shadow_map := 0
	var noclip := false
	var DEFAULTS := {}
	var SHADOW_MAPS := [1024, 2048]
	var QUALITIES := [{}, {}, {}]
	var PIXEL_SIZES := [1, 1.5, 2, 3]
	var FPS_LIMITS := [0, -1, 20, 30, 40, 45, 60]
	var STEADY_FPS := -1

	func _init(log: Array) -> void:
		said = log

	func value(key: String) -> Variant:
		return values.get(key)

	func map_side(i: int, _quality: int) -> int:
		return SHADOW_MAPS[i]

	func send_cheats(once := {}) -> bool:
		said.append(["cheats", once])
		return true

	func may_cheat() -> bool:
		return true

	func apply() -> void:
		said.append(["apply", noclip])


class _BenchNet:
	var said: Array
	var bag: Dictionary

	func _init(log: Array, things: Dictionary) -> void:
		said = log
		bag = things

	func request(kind: String, args: Array) -> void:
		said.append(["ask", kind, args])
		bag[args[0]] = bag.get(args[0], 0) + 1


class _BenchCharacter:
	var bag: Dictionary

	func _init(things: Dictionary) -> void:
		bag = things

	func count(id: String) -> int:
		return bag.get(id, 0)


class _BenchHands:
	var hands: Array[String] = ["", ""]
	var active := 0

	func put_in_hand(id: String, hand: int, _say: bool) -> void:
		hands[hand] = id
		active = hand

	func set_active(hand: int) -> void:
		active = hand


class _BenchHud:
	var visible := true
	var open := false

	func refresh_bag() -> void:
		pass

	func bag_open() -> bool:
		return open

	func toggle_bag() -> void:
		open = not open


## The quick phrases (backlog 2ж item 2): their button shows them, a tap says the phrase's
## key as an ordinary line of chat and closes the field, and every phrase has words.
func _test_chat_phrases() -> void:
	var net := _ChatNet.new()
	var chat = ChatBox.new({"link": _ChatLink.new(), "net": net, "team": _ChatTeam.new()})
	chat._ready()
	chat.open(false)
	_check(chat.is_open() and not chat._phrases.visible, "the chat opens with its phrases folded")
	chat.toggle_phrases()
	_check(chat._phrases.visible and chat._phrases.get_child_count() == ChatBox.PHRASES.size(),
		"the button shows the %d phrases" % ChatBox.PHRASES.size())
	chat.field.text = "half a line"
	chat.say_phrase("[phrase_thanks]")
	_check(net.asked == [ChatBox.Protocol.CHAT, ["[phrase_thanks]"]], "a phrase goes as its key: %s" % [net.asked])
	_check(not chat.is_open() and not chat._phrases.visible and chat.field.text == "half a line",
		"a phrase said closes the field and its phrases, what was typed stays")
	for key: String in ChatBox.PHRASES:
		_check(Lang.is_key(key) and Lang.english().text_of(key) != key, "phrase %s has words" % key)
	# Under the state: more columns where the room over the field is low (a large interface on a phone).
	var columns := []
	for low: float in [400.0, 220.0, 130.0]:
		chat.place(Vector2(8, 480), 384, 480 - low)
		var rows := ceili(ChatBox.PHRASES.size() / float(chat._phrases.columns))
		var tall: float = rows * (chat._phrases.get_child(0).custom_minimum_size.y + ChatBox.PHRASE_GAP) - ChatBox.PHRASE_GAP
		_check(tall <= chat._open_room(), "the phrases stand in %.0f UI px: %.0f of %.0f" % [low, tall, chat._open_room()])
		columns.append(chat._phrases.columns)
	_check(columns[0] == 1 and columns[1] > 1 and columns[2] > columns[1], "one column where it has the room: %s" % [columns])
	chat.free()


## A server's requests, kept (the chat's phrases).
class _ChatNet:
	var asked := []

	func request(kind: String, args: Array) -> void:
		asked = [kind, args]


## Not in a team (the chat's whom button).
class _ChatTeam:
	func has_team() -> bool:
		return false


## A server link with a welcome, for the chat (ServerLink.my_id).
class _ChatLink:
	var welcome := {"id": 1}
	var join_url := "ws://x"

	func my_id(none := -1) -> int:
		return int(welcome.get("id", none))


## The mods' pictures read anew (a reload, a change of server) take their old places in
## the interface's atlas, so it does not grow a set of icons each time (audit UI-104).
func _test_atlas_reload() -> void:
	var img := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.RED)
	var first := UiAtlas.add(img, "test:reload")
	var tall := UiAtlas.texture().get_height()
	var place: Rect2 = first.region
	img.fill(Color.BLUE)
	var again := UiAtlas.add(img, "test:reload")
	_check(again == first and (again as AtlasTexture).region == place, "a picture added again by its key takes its place")
	var id := Items.with_tool("axe")
	var icon := ItemIcons.of_item(id)
	var end := Vector2i(UiAtlas._x, UiAtlas._y)
	for i in 4:
		ItemIcons.forget()
		ItemIcons.of_item(id)
	_check(icon != null and ItemIcons.of_item(id) == icon and Vector2i(UiAtlas._x, UiAtlas._y) == end and tall > 0,
		"and an item's icon read anew after a reload takes no more room")


## The floating stick (StickZone): a finger in its part of the screen brings the stick under
## itself, whole on the screen, moves it from there and sends it home when let go.
func _test_floating_stick() -> void:
	var hud := Control.new()
	hud.size = Vector2(400, 300)
	var stick := TouchStick.new()
	stick.size = Vector2(TouchStick.RADIUS * 2.0, TouchStick.RADIUS * 2.0)
	hud.add_child(stick)
	var zone := StickZone.new(stick)
	hud.add_child(zone)
	zone.position = Vector2(0, 150)
	zone.size = Vector2(200, 150)
	zone.home = Vector2(8, 180)
	stick.position = zone.home
	stick.floating = true
	_check(stick.mouse_filter == Control.MOUSE_FILTER_IGNORE, "a floating stick takes no touches of its own")
	var down := InputEventScreenTouch.new()
	down.index = 1
	down.pressed = true
	down.position = Vector2(100, 40)
	zone._gui_input(down)
	_check(stick.held() and stick.position == Vector2(100, 190) - stick.size * 0.5 and stick.value == Vector2.ZERO,
		"a finger in the zone holds the stick centred under it")
	down.position = Vector2(150, 140)
	var other := InputEventScreenTouch.new()
	other.index = 2
	other.pressed = true
	other.position = Vector2(20, 20)
	var at := stick.position
	zone._gui_input(other)
	_check(stick.position == at, "a second finger does not move a held stick")
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(100 + TouchStick.RADIUS * 2.0, 40)
	zone._gui_input(drag)
	_check(stick.value.is_equal_approx(Vector2.RIGHT), "its finger moving pushes the stick, up to its edge")
	var up := InputEventScreenTouch.new()
	up.index = 1
	zone._gui_input(up)
	_check(not stick.held() and stick.position == zone.home and stick.value == Vector2.ZERO, "let go, it goes home")
	down.index = 3
	down.position = Vector2(190, 145)
	zone._gui_input(down)
	_check(stick.position == Vector2(190 - TouchStick.RADIUS, hud.size.y - stick.size.y),
		"near the screen's edge it stands whole on the screen")
	_check(stick.value.length() > 0.5, "and points to the finger from there")
	up.index = 3
	zone._gui_input(up)
	stick.floating = false
	_check(stick.mouse_filter == Control.MOUSE_FILTER_STOP, "in its place it takes its touches again")
	hud.free()


class _FadeView:
	var idle := 0.0
	var grade_mat = null
	var graded = null
	var aod_shown := false

	func wake() -> void:
		idle = 0.0

	func show_aod(on: bool) -> void:
		aod_shown = on


class _FadeBody:
	var visible := true
	var sheet = null


class _FadeGame:
	var view := _FadeView.new()
	var player := _FadeBody.new()
	var render_toggles = null


class _FadeHud extends Control:
	var game := _FadeGame.new()
	var top_row: Control
	var hotbar: Control
	var minimap: Control
	var level_box
	var camera_box
	var camera_fold
	var photo_side
	var level_fold
	var _bag_meter
	var stick
	var action_button
	var _jump
	var shield_button
	var dash_button
	var dive_button
	var clock_panel
	var quick
	var pinned
	var pinned_errands
	var next_step
	var work_panel
	var pilot_panel
	var build_bar
	var farm_bar
	var _keys
	var chat
	var here_marks
	var beast_marks
	var way_marks
	var book_hint
	var toasts
	var _server_notes
	var vitals
	var bag_shown := false

	func bag_open() -> bool:
		return bag_shown

	func pause_open() -> bool:
		return false

	func system_menu_open() -> bool:
		return false


## The light on the interface's frames (UiLight): the game takes it by steps, so the interface is not drawn anew each
## frame; in a film (`smooth`) its strength, its colour and what is lit or not go over smoothly.
func _test_ui_light() -> void:
	var was := [UiLight.side, UiLight.place, UiLight.rise, UiLight.strength, UiLight.kind, UiLight.version, UiLight.spark_ms]
	UiLight.aim(Vector2(0.31, 0.6), 0.5, 0.9, false, false)
	var step := UiLight.side * UiLight.STEPS
	_check(is_equal_approx(step, roundf(step)), "the light stands at one of its steps")
	var drawn := UiLight.version
	UiLight.aim(Vector2(0.311, 0.6), 0.5, 0.91, false, false)
	_check(UiLight.version == drawn, "the sun a little on: the same step, nothing to draw")
	UiLight.smooth = true
	UiLight.aim(Vector2(0.31, 0.6), 0.5, 0.9, false, false)
	var before := UiLight.side
	drawn = UiLight.version
	UiLight.aim(Vector2(0.311, 0.6), 0.5, 0.91, false, false)
	_check(UiLight.side != before and absf(UiLight.side - before) < 0.01 and is_equal_approx(UiLight.strength, 0.91)
		and UiLight.version > drawn, "in a film it goes with the sun")
	for smooth: bool in [false, true]:
		UiLight.smooth = smooth
		var most := 0.0
		var last := []
		for k in 201:
			UiLight.side = k / 200.0
			var now := [UiLight.aside(), UiLight.turned()]
			for i in last.size():
				most = maxf(most, absf(now[i] - last[i]))
			last = now
		_check(most < 0.1 if smooth else most == 1.0, "the lit sides and a streak's tail turn at once, in a film by and by")
	UiLight.smooth = false
	UiLight.side = was[0]
	UiLight.place = was[1]
	UiLight.rise = was[2]
	UiLight.strength = was[3]
	UiLight.kind = was[4]
	UiLight.version = was[5]
	UiLight.spark_ms = was[6]


## The interface left alone (backlog 2м item 8): after 30 s the buttons fade, the minimap with them; after a
## minute, with the always-on screen chosen, the screen goes dark, the minimap goes and the world turns to flat
## colours for the outlines; a window open counts as not left alone; a tap wakes it all back.
func _test_hud_fade() -> void:
	var hud := _FadeHud.new()
	hud.top_row = Control.new()
	hud.hotbar = Control.new()
	hud.minimap = Control.new()
	for c: Control in [hud.top_row, hud.hotbar, hud.minimap]:
		hud.add_child(c)
	var fade := HudFade.new(hud)
	hud.add_child(fade)
	fade._ready()
	var view: _FadeView = hud.game.view
	view.idle = HudFade.FADE_AFTER + 1.0
	fade._process(0.1)
	_check(fade.shown == 1.0, "off by default: nothing fades")
	fade.set_mode(2)
	for i in 40:
		fade._process(0.1)
	_check(is_equal_approx(fade.shown, HudFade.FADED) and fade.dark == 0.0, "left 30 s: faded, not yet dark")
	_check(is_equal_approx(hud.hotbar.modulate.a, HudFade.FADED), "the hotbar fades")
	hud.bag_shown = true
	_check(fade.idle() == 0.0, "with the bag open the game is not left alone")
	hud.bag_shown = false
	view.idle = HudFade.AOD_AFTER + 1.0
	for i in 9:
		fade._process(0.1)
	_check(hud.game.player.visible and hud.minimap.modulate.a > 0.0, "going dark: nothing vanishes before the picture is black")
	for i in 30:
		fade._process(0.1)
	_check(fade.dark == 1.0 and fade.on_display(), "left a minute: the always-on screen stands")
	_check(not hud.game.player.visible, "the figure is gone, its outline stands for it")
	_check(hud.minimap.modulate.a == 0.0 and hud.top_row.modulate.a == 0.0, "the minimap and the buttons are gone")
	_check(view.aod_shown, "the world is drawn in flat colours")
	fade.wake()
	_check(view.idle == 0.0 and not fade.on_display(), "a tap wakes the game")
	for i in 20:
		fade._process(0.1)
	_check(fade.dark == 0.0 and fade.shown == 1.0 and not view.aod_shown, "and it all comes back")
	_check(hud.game.player.visible and hud.minimap.modulate.a == 1.0, "the figure and the minimap too")
	fade.set_mode(1)
	view.idle = HudFade.AOD_AFTER + 1.0
	for i in 40:
		fade._process(0.1)
	_check(fade.dark == 0.0 and is_equal_approx(fade.shown, HudFade.FADED), "«fade only»: never the always-on screen")
	fade.set_mode(0)
	view.idle = 0.0
	fade.held["aod"] = true
	for i in 30:
		fade._process(0.1)
	_check(fade.dark == 1.0 and not fade.on_display(), "held from «Эффекты и явления»: the always-on screen, with the setting off")
	fade.held.clear()
	for i in 30:
		fade._process(0.1)
	_check(fade.dark == 0.0 and fade.shown == 1.0, "let go, it is gone")
	RenderingServer.global_shader_parameter_set("aod_flat", 0.0)
	hud.free()
