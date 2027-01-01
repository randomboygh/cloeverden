extends "res://src/shared/game/hands/actions_gather.gd"
## The rules of the hands, part three (world_actions.gd): a swing at the air, a blow at
## a player or an animal in front, and a shot of the weapon in hand.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Placed := preload("res://src/shared/game/placed/placed_kinds.gd")
## `who` struck another player or an animal, or shot (Sight.reveal: seen in the dark by all those near a while).
signal attacked(who)
## The wait after the action button found nothing to do, in seconds.
const IDLE_SWING := 0.3
## The least seconds a blow of a working tool at a player takes (Tools.fights): a shovel digs eight times a second, and an
## axe is as strong as the sword of its metal, so a tool does about half of what that sword does.
const TOOL_BLOW := 0.5
## The animals (Wildlife) blows land on; null where there are none (a client's copy of
## the rules), and then no blow lands.
var wildlife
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
## unless `far`; any tool reaches as far as a sword at one that attacks, AiRules.attacks), with the hand's power: the player is wounded (Fights.strike); the animal
## flees, or dies and leaves its carcass (its species' `carcass`) on the ground where it
## fell. {} with no one there; a blow at an animal names it (`animal`, its id). `dir`
## turns the blow another way than the body faces (a tap on an animal, see
## WorldActions.dig_at).
func strike(who, far := true, dir := Vector2.ZERO) -> Dictionary:
	var way: Vector2 = Vector2(who.facing_step()) if dir == Vector2.ZERO else dir
	var at: Vector3 = who.position
	# A weapon or a fist hits a player any time; a working tool only one in the same fight (Fights.in_fight), so that
	# work beside another wounds nobody.
	var weapon := Tools.weapon(who.held())
	var with_tool: bool = weapon.is_empty() and Tools.fights(who.tool())
	var other = null
	if with_tool:
		other = _fought(who, way)
	elif fights != null and (not weapon.is_empty() or who.tool().tool == "hand"):
		other = _foe(who, way, Tools.blow_reach(who.held()) if far else STRIKE_CLOSE, fights.STRIKE_CONE)
	if other != null:
		if not who.act("swing"):
			return {}
		attacked.emit(who)
		var tool: Dictionary = weapon if not weapon.is_empty() else who.tool()
		var landed: bool = fights.strike(who, other, drawn_blow(who, tool, tool.power), at,
				who.held() if with_tool or not weapon.is_empty() else "")
		if tool.tool != "hand":
			who.use_tool()
		var blow := _work(maxf(tool.swing, TOOL_BLOW) if with_tool else float(tool.swing), "", other.position + Vector3(0.0, 0.6, 0.0))
		blow.hit = landed
		return blow
	if wildlife == null:
		return {}
	var a = _beast(who, way, far)
	if a == null:
		return _strike_dummy(who, way, Tools.blow_reach(who.held()) if far else wildlife.STRIKE_CLOSE)
	if not who.act("swing", "hunt"):
		return {}
	attacked.emit(who)
	var arm := Tools.weapon(who.held())
	var t: Dictionary = arm if not arm.is_empty() else who.tool()
	var where: Vector3 = a.pos
	# The weapon decides the blow; the skill of hunting adds its `might` to it (SkillSet.blow),
	# paces the swing and spares the stamina. A blow at a player (strike above) is the
	# weapon's alone: Fights.strike.
	var sk = who.get("skills")
	var lands: float = t.swing * (sk.pace("hunt") if sk != null else 1.0) * BLOW_AT
	_wound(who, a, drawn_blow(who, t, _blow(who, "hunt", t.power)), lands)
	if t.tool != "hand":
		who.use_tool()
	var done := _work(skilled(who, "hunt", t.swing), "", where + Vector3(0.0, 0.3, 0.0))
	done.hit = true
	# The animal struck, so the client draws it flinching (Creatures.flinch).
	done.animal = a.id
	return done


## The animal before `who` along `way` a blow of the hand in use meets (strike): within the reach of its own blow (Tools.blow_reach) when `far`,
## else one right by the body, or, with a tool that may fight (Tools.fights), one that attacks within that reach too.
func _beast(who, way: Vector2, far: bool):
	var a = wildlife.in_front(who.position, way, Tools.blow_reach(who.held()) if far else wildlife.STRIKE_CLOSE)
	if a == null and not far and Tools.fights(who.tool()):
		a = wildlife.in_front(who.position, way, wildlife.STRIKE_REACH, wildlife.STRIKE_CONE, false, AiRules.attacks)
	return a


