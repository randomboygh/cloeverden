extends RefCounted
## The shots of the themed video «Tame animals» of 2026-12-28 (the novelties of PRs #1945-#1974, the animals' movements of
## #1994): tools/promo/make_weekly.py renders them through tools/shot.gd `--shots`, one Godot run each
## (tools/promo/README.md, «The weekly video»). Keys as in tools/shot/shots.gd. Each clip is played by a function here
## (`film`, tools/shot/film.gd): the animals of `flock` live by the game's own rules, the player asks and rides as in play.
## A beat of the music is 12 frames, and what happens falls on the beats.

const Film := preload("res://tools/shot/film.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Tack := preload("res://src/shared/game/beasts/tack.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const CELL := WorldData.CELL

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16), high shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"weather": "clear", "touch": true, "no_marks": true, "settings": {"pixel_scale": 4}}

static var SHOTS := {
	# Trust (#1952): a wild mare of the steppe in bloom takes apples out of the hand, the heart over her fills up.
	"pets-trust": {"film": _trust, "film_lead": 40, "time": 0.36, "season": 0, "place": "steppe", "phenomenon": "biomes:tulip_bloom",
		"looks": {"build": "thin", "skin": 1, "hair": "braids", "hair_colour": 5, "eyes": 3, "face": "freckles"},
		"wear": [["tools:linen_shirt", "plants:dye_blue"], ["tools:kilt", "plants:dye_violet"], "tools:high_boots"],
		"hold": ["", "plants:apple"], "stock": [["plants:apple", 12]], "face": "e",
		"clear_trees": [-14, -14, 14, 34], "clear_leaves": true, "mow": [-2, -1, 6, 3],
		"flock": [["animals:horse", "wild", 4.2, 0.2, {"wild": true}], ["animals:foal", "wild", 5.6, -2.6, {"wild": true, "flip": true}],
			["animals:horse", "wild", -4.6, -6.4, {"wild": true}], ["animals:horse", "wild", 1.4, -9.0, {"wild": true, "flip": true}]],
		"frames_every": 132}.merged(CLIP),
	# Riding (#1945): a gallop along a palm beach before sunset.
	"pets-ride": {"film": _ride, "film_lead": 72, "time": 0.66, "season": 1, "at": [-2036, -3121],
		"looks": {"build": "normal", "skin": 4, "hair": "long", "hair_colour": 0, "eyes": 1},
		"wear": [["tools:bandana", "plants:dye_red"], ["tools:linen_shirt", "plants:dye_teal"], ["tools:linen_trousers", "plants:dye_brown"], "tools:high_boots"],
		"hold": ["", ""], "face": "e", "clear_trees": [-52, -3, 60, 30], "clear_leaves": true, "flock": [["animals:horse", "chestnut", -44.4, 0.0, {}]],
		"frames_every": 132}.merged(CLIP),
	# Goats (#1960): a whistle from the top of the rocks, and the flock leaps up to it ledge by ledge.
	"pets-goats": {"film": _goats, "time": 0.4, "season": 1, "place": "alpine_meadow", "find": "lawn",
		"looks": {"build": "stocky", "skin": 2, "hair": "short", "hair_colour": 6, "eyes": 2, "face": "beard"},
		"wear": [["tools:leather_hat", "plants:dye_brown"], ["animals:wool_sweater", "plants:dye_red"], ["tools:linen_trousers", "plants:dye_blue"], "tools:high_boots"],
		"hold": ["", ""], "face": "s", "clear_trees": [-28, -26, 28, 32], "clear_leaves": true,
		"flock": [["animals:goat", "white", -3.4, 0.8, {}], ["animals:goat", "pinto", 3.2, 0.4, {}], ["animals:billy_goat", "wild", 0.4, 2.6, {}],
			["animals:goat", "black", 5.4, 2.8, {}], ["animals:kid", "white", -1.6, 2.8, {}], ["animals:kid", "pinto", 2.2, 3.6, {}]],
		"frames_every": 132}.merged(CLIP),
	# The donkey and the cart (#1957): a full load goes home by an autumn road.
	"pets-cart": {"film": _cart, "film_lead": 72, "time": 0.4, "season": 2, "season_part": 0.4, "at": [-600, -704],
		"looks": {"build": "normal", "skin": 3, "hair": "bun", "hair_colour": 3, "eyes": 4},
		"wear": ["tools:straw_hat", ["tools:linen_shirt", "plants:dye_green"], ["tools:linen_trousers", "plants:dye_blue"], "tools:moccasins"],
		"hold": ["", ""], "face": "e", "clear_trees": [-40, -4, 40, 30], "clear_leaves": true, "litter": true,
		"mow": [-40, -4, 40, 5], "pave": [["resources:path", -40, -1, 40, 0]],
		"flock": [["animals:donkey", "jack_brown", -24.4, 0.0, {}]],
		"frames_every": 132}.merged(CLIP),
	# The dog (#1974): a wolf comes out of the winter wood, the dog throws itself at it and sees it off.
	"pets-dog": {"film": _dog, "time": 0.42, "season": 3, "at": [2656, 1553], "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "clear_glass": true,
		"looks": {"build": "normal", "skin": 1, "hair": "ponytail", "hair_colour": 4, "eyes": 3, "face": "moustache"},
		"wear": [["animals:wool_hat", "plants:dye_yellow"], ["animals:wool_sweater", "plants:dye_blue"], ["tools:linen_trousers", "plants:dye_brown"], "tools:fur_boots"],
		"hold": ["", ""], "face": "e", "clear_trees": [-12, -7, 14, 34], "clear_leaves": true,
		"flock": [["animals:dog", "shepherd_brown", 1.6, 1.0, {"follows": true}]],
		"frames_every": 132}.merged(CLIP),
	# The raven (#1967): it flies home before sunset with a piece of amber and lays it down by its owner.
	"pets-raven": {"film": _raven, "film_lead": 72, "time": 0.67, "step": Vector3(0.5, 0.0, 1.5), "season": 1, "place": "birch_grove", "forest": true, "cabin": true,
		"looks": {"build": "normal", "skin": 6, "hair": "curls", "hair_colour": 1, "eyes": 1, "on_face": "earrings"},
		"wear": [["tools:hood", "plants:dye_violet"], ["tools:linen_shirt", "plants:dye_pink"], ["tools:linen_trousers", "plants:dye_violet"], "tools:moccasins"],
		"hold": ["", ""], "face": "s", "clear_trees": [[-12, -2, 14, 34], [-9, -18, 9, -2]], "clear_leaves": [-14, -20, 14, 34], "mow": [-11, -3, 12, 18],
		"put": [["core:campfire", [-2, 2], {"fuel": 1300.0}]],
		"flock": [["animals:raven", "", 2.2, 0.6, {"follows": true}]],
		"frames_every": 204}.merged(CLIP),
}


