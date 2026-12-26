extends "res://src/server/server_mods.gd"
## The server over the network, part 5 (see server.gd): the host's commands, the chat and the
## server's bots.

const Cheats := preload("res://src/server/cheats.gd")

## Deaths the command `kills` prints at most.
const KILLS_SHOWN := 20


## Does the host's command `line` (who, say, kick, stop, help) for one of `role` (the
## terminal's by default; a player's by role_of, looked at anew each time); the words to
## print. A command the role may not give is refused as an unknown one is not done.
func command(line: String, role := ROLE_CONSOLE) -> String:
	# "/give …" as in a chat, or "give …".
	var parts := line.strip_edges().trim_prefix("/").split(" ", false, 1)
	if parts.is_empty():
		return ""
	var rest := parts[1].strip_edges() if parts.size() > 1 else ""
	var no := refusal(parts[0], rest, role)
	if no != "":
		return no
	match parts[0]:
		"who":
			var out: Array[String] = ["Players online: %d of %d" % [online(), config.max_players]]
			for a: Account in players():
				var at: Vector3 = a.link.who.position / WorldData.CELL
				out.append("  %s (%d)%s: %d, %d, %d" % [a.name, a.id, "" if a.peer != null else ", offline",
					floori(at.x), floori(at.y), floori(at.z)])
			if store != null and store.failed > 0:
				out.append("Saves failed: %d of %d (see the log)" % [store.failed, store.saves])
			return "\n".join(out)
		"say":
			if rest == "":
				return "say <words for everyone>"
			for key in accounts:
				accounts[key].link.hear(0, "[server_name]", rest)
			return "said: " + rest
		"motd":
			return _motd(rest)
		"kick":
			var a := _find(rest)
			if a == null:
				return "no such player: " + rest
			kick(a, "[the_host_disconnected_you]", CLOSE_KICKED, "[the_host_disconnected_s]")
			return "kicked: " + a.name
		"stop":
			stop()
			return "the server is stopping"
		"give":
			return _give(rest)
		"tp":
			return _tp(rest)
		"ban":
			return _ban(rest)
		"unban":
			return _unban(rest)
		"bans":
			return "banned: " + (", ".join(_banned()) if not _banned().is_empty() else "nobody")
		"whitelist":
			return _whitelist(rest)
		"op":
			var a := _find(rest)
			if a == null:
				return "op <who> gives commands in the chat; no such player: " + rest
			access.hosts[a.key] = a.name
			_save_access()
			flag(a, "role", "made a host (op)", 1)
			a.link.hear(0, "", "[you_are_a_server_host]")
			return "host: " + a.name
		"deop":
			var low := rest.to_lower()
			for key in access.hosts.keys():
				if str(access.hosts[key]).to_lower() == low or str(key) == rest:
					access.hosts.erase(key)
					_save_access()
					flag(accounts.get(key), "role", "no longer a host (deop): " + rest, 1)
					return "no longer a host: " + rest
			return "not a host: " + rest
		"owner":
			return _owner(rest)
		"author":
			var who := _find(rest)
			if who == null:
				return "author <who> lets a player put their own mods on the server from the editor; no such player: " + rest
			access.authors[who.key] = who.name
			_save_access()
			flag(who, "role", "made an author (author)", 1)
			who.link.hear(0, "", "[you_may_put_your_mods]")
			return "author: " + who.name
		"unauthor":
			var low_name := rest.to_lower()
			for key in access.authors.keys():
				if str(access.authors[key]).to_lower() == low_name or str(key) == rest:
					access.authors.erase(key)
					_save_access()
					var gone: Account = accounts.get(key)
					flag(gone, "role", "no longer an author (unauthor): " + rest, 1)
					if gone != null:
						gone.link.hear(0, "", "[you_may_no_longer_put]")
					return "no longer an author: " + rest
			return "not an author: " + rest
		"cheats":
			return _cheats(rest)
		"authors":
			var listed: Array = access.owners.values().map(func(n) -> String: return "%s (owner)" % n) + access.authors.values()
			return "authors: " + (", ".join(listed) if not listed.is_empty() else "the owner only")
		"hosts":
			var names: Array = access.owners.values().map(func(n) -> String: return "%s (owner)" % n) + access.hosts.values()
			return "hosts: " + (", ".join(names) if not names.is_empty() else "the terminal only")
		"security":
			var shown: Array = security_log.slice(-20)
			if rest != "":
				shown = security_log.filter(func(e: Dictionary) -> bool: return e.what == rest or e.name == rest).slice(-20)
			var out: Array[String] = ["security log: %d entries" % security_log.size()]
			for e: Dictionary in shown:
				out.append("  %s" % _security_line(e))
			return "\n".join(out)
		"kills":
			return _kills(rest)
		"stats":
			return _stats(rest)
		"reload":
			return reload_mods()
		"test":
			if not test_command.is_valid():
				return "[test_does_not_work_here]"
			return test_command.call(rest, role)
		"load":
			return "\n".join(load_words.call()) if load_words.is_valid() else ""
		"backup":
			if backups == null:
				return "the world is not saved: it has no copies"
			return "the world is being copied; the log says when it is done" if backups.ask() else "a copy is being made already"
		"backups":
			return "\n".join(backups.words()) if backups != null else "the world is not saved: it has no copies"
		"restore":
			return _restore(rest)
		"help", "?":
			return "\n".join(["who: who is in the world; say <words>: tell everyone; kick <who>: put out; stop: stop the server",
				"motd: the message of the day everyone sees who comes in; motd <text>: write it (\\n a new line); motd -: none",
				"give <who> <item> [count]: give; tp <who> <x> <y> <z> | <to whom>: move (cells)",
				"ban <who or name>, unban <name>, bans: blocking; whitelist on|off|add <name>|remove <name>: let in only the listed",
				"op <who>, deop <name>, hosts: who may give commands in the chat with «/» (op, deop, stop: the owner)",
				"owner <who>: hand the owner's role over to a player here; owner: who has it (the owner)",
				"author <who>, unauthor <name>, authors: who may put their own mods on the server from the editor (author, unauthor: the owner)",
				"cheats off|host|listed|all, cheats add <who>, cheats remove <name>: who may use the switches of «Testing» here (the owner)",
				"security [kind or name]: what looked suspicious",
				"kills [who]: who killed whom, with what, where and how many times in a row; stats [who]: each player's numbers in fights",
				"load: how the server keeps up: the share of its time it works and at what, its longest tick, pings, traffic, memory",
				"backup: copy the world now; backups: the copies there are; restore <number>: put the world back to one, everyone comes in again (the owner)",
				"reload: read the mods' data from disk again (hot reload: numbers, animals, recipes; the world's cells stay)",
				"test bot+|bot-: bots; test worlds, test world <name>, test new [seed], test new test: another world for the server",
				"<who>: a player's name or number (who)"])
	return ""

