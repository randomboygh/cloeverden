extends RefCounted
## The calendar of the rare phenomena (Phenomena, decision 239): which of them run now, the same for the whole world.
## The server's clock keeps it (Clock.step), by the world's seed, the year and how far the season has gone, so nothing
## of it is saved; its world's plants follow it (WorldData.phenomena, Session). The clients are told of each change
## (Protocol.PHENOMENA) and count how far each has come by their own clock (wave).

const Phenomena := preload("res://src/shared/content/phenomena.gd")

## Some phenomenon began or ended.
signal changed

## The phenomena that run, in the order of Phenomena.ALL: [id, the share of its season it began at; PINNED for one the
## playtest page holds at its height] each.
var running: Array = []
## The phenomenon the playtest page holds (Cheats), "" for none.
var pin := ""

const PINNED := -1.0
## The most of them a client takes from the server at once.
const MOST := 32

## What comes in the season looked at last (Phenomena.plan), and which season that was: [seed, year, season], with the
## records it was worked out from (a reload of the mods makes new ones).
var _plan := []
var _plan_of := []
var _plan_from: Array = []


## Looks which phenomena run at the time of `clock` (Clock) in the world of `seed_value`.
func step(clock, seed_value: int) -> void:
	var of := [seed_value, clock.springs, clock.season]
	if of != _plan_of or not is_same(_plan_from, Phenomena.ALL):
		_plan_of = of
		_plan_from = Phenomena.ALL
		_plan = Phenomena.plan(seed_value, clock.springs, clock.season)
	var part: float = clock.season_part()
	var now := []
	for p: Array in _plan:
		if p[0] != pin and part >= p[1] and part < p[2]:
			now.append([p[0], p[1]])
	if pin != "" and Phenomena.BY_ID.has(pin):
		now.append([pin, PINNED])
	_now_run(now)


## Takes the phenomena that run from the server's message `list` (the client's copy); false for one that is not such
## a list. Those the loaded mods do not have are left out.
func take(list: Array) -> bool:
	if list.size() > MOST:
		return false
	var now := []
	for p in list:
		if not (p is Array and p.size() == 2 and p[0] is String and p[1] is float and is_finite(p[1])):
			return false
		if Phenomena.BY_ID.has(p[0]):
			now.append([p[0], p[1]])
	_now_run(now)
	return true


func _now_run(now: Array) -> void:
	if now == running:
		return
	running = now
	changed.emit()


## Whether phenomenon `id` runs.
func runs(id: String) -> bool:
	return running.any(func(p: Array) -> bool: return p[0] == id)


## How far phenomenon `id` has come at the time of `clock`, 0..1 (Phenomena.wave), 0 when it does not run.
func wave(id: String, clock) -> float:
	for p: Array in running:
		if p[0] == id:
			return _wave(p, clock)
	return 0.0


## Whether phenomenon `id` is on its last days, going (its `fall`): no news any more.
func going(id: String, clock) -> bool:
	for p: Array in running:
		if p[0] == id and float(p[1]) >= 0.0:
			var r := Phenomena.get_record(id)
			return (float(p[1]) + Phenomena.length(r) - clock.season_part()) * Phenomena.SEASON_DAYS <= float(r.get("fall", 1.0))
	return false


## How far the plants of the phenomena that run have come, 0..1: the furthest of them. They come up place by place
## with it (Clock.shroom_size), the same for the server that hands them out and grass.gdshader that draws them.
func bloom(clock) -> float:
	var most := 0.0
	for p: Array in running:
		if not Phenomena.get_record(p[0]).get("drifts", []).is_empty():
			most = maxf(most, _wave(p, clock))
	return most


static func _wave(p: Array, clock) -> float:
	return 1.0 if float(p[1]) < 0.0 else Phenomena.wave(Phenomena.get_record(p[0]), p[1], clock.season_part())


## The running phenomena that bring plants, as places in Phenomena.ALL: what a world's plants are asked with
## (WorldData.phenomena, Grass._bloom).
func planted() -> PackedInt32Array:
	var out := PackedInt32Array()
	for p: Array in running:
		if not Phenomena.get_record(p[0]).get("drifts", []).is_empty():
			out.append(Phenomena.index(p[0]))
	return out
