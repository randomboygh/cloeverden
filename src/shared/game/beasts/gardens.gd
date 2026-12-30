extends RefCounted
## The gardens and who settles in them (decision 401, backlog 2аг line 14; how a guest lives is WildlifeGarden's;
## docs/systems/wildlife/gardens.md).
##
## A garden is what people planted: ripe crops and bushes that some kind likes (its `garden_plants`, `garden_bushes`), and whatever
## else it likes within REACH of their middle, trees too. For each `garden_needs` of them one of the kind comes, up to its
## `garden_most`, in its seasons; all kinds together no more than the garden is varied (_most). They come by themselves, one of a kind
## in SETTLE_DAYS on average, and live there while the garden stands. Under a roof nothing counts.
##
## A garden keeps how many of whom live in it (saved); the beasts themselves are there while somebody is near.
## A rule of the server, a step of the session.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## Seconds between two looks: at each one chunk near somebody is looked through for a new garden, and one garden is measured.
const LOOK := 0.5
## How far from its middle (cells) a garden reaches, and how far from the middle of another a new one begins.
const REACH := 14
const APART := 20
## How far round a person (chunks) gardens are looked for, and how near one (world units) its guests are about.
const CHUNKS := 2
const NEAR := 40.0
## The seconds a garden is not measured again.
const AGAIN := 6.0
## The days one of a kind takes to settle on average.
const SETTLE_DAYS := 0.5
## The most guests of one garden: so many, and one more for each sort of plant they like in it.
const MOST := 12
const PLAIN := 3
## The most gardens of a world, and the most bushes noted as planted.
const GARDENS := 200
const PLANTED := 4000
## From how far (world units) a guest comes, and how many places are tried for it.
const COMES_FROM := Vector2(18.0, 34.0)
const COMES_TRIES := 12
## How near (world units) to a garden somebody is told of a new guest.
const TOLD := 24.0
## How high over the ground (world units) one sits on a crop with no `perch`.
const PERCH := 0.25

var world
var clock
var wildlife:
	set(value):
		wildlife = value
		if value != null and value.has_signal("guest_taken"):
			value.guest_taken.connect(_taken)
var players: Array = []
## The gardens: {cell, guests: kind -> [look, ...], known: kind -> true (who ever lived here), at: the day it was measured last,
## things: id -> [places to sit], spots: the places by kind and look, seen: _time it was measured}.
var gardens: Array[Dictionary] = []
## The bushes people planted, by their cell.
var planted := {}
## The beasts about, by the middle of their garden (not in its record: they hold that).
var _live := {}
var _rng := Dice.fresh()
var _time := 0.0
var _look := 0.0
var _next_chunk := 0
## The beasts that go away from a garden that is no more.
var _parting := []


## Whether a kind of species `spec` settles in gardens.
static func settles(spec: Dictionary) -> bool:
	return int(spec.get("garden_needs", 0)) > 0


## The places one of `kind` and look `tint` sits at in garden `g`.
static func spots_for(g: Dictionary, kind: String, tint: int) -> Array:
	var spots: Dictionary = g.get("spots", {})
	return spots.get([kind, tint], spots.get(kind, []))


## Somebody planted a bush in `cell`.
func note_planted(cell: Vector3i) -> void:
	if planted.size() < PLANTED:
		planted[cell] = true


func step(seconds: float) -> void:
	_time += seconds
	_look -= seconds
	if _look > 0.0 or wildlife == null or clock == null or world == null:
		return
	_look = LOOK
	_part()
	_find()
	var oldest := {}
	for g: Dictionary in gardens:
		if not _somebody_near(g):
			continue
		if not g.has("seen") or _time - g.seen > AGAIN and (oldest.is_empty() or oldest.has("seen") and g.seen < oldest.seen):
			oldest = g
		else:
			_fill(g)
	if not oldest.is_empty():
		_tend(oldest)


# --- Where a garden is -------------------------------------------------------

