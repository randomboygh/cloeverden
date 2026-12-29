extends "res://tests/unit/test_case.gd"
## The rivals the server plays in duels (src/server/duel_bots.gd, Protocol.DUEL_BOT): who may call one, that it comes
## up near and the duel counts down, its weapon as strong as the caller's best, that it strikes, binds its wounds and
## leaves with what it shot, what a win gives, and that nothing of it stays in the world's save.

const PlayerLink := preload("res://src/server/player_link.gd")
const DuelBots := preload("res://src/server/duel_bots.gd")
const DuelBot := preload("res://src/server/duel_bot.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Duels := preload("res://src/shared/game/people/duels.gd")
const ClientDuel := preload("res://src/client/game/duel.gd")

const SIZE := 64
const SWORD := "tools:iron_sword"

var s: Session
var a: PlayerLink
var _seq := 0


func run() -> void:
	_test_called()
	_test_weapon()
	_test_fight()
	_test_shots()
	_test_fall()
	_test_only_blows()
	_test_client()


func _begin() -> void:
	var w := WorldData.new(8, Vector2i(SIZE, SIZE))
	for z in SIZE:
		for x in SIZE:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	s = Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	s.placed.read_footprints()
	a = PlayerLink.new(s)
	a.who.id = 1
	a.who.player_name = "Аня"
	a.requests.paced = false
	a.requests.may_cheat = true
	a.who.teleport(Vector3(16.0, 1.0, 16.0))
	a.who.feet_cell = Vector3i(32, 2, 32)


func _end() -> void:
	a.leave()
	s.close()


func _call(level: Variant) -> Variant:
	_seq += 1
	a.requests._sparing_times.clear()
	return a.requests.handle(Protocol.request(Protocol.DUEL_BOT, _seq, [level]))[1]


## The rival called, its duel past the countdown.
func _rival(level := 0) -> DuelBot:
	_check(_call(level) == true, "a rival comes")
	var bot: DuelBot = s.duel_bots.bots[0][0]
	s.duels.duels[1].start = Time.get_ticks_msec() / 1000.0 - 0.01
	return bot


func _test_called() -> void:
	_begin()
	a.requests.may_cheat = false
	_check(_call(0) == false and s.duel_bots == null, "one who may not cheat calls nobody")
	a.requests.may_cheat = true
	_check(_call(3) == false and _call(-1) == false and _call("0") == false and s.players.size() == 1, "nor a level that is none")
	_check(_call(2) == true and s.players.size() == 2, "a rival comes into the world")
	var bot: DuelBot = s.duel_bots.bots[0][0]
	var now := Time.get_ticks_msec() / 1000.0
	_check(s.duels.counting(1, bot.id, now) and bot.at.distance_to(a.who.at) < Duels.REACH, "near, and the duel counts down")
	_check(_call(0) == false and s.players.size() == 2, "a second one does not come into the duel")
	_check(not s.fights.safe(bot.id), "it shows no newcomer's protection")
	# The game stood still: so did the duel.
	var start: float = s.duels.duels[1].start
	s.duel_bots.step(0.05)
	s.duel_bots._last -= 10.0
	s.duel_bots.step(0.05)
	_check(absf(float(s.duels.duels[1].start) - start - 10.0) < 0.5, "a pause of the game is not counted")
	a.leave()
	s.duel_bots.step(0.05)
	_check(s.players.is_empty() and s.duel_bots.bots.is_empty(), "the caller gone, it goes too")
	s.close()
	_check(s.duel_bots == null, "a closed world keeps none")
	_begin()
	s.rules.duels = false
	_check(_call(0) == false and s.players.size() == 1, "none come where duels are off")
	s.rules.duels = true
	for z in SIZE:
		for x in SIZE:
			if maxi(absi(x - 32), absi(z - 32)) > 2:
				s.world.set_cell(x, 2, z, Mat.STONE)
				s.world.set_cell(x, 3, z, Mat.STONE)
	_check(_call(0) == false and s.players.size() == 1, "nor where there is no room")
	_end()


## In a duel the action button only strikes, however far the rival is: no grass cut, no hole dug; after it the hands work
## as before.
func _test_only_blows() -> void:
	_begin()
	a.who.give(SWORD, 1)
	var bot := _rival()
	bot.teleport(Vector3(26.0, 1.0, 26.0))
	_check(s.actions.front_kind(a.who) == "dig", "bare hands have ground to dig here")
	var before := _ground()
	for held in ["", SWORD]:
		a.who.hands = [held, ""]
		a.who.vitals.stamina = a.who.vitals.MAX
		var done: Dictionary = s.actions.act_in_front(a.who, 40)
		_check(done.get("work", "none") == "" and done.time > 0.0 and _ground() == before,
			"a duellist's press with «%s» swings at the air: %s" % [held, done])
	s.duels.give_up(a.who, s.players)
	a.who.hands = ["", ""]
	a.who.vitals.stamina = a.who.vitals.MAX
	s.actions.act_in_front(a.who, 40)
	_check(_ground() != before, "after the duel the hands dig again")
	_end()


## The cells round Аня's feet.
func _ground() -> Array:
	var out := []
	for z in range(29, 36):
		for x in range(29, 36):
			for y in range(0, 4):
				out.append(s.world.get_cell(x, y, z))
	return out


func _test_weapon() -> void:
	_begin()
	_check(DuelBots.weapon_for(a.who) == "", "with no weapon in the bag the rival has its fists")
	a.who.give(SWORD, 1)
	var best := int(Tools.weapon(SWORD).power)
	var kinds := {}
	for i in 60:
		var t := Tools.weapon(DuelBots.weapon_for(a.who))
		kinds[t.tool] = true
		if int(t.power) > best or int(t.power) < best - DuelBots.POWER_SLACK:
			_check(false, "%s is as strong as the player's best" % t.id)
	_check(kinds.size() > 1, "the kinds of weapon change: %s" % [kinds.keys()])
	_check(Tools.weapon(DuelBots.weapon_for(a.who, ["sword"])).tool == "sword", "or are those asked for")
	_end()


## Аня stands still beside a master: she is struck, loses, and gets her health back; then she wins against one left with a
## little health: hunting grows, no part of the card comes, and the rival is gone after its bow.
func _test_fight() -> void:
	_begin()
	a.who.give(SWORD, 1)
	var overs: Array = []
	var fought: Array = []
	s.duels.over.connect(func(id: int, outcome: String) -> void: overs.append([id, outcome]))
	s.duels.fought.connect(func(id: int) -> void: fought.append(id))
	var bot := _rival(2)
	bot.arm = ""
	bot.hands = ["", ""]
	bot.at = a.who.at + Vector3(1.0, 0.0, 0.0)
	a.who.vitals.health = 12.0
	s.duels.duels[1].kept[1] = [100.0, 0.0]
	for i in 200:
		if not s.duels.in_duel(1):
			break
		s.duel_bots.step(0.05)
	_check(overs.has([1, "lost"]) and overs.has([bot.id, "won"]) and a.who.vitals.health == 100.0,
		"a master strikes one who stands still down, whose health comes back")
	s.duel_bots.step(0.05)
	_check(bot.gesture == "bow", "it bows")
	# Called again while it bows, the old one makes room.
	bot = _rival(0)
	_check(s.players.size() == 2, "one rival at a time")
	bot.at = a.who.at + Vector3(1.0, 0.0, 0.0)
	bot.vitals.health = 3.0
	a.who.hands = [SWORD, ""]
	a.who.facing = Vector2i(1, 0)
	var was: float = a.who.skills.points_of("core:hunting") if "core:hunting" in a.who.skills.points else 0.0
	_check(s.actions.strike(a.who).get("hit") == true and overs.has([1, "won"]), "the last blow wins")
	var id := ""
	for k: String in a.who.skills.points:
		if k.ends_with("hunting"):
			id = k
	_check(id != "" and float(a.who.skills.points[id]) >= was + DuelBots.WIN[0], "a win teaches a little hunting")
	_check(fought.is_empty(), "and is no duel with a player for the cards")
	for i in 80:
		s.duel_bots.step(0.05)
	_check(s.players.size() == 1 and s.duel_bots.bots.is_empty() and not s.duels.bots.has(bot.id), "then it is gone")
	_check(not s.fights.played.has(bot.id) and not s.fights.brave.has(bot.id), "with no trace in the save")
	# Hurt and out of reach it binds its wounds, once.
	bot = _rival(1)
	bot.at = a.who.at + Vector3(3.5, 0.0, 0.0)
	bot.vitals.health = 20.0
	for i in 60:
		bot.fight(0.05, true)
		if bot.vitals.health > 20.0:
			break
	_check(bot.vitals.health > 20.0 and bot.inventory.count(bot.medicine) == 0, "it binds its wounds out of reach")
	_end()


## What a rival shot goes with it.
func _test_shots() -> void:
	_begin()
	var bot := _rival(1)
	bot.arm = Items.with_tool("bow")
	bot._stock()
	bot.hands = [bot.arm, ""]
	bot._look()
	bot._hold = 0.0
	bot._loose()
	_check(bot.shots.size() == 1 and s.world.drops.size() == 1 and bot.work[0] == "aim", "an arrow it shot lies there, and is shown shot")
	s.duel_bots._leave(s.duel_bots.bots[0])
	_check(s.world.drops.is_empty() and s.players.size() == 1, "and is gone with it")
	_end()


## One that dies of something else leaves neither a sack nor a cross; the duel breaks off.
func _test_fall() -> void:
	_begin()
	var bot := _rival(1)
	var things: int = s.placed.things.size()
	bot.vitals.wound(500.0, "fall")
	s.step_players(0.05)
	s.step_players(0.05)
	_check(not s.duels.in_duel(1) and s.players.size() == 1, "a rival dead of a fall is gone and the duel broken off")
	_check(s.world.drops.is_empty() and s.placed.things.size() == things, "with no sack and no cross")
	_end()


## The game knows a rival by its name and puts it into its language.
func _test_client() -> void:
	var d := ClientDuel.new()
	d.take([], [7, Duels.BOTS[1], 1.0, 180.0, 100, 100], 0)
	_check(d.bot == 1 and d.rival() == Lang.t("[duel_fighter]") and d.rival() != Duels.BOTS[1], "the rival is named in the player's language")
	d.take([], [], 0)
	_check(d.bot == 1, "and remembered till the word how the duel ended")
	d.take([], [8, "Боря", 1.0, 180.0, 100, 100], 0)
	_check(d.bot == -1 and d.rival() == "Боря", "a player's name stays as it is")
