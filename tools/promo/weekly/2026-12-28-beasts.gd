extends RefCounted
## The shots of the themed video «Wild animals» of 2026-12-28 (PRs #1815-#1995): tools/promo/make_weekly.py renders them
## through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly video»). Each clip is played by a
## function here (`film`, tools/shot/film.gd): the player goes by the stick, the beasts by the game's own rules of their day.

const Film := preload("res://tools/shot/film.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## What every scene has: no interface, the land settled first, close up (×7 on 9:16), high-quality shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"touch": true, "warm": true, "clear_glass": true, "beasts": [], "bag": true, "close_bag": true, "settings": {"pixel_scale": 4}}

static var SHOTS := {
	"be-savanna": {"film": _savanna, "film_lead": 40, "track": 0.001, "aside": [0.0, -3.0],
		"time": 0.7, "season": 1, "weather": "clear", "at": [-4944, -2436],
		"clear_trees": [-13, -9, 14, 26], "clear_leaves": true, "mow": [-13, -20, 14, 14],
		"looks": {"build": "thin", "skin": 3, "hair": "curls", "hair_colour": 0, "eyes": 2, "on_face": "glasses"},
		"wear": [["tools:bandana", "plants:dye_violet"], ["tools:linen_shirt", "plants:dye_red"], ["tools:linen_trousers", "plants:dye_blue"], "tools:high_boots"],
		"hands": {"tool": "", "other": "", "facing": "e", "stay": true}, "frames_every": 132}.merged(CLIP),
	"be-den": {"film": _den, "film_lead": 40, "track": 0.001, "aside": [0.5, -4.0],
		"time": 0.34, "season": 0, "season_part": 0.6, "weather": "clear", "at": [1085, -84],
		"clear_trees": [-11, -13, 12, 26], "clear_leaves": true, "mow": [-12, -16, 13, 14],
		"looks": {"build": "normal", "skin": 3, "hair": "braids", "hair_colour": 5, "eyes": 3, "face": "freckles"},
		"wear": [["tools:bandana", "plants:dye_red"], ["tools:linen_shirt", "plants:dye_blue"], ["tools:linen_trousers", "plants:dye_brown"], "tools:high_boots"],
		"hands": {"tool": "", "other": "", "facing": "n", "stay": true}, "frames_every": 168}.merged(CLIP),
	"be-desert": {"film": _desert, "film_lead": 40, "track": 0.001, "aside": [0.0, -3.0],
		"time": 0.71, "season": 1, "weather": "clear", "at": [-4420, -2668],
		"looks": {"build": "normal", "skin": 4, "hair": "long", "hair_colour": 2, "eyes": 4},
		"wear": [["tools:hood", "plants:dye_white"], ["tools:linen_shirt", "plants:dye_violet"], ["tools:linen_trousers", "plants:dye_white"], "tools:sandals"],
		"hands": {"tool": "", "other": "", "facing": "e", "stay": true}, "frames_every": 156}.merged(CLIP),
	"be-croc": {"film": _croc, "film_lead": 40, "track": 0.001, "aside": [2.0, -1.0],
		"time": 0.45, "season": 1, "weather": "clear", "at": [-192, -2066], "clear_trees": [-13, -8, 0, 12], "clear_leaves": true, "mow": [-13, -8, 0, 12],
		"looks": {"build": "stocky", "skin": 4, "hair": "ponytail", "hair_colour": 6, "eyes": 0, "face": "stubble"},
		"wear": ["tools:leather_hat", ["tools:linen_shirt", "plants:dye_yellow"], ["tools:linen_trousers", "plants:dye_green"], "tools:high_boots"],
		"hands": {"tool": "", "other": "", "facing": "e", "stay": true}, "frames_every": 144}.merged(CLIP),
	"be-water": {"film": _water, "film_lead": 40, "track": 0.001, "aside": [-6.8, -9.5],
		"time": 0.36, "season": 1, "weather": "clear", "at": [33, -1078], "clear_trees": [-18, 1, 34, 36], "clear_leaves": true, "mow": [-14, 1, 16, 17],
		"looks": {"build": "stocky", "skin": 5, "hair": "short", "hair_colour": 1, "eyes": 1, "face": "beard"},
		"wear": ["tools:straw_hat", ["tools:linen_shirt", "plants:dye_red"], ["tools:linen_trousers", "plants:dye_blue"], "tools:moccasins"],
		"hands": {"tool": "", "other": "", "facing": "n", "stay": true}, "frames_every": 168}.merged(CLIP),
	"be-geese": {"film": _geese, "no_marks": true, "film_lead": 64, "track": 0.001, "aside": [4.0, -5.0],
		"time": 0.42, "season": 2, "season_part": 0.4, "weather": "clear", "at": [1150, -492],
		"looks": {"build": "thin", "skin": 2, "hair": "bun", "hair_colour": 7, "eyes": 5, "face": "blush"},
		"wear": [["animals:wool_hat", "plants:dye_yellow"], ["animals:wool_sweater", "plants:dye_red"], "tools:leather_trousers", "tools:high_boots"],
		"hands": {"tool": "", "other": "", "facing": "n", "stay": true}, "frames_every": 192}.merged(CLIP),
}


# --- What the clips are made of ------------------------------------------------------------

## The stage of every clip: no beasts but its own, a light bag, strength and health whole.
static func _stage(f: Film) -> void:
	f.no_toasts()
	var main = f.main
	var life = main.session.wildlife
	for a in life.animals.duplicate():
		life._remove(a)
	life.density = 0.0
	# The same luck in every take.
	life.rng.seed = 7
	seed(7)
	main.clock.springs = maxi(main.clock.springs, 1)
	for who in [main.host.player, main.character]:
		who.inventory.heavy = false
		who.vitals.health = who.vitals.most
		who.vitals.stamina = 100.0


## A beast `x`, `z` cells off where the player stood at first, neither hungry nor thirsty; `lead` the one its herd follows.
static func _beast(f: Film, kind: String, x: float, z: float, lead = null, look := 0):
	var life = f.main.session.wildlife
	var p: Vector3 = f.home + Vector3(x, 0.0, z) * CELL
	p.y = life._floor(AiRules.SPECIES[kind], p.x, p.z)
	return _fed(f, life._add(kind, p, look), lead)


static func _fed(f: Film, a, lead = null):
	a.lead = lead
	if lead != null:
		a.spot = Vector3(a.pos.x - lead.pos.x, 0.0, a.pos.z - lead.pos.z)
	a.home = a.pos
	a.target = a.pos
	a.hunger = 0.1
	a.thirst = 0.0
	a.idle = 0.5 + fmod(a.id * 0.7, 2.6)
	a.state = "wander"
	a.littered = f.main.clock.springs
	a.facing = -1.0 if a.id % 2 == 0 else 1.0
	return a


## A young one of `dam`.
static func _young(f: Film, dam, kind: String, x: float, z: float):
	var life = f.main.session.wildlife
	var c = life.bear(dam, kind)
	c.pos = f.home + Vector3(x, 0.0, z) * CELL
	c.pos.y = life.ground(c.pos.x, c.pos.z)
	c.target = c.pos
	c.hunger = 0.1
	c.thirst = 0.0
	return c


## A home of the wild `item` laid `x`, `z` cells off the player's first place.
static func _home(f: Film, item: String, x: int, z: int) -> Dictionary:
	var c := Vector3i(floori(f.home.x / CELL) + x, 0, floori(f.home.z / CELL) + z)
	c.y = f.main.world.surface_y(c.x, c.z)
	# Luck that turns its mouth to the viewer.
	var dice: RandomNumberGenerator = f.main.session.wildlife._home_dice
	for k in 100:
		dice.seed = k
		if dice.randi() % 4 < 2:
			dice.seed = k
			break
	return f.main.session.wildlife.lay_home(item, c)


## Beast `a` cries out now.
static func _say(f: Film, a) -> void:
	f.main.sound.voices._gap = 0.0
	var seen = f.main.wildlife.by_id(a.id)
	if seen != null:
		f.main.sound.voices._call(seen, AiRules.SPECIES[a.kind])


## Where the player is, cells off where they stood at first.
static func _at(f: Film) -> Vector2:
	return Vector2(f.main.player.position.x - f.home.x, f.main.player.position.z - f.home.z) / CELL


## Where each beast is and what it does, for the staging (`BEASTS=1`).
static func _tell(f: Film, i: int) -> void:
	if i % 12 == 0 and OS.get_environment("BEASTS") != "":
		var out := []
		for a in f.main.session.wildlife.animals:
			out.append("%s %s %.1f,%.1f" % [a.kind.get_slice(":", 1), a.state, (a.pos.x - f.home.x) / CELL, (a.pos.z - f.home.z) / CELL])
		print("AT ", i, " me ", _at(f).snappedf(0.1), " | ", " | ".join(out))


# --- The den ---------------------------------------------------------------------------------

## A spring morning by a wolf den: the pups come out to their mother one after another; she warns whoever comes near,
## then drives them off.
static func _den(f: Film, i: int) -> void:
	var life = f.main.session.wildlife
	if f.first:
		_stage(f)
		f.memo.e = _home(f, "animals:wolf_den", 0, -13)
		AiRules.SPECIES["animals:wolf"].active = "any"
		var she = _beast(f, "animals:wolf", -3.5, -8.0)
		she.den = f.memo.e.cell
		f.memo.she = she
		f.memo.herd = [she]
		for k in 4:
			var pup = _young(f, she, "animals:wolf_pup", 1.5, -12.0)
			life._lie_in(pup, f.memo.e)
			f.memo.herd.append(pup)
	for k in f.memo.herd.size():
		var a = f.memo.herd[k]
		a.hunger = 0.45
		a.woken = 9.0
		# Those in the den sleep till their turn comes.
		if k > 0 and i < [-14, 2, 14, 24][k - 1]:
			a.think = 1.0
		elif k > 0 and a.inside():
			life._come_out(a, f.memo.e)
			a.target = f.home + Vector3([-2.5, 3.0, 4.0, 0.5][k - 1], 0.0, [-9.5, -9.0, -6.5, -8.0][k - 1]) * CELL
	var a = f.memo.she
	if a.state in ["windup", "charge"] and not f.memo.has("met"):
		f.memo.met = i
	if i < f.memo.get("met", 1000):
		f.stick(Vector2(0.03, -0.42) * f.ease_in_out(30.0, 42.0) * (1.0 - f.ease_in_out(68.0, 78.0)))
	else:
		f.stick(Vector2(-0.12, 1.0) * f.ease_in_out(f.memo.met - 1.0, f.memo.met + 6.0))
	_tell(f, i)


# --- The watering place -------------------------------------------------------------------------

## Dusk: the deer come out to the lake one after another and drink.
static func _water(f: Film, i: int) -> void:
	if f.first:
		_stage(f)
		AiRules.SPECIES["animals:deer"].human_wariness = 0.0
		for who in [f.main.host.player, f.main.player]:
			who.position += Vector3(7.0, 0.0, 6.5) * CELL
		f.memo.herd = [_beast(f, "animals:deer", -4.0, 4.0), _beast(f, "animals:deer", -1.0, 7.5, null, 1), _beast(f, "animals:deer", -7.0, 8.5, null, 1),
			_beast(f, "animals:deer", 0.5, 11.0, null, 1)]
		_young(f, f.memo.herd[1], "animals:fawn", -3.5, 9.5)
	# He stands still: they pay him no heed.
	f.main.session.wildlife.people = []
	for k in f.memo.herd.size():
		if i == [-30, -24, -6, 4][k]:
			f.memo.herd[k].thirst = 1.0
			f.memo.herd[k].idle = 0.0
	f.stick(Vector2.ZERO)
	_tell(f, i)


# --- The savanna ----------------------------------------------------------------------------------

## Zebras, gazelles and ostriches graze; a lioness and her pride come out of the grass, and the gazelles run.
static func _savanna(f: Film, i: int) -> void:
	var life = f.main.session.wildlife
	if f.first:
		_stage(f)
		AiRules.SPECIES["animals:lion"].active = "any"
		for k in ["animals:gazelle", "animals:zebra", "animals:ostrich"]:
			AiRules.SPECIES[k].human_wariness = 0.0
		var z = _beast(f, "animals:zebra", 3.0, -13.0)
		for q: Array in [[6.0, -11.0], [0.0, -15.0], [-4.0, -13.0]]:
			_beast(f, "animals:zebra", q[0], q[1], z)
		var g = _beast(f, "animals:gazelle", 1.0, -5.5)
		g.idle = 9.0
		z.idle = 9.0
		for q: Array in [[-6.0, -6.5], [-2.0, -7.0], [-4.0, -3.5], [4.5, -7.0], [5.0, -3.0]]:
			_beast(f, "animals:gazelle", q[0], q[1], g)
		for q: Array in [[4.0, 6.0, 0], [-3.0, 7.0, 1]]:
			_beast(f, "animals:ostrich", q[0], q[1], null, q[2]).idle = 9.0
	life.people = []
	if i == 80:
		var lead = _beast(f, "animals:lion", 11.5, -5.0)
		f.memo.pride = [lead, _beast(f, "animals:lion", 13.0, -2.5, lead, 1), _beast(f, "animals:lion", 13.0, -8.0, lead, 1)]
	if i >= 80:
		for a in f.memo.pride:
			if a.state == "rest":
				a.state = "wander"
			a.hunger = maxf(a.hunger, 0.9)
			a.idle = 0.0
	f.stick(Vector2(0.35, 0.0) * f.ease_in_out(-10.0, 4.0) * (1.0 - f.ease_in_out(78.0, 86.0)))
	_tell(f, i)


# --- The desert -----------------------------------------------------------------------------------

## A caravan of wild camels with a calf in the low sun, fennecs by their burrow.
static func _desert(f: Film, i: int) -> void:
	if f.first:
		_stage(f)
		for k in ["animals:fennec", "animals:camel", "animals:camel_calf"]:
			AiRules.SPECIES[k].human_wariness = 0.0
		f.main.props.yard_marks._look_at = INF  # no hearts of trust over them
		AiRules.SPECIES["animals:fennec"].active = "any"
		var w = f.main.world
		for z in range(-13, 6):
			for x in range(-8, 26):
				var at := Vector3i(floori(f.home.x / CELL) + x, 0, floori(f.home.z / CELL) + z)
				at.y = w.surface_y(at.x, at.z) - 1
				if absi(z + 13) > 2 and not Grass.solid_plant(w, at.x, at.y, at.z).is_empty():
					w.set_turf(at, "")
					f.main.chunks.on_cell_changed(at)
		_mesh(f)
		var c = _beast(f, "animals:camel", 1.0, -6.0)
		_beast(f, "animals:camel", -3.5, -8.5, c)
		_beast(f, "animals:camel", -7.0, -5.5, c)
		_young(f, c, "animals:camel_calf", -2.0, -4.0)
		f.memo.lead = c
		var n = _beast(f, "animals:fennec", 7.0, 4.5)
		n.den = _home(f, "animals:fennec_den", 7, 2).cell
		n.idle = 12.0
		_beast(f, "animals:fennec", 4.0, 5.5, n)
		_beast(f, "animals:fennec", 10.0, 6.0, n)
	for a in f.main.session.wildlife.animals:
		a.woken = 9.0
		a.hunger = 0.45
	# The caravan goes east beside him.
	var lead = f.memo.lead
	lead.state = "wander"
	lead.idle = 0.0
	lead.think = 1.0
	lead.target = lead.pos + Vector3(4.0, 0.0, 0.0)
	f.stick(Vector2(0.26, 0.0) * f.ease_in_out(-10.0, 4.0))
	_tell(f, i)


# --- The swamps -----------------------------------------------------------------------------------

## Two eyes in the water of the mangroves: up to the edge, and the crocodile throws itself out.
static func _croc(f: Film, i: int) -> void:
	var life = f.main.session.wildlife
	if f.first:
		_stage(f)
		var at := _wet(f, 6.0, 0.0, 2)
		f.memo.a = _beast(f, "animals:crocodile", at.x, at.y)
		f.memo.a.facing = -1.0
	var a = f.memo.a
	if a.state in ["windup", "lunge"] and not f.memo.has("off"):
		f.memo.off = i
	if i >= f.memo.get("off", 1000) + 42:
		# It has missed: back into the water it goes.
		if i == f.memo.off + 42:
			life._calm_down(a)
		a.calm = 9.0
		a.state = "wander"
		a.idle = 0.0
		a.target = a.home
		a.think = 1.0
	if i < f.memo.get("off", 1000) + 5:
		f.stick(Vector2(0.4 * f.ease_in_out(0.0, 10.0) * clampf(3.4 - _at(f).x, 0.0, 1.0), 0.0))
	else:
		f.stick(Vector2(-1.0, 0.05) * (1.0 - f.ease_in_out(f.memo.off + 22.0, f.memo.off + 34.0)))
	_tell(f, i)


## The water nearest to `x`, `z` cells off the player, `deep` cells deep at least.
static func _wet(f: Film, x: float, z: float, deep: int) -> Vector2:
	var life = f.main.session.wildlife
	var best := Vector2(x, z)
	var d := INF
	for dz in range(-14, 15):
		for dx in range(-16, 17):
			var p: Vector3 = f.home + Vector3(dx, 0, dz) * CELL
			if life.water_top(p.x, p.z) == -INF or life.water_room(p.x, p.z) / CELL < deep - 0.3:
				continue
			var far := Vector2(dx, dz).distance_to(Vector2(x, z))
			if far < d:
				d = far
				best = Vector2(dx, dz)
	return best


# --- The geese ------------------------------------------------------------------------------------

## A wedge of geese goes over in autumn, comes round and down on the lake.
static func _geese(f: Film, i: int) -> void:
	var life = f.main.session.wildlife
	if f.first:
		_stage(f)
		life.rng.seed = 5
	if i == -56:
		var who = f.main.host.player
		var here := Vector2(who.position.x, who.position.z)
		var flock = life.send_flock(Phenomena.get_record("animals:flight_south").duplicate(true), who, "animals:goose", 9, 1)
		flock.way = Vector2(0.05, 1.0).normalized()
		flock.at = here + Vector2(2.0, 0.0) - flock.way * 20.0
		var p := here + Vector2(2.5, -4.0)
		flock.to = Vector3(p.x, life._floor(AiRules.SPECIES[flock.kind], p.x, p.y), p.y)
		flock.high = life._over_ground(flock) + life.FLOCK_HIGH
		life._step_flock(flock, 0.0)
	if i == 96:
		f.main.hud.make_gesture("wave")
	f.stick(Vector2.ZERO)
	_tell(f, i)


## The land built anew at once after cells of it changed.
static func _mesh(f: Film) -> void:
	var chunks = f.main.chunks
	chunks.build_around()
	for key: Vector2i in chunks.dirty_chunks.keys():
		chunks.build_chunk(key)
	while not chunks.paint_queue.is_empty():
		chunks._paint(chunks._next_paint())
