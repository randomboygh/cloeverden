extends "res://tests/unit/test_case.gd"
## Zip lines (backlog 2аг line 13, Zips, ZipLine): a rope tied to one post and strung to another, or carried over by a rope
## arrow; who rides it, how fast, where they get off; taking it off, what becomes of it when a post goes; what is kept in the
## save. And the long rope hung from the top alone, down which one slides.

const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const ZipLine := preload("res://src/shared/game/placed/zip_line.gd")
const ZipRide := preload("res://src/client/game/zip_ride.gd")
const Ropes := preload("res://src/shared/game/placed/ropes.gd")
const CELL := WorldData.CELL
const POST := "tools:zip_post"
const GATE := "tools:zip_gate"
const ROPE := "tools:zip_rope"
const ARROW := "tools:rope_arrow"
const STUCK := "tools:rope_arrow_stuck"
const BOW := "tools:wooden_bow"
const LONG := "tools:long_rope"
## The level one stands at on the west side of the gorge, on the east side and on its bottom.
const WEST := 12
const EAST := 6
const LOW := 1

var s: Session
var a: PlayerLink
var b: PlayerLink
var _seq := 0


func run() -> void:
	_test_line()
	_test_string()
	_test_ride()
	_test_hands_over()
	_test_let_go()
	_test_take_off()
	_test_arrow()
	_test_gone()
	_test_kept()
	_test_told()
	_test_long_rope()


## A gorge from x 14 to 38, its west side `west` levels high, the east one `east`; two players on the west side.
func _begin(west := WEST, east := EAST) -> void:
	var w := _flat(64)
	for z in range(2, 30):
		for x in 64:
			for y in range(1, west if x < 14 else east if x >= 38 else 0):
				w.set_cell(x, y, z, Mat.STONE)
	for key: Vector2i in w.chunks:
		w.chunks[key].final = true
	s = Session.new(w, null, Clock.new(), Rules.new(), _placed(w))
	a = _player(1, "Аня", Vector3(9.5, west, 11.5))
	b = _player(2, "Боря", Vector3(8.5, west, 13.5))


func _player(id: int, called: String, at: Vector3) -> PlayerLink:
	var link := PlayerLink.new(s)
	link.who.id = id
	link.who.player_name = called
	link.who.teleport(at * CELL)
	return link


func _end() -> void:
	a.leave()
	b.leave()
	s.close()


func _ask(link: PlayerLink, kind: String, args: Array) -> Variant:
	_seq += 1
	return link.requests.handle(Protocol.request(kind, _seq, args))[1]


func _post(item: String, cell: Vector3i) -> Dictionary:
	return s.placed.put(item, cell, {"by": 1})


## Posts on both sides, the rope strung between them by the first player.
func _strung(west := WEST, east := EAST) -> Array:
	_begin(west, east)
	var from := _post(POST, Vector3i(10, west, 10))
	var to := _post(GATE, Vector3i(40, east, 10))
	a.who.inventory.add(ROPE, 1)
	a.who.hands = [ROPE, ""]
	a.who.active = 0
	_ask(a, Protocol.ZIP_TAP, [from.key])
	a.who.teleport(Vector3(39.5, east, 11.5) * CELL)
	s.zips.string(a.who, from, to)
	a.who.teleport(Vector3(9.5, west, 11.5) * CELL)
	return [_now(from), _now(to)]


## Post `e` as it stands now: with a rope tied or taken off it is a new record.
func _now(e: Dictionary) -> Dictionary:
	return s.placed.posts.get(ZipLine.tip(e), {})


## The seconds till `who` gets off, the way in cells they went at the fastest.
func _rides(link: PlayerLink, most := 60.0) -> Array:
	var t := 0.0
	var fastest := 0.0
	while not link.who.zip.is_empty() and t < most:
		var was: float = link.who.zip.d
		s.zips.step(s.players, 0.05)
		if not link.who.zip.is_empty():
			fastest = maxf(fastest, (link.who.zip.d - was) / 0.05)
		t += 0.05
	return [t, fastest]


func _test_line() -> void:
	_begin()
	var from := _post(POST, Vector3i(10, WEST, 10))
	var to := _post(GATE, Vector3i(40, EAST, 10))
	_check(ZipLine.is_post(from) and not ZipLine.is_strung(from) and Placed.size_of(POST) == 3 and Placed.size_of(STUCK) == 1,
		"a post three cells wide, the stuck arrow one")
	var tip := ZipLine.tip(from)
	_check(tip == Vector3i(92, WEST * 8 + 20, 92), "the rope is tied over the post's middle: %s" % tip)
	_check(s.placed.posts.get(tip) == from and s.placed.posts.size() == 2, "the posts are found by it")
	var p := ZipLine.point(tip)
	var q := ZipLine.point(ZipLine.tip(to))
	var mid := ZipLine.at(s.placed.world, p, q, 0.5)
	_check(mid.y < (p.y + q.y) * 0.5 - 0.3 and ZipLine.at(s.placed.world, p, q, 0.0).is_equal_approx(p), "it sags at its middle, not at its ends")
	_check(ZipLine.clear(s.placed.world, tip, ZipLine.tip(to)), "over the gorge nothing is in its way")
	for y in range(1, 14):
		s.placed.world.set_cell(25, y, 11, Mat.STONE)
	_check(not ZipLine.clear(s.placed.world, tip, ZipLine.tip(to)), "a pillar is")
	_end()


