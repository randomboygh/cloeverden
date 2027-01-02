extends RefCounted
## The server the character who plays was on last, asked whether it is there for «Продолжить» of the main menu (MenuPages): one
## question when the page shows, another no sooner than ServerAsker.AGAIN. Compiled only for a player who was on a server last.

const ServerAsker := preload("res://src/client/net/server_asker.gd")
const Lang := preload("res://src/shared/content/lang.gd")

var url: String
var title: String
## It stands otherwise than the menu was told (the menu takes it back).
var news := false
var _asker := ServerAsker.new()


func _init(address: String, name: String) -> void:
	url = address
	title = name
	_asker.secure = OS.has_feature("web") and str(JavaScriptBridge.eval("location.protocol", true)) == "https:"


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func ask() -> void:
	_asker.ask(url, _now())


func poll() -> void:
	var was := _asker.state(url)
	_asker.poll(_now())
	news = news or _asker.state(url) != was and _asker.state(url) != ServerAsker.ASKING


## Nobody answered there.
func silent() -> bool:
	return _asker.state(url) == ServerAsker.SILENT


## Whether it told that it asks for a password.
func locked() -> bool:
	return _asker.facts(url).get("password", false)


## The server in the words of the button: its name, and how many play there once it has told.
func words() -> String:
	var facts := _asker.facts(url)
	var name := Lang.f("[server_s]", [title]) if title != "" else Lang.t("[server_name]")
	return name if facts.is_empty() else "%s · %s" % [name, Lang.f("[n_of_n]", [facts.online, facts.most])]


func close() -> void:
	_asker.close()
