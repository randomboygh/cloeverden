extends RefCounted
## A tap on what is far (backlog 2м item 7; decision 293, the user's picks 2026-12-25): it always leads there, and what it is
## for is done once the body is near (TapWalk). A tree, a bush, a plant and a thing lying or set down are worked from the
## reach of the hands or of the tool in them; a boat is sat in from beside its hull; water is drunk and filled at from its edge (WaterAim); a wall, a ceiling, the
## bed under water, a deposit and a field's bed with work on it from beside them. Ground is only walked onto, and followed
## while the finger stays down (`follow`). What players built is only walked up to, a second tap takes it down; so is
## everything with a thing in the hand that is used where one stands (food, a block, seeds): a tap near uses it.
## Within NEAR cells a tap is done at once, on the ground too with a shovel, a pickaxe or a hoe that works it.
## A thing (one set down, one lying there, a boat) is walked to as the finger lifts from it; held, its card opens (ThingPress).
## `plan` says all this of a point of the screen and changes nothing, so the pointer's frame and words tell the truth
## (Controls._show_preview, PointerWords); `go` does it. `game` is the Main node.

const Mat := preload("res://src/shared/content/materials.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const TapWalk := preload("res://src/client/input/pilot/tap_walk.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Vessels := preload("res://src/shared/game/placed/vessels.gd")
const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")

const CELL := TapWalk.CELL
## Up to this many cells across the ground a tap is near («в трёх клетках»: the third cell off, wherever in its own cell
## the body stands).
const NEAR := 3.5
## How near (world units) a wall is walked up to before it is drawn on.
const SKETCH_NEAR := 3.0
## How near a wall, a ceiling, a bed the body walks up to them, and how near a thing a tap does nothing with, in cells.
const BESIDE := 2.0
const TOUCH := 1.2
## A tap on far ground walks until this near its top (world units): onto the cell tapped.
const STAND_ON := 0.75
## How often the ground under a finger held on after a tap on far ground is looked at (follow), seconds.
const FOLLOW_EVERY := 0.2
## What a tap that only leads there is called in the hint by the pointer.
const WALK := "[walk_here]"

var game
## A press on far ground held on, {} for none: {"button": the mouse's, "pos": the finger, "cell": the ground walked to,
## "clock": seconds till the next look}.
var follow := {}


func _init(g) -> void:
	game = g


## What a tap at screen point `pos` with the hand in use walks to, nothing within the hands' reach there for it to do
## (Gathering.idle); {} when it is done where the body stands (or it cannot walk now, MarkerWalk.can_walk): {"at": the goal (world units), "cell": the cell framed, "top": round its top alone,
## "word": [what the tap does once there, whether it can be done, the name of the thing there ("" for a cell)],
## "then": that work (not valid for none)}, how near the walk goes: within "reach" (world units) of the goal ("onto":
## ground, followed under the finger), or till "near" says so of the feet's place, "able" telling whether the work can be
## done from where there is no way that near; and "thing" when the tap is meant for a thing (Gathering.target_at), not a bush.
func plan(pos: Vector2) -> Dictionary:
	var c = game.controls
	if not c.tap_walk.on() or not c.tap_walk.can_walk() or game.actions == null:
		return {}
	var use: String = c.use_of()
	var works := use in ["tool", "hand"]
	var hit: Dictionary = c.pick_work(pos, false, true)
	var thing: Dictionary = game.gathering.target_at(pos, TapWalk.MOST * CELL)
	if not thing.is_empty():
		return _to_thing(thing, works, hit, pos)
	if use in ["rope", "zip"]:
		return {}
	if c.ink_held() > 0:
		# With chalk in the hand a wall or a floor of stone is drawn on: walked up to first.
		var wall: Dictionary = c.pick(pos)
		if not wall.is_empty() and c.sketches(wall.cell, wall.normal):
			return _within(_mid(wall.cell), SKETCH_NEAR, wall.cell, c.sketch.bind(wall.cell, wall.normal), ["[sketch_draw]", true, ""])
	if use == "set":
		var aimed: Variant = c.set_aim(pos)
		if aimed == null or Placed.in_reach(game.character, aimed):
			return {}
		return _within(_mid(aimed), Tools.PLACE_REACH * CELL, aimed, c.set_at.bind(aimed), [c.use_word(), true, ""])
	var water: Dictionary = c.water_aim.at(pos)
	if not water.is_empty():
		if c.water_aim.reached(water.cell):
			return {}
		return _up_to(_mid(water.cell), water.seen, c.water_aim.near.bind(water.cell),
			[c.words.water_word(_mid(water.cell) + Vector3(0.0, 0.5 * CELL, 0.0)), true, ""],
			c.work_again.bind(c.active, water.cell), c.water_aim.reached.bind(water.cell), true)
	return {} if hit.is_empty() else _to_cell(hit, works)


## Walks to what is far under screen point `pos` for what a tap there does with the hand in use (plan). False when the tap is
## done where the body stands. Ground held on after the tap (`button` still down) is followed; a thing pressed waits for the
## lift (ThingPress, `lifted`).
func go(pos: Vector2, button := MOUSE_BUTTON_LEFT, lifted := false) -> bool:
	var to := plan(pos)
	if to.is_empty():
		return false
	var held := not lifted and Input.is_mouse_button_pressed(button)
	if held and to.has("thing"):
		var c = game.controls
		c.press.begin(to.thing, button, pos, Callable(), TapWalk.MOST * CELL)
		return true
	_set_out(to)
	if held and to.has("onto"):
		follow = {"button": button, "pos": pos, "cell": to.cell, "clock": FOLLOW_EVERY}
	return true


## Does `work` at `thing` (Gathering.target_at): at once with the hands at it, else walked up to it first.
func do_at(thing: Dictionary, work: Callable) -> void:
	var to := _up_to_thing(thing, work, [WALK, true, ""])
	if to.is_empty():
		work.call()
	else:
		_set_out(to)


## Sets out on the walk `to` (plan).
func _set_out(to: Dictionary) -> void:
	var walk = game.controls.tap_walk
	var then: Callable = to.then if to.then.is_valid() else _stood
	if to.has("near"):
		walk.walk_up(to.at, to.cell, to.near, then, _as_near.bind(to), to.top)
	else:
		walk.start(to.at, to.reach, to.cell, then)


## The thing `thing` (Gathering.target_at) at screen point `pos`, cell `hit` under the finger there: walked to and tapped
## again once in the hands' reach. With one a tap does nothing with (a lamp, a fence, an empty cup), or a bush with a thing in
## the hand that does not gather (`works` false), the ground beside it under the finger is walked onto; with the finger on the
## thing itself, or no ground there, it is walked up to.
func _to_thing(thing: Dictionary, works: bool, hit: Dictionary, pos: Vector2) -> Dictionary:
	var c = game.controls
	var at: Vector3 = thing.at
	var act: Array = game.gathering.act_of(thing)
	var out := {}
	if act[1] != "" and act[2] and (works or not thing.has("bush") or c.tool_record().tool in ["hand", "sword"]):
		out = _up_to_thing(thing, c.tap_again.bind(c.active, at), [act[1], true, act[0]])
	else:
		if not hit.is_empty() and not game.gathering.is_on(thing, pos):
			var onto := _to_cell(hit, false)
			if onto.has("onto"):
				return onto
		var cell := Vector3i((at / CELL).floor())
		if _flat(cell) > NEAR:
			out = _up_to(at, cell, _beside.bind(at, TOUCH), [WALK, true, act[0]])
	if not out.is_empty() and not thing.has("bush"):
		out.thing = thing
	return out


## The walk (plan) to `thing` till the hands reach it, there to do `then`, called `word`; {} when they do already. To a boat
## it goes up to its hull, or as near as the shore goes when that is a step off it.
func _up_to_thing(thing: Dictionary, then: Callable, word: Array) -> Dictionary:
	var cell := Vector3i((thing.at / CELL).floor())
	if not thing.has("vessel"):
		return {} if _reached(thing) else _within(thing.at, _reach_of(thing), cell, then, word)
	var v: Dictionary = game.boats.vessels[thing.vessel]
	var in_step := func() -> bool: return WorldActions.in_step(v, game.player.position)
	return {} if in_step.call() else _up_to(thing.at, cell, _by_hull.bind(v), word, then, in_step)


## Cell `hit` (Controls.pick_work) under the finger: see the top of this file. `works`: the hand in use works the cells
## tapped (a tool, the bare hand), else what it holds is used where one stands.
func _to_cell(hit: Dictionary, works: bool) -> Dictionary:
	var c = game.controls
	var actions = game.actions
	var cell: Vector3i = hit.cell
	var t: Dictionary = c.tool_record()
	var tree: Variant = actions.tree_of(cell)
	var ground := tree == null and _is_ground(cell, hit.normal)
	if works and not ground and _aims(t):
		return {}
	var word := [WALK, true, ""]
	if works:
		var found: Array = c.auto_tool.finds(cell, hit.normal, true)
		if not found.is_empty():
			t = Tools.of(found[1])
		word = c.words.tap_word(cell, hit.normal, true) + [""]
	var then: Callable = c.work_again.bind(c.active, cell, hit.normal) if works else Callable()
	if tree != null:
		var trunk: Vector3i = actions.trunk_cell(game.character, tree)
		if works and word[1]:
			# Chopped and shaken from by its trunk (WorldActions.worked_cell); the axe strikes the trunk itself.
			var goal := trunk if Tools.can_chop(t) else cell
			return _within(_mid(actions.worked_cell(game.character, cell, t)), t.reach * CELL, goal, c.work_again.bind(c.active, goal, hit.normal), word)
		return {} if _flat(trunk) <= NEAR else _up_to(_mid(trunk), trunk, _beside.bind(_mid(trunk), BESIDE), word, then, _able.bind(trunk, t.reach))
	if works and Tools.mows(t) and actions.can_mow(cell, t) and (t.tool == "scythe" or actions.picking(cell) != ""):
		return _within(_mid(cell), t.reach * CELL, cell, then, word)
	var near: bool = _flat(cell) <= NEAR and (not works or _able(cell, t.reach))
	if near and (not works or not ground):
		return {}
	if not ground and works and (not game.world.is_natural(cell.x, cell.y, cell.z) or not word[1] and t.tool == "sword"):
		# A wall players built is not taken down by a tap that leads there.
		word = [WALK, true, ""]
		then = Callable()
	var beside := _up_to(_mid(cell), hit.get("seen", cell), _by_cell.bind(cell, t.reach), word, then, _able.bind(cell, t.reach), hit.has("seen"))
	if not ground:
		return beside
	if works:
		var farm: String = actions.farm_kind(t, cell)
		var lies: bool = word[1] and actions.deposit_at(cell) != ""
		if near and (farm != "" or lies or word[1] and c.tool_record().tool in ["shovel", "pickaxe"] and _earth(cell)):
			return {}
		if not near and (not farm in ["", "till"] or lies):
			return beside
	var top := (Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * CELL
	if not c.tap_walk.worth(top, STAND_ON):
		return {}
	if not c.tap_walk.room_on(cell):
		return _up_to(top, cell, _beside.bind(top, TOUCH), [WALK, true, ""])
	return {"at": top, "cell": cell, "top": false, "word": [WALK, true, ""], "then": Callable(), "reach": STAND_ON, "onto": true}


## A walk to within `reach` (world units) of `at`, {} when it is that near already, or farther than one walks for a tap.
func _within(at: Vector3, reach: float, cell: Vector3i, then: Callable, word: Array) -> Dictionary:
	var walk = game.controls.tap_walk
	if not walk.worth(at, reach):
		return {}
	return {"at": at, "cell": cell, "top": false, "word": word, "reach": reach, "then": then}


## A walk up to `at` till `near` says of the feet's place that it is near enough, {} when it is already, or it is farther
## than one walks for a tap; the rest as in plan.
func _up_to(at: Vector3, cell: Vector3i, near: Callable, word: Array, then := Callable(), able := Callable(), top := false) -> Dictionary:
	var walk = game.controls.tap_walk
	if not walk.worth(at) or near.call(game.player.position):
		return {}
	return {"at": at, "cell": cell, "top": top, "word": word, "then": then, "near": near, "able": able}


## The walk `to` (plan) came as near as it can, not near enough: its work is done from there when the tool reaches so far
## (a wall over a river), else there is no way.
func _as_near(to: Dictionary) -> void:
	if not to.then.is_valid():
		return
	if to.able.call():
		to.then.call()
	else:
		game.hud.toast("[cant_get_there]")


static func _stood() -> void:
	pass


## Follows the ground under a finger held on after a tap on far ground (the user's ask 2026-12-21): every FOLLOW_EVERY it is
## the walk's goal anew, a column one can stand on; under the feet the body stops. Let go (the walk goes on to where the
## finger was last), a second finger, the stick, a jump or a mode ends it (Controls.update).
func update(delta: float) -> void:
	if follow.is_empty():
		return
	var c = game.controls
	if not c.held_on_world(follow.button) or not c.tap_walk.on():
		follow = {}
		return
	follow.clock -= delta
	if follow.clock > 0.0:
		return
	follow.clock = FOLLOW_EVERY
	var hit: Dictionary = c.pick(follow.pos)
	if hit.is_empty() or hit.cell == follow.cell:
		return
	var cell: Vector3i = hit.cell
	if game.world.get_cell(cell.x, cell.y + 1, cell.z) != Mat.AIR:
		return
	follow.cell = cell
	var top := (Vector3(cell) + Vector3(0.5, 1.0, 0.5)) * CELL
	if c.tap_walk.worth(top, STAND_ON):
		c.tap_walk.start(top, STAND_ON, cell, _stood, true)
	else:
		c.tap_walk.stop()


## Whether tool `t` in the hand in use goes for what is under the finger from where one stands, however far: a net, a cast net, a
## leister, a rod, an ice pick, a weapon that shoots.
func _aims(t: Dictionary) -> bool:
	var who = game.character
	return Tools.can_fish(t) or Tools.casts_net(t) or Tools.cuts_ice(t) or Tools.shoots(Tools.weapon(who.held())) or game.actions.nets(who) \
		or game.actions.leisters(who)


## Whether `cell` met on face `normal` is ground one goes onto: its top, or the side of a step one cell high, the open air
## over it.
func _is_ground(cell: Vector3i, normal: Vector3i) -> bool:
	if normal == Vector3i.DOWN or game.world.get_cell(cell.x, cell.y + 1, cell.z) != Mat.AIR:
		return false
	var foot := cell + normal + Vector3i.DOWN
	return normal == Vector3i.UP or game.world.get_cell(foot.x, foot.y, foot.z) != Mat.AIR


## Whether `cell` is ground a shovel is meant for: of the land, or loose earth players filled a pit with; not a floor, a
## road or a field's bed.
func _earth(cell: Vector3i) -> bool:
	var m: int = game.world.get_cell(cell.x, cell.y, cell.z)
	return (game.world.is_natural(cell.x, cell.y, cell.z) or Mat.can_slope(m)) and not Mat.is_laid(m) and not Mat.is_bed(m)


## Whether the feet at world point `p` are beside `at` (world units): within `most` cells of it across the ground.
func _beside(p: Vector3, at: Vector3, most: float) -> bool:
	return Vector2(p.x - at.x, p.z - at.z).length() <= most * CELL


## Whether a tool of reach `reach` (cells) works `cell` from where the body stands.
func _able(cell: Vector3i, reach: int) -> bool:
	return not game.actions.too_far(game.character, cell, reach)


## Whether the feet at world point `p` are beside `cell`, a tool of reach `reach` (cells) working it from there.
func _by_cell(p: Vector3, cell: Vector3i, reach: int) -> bool:
	var at := _mid(cell)
	return _beside(p, at, BESIDE) and at.distance_to(p + Vector3(0.0, 0.5, 0.0)) <= (reach - 0.3) * CELL


## Whether the feet at world point `p` are beside the hull of vessel `v` (Boats.vessels), not on a cliff over it.
func _by_hull(p: Vector3, v: Dictionary) -> bool:
	return Vessels.far_to(v, p) <= BESIDE * CELL and WorldActions.in_step(v, p)


## Whether the hands reach `thing` (Gathering.target_at) where the body stands: the tap acts at once.
func _reached(thing: Dictionary) -> bool:
	return thing.at.distance_to(game.player.position + Vector3(0.0, 0.5, 0.0)) <= _reach_of(thing)


## How far the hands reach for `thing`, in world units, as Gathering.target_at.
func _reach_of(thing: Dictionary) -> float:
	if thing.has("bush"):
		return game.controls.tool_record().reach * CELL
	return float(game.gathering.reach_of(thing.prop) if thing.has("prop") else game.gathering.REACH)


## How far `cell` is from the body across the ground, in cells.
func _flat(cell: Vector3i) -> float:
	var p: Vector3 = game.player.position / CELL
	return Vector2(cell.x + 0.5 - p.x, cell.z + 0.5 - p.z).length()


static func _mid(cell: Vector3i) -> Vector3:
	return (Vector3(cell) + Vector3(0.5, 0.5, 0.5)) * CELL
