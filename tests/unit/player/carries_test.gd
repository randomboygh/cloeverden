extends "res://tests/unit/test_case.gd"
## One player on another's back (Carries): one's own team is taken up at once, anybody else is asked and may say no; the
## one carried goes where the carrier does whatever their game says, neither works with their hands, the carrier is
## slower, the stronger the less; it ends by either's word, by the water, sleep, a death, a leap and by leaving.

const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Mirror := preload("res://src/client/net/mirror.gd")
const Carries := preload("res://src/shared/game/people/carries.gd")
const Figure := preload("res://src/client/view/figures/figure.gd")
const PlayerView := preload("res://src/client/view/figures/player.gd")

const CELL := WorldData.CELL

var s: Session
var a: PlayerLink
var b: PlayerLink
var _seq := 0


func run() -> void:
	_test_team()
	_test_asked()
	_test_carried()
	_test_hands()
	_test_pace()
	_test_ends()
	_test_told()
	_test_bob()


func _begin(team := true) -> void:
	var w := _flat(64)
	s = Session.new(w, null, Clock.new(), Rules.new(), _placed(w))
	a = _player(1, "Аня", 10.5)
	b = _player(2, "Боря", 12.5)
	if team:
		s.teams.invite(1, "Аня", 2, 0.0)
		s.teams.accept(2, "Боря", 1, 0.0)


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


func _step() -> void:
	s.carries.step(s.players, Time.get_ticks_msec() / 1000.0)


func _carried() -> bool:
	return a.who.carries == 2 and b.who.carried_by == 1 and s.carries.pairs.get(2) == 1


func _parted() -> bool:
	return a.who.carries == 0 and b.who.carried_by == 0 and s.carries.pairs.is_empty()


func _test_team() -> void:
	_begin()
	_check(s.teams.together(1, 2), "the two are a team")
	_check(_ask(a, Protocol.CARRY_ASK, [2]) == true and _carried(), "one of the team is taken up at once")
	_check(_ask(a, Protocol.CARRY_ASK, [2]) == false and _ask(b, Protocol.CARRY_ASK, [1]) == false,
		"nobody is taken up twice, nor by the one they carry")
	_check(_ask(b, Protocol.CARRY_DOWN, []) == true and _parted(), "the one carried gets off")
	_check(_ask(a, Protocol.CARRY_ASK, [2]) == false, "and is not taken up again at once")
	s.carries.waits.clear()
	_check(_ask(a, Protocol.CARRY_ASK, [2]) == true and _ask(a, Protocol.CARRY_DOWN, []) == true and _parted(), "the carrier puts them down")
	_check(_ask(a, Protocol.CARRY_DOWN, []) == false, "with nobody there nobody is put down")
	b.who.teleport(a.who.position + Vector3(Carries.REACH + 0.5, 0.0, 0.0))
	_check(_ask(a, Protocol.CARRY_ASK, [2]) == false and _parted(), "nor is one out of reach taken up")
	_end()


func _test_asked() -> void:
	_begin(false)
	_check(_ask(a, Protocol.CARRY_ASK, [2]) == true and _parted(), "a stranger is only asked")
	_check(s.carries.view(2, s.players)[0] == [[1, "Аня"]], "the asking waits for them")
	_check(_ask(b, Protocol.CARRY_ANSWER, [1, false]) == true and _parted() and s.carries.asks.is_empty(), "they may say no")
	_check(_ask(a, Protocol.CARRY_ASK, [2]) == false and s.carries.asks.is_empty(), "and are left alone for a while")
	s.carries.waits.clear()
	_ask(a, Protocol.CARRY_ASK, [2])
	_check(_ask(b, Protocol.CARRY_ANSWER, [1, true]) == true and _carried(), "a yes and they are carried")
	_ask(a, Protocol.CARRY_DOWN, [])
	_ask(a, Protocol.CARRY_ASK, [2])
	b.who.teleport(a.who.position + Vector3(10.0, 0.0, 0.0))
	_check(_ask(b, Protocol.CARRY_ANSWER, [1, true]) == false and _parted(), "a yes from afar takes nobody up")
	b.who.teleport(a.who.position)
	_ask(a, Protocol.CARRY_ASK, [2])
	s.carries.step(s.players, Time.get_ticks_msec() / 1000.0 + Carries.ASK_TIME + 1.0)
	_check(s.carries.asks.is_empty() and _ask(b, Protocol.CARRY_ANSWER, [1, true]) == false, "an asking past its time is gone")
	_end()


