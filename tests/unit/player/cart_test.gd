extends "res://tests/unit/beasts/riding_test.gd"
## A donkey and a cart (Riding, Tack, Carts): a donkey bears packs on its bare back and is not ridden; it and a horse are put to a
## cart, with its load, and waits in the shafts or goes after its owner; whoever sits on the cart drives, does not jump and keeps out of
## deep water; how full it is, everybody sees; unhitched, the cart is back in the bag with all it holds; the save keeps it and
## a dead animal's cart falls.

const Carts := preload("res://src/client/game/carts.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")

const DONKEY := "animals:donkey"
const PACKS := "animals:packs"
const CART := "animals:cart"


func run() -> void:
	_test_packs()
	_test_put_to()
	_test_drive()
	_test_waits()
	_test_seen()
	_test_load()
	_test_cart_kept()
	_test_cart_falls()
	_test_wheels()
	_test_client_drives()
	_test_pictures()


## As _begin, the first player's animal a donkey, bare or put to a cart.
func _begin_donkey(cart := true) -> void:
	_begin(true, 0)
	s.wildlife._remove(horse)
	horse = s.wildlife._add(DONKEY, Vector3(11.5, 1.0, 10.5) * CELL)
	horse.owner = 1
	horse.stay = horse.pos
	horse.food = 8.0
	horse.drink = 10.0
	horse.target = horse.pos
	if cart:
		Tack.put_on(horse, [CART, 1])


## The first player's hand holds `id` and does what it does to their animal.
func _use(id: String) -> void:
	a.who.inventory.add(id, 1)
	a.who.hands[a.who.active] = id
	a.requests._owed = 0.0
	_ask(a, Protocol.TEND, [horse.id, "hand"])


func _test_packs() -> void:
	_begin_donkey(false)
	_use(SADDLE)
	_check(horse.saddle.is_empty() and a.who.inventory.count(SADDLE) == 1, "a donkey takes no saddle")
	_use(PACKS)
	_check(Tack.look(horse) == Tack.PACKED and horse.bags.slots.size() == 24 and a.who.inventory.count(PACKS) == 0, "but packs on its bare back")
	a.requests._owed = 0.0
	_ask(a, Protocol.TEND, [horse.id, "mount"])
	_check(_off(), "it is not ridden")
	_use(CART)
	_check(Tack.look(horse) == Tack.PACKED, "nor put to a cart under its packs")
	horse.bags.add(STONE, 5)
	a.requests._owed = 0.0
	_ask(a, Protocol.TEND, [horse.id, "unsaddle"])
	_check(Tack.look(horse) == Tack.BARE and a.who.inventory.count(PACKS) == 1, "the packs are taken off")
	_end()


func _test_put_to() -> void:
	_begin(true, 1)
	_use(CART)
	_check(Tack.draws(horse) and Tack.look(horse) == Tack.CARTED and not horse.saddle.is_empty(), "a saddled horse is put to a cart")
	horse.bags.add(STONE, 7)
	b.requests._owed = 0.0
	a.requests._owed = 0.0
	_ask(a, Protocol.TEND, [horse.id, "unsaddle"])
	var i := a.who.inventory.slots.find_custom(func(x: Variant) -> bool: return x != null and x[0] == CART)
	_check(Tack.look(horse) == Tack.SADDLED and i >= 0 and Inventory.held(a.who.inventory.slots[i]) is Dictionary, "unhitched, it is in the bag with its load, the saddle left")
	a.requests._owed = 0.0
	_ask(a, Protocol.TEND, [horse.id, "hand"])
	_check(horse.bags != null and horse.bags.count(STONE) == 7, "and put to it again it has the load")
	_end()
	_begin(true, 0)
	horse.owner = 2
	s.teams.leave(1)
	_use(CART)
	_check(Tack.look(horse) == Tack.BARE, "a stranger's animal is not put to one's cart")
	_end()


