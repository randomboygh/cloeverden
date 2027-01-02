extends "res://tests/scene_case.gd"
## Plays, saves and starts the game again without a screen: what the player dug, where
## they stood, the clock, the props, the explored map, the markers and a module's part
## of the player come back; the playtest page's teleport puts the player down; a sign's
## window and the chat answer touches as they should. The saves go to a test folder of
## their own. Run:
## godot --headless --path . --script res://tests/save_test.gd [-- --part story|windows]

const ChoreWay := preload("res://src/client/ui/map/chore_way.gd")
const TextEdges := preload("res://tests/text_edges.gd")
const CellFit := preload("res://tests/cell_fit.gd")
const Press := preload("res://src/client/common/press.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const SaveWriter := preload("res://src/shared/world/save_writer.gd")
const TestGround := preload("res://src/shared/world/test_manor.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Starts := preload("res://src/shared/content/starts.gd")
const Knowledge := preload("res://src/shared/game/player/knowledge.gd")
const VoxelSheet := preload("res://src/client/ui/editor/voxel_sheet.gd")
const Content := preload("res://src/shared/content/content.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const PinnedRecipe := preload("res://src/client/ui/hud/pinned_recipe.gd")
const PersonHints := preload("res://src/client/ui/character/person_hints.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")
const Dishes := preload("res://src/shared/content/dishes.gd")
const NearestSteps := preload("res://src/shared/game/player/nearest_steps.gd")
const WayWords := preload("res://src/client/ui/book/way_words.gd")
const AutoTool := preload("res://src/client/input/work/auto_tool.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const DuelBar := preload("res://src/client/ui/people/duel_bar.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const StoreSeek := preload("res://src/client/ui/bag/store_seek.gd")
const ThingLink := preload("res://src/client/ui/bag/thing_link.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const MainOptions := preload("res://src/client/ui/settings/main_options.gd")
const HostScreen := preload("res://src/client/ui/server/host_screen.gd")
const BenchFlock := preload("res://src/client/ui/bench/bench_flock.gd")
const Updates := preload("res://src/client/net/updates.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const UiFit := preload("res://src/client/common/ui_fit.gd")
const KeysFit := preload("res://src/client/common/keys_fit.gd")
const KitWindow := preload("res://src/client/ui/kit/window.gd")
const Dot := preload("res://src/client/ui/kit/dot.gd")
const FoldPart := preload("res://src/client/ui/kit/fold_part.gd")
const Works := preload("res://src/client/ui/editor/works.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const Books := preload("res://src/shared/game/people/books.gd")
const Blueprints := preload("res://src/shared/content/blueprints.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
const CardThings := preload("res://src/shared/game/player/card_things.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Felling := preload("res://src/shared/game/hands/felling.gd")
const Rules := preload("res://src/shared/game/rules.gd")
const DeathScreen := preload("res://src/client/ui/hud/death_screen.gd")
const ServerWords := preload("res://src/client/ui/server/server_words.gd")
const ChoiceRows := preload("res://src/client/ui/kit/choice_rows.gd")
const Motd := preload("res://src/shared/net/motd.gd")
const ServerFacts := preload("res://src/shared/net/server_facts.gd")
const ServerCard := preload("res://src/client/ui/server/server_card.gd")
const Music := preload("res://src/shared/game/people/music.gd")
const AwayWork := preload("res://src/shared/game/player/away_work.gd")
const MapKeeper := preload("res://src/client/map_keeper.gd")
const Minimap := preload("res://src/client/ui/map/minimap.gd")
const FirstDayRows := preload("res://src/client/ui/book/first_day_rows.gd")
const LastLog := preload("res://src/client/ui/debug/last_log.gd")
const NextStep := preload("res://src/client/ui/hud/next_step.gd")
const Rest := preload("res://src/client/rest.gd")
const ScriptOrder := preload("res://tools/script_order.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const PlayerKey := preload("res://src/client/net/player_key.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const CharacterCode := preload("res://src/shared/net/character_code.gd")
const Seal := preload("res://src/shared/net/seal.gd")
const ServerLink := preload("res://src/client/net/server_link.gd")
const ContinueAs := preload("res://src/client/ui/character/continue_as.gd")
const WorldHold := preload("res://src/shared/world/world_hold.gd")
const RunMark := preload("res://src/shared/world/run_mark.gd")
const WorldList := preload("res://src/client/ui/menu/world_list.gd")
const WorldFile := preload("res://src/client/ui/menu/world_file.gd")
const WorldToFile := preload("res://src/client/ui/menu/world_to_file.gd")
const CharactersWindow := preload("res://src/client/ui/character/characters_window.gd")
const OwnCharacters := preload("res://src/client/ui/character/own_characters.gd")
const SaveCharacter := preload("res://src/client/ui/character/save_character.gd")
const LoadCharacter := preload("res://src/client/ui/character/load_character.gd")
const CodeReminder := preload("res://src/client/ui/character/code_reminder.gd")
const HandWorld := preload("res://src/client/ui/menu/hand_world.gd")
const FileWorlds := preload("res://src/client/ui/menu/file_worlds.gd")
const CopiesWindow := preload("res://src/client/ui/menu/copies_window.gd")
const WorldBackups := preload("res://src/shared/world/world_backups.gd")
const TakeSaves := preload("res://src/client/ui/menu/take_saves.gd")
const LoadFile := preload("res://src/client/ui/menu/load_file.gd")
const TakeWorld := preload("res://src/client/ui/menu/take_world.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")
const SystemFileDialog := preload("res://src/client/ui/settings/system_file_dialog.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const ROOT := "user://test_saves/game"



## A module's part of the player (see SaveGame.track).
class Bag extends RefCounted:
	var items := {}

	func to_dict() -> Dictionary:
		return {"items": items}

	func from_dict(d: Dictionary) -> void:
		items = d.get("items", {})


## The build order is checked on the first world started (_check_build_order).
var _order_checked := false


func _initialize() -> void:
	_test_settings()
	PlayerKey.path = "user://test_player.key"
	_forget_player()
	_run()


## This device is a new one: it has neither a key pair nor a code.
func _forget_player() -> void:
	for file: String in [PlayerKey.path, PlayerCode.path()]:
		DirAccess.remove_absolute(file)
	PlayerCode.forget()


func _start() -> Node:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.skip_setup = true
	main.save_root = ROOT
	var phases := []
	main.phase_reached.connect(func(p: int) -> void: phases.append(p))
	root.add_child(main)
	var zone_checked := false
	while not main.ready_to_play:
		if not zone_checked and main.session != null and main.chunks.gen != null:
			# The menu's loading builds what the session makes, so the session must know
			# where the body is before the world is ready (the smoke test's path).
			zone_checked = true
			var zones: Array = main.session.zones()
			_check(zones.has(main.chunks._player_chunk()),
				"the server makes the world around the player's body before the world is ready")
		await process_frame
	if not _order_checked:
		_order_checked = true
		_check_build_order(main, phases)
	return main


## Main builds the game in its listed phases (audit UI-4): each reached once, in order, and
## each field a phase makes is there by then.
func _check_build_order(main: Node, phases: Array) -> void:
	var order: Array = main.Phase.values().slice(1)
	_check(phases == order and main.phase == main.Phase.PLAY, "Main reaches its phases in order: %s" % [phases])
	var missing := []
	for p: int in order:
		missing.append_array(main.missing(p))
	_check(missing.is_empty(), "every field a phase makes is there once it is reached: %s missing" % [missing])


## A world whose bundle is gone is not opened (audit DATA-3): the menu names the bundle,
## «Продолжить» cannot be pressed, nothing loads and the save stays as it was.
func _missing_bundle(store) -> void:
	var path: String = store.dir + "/" + WorldStore.WORLD
	var before := FileAccess.get_file_as_string(path)
	var meta: Dictionary = JSON.parse_string(before)
	meta.mods = Array(meta.mods) + ["gone/away"]
	store.write_json(WorldStore.WORLD, meta)
	var written := FileAccess.get_file_as_string(path)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.save_root = ROOT
	root.add_child(main)
	await _frames(3)
	_check(main.save.missing == ["gone/away"] and not main.save.has_save, "a world whose bundle is gone is not opened")
	var mm = main.menu
	mm.fill_page("top")
	_check(mm.buttons.play.disabled and mm.note != null and "gone/away" in mm.note.text,
		"«Продолжить» cannot be pressed and the note names the bundle")
	mm.play()
	main.begin_world()
	await _frames(5)
	_check(not main.world_started and main.world == null, "nothing loads")
	main.save.begin()
	main.save.flush()
	main.queue_free()
	await process_frame
	await process_frame
	_check(FileAccess.get_file_as_string(path) == written, "the save is left as it was")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(before)
	f.close()


func _touch(pos: Vector2, down: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.position = pos
	t.pressed = down
	Input.parse_input_event(t)



## A thing the build mode holds up (BuildMode.drag) never stays in the air: dropped when
## its stroke goes without a release, when another press comes while it is dragged, and
## when the last finger is up though the mouse's emulation missed it (the user's report
## of 2026-11-15: a thing set down with the finger held hung in the air).
func _held_props(main: Node) -> void:
	var before: Array = main.session.placed.things.map(func(t: Dictionary) -> Vector3i: return t.cell)
	main.host.player.inventory.add("tools:chest", 1)
	await _frames(2)
	_check(main.props.put_from_bag("tools:chest"), "a chest is set down in front of the player")
	var e: Dictionary = {}
	for t: Dictionary in main.placed.things:
		if t.item == "tools:chest" and t.cell != main.placed.things[0].cell:
			e = t
	if e.is_empty():
		_check(false, "the chest set down is in the client's copy")
		return
	main.build.enter("tools:chest")
	var held_up := func(how: String) -> void:
		main.props.hold_at(e, e.cell + Vector3i(1, 0, 0))
		main.build.dragged = e
		main.controls.stroke = {"button": MOUSE_BUTTON_LEFT, "dig": false, "pos": Vector2(1, 1), "held": true,
			"pending": false, "prop": e, "from": Vector2(1, 1), "ms": 0, "moved": true, "led": true, "to": null, "corner": null,
			"turn": int(e.get("turn", 0)), "shown": null, "grab": Vector3i.ZERO}
		_check(not main.props.standing(e), "a thing dragged is held up (%s)" % how)
	# Its stroke dropped with no release.
	held_up.call("stroke gone")
	main.controls.stroke = {}
	await _wait_ms(500)
	_check(main.props.standing(e), "a thing held up whose stroke is gone drops back")
	# Another press while it is dragged.
	held_up.call("second press")
	main.controls.tap(main.controls.active, Vector2(2, 2))
	await _wait_ms(500)
	_check(main.props.standing(e) and main.build.dragged.is_empty(), "a second press lets the thing dragged drop back")
	main.controls.stroke = {}
	# The finger lifted, the mouse's emulation still pressed (the middle button here: the
	# world does nothing with it).
	var was_touch: bool = main.controls.touch
	main.controls.set_touch(true)
	main.controls.fingers.clear()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_MIDDLE
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(2)
	held_up.call("finger up")
	main.controls.stroke.button = MOUSE_BUTTON_MIDDLE
	await _wait_ms(500)
	_check(main.props.standing(e) and main.controls.stroke.is_empty(), "a thing dragged drops back once no finger is down")
	press = press.duplicate()
	press.pressed = false
	Input.parse_input_event(press)
	main.controls.set_touch(was_touch)
	await _hold_to_put(main)
	await _door_nowhere(main)
	_cut_cells(main)
	main.build.leave()
	# What was set down here goes again: the scenes after this one set their own things on the same ground.
	for thing: Dictionary in main.session.placed.things.filter(func(t: Dictionary) -> bool: return not t.cell in before):
		main.session.placed.take_away(thing)
	await _frames(2)


## A ready blueprint held in the build mode shows as its ghost (CopyGhost) from the press to the release, under a real
## finger and under the mouse's button, also while it is taken from cell to cell (2026-12-22: one on a foundation did
## not show under a finger at all, 35 of 50 did not, and with a mouse any copy showed one frame in seven).
func _held_blueprint(main: Node) -> void:
	var was_touch: bool = main.controls.touch
	var was_size := root.size
	root.size = Vector2i(1280, 720)
	await _frames(3)
	main.build.enter("materials:planks")
	main.build.set_copying(true)
	main.build.set_copy_tab("home")
	main.build.choose_ready("core:house")
	_check(not main.build.copy_turned().get("down", []).is_empty(), "the house has a foundation")
	for touch in [true, false]:
		main.controls.set_touch(touch)
		var how := "under a finger" if touch else "with the mouse"
		var pos := Vector2(500, 250)
		var press := _touch if touch else _mouse
		press.call(pos, true)
		# A finger waits a moment for a second one (CameraGestures), then the ghost is meshed.
		var until := Time.get_ticks_msec() + 10000
		while not main.plan_view.copy_shown() and Time.get_ticks_msec() < until:
			await process_frame
		_check(main.plan_view.copy_shown(), "a blueprint held %s shows" % how)
		var shown := 0
		var over := {}
		for i in 90:
			pos += Vector2(2.0, 0.8)
			if touch:
				var drag := InputEventScreenDrag.new()
				drag.position = pos
				drag.relative = Vector2(2.0, 0.8)
				Input.parse_input_event(drag)
			else:
				_mouse_to(pos)
			await process_frame
			shown += int(main.plan_view.copy_shown() and main.plan_view.is_visible_in_tree())
			over[main.build.paste_at(pos)] = true
		_check(shown == 90 and over.size() > 3, "and on every frame while it goes over %d cells: %d of 90" % [over.size(), shown])
		main.controls.cancel_stroke()
		press.call(pos, false)
		await _frames(3)
		_check(not main.plan_view.copy_held(), "let go %s, it is gone" % how)
	_check(main.plans.cells.is_empty(), "a stroke called off lays nothing")
	# Over a pond two deep it lies on the water, its foundation going down through it, one with none on the bed: a bridge
	# held over the middle of its river went to the bottom, most of it red (2026-12-22).
	var me := Vector3i((main.player.position / WorldData.CELL).floor())
	var pond := Vector3i.MAX
	var over := Vector2.ZERO
	for i in 17 * 13:
		# The first ground seen from here with nothing before it: no crown, no wall.
		var c := me + Vector3i(i % 17 - 8, 0, i / 17 - 14)
		c.y = main.world.surface_y(c.x, c.z) - 1
		over = main.view.screen_of((Vector3(c) + Vector3(0.5, 1.0, 0.5)) * WorldData.CELL)
		if main.controls.pick(over).get("cell") == c:
			pond = c
			break
	_check(pond != Vector3i.MAX, "some ground is seen from here")
	var was := {}
	for x in range(-3, 4):
		for z in range(-3, 4):
			for y in range(-2, 4):
				var c := pond + Vector3i(x, y, z)
				was[c] = main.world.get_cell(c.x, c.y, c.z)
				main.world.set_cell(c.x, c.y, c.z, Mat.STONE if y == -2 else Mat.WATER if y < 1 else Mat.AIR)
	var levels := []
	for id: String in ["core:house", "core:street"]:
		main.build.set_copy_tab(Blueprints.get_record(id).kind)
		main.build.choose_ready(id)
		levels.append((main.build.paste_at(over) as Vector3i).y + int(main.build.copy_turned().sunk) - 1)
	_check(levels == [pond.y, pond.y - 2], "over water a house stands on its surface, a street goes to the bed: %s, the water %d" % [levels, pond.y])
	for c: Vector3i in was:
		main.world.set_cell(c.x, c.y, c.z, was[c])
	main.build.set_copying(false)
	main.build.leave()
	main.controls.set_touch(was_touch)
	root.size = was_size
	await _frames(3)


## The palettes of the build and the farming modes take the bag's favourites, marked in the bag alone (the user's pick of
## 2026-12-23, backlog 2з items 10 and 12): a thing its switch marks while a mode is on goes first in the palette at once,
## with a star, and back as the mark goes. To sow with no seeds chosen yet takes the first favourite, not the bag's first.
func _favourites_in_palettes(main: Node) -> void:
	var inv = main.host.player.inventory
	var kept: Dictionary = inv.to_dict()
	var liked: Array = main.settings.values.favourites
	main.settings.values.favourites = []
	var bag = main.hud.bag
	for bar in [main.hud.build_bar, main.hud.farm_bar]:
		var ids: Array = ["resources:dirt", "materials:planks", "materials:brick"] if bar == main.hud.build_bar \
			else ["plants:acorn", "plants:carrot_seeds", "plants:grain"]
		await _in_bag(main, {0: [ids[0], 2], 1: [ids[1], 2], 2: [ids[2], 2], 3: ["tools:stone_hoe", 1]})
		bar.mode.enter(ids[0])
		bag.open()
		bag.show_tab("bag")
		bag.tap_slot(2)
		await _frames(2)
		var seen := []
		for tap in 3:
			await _tap(bag.switches.buttons.mark)
			seen.append([Array(bar.items), bar.slots.slice(0, 3).map(func(s: Control) -> bool: return s.liked)])
		bag.close()
		var none := [ids, [false, false, false]]
		_check(seen == [[[ids[2], ids[0], ids[1]], [true, false, false]], none, none],
			"marked in the bag a thing is first in the palette with a star, till the mark goes: %s" % [seen])
	main.farm.set_work("till")
	main.farm.seed = ""
	main.settings.values.favourites = ["plants:grain"]
	main.farm.set_work("sow")
	_check(main.farm.chosen() == "plants:grain", "sowing with no seeds chosen takes the first favourite: %s" % main.farm.chosen())
	main.farm.leave()
	main.settings.values.favourites = liked
	inv.from_dict(kept)
	await _frames(3)


## A figure of the build mode under a finger (the user's pick of 2026-12-22, backlog 2з item 11): led over the ground, it has
## its size over it, clear of the finger, and the size goes as the figure is drawn.
func _drawn_by_finger(main: Node) -> void:
	var was_touch: bool = main.controls.touch
	var was_size := root.size
	main.controls.set_touch(true)
	main.host.player.inventory.add("materials:planks", 30)
	await _frames(3)
	main.build.enter("materials:planks")
	main.build.set_kind("plane")
	root.size = Vector2i(1280, 720)
	await _frames(3)
	var tag = main.hud.stroke_size
	_check(not tag.visible, "no figure, no size")
	var led := Vector2(560, 200)
	_touch(led, true)
	var until := Time.get_ticks_msec() + 5000
	while not tag.visible and Time.get_ticks_msec() < until:
		await process_frame
	for i in 20:
		led += Vector2(4.0, 2.0)
		var drag := InputEventScreenDrag.new()
		drag.position = led
		drag.relative = Vector2(4.0, 2.0)
		Input.parse_input_event(drag)
		await process_frame
	await _frames(3)
	var s: Dictionary = main.controls.stroke
	var side: Vector3i = (s.get("last", Vector3i.ZERO) - s.get("first", Vector3i.ZERO)).abs() + Vector3i.ONE
	var box: Rect2 = tag.get_global_transform() * Rect2(Vector2.ZERO, tag.size)
	_check(tag.visible and tag._sides.text == "%d×%d×1" % [side.x, side.z] and side.x > 2, "the size of the figure led: %s, %s" % [tag._sides.text, side])
	_check(Rect2(Vector2.ZERO, root.size).encloses(box) and box.end.y < led.y - 20.0, "it stands over the finger: %s, %s" % [box, led])
	var count := int(tag._count.text.trim_prefix("×"))
	_touch(led, false)
	until = Time.get_ticks_msec() + 5000
	while main.plans.cells.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(3)
	var blocks: Array = main.plans.cells.values().filter(func(item: String) -> bool: return item == "materials:planks")
	_check(not tag.visible and count > 0 and blocks.size() == count, "let go, the figure takes as many as told, the size is gone: %d, %d" % [count, blocks.size()])
	main.session.plans.erase(main.session.actions, main.host.player, main.session.plans.cells.keys())
	await _frames(3)
	main.build.leave()
	main.controls.set_touch(was_touch)
	root.size = was_size
	await _frames(3)


func _mouse(pos: Vector2, down: bool) -> void:
	_mouse_to(pos)
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.position = pos
	b.global_position = pos
	b.pressed = down
	Input.parse_input_event(b)


func _mouse_to(pos: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = pos
	m.global_position = pos
	Input.parse_input_event(m)


## A note hung on the trunk of a thick oak is drawn out of its bark (BarkHang) and found by a tap there, not in its cell;
## one set down before its tree came (as over the net) goes there once the tree is drawn (Props.seat_hung); held up in
## the build mode over another side it is shown there too; the tree felled, it goes to the stump's bark, and with no
## trunk back to its cell.
func _hung_on_trunk(main: Node) -> void:
	var world: WorldData = main.world
	var oak := Trees.index("plants:oak")
	var feet := Vector3i((main.player.position / main.CELL).floor())
	var col := Vector2i(feet.x, feet.z - 4)
	for i in 64:
		var c := Vector2i(feet.x - 3 + i % 7, feet.z - 4 - i / 7)
		if Growth.look_index(Trees.SPECIES[oak], c, 1.0) / int(Trees.SPECIES[oak].pictures.variants) == 2:
			col = c
			break
	# Bare ground round it and to the south, where the view comes from: no crown of another tree before the note.
	for z in range(col.y - 3, feet.z + 28):
		for x in range(col.x - 3, col.x + 4):
			world.remove_tree(x, z)
			for y in range(feet.y - 1, world.size_y):
				world.set_cell(x, y, z, Mat.DIRT if y < feet.y else Mat.AIR)
	# A post holds it up till the oak stands there.
	world.set_cell(col.x, feet.y, col.y, Mat.STONE)
	var at := Vector3i(col.x, feet.y, col.y + 1)
	main.session.placed.put("tools:note", at, {"turn": 0})
	await _frames(3)
	var e: Dictionary = main.placed.at(at)
	_check(not e.is_empty() and main.props.off_of(e) == Vector3.ZERO, "a note hangs on a post where its cell is")
	if e.is_empty():
		return
	world.set_cell(col.x, feet.y, col.y, Mat.AIR)
	Growth.place(world, col.x, feet.y, col.y, oak, 1.0)
	var redrawn := [0]
	var count := func(key: Vector2i) -> void: redrawn[0] += 1 if key == WorldData.chunk_key(col.x, col.y) else 0
	main.chunks.trees_drawn.connect(count)
	var drawn := func() -> void:
		var was: int = redrawn[0]
		main.chunks.on_cell_changed(Vector3i(col.x, feet.y, col.y))
		var end := Time.get_ticks_msec() + 5000
		while redrawn[0] == was and Time.get_ticks_msec() < end:
			await process_frame
	await drawn.call()
	var off: Vector3 = main.props.off_of(e)
	var node: Node3D = main.props._nodes.get(at)
	_check(off.z > main.CELL * 0.5 and node != null and node.position.is_equal_approx(Vector3(at) * main.CELL + off),
		"the oak come, the note is drawn out of its bark: %s" % off)
	# A tap on the sheet as it is drawn finds it, in the build mode too.
	var sheet: Vector3 = (Vector3(at) + Vector3(0.5, 0.6, 0.1)) * main.CELL + off
	await _frames(2)
	_check(main.gathering.target_at(main.view.screen_of(sheet), 20.0).get("prop", {}).get("cell") == at,
		"a tap finds the note where it is drawn")
	main.build.enter("tools:note")
	await _frames(4)
	_check(main.controls.placed_at(main.view.screen_of(sheet)).get("prop", {}).get("cell") == at,
		"a tap of the build mode finds the note where it is drawn")
	# A new one aimed at the trunk under the crown, whose cells hang lower than its leaves are drawn, goes onto the trunk
	# (cells of leaves laid before it: not every oak's hang so low).
	var hung: Array[Vector3i] = []
	for z in range(col.y + 2, col.y + 5):
		for y in range(feet.y + 1, feet.y + 7):
			var c := Vector3i(col.x, y, z)
			if world.get_cell(c.x, c.y, c.z) == Mat.AIR:
				world.set_cell(c.x, c.y, c.z, Mat.LEAVES)
				hung.append(c)
	var bark: Vector2 = main.view.screen_of(Vector3(col.x + 0.5, feet.y + 0.5, col.y + 1.0) * main.CELL)
	var aimed: Dictionary = main.build._aimed(bark, true, "tools:note")
	var met: Vector3i = main.controls.pick(bark).cell
	_check(world.get_cell(met.x, met.y, met.z) == Mat.LEAVES and aimed.get("cell") == Vector3i(col.x, feet.y, col.y)
		and main.build._aim(aimed, Items.get_item("tools:note")) == at,
		"a note aimed at the trunk under a crown goes onto the trunk: %s, the first cell met %s" % [aimed, met])
	for c in hung:
		world.set_cell(c.x, c.y, c.z, Mat.AIR)
	# One new from the bag held up over the trunk's west side, by hand and into the blueprint (the player stands south of it).
	var west := Vector3i(col.x - 1, feet.y, col.y)
	for ghost: bool in [false, true]:
		var spot: Array = main.build._spot_new({"put": "tools:note", "aim": west, "turn": -1, "kept": false, "face": 3}, ghost)
		main.props.hold_new("tools:note", west, spot[1])
		var held: Vector3 = main.props._held_new.position / main.CELL - Vector3(west)
		_check(spot == [west, 1] and held.x < -0.5,
			"held up over another side of the trunk it hangs there, out of its bark: %s, %s" % [spot, held])
		main.props.drop_new()
	main.build.leave()
	Felling.clear(world, Vector3i(col.x, feet.y + 1, col.y))
	await drawn.call()
	_check(Growth.stump_look(world, col) == 2 and main.props.off_of(e).z > main.CELL * 0.5,
		"the oak felled, the note is at its stump's bark: %s" % main.props.off_of(e))
	world.set_cell(col.x, feet.y, col.y, Mat.STONE)
	world.remove_tree(col.x, col.y)
	await drawn.call()
	_check(main.props.off_of(e) == Vector3.ZERO, "no trunk there, the note is back in its cell")
	main.chunks.trees_drawn.disconnect(count)
	main.session.placed.take_away(e)
	await _frames(2)


## A press that gave a text field the keys is the field's, never the world's (2026-12-05): on
## the web the field's keyboard takes the page's focus inside the press, and the engine drops
## the press it was handing the field, which came on to the world (a tap on the craft window's
## search dug the ground under the window). The interface's part is played by hand: the press
## goes through Controls.input, a field takes the keys, and the press comes unhandled. The
## right button works with the right hand: a press that reaches the world puts it in use.
func _press_on_field(main: Node) -> void:
	var was_touch: bool = main.controls.touch
	main.controls.set_touch(false)
	main.controls.set_active(0)
	var field := LineEdit.new()
	main.hud.add_child(field)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	press.position = Vector2(root.size) / 2.0
	main.controls.input(press)
	field.grab_focus()
	main.controls.unhandled_input(press)
	_check(main.controls.active == 0 and main.controls.stroke.is_empty(),
		"a press that gave a text field the keys does not reach the world")
	field.release_focus()
	main.controls.input(press)
	main.controls.unhandled_input(press)
	_check(main.controls.active == 1, "the same press with no field taking the keys reaches the world")
	main.controls.stroke = {}
	main.controls.set_active(0)
	main.controls.set_touch(was_touch)
	field.queue_free()
	await _frames(2)


## A field with the keys stays in sight in a list the phone's keyboard makes shorter (TextField): one of a line and
## a box of several, each at the list's bottom.
func _field_over_keyboard(main: Node) -> void:
	for box: bool in [false, true]:
		var rows := Kit.column(4)
		for i in 20:
			rows.add_child(Kit.caption(str(i)))
		var field: Control = Kit.text_box("", 200.0, 60.0, 300) if box else Kit.field("", 200)
		rows.add_child(field)
		var list := Kit.scroll(rows)
		main.hud.add_child(list)
		list.size = Vector2(240, 300)
		await _frames(2)
		list.scroll_vertical = 1000
		await _frames(1)
		field.grab_focus()
		list.size.y = 100
		await _frames(3)
		_check(list.size.y < 110.0 and list.get_global_rect().grow(1.0).encloses(field.get_global_rect()),
			"a field written in is not hidden as the keyboard comes up: %s in %s" % [field.get_global_rect(), list.get_global_rect()])
		if box:
			# A phone on its side leaves the list less than the box takes: the line written stays in sight.
			list.size.y = 36
			await _frames(3)
			for text: String in ["", "а\nб\nв\nг\nд\nе"]:
				field.select_all()
				field.insert_text_at_caret(text)
				await _frames(3)
				var line: float = field.global_position.y - list.global_position.y + field.get_caret_draw_pos().y
				_check(list.size.y < field.size.y and line > 0.0 and line < list.size.y,
					"the line written in a box taller than its list is in sight: at %.0f of %.0f" % [line, list.size.y])
		field.release_focus()
		list.queue_free()
	await _frames(2)


## The phone's keyboard comes up for a window's field: the window keeps its size and moves up for the field to be seen, the
## HUD stays; the keys let go, it is back. For the chat's field the HUD makes room (KeysFit.safe_rect). In the new game's
## window and those of a server nothing that scrolls stands in another thing that does.
func _window_over_keyboard(main: Node) -> void:
	var was: Vector2i = root.size
	var turns: bool = main.view.turning
	main.view.turning = true
	for px: Vector2i in [Vector2i(1200, 2608), Vector2i(2608, 1200)]:
		root.size = px
		await _frames(3)
		var fit := func() -> void: main.view.layout_ui(KeysFit.safe_rect(root))
		var w: Control = CharactersWindow.new(main)
		main.hud.add_child(w)
		w.show_tab(1)
		await _frames(4)
		_one_scroll("a new character, %s" % px)
		# Far down a long tab the one picked is in sight as the tab opens after a short one.
		var looks: Dictionary = w.page.looks
		var board: Control = w.page.board
		board.open("on_face")
		await _frames(3)
		board.open("hair")
		w.page._pick("hair", board.options("hair")[-1])
		await _frames(4)
		_check(board._scroll.get_global_rect().grow(1.0).encloses(board._grid.get_child(-1).get_global_rect()), "the last picture is in sight, %s" % px)
		w.page._take(looks)
		# An arrow under the figure: a step by a tap, on and on while held, no hint then.
		var stage: Control = w.page.stage
		var arrow: Button = stage.preview.get_child(0)
		var ways := {}
		var from: String = stage.preview.facing()
		_touch(arrow.get_global_rect().get_center(), true)
		await _frames(1)
		_touch(arrow.get_global_rect().get_center(), false)
		await _frames(1)
		_check(stage.preview.facing() != from, "a tap on the arrow turns the figure, %s" % px)
		_touch(arrow.get_global_rect().get_center(), true)
		await _until(func() -> bool:
			ways[stage.preview.facing()] = true
			return ways.size() == 8)
		_touch(arrow.get_global_rect().get_center(), false)
		await _frames(1)
		from = stage.preview.facing()
		_check(ways.size() == 8 and preload("res://src/client/ui/kit/button_tips.gd")._holds_itself(arrow), "held, it turns it round, no hint over it: %s" % [ways.keys()])
		await create_timer(0.4).timeout
		_check(stage.preview.facing() == from, "let go, the figure stands")
		w.queue_free()
		w = WorldList.new(main)
		main.hud.add_child(w)
		w.show_tab(1)
		await _frames(3)
		_one_scroll("the new world, %s" % px)
		var before: Rect2 = w.panel.get_global_rect()
		var hud_size: Vector2 = main.hud.size
		UiFit.made_keys = px.y * 0.55
		var seed_field: Control = w.page._seed
		seed_field.grab_focus()
		fit.call()
		await _until(func() -> bool: return w.lift.up > 0.0 and w.lift.up == w.lift._to)
		var seen := px.y - UiFit.made_keys
		_check(main.hud.size == hud_size and w.panel.get_global_rect().size.is_equal_approx(before.size), "the keyboard changes no size, %s" % px)
		_check(Rect2(0, 0, px.x, seen).encloses(seed_field.get_global_rect()), "the field is over the keyboard, %s: %s" % [px, seed_field.get_global_rect()])
		seed_field.release_focus()
		fit.call()
		await _until(func() -> bool: return w.lift.up == 0.0)
		_check(w.panel.get_global_rect().is_equal_approx(before), "the window is back, %s" % px)
		w.queue_free()
		await _frames(1)
		main.hud.chat.open(true)
		await _frames(2)
		fit.call()
		_check(main.hud.size.y < hud_size.y, "the game's screen makes room for the chat's keyboard, %s" % px)
		main.hud.chat.close()
		UiFit.made_keys = 0.0
		fit.call()
	main.view.turning = turns
	root.size = was
	await _frames(3)


## No list on the screen that scrolls stands in another that does.
func _one_scroll(what: String) -> void:
	for list: ScrollContainer in root.find_children("*", "ScrollContainer", true, false):
		var n: Node = list.get_parent() if list.is_visible_in_tree() and list.get_v_scroll_bar().visible else null
		while n != null:
			_check(not (n is ScrollContainer and n.get_v_scroll_bar().visible), "one scroll in %s: %s" % [what, list.get_path()])
			n = n.get_parent()


## The playtest keys Z (next season), X (rain) and T (time ×100) act only in developer mode
## (2026-11-27 audit UI-5, the owner's pick): a player's stray key changes nothing.
func _playtest_keys(main: Node) -> void:
	var Settings = main.settings.get_script()
	var was: bool = Settings.testing_unlocked
	var press := func(code: int) -> void:
		var ev := InputEventKey.new()
		ev.pressed = true
		ev.physical_keycode = code
		main.controls.unhandled_input(ev)
	var clock = main.session.clock
	Settings.testing_unlocked = false
	var season: int = clock.season
	var raining: bool = main.clock.raining
	for code in [KEY_Z, KEY_X, KEY_T]:
		press.call(code)
	_check(clock.season == season and main.clock.raining == raining and main.settings.time_boost == 1.0,
		"out of developer mode Z, X and T change neither the season, the rain nor the clock's pace")
	Settings.testing_unlocked = true
	press.call(KEY_Z)
	press.call(KEY_T)
	_check(clock.season == (season + 1) % 4 and main.settings.time_boost > 1.0, "in developer mode Z turns the season and T speeds the clock")
	press.call(KEY_T)
	clock.season = season
	Settings.testing_unlocked = was


## «Длина суток» of a world of one's own reaches its clock at once (LocalHost.set_world), as many times
## quicker as «Тестирование» has it: the clock ran at the pace it started with until the next start.
func _day_length(main: Node) -> void:
	var s = main.settings
	var was: int = s.values.time_speed
	var clock = main.session.clock
	var other := 0 if was != 0 else 1
	s.set_value("time_speed", other)
	_check(s.TIME_SPEEDS[other] != s.TIME_SPEEDS[was] and is_equal_approx(clock.time_speed, s.TIME_SPEEDS[other]),
		"the length of a day set in the settings is the running clock's: %s, wanted %s" % [clock.time_speed, s.TIME_SPEEDS[other]])
	var unlocked: bool = s.testing_unlocked
	s.testing_unlocked = true
	s.set_time_boost(10.0)
	s.set_value("time_speed", was)
	_check(is_equal_approx(clock.time_speed, s.TIME_SPEEDS[was] * 10.0), "times the pace of the playtest: %s" % clock.time_speed)
	s.set_time_boost(1.0)
	s.testing_unlocked = unlocked
	_check(is_equal_approx(clock.time_speed, s.TIME_SPEEDS[was]), "and back")


## What a death takes in the worlds of this device («Настройки → Игра → Смерть»): the running world's rule at once.
func _death_rule(main: Node) -> void:
	var s = main.settings
	_check(s.death_loss() == "bag" and main.session.rules.death_loss == "bag", "a death takes the bag as it comes")
	for loss: String in ["all", "nothing", "bag"]:
		s.set_value("death_loss", Rules.DEATH_LOSSES.find(loss))
		_check(main.session.rules.death_loss == loss and main.rules.death_loss == loss, "a death takes what the setting says: " + loss)


## A door from the bag held where it cannot go (no wall near) is not shown, and let go there,
## held or tapped, by blueprint or at once, nothing is set and nothing is said (the user's ask,
## 2026-11-27: no [no_room_here], no door drawn where none can stand).
func _door_nowhere(main: Node) -> void:
	var inv = main.host.player.inventory
	inv.add("tools:door", 1)
	main.build.choose("tools:door")
	await _frames(2)
	var me := Vector3i((main.player.position / main.CELL).floor())
	var aim := Vector3i.ZERO
	var found := false
	for d: Vector3i in [Vector3i(4, 0, 0), Vector3i(-4, 0, 0), Vector3i(0, 0, 4), Vector3i(0, 0, -4), Vector3i(4, 0, 4)]:
		var a: Vector3i = me + d
		a.y = main.world.surface_y(a.x, a.z) + 1
		if not found and main.placed.put_spot(main.character, "tools:door", a, main.world.size_y, 0)[0] == null:
			aim = a
			found = true
	if not found:
		_check(false, "a place with no wall near the player")
		return
	var off := Vector2(-1000, -1000)
	var by_plan: int = int(main.settings.values.get("build_things", 0))
	var doors: int = inv.count("tools:door")
	# The middle button stands for the finger held (the world does nothing with it).
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_MIDDLE
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(2)
	for way in [0, 1]:
		main.settings.values.build_things = way
		var ghosts: int = main.plans.things.size()
		var things: int = main.placed.things.size()
		var nagged: float = main.host.player._nagged.get("put", -100.0)
		var held := {"button": MOUSE_BUTTON_MIDDLE, "dig": false, "pos": off, "held": true, "pending": false,
			"put": "tools:door", "from": off, "ms": Time.get_ticks_msec() - 1000, "up": false, "aim": aim,
			"turn": 0, "kept": false, "spot": null, "shown": null}
		main.controls.stroke = held
		await _wait_ms(200)
		_check(held.shown != null and held.spot == null and not main.props.holding_new(),
			"a door held where it cannot go is not shown (%s)" % ("by blueprint" if way == 0 else "at once"))
		held.held = false
		await _wait_ms(300)
		var tap := held.duplicate()
		tap.shown = null
		tap.held = true
		main.build.release(tap)
		await _wait_ms(300)
		_check(main.controls.stroke.is_empty() and main.plans.things.size() == ghosts and main.placed.things.size() == things
			and inv.count("tools:door") == doors and main.host.player._nagged.get("put", -100.0) == nagged,
			"let go or tapped there, nothing is set and nothing said (%s)" % ("by blueprint" if way == 0 else "at once"))
	main.settings.values.build_things = by_plan
	main.controls.stroke = {}
	press = press.duplicate()
	press.pressed = false
	Input.parse_input_event(press)


## A door or a window held up into blocks (an opening to cut into a wall) stands there, in
## the middle of the wall, the blocks it will cut drawn as air (BuildMode.cut_cells,
## PlanThings.hold_hole, 2026-11-26); in the air, and a thing that cuts nothing, cut none.
func _cut_cells(main: Node) -> void:
	var me := Vector3i((main.player.position / main.CELL).floor())
	var under := me + Vector3i(0, -3, 0)
	var b = main.build
	_check(main.world.is_solid(under.x, under.y, under.z) and main.world.is_solid(under.x, under.y + 1, under.z),
		"the ground under the player is solid")
	_check(not b.cut_cells("tools:door", under, 0).is_empty(), "a door held into blocks cuts them")
	_check(b.cut_cells("tools:door", me + Vector3i(0, 4, 0), 0).is_empty(), "a door held in the air cuts none")
	_check(b.cut_cells("tools:table", under, 0).is_empty(), "a thing that cuts nothing cuts none")


## The build mode's hands with a thing (the user's picks of 2026-11-15): by blueprint (the
## setting's default, 2026-11-26) a tap sets a ghost of it and a tap on the ghost takes it off;
## at once, a tap on the ground sets one from the bag down, a hold hangs it in the air until it is let go there;
## a tap on a thing set down turns it, with the eraser takes it back into the bag; a hold hangs it in the air: let go
## where it was, its menu opens (BuildMenu), led away, it is set down there.
func _hold_to_put(main: Node) -> void:
	main.controls.stroke = {}
	var inv = main.host.player.inventory
	inv.add("tools:chest", 2)
	main.build.choose("tools:chest")
	await _frames(2)
	var me := Vector3i((main.player.position / main.CELL).floor())
	var aim := Vector3i.ZERO
	var found := false
	for d: Vector3i in [Vector3i(4, 0, 0), Vector3i(-4, 0, 0), Vector3i(0, 0, 4), Vector3i(0, 0, -4), Vector3i(4, 0, 4)]:
		var a: Vector3i = me + d
		a.y = main.world.surface_y(a.x, a.z) + 1
		if not found and main.placed.put_spot(main.character, "tools:chest", a, main.world.size_y, 0)[0] != null:
			aim = a
			found = true
	if not found:
		_check(false, "a free place for a chest near the player")
		return
	var count := func() -> int: return inv.count("tools:chest")
	# The middle button stands for the finger held (the world does nothing with it).
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_MIDDLE
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(2)
	var before: int = count.call()
	# Off the screen: the finger's place does not move the aim.
	var off := Vector2(-1000, -1000)
	# Where `put` aims: a holder, as a lambda keeps a copy of a local it reads (the spot for the turned chest below).
	var aiming := [aim]
	var put := func(held_ms: int) -> Dictionary:
		var s := {"button": MOUSE_BUTTON_MIDDLE, "dig": false, "pos": off, "held": true, "pending": false,
			"put": "tools:chest", "from": off, "ms": Time.get_ticks_msec() - held_ms, "up": false, "aim": aiming[0],
			"turn": 0, "kept": false, "spot": null, "shown": null}
		main.controls.stroke = s
		return s
	# By blueprint (the setting's default, the user's picks of 2026-11-26, 2А): a tap sets a
	# ghost of it into the blueprint and the bag keeps it; a tap on the ghost takes it off.
	var ghosts: int = main.plans.things.size()
	var s: Dictionary = put.call(0)
	main.build.release(s)
	main.controls.stroke = {}
	await _wait_ms(300)
	_check(count.call() == before and main.plans.things.size() == ghosts + 1 and not main.props.holding_new(),
		"by blueprint, a tap sets a ghost of the thing and the bag keeps it")
	if main.plans.things.size() == ghosts + 1:
		var g: Dictionary = main.plans.things[ghosts]
		var was := int(g.turn)
		main.build.release(main.build._held_stroke(MOUSE_BUTTON_MIDDLE, off, {"ghost_thing": g}, Vector3i.ZERO))
		await _wait_ms(300)
		_check(main.plans.things.size() == ghosts + 1 and int(main.plans.things[ghosts].turn) == (was + 1) % 4, "a tap on a ghost thing turns it")
		main.hud.show_build_menu({"ghost_thing": main.plans.things[ghosts]}, Vector2(root.size) * 0.5)
		_check(_rows_of(main.hud.build_menu) == ["turn", "move", "take"], "its menu turns, moves and takes it: %s" % [_rows_of(main.hud.build_menu)])
		await _pick_row(main.hud.build_menu, "take")
		await _wait_ms(300)
		_check(main.plans.things.size() == ghosts and count.call() == before, "and takes it off the blueprint")
	# At once (the setting's other step): the thing itself is set down.
	var by_plan: int = int(main.settings.values.get("build_things", 0))
	main.settings.values.build_things = 1
	# A tap: let go at once, set down where tapped.
	s = put.call(0)
	main.build.release(s)
	main.controls.stroke = {}
	await _wait_ms(300)
	_check(count.call() == before - 1 and not main.props.holding_new(), "a tap on the ground sets a thing down at once")
	var e: Dictionary = main.placed.things[main.placed.things.size() - 1]
	# A tap on it turns it at once, with the eraser takes it back.
	var tap_on := func(t: Dictionary) -> void:
		main.build.release(main.build._held_stroke(MOUSE_BUTTON_MIDDLE, off, {"prop": t}, Vector3i.ZERO))
	var stood := int(e.get("turn", 0))
	tap_on.call(e)
	await _wait_ms(300)
	e = main.placed.at(e.cell)
	_check(count.call() == before - 1 and int(e.get("turn", 0)) == (stood + 1) % 4, "a tap on a thing set down turns it")
	main.build.erasing = true
	tap_on.call(e)
	main.build.erasing = false
	await _wait_ms(300)
	_check(count.call() == before and not main.placed.things.has(e), "a tap on it with the eraser takes it back into the bag")
	# A hold: it hangs in the air while held, and is set down as it is let go.
	s = put.call(1000)
	await _wait_ms(200)
	_check(main.props.holding_new(), "a thing new from the bag held hangs in the air")
	_check(s.spot != null, "the place it hangs over is free")
	s.held = false
	await _wait_ms(300)
	_check(main.controls.stroke.is_empty() and not main.props.holding_new() and count.call() == before - 1,
		"let go, the thing hanging is set down")
	e = main.placed.things[main.placed.things.size() - 1]
	# Held on a thing set down: it hangs, and let go it stands again.
	main.controls.stroke = {"button": MOUSE_BUTTON_MIDDLE, "dig": false, "pos": main.view.screen_of(Placed.center(e)),
		"held": true, "pending": false, "prop": e, "from": Vector2(-1, -1), "ms": Time.get_ticks_msec() - 1000,
		"moved": false, "led": true, "to": null, "corner": null, "turn": int(e.get("turn", 0)), "shown": null, "grab": Vector3i.ZERO}
	var held: Dictionary = main.controls.stroke
	await _wait_ms(200)
	_check(held.moved and not main.props.standing(e), "a thing set down and held hangs in the air")
	held.held = false
	await _wait_ms(400)
	e = main.placed.things[main.placed.things.size() - 1]
	_check(main.controls.stroke.is_empty() and main.props.standing(e), "let go, a thing held up stands again")
	# Held and let go where it was: it stands, and its menu opens.
	var still: Dictionary = main.build._held_stroke(MOUSE_BUTTON_MIDDLE, main.view.screen_of(Placed.center(e)), {"prop": e}, Vector3i.ZERO)
	still.ms = Time.get_ticks_msec() - 1000
	main.controls.stroke = still
	await _wait_ms(200)
	still.held = false
	await _wait_ms(300)
	_check(main.hud.build_menu.is_open() and _rows_of(main.hud.build_menu) == ["turn", "move", "take"] and main.props.standing(main.placed.at(e.cell)),
		"a thing held and let go in place opens its menu: %s" % [_rows_of(main.hud.build_menu)])
	main.hud.close_cards()
	e = main.placed.at(e.cell)
	# A tap turns it, and the next of its kind is set down turned so.
	var turned: int = (int(e.get("turn", 0)) + 1) % 4
	main.build.turn_thing(e)
	await _wait_ms(300)
	_check(main.build.kept_turns.get("tools:chest") == turned, "the turn of a thing tapped is kept for its kind")
	aiming[0] = main.placed.at(e.cell).cell if not main.placed.at(e.cell).is_empty() else aim
	# The first free spot of a ring round the player (the ground round the spawn changes with the world's settings) that is
	# seen, no tree before it: the eyedropper taps the chest there on the screen further down.
	var in_sight := func(a: Vector3i) -> bool:
		var hit: Dictionary = main.controls.pick(main.view.screen_of(Placed.center({"item": "tools:chest", "cell": a, "turn": turned})))
		return not hit.is_empty() and Vector3(hit.cell - a).length() < 3.0
	for d: Vector3i in [Vector3i(4, 0, 0), Vector3i(-4, 0, 0), Vector3i(0, 0, 4), Vector3i(0, 0, -4), Vector3i(-4, 0, -4),
			Vector3i(4, 0, 4), Vector3i(4, 0, -4), Vector3i(-4, 0, 4), Vector3i(3, 0, 0), Vector3i(-3, 0, 0), Vector3i(0, 0, 3),
			Vector3i(0, 0, -3)]:
		var a: Vector3i = me + d
		a.y = main.world.surface_y(a.x, a.z) + 1
		if main.placed.put_spot(main.character, "tools:chest", a, main.world.size_y, turned, true)[0] != null and in_sight.call(a):
			aiming[0] = a
			break
	var things_before: int = main.placed.things.size()
	s = put.call(0)
	s.turn = main.build.kept_turns.get("tools:chest", 0)
	s.kept = true
	main.build.release(s)
	main.controls.stroke = {}
	await _wait_ms(300)
	var last: Dictionary = main.placed.things[main.placed.things.size() - 1]
	_check(main.placed.things.size() == things_before + 1 and int(last.get("turn", 0)) == turned,
		"the next thing of that kind is set down turned the same")
	# A second finger turns a thing carried (the user's picks, 2026-11-27, 7В): a tap of it a
	# quarter clockwise, the two fingers twisted a quarter each TWIST_STEP their way.
	var carried := {"put": "tools:chest", "up": true, "held": true, "pos": off, "turn": 0, "kept": false}
	var finger := func(down: Variant, at: Vector2) -> InputEvent:
		var ev: InputEvent
		if down == null:
			ev = InputEventScreenDrag.new()
		else:
			ev = InputEventScreenTouch.new()
			ev.pressed = down
		ev.index = 1
		ev.position = at
		return ev
	var side := Vector2(120, 0)
	main.build.second_finger(finger.call(true, off + side), carried)
	main.build.second_finger(finger.call(false, off + side), carried)
	var tapped: bool = carried.turn == 1 and carried.kept and main.build.kept_turns.get("tools:chest") == 1
	main.build.second_finger(finger.call(true, off + side), carried)
	main.build.second_finger(finger.call(null, off + side.rotated(0.9)), carried)
	var twisted: bool = carried.turn == 2
	main.build.second_finger(finger.call(null, off + side.rotated(-0.1)), carried)
	main.build.second_finger(finger.call(false, off + side.rotated(-0.1)), carried)
	_check(tapped and twisted and carried.turn == 1 and main.build.second_tap.is_empty(),
		"a second finger's tap turns a thing carried a quarter, a twist turns it each way (%s)" % carried.turn)
	# A thing one cell big tapped with its kind in the hand: the next goes beside it; with none
	# left in the bag it is taken, and its slot chosen.
	_check(main.build.face_in(Vector3.ZERO, Vector3(0.5, 5.0, 0.5), Vector3.DOWN) == Vector3i.UP
		and main.build.face_in(Vector3.ZERO, Vector3(-5.0, 0.5, 0.5), Vector3.RIGHT) == Vector3i.LEFT,
		"the face a finger's ray goes in by")
	inv.add("tools:stairs", 1)
	main.build.choose("tools:stairs")
	await _wait_ms(200)
	var step_aim: Vector3i = aim + Vector3i(0, 0, 3)
	step_aim.y = main.world.surface_y(step_aim.x, step_aim.z) + 1
	main.net.request(Protocol.PROP_PUT_AT, ["tools:stairs", step_aim, 0])
	await _wait_ms(300)
	var step: Dictionary = {}
	for t: Dictionary in main.placed.things:
		if t.item == "tools:stairs":
			step = t
	_check(not step.is_empty() and not main.build.beside_kind(step), "with none of its kind left a tap takes a step")
	inv.add("tools:stairs", 1)
	await _wait_ms(200)
	_check(not step.is_empty() and main.build.beside_kind(step), "with one of its kind in the hand a tap sets the next beside it")
	main.build.choose("tools:chest")
	await _frames(2)
	if not step.is_empty():
		main.build.take(step.cell)
	await _wait_ms(300)
	_check(main.controls.held() == "tools:stairs", "a thing taken back has its slot chosen")
	# The eyedropper: a tap on a thing set down takes its kind into the hand, its turn kept,
	# and goes off; a block takes the item that builds its material.
	inv.add("tools:chest", 1)
	await _wait_ms(200)
	main.build.kept_turns.erase("tools:chest")
	main.build.set_picking(true)
	main.build.start_stroke(MOUSE_BUTTON_LEFT, main.view.screen_of(Placed.center(last)))
	await _frames(2)
	_check(main.controls.held() == "tools:chest" and not main.build.picking
		and main.build.kept_turns.get("tools:chest", -1) == int(last.get("turn", 0)),
		"the eyedropper takes a thing set down into the hand, turned as it stands")
	# None of it in the bag: the hand stays, and the eyedropper stays on for the next tap.
	inv.remove("tools:chest", inv.count("tools:chest"))
	await _wait_ms(200)
	main.build.choose("tools:stairs")
	main.build.set_picking(true)
	await _frames(3)
	main.build.pick_at(main.view.screen_of(Placed.center(last)))
	await _frames(2)
	_check(main.controls.held() == "tools:stairs" and main.build.picking,
		"with none in the bag the eyedropper keeps the hand and stays on")
	main.build.set_picking(false)
	_check(main.build.block_item(Mat.AIR) == "" and main.build.builds_with(main.build.block_item(Mat.DIRT)),
		"the eyedropper finds the item that builds a block")
	main.build.kept_turns["tools:big_chest"] = 2
	await _frames(3)
	_check(not main.build.kept_turns.has("tools:big_chest"), "a kept turn is forgotten once the bag holds none of its kind")
	main.settings.values.build_things = by_plan
	press = press.duplicate()
	press.pressed = false
	Input.parse_input_event(press)



## Among crosses a cell or two apart only the nearest one's words show (SignLabels._look):
## their panels would lie over each other.
func _nearest_label(main: Node) -> void:
	var labels = main.sign_labels
	var foot := Vector3i((main.player.position / WorldData.CELL).floor())
	var near := {"item": "core:grave_stone_cross", "cell": foot + Vector3i(1, 0, 0), "key": foot + Vector3i(1, 0, 0), "turn": 0, "grave": Placed.grave_record({})}
	var far := {"item": "core:grave_stone_cross", "cell": foot + Vector3i(-2, 0, 1), "key": foot + Vector3i(-2, 0, 1), "turn": 0, "grave": Placed.grave_record({})}
	labels._on_added(near)
	labels._on_added(far)
	labels._look()
	_check(labels.signs[near.key].panel.visible and not labels.signs[far.key].panel.visible,
		"of two crosses within reach only the nearer one's words show")
	labels._on_removed(near)
	labels._on_removed(far)


## A death's sack near tells who died there (SignLabels, 2о item 6), unless the setting
## «Кто здесь погиб» is off; a sack of no death (no sixth) tells nothing.
func _sack_label(main: Node) -> void:
	var labels = main.sign_labels
	var at: Vector3 = main.player.position + Vector3(1.0, 0.0, 0.0) * WorldData.CELL
	var key := WorldData.chunk_key(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))
	var had: Array = main.world.drops.get(key, [])
	var grave := {"name": "Tikhon", "cause": "cold", "day": 3, "days": 2.0, "life": {}}
	main.world.drops[key] = had + [[Items.SACK, at, 0.0, [["core:stick", 1]], 99.0, grave]]
	var was: bool = main.settings.value("death_words", true)
	main.settings.values.death_words = true
	labels._look()
	_check(labels._sack_panel != null and labels._sack_panel.visible
		and (labels._sack_panel.get_child(0) as Label).text.contains("Tikhon"), "a death's sack near tells who died there")
	main.settings.values.death_words = false
	labels._look()
	_check(not labels._sack_panel.visible, "with «Кто здесь погиб» off a sack tells nothing")
	main.settings.values.death_words = was
	main.world.drops[key] = had + [[Items.SACK, at, 0.0, [["core:stick", 1]]]]
	labels._look()
	_check(not labels._sack_panel.visible, "a sack of no death tells nothing")
	main.world.drops[key] = had
	labels._look()


## The page «Chores» of the bag (HomePage): the line of the eggs in a nest on one's own land; a tap on it closes the bag
## and its mark leads there on the screen, whose card walks there or puts it away.
func _home_page(main: Node) -> void:
	var hud = main.hud
	var s = main.host.session
	var me: int = main.host.player.id
	var feet: Vector3i = main.player.feet()
	var cell := Vector3i(feet.x + 14, 0, feet.z)
	cell.y = s.world.surface_y(cell.x, cell.z)
	s.territory.add_claim(me, {"cell": cell}, "")
	var nest: Dictionary = s.placed.put("animals:nest", cell, {"by": me})
	nest.items.add("animals:egg", 3)
	hud.toggle_bag()
	hud.bag.show_tab("home")
	var page = hud.bag.home_page
	await _wait_ms(500)
	var row: Button = null
	for i in page._rows.size():
		if main.home_chores.lines[i].id == "animals:egg":
			row = page._rows[i]
	_check(page.visible and row != null and row.is_visible_in_tree(), "the eggs of the nest have their line: %s" % [main.home_chores.lines])
	if row != null:
		page.ensure_control_visible(row)
		await _frames(3)
		_check(await _tap(row) and not hud.bag.visible, "a tap on it closes the bag")
		await _wait_ms(500)
		var way = hud.way_marks.ways.filter(func(k) -> bool: return k is ChoreWay)[0]
		_check(way.marked() == [0] and way.key(0) == nest.cell, "and a mark leads to the nest")
		way.put_off(0)
	else:
		hud.toggle_bag()
	# The parts after this one open the bag on its own tab.
	hud.bag.show_tab("bag")
	s.placed.take_away(nest)
	s.territory.thing_gone(cell)


## The list of needs on the page «Chores» (Errands): a thing and an errand in words added by its window, the line tapped
## opens its own, where it is pinned in the corner under the state, ticked and taken off; a recipe's button asks for what
## it lacks.
func _errands(main: Node) -> void:
	var hud = main.hud
	main.host.player.inventory.add("materials:planks", 1)
	hud.open_chores()
	await _wait_ms(500)
	var page = hud.bag.home_page
	_check(page.visible and page.add_button.is_visible_in_tree(), "the page has its button to add")
	page.ensure_control_visible(page.add_button)
	await _frames(3)
	_check(await _tap(page.add_button) and hud.sign_window != null, "it opens the window")
	var window = hud.sign_window
	window._show(true)
	window.errand.text = "Feed the hens"
	window._light()
	await _frames(3)
	_check(await _tap(window._done) and hud.sign_window == null, "said, it closes")
	await _wait_ms(500)
	hud.open_errand_ask()
	window = hud.sign_window
	await _frames(20)
	_check(not window.cells.is_empty() and window.cells[0].visible, "the things had stand in it to pick from")
	window._pick("materials:planks")
	window._n = 40
	window.save()
	await _wait_ms(500)
	_check(page.needs.size() == 2 and main.errands.lines[1].need == 40, "both stand on the page: %s" % [main.errands.lines])
	if page.needs.size() != 2:
		return
	page.ensure_control_visible(page.needs[0])
	await _frames(3)
	_check(await _tap(page.needs[0]) and hud.sign_window != null, "a line opens its window")
	hud.sign_window.close()
	await _frames(3)
	for l: Dictionary in main.errands.lines:
		main.errands.pin(l.id, true)
		hud.open_errand(l.id)
		await _frames(3)
		_check(hud.sign_window.is_visible_in_tree(), "a pinned line's window shows")
		hud.sign_window.close()
		await _frames(2)
	hud.toggle_bag()
	await _frames(6)
	var corner: Rect2 = hud.pinned_errands.get_global_rect()
	_check(hud.pinned_errands.visible and absf(corner.position.x - hud.vitals.get_global_rect().position.x) < 1.0,
		"pinned they stand in the corner on the line of the state: %s" % [corner])
	# (The server takes so many of such asks in two seconds: Requests.SPARING.)
	await _wait_ms(2100)
	for l: Dictionary in main.errands.lines.duplicate():
		main.errands.pin(l.id, false)
		main.errands.drop(l.id)
	main.host.player.inventory.remove("materials:planks", 1)
	# (The answer of a slow machine is waited for.)
	for i in 20:
		if not main.errands.lines.is_empty():
			await _wait_ms(200)
	_check(main.errands.lines.is_empty() and not hud.pinned_errands.visible, "taken off, they are gone: %s, %s" % [main.errands.lines, hud.pinned_errands.visible])
	# The parts after this one open the bag on its own tab.
	hud.bag.show_tab("bag")


## The way back to one's own sack (backlog 2р item 5; SackWay, WayMarks, WayCard): while it lies off the screen its
## mark stands at the edge, whole and clear of the HUD's parts on every screen; it hangs over the sack once that is on
## the screen and is gone beside it. A tap on it opens the sack's card, which puts the mark away; the sack's window on
## the map brings it back and walks there.
func _sack_way(main: Node) -> void:
	var own = main.host.player
	var hud = main.hud
	var marks = hud.way_marks
	var had := [own.sacks.duplicate(), own.sack_ends.duplicate(), root.size]
	var here: Vector3 = main.player.position
	root.size = Vector2i(1280, 720)
	own.sacks.assign([here + Vector3(61.0, 0.0, -47.0)])
	own.sack_ends.assign([main.clock.now() + 4.5])
	own.state_changed.emit()
	await _frames(6)
	_check(marks._marks.size() == 1 and hud.sack_way.marked() == [0], "one's own sack has its mark: %s" % [marks._marks.keys()])
	await _on_screens(main, _sack_mark_here.bind(main))
	own.sack_lies(0, here + Vector3(5.0, 0.0, 1.0))
	await _settled(marks)
	var mark = marks._marks.values()[0]
	_check(mark.hangs and mark.over and mark.turn == marks.TURNS / 2 and mark.words == [hud.sack_way.far(0)],
		"on the screen it hangs over the sack, its tip down: %s" % [[mark.hangs, mark.turn, mark.words]])
	own.sack_lies(0, here + Vector3(1.0, 0.0, 1.0))
	await _wait_ms(500)
	_check(marks._marks.is_empty(), "beside the sack there is no mark")
	own.sack_lies(0, here + Vector3(61.0, 0.0, -47.0))
	await _wait_ms(500)
	await _settled(marks)
	_check(await _tap(marks._marks.values()[0]) and hud.way_card.visible, "a tap on the mark opens the sack's card")
	var answers: Array = hud.way_card.card.find_children("*", "Button", true, false)
	_check(hud.way_card.card.sub().text == hud.sack_way.facts(0) and answers.size() == 2, "it says how far and for how long: " + hud.way_card.card.sub().text)
	await _tap(answers[0])
	await _wait_ms(500)
	_check(not hud.way_card.visible and marks._marks.is_empty() and hud.sack_way.is_off(0), "«Hide the mark» puts it away")
	var map = hud.map_view
	map.open()
	await _frames(3)
	map.tap(hud.minimap.sack_box(hud.sack_way.cell(0), Rect2(Vector2.ZERO, map.well.size), map.centre, map.zoom()).get_center())
	await _frames(2)
	_check(map.editing == -5 and map._popup.visible and map._sign_text.text.ends_with(hud.sack_way.facts(0)) and not map._name.is_visible_in_tree(),
		"a tap on the sack on the map tells of it: %s" % map._sign_text.text)
	_check(map._pin.is_visible_in_tree() and map._pin.tooltip_text == "[pin_on_the_screen]" and await _tap(map._pin) and not hud.sack_way.is_off(0),
		"its pin brings the mark back at once")
	map._walk_there()
	await _frames(2)
	_check(main.controls.tap_walk.walking_far() and not map.visible and marks._marks.size() == 1, "«Walk here» walks to the sack")
	main.controls.tap_walk.stop()
	await _tap(marks._marks.values()[0])
	await _tap(hud.way_card.card.find_children("*", "Button", true, false)[1])
	_check(main.controls.tap_walk.walking_far() and not hud.way_card.visible, "the card's «Walk to the sack» too")
	main.controls.tap_walk.stop()
	own.sacks.assign(had[0])
	own.sack_ends.assign(had[1])
	own.state_changed.emit()
	root.size = had[2]
	main.player.position = here
	main.host.place(here)
	await _frames(6)


## The mark of a sack off the screen, on the screen in hand.
func _sack_mark_here(at: String, main: Node) -> void:
	var marks = main.hud.way_marks
	for words_for: int in [0, 10000]:
		# With its longer words of the first seconds after a death too.
		marks._words_till = Time.get_ticks_msec() + words_for
		await _settled(marks)
		var m = marks._marks.values()[0]
		var box := _on_screen(m)
		var under: Array = main.hud.standing_parts().filter(func(c: Control) -> bool: return _on_screen(c).intersects(box))
		_check(not m.hangs and _whole(m), "a sack off the screen has its mark at the edge, whole, %s: %s" % [at, box])
		_check(under.is_empty(), "the mark stands clear of the HUD, %s: %s over %s" % [at, box, under.map(func(c: Control) -> Variant: return c.get_script())])
	marks._words_till = 0


## Waits until the marks of the sacks stand where they are to.
func _settled(marks) -> void:
	marks._parts_at = -marks.PARTS_EVERY
	for m in marks._marks.values():
		m.looked_at = -marks.LOOK_EVERY
	await _frames(2)
	for m in marks._marks.values():
		m.at = Vector2.INF
	await _frames(2)


## A sign's window on a touch screen: its buttons act as the finger lifts, and the field keeps
## the keys while a button is held; a finger lifted off the field lets it go; the world under
## the window is not touched; closing it lets the keys go.
func _sign_window(main: Node) -> void:
	root.size = Vector2i(920, 1600)
	main.controls.set_touch(true)
	await _frames(3)
	main.hud.open_sign({"cell": Vector3i(0, 0, 0), "item": "tools:sign"})
	await _frames(3)
	var w: Control = main.hud.sign_window
	var field: LineEdit = w.line_edits[0]
	var shut: Button = w.cross
	var at := field.get_global_rect().get_center()
	var shut_at := shut.get_global_rect().get_center()
	# The keyboard coming up moves the window: the finger lifts over a button.
	_touch(at, true)
	await _frames(2)
	_touch(shut_at, false)
	await _frames(3)
	_check(main.hud.sign_window == w and field.has_focus(),
		"a touch begun on a line keeps it, lifted over a button that does not act")
	_touch(at, true)
	_touch(at, false)
	await _frames(3)
	_check(field.has_focus(), "a tap on a sign's line gives it the keys")
	_check(main.hud.covers(Vector2(4, 4)), "nothing under a sign's window is a tap on the world")
	var on := shut.get_global_rect().get_center()
	_touch(on, true)
	await _frames(3)
	_check(main.hud.sign_window == w and field.has_focus(), "a button pressed does not act yet, the line keeps the keys")
	_touch(on, false)
	await _frames(3)
	_check(main.hud.sign_window == null and not is_instance_valid(w) or w.is_queued_for_deletion(),
		"the window closes as the finger lifts off its button")
	main.hud.open_sign({"cell": Vector3i(0, 0, 0), "item": "tools:sign"})
	await _frames(3)
	w = main.hud.sign_window
	field = w.line_edits[0]
	at = field.get_global_rect().get_center()
	_touch(at, true)
	_touch(at, false)
	await _frames(3)
	_touch(Vector2(4, 4), true)
	_touch(Vector2(4, 4), false)
	await _frames(3)
	_check(main.hud.sign_window == w and not field.has_focus(), "a finger lifted off the line lets it go, the window stays")
	w.close()
	await _frames(2)
	main.hud.chat.open()
	await _frames(2)
	_check(main.hud.chat.field.is_editing(), "the chat opens with its field edited (the phone's keyboard up)")
	main.hud.chat.close()
	main.controls.set_touch(false)


## The screen shown, searched for a key left untranslated (Lang.keys_shown): `what` is
## the window and the tab.
## The sleep screen lies under every button and panel of the HUD: a tap on the bag, the
## map, the menu or the hotbar opens it and does not wake the sleeper (the user's ask of
## 2026-12-11); a tap on the world falls through to the sleep screen and wakes.
func _sleep_under_buttons(main: Node) -> void:
	var hud: Control = main.hud
	var at: int = hud.sleep.get_index()
	for name in ["top_row", "level_box", "level_fold", "minimap", "camera_box", "camera_fold", "photo_side", "hotbar", "_bag_meter", "clock_panel", "quick",
			"vitals", "stick", "action_button", "_jump", "map_view", "bag", "chat", "_shade"]:
		var c = hud.get(name)
		while c != null and c.get_parent() != hud:
			c = c.get_parent()
		_check(c != null and c.get_index() > at, "the HUD's %s lies over the sleep screen" % name)


## The words of every window opened keep the kit's one edge (TextEdges).
var _edges := TextEdges.new()
## And what stands in a button keeps inside it (CellFit).
var _cells := CellFit.new()


func _frames(n: int) -> void:
	await super(n)
	var wrong := _edges.wrong(root)
	if not wrong.is_empty():
		_check(false, "words off the kit's edge at %s: %s" % [root.size, wrong])
	var over := _cells.wrong(root)
	if not over.is_empty():
		_check(false, "larger than the button it stands in at %s: %s" % [root.size, over])


func _sweep(what: String) -> void:
	await _frames(3)
	var left := Lang.keys_shown(root)
	_check(left.is_empty(), "%s: no key left untranslated: %s" % [what, left])
	var off := _off_screen()
	var at := "%s at %s" % [what, root.size]
	_check(off.is_empty(), "%s: every window's panel on the screen: %s" % [at, off])


## The panels of the windows shown (a visible node's visible `panel`, as the UI kit's windows and
## the bag have) that reach past the screen: "<window>: <its rect>" each (audit UI-9).
func _off_screen() -> Array[String]:
	var out: Array[String] = []
	var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(1.0)
	for n: Node in root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or not "panel" in c:
			continue
		var p: Variant = c.get("panel")
		if p is Control and p.is_visible_in_tree() and not screen.encloses(p.get_global_rect()):
			out.append("%s: %s" % [c.name, p.get_global_rect()])
	return out


## The interface's words by language, read once (_arrows).
var _said := {}


## The texts of the buttons shown under `node` that have the arrow «>» (Kit.leads), top to bottom. In every
## language the words of such a button must keep clear of its arrow.
func _arrows(node: Node) -> Array:
	var out := []
	for b: Button in node.find_children("*", "Button", true, false):
		if not b.is_visible_in_tree() or not b.draw.get_connections().any(
				func(c: Dictionary) -> bool: return c.callable.get_method() == &"_draw_lead"):
			continue
		out.append(b.text)
		var to := b.size.x - Kit.LEAD_ROOM - UiStyle.icon("next").get_width() - 4.0
		for l: Array in Lang.LANGS:
			if not _said.has(l[0]):
				_said[l[0]] = Lang.read("%s/core/lang/%s.yaml" % [Content.ROOT, l[0]])
			var wide := UiStyle.text_width(_said[l[0]].get(b.text, b.text))
			var ends := (b.size.x + wide) * 0.5
			if b.alignment == HORIZONTAL_ALIGNMENT_LEFT:
				ends = b.get_theme_stylebox("normal").get_margin(SIDE_LEFT) + wide
			_check(ends <= to, "%s: the words of %s end at %.0f, clear of the arrow (%.0f)" % [l[0], b.text, ends, to])
	return out


## Every window of the game and every tab of it, in Russian: the bag's tabs, the map,
## the gestures, the chat, the pause, the settings and the playtest page with all their
## sections, and the main menu's pages and screens (the server's, «Присоединиться», a new
## world, the worlds saved).
## The animals the knowledge book can show (not the people).
static func book_species() -> Array:
	return AiRules.SPECIES.keys().filter(func(id: String) -> bool: return id != AiRules.HUMAN)


## The bag's list scrolls by finger (DragScroll watches every touch in `_input`): open alone it
## takes a finger, under the pause and its settings it does not (the user, 2026-12-21: the bag
## scrolled through the settings).
func _bag_under_windows(main: Node) -> void:
	var hud = main.hud
	var was_size: Vector2i = root.size
	root.size = Vector2i(360, 800)
	await _frames(3)
	if not hud.bag.visible:
		hud.toggle_bag()
	await _frames(3)
	_check(hud.bag.visible and await _bag_grabs(hud), "bag: its list takes a finger when nothing is over it")
	hud.toggle_menu()
	await _frames(2)
	_check(hud.pause_open() and not await _bag_grabs(hud), "bag: under the pause its list keeps still")
	_check(await _tap(main.menu.buttons["settings"]), "bag: the pause opens the settings")
	await _frames(3)
	_check(hud.settings_window.visible and not await _bag_grabs(hud), "bag: under the settings its list keeps still")
	_check(await _tap(_button_in(hud.settings_window, "[close]")), "bag: the settings' cross takes a tap")
	await _frames(3)
	_check(await _tap(main.menu.buttons["resume"]), "bag: «Продолжить» takes a tap")
	await _frames(2)
	_check(hud.bag.visible and await _bag_grabs(hud), "bag: its list takes a finger again once they close")
	hud.toggle_bag()
	root.size = was_size
	await _frames(2)


## Whether a finger pressed and lifted in the middle of the bag's list took hold of it.
func _bag_grabs(hud: Node) -> bool:
	var drag = hud.bag.drag
	var at: Vector2 = hud.bag.scroll.get_global_transform_with_canvas() * (hud.bag.scroll.size * 0.5)
	var before: int = drag.touched
	for down: bool in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.pressed = down
		e.position = at
		hud.get_viewport().push_input(e)
		await process_frame
	return drag.touched > before


## Every window the pause opens, by real taps (pressed and lifted at the button's middle, as a
## finger): from the pause down to the deepest window and back by each window's own «Назад»,
## «Закрыть» or cross, and after each way back the pause answers a tap again (user 2026-12-15:
## back from «Настройки» or «Тестирование» the pause took no tap). Then the knowledge book by its button over the game.
func _walk_windows(main: Node) -> void:
	var hud = main.hud
	var settings_script = main.settings.get_script()
	var was: bool = settings_script.testing_unlocked
	# A phone held upright: every window and its buttons on the screen.
	var was_size: Vector2i = root.size
	root.size = Vector2i(360, 800)
	await _frames(3)
	settings_script.testing_unlocked = true
	# A headless window never hears the mouse come in: without it the GUI hovers nothing.
	if not hud.get_viewport().get_meta("walk_mouse_in", false):
		hud.get_viewport().notify_mouse_entered()
		hud.get_viewport().set_meta("walk_mouse_in", true)
	hud.toggle_menu()
	await _frames(2)
	_check(hud.pause_open(), "walk: the pause is open")
	# Each button of the pause, opened and closed by its own way back, then the pause takes a tap.
	for way: Array in [["settings", "[close]"], ["test", "[close]"]]:
		_check(await _tap(main.menu.buttons[way[0]]), "walk: the pause takes a tap on %s" % way[0])
		await _frames(2)
		var top := _top_system(hud)
		_check(top != null and not hud.pause_open(),
			"walk: %s stands in place of the pause" % way[0])
		var back := _button_in(top, way[1]) if top != null else null
		_check(back != null and await _tap(back), "walk: %s's %s takes a tap" % [way[0], way[1]])
		await _frames(3)
		_check(hud.pause_open() and _top_system(hud) == null, "walk: the pause is back over all after %s" % way[0])
	# The deepest: «Тестирование» → «Витрина интерфейса» → «Окна» → each sample window, then back up.
	_check(await _tap(main.menu.buttons["test"]), "walk: the pause opens «Тестирование»")
	await _frames(2)
	var gallery: Control = hud.settings_window.open_gallery()
	await _frames(2)
	_check(_top_system(hud) == gallery, "walk: the gallery stands on top")
	gallery.show_section("windows")
	await _frames(2)
	for key: String in ["[open_a_window]", "[open_a_full_window]"]:
		var open := _button_in(gallery, key)
		_check(open != null and await _tap(open), "walk: the gallery's %s takes a tap" % key)
		await _frames(2)
		var sample := _top_system(hud)
		_check(sample != null and sample != gallery and sample.get_script() != gallery.get_script(),
			"walk: the window of %s stands over the gallery" % key)
		var close := _button_in(sample, "[close]") if sample != null else null
		_check(close != null and await _tap(close), "walk: the sample's «Закрыть» takes a tap")
		await _frames(3)
		_check(_top_system(hud) == gallery, "walk: the gallery is on top again after %s" % key)
	# The words at the gallery's own controls (Callouts): over it, gone by a tap on their button.
	var show := _button_in(gallery, "[show_the_words]")
	_check(show != null and await _tap(show), "walk: the gallery's [show_the_words] takes a tap")
	await _frames(2)
	var words := _top_system(hud)
	_check(words != null and words != gallery and words.has_method("takes"), "walk: the words stand over the gallery")
	if words != null and words.has_method("takes"):
		await _card_takes(words)
		var got_it := _button_in(words, "[got_it]")
		_check(got_it != null and await _tap(got_it), "walk: their «Понятно» takes a tap")
		await _frames(3)
		_check(_top_system(hud) == gallery, "walk: the gallery is on top again after the words")
	var close_gallery := _button_in(gallery, "[close]")
	_check(close_gallery != null and await _tap(close_gallery), "walk: the gallery's «Закрыть» takes a tap")
	await _frames(3)
	_check(_top_system(hud) == hud.settings_window, "walk: «Тестирование» is back after the gallery")
	_check(await _tap(_button_in(hud.settings_window, "[close]")), "walk: «Тестирование»'s cross takes a tap")
	await _frames(3)
	_check(hud.pause_open(), "walk: the pause is back at the end")
	_check(await _tap(main.menu.buttons["resume"]), "walk: «Продолжить» takes a tap")
	await _frames(2)
	_check(not hud.pause_open() and not main.get_tree().paused, "walk: the game goes on")
	# With an article new in the book its button opens that one, and «Назад» leads to the list first: here none is.
	_marks_anew(main, load("res://src/client/ui/book/knowledge_book.gd").all_keys(main))
	_check(await _tap(hud.book_button), "walk: the game takes a tap on the book's button")
	await _frames(2)
	_check(hud.book_open() and _top_system(hud) == hud.book_window, "walk: the book stands over the game")
	# Another tab, back by the arrow in the head's corner, there only while there is a screen to go back to; then the cross.
	_check(not hud.book_window.arrow.visible, "walk: the book opens with no arrow back")
	hud.book_window.go_tab("plants")
	await _frames(2)
	_check(hud.book_window.arrow.visible and await _tap(hud.book_window.arrow), "walk: the book's «Назад» takes a tap")
	await _frames(3)
	_check(hud.book_open() and hud.book_window.tab == "items" and not hud.book_window.arrow.visible, "walk: the first tab is back, the arrow gone")
	var out := _button_in(hud.book_window, "[close]")
	_check(out != null and await _tap(out), "walk: the book's cross takes a tap")
	await _frames(3)
	_check(_top_system(hud) == null and not main.get_tree().paused, "walk: the game goes on after the book")
	settings_script.testing_unlocked = was
	root.size = was_size
	await _frames(2)


## The shown system window drawn last (Hud.SYSTEM_MENU), the one a tap reaches first.
func _top_system(hud: Node) -> Control:
	var top: Control = null
	for c: Node in hud.get_children():
		if c is Control and c.visible and c.is_in_group("system_menu"):
			top = c
	return top


## The first shown button under `node` whose text (a key) is `key`, or a picture's whose tip is.
func _button_in(node: Node, key: String) -> Button:
	if node == null:
		return null
	for c: Node in node.find_children("*", "Button", true, false):
		var b := c as Button
		if (b.text == key or b.text == "" and b.tooltip_text == key) and b.is_visible_in_tree():
			return b
	return null


## A tap on `b` as a finger makes it: the mouse pressed and lifted at its middle, through the
## viewport; true when the button heard it (its `pressed`).
func _tap(b: Control) -> bool:
	if b == null:
		return false
	var heard := [false]
	var on := func() -> void: heard[0] = true
	if b is BaseButton:
		(b as BaseButton).pressed.connect(on, CONNECT_ONE_SHOT)
	var at: Vector2 = b.get_global_transform_with_canvas() * (b.size * 0.5)
	var port := b.get_viewport()
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		port.push_input(e)
		await process_frame
	if is_instance_valid(b) and b is BaseButton and (b as BaseButton).pressed.is_connected(on):
		(b as BaseButton).pressed.disconnect(on)
	return heard[0]


## Drawing on a floor (SketchDesk): the camera comes near and turns to it, the HUD and the player are hidden; a stroke across
## two sizes of the frame is drawn through the server, costs chalk and is on the client's copy; cancelled, nothing changes.
func _sketch_desk(main: Node) -> void:
	var hud = main.hud
	var view = main.view
	var turn: int = view.turn_steps
	var scale: float = view.view_scale
	var drawings = main.session.drawings
	var bag = main.host.player.inventory
	var feet := Vector3i((main.player.position / main.CELL).floor())
	var floor_cell := Vector3i.MAX
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var c := feet + Vector3i(d.x, -1, d.y)
		if main.world.get_cell(c.x, c.y + 1, c.z) == main.Mat.AIR and main.placed.at(c + Vector3i.UP).is_empty():
			floor_cell = c
			break
	var was: int = main.world.get_cell(floor_cell.x, floor_cell.y, floor_cell.z)
	main.session.world.set_cell(floor_cell.x, floor_cell.y, floor_cell.z, main.Mat.index("materials:brick"))
	bag.add("materials:chalk", 1)
	hud.open_sketch(floor_cell, 4, 1)
	await _frames(20)
	var desk = hud.sketch
	_check(hud.sketch_on() and not hud.visible and not main.player.visible and view.view_scale > scale, "drawing hides the HUD and the player and comes near")
	var o: Vector2i = Vector2i.ONE * desk.HALF * 8
	desk.grid.press(o + Vector2i(1, 1))
	desk.grid.lift(o + Vector2i(1, 1))
	desk._resize(0, -99)
	desk._resize(1, -99)
	_check(desk.blocks == Vector2i.ONE and desk.grid.points[(o.y + 1) * desk.SketchGrid.SIDE + o.x + 1] == 1, "a smaller frame loses nothing")
	desk.leave()
	await _frames(2)
	_check(drawings.count == 0 and hud.visible and main.player.visible and view.turn_steps == turn and is_equal_approx(view.view_scale, scale)
		and main.chunks.desk_base == null, "cancelled, nothing is drawn and all is as before")
	hud.open_sketch(floor_cell, 4, 1)
	desk.grid.press(o + Vector2i(1, 1))
	desk.grid.lift(o + Vector2i(1, 1))
	desk.draw_it()
	await _frames(10)
	_check(not hud.sketch_on() and drawings.count == 1 and main.drawings.count == 1 and main.host.player.inks.get("materials:chalk") == 1,
		"drawn through the server: %d, %d" % [drawings.count, main.drawings.count])
	hud.open_sketch(floor_cell, 4, 1)
	desk.clear()
	desk.draw_it()
	await _frames(10)
	_check(drawings.count == 0 and main.drawings.count == 0, "rubbed out")
	bag.remove("materials:chalk", 1)
	main.session.world.set_cell(floor_cell.x, floor_cell.y, floor_cell.z, was)


## The photo mode (PhotoMode): the HUD hides, the player stands still, the camera is let go of
## the player and moved within its reach, zooms, and everything comes back as it was on leaving.
func _photo_mode(main: Node) -> void:
	var hud = main.hud
	var view = main.view
	var height: float = view.target_height
	var turn: int = posmod(view.turn_steps, view.TURNS)
	hud.toggle_menu()
	await _frames(2)
	hud.open_photo()
	await _frames(2)
	var ph = hud.photo
	_check(hud.photo_on() and not hud.visible and not hud.pause_open(), "the photo mode hides the HUD and the pause")
	_check(view.free_at.is_finite(), "the photo mode lets the camera go of the player")
	_check(main.player.body.move_input == Vector2.ZERO, "the player stands still in the photo mode")
	ph._drag(Vector2(-4000.0, 0.0))
	var p: Vector3 = main.player.position
	var off := Vector2(view.free_at.x - p.x, view.free_at.z - p.z).length()
	_check(off > 1.0 and off <= ph.REACH + 0.01, "a drag moves the camera, no farther than its reach: %.2f" % off)
	ph.zoom_by(1)
	_check(view.target_height < height, "the photo mode zooms in by the pixel size")
	view.turn_by(2)
	ph._set_frame(1)
	ph._set_filter(3)
	ph._set_aspect(1)
	await _frames(2)
	_check(is_equal_approx(ph.crop.size.x, ph.crop.size.y), "a square picture's crop is square: %s" % ph.crop)
	_check(view.grade_mat.get_shader_parameter("photo_on") == true, "a filter colours the world")
	# The photo's own sky: winter at once on this screen, through the server's snapshots, the world's untouched.
	var clock = main.clock
	var season: int = clock.season
	var other: int = (season + 2) % 4
	ph.season = other
	ph.weather = ph.WEATHER_IDS.find("rain")
	ph.sun = 2
	ph._apply_sky()
	await _frames(2)
	clock.from_snapshot(main.session.clock.snapshot())
	_check(clock.season == other and clock.rain + clock.snowing > 0.2 and absf(clock.sun_time() - 0.5) < 0.01,
		"the photo's sky lays its season, weather and hour over the server's: %d %.2f %.2f" % [clock.season, clock.rain + clock.snowing,
			clock.sun_time()])
	_check(main.session.clock.season == season, "the photo's sky leaves the world's season as it was")
	_check(main.sky.grass.is_equal_approx(main.sky.GRASS[other]), "the photo's season colours the grass at once")
	if ph.alone():
		ph.toggle_freeze()
		_check(Engine.time_scale == 0.0 and view.real_time, "«Замереть» stops the world, the camera on the real time")
		# The world stands still, so nothing would ever get rough or calm by itself.
		ph.weather = ph.WEATHER_IDS.find("storm")
		ph._apply_sky()
		await _frames(3)
		_check(main.sky.wave_rough > 0.5 and main.sky.sea_rough > 0.5,
			"a storm picked for a still photo raises the water's waves and the surf at once (%.2f, %.2f)" % [main.sky.wave_rough, main.sky.sea_rough])
	ph.leave()
	await _frames(2)
	_check(not hud.photo_on() and hud.visible and not view.free_at.is_finite(), "leaving the photo mode shows the HUD again")
	_check(Engine.time_scale == 1.0 and not view.real_time, "leaving the photo mode lets the world go on")
	_check(view.target_height == height and posmod(view.turn_steps, view.TURNS) == turn,
		"leaving the photo mode puts back the zoom and the turn")
	_check(view.grade_mat.get_shader_parameter("photo_on") == false, "leaving the photo mode drops its filter")
	_check(clock.season == season and clock.look.is_empty(), "leaving the photo mode gives the world's sky back")


## The photo mode's buttons with a list of choices open over them: whole on every screen, at the interface's own scale where
## it is of the usual size. The list of the screen's effects is made of the picture on the screen (none headless); it is
## shorter than the sky's.
func _photo_buttons(main: Node) -> void:
	main.hud.open_photo()
	await _frames(2)
	await _on_screens(main, _photo_lists.bind(main.hud.photo))
	main.hud.photo.leave()
	await _frames(2)


func _photo_lists(at: String, ph) -> void:
	for list: String in ["frame", "filter", "aspect", "sky"]:
		ph._toggle_list(list)
		await _frames(2)
		_check(_whole(ph._bar) and (not at.begins_with("2") or ph._bar.scale == Vector2.ONE),
			"the photo mode's buttons and its list «%s» are whole on the screen, %s: %s at %s" % [list, at, _on_screen(ph._bar), ph._bar.scale])
	ph._toggle_list("sky")
	await _frames(2)
	_check(_whole(ph._bar), "the photo mode's buttons alone are whole on the screen, %s: %s" % [at, _on_screen(ph._bar)])


## «Интерфейс → Окна» (queue 2м item 5) on a phone held upright: the bag's window stands at the
## bottom, a gap over the hotbar's tab or over the hotbar too, no taller than half the screen,
## the view lifting the character over a window that would cover them; landscape keeps the middle.
func _low_windows(main: Node) -> void:
	var hud = main.hud
	var bag = hud.bag
	var root: Window = main.get_tree().root
	var was: Vector2i = root.size
	root.size = Vector2i(600, 1304)
	await _frames(2)
	var tall: Vector2 = hud.size
	_check(tall.y > tall.x, "an upright screen for the check: %s" % tall)
	for tab: String in ["bag", "craft"]:
		bag.show_tab(tab)
		hud.set_low_windows(bag.OVER_BAR)
		await _frames(2)
		var bottom: float = bag.panel.position.y + bag.panel.size.y
		_check(absf(bottom - (bag.bar_top - bag.LOW_GAP - bag.EDGE)) < 1.0 and bag.panel.size.y <= tall.y * 0.5,
			"«над панелью»: the %s's window ends a gap over the hotbar: %.0f over %.0f" % [tab, bottom, bag.bar_top])
		var covers: bool = bag.panel.position.y < tall.y * 0.5 + hud.FIGURE_ROOM
		_check((main.view.lift > 0.0) == covers, "the view lifts the character only over a window covering them: %.1f" % main.view.lift)
		hud.set_low_windows(bag.TO_BOTTOM)
		await _frames(2)
		_check(absf(bag.panel.position.y + bag.panel.size.y - (tall.y - bag.EDGE)) < 1.0,
			"«до низа»: the %s's window ends at the screen's bottom: %.0f" % [tab, bag.panel.position.y + bag.panel.size.y])
	hud.set_low_windows(bag.MIDDLE)
	await _frames(2)
	_check(main.view.lift == 0.0, "the middle again: the view on the character again")
	root.size = Vector2i(1304, 600)
	await _frames(2)
	hud.set_low_windows(bag.TO_BOTTOM)
	await _frames(2)
	var wide: Vector2 = hud.size
	# In the middle of the room over the hotbar, under the state where it would cover it (_bag_under_state).
	var mid := maxf(bag._least_top(), floorf((wide.y - bag.HOTBAR - bag.panel.size.y * bag.drawn) * 0.5))
	_check(wide.x > wide.y and main.view.lift == 0.0 and absf(bag.panel.position.y - mid) <= 1.0,
		"a landscape screen keeps the window in the middle: %.0f of %.0f, %s" % [bag.panel.position.y, mid, wide])
	hud.set_low_windows(bag.MIDDLE)
	root.size = was
	await _frames(2)


## What an option of «Настройки» or «Тестирование» does, said under its name or its button (SettingsMenu.ABOUT): every
## text has its option on a computer or on a touch screen, takes two lines at most in the languages all texts are written
## in, and is counted in the height the window keeps for the tab.
func _settings_about(main: Node, menu: Control) -> void:
	var touch: bool = main.controls.touch
	var lang: String = Lang.code
	var met := {}
	for code: String in ["en", "ru"]:
		Lang.use(code)
		for on: bool in [false, true]:
			main.controls.touch = on
			for page: String in ["settings", "test"]:
				for sec: Array in menu.tabs_of(page):
					for r: Variant in menu.section_rows(sec[0]):
						var name: String = r[0] if r is Array else r.get("action", "") if r is Dictionary else ""
						if r is Array and ChoiceRows.switch_on(r[1]) < 0:
							var long: Array = r[1].filter(func(v: Variant) -> bool: return UiStyle.text_lines(str(v), menu.VALUE_WIDTH) > 2)
							_check(long.is_empty(), "%s: values of %s over two lines: %s" % [code, name, long])
						if not menu.ABOUT.has(name):
							continue
						met[name] = true
						var wide: float = menu.ROW_WIDTH - (ChoiceRows.TRACK_ROOM + 2 if r is Array and ChoiceRows.switch_on(r[1]) >= 0 else 0)
						_check(UiStyle.text_lines(menu.ABOUT[name], wide) <= 2, "%s: over two lines under the name of %s" % [code, name])
	main.controls.touch = touch
	Lang.use(lang)
	for name: String in menu.ABOUT:
		# The screen's sync has its row where the game has a window.
		_check(met.has(name) or name == "[vsync]" and not main.settings.can_window_mode(),
			"an option %s in the settings to say this of" % name)
	for page: String in ["settings", "test"]:
		main.hud.open_settings(page)
		for sec: Array in menu.tabs_of(page):
			menu.show_section(sec[0])
			await _frames(2)
			var told: int = menu._height(menu.section_rows(sec[0]), menu._columns)
			var stands := int(menu.list.get_combined_minimum_size().y)
			# A tab with no scroll bar has wider rows, where a text may take a line less.
			_check(stands <= told and told - stands <= 24, "%s, %s: the window keeps %d for rows standing %d tall" % [page, sec[0], told, stands])


## The main options (MainOptions) with «Показать все настройки» off, as the game comes: a tab of «Настройки» and
## «Тестирование» begins with these, a strip at its end opens the rest under them and folds it again; a tab of none is not
## there. The switch of «Другое» puts each option in its place, with no strip. The dots lead to a folded one by its strip.
func _main_options(main: Node, menu: Control) -> void:
	var s = main.settings
	var hud = main.hud
	# Every main option is a row of its tab, on a computer or on a touch screen.
	var touch: bool = main.controls.touch
	var consents := [s.analytics, s.improve]
	s.analytics = true
	s.improve = true
	SavesFile.everywhere = true
	var lost := []
	for way: String in MainOptions.MAIN:
		if way.begins_with("host/"):
			continue
		var there := {}
		for on: bool in [not touch, touch]:
			main.controls.touch = on
			for r: Variant in menu._all_rows(way.get_file()):
				there[menu.key_of(r)] = true
		# The screen's mode has its row where the game has a window or a page to fill the screen.
		lost.append_array(MainOptions.MAIN[way].filter(func(key: String) -> bool:
			return not there.has(key) and not key in ["screen_mode", "full_screen"]).map(func(key: String) -> String: return way.path_join(key)))
	_check(lost.is_empty(), "every main option is a row of its tab: %s" % [lost])
	s.set_value("all_settings", false)
	_ways_told(menu)
	SavesFile.everywhere = false
	s.analytics = consents[0]
	s.improve = consents[1]
	var named := func() -> Array: return menu.choices.rows.map(func(r: Dictionary) -> String: return MainOptions.bare(r.name.text))
	for page: String in ["settings", "test"]:
		hud.open_settings(page)
		var tabs: Array = menu.PAGES[page].map(func(t: Array) -> String: return t[0])
		var some: Array = tabs.filter(func(t: String) -> bool: return MainOptions.MAIN.get("%s/%s" % [page, t], ["whole"]) != [])
		_check(menu.tab_buttons.keys() == some and (page == "settings") == (some == tabs), "%s: the tabs with a main option alone: %s" % [page, some])
		for sec: Array in menu.tabs_of(page):
			menu.show_section(sec[0])
			await _sweep("%s, %s, the main ones" % [page, sec[0]])
			var way := "%s/%s" % [page, sec[0]]
			if not MainOptions.MAIN.has(way):
				_check(menu._more.is_empty(), "%s shows whole, with no strip" % way)
				continue
			var part: Control = menu._more.part
			var ones: Array = named.call()
			_check(ones.size() > 1 and ones.back() == "more_settings" and ones.slice(0, -1).all(func(key: String) -> bool: return key in MainOptions.MAIN[way]),
				"%s: the main options, then the strip: %s" % [way, ones])
			_check(not part.open and part.size.y == 0.0, "%s: the rest is folded" % way)
			_stands_as_told(menu, page, sec[0], "folded")
			part.strip.pressed.emit()
			part.finish()
			await _sweep("%s, %s, the rest open" % [page, sec[0]])
			var rows: Array = menu._all_rows(sec[0])
			var every: Array = rows.filter(func(r: Variant) -> bool: return r is Array).map(func(r: Array) -> String: return MainOptions.bare(r[0]))
			var open: Array = named.call()
			_check(part.open and open.slice(0, ones.size()) == ones and every.all(func(key: String) -> bool: return open.count(key) == every.count(key)),
				"%s: the strip opens the rest under it: %s of %s" % [way, open, every])
			# What a tab of detailed options alone has comes with the switch, told where the player looks for it.
			_check(open.back() == "show_all_settings" if page == "test" else open.size() == every.size() + 1, "%s: and nothing else: %s" % [way, open])
			var left: int = rows.filter(func(r: Variant) -> bool: return not menu.key_of(r) in MainOptions.MAIN[way] + [""]).size()
			_check(left > 0 and part.strip._words.text == str(left), "%s: the strip tells how many there are: %s of %d" % [way, part.strip._words.text, left])
			_stands_as_told(menu, page, sec[0], "open")
			part.strip.pressed.emit()
			part.finish()
			await _frames(2)
			_check(named.call() == ones and part.size.y == 0.0, "%s: a second tap folds it: %s" % [way, named.call()])
	s.testing_unlocked = false
	_check(menu.key_of(menu.section_rows("world").back().fold.back()) != "show_all_settings", "who cheats on a server alone is told of no tabs they have not")
	s.testing_unlocked = true
	await _part_unfolds(main, menu)
	hud.close_windows()
	# The dots lead to an option in the part by its strip, and it is seen once the part was open.
	_news({"settings/interface/news_marks": "new"})
	hud.paint_news()
	await _frames(1)
	_check(Dot.shown(main.menu.buttons["settings"] if hud.pause_open() else hud.menu_button) == ["new"], "a dot leads to an option in a folded part too")
	hud.open_settings("settings")
	menu.show_section("sound")
	_check(Dot.shown(menu.tab_buttons.interface) == ["new"] and Dot.shown(menu._more.part.strip).is_empty(), "by its tab")
	menu.show_section("interface")
	var strip: Button = menu._more.part.strip
	await _wait_ms(400)
	menu.show_section("sound")
	_check(Dot.shown(strip) == ["new"] and Dot.shown(menu.tab_buttons.interface) == ["new"], "and by the strip of the part, which nobody opened yet")
	menu.show_section("interface")
	var lit := func() -> bool: return menu.choices.rows.any(func(r: Dictionary) -> bool:
		return r.name.text == "[news_marks]" and r.row.get_meta("news", "") == "new")
	menu._turn_part(true)
	menu._more.part.finish()
	_check(lit.call() and Dot.shown(strip).is_empty(), "the part open, the row itself is lit, the strip has no dot")
	await _frames(2)
	menu.scroll.ensure_control_visible(menu.choices.rows.filter(func(r: Dictionary) -> bool: return r.name.text == "[news_marks]")[0].row)
	await _wait_ms(400)
	menu._turn_part(false)
	menu._more.part.finish()
	_check(NewsMarks.kind("settings/interface/news_marks") == "" and Dot.shown(strip).is_empty(), "folded once it was on the screen, it is seen")
	_news({})
	# «Показать все настройки» of «Другое».
	menu.show_section("interface")
	var short: Array = named.call()
	menu.show_section("other")
	_check(named.call()[0] == "show_all_settings" and menu.choices.rows[0].get.call() == 0, "«Другое» starts with the switch, off")
	menu.choices.step(0, 1)
	await _frames(2)
	_check(s.values.all_settings and menu.sections.settings == "other" and menu._more.is_empty(), "turned on, the tab has no strip")
	menu.show_section("interface")
	_check(menu._more.is_empty() and named.call().size() > short.size() and short.slice(0, -1).all(func(key: String) -> bool: return key in named.call()),
		"nor has another, every option in its place: %s" % [named.call()])
	menu.show_section("other")
	menu.choices.step(0, -1)
	await _frames(2)
	_check(not s.values.all_settings and not menu._more.is_empty() and not menu._more.part.open, "turned off there, the detailed ones are folded again")
	menu.show_section("interface")
	_check(named.call() == short, "on every tab: %s" % [named.call()])
	menu.close()
	s.set_value("all_settings", true)


## The rows of tab `key` of `page` stand as tall as the window counts (SettingsMenu._height), its part `how` it is.
func _stands_as_told(menu: Control, page: String, key: String, how: String) -> void:
	var rows: Array = menu.section_rows(key)
	if menu._opened.has("%s/%s" % [page, key]):
		rows.back().open = true
	var told: int = menu._height(rows, menu._columns)
	var stands := int(menu.list.get_combined_minimum_size().y)
	_check(stands <= told and told - stands <= 24, "%s, %s, %s: the window keeps %d for rows standing %d tall" % [page, key, how, told, stands])


## The strip of a tab tapped (FoldPart): the part opens under it with a movement, the rows one after another, the window
## and its list along with it; a tap meanwhile turns it back; another tab ends it. The keyboard opens it too, and it is
## left as it stands while the game runs.
func _part_unfolds(main: Node, menu: Control) -> void:
	var at := "at %s" % root.size
	main.hud.open_settings("settings")
	menu.show_section("game")
	await _frames(3)
	var part: Control = menu._more.part
	var strip: Button = part.strip
	menu.scroll.ensure_control_visible(strip)
	await _frames(2)
	var stood := func() -> Array: return [menu.panel.size, menu.scroll.size.y, menu.scroll.scroll_vertical, menu.choices.rows.size()]
	var folded: Array = stood.call()
	_check(await _tap(strip) and part.moving() and part.open, "a tap on the strip sets the part on its way %s" % at)
	var tall := []
	var tops := []
	var turns := []
	var after := true
	while part.moving():
		tall.append(part.size.y)
		tops.append(strip.get_global_rect().position.y)
		turns.append(strip._arrow.rotation)
		var seen: Array = part._rows.map(func(r: FoldPart.Row) -> float: return r.box.modulate.a / r.alpha)
		after = after and range(1, seen.size()).all(func(i: int) -> bool: return seen[i] <= seen[i - 1])
		await process_frame
	var grows := range(1, tall.size()).all(func(i: int) -> bool: return tall[i] >= tall[i - 1] and tops[i] <= tops[i - 1] + 1.0 and turns[i] >= turns[i - 1])
	_check(tall.size() > 3 and grows and after, "the room grows, the strip only goes up, its arrow turns down, the rows come one after another %s: %s %s" % [at, tall, tops])
	await _frames(4)
	var open: Array = stood.call()
	_check(part.size.y == part.column.get_combined_minimum_size().y and strip._arrow.rotation == 0.0 and part._rows.is_empty()
		and part.column.get_children().all(func(c: Control) -> bool: return c.modulate.a > 0.9), "then it stands whole %s" % at)
	var view: Rect2 = menu.scroll.get_global_rect()
	_check(view.encloses(strip.get_global_rect()) and open[3] > folded[3] and open[1] >= folded[1], "the strip still in sight, the window as tall as it may %s: %s" % [at, open])
	# Turned round on its way: folded, then open again, as it was.
	menu._turn_part(false)
	await _wait_ms(120)
	_check(part.moving() and part.size.y > 0.0, "it folds with a movement too %s" % at)
	menu._turn_part(true)
	_check(part.moving() and part.open, "a tap meanwhile turns it round %s" % at)
	await _until(func() -> bool: return not part.moving())
	await _frames(4)
	_check(stood.call() == open, "open again, all stands as it did %s: %s, was %s" % [at, stood.call(), open])
	# Tapped before its rows are all built (one a frame), the part builds the rest, and they come into their places too.
	menu._turn_part(false)
	for e: Dictionary in menu._kept.values():
		e.list.queue_free()
	menu._kept.clear()
	menu._fill()
	await _frames(2)
	var left: int = menu._more.left.size()
	menu._turn_part(true)
	part = menu._more.part
	var coming: Array = part._rows.map(func(r: FoldPart.Row) -> Array: return [r.box, r.top])
	part.finish()
	await _frames(4)
	# The empty cell at the end of a line of two columns is made anew with the rest.
	coming = coming.filter(func(r: Array) -> bool: return is_instance_valid(r[0]))
	var astray := coming.filter(func(r: Array) -> bool:
		return absf((part.get_global_transform().affine_inverse() * r[0].get_global_transform().origin).y - r[1]) > 0.5)
	_check(left > 0 and coming.size() > 4 and astray.is_empty(), "tapped with %d rows not built yet, it brings each to its place %s: %d of %d astray" % [left, at, astray.size(), coming.size()])
	# Another tab ends the movement; back on the first, its part is as it was left.
	menu._turn_part(false)
	await _frames(2)
	menu._turn_part(true)
	menu.show_section("sound")
	_check(not part.moving() and not menu.rides, "another tab ends the movement %s" % at)
	menu.show_section("game")
	await _frames(4)
	_check(menu._more.part == part and part.open and menu.choices.rows.size() == open[3], "back on the tab, its part is open as it was left %s" % at)
	menu.close()
	main.hud.open_settings("settings")
	await _frames(3)
	_check(menu._more.part.open and menu.panel.size == open[0], "the window opened anew too %s: %s" % [at, menu.panel.size])
	# By the keyboard: the strip takes the focus between the main rows and the rest.
	var at_strip: int = menu._more.main - 1
	menu.choices.set_focus(at_strip + 1)
	await _key(KEY_UP)
	_check(menu.choices.focus == at_strip, "up from the first of the rest is the strip %s" % at)
	await _key(KEY_ENTER)
	_check(not part.open and menu.choices.focus == at_strip and menu.choices.rows.size() == folded[3], "Enter on it folds the part %s" % at)
	await _until(func() -> bool: return not part.moving())
	await _frames(4)
	_check(menu.panel.size == folded[0] and menu.scroll.size.y == folded[1], "folded, the window stands as it did at first %s: %s, was %s" % [at, stood.call(), folded])
	menu.close()


## The ways the game's texts name (the tips, the book, the notices: «Settings → Game → Auto pickup») lead where they say: to
## a tab of «Settings», then to a strip, an option or a button of it, and by «More settings» to one of the folded part alone.
func _ways_told(menu: Control) -> void:
	var lang: String = Lang.code
	var titles := func(rows: Array) -> Array: return rows.map(func(r: Variant) -> String:
		return Lang.t(str(r[0]) if r is Array else str(r.get("title", r.get("action", ""))) if r is Dictionary else ""))
	for code: String in ["en", "ru"]:
		Lang.use(code)
		var ways := RegEx.create_from_string("[“«]%s[”»]?(?: → [“«]?[^“”«»→.,:;\\n]*[^“”«»→.,:;\\n ][”»]?)+" % Lang.t("[settings]"))
		var phrases := Lang.phrases(code)
		var met := 0
		var wrong := []
		for key: String in phrases:
			for m in ways.search_all(str(phrases[key])):
				met += 1
				var steps := Array(m.get_string().split("→")).map(func(step: String) -> String: return step.lstrip(" “«").rstrip(" ”»"))
				var tab: Array = menu.PAGES.settings.filter(func(t: Array) -> bool: return Lang.t(t[1]) == steps[1])
				if tab.is_empty():
					wrong.append([key, m.get_string()])
					continue
				var way := "settings/%s" % tab[0][0]
				var parts: Array = menu.split_rows(way, menu._all_rows(tab[0][0]))
				var ends: Array = steps.slice(2)
				# By the strip that opens the rest of the tab.
				var rest: bool = not ends.is_empty() and ends[0] == Lang.t("[more_settings]")
				var shown: Array = titles.call(parts[1 if rest else 0])
				ends = ends.slice(1 if rest else 0)
				if not ends.all(func(t: String) -> bool: return t in shown):
					wrong.append([key, m.get_string()])
		_check(met > 8 and wrong.is_empty(), "%s: %d ways to a setting named in texts lead there: %s" % [code, met, wrong])
	Lang.use(lang)


func _every_window(main: Node) -> void:
	var hud = main.hud
	hud.toggle_bag()
	for tab: String in ["person", "bag", "craft", "home", "team", "land"]:
		hud.bag.show_tab(tab)
		await _sweep("the bag's tab " + tab)
	await _low_windows(main)
	hud.toggle_bag()
	hud.map_view.open()
	await _sweep("the map")
	hud.map_view.close()
	hud.toggle_gestures()
	await _sweep("the gestures")
	_check(hud.gesture_wheel._drawn.all(func(r: Rect2) -> bool: return r.has_area()), "each gesture's picture is measured, to stand in the middle of its button")
	hud.gesture_wheel.choose("dance")
	await _sweep("the dances")
	_check(hud.gesture_wheel != null and hud.gesture_wheel.list.size() == 4 and main.player.gesture == "", "«Танец» opens the wheel of the dances")
	hud.gesture_wheel.choose("dance_sway")
	_check(hud.gesture_wheel == null and main.player.gesture == "dance_sway", "a dance chosen there is danced")
	hud.make_gesture("")
	hud.toggle_gestures()
	hud.toggle_gestures()
	hud.chat.open()
	# A bot's line is a key: each reader's game puts it into its own language.
	hud.chat.hear(7, "Bot1", "[wheres_the_campfire]")
	await _sweep("the chat")
	_check(hud.chat.lines[-1].text == "Bot1: Где костёр?", "a bot's line in the chat in Russian: %s" % hud.chat.lines[-1].text)
	hud.chat.close()
	await _server_card(main, "")
	await _sweep("a server's card")
	hud.cards.close()
	hud.toggle_menu()
	await _sweep("the pause")
	_check(main.menu.buttons.has("resume") and not hud.visible, "the pause is the main menu, the way back into the game first")
	# Behind the pause menu, its blur whole, the world is not drawn, and drawn again once the game goes on
	# (optimization row 8, Main._still_behind_menu).
	var view_port: SubViewport = main.view.viewport
	var blur_from := Time.get_ticks_msec()
	while main.view.menu_blur < 1.0 and Time.get_ticks_msec() - blur_from < 3000:
		await process_frame
	await _frames(3)
	# Where the main menu's landscape is left over the world (the runs after the first) nothing blurs.
	_check(main.view.menu_blur < 1.0 or view_port.render_target_update_mode == SubViewport.UPDATE_DISABLED,
		"the world is not drawn behind the pause menu: mode %d" % view_port.render_target_update_mode)
	hud.toggle_menu()
	await _frames(2)
	_check(view_port.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE,
		"the world is drawn again once the menu is closed: mode %d" % view_port.render_target_update_mode)
	# The pause stands over every game window, also one lifting itself after it (a refit, the music window's dock):
	# its tap-stopping shade and its menu stay the HUD's last children, and the game's keys open nothing over it.
	hud.toggle_bag()
	hud.toggle_menu()
	hud.bag.move_to_front()
	await _frames(1)
	var last: int = hud.get_child_count() - 1
	_check(hud._shade.get_index() == last and not hud.bag.is_visible_in_tree(),
		"the pause's shade stays over the bag lifted after it, the interface hidden: %d of %d" % [hud._shade.get_index(), last])
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	hud._unhandled_input(esc)
	_check(not hud.pause_open() and hud.bag.visible, "Esc under the pause closes the pause, not the bag under it")
	hud.toggle_bag()
	# A system window opened before the pause (the gallery over «Тестирование», then the game sent away)
	# lifting itself as it refits stays under the pause opened after it.
	var gallery: Control = hud.settings_menu().open_gallery()
	await _frames(1)
	hud.toggle_menu()
	await _frames(1)
	gallery.move_to_front()
	await _frames(1)
	_check(hud.pause_open() and not gallery.is_visible_in_tree(), "the pause stands in the place of the gallery opened before it")
	hud.toggle_menu()
	gallery.close()
	hud.settings_window.close()
	await _frames(1)
	# «Книга знаний»: each tab, a recipe's card, an animal's and a plant's, back, closed.
	var knows = main.workshop.knowledge
	var beast := ""
	for id: String in book_species():
		beast = id
		break
	if beast != "":
		knows.note("creatures", beast, "killed")
	var plant: String = Knowledge.PLANT_KINDS.reduce(func(got: String, kind: String) -> String:
		return got if got != "" or Content.records(kind).is_empty() else str(Content.records(kind)[0].id), "")
	if plant != "":
		knows.note("plants", plant, "gathered")
	var book: Control = hud.open_book()
	await _frames(2)
	for t: String in book.TABS:
		book.show_tab(t)
		await _sweep("the knowledge book's tab " + t)
	# Every card of every tab opens with something on it and no raw key (audit TEST-105): a
	# null article or an empty record is found here, not by the player.
	for t: String in book.TABS:
		book.show_tab(t)
		var empty: Array = []
		var cards := 0
		for id in book.ids_of(t):
			book.open_card(book.CARD_OF[t], str(id))
			cards += 1
			# A collectible card has a page of its own (AlbumCard) in the place of the box the others are laid in.
			var page: Control = book.card_page if t == "album" else book.card_box
			if not page.is_visible_in_tree() or page.get_child_count() == 0 or book.card.is_empty():
				empty.append(str(id))
			if cards % 25 == 0:
				var raw := Lang.keys_shown(book)
				_check(raw.is_empty(), "the knowledge book's %s cards: no key left untranslated: %s" % [t, raw])
				await _frames(1)
		_check(empty.is_empty(), "every card of the knowledge book's tab %s has content, empty: %s" % [t, empty.slice(0, 5)])
		var raw_last := Lang.keys_shown(book)
		_check(raw_last.is_empty(), "the knowledge book's last %s card: no key left untranslated: %s" % [t, raw_last])
	var known: Array = main.workshop.knowledge.recipes()
	_check(not known.is_empty() and book.rows_box.get_child_count() > 0, "the knowledge book lists what is known")
	if not known.is_empty():
		book.open_card("recipe", known[0].id)
		await _sweep("a recipe's card in the knowledge book")
	if beast != "":
		book.show_tab("creatures")
		_check(book.row_of.has(beast), "an animal killed is in the knowledge book")
		book.open_card("creature", beast)
		await _sweep("an animal's card in the knowledge book")
		_check(not book.marks.any_new(book.keys_of("creatures", beast)), "an animal's card opened is no longer new")
	if plant != "":
		book.show_tab("plants")
		book.open_card("plant", plant)
		await _sweep("a plant's card in the knowledge book")
	# «Назад» goes back to the screen before: the card before, the tab before.
	book.show_tab("items")
	var items: Array = book.ids_of("items")
	if items.size() >= 2:
		book.go_card("item", str(items[0]))
		book.go_card("item", str(items[1]))
		book.go_tab("stations")
		book.back()
		_check(book.tab == "items" and book.card == ["item", str(items[1])],
			"«Назад» in the knowledge book goes back to the tab and card before (%s %s)" % [book.tab, book.card])
		book.back()
		_check(book.card == ["item", str(items[0])], "and again to the card before that (%s)" % [book.card])
	# A kind picked in the «Вещи» column leaves only its rows; words searched for look through every kind.
	book.show_tab("items")
	var kind: String = book.group_of("items", str(items[-1])) if not items.is_empty() else ""
	if kind != "":
		book.go_kind(kind)
		var laid: Array = book._laid_of["items"]
		_check(not laid.is_empty() and laid.all(func(r: Array) -> bool: return book.group_of("items", r[1]) == kind),
			"a kind picked in the knowledge book leaves only its things (%s)" % kind)
		book.go_kind("")
		_check(book._laid_of["items"].size() == items.size(), "«Все» shows every thing again")
	book.back()
	book.close()
	# The world stands still till the book is open again: a plant or an animal noticed meanwhile would have it made anew.
	paused = true
	await _frames(2)
	# Closed, the book is kept hidden and shown again as built (optimization row 18): its first tab, no search, nothing
	# to go back to; made anew once what it lists changed.
	_check(is_instance_valid(book) and not book.visible, "the knowledge book closed is kept, hidden")
	book.go_tab("stations")
	var again: Control = hud.open_book()
	_check(is_same(again, book) and again.visible and again.tab == "items" and again._history.is_empty()
		and again._search.words() == "", "opened again, the same book shows its first tab, nothing to go back to")
	paused = false
	again.close()
	await _frames(1)
	var more: Array = book_species().filter(func(id: String) -> bool: return not knows.creature_ids().has(id))
	if not more.is_empty():
		knows.note("creatures", more[0], "killed")
		var made: Control = hud.open_book()
		_check(not is_same(made, book) and made.visible, "a book made anew once an animal more is known")
		made.close()
	hud.toggle_menu()
	await _frames(2)
	main.settings.testing_unlocked = true
	# Every option, not the main ones alone (_main_options has those).
	main.settings.set_value("all_settings", true)
	var menu: Control = hud.settings_menu()
	for page: String in ["settings", "test"]:
		hud.open_settings(page)
		var leads := []
		for sec: Array in menu.tabs_of(page):
			menu.show_section(sec[0])
			await _sweep("%s, %s" % [page, sec[0]])
			leads.append_array(_arrows(menu))
			# What F3 asks of the window, whatever its rows are: one with a switch has no arrows.
			var season: bool = menu.shown_rows.any(func(r: Dictionary) -> bool: return r.name.text == "[season]")
			_check(hud.debug_rects().season.has_area() == season, "%s, %s: F3 tells where the season's arrow is, if it is there" % [page, sec[0]])
		for key: String in (["[privacy_policy]"] if page == "settings" else ["[what_is_drawn]", "[shader_probe]", "[whats_new]"]):
			_check(key in leads, "%s: the arrow on %s, which opens a page of the window: %s" % [page, key, leads])
		for key: String in ["[ui_gallery]", "[screen_effects]", "[close]", "[defaults]"]:
			_check(not key in leads, "%s: no arrow on %s, which opens a window or acts at once" % [page, key])
	# A page opened from another has the arrow back to it beside the cross, which closes the window from there.
	hud.open_settings("settings")
	_check(not menu.arrow.visible and menu.cross.is_visible_in_tree(), "settings: the first page has the cross alone")
	menu.open("keys", "settings")
	_check(menu.arrow.visible and menu.cross.is_visible_in_tree(), "settings: a page under it has the arrow back too")
	menu.arrow.pressed.emit()
	_check(menu.visible and menu.page == "settings" and not menu.arrow.visible, "settings: the arrow goes back to the page it was opened from")
	await _settings_about(main, menu)
	await _main_options(main, menu)
	# «Смерть» of «Настройки»: the words under what a death takes follow what is picked.
	hud.open_settings("settings")
	menu.show_section("game")
	var at: int = menu.choices.rows.map(func(r: Dictionary) -> String: return r.name.text).find("[what_is_lost]")
	var takes: Dictionary = menu.choices.rows[at]
	for i: int in [2, 0, 1]:
		menu.choices.step(at, 1)
		_check(main.session.rules.death_loss == Rules.DEATH_LOSSES[i] and takes.get.call() == i
			and takes.words.text == ServerWords.LOSSES_MEAN[Rules.DEATH_LOSSES[i]], "what a death takes, picked in the settings: %d" % i)
	# The journal's windows («Аналитика», «Подробные данные») are internal text quoting the logs,
	# keys and all; the policy is the player's.
	for page: String in ["changes", "privacy"]:
		menu.open(page)
		await _sweep(page)
		_check(menu._feedback.visible == (page == "changes"), "«Идеи и отзывы» stands under «Что нового» alone (%s)" % page)
	for i in 2:
		await _key(KEY_F3)
	_check(LastLog.pressed_now[-1].ends_with(" key stats"), "a key of the game is kept for a crash's report: %s" % [LastLog.pressed_now])
	menu.close()
	if hud.pause_open():
		hud.toggle_menu()
	main._build_menu()
	var mm = main.menu
	_check(mm.closed.is_connected(hud.menu_closed), "the main menu closing, play beginning, is when a server greets its player")
	main.perf.stalled.emit(30)
	_check(mm.is_open and hud.froze == 0, "the world's first frames behind the menu stand still by themselves: no report is offered")
	await _behind_loading(main)
	# A novelty mark (NewsMarks) in the server's window: dots on the way to it, its row lit there.
	NewsMarks.marks = {"host/settings/cheats_allow": ["new", "2026-12-22"]}
	NewsMarks.all_shown = true
	for page: String in ["top", "multi", "editors"]:
		mm.fill_page(page)
		await _sweep("the main menu's page " + page)
		var arrows := _arrows(mm._box)
		_check(arrows == (["[multiplayer]", "[editors]"] if page == "top" else []),
			"the main menu's page %s: the arrow on what opens a page of the menu only: %s" % [page, arrows])
		if page in ["top", "multi"]:
			_check(Dot.shown(mm.buttons["multi" if page == "top" else "host"]) == ["new"],
				"a dot on the way to the novelty of the server's window, on the page " + page)
	# Where no server can be made the button says where it is, under its name: no room for both on a line.
	mm.host_here = false
	mm.fill_page("multi")
	await _sweep("the page multi in a browser")
	_check(Lang.t(mm.buttons.host.text).split("\n").size() == 2,
		"the place of the server under the button's name: %s" % Lang.t(mm.buttons.host.text))
	mm.host_here = true
	# «Создать сервер» begins with the worlds, «Дальше: сервер» in the place of «Играть».
	mm.open_host()
	await _sweep("the worlds of a server")
	var list: Control = mm.setup_screen
	_check(list.get_script() == WorldList and list.for_server and list._play.text == WorldList.NEXT, "a server begins with its world: %s" % list._play.text)
	var host: Control = await _host_of(mm)
	for i in host._pages.size():
		host.show_tab(i)
		await _sweep("the server's tab %d" % i)
	_check(host._who_strip.get_child(0).get_meta("words").get_child(1).text == "%s · %s" % [Lang.f("[seed]", [main.settings.value("world_seed")]), Lang.t("[first_time_here]")],
		"who goes in, and where to: %s" % host._who_strip.get_child(0).get_meta("words").get_child(1).text)
	host.change()
	await _frames(2)
	_check(not host.visible and host.get_parent().get_child(-1) is CharactersWindow, "«Сменить» opens the characters over it")
	host.get_parent().get_child(-1).back()
	await _frames(2)
	_check(host.visible and mm.setup_screen == host, "left, the server's window is back")
	host.show_tab(host.SETUP_SERVER)
	var lit: Array = host._rows[host.SETUP_SETTINGS].rows.filter(func(r: Dictionary) -> bool: return r.row.get_meta("news", "") != "")
	_check(lit.size() == 1 and lit[0].name.text == "[cheats_allow]" and Dot.shown(host._tabs.get_child(host.SETUP_SETTINGS)) == ["new"],
		"the novelty is lit in the server's window, a dot on its tab: %s" % [lit.map(func(r: Dictionary) -> String: return r.name.text)])
	NewsMarks.marks = NewsMarks.MARKS
	NewsMarks.all_shown = false
	# The question about cloudflared, left twice in one frame (Escape and «Отмена», CI's hands at random): nothing starts.
	host._ask_tunnel({})
	await _sweep("the question about cloudflared")
	var ask = host.tunnel_entry
	ask.back()
	ask.back()
	ask.answered.emit(true)
	_check(host.tunnel_entry == null and host.visible and main.link.made_here() == null, "the question left twice in a frame is left once")
	await _frames(2)
	# «Читы»: for nobody as it comes; what is picked goes to the server's settings.
	_check(host.settings().cheats == "off", "a new server lets nobody cheat")
	for whom: String in main.link.CHEATS:
		host._set_cheats(whom)
		await _sweep("«Читы» of a new server, " + whom)
		_check(host.settings().cheats == whom and host._cheaters.visible == (whom == "listed"),
			"«Читы» picked for a new server: %s" % [host.settings().cheats])
	# «Смерть»: the bag as it comes; what is picked goes to the server's rules, the words under it say what it means.
	var at_death: Dictionary = host._rows[host.SETUP_SETTINGS].rows.filter(func(r: Dictionary) -> bool: return r.name.text == "[what_is_lost]")[0]
	_check(host.settings().rules.death_loss == "bag", "a death on a new server takes the bag")
	for i in Rules.DEATH_LOSSES.size():
		at_death.set.call(i)
		host._rows[host.SETUP_SETTINGS].refresh()
		await _sweep("«Смерть» of a new server, " + Rules.DEATH_LOSSES[i])
		_check(host.settings().rules.death_loss == Rules.DEATH_LOSSES[i]
			and at_death.words.text == ServerWords.LOSSES_MEAN[Rules.DEATH_LOSSES[i]],
			"what a death takes picked for a new server: %s" % [host.settings().rules.death_loss])
	# «Земля»: how long a home is guarded and how many claims there are (decision 245), 0 said in words of its own.
	var on_land := func(name: String) -> Dictionary:
		return host._rows[host.SETUP_SETTINGS].rows.filter(func(r: Dictionary) -> bool: return r.name.text == name)[0]
	for one: Array in [["[home_lasts]", "territory_home_days", 14, "до 14 реальных дней", "[as_any_land]"],
			["[posts_at_first]", "territory_claims", 3, "3 у новичка", "[without_limit]"],
			["[post_per_levels]", "territory_claim_levels", 10, "за 10 уровней", "[no_n2]"]]:
		var row: Dictionary = on_land.call(one[0])
		_check(host.settings().rules[one[1]] == one[2] and row.values[row.get.call()] == one[3],
			"%s of a new server is %s: %s" % [one[0], one[2], row.values[row.get.call()]])
		row.set.call(0)
		_check(host.settings().rules[one[1]] == 0 and row.values[0] == one[4], "%s set to none is «%s»" % [one[0], Lang.t(row.values[0])])
	host._defaults()
	_check(host.settings().cheats == "off" and host.settings().rules.death_loss == "bag"
		and at_death.words.text == ServerWords.LOSSES_MEAN.bag, "«По умолчанию» of the server's window takes them back")
	_check(host.settings().rules.territory_home_days == 14 and host.settings().rules.territory_claims == 3
		and host.settings().rules.territory_claim_levels == 10, "and those of the land")
	host = await _host_options(mm, host)
	# The cross is back at the worlds; a world set up there is made with the mods chosen for it.
	host.close()
	await _frames(2)
	list = mm.setup_screen
	_check(list.get_script() == WorldList and list.for_server and list.tab == 1 and list.page._start_button.text == WorldList.NEXT,
		"the cross of the server of a new world is back at the new world")
	await _sweep("a new world for the server")
	var seed_before = main.settings.values.world_seed
	main.settings.values.world_seed = 4242
	list.page.done.emit(false)
	await _frames(2)
	host = mm.setup_screen
	var chosen: Dictionary = host.settings()
	_check(chosen.seed_value == 4242 and chosen.world == "" and chosen.get("mods") == main.settings.world_mods(), "the server is made of the world set up, with the mods chosen for it")
	host.close()
	await _frames(2)
	list = mm.setup_screen
	list.show_tab(0)
	if list.picked != list.worlds.size() - 1:
		list._pick(list.worlds.size() - 1)
	var saved_one: Dictionary = list.worlds[list.picked]
	list.play()
	host = mm.setup_screen
	_check(host.settings().seed_value == saved_one.seed and host.settings().world == saved_one.dir and not host.settings().has("mods"), "a saved world keeps its own mods")
	mm.close_setup()
	main.settings.values.world_seed = seed_before
	await _joining(main)
	await _restless_window(main)
	await _character_code(main)
	await _saves_asked(main)
	mm.open_join("")
	await _sweep("joining a server")
	await _menu_dots(mm)
	await _updates_awaited(mm)
	mm.open_worlds(1)
	await _sweep("a new world")
	await _start_biome(mm.setup_screen.page)
	mm.close_setup()
	if root.size == Vector2i(1280, 720):
		await _biomes_of_old_worlds(mm)
	mm.open_worlds()
	await _sweep("the worlds saved")
	await _characters_swept(mm.setup_screen)
	mm.close_setup()
	await _demo_world_offered(mm)
	mm.open_settings()
	await _sweep("the menu's settings")
	main.menu.get_parent().queue_free()
	main.menu = null
	main.settings.testing_unlocked = false
	# The main menu hides the HUD; without this the next sizes had no window of the game to look at.
	hud.visible = true
	await _frames(2)


## The server's window of the menu `mm`, by way of «Мир»: of the saved world of folder `dir`, or of a new one.
func _host_of(mm: Control, dir := "") -> Control:
	mm.open_host()
	await _frames(1)
	var list: Control = mm.setup_screen
	if dir == "":
		list.show_tab(1)
		list.page.done.emit(false)
	else:
		var at: int = list.worlds.find_custom(func(w: Dictionary) -> bool: return w.dir == dir)
		if at != list.picked:
			list._pick(at)
		list.play()
	await _frames(2)
	return mm.setup_screen


## «Настройки» of the server's window `host`, made anew by the menu `mm`: what a setting does is said under its name in two
## lines at most (what a death takes in three); the main ones first (MainOptions), then a strip that opens the rest under it,
## the server getting every setting whatever shows. Returns the window as it is then.
func _host_options(mm: Control, host: Control) -> Control:
	var s = mm.game.settings
	var rows_of := func(h: Control) -> Array: return h._rows[h.SETUP_SETTINGS].rows
	var names_of := func(h: Control) -> Array: return rows_of.call(h).map(func(r: Dictionary) -> String: return r.name.text)
	var every: Array = names_of.call(host)
	for name: String in HostScreen.ABOUT:
		_check(name in every or name == "[world_waits]" and mm.game.link.apart() == null, "a setting %s of a server to say this of" % name)
	var main_ones: Array = MainOptions.MAIN["host/settings"]
	_check(main_ones.all(func(key: String) -> bool: return key in every.map(MainOptions.bare)), "every main setting of a server is a row: %s" % [main_ones])
	var lang: String = Lang.code
	for code: String in ["en", "ru"]:
		Lang.use(code)
		for r: Dictionary in rows_of.call(host):
			if r.label != null:
				_check(UiStyle.text_lines(r.name.text, HostScreen.SET_NAME) <= 2 and r["values"].all(func(v: Variant) -> bool:
					return UiStyle.text_lines(str(v), HostScreen.SET_VALUE) <= 2), "%s: %s and its values in two lines at most" % [code, r.name.text])
			if r.get("words") == null:
				continue
			var most := 3 if r.name.text == "[what_is_lost]" else 2
			for text: String in (r.about if r.about is Array else [r.about]):
				_check(UiStyle.text_lines(text, r.words.custom_minimum_size.x) <= most, "%s: over %d lines under the name of %s" % [code, most, r.name.text])
	Lang.use(lang)
	var all: Dictionary = host.settings()
	mm.close_setup()
	s.set_value("all_settings", false)
	host = await _host_of(mm)
	host.show_tab(host.SETUP_SETTINGS)
	await _sweep("the main settings of a server")
	var ones: Array = names_of.call(host)
	_check(ones.map(MainOptions.bare) == main_ones + ["more_settings"], "the main settings of a server, then the strip: %s" % [ones])
	_check(host.settings() == all and host._port != null, "a server gets every setting all the same: %s" % [host.settings()])
	var page: Control = host._pages[host.SETUP_SETTINGS]
	var part: Control = host._part
	var strip: Button = part.strip
	var said := func(box: Control) -> Array:
		var out := []
		for c: Node in box.get_children():
			out.append_array([] if c == part else _texts_of(c))
		return out
	_check(said.call(page).has(Lang.t("[fights]")) and not said.call(page).has(Lang.t("[land]")) and not said.call(page).has(Lang.t("[abandoned]")),
		"a strip with none of them under it is not there: %s" % [said.call(page)])
	_check(["[fights]", "[land]", "[abandoned]"].all(func(k: String) -> bool: return said.call(part.column).has(Lang.t(k))), "it is in the part: %s" % [said.call(part.column)])
	_check(not part.open and part.size.y == 0.0 and strip._words.text == str(every.size() - main_ones.size()), "the strip tells of the %d folded" % (every.size() - main_ones.size()))
	var stood: Array = [host.panel.size, host._scroll.size.y]
	strip.pressed.emit()
	_check(part.moving(), "a tap on it opens them with a movement")
	await _until(func() -> bool: return not part.moving())
	await _sweep("every setting of a server")
	var now: Array = names_of.call(host)
	_check(part.open and now.slice(0, ones.size()) == ones and now.size() == every.size() + 1 and every.all(func(n: String) -> bool: return n in now) and host.settings() == all,
		"every setting is there under it: %s" % [now])
	_check(host._scroll.get_global_rect().encloses(strip.get_global_rect()), "the strip still in sight")
	strip.pressed.emit()
	host.show_tab(host.SETUP_SERVER)
	_check(not part.moving() and not host.rides, "another tab ends the movement")
	host.show_tab(host.SETUP_SETTINGS)
	await _frames(4)
	_check(names_of.call(host) == ones and [host.panel.size, host._scroll.size.y] == stood, "folded, the window stands as it did: %s, was %s" % [[host.panel.size, host._scroll.size.y], stood])
	# A port no server can have: the window opens where it is given.
	var port: String = host._port.text
	host._port.text = "12"
	host.show_tab(host.SETUP_SERVER)
	host._start()
	await _frames(4)
	_check(part.open and host._port.has_focus() and host._scroll.get_global_rect().encloses(host._port.get_global_rect()), "a wrong port, folded away, opens and is in sight")
	host._port.text = port
	host._port.release_focus()
	s.set_value("all_settings", true)
	return host


## The main menu's dots: a newer build's on «Что нового», out once that page was opened; the way to a new row of «Новый
## мир» by «Одиночная игра» and the tab «Новый», out once the row was on the screen.
func _menu_dots(mm: Control) -> void:
	var kept := [Updates.path, Updates.latest, Updates.seen]
	Updates.path = "user://test_versions.cfg"
	Updates.latest = {"version": "9.9.9", "merged": "2999-01-01T00:00:00Z", "changes": []}
	_news({"settings/controls/controls_card": "new", "new/start": "new"})
	mm.close_setup()
	mm.fill_page("top")
	_check(Dot.shown(mm.buttons["settings"]).is_empty(), "no dot leads from the main menu to what the settings show only in a world")
	_check(Dot.shown(mm.buttons["changes"]) == ["unread"] and Dot.shown(mm.buttons["single"]) == ["new"],
		"a newer build: a red dot on «Что нового»; a new row of a new world: a green one on the way to it")
	mm._open_changes()
	await _frames(2)
	mm.settings_menu().close()
	_check(Updates.newer() and Dot.shown(mm.buttons["changes"]).is_empty(), "«Что нового» opened, its dot is out, the update still there")
	mm.open_worlds(0)
	await _frames(2)
	var worlds: Control = mm.setup_screen
	var tab: Control = worlds._tabs.get_child(1)
	_check(Dot.shown(tab) == ["new"], "and the tab «Новый» of the window «Мир»")
	worlds.show_tab(1)
	await _wait_ms(400)
	var lit: Array = worlds.page._choices.rows.filter(func(r: Dictionary) -> bool: return r.row.get_meta("news", "") != "")
	_check(lit.size() == 1 and lit[0].name.text == "[start_n2]" and Dot.shown(tab).is_empty(), "there the row itself is lit, the tab open has no dot")
	worlds.back()
	await _frames(1)
	_check(NewsMarks.kind("new/start") == "" and Dot.shown(mm.buttons["single"]).is_empty(), "seen and left, nothing leads there any more")
	_news({})
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Updates.path))
	Updates.path = kept[0]
	Updates.latest = kept[1]
	Updates.seen = kept[2]


## While a newer build is asked for, a throbber turns in the red dot's place on «Что нового» and before the page's line
## «Проверяем обновления…». The answer changes the page where it stands, the window as large as before; a player who
## reads on further down is left alone, and has the red dot once the page is closed.
func _updates_awaited(mm: Control) -> void:
	var kept := [Updates.path, Updates.latest, Updates.seen, Protocol._build_info]
	var change := func(pr: int) -> Dictionary:
		var day := "2026-%02d-%02d" % [1 + pr / 28, 1 + pr % 28]
		return {"pr": pr, "date": day, "merged": day + "T12:00:00Z", "kind": "new", "text": "Change %d" % pr}
	# More than fit, so that the page scrolls.
	var mine := range(60, 0, -1).map(change)
	Protocol._build_info = {"version": "0.6.60", "commit": "abc1234", "date": mine[0].date, "merged": mine[0].merged, "changes": mine, "weeks": []}
	var newer := {"version": "0.6.62", "merged": change.call(62).merged, "changes": [change.call(62), change.call(61)] + mine}
	Updates.path = "user://test_versions.cfg"
	Updates.latest = {}
	Updates.seen = ""
	var asker := Node.new()
	Updates._asker = asker
	mm.fill_page("top")
	await _frames(2)
	var b: Button = mm.buttons["changes"]
	var ring: Control = b.get_node(Dot.NODE).get_child(0)
	var corner := Vector2(b.size.x - Dot.INSET - Dot.SIDE, Dot.INSET)
	_check(Dot.shown(b) == ["busy"] and ring.is_processing() and ring.get_global_rect().position.is_equal_approx(b.get_global_transform() * corner),
		"a newer build asked for: a throbber where the red dot would lie: %s, %s" % [ring.get_global_rect(), b.get_global_rect()])
	var page: Control = mm.settings_menu()
	page.sections.changes = "all"
	mm._open_changes()
	await _frames(3)
	var stood: Rect2 = page.panel.get_global_rect()
	_check(page._version.text == "[checking_for_updates]" and page._throbber.is_processing() and not page._update.visible,
		"«Что нового» opened meanwhile says that it asks")
	_check(not ring.is_processing(), "the menu's throbber rests behind it")
	Updates.latest = newer
	Updates._asker = null
	await _frames(3)
	_check(page._version.text.contains("0.6.60") and not page._throbber.visible and page._update.visible and not page._update.disabled,
		"the answer: the build's line and «Обновить»")
	_check(not Updates.unseen() and page.panel.get_global_rect() == stood, "what the newer build brings is on the page, the window as it stood: %s, %s" % [
		stood, page.panel.get_global_rect()])
	page.close()
	_check(Dot.shown(b).is_empty(), "seen there, no dot leads to it")
	Updates.latest = {}
	Updates.seen = ""
	Updates._asker = asker
	mm._open_changes()
	await _frames(3)
	page.scroll.scroll_vertical = 40
	await _frames(1)
	var rows: Array = page.list.get_children()
	var down: int = page.scroll.scroll_vertical
	Updates.latest = newer
	Updates._asker = null
	await _frames(3)
	_check(down > 0 and page.scroll.scroll_vertical == down and page.list.get_children() == rows and page._update.visible and not page._throbber.visible,
		"the answer to one who reads on further down: «Обновить», the lines as they were (%d)" % down)
	page.close()
	_check(Dot.shown(b) == ["unread"], "and the red dot once the page is closed")
	asker.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Updates.path))
	page.sections.changes = "week"
	Updates.path = kept[0]
	Updates.latest = kept[1]
	Updates.seen = kept[2]
	Protocol._build_info = kept[3]
	mm.fill_page("top")


## «Персонаж» from «Мир» `list`, both its tabs and the windows over it, and «Навыки из мира» of a new world.
func _characters_swept(list: Control) -> void:
	list.change()
	await _frames(1)
	var over := func() -> Control: return list.get_parent().get_child(-1)
	var who: Control = over.call()
	await _sweep("the characters")
	for opens: Array in [["a character to save", who.save], ["a character to load", who.load_one], ["a character to change", who.change]]:
		opens[1].call()
		await _sweep(opens[0])
		_check(not who.visible and over.call() != who, "%s: a window over «Персонаж»" % opens[0])
		over.call().back()
		await _frames(2)
		_check(who.visible and over.call() == who, "%s: left, «Персонаж» is back" % opens[0])
	who.show_tab(1)
	await _sweep("a new character")
	who.back()
	await _frames(2)
	list.show_tab(1)
	list._ask_skills()
	await _sweep("the skills for a new world")
	over.call().back()
	await _frames(2)
	_check(list.visible, "«Мир» is back")


## The demo world is the developer mode's alone (the user's ask, 2026-12-23): there it is last of «Мир» and a
## server may be made of it, saved or not; outside it neither window names it, and a player with no world of their own is
## shown «Новый» first, «Мои» telling that there is nothing to play.
func _demo_world_offered(mm: Control) -> void:
	var was := [mm.game.settings.testing_unlocked, WorldStore.root]
	WorldStore.root = ROOT + "_offered"
	WorldStore.erase_dir(WorldStore.root)
	for saved: bool in [false, true]:
		if saved:
			WorldStore.new(WorldStore.world_dir(WorldStore.DEMO_SEED, {})).write_json(WorldStore.WORLD,
				{"format": WorldStore.FORMAT, "seed": WorldStore.DEMO_SEED, "settings": {}})
		for dev: bool in [false, true]:
			var at := "developer mode %s, its save %s" % ["on" if dev else "off", "there" if saved else "none"]
			mm.game.settings.testing_unlocked = dev
			mm.open_worlds()
			await _sweep("the worlds to load, " + at)
			var list: Control = mm.setup_screen
			var seeds: Array = list.worlds.map(func(w: Dictionary) -> int: return w.seed)
			_check(seeds == ([WorldStore.TEST_SEED, WorldStore.DEMO_SEED] if dev else []),
				"the demo world is last of «Мир» in developer mode only: %s (%s)" % [seeds, at])
			_check(list.tab == (0 if dev and saved else 1), "with no world saved «Новый» comes first (%s)" % at)
			list.show_tab(0)
			await _sweep("no world to play, " + at)
			_check(_texts_of(list).has(Lang.t("[no_saved_worlds_yet]")) != dev and list._play.disabled != dev
				and list.land.is_visible_in_tree() == dev and list.stage.is_visible_in_tree() == dev,
				"with no world to load the window says so, without a figure and a map, «Играть» cannot be pressed (%s)" % at)
			mm.close_setup()
			mm.open_host()
			await _frames(1)
			seeds = mm.setup_screen.worlds.map(func(w: Dictionary) -> int: return w.seed)
			_check(seeds == ([WorldStore.TEST_SEED, WorldStore.DEMO_SEED] if dev else []),
				"a server is made of the testing worlds in developer mode only: %s (%s)" % [seeds, at])
			mm.close_setup()
	WorldStore.erase_dir(WorldStore.root)
	WorldStore.root = was[1]
	mm.game.settings.testing_unlocked = was[0]


## The words of the labels and buttons of `part`, as the player reads them.
func _texts_of(part: Node) -> Array:
	return part.find_children("*", "Label", true, false).map(func(l: Label) -> String: return Lang.t(l.text)) \
		+ part.find_children("*", "Button", true, false).map(func(b: Button) -> String: return Lang.t(b.text))


## The player has been in the biomes `ids` and no others; the worlds of folders `old` were saved before the game kept that.
func _know_biomes(ids: Array, old := []) -> void:
	WorldStore.write_json_at(KnownBiomes.path, {"been": ids, "old": old})
	KnownBiomes.forget()


## «Старт» of «Новый мир» (`setup`): its page shows the biomes the player has been in, one picked by a tap or a key is
## looked for and the map goes to it; «Случайный биом» passes over those without a place fit for a start; a biome of a
## mod switched off is no start.
func _start_biome(setup: Control) -> void:
	# The page is made anew once the maps of the worlds before are looked through.
	await _until(func() -> bool: return setup._maps.done())
	var settings = setup.game.settings
	var was: Dictionary = settings.values.duplicate()
	settings.values.world_seed = 73757
	var starts := Biomes.RECORDS.filter(func(r: Dictionary) -> bool: return r.start != "").map(func(r: Dictionary) -> String: return r.id)
	# All of them but one: the longest page, with its note.
	_know_biomes(starts.filter(func(id: String) -> bool: return id != "biomes:tundra"))
	setup._show_page("start")
	await _sweep("the biomes to start in")
	if root.size != Vector2i(1280, 720):
		setup.back()
		return
	_check(setup._starts.tiles.size() == starts.size() - 1 and _texts_of(setup._starts).any(func(t: String) -> bool:
		return t.contains(Lang.f("[of_n2]", [starts.size() - 1, starts.size()]))), "«Старт» shows the biomes the player has been in, and says how many there are")
	setup.back()
	_know_biomes([])
	settings.values.world_start = Biomes.number_of("biomes:tundra")
	setup._show_page("start")
	_check(setup._starts.tiles.size() == 1 and setup._starts.lit() == setup._starts.tiles[0][0] and settings.world_options().start == 0
		and not _texts_of(setup._starts).has(Lang.t("[start_random]")), "a newcomer starts on the meadow, there is nothing to pick from")
	setup.back()
	settings.values.world_start = 0
	_know_biomes(starts)
	setup._show_page("start")
	var page = setup._starts
	_check(page.tiles.size() == starts.size() and page.lit() == page.tiles[0][0],
		"with every biome explored all of them are there, the usual one lit: %d" % page.tiles.size())
	var beach: int = Biomes.number_of("biomes:beach")
	for tile: Array in page.tiles:
		if tile[1] == beach:
			tile[0].pressed.emit()
	_check(settings.values.world_start == beach and setup.land.near == null, "a biome tapped is the start, looked for")
	var until := Time.get_ticks_msec() + 20000
	while setup.land.near == null and Time.get_ticks_msec() < until:
		await process_frame
	var at: Vector2i = setup.land.marked_at
	_check(setup.land.near != null and not setup.land.missed and setup.land.middle == at and setup._near.get_child_count() >= 4,
		"the map goes to the beach found (%s), what is near is told" % at)
	var row := InputEventKey.new()
	row.physical_keycode = KEY_RIGHT
	row.pressed = true
	setup.key(row)
	_check(settings.values.world_start != beach and page.lit() != null and page.tiles.find_custom(func(t: Array) -> bool:
		return t[1] == beach) + 1 == page.tiles.find_custom(func(t: Array) -> bool: return t[0] == page.lit()), "a key takes the next biome")
	# «Случайный биом» tapped twice before the list is laid out.
	setup.ScrollKeep.see(setup._scroll, page.tiles[0][0])
	setup.ScrollKeep.see(setup._scroll, page.tiles[-1][0])
	await _frames(6)
	_check(setup._scroll.get_global_rect().grow(1).encloses(page.tiles[-1][0].get_global_rect()), "of two biomes picked at once the list stays at the last")
	# No biome but the usual start's has a place this near the middle.
	var kept: Dictionary = Starts.START
	Starts.START = kept.duplicate(true)
	Starts.START.seek_reach = 0
	Starts.START.near_trees = 100000
	setup._pick_start(beach)
	while not setup.land.marked and Time.get_ticks_msec() < until + 20000:
		await process_frame
	_check(setup.land.missed and setup._missed_note.visible, "with no place for a start in the biome the note says so")
	page.rolled.emit()
	while not (setup.land.marked and setup._rolled.is_empty()) and Time.get_ticks_msec() < until + 40000:
		await process_frame
	_check(settings.values.world_start == 0 and not setup._missed_note.visible, "a biome at random is one with a place for a start")
	Starts.START = kept
	setup._pick_start(beach)
	settings.values.world_mods_off = "biomes/beach"
	_check(settings.world_options().start == 0 and settings.values.world_start == beach, "a biome of a mod switched off is no start")
	# «Создать мир» stands under this page too, where the seed's field is not.
	await _frames(2)
	var made := []
	var next: Callable = setup.done.get_connections()[0].callable
	setup.done.disconnect(next)
	var heard := func(fresh: bool) -> void: made.append(fresh)
	setup.done.connect(heard)
	setup._start_button.pressed.emit()
	_check(made == [false], "a world is made from the page of its starts: %s" % [made])
	setup.done.disconnect(heard)
	setup.done.connect(next)
	setup.back()
	await _frames(2)
	_check(setup._page == "world" and setup._starts == null, "back to the world's rows")
	settings.values.merge(was, true)
	settings.save()


## A world saved before the game kept the biomes the player was in: with «Новый мир» open its map is looked through, the
## biomes on it join the page «Старт» where it was scrolled to, and the one chosen for the start before is the start again.
func _biomes_of_old_worlds(mm: Control) -> void:
	var settings = mm.game.settings
	var was: Dictionary = settings.values.duplicate()
	var name := "73757-old"
	var store := WorldStore.new(WorldStore.root + "/" + name)
	WorldStore.write_json_at(store.dir + "/" + WorldStore.WORLD, {"format": WorldStore.FORMAT, "seed": 73757,
		"settings": settings.world_options(), "mods": settings.world_mods(), "saved": "2026-12-01T10:00:00"})
	var map := Image.create_empty(Minimap.REGION_PX, Minimap.REGION_PX, false, Image.FORMAT_RGBA8)
	map.fill(Color.WHITE)
	store.write_map(Vector2i.ZERO, map.get_data())
	_know_biomes([], [name])
	var forest: int = Biomes.number_of("biomes:forest")
	settings.values.world_start = forest
	mm.open_worlds(1)
	var setup: Control = mm.setup_screen.page
	_check(setup._start_drawn == 0 and setup._start_name.text == setup.StartPage.find(settings.world_mods(), 0)[0].title,
		"before its map is looked through the start is the usual one")
	setup._show_page("start")
	_check(setup._starts.tiles.size() == 1 and _texts_of(setup._starts).has(Lang.t("[start_maps_are_read]")), "the page says that the maps are looked through")
	var until := Time.get_ticks_msec() + 20000
	while not setup._maps.done() and Time.get_ticks_msec() < until:
		await process_frame
	_check(setup._starts.tiles.size() > 3 and setup._starts.chosen == forest and setup._start_drawn == forest and KnownBiomes.start(settings) == forest,
		"the biomes on its map are on the page, the forest chosen before is the start again: %d" % setup._starts.tiles.size())
	_check(not _texts_of(setup._starts).has(Lang.t("[start_maps_are_read]")) and KnownBiomes.old().is_empty(), "the look is over")
	mm.close_setup()
	store.erase()
	settings.values.merge(was, true)
	settings.save()


## «Присоединиться» at the size of the interface now and at the two larger ones, over servers joined lately: one that
## told how players fight there, one that tells nothing.
func _joining(main: Node) -> void:
	var list = main.link.ServerList
	var path_was: String = list.path
	list.path = "user://test_servers.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(list.path))
	list.set_player_name("Аня")
	# Nobody listens at these ports: the rows show what the list keeps, then that nobody answers.
	list.remember("ws://127.0.0.1:9", "Старый сервер с именем в сорок букв, не короче")
	list.remember("ws://127.0.0.1:10", "Дача")
	list.set_facts("ws://127.0.0.1:10", "land", 120)
	var size_was: Variant = main.settings.values.ui_size
	for size: Variant in [size_was, 3, 4]:
		main.settings.set_value("ui_size", size)
		await _frames(2)
		main.menu.open_join("")
		var join = main.menu.setup_screen
		join._about.tell(ServerFacts.read(ServerFacts.of("Дача", 12, 100, true, "land", 90)))
		await _sweep("joining a server, size %s" % size)
		_check(join._asked_rows.size() == 2 and join._recent_rows.get_child_count() == 2, "a row for each server joined lately")
		# Who goes in, and what they had on the server of the address when they left last.
		var says := func(url: String) -> String:
			join._url.text = url
			join._tell_about()
			return join._who_strip.get_meta("words").get_child(1).text
		var me: String = main.link.own_keys()[0].trim_prefix("h:")
		_check(join._who_strip.get_meta("words").get_child(0).text == "Аня" and says.call("") == Lang.t("[your_character]"), "with no address only who goes: %s" % says.call(""))
		_check(says.call("ws://127.0.0.1:9") == Lang.t("[your_character]"), "a server joined by a game of before: nothing is known of them there")
		list.set_met("ws://127.0.0.1:10", "somebody else")
		_check(says.call("ws://127.0.0.1:10") == Lang.f("[s_there]", ["Дача", Lang.t("[first_time_here]")]), "another character was there: %s" % says.call("ws://127.0.0.1:10"))
		list.set_life("ws://127.0.0.1:10", "Дача", me, 12, 18)
		_check(says.call("ws://127.0.0.1:10") == Lang.f("[s_there]", ["Дача", Lang.f("[day_d_skills_d]", [12, 18])]), "they have been there: %s" % says.call("ws://127.0.0.1:10"))
		await _sweep("joining a server they know, size %s" % size)
		join.change()
		await _frames(2)
		_check(not join.visible and join.get_parent().get_child(-1) is CharactersWindow, "«Сменить» opens the characters over it")
		join.get_parent().get_child(-1).back()
		await _frames(2)
		_check(join.visible and says.call("ws://127.0.0.1:10").contains("Дача"), "left, the window is back, the strip as it was")
		list.forget("ws://127.0.0.1:10")
		list.remember("ws://127.0.0.1:10", "Дача")
		main.menu.close_setup()
	main.settings.set_value("ui_size", size_was)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(list.path))
	list.path = path_was
	await _frames(2)


## A window whose parts ask for more room each time it is fitted.
class Restless extends "res://src/client/ui/kit/window.gd":
	var stood := 0

	func _ready() -> void:
		build()
		box.custom_minimum_size = Vector2(100, 100)
		show_fitted()

	func stand() -> void:
		super()
		stood += 1
		if stood < 5000:
			box.custom_minimum_size.y += 1.0


## Such a window, over the main menu, is left as it stands, and the game goes on.
func _restless_window(main: Node) -> void:
	var w := Restless.new()
	main.menu._screen.add_child(w)
	await _frames(3)
	_check(w.stood > w.REFITS and w.stood < 5 * w.REFITS, "a window that never holds still is fitted %d times and let be" % w.stood)
	w.queue_free()
	await _frames(1)


## The card that reminds of the code (CodeReminder): once, after an hour in the worlds of others, not to one who knows of it.
func _code_reminder() -> void:
	var was := [PlayerKey.path, ServerList.path, main.link.join_url, main.link.welcome]
	PlayerKey.path = "user://test_reminder.key"
	ServerList.path = "user://test_reminder_servers.cfg"
	PlayerCode.forget()
	for file: String in [PlayerKey.path, PlayerCode.path(), ServerList.path]:
		DirAccess.remove_absolute(file)
	var hud = main.hud
	var made := func() -> CodeReminder:
		var r := CodeReminder.new(hud)
		r.autostart = false
		hud.add_child(r)
		return r
	# Looks once, on a server of another or in a world of this device.
	var look := func(r: CodeReminder, on_server: bool) -> void:
		main.link.join_url = "ws://10.0.0.1:7777" if on_server else ""
		main.link.welcome = {"ok": true} if on_server else {}
		r._look()
		main.link.join_url = was[2]
		main.link.welcome = was[3]
	var r: CodeReminder = made.call()
	look.call(r, false)
	_check(r._since == 0.0, "a world of this device does not count")
	for i in int(CodeReminder.KEEP / CodeReminder.EVERY) + 1:
		look.call(r, true)
	_check(r._since == CodeReminder.EVERY and ServerList.time_on_servers() == CodeReminder.KEEP, "one of another does, and is written now and then")
	r.queue_free()
	await _frames(1)
	_check(ServerList.time_on_servers() == CodeReminder.KEEP + CodeReminder.EVERY and not hud.asks._asks.has("code"), "the rest as the game is left")
	ServerList.time_on_servers(CodeReminder.HOUR - ServerList.time_on_servers() - CodeReminder.EVERY)
	r = made.call()
	hud.toggle_menu()
	look.call(r, true)
	_check(not hud.asks._asks.has("code"), "the card waits under the pause")
	hud.toggle_menu()
	await _frames(2)
	look.call(r, true)
	await _frames(2)
	_check(hud.asks._asks.has("code") and not is_instance_valid(r), "an hour played, it comes")
	if hud.asks._asks.has("code"):
		var card = hud.asks._asks["code"].card
		_check(card.head().text == Lang.t("[save_your_code]") or card.head().text == "[save_your_code]", "it tells to save the code: %s" % card.head().text)
		card.answered.emit(true)
	await _frames(3)
	var windows: Array = hud.get_children().filter(func(c: Node) -> bool: return c is SaveCharacter)
	_check(windows.size() == 1 and windows[0].is_visible_in_tree() and main.get_tree().paused and not hud.pause_open(),
		"its button opens the code over the paused game")
	if windows.size() == 1:
		windows[0].back()
	await _frames(3)
	_check(not main.get_tree().paused and not hud.pause_open() and not hud.get_children().any(func(c: Node) -> bool: return c is SaveCharacter),
		"closed, the game goes on")
	r = made.call()
	await _frames(1)
	_check(not is_instance_valid(r), "it comes once")
	DirAccess.remove_absolute(ServerList.path)
	ServerList.time_on_servers(CodeReminder.HOUR)
	PlayerCode.mine()
	var window := SaveCharacter.new(OwnCharacters.all(main.link.own_keys())[0])
	hud.add_child(window)
	window.queue_free()
	r = made.call()
	await _frames(1)
	_check(not is_instance_valid(r), "nor to one who opened the window of the code")
	DirAccess.remove_absolute(ServerList.path)
	ServerList.time_on_servers(CodeReminder.HOUR)
	PlayerCode.take(CharacterCode.make(), "")
	r = made.call()
	await _frames(1)
	_check(not is_instance_valid(r), "nor to one who came by a code")
	for file: String in [PlayerKey.path, PlayerCode.path(), ServerList.path]:
		DirAccess.remove_absolute(file)
	PlayerKey.path = was[0]
	ServerList.path = was[1]
	PlayerCode.forget()


## «Import from a file» with a world that is here too, saved later in the file (FileWorlds): it is asked about before
## anything is cleared, and the cross leaves all as it was, the game saving on.
func _saves_asked(main: Node) -> void:
	SavesFile.everywhere = true
	var top := "user://test_saves_asked"
	var name := "-77-11111"
	var here := "user://saves/%s" % name
	for at: Array in [[here, "2026-12-09T10:00:00"], [top.path_join("saves/" + name), "2026-12-10T10:00:00"]]:
		DirAccess.make_dir_recursive_absolute(at[0])
		WorldStore.write_json_at(at[0] + "/" + WorldStore.WORLD, {"format": WorldStore.FORMAT, "seed": -77, "saved": at[1], "sky": {"day": 5}})
	var packing := SavesFile.new()
	_check(packing.pack(SavesFile.COPY, top, ""), "a file of saves to take")
	while not packing.step(1000):
		pass
	main.menu.open_settings("settings")
	var menu = main.menu.settings_menu()
	menu.show_section("other")
	await _frames(2)
	var was: bool = main.save.active
	LoadFile.picked("", main, menu, func(_w: Dictionary) -> void: pass, true)
	await _sweep("the worlds of a file that are here already")
	var asks: Array = menu.get_parent().get_children().filter(func(c: Node) -> bool: return c is FileWorlds)
	_check(asks.size() == 1 and not menu.visible and not main.save.active, "it is asked, the game not saved meanwhile")
	if asks.size() == 1:
		asks[0].close()
	await _frames(2)
	_check(menu.visible and main.save.active == was and not main.settings.frozen and not LoadFile.busy
		and not FileAccess.file_exists(SavesFile.COPY), "the cross goes back, the file let go")
	_check(WorldStore.read_world(here).meta.get("saved") == "2026-12-09T10:00:00", "the world here is as it was")
	# Taken, with the scene held where it is: a copy of the one here stays with its place.
	packing = SavesFile.new()
	packing.pack(SavesFile.COPY, top, "")
	while not packing.step(1000):
		pass
	main.restarting = true
	LoadFile.picked("", main, menu, func(_w: Dictionary) -> void: pass, true)
	await _frames(2)
	menu.get_parent().get_children().filter(func(c: Node) -> bool: return c is FileWorlds)[0].chosen.emit(FileWorlds.TAKE)
	var till := Time.get_ticks_msec() + 20000
	while LoadFile.busy and Time.get_ticks_msec() < till:
		await process_frame
	var copies := WorldBackups.listed(here)
	_check(WorldStore.read_world(here).meta.get("saved") == "2026-12-10T10:00:00" and copies.size() == 1 and copies[0].why == WorldBackups.FILE
		and not LoadFile.busy, "the file's world is here, the one before it kept as a copy: %s" % [copies])
	main.restarting = false
	main.settings.frozen = false
	main.save.active = was
	menu.close()
	WorldStore.erase_dir(here)
	WorldStore.erase_dir(top)
	SavesFile.everywhere = false
	await _frames(2)


## The character's code in «Сохранить персонажа» and «Загрузить персонажа» (decisions 245, 454) at the same three sizes: it is
## hidden as the window opens and once the game is left, shown when asked, changed by a second tap; the line over the field tells
## what is wrong with a code typed, a right one makes the player that character and the one of till now waits aside.
func _character_code(main: Node) -> void:
	var list = main.link.ServerList
	var was := [PlayerKey.path, list.path, main.settings.values.ui_size]
	PlayerKey.path = "user://test_code.key"
	list.path = "user://test_code.cfg"
	var opened := func(w: Control) -> Control:
		main.menu._screen.add_child(w)
		return w
	for size: Variant in [was[2], 3, 4]:
		_forget_player()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(list.path))
		main.settings.set_value("ui_size", size)
		await _frames(2)
		list.set_player_name("Аня")
		list.remember("ws://127.0.0.1:9", "Старый сервер с именем в сорок букв, не короче")
		var w: Control = opened.call(SaveCharacter.new(OwnCharacters.all(main.link.own_keys())[0]))
		await _sweep("the character's code, size %s" % size)
		var code := PlayerCode.known()
		var seen := func() -> String: return "".join(PackedStringArray(w._groups.map(func(l: Label) -> String: return l.text)))
		var dots := "•".repeat(CharacterCode.LENGTH)
		_check(code != "" and seen.call() == dots, "the code is there, hidden as the window opens")
		w._show.pressed.emit()
		var shown: String = seen.call()
		await _sweep("the character's code shown, size %s" % size)
		w.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		_check(shown == code and seen.call() == dots, "shown when asked, hidden again as the game is left for another")
		w._change_code()
		_check(PlayerCode.known() == code and w._about.text == "[change_code_about]", "«Сменить код» asks for a second tap")
		w._change_code()
		await _sweep("a new code, size %s" % size)
		var given_up := code
		code = PlayerCode.known()
		_check(code != given_up and PlayerCode.given_up(given_up) and seen.call() == code, "and gives a new one, shown at once")
		w.queue_free()
		w = opened.call(LoadCharacter.new(main))
		await _sweep("a character to load, size %s" % size)
		var other := CharacterCode.make()
		var wrong := CharacterCode.SYMBOLS[(CharacterCode.SYMBOLS.find(other[0]) + 1) % CharacterCode.SYMBOLS.length()] + other.substr(1)
		for typed: Array in [["", "[load_by_code_about]"], [other.left(6) + "-", Lang.f("[symbols_left]", [10])],
				["Ы" + other.substr(1), Lang.f("[no_such_symbol]", ["Ы"])], [wrong, "[code_is_wrong]"], [CharacterCode.shown(code).to_lower(), "[code_is_yours]"],
				[given_up, "[you_changed_this_code]"]]:
			w._field.text = typed[0]
			w._field.text_changed.emit(typed[0])
			_check(w._go.disabled and w._state.text == typed[1], "a code typed: %s" % Lang.t(w._state.text))
		w.by_its_code()
		_check(PlayerCode.known() == code and PlayerCode.aside().is_empty(), "Enter in the field does nothing with such a one")
		w._field.text = CharacterCode.shown(other).to_lower()
		w._field.text_changed.emit(w._field.text)
		_check(not w._go.disabled, "a right one may be played by")
		var came := [0]
		w.closed.connect(func(_again: bool) -> void: came[0] += 1)
		w._go.pressed.emit()
		_check(came[0] == 1 and PlayerCode.known() == other and PlayerCode.aside().size() == 1 and PlayerCode.aside()[0].name == "Аня",
			"the player is that character, theirs waits aside: %s" % [PlayerCode.aside()])
		w.queue_free()
		await _frames(1)
	_forget_player()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(list.path))
	PlayerKey.path = was[0]
	PlayerCode.forget()
	list.path = was[1]
	main.settings.set_value("ui_size", was[2])
	await _frames(2)


## Opens the card of a server (ServerCard) with the longest message a host may leave (Motd), in words so long that each
## takes a line, and every rule: all of it stands whole on the screen.
func _server_card(main: Node, at: String) -> void:
	var hud = main.hud
	main.link.motd = Motd.clean(("Ж".repeat(21) + " ").repeat(14))
	_check(main.link.motd.length() == Motd.MOST, "the longest message: %d letters" % main.link.motd.length())
	# The longest words of what a death takes too.
	main.rules.death_loss = "all"
	hud.open_server_card()
	await _card_open(hud)
	main.link.motd = ""
	main.rules.death_loss = "bag"
	var card: Control = hud.cards.card
	_check(card is ServerCard and card.rules, "a server's card opens whole %s" % at)
	if not card is ServerCard:
		return
	await _frames(2)
	_inside("a server's card %s" % at, [card.whole])
	_check(card.whole.size.is_equal_approx(card.whole.get_combined_minimum_size()), "it is as large as its words %s: %s, %s" % [at, card.whole.size,
		card.whole.get_combined_minimum_size()])
	var ok: Control = card.whole.get_child(1)
	_check(ok.get_global_rect().size.y >= card.LEAST_SHARE * hud.touch_px(ok.size.y), "and not too small to read or press %s: %s" % [at, card.whole.scale])
	_check(card._parts.vertical or card.size.x > card.size.y, "the message beside the rules only on a wide screen %s" % at)


## The bag on a phone's side stands under the character's state on every tab, as tall on each, and not lower than it
## did (a player ate from the bag and saw none of it, 2026-12-29); in one part, on a phone of 16:9, it stands beside it.
func _bag_under_state(main: Node) -> void:
	var hud = main.hud
	for px: Vector2i in [Vector2i(2608, 1200), Vector2i(1200, 2608), Vector2i(2560, 1440), Vector2i(1920, 1080)]:
		root.size = px
		await _frames(3)
		hud.toggle_bag()
		var talls := {}
		for tab: String in ["person", "bag", "craft"]:
			hud.bag.show_tab(tab)
			hud.update_state(true)
			await _frames(3)
			var window: Rect2 = hud.bag.panel.get_global_rect()
			talls[window] = tab
			_check(not hud.vitals.get_global_rect().intersects(window), "the state clear of the bag's tab %s at %s: %s, %s" % [
				tab, px, hud.vitals.get_global_rect(), window])
			_inside("the bag's tab %s at %s" % [tab, px], [hud.bag.panel])
		_check(talls.size() == 1, "the window stays where it is on every tab at %s: %s" % [px, talls])
		hud.toggle_bag()


## The two larger sizes of the interface on a phone, held upright and lying down: the bag on every tab, what
## stands along the screen's edges, the settings, a window of the kit, the chat and its phrases all keep
## inside the screen (the bag lost two columns of cells and its buttons past the right edge, 2026-12-22).
func _large_interface(main: Node) -> void:
	var hud = main.hud
	var was: Vector2i = root.size
	var turns: bool = main.view.turning
	main.view.turning = true
	await _bag_under_state(main)
	for size: int in [3, 4]:
		main.settings.set_value("ui_size", size)
		for px: Vector2i in [Vector2i(1200, 2608), Vector2i(2608, 1200)]:
			root.size = px
			await _frames(3)
			var at := "size %d at %s" % [size, px]
			_check(hud.is_visible_in_tree() and minf(hud.size.x, hud.size.y) < 320.0, "a large interface: %s UI px, %s" % [hud.size, at])
			hud.toggle_bag()
			for tab: String in ["person", "bag", "craft", "home", "team", "land"]:
				hud.bag.show_tab(tab)
				hud.update_state(true)
				await _frames(3)
				_inside("the bag's tab %s, %s" % [tab, at], [hud.bag.panel, hud.top_row, hud.vitals, hud.minimap,
					hud.hotbar, hud.clock_panel, hud._bag_meter])
				if px.x > px.y:
					_check(not hud.vitals.get_global_rect().intersects(hud.bag.panel.get_global_rect()),
						"the state clear of the bag's tab %s, %s: %s, %s" % [tab, at, hud.vitals.get_global_rect(), hud.bag.panel.get_global_rect()])
				_check(hud.quick.shown.size() == 3 and hud.quick._parts.values().all(func(c: Control) -> bool:
						return c.is_visible_in_tree() and hud.vitals.get_global_rect().grow(1.0).encloses(c.get_global_rect())),
					"every need on the state to be tapped, %s: %s in %s" % [at, hud.quick.shown, hud.vitals.get_global_rect()])
				_check(not hud.vitals.get_global_rect().intersects(hud.top_row.get_global_rect()),
					"the state clear of the buttons, %s: %s, %s" % [at, hud.vitals.get_global_rect(), hud.top_row.get_global_rect()])
			hud.toggle_bag()
			# The newcomer's line, with all it may say.
			hud.next_step.set_process(false)
			hud.next_step.visible = true
			hud.next_step._lay(4, Lang.t("[core.first_day.axe]"), UiStyle.INK, UiStyle.icon("tick"), Lang.f("[first_day_find]",
				[Lang.t(Items.title("resources:flint")), 0, 1, Lang.t("[core.first_day.find_flint]")]), UiStyle.INK)
			await _frames(2)
			_line_clear(hud, at)
			hud.next_step.set_process(true)
			hud.toast("[wheres_the_campfire]")
			hud.chat.open(false)
			hud.chat.toggle_phrases()
			await _frames(3)
			_inside("the chat, %s" % at, [hud.chat, hud.chat._row, hud.chat._phrases, hud.toasts])
			hud.chat.close()
			hud.toggle_menu()
			hud.open_settings("settings")
			await _frames(3)
			_inside("the settings, %s" % at, [hud.settings_menu().panel])
			hud.settings_menu().close()
			var book: Control = hud.open_book()
			await _frames(3)
			_inside("the book, %s" % at, [book.panel])
			book.close()
			await _frames(1)
			if hud.pause_open():
				hud.toggle_menu()
	main.settings.set_value("ui_size", 2)
	main.view.turning = turns
	root.size = was
	await _frames(3)


## The tab «Земля» (LandPage, decision 245) on land of one's own: how long it is guarded without its owners, and that a bed
## makes it a home; a bed set down there does so and is told of. In two columns on a wide screen and in one on a phone
## upright, nothing in it wider than the window at any size of the interface. What is new there is lit the first time.
func _home_land(main: Node) -> void:
	var hud = main.hud
	var page = hud.bag.land_page
	var land = main.session.territory
	var was: Vector2i = root.size
	var says := func(what: String) -> bool:
		return page.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == what)
	_check(main.session.rules.territory_claims == 0 and main.land.here().is_empty(), "in a world of one's own nobody counts the posts")
	_news({"land/state": "new"})
	var feet := Vector3i((main.player.position / main.CELL).floor())
	var me: int = main.host.player.id
	var post: Dictionary = main.session.placed.put("tools:boundary_post", feet + Vector3i(2, 0, 0), {"by": me})
	var claim: int = land.add_claim(me, post)
	var squares := []
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			squares.append(land.square_of(feet) + Vector2i(dx, dz))
	land._assign(squares, claim)
	await _until(func() -> bool: return main.land.here().get("id", 0) == claim and main.land.guards.has(claim))
	_check(Dot.shown(hud._bag_button) == ["new"], "on one's own land a dot leads to what is new about it: %s" % [Dot.shown(hud._bag_button)])
	hud.toggle_bag()
	await _frames(3)
	_check(Dot.shown(hud.bag._land_tab) == ["new"], "and to its tab: %s" % [Dot.shown(hud.bag._land_tab)])
	hud.bag.show_tab("land")
	await _frames(3)
	_check(says.call("[your_land]") and says.call("3 реальных дня") and not says.call("[posts]") and main.land.home == 0,
		"the tab says how long the land is guarded, and counts no posts where there is no limit")
	_check(page._box.find_children("*", "HBoxContainer", true, false).any(func(c: Control) -> bool: return c.get_meta("news", "") == "new")
		and NewsMarks.kind("land/state") == "" and Dot.shown(hud.bag._land_tab).is_empty(), "its new part is lit, and seen with that")
	_news({})
	# The bed: the next second the land is the player's home, and they are told.
	land.played[me] = 5.0
	main.land.expect_post("tools:grass_mat")
	var told := []
	var hear := func(at: Dictionary) -> void: told.append(at.get("id", 0))
	main.land.settled.connect(hear)
	var bed: Dictionary = main.session.placed.put("tools:grass_mat", feet + Vector3i(0, 0, 2), {"by": me})
	await _until(func() -> bool: return main.land.home == claim)
	await _frames(2)
	_check(told == [claim] and says.call("[your_home]") and says.call("8 реальных дней"), "a bed makes it their home, guarded longer: %s" % [told])
	main.land.settled.disconnect(hear)
	hud.toggle_bag()
	for shape: Array in [[Vector2i(1280, 720), 2, true], [Vector2i(360, 800), 2, false], [Vector2i(800, 360), 2, true],
			[Vector2i(1200, 2608), 4, false], [Vector2i(2608, 1200), 4, true]]:
		root.size = shape[0]
		main.settings.set_value("ui_size", shape[1])
		await _frames(3)
		hud.toggle_bag()
		hud.bag.show_tab("land")
		await _frames(3)
		var at := "the tab «Земля» at %s, size %d" % [shape[0], shape[1]]
		await _sweep(at)
		_check(page.visible and page._side == shape[2], "%s stands in %s" % [at, "two columns" if shape[2] else "one column"])
		_inside(at, [hud.bag.panel])
		var room: Rect2 = page.get_global_rect().grow(1.0)
		var wide: Array = page._box.find_children("*", "Control", true, false).filter(func(c: Control) -> bool:
			return c.is_visible_in_tree() and (c.get_global_rect().position.x < room.position.x or c.get_global_rect().end.x > room.end.x))
		_check(wide.is_empty(), "%s keeps to the window's width: %s" % [at, wide.map(func(c: Control) -> String: return "%s %s" % [c, c.get_global_rect()])])
		hud.toggle_bag()
	main.settings.set_value("ui_size", 2)
	root.size = was
	main.session.placed._remove(bed)
	main.session.placed._remove(post)
	land.played.erase(me)
	await _until(func() -> bool: return main.land.here().is_empty())
	_check(land.claims.is_empty() and main.land.home == 0, "the post taken away, the land is nobody's")


## The build mode's bar on a phone, upright and lying down, at each size of the interface: whatever buttons it shows (the
## shapes, the copy tool's, a ready blueprint's own) it stands whole on the screen and on the clock, upright in the middle.
## It was laid out only on entering the mode, so with a ready blueprint of many parts it went off past the right edge and
## left the clock behind (2026-12-22).
func _mode_bar(main: Node) -> void:
	var hud = main.hud
	var bar: Control = hud.build_bar
	var was: Vector2i = root.size
	var turns: bool = main.view.turning
	var touch: bool = main.controls.touch
	main.view.turning = true
	main.controls.set_touch(true)
	main.build.enter("materials:planks")
	# A blueprint for each set of buttons one may ask for.
	var kinds := {}
	for r: Dictionary in Blueprints.ALL:
		kinds[[Blueprints.period(r) > 0, r.get("swap", {}).size(), r.get("extras", []).is_empty()]] = r
	for size: int in [2, 3, 4]:
		main.settings.set_value("ui_size", size)
		for px: Vector2i in [Vector2i(1200, 2608), Vector2i(2608, 1200)]:
			root.size = px
			for r: Dictionary in [{}] + kinds.values() + [{}]:
				main.build.set_copying(not r.is_empty())
				if not r.is_empty():
					main.build.set_copy_tab(r.kind)
					main.build.choose_ready(r.id)
				await _frames(3)
				var at := "%s, size %d at %s" % [r.get("id", "the blocks"), size, px]
				_inside("the build bar, " + at, [bar, hud.clock_panel])
				var foot: float = bar.position.y + bar.size.y * bar.scale.y
				_check(absf(hud.clock_panel.position.y - foot + 2.0) < 1.0, "the clock under the build bar, %s: %s, the bar ends at %s" % [at, hud.clock_panel.position.y, foot])
				var middle: float = bar.position.x + bar.size.x * bar.scale.x * 0.5
				_check(px.x > px.y or absf(middle - hud.size.x * 0.5) <= 1.0, "the build bar in the middle, %s: %s of %s" % [at, middle, hud.size.x])
				_check(size > 2 or not bar._row2.visible, "all the bar's buttons in one row, %s" % at)
	main.settings.set_value("ui_size", 2)
	main.build.set_copying(false)
	main.build.leave()
	main.controls.set_touch(touch)
	main.view.turning = turns
	root.size = was
	await _frames(3)


## The column in the top left corner begins as far from the screen's edges as the buttons in the right one (the owner's
## ask, 2026-12-22). While the state is not shown, whatever comes there stands on the buttons' level: a notice, the
## server's one, a newcomer's step, an ask on the left; the empty place of the state held them 6 pixels lower, the server's
## notices 12. The state comes out over them all, an ask that already stood there too, and a duel hides it.
func _left_corner(main: Node) -> void:
	var hud = main.hud
	var was: Vector2i = root.size
	var turns: bool = main.view.turning
	var place: int = main.settings.values.asks_place
	main.view.turning = true
	root.size = Vector2i(1200, 2608)
	await _frames(3)
	# What the corner shows is put there by hand.
	hud._state_left = INF
	hud.next_step.set_process(false)
	var show := func(state: bool, step: bool) -> void:
		hud.vitals.visible = state
		hud.next_step.visible = step
	var level := func(what: String, c: Control) -> void:
		var r := c.get_global_rect()
		var buttons: Rect2 = hud.top_row.get_global_rect()
		var right: float = (hud.get_global_transform() * hud.size).x - buttons.end.x
		_check(c.is_visible_in_tree() and absf(r.position.y - buttons.position.y) < 0.5 and absf(r.position.x - hud.global_position.x - right) < 0.5,
			"%s as far from the corner as the buttons on the right: %s, %s" % [what, r, buttons])
	var under := func(what: String, c: Control) -> void:
		_check(hud.vitals.is_visible_in_tree() and c.get_global_rect().position.y > hud.vitals.get_global_rect().end.y,
			"%s under the state: %s, %s" % [what, c.get_global_rect(), hud.vitals.get_global_rect()])
	show.call(false, false)
	hud.toasts.clear()
	hud._server_notes.clear()
	hud.toast("[wheres_the_campfire]")
	hud.server_note("[wheres_the_campfire]")
	await _notices_come(hud)
	var note: Control = hud._server_notes.get_child(0).get_child(0)
	level.call("a notice", hud.toasts.get_child(0).get_child(0))
	_check(note.get_global_rect().position.y > hud.toasts.get_global_rect().end.y, "the server's notice under it")
	hud.toasts.clear()
	await _frames(3)
	level.call("the server's notice alone", note)
	show.call(true, false)
	await _frames(3)
	level.call("the state", hud.vitals)
	under.call("the server's notice", note)
	hud._server_notes.clear()
	show.call(false, true)
	await _frames(3)
	level.call("the newcomer's step", hud.next_step._panel)
	show.call(false, false)
	main.settings.values.asks_place = 1
	main.team.take_invites([[4, "Боря"]], [])
	await _until(func() -> bool: return hud.asks.list.get_child_count() == 1 and hud.asks.list.get_child(0).get_meta("open") == 1.0)
	var card: Control = hud.asks.list.get_child(0).get_child(0)
	level.call("an ask on the left", card)
	show.call(true, false)
	await _frames(3)
	under.call("the ask that stood there", card)
	hud.set_dueling(true)
	_check(not hud.vitals.is_visible_in_tree(), "a duel hides the state")
	hud.set_dueling(false)
	_check(hud.vitals.is_visible_in_tree(), "after it the state is back")
	main.team.take_invites([], [])
	main.settings.values.asks_place = place
	hud.next_step.set_process(true)
	hud._state_left = 0.0
	main.view.turning = turns
	root.size = was
	await _frames(3)


## «Статистика игры» (StatsWindow): a tap on the statistics opens it over the game, which goes on, and it shows the game's
## own numbers; Escape, its button, all that closes the game's windows and the statistics hidden shut it.
func _game_stats(main: Node) -> void:
	var hud = main.hud
	var perf = main.perf
	_check(not perf.visible and hud.stats_window == null, "the statistics are hidden till they are asked for")
	hud.toggle_stats()
	await _wait_ms(1300)
	_check(hud.covers(perf.get_global_rect().get_center()), "a tap on the statistics is none on the world under them")
	await _tap(perf)
	var w = hud.stats_window
	_check(w != null and w.is_visible_in_tree() and hud.window_open() and not paused, "a tap on the statistics opens the page, the game goes on")
	if w == null:
		return
	await _wait_ms(1200)
	var t: Dictionary = w.told()
	var parts: float = t.work.values().reduce(func(sum: float, ms: float) -> float: return sum + ms, t.engine + t.drawing + t.wait)
	_check(t.fps > 0.0 and absf(parts - t.ms) < 0.1 * t.ms + 0.5, "the parts of an ordinary frame make it up: %.2f of %.2f ms" % [parts, t.ms])
	_check(t.graph.size() >= 2 and t.rules.has("wildlife") and t.work.has("server players") and t.work.has("hud"), "the seconds and the world's rules are told: %s" % [t])
	_check(t.chunks == main.world.chunks.size() and t.animals == main.wildlife.animals.size() and t.things == main.placed.things.size() and t.chunks > 0,
		"and what the game holds: %s" % [t])
	_check(w._page._state.text != "[load_measuring]" and w._page._values.chunks[1].text == str(main.world.chunks.size()), "the page shows them: %s" % w._page._state.text)
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	await _frames(2)
	_check(hud.stats_window == null and not hud.pause_open() and perf.visible, "Escape closes the page alone")
	# The pause (the app put away while the page is looked at) stands over it, as over every window of the game, and goes first.
	await _tap(perf)
	hud.toggle_menu()
	await _frames(2)
	_check(hud.pause_open() and hud.stats_window != null and hud.stats_window.get_index() < hud._shade.get_index(), "the pause stands over the page")
	root.push_input(esc)
	await _frames(2)
	_check(not hud.pause_open() and hud.stats_window != null, "Escape closes the pause, not the page under it")
	hud.stats_window.back()
	await _frames(2)
	for how: Array in [["its button", func() -> void: await _tap(_button_in(hud.stats_window, "[close]"))],
			["what closes every window", hud.close_windows], ["hiding the statistics", hud.toggle_stats]]:
		await _tap(perf)
		_check(hud.stats_window != null, "the page opens again, to be closed by %s" % how[0])
		await how[1].call()
		await _frames(2)
		_check(hud.stats_window == null, "%s closes it" % how[0])
	_check(not perf.visible, "the statistics are hidden again")
	await _on_screens(main, _stats_here.bind(main))


## The page whole on the screen and of one size whatever it tells, in two columns where there is room, no name cut.
func _stats_here(at: String, main: Node) -> void:
	var hud = main.hud
	hud.open_stats()
	var w = hud.stats_window
	w.set_process(false)
	var t: Dictionary = w.told()
	t.merge({"fps": 42.0, "ms": 23.8, "most": 1234.0, "average": 48.0, "triangles": 1264000, "video": 1023 << 20,
		"memory": 1500 << 20, "save": {"count": 1234, "failed": 12, "ago": 3500.0, "ms": 1350}}, true)
	var sizes := {}
	for language: String in ["en", "ru"]:
		Lang.use(language)
		for n: int in [0, 1, 7]:
			t.freezes = range(n).map(func(i: int) -> Dictionary: return {"at": 1000 * i, "ms": 1234.0, "more": 99, "parts": ["animals", "hud", "drawing"]})
			w._page.show_load(t)
			await _sweep("the statistics' page")
			sizes[w.panel.size] = true
		var cut: Array = w._page.find_children("*", "Label", true, false).filter(func(l: Label) -> bool:
			return l.autowrap_mode == TextServer.AUTOWRAP_OFF and l.is_visible_in_tree() and not w._page._freezes.is_ancestor_of(l) and UiStyle.text_width(l.text) > l.size.x + 1.0)
		_check(cut.is_empty(), "no words of it cut in %s, %s: %s" % [language, at, cut.map(func(l: Label) -> String: return Lang.t(l.text))])
	_check(sizes.size() == 1, "it keeps its size whatever it tells: %s, %s" % [at, sizes.keys()])
	_check(w._page._halves.vertical == at.contains("(1200, 2608)") or at.begins_with("4"), "in two columns on a wide screen: %s" % at)
	w.back()
	await _frames(1)


## The notices keep off the windows: on a phone on its side the bag leaves them no room under the state, and they stand in the
## corner of the stick, on the right with the controls mirrored; beside a narrow window they wrap short of it, and with
## none open they are back under the state (they lay on the bag's tabs and first cells, 2026-12-22).
func _notices_aside(main: Node) -> void:
	var hud = main.hud
	var was: Vector2i = root.size
	var turns: bool = main.view.turning
	var touch: bool = main.controls.touch
	var left: bool = hud.left_handed
	var say := func() -> void:
		hud.toasts.clear()
		for i in 3:
			hud.toast("[wheres_the_campfire]")
	var stands := func() -> Rect2: return Rect2(hud.toasts.global_position, hud.toasts.get_combined_minimum_size() * hud.toasts.get_global_transform().get_scale())
	main.view.turning = true
	main.controls.set_touch(true)
	root.size = Vector2i(2608, 1200)
	for mirrored: bool in [false, true]:
		hud.set_left_handed(mirrored)
		await _frames(3)
		hud.toggle_bag()
		for tab: String in ["bag", "craft", "person"]:
			hud.bag.show_tab(tab)
			await _frames(2)
			say.call()
			await _notices_come(hud)
			var at: Rect2 = stands.call()
			var side := "for the left hand" if mirrored else "for the right hand"
			_check(hud.toasts_low and at.get_center().x > root.size.x * 0.5 == mirrored and at.end.y <= root.size.y,
				"the notices over the stick with the tab %s open, %s: %s" % [tab, side, at])
			_check(not at.intersects(hud.bag._tabs_row.get_global_rect()) and not at.intersects(hud.hotbar.get_global_rect()),
				"off its tabs and the hotbar, %s, %s" % [tab, side])
		hud.toggle_bag()
		await _frames(2)
		# (Where they begin: the newcomer's line, NextStep, stands between the state and them while it has something to say.)
		var back: Vector2 = stands.call().position
		_check(not hud.toasts_low and back.y < root.size.y * 0.5 and back.x < root.size.x * 0.1, "the bag shut, they are back under the state: %s" % back)
	hud.set_left_handed(left)
	# A window of one part leaves them a column on its left.
	var window := KitWindow.new()
	hud.add_child(window)
	window.build("[map_n2]", 6, Kit.WIDTH).add_child(Kit.column(0))
	window.box.get_child(-1).custom_minimum_size.y = 240.0
	window.show_fitted()
	await _frames(3)
	say.call()
	await _notices_come(hud)
	_check(not hud.toasts_low and not stands.call().intersects(window.panel.get_global_rect()), "the notices beside a narrow window: %s, %s" % [stands.call(), window.panel.get_global_rect()])
	window.queue_free()
	await _frames(2)
	hud.toasts.clear()
	main.controls.set_touch(touch)
	main.view.turning = turns
	root.size = was
	await _frames(3)


## Waits until the notices just said (Hud.toast puts them into the list at the frame's end) have wholly come and none is
## going: the list opens and closes with the game's frames, so on a slow machine it is half open when the clock says it is not.
func _notices_come(hud) -> void:
	await _until(func() -> bool:
		var lines: Array = hud.toasts.get_children()
		return not lines.is_empty() and lines.all(func(h: Control) -> bool: return h.get_meta("open") == 1.0 and not h.has_meta("leaving")))


## The whole map (MapView, a window of the kit) on a phone upright and on its side, at the usual and the largest interface, and
## on a computer: its title stands clear of the place beside it, also after the language changed with the map shut (a label
## not drawn since keeps the room of its old word, 2026-12-22), nothing runs under its buttons, the hint stands under the map.
## The windows opened on it, of the layers and of a marker, are whole on the screen, and a marker being named keeps its
## window as the phone's keyboard comes up.
func _whole_map(main: Node) -> void:
	await _on_screens(main, _map_here.bind(main))


func _map_here(at: String, main: Node) -> void:
	var hud = main.hud
	var map = hud.map_view
	for code: String in ["en", "ru"]:
		Lang.use(code)
		await _frames(2)
		map.open()
		await _frames(2)
		var title := _on_screen(map._title)
		var ends: float = title.position.x + UiStyle.text_width(map._title.text, UiStyle.FONT_SIZE_BIG) * _on_screen(map.panel).size.x / map.panel.size.x
		var where := _on_screen(map._where)
		_check(where.position.x >= ends + 8.0 or where.position.y >= title.position.y + UiStyle.FONT_SIZE_BIG,
			"the map's title is clear of the place in %s, %s: it ends at %s, the place is at %s" % [code, at, ends, where.position])
		var buttons := _on_screen(map._buttons)
		_check(where.end.x <= buttons.position.x and _on_screen(map._clock).end.x <= buttons.position.x,
			"the place and the clock are clear of the map's buttons in %s, %s" % [code, at])
		var well := _on_screen(map.well)
		var hint := _on_screen(map._hint)
		var inside := _on_screen(map.panel)
		_check(hint.position.y > well.end.y and inside.encloses(hint) and inside.encloses(buttons) and _whole(map.panel),
			"the hint is under the map, inside its window in %s, %s" % [code, at])
		if code == "en":
			map.close()
	map.toggle_layers()
	await _frames(2)
	_check(map.layers.visible and _on_screen(map.panel).encloses(_on_screen(map.layers)),
		"the window of what the map shows is whole on the screen, %s: %s" % [at, _on_screen(map.layers)])
	map.toggle_layers()
	# What lies under a finger: a long list, then the window of a thing seen on an earlier visit.
	var here: Vector2i = hud.minimap.player_cell
	map._pick_cell = here
	map.pick.open(range(20).map(func(_i: int) -> Array: return [UiStyle.icon("flag"), "[your_sack]", "", Callable()]))
	map._place_pick()
	await _frames(2)
	_check(_on_screen(map.panel).encloses(_on_screen(map.pick)), "the list of marks is whole on the screen, %s: %s" % [at, _on_screen(map.pick)])
	map.pick.visible = false
	map._show_spot({"kind": "thing", "cell": here, "title": "[marker]", "item": "tools:chest", "picture": UiStyle.icon("flag")})
	await _frames(2)
	_check(_on_screen(map.panel).encloses(_on_screen(map._popup)), "a thing's window is whole on the screen, %s: %s" % [at, _on_screen(map._popup)])
	map._hide_popup()
	map.tap(map.point_of(Vector2(hud.minimap.player_cell + Vector2i(6, 6))))
	await _frames(2)
	_check(map._popup.visible and _on_screen(map.panel).encloses(_on_screen(map._popup)),
		"a marker's window is whole on the screen, %s: %s" % [at, _on_screen(map._popup)])
	if main.controls.touch:
		# The keyboard takes the screen's lower part.
		var left := root.size.y * 0.55
		hud.fit(Rect2(Vector2.ZERO, Vector2(root.size.x, left)), true, Vector2(root.size))
		await _frames(2)
		var name_at := _on_screen(map._name)
		_check(map._popup.visible and name_at.position.y >= 0.0 and name_at.end.y <= left,
			"it stays as the keyboard comes up, its name in sight, %s: %s" % [at, name_at])
	map.close()


## Calls `look` with words that name the screen, on a phone held upright, on one lying down and on a PC, at the usual size of
## the interface and at the largest; then the screen, the size and the language are as they were.
func _on_screens(main: Node, look: Callable) -> void:
	var language: String = Lang.code
	var was: Vector2i = root.size
	var turns: bool = main.view.turning
	var touch: bool = main.controls.touch
	for px: Vector2i in [Vector2i(1200, 2608), Vector2i(2608, 1200), Vector2i(1920, 1080)]:
		main.view.turning = px.x != 1920
		root.size = px
		main.controls.set_touch(px.x != 1920)
		for size: int in [2, 4]:
			main.settings.set_value("ui_size", size)
			await _frames(2)
			await look.call("%d on %s" % [size, px])
	Lang.use(language)
	main.settings.set_value("ui_size", 2)
	main.controls.set_touch(touch)
	main.view.turning = turns
	root.size = was
	await _frames(3)


## Whether nothing of control `c` is past the screen's edges.
func _whole(c: Control) -> bool:
	return Rect2(Vector2.ZERO, root.size).grow(0.5).encloses(_on_screen(c))


## Where control `c` stands on the screen, in its pixels.
func _on_screen(c: Control) -> Rect2:
	return c.get_global_transform() * Rect2(Vector2.ZERO, c.size)


## The controls card (ControlsCard, EntryCards): it opens by itself once the main menu has gone, for a newcomer alone; in its
## first moments no tap closes it, then one does and reaches nothing under it, and it is not shown again. Opened from the
## settings or by its key, a press on a control kept bright closes it and is that control's own. On a phone at every size of
## the interface, upright and lying down, and on a computer all it says has room: on the screen, over nothing bright.
func _controls_card(main: Node) -> void:
	var hud = main.hud
	var s = main.settings
	var was: Vector2i = root.size
	var turns: bool = main.view.turning
	var touch: bool = main.controls.touch
	main.view.turning = true
	root.size = Vector2i(1200, 2608)
	main.controls.set_touch(true)
	s.values.controls_due = true
	main._build_menu()
	await _wait_ms(900)
	_check(hud.cards.card == null, "no controls card under the main menu")
	main.menu.close()
	await _card_open(hud)
	var card: Control = hud.cards.card
	_check(card != null and hud.cards.shown == "controls", "a newcomer who enters the world is shown the controls")
	if card == null:
		return
	# The middle of the screen's left edge: the world, with nothing said there.
	var free := Vector2(30.0, root.size.y * 0.4)
	_touch(free, true)
	await _frames(1)
	_touch(free, false)
	await _frames(2)
	_check(is_instance_valid(card) and hud.cards.card == card, "a tap in its first moments does not close it")
	await _card_takes(card)
	_touch(free, true)
	await _frames(2)
	_check(hud.cards.card == card, "nor does it go as a finger lands")
	_touch(free, false)
	await _frames(3)
	_check(hud.cards.card == null and not s.values.controls_due, "a tap closes it, and it was read")
	_check(not main.controls.tap_walk.walking() and main.controls.stroke.is_empty(), "the tap that closed it does nothing in the world")
	hud.entered_world()
	await _wait_ms(900)
	_check(hud.cards.card == null, "it is not shown to one who has read it")
	main.menu.get_parent().queue_free()
	main.menu = null
	await _frames(2)
	# From the settings, over the world: the pause and the settings go.
	hud.toggle_menu()
	hud.open_settings("settings")
	hud.settings_menu().show_section("controls")
	await _frames(2)
	var row := _button_in(hud.settings_menu(), "[controls_card]")
	_check(row != null, "the settings' «Управление» has the controls card")
	if row != null:
		row.pressed.emit()
	await _card_open(hud)
	card = hud.cards.card
	_check(card != null and not main.get_tree().paused and not hud.window_open(), "it opens it over the world, the pause and the settings gone")
	if card != null:
		await _card_takes(card)
		# A press on the bag's button, bright: the card goes, the bag opens.
		var bag: Vector2 = hud._bag_button.get_global_rect().get_center()
		_touch(bag, true)
		await _frames(2)
		_touch(bag, false)
		await _frames(3)
		_check(hud.cards.card == null and hud.bag.visible, "a press on a button it keeps bright is that button's own")
		if hud.bag.visible:
			hud.toggle_bag()
	# A window that comes over it puts it away unread; it comes back after.
	hud.open_controls()
	await _card_open(hud)
	hud.toggle_bag()
	await _frames(2)
	_check(hud.cards.card == null and hud.cards.waits("controls"), "the bag opened puts it away")
	hud.toggle_bag()
	await _card_open(hud)
	_check(hud.cards.card != null, "the bag closed, it is back")
	hud.cards.close()
	# Its key: while the list of keys shows in the corner it puts that away, else it opens the card.
	main.controls.set_touch(false)
	s.set_value("show_help", true)
	hud.toggle_help()
	await _wait_ms(200)
	_check(hud.cards.card == null and not s.values.show_help, "the key puts the list of keys away while it shows")
	hud.toggle_help()
	await _card_open(hud)
	_check(hud.cards.card != null, "else it opens the card")
	hud.cards.close()
	await _frames(2)
	# Room for all it says, by the size of the interface and the screen.
	for on: bool in [true, false]:
		main.controls.set_touch(on)
		main.view.turning = on
		for px: Vector2i in ([Vector2i(1200, 2608), Vector2i(2608, 1200), Vector2i(720, 1280)] if on else [Vector2i(1280, 720), Vector2i(1920, 1080)]):
			root.size = px
			for size: int in ([0, 2, 3, 4] if on else [2, 3]):
				s.set_value("ui_size", size)
				await _frames(3)
				hud.open_controls()
				await _card_open(hud)
				_card_fits(hud, "size %d at %s" % [size, px])
				hud.cards.close()
				await _frames(1)
				await _server_card(main, "(size %d at %s)" % [size, px])
				hud.cards.close()
				await _frames(1)
	s.set_value("ui_size", 2)
	main.controls.set_touch(touch)
	main.view.turning = turns
	root.size = was
	await _frames(3)


## Waits till a card stands over the game, some seconds at the most.
func _card_open(hud: Node) -> void:
	var until := Time.get_ticks_msec() + 6000
	while hud.cards.card == null and Time.get_ticks_msec() < until:
		await process_frame


## Waits till card `card` takes taps.
func _card_takes(card: Control) -> void:
	var until := Time.get_ticks_msec() + 6000
	while is_instance_valid(card) and not card.takes() and Time.get_ticks_msec() < until:
		await process_frame


## All that the card open says has its place on the screen, over no control kept bright and nothing said before.
func _card_fits(hud: Node, at: String) -> void:
	var card: Control = hud.cards.card
	if card == null:
		_check(false, "the controls card opens, %s" % at)
		return
	var lost: Array = card._said.filter(func(a: Dictionary) -> bool: return not card._rects.has(a.id)).map(
		func(a: Dictionary) -> String: return a.id)
	_check(lost.is_empty() and card._said.size() >= 7, "the card has room for all of its %d words, %s: %s" % [card._said.size(), at, lost])
	_check(card._lit.has(hud.book_button) and card._lit.has(hud._bag_button), "it names the knowledge book's button and the bag's, %s" % at)
	var screen := Rect2(Vector2.ZERO, card.size)
	var ids: Array = card._rects.keys()
	for i in ids.size():
		var r: Rect2 = card._rects[ids[i]]
		var over: Array = card._lit.keys().filter(func(c: Control) -> bool: return c.is_visible_in_tree() and r.intersects(card.rect_of(c)))
		var on: Array = ids.slice(0, i).filter(func(id: String) -> bool: return r.intersects(card._rects[id]))
		_check(screen.encloses(r) and over.is_empty() and on.is_empty(),
			"%s of the card keeps to its place, %s: %s over %s %s" % [ids[i], at, r, over, on])


## A window whose wrapped texts no container has laid out yet is not taken for too large for the screen
## (KitWindow.fit): the music window opened whole stands at its full scale on every tab. Its line about the live
## keys, measured a letter a line, had it drawn at a fifth of its size on a phone on its side and on a PC.
func _whole_music(main: Node) -> void:
	var hud = main.hud
	var was: Vector2i = root.size
	var turns: bool = main.view.turning
	for px: Vector2i in [Vector2i(2608, 1200), Vector2i(1200, 2608), Vector2i(1920, 1080)]:
		main.view.turning = px.x != 1920
		root.size = px
		await _frames(3)
		for item: String in ["tools:pipe", "tools:drum"]:
			hud.open_music(item)
			hud.music_window.set_compact(false)
			for tab in 3:
				hud.music_window.show_tab(tab)
				await _frames(2)
				var at := "%s, tab %d at %s" % [item, tab, px]
				_check(hud.music_window.drawn == 1.0, "the music window stands at its full scale, %s: %s" % [at, hud.music_window.drawn])
				_inside("the music window, %s" % at, [hud.music_window.panel])
			hud.music_window.back()
			await _frames(2)
	main.view.turning = turns
	root.size = was
	await _frames(3)


## «Редакторы» of the main menu (MenuPages.EDITORS), the menu open over a running world as the pause: every editor opens over the page whole and at its full scale, on a phone upright and on its
## side and on a computer, its texts in words, and gives the page back; what is made there is kept on the device
## (Works), and what is not saved is not lost at one tap of the cross.
func _editors_page(main: Node) -> void:
	var hud = main.hud
	var was: Vector2i = root.size
	var turns: bool = main.view.turning
	Works.path = ROOT.get_base_dir().path_join("works.json")
	DirAccess.remove_absolute(Works.path)
	main._build_menu()
	var mm = main.menu
	for px: Vector2i in [Vector2i(1200, 2608), Vector2i(2608, 1200), Vector2i(1920, 1080)]:
		main.view.turning = px.x != 1920
		root.size = px
		await _frames(3)
		mm.fill_page("top")
		mm.buttons.editors.pressed.emit()
		await _sweep("the main menu's page of the editors")
		_check(mm.page_now == "editors" and mm.EDITORS.all(func(e: Array) -> bool: return mm.buttons.has(e[0])),
			"«Редакторы» has a button for every editor: %s" % [mm.buttons.keys()])
		for e: Array in mm.EDITORS:
			mm.buttons[e[0]].pressed.emit()
			await _frames(2)
			var w: Control = _over_menu(mm)
			await _sweep("the editor «%s»" % e[0])
			_check(w.get_script().resource_path == e[2] and not mm._column.visible and w.drawn == 1.0,
				"the editor «%s» stands over the menu at its full scale at %s: %s" % [e[0], px, w.drawn])
			w.back()
			await _frames(2)
			_check(mm._column.visible and mm.page_now == "editors", "the editor «%s» gives the page back" % e[0])
	main.view.turning = true
	root.size = Vector2i(1200, 2608)
	await _frames(3)
	# A picture: on bare canvas, every dye at hand.
	var list: Control = mm.open_editor("pictures")
	await _frames(2)
	var had: int = Works.list(Works.PICTURES).size()
	list.begin(CANVAS)
	await _frames(2)
	var desk: Control = _over_menu(mm)
	await _sweep("the painter of the main menu")
	_check(not list.visible and desk.grid.ink > 0 and desk._has(Picture.palette()[-1]) and not desk.changed(), "the painter has every dye with no bag")
	desk.show_room(true)
	await _sweep("the painter's room")
	desk.show_room(false)
	desk.put_picture(_dotted(2))
	desk.back()
	await _frames(1)
	_check(is_instance_valid(desk) and desk.visible, "over a picture not saved the cross asks a second tap")
	desk.save()
	_check(Works.list(Works.PICTURES).size() == had + 1 and not desk.changed(), "a picture painted there is kept on the device")
	desk.put_picture(_dotted(3))
	desk.save()
	_check(Works.list(Works.PICTURES).size() == had + 1 and Works.list(Works.PICTURES)[had].text == Picture.clean(CANVAS, _dotted(3)),
		"painted on and saved again it is the same work")
	desk.back()
	await _frames(2)
	_check(list.visible and list.picked == had, "and the list shows it picked")
	list.double()
	_check(Works.list(Works.PICTURES).size() == had + 2 and list.picked == had + 1, "a copy of it is a work of its own")
	list.delete()
	_check(Works.list(Works.PICTURES).size() == had + 1 and list.picked == -1, "and is taken away")
	list.show_group("rug")
	await _sweep("the rugs of the main menu")
	_check(not list._tiles.has(had) and list._tiles.size() > 0, "a painting is not among the rugs")
	list.back()
	await _frames(1)
	# A book: its title and text, its cover.
	list = mm.open_editor("books")
	await _frames(2)
	had = Works.list(Works.BOOKS).size()
	list._begin_book()
	await _frames(2)
	desk = _over_menu(mm)
	desk.show_tab(1)
	desk._title.text = "Pie"
	desk._body.text = "Two fish"
	desk._changed()
	await _sweep("a book of the main menu")
	desk.back()
	await _frames(1)
	_check(is_instance_valid(desk) and not desk.is_queued_for_deletion() and desk._told.visible, "over a text not saved the cross asks a second tap")
	desk.save()
	desk.draw_map()
	await _frames(2)
	await _sweep("a book's cover of the main menu")
	_check(desk._map.free_dyes and not desk._map.changed(), "the cover's painter has every dye")
	desk._map.back()
	await _frames(1)
	_check(not desk.changed() and Works.list(Works.BOOKS).size() == had + 1 and Works.list(Works.BOOKS)[had] == {"cover": "", "title": "Pie", "body": "Two fish", "picture": ""},
		"a book written there is kept on the device: %s" % [Works.list(Works.BOOKS)[-1]])
	desk.back()
	await _frames(1)
	list.back()
	await _frames(1)
	# A melody.
	had = Works.list(Works.MELODIES).size()
	var music: Control = mm.open_editor("music")
	await _frames(2)
	_check(music.whole and not music.compact and music.melodies.size() == had, "the music editor stands whole over the melodies of the device")
	music.edit(had)
	music.show_tab(2)
	music._grid.press(0, 4)
	music._grid.release()
	_check(music.changed(), "a note is written")
	music._save()
	await _frames(1)
	_check(Works.list(Works.MELODIES).size() == had + 1 and Works.list(Works.MELODIES)[had].tracks.main == [[0, 4, 1]] and not music.changed(),
		"a melody written there is kept on the device")
	main.sound.music.start(main.sound.music.themes().keys()[0])
	music.play.emit(had, 0)
	await _frames(2)
	_check(music._ins.playing() and main.sound.music._notes.is_empty(), "the game's own music gives way to a melody heard over a running world")
	music.back()
	await _frames(2)
	# The models: only what has one, each into the voxel editor and back.
	var models: Control = mm.open_editor("models")
	await _frames(2)
	_check(not models.records().is_empty() and models.records().all(func(r: Array) -> bool: return str(Items.get_item(r[1]).get("model", "")) != ""),
		"the models' editor lists the things with a model")
	var voxels: Control = load("res://src/client/ui/editor/voxel_editor.gd").new(VoxelSheet.of(Content.picture("res://content/animals/fish/models/pike.png")), "Pike")
	models.get_parent().add_child(voxels)
	for px: Vector2i in [Vector2i(1200, 2608), Vector2i(2608, 1200), Vector2i(1920, 1080)]:
		root.size = px
		await _frames(4)
		await _sweep("the model editor at %s" % px)
		_check(voxels.grid.size.x >= voxels.GRID_LEAST and voxels.preview.size.x > voxels.PREVIEW_LEAST, "the model and its level are both large at %s" % px)
	voxels.close()
	models.back()
	await _frames(1)
	mm.get_parent().queue_free()
	main.menu = null
	hud.visible = true
	main.view.turning = turns
	root.size = was
	await _frames(3)


## The canvas the works are tested on, and a picture on it: a dot of every one of `n` dyes.
const CANVAS := "tools:canvas_small"


func _dotted(n: int) -> String:
	var size := Picture.size_of(CANVAS)
	var points := PackedByteArray()
	points.resize(size.x * size.y)
	for i in n:
		points[i] = 1 + i * 3
	return Picture.write(Picture.palette().slice(0, n), points)


## The window opened last over the main menu.
func _over_menu(mm: Node) -> Control:
	return mm._screen.get_child(-1)


## The works kept on the device taken into a world (`_editors_page` made them): onto a canvas, where they are paid for
## as if painted by hand, into a book in the bag and among the player's melodies; and those of the world kept there.
func _works_in_the_world(main: Node) -> void:
	var hud = main.hud
	var inv = main.host.player.inventory
	var feet := Vector3i((main.player.position / main.CELL).round())
	var placed = main.session.placed
	var canvas: Dictionary = placed.put(CANVAS, feet + Vector3i(1, 0, 0))
	await _frames(3)
	var bare: String = str(canvas.get("text", ""))
	hud.open_sign(main.placed.at(canvas.cell))
	await _frames(2)
	var painter: Control = hud.sign_window
	painter.open_works()
	var works: Control = painter.get_child(-1)
	await _sweep("the works of the device over the painter")
	_check(not painter.panel.visible and works._tiles.size() > 0 and works._tiles.keys().all(func(i: int) -> bool:
		return Picture.size_of(Works.list(Works.PICTURES)[i].item) == Picture.size_of(CANVAS)), "only the pictures of the canvas's size are offered")
	works.keep_current()
	_check(works.picked == -1 and works._said.visible, "bare linen is no work to keep")
	works.pick(Works.list(Works.PICTURES).size() - 1)
	works.open_picked()
	await _frames(2)
	_check(painter.panel.visible and Picture.clean(CANVAS, painter.picture_text()) == Picture.clean(CANVAS, _dotted(3)), "the work taken stands on the grid")
	var needs: Array = painter.due()
	_check(needs.size() == 3 and painter.cost_text() == Lang.f("[paint_missing]", [", ".join(needs.map(func(d: String) -> String: return Lang.t(Items.title(d))))]),
		"what the bag lacks for it is told: %s" % painter.cost_text())
	painter.save()
	await _wait_ms(400)
	_check(str(placed.at(canvas.cell).get("text", "")) == bare, "with no dyes the canvas stays as it was")
	for dye: String in needs:
		inv.add(dye, 1)
	await _frames(2)
	painter.save()
	await _wait_ms(400)
	_check(Picture.clean(CANVAS, placed.at(canvas.cell).get("text", "")) == Picture.clean(CANVAS, _dotted(3))
		and needs.all(func(d: String) -> bool: return inv.count(d) == 0), "with them it is painted, a portion of each dye taken")
	var had: int = Works.list(Works.PICTURES).size()
	painter.open_works()
	works = painter.get_child(-1)
	works.keep_current()
	_check(Works.list(Works.PICTURES).size() == had + 1 and works.picked == had, "a picture of the world is kept on the device")
	works.back()
	painter.close()
	await _frames(2)
	# A book in the bag.
	inv.add("tools:book", 1, 0, null, Inventory.NORMAL, Books.make("tools:book", "", main.link.my_id(), "Randomboy", "Old", "Words", ""))
	await _frames(2)
	var slot: int = main.character.inventory.slots.find_custom(func(s: Variant) -> bool: return s != null and Books.is_book(s[0]))
	hud.open_written(slot)
	await _frames(2)
	var window: Control = hud.sign_window
	window.open_works()
	works = window.get_child(-1)
	await _sweep("the works of the device over a book")
	works.keep_current()
	_check(Works.list(Works.BOOKS)[-1].title == "Old", "a book of the world is kept on the device")
	works.pick(Works.list(Works.BOOKS).size() - 2)
	works.open_picked()
	await _wait_ms(400)
	var now := Books.read(Inventory.text_of(inv.slots[slot]))
	_check(now.title == "Pie" and Books.text_of(now) == "Two fish" and window._title.text == "Pie", "a book of the device is written into one of the bag: %s" % [now])
	window.close()
	await _frames(2)
	inv.slots[slot] = null
	# The melodies.
	hud.open_music("tools:pipe")
	hud.music_window.set_compact(false)
	hud.music_window.show_tab(1)
	await _frames(2)
	var mine: int = hud.music_window.melodies.size()
	hud.music_window.open_works()
	works = hud.music_window.get_child(-1)
	await _sweep("the works of the device over the melodies")
	works.pick(Works.list(Works.MELODIES).size() - 1)
	works.open_picked()
	await _frames(2)
	_check(hud.music_window.slot == mine and hud.music_window.changed() and hud.music_window.draft.tracks.main == [[0, 4, 1]],
		"a melody of the device opens in the editor as a new one of the player's")
	hud.music_window._save()
	await _wait_ms(400)
	_check(main.host.player.melodies.size() == mine + 1 and main.host.player.melodies[-1].tracks.main == [[0, 4, 1]], "and is saved among them")
	hud.music_window.back()
	await _frames(2)
	placed.take_away(placed.at(canvas.cell))
	DirAccess.remove_absolute(Works.path)
	Works.path = Works.PATH


## Controls `parts` shown now stand whole on the screen.
func _inside(what: String, parts: Array) -> void:
	var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(1.0)
	for c: Control in parts:
		_check(not c.is_visible_in_tree() or screen.encloses(c.get_global_rect()), "%s: %s keeps inside the screen: %s" % [what, c.name, c.get_global_rect()])


## A storage tapped in the world with a finger opens as the finger lifts, not as it lands (the
## user's report of 2026-11-27, Controls.thing_press): opened at the press, the bag had the
## rest of the touch, its list kept the finger and did not glide down to the storage (on every
## open but the first, slow one), and the slot under the finger was chosen on the lift.
func _chest_by_touch(main: Node) -> void:
	root.size = Vector2i(920, 1600)
	main.build.leave()
	main.controls.set_touch(true)
	var bag = main.hud.bag
	if bag.visible:
		main.hud.toggle_bag()
	var before: Array = main.placed.things.duplicate()
	main.host.player.inventory.add("tools:chest", 1)
	await _frames(2)
	_check(main.props.put_from_bag("tools:chest"), "a chest is set down in front of the player to be tapped")
	await _frames(3)
	var e: Dictionary = {}
	for t: Dictionary in main.placed.things:
		if t.item == "tools:chest" and not before.any(func(b: Dictionary) -> bool: return is_same(b, t)):
			e = t
	if e.is_empty():
		_check(false, "the chest set down to be tapped is in the client's copy")
		return
	await _pin_over_chest(main, e)
	await _search_lights(main, e)
	var view = main.view
	var at: Vector2 = view.container.global_position + view.image_of(main.placed.center(e)) * view.view_scale
	_check(is_same(main.gathering.target_at(at).get("prop"), e), "a finger on the chest's place points at the chest")
	for time in 2:
		bag.scroll.scroll_vertical = 0
		await _wait_ms(600)
		_touch(at, true)
		await _frames(3)
		_check(not bag.visible, "a chest does not open as the finger lands on it (%d)" % time)
		_touch(at, false)
		await _frames(2)
		_check(bag.visible and is_same(bag.chest_entry, e), "the chest opens as the finger lifts (%d)" % time)
		# The glide takes about half a second (slow frames stretch it: wait by the clock).
		var want := 0
		var until := Time.get_ticks_msec() + 6000
		while Time.get_ticks_msec() < until:
			await process_frame
			want = _strip_scroll(bag, e)
			if want > 0 and absi(bag.scroll.scroll_vertical - want) <= 1:
				break
		_check(bag.taken_from == null, "the finger that opened the chest chooses no slot under it (%d)" % time)
		var bar: ScrollBar = bag.scroll.get_v_scroll_bar()
		_check(want > 0 and absi(bag.scroll.scroll_vertical - want) <= 1,
			"the list glides down to the chest opened (%d: at %d, its strip %d; range %d of %d, list %d, %d chests, moving %s)"
			% [time, bag.scroll.scroll_vertical, want, bar.page, bar.max_value, bag.list.get_combined_minimum_size().y,
			bag.chests.size(), bag.drag.moving()])
		main.hud.toggle_bag()
		await _frames(2)
	# A press on the chest lifted away from it opens nothing.
	await _wait_ms(600)
	_touch(at, true)
	await _frames(2)
	_touch(at + Vector2(0.0, -400.0), false)
	await _frames(3)
	_check(not bag.visible, "a press on a chest lifted away from it opens nothing")
	main.controls.set_touch(false)
	# Taken back up: the place in front of the player is for the tests after this.
	for t: Dictionary in main.session.placed.things:
		if t.cell == e.cell and t.item == e.item:
			_check(main.session.placed.take_up(main.host.player, t), "the chest tapped is taken back up")
			break
	await _frames(3)


## What chest `e` holds is told by a pin over it (ChestMarks, decision 236), by what the server tells of its things: with
## the bag shut once the player has stood by it a while, but not in the build mode; with the bag open at once.
func _pin_over_chest(main: Node, e: Dictionary) -> void:
	var held = main.session.placed.at(e.cell).items
	var pin := func() -> Dictionary: return main.hud.chest_marks._pins.get(e.cell, {})
	var shown := func() -> bool: return pin.call().get("alpha", 0.0) >= 1.0
	var gone := func() -> bool: return pin.call().get("alpha", 0.0) <= 0.0
	_check(gone.call(), "an empty chest has no pin")
	held.add("resources:log", 3)
	await _until(shown, 8000)
	_check(shown.call() and pin.call().picture == ItemIcons.of_item("resources:log"),
		"a pin over the chest stood by tells what it holds")
	main.build.enter("materials:planks")
	await _until(gone)
	_check(main.build.on and gone.call(), "the pin goes in the build mode")
	main.hud.toggle_bag()
	main.build.leave()
	await _until(shown)
	_check(main.hud.bag_open() and shown.call(), "with the bag open the pin is there")
	main.hud.toggle_menu()
	await _until(gone)
	_check(gone.call(), "the pin goes under the pause")
	main.hud.toggle_menu()
	main.hud.toggle_bag()
	held.take_all()
	await _until(gone)
	_check(gone.call(), "emptied, the chest loses its pin")


## The search in the bag lights up, in the world, the storages that hold what it looks for (StoreSeek, decision 236): chest
## `e` has a pin with how much is in it and a glow, and in the bag's list the storages found show alone. With the bag shut
## it glows on for a while and opens with the same search; a storage that holds none of it opens with none.
func _search_lights(main: Node, e: Dictionary) -> void:
	var bag = main.hud.bag
	var marks = main.hud.chest_marks
	var near := Vector3i(e.cell.x, e.cell.y, e.cell.z + (2 if main.player.position.z < main.placed.center(e).z else -2))
	var other: Dictionary = main.session.placed.put("tools:chest", near, {"turn": 0})
	var held = main.session.placed.at(e.cell).items
	held.add("resources:log", 3)
	# Words of its name's key ([resources.items.log]), which no other thing has.
	var typed := "items LOG"
	main.hud.toggle_bag()
	await _until(func() -> bool: return bag.chests.any(func(c: Dictionary) -> bool: return c.cell == near) and not e.items.is_empty())
	var strip := func(cell: Vector3i) -> Dictionary:
		return bag.chest_grids[bag.chests.find_custom(func(c: Dictionary) -> bool: return c.cell == cell)]
	bag.look_for(typed)
	var lit := func() -> bool: return marks.glow != null and marks.glow.has(e.cell) and marks._pins.get(e.cell, {}).get("alpha", 0.0) >= 1.0
	await _until(lit)
	_check(lit.call() and marks._pins[e.cell].many == 3 and marks.glow._shown > 0.0 and not marks.glow.has(near),
		"a search in the bag lights the chest that holds it, not the one beside it")
	var shows := func(cell: Vector3i) -> bool: return strip.call(cell).line.is_visible_in_tree()
	_check(shows.call(e.cell) and strip.call(e.cell).grid.is_visible_in_tree() and not shows.call(near) and bag.chest_entry == e,
		"the bag's list shows it alone, and the buttons put things into it")
	_check(bag._grid.is_visible_in_tree() == (main.character.inventory.slots.any(func(s: Variant) -> bool: return s != null and bag._seek.finds(s[0]))),
		"the bag's own slots are folded while none of it is there")
	main.hud.toggle_bag()
	await _frames(4)
	_check(not bag.visible and bag._search.text == "" and lit.call(), "the bag shut empties its search, and the chest glows on")
	main.hud.open_prop(e)
	await _frames(4)
	_check(bag.visible and bag._search.text == typed and bag._search.open and strip.call(e.cell).grid.is_visible_in_tree() and not shows.call(near),
		"opened, it opens with the same search: «%s»" % bag._search.text)
	main.hud.open_prop(main.placed.at(near))
	await _frames(4)
	_check(bag._search.text == "" and shows.call(near), "a chest that holds none of it ends the search")
	main.hud.toggle_bag()
	main.hud.toggle_bag()
	bag.look_for(typed)
	await _until(lit)
	main.hud.toggle_bag()
	await _frames(2)
	marks.seek._until = 1
	await _until(func() -> bool: return marks.glow._all.is_empty())
	_check(marks.glow._all.is_empty() and not marks.seek.on() and marks.sought_in(e) == "", "after a while it is over")
	main.hud.open_prop(e)
	await _frames(4)
	_check(bag.visible and bag._search.text == "" and shows.call(near), "and the chest opens with no search")
	main.hud.toggle_bag()
	held.take_all()
	main.session.placed.take_away(other)
	await _until(func() -> bool: return main.placed.at(near).is_empty())


## Every window keeps where its lists were scrolled while another stands over it or in its place,
## and shows them there again on return (user 2026-12-15, the kit's ScrollKeep): «Тестирование» under
## «Что нового» and under «Витрина интерфейса», the editor's list under a record, the book's list under
## a card.
func _scroll_memory(main: Node) -> void:
	var hud = main.hud
	# A phone held upright: the lists are short of room and scroll.
	var was_size := root.size
	root.size = Vector2i(360, 800)
	await _frames(2)
	main.settings.testing_unlocked = true
	# With every option: the main ones alone are few enough to stand without a scroll bar.
	var was_all: bool = main.settings.values.all_settings
	main.settings.set_value("all_settings", true)
	hud.open_settings("test")
	var menu: Control = hud.settings_window
	await _frames(3)
	var at := _scrolled_down(menu.scroll)
	_check(at > 0, "«Тестирование» scrolls (%d)" % at)
	menu.open("changes")
	await _frames(2)
	menu.go_back()
	await _frames(4)
	_check(menu.page == "test" and menu.scroll.scroll_vertical == at,
		"back from «Что нового», «Тестирование» stands where it was scrolled (%d, was %d)" % [menu.scroll.scroll_vertical, at])
	var gallery: Control = menu.open_gallery()
	await _frames(2)
	gallery.close()
	await _frames(4)
	_check(menu.visible and menu.scroll.scroll_vertical == at,
		"and so after «Витрина интерфейса» (%d, was %d)" % [menu.scroll.scroll_vertical, at])
	menu.close()
	main.settings.set_value("all_settings", was_all)
	hud.open_settings("test")
	await _frames(3)
	_check(menu.scroll.scroll_vertical == 0, "opened anew, it starts from its top (%d)" % menu.scroll.scroll_vertical)
	menu.close()
	await _frames(1)
	# The content editor: a record opened from the list, then «Назад».
	var editor: Control = load("res://src/client/ui/editor/content_editor.gd").new(main)
	hud.add_child(editor)
	await _frames(3)
	at = _scrolled_down(editor._scroll)
	var ids: Array = editor.records().map(func(r: Array) -> String: return r[1])
	_check(at > 0 and not ids.is_empty(), "the editor's list scrolls (%d)" % at)
	if not ids.is_empty():
		editor.open(ids[ids.size() / 2])
		await _frames(2)
		_check(editor._scroll.scroll_vertical == 0, "a record shows from its top")
		editor.back()
		await _frames(4)
		_check(editor.record == "" and editor._scroll.scroll_vertical == at,
			"back from a record, the editor's list stands where it was scrolled (%d, was %d)" % [editor._scroll.scroll_vertical, at])
	editor.close()
	await _frames(2)
	# The book: its list under a card (on an upright phone the card takes the list's place), then «Назад».
	var book: Control = hud.open_book()
	await _frames(3)
	book.go_tab("items")
	await _frames(3)
	at = _scrolled_down(book._list)
	var items: Array = book.ids_of("items")
	_check(at > 0 and not items.is_empty(), "the book's list scrolls (%d)" % at)
	if not items.is_empty():
		book.go_card("item", str(items[0]))
		await _frames(2)
		book.back()
		await _frames(4)
		_check(book._list.scroll_vertical == at,
			"back from a card, the book's list stands where it was scrolled (%d, was %d)" % [book._list.scroll_vertical, at])
	book.close()
	root.size = was_size
	await _frames(2)
	# A list put back whose window is gone before the next frame.
	var gone := ScrollContainer.new()
	hud.add_child(gone)
	var from := _errors.engine.size()
	menu.ScrollKeep.put(gone, 100)
	gone.free()
	await _frames(2)
	_check(_errors.engine.size() == from, "a list gone since is let be: %s" % [_errors.engine.slice(from)])


## Scrolls `list` halfway down once laid out; where it stands then (0: it does not scroll).
func _scrolled_down(list: ScrollContainer) -> int:
	var bar := list.get_v_scroll_bar()
	list.scroll_vertical = int((bar.max_value - bar.page) * 0.5)
	return list.scroll_vertical


## A thing's card in «Книга знаний» from the bag: the row of the menu a hold on its cell opens (CellMenu).
func _book_by_menu(main: Node) -> void:
	var hud = main.hud
	main.host.player.inventory.add("resources:fiber", 1)
	if not hud.bag.visible:
		hud.toggle_bag()
	hud.bag.show_tab("bag")
	await _frames(3)
	var i: int = main.character.inventory.slots.find_custom(func(s: Variant) -> bool: return s != null)
	hud.bag.let_go()
	# The list may lie scrolled as the scene before left it.
	hud.bag.slot_drag._list.scroll_vertical = 0
	await _frames(2)
	var cell: Control = hud.bag.slots[i]
	var on := cell.get_global_transform_with_canvas() * (cell.size * 0.5)
	_touch(on, true)
	await _wait_ms(Press.HOLD_MS + 250)
	_touch(on, false)
	await _frames(3)
	_check(hud.cell_menu.is_open() and _rows_of(hud.cell_menu).has("page") and _rows_of(hud.cell_menu).has("like") and _rows_of(hud.cell_menu).has("drop:1")
		and _rows_of(hud.cell_menu).has("destroy"), "a held cell of the bag opens its menu: %s" % [_rows_of(hud.cell_menu)])
	await _pick_row(hud.cell_menu, "page")
	var books: Array = hud.get_children().filter(func(c: Node) -> bool: return c.has_method("open_card") and c.visible)
	_check(books.size() == 1 and books[0].card.size() == 2 and books[0].card[0] == "item",
		"its row opens its card in the knowledge book")
	_check(hud.bag.taken_from != null, "and it stays chosen")
	for b: Node in books:
		b.close()
	hud.bag.let_go()
	# (The lift of the held finger was no tap: a new press forgets that, tap_slot called by hand does not.)
	hud.bag.drag.take_tap()
	hud.bag.tap_slot(i)
	hud.bag.tap_slot(i)
	await _frames(2)
	books = hud.get_children().filter(func(c: Node) -> bool: return c.has_method("open_card") and c.visible)
	_check(books.is_empty() and hud.bag.taken_from == null, "two taps, however quick, choose and let go, no card")
	await _book_by_name(main, i)
	await _search_in_book(main, i)
	await _craft_names_book(main)
	hud.toggle_bag()
	await _frames(2)


## The picture and name of what is chosen (ThingLink) open its card: of the stack in slot `i` of the bag (one
## of a chest: _bag_line), of what the figure wears, of what a recipe makes. With nothing chosen, or an empty slot of the
## figure, it is no button. «?» on it goes for good once the player opened that card, by it or in the book itself.
func _book_by_name(main: Node, i: int) -> void:
	var hud = main.hud
	var bag = hud.bag
	var inv = main.host.player.inventory
	var marks := _no_card_opened(main)
	var card := func() -> Array: return hud.book_window.card if hud.book_open() else []
	# Whether a name is a button, and whether «?» is by it.
	var is_at := func(link: Control) -> Array: return [link.button.is_visible_in_tree(), link._mark.is_visible_in_tree()]
	var id: String = inv.slots[i][0]
	bag.refresh()
	await _frames(2)
	_check(is_at.call(bag._link) == [false, false] and bag._info.is_visible_in_tree(), "nothing chosen in the bag: only words: %s" % [is_at.call(bag._link)])
	bag.tap_slot(i)
	await _frames(2)
	_check(is_at.call(bag._link) == [true, true], "a thing never read of is a button with «?»: %s" % [is_at.call(bag._link)])
	await _tap(bag._link.picture)
	_check(card.call() == ["item", id] and bag.taken_from != null, "a tap on its picture opens the thing's card, and that stays chosen: %s" % [card.call()])
	hud.book_window.close()
	_check(is_at.call(bag._link) == [true, false] and marks.visited(id), "back from the card «?» is gone, the button stays: %s" % [is_at.call(bag._link)])
	var kept: Dictionary = BookMarks._kept
	BookMarks.forget()
	var anew := BookMarks.new(main)
	_check(anew.visited(id) and anew._data.visited.size() == 1, "and it is kept on the device: %s" % [anew._data.visited])
	BookMarks._kept = kept
	var gear: Dictionary = inv.gear
	var had: Variant = gear.get("back")
	gear.back = "tools:wicker_bag"
	gear.erase("neck")
	inv.changed.emit()
	await _until(func() -> bool: return main.character.inventory.gear.get("back") == gear.back)
	bag.show_tab("person")
	bag._tap_person("neck")
	await _frames(2)
	_check(is_at.call(bag._link) == [false, false], "an empty slot of the figure chosen: only words: %s" % [is_at.call(bag._link)])
	bag._tap_person("back")
	await _frames(2)
	_check(is_at.call(bag._link) == [true, true], "what the figure wears has a button of its own: %s" % [is_at.call(bag._link)])
	await _tap(bag._info)
	_check(card.call() == ["item", gear.back], "a tap on the name opens its card: %s" % [card.call()])
	hud.book_window.close()
	if had == null:
		gear.erase("back")
	else:
		gear.back = had
	inv.changed.emit()
	await _name_of_recipe(main, is_at)


## The same in the craft tab; and «?» of a thing whose card was opened in the book's own list goes too, but not that
## of the first one's, which stands beside the list by itself on a wide screen.
func _name_of_recipe(main: Node, is_at: Callable) -> void:
	var hud = main.hud
	var craft = hud.bag.craft
	var marks := BookMarks.new(main)
	var made: Array = main.workshop.knowledge.recipes().filter(func(r: Dictionary) -> bool: return not marks.visited(r.makes))
	hud.bag.show_tab("craft")
	craft.choose_recipe(made[0].id)
	await _frames(2)
	_check(is_at.call(craft._link) == [true, true], "in the craft tab what the recipe makes is a button with «?»: %s" % [is_at.call(craft._link)])
	await _tap(craft._link.button)
	_check(hud.book_open() and hud.book_window.card == ["item", made[0].makes], "to that thing's card: %s" % [hud.book_window.card])
	hud.book_window.close()
	_check(is_at.call(craft._link) == [true, false], "«?» is gone there as well: %s" % [is_at.call(craft._link)])
	var other: String = made.filter(func(r: Dictionary) -> bool: return r.makes != made[0].makes)[0].makes
	var was: Vector2i = root.size
	root.size = Vector2i(1280, 720)
	await _frames(2)
	var book = hud.open_book_at("item", other)
	_check(not book._portrait and marks.visited(other) and marks._data.visited.size() == 4, "wide, a card asked for is the only one opened: %s" % [marks._data.visited.keys()])
	_no_card_opened(main)
	book.show_tab("items")
	var first: Array = book.card.duplicate()
	_check(first.size() == 2 and first[0] == "item" and not marks.visited(first[1]), "the first one's, shown by itself, is not opened: %s" % [first])
	book.go_card("item", other)
	_check(marks.visited(other), "one tapped in the list is")
	book.close()
	root.size = was
	hud.bag.show_tab("bag")
	await _frames(2)


## The search in the bag that finds nothing, there nor near, says so in the panel, and where such a thing comes from is in
## the knowledge book: the words are a button that opens it with the same search. A thing the book does not list yet is
## only not found.
func _search_in_book(main: Node, i: int) -> void:
	var hud = main.hud
	var bag = hud.bag
	var id := "resources:clay"
	var typed := Lang.t(Items.title(id))
	var seen: Dictionary = main.workshop.knowledge.seen
	var had := seen.has(id)
	seen[id] = true
	var look := func(words: String) -> void:
		bag.look_for(words)
		bag.refresh()
	var says := func() -> Array: return [bag._info.text, bag._state_words.text if bag._state_words.visible else "-", bag._link.button.visible]
	bag.tap_slot(i)
	look.call(typed)
	await _frames(2)
	_check(says.call() == ["[nothing_found]", "[not_near_see_book]", true] and bag.taken_from == null,
		"not here, but in the book: the panel says it in place of what was chosen, as a button: %s" % [says.call()])
	await _tap(bag._link.button)
	var book = hud.book_window
	_check(hud.book_open() and book.tab == "items" and book._search.words() == typed.to_lower() and book._laid_of.items.any(
		func(row: Array) -> bool: return row[1] == id), "it opens the book's list of what the bag had not: «%s»" % [book._search.text])
	_check(book._portrait or book.card.size() == 2 and book.card[1] == book._laid_of.items[0][1], "wide, the first one's card beside it: %s" % [book.card])
	book.close()
	await _frames(2)
	_check(bag._search.text == typed and not bag._search.has_focus(), "the bag under it keeps its search")
	look.call("zxqv")
	await _frames(2)
	_check(says.call() == ["[nothing_found]", "", false], "what the book does not list is only not found: %s" % [says.call()])
	bag.tap_slot(i)
	await _frames(2)
	_check(says.call()[0] != "[nothing_found]" and says.call()[2] and bag.taken_from != null, "a stack tapped then shows as ever: %s" % [says.call()])
	bag.let_go()
	bag.show_tab("person")
	await _frames(2)
	_check(says.call()[0] != "[nothing_found]" and not says.call()[2], "and the figure's tab knows nothing of the search: %s" % [says.call()])
	bag.show_tab("bag")
	bag._search.put_away()
	await _frames(2)
	_check(says.call()[0] == "[pick_an_item]" and not says.call()[2], "the search over, the panel is as it was: %s" % [says.call()])
	if not had:
		seen.erase(id)


## The craft tab's search that finds no recipe names the knowledge book by the same rule: only for a thing it lists.
func _craft_names_book(main: Node) -> void:
	var craft = main.hud.bag.craft
	var knows = main.workshop.knowledge
	var typed := func(id: String) -> String: return Lang.t(Items.title(id)).to_lower()
	var seek := StoreSeek.new()
	var strange := ""
	for id: String in Items.IDS:
		seek.follow([typed.call(id), typed.call(id), ""])
		if craft.search_hits(knows.recipes(), typed.call(id)).is_empty() and not seek.in_book(knows):
			strange = id
			break
	main.hud.bag.show_tab("craft")
	craft.search.text = typed.call(strange)
	craft.search.reveal()
	await _frames(2)
	_check(craft._empty.visible and craft._empty.text == "[nothing_found]", "never had, «%s» is only not found: %s" % [craft.search.text, craft._empty.text])
	knows.seen[strange] = true
	craft.refresh_now()
	await _frames(2)
	_check(craft._empty.visible and craft._empty.text == "[nothing_found_see_book]", "once had, the book tells of it: %s" % craft._empty.text)
	knows.seen.erase(strange)
	craft.search.put_away()
	main.hud.bag.show_tab("bag")
	await _frames(2)


## What was told on the screen is on the knowledge book's tab «Уведомления» (MessageLog, MessageList): what the server
## said of a find and of the recipes it opened, all of them though it names two. A row leads to the page of what it names,
## one that names several to a page with a row for each. Scrolled down, the rows in the view stay as more is told.
func _told_in_book(main: Node) -> void:
	var hud = main.hud
	var log = hud.messages
	var knows = main.host.workshop.knowledge
	var was: Vector2i = root.size
	root.size = Vector2i(360, 800)
	await _frames(2)
	# The logs open nothing any more; the find opens a few.
	main.host.player.give("resources:log", 1)
	await _wait_ms(300)
	var find := ""
	for id: String in Items.IDS:
		var seen: Dictionary = knows.seen.merged({id: true})
		if not knows.seen.has(id) and Crafting.ALL.filter(func(r: Dictionary) -> bool:
				return Crafting.is_known(r, seen, knows.skills) and not Crafting.is_known(r, knows.seen, knows.skills)).size() > 2:
			find = id
			break
	log.list.clear()
	var before: int = main.workshop.knowledge.recipes().size()
	main.host.player.give(find, 1)
	main.host.player.give("resources:log", 2)
	var of := func(kind: String) -> Dictionary:
		var all: Array = log.list.filter(func(e: Dictionary) -> bool: return e.kind == kind)
		return all[0] if all.size() == 1 else {}
	var until := Time.get_ticks_msec() + 10000
	while of.call("recipes").get("pages", []).is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	var got: Dictionary = of.call("got")
	var learned: Dictionary = of.call("recipes")
	_check(got.get("got", {}) == {Items.title(find): 1, Items.title("resources:log"): 2}, "a find and a pickup are kept as one line: %s" % [log.list])
	_check(learned.get("pages", []).size() > 2 and learned.pages.size() == main.workshop.knowledge.recipes().size() - before,
		"the recipes it opened are kept, each of them: %s" % [log.list])
	if got.is_empty() or learned.is_empty():
		root.size = was
		return
	var book: Control = hud.open_book()
	book.go_tab("messages")
	await _frames(3)
	var page: Control = book._messages
	_check(page.is_visible_in_tree() and not book._list_row.is_visible_in_tree() and page._rows.has(got.no) and page._rows.has(learned.no),
		"the tab shows them in the list's place")
	for e: Array in [[got, 2], [learned, learned.pages.size()]]:
		page._rows[e[0].no].pressed.emit()
		await _frames(2)
		var rows: Array = book.card_box.find_children("*", "Button", false, false)
		_check(book.card == ["message", str(e[0].no)] and rows.size() == e[1] and not page.is_visible_in_tree(),
			"a tap opens the page of it all: %d rows of %d" % [rows.size(), e[1]])
		await _sweep("the page of what was told at once")
		rows[-1].pressed.emit()
		await _frames(2)
		_check(book.card.size() == 2 and book.card[0] == "item", "a row there leads to the thing's page: %s" % [book.card])
		book.back()
		book.back()
		await _frames(2)
		_check(book.card.is_empty() and page.is_visible_in_tree(), "«Назад» leads back to the list")
	# A fine find leads to its card on a shelf of the album.
	var fine := "animals:stag_beetle"
	hud.find_note(fine, Specimens.least(fine, 1))
	await _frames(2)
	_check(log.list[-1].kind == "card" and Lang.t(log.list[-1].sub).begins_with(Lang.t(Items.title(fine)) + ", "), "a fine find is kept: %s" % [log.list[-1]])
	page._rows[log.list[-1].no].pressed.emit()
	await _frames(2)
	_check(book.tab == "album" and book.card == ["card", fine] and book.thing_page.is_visible_in_tree() and not page.visible,
		"its row leads to its card: %s, %s" % [book.tab, book.card])
	book.back()
	await _frames(2)
	log.list.pop_back()
	# A collectible card has its page in the album alone: a tap leads there, and wide it does not stand beside the list.
	hud.card_note("core:deer", 2)
	await _frames(2)
	page._rows[log.list[-1].no].pressed.emit()
	await _frames(2)
	_check(book.tab == "album" and book.card == ["card", "core:deer"] and book.card_page.is_visible_in_tree() and not page.visible,
		"a card's row leads to its page in the album: %s, %s" % [book.tab, book.card])
	book.back()
	await _frames(2)
	_check(book.tab == "messages" and book.card.is_empty() and page.is_visible_in_tree(), "and «Назад» to the list")
	root.size = Vector2i(1280, 720)
	await _frames(3)
	book.go_tab("messages")
	await _frames(2)
	_check(page.is_visible_in_tree() and book.card == ["message", str(log.list[-2].no)] and book.card_box.is_visible_in_tree(),
		"wide, the page of the message under it stands beside the list: %s" % [book.card])
	page._rows[log.list[-1].no].pressed.emit()
	await _frames(2)
	_check(book.tab == "album" and book.card == ["card", "core:deer"] and book.card_page.is_visible_in_tree(), "a card's row leads to the album there too")
	book.back()
	root.size = Vector2i(360, 800)
	await _frames(3)
	book.go_tab("messages")
	await _frames(2)
	# More than the view holds, told by day after day.
	for i in 40:
		log.tell("said", "message %d" % i)
	await _frames(4)
	_check(page.list.scroll_vertical == 0 and page._laid[1][2].text == "message 39", "at the top the last told shows")
	_check(_scrolled_down(page.list) > 0, "the list scrolls")
	await _frames(2)
	var no: int = page._laid.filter(func(l: Array) -> bool: return l[2] != null and l[0] > page.list.scroll_vertical)[0][2].no
	var stands: float = page._rows[no].global_position.y
	for i in 3:
		log.tell("said", "more %d" % i)
		await _frames(5)
	_check(absf(page._rows[no].global_position.y - stands) < 1.5, "scrolled down, the rows stay under the eye: %.1f, was %.1f" % [page._rows[no].global_position.y, stands])
	book.close()
	book = hud.open_book()
	book.go_tab("messages")
	await _frames(3)
	_check(page.list.scroll_vertical == 0, "opened anew, the list is at its top")
	# A mouse does not pull: its wheel turned up there brings the search out, of a long list too.
	var turn := InputEventMouseButton.new()
	turn.button_index = MOUSE_BUTTON_WHEEL_UP
	turn.pressed = true
	turn.position = page.list.get_global_transform() * (page.list.size * 0.5)
	turn.global_position = turn.position
	root.push_input(turn)
	await _wait_ms(400)
	_check(page._search.open and page._search.visible, "the wheel turned up at the top brings the search out")
	book.close()
	log.list = log.list.filter(func(e: Dictionary) -> bool: return e.kind != "said")
	hud.toasts.clear()
	root.size = was
	await _frames(2)


## The album of collectible cards by hand (KnowledgeBook's tab «Карточки», AlbumCard, CardViewer): a card put together by
## its button, looked at on the whole screen, taken out into the bag and put into the album again from there.
func _album_by_hand(main: Node) -> void:
	var hud = main.hud
	var mine = main.host.player.album
	var id: String = Cards.ALL[0].id
	# Only what is put in here is in the album and new: the world brings cards of its own (the morning's fog, a beast that
	# comes by), so its deeds are not looked for meanwhile.
	main.host.session.deeds._wait = INF
	mine.from_dict({})
	main.character.album.from_dict({})
	mine.add_parts(id, Cards.PARTS, 1)
	var other: String = Cards.CATEGORIES[1]
	mine.add_parts(Cards.SHELVES[other][0].id, 1, 1)
	await _wait_ms(300)
	_news({"book/album/insect": "new"})
	var book: Control = hud.open_book()
	# Its tab picked while the list before it stands scrolled down, which took the game off a phone's screen (0.6.1767).
	book.show_tab("world")
	await _wait_ms(200)
	book._list.scroll_vertical = 10000
	_check(book._list.scroll_vertical > 0, "the list of articles is longer than its window")
	book.go_tab("album")
	_check(book._list.scroll_vertical == 0 and book._album.visible, "the album opens over a list scrolled down")
	await _wait_ms(400)
	# The list whose place the album has taken is as large as the window lets it, turned too.
	book._list.resized.emit()
	var shelves = book._album._shelves
	var newer := Dot.of(shelves._buttons["insect"], false)
	_check(newer != null and newer.lit == "new" and NewsMarks.under("book").is_empty(),
		"a shelf new in this build is lit the first time the album shows")
	_news({})
	var dotted := func() -> Array: return shelves._buttons.keys().filter(func(k: String) -> bool: return not Dot.shown(shelves._buttons[k]).is_empty())
	_check(dotted.call() == [other], "a new card on another shelf: its shelf has a dot: %s" % [dotted.call()])
	shelves.pick(other)
	await _wait_ms(400)
	shelves.pick(Cards.get_record(id).category)
	_check(dotted.call().is_empty(), "both new cards were in sight, no shelf has a dot: %s" % [dotted.call()])
	# Were the cards wider with no bar beside them, they would be taller and bring it back, over and over in one frame.
	var laid := []
	for mode in [ScrollContainer.SCROLL_MODE_SHOW_ALWAYS, ScrollContainer.SCROLL_MODE_SHOW_NEVER]:
		book._album.list.vertical_scroll_mode = mode
		await _frames(3)
		laid.append([book._album._wide, book._album._field.custom_minimum_size.y])
	book._album.list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_check(laid[0] == laid[1] and laid[0][0] > 0.0, "the album's cards are as large with the list's bar as without: %s" % [laid])
	book.open_card("card", id)
	await _frames(2)
	var page: Control = book.card_page
	page._make.pressed.emit()
	await _frames(2)
	_check(mine.count(id, 0) == 1 and mine.parts(id) == 0 and main.character.album.count(id, 0) == 1 and page.grade == 0,
		"the button of a card's page puts its parts together and shows the card: %s" % [main.character.album.of(id)])
	var show: Control = hud.card_window
	_check(show != null and show.visible and show._making != null and show._making.going(), "and how it is put together, on the whole screen")
	if show != null:
		# Its first moments, held one by one: the rays behind the card are hardly a pixel long yet.
		var from := _errors.engine.size()
		show._making.set_process(false)
		for ms in 16:
			show._making._t = 0.001 * ms
			show._making._behind.paint()
			await _frames(1)
		show._making.set_process(true)
		var torn := Array(_errors.engine.slice(from)).filter(func(said: String) -> bool: return said.contains("polygon"))
		_check(torn.is_empty(), "the engine draws how it begins without an error: %s" % [torn])
		# A tap acts with the very next frame, were it the shortest the engine counts.
		show._making.hurry()
		show._making._process(1e-6)
		show._making.hurry()
		show.stage._process(1e-6)
		_check(not show._making.going() and show.stage.face.grade == 0, "two taps bring that to its end")
		await _frames(2)
		_check(page.stage.modulate.a == 0.0 and await _flies_to(show, Kit.place_of(page.stage)) and page.stage.modulate.a == 1.0,
			"put away it flies to its place on the page, empty till then")
		_check(await _is_freed(show), "and is gone once its last sparks are out")
	await _frames(2)
	page.looked.emit(id, 0)
	await _frames(2)
	var whole: Control = hud.card_window
	_check(whole != null and whole.visible and whole.stage.size.y > root.size.y / root.content_scale_factor * 0.4,
		"a tap on it shows it on the whole screen")
	if whole != null:
		whole.close()
		whole.close()
		_check(hud.card_window == null and whole.landed and _lies_in(whole, Kit.place_of(page.stage)) and page.stage.modulate.a == 1.0,
			"put away twice it is in its place at once")
	# With no place in sight it goes off into the light; a show broken off in the middle leaves the screen free at once.
	for made: int in [0, 1]:
		var lost: Control = hud.show_card(id, 0, made)
		var came := [false]
		lost.closed.connect(func() -> void: came[0] = lost.landed)
		await _frames(2)
		lost.close()
		_check(lost.leaving() and (hud.card_window == null) == (made > 0), "a card with no place to go to is put away, %d made" % made)
		_check(await _is_freed(lost) and hud.card_window == null and not came[0], "and comes nowhere, %d made" % made)
	page._take.pressed.emit()
	await _frames(2)
	book.close()
	await _wait_ms(300)
	var bag = main.character.inventory
	var at: int = bag.slots.find_custom(func(s: Variant) -> bool: return s != null and CardThings.is_card(s[0]))
	_check(hud.card_window == null and at >= 0 and CardThings.read(Inventory.text_of(bag.slots[at])) == [id, 0]
		and mine.count(id, 0) == 0, "taken out of the album it is a thing in the bag: %s" % [bag.slots[at] if at >= 0 else null])
	if not hud.bag.visible:
		hud.toggle_bag()
	hud.bag.show_tab("bag")
	await _frames(3)
	hud.bag._book(at, -1)
	var seen: Control = hud.card_window
	var cell := Kit.place_of(hud.bag.slots[at])
	_check(seen != null and cell.has_area() and seen.home.call() == cell, "a card of the bag goes back to its cell: %s" % cell)
	hud.close_windows()
	_check(hud.card_window == null and seen != null and not seen.visible and not seen.landed and Kit.place_of(hud.bag.slots[at]) == Rect2(),
		"every window closed, it is gone at once")
	await _card_over_going_world(main, id)
	hud.toggle_bag()
	hud.bag.show_tab("bag")
	await _frames(3)
	hud.bag.let_go()
	hud.bag.tap_slot(at)
	hud.bag._use.pressed.emit()
	await _wait_ms(300)
	_check(mine.count(id, 0) == 1 and bag.count(CardThings.item()) == 0, "and the bag's button puts it into the album again")
	hud.toggle_bag()
	mine.from_dict({})
	main.host.session.deeds._wait = 0.0
	await _frames(2)


## A thing of a collection by hand (FindShows, Gathering, ThingMenu, InventoryWindow): got for the first time it comes as its
## card over the whole screen, whatever the fingers held, and flies into the bag; one more is only told of. In a case a tap on
## it opens its card, and the card of what can be done with the case takes it off.
func _finds_by_hand(main: Node) -> void:
	const BEETLE := "animals:stag_beetle"
	var hud = main.hud
	var who = main.host.player
	for shop in [main.host.workshop, main.workshop]:
		shop.knowledge.seen.erase(BEETLE)
		shop.knowledge.records.erase(BEETLE)
	who.inventory.remove(BEETLE, 99)
	await _wait_ms(200)
	var get_one := func(size: int) -> void:
		who.give(BEETLE, 1, 0, Inventory.NORMAL, "%d|" % size)
	hud.finds.on = true
	var finger := InputEventScreenTouch.new()
	finger.pressed = true
	hud.stick.take(finger, Vector2.ZERO)
	get_one.call(Specimens.least(BEETLE, 3))
	await _until(func() -> bool: return hud.card_window != null, 5000)
	var show: Control = hud.card_window
	_check(show != null and show._made == 1 and show._grade == 3 and show._told == Specimens.told(BEETLE, Specimens.least(BEETLE, 3)),
		"a thing of a collection got for the first time comes as its card")
	if show == null:
		hud.finds.on = false
		return
	_check(paused and not hud.stick.held() and hud.stick_value() == Vector2.ZERO, "the world waits, and the stick is let go of")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	var t: float = show._making._t
	show._age = 0.1
	show._gui_input(press)
	_check(show._making._t == t, "a press as it comes does nothing")
	show._age = 5.0
	show._gui_input(press)
	_check(show._making._t > t, "a later one hurries it")
	show._making.hurry()
	await _until(func() -> bool: return not show._making.going(), 5000)
	_check(await _flies_to(show, hud.place_in_bag(BEETLE)), "put away it flies into the bag")
	_check(await _is_freed(show) and not paused, "and the world goes on")
	get_one.call(Specimens.least(BEETLE, 1))
	await _wait_ms(900)
	_check(hud.card_window == null and who.inventory.count(BEETLE) == 2, "a poorer one is only told of")
	hud.finds.on = false
	# In the bag its name leads to its page in the book, its menu opens its card.
	hud.toggle_bag()
	await _frames(2)
	var i := Specimens.finest(main.character.inventory.slots, BEETLE)
	hud.bag.tap_slot(i)
	await _frames(2)
	await _tap(hud.bag._link.picture)
	_check(hud.card_window == null and hud.book_open() and hud.book_window.card == ["item", BEETLE],
		"its name in the bag opens its page in the book: %s" % [hud.book_window.card if hud.book_open() else []])
	if hud.book_open():
		hud.book_window.close()
	hud.bag._book(i, -1)
	_check(hud.card_window != null and hud.card_window._grade == 3, "the row of its menu opens its card")
	if hud.card_window != null:
		show = hud.card_window
		show.close(true)
		await _is_freed(show)
	hud.toggle_bag()
	await _frames(2)
	# Into a case on a wall, looked at there and taken off again.
	var placed = main.host.session.placed
	var at: Vector3i = main.controls.feet() + Vector3i(1, 0, -1)
	placed.put("animals:insect_case", at, {"turn": 0})
	await _wait_ms(300)
	var case_there: Dictionary = main.placed.at(at)
	main.controls.hands[main.controls.active] = BEETLE
	await _wait_ms(100)
	_check(not case_there.is_empty() and main.gathering.act_of({"prop": case_there, "pin": -1})[1] == "[pin_insect_n2]"
		and main.gathering.gather({"prop": case_there, "pin": -1}), "a tap with it in the hand pins it")
	await _wait_ms(200)
	case_there = main.placed.at(at)
	main.controls.hands[main.controls.active] = ""
	var spot: Dictionary = main.gathering.target_at(main.view.screen_of(main.props.pin_point(case_there, 0)))
	_check(is_same(spot.get("prop"), case_there) and spot.get("pin", -1) == 0 and main.gathering.act_of(spot)[1] == "[look_at_the_card]",
		"a finger on it points at it: %s" % [spot.get("pin")])
	_check(main.gathering.gather({"prop": case_there, "pin": 0}) and hud.card_window != null and hud.card_window._grade == 3,
		"a tap with an empty hand opens its card")
	if hud.card_window != null:
		_check(await _flies_to(hud.card_window, hud.card_window.home.call()), "which flies back to the wall")
	hud.show_thing({"prop": case_there, "pin": 0, "at": main.placed.center(case_there)}, Vector2(root.size) * 0.5)
	await _frames(2)
	var card: Control = hud.thing
	_check(card.visible and _rows_of(card).has("off"), "the case's menu can take it off: %s" % [_rows_of(card)])
	await _pick_row(card, "off")
	await _wait_ms(400)
	_check(main.placed.at(at).top[0] == "" and who.inventory.count(BEETLE) == 2, "and does: %s" % [main.placed.at(at).top])
	placed.take_away(placed.at(at))
	who.inventory.remove(BEETLE, 99)
	await _frames(2)


## A card looked at while the world goes on, as a server's does: once the blur is whole the world is not drawn
## (Hud.card_covers); the card on its way off, it is drawn again.
func _card_over_going_world(main: Node, id: String) -> void:
	var hud = main.hud
	var port: SubViewport = main.view.viewport
	var card: Control = hud.show_card(id, 0)
	main.get_tree().paused = false
	await _frames(2)
	_check(port.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE and not hud.card_covers(),
		"the world that goes on is drawn while it blurs behind a card")
	await _until(func() -> bool: return hud.card_covers(), 5000)
	await _frames(3)
	_check(hud.card_covers() and not main.get_tree().paused and port.render_target_update_mode == SubViewport.UPDATE_DISABLED,
		"and stands still behind it, the world going on: mode %d" % port.render_target_update_mode)
	card.close()
	await _frames(2)
	_check(card.leaving() and port.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE, "the card on its way off, the world is drawn again")
	_check(await _is_freed(card) and hud.card_window == null, "and it is gone")



## Puts the card of viewer `show` away: is it on its way till it comes to `place`, a rectangle of the canvas?
func _flies_to(show: Control, place: Rect2) -> bool:
	var hud: Control = show.get_parent()
	var came := [false]
	show.closed.connect(func() -> void: came[0] = show.landed and _lies_in(show, place))
	show.close()
	if not show.leaving() or hud.card_window != show:
		return false
	await _until(func() -> bool: return hud.card_window == null, 10000)
	return came[0]


## Does the card of viewer `show` lie in the middle of `place`, as large as fits it?
func _lies_in(show: Control, place: Rect2) -> bool:
	var at: Rect2 = show.stage.get_global_transform() * Rect2(Vector2.ZERO, show.stage.size)
	var share := at.size / place.size
	return at.get_center().distance_to(place.get_center()) < 1.0 and absf(maxf(share.x, share.y) - 1.0) < 0.03


## Waits till node `n` is freed; whether it is.
func _is_freed(n: Node) -> bool:
	var it := n.get_instance_id()
	await _until(func() -> bool: return not is_instance_id_valid(it), 10000)
	return not is_instance_id_valid(it)


## A collectible card on a wall: a tap shows it on the whole screen, and put away it flies back to where it hangs.
func _card_on_wall(main: Node) -> void:
	var at := Vector3i((main.player.position / main.CELL).floor()) + Vector3i(0, 0, -2)
	for y in 2:
		main.world.set_cell(at.x, at.y + y, at.z - 1, Mat.STONE)
		main.world.set_cell(at.x, at.y + y, at.z, Mat.AIR)
	main.session.placed.put(CardThings.item(), at, {"turn": 0, "text": CardThings.text_of(Cards.ALL[0].id, 1)})
	await _frames(3)
	var hung: Dictionary = main.placed.at(at)
	_check(not hung.is_empty() and main.gathering.gather({"prop": hung}), "a card on a wall is looked at")
	var show: Control = main.hud.card_window
	if show != null:
		await _frames(2)
		var place: Rect2 = show.home.call()
		_check(place.has_point(main.view.screen_of((Vector3(at) + Vector3(0.5, 0.5, 0.1)) * main.CELL)) and await _flies_to(show, place),
			"put away it flies back to where it hangs: %s" % place)
	main.session.placed.take_away(main.session.placed.at(at))
	await _frames(2)


## A button's hint on a touch screen (queue 2м item 6): a finger held still shows the hint over
## the button and its lift presses nothing; a short tap presses as before; a button that turns
## the camera while held shows none. The touches go through the viewport as a phone gives them:
## the emulated click first, then the touch.
func _tip_by_hold(main: Node) -> void:
	root.size = Vector2i(920, 1600)
	main.controls.set_touch(true)
	main.hud.touch = true
	if main.hud.bag.visible:
		main.hud.toggle_bag()
	await _frames(3)
	var tips: Control = main.find_child("ButtonTips", true, false)
	var meter: Button = main.hud._bag_meter
	var press := func(b: Control, down: bool) -> void:
		var at: Vector2 = b.get_global_transform_with_canvas() * (b.size * 0.5)
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		m.pressed = down
		m.device = InputEvent.DEVICE_ID_EMULATION
		m.position = at
		m.global_position = at
		var t := InputEventScreenTouch.new()
		t.pressed = down
		t.position = at
		b.get_viewport().push_input(m)
		b.get_viewport().push_input(t)
	var hint := func() -> String:
		return tips._label.text if tips._panel.visible else ""
	press.call(meter, true)
	await _wait_ms(700)
	_check(Lang.t(hint.call()) != "" and tips._panel.get_global_rect().end.y <= meter.get_global_rect().position.y + 1,
		"a finger held on the bag's tab shows its hint over it")
	press.call(meter, false)
	await _frames(2)
	_check(not main.hud.bag.visible and hint.call() != "", "the lift after the hint opens nothing and leaves it to be read")
	var stay: int = tips._stay_ms(Lang.t(hint.call()))
	await _wait_ms(stay / 2)
	_check(hint.call() != "", "the hint stays for a while (%d ms)" % stay)
	await _wait_ms(1000)
	_check(hint.call() == "", "and goes by itself")
	_check(tips._stay_ms("Bag") >= tips.STAY_MS and tips._stay_ms("Bag") < tips._stay_ms("a hint of several words") and tips._stay_ms("a".repeat(900)) == tips.STAY_MOST_MS,
		"a longer hint stays longer, up to a limit")
	press.call(meter, true)
	await _wait_ms(700)
	press.call(meter, false)
	await _frames(2)
	_check(hint.call() != "", "held again, the hint is back")
	meter.visible = false
	await _frames(2)
	_check(hint.call() == "", "it goes with its button")
	meter.visible = true
	await _frames(2)
	press.call(meter, true)
	await _wait_ms(700)
	press.call(meter, false)
	await _frames(2)
	_check(hint.call() != "", "and is back once more")
	press.call(meter, true)
	await _frames(2)
	_check(hint.call() == "", "the next touch hides it at once")
	press.call(meter, false)
	await _frames(2)
	_check(main.hud.bag.visible and hint.call() == "", "a short tap opens the bag as before")
	main.hud.toggle_bag()
	await _frames(2)
	var turns: Array = main.hud.find_children("*", "BaseButton", true, false).filter(
		func(b: BaseButton) -> bool: return b.is_visible_in_tree() and not b.button_down.get_connections().is_empty())
	if not turns.is_empty():
		press.call(turns[0], true)
		await _wait_ms(700)
		_check(hint.call() == "", "a button held for its own work shows no hint")
		press.call(turns[0], false)
		await _frames(2)
	main.controls.set_touch(false)
	main.hud.touch = false


## The lists the slots of the character open when held (SlotList; the owner's asks 2026-12-23 and 24), by a finger on a phone
## held upright: a hand of the hotbar its tools and weapons (HandTools), a slot of the body on the tab «Персонаж» the things
## of the bag for it (WearList). The finger slides to a row, lit under it, and lets go to take it; let go on the cell, the
## list stays for a tap; a press elsewhere, a tap on the cell and the window closed close it. The tab does not scroll
## under the finger that slides over the list.
func _slot_lists(main: Node) -> void:
	var hud = main.hud
	var bag = hud.bag
	var was: Vector2i = root.size
	var turns: bool = main.view.turning
	main.view.turning = true
	root.size = Vector2i(1200, 2608)
	main.controls.set_touch(true)
	hud.touch = true
	if bag.visible:
		hud.toggle_bag()
	var given = main.host.player.inventory
	var kept: Dictionary = given.to_dict()
	var hands: Array = main.controls.hands.duplicate()
	given.strip()
	given.put_on(Inventory.stack("tools:linen_shirt", 1))
	await _in_bag(main, {0: ["tools:stone_axe", 1], 1: ["tools:iron_axe", 1], 2: ["tools:bronze_spear", 1], 3: ["tools:wooden_bow", 1],
		4: ["animals:wool_sweater", 1], 5: ["tools:fur_coat", 1], 6: ["tools:linen_shirt", 1], 7: ["tools:leather_hat", 1],
		8: ["tools:canvas_backpack", 1], 9: ["tools:leather_bag", 1]})
	main.controls.put_in_hand("tools:iron_axe", 0, false)
	await _frames(5)
	var middle := func(c: Control) -> Vector2: return c.get_global_transform_with_canvas() * (c.size * 0.5)
	var slide := func(to: Vector2) -> void:
		var d := InputEventScreenDrag.new()
		d.position = to
		Input.parse_input_event(d)
	var row_of := func(list, value: Callable) -> Control:
		for r: Array in list.rows:
			if value.call(r[1]):
				return r[0]
		return null
	# A hand of the hotbar.
	var tools = hud.hand_tools
	var hand: Control = hud._hand_left
	_touch(middle.call(hand), true)
	await _until(tools.is_open)
	await _frames(2)
	_check(tools.is_open() and tools.list._sections.size() == 2, "a hand held opens its list, the tools and the weapons apart")
	if tools.is_open():
		var screen := Rect2(Vector2.ZERO, hud.size).grow(1)
		_check(screen.encloses(Rect2(tools.list.position, tools.list.size * tools.list.scale)) and not tools.list.has(hand.get_global_rect().get_center()),
			"the list stands on the screen and off the hand: %s in %s" % [tools.list.get_rect(), hud.size])
		var spear: Control = row_of.call(tools.list, func(v: Variant) -> bool: return v == "tools:bronze_spear")
		slide.call(middle.call(spear))
		await _frames(2)
		_check(tools.list.lit >= 0 and tools.list.rows[tools.list.lit][0] == spear, "the row under the finger is lit")
		_touch(middle.call(spear), false)
		await _frames(2)
	_check(not tools.is_open() and main.controls.hands[0] == "tools:bronze_spear", "let go on the spear, the hand holds it: %s" % [main.controls.hands])
	# A slot of the body; the slots are lit while the lists are new, and dots lead to them.
	_news({"figure/slots": "new"})
	hud.paint_news()
	_check(Dot.shown(hud._bag_button) == ["new"], "the bag's button has a dot for the new lists: %s" % [Dot.shown(hud._bag_button)])
	hud.toggle_bag()
	await _frames(2)
	_check(Dot.shown(bag._person_tab) == ["new"], "and so has the tab «Персонаж»: %s" % [Dot.shown(bag._person_tab)])
	bag.show_tab("person")
	await _frames(5)
	var wear = bag.wear
	var body: Control = bag.person.cell("body")
	_check(Dot.lit_in(body) == "new" and Dot.lit_in(bag.person.cell("hand1")) == "new", "the figure's slots are lit")
	bag.show_tab("bag")
	await _frames(2)
	bag.show_tab("person")
	await _frames(5)
	_check(Dot.lit_in(body) == "" and Dot.shown(bag._person_tab).is_empty(), "seen once the tab is left, they are lit no more")
	_news({})
	var gear := func() -> String: return main.character.inventory.gear.get("body", "")
	_touch(middle.call(body), true)
	await _until(wear.is_open)
	await _frames(2)
	_check(wear.is_open() and wear.list.rows.size() == 4 and bag._worn == "body",
		"the body's slot held is chosen and lists the coat, the sweater, the shirt worn (once) and «Снять»: %s" % [wear.list.rows if wear.is_open() else []])
	if wear.is_open():
		var at: float = bag._person_scroll.scroll_vertical
		var coat: Control = row_of.call(wear.list, func(v: Variant) -> bool: return v is Array and v[0] == "tools:fur_coat")
		slide.call(middle.call(coat) + Vector2(0, 300))
		await _frames(2)
		slide.call(middle.call(coat))
		await _frames(2)
		_check(bag._person_scroll.scroll_vertical == at and wear.list.rows[wear.list.lit][0] == coat, "the tab stands still under the finger on the list")
		_touch(middle.call(coat), false)
		await _until(func() -> bool: return gear.call() == "tools:fur_coat")
	_check(not wear.is_open() and gear.call() == "tools:fur_coat", "let go on the coat, it is worn: %s" % [gear.call()])
	_check(main.character.inventory.count("tools:linen_shirt") == 2, "the shirt it takes the place of lies in the bag")
	# Let go on the slot, the list stays for a tap: «Снять».
	await _frames(3)
	_touch(middle.call(body), true)
	await _until(wear.is_open)
	await _frames(2)
	_touch(middle.call(body), false)
	await _frames(2)
	_check(wear.is_open() and gear.call() == "tools:fur_coat", "let go on the slot, the list stays open and nothing changes")
	if wear.is_open():
		var off: Vector2 = middle.call(wear.list.rows[-1][0])
		_touch(off, true)
		await _frames(2)
		_touch(off, false)
		await _until(func() -> bool: return gear.call() == "")
	_check(not wear.is_open() and gear.call() == "", "a tap on «Снять» takes the coat off")
	# A tap on the slot with its list open, and a press elsewhere, only close it.
	for elsewhere in [false, true]:
		await _frames(3)
		wear.open_by(body, "body")
		await _frames(2)
		var to: Vector2 = middle.call(bag.person.effects) if elsewhere else middle.call(body)
		_touch(to, true)
		await _frames(2)
		_touch(to, false)
		await _frames(2)
		_check(not wear.is_open() and gear.call() == "", "%s closes the list and puts nothing on" % ["a press elsewhere" if elsewhere else "a tap on the slot"])
	# Nothing for the neck: no list. The hand's cell on the tab opens the hand's.
	wear.open_by(bag.person.cell("neck"), "neck")
	_check(not wear.is_open(), "a slot with nothing on it and nothing for it opens no list")
	var cell: Control = bag.person.cell("hand0")
	_touch(middle.call(cell), true)
	await _until(tools.is_open)
	await _frames(2)
	_check(tools.is_open() and tools.cell == cell and not tools.list.has(cell.get_global_rect().get_center()),
		"the hand on the tab opens the same list, off its cell")
	if tools.is_open():
		var axe: Control = row_of.call(tools.list, func(v: Variant) -> bool: return v == "tools:iron_axe")
		slide.call(middle.call(axe))
		await _frames(1)
		_touch(middle.call(axe), false)
		await _frames(2)
	_check(main.controls.hands[0] == "tools:iron_axe", "and puts what is picked in that hand: %s" % [main.controls.hands])
	# Every list at the default size and at the largest ones, the phone upright and on its side.
	for size: int in [2, 3, 4]:
		main.settings.set_value("ui_size", size)
		for px: Vector2i in [Vector2i(1200, 2608), Vector2i(2608, 1200)]:
			root.size = px
			await _frames(3)
			for h in 2:
				await _list_clear(tools, bag.person.cell("hand%d" % h), h, "size %d at %s" % [size, px])
			for k: String in ["body", "head", "back"]:
				await _list_clear(wear, bag.person.cell(k), k, "size %d at %s" % [size, px])
	main.settings.set_value("ui_size", 2)
	root.size = Vector2i(1200, 2608)
	await _frames(3)
	wear.open_by(body, "body")
	await _frames(2)
	bag.close()
	await _frames(2)
	_check(not wear.is_open(), "the window closed takes its list with it")
	main.controls.set_touch(false)
	hud.touch = false
	main.view.turning = turns
	root.size = was
	given.from_dict(kept)
	given.changed.emit()
	for h in 2:
		main.controls.put_in_hand(hands[h], h, false)
	await _until(func() -> bool: return main.character.inventory.slots == given.slots)
	await _frames(3)


## The list `lists` (SlotList) opens by `cell` for `key` stands whole on the screen and off the cell, its rows' names not
## cut.
func _list_clear(lists, cell: Control, key: Variant, at: String) -> void:
	lists.open_by(cell, key)
	await _frames(2)
	_check(lists.is_open(), "%s opens a list, %s" % [key, at])
	if not lists.is_open():
		return
	var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(1.0)
	var by := cell.get_global_rect().grow(-1.0)
	for section: Dictionary in lists.list._sections:
		var frame: Rect2 = section.frame.get_global_rect()
		_check(not section.frame.visible or screen.encloses(frame) and not frame.intersects(by),
			"the list of %s whole on the screen and off its cell, %s: %s by %s" % [key, at, frame, by])
	for row: Array in lists.list.rows:
		_check(row[0].size.x + 0.5 >= row[0].get_combined_minimum_size().x, "the row %s has room for its words, %s" % [row[1], at])
	lists.close()
	await _frames(1)


## The outfits (decision 439), by a finger on a phone held upright: the hanger over the figure remembers what is worn under
## a name, its list puts an outfit on, the panel at the window's foot tells of it, renames and forgets it, the window as
## large as before; the bag's button held opens the list with the bag shut, a tap on it still opens the bag.
func _outfits(main: Node) -> void:
	var hud = main.hud
	var bag = hud.bag
	var was: Vector2i = root.size
	var turns: bool = main.view.turning
	main.view.turning = true
	root.size = Vector2i(1200, 2608)
	main.controls.set_touch(true)
	hud.touch = true
	if bag.visible:
		hud.toggle_bag()
	var who = main.host.player
	var given = who.inventory
	var kept: Dictionary = given.to_dict()
	var had: Array = who.outfits
	who.outfits = []
	given.strip()
	given.put_on(Inventory.stack("tools:linen_shirt", 1))
	await _in_bag(main, {0: ["tools:fur_coat", 1], 1: ["tools:fur_hat", 1]})
	var me = main.character
	await _until(func() -> bool: return me.outfits.is_empty() and me.inventory.gear == {"body": "tools:linen_shirt"})
	var middle := func(c: Control) -> Vector2: return c.get_global_transform_with_canvas() * (c.size * 0.5)
	var hold := func() -> void:
		_touch(middle.call(hud._bag_button), true)
		await _until(hud.outfits.is_open, hud.outfits.HOLD_MS + 600)
		await _frames(2)
		_touch(middle.call(hud._bag_button), false)
		await _frames(2)
	await hold.call()
	_check(not hud.outfits.is_open(), "with no outfit the bag's button has no list")
	if bag.visible:
		hud.toggle_bag()
	_news({"figure/outfits": "new"})
	hud.toggle_bag()
	bag.show_tab("person")
	await _frames(5)
	var hanger: Button = bag.person.hanger
	_check(Dot.lit_in(hanger) == "new", "the hanger has a dot while it is new")
	var sizes := func() -> Array: return [bag.panel.size, bag._bottom.size]
	var before: Array = sizes.call()
	await _finger_tap(hanger)
	_check(bag.outfits.is_open() and bag.outfits.list.rows.size() == 1 and Dot.lit_in(hanger) == "", "its list has only the row that remembers, and the dot is out")
	if bag.outfits.is_open():
		await _finger_tap(bag.outfits.list.rows[0][0])
	var asked = hud.sign_window
	_check(asked != null, "which asks for a name and a picture")
	if asked != null:
		asked.field.text = "Shirt"
		asked.save()
	await _until(func() -> bool: return me.outfits.size() == 1 and bag.person.outfit() == 0)
	_check(me.outfits.size() == 1 and me.outfits[0].name == "Shirt" and bag.person.outfit() == 0 and bag._outfit.is_visible_in_tree() and bag._outfit.keep.disabled,
		"it is remembered, and the panel tells of it: %s, %s" % [me.outfits, bag._told])
	_check(sizes.call() == before, "the window stays as large: %s, %s" % [sizes.call(), before])
	# Other clothes: the panel can remember them in its place; a second outfit; the first one put on again.
	given.strip()
	given.put_on(Inventory.stack("tools:fur_coat", 1))
	given.changed.emit()
	await _until(func() -> bool: return not bag._outfit.keep.disabled)
	_check(not bag._outfit.keep.disabled, "with other clothes on it offers to remember them")
	main.net.request(Protocol.OUTFIT_SAVE, [1, "", "snow", true])
	await _until(func() -> bool: return me.outfits.size() == 2)
	await _in_bag(main, {0: ["tools:linen_shirt", 1]})
	await _finger_tap(hanger)
	_check(bag.outfits.is_open() and bag.outfits.list.rows.size() == 3, "two outfits and the row that remembers")
	if bag.outfits.is_open():
		await _finger_tap(bag.outfits.list.rows[0][0])
	await _until(func() -> bool: return me.inventory.gear.get("body", "") == "tools:linen_shirt")
	_check(me.inventory.gear == {"body": "tools:linen_shirt"} and me.inventory.count("tools:fur_coat") == 1 and not bag.outfits.is_open(),
		"a tap on the shirt's changes the coat for it: %s" % [me.inventory.gear])
	_check(sizes.call() == before, "the window is as large still: %s, %s" % [sizes.call(), before])
	# A thing that is nowhere is faint in the panel, and a message names it.
	who.outfits[0].gear["feet"] = ["tools:fur_boots", ""]
	given.changed.emit()
	await _until(func() -> bool: return me.outfits[0].gear.size() == 2)
	bag.refresh()
	_check(bag._outfit.things.get_child(1).fade < 1.0 and bag._outfit.things.get_child(0).fade == 1.0, "what is nowhere is faint")
	_check(sizes.call() == before, "nor does what is missing make it larger: %s, %s" % [sizes.call(), before])
	# Forgotten by two taps.
	await _finger_tap(bag._outfit.forget)
	_check(me.outfits.size() == 2, "one tap on the bin only asks")
	await _finger_tap(bag._outfit.forget)
	await _until(func() -> bool: return me.outfits.size() == 1)
	_check(me.outfits.size() == 1 and me.outfits[0].pic == "snow" and bag._told == "", "the second forgets it")
	# The most of them, long names, at every size of the interface.
	who.outfits = []
	for pic: String in ["snow", "sun", "shield", "rain", "star", "moon"]:
		who.outfits.append({"name": "WWWWWWWWWWWWWWWW", "pic": pic, "gear": {"body": ["tools:fur_coat", ""], "legs": ["tools:fur_boots", ""]}})
	given.changed.emit()
	await _until(func() -> bool: return me.outfits.size() == 6)
	for size: int in [2, 3, 4]:
		main.settings.set_value("ui_size", size)
		for px: Vector2i in [Vector2i(1200, 2608), Vector2i(2608, 1200)]:
			root.size = px
			await _frames(3)
			await _list_clear(bag.outfits, hanger, 0, "size %d at %s" % [size, px])
	main.settings.set_value("ui_size", 2)
	root.size = Vector2i(1200, 2608)
	await _frames(3)
	# The bag's button held: the list alone, a tap on a row, then a plain tap.
	hud.toggle_bag()
	await _frames(2)
	await hold.call()
	_check(hud.outfits.is_open() and hud.outfits.list.rows.size() == 6 and not hud.bag_open(), "the bag's button held opens the list, not the bag")
	if hud.outfits.is_open():
		await _finger_tap(hud.outfits.list.rows[0][0])
	await _until(func() -> bool: return me.inventory.gear.get("body", "") == "tools:fur_coat")
	_check(me.inventory.gear.get("body", "") == "tools:fur_coat" and not hud.outfits.is_open() and not hud.bag_open(), "a row of it puts the outfit on")
	await _finger_tap(hud._bag_button)
	_check(hud.bag_open(), "and a tap on the button opens the bag as ever")
	if bag.visible:
		hud.toggle_bag()
	_news({})
	main.controls.set_touch(false)
	hud.touch = false
	main.view.turning = turns
	root.size = was
	who.outfits = had
	given.from_dict(kept)
	given.changed.emit()
	await _until(func() -> bool: return main.character.inventory.slots == given.slots)
	await _frames(3)


## What a tap on the tab «Персонаж» tells in the panel at the window's foot (PersonHints), by a finger on a phone held
## upright: a skill's bar and a state's chip, in the room a thing has there, the window as large as before. The next tap
## lets it go, two open its page in «Книга знаний» and take «?» off its name; a finger held shows the hint and picks
## nothing. A state that passed, a slot of the figure chosen and the tab left end it. The strips are lit while it is new.
func _person_told(main: Node) -> void:
	var hud = main.hud
	var bag = hud.bag
	var was: Vector2i = root.size
	var turns: bool = main.view.turning
	main.view.turning = true
	root.size = Vector2i(1200, 2608)
	main.controls.set_touch(true)
	hud.touch = true
	if bag.visible:
		hud.toggle_bag()
	var who = main.host.player
	var vitals: Dictionary = who.vitals.to_dict()
	var skills: Dictionary = who.skills.to_dict()
	var chop := Skills.of_role("chop")
	who.skills.from_dict({"points": {chop.id: Skills.need(chop, 3) + 0.1}})
	who.vitals.satiety = 10.0
	who.vitals.water = 100.0
	who.vitals.vigor = 0.25
	who.vitals.vigor_time = 90.0
	var marks := _no_card_opened(main)
	_news({"figure/hints": "new"})
	hud.toggle_bag()
	bag.show_tab("person")
	var person = bag.person
	await _until(func() -> bool: return person.effects.chip("food") != null and person.effects.chip("vigor") != null and main.character.skills.level(chop.id) == 3)
	await _frames(5)
	var lit := func() -> Array: return person._strips.map(func(s: Control) -> String: return s.get_meta("news", ""))
	_check(lit.call() == ["new", "new", "new", "new"], "the strips over the state and the skills are lit while their hints are new: %s" % [lit.call()])
	bag.show_tab("bag")
	await _frames(2)
	bag.show_tab("person")
	await _frames(5)
	_check(lit.call() == ["", "", "", ""], "and no more once the tab was left: %s" % [lit.call()])
	_news({})
	var bar: Control = person._bars[Skills.ALL.find_custom(func(s: Dictionary) -> bool: return s.id == chop.id)]
	var sizes := func() -> Array: return [bag.panel.size, bag._bottom.size]
	var before: Array = sizes.call()
	var card := func() -> Array: return hud.book_window.card if hud.book_open() else []
	# A skill: its name, level and numbers, no buttons.
	await _finger_tap(bar)
	_check(bag._told == person.SKILL + chop.id and person.told == bag._told and bag._info.text == Lang.t(chop.title) and bag._aside.is_visible_in_tree() \
			and bag._aside.text.begins_with(Lang.f("[level_of]", [3, chop.levels])), "a tap on a skill's bar tells of it: %s, %s, %s" % [bag._told, bag._info.text, bag._aside.text])
	_check(bag._facts.is_visible_in_tree() and bag._state_words.is_visible_in_tree() and not bag._actions.visible and sizes.call() == before,
		"its numbers and words in the room of the buttons, the window as it was: %s, %s" % [sizes.call(), before])
	_check(bag._link._mark.is_visible_in_tree(), "«?» by the name of a page never opened")
	await _finger_tap(bar)
	_check(bag._told == "" and person.told == "" and not bag._aside.visible and bag._actions.is_visible_in_tree() and card.call().is_empty() \
			and bag._info.text == "[pick_thing_skill_state]" and sizes.call() == before, "the next tap lets it go: %s, %s" % [bag._told, bag._info.text])
	await _finger_tap(bar)
	await _tap(bag._link.picture)
	_check(card.call() == ["guide", PersonHints.SKILL_PAGE + chop.id] and marks.visited(BookMarks.page("guide", PersonHints.SKILL_PAGE + chop.id)),
		"its name opens its page in the book: %s" % [card.call()])
	hud.book_window.close()
	await _frames(2)
	_check(bag._told == person.SKILL + chop.id and not bag._link._mark.visible, "back from it the skill is still told of, with no «?»")
	# A state, its page by a tap on its name.
	var food: Control = person.effects.chip("food")
	await _finger_tap(food)
	_check(bag._told == person.STATE + "food" and Lang.t(bag._info.text) == Lang.t("[fx_hungry]") and not bag._facts.visible and not bag._aside.visible \
			and person.effects.state("food").does[0] in bag._state_words.text and sizes.call() == before, "a tap on a state's chip tells of it: %s" % bag._state_words.text)
	await _tap(bag._link.picture)
	_check(card.call() == ["guide", "core:hunger"], "its name leads to the article on it: %s" % [card.call()])
	hud.book_window.close()
	await _frames(2)
	# How long it has left runs on.
	await _finger_tap(person.effects.chip("vigor"))
	var left: String = bag._aside.text
	_check(left != "" and bag._told == person.STATE + "vigor", "a state with a time says how long: %s" % left)
	await _until(func() -> bool: return bag._aside.text != left)
	_check(bag._aside.text != left and sizes.call() == before, "and the time runs: %s, %s" % [left, bag._aside.text])
	# Held: the hint, and nothing picked.
	var tips: Control = main.find_child("ButtonTips", true, false)
	_touch(food.get_global_transform_with_canvas() * (food.size * 0.5), true)
	await _until(func() -> bool: return tips._panel.visible)
	_check(tips._panel.visible and tips._label.text == person.effects.state("food").tip, "a finger held on a chip shows its hint: %s" % tips._label.text)
	_touch(food.get_global_transform_with_canvas() * (food.size * 0.5), false)
	await _frames(3)
	_check(bag._told == person.STATE + "vigor" and tips._panel.visible, "and its lift picks nothing, the hint stays: %s" % bag._told)
	# Over: the panel is a thing's again.
	who.vitals.vigor_time = 0.0
	who.vitals.vigor = 0.0
	await _until(func() -> bool: return bag._told == "")
	_check(bag._told == "" and person.effects.chip("vigor") == null and bag._actions.visible, "a state that passed is told of no more: %s" % bag._told)
	await _finger_tap(person.effects.chip("food"))
	_check(bag._told == person.STATE + "food", "another state told of: %s" % bag._told)
	bag._tap_person("body")
	await _frames(2)
	_check(bag._told == "" and bag._worn == "body" and bag._actions.visible, "a slot of the figure chosen takes its place")
	bag.let_go()
	await _finger_tap(person.effects.chip("food"))
	_check(bag._told == person.STATE + "food" and bag._worn == "", "and it the slot's: %s, %s" % [bag._told, bag._worn])
	bag.show_tab("bag")
	await _frames(2)
	_check(bag._told == "" and bag._actions.visible and not bag._aside.visible, "the tab left forgets it")
	await _told_on_side(main, bar)
	bag.close()
	who.vitals.from_dict(vitals)
	who.skills.from_dict(skills)
	main.controls.set_touch(false)
	hud.touch = false
	main.view.turning = turns
	root.size = was
	await _until(func() -> bool: return main.character.skills.level(chop.id) == who.skills.level(chop.id))
	await _frames(3)


## A short tap of a finger on the middle of `c`.
## The rows of an open menu of a hold (HoldMenu), by id.
func _rows_of(menu) -> Array:
	return menu.list.rows.map(func(r: Array) -> String: return r[1]) if menu.is_open() else []


## Its head: [picture, name, line of facts], and the words of its rows ([""] when it is shut), and whether row `i` cannot be picked.
func _head_of(menu) -> Array:
	return menu.head() if menu.is_open() else ["", "", ""]


func _words_in(menu) -> Array:
	return menu.list.rows.map(func(r: Array) -> String: return r[0].text) if menu.is_open() else [""]


func _off_in(menu, i: int) -> bool:
	return menu.is_open() and i < menu.list.rows.size() and menu.list.rows[i][0].disabled


## Row `id` of `menu` tapped.
func _pick_row(menu, id: String) -> void:
	# Laid out first.
	await _frames(2)
	var i := _rows_of(menu).find(id)
	_check(i >= 0, "the menu has the row %s: %s" % [id, _rows_of(menu)])
	if i >= 0:
		_check(await _tap(menu.list.rows[i][0]), "and a tap reaches it")
	await _frames(2)


func _finger_tap(c: Control) -> void:
	var at := c.get_global_transform_with_canvas() * (c.size * 0.5)
	_touch(at, true)
	await _frames(1)
	_touch(at, false)
	await _frames(2)


## A finger led 160 px up from the lower part of `c`.
func _drag_up(c: Control) -> void:
	var at := c.get_global_transform_with_canvas() * (c.size * Vector2(0.5, 0.7))
	_touch(at, true)
	await _frames(1)
	for i in 8:
		var d := InputEventScreenDrag.new()
		d.position = at - Vector2(0.0, 20.0 * (i + 1))
		d.relative = Vector2(0.0, -20.0)
		Input.parse_input_event(d)
		await _frames(1)
	_touch(at - Vector2(0.0, 160.0), false)
	await _frames(3)


## The same on the phone's side, where the state and the skills scroll by the figure: a finger that scrolls them picks
## nothing, a tap on skill's bar `bar` tells of it beside them, and the phone turned with it told leaves as many words as
## there is room for now.
func _told_on_side(main: Node, bar: Control) -> void:
	var bag = main.hud.bag
	root.size = Vector2i(2608, 1200)
	await _frames(3)
	bag.show_tab("person")
	await _frames(5)
	var before: Array = [bag.panel.size, bag._bottom.size]
	var column: ScrollContainer = bag.person._side_scroll
	await _drag_up(column)
	_check(column.scroll_vertical > 0 and bag._told == "", "a finger that scrolls the skills picks none: %d, %s" % [column.scroll_vertical, bag._told])
	await _until(func() -> bool: return not bag.person._side_drag._moving)
	column.ensure_control_visible(bar)
	await _frames(2)
	await _finger_tap(bar)
	_check(bag._told.begins_with(bag.person.SKILL) and bag._facts.is_visible_in_tree() and [bag.panel.size, bag._bottom.size] == before,
		"a tap on a bar tells of it beside the figure, the window as it was: %s, %s, %s" % [bag._told, bag.panel.size, before])
	var told: String = bag._told
	var beside: String = bag._state_words.text
	var look := func() -> Array: return [bag.panel.size, bag._bottom.size, bag._state_words.text]
	root.size = Vector2i(1200, 2608)
	await _frames(5)
	var turned: Array = look.call()
	bag.refresh()
	await _frames(3)
	_check(bag._told == told and turned == look.call() and turned[2] != beside, "turned upright, the panel is as if told of there: %s, %s" % [turned, look.call()])
	# Upright too only the state and the skills scroll, wherever the window stands: the figure over them stays.
	var low: int = bag.low
	for place: int in [bag.MIDDLE, bag.OVER_BAR]:
		bag.low = place
		bag.fit()
		await _frames(3)
		column.scroll_vertical = 0
		var stands: Vector2 = bag.person._stage.global_position
		await _drag_up(bag.person._stage)
		_check(column.scroll_vertical == 0 and bag.person._stage.global_position == stands, "a finger led up the figure scrolls nothing: %d" % column.scroll_vertical)
		await _drag_up(column)
		_check(column.scroll_vertical > 0 and bag._person_scroll.scroll_vertical == 0 and bag.person._stage.global_position == stands,
			"a finger scrolls the skills under the figure, which stands still: %d, %d" % [column.scroll_vertical, bag._person_scroll.scroll_vertical])
		await _until(func() -> bool: return not bag.person._side_drag._moving)
	bag.low = low
	bag.fit()
	root.size = Vector2i(2608, 1200)
	await _frames(5)
	_check(bag._told == told and look.call() == before + [beside], "and turned back as before: %s, %s" % [look.call(), before])


## A mouse's hint naming a key goes when that key is pressed, as on a click: what the key opened may stand over the
## button, the pointer not having moved (K: the knowledge book).
func _tip_by_key(main: Node) -> void:
	var hud = main.hud
	root.size = Vector2i(1280, 720)
	await _frames(3)
	var tips: Control = main.find_child("ButtonTips", true, false)
	var m := InputEventMouseMotion.new()
	m.position = hud.book_button.get_global_rect().get_center()
	m.global_position = m.position
	Input.parse_input_event(m)
	await _wait_ms(700)
	_check(tips._panel.visible and tips._label.text == Lang.f("[knowledge_book_key]", ["K"]),
		"the pointer resting on the book's button shows its hint with the key: «%s»" % tips._label.text)
	await _key(KEY_K)
	_check(hud.book_open() and not tips._panel.visible, "the key opens the book and hides the hint")
	hud.book_window.close()
	await _frames(2)


## The marks of what is new (BookMarks): the craft tab starts them only once the world's knowledge has come, with all
## the book's rows hold. When a dot goes out (kit.md, «Dots»): a row the player saw as its list is left, not under their
## eyes; one further down keeps it till scrolled to; one whose card is opened at once; and what was seen in the book is
## seen in the craft tab.
func _book_marks(main: Node) -> void:
	var hud = main.hud
	var knows = main.workshop.knowledge
	var kept: Dictionary = knows.to_dict()
	var was: Vector2i = root.size
	_check(main.workshop.knowledge_in and hud.bag.craft._marks_started,
		"the craft tab's marks are started once the knowledge has come")
	root.size = Vector2i(600, 1304)
	await _frames(2)
	var marks := _marks_anew(main, load("res://src/client/ui/book/knowledge_book.gd").all_keys(main))
	# Many things come new at once, of two kinds.
	knows.from_dict({"seen": knows.seen.keys() + Array(Items.IDS).filter(func(id: String) -> bool:
		return Items.category(id) in ["tools", "materials"] and not Items.is_station(id)), "known": []})
	var book = hud.open_book()
	await _frames(3)
	var counted := {}
	for key: String in book.all_keys(main):
		counted[key] = true
	var lost := []
	for k: String in book.TABS:
		for id: String in book.ids_of(k):
			lost.append_array(Array(book.keys_of(k, id)).filter(func(key: String) -> bool: return not counted.has(key)))
	_check(lost.is_empty(), "a world starts with every row of the book seen, not with %s" % [lost])
	_check(not book._knows.locked().is_empty(), "the test character has recipes a skill's level short")
	var is_new := func(id: String) -> bool: return marks.any_new(book.keys_of("items", id))
	var tab: Control = book._tabs.get_child(0)
	_check(Dot.is_unread(tab) and Dot.shown(tab).is_empty(), "the tab shown has something new and no dot, being open")
	_check(Dot.shown(book._kinds._buttons[""]).is_empty(), "nor has «Все», the kind open")
	book._kinds.pick("materials")
	await _frames(2)
	_check(Dot.shown(book._kinds._buttons[""]) == ["unread"], "another kind picked, «Все» leads to what is new as the kinds do")
	var rows: Array = book._laid_of["items"].map(func(e: Array) -> String: return e[1])
	var first: Control = book._rows_of["items"][rows[0]]
	_check(is_new.call(rows[0]) and Dot.shown(first) == ["unread"] and Dot.shown(book._kinds._buttons["materials"]).is_empty() and Dot.shown(book._kinds._buttons["tools"]) == ["unread"],
		"a new row and the other kind that holds some carry a dot, the kind shown does not")
	await _wait_ms(400)
	_check(Dot.shown(first) == ["unread"], "a row's dot does not go out under the player's eyes")
	book.go_card("item", rows[1])
	_check(not is_new.call(rows[1]), "a card opened is seen at once")
	book.back()
	_check(Dot.shown(first) == ["unread"], "back from the card, the other new rows still have their dots")
	book._kinds.pick("tools")
	_check(not is_new.call(rows[0]) and is_new.call(rows[-1]), "the kind left, the rows that were on the screen are seen, those further down are not")
	_check(Dot.shown(book._kinds._buttons["materials"]) == ["unread"], "so the kind keeps its dot")
	book._kinds.pick("materials")
	# Down the list a view at a time, a look on each.
	var bar: VScrollBar = book._list.get_v_scroll_bar()
	while bar.value + bar.page < bar.max_value - 1.0:
		bar.value += bar.page * 0.8
		await _wait_ms(250)
	book.close()
	_check(not rows.any(is_new), "scrolled to its end and closed, all of the kind is seen: %s" % [rows.filter(is_new)])
	_check(book.ids_of("items").any(is_new), "what was never on the screen stays new")
	_check(is_same(hud.open_book(), book), "opened again")
	await _frames(2)
	_check(Dot.shown(book._kinds._buttons["materials"]).is_empty() and Dot.shown(book._kinds._buttons["tools"]) == ["unread"], "only a kind with something not seen has a dot then")
	marks.read_all(book.all_keys(main))
	book._mark_new()
	book._kinds.pick("materials")
	_check(book._kinds._buttons.values().all(func(b: Button) -> bool: return Dot.shown(b).is_empty()), "all seen, no kind has a dot, nor «Все»")
	book.close()
	knows.from_dict(kept)
	root.size = was
	await _frames(2)


## Letter key `code` pressed and let go, as the keyboard gives it.
func _key(code: int) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.unicode = code + 32 if down else 0
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(1)
	await _frames(1)


## «Книга знаний» from the game's screen (decision 242): its button left of the bag's and the key K; the pause menu
## has it no more. The button is lit while the book is open; a bag open under the book is not drawn and is there again
## after it. The button's dot tells of an article not read yet, not of a thing found, and the button opens that article.
func _book_beside_bag(main: Node) -> void:
	var hud = main.hud
	var button: Button = hud.book_button
	var bag = hud.bag
	var knows = main.workshop.knowledge
	var kept: Dictionary = knows.to_dict()
	var was: Vector2i = root.size
	var lit := func() -> bool: return Dot.shown(button) == ["unread"]
	var lived := func(event: String) -> void:
		var d: Dictionary = knows.to_dict()
		d.events = d.events + [event]
		main.workshop.take_knowledge(d)
	# Nothing of the book is new, and two events are still ahead.
	var d: Dictionary = kept.duplicate()
	d.events = kept.events.filter(func(e: String) -> bool: return not e in ["rain", "snow"])
	main.workshop.take_knowledge(d)
	_marks_anew(main, load("res://src/client/ui/book/knowledge_book.gd").all_keys(main))
	hud.mark_book()
	if bag.visible:
		hud.toggle_bag()
	root.size = Vector2i(600, 1304)
	await _frames(3)
	var row: Array = hud.top_row._buttons
	_check(row.find(button) == row.find(hud._bag_button) - 1 and button.get_global_rect().end.x < hud._bag_button.get_global_rect().position.x, "the book's button stands left of the bag's")
	_check(not lit.call(), "all of the book read, its button carries no dot")
	_check(await _tap(button) and hud.book_open(), "a tap on the button opens the book over the game")
	var book = hud.book_window
	_check(book.tab == "items" and book._history.is_empty() and button.modulate == UiStyle.ACCENT and not bag.visible,
		"on its first tab, the button lit")
	_check(paused, "a lone player's world stands still under the book")
	book.close()
	_check(button.modulate == Color.WHITE and not paused, "closed, the button is lit no more and the game goes on")
	# A server's world goes on under it; the pause menu's stop is the menu's to end.
	main.link.join_url = "ws://127.0.0.1:1"
	hud.open_book()
	_check(hud.book_open() and not paused, "on a server the game goes on under the book")
	hud.book_window.close()
	main.link.join_url = ""
	hud.toggle_menu()
	hud.open_book().close()
	_check(paused and hud.pause_open(), "closed over the pause menu, the pause stays")
	hud.toggle_menu()
	hud.toggle_bag()
	button.pressed.emit()
	_check(hud.book_open() and bag.visible and bag.modulate.a == 0.0, "the bag stays open under the book and is not drawn")
	hud.book_window.close()
	_check(bag.visible and bag.modulate.a == 1.0, "the book closed, the bag is there again")
	hud.toggle_bag()
	# A thing found is new in the book, the dot is of the articles alone.
	d = knows.to_dict()
	var marks := BookMarks.new(main)
	var found: Array = Array(Items.IDS).filter(func(id: String) -> bool: return not id in d.seen and marks.is_new("i:" + id))
	d.seen = d.seen + [found[0]]
	main.workshop.take_knowledge(d)
	_check(not lit.call(), "a thing found, new in the book, lights no dot on the button")
	lived.call("rain")
	_check(lit.call(), "the first rain lights it at once")
	await _key(KEY_K)
	book = hud.book_window
	_check(hud.book_open() and book.tab == "world" and book.card == ["guide", "core:rain"] and not lit.call(),
		"K opens its article, the dot is out over the open book: %s" % [book.card])
	lived.call("snow")
	_check(not lit.call(), "an event more lights none over the open book")
	await _key(KEY_K)
	_check(not hud.book_open() and lit.call(), "K closes the book: the article that came meanwhile is not read, the dot tells of it")
	button.pressed.emit()
	_check(hud.book_window.card == ["guide", "core:snow"], "and the button opens it: %s" % [hud.book_window.card])
	hud.book_window.close()
	_check(not lit.call(), "read too, the dot is out")
	lived.call("biomes:tulip_bloom")
	_check(lit.call(), "a rare phenomenon met lights it as well")
	button.pressed.emit()
	_check(hud.book_window.card == ["guide", "biomes:steppe_bloom"], "and the button opens the article of it: %s" % [hud.book_window.card])
	hud.book_window.close()
	# The bag's key over the book puts the bag in its place, open under it or not.
	hud.toggle_bag()
	await _key(KEY_K)
	await _key(KEY_I)
	_check(not hud.book_open() and bag.visible, "the bag's key over the book closes it, the bag stays")
	await _key(KEY_I)
	_check(not bag.visible, "and the next one closes the bag")
	await _key(KEY_K)
	_check(hud.book_open() and not bag.visible, "K opens the book over the game")
	await _key(KEY_I)
	_check(not hud.book_open() and bag.visible and bag.modulate.a == 1.0, "the bag's key takes the book's place")
	hud.toggle_bag()
	hud.map_view.open()
	await _key(KEY_K)
	_check(not hud.book_open() and hud.map_view.visible, "K does not put the book over the map")
	hud.map_view.close()
	hud.open_book()
	await _key(KEY_M)
	await _key(KEY_C)
	_check(hud.book_open() and not hud.map_view.visible and hud.gesture_wheel == null, "nor M the map, nor C the gestures under the book")
	hud.close_windows()
	_check(not hud.book_open() and not paused, "the book goes with the other windows")
	# The controls card gives way to a key's own work, and to the book.
	hud.open_controls()
	await _card_open(hud)
	await _card_takes(hud.cards.card)
	await _key(KEY_K)
	_check(hud.cards.card == null and hud.book_open(), "K over the controls card closes it and opens the book")
	hud.book_window.close()
	hud.toggle_bag()
	# Letters of a search are letters: they open no window and walk nobody.
	var was_touch: bool = main.controls.touch
	main.controls.set_touch(false)
	bag.show_tab("craft")
	await _frames(3)
	var search: LineEdit = bag.craft.search
	search.reveal()
	await _frames(2)
	search.grab_focus()
	search.edit()
	await _key(KEY_K)
	_check(search.text == "k" and not hud.book_open(), "K in a search is a letter: «%s»" % search.text)
	var w := InputEventKey.new()
	w.physical_keycode = KEY_W
	w.pressed = true
	Input.parse_input_event(w)
	await _frames(1)
	_check(main.controls.read_move() == Vector2.ZERO, "W typed in a search does not walk")
	search.release_focus()
	_check(main.controls.read_move() != Vector2.ZERO, "W walks again out of it")
	w = w.duplicate()
	w.pressed = false
	Input.parse_input_event(w)
	search.put_away()
	main.controls.set_touch(was_touch)
	hud.toggle_bag()
	hud.toggle_menu()
	await _key(KEY_K)
	_check(not hud.book_open() and hud.pause_open(), "K does nothing under the pause")
	hud.toggle_menu()
	main.workshop.take_knowledge(kept)
	root.size = was
	await _frames(2)


## The knowledge book stands at one size whatever it shows (the user, 2026-12-22: the tips' cards were wider, the things'
## list taller on the side): every tab and cards of each for one who knows everything, upright and on the side, and with
## the phone turned over under an open card. A card's part that asks for more than its column would widen the window.
func _book_one_size(main: Node) -> void:
	var hud = main.hud
	var knows = main.workshop.knowledge
	var kept: Dictionary = knows.to_dict()
	var was: Vector2i = root.size
	var met := {}
	for id: String in book_species():
		met[id] = Knowledge.CREATURE_FACTS
	var plants := {}
	for kind: String in Knowledge.PLANT_KINDS:
		for r: Dictionary in Content.records(kind):
			plants[r.id] = Knowledge.PLANT_FACTS
	knows.from_dict({"seen": Items.IDS, "creatures": met, "plants": plants, "events": Knowledge.EVENTS})
	# Low enough on its side for the column of the things' kinds to need its arrows.
	for px: Vector2i in [Vector2i(400, 869), Vector2i(800, 360)]:
		root.size = px
		await _frames(2)
		var book: Control = hud.open_book()
		await _frames(2)
		var stands: Vector2 = book.panel.size
		_check(stands == book.full_size(book.Kit.window_screen(hud.size / book.drawn)), "the book is as large as a full window at %s: %s" % [px, stands])
		var other: Array = []
		var wide: Array = []
		for t: String in book.TABS:
			book.show_tab(t)
			await _frames(2)
			if book.panel.size != stands:
				other.append([t, book.panel.size])
			# Not every card of a thing (~10 ms each): their parts are of the same few kinds.
			var ids: Array = book.ids_of(t)
			if t == "messages":
				# Told, not known: those with a page of their own.
				ids = hud.messages.list.filter(func(e: Dictionary) -> bool: return e.kind in ["got", "recipes"] and e.pages.size() + e.got.size() > 1).map(
					func(e: Dictionary) -> int: return e.no)
				_check(not ids.is_empty(), "something told has a page of its own")
			for i: int in range(0, ids.size(), 8 if t == "items" else 2):
				book.open_card(book.CARD_OF[t], str(ids[i]))
				if book.card_box.get_combined_minimum_size().x > book._card_room():
					wide.append(ids[i])
			await _frames(2)
			if book.panel.size != stands:
				other.append([t, book.card, book.panel.size])
		_check(other.is_empty(), "the book stands at one size on every tab at %s: %s, but %s" % [px, stands, other])
		_check(wide.is_empty(), "no card of the book asks for more than its column at %s: %s" % [px, wide.slice(0, 8)])
		root.size = Vector2i(px.y, px.x)
		await _frames(3)
		var turned: Vector2 = book.full_size(book.Kit.window_screen(hud.size / book.drawn))
		_check(not book.card.is_empty() and book.panel.size.is_equal_approx(turned),
			"turned over under an open card, the book stands as it would opened so: %s of %s" % [book.panel.size, turned])
		book.close()
	knows.from_dict(kept)
	root.size = was
	await _frames(2)


## The window of a trade (TradeWindow) stands still while the two trade: its hint takes one line or more, the row of how many
## of a stack go lives only while one is picked, and the window, in the middle of the screen, went from under the finger
## with both (found while filming, 2026-12-23). In both languages, with a name as long as they may be, on every screen.
func _trade_stands_still(main: Node) -> void:
	var kept: Dictionary = main.host.player.inventory.to_dict()
	await _in_bag(main, {0: ["resources:log", 4], 1: ["resources:stone", 9]})
	await _on_screens(main, _trade_here.bind(main))
	main.host.player.inventory.from_dict(kept)
	await _frames(3)


func _trade_here(at: String, main: Node) -> void:
	var name := "Александра Воробьёва 123"
	var gives := [["resources:stone", 2]]
	for code: String in ["en", "ru"]:
		Lang.use(code)
		main.trade.take([], [2, name, [], [], false, false], 0)
		await _frames(2)
		var window: Control = main.hud.trade_window
		var stands := func() -> Dictionary:
			var all := {window.panel: _on_screen(window.panel)}
			for c: Control in window.panel.find_children("*", "Control", true, false):
				if (c is Button or c is HotbarSlot) and c.is_visible_in_tree():
					all[c] = _on_screen(c)
			return all
		var first: Dictionary = stands.call()
		_check(_whole(window.panel) and window.panel.size.x == Kit.WIDTH + UiStyle.PAD.x + UiStyle.PAD.z,
			"a trade with a long name is whole and no wider than any window in %s, %s: %s" % [code, at, first[window.panel]])
		# A server far away answers later than the tap: the stack stays picked till then, its count can be changed after.
		await _tap(window._bag_cells[0])
		_check(window._bag_cells[0].selected and window._back.disabled and stands.call() == first, "a stack offered is picked at once, %s" % at)
		var moved := []
		for step: Array in [["offered", [[0, 4]], [], false, false], ["given", [[0, 4]], gives, false, false],
				["they agree", [[0, 4]], gives, false, true], ["waiting", [[0, 4]], gives, true, false], ["taken back", [], gives, false, false]]:
			main.trade.take([], [2, name] + step.slice(1), 0)
			await _frames(2)
			if stands.call() != first:
				moved.append([step[0], _on_screen(window.panel)])
			_check(window._bag_cells[0].selected == (step[0] != "taken back") and window._back.disabled == (step[0] == "taken back"),
				"the stack picked and what is done with it, %s, %s" % [step[0], at])
		_check(moved.is_empty(), "the window of a trade and all to tap in it stand still in %s, %s: %s, then %s" % [code, at, first[window.panel], moved])
		main.trade.take([], [], 0)
		await _frames(2)


## The nearest steps over the book's things (decision 237): a new character's are told at the top of «Вещи», the first
## one's card beside them on a wide screen as the book opens, a tap on one opens its card; a kind chosen or a search
## hides them; a level reached makes the book anew; with no step there is no block. The block's novelty mark shows
## once, and the dots on the way to it till then.
func _book_steps(main: Node) -> void:
	var hud = main.hud
	var knows = main.workshop.knowledge
	var kept: Dictionary = knows.to_dict()
	var learned: Dictionary = knows.skills.to_dict()
	var was: Vector2i = root.size
	root.size = Vector2i(600, 1304)
	await _frames(2)
	knows.from_dict({"seen": ["resources:fiber", "resources:branch", "resources:stone"], "known": []})
	_news({"book/items/where_from": "better"})
	hud.paint_news()
	_check(Dot.shown(hud.book_button) == ["better"], "the way to the block of the book better now carries a dot")
	var book = hud.open_book_at("item", "resources:fiber")
	await _frames(1)
	book.close()
	_check(NewsMarks.under("book") == ["better"], "opened on a card upright, its list hidden, the book has not shown it yet")
	root.size = Vector2i(1304, 600)
	await _frames(2)
	hud.open_book()
	await _frames(2)
	var strip: Control = book._steps_box.get_child(0)
	_check(strip.get_meta("news") == "better", "and its strip is lit the first time it shows")
	var told: Array = book._steps.map(func(s: Dictionary) -> String: return s.item)
	_check(told.size() == NearestSteps.MOST and told[0] == "materials:cord" and told[1] == "tools:workbench"
		and book._steps_box.is_visible_in_tree(), "the nearest steps stand over the book's things: %s" % [told])
	_check(book.card == ["item", told[0]], "wide, the first step's card is open beside the list: %s" % [book.card])
	_check(book._laid_of["items"][0][0] >= book._steps_box.size.y, "the list's rows begin under them")
	book.go_kind("tools")
	_check(not book._steps_box.visible, "a kind chosen shows its things alone")
	book.go_kind("")
	_check(book._steps_box.visible, "every kind shown, the steps are back")
	book.close()
	root.size = Vector2i(600, 1304)
	await _frames(2)
	_check(is_same(hud.open_book(), book), "the same book is shown again while nothing changed")
	await _frames(1)
	hud.paint_news()
	_check(strip.get_meta("news") == "" and Dot.shown(hud.book_button).is_empty(), "seen once, the block is lit no more, nor the way to it")
	_news({})
	var rows: Array = book._steps_box.get_children().filter(func(c: Node) -> bool: return c is Button)
	rows[1].pressed.emit()
	_check(book.card == ["item", told[1]] and book._card_side.visible, "a tap on a step opens its card")
	book.back()
	_check(book.card.is_empty() and book._list_side.visible, "and back to the list")
	book.close()
	knows.skills.gain("craft", Skills.need(Skills.of_role("craft"), knows.skills.level_of("craft") + 1))
	var made = hud.open_book()
	_check(not is_same(made, book), "a level reached makes the book anew: what is left of a step tells it")
	made.close()
	knows.from_dict({"seen": Array(Items.IDS), "known": []})
	made = hud.open_book()
	await _frames(1)
	_check(made._steps.is_empty() and made._steps_box == null, "with no step left there is no block")
	made.close()
	knows.skills.from_dict(learned)
	knows.from_dict(kept)
	root.size = was
	await _frames(2)


## A thing missing from a recipe nearly known (backlog 2ш item 3) is a red «?» that tells how it is come by and not what it
## is: in the row of a nearest step and under the recipe on its card. One a recipe known makes is named there.
func _book_missing(main: Node) -> void:
	var hud = main.hud
	var knows = main.workshop.knowledge
	var kept: Dictionary = knows.to_dict()
	var was: Vector2i = root.size
	root.size = Vector2i(600, 1304)
	await _frames(2)
	knows.from_dict({"seen": ["resources:branch"], "known": []})
	var book = hud.open_book()
	await _frames(2)
	var words := func(part: Node) -> Array:
		return part.find_children("*", "Label", true, false).filter(func(l: Label) -> bool:
			return l.is_visible_in_tree() and l.text != "").map(func(l: Label) -> String: return Lang.t(l.text))
	var way := WayWords.hint("resources:fiber", knows)
	var rows: Array = book._steps_box.get_children().filter(func(c: Node) -> bool: return c is Button)
	var row: Array = words.call(rows[0])
	_check(book._steps[0].item == "core:campfire" and row == [Lang.t(Items.title("core:campfire")), "?", way],
		"with branches alone the first step is a campfire, its row telling how the thing missing is come by: %s" % [row])
	rows[0].pressed.emit()
	await _frames(1)
	var card: Array = words.call(book.card_box)
	_check(card.count("?") == 2 and card.count(way) == 1 and not Lang.t(Items.title("resources:fiber")) in card,
		"the card's recipe has it as a «?», and a line under it tells the same, never the name: %s" % [card])
	book.close()
	# The cord's recipe is known now: of what the workbench takes it is named.
	knows.from_dict({"seen": ["resources:branch", "resources:fiber", "resources:log", "resources:stone"], "known": []})
	book = hud.open_book_at("item", "tools:workbench")
	await _frames(1)
	card = words.call(book.card_box)
	var cord := Lang.t(Items.title("materials:cord"))
	var own: Array = book.card_box.find_children("*", "Button", true, false).map(func(b: Button) -> String: return Lang.t(b.text))
	_check(Lang.f("[step_first]", [cord]) in card and cord in own and not "?" in card,
		"a thing a recipe known makes is told by its name, and has a row to its own card: %s, %s" % [card, own])
	# Half of the things may be missing, a line for each.
	book.close()
	knows.from_dict({"seen": ["animals:raw_meat", "tools:waterskin_full"], "known": []})
	book = hud.open_book_at("item", "animals:meat_stew")
	await _frames(1)
	card = words.call(book.card_box)
	var ways := []
	for id: String in book._recipes_of("animals:meat_stew"):
		ways.append_array(book._almost[id].map(func(key: String) -> String: return WayWords.hint(key, knows)))
	_check(ways.size() >= 2 and card.count("?") == 2 * ways.size() and ways.all(func(line: String) -> bool: return card.count(line) == ways.count(line)),
		"two things missing have a line each under each recipe: %s" % [card])
	# A row of the list is told as fully as it has room for.
	var long := WayWords.hint("resources:golden_root", knows)
	var short := WayWords.hint("resources:golden_root", knows, UiStyle.text_width(long) - 1.0)
	_check(long.ends_with(")") and long.begins_with(short) and not short.ends_with(")") and short.length() > 5,
		"with less room the lands go first: %s, %s" % [long, short])
	book.close()
	# An early character's: none of these cards asks for more than its column.
	knows.from_dict({"seen": ["resources:fiber", "resources:branch", "resources:stone", "resources:flint", "resources:log", "materials:cord",
		"tools:workbench", "tools:stone_axe", "resources:clay", "core:campfire", "animals:raw_meat", "tools:waterskin_full"], "known": []})
	for px: Vector2i in [Vector2i(400, 869), Vector2i(800, 360)]:
		root.size = px
		await _frames(2)
		book = hud.open_book()
		await _frames(2)
		var wide: Array = book._almost.keys().filter(func(id: String) -> bool:
			book.open_card("item", Crafting.get_recipe(id).makes)
			return book.card_box.get_combined_minimum_size().x > book._card_room())
		_check(book._almost.size() > 20 and wide.is_empty(), "of %d recipes nearly known no card is wider than its column at %s: %s" % [book._almost.size(), px, wide])
		book.close()
	knows.from_dict(kept)
	root.size = was
	await _frames(2)


## A dot leads to what is new and goes out once that was on the screen (kit.md, «Dots»): the settings' new rows by the
## menu button, the pause and the tabs; a new recipe by the bag's tab and its kind; an ask missed by the bag's button.
func _dots_lead(main: Node) -> void:
	var hud = main.hud
	var was: Vector2i = root.size
	root.size = Vector2i(600, 1304)
	await _frames(2)
	var menu: Control = hud.settings_menu()
	main.settings.set_value("all_settings", true)
	# The first and the last row of a tab longer than the screen are new, and one of another tab.
	hud.open_settings("settings")
	menu.show_section("interface")
	await _frames(2)
	var ids := func() -> Array: return menu.choices.rows.map(func(r: Dictionary) -> String: return r.row.get_meta("news_id"))
	var buttons := func() -> Array: return menu._actions.values().map(func(b: Button) -> String: return b.get_meta("news_id"))
	var first: String = ids.call()[0]
	var last: String = ids.call()[-1]
	# Every mark of the game's own names a row on its tab, on a phone or a PC.
	var named := {}
	var touch: bool = main.controls.touch
	for on: bool in [not touch, touch]:
		main.controls.touch = on
		for sec: Array in menu.tabs_of("settings"):
			menu.show_section(sec[0])
			for id: String in ids.call() + buttons.call():
				named[id] = true
	var lost: Array = NewsMarks.MARKS.keys().filter(func(id: String) -> bool: return id.begins_with("settings/") and not named.has(id))
	_check(lost.is_empty(), "every novelty mark of the settings names a row or a button on its tab, else its dot leads nowhere: %s" % [lost])
	menu.show_section("sound")
	await _frames(2)
	var other: String = ids.call()[0]
	_check(first.begins_with("settings/interface/") and other.begins_with("settings/sound/"), "a row is named by its own tab: %s, %s" % [first, other])
	menu.close()
	_news({first: "new", last: "fix", other: "better"})
	hud.paint_news()
	await _frames(1)
	var kinds := ["new", "better", "fix"]
	_check(Dot.shown(hud.menu_button) == kinds, "novelties in the settings: a dot of each kind on the menu button, the more important above")
	hud.open_book().close()
	await _frames(2)
	_check(Dot.shown(hud.menu_button) == kinds, "they are there again once another window of the system closed")
	hud.toggle_menu()
	await _frames(2)
	_check(Dot.shown(main.menu.buttons["settings"]) == kinds, "the pause open, they stand on its «Настройки»")
	menu.sections["settings"] = "interface"
	hud.open_settings("settings")
	await _frames(2)
	var lit := func() -> Array: return menu.choices.rows.map(func(r: Dictionary) -> String: return r.row.get_meta("news", "")).filter(func(k: String) -> bool: return k != "")
	var shown := func(tab: String) -> Array: return Dot.shown(menu.tab_buttons[tab])
	_check(lit.call() == ["new", "fix"] and shown.call("interface").is_empty() and shown.call("sound") == ["better"]
		and shown.call("graphics").is_empty(),
		"the tab open has no dot, its new rows are lit; the other tab with one has a dot: %s" % [lit.call()])
	await _wait_ms(400)
	menu._fill()
	_check(lit.call() == ["new", "fix"], "a row's light does not go out under the player's eyes")
	menu.show_section("sound")
	_check(NewsMarks.kind(first) == "" and NewsMarks.kind(last) == "fix" and shown.call("interface") == ["fix"],
		"the tab left, the row that was on the screen is seen, the one further down is not and keeps its tab's dot")
	await _wait_ms(400)
	menu.show_section("interface")
	_check(lit.call() == ["fix"] and shown.call("sound").is_empty(), "back on it only that one is lit; the other tab was seen to its end")
	await _frames(2)
	menu.scroll.scroll_vertical = 100000
	await _wait_ms(400)
	menu.close()
	hud.toggle_menu()
	await _frames(1)
	hud.toggle_menu()
	await _frames(1)
	_check(Dot.shown(main.menu.buttons["settings"]).is_empty(), "scrolled to and the window closed, nothing leads there any more")
	hud.toggle_menu()
	await _frames(1)
	_check(Dot.shown(hud.menu_button).is_empty(), "nor does the menu button")
	main.settings.set_value("all_settings", false)
	_news({})
	# Two recipes not seen, of different kinds: one at the top of «Все», one at its end, out of sight.
	var knows = main.workshop.knowledge
	var kept: Dictionary = knows.to_dict()
	knows.from_dict({"seen": Array(Items.IDS), "known": []})
	var craft = hud.bag.craft
	var all: Array = craft._sorted_kinds(main.workshop.recipes()).filter(func(r: Dictionary) -> bool: return not Crafting.puts(r))
	var near: Dictionary = all[1]
	var far: Dictionary = all[-1]
	var near_kind: String = Items.category(near.makes)
	var far_kind: String = Items.category(far.makes)
	var other_kind: String = Items.category(all.filter(func(r: Dictionary) -> bool: return not Items.category(r.makes) in [near_kind, far_kind])[0].makes)
	hud.toggle_bag()
	hud.bag.show_tab("craft")
	craft._tabs.pick(other_kind)
	await _frames(3)
	hud.bag.show_tab("bag")
	var marks := _marks_anew(main, Array(load("res://src/client/ui/book/knowledge_book.gd").all_keys(main)).filter(func(key: String) -> bool:
		return not key in ["r:" + near.id, "r:" + far.id]))
	hud.bag.refresh()
	await _frames(2)
	_check(Dot.shown(craft.tab_button) == ["unread"], "a recipe not seen: a red dot on the tab «Крафт»")
	hud.bag.show_tab("craft")
	await _frames(3)
	var kind := func(k: String) -> Array: return Dot.shown(craft._tabs._buttons[k])
	_check(Dot.shown(craft.tab_button).is_empty() and kind.call(near_kind) == ["unread"] and kind.call(far_kind) == ["unread"]
		and kind.call("") == ["unread"] and kind.call(other_kind).is_empty(),
		"the tab open, the dots stand on the recipes' kinds and on «Все»")
	craft._tabs.pick("")
	while craft._growing:
		await process_frame
	await _wait_ms(400)
	_check(Dot.shown(craft._cells[near.id]) == ["unread"] and Dot.shown(craft._cells[far.id]) == ["unread"], "and on their cells, also while they are looked at")
	craft._tabs.pick(other_kind)
	await _frames(3)
	_check(kind.call(near_kind).is_empty() and kind.call(far_kind) == ["unread"] and marks.is_new("r:" + far.id),
		"«Все» left, the recipe that was on the screen is seen, the one at its end is not and keeps its kind's dot")
	craft.choose_recipe(far.id)
	_check(not craft.any_new(), "a recipe chosen is seen at once")
	hud.bag.show_tab("bag")
	_check(Dot.shown(craft.tab_button).is_empty(), "nothing leads there any more")
	# One that only lays a thing into a store shows under no kind.
	var stored: Dictionary = main.workshop.recipes().filter(Crafting.puts)[0]
	marks._data.read.erase("r:" + stored.id)
	hud.bag.show_tab("craft")
	craft._tabs.pick(other_kind)
	await _frames(3)
	var led: Array = craft._tabs._buttons.keys().filter(func(k: String) -> bool: return not kind.call(k).is_empty())
	_check(led == [""], "a recipe of no kind: «Все» alone leads to it: %s" % [led])
	marks.read("r:" + stored.id)
	hud.bag.show_tab("bag")
	knows.from_dict(kept)
	hud.toggle_bag()
	hud.toggle_bag()
	# An ask whose card ran out of time.
	hud.asks._missed["trade:5"] = true
	hud.asks.changed.emit()
	_check(Dot.of(hud._bag_button).unread and Dot.shown(hud._bag_button).is_empty() and Dot.shown(hud.bag._team_tab) == ["unread"],
		"an ask missed: a red dot on the tab «Команда», none on the bag's button while the bag is open")
	hud.toggle_bag()
	_check(Dot.shown(hud._bag_button) == ["unread"], "the bag closed, its button has it")
	hud.toggle_bag()
	# (Its tab is a server's alone: the page is shown by hand.)
	hud.bag.team_page.visible = true
	hud.bag.refresh_team()
	_check(not hud.asks.missed() and not Dot.of(hud._bag_button).unread and Dot.shown(hud.bag._team_tab).is_empty(), "the page open, the ask is seen")
	hud.bag.team_page.visible = false
	hud.asks._missed.clear()
	hud.asks.changed.emit()
	hud.toggle_bag()
	# «Новинки» off: no dot at all, on again as they were.
	Kit.dot(hud._bag_button, true)
	main.settings.set_value("news_marks", 2)
	_check(Dot.shown(hud._bag_button).is_empty() and not hud._bag_button.get_node(Dot.NODE).visible, "«Новинки» off takes the dots off the screen at once")
	main.settings.set_value("news_marks", 0)
	_check(Dot.shown(hud._bag_button) == ["unread"] and hud._bag_button.get_node(Dot.NODE).visible, "and on brings them back")
	Kit.dot(hud._bag_button, false)
	root.size = was
	await _frames(2)


## The newcomer's first day (decision 242, backlog 2ш item 1): the line of the next step under the state, clear of the
## buttons; a tap on it opens the article in the book, its rows ticked as the milestones are done and the next one lit;
## with everything there the craft tab on the recipe. A recipe pinned, a duel and a card of the entry come before it,
## its cross puts the hints off on this device, the settings bring them back.
func _first_day(main: Node) -> void:
	var hud = main.hud
	var line = hud.next_step
	var knows = main.workshop.knowledge
	var kept: Dictionary = knows.to_dict()
	var was: Vector2i = root.size
	root.size = Vector2i(600, 1304)
	if hud.bag_open():
		hud.toggle_bag()
	line.look_again()
	var left: float = line._left
	line._left = 1.0
	knows.from_dict({"seen": [], "known": []})
	# The first start of all: the controls card comes first.
	main.settings.values.controls_due = true
	line.look_again()
	_check(not line.visible, "the controls are told first")
	main.settings.values.controls_due = false
	line.look_again()
	await _frames(3)
	_check(line.is_visible_in_tree() and line._title.text == Lang.f("[first_day_n]", [1, Lang.t("[core.first_day.branches]")]),
		"a newcomer is told the first step: %s" % line._title.text)
	_line_clear(hud, "upright")
	await _tap(line._panel)
	await _frames(4)
	var book: Control = hud.book_window
	_check(book != null and book.visible and book.card == ["guide", "core:first_day"], "a tap on it opens its article")
	var next: Control = book.card_box.find_child(FirstDayRows.NEXT, true, false)
	_check(next != null and next.get_child_count() > 1, "with the next step lit, and where to get what it takes")
	book.back()
	await _frames(2)
	_check(book.tab == "world" and book._laid_of["world"][0][1] == "core:first_day", "the article is the first of «Мир»")
	book.close()
	knows.seen["resources:branch"] = true
	line.look_again()
	_check(line.visible and line._words.text == Lang.t("[first_day_step_done]"), "a step done shows its tick")
	line._hold_until = 0
	line.look_again()
	_check(line._title.text == Lang.f("[first_day_n]", [2, Lang.t("[core.first_day.campfire]")]), "then the next one comes: %s" % line._title.text)
	hud.pin_recipe("materials:cord")
	line.look_again()
	_check(hud.pinned.visible and not line.visible, "a recipe pinned has its place")
	hud.pin_recipe("")
	hud.dueling = true
	line.look_again()
	_check(not line.visible, "a duel hides it")
	hud.dueling = false
	hud.open_controls()
	line.look_again()
	_check(not line.visible, "a card of the entry too")
	await _card_open(hud)
	hud.cards.close()
	line.look_again()
	_check(line.visible, "after them it is back")
	knows.from_dict({"seen": ["resources:branch", "resources:fiber"], "known": []})
	line._recipe = "materials:cord"
	await _tap(line._panel)
	_check(hud.bag_open() and hud.bag.craft._chosen == "materials:cord", "with everything there a tap opens the craft tab on the recipe: %s" % hud.bag.craft._chosen)
	hud.toggle_bag()
	await _tap(line._cross)
	_check(not main.settings.value("first_steps") and not line.visible, "its cross puts the hints off")
	main.settings.set_value("first_steps", true)
	line.look_again()
	_check(line.visible, "the settings bring them back")
	line._left = 0.0
	line.look_again()
	_check(not line.visible, "after the first day there is none")
	knows.from_dict(kept)
	line._left = left
	line._keep()
	line.step = {}
	line.look_again()
	root.size = was
	await _frames(2)


## The newcomer's line is on the screen, over none of the buttons, the minimap and the level's.
func _line_clear(hud: Node, at: String) -> void:
	var line: Control = hud.next_step._panel
	_inside("the newcomer's line, %s" % at, [line])
	for c: Control in [hud.top_row, hud.minimap, hud.level_shown()]:
		_check(c == null or not c.is_visible_in_tree() or not c.get_global_rect().intersects(line.get_global_rect()),
			"the newcomer's line keeps clear of %s, %s: %s, %s" % [c.name if c != null else "", at, line.get_global_rect(), c.get_global_rect() if c != null else Rect2()])


## The line of the article needed now (BookHint, decision 242): a hunger on the server brings it onto the hotbar's edge and
## a dot onto the book's button; a finger on it opens the article and nothing under it. What opens over the game hides it
## and it comes again; not touched it goes by itself, the dot stays and the book's button leads to the article. With the
## newcomer's hints off neither comes.
func _book_hint(main: Node) -> void:
	var hud = main.hud
	var line = hud.book_hint
	var his = main.host.player.vitals
	var theirs = main.host.workshop.knowledge
	var knows = main.workshop.knowledge
	var needs := {"satiety": his.satiety, "water": his.water, "warmth": his.warmth}
	var lived: Dictionary = theirs.events.duplicate()
	var was: Vector2i = root.size
	var touch: bool = main.controls.touch
	var lit := func() -> bool: return Dot.shown(hud.book_button) == ["unread"]
	# Fed and warm; `event` is still ahead, no line waits.
	var ahead := func(event: String) -> void:
		for part: String in needs:
			his.set(part, 80.0)
		await _until(func() -> bool: return minf(main.character.vitals.satiety, main.character.vitals.water) > 70.0)
		for k in [theirs, knows]:
			k.events.erase(event)
		line._lived.erase(event)
		line.due.clear()
		line._gone()
		line._rest = 0
	if hud.bag_open():
		hud.toggle_bag()
	root.size = Vector2i(600, 1304)
	main.controls.set_touch(true)
	_check(line._met, "the line has met the character: their knowledge has come")
	await ahead.call("hungry")
	_marks_anew(main, load("res://src/client/ui/book/knowledge_book.gd").all_keys(main))
	hud.mark_book()
	await _wait_ms(1200)
	_check(not lit.call() and not line.visible, "with nothing new in the character's life there is no line")
	his.satiety = 20.0
	await _until(line.takes_tap, 8000)
	_check(line.article == "core:hunger" and line._word.text == Lang.t("[core.guide.hunger.hint]") and line._words.text == Lang.t("[core.guide.hunger.advice]"),
		"a hunger on the server brings its line: «%s» «%s»" % [line._word.text, line._words.text])
	_check(lit.call(), "and a dot onto the book's button")
	_hint_clear(hud, "upright")
	var walked: bool = main.controls.tap_walk.walking()
	var at: Vector2 = line._panel.get_global_transform_with_canvas() * (line._panel.size * 0.5)
	for down: bool in [true, false]:
		_touch(at, down)
		await _frames(2)
	_check(hud.book_open() and hud.book_window.card == ["guide", "core:hunger"] and not line.visible, "a finger on it opens its article")
	_check(not walked and not main.controls.tap_walk.walking(), "and sends the character nowhere")
	hud.book_window.close()
	_check(not lit.call(), "the article read, the dot is out")
	await ahead.call("thirsty")
	his.water = 20.0
	await _until(line.takes_tap, 8000)
	_check(line.article == "core:thirst", "then a thirst brings its own: %s" % line.article)
	hud.toggle_bag()
	await _frames(3)
	_check(not line.visible and line.due == ["core:thirst"], "the bag hides it")
	hud.toggle_bag()
	await _until(line.takes_tap, 8000)
	_check(line.article == "core:thirst", "and after the bag it is there again")
	line._left = 0
	await _until(func() -> bool: return not line.visible)
	_check(not line.visible and line.due.is_empty() and lit.call(), "not touched it goes by itself, the dot stays")
	await _tap(hud.book_button)
	_check(hud.book_open() and hud.book_window.card == ["guide", "core:thirst"], "and the book's button leads to its article: %s" % [hud.book_window.card])
	hud.book_window.close()
	main.settings.set_value("first_steps", false)
	await ahead.call("hungry")
	his.satiety = 20.0
	await _until(func() -> bool: return knows.events.has("hungry"), 8000)
	await _wait_ms(500)
	_check(knows.events.has("hungry") and not line.visible and line.due.is_empty() and not lit.call(), "with the hints off a hunger brings neither the line nor the dot")
	main.settings.set_value("first_steps", true)
	await _wait_ms(500)
	_check(not line.visible, "put on again, they say nothing of what was before")
	for part: String in needs:
		his.set(part, needs[part])
	for e: String in lived:
		theirs.events[e] = true
	line._rest = 0
	main.controls.set_touch(touch)
	root.size = was
	await _frames(3)


## The line of the article needed now has room on every screen: on a phone upright and on its side and on a PC, at every
## size of the interface, in English and in Russian. (The longest of what it says; what else stands there is shown too.)
func _book_hint_room(main: Node) -> void:
	var hud = main.hud
	var line = hud.book_hint
	var was: Vector2i = root.size
	var turns: bool = main.view.turning
	var touch: bool = main.controls.touch
	var code: String = Lang.code
	main.view.turning = true
	line.set_process(false)
	for size: int in [2, 3, 4]:
		main.settings.set_value("ui_size", size)
		for px: Vector2i in [Vector2i(1200, 2608), Vector2i(2608, 1200), Vector2i(1920, 1080)]:
			root.size = px
			main.controls.set_touch(px.x != 1920)
			for words: String in ["en", "ru"]:
				Lang.use(words)
				line.tell(Content.find("guide", "core:thirst"))
				line.set_process(false)
				line._set_in(1.0)
				await _frames(3)
				_hint_clear(hud, "size %d at %s in %s" % [size, px, words])
				line._gone()
	Lang.use(code)
	main.settings.set_value("ui_size", 2)
	main.controls.set_touch(touch)
	main.view.turning = turns
	root.size = was
	await _frames(3)


## The line of the article needed now stands on the hotbar's top edge, on the screen and over nothing else there; the
## chat keeps over it. (All in the HUD's pixels; the frames' outlines, 2 px, lie one on another.)
func _hint_clear(hud: Node, at: String) -> void:
	var on := func(c: Control) -> Rect2: return hud.get_global_transform().affine_inverse() * c.get_global_rect()
	var line: Rect2 = on.call(hud.book_hint._panel)
	var bar: Rect2 = on.call(hud.hotbar)
	_inside("the line of the article needed now, %s" % at, [hud.book_hint._panel])
	_check(hud.book_hint.visible and line.size.x > 30.0 and absf(line.position.x - bar.position.x) < 1.0 and line.end.x <= bar.end.x + 1.0 and line.end.y <= bar.position.y + 3.0,
		"the line on the hotbar's edge, from its left end and no wider, %s: %s, %s" % [at, line, bar])
	for c: Control in [hud._bag_meter, hud.clock_panel, hud.level_shown(), hud.action_button, hud._jump, hud.vitals, hud.minimap, hud.top_row]:
		_check(c == null or not c.is_visible_in_tree() or not on.call(c).intersects(line.grow(-2.1)),
			"the line keeps clear of %s, %s: %s, %s" % [c.name if c != null else "", at, line, on.call(c) if c != null else Rect2()])
	_check(not on.call(hud.chat).intersects(line), "and the chat of it, %s: %s, %s" % [at, on.call(hud.chat), line])


## The book's marks as they are, but as if no thing's card had been opened yet.
func _no_card_opened(main: Node) -> BookMarks:
	return _marks_anew(main, PackedStringArray(BookMarks.new(main)._data.read.keys()))


## The book's marks of this world and character with `keys` alone seen, whatever a test before left, and no card opened.
## (Out of the file too: what it holds as seen is seen again with the next mark.)
func _marks_anew(main: Node, keys: PackedStringArray) -> BookMarks:
	var marks := BookMarks.new(main)
	marks._data.read.clear()
	marks._data.visited.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BookMarks.path))
	marks.read_all(keys)
	return marks


## The novelty marks `marks` (id -> kind) of today in place of the game's, on a device whose build before was of
## yesterday; {}: the game's own again.
func _news(marks: Dictionary) -> void:
	NewsMarks.path = "user://test_news.cfg" if not marks.is_empty() else NewsMarks.PATH
	NewsMarks.marks = NewsMarks.MARKS
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_news.cfg"))
	if not marks.is_empty():
		var today := Time.get_date_string_from_system(true)
		NewsMarks.marks = {}
		for id: String in marks:
			NewsMarks.marks[id] = [marks[id], today] + Array(NewsMarks.MARKS.get(id, [])).slice(2)
		var file := ConfigFile.new()
		file.set_value("news", "start", Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) - 86400))
		file.save(NewsMarks.path)
	NewsMarks.forget()


## The craft tab's helpers (backlog 2е items 5–7): a recipe pinned shows its lines in the corner and is kept for the
## world, «Повторить последнее» choosing the last recipe and queueing one more, the queue let go.
func _craft_helpers(main: Node) -> void:
	var hud = main.hud
	var craft = hud.bag.craft
	main.host.player.inventory.add("resources:fiber", 9)
	hud.pin_recipe("materials:cord")
	_check(hud.pinned.visible and hud.pinned._lines.get_children().filter(func(l: Control) -> bool: return l.visible).size() == 1,
		"a recipe pinned shows a line for each thing it needs")
	var again := PinnedRecipe.new(main)
	again._restore()
	_check(again.recipe == "materials:cord", "the recipe pinned is kept for the world")
	again.free()
	hud.pin_recipe("")
	var cfg := ConfigFile.new()
	cfg.load(PinnedRecipe.PATH)
	_check(not hud.pinned.visible and not cfg.has_section(BookMarks.section_of(main)), "unpinned, it is hidden and forgotten")
	if not hud.bag_open():
		hud.toggle_bag()
	hud.bag.show_tab("craft")
	var shop = main.host.workshop
	while not shop.queue.jobs.is_empty():
		shop.queue.cancel(0)
	craft.choose_recipe("materials:cord")
	craft._start(1)
	await _frames(3)
	var other: String = main.workshop.recipes().filter(func(r: Dictionary) -> bool: return r.id != "materials:cord")[0].id
	craft.choose_recipe(other)
	main.net.request(Protocol.CRAFT_PAUSE, [true])
	await _frames(3)
	craft._repeat()
	await _frames(3)
	_check(craft._chosen == "materials:cord" and shop.queue.jobs.size() == 2 and not shop.paused,
		"«Повторить последнее» chooses the last recipe, queues one more and lets the queue go")
	while not shop.queue.jobs.is_empty():
		shop.queue.cancel(0)
	# The most jobs a queue takes, of one recipe: one cell, its count in the digits that fit it (user, 2026-12-22).
	main.net.request(Protocol.CRAFT_PAUSE, [true])
	for i in craft.MOST:
		shop.queue.jobs.append({"recipe": "materials:cord", "left": 2.0, "n": i, "took": []})
	shop.queue.changed.emit()
	# The queue comes with the server's tick.
	await _wait_ms(300)
	var shown: Array = craft._job_slots.filter(func(c: Control) -> bool: return c.visible)
	_check(shown.size() == 1 and shown[0].narrow and shown[0].number == "×%d" % craft.MOST,
		"a full queue of one recipe is one cell with its count in narrow digits: %s" % [shown.map(func(c: Control) -> String: return c.number)])
	shop.queue.jobs.clear()
	shop.queue.changed.emit()
	main.net.request(Protocol.CRAFT_PAUSE, [false])
	hud.toggle_bag()
	await _frames(2)


## Bare level ground round the player for things set down on either side; the cell of the player's feet.
func _bare_ground(main: Node) -> Vector3i:
	var world: WorldData = main.world
	var feet := Vector3i((main.player.position / main.CELL).floor())
	for z in range(feet.z - 2, feet.z + 3):
		for x in range(feet.x - 5, feet.x + 6):
			world.remove_tree(x, z)
			for y in range(feet.y - 1, feet.y + 4):
				world.set_cell(x, y, z, Mat.DIRT if y < feet.y else Mat.AIR)
	return feet


## The craft tab at a station with no recipe open yet shows those a skill's level keeps closed (a player 2026-12-22: a
## smokehouse set down, and nothing said why nothing is smoked at it): a pale cell with the level on the station's tab
## alone, the skill named in place of «сделать» (lit as new the first time), no pin; the level reached opens it. Beside an
## open one closed ones are not shown (the user's pick, 2026-12-22). A station whose materials were never had says what
## opens its recipes and gives what others left in it; one that `serves` for another shows the other's.
func _station_recipes(main: Node) -> void:
	var hud = main.hud
	var craft = hud.bag.craft
	var who = main.host.player
	# Nothing in the bag: it sorts itself as its window opens, and what lies in it would be seen anew then.
	var kept := _bags_emptied(main)
	# A character of no skill whose bag has had raw meat, a branch and a berry, on the server and in the client's copy.
	for skills in [who.skills, main.character.skills]:
		skills.from_dict({})
	for knows in [main.host.workshop.knowledge, main.workshop.knowledge]:
		knows.from_dict({"seen": ["animals:raw_meat", "resources:branch", "plants:blueberry"], "known": []})
	var feet := _bare_ground(main)
	var set_down := []
	for at: Array in [["animals:smokehouse", 3, 0], ["tools:loom", -4, 0], ["tools:fireplace", 0, -2], ["tools:drying_rack", 0, 2],
			["tools:kiln", -4, -2]]:
		set_down.append(main.session.placed.put(at[0], feet + Vector3i(at[1], 0, at[2]), {}))
	var brick: String = Crafting.get_recipe("tools:brick").makes
	var had: int = who.inventory.count(brick)
	set_down[4].items.add(brick, 3)
	await _frames(4)
	var open_at := func(e: Dictionary) -> void:
		hud.open_prop(main.placed.at(e.cell))
	# What the hammer on the strip of a station's slots does.
	var recipes_of := func(e: Dictionary) -> void:
		hud.bag.show_station(main.placed.at(e.cell))
	var screen: Vector2i = root.size
	root.size = Vector2i(360, 800)
	await _frames(4)
	_news({"craft/closed": "new"})
	open_at.call(set_down[0])
	await _frames(4)
	_check(craft.closed_line.get_meta("news") == "new", "what a closed recipe waits for is lit the first time it shows")
	_check(craft._scroll.size.y >= craft.ROWS * (craft.slot + 4) - 4, "on a phone held upright its list has the room of its rows at a station too: %d px" % craft._scroll.size.y)
	var level := int(Crafting.get_recipe("animals:smoked_meat").level)
	var cell = craft._cells.get("animals:smoked_meat")
	_check(level > 0 and craft._tabs.chosen == "@animals:smokehouse" and craft._chosen == "animals:smoked_meat"
		and cell.is_visible_in_tree() and cell.closed == level, "at a smokehouse the meat to smoke waits for its level: %s" % [craft.closed_here])
	var line: String = craft.closed_label.text
	_check(craft.closed_line.is_visible_in_tree() and not craft._make.visible and not craft._pin.visible
		and line.contains(Lang.t(Skills.of_role("cook").title)) and line.contains(str(level)) and not line.contains("["),
		"the skill it needs is named where «сделать» is: %s" % line)
	craft._tabs.pick("")
	await _frames(2)
	_check(not cell.visible and craft._make.visible, "it is on its station's tab alone")
	craft.search.reveal()
	craft.search.text = "smoked"
	craft.search.changed.emit()
	await _frames(2)
	_check(not cell.visible, "words searched for do not find it")
	open_at.call(set_down[0])
	await _frames(2)
	_check(cell.visible and craft.closed_here.has("animals:smoked_meat") and craft.closed_line.get_meta("news") == "",
		"the station tapped again shows it again, lit no more")
	_news({})
	open_at.call(set_down[3])
	await _frames(4)
	_check(hud.bag._tab == "bag" and hud.bag._station().get("cell") == set_down[3].cell and not craft.is_visible_in_tree(),
		"a drying rack one can make something at opens its slots over the bag's: %s" % [hud.bag._tab])
	recipes_of.call(set_down[3])
	await _frames(4)
	var shown: Array = craft._cells.keys().filter(func(id: String) -> bool: return craft._cells[id].visible)
	_check(main.workshop.knowledge.locked(["tools:drying_rack"]).has("plants:dried_berries") and craft.closed_here.is_empty()
		and shown == ["animals:jerky"] and craft._make.visible, "a drying rack with jerky open keeps the dried berries' level to itself: %s" % [shown])
	open_at.call(set_down[0])
	await _frames(2)
	who.skills.gain("cook", Skills.need(Skills.of_role("cook"), level))
	await _wait_ms(500)
	_check(cell.visible and cell.closed == 0 and craft.closed_here.is_empty() and craft._make.visible and not craft.closed_line.visible,
		"the level reached opens it: %s" % [craft.closed_here])
	open_at.call(set_down[1])
	await _frames(4)
	_check(craft._tabs.chosen == "@tools:loom" and craft._chosen == "" and craft._empty.is_visible_in_tree()
		and craft._empty.text == "[station_opens_with_materials]",
		"a loom before any thread was had says what opens its recipes: «%s», «%s»" % [craft._chosen, craft._empty.text])
	open_at.call(set_down[4])
	await _frames(4)
	_check(hud.bag._tab == "bag" and hud.bag._station().get("cell") == set_down[4].cell, "a kiln with bricks in it opens its slots, whatever one can make at it")
	recipes_of.call(set_down[4])
	await _frames(4)
	_check(craft._tabs.chosen == "@tools:kiln" and craft._empty.is_visible_in_tree() and craft._work.is_visible_in_tree()
		and craft._work._lines[0].cells[0].slot.number == "3", "a kiln before any clay was had says so too, and shows the bricks another left in it")
	craft._work._lines[0].take.pressed.emit()
	await _frames(4)
	_check(set_down[4].items.is_empty() and who.inventory.count(brick) == had + 3 and not craft._work.is_visible_in_tree(),
		"they are taken from there: %d" % who.inventory.count(brick))
	who.inventory.remove(brick, 3)
	open_at.call(set_down[2])
	await _frames(4)
	_check(hud.bag._tab == "bag" and hud.bag._station().get("cell") == set_down[2].cell, "a fireplace opens its slots as well")
	recipes_of.call(set_down[2])
	await _frames(4)
	_check(craft._tabs.chosen == "@tools:fireplace" and craft._chosen != ""
		and Crafting.get_recipe(craft._chosen).at == Placed.CAMPFIRE and not craft._empty.visible,
		"a fireplace shows what is made at a campfire: «%s»" % craft._chosen)
	hud.toggle_bag()
	root.size = screen
	for e: Dictionary in set_down:
		main.session.placed.take_away(e)
	for held in kept:
		held.from_dict(kept[held])
	await _frames(3)


## «Подкинуть топливо» over a fire's slots counts what the chests near hold (decision 236): with no fuel in the bag
## it is off and its tip says so in words, a branch laid into the chest near turns it on, and it feeds the fire that branch.
func _feed_from_chest(main: Node) -> void:
	var hud = main.hud
	var placed = main.session.placed
	var kept := _bags_emptied(main)
	# A fire on one side of the player and a chest on the other.
	var feet := _bare_ground(main)
	var fire: Dictionary = placed.put(placed.CAMPFIRE, feet + Vector3i(3, 0, 0), {"fuel": 60.0})
	var chest: Dictionary = placed.put("tools:chest", feet + Vector3i(-4, 0, 0))
	await _frames(4)
	hud.open_prop(main.placed.at(fire.cell))
	await _frames(4)
	_check(hud.bag._tab == "bag" and hud.bag._station().get("cell") == fire.cell, "a campfire opens its slots over the bag's")
	var feed: Button = hud.bag.chest_grids[hud.bag.chests.find_custom(func(e: Dictionary) -> bool: return e.cell == fire.cell)].fire.feed
	_check(feed.is_visible_in_tree() and feed.disabled and feed.tooltip_text.ends_with(Lang.t("[no_fuel_in_the_bag]"))
		and not feed.tooltip_text.contains("["), "with no fuel in the bag or the chest a fire is not fed, and the tip says why: %s" % feed.tooltip_text)
	chest.items.add("resources:branch", 1)
	await _until(func() -> bool: return not feed.disabled)
	_check(not feed.disabled, "a branch in the chest near is fuel for it")
	feed.pressed.emit()
	await _frames(4)
	_check(chest.items.is_empty() and fire.fuel > 200.0 and main.placed.at(chest.cell).items.is_empty(),
		"the fire is fed the chest's branch: %.0f s, %s" % [fire.fuel, chest.items.slots[0]])
	hud.toggle_bag()
	placed.take_away(fire)
	placed.take_away(chest)
	for bag in kept:
		bag.from_dict(kept[bag])
	await _frames(3)


## A pot of whatever there is (StationPot, decision 401) in a fire's own window: under its slots, once the character cooks
## well enough and has a pot. Products go into it and out by the main button and by a drag, as with any storage, and stay
## the bag's till it is put on the fire; the last cell says what comes of them.
func _own_dish(main: Node) -> void:
	var hud = main.hud
	var bag = hud.bag
	var placed = main.session.placed
	var kept := _bags_emptied(main)
	var inv = main.character.inventory
	var cook: String = SkillSet.Skills.of_role("cook").id
	var skills := [main.host.player.skills, main.workshop.knowledge.skills]
	var had: Array = skills.map(func(s) -> Dictionary: return s.to_dict())
	# (A recipe stays open at the best level ever had, so the whole of it is set.)
	var skilled := func(points: float) -> void:
		for s in skills:
			s.from_dict({"points": {cook: points}})
	var feet := _bare_ground(main)
	var meat := "animals:raw_meat"
	var root_ := "plants:potato"
	var water := "tools:waterskin_full"
	var by_hand: int = main.settings.values.bag_manual
	main.settings.set_bag_switch("manual", 0)
	for item: String in [placed.CAMPFIRE, "tools:fireplace"]:
		await _in_bag(main, {0: [meat, 2], 1: [root_, 3], 2: ["resources:stone", 1], 3: ["tools:pot", 1], 4: [water, 1]})
		var fire: Dictionary = placed.put(item, feet + Vector3i(3, 0, 0), {"fuel": 600.0})
		await _frames(4)
		skilled.call(0.0)
		hud.open_prop(main.placed.at(fire.cell))
		await _frames(4)
		_check(bag._station().get("cell") == fire.cell and not bag.pot.shown(), "%s: a beginner's fire shows no pot" % item)
		skilled.call(1.0e6)
		bag.refresh()
		await _frames(3)
		var pot = bag.pot
		var at := func(id: String) -> int: return inv.slots.find_custom(func(s: Variant) -> bool: return s != null and s[0] == id)
		_check(pot.open() and pot.box.is_visible_in_tree() and pot.box.get_index() < bag._own_box.get_index() and pot.ids().is_empty(),
			"%s: a cook's has one, over the bag, empty" % item)
		_check(bag.slots[at.call(meat)].fade == 1.0 and bag.slots[at.call("resources:stone")].fade < 1.0, "what goes into it is bright, a stone is not")
		bag.tap_slot(at.call(meat))
		await _frames(2)
		_check(bag._use.tooltip_text == "[into_the_pot]" and not bag._use.disabled and pot.ids().is_empty(), "a tap only chooses, the main button lays it in")
		bag._use.pressed.emit()
		await _frames(2)
		_check(pot.ids() == [meat] and inv.count(meat) == 2 and bag.slots[at.call(meat)].number == "" and bag._use.tooltip_text == "[out_of_the_pot]",
			"a piece lies in it, counted out of the bag, though it is the bag's yet: «%s»" % bag.slots[at.call(meat)].number)
		bag._open_menu(pot.cells[0])
		await _frames(2)
		_check(_rows_of(hud.cell_menu).has("use") and _rows_of(hud.cell_menu).has("page") and not _rows_of(hud.cell_menu).has("destroy"),
			"held, it has the menu of a cell: %s" % [_rows_of(hud.cell_menu)])
		await _pick_row(hud.cell_menu, "use")
		_check(pot.ids().is_empty() and bag.slots[at.call(meat)].number == "×2", "whose first row takes it out, as the button does")
		bag._drag_dropped(bag.slots[at.call(meat)], pot.cells[1])
		bag._drag_dropped(bag.slots[at.call(root_)], pot.cells[3])
		await _frames(2)
		_check(pot.bag.slots[1] != null and pot.bag.slots[3] != null and pot.ids() == [meat, root_], "a drag lays it in the cell it is let go over: %s" % [pot.ids()])
		bag._drag_dropped(pot.cells[1], pot.cells[0])
		bag._drag_dropped(pot.cells[3], bag.slots[6])
		await _frames(2)
		_check(pot.bag.slots[0] != null and pot.bag.slots[1] == null and pot.ids() == [meat] and inv.count(root_) == 3, "and out, or to another cell")
		bag._drag_dropped(bag.slots[at.call("resources:stone")], pot.cells[2])
		_check(pot.ids() == [meat], "a stone does not go in")
		bag._drag_dropped(bag.slots[at.call(root_)], pot.cells[2])
		await _frames(2)
		bag.tap_slot(pot.RESULT, pot.PLACE)
		await _frames(2)
		_check(bag._use.tooltip_text == "[cook_it]" and not bag._use.disabled and bag._facts.visible, "the last cell chosen says what comes of it: «%s»" % bag._info.text)
		bag._use.pressed.emit()
		await _until(func() -> bool: return fire.items.works.has(0) and main.placed.at(fire.cell).items.works.has(0))
		_check(Dishes.OF in fire.items.works[0].recipe and pot.ids().is_empty() and inv.count(meat) == 1 and inv.count(root_) == 2 and inv.count(water) == 0,
			"cooked, they leave the bag for the fire: %s" % [fire.items.works])
		await _frames(2)
		fire.items.work(1000.0)
		fire.items.changed.emit()
		await _until(func() -> bool: return main.placed.at(fire.cell).items.works.is_empty())
		var dish = main.placed.at(fire.cell).items.slots[0]
		_check(dish != null and Dishes.is_dish(dish[0]) and dish[1] >= 2 and Inventory.text_of(dish) == Dishes.text_of([meat, root_]), "two bowls of it stand ready, or one more by the skill: %s" % [dish])
		bag._fold(false, pot.KEY)
		bag.tap_slot(at.call(meat))
		await _frames(2)
		bag.tap_slot(0, bag.chests.find(bag.chest_entry))
		await _frames(2)
		_check(bag._use.tooltip_text == "[take_out_ready]" and not bag._use.disabled, "what is ready is taken out: %s" % bag._use.tooltip_text)
		inv.add("resources:log", 2)
		await _frames(2)
		for lit: bool in [false, true]:
			# Some fuel left: the server's next step puts out a fire with none.
			fire.lit = lit
			fire.fuel = 60.0
			main.placed.at(fire.cell).lit = lit
			main.placed.at(fire.cell).fuel = 60.0
			bag.let_go()
			bag.tap_slot(at.call("resources:log"))
			await _frames(2)
			_check(bag._use.tooltip_text == ("[add_fuel]" if lit else "[light_the_fire]") and not bag._use.disabled,
				"a log feeds the fire or lights it: %s" % bag._use.tooltip_text)
		inv.remove("resources:log", 2)
		await _frames(2)
		bag.let_go()
		bag.tap_slot(at.call(meat))
		await _frames(2)
		_check(not pot.open() and bag._use.tooltip_text == "[lay_into_the_station]", "folded, the pot leaves the meat to the fire: %s" % bag._use.tooltip_text)
		bag._fold(true, pot.KEY)
		bag.let_go()
		pot.put(inv.slots[at.call(meat)])
		hud.toggle_bag()
		_check(pot.ids().is_empty() and inv.count(meat) == 1, "the window closed, the pot is empty and the bag has all")
		placed.take_away(fire)
		await _frames(3)
	for i in 2:
		skills[i].from_dict(had[i])
	main.settings.set_bag_switch("manual", by_hand)
	for held in kept:
		held.from_dict(kept[held])
	await _frames(3)


## The player's bag and the chests the tests before left near emptied, the bag window closed: bag -> what it held, for
## from_dict once the test is done.
func _bags_emptied(main: Node) -> Dictionary:
	var kept := {}
	for bag in [main.host.player.inventory] + main.session.placed.chests_near(main.host.player.position, 10.0):
		kept[bag] = bag.to_dict()
		bag.slots.fill(null)
		bag.changed.emit()
	if main.hud.bag.visible:
		main.hud.toggle_bag()
	return kept


## The bag window's panel and its storages' strips (InventoryWindow, the owner's layout 2026-12-22): what each switch
## says and what the buttons under it do then. The taps are a finger's, on a phone held upright, where the whole window
## is on the screen.
func _bag_panel(main: Node) -> void:
	var hud = main.hud
	var placed = main.session.placed
	var kept := _bags_emptied(main)
	for e: Dictionary in placed.stores_near(main.host.player.position, 10.0):
		placed.take_away(e)
	var feet := _bare_ground(main)
	var was := root.size
	root.size = Vector2i(400, 870)
	main.settings.set_bag_switch("manual", 0)
	hud.toggle_bag()
	hud.bag.show_tab("bag")
	await _frames(3)
	await _bag_switches(main)
	var box: Dictionary = placed.put("tools:travel_box", feet + Vector3i(3, 0, 0))
	await _bag_spread(main, box, feet)
	var chest: Dictionary = placed.at(feet + Vector3i(-4, 0, 0))
	placed.take_away(box)
	await _until(func() -> bool: return hud.bag.chests.size() == 1)
	await _bag_lock(main, chest)
	await _bag_line(main, chest)
	await _bag_mark(main)
	await _bag_mend(main, feet)
	await _bag_strips(main, chest, feet)
	await _bag_types(main, chest, feet)
	await _bag_order(main)
	await _bag_order_kept(main)
	await _bag_by_hand(main)
	await _bag_height(main)
	await _bag_one_size(main)
	_thing_links(main)
	await _bag_news(main)
	for what: String in ["lock", "manual", "sort", "auto", "put"]:
		main.settings.set_bag_switch(what, main.settings.DEFAULTS["bag_" + what])
	if hud.bag.visible:
		hud.toggle_bag()
	root.size = was
	for e: Dictionary in placed.stores_near(main.host.player.position, 10.0):
		placed.take_away(e)
	for held in kept:
		held.from_dict(kept[held])
	await _frames(3)


## The player's bag holding `things` (its slot -> the stack there) and no more, once the window's copy of it does too.
func _in_bag(main: Node, things: Dictionary) -> void:
	var inv = main.host.player.inventory
	inv.slots.fill(null)
	for i: int in things:
		inv.slots[i] = things[i].duplicate()
	inv.changed.emit()
	await _until(func() -> bool: return main.character.inventory.slots == inv.slots)
	await _frames(2)


## Presses control `b` with a finger, holds it there past the kit's HoldButton.HOLD_MS and lifts it over control `over`
## once its list is open (`over` is asked for then).
func _hold(b: Control, over: Callable) -> void:
	var at := func(c: Control) -> Vector2: return c.get_global_transform_with_canvas() * (c.size * 0.5)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at.call(b)
	press.global_position = press.position
	root.push_input(press)
	await _wait_ms(400)
	await _frames(2)
	var to: Control = over.call()
	var slide := InputEventMouseMotion.new()
	slide.position = at.call(to if to != null else b)
	slide.global_position = slide.position
	root.push_input(slide)
	await process_frame
	var lift := press.duplicate()
	lift.pressed = false
	lift.position = slide.position
	lift.global_position = slide.position
	root.push_input(lift)
	await _frames(2)


## Each switch goes round its states by taps, tells which it is in and is kept by the device; held, it lists them by name.
func _bag_switches(main: Node) -> void:
	var bag = main.hud.bag
	await _in_bag(main, {})
	for what: String in ["lock", "manual", "sort", "put"]:
		var b: Button = bag.switches.buttons[what]
		var n: int = b.states.size()
		var was: int = bag.switches.state(what)
		var right := true
		for i in range(1, n + 1):
			var heard := await _tap(b)
			var kept := ConfigFile.new()
			kept.load(main.settings.path)
			var k: int = (was + i) % n
			var said := int(kept.get_value("game", "bag_" + what, -1))
			# The sorting's last state is off: that is kept apart, and the order comes round to the first.
			var on: bool = kept.get_value("game", "bag_auto", true)
			right = right and heard and bag.switches.state(what) == k and b.state == k and b.tooltip_text == b.states[k][2] \
				and (said == k if what != "sort" else said == k % (n - 1) and on == (k < n - 1))
		_check(right, "switch «%s» goes round its %d states by taps, and the device keeps each" % [what, n])
	var put: Button = bag.switches.buttons.put
	var names := []
	await _hold(put, func() -> Control:
		if put.list == null:
			return null
		names.assign(put.list.rows.map(func(r: Array) -> String: return r[0].text))
		return put.list.rows[1][0])
	_check(names == ["[put_the_chosen]", "[put_everything]", "[put_each_to_its_like]"] and put.list == null
		and main.settings.bag_switch("put") == bag.BagSwitches.PUT_ALL, "held, it lists its states, and the finger lifted on one picks it: %s" % [names])
	await _hold(put, func() -> Control: return put)
	var open: bool = put.list != null
	await _tap(bag._info)
	_check(open and put.list == null and main.settings.bag_switch("put") == bag.BagSwitches.PUT_ALL,
		"let go on the switch the list stays, and a press beside it shuts it with nothing turned")
	var manual: Button = bag.switches.buttons.manual
	var sort: Button = bag.switches.buttons.sort
	var large: Array = [bag.panel.size, bag.switches.size]
	await _tap(manual)
	await _frames(2)
	_check(sort.disabled and bag._state_words.is_visible_in_tree() and bag._state_words.text.contains(Lang.t("[by_hand_on]")),
		"arranged by hand the bag has no order to pick, and the panel says so in words: %s" % bag._state_words.text)
	_check([bag.panel.size, bag.switches.size] == large, "and nothing grows for it: %s of %s" % [[bag.panel.size, bag.switches.size], large])
	await _tap(manual)
	await _frames(2)
	_check(not sort.disabled, "and with that off again it has")


## «Каждое к своему» (decision 236): «в хранилище» is off by a store of another kind (`box`) alone and with nothing to put
## away; by a chest a tap puts there all but what the lock keeps, a thing with no like in it too, and a message names it.
## The button of the chest's own strip puts there only what lies in it already.
func _bag_spread(main: Node, box: Dictionary, feet: Vector3i) -> void:
	var hud = main.hud
	var bag = hud.bag
	var inv = main.host.player.inventory
	var branch := "resources:branch"
	var stone := "resources:stone"
	var axe := "tools:stone_axe"
	var row: int = inv.HOTBAR
	main.settings.set_bag_switch("put", bag.BagSwitches.PUT_SPREAD)
	box.items.add(branch, 1)
	await _in_bag(main, {0: [branch, 3], row: [branch, 2], row + 1: [stone, 4], row + 2: [axe, 1]})
	var b: Button = bag._put_in
	await _until(func() -> bool: return bag.chests.size() == 1 and bag.chests[0].items.count(branch) == 1)
	bag.refresh()
	_check(bag.chests.size() == 1 and b.is_visible_in_tree() and b.disabled, "a store of another kind is no chest to spread the bag over")
	var chest: Dictionary = main.session.placed.put("tools:chest", feet + Vector3i(-4, 0, 0))
	await _until(func() -> bool: return bag.chests.size() == 2)
	await _frames(2)
	_check(not b.disabled and main.settings.bag_switch("lock") == 3 and b.tooltip_text == "[spread_all_but_the_first_row_and]",
		"an empty chest turns it on, the lock keeping the first row and the favourites as the game comes: %s" % b.tooltip_text)
	for id: String in [branch, stone]:
		main.settings.set_favourite(id, true)
	bag.refresh()
	await _frames(1)
	_check(b.disabled, "with nothing but favourites and tools it is off")
	for id: String in [branch, stone]:
		main.settings.set_favourite(id, false)
	chest.items.add(branch, 1)
	await _until(func() -> bool: return main.placed.at(chest.cell).items.count(branch) == 1)
	# The strips of the storages stand under the bag's own slots: those folded, they are on the screen.
	bag._fold(false, bag.OWN)
	await _bag_moved(bag)
	var own: Button = bag.chest_grids[bag.chests.find_custom(func(e: Dictionary) -> bool: return e.cell == chest.cell)].put
	_check(not own.disabled and own.tooltip_text == "[put_in_what_lies_here_but]" and await _tap(own), "with a branch in it the button of the chest's strip hears a tap")
	await _until(func() -> bool: return own.disabled)
	_check(chest.items.count(branch) == 3 and chest.items.count(stone) == 0 and inv.count(stone) == 4 and own.disabled
		and own.tooltip_text == "[nothing_like_it_lies_here]", "and puts there the branches alone, as nothing else lies there: %s" % [chest.items.slots])
	bag._fold(true, bag.OWN)
	await _bag_moved(bag)
	await _in_bag(main, {0: [branch, 3], row: [branch, 2], row + 1: [stone, 4], row + 2: [axe, 1]})
	_check(await _tap(b), "the panel's hears a tap")
	await _until(func() -> bool: return b.disabled)
	var words := Lang.f("[put_away_two]", [Items.title(branch), 2, Items.title(stone), 4])
	_check(chest.items.count(branch) == 5 and chest.items.count(stone) == 4 and inv.slots[0] == [branch, 3]
		and inv.slots.slice(row).filter(func(s: Variant) -> bool: return s != null) == [[axe, 1]] and box.items.count(branch) == 1 and b.disabled,
		"all past the first row goes into the chest, the stones with none in it too, but not the axe: %s" % [inv.slots])
	_check(hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return Lang.t(l.text) == words),
		"a message names what went: %s" % words)


## What the lock keeps in the bag in each of its states, as «в хранилище» puts everything into the `chest` and as it puts
## each thing to its like.
func _bag_lock(main: Node, chest: Dictionary) -> void:
	var bag = main.hud.bag
	var inv = main.host.player.inventory
	var branch := "resources:branch"
	var stone := "resources:stone"
	var axe := "tools:stone_axe"
	var row: int = inv.HOTBAR
	main.settings.set_favourite(stone, true)
	chest.items.slots.fill(null)
	for id: String in [branch, stone, axe]:
		chest.items.add(id, 1)
	var had: Dictionary = chest.items.to_dict()
	var left := {}
	for way: int in [bag.BagSwitches.PUT_ALL, bag.BagSwitches.PUT_SPREAD]:
		main.settings.set_bag_switch("put", way)
		left[way] = []
		for state in 4:
			main.settings.set_bag_switch("lock", state)
			chest.items.from_dict(had)
			await _in_bag(main, {0: [branch, 3], row: [stone, 4], row + 1: [axe, 1]})
			bag.refresh()
			await _frames(1)
			await _tap(bag._put_in)
			await _frames(3)
			left[way].append([branch, stone, axe].map(func(id: String) -> int: return inv.count(id)))
	_check(left[bag.BagSwitches.PUT_ALL] == [[0, 0, 0], [3, 0, 0], [0, 4, 0], [3, 4, 0]],
		"with the lock off everything goes; the first row, the favourites or both stay: %s" % [left])
	_check(left[bag.BagSwitches.PUT_SPREAD] == [[0, 0, 0], [3, 0, 1], [0, 4, 1], [3, 4, 1]],
		"to its like as well, but the tools go only with the lock off: %s" % [left])
	main.settings.set_favourite(stone, false)
	main.settings.set_bag_switch("lock", 3)


## The panel's line of buttons (InventoryWindow._show_line): each is for one thing, stands where it stood whatever is
## chosen and is off when there is nothing for it. The chosen stack into the `chest` and back, thrown away by a tap and
## one of it by a hold, destroyed by the second tap.
func _bag_line(main: Node, chest: Dictionary) -> void:
	var bag = main.hud.bag
	var inv = main.host.player.inventory
	var branch := "resources:branch"
	var row: int = inv.HOTBAR
	main.settings.set_bag_switch("put", bag.BagSwitches.PUT_ONE)
	chest.items.slots.fill(null)
	chest.items.changed.emit()
	await _in_bag(main, {0: ["tools:stone_axe", 1, 40], row: [branch, 6]})
	var line := [bag._destroy, bag._drop, bag._put_in, bag._all_out, bag._use]
	var off := func() -> Array: return line.map(func(b: Button) -> bool: return b.disabled)
	var stand := func() -> Array: return line.slice(0, 4).map(func(b: Button) -> Vector2: return b.global_position)
	bag.let_go()
	bag.refresh()
	await _frames(2)
	var at: Array = stand.call()
	_check(off.call() == [true, true, true, true, true] and bag._state_words.visible and not bag._facts.visible,
		"nothing chosen, an empty chest: every button is off, the panel says what the switches are at: %s" % [off.call()])
	bag.tap_slot(row)
	await _frames(2)
	_check(off.call() == [false, false, false, true, false] and stand.call() == at and bag._facts.visible,
		"with a stack chosen the same buttons, where they stood, work: %s" % [off.call()])
	await _tap(bag._put_in)
	await _until(func() -> bool: return bag.taken_from == bag.chests[0].items)
	_check(chest.items.count(branch) == 6 and inv.count(branch) == 0 and bag.taken_from == bag.chests[0].items,
		"the chosen stack goes into the chest and stays chosen there")
	await _frames(2)
	_check(bag._use.tooltip_text == "[take_from_the_chest]" and bag._drop.disabled and not bag._all_out.disabled and stand.call() == at,
		"there the main button takes it out, and nothing throws it away: %s" % bag._use.tooltip_text)
	await _tap(bag._link.button)
	_check(main.hud.book_open() and main.hud.book_window.card == ["item", branch], "the name of what lies in the chest opens its card too")
	main.hud.book_window.close()
	await _frames(2)
	await _tap(bag._use)
	await _until(func() -> bool: return bag.taken_from == null)
	_check(inv.count(branch) == 6 and chest.items.is_empty() and bag.taken_from == null,
		"out in the bag it is chosen no more, so a tap that goes on does nothing there")
	# Held, «Бросить» asks how many; a tap throws them all.
	var pick := func() -> void: bag.tap_slot(main.character.inventory.slots.find_custom(func(s: Variant) -> bool: return s != null and s[0] == branch))
	pick.call()
	await _frames(2)
	var counts := []
	await _hold(bag._drop, func() -> Control:
		if bag._drop.list == null:
			return null
		counts.assign(bag._drop.list.rows.map(func(r: Array) -> String: return r[0].text))
		return bag._drop.list.rows[0][0])
	await _until(func() -> bool: return main.character.inventory.count(branch) == 5)
	_check(counts == [1, 3, 6].map(func(n: int) -> String: return Lang.f("[drop_n]", [n])) and inv.count(branch) == 5,
		"held, it lists one, half and all, and the finger lifted on the first throws one: %s, %d left" % [counts, inv.count(branch)])
	await _frames(2)
	await _tap(bag._drop)
	await _until(func() -> bool: return main.character.inventory.count(branch) == 0)
	await _frames(2)
	_check(inv.count(branch) == 0 and bag.taken_from == null and off.call().slice(0, 3) == [true, true, true], "a tap throws the rest away")
	await _in_bag(main, {row: [branch, 2], row + 1: ["resources:stone", 1]})
	pick.call()
	await _frames(2)
	await _tap(bag._destroy)
	var asks: bool = inv.count(branch) == 2 and bag._asks.armed == bag._destroy and bag._destroy.tooltip_text == "[press_again_to_destroy_it]"
	bag.tap_slot(row + 1)
	await _frames(2)
	_check(asks and bag._asks.armed == null and bag._destroy.tooltip_text == "[destroy]", "«Уничтожить» asks first, and another stack chosen ends the asking")
	pick.call()
	await _frames(2)
	await _tap(bag._destroy)
	await _tap(bag._destroy)
	await _until(func() -> bool: return main.character.inventory.count(branch) == 0)
	_check(inv.count(branch) == 0 and inv.count("resources:stone") == 1, "the second tap destroys the stack")


## The mark of the chosen stack's things by its switch: none, a favourite, not picked up; off with nothing chosen.
func _bag_mark(main: Node) -> void:
	var bag = main.hud.bag
	var stone := "resources:stone"
	var row: int = main.host.player.inventory.HOTBAR
	var mark: Button = bag.switches.buttons.mark
	await _in_bag(main, {row: [stone, 3]})
	bag.let_go()
	bag.refresh()
	await _frames(2)
	_check(mark.disabled, "with nothing chosen there is nothing to mark")
	bag.tap_slot(row)
	await _frames(2)
	var seen := []
	for i in 3:
		await _tap(mark)
		await _frames(2)
		seen.append([main.settings.favourite(stone), main.settings.skips(stone), mark.state])
	_check(seen == [[true, false, 1], [false, true, 2], [false, false, 0]], "its taps go round a favourite, not picked up and none: %s" % [seen])


## The button that mends, joined to the main one (InventoryWindow._show_mend). Away from a workbench it sharpens the
## chosen tool with the whetstone in the bag; walked up to a bench that can mend it, the same button makes it whole. The
## stone itself sharpens the most worn tool, chosen in the bag or held in the hand.
func _bag_mend(main: Node, feet: Vector3i) -> void:
	var bag = main.hud.bag
	var c = main.controls
	var inv = main.host.player.inventory
	var placed = main.session.placed
	var axe := "tools:stone_axe"
	var pick := "tools:stone_pickaxe"
	var stone := "tools:whetstone"
	var row: int = inv.HOTBAR
	for e: Dictionary in placed.things.duplicate():
		if Items.get_item(e.item).repairs and placed.center(e).distance_to(main.host.player.position) < 10.0:
			placed.take_away(e)
	var things := {0: [axe, 1, 100], 1: [pick, 1, 50], row: [stone, 1]}
	for id: String in Items.get_item(axe).repair:
		things[row + things.size()] = [id, Items.get_item(axe).repair[id]]
	await _in_bag(main, things)
	# What is worn off and ground off the axe, the pickaxe and the stone.
	var state := func() -> Array:
		return [0, 1, row].map(func(i: int) -> Array: return [inv.worn(i), Inventory.ground_of(inv.slots[i])])
	var off := func(worn: int) -> int: return roundi(worn * float(Items.get_item(stone).sharpen_loss))
	bag.let_go()
	bag.tap_slot(row)
	await _frames(2)
	_check(not bag._repair.visible and bag._use.tooltip_text == "[sharpen_the_most_worn_tool]" and not bag._use.disabled,
		"the whetstone chosen, the main button sharpens: %s" % bag._use.tooltip_text)
	await _tap(bag._use)
	await _until(func() -> bool: return main.character.inventory.worn(0) == 0)
	_check(state.call() == [[0, off.call(100)], [50, 0], [1, 0]], "it sharpens the most worn tool alone, and the stone wears by one: %s" % [state.call()])
	_news({"mend/whetstone": "new"})
	bag.tap_slot(1)
	await _frames(2)
	_check(bag._repair.visible and bag._repair.tooltip_text == "[sharpen_with_a_whetstone]" and Dot.lit_in(bag._repair) == "new",
		"a worn tool chosen, the button beside sharpens it, lit while that is new")
	await _tap(bag._repair)
	await _until(func() -> bool: return main.character.inventory.worn(1) == 0)
	_check(state.call() == [[0, off.call(100)], [0, off.call(50)], [2, 0]] and NewsMarks.kind("mend/whetstone") == "",
		"pressed, it does, and is news no more: %s" % [state.call()])
	_news({})
	bag.tap_slot(0)
	await _frames(2)
	_check(bag._repair.visible and bag._repair.tooltip_text == "[repair_at_a_repair_station]", "a tool ground down waits for a workbench, sharp as it is")
	inv.slots[0] = [axe, 1, 100]
	inv.changed.emit()
	await _until(func() -> bool: return bag._repair.tooltip_text == "[sharpen_with_a_whetstone]")
	var bench: Dictionary = placed.put("tools:workbench", feet + Vector3i(3, 0, 0))
	await _until(func() -> bool: return bag._repair.tooltip_text == "[repair_at_a_repair_station]")
	_check(bag._repair.tooltip_text == "[repair_at_a_repair_station]", "with a workbench in reach the button of a worn tool mends at it")
	await _tap(bag._repair)
	await _until(func() -> bool: return main.character.inventory.worn(0) == 0)
	_check(state.call() == [[0, 0], [0, off.call(50)], [2, 0]] and not bag._repair.visible, "the bench gives the tool back whole: %s" % [state.call()])
	placed.take_away(bench)
	main.hud.toggle_bag()
	inv.slots[1] = [pick, 1, 50]
	inv.changed.emit()
	await _until(func() -> bool: return main.character.inventory.worn(1) == 50 and c.cooldown <= 0.0)
	var hands: Array = c.hands.duplicate()
	var active: int = c.active
	c.put_in_hand(stone, 0)
	_check(c.use_word() == "[sharpen]", "held, the stone's action button says so: %s" % c.use_word())
	c.act_in_front()
	await _until(func() -> bool: return main.character.inventory.worn(1) == 0)
	_check(state.call() == [[0, 0], [0, off.call(50)], [3, 0]], "and sharpens the most worn tool of the bag: %s" % [state.call()])
	c.hands = hands
	c.active = active
	main.hud.refresh_hands()
	main.hud.toggle_bag()
	bag.show_tab("bag")
	await _frames(3)


## The strip over each part of the list folds it, and its buttons are for that storage alone: put into it as the switch
## says, sort it, take all out of it, take it into the bag. «Забрать всё из хранилищ» asks first when several hold something.
func _bag_strips(main: Node, chest: Dictionary, feet: Vector3i) -> void:
	var bag = main.hud.bag
	var inv = main.host.player.inventory
	var branch := "resources:branch"
	var stone := "resources:stone"
	var axe := "tools:stone_axe"
	var row: int = inv.HOTBAR
	# Set down while the craft tab is open: its strip is made as the bag's tab shows again, not in a frame of the craft's.
	bag.show_tab("craft")
	var second: Dictionary = main.session.placed.put("tools:chest", feet + Vector3i(4, 0, 0))
	chest.items.slots.fill(null)
	second.items.slots.fill(null)
	second.items.add(stone, 2)
	await _in_bag(main, {row: [branch, 3]})
	await _until(func() -> bool: return bag.chests.size() == 2)
	await _frames(2)
	var waits: bool = bag.chest_grids.size() == 1
	bag.show_tab("bag")
	_check(waits and bag.chest_grids.size() == 2, "the strip of a chest come near under the craft tab waits for the bag's")
	await _frames(2)
	var g := func(e: Dictionary) -> Dictionary:
		return bag.chest_grids[bag.chests.find_custom(func(c: Dictionary) -> bool: return c.get("cell") == e.cell)]
	await _bag_unfolds(main, g.bind(chest), g.bind(second))
	var tall: float = bag.panel.size.y
	await _tap(bag._own_line)
	await _bag_moved(bag)
	_check(not bag._grid.is_visible_in_tree() and bag._own_line.is_visible_in_tree() and g.call(chest).grid.is_visible_in_tree(), "a tap on its strip folds the bag's own slots")
	for e: Dictionary in [chest, second]:
		await _tap(g.call(e).line)
		await _bag_moved(bag)
	_check(not g.call(chest).grid.is_visible_in_tree() and not g.call(second).grid.is_visible_in_tree() and bag.panel.size.y == tall,
		"and the chests' under theirs, the window as tall as it was: %.0f of %.0f" % [bag.panel.size.y, tall])
	main.settings.set_bag_switch("put", bag.BagSwitches.PUT_ALL)
	bag.refresh()
	await _frames(1)
	await _tap(g.call(second).put)
	await _until(func() -> bool: return main.character.inventory.count(branch) == 0)
	_check(second.items.count(branch) == 3 and chest.items.is_empty() and g.call(second).out.disabled == false and g.call(chest).out.disabled,
		"«в хранилище» of a strip puts into its own storage")
	second.items.slots.fill(null)
	second.items.slots[3] = [axe, 1]
	second.items.slots[5] = [stone, 2]
	second.items.changed.emit()
	await _until(func() -> bool: return second.items.slots[3] == null)
	_check(second.items.slots[0] != null and second.items.slots[1] != null and second.items.slots[3] == null, "a storage puts itself in order")
	await _store_order(main, second, g.bind(second))
	chest.items.add(branch, 4)
	await _frames(3)
	await _tap(bag._all_out)
	await _frames(2)
	var asks: bool = bag._asks.armed == bag._all_out and inv.is_empty() and bag._all_out.tooltip_text == "[press_again_to_take_all]"
	await _tap(bag._all_out)
	await _until(func() -> bool: return main.character.inventory.count(branch) == 4 and main.character.inventory.count(axe) == 1)
	_check(asks and chest.items.is_empty() and second.items.is_empty() and inv.count(stone) == 2,
		"out of two chests it asks first, and the second tap empties both")
	chest.items.add(stone, 1)
	await _frames(3)
	await _tap(bag._all_out)
	await _until(func() -> bool: return chest.items.is_empty())
	_check(chest.items.is_empty() and inv.count(stone) == 3 and bag._asks.armed == null, "out of one at once")
	second.items.add(stone, 5)
	await _frames(3)
	await _tap(g.call(second).out)
	await _until(func() -> bool: return second.items.is_empty())
	_check(second.items.is_empty() and inv.count(stone) == 8, "and a strip's own button empties its own at once")
	# The chest by the start of a server's world is everyone's (Land.everyones).
	main.land.peace.spots = [Vector2.ZERO, main.land.peace.spot_of(second)] as Array[Vector2]
	bag._make_chest_grids()
	_check(g.call(second).lift == null and g.call(chest).lift != null, "the start's own chest on a server has no button to take it")
	main.land.peace.spots = [] as Array[Vector2]
	bag._make_chest_grids()
	bag.refresh()
	await _frames(2)
	_check(not g.call(chest).grid.is_visible_in_tree() and g.call(chest).part.size.y == 0.0, "made anew, the strips are folded as they were")
	await _tap(g.call(second).lift)
	await _until(func() -> bool: return bag.chests.size() == 1 or main.character.inventory.count("tools:chest") == 1)
	await _frames(3)
	_check(inv.count("tools:chest") == 1 and main.session.placed.at(second.cell).is_empty(), "the last one takes the chest itself into the bag")
	for line: Control in [g.call(chest).line, bag._own_line]:
		await _tap(line)
		await _bag_moved(bag)
	_check(bag._grid.is_visible_in_tree() and g.call(chest).grid.is_visible_in_tree() and bag._folded.size() == 1, "another tap on a strip opens its part")
	bag._folded.clear()


## What a tap folds or opens in the bag's list (FoldPart) has moved to its end, and the list is let go of (ScrollKeep.put).
func _bag_moved(bag) -> void:
	await _until(func() -> bool: return not FoldPart.moves(bag.scroll))
	await _frames(4)


## A tap on a strip of the bag's list folds the slots under it and opens them again with a movement (FoldPart, the owner's
## ask 2026-12-26): the window stays as tall, the strips below only go one way, the cells follow one another. Slots opened
## past the foot of the list come into sight. A part tapped while another moves ends that one's way, and the bag shut
## leaves all as it was told. `chest_one` and `chest_two` give what the window keeps of the chests' strips
## (InventoryWindow.chest_grids), which are open.
func _bag_unfolds(main: Node, chest_one: Callable, chest_two: Callable) -> void:
	var bag = main.hud.bag
	var one: Dictionary = chest_one.call()
	var two: Dictionary = chest_two.call()
	var part: Control = bag._own_part
	bag.scroll.scroll_vertical = 0
	await _frames(1)
	var tall: float = bag.panel.size.y
	var whole: float = part.size.y
	var looks := func() -> Array: return bag.slots.map(func(c: Control) -> float: return c.modulate.a)
	var was: Array = looks.call()
	_news({"stores/fold": "better"})
	bag.refresh()
	var lit := [bag._own_line.get_meta("news", "")]
	for on: bool in [false, true]:
		var how := "opens" if on else "folds"
		await _tap(bag._own_line)
		_check(part.moving() and part.open == on, "a tap on the bag's strip %s its slots with a movement" % how)
		var way := []
		var in_turn := true
		while part.moving():
			way.append([part.size.y, one.line.global_position.y])
			var come: Array = part._rows.map(func(r: FoldPart.Row) -> float: return r.come)
			in_turn = in_turn and bag.panel.size.y == tall and range(1, come.size()).all(func(i: int) -> bool: return come[i] <= come[i - 1])
			await process_frame
		var one_way := range(1, way.size()).all(func(i: int) -> bool: return range(2).all(func(k: int) -> bool:
			return way[i][k] >= way[i - 1][k] if on else way[i][k] <= way[i - 1][k]))
		_check(way.size() > 3 and one_way and in_turn, "it %s one way, cell after cell, the window as tall: %s" % [how, way])
		await _frames(2)
		_check(part.size.y == (whole if on else 0.0) and bag._grid.is_visible_in_tree() == on and looks.call() == was, "then it stands %s" % ("whole" if on else "folded"))
	lit.append(bag._own_line.get_meta("news", ""))
	_check(lit == ["better", ""], "the strip is lit as made better till one is tapped: %s" % [lit])
	_news({})
	for g: Dictionary in [one, two]:
		await _tap(g.line)
		await _bag_moved(bag)
	_check(bag.scroll.scroll_vertical == 0 and not two.grid.is_visible_in_tree() and bag.panel.size.y == tall, "the chests folded, the list is at its top")
	await _tap(two.line)
	await _bag_moved(bag)
	var view: Rect2 = bag.scroll.get_global_rect().grow(1.0)
	_check(view.encloses(two.line.get_global_rect()) and view.encloses(two.cells.back().get_global_rect()) and (bag.scroll.scroll_vertical > 0 or bag.list.size.y <= bag.scroll.size.y),
		"the last chest's slots, opened at the foot of the list, come into sight: %d" % bag.scroll.scroll_vertical)
	two.line.pressed.emit()
	await _frames(2)
	var first: bool = two.part.moving()
	one.line.pressed.emit()
	_check(first and one.part.moving() and not two.part.moving() and not two.grid.is_visible_in_tree(), "another strip tapped meanwhile ends the movement of the first")
	await _frames(2)
	main.hud.toggle_bag()
	await _bag_moved(bag)
	main.hud.toggle_bag()
	await _frames(2)
	_check(chest_one.call().grid.is_visible_in_tree() and chest_one.call().part.open and not chest_two.call().part.open, "the bag shut on the way opens as it was left")
	bag._folded.clear()
	bag.refresh()
	await _frames(2)
	bag.scroll.scroll_vertical = 0
	await _frames(1)


## Storages near of several types stand under a heading each (StoreHeads, the owner's ask 2026-12-23): the ways at the end
## of the bag's strip lead to them, a button takes what is ready and leaves the bait, a tap folds them, and folded they
## stay, but for the one opened in the world while the window is open.
func _bag_types(main: Node, chest: Dictionary, feet: Vector3i) -> void:
	var hud = main.hud
	var bag = hud.bag
	var inv = main.host.player.inventory
	var placed = main.session.placed
	var brick: String = Crafting.get_recipe("tools:brick").makes
	var bait := "plants:carrot"
	await _in_bag(main, {})
	_check(bag.heads.heads.is_empty() and not bag._own_line._buttons.visible, "beside a chest alone there is no heading")
	var kiln: Dictionary = placed.put("tools:kiln", feet + Vector3i(4, 0, 0), {})
	var trap: Dictionary = placed.put("tools:trap", feet + Vector3i(0, 0, 3), {})
	kiln.items.add(brick, 3)
	trap.items.add(bait, 1)
	await _until(func() -> bool: return bag.chests.size() == 3 and not bag.chests[1].items.is_empty() and not bag.chests[2].items.is_empty())
	await _frames(4)
	var strip := func(e: Dictionary) -> Control:
		return bag.chest_grids[bag.chests.find_custom(func(c: Dictionary) -> bool: return c.cell == e.cell)].line
	var heads: Dictionary = bag.heads.heads
	var down := [bag._own_line, heads.keep.line, strip.call(chest), heads.make.line, strip.call(kiln), heads.catch.line, strip.call(trap)].map(bag.strip_top)
	_check(heads.size() == 3 and range(1, 7).all(func(i: int) -> bool: return down[i] > down[i - 1]), "each type stands under its heading: %s" % [down])
	await _tap(bag.heads._ways.make)
	var at_top := func() -> bool:
		# Or as near to it as what is under it lets the list go.
		var bar: ScrollBar = bag.scroll.get_v_scroll_bar()
		return absf(bag.scroll.scroll_vertical - minf(bag.strip_top(heads.make.line), bar.max_value - bar.page)) <= 1.0 and not bag.drag.moving()
	await _until(at_top)
	_check(at_top.call(), "the way to a type brings its heading to the top: %d" % bag.scroll.scroll_vertical)
	await _tap(heads.make.take)
	await _until(func() -> bool: return main.character.inventory.count(brick) == 3 and heads.make.take.disabled)
	_check(inv.count(brick) == 3 and kiln.items.is_empty() and heads.make.take.disabled and heads.catch.take.disabled and trap.items.count(bait) == 1,
		"its button takes what is ready there, and the bait is none of that")
	var shows := func(e: Dictionary) -> bool: return strip.call(e).is_visible_in_tree()
	await _tap(heads.make.line)
	await _bag_moved(bag)
	_check(not shows.call(kiln) and shows.call(chest) and main.settings.folds("make"), "a tap on the heading folds what stands under it")
	bag.scroll.scroll_vertical = 0
	await _frames(1)
	await _tap(bag.heads._ways.make)
	await _until(at_top)
	_check(shows.call(kiln) and at_top.call() and main.settings.folds("make"), "the way to a folded type opens it at the top of the list till the window shuts: %d" % bag.scroll.scroll_vertical)
	main.settings.set_folded("catch", true)
	hud.toggle_bag()
	hud.toggle_bag()
	await _frames(4)
	_check(not shows.call(kiln) and not shows.call(trap) and shows.call(chest), "opened anew, the window has them folded")
	hud.open_prop(main.placed.at(trap.cell))
	await _frames(4)
	_check(shows.call(trap) and not shows.call(kiln) and main.settings.folds("catch"), "the trap opened in the world shows all the same")
	bag.show_chest(main.placed.at(kiln.cell))
	await _frames(4)
	_check(shows.call(kiln) and bag.strip_top(strip.call(kiln)) < bag.strip_top(bag._own_line) and bag.heads.heads.keys() == ["keep", "catch"]
		and not bag.heads._peeked.has("make"), "and the kiln opened stands over the bag, under no heading, its type folded as it was")
	for type: String in ["make", "catch"]:
		main.settings.set_folded(type, false)
	for e: Dictionary in [kiln, trap]:
		placed.take_away(e)
	inv.remove(brick, 3)
	hud.toggle_bag()
	hud.toggle_bag()
	await _until(func() -> bool: return bag.chests.size() == 1)


## A chest near keeps itself in the bag's order (StoreOrder): the chosen stack is followed, another player's order of the
## same things is left, a stack moved inside by hand turns the sorting off; and «в хранилище» is pale while it is full.
## `e` holds an axe and two stones, and does again at the end; `strip` gives its entry of chest_grids.
func _store_order(main: Node, e: Dictionary, strip: Callable) -> void:
	var bag = main.hud.bag
	var inv = main.host.player.inventory
	var mirror = main.placed.at(e.cell).items
	var had: Array = e.items.slots.duplicate(true)
	var own: Array = inv.slots.duplicate(true)
	var axe := "tools:stone_axe"
	var stone := "resources:stone"
	var last: int = e.items.slots.size() - 1
	var same := func() -> bool: return mirror.slots == e.items.slots
	await _until(same)
	var order := Inventory.new(e.items.slots.size())
	var neat := func() -> bool:
		order.slots = e.items.slots.duplicate(true)
		order.sort(bag.switches.by(), 0, main.settings.favourite_list())
		return order.slots == e.items.slots and same.call()
	_check(neat.call(), "the server's chest and the window's copy lie alike: %s" % [e.items.slots])
	bag.tap_slot(mirror.slots.find_custom(func(s: Variant) -> bool: return s != null and s[0] == stone), bag.chests.find_custom(func(c: Dictionary) -> bool: return c.get("cell") == e.cell))
	e.items.slots[last] = ["tools:stone_pickaxe", 1]
	e.items.changed.emit()
	await _until(func() -> bool: return mirror.count("tools:stone_pickaxe") == 1 and neat.call())
	_check(neat.call() and bag.taken_from == mirror and bag._at >= 0 and mirror.slots[bag._at] == [stone, 2],
		"what comes takes its place, the chosen stack stays chosen: %s of %s" % [bag._at, e.items.slots])
	bag.let_go()
	e.items.slots.reverse()
	e.items.changed.emit()
	var laid: Array = e.items.slots.duplicate(true)
	await _until(same)
	await _wait_ms(250)
	_check(e.items.slots == laid and same.call(), "the same things in another's order are left so")
	bag._put(mirror, last, mirror, 1)
	await _until(func() -> bool: return e.items.slots[last] == null)
	laid = e.items.slots.duplicate(true)
	await _wait_ms(250)
	_check(not bag.switches.sorts() and e.items.slots == laid and e.items.slots[1] != null, "laid by hand in the chest, it stays so: %s" % [e.items.slots])
	main.settings.set_bag_switch("auto", 1)
	bag._turned("sort")
	await _until(neat)
	_check(neat.call(), "the order turned on again sorts it")
	# Full: axes everywhere but one stack of stones with room for five.
	var most := Items.stack_size(stone)
	e.items.slots.fill([axe, 1])
	e.items.slots[0] = [stone, most - 5]
	e.items.changed.emit()
	inv.slots.fill(null)
	inv.slots[inv.HOTBAR] = [stone, 5]
	inv.changed.emit()
	var put := func() -> Button: return strip.call().put
	await _until(func() -> bool: return mirror.count(axe) == last and main.character.inventory.count(stone) == 5)
	await _frames(3)
	_check(not put.call().disabled, "into a full chest all that goes onto its stacks can be put")
	inv.slots[inv.HOTBAR] = [stone, 6]
	inv.changed.emit()
	await _until(func() -> bool: return main.character.inventory.count(stone) == 6)
	await _frames(3)
	_check(put.call().disabled and put.call().tooltip_text == "[the_chest_is_full]", "but not what does not all go there")
	_check(not bag._put_in.disabled, "the panel's button puts the rest into the other chest")
	e.items.slots[last] = null
	e.items.changed.emit()
	await _until(func() -> bool: return mirror.slots.has(null))
	await _frames(3)
	_check(not put.call().disabled, "with a free slot it takes what fits")
	e.items.slots.assign(had)
	e.items.changed.emit()
	inv.slots.assign(own)
	inv.changed.emit()
	await _until(func() -> bool: return neat.call() and mirror.count(stone) == 2 and main.character.inventory.slots == inv.slots)
	await _frames(3)


## Lays `stack` into the last slot of the player's bag, as something that comes with the slots before it taken.
func _put_last(main: Node, stack: Array) -> void:
	var inv = main.host.player.inventory
	inv.slots[inv.slots.size() - 1] = stack
	inv.changed.emit()


## Whether the bag lies as the switch of its panel sorts it, the server's and the window's copy alike.
func _neat(main: Node) -> bool:
	var inv = main.host.player.inventory
	var switches = main.hud.bag.switches
	var neat := Inventory.new(inv.slots.size())
	neat.slots = inv.slots.duplicate(true)
	neat.sort(switches.by(), switches.first(), main.settings.favourite_list())
	return neat.slots == inv.slots and main.character.inventory.slots == inv.slots


## The bag puts itself in order as its window opens (the owner's pick 2026-12-22), past the hotbar row while that is
## locked, and keeps it whatever comes while its slots are on the screen (the user, 2026-12-25): what is chosen stays
## chosen where it goes. What comes under another tab waits for the bag's.
func _bag_order(main: Node) -> void:
	var hud = main.hud
	var bag = hud.bag
	var inv = main.host.player.inventory
	var row: int = inv.HOTBAR
	var stone := "resources:stone"
	var axe := "tools:stone_axe"
	hud.toggle_bag()
	await _in_bag(main, {1: [stone, 1], row + 1: [stone, 4], row + 3: [axe, 1], row + 5: [stone, 3]})
	var strewn: Array = inv.slots.duplicate(true)
	await _frames(4)
	_check(inv.slots == strewn, "shut, the bag lies as it is")
	hud.toggle_bag()
	await _frames(4)
	_check(_neat(main) and inv.slots[1] == [stone, 1] and inv.slots.slice(row).has([stone, 7]) and inv.slots.slice(row).has([axe, 1])
		and inv.slots.slice(row + 2).count(null) == inv.slots.size() - row - 2,
		"it is in order as it opens, stacks joined, the locked row as it was: %s" % [inv.slots])
	# The stones, last by kind, chosen: whatever comes takes a place before them or tops them up.
	var chosen := func() -> Variant: return bag.taken_from.slots[bag._at] if bag.taken_from != null else null
	bag.tap_slot(row + 1)
	_put_last(main, ["tools:stone_pickaxe", 1])
	await _until(func() -> bool: return main.character.inventory.count("tools:stone_pickaxe") == 1)
	await _until(_neat.bind(main))
	await _frames(2)
	_check(_neat(main) and chosen.call() == [stone, 7] and bag._at == row + 2 and bag.slots[row + 2].selected and not bag.slots[row + 1].selected,
		"what comes while it is open takes its place at once, and the stack chosen stays chosen: %s of %s" % [bag._at, inv.slots])
	_put_last(main, [stone, 5])
	await _until(func() -> bool: return main.character.inventory.count(stone) == 13 and _neat(main))
	await _frames(2)
	_check(chosen.call() == [stone, 12], "nor is it lost as more of it comes: %s" % [chosen.call()])
	bag.show_tab("craft")
	await _frames(2)
	_put_last(main, ["materials:cord", 2])
	await _until(func() -> bool: return main.character.inventory.count("materials:cord") == 2)
	await _wait_ms(250)
	var waits: bool = not _neat(main)
	bag.show_tab("bag")
	_check(waits and _neat(main), "what was made on the craft tab lies in its place as the bag's shows")
	bag.let_go()
	bag.refresh()
	await _tap(bag.switches.buttons.sort)
	_check(bag.switches.by() == "weight" and _neat(main), "another order picked is made at once: %s" % [inv.slots])
	main.settings.set_bag_switch("sort", 0)


## Nothing moves in the bag while a finger is on a slot of it, nor in a trade, whose offers name its slots. A bag lying in
## it keeps its strip and stays folded, wherever sorting takes it.
func _bag_order_kept(main: Node) -> void:
	var bag = main.hud.bag
	var inv = main.host.player.inventory
	var row: int = inv.HOTBAR
	var stone := "resources:stone"
	await _in_bag(main, {row: [stone, 4], row + 1: ["resources:branch", 2]})
	await _until(_neat.bind(main))
	var cell: Control = bag.slots[row]
	bag.slot_drag.press(-2, cell.get_global_transform_with_canvas() * (cell.size * 0.5), false)
	_put_last(main, ["tools:stone_axe", 1])
	await _wait_ms(250)
	var waits: bool = bag.slot_drag.pressed() and not _neat(main) and main.character.inventory.slots == inv.slots
	bag.slot_drag.cancel()
	await _until(_neat.bind(main))
	_check(waits and _neat(main), "under a finger nothing moves, and all does as it lifts")
	main.trade.trade = {"mine": []}
	_put_last(main, ["tools:stone_pickaxe", 1])
	await _wait_ms(250)
	waits = not _neat(main) and main.character.inventory.slots == inv.slots
	main.trade.trade = {}
	await _until(_neat.bind(main))
	_check(waits and _neat(main), "nor while a trade lasts")
	var sack := "tools:leather_bag"
	_put_last(main, [sack, 1, 0, {"slots": [["resources:flint", 6]]}])
	var in_it := func(e: Dictionary) -> bool: return e.item == sack
	await _until(func() -> bool: return bag.chests.any(in_it) and _neat(main))
	await _frames(2)
	var e: Dictionary = bag.chests.filter(in_it)[0]
	var was: int = e.cell
	bag._fold(false, bag._fold_key(e))
	bag.tap_slot(was)
	# By weight, a heavy thing goes before it.
	main.settings.set_bag_switch("sort", Inventory.SORTS.keys().find("weight"))
	_put_last(main, ["tools:chest", 1])
	await _until(func() -> bool: return _neat(main) and e.cell != was)
	await _frames(2)
	_check(e.cell != was and inv.slots[e.cell][0] == sack and bag.taken_from == main.character.inventory and bag._at == e.cell
		and bag._folded.has(bag._fold_key(e)) and bag.chests.any(func(c: Dictionary) -> bool: return is_same(c, e)),
		"a bag in the bag keeps its strip, folded as it was: from %d to %d" % [was, e.cell])
	bag._folded.clear()
	main.settings.set_bag_switch("sort", 0)


## Things moved about by hand stay where they are put: the bag stops sorting itself (the user, 2026-12-25), whether they
## are carried by a finger or by taps with «by hand» on; the panel's switch says so and turns it on again.
func _bag_by_hand(main: Node) -> void:
	var hud = main.hud
	var bag = hud.bag
	var inv = main.host.player.inventory
	var row: int = inv.HOTBAR
	var stone := "resources:stone"
	var axe := "tools:stone_axe"
	var sort: Button = bag.switches.buttons.sort
	var off: int = Inventory.SORTS.size()
	main.settings.set_bag_switch("sort", 1)
	bag._folded.clear()
	await _in_bag(main, {0: [axe, 1, 40], row: [stone, 4], row + 1: ["resources:branch", 2]})
	await _until(_neat.bind(main))
	var there: Array = inv.slots[row]
	# Within the locked row, and out of it: that is no order of the bag.
	bag._drag_dropped(bag.slots[0], bag.slots[2])
	await _until(func() -> bool: return main.character.inventory.slots[2] != null)
	_check(inv.slots[2] == [axe, 1, 40] and bag.switches.sorts(),
		"a stack carried within the locked row leaves the sorting on")
	var due: int = hud._toasts_due.size()
	bag._drag_dropped(bag.slots[row], bag.slots[row + 5])
	var said: bool = hud._toasts_due.size() != due
	await _wait_ms(250)
	var kept := ConfigFile.new()
	kept.load(main.settings.path)
	_check(inv.slots[row + 5] == there and inv.slots[row] == null and sort.state == off and not said and kept.get_value("game", "bag_auto") == false,
		"one carried to another cell stays there: the sorting is off, with no message: %s" % [inv.slots])
	hud.toggle_bag()
	hud.toggle_bag()
	inv.add("resources:fiber", 1)
	await _until(func() -> bool: return main.character.inventory.count("resources:fiber") == 1)
	await _wait_ms(250)
	_check(inv.slots[row + 5] == there and inv.count("resources:fiber") == 1 and bag._state_words.text.contains(Lang.t("[sort_off]")),
		"so it is as the bag is opened again and as things come: %s" % [inv.slots])
	await _tap(sort)
	_check(sort.state == 1 and _neat(main), "a tap on the switch puts the bag in the order it had: %s" % [inv.slots])
	# By taps, with «by hand» on.
	main.settings.set_bag_switch("manual", 1)
	bag.refresh()
	there = inv.slots[row]
	bag.tap_slot(row)
	bag.tap_slot(row + 6)
	await _until(func() -> bool: return main.character.inventory.slots[row + 6] != null)
	_check(inv.slots[row + 6] == there and inv.slots[row] == null and bag.taken_from == null and sort.disabled,
		"by hand a tap on a stack, then on a free slot, moves it there: %s" % [inv.slots])
	await _tap(bag.switches.buttons.manual)
	await _wait_ms(250)
	_check(inv.slots[row + 6] == there and not sort.disabled and sort.state == off, "and with that off again it lies as it was laid")
	# A chest is still sorted by its own button, in the order the bag had.
	_check(bag.switches.by() == "weight", "the chests keep their order: %s" % bag.switches.by())
	main.settings.set_bag_switch("auto", 1)
	main.settings.set_bag_switch("sort", 0)
	bag.refresh()


## The window stays round what it shows and as tall whatever is chosen; the panel's frame goes round the switches, which
## stand on the window itself, and is whole on the character's tab, where there are none.
func _bag_height(main: Node) -> void:
	var bag = main.hud.bag
	var row: int = main.host.player.inventory.HOTBAR
	await _in_bag(main, {0: ["tools:stone_axe", 1, 40], row: ["plants:apple", 3], row + 1: ["animals:spawning_sockeye", 12]})
	bag.let_go()
	bag.refresh()
	await _frames(2)
	var tall: float = bag.panel.size.y
	var talls := {}
	for i in [0, row + 1, row, row + 1]:
		bag.tap_slot(i)
		# In no frame on the way either.
		for f in 3:
			await _frames(1)
			talls[bag.panel.size.y] = bag._info.text
	_check(talls.keys() == [tall], "the window is as tall with a tool, food or a thing of a long name chosen as with nothing: %s of %.0f" % [talls, tall])
	_check(bag._link.get_global_rect().end.x <= bag.switches.global_position.x - 6 and bag._link.get_global_rect().encloses(bag._info.get_global_rect()),
		"that name wraps before the switches: %s, %s" % [bag._link.get_global_rect(), bag._info.get_global_rect()])
	var panel: Control = bag._bottom
	var cut: Vector2 = panel.get_theme_stylebox("panel").notch
	_check(cut == bag.switches.size + Vector2(6, 6) and bag.switches.global_position.y == panel.global_position.y
		and is_equal_approx(bag.switches.get_global_rect().end.x, panel.get_global_rect().end.x)
		and bag._info.get_global_rect().end.x <= bag.switches.global_position.x - 6,
		"the switches stand in a cut of the panel, its frame a gap from them, the name before it: %s of %s" % [cut, bag.switches.size])
	bag.show_tab("person")
	await _frames(2)
	_check(not bag.switches.is_visible_in_tree() and panel.is_visible_in_tree() and panel.get_theme_stylebox("panel").notch == Vector2.ZERO,
		"on the character's tab the panel is whole")
	await _in_bag(main, {})
	var wide: float = bag.panel.size.x
	bag.show_tab("bag")
	await _frames(2)
	_check(bag.panel.size.x == wide and bag._info.get_global_rect().end.x <= bag.switches.global_position.x - 6,
		"from there to an empty bag its words wrap before the switches, the window no wider: %.0f of %.0f" % [bag.panel.size.x, wide])
	# What is shown changes and comes back to the same height within one frame.
	bag._info.text = "1\n2\n3\n4"
	await _frames(3)
	tall = bag.panel.size.y
	bag._info.text = "1"
	bag._place()
	bag._info.text = "1\n2\n3\n4"
	await _frames(3)
	_check(bag.panel.size.y == tall and bag.panel.size.y == bag.panel.get_combined_minimum_size().y,
		"the window stays as tall as what it shows: %.0f of %.0f" % [bag.panel.size.y, bag.panel.get_combined_minimum_size().y])


## The window stands at one size on every tab, the character's (the user's ask, 2026-12-26), upright, on its side, at the
## foot of the screen and on a PC, whatever acts on the character, and its parts fill it.
func _bag_one_size(main: Node) -> void:
	var hud = main.hud
	var bag = hud.bag
	var was: Vector2i = root.size
	var vitals = main.host.player.vitals
	var wet: float = vitals.wet
	for shape: Array in [[Vector2i(1280, 720), bag.MIDDLE], [Vector2i(360, 800), bag.MIDDLE], [Vector2i(360, 800), bag.OVER_BAR],
			[Vector2i(360, 800), bag.TO_BOTTOM], [Vector2i(800, 360), bag.MIDDLE]]:
		root.size = shape[0]
		hud.set_low_windows(shape[1])
		await _frames(3)
		var sizes := {}
		for w: float in [wet, 0.6]:
			vitals.wet = w
			for tab: String in ["person", "bag", "craft", "person"]:
				bag.show_tab(tab)
				await _frames(3)
				sizes[bag.panel.size] = "%s, wet %.1f" % [tab, w]
				_check(bag.panel.size.is_equal_approx(bag.panel.get_combined_minimum_size()) and bag.panel.get_minimum_size().y >= bag.panel.size.y - 1.0,
					"the tab %s fills the window at %s: %s of %s" % [tab, shape, bag.panel.get_minimum_size(), bag.panel.size])
		_check(sizes.size() == 1, "the window is as large on every tab at %s: %s" % [shape, sizes])
	vitals.wet = wet
	hud.set_low_windows(bag.MIDDLE)
	root.size = was
	bag.show_tab("bag")
	await _frames(3)


## The chosen thing's link (ThingLink) with the name of every item in the room the bag gives it, on a phone upright and
## on its side: no wider than that, its label breaking the name into no more lines than were counted, and up to three of
## them as tall as the first line of the panel. A button, «?» and the arrow only with a card to open.
func _thing_links(main: Node) -> void:
	var link := ThingLink.new("[knowledge_book]", func() -> void: pass)
	main.hud.add_child(link)
	link.picture.texture = UiStyle.icon("book")
	var bad := []
	for room: int in [191, 138]:
		for id: String in Items.IDS:
			var title := "%s ×12" % Lang.t(Items.title(id))
			link.words.text = title
			link.fit(room, true, true)
			var takes := link.get_combined_minimum_size()
			var lines := link.words.get_line_count()
			if takes.x > room or lines > UiStyle.text_lines(title, room - 42) or lines <= 3 and takes.y > 32:
				bad.append([id, room, takes, lines])
	_check(bad.is_empty(), "every thing's name fits its room: %s" % str(bad.slice(0, 5)))
	# A fine find with its size and who got it: as much of that as three lines hold, the name alone at the worst.
	for room: int in [191, 138]:
		for id: String in Cards.OF:
			for who: String in ["", "Anna", "Constantine Petrov"]:
				var said: Array[String] = main.hud.bag.names_of_find(id, Specimens.text_of(Specimens.sizes(id)[2], who))
				link.fit_first(said, room, true, true)
				if link.get_combined_minimum_size().x > room or link.words.get_line_count() > ThingLink.LINES and link.words.text != said[-1]:
					bad.append([id, who, room, link.words.get_line_count()])
	_check(bad.is_empty(), "and that of every find with its size: %s" % str(bad.slice(0, 5)))
	var beetle: Array[String] = main.hud.bag.names_of_find("animals:stag_beetle", Specimens.text_of(870, "Anna"))
	link.fit_first(beetle, 191, true, true)
	_check(link.words.text == beetle[0] and link.words.get_line_count() == 2, "a size and a name that fit stand on the line under it: %s" %
		[link.words.get_line_count()])
	link.words.text = "Axe"
	# What stands on it, and how wide it is.
	var shown := func(pictured: bool, opens: bool, unread: bool) -> Array:
		link.picture.texture = UiStyle.icon("book") if pictured else null
		link.fit(138, opens, unread)
		return [link.button, link.picture, link._mark, link._arrow].map(func(c: Control) -> bool: return c.visible) \
			+ [link.get_combined_minimum_size().x - UiStyle.text_width("Axe")]
	_check(shown.call(true, true, true) == [true, true, true, true, 42.0], "a thing whose card was never opened: %s" % [shown.call(true, true, true)])
	_check(shown.call(true, true, false) == [true, true, false, true, 42.0], "one whose was: no «?», and as wide: %s" % [shown.call(true, true, false)])
	_check(shown.call(false, true, true) == [true, true, true, true, 42.0], "words alone that lead to the book: «?» in the place of a picture: %s" % [shown.call(false, true, true)])
	_check(shown.call(false, false, true) == [false, false, false, false, 0.0], "nothing to open: only words: %s" % [shown.call(false, false, true)])
	link.free()


## What is new about the switches (NewsMarks «bag/…»): a dot of each kind on the bag's button, on the tab «Сумка» while
## another is shown, the switches lit where the way ends. One turned is seen at once, the rest as the bag is shut.
func _bag_news(main: Node) -> void:
	var hud = main.hud
	var bag = hud.bag
	var lock: Button = bag.switches.buttons.lock
	var lit := func() -> Array: return bag.switches.buttons.values().map(func(b: Button) -> String: return Dot.lit_in(b))
	bag.show_tab("person")
	hud.toggle_bag()
	_news({"bag/lock": "changed", "bag/put": "new"})
	hud.paint_news()
	_check(Dot.shown(hud._bag_button) == ["new", "changed"], "new switches: a dot of each kind on the bag's button: %s" % [Dot.shown(hud._bag_button)])
	hud.toggle_bag()
	await _frames(1)
	_check(Dot.shown(hud._bag_button).is_empty() and Dot.shown(bag._bag_tab) == ["new", "changed"], "the bag open on another tab, they stand on «Сумка»")
	bag.show_tab("bag")
	await _wait_ms(400)
	_check(Dot.shown(bag._bag_tab).is_empty() and lit.call() == ["changed", "", "", "new", ""], "there the switches themselves are lit: %s" % [lit.call()])
	await _tap(lock)
	await _frames(1)
	_check(lit.call() == ["", "", "", "new", ""], "one turned is seen, the other keeps its light under the player's eyes: %s" % [lit.call()])
	hud.toggle_bag()
	_check(NewsMarks.kind("bag/put") == "" and Dot.shown(hud._bag_button).is_empty(), "the bag shut, it was seen too, and nothing leads there")
	# The link of what is chosen is there only at times: it is lit in either tab till pressed, and nothing leads to it.
	_news({"named/book": "new"})
	hud.paint_news()
	_check(Dot.shown(hud._bag_button).is_empty(), "the chosen thing's link new: no dot, which would lead to nothing")
	hud.toggle_bag()
	await _in_bag(main, {0: ["tools:stone_axe", 1, 40]})
	var links := func() -> Array: return [bag._link, bag.craft._link].map(func(l: Control) -> String: return l.button.get_meta("news", ""))
	bag.let_go()
	bag.tap_slot(0)
	bag.show_tab("craft")
	bag.craft.refresh_now()
	bag.show_tab("bag")
	await _frames(2)
	_check(links.call() == ["new", "new"], "but it is lit where it stands: %s" % [links.call()])
	await _tap(bag._link.button)
	hud.book_window.close()
	_check(links.call() == ["", ""], "till pressed in one of them: %s" % [links.call()])
	hud.toggle_bag()
	_news({})
	hud.paint_news()
	hud.toggle_bag()
	await _frames(1)


## Waits until `done` says so, 3 seconds at most: what the server changed reaches the window some frames later.
func _until(done: Callable, ms := 3000) -> void:
	var end := Time.get_ticks_msec() + ms
	while not done.call() and Time.get_ticks_msec() < end:
		await process_frame


## Whether the game was told how tame animal `a` of the session is kept (the news of the tame ones, Protocol.TAME, come
## at most every PlayerLink.TAMES_EVERY).
func _knows_tame(main: Node, a) -> bool:
	var seen = main.wildlife.by_id(a.id)
	return seen != null and seen.owner == a.owner and seen.food >= 0


## The yard by a finger: a tap on one's own hen opens its card (AnimalCard), whose buttons stroke it, call it and take
## it into the bag; a nest and a feeder are drawn with what is put into them.
func _yard_by_tap(main: Node) -> void:
	var c = main.controls
	var life = main.session.wildlife
	var bag = main.host.player.inventory
	var kept: Dictionary = bag.to_dict()
	bag.slots.fill(null)
	bag.changed.emit()
	c.active = 0
	c.hands[0] = ""
	var feet := Vector3i((main.player.position / main.CELL).floor())
	for z in range(feet.z - 3, feet.z + 4):
		for x in range(feet.x - 5, feet.x + 6):
			main.world.remove_tree(x, z)
			for y in range(feet.y - 1, feet.y + 4):
				main.world.set_cell(x, y, z, Mat.DIRT if y < feet.y else Mat.AIR)
	var nest: Dictionary = main.session.placed.put("animals:nest", feet + Vector3i(3, 0, 2))
	var feeder: Dictionary = main.session.placed.put("animals:feeder", feet + Vector3i(-3, 0, 2))
	var hen = life._add("animals:hen", (Vector3(feet) + Vector3(2.5, 0.0, 0.5)) * main.CELL, 2)
	hen.think = 1000.0
	hen.owner = main.session.actions.owner_id(main.host.player)
	hen.stay = hen.pos
	hen.food = 1.0
	hen.drink = 0.5
	main.session.yard.tell(hen)
	await _until(func() -> bool: return _knows_tame(main, hen))
	var seen = main.wildlife.by_id(hen.id)
	_check(seen != null and seen.owner == hen.owner and seen.food >= 0, "one's own hen is told to the game")
	var card = main.hud.animal
	var menu = main.hud.beast
	var pos: Vector2 = main.view.screen_of(seen.pos + Vector3(0.0, 0.3, 0.0))
	_mouse(pos, true)
	await _until(func() -> bool: return menu.is_open(), 2000)
	_mouse(pos, false)
	await _frames(3)
	_check(menu.is_open() and menu.animal == seen, "held, it opens its menu")
	_check(_rows_of(menu) == ["stroke", "follow", "take", "more"] and menu.rows()[0].main, "which strokes it, calls it, takes it and tells more: %s" % [_rows_of(menu)])
	menu.close()
	c.tap(0, pos)
	var until := Time.get_ticks_msec() + 6000
	while not seen.stroked and Time.get_ticks_msec() < until:
		await process_frame
	_check(not card.visible and not menu.is_open() and seen.stroked and main.props.yard_marks.says(seen) == "heart", "a tap strokes it, it shows a heart")
	main.hud.show_beast(seen, main.view.screen_of(seen.pos + Vector3(0.0, 0.3, 0.0)))
	await _pick_row(menu, "more")
	_check(card.visible and _button_in(card, "[stroke]").disabled, "«More» opens its card: stroked today, it waits for tomorrow")
	hen.food = 0.2
	main.session.yard.tell(hen)
	await _until(func() -> bool: return seen.food < 5)
	await _frames(2)
	_check(card.visible and seen.food < 5, "the open card follows how it is kept (%d)" % seen.food)
	_button_in(card, "[call]").pressed.emit()
	until = Time.get_ticks_msec() + 6000
	while seen.waits and Time.get_ticks_msec() < until:
		await process_frame
	_check(not hen.stay.is_finite() and not seen.waits and not card.visible,
		"called, it follows (stays at %s, told so %s, the card open %s)" % [hen.stay, seen.waits, card.visible])
	nest.items.add("animals:egg", 2)
	feeder.items.add("plants:grain", 30)
	await _frames(3)
	var looks: Dictionary = main.props._held_looks
	_check(looks.get(nest.cell) == [2, ""] and looks.get(feeder.cell) == [2, "plants:grain"],
		"the nest is drawn with its eggs, the feeder with its grain: %s" % [looks])
	# A bird right under the minimap of a screen held upright: its card goes under the finger, not over the map; a
	# window closes it.
	var hud = main.hud
	var shape: Vector2i = root.size
	root.size = Vector2i(360, 800)
	await _frames(2)
	var map_end: Vector2 = hud.minimap.position + hud.minimap.size
	hud.show_animal(seen, hud.position + (map_end + Vector2(-10.0, 60.0)) * hud.scale.x)
	await _frames(2)
	_check(card.visible and card.position.y > map_end.y + 60.0, "with no room under the minimap the card opens under the finger (at %s, the finger at %s of %s, the controls from %d)"
		% [card.position, map_end + Vector2(-10.0, 60.0), hud.size, hud.asks_bottom()])
	hud.toggle_bag()
	_check(hud.bag_open() and not card.visible, "the bag opened closes the card")
	hud.toggle_bag()
	root.size = shape
	await _frames(2)
	main.hud.show_beast(seen, main.view.screen_of(seen.pos + Vector3(0.0, 0.3, 0.0)))
	_check(_rows_of(menu).has("take"), "its menu takes it into the bag: %s" % [_rows_of(menu)])
	await _pick_row(menu, "take")
	until = Time.get_ticks_msec() + 6000
	while bag.count("animals:live_hen") == 0 and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(2)
	_check(bag.count("animals:live_hen") == 1 and main.wildlife.by_id(hen.id) == null, "in the bag, it is gone from the yard")
	main.session.placed.take_away(nest)
	main.session.placed.take_away(feeder)
	await _frames(2)
	_check(not looks.has(nest.cell) and not looks.has(feeder.cell), "things taken up are looked at no more")
	# The benchmark's yard (BenchFlock): so many birds round the player, of every breed, gone after the case.
	var before: int = life.animals.size()
	var flock = BenchFlock.make(main, 24, ["lays"])
	var breeds := {}
	for a in life.animals:
		if a.owner >= 0:
			breeds[a.tint] = true
	_check(flock != null and life.animals.size() == before + 24 and breeds.size() == 5, "24 birds of five breeds for the benchmark")
	if flock != null:
		flock.drop()
	for of: Array in [[["wool", "bears_days"], "animals:sheep"], [["milk"], "animals:cow"]]:
		flock = BenchFlock.make(main, 24, of[0])
		_check(flock != null and life.animals.size() == before + 24 and life.animals[-1].kind == of[1], "24 of %s for it too" % of[1])
		if flock != null:
			flock.drop()
	# Of every kind in turn: the yard's, the wild ones, the caves'.
	for of: String in ["yard", "wild", "cave"]:
		flock = BenchFlock.make(main, 24, [], of)
		var kinds := {}
		for a in life.animals.slice(before):
			kinds[a.kind] = true
		_check(flock != null and kinds.size() >= (4 if of == "cave" else 12) and not kinds.has("core:human"), "24 beasts of the %s: %s" % [of, kinds.keys()])
		if flock != null:
			flock.drop()
	_check(life.animals.size() == before, "and none of them left after it")
	# In their tack, with a load, a thing in the beak: nothing of it is left lying in the picture of the cases after.
	var lying := func() -> int: return main.world.drops.values().reduce(func(n: int, l: Array) -> int: return n + l.size(), 0)
	var lay: int = lying.call()
	for gives: Array in [["rides"], ["packs", "draws"], ["brings"], ["guards"]]:
		flock = BenchFlock.make(main, 12, gives)
		main.session.riding._look = 0.0
		await _until(func() -> bool: return main.session.riding.wearing.size() >= 12 or not (gives[0] in ["rides", "packs"]))
		var fell: Vector3 = main.player.position
		main.world.add_drop("materials:stone", fell, 0.0)
		if flock != null:
			flock.drop()
		await _wait_ms(300)
		_check(flock != null and lying.call() == lay, "nothing of 12 that %s is left on the ground: %d of %d" % [gives, lying.call(), lay])
	bag.from_dict(kept)
	bag.changed.emit()
	await _frames(2)


## A sheep in front shorn with the action button: with shears in the hand it says so, all four pieces of its wool go into
## the bag, and the sheep is seen shorn at once. A tap anywhere on so big a beast is a tap on it: it opens its card, with
## the shears in the hand it shears the wool grown again, walked up to first from afar, with hay in the hand it feeds.
func _shear_by_button(main: Node) -> void:
	var c = main.controls
	var life = main.session.wildlife
	var bag = main.host.player.inventory
	var kept: Dictionary = bag.to_dict()
	bag.slots.fill(null)
	bag.add("tools:iron_shears", 1)
	c.active = 0
	c.put_in_hand("tools:iron_shears", 0, false)
	var feet := Vector3i((main.player.position / main.CELL).floor())
	for z in range(feet.z - 3, feet.z + 4):
		for x in range(feet.x - 3, feet.x + 11):
			main.world.remove_tree(x, z)
			for y in range(feet.y - 1, feet.y + 4):
				main.world.set_cell(x, y, z, Mat.DIRT if y < feet.y else Mat.AIR)
	main.player.facing = "e"
	var ewe = life._add("animals:sheep", (Vector3(feet) + Vector3(2.3, 0.0, 0.5)) * main.CELL, 1)
	ewe.think = 1000.0
	ewe.owner = main.session.actions.owner_id(main.host.player)
	ewe.stay = ewe.pos
	ewe.food = 1.0
	ewe.drink = 1.0
	ewe.shorn_at = main.session.clock.now() - 10.0
	main.session.yard.tell(ewe)
	await _until(func() -> bool: return _knows_tame(main, ewe))
	var seen = main.wildlife.by_id(ewe.id)
	_check(seen != null and seen.wool == 0 and seen.gives == 10, "a sheep in its whole fleece")
	_check(c.action_name() == "[shear]", "with shears in the hand the button shears it: %s" % c.action_name())
	c.act_in_front()
	await _until(func() -> bool: return bag.count("animals:sheep_wool") >= 4 and seen.gives == 0, 6000)
	_check(bag.count("animals:sheep_wool") == 4 and seen.wool == 2 and seen.gives == 0,
		"four pieces of wool in the bag, and it stands there shorn (%d, look %d, %d grown)" % [bag.count("animals:sheep_wool"), seen.wool, seen.gives])
	_check(c.action_name() != "[shear]", "shorn, there is nothing to shear: %s" % c.action_name())
	c.put_in_hand("", 0, false)
	_check(c.action_name() == "[stroke]", "with nothing in the hand the button strokes it, one's own: %s" % c.action_name())
	c.put_in_hand("tools:iron_shears", 0, false)
	var card = main.hud.animal
	# Its back, well over the point a small one is tapped at.
	var back: Vector2 = main.view.screen_of(seen.pos + Vector3(0.0, main.creatures.looks[ewe.kind].body.y, 0.0))
	_check(c.tame_at(back) == seen, "a tap on its back is a tap on it")
	await _until(func() -> bool: return c.cooldown <= 0.0)
	c.tap(0, back)
	await _until(func() -> bool: return seen.stroked, 6000)
	main.hud.show_beast(seen, back)
	_check(seen.stroked and _rows_of(main.hud.beast).has("more") and not _rows_of(main.hud.beast).has("take"),
		"a tap strokes it, and its menu takes no sheep into the bag: %s" % [_rows_of(main.hud.beast)])
	main.hud.beast.close()
	# Hay in the hand: the same tap feeds it, once however long the finger is held.
	bag.add("resources:fiber", 3)
	c.put_in_hand("resources:fiber", 0, false)
	ewe.food = 0.2
	c.cooldown = 0.0
	c.tap(0, back)
	await _until(func() -> bool: return bag.count("resources:fiber") <= 2, 6000)
	_check(bag.count("resources:fiber") == 2 and ewe.food > 0.2 and not card.visible and not main.farm.on,
		"a tap with hay in the hand feeds it (%d left, %.2f)" % [bag.count("resources:fiber"), ewe.food])
	# Its wool grown again and farther than the hand reaches: a tap with the shears walks up to it and shears it.
	c.put_in_hand("tools:iron_shears", 0, false)
	ewe.shorn_at = main.session.clock.now() - 10.0
	ewe.pos += Vector3(6.0, 0.0, 0.0) * main.CELL
	ewe.stay = ewe.pos
	main.session.yard.tell(ewe)
	await _until(func() -> bool: return seen.gives == 10 and seen.pos.distance_to(ewe.pos) < 0.1, 6000)
	c.cooldown = 0.0
	c.tap(0, main.view.screen_of(seen.pos + Vector3(0.0, main.creatures.looks[ewe.kind].body.y, 0.0)))
	_check(c.tap_walk.walking(), "a tap with the shears on its back from afar walks up to it")
	await _until(func() -> bool: return bag.count("animals:sheep_wool") >= 8 and seen.gives == 0, 12000)
	_check(bag.count("animals:sheep_wool") == 8 and seen.wool == 2 and not card.visible,
		"and shears the wool it has grown again (%d)" % bag.count("animals:sheep_wool"))
	life._remove(ewe)
	bag.from_dict(kept)
	bag.changed.emit()
	await _frames(2)


## A cow in front milked with the action button and with a tap: with an empty bucket in the hand it says so, all her jugs go
## into the bag, the bucket stays as it was and her udder is seen milked at once; until it fills again the button strokes her
## and a tap opens her card. A bucket of water milks nobody.
func _milk_by_button(main: Node) -> void:
	var c = main.controls
	var life = main.session.wildlife
	var bag = main.host.player.inventory
	var kept: Dictionary = bag.to_dict()
	bag.slots.fill(null)
	bag.add("tools:bucket", 1)
	bag.add("tools:bucket_full", 1)
	c.active = 0
	c.put_in_hand("tools:bucket", 0, false)
	var feet := Vector3i((main.player.position / main.CELL).floor())
	for z in range(feet.z - 3, feet.z + 4):
		for x in range(feet.x - 3, feet.x + 11):
			main.world.remove_tree(x, z)
			for y in range(feet.y - 1, feet.y + 5):
				main.world.set_cell(x, y, z, Mat.DIRT if y < feet.y else Mat.AIR)
	main.player.facing = "e"
	var cow = life._add("animals:cow", (Vector3(feet) + Vector3(2.8, 0.0, 0.5)) * main.CELL, 1)
	cow.think = 1000.0
	cow.owner = main.session.actions.owner_id(main.host.player)
	cow.stay = cow.pos
	cow.food = 1.0
	cow.drink = 1.0
	cow.shorn_at = main.session.clock.now() - 10.0
	main.session.yard.tell(cow)
	await _until(func() -> bool: return _knows_tame(main, cow))
	var seen = main.wildlife.by_id(cow.id)
	_check(seen != null and seen.wool == 0 and seen.gives == 10, "a cow with her udder full")
	_check(c.action_name() == "[to_milk]", "with an empty bucket in the hand the button milks her: %s" % c.action_name())
	c.put_in_hand("tools:bucket_full", 0, false)
	_check(c.action_name() != "[to_milk]", "with a full one it does not: %s" % c.action_name())
	c.put_in_hand("tools:bucket", 0, false)
	c.act_in_front()
	await _until(func() -> bool: return bag.count("animals:milk") >= 4 and seen.gives == 0, 6000)
	_check(bag.count("animals:milk") == 4 and bag.count("tools:bucket") == 1 and seen.wool == 1 and seen.gives == 0,
		"four jugs of milk in the bag and the bucket empty as it was (%d and %d, look %d, %d grown)" % [bag.count("animals:milk"), bag.count("tools:bucket"), seen.wool, seen.gives])
	_check(c.action_name() == "[stroke]", "milked, she is stroked: %s" % c.action_name())
	var card = main.hud.animal
	var back: Vector2 = main.view.screen_of(seen.pos + Vector3(0.0, main.creatures.looks[cow.kind].body.y, 0.0))
	await _until(func() -> bool: return c.cooldown <= 0.0)
	c.tap(0, back)
	await _until(func() -> bool: return seen.stroked, 6000)
	main.hud.show_beast(seen, back)
	_check(seen.stroked and _rows_of(main.hud.beast).has("more") and not _rows_of(main.hud.beast).has("take"),
		"a tap with the bucket on one just milked strokes her, and her menu takes no cow into the bag: %s" % [_rows_of(main.hud.beast)])
	main.hud.beast.close()
	# Her udder full again; the hands are done with the four jugs first.
	cow.shorn_at = main.session.clock.now() - 10.0
	main.session.yard.tell(cow)
	await _until(func() -> bool: return seen.gives == 10 and c.cooldown <= 0.0, 8000)
	c.tap(0, back)
	await _until(func() -> bool: return bag.count("animals:milk") >= 8 and seen.gives == 0, 6000)
	_check(bag.count("animals:milk") == 8 and seen.wool == 1 and not card.visible,
		"with her udder full again the same tap milks her (%d)" % bag.count("animals:milk"))
	life._remove(cow)
	bag.from_dict(kept)
	bag.changed.emit()
	await _frames(2)


## A kiln tapped opens its slots over the bag's (decision 273): clay chosen in the bag goes into it by the main button with
## the picture of the brick it turns into, may be made tiles instead, comes back whole while it is not ready, and the
## bricks ready are taken out.
func _kiln_by_hand(main: Node) -> void:
	var hud = main.hud
	var bag = hud.bag
	var placed = main.session.placed
	var inv = main.host.player.inventory
	var kept := _bags_emptied(main)
	for e: Dictionary in placed.stores_near(main.host.player.position, 10.0):
		placed.take_away(e)
	var feet := _bare_ground(main)
	var was := root.size
	root.size = Vector2i(400, 870)
	var could := {}
	for skills in [main.host.player.skills, main.character.skills]:
		could[skills] = skills.to_dict()
		skills.gain("craft", 100000.0)
		skills.gain("build", 100000.0)
	var clay := "resources:clay"
	var kiln: Dictionary = placed.put("tools:kiln", feet + Vector3i(3, 0, -1), {"fuel": 3000.0})
	var row: int = inv.HOTBAR
	await _in_bag(main, {row: [clay, 12], row + 1: ["resources:stone", 5]})
	hud.open_prop(main.placed.at(kiln.cell))
	await _frames(4)
	_check(bag._tab == "bag" and bag.chests.size() == 1 and bag._station().get("cell") == kiln.cell
		and bag.chest_grids[0].grid.global_position.y < bag._grid.global_position.y, "a kiln tapped opens its slots over the bag's")
	bag.tap_slot(row + 1)
	await _frames(2)
	_check(bag._use.tooltip_text != "[lay_into_the_station]" and bag.slots[row + 1].fade < 1.0 and bag.slots[row].fade == 1.0,
		"a stone has nothing to do there and is dim: %s" % bag._use.tooltip_text)
	bag.tap_slot(row)
	await _frames(2)
	_check(bag._use.tooltip_text == "[lay_into_the_station]" and not bag._use.disabled, "clay chosen goes into the kiln by the main button: %s" % bag._use.tooltip_text)
	await _tap(bag._use)
	await _until(func() -> bool: return main.placed.at(kiln.cell).items.works.has(0))
	_check(inv.count(clay) == 0 and kiln.items.slots[0] != null and kiln.items.slots[0][0] == clay and kiln.items.made_of(0) == ["materials:brick", 12],
		"twelve clay lie in it to be bricks: %s" % [kiln.items.slots[0]])
	await _frames(2)
	_check(bag._info.text.contains(Lang.t(Items.title("materials:brick"))) and bag._use.tooltip_text == "[take_back_unfinished]"
		and bag._others.is_visible_in_tree() and bag._others.get_child_count() > 1, "it stays chosen there and says what it turns into: %s, %s" % [bag._info.text, bag._use.tooltip_text])
	_check(bag.chest_grids[0].cells[0].into != null, "its cell shows the brick in its corner")
	main.net.request(Protocol.WORK_TURN, [kiln.cell, 0, "materials:roof_tiles"])
	await _until(func() -> bool: return main.placed.at(kiln.cell).items.made_of(0)[0] == "materials:roof_tiles")
	_check(kiln.items.made_of(0) == ["materials:roof_tiles", 12] and kiln.items.slots[0][1] == 12, "made tiles instead")
	await _frames(2)
	await _tap(bag._use)
	await _until(func() -> bool: return main.character.inventory.count(clay) == 12)
	_check(inv.count(clay) == 12 and kiln.items.is_empty(), "taken back unfinished, the clay is whole: %d, %s, %s" % [inv.count(clay), kiln.items.slots[0], bag._use.tooltip_text])
	bag.tap_slot(main.character.inventory.slots.find_custom(func(s: Variant) -> bool: return s != null and s[0] == clay))
	await _frames(2)
	await _tap(bag._use)
	await _until(func() -> bool: return main.placed.at(kiln.cell).items.works.has(0))
	placed.spoil(1.0, false)
	await _until(func() -> bool: return main.placed.at(kiln.cell).items.works.is_empty())
	var made: String = Crafting.get_recipe(kiln.items.last_made[clay]).makes
	_check(kiln.items.count(made) == 12, "laid in again it is made what it was made last: %s" % made)
	await _tap(bag._all_out)
	await _until(func() -> bool: return main.character.inventory.count(made) == 12)
	_check(kiln.items.is_empty() and inv.count(made) == 12, "and what is ready is taken out by one button: %d, %s" % [inv.count(made), kiln.items.slots[0]])
	hud.toggle_bag()
	root.size = was
	placed.take_away(kiln)
	for held in kept:
		held.from_dict(kept[held])
	for skills in could:
		skills.from_dict(could[skills])
	await _frames(3)


## In a world of one's own the game asks the world's rules themselves about its copy of the character: they take it for the
## one the server plays, whose the land and the animals are. With no number of its own (v0.6.1737) it was a stranger there:
## a blueprint led over one's own land was red, and before one's own hen the button said «Hit».
func _own_number(main: Node) -> void:
	var c = main.controls
	var me: int = main.host.player.id
	_check(me > 0 and main.character.get("id") == me, "the game's copy of the character has the number of the server's: %s, %d" % [main.character.get("id"), me])
	var feet := _bare_ground(main)
	var land = main.session.territory
	var post: Dictionary = main.session.placed.put("tools:boundary_post", feet + Vector3i(-3, 0, 1), {"by": me})
	var claim: int = land.add_claim(me, post)
	var squares := {}
	for x in range(feet.x - 5, feet.x + 6):
		for z in range(feet.z - 2, feet.z + 3):
			squares[land.square_of(Vector3i(x, feet.y, z))] = true
	land._assign(squares.keys(), claim)
	main.build.enter("materials:planks")
	# Along the edge of the ground laid bare; a thing of the parts before may stand in some of the cells.
	var cells: Array[Vector3i] = []
	for x in range(feet.x - 5, feet.x + 6):
		cells.append(Vector3i(x, feet.y, feet.z - 2))
	var line := {"plan": "line", "first": cells[0], "last": cells[-1]}
	main.character._nagged.erase("claim")
	var drawn: Dictionary = main.build._sorted(line, cells)
	_check(not drawn.fit.is_empty() and not main.character._nagged.has("claim"),
		"a blueprint led over one's own land is not red, and nothing is said against it: %s" % [drawn])
	land.claims[claim].by = me + 98
	drawn = main.build._sorted(line, cells)
	_check(drawn.fit.is_empty() and drawn.blocked.size() == cells.size() and main.character._nagged.has("claim"), "over another's it is: %s" % [drawn])
	main.build.leave()
	main.session.placed._remove(post)
	var was: Array = c.hands.duplicate()
	var way: String = main.player.facing
	c.put_in_hand("", 0, false)
	main.player.facing = "e"
	var hen = main.session.wildlife._add("animals:hen", (Vector3(feet) + Vector3(1.6, 0.0, 0.5)) * main.CELL, 2)
	hen.think = 1000.0
	hen.food = 1.0
	hen.owner = me + 98
	_check(c.action_name() != "[stroke]", "another's hen is not stroked: %s" % c.action_name())
	hen.owner = me
	_check(c.action_name() == "[stroke]", "one's own hen is: %s" % c.action_name())
	main.session.wildlife._remove(hen)
	c.hands.assign(was)
	main.player.facing = way
	await _frames(2)


## A tap does what the thing under it is for, as the finger lifts from it: a scarecrow, where nothing is made, opens no empty
## craft tab, a workbench its own; a chest in the first square of one's own post opens, the post and the bare ground of its
## square start the marking; a thing on the ground and a raft wait for the lift too.
func _tap_answers(main: Node) -> void:
	var c = main.controls
	var hud = main.hud
	var placed = main.session.placed
	var me: int = main.host.player.id
	var size := root.size
	root.size = Vector2i(920, 1600)
	var pickup: int = main.settings.values.pickup
	main.settings.values.pickup = 3
	var touch: bool = c.touch
	c.set_touch(true)
	var was: Array = c.hands.duplicate()
	c.put_in_hand("", 0, false)
	if hud.bag.visible:
		hud.toggle_bag()
	var feet := _bare_ground(main)
	await _frames(4)
	# Where a thing stands on the screen; a finger pressed at `where` and lifted. The place is found once the hands are free:
	# the view may ride on while they are not.
	var on := func(e: Dictionary) -> Vector2: return main.view.screen_of(main.placed.center(e))
	var rested := func() -> bool: return c.cooldown <= 0.0
	var tap := func(where: Callable) -> void:
		await _until(rested)
		var pos: Vector2 = where.call()
		_touch(pos, true)
		await _frames(2)
		_touch(pos, false)
		await _frames(3)
	for spec: Array in [["tools:scarecrow", false], ["tools:bellows", false], ["tools:workbench", true]]:
		var e: Dictionary = placed.put(spec[0], feet + Vector3i(-3, 0, 0), {"by": me})
		await _frames(4)
		var target: Dictionary = main.gathering.target_at(on.call(e))
		_check(is_same(target.get("prop"), main.placed.at(e.cell)) and (main.gathering.act_of(target)[1] == "[craft_n2]") == spec[1],
			"the hint over %s names a craft: %s" % [spec[0], spec[1]])
		await tap.call(on.bind(e))
		_check(hud.bag.visible == spec[1], "a tap on %s opens the craft tab: %s" % spec)
		if hud.bag.visible:
			hud.toggle_bag()
		placed.take_away(e)
		await _frames(2)
	# One's own post with a chest beside it in its square.
	var land = main.session.territory
	var post: Dictionary = placed.put("tools:boundary_post", feet + Vector3i(2, 0, 0), {"by": me})
	land.add_claim(me, post)
	var chest: Dictionary = placed.put("tools:chest", Vector3i(post.cell.x ^ 1, feet.y, post.cell.z), {"by": me})
	await _until(func() -> bool: return main.land.has_own())
	await _frames(4)
	_check(main.land.is_post_square(chest.cell), "the chest stands in the post's square")
	await tap.call(on.bind(chest))
	_check(hud.bag.visible and is_same(hud.bag.chest_entry, main.placed.at(chest.cell)) and not main.land.painting,
		"a chest in the post's square opens, the marking does not start")
	if hud.bag.visible:
		hud.toggle_bag()
	placed.take_away(chest)
	await _frames(3)
	var ground := func(_e: Dictionary) -> Vector2: return main.view.screen_of(Vector3(chest.cell) * main.CELL + Vector3(0.25, 0.0, 0.25))
	# Where to tap, with nothing left standing before it (a crown to the south; the view moves with the land's marking).
	var open := func(where: Callable) -> Vector2:
		for k in 60:
			var at: Vector2 = where.call(post)
			var before: Dictionary = c.pick(at)
			if before.is_empty() or c._on_post_square(at, before):
				break
			main.world.set_cell(before.cell.x, before.cell.y, before.cell.z, Mat.AIR)
		return where.call(post)
	for at: Array in [["the post", on], ["the bare ground of its square", ground]]:
		open.call(at[1])
		var word: Array = c.words.hand_word(0, at[1].call(post))
		_check(word[0] == "[mark_the_land]", "the hint over %s says what a tap does: %s" % [at[0], word])
		await tap.call(open.bind(at[1]))
		_check(main.land.painting and not hud.bag.visible, "a tap on %s starts the marking" % at[0])
		await tap.call(open.bind(at[1]))
		var again: Vector2 = at[1].call(post)
		_check(not main.land.painting, "and another ends it: at %s, over %s, the interface there %s" % [again, c.pick(again), hud.covers(again)])
	placed.take_away(post)
	await _until(func() -> bool: return not main.land.has_own())
	# A thing on the ground, then a raft on the water: neither answers the finger as it lands.
	var inv = main.host.player.inventory
	var lies: Vector3 = (Vector3(feet) + Vector3(-1.5, 0.0, 0.5)) * main.CELL
	inv.remove("resources:flint", 99)
	main.world.add_drop("resources:flint", lies, 0.0, 1)
	await _frames(3)
	var there: Vector2 = main.view.screen_of(lies + Vector3(0.0, 0.1, 0.0))
	_touch(there, true)
	await _frames(3)
	_touch(there + Vector2(0.0, -400.0), false)
	await _frames(3)
	_check(inv.count("resources:flint") == 0, "a flint pressed and let go aside stays on the ground")
	_touch(there, true)
	await _frames(3)
	_check(inv.count("resources:flint") == 0, "nor is it taken as the finger lands on it")
	_touch(there, false)
	await _frames(3)
	_check(inv.count("resources:flint") == 1, "it is as the finger lifts from it")
	inv.remove("resources:flint", 1)
	for x in range(feet.x + 1, feet.x + 6):
		for z in range(feet.z - 2, feet.z + 3):
			main.world.set_cell(x, feet.y - 1, z, Mat.WATER)
	var rafts = main.session.actions.vessels
	var stood: Vector3 = main.player.position
	var raft: int = rafts.launch("tools:raft", (Vector3(feet) + Vector3(3.0, 0.0, 0.5)) * main.CELL, 0.0, 0).id
	await _until(func() -> bool: return main.boats.vessels.has(raft) and rested.call())
	await _frames(3)
	var deck: Vector2 = main.view.screen_of(main.boats.vessels[raft].at)
	_touch(deck, true)
	await _frames(3)
	_check(main.host.player.vessel == 0, "a raft is not sat in as the finger lands on it")
	_touch(deck, false)
	await _frames(3)
	_check(main.host.player.vessel == raft and not hud.bag.visible, "it is as the finger lifts, its cargo not opened")
	main.session.actions.leave_boat(main.host.player, stood)
	await _until(func() -> bool: return main.character.vessel == 0)
	main.player.position = stood
	main.host.place(stood)
	rafts.remove(raft)
	_bare_ground(main)
	c.hands.assign(was)
	c.set_touch(touch)
	main.settings.values.pickup = pickup
	root.size = size
	await _frames(2)


## The full slot's button «×N» of the craft tab (decision 237): at a kiln it stands in the place of «×5» with a full stack
## of what is made, a tap lays that many into the kiln with nothing queued, the line of the kiln under the recipe shows them on
## the way and takes them once ready, «Повторить последнее» lays one more in. At a dye vat the line is put away.
func _batch_by_button(main: Node) -> void:
	var hud = main.hud
	var world: WorldData = main.world
	var placed = main.session.placed
	var inv = main.host.player.inventory
	var kept := {}
	for bag in [inv] + placed.chests_near(main.host.player.position, 10.0):
		kept[bag] = bag.to_dict()
		bag.slots.fill(null)
		bag.changed.emit()
	if hud.bag.visible:
		hud.toggle_bag()
	var feet := Vector3i((main.player.position / main.CELL).floor())
	for z in range(feet.z - 3, feet.z + 4):
		for x in range(feet.x - 6, feet.x + 7):
			world.remove_tree(x, z)
			for y in range(feet.y - 1, feet.y + 5):
				world.set_cell(x, y, z, Mat.DIRT if y < feet.y else Mat.AIR)
	var kiln: Dictionary = placed.put("tools:kiln", feet + Vector3i(3, 0, -1), {"fuel": 3000.0})
	var vat: Dictionary = placed.put("plants:dye_vat", feet + Vector3i(-5, 0, -1))
	var brick := Crafting.get_recipe("tools:brick")
	for shop in [main.host.workshop, main.workshop]:
		shop.knowledge._known[brick.id] = true
	var stack := Items.stack_size(brick.makes)
	inv.add(brick.needs.keys()[0], int(brick.needs.values()[0]) * (stack + 6))
	await _frames(4)
	# The recipes of the station, by the hammer on the strip of its slots.
	hud.open_prop(main.placed.at(kiln.cell))
	hud.bag.show_station(main.placed.at(kiln.cell))
	await _frames(4)
	var craft = hud.bag.craft
	craft.choose_recipe(brick.id)
	await _frames(2)
	_check(craft._batch.is_visible_in_tree() and not craft._batch.disabled and craft._batch.text == "×%d" % stack
		and not craft._make_five.visible and craft._make_most.visible, "a kiln's recipe has a batch of a full stack in the place of «×5»: %s" % craft._batch.text)
	var lines: Array = craft._work._lines.filter(func(l: Dictionary) -> bool: return l.row.is_visible_in_tree())
	_check(lines.size() == 1 and is_same(lines[0].e, main.placed.at(kiln.cell)) and lines[0].take.disabled, "and a line for the kiln, empty yet")
	craft._batch.pressed.emit()
	await _frames(4)
	_check(kiln.items.works.size() == 1 and kiln.items.slots[0][1] == stack and main.host.workshop.queue.jobs.is_empty(),
		"a tap leaves it in the kiln, nothing is queued: %s" % [kiln.items.slots[0]])
	var line: Dictionary = craft._work._lines[0]
	_check(line.cells[0].slot.number == str(stack) and line.cells[0].slot.inactive and line.cells[0].share >= 0.0 and line.left.visible and line.take.disabled,
		"the line shows it on its way: %s" % line.cells[0].slot.number)
	_check(craft._batch.text == "×6", "with less to make it of the next one is less: %s" % craft._batch.text)
	# Fed, the line's flame tells more hours at once (CraftPanel._on_fire).
	var hours: String = line.fire.get_child(1).text
	inv.add("materials:charcoal", 1)
	await _frames(2)
	craft._feed.pressed.emit()
	await _frames(4)
	_check(line.fire.is_visible_in_tree() and kiln.fuel > 3000.0 and line.fire.get_child(1).text != hours,
		"fed, its fire burns on longer and the line says so: %s, then %s" % [hours, line.fire.get_child(1).text])
	craft._repeat()
	await _frames(4)
	_check(kiln.items.works.size() == 2 and kiln.items.slots[1][1] == 6, "«Повторить последнее» leaves one more batch")
	placed.spoil(main.host.workshop.alone_days(brick) * 1.01, false)
	# The line is drawn anew with the next look at the stations (CraftPanel.STATIONS_EVERY).
	var until := Time.get_ticks_msec() + 3000
	while line.take.disabled and Time.get_ticks_msec() < until:
		await process_frame
	_check(not line.take.disabled and not line.cells[0].slot.inactive and not line.left.visible, "their time gone by, they are ready")
	line.take.pressed.emit()
	await _frames(4)
	_check(kiln.items.is_empty() and inv.count(brick.makes) == stack + 6 and line.take.disabled, "and go into the bag by the line's button: %d" % inv.count(brick.makes))
	hud.open_prop(main.placed.at(vat.cell))
	await _frames(4)
	_check(craft.is_visible_in_tree() and not craft._work.is_visible_in_tree(), "at a dye vat no kiln's line is left standing")
	hud.toggle_bag()
	placed.take_away(kiln)
	placed.take_away(vat)
	for bag in kept:
		bag.from_dict(kept[bag])
	await _frames(3)


## The bag's cells shown again leave those that show the same as they are and follow every change of the others
## (optimization row 18, InventoryWindow._show_slots): a count, the slot chosen, a kind of thing chosen.
func _bag_cells(main: Node) -> void:
	var hud = main.hud
	var inv = main.host.player.inventory
	inv.add("resources:fiber", 2)
	if not hud.bag.visible:
		hud.toggle_bag()
	hud.bag.show_tab("bag")
	await _frames(3)
	var i: int = main.character.inventory.slots.find_custom(func(s: Variant) -> bool: return s != null and s[0] == "resources:fiber")
	if i < 0:
		_check(false, "the fiber given is in the bag's copy")
		return
	var cell = hud.bag.slots[i]
	var other = hud.bag.slots[main.character.inventory.slots.find(null)]
	var n: int = main.character.inventory.slots[i][1]
	_check(cell.number == "×%d" % n, "a cell shows its count: %s for %d" % [cell.number, n])
	var seen_other: Variant = other.seen
	inv.add("resources:fiber", 3)
	await _frames(3)
	_check(cell.number == "×%d" % (n + 3) and is_same(other.seen, seen_other),
		"a count changed is shown, an empty cell is left as it was: %s" % cell.number)
	hud.bag.tap_slot(i)
	await _frames(2)
	_check(cell.selected, "the slot chosen is lit")
	hud.bag.let_go()
	hud.bag.refresh()
	_check(not cell.selected, "and no longer once let go")
	var kinds: Array = hud.bag._kinds._keys
	var away := ""
	for k: String in kinds:
		if k != "" and k != Items.category("resources:fiber"):
			away = k
	if away != "":
		hud.bag._kinds.pick(away)
		await _frames(2)
		_check(cell.fade < 1.0, "a kind of thing chosen dims the others")
		hud.bag._kinds.pick("")
		await _frames(2)
		_check(cell.fade == 1.0, "and «all» shows them again")
	hud.toggle_bag()
	await _frames(2)


## A tool about to break blinks at each stroke (Hud._blink_worn): in the hand and in its cell of the hotbar. One that
## only lies there does not, whatever is left of it, nor do the cells of the bag's window, nor a watering can.
func _worn_blinks(main: Node) -> void:
	var hud = main.hud
	var inv = main.host.player.inventory
	var axe := "tools:stone_axe"
	var can := "tools:watering_can_full"
	var lasts: int = Items.get_item(axe).durability
	var slots: Array = inv.slots.duplicate()
	var hands: Array = main.controls.hands.duplicate()
	var active: int = main.controls.active
	inv.slots.fill(null)
	inv.slots[0] = Inventory.stack(axe, 1, roundi(lasts * 0.95))
	inv.slots[1] = Inventory.stack("tools:stone_pickaxe", 1, roundi(Items.get_item("tools:stone_pickaxe").durability * 0.95))
	inv.slots[2] = Inventory.stack(can, 1, roundi(Items.get_item(can).durability * 0.8))
	inv.changed.emit()
	await _frames(3)
	main.controls.put_in_hand(can, 1)
	main.controls.put_in_hand(axe, 0)
	hud.toggle_bag()
	hud.bag.show_tab("bag")
	await _frames(3)
	var cells: Array = [hud._hand_left, hud._hand_right] + hud.hotbar_slots + hud.bag.slots
	var blinking := func() -> Array: return range(cells.size()).filter(func(i: int) -> bool: return cells[i].is_processing())
	_check(hud._hand_left.fill < 0.1 and hud.hotbar_slots[1].fill < 0.1 and blinking.call().is_empty(),
		"tools about to break lie in the hand and in the bag, none blinks: %s" % [blinking.call()])
	inv.wear_tool(can, Items.get_item(can).durability)
	await _frames(3)
	_check(blinking.call().is_empty(), "nor does a watering can with a tenth of its water left: %s" % [blinking.call()])
	for stroke in 2:
		inv.wear_tool(axe, lasts)
		# How many times each cell turned red, by its number; red lasts a frame at the least, however slow.
		var red := {}
		var was := {}
		var since := Time.get_ticks_msec()
		while (red.is_empty() or not blinking.call().is_empty()) and Time.get_ticks_msec() - since < 20000:
			await process_frame
			for i in cells.size():
				if cells[i]._lit and not was.get(i, false):
					red[i] = red.get(i, 0) + 1
				was[i] = cells[i]._lit
		_check(red == {0: 1, 2: 1}, "a stroke with the axe: the hand's cell and the hotbar's first blink once, no other: %s" % [red])
	hud.toggle_bag()
	inv.slots = slots
	inv.changed.emit()
	main.controls.hands = hands
	main.controls.active = active
	hud.refresh_hands()
	await _frames(3)


## The scroll of the bag's list that shows the strip of chest `e` at the top, as far as the
## list scrolls; 0 while the strip is not there.
func _strip_scroll(bag, e: Dictionary) -> int:
	var i: int = bag.chests.find(e)
	if i < 0 or i >= bag.chest_grids.size():
		return 0
	var bar: ScrollBar = bag.scroll.get_v_scroll_bar()
	return roundi(clampf(bag.strip_top(bag.chest_grids[i].line), 0.0, maxf(bar.max_value - bar.page, 0.0)))


## A beast's body lying before the player is taken by a press of the action button, not
## by the button held on from what it did (the user's pick of 2026-11-21: Controls.front_body).
func _body_by_button(main: Node) -> void:
	main.build.leave()
	main.controls.hands[0] = ""
	main.controls.hands[1] = ""
	main.player.facing = "w"
	await _frames(3)
	var at: Vector3 = main.player.position + Vector3(-1.0, 0.0, 0.0)
	var key := WorldData.chunk_key(floori(at.x / main.CELL), floori(at.z / main.CELL))
	main.world.add_drop("animals:carcass", at, 0.0, {"n": 1, "body": "animals:boar"})
	main.actions.drops_changed.emit(key)
	await _frames(3)
	var inv = main.host.player.inventory
	var had: int = inv.count("animals:carcass")
	_check(main.controls.front_body() == "lies" and main.controls.action_name() == "[pick_up]",
		"a boar's body before the player is for the action button to pick up (%s)" % main.actions.front_kind(main.character))
	main.controls.held_on = true
	main.controls.action_held = true
	await _wait_ms(400)
	_check(inv.count("animals:carcass") == had, "the button held on from what it did does not take it")
	main.controls.action_held = false
	await _frames(2)
	main.controls.action_held = true
	await _wait_ms(400)
	main.controls.action_held = false
	_check(inv.count("animals:carcass") == had + 1 and main.actions.body_ahead(main.character).is_empty(),
		"a press of the action button takes it into the bag")


## The hint by the mouse pointer (PointerWords, Hud.show_action_tip; the user's picks 2026-12-17): each button's word for
## its hand, red where it can't be done, shown after a second in one frame or at once with the hint key's setting off
## only by the key; a click with a full bucket on a pit beside the player is pond work (Controls.pond_at).
func _pointer_hint(main: Node) -> void:
	root.size = Vector2i(1280, 720)
	main.build.leave()
	main.controls.set_touch(false)
	main.hud.touch = false
	if main.hud.bag.visible:
		main.hud.toggle_bag()
	await _frames(3)
	var c = main.controls
	var view = main.view
	var feet: Vector3i = c.feet()
	var screen := func(cell: Vector3i) -> Vector2:
		return view.container.global_position + view.image_of((Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * main.CELL) * view.view_scale
	var cap := func(key: String) -> String:
		var t := Lang.t(key)
		return t.left(1).to_upper() + t.substr(1)
	# A cell beside the player with nothing on it to gather or open (the chest set down earlier stands near).
	var side := Vector2i.ZERO
	for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
		var probe: Vector3i = Vector3i(feet.x + d.x, feet.y - 1, feet.z + d.y)
		if main.gathering.target_at(screen.call(probe)).is_empty() and main.gathering.target_at(screen.call(probe - Vector3i(0, 1, 0))).is_empty() \
				and main.world.is_solid(probe.x, probe.y, probe.z) and main.world.get_cell(probe.x, probe.y + 1, probe.z) == Mat.AIR \
				and c.pick(screen.call(probe)).get("cell") == probe:
			side = d
			break
	_check(side != Vector2i.ZERO, "a free cell beside the player for the pointer's hint")
	c.hands[0] = "plants:apple"
	c.hands[1] = "tools:drum"
	var near: Vector2 = screen.call(Vector3i(feet.x + side.x, feet.y - 1, feet.z + side.y))
	var words: Dictionary = c.words.at(near)
	var rows: Array = words.get("rows", [])
	_check(rows.size() >= 2 and rows[0][0] == "lmb" and rows[0][1] == cap.call("[eat]") and rows[1][0] == "rmb" and rows[1][1] == cap.call("[play_music]"),
		"the pointer's hint names each button's work: an apple eaten, a drum played (%s)" % [rows])
	c.hands[0] = ""
	c.hands[1] = ""
	# Bare ground far off, seen past the trees, with nothing on it to pick and no thing near.
	var far_ground := func(cell: Vector3i) -> bool:
		var at: Vector2 = screen.call(cell)
		return c.pick(at).get("cell") == cell and main.gathering.target_at(at, 24.0).is_empty() and main.actions.picking(cell) == "" \
			and main.actions.farm_kind(c.tool_record(), cell) == "" and not main.world.bushes.has(cell + Vector3i.UP)
	var far_cell := Vector3i.ZERO
	for k in 200:
		var col := Vector2i(feet.x - 12 + k % 25, feet.z - 9 + (k / 25) * 2)
		var cell := Vector3i(col.x, main.world.surface_y(col.x, col.y) - 1, col.y)
		if Vector2(col - Vector2i(feet.x, feet.z)).length() > 5.0 and far_ground.call(cell):
			far_cell = cell
			break
	rows = c.words.at(screen.call(far_cell)).get("rows", [])
	_check(far_cell != Vector3i.ZERO and not rows.is_empty() and rows[0] == ["lmb", cap.call("[walk_here]"), true]
		and not rows.any(func(r: Array) -> bool: return r[0] == "rmb"), "a click on ground far off walks there, whichever button (%s, %s)" % [far_cell - feet, rows])
	# Shown after a second in one frame, not at once.
	c.action_hints = true
	c.mouse_pos = near
	c.tip_clock = 1.0
	c.update_tip(0.0)
	_check(not main.hud.action_tip.visible, "the hint waits while the pointer has just come into the frame")
	await _wait_ms(1100)
	c.tip_clock = 1.0
	c.update_tip(0.0)
	_check(main.hud.action_tip.visible, "the hint shows after a second in one frame")
	c.action_hints = false
	await _wait_ms(1100)
	c.tip_clock = 1.0
	c.update_tip(0.0)
	_check(not main.hud.action_tip.visible, "with «Подсказки действий» off the hint shows only by its key")
	c.action_hints = true
	c.mouse_pos = Vector2(-1, -1)
	# As tall as its words take at once, whatever the words before them took: it does not jump over the hotbar.
	var tip = main.hud.action_tip
	var wide := "wide ".repeat(40)
	for n: int in [1, 3, 1, 2]:
		words = {"title": "", "rows": [["lmb", wide, true], ["rmb", wide, true], ["act", wide, true]].slice(0, n)}
		main.hud.show_action_tip(words)
		var tall: float = tip.size.y
		await _frames(2)
		main.hud.show_action_tip(words)
		_check(tall == tip.size.y and tall > n * 10.0, "a hint of %d lines stands at its height at once (%.0f, then %.0f)" % [n, tall, tip.size.y])
	main.hud.show_action_tip({})
	# A full bucket clicked on a one-cell pit beside the player pours into it: a side where the pit's floor shows
	# (nothing taller nearer the camera hides it).
	c.hands[0] = "tools:bucket_full"
	var was: String = main.player.facing
	var poured := false
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		var pit_cell := Vector3i(feet.x + d.x, feet.y - 1, feet.z + d.y)
		if not main.world.is_solid(pit_cell.x, pit_cell.y, pit_cell.z) or main.world.get_cell(pit_cell.x, pit_cell.y + 1, pit_cell.z) != Mat.AIR:
			continue
		var had: int = main.world.get_cell(pit_cell.x, pit_cell.y, pit_cell.z)
		main.world.set_cell(pit_cell.x, pit_cell.y, pit_cell.z, Mat.AIR)
		# The pit's far wall, which the camera sees (its floor hides behind the near rim).
		var pour: Vector2 = view.container.global_position + view.image_of((Vector3(pit_cell) + Vector3(0.5, 0.5, 0.05)) * main.CELL) * view.view_scale
		var hit: Dictionary = c.pick(pour)
		if not hit.is_empty() and hit.cell + hit.normal == pit_cell:
			main.player.facing = "n" if d.y > 0 else "s"
			var facing: String = main.player.facing
			_check(c.pond_at(pour) == "pour" and main.player.facing == facing,
				"a full bucket at a pit beside the player is poured by a click, the way faced left as it was")
			rows = c.words.at(pour).get("rows", [])
			_check(not rows.is_empty() and rows[0][1] == cap.call("[pour_water]"), "the hint says the bucket is poured (%s)" % [rows])
			poured = true
		main.world.set_cell(pit_cell.x, pit_cell.y, pit_cell.z, had)
		if poured:
			break
	_check(poured, "a pit beside the player whose floor the pointer reaches")
	c.hands[0] = ""
	main.player.facing = was
	await _frames(2)


## The right tool from the bag by itself (AutoTool, backlog 2л.1): stone with a shovel takes the strongest pickaxe,
## soft ground with bare hands a shovel, a rod stays, a tool gone from the bag is followed by the best of its class,
## and nothing changes with the setting off.
func _auto_tool(main: Node) -> void:
	main.build.leave()
	await _frames(2)
	var c = main.controls
	var inv = main.host.player.inventory
	for id in ["tools:stone_pickaxe", "tools:iron_pickaxe", "tools:wooden_shovel", "tools:bronze_axe", "tools:copper_axe"]:
		inv.add(id, 1)
	await _frames(3)
	var feet: Vector3i = c.feet()
	var cell := Vector3i(feet.x + 1, feet.y, feet.z)
	var had: int = main.world.get_cell(cell.x, cell.y, cell.z)
	c.active = 0
	c.hands[0] = "tools:wooden_shovel"
	c.hands[1] = ""
	main.world.set_cell(cell.x, cell.y, cell.z, Mat.STONE)
	_check(c.auto_tool.for_cell(cell) and c.hands[0] == "tools:iron_pickaxe",
		"stone tapped with a shovel takes the strongest pickaxe of the bag (%s)" % [c.hands])
	_check(not c.auto_tool.for_cell(cell) and c.hands[0] == "tools:iron_pickaxe", "a pickaxe that digs it stays")
	main.world.set_cell(cell.x, cell.y, cell.z, Mat.DIRT)
	c.hands[0] = ""
	_check(c.auto_tool.for_cell(cell) and c.hands[0] == "tools:wooden_shovel",
		"bare hands at soft ground take a shovel (%s)" % [c.hands])
	_check(not AutoTool.swappable("tools:fishing_rod") and AutoTool.swappable(""), "a rod stays in the hand, bare hands change")
	main.settings.values.auto_tool = false
	main.world.set_cell(cell.x, cell.y, cell.z, Mat.STONE)
	_check(not c.auto_tool.for_cell(cell) and c.hands[0] == "tools:wooden_shovel", "with the setting off the hand keeps its tool")
	main.settings.values.auto_tool = true
	main.world.set_cell(cell.x, cell.y, cell.z, had)
	# The axe in hand leaves the bag (broke): the other axe takes its place.
	c.hands[0] = "tools:bronze_axe"
	inv.remove("tools:bronze_axe", 1)
	await _frames(4)
	_check(c.hands[0] == "tools:copper_axe", "a tool gone from the bag is followed by one of its class (%s)" % [c.hands])
	for id in ["tools:stone_pickaxe", "tools:iron_pickaxe", "tools:wooden_shovel", "tools:copper_axe"]:
		inv.remove(id, 1)
	await _frames(3)
	c.hands[0] = ""
	c.hands[1] = ""


## A tap on ground beyond the reach walks the body onto it (TapWalk); the stick stops the walk.
func _tap_walk(main: Node) -> void:
	main.build.leave()
	main.controls.set_touch(true)
	if main.hud.bag.visible:
		main.hud.toggle_bag()
	await _frames(2)
	var c = main.controls
	c.active = 0
	c.hands[0] = ""
	var feet: Vector3i = c.feet()
	var facing: String = main.player.facing
	var cell := Vector3i(feet.x + 16, feet.y - 1, feet.z)
	var saved := {}
	for x in range(feet.x - 1, cell.x + 2):
		for z in range(feet.z - 2, feet.z + 14):
			for y in range(feet.y - 1, feet.y + 14):
				saved[Vector3i(x, y, z)] = main.world.get_cell(x, y, z)
				main.world.set_cell(x, y, z, Mat.DIRT if y == feet.y - 1 else Mat.AIR)
	await _frames(3)
	var center := (Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * WorldData.CELL
	var pos: Vector2 = main.view.screen_of(center)
	_check(c.pick(pos).get("cell") == cell, "a finger on the far cell picks it (%s, wanted %s)" % [c.pick(pos), cell])
	c.tap(0, pos)
	_check(c.tap_walk.walking() and not main.player.thinking(), "a tap on ground beyond the reach walks there, with no thought over the head")
	var until := Time.get_ticks_msec() + 8000
	while c.tap_walk.walking() and Time.get_ticks_msec() < until:
		await process_frame
	var at: Vector3i = c.feet()
	_check(not c.tap_walk.walking() and absi(at.x - cell.x) <= 1 and absi(at.z - cell.z) <= 1,
		"the body walked onto the ground tapped (at %s, the cell %s)" % [at, cell])
	_check(main.world.get_cell(cell.x, cell.y, cell.z) == Mat.DIRT, "far ground tapped is walked to, not dug")
	_far_obsidian(main, Vector3i(feet.x - 1, feet.y - 1, feet.z - 2), Vector3i(cell.x + 1, feet.y - 1, feet.z + 13))
	await _wait_ms(1500)
	# The stick stops a walk; then the body walks back, to stand where it stood for the next parts.
	var back := (Vector3(feet) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL + Vector3(0.0, 0.5, 0.0)
	c.tap_walk.start(back, 0.3 * WorldData.CELL, feet, func() -> void: pass)
	await _frames(2)
	var walked: bool = c.tap_walk.walking()
	c.bench_move = Vector2(0.0, 1.0)
	c.read_move()
	c.bench_move = Vector2.ZERO
	_check(walked and not c.tap_walk.walking(), "the stick stops the walk to a tap (walked %s)" % walked)
	c.tap_walk.start(back, 0.3 * WorldData.CELL, feet, func() -> void: pass)
	until = Time.get_ticks_msec() + 8000
	while c.tap_walk.walking() and Time.get_ticks_msec() < until:
		await process_frame
	_check(c.feet() == feet, "the walk back ends where the body stood (%s, %s)" % [c.feet(), feet])
	await _tap_walk_follow(main, feet)
	c.tap_walk.start(back, 0.3 * WorldData.CELL, feet, func() -> void: pass)
	until = Time.get_ticks_msec() + 8000
	while c.tap_walk.walking() and Time.get_ticks_msec() < until:
		await process_frame
	c.tap_walk.stop()
	main.player.facing = facing
	for k: Vector3i in saved:
		main.world.set_cell(k.x, k.y, k.z, saved[k])
	await _frames(2)


## In a tunnel under a lake taps dig, thirsty or not, up too (the user's report 2026-12-23): the wall lit behind the head
## where it shows, and the ceiling where the dark slice of the view in layers shows over it (Controls.pick_work).
func _tap_over_head(main: Node) -> void:
	var c = main.controls
	var feet: Vector3i = c.feet()
	var saved := {}
	for x in range(feet.x - 4, feet.x + 5):
		for z in range(feet.z - 5, feet.z + 5):
			for y in range(feet.y - 1, feet.y + 8):
				saved[Vector3i(x, y, z)] = [main.world.get_cell(x, y, z), main.world.is_natural(x, y, z)]
				var m: int = Mat.DIRT if y < feet.y + 5 else Mat.WATER if y < feet.y + 7 else Mat.AIR
				main.world.set_cell(x, y, z, Mat.AIR if z == feet.z and (y == feet.y or y == feet.y + 1) else m)
				main.world.set_natural(x, y, z, true)
	var thirst: float = main.host.player.vitals.water
	var facing: String = main.player.facing
	# With the mouse: a finger takes a thing two cells off (the campfire of an earlier part) for the wall beside it.
	var touch: bool = c.touch
	c.set_touch(false)
	main.host.player.vitals.water = 30.0
	c.active = 0
	c.hands[0] = "tools:wooden_shovel"
	await _frames(4)
	_check(main.chunks.layers_on and not c.action_name() in ["[have_a_drink]", "[fill_with_water]"],
		"a tunnel under a lake is seen in layers, the button does not drink there: %s" % c.action_name())
	var wall := feet + Vector3i(0, 1, -1)
	var ceiling := feet + Vector3i(0, 2, 0)
	var home: Vector3 = main.player.position
	# The middle of the wall's top, where the slice begins, and of its face; last the ceiling at the tunnel's far end, walked to.
	for spec: Array in [[ceiling, Vector3(0.5, 2.0, -0.5)], [wall, Vector3(0.5, 1.5, 0.0)], [ceiling + Vector3i(4, 0, 0), Vector3(4.5, 2.0, -0.5)]]:
		var cell: Vector3i = spec[0]
		var until := Time.get_ticks_msec() + 8000
		while c.cooldown > 0.0 and Time.get_ticks_msec() < until:
			await process_frame
		# The pointer aims after the wait: the picture may still glide after the body.
		var pos: Vector2 = main.view.screen_of((Vector3(feet) + spec[1]) * WorldData.CELL)
		var on: Dictionary = c.pick_work(pos, true, true)
		_check(on.get("cell") == cell and main.gathering.target_at(pos).is_empty(),
			"the pointer there is on %s: %s, a thing %s" % [cell - feet, on, main.gathering.target_at(pos)])
		c.tap(0, pos)
		c.cancel_stroke()
		_check(c.tap_walk.walking() == (cell.x - feet.x > 3), "the body walks to the far one alone (%s)" % [cell - feet])
		until = Time.get_ticks_msec() + 5000
		while main.world.get_cell(cell.x, cell.y, cell.z) != Mat.AIR and Time.get_ticks_msec() < until:
			await process_frame
		_check(main.world.get_cell(cell.x, cell.y, cell.z) == Mat.AIR and main.host.player.vitals.water <= 30.0,
			"a tap there digs it and does not drink (%s)" % [cell - feet])
	c.hands[0] = ""
	c.tap_walk.stop()
	main.player.position = home
	main.host.place(home)
	c.set_touch(touch)
	main.player.facing = facing
	main.host.player.vitals.water = thirst
	for k: Vector3i in saved:
		main.world.set_cell(k.x, k.y, k.z, saved[k][0])
		main.world.set_natural(k.x, k.y, k.z, saved[k][1])
	await _frames(2)


## Land for taps on what is far: level round the body, a lake three cells deep to the east, a wall of the land four cells
## high to the north. With it what a part does there: `ready(hand, bag)` puts the body back where it stood with that in the
## hand and the bag, `click(cell, face)` taps the middle of that face and says whether the body went for a walk, `there()`
## waits for its end, `off(cell)` is how far the body is from it in cells, `gone(cell)` whether it was dug. `_land_back`
## takes it all away.
func _far_land(main: Node) -> Dictionary:
	var c = main.controls
	var world: WorldData = main.world
	var who = main.host.player
	var land := {"kept": _bags_emptied(main), "touch": c.touch, "facing": main.player.facing, "home": main.player.position,
		"vitals": [who.vitals.water, who.vitals.satiety], "auto": main.settings.values.auto_tool, "saved": {}, "f": c.feet()}
	c.set_touch(false)
	c.active = 0
	c.hands.assign(["", ""])
	main.settings.values.auto_tool = true
	var f: Vector3i = land.f
	for e: Dictionary in (main.session.placed.things + main.session.placed.lights).duplicate():
		if absi(e.cell.x - f.x) <= 18 and absi(e.cell.z - f.z) <= 14:
			main.session.placed.take_away(e)
	for x in range(f.x - 14, f.x + 16):
		for z in range(f.z - 11, f.z + 26):
			world.remove_tree(x, z)
			for y in range(f.y - 6, f.y + 16):
				# South of the land only the crowns go, which hang over it in the picture.
				if z >= f.z + 9 and not world.get_cell(x, y, z) in [Mat.LEAVES, Mat.LOG]:
					continue
				var cell := Vector3i(x, y, z)
				land.saved[cell] = [world.get_cell(x, y, z), world.is_natural(x, y, z)]
				if z >= f.z + 9:
					world.set_cell(x, y, z, Mat.AIR)
					continue
				world.bushes.erase(cell)
				var lake := x >= f.x + 8 and absi(z - f.z) <= 4 and y >= f.y - 3 and y < f.y
				var wall := z <= f.z - 9 and y >= f.y and y < f.y + 4
				world.set_cell(x, y, z, Mat.WATER if lake else Mat.DIRT if y < f.y or wall else Mat.AIR)
				world.set_natural(x, y, z, not lake)
	await _frames(6)
	land.ready = func(hand: String, held: Array) -> void:
		c.tap_walk.stop()
		c.hands.assign(["", ""])
		who.inventory.slots.fill(null)
		for id: String in held:
			who.inventory.add(id, 1)
		who.inventory.changed.emit()
		main.player.position = land.home
		main.host.place(land.home)
		await _until(func() -> bool: return main.character.inventory.slots == who.inventory.slots and c.cooldown <= 0.0)
		c.hands[0] = hand
		await _frames(4)
	land.click = func(cell: Vector3i, face: Vector3i) -> bool:
		c.tap(0, main.view.screen_of((Vector3(cell) + Vector3(0.5, 0.5, 0.5) + Vector3(face) * 0.5) * WorldData.CELL))
		return c.tap_walk.walking()
	land.there = func() -> void: await _until(func() -> bool: return not c.tap_walk.walking(), 12000)
	land.off = func(cell: Vector3i) -> float:
		var p: Vector3 = main.player.position / WorldData.CELL
		return Vector2(cell.x + 0.5 - p.x, cell.z + 0.5 - p.z).length()
	land.gone = func(cell: Vector3i) -> bool: return world.get_cell(cell.x, cell.y, cell.z) != Mat.DIRT
	return land


func _land_back(main: Node, land: Dictionary) -> void:
	var who = main.host.player
	await land.ready.call("", [])
	who.vitals.water = land.vitals[0]
	who.vitals.satiety = land.vitals[1]
	for k: Vector3i in land.saved:
		main.world.set_cell(k.x, k.y, k.z, land.saved[k][0])
		main.world.set_natural(k.x, k.y, k.z, land.saved[k][1])
	for b in land.kept:
		b.from_dict(land.kept[b])
		b.changed.emit()
	main.settings.values.auto_tool = land.auto
	main.controls.set_touch(land.touch)
	main.player.facing = land.facing
	await _frames(4)


## A tap on what is far leads there and does there what it is for (FarTap, decision 293): the water is drunk and a skin
## filled at its edge, a wall and a lake's bed are dug from beside them by the tool of the bag that does it, a wall players
## built is only walked up to, ground only walked onto whatever the hand holds. Within three cells all is done at once.
func _far_taps(main: Node) -> void:
	var c = main.controls
	var world: WorldData = main.world
	var who = main.host.player
	var land: Dictionary = await _far_land(main)
	var f: Vector3i = land.f
	var home: Vector3 = land.home
	var ready: Callable = land.ready
	var click: Callable = land.click
	var there: Callable = land.there
	var off: Callable = land.off
	var gone: Callable = land.gone

	# Water.
	var mid := f + Vector3i(12, -1, 0)
	who.vitals.water = 30.0
	await ready.call("", [])
	_check(await click.call(mid, Vector3i.UP), "a tap on the middle of a lake far off walks there")
	await there.call()
	await _until(func() -> bool: return who.vitals.water > 31.0)
	_check(who.vitals.water > 31.0 and off.call(f + Vector3i(8, 0, 0)) <= 2.6, "and drinks from its edge (%.1f, %.1f cells off)" % [who.vitals.water, off.call(f + Vector3i(8, 0, 0))])
	await _until(func() -> bool: return c.cooldown <= 0.0)
	var drunk: float = who.vitals.water
	_check(not await click.call(mid + Vector3i(2, 0, 1), Vector3i.UP), "at the edge a tap on the far side of it walks nowhere")
	await _until(func() -> bool: return who.vitals.water > drunk)
	_check(who.vitals.water > drunk, "and drinks at once")
	await ready.call("tools:waterskin", ["tools:waterskin"])
	_check(await click.call(mid, Vector3i.UP), "with an empty skin in the hand it walks there too")
	await there.call()
	await _until(func() -> bool: return who.inventory.count("tools:waterskin_full") == 1)
	_check(who.inventory.count("tools:waterskin_full") == 1, "and fills it")
	who.vitals.water = 100.0
	await ready.call("tools:wooden_shovel", ["tools:wooden_shovel"])
	var bed := f + Vector3i(9, -4, 0)
	_check(await click.call(bed, Vector3i.UP), "a tap of a shovel on the bed of a lake far off, not thirsty, walks up to it")
	await there.call()
	await _until(gone.bind(bed))
	_check(gone.call(bed) and off.call(bed) <= 3.5 and main.player.position.y >= home.y - 0.6, "and digs it from the shore")

	# Walls.
	var wall := f + Vector3i(-3, 1, -9)
	await ready.call("", ["tools:wooden_shovel"])
	_check(await click.call(wall, Vector3i(0, 0, 1)), "a tap on a wall far off walks up to it")
	_check(not gone.call(wall), "before it is dug")
	await there.call()
	await _until(gone.bind(wall))
	_check(gone.call(wall) and off.call(wall) <= 2.5 and c.hands[0] == "tools:wooden_shovel",
		"and digs it there with the shovel of the bag (%.1f cells off, %s)" % [off.call(wall), c.hands])
	await _until(func() -> bool: return c.cooldown <= 0.0)
	var next := wall + Vector3i(2, 0, 0)
	_check(not await click.call(next, Vector3i(0, 0, 1)), "one within three cells is dug from where one stands")
	await _until(gone.bind(next))
	_check(gone.call(next), "at once")
	var built := f + Vector3i(3, 1, -9)
	world.set_natural(built.x, built.y, built.z, false)
	await ready.call("tools:wooden_shovel", ["tools:wooden_shovel"])
	_check(await click.call(built, Vector3i(0, 0, 1)), "a wall players built is walked up to")
	await there.call()
	await _wait_ms(700)
	_check(not gone.call(built) and off.call(built) <= 2.5, "and not taken down")
	await click.call(built, Vector3i(0, 0, 1))
	await _until(gone.bind(built))
	_check(gone.call(built), "but by a second tap")

	# Ground.
	await ready.call("tools:wooden_shovel", ["tools:wooden_shovel"])
	var near := f + Vector3i(-3, -1, 0)
	_check(not await click.call(near, Vector3i.UP), "ground three cells off is dug by a shovel from where one stands")
	await _until(gone.bind(near))
	_check(gone.call(near), "at once too")
	var far := f + Vector3i(-8, -1, 3)
	await ready.call("tools:wooden_shovel", ["tools:wooden_shovel"])
	_check(await click.call(far, Vector3i.UP), "ground far off is walked onto")
	await there.call()
	await _wait_ms(700)
	_check(not gone.call(far) and off.call(far) <= 1.2, "and not dug (%.1f cells off)" % off.call(far))
	var filled := f + Vector3i(-2, -1, 2)
	world.set_natural(filled.x, filled.y, filled.z, false)
	await ready.call("tools:wooden_shovel", ["tools:wooden_shovel"])
	_check(not await click.call(filled, Vector3i.UP), "so is loose earth players filled a pit with")
	await _until(gone.bind(filled))
	_check(gone.call(filled), "as fast")
	var planks := f + Vector3i(2, -1, 2)
	world.set_cell(planks.x, planks.y, planks.z, Mat.index("materials:planks"))
	world.set_natural(planks.x, planks.y, planks.z, false)
	await ready.call("tools:stone_axe", ["tools:stone_axe"])
	_check(await click.call(planks, Vector3i.UP), "a floor players laid is walked onto, a tool in the hand that takes it down or not")
	await there.call()
	await _wait_ms(700)
	_check(world.get_cell(planks.x, planks.y, planks.z) == Mat.index("materials:planks"), "and stays")

	# What is used where one stands.
	who.vitals.satiety = 40.0
	for spec: Array in [["plants:apple", func() -> bool: return who.vitals.satiety > 41.0], ["materials:planks", func() -> bool: return main.build.on],
			["plants:carrot_seeds", func() -> bool: return main.farm.on]]:
		await ready.call(spec[0], [spec[0]])
		_check(await click.call(far, Vector3i.UP) and not spec[1].call(), "with %s in the hand a tap on far ground walks there" % spec[0])
		await there.call()
		_check(off.call(far) <= 1.2 and not spec[1].call(), "and uses nothing")
		_check(not await click.call(far + Vector3i(2, 0, 0), Vector3i.UP), "a tap near walks nowhere")
		await _until(spec[1])
		_check(spec[1].call(), "but uses it")
		main.build.leave()
		main.farm.leave()

	await _land_back(main, land)


## The rarer of the far taps: a field's bed is watered and a ripe crop reaped from beside it, a tree with no axe walked up
## to, the ground beyond a fence walked onto and the walk not stopped at the fence, a pillar in a lake dug from the shore when
## the tool reaches it from there and said to be out of reach when not, a boat walked up to and sat in.
func _far_works(main: Node) -> void:
	var c = main.controls
	var world: WorldData = main.world
	var who = main.host.player
	var land: Dictionary = await _far_land(main)
	var f: Vector3i = land.f
	var ready: Callable = land.ready
	var click: Callable = land.click
	var there: Callable = land.there
	var off: Callable = land.off
	var gone: Callable = land.gone

	# A field.
	var dry := f + Vector3i(-8, -1, 2)
	var ripe := f + Vector3i(-8, -1, -2)
	for bed: Vector3i in [dry, ripe]:
		world.set_cell(bed.x, bed.y, bed.z, Mat.BED)
	world.set_field(ripe, ["plants:wheat", Plants.BY_ID["plants:wheat"].grow_days, 0.0])
	await ready.call("tools:watering_can_full", ["tools:watering_can_full"])
	_check(await click.call(dry, Vector3i.UP), "a tap of a full can on a dry bed far off walks up to it")
	await there.call()
	await _until(func() -> bool: return world.get_cell(dry.x, dry.y, dry.z) == Mat.BED_WET)
	_check(world.get_cell(dry.x, dry.y, dry.z) == Mat.BED_WET and off.call(dry) <= 2.5, "and waters it (%.1f cells off)" % off.call(dry))
	await ready.call("", ["tools:wooden_shovel"])
	_check(await click.call(ripe, Vector3i.UP), "a tap of the bare hand on a ripe crop far off walks up to it")
	await there.call()
	# What is reaped is sown anew by itself.
	await _until(func() -> bool: return not main.session.actions.ripe_at(ripe))
	_check(not main.session.actions.ripe_at(ripe) and c.hands[0] == "" and off.call(ripe) <= 2.5,
		"and reaps it, no shovel taken (%.1f cells off, %s)" % [off.call(ripe), c.hands])

	# A tree with no axe: walked up to, and an axe asked for there.
	var trunk := f + Vector3i(-10, 0, 4)
	Growth.place_young(world, trunk.x, trunk.y, trunk.z, Trees.index("plants:oak"))
	for x in range(trunk.x - 4, trunk.x + 5):
		for z in range(trunk.z - 4, trunk.z + 5):
			for y in range(trunk.y, trunk.y + 9):
				# The crown hangs before the trunk.
				if world.get_cell(x, y, z) == Mat.LEAVES:
					world.set_cell(x, y, z, Mat.AIR)
	await ready.call("tools:wooden_shovel", ["tools:wooden_shovel"])
	var says: Array = c.words.tap_word(trunk, Vector3i(0, 0, 1), true)
	_check(await click.call(trunk, Vector3i(0, 0, 1)) and says == ["[needs_an_axe_n2]", false], "a tap on a trunk far off with no axe walks to it: %s" % [says])
	await there.call()
	_check(off.call(trunk) <= 2.6 and world.trees.has(Vector2i(trunk.x, trunk.z)), "and stops beside it (%.1f cells off)" % off.call(trunk))
	world.remove_tree(trunk.x, trunk.z)
	for y in range(trunk.y, trunk.y + 9):
		world.set_cell(trunk.x, y, trunk.z, Mat.AIR)

	# A fence across: the ground beyond it is walked onto by the way round, the fence tapped by the finger's width or not.
	for z in range(f.z - 3, f.z + 6):
		main.session.placed.put("tools:fence", Vector3i(f.x - 6, f.y, z), {"turn": 1})
	await _frames(4)
	var beyond := f + Vector3i(-8, -1, 1)
	c.set_touch(true)
	await ready.call("", [])
	var thing: Dictionary = main.gathering.target_at(main.view.screen_of((Vector3(beyond) + Vector3(0.5, 1.0, 0.5)) * WorldData.CELL), 24.0)
	_check(thing.get("prop", {}).get("item") == "tools:fence", "the finger's width takes the fence before the ground beyond it: %s" % [thing.keys()])
	_check(await click.call(beyond, Vector3i.UP), "a tap on the ground beyond a fence walks")
	await there.call()
	_check(off.call(beyond) <= 1.2, "onto that ground, round the fence (%.1f cells off)" % off.call(beyond))
	c.set_touch(false)
	for e: Dictionary in main.session.placed.things.duplicate():
		if e.item == "tools:fence" and e.cell.x == f.x - 6:
			main.session.placed.take_away(e)

	# A pillar in the lake: walked toward as near as the shore, and dug from there with a tool that reaches it.
	var pillar := f + Vector3i(12, 1, 0)
	var talk: Array[String] = []
	for tool: String in ["tools:stone_axe", "tools:wooden_shovel"]:
		for y in range(f.y - 3, f.y + 2):
			world.set_cell(pillar.x, y, pillar.z, Mat.DIRT)
			world.set_natural(pillar.x, y, pillar.z, true)
		await ready.call(tool, [tool])
		main.hud.toasts.clear()
		_check(await click.call(pillar, Vector3i(0, 0, 1)), "a tap on a pillar in a lake walks toward it")
		await there.call()
		await _until(gone.bind(pillar), 1500)
		talk.assign(main.hud.toasts.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
		var reaches: bool = tool == "tools:wooden_shovel"
		_check(gone.call(pillar) == reaches and main.player.position.y >= land.home.y - 0.6 and ("[cant_get_there]" in talk) != reaches,
			"%s from the shore (%.1f cells off, %s)" % ["and digs it" if reaches else "and says it is out of the axe's reach", off.call(pillar), talk])

	# A boat moored: walked up to and sat in, its cargo in the bag among the chests near.
	for y in range(f.y - 3, f.y + 2):
		world.set_cell(pillar.x, y, pillar.z, Mat.WATER if y < f.y else Mat.AIR)
	var vessels = main.session.actions.vessels
	var boat: int = vessels.launch("tools:boat", Vector3(f.x + 11.5, f.y - 0.125, f.z + 0.5) * WorldData.CELL, PI * 0.5, 0).id
	vessels.of(boat).items.add("resources:flint", 3)
	await _until(func() -> bool: return main.boats.vessels.has(boat))
	await ready.call("", [])
	# By its bow, not its middle.
	c.tap(0, main.view.screen_of(main.boats.vessels[boat].at + Vector3(1.4 * WorldData.CELL, 0.0, 0.0)))
	_check(c.tap_walk.walking() and who.vessel == 0, "a tap on a boat far off walks to it")
	await there.call()
	await _until(func() -> bool: return main.character.vessel == boat)
	_check(who.vessel == boat and who.seat == 0 and not main.hud.bag.visible, "and sits in it")
	_check(main.boats.stores_near(main.player.position, 5.0, main.character.vessel).size() == 1, "its cargo stands among the chests near")
	main.session.actions.leave_boat(who, land.home)
	await _until(func() -> bool: return main.character.vessel == 0)
	# From a cliff right over it too: not the water under it is drunk from.
	var cliff := f + Vector3i(9, 6, 2)
	for y in range(f.y - 3, cliff.y):
		world.set_cell(cliff.x, y, cliff.z, Mat.DIRT)
	await ready.call("", [])
	main.player.position = (Vector3(cliff) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL
	main.host.place(main.player.position)
	await _frames(4)
	var down: Dictionary = c.far_tap.plan(main.view.screen_of(main.boats.vessels[boat].at))
	_check(down.get("thing", {}).get("vessel") == boat and down.word[0] == "[sit_down_n2]", "a boat under the cliff one stands on is walked down to: %s" % [down])
	vessels.remove(boat)

	await _land_back(main, land)


## A press held on a thing opens its card with all that can be done with it (ThingPress, ThingMenu; decision 293, the user's
## pick of 2026-12-25), and the lift does nothing then. A far thing is walked up to by a button of its card, as by a tap, once
## the finger lifts; a press slid off it goes where the ground under it is. In the build mode a press takes the thing to drag
## it and opens no card (the user's ask).
func _thing_cards(main: Node) -> void:
	var c = main.controls
	var hud = main.hud
	var who = main.host.player
	var placed = main.session.placed
	var land: Dictionary = await _far_land(main)
	var f: Vector3i = land.f
	var ready: Callable = land.ready
	var there: Callable = land.there
	var mine := {"by": who.id}
	var pickup: int = main.settings.values.pickup
	main.settings.values.pickup = 3
	var card = hud.thing
	var rested := func() -> bool: return c.cooldown <= 0.0
	var on := func(e: Dictionary) -> Vector2: return main.view.screen_of(main.placed.center(e))
	# A press at `where` held till a menu opens, some seconds at the most, and lifted: how long it took, ms, -1 with none.
	var hold := func(where: Callable) -> int:
		# The last card may lie over the place.
		hud.close_cards()
		await _until(rested)
		var pos: Vector2 = where.call()
		_mouse(pos, true)
		await _frames(2)
		var since := Time.get_ticks_msec()
		await _until(func() -> bool: return card.visible, 2500)
		var took := Time.get_ticks_msec() - since if card.visible else -1
		_mouse(pos, false)
		await _frames(3)
		return took
	var does := func() -> Array: return _rows_of(card)
	var choose := func(what: String) -> void:
		await _pick_row(card, what)
	var opened := func(e: Dictionary) -> bool: return hud.bag.visible and is_same(hud.bag.chest_entry, main.placed.at(e.cell))

	# A chest near.
	var chest: Dictionary = placed.put("tools:chest", f + Vector3i(-2, 0, 0), mine)
	chest.items.add("resources:flint", 1)
	await ready.call("", ["resources:flint"])
	# Past the row the lock keeps.
	var bag: Array = who.inventory.slots
	bag[hud.bag.switches.first()] = bag[0]
	bag[0] = null
	who.inventory.changed.emit()
	var took: int = await hold.call(on.bind(chest))
	_check(took >= 250 and card.visible and not hud.bag.visible, "a chest held a third of a second opens its menu, the lift no chest (%d ms)" % took)
	_check(_head_of(card)[1] == Lang.t(Items.title("tools:chest")) and _head_of(card)[2] == Lang.f("[taken_n_of_n]", [1, chest.items.slots.size()])
		and does.call() == ["tap", "spread", "move", "take"], "its name, how full it is and what can be done: %s, %s" % [_head_of(card)[2], does.call()])
	await choose.call("spread")
	await _until(func() -> bool: return chest.items.count("resources:flint") == 2)
	_check(chest.items.count("resources:flint") == 2 and who.inventory.count("resources:flint") == 0 and not card.visible,
		"the bag is put away by it, the card closes")
	await hold.call(on.bind(chest))
	_check(card.visible and _off_in(card, 1), "with nothing in the bag that button is off")
	await choose.call("tap")
	_check(opened.call(chest) and not card.visible, "the first button does what a tap does")
	hud.toggle_bag()
	await hold.call(on.bind(chest))
	await choose.call("move")
	_check(main.build.on and main.build.filter == main.build.tab_of("tools:chest") and not card.visible, "«Move» begins the build mode on the thing's tab")
	await _frames(4)
	_mouse(on.call(chest), true)
	await _wait_ms(800)
	_check(not card.visible and c._thing_stroke(c.stroke), "there a press takes the chest to drag it and opens no card (%s)" % [c.stroke])
	main.build.leave()
	_mouse(on.call(chest), false)
	await _frames(3)
	await hold.call(on.bind(chest))
	_check(card.visible, "back in the normal mode it does")
	placed.take_away(chest)
	await _until(func() -> bool: return not card.visible, 2000)
	_check(not card.visible, "the chest gone, its card closes")

	# A chest far off.
	var far: Dictionary = placed.put("tools:chest", f + Vector3i(-13, 0, 2), mine)
	await ready.call("", [])
	await hold.call(on.bind(far))
	_check(card.visible and not c.tap_walk.walking() and _flat_to(main, land.home) < 0.05, "a chest far off held opens its card where one stands")
	await choose.call("tap")
	_check(c.tap_walk.walking(), "its button walks up to it")
	await there.call()
	await _until(opened.bind(far))
	_check(opened.call(far) and _flat_to(main, land.home) > 0.5, "and opens it there")
	hud.toggle_bag()
	await ready.call("", [])
	_mouse(on.call(far), true)
	await _frames(3)
	_check(not c.tap_walk.walking(), "a press on it waits for the lift")
	_mouse(on.call(far), false)
	await _frames(3)
	_check(c.tap_walk.walking() and not card.visible, "lifted at once, it is walked up to")
	await there.call()
	await _until(opened.bind(far))
	_check(opened.call(far), "and opened")
	hud.toggle_bag()
	await ready.call("", [])
	_mouse(on.call(far), true)
	await _frames(3)
	var aside: Vector2 = main.view.screen_of((Vector3(f + Vector3i(-12, 0, -5)) + Vector3(0.5, 0.0, 0.5)) * main.CELL)
	_mouse_to(aside)
	await _frames(3)
	_check(c.tap_walk.walking() and not c.far_tap.follow.is_empty(), "a press slid off it onto the ground walks there: %s" % [c.far_tap.follow])
	_mouse(aside, false)
	await _frames(3)
	_check(c.far_tap.follow.is_empty() and not card.visible, "until it lifts")
	far.items.add("resources:flint", 3)
	await ready.call("", [])
	await hold.call(on.bind(far))
	await choose.call("take")
	_check(c.tap_walk.walking() and not placed.at(far.cell).is_empty(), "the button that takes it walks up to it as well")
	await there.call()
	await _until(func() -> bool: return placed.at(far.cell).is_empty())
	var carried: Array = who.inventory.slots.filter(func(s) -> bool: return s != null and s[0] == "tools:chest")
	_check(placed.at(far.cell).is_empty() and carried.size() == 1 and "resources:flint" in str(carried[0]), "and it is in the bag with what lay in it: %s" % [carried])

	# A boat: its cargo and the bag.
	var vessels = main.session.actions.vessels
	var boat: int = vessels.launch("tools:boat", Vector3(f.x + 11.5, f.y - 0.125, f.z + 0.5) * main.CELL, PI * 0.5, 0).id
	vessels.of(boat).items.add("resources:flint", 3)
	await _until(func() -> bool: return main.boats.vessels.has(boat))
	await ready.call("", [])
	var afloat := func() -> Vector2: return main.view.screen_of(main.boats.vessels[boat].at)
	await hold.call(afloat)
	_check(card.visible and does.call() == ["tap", "cargo", "take"] and _head_of(card)[2] == Lang.f("[cargo_n_of_n]", [1, 6]),
		"a boat held opens its card: %s" % [does.call()])
	await choose.call("cargo")
	await there.call()
	await _until(func() -> bool: return hud.bag.visible)
	_check(hud.bag.visible and hud.bag.chest_entry.get("vessel") == boat and who.vessel == 0, "its cargo opens beside the bag, no one sits in it")
	hud.toggle_bag()
	await hold.call(afloat)
	await choose.call("take")
	await _until(func() -> bool: return not main.boats.vessels.has(boat))
	_check(not main.boats.vessels.has(boat) and who.inventory.count("tools:boat") == 1, "and it is taken into the bag")

	# A campfire: fed, put out, taken apart.
	var fire: Dictionary = placed.put(placed.CAMPFIRE, f + Vector3i(3, 0, -2), {"by": who.id, "fuel": 60.0})
	await ready.call("", [])
	await hold.call(on.bind(fire))
	_check(does.call() == ["tap", "feed", "put_out"] and _off_in(card, 1) and _head_of(card)[2].ends_with(Lang.t("[no_fuel_in_the_bag]")),
		"a fire's card, with nothing to feed it: %s, %s" % [does.call(), _head_of(card)[2]])
	who.inventory.add("resources:branch", 1)
	await _until(func() -> bool: return not _off_in(card, 1))
	await choose.call("feed")
	await _until(func() -> bool: return fire.fuel > 200.0)
	_check(fire.fuel > 200.0 and card.visible, "a branch in the bag feeds it and the card stays (%.0f s)" % fire.fuel)
	await choose.call("put_out")
	await _until(func() -> bool: return not main.placed.at(fire.cell).lit)
	_check(not fire.lit and not card.visible, "it is put out")
	await hold.call(on.bind(fire))
	_check(does.call() == ["tap", "light", "apart"], "out, it is lit or taken apart: %s" % [does.call()])
	await choose.call("apart")
	await _until(func() -> bool: return main.placed.at(fire.cell).is_empty())
	_check(placed.at(fire.cell).is_empty(), "and taken apart by the last button")

	# A fireplace goes into the bag, once it is out.
	var hearth: Dictionary = placed.put("tools:fireplace", f + Vector3i(3, 0, -3), {"by": who.id, "fuel": 60.0})
	await ready.call("", [])
	await hold.call(on.bind(hearth))
	_check(does.call() == ["tap", "feed", "put_out", "move", "take"] and _off_in(card, 4) and not _off_in(card, 3),
		"a fireplace burning is not taken: %s" % [does.call()])
	await choose.call("put_out")
	await _until(func() -> bool: return not hearth.lit)
	await hold.call(on.bind(hearth))
	await choose.call("take")
	await _until(func() -> bool: return who.inventory.count("tools:fireplace") == 1)
	_check(who.inventory.count("tools:fireplace") == 1 and placed.at(hearth.cell).is_empty(), "put out, it is")

	# What only stands has a card too: a lantern is moved or taken, a fence only taken. On a table the candle is lit and put out.
	var lamp: Dictionary = placed.put("tools:lantern", f + Vector3i(2, 0, -3), mine)
	var fence: Dictionary = placed.put("tools:fence", f + Vector3i(-1, 0, -3), {"by": who.id, "turn": 1})
	var table: Dictionary = placed.put("tools:table", f + Vector3i(-4, 0, 1), {"by": who.id, "top": ["tools:table_candle", "", "", ""], "top_lit": 1})
	await ready.call("", [])
	await hold.call(on.bind(lamp))
	_check(card.visible and does.call() == ["move", "take"], "a lantern held opens its card: %s" % [does.call()])
	await choose.call("take")
	await _until(func() -> bool: return who.inventory.count("tools:lantern") == 1)
	_check(who.inventory.count("tools:lantern") == 1 and placed.at(lamp.cell).is_empty(), "and goes into the bag by it")
	await hold.call(func() -> Vector2: return main.view.screen_of(Placed.top_point(table, 0)))
	_check(card.visible and _head_of(card)[1] == Lang.t(Items.title("tools:table"))
		and _words_in(card)[0] == "%s: %s" % [Lang.capital("[put_out_n2]"), Lang.t(Items.title("tools:table_candle"))],
		"a table's card names what stands on it: %s, %s" % [card.target, _words_in(card)])
	await hold.call(on.bind(fence))
	_check(does.call() == ["take"], "a fence is taken: %s" % [does.call()])
	await choose.call("take")
	await _until(func() -> bool: return who.inventory.count("tools:fence") == 1)
	_check(who.inventory.count("tools:fence") == 1 and placed.at(fence.cell).is_empty(), "into the bag")
	placed.take_away(table)

	# A straw target: a tap takes the arrows in it, the last button itself.
	var target: Dictionary = placed.put("tools:straw_target", f + Vector3i(-3, 0, -1), {"by": who.id, "stuck": ["tools:arrow", "tools:arrow"]})
	await ready.call("", [])
	await hold.call(on.bind(target))
	_check(does.call() == ["tap", "move", "take"] and _words_in(card)[0] == Lang.t("[take_what_stuck]"),
		"a target's arrows and itself are taken apart: %s, %s" % [does.call(), _words_in(card)])
	await choose.call("tap")
	await _until(func() -> bool: return who.inventory.count("tools:arrow") == 2)
	_check(who.inventory.count("tools:arrow") == 2 and placed.at(target.cell).get("stuck") == [], "its arrows alone: %s" % [placed.at(target.cell)])
	await hold.call(on.bind(target))
	await choose.call("take")
	await _until(func() -> bool: return who.inventory.count("tools:straw_target") == 1)
	_check(who.inventory.count("tools:straw_target") == 1 and placed.at(target.cell).is_empty(), "and the target after them")

	# One's own post: its land's page, though one stands beside that land.
	var post: Dictionary = placed.put("tools:boundary_post", f + Vector3i(2, 0, 3), mine)
	main.session.territory.add_claim(who.id, post)
	await _until(func() -> bool: return main.land.has_own())
	await ready.call("", [])
	await hold.call(on.bind(post))
	_check(card.visible and does.call() == ["tap", "land", "unclaim"] and not main.land.painting, "one's own post held opens its card and marks no land: %s" % [does.call()])
	await choose.call("land")
	_check(hud.bag.visible and hud.bag._tab == "land" and hud.bag.land_page.claim().get("center") == post.cell and main.land.here().is_empty(),
		"its land's page opens from beside the land")
	hud.toggle_bag()
	_check(not hud.bag._land_tab.visible, "and is not kept once the window closes")
	await hold.call(on.bind(post))
	await choose.call("tap")
	_check(main.land.painting, "its first button marks the land")
	main.land.toggle_painting(false)
	await hold.call(on.bind(post))
	await choose.call("unclaim")
	await _wait_ms(300)
	_check(card.visible and main.land.has_own() and is_same(placed.at(post.cell), post), "the button that frees the land asks for a second press")
	await choose.call("unclaim")
	await _until(func() -> bool: return not main.land.has_own())
	_check(not card.visible and not main.land.has_own() and placed.at(post.cell).is_empty() and who.inventory.count("tools:boundary_post") == 1,
		"which takes the post into the bag")

	# What lies on the ground.
	var lies: Vector3 = (Vector3(f) + Vector3(-1.5, 0.0, 2.5)) * main.CELL
	main.world.add_drop("resources:flint", lies, 0.0, 2)
	await ready.call("", [])
	await hold.call(func() -> Vector2: return main.view.screen_of(lies + Vector3(0.0, 0.1, 0.0)))
	_check(card.visible and does.call() == ["tap"] and who.inventory.count("resources:flint") == 0, "a flint on the ground held opens its card: %s" % [does.call()])
	await choose.call("tap")
	await _until(func() -> bool: return who.inventory.count("resources:flint") == 2)
	_check(who.inventory.count("resources:flint") == 2, "and is picked up by its button")
	# A note there is read by a tap, so the bag has a button of its own.
	var words := Notes.make("tools:note", who.id, "Аня", "Вода у ели")
	main.world.add_drop("tools:note", lies, 0.0, Inventory.drop_data(Inventory.stack("tools:note", 1, 0, null, Inventory.NORMAL, words)))
	await ready.call("", [])
	await hold.call(func() -> Vector2: return main.view.screen_of(lies + Vector3(0.0, 0.1, 0.0)))
	_check(card.visible and does.call() == ["tap", "take"], "a note on the ground is read or taken: %s" % [does.call()])
	await choose.call("take")
	await _until(func() -> bool: return who.inventory.count("tools:note") == 1)
	var got: Array = who.inventory.slots.filter(func(s) -> bool: return s != null and s[0] == "tools:note")
	_check(got.size() == 1 and Inventory.text_of(got[0]) == words, "taken, it keeps its words: %s" % [got])

	main.settings.values.pickup = pickup
	await _land_back(main, land)


## Obsidian on basalt far off, laid on the level ground from cell `from` to cell `to` and taken away again: worth a walk
## for the work, as a tree is, with a tool in hand that breaks it off, else only ground to walk onto.
func _far_obsidian(main: Node, from: Vector3i, to: Vector3i) -> void:
	var c = main.controls
	var found: Array[Vector3i] = []
	for x in range(from.x, to.x + 1):
		for z in range(from.z, to.z + 1):
			main.world.set_cell(x, from.y, z, Mat.index("resources:basalt"))
			main.world.set_natural(x, from.y, z, true)
			if main.actions.deposit_at(Vector3i(x, from.y, z)) != "":
				found.append(Vector3i(x, from.y, z))
	_check(not found.is_empty(), "obsidian lies somewhere on so much basalt")
	for cell: Vector3i in found.slice(0, 1):
		c.hands[0] = "tools:steel_pickaxe"
		var hit := {"cell": cell, "normal": Vector3i.UP}
		var steel: Dictionary = c.far_tap._to_cell(hit, true)
		c.hands[0] = "tools:iron_pickaxe"
		var iron: Dictionary = c.far_tap._to_cell(hit, true)
		_check(steel.has("near") and steel.then.is_valid() and iron.has("onto"),
			"obsidian far off is walked up to for the work with a tool that breaks it alone (%s, %s)" % [steel, iron])
	c.hands[0] = ""
	for x in range(from.x, to.x + 1):
		for z in range(from.z, to.z + 1):
			main.world.set_cell(x, from.y, z, Mat.DIRT)


## A press on far ground held on (FarTap.follow): the body follows the ground under the pointer as it moves, until
## the press is let go. The mouse's press, as a finger's would be (a touch needs a finger on the screen).
func _tap_walk_follow(main: Node, feet: Vector3i) -> void:
	var c = main.controls
	c.set_touch(false)
	var a := (Vector3(feet) + Vector3(10.5, 0.0, 0.5)) * WorldData.CELL
	var pos: Vector2 = main.view.screen_of(a)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = pos
	press.global_position = pos
	Input.parse_input_event(press)
	await _frames(3)
	_check(c.tap_walk.walking() and not c.far_tap.follow.is_empty(), "a press held on far ground walks and follows (%s)" % c.far_tap.follow)
	await _wait_ms(400)
	var b := (Vector3(feet) + Vector3(5.5, 0.0, 8.5)) * WorldData.CELL
	var move := InputEventMouseMotion.new()
	move.position = main.view.screen_of(b)
	move.global_position = move.position
	Input.parse_input_event(move)
	var until := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < until and (c.far_tap.follow.is_empty() or c.far_tap.follow.cell.z < feet.z + 5):
		await process_frame
	_check(not c.far_tap.follow.is_empty() and c.far_tap.follow.cell.z >= feet.z + 5 and c.tap_walk.walking(),
		"the walk turns after the pointer moved (%s)" % c.far_tap.follow)
	var lift := press.duplicate()
	lift.pressed = false
	lift.position = move.position
	lift.global_position = move.position
	Input.parse_input_event(lift)
	await _frames(3)
	_check(c.far_tap.follow.is_empty(), "the press let go ends the following")
	c.tap_walk.stop()
	c.set_touch(true)
	await _frames(2)


## The action button held and pulled down goes on by itself (WorkLock): three pieces of ore lying about are dug and taken
## one after another, the bag, with room for one more, emptied into one's own chest between them, and with none left the
## lock opens; the stick only holds it up; a press opens it and does nothing else.
func _work_lock(main: Node) -> void:
	main.controls.set_touch(true)
	var c = main.controls
	var lock = c.work_lock
	var button = main.hud.action_button
	var bag = main.host.player.inventory
	var kept := _bags_emptied(main)
	var feet: Vector3i = c.feet()
	var facing: String = main.player.facing
	var saved := {}
	for z in range(feet.z - 3, feet.z + 4):
		for x in range(feet.x - 1, feet.x + 12):
			for y in range(feet.y - 1, feet.y + 5):
				saved[Vector3i(x, y, z)] = main.world.get_cell(x, y, z)
				main.world.set_cell(x, y, z, Mat.DIRT if y < feet.y else Mat.AIR)
	var ore := "materials:tin_ore"
	for at: Vector3i in [Vector3i(3, 0, 0), Vector3i(6, 0, -2), Vector3i(9, 0, 1)]:
		main.world.set_cell(feet.x + at.x, feet.y, feet.z + at.z, Mat.index(ore))
	# (The nearest of them all: parts before this one left theirs about.)
	var chest: Dictionary = main.session.placed.put("tools:big_chest", feet + Vector3i(5, 0, 3))
	bag.add("tools:steel_pickaxe", 1)
	while bag.weight_limit - bag.weight() >= Items.weight(ore) + Items.weight("resources:clay"):
		bag.add("resources:clay", 1)
	var clay: int = bag.count("resources:clay")
	c.active = 0
	c.put_in_hand("tools:steel_pickaxe", 0, false)
	main.player.facing = "e"
	await _frames(4)
	var finger := InputEventScreenTouch.new()
	finger.index = 3
	finger.position = Vector2(20.0, 20.0)
	finger.pressed = true
	button._gui_input(finger)
	await _until(func() -> bool: return button.pulls)
	var pull := InputEventScreenDrag.new()
	pull.index = 3
	pull.position = finger.position + Vector2(0.0, button.PULL)
	button._gui_input(pull)
	_check(lock.on and lock.kind == lock.ORE and c.action_name() == "[stop]",
		"the action button held beside ore and pulled down is locked on it (%s, «%s»)" % [lock.kind, c.action_name()])
	finger.pressed = false
	button._gui_input(finger)
	c.bench_move = Vector2(0.0, 0.4)
	await _frames(3)
	_check(lock.on and lock._job.is_empty(), "the stick holds the work up, the lock stays")
	c.bench_move = Vector2.ZERO
	await _until(func() -> bool: return not lock.on, 60000)
	_check(not lock.on and lock.count == 3, "all three pieces of ore are dug, and the lock opens by itself (%d)" % lock.count)
	_check(chest.items.count(ore) == 2 and bag.count(ore) == 1 and bag.count("resources:clay") == clay,
		"the full bag was carried to the chest twice, what it held before stayed in it (%d in the chest, %d and %d clay in the bag)" % [
		chest.items.count(ore), bag.count(ore), bag.count("resources:clay")])
	# Back to where the body stood, for the next parts too.
	c.tap_walk.start((Vector3(feet) + Vector3(0.5, 1.0, 0.5)) * main.CELL, 0.3 * main.CELL, feet, Callable())
	await _until(func() -> bool: return not c.tap_walk.walking(), 8000)
	main.world.set_cell(feet.x + 3, feet.y, feet.z, Mat.index(ore))
	lock.toggle()
	_check(lock.on, "the key shuts the lock too")
	finger.pressed = true
	button._gui_input(finger)
	await _frames(2)
	_check(not lock.on and main.world.get_cell(feet.x + 3, feet.y, feet.z) == Mat.index(ore), "a press opens the lock and strikes nothing")
	finger.pressed = false
	button._gui_input(finger)
	main.player.facing = facing
	main.session.placed.take_away(chest)
	for k: Vector3i in saved:
		main.world.set_cell(k.x, k.y, k.z, saved[k])
	for b in kept:
		b.from_dict(kept[b])
	c.hands[0] = ""
	await _frames(3)


## The other works that go on by themselves («Автоматическая работа»), in the game: a quarry begun by the lock's key takes the
## earth round the cell before the shovel, its edge marked on the ground till the lock opens, and a worn tool is sharpened
## with the bag's whetstone once that is switched on.
## «Testing» → «Player» → «Autopilot»: turned on, the body goes to work by itself and the panel tells it; the stick takes the
## body over for a while; the panel's cross ends it.
func _autopilot(main: Node) -> void:
	var c = main.controls
	var pilot = c.pilot
	main.settings.set_autopilot(true)
	_check(pilot.on, "the switch turns the autopilot on")
	var works: int = c.works
	var at: Vector3 = main.player.position
	var until := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < until and c.works == works and main.player.position.distance_to(at) < 1.0:
		await process_frame
	_check(c.works > works or main.player.position.distance_to(at) >= 1.0, "it goes somewhere or works at something: %s %s" % [pilot.doing, pilot.doing_what])
	_check(main.hud.pilot_panel.visible and pilot.doing != "", "the panel tells what it does")
	c.bench_move = Vector2(0.0, 1.0)
	c.read_move()
	pilot.step(0.02, true)
	_check(pilot.doing == "[pilot_yields]", "the stick takes the body over")
	c.bench_move = Vector2.ZERO
	c.read_move()
	await _autopilot_shows(main)
	await _autopilot_bag(main)
	await _autopilot_thirst(main)
	_autopilot_pit(main)
	main.settings.set_autopilot(false)
	await _frames(2)
	_check(not pilot.on and not main.hud.pilot_panel.visible and not c.tap_walk.walking(), "turned off it lets the body be")


## What it makes is made before one's eyes: the bag opens on the recipe and is shut after; what it thinks is told on the panel.
func _autopilot_shows(main: Node) -> void:
	var pilot = main.controls.pilot
	var kept := _bags_emptied(main)
	main.host.player.inventory.add("resources:fiber", 6)
	# The cord too: with fibre gathered before, the copy of the bag may still be the one from before it was emptied.
	await _until(func() -> bool: return main.character.count("resources:fiber") >= 6 \
		and main.character.count("materials:cord") == main.host.player.inventory.count("materials:cord"), 5000)
	pilot._done()
	# One more than there is: in the whole test it has made some already.
	var own: int = main.character.count("materials:cord")
	var there: int = main.workshop.stock().count("materials:cord")
	var got: String = pilot._get_thing("materials:cord", there + 1)
	_check(got == "busy" and pilot._job.get("what", "") == "craft", "with all there it makes it: %s, %s (%d there)" % [got, pilot._job, there])
	await _until(func() -> bool: return main.hud.bag_open(), 5000)
	_check(main.hud.bag_open() and main.hud.bag.craft.visible and main.hud.bag.craft._chosen == pilot._job.get("recipe", ""), "the bag is open on the recipe")
	await _until(func() -> bool: return main.character.count("materials:cord") > own, 20000)
	_check(main.character.count("materials:cord") > own, "it is made with the window open: %d of more than %d" % [main.character.count("materials:cord"), own])
	_check(pilot.thoughts.any(func(t: Array) -> bool: return t[0] == "[pilot_th_all]"), "it tells what it thinks: %s" % [pilot.thoughts])
	pilot._shuts_bag(true)
	_check(not main.hud.bag_open(), "its window is shut after")
	main.hud.toggle_bag()
	pilot._shuts_bag(true)
	_check(main.hud.bag_open(), "a window of the player's own is left open")
	main.hud.toggle_bag()
	for held in kept:
		held.from_dict(kept[held])
	pilot._done()
	await _frames(4)


## A bag full of junk with no chest near is emptied and not filled with the same again (user 2026-12-31: it went round for good).
func _autopilot_bag(main: Node) -> void:
	var pilot = main.controls.pilot
	var kept := _bags_emptied(main)
	var bag = main.host.player.inventory
	var junk := ["plants:cactus_seeds", "plants:sedge_seeds", "plants:reeds_seeds", "materials:ochre", "plants:kapok", "plants:madder_root"]
	pilot.turn(false)
	for i in bag.slots.size():
		bag.slots[i] = [junk[i % junk.size()], 1]
	bag.changed.emit()
	await _frames(4)
	pilot.turn(true)
	for e: Dictionary in main.placed.things:
		pilot._leave_alone(e.cell)
	await _until(func() -> bool: return bag.slots.count(null) >= pilot.FREE_WANTED, 20000)
	_check(bag.slots.count(null) >= pilot.FREE_WANTED, "the autopilot makes room in a bag full of junk: %s" % [bag.slots])
	_check(not pilot._spurned.is_empty() and pilot.spurned(64).size() <= 64, "it knows what it threw away")
	# The same picked up again would fill the bag within a second or two.
	var until := Time.get_ticks_msec() + 4000
	var least: int = bag.slots.count(null)
	while Time.get_ticks_msec() < until:
		await process_frame
		for id: String in pilot._spurned:
			if bag.count(id) > 0 and pilot._worth_taking(id):
				least = -1
	_check(least >= 0 and bag.slots.count(null) >= pilot.FREE_SLOTS, "what was thrown away stays on the ground: %s" % [bag.slots])
	pilot.turn(false)
	_check(pilot.spurned(64).is_empty(), "turned off it keeps nothing from the player's hands")
	for held in kept:
		held.from_dict(kept[held])
	await _frames(4)
	pilot.turn(true)


## With no water in sight it goes on into new land for it, its walk not broken off by the thirst itself.
func _autopilot_thirst(main: Node) -> void:
	var pilot = main.controls.pilot
	var vitals = main.host.player.vitals
	var water: float = vitals.water
	vitals.water = 20.0
	await _until(func() -> bool: return main.character.vitals.water < 30.0, 5000)
	pilot._done()
	# The look round has come to its end with nothing found.
	pilot._water_ring = pilot.WATER_FAR + 1
	pilot._last_water = null
	var v = main.character.vitals
	v.water = 20.0
	pilot._drinks(0.02)
	_check(pilot._job.get("for_water", false), "no water near: it sets out for some: %s" % [pilot._job])
	var job: Dictionary = pilot._job
	for i in 10:
		pilot._drinks(0.02)
	_check(is_same(pilot._job, job) or pilot._job.is_empty(), "the thirst does not break off the way to water")
	_check(pilot.doing == "[pilot_looks_for_water]", "and it says so: %s" % pilot.doing)
	pilot._done()
	vitals.water = water


## The way out of a pit: a step up, else a wall within the hands' reach, else a niche in a higher one; a step that was not got
## up is cut away.
func _autopilot_pit(main: Node) -> void:
	var pilot = main.controls.pilot
	var w = main.world
	var at: Vector3i = main.controls.feet() + Vector3i(0, -4, 0)
	var saved := {}
	for x in range(at.x - 1, at.x + 2):
		for z in range(at.z - 1, at.z + 2):
			for y in range(at.y - 1, at.y + 8):
				saved[Vector3i(x, y, z)] = [w.get_cell(x, y, z), w.is_natural(x, y, z)]
				w.set_cell(x, y, z, Mat.DIRT if y < at.y or y < at.y + 4 and Vector2i(x, z) != Vector2i(at.x, at.z) else Mat.AIR)
				w.set_natural(x, y, z, true)
	var way: Array = pilot._way_up(at, {})
	_check(way[0].y == at.y + 2, "walls higher than the hands reach: a niche is cut (%s from %s)" % [way, at])
	var east := Vector3i(at.x + 1, at.y, at.z)
	w.set_cell(east.x, at.y + 3, east.z, Mat.AIR)
	way = pilot._way_up(at, {})
	_check(way[0] == east + Vector3i(0, 2, 0), "a lower wall is cut from its top: %s" % [way])
	w.set_cell(east.x, at.y + 2, east.z, Mat.AIR)
	w.set_cell(east.x, at.y + 1, east.z, Mat.AIR)
	var step := east + Vector3i.UP
	way = pilot._way_up(at, {step: 3})
	_check(way == [step, 0], "the wall cut down is a step to go up: %s" % [way])
	for c: Vector3i in saved:
		if c.x != east.x or c.z != east.z:
			w.set_cell(c.x, c.y, c.z, Mat.STONE if c.y < at.y + 4 and Vector2i(c.x, c.z) != Vector2i(at.x, at.z) else Mat.AIR)
	way = pilot._way_up(at, {[step]: 1})
	_check(way[0] == east, "a step not got up is cut away: %s" % [way])
	for c: Vector3i in saved:
		w.set_cell(c.x, c.y, c.z, saved[c][0])
		w.set_natural(c.x, c.y, c.z, saved[c][1])


func _work_by_itself(main: Node) -> void:
	var c = main.controls
	var lock = c.work_lock
	var bag = main.host.player.inventory
	var kept := _bags_emptied(main)
	var feet: Vector3i = c.feet()
	var facing: String = main.player.facing
	var saved := {}
	for z in range(feet.z - 7, feet.z + 8):
		for x in range(feet.x - 6, feet.x + 9):
			for y in range(feet.y - 2, feet.y + 5):
				saved[Vector3i(x, y, z)] = [main.world.get_cell(x, y, z), main.world.is_natural(x, y, z)]
				main.world.set_cell(x, y, z, Mat.STONE if y < feet.y - 1 else Mat.DIRT if y < feet.y else Mat.AIR)
				main.world.set_natural(x, y, z, true)
	bag.add("tools:steel_shovel", 1)
	c.active = 0
	c.put_in_hand("tools:steel_shovel", 0, false)
	main.player.facing = "e"
	await _frames(4)
	lock.toggle()
	_check(lock.on and lock.kind == lock.QUARRY and lock.site.has_area(), "earth before a shovel: the lock lays a quarry (%s)" % lock.kind)
	await _until(func() -> bool: return lock.count >= 4 or not lock.on, 20000)
	var dug: Array = saved.keys().filter(func(k: Vector3i) -> bool: return k.y == feet.y - 1 and main.world.get_cell(k.x, k.y, k.z) == Mat.AIR)
	_check(lock.on and lock.count >= 4 and dug.size() >= 4 and dug.all(func(k: Vector3i) -> bool: return lock.site.has_point(Vector2i(k.x, k.z))),
		"and digs inside it: %d cells" % dug.size())
	_check(main.cursor._site_shown.size() == 4 * lock.site.size.x and main.cursor._site.visible, "its edge is marked on the ground: %d" % main.cursor._site_shown.size())
	lock.open()
	await _frames(3)
	_check(not main.cursor._site.visible, "till the lock opens")
	# The whetstone, off by default.
	var axe := "tools:iron_axe"
	bag.add("tools:whetstone", 1)
	bag.add(axe, 1, int(Items.get_item(axe).durability * 0.9))
	var worn := func() -> float: return bag.durability_left_of(axe)
	await _until(func() -> bool: return worn.call() > 0.5, 1500)
	_check(worn.call() < 0.2, "a worn tool is left as it is")
	main.settings.set_value("auto_sharpen", true)
	await _until(func() -> bool: return worn.call() > 0.5, 6000)
	_check(worn.call() > 0.5, "with the switch on it is sharpened by itself: %.2f" % worn.call())
	main.settings.set_value("auto_sharpen", false)
	c.tap_walk.stop()
	main.player.facing = facing
	for k: Vector3i in saved:
		main.world.set_cell(k.x, k.y, k.z, saved[k][0])
		main.world.set_natural(k.x, k.y, k.z, saved[k][1])
	for b in kept:
		b.from_dict(kept[b])
	c.hands[0] = ""
	await _frames(3)


## «Идти сюда» on the map (MarkerWalk, backlog 2к item 8): the body walks to a column more than a leg off (two legs),
## the HUD's panel shown meanwhile, a thought over the head as the way of each is looked for; the stick stops it; deep water
## across the way stops it before the water.
func _marker_walk(main: Node) -> void:
	var c = main.controls
	var walk = c.tap_walk
	var feet: Vector3i = c.feet()
	var facing: String = main.player.facing
	var start: Vector3 = main.player.position
	var far := 40
	var saved := {}
	for x in range(feet.x - 1, feet.x + far + 3):
		for z in range(feet.z - 3, feet.z + 4):
			for y in range(feet.y - 3, feet.y + 5):
				saved[Vector3i(x, y, z)] = main.world.get_cell(x, y, z)
				main.world.set_cell(x, y, z, Mat.DIRT if y < feet.y else Mat.AIR)
	await _frames(3)
	var goal := Vector2i(feet.x + far, feet.z)
	_check(walk.go_to(goal, "Test"), "«Идти сюда» starts a walk")
	_check(walk.walking_far() and main.hud.walk_panel.visible, "the walk to a marker shows its panel")
	_check(main.player.thinking(), "and a thought over the head: the way is looked for")
	var thoughts := 1
	var thinks := true
	var told := false
	var until := Time.get_ticks_msec() + 25000
	while walk.walking_far() and Time.get_ticks_msec() < until:
		await process_frame
		if main.player.thinking() != thinks:
			thinks = not thinks
			thoughts += 1 if thinks else 0
		told = told or main.host.player.gesture == "think"
	# (The next leg is looked for on the way: no other thought comes where the land is open.)
	_check(thoughts >= 1 and told, "the server is told of it for those near (%d thoughts, told %s)" % [thoughts, told])
	var at: Vector3i = c.feet()
	_check(not walk.walking_far() and not main.hud.walk_panel.visible
		and Vector2(at.x, at.z).distance_to(Vector2(goal)) <= walk.ARRIVE + 1.0,
		"the body walked to the marker %d cells off (at %s, the marker %s)" % [far, at, goal])
	# The stick stops it.
	walk.go_to(Vector2i(feet.x + 20, feet.z), "")
	await _frames(2)
	var walked: bool = walk.walking_far()
	c.bench_move = Vector2(0.0, 1.0)
	c.read_move()
	c.bench_move = Vector2.ZERO
	_check(walked and not walk.walking_far(), "the stick stops a walk to a marker (walked %s)" % walked)
	# Deep water across the way, wider than a leg's detour: the wider search finds the way round it, and none through it.
	var pool := feet.x + 10
	for x in range(pool, pool + 3):
		for z in range(feet.z - 3, feet.z + 4):
			for y in range(feet.y - 2, feet.y):
				main.world.set_cell(x, y, z, Mat.WATER)
	for x in range(pool, pool + 3):
		for z in range(feet.z - walk.LEG_ROOM - 4, feet.z + walk.LEG_ROOM + 5):
			if absi(z - feet.z) > 3:
				for y in range(feet.y - 2, feet.y):
					var k := Vector3i(x, y, z)
					if not saved.has(k):
						saved[k] = main.world.get_cell(x, y, z)
					main.world.set_cell(x, y, z, Mat.WATER)
				for y in range(feet.y, feet.y + 3):
					var k := Vector3i(x, y, z)
					if not saved.has(k):
						saved[k] = main.world.get_cell(x, y, z)
					main.world.set_cell(x, y, z, Mat.AIR)
	await _frames(3)
	walk.go_to(Vector2i(feet.x, feet.z), "")
	until = Time.get_ticks_msec() + 30000
	var deepest := 0.0
	while walk.walking_far() and Time.get_ticks_msec() < until:
		await process_frame
		deepest = maxf(deepest, main.character.body.depth_at(main.player.position))
	at = c.feet()
	_check(not walk.walking_far() and at.x < pool and deepest <= walk.WADE,
		"the walk goes round deep water across the way (at %s, the water from x %d, %.2f deep at most)" % [at, pool, deepest])
	walk.stop()
	# Back to stand where the body stood, for the next parts.
	for x in range(pool, pool + 3):
		for z in range(feet.z - 3, feet.z + 4):
			for y in range(feet.y - 3, feet.y):
				main.world.set_cell(x, y, z, Mat.DIRT)
	await _frames(2)
	walk.go_to(Vector2i(feet.x, feet.z), "")
	until = Time.get_ticks_msec() + 30000
	while walk.walking_far() and Time.get_ticks_msec() < until:
		await process_frame
	# The last steps as the tap walk's (a far walk ends ARRIVE cells off), a few tries on a slow machine.
	# The tap walk stops within reach × TapWalk.NEAR (0.85), 0.255 cell for a reach of 0.3, so «back» is
	# within 0.3 cell (it was 0.25: CI stopped at 0.2508). A smaller reach finds no column: the way ends on a
	# column's middle, and the start stood 0.246 cell from the nearest.
	var back := start + Vector3(0.0, 0.5, 0.0)
	for i in 3:
		if _flat_to(main, start) < 0.3 * WorldData.CELL:
			break
		walk.start(back, 0.3 * WorldData.CELL, feet, func() -> void: pass)
		until = Time.get_ticks_msec() + 8000
		while walk.walking() and Time.get_ticks_msec() < until:
			await process_frame
		walk.stop()
		await _frames(2)
	main.player.facing = facing
	for k: Vector3i in saved:
		main.world.set_cell(k.x, k.y, k.z, saved[k])
	await _frames(2)
	_check(_flat_to(main, start) < 0.3 * WorldData.CELL,
		"the walk to a marker's test walks back where the body stood (%s, %s)" % [main.player.position, start])
	# The last few hundredths of a cell by hand, so the next parts stand where they did.
	main.player.position = start
	main.host.place(start)
	await _frames(2)


## How far the player stands from `at` across the ground, world units.
func _flat_to(main: Node, at: Vector3) -> float:
	var p: Vector3 = main.player.position
	return Vector2(p.x - at.x, p.z - at.z).length()


## What the scenes of the part `story` share, set as they run.
var main: Node
var mm
var far: Vector2i
var explored: Array
var w
var pit: Vector3i
var top: int
var frames: int
var stood: Vector3
var props: Array
var seed_value: int
var store
var old_meta: Dictionary
var main_keys: Array[String]
## A chunk far away whose light marks (a branch lying its time) wait in nature's layer.
const FAR_LIGHT := Vector2i(40, 40)
var gen
var seen: Vector2i
var unseen: Vector2i
var seen_px: Vector2i
var seen_region: Vector2i
var ch
var fell: Vector3
var place: Dictionary
var ghost: Array
var melodies: Array
## The last of what was told on the screen before the save (MessageLog).
var told_last: Dictionary


## The whole test, or one of its two parts (`-- --part story`, `-- --part windows`): tests/run_all.sh plays them side by
## side, each about half of the time (docs/testing/CI_PIPELINE.md). Each has a world of its own and leans on nothing the
## other leaves behind, so they give the same alone and one after the other. A new scene goes into the list of the part
## whose world it needs, else into the shorter part's.
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--part")
	var part: String = args[i + 1] if i >= 0 and i + 1 < args.size() else ""
	_check(part in ["", "story", "windows"], "--part is story or windows, not `%s`" % part)
	if part in ["", "story"]:
		await _run_story()
	if part in ["", "windows"]:
		await _run_windows()
	_check(Lang.missed.is_empty(), "every text shown has its English: %s" % [Lang.missed])
	_finish()


## The part `story`: the menus before a world, then one player's life in one: played, saved and read again, died in and
## walked through, with the hands' work, the hints and the knowledge book on the way.
func _run_story() -> void:
	await _cancel_twice()
	await _start_alone()
	await _who_goes_on()
	await _held_world()
	await _run_start()
	_run_craft()
	await _run_stats_paused()
	await _run_away()
	await _run_warm_pause()
	await _run_freeze()
	await _code_reminder()
	await _run_duel_hud()
	_run_marker()
	await _run_pit()
	await _run_save()
	await _run_old_world()
	await _run_server_store()
	_run_map_repaint()
	_run_whole()
	await _run_death()
	await _run_falls()
	await _run_lay_down()
	await _run_teleport()
	_run_places()
	await _run_trip()
	await _run_respawn()
	_run_smooth_death()
	await _run_clear_data()
	# What they shared let go, as a local would be (lambdas on signals hold this file).
	main = null
	mm = null
	w = null
	store = null
	gen = null
	ch = null


## What the game tells while the loading screen (the menu's painted land) covers it waits for that to fade and for the card
## of the entry to be read (LateNotices): what the craft queue made while the player was away is told as the world loads
## (AwayWork). Then no more comes at once than the list holds, the lines before the notices.
func _behind_loading(main: Node) -> void:
	var hud = main.hud
	# The words of each notice shown: a line, or those beside a picture.
	var told := func() -> Array:
		return hud.toasts.shown().map(func(h: Control) -> String:
			var what: Node = h.get_child(0).get_child(0)
			return Lang.t((what as Label if what is Label else what.get_child(1) as Label).text))
	var card: Dictionary = Cards.ALL[0]
	hud._cards_told.erase(card.id)
	# The land and the weather of the test's world would bring their own parts of cards meanwhile.
	var deeds = main.host.session.deeds
	deeds._wait = 1e6
	# Those of the screen size before are the same.
	hud.toasts.clear()
	main.character.album.came.emit(card.id, 1)
	main.character.skills.leveled.emit(Skills.of_role("craft").id, 2)
	hud.toast("[the_bag_is_full]")
	await _frames(2)
	for n: int in [11, 12, 13]:
		hud.toast(AwayWork.line_of({"materials:cord": n}))
	await _frames(2)
	_check(hud.late.loading() and told.call().is_empty(), "what is told behind the loading screen waits: %s" % [told.call()])
	hud.cards.ask("test", hud.EntryCards.SERVER, func() -> Control: return null)
	main.menu._fading = true
	await _frames(4)
	_check(told.call().is_empty(), "nor does it come before the card of the entry is read: %s" % [told.call()])
	hud.cards._line.clear()
	await _frames(4)
	var seen: Array = told.call()
	_check(seen.size() == hud.MAX_TOASTS and seen[0] == Lang.t("[the_bag_is_full]") and "×11" in seen[1] and "×12" in seen[2],
		"then the lines come first, as many as the list holds: %s" % [seen])
	hud.toasts.clear()
	await _frames(4)
	seen = told.call()
	_check(seen.size() == hud.MAX_TOASTS and "×13" in seen[0] and seen[1].begins_with(Lang.t(card.title)) and "★" in seen[2],
		"the rest as those go, the notices last: %s" % [seen])
	hud.toasts.clear()
	await _frames(4)
	hud.toast("[the_bag_is_full]")
	_check(not hud.late.is_processing(), "nothing waits any more")
	await _frames(1)
	_check(Lang.t("[the_bag_is_full]") in told.call(), "and what is told now is shown at once: %s" % [told.call()])
	deeds._wait = 0.0
	main.menu._fading = false


## The loading's cancel tapped twice while a heavy part holds the frames: both taps come in
## one frame, the scene starts again once, and the old one is never asked to after it has
## left the tree (it crashed the APK and hung the browser: a release build calls into the
## null tree). Any script error here counts as a failure (ScriptErrors).
func _cancel_twice() -> void:
	WorldStore.new(ROOT).erase()
	var old: Node = load("res://scenes/main.tscn").instantiate()
	old.save_root = ROOT
	root.add_child(old)
	current_scene = old
	await _frames(5)
	old.menu.play()
	await _frames(20)
	_check(old.menu.loading and not old.ready_to_play, "the loading screen is up")
	old.menu.cancel_loading()
	old.menu.cancel_loading()
	_check(old.cancelled, "the first cancel is taken")
	var fresh: Node = null
	for i in 30:
		await process_frame
		if current_scene != null and current_scene != old:
			fresh = current_scene
			break
	_check(fresh != null and not is_instance_valid(old), "the scene starts again once the loading is cancelled")
	if fresh == null:
		return
	await _frames(10)
	_check(current_scene == fresh, "a second cancel does not start it again")
	_check(fresh.world == null and not fresh.world_started and fresh.menu.is_open and fresh.menu.page_now == "top",
		"it is back on the menu page the world was asked from, with no world")
	current_scene = null
	fresh.queue_free()
	await _frames(2)
	WorldStore.new(ROOT).erase()


## The menu's own scene (start.gd), up before the rest of the game: the pages turn there; a window asked for opens once the
## rest is loaded and Main has the menu; a world asked for and left gives the page back, asked again it goes on loading in
## Main, on the same loading screen.
func _start_alone() -> void:
	WorldStore.new(ROOT).erase()
	if not ServerList.has_name():
		ServerList.set_player_name("Аня")
	NewsMarks.enabled = false
	Dot.enabled = false
	var start := await _start_scene()
	_check(NewsMarks.enabled and Dot.enabled, "its dots are as the setting «Новинки» has them")
	var menu = start.menu
	_check(menu.is_open and menu.page_now == "top" and not menu.loading and start.hud.size.x > 0.0, "the menu is up on its own")
	_check(not menu.buttons.has("play") and menu._order[menu._focus] == "single", "with no world there is nothing to go on with")
	menu.buttons.multi.pressed.emit()
	_check(menu.page_now == "multi" and start._wait < 0, "a page turns without the rest of the game")
	WorldStore.new(WorldStore.world_dir(start.world_seed, start.world_options)).write_json(WorldStore.WORLD,
		{"format": WorldStore.FORMAT, "seed": start.world_seed, "settings": start.world_options, "mods": start.world_mods, "sky": {"day": 12}})
	start = await _start_again(start)
	menu = start.menu
	_check(menu.buttons.play.text.contains(str(start.world_seed)) and Lang.f("[day_n4]", [12]) in menu.buttons.play.text and menu._order[menu._focus] == "play",
		"with one saved «Продолжить» is the first of the menu, and names it: %s" % menu.buttons.play.text)
	menu.buttons.play.pressed.emit()
	await _frames(1)
	_check(menu.loading and menu._part() == "rest" and start._wait >= 0, "a world asked for shows the loading screen")
	menu.cancel_loading()
	await _frames(2)
	_check(current_scene == start and not menu.loading and menu._column.visible and menu.page_now == "top"
		and start._wait < 0, "the loading left, its page is back")
	await _report_alone(start)
	# The sparrow blown up there brings the developer mode, and asks nothing of what is not there yet (a script error).
	var agreed: Array = [start.settings.analytics, start.settings.improve]
	menu.fill_page("top")
	_check(not menu.buttons.has("test"), "no «Тестирование» in the menu before the developer mode")
	menu._explode()
	_check(start.settings.testing_unlocked, "the sparrow of the menu's own scene opens the developer mode")
	_check(menu.page_now == "top" and menu.buttons.has("test"), "«Тестирование» comes into the menu at once")
	start.settings.set_testing(false)
	menu.fill_page("top")
	start.settings.set_consent("analytics", agreed[0], "as it was")
	start.settings.set_consent("improve", agreed[1], "as it was")
	menu.buttons.single.pressed.emit()
	await _frames(1)
	_check(menu.loading and not menu._map_well.visible, "a window's loading has no map")
	var main := await _main_after(start)
	_check(main != null and main.menu == menu and menu.page_now == "top" and menu.setup_screen is WorldList and not menu.loading
		and not main.world_started, "the window asked for is open once Main has the menu, no world asked for")
	await _leave(main)
	start = await _start_scene()
	start.menu.buttons.play.pressed.emit()
	main = await _main_after(start)
	_check(main != null and main.world_started and main.menu.loading and main.menu._part_at.has("rest")
		and main.menu._progress > 0.0, "the world asked for goes on loading in Main, the strip where it was")
	await _leave(main)
	await _newcomer()
	await _testing_alone()
	await _start_behind()
	await _editors_alone(await _start_scene())
	await _leave(await _start_scene())
	_check(Lang._table == null, "the scene left takes its translation along: the engine crashes at its end on one left behind")
	WorldStore.new(ROOT).erase()


## A device with no character yet: «Одиночная игра» asks for one first («Персонаж» with «Новый» alone), then for a world («Мир» at
## «Новый»), which the one made lives in and «Продолжить» leads to from then on. A second character made from «Мир» finds the
## first one living there, begins there anew beside them, and the first is back by one tap.
func _newcomer() -> void:
	WorldStore.new(ROOT).erase()
	var path_was: String = ServerList.path
	ServerList.path = "user://test_newcomer.cfg"
	DirAccess.remove_absolute(ServerList.path)
	_forget_player()
	var start := await _start_scene()
	_check(not OwnCharacters.any() and not start.menu.buttons.has("play"), "a device with nobody on it has nothing to go on with")
	start.menu.buttons.single.pressed.emit()
	var main := await _main_after(start)
	var menu = main.menu
	var who = menu.setup_screen
	_check(who is CharactersWindow and who.tab == 1 and not who._tabs.visible and not who._create.disabled, "it is asked for a character first, a name offered")
	await _on_screens(main, func(at: String) -> void:
		_check(_whole(who.panel), "the first character's window stands whole, size %s" % at))
	who.back()
	await _frames(2)
	_check(menu.setup_screen == null and menu._column.visible and not OwnCharacters.any(), "left, nobody is made and the menu is back")
	menu.buttons.single.pressed.emit()
	who = menu.setup_screen
	who.page.name_field.text = "Аня"
	who.page.name_field.text_changed.emit("Аня")
	var looks: Dictionary = who.page.looks
	who.create()
	await _frames(2)
	var list = menu.setup_screen
	_check(list is WorldList and list.tab == 1 and ServerList.player_name() == "Аня" and OwnCharacters.any() and current_scene == main, "made, they choose a world, a new one first")
	list.page._start()
	var next := await _main_after(main)
	main = next if next != null else main
	await _until(func() -> bool: return main.save.active, 30000)
	var dir: String = main.save.world_dir()
	_check(main.character.looks == looks and ServerList.last() == {"world": dir.get_file()} and main.save.own_id == 1,
		"the world begins with them: %s, %d" % [ServerList.last(), main.save.own_id])
	main.host.player.inventory.add("resources:branch", 4)
	main.save.flush()

	# Another one, from the world they are in.
	main._build_menu()
	main.menu.open_worlds()
	main.menu.setup_screen.change()
	await _frames(1)
	who = _over_worlds(main)
	_check(who is CharactersWindow and who.tab == 0 and who.rows.size() == 1, "«Сменить» opens «Персонаж» with the one there is")
	who.show_tab(1)
	who.page.name_field.text = "Боря"
	who.page.name_field.text_changed.emit("Боря")
	who.create()
	next = await _main_after(main)
	list = next.menu.setup_screen if next != null else null
	_check(next != null and list is WorldList and next.world == null and list.worlds[list.picked].dir == dir and ServerList.player_name() == "Боря"
		and ServerList.last() == {"world": ""}, "the world was laid out for the other: the game starts again with «Мир» at it")
	main = next
	_check(list._play.text == "[begin_here_from_scratch]" and _texts_of(list._life).has("Аня"), "there they have not been, and it says who lives there: %s" % [_texts_of(list._life)])
	list.play()
	next = await _main_after(main)
	main = next if next != null else main
	await _until(func() -> bool: return main.save.active, 30000)
	_check(main.save.world_dir() == dir and main.host.player.inventory.count("resources:branch") == 0
		and main.host.player.id != 1, "they begin there with nothing, under a number of their own: %d" % main.host.player.id)
	main.save.flush()
	main._build_menu()
	main.menu.open_worlds()
	list = main.menu.setup_screen
	_check(list._play.text == "[play]", "now they live there")
	list.change()
	await _frames(1)
	who = _over_worlds(main)
	_check(who.rows.size() == 2 and who.all[1].name == "Аня" and who.all[1].looks == looks, "both are on «Персонаж»: %s" % [who.all])
	who.pick(1)
	await _until(func() -> bool: return who._worlds.is_empty())
	_check(who.lives[1].worlds == 1 and who.lives[0].worlds == 1, "each lives in a world")
	who.choose()
	next = await _main_after(main)
	_check(next != null and ServerList.player_name() == "Аня" and ServerList.last() == {"world": dir.get_file()} and next.menu.setup_screen is WorldList
		and next.menu.setup_screen._play.text == "[play]", "the first one is back at their world")
	main = next
	main.menu.close_setup()
	await _frames(1)
	main.menu.buttons.play.pressed.emit()
	await _until(func() -> bool: return main.save.active, 30000)
	_check(main.character.looks == looks and main.host.player.inventory.count("resources:branch") == 4 and main.host.player.id == 1,
		"«Продолжить» brings them in with all they had: %d" % main.host.player.inventory.count("resources:branch"))
	await _leave(main)
	DirAccess.remove_absolute(ServerList.path)
	ServerList.path = path_was
	_forget_player()
	WorldStore.new(ROOT).erase()


## «Тестирование» opened from the menu with no world yet: each tab is there, what is done to a world waits for one, and
## a switch kept for it works already.
func _testing_alone() -> void:
	var start := await _start_scene()
	var s = start.settings
	var menu = start.menu
	var agreed: Array = [s.analytics, s.improve]
	menu._explode()
	menu.buttons.test.pressed.emit()
	var main := await _main_after(start)
	var window: Control = menu.settings_menu()
	_check(main != null and not main.world_started and window.visible and window.page == "test", "«Тестирование» opens before a world")
	if main == null:
		return
	for tab: Array in window.tabs_of("test"):
		window.show_section(tab[0])
		await _frames(2)
		_check(window.sections.test == tab[0], "its tab %s is there" % tab[0])
	var row := func(tab: String, name: String) -> Array:
		return window._all_rows(tab).filter(func(r: Variant) -> bool: return r is Array and r[0] == name)[0]
	_check(not row.call("world", "[season]")[5].call() and row.call("player", "[player_speed]")[5].call(),
		"before a world its clock waits, the player's switches do not")
	_check(window._all_rows("player").filter(func(r: Variant) -> bool: return r is Dictionary and r.has("works")).all(
		func(r: Dictionary) -> bool: return not r.works), "nothing is given before a world")
	main.settings.set_testing(false)
	main.settings.set_consent("analytics", agreed[0], "as it was")
	main.settings.set_consent("improve", agreed[1], "as it was")
	await _leave(main)


## An exported game, which has the list of its scripts (tools/script_order.gd), loads the rest of itself behind the menu
## unasked (rest.gd): Main has the menu then as it stood, the scripts of its windows come next, and a window opens at once.
## What the engine kept of the scripts goes as a world begins.
func _start_behind() -> void:
	var dir := ROOT.get_base_dir().path_join("rest")
	DirAccess.make_dir_recursive_absolute(dir)
	_check(ScriptOrder.write(dir) > 500, "the list of the scripts is written")
	Rest.dir = dir
	Rest._list.clear()
	Rest._next = 0
	var start := await _start_scene()
	var menu = start.menu
	menu.fill_page("multi")
	await _frames(3)
	# All of it by the clock: it waits while the menu is in use or something moves in it (Calm), a part of a second each
	# time, and a frame without a screen takes a fifth of a millisecond.
	var till := Time.get_ticks_msec() + 60000
	while Rest._next == 0 and Time.get_ticks_msec() < till:
		await process_frame
	var at: Array = [menu.position, menu.scale, menu.size, menu._column.position]
	_check(Rest.by_one() and Rest._next > 0 and not Rest.done() and Rest._keeper != null, "the rest begins behind the menu")
	await _rest_and_page(start.rest)
	while current_scene == start and Time.get_ticks_msec() < till:
		await process_frame
	await _frames(4)
	var main: Node = current_scene
	_check(main != null and main.menu == menu and menu.get_parent().get_parent() == main and not is_instance_valid(start),
		"Main has the menu once it is there, and the menu's own scene is gone")
	_check(menu.is_open and menu.page_now == "multi" and not menu.loading and not main.world_started and not main.hud.visible
		and at == [menu.position, menu.scale, menu.size, menu._column.position], "it stands as it stood: %s" % [at])
	paused = true
	_check(menu.can_process(), "it goes on over a paused game, as the menu Main makes itself")
	paused = false
	var flew := false
	while not Rest.done() and Time.get_ticks_msec() < till:
		flew = flew or menu._time >= menu._flock_from and menu._time - menu._flock_from < 10.0
		await process_frame
	_check(Rest.done(), "the scripts of the menu's windows follow")
	_check(not flew, "the birds wait till they are there")
	menu.buttons.back.pressed.emit()
	menu.buttons.settings.pressed.emit()
	_check(menu._settings != null and menu._settings.visible and not menu.loading, "the settings open at once")
	menu._settings.close()
	menu.play()
	await _frames(6)
	_check(main.world_started and main.rest == null and Rest._keeper == null, "a world begun, nothing of the scripts is kept read")
	await _leave(main)
	Rest.dir = "res://"
	Rest._list.clear()
	WorldStore.erase_dir(dir)


## The page's part in the shaders as the rest of the game sees it (tools/web_programs.js): what it was told.
class FakePage:
	var unseen := false
	var building := false
	var told: Array = []

	func behind(ms: int, also := false) -> void:
		told.append([ms, also])

	func begin() -> void:
		told.append("begin")


## While the rest of the game comes, the browser builds the last start's shaders: behind the menu by how long it is let be,
## behind the loading screen as many as it takes. A frame the browser will not show is not drawn.
func _rest_and_page(rest) -> void:
	var page := FakePage.new()
	rest.page = page
	rest.behind()
	rest.behind()
	_check(page.told.size() == 1 and page.told[0][0] in [0, 150, 1500, 60000] and page.told[0][1],
		"the page is told once how long the menu is let be, and that more than its picture goes on: %s" % [page.told])
	page.unseen = true
	rest.behind()
	_check(not RenderingServer.render_loop_enabled, "a frame nobody will see is not drawn")
	page.unseen = false
	await process_frame
	_check(RenderingServer.render_loop_enabled, "the next one is")
	rest.hurry()
	rest.hurry()
	_check(page.told.back() == "begin" and page.told.count("begin") == 1, "behind the loading screen it builds as many as it can: %s" % [page.told])
	rest.behind()
	_check(page.told.back() is Array, "and gently again once the loading is left")
	rest.page = null


## After a crash the menu's own scene offers its report, without the rest of the game, until it is sent; a consent given to
## an older version of the policy is asked for anew over it, once.
func _report_alone(start: Node) -> void:
	var menu = start.menu
	_check(not menu.buttons.has("report"), "a run that ended by itself has no report")
	LastLog.crashed = true
	menu.fill_page("top")
	var was_size := root.size
	root.size = Vector2i(400, 869)
	await _frames(2)
	menu.buttons.report.pressed.emit()
	await _frames(2)
	var window := _over_menu(menu)
	_check(window.get_script().resource_path == "res://src/client/ui/debug/report_window.gd" and not menu._column.visible and start._wait < 0,
		"after a crash the menu opens its report by itself")
	var list: ScrollContainer = window._scroll
	_check(window.drawn == 1.0 and (list.size.y >= window._shown.size.y or list.size.y > 200.0),
		"its list is as tall as the report, or takes what the words leave of the screen: %d of %d" % [list.size.y, window._shown.size.y])
	root.size = was_size
	window.back()
	await _frames(2)
	_check(menu._column.visible and menu.buttons.has("report"), "not sent, it is offered on")
	menu.buttons.report.pressed.emit()
	await _frames(2)
	window = _over_menu(menu)
	var opened := []
	window.open_page = func(address: String) -> bool:
		opened.append(address)
		return true
	window.send.pressed.emit()
	await _frames(2)
	_check(opened.size() == 1 and opened[0].contains("title=Crash") and window.became.text == "[report_opened]" and not LastLog.crashed,
		"sent: GitHub's page is opened with it")
	window.back()
	await _frames(2)
	_check(menu._column.visible and not menu.buttons.has("report"), "and it is offered no more")
	var s = start.settings
	var had := [s.analytics, s.improve]
	s.asks_again = "improve"
	menu.open()
	await _frames(2)
	window = _over_menu(menu)
	_check(window.get_script().resource_path == "res://src/client/ui/settings/consent_window.gd" and window.again, "an older consent is asked for anew")
	window._agree()
	await _frames(2)
	_check(s.asks_again == "" and s.improve and menu._column.visible, "answered, it holds, and the menu is back")
	menu.open()
	await _frames(2)
	_check(menu._column.visible, "and it is not asked for twice")
	s.set_consent("improve", had[1])
	s.set_consent("analytics", had[0])
	menu.fill_page("top")


## A world with two characters of the player's asks who goes on before it is loaded («Кем продолжать?», ContinueAs), also
## when it was asked for in the menu's own scene: «Назад» changes nothing, the one picked goes into the world and the other
## stays in its folder. «Создать сервер» asks the same before its server is made.
func _who_goes_on() -> void:
	WorldStore.new(ROOT).erase()
	var start := await _start_scene()
	var dir := WorldStore.world_dir(start.world_seed, start.world_options)
	var saved := {"format": WorldStore.FORMAT, "seed": start.world_seed, "settings": start.world_options, "mods": start.world_mods,
		"sky": {"day": 12}, "next_player": 3}
	var as_it_was := _two_of_one(dir, saved)
	start = await _start_again(start)
	start.menu.buttons.play.pressed.emit()
	var main := await _main_after(start)
	var menu = main.menu
	var who = menu.setup_screen
	_check(who is ContinueAs and not menu._column.visible and not menu.loading and not menu._loading.visible
		and not main.world_started, "a world with two characters of the player's asks who goes on before it is loaded")
	_check(who.picked == "single", "the one played last is lit")
	await _on_screens(main, func(at: String) -> void:
		_check(_whole(who.panel) and (who.drawn == 1.0 or at.begins_with("4")), "the question stands whole, size %s: %s" % [at, who.drawn]))
	who.back()
	await _frames(2)
	_check(menu.setup_screen == null and menu.page_now == "top" and menu._column.visible and not main.world_started
		and _players_of(dir) == as_it_was, "«Назад» is back on the page, nothing changed: %s" % [_players_of(dir).keys()])
	menu.buttons.play.pressed.emit()
	who = menu.setup_screen
	who._buttons.server.pressed.emit()
	_check(who.picked == "server" and current_scene == main and not main.restarting, "a tap lights the other one")
	who._buttons.server.pressed.emit()
	var next := await _main_after(main)
	var record: Dictionary = next.save.player_record
	_check(next.world_started and next.menu.loading and next.menu.setup_screen == null and not next.save.asks,
		"picked, it goes into the world, which asks no more")
	_check(next.save.own_id == 2 and record.name == "Аня" and _branches_of(record) == 5
		and _branches_of(WorldStore.read_json_at(dir + "/players/aside_1.json")) == 7, "with their own things, the other one put aside")
	await _leave(next)

	WorldStore.erase_dir(dir)
	as_it_was = _two_of_one(dir, saved)
	main = load("res://scenes/main.tscn").instantiate()
	main.save_root = ROOT
	root.add_child(main)
	current_scene = main
	await _frames(5)
	var host: Control = await _host_of(main.menu, dir)
	host._start()
	await _frames(2)
	_check(host.who_entry is ContinueAs and not host.visible and ServerLink.host_ask.is_empty(), "it asks before its server is made")
	host.who_entry.back()
	await _frames(2)
	_check(host.visible and host.who_entry == null and _players_of(dir) == as_it_was and ServerLink.host_ask.is_empty(),
		"«Назад» is back in the server's window, nothing changed")
	# The scene stays: only what the server is asked with is looked at.
	main.restarting = true
	host._start()
	host.who_entry.pick("single")
	host.who_entry._go()
	record = WorldStore.read_json_at(dir + "/" + OwnPlayer.FILE)
	_check(ServerLink.host_ask.get("world") == dir and _branches_of(record) == 7 and record.id == 2.0
		and record.key == main.link.own_keys()[0], "the server is made with the one picked, by the number its players know: %s" % [record.get("id")])
	ServerLink.host_ask = {}
	await _leave(main)
	WorldStore.new(ROOT).erase()
	# The rest of the run starts with no key, as a new device.
	_forget_player()


## A world is played by one at a time on a computer (WorldHold): asked for while somebody else plays it, the menu says so,
## and it is neither made anew nor deleted; played since the scene read it, it is read anew before it is loaded. The game
## holds it while it plays it, and lets it go with the scene.
func _held_world() -> void:
	WorldStore.new(ROOT).erase()
	var main := await _main_after(await _asked_scene())
	var dir := WorldStore.world_dir(main.world_seed, main.world_options)
	var mark := dir + "/" + RunMark.FILE
	await _until(func() -> bool: return main.save.hold != null)
	_check(main.world_started and WorldHold.taken(dir) and not main.save.taken(dir)
		and WorldStore.read_json_at(mark).get("who") == WorldHold.GAME, "the game holds the world it plays, against others alone")
	await _leave(main)
	_check(not FileAccess.file_exists(mark) and not WorldHold.taken(dir), "left, the world is let go")

	WorldStore.new(ROOT).erase()
	var other := WorldHold.new(dir, WorldHold.SERVER, "")
	root.add_child(other)
	main = await _main_after(await _asked_scene())
	var menu = main.menu
	await _until(func() -> bool: return not menu.loading)
	_check(not main.world_started and main.world == null and main.save.hold == null and menu.is_open and menu.page_now == "top"
		and Lang.t("[world_played_already]") in _texts_of(menu._column), "a world somebody else plays is not loaded, and the menu says why")
	# As a server saves it meanwhile.
	WorldStore.new(dir).write_json(WorldStore.WORLD, {"format": WorldStore.FORMAT, "seed": main.world_seed, "settings": main.world_options,
		"mods": main.world_mods, "sky": {"day": 12}})
	_check(not main.save.replace_world(main.world_seed, main.world_options), "it is not made anew")
	var list := WorldList.new(main)
	main.hud.add_child(list)
	await _frames(1)
	list._delete(dir)
	_check(list._told.visible and list.worlds.any(func(w: Dictionary) -> bool: return w.dir == dir) and FileAccess.file_exists(mark),
		"nor deleted, which its window says")
	root.remove_child(other)
	other.free()
	list._delete("%s/none" % ROOT)
	_check(not list._told.visible, "until the next one is")
	list.free()
	menu.play()
	var next := await _main_after(main)
	await _until(func() -> bool: return next.save.hold != null)
	_check(next.world_started and next.save.has_save and int(next.save.meta.get("sky", {}).get("day", 0)) == 12,
		"let go, it is read anew with what was saved in it, and goes on loading")
	await _leave(next)
	WorldStore.new(ROOT).erase()


## The menu's own scene with its world asked for.
func _asked_scene() -> Node:
	var start := await _start_scene()
	start.menu.play()
	return start


## «Мир» → «В файл…» (WorldToFile; for a friend HandWorld) and «Загрузить…» (TakeWorld) with the world in play behind the menu: it is
## written before it is packed and no more once it is given, and the game starts again with the list open, where the world is
## told as given away; from its file it comes back with all the player had. One played since asks first, one with two
## characters of theirs asks who goes along. The windows have room on every screen. `main` is gone after it.
func _world_given(main: Node) -> void:
	SavesFile.everywhere = true
	current_scene = main
	root.size = Vector2i(1280, 720)
	var file := ROOT.get_base_dir().path_join("given.zip")
	var dir: String = main.save.world_dir()
	# A block over the player's head: the chunk it is in goes along as the save wrote it.
	var over := Vector3i((main.player.position / WorldData.CELL).floor()) + Vector3i(2, 6, 0)
	main.world.set_cell(over.x, over.y, over.z, Mat.STONE)
	main.save.flush()
	var land := DirAccess.get_files_at(dir + "/chunks")
	if not PlayerCode.somebody():
		ServerList.set_player_name("Аня")
	main._build_menu()
	main.menu.open_worlds()
	await _frames(3)
	var list = main.menu.setup_screen
	_check(list.worlds[list.picked].dir == dir and not list._hand.disabled, "the world in play is the one picked")
	_check(list._hand.text == "" and list._hand.tooltip_text.begins_with(Lang.t("[to_a_file_dots]")) and list._hand.get_index() == 0 and list._load.get_index() == 1
		and list._copies.visible == not WorldBackups.listed(dir).is_empty() and list._play.get_parent() == list._acts.get_parent(),
		"its acts are icons in the line of «Играть», named by their hints, the copies only where it has any")
	main.host.player.inventory.add("resources:branch", 3)
	var branches: int = main.host.player.inventory.count("resources:branch")
	var number: int = main.host.player.id
	list._hand.pressed.emit()
	await _frames(3)
	var window := _over_worlds(main)
	_check(window is WorldToFile and not list.visible and window.world.dir == dir, "«Сохранить в файл…» asks whom the file is for")
	await _sweep("a world to a file")
	await _has_room(main, window, "a world to a file")
	window._mine.pressed.emit()
	await _until(func() -> bool: return window._job == null and FileAccess.file_exists(SavesFile.PACKED), 30000)
	SystemFileDialog._closed(true, PackedStringArray([file]), 0)
	await _frames(1)
	_check(SavesFile.kind_of(file) == SavesFile.ONE_WORLD and main.save.active and window._told.text.contains(file.get_file()), "for the player themselves it is a file, and the world stays theirs: %s" % window._told.text)
	var with_them := WorldFile.new()
	_check(with_them.open(file, main.link.own_keys()) and with_them.world.who.get("code", "") == PlayerCode.known(), "with their character in it")
	with_them.close()
	DirAccess.remove_absolute(file)
	window._friend.pressed.emit()
	await _frames(3)
	window = _over_worlds(main)
	_check(window is HandWorld and not list.visible and window.world.dir == dir, "«Передать мир» opens over the list: %s" % list._told.text)
	await _sweep("a world to give")
	await _has_room(main, window, "a world to give")
	window._save.pressed.emit()
	await _packed(window)
	_check(main.save.active and window._error.text == "" and FileAccess.file_exists(SavesFile.PACKED), "packed, the world is saved on till it is given: %s" % window._error.text)
	SystemFileDialog._closed(true, PackedStringArray([file]), 0)
	var handed := func() -> bool: return WorldStore.list_worlds().any(func(w: Dictionary) -> bool: return w.dir == dir and w.handed)
	_check(SavesFile.kind_of(file) == SavesFile.ONE_WORLD and handed.call() and window.given and not main.save.active, "the file is where the player said, the world is another's now")
	main.save._clock = main.save.INTERVAL
	await _frames(20)
	main.save.flush()
	_check(handed.call(), "nothing is written over it any more")
	await _sweep("a world given")
	await _has_room(main, window, "a world given")
	window.cross.pressed.emit()
	main = await _main_after(main)
	list = main.menu.setup_screen
	_check(list is WorldList and main.world == null and list._picks[list.picked].said().contains(Lang.t("[world_given_away]")),
		"left, the game starts again with the list, the world told as given away")

	# Back from its file.
	list.from_file()
	SystemFileDialog._closed(true, PackedStringArray([file]), 0)
	await _frames(3)
	window = _over_worlds(main)
	_check(window is TakeWorld and not list.visible and not window.file.asks() and window.file.world.people.any(func(p: Dictionary) -> bool: return p.mine),
		"«Из файла…» shows the world of the file")
	await _sweep("a world from a file")
	await _has_room(main, window, "a world from a file")
	window._take.pressed.emit()
	main = await _main_after(main)
	list = main.menu.setup_screen
	_check(list is WorldList and not handed.call() and main.save.has_save and main.save.own_id == number and _branches_of(main.save.player_record) == branches,
		"taken, it is the one this scene begins with, the player's as it was: %s, %d of %d" % [main.save.own_id, _branches_of(main.save.player_record), branches])
	var key := WorldData.chunk_key(over.x, over.z)
	_check(not land.is_empty() and DirAccess.get_files_at(dir + "/chunks") == land and main.save.store.read_chunk(key).cells.has(Mat.STONE)
		and main.save.store.has_chunk(key), "every chunk of it came: %d" % land.size())
	main = await _gone_back(main, dir, "file")
	list = main.menu.setup_screen
	var before := FileAccess.get_file_as_string(dir + "/" + WorldStore.WORLD)
	list.from_file()
	SystemFileDialog._closed(true, PackedStringArray([file]), 0)
	await _frames(3)
	window = _over_worlds(main)
	_check(window.file.asks() and not window.file.other() and window._halves.size() == 2, "one that was not given away stands beside the file's")
	await _sweep("two worlds")
	await _has_room(main, window, "two worlds")
	window._take.pressed.emit()
	_check(not window._busy and window._take.text == "[replace_it_for_sure]", "and gives its place on a second tap alone")
	window.back()
	await _frames(2)
	_check(list.visible and FileAccess.get_file_as_string(dir + "/" + WorldStore.WORLD) == before and not FileAccess.file_exists(SavesFile.COPY),
		"left, everything is as it was")
	list.from_file()
	SystemFileDialog._closed(true, PackedStringArray([ProjectSettings.globalize_path(dir + "/" + WorldStore.WORLD)]), 0)
	_check(list.visible and list._told.text == "[this_is_not_a_zip]", "what is no world's file is told so: %s" % list._told.text)
	var other := ROOT.get_base_dir().path_join("other.zip")
	for holds: Array in [["readme.txt", ""], [SavesFile.MANIFEST, JSON.stringify({"kind": SavesFile.KIND})]]:
		var zip := ZIPPacker.new()
		zip.open(other)
		zip.start_file(holds[0])
		zip.write_file(holds[1].to_utf8_buffer())
		zip.close_file()
		zip.close()
		list.from_file()
		SystemFileDialog._closed(true, PackedStringArray([other]), 0)
		await _frames(2)
		if holds[0] == "readme.txt":
			_check(list._told.text == "[nothing_of_the_game_in_it]", "a zip of something else too: %s" % list._told.text)
			continue
		window = _over_worlds(main)
		_check(window is TakeSaves and not list.visible, "a file of all saves is taken by the same button, asked first")
		await _sweep("a file of all saves")
		await _has_room(main, window, "a file of all saves")
		window.back()
		await _frames(2)
		_check(list.visible and not FileAccess.file_exists(SavesFile.COPY), "and left alone by the cross")
	DirAccess.remove_absolute(other)
	await _played_elsewhere(main, dir, file)

	# Another world, with two characters of theirs in it.
	var two := WorldStore.world_dir(77, main.world_options)
	_two_of_one(two, {"format": WorldStore.FORMAT, "seed": 77, "settings": main.world_options, "mods": main.world_mods, "sky": {"day": 3}, "next_player": 3})
	list._fill()
	list._pick(list.worlds.find_custom(func(w: Dictionary) -> bool: return w.dir == two))
	list.hand()
	await _frames(2)
	window = _over_worlds(main)
	_check(window is ContinueAs and not list.visible, "one with two characters asks who goes along")
	window.pick("server")
	window._go()
	await _frames(2)
	window = _over_worlds(main)
	_check(window is HandWorld and window.world.dir == two and _branches_of(WorldStore.read_json_at(two + "/" + OwnPlayer.FILE)) == 5, "and goes on with that one")
	window._save.pressed.emit()
	await _packed(window)
	SystemFileDialog._closed(false, PackedStringArray(), 0)
	_check(not window.given and not window.stopped and not FileAccess.file_exists(SavesFile.PACKED), "a dialog left gives nothing")
	window.back()
	await _frames(2)
	_check(list.visible and current_scene == main and not main.restarting and not WorldStore.list_worlds().any(func(w: Dictionary) -> bool: return w.handed), "the list is back")
	await _leave(main)
	DirAccess.remove_absolute(file)
	SavesFile.everywhere = false


## «Копии…» of the world in play, in folder `dir`, whose newest copy was made for `why`: going back to it asks first, keeps the
## world of now as a copy too, and the game starts again with the list. The scene after.
func _gone_back(main: Node, dir: String, why: String) -> Node:
	var copies := WorldBackups.listed(dir)
	var list = main.menu.setup_screen
	_check(not copies.is_empty() and copies[0].why == why and copies[0].game and list._copies.tooltip_text.contains(str(copies.size())),
		"a copy of the world that gave its place is there: %s" % [copies])
	list._copies.pressed.emit()
	await _frames(3)
	var window := _over_worlds(main)
	_check(window is CopiesWindow and not list.visible and window._rows.get_child_count() == copies.size(), "«Копии…» lists them")
	await _sweep("the copies of a world")
	await _has_room(main, window, "the copies of a world")
	var back: Button = window._rows.get_child(0).act
	back.pressed.emit()
	_check(not window._busy and back.text == "[go_back_for_sure]", "going back asks first")
	back.pressed.emit()
	main = await _main_after(main, 600)
	var now := WorldBackups.listed(dir)
	_check(main.menu.setup_screen is WorldList and now[0].why == WorldBackups.BEFORE and WorldStore.read_world(dir).error == ""
		and now.any(func(b: Dictionary) -> bool: return b.name == copies[0].name), "the world is as it was, the one of now kept: %s" % [now])
	return main


## The world of folder `dir` while another window of the game or a server on this computer plays it (WorldHold): it is not given
## away nor does that of `file` take its place, whether they came before a window for it was opened or after.
func _played_elsewhere(main: Node, dir: String, file: String) -> void:
	var list = main.menu.setup_screen
	var other: WorldHold
	for way: Callable in [func() -> void: list.hand(), func() -> void:
			list.from_file()
			SystemFileDialog._closed(true, PackedStringArray([file]), 0)]:
		way.call()
		await _frames(3)
		var window := _over_worlds(main)
		other = WorldHold.new(dir, WorldHold.SERVER, "")
		root.add_child(other)
		var does: Button = window._save if window is HandWorld else window._take
		for i in 2:
			does.pressed.emit()
		_check(window._error.visible and window._error.text == "[world_played_already]" and not does.disabled and not FileAccess.file_exists(SavesFile.PACKED),
			"played by somebody else by then, it stays: %s" % window._error.text)
		window.back()
		await _frames(2)
		way.call()
		await _frames(3)
		_check(list.visible and _over_worlds(main) == list and list._told.text == "[world_played_already]" and not FileAccess.file_exists(SavesFile.COPY),
			"and no window is opened for it again: %s" % list._told.text)
		root.remove_child(other)
		other.free()


## What stands over «Мир» of `main`'s menu.
func _over_worlds(main: Node) -> Control:
	return main.menu.setup_screen.get_parent().get_child(-1)


## Whether `window` stands whole on every screen, as large as it is drawn at the usual size.
func _has_room(main: Node, window: Control, what: String) -> void:
	await _on_screens(main, func(at: String) -> void:
		_check(_whole(window.panel) and (window.drawn == 1.0 or at.begins_with("4")), "%s stands whole, size %s: %s" % [what, at, window.drawn]))


## Waits till «Передать мир» has packed its world.
func _packed(window: HandWorld) -> void:
	for i in 2000:
		if window._job == null:
			return
		await process_frame


## The world of folder `dir` and world.json `saved` with two characters of this device's player: the one played alone, two
## days ago, and a server's, ten days ago («на прошлой неделе», the longest words of when). The files of its players
## (_players_of).
func _two_of_one(dir: String, saved: Dictionary) -> Dictionary:
	var world := WorldStore.new(dir)
	world.write_json(WorldStore.WORLD, saved)
	var guest := OwnPlayer.file_of(OwnPlayer.name_of(Seal.KEPT + Seal.name_of(Seal.public_of(PlayerKey.mine()))))
	var now := Time.get_unix_time_from_datetime_string(Time.get_datetime_string_from_system())
	for r: Array in [[OwnPlayer.FILE, 7, {"saved": Time.get_datetime_string_from_unix_time(now - 2 * 86400)}],
			[guest, 5, {"id": 2, "name": "Аня", "saved": Time.get_datetime_string_from_unix_time(now - 10 * 86400)}]]:
		var bag := Inventory.new()
		bag.add("resources:branch", r[1])
		world.write_json(r[0], {"format": WorldStore.FORMAT, "position": [1.0, 20.0, 1.0], "inventory": bag.to_dict()}.merged(r[2]))
	return _players_of(dir)


## The players' files of the world in folder `dir`: their texts by name.
func _players_of(dir: String) -> Dictionary:
	var out := {}
	for f: String in DirAccess.get_files_at(dir + "/" + WorldStore.PLAYERS):
		out[f] = FileAccess.get_file_as_string("%s/%s/%s" % [dir, WorldStore.PLAYERS, f])
	return out


func _branches_of(record: Dictionary) -> int:
	var bag := Inventory.new()
	bag.from_dict(record.get("inventory", {}))
	return bag.count("resources:branch")


## The page «Редакторы» turns in the menu's own scene; an editor asked for there opens in Main's menu, where no world was
## ever made, and so does every other one of the page.
func _editors_alone(start: Node) -> void:
	Works.path = ROOT.get_base_dir().path_join("works.json")
	start.menu.buttons.editors.pressed.emit()
	_check(start.menu.page_now == "editors" and start._wait < 0, "the page of the editors turns without the rest of the game")
	start.menu.buttons.pictures.pressed.emit()
	var main := await _main_after(start)
	_check(main != null and main.menu.page_now == "editors" and not main.menu.loading and not main.world_started,
		"an editor asked for there loads the rest of the game and no world")
	var mm = main.menu
	_check(_over_menu(mm).get_script().resource_path == "res://src/client/ui/editor/works_window.gd" and not mm._column.visible,
		"and is open over Main's menu")
	_over_menu(mm).back()
	await _frames(2)
	for e: Array in mm.EDITORS:
		mm.buttons[e[0]].pressed.emit()
		await _frames(2)
		_check(_over_menu(mm).get_script().resource_path == e[2] and not mm._column.visible, "the editor «%s» opens with no world" % e[0])
		_over_menu(mm).back()
		await _frames(2)
		_check(mm._column.visible and mm.page_now == "editors", "and gives the page back")
	await _works_tiles(mm)
	await _leave(main)
	DirAccess.remove_absolute(Works.path)
	Works.path = Works.PATH


## The tiles of the lists of works fill their rows, and the picture of each keeps inside it (CellFit, in `_frames`).
func _works_tiles(mm) -> void:
	var was: Vector2i = root.size
	for size: Vector2i in [Vector2i(1200, 2608), Vector2i(720, 1560), Vector2i(1280, 720)]:
		root.size = size
		for what: Array in [["pictures", "painting"], ["pictures", "rug"], ["pictures", "banner"], ["books", ""]]:
			mm.buttons[what[0]].pressed.emit()
			await _frames(3)
			var w: Control = _over_menu(mm)
			w.show_group(what[1])
			while not w._to_draw.is_empty():
				await process_frame
			await _frames(2)
			for grid: GridContainer in w._list.find_children("*", "GridContainer", true, false):
				var last: Control = grid.get_child(w._across - 1)
				_check(absf(last.position.x + last.size.x - w._list.size.x) < 2.0, "%s %s at %s: %d tiles fill the row (%s of %s)" % [
					what[0], what[1], size, w._across, last.position.x + last.size.x, w._list.size.x])
			w.back()
			await _frames(2)
	root.size = was


## The menu's own scene, up over the test's saves.
func _start_scene() -> Node:
	var start: Node = load("res://scenes/start.tscn").instantiate()
	start.save_root = ROOT
	root.add_child(start)
	current_scene = start
	await _frames(5)
	return start


## Main once it took the place of `start`, null if it never came in `most` frames.
func _main_after(start: Node, most := 120) -> Node:
	for i in most:
		await process_frame
		if current_scene != null and current_scene != start:
			await _frames(4)
			return current_scene
	return null


## The menu's own scene made anew in the place of `start`, with what the disk holds by now.
func _start_again(start: Node) -> Node:
	await _leave(start)
	return await _start_scene()


func _leave(scene: Node) -> void:
	if scene == null:
		return
	current_scene = null
	scene.queue_free()
	await _frames(2)


## «Бросить в море» in the bag, once the server took the bottle (InventoryWindow._threw, Props.cast, Player.throw): the
## player turns to the sea and swings the arm, the bottle in the hand in place of what it holds until the strike; then
## the bottle flies and the sheet of what the hands hold shows again, in the figure's reflection too. A swing cut short
## lets the bottle go at once; one the server did not take is not thrown. The reflection follows what is held as well.
func _run_throw() -> void:
	var p = main.player
	var bottle := "resources:sealed_bottle"
	var to: Vector3 = p.position + Vector3(4.0 * WorldData.CELL, 0.0, 0.0)
	main.hud.bag._threw(false, to, bottle)
	_check(p.work_kind == "" and p._loosed.is_null(), "a bottle the server did not take is not thrown")
	# The player's picture in the water, as WaterEffects keeps one (none is there: no water is near).
	var water = main.effects.water
	var level: int = water.level
	var mirror := MeshInstance3D.new()
	mirror.material_override = ShaderMaterial.new()
	mirror.set_meta("level", p.position.y)
	water.add_child(mirror)
	water.level = 2
	water._look = INF
	water._mirrors[p.sprite] = mirror
	var mirrored := func() -> bool: return mirror.material_override.get_shader_parameter("sprite_texture") == p.sheet.texture
	var facing: String = p.facing
	p.facing = "n"
	main.hud.bag._threw(true, to, bottle)
	_check(p.work_kind == p.THROW and p.facing == "e" and main.controls.cooldown > 0.0 and not p._loosed.is_null(),
		"thrown, the player turns to the sea, the hands are busy and the bottle has not left them yet")
	var in_hand := false
	var in_water := false
	var gone_at := -1.0
	var flew := []
	var from := Time.get_ticks_msec()
	while p.work_kind == p.THROW and Time.get_ticks_msec() - from < 20000:
		await process_frame
		if p.sheet != p.whole:
			in_hand = in_hand or p.anim == p.THROW and p.sheet.first == p.Figure.data().works[p.THROW].columns[0]
			in_water = in_water or mirrored.call()
		if gone_at < 0.0 and p._loosed.is_null():
			gone_at = p._work_time / p.work_length
			flew = main.props._flying.filter(func(f: Array) -> bool: return f[0] == bottle)
	_check(in_hand and in_water, "the bottle shows in the hand as the arm swings (%s), and in the water (%s)" % [in_hand, in_water])
	# The strike stands a rounding short of the half (0.7 * 3 / 6 < 0.35), and a frame may end right there.
	_check(gone_at > 0.4999 and gone_at < 0.95, "it leaves the hand at the strike, half the swing on (%.2f)" % gone_at)
	_check(flew.size() == 1 and Vector2(flew[0][1].x - to.x, flew[0][1].z - to.z).length() < 0.01, "and flies where the sea is: %s" % [flew])
	await _frames(2)
	_check(p.sheet == p.whole and p.sheet.first == 0 and mirrored.call(), "then the hands' own sheet shows again, in the water too")
	main.hud.bag._threw(true, to, bottle)
	from = Time.get_ticks_msec()
	while p.sheet == p.whole and Time.get_ticks_msec() - from < 20000:
		await process_frame
	_check(p.sheet != p.whole and not p._loosed.is_null() and not p.throw({}, 0.7, to, Callable()), "a second bottle waits while one is in the hand")
	p.work_kind = ""
	_check(p._loosed.is_null() and p.sheet == p.whole and main.props._flying.any(func(f: Array) -> bool: return f[0] == bottle and not flew.has(f)),
		"a swing cut short lets the bottle go at once")
	var was = p.whole
	var held: Dictionary = p.held
	p.hold({}, main.hands.look("tools:stone_axe"), "right")
	from = Time.get_ticks_msec()
	while p.whole == was and Time.get_ticks_msec() - from < 20000:
		await process_frame
	await _frames(2)
	_check(p.sheet != was and mirrored.call(), "a thing taken in the hand shows in the water too")
	p.hold(held.left, held.right, held.active)
	p.facing = facing
	main.controls.cooldown = 0.0
	water._mirrors.erase(p.sprite)
	water._look = 0.0
	water.level = level
	mirror.queue_free()
	await _frames(2)


func _run_start() -> void:
	WorldStore.new(ROOT).erase()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(NextStep.PATH))
	main = await _start()
	_check(not main.save.has_save, "a new world has no save")
	# The newcomer's lines know one just made: the client is told when their life began.
	main.hud.next_step.look_again()
	_check(main.character.born >= 0.0 and main.hud.next_step._left > 0.9,
		"a newcomer's first day is counted from their first look at the world: born %s, %s of it left" % [main.character.born, main.hud.next_step._left])
	_check(main.hud.book_hint._newborn(), "and all that comes over them is news")
	await _frames(2)
	_check(KnownBiomes.has(Biomes.of(main.clock.biome).get("id", "no biome")), "the biome the player stands in is one a new world may start in")
	await _shades("in a new world")
	var bag := Bag.new()
	main.save.track("bag", bag)
	bag.items = {"core:stick": 3.0}
	main.host.player.inventory.add("resources:branch", 7)
	main.host.player.inventory.add("resources:fiber", 9)
	main.host.player.vitals.satiety = 42.0


## The statistics go on while the game is paused (the user's ask, 2026-12-22): under the pause menu every
## frame is counted, the numbers are drawn anew and a long frame is a freeze told with the pause; the average
## rate and the ordinary frame stay the game's own.
func _run_stats_paused() -> void:
	var hud = main.hud
	var perf = main.perf
	# The warm-up's end counts the statistics anew (PerfPanel.warmed_up), under the pause too.
	await _warmed()
	hud.toggle_stats()
	hud.toggle_menu()
	# The frame the menu opened in was still the game's.
	await _frames(2)
	var played: int = perf._total_frames
	var usual: PackedFloat32Array = perf.usual.duplicate()
	perf._frames.fill(0.0)
	perf.text_label.text = ""
	await _wait_ms(int(perf.REFRESH * 1000.0) + 200)
	await _frames(2)
	_check(main.get_tree().paused and perf.is_visible_in_tree() and perf._recent().size() > 1 and perf.text_label.text != "",
		"under the pause menu the statistics count the frames and draw the numbers anew: %d frames, \"%s\"" % [
			perf._recent().size(), perf.text_label.text])
	OS.delay_msec(int(perf.BIG_FREEZE_MS))
	await process_frame
	_check(not perf.last_freeze.is_empty() and perf.last_freeze[0] >= perf.BIG_FREEZE_MS and perf.PAUSE in perf.last_freeze[2],
		"a long frame there is a freeze told with the pause: %s" % [perf.last_freeze])
	_check(perf._total_frames == played and perf.usual == usual,
		"the average rate and the ordinary frame stay the game's: %d frames of %d, %s of %s" % [
			perf._total_frames, played, perf.usual, usual])
	hud.toggle_menu()
	await _frames(3)
	_check(perf._total_frames > played, "the menu closed, the game's own frames are averaged again")
	_check(perf.get_parent() == hud, "and the statistics stand in the interface again")
	hud.toggle_stats()


## The game sent to the background (a hidden tab, an app behind another) is muted and
## stops under its pause menu, which stays when it comes back; over a menu already open
## nothing more opens.
func _run_away() -> void:
	var hud = main.hud
	var away = main.away
	_check(not main.get_tree().paused and not hud.pause_open(), "the game runs before it goes to the background")
	away.set_away(true)
	_check(AudioServer.is_bus_mute(0), "in the background the game is muted")
	_check(main.get_tree().paused and hud.pause_open(), "in the background a game here stops under its pause menu")
	# Seconds away: the first frame back under the pause menu does not build the world
	# over them (an Android app stayed black a second, 2026-12-07), nor is it a freeze of
	# the statistics, which go on under that menu.
	main.chunks._jobs_end = Time.get_ticks_usec() - 3000000
	main.perf._frame_at = Time.get_ticks_usec() - 3000000
	var freezes: int = main.perf._freezes
	away.set_away(false)
	_check(not AudioServer.is_bus_mute(0), "back from the background the sound comes back")
	_check(main.get_tree().paused and hud.pause_open(), "and the pause menu waits for the player")
	await main.get_tree().process_frame
	_check(main.chunks.load_budget < main.chunks.LOAD_MAX_US / 2,
		"the first frame back does not build the world over the time away")
	_check(main.perf._freezes == freezes, "nor is the time away a freeze: %s" % [main.perf.last_freeze])
	away.set_away(true)
	_check(hud.pause_open(), "going away again over the open menu leaves it open")
	away.set_away(false)
	hud.toggle_menu()
	_check(not main.get_tree().paused and not hud.pause_open(), "the menu closed, the game goes on")
	# Not over a benchmark run: under the menu its shaders' warm-up stood, waiting for the game's frames (a PC's first
	# start after an update, 2026-12-16); it leaves the time away out of its cases itself (Away.time_away).
	var was: int = away.time_away()
	main.benchmark.running = true
	away.set_away(true)
	var stopped: bool = main.get_tree().paused or hud.pause_open()
	var gone := Time.get_ticks_msec()
	while Time.get_ticks_msec() - gone < 30:
		await main.get_tree().process_frame
	var counting: int = away.time_away() - was
	away.set_away(false)
	main.benchmark.running = false
	_check(not stopped and counting >= 30 and away.time_away() - was >= 30 and not AudioServer.is_bus_mute(0),
		"a benchmark run goes on in the background, muted, the time away told to it (%d ms)" % counting)


## Till the shaders are made ready, half a minute at most.
func _warmed() -> void:
	var until := Time.get_ticks_msec() + 30000
	while main.warmup != null and Time.get_ticks_msec() < until:
		await process_frame


## A warm-up of three frames.
class ShortWarmup:
	extends "res://src/client/view/shaders/shader_warmup.gd"
	var steps_left := 3

	func step() -> bool:
		steps_left -= 1
		return steps_left <= 0


## The game paused in the middle of the shaders' warm-up: it goes on, as the loading screen waits for it. The report of a
## benchmark waits for its end: opened over it, the game never came out of the loading (a user's phone, 2026-12-29).
func _run_warm_pause() -> void:
	var bench = main.benchmark
	await _warmed()
	var long := ShortWarmup.new(main)
	long.steps_left = 1 << 30
	main.warmup = long
	bench._show_report = true
	bench.set_process(true)
	await _frames(4)
	_check(bench._show_report and not main.hud.settings_open() and not main.get_tree().paused, "the benchmark's report waits for the warm-up")
	bench._show_report = false
	main.hud.toggle_menu()
	main.warmup = ShortWarmup.new(main)
	await _frames(6)
	_check(main.get_tree().paused and main.warmup == null, "the warm-up goes on under the pause")
	main.hud.toggle_menu()


## «Отправить отчёт» after a long freeze (HudMenus.offer_report; the user's pick 2026-12-23): the first one is told by a
## card over the game; once it was closed or left alone, the next one by a line; after a report sent, by a card again. The
## pause has the button until then.
func _run_freeze() -> void:
	var hud = main.hud
	var s = main.settings
	var kept: bool = s.value("freeze_quiet")
	s.keep("freeze_quiet", false)
	# The headless window starts 64 pixels wide: the menu's buttons would scroll in it.
	var was_size: Vector2i = root.size
	root.size = Vector2i(360, 800)
	await _frames(3)
	# While the shaders are made ready the game stands still by itself: nothing is told till then.
	await _warmed()
	main.benchmark.running = true
	main.perf.stalled.emit(30)
	main.benchmark.running = false
	_check(hud.froze == 0, "a benchmark run stands still by itself: nothing is told")
	# Only one who takes part in the testing is told (Settings.asks_freezes).
	var agreed: Array = [s.improve, s.testing_unlocked]
	s.improve = false
	s.testing_unlocked = false
	main.perf.stalled.emit(30)
	_check(hud.froze == 0 and await _stall_card(false) == null, "without «Помощь в улучшении» no freeze is told of")
	s.improve = true
	# Under the pause the card waits.
	hud.toggle_menu()
	main.perf.stalled.emit(7)
	await _wait_ms(300)
	_check(main.menu.buttons.has("froze") and not hud.asks._asks.has("stall"), "the pause has the button, the card waits under it")
	s.improve = false
	main.menu.fill_page("top")
	_check(not main.menu.buttons.has("froze"), "the consent taken back, the button is gone")
	s.improve = true
	hud.toggle_menu()
	var card = await _stall_card(true)
	_check(card != null and card.head().text == Lang.f("[froze_card]", [7]) and s.value("freeze_quiet"),
		"the first long freeze is told by a card")
	if card == null:
		return
	card.answered.emit(false)
	await _frames(2)
	_check(not hud.asks._asks.has("stall") and not hud.asks.missed() and not main.get_tree().paused, "closed, it is gone and the game goes on")
	main.perf.stalled.emit(6)
	await _stall_card(false)
	var lines: Array = hud.toasts.find_children("*", "Label", true, false).map(func(l: Label) -> String: return Lang.t(l.text))
	_check(not hud.asks._asks.has("stall") and lines.has(Lang.f("[froze_toast]", [6])), "the next one is told by a line: %s" % [lines])
	hud.toggle_menu()
	await _frames(2)
	_check(await _tap(main.menu.buttons.froze), "the pause's button takes a tap")
	await _frames(2)
	var window = _report_window(hud)
	_check(window != null and not hud.pause_open() and window._shown.text.contains("froze for 7 s"),
		"it opens the report of the longest freeze")
	if window == null:
		return
	_check(not window._shown.text.contains(str(main.world_seed)), "the report does not name the world")
	var opened := []
	window.open_page = func(address: String) -> bool:
		opened.append(address)
		return opened.size() > 1
	window.words.text = "Копал"
	_check(await _tap(window.send), "«Отправить» takes a tap")
	await _frames(2)
	_check(opened.size() == 1 and opened[0].contains("title=Freeze") and window.became.text.contains(Lang.t("[report_not_opened]").left(20))
		and hud.froze == 7, "a page that did not open: the window says so, the freeze is not told of")
	_check(await _tap(_button_in(window, "[report_open_again]")), "«Открыть ещё раз» takes a tap")
	await _frames(2)
	_check(opened.size() == 2 and window.became.text == "[report_opened]" and hud.froze == 0 and not s.value("freeze_quiet"),
		"opened: the next freeze is told by a card again")
	_check(window._whole.contains("What happened: Копал"), "the player's words go with it")
	_check(await _tap(_button_in(window, "[close]")), "«Закрыть» takes a tap")
	await _frames(3)
	_check(hud.pause_open() and not main.menu.buttons.has("froze"), "the pause is back without the button")
	hud.toggle_menu()
	main.perf.stalled.emit(9)
	card = await _stall_card(true)
	_check(card != null, "and so it is")
	if card != null:
		card.answered.emit(true)
	await _frames(2)
	window = _report_window(hud)
	_check(window != null and main.get_tree().paused, "the card's button opens the report over the pause")
	if window != null:
		window.back()
	await _frames(2)
	_check(hud.pause_open() and main.menu.buttons.has("froze") and s.value("freeze_quiet"), "not sent: the pause keeps the button")
	await _line_aside()
	hud.toggle_menu()
	hud.froze = 0
	await _try_report()
	hud.froze = 0
	s.keep("freeze_quiet", kept)
	s.improve = agreed[0]
	s.testing_unlocked = agreed[1]
	root.size = was_size
	await _frames(2)


## «Try the report» of «Debug» (PerfPanel.try_stall): the settings and the pause close, the game really stands still, the
## card tells of it as of any freeze, and the report's title says that it was a test.
func _try_report() -> void:
	var hud = main.hud
	var unlocked: bool = main.settings.testing_unlocked
	main.settings.testing_unlocked = true
	# The tab is one of the detailed ones.
	var was_all: bool = main.settings.values.all_settings
	main.settings.set_value("all_settings", true)
	main.settings.keep("freeze_quiet", false)
	hud.toggle_menu()
	hud.open_settings("test")
	hud.settings_window.show_section("debug")
	await _frames(2)
	var button := _button_in(hud.settings_window, Lang.f("[try_the_report]", [6]))
	main.settings.testing_unlocked = unlocked
	main.settings.set_value("all_settings", was_all)
	_check(button != null, "«Debug» has the button that tries the report")
	if button == null:
		return
	button.pressed.emit()
	_check(not hud.settings_window.visible and not main.get_tree().paused, "the game goes on without the windows")
	await _until(func() -> bool: return hud.asks._asks.has("stall"), 20000)
	_check(hud.froze == 6 and hud.asks._asks.has("stall"), "it stands still for 6 s and the card tells of it: %d" % hud.froze)
	var title: String = load("res://src/client/ui/debug/run_report.gd").new(main, hud.froze).title()
	_check(title.begins_with("Freeze ") and title.ends_with(": " + main.perf.TRY), "its title says that it was a test: %s" % title)
	if hud.asks._asks.has("stall"):
		hud.asks._asks["stall"].card.answered.emit(false)
	await _frames(2)


## On a phone on its side the line that told of the freeze stands beside the report's window, not over its title, and is
## back under the state once the window is shut.
func _line_aside() -> void:
	var hud = main.hud
	var was: Vector2i = root.size
	var turns: bool = main.view.turning
	var touch: bool = main.controls.touch
	var line := func() -> Rect2: return Rect2(hud.toasts.global_position,
		hud.toasts.get_combined_minimum_size() * hud.toasts.get_global_transform().get_scale())
	main.view.turning = true
	main.controls.set_touch(true)
	root.size = Vector2i(2608, 1200)
	await _frames(3)
	hud.toasts.clear()
	main.perf.stalled.emit(6)
	await _notices_come(hud)
	var alone: Rect2 = line.call()
	# A notice of the game's own may come beside it at any time: the line's own size is judged, and where the list begins.
	var told: Control = hud.toasts.get_child(0)
	var wide := told.get_combined_minimum_size()
	hud.open_report()
	await _frames(3)
	var window = _report_window(hud)
	_check(alone.intersects(window.panel.get_global_rect()) and not line.call().intersects(window.panel.get_global_rect()),
		"the line is beside the report's window: %s, before it %s, the window %s" % [line.call(), alone, window.panel.get_global_rect()])
	window.back()
	# The menu is back, the interface hidden under it: it is laid out as it shows again.
	hud.toggle_menu()
	await _frames(2)
	_check(line.call().position.is_equal_approx(alone.position) and is_instance_valid(told)
		and told.get_combined_minimum_size().is_equal_approx(wide), "and back in its place: %s, it was %s; the line of the freeze %s, it was %s" % [line.call(), alone,
			told.get_combined_minimum_size() if is_instance_valid(told) else "gone", wide])
	hud.toggle_menu()
	hud.toasts.clear()
	main.controls.set_touch(touch)
	main.view.turning = turns
	root.size = was
	await _frames(3)


## The card of a long freeze once it is up, waited for as long as one asked for takes (or as long again with none
## awaited): null for none.
func _stall_card(awaited: bool) -> Control:
	var until := Time.get_ticks_msec() + (5000 if awaited else 400)
	while Time.get_ticks_msec() < until and not (awaited and main.hud.asks._asks.has("stall")):
		await process_frame
	return main.hud.asks._asks["stall"].card if main.hud.asks._asks.has("stall") else null


func _report_window(over: Node) -> Control:
	for c in over.get_children():
		if c.get_script() != null and c.get_script().resource_path == "res://src/client/ui/debug/report_window.gd" and not c.is_queued_for_deletion():
			return c
	return null


## A duel's look of the HUD (Hud.set_dueling; the user's asks, 2026-12-22): under the duel's band the
## state, the minimap and the buttons round it hide, a phone held upright shows both hands, the hotbar
## holds only the bag's weapons and medicine (a number key takes them; nothing is let go on them) and
## the action button turns burgundy; all is back as it was once the duel is over. The duel is the
## client's copy alone.
func _run_duel_hud() -> void:
	var hud = main.hud
	var inv = main.host.player.inventory
	var c = main.controls
	var hands: Array = c.hands.duplicate()
	var active: int = c.active
	inv.add("tools:wooden_sword", 1)
	inv.add("plants:bandage", 3)
	for i in 60:
		if main.character.count("plants:bandage") >= 3:
			break
		await process_frame
	var was_touch: bool = hud.touch
	var was := Rect2(hud.position, hud.size * hud.scale)
	hud.set_touch(true)
	hud.fit(Rect2(0, 0, 1200, 2608))
	await _frames(2)
	_check(hud.one_hand() and not hud.dueling, "a phone held upright shows one hand out of a duel")
	main.duel.take([], [2, "Боря", 3.0, 180.0, 100, 100], 0)
	await _frames(2)
	_check(hud.dueling and hud.duel_bar.visible and not hud.one_hand(), "a duel shows its band and both hands")
	_check(not hud.vitals.get_parent().visible and not hud.minimap.visible and hud.level_shown() == null
		and hud.cross_shown() == null, "the state, the minimap and the buttons round it hide in a duel")
	var things: Array = hud.duel_items
	_check("tools:wooden_sword" in things and "plants:bandage" in things and not "resources:branch" in things
		and not "resources:fiber" in things, "a duel's hotbar holds the bag's weapons and medicine only: %s" % [things])
	c.select_slot(things.find("plants:bandage"))
	_check(c.held() == "plants:bandage", "a hotbar key in a duel takes its thing into the hand")
	_check(hud.drop_cells().size() == 2 and hud.slot_of(hud.hotbar_slots[0]) == -1,
		"nothing from the bag is let go on a duel's things, only on the hands")
	_check(hud._action_mode == UiStyle.DUEL_LOOK, "the action button takes the duel's look")
	_check(not hud.clock_panel.visible and not hud._bag_meter.visible and not hud.hotbar_strip.scrolls(),
		"the clock and the bag's weight hide in a duel and its things need no arrows")
	hud.dash_button.visible = true
	hud.shield_button.visible = true
	var was_size: int = hud.control_size
	for left in [false, true]:
		for k in hud.CONTROL_SIZES.size():
			hud.control_size = k
			hud.left_handed = left
			hud._place()
			var parts: Array = [hud.stick, hud.action_button, hud._jump, hud.dash_button, hud.shield_button, hud.hotbar]
			for i in parts.size():
				_check(hud.get_global_rect().encloses(parts[i].get_global_rect()), "a duel's control %d on the screen, size %d, left %s" % [i, k, left])
				for j in range(i + 1, parts.size()):
					_check(not parts[i].get_global_rect().intersects(parts[j].get_global_rect()),
						"a duel's controls %d and %d lie apart, size %d, left %s" % [i, j, k, left])
	hud.control_size = was_size
	hud.left_handed = false
	hud._place()
	# Ended with no word of how: the band stays as long as an end's word would (DuelBar.END_SHOWN).
	main.duel.take([], [], 0)
	await _wait_ms(int(DuelBar.END_SHOWN * 1000.0) + 300)
	await _frames(2)
	# (The state is back where the body has something to tell: _left_corner.)
	_check(not hud.dueling and not hud.duel_bar.visible and hud.minimap.visible
		and hud.vitals.get_parent().visible == hud.vitals.visible and hud.one_hand()
		and hud.clock_panel.visible and hud._bag_meter.visible
		and hud._action_mode != UiStyle.DUEL_LOOK, "after the duel the HUD is as it was")
	_check(hud.slot_of(hud.hotbar_slots[0]) == 0 and hud.drop_cells().size() > 2, "the hotbar is the bag's first row again")
	hud.fit(was)
	hud.set_touch(was_touch)
	inv.remove("tools:wooden_sword", 1)
	inv.remove("plants:bandage", 3)
	await _frames(3)
	c.hands = hands
	c.active = active
	hud.refresh_hands()


func _run_craft() -> void:
	# A cord being made, an axe worn and ground down by a whetstone, a workbench placed and a log in the spawn chest.
	var shop = main.host.workshop
	_check(shop.start(shop.knowledge.recipes().filter(func(r: Dictionary) -> bool: return r.id == "materials:cord")[0], 2) == 2,
		"cord is known from fibre and queued")
	# The second is not done before the world is saved, however slow the machine (_run_server_store puts its time back).
	shop.queue.jobs[-1].left = 600.0
	main.host.player.inventory.add("tools:stone_axe", 1, 17, null, Inventory.NORMAL, Marks.join("tools:stone_axe", "", "", 30))
	main.host.player.inventory.add("tools:workbench", 1)
	_check(main.props.put_from_bag("tools:workbench"), "a workbench is placed in front of the player")
	main.session.placed.chest_items.add("resources:log", 2)


## The things that stand on the land drawn throw their shade on the floor by them (FloorShade), `when`: they are known before
## their chunks are drawn, or set down on those drawn already. The shade is laid a chunk a frame, and beasts lay a home at any
## moment, so those waiting for their turn have it first.
func _shades(when: String) -> void:
	await _until(func() -> bool: return main.props.floor_shade._stale.is_empty(), 5000)
	var stand := 0
	var bare := []
	for e: Dictionary in main.placed.things:
		var key := WorldData.chunk_key(e.cell.x, e.cell.z)
		if main.props.shade_of(e).is_empty() or not main.chunks.is_shown(key):
			continue
		stand += 1
		if main.props.floor_shade._nodes.get(key) == null:
			bare.append([e.item, e.cell])
	_check(stand > 0 and bare.is_empty(), "%s: %d things stand with their shade on the floor, without it %s" % [when, stand, bare])


## A chunk let go of takes the shade of its things along; drawn again (a base come back to) it has it again.
func _shade_with_chunk() -> void:
	var stand: Array = main.placed.things.filter(func(e: Dictionary) -> bool: return not main.props.shade_of(e).is_empty())
	if stand.is_empty():
		return
	var key := WorldData.chunk_key(stand[0].cell.x, stand[0].cell.z)
	main.chunks.unload_chunk(key)
	var gone: bool = not main.props.floor_shade._nodes.has(key)
	main.chunks.build_chunk(key)
	await _frames(2)
	_check(gone and main.props.floor_shade._nodes.get(key) != null, "the shade of the things goes and comes with their chunk")


func _run_marker() -> void:
	# A marker, and a far region of the map as if explored, one pixel painted red.
	main.markers.add(Vector2i(120, -40), 4, "cave", "Грот\tу реки, очень длинное имя")
	main.markers.set_shared(0, true)
	mm = main.hud.minimap
	far = Vector2i(40, -40)
	mm.region(far).image.set_pixel(3, 5, Color.RED)
	mm.unsaved[far] = true
	explored = mm.regions.keys()
	main.save.begin()


func _run_pit() -> void:
	# A pit dug three cells deep beside the player, who then steps aside.
	w = main.world
	var p := Vector3i((main.player.position / main.CELL).floor())
	pit = Vector3i(p.x + 3, 0, p.z)
	top = w.surface_y(pit.x, pit.z)
	for y in range(top - 3, top):
		w.set_cell(pit.x, y, pit.z, Mat.AIR)
		main.chunks.on_cell_changed(Vector3i(pit.x, y, pit.z))
	main.player.position += Vector3(-1.0, 0.0, 0.5)
	main.host.place(main.player.position)
	main.session.clock.day = 5
	main.session.clock.time_of_day = 0.6
	for i in 10:
		await process_frame
	await _shades("set down in play")


func _run_save() -> void:
	# Nature's light layer (audit DATA-102): a far chunk's branch lying its time is saved in world.json.
	var lies: Vector3 = (Vector3(FAR_LIGHT.x * WorldData.CHUNK, 10, FAR_LIGHT.y * WorldData.CHUNK) + Vector3(3.5, 0.0, 3.5)) * WorldData.CELL
	main.world.nature[FAR_LIGHT] = {"drops": [["core:stick", lies, 0.5, 2, main.session.clock.now() + 10.0]]}
	# A blueprint left unbuilt (user 2026-12-07: it was gone from the screen after coming back).
	var at := Vector3i((main.player.position / WorldData.CELL).floor())
	ghost = []
	for i in 3:
		ghost.append(at + Vector3i(3, 1, i))
		main.session.plans.cells[ghost[i]] = "materials:planks"
	main.session.plans.changed.emit(ghost, "materials:planks")
	# How much is left until the next finds (Finds, decision 240).
	main.host.player.finds.left = {"resources:flint": 1.25, "materials:chalk": 0.5}
	# Their album of cards (Album): parts, a card put together, parts that fit any card: many, as the deeds of the test
	# itself (a morning's mist) bring one more now and then, by chance.
	main.host.player.album.add_parts("core:bear", 6, 2)
	main.host.player.album.make("core:bear", 0)
	main.host.player.album.wild = 40
	# Their melodies: the first of the bundles' deleted, one of their own written past the last.
	var presets := Music.mine(main.host.player).size()
	_check(main.session.music.delete(main.host.player, 0) and main.session.music.save(main.host.player, presets - 1,
		{"title": "Своя", "beat": 0.3, "steps": 8, "tracks": {"main": [[0, 2, 4], [4, 5, 2]]}}), "a melody is deleted, one written")
	melodies = Music.mine(main.host.player).duplicate(true)
	# They have walked here for a while (Character.life).
	main.host.player.life.walked = 500.0
	# A raft left moored far off (user 2026-12-11: gone from the screen once the game started again).
	main.session.actions.vessels.launch("tools:raft", main.player.position + Vector3(40.0, 0.0, 0.0), 0.0, 0)
	# A save while playing: taken in a frame, its files written by a worker thread where there are threads (optimization
	# row 17), else a step a frame (the browser; row 9): the chunks, the player, world.json joined, written, all moved.
	for inline: bool in [false, true]:
		main.save.no_thread = inline
		main.save._clock = main.save.INTERVAL
		frames = 0
		var threaded := false
		await process_frame
		# By time, not by frames: a frame takes some 7 ms here, and on a busy machine the thread's files took more than a
		# hundred of them (2026-12-23), the next round then met the thread still at work.
		var until := Time.get_ticks_msec() + 20000
		while main.save.writing() and Time.get_ticks_msec() < until:
			threaded = threaded or main.save.by_thread()
			await process_frame
			frames += 1
		_check(not main.save.writing() and main.save.has_save and WorldStore.remove_beside(main.save.store.dir) == 0,
			"the game saves while playing (%d frames, %s), nothing left beside" % [frames, "a step a frame" if inline else "thread"])
		_check(threaded == (not inline and SaveWriter.can_thread()) and (not inline or frames >= 2),
			"a worker thread writes it only where there are threads, else it goes over frames of its own (%d)" % frames)
	main.save.no_thread = false
	# What was told on the screen goes with the map.
	main.hud.messages.tell("card", "[the_bag_is_full]", "told before the save", [["card", "core:bear"]])
	told_last = main.hud.messages.list[-1].duplicate(true)
	# current.json once a session: it names this world already.
	var current := WorldStore.root + "/current.json"
	DirAccess.remove_absolute(current)
	main.save.flush()
	_check(not FileAccess.file_exists(current), "current.json is not written again by every save")
	WorldStore.write_current(main.world_seed, main.world_options)
	var dir: String = main.save.store.dir
	var maps: Dictionary = main.save.store.read_maps()
	var region_px: int = main.hud.minimap.REGION_PX
	_check(not maps.is_empty() and main.hud.minimap.unsaved.is_empty()
		and maps.values().all(func(d: PackedByteArray) -> bool: return d.size() == region_px * region_px * 4),
		"the map's regions are saved with the world and read back (FastLZ, read as zstd was)")
	var marks: Dictionary = main.save.store.read_json(MapKeeper.MARKS)
	var record: Dictionary = main.save.store.read_json(OwnPlayer.FILE)
	_check(marks.markers.list.size() == 1 and not marks.trail.points.is_empty() and not record.is_empty() and not record.has("markers")
		and not record.has("trail"), "the markers and the way walked are saved with the map, not in the player's record")
	_check(not DirAccess.dir_exists_absolute(MapKeeper.root), "a world of this device keeps no other map")
	var number: Variant = main.save.store.read_json(WorldStore.WORLD).get(WorldStore.ID)
	_check(WorldStore.is_number(number) and WorldStore.id_of(main.save.meta) == number, "the world has a number of its own: %s" % [number])
	_check(FileAccess.file_exists(dir + "/" + WorldStore.BACKUP) and WorldStore.remove_beside(dir) == 0
		and main.world.unsaved.is_empty(), "a save keeps the world.json before it and leaves nothing beside its files")
	var listed := WorldStore.list_worlds()
	_check(listed.size() == 1 and listed[0].seed == main.world_seed and listed[0].day == 5, "the world list shows the save")
	_check(int(WorldStore._summary_at(dir).get("sky", {}).get("day", 0)) == 5,
		"from the summary saved with it, not the whole world.json (DATA-106)")
	stood = main.player.position
	props = main.session.placed.to_list()
	seed_value = main.world_seed
	_check(main.host.workshop.knowledge.recipes().any(func(r: Dictionary) -> bool: return r.id == "tools:torch"),
		"the torch is known with branches and fibre in the bag")
	_check(main.save.meta.get("known", []) == Mods.all(), "a world keeps the bundles there were when it was saved")
	# The device's key is made by a worker thread meanwhile (PlayerKey.prepare): the next save says it.
	PlayerKey.mine()
	main.save.flush()
	main_keys = main.link.own_keys()


func _run_old_world() -> void:
	# Saved as a world from before the torch, and before worlds kept the bundles they knew,
	# with the sword left out: it gets the torch's bundle when it loads, not the sword's.
	store = main.save.store
	var runner: Node = main.host.runner
	_check(runner.get_parent() == root and runner.is_processing(), "the server's loop runs under the tree's root while the game is played")
	# The queue is saved with the second it was worked on, by the world's own count of them: a game closed is no absence
	# to be made up for (AwayWork).
	var queue: Dictionary = store.read_json("players/local.json").get("crafting", {})
	var gap: float = store.read_json(WorldStore.WORLD).sky.ran - queue.get("up_to", -1.0)
	_check(queue.get("up_to", -1.0) > 0.0 and gap < AwayWork.LEAST, "the queue is saved with its second, the world's no further: %.2f s" % gap)
	var held := [weakref(main.session), weakref(main.host.player), weakref(main.session.wildfire)]
	main.queue_free()
	await process_frame
	await process_frame
	_check(not is_instance_valid(runner) and root.get_node_or_null("ServerRunner") == null, "the server's loop goes with the scene")
	# The players ↔ wildfire cycle (Session.close) kept the whole world in memory after each
	# exit or return to the menu, and printed «ObjectDB instances leaked» when the game closed.
	_check(held.all(func(r: WeakRef) -> bool: return r.get_ref() == null),
		"the session, its player and its parts are freed with the scene")
	old_meta = store.read_json(WorldStore.WORLD)
	old_meta.content = 8
	old_meta.erase("known")
	old_meta.mods = Array(old_meta.mods).filter(func(b: String) -> bool: return not b in ["tools/torch", "tools/sword"])
	# And from before worlds had numbers and the map kept the markers: they were in the player's record.
	old_meta.erase(WorldStore.ID)
	var marks: Dictionary = store.read_json(MapKeeper.MARKS)
	var record: Dictionary = store.read_json(OwnPlayer.FILE)
	record.markers = marks.markers
	record.trail = marks.trail
	store.write_json(OwnPlayer.FILE, record)
	DirAccess.remove_absolute(store.dir + "/" + MapKeeper.MARKS)


func _run_server_store() -> void:
	# Hosted as a server since (ServerStore): its teams, fights and next player's number, and the one whose world it is
	# (OwnPlayer), by another number there and with a name.
	var record: Dictionary = store.read_json(OwnPlayer.FILE)
	_check(record.id == OwnPlayer.FIRST and record.key == main_keys[0] and FileAccess.file_exists(PlayerKey.path),
		"the save says whose world it is, by the device's key, made while they played")
	record.merge({"id": 3, "name": "Боря"}, true)
	store.write_json(OwnPlayer.FILE, record)
	var hosted := {"teams": {"teams": [{"id": 1, "name": "Лиса", "lead": 2, "members": [2, 3]}], "names": {"2": "Аня", "3": "Боря"},
		"next": 2}, "fights": {"wars": []}, "next_player": 4, "own": 3}
	old_meta.merge(hosted, true)
	store.write_json(WorldStore.WORLD, old_meta)

	main = await _start()
	_check("tools/torch" in main.world_mods and not "tools/sword" in main.world_mods,
		"a world saved before the torch gets it with the other tools; the sword it left out stays out")
	w = main.world
	_check(main.save.has_save and main.world_seed == seed_value, "the same world starts again from its save")
	_check(main.host.player_id() == 3 and main.link.my_id() == 3 and main.land.mine(3) and main.land.mine(2) and not main.land.mine(4),
		"alone the player goes by the number a server knew them by, their team's land is theirs too")
	_check(not main.team.has_team(), "with nobody of the team to call or write to")
	_check(w.get_cell(pit.x, top - 1, pit.z) == Mat.AIR and w.get_cell(pit.x, top - 3, pit.z) == Mat.AIR,
		"the pit dug is still there")
	_check(main.player.position.distance_to(stood) < 0.01, "the player stands where they stood: %s, %s" % [main.player.position, stood])
	var back := ghost.all(func(c: Vector3i) -> bool: return main.session.plans.cells.get(c) == "materials:planks" and main.plans.cells.get(c) == "materials:planks")
	_check(back, "a blueprint left unbuilt comes back, on the screen too (%d of %d)" % [main.plans.cells.size(), ghost.size()])
	await _frames(2)
	await _shades("in a world loaded")
	await _shade_with_chunk()
	for c: Vector3i in ghost:
		main.session.plans.cells.erase(c)
	main.session.plans.changed.emit(ghost, "")
	var rafts: Array = main.session.actions.vessels.list.keys()
	_check(rafts.size() == 1 and main.boats.vessels.has(rafts[0]),
		"a raft left moored far off comes back, on the screen too (%d, %d drawn)" % [rafts.size(), main.boats.vessels.size()])
	for id: int in rafts:
		main.session.actions.vessels.remove(id)
	_check(main.session.clock.day == 5 and absf(main.session.clock.time_of_day - 0.6) < 0.01, "the clock goes on from the save")
	_check(main.hud.messages.list.any(func(e: Dictionary) -> bool: return e.sub == told_last.sub and e.at == told_last.at and e.pages == told_last.pages),
		"what was told on the screen comes back: %d messages" % main.hud.messages.list.size())
	# The beasts live on meanwhile: a new home is made here and there and one fills up, so of theirs only the place is asked for.
	var stand: Array = main.session.placed.to_list()
	_check(str(stand.filter(func(e: Dictionary) -> bool: return not Placed.is_lair(e))) == str(props.filter(func(e: Dictionary) -> bool: return not Placed.is_lair(e))),
		"the props stand where they stood")
	_check(props.filter(Placed.is_lair).all(func(e: Dictionary) -> bool: return stand.any(func(o: Dictionary) -> bool: return o.item == e.item and str(o.cell) == str(e.cell))),
		"and so do the homes of the beasts")
	_check(main.session.placed.cell_of("tools:workbench") != null and main.session.placed.chest_items.count("resources:log") == 2,
		"the workbench placed and what the chest holds come back")
	_check(main.host.workshop.queue.jobs.size() >= 1 and main.host.workshop.knowledge.seen.has("resources:fiber"),
		"the crafting queue and what the character knows come back")
	for job: Dictionary in main.host.workshop.queue.jobs:
		job.left = minf(job.left, 1.0)
	var axe_slot: int = main.host.player.inventory.slots.find(main.host.player.inventory.slots.filter(
		func(x) -> bool: return x != null and x[0] == "tools:stone_axe")[0])
	_check(main.host.player.inventory.worn(axe_slot) == 17 and Inventory.ground_of(main.host.player.inventory.slots[axe_slot]) == 30,
		"a tool's wear and what a whetstone ground off it come back: %s" % [main.host.player.inventory.slots[axe_slot]])
	var bag2 := Bag.new()
	main.save.track("bag", bag2)
	_check(bag2.items == {"core:stick": 3.0}, "a module gets its part of the player back")
	main.save.begin()
	main.save.flush()
	var kept: Dictionary = store.read_json(WorldStore.WORLD)
	_check(kept.has("sky") and hosted.keys().all(func(k: String) -> bool: return str(kept.get(k)) == str(JSON.parse_string(JSON.stringify(hosted[k])))),
		"single player's save keeps what a server saved in the world: teams, fights, the next number (%s)" % [kept.keys()])
	_check(WorldStore.is_number(kept.get(WorldStore.ID)), "a world without a number gets one with its next save: %s" % [kept.get(WorldStore.ID)])
	_check(not main.trail.cells.is_empty() and store.read_json(MapKeeper.MARKS).get("markers", {}).get("list", []).size() == 1
		and not store.read_json(OwnPlayer.FILE).has("markers"), "the markers and the way walked go over from the player's record to the map")
	var again: Dictionary = store.read_json(OwnPlayer.FILE)
	_check(OwnPlayer.MARKS.slice(0, 2).all(func(k: String) -> bool: return again.get(k) == record[k]) and again.get("name") == "Боря",
		"and whose it is, the name they had there too (%s)" % [again.keys()])
	_check(main.host.player.inventory.count("resources:branch") == 7, "the character's bag comes back")
	_check(main.host.player.finds.left == {"resources:flint": 1.25, "materials:chalk": 0.5},
		"how much is left until the next finds comes back (%s)" % [main.host.player.finds.left])
	_check(main.host.player.album.of("core:bear") == [2, 1, 0, 0, 0, 0, 1, 2] and main.host.player.album.wild >= 40
		and main.character.album.of("core:bear") == main.host.player.album.of("core:bear") and main.character.album.wild >= 40,
		"the album of cards comes back, in the player's own game too: %s, %s, %d and %d that fit any card" % [
		main.host.player.album.of("core:bear"), main.character.album.have, main.host.player.album.wild, main.character.album.wild])
	_check(melodies.size() > 1 and melodies[-1].title == "Своя" and Music.mine(main.host.player) == melodies
		and main.instruments.mine == melodies, "the melodies come back, in the music window's list too: %d, %d in the list, of %d" % [
		Music.mine(main.host.player).size(), main.instruments.mine.size(), melodies.size()])
	var light: Array = main.world.nature.get(FAR_LIGHT, {}).get("drops", [])
	_check(light.size() == 1 and light[0][0] == "core:stick" and light[0][3] == 2 and light[0][1].x > FAR_LIGHT.x * WorldData.CHUNK * WorldData.CELL,
		"what lies its time on a chunk away comes back into nature's light layer (%s)" % [light])
	_check(absf(main.host.player.vitals.satiety - 42.0) < 1.0, "the character's satiety comes back")
	_check(main.hud.book_hint._met and not main.hud.book_hint._newborn() and main.hud.book_hint.due.is_empty(),
		"what they lived through before is old to the line of the article needed now")
	_check(main.markers.list.size() == 1 and main.markers.list[0].cell == Vector2i(120, -40) and main.markers.list[0].color == 4,
		"the markers come back")
	# Their picture and name too, the name cut to Markers.NAME_MOST, the tab a space; a save from before them reads.
	_check(main.markers.list[0].icon == "cave" and main.markers.list[0].name == "Грот у реки, очень д",
		"a marker's picture and name come back: %s" % [main.markers.list[0]])
	_check(main.markers.list[0].shared == true, "and that the team sees it")
	var older = load("res://src/client/game/markers.gd").new()
	older.from_dict({"list": [[3, 4, 2], [5, 6, 1, "nope", 7]]})
	_check(older.list.size() == 2 and older.list[0].icon == "" and older.list[0].name == "" and older.list[1].icon == ""
		and older.list[1].name == "7", "markers saved before pictures and names read: %s" % [older.list])
	mm = main.hud.minimap
	_check(explored.all(func(k: Vector2i) -> bool: return mm.regions.has(k)), "the explored map comes back")
	_check(mm.regions.has(far) and mm.regions[far].image.get_pixel(3, 5).is_equal_approx(Color.RED),
		"a region explored far away comes back as it was painted")


func _run_map_repaint() -> void:
	# A chunk the map already shows is not painted again when it is planted again (the
	# crowns of its neighbours not planted again would go from the map until it is
	# shaped); one not shown yet is painted once planted, with its trees, not bare with
	# its terrain (user 2026-11-21: the rings at the map's edge had no trees).
	gen = main.gen
	seen = Vector2i(main.chunks.load_home.x + 20, main.chunks.load_home.y)
	unseen = seen + Vector2i(0, 3)
	seen_px = Vector2i((seen.x & (mm.REGION - 1)) * mm.CHUNK_PX, (seen.y & (mm.REGION - 1)) * mm.CHUNK_PX)
	seen_region = Vector2i(seen.x >> mm.REGION_SHIFT, seen.y >> mm.REGION_SHIFT)
	mm.region(seen_region).image.set_pixel(seen_px.x, seen_px.y, Color.RED)


func _run_whole() -> void:
	# Made whole, as the loading screen does: the maps take the chunk at once.
	main.chunks._whole = true
	for key: Vector2i in [seen, unseen]:
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if gen.stage_of(key + Vector2i(dx, dz)) < WorldGen.TERRAIN:
					gen.run(key + Vector2i(dx, dz), WorldGen.TERRAIN)
	var bare_painted: bool = mm.has_chunk(unseen)
	for key: Vector2i in [seen, unseen]:
		gen.run(key, WorldGen.PLANTED)
	main.chunks._whole = false
	_check(mm.regions[seen_region].image.get_pixel(seen_px.x, seen_px.y).is_equal_approx(Color.RED),
		"a chunk already on the map keeps its picture when it is planted again")
	_check(not bare_painted and mm.has_chunk(unseen), "a chunk not on the map yet is painted once planted, not bare")


func _run_death() -> void:
	# Death: the bag goes into a sack, the character lies dead until brought back, and a
	# world left dead is entered dead.
	main.save.begin()
	ch = main.character
	main.host.player.vitals.health = 0.0
	main.host.player.vitals.hurt_by = "hunger"
	await process_frame
	await process_frame


func _run_falls() -> void:
	# The falls are built first (Player._falls_wanted), a frame a row.
	var waited := 0
	while not (main.player.anim in main.player.DEATHS or main.player.anim == "sleep") and waited < 120:
		await process_frame
		waited += 1
	_check(ch.is_dead() and ch.inventory.is_empty() and main.player.dead
		and (main.player.anim in main.player.DEATHS or main.player.anim == "sleep"),
		"a death empties the bag and lays the body down (one of the falls, or as asleep in water)")
	var sack: Variant = ch.death.get("sack")
	_check(sack == null or main.props._own_sack.is_finite(), "the dead do not see their own sack")
	_check(main.death_fx.look != "" and main.view.grade_mat.get_shader_parameter("death_look") > 0,
		"a death's look is shown over the world")
	# The death itself first: no panel yet, and a tap of the fight brings none.
	var screen = main.death_screen
	if not main.player.anim == "sleep":
		screen.hurry()
		_check(screen.visible and screen._taps.visible and screen.panel.modulate.a == 0.0 and screen._stats_panel.modulate.a == 0.0,
			"the death screen waits for the body to fall")
	screen.finish()
	await process_frame
	_check(screen.visible and not main.hud.visible and not screen._taps.visible and screen.panel.modulate.a == 1.0
		and screen._parts.all(func(part: Array) -> bool: return part[0].modulate.a == 1.0), "the death screen is shown")
	_check(ch.death.lost.any(func(st: Array) -> bool: return st[0] == "resources:branch" and st[1] == 7),
		"the death screen knows what was lost")
	fell = main.player.position
	main.queue_free()
	await process_frame
	await process_frame
	await _missing_bundle(store)

	main = await _start()
	ch = main.character
	await process_frame
	_check(ch.is_dead() and ch.death.get("cause") == "hunger" and main.death_screen.visible, "a world left dead is entered dead")
	# Nobody falls: the panels come by themselves, soon.
	var came := Time.get_ticks_msec()
	while main.death_screen._taps.visible and Time.get_ticks_msec() - came < 15000:
		await process_frame
	_check(not main.death_screen._taps.visible and main.death_screen.panel.modulate.a == 1.0
		and main.death_screen.panel.position == main.death_screen._home, "the death screen comes by itself and stands in its place")
	_check(main.player.position.distance_to(fell) < 0.01 and main.player.dead, "the dead lie where they fell")
	# Alone, the world stands while the screen waits (user 2026-12-10): the tick and the clock.
	var clock_was: float = main.session.clock.time_of_day
	await process_frame
	await process_frame
	_check(main.death_screen.holds and main.host.runner.held and main.session.clock.time_of_day == clock_was,
		"alone, the world stands while the death screen waits")
	# Dry ground found for the sack meanwhile (Sacks): its words, its mark and what the dead do not see follow it.
	var lain = main.host.player
	var lay: Vector3 = lain.sacks[-1]
	var on_land := lay + Vector3(6.0, 0.0, 0.0)
	var words: String = main.death_screen._note.text
	lain.sack_lies(lain.sacks.size() - 1, on_land)
	for i in 3:
		await process_frame
	_check(ch.sacks[-1].distance_to(on_land) < 0.01 and main.props._own_sack.distance_to(on_land) < 0.01
		and main.death_screen._note.text != words, "a sack taken to dry ground is followed by its mark and the words of the death screen")
	lain.sack_lies(lain.sacks.size() - 1, lay)
	for i in 3:
		await process_frame
	_check(main.death_screen._note.text == words, "a sack lying where they fell is told of as before")
	await _on_screens(main, _death_panels.bind(main.death_screen))
	# No pause menu over the screen, neither sent to the background nor asked for.
	main.away.set_away(true)
	main.away.set_away(false)
	main.hud.toggle_menu()
	_check(not main.get_tree().paused and not main.hud.pause_open() and main.death_screen.visible,
		"no pause menu over the death screen, the app sent to the background and back")
	main.settings.revive_at_death = true
	main.death_screen.fill()
	_check(main.death_screen.respawn.get_child_count() == ch.respawn_points().size() + 1,
		"the playtest switch adds coming back where they fell")
	main.settings.revive_at_death = false
	# What was lost and what stays, as the rule was when they fell; the panel is as wide whatever was lost.
	var fell_by: Dictionary = ch.death
	var wide: float = main.death_screen.panel.size.x
	for loss: String in Rules.DEATH_LOSSES:
		ch.death = fell_by.duplicate(true)
		ch.death.loss = loss
		if loss == "nothing":
			ch.death.lost = []
		main.death_screen.fill()
		_check(main.death_screen._loss.visible == (loss != "nothing") and main.death_screen._stays.text == DeathScreen.STAYS[loss]
			and main.death_screen.panel.size.x == wide, "the death screen of a death that takes: " + loss)
	ch.death = fell_by
	main.death_screen.fill()
	main.death_screen.revive(ch.respawn_points()[0][1])
	await process_frame


## The death screen's two panels, whole on the screen and clear of each other.
func _death_panels(at: String, screen) -> void:
	for code: String in ["en", "ru"]:
		Lang.use(code)
		screen.fill()
		await _frames(3)
		_check(_whole(screen.panel) and _whole(screen._stats_panel) and not _on_screen(screen.panel).intersects(_on_screen(screen._stats_panel)),
			"the death screen's panels are whole and apart in %s, %s: %s and %s" % [code, at, _on_screen(screen.panel), _on_screen(screen._stats_panel)])


func _run_lay_down() -> void:
	# Main lays the body down or stands it up in its frame, the next one after the word.
	await process_frame
	_check(not ch.is_dead() and not main.death_screen.visible and main.hud.visible and not main.player.dead,
		"the character comes back at the campfire")
	_check(not main.death_screen.holds and not main.host.runner.held, "brought back, the world goes on")
	var back := Time.get_ticks_msec()
	while main.hud.modulate.a < 1.0 and Time.get_ticks_msec() - back < 5000:
		await process_frame
	_check(main.hud.modulate.a == 1.0, "brought back, the interface is whole again")
	_check(ch.vitals.health > 0.0 and main.player.position.distance_to(ch.home) < 0.01, "brought back with health, at home")
	_check(not main.props._own_sack.is_finite(), "brought back, they see their sack")


func _run_teleport() -> void:
	# The playtest page's teleport: held over the column until its chunk is made, then
	# put down on the ground near it.
	var to := Vector2i((ch.home / main.CELL).floor().x, (ch.home / main.CELL).floor().z) + Vector2i(150, -90)
	ch.go_to_column(to)
	frames = 0
	while ch.arriving != null and frames < 1200:
		await process_frame
		frames += 1
	for i in 30:
		await process_frame
	var at: Vector3 = main.player.position / main.CELL
	_check(ch.arriving == null and Vector2(at.x, at.z).distance_to(Vector2(to) + Vector2(0.5, 0.5)) < 25.0,
		"the teleport puts the player near the column (%d frames, at %s)" % [frames, at])
	_check(absf(at.y - main.world.surface_y(floori(at.x), floori(at.z))) < 1.5 or main.player.body.swimming,
		"the teleport puts the player on the ground (y %.1f, ground %d)" % [at.y, main.world.surface_y(floori(at.x), floori(at.z))])


func _run_places() -> void:
	# The typed-coordinates row comes first (it has no «place»); the first place is the respawn point.
	place = main.hud.settings_menu().section_rows("marks").filter(
		func(r: Variant) -> bool: return r is Dictionary and r.has("place"))[0]
	main.player.position += Vector3(40.0, 0.0, 40.0)
	main.host.place(main.player.position)
	main.character.go_to_column(place.cell)
	_check(place.get("place") == ch.respawn_points()[0][0]
		and Vector2(main.player.position.x, main.player.position.z).distance_to(Vector2(ch.home.x, ch.home.z)) < 1.0,
		"the playtest page takes the player back to the respawn point")


func _run_trip() -> void:
	# Once the world there is built (Trip).
	main.settings.go_to_death()
	var trip_from := Time.get_ticks_msec()
	while main.trip.going() and Time.get_ticks_msec() - trip_from < 30000:
		await process_frame
	_check(main.player.position.distance_to(fell) < 0.01 and not ch.is_dead(), "the playtest button goes back where they fell")


func _run_respawn() -> void:
	# Back by the respawn point, where the things are set down next.
	ch.go_to_column(place.cell)
	frames = 0
	while ch.arriving != null and frames < 1200:
		await process_frame
		frames += 1
	main.settings.set_no_overload(true)
	_check(not ch.inventory.heavy, "the playtest switch turns overload off")
	main.settings.set_no_overload(false)


func _run_smooth_death() -> void:
	# «Плавная смерть» of the playtest page: health 1 and the rest at its least, every window closed.
	var vitals = main.host.player.vitals
	var own_vitals: Dictionary = vitals.to_dict()
	main.hud.toggle_bag()
	main.settings.slow_death()
	_check(vitals.health == 1.0 and vitals.satiety == 0.0 and vitals.water == 0.0 and vitals.warmth == 0.0
		and not main.hud.bag.visible, "the playtest's gentle death leaves health 1, the rest at its least, the windows closed")
	vitals.from_dict(own_vitals)
	var test_save := WorldStore.new(WorldStore.world_dir(TestGround.SEED, {}))
	test_save.write_json(WorldStore.WORLD, {"format": WorldStore.FORMAT, "seed": TestGround.SEED})
	main.settings.reset_test_world()
	_check(not test_save.exists() and main.world_seed != TestGround.SEED, "the test world's save is reset from another world")
	var demo_save := WorldStore.new(WorldStore.world_dir(WorldStore.DEMO_SEED, {}))
	demo_save.write_json(WorldStore.WORLD, {"format": WorldStore.FORMAT, "seed": WorldStore.DEMO_SEED})
	main.settings.reset_test_world({}, WorldStore.DEMO_SEED)
	_check(not demo_save.exists() and main.world_seed != WorldStore.DEMO_SEED, "the demo world's save is reset from another world")


func _run_clear_data() -> void:
	# «Очистить все данные» removes everything under its root but the engine's logs.
	var wipe := "user://test_saves/wipe"
	DirAccess.make_dir_recursive_absolute(wipe + "/saves/a/chunks")
	DirAccess.make_dir_recursive_absolute(wipe + "/logs")
	for path in [wipe + "/settings.cfg", wipe + "/saves/current.json", wipe + "/saves/a/chunks/0_0.bin", wipe + "/logs/godot.log"]:
		FileAccess.open(path, FileAccess.WRITE).close()
	main.settings.wipe_data(wipe)
	_check(DirAccess.get_files_at(wipe).is_empty() and Array(DirAccess.get_directories_at(wipe)) == ["logs"],
		"wiping all data leaves nothing but the logs")
	WorldStore.erase_dir(wipe)
	await _pointer_hint(main)
	await _run_throw()
	await _auto_tool(main)
	await _tap_walk(main)
	await _tap_over_head(main)
	await _marker_walk(main)
	await _work_lock(main)
	await _work_by_itself(main)
	await _bag_under_windows(main)
	await _walk_windows(main)
	await _sign_window(main)
	_nearest_label(main)
	_sack_label(main)
	await _sack_way(main)
	await _home_page(main)
	await _errands(main)
	_sleep_under_buttons(main)
	await _chest_by_touch(main)
	await _book_by_menu(main)
	await _album_by_hand(main)
	await _finds_by_hand(main)
	await _told_in_book(main)
	await _tip_by_hold(main)
	await _slot_lists(main)
	await _outfits(main)
	await _person_told(main)
	await _tip_by_key(main)
	await _book_marks(main)
	await _book_beside_bag(main)
	await _book_steps(main)
	await _book_missing(main)
	await _dots_lead(main)
	await _book_one_size(main)
	await _scroll_memory(main)
	await _bag_cells(main)
	await _worn_blinks(main)
	await _craft_helpers(main)
	await _first_day(main)
	await _book_hint(main)
	await _book_hint_room(main)
	await _autopilot(main)
	main.queue_free()
	await process_frame
	WorldStore.new(ROOT).erase()


## What the player of the part `windows` has had so far, for the knowledge book to have pages to look at.
const HAD := ["resources:branch", "resources:fiber", "resources:dirt", "resources:clay", "materials:cord", "materials:tin_ore",
	"plants:bandage", "tools:workbench", "tools:chest", "tools:stone_axe", "tools:copper_axe", "tools:bronze_axe", "tools:iron_axe",
	"tools:stone_pickaxe", "tools:iron_pickaxe", "tools:steel_pickaxe", "tools:wooden_shovel", "tools:wooden_bow",
	"tools:bronze_spear", "tools:watering_can_full", "tools:linen_shirt", "tools:fur_coat", "animals:wool_sweater",
	"tools:leather_hat", "tools:canvas_backpack", "tools:leather_bag", "core:card"]


## A new world for the part `windows`. Its player is no newcomer (their first day is over, they have walked and had things)
## and stands by the campfire, where the ground is open.
func _start_settled() -> Node:
	WorldStore.new(ROOT).erase()
	var main := await _start()
	main.session.clock.day = 5
	main.session.clock.time_of_day = 0.6
	for who in [main.host.player, main.character]:
		who.life.walked = 500.0
	for knows in [main.host.workshop.knowledge, main.workshop.knowledge]:
		knows.from_dict({"seen": HAD, "known": [], "events": ["station", "hurt", "death", "thirsty", "hungry"]})
	var fire: int = main.placed.things.find_custom(func(e: Dictionary) -> bool: return e.item == "core:campfire")
	_check(fire >= 0, "a new world begins with a campfire")
	main.player.position = (Vector3(main.placed.things[fire].cell) + Vector3(2.5, 0.0, 0.5)) * main.CELL
	main.host.place(main.player.position)
	# What grows there is no news to them either: noticed in the middle of a scene, it would change the book's lists.
	for i in 2:
		main.session.notice.step(main.session.notice.EVERY, main.session)
	await _frames(10)
	return main


## The part `windows`: the windows and cards at every size of screen, the build mode, the stations, the animals and the
## taps on far things.
func _run_windows() -> void:
	# The rolls and the settings as they are at the start of a run, after the other part too.
	_test_settings()
	var main := await _start_settled()
	# Every window at a PC's screen, a phone held upright and a phone lying down (audit UI-9).
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(360, 800), Vector2i(800, 360)]:
		root.size = size
		await _every_window(main)
	await _large_interface(main)
	await _home_land(main)
	await _mode_bar(main)
	await _notices_aside(main)
	await _left_corner(main)
	await _game_stats(main)
	await _whole_map(main)
	await _whole_music(main)
	await _editors_page(main)
	await _works_in_the_world(main)
	await _controls_card(main)
	await _photo_mode(main)
	await _sketch_desk(main)
	await _photo_buttons(main)
	await _held_props(main)
	await _held_blueprint(main)
	await _favourites_in_palettes(main)
	await _drawn_by_finger(main)
	await _hung_on_trunk(main)
	await _card_on_wall(main)
	await _body_by_button(main)
	await _station_recipes(main)
	await _press_on_field(main)
	await _field_over_keyboard(main)
	await _window_over_keyboard(main)
	await _feed_from_chest(main)
	await _own_dish(main)
	await _bag_panel(main)
	await _trade_stands_still(main)
	await _yard_by_tap(main)
	await _shear_by_button(main)
	await _milk_by_button(main)
	await _batch_by_button(main)
	await _kiln_by_hand(main)
	await _own_number(main)
	await _tap_answers(main)
	await _far_taps(main)
	await _far_works(main)
	await _thing_cards(main)
	_playtest_keys(main)
	_day_length(main)
	_death_rule(main)
	await _world_given(main)
	WorldStore.new(ROOT).erase()
