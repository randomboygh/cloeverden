extends RefCounted
## The shots of the themed video «Fights and hunting» of 2026-12-28 (PRs #1909-#1984): tools/promo/make_weekly.py renders
## them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly video»). Each clip is
## played by a function here (`film`, tools/shot/film.gd): the player goes by the stick, the beasts by the game's own rules
## of a fight, set on the player on a frame of the clip.

const Film := preload("res://tools/shot/film.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const FightFx := preload("res://src/client/view/effects/fight_fx.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## What every scene has: no interface, the land settled first, close up (×7 on 9:16), high-quality shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"touch": true, "warm": true, "clear_glass": true, "beasts": [], "bag": true, "close_bag": true, "settings": {"pixel_scale": 4}}

static var SHOTS := {
	"fi-dash": {"film": _dash, "film_lead": 40,
		"time": 0.43, "season": 1, "season_part": 0.4, "weather": "clear", "at": [334, -1541],
		"clear_trees": [-13, -5, 13, 24], "clear_leaves": true, "mow": [-13, -7, 13, 12],
		"looks": {"build": "normal", "skin": 4, "hair": "ponytail", "hair_colour": 5, "eyes": 3},
		"wear": [["tools:bandana", "plants:dye_red"], ["tools:linen_shirt", "plants:dye_blue"], ["tools:linen_trousers", "plants:dye_brown"], "tools:high_boots"],
		"hands": {"tool": "", "facing": "e", "stay": true}, "frames_every": 168}.merged(CLIP),
	"fi-shield": {"film": _shield, "film_lead": 40,
		"time": 0.62, "season": 2, "weather": "clear", "at": [-1259, -362],
		"clear_trees": [-13, -9, 14, 26], "clear_leaves": true, "mow": [-13, -8, 13, 12],
		"looks": {"build": "stocky", "skin": 5, "hair": "braids", "hair_colour": 1, "eyes": 1, "face": "beard"},
		"wear": [["tools:linen_shirt", "plants:dye_blue"], ["tools:kilt", "plants:dye_red"], "tools:sandals"],
		"hands": {"tool": "tools:iron_spear", "other": "tools:iron_shield", "facing": "e", "stay": true}, "frames_every": 156}.merged(CLIP),
	"fi-arrow": {"film": _arrow, "film_lead": 40, "track": 0.001, "aside": [4.4, -0.3],
		"time": 0.95, "moon": 0.45, "season": 1, "weather": "clear", "at": [745, -470],
		"clear_trees": [-9, -6, 17, 24], "clear_leaves": true, "mow": [-9, -8, 18, 12],
		"looks": {"build": "normal", "skin": 5, "hair": "short", "hair_colour": 4, "eyes": 3, "face": "stubble"},
		"wear": ["tools:leather_hat", ["animals:wool_sweater", "plants:dye_green"], "tools:leather_trousers", "tools:high_boots"],
		"put": [["core:campfire", [8.0, -3.0], {"fuel": 2300.0}], ["core:campfire", [9.0, 3.0], {"fuel": 2300.0}],
			["tools:tent", [10.5, -5.0]], ["tools:hide_tent", [11.5, 0.0]]],
		"hands": {"tool": "tools:composite_bow", "other": "tools:fire_arrow", "facing": "e", "stay": true}, "frames_every": 168}.merged(CLIP),
	"fi-pit": {"film": _pit, "film_lead": 40,
		"time": 0.45, "season": 2, "season_part": 0.35, "weather": "clear", "at": [262, -620],
		"clear_trees": [-14, -5, 16, 22], "clear_leaves": true, "mow": [-14, -8, 18, 12],
		"looks": {"build": "thin", "skin": 3, "hair": "curls", "hair_colour": 3, "eyes": 2, "on_face": "glasses"},
		"wear": [["tools:linen_shirt", "plants:dye_teal"], "tools:leather_vest", ["tools:linen_trousers", "plants:dye_blue"], "tools:moccasins"],
		"hands": {"tool": "", "facing": "w", "stay": true}, "frames_every": 132}.merged(CLIP),
	"fi-pack": {"film": _pack, "film_lead": 60,
		"time": 0.95, "moon": 0.75, "season": 3, "snow": 1.0, "weather": "clear", "at": [2656, 1553], "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"clear_trees": [-26, -9, 16, 26], "clear_leaves": true, "mow": [-26, -12, 16, 16],
		"looks": {"build": "normal", "skin": 4, "hair": "bun", "hair_colour": 6, "eyes": 0, "face": "freckles"},
		"wear": [["animals:wool_hat", "plants:dye_red"], ["animals:wool_sweater", "plants:dye_red"], "tools:leather_trousers", "animals:felt_boots"],
		"pave": [["core:stone", -14, 0, -12, 2]], "put": [["core:campfire", [-13.0, 1.0], {"fuel": 9000.0, "lit": true}]],
		"hands": {"tool": "", "facing": "e", "stay": true}, "frames_every": 216}.merged(CLIP),
	"fi-last": {"film": _last, "film_lead": 40,
		"time": 0.41, "season": 1, "season_part": 0.2, "weather": "clear", "at": [3244, -764],
		"clear_trees": [-9, -4, 34, 22], "clear_leaves": true, "mow": [-9, -9, 32, 12],
		"looks": {"build": "normal", "skin": 6, "hair": "buzz", "hair_colour": 0, "eyes": 1, "face": "moustache"},
		"wear": ["tools:straw_hat", ["tools:linen_shirt", "plants:dye_violet"], "tools:leather_trousers", "tools:high_boots"],
		"hands": {"tool": "tools:composite_bow", "other": "tools:arrow", "facing": "e", "stay": true}, "frames_every": 204}.merged(CLIP),
}


# --- What the clips are made of ------------------------------------------------------------

## The stage of every clip: nobody about, a light bag, strength and health whole, the effects of a fight at their
## brightest. `zooms`: the camera backs off and nears as the game does it; else the pixels keep their size.
static func _stage(f: Film, zooms := false) -> void:
	f.no_toasts()
	var main = f.main
	var life = main.session.wildlife
	for a in life.animals.duplicate():
		life._remove(a)
	life.density = 0.0
	for who in [main.host.player, main.character]:
		who.inventory.heavy = false
		who.vitals.health = who.vitals.most
		who.vitals.stamina = 100.0
	main.fight_fx.set_strength(FightFx.BRIGHT)
	if not zooms:
		main.fight_fx.look = FightFx.LOOKS[FightFx.BRIGHT].merged({"wary": 1.0, "wary_dark": 0.0, "draw_zoom": 1.0, "draw_dark": 0.0}, true)
	f.memo.plan = []


## A beast `x`, `z` cells off where the player stood at first, standing till it is told; `lead` the one its pack follows.
static func _beast(f: Film, kind: String, x: float, z: float, lead = null):
	var life = f.main.session.wildlife
	var p: Vector3 = f.home + Vector3(x, 0.0, z) * CELL
	p.y = life.ground(p.x, p.z)
	var a = life._add(kind, p, 0)
	a.lead = lead
	if lead != null:
		a.spot = Vector3(p.x - lead.pos.x, 0.0, p.z - lead.pos.z)
	a.hunger = 0.1
	a.thirst = 0.0
	a.idle = 9.0
	a.think = 100.0
	a.state = "wander"
	a.facing = -signf(x)
	return a


## Whether beast `a` came into `state` since the last frame.
static func _became(f: Film, a, state: String) -> bool:
	var key := "was%d" % a.id
	var was: String = f.memo.get(key, "")
	f.memo[key] = a.state
	return a.state == state and was != state


## Pushes the stick twice along `way`: a dash, run on for `on` frames.
static func _push_twice(f: Film, way: Vector2, on: int) -> void:
	f.memo.plan = [way, way, way, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	for i in on + 2:
		f.memo.plan.append(way)


## The stick goes as planned (`_push_twice`), else as `way`.
static func _go(f: Film, way := Vector2.ZERO) -> void:
	f.stick(f.memo.plan.pop_front() if not f.memo.plan.is_empty() else way)


## The way across the line from beast `a` to the player, on the side nearer to `side`.
static func _across(f: Film, a, side: Vector2) -> Vector2:
	var off: Vector3 = f.main.player.position - a.pos
	var way := Vector2(-off.z, off.x).normalized()
	return way if way.dot(side) >= 0.0 else -way


## Where the player is, cells off where they stood at first.
static func _at(f: Film) -> Vector2:
	return Vector2(f.main.player.position.x - f.home.x, f.main.player.position.z - f.home.z) / CELL


# --- The dash --------------------------------------------------------------------------------

## A boar paws the ground and rushes, twice; each time she is out of its way by a dash.
static func _dash(f: Film, i: int) -> void:
	var main = f.main
	var life = main.session.wildlife
	if f.first:
		_stage(f)
		f.memo.a = _beast(f, "animals:boar", 7.6, 0.3)
		f.memo.rounds = 0
	var a = f.memo.a
	if i == -10:
		life._go_for(a, main.host.player, false)
		a.think = 0.0
	if i > -10:
		a.rage = 9.0
	if _became(f, a, "rush"):
		f.memo.rounds += 1
	if a.state == "windup" and a.bite < 0.21 and f.memo.get("dashed", -1) != f.memo.rounds:
		f.memo.dashed = f.memo.rounds
		_push_twice(f, _across(f, a, Vector2(0.0, 1.0) if f.memo.rounds == 0 else Vector2(1.0, 0.0)), 2)
	_go(f)


# --- The shield ------------------------------------------------------------------------------

## A lion goes round him and leaps; the shield up before him takes the blow, twice.
static func _shield(f: Film, i: int) -> void:
	var main = f.main
	if f.first:
		_stage(f)
		f.memo.a = _beast(f, "animals:lion", 7.5, 0.5)
	var a = f.memo.a
	if i == -14:
		main.session.wildlife._go_for(a, main.host.player, false)
		a.think = 0.0
		f.memo.leaps = 0
	if i > -14 and f.memo.leaps < 2:
		a.rage = 9.0
	# It leaps from where the shield is seen best, a little behind him so that it does not hide him: first from the
	# west, then, back the other way round, from the east.
	var off: Vector3 = a.pos - main.player.position
	if a.state == "circle":
		var side := -1.0 if f.memo.leaps == 0 else 1.0
		a.spin = side
		a.bite_wait = 0.0 if off.x * side > absf(off.z) * 2.7 and off.z < 0.0 and i > 8 else 0.5
	if _became(f, a, "bite"):
		f.memo.leaps += 1
		if f.memo.leaps == 2:
			f.memo.off = i + 6
	if i == f.memo.get("off", -1000):
		# It has had enough: off it runs, as a pack does without its lead (WildlifePack._rout).
		main.session.wildlife._calm_down(a)
		a.hurt = 8.0
		a.hurt_from = main.player.position
		a.think = 0.0
	if i == 6:
		main.controls.shield.hold(true)
	_go(f)


# --- The fire arrows -------------------------------------------------------------------------

## A dark camp with two cold fires: a burning arrow into each, and it is light.
static func _arrow(f: Film, i: int) -> void:
	var main = f.main
	var aim = main.controls.aim
	if f.first:
		_stage(f)
		f.memo.fires = []
		for e: Dictionary in main.session.placed.things:
			if main.session.placed.is_fire(e) and main.session.placed.center(e).distance_to(f.home) < 9.0:
				main.session.placed.put_out(e)
				f.memo.fires.append(main.session.placed.center(e))
		main.host.player.inventory.add("tools:fire_arrow", 6)
		main.host.player.inventory.changed.emit()
	for k in f.memo.fires.size():
		var from: int = [6, 78][k]
		if i == from:
			aim.pinned = 0.0
			aim.begin(aim.ACTION, f.memo.fires[k])
			aim.target = {}
			aim._point = f.memo.fires[k] + Vector3(0.0, 0.2, 0.0)
		if i > from and i < from + 34:
			aim.pinned = clampf((i - from) / 29.0, 0.0, 1.0)
		if i == from + 34:
			aim.pinned = -1.0
			aim.release()
	_go(f)


# --- The pit ---------------------------------------------------------------------------------

## The way of the runner over the cover: from the bear's side to the other.
const PIT := Vector2i(-2, -1)

## A bear after him, he runs over a covered pit: it bears a man, not a bear.
static func _pit(f: Film, i: int) -> void:
	var main = f.main
	var life = main.session.wildlife
	if f.first:
		_stage(f)
		var c := Vector3i(floori(f.home.x / CELL) + PIT.x, 0, floori(f.home.z / CELL) + PIT.y)
		c.y = main.world.surface_y(c.x + 1, c.z + 1) - 1
		for x in 3:
			for z in 3:
				for y in 2:
					main.session.world.set_cell(c.x + x, c.y - y, c.z + z, Mat.AIR)
				main.chunks.on_cell_changed(c + Vector3i(x, 0, z))
		main.session.placed.put("tools:pit_cover", c, {"by": main.host.player.get("id")})
		_mesh(f)
		main.host.player.position.x += 5.5 * CELL
		main.player.position.x += 5.5 * CELL
		f.memo.a = _beast(f, "animals:bear", 17.5, 0.4)
	var a = f.memo.a
	if i == -4:
		life._go_for(a, main.host.player, false)
		a.think = 0.0
	if i > -4 and a.trap == null:
		a.rage = 9.0
	_became(f, a, "")
	# Off as it comes near, over the cover, and round to see it fall.
	var at := _at(f)
	if i > 0 and at.x > -7.5 and not f.memo.has("turn"):
		_go(f, Vector2(-0.8, 0.0) * f.ease_in_out(0.0, 6.0) * clampf((at.x + 8.2) / 1.5, 0.3, 1.0))
	elif a.trap != null and f.memo.get("turn", 0) < 3:
		f.memo.turn = f.memo.get("turn", 0) + 1
		_go(f, Vector2(0.3, 0.05))
	else:
		_go(f)
	if i == 92:
		main.hud.make_gesture("wave")


# --- The pack --------------------------------------------------------------------------------

## A winter night: a hungry pack goes round her, leaps one after another; she runs to a campfire, and they keep off it.
static func _pack(f: Film, i: int) -> void:
	var main = f.main
	var life = main.session.wildlife
	if f.first:
		_stage(f)
		var lead = _beast(f, "animals:wolf", 6.5, -5.0)
		f.memo.herd = [lead, _beast(f, "animals:wolf", 8.0, 1.0, lead), _beast(f, "animals:wolf", 1.0, 7.0, lead), _beast(f, "animals:wolf", -5.0, -6.0, lead)]
		f.memo.leaps = 0
	var herd: Array = f.memo.herd
	if i == -50:
		for w in herd:
			w.hunger = 0.95
			w.think = 0.0
			w.idle = 0.0
		life._daylight = 0.0
		life._set_upon(herd[0], AiRules.SPECIES["animals:wolf"], main.host.player)
		for w in herd:
			w.idle = 0.0
			w.stalk = 4.0
	for w in herd:
		if i > -50:
			w.hunger = maxf(w.hunger, 0.95)
		if _became(f, w, "windup") and f.memo.leaps < 2:
			f.memo.leaps += 1
			f.memo.dash = [i + 10, w]
	if f.memo.has("dash") and i == f.memo.dash[0]:
		var off: Vector3 = main.player.position - f.memo.dash[1].pos
		_push_twice(f, Vector2(-off.z, off.x).normalized() if off.z > 0.0 else Vector2(off.z, -off.x).normalized(), 2)
	var to := Vector2(-11.2, 1.6) - _at(f)
	if f.memo.leaps >= 2 and i > f.memo.dash[0] + 16 and to.length() > 0.5:
		_go(f, to.normalized() * minf(1.0, to.length() * 0.6))
	else:
		_go(f)


# --- The last shot ---------------------------------------------------------------------------

## A long shot at a deer in the morning: the camera goes with the arrow, and the last moment goes slowly.
static func _last(f: Film, i: int) -> void:
	var main = f.main
	var aim = main.controls.aim
	if f.first:
		_stage(f, true)
		f.memo.a = _beast(f, "animals:deer", 19.0, -2.0)
		f.memo.a.state = "eat"
		f.memo.a.health = 1
	var a = f.memo.a
	if not a.gone:
		a.think = 100.0
	if i == 16:
		aim.pinned = 0.0
		aim.begin(aim.ACTION, Vector3.INF, main.wildlife.by_id(a.id))
	if i > 16 and i < 62:
		aim.pinned = clampf((i - 16) / 30.0, 0.0, 1.0)
	if i == 62:
		aim.pinned = -1.0
		Dice.reseed(4)
		aim.release()
	# The camera is back with him: he goes to his deer.
	_go(f, Vector2(0.55, -0.03) * f.ease_in_out(118.0, 134.0) * (1.0 - f.ease_in_out(186.0, 200.0)))


## The land built anew at once after cells of it changed.
static func _mesh(f: Film) -> void:
	var chunks = f.main.chunks
	chunks.build_around()
	for key: Vector2i in chunks.dirty_chunks.keys():
		chunks.build_chunk(key)
	while not chunks.paint_queue.is_empty():
		chunks._paint(chunks._next_paint())
