extends "res://src/client/settings_store.gd"
## Game settings, part 3 (see settings.gd): apply, which pushes every setting into the
## modules (and the playtest switches to a server), and the changes that apply and save.

const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const NewsMarks := preload("res://src/client/ui/news_marks.gd")


## Whether the playtest switches and the teleports of «Тестирование» work now: always
## in a world of this device, on a server only with «Читы на сервере» on (a server that
## does not take them turns the switch off again, send_cheats).
func may_cheat() -> bool:
	return game.link.join_url == "" or (cheats and game.link.socket != null and game.net != null)


## Sends this page's switches (CHEAT_SWITCHES) and `once` (the clock's: season, weather,
## moon, hour; a teleport «at»; a gentle death) to the world's server (Protocol.CHEATS): the
## one way they take effect, in a world of this device (LocalHost takes them) as on a server
## with «Читы на тестовом сервере» on. False when they may not go now (may_cheat) or there
## is no server yet.
func send_cheats(once := {}) -> bool:
	if game == null or game.net == null or not may_cheat():
		return false
	var d := cheats_of()
	_cheats_sent = [d.duplicate(), _cheats_to()]
	d.merge(once, true)
	game.net.request(Protocol.CHEATS, [d]).then(func(taken: Variant) -> void:
		if taken != true:
			_cheats_sent = []
		if taken != true and cheats:
			cheats = false
			_note("[the_server_takes_no_cheats]"))
	return true


## The switches last sent and to which connection and world ([cheats_of, _cheats_to]):
## apply sends them again only when they changed, not on every tap of a setting (a
## volume step re-wrote the world's rules; audit UI-108).
var _cheats_sent: Array = []


## The connection and the world's host the switches go to now.
func _cheats_to() -> Array:
	return [game.net.get_instance_id() if game.net != null else 0, game.host.get_instance_id() if game.host != null else 0,
		game.link.join_url]


## send_cheats when the switches or where they go changed since they were last sent.
func _send_changed_cheats() -> void:
	if game == null or game.net == null or not may_cheat():
		return
	if _cheats_sent.size() == 2 and _cheats_sent[0] == cheats_of() and _cheats_sent[1] == _cheats_to():
		return
	send_cheats()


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


