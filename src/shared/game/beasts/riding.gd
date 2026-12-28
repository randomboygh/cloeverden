extends RefCounted
## Riding one's own tame animal of a species that is ridden (`rides`, a horse; the user's pick 2026-12-26). Saddled (Tack) it
## carries its owner or one of their team, one at a time: at `ride_walk` of a walker's pace for as long as they like, and
## at `ride_run` while it has strength for it (`ride_wind` seconds of a gallop, back in REST of walking, twice as fast standing);
## the rider's own strength is not spent. What its saddlebags hold weighs on it alone and slows its gallop.
## The one who rides moves their own body as on foot, faster (Character.steed_pace), and the animal is where they are; from
## the saddle one eats, drinks and lights the way, and works or fights only on foot (Requests refuses PACED and HANDS).
## One gets off by the action button (RIDE_OFF); it ends by itself when the rider dies, leaves, falls asleep, climbs a ladder,
## boards a vessel, or is parted from the animal by a leap (a teleport), and when the animal dies. It then waits where it was
## left. Who rides is not kept in the save, what the animal wears is. A dead animal's saddle, its bags and all they held fall where it stood.
## One that `draws` is put to a cart instead (the user's pick 2026-12-28): the cart is its bags, and whoever sits on it drives by
## the same numbers; on wheels nobody jumps nor goes into water deeper than FORD. The cart itself is drawn behind the animal by the
## client alone (Carts): it stands in nobody's way.
## A rule of the server: it takes the one acting as `who` and tells what changed by signals.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const Carries := preload("res://src/shared/game/people/carries.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Tack := preload("res://src/shared/game/beasts/tack.gd")
const Bonds := preload("res://src/shared/game/beasts/bonds.gd")
const ActionsBase := preload("res://src/shared/game/hands/actions_base.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## How near its rider gets on (world units over the ground, past its body); how far the two may be apart before it ends.
const REACH := 2.0
const PARTED := 4.0
## How far past the animal's body its rider gets off, and the ways tried (world xz).
const BESIDE := 0.35
const ASIDE: Array[Vector2] = [Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)]
## Seconds of walking that give back all of its strength.
const REST := 60.0
## The pace is judged over this many seconds (what a client tells of its body comes in jerks).
const SPAN := 0.5
## How far below nothing its strength goes before the server holds it back: the player's game, a moment behind, stops first.
const GRACE := -0.08
## One that spent its strength gallops again with this share of it.
const FRESH := 0.3
## How far round a dead one its things fall (world units).
const SCATTER := 0.35
## Seconds between two looks for those that wear something.
const LOOK := 1.0

## Player `id` is told anew what they ride (view).
signal changed(id: int)
## What the bags of animal `a` hold changed, or whose they are.
signal packed(a)
## Something fell on the ground of the chunk `key`.
signal dropped(key: Vector2i)

var wildlife
var yard
var world
## Player id -> the animal they ride.
var pairs := {}
## The animals that wear something, by id.
var wearing := {}
## By player id: [the way since the pace was last judged, in units of what a walker covers in a second there; its seconds].
var _ran := {}
var _look := 0.0


## Whether animal `a` can be ridden or saddled by species.
static func rides(a) -> bool:
	return AiRules.SPECIES.has(a.kind) and AiRules.SPECIES[a.kind].get("rides", false) == true


## What thing `item` in the hand does to tame animal `a`, which wears `look` (Tack.look): "saddle", "bags", "cart", "" nothing.
static func fits(a, item: String, look: int) -> String:
	var kind := Tack.kind_of(item)
	if kind == "" or a.owner < 0 or not AiRules.SPECIES.has(a.kind):
		return ""
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	var fit := false
	match kind:
		"saddle":
			fit = spec.rides and look == Tack.BARE
		"bags":
			fit = look == Tack.SADDLED or spec.packs and look == Tack.BARE
		"cart":
			fit = float(spec.draws) > 0.0 and look <= Tack.SADDLED
	return kind if fit else ""


## `who` puts the saddle, the bags or the cart in their hand on animal `a`.
func put_on(who, a) -> bool:
	if fits(a, who.held(), Tack.look(a)) == "":
		return false
	var inv = who.inventory
	for i in range(inv.slots.size() - 1, -1, -1):
		var s = inv.slots[i]
		if s != null and s[0] == who.held():
			var one = inv.take_slot(i, 1)
			if one == null:
				continue
			Tack.put_on(a, one)
			_wears(a)
			if Tack.draws(a):
				# It waits in the shafts for a word.
				a.still = false
				a.stay = a.pos
				a.target = a.pos
			packed.emit(a)
			return true
	return false


