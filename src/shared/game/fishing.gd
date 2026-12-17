extends RefCounted
## Fishing (plan/design: the user's ask of 2026-11-02): a line cast with a rod into open
## water (WorldActions.fish casts it and pulls it out), its float lying where it fell.
## The fish are the animals that swim and have a `catch` (Wildlife, content `creatures`):
## every LURE_EVERY seconds one within LURE_REACH of the float may come to it, with
## chance LURE_BAIT while bait is on the hook (one of the rod's `ammo` from the bag a
## cast) and LURE_BARE without, times the rod's `lure` (a winter rod's is more). It swims there (Animal.bait) and once at the float bites
## for BITE seconds (Character.bite: the float dips): a pull then takes it out of the
## water into the bag as its `catch`. A bite let go, the fish has eaten the bait and swims
## off. A line is reeled in by itself when its angler walks off or puts the rod away,
## sleeps or dies, or the water freezes. A fish bites in its own hours (its `bites`, parts of
## the day: Clock.day_part); out of them it comes only its `off_hours` of the times
## (hours_chance; a fifth by default). The time a line was in the water teaches fishing
## too, CAST_POINTS a second up to CAST_MOST seconds a cast, paid when it comes out (a catch
## gives the skill's `each` besides). A fish pulled out weighs what roll_weight gives (its item's
## `catch_weight`); one of its `trophy` weight or more comes out apart as a trophy, its weight and its
## angler's name its text (trophy_text, backlog 2г item 16). A step of the session (Session.step_things).

const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Quality := preload("res://src/shared/game/quality.gd")
const Inventory := preload("res://src/shared/game/inventory.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")

const CELL := WorldData.CELL
## Seconds between the rolls for a fish to come to the float, and the chance of one with
## bait on the hook and without.
const LURE_EVERY := 1.0
const LURE_BAIT := 0.3
const LURE_BARE := 0.04
## How far from the float a fish sees it, in world units.
const LURE_REACH := 5.0
## A fish this near the float (world units, over the ground) bites; one that has not got
## there in COME_MAX seconds swims off.
const BITE_NEAR := 0.3
const COME_MAX := 10.0
## Seconds a fish bites: the time to pull it out.
const BITE := 2.5
## A fish let go flees from the float this long, in seconds.
const SCARED := 2.0
## The angler may stand this far from where they cast before the line is reeled in, in
## world units.
const WANDER := 0.75
## Fishing points a second of a line in the water, and the most seconds of one cast that count.
const CAST_POINTS := 0.25
const CAST_MOST := 40.0
const Dice := preload("res://src/shared/game/dice.gd")
## A fish's weight is its `catch_weight` range at a roll of 0..1 raised to WEIGHT_POW (oftener light than
## heavy: a tenth of the catch from 0.9^3, about 73% of the way up); the angler's skill share (0..1) lowers
## the power by up to SKILL_LIFT of it.
const WEIGHT_POW := 3.0
const SKILL_LIFT := 0.4
## The most letters of the angler's name a trophy keeps.
const NAME_MOST := 24


class Line:
	## Where the float lies, and where the angler stood when casting.
	var at := Vector3.ZERO
	var from := Vector3.ZERO
	## The rod's bait on the hook ("" none).
	var bait := ""
	## The fish coming to the float or biting (Wildlife.Animal), and the seconds it has come.
	var fish = null
	var coming := 0.0
	## Seconds of the bite left, 0 when none bites.
	var bite := 0.0
	## Seconds to the next roll for a fish to come.
	var wait := 0.0
	## How many times likelier a fish comes than with a plain rod (the rod's `lure`).
	var lure := 1.0
	## Seconds the line has been in the water.
	var time := 0.0


var world
## The animals (Wildlife): the fish come from them.
var wildlife
var rng := Dice.fresh()
## The lines cast, by character.
var lines := {}


## Whether `who` has a line in the water.
func has_line(who) -> bool:
	return lines.has(who)


## Casts the line of `who` with the float at world point `at`: one `bait` from the bag
## goes on the hook when there is any ("" for a rod without); `lure` is the rod's.
func cast(who, at: Vector3, bait: String, lure := 1.0) -> void:
	var line := Line.new()
	line.at = at
	line.lure = maxf(lure, 0.0)
	line.from = who.position
	if bait != "" and who.inventory.count(bait) > 0:
		who.inventory.remove(bait, 1)
		line.bait = bait
	line.wait = rng.randf() * LURE_EVERY
	lines[who] = line
	who.line = at
	who.bite = false


