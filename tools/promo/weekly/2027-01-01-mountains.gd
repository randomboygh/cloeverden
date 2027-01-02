extends RefCounted
## The shots of the themed video «Mountains, caves and woods» of 2027-01-01 (PRs #1999-#2070): tools/promo/make_weekly.py
## renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly video»). Keys as in
## tools/shot/shots.gd; each clip is played by a function here (`film`, tools/shot/film.gd) by the game's own rules of the
## beasts, the zip line and the fog. 24 frames a second, no interface; a beat of the music is 12 frames.

const Film := preload("res://tools/shot/film.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Tack := preload("res://src/shared/game/beasts/tack.gd")
const ZipLine := preload("res://src/shared/game/placed/zip_line.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")

const CELL := WorldData.CELL
## What every scene has: no interface, the land settled first, close up (×7 on 9:16), high-quality shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4, "weather": "clear",
	"touch": true, "no_marks": true, "clear_glass": true, "settings": {"pixel_scale": 4}}
## The world whose cave opens as a wide pit in a meadow.
const PIT_WORLD := [20261018, {"banks": 1, "biomes": 1, "cave_shape": 2, "caves": 0, "climate": 1, "drylands": 1, "edges": 1, "grounds": 1,
	"hillsides": 1, "islands": 1, "landscape": 1, "mountains": 1, "relief": 1, "rivers": 1, "shores": 1, "size": 2, "slopes": 1, "smooth": 1,
	"springs": 1, "start": 0, "swamps": 1, "water": 1}]

static var SHOTS := {
	# Sunbeams (#2033): a summer morning in a spruce wood, a walk through the light.
	"mo-rays": {"film": _rays, "film_lead": 48, "time": 0.33, "season": 1, "at": [2656, 1553], "beasts": [], "clear_trees": [-14, -5, 16, 28], "clear_leaves": true, "mow": [-6, -3, 12, 2],
		"looks": {"build": "thin", "skin": 2, "hair": "braids", "hair_colour": 5, "eyes": 3, "face": "freckles"},
		"wear": [["tools:hood", "plants:dye_red"], ["tools:linen_shirt", "plants:dye_yellow"], ["tools:linen_trousers", "plants:dye_blue"], "tools:high_boots"],
		"frames_every": 132}.merged(CLIP),
	# The cliffs (#1999): in autumn two he-goats clash horns; a snow leopard comes, and the ibexes leap up the ledges.
	"mo-cliffs": {"film": _cliffs, "film_lead": 48, "time": 0.42, "season": 2, "season_part": 0.4, "place": "alpine_meadow", "find": "lawn", "beasts": [],
		"looks": {"build": "stocky", "skin": 4, "hair": "short", "hair_colour": 1, "eyes": 1, "face": "beard"},
		"wear": [["tools:leather_hat", "plants:dye_brown"], ["animals:wool_sweater", "plants:dye_blue"], "tools:leather_trousers", "tools:high_boots"],
		"hold": ["", ""], "face": "n", "clear_trees": [-28, -28, 28, 32], "clear_leaves": true, "mow": [-12, -3, 12, 12],
		"frames_every": 156}.merged(CLIP),
	# The zip line (#2064): over a river canyon of the plateau and down to its other side.
	"mo-zip": {"film": _zip, "film_lead": 72, "time": 0.42, "season": 1, "at": [1211, -1054], "beasts": [],
		"looks": {"build": "normal", "skin": 1, "hair": "ponytail", "hair_colour": 6, "eyes": 0, "face": "blush"},
		"wear": [["tools:linen_shirt", "plants:dye_red"], ["tools:linen_trousers", "plants:dye_teal"], "tools:high_boots"],
		"hold": ["", ""], "face": "e", "frames_every": 120}.merged(CLIP),
	# The yak (#1999): grass out of the hand in the winter mountains till it trusts, then the packs.
	"mo-yak": {"film": _yak, "film_lead": 48, "time": 0.42, "season": 3, "snow": 1.0, "place": "alpine_meadow", "find": "lawn",
		"chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"looks": {"build": "normal", "skin": 5, "hair": "long", "hair_colour": 0, "eyes": 4},
		"wear": [["animals:wool_hat", "plants:dye_yellow"], ["animals:wool_sweater", "plants:dye_red"], "tools:leather_trousers", "tools:fur_boots"],
		"hold": ["", "plants:apple"], "stock": [["plants:apple", 12]], "face": "e", "clear_trees": [-16, -16, 16, 34], "clear_leaves": true,
		"flock": [["animals:yak", "", 3.4, 0.2, {"wild": true}], ["animals:yak", "", -5.6, -7.4, {"wild": true}], ["animals:yak_calf", "", -3.0, -6.2, {"wild": true, "flip": true}]],
		"frames_every": 168}.merged(CLIP),
	# The bats (#2008): at sunset the flock leaves its cave.
	"mo-bats": {"film": _bats, "film_lead": 98, "time": 0.70, "season": 1, "world": PIT_WORLD, "at": [569, -750], "y": 25, "beasts": [],
		"clear_trees": [-60, -30, 26, 60], "clear_leaves": true,
		"looks": {"build": "thin", "skin": 3, "hair": "curls", "hair_colour": 7, "eyes": 2, "on_face": "glasses"},
		"wear": [["tools:bandana", "plants:dye_teal"], ["tools:linen_shirt", "plants:dye_yellow"], ["tools:linen_trousers", "plants:dye_red"], "tools:sandals"],
		"hold": ["", ""], "face": "w", "frames_every": 156}.merged(CLIP),
	# The sea of fog (#2070): dawn on a summit, rocks and crowns standing out of the fog.
	"mo-fog": {"film": _fog, "film_lead": 96, "time": 0.28, "season": 1, "morning_fog": 2, "at": [3959, 1840], "beasts": [],
		"looks": {"build": "stocky", "skin": 6, "hair": "bun", "hair_colour": 3, "eyes": 5},
		"wear": [["tools:hood", "plants:dye_blue"], ["animals:wool_sweater", "plants:dye_yellow"], ["tools:linen_trousers", "plants:dye_violet"], "tools:high_boots"],
		"hold": ["", ""], "face": "n", "frames_every": 228}.merged(CLIP),
}


