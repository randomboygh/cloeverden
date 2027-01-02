extends "res://src/client/ui/settings/settings_store.gd"
## Game settings, part 3 (see settings.gd): apply, which pushes every setting into the
## modules (and the playtest switches to a server), and the changes that apply and save.

## Loaded when a world is there: the main menu's scene reads the settings without the view, the trees and the things'
## meshes (src/client/start.gd).
const PIXEL_VIEW := "res://src/client/common/pixel_view.gd"
const TREE_VOLUMES := "res://src/client/world/tree_volumes.gd"
const Dot := preload("res://src/client/ui/kit/dot.gd")
const VOXEL_CONTOUR := "res://src/client/view/models/voxel_contour.gd"
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const MainOptions := preload("res://src/client/ui/settings/main_options.gd")
const Connection := preload("res://src/client/net/connection.gd")
const DeviceForms := preload("res://src/client/common/device_forms.gd")
const Units := preload("res://src/shared/content/units.gd")
const Measure := preload("res://src/client/common/measure.gd")


## Whether the playtest switches and the teleports of «Тестирование» work now: always in a
## world of this device, on a server while it lets this player cheat (its one setting,
## Config.cheats; Protocol.CHEATS_MAY, ServerLink.take_cheats).
func may_cheat() -> bool:
	return game.link.join_url == "" or (game.link.may_cheat and game.net != null)


## Whether «Тестирование» is there for this player now: in the developer mode, and on a
## server that lets them cheat (its tabs of the cheats alone, SettingsMenu.CHEAT_TABS).
func testing_here() -> bool:
	return testing_unlocked or (game.link.join_url != "" and may_cheat())


## Whether this player is asked for the report of a long freeze (HudMenus.offer_report): only one who takes part in the
## testing, by «Помощь в улучшении» or the developer mode (the user's pick 2027-01-02).
func asks_freezes() -> bool:
	return improve or testing_unlocked


## The playtest switch `field` (TEST_SAVED) as it works now: as the game comes where the
## player may not cheat, whatever the page keeps.
func in_effect(field: String) -> Variant:
	return get(field) if may_cheat() else _test_defaults[field]


## Sends the switches of this page (CHEAT_SWITCHES) the world's server has otherwise and
## `once` (the clock's: season, weather, moon, hour; a teleport «at»; a gentle death) to it
## (Protocol.CHEATS): the one way they take effect, in a world of this device (LocalHost
## takes them) as on a server that lets the player cheat. False when they may not go now
## (may_cheat) or there is no server yet.
func send_cheats(once := {}) -> bool:
	if game == null or game.net == null or not may_cheat():
		return false
	var there := _cheats_known()
	var all := cheats_of()
	var d := {}
	for k: String in all:
		if not there.has(k) or there[k] != all[k]:
			d[k] = all[k]
	d.merge(once, true)
	if d.is_empty():
		return true
	for k: String in d:
		if all.has(k):
			there[k] = d[k]
	_cheats_asked = game.net.request(Protocol.CHEATS, [d])
	_cheats_asked.then(func(taken: Variant) -> void:
		# Refused: what the server has of them is not known.
		if taken != true:
			for k: String in d:
				there.erase(k))
	return true


## The switches as the world's server has them, by CHEAT_SWITCHES' keys, the connection and
## world they are of (_cheats_to) and the answer to the last ones sent. Only what differs is
## sent: a volume step does not write the world's rules again (audit UI-108), nor does one
## player's page undo on a server what another switched for everyone.
var _cheats_there := {}
var _cheats_there_of: Array = []
var _cheats_asked: Connection.Reply = null


## _cheats_there for the server there is now: none known in a world of this device (they all
## go at first); on a server the player's own as the game comes (it puts them back so for one
## who comes in or is let cheat again) and the shared ones as it told them (take_shared).
func _cheats_known() -> Dictionary:
	if _cheats_there_of != _cheats_to():
		_cheats_there_of = _cheats_to()
		_cheats_there = {} if game.link.join_url == "" else cheats_of(_test_defaults)
		_cheats_asked = null
	return _cheats_there


## The connection and the world's host the switches go to now.
func _cheats_to() -> Array:
	return [game.net.get_instance_id() if game.net != null else 0, game.host.get_instance_id() if game.host != null else 0,
		game.link.join_url]


