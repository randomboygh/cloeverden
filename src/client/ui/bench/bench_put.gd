extends "res://src/client/ui/bench/bench_words.gd"
## The benchmark's part (Benchmark) that puts a case's settings and things on and takes them off again, remembers the
## player's own and brings them back; the line on the screen while it runs.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const BenchWalker := preload("res://src/client/ui/bench/bench_walker.gd")
const BenchFlock := preload("res://src/client/ui/bench/bench_flock.gd")
const Drawings := preload("res://src/shared/game/placed/drawings.gd")
## Half the side of the square drawn over in chalk, in cells.
const SQUARE := 7
const BenchKites := preload("res://src/client/ui/bench/bench_kites.gd")
const BenchTrails := preload("res://src/client/ui/bench/bench_trails.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const SkyLanterns := preload("res://src/shared/game/placed/sky_lanterns.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const CardViewer := preload("res://src/client/ui/book/card_viewer.gd")
const TRIP_MOST_MS := 40000
## The player stands at a place already when within so many cells of it (_remember).
const STAND_NEAR := 4.0
## The longest wait for the figure's sheet with what a case put in hand, built before it is timed (_dressed).
const DRESS_MOST_MS := 20000
const GIVEN_MOST_MS := 3000
## The playtest switches the run sets, as the settings' fields name them (Settings.CHEAT_SWITCHES): nothing harms the
## player meanwhile, and the walk through everything is off but in the walks (_apply); put back after.
const SAFE := {"no_hunger": true, "no_thirst": true, "no_illness": true, "no_fatigue": true, "no_cold": true, "no_fall_damage": true,
	"invulnerable": true, "animal_attacks": false, "noclip": false}
## What the clock keeps of the weather and what it left (Clock.STATE_MOST), put back after.
const CLOCK_STATE := ["rain", "snowing", "hail", "sand", "fog", "clouds", "snow", "wet", "hail_lies", "puddles", "soak", "shrooms",
	"leaf_fall"]
## ...and of those, what lies on the ground: put back after each weather.
const GROUND_STATE := ["snow", "wet", "hail_lies", "puddles", "soak", "shrooms", "leaf_fall"]

## The case being timed and how many there are (for the line over the screen and «Другое»).
var step := 0
var case_name := ""
var _stop := false
var _saved_hour := 12.0
var _saved_weather := -1
var _saved_clock := {}
var _saved_at := Vector3.ZERO
var _hidden_here: Array = []
## The hands before a case put a light in one (_take): [left, right, the one in use]; empty when none was put.
var _saved_hands: Array = []
var _hour := -1.0
var _weather := ""
var _place := ""
## The place was just reached: the first case there waits longer for it to be built.
var _new_place := false
var _anchor := {}
var _layer: CanvasLayer
var _label: Label
## Vsync as it was before a case turned it off (DisplayServer.VSyncMode), -1 when none did.
var _vsync := -1
## The collectible card a case holds on the screen (`card`).
var _card: CardViewer
## A case set the forest fire burning round the player (Cheats «wildfire»): put out after it.
var _fire_lit := false
## The figure a case has walking round the player (BenchWalker, `walker`), null when none.
var _walker: RefCounted = null
## The animals of the yard a case has round the player (BenchFlock, `flock`), null when none.
var _flock: RefCounted = null
## The beasts walking past the player with their trails behind them (BenchTrails, `trails`), null when none.
var _trails: RefCounted = null
## The kites flown round the player (BenchKites, `kites`), null when none.
var _kites: RefCounted = null
var _window_grew := false
var _window_section := ""


## The world played is the benchmark's (BenchLand).
func in_bench_world() -> bool:
	return game.world_seed == WorldStore.BENCH_SEED


## The kinds of the run under way or the last one.
static func kinds() -> Array:
	return _kinds


## Whether «Другое» has kind `k` turned on, and turning it on or off there.
func is_picked(k: String) -> bool:
	return k in picked


## Stops the run under way after the case being timed (a tap on the line over the screen).
func stop() -> void:
	_stop = true


## Leaves case `c` out, the report saying why (`note`, once for all it is true of).
func _leave_out(c: Dictionary, note: String) -> void:
	if not note in _notes:
		_notes.append(note)
	_undo(c)


## What lights and glows at the lake at night, for the night's line: the moon's path on the water (how strong), the
## glowing mushrooms' and the light cells' lights burning (GlowLights), the sea glowing (Sky.glowing_night), the
## ground fog (Sky.ground_fog), the will-o'-the-wisps.
func _night_water() -> String:
	var fx = game.effects
	var path = game.water_mat.get_shader_parameter("sun_path") if game.water_mat != null else null
	var moon: float = path.z if path is Vector4 else 0.0
	var burning := func(set_of) -> int:
		var n := 0
		if set_of != null:
			for l: OmniLight3D in set_of.lights:
				n += 1 if l.visible else 0
		return n
	var wisps := 0
	if fx.wisps != null:
		for w: Dictionary in fx.wisps.wisps:
			wisps += 1 if w.node.visible else 0
	var clock = game.clock
	return " (moon's path %.2f, mushroom lights %d, cell lights %d, sea glow %s, ground fog %.2f, wisps %d)" % [moon,
		burning.call(fx.glows), burning.call(fx.lit), "yes" if game.sky.glowing_night(clock.day, clock.time_of_day)
		else "no", game.sky.ground_fog, wisps]


## Waits for the figure's sheet with what the case put in hand (Player.dressing: a step of it a frame) before the
## case settles, for DRESS_MOST_MS at most: on a phone at 16 fps the sheet of the torch put in hand (65 frames, a step
## each) outlasted the settling and came out as the case's own frames (Huawei, «forest, night, torch in hand»:
## «camera» +4.2 ms, 2026-12-11). The sheets built for the switches and taps of a case while it is timed are its own.
func _dressed() -> void:
	var player = game.get("player")
	if player == null or not player.has_method("dressing"):
		return
	var from := Time.get_ticks_msec()
	while player.dressing() and Time.get_ticks_msec() - from < DRESS_MOST_MS and _in_world() and not _stop:
		await get_tree().process_frame


## Sets case `c` over the base; true when the hour changed (the light settles longer).
func _apply(c: Dictionary) -> bool:
	var s = game.settings
	var hour_changed := false
	if _cheats:
		var hour: float = c.get("hour", BASE_HOUR)
		if hour != _hour:
			_hour = hour
			hour_changed = true
			s.set_hour(hour)
		var weather: String = c.get("weather", BASE_WEATHER)
		if weather != _weather:
			_weather = weather
			s.send_cheats({"weather": _weather_index(weather), "weather_now": true, "weather_state": c.get("ground", {})})
		if c.get("wildfire", false):
			_fire_lit = true
			s.send_cheats({"wildfire": true})
		if c.has("eclipse"):
			s.send_cheats({"eclipse": c.eclipse})
	if c.get("walk", false) and _cheats:
		# Nothing stops a walk (Body.noclip): it goes as far each run, not held by the trunks it met (the user's ask,
		# 2026-12-13: the PC's sideways walk went 11 cells), and times the world built as it goes.
		s.noclip = true
		s.apply()
	var values: Dictionary = c.get("kept", {}).merged(c.get("values", {}), true)
	var map: int = c.get("map", _base_map)
	if not values.is_empty() or map != s.shadow_map:
		s.values.merge(values, true)
		s.shadow_map = map
		s.apply()
	for part: String in c.get("hide", []):
		if not game.render_toggles.is_hidden(part):
			game.render_toggles.set_hidden(part, true)
			_hidden_here.append(part)
	if c.has("hud"):
		game.hud.visible = c.hud
	if c.get("walker", false):
		_walker = BenchWalker.make(game)
	if c.has("flock"):
		_flock = BenchFlock.make(game, c.flock, c.get("flock_gives", []), c.get("flock_of", ""))
	if c.has("trails"):
		_trails = BenchTrails.make(game, c.trails)
	if c.has("kites"):
		_kites = BenchKites.make(game, c.kites)
	if c.has("whale"):
		game.effects.hold_whale(true)
	if c.has("lanterns"):
		# Low over the ground all of them, where each asks for its light on it (SkyLanternView).
		var ids := Array(Items.IDS).filter(func(id: String) -> bool: return SkyLanterns.is_lantern(id))
		for i in c.lanterns if not ids.is_empty() else 0:
			var to: Vector2 = Vector2.from_angle(i * 2.4) * (1.0 + 0.3 * i)
			game.effects.lantern_flies([ids[i % ids.size()], game.player.position + Vector3(to.x, 0.9, to.y), Vector2(0.3, 0.0), i * 997, "", false])
	for k: String in c.get("held", {}):
		# An effect held on whatever the weather and the land (AirEffects.held, as «Эффекты и явления» holds it).
		game.effects.hold_air(k, c.held[k])
	for k: String in c.get("view_held", {}):
		# An effect of the picture held on (CameraRig.held).
		game.view.hold(k, c.view_held[k])
	if c.has("hoar"):
		# The morning's hoarfrost held on (Sky.hoar_pin): grass, bushes, fences and roofs white-rimmed.
		game.sky.hoar_pin = c.hoar
		game.sky.slow_now = true
	if c.has("dew"):
		game.sky.dew_pin = c.dew
		game.sky.slow_now = true
	if c.has("drawn"):
		_draw_square(true)
	if c.has("crater"):
		# The blue fires of a crater's rim burning round the player (Effects.hold_crater).
		game.effects.hold_crater(game.player.position)
	if c.has("burning_shots"):
		# Fire arrows burning by the player (Effects.hold_burning).
		game.effects.hold_burning(game.player.position)
	if c.has("meteor"):
		# A meteorite coming down before the player again and again (Effects.hold_meteor), as far off as the nearest may strike.
		game.effects.hold_meteor(game.player.position + Vector3(2.0, 0.0, -7.0))
	if c.has("whirls"):
		# Dust devils and whirls of leaves going round the player (Effects.hold_whirls).
		game.effects.hold_whirls(game.player.position)
	if c.has("fall_bow"):
		# A waterfall's rainbow standing before the player (Effects.hold_fall_bow).
		game.effects.hold_fall_bow(game.player.position + Vector3(0.0, 0.0, -1.0))
	if c.has("way_back"):
		# The light and the sparks of the first minutes after a death held on (Sky.hold_way_back), the sack off to the north-east.
		game.sky.hold_way_back(game.player.position + Vector3(40.0, 0.0, -30.0))
	if c.has("fight"):
		game.fight_fx.hold(true)
	if c.has("dust"):
		# The diamond dust of a hard frost held on (Sky.dust_pin): the specks drifting in the air (Effects.diamond).
		game.sky.dust_pin = c.dust
		game.sky.slow_now = true
	if c.get("ash", false):
		game.effects.hold_ash(true)
	if c.get("blown", false):
		game.effects.hold_blown(true)
	if c.get("snow_deep", false):
		game.effects.hold_snow(true)
	if c.get("fall_deep", false):
		game.effects.hold_falls(true)
	if c.get("dive", false):
		game.effects.hold_dive(true)
	if c.get("near", false):
		game.effects.hold_near(true)
	if c.get("wall", false):
		game.effects.hold_wall(true)
	if c.get("land_steam", false):
		game.effects.hold_land_steam(true)
	if c.get("spring_steam", false):
		game.effects.hold_spring_steam(true)
	if c.get("heat", false):
		game.sky.hold_heat(true)
	if c.get("peace", false):
		# The peaceful circle of a server's start (Land.peace) laid by the player, who stands just out of it to the south.
		var p: Vector3 = game.player.position / WorldData.CELL
		game.land.take_start([Vector2(p.x, p.z - game.rules.peace_radius - PEACE_OUT)])
	if c.has("card") and not Cards.ALL.is_empty():
		# A collectible card of the richest grade alive over the whole screen (CardViewer), the world going on, as a server's does.
		_card = game.hud.show_card(Cards.ALL[0].id, Cards.GRADES.size() - 1, 0)
		game.get_tree().paused = false
	if c.get("glow", false):
		# The glow of the storages a search finds (FoundGlow) round every thing of the place, their pins over them.
		game.hud.hold_pins(true, true)
	if c.get("lock", false):
		game.hud.hold_lock(true)
	if c.has("leave_out"):
		# The novelties of the case taken out of the drawing as if gone (Props.leave_out), the world keeping them.
		game.props.leave_out(game.placed, c.leave_out, game.player.position, NOVELTIES_REACH, true)
	# The things drawn anew a few a frame (Props.redressing), whole before the case is timed.
	var from := Time.get_ticks_msec()
	await get_tree().process_frame
	while game.props.redressing() and Time.get_ticks_msec() - from < GIVEN_MOST_MS and _in_world():
		await get_tree().process_frame
	if c.has("vsync"):
		_vsync = DisplayServer.window_get_vsync_mode()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if c.vsync else DisplayServer.VSYNC_DISABLED)
	if c.has("hold") or c.has("switch"):
		await _hold(c.get("hold", c.get("switch", "")))
	if c.get("follow", false):
		game.effects.follow_always(true)
	if c.get("one_shadow", false):
		game.effects.nearest_alone(true)
	if c.get("windows", false):
		await _windows_ready(not c.get("as_is", false))
	if c.get("map_open", false):
		var over = game.hud.map_view
		over.open()
	if c.get("menu", false):
		if not game.hud.pause_open():
			game.hud.toggle_menu()
	await get_tree().process_frame
	return hour_changed