## The animals of `flock` in its order, the server's own.
static func _flock(f: Film) -> Array:
	return f.tool.clip_flock


## The client's copy of animal `a`.
static func _seen(f: Film, a):
	return f.main.wildlife.by_id(a.id)


## Animal `a` calls now, as by chance (Voices).
static func _cry(f: Film, a) -> void:
	f.main.sound.voices._gap = 0.0
	f.main.sound.voices._call(_seen(f, a), AiRules.SPECIES[a.kind])


## The camera at `x`, `z` cells off the player, coming after them over some `soft` frames.
static func _follow(f: Film, x: float, z: float, soft: float) -> void:
	var to: Vector3 = f.main.player.position + Vector3(x * CELL, 0.5, z * CELL)
	var at: Vector3 = f.memo.get("cam", to)
	at = at.lerp(to, 1.0 / soft)
	f.memo.cam = at
	f.main.view.free_at = at


## The camera at `x`, `z` cells off the player's first place.
static func _look(f: Film, x: float, z: float, up := 0.0) -> void:
	f.main.view.free_at = f.home + Vector3(x * CELL, 0.5 + up * CELL, z * CELL)


## The player set `x`, `z` cells off their first place: a way longer than the land settled round one end of it.
static func _start_at(f: Film, x: float, z: float) -> void:
	var at := f.home + Vector3(x, 0.0, z) * CELL
	at.y = f.main.session.wildlife.ground(at.x, at.z)
	f.main.player.position = at
	f.main.host.player.teleport(at)