# --- What the clips share -------------------------------------------------------------

## No beasts but the clip's own, the same luck in every take, the player whole and light.
static func _stage(f: Film) -> void:
	var main = f.main
	var life = main.session.wildlife
	for a in life.animals.duplicate():
		if not a in f.tool.clip_flock:
			life._remove(a)
	life.density = 0.0
	life.rng.seed = 7
	seed(7)
	main.clock.springs = maxi(main.clock.springs, 1)
	for who in [main.host.player, main.character]:
		who.inventory.heavy = false
		who.vitals.health = who.vitals.most
		who.vitals.stamina = 100.0


## The camera `x`, `z` cells off the player's first place, `up` levels over it.
static func _look(f: Film, x: float, z: float, up := 0.0) -> void:
	f.main.view.free_at = f.home + Vector3(x * CELL, 0.5 + up * CELL, z * CELL)


## The camera `x`, `z` cells off the player, coming after them over some `soft` frames.
static func _follow(f: Film, x: float, z: float, soft: float) -> void:
	var to: Vector3 = f.main.player.position + Vector3(x * CELL, 0.5, z * CELL)
	var at: Vector3 = f.memo.get("cam", to)
	f.memo.cam = at.lerp(to, 1.0 / soft)
	f.main.view.free_at = f.memo.cam


## The player put `x`, `z` cells off their first place.
static func _put(f: Film, x: float, z: float) -> void:
	var at := f.home / CELL + Vector3(x, 0.0, z)
	at.y = f.main.world.surface_y(floori(at.x), floori(at.z))
	f.main.player.position = at * CELL
	f.main.host.player.teleport(at * CELL)