## Takes the switches everyone on the server shares (SHARED) as it has them now, from its rules
## (Protocol.RULES) and its clock (CLOCK): another player who may cheat and its host's window
## change them too. The page shows them so and sends none of them until one is switched here;
## while one sent from here is not answered yet, what comes is older than it.
func take_shared() -> void:
	if game == null or game.link.join_url == "" or game.net == null or game.rules == null or game.clock == null:
		return
	var there := _cheats_known()
	if _cheats_asked != null and not _cheats_asked.done:
		return
	var rules = game.rules
	var clock = game.clock
	for k: String in ["free_build", "tool_wear", "instant_craft", "free_items", "animal_attacks"]:
		set(k, rules.get(k))
	decay_days = _place_in(DECAY_DAYS, rules.building_decay_days)
	time_boost = TIME_BOOSTS[_place_in(TIME_BOOSTS, clock.world_value(&"time_speed") / game.link.day_speed, 1)]
	air_temp = _place_in(AIR_TEMPS, clock.world_value(&"air_pin"))
	wind_strength = _place_in(WIND_STRENGTHS, clock.world_value(&"wind_pin"))
	wind_dir = _place_in(WIND_DIRS, clock.world_value(&"wind_dir_pin"))
	var now := cheats_of()
	for row: Array in CHEAT_SWITCHES:
		if row[1] in SHARED:
			there[row[0]] = now[row[0]]


## Where `v` is in `list` (numbers), `none` when it is none of them.
static func _place_in(list: Array, v: float, none := 0) -> int:
	for i in list.size():
		if is_equal_approx(list[i], v):
			return i
	return none


## The server said whether this player may cheat there (ServerLink.take_cheats; `could`: they
## might before): the page's own switches go to it now, or out of effect, and «Тестирование»
## is shown or hidden.
func cheats_told(could: bool) -> void:
	if not could:
		_cheats_there_of = []
	take_shared()
	apply()
	if game.hud != null:
		game.hud.show_testing()


## The player's «Пересевать при сборе» and the connection it was told to ([on, net id]).
var _resow_told: Array = []


## Tells the world's server the setting «Пересевать при сборе» (Protocol.RESOW, ActionsFarm.resow)
## when it or the connection changed since it was last told.
func _tell_resow() -> void:
	if game == null or game.net == null:
		return
	var now := [bool(values.resow), game.net.get_instance_id()]
	if now == _resow_told:
		return
	_resow_told = now
	game.net.request(Protocol.RESOW, [now[0]])


## The switches as they go on the wire (CHEAT_SWITCHES), each field's value from `fields`
## when it has it, else this page's.
func cheats_of(fields := {}) -> Dictionary:
	var d := {}
	for row: Array in CHEAT_SWITCHES:
		var v: Variant = fields.get(row[1], get(row[1]))
		if row.size() < 3:
			d[row[0]] = v
		elif row[2] is Array:
			d[row[0]] = row[2][v]
		else:
			d[row[0]] = not v
	return d


## What the windows' marks and tabs go by, of the main menu's own scene too (start.gd), before the settings are applied:
## the dots as «Новинки» (`news_marks`) has them, all, the red ones alone or none; every option in its place or the
## detailed ones folded («Показать все настройки», MainOptions).
func use_marks() -> void:
	MainOptions.all = bool(values.all_settings)
	# 0 is as the device has it; the tools and the scene tests play in metres and twenty-four hours on any.
	var device := DeviceForms.of_region("") if language_override != "" else DeviceForms.get_all()
	Units.imperial = int(values.units) == 2 or int(values.units) == 0 and device.imperial
	Measure.half_day = int(values.clock_format) == 2 or int(values.clock_format) == 0 and device.half_day
	Measure.dates = int(values.date_format) - 1 if int(values.date_format) > 0 else int(device.dates)
	NewsMarks.enabled = int(values.news_marks) == 0
	Dot.show_all(int(values.news_marks) < 2)


## Whether the nearest fire casts a real shadow (Effects.shadows), asked before there are any effects too.
func fires_cast() -> bool:
	return values.shadow_quality >= SHADOWS_MEDIUM


