extends "res://src/shared/game/beasts/wildlife_garden.gd"
## The animals of the world. Each one only knows its species properties; who is food
## or a threat comes from AiRules. Animals wander, graze, rest outside their active
## hours (by the daylight of the Clock), flee from threats (the people among them) and
## hunt when hungry. They belong to the land: each chunk, once made, gets its own
## animals (_populate_chunk), as many of a kind as its `count` for each square of ROAM, on the
## share of the chunk that is its biomes; they stay as long as their ground is kept and
## are gone with it, and the eaten come back out of sight (_refill) as many as their
## district still has (WildlifeHerds: those killed by people do not, till the young come). The client draws
## them (Creatures) as they come, go and walk.
## The other properties shape the rest the same way for every species: those that come
## in a `flock` follow its first (the lead) and take fright together; those that like
## some plants seek them out; those that fly hop about on the ground, now and then fly
## over to another place, take off from a threat and, roosting in trees, sleep in the
## crowns, where no walker reaches them; those that swim keep to open water, a little
## under its surface, where no walker reaches them either (and one that also flies
## comes down on the water). A walker that roosts in trees climbs them: up the nearest
## one from a threat and to sleep, down again when it is safe and awake, and no walker
## reaches it up there. A species that names `biomes` comes into the world only on
## their ground (the layout tells the biome of a column; without one, anywhere).
## A swimmer that comes `ashore` also walks the land near its water (a duck, a frog),
## and one that flies too swims away from a threat and only takes off from one that
## comes close, for a short flight (`flight`) low over the water. One that `hops`
## goes on land in leaps with a rest between them. One that comes `after_rain` is
## about only while the puddles stand, as many as there is water in them.
## Bodies speed up, slow down and turn smoothly (a velocity steered toward where they
## go), stand a while where they came, and those on the ground or in the water push
## each other and the people apart by their masses (see _jostle).
## The script is a chain of parts (decision 168), each extending the one before:
## wildlife_base (the numbers, the Animal, the ground) ← wildlife_herds (how many live in
## each district: hunted out, born in spring, frightened away) ← wildlife_spawn (where they come
## from, the tamed) ← wildlife_hulls (round the boats) ← wildlife_run (the runs up the rivers) ←
## wildlife_move (senses and bodies) ← wildlife_fight (hunting and who is gone for) ← wildlife_pack (wolves
## together) ← wildlife_strikes (each kind's own blow) ← wildlife_feed (the bodies
## of beasts and who eats them) ← wildlife_forage (who comes to food left lying and to ripe beds) ← wildlife_day (hunger,
## water, rest, rain, looking up) ← wildlife_homes (their homes and their young) ← wildlife_company (the birds that keep
## their owner company) ← wildlife_dog (the dog raised from a wolf's pup) ← wildlife_cats (the cat at
## home, the mice) ← wildlife_traps (caught in a pit or a snare) ←
## wildlife_shore (the beasts of the water's edge: who freezes, who fishes) ← wildlife_heights (those of the mountains: who
## keeps aside, soars, whistles, hoards, spars) ← wildlife_caves (those that live under the ground) ←
## wildlife_garden (the guests of a garden) ←
## this one, which runs them (update) and decides what each does (_decide).


## How often the fires that keep the animals off are looked for again, in seconds.
const FIRE_EVERY := 0.5
## The most steps of animals no one looks at in one update: after a long frame all of
## them are due at once, and on a phone that many steps froze the next frame too.
const FAR_MOST := 16
## The longest step, in seconds, of one that waited (see FAR_MOST, OUT_STEP).
const LONGEST_STEP := 0.5
## How near (world units) its prey a beast of the night breaks into a run (_raids).
const RAID_RUSH := 4.0
## The states of one of a flock that frighten the others.
const ALARMS := ["flee", "whistle"]

## Where in the list the steps of those no one looks at begin in the next update: the
## ones the last one left out (see FAR_MOST).
var _far_from := 0


