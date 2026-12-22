extends "res://tests/unit/test_case.gd"
## What a client over a socket is told of the land its player does not see (queue 2э): of the player's own and their
## team's things, boats and land and of the camp of the start what the map shows, of a stranger's nothing at all, nor of
## the lights, the blueprint, the animals, the fires and the ice; all of it once the land comes near
## (PlayerLink._near_events, KnownLand, Placed.far_record, RemotePlaced._fill, Plans.forget_chunk), and then the map keeps
## it as it was seen, over a new connection too (Seen). The client here is the game's own mirror over the copies it feeds.

const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Connection := preload("res://src/client/net/connection.gd")
const LocalHost := preload("res://src/client/net/local_host.gd")
const Mirror := preload("res://src/client/net/mirror.gd")
const RemotePlaced := preload("res://src/client/net/remote_placed.gd")
const RemoteWildlife := preload("res://src/client/net/remote_wildlife.gd")
const Notes := preload("res://src/shared/game/notes.gd")
const Plans := preload("res://src/shared/game/plans.gd")
const Territory := preload("res://src/shared/game/territory.gd")
const Vessels := preload("res://src/shared/game/vessels.gd")
const Seen := preload("res://src/client/game/seen.gd")

## The land: a strip of stone, the player's first camp at its west end, the base of Mira (player 7) by CAMP and things of
## the player's own by OWN, both out of their sight; nobody's or Mira's is all that lies past BASE.
const LAND := Vector2i(288, 48)
const HERE := Vector3(24.5, 1.0, 24.5)
const CAMP := Vector3i(248, 1, 24)
const NEAR := Vector3(250.5, 1.0, 26.5)
const OWN := Vector3i(200, 1, 24)
const BASE := 236
const MIRA := 7
## What stands, lies, burns and swims at the base: none of these words may reach a client far off.
const SECRETS: Array[String] = ["materials:gold_bar", "materials:silver_bar", "animals:pearl", "tools:torch",
	"tools:gold_goblet", "materials:planks", "tools:stone_bed", "animals:deer", "under the third stone", "Old Tom",
	"the diary", "Mira the smith", "Mira's yard", "Gone fishing", "tools:big_chest", "tools:bookcase", "tools:raft"]
const SIGN := "Mira's yard"
## The events of the world the copies are fed with; the others are of the player, their team and the menus.
const WORLD: Array[String] = [Protocol.PROPS, Protocol.PROP, Protocol.PROP_GONE, Protocol.PROP_LIT, Protocol.PROP_OPENED,
	Protocol.PROP_FUEL, Protocol.PROP_WATER, Protocol.PROP_MELT, Protocol.CHEST, Protocol.PLANS, Protocol.PLAN_CELLS,
	Protocol.GHOST_THING, Protocol.GHOST_THING_GONE, Protocol.VESSELS, Protocol.VESSEL, Protocol.VESSEL_GONE,
	Protocol.VESSEL_CARGO, Protocol.ANIMAL, Protocol.ANIMAL_GONE, Protocol.SNAP, Protocol.TRAIL, Protocol.FIRES, Protocol.ICE_HOLES,
	Protocol.CHUNK, Protocol.FORGET, Protocol.CLAIMS, Protocol.SQUARES, Protocol.SEEN]


func run() -> void:
	_test_index()
	_test_far()
	_test_own()
	_test_near()
	_test_back()
	_test_trails()
	_test_boats()
	_test_land()
	_test_rejoin()
	_test_told_whole()
	_test_seen()
	_test_seen_ours()
	_test_many()
	_test_mates()
	_test_owner()
	_test_grave()
	_test_start()
	_test_loop()


## A generator whose chunks are all made: the record of one is its key alone.
class Made extends RefCounted:
	## The rare phenomena are worked out from it (Clock.look_at_calendar).
	var world_seed := 0

	func stage_of(_key: Vector2i) -> int:
		return WorldGen.SHAPED

	func pack(key: Vector2i) -> Dictionary:
		return {"key": key}


## What of the client's world the mirror calls for these events besides the copies: RemoteGen, ChunkStreamer, Boats,
## WorldActions and Effects.
class Rest extends RefCounted:
	signal fire_changed(col: Vector2i, fire: Array)
	var chunks := {}
	var vessels := {}
	var cargo := {}
	var fires := {}

	func _init() -> void:
		fire_changed.connect(_on_fire)

	func _on_fire(col: Vector2i, fire: Array) -> void:
		if fire.is_empty():
			fires.erase(col)
		else:
			fires[col] = fire

	func take_chunk(key: Vector2i, _size: int, _packed: PackedByteArray) -> bool:
		chunks[key] = true
		return true

	func forget(key: Vector2i) -> void:
		chunks.erase(key)

	func unload_chunk(_key: Vector2i) -> void:
		pass

	func forget_fire(key: Vector2i) -> void:
		for col: Vector2i in fires.keys():
			if WorldData.chunk_key(col.x, col.y) == key:
				fires.erase(col)

	func take_all(list: Array) -> void:
		vessels.clear()
		for r: Array in list:
			take(r)

	func take(r: Array) -> void:
		vessels[r[0]] = r

	func take_gone(id: int) -> void:
		vessels.erase(id)
		cargo.erase(id)

	func take_cargo(args: Array) -> void:
		if vessels.has(args[0]):
			cargo[args[0]] = args[1]


## A client joined over a socket: the server's link to it, what it was told, and its copies as the game holds them.
class Client extends RefCounted:
	var link: PlayerLink
	var who
	var told: Array = []
	var world := WorldData.new(40, Vector2i(16, 16))
	var host = null
	var character = null
	var props = null
	var ice_view = null
	var placed := RemotePlaced.new()
	var plans := Plans.new()
	var wildlife := RemoteWildlife.new()
	var land := Territory.new()
	var rest := Rest.new()
	var world_maker = rest
	var chunks = rest
	var boats = rest
	var actions = rest
	var effects = rest
	var eyes: Eyes = null
	var seen: Seen = null
	var _host: LocalHost
	var _net: Connection
	var _mirror

	func _init(s: Session, at: Vector3, id: int, socket := true) -> void:
		placed.world = world
		_host = LocalHost.new(s)
		_net = _host.join()
		link = _host.link
		link.send_world = socket
		who = link.who
		who.id = id
		who.teleport(at * WorldData.CELL)
		_net.event.connect(_on_event)

	func _on_event(kind: String, args: Variant) -> void:
		told.append([kind, args])
		if kind in WORLD:
			# Made each time: kept, it and this client would hold each other for good.
			Mirror.new(self)._on_event(kind, args)

	## What this visit saw goes to the next one, and what the visits before did, from now on (Seen, as MapKeeper has it do).
	func remember(kept := {}) -> void:
		eyes = Eyes.new(self)
		seen = Seen.new(eyes)
		seen.take(bytes_to_var(var_to_bytes(kept)))
		seen.watch()

	## The items the map draws of what is remembered (Seen.shown), sorted.
	func marks() -> Array:
		var out: Array = seen.shown()[0].map(func(m: Array) -> String: return m[1])
		out.sort()
		return out

	## The copies as a game just started holds them, and nothing told yet.
	func forget() -> void:
		told.clear()
		world = WorldData.new(40, Vector2i(16, 16))
		placed = RemotePlaced.new()
		placed.world = world
		plans = Plans.new()
		wildlife = RemoteWildlife.new()
		land = Territory.new()
		rest.chunks.clear()
		rest.vessels.clear()
		rest.cargo.clear()
		rest.fires.clear()

	func flush() -> void:
		_host.flush(_net)

	## Flushes till all the land round the player and what stands there is told.
	func settle() -> void:
		for i in 600:
			flush()
			if link._zone_full and link._props_left.is_empty() and link._full_left.is_empty():
				break
		flush()

	func walk(at: Vector3) -> void:
		who.teleport(at * WorldData.CELL)
		settle()

	func of(kind: String) -> Array:
		return told.filter(func(e: Array) -> bool: return e[0] == kind).map(func(e: Array) -> Variant: return e[1])

	## The words of `list` said in anything the client was told.
	func heard(list: Array) -> Array:
		var all := var_to_str(told)
		return list.filter(func(word: String) -> bool: return all.contains(word))

	## The kinds of the events in which the client was told of a place past BASE.
	func placed_at_base() -> Array:
		var out := {}
		for e: Array in told:
			if _past_base(e[1]):
				out[e[0]] = true
		return out.keys()

	## Whether `v` names a place past BASE: a cell, a point, a column, a cell as three numbers, a square of the land.
	func _past_base(v: Variant, square := false) -> bool:
		if v is Vector3i or v is Vector2i:
			return v.x >= BASE or square and v.x * Territory.SQUARE >= BASE
		if v is Vector3:
			return v.x / WorldData.CELL >= BASE
		if v is PackedVector3Array:
			return Array(v).any(_past_base)
		if v is Dictionary:
			return v.keys().any(_past_base) or v.values().any(_past_base)
		if v is Array:
			return v.size() == 3 and v.all(func(n: Variant) -> bool: return n is int) and v[0] >= BASE \
				or v.size() == 2 and v[0] is Vector2i and v[1] is int and _past_base(v[0], true) or v.any(_past_base)
		return false