## Pushes every setting into the modules. Safe to call before the world is built: what
## is not there yet is set when it appears (the clock reads the speed every frame).
func apply() -> void:
	# A world of this device: the game's settings of its server (the pace of its clock,
	# the real time and weather, what a death takes), as a server's are of its Config.
	if game.host != null:
		game.host.set_world(time_speed(), season_days(), values.real_time, values.real_season, values.real_weather,
			death_loss())
		# Its player's moves checked as a socket's only in the developer mode (LocalHost.check_own_moves).
		# Not in a benchmark: a player's game is timed, not the developer's.
		game.host.check_own_moves(testing_unlocked and saved_over.is_empty())
	# The playtest switches changed go to the server, in this world as on a server (its rules
	# come back by Protocol.RULES).
	send_cheats()
	_tell_resow()
	var sky = game.sky
	var shadows: int = values.shadow_quality
	if sky != null and sky.sun != null:
		sky.set_shadows(shadows >= SHADOWS_LOW, shadows < SHADOWS_HIGH)
	if sky != null:
		sky.rays_on = values.sun_rays
		sky.fog_on = values.fog
	if game.chunks != null:
		game.chunks.set_outlines(values.outlines)
		game.chunks.set_haze(values.edge_mist and not first_person and perspective == 0)
		# The light trees: the trees shown drawn again, a chunk a frame.
		if load(TREE_VOLUMES).set_light(values.light_trees):
			game.chunks.refresh_trees()
		game.chunks.set_shadows_all(shadows >= SHADOWS_HIGH, shadows >= SHADOWS_VERY_HIGH)
		# The contour round the things: those drawn take their meshes anew (before the world is there, they are made so).
		if load(VOXEL_CONTOUR).set_on(values.contour) and game.ready_to_play:
			game.props.recontour()
			game.boats.recontour()
	if game.view != null and game.view.grade_mat != null:
		game.view.set_look(values.crt, values.palette, values.retro_pixel)
		Crt.set_chroma(game.view.grade_mat, values.chroma)
		Crt.set_glow(game.view.grade_mat, values.soft_glow)
		game.view.set_tilt(values.tilt_shift)
	if game.fight_fx != null:
		game.fight_fx.set_strength(values.fight_fx)
		game.fight_fx.jolts = values.shake
	if game.effects != null:
		game.effects.enabled = values.effects
		var fx = game.effects
		fx.set_deep(values.deep_fall)
		if fx.air != null:
			fx.air.heat_on = values.heat_fx
			fx.air.drops_on = values.drops_fx
			fx.air.breath_on = values.body_fx
			fx.air.path_on = values.water_fx >= 1
		if fx.water != null:
			fx.water.level = values.water_fx
		if fx.nature != null:
			fx.nature.on = values.nature_fx
			fx.near.on = values.nature_fx
			fx.nature.dust_on = values.body_fx
		game.effects.shadows = fires_cast()
		game.effects.real_all = shadows >= SHADOWS_HIGH
		game.effects.all_real = shadows >= SHADOWS_VERY_HIGH
	# A real shadow falls on the things set down and the animals too, wherever there is one (from «среднее»: the row
	# «Тень на вещах» went into «Качество теней», user 2026-12-11).
	var things := shadows >= SHADOWS_MEDIUM
	var view = game.view
	var pixel_view: GDScript = load(PIXEL_VIEW) if view != null else null
	if pixel_view != null and pixel_view.shadow_on_things != things:
		pixel_view.shadow_on_things = things
		# The lights casting a real shadow now light what the setting asks.
		var lights: Array = []
		if game.effects != null:
			for f in game.effects.fires:
				lights.append(f.light)
		if game.player != null and "torch" in game.player:
			lights.append(game.player.torch)
		for light in lights:
			if light is OmniLight3D and light.shadow_enabled:
				pixel_view.real_shadow(light, true)
	if game.fire_shadows != null:
		game.fire_shadows.enabled = shadows >= SHADOWS_LOW
	if game.player != null:
		# Only where the server takes them too (in_effect): else it would send the body back.
		game.player.set_moves(in_effect("player_speed"), in_effect("air_jumps"), in_effect("noclip"))
	# The client's copy of the character as the server's (send_cheats): the copy shows the
	# weight and the vitals before the server's state comes.
	var who = game.character
	if who != null:
		who.inventory.heavy = not in_effect("no_overload")
		who.inventory.endless = in_effect("endless_resources")
		who.vitals.hunger = not in_effect("no_hunger")
		who.vitals.cold = not in_effect("no_cold")
		who.vitals.falls = not in_effect("no_fall_damage")
		who.vitals.harm = not in_effect("invulnerable")
		who.vitals.thirst = not in_effect("no_thirst")
		who.vitals.illnesses = not in_effect("no_illness")
		who.vitals.fatigue = not in_effect("no_fatigue")
		who.skills.rate = in_effect("skill_rate")
		who.haste = in_effect("player_speed")
	Volumes.set_volume("Music", values.music_volume)
	Volumes.set_volume("Sounds", values.sound_volume)
	Volumes.set_volume("Nature", values.nature_volume)
	Volumes.set_volume("UI", values.ui_volume)
	_apply_pace()
	set_window_mode(values.window_mode)
	if sky != null:
		sky.set_shadow_map(sun_map())
	game.controls.show_help = values.show_help
	game.controls.action_hints = values.action_hints
	RenderingServer.global_shader_parameter_set("layer_fade", Vector4(layer_fade()))
	RenderingServer.global_shader_parameter_set("layer_density", layer_density())
	RenderingServer.global_shader_parameter_set("layer_line", float(layer_line()))
	RenderingServer.global_shader_parameter_set("layer_back", float(layer_back()))
	if pixel_view != null and view.target_height != pixel_view.TARGET_HEIGHT / view_pixel():
		view.target_height = pixel_view.TARGET_HEIGHT / view_pixel()
		view.on_screen_resized()
	var hud = game.hud
	use_marks()
	if hud != null:
		hud.paint_news()
		if size_hud(hud, values) and view != null:
			view.layout_ui(view.safe_rect)
		hud.set_corner(values.minimap_size, values.level_buttons, values.camera_buttons)
		hud.set_cross(values.camera_cross == 0)
		hud.set_level_fold(values.level_folded)
		hud.show_photo_button(values.photo_button)
		hud.show_keys(values.show_help)
		hud.show_social(values.solo_social)
		hud.show_stats_button(values.stats_button)
		hud.show_second_hand(values.second_hand)
		if game.get("controls") != null:
			var dash = game.controls.dash
			dash.by = clampi(int(values.dash_by), 0, 1)
		hud.set_left_handed(values.left_handed)
		hud.set_floating_stick(values.floating_stick)
		hud.fader.set_mode(clampi(int(values.fade_hud), 0, 2))
		hud.set_low_windows(clampi(int(values.low_windows), 0, 2))
		hud.place_asks()
		hud.set_map_hidden(str(values.map_hidden))