## `who` takes the bags or the cart off animal `a` with all they hold, or the saddle of one without: into the bag, whole or not at all.
func take_off(who, a) -> bool:
	if a.rider != 0 or Tack.look(a) == Tack.BARE:
		return false
	var s: Array = Tack.bags_slot(a) if a.bags != null else a.saddle
	if who.inventory.add_stack(s) < 1:
		who.nag("full", "[the_bag_is_full]")
		return false
	Tack.take_off(a)
	packed.emit(a)
	return true


## `who` gets on animal `a`, theirs by now (ActionsTame.ask).
func mount(who, a) -> bool:
	if a.gone or not rides(a) and not Tack.draws(a):
		return false
	if not Tack.draws(a) and a.saddle.is_empty():
		who.nag("ride", "[put_a_saddle_on_it]")
		return false
	if a.rider != 0:
		who.nag("ride", "[somebody_rides_it]")
		return false
	if who.steed != 0 or Carries.busy(who) or not _able(who) or who.body != null and who.body.swimming:
		return false
	if yard != null:
		yard.get_up(a)
	pairs[who.id] = a
	_ran[who.id] = [0.0, 0.0]
	a.rider = who.id
	a.stay = Vector3.INF
	a.going = Vector3.INF
	a.bait = Vector3.INF
	a.idle = 0.0
	who.steed = a.id
	who.steed_kind = a.kind
	who.steed_cart = Tack.draws(a)
	who.steed_tired = a.breath < FRESH
	_told(who, a)
	who.carry_to(a.pos)
	who.let_down()
	changed.emit(who.id)
	return true


## `who` gets off. Whether they rode.
func dismount(who) -> bool:
	var a = pairs.get(who.get("id"))
	if a == null:
		return false
	pairs.erase(who.id)
	_ran.erase(who.id)
	who.steed = 0
	who.steed_kind = ""
	who.steed_cart = false
	a.rider = 0
	a.moving = false
	a.vel = Vector2.ZERO
	a.state = "wander"
	a.target = a.pos
	a.stay = a.pos
	a.idle = 1.5
	if yard != null and not a.gone:
		yard.tell(a)
	changed.emit(who.id)
	return true


## `who` gets off by their own word: beside the animal, where there is room to stand on a level with it, else where it is.
func get_off(who) -> bool:
	var a = pairs.get(who.get("id"))
	if not dismount(who):
		return false
	for way: Vector2 in ASIDE:
		var to: Vector3 = a.pos + Vector3(way.x, 0.0, way.y) * (a.radius + BESIDE)
		if _stands(to) and _stands(a.pos + (to - a.pos) * 0.5):
			who.carry_to(to)
			who.let_down()
			break
	return true


## Whether a body has room at world point `at`, on firm ground at its feet, a hand's breadth round it too.
func _stands(at: Vector3) -> bool:
	if world == null:
		return false
	var y := roundi(at.y / WorldData.CELL)
	if absf(at.y / WorldData.CELL - y) > 0.05:
		return false
	for dx: float in [-0.35, 0.35]:
		for dz: float in [-0.35, 0.35]:
			var x := floori(at.x / WorldData.CELL + dx)
			var z := floori(at.z / WorldData.CELL + dz)
			if not world.is_solid(x, y - 1, z):
				return false
			for up in ceili(Body.HEIGHT):
				if world.is_solid(x, y + up, z):
					return false
	return true


func forget(who) -> void:
	dismount(who)


## The bags (an Inventory) of animal `id` when `who` may reach into them: the rider, or its owner and their team by it.
func bags(who, id: int):
	var a = wildlife.by_id(id) if wildlife != null else null
	if a == null or a.gone or a.bags == null or who.is_dead() or yard == null or not yard.actions.keeps(who, a):
		return null
	if who.steed != id and (Vector2(a.pos.x - who.position.x, a.pos.z - who.position.z).length() - a.radius > ActionsBase.STORE_REACH + ActionsBase.REACH_SLACK \
			or absf(a.pos.y - who.position.y) > 2.0):
		return null
	return a.bags


## Every tick over `seconds`: each animal goes where its rider is and tires or rests by their pace; what the dead wore falls.
func step(players: Array, seconds: float) -> void:
	for who in players:
		var a = pairs.get(who.get("id"))
		if a == null:
			continue
		var by := Vector2(who.position.x - a.pos.x, who.position.z - a.pos.z)
		if a.gone or not _able(who) or Carries.busy(who) or who.position.distance_to(a.pos) > PARTED \
				or who.body != null and (who.body.climbing or who.steed_cart and who.body.swimming):
			dismount(who)
			continue
		_go(who, a, by, seconds)
	_look -= seconds
	if _look <= 0.0 and wildlife != null:
		_look = LOOK
		for a in wildlife.animals:
			if not a.saddle.is_empty() or a.bags != null:
				_wears(a)
	for id: int in wearing.keys():
		var a = wearing[id]
		if a.gone and a.coop == null:
			wearing.erase(id)
			_fall(a)
		elif a.saddle.is_empty() and a.bags == null:
			wearing.erase(id)
		elif a.rider == 0 and a.breath < 1.0:
			a.breath = minf(1.0, a.breath + 2.0 * seconds / REST)