## The game as Seen knows it, over the copies of client `c`.
class Eyes extends RefCounted:
	var placed
	var land := Ground.new()
	var team := Mates.new()
	var link := {"hosted": null}
	var boats := {"vessels": {}}

	func _init(c: Client) -> void:
		placed = c.placed
		land.copy = c.land
		land.id = c.who.id

	## The boats as Boats has them of what client `c` was told.
	func look_at_boats(c: Client) -> void:
		boats.vessels.clear()
		for r: Array in c.rest.vessels.values():
			boats.vessels[r[0]] = {"item": r[1], "at": r[2], "by": r[4]}


class Ground extends RefCounted:
	var copy: Territory
	var id := 0

	func me() -> int:
		return id


class Mates extends RefCounted:
	signal changed
	var list: Array = []

	func members() -> Array:
		return list


## A session on LAND with Mira's base by CAMP holding every kind of thing there is; "e" are its things by name.
func _base() -> Dictionary:
	var w := WorldData.new(40, LAND)
	for z in LAND.y:
		for x in LAND.x:
			w.set_cell(x, 0, z, Mat.STONE)
	var s := Session.new(w, Made.new(), Clock.new(), Rules.of({}), _placed(w))
	var e := {}
	e.chest = s.placed.put("tools:chest", CAMP, {"by": MIRA, "mark": "Mira the smith"})
	e.chest.items.add("materials:gold_bar", 5)
	e.fire = s.placed.put("core:campfire", CAMP + Vector3i(4, 0, 0), {"lit": true, "fuel": 30.0})
	e.door = s.placed.put("tools:door", CAMP + Vector3i(0, 0, 4), {"open": true, "turn": 1})
	e.sign = s.placed.put("tools:sign", CAMP + Vector3i(4, 0, 4), {"text": SIGN, "turn": 2, "by": MIRA})
	e.note = s.placed.put("tools:note", CAMP + Vector3i(6, 0, 4), {"text": Notes.make("tools:note", MIRA, "Mira", "under the third stone")})
	e.table = s.placed.put("tools:table", CAMP + Vector3i(0, 0, 8), {"top": ["tools:gold_goblet"]})
	e.books = s.placed.put("tools:bookcase", CAMP + Vector3i(8, 0, 0), {"books": ["the diary"]})
	e.torch = s.placed.put_light("tools:torch", CAMP + Vector3i(8, 0, 4))
	e.raft = s.actions.vessels.launch("tools:raft", Vector3(CAMP + Vector3i(0, 0, 12)) * WorldData.CELL, 0.0, MIRA)
	e.raft.items.add("materials:silver_bar", 3)
	e.post = s.placed.put("tools:boundary_post", CAMP + Vector3i(12, 0, 0), {"by": MIRA})
	e.claim = s.territory.add_claim(MIRA, e.post, "Mira")
	s.territory._assign([Vector2i(CAMP.x / 2 + 7, CAMP.z / 2), Vector2i(CAMP.x / 2 + 8, CAMP.z / 2)], e.claim)
	s.plans.put_ghosts({CAMP + Vector3i(4, 0, 10): "materials:planks", CAMP + Vector3i(5, 0, 10): "materials:planks"})
	e.bed = s.plans.add_thing("tools:stone_bed", CAMP + Vector3i(8, 0, 10), 0, [CAMP + Vector3i(8, 0, 10)])
	e.deer = s.wildlife._add("animals:deer", Vector3(CAMP + Vector3i(2, 0, 2)) * WorldData.CELL)
	s.world.ice_holes[Vector2i(CAMP.x + 10, CAMP.z)] = 0.0
	s.wildfire.burning[Vector2i(CAMP.x + 10, CAMP.z + 4)] = {"kind": 0, "y": 1, "struck": false}
	s.world.drops[WorldData.chunk_key(CAMP.x, CAMP.z)] = [{"item": "animals:pearl", "count": 1}]
	return {"s": s, "e": e}


## What the client's copy holds differently from the server in the chunks it holds: a thing's or a light's record,
## the blueprint; [] when it is whole there.
func _differs(s: Session, c: Client) -> Array:
	var out := []
	for e: Dictionary in s.placed.things + s.placed.lights:
		if not c.link._sent.has(WorldData.chunk_key(e.cell.x, e.cell.z)):
			continue
		var own: Dictionary = c.placed._known(Placed.record(e))
		if own.is_empty():
			out.append("no %s" % e.item)
		elif Placed.record(own) != Placed.record(e):
			out.append("%s: %s for %s" % [e.item, Placed.record(own), Placed.record(e)])
	for cell: Vector3i in s.plans.cells:
		if c.link._sent.has(WorldData.chunk_key(cell.x, cell.z)) and c.plans.cells.get(cell) != s.plans.cells[cell]:
			out.append("ghost at %s" % cell)
	return out


## The things of a chunk and its ghost cells are found by the chunk as a search over all of them finds them.
func _test_index() -> void:
	var w := _flat(64)
	var placed := _placed(w)
	var plans := Plans.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 60:
		var cell := Vector3i(rng.randi_range(0, 62), 1, rng.randi_range(0, 62))
		if i % 3 == 0:
			placed.put_light("tools:torch", cell)
		else:
			placed.put("tools:chest" if i % 3 == 1 else "tools:sign", cell)
		plans.put_ghosts({cell + Vector3i.UP: "materials:planks"})
	for i in 20:
		placed._forget((placed.things + placed.lights)[rng.randi_range(0, placed.things.size() - 1)])
		plans._drop([plans.cells.keys()[rng.randi_range(0, plans.cells.size() - 1)]])
	var wrong := []
	for part in 2:
		for z in range(-1, 5):
			for x in range(-1, 5):
				var key := Vector2i(x, z)
				var things: Array = (placed.things + placed.lights).filter(func(e: Dictionary) -> bool: return WorldData.chunk_key(e.cell.x, e.cell.z) == key)
				var ghosts: Array = plans.cells.keys().filter(func(c: Vector3i) -> bool: return WorldData.chunk_key(c.x, c.z) == key)
				var found: Array = plans.in_chunk(key)[0].get("materials:planks", [])
				if placed.in_chunk(key).size() != things.size() or not things.all(func(e: Dictionary) -> bool: return placed.in_chunk(key).has(e)) \
						or found.size() != ghosts.size() or not ghosts.all(func(c: Vector3i) -> bool: return found.has(c)):
					wrong.append(key)
		# The blueprint read anew, as a save's.
		plans.from_list(plans.to_list())
	_check(wrong.is_empty() and placed.lights.size() > 5 and plans.cells.size() > 20,
		"the things, the lights and the ghost cells of each chunk are the ones that lie in it: %s wrong" % [wrong])