## The player before `who` along `way` a working tool may strike: one in the same fight (Fights.in_fight) whom they may
## hit, `past` world units farther than a blow reaches; null for none.
func _fought(who, way: Vector2, past := 0.0):
	if fights == null or people.size() < 2:
		return null
	var foes := people.filter(func(p) -> bool: return fights.in_fight(who, p) and fights.why_not(who, p).is_empty())
	return fights.in_front(who, foes, way, fights.STRIKE_REACH + past)


## Whether `who` is in a duel (Duels), its countdown counted.
func in_duel(who) -> bool:
	return fights != null and fights.duels != null and fights.duels.in_duel(owner_id(who))


## The action button of a duellist (the user's pick 2026-12-29): a blow at the one before them, else at the air, and no other
## work of the hand (no grass cut, no hole dug, nothing taken), however far the other stands.
func duel_blow(who) -> Dictionary:
	var done := swing_air(who, Vector3.INF)
	# A blow held on that met nobody is over too.
	blow_share(who, who.tool())
	return done


## A press with a working tool in a fight whose foe stands only a little out of reach (MISS_BY): a swing at the air that
## missed them, not a hole dug before the feet. {} for none there.
func miss_with_tool(who) -> Dictionary:
	if not Tools.fights(who.tool()):
		return {}
	var foe = _fought(who, Vector2(who.facing_step()), MISS_BY)
	if foe == null or not who.act("swing"):
		return {}
	_note_missed(who, foe)
	return _work(maxf(who.tool().swing, TOOL_BLOW), "", foe.position + Vector3(0.0, 0.6, 0.0))


## A blow of the hand in use of `who` (a weapon or the bare hand) at a straw dummy (Placed.trains, not a target) along
## `way` within `reach` world units past the body: it teaches the dummy's skill (train). {} with none there or another
## tool in the hand.
func _strike_dummy(who, way: Vector2, reach: float) -> Dictionary:
	var e := _dummy_ahead(who.position, way, reach)
	var arm := Tools.weapon(who.held())
	if e.is_empty() or arm.is_empty() and who.tool().tool != "hand":
		return {}
	var role: String = Items.get_item(e.item).train.kind
	if not who.act("swing", role):
		return {}
	var t: Dictionary = arm if not arm.is_empty() else who.tool()
	if t.tool != "hand":
		who.use_tool()
	var sk = who.get("skills")
	train(who, e, t.swing)
	did.emit(who, "training", e.item)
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
## `train.share` of them, only while below level `train.until`. False when it teaches nothing now.
static func train(who, e: Dictionary, seconds: float) -> bool:
	var rec := Items.get_item(e.item)
	var sk = who.get("skills")
	if sk == null or rec.get("train", {}).get("kind", "") == "" or sk.level_of(rec.train.kind) >= int(rec.get("train", {}).get("until", 0)):
		return false
	sk.gain(rec.train.kind, seconds * float(rec.get("train", {}).get("share", 0.0)))
	return true


## The number `who` is known by as an owner (Player.id; 0 for one without).
static func owner_id(who) -> int:
	return int(who.get("id")) if "id" in who else 0


## Whether tame animal `a` is `who`'s: their own or one of their team's.
func keeps(who, a) -> bool:
	var id := owner_id(who)
	return a.owner == id or (territory != null and territory.teams != null and territory.teams.together(a.owner, id))