## Player `key` said `text`: a command for a host (answered to them), else a line heard
## by everyone within CHAT_RANGE, the speaker too.
func _on_chat(text: String, key: String) -> void:
	var a: Account = accounts.get(key)
	if a == null:
		return
	if text.begins_with("/"):
		var role := role_of(key)
		var parts := text.trim_prefix("/").split(" ", false, 1)
		if role < ROLE_HOST and refusal(parts[0] if not parts.is_empty() else "", parts[1] if parts.size() > 1 else "", role) != "":
			flag(a, "command", "command without the right: " + text.left(40), 1)
			a.link.hear(0, "", "[commands_with_are_for_the]")
			return
		_say("%s (%d): %s" % [a.name, a.id, text])
		for line in command(text, role).split("\n"):
			a.link.hear(0, "", line)
		return
	_say("%s (%d): %s" % [a.name, a.id, text])
	var at: Vector3 = a.link.who.position
	for k in accounts:
		var b: Account = accounts[k]
		if b.link.who.position.distance_to(at) <= CHAT_RANGE:
			b.link.hear(a.id, a.name, text)

## Player `key` said `text` to their team: heard by its members in the world, wherever
## they are.
func _on_team_chat(text: String, key: String) -> void:
	var a: Account = accounts.get(key)
	if a == null:
		return
	_say("%s (%d) to the team: %s" % [a.name, a.id, text])
	for k in accounts:
		var b: Account = accounts[k]
		if session.teams.together(a.id, b.id):
			b.link.hear(a.id, a.name, text, true)

