extends RefCounted
## The fights of players told to the server's host (plan/design/territory-pvp.md, «Журнал боёв»; decisions 243, 244):
## who killed whom, with what, where and how many times in a row (`deaths`, the last KEPT), and a line of numbers for
## each player (`counts`): how many they killed and how often they died of a player, the blows and shots that met a player
## and those that missed (Fights.hit, Fights.missed), what the server refused them (steps, requests that came too fast)
## and how much of its time their requests took (the server's `note`). The numbers hint where to look and prove nothing:
## nothing is done to anyone by them. One who dies of something else (a fall, a fire, water) within a fight's tag
## (Fights.tag_time) of a player's blow died of that player. A duel is not here: nobody dies of one. Only the host sees any
## of it: the tab «Бои» of the server's window (FightsPage) and the commands `kills` and `stats`. Kept with a server's
## world as two of its parts (Session.SERVER_PARTS): the deaths change seldom, the counts at every save.

const WorldData := preload("res://src/shared/world/world_data.gd")

## The most deaths kept, and players whose counts are (those seen last).
const KEPT := 200
const PLAYERS := 200
## A death goes on the row of the last one of the same two when it comes within this many seconds of it.
const ROW_TIME := 24 * 3600
## What is counted of a player: whole numbers, then seconds.
const COUNTS := ["killed", "died", "hit", "missed", "steps", "pace"]
const SECONDS := ["work", "time"]

## The fights (Fights) and the land (Territory).
var fights
var territory
## The deaths, the newest last: {"at" (unix seconds), "by" and "who" (the killer's number and name), "to" and "whom" (the
## one who died), "item" (the weapon's id, "" a bare hand), "cause" (what they died of when not of the blow itself, "" else;
## Vitals.hurt_by), "x", "z" (cells), "land" (whose, "" nobody's), "n" (how many in a row), "from" (when the row began)}.
var deaths: Array = []
## Player's number -> {"name", "seen" (unix seconds), COUNTS, SECONDS}.
var counts := {}
## Changes with every death and count, so a window knows when to look again.
var stamp := 0
## Player's number -> the last blow they took: [who hit them, that one's name, the weapon's id, the seconds they had
## played then (Fights.played)].
var _blows := {}


## Listens to `f` (Fights) over the land of `t` (Territory).
func watch(f, t) -> void:
	fights = f
	territory = t
	fights.hit.connect(_on_hit)
	fights.missed.connect(_on_missed)


func _on_hit(by, to, _damage: float, item: String) -> void:
	note(_id(by), _name(by), "hit", 1)
	_blows[_id(to)] = [_id(by), _name(by), item, _played(_id(to))]


func _on_missed(by) -> void:
	note(_id(by), _name(by), "missed", 1)


## `who` died now (Session.step_players): the last who hit them killed them, if that was not longer ago than a fight lasts.
func fell(who, now := unix()) -> void:
	var id := _id(who)
	var blow: Array = _blows.get(id, [])
	_blows.erase(id)
	if blow.is_empty() or _played(id) - float(blow[3]) > fights.tag_time():
		return
	var cause := str(who.death.get("cause", ""))
	var cell := Vector3i((who.position / WorldData.CELL).floor())
	var row := _row(blow[0], id, now)
	deaths.append({"at": now, "by": blow[0], "who": blow[1], "to": id, "whom": _name(who), "item": blow[2],
		"cause": "" if cause.begins_with("player:") else cause, "x": cell.x, "z": cell.z,
		"land": territory.title_of(territory.claim_at(cell)) if territory != null else "", "n": row[0], "from": row[1]})
	if deaths.size() > KEPT:
		deaths = deaths.slice(-KEPT)
	note(blow[0], blow[1], "killed", 1)
	note(id, _name(who), "died", 1)