## The computer's window as `window_mode` says: done by the next part,
## settings_fullscreen.gd, which `apply` cannot call by name from here.
func set_window_mode(_mode: int) -> void:
	pass


## The computer's vsync as `vsync` says (VSYNC_MODES): done by settings_fullscreen.gd, as set_window_mode.
func set_vsync(_mode: int) -> void:
	pass


## Keeps one setting and saves, without applying it (a value read when it is used, like
## the world's seed); `set_value` applies it too.
func keep(key: String, v: Variant) -> void:
	values[key] = v
	save()


## Changes one setting, applies it and saves.
func set_value(key: String, v: Variant) -> void:
	values[key] = v
	# A graphics setting by hand: the player chooses, not the game.
	if QUALITIES[0].has(key):
		values.auto_quality = false
	apply()
	save()


## The simple mode as the settings stand: 1 every automation on (the pickup takes everything), 0 every one
## off (the pickup takes nothing), -1 some on and some off.
func simple_mode() -> int:
	var on := 0
	for k: String in AUTOMATIONS:
		on += int(bool(values[k]))
	if on == AUTOMATIONS.size() and int(values.pickup) == SIMPLE_PICKUP_ON:
		return 1
	if on == 0 and int(values.pickup) == SIMPLE_PICKUP_OFF:
		return 0
	return -1


## Turns every automation on or off (simple_mode), applied and saved once.
func set_simple_mode(on: bool) -> void:
	for k: String in AUTOMATIONS:
		values[k] = on
	values.pickup = SIMPLE_PICKUP_ON if on else SIMPLE_PICKUP_OFF
	apply()
	save()


## Whether every one of WORKS is on.
func works_on() -> bool:
	return WORKS.all(func(k: String) -> bool: return bool(values[k]))


## Turns every one of WORKS on or off, applied and saved once.
func set_works(on: bool) -> void:
	for k: String in WORKS:
		values[k] = on
	apply()
	save()


## Keeps the kinds the maps leave out (MapLayers.KINDS, the whole map's «Показывать на карте»).
func set_map_hidden(kinds: Array) -> void:
	set_value("map_hidden", ",".join(kinds))


## Switches kind `kind` of MapLayers.KINDS on or off on the maps (the settings' rows of «Показывать на карте»).
func show_on_map(kind: String, on: bool) -> void:
	var off := Array(str(values.map_hidden).split(",", false))
	off.erase(kind)
	if not on:
		off.append(kind)
	set_map_hidden(off)


## Whether the pickup leaves things of `id` lying («Не подбирать»).
func skips(id: String) -> bool:
	return (values.pickup_skip as Array).has(id)


## The ids marked «Не подбирать», in the order they were marked.
func skip_list() -> Array:
	return values.pickup_skip


## Whether things of `id` are among the player's favourites («Избранное»).
func favourite(id: String) -> bool:
	return (values.favourites as Array).has(id)


## The ids of the favourites, in the order they were marked.
func favourite_list() -> Array:
	return values.favourites