## "restore <number or name>": the world goes back to a copy of its own.
func _restore(rest: String) -> String:
	if backups == null or not go_back.is_valid():
		return "the world is not saved: it has no copies"
	var name := backups.find(rest)
	if name == "":
		return "\n".join(backups.words())
	var why: String = go_back.call(name)
	return why if why != "" else "the world goes back to its copy %s" % name

## "motd [text]": the message of the day (Config.motd): shown, written anew («\n» a new line) or, by «-», taken
## away; the settings file keeps it, the players here are told (flush).
func _motd(rest: String) -> String:
	if rest != "":
		config.motd = "" if rest == "-" else Motd.typed(rest)
		if keep_setting.is_valid() and not keep_setting.call("motd"):
			return "the message holds until the server stops: its settings file could not be written"
	return "message of the day: " + config.motd if config.motd != "" else "no message of the day; motd <text> writes one"

## "kills [who]": the last KILLS_SHOWN deaths of players by players (FightLog), the newest last, of one player with a
## name or a number.
func _kills(rest: String) -> String:
	var id := _fighter(rest)
	if id < 0:
		return "no such player in the journal: " + rest
	var shown: Array = session.fight_log.deaths_of(id, KILLS_SHOWN)
	shown.reverse()
	var out: Array[String] = ["killed by players: %d deaths kept" % session.fight_log.deaths.size()]
	for d: Dictionary in shown:
		var with := "bare hands" if d.item == "" else str(d.item)
		if d.cause != "":
			with += ", died of %s in the fight" % d.cause
		out.append("  %s  %s (%d) killed %s (%d) with %s at %d, %d%s%s" % [_when(d.at), d.who, d.by, d.whom, d.to, with, d.x, d.z,
			", land of " + d.land if d.land != "" else "",
			": %d in a row in %d min" % [d.n, maxi(1, int((d.at - d.from) / 60.0))] if d.n > 1 else ""])
	return "\n".join(out)

## "stats [who]": a line of numbers in fights for each player known (FightLog.counts), who killed most first.
func _stats(rest: String) -> String:
	var id := _fighter(rest)
	if id < 0:
		return "no such player in the journal: " + rest
	var kept = session.fight_log
	var ids: Array = [id] if id > 0 else kept.counts.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return kept.counts[a].killed > kept.counts[b].killed)
	var out: Array[String] = ["players in fights: %d; the numbers hint where to look and prove nothing" % ids.size()]
	for i: int in ids:
		var c: Dictionary = kept.counts[i]
		var aim: float = kept.hit_share(i)
		out.append("  %s (%d): killed %d, died %d, hit %d of %d%s; refused %d steps, %d requests too fast; %.1f%% of the server's time in %.1f h" % [
			c.name, i, c.killed, c.died, c.hit, c.hit + c.missed, " (%d%%)" % roundi(aim * 100.0) if aim >= 0.0 else "",
			c.steps, c.pace, kept.work_share(i) * 100.0, c.time / 3600.0])
	return "\n".join(out)

## The number of the player named `rest` (a number or a name) in the journal of fights: 0 for "", -1 for none.
func _fighter(rest: String) -> int:
	if rest == "":
		return 0
	var known: Dictionary = session.fight_log.counts
	if rest.is_valid_int() and known.has(int(rest)):
		return int(rest)
	for id: int in known:
		if str(known[id].name).to_lower() == rest.to_lower():
			return id
	return -1

## Unix second `at` on this computer's clock: "2026-12-22 14:32".
static func _when(at: int) -> String:
	return Time.get_datetime_string_from_unix_time(at + int(Time.get_time_zone_from_system().bias) * 60, true).left(16)

## "give <who> <item> [count]": into the player's bag (an item by its id, the
## end of its id or its name).
func _give(rest: String) -> String:
	var args := rest.split(" ", false)
	if args.size() < 2:
		return "give <who> <item> [count]"
	var a := _find(args[0])
	if a == null:
		return "no such player: " + args[0]
	var n := clampi(int(args[2]), 1, 999) if args.size() > 2 and args[2].is_valid_int() else 1
	var id := _item(args[1])
	if id == "":
		return "no such item: " + args[1]
	var got: int = a.link.who.give(id, n)
	flag(a, "give", "given by command: %d × %s" % [got, id], 0)
	return "given %s: %d × %s" % [a.name, got, Items.title(id)]