## The windows' case set up: with `grow` the bag grown to one of every thing where the switches allow it (the playtest's
## «Бесплатные предметы», Protocol.GIVE_ALL), waited for; the settings made. The light the cases after it hold goes into the bag first: the bag back to its own
## slots (Workshop.take_back_all) keeps them full, so a torch asked for later found no room and its cases were left out (a
## phone's browser, 2026-12-24).
func _windows_ready(grow := true) -> void:
	var s = game.settings
	if grow and _cheats and not s.free_items:
		if not stay and _give(HELD_LIGHT):
			await _given(HELD_LIGHT)
		_window_grew = true
		s.set_free_items(true)
		var from := Time.get_ticks_msec()
		var inv = game.character.inventory
		while inv.slots.size() <= inv.base and Time.get_ticks_msec() - from < GIVEN_MOST_MS and _in_world():
			await get_tree().process_frame
	var hud = game.hud
	hud.settings_menu()
	_window_section = hud.settings_window.sections.get("settings", "game")


## The windows' case undone: the windows closed, the bag back to its own slots, the settings' section as it was.
func _windows_undone() -> void:
	var hud = game.hud
	if hud.bag_open():
		hud.toggle_bag()
	if hud.settings_open():
		hud.settings_window.close()
	if hud.book_window != null and is_instance_valid(hud.book_window) and hud.book_window.visible:
		hud.book_window.close()
	hud.settings_window.sections["settings"] = _window_section
	if _window_grew:
		_window_grew = false
		game.settings.set_free_items(false)


