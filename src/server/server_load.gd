extends RefCounted
## How the server keeps up (2п item 5, decision 227; docs/systems/network/server.md «The load»): the share of the time its
## work takes, step by step, its longest ticks and what took them, the bytes to and from the players, their pings, the
## saves, the memory and how much of the world is held. The server's scene tells it of every tick (`note`). Its window shows
## what `told` says (LoadPage; of a server apart from the game by way of HostDoor); the journal gets what `words` says every
## KEPT seconds while somebody is in the world, and a line for a tick longer than SLOW_US with what took it (at most one
## each SLOW_EVERY seconds: the others are counted into the next); the command `load` says `words` too.
##
## The load is the server's own work over the time that went by: at 1 it does nothing else and falls behind. Of a server made
## in the game, which has its ticks in the game's frames, the game's part of a frame is none of it.

const Journal := preload("res://src/shared/log/journal.gd")

## The steps of a tick in the order they are told, as Runner.took_us names them; the last three are of the server's scene:
## what the players asked for, what is sent to them, the save.
const STEPS := ["clock", "players", "things", "wildlife", "storms", "fires", "world", "requests", "sending", "saving"]
## Seconds kept, one by one (the graph of the window), and how many of the last ones what is told as now is taken over.
const KEPT := 300
const NOW := 10
## A tick that comes so many microseconds after the last one, most of them not spent on work, is one after a sleep (a phone's
## game put aside): what is told as now begins anew, or the server would seem to fall behind just as its host looks at it.
const ASLEEP_US := 2000000
## Microseconds of work from which a tick is a long one: the others' places go to a player each 50 ms (Server.PEOPLE_EVERY),
## so a longer one is seen, the world stands still for a moment.
const SLOW_US := 50000
const SLOW_EVERY := 30.0
## Long ticks kept for the window; the parts of one that are told, and the least share of it a part has to be told.
const SLOW_KEPT := 5
const SLOW_PARTS := 3
const SLOW_SHARE := 0.1
## Where Linux and Android say what memory this process holds: by way of the user's folder, as the Android app opens every
## other place through its storage, which knows nothing of this one.
const STATUS := "user://../../../../../../../../../../../../proc/self/status"

## The last seconds, rings of KEPT with `_filled` of them told: the share of each the server worked, its longest tick and the
## longest time from one tick to the next (ms): what else the computer does, or a phone asleep, holds the server up too.
var _shares := PackedFloat32Array()
var _longest := PackedFloat32Array()
var _gaps := PackedFloat32Array()
var _at := 0
var _filled := 0
## The last NOW seconds and the one before them, the newest last: [microseconds, ticks, work by step, bytes sent and got till
## then].
var _seconds: Array[Array] = []
## The second that goes on: when it began, its ticks, the work of each step, its longest tick and time between two (us).
var _since := -1
var _ticks := 0
var _work := {}
var _longest_us := 0
var _gap_us := 0
var _noted_at := -1
## The long ticks, the newest last: {"at" (unix time), "ms", "parts" ([[step, ms], …]), "more" (others soon after it)}; until
## when others are counted into the last.
var slow: Array[Dictionary] = []
var _slow_until := 0
## The message of a player the tick just done spent longest on: its kind and microseconds (Server.slowest).
var slowest := ["", 0]
## The seconds till the journal is told again.
var _log_in := KEPT
## What each player costs, by number: [bytes a second sent, share of the time what they ask and are sent takes], and the
## counts these were taken from last.
var _costs := {}
var _counted := {}


func _init() -> void:
	for ring: PackedFloat32Array in [_shares, _longest, _gaps]:
		ring.resize(KEPT)


## The tick just done, at `at` (us), took `took` (microseconds by step, STEPS); `node` is the server's scene (ServerMain).
func note(took: Dictionary, node, at := Time.get_ticks_usec()) -> void:
	if _since < 0:
		_since = at
		_noted_at = at
	var sum := 0
	for step: String in took:
		sum += took[step]
		_work[step] = _work.get(step, 0) + took[step]
	_ticks += 1
	_longest_us = maxi(_longest_us, sum)
	_gap_us = maxi(_gap_us, at - _noted_at)
	_noted_at = at
	if sum >= SLOW_US:
		_note_slow(sum, took, at)
	if at - _since >= 1000000:
		_end_second(at, node)


