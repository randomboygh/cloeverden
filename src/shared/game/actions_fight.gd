extends "res://src/shared/game/actions_gather.gd"
## The rules of the hands, part three (world_actions.gd): a swing at the air, a blow at
## a player or an animal in front, and a shot of the weapon in hand.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Placed := preload("res://src/shared/game/placed_kinds.gd")
## The wait after the action button found nothing to do, in seconds.
const IDLE_SWING := 0.3
## The animals (Wildlife) blows land on; null where there are none (a client's copy of
## the rules), and then no blow lands.
var wildlife
## Players fighting players (Fights) and the players in the world (Session.players), for
## blows and shots at them; none in a copy.
var fights
var people: Array = []
## The things placed (Placed), for the training things a blow or a shot meets; null in a copy.
var placed


## Nothing to work: the hand in use swings at the air (toward `at`, if finite), without
## a word and for less stamina.
func swing_air(who, at: Vector3) -> Dictionary:
	var blow := strike(who)
	if not blow.is_empty():
		return blow
	if who.act("swing"):
		return _work(who.tool().swing, "", at)
	return {"swing": IDLE_SWING}


## A blow of the hand in use, a weapon or the bare hand, at another player in front of
## `who` whom they may hit (Fights), else at the animal in front (Wildlife.in_front; only one right by the body
## unless `far`), with the hand's power: the player is wounded (Fights.strike); the animal
## flees, or dies and leaves its carcass (its species' `carcass`) on the ground where it
## fell. {} with no one there; a blow at an animal names it (`animal`, its id). `dir`
## turns the blow another way than the body faces (a tap on an animal, see
## WorldActions.dig_at).
func strike(who, far := true, dir := Vector2.ZERO) -> Dictionary:
	var way: Vector2 = Vector2(who.facing_step()) if dir == Vector2.ZERO else dir
	var at: Vector3 = who.position
	# Only a weapon or a fist hits a player: one working with a tool beside another does not.
	var weapon := Tools.weapon(who.held())
	var fist: bool = weapon.is_empty() and who.tool().tool == "hand"
	var other = _foe(who, way, fights.STRIKE_REACH if far else STRIKE_CLOSE, fights.STRIKE_CONE) \
		if fights != null and (fist or not weapon.is_empty()) else null
	if other != null:
		if not who.act("swing"):
			return {}
		var tool: Dictionary = weapon if not weapon.is_empty() else who.tool()
		var landed: bool = fights.strike(who, other, tool.power, at)
		if tool.tool != "hand":
			who.use_tool()
		var blow := _work(tool.swing, "", other.position + Vector3(0.0, 0.6, 0.0))
		blow.hit = landed
		return blow
	if wildlife == null:
		return {}
	var a = wildlife.in_front(at, way, wildlife.STRIKE_REACH if far else wildlife.STRIKE_CLOSE)
	if a == null:
		return _strike_dummy(who, way, wildlife.STRIKE_REACH if far else wildlife.STRIKE_CLOSE)
	if not who.act("swing", "hunt"):
		return {}
	var arm := Tools.weapon(who.held())
	var t: Dictionary = arm if not arm.is_empty() else who.tool()
	var where: Vector3 = a.pos
	# The weapon decides the blow; the skill of hunting adds its `might` to it (SkillSet.blow),
	# paces the swing and spares the stamina. A blow at a player (strike above) is the
	# weapon's alone: Fights.strike.
	var sk = who.get("skills")
	var lands: float = t.swing * (sk.pace("hunt") if sk != null else 1.0) * BLOW_AT
	_wound(who, a, _blow(who, "hunt", t.power), lands)
	if t.tool != "hand":
		who.use_tool()
	var done := _work(skilled(who, "hunt", t.swing), "", where + Vector3(0.0, 0.3, 0.0))
	done.hit = true
	# The animal struck, so the client draws it flinching (Creatures.flinch).
	done.animal = a.id
	return done


