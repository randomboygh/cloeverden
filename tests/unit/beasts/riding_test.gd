extends "res://tests/unit/test_case.gd"
## Riding one's own horse (Riding, Tack): it takes a saddle, then bags; its owner and their team get on, one at a time, and it
## goes where they do, faster than on foot, at a gallop while it has strength; in the saddle nobody works, whom it carries and
## what its bags hold is told to those it may be; it ends by the button, by sleep, a death, a leap and by leaving; the save keeps
## what it wears, and a dead one's things fall. A mare is in foal by another horse of the yard alone.

const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Mirror := preload("res://src/client/net/mirror.gd")
const Riding := preload("res://src/shared/game/beasts/riding.gd")
const Tack := preload("res://src/shared/game/beasts/tack.gd")
const RemoteWildlife := preload("res://src/client/net/remote_wildlife.gd")
const Horseback := preload("res://src/client/game/horseback.gd")
const CreaturePictures := preload("res://src/client/common/creature_pictures.gd")

const HORSE := "animals:horse"
const CAMEL := "animals:camel"
const LOAD := "animals:packs"
const FOAL := "animals:foal"
const SADDLE := "animals:saddle"
const BAGS := "animals:saddlebags"
const STONE := "resources:stone"
const CELL := WorldData.CELL

var s: Session
var a: PlayerLink
var b: PlayerLink
var horse: Wildlife.Animal
var _seq := 0


func run() -> void:
	_test_tack()
	_test_rides()
	_test_whose()
	_test_hands()
	_test_strength()
	_test_bags()
	_test_ends()
	_test_told()
	_test_client()
	_test_kept()
	_test_dies()
	_test_foal()
	_test_picture()
	_test_picture(CAMEL)
	_test_camel()


## Two players, a team or not, and the first one's horse beside them.
func _begin(team := true, wears := 1) -> void:
	var w := _flat(64)
	s = Session.new(w, null, Clock.new(), Rules.new(), _placed(w))
	s.wildlife._started = true
	a = _player(1, "Аня", 10.5)
	b = _player(2, "Боря", 12.5)
	if team:
		s.teams.invite(1, "Аня", 2, 0.0)
		s.teams.accept(2, "Боря", 1, 0.0)
	horse = _horse(1, 11.5)
	if wears > 0:
		Tack.put_on(horse, [SADDLE, 1])
	if wears > 1:
		Tack.put_on(horse, [BAGS, 1])


func _horse(owner: int, x: float) -> Wildlife.Animal:
	var h := s.wildlife._add(HORSE, Vector3(x, 1.0, 10.5) * CELL)
	h.owner = owner
	h.stay = h.pos
	h.food = 8.0
	h.drink = 10.0
	return h


func _player(id: int, called: String, x: float) -> PlayerLink:
	var link := PlayerLink.new(s)
	link.who.id = id
	link.who.player_name = called
	link.who.teleport(Vector3(x, 1.0, 10.5) * CELL)
	return link


func _end() -> void:
	a.leave()
	b.leave()
	s.close()


func _ask(link: PlayerLink, kind: String, args: Array) -> Variant:
	_seq += 1
	return link.requests.handle(Protocol.request(kind, _seq, args))[1]


func _on() -> bool:
	return horse.rider == 1 and a.who.steed == horse.id and s.riding.pairs.get(1) == horse


func _off() -> bool:
	return horse.rider == 0 and a.who.steed == 0 and s.riding.pairs.is_empty()


## `seconds` of the player `link` going at `pace` of a walker, ticks of the server.
func _go(link: PlayerLink, seconds: float, pace: float) -> void:
	var step := 0.05
	for i in roundi(seconds / step):
		# To and fro, so nobody leaves the world.
		link.who.at.x += Body.SPEED * CELL * pace * step * (1.0 if i % 40 < 20 else -1.0)
		s.riding.step(s.players, step)