## Puts light `id` in the left hand alone, given into the bag first when it has none (_give, then waiting for it to
## reach the bag's copy).
func _hold(id: String) -> void:
	if _give(id):
		await _given(id)
	_take(id)


## Waits for the `id` asked for (_give) to reach the bag's copy.
func _given(id: String) -> void:
	var from := Time.get_ticks_msec()
	while game.character.count(id) < 1 and Time.get_ticks_msec() - from < GIVEN_MOST_MS and _in_world():
		await get_tree().process_frame


## Asks the server for one `id` (a recipe's, Protocol.CRAFT_FREE) when the bag has none, «Бесплатные предметы»
## turned on for that one ask (the benchmark's world is thrown away after the run): true when asked.
func _give(id: String) -> bool:
	if game.character.count(id) > 0 or not game.settings.send_cheats({"free_items": true}):
		return false
	game.net.request(Protocol.CRAFT_FREE, [id])
	game.settings.send_cheats()
	return true


## Puts `id` in the left hand, the hand in use, and nothing in the right one when the bag has it; the hands as they
## were kept for _undo. Already there from the case before (_undo): the hands are as they should be.
func _take(id: String) -> void:
	if game.character.count(id) < 1:
		return
	var hands = game.controls
	if not _saved_hands.is_empty() and hands.hands[0] == id:
		return
	if _saved_hands.is_empty():
		_saved_hands = [hands.hands[0], hands.hands[1], hands.active]
	hands.put_in_hand("", 1, false)
	hands.put_in_hand(id, 0, false)


