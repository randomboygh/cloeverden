extends "res://src/client/net/servers_file.gd"
## What this device keeps of the servers it joined (plan/architecture/server.md, «Меню и
## экраны»), in `user://servers.cfg`: the servers joined lately with their names (the
## «Присоединиться» screen lists them), what each last told of itself (facts), by which code each met the player (met),
## what each of their characters had there as it left (life),
## what the cards of servers last showed the player (seen), the players hidden in their worlds (hidden), the name the
## player goes by and where they were last (servers_file.gd), how long they have been on servers, and the keys servers gave the player, by address, before a player
## was known by their device's key (PlayerKey, OldKeys). It is the character's: a file of saves brings it with them.
## Also how an address typed by hand is read: `normalize` and `problem`.

const Protocol := preload("res://src/shared/net/protocol.gd")
const OldKeys := preload("res://src/shared/net/old_keys.gd")
const ServerFacts := preload("res://src/shared/net/server_facts.gd")

## Servers kept in the list of recent ones, the newest first.
const RECENT := 5
## Servers whose card is remembered as seen (`seen`), longer than the recent ones.
const SEEN := 32
## Players hidden in one world (Hidden), and worlds that have any, kept at most: those hidden last.
const HIDDEN := 100
const HIDDEN_WORLDS := 32
## Letters kept of the name of the key a server met the player by (not_met).
const MET := 16
## Names kept of each server, at most.
const MET_MOST := 32
## Servers whose lives are kept (life), longer than the recent ones, and the host of a quick tunnel's addresses.
const LIVES := 32
const TUNNEL := ".trycloudflare.com"
## Letters of a name at most (the server cuts it there too).
const NAME_MAX := 24
## Letters of an address read (normalize).
const ADDRESS_MOST := 512


## The keys servers gave the player before protocol 16 (none is added any more): the one of `url`
## first, then the others, the last given first; OldKeys.MOST at most.
static func old_keys(url: String) -> Array[String]:
	var cfg := _read()
	var out: Array[String] = []
	if not cfg.has_section("keys"):
		return out
	var urls := Array(cfg.get_section_keys("keys"))
	urls.reverse()
	if url in urls:
		urls.erase(url)
		urls.push_front(url)
	for u: String in urls:
		var key := str(cfg.get_value("keys", u))
		if OldKeys.is_key(key) and not key in out:
			out.append(key)
	return out.slice(0, OldKeys.MOST)


## The server of `url` let the player in: it goes first in the recent ones under its name
## `title`.
static func remember(url: String, title: String) -> void:
	var cfg := _read()
	cfg.set_value("recent", url, [title, int(Time.get_unix_time_from_system())])
	for r: Dictionary in recent_of(cfg).slice(RECENT):
		_drop(cfg, r.url)
	cfg.save(path)


## Takes the server of `url` out of the recent ones, with what is kept of it as one of them.
static func _drop(cfg: ConfigFile, url: String) -> void:
	for part: String in ["recent", "facts", "met"]:
		if cfg.has_section_key(part, url):
			cfg.erase_section_key(part, url)


## The recent servers, the newest first: {url, title, at (unix seconds)} each.
static func recent() -> Array[Dictionary]:
	return recent_of(_read())


