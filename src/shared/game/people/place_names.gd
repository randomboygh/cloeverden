extends RefCounted
## The names players give to the land (decision 418, queue 2аг item 9; docs/systems/territory/place-names.md): the first to
## stand on a mountain's top, by a lake or on an island may name it, for everyone. Who named it may mend the name for a game
## day; the server's host may take it off, and the form has none again. One player names no more than A_DAY of them a game day.
## Which form a player is at (`here`) is looked at now and then (`step`) by Landforms, the server's own finding: a request
## names only what its player is at. Saved with the world.

const Landforms := preload("res://src/shared/world/landforms.gd")
const Places := preload("res://src/shared/game/player/places.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")

## Letters of a name, as a marker's (Markers.NAME_MOST), and of its author's.
const NAME_MOST := 20
const AUTHOR_MOST := 64
## Names one player gives in a game day, and the game days a name may be mended by who gave it.
const A_DAY := 3
const MEND_DAYS := 1.0
## Names kept in a world.
const MOST := 2000
## Seconds between two looks at where a player is; microseconds a step may take of what is looked for.
const LOOK := 1.0
const STEP_US := 300
## How near a lake one is by it, in points of Landforms.
const BY_LAKE := 2
const CELL := 0.5

## Names given, mended or taken off ([kind, cell] each); what player `who` is at changed.
signal changed(entries: Array)
signal moved(who)

## [kind, cell] key -> {"kind", "cell" (the form's middle), "wide", "name", "by" (the author's number), "author" (their name),
## "at" (the game day it was given, Clock.now)}.
var given := {}
## Player (Character) -> the forms they are at: [Landforms.Form, whether they reached it] each.
var here := {}
var forms: Landforms = null
var _wait := 0.0
var _busy := false


## `gen` is the world's generator, null in a made world, which has no forms.
func _init(gen = null) -> void:
	if gen != null and gen.has_method("lay_out_apart"):
		forms = Landforms.new(gen)


static func key(kind: String, cell: Vector2i) -> String:
	return "%s %d %d" % [kind, cell.x, cell.y]


## The name of form `f`, {} for none: by its middle, or by one that lies in it (a generator mended may move the middle).
func of_form(f: Landforms.Form) -> Dictionary:
	return find(given, f)


static func find(given: Dictionary, f: Landforms.Form) -> Dictionary:
	var k := key(f.kind, f.cell)
	if given.has(k):
		return given[k]
	for e: Dictionary in given.values():
		if e.kind == f.kind and f.has(e.cell):
			return e
	return {}


func step(delta: float, players: Array, world) -> void:
	if forms == null:
		return
	if _busy:
		_busy = forms.step(STEP_US)
		if not _busy:
			# What was asked is known: the next thing to ask, or the answer, at once.
			_wait = 0.0
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOK
	for who in players:
		if not who.is_dead():
			_look(who, world)


func left(who) -> void:
	here.erase(who)


func _look(who, world) -> void:
	var at := Vector3i((who.position / CELL).floor())
	var c := Vector2i(at.x, at.z)
	var was: Array = here.get(who, [])
	var now := []
	if not Places.roofed(world, at):
		var found := [forms.find(0, c), forms.find_lake(c, BY_LAKE), forms.find(2, c)]
		for k in found.size():
			var f: Variant = found[k]
			if f is Landforms.Form:
				now.append([f, k != 0 or at.y >= f.top])
			elif f != null:
				# Not known yet: what the player was at stays till it is.
				_busy = true
				now.append_array(was.filter(func(h: Array) -> bool: return h[0].kind == Landforms.KINDS[k]))
	if was.size() != now.size() or range(now.size()).any(func(i: int) -> bool:
			return was[i][0].kind != now[i][0].kind or was[i][0].cell != now[i][0].cell or was[i][1] != now[i][1]):
		here[who] = now
		moved.emit(who)


