extends RefCounted
## The file this device keeps of the character who plays on it, `user://servers.cfg`: what the menu's own scene reads of it
## (start.gd), their name and where they were last, for «Продолжить». The rest of it, the servers joined, is ServerList, which goes
## on from here.

## The file; a test points it elsewhere.
static var path := "user://servers.cfg"


static func _read() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(path)
	return cfg


## The name the player went by last time, "" before the first.
static func player_name() -> String:
	return str(_read().get_value("player", "name", ""))


## Where the character who plays was last: {"url", "title"} of a server, and "world", the folder of the world of this device they
## were in last, "" for none of theirs; what is not known is left out, as all of it is by a game of before.
static func last() -> Dictionary:
	var cfg := _read()
	var out := {}
	for k: String in ["url", "title", "world"]:
		if cfg.has_section_key("last", k):
			out[k] = str(cfg.get_value("last", k))
	return out


## Keeps where the character who plays was last (last): on a server the world known before stays.
static func set_last(where: Dictionary) -> void:
	var now := last()
	var next := where.duplicate()
	if next.has("url") and not next.has("world") and now.has("world"):
		next.world = now.world
	if next == now:
		return
	var cfg := _read()
	if cfg.has_section("last"):
		cfg.erase_section("last")
	for k: String in next:
		cfg.set_value("last", k, next[k])
	cfg.save(path)