## Animal `a` takes a blow of `power` from `who`, meeting it in `lands` seconds (see
## Wildlife.hurt); if it dies, its carcass (its species' `carcass`) is left on the ground
## where it fell. One with frames of death (its species' `death`) lies there itself till
## the carcass is taken: the carcass names its species and tint (`body`, `tint`) and lies
## where it stood, turned the way it went, apart from any heap (Creatures.show_bodies).
func _wound(who, a, power: int, lands := 0.0) -> void:
	var where: Vector3 = a.pos
	if not _may(who, _cell_at(where), "hit_animals"):
		return
	if a.owner >= 0 and not keeps(who, a):
		# Another's tame animal (ActionsTame).
		return
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	var way: Vector2 = a.vel if a.vel.length() > 0.1 else Vector2(a.facing, 0.0)
	var aloft: bool = a.aloft()
	var down := fall_spot(a, who.position) if aloft else floor_under(_cell_at(where))
	_touched(who, spec, a)
	var killed: bool = wildlife.hurt(a, power, who.position, who, lands)
	if killed:
		met.emit(who, "creatures", a.kind, "killed")
	if killed and a.owner < 0:
		_leave_trophy(who, a, spec, down)
	if killed and spec.carcass != "" and Items.has(spec.carcass):
		var cell := _cell_at(down if aloft else where)
		var q := _got(who, "hunt")
		if int(spec.get("death", 0)) > 0:
			var body: Dictionary = wildlife.body_data(a)
			body.q = q
			# The eaters find it there (Wildlife.bodies).
			var key := WorldData.chunk_key(cell.x, cell.z)
			var lies: Array = world.add_drop(spec.carcass, down if aloft else where, way.angle(), body)
			wildlife.note_body(key, lies)
			wildlife.felled(owner_id(who), key, lies)
		else:
			world.heap_drop(spec.carcass, down, 1, Dice.angle(), q)
		drops_changed.emit(WorldData.chunk_key(cell.x, cell.z))
		who.note("hunted")
		_learn_each(who, "hunt")


## In what share of the killings the beast leaves its `trophy`, and how far from the body towards who killed it (world units).
const TROPHY_CHANCE := 0.33
const TROPHY_ASIDE := 0.7


## The trophy of the wild beast `a` that `who` has killed, on the ground by its body at `at`, where luck has it and its breed
## has one: the finder measures it (Specimens).
func _leave_trophy(who, a, spec: Dictionary, at: Vector3) -> void:
	if spec.trophy == "" or not Items.has(spec.trophy) or not AiRules.has_trophy(spec, a.tint) or Dice.unit() >= TROPHY_CHANCE:
		return
	var way := Vector3(who.position.x - at.x, 0.0, who.position.z - at.z).normalized() * TROPHY_ASIDE
	var aside := at + way
	if not is_equal_approx(floor_under(_cell_at(aside)).y, at.y):
		aside = at
	Specimens.lay(world, spec.trophy, aside, 1)
	drops_changed.emit(WorldData.chunk_key(_cell_at(aside).x, _cell_at(aside).z))


## `who` strikes beast `a` of species `spec` with a bare hand: poison on its skin, or it nips the hand.
func _touched(who, spec: Dictionary, a) -> void:
	if str(who.held()) != "" or a.owner >= 0:
		return
	if spec.touch_ill != "" and who.has_method("fall_ill"):
		who.fall_ill(spec.touch_ill)
	if spec.pinches > 0.0 and wildlife.rng.randf() < spec.pinches:
		who.vitals.wound(float(spec.bite), "animal:" + a.kind)


## How much harder than thrown a spear held out wounds a beast that ran upon it (Wildlife.spitted), and how much it wears it.
const SPIT_POWER := 3
const SPIT_WEAR := 3


## Beast `a` ran upon the spear `who` held out: its own weight wounds it.
func spit(a, who) -> void:
	var id := str(who.held())
	_wound(who, a, int(Items.get_item(id).get("power", 1)) * SPIT_POWER)
	for i in SPIT_WEAR:
		if str(who.held()) == id:
			who.use_tool()


## How near another player counts as right by the body for a blow of a hand that does not
## hunt (world units past their body).
const STRIKE_CLOSE := 0.5
## The share of a swing at which the blow meets the animal (frame 3 of the slash, as the
## client's Controls.STRIKE): it takes fright then (Wildlife.hurt).
const BLOW_AT := 0.5


## How much farther than a blow reaches (world units) another player before `who` in a fight still counts as aimed at
## and missed (miss).
const MISS_BY := 1.0


## A press with a weapon in hand that has nobody to strike (strike): a miss for the journal of fights (FightLog) when `who`
## is in a fight, may swing at all and has a player they may hit before them, only a little out of reach (one within it is
## struck).
func miss(who) -> void:
	if fights == null or people.size() < 2 or fights.tag_left(owner_id(who)) <= 0.0 or Tools.weapon(who.held()).is_empty() \
			or not who.vitals.can("swing"):
		return
	var way := Vector2(who.facing_step())
	var reach := Tools.blow_reach(who.held())
	if fights.in_front(who, people, way, reach) == null:
		_note_missed(who, fights.in_front(who, people, way, reach + MISS_BY))