## Runs the animals for `delta` seconds: the near ones every call, the others every
## FAR_STEP seconds (those no one is about to see every OUT_STEP), at most FAR_MOST
## of them a call.
func update(delta: float) -> void:
	delta = minf(delta, 0.1)
	respawn_timer += delta
	if respawn_timer > RESPAWN_EVERY:
		respawn_timer = 0.0
		_refill_round.assign(people)
	if _refills.is_empty() and not _refill_round.is_empty():
		_plan_refill_of(_refill_round.pop_back())
	else:
		_refill_some(REFILL_MOST)
	step_runs(delta)
	step_flocks(delta)
	step_homes(delta)
	step_big_traps(delta)
	_step_howls(delta)
	_settle_timer += delta
	if _settle_timer > SETTLE_EVERY:
		_settle_timer = 0.0
		_leave()
		step_herds()
		if _settle_new(SETTLE_MOST):
			_settle_timer = SETTLE_EVERY
	_daylight = clock.daylight()
	_step_bodies(delta)
	step_fares()
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = FIRE_EVERY
		_find_fires()
		_find_hulls()
	_step_hulls(delta)
	_find_deep()
	_step_cave_ways()
	moved.clear()
	# The list as it was at the start of the frame (a step may add or take animals), in an
	# array kept from frame to frame: no new one each frame (CPU-9).
	_turn.assign(animals)
	var all := _turn
	var n := all.size()
	var start := _far_from % maxi(n, 1)
	var far_steps := 0
	for i in n:
		var a: Animal = all[(start + i) % n]
		if a.gone:
			continue
		if a.rider != 0:
			# It goes where its rider does (Riding).
			moved.append(a)
			continue
		var dt := delta
		if a.owner >= 0 and not a.near and world.chunk_at(floori(a.pos.x / CELL), floori(a.pos.z / CELL)) == null:
			# A tamed one waits where its land was forgotten until it is made again.
			continue
		if not a.near:
			a.away += delta
			if a.away < a.wait:
				continue
			if far_steps >= FAR_MOST:
				# Steps enough this frame (after a long one all are due): it steps
				# in a frame to come, the time gathered, and those after it in the
				# list go first then.
				if far_steps == FAR_MOST:
					_far_from = (start + i) % n
					far_steps += 1
				continue
			far_steps += 1
			# A step no longer than LONGEST_STEP: the ground is looked at where it ends.
			dt = minf(a.away, LONGEST_STEP)
			# A long frame lets many animals step at once; their next steps fall on
			# their own beats again, or they would all come to step in one frame.
			var beat := OUT_STEP if a.out else FAR_STEP
			a.wait = beat - fmod(a.away - a.wait, beat)
		a.away = 0.0
		moved.append(a)
		var spec: Dictionary = AiRules.SPECIES[a.kind]
		_go_under(a)
		_live(a, spec, dt)
		a.idle = maxf(0.0, a.idle - dt)
		a.hurt = maxf(0.0, a.hurt - dt)
		if a.trap != null:
			_held_step(a, spec, dt)
			continue
		a.think -= dt
		if a.think <= 0.0:
			a.think = (0.4 + rng.randf() * 0.3) * (1.0 if a.near else FAR_THINK)
			_decide(a, spec)
			if a.flock > 0 and not a.flying:
				_keep_off(a, spec)
		if a.foe != null or a.bite > 0.0 or a.warn > 0.0 or a.calm > 0.0 or a.state in STRIKES:
			_fight_step(a, spec, dt)
			if a.gone:
				# It died on a spear.
				continue
		if a.state == "eat":
			_eat_step(a, spec, dt)
		if a.flying:
			_fly(a, spec, dt)
		else:
			_move(a, spec, dt)
			_treads_on(a)
	_come_up()
	_jostle()


