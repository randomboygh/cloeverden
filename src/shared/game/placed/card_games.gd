extends RefCounted
## Card games at a table for them (an item with `card_game` and a `prop`) or round a pack laid on a common table (`card_game`
## with `on_table`): two to six players, the party (CardParty) kept in the thing's record as the board games' is (BoardGames).
## The hands and the deck lie in its `hidden`, which only the save and this server know: Placed.told leaves it out, and each
## player asks for their own cards (`hand`). Anyone in reach may sit down, on anyone's land, till the party begins. A rule of
## the server: it takes the one acting as `who`, and every change sets the thing down anew (Placed.set_party).
##
## Poker is played with chips for branches, one to one (the items with `chip`): they go out of the bag as one sits down, and come
## back as one stands up or the party is over. `_stakes` keeps the last look of every party with chips by its own number:
## one that is on no table any more (the table broken, burned, taken up) gives each their chips back (`step`). What is due to a
## player who is not in the world waits in `owed` (kept in the save, `to_saved`) till they are.

const Party := preload("res://src/shared/game/people/card_party.gd")
const BoardParty := preload("res://src/shared/game/people/board_party.gd")
const Durak := preload("res://src/shared/game/people/durak_rules.gd")
const Poker := preload("res://src/shared/game/people/poker_rules.gd")
const CardBots := preload("res://src/shared/game/placed/card_bots.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const BoardGames := preload("res://src/shared/game/placed/board_games.gd")

## The seconds one whose time ran out last has for a move, till they make one themself.
const IDLE_SECS := 5.0
## What a player may do at the table (`act`).
const ACTS := ["start", "leave", "again", "close", "throw", "beat", "pass", "take", "done", "fold", "check", "call", "raise"]
## The chips all begin a cup with, and the least and the most one sits down to a free game with.
const STAKES := [20, 50, 100]
const LEAST_SUM := Poker.BIG
const MOST_SUM := 10000
## The seconds between the cards of the middle when nobody can bet any more, and those the hands lie open.
const RUN_SECS := 2.0
const SHOW_SECS := 7.0

var placed
var clock
## The players in the world (Session.players).
var players: Array = []
## Things with a party that goes on, by their key: looked at each step (`step`).
var _watched := {}
var _stakes := {}
## Player's number -> the branches they are to get back.
var owed := {}
var bots := CardBots.new()


func _day() -> float:
	return clock.now() if clock != null else 0.0


## `who` sits down to a new party at place `slot` of `e` and waits for others. Not while one stands there.
## `sum`: the chips of poker, one of STAKES for all in a cup, else those of `who`.
func begin(who, e: Dictionary, slot: int, game: String, rule: String, secs: int, sum: int, now: float) -> bool:
	if not Placed.is_card_place(e, slot) or not game in Party.GAMES or not rule in Party.RULES[game] or not secs in Party.SECS:
		return false
	var was := BoardGames.party_at(e, slot)
	if not was.is_empty() and was.stage != "over":
		who.nag("board", "[board_is_taken]")
		return false
	var p := Party.begin(game, rule, secs, who.id, str(who.player_name), now, _day())
	if was.get("game") == game and game == "durak":
		p.fool = was.fool
	p.n = int(was.get("n", 0)) + 1
	if game == "poker":
		if rule == "cup" and not sum in STAKES or not _stake(who, sum):
			return false
		Poker.begin(p, sum)
	placed.set_party(e, slot, p)
	return true


## `who` takes a free seat of the party that waits at place `slot` of `e`.
## To a free game of poker one sits down while it goes on too, with `sum` chips, and is dealt in with the next hand; to a cup with its stake.
func join(who, e: Dictionary, slot: int, sum: int, now: float) -> bool:
	var p := _party(e, slot)
	var open: bool = Party.waiting(p) or Party.going(p) and p.rule == "free"
	if not open or Party.seat_of(p, who.id) >= 0 or p.who.size() >= Party.SEATS:
		return false
	if p.game == "poker":
		if not _stake(who, p.stake if p.rule == "cup" else sum):
			return false
		Poker.sit(p, who.id, str(who.player_name).left(Party.NAME_LONG), p.stake if p.rule == "cup" else sum)
		_put(e, slot, p, p.at if Party.going(p) else now)
		return true
	p.who.append(who.id)
	p.names.append(str(who.player_name).left(Party.NAME_LONG))
	_put(e, slot, p, now)
	return true


## `who`, who sits at the party of place `slot` of `e`, calls a bot to it (CardBots): before it begins, to a free game of poker while it goes
## on too. At poker it has as many chips as they sat down with.
func call_bot(who, e: Dictionary, slot: int, now: float) -> bool:
	var p := _party(e, slot)
	var open: bool = Party.waiting(p) or Party.going(p) and p.rule == "free"
	if not open or Party.seat_of(p, who.id) < 0 or p.who.size() >= Party.SEATS:
		return false
	_seat_bot(p)
	_put(e, slot, p, p.at if Party.going(p) else now)
	return true


static func _seat_bot(p: Dictionary) -> void:
	var bot := CardBots.one_more(p)
	if p.game == "poker":
		Poker.sit(p, bot[0], bot[1], p.stake)
		return
	p.who.append(bot[0])
	p.names.append(bot[1])


## The cards of `who` at place `slot` of `e`: [the number their hand goes by (`drawn`), the cards]; [] for none.
func hand(who, e: Dictionary, slot: int) -> Array:
	var p := _party(e, slot)
	var s := Party.seat_of(p, who.id)
	return [p.drawn[s], p.hidden.hands[s]] if s >= 0 and p.has("hidden") else []


## `who` does `what` (one of ACTS) in the party at place `slot` of `e`, seen by them after its change number `n`: with their
## card `card`, on card `on` of the table where it takes one.
func act(who, e: Dictionary, slot: int, n: int, what: String, card: int, on: int, now: float) -> bool:
	var p := _party(e, slot)
	if p.is_empty() or not what in ACTS:
		return false
	var s := Party.seat_of(p, who.id)
	if what == "close":
		if not may_close(p, _day()):
			return false
		_break_off(e, slot, p)
		return true
	if s < 0:
		return false
	if what == "again":
		if p.stage != "over" or not begin(who, e, slot, p.game, p.rule, p.secs, int(p.get("stake", 0)), now):
			return false
		# The bots stay for the next one. The thing was set down anew by now.
		var bots_were: int = p.who.filter(Party.is_bot).size()
		if bots_were > 0:
			var set_anew: Dictionary = placed.by_key(e.key)
			var next := _party(set_anew, slot)
			for i in bots_were:
				_seat_bot(next)
			_put(set_anew, slot, next, now)
		return true
	if p.stage == "seats":
		return _at_seats(e, slot, p, s, what, now)
	if p.stage != "play" or not p.has("hidden"):
		return false
	if p.game == "poker":
		return _at_poker(e, slot, p, s, n, what, card, now)
	var waited: Array = Durak.waits(p)
	var ok := false
	match what:
		"leave":
			ok = Durak.leave(p, s)
		"throw":
			ok = Durak.throw(p, s, card)
		"beat":
			ok = Durak.beat(p, s, on, card)
		"pass":
			ok = Durak.pass_on(p, s, card)
		"take":
			ok = Durak.take(p, s)
		"done":
			# Said of the table as it was seen: another card may have come since.
			ok = n == p.n and Durak.done(p, s)
	if not ok:
		return false
	p.idle[s] = false
	# One of several who throws no more leaves the others the time they had.
	var same: bool = what == "done" and Durak.waits(p).all(func(t: int) -> bool: return t in waited) and not Durak.waits(p).is_empty() and not p.table.is_empty()
	_put(e, slot, p, p.at if same else now)
	return true


func _at_poker(e: Dictionary, slot: int, p: Dictionary, s: int, n: int, what: String, amount: int, now: float) -> bool:
	var turn: int = p.turn
	if what == "leave":
		if p.gone[s]:
			return false
		var back := Poker.leave(p, s)
		_put(e, slot, p, now if p.turn != turn or p.street == Poker.SHOWN and turn >= 0 else p.at)
		_give_back(back)
		return true
	# Said of the table as it was seen: a bet may have been raised since.
	if n != p.n or not Poker.act(p, s, what, amount):
		return false
	p.idle[s] = false
	_put(e, slot, p, now)
	return true


func _at_seats(e: Dictionary, slot: int, p: Dictionary, s: int, what: String, now: float) -> bool:
	var back: Array = []
	match what:
		"start":
			# Who sat down and is in the world no more does not play.
			for t in range(p.who.size() - 1, -1, -1):
				if not _is_here(p.who[t]):
					back.append_array(_unseat(p, t))
			if p.who.size() >= Party.LEAST:
				rules(p).deal(p)
			elif not p.who.is_empty():
				_put(e, slot, p, now)
				_give_back(back)
				return false
		"leave":
			back = _unseat(p, s)
		_:
			return false
	_put(e, slot, p, now)
	_give_back(back)
	return true


## Seat `s` empty before the party goes on; the chips to give back, [[number, chips]].
static func _unseat(p: Dictionary, s: int) -> Array:
	if p.game == "poker":
		var id: int = p.who[s]
		return [[id, Poker.unseat(p, s)]]
	p.who.remove_at(s)
	p.names.remove_at(s)
	return []


## The rules party `p` goes by.
static func rules(p: Dictionary) -> GDScript:
	return Poker if p.get("game") == "poker" else Durak


## The item played for: a branch.
static func chip() -> String:
	return Items.first_with("chip")


## `who` lays `sum` branches of the bag on the table for as many chips.
func _stake(who, sum: int) -> bool:
	if sum < LEAST_SUM or sum > MOST_SUM:
		return false
	if who.inventory.count(chip()) < sum:
		who.nag("board", "[poker_few_branches]")
		return false
	return who.inventory.remove(chip(), sum) == sum


## Chips go back as branches, `back` [[player's number, chips], …]: into the bag, at the feet what does not fit, later to who is away.
func _give_back(back: Array) -> void:
	for one: Array in back:
		if one[1] > 0 and not Party.is_bot(one[0]):
			owed[one[0]] = int(owed.get(one[0], 0)) + int(one[1])
	_pay()


func _pay() -> void:
	for who in players:
		if owed.has(who.id) and not who.is_dead():
			var n: int = owed[who.id]
			owed.erase(who.id)
			Inventory.give_or_lay(who, chip(), n)


## Takes party `p` off its table, everyone's chips given back.
func _break_off(e: Dictionary, slot: int, p: Dictionary) -> void:
	if p.has("chips") and p.stage != "over":
		_stakes.erase(p.id)
		_give_back(Poker.refund(p))
	placed.set_party(e, slot, {})


func to_saved() -> Dictionary:
	var out := {}
	for id: int in owed:
		out[str(id)] = owed[id]
	return out


func from_saved(d: Variant) -> void:
	owed.clear()
	for k: Variant in d if d is Dictionary else {}:
		if str(k).is_valid_int() and (d[k] is int or d[k] is float) and d[k] > 0:
			owed[str(k).to_int()] = mini(int(d[k]), Party.CHIPS)


## Whether anybody may close party `p` on game day `day`: one left alone for BoardGames.STALE days.
static func may_close(p: Dictionary, day: float) -> bool:
	return p.stage != "over" and day - p.day >= BoardGames.STALE


## The seconds left at `now` of the server's clock of run `run` to those party `p` waits for, -1.0 without a clock.
static func left(p: Dictionary, now: float, run := BoardParty.RUN) -> float:
	if not Party.going(p) or p.secs == 0:
		return -1.0
	var waited: Array = rules(p).waits(p)
	if waited.is_empty():
		return -1.0
	var secs: float = IDLE_SECS if waited.all(func(s: int) -> bool: return p.idle[s]) else float(p.secs)
	return clampf(secs - (now - p.at if p.run == run else 0.0), 0.0, secs)


## A copy of the party of cards at place `slot` of `e` to change, {} for none.
func _party(e: Dictionary, slot: int) -> Dictionary:
	return BoardGames.party_at(e, slot).duplicate(true) if Placed.is_card_place(e, slot) else {}


func _put(e: Dictionary, slot: int, p: Dictionary, at: float) -> void:
	p.n += 1
	p.at = at
	p.run = BoardParty.RUN
	p.day = _day()
	var nobody: bool = p.stage != "over" and Party.only_bots(p)
	if nobody or p.stage == "over":
		# Whoever had chips has been given them.
		_stakes.erase(p.get("id", 0))
	placed.set_party(e, slot, p if not nobody else {})


## Thing `e` came into the world (Placed.added): one with a party that goes on is looked at from now on.
func note(e: Dictionary) -> void:
	for slot in e.get("parties", []).size():
		if Placed.is_card_place(e, slot) and Party.busy(e.parties[slot]):
			_watched[e.key] = true
			if e.parties[slot].has("chips"):
				_stakes[e.parties[slot].id] = e.parties[slot]


## Whose time is out moves as it must (DurakRules.time_out); a clock of an earlier run of the server begins anew, and a party
## whose cards nobody knows (a record that came without them) is taken off the table.
func step(now: float) -> void:
	if not owed.is_empty():
		_pay()
	for key: Vector3i in _watched.keys():
		var e: Dictionary = placed.by_key(key)
		var on := false
		for slot in e.get("parties", []).size():
			var seen := BoardGames.party_at(e, slot)
			if not Placed.is_card_place(e, slot) or not Party.busy(seen):
				continue
			on = true
			if not Party.going(seen):
				continue
			if not seen.has("hidden"):
				_break_off(e, slot, seen)
				break
			var said := bots.step([key, slot], seen, now)
			if not said.is_empty():
				_bot_says(e, slot, seen, said, now)
				break
			if seen.game == "poker" and _poker_step(e, slot, seen, now):
				break
			# With nobody waited for (the cards of the middle come by themselves) no time runs out.
			if seen.secs == 0 or rules(seen).waits(seen).is_empty():
				continue
			if seen.run != BoardParty.RUN:
				placed.set_party(e, slot, seen.merged({"at": now, "run": BoardParty.RUN}, true))
				break
			if left(seen, now) <= 0.0:
				var p: Dictionary = seen.duplicate(true)
				rules(p).time_out(p)
				var day: float = p.day
				_put(e, slot, p, now)
				# Nobody was there: the day of the last act stays, so that the party may be closed.
				placed.by_key(key).parties[slot].day = day
				break
		if not on:
			_watched.erase(key)
	if _stakes.is_empty():
		return
	var there := {}
	for key: Vector3i in _watched:
		for p: Dictionary in placed.by_key(key).get("parties", []):
			there[p.get("id", 0)] = true
	for id: int in _stakes.keys():
		if not there.has(id):
			var p: Dictionary = _stakes[id]
			_stakes.erase(id)
			_give_back(Poker.refund(p))


## Whether player `id` may be waited for: in the world, or a bot.
func _is_here(id: int) -> bool:
	return Party.is_bot(id) or players.any(func(one) -> bool: return one.id == id)


## What a bot chose is done; were the rules against it, it does what one does whose time is out, so that nobody waits for it for ever.
func _bot_says(e: Dictionary, slot: int, seen: Dictionary, said: Array, now: float) -> void:
	if act(said[0], e, slot, seen.n, said[1], said[2], said[3], now):
		return
	Journal.warn("game", "a bot at cards was refused: %s" % [said.slice(1)])
	var p: Dictionary = seen.duplicate(true)
	rules(p).time_out(p)
	_put(e, slot, p, now)


## What of a hand of poker goes on by itself: the cards of the middle when nobody can bet, the next hand after the last one lay open a
## while, and the turn of who is not in the world, clock or none. True when the party changed.
func _poker_step(e: Dictionary, slot: int, seen: Dictionary, now: float) -> bool:
	if seen.run != BoardParty.RUN:
		return false
	var rest: float = now - seen.at
	var p: Dictionary = seen.duplicate(true)
	var back: Array = []
	if p.street == Poker.SHOWN:
		if rest < SHOW_SECS:
			return false
		back = Poker.after(p, p.who.filter(_is_here))
	elif p.turn < 0:
		if rest < RUN_SECS:
			return false
		Poker.run_on(p)
	elif rest >= IDLE_SECS and not _is_here(p.who[p.turn]):
		Poker.time_out(p)
	else:
		return false
	_put(e, slot, p, now)
	_give_back(back)
	return true