## `who` aimed at player `other` (null for nobody) and missed: told (Fights.missed) when they may hit them, but not in
## their duel.
func _note_missed(who, other) -> void:
	if other != null and fights.why_not(who, other).is_empty() and not fights.dueling(who, other):
		fights.missed.emit(who)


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
## lands at once).
const SHOT_SPEED := 14.0
## The aim of a shot (the user's ask 2026-12-21): the half angle (radians) of the wedge it flies within, let go at
## once (LOOSE) and drawn to the full (DRAWN), with no hunting skill and rested; the skill's `aim` takes its share
## off at the last level (SkillSet.aim), no stamina left widens it by TIRED_SPREAD of itself. The client draws the
## same wedge (AimWedge) as the weapon is drawn.
const SPREAD_LOOSE := 0.42
const SPREAD_DRAWN := 0.1
const TIRED_SPREAD := 0.5
## Walking widens it (the user's ask 2026-12-22): by this many radians at the whole walking pace (Character.pace, the share the stick asks),
## as much less as the walk is slower.
const WALK_SPREAD := 0.2
## What a shot let go at once keeps of the weapon's power and range (drawn to the full: all of them).
const LOOSE_POWER := 0.4
const LOOSE_RANGE := 0.5
## How far past a body's edge (world units) a shot's line still meets it.
const SHOT_GRACE := 0.12
## A burning shot aimed farther than this (world units) comes down at the point aimed at; nearer, only the way was given.
const PLACED_FROM := 1.5


## `who` begins to draw the weapon that shoots in the hand in use (`on`), or lets it down unshot: the shot that
## follows (shoot) is as strong as the time it was drawn (draw_share). False with no such weapon in the hand.
func draw(who, on: bool) -> bool:
	if not on:
		who.draw_from = INF
		return true
	var arm := Tools.weapon(who.held())
	if not Tools.shoots(arm) and not Tools.hunts(arm):
		who.draw_from = INF
		return false
	who.draw_from = Time.get_ticks_msec() / 1000.0
	return true


## The share (0..1) of the whole draw of weapon record `item` that `who` has drawn now: 0 when it is not drawn
## (draw), 1 for one with no such clock (a test's).
static func draw_share(who, item: Dictionary) -> float:
	var from: Variant = who.get("draw_from")
	if from == null:
		return 1.0
	if not is_finite(float(from)):
		return 0.0 if float(from) > 0.0 else 1.0
	return clampf((Time.get_ticks_msec() / 1000.0 - float(from)) / Tools.draw_time(item), 0.0, 1.0)


## How much stronger the blow of a sword or a knife held drawn (draw) the whole of its `draw` is: up to this many
## times its power (the user's pick 2026-12-21: a blow held on as a bow is drawn).
const STRONG_BLOW := 1.5
## How much of its whole `draw` a sword's blow at no one is held on to be strong (WorldActions.strong_blow: an arc of
## grass, a tree chopped; the user's ask 2026-12-22); held on less it works as a press does.
const STRONG_FROM := 0.5


## The power `power` of a blow of `who`'s weapon record `item` grown by how long it was held drawn (STRONG_BLOW), and
## the draw put down: a blow not drawn (a test's double, or the button pressed and let go at once) is as it was.
static func drawn_blow(who, item: Dictionary, power: int) -> int:
	var k := blow_share(who, item)
	return power if k <= 0.0 else maxi(1, roundi(power * lerpf(1.0, STRONG_BLOW, k)))


## The share (0..1) of the whole `draw` of weapon record `item` that `who`'s blow was held on (draw), and the draw put
## down: 0 for a blow not drawn (a test's double, or the button pressed and let go at once).
static func blow_share(who, item: Dictionary) -> float:
	var from: Variant = who.get("draw_from")
	if from == null or not is_finite(float(from)):
		return 0.0
	who.draw_from = INF
	return clampf((Time.get_ticks_msec() / 1000.0 - float(from)) / Tools.draw_time(item), 0.0, 1.0)