## Takes case `c` back to the base (the hour stays: the next case sets its own). A weather
## goes back to the base's at once, with what it left on the ground as it was; the forest
## fire is put out. The light held stays in the hand where case `next` holds the same (each change of the hands builds the
## figure's sheet anew, _dressed).
func _undo(c: Dictionary, next := {}) -> void:
	var s = game.settings
	if s.noclip:
		s.noclip = false
		s.apply()
	if c.has("values") or c.has("kept") or c.has("map"):
		s.values.merge(_base_values, true)
		s.shadow_map = _base_map
		s.apply()
	if c.has("weather") and _cheats:
		_weather = BASE_WEATHER
		var ground := {}
		for k: String in GROUND_STATE:
			ground[k] = _saved_clock[k]
		s.send_cheats({"weather": _weather_index(BASE_WEATHER), "weather_now": true, "weather_state": ground})
	if _fire_lit:
		# Put out with nothing burnt: the forest stays as it was for the cases after (and at the end of a run stopped
		# in the middle of the case, _restore).
		_fire_lit = false
		s.send_cheats({"wildfire": false})
	if c.has("eclipse") and _cheats:
		s.send_cheats({"eclipse": -1.0})
	for part: String in _hidden_here:
		game.render_toggles.set_hidden(part, false)
	_hidden_here = []
	game.hud.visible = true
	if _walker != null:
		_walker.drop()
		_walker = null
	if _flock != null:
		_flock.drop()
		_flock = null
	if _trails != null:
		_trails.drop()
		_trails = null
	if _kites != null:
		_kites.drop()
		_kites = null
	if c.has("whale"):
		game.effects.hold_whale(false)
	if c.has("lanterns"):
		game.effects.clear_lanterns()
	for k: String in c.get("held", {}):
		game.effects.hold_air(k, -1.0)
	for k: String in c.get("view_held", {}):
		game.view.hold(k, null)
	if c.has("hoar"):
		game.sky.hoar_pin = -1.0
		game.sky.slow_now = true
	if c.has("dew"):
		game.sky.dew_pin = -1.0
		game.sky.slow_now = true
	if c.has("drawn"):
		_draw_square(false)
	if c.has("crater"):
		game.effects.hold_crater(Vector3.INF)
	if c.has("burning_shots"):
		game.effects.hold_burning(Vector3.INF)
	if c.has("meteor"):
		game.effects.hold_meteor(Vector3.INF)
	if c.has("whirls"):
		game.effects.hold_whirls(Vector3.INF)
	if c.has("fall_bow"):
		game.effects.hold_fall_bow(Vector3.INF)
	if c.has("way_back"):
		game.sky.hold_way_back(Vector3.INF)
	if c.has("fight"):
		game.fight_fx.hold(false)
	if c.has("dust"):
		game.sky.dust_pin = -1.0
		game.sky.slow_now = true
	if c.get("ash", false):
		game.effects.hold_ash(false)
	if c.get("blown", false):
		game.effects.hold_blown(false)
	if c.get("snow_deep", false):
		game.effects.hold_snow(false)
	if c.get("fall_deep", false):
		game.effects.hold_falls(false)
	if c.get("dive", false):
		game.effects.hold_dive(false)
	if c.get("near", false):
		game.effects.hold_near(false)
	if c.get("wall", false):
		game.effects.hold_wall(false)
	if c.get("land_steam", false):
		game.effects.hold_land_steam(false)
	if c.get("spring_steam", false):
		game.effects.hold_spring_steam(false)
	if c.get("heat", false):
		game.sky.hold_heat(false)
	if c.get("peace", false):
		game.land.take_start([])
	if _card != null:
		_card.close(true)
		_card = null
	if c.get("glow", false):
		game.hud.hold_pins(false)
	if c.get("lock", false):
		game.hud.hold_lock(false)
	if c.has("leave_out"):
		game.props.leave_out(game.placed, c.leave_out, game.player.position, NOVELTIES_REACH, false)
	if _vsync >= 0:
		DisplayServer.window_set_vsync_mode(_vsync)
		_vsync = -1
	if c.get("follow", false):
		game.effects.follow_always(false)
	if c.get("one_shadow", false):
		game.effects.nearest_alone(false)
	if c.get("autosave", false):
		game.save.bench_stop()
	if c.get("windows", false):
		_windows_undone()
	if c.get("map_open", false):
		var over = game.hud.map_view
		over.close()
	if c.get("menu", false):
		if game.hud.pause_open():
			game.hud.toggle_menu()
	if not _saved_hands.is_empty() and (not c.has("hold") or c.hold != next.get("hold", "")):
		var hands = game.controls
		hands.hands[0] = _saved_hands[0]
		hands.hands[1] = _saved_hands[1]
		hands.set_active(_saved_hands[2])
		game.hud.refresh_bag()
		_saved_hands = []