static func _trust(f: Film, _i: int) -> void:
	var flock := _flock(f)
	if f.first:
		f.main.session.yard.wildlife = f.main.session.wildlife
		flock[0].trust = 0.52
		# The heart stands over the mare alone: her foal is as wild as before.
		flock[1].calmed = 1.0
		flock[1].trust = 0.0
		_seen(f, flock[1]).trust = 0.0
	if f.frame == -36:
		# She comes up to the hand, so she faces it.
		flock[0].state = "wander"
		flock[0].idle = 0.0
		flock[0].target = f.home + Vector3(2.4, 0.0, 0.2) * CELL
	if f.frame == 18:
		flock[1].state = "wander"
		flock[1].idle = 0.0
		flock[1].target = f.home + Vector3(4.4, 0.0, 1.5) * CELL
	_look(f, 1.2, -1.0)
	if f.frame in [12, 36, 60, 84]:
		f.main.controls.cooldown = 0.0
		f.main.controls.tend(_seen(f, flock[0]), "hand")
	if f.frame == 94:
		# Tame: the hand is free to stroke her.
		f.main.controls.put_in_hand("", 0, false)
		f.main.controls.hands[0] = ""
		f.main.controls.hands[1] = ""
	if f.frame == 100:
		f.main.controls.cooldown = 0.0
		f.main.controls.tend(_seen(f, flock[0]), "stroke")
		_cry(f, flock[0])


static func _ride(f: Film, _i: int) -> void:
	var a = _flock(f)[0]
	if f.first:
		_start_at(f, -46.0, 0.0)
		Tack.put_on(a, ["animals:saddle", 1])
		a.food = 6.0
		a.drink = 6.0
		f.main.session.yard.tell(a)
	if f.frame == -66:
		f.main.controls.tend(_seen(f, a), "mount")
	f.stick(Vector2.ZERO if f.frame < -46 else Vector2(1.0, 0.0))
	_follow(f, 2.0, 0.0, 6.0)


static func _goats(f: Film, _i: int) -> void:
	var flock := _flock(f)
	var life = f.main.session.wildlife
	if f.first:
		_rocks(f)
		f.main.session.yard.wildlife = life
		for a in flock:
			a.pos.y = life.ground(a.pos.x, a.pos.z)
			a.target = a.pos
			a.stay = a.pos
		var top := f.home + Vector3(0.0, 0.0, -11.0 * CELL)
		top.y = life.ground(top.x, top.z)
		f.main.player.position = top
		f.main.host.player.teleport(top)
	_look(f, 0.0, -4.0, 2.0)
	if f.frame == 10:
		for a in flock:
			a.think = 0.3
		f.main.hud.make_gesture("whistle")


## Rocks to the north of the player's first place, three ledges of two cells, their edges uneven.
static func _rocks(f: Film) -> void:
	var c := Vector3i((f.home / CELL + Vector3(0.0, 0.01, 0.0)).floor())
	var w = f.main.world
	for z in range(-24, 1):
		for x in range(-26, 27):
			var off := sin(x * 0.55) * 1.2 + sin(x * 0.23 + 1.0) * 1.6
			var high := 0
			for step: float in [-2.5, -6.0, -9.5]:
				if z <= step + off:
					high += 2
			var top: int = w.surface_y(c.x + x, c.z + z)
			for y in range(top, c.y + high):
				var at := Vector3i(c.x + x, y, c.z + z)
				w.set_cell(at.x, y, at.z, Mat.STONE if y < c.y + high - 1 or (x * 7 + z * 13) % 5 < 2 else Mat.GRASS)
				w.set_natural(at.x, y, at.z, true)
				f.main.actions.cell_changed.emit(at)
	f.main.chunks.build_around()
	for key: Vector2i in f.main.chunks.dirty_chunks.keys():
		f.main.chunks.build_chunk(key)
	while not f.main.chunks.paint_queue.is_empty():
		f.main.chunks._paint(f.main.chunks._next_paint())