## The half angle (radians) of the wedge a shot of `who` drawn `share` of the whole flies within (SPREAD_LOOSE ..
## SPREAD_DRAWN), wider walking (WALK_SPREAD) and tired, narrower with the hunting skill. The client draws it (AimWedge).
static func spread(who, share: float) -> float:
	var half := lerpf(SPREAD_LOOSE, SPREAD_DRAWN, clampf(share, 0.0, 1.0))
	var pace: Variant = who.get("pace")
	if pace != null and who.moving():
		half += WALK_SPREAD * clampf(float(pace), 0.0, 1.0)
	var v = who.get("vitals")
	if v != null:
		half *= 1.0 + TIRED_SPREAD * (1.0 - clampf(v.stamina / v.MAX, 0.0, 1.0))
	var sk = who.get("skills")
	if sk != null:
		half *= sk.aim("hunt")
	return half


## How far (world units) a shot of weapon record `item` drawn `share` of the whole flies.
static func shot_reach(item: Dictionary, share: float) -> float:
	return float(item.get("range", 0)) * CELL * lerpf(LOOSE_RANGE, 1.0, clampf(share, 0.0, 1.0))


## The power of a shot of weapon record `item` drawn `share` of the whole (at least 1).
static func shot_power(item: Dictionary, share: float) -> int:
	return maxi(1, roundi(float(item.get("power", 1)) * lerpf(LOOSE_POWER, 1.0, clampf(share, 0.0, 1.0))))