func _decide(a: Animal, spec: Dictionary) -> void:
	if a.bait.is_finite():
		# Lured by a float: nothing else matters to it until it has bitten or let go.
		a.state = "bait"
		a.cause = ""
		a.idle = 0.0
		a.target = Vector3(a.bait.x, a.pos.y, a.bait.z)
		# To the hook under the float.
		a.dip_to = HOOK * CELL
		return
	if a.state in STRIKES:
		# A blow of its own under way (_fight_step): nothing else for that moment.
		return
	if _flutters(a, spec):
		return
	if a.inside() and _stays_in(a, spec):
		return
	if _digs_in(a, spec):
		return
	if a.still and a.hurt <= 0.0:
		# A tame one asleep or on its eggs (Yard): it sits on, whatever comes by.
		a.state = "rest"
		a.cause = "yard"
		a.target = a.pos
		return
	if a.owner >= 0 and Companions.keeps_company(spec):
		# It flees from nobody: it warns, and gets away wounded.
		_keep_by_owner(a)
		return
	if a.owner >= 0 and Dogs.goes(spec):
		_dog(a, spec)
		return
	if a.flock > 0 and a.flying:
		return
	if a.run != "" and a.flock == 0 and a.hurt <= 0.0 and _run_on(a):
		return
	var sight: float = spec.sight
	var threat_pos: Variant = null
	var threat_d := INF
	var threat_what := ""
	# One near enough to look up at, not to run from yet (_alerted).
	var watch := Vector3.INF
	var watch_d := INF
	var watch_what := ""
	if spec.sentry and _to_ground(a):
		return
	if a.owner < 0 and AiRules.is_threat(a.kind, AiRules.HUMAN):
		# A person within its notice (WARY of its sight, less for one stalking) startles
		# it; once fleeing it stays wary until they are out of sight, so it does not
		# wander back at the edge of its fear. One that is tamed by hand does not flee
		# from a person holding its food. A mother does not leave her young: she looks at them, and keeps them off (_fights).
		var stays := a.soar > 0.0 or _guards(a) and _fighter(a, spec) and a.hurt <= 0.0
		for who in people:
			if not spec.tame_food.is_empty() and a.hurt <= 0.0 and who.held() in spec.tame_food:
				continue
			var at: Vector3 = who.position
			# Up a tree it is as near to them as its foot is: however high the crown, a
			# person by the trunk keeps it up there (it ran down and up again).
			var d := (a.foot if a.foot.is_finite() else a.pos).distance_to(at)
			var frightens := notice(a, sight, who)
			if d < frightens and d < threat_d and not stays:
				threat_pos = at
				threat_d = d
				threat_what = "person"
			elif a.state != "flee" and d < frightens * ALERT and d < watch_d:
				watch = at
				watch_d = d
				watch_what = "person"
	var fire: Variant = _fire_near(a, spec)
	if _fights(a, spec, fire):
		return
	if fire != null and a.pos.distance_to(fire) < threat_d:
		threat_pos = fire
		threat_d = a.pos.distance_to(fire)
		threat_what = "fire"
	# A bird that pecks the beds flies off from a scarecrow it comes down by.
	var scarecrow: Variant = _scarecrow_near(a, spec)
	if scarecrow != null and a.pos.distance_to(scarecrow) < threat_d:
		threat_pos = scarecrow
		threat_d = a.pos.distance_to(scarecrow)
		threat_what = "scarecrow"
	if a.hurt > 0.0:
		# A hit one flees from where it was hit, whether it fears people or not.
		threat_pos = a.hurt_from
		threat_d = a.pos.distance_to(a.hurt_from)
		threat_what = "hurt"
	var prey: Animal = null
	var prey_d := INF
	# What its pack near can take (see PACK), worked out at the first such prey seen.
	var pack := -1.0
	var lead := _lead(a)
	var alarm: Variant = null
	# Only the kinds that are something to it, and its own for a flock's alarm, are
	# looked through (see _kin): most others are nobody to it, and there are many.
	var sees := _sees(a.kind)
	var sight2 := sight * sight
	var by_kind := _kin()
	for kind: String in _cares(a.kind):
		var what: int = sees[kind]
		if what == NOBODY and lead == null:
			continue
		for o: Animal in by_kind.get(kind, []):
			if o == a or o.gone or o.inside() or (what == NOBODY and not o.state in ALARMS):
				continue
			var d2 := a.pos.distance_squared_to(o.pos)
			if d2 > sight2:
				continue
			if what == THREAT and Dogs.is_one(o) and (a.owner >= 0 or o.foe != a):
				# A dog frightens the wild beast it is at, no other.
				continue
			if what == THREAT and (_stalks(o) or is_guest(o)):
				continue
			var d := sqrt(d2)
			if what == THREAT and a.state != "flee" and d > sight * ALERT_FAR and o.state != "hunt" and not spec.swims and not spec.flies:
				if d < watch_d:
					watch = o.pos
					watch_d = d
					watch_what = o.kind
			elif d < threat_d and what == THREAT:
				threat_pos = o.pos
				threat_d = d
				threat_what = o.kind
			elif d < prey_d and (what == FOOD or what == PACK) and (spec.flies or not o.aloft()) and not _kept_one(o) and _fair_game(a, spec, o):
				if what == PACK:
					if pack < 0.0:
						pack = _pack_mass(a, spec)
					if pack * AiRules.PREY_RATIO < float(AiRules.SPECIES[o.kind].mass):
						continue
				prey = o
				prey_d = d
			elif o.state in ALARMS and lead != null and _lead(o) == lead and a.pos.distance_to(o.fear) < sight:
				alarm = o.fear
	# One of the flock fleeing frightens the rest.
	if threat_pos == null and alarm != null:
		threat_pos = alarm
		threat_what = "alarm"
	if _still_frozen(a) or threat_pos != null and _freezes(a, spec, threat_d, threat_what):
		return
	if threat_pos != null and _takes_cover(a, spec, threat_pos, threat_d, threat_what):
		return
	if threat_pos != null:
		# Off the food it was at, too.
		_leave_fare(a, GAVE_UP_DAYS)
		a.state = "flee"
		a.cause = threat_what
		a.idle = 0.0
		a.fear = threat_pos
		# Once frightened, one come for a tame one by night gives it up.
		a.raid = null
		var away: Vector3 = a.pos - threat_pos
		away.y = 0.0
		if away.length() < 0.01:
			away = Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0))
		if dives(spec):
			# A fish dives away into the deep.
			a.dip_to = DEEPEST * CELL
		if spec.flies:
			if a.flying:
				return
			# One that swims swims away, and takes off only from a threat close by or
			# when it is out of the water.
			# Unhurt, one with young by it swims or runs with them.
			if (not spec.swims or threat_d < sight * SWIM_SCARE or water_top(a.pos.x, a.pos.z) == -INF) and (a.hurt > 0.0 or not _guards(a)):
				var reach := minf(FLIGHT_AWAY, spec.flight * CELL)
				_take_off(a, spec, a.pos + away.normalized() * reach, reach * 0.3)
			if a.flying or not spec.swims:
				return
		if spec.roost == "trees":
			# A climber stays up its tree (back up, if it was coming down) a while
			# after the threat is gone, or runs up the nearest one.
			if a.foot.is_finite():
				a.target = a.crown
				a.idle = rng.randf_range(STAY_UP.x, STAY_UP.y)
				return
			if a.climb:
				return
			var tree: Variant = _tree_spot(spec, a.pos, CLIMB_REACH)
			if tree != null:
				a.target = tree
				a.climb = true
				return
		if _hides_behind(a, threat_pos):
			return
		# As far as the land or the water goes (see _move).
		a.target = a.pos + away.normalized() * FLEE_FAR if spec.get("step_cells", 1) <= 1 else _flee_up(a, spec, away.normalized())
		return
	if a.owner >= 0:
		_keep_by_owner(a)
		return
	if _raids(a):
		return
	if a.fare == null and _goes_home(a, spec):
		return
	if not AiRules.is_active(a.kind, _daylight):
		# Flyers sleep in the crowns, near their lead, climbers up a tree near; one
		# that found none sleeps where it is.
		var was_resting := a.state == "rest"
		a.state = "rest"
		a.cause = ""
		if a.climb:
			return
		if a.foot.is_finite():
			a.target = a.crown
			return
		if spec.roost == "trees" and not a.aloft() and not was_resting:
			var around: Vector3 = a.pos if lead == null or lead == a else lead.target
			var tree: Variant = _tree_spot(spec, around, FLIGHT if spec.flies else CLIMB_REACH)
			if tree != null:
				a.target = tree
				if spec.flies:
					_lift_off(a)
				else:
					a.climb = true
				return
		if not a.flying:
			a.target = a.pos
		return
	if watch_d < INF and _alerted(a, spec, watch, watch_what):
		return
	if _lured(a, spec):
		return
	if a.foot.is_finite():
		# Safe and awake: a climber comes down its trunk, once it has sat a while.
		a.state = "wander"
		a.cause = ""
		if a.idle <= 0.0:
			a.target = a.foot
		return
	if _feeds(a, spec):
		return
	if _pecks(a, spec):
		return
	if _forages(a, spec, lead):
		return
	# A hunter out of breath gives up the chase, and starts a new one with some wind back.
	var winded: bool = a.wind <= 0.0 or (a.state != "hunt" and a.wind < STAMINA * 0.5)
	if prey != null and a.hunger > 0.5 and not winded:
		a.state = "hunt"
		a.cause = prey.kind
		a.prey = prey
		a.target = prey.pos
		if spec.flies and not spec.fishes:
			_lift_off(a)
		return
	if _own_way(a, spec) or _day(a, spec, lead):
		return
	var was := a.state
	a.state = "wander"
	if was != "wander":
		a.cause = ""
	if a.flying:
		return
	if lead != null and lead != a:
		a.cause = "lead"
		_follow(a, spec, lead)
		# A school keeps to the depth of its lead.
		a.dip_to = lead.dip_to
		return
	if spec.flies:
		if a.flock == 0 and rng.randf() < FLY_CHANCE * (SWIM_FLY if spec.swims or spec.fishes else 1.0) and not _guards(a):
			_take_off(a, spec, a.pos, spec.flight * CELL)
			return
		if not spec.ashore:
			if not a.perched and not sits_still(spec) and a.pos.distance_to(a.target) < 0.1 and rng.randf() < 0.3:
				# Hops about and pecks.
				a.target = a.pos + Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0))
			return
	if a.idle > 0.0:
		return
	var came := a.pos.distance_to(a.target) < 0.3
	if was != "wander" or came or rng.randf() < 0.05:
		if came and was == "wander" and _loved_at(spec, a.pos):
			# Grazes a long while on what it loves (a rabbit on clover).
			a.idle = rng.randf_range(LINGER.x, LINGER.y) * LOVE_LINGER
			return
		if came and was == "wander" and rng.randf() < 0.5:
			# Stands a while where it came.
			a.idle = rng.randf_range(LINGER.x, LINGER.y)
			return
		if spec.ashore:
			# Paddles about, or now and then goes out onto the shore near its water (one
			# that hops more often) and back.
			var land: bool = rng.randf() < (spec.basks if spec.basks > 0.0 else SHORE_HOP if spec.hops else SHORE_SWIM)
			var near: Variant = _place(spec, a.pos, SHORE_WALK * 2.0, false, 8, a.home) if land \
					else _place(spec, a.pos, SHORE_WALK, false, 4)
			if near == null and water_top(a.pos.x, a.pos.z) == -INF and Vector2(a.home.x - a.pos.x, a.home.z - a.pos.z).length() > SHORE:
				# Frightened far off its water: back to it.
				near = a.home
			a.target = near if near != null else a.pos
			return
		# A grazer looks for what it likes now and then (looking is the dear part of a
		# walker's thinking), else it wanders.
		# One that loves a plant (a rabbit, clover) looks oftener and farther, and stays on it.
		var loves: bool = not spec.get("loves", []).is_empty()
		var to: Variant = null if (spec.likes.is_empty() and not loves) or rng.randf() > (LOVE_CHANCE if loves else GRAZE_CHANCE) \
				else _place(spec, a.pos, LOVE_REACH if loves else 6.0, false, 8 if loves else 4)
		a.target = to if to != null else _stroll(a, spec)
		a.cause = "graze" if to != null else ""
		if dives(spec) and (was != "wander" or rng.randf() < DIVE_CHANCE):
			# A new way at a new depth (after a fright, up again from the deep).
			a.dip_to = rng.randf_range(DIP, DEEPEST) * CELL
		if _fire_near(a, spec, a.target) != null:
			# It does not wander up to a fire: it stays where it is a while instead.
			a.target = a.pos
			a.idle = rng.randf_range(LINGER.x, LINGER.y)