## Looks through one chunk near somebody for a plant of people's in no garden.
func _find() -> void:
	if players.is_empty() or gardens.size() >= GARDENS:
		return
	var side := CHUNKS * 2 + 1
	var who = players[_next_chunk / (side * side) % players.size()]
	var at := _next_chunk % (side * side)
	_next_chunk += 1
	var c := WorldData.chunk_key(floori(who.position.x / CELL), floori(who.position.z / CELL)) + Vector2i(at % side - CHUNKS, at / side - CHUNKS)
	var found := []
	for cell: Vector3i in world.fields.get(c, {}):
		if _crop_at(cell) != "":
			found.append(cell)
	for cell: Vector3i in world.bush_chunks.get(c, {}):
		if planted.has(cell):
			found.append(cell)
	if found.is_empty():
		return
	var cell: Vector3i = found[_rng.randi() % found.size()]
	if not _garden_by(cell, APART).is_empty():
		return
	var g := {"cell": cell, "guests": {}, "known": {}, "at": clock.now()}
	if not _measure(g):
		return
	g.cell = _middle(g)
	if _measure(g) and not wants(g).is_empty() and _garden_by(g.cell, APART / 2).is_empty():
		gardens.append(g)


## The garden whose middle is the nearest within `reach` cells of `cell`, {} for none.
func _garden_by(cell: Vector3i, reach: int) -> Dictionary:
	var best := {}
	var best_d := float(reach * reach) + 0.5
	for g: Dictionary in gardens:
		var d := float(Vector2i(g.cell.x - cell.x, g.cell.z - cell.z).length_squared())
		if d < best_d:
			best_d = d
			best = g
	return best


func _middle(g: Dictionary) -> Vector3i:
	var sum := Vector3.ZERO
	var n := 0
	for id: String in g.things:
		for at: Vector3 in g.things[id]:
			sum += at
			n += 1
	return g.cell if n == 0 else Vector3i((sum / n / CELL).floor())


## The crop on `cell` some kind likes, ripe and under the open sky, "" for none.
func _crop_at(cell: Vector3i) -> String:
	var f: Variant = world.field_at(cell)
	if f == null or not AiRules.GARDEN_LIKES.has("plants/" + str(f[0])) or not Plants.ripe(f[0], f[1]) or world.roof_level(cell.x, cell.z) > cell.y:
		return ""
	return f[0]


## Counts what of garden `g` the kinds like, and where they sit there; false while some of its land is not in memory.
func _measure(g: Dictionary) -> bool:
	var c: Vector3i = g.cell
	var lo := WorldData.chunk_key(c.x - REACH, c.z - REACH)
	var hi := WorldData.chunk_key(c.x + REACH, c.z + REACH)
	var things := {}
	for kz in range(lo.y, hi.y + 1):
		for kx in range(lo.x, hi.x + 1):
			var key := Vector2i(kx, kz)
			if world.chunk_at(kx * WorldData.CHUNK, kz * WorldData.CHUNK) == null:
				return false
			for cell: Vector3i in world.fields.get(key, {}):
				if _within(c, cell.x, cell.z):
					var crop := _crop_at(cell)
					if crop != "":
						_note(things, "plants/" + crop, Vector3(cell.x + 0.5, cell.y + 1, cell.z + 0.5) * CELL + Vector3(0.0, float(Plants.BY_ID[crop].get("perch", PERCH)), 0.0))
			for cell: Vector3i in world.bush_chunks.get(key, {}):
				var type := int(world.bushes.get(cell, -1))
				if type < 0 or not _within(c, cell.x, cell.z) or world.roof_level(cell.x, cell.z) >= cell.y:
					continue
				var b: Dictionary = Bushes.TYPES[type]
				if AiRules.GARDEN_LIKES.has("bushes/" + b.id):
					_note(things, "bushes/" + b.id, Vector3(cell.x + 0.5, cell.y, cell.z + 0.5) * CELL + Vector3(0.0, b.rise + b.spread.y, 0.0))
			for at: Vector2i in world.tree_chunks.get(key, {}):
				if not _within(c, at.x, at.y):
					continue
				var id: String = "trees/" + str(Trees.SPECIES[world.trees[at]].id)
				var top: int = world.leaf_col(at.x, at.y)
				if AiRules.GARDEN_LIKES.has(id) and top != 0:
					_note(things, id, Vector3((at.x + 0.5) * CELL, (WorldData.top_level(top) + 1) * CELL, (at.y + 0.5) * CELL))
	g.things = things
	g.seen = _time
	_place_spots(g)
	return true


static func _within(c: Vector3i, x: int, z: int) -> bool:
	return Vector2i(x - c.x, z - c.z).length_squared() <= REACH * REACH


