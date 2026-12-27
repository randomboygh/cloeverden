extends RefCounted
## Shields (backlog 2ав.3): one held in either hand is raised before the body (Protocol.GUARD) and takes its item's `guard`
## share of every blow from before it: a beast's bite (Wildlife), a player's blow or shot (Fights), in a duel too. Each blow
## taken costs strength (Vitals.COSTS "block") and wears the shield by one; with no strength left it goes down and the blow
## lands whole. One with a shield up walks at PACE and neither strikes nor works (Requests); from the side and from
## behind it covers nothing. The state is the character's `guard`: the shield's id, "" none up.

const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The share of the walking pace with a shield up (Character.load_pace).
const PACE := 0.5
## Seconds from the word to a shield that covers: none is thrown up in the moment a blow lands.
const RAISE := 0.15
## How wide a raised shield covers: the cosine of the half angle between the way faced and the one who strikes.
const COVERS := 0.4

## The shield `id` of `who` met a blow that came from `from` (world units); `up`: they hold it up still.
signal blocked(who, id: String, from: Vector3, up: bool)

## The rules (Rules: tool_wear).
var rules


## The share of a blow item `id` takes held up, 0 for no shield.
static func share_of(id: String) -> float:
	return float(Items.get_item(id).get("guard", 0.0)) if id != "" else 0.0


## The shield in the hands `held` ([left, right]): the better of two, "" for none.
static func shield_in(held: Array) -> String:
	var best := ""
	for id: String in held:
		if share_of(id) > share_of(best):
			best = id
	return best


## Whether the body of `who` may hold a shield up: on its feet, awake, on nobody's back and with nobody on its own.
static func able(who) -> bool:
	return not who.is_dead() and not who.asleep() and not who.body.swimming and who.riding == "" and who.steed == 0 \
		and who.carries == 0 and who.carried_by == 0


## `who` raises the shield in their hands (`on`) or lowers it; whether it is as asked.
func raise(who, on: bool) -> bool:
	if not on:
		who.guard = ""
		return true
	var id := shield_in(who.in_hands())
	if id == "" or not able(who):
		who.guard = ""
		return false
	if who.guard == "":
		who.guard_from = Time.get_ticks_msec() / 1000.0
	who.guard = id
	# A weapon drawn is let down unshot.
	who.draw_from = INF
	return true


## A shield that left the hands, or whose holder fell asleep, swims or rides, is not up any more (every step of the session).
func step(people: Array) -> void:
	for who in people:
		if who.guard != "" and not (able(who) and who.in_hands().has(who.guard)):
			who.guard = ""


## The share of a blow from `from` (world units) the shield of `who` takes now: 0 with none up, not up yet or not before
## the body.
func covers(who, from: Vector3) -> float:
	var id: Variant = who.get("guard")
	if not id is String or id == "" or not able(who) or not who.in_hands().has(id) \
			or Time.get_ticks_msec() / 1000.0 - who.guard_from < RAISE:
		return 0.0
	var off := Vector2(from.x - who.position.x, from.z - who.position.z)
	if off.length() > 0.01 and off.normalized().dot(Vector2(who.facing_step()).normalized()) < COVERS:
		return 0.0
	return share_of(id)


## A blow from `from` at `who`: the share of it the shield took, 0 for none. Taken, it cost the strength and the wear, and
## a shield nobody has the strength to hold went down before it.
func take(who, from: Vector3) -> float:
	var share := covers(who, from)
	if share <= 0.0:
		return 0.0
	var id: String = who.guard
	if not who.vitals.spend("block"):
		who.guard = ""
		who.nag("shield_down", "[no_strength_to_hold_the_shield]")
		blocked.emit(who, id, from, false)
		return 0.0
	if (rules == null or rules.tool_wear) and who.inventory.wear_tool(id, int(Items.get_item(id).durability)):
		who.say(Lang.line("[broke]", [Items.title(id)]))
		if not who.in_hands().has(id):
			who.guard = ""
	blocked.emit(who, id, from, who.guard != "")
	return share