## A beast `x`, `z` cells off the player's first place, neither hungry nor thirsty.
static func _beast(f: Film, kind: String, x: float, z: float, look := 0):
	var life = f.main.session.wildlife
	var p: Vector3 = f.home + Vector3(x, 0.0, z) * CELL
	p.y = life._floor(AiRules.SPECIES[kind], p.x, p.z)
	var a = life._add(kind, p, look)
	a.home = a.pos
	a.target = a.pos
	a.hunger = 0.1
	a.thirst = 0.0
	a.idle = 9.0
	a.state = "wander"
	a.littered = f.main.clock.springs
	return a


## Beast `a` goes to the spot `x`, `z` cells off the player's first place.
static func _send(f: Film, a, x: float, z: float) -> void:
	a.state = "wander"
	a.cause = ""
	a.idle = 0.0
	a.think = 2.0
	a.target = f.home + Vector3(x, 0.0, z) * CELL
	a.target.y = f.main.session.wildlife.ground(a.target.x, a.target.z)


## Animal `a` calls now, as by chance (Voices).
static func _cry(f: Film, a) -> void:
	f.main.sound.voices._gap = 0.0
	f.main.sound.voices._call(f.main.wildlife.by_id(a.id), AiRules.SPECIES[a.kind])


## What the clip's beasts and player do, for the staging (`BEASTS=1`).
static func _tell(f: Film, i: int) -> void:
	if i % 12 == 0 and OS.get_environment("BEASTS") != "":
		var out := []
		for a in f.main.session.wildlife.animals:
			out.append("%s %s %.1f,%.1f,%.1f" % [a.kind.get_slice(":", 1), a.state, (a.pos.x - f.home.x) / CELL, a.pos.y / CELL, (a.pos.z - f.home.z) / CELL])
		print("AT ", i, " me ", ((f.main.player.position - f.home) / CELL).snapped(Vector3.ONE * 0.1), " | ", " | ".join(out))


# --- The scenes -----------------------------------------------------------------------

static func _rays(f: Film, i: int) -> void:
	if f.first:
		_stage(f)
		_put(f, -3.0, 0.1)
	f.stick(Vector2(0.27, 0.0) * f.ease_in_out(-30.0, -10.0))
	_follow(f, 0.0, -3.0, 8.0)
	_tell(f, i)


## The ways of the ibexes up the ledges: cells off the player's first place.
const LEDGES := [[Vector2(-1.5, -7.2), Vector2(-1.5, -11.2), Vector2(-3.6, -11.0)], [Vector2(2.0, -7.0), Vector2(2.5, -11.0), Vector2(0.4, -11.4)],
	[Vector2(5.5, -10.8), Vector2(6.0, -11.2), Vector2(5.0, -10.6)]]

