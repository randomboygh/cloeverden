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
## (hours_chance; a fifth by default). By the rainbow of a waterfall it comes a little oftener (SprayBow.lure), and while heat lightning plays before a thunderstorm (HeatLightning.lure). The time a line was in the water teaches fishing
## too, CAST_POINTS a second up to CAST_MOST seconds a cast, paid when it comes out (a catch
## gives the skill's `each` besides). A fish pulled out weighs what roll_weight gives (its item's
## `catch_weight`); one of its `trophy` weight or more comes out apart as a trophy, its weight and its
## angler's name its text (trophy_text, backlog 2г item 16). Every rod has a float of its own, one of FLOATS by
## chance, from its first cast on (float_of; the user's ask of 2026-12-26). A step of the session (Session.step_things).
## A leister takes a fish out of shallow water with no line at all (WorldActions.thrust): leister_fish says which one,
## leister_chance how surely.

const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const SprayBow := preload("res://src/shared/game/nature/spray_bow.gd")
const HeatLightning := preload("res://src/shared/game/nature/heat_lightning.gd")

const CELL := WorldData.CELL
## How long a caught fish stays alive in the bag, in game days of its spoiling (Inventory.spoil: slower in the cold
## and under a roof): a quarter of a day (a minute of play) to carry it to a pond or an aquarium (the user's pick 2Б).
const ALIVE_DAYS := 0.25
## Seconds between the rolls for a fish to come to the float, and the chance of one with
## bait on the hook and without.
const LURE_EVERY := 1.0
const LURE_BAIT := 0.3
const LURE_BARE := 0.04
## How far from the float a fish sees it, in world units.
const LURE_REACH := 5.0
## A fish farther under or over the float than this (world units) is in another water: a cave's under a lake.
const SAME_WATER := 5.0
## How many floats there are (their looks: FishingFloat): a rod has one of 1..FLOATS.
const FLOATS := 4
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
## A leister takes a fish in water no deeper than this, in cells: past it only one up in a leap.
const LEISTER_DEEP := 3
## How far over or under the feet of the one thrusting a fish may be, how far from the spot tapped it is still the one
## meant (world units), and how wide ahead the others are looked at (the cosine of half the angle).
const LEISTER_HIGH := 2.0
const LEISTER_NEAR := 1.0
const LEISTER_CONE := 0.5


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
	## Whether the float lies by a waterfall, for the fish its rainbow draws (SprayBow.lure): 1, 0, -1 not looked at yet.
	var by_fall := -1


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
	who.line_float = _float_for(who)
	who.bite = false


## The float of rod stack `s` (a slot's array, or null): 1..FLOATS, 0 for a rod never cast yet and for anything else. It
## is the rod's own text (Marks.own), so it goes with the rod into a chest, a trade and a save.
static func float_of(s) -> int:
	if s == null or not Tools.can_fish(Items.get_item(s[0])):
		return 0
	var own := Marks.own(Inventory.text_of(s))
	var look := own.to_int() if own.is_valid_int() else 0
	return look if look >= 1 and look <= FLOATS else 0


## The float of the rod `who` casts, the one in use of those in the bag (Inventory.next_of): one that has none yet gets one
## by chance, for good.
static func _float_for(who) -> int:
	var id: String = who.held()
	var at: int = who.inventory.next_of(id) if id != "" else -1
	var look := float_of(who.inventory.slots[at]) if at >= 0 else 0
	if look > 0:
		return look
	look = 1 + Dice.below(FLOATS)
	if at >= 0:
		who.inventory.set_own(at, str(look))
	return look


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
		out.merge(land(who, fish, rng.randf()), true)
		if out.caught != "":
			wildlife.take(fish)
			return out
	if line.bait != "" and line.bite <= 0.0:
		Inventory.give_or_lay(who, line.bait, 1)
	return out


## Puts fish `a` into the bag of `who` as its catch (catch_of): {"caught": the item ("" for none and with no room for it,
## "full"), "grams": its weight by roll `u` (roll_weight), "trophy": whether it is one, kept apart with its weight and
## angler}. Not `trophies` (a net's): it weighs under one. The fish itself is left to the caller (Wildlife.take).
static func land(who, a, u: float, trophies := true) -> Dictionary:
	var out := {"caught": "", "full": false, "grams": 0, "trophy": false}
	var catch := catch_of(a)
	if catch == "":
		return out
	var sk = who.get("skills")
	var grams := roll_weight(catch, 0.0 if sk == null else sk.share_of("fish"), u)
	if not trophies and is_trophy(catch, grams):
		grams = maxi(1, ceili(Items.get_item(catch).trophy * 1000.0) - 1)
	var text := trophy_text(grams, str(who.get("player_name")) if who.get("player_name") != null else "") \
			if is_trophy(catch, grams) else ""
	if who.give(catch, 1, 0, Quality.by_hand_of(who, "fish"), text) <= 0:
		out.full = true
		return out
	out.caught = catch
	out.grams = grams
	out.trophy = text != ""
	return out