## Whether `o` is a tame one kept in a yard (Yard.kept): no beast hunts it but one that came for it by night. Nor does any
## a young one of the wild, nor one caught in a trap, nor a bird that keeps its owner company, nor a guest of a garden.
static func _kept_one(o: Animal) -> bool:
	var spec: Dictionary = AiRules.SPECIES[o.kind]
	return o.trap != null or is_guest(o) or AiRules.BORN.has(o.kind) or o.owner >= 0 and (float(spec.get("eats", 0.0)) > 0.0 or Companions.keeps_company(spec))


## A beast come by night for a tame one asleep in the open (Yard, Animal.raid) goes up to it and takes the last of the
## way at a run; one that a fence stops goes by its way in, or round the fence (WayIn). False for one that came for none,
## or whose prey is gone.
func _raids(a: Animal) -> bool:
	if a.raid == null:
		return false
	if a.raid.gone:
		a.raid = null
		return false
	if a.raid_way != null:
		a.think = WAY_THINK
	a.target = a.raid.pos if a.raid_way == null else a.raid_way.next(a.pos, a.raid.pos)
	var free: bool = a.raid_way == null or a.raid_way.inside()
	a.state = "hunt" if free and a.pos.distance_to(a.raid.pos) < RAID_RUSH else "wander"
	a.cause = "raid"
	a.idle = 0.0
	a.prey = a.raid
	return true