## A blow of the hand in use of `who` (a weapon or the bare hand) at a straw dummy (Placed.trains, not a target) along
## `way` within `reach` world units past the body: it teaches the dummy's skill (train). {} with none there or another
## tool in the hand.
func _strike_dummy(who, way: Vector2, reach: float) -> Dictionary:
	var e := _dummy_ahead(who.position, way, reach)
	var arm := Tools.weapon(who.held())
	if e.is_empty() or arm.is_empty() and who.tool().tool != "hand":
		return {}
	var role: String = Items.get_item(e.item).trains
	if not who.act("swing", role):
		return {}
	var t: Dictionary = arm if not arm.is_empty() else who.tool()
	if t.tool != "hand":
		who.use_tool()
	var sk = who.get("skills")
	train(who, e, t.swing)
	var done := _work(t.swing * (sk.pace(role) if sk != null else 1.0), "", Placed.center(e))
	done.hit = true
	return done


## The training thing that is no target (a dummy) along `way` from `at` within `reach` world units, {} for none.
func _dummy_ahead(at: Vector3, way: Vector2, reach: float) -> Dictionary:
	if placed == null or way == Vector2.ZERO:
		return {}
	var dir := way.normalized()
	var steps := maxi(1, ceili((reach + CELL) / (CELL * 0.5)))
	for i in range(1, steps + 1):
		var p := at + Vector3(dir.x, 0.0, dir.y) * (CELL * 0.5 * i)
		var e: Dictionary = placed.training_at(_cell_at(p + Vector3(0.0, CELL * 0.5, 0.0)))
		if not e.is_empty() and not Placed.is_target(e):
			return e
	return {}


## `who` trains at thing `e` (Placed.trains) for `seconds` of the same work at a beast: its skill gets its item's
## `train_share` of them, only while below level `train_until`. False when it teaches nothing now.
static func train(who, e: Dictionary, seconds: float) -> bool:
	var rec := Items.get_item(e.item)
	var sk = who.get("skills")
	if sk == null or rec.get("trains", "") == "" or sk.level_of(rec.trains) >= int(rec.get("train_until", 0)):
		return false
	sk.gain(rec.trains, seconds * float(rec.get("train_share", 0.0)))
	return true


## Animal `a` takes a blow of `power` from `who`, meeting it in `lands` seconds (see
## Wildlife.hurt); if it dies, its carcass (its species' `carcass`) is left on the ground
## where it fell. One with frames of death (its species' `death`) lies there itself till
## the carcass is taken: the carcass names its species and tint (`body`, `tint`) and lies
## where it stood, turned the way it went, apart from any heap (Creatures.show_bodies).
func _wound(who, a, power: int, lands := 0.0) -> void:
	var where: Vector3 = a.pos
	if not _may(who, _cell_at(where), "hit_animals"):
		return
	if a.owner >= 0 and a.owner != (int(who.get("id")) if "id" in who else 0):
		# Another's tame animal (ActionsTame).
		return
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	var way: Vector2 = a.vel if a.vel.length() > 0.1 else Vector2(a.facing, 0.0)
	var aloft: bool = a.aloft()
	var down := fall_spot(a, who.position) if aloft else floor_under(_cell_at(where))
	var killed: bool = wildlife.hurt(a, power, who.position, who, lands)
	if killed:
		met.emit(who, "creatures", a.kind, "killed")
	if killed and spec.carcass != "" and Items.has(spec.carcass):
		var cell := _cell_at(down if aloft else where)
		var q := _got(who, "hunt")
		if int(spec.get("death", 0)) > 0:
			var body := {"n": 1, "q": q, "body": a.kind}
			if a.tint != 0:
				body.tint = a.tint
			# The eaters find it there (Wildlife.bodies).
			wildlife.note_body(WorldData.chunk_key(cell.x, cell.z),
					world.add_drop(spec.carcass, down if aloft else where, way.angle(), body))
		else:
			world.heap_drop(spec.carcass, down, 1, Dice.angle(), q)
		drops_changed.emit(WorldData.chunk_key(cell.x, cell.z))
		who.note("hunted")
		_learn_each(who, "hunt")


## How near another player counts as right by the body for a blow of a hand that does not
## hunt (world units past their body).
const STRIKE_CLOSE := 0.5
## The share of a swing at which the blow meets the animal (frame 3 of the slash, as the
## client's Controls.STRIKE): it takes fright then (Wildlife.hurt).
const BLOW_AT := 0.5