## The fish of `animals` a leister thrust from the feet at `from` goes for, `reach` world units far over the ground: with
## `aim` (a world point) the one nearest it, else the nearest ahead along `way` (x, z); null for none. The client asks it
## of its own copy, to show which one.
static func leister_fish(animals: Array, world, from: Vector3, reach: float, way: Vector2, aim := Vector3.INF):
	var best = null
	var best_d := LEISTER_NEAR if aim.is_finite() else INF
	for a in animals:
		var off := Vector2(a.pos.x - from.x, a.pos.z - from.z)
		var d := off.length()
		if a.gone or d > reach:
			continue
		if aim.is_finite():
			d = Vector2(a.pos.x - aim.x, a.pos.z - aim.z).length()
		elif off.dot(way) < LEISTER_CONE * d:
			continue
		if d < best_d and leister_takes(a, world, from.y):
			best = a
			best_d = d
	return best


## A leister thrust from this far under the surface (cells) is a diver's (a body on a bank or afloat stands higher).
const DIVED := 2.05


## Whether a leister thrust by one whose feet are at height `feet` can take animal `a` in `world`: a fish no more than
## LEISTER_HIGH over or under them, up in a leap or in open water no deeper than LEISTER_DEEP cells.
static func leister_takes(a, world, feet: float) -> bool:
	if absf(a.pos.y + a.lift - feet) > LEISTER_HIGH or catch_of(a) == "":
		return false
	if a.lift > 0.0:
		return true
	var x := floori(a.pos.x / CELL)
	var z := floori(a.pos.z / CELL)
	var deep := cells_deep(world, x, z)
	# One who dived is beside the fish, however deep the water.
	var top: int = world.open_water(x, z, floori(feet / CELL))
	var dived: bool = top >= 0 and (top + 1) * CELL - feet > DIVED * CELL
	return deep > 0 and (deep <= LEISTER_DEEP or dived) and not world.frozen_at(x, z) and world.water_open(x, z, floori(feet / CELL))


## The chance a thrust of a leister takes fish `a`: its kind's `speared`, `misses` of the misses left by the skill of Fishing
## (SkillSet.aim).
static func leister_chance(a, misses := 1.0) -> float:
	var own: float = AiRules.SPECIES.get(a.kind, {}).get("speared", 0.0)
	return 1.0 - (1.0 - own) * misses


## How many cells of water column x, z of `world` has under its surface (0 on dry land).
static func cells_deep(world, x: int, z: int) -> int:
	var bits: int = world.water_col(x, z)
	var level := WorldData.top_level(bits) if bits != 0 else -1
	var n := 0
	while level >= 0 and bits & (1 << level) != 0:
		n += 1
		level -= 1
	return n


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
				if rng.randf() < (LURE_BAIT if line.bait != "" else LURE_BARE) * line.lure * eagerness(fish_around(line.at)) \
						* SprayBow.lure(line, world, wildlife.clock if wildlife != null else null) \
						* HeatLightning.lure(wildlife.clock if wildlife != null else null, line.at):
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
		if a.gone or a.bait.is_finite() or catch_of(a) == "" or absf(a.pos.y - at.y) > SAME_WATER:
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


## The kind of fish item `id` is caught off (a swimming creature's `catch`), "" for none.
static func fish_kind(id: String) -> String:
	if id == "":
		return ""
	for kind: String in AiRules.SPECIES:
		var spec: Dictionary = AiRules.SPECIES[kind]
		if spec.get("swims", false) and spec.get("catch", "") == id:
			return kind
	return ""


## The slot of a live fish `id` in bag `inv` (see ALIVE_DAYS), not a trophy, the last first; -1 for none.
static func live_slot(inv, id: String) -> int:
	var lasts := Items.spoils(id)
	for i in range(inv.slots.size() - 1, -1, -1):
		var s = inv.slots[i]
		if s == null or s[0] != id or Inventory.held(s) != null or Inventory.is_trophy(s):
			continue
		var age: int = s[2] if s.size() > 2 else 0
		if lasts <= 0.0 or age < Inventory.ROTTEN * ALIVE_DAYS / lasts:
			return i
	return -1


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


## How many times oftener than others the most eager of `fish` comes to a float or a fish trap (its kind's `eager`; the
## salmon of the run snaps at everything), 1 with none.
static func eagerness(fish: Array) -> float:
	var out := 1.0
	for a in fish:
		out = maxf(out, float(AiRules.SPECIES.get(a.kind, {}).get("eager", 1.0)))
	return out


## Whether fish species `spec` is about and in its hours of biting at the time of `clock`
## (the book's «bites now»).
static func bites_now(spec: Dictionary, clock) -> bool:
	var seasons: Array = spec.get("seasons", [])
	if clock == null or (not seasons.is_empty() and not clock.SEASON_IDS[clock.season] in seasons):
		return false
	# One that is about only on a run (Phenomena): while it runs.
	if int(spec.get("count", 1)) <= 0 and not Phenomena.on_run(str(spec.get("id", "")), clock):
		return false
	var bites: Array = spec.get("bites", [])
	return bites.is_empty() or clock.day_part() in bites


## The fish within `reach` of world point `at` that would bite, the nearest first.
func fish_around(at: Vector3, reach := LURE_REACH) -> Array:
	var out := []
	if wildlife == null:
		return out
	for a in wildlife.animals:
		if a.gone or a.bait.is_finite() or catch_of(a) == "" or absf(a.pos.y - at.y) > SAME_WATER:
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
