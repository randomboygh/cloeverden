extends "res://tests/unit/test_case.gd"
## What a client over a socket is told of the land its player does not see (queue 2э, Protocol 15): of what stands
## there only what the map shows, and nothing at all of the lights, the blueprint, the cargo, the animals, the fires
## and the ice; all of it once the land comes near (PlayerLink._near_events, Placed.far_record, RemotePlaced._fill,
## Plans.forget_chunk). The client here is the game's own mirror over the copies it feeds.

const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Connection := preload("res://src/client/net/connection.gd")
const LocalHost := preload("res://src/client/net/local_host.gd")
const Mirror := preload("res://src/client/net/mirror.gd")
const RemotePlaced := preload("res://src/client/net/remote_placed.gd")
const RemoteWildlife := preload("res://src/client/net/remote_wildlife.gd")
const Notes := preload("res://src/shared/game/notes.gd")
const Plans := preload("res://src/shared/game/plans.gd")

## The land: a strip of stone, the players' first camp at its west end, the base by CAMP out of their sight.
const LAND := Vector2i(288, 48)
const HERE := Vector3(24.5, 1.0, 24.5)
const CAMP := Vector3i(248, 1, 24)
## What stands, lies, burns and swims at the base and is on no map: none of these words may reach a client far off.
const SECRETS: Array[String] = ["materials:gold_bar", "materials:silver_bar", "animals:pearl", "tools:torch",
	"tools:gold_goblet", "materials:planks", "tools:stone_bed", "animals:deer", "under the third stone", "Old Tom",
	"the diary", "Mira the smith"]
const SIGN := "Mira's yard"
## The events of the world the copies are fed with; the others are of the player, their team and the menus.
const WORLD: Array[String] = [Protocol.PROPS, Protocol.PROP, Protocol.PROP_GONE, Protocol.PROP_LIT, Protocol.PROP_OPENED,
	Protocol.PROP_FUEL, Protocol.PROP_WATER, Protocol.PROP_MELT, Protocol.CHEST, Protocol.PLANS, Protocol.PLAN_CELLS,
	Protocol.GHOST_THING, Protocol.GHOST_THING_GONE, Protocol.VESSELS, Protocol.VESSEL, Protocol.VESSEL_GONE,
	Protocol.VESSEL_CARGO, Protocol.ANIMAL, Protocol.ANIMAL_GONE, Protocol.SNAP, Protocol.FIRES, Protocol.ICE_HOLES,
	Protocol.CHUNK, Protocol.FORGET]


func run() -> void:
	_test_index()
	_test_far()
	_test_near()
	_test_back()
	_test_rejoin()
	_test_many()
	_test_mates()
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

	func take_all(_list: Array) -> void:
		pass

	func take(_args: Array) -> void:
		pass

	func take_gone(_id: int) -> void:
		pass

	func take_cargo(args: Array) -> void:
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
	var rest := Rest.new()
	var world_maker = rest
	var chunks = rest
	var boats = rest
	var actions = rest
	var effects = rest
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

	## The copies as a game just started holds them, and nothing told yet.
	func forget() -> void:
		told.clear()
		world = WorldData.new(40, Vector2i(16, 16))
		placed = RemotePlaced.new()
		placed.world = world
		plans = Plans.new()
		wildlife = RemoteWildlife.new()
		rest.chunks.clear()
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


## A session on LAND with a base by CAMP holding every kind of thing the map does not show; "e" are its things by name.
func _base() -> Dictionary:
	var w := WorldData.new(40, LAND)
	for z in LAND.y:
		for x in LAND.x:
			w.set_cell(x, 0, z, Mat.STONE)
	var s := Session.new(w, Made.new(), Clock.new(), Rules.of({}), _placed(w))
	var e := {}
	e.chest = s.placed.put("tools:chest", CAMP, {"by": 7, "mark": "Mira the smith"})
	e.chest.items.add("materials:gold_bar", 5)
	e.fire = s.placed.put("core:campfire", CAMP + Vector3i(4, 0, 0), {"lit": true, "fuel": 30.0})
	e.door = s.placed.put("tools:door", CAMP + Vector3i(0, 0, 4), {"open": true, "turn": 1})
	e.sign = s.placed.put("tools:sign", CAMP + Vector3i(4, 0, 4), {"text": SIGN, "turn": 2})
	e.note = s.placed.put("tools:note", CAMP + Vector3i(6, 0, 4), {"text": Notes.make("tools:note", 7, "Mira", "under the third stone")})
	e.table = s.placed.put("tools:table", CAMP + Vector3i(0, 0, 8), {"top": ["tools:gold_goblet"]})
	e.books = s.placed.put("tools:bookcase", CAMP + Vector3i(8, 0, 0), {"books": ["the diary"]})
	e.torch = s.placed.put_light("tools:torch", CAMP + Vector3i(8, 0, 4))
	e.raft = s.actions.vessels.launch("tools:raft", Vector3(CAMP + Vector3i(0, 0, 12)) * WorldData.CELL, 0.0)
	e.raft.items.add("materials:silver_bar", 3)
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


