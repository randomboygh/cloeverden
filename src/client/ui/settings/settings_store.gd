extends "res://src/client/ui/settings/settings_base.gd"
## Game settings, part 2 (see settings.gd): reading and saving user://settings.cfg (the old
## keys taken over), the consents, the playtest switches kept by «Сохранить», the language,
## and the choices for new worlds.

## The first of the three palettes among the screen effects of the first build (#726), before they had a setting.
const OLD_PALETTES := 4


func load() -> void:
	var cfg := ConfigFile.new()
	# A file cut while written is read from the one before (save; audit UI-107).
	if cfg.load(path) != OK and cfg.load(path + ".bak") != OK:
		# The first start of all (each start since keeps a file: use_language): a newcomer is shown the controls.
		values.controls_due = true
		return
	_test_saved = {}
	for k: String in TEST_SAVED:
		# Godot takes a null default as none given and logs an error for a missing key.
		if not cfg.has_section_key("test", k):
			continue
		var t: Variant = cfg.get_value("test", k)
		if typeof(t) == typeof(_test_defaults[k]):
			_test_saved[k] = t
	# Saved before SHADOW_MAPS began at 512 (optimization row 26): its index named the side one place earlier.
	if _test_saved.has("shadow_map") and not cfg.has_section_key("test", "shadow_maps_from"):
		_test_saved.shadow_map += 1
	# Kept, but the game plays as it comes until the developer mode is on (set_testing).
	if testing_unlocked:
		_use_test(_test_saved)
	var given: Variant = cfg.get_value("privacy", "given", {})
	var allowed: bool = cfg.get_value("privacy", "analytics", false) == true
	var improved: bool = allowed and cfg.get_value("privacy", "improve", false) == true
	var version := int(cfg.get_value("privacy", "version", 0))
	if version == PRIVACY_VERSION:
		analytics = allowed
		improve = improved
		consent = given if given is Dictionary else {}
	elif allowed:
		asks_again = "improve" if improved else "analytics"
		_older_consent = {"version": version, "analytics": allowed, "improve": improved, "given": given}
	# The player's keys («Клавиши»), apart from the settings so «По умолчанию» leaves them.
	Keys.load_from(cfg)
	var limits := _index_limits()
	for k in DEFAULTS:
		var v: Variant = cfg.get_value("game", k, DEFAULTS[k])
		if typeof(v) == typeof(DEFAULTS[k]) and (not limits.has(k) or (v >= 0 and v < limits[k])):
			values[k] = v
	# Only ids, as many as the server takes (a file edited by hand).
	var skip: Array = values.pickup_skip.filter(func(id: Variant) -> bool: return id is String)
	values.pickup_skip = skip.slice(0, RuleChoices.PICKUP_SKIP_MAX)
	var liked: Array = values.favourites.filter(func(id: Variant) -> bool: return id is String)
	values.favourites = liked.slice(0, RuleChoices.FAVOURITES_MAX)
	values.bag_types_folded = values.bag_types_folded.filter(func(type: Variant) -> bool: return type is String)
	for k: String in ["duel_bot_fought", "duel_bot_won"]:
		var counts: Array = values[k]
		if counts.size() != DEFAULTS[k].size() or not counts.all(func(n: Variant) -> bool: return n is int and n >= 0):
			values[k] = DEFAULTS[k].duplicate()
	# Before the kinds of pickup it was on or off.
	if not cfg.has_section_key("game", "pickup") and cfg.get_value("game", "auto_pickup", true) == false:
		values.pickup = 3
	# Before its steps the vibration was on or off.
	if not cfg.has_section_key("game", "vibration") and cfg.get_value("game", "vibrate", true) == false:
		values.vibration = 0
	# Before five sizes the interface had three, the normal one first.
	if not cfg.has_section_key("game", "ui_size") and cfg.has_section_key("game", "ui_scale"):
		values.ui_size = clampi(int(cfg.get_value("game", "ui_scale", 0)) + 2, 0, 4)
	# Before the first layers took values below 0 (Choices.LAYER_FIRSTS from -4) they
	# counted from 0 under other keys.
	for side in ["front", "above"]:
		var old := "layer_%s_first" % side
		if not cfg.has_section_key("game", "layer_%s_from" % side) and cfg.has_section_key("game", old):
			values["layer_%s_from" % side] = clampi(int(cfg.get_value("game", old, 1)) + 4, 0, Choices.LAYER_FIRSTS.size() - 1)
	# Before five steps the pixel had three, the normal one first, then 1.5 and 2.
	if not cfg.has_section_key("game", "pixel_scale") and cfg.has_section_key("game", "pixel_size"):
		values.pixel_scale = 2 if int(cfg.get_value("game", "pixel_size", 0)) == 0 else 4
	# Before the palettes had settings of their own they were the screen effect's steps
	# 4..6, with pixels twice as big.
	var old_crt := int(cfg.get_value("game", "crt", 0))
	if not cfg.has_section_key("game", "palette") and old_crt >= OLD_PALETTES and old_crt < OLD_PALETTES + 3:
		values.palette = old_crt - OLD_PALETTES + 1
		values.retro_pixel = 1
		values.crt = 0
	# Before the old slopes became the default, «Новый мир» kept the blocky ones.
	if not cfg.has_section_key("game", "old_slopes_default"):
		values.world_slopes = 1
	# Before grottos and sinkholes, «Новый мир» saved the cave shape without them.
	if not cfg.has_section_key("game", "grottos_default"):
		values.world_cave_shape = maxi(int(values.world_cave_shape), 2)
	# Before the light trees were on in every preset (user 2026-12-11) «высокое» saved them off: left so, «Авто» would
	# find the settings on none of its steps and stop.
	if not cfg.has_section_key("game", "light_trees_default"):
		values.light_trees = true
	# Before «ровно», 20, 40 and 45 the FPS limits were none, 30 and 60.
	if not cfg.has_section_key("game", "fps_steps_default"):
		var old_limit := int(cfg.get_value("game", "fps_limit", 0))
		values.fps_limit = maxi(0, FPS_LIMITS.find([0, 30, 60][old_limit] if old_limit in [0, 1, 2] else 0))
	# Before the maps left out what matters little nothing was hidden but by the player: theirs stays, the rest is added.
	if not cfg.has_section_key("game", "map_hidden_default"):
		var off := Array(str(values.map_hidden).split(",", false))
		for kind: String in str(DEFAULTS.map_hidden).split(","):
			if not off.has(kind):
				off.append(kind)
		values.map_hidden = ",".join(off)
	# Before «Качество теней» of five steps (2026-12-11) the shadows were three switches.
	if not cfg.has_section_key("game", "shadow_quality") and cfg.has_section_key("game", "shadows"):
		values.shadow_quality = old_shadow_quality(cfg.get_value("game", "shadows", true) == true,
			int(cfg.get_value("game", "fire_shadows", 2)), cfg.get_value("game", "shadows_all", true) == true)
	# Before «Авто» the graphics were the player's: a preset turns into «Авто», a mix of
	# their own stays theirs.
	if not cfg.has_section_key("game", "auto_quality"):
		values.auto_quality = false
		values.auto_quality = quality() >= 0
	# «Упрощённый режим» was on before «Автоматическая работа» had switches of its own: it stays on, and they come on too.
	if not cfg.has_section_key("game", "auto_sharpen") and int(values.pickup) == SIMPLE_PICKUP_ON and AUTOMATIONS.all(
			func(k: String) -> bool: return bool(values[k]) or k in WORKS and not cfg.has_section_key("game", k)):
		for k: String in WORKS:
			values[k] = true


