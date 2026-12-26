extends "res://tools/shot/shot_build_clip.gd"
## What goes on in a yard through the frames of a clip (its `acts`, tools/shot.gd): the flock of shot key `flock` wakes
## and lives by the game's rules, is shorn, milked or stroked by a tap, comes to a whistle, goes out of its coop, a beast of
## the night comes for it. All of it goes through the game's own rules and requests. A part of tools/shot.gd (its chain
## of parts is told there).

## The flock of the shot: the server's animals, in the order of `flock`.
var clip_flock := []
## The beast of the night the act "raid" sent.
var clip_beast = null


## Does act `act` [first, last, what, ...] of a clip at frame `i`; false when it is not one of these (`n`: an animal by
## its place in `flock`, 0 the first):
## "awake" [n, ...]: the yard's rules and those animals (all, when none is named) go about their life from here on; through
## its frames nobody leaves a coop by the rule of the morning, only by act "out";
## "grown" n, share: that share of its fleece or milk has grown, its look with it;
## "tend" n: a tap on it with what is in the hand (shears, a bucket, its food; the bare hand strokes it): the body walks
## up to it first;
## "call" n: it calls, as by chance (Voices);
## "out" n, [x, z]: out of its coop (`flock` {coop}) and off to that place, cells off `clip_feet`;
## "whistle": the player whistles, those that hear it come (ActionsTame.whistle);
## "raid" n, kind, [x, z]: a beast of the night of that kind comes for it from there, cells off `clip_feet`;
## "draw" kind, [x, y, z], [x, y, z], {block, height, form}: a figure of the build mode (Plans.draw) from cell to cell off
## `clip_feet` left as a ghost, cut into a slope and stood on it by the rule of uneven ground;
## "lay" item, [thing, how many, recipe, share, [[need, count], ...]]: that thing laid into the station `item` near the
## player as shot key `laid` lays it, to be worked on by itself (food on a campfire).
func _yard_act(act: Array, i: int) -> bool:
	var what := str(act[2])
	if not what in ["awake", "grown", "tend", "call", "out", "whistle", "raid", "draw", "lay"]:
		return false
	var life = main.session.wildlife
	var yard = main.session.yard
	if what == "awake":
		for a in clip_flock:
			if a.coop != null:
				yard._opened[a.coop] = true
	if i != int(act[0]):
		return true
	match what:
		"awake":
			yard.wildlife = life
			for n in clip_flock.size():
				if act.size() == 3 or n in act.slice(3):
					clip_flock[n].think = life.rng.randf_range(0.05, 1.0)
		"grown":
			var a = clip_flock[int(act[3])]
			a.shorn_at = main.session.clock.now() - AiRules.grown_days(AiRules.SPECIES[a.kind]) * float(act[4])
			yard.tell(a)
		"tend":
			var seen = main.wildlife.by_id(clip_flock[int(act[3])].id)
			main.controls.cooldown = 0.0
			# Not slowed on the way by the bag the shots fill.
			main.character.inventory.heavy = false
			main.host.player.inventory.heavy = false
			main.controls.tap(main.controls.active, main.view.screen_of(seen.pos + Vector3(0.0, 0.5, 0.0)))
		"call":
			var seen = main.wildlife.by_id(clip_flock[int(act[3])].id)
			main.sound.voices._gap = 0.0
			main.sound.voices._call(seen, AiRules.SPECIES[seen.kind])
		"out":
			var a = clip_flock[int(act[3])]
			if a.coop != null:
				life.let_out(a, yard._way_out(a, main.session.placed.at(a.coop)))
			if act.size() > 4:
				a.stay = _yard_spot(act[4])
				a.target = a.stay
			a.think = 1.5
		"whistle":
			main.hud.make_gesture("whistle")
		"raid":
			_raid(act)
		"draw":
			_draw_figure(act[3], act[4], act[5], act[6] if act.size() > 6 else {})
		"lay":
			var near: Array = main.session.placed.things.filter(func(e: Dictionary) -> bool: return e.item == act[3] \
					and Placed.center(e).distance_to(main.host.player.position) < 6.0)
			if near.is_empty():
				print("no station near: ", act)
			else:
				_lay_one(near[int(act[4][5]) if act[4].size() > 5 else 0], act[4])
	return true


## The flock of the shot put (its `coop`: it sleeps in the coop nearest its place, out of sight till act "out").
func _place_flock(shot: Dictionary) -> void:
	await super(shot)
	var life = main.session.wildlife
	clip_flock = life.animals.duplicate()
	clip_flock.sort_custom(func(a, b) -> bool: return a.id < b.id)
	for n in shot.flock.size():
		var how: Dictionary = shot.flock[n][4] if shot.flock[n].size() > 4 else {}
		if not how.get("coop", false):
			continue
		var a = clip_flock[n]
		var coop := {}
		for e: Dictionary in main.session.placed.nests:
			if main.session.yard.is_coop(e) and (coop.is_empty() \
					or Placed.center(e).distance_to(a.pos) < Placed.center(coop).distance_to(a.pos)):
				coop = e
		if coop.is_empty():
			print("no coop for ", shot.flock[n])
		else:
			life.house(a, coop.cell)
	for k in 5:
		await process_frame


## The place on the ground `off` [x, z] cells off `clip_feet`, in world units.
func _yard_spot(off: Array) -> Vector3:
	var at := (Vector3(clip_feet) + Vector3(0.5 + float(off[0]), 0.0, 0.5 + float(off[1]))) * CELL
	at.y = main.session.wildlife.ground(at.x, at.z)
	return at


## The beast of act `act` ("raid") sent for its animal by the rule of the night's beasts (Yard.call_beast), which takes
## one about there no one sees.
func _raid(act: Array) -> void:
	var life = main.session.wildlife
	var yard = main.session.yard
	var prey = clip_flock[int(act[3])]
	var kind := str(act[4])
	clip_beast = life._add(kind, _yard_spot(act[5]), 0)
	clip_beast.near = false
	yard.wildlife = life
	# (Any night but the one the world was opened in; every night one would come.)
	yard._quiet = -5
	var every: float = AiRules.SPECIES[kind].raid_days
	var was: float = life.density
	AiRules.SPECIES[kind].raid_days = 0.0
	life.density = 1.0
	if yard.call_beast(prey) != clip_beast:
		print("no raid: ", act)
	life.density = was
	AiRules.SPECIES[kind].raid_days = every


## The figure of act "draw" laid by the server as the request of a stroke lays it (Plans.draw), by the rule of uneven ground.
func _draw_figure(kind: String, from: Array, to: Array, how: Dictionary) -> void:
	var hp = main.host.player
	var was: Array = hp.hands.duplicate()
	hp.hands = [str(how.get("block", "materials:planks")), ""]
	hp.active = 0
	var n: int = main.session.plans.draw(main.session.actions, hp, kind, clip_feet + Vector3i(from[0], from[1], from[2]),
		clip_feet + Vector3i(to[0], to[1], to[2]), int(how.get("height", 1)), 1, false, int(how.get("form", 0)), true)
	hp.hands = was
	if n == 0:
		print("nothing drawn: ", kind, " ", from, " ", to)
	_before_draw(main.plan_view.finish_blueprint)