## A bird of a flock come down to rest (WildlifeFlight) does not walk or swim up to a person who frightens it: it stays
## where it is a while instead.
func _keep_off(a: Animal, spec: Dictionary) -> void:
	if a.state != "wander" or a.pos.distance_to(a.target) < 0.3:
		return
	for who in people:
		var d: float = a.target.distance_to(who.position)
		if d < notice(a, spec.sight, who) + DOWN_OFF and d < a.pos.distance_to(who.position):
			a.target = a.pos
			a.idle = rng.randf_range(LINGER.x, LINGER.y)
			return


## The land within `reach` world units of world point `at` (x, z) is another now (Meteor): the beasts that stood on it stand on
## what is there. Left at the height it had, one more than a step (MAX_STEP) from the ground walks no more.
func set_down(at: Vector2, reach: float) -> void:
	for a: Animal in animals:
		var spec: Dictionary = AiRules.SPECIES[a.kind]
		if a.gone or a.aloft() or spec.swims or Vector2(a.pos.x, a.pos.z).distance_to(at) >= reach:
			continue
		var y := _look_floor(a, spec, a.pos)
		if y > 0.0 and absf(y - a.pos.y) > MAX_STEP:
			a.pos.y = y


## What animal `a` has in mind, for the AI's debug (Protocol.MINDS, decision 184):
## [id, state, cause (see Animal.cause; "hunt_person" or "defend" in a fight with a
## person), hunger 0..1, health, its species' health, where it goes (target), what it
## runs from or goes for (INF for nothing), the id of its flock's lead (-1 none, its own
## for the lead), its owner (-1 wild), seconds of rage, calm, idle and hurt left, its
## sight, how near a person frightens it (0: people do not), how near one makes it growl
## (0: it does not, nor a `patient` one), whether someone sees it (`near`: it thinks every tick, else in
## FAR_STEP steps)]. Plain values, for the wire.
func mind(a: Animal) -> Array:
	var spec: Dictionary = AiRules.SPECIES.get(a.kind, {})
	var sight: float = spec.get("sight", 0.0)
	var cause := a.cause
	var toward := Vector3.INF
	if a.foe != null and a.state in AiRules.ATTACKS:
		cause = "hunt_person" if a.hunting else "defend"
		toward = a.foe.position
	elif a.state == "flee":
		toward = a.fear
	elif a.state == "hunt" and a.prey != null and not a.prey.gone:
		toward = a.prey.pos
	elif a.state == "bait":
		toward = a.bait
	elif a.state == "eat" and not a.meal.is_empty():
		toward = a.meal[1][1]
	var lead := _lead(a)
	var wary := 0.0
	if a.owner < 0 and AiRules.is_threat(a.kind, AiRules.HUMAN):
		# Its notice of the nearest person (a stalking one is noticed nearer).
		var near_d := INF
		wary = sight if a.state == "flee" else sight * WARY
		for who in people:
			var d: float = a.pos.distance_to(who.position)
			if d < near_d:
				near_d = d
				wary = notice(a, sight, who)
	var close := sight * CLOSE if _fighter(a, spec) and spec.get("human_wariness", 1.0) < 0.5 and not spec.get("patient", false) else 0.0
	return [a.id, a.state, cause, a.hunger, a.health, int(spec.get("health", 0)), a.target, toward,
		lead.id if lead != null else -1, a.owner, a.rage, a.calm, a.idle, a.hurt, sight, wary, close, a.near]


## The minds (see mind) of the animals within `reach` world units of `at`, across the ground.
func minds_near(at: Vector3, reach: float) -> Array:
	var out := []
	var r2 := reach * reach
	for a in animals:
		if not a.gone and Vector2(a.pos.x - at.x, a.pos.z - at.z).length_squared() <= r2:
			out.append(mind(a))
	return out