## A player who joins far from a base, and what is told of it while they stay there.
func _test_far() -> void:
	var b := _base()
	var s: Session = b.s
	var c := Client.new(s, HERE, 1)
	c.settle()
	_check(c.link._zone_full and c.rest.chunks.size() > 20 and not c.rest.chunks.has(WorldData.chunk_key(CAMP.x, CAMP.z)),
		"the land round the player is told, the base's is not: %d chunks" % c.rest.chunks.size())
	_check(c.heard(SECRETS).is_empty(), "a player far from a base is told nothing of what it holds: %s" % [c.heard(SECRETS)])
	var chest: Dictionary = c.placed.at(CAMP)
	_check(chest.get("item", "") == "tools:chest" and chest.items.is_empty() and not chest.has("by") and not chest.has("mark"),
		"a chest there is a chest, as on the map: not what it holds, whose it is, who made it")
	_check(c.placed.at(b.e.fire.cell).lit == false and c.placed.at(b.e.door.cell).open == false,
		"nor that a fire burns or a door stands open")
	_check(c.placed.at(b.e.sign.cell).text == SIGN and c.placed.things.size() == s.placed.things.size(),
		"the words of a sign are on the map, and so is everything that stands there")
	_check(c.placed.lights.is_empty() and c.plans.cells.is_empty() and c.plans.things.is_empty() and c.of(Protocol.ANIMAL).is_empty()
		and c.rest.cargo.is_empty() and c.rest.fires.is_empty() and c.of(Protocol.ICE_HOLES).is_empty(),
		"the lights, the blueprint, the animals, the cargo, a forest fire and the holes in the ice there are not told at all")
	# What happens there meanwhile.
	c.told.clear()
	b.e.chest.items.add("materials:silver_bar", 1)
	s.placed.put_out(b.e.fire)
	s.placed.lit_changed.emit(b.e.fire)
	s.placed.fuel_changed.emit(b.e.fire)
	s.placed.opened.emit(b.e.door)
	b.e.raft.items.add("materials:gold_bar", 1)
	s.placed._renew_with(b.e.books, "books", [])
	s.placed._renew_with(b.e.table, "top", [])
	s.plans.put_ghosts({CAMP + Vector3i(6, 0, 10): "materials:planks"})
	s.plans.drop_thing(b.e.bed)
	s.plans.changed.emit([], "")
	s.placed.put_light("tools:torch", CAMP + Vector3i(10, 0, 4))
	s.placed._forget(b.e.torch)
	var fresh: Dictionary = s.placed.put("tools:big_chest", CAMP + Vector3i(12, 0, 8), {"by": 7})
	fresh.items.add("materials:gold_bar", 2)
	s.wildlife._add("animals:deer", b.e.deer.pos)
	b.e.deer.pos += Vector3(1.0, 0.0, 0.0)
	s.wildlife.moved.append(b.e.deer)
	s.wildlife._remove(b.e.deer)
	s.world.ice_holes[Vector2i(CAMP.x + 12, CAMP.z)] = 0.0
	s.ice.changed.emit()
	s.actions.fire_changed.emit(Vector2i(CAMP.x + 11, CAMP.z + 4), [0, 1, false])
	s.actions.drops_changed.emit(WorldData.chunk_key(CAMP.x, CAMP.z))
	c.settle()
	_check(c.heard(SECRETS).is_empty(), "nor of what is done there: %s" % [c.heard(SECRETS)])
	var kinds := {}
	for e: Array in c.told:
		kinds[e[0]] = true
	var shown: Array = kinds.keys().filter(func(k: String) -> bool: return k in WORLD)
	shown.sort()
	_check(shown == [Protocol.PLANS, Protocol.PROP] and c.of(Protocol.PLANS) == [[[]]] and c.of(Protocol.PROP).size() == 1
		and c.of(Protocol.PROP)[0][0] == Placed.far_record(fresh, false) and not kinds.has(Protocol.DROPS),
		"only the new chest is told, as one more mark of the map, not that somebody is about there: %s" % [shown])
	c.told.clear()
	s.placed._renew_with(b.e.sign, "text", "Gone fishing")
	var moved: Dictionary = s.placed.put("tools:sign", CAMP + Vector3i(6, 0, 8), {"text": "Here"})
	s.placed._forget(moved)
	s.placed._forget(fresh)
	c.settle()
	_check(c.of(Protocol.PROP_GONE) == [[b.e.sign.cell], [fresh.cell]] and c.of(Protocol.PROP).size() == 1
		and c.placed.at(b.e.sign.cell).text == "Gone fishing" and c.placed.things.size() == s.placed.things.size(),
		"a sign written anew and a chest taken away are, as the map shows them; one set down and taken at once is not: %s" % [c.of(Protocol.PROP_GONE)])