static func _weather_index(id: String) -> int:
	for i in Clock.WEATHERS.size():
		if Clock.WEATHERS[i].id == id:
			return i
	return 0


## Keeps what the run changes and sets the base: every setting and playtest switch that tells on the frames as the game
## comes (BenchSettings), so that runs of any device and day are set side by side whatever its player has turned on;
## «Авто» held, the clock stopped.
func _remember() -> void:
	var s = game.settings
	var clock = game.clock
	# The player's own aside (done already in the benchmark's world, SaveChoice.choose_world); whatever saves the settings
	# meanwhile (a turn of the camera) saves those.
	BenchSettings.set_aside(s)
	_own = BenchSettings.differing(s)
	_saved_hour = clock.time_of_day * 24.0
	_saved_weather = -1 if clock.weather_auto else clock.weather
	_saved_clock = {}
	for k: String in CLOCK_STATE:
		_saved_clock[k] = clock.get(k)
	_saved_at = game.player.position
	_place = "here"
	if not stay and game.gen.has_method("place"):
		# The player comes into its world where the first cases are (BenchLand.come_to): no trip there.
		var there: Vector2 = Vector2(game.gen.place(_here())) + Vector2(0.5, 0.5)
		if there.distance_to(Vector2(_saved_at.x, _saved_at.z) / WorldData.CELL) < STAND_NEAR:
			_place = _here()
	_new_place = true
	game.chunks.steady = true
	_hour = -1.0
	_weather = ""
	_hidden_here = []
	_saved_hands = []
	_fire_lit = false
	# No limit of frames, vsync on, «высокое» as the game comes, but held: «Авто» would move it.
	_base_values = s.values.duplicate(true)
	_base_values.auto_quality = false
	# The settings' tabs are opened with every row, whatever the player's windows show (MainOptions).
	_base_values.all_settings = true
	_base_map = s.shadow_map
	s.values.merge(_base_values, true)
	if _cheats:
		s.time_boost = 0.0
	# Nothing harms the player meanwhile (sent with the settings by apply, Settings.send_cheats).
	for k: String in SAFE:
		s.set(k, SAFE[k])
	s.apply()
	_base_image = game.view.image_size