## Values saved in place of the ones in play (the player's own while the benchmark plays with
## its own, Benchmark): a run cut short leaves the player's settings on the disk.
var saved_over := {}
## Set while the saves are taken from a file (SavesFile) until the game starts again: the
## settings it brought are not written over by the ones in play.
var frozen := false


func save() -> void:
	if frozen:
		return
	var cfg := ConfigFile.new()
	for k in values:
		cfg.set_value("game", k, saved_over.get(k, values[k]))
	for k: String in _test_saved:
		cfg.set_value("test", k, _test_saved[k])
	if _test_saved.has("shadow_map"):
		cfg.set_value("test", "shadow_maps_from", SHADOW_MAPS[0])
	Keys.save_to(cfg)
	if asks_again != "":
		for k: String in _older_consent:
			cfg.set_value("privacy", k, _older_consent[k])
	elif analytics or not consent.is_empty():
		cfg.set_value("privacy", "version", PRIVACY_VERSION)
		cfg.set_value("privacy", "analytics", analytics)
		cfg.set_value("privacy", "improve", improve)
		cfg.set_value("privacy", "given", consent)
	# Written beside and moved into place, the one before kept as .bak: a write cut
	# off (the app killed, the browser's store half synced) leaves a whole file to read
	# (audit UI-107).
	if cfg.save(path + ".tmp") != OK:
		return
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path + ".bak")
		DirAccess.rename_absolute(path, path + ".bak")
	DirAccess.rename_absolute(path + ".tmp", path)