## A player who joins far from a stranger's base, and what is told of it while they stay there: nothing.
func _test_far() -> void:
	var b := _base()
	var s: Session = b.s
	var c := Client.new(s, HERE, 1)
	c.settle()
	_check(c.link._zone_full and c.rest.chunks.size() > 20 and not c.rest.chunks.has(WorldData.chunk_key(CAMP.x, CAMP.z)),
		"the land round the player is told, the base's is not: %d chunks" % c.rest.chunks.size())
	_check(c.heard(SECRETS).is_empty() and c.placed_at_base().is_empty(),
		"a player far from a stranger's base is told nothing of it, not even that it is there: %s %s" % [c.heard(SECRETS), c.placed_at_base()])
	_check(c.placed.things.is_empty() and c.placed.lights.is_empty() and c.plans.cells.is_empty() and c.plans.things.is_empty()
		and c.rest.vessels.is_empty() and c.land.claims.is_empty() and c.land.squares.is_empty() and c.of(Protocol.ANIMAL).is_empty()
		and c.rest.cargo.is_empty() and c.rest.fires.is_empty() and c.of(Protocol.ICE_HOLES).is_empty(),
		"their map shows none of it")
	# What happens there meanwhile.
	c.told.clear()
	b.e.chest.items.add("materials:silver_bar", 1)
	s.placed.put_out(b.e.fire)
	s.placed.lit_changed.emit(b.e.fire)
	s.placed.fuel_changed.emit(b.e.fire)
	s.placed.opened.emit(b.e.door)
	b.e.raft.items.add("materials:gold_bar", 1)
	s.actions.vessels.move(b.e.raft, b.e.raft.at + Vector3(1.0, 0.0, 0.0), 1.0)
	s.actions.vessels.remove(s.actions.vessels.launch("tools:raft", b.e.raft.at, 0.0, MIRA).id)
	s.placed._renew_with(b.e.books, "books", [])
	s.placed._renew_with(b.e.table, "top", [])
	s.placed._renew_with(b.e.sign, "text", "Gone fishing")
	s.plans.put_ghosts({CAMP + Vector3i(6, 0, 10): "materials:planks"})
	s.plans.drop_thing(b.e.bed)
	s.plans.changed.emit([], "")
	s.placed.put_light("tools:torch", CAMP + Vector3i(10, 0, 4))
	s.placed._forget(b.e.torch)
	s.placed.put("tools:big_chest", CAMP + Vector3i(12, 0, 8), {"by": MIRA}).items.add("materials:gold_bar", 2)
	s.placed._forget(b.e.note)
	s.territory._assign([Vector2i(CAMP.x / 2 + 9, CAMP.z / 2)], b.e.claim)
	s.territory.set_color(MIRA, 3)
	s.wildlife._add("animals:deer", b.e.deer.pos)
	b.e.deer.pos += Vector3(1.0, 0.0, 0.0)
	s.wildlife.moved.append(b.e.deer)
	s.wildlife._remove(b.e.deer)
	s.world.ice_holes[Vector2i(CAMP.x + 12, CAMP.z)] = 0.0
	s.ice.changed.emit()
	s.actions.fire_changed.emit(Vector2i(CAMP.x + 11, CAMP.z + 4), [0, 1, false])
	s.actions.drops_changed.emit(WorldData.chunk_key(CAMP.x, CAMP.z))
	c.settle()
	_check(c.heard(SECRETS).is_empty() and c.placed_at_base().is_empty(),
		"nor of what is done there: %s %s" % [c.heard(SECRETS), c.placed_at_base()])
	var shown := {}
	for e: Array in c.told:
		if e[0] in WORLD or e[0] == Protocol.DROPS:
			shown[e[0]] = true
	_check(shown.keys() == [Protocol.PLANS] and c.of(Protocol.PLANS) == [[[]]],
		"not even that something is done far off: %s" % [shown.keys()])


## The player's own things far off are on their map as it shows them: what stands where and a sign's words.
func _test_own() -> void:
	var b := _base()
	var s: Session = b.s
	var chest: Dictionary = s.placed.put("tools:chest", OWN, {"by": 1, "mark": "Mira the smith"})
	chest.items.add("materials:gold_bar", 5)
	var fire: Dictionary = s.placed.put("core:campfire", OWN + Vector3i(4, 0, 0), {"by": 1, "lit": true, "fuel": 30.0})
	var sign: Dictionary = s.placed.put("tools:sign", OWN + Vector3i(4, 0, 4), {"by": 1, "text": "Home"})
	var table: Dictionary = s.placed.put("tools:table", OWN + Vector3i(8, 0, 0), {"by": 1, "top": ["tools:gold_goblet"]})
	var c := Client.new(s, HERE, 1)
	c.settle()
	var own: Dictionary = c.placed.at(OWN)
	_check(c.placed.things.size() == 4 and own.items.is_empty() and own.by == 1 and not own.has("mark"),
		"a player's own chest far off is known as theirs, not what it holds nor who made it")
	_check(c.placed.at(fire.cell).lit == false and c.placed.at(sign.cell).text == "Home" and c.heard(SECRETS).is_empty(),
		"nor whether a fire burns; the words of a sign are on the map: %s" % [c.heard(SECRETS)])
	c.told.clear()
	chest.items.add("materials:silver_bar", 1)
	s.placed.put_out(fire)
	s.placed._renew_with(table, "top", [])
	c.settle()
	_check(c.of(Protocol.PROP).is_empty() and c.of(Protocol.PROP_GONE).is_empty() and c.heard(SECRETS).is_empty(),
		"what is done to them out of the map's sight is not told: %s" % [c.told])
	s.placed._renew_with(sign, "text", "Mill")
	s.placed._forget(s.placed.put("tools:sign", OWN + Vector3i(6, 0, 8), {"by": 1, "text": "Here"}))
	s.placed._forget(chest)
	var fresh: Dictionary = s.placed.put("tools:chest", OWN + Vector3i(12, 0, 0), {"by": 1})
	c.settle()
	_check(c.of(Protocol.PROP_GONE) == [[sign.cell, "tools:sign"], [OWN, "tools:chest"]] and c.of(Protocol.PROP).size() == 2
		and c.placed.at(sign.cell).text == "Mill" and c.placed.at(OWN).is_empty() and c.placed.at(fresh.cell).by == 1 and c.placed.things.size() == 4,
		"one set down, one taken away and a sign written anew are, one set down and taken at once is not: %s" % [c.of(Protocol.PROP_GONE)])
	c.told.clear()
	s.placed._forget(s.placed.at(table.cell))
	s.placed.put("tools:table", table.cell, {"by": 7})
	c.settle()
	_check(c.of(Protocol.PROP_GONE) == [[table.cell, "tools:table"]] and c.of(Protocol.PROP).is_empty() and c.placed.at(table.cell).is_empty(),
		"a table of the player's own a stranger set theirs in place of is gone, no more: %s" % [c.told])
	# A stranger's chest seen before, taken away since, and one of the player's own set down there.
	c.walk(NEAR)
	c.walk(HERE)
	s.placed._forget(b.e.chest)
	s.placed.put("tools:chest", CAMP, {"by": 1, "turn": 1})
	c.settle()
	_check(c.placed.at(CAMP).by == 1 and c.placed.at(CAMP).turn == 1 and c.placed.at(CAMP).items.is_empty(),
		"the player's own chest where a stranger's was seen is told as it stands")