## `who` names the form of `kind` with its middle in `cell`, or mends the name they gave it, on game day `now`; why not is
## told to them (`nag`).
func name_it(who, kind: String, cell: Vector2i, name: String, now: float) -> bool:
	name = Protocol.clean_text(name, NAME_MOST)
	if name == "":
		return false
	var e: Dictionary = given.get(key(kind, cell), {})
	if not e.is_empty():
		if not may_mend(e, who.id, now):
			who.nag("place", "[place_has_a_name]")
			return false
		if e.name == name:
			return false
		e.name = name
		changed.emit([[kind, cell]])
		return true
	for h: Array in here.get(who, []):
		if h[0].kind != kind or h[0].cell != cell:
			continue
		if not of_form(h[0]).is_empty():
			who.nag("place", "[place_has_a_name]")
			return false
		if not h[1]:
			who.nag("place", "[climb_to_the_top_first]")
			return false
		if named_lately(who.id, now) >= A_DAY:
			who.nag("place", "[named_enough_today]")
			return false
		if given.size() >= MOST:
			return false
		given[key(kind, cell)] = {"kind": kind, "cell": cell, "wide": h[0].wide, "name": name, "by": who.id,
			"author": Protocol.clean_text(str(who.player_name), AUTHOR_MOST), "at": now}
		changed.emit([[kind, cell]])
		return true
	return false


## Whether player `id` may still mend the name `e` on game day `now`.
static func may_mend(e: Dictionary, id: int, now: float) -> bool:
	return id != 0 and e.by == id and now >= e.at and now - e.at < MEND_DAYS


func named_lately(id: int, now: float) -> int:
	return lately(given, id, now)


## How many of the names `given` player `id` gave within a game day of `now`.
static func lately(given: Dictionary, id: int, now: float) -> int:
	var n := 0
	for e: Dictionary in given.values():
		if e.by == id and now - e.at < 1.0:
			n += 1
	return n


## Takes the name of a form off (the host's right, Requests.may_host).
func take_off(kind: String, cell: Vector2i) -> bool:
	if not given.erase(key(kind, cell)):
		return false
	changed.emit([[kind, cell]])
	return true


## A name as it is told (Protocol.PLACE_NAMES): [kind, cell, cells wide, name, author's number, author, game day]; one taken
## off has "" for the name.
func told(kind: String, cell: Vector2i) -> Array:
	var e: Dictionary = given.get(key(kind, cell), {})
	if e.is_empty():
		return [kind, cell, 0, "", 0, "", 0.0]
	return [kind, cell, e.wide, e.name, e.by, e.author, e.at]


func all_told() -> Array:
	return given.values().map(func(e: Dictionary) -> Array: return told(e.kind, e.cell))


## What player `who` is at, as it is told (Protocol.PLACE_HERE): [kind, middle, reached, first point, points a row, bits] each.
func here_of(who) -> Array:
	return here.get(who, []).map(func(h: Array) -> Array:
		return [h[0].kind, h[0].cell, h[1], h[0].from, h[0].across, h[0].bits])


func to_saved() -> Array:
	return given.values().map(func(e: Dictionary) -> Array:
		return [e.kind, e.cell.x, e.cell.y, e.wide, e.name, e.by, e.author, e.at])


## Takes what a save holds (to_saved); what does not fit is left out.
func from_saved(saved: Variant) -> void:
	given.clear()
	for e: Variant in (saved as Array).slice(0, MOST) if saved is Array else []:
		if not e is Array or e.size() != 8 or not e[0] in Landforms.KINDS or not e[4] is String or not e[6] is String \
				or not [e[1], e[2], e[3], e[5], e[7]].all(_number):
			continue
		var cell := Vector2i(int(e[1]), int(e[2]))
		var name := Protocol.clean_text(e[4], NAME_MOST)
		if name != "":
			given[key(e[0], cell)] = {"kind": e[0], "cell": cell, "wide": maxi(0, int(e[3])), "name": name, "by": int(e[5]),
				"author": Protocol.clean_text(e[6], AUTHOR_MOST), "at": float(e[7])}


static func _number(v: Variant) -> bool:
	return v is int or v is float and is_finite(v)