func _test_string() -> void:
	_begin()
	var from := _post(POST, Vector3i(10, WEST, 10))
	var to := _post(GATE, Vector3i(40, EAST, 10))
	_check(_ask(a, Protocol.ZIP_TAP, [from.key]) == false, "an empty hand ties nothing")
	a.who.hands = [ROPE, ""]
	_check(_ask(a, Protocol.ZIP_TAP, [from.key]) == false, "nor a rope the bag has not")
	a.who.inventory.add(ROPE, 1)
	_check(_ask(a, Protocol.ZIP_TAP, [to.key]) == false, "a post out of reach is not tapped")
	_check(_ask(a, Protocol.ZIP_TAP, [from.key]) == true and s.zips.view(a.who)[0] == [ZipLine.tip(from)], "the rope is tied to the first post")
	_check(_ask(a, Protocol.ZIP_TAP, [from.key]) == true and s.zips.tied.is_empty(), "a tap on it again unties it")
	s.zips.tied[1] = [ZipLine.tip(from), ROPE]
	a.who.teleport(Vector3(39.5, EAST, 11.5) * CELL)
	s.zips.step(s.players, 0.05)
	_check(s.zips.tied.has(1), "it runs out behind them over the gorge")
	_check(s.zips.string(a.who, from, to) or _ask(a, Protocol.ZIP_TAP, [to.key]) == true, "and is strung to the second post")
	from = _now(from)
	to = _now(to)
	_check(Placed.front_of(from).x == 1 and Placed.front_of(to).x == -1, "each turned with its front along it: %s, %s" % [Placed.front_of(from), Placed.front_of(to)])
	_check(from.zip == ZipLine.tip(to) - ZipLine.tip(from) and to.zip == -from.zip and a.who.inventory.count(ROPE) == 0 and s.zips.tied.is_empty(),
		"both posts hold it, out of the bag")
	_check(s.placed.take_up(a.who, from) == false or s.placed.things.has(from), "a post under a rope is not taken up")
	# Too far.
	var far := _post(POST, Vector3i(60, 1, 40))
	var near := _post(POST, Vector3i(4, WEST, 20))
	a.who.inventory.add(ROPE, 1)
	s.zips.tied[1] = [ZipLine.tip(near), ROPE]
	_check(not s.zips.string(a.who, near, far) and not ZipLine.is_strung(_now(near)) and a.who.inventory.count(ROPE) == 1, "a line longer than the rope is not strung")
	a.who.teleport(Vector3(60.5, 1, 44.5) * CELL)
	s.zips.step(s.players, 0.05)
	_check(not s.zips.tied.has(1), "and comes off once they went farther than it is long")
	_end()


func _test_ride() -> void:
	var ends := _strung()
	_check(ZipLine.is_strung(ends[0]), "strung")
	s.zips.step(s.players, 0.05)
	# Another player, empty handed.
	_check(_ask(b, Protocol.ZIP_TAP, [ends[0].key]) == true and not b.who.zip.is_empty(), "anybody rides it")
	_check(_ask(a, Protocol.ZIP_TAP, [ends[0].key]) == false and a.who.zip.is_empty(), "one at a time")
	_check(_ask(b, Protocol.GATHER, [{"drop": [Vector2i.ZERO, 0]}]) == false or not b.who.zip.is_empty(), "their hands hold the rope")
	s.zips.step(s.players, 0.05)
	_check(b.who.position.is_equal_approx(ZipLine.feet(s.placed.world, ZipLine.hands(s.placed.world, b.who.zip))), "they are where the rope has them")
	var ridden := _rides(b)
	_check(b.who.zip.is_empty() and ridden[0] < 4.0, "down the slope they are over in %.1f s" % ridden[0])
	_check(ridden[1] > Body.SPEED * 2.0 and ridden[1] <= Body.SPEED * 3.01, "about three times a walk at the fastest: %.1f cells/s" % ridden[1])
	var at: Vector3 = b.who.position / CELL
	_check(at.x > 37.0 and is_equal_approx(at.y, EAST) and absf(at.z - 11.5) < 4.0 and not s.placed.world.blockers.has(Vector3i(at.floor())),
		"and stand on the ground by the far post: %s" % at)
	_end()