## A shot of the weapon in hand (a spear thrown, a stone from a sling, an arrow from a
## bow) toward `aim` (world units; the way `who` faces when not finite), drawn `share` of the whole (draw_share by
## default: as long as `who` drew it): it flies within the wedge of `spread` round that way (more often near its
## middle) as far as `shot_reach`, and hits with `shot.power` the first animal or player one may hit whose body its
## line passes (up a tree too), unless a solid cell stops it first (a crown's leaves do not, nor the trunk the
## animal sits on), or a straw target on the way takes it; what was shot lies where it ended up, to be picked up
## again. A shot of another kind (a fire arrow) is taken when the other hand holds it (Tools.shot_of). Nothing to
## shoot (no `ammo` in the bag): a word and an idle swing.
func shoot(who, aim := Vector3.INF, share := -1.0) -> Dictionary:
	var item := Tools.weapon(who.held())
	if not Tools.shoots(item):
		return {}
	var ammo := Tools.shot_of(item, who.inventory.count, who.other_hand() if who.has_method("other_hand") else "")
	var shot_item := Items.get_item(ammo)
	if who.inventory.count(ammo) == 0:
		var other := Tools.other_shot(item, who.inventory.count)
		who.nag("ammo", Lang.line("[nothing_to_shoot_needs]", [Items.title(ammo)]) if other == "" \
				else Lang.line("[take_in_other_hand_to_shoot]", [Items.title(other)]))
		return {"swing": IDLE_SWING}
	# An arrow with the end of a zip line's rope: it hurts nobody and comes down where it was aimed.
	var ropes: bool = shot_item.get("sticks_as", "") != ""
	if ropes and (zips == null or not zips.ties(who)):
		who.nag("ammo", "[tie_the_rope_first]")
		return {"swing": IDLE_SWING}
	if share < 0.0:
		share = draw_share(who, item)
	if "draw_from" in who:
		who.draw_from = INF
	# A snowball is a game: no hunting, no fight and no attack.
	var plays := Tools.bursts(shot_item)
	if not who.act("swing", "" if plays else "hunt"):
		return {}
	if not plays:
		attacked.emit(who)
		if fights != null:
			fights.drop_shield(who)
	var at: Vector3 = who.position
	var from := at + Vector3(0.0, 0.6, 0.0)
	var s: Vector2i = who.facing_step()
	var aimed := Vector2(s).normalized()
	if aim.is_finite() and Vector2(aim.x - at.x, aim.z - at.z).length() > 0.05:
		aimed = Vector2(aim.x - at.x, aim.z - at.z).normalized()
	# Where in the wedge it flies: two dice, so the middle is likelier than the edges.
	var dir := aimed.rotated(spread(who, share) * (Dice.unit() + Dice.unit() - 1.0))
	var reach := shot_reach(item, share)
	var burns: bool = shot_item.get("shot", {}).get("burning", 0.0) > 0.0
	if (burns or ropes) and aim.is_finite():
		# A burning shot comes down where it was aimed (a press on the ground), not as far as it flies.
		var off := Vector2(aim.x - at.x, aim.z - at.z).length()
		if off > PLACED_FROM:
			reach = minf(reach, off)
	var a = wildlife.on_line(at, dir, reach, SHOT_GRACE) if wildlife != null and not ropes else null
	# Another player whom one may hit, nearer than the animal, takes the shot.
	var foe = null
	if ropes:
		pass
	elif not plays:
		foe = _foe_on_line(who, dir, reach)
	elif fights != null:
		foe = fights.on_line(who, people, dir, reach, SHOT_GRACE)
	if foe != null and a != null and Vector2(a.pos.x - at.x, a.pos.z - at.z).length() < Vector2(foe.position.x - at.x, foe.position.z - at.z).length():
		foe = null
	if foe != null:
		a = null
	var to: Vector3 = from + Vector3(dir.x, 0.0, dir.y) * reach
	if a != null:
		to = a.pos + Vector3(0.0, 0.3, 0.0)
	elif foe != null:
		to = foe.position + Vector3(0.0, 0.6, 0.0)
	elif aim.is_finite() and absf(aim.y - from.y) < reach:
		# Up or down to what was aimed at (a straw target's middle), as far as the shot flies.
		to = from + (Vector3(dir.x, 0.0, dir.y) * reach + Vector3(0.0, aim.y - from.y, 0.0))
	# Along the way, the first solid cell stops it: not a crown's leaves (it flies through
	# them at one up a tree), nor the column of the animal it hits (one up a trunk sits in it).
	var steps := maxi(1, ceili(from.distance_to(to) / (CELL * 0.5)))
	var end := to
	var column := Vector2i(_cell_at(a.pos).x, _cell_at(a.pos).z) if a != null else Vector2i(1 << 30, 0)
	# A straw target on the way takes the shot (Placed.is_target), as a beast does.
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
		if burns and placed != null and not placed.cold_fire_at(c).is_empty():
			# A cold campfire on the way takes a burning shot (_set_light).
			end = from.lerp(to, float(i) / steps)
			a = null
			foe = null
			break
		var e: Dictionary = placed.training_at(c) if placed != null and not ropes else {}
		if not e.is_empty() and Placed.is_target(e):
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
				var taken = who.inventory.use_slot(i, 1)
				data = Inventory.drop_data(taken)
				break
	else:
		who.inventory.remove(ammo, 1)
		who.use_tool()
	if plays:
		return _burst_on(who, item, end, from, a, foe)
	if ropes:
		var down := fall_through(_cell_at(end))
		var shot := _work(item.swing, "", end)
		shot.shot = [ammo, from, down, from.distance_to(down) / SHOT_SPEED]
		_rope_shots.append([float(shot.shot[3]), who, ammo, down])
		return shot
	# One shot up a tree is drawn flying to it; the arrow falls to the foot of the trunk.
	var up: bool = a != null and a.aloft()
	var land := fall_spot(a, at) if up else fall_through(_cell_at(end))
	var power := shot_power(item, share) + int(shot_item.get("shot", {}).get("power", 0))
	if a != null:
		_wound(who, a, _blow(who, "hunt", power), from.distance_to(end) / SHOT_SPEED)
	var struck: bool = foe != null and fights.strike(who, foe, power, at, item.id)
	if not struck and a == null and target.is_empty():
		_note_missed(who, fights.on_line(who, people, aimed, reach, SHOT_GRACE) if fights != null and people.size() >= 2 else null)
	if not target.is_empty():
		train(who, target, item.swing)
		did.emit(who, "training", target.item)
		# An arrow or a stone sticks in it (a thrown spear keeps its wear: it falls at its foot, as when it is full).
		land = fall_through(_cell_at(end))
	# What is left of a shot that burns lies there (`spent`: a plain arrow), and what it fell on takes light.
	var left: String = ammo if not burns else shot_item.get("shot", {}).get("spent", "")
	if left != "" and (target.is_empty() or ammo == item.id or not placed.stick(target, left)):
		world.add_drop(left, land, Dice.angle(), data)
		drops_changed.emit(WorldData.chunk_key(floori(land.x / CELL), floori(land.z / CELL)))
	var done := _work(item.swing, "", end)
	done.hit = a != null or struck or not target.is_empty()
	var flies_to := end if up or not target.is_empty() else land
	done.shot = [ammo, from, flies_to, from.distance_to(flies_to) / SHOT_SPEED]
	if burns:
		_burning_shots.append([float(done.shot[3]), who, end, land])
	if a != null:
		done.animal = a.id
	return done