## The land comes near: all that is there is told, once and as it is by then.
func _test_near() -> void:
	var b := _base()
	var s: Session = b.s
	var store: Dictionary = s.placed.put("tools:chest", CAMP + Vector3i(16, 0, 0), {"by": 1})
	store.items.add("materials:gold_bar", 5)
	var door: Dictionary = s.placed.put("tools:door", CAMP + Vector3i(16, 0, 4), {"by": 1, "open": true})
	var sign: Dictionary = s.placed.put("tools:sign", CAMP + Vector3i(16, 0, 8), {"by": 1, "text": "Home"})
	var c := Client.new(s, HERE, 1)
	c.settle()
	var chest: Dictionary = c.placed.at(store.cell)
	var bag = chest.items
	var again := []
	c.placed.renewed.connect(func(e: Dictionary, _whose: bool) -> void: again.append(e.item))
	store.items.add("materials:silver_bar", 1)
	s.placed.put_out(b.e.fire)
	c.told.clear()
	c.walk(NEAR)
	_check(_differs(s, c).is_empty() and c.placed.things.size() == s.placed.things.size() and c.placed.lights.size() == 1,
		"near the base the client holds it whole, each thing once: %s" % [_differs(s, c)])
	_check(is_same(c.placed.at(store.cell), chest) and is_same(chest.items, bag) and bag.count("materials:gold_bar") == 5
		and bag.count("materials:silver_bar") == 1 and c.placed.at(CAMP).by == MIRA and c.placed.at(CAMP).items.count("materials:gold_bar") == 5,
		"the player's own chest is the one the client had, filled in its place, with what was put in meanwhile; the stranger's is told whole")
	_check(c.placed.at(b.e.door.cell).open and not c.placed.at(b.e.fire.cell).lit and c.placed.at(b.e.note.cell).text == b.e.note.text
		and c.placed.at(b.e.books.cell).books == ["the diary"] and c.placed.at(b.e.table.cell).top[0] == "tools:gold_goblet",
		"the door is open, the fire is out, the note, the books and what lies on the table are there")
	again.sort()
	_check(again == ["tools:door"] and c.placed.at(door.cell).open and c.placed.at(sign.cell).text == "Home",
		"of the things known from afar what draws them looks again only at the one that looks otherwise: %s" % [again])
	_check(c.plans.cells == s.plans.cells and c.plans.things.size() == 1 and c.rest.cargo.get(b.e.raft.id, {}) == b.e.raft.items.to_dict()
		and c.rest.vessels[b.e.raft.id][4] == Vessels.ANOTHER, "the blueprint, the raft and its cargo are told, not whose the raft is")
	_check(c.land.squares == s.territory.squares and c.land.claims[b.e.claim].by == MIRA, "whose land it is, too")
	_check(c.wildlife.by_id(b.e.deer.id) != null and c.wildlife.by_id(b.e.deer.id).pos == b.e.deer.pos
		and c.rest.fires.keys() == [Vector2i(CAMP.x + 10, CAMP.z + 4)] and c.world.ice_holes.keys() == s.world.ice_holes.keys(),
		"and the animal, the forest fire and the hole in the ice")
	var order: Array = c.told.map(func(e: Array) -> String: return e[0])
	_check(order.find(Protocol.ANIMAL) >= 0 and order.find(Protocol.ANIMAL) < order.find(Protocol.SNAP)
		and order.find(Protocol.CHUNK) < order.find(Protocol.PROPS), "an animal is named before it moves, the land comes before its things")
	# Near, everything is told as it happens.
	c.told.clear()
	b.e.chest.items.add("animals:pearl", 1)
	var torch: Dictionary = s.placed.put_light("tools:torch", CAMP + Vector3i(10, 0, 4))
	s.plans.put_ghosts({CAMP + Vector3i(6, 0, 10): "materials:planks"})
	b.e.raft.items.add("animals:pearl", 2)
	var key := WorldData.chunk_key(CAMP.x, CAMP.z)
	s.actions.drops_changed.emit(key)
	c.flush()
	_check(_differs(s, c).is_empty() and c.of(Protocol.CHEST).size() == 1 and c.of(Protocol.PROP) == [[Placed.record(torch)]]
		and c.of(Protocol.PLAN_CELLS).size() == 1 and c.rest.cargo[b.e.raft.id] == b.e.raft.items.to_dict()
		and c.of(Protocol.DROPS) == [[key, s.world.drops[key]]],
		"what changes near the player is told at once: %s" % [_differs(s, c)])


## The player walks off and comes back: what is told only with its land goes with it, what stood there stays for the
## map as it was seen last, whatever became of it, till the player sees the place again.
func _test_back() -> void:
	var b := _base()
	var s: Session = b.s
	var c := Client.new(s, NEAR, 1)
	c.settle()
	var all: int = s.placed.things.size()
	_check(_differs(s, c).is_empty() and c.placed.things.size() == all and c.placed.lights.size() == 1, "joined at the base, all of it is told")
	_check(not c.plans.more_out_of_sight(), "the whole blueprint is in sight")
	c.told.clear()
	c.walk(HERE)
	_check(c.placed.lights.is_empty() and c.plans.cells.is_empty() and c.plans.things.is_empty() and c.plans.more_out_of_sight()
		and c.wildlife.by_id(b.e.deer.id) == null and c.rest.fires.is_empty() and c.world.ice_holes.is_empty(),
		"walked off, the client holds no lights, blueprint, animals, fires and ice of that land")
	_check(c.placed.things.size() == all and c.placed.at(CAMP).items.count("materials:gold_bar") == 5,
		"what stood there it remembers as it saw it")
	c.told.clear()
	b.e.chest.items.remove("materials:gold_bar", 4)
	s.placed.lit_changed.emit(b.e.fire)
	s.placed._forget(b.e.table)
	s.placed._renew_with(b.e.sign, "text", "Gone fishing")
	var fresh: Dictionary = s.placed.put("tools:big_chest", CAMP + Vector3i(0, 0, 8), {"by": MIRA})
	c.settle()
	_check(c.told.all(func(e: Array) -> bool: return not e[0] in WORLD) and c.placed.things.size() == all
		and c.placed.at(CAMP).items.count("materials:gold_bar") == 5 and c.placed.at(b.e.sign.cell).text == SIGN,
		"what others do there since is not told, the map keeps what the player saw: %s" % [c.told.map(func(e: Array) -> String: return e[0])])
	var again := []
	c.placed.renewed.connect(func(e: Dictionary, _whose: bool) -> void: again.append(e.item))
	c.walk(NEAR)
	var things: Array = []
	for list: Array in c.of(Protocol.PROPS):
		things.append_array(list[0].map(func(d: Dictionary) -> String: return d.item))
	things.sort()
	_check(_differs(s, c).is_empty() and c.placed.things.size() == all and c.placed.at(CAMP).items.count("materials:gold_bar") == 1 and c.placed.lights.size() == 1
		and c.plans.cells == s.plans.cells and c.plans._left.is_empty(), "back again, all is as it is now: %s" % [_differs(s, c)])
	_check(c.of(Protocol.PROP_GONE) == [[b.e.table.cell, "tools:table"]] and c.placed.at(fresh.cell).item == "tools:big_chest",
		"the table taken away meanwhile is gone, a chest stands in its place: %s" % [c.of(Protocol.PROP_GONE)])
	_check(things == ["core:campfire", "tools:big_chest", "tools:chest", "tools:sign", "tools:torch"] and again == ["tools:sign"],
		"only what changed meanwhile and the lights are told again, only what looks otherwise is drawn anew: %s, %s" % [things, again])