func _end_second(at: int, node) -> void:
	var passed := at - _since
	var sum := 0
	for step: String in _work:
		sum += _work[step]
	# A tick longer than a second, or a time the process stood still, is as many of the seconds kept.
	var n := clampi(roundi(passed / 1000000.0), 1, KEPT)
	for i in n:
		_shares[_at] = minf(1.0, float(sum) / passed)
		_longest[_at] = _longest_us / 1000.0
		_gaps[_at] = _gap_us / 1000.0
		_at = (_at + 1) % KEPT
	_filled = mini(KEPT, _filled + n)
	if _gap_us >= ASLEEP_US and sum * 2 < passed:
		_seconds.clear()
	_seconds.append([passed, _ticks, _work, node.server.sent, node.server.got])
	if _seconds.size() > NOW + 1:
		_seconds.pop_front()
	_since = at
	_ticks = 0
	_work = {}
	_longest_us = 0
	_gap_us = 0
	_count_players(node.server, passed)
	if _slow_until > 0 and at >= _slow_until:
		_slow_until = 0
		if slow.back().more > 0:
			Journal.info("server", "slow ticks: %d more within %d s, the longest %s" % [slow.back().more, SLOW_EVERY, _slow_words(slow.back())])
	_log_in = _log_in - n if node.server.online() > 0 else KEPT
	if _log_in <= 0:
		_log_in = KEPT
		for line in words(node):
			Journal.info("server", line)


## What each player on `server` cost since the last call, `passed` microseconds ago.
func _count_players(server, passed: int) -> void:
	var counted := {}
	var costs := {}
	for a in server.players():
		counted[a.id] = [a.sent, a.spent]
		var was: Array = _counted.get(a.id, counted[a.id])
		var fresh := [maxf(0.0, a.sent - was[0]) * 1000000.0 / passed, maxf(0.0, a.spent - was[1]) * 1000000.0 / passed]
		var old: Array = _costs.get(a.id, fresh)
		costs[a.id] = [lerpf(old[0], fresh[0], 1.0 / NOW), lerpf(old[1], fresh[1], 1.0 / NOW)]
	_counted = counted
	_costs = costs


## A tick of `sum` microseconds, `took` by step: the journal has it at once, those that follow soon are counted into it.
func _note_slow(sum: int, took: Dictionary, at: int) -> void:
	var again := at < _slow_until
	if again:
		slow.back().more += 1
		if sum / 1000.0 <= slow.back().ms:
			return
	var parts := took.keys().filter(func(step: String) -> bool: return took[step] >= sum * SLOW_SHARE)
	parts.sort_custom(func(a: String, b: String) -> bool: return took[a] > took[b])
	var tick := {"at": int(Time.get_unix_time_from_system()), "ms": sum / 1000.0, "more": slow.back().more if again else 0,
		"parts": parts.slice(0, SLOW_PARTS).map(func(step: String) -> Array: return [step, took[step] / 1000.0])}
	if slowest[1] >= sum * SLOW_SHARE:
		tick.message = [slowest[0], slowest[1] / 1000.0]
	if again:
		slow[-1] = tick
		return
	_slow_until = at + int(SLOW_EVERY * 1000000.0)
	slow.append(tick)
	if slow.size() > SLOW_KEPT:
		slow.pop_front()
	Journal.info("server", "slow tick: " + _slow_words(tick))


## A long tick in words: «132 ms (wildlife 96, players 20)», with the message that took a part of it: «…; dig 80».
static func _slow_words(tick: Dictionary) -> String:
	var message: String = "; %s %d" % [tick.message[0], roundi(tick.message[1])] if tick.has("message") else ""
	return "%d ms (%s%s)" % [roundi(tick.ms), ", ".join(tick.parts.map(func(p: Array) -> String: return "%s %d" % [p[0], roundi(p[1])])), message]


## How the server stands, for its window: what `now` says; "most" (the share of the busiest of the last KEPT seconds), the
## "longest" tick of them and the longest "gap" (ms); "graph" and "ticks_ms" (the share of each, of 255, and its longest tick,
## ms to 255, the newest last); "slow"; "sent_all" and "got_all" (bytes); "players" ([number, name, ping in ms or -1, bytes a
## second, share], …); "save" (ServerStore.told, {} for a world not saved); "memory" (bytes, -1 where it is not known) with
## "shared" (it is the game's too), or "free" (the computer's); "chunks", "animals" and "things" of the world; "waits".
func told(node) -> Dictionary:
	var out := now()
	var graph := PackedByteArray()
	var ticks_ms := PackedByteArray()
	graph.resize(_filled)
	ticks_ms.resize(_filled)
	for i in _filled:
		var k := posmod(_at - _filled + i, KEPT)
		graph[i] = ceili(_shares[k] * 255.0)
		ticks_ms[i] = mini(255, ceili(_longest[k]))
	out.merge({"graph": graph, "ticks_ms": ticks_ms, "slow": slow, "sent_all": node.server.sent, "got_all": node.server.got,
		"save": node.saves.told() if node.saves != null else {}, "memory": memory(), "shared": node.hosted,
		"waits": node.runner.waiting})
	out.merge(_worst())
	out.merge(held(node.session))
	out.players = node.server.players().map(func(a) -> Array:
		var cost: Array = _costs.get(a.id, [0.0, 0.0])
		return [a.id, a.name, ping_of(a), cost[0], cost[1]])
	if out.memory < 0:
		out.free = int(OS.get_memory_info().get("free", -1))
	return out