func _test_drive() -> void:
	_begin_donkey()
	_ask(a, Protocol.TEND, [horse.id, "mount"])
	_check(_on() and a.who.steed_cart, "one gets on the cart of a donkey")
	_check(s.riding.view(1) == [horse.id, DONKEY, 20, false, 1.0, true], "and is told so: %s" % [s.riding.view(1)])
	var was := horse.pos
	a.who.at.x += 0.4
	s.riding.step(s.players, 0.1)
	_check(horse.pos.x > was.x + 0.3, "the donkey goes where they drive")
	b.requests._owed = 0.0
	_ask(b, Protocol.TEND, [horse.id, "mount"])
	_check(horse.rider == 1, "nobody else gets on")
	_ask(a, Protocol.RIDE_OFF, [])
	_check(_off() and not a.who.steed_cart and horse.stay == horse.pos, "off it, the donkey waits where it is")
	_end()


func _test_waits() -> void:
	_begin_donkey()
	# Out of its way.
	b.who.teleport(Vector3(12.5, 1.0, 30.5) * CELL)
	a.who.teleport(Vector3(8.5, 1.0, 10.5) * CELL)
	horse.idle = 0.0
	var was := horse.pos
	for i in 200:
		s.wildlife.update(0.1)
	_check(horse.pos.distance_to(was) < 0.1, "told to stay it stands in the shafts: %s" % horse.pos.distance_to(was))
	a.requests._owed = 0.0
	_ask(a, Protocol.TEND, [horse.id, "follow"])
	a.who.teleport(Vector3(30.5, 1.0, 10.5) * CELL)
	for i in 100:
		s.wildlife.update(0.1)
	_check(horse.pos.distance_to(a.who.position) < 4.0 and Tack.draws(horse), "called, it goes after its owner with the cart: %s" % horse.pos.distance_to(a.who.position))
	_end()


func _test_seen() -> void:
	_begin_donkey()
	s.riding.step(s.players, Riding.LOOK)
	_events(b)
	OS.delay_msec(ceili(PlayerLink.TAMES_EVERY * 1000.0) + 20)
	var fills := []
	for n: int in [0, 1, 14, 28]:
		while horse.bags.slots.count(null) > horse.bags.slots.size() - n:
			horse.bags.slots[horse.bags.slots.find(null)] = [STONE, 1]
		fills.append(Tack.look(horse) - Tack.CARTED)
	_check(fills == [0, 1, 2, 3], "how full it is, by its slots: %s" % [fills])
	horse.bags.changed.emit()
	_check(s.yard.shown(horse)[7] == Tack.CARTED + 3 and _events(b).has(Protocol.TAME), "others are told when it changes")
	_end()


func _test_load() -> void:
	_begin(true, 0)
	Tack.put_on(horse, [CART, 1])
	var full := float(Items.get_item(CART).cargo.full)
	while horse.bags.carried() < full * 0.5 and horse.bags.add(STONE, 1) == 0:
		pass
	var by_horse := Tack.slow(horse)
	var data := Tack.to_data(horse)
	_end()
	_begin_donkey(false)
	Tack.from_data(horse, JSON.parse_string(JSON.stringify(data)))
	_check(by_horse < 1.0 and Tack.slow(horse) < 1.0 and Tack.slow(horse) > by_horse, "the same load slows a donkey less: %s, %s" % [Tack.slow(horse), by_horse])
	_end()


