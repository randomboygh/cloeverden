extends "res://src/client/ui/settings/settings_fullscreen.gd"
## Game settings, part 5 (see settings.gd): the developer mode and the playtest switches of
## «Тестирование» (the clock, the weather, the survival switches).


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
		# What everyone on a server shares is the server's, whatever is saved here.
		take_shared()
		# The menu's own scene (start.gd) has no modules to push them into yet: a world begun applies them all.
		if not game.menu.alone:
			apply()


## «По умолчанию» of «Тестирование»: the playtest switches go back as they come (on a
## server those everyone shares as the server's own settings have them, Cheats «world_back»)
## and the saved ones are forgotten.
func reset_test() -> void:
	var gave: bool = free_items
	var tips: bool = ai_debug
	_use_test(_test_defaults)
	# One who only cheats on a server keeps nothing: what this device's developer mode saved stays.
	if testing_unlocked:
		_test_saved = {}
		save()
	if game.link.join_url != "":
		take_shared()
		send_cheats({"world_back": true})
	apply()
	if gave:
		set_free_items(false)
	if tips:
		set_ai_debug(false)


## Turns the AI's debug on or off: the server is asked to tell the minds of the animals
## near (Protocol.AI_DEBUG); on a server only one who may cheat there is told them.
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
			game.hud.toast("[cheats_you_may_not]")


## The clock's playtest switches go to the world's server once (send_cheats; Cheats.apply
## sets them): in a world of this device as on a server that lets the player cheat.
func set_season(s: int) -> void:
	if send_cheats({"season": posmod(s, 4)}):
		Journal.info("game", "season: %s" % RuleChoices.SEASON_IDS[posmod(s, 4)])


## Has a whale come to the player's boat (Whales.begin).
func call_whale() -> void:
	send_cheats({"whale": true})


## Holds rare phenomenon `id` (Phenomena: the steppe in bloom) at its height; "" lets the calendar go on by itself. On
## the server's clock (Calendar.pin), so every player sees it.
func set_phenomenon(id: String) -> void:
	send_cheats({"phenomenon": id})


func set_raining(on: bool) -> void:
	set_weather(RuleChoices.RAIN if on else RuleChoices.CLEAR)


## Pins the weather to Clock.WEATHERS[`index`]; -1 lets it change by itself again.
func set_weather(index: int) -> void:
	send_cheats({"weather": index})


## Pins the moonlight (0 new moon .. 1 full moon); -1 follows the phase of the moon. On
## the server's clock (Clock.moon_pin), so the players on it see the same moon.
func set_moon(light: float) -> void:
	send_cheats({"moon": light})


## Moves the clock to `hour` (0-24) of the current day.
func set_hour(hour: float) -> void:
	send_cheats({"hour": hour})


## Playtest: building decay at pace DECAY_DAYS[i].
func set_decay_days(i: int) -> void:
	decay_days = clampi(i, 0, DECAY_DAYS.size() - 1)
	apply()


func set_time_boost(k: float) -> void:
	time_boost = k
	apply()


## Pins the air everywhere to AIR_TEMPS[`i`] (0: the world's own), on the server's
## clock when joined to one.
func set_air_temp(i: int) -> void:
	air_temp = clampi(i, 0, AIR_TEMPS.size() - 1)
	apply()


## Pins the wind's strength to WIND_STRENGTHS[`i`] and where it blows to WIND_DIRS[`j`]
## (index 0: the weather's own), on the server's clock when joined to one.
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


func set_noclip(on: bool) -> void:
	noclip = on
	apply()


## Free building places blocks without spending them, but a block is taken in the hand
## from the bag, so turning it on puts one of each block the bag lacks into it (Cheats).
func set_free_build(on: bool) -> void:
	free_build = on
	apply()
	if game.hud != null:
		game.hud.refresh_counts()


func set_tool_wear(on: bool) -> void:
	tool_wear = on
	apply()


func set_instant_craft(on: bool) -> void:
	instant_craft = on
	apply()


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


func set_endless_resources(on: bool) -> void:
	endless_resources = on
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


func set_no_illness(on: bool) -> void:
	no_illness = on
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
	send_cheats({"slow_death": true})
	game.hud.close_windows()


## Turns the autopilot (Autopilot) on or off: the windows close, so it is seen at work.
func set_autopilot(on: bool) -> void:
	if on and (game.net == null or not may_cheat()):
		game.character.say("[cheats_you_may_not]")
		return
	var pilot = game.controls.pilot
	pilot.turn(on)
	if on:
		game.hud.close_windows()



## Calls the rival picked («Дуэль с ботом», Protocol.DUEL_BOT), the windows out of the way of the duel.
func call_duel_bot() -> void:
	if game.net == null or not may_cheat():
		game.character.say("[cheats_you_may_not]")
		return
	if game.character.is_dead() or game.duel.dueling():
		return
	game.hud.close_windows()
	game.duel.call_bot(values.duel_bot)


## A duel with the rival of level `level` was fought to its end, `won` or not.
func count_duel(level: int, won: bool) -> void:
	for k: String in ["duel_bot_fought", "duel_bot_won"] if won else ["duel_bot_fought"]:
		var counts: Array = values[k].duplicate()
		counts[level] += 1
		values[k] = counts
	save()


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