## The row a death of player `to` by player `by` at `now` goes on: [how many it is, when the row began]. It breaks when
## `to` killed `by` since, when another player killed `to`, or after ROW_TIME.
func _row(by: int, to: int, now: int) -> Array:
	for i in range(deaths.size() - 1, -1, -1):
		var d: Dictionary = deaths[i]
		if d.by == to and d.to == by:
			break
		if d.to == to:
			if d.by == by and now - int(d.at) <= ROW_TIME:
				return [int(d.n) + 1, d.from]
			break
	return [1, now]


## Adds `n` to what player `id`, now named `name`, has of `what` (COUNTS, SECONDS).
func note(id: int, name: String, what: String, n: float) -> void:
	if id == 0:
		return
	var c: Dictionary = counts.get(id, {})
	if c.is_empty():
		for k: String in COUNTS:
			c[k] = 0
		for k: String in SECONDS:
			c[k] = 0.0
		counts[id] = c
	c.name = name
	c.seen = unix()
	c[what] += int(n) if what in COUNTS else n
	stamp += 1
	if counts.size() > PLAYERS:
		var ids := counts.keys()
		ids.sort_custom(func(a: int, b: int) -> bool: return counts[a].seen < counts[b].seen)
		counts.erase(ids[0])


## The share of player `id`'s blows and shots at players that met one, 0..1; -1 with none.
func hit_share(id: int) -> float:
	var c: Dictionary = counts.get(id, {})
	var all := int(c.get("hit", 0)) + int(c.get("missed", 0))
	return float(c.hit) / all if all > 0 else -1.0


## The share of the server's time player `id`'s requests took while they were in the world, 0..1.
func work_share(id: int) -> float:
	var c: Dictionary = counts.get(id, {})
	return clampf(float(c.get("work", 0.0)) / maxf(1.0, float(c.get("time", 0.0))), 0.0, 1.0)


## The deaths player `id` had a part in (all with 0), the newest first, at most `most`.
func deaths_of(id := 0, most := KEPT) -> Array:
	var out := []
	for i in range(deaths.size() - 1, -1, -1):
		if out.size() >= most:
			break
		if id == 0 or deaths[i].by == id or deaths[i].to == id:
			out.append(deaths[i])
	return out


func deaths_to_list() -> Array:
	return deaths.map(func(d: Dictionary) -> Dictionary: return d.duplicate())


func counts_to_dict() -> Dictionary:
	var out := {}
	for id: int in counts:
		var c: Dictionary = counts[id].duplicate()
		for k: String in SECONDS:
			c[k] = snappedf(c[k], 0.001)
		out[str(id)] = c
	return out


## Takes what a save holds (deaths_to_list, counts_to_dict); what does not fit is left out.
func from_saved(list: Variant, numbers: Variant) -> void:
	deaths.clear()
	counts.clear()
	_blows.clear()
	if list is Array:
		for d: Variant in list.slice(-KEPT):
			if d is Dictionary and d.has_all(["at", "by", "who", "to", "whom", "item", "cause", "x", "z", "land", "n", "from"]):
				var e := {}
				for k: String in ["at", "by", "to", "x", "z", "n", "from"]:
					e[k] = int(d[k])
				for k: String in ["who", "whom", "item", "cause", "land"]:
					e[k] = str(d[k])
				deaths.append(e)
	if numbers is Dictionary:
		for id: Variant in numbers:
			var c: Variant = numbers[id]
			if not c is Dictionary or not str(id).is_valid_int():
				continue
			var e := {"name": str(c.get("name", "")), "seen": int(c.get("seen", 0))}
			for k: String in COUNTS:
				e[k] = int(c.get(k, 0))
			for k: String in SECONDS:
				e[k] = float(c.get(k, 0.0))
			counts[int(id)] = e
	stamp += 1


## The seconds player `id` has played.
func _played(id: int) -> float:
	return float(fights.played.get(id, 0.0))


static func unix() -> int:
	return int(Time.get_unix_time_from_system())


static func _id(who) -> int:
	var id: Variant = who.get("id")
	return id if id is int else 0


static func _name(who) -> String:
	var name: Variant = who.get("player_name")
	return str(name) if name != null else ""