func _test_cart_kept() -> void:
	_begin_donkey()
	horse.bags.add(STONE, 6)
	var list: Array = JSON.parse_string(JSON.stringify(s.wildlife.tamed_list()))
	_end()
	_begin(true, 0)
	s.wildlife._remove(horse)
	s.wildlife.add_tamed(list)
	var back = s.wildlife.animals.filter(func(o) -> bool: return not o.gone and o.kind == DONKEY)
	_check(back.size() == 1 and Tack.draws(back[0]) and back[0].bags.count(STONE) == 6 and back[0].saddle.is_empty(), "the save keeps the cart and its load")
	# A record that puts a saddle on a donkey, or two things at once, is not believed.
	var t := {"saddle": [SADDLE, 1], "bags": [SADDLE, 1]}
	var other := s.wildlife._add(DONKEY, Vector3(14.5, 1.0, 10.5) * CELL)
	Tack.from_data(other, t)
	_check(Tack.look(other) == Tack.BARE, "a donkey's saddle in a save is left out")
	_end()


func _test_cart_falls() -> void:
	_begin_donkey()
	horse.bags.add(STONE, 6)
	s.riding.step(s.players, Riding.LOOK)
	_ask(a, Protocol.TEND, [horse.id, "mount"])
	s.wildlife._remove(horse)
	s.riding.step(s.players, Riding.LOOK)
	var lying := {}
	for key: Vector2i in s.world.drops:
		for d: Array in s.world.drops[key]:
			lying[d[0]] = true
	_check(_off() and lying.has(CART) and lying.has(STONE), "a dead donkey's cart falls with its load: %s" % [lying.keys()])
	_end()


## A body on wheels does not jump; it goes along the bank of deep water, not in, and fords what is shallow.
func _test_wheels() -> void:
	for bed: int in [1, 3]:
		# Deep water, and a ford half a cell deep one cell under its banks.
		var w := WorldData.new(10, Vector2i(16, 16))
		w.sea_level = 1
		for z in 16:
			for x in 16:
				for y in (5 if x >= 9 or x <= 3 else bed + 1):
					w.set_cell(x, y, z, Mat.STONE)
				if x < 9 and x > 3:
					for y in range(bed + 1, 5):
						w.set_cell(x, y, z, Mat.WATER)
		var body := Body.new()
		body.world = w
		body.wheels = true
		body.move_input = Vector2(-1.0, 0.3)
		var p := Vector3(11.5, 5.0, 4.5) * CELL
		var top := p.y
		for i in 100:
			p = body.step(p, 0.05, true)
			top = maxf(top, p.y)
		p /= CELL
		_check(top <= 5.1 * CELL, "no jump on wheels: %s" % top)
		if bed == 1:
			_check(p.x > 8.4 and p.z > 6.0 and not body.swimming, "along deep water, not into it: %s" % p)
		else:
			_check(p.x < 4.0, "through a ford: %s" % p)


func _test_client_drives() -> void:
	var g := Game.new()
	g.character = Survivor.new()
	var ride := Horseback.new(g)
	ride.take([7, DONKEY, 20, false, 1.0, true])
	_check(ride.busy() and g.character.steed_cart, "the player drives")
	ride.take([7, DONKEY, 20, false, 1.0, false])
	_check(not ride.busy() and not g.character.steed_cart, "a donkey is not ridden")
	ride.free()


## All the cart is drawn of is there, and what the donkey and the horse wear has a row for each look.
func _test_pictures() -> void:
	_check(Tack.cart_item() == CART, "the cart is found by what it is")
	for part: String in ["", "_body", "_wheel", "_load_1", "_load_2", "_load_3"]:
		_check(VoxelProps.of_item(Items.get_item(CART), true, part) != null, "a model of the cart%s" % part)
	var body := VoxelProps.of_item(Items.get_item(CART), true, "_body").build_mesh().get_aabb()
	_check(is_equal_approx(body.end.z, Carts.REACH / Carts.VOXEL + 6.0), "the shafts end past the animal's middle: %s" % body)
	var spec: Dictionary = AiRules.SPECIES[DONKEY]
	var tex := CreaturePictures.picture(spec)
	var tack := CreaturePictures.tack(spec)
	_check(tack.get_width() == tex.get_width() and tack.get_height() * CreaturePictures.rows_of(spec) == tex.get_height() * spec.views * 3, "the donkey's gear is laid over it frame by frame")