## Up a little, hand over hand, slower than a walk; up a steep one not at all.
func _test_hands_over() -> void:
	var ends := _strung()
	b.who.teleport(Vector3(39.5, EAST, 13.5) * CELL)
	_check(_ask(b, Protocol.ZIP_TAP, [ends[1].key]) == true, "back up the same rope")
	var up := _rides(b)
	_check(b.who.zip.is_empty() and up[1] < Body.SPEED * 0.56 and up[0] > 5.0 and b.who.position.y / CELL == WEST, "hand over hand, slower than a walk: %s" % [up])
	_end()
	ends = _strung(16, 2)
	b.who.teleport(Vector3(39.5, 2, 13.5) * CELL)
	_check(not ends[1].has("zip") or _ask(b, Protocol.ZIP_TAP, [ends[1].key]) == false or ZipLine.slope(ZipLine.tip(ends[1]), ZipLine.tip(ends[0])) <= ZipLine.CLIMB_MOST,
		"never up a steep one")
	_check(ZipLine.CLIMB_MOST < 14.0 / 30.0 and b.who.zip.is_empty(), "this one is steep")
	_end()


func _test_let_go() -> void:
	var ends := _strung()
	_check(_ask(b, Protocol.ZIP_OFF, []) == false, "nothing to let go of")
	_ask(b, Protocol.ZIP_TAP, [ends[0].key])
	for i in 20:
		s.zips.step(s.players, 0.05)
	var at: Vector3 = b.who.position
	_check(_ask(b, Protocol.ZIP_OFF, []) == true and b.who.zip.is_empty() and b.who.position == at and at.y > (LOW + 3) * CELL,
		"let go of, they are left hanging in the air, to fall")
	# One who dies or whose post goes lets go too.
	b.who.teleport(Vector3(8.5, WEST, 13.5) * CELL)
	_ask(b, Protocol.ZIP_TAP, [ends[0].key])
	_check(not b.who.zip.is_empty(), "on it again")
	s.placed.take_away(ends[1])
	s.zips.step(s.players, 0.05)
	_check(b.who.zip.is_empty(), "with a post gone they fall")
	_end()


func _test_take_off() -> void:
	var ends := _strung()
	_ask(b, Protocol.ZIP_TAP, [ends[0].key])
	_check(_ask(a, Protocol.ZIP_TAKE, [ends[0].key]) == false and ZipLine.is_strung(ends[0]), "never while somebody rides it")
	s.zips.let_go(b.who)
	_check(s.zips.take_off(a.who, ends[0], s.players) and not _now(ends[0]).has("zip") and not _now(ends[1]).has("zip") and a.who.inventory.count(ROPE) == 1,
		"the rope comes off both posts into the bag")
	_check(not s.zips.take_off(a.who, _now(ends[0]), s.players), "a bare post has none")
	_end()


func _test_arrow() -> void:
	_begin()
	var from := _post(POST, Vector3i(10, WEST, 10))
	var who = a.who
	who.inventory.add(BOW, 1)
	who.inventory.add(ARROW, 3)
	who.inventory.add(ROPE, 1)
	who.hands = [BOW, ARROW]
	who.active = 0
	s.actions.shoot(who, Vector3(40.5, EAST, 11.5) * CELL)
	_check(who.inventory.count(ARROW) == 3, "with no rope tied none is shot")
	s.zips.tied[1] = [ZipLine.tip(from), ROPE]
	_check(s.zips.stuck(who, ARROW, Vector3(40.5, EAST, 11.5) * CELL), "come down on the far side, it holds")
	var e: Dictionary = s.placed.things.filter(func(x: Dictionary) -> bool: return x.item == STUCK)[0]
	from = _now(from)
	_check(e.item == STUCK and e.zip == ZipLine.tip(from) - ZipLine.tip(e) and from.zip == -e.zip and who.inventory.count(ROPE) == 0, "the rope strung to it")
	_check(_ask(b, Protocol.ZIP_TAP, [from.key]) == true and _rides(b)[0] < 6.0 and b.who.position.x / CELL > 37.0, "and ridden: %s" % [b.who.position / CELL])
	_check(s.zips.take_off(who, from, s.players) and who.inventory.count(ROPE) == 1 and who.inventory.count(ARROW) == 4 and s.placed.things.size() == 1,
		"taken off, the arrow comes back with the rope")
	from = _now(from)
	# Fallen short onto the bottom under the post's own cliff: the way is not clear.
	s.zips.tied[1] = [ZipLine.tip(from), ROPE]
	var lying := _lying()
	_check(not s.zips.stuck(who, ARROW, Vector3(14.6, LOW, 11.5) * CELL) and not _now(from).has("zip"), "under the edge it does not hold")
	_check(_lying() == lying + 2 and who.inventory.count(ROPE) == 0 and s.zips.tied.is_empty(), "it lies there with the rope")
	# By a shot of the bow.
	who.inventory.add(ROPE, 1)
	s.zips.tied[1] = [ZipLine.tip(from), ROPE]
	who.teleport(Vector3(13.5, WEST, 11.5) * CELL)
	var done: Dictionary = s.actions.shoot(who, Vector3(39.5, EAST, 11.5) * CELL, 1.0)
	_check(done.has("shot") and done.shot[0] == ARROW and s.zips.tied.has(1), "shot, it flies: %s" % [done])
	for i in 60:
		s.actions.step_shots(0.1)
	_check(s.zips.tied.is_empty() and who.inventory.count(ROPE) == 0, "and comes down, holding or not")
	_end()