## Puts everything back as it was before the run, the player where they stood.
func _restore() -> void:
	if game.chunks != null:
		game.chunks.hold = false
		game.chunks.steady = false
	_undo({})
	var s = game.settings
	BenchSettings.take_back(s)
	s.apply()
	s.save()
	# The benchmark's world is left as it is: the game starts again where the run was started.
	if not _cheats or not _in_world() or in_bench_world():
		return
	s.set_hour(_saved_hour)
	s.send_cheats({"weather": _saved_weather, "weather_state": _saved_clock})
	if _place != "here":
		var at := _saved_at
		var cell := Vector2i(floori(at.x / game.CELL), floori(at.z / game.CELL))
		game.character.travel_to_column(cell)
		var from := Time.get_ticks_msec()
		await get_tree().process_frame
		while (game.trip.going() or game.character.arriving != null) and Time.get_ticks_msec() - from < TRIP_MOST_MS \
				and _in_world():
			await get_tree().process_frame
		if _in_world():
			game.character.teleport(at)
			s.send_cheats({"at": at})

# --- The line over the screen ----------------------------------------------------------


## The line over the screen: the case, or how many chunks are left to build (`building`).
func _show_line(building := -1, shaders := -1) -> void:
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.layer = 4
		add_child(_layer)
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", UiStyle.panel())
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.gui_input.connect(_on_line_input)
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		panel.position.y = 8
		_layer.add_child(panel)
		_label = UiStyle.label()
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		panel.add_child(_label)
	_layer.visible = true
	_label.text = Lang.f("[benchmark_progress]", [step, steps]) + "\n" + Lang.f("[benchmark_left]", [_left_min()]) + ("\n" + case_name if case_name != "" else "")
	if building >= 0:
		_label.text += "\n" + Lang.f("[benchmark_building]", [building])
	if shaders >= 0:
		_label.text += "\n" + Lang.f("[benchmark_shaders]", [shaders])
	if _stop:
		_label.text = Lang.t("[benchmark_stopping]")