static func _cliffs(f: Film, i: int) -> void:
	var life = f.main.session.wildlife
	if f.first:
		_rocks(f)
		_stage(f)
		AiRules.SPECIES["animals:snow_leopard"].active = "any"
		AiRules.SPECIES["animals:ibex"].human_wariness = 0.0
		AiRules.SPECIES["animals:snow_leopard"].human_wariness = 0.0
		f.memo.herd = [_beast(f, "animals:ibex", -1.6, -3.0, 0), _beast(f, "animals:ibex", 1.6, -3.0, 0), _beast(f, "animals:ibex", 5.4, -6.4, 1)]
		f.memo.herd[0].facing = 1.0
		f.memo.herd[1].facing = -1.0
		# They mind only each other till the leopard is near.
		AiRules.SPECIES["animals:ibex"].sight = 2.0
		_put(f, 2.0, 3.0)
	# Everybody minds the clip's own business.
	life.people = []
	var herd: Array = f.memo.herd
	if i == 0:
		f.memo.cat = _beast(f, "animals:snow_leopard", -12.0, -2.2)
		f.memo.cat.facing = 1.0
	var cat = f.memo.get("cat")
	if i == -20:
		for k in 2:
			herd[k].rival = herd[1 - k]
			herd[k].spar = 9.0
	if i < 54:
		for k in 2:
			herd[k].think = minf(herd[k].think, 0.1)
		herd[2].idle = 9.0
	if i == 54:
		for a in herd:
			a.rival = null
			a.spar = 99.0
	if i >= 54:
		for k in 3:
			var n := clampi((i - 54 - k * 5) / 20, 0, 2)
			if i >= 54 + k * 5:
				_send(f, herd[k], LEDGES[k][n].x, LEDGES[k][n].y)
				if n < 2 or herd[k].pos.distance_to(herd[k].target) > 1.0 * CELL:
					herd[k].state = "flee"
				else:
					herd[k].target = herd[k].pos
					herd[k].idle = 9.0
	if cat == null:
		pass
	elif i < 104:
		_send(f, cat, -2.5, -4.2)
	else:
		cat.target = cat.pos
		cat.idle = 9.0
		cat.think = 2.0
	if i == 126:
		_cry(f, cat)
	f.stick(Vector2.ZERO)
	_look(f, 1.5, lerpf(-3.0, -5.5, f.ease_in_out(50.0, 110.0)), lerpf(0.0, 2.5, f.ease_in_out(50.0, 110.0)))
	_tell(f, i)


## Rocks to the north of the player's first place, four ledges of three cells, their edges uneven, straight where the ibexes
## leap (a corner standing out would cut them in half).
static func _rocks(f: Film) -> void:
	var c := Vector3i((f.home / CELL + Vector3(0.0, 0.01, 0.0)).floor())
	var w = f.main.world
	for z in range(-30, 1):
		for x in range(-28, 29):
			var off := sin(x * 0.34) * 1.1 + sin(x * 0.17 + 1.0) * 1.4
			off = lerpf(0.6, off, smoothstep(7.0, 12.0, absf(x - 2.0)))
			var high := 0
			for step: float in [-5.2, -9.2, -13.4, -18.0]:
				if z <= step + off:
					high += 3
			var top: int = w.surface_y(c.x + x, c.z + z)
			for y in range(top, c.y + high):
				var at := Vector3i(c.x + x, y, c.z + z)
				w.set_cell(at.x, y, at.z, Mat.STONE if y < c.y + high - 1 or (x * 7 + z * 13) % 5 < 2 else Mat.GRASS)
				w.set_natural(at.x, y, at.z, true)
				f.main.actions.cell_changed.emit(at)
	_mesh(f)


static func _mesh(f: Film) -> void:
	var chunks = f.main.chunks
	chunks.build_around()
	for key: Vector2i in chunks.dirty_chunks.keys():
		chunks.build_chunk(key)
	while not chunks.paint_queue.is_empty():
		chunks._paint(chunks._next_paint())


## The posts of the zip line, columns of the world.
const ZIP_FROM := Vector2i(1213, -1054)
const ZIP_TO := Vector2i(1251, -1047)

static func _zip(f: Film, i: int) -> void:
	var placed = f.main.session.placed
	if f.first:
		_stage(f)
		var ends := []
		for p: Array in [["tools:zip_post", ZIP_FROM], ["tools:zip_gate", ZIP_TO]]:
			var c: Vector2i = p[1]
			ends.append(placed.put(p[0], Vector3i(c.x - 1, f.main.world.surface_y(c.x, c.y), c.y - 1), {"by": f.main.host.player.id}))
		f.main.session.zips._join(ends[0], ends[1])
		f.memo.tip = ZipLine.tip(ends[0])
		print("ZIP slope ", ZipLine.slope(ZipLine.tip(ends[0]), ZipLine.tip(ends[1])), " clear ", ZipLine.clear(f.main.world, ZipLine.tip(ends[0]), ZipLine.tip(ends[1])))
		_put(f, -2.5, 1.0)
	if i == 14:
		var r = f.main.net.request(Protocol.ZIP_TAP, [placed.posts[f.memo.tip].key])
		print("ZIP rides ", r.done, " ", r.value)
	f.stick(Vector2(0.55, -0.05) * f.ease_in_out(-30.0, -18.0) * (1.0 - f.ease_in_out(0.0, 8.0)) if i < 20 else
		Vector2.ZERO)
	if i == 102:
		f.main.player.facing = "s"
		f.main.hud.make_gesture("wave")
	_follow(f, 3.5 * f.ease_in_out(0.0, 30.0) * (1.0 - f.ease_in_out(70.0, 110.0)), -1.0, 5.0)
	_tell(f, i)