func _lying() -> int:
	var n := 0
	for key: Vector2i in s.placed.world.drops:
		n += s.placed.world.drops[key].size()
	return n


## A post dug from under or destroyed: the rope falls at the other one.
func _test_gone() -> void:
	var ends := _strung()
	var lying := _lying()
	s.placed.take_away(ends[1])
	for i in 50:
		s.zips.step(s.players, 0.05)
	_check(not _now(ends[0]).has("zip") and _lying() == lying + 1, "with its other post gone the rope lies at the first")
	_end()


func _test_kept() -> void:
	var ends := _strung()
	var kept: Array = s.placed.to_list()
	var back: Variant = bytes_to_var(var_to_bytes(kept))
	var again := _placed(s.placed.world)
	again.from_list(back)
	var first: Dictionary = again.posts.get(ZipLine.tip(ends[0]), {})
	_check(first.get("zip") == ends[0].zip and again.posts.size() == 2, "kept in the save with its rope")
	_end()


## The client: what the server tells, the ride worked out alike.
func _test_told() -> void:
	var ends := _strung()
	_ask(b, Protocol.ZIP_TAP, [ends[0].key])
	var view := s.zips.view(b.who)
	var game := {"character": a.who.get_script().new()}
	var ride := ZipRide.new(game)
	ride.take(view[0], view[1])
	_check(ride.riding() and not ride.holds_end(), "told of the ride")
	for i in 20:
		s.zips.step(s.players, 0.05)
		ZipLine.step(game.character.zip, 0.05)
	_check(absf(game.character.zip.d - b.who.zip.d) < 0.01, "both sides are as far along it")
	ride.take([ZipLine.tip(ends[0])], [])
	_check(not ride.riding() and ride.tied_at(ZipLine.tip(ends[0])), "and of its end, and the rope tied")
	ride.take([1, 2], ["x", null, 3])
	_check(not ride.riding() and not ride.holds_end(), "nonsense is nothing")
	_end()


func _test_long_rope() -> void:
	_begin(15, 1)
	var w = s.placed.world
	var top := Vector3(12.5, 15.0, 11.5) * CELL
	var hung := Ropes.spot(w, top, Vector3i(13, 14, 11), LONG)
	_check(hung.get("rope") == 14 and hung.get("cell") == Vector3i(14, 1, 11), "hung from the edge down to the bottom, 14 cells: %s" % [hung])
	_check(Ropes.spot(w, Vector3(15.5, 1.0, 11.5) * CELL, Vector3i(13, 3, 11), LONG).get("why") == "[rope_only_down]", "never thrown up")
	_check(Ropes.spot(w, top, Vector3i(13, 14, 11), "tools:grapple").get("rope") == 4, "the one with a grappling hook stays short")
	w.set_cell(12, 14, 11, Mat.AIR)
	var low := Ropes.spot(w, Vector3(12.5, 14.0, 11.5) * CELL, Vector3i(13, 14, 11), LONG)
	_check(low.get("rope") == 14, "from a level under the brink too: %s" % [low])
	w.set_cell(12, 14, 11, Mat.STONE)
	a.who.inventory.add(LONG, 1)
	a.who.hands = [LONG, ""]
	a.who.teleport(top)
	_check(Ropes.throw(s.placed, a.who, Vector3i(13, 14, 11)) and w.slides.size() == 14, "down it one slides")
	var body := Body.new()
	body.world = w
	body.on_ground = true
	body.move_input = Vector2(1.0, 0.0)
	var at := Vector3(13.6, 15.0, 11.5) * CELL
	var t := 0.0
	while t < 6.0 and at.y > 1.01 * CELL:
		at = body.step(at, 1.0 / 60.0, false)
		t += 1.0 / 60.0
	_check(at.y < 1.02 * CELL and t < 2.2, "to the bottom in %.1f s" % t)
	s.placed.take_up(a.who, s.placed.things[-1])
	_check(w.slides.is_empty(), "taken back, nothing slides there")
	_end()