## The other player in front of `who` (Fights.in_front along `dir`) whom `who` may hit; a
## word to `who` (Fights.why_not) when the one there may not be hit; null for none.
func _foe(who, dir: Vector2, reach: float, cone: float):
	if fights == null or people.size() < 2:
		return null
	var other = fights.in_front(who, people, dir, reach, cone)
	if other == null:
		return null
	var no: Dictionary = fights.why_not(who, other)
	if no.is_empty():
		return other
	if not no.get("quiet", false):
		who.nag("pvp", no.why)
	return null


static func _cell_at(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / CELL), floori(p.y / CELL + 0.01), floori(p.z / CELL))


## Where what falls from animal `a` up in a tree comes to rest (its body, the arrow that
## hit it), struck from `by` (world units): down the trunk's side toward `by`, through the
## crown's leaves to the floor (a climber sits in the trunk's own column, a flyer on the
## leaves).
func fall_spot(a, by: Vector3) -> Vector3:
	var at: Vector3 = a.pos
	if a.foot.is_finite():
		var side := Vector2(by.x - a.foot.x, by.z - a.foot.z)
		side = side.normalized() if side.length() > 0.01 else Vector2(a.facing, 0.0)
		at = Vector3(a.foot.x + side.x * CELL, a.pos.y, a.foot.z + side.y * CELL)
	return fall_through(_cell_at(at))


## The floor under `cell` (floor_under) through a crown's leaves: what falls out of a tree
## does not stay lying on top of its crown.
func fall_through(cell: Vector3i) -> Vector3:
	var y := cell.y
	while y > 1 and y > cell.y - 64:
		var m: int = world.get_cell(cell.x, y - 1, cell.z)
		if Mat.is_solid(m) and m != Mat.LEAVES:
			break
		y -= 1
	return floor_under(Vector3i(cell.x, y, cell.z))


## How fast a shot flies, in world units a second (for the flight drawn: the shot itself
## lands at once), and how wide the way it is aimed counts, as the cosine of the half angle.
const SHOT_SPEED := 14.0
const AIM_CONE := 0.9
## The scatter of a shot (decision 32, 202): the chance it misses what it is aimed at, at the
## weapon's whole range with no hunting skill (nearer, less: by the share of the range), and
## what tiredness adds to it with no stamina left (less tired, a share of it). The hunting
## skill's `aim` takes its share of the miss off at the last level (SkillSet.aim).
const MISS_FAR := 0.5
const MISS_TIRED := 0.25
## How far to the side a missed shot lands, in cells, at most.
const MISS_ASIDE := 2.0