## Over a socket the trail of a beast goes with the beast: a hunter is told it near the base, whole again on the way back
## and on a new connection, and nothing of it far off.
func _test_trails() -> void:
	var b := _base()
	var s: Session = b.s
	var c := Client.new(s, HERE, 1)
	c.who.skills.gain("hunt", 1e6)
	c.settle()
	var hunt := func() -> void:
		for i in 40:
			s.ways.step()
			c.link._trails_sent = -1.0
			c.flush()
	hunt.call()
	_check(c.of(Protocol.TRAIL).is_empty() and s.ways._ways.is_empty(), "far from the base the trails there are not told, nor kept")
	c.walk(NEAR)
	hunt.call()
	var way = s.ways.of(b.e.deer)
	var deer = c.wildlife.by_id(b.e.deer.id)
	_check(way != null and c.of(Protocol.TRAIL).size() == 1 and deer.way != null and deer.way.points == way.points.slice(-deer.way.points.size())
		and deer.way.points.size() > 10, "near it a hunter is told the way the deer came by")
	c.walk(HERE)
	c.told.clear()
	s.wildlife.stepped.emit(b.e.deer, b.e.deer.pos + Vector3(0.0, 0.0, 2.0), Vector2.DOWN, true, 1.0)
	hunt.call()
	_check(c.told.is_empty() or c.of(Protocol.TRAIL).is_empty() and c.placed_at_base().is_empty(), "walked off, nothing of where it goes on")
	c.walk(NEAR)
	hunt.call()
	deer = c.wildlife.by_id(b.e.deer.id)
	_check(c.of(Protocol.TRAIL).size() == 1 and deer.way.points == way.points.slice(-deer.way.points.size())
		and deer.way.points[-1].z == b.e.deer.pos.z + 2.0, "back again, all of it, with where it went meanwhile")
	c.link.rejoin()
	c.forget()
	c.settle()
	hunt.call()
	deer = c.wildlife.by_id(b.e.deer.id)
	_check(deer.way != null and deer.way.end() == way.end(), "and so on a new connection")


## A boat belongs to whoever rowed it last: theirs and their team's are on the map wherever they go, a stranger's only
## where it was seen.
func _test_boats() -> void:
	var b := _base()
	var s: Session = b.s
	var boats = s.actions.vessels
	var here := func(c: Vector3i) -> Vector3: return Vector3(c) * WorldData.CELL
	var own: Dictionary = boats.launch("tools:raft", here.call(OWN), 0.0, 1)
	own.items.add("materials:gold_bar", 1)
	var old: Dictionary = boats.launch("tools:boat", here.call(OWN + Vector3i(8, 0, 0)), 0.0, Vessels.NOBODY)
	var c := Client.new(s, HERE, 1)
	c.settle()
	_check(c.rest.vessels.keys() == [own.id, old.id] and c.rest.vessels[own.id] == [own.id, "tools:raft", own.at, 0.0, 1] and c.rest.cargo.is_empty(),
		"the player's own raft far off is told, not what it carries, and a boat of before owners were kept: %s" % [c.rest.vessels])
	c.told.clear()
	boats.move(own, here.call(OWN + Vector3i(2, 0, 0)), 0.0)
	boats.move(b.e.raft, here.call(CAMP + Vector3i(2, 0, 12)), 0.0)
	c.settle()
	_check(c.of(Protocol.VESSEL) == [Array(boats.record(own))], "it is told as it goes, a stranger's is not")
	c.told.clear()
	var mira := Client.new(s, Vector3(CAMP), MIRA)
	mira.who.inventory.add("tools:raft", 1)
	_check(s.actions._launch(mira.who, "tools:raft", here.call(CAMP + Vector3i(6, 0, 12)), Vector2.DOWN) and boats.of(mira.who.vessel).by == MIRA,
		"one launched is of whoever launched it")
	s.actions.leave_boat(mira.who, here.call(CAMP))
	mira.link.leave()
	c.settle()
	_check(c.of(Protocol.VESSEL).is_empty(), "that a stranger launched one is not told: %s" % [c.of(Protocol.VESSEL)])
	c.told.clear()
	boats.take_oars(own, MIRA)
	boats.move(own, here.call(OWN + Vector3i(40, 0, 0)), 0.0)
	c.settle()
	_check(c.of(Protocol.VESSEL).is_empty() and c.rest.vessels[own.id][2] == here.call(OWN + Vector3i(2, 0, 0)),
		"rowed off by a stranger, it stays on the map where the player knew it")
	c.walk(Vector3(OWN))
	_check(c.rest.vessels.has(b.e.raft.id) and c.rest.vessels[own.id][2] == own.at and c.rest.cargo[own.id] == own.items.to_dict(),
		"near they see where it is now, and the other one")
	c.told.clear()
	boats.move(b.e.raft, here.call(Vector3i(LAND.x + 60, 1, 24)), 0.0)
	c.settle()
	_check(c.of(Protocol.VESSEL_GONE) == [[b.e.raft.id]], "one that sails out of sight is gone: %s" % [c.of(Protocol.VESSEL_GONE)])
	c.walk(HERE)
	_check(c.rest.vessels.has(own.id), "one moored where the player leaves it stays on the map")
	c.told.clear()
	boats.remove(own.id)
	c.settle()
	_check(c.of(Protocol.VESSEL_GONE).is_empty() and c.rest.vessels.has(own.id), "that it is gone is not told from afar")
	c.walk(Vector3(OWN))
	_check(not c.rest.vessels.has(own.id), "come back, the player sees that it is gone")


## Whose land it is: the player's own is told wherever it lies, a stranger's once its chunk is, and it stays on the map
## as it was seen last.
func _test_land() -> void:
	var b := _base()
	var s: Session = b.s
	var t: Territory = s.territory
	var sq := func(c: Vector3i) -> Vector2i: return Territory.square_of(c)
	var own := t.add_claim(1, {"cell": OWN}, "Tom")
	t._assign([sq.call(OWN) + Vector2i(1, 0)], own)
	var c := Client.new(s, HERE, 1)
	c.settle()
	_check(c.land.claims.keys() == [own] and c.land.squares.size() == 2, "the player's own land far off is on their map, a stranger's is not")
	c.told.clear()
	t._assign([sq.call(OWN) + Vector2i(1, 0)], b.e.claim)
	c.settle()
	_check(c.of(Protocol.SQUARES) == [[[[sq.call(OWN) + Vector2i(1, 0), 0]], false]] and c.land.claims.keys() == [own],
		"a square of it lost is told, not to whom: %s" % [c.of(Protocol.SQUARES)])
	c.walk(NEAR)
	_check(c.land.squares == t.squares and c.land.claims.size() == 2, "near, all the land in sight is known")
	c.walk(HERE)
	c.told.clear()
	var seen: Dictionary = c.land.squares.duplicate()
	t._assign([sq.call(CAMP) + Vector2i(7, 0)], 0)
	t.set_color(MIRA, 5)
	c.settle()
	_check(c.of(Protocol.CLAIMS).is_empty() and c.of(Protocol.SQUARES).is_empty() and c.land.squares == seen and c.land.color_of(MIRA) != 5,
		"what becomes of a stranger's land out of sight is not told")
	t._drop(b.e.claim)
	c.settle()
	_check(c.land.claims.has(b.e.claim) and c.land.squares == seen, "nor that it was given up")
	c.walk(NEAR)
	_check(c.land.claims.keys() == [own] and c.land.squares == t.squares, "come back, the player sees that it is free: %s" % [c.land.squares])


## The connection lost and made again (PlayerLink.rejoin): the new client knows nothing, so all near is told anew.
func _test_rejoin() -> void:
	var b := _base()
	var s: Session = b.s
	var c := Client.new(s, NEAR, 1)
	c.settle()
	c.link.rejoin()
	c.forget()
	c.settle()
	_check(_differs(s, c).is_empty() and c.placed.things.size() == s.placed.things.size() and c.placed.lights.size() == 1
		and c.plans.cells == s.plans.cells and c.rest.cargo.size() == 1 and c.rest.fires.size() == 1
		and c.world.ice_holes.keys() == s.world.ice_holes.keys() and c.wildlife.by_id(b.e.deer.id) != null
		and c.rest.vessels.size() == 1 and c.land.squares == s.territory.squares and c.land.claims.size() == 1,
		"come back over a new connection, the player is told all there is near again: %s" % [_differs(s, c)])


