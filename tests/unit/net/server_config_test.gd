extends "res://tests/unit/test_case.gd"
## The server's settings file (src/server/config.gd): what a command changes goes into it with the host's comments and
## the rest as they were, and the example the PC release carries (assets/pc/server.example.cfg) names every setting
## with the value it has without the file.

const Config := preload("res://src/server/config.gd")
const WorldOptions := preload("res://src/shared/world/world_options.gd")
const SettingsBase := preload("res://src/client/ui/settings/settings_base.gd")

const FILE := "user://test_server_config.cfg"
const EXAMPLE := "res://assets/pc/server.example.cfg"
## What the game alone writes, no host by hand.
const GAMES_OWN := ["apart", "owner"]


func run() -> void:
	_test_comments_kept()
	_test_odd_files()
	_test_example()
	DirAccess.remove_absolute(FILE)


## The text of the file with `text` in it once `change` was done to its settings and `keys` were kept.
func _kept(text: String, keys: Array, change: Callable) -> String:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	var c := Config.new()
	c.read(FILE)
	change.call(c)
	_check(c.keep_all(keys), "the settings are kept")
	return FileAccess.get_file_as_string(FILE)


func _test_comments_kept() -> void:
	var text := "; mine\n[server]\n; the name\ntitle=\"A; b = [c\" ; beside\nmotd=\"one\n; two\n[three]\"\ncheats=\"off\"\n\n; the world\n[world]\nseed=5\n"
	_check(_kept(text, ["cheats"], func(c: Config) -> void: c.cheats = "all") == text.replace("\"off\"", "\"all\""),
		"one setting changes, every other line stays")
	_check(_kept(text, ["title"], func(c: Config) -> void: c.title = "New") == text.replace("\"A; b = [c\"", "\"New\""),
		"a comment beside the value stays")
	_check(_kept(text, ["motd"], func(c: Config) -> void: c.motd = "x") == text.replace("\"one\n; two\n[three]\"", "\"x\""),
		"a value of several lines is changed whole")
	_check(_kept(text, ["max_players"], func(c: Config) -> void: c.max_players = 3)
		== text.replace("cheats=\"off\"\n", "cheats=\"off\"\nplayers=3\n"), "a new key goes to its section's end")
	_check(_kept(text, ["rules"], func(c: Config) -> void: c.pvp = "all") == text + "\n[rules]\npvp=\"all\"\n",
		"a new section goes to the file's end")
	_check(_kept(text, ["cheats"], func(_c: Config) -> void: pass) == text, "nothing changed, nothing written anew")


func _test_odd_files() -> void:
	var got := ConfigFile.new()
	# The key twice: the engine takes the last, so the file is laid out anew, and right.
	_check(got.parse(_kept("[server]\ncheats=\"off\"\ncheats=\"host\"\n", ["cheats"], func(c: Config) -> void: c.cheats = "all")) == OK
		and got.get_value("server", "cheats") == "all", "a key written twice gets its value")
	got = ConfigFile.new()
	_check(got.parse(_kept("", ["motd"], func(c: Config) -> void: c.motd = "a \"b\"\nc")) == OK
		and got.get_value("server", "motd") == "a \"b\"\nc", "an empty file gets its first setting")


func _test_example() -> void:
	var example := ConfigFile.new()
	_check(example.load(EXAMPLE) == OK, "the example is read")
	var c := Config.new()
	c.rules = Rules.new().to_dict()
	for k: String in WorldOptions.SETTING_KEYS:
		c.settings[k] = int(SettingsBase.DEFAULTS["world_" + k])
	c.title = "My server"
	c.motd = "Welcome!"
	c.password = "change-me"
	_check(c.write(FILE), "the defaults are written")
	var all := ConfigFile.new()
	all.load(FILE)
	var wrong := []
	for section in all.get_sections():
		for k in all.get_section_keys(section):
			if k in GAMES_OWN:
				continue
			if not example.has_section_key(section, k) or example.get_value(section, k) != all.get_value(section, k):
				wrong.append("%s/%s: %s, not %s" % [section, k, example.get_value(section, k, "missing"), all.get_value(section, k)])
	for section in example.get_sections():
		for k in example.get_section_keys(section):
			if not all.has_section_key(section, k):
				wrong.append("%s/%s: no such setting" % [section, k])
	_check(wrong.is_empty(), "the example has every setting with its default (a new world's as «New world» gives it): %s" % [wrong])
