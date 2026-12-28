extends RefCounted
## The rivals the server plays in duels («Дуэль с ботом» of «Тестирование», Protocol.DUEL_BOT; the user's picks
## 2026-12-27): one who may cheat here calls a rival of a level (Duels.BOTS), it comes up a few steps away and the duel
## (Duels) begins at once, with its countdown. After it the rival bows and is gone, with what it shot. Its weapon is
## as strong as the best in the player's bag, of a kind by chance; with none there it fights with its fists. A win gives
## a little hunting (WIN), as a straw dummy only below level WIN_UNTIL; no parts of the card «Дуэль» come of it
## (Duels.fought). Made by the first call (Requests), stepped by the session with its players (Session.duel_bots), so it works
## alike in single player and on a server.

const DuelBot := preload("res://src/server/duel_bot.gd")
const Duels := preload("res://src/shared/game/people/duels.gd")
const Workshop := preload("res://src/shared/game/craft/workshop.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## Rivals in the world at once.
const MOST := 4
## Their numbers begin here: over any player's own, under those made up for shapes in the dark (PlayerLink.ALIAS).
const FIRST_ID := 1 << 29
## How far from the player one comes up (cells), the best first.
const OFF := [7, 6, 8, 5]
## A weapon this much weaker than the player's best still counts as as strong.
const POWER_SLACK := 1
## Seconds it stays after the duel, bowing.
const STAYS := 3.0
## The points of hunting a win gives, by level, and the level of the skill from which it gives none.
const WIN := [3.0, 6.0, 10.0]
const WIN_UNTIL := 4
## A longer stop between two steps (seconds) is a pause of the game: the duel waits it out.
const PAUSE := 0.4

var session
## The rivals here: [DuelBot, its workshop, seconds since its duel ended (-1: it goes on)].
var bots: Array = []
var _last := -INF
var _made := 0


func _init(s) -> void:
	session = s
	s.duels.over.connect(_on_over)


## `who` calls a rival of level `level`: true when it came and the duel counts down.
func call_rival(who, level: int) -> bool:
	if level < 0 or level >= Duels.BOTS.size() or who.is_dead() or session.duels.in_duel(who.id):
		return false
	if not session.duels.on():
		who.nag("duel", "[duels_are_off_on_this_server]")
		return false
	# The one of the duel before, still bowing, makes room.
	for b: Array in bots.duplicate():
		if b[0].rival == who:
			_leave(b)
	if bots.size() >= MOST:
		who.nag("duel", "[too_many_duel_bots]")
		return false
	var spot := _spot(who)
	if not spot.is_finite():
		who.nag("duel", "[no_room_for_a_duel]")
		return false
	var bot := DuelBot.new()
	bot.id = FIRST_ID + _made
	_made += 1
	bot.player_name = Duels.BOTS[level]
	bot.looks = Looks.random(Dice.fresh())
	var shop := Workshop.new(bot, session.placed, session.rules)
	bot.tool_used.connect(shop.use_tool)
	session.add_player(bot, shop)
	bot.teleport(spot)
	bot.feet_cell = Vector3i((spot / CELL + Vector3(0.0, 0.01, 0.0)).floor())
	bot.home = spot
	bot.arm_for(session, who, level, weapon_for(who), weapon_for(who, ["sword", "knife"]))
	_dress(bot)
	var b := [bot, shop, -1.0]
	bots.append(b)
	var now := Time.get_ticks_msec() / 1000.0
	session.duels.bots[bot.id] = true
	# No newcomer: the others see no protection on it (Fights.safe).
	session.fights.brave[bot.id] = true
	if not session.duels.ask(who, bot, now) or not session.duels.answer(bot, who, who.id, true, now):
		_leave(b)
		return false
	return true


## The weapon of a rival of `who`: of a kind by chance among those that have one as strong as the best in their bag
## (POWER_SLACK less at most), of `only` these kinds when given; "" for none in the bag.
static func weapon_for(who, only: Array = []) -> String:
	var best := 0
	for s in who.inventory.slots:
		if s != null:
			best = maxi(best, int(Tools.weapon(s[0]).get("power", 0)))
	if best <= 0:
		return ""
	var kinds := {}
	for id: String in Items.IDS:
		var t := Tools.weapon(id)
		var power := int(t.get("power", 0))
		if t.is_empty() or power > best or power < best - POWER_SLACK or power < 1 or not (only.is_empty() or t.tool in only):
			continue
		var kind: String = "bow" if t.tool == "sling" else str(t.tool)
		if not kinds.has(kind) or power > int(Tools.weapon(kinds[kind]).power):
			kinds[kind] = id
	return kinds.values()[Dice.below(kinds.size())] if not kinds.is_empty() else ""


## Clothes of its own by chance, of what warms the head, the body, the legs and the feet.
static func _dress(bot) -> void:
	for on: String in ["head", "body", "legs", "feet"]:
		var fits := Array(Items.IDS).filter(func(id: String) -> bool:
			return Items.wear_on(id) == on and float(Items.get_item(id).get("warmth", 0.0)) > 0.0)
		if not fits.is_empty() and (on != "head" or Dice.unit() < 0.5):
			bot.inventory.put_on([fits[Dice.below(fits.size())], 1])


## Where a rival comes up: OFF cells from `who`, on dry ground one can walk to straight from them; INF for nowhere.
func _spot(who) -> Vector3:
	var p: Vector3 = who.position / CELL
	var first := Dice.angle()
	for off: int in OFF:
		for k in 12:
			var dir := Vector2.from_angle(first + TAU * k / 12.0)
			var y := floori(p.y + 0.01)
			for i in range(1, off + 1):
				y = DuelBot.floor_at(session.world, floori(p.x + dir.x * i), floori(p.z + dir.y * i), y)
				if y <= DuelBot.NO_FLOOR:
					break
			if y <= DuelBot.NO_FLOOR:
				continue
			var at := Vector3(floorf(p.x + dir.x * off) + 0.5, y, floorf(p.z + dir.y * off) + 0.5) * CELL
			if not who.body.blocked(at):
				return at
	return Vector3.INF


## `delta` seconds of the rivals (Session.step_players).
func step(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var stood := now - _last if is_finite(_last) else 0.0
	_last = now
	for b: Array in bots.duplicate():
		var bot: DuelBot = b[0]
		if stood > PAUSE:
			session.duels.wait_out(bot.id, stood)
		if not session.players.has(bot.rival):
			_leave(b)
		elif session.duels.in_duel(bot.id):
			bot.fight(delta, session.duels.fighting(bot.id, bot.rival.id, now))
		elif bot.is_dead():
			_leave(b)
		else:
			if b[2] < 0.0:
				b[2] = 0.0
				bot.bow()
			b[2] += delta
			bot.rest(delta)
			if b[2] >= STAYS:
				_leave(b)
	if bots.is_empty():
		_last = -INF


## Rival `b` (an entry of `bots`) leaves the world with what it shot; no trace of its number stays in the save.
func _leave(b: Array) -> void:
	bots.erase(b)
	var bot: DuelBot = b[0]
	for s: Array in bot.shots:
		var i: int = session.world.drops.get(s[0], []).find_custom(func(d: Array) -> bool: return is_same(d, s[1]))
		if i >= 0:
			session.world.take_drop(s[0], i)
			session.actions.drops_changed.emit(s[0])
	session.remove_player(bot)
	session.duels.bots.erase(bot.id)
	session.fights.played.erase(bot.id)
	session.fights.brave.erase(bot.id)
	bot.rival = null
	bot.session = null


## The world closes (Session.close).
func close() -> void:
	for b: Array in bots.duplicate():
		_leave(b)
	session.duels.over.disconnect(_on_over)
	session = null


## A duel ended for player `id`: one who beat a rival of ours learns a little.
func _on_over(id: int, outcome: String) -> void:
	if outcome != "won":
		return
	for b: Array in bots:
		var who = b[0].rival
		if who != null and who.id == id and b[2] < 0.0 and who.skills.level_of("hunt") < WIN_UNTIL:
			who.skills.gain("hunt", WIN[b[0].level])
