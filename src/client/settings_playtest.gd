extends "res://src/client/settings_fullscreen.gd"
## Game settings, part 5 (see settings.gd): the developer mode and the playtest switches of
## «Тестирование» (the clock, the weather, the survival switches, cheats on a server).


# --- Playtest switches --------------------------------------------------------------

## The developer mode turned on or off: on, the playtest switches saved (save_test) take
## their places at once; off, they go back as they come (the saved ones are kept).
func set_testing(on: bool) -> void:
	testing_unlocked = on
	# The developer reads the journal: both consents come with the mode (the user's pick,
	# 2026-11-30) and stay after it.
	if on and not improve:
		set_consent("improve", true, "developer mode")
	_use_test(_test_defaults)
	if on:
		_use_test(_test_saved)
	if game != null:
		apply()


## «По умолчанию» of «Тестирование»: the playtest switches go back as they come and
## the saved ones are forgotten.
func reset_test() -> void:
	var gave: bool = free_items
	var tips: bool = ai_debug
	_use_test(_test_defaults)
	_test_saved = {}
	save()
	apply()
	if gave:
		set_free_items(false)
	if tips:
		set_ai_debug(false)


## Turns the AI's debug on or off: the server is asked to tell the minds of the animals
## near (Protocol.AI_DEBUG); on a server far away only a host is told them.
func set_ai_debug(on: bool) -> void:
	ai_debug = on
	if game.wildlife != null:
		game.wildlife.minds = {}
	if game.net == null:
		return
	game.net.request(Protocol.AI_DEBUG, [on]).then(_ai_debug_told.bind(on))


func _ai_debug_told(v: Variant, on: bool) -> void:
	if on and v != true:
		ai_debug = false
		if game.hud != null:
			game.hud.toast("[ai_debug_only_in_your]")


func set_season(s: int) -> void:
	if game.session == null or send_cheats({"season": posmod(s, 4)}):
		return
	var clock = game.session.clock
	clock.season = posmod(s, 4)
	clock.season_clock = 0.0
	Journal.info("game", "season: %s" % clock.SEASON_IDS[clock.season])
	if game.actions != null:
		game.actions.on_season(clock.season)


func set_raining(on: bool) -> void:
	set_weather(game.clock.RAIN if on else game.clock.CLEAR)


## Pins the weather to Clock.WEATHERS[`index`]; -1 lets it change by itself again.
func set_weather(index: int) -> void:
	if game.session == null or send_cheats({"weather": index}):
		return
	if index < 0:
		game.session.clock.weather_auto = true
	else:
		game.session.clock.set_weather(index)


## Pins the moonlight (0 new moon .. 1 full moon); -1 follows the phase of the moon. On
## the server's clock (Clock.moon_pin), so the players on it see the same moon.
func set_moon(light: float) -> void:
	if game.session == null or send_cheats({"moon": light}):
		return
	game.session.clock.moon_pin = light


## Moves the clock to `hour` (0-24) of the current day.
func set_hour(hour: float) -> void:
	if game.session == null or send_cheats({"hour": hour}):
		return
	game.session.clock.time_of_day = fposmod(hour / 24.0, 1.0)


## Playtest: building decay at pace DECAY_DAYS[i].
func set_decay_days(i: int) -> void:
	decay_days = clampi(i, 0, DECAY_DAYS.size() - 1)
	apply()


func set_time_boost(k: float) -> void:
	time_boost = k
	apply()


## Pins the air everywhere to AIR_TEMPS[`i`] (0: the world's own), on the server's
## clock when joined to one with cheats on.
func set_air_temp(i: int) -> void:
	air_temp = clampi(i, 0, AIR_TEMPS.size() - 1)
	apply()


## Pins the wind's strength to WIND_STRENGTHS[`i`] and where it blows to WIND_DIRS[`j`]
## (index 0: the weather's own), on the server's clock when joined to one with cheats on.
func set_wind_strength(i: int) -> void:
	wind_strength = clampi(i, 0, WIND_STRENGTHS.size() - 1)
	apply()