func _test_tack() -> void:
	_begin(true, 0)
	var inv := a.who.inventory
	inv.add(SADDLE, 1)
	inv.add(BAGS, 1)
	_ask(a, Protocol.TEND, [horse.id, "mount"])
	_check(_off(), "one without a saddle is not ridden")
	a.who.hands[a.who.active] = BAGS
	_check(s.actions.by_hand(a.who, horse) == "", "nor hung with bags")
	a.who.hands[a.who.active] = SADDLE
	_check(s.actions.by_hand(a.who, horse) == "saddle", "the saddle in the hand goes on it")
	_ask(a, Protocol.TEND, [horse.id, "hand"])
	_check(Tack.look(horse) == Tack.SADDLED and inv.count(SADDLE) == 0, "and out of the bag")
	_check(s.actions.by_hand(a.who, horse) == "", "no second one")
	a.who.hands[a.who.active] = BAGS
	a.requests._owed = 0.0
	_ask(a, Protocol.TEND, [horse.id, "hand"])
	_check(Tack.look(horse) == Tack.PACKED and horse.bags.slots.size() == 16 and inv.count(BAGS) == 0, "then the bags")
	horse.bags.add(STONE, 3)
	a.requests._owed = 0.0
	_ask(a, Protocol.TEND, [horse.id, "unsaddle"])
	_check(Tack.look(horse) == Tack.SADDLED and inv.count(BAGS) == 1, "they are taken off")
	var i := inv.slots.find_custom(func(x: Variant) -> bool: return x != null and x[0] == BAGS)
	var held = inv.open(i)
	_check(held != null and held.count(STONE) == 3, "with all they hold")
	if held != null:
		inv.shut(i, held) if inv.has_method("shut") else null
	a.requests._owed = 0.0
	_ask(a, Protocol.TEND, [horse.id, "unsaddle"])
	_check(Tack.look(horse) == Tack.BARE and inv.count(SADDLE) == 1, "then the saddle")
	var cow := s.wildlife._add("animals:cow", horse.pos)
	cow.owner = 1
	_check(Riding.fits(cow, SADDLE, Tack.BARE) == "", "a cow takes none")
	_end()


func _test_rides() -> void:
	_begin()
	_check(s.actions.tend_kind(a.who, Vector2(1, 0)) == "mount", "the button gets on a saddled one")
	_ask(a, Protocol.TEND, [horse.id, "mount"])
	_check(_on() and a.who.position == horse.pos, "its owner gets on")
	_check(a.who.load_pace() == 1.7 and not a.who.steed_tired, "the server lets it gallop")
	a.who.at += Vector3(0.6, 0.0, 0.3)
	s.riding.step(s.players, 0.05)
	_check(horse.pos == a.who.position and horse.facing == 1.0, "it goes where they do")
	var other := _horse(1, 11.5)
	Tack.put_on(other, [SADDLE, 1])
	_check(not s.riding.mount(a.who, other), "nobody rides two")
	_check(not s.riding.mount(b.who, horse) and b.who.steed == 0, "nor two one")
	var there: Vector3 = horse.pos
	_check(_ask(a, Protocol.RIDE_OFF, []) == true and _off() and horse.stay == there, "they get off, it waits there")
	_check(is_equal_approx(a.who.position.z, there.z + horse.radius + Riding.BESIDE) and a.who.position.x == there.x, "and they stand beside it: %s of %s" % [a.who.position, there])
	_check(_ask(a, Protocol.RIDE_OFF, []) == false, "once")
	# Walled in, they get off where it is.
	a.who.teleport(horse.pos)
	_ask(a, Protocol.TEND, [horse.id, "mount"])
	for x in range(5, 18):
		for z in range(5, 18):
			if Vector2(x + 0.5, z + 0.5).distance_to(Vector2(there.x, there.z) / CELL) > 1.6:
				s.world.set_cell(x, 2, z, Mat.STONE)
	s.riding.get_off(a.who)
	_check(_off() and a.who.position == there, "walled in, they get off where it is")
	_end()


func _test_whose() -> void:
	_begin()
	_ask(b, Protocol.TEND, [horse.id, "mount"])
	_check(horse.rider == 2 and b.who.steed == horse.id, "one of the owner's team rides it")
	_end()
	_begin(false)
	_ask(b, Protocol.TEND, [horse.id, "mount"])
	_check(_off() and b.who.steed == 0, "a stranger does not")
	horse.owner = -1
	_ask(a, Protocol.TEND, [horse.id, "mount"])
	_check(_off(), "nor anybody a wild one")
	_end()


