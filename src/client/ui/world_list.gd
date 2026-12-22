extends "res://src/client/ui/kit/window.gd"
## «Загрузить игру»: the saved worlds (see WorldStore.list_worlds), a row each with its seed, kind (or the
## biome its host chose to start in) and day (and when it was saved, in the tooltip), the starred ones first, then the
## one saved last first. Tapping a row picks that world (lit); beside the list its
## character (FigureStage: the looks and the clothes of its save, players/local.json) and
## the map of the land round where it stood (LandMap, drawn by the generator as on «Новая
## игра»), its place a dot. «Играть» (or Enter, or a second tap on the row picked) plays the
## world picked (`chosen`). The star at a row's start marks the world a favourite
## (Settings.favorite_worlds): it goes to the top, and its trash button is greyed until the
## star is taken off. The square trash button at a row's end turns red on the first tap and
## deletes the world from the device on the second. The world being played cannot be deleted
## (its button is greyed). In developer mode (Settings.testing_unlocked) the test world comes
## first, saved or not (the one with slopes 1, shores 0); otherwise it is not shown. The demo
## world (DemoLand: a walled town and a castle on an island) comes last for everyone, saved or
## not, its map the island round its start. A test or demo world's trash button resets it
## instead: two taps forget its save, so it is laid out anew (played, at once). "Назад" (or
## Escape) leaves. It covers the whole screen over a shade of the world behind, the panel in
## the middle: on an upright screen the figure and the map side by side over the list, on a
## wide one beside it. `game` is the Main node.

