extends "res://src/shared/game/hands/actions_leister.gd"
## Fishing with a cast net (backlog 2ад line 8, decision 409; the user's picks 2026-12-29): the action button with one (a tool
## of class `cast_net`) in the hand, or a tap on the water with it, throws it onto the water within its `range`: where it was
## tapped, else over the shoal ahead that has the most fish under it (_shoal). It is a circle `net_wide` cells across. As it
## falls (NetCast.FALLS) each fish under it stays in it by net_chance, which the skill of Fishing raises, the rest and those
## round it take fright; those in it are drawn in with it and go into the bag as it is lifted out (NetCast.DRAWN), never as
## trophies (those are a rod's and a leister's). One who walks off, puts it away, sleeps or dies lets them go. While it is out `line`
## of the character says where it was thrown, as a rod's float does, so the others see it. It wears by one a throw.

const NetCast := preload("res://src/shared/game/hands/net_cast.gd")

## The chance a fish under a net stays in it, with no skill of Fishing and with all of it. (At its fifth level, where the first
## net opens, about six of ten.)
const NET_KEEPS := Vector2(0.3, 0.9)
## How far past its rim the fish take fright (world units), and for how many seconds.
const NET_SCARES := 1.2
const NET_FRIGHT := 2.5
## How far one may go from where they threw it (world units): a boat drifts a little.
const NET_WANDER := 1.5
## Seconds of the swing that throws it, and of the hands from the throw till the next.
const NET_SWING := 0.9
const NET_TAKES := NetCast.LIFTED + 0.3
## How far behind its middle the fish lie as it is drawn (world units), and how much nearer than its rim comes in they are pressed to it.
const NET_BEHIND := 0.45
const NET_PRESSES := 0.5


class Cast:
	var item := ""
	## Where it fell, and where the one who threw it stood.
	var at := Vector3.ZERO
	var from := Vector3.ZERO
	var time := 0.0
	var fell := false
	## The fish in it: [the animal, how far off its middle (x, z)].
	var fish := []


## The nets out, by who threw them.
var casts := {}


## Whether the hand in use of `who` holds a cast net.
static func casts_net(who) -> bool:
	return Tools.casts_net(Tools.of(who.held()))


## The radius of net `item`, in world units.
static func net_radius(item: String) -> float:
	return Items.get_item(item).get("net_wide", 3) * CELL * 0.5


## The chance a fish under a net of one with share `skill` (0..1) of Fishing stays in it.
static func net_chance(skill: float) -> float:
	return lerpf(NET_KEEPS.x, NET_KEEPS.y, clampf(skill, 0.0, 1.0))


## Throws the net of `who` onto the water at world point `aim` (INF: where the most fish ahead are): the swing done, its
## "line" where it falls. {"swing"} while one is out, with no water there and no strength left.
func throw_net(who, aim := Vector3.INF) -> Dictionary:
	if casts.has(who):
		return {"swing": IDLE_SWING}
	var item: String = who.held()
	var far: float = who.tool().get("range", 0)
	var way := Vector2(who.facing_step()).normalized()
	if not aim.is_finite():
		aim = _shoal(who, far, net_radius(item), way)
	var at := _net_water(who, far, way, aim)
	if not at.is_finite() or not who.act("swing", "fish"):
		return {"swing": IDLE_SWING}
	var c := Cast.new()
	c.item = item
	c.at = at
	c.from = who.position
	casts[who] = c
	who.line = at
	who.bite = false
	var done := _work(NET_SWING, "", at)
	done.swing = NET_TAKES
	done.line = at
	return done


## The middle of the best throw of `who` within `far` cells along `way`: over the fish with the most others within `radius`
## of it, the nearest of such; INF with none in sight.
func _shoal(who, far: float, radius: float, way: Vector2) -> Vector3:
	var best := Vector3.INF
	var best_n := 0.0
	var near := _net_fish(who.position, far * CELL + radius)
	for a in near:
		var off := Vector2(a.pos.x - who.position.x, a.pos.z - who.position.z)
		if off.length() > far * CELL or off.dot(way) < FishingScript.LEISTER_CONE * off.length():
			continue
		var n := 0
		var mid := Vector3.ZERO
		for b in near:
			if Vector2(a.pos.x - b.pos.x, a.pos.z - b.pos.z).length() <= radius:
				n += 1
				mid += b.pos
		var worth := n - off.length() / (far * CELL + 1.0)
		if worth > best_n:
			best_n = worth
			best = mid / n
	return best


## The fish a net may take within `reach` (world units, over the ground) of `at`.
func _net_fish(at: Vector3, reach: float) -> Array:
	if wildlife == null:
		return []
	return wildlife.animals.filter(func(a) -> bool: return not a.gone and Vector2(a.pos.x - at.x, a.pos.z - at.z).length() <= reach \
		and absf(a.pos.y - at.y) <= FishingScript.SAME_WATER and FishingScript.catch_of(a) != "")


