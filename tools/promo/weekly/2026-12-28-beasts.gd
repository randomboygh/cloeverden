extends RefCounted
## The shots of the themed video «Wild animals» of 2026-12-28 (PRs #1815-#1995): tools/promo/make_weekly.py renders them
## through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly video»). Each clip is played by a
## function here (`film`, tools/shot/film.gd): the player goes by the stick, the beasts by the game's own rules of their day.

const Film := preload("res://tools/shot/film.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## What every scene has: no interface, the land settled first, close up (×7 on 9:16), high-quality shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"touch": true, "warm": true, "clear_glass": true, "beasts": [], "bag": true, "close_bag": true, "settings": {"pixel_scale": 4}}

static var SHOTS := {
	"be-savanna": {"film": _savanna, "film_lead": 40, "track": 0.001, "aside": [0.0, -3.0],
		"time": 0.7, "season": 1, "weather": "clear", "at": [-4944, -2436],
		"clear_trees": [-13, -20, 30, 26], "clear_leaves": true, "mow": [-13, -20, 30, 14],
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
		"time": 0.45, "season": 1, "weather": "clear", "at": [-192, -2066], "clear_trees": [-13, -20, 5, 16], "clear_leaves": true, "mow": [-13, -20, 5, 16],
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

## The ways of the pups at play, cells off the player's first place: all before the den, none by its walls.
const PUPS := [[Vector2(-1.5, -8.0), Vector2(1.0, -7.8), Vector2(-0.5, -9.0)], [Vector2(3.0, -8.5), Vector2(5.5, -7.5), Vector2(3.5, -7.0)],
	[Vector2(6.5, -10.0), Vector2(7.0, -8.0), Vector2(5.0, -9.5)], [Vector2(3.0, -6.0), Vector2(5.0, -5.5), Vector2(2.5, -6.5)]]

## A spring morning by a wolf den: the pups play before it; their mother warns whoever comes near, then drives them off.
static func _den(f: Film, i: int) -> void:
	var life = f.main.session.wildlife
	if f.first:
		_stage(f)
		f.memo.e = _home(f, "animals:wolf_den", 0, -13)
		AiRules.SPECIES["animals:wolf"].active = "any"
		var she = _beast(f, "animals:wolf", -5.0, -7.5)
		she.den = f.memo.e.cell
		f.memo.she = she
		f.memo.herd = [she]
		for k in 4:
			f.memo.herd.append(_young(f, she, "animals:wolf_pup", PUPS[k][0].x, PUPS[k][0].y))
	for k in f.memo.herd.size():
		var a = f.memo.herd[k]
		a.hunger = 0.45
		a.woken = 9.0
		if k > 0:
			_round(f, a, PUPS[k - 1], 16)
	var a = f.memo.she
	# She lets the visitor look awhile before she warns.
	if i < 50:
		a.state = "wander"
		a.calm = 9.0
		a.think = 1.0
		a.target = a.pos
	elif i == 50:
		a.calm = 0.0
		a.think = 0.0
	if a.state in ["windup", "charge"] and not f.memo.has("met"):
		f.memo.met = i
	if i < f.memo.get("met", 1000):
		f.stick(Vector2(0.03, -0.3) * f.ease_in_out(30.0, 42.0) * (1.0 - f.ease_in_out(68.0, 78.0)))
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
		_no_lilies(f, [-18, -12, 14, 14])
		f.memo.herd = [_beast(f, "animals:deer", -4.5, 4.0), _beast(f, "animals:deer", 0.0, 6.5, null, 1), _beast(f, "animals:deer", -8.0, 7.0, null, 1),
			_beast(f, "animals:deer", 4.0, 7.8, null, 1)]
		f.memo.fawn = _young(f, f.memo.herd[1], "animals:fawn", 2.3, 7.8)
	# He stands still: they pay him no heed.
	f.main.session.wildlife.people = []
	for k in f.memo.herd.size():
		if i < [-30, -24, -6, 4][k]:
			f.memo.herd[k].idle = 9.0
		elif i == [-30, -24, -6, 4][k]:
			f.memo.herd[k].thirst = 1.0
			f.memo.herd[k].idle = 0.0
		# Each drinks at its own place of the bank, a body's length from the next.
		var a = f.memo.herd[k]
		if a.cause == "water" and a.state == "wander":
			var spot := _bank(f, [-4.5, 0.0, -8.3, 4.7][k])
			if a.target == a.pool or a.errand > 0.0 and a.target == a.pos:
				a.target = spot
			a.pool = spot
	# The fawn drinks beside its mother.
	var c = f.memo.fawn
	if i >= -20 and c.state != "drink":
		var spot := _bank(f, 2.2) + Vector3(0.0, 0.0, 1.3) * CELL
		c.state = "wander"
		c.idle = 0.0
		c.think = 1.0
		c.target = spot
		if Vector2(spot.x - c.pos.x, spot.z - c.pos.z).length() < 0.4 * CELL:
			c.state = "drink"
			c.target = c.pos
	if c.state == "drink":
		c.errand = 9.0
	f.stick(Vector2.ZERO)
	_tell(f, i)


## The last dry spot northwards in the column `x` cells off the player's first place.
static func _bank(f: Film, x: float) -> Vector3:
	var life = f.main.session.wildlife
	var at: Vector3 = f.home + Vector3(x, 0.0, 4.0) * CELL
	while at.z > f.home.z - 12.0 * CELL and life._fresh(floori(at.x / CELL), floori(at.z / CELL) - 1) < 0:
		at.z -= CELL
	at.y = life.ground(at.x, at.z)
	return at


# --- The savanna ----------------------------------------------------------------------------------

## The frame the pride sets out on.
const LIONS := 72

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
	# They start well beyond the frame's edge and run in.
	if i == LIONS:
		var lead = _beast(f, "animals:lion", 21.0, -5.5)
		f.memo.pride = [lead, _beast(f, "animals:lion", 23.0, -3.0, lead, 1), _beast(f, "animals:lion", 23.5, -8.5, lead, 1)]
	if i >= LIONS:
		for a in f.memo.pride:
			if a.state == "rest":
				a.state = "wander"
			a.hunger = maxf(a.hunger, 0.9)
			a.idle = 0.0
	f.stick(Vector2(0.2, 0.0) * f.ease_in_out(-10.0, 4.0) * (1.0 - f.ease_in_out(78.0, 86.0)))
	_tell(f, i)


# --- The desert -----------------------------------------------------------------------------------

## The ways of the fennecs, cells off the player's first place: before their burrow and on east of it.
const FENNECS := [[Vector2(3.0, 5.8), Vector2(6.0, 6.8), Vector2(9.5, 6.5), Vector2(12.5, 7.0)],
	[Vector2(8.0, 5.5), Vector2(10.5, 5.0), Vector2(13.0, 5.5), Vector2(15.0, 5.0)],
	[Vector2(0.0, 8.0), Vector2(4.0, 9.0), Vector2(8.0, 9.2), Vector2(11.0, 9.5)]]

## A caravan of wild camels with a calf in the low sun, fennecs by their burrow.
static func _desert(f: Film, i: int) -> void:
	if f.first:
		_stage(f)
		for k in ["animals:fennec", "animals:camel", "animals:camel_calf"]:
			AiRules.SPECIES[k].human_wariness = 0.0
		f.main.props.yard_marks._look_at = INF  # no hearts of trust over them
		AiRules.SPECIES["animals:fennec"].active = "any"
		var w = f.main.world
		for z in range(-13, 13):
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
		_home(f, "animals:fennec_den", 7, 2)
		f.memo.foxes = []
		for way: Array in FENNECS:
			f.memo.foxes.append(_beast(f, "animals:fennec", way[0].x, way[0].y))
	for a in f.main.session.wildlife.animals:
		a.woken = 9.0
		a.hunger = 0.45
	for k in FENNECS.size():
		_round(f, f.memo.foxes[k], FENNECS[k], 26, false)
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
		_low_bank(f)
		var at := _wet(f, 6.0, 0.0, 2)
		f.memo.a = _beast(f, "animals:crocodile", at.x, at.y)
		f.memo.a.facing = -1.0
		f.memo.a.idle = 9.0
	var a = f.memo.a
	if not f.memo.has("off"):
		a.facing = -1.0
	if a.state in ["windup", "lunge"] and not f.memo.has("off"):
		f.memo.off = i
	if f.memo.has("off") and i < f.memo.off + 42:
		# It flies out of the water as it throws itself, its snout over the sand and not in it.
		var out := smoothstep(6.5, 4.2, (a.pos.x - f.home.x) / CELL) * maxf(0.0, f.home.y - a.pos.y)
		for one in [a, f.main.wildlife.by_id(a.id)]:
			if one != null:
				one.lift = out
	if i >= f.memo.get("off", 1000) + 42:
		# It has missed: it lies there a while, then back to the water it goes, and the scene ends before it sinks: half in
		# the water, half over the sand, its tail is drawn inside the bank.
		if i == f.memo.off + 42:
			life._calm_down(a)
		a.calm = 9.0
		a.state = "wander"
		a.idle = 0.0
		a.target = a.pos + Vector3(3.0 if i >= f.memo.off + 66 else 0.0, 0.0, 0.0)
		a.think = 1.0
	if i < f.memo.get("off", 1000) + 5:
		f.stick(Vector2(0.4 * f.ease_in_out(0.0, 10.0) * clampf(3.4 - _at(f).x, 0.0, 1.0), 0.0))
	else:
		f.stick(Vector2(-1.0, 0.05) * (1.0 - f.ease_in_out(f.memo.off + 22.0, f.memo.off + 34.0)))
	_tell(f, i)


## The bank west of the water made flat for the crocodile's whole length and gentle past it: on a steep one the fore half of
## so long a beast is drawn inside the slope.
static func _low_bank(f: Film) -> void:
	var w = f.main.world
	var at := Vector3i(floori(f.home.x / CELL), 0, floori(f.home.z / CELL))
	var low := INF
	for x in range(at.x, at.x + 6):
		if w.surface_y(x, at.z) > 0:
			low = minf(low, w.surface_y(x, at.z))
	for z in range(at.z - 22, at.z + 18):
		for x in range(at.x - 13, at.x + 7):
			var was: int = w.surface_y(x, z)
			var to := int(low) + maxi(0, ceili((at.x - 4 - x) * 0.5))
			if was <= to:
				continue
			var ground: int = w.get_cell(x, was - 1, z)
			for y in range(to, was):
				w.set_cell(x, y, z, Mat.AIR)
			w.set_cell(x, to - 1, z, ground)
			w.set_natural(x, to - 1, z, true)
			# No tall grass over the feet by the player's way.
			if absi(z - at.z) < 4:
				w.set_turf(Vector3i(x, to - 1, z), "")
			f.main.chunks.on_cell_changed(Vector3i(x, to - 1, z))
	_mesh(f)
	for who in [f.main.host.player, f.main.player]:
		who.position.y = w.surface_y(at.x, at.z) * CELL
	f.home.y = f.main.player.position.y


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
		_no_lilies(f, [-14, -28, 22, -4])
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


## Beast `a` goes along the spots `way` (cells off the player's first place) again and again (`again`, else it stays by the last),
## `rest` frames at each.
static func _round(f: Film, a, way: Array, rest: int, again := true) -> void:
	var at: Dictionary = f.memo.get_or_add(a.id, {"k": 0, "stood": a.id * 5 % rest})
	var to: Vector2 = way[at.k]
	var goal: Vector3 = f.home + Vector3(to.x, 0.0, to.y) * CELL
	if Vector2(goal.x - a.pos.x, goal.z - a.pos.z).length() < 0.5 * CELL:
		at.stood += 1
		if at.stood >= rest:
			at.stood = 0
			at.k = (at.k + 1) % way.size() if again else mini(at.k + 1, way.size() - 1)
	a.state = "wander"
	a.idle = 0.0
	a.think = 1.0
	a.target = Vector3(goal.x, a.pos.y, goal.z)


## No water lilies in the box [west, north, east, south] cells off the player's first place: birds swim among their leaves
## and beasts wade in, half hidden by them.
static func _no_lilies(f: Film, box: Array) -> void:
	var w = f.main.world
	for z in range(int(box[1]), int(box[3]) + 1):
		for x in range(int(box[0]), int(box[2]) + 1):
			var at := Vector3i(floori(f.home.x / CELL) + x, 0, floori(f.home.z / CELL) + z)
			for y in range(floori(f.home.y / CELL) + 3, floori(f.home.y / CELL) - 8, -1):
				at.y = y
				if not Grass.floating(w, at.x, y, at.z).is_empty():
					w.set_turf(at, "")
					f.main.chunks.on_cell_changed(at)
	_mesh(f)


## The land built anew at once after cells of it changed.
static func _mesh(f: Film) -> void:
	var chunks = f.main.chunks
	chunks.build_around()
	for key: Vector2i in chunks.dirty_chunks.keys():
		chunks.build_chunk(key)
	while not chunks.paint_queue.is_empty():
		chunks._paint(chunks._next_paint())