## Once all that is in a chunk is told, the client is told so, once for each that came (Protocol.SEEN).
func _test_told_whole() -> void:
	var b := _base()
	var s: Session = b.s
	for i in 40:
		s.placed.put("tools:chest", CAMP + Vector3i(-8 + i % 8 * 2, 3 + i / 8 * 2, 14), {"by": MIRA}).items.add("resources:branch", 1)
	var c := Client.new(s, HERE, 1)
	c.settle()
	c.told.clear()
	c.walk(NEAR)
	var came: Array = c.of(Protocol.CHUNK).map(func(a: Array) -> Vector2i: return a[0])
	var whole := []
	for list: Array in c.of(Protocol.SEEN):
		whole.append_array(list)
	came.sort()
	whole.sort()
	_check(not came.is_empty() and whole == came, "each chunk that came is told to be whole once: %d of %d" % [whole.size(), came.size()])
	# Nothing of a chunk comes after it: the things, the lights, the land, the boats, the blueprint.
	var late := {}
	var done := {}
	for e: Array in c.told:
		if e[0] == Protocol.SEEN:
			for key: Vector2i in e[1]:
				done[key] = true
			continue
		var cells := []
		match e[0]:
			Protocol.PROPS:
				cells = e[1][0].map(func(d: Dictionary) -> Vector2i: return Vector2i(d.cell[0], d.cell[2]))
			Protocol.PROP:
				cells = [Vector2i(e[1][0].cell[0], e[1][0].cell[2])]
			Protocol.SQUARES:
				cells = e[1][0].map(func(q: Array) -> Vector2i: return q[0] * Territory.SQUARE)
			Protocol.VESSEL:
				cells = [Vector2i(floori(e[1][2].x / WorldData.CELL), floori(e[1][2].z / WorldData.CELL))]
			Protocol.PLAN_CELLS:
				cells = e[1][0].map(func(v: Vector3i) -> Vector2i: return Vector2i(v.x, v.z)) if e[1][0] is Array else []
		for cell: Vector2i in cells:
			if done.has(WorldData.chunk_key(cell.x, cell.y)):
				late[e[0]] = cell
	_check(late.is_empty(), "nothing that stands, floats or is claimed in a chunk is told after it: %s" % late)
	c.walk(HERE)
	c.told.clear()
	c.walk(NEAR)
	_check(WorldData.chunk_key(CAMP.x, CAMP.z) in c.of(Protocol.SEEN).reduce(func(all: Array, list: Array) -> Array: return all + list, []),
		"a chunk let go and come again is told whole again")
	# Said a flush after the last of it, so it may still be to say when the player joins anew: it is not said to a game
	# that holds nothing yet.
	c.walk(HERE)
	c.who.teleport(NEAR * WorldData.CELL)
	for i in 600:
		c.flush()
		if not c.link._whole.is_empty():
			break
	_check(not c.link._whole.is_empty(), "a chunk is told whole, and not said so yet")
	c.link.rejoin()
	c.forget()
	c.flush()
	_check(c.of(Protocol.SEEN).is_empty(), "what the game before was told is not said to the one that joined anew: %s" % [c.of(Protocol.SEEN)])
	# Passing by: the chests are let go of before all of them were told.
	var home := WorldData.chunk_key(CAMP.x + 6, CAMP.z + 14)
	var by := Client.new(s, HERE, 3)
	by.settle()
	by.told.clear()
	by.who.teleport(NEAR * WorldData.CELL)
	for i in 600:
		by.flush()
		if by.link._sent.has(home) and home in by.link._full_left:
			break
	_check(by.link._sent.has(home) and by.link._full_left.find(home, by.link._full_next) >= 0, "the chests are still being told")
	by.walk(HERE)
	_check(not home in by.of(Protocol.SEEN).reduce(func(all: Array, list: Array) -> Array: return all + list, []),
		"a chunk let go of before all in it was told is not told to be whole")
	var here := Client.new(s, NEAR, 2, false)
	here.settle()
	_check(here.of(Protocol.SEEN).is_empty(), "over the loop, where all is told, it is not said")


## What the player saw of a stranger's stays on their map over a new connection (Seen, queue 2ю item 3): on the next visit the
## server says nothing of the base far off, the map has it as it was seen last; come near, it is as the server tells it.
func _test_seen() -> void:
	var b := _base()
	var s: Session = b.s
	s.placed.put("tools:chest", CAMP + Vector3i(16, 0, 0), {"by": 1})
	s.placed.put("tools:chest", OWN, {"by": 1})
	var c := Client.new(s, NEAR, 1)
	c.remember()
	c.settle()
	c.eyes.look_at_boats(c)
	var stood: Array = s.placed.things.filter(func(e: Dictionary) -> bool: return e.get("by") != 1).map(func(e: Dictionary) -> String: return e.item)
	stood.sort()
	_check(c.seen.shown()[0].is_empty(), "nothing is remembered of a place in sight: the server tells it")
	# The next visit, far from the base, which has changed meanwhile.
	var kept: Dictionary = c.seen.pack()
	s.placed._forget(b.e.chest)
	s.placed.put("tools:bookcase", CAMP + Vector3i(0, 3, 0), {"by": MIRA})
	s.placed._forget(b.e.sign)
	s.territory._assign([Vector2i(CAMP.x / 2 + 8, CAMP.z / 2)], 0)
	c.who.teleport(HERE * WorldData.CELL)
	c.link.rejoin()
	c.forget()
	c.remember(kept)
	c.settle()
	c.eyes.look_at_boats(c)
	_check(c.heard(SECRETS).is_empty() and c.marks() == stood, "of the base only the map knows: %s for %s" % [c.marks(), stood])
	_check(c.seen.shown()[1] == [[Vector2i(b.e.sign.cell.x + 1, b.e.sign.cell.z + 1), SIGN]], "with the words of its sign: %s" % [c.seen.shown()[1]])
	_check(c.seen.claim_on(Vector2i(CAMP.x / 2 + 8, CAMP.z / 2)) == b.e.claim and c.seen.color_of(b.e.claim) == s.territory.color_of(MIRA)
		and c.seen.color_at(b.e.post.cell) >= 0 and c.seen.color_at(b.e.post.cell + Vector3i(0, 20, 0)) == -1
		and c.seen.color_at(OWN) == -1, "and whose land it was")
	_check(c.seen.boats_left(c.eyes.boats.vessels) == [["tools:raft", b.e.raft.at]] and c.seen.boats_left({b.e.raft.id: {}}).is_empty(),
		"and where the raft lay, till the server tells of it")
	_check(c.placed.things.size() == 2 and c.land.squares.is_empty(), "in the client's world none of it stands")
	_check(c.seen.pack() == kept, "a visit that comes nowhere near keeps it all for the next")
	var home := WorldData.chunk_key(CAMP.x, CAMP.z)
	for junk: Variant in [null, 5, "x", {home: true}, [null, 5, "x", Vector3i(home.x, home.y, 0), Vector2(home), [home]], Array(range(5000), TYPE_NIL, "", null) + [home]]:
		c._on_event(Protocol.SEEN, junk)
	_check(c.seen.pack() == kept, "nor does a word of the server's that is no list of chunks take any of it")
	# Near, the server's word takes its place.
	var told := []
	c.seen.changed.connect(func() -> void: told.append(1))
	c.walk(NEAR)
	c.eyes.look_at_boats(c)
	_check(not told.is_empty() and c.marks().is_empty() and c.seen.shown()[1].is_empty() and c.seen.land.is_empty()
		and c.seen.boats_left({}).is_empty(), "near the base nothing of it is remembered any more")
	var now: Dictionary = c.seen.pack()
	var things := _cells(now)
	_check(not things.has(b.e.chest.cell) and things.has(CAMP + Vector3i(0, 3, 0)) and things.size() == stood.size() - 1
		and not things.has(CAMP + Vector3i(16, 0, 0)) and not things.has(b.e.torch.cell),
		"and the next visit will have it as it stood by now, without the player's own and the lights: %d of %d" % [things.size(), stood.size()])
	_check(now.claims.keys() == [b.e.claim] and now.land.values()[0].size() == 2 and now.boats.size() == 1, "its land and raft too")
	# Seen from afar no more, what becomes of it is not known.
	c.walk(HERE)
	s.placed._forget(b.e.table)
	c.settle()
	_check(c.seen.pack() == now, "what was taken away out of sight stays as it was seen")
	# In sight, each change is remembered; the player's own land and boat are not, being told wherever they are, nor a boat
	# told of (a teammate's) where the player has not been.
	c.walk(NEAR)
	c.seen.pack()
	s.placed.put("tools:chest", CAMP + Vector3i(4, 3, 0), {"by": MIRA})
	s.placed._forget(s.placed.at(CAMP + Vector3i(0, 3, 0)))
	s.territory._assign([Vector2i(CAMP.x / 2 + 7, CAMP.z / 2)], 0)
	s.territory.set_color(MIRA, 5)
	s.territory.add_claim(1, s.placed.put("tools:boundary_post", CAMP + Vector3i(20, 0, 0), {"by": 1}))
	s.actions.vessels.launch("tools:raft", Vector3(CAMP + Vector3i(2, 0, 14)) * WorldData.CELL, 0.0, 1)
	c.settle()
	c.eyes.look_at_boats(c)
	c.eyes.boats.vessels[99] = {"item": "tools:raft", "at": Vector3(130.0, 1.0, 24.0) * WorldData.CELL, "by": MIRA}
	now = c.seen.pack()
	things = _cells(now)
	_check(things.has(CAMP + Vector3i(4, 3, 0)) and not things.has(CAMP + Vector3i(0, 3, 0)) and not things.has(b.e.table.cell)
		and now.claims == {b.e.claim: [MIRA, 5, b.e.post.cell]} and now.land.values().map(func(sq: Dictionary) -> int: return sq.size()) == [1],
		"what changed in sight is remembered as it came to be: %s, %s" % [now.claims, now.land])
	_check(now.boats.values().map(func(d: Dictionary) -> Array: return d.keys()) == [[b.e.raft.id]] and now.boats.values()[0][b.e.raft.id][1] == b.e.raft.at,
		"of the boats the stranger's seen alone: %s" % now.boats)
	c.seen.take({"land": {Vector2i(50, 50): {Vector2i(400, 400): b.e.claim}}, "claims": {b.e.claim: [MIRA, 2, b.e.post.cell]}})
	_check(c.seen.pack().claims[b.e.claim][1] == 5, "their land seen elsewhere long ago is in the colour they have now")