## What the player numbered `id` is told (Protocol.RIDE): [the animal they ride (0 none), its kind, its strength in
## twentieths, whether it is spent, the share of its gallop it keeps with its load, whether they drive it from its cart].
func view(id: int) -> Array:
	var a = pairs.get(id)
	return [0, "", 0, false, 1.0, false] if a == null else [a.id, a.kind, twentieths(a.breath), a.breath < FRESH and _spent.has(id), snappedf(Tack.slow(a), 0.01), Tack.draws(a)]


static func twentieths(breath: float) -> int:
	return ceili(clampf(breath, 0.0, 1.0) * 20.0)


## What the bags hold spoils over `days` in the open air, faster than in winter.
func spoil(days: float, winter: bool) -> void:
	for a in wearing.values():
		if a.bags != null and not a.bags.is_empty():
			a.bags.spoil(days, Inventory.spoil_rate(winter, false))


## The players whose animal ran out of strength and has not got FRESH of it back.
var _spent := {}


func _go(who, a, by: Vector2, seconds: float) -> void:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	a.pos = who.position
	var way := by.length() / WorldData.CELL
	var foot: float = who.body.speed_at(a.pos) / maxf(who.body.load_scale, 0.01) if who.body != null else 1.0
	var ran: Array = _ran[who.id]
	ran[0] += way / maxf(foot, 0.01)
	ran[1] += seconds
	if absf(by.x) > 0.001:
		a.facing = signf(by.x)
	if ran[1] < SPAN:
		return
	var pace: float = ran[0] / ran[1]
	var runs: bool = pace > (float(spec.ride_walk) + float(spec.ride_run) * Tack.slow(a)) * 0.5
	a.moving = pace > 0.05
	a.state = "gallop" if runs else "wander"
	a.vel = Vector2.ZERO
	var was := twentieths(a.breath)
	if runs:
		a.breath = maxf(GRACE - 0.01, a.breath - ran[1] / (float(spec.ride_wind) * Bonds.wind(a)))
	else:
		a.breath = minf(1.0, a.breath + (1.0 if a.moving else 2.0) * ran[1] / REST)
	_ran[who.id] = [0.0, 0.0]
	if a.breath <= GRACE:
		_spent[who.id] = true
	elif a.breath >= FRESH:
		_spent.erase(who.id)
	_told(who, a)
	if twentieths(a.breath) != was:
		changed.emit(who.id)


## The numbers `who` rides by (Character.steed_pace), on the server: it lets one gallop until the strength is well spent.
func _told(who, a) -> void:
	who.steed_tired = _spent.has(who.id)
	who.steed_slow = Tack.slow(a)
	who.gallop = not who.steed_tired


static func _able(who) -> bool:
	return not who.is_dead() and not who.asleep() and who.vessel == 0 and who.riding == ""


func _wears(a) -> void:
	if not wearing.has(a.id):
		wearing[a.id] = a
		if a.bags != null:
			packed.emit(a)
	if a.bags != null and not a.bags.changed.is_connected(_on_packed):
		a.bags.changed.connect(_on_packed.bind(a.id), CONNECT_REFERENCE_COUNTED)


func _on_packed(id: int) -> void:
	if wearing.has(id):
		packed.emit(wearing[id])
		if yard != null and Tack.draws(wearing[id]):
			# How full the cart looks is seen by everybody.
			yard.tell(wearing[id])
		if pairs.values().has(wearing[id]):
			changed.emit(wearing[id].rider)


## The saddle and the bags or the cart of dead animal `a` fall where it stood, and what the bags held.
func _fall(a) -> void:
	var all: Array = [] if a.saddle.is_empty() else [a.saddle]
	if a.bags != null:
		all.append(a.bag_slot)
		all.append_array(a.bags.take_all())
	for s: Array in all:
		if world != null:
			var off := Vector2.from_angle(Dice.angle()) * SCATTER
			world.add_drop(s[0], a.pos + Vector3(off.x, 0.0, off.y), Dice.angle(), Inventory.drop_data(s))
	a.saddle = []
	a.bags = null
	dropped.emit(WorldData.chunk_key(floori(a.pos.x / WorldData.CELL), floori(a.pos.z / WorldData.CELL)))