## Marks things of `id` a favourite (`on`) or takes the mark off, and saves; the list stays within what a sort
## takes (RuleChoices.FAVOURITES_MAX).
func set_favourite(id: String, on: bool) -> void:
	var ids: Array = (values.favourites as Array).duplicate()
	ids.erase(id)
	if on:
		ids.append(id)
	set_value("favourites", ids.slice(maxi(0, ids.size() - RuleChoices.FAVOURITES_MAX)))


## The bit of the bag's lock that keeps the favourites in the bag (BagSwitches.LOCK_ROW is the other).
const BAG_LOCK_LIKED := 2


## The switches of the bag's panel (BagSwitches): `what` "lock", "manual", "sort", "auto" or "put", its state as a number.
func bag_switch(what: String) -> int:
	return int(values["bag_" + what])


## The ids that stay in the bag when it is emptied into chests: the favourites while the bag's lock keeps them.
func bag_liked() -> Array:
	return favourite_list() if bag_switch("lock") & BAG_LOCK_LIKED else []


## Turns switch `what` of the bag's panel to state `k` and saves: nothing of the game asks for it but the window, so
## nothing is applied.
func set_bag_switch(what: String, k: int) -> void:
	values["bag_" + what] = k > 0 if DEFAULTS["bag_" + what] is bool else k
	save()


## Whether the storages of type `type` (StoreTypes) are folded under their heading in the bag.
func folds(type: String) -> bool:
	return (values.bag_types_folded as Array).has(type)


## Folds the storages of type `type` in the bag (`on`) or opens them, and saves.
func set_folded(type: String, on: bool) -> void:
	var types: Array = (values.bag_types_folded as Array).duplicate()
	types.erase(type)
	if on:
		types.append(type)
	values.bag_types_folded = types
	save()


## Marks things of `id` «Не подбирать» (`on`) or takes the mark off, and saves; the list stays within what
## the server takes (RuleChoices.PICKUP_SKIP_MAX).
func set_skip(id: String, on: bool) -> void:
	var ids: Array = (values.pickup_skip as Array).duplicate()
	ids.erase(id)
	if on:
		ids.append(id)
	set_value("pickup_skip", ids.slice(maxi(0, ids.size() - RuleChoices.PICKUP_SKIP_MAX)))


## «Кнопки камеры»: 0 hidden, 1 the cross folded into one button, 2 open (Hud.set_cross).
func set_camera_cross(i: int) -> void:
	values.camera_cross = maxi(0, i - 1)
	set_value("camera_buttons", i > 0)


## «Уровень и срез»: 0 hidden, 1 the column folded into one button, 2 open (Hud.set_level_fold).
func set_level_column(i: int) -> void:
	values.level_folded = i == 1
	set_value("level_buttons", i > 0)


## Key «Тени» (G): the shadows off, or back on at the step of «Качество теней» they were at.
func toggle_shadows() -> void:
	var now: int = values.shadow_quality
	if now > SHADOWS_OFF:
		shadows_back = now
	set_value("shadow_quality", SHADOWS_OFF if now > SHADOWS_OFF else shadows_back)


## Sets the graphics settings of quality preset `i` (see QUALITIES), applies and saves;
## `i` past the presets is «Авто» (AutoQuality.turn_on).
func set_quality(i: int) -> void:
	if i >= QUALITIES.size():
		game.auto_quality.turn_on()
		return
	values.auto_quality = false
	values.merge(QUALITIES[i], true)
	apply()
	save()


## Turns all the survival switches on (as the game comes) or off at once (SURVIVAL).
func set_survival(on: bool) -> void:
	for k: String in SURVIVAL:
		set(k, SURVIVAL[k] if on else not SURVIVAL[k])
	apply()


## Puts every setting back as it comes, all but the world the setup screen makes.
func reset() -> void:
	for k in DEFAULTS:
		if not k.begins_with("world_") and not k in ["language", "all_settings"]:
			values[k] = DEFAULTS[k]
	apply()
	save()


## «Предел FPS»: a fixed rate, none, or «ровно» (the cap FramePace holds, kept by an apply); and the computer's vsync.
func _apply_pace() -> void:
	var limit: int = FPS_LIMITS[values.fps_limit]
	var pace = game.auto_quality.pace if game != null and "auto_quality" in game and game.auto_quality != null else null
	if pace != null:
		pace.set_on(limit == STEADY_FPS)
	if limit == STEADY_FPS:
		Engine.max_fps = pace.cap if pace != null else 0
	else:
		Engine.max_fps = limit
	set_vsync(values.vsync)