static func _note(things: Dictionary, id: String, at: Vector3) -> void:
	if not things.has(id):
		things[id] = []
	things[id].append(at)


## Where each kind sits in garden `g`; one with `tints` (a butterfly) by the flowers of its colour, where there are any.
func _place_spots(g: Dictionary) -> void:
	g.spots = {}
	for kind: String in AiRules.GARDENERS:
		var all := []
		for id: String in AiRules.GARDENERS[kind]:
			var here: Array = g.things.get(id, [])
			all.append_array(here)
			var look := look_for(kind, id)
			if look >= 0 and not here.is_empty():
				var key := [kind, look]
				if not g.spots.has(key):
					g.spots[key] = []
				g.spots[key].append_array(here)
		if not all.is_empty():
			g.spots[kind] = all


## Which of the `tints` of `kind` is the nearest to the colour of the flowers of `id` (a crop's `bloom`), -1 for none.
static func look_for(kind: String, id: String) -> int:
	var bloom: Variant = Plants.BY_ID.get(id.trim_prefix("plants/"), {}).get("bloom")
	if not bloom is Color:
		return -1
	var best := -1
	var best_d := INF
	var tints: Array = AiRules.SPECIES[kind].tints
	for i in tints.size():
		var d := Vector3(bloom.r - tints[i].r, bloom.g - tints[i].g, bloom.b - tints[i].b).length()
		if d < best_d:
			best_d = d
			best = i
	return best


# --- Who lives in it ---------------------------------------------------------

## How many of whom garden `g`, measured, has room for now: kind -> number.
func wants(g: Dictionary) -> Dictionary:
	var out := {}
	var sorts := {}
	var sum := 0
	for kind: String in AiRules.GARDENERS:
		var spec: Dictionary = AiRules.SPECIES[kind]
		if not wildlife.in_season(spec, clock) or not spec.winter and clock.season == clock.WINTER:
			continue
		var n := 0
		for id: String in AiRules.GARDENERS[kind]:
			if g.things.has(id):
				n += g.things[id].size()
				sorts[id] = true
		n = mini(n / int(spec.garden_needs), int(spec.garden_most))
		if n > 0:
			out[kind] = n
			sum += n
	var most := mini(MOST, PLAIN + sorts.size())
	while sum > most:
		# The most numerous give way first, so that every kind keeps somebody.
		var crowd := ""
		for kind: String in out:
			if crowd == "" or out[kind] > out[crowd]:
				crowd = kind
		out[crowd] -= 1
		sum -= 1
		if out[crowd] == 0:
			out.erase(crowd)
	return out


## Measures garden `g`: who it has no room for any more leaves, and somebody may have settled since.
func _tend(g: Dictionary) -> void:
	if not _measure(g):
		g.seen = _time
		return
	var now: float = clock.now()
	var days := maxf(0.0, now - float(g.at))
	g.at = now
	var want := wants(g)
	for kind: String in g.guests.keys():
		while g.guests[kind].size() > int(want.get(kind, 0)):
			g.guests[kind].pop_back()
		if g.guests[kind].is_empty():
			g.guests.erase(kind)
	for kind: String in want:
		var have: Array = g.guests.get(kind, [])
		if have.size() < want[kind] and _rng.randf() < 1.0 - exp(-days / SETTLE_DAYS):
			have.append(_look_of(g, kind))
			g.guests[kind] = have
			if not g.known.has(kind):
				g.known[kind] = true
				_tell(g, kind)
	if want.is_empty() and g.guests.is_empty():
		gardens.erase(g)
	_fill(g)


## The look of a new guest of `kind`: of the colour of one of the flowers it likes here, by chance.
func _look_of(g: Dictionary, kind: String) -> int:
	var looks: Array = g.spots.keys().filter(func(key: Variant) -> bool: return key is Array and key[0] == kind)
	return 0 if looks.is_empty() else looks[_rng.randi() % looks.size()][1]


