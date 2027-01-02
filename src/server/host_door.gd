extends RefCounted
## What a server of its own answers the game of this computer at the door of its world (Door, WorldHold; 2ю item 5): how it
## stands, for the window «Сервер работает» (ApartServer), and what that window asks it to do: a command of the host's,
## other settings, by which keys the player of this computer goes and which of the players they are, the hands and the bars
## of their own character, which the game alone knows. Whoever has the door's word is the one whose computer it is: there are no roles here. `node` is ServerMain.

const Door := preload("res://src/shared/world/door.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Config := preload("res://src/server/config.gd")

var node
## What the game alone keeps of the host's own character, as it told last (OwnPlayer; ServerStore.own_parts).
var _own_parts := {}


func _init(main) -> void:
	node = main


## Answers `asked` (Door.answer); {} for what cannot be done or is not known here.
func answer(asked: Dictionary) -> Dictionary:
	if node.server == null:
		return {}
	match asked.get("ask"):
		Door.LOOK:
			return _look(asked.get("all") == true, asked.get("stamp"))
		Door.RUN:
			if not asked.get("line") is String:
				return {}
			node.say("> " + asked.line)
			for out: String in node.command(asked.line).split("\n", false):
				node.say(out)
		Door.SET:
			if not asked.get("values") is Dictionary:
				return {}
			node.apply_settings(asked.values)
		Door.KEYS:
			var keys: Variant = asked.get("keys")
			if not keys is Array or keys.is_empty() or not keys.all(func(k: Variant) -> bool: return k is String):
				return {}
			node.know_owner(keys, Config.others_in(asked.get("others")))
			return {"done": true, "own": _own_key()}
		Door.HOST:
			if not asked.get("id") is int:
				return {}
			node.server.make_host(asked.id)
		Door.OWN:
			if not asked.get("parts") is Dictionary or node.saves == null:
				return {}
			_own_parts = asked.parts
			node.saves.own_parts = func() -> Dictionary: return _own_parts
		_:
			return {}
	return {"done": true}


## Which player the world's own character is of (OwnPlayer), "" for one not known.
func _own_key() -> String:
	return str(node.saves.own.get("key", "")) if node.saves != null else ""


## How the server stands: in short, for the menu, or with `all` its window shows. The journal of the fights only when it is
## another than that of `stamp`, which the game has.
func _look(all: bool, stamp: Variant) -> Dictionary:
	var server = node.server
	var config = node.config
	var out := {"title": config.title, "world": node.store.dir, "seed": node.seed_value, "mods": node.mods,
		"build": Protocol.build_version(), "code": Protocol.code_version(), "merged": Protocol.build_merged(),
		"protocol": Protocol.VERSION, "port": config.port, "bind": config.bind, "password": config.password,
		"saved": node.saves != null, "own": _own_key(), "online": server.online(),
		"max_players": config.max_players, "up": (Time.get_ticks_msec() - node.started_ms) / 1000.0, "waits": node.runner.waiting,
		"stopping": server.stopping}
	if not all:
		return out
	out.settings = config.shown()
	# As they work now: «Тестирование» may have switched some of them otherwise (Cheats).
	out.rules = node.session.rules.to_dict()
	out.players = server.players().map(func(a) -> Dictionary:
		return {"id": a.id, "name": a.name, "key": a.key, "here": a.peer != null, "bot": a.bot, "host": server.is_host(a.key)})
	out.access = server.access
	out.log = node.log_lines
	out.load = node.load_told()
	out.backups = node.backups_told()
	if node.tunnel != null:
		out.tunnel = node.tunnel.told()
	var fights = node.session.fight_log
	out.stamp = fights.stamp
	if stamp != fights.stamp:
		out.fights = [fights.deaths_to_list(), fights.counts_to_dict()]
	return out