## The last NOW seconds: "load", "steps" (step → share of the time), "ticks" a second, "sent" and "got" (bytes a second).
func now() -> Dictionary:
	var out := {"load": 0.0, "ticks": 0.0, "steps": {}, "sent": 0.0, "got": 0.0}
	# The bytes are counts: of the seconds after the first.
	if _seconds.size() < 2:
		return out
	var passed := 0
	for s: Array in _seconds.slice(1):
		passed += s[0]
		out.ticks += s[1]
		for step: String in s[2]:
			out.steps[step] = out.steps.get(step, 0.0) + s[2][step]
	for step: String in out.steps:
		out.steps[step] /= passed
		out.load += out.steps[step]
	out.ticks *= 1000000.0 / passed
	out.sent = (_seconds.back()[3] - _seconds[0][3]) * 1000000.0 / passed
	out.got = (_seconds.back()[4] - _seconds[0][4]) * 1000000.0 / passed
	return out


func _worst() -> Dictionary:
	var out := {"most": 0.0, "longest": 0.0, "gap": 0.0}
	for i in KEPT:
		out.most = maxf(out.most, _shares[i])
		out.longest = maxf(out.longest, _longest[i])
		out.gap = maxf(out.gap, _gaps[i])
	return out


## The ping of account `a` as its game measured it last (Requests.ping), ms; -1 while it has not, for a bot and for one whose
## connection is lost.
static func ping_of(a) -> int:
	return roundi(a.link.requests.ping * 1000.0) if a.peer != null and a.link.requests.ping >= 0.0 else -1


## What is held of the world of `session` (or of a game, which has the same parts): chunks, animals, things set down, of them
## the homes the beasts laid themselves.
static func held(session) -> Dictionary:
	return {"chunks": session.world.chunks.size(), "animals": session.wildlife.animals.size(), "things": session.placed.things.size(),
		"homes": session.placed.lairs.size()}


## The bytes of memory this process holds, -1 where the system does not say (Windows).
static func memory() -> int:
	var f := FileAccess.open(STATUS, FileAccess.READ)
	while f != null and not f.eof_reached():
		var line := f.get_line()
		if line.begins_with("VmRSS:"):
			return line.to_int() * 1024
	return -1


## How the server keeps up, in words for the journal and for the command `load`: the last KEPT seconds, then what it is
## busy with now, then the rest.
func words(node) -> PackedStringArray:
	var t := now()
	var worst := _worst()
	var average := 0.0
	for share in _shares:
		average += share / maxi(1, _filled)
	var pings: Array = node.server.players().map(ping_of).filter(func(ms: int) -> bool: return ms >= 0)
	var bytes := memory()
	var world := held(node.session)
	return PackedStringArray([
		"load: %.1f%% now, %.1f%% on average and %.1f%% at most in %d s; %d ticks a second, the longest %d ms, the longest wait for one %d ms; players %d" % [
			100.0 * t.load, 100.0 * average, 100.0 * worst.most, _filled, roundi(t.ticks), roundi(worst.longest), roundi(worst.gap),
			node.server.online()],
		"load by step now: " + ", ".join(STEPS.map(func(step: String) -> String: return "%s %.1f%%" % [step, 100.0 * t.steps.get(step, 0.0)])),
		"load besides: ping %s, sent %.1f KB/s, got %.1f KB/s, memory %s, chunks %d, animals %d, things %d, of them homes of beasts %d%s" % [
			"%d to %d ms" % [pings.min(), pings.max()] if not pings.is_empty() else "not known", t.sent / 1024.0, t.got / 1024.0,
			"%d MB" % (bytes >> 20) if bytes >= 0 else "not known", world.chunks, world.animals, world.things, world.homes,
			", saves %d, the last %d ms" % [node.saves.saves, node.saves.took_ms] if node.saves != null else ""]
			# What the game itself has asked for, known only to a build with the engine's checks.
			+ (", held by the game %d MB" % (OS.get_static_memory_usage() >> 20) if OS.get_static_memory_usage() > 0 else "")])