## Pulls the line of `who` out of the water: {"from": the float, "caught": the item of
## the fish taken out while it bit ("" none), "bit": whether one bit, "full": the bag
## had no room for it}. The bait not eaten goes back into the bag. Empty without a line.
func pull(who) -> Dictionary:
	var line: Line = lines.get(who)
	if line == null:
		return {}
	_end(who, line)
	var out := {"from": line.at, "caught": "", "bit": line.bite > 0.0, "full": false, "grams": 0, "trophy": false}
	var fish = line.fish
	if line.bite > 0.0 and fish != null and not fish.gone:
		var catch := catch_of(fish)
		var sk = who.get("skills")
		var grams := roll_weight(catch, 0.0 if sk == null else sk.share_of("fish"), rng.randf())
		var text := trophy_text(grams, str(who.get("player_name")) if who.get("player_name") != null else "") \
				if is_trophy(catch, grams) else ""
		if catch != "" and who.give(catch, 1, 0, Quality.by_hand_of(who, "fish"), text) > 0:
			out.caught = catch
			out.grams = grams
			out.trophy = text != ""
			wildlife.take(fish)
			return out
		out.full = catch != ""
	if line.bait != "" and line.bite <= 0.0:
		Inventory.give_or_lay(who, line.bait, 1)
	return out


## The lines for `delta` seconds (see the top).
func step(delta: float) -> void:
	for who in lines.keys():
		var line: Line = lines[who]
		line.time += delta
		if not _holds(who, line):
			_end(who, line)
			if line.bait != "" and not who.is_dead():
				Inventory.give_or_lay(who, line.bait, 1)
			continue
		var fish = line.fish
		if fish != null and fish.gone:
			line.fish = null
			line.bite = 0.0
			who.bite = false
			fish = null
		if fish == null:
			line.wait -= delta
			if line.wait <= 0.0:
				line.wait = LURE_EVERY
				if rng.randf() < (LURE_BAIT if line.bait != "" else LURE_BARE) * line.lure:
					_lure(line)
			continue
		if line.bite > 0.0:
			line.bite -= delta
			if line.bite <= 0.0:
				# Let go: it took the bait and swims off.
				line.bite = 0.0
				line.bait = ""
				_let_go(line)
				who.bite = false
			continue
		line.coming += delta
		if Vector2(fish.pos.x - line.at.x, fish.pos.z - line.at.z).length() <= BITE_NEAR:
			line.bite = BITE
			who.bite = true
		elif line.coming > COME_MAX:
			_let_go(line)


## The nearest fish that would bite within `reach` of world point `at` (null none).
func fish_near(at: Vector3, reach := LURE_REACH):
	if wildlife == null:
		return null
	var best = null
	var best_d := reach
	for a in wildlife.animals:
		if a.gone or a.bait.is_finite() or catch_of(a) == "":
			continue
		var d := Vector2(a.pos.x - at.x, a.pos.z - at.z).length()
		if d < best_d:
			best = a
			best_d = d
	return best


## The item animal `a` becomes in the bag when pulled out ("" for one that does not bite:
## not a swimmer, or nothing to catch).
static func catch_of(a) -> String:
	var spec: Dictionary = AiRules.SPECIES.get(a.kind, {})
	var id: String = spec.get("catch", "")
	return id if id != "" and spec.get("swims", false) and Items.has(id) else ""


## What fish `item` pulled out weighs, in grams (0 for a thing with no `catch_weight`): its range at roll `u`
## (0..1) raised to WEIGHT_POW, less by the angler's skill share `share` (0..1, see SKILL_LIFT).
static func roll_weight(item: String, share: float, u: float) -> int:
	var range_kg: Array = Items.get_item(item).get("catch_weight", []) if Items.has(item) else []
	if range_kg.size() < 2:
		return 0
	var lo := float(range_kg[0])
	var hi := maxf(lo, float(range_kg[1]))
	var w := lo + (hi - lo) * pow(clampf(u, 0.0, 1.0), WEIGHT_POW / (1.0 + SKILL_LIFT * clampf(share, 0.0, 1.0)))
	return maxi(1, roundi(w * 1000.0))