## "tp <кто> <x> <y> <z>" (cells) or "tp <кто> <к кому>".
func _tp(rest: String) -> String:
	var args := rest.split(" ", false)
	if args.size() != 2 and args.size() != 4:
		return "tp <who> <x> <y> <z> | tp <who> <to whom>"
	var a := _find(args[0])
	if a == null:
		return "no such player: " + args[0]
	var to: Vector3
	if args.size() == 2:
		var b := _find(args[1])
		if b == null:
			return "no such player: " + args[1]
		to = b.link.who.position
	else:
		for k in range(1, 4):
			if not args[k].is_valid_int():
				return "cells are whole numbers: " + rest
		to = (Vector3(int(args[1]), int(args[2]), int(args[3])) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL
	# No farther than the playtest's teleport goes (Cheats.MOST_FAR: a typo would make
	# the world there, 2026-11-27 audit NET-20).
	to = to.clamp(-Vector3.ONE * Cheats.MOST_FAR, Vector3.ONE * Cheats.MOST_FAR)
	a.link.who.teleport(to)
	var c := (to / WorldData.CELL).floor()
	return "%s moved to %d, %d, %d" % [a.name, c.x, c.y, c.z]

## "ban <who or name>": a player here is put out and their key blocked; a name not
## here is blocked by the name.
func _ban(rest: String) -> String:
	if rest == "":
		return "ban <who or name>"
	var a := _find(rest)
	var name := a.name if a != null else rest
	if not access.banned_names.has(name.to_lower()):
		access.banned_names.append(name.to_lower())
	if a != null:
		access.banned_keys[a.key] = a.name
		kick(a, "[the_host_banned_you]", CLOSE_KICKED, "[the_host_banned_s]")
	_save_access()
	_say("%s banned" % name)
	return "banned: " + name

## "unban <имя>": the name and the keys that came with it.
func _unban(rest: String) -> String:
	var low := rest.to_lower()
	var was: bool = access.banned_names.has(low)
	access.banned_names.erase(low)
	for key in access.banned_keys.keys():
		if str(access.banned_keys[key]).to_lower() == low:
			access.banned_keys.erase(key)
			was = true
	if not was:
		return "not banned: " + rest
	_save_access()
	return "unbanned: " + rest

func _banned() -> Array:
	var out: Array = access.banned_names.duplicate()
	for key in access.banned_keys:
		var n := str(access.banned_keys[key]).to_lower()
		if not out.has(n):
			out.append(n)
	return out

## "whitelist on|off|add <name>|remove <name>": only the names on the list come in while
## it is on; turning it on puts those here on it.
func _whitelist(rest: String) -> String:
	var args := rest.split(" ", false, 1)
	var what := args[0] if not args.is_empty() else ""
	var name := args[1].strip_edges().to_lower() if args.size() > 1 else ""
	match what:
		"on":
			access.listed_only = true
			for a: Account in players():
				if not access.listed.has(a.name.to_lower()):
					access.listed.append(a.name.to_lower())
				access.listed_keys[a.name.to_lower()] = a.key
		"off":
			access.listed_only = false
		"add":
			if name == "":
				return "whitelist add <name>"
			if not access.listed.has(name):
				access.listed.append(name)
		"remove":
			access.listed.erase(name)
			access.listed_keys.erase(name)
		"":
			pass
		_:
			return "whitelist on|off|add <name>|remove <name>"
	_save_access()
	return "listed only: %s; on the list: %s" % ["yes" if access.listed_only else "no",
		", ".join(access.listed) if not access.listed.is_empty() else "nobody"]

## "owner <who>": the owner's role goes to a player who is here (give_server); "owner": who has it.
func _owner(rest: String) -> String:
	var a := _find(rest) if rest != "" else null
	if rest != "" and (a == null or a.bot):
		return "owner <who> hands the owner's role over to a player here; no such player: " + rest
	if a != null and access.owners.keys() != [a.key]:
		give_server(a)
	return "owner: " + (", ".join(access.owners.values()) if not access.owners.is_empty() else "the terminal only")

## "cheats off|host|listed|all": who may use the switches of «Тестирование» here (may_cheat),
## kept in the settings file too (keep_setting); "cheats add <who>" and "cheats remove <name>":
## the players of «listed», kept with the world; nothing: who may now.
func _cheats(rest: String) -> String:
	var args := rest.split(" ", false, 1)
	var what := args[0] if not args.is_empty() else ""
	var name := args[1].strip_edges() if args.size() > 1 else ""
	if what in Config.CHEATS:
		config.cheats = what
		if keep_setting.is_valid():
			keep_setting.call("cheats")
		flag(null, "role", "cheats: " + what, 1)
	elif what == "add":
		var a := _find(name)
		if a == null or a.bot:
			return "cheats add <who> lets a player here cheat while cheats are «listed»; no such player: " + name
		access.cheaters[a.key] = a.name
		_save_access()
		flag(a, "role", "may cheat (cheats add)", 1)
	elif what == "remove":
		# One here (their name or number), else those who had the name.
		var here := _find(name)
		var gone: Array = [here.key] if here != null and access.cheaters.has(here.key) \
			else access.cheaters.keys().filter(func(h) -> bool: return str(access.cheaters[h]).to_lower() == name.to_lower())
		if gone.is_empty():
			return "not among those who may cheat: " + name
		for h: String in gone:
			flag(accounts.get(h), "role", "may no longer cheat (cheats remove): %s" % access.cheaters[h], 1)
			access.cheaters.erase(h)
		_save_access()
	elif what != "":
		return "cheats off|host|listed|all|add <who>|remove <name>"
	return "cheats: %s; chosen players: %s" % [config.cheats,
		", ".join(access.cheaters.values()) if not access.cheaters.is_empty() else "nobody"]

## Tells each player whether they may cheat here (Protocol.CHEATS_MAY) when they come in and
## when it changed since: a word in the chat too. One who may no more has their own switches
## put back; once nobody may, so has the world.
func _tell_cheats() -> void:
	if config.cheats != _cheats_was:
		if config.cheats == "off" and _cheats_was != "" and session != null:
			Cheats.put_world_back(session, config.rules, config.day_speed())
		_cheats_was = config.cheats
	var day := config.day_speed()
	for key in accounts:
		var a: Account = accounts[key]
		var now := [may_cheat(key), config.cheats, day]
		if a.bot or now == a.cheats_told:
			continue
		var could: bool = not a.cheats_told.is_empty() and a.cheats_told[0]
		a.cheats_told = now
		a.link.may_cheat(now)
		if now[0] and not could:
			a.link.hear(0, "", "[you_may_cheat_here]")
		elif could and not now[0]:
			Cheats.put_back(a.link.who)
			a.link.hear(0, "", "[you_may_no_longer_cheat]")

## A player played by the server itself, named `name` (ServerBot, TestCommands: where no
## process of the game can be started, on a phone): an account with no connection that
## comes in at the spawn with a new bag, its requests done as a player's (paced). Its
## events are not kept (flush); remove_bot takes it out of the world.
func add_bot(name: String) -> Account:
	var a := Account.new()
	a.id = next_id
	next_id += 1
	a.key = BOT_KEY + str(a.id)
	a.name = Protocol.clean_text(name, NAME_MAX)
	a.bot = true
	a.link = PlayerLink.new(session)
	a.link.who.id = a.id
	a.link.who.player_name = a.name
	a.link.requests.paced = true
	a.link.requests.chatted.connect(_on_chat.bind(a.key))
	a.link.requests.team_chatted.connect(_on_team_chat.bind(a.key))
	# Bots look each their own, so a crowd of them is told apart.
	a.link.who.looks = Looks.random(RandomNumberGenerator.new())
	a.link.who.start_bag()
	a.link.who.teleport(world_info.spawn)
	a.link.who.find_home(session.placed, world_info.spawn)
	session.teams.seen(a.id, a.name)
	accounts[a.key] = a
	if not wild:
		wild = true
		session.start_wildlife(int(world_info.seed))
	_say("%s (%d): a bot of the server joins" % [a.name, a.id])
	_note(a.id, "[s_joined_the_server_for]", [a.name])
	return a

## Takes bot `a` (add_bot) out of the world.
func remove_bot(a: Account) -> void:
	if a != null and a.bot:
		_forget(a, "[s_left_the_server]")
