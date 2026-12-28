extends RefCounted
## The player's duel as the server tells it (Protocol.DUEL; the rules are
## src/shared/game/people/duels.gd): the challenges waiting for an answer (`asks`: [[id, name]…]), the
## duel going on ({} none: "with", "name", "health" and "most" the other's, and "start" and "end",
## local seconds of its first blow and of its end) and whom the player challenged (`asked`, 0 none);
## how the last duel ended for the player (Protocol.DUEL_OVER, `over`). Asks the server to
## challenge, answer and give up through `game.net`.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Duels := preload("res://src/shared/game/people/duels.gd")
const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Guards := preload("res://src/shared/game/people/guards.gd")

## The challenges or the duel changed.
signal changed
## The player's duel ended for them: "won", "lost", "draw" or "off".
signal over(outcome: String)

## The ends of a duel the server tells (Duels.over).
const OUTCOMES := ["won", "lost", "draw", "off"]

var game
var asks: Array = []
var duel := {}
var asked := 0
## The level of the server's rival the duel going on, or the last one, is with (Duels.BOTS), -1 for a player.
var bot := -1
## The duel's clock (seconds), the wall's unless a shot sets its own (tools/shot: a duel filmed frame
## by frame).
var clock := Callable()


## `g` is the Main node (null in a unit test that gives only what it reads).
func _init(g = null) -> void:
	game = g


## The DUEL event's args: [challenges, duel, asked].
func take(waiting: Array, state: Array, to: int) -> void:
	asks = waiting.filter(func(e: Variant) -> bool: return e is Array and e.size() == 2 and e[0] is int and e[1] is String)
	asked = to
	var d := {}
	if state.size() == 6 and state[0] is int and state[1] is String and (state[2] is float or state[2] is int) \
			and (state[3] is float or state[3] is int) and state[4] is int and state[5] is int:
		var t := now()
		d = {"with": state[0], "name": state[1], "health": state[4], "most": maxi(1, state[5]),
			"start": t + clampf(float(state[2]), 0.0, 10.0), "end": t + clampf(float(state[2]) + float(state[3]), 0.0, 600.0)}
	duel = d
	if dueling():
		bot = Duels.BOTS.find(rival_name())
	changed.emit()


func dueling() -> bool:
	return not duel.is_empty()


## Whether the player's duel is with player `id`.
func against(id: int) -> bool:
	return dueling() and duel.with == id


## The other duellist's name as the server tells it.
func rival_name() -> String:
	return str(duel.get("name", ""))


## The other duellist's name as it is read ("" with no duel).
func rival() -> String:
	return Duels.called(rival_name())


## The other duellist's health (whole units, 0 with no duel).
func rival_health() -> int:
	return int(duel.get("health", 0))


## The most health the other duellist can have (whole units).
func rival_most() -> int:
	return int(duel.get("most", 100))


## The DUEL_OVER event's outcome: the player's duel ended so.
func take_over(outcome: String) -> void:
	if outcome in OUTCOMES:
		if bot >= 0 and outcome != "off" and game != null and game.get("settings") != null:
			game.settings.count_duel(bot, outcome == "won")
		over.emit(outcome)


## What a duel's hotbar shows of the bag's `slots` (the user's ask, 2026-12-22): its weapons
## (Tools.weapon), its best shield (Guards), then its medicine (it heals and is neither food nor drink: a bandage, a poultice),
## each once, in the bag's order, `most` at the most (the medicine stays before the last weapons).
## With no weapon in the bag its tools that may fight (Tools.fights) stand in their place.
static func things(slots: Array, most: int) -> Array:
	var weapons := []
	var tools := []
	var medicine := []
	var shield := ""
	for s in slots:
		if s == null or s[0] in weapons or s[0] in tools or s[0] in medicine:
			continue
		if Guards.share_of(s[0]) > 0.0:
			shield = Guards.shield_in([shield, s[0]])
		elif not Tools.weapon(s[0]).is_empty() and not Tools.bursts(Items.get_item(s[0])):
			weapons.append(s[0])
		elif Tools.fights(Tools.of(s[0])):
			tools.append(s[0])
		elif Items.heal(s[0]) > 0.0 and Items.food(s[0]) <= 0.0 and Items.drink(s[0]) <= 0.0:
			medicine.append(s[0])
	if weapons.is_empty():
		weapons = tools
	medicine = medicine.slice(0, most)
	if shield != "":
		medicine = [shield] + medicine.slice(0, most - 1)
	return weapons.slice(0, most - medicine.size()) + medicine


## Seconds to the duel's first blow (0 once it goes on).
func countdown() -> float:
	return maxf(0.0, float(duel.get("start", 0.0)) - now())


## The other duellist's number among the players (0 with no duel).
func rival_id() -> int:
	return int(duel.get("with", 0))


## Seconds left of the duel.
func left() -> float:
	return maxf(0.0, float(duel.get("end", 0.0)) - maxf(now(), float(duel.get("start", 0.0))))


func ask(id: int) -> void:
	game.net.request(Protocol.DUEL_ASK, [id])


func answer(id: int, yes: bool) -> void:
	game.net.request(Protocol.DUEL_ANSWER, [id, yes])


## Calls a rival of level `level` (Duels.BOTS) the server plays («Тестирование»);
## the settings count how it ends (Settings.count_duel).
func call_bot(level: int) -> void:
	game.net.request(Protocol.DUEL_BOT, [level])


## Gives the duel up, or takes the challenge back.
func give_up() -> void:
	game.net.request(Protocol.DUEL_YIELD, [])


## The duel's clock now (seconds).
func now() -> float:
	return float(clock.call()) if clock.is_valid() else Time.get_ticks_msec() / 1000.0