## A shot of the weapon in hand (a spear thrown, a stone from a sling, an arrow from a
## bow) toward `aim` (world units; the way `who` faces when not finite), as far as the
## weapon's `range`: it hits the first animal along that way (Wildlife.in_front within
## AIM_CONE, up a tree too) unless a solid cell stops it first (a crown's leaves do not,
## nor the trunk the animal sits on), and what was shot lies where it ended up,
## to be picked up again. Nothing to shoot (no `ammo` in the bag): a word and an idle swing.
func shoot(who, aim := Vector3.INF) -> Dictionary:
	var item := Tools.weapon(who.held())
	if not Tools.shoots(item):
		return {}
	var ammo: String = item.ammo if item.ammo != "" else item.id
	if who.inventory.count(ammo) == 0:
		who.nag("ammo", Lang.line("[nothing_to_shoot_needs]", [Items.title(ammo)]))
		return {"swing": IDLE_SWING}
	if not who.act("swing", "hunt"):
		return {}
	var at: Vector3 = who.position
	var from := at + Vector3(0.0, 0.6, 0.0)
	var s: Vector2i = who.facing_step()
	var dir := Vector2(s).normalized()
	if aim.is_finite() and Vector2(aim.x - at.x, aim.z - at.z).length() > 0.05:
		dir = Vector2(aim.x - at.x, aim.z - at.z).normalized()
	var reach: float = item.range * CELL
	var a = wildlife.in_front(at, dir, reach, AIM_CONE, true) if wildlife != null else null
	# Another player whom one may hit, nearer than the animal, takes the shot.
	var foe = _foe(who, dir, reach, AIM_CONE)
	if foe != null and a != null and Vector2(a.pos.x - at.x, a.pos.z - at.z).length() < Vector2(foe.position.x - at.x, foe.position.z - at.z).length():
		foe = null
	if foe != null:
		a = null
	var to: Vector3 = a.pos + Vector3(0.0, 0.3, 0.0) if a != null else from + Vector3(dir.x, 0.0, dir.y) * reach
	if foe != null:
		to = foe.position + Vector3(0.0, 0.6, 0.0)
	if (a != null or foe != null) and Dice.unit() < miss_chance(who, from.distance_to(to) / maxf(reach, 0.01)):
		# Missed: it flies past, a little to the side, and lands beyond.
		var side := Vector3(-dir.y, 0.0, dir.x) * (1.0 if Dice.unit() < 0.5 else -1.0) * (0.35 + 0.65 * Dice.unit()) * MISS_ASIDE * CELL
		to = to + side + Vector3(dir.x, 0.0, dir.y) * CELL
		a = null
		foe = null
	# Along the way, the first solid cell stops it: not a crown's leaves (it flies through
	# them at one up a tree), nor the column of the animal it hits (one up a trunk sits in it).
	var steps := maxi(1, ceili(from.distance_to(to) / (CELL * 0.5)))
	var end := to
	var column := Vector2i(_cell_at(a.pos).x, _cell_at(a.pos).z) if a != null else Vector2i(1 << 30, 0)
	# A straw target on the way takes the shot (Placed.is_target), as a beast does: it may miss it too.
	var target := {}
	for i in range(1, steps + 1):
		var c := _cell_at(from.lerp(to, float(i) / steps))
		if Vector2i(c.x, c.z) == column:
			continue
		var m: int = world.get_cell(c.x, c.y, c.z)
		if Mat.is_solid(m) and m != Mat.LEAVES:
			end = from.lerp(to, float(i - 1) / steps)
			a = null
			foe = null
			break
		var e: Dictionary = placed.training_at(c) if placed != null else {}
		if not e.is_empty() and Placed.is_target(e) and Dice.unit() >= miss_chance(who, from.distance_to(Placed.center(e)) / maxf(reach, 0.01)):
			end = from.lerp(to, float(i - 1) / steps)
			target = e
			a = null
			foe = null
			break
	# One out of the bag: a thrown weapon keeps its wear.
	var data: Variant = 1
	if ammo == item.id:
		for i in who.inventory.slots.size():
			var slot = who.inventory.slots[i]
			if slot != null and slot[0] == ammo:
				var taken = who.inventory.take_slot(i, 1)
				data = Inventory.drop_data(taken)
				break
	else:
		who.inventory.remove(ammo, 1)
		who.use_tool()
	# One shot up a tree is drawn flying to it; the arrow falls to the foot of the trunk.
	var up: bool = a != null and a.aloft()
	var land := fall_spot(a, at) if up else fall_through(_cell_at(end))
	if a != null:
		_wound(who, a, _blow(who, "hunt", item.power), from.distance_to(end) / SHOT_SPEED)
	var struck: bool = foe != null and fights.strike(who, foe, item.power, at)
	if not target.is_empty():
		train(who, target, item.swing)
		# An arrow or a stone sticks in it (a thrown spear keeps its wear: it falls at its foot, as when it is full).
		land = fall_through(_cell_at(end))
	if target.is_empty() or ammo == item.id or not placed.stick(target, ammo):
		world.add_drop(ammo, land, Dice.angle(), data)
		drops_changed.emit(WorldData.chunk_key(floori(land.x / CELL), floori(land.z / CELL)))
	var done := _work(item.swing, "", end)
	done.hit = a != null or struck or not target.is_empty()
	var flies_to := end if up or not target.is_empty() else land
	done.shot = [ammo, from, flies_to, from.distance_to(flies_to) / SHOT_SPEED]
	if a != null:
		done.animal = a.id
	return done


## The chance a shot of `who` misses what it is aimed at `share` of the weapon's range
## away (0..1): MISS_FAR of the share, more when tired (MISS_TIRED with no stamina), less
## with the hunting skill (SkillSet.aim).
static func miss_chance(who, share: float) -> float:
	var miss := MISS_FAR * clampf(share, 0.0, 1.0)
	var v = who.get("vitals")
	if v != null:
		miss += MISS_TIRED * (1.0 - clampf(v.stamina / v.MAX, 0.0, 1.0))
	var sk = who.get("skills")
	if sk != null:
		miss *= sk.aim("hunt")
	return clampf(miss, 0.0, 1.0)


# --- Drinking --------------------------------------------------------------------------