static func _cart(f: Film, _i: int) -> void:
	var a = _flock(f)[0]
	if f.first:
		_start_at(f, -26.0, 0.0)
		Tack.put_on(a, ["animals:cart", 1])
		for n in 36:
			a.bags.slots[n] = ["resources:log" if n % 3 else "plants:pumpkin", 1]
		a.food = 6.0
		a.drink = 6.0
		f.main.session.yard.tell(a)
	if f.frame == -66:
		f.main.controls.tend(_seen(f, a), "mount")
	f.stick(Vector2.ZERO if f.frame < -46 else Vector2(0.6, 0.0))
	_follow(f, 1.0, 0.0, 6.0)


static func _dog(f: Film, _i: int) -> void:
	var a = _flock(f)[0]
	var life = f.main.session.wildlife
	if f.first:
		f.main.session.yard.wildlife = life
		life.rng.seed = 4
		life.Bonds.begin(a, life._now(), life.animals, 0.8)
		a.food = 1.0
		a.drink = 1.0
		a.think = 0.0
		var p := f.home + Vector3(11.0, 0.0, -1.0) * CELL
		p.y = life.ground(p.x, p.z)
		var wolf = life._add("animals:wolf", p, 0)
		wolf.think = 1000.0
		f.memo.wolf = wolf
	if f.frame == 6:
		f.memo.wolf.think = 0.0
		life._go_for(f.memo.wolf, f.main.host.player, false)
		f.memo.wolf.rage = 60.0
	if f.frame == 22:
		# The dog is at it: the wolf minds the dog from now on, not the owner (in the game a throw of the dice).
		life._go_for(f.memo.wolf, a, false)
		f.memo.wolf.rage = 60.0
	if f.frame == 64:
		# Bitten, it has had enough and makes off, the dog after it.
		life._calm_down(f.memo.wolf)
		f.memo.wolf.state = "flee"
		f.memo.wolf.think = 1000.0
		f.memo.wolf.target = f.memo.wolf.pos + Vector3(12.0, 0.0, -2.0)
	if f.frame == 84:
		# Far enough: back to its owner.
		life._calm_down(a)
		a.calm = 0.0
		a.think = 0.0
	f.stick(Vector2(-0.5, 0.0) if f.frame >= 12 and f.frame < 26 else Vector2.ZERO)
	if f.frame == 27:
		f.main.player.facing = "e"
	_look(f, 2.0, -0.5)


static func _raven(f: Film, _i: int) -> void:
	var a = _flock(f)[0]
	var life = f.main.session.wildlife
	if f.first:
		f.main.session.yard.wildlife = life
		life.Bonds.begin(a, life._now(), life.animals, 0.6)
		life.house(a, null)
		a.think = 0.0
		a.leaves = "back"
		a.carries = "materials:amber"
		a.back_at = INF
	if f.frame == -54:
		f.main.session.companions._rng.seed = 5
		a.back_at = 0.0
	if f.frame == -52:
		a.target = f.home + Vector3(2.4, 0.0, 0.8) * CELL
	if f.frame > 48 and a.leaves == "" and not a.flying:
		# The thing laid down, it stands by its owner.
		a.think = 1000.0
	if f.frame == -30:
		f.main.hud.make_gesture("sit")
	_look(f, 0.6, -1.0)