## Pushes every setting into the modules. Safe to call before the world is built: what
## is not there yet is set when it appears (the clock reads the speed every frame).
func apply() -> void:
	use_style()
	# A world of this device: the game's settings of its server (the pace of its clock,
	# the real time and weather), as a server's are of its Config.
	if game.host != null:
		game.host.set_world(time_speed(), season_days(), values.real_time, values.real_season, values.real_weather)
		# Its player's moves checked as a socket's only in the developer mode (LocalHost.check_own_moves).
		game.host.check_own_moves(testing_unlocked)
	# The playtest switches go to the server, in this world as on a server (its rules come
	# back by Protocol.RULES), when they changed.
	_send_changed_cheats()
	_tell_resow()
	var sky = game.sky
	var shadows: int = values.shadow_quality
	if sky != null and sky.sun != null:
		sky.set_shadows(shadows >= SHADOWS_LOW, shadows < SHADOWS_HIGH)
	if sky != null:
		sky.rays_on = values.sun_rays
		sky.fog_on = values.fog
	if game.chunks != null:
		game.chunks.set_haze(values.edge_mist and not first_person and perspective == 0)
		# The light trees: the trees shown drawn again, a chunk a frame.
		if TreeVolumes.set_light(values.light_trees):
			game.chunks.refresh_trees()
		game.chunks.set_shadows_all(shadows >= SHADOWS_HIGH, shadows >= SHADOWS_VERY_HIGH)
	if game.view != null and game.view.grade_mat != null:
		Crt.apply(game.view.grade_mat, values.crt, values.palette, values.retro_pixel, game.view.image_texture())
		Crt.set_chroma(game.view.grade_mat, values.chroma)
		Crt.set_glow(game.view.grade_mat, values.soft_glow)
	if game.effects != null:
		game.effects.enabled = values.effects
		var fx = game.effects
		if fx.air != null:
			fx.air.heat_on = values.heat_fx
			fx.air.drops_on = values.drops_fx
			fx.air.breath_on = values.body_fx
			fx.air.path_on = values.water_fx >= 1
		if fx.water != null:
			fx.water.level = values.water_fx
		if fx.nature != null:
			fx.nature.on = values.nature_fx
			fx.nature.dust_on = values.body_fx
		game.effects.shadows = shadows >= SHADOWS_MEDIUM
		game.effects.real_all = shadows >= SHADOWS_HIGH
		game.effects.all_real = shadows >= SHADOWS_VERY_HIGH
	# A real shadow falls on the things set down and the animals too, wherever there is one (from «среднее»: the row
	# «Тень на вещах» went into «Качество теней», user 2026-12-11).
	var things := shadows >= SHADOWS_MEDIUM
	if PixelView.shadow_on_things != things:
		PixelView.shadow_on_things = things
		# The lights casting a real shadow now light what the setting asks.
		var lights: Array = []
		if game.effects != null:
			for f in game.effects.fires:
				lights.append(f.light)
		if game.player != null and "torch" in game.player:
			lights.append(game.player.torch)
		for light in lights:
			if light is OmniLight3D and light.shadow_enabled:
				PixelView.real_shadow(light, true)
	if game.fire_shadows != null:
		game.fire_shadows.enabled = shadows >= SHADOWS_LOW
	if game.player != null:
		# The walk through everything only where the server takes it too: else each wall would send the body back.
		game.player.set_moves(player_speed, air_jumps, noclip and may_cheat())
	# The client's copy of the character as the server's (send_cheats): the copy shows the
	# weight and the vitals before the server's state comes.
	var who = game.character
	if who != null:
		who.inventory.heavy = not no_overload
		who.inventory.endless = endless_resources
		who.vitals.hunger = not no_hunger
		who.vitals.cold = not no_cold
		who.vitals.falls = not no_fall_damage
		who.vitals.harm = not invulnerable
		who.vitals.thirst = not no_thirst
		who.vitals.illnesses = not no_illness
		who.vitals.fatigue = not no_fatigue
		who.skills.rate = skill_rate
		who.haste = player_speed
	Sound.set_volume("Music", values.music_volume)
	Sound.set_volume("Sounds", values.sound_volume)
	Sound.set_volume("Nature", values.nature_volume)
	Sound.set_volume("UI", values.ui_volume)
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
	var view = game.view
	if view != null and view.target_height != PixelView.TARGET_HEIGHT / view_pixel():
		view.target_height = PixelView.TARGET_HEIGHT / view_pixel()
		view.on_screen_resized()
	var hud = game.hud
	NewsMarks.enabled = int(values.news_marks) == 0
	Kit.dots_on = int(values.news_marks) < 2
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
		hud.set_left_handed(values.left_handed)
		hud.set_floating_stick(values.floating_stick)
		hud.fader.set_mode(clampi(int(values.fade_hud), 0, 2))
		hud.glass.set_on(bool(values.glass_hud))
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


## «Упрощённый режим» (the settings' «Автоматические действия»): every switch of a thing the game does by
## itself for the player, on or off at once: the right tool into the hand (AutoTool), resowing a bed reaped,
## eating and drinking from the bag (QuickNeeds), a tap beyond the reach walked to (TapWalk), the parts a
## thing lacks queued before it (craft), the door's ghost in a room drawn
## and what a blueprint lacks made (build mode).
const AUTOMATIONS := ["auto_tool", "resow", "auto_eat", "tap_walk", "craft_parts", "build_room_door",
	"build_make_lacking"]
## The pickup's modes the simple mode sets (ActionsGather.PICKUP_ALL and PICKUP_NONE).
const SIMPLE_PICKUP_ON := 0
const SIMPLE_PICKUP_OFF := 3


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
## takes (Inventory.FAVOURITES_MAX).
func set_favourite(id: String, on: bool) -> void:
	var ids: Array = (values.favourites as Array).duplicate()
	ids.erase(id)
	if on:
		ids.append(id)
	set_value("favourites", ids.slice(maxi(0, ids.size() - Inventory.FAVOURITES_MAX)))


## Marks things of `id` «Не подбирать» (`on`) or takes the mark off, and saves; the list stays within what
## the server takes (WorldActions.PICKUP_SKIP_MAX).
func set_skip(id: String, on: bool) -> void:
	var ids: Array = (values.pickup_skip as Array).duplicate()
	ids.erase(id)
	if on:
		ids.append(id)
	set_value("pickup_skip", ids.slice(maxi(0, ids.size() - WorldActions.PICKUP_SKIP_MAX)))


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
		if not k.begins_with("world_") and k != "language":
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