## The things of `kept` (Seen.pack) by their cells.
static func _cells(kept: Dictionary) -> Dictionary:
	var out := {}
	for list: Array in kept.things.values():
		for t: Array in list:
			out[t[1]] = t
	return out


## The things of a teammate are told wherever they are, and are not drawn twice; those that were left in the world by
## number 0 are the host's own. What a file may hold is checked, and only so much is kept.
func _test_seen_ours() -> void:
	var b := _base()
	var s: Session = b.s
	s.placed.put("tools:big_chest", CAMP + Vector3i(16, 0, 0), {"by": 0})
	var c := Client.new(s, NEAR, 1)
	c.remember()
	c.settle()
	c.eyes.look_at_boats(c)
	var kept: Dictionary = c.seen.pack()
	# Whose a boat is, is told of the team's.
	kept.boats.values()[0][b.e.raft.id][2] = MIRA
	c.forget()
	c.remember(kept)
	var all: int = c.marks().size()
	_check(c.seen.boats_left({}).size() == 1 and c.seen.color_of(b.e.claim) >= 0, "a stranger's boat and land are on the map")
	c.eyes.team.list = [[1, "Tom"], [MIRA, "Mira"]]
	c.eyes.team.changed.emit()
	_check(c.marks().size() == all - 3 and c.seen.shown()[1].is_empty() and c.seen.color_of(b.e.claim) == -1
		and c.seen.boats_left({}).is_empty(), "a teammate's things, land and boat are the server's to tell: %d of %d" % [c.marks().size(), all])
	_check(c.seen.pack() == kept, "but they are kept: the team may part")
	c.eyes.team.list = []
	c.eyes.team.changed.emit()
	_check(c.marks().size() == all, "and are drawn again when it does")
	var host := Client.new(s, NEAR, 2)
	host.eyes = Eyes.new(host)
	host.eyes.link.hosted = s
	host.seen = Seen.new(host.eyes)
	host.seen.watch()
	host.settle()
	_check(host.seen.pack().things.values().all(func(l: Array) -> bool: return l.all(func(t: Array) -> bool: return t[2] != 0)),
		"what single player left in the world is the host's own")
	c.seen.take({"things": {Vector2i.ZERO: [["tools:chest", Vector3i.ONE, 7], ["no:such", Vector3i.ONE, 7], ["tools:chest", 5, 7], 3, []],
		"x": [["tools:chest", Vector3i.ONE, 7]], Vector2i.ONE: 5}, "claims": {3: [7, 99, Vector3i.ONE], 4: [7], "5": [7, 1, Vector3i.ONE]},
		"land": {Vector2i.ZERO: {Vector2i.ZERO: 3, Vector2i.ONE: 4, 5: 3}, 3: {}}, "boats": {Vector2i.ZERO: {1: ["tools:raft", Vector3(NAN, 0, 0), 7],
		2: ["tools:raft", Vector3.ZERO, 7], "3": []}}})
	_check(c.seen.things == {Vector2i.ZERO: [["tools:chest", Vector3i.ONE, 7]]} and c.seen.land == {Vector2i.ZERO: {Vector2i.ZERO: 3}}
		and c.seen.claims == {3: [7, Territory.COLORS - 1, Vector3i.ONE]} and c.seen.boats == {Vector2i.ZERO: {2: ["tools:raft", Vector3.ZERO, 7]}},
		"what is no memory of the kind is left: %s" % [[c.seen.things, c.seen.land, c.seen.claims, c.seen.boats]])
	var many := {"things": {}}
	for i in 100:
		var list := []
		for k in 50:
			list.append(["tools:chest", Vector3i(i * WorldData.CHUNK, 1, k), 7])
		many.things[Vector2i(i, 0)] = list
	c.seen.take(many)
	var left: Dictionary = c.seen.pack().things
	var count := 0
	for list: Array in left.values():
		count += list.size()
	_check(count <= Seen.THINGS_MOST and count > Seen.THINGS_MOST - 50 and left.has(Vector2i(99, 0)) and not left.has(Vector2i.ZERO),
		"only so much is kept, what was seen last: %d" % count)


## A big store comes a part a flush, whole and in the state it is in when its turn comes.
func _test_many() -> void:
	var b := _base()
	var s: Session = b.s
	var chests := []
	for y in [2, 4, 6, 8]:
		for i in 60:
			chests.append(s.placed.put("tools:chest", Vector3i(CAMP.x - 8 + i % 12 * 2, y, CAMP.z + 10 + i / 12 * 2), {"by": 1 if i % 2 == 0 else MIRA}))
	for e: Dictionary in chests:
		e.items.add("resources:branch", 1)
	var c := Client.new(s, HERE, 1)
	c.settle()
	_check(c.placed.things.size() == chests.size() / 2 and c.heard(["resources:branch"]).is_empty(),
		"the player's own chests of a big store are on the map, not what they hold: %d" % c.placed.things.size())
	c.told.clear()
	c.who.teleport(NEAR * WorldData.CELL)
	var most := 0
	var gone: Dictionary = {}
	var late: Dictionary = {}
	for i in 600:
		var before: int = c.of(Protocol.PROPS).size()
		c.flush()
		for list: Array in c.of(Protocol.PROPS).slice(before):
			most = maxi(most, list[0].filter(func(d: Dictionary) -> bool: return d.has("items")).size())
		var waiting: Array = c.link._full_left.filter(func(e: Variant) -> bool: return e is Dictionary and e.item == "tools:chest")
		if gone.is_empty() and waiting.size() > 1:
			# One is taken out of the world and one filled while they wait for their turn.
			gone = waiting[-1]
			late = waiting[-2]
			s.placed._forget(gone)
			late.items.add("animals:pearl", 9)
		if c.link._zone_full and c.link._full_left.is_empty():
			break
	_check(most > 1 and most <= PlayerLink.FULL_MOST / PlayerLink.FULL_HEAVY, "a flush tells of a few stores at most: %d" % most)
	_check(not gone.is_empty() and c.placed._known(Placed.record(gone)).is_empty() and _differs(s, c).is_empty()
		and c.placed._known(Placed.record(late)).items.count("animals:pearl") == 9 and c.placed.things.size() == s.placed.things.size(),
		"all are told in the end, as they are then, without the one taken out: %s" % [_differs(s, c).slice(0, 2)])