## Gives (`on`) or takes back a consent of «Конфиденциальность» and saves it: "analytics",
## or "improve", which comes with «Аналитика» (and goes when it goes). `by`: who gave it, the
## player or the developer mode. An older one no longer waits to be asked for anew (asks_again). Told to the journal.
func set_consent(which: String, on: bool, by := "player") -> void:
	asks_again = ""
	var at := Time.get_datetime_string_from_system(false, true)
	if which == "improve":
		improve = on
		if on and not analytics:
			analytics = true
			consent["analytics"] = "%s by %s" % [at, by]
	else:
		analytics = on
		if not on:
			improve = false
	consent[which] = ("%s by %s" if on else "taken back %s by %s") % [at, by]
	if not improve and consent.has("improve") and not consent.improve.begins_with("taken"):
		consent["improve"] = "taken back %s by %s" % [at, by]
	if not improve and game != null and "play_log" in game:
		load("res://src/client/game/play_log.gd").of(game).forget()
	Journal.info("ui", "consent: analytics %s, help improving %s (%s)" % ["on" if analytics else "off", "on" if improve else "off", by])
	save()


func _use_test(d: Dictionary) -> void:
	for k: String in d:
		var v: Variant = d[k]
		match k:
			"player_speed":
				v = v if PLAYER_SPEEDS.has(v) else 1.0
			"skill_rate":
				v = v if SKILL_RATES.has(v) else 1.0
			"time_boost":
				v = v if TIME_BOOSTS.has(v) else 1.0
			"shadow_map":
				v = clampi(v, 0, SHADOW_MAPS.size() - 1)
			"decay_days":
				v = clampi(v, 0, DECAY_DAYS.size() - 1)
			"air_temp":
				v = clampi(v, 0, AIR_TEMPS.size() - 1)
			"wind_strength":
				v = clampi(v, 0, WIND_STRENGTHS.size() - 1)
			"wind_dir":
				v = clampi(v, 0, WIND_DIRS.size() - 1)
		set(k, v)


## «Сохранить» of «Тестирование»: the playtest switches as they are now are kept
## (TEST_SAVED), and the next start begins with them.
func save_test() -> void:
	_test_saved = {}
	for k: String in TEST_SAVED:
		_test_saved[k] = get(k)
	save()


## Whether the playtest switches were saved and are as saved.
func test_kept() -> bool:
	if _test_saved.is_empty():
		return false
	for k: String in TEST_SAVED:
		if get(k) != _test_saved.get(k, _test_defaults[k]):
			return false
	return true


## Puts the playtest switches of `d` (TEST_SAVED keys) into their places, the values
## the page's rows offer only.
## The test settings that differ from their defaults, for «Данные для теста».
func test_changed() -> Dictionary:
	var d := {}
	for k: String in TEST_SAVED:
		if get(k) != _test_defaults[k]:
			d[k] = get(k)
	return d


## Puts the game into the language of the settings; on the first launch the device's,
## kept from then on.
func use_language() -> void:
	if language_override != "":
		Lang.use(language_override)
		return
	if not Lang.known(values.language):
		values.language = Lang.of_device()
		save()
	Lang.use(values.language)


## Switches the language: what is on the screen now changes at once where it is a
## phrase as written, the rest as it is built again.
func set_language(lang_code: String) -> void:
	values.language = lang_code
	save()
	Lang.use(lang_code)


## On the web, `?quality=0`, `1` or `2` in the page's address picks that preset (QUALITIES)
## as the settings would: a link for a weak device, and the browser smoke test's phone,
## which tests the layout and the touch, not the picture (software GL draws its frames in
## seconds). Called after load(), before the first apply().
func use_page_quality() -> void:
	if not OS.has_feature("web"):
		return
	var v: Variant = JavaScriptBridge.eval("new URLSearchParams(location.search).get('quality') || ''", true)
	if not (v is String and (v as String).is_valid_int()):
		return
	var i := int(v)
	if i < 0 or i >= QUALITIES.size():
		return
	values.auto_quality = false
	values.merge(QUALITIES[i], true)


## Stars the world in folder `dir` (its name) or takes its star off, and keeps that.
func set_favorite(dir: String, on: bool) -> void:
	var name := dir.get_file()
	var list := favorite_worlds()
	list.erase(name)
	if on:
		list.append(name)
	values.favorite_worlds = ",".join(list)
	save()


## Switches bundle (or mod, all its bundles) `id` on or off for new worlds; on, with what
## it cannot do without.
func set_world_mod(id: String, on: bool) -> void:
	var off: Array = mods_off()
	var these: Array = Mods.expand([id])
	for b in these:
		off.erase(b)
		if on:
			for need in Mods.closure(b):
				off.erase(need)
	if not on:
		off.append_array(these)
	values.world_mods_off = ",".join(off)
	save()