static func recent_of(cfg: ConfigFile) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not cfg.has_section("recent"):
		return out
	for url in cfg.get_section_keys("recent"):
		var v: Variant = cfg.get_value("recent", url)
		if v is Array and v.size() == 2:
			out.append({"url": url, "title": str(v[0]), "at": int(v[1])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at > b.at)
	return out


## Takes `url` out of the recent ones (an old key of it stays: old_keys).
static func forget(url: String) -> void:
	var cfg := _read()
	if cfg.has_section_key("recent", url):
		_drop(cfg, url)
		if cfg.has_section_key("lives", url):
			cfg.erase_section_key("lives", url)
		cfg.save(path)


## What the server of `url` last told of its fights: {pvp (ServerFacts.MODES), newcomer (minutes)}, {} when it
## never did (or a version of before kept none). Shown for a recent server till it answers anew.
static func facts(url: String) -> Dictionary:
	var v: Variant = _read().get_value("facts", url, [])
	if not v is Array or v.size() != 2 or not v[0] is String or not v[0] in ServerFacts.MODES or not v[1] is int:
		return {}
	return {"pvp": v[0], "newcomer": v[1]}


## Keeps what the server of `url` told of its fights, for one of the recent ones.
static func set_facts(url: String, pvp: String, newcomer: int) -> void:
	var cfg := _read()
	if not cfg.has_section_key("recent", url) or not pvp in ServerFacts.MODES or facts(url) == {"pvp": pvp, "newcomer": newcomer}:
		return
	cfg.set_value("facts", url, [pvp, newcomer])
	cfg.save(path)


## The recent servers that have not met the player by the key named `name` yet (CharacterCode.name_of), the newest first:
## the code works there once the player has come in with it. Only those that met them by one of `older`, the keys of before, for
## the others are of the device's other characters; with `unsaid` those that met nobody by a code yet too, and with `any` every one,
## for a character that played on another device may have been there.
static func not_met(name: String, older: Array, unsaid: bool, any: bool) -> Array[Dictionary]:
	var cfg := _read()
	return recent_of(cfg).filter(func(r: Dictionary) -> bool:
		var met := _met(cfg, r.url)
		return not name.left(MET) in met and (any or unsaid and met.is_empty() or older.any(func(n: String) -> bool: return n.left(MET) in met)))


## Who the server of `url` has met from this device: the names of their keys, MET letters of each, the last one last.
static func _met(cfg: ConfigFile, url: String) -> Array:
	var v: Variant = cfg.get_value("met", url, [])
	# One name alone before a device had several characters.
	return v.filter(func(n: Variant) -> bool: return n is String) if v is Array else [str(v)]


## Keeps that the server of `url`, one of the recent ones, has met the player by the key named `name`.
static func set_met(url: String, name: String) -> void:
	var cfg := _read()
	var met := _met(cfg, url)
	if cfg.has_section_key("recent", url) and not name.left(MET) in met:
		cfg.set_value("met", url, (met + [name.left(MET)]).slice(-MET_MOST))
		cfg.save(path)


## Whether the server of `url` has not met the character of `names` (as met_by) from this device; false where that is not known:
## one of the recent ones joined by a game of before, which kept no codes.
static func new_to(url: String, names: Array) -> bool:
	var cfg := _read()
	var met := _met(cfg, url)
	return not (cfg.has_section_key("recent", url) and met.is_empty()) and not names.any(func(n: String) -> bool: return n.trim_prefix("h:").left(MET) in met)


## The recent servers that have met the character of one of `names` (CharacterCode.name_of, with Seal.KEPT or not).
static func met_by(names: Array) -> Array[Dictionary]:
	var cfg := _read()
	return recent_of(cfg).filter(func(r: Dictionary) -> bool:
		var met := _met(cfg, r.url)
		return names.any(func(n: String) -> bool: return n.trim_prefix("h:").left(MET) in met))


## What the character of `names` (as met_by) had on the server of `url` when it left last: {"title", "day" of its life there, the
## first is 1, "skills" together}, {} when that is not known. A quick tunnel gives a server a new address at each start: there the
## one called `title` too counts as it.
static func life(url: String, title: String, names: Array) -> Dictionary:
	var cfg := _read()
	var at := [url]
	if TUNNEL in url and title != "" and cfg.has_section("lives"):
		for other in cfg.get_section_keys("lives"):
			if TUNNEL in other and other != url:
				at.insert(1, other)
	for u: String in at:
		var lives := _lives(cfg, u)
		for n: String in names:
			var v: Variant = lives.get(n.trim_prefix("h:").left(MET))
			if v is Array and v.size() == 3 and v[0] is String and v[1] is int and v[2] is int and (u == url or v[0] == title):
				return {"title": v[0], "day": v[1], "skills": v[2]}
	return {}


static func _lives(cfg: ConfigFile, url: String) -> Dictionary:
	var v: Variant = cfg.get_value("lives", url, {})
	return v if v is Dictionary else {}


## Keeps what the character known by the key named `name` has on the server of `url`, called `title`.
static func set_life(url: String, title: String, name: String, day: int, skills: int) -> void:
	var cfg := _read()
	var lives := _lives(cfg, url).duplicate()
	name = name.trim_prefix("h:").left(MET)
	if lives.get(name) == [title, day, skills]:
		return
	lives[name] = [title, day, skills]
	if cfg.has_section_key("lives", url):
		# The last one written stands last.
		cfg.erase_section_key("lives", url)
	cfg.set_value("lives", url, lives)
	var all := cfg.get_section_keys("lives")
	for i in all.size() - LIVES:
		cfg.erase_section_key("lives", all[i])
	cfg.save(path)


## What the card of the server of `url` last showed the player (ServerCard.stamp), "" when it never did: the card comes
## again once it would say something else. One that says `now` word for word what a server at another address said, its
## name too, counts as that one: a quick tunnel gives a server a new address at each start.
static func seen(url: String, now := "") -> String:
	var cfg := _read()
	var was := str(cfg.get_value("seen", url, ""))
	if was == "" and now != "" and cfg.has_section("seen"):
		for other in cfg.get_section_keys("seen"):
			if str(cfg.get_value("seen", other)) == now:
				return now
	return was


## Keeps `what` as seen on the server of `url` ("" as never), the last SEEN of them.
static func set_seen(url: String, what: String) -> void:
	var cfg := _read()
	if cfg.has_section_key("seen", url):
		# The last one written stands last.
		cfg.erase_section_key("seen", url)
	if what != "":
		cfg.set_value("seen", url, what)
	var all := cfg.get_section_keys("seen") if cfg.has_section("seen") else PackedStringArray()
	for i in all.size() - SEEN:
		cfg.erase_section_key("seen", all[i])
	cfg.save(path)


## The players hidden in the world kept under `world` (Hidden): number → name, in the order they were hidden.
static func hidden(world: String) -> Dictionary:
	var v: Variant = _read().get_value("hidden", world, []) if world != "" else []
	var out := {}
	if v is Array:
		for e: Variant in v:
			if e is Array and e.size() == 2 and e[0] is int:
				out[e[0]] = str(e[1])
	return out


## Keeps `names` (number → name) as the players hidden in world `world`, the last HIDDEN of them, as a list: a file sorts
## the keys of a dictionary.
static func set_hidden(world: String, names: Dictionary) -> void:
	var cfg := _read()
	if cfg.has_section_key("hidden", world):
		# The last one written stands last.
		cfg.erase_section_key("hidden", world)
	if not names.is_empty():
		cfg.set_value("hidden", world, names.keys().slice(-HIDDEN).map(func(id: int) -> Array: return [id, names[id]]))
	var all := cfg.get_section_keys("hidden") if cfg.has_section("hidden") else PackedStringArray()
	for i in all.size() - HIDDEN_WORLDS:
		cfg.erase_section_key("hidden", all[i])
	cfg.save(path)


## Whether the player has had a name here, be it "" they left it at.
static func has_name() -> bool:
	return _read().has_section_key("player", "name")


## Whether the name is one made up for the player (MadeName), not typed by them.
static func name_is_made() -> bool:
	return bool(_read().get_value("player", "name_made", false))


## The name in the text of another device's such file (SavesFile), "" for none.
static func name_in(text: String) -> String:
	var cfg := ConfigFile.new()
	return str(cfg.get_value("player", "name", "")).left(NAME_MAX) if text != "" and cfg.parse(text) == OK else ""


## The looks in the text of another device's such file (SavesFile), {} for none.
static func looks_in(text: String) -> Dictionary:
	var cfg := ConfigFile.new()
	var v: Variant = cfg.get_value("player", "looks", {}) if text != "" and cfg.parse(text) == OK else {}
	return v if v is Dictionary else {}


static func set_player_name(name: String, made := false) -> void:
	var cfg := _read()
	cfg.set_value("player", "name_made", made)
	cfg.set_value("player", "name", name)
	cfg.save(path)


## Seconds the player has been in the worlds of others by now, `more` of them since the last time (CodeReminder).
static func time_on_servers(more := 0.0) -> float:
	var cfg := _read()
	var all := float(cfg.get_value("player", "on_servers", 0.0)) + more
	if more > 0.0:
		cfg.set_value("player", "on_servers", all)
		cfg.save(path)
	return all


## Whether the player knows of the code of their character, for they opened its window (SaveCharacter) or were reminded of it
## (CodeReminder): from `now` on.
static func knows_code(now := false) -> bool:
	var cfg := _read()
	var knows: bool = cfg.get_value("player", "knows_code", false) == true
	if now and not knows:
		cfg.set_value("player", "knows_code", true)
		cfg.save(path)
	return knows or now


## The looks of the character who plays, picked in «Персонаж» (Looks), {} before the first: a new
## character takes them (a character met again keeps its own, saved with the world).
static func player_looks() -> Dictionary:
	var v: Variant = _read().get_value("player", "looks", {})
	return v if v is Dictionary else {}


static func set_player_looks(looks: Dictionary) -> void:
	var cfg := _read()
	cfg.set_value("player", "looks", looks)
	cfg.save(path)


## The address `text` as the socket takes it: spaces and line ends gone, `https://` read as `wss://`
## and `http://` as `ws://`, none at all as `wss://` for a name (a tunnel's) and `ws://`
## for numbers or `localhost` (the home network); `ws://` without a port gets the
## server's port by default (Protocol.PORT). A slash at the end goes. "" stays "".
static func normalize(text: String) -> String:
	var t := ""
	for c in text.left(ADDRESS_MOST):
		if c.unicode_at(0) > 32:
			t += c
	if t == "":
		return ""
	var lower := t.to_lower()
	if lower.begins_with("https://"):
		t = "wss://" + t.substr(8)
	elif lower.begins_with("http://"):
		t = "ws://" + t.substr(7)
	elif not lower.begins_with("ws://") and not lower.begins_with("wss://"):
		var host := t.get_slice("/", 0).get_slice(":", 0)
		var home := host == "localhost" or host.replace(".", "").is_valid_int()
		t = ("ws://" if home else "wss://") + t
	while t.ends_with("/"):
		t = t.left(-1)
	if t.begins_with("ws://"):
		var host_port := t.substr(5).get_slice("/", 0)
		if not ":" in host_port:
			t = "ws://" + host_port + ":%d" % Protocol.PORT + t.substr(5 + host_port.length())
	return t


## What is wrong with the address `url` (normalized), "" when nothing: no host, or a
## page served over https (`secure`, the browser) asked for `ws://`, which the browser
## does not allow but at the device itself.
static func problem(url: String, secure: bool) -> String:
	var host := url.get_slice("://", 1).get_slice("/", 0).get_slice(":", 0)
	if not "://" in url or host == "":
		return "[enter_the_server_address]"
	if secure and url.begins_with("ws://") and host != "localhost" and host != "127.0.0.1":
		return "[from_a_browser_only_wss]"
	return ""