## The things, the boats and the land of a player's team are told as theirs wherever they are; those of one no longer of
## it stay on the map as they were.
func _test_mates() -> void:
	var b := _base()
	var s: Session = b.s
	var c := Client.new(s, HERE, 1)
	c.settle()
	_check(c.placed.things.is_empty() and c.rest.vessels.is_empty() and c.land.claims.is_empty(), "a stranger's base is not known")
	s.teams.invite(MIRA, "Mira", 1, 0.0)
	_check(s.teams.accept(1, "Tom", MIRA, 0.0) and s.teams.together(1, MIRA), "the two make a team")
	c.settle()
	var hers: Array = s.placed.things.filter(func(e: Dictionary) -> bool: return e.get("by") == MIRA)
	_check(c.placed.things.size() == hers.size() and c.placed.at(CAMP).get("by") == MIRA and c.placed.at(CAMP).items.is_empty()
		and c.rest.vessels.has(b.e.raft.id) and c.rest.cargo.is_empty() and c.land.claims.has(b.e.claim) and c.land.squares == s.territory.squares,
		"in a team, the other's things, raft and land are on the map, what they hold is not told")
	c.told.clear()
	s.teams.leave(1)
	c.settle()
	s.placed._forget(b.e.sign)
	s.actions.vessels.move(b.e.raft, b.e.raft.at + Vector3(3.0, 0.0, 0.0), 0.0)
	s.territory._drop(b.e.claim)
	c.settle()
	_check(c.of(Protocol.PROP_GONE).is_empty() and c.of(Protocol.VESSEL).is_empty() and c.of(Protocol.SQUARES).is_empty()
		and c.placed.things.size() == hers.size() and c.land.claims.has(b.e.claim),
		"out of the team, the map keeps what it had, nothing more is told: %s" % [c.told.map(func(e: Array) -> String: return e[0])])
	c.walk(NEAR)
	_check(_differs(s, c).is_empty() and c.placed.at(b.e.sign.cell).is_empty() and c.land.claims.is_empty() and c.land.squares.is_empty()
		and c.rest.vessels[b.e.raft.id][2] == b.e.raft.at, "come there, the player sees what became of it: %s" % [_differs(s, c)])


## What single player left in a world opened as a server, number 0's, is told of wherever it is to the server's owner as
## soon as it is known who that is, and to their team; to nobody else.
func _test_owner() -> void:
	var b := _base()
	var s: Session = b.s
	s.placed.put("tools:chest", OWN, {"by": 0}).items.add("materials:gold_bar", 5)
	var claim: int = s.territory.add_claim(0, s.placed.put("tools:boundary_post", OWN + Vector3i(4, 0, 0), {"by": 0}), "")
	s.territory._assign([Vector2i(OWN.x / 2, OWN.z / 2)], claim)
	var raft: Dictionary = s.actions.vessels.launch("tools:raft", Vector3(OWN + Vector3i(0, 0, 8)) * WorldData.CELL, 0.0, 0)
	var knows := func(c: Client) -> bool:
		return c.placed.things.size() == 2 and c.placed.at(OWN).items.is_empty() and c.land.claims.keys() == [claim] \
			and c.rest.vessels.keys() == [raft.id] and c.heard(["materials:gold_bar", SIGN]).is_empty()
	var nothing := func(c: Client) -> bool:
		return c.placed.things.is_empty() and c.land.claims.is_empty() and c.rest.vessels.is_empty()
	var host := Client.new(s, HERE, 1)
	var guest := Client.new(s, HERE, 2)
	host.settle()
	guest.settle()
	_check(nothing.call(host) and nothing.call(guest), "whose the things of single player are is not known yet")
	s.own(1)
	host.settle()
	guest.settle()
	_check(knows.call(host) and nothing.call(guest), "the server's owner has them on the map, nobody else")
	host.link.rejoin()
	host.forget()
	host.settle()
	_check(knows.call(host), "joined again, too")
	s.teams.invite(1, "Host", 2, 0.0)
	s.teams.accept(2, "Guest", 1, 0.0)
	guest.settle()
	_check(knows.call(guest), "the owner's team has them as well")


## The cross where a player died, set when their sack's days are over, is on their own map wherever they are.
func _test_grave() -> void:
	var s: Session = _base().s
	var c := Client.new(s, HERE, 1)
	var other := Client.new(s, HERE, 2)
	c.who.teleport(Vector3(OWN) * WorldData.CELL)
	c.who.inventory.add("materials:stone", 3)
	c.who.die()
	c.who.revive(HERE * WorldData.CELL)
	c.walk(HERE)
	other.settle()
	s.clock.day += ceili(c.who.SACK_DAYS) + 1
	s.look_at_sacks()
	c.settle()
	other.settle()
	var crosses: Array = s.placed.things.filter(Placed.is_grave)
	_check(crosses.size() == 1 and c.placed.things.size() == 1 and Placed.is_grave(c.placed.at(crosses[0].cell)),
		"a player's own cross far off is on their map: %d" % c.placed.things.size())
	_check(other.placed.things.is_empty(), "another's is not")


## The camp of the start, which nobody set down and by which everybody comes back to life, is on every player's map wherever
## they are; nobody's other things are not.
func _test_start() -> void:
	var b := _base()
	var s: Session = b.s
	s.placed._forget(b.e.fire)
	s.placed.start_camp(Vector3(OWN) * WorldData.CELL)
	var camp: Array = s.placed.things.slice(-Starts.START.camp.size())
	for e: Dictionary in camp:
		if e.items != null:
			e.items.add("materials:gold_bar", 5)
	s.placed.put("tools:table", OWN + Vector3i(12, 0, 12))
	s.placed.put("tools:chest", CAMP + Vector3i(16, 0, 0))
	var c := Client.new(s, HERE, 1)
	c.who.find_home(s.placed)
	c.settle()
	_check(camp.size() == 2 and c.placed.things.size() == 2 and camp.all(func(e: Dictionary) -> bool: return c.placed.at(e.cell).get("item") == e.item)
		and c.heard(SECRETS).is_empty(), "the campfire and the chest of the start are known far off, not what it holds: %s" % [c.placed.things])
	c.told.clear()
	s.teams.invite(MIRA, "Mira", 1, 0.0)
	s.teams.accept(1, "Tom", MIRA, 0.0)
	s.placed._forget(camp[1])
	c.settle()
	_check(c.of(Protocol.PROP_GONE) == [[camp[1].cell, camp[1].item]] and not c.placed.at(camp[0].cell).is_empty(), "taken away, the chest is off the map")


## In single player the client reads the server's world itself: all of it is told on joining, as before.
func _test_loop() -> void:
	var b := _base()
	var s: Session = b.s
	var c := Client.new(s, HERE, 1, false)
	for i in 4:
		c.flush()
	_check(c.placed.things.size() == s.placed.things.size() and c.placed.lights.size() == 1 and c.placed.at(CAMP).items.count("materials:gold_bar") == 5
		and c.plans.cells == s.plans.cells and c.rest.cargo.has(b.e.raft.id) and c.wildlife.by_id(b.e.deer.id) != null and c.placed.at(CAMP).by == MIRA
		and c.land.squares == s.territory.squares and c.land.claims.size() == 1,
		"the loop inside the game tells everything on joining")