## The land comes near: all that is there is told, once and as it is by then.
func _test_near() -> void:
	var b := _base()
	var s: Session = b.s
	var c := Client.new(s, HERE, 1)
	c.settle()
	var chest: Dictionary = c.placed.at(CAMP)
	var bag = chest.items
	var again := []
	c.placed.renewed.connect(func(e: Dictionary, _whose: bool) -> void: again.append(e.item))
	b.e.chest.items.add("materials:silver_bar", 1)
	s.placed.put_out(b.e.fire)
	c.told.clear()
	c.walk(Vector3(CAMP) + Vector3(2.5, 0.0, 2.5))
	_check(_differs(s, c).is_empty() and c.placed.things.size() == s.placed.things.size() and c.placed.lights.size() == 1,
		"near the base the client holds it whole, each thing once: %s" % [_differs(s, c)])
	_check(is_same(c.placed.at(CAMP), chest) and is_same(chest.items, bag) and bag.count("materials:gold_bar") == 5
		and bag.count("materials:silver_bar") == 1 and chest.by == 7,
		"the chest is the one the client had, filled in its place, with what was put in meanwhile")
	_check(c.placed.at(b.e.door.cell).open and not c.placed.at(b.e.fire.cell).lit and c.placed.at(b.e.note.cell).text == b.e.note.text
		and c.placed.at(b.e.books.cell).books == ["the diary"] and c.placed.at(b.e.table.cell).top[0] == "tools:gold_goblet",
		"the door is open, the fire is out, the note, the books and what lies on the table are there")
	again.sort()
	_check(again == ["core:campfire", "tools:bookcase", "tools:chest", "tools:door", "tools:note", "tools:table"],
		"what draws the things looks at each once again, but the sign, told whole from afar: %s" % [again])
	_check(c.plans.cells == s.plans.cells and c.plans.things.size() == 1 and c.rest.cargo.get(b.e.raft.id, {}) == b.e.raft.items.to_dict(),
		"the blueprint and the cargo of the raft are told")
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


## The player walks off and comes back: what is told only with its land goes with it, what is known stays for the map.
func _test_back() -> void:
	var b := _base()
	var s: Session = b.s
	var c := Client.new(s, Vector3(CAMP) + Vector3(2.5, 0.0, 2.5), 1)
	c.settle()
	_check(_differs(s, c).is_empty() and c.placed.things.size() == s.placed.things.size() and c.placed.lights.size() == 1,
		"joined at the base, all of it is told")
	_check(not c.plans.more_out_of_sight(), "the whole blueprint is in sight")
	c.told.clear()
	c.walk(HERE)
	_check(c.placed.lights.is_empty() and c.plans.cells.is_empty() and c.plans.things.is_empty() and c.plans.more_out_of_sight()
		and c.wildlife.by_id(b.e.deer.id) == null and c.rest.fires.is_empty() and c.world.ice_holes.is_empty(),
		"walked off, the client holds no lights, blueprint, animals, fires and ice of that land")
	_check(c.placed.things.size() == s.placed.things.size() and c.placed.at(CAMP).items.count("materials:gold_bar") == 5,
		"what stood there it remembers as it saw it")
	c.told.clear()
	b.e.chest.items.remove("materials:gold_bar", 4)
	s.placed.lit_changed.emit(b.e.fire)
	c.settle()
	_check(c.of(Protocol.CHEST).is_empty() and c.of(Protocol.PROP_LIT).is_empty() and c.placed.at(CAMP).items.count("materials:gold_bar") == 5,
		"what others do there since is not told")
	var again := []
	c.placed.renewed.connect(func(e: Dictionary, _whose: bool) -> void: again.append(e.item))
	c.walk(Vector3(CAMP) + Vector3(2.5, 0.0, 2.5))
	var things: Array = []
	for list: Array in c.of(Protocol.PROPS):
		things.append_array(list[0].map(func(d: Dictionary) -> String: return d.item))
	things.sort()
	_check(_differs(s, c).is_empty() and c.placed.at(CAMP).items.count("materials:gold_bar") == 1 and c.placed.lights.size() == 1
		and c.plans.cells == s.plans.cells and c.plans._left.is_empty(), "back again, all is as it is now: %s" % [_differs(s, c)])
	_check(things == ["core:campfire", "tools:chest", "tools:torch"] and again.is_empty(),
		"only the things changed meanwhile and the lights are told again, none is drawn anew: %s, %s" % [things, again])