## The snowball (weapon record `item`) `who` threw from `from` breaks up at `end` (world units): the player it hit,
## `foe`, is wet and chilled a little (Character.pelted), whoever they are to `who`, a wild animal, `a`, takes fright
## (Wildlife.spook); null for neither. One that met nothing comes down to the ground. Nothing is hurt and nothing lies there.
func _burst_on(who, item: Dictionary, end: Vector3, from: Vector3, a, foe) -> Dictionary:
	var to := end if a != null or foe != null or _against_wall(from, end) else fall_through(_cell_at(end))
	var flies := from.distance_to(to) / SHOT_SPEED
	if a != null:
		wildlife.spook(a, who.position, flies)
	if foe != null:
		_snowballs.append([flies, foe, item, str(who.get("player_name")) if who.get("player_name") != null else ""])
	var done := _work(item.swing, "", to)
	done.shot = [item.id, from, to, flies]
	return done


## Whether a shot from `from` that ended at `end` was stopped there by the solid cell next on its way.
func _against_wall(from: Vector3, end: Vector3) -> bool:
	var next := _cell_at(end + from.direction_to(end) * CELL * 0.6)
	var m: int = world.get_cell(next.x, next.y, next.z)
	return Mat.is_solid(m) and m != Mat.LEAVES


## The burning shots still in the air: [seconds left to fly, who shot, where it meets something, where it lies] each. Not
## kept in the save.
var _burning_shots: Array = []


## The rope arrows still in the air: [seconds left to fly, who shot, the arrow's item, where it comes down] each. Not kept in
## the save.
var _rope_shots: Array = []


## The snowballs on their way to a player: [seconds left to fly, whom it hits, its item record, who threw it] each. Not
## kept in the save.
var _snowballs: Array = []


## The shots that do something where they come down fly on for `delta` seconds: a burning one sets light to what is there
## (_set_light), a rope arrow holds its rope or not (Zips.stuck), a snowball wets the one it hits (Character.pelted), as it is seen to get there, not as it is let go.
func step_shots(delta: float) -> void:
	for i in range(_snowballs.size() - 1, -1, -1):
		var b: Array = _snowballs[i]
		b[0] -= delta
		if b[0] <= 0.0:
			_snowballs.remove_at(i)
			if not b[1].is_dead():
				b[1].pelted(b[2], b[3])
	for i in range(_rope_shots.size() - 1, -1, -1):
		var r: Array = _rope_shots[i]
		r[0] -= delta
		if r[0] <= 0.0:
			_rope_shots.remove_at(i)
			zips.stuck(r[1], r[2], r[3])
	for i in range(_burning_shots.size() - 1, -1, -1):
		var s: Array = _burning_shots[i]
		s[0] -= delta
		if s[0] <= 0.0:
			_burning_shots.remove_at(i)
			_set_light(s[1], s[2], s[3])


## A burning shot of `who` that met something at `end` and lies at `land` (world units) sets light to what is there: a cold
## campfire it fell on, else the tree or the grass of the column (Wildfire.ignite, by how dry it is).
func _set_light(who, end: Vector3, land: Vector3) -> void:
	for p: Vector3 in [end, land]:
		var c := _cell_at(p)
		if placed != null and placed.light_by_shot(who, c):
			return
	if wildfire == null:
		return
	for p: Vector3 in [end, land]:
		var c := _cell_at(p)
		if Dice.unit() < wildfire.dryness() and wildfire.ignite(Vector2i(c.x, c.z)):
			return


## The other player along a shot's line `dir` from `who` within `reach` (Fights.on_line) whom `who` may hit; a word
## to `who` (Fights.why_not) when the one there may not be hit; null for none.
func _foe_on_line(who, dir: Vector2, reach: float):
	if fights == null or people.size() < 2:
		return null
	var other = fights.on_line(who, people, dir, reach, SHOT_GRACE)
	if other == null:
		return null
	var no: Dictionary = fights.why_not(who, other)
	if no.is_empty():
		return other
	if not no.get("quiet", false):
		who.nag("pvp", no.why)
	return null


# --- Drinking --------------------------------------------------------------------------