## Brings garden `g` the next of its guests that is not about, and sends off who lives here no more.
func _fill(g: Dictionary) -> void:
	if not g.has("spots"):
		return
	var missing := {}
	for kind: String in g.guests:
		missing[kind] = g.guests[kind].duplicate()
	var live := []
	for a in _live.get(g.cell, []):
		if a.gone:
			continue
		var at: int = missing[a.kind].find(a.tint) if missing.has(a.kind) else -1
		if at < 0:
			wildlife.leave_garden(a)
			_parting.append(a)
			continue
		missing[a.kind].remove_at(at)
		live.append(a)
	if live.is_empty():
		_live.erase(g.cell)
	else:
		_live[g.cell] = live
	for kind: String in missing:
		for tint: int in missing[kind]:
			var a = wildlife.settle_guest(g, kind, tint)
			if a != null:
				live.append(a)
				_live[g.cell] = live
				return


## Those that leave are out of the world once nobody sees them.
func _part() -> void:
	for a in _parting.duplicate():
		if a.gone or not wildlife._seen_from(a.pos):
			_parting.erase(a)
			wildlife.send_off(a)


## Guest `a` was caught (WildlifeGarden.guest_taken): another may come in its place.
func _taken(a) -> void:
	var looks: Array = a.garden.guests.get(a.kind, [])
	looks.erase(a.tint)
	if looks.is_empty():
		a.garden.guests.erase(a.kind)


func _tell(g: Dictionary, kind: String) -> void:
	for who in players:
		if who.position.distance_to(Vector3(g.cell) * CELL) < TOLD and who.has_method("say"):
			who.say(Lang.line("[garden_new_guest]", [AiRules.SPECIES[kind].title]))


func _somebody_near(g: Dictionary) -> bool:
	for who in players:
		if Vector2(who.position.x - g.cell.x * CELL, who.position.z - g.cell.z * CELL).length() < NEAR:
			return true
	return false


## How many times likelier the crops on `cell` cross for the guests of the garden it is in (their `garden_crosses`).
func crossing(cell: Vector3i) -> float:
	var more := 0.0
	for g: Dictionary in gardens:
		if _within(g.cell, cell.x, cell.z):
			for kind: String in g.guests:
				more = maxf(more, float(AiRules.SPECIES[kind].garden_crosses))
	return 1.0 + more


# --- The save ----------------------------------------------------------------

func to_saved() -> Dictionary:
	# A bush dug up is no planted one any more; one whose land is not in memory stays noted.
	for cell: Vector3i in planted.keys():
		if world.chunk_at(cell.x, cell.z) != null and not world.bushes.has(cell):
			planted.erase(cell)
	return {
		"planted": planted.keys().map(func(c: Vector3i) -> Array: return [c.x, c.y, c.z]),
		"gardens": gardens.map(func(g: Dictionary) -> Dictionary:
			return {"cell": [g.cell.x, g.cell.y, g.cell.z], "guests": g.guests.duplicate(true), "known": g.known.keys(), "at": g.at}),
	}


## Takes back what world.json holds (to_saved): `saved` of any shape, what is wrong in it is left out.
func from_saved(saved: Variant) -> void:
	gardens = []
	planted = {}
	if not saved is Dictionary:
		return
	for c: Variant in saved.get("planted") if saved.get("planted") is Array else []:
		if _is_cell(c):
			note_planted(Vector3i(int(c[0]), int(c[1]), int(c[2])))
	for d: Variant in saved.get("gardens") if saved.get("gardens") is Array else []:
		if gardens.size() >= GARDENS or not d is Dictionary or not _is_cell(d.get("cell")) or not (d.get("at") is float or d.get("at") is int):
			continue
		var g := {"cell": Vector3i(int(d.cell[0]), int(d.cell[1]), int(d.cell[2])), "guests": {}, "known": {}, "at": float(d.at)}
		for kind: Variant in d.get("known") if d.get("known") is Array else []:
			if kind is String and AiRules.GARDENERS.has(kind):
				g.known[kind] = true
		var guests: Dictionary = d.guests if d.get("guests") is Dictionary else {}
		for kind: Variant in guests:
			if not kind is String or not AiRules.GARDENERS.has(kind) or not guests[kind] is Array:
				continue
			var looks := []
			for look: Variant in guests[kind]:
				if (look is int or look is float) and looks.size() < int(AiRules.SPECIES[kind].garden_most):
					looks.append(clampi(int(look), 0, maxi(0, AiRules.SPECIES[kind].tints.size() - 1)))
			if not looks.is_empty():
				g.guests[kind] = looks
		gardens.append(g)


static func _is_cell(c: Variant) -> bool:
	return c is Array and c.size() == 3 and c.all(func(v: Variant) -> bool: return v is int or v is float)
