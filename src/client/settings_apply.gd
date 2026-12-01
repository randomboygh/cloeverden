extends "res://src/client/settings_store.gd"
## Game settings, part 3 (see settings.gd): apply, which pushes every setting into the
## modules (and the playtest switches to a server), and the changes that apply and save.


## Whether the playtest switches and the teleports of «Тестирование» work now: always
## in a world of this device, on a server only with «Читы на сервере» on (a server that
## does not take them turns the switch off again, send_cheats).
func may_cheat() -> bool:
	return game.link.join_url == "" or (cheats and game.link.socket != null and game.net != null)


## Over a socket with «Читы на тестовом сервере» on: sends this page's switches and
## `once` (the clock's: season, weather, moon, hour) to the server (Protocol.CHEATS);
## false when not (alone, or the switch off), so the caller does it here.
func send_cheats(once := {}) -> bool:
	if not cheats or game.link.socket == null or game.net == null:
		return false
	var d := {"speed": player_speed, "air": air_jumps, "skill": skill_rate, "heavy": not no_overload,
		"hunger": not no_hunger, "thirst": not no_thirst, "fatigue": not no_fatigue, "cold": not no_cold,
		"falls": not no_fall_damage, "harm": not invulnerable,
		"free_build": free_build, "tool_wear": tool_wear, "instant_craft": instant_craft,
		"free_items": free_items, "animal_attacks": animal_attacks, "boost": time_boost,
		"decay_days": DECAY_DAYS[decay_days], "air_temp": AIR_TEMPS[air_temp], "wind": WIND_STRENGTHS[wind_strength],
		"wind_dir": WIND_DIRS[wind_dir]}
	d.merge(once, true)
	game.net.request(Protocol.CHEATS, [d]).then(func(taken: Variant) -> void:
		if taken != true and cheats:
			cheats = false
			_note("[the_server_takes_no_cheats]"))
	return true


## Pushes every setting into the modules. Safe to call before the world is built: what
## is not there yet is set when it appears (the clock reads the speed every frame).
func apply() -> void:
	send_cheats()
	# Joined to a server, its rules come from it (Protocol.RULES), the switches sent above.
	if game.rules != null and game.link.join_url == "":
		game.rules.free_build = free_build
		game.rules.tool_wear = tool_wear
		game.rules.instant_craft = instant_craft
		game.rules.free_items = free_items
		game.rules.animal_attacks = animal_attacks
		game.rules.building_decay_days = DECAY_DAYS[decay_days] if decay_days > 0 else Rules.new().building_decay_days
	if game.session != null:
		game.session.clock.time_speed = time_speed() * time_boost
		game.session.clock.real_time = values.real_time
		game.session.clock.real_season = values.real_season
		if game.link.join_url == "":
			game.session.clock.air_pin = AIR_TEMPS[air_temp]
			game.session.clock.wind_pin = WIND_STRENGTHS[wind_strength]
			game.session.clock.wind_dir_pin = WIND_DIRS[wind_dir]
	if game.host != null and game.host.real_weather != null:
		game.host.real_weather.enabled = values.real_weather
	var sky = game.sky
	if sky != null and sky.sun != null:
		sky.sun.shadow_enabled = values.shadows
	if sky != null:
		sky.rays_on = values.sun_rays
		sky.fog_on = values.fog
	if game.chunks != null:
		game.chunks.set_haze(values.edge_mist and not first_person)
	if game.view != null and game.view.grade_mat != null:
		Crt.apply(game.view.grade_mat, values.crt, values.palette, values.retro_pixel, game.view.viewport.get_texture())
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
		game.effects.shadows = values.shadows and values.fire_shadows >= 2
		game.effects.player_only = values.fire_shadows == 3
	if PixelView.shadow_on_things != values.shadow_on_things:
		PixelView.shadow_on_things = values.shadow_on_things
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
		game.fire_shadows.enabled = values.shadows and values.fire_shadows in [1, 3]
	if game.player != null:
		game.player.body.speed_scale = player_speed
		game.player.body.air_jumps = air_jumps
	# The server's character and the client's copy both (the copy shows the weight).
	for who in [game.host.player if game.host != null else null, game.character]:
		if who != null:
			who.inventory.heavy = not no_overload
			who.vitals.hunger = not no_hunger
			who.vitals.cold = not no_cold
			who.vitals.falls = not no_fall_damage
			who.vitals.harm = not invulnerable
			who.vitals.thirst = not no_thirst
			who.vitals.fatigue = not no_fatigue
			who.skills.rate = skill_rate
			who.haste = player_speed
	Sound.set_volume("Music", values.music_volume)
	Sound.set_volume("Sounds", values.sound_volume)
	Sound.set_volume("Nature", values.nature_volume)
	Sound.set_volume("UI", values.ui_volume)
	Engine.max_fps = FPS_LIMITS[values.fps_limit]
	if sky != null:
		sky.set_shadow_map(SHADOW_MAPS[shadow_map])
	game.controls.show_help = values.show_help
	RenderingServer.global_shader_parameter_set("layer_fade", Vector4(layer_fade()))
	RenderingServer.global_shader_parameter_set("layer_density", layer_density())
	RenderingServer.global_shader_parameter_set("layer_line", float(layer_line()))
	var view = game.view
	if view != null and view.target_height != PixelView.TARGET_HEIGHT / pixel_size():
		view.target_height = PixelView.TARGET_HEIGHT / pixel_size()
		view.on_screen_resized()
	var hud = game.hud
	if hud != null:
		if size_hud(hud, values) and view != null:
			view.layout_ui(view.safe_rect)
		hud.set_corner(values.minimap_size, values.level_buttons, values.camera_buttons)
		hud.show_keys(values.show_help)
		hud.show_social(values.solo_social)
		hud.show_stats_button(values.stats_button)
		hud.show_second_hand(values.second_hand)


## Changes one setting, applies it and saves.
func set_value(key: String, v: Variant) -> void:
	values[key] = v
	# A graphics setting by hand: the player chooses, not the game.
	if QUALITIES[0].has(key):
		values.auto_quality = false
	apply()
	save()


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