func _test_hands() -> void:
	_begin()
	_ask(a, Protocol.TEND, [horse.id, "mount"])
	var below := Vector3i(11, 0, 10)
	var was: int = s.world.get_cell(below.x, below.y, below.z)
	_check(_ask(a, Protocol.FRONT, []) == {} and _ask(a, Protocol.DIG, [below, Vector3i(0, 1, 0)]) == {}
		and _ask(a, Protocol.GATHER, [below]) == false and _ask(a, Protocol.DRAW, [true]) == false, "no work and no fight from the saddle")
	_check(s.world.get_cell(below.x, below.y, below.z) == was and _on(), "nothing is dug")
	_check(not s.carries.ask(a.who, b.who, 0.0) and not s.carries.ask(b.who, a.who, 0.0), "a rider is not carried, nor carries")
	_ask(a, Protocol.SLEEP, [true])
	_check(_off(), "one who lies down to sleep gets off first")
	_end()


func _test_strength() -> void:
	var spec: Dictionary = AiRules.SPECIES[HORSE]
	_check(spec.ride_walk > 1.0 and spec.ride_run > spec.ride_walk, "faster than on foot, faster yet at a gallop")
	_begin(true, 2)
	_ask(a, Protocol.TEND, [horse.id, "mount"])
	var stamina: float = a.who.vitals.stamina
	_go(a, 10.0, spec.ride_walk)
	_check(horse.breath == 1.0 and horse.moving and horse.state == "wander", "a walk tires it not: %.2f" % horse.breath)
	_go(a, 10.0, spec.ride_run)
	_check(absf(horse.breath - (1.0 - 10.0 / spec.ride_wind)) < 0.03 and horse.state == "gallop", "a gallop does: %.2f" % horse.breath)
	_check(s.riding.view(1)[2] == Riding.twentieths(horse.breath), "the player is told how much is left")
	_go(a, spec.ride_wind, spec.ride_run)
	_check(a.who.steed_tired and a.who.load_pace() == spec.ride_walk and s.riding.view(1)[3], "spent, it only walks")
	_go(a, Riding.REST * 0.2, 0.0)
	_check(a.who.steed_tired == (horse.breath < Riding.FRESH), "till it is fresh")
	_go(a, Riding.REST * 0.2, 0.0)
	_check(not a.who.steed_tired and a.who.load_pace() == spec.ride_run, "it gallops again: %.2f" % horse.breath)
	_check(a.who.vitals.stamina == stamina, "the rider is not tired by it")
	horse.bags.add(STONE, 400)
	_go(a, 1.0, 0.0)
	var slow := a.who.load_pace()
	_check(slow < spec.ride_run and slow >= spec.ride_run * (1.0 - Items.get_item(BAGS).cargo_slow) - 0.001, "laden, it gallops slower: %.2f" % slow)
	a.who.inventory.add(STONE, 400)
	_check(a.who.load_pace() == slow, "what the rider bears is nothing to it")
	_end()


func _test_bags() -> void:
	_begin(false, 2)
	var name := "a%d" % horse.id
	a.who.inventory.add(STONE, 5)
	horse.bags.add("resources:branch", 2)
	_check(a.requests._bag(name) == horse.bags and b.requests._bag(name) == null, "the owner reaches into the bags, a stranger does not")
	a.who.teleport(horse.pos + Vector3(8.0, 0.0, 0.0))
	_check(a.requests._bag(name) == null, "nor the owner from afar")
	a.who.teleport(horse.pos)
	_ask(a, Protocol.TEND, [horse.id, "mount"])
	_check(a.requests._bag(name) == horse.bags, "from the saddle they do")
	_check(not horse.bags.nests, "no bag goes into them")
	_end()


func _test_ends() -> void:
	for how: String in ["swims", "asleep", "dead", "vessel", "leap", "leaves", "it is gone"]:
		_begin()
		_ask(a, Protocol.TEND, [horse.id, "mount"])
		var who = a.who
		match how:
			"swims":
				who.body.swimming = true
			"asleep":
				who.vitals.asleep = true
			"dead":
				who.die()
			"vessel":
				who.vessel = 5
			"leap":
				who.teleport(who.position + Vector3(20.0, 0.0, 0.0))
			"leaves":
				s.remove_player(who)
			"it is gone":
				s.wildlife._remove(horse)
		s.riding.step(s.players, 0.05)
		if how == "swims":
			_check(_on(), "it swims with its rider")
		else:
			_check(_off(), "it ends: %s" % how)
		_end()