const Journal := preload("res://src/shared/log/journal.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const WorldSetup := preload("res://src/client/ui/world_setup.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const LandLayout := preload("res://src/shared/world/land_layout.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const Inventory := preload("res://src/shared/game/inventory.gd")
const Figure := preload("res://src/client/view/figure.gd")
const FigureStage := preload("res://src/client/ui/figure_stage.gd")
const FigurePreview := preload("res://src/client/ui/figure_preview.gd")
const LandMap := preload("res://src/client/ui/land_map.gd")
const StartPage := preload("res://src/client/ui/start_page.gd")
## The demo world's plan, compiled only when its row is picked (its seed, settings, start).
const DEMO_WORLD := "res://src/shared/world/demo_world.gd"

const ROW_H := 36
## The trash and star buttons are square.
const DELETE_WIDTH := ROW_H
const ROW_WIDTH := Kit.ROW - 2 * (DELETE_WIDTH + 4)
## Rows shown before the list scrolls.
const VISIBLE_ROWS := 5
## Screen pixels a pixel of the figure, and the map's frame as large as its.
const FIGURE_PIXELS := 4
## Cells of the world a pixel of the map: closer than «Новая игра»'s, the land round one place.
const MAP_STEP := 8
## The single player's record in a world's folder (SaveGame.PLAYER).
const PLAYER := "players/local.json"

signal chosen(seed_value: int, options: Dictionary)
signal cancelled

var game
var _body: BoxContainer
var _rows: VBoxContainer
var _scroll: ScrollContainer
var stage: FigureStage
var land: LandMap
var _play: Button
## The worlds listed (as list_worlds gives them), the row of each, and the one picked.
var worlds: Array = []
var _picks: Array[Button] = []
var picked := -1
## The trash buttons: two taps each.
var _bins := TwoTap.new()


func _init(g) -> void:
	game = g


func _ready() -> void:
	build("[load_game]", 8, Kit.WIDTH)
	_body = BoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	box.add_child(_body)
	var looks := Kit.row(8)
	looks.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(looks)
	stage = FigureStage.new()
	stage.preview.set_pixels(FIGURE_PIXELS)
	looks.add_child(stage)
	land = LandMap.new()
	land.step = MAP_STEP
	land.seek = false
	land.tip = "[the_land_round_your_character]"
	looks.add_child(land)
	_rows = Kit.column(4)
	# A finger dragged over the world buttons scrolls them too.
	_scroll = Kit.scroll(_rows, false)
	_scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_body.add_child(_scroll)
	var buttons := Kit.row(6)
	box.add_child(buttons)
	buttons.add_child(Kit.button("[back]", back, 96, ROW_H))
	_play = Kit.accent_button("[play]", play, 0, ROW_H)
	_play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(_play)
	_fill()
	show_fitted()


func back() -> void:
	cancelled.emit()


## Plays the world picked.
func play() -> void:
	if picked < 0 or picked >= worlds.size():
		return
	var w: Dictionary = worlds[picked]
	chosen.emit(int(w.seed), w.settings)


## Upright: the figure and the map over the list; wide: beside it. The map's frame as
## large as the figure's.
func layout(screen: Vector2) -> void:
	_body.vertical = UiStyle.portrait(screen)
	land.fit_to(stage.get_combined_minimum_size())


## One row per saved world: the test world first (developer mode), then the starred ones,
## then the rest, each part the one saved last first, then the demo world.
func _fill() -> void:
	var was: Dictionary = worlds[picked] if picked >= 0 and picked < worlds.size() else {}
	for c in _rows.get_children():
		c.queue_free()
		_rows.remove_child(c)
	_bins.disarm()
	_picks.clear()
	var stars: Array = game.settings.favorite_worlds()
	var saved := WorldStore.list_worlds().filter(func(w: Dictionary) -> bool:
		return w.seed != WorldStore.TEST_SEED and w.seed != WorldStore.DEMO_SEED)
	var starred := saved.filter(func(w: Dictionary) -> bool: return w.dir.get_file() in stars)
	var rest := saved.filter(func(w: Dictionary) -> bool: return not w.dir.get_file() in stars)
	worlds = (test_worlds() if game.settings.testing_unlocked else []) + starred + rest + demo_worlds()
	if worlds.is_empty():
		var none := Kit.caption("[no_saved_worlds_yet]")
		none.custom_minimum_size = Vector2(ROW_WIDTH + 2 * (DELETE_WIDTH + 4), ROW_H)
		none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Kit.text_room(none)
		_rows.add_child(none)
	for i in worlds.size():
		var w: Dictionary = worlds[i]
		var current := _is_current(w)
		var test: bool = w.seed == WorldStore.TEST_SEED
		var demo: bool = w.seed == WorldStore.DEMO_SEED
		var star: bool = not test and not demo and w.dir.get_file() in stars
		var row := Kit.row(4)
		_rows.add_child(row)
		var fav := Kit.icon_button("star" if star else "star_off",
			"[take_the_star_off]" if star else "[star_the_world]", _star.bind(w.dir, not star), DELETE_WIDTH)
		if test or demo:
			# The test world is first anyway, the demo world last.
			fav.disabled = true
			fav.icon = null
		row.add_child(fav)
		var when := ago(w.saved, Time.get_datetime_string_from_system())
		var pick := Kit.button(Lang.f("[seed_day]", [w.seed, start_or_kind(w.settings), w.day]) if when == ""
			else Lang.f("[seed_day_ago]", [w.seed, when, start_or_kind(w.settings), w.day]), _pick.bind(i), ROW_WIDTH, ROW_H)
		if test:
			pick.text = Lang.f("[test_world_day]", [w.day])
		elif demo:
			pick.text = Lang.f("[demo_world_day]", [w.day])
		if w.saved != "":
			pick.tooltip_text = Lang.f("[saved_played_min]", [w.saved.replace("T", " "), int(w.played / 60.0)])
		if current:
			pick.tooltip_text += "\n" + Lang.t("[this_world_is_being_played]")
		if not w.mods.is_empty():
			pick.tooltip_text += Lang.f("[mods]", [Mods.summary(Mods.expand(w.mods))])
		pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# Every row as wide as the widest, its delete button at the same place.
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(pick)
		_picks.append(pick)
		var del := Kit.icon_button("trash", "[delete_the_world_tap_twice]", Callable(), DELETE_WIDTH)
		if test or demo:
			del.tooltip_text = "[reset_the_test_world_tap]" if test else "[reset_the_demo_world_tap]"
			if w.dir == "":
				# Not made yet: nothing to reset.
				del.disabled = true
			else:
				_bins.guard(del, _reset.bind(w.settings, int(w.seed)))
		elif current:
			# The world being played stays.
			del.tooltip_text = "[this_world_is_being_played]"
			del.disabled = true
		elif star:
			# A favourite stays until its star is taken off.
			del.tooltip_text = "[take_the_star_off_to]"
			del.disabled = true
		else:
			_bins.guard(del, _delete.bind(w.dir))
		row.add_child(del)
	var shown := mini(maxi(worlds.size(), 1), VISIBLE_ROWS)
	# As wide as its rows and the bar's room (Kit.scroll), however many there are.
	_scroll.custom_minimum_size.y = shown * (ROW_H + 4) - 4
	# The same world picked again, else the one being played, else the first.
	var at := -1
	for i in worlds.size():
		if not was.is_empty() and worlds[i].dir == was.dir and worlds[i].seed == was.seed:
			at = i
	if at < 0:
		for i in worlds.size():
			if at < 0 and _is_current(worlds[i]):
				at = i
	picked = -1
	_pick(maxi(at, 0) if not worlds.is_empty() else -1)


## How long before `now` the world was saved last, in words ("[ago_today]", "[ago_hours]" ...);
## both are "YYYY-MM-DDTHH:MM:SS" in local time. "" when `saved` is not a time (a world not made yet).
static func ago(saved: String, now: String) -> String:
	if saved == "" or now == "":
		return ""
	return ago_unix(Time.get_unix_time_from_datetime_string(saved), Time.get_unix_time_from_datetime_string(now))


## How long before `at` time `then` was (both whole seconds), in words as `ago` says it.
static func ago_unix(then: int, at: int) -> String:
	if then <= 0 or at < then:
		return ""
	var minutes := int((at - then) / 60.0)
	if minutes < 1:
		return Lang.t("[ago_now]")
	if minutes < 60:
		return Lang.f("[ago_minutes]", [minutes])
	var days := int(floor(at / 86400.0) - floor(then / 86400.0))
	if days == 0:
		return Lang.f("[ago_hours]", [minutes / 60]) if minutes < 360 else Lang.t("[ago_today]")
	if days == 1:
		return Lang.t("[ago_yesterday]")
	if days < 7:
		return Lang.f("[ago_days]", [days])
	if days < 14:
		return Lang.t("[ago_last_week]")
	if days < 30:
		return Lang.f("[ago_weeks]", [days / 7])
	if days < 60:
		return Lang.t("[ago_last_month]")
	if days < 365:
		return Lang.f("[ago_months]", [days / 30])
	return Lang.t("[ago_long]")


## Whether world `w` is the one being played on this device.
func _is_current(w: Dictionary) -> bool:
	return w.seed == game.world_seed and w.settings == game.world_options and game.link.join_url == ""


## Picks world `i` (lit; -1: none): its character and its land shown. A second tap on the
## world picked plays it.
func _pick(i: int) -> void:
	if i == picked and i >= 0:
		play()
		return
	picked = i
	for j in _picks.size():
		if j == i:
			UiStyle.accent(_picks[j])
		else:
			UiStyle.plain(_picks[j])
	_play.disabled = i < 0
	if i < 0:
		stage.visible = false
		land.clear()
		return
	var w: Dictionary = worlds[i]
	var record := WorldStore.read_json_at(w.dir + "/" + PLAYER) if w.dir != "" else {}
	# Its looks and clothes as saved (the world's own items: one a mod switched off since
	# has gone, Inventory.from_dict).
	var character: Variant = record.get("character")
	var looks: Dictionary = {}
	if character is Dictionary and character.get("looks") is Dictionary:
		looks = Looks.clean(character.looks)
	var inv := Inventory.new()
	if record.get("inventory") is Dictionary:
		inv.from_dict(record.inventory)
	stage.visible = true
	stage.preview.dress(Figure.dressed(inv.gear, looks))
	stage.preview.paint(looks, inv.gear, inv.gear_dye)
	# The land round where it stood; a world never entered (the test world not made) round
	# its start, looked for; the demo world's land is its plan's seed's, round its start.
	var p: Variant = record.get("position")
	var bundles: Variant = w.mods if not w.mods.is_empty() else null
	var land_seed := int(w.seed)
	var land_settings: Dictionary = w.settings
	var start := Vector2i.ZERO
	if w.seed == WorldStore.DEMO_SEED:
		var plan: Dictionary = load(DEMO_WORLD).plan()
		land_seed = int(plan.get("seed", 1))
		land_settings = plan.get("settings", {})
		var at: Array = plan.get("spawn", [0, 0])
		start = Vector2i(int(at[0]), int(at[1]))
	if p is Array and p.size() == 3 and (p[0] is float or p[0] is int) and (p[2] is float or p[2] is int):
		var cell := Vector2i(floori(float(p[0]) / WorldData.CELL), floori(float(p[2]) / WorldData.CELL))
		land.seek = false
		land.show_land(land_seed, land_settings, bundles, cell, cell)
	elif w.seed == WorldStore.DEMO_SEED:
		land.seek = false
		land.show_land(land_seed, land_settings, bundles, start, start)
	else:
		land.seek = true
		land.show_land(land_seed, land_settings, bundles, Vector2i.ZERO)


## Stars world `dir` or takes its star off; the list made anew, the same world picked.
func _star(dir: String, on: bool) -> void:
	game.settings.set_favorite(dir, on)
	_fill()


## Deletes the world (on the trash's second tap).
func _delete(dir: String) -> void:
	WorldStore.new(dir).erase()
	Journal.info("save", "world deleted: %s" % dir, true)
	_fill()
	fit.call_deferred()


## Forgets the test or demo world's save (Settings.reset_test_world), on the second tap.
func _reset(options: Dictionary, seed_value: int) -> void:
	Journal.info("save", "%s world reset" % ("demo" if seed_value == WorldStore.DEMO_SEED else "test"))
	game.settings.reset_test_world(options, seed_value)
	_fill()
	fit.call_deferred()


## Up and down pick a world, Enter plays it.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not worlds.is_empty():
		var k: int = event.physical_keycode
		if k == KEY_UP or k == KEY_DOWN:
			get_viewport().set_input_as_handled()
			_pick(clampi(picked + (1 if k == KEY_DOWN else -1), 0, worlds.size() - 1))
			if picked >= 0:
				_scroll.ensure_control_visible(_picks[picked])
			return
		if (k == KEY_ENTER or k == KEY_KP_ENTER) and not event.echo:
			get_viewport().set_input_as_handled()
			play()
			return
	super(event)


## The test world (slopes 1): its save where it has one, else a
## row to make it ("dir" empty, day 1). Their settings are the full set
## (LandLayout.SETTING_KEYS), as the game keeps a world's (SaveGame.choose_world).
static func test_worlds() -> Array:
	var saved := WorldStore.list_worlds().filter(func(w: Dictionary) -> bool: return w.seed == WorldStore.TEST_SEED)
	var out := []
	for slopes in [1]:
		var options := {}
		for k: String in LandLayout.SETTING_KEYS:
			options[k] = LandLayout.DEFAULT_SETTINGS[k]
		options.slopes = slopes
		var found := {}
		for w: Dictionary in saved:
			if int(w.settings.get("slopes", 0)) == slopes and found.is_empty():
				found = w
		if found.is_empty():
			found = {"dir": "", "seed": WorldStore.TEST_SEED, "settings": options, "mods": [], "day": 1, "saved": "",
				"played": 0.0}
		out.append(found)
	return out


## The demo world (DemoLand): its save where it has one, else a row to make it ("dir"
## empty, day 1) with the full default settings (its land is its plan's whatever they are).
static func demo_worlds() -> Array:
	for w: Dictionary in WorldStore.list_worlds():
		if w.seed == WorldStore.DEMO_SEED:
			return [w]
	var options := {}
	for k: String in LandLayout.SETTING_KEYS:
		options[k] = LandLayout.DEFAULT_SETTINGS[k]
	return [{"dir": "", "seed": WorldStore.DEMO_SEED, "settings": options, "mods": [], "day": 1, "saved": "",
		"played": 0.0}]


## The name of the kind of world the settings match (see WorldSetup.KINDS), in the
## language in use, small.
static func _kind(settings: Dictionary) -> String:
	var now: Array = WorldSetup.OPTIONS.map(func(o: String) -> int: return settings.get(o, 1))
	for k: Array in WorldSetup.KINDS:
		if k[1] == now:
			return Lang.t(k[0]).to_lower()
	return Lang.t("[custom_world]")


## What tells the world of `settings` in a list, small: the biome chosen to start in, else its kind.
static func start_or_kind(settings: Dictionary) -> String:
	var start := StartPage.title_for(int(settings.get("start", 0)))
	return _kind(settings) if start == "" else Lang.t(start).to_lower()