## About how many minutes are left of the run, the case under way counted in, 1 at the least.
func _left_min() -> int:
	var rest: Array = _plan_list.slice(maxi(0, step - 1))
	var ms: int = rest.reduce(func(sum: int, c: Dictionary) -> int: return sum + Quick.ms_of(c), 0) if _quick() \
		else _cases_ms(rest, _place)
	return maxi(1, ceili(ms / 60000.0))


func _hide_line() -> void:
	if _layer != null:
		_layer.visible = false


func _on_line_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		stop()
		_show_line()


## The ground round the player drawn over in the three inks (DrawingsView), a point in two, in the client's copy alone; `on`
## false: rubbed out.
func _draw_square(on: bool) -> void:
	var points := Drawings.blank()
	for i in Drawings.DOTS * Drawings.DOTS:
		Drawings.set_dot(points, i % Drawings.DOTS, i / Drawings.DOTS, 1 + i % Drawings.INKS if (i * 7 + i / 8) % 2 == 0 else 0)
	var from := Vector3i((game.player.position / WorldData.CELL).floor())
	for x in range(from.x - SQUARE, from.x + SQUARE):
		for z in range(from.z - SQUARE, from.z + SQUARE):
			var bytes := PackedByteArray([(z & WorldData.MASK) << 4 | x & WorldData.MASK, 0, 0, Drawings.TOP << 2 | (0 if on else Drawings.GONE)])
			var y: int = game.world.surface_y(x, z)
			bytes[1] = y & 255
			bytes[2] = y >> 8
			game.drawings.take(WorldData.chunk_key(x, z), bytes + points)