## Where a net of `who` thrown at `aim` (INF: ahead along `way`) falls, on the water's surface no farther than `far` cells;
## INF for none, a word to them why.
func _net_water(who, far: float, way: Vector2, aim: Vector3) -> Vector3:
	var at := water_ahead(who.position, way, int(far)) if not aim.is_finite() else _drawn_in(who, aim, far)
	if not aim.is_finite() and at.is_finite():
		# Not at the very edge: as far out as the water goes.
		for i in range(int(far), 1, -1):
			var out: Vector3 = who.position + Vector3(way.x, 0.0, way.y) * i * CELL
			if _open_at(who, out):
				at = out
				break
	if not at.is_finite() or not _open_at(who, at):
		var col := Vector2i(floori(at.x / CELL), floori(at.z / CELL)) if at.is_finite() else Vector2i.ZERO
		var ice: bool = world.water_frozen or at.is_finite() and world.water_col(col.x, col.y) != 0 and world.frozen_at(col.x, col.y)
		who.nag("ice" if ice else "fish", "[the_water_is_frozen]" if ice else "[a_net_is_cast_onto]")
		return Vector3.INF
	return _surface(at)


## Whether the water over world point `at` lies open to a net of `who`.
func _open_at(who, at: Vector3) -> bool:
	var x := floori(at.x / CELL)
	var z := floori(at.z / CELL)
	return world.water_col(x, z) != 0 and world.water_open(x, z, who.feet().y) and not world.frozen_at(x, z)


## The nets that are out for `seconds` more.
func step_casts(seconds: float) -> void:
	for who in casts.keys():
		var c: Cast = casts[who]
		c.time += seconds
		if not _keeps_net(who, c):
			let_net_go(who)
			continue
		if c.time >= NetCast.FALLS and not c.fell:
			c.fell = true
			_net_falls(who, c)
		_draw_fish(who, c)
		if c.time >= NetCast.DRAWN and not c.fish.is_empty():
			_empty_net(who, c)
		if c.time >= NetCast.LIFTED:
			casts.erase(who)
			who.line = Vector3.INF
			var sk = who.get("skills")
			if sk != null:
				sk.gain("fish", c.time * FishingScript.CAST_POINTS)
			who.use_tool()


## Whether `who` still holds the rope of net `c`.
static func _keeps_net(who, c: Cast) -> bool:
	return not who.is_dead() and not who.vitals.asleep and who.held() == c.item \
		and Vector2(who.position.x - c.from.x, who.position.z - c.from.z).length() <= NET_WANDER


## The net of `who` is let go, or they leave the game: the fish in it swim off.
func let_net_go(who) -> void:
	var c: Cast = casts.get(who)
	if c == null:
		return
	casts.erase(who)
	who.line = Vector3.INF
	for f: Array in c.fish:
		_scare(f[0], c.at)


func _net_falls(who, c: Cast) -> void:
	var radius := net_radius(c.item)
	var sk = who.get("skills")
	var keeps := net_chance(0.0 if sk == null else sk.share_of("fish"))
	for a in _net_fish(c.at, radius + NET_SCARES):
		var off := Vector2(a.pos.x - c.at.x, a.pos.z - c.at.z)
		# (One on a hook, or in another's net, is theirs.)
		if a.bait.is_finite():
			continue
		if off.length() <= radius and Dice.unit() < keeps:
			c.fish.append([a, off])
			a.bait = a.pos
		else:
			_scare(a, c.at)


## The fish in net `c` go where it goes.
static func _draw_fish(who, c: Cast) -> void:
	var back := NetCast.drawn(c.time)
	var mid := NetCast.middle(minf(maxf(c.time, NetCast.FALLS), NetCast.DRAWN), c.at, c.at, who.position)
	var way := Vector2(c.at.x - who.position.x, c.at.z - who.position.z).normalized() * NET_BEHIND * back
	for f: Array in c.fish:
		var a = f[0]
		var to: Vector2 = Vector2(mid.x, mid.z) + (f[1] as Vector2) * NetCast.open(minf(c.time, NetCast.DRAWN)) * lerpf(1.0, NET_PRESSES, back) + way
		a.bait = Vector3(to.x, a.pos.y, to.y)
		if back > 0.0:
			a.pos.x = to.x
			a.pos.z = to.y


## The net of `who` is out of the water: its fish go into the bag, flying there; those there is no room for swim off.
func _empty_net(who, c: Cast) -> void:
	var got := 0
	for f: Array in c.fish:
		var a = f[0]
		if a.gone:
			continue
		var r := FishingScript.land(who, a, Dice.unit(), false)
		if r.caught == "":
			who.nag("full", "[the_bag_is_full_the]")
			_scare(a, c.at)
			continue
		got += 1
		var from: Vector3 = a.pos
		wildlife.take(a)
		taken.emit(r.caught, from, who)
		who.note("fished")
		_learn_each(who, "fish")
		if int(r.grams) > 0:
			met.emit(who, "records", r.caught, str(r.grams))
	c.fish.clear()
	if got > 0:
		who.say(Lang.line("[fish_in_the_net_n]", [got]))


## Fish `a` is frightened away from `at`.
static func _scare(a, at: Vector3) -> void:
	if a.gone:
		return
	a.bait = Vector3.INF
	a.hurt = maxf(a.hurt, NET_FRIGHT)
	a.hurt_from = at
	a.think = 0.0