func _test_told() -> void:
	_begin(false, 2)
	horse.bags.add(STONE, 3)
	for l: PlayerLink in [a, b]:
		l.flush()
	_ask(a, Protocol.TEND, [horse.id, "mount"])
	s.riding.step(s.players, 0.05)
	var told := _events(a)
	_check(told.get(Protocol.RIDE) == [horse.id, HORSE, 20, false, snappedf(Tack.slow(horse), 0.01), false], "the rider is told what they ride: %s" % [told.get(Protocol.RIDE)])
	var seen := _events(b)
	_check(not seen.has(Protocol.RIDE) and not seen.has(Protocol.PACK), "others neither that nor what the bags hold")
	_check(seen.has(Protocol.PEOPLE) and seen[Protocol.PEOPLE][0][16] == horse.id, "but who rides it")
	horse.bags.add(STONE, 1)
	told = _events(a)
	_check(told.has(Protocol.PACK) and told[Protocol.PACK][0] == horse.id and told[Protocol.PACK][1].slots.size() == 16, "the owner is told what the bags hold: %s" % [told.get(Protocol.PACK)])
	_check(s.yard.shown(horse)[7] == Tack.PACKED, "everybody sees them")
	_ask(a, Protocol.RIDE_OFF, [])
	_check(_events(a).get(Protocol.RIDE) == [0, "", 0, false, 1.0, false], "and that they got off")
	_end()


class Game extends RefCounted:
	var character
	var controls = null
	var hud = null


func _test_client() -> void:
	var w := RemoteWildlife.new()
	w.take_born([7, HORSE, 2, Vector3.ONE])
	var h = w.by_id(7)
	w.take_tame([7, 1, "Аня", true, [5, 5, "", false, -1, -1, -1, Tack.PACKED, [0, "", "", -1, false, "", ""]]])
	_check(h.tack == Tack.PACKED, "what it wears is taken")
	w.take_tame([7, 1, "Аня", true, [5, 5, "", false, -1, -1, -1, 99, [0, "", "", -1, false, "", ""]]])
	_check(h.tack == Tack.CARTED + Tack.FILLS, "never more than there is")
	var bags := Inventory.new(16)
	bags.add(STONE, 4)
	w.take_pack([7, bags.to_dict()])
	_check(not h.store.is_empty() and h.store.item == BAGS and h.store.cell == "a7" and h.store.items.count(STONE) == 4, "and what the bags hold")
	_check(w.stores_near(Vector3(1, 1, 2), 2.0, 0).size() == 1 and w.stores_near(Vector3(9, 1, 9), 2.0, 0).is_empty()
		and w.stores_near(Vector3(9, 1, 9), 2.0, 7).size() == 1, "beside the bag when near or ridden")
	for bad: Variant in [[7], [7, 5], ["7", {}], [8, {}], [7, {"slots": 3}], [7, {"slots": range(500)}]]:
		w.take_pack(bad)
	w.take_pack([7, {}])
	_check(h.store.is_empty(), "without bags nothing")
	var g := Game.new()
	g.character = Survivor.new()
	var ride := Horseback.new(g)
	ride.take([7, HORSE, 20, false, 1.0, false])
	_check(ride.busy() and g.character.steed == 7, "the player rides")
	var body := Body.new()
	g.character.body = body
	body.move_input = Vector2(0.6, 0.0)
	for i in 40:
		ride.gait(0.05, body)
	_check(not g.character.gallop and ride.breath == 1.0, "half a push is a walk")
	body.move_input = Vector2(1.0, 0.0)
	ride.gait(0.05, body)
	_check(not g.character.gallop, "a whole one a gallop, not at once")
	for i in 40:
		ride.gait(0.05, body)
	_check(g.character.gallop and is_equal_approx(g.character.load_pace(), 1.7) and ride.breath < 1.0, "but soon")
	for i in 900:
		ride.gait(0.05, body)
		if g.character.steed_tired:
			break
	_check(g.character.steed_tired and not g.character.gallop and is_equal_approx(g.character.load_pace(), 1.3), "till it is spent")
	ride.take([0, "", 0, false, 1.0, false])
	_check(not ride.busy() and not g.character.gallop, "on foot again")
	ride.free()
	g.character = null