func _test_carried() -> void:
	_begin()
	_ask(a, Protocol.CARRY_ASK, [2])
	_check(b.who.position == a.who.position, "the one carried is where the carrier is")
	var to: Vector3 = a.who.position + Vector3(1.0, 0.0, 0.5)
	a.who.at = to
	_step()
	_check(b.who.position == to, "and goes along")
	# What their own game says of their place is not taken, with the check of moves or without it.
	for checked: bool in [false, true]:
		b.who.check_moves = checked
		var input: Array = [to + Vector3(1.0, 0.0, 0.0), Vector3i(3, 1, 3), Vector2i(1, 0), ["", ""], 0, 0, true, false, true, false, Vector3.INF,
			Vector2(1, 0), Vector2(10, 10), true, "", 0.0, 0, Vector3.INF, 1.0]
		_check(input.size() == Protocol.INPUT_SIZE, "a whole INPUT")
		b.who.take_input(input)
		_check(b.who.position == to and not b.who.moving(), "whatever their own game says (checked: %s)" % checked)
	# Neither the way nor a fall is their own.
	var walked := float(b.who.life.get("walked", 0.0))
	var health: float = b.who.vitals.health
	a.who.at = to + Vector3(0.0, 3.5, 0.0)
	_step()
	b.who.update(0.05)
	a.who.at = to
	_step()
	b.who.update(0.05)
	_check(_carried() and float(b.who.life.get("walked", 0.0)) == walked and b.who.vitals.health >= health, "they walk nothing and fall from nowhere")
	_end()


func _test_hands() -> void:
	_begin()
	_ask(a, Protocol.CARRY_ASK, [2])
	var below := Vector3i(11, 0, 10)
	var was: int = s.world.get_cell(below.x, below.y, below.z)
	for link: PlayerLink in [a, b]:
		_check(_ask(link, Protocol.FRONT, []) == {} and _ask(link, Protocol.DIG, [below, Vector3i(0, 1, 0)]) == {}
			and _ask(link, Protocol.GATHER, [below]) == false and _ask(link, Protocol.DRAW, [true]) == false, "neither works with their hands")
	_check(s.world.get_cell(below.x, below.y, below.z) == was and _carried(), "and nothing is dug")
	_ask(b, Protocol.SLEEP, [true])
	_check(_parted(), "one who lies down to sleep gets off first")
	_end()


func _test_pace() -> void:
	_begin()
	_check(a.who.carry_pace() == 1.0, "with nobody on the back the pace is one's own")
	_ask(a, Protocol.CARRY_ASK, [2])
	var weak: float = a.who.carry_pace()
	_check(is_equal_approx(weak, a.who.BACK_PACE) and b.who.carry_pace() == 1.0, "the carrier is slower: %.2f" % weak)
	a.who.skills.gain("carry", 1.0e6)
	_check(is_equal_approx(a.who.carry_pace(), a.who.BACK_PACE_MOST), "the stronger, the faster: %.2f" % a.who.carry_pace())
	_end()


func _test_ends() -> void:
	for how: String in ["swims", "asleep", "dead", "vessel", "leap", "duel", "leaves"]:
		for link: int in 2:
			_begin()
			_ask(a, Protocol.CARRY_ASK, [2])
			var who = [a, b][link].who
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
				"duel":
					s.duels.duels[who.id] = {"ids": [1, 2]}
				"leaves":
					s.remove_player(who)
			_step()
			_check(a.who.carries == 0 and b.who.carried_by == 0 and s.carries.pairs.is_empty(), "it ends when one of them %s (%d)" % [how, link])
			s.duels.duels.clear()
			_end()


func _test_told() -> void:
	_begin()
	var c := _player(3, "Вова", 14.5)
	_ask(a, Protocol.CARRY_ASK, [2])
	var of_b := _of(b, Protocol.CARRY)
	_check(of_b == [[[], 1, "Аня", 0]], "the one carried is told by whom: %s" % [of_b])
	_check(_of(a, Protocol.CARRY) == [[[], 0, "", 2]], "the carrier whom")
	var m := Mirror.new(null)
	var entries := []
	for raw: PackedByteArray in c.flush():
		var e: Array = Protocol.decode(raw)
		if e[0] == Protocol.PERSON:
			entries.append_array(m.take_persons(e[1]))
		elif e[0] == Protocol.PEOPLE:
			entries.append_array(m.take_moves(e[1]))
	var on := {}
	for e: Array in entries:
		on[e[0]] = e[29]
	_check(on == {1: 0, 2: 1}, "and the others see who is on whose back: %s" % [on])
	c.leave()
	_end()


## The one carried goes up and down with the carrier's head: the table against the walk as it is drawn, each way.
func _test_bob() -> void:
	var d := Figure.data()
	var body := Figure.layer("body")
	var size := Vector2i(d.frame[0], d.frame[1])
	for row in d.directions.size():
		var tops: Array = d.animations.walk.frames.map(func(col: int) -> int:
			return body.get_region(Rect2i(Vector2i(col, row) * size, size)).get_used_rect().position.y)
		var standing: int = body.get_region(Rect2i(Vector2i(d.animations.idle.frames[0], row) * size, size)).get_used_rect().position.y
		_check(tops.map(func(y: int) -> int: return y - standing) == PlayerView.RIDE_BOB, "%s: %s" % [d.directions[row], tops])


static func _of(l: PlayerLink, kind: String) -> Array:
	return l.flush().map(func(p: PackedByteArray) -> Array: return Protocol.decode(p)).filter(func(e: Array) -> bool:
		return e[0] == kind).map(func(e: Array) -> Variant: return e[1])