func set_wind_dir(i: int) -> void:
	wind_dir = clampi(i, 0, WIND_DIRS.size() - 1)
	apply()


func set_skill_rate(k: float) -> void:
	skill_rate = k
	apply()


func set_player_speed(k: float) -> void:
	player_speed = k
	apply()


func set_air_jumps(on: bool) -> void:
	air_jumps = on
	apply()


## Free building places blocks without spending them, but a block is taken in the hand
## from the bag, so turning it on puts one of each block the bag lacks into it.
func set_free_build(on: bool) -> void:
	free_build = on
	apply()
	if on and game.host != null:
		for m in Mat.PLACEABLE:
			if Items.placed_by[m] != "" and game.host.player.inventory.count(Items.placed_by[m]) == 0:
				game.host.player.give(Items.placed_by[m], 1)
	if game.hud != null:
		game.hud.refresh_counts()


func set_tool_wear(on: bool) -> void:
	tool_wear = on
	apply()


func set_instant_craft(on: bool) -> void:
	instant_craft = on
	apply()


## Turns the playtest switches on a playtest server on or off: on sends them all, off
## sends the game's own values back.
func set_cheats(on: bool) -> void:
	if game.link.socket == null or game.net == null:
		return
	cheats = on
	if on:
		send_cheats()
	else:
		game.net.request(Protocol.CHEATS, [{"speed": 1.0, "air": false, "skill": 1.0, "heavy": true,
			"hunger": true, "thirst": true, "fatigue": true, "cold": true, "falls": true, "harm": true, "free_build": false, "tool_wear": true,
			"instant_craft": false, "free_items": false, "animal_attacks": true, "boost": 1.0, "decay_days": 0.0}])
		_note("[cheats_off]")


func set_animal_attacks(on: bool) -> void:
	animal_attacks = on
	apply()


## Turned on, the server also gives one of every thing into a bag made wider for them;
## turned off, the bag goes back to its own slots (Protocol.GIVE_ALL).
func set_free_items(on: bool) -> void:
	free_items = on
	apply()
	if game.net != null:
		game.net.request(Protocol.GIVE_ALL, [on])


func set_no_overload(on: bool) -> void:
	no_overload = on
	apply()


func set_no_hunger(on: bool) -> void:
	no_hunger = on
	apply()


func set_no_fatigue(on: bool) -> void:
	no_fatigue = on
	apply()


func set_no_thirst(on: bool) -> void:
	no_thirst = on
	apply()


func set_no_cold(on: bool) -> void:
	no_cold = on
	apply()


func set_no_fall_damage(on: bool) -> void:
	no_fall_damage = on
	apply()


func set_invulnerable(on: bool) -> void:
	invulnerable = on
	apply()


## Puts the living character where they last fell; says so when they have not died
## in this world yet.
## Brings a gentle death (Vitals.slow_death): health 1 and everything else at its least,
## dead in a few seconds. The windows close, so the dying is seen.
func slow_death() -> void:
	var c = game.character
	if c.is_dead() or not may_cheat():
		return
	if not send_cheats({"slow_death": true}) and game.host != null:
		game.host.player.vitals.slow_death()
	game.hud.close_windows()


func go_to_death() -> void:
	var c = game.character
	if c.is_dead() or not may_cheat():
		return
	if not c.fell_at.is_finite():
		c.say("[you_havent_died_in_this]")
		return
	if game.trip.going():
		return
	# Once the world there is built (Trip).
	var at: Vector3 = c.fell_at
	game.hud.toast("[getting_the_place_ready]")
	game.trip.go(at, func() -> void:
		c.teleport(at)
		send_cheats({"at": at}))


func set_shadow_map(i: int) -> void:
	shadow_map = i
	apply()