func _test_kept() -> void:
	_begin(true, 2)
	horse.bags.add(STONE, 6)
	horse.breath = 0.5
	_ask(a, Protocol.TEND, [horse.id, "mount"])
	var list: Array = s.wildlife.tamed_list()
	_check(list.size() == 1 and list[0].stay == list[0].at, "saved under its rider it waits there")
	list = JSON.parse_string(JSON.stringify(list))
	_end()
	_begin(true, 0)
	s.wildlife._remove(horse)
	s.wildlife.add_tamed(list)
	var back = s.wildlife.animals.filter(func(o) -> bool: return not o.gone and o.kind == HORSE)
	_check(back.size() == 1 and Tack.look(back[0]) == Tack.PACKED and back[0].bags.count(STONE) == 6 and is_equal_approx(back[0].breath, 0.5) and back[0].rider == 0,
		"the save keeps its saddle, its bags and what they hold")
	_end()


func _test_dies() -> void:
	_begin(true, 2)
	horse.bags.add(STONE, 6)
	s.riding.step(s.players, Riding.LOOK)
	_ask(a, Protocol.TEND, [horse.id, "mount"])
	s.wildlife._remove(horse)
	s.riding.step(s.players, Riding.LOOK)
	var lying := {}
	for key: Vector2i in s.world.drops:
		for d: Array in s.world.drops[key]:
			lying[d[0]] = true
	_check(_off() and lying.has(SADDLE) and lying.has(BAGS) and lying.has(STONE) and s.riding.wearing.is_empty(), "what a dead one bore falls: %s" % [lying.keys()])
	_end()


func _test_foal() -> void:
	_begin(true, 0)
	var spec: Dictionary = AiRules.SPECIES[HORSE]
	_check(spec.mate == HORSE and spec.young == FOAL and AiRules.SPECIES[FOAL].grows_to == [HORSE], "horses have foals, foals grow into horses")
	_check(s.yard._mate_of(horse, spec) == null, "one alone has no mate")
	var other := _horse(1, 12.0)
	_check(s.yard._mate_of(horse, spec) == other, "two have each other")
	_end()


## A camel takes the horse's saddle, then the packs over it, and goes for longer.
func _test_camel() -> void:
	_begin(true, 0)
	var camel := s.wildlife._add(CAMEL, horse.pos)
	camel.owner = 1
	_check(Riding.fits(camel, LOAD, Tack.look(camel)) == "", "a camel bears no packs without a saddle")
	Tack.put_on(camel, [SADDLE, 1])
	_check(Riding.fits(camel, LOAD, Tack.look(camel)) != "", "over a saddle it does")
	_check(s.riding.mount(a.who, camel) and a.who.steed == camel.id, "and it is ridden")
	_check(AiRules.SPECIES[CAMEL].ride_wind > AiRules.SPECIES[HORSE].ride_wind * 2.0, "it runs far longer than a horse")
	_end()


## The columns of the picture are there for all it does (Creatures.astride), and the figure is lifted by whole tables.
func _test_picture(kind := HORSE) -> void:
	var spec: Dictionary = AiRules.SPECIES[kind]
	_check(spec.ridden == 1 + spec.walk + spec.run and spec.seat_walk.size() == spec.walk and spec.seat_run.size() == spec.run, "a frame and a height of the seat for each step")
	var tex := CreaturePictures.picture(spec)
	var tack := CreaturePictures.tack(spec)
	_check(tack != null and tack.get_width() == tex.get_width() and tack.get_height() * CreaturePictures.rows_of(spec) == tex.get_height() * spec.views * 3,
		"the saddle's picture is laid over %s frame by frame" % kind)


## The last event of each kind `l` is sent now.
static func _events(l: PlayerLink) -> Dictionary:
	var out := {}
	for p: PackedByteArray in l.flush():
		var e: Array = Protocol.decode(p)
		out[e[0]] = e[1]
	return out