## Whether fish `item` of `grams` is a trophy: its item's `trophy` weight or more.
static func is_trophy(item: String, grams: int) -> bool:
	var line: float = Items.get_item(item).get("trophy", 0.0) if Items.has(item) else 0.0
	return line > 0.0 and grams > 0 and grams >= roundi(line * 1000.0)


## A trophy fish's text in the bag (Inventory.text_of): "<grams>|<angler's name>", the name made safe and cut.
static func trophy_text(grams: int, angler: String) -> String:
	return "%d|%s" % [maxi(1, grams), Protocol.clean_text(angler, NAME_MOST).replace("|", " ")]


## The grams of a trophy fish's text (trophy_text), 0 for one that is none.
static func trophy_grams(text: String) -> int:
	return Inventory.trophy_grams(text)


## The angler's name of a trophy fish's text (trophy_text), "" for none.
static func trophy_angler(text: String) -> String:
	var cut := text.find("|")
	return text.substr(cut + 1) if cut >= 0 and trophy_grams(text) > 0 else ""


## A trophy's text as it may be kept for fish `item` (a save's, a board's): trophy_text of its parts, "" when
## it is no trophy of that fish.
static func clean_trophy(item: String, text: String) -> String:
	var g := trophy_grams(text)
	return trophy_text(g, trophy_angler(text)) if g > 0 and Items.get_item(item).get("trophy", 0.0) > 0.0 else ""


## Whether the line of `who` stays in the water.
func _holds(who, line: Line) -> bool:
	if who.is_dead() or who.vitals.asleep or world.frozen_at(floori(line.at.x / CELL), floori(line.at.z / CELL)) \
			or not Tools.can_fish(who.tool()):
		return false
	var at: Vector3 = who.position
	return Vector2(at.x - line.from.x, at.z - line.from.z).length() <= WANDER


## How readily animal `a` comes to a float or a fish trap now: 1 in its hours of biting
## (its `bites`, any when none listed), its `off_hours` out of them. A fish of a pond (let out
## there by a player, ActionsPond: it has an owner) comes at any hour.
static func hours_chance(a, clock) -> float:
	if a.owner >= 0:
		return 1.0
	var spec: Dictionary = AiRules.SPECIES.get(a.kind, {})
	var bites: Array = spec.get("bites", [])
	if bites.is_empty() or clock == null or clock.day_part() in bites:
		return 1.0
	return float(spec.get("off_hours", 0.2))


## Whether fish species `spec` is about and in its hours of biting at the time of `clock`
## (the book's «bites now»).
static func bites_now(spec: Dictionary, clock) -> bool:
	var seasons: Array = spec.get("seasons", [])
	if clock == null or (not seasons.is_empty() and not clock.SEASON_IDS[clock.season] in seasons):
		return false
	var bites: Array = spec.get("bites", [])
	return bites.is_empty() or clock.day_part() in bites


## The fish within `reach` of world point `at` that would bite, the nearest first.
func fish_around(at: Vector3, reach := LURE_REACH) -> Array:
	var out := []
	if wildlife == null:
		return out
	for a in wildlife.animals:
		if a.gone or a.bait.is_finite() or catch_of(a) == "":
			continue
		var d := Vector2(a.pos.x - at.x, a.pos.z - at.z).length()
		if d < reach:
			out.append([d, a])
	out.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	return out.map(func(p: Array): return p[1])


func _lure(line: Line) -> void:
	# The nearest that is in its hours of biting comes (one out of them only by its `off_hours`).
	var fish = null
	for a in fish_around(line.at):
		if rng.randf() < hours_chance(a, wildlife.clock):
			fish = a
			break
	if fish == null:
		return
	line.fish = fish
	line.coming = 0.0
	fish.bait = line.at
	# It turns to the float at once.
	fish.think = 0.0


func _let_go(line: Line) -> void:
	var fish = line.fish
	line.fish = null
	line.bite = 0.0
	if fish == null or fish.gone:
		return
	fish.bait = Vector3.INF
	fish.hurt = SCARED
	fish.hurt_from = line.at
	fish.think = 0.0


func _end(who, line: Line) -> void:
	lines.erase(who)
	var sk = who.get("skills")
	if sk != null:
		sk.gain("fish", minf(line.time, CAST_MOST) * CAST_POINTS)
	if line.fish != null and line.bite <= 0.0:
		_let_go(line)
	elif line.fish != null and not line.fish.gone:
		line.fish.bait = Vector3.INF
	who.line = Vector3.INF
	who.bite = false