static func _yak(f: Film, i: int) -> void:
	var flock: Array = f.tool.clip_flock
	var a = flock[0]
	var she = f.main.wildlife.by_id(a.id)
	if f.first:
		_stage(f)
		f.main.session.yard.wildlife = f.main.session.wildlife
		a.trust = 0.52
		for k in [1, 2]:
			flock[k].calmed = 1.0
			flock[k].trust = 0.0
			f.main.wildlife.by_id(flock[k].id).trust = 0.0
	if i == -36:
		a.state = "wander"
		a.idle = 0.0
		a.target = f.home + Vector3(2.5, 0.0, 0.2) * CELL
	if i in [12, 36, 60, 84]:
		f.main.controls.cooldown = 0.0
		f.main.controls.tend(she, "hand")
	if i == 94:
		f.main.controls.put_in_hand("", 0, false)
		f.main.controls.hands[0] = ""
		f.main.controls.hands[1] = ""
	if i == 108:
		Tack.put_on(a, ["animals:packs", 1])
		f.main.session.yard.tell(a)
		a.stay = Vector3.INF
		a.think = 0.0
	if i == 120:
		_cry(f, a)
	f.stick(Vector2(-0.3, 0.12) * f.ease_in_out(116.0, 126.0))
	_look(f, 1.0 - 2.5 * f.ease_in_out(116.0, 176.0), -2.0)
	_tell(f, i)


static func _bats(f: Film, i: int) -> void:
	var life = f.main.session.wildlife
	var clock = f.main.session.clock
	if f.first:
		_stage(f)
		f.memo.flock = []
		for k in 9:
			var a = life._add("animals:bat", Vector3(553.5 + [0.0, 1.3, -1.2, 0.6, -0.5, 1.9, -1.7, 0.9, -0.2][k], 14.0, -760.5 + [0.0, 0.7, 0.5, -1.0, 1.4, -0.4, -0.8, 1.6, -1.5][k]) * CELL, 0)
			if k > 0:
				a.lead = f.memo.flock[0]
			f.memo.flock.append(a)
		clock.time_of_day = clock.time_at_sun(0.70)
		_put(f, 4.5, 1.0)
	if i < -88:
		for a in f.memo.flock:
			a.think = 1.0
	if i == -88:
		clock.time_of_day = clock.time_at_sun(0.718)
	if i == -40:
		clock.time_of_day = clock.time_at_sun(0.734)
	# The red evening the game has before a storm; the wood to the south-west is cleared for the low sun to reach the pit.
	f.main.sky.red_sky = 0.9
	f.stick(Vector2(-0.3, -0.06) * f.ease_in_out(-30.0, -18.0) * (1.0 - f.ease_in_out(22.0, 34.0)))
	_look(f, -6.5, -3.0)
	_tell(f, i)


static func _fog(f: Film, i: int) -> void:
	if f.first:
		_stage(f)
		_put(f, 3.0, 8.0)
	f.stick(Vector2(-0.1, -0.33) * f.ease_in_out(-20.0, -6.0) * (1.0 - f.ease_in_out(78.0, 96.0)))
	if i == 120:
		f.main.hud.make_gesture("sit")
	_look(f, 1.0, lerpf(3.0, -7.5, f.ease_in_out(-10.0, 200.0)))
	_tell(f, i)