## The connection lost and made again (PlayerLink.rejoin): the new client knows nothing, so all near is told anew.
func _test_rejoin() -> void:
	var b := _base()
	var s: Session = b.s
	var c := Client.new(s, Vector3(CAMP) + Vector3(2.5, 0.0, 2.5), 1)
	c.settle()
	c.link.rejoin()
	c.forget()
	c.settle()
	_check(_differs(s, c).is_empty() and c.placed.things.size() == s.placed.things.size() and c.placed.lights.size() == 1
		and c.plans.cells == s.plans.cells and c.rest.cargo.size() == 1 and c.rest.fires.size() == 1
		and c.world.ice_holes.keys() == s.world.ice_holes.keys() and c.wildlife.by_id(b.e.deer.id) != null,
		"come back over a new connection, the player is told all there is near again: %s" % [_differs(s, c)])


## A big store comes a part a flush, whole and in the state it is in when its turn comes.
func _test_many() -> void:
	var b := _base()
	var s: Session = b.s
	var chests := []
	for y in [2, 4, 6, 8]:
		for i in 60:
			chests.append(s.placed.put("tools:chest", Vector3i(CAMP.x - 8 + i % 12 * 2, y, CAMP.z + 10 + i / 12 * 2)))
	for e: Dictionary in chests:
		e.items.add("resources:branch", 1)
	var c := Client.new(s, HERE, 1)
	c.settle()
	_check(c.placed.things.size() == s.placed.things.size() and not c.heard(["resources:branch"]).has("resources:branch"),
		"the chests of a big store are on the map, not what they hold")
	c.told.clear()
	c.who.teleport((Vector3(CAMP) + Vector3(2.5, 0.0, 2.5)) * WorldData.CELL)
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


## The things of a player's own and of their team are told as theirs wherever they are, for the compass; nobody else's.
func _test_mates() -> void:
	var b := _base()
	var s: Session = b.s
	var own: Dictionary = s.placed.put("tools:chest", CAMP + Vector3i(16, 0, 0), {"by": 1})
	var c := Client.new(s, HERE, 1)
	c.settle()
	_check(c.placed.at(own.cell).get("by") == 1 and not c.placed.at(CAMP).has("by"),
		"a player's own chest far off is known as theirs, a stranger's is a chest")
	var again := []
	c.placed.renewed.connect(func(e: Dictionary, _whose: bool) -> void: again.append(e.cell))
	c.told.clear()
	s.teams.invite(7, "Mira", 1, 0.0)
	_check(s.teams.accept(1, "Tom", 7, 0.0) and s.teams.together(1, 7), "the two make a team")
	c.settle()
	_check(c.placed.at(CAMP).get("by") == 7 and again == [CAMP] and c.heard(SECRETS).is_empty(),
		"in a team, the other's chest is known as the team's, what it holds is not told: %s" % [again])


## In single player the client reads the server's world itself: all of it is told on joining, as before.
func _test_loop() -> void:
	var b := _base()
	var s: Session = b.s
	var c := Client.new(s, HERE, 1, false)
	for i in 4:
		c.flush()
	_check(c.placed.things.size() == s.placed.things.size() and c.placed.lights.size() == 1 and c.placed.at(CAMP).items.count("materials:gold_bar") == 5
		and c.plans.cells == s.plans.cells and c.rest.cargo.has(b.e.raft.id) and c.wildlife.by_id(b.e.deer.id) != null and c.placed.at(CAMP).by == 7,
		"the loop inside the game tells everything on joining")
