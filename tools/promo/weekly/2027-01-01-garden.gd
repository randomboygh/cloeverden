extends RefCounted
## The shots of the themed video «Garden and yard» of 2027-01-01 (novelties of PRs #2027-#2081): tools/promo/make_weekly.py
## renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly video»). Keys as in
## tools/shot/shots.gd. Each clip is played by a function here (`film`, tools/shot/film.gd): what grows goes by the game's own
## rules with the days sped up, the beasts live by theirs. A beat of the music is 12 frames, and what happens falls on the beats.

const Film := preload("res://tools/shot/film.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const IvyModel := preload("res://src/client/view/models/ivy_model.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const CELL := WorldData.CELL

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16), high shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"weather": "clear", "touch": true, "no_marks": true, "settings": {"pixel_scale": 4}}

static var SHOTS := {
	# Grapes (#2078): a cutting planted by an arbour climbs it through spring, the bunches ripen by the middle of summer and are picked.
	"garden-grapes": {"film": _grapes, "film_lead": 48, "time": 0.55, "season": 0, "season_part": 0.1, "at": [869, -284],
		"looks": {"build": "normal", "skin": 2, "hair": "braids", "hair_colour": 5, "eyes": 2, "face": "freckles"},
		"wear": ["tools:straw_hat", ["tools:linen_shirt", "plants:dye_blue"], ["tools:kilt", "plants:dye_violet"], "tools:high_boots"],
		"hold": ["", "plants:grape_cutting"], "stock": [["plants:grape_cutting", 3]], "face": "n",
		"clear_trees": [-14, -18, 14, 34], "clear_leaves": true, "level": [-13, -16, 13, 14], "mow": [-13, -16, 13, 14],
		"houses": [["core:house", 0, -10, {"parts": {"wall": "materials:whitewash"}}]], "no_lights": true,
		"put": [["tools:wooden_bench", [-7, -5]], ["tools:barrel", [5, -6]], ["tools:rain_barrel", [6, -6]]],
		"frames_every": 132}.merged(CLIP),
	# The garden's guests (#2068): birds and butterflies by day, and a hedgehog comes out as the sun goes down.
	"garden-guests": {"film": _guests, "film_lead": 48, "time": 0.7, "season": 1, "at": [548, -145],
		"looks": {"build": "stocky", "skin": 5, "hair": "bun", "hair_colour": 1, "eyes": 1, "on_face": "glasses"},
		"wear": [["tools:linen_shirt", "plants:dye_red"], ["tools:linen_trousers", "plants:dye_teal"], "tools:moccasins"],
		"hold": ["", ""], "face": "s",
		"clear_trees": [-16, -18, 16, 34], "clear_leaves": true, "level": [-14, -16, 14, 14], "mow": [-14, -16, 14, 14],
		"houses": [["core:cabin", 0, -12]], "no_lights": true, "pave": [["resources:path", 0, -8, 0, 9]],
		"frames_every": 132}.merged(CLIP),
	# The young of the wild (#2027): a wild sow leads her striped piglets over a glade, a hare her leverets.
	"garden-young": {"film": _young, "film_lead": 72, "time": 0.4, "season": 0, "season_part": 0.8, "at": [548, -145], "clear_leaves": true, "mow": [-14, -14, 14, 16],
		"looks": {"build": "thin", "skin": 1, "hair": "short", "hair_colour": 7, "eyes": 3, "face": "stubble"},
		"wear": [["tools:bandana", "plants:dye_red"], ["tools:linen_shirt", "plants:dye_yellow"], ["tools:linen_trousers", "plants:dye_blue"], "tools:high_boots"],
		"hold": ["", ""], "face": "n", "clear_trees": [-12, -8, 12, 34], "beasts": [],
		"frames_every": 132}.merged(CLIP),
	# The dog and the herd (#2076, #2073): it drives the sheep home, pushes the gate open, and the gate swings to behind the last.
	"garden-dog": {"film": _dog, "film_lead": 96, "time": 0.42, "season": 1, "at": [674, -88],
		"looks": {"build": "normal", "skin": 3, "hair": "curls", "hair_colour": 2, "eyes": 2, "face": "beard"},
		"wear": [["tools:leather_hat", "plants:dye_brown"], ["animals:wool_sweater", "plants:dye_green"], ["tools:linen_trousers", "plants:dye_blue"], "tools:high_boots"],
		"hold": ["", ""], "face": "s",
		"clear_trees": [-16, -20, 16, 40], "clear_leaves": true, "level": [-14, -18, 14, 20], "mow": [-14, -18, 14, 20],
		"houses": [["core:shed", -4, -14]],
		"flock": [["animals:dog", "shepherd_brown", 2.0, 13.0, {"follows": true}], ["animals:sheep", "white", -3.0, 9.0, {}], ["animals:sheep", "faced", -1.0, 10.5, {}],
			["animals:sheep", "white", 1.0, 9.5, {}], ["animals:sheep", "black", 2.6, 8.4, {}], ["animals:lamb", "white", 0.6, 11.4, {}]],
		"frames_every": 156}.merged(CLIP),
	# Ivy (#2040): it climbs a house's wall from spring to summer and turns red in autumn.
	"garden-ivy": {"film": _ivy, "film_lead": 48, "time": 0.55, "season": 0, "season_part": 0.5, "at": [219, -1571],
		"looks": {"build": "thin", "skin": 6, "hair": "long", "hair_colour": 1, "eyes": 1, "on_face": "earrings"},
		"wear": ["plants:flower_wreath", ["tools:linen_shirt", "plants:dye_teal"], ["tools:kilt", "plants:dye_red"], "tools:moccasins"],
		"hold": ["", "plants:ivy"], "stock": [["plants:ivy", 4]], "face": "s",
		"clear_trees": [-9, -14, 9, 34], "clear_leaves": true, "level": [-12, -16, 12, 14], "mow": [-12, -16, 12, 14],
		"houses": [["core:brick_house", 0, -9, {"parts": {"brick": "materials:whitewash", "roof": "materials:roof_slate"}}]], "no_lights": true,
		"put": [["tools:wooden_bench", [6, -3]]],
		"frames_every": 156}.merged(CLIP),
	# A lemon tree in a tub (#2081): planted by the window in winter, it grows, bears, blooms and bears again in the warm room.
	"garden-lemon": {"film": _lemon, "film_lead": 48, "time": 0.69, "season": 3, "season_part": 0.5, "snow": 1.0, "chill": [100.0, 0.0],
		"screen_snow": [0.0, 0.0, 0.0], "clear_glass": true, "home": [15, 10],
		"looks": {"build": "stocky", "skin": 1, "hair": "ponytail", "hair_colour": 3, "eyes": 4, "face": "moustache"},
		"wear": [["animals:wool_sweater", "plants:dye_blue"], ["tools:linen_trousers", "plants:dye_green"], "tools:fur_boots"],
		"hold": ["", "plants:lemon_seeds"], "stock": [["plants:lemon_seeds", 3]], "face": "e", "clear_trees": [-16, -20, 16, 34], "clear_leaves": true,
		"put": [["tools:rug", [-1, 0]], ["tools:table", [-4, -3], {"top": ["tools:table_candle", "tools:table_jug", "tools:table_bread", "tools:table_cups"], "top_lit": 1}],
			["tools:wooden_chair", [-5, -3]], ["tools:wooden_bed", [-5, 0]]],
		"frames_every": 204}.merged(CLIP),
}


# --- What the scenes share ---------------------------------------------------


## The cell `x`, `z` cells off the player's first place, where a thing stands on the ground there; `y` levels over the player's own when given.
static func _cell(f: Film, x: int, z: int, y := -1) -> Vector3i:
	var c := Vector3i((f.home / CELL + Vector3(0.0, 0.01, 0.0)).floor()) + Vector3i(x, 0, z)
	c.y = f.main.world.surface_y(c.x, c.z) if y < 0 else c.y + y
	return c


## The camera at `x`, `z` cells off the player's first place.
static func _look(f: Film, x: float, z: float) -> void:
	f.main.view.free_at = f.home + Vector3(x * CELL, 0.5, z * CELL)


## The days since the start of the first spring on this frame, the seasons, the light and the leaves with them, and whatever grows
## by the days (the vines, the trees in tubs) drawn as it is then.
static func _days(f: Film, day: float, sun: float, snow := 0.0) -> void:
	f.tool._year_frame(Vector2(day, sun), snow)
	f.main.session.clock.day = int(day)
	f.main.clock.set_look(f.main.clock.look.merged({&"day": int(day)}))
	f.main.props.vines._wait = 0.0


static func _build(f: Film) -> void:
	f.main.chunks.build_around()
	for key: Vector2i in f.main.chunks.dirty_chunks.keys():
		f.main.chunks.build_chunk(key)
	while not f.main.chunks.paint_queue.is_empty():
		f.main.chunks._paint(f.main.chunks._next_paint())


## The player taps thing `e`.
static func _tap(f: Film, e: Dictionary) -> void:
	f.main.controls.cooldown = 0.0
	if not f.main.gathering.gather({"prop": f.main.placed.by_key(e.key, e.item)}):
		print("not tapped at ", f.frame, ": ", e)


static func _thing(f: Film, x: int, z: int) -> Dictionary:
	return f.main.session.placed.at(_cell(f, x, z))


# --- The scenes --------------------------------------------------------------


static func _grapes(f: Film, _i: int) -> void:
	var placed = f.main.session.placed
	if f.first:
		for k in 3:
			f.memo[k] = placed.put("plants:grape_arbour", _cell(f, -7 + k * 5, -5), {"text": "" if k == 1 else "plants:%sgrape|%d|-1" % [["white_", "", "pink_"][k], 2 + k / 2]}).key
	_days(f, Film.along([[12, 3.0], [34, 6.6], [54, 13.3], [72, 17.0], [84, 21.6], [108, 21.7], [132, 21.8]], f.frame), 0.55)
	_look(f, 0.0, -5.0)
	# The vegetables of the yard grow beside the vine.
	if f.frame in [-20, 42, 78]:
		for b: Array in [["plants:cabbage", -7, 3], ["plants:carrot", -4, 3], ["plants:beet", 3, 3], ["plants:cabbage", 6, 3]]:
			for dx in 2:
				for dz in 4:
					var c := _cell(f, b[1] + dx, b[2] + dz) + Vector3i.DOWN
					f.main.world.set_cell(c.x, c.y, c.z, Mat.BED_WET)
					f.main.world.set_field(c, [b[0], Plants.BY_ID[b[0]].grow_days * {-20: 0.3, 42: 0.7, 78: 1.2}[f.frame], 1.0e9])
					f.main.actions.cell_changed.emit(c)
	if f.frame in [12, 108]:
		_tap(f, placed.by_key(f.memo[1], "plants:grape_arbour"))


const BEDS := [["plants:sown_flowers", -6, -3], ["plants:sown_flowers_red", -3, -3], ["plants:sown_flowers_violet", -6, 1], ["plants:sown_flowers_orange", -3, 1],
	["plants:sown_flowers_white", 2, -3], ["plants:sown_flowers_blue", 5, -3], ["plants:sown_flowers_red", 2, 1], ["plants:sown_flowers", 5, 1]]
const BUSHES := [["plants:raspberry", -8, -5], ["plants:currant", -8, 0], ["plants:viburnum", -7, 5], ["plants:rosehip", -4, 6],
	["plants:viburnum", 8, -5], ["plants:currant", 8, 0], ["plants:raspberry", 7, 5], ["plants:rosehip", 4, 6]]


static func _guests(f: Film, _i: int) -> void:
	var life = f.main.session.wildlife
	if f.first:
		_plant_garden(f)
	_look(f, 0.0, -1.5)
	if f.frame == -40:
		f.main.hud.make_gesture("sit")
	var n := 0
	for a in life.animals:
		if a.garden.is_empty():
			continue
		n += 1
		if a.kind == "animals:hedgehog":
			# Awake in the evening, one of them comes out onto the grass.
			if f.first:
				f.memo[a] = f.memo.size()
			if f.memo[a] == 0:
				_hog(f, a)
		elif (f.frame + n * 12) % 48 == 0:
			# Off to another plant on the beat.
			a.idle = 0.0
			a.think = 0.0


## Hedgehog `a` comes out from among the bushes and over the path.
static func _hog(f: Film, a) -> void:
	if f.first:
		a.pos = f.home + Vector3(5.0, 0.0, 8.0) * CELL
		a.pos.y = f.main.session.wildlife.ground(a.pos.x, a.pos.z)
		a.target = a.pos
	a.think = 1.0
	a.still = f.frame < 48
	a.idle = 9.0 if f.frame < 48 else 0.0
	a.state = "rest" if f.frame < 48 else "wander"
	if f.frame >= 48:
		a.target = f.home + Vector3(-3.0, 0.0, 9.2) * CELL
		a.target.y = a.pos.y


## The beds in flower and the bushes, known as planted by people, and the guests of such a garden settled in it by its rules.
static func _plant_garden(f: Film) -> void:
	var w = f.main.world
	var life = f.main.session.wildlife
	for a in life.animals.duplicate():
		life._remove(a)
	life.density = 0.0
	life.placed = f.main.session.placed
	var all = f.main.session.gardens
	for b: Array in BUSHES:
		var c := _cell(f, b[1], b[2])
		Growth.place_bush(w, c.x, c.y, c.z, Bushes.index(b[0]))
		f.main.session.actions.looks_changed.emit(WorldData.chunk_key(c.x, c.z))
		all.note_planted(c)
	var beds := []
	for b: Array in BEDS:
		for dx in 2:
			for dz in 3:
				beds.append([b[0], b[1] + dx, b[2] + dz])
	for x in [-5, -4, -3, 3, 4, 5]:
		beds.append(["plants:sunflower", x, -7])
	for b: Array in beds:
		var c := _cell(f, b[1], b[2]) + Vector3i.DOWN
		w.set_field(c, [b[0], Plants.BY_ID[b[0]].get("grow_days", 4.0) * 1.2, 1.0e9])
		f.main.actions.cell_changed.emit(c)
	_build(f)
	var people: Array = life.people
	life.people = []
	for i in 200:
		all.step(0.5)
		if not all.gardens.is_empty():
			break
	for g: Dictionary in all.gardens:
		all._measure(g)
		var want: Dictionary = all.wants(g)
		print("guests: ", want)
		for kind: String in want:
			g.guests[kind] = []
			for n in want[kind]:
				g.guests[kind].append(all._look_of(g, kind))
		for n in 20:
			all._fill(g)
	life.people = people


static func _add(f: Film, kind: String, x: float, z: float, tint := 0):
	var life = f.main.session.wildlife
	var p := f.home + Vector3(x, 0.0, z) * CELL
	p.y = life.ground(p.x, p.z)
	var a = life._add(kind, p, tint)
	a.hunger = 0.0
	a.thirst = 0.0
	a.littered = f.main.clock.springs
	return a


static func _young(f: Film, _i: int) -> void:
	var life = f.main.session.wildlife
	if f.first:
		for a in life.animals.duplicate():
			life._remove(a)
		life.density = 0.0
		# They pay the one sitting still no heed.
		for kind in ["animals:boar", "animals:piglet", "animals:rabbit", "animals:leveret"]:
			AiRules.SPECIES[kind].human_wariness = 0.0
		for b: Array in [["plants:rosehip", -7, 7], ["plants:viburnum", 8, 10], ["plants:raspberry", -5, 11], ["plants:rosehip", 5, -10]]:
			var c := _cell(f, b[1], b[2])
			Growth.place_bush(f.main.world, c.x, c.y, c.z, Bushes.index(b[0]))
			f.main.session.actions.looks_changed.emit(WorldData.chunk_key(c.x, c.z))
		f.memo.sow = _add(f, "animals:boar", -9.0, -5.0)
		f.memo.hare = _add(f, "animals:rabbit", 9.0, 5.5)
		f.memo.piglets = range(4).map(func(_k: int): return life.bear(f.memo.sow, "animals:piglet"))
		f.memo.leverets = range(3).map(func(_k: int): return life.bear(f.memo.hare, "animals:leveret"))
	if f.frame == -40:
		f.main.hud.make_gesture("sit")
	f.main.props.yard_marks.marks.clear()
	f.main.props.yard_marks._look_at = INF
	_go(f, f.memo.sow, 6.0, -4.0, -36)
	_go(f, f.memo.hare, 0.5, 4.5, -12)
	_trail(f, f.memo.sow, f.memo.piglets, [[-2.2, 0.3], [-3.4, 1.0], [-4.3, -0.2], [-5.6, 0.7]])
	_trail(f, f.memo.hare, f.memo.leverets, [[1.9, 0.5], [3.1, -0.4], [4.4, 0.6]])
	_look(f, 0.0, -1.0)
	if f.frame % 22 == 0:
		print("young at ", f.frame, " ", life.animals.map(func(a) -> String: return "%s %.1f %.1f %s" % [a.kind.get_slice(":", 1), (a.pos.x - f.home.x) / CELL, (a.pos.z - f.home.z) / CELL, a.state]))


## The young `little` run after `dam`, each to its place `places` cells off her.
static func _trail(_f: Film, dam, little: Array, places: Array) -> void:
	for k in little.size():
		var a = little[k]
		var to: Vector3 = dam.pos + Vector3(places[k][0], 0.0, places[k][1]) * CELL
		var far := Vector2(to.x - a.pos.x, to.z - a.pos.z).length()
		a.think = 1.0
		a.state = "wander"
		# It stops for a moment when close and catches up again.
		a.idle = 0.0 if far > (0.5 if a.idle <= 0.0 else 1.6) * CELL else 1.0
		a.target = Vector3(to.x, a.pos.y, to.z)


## Beast `a` stands till frame `from`, then goes to `x`, `z` cells off the player's first place.
static func _go(f: Film, a, x: float, z: float, from: int) -> void:
	a.think = 1.0
	a.idle = 9.0 if f.frame < from else 0.0
	a.perched = false
	a.state = "wander"
	a.target = f.home + Vector3(x, 0.0, z) * CELL if f.frame >= from else a.pos
	a.target.y = a.pos.y


static func _dog(f: Film, _i: int) -> void:
	var flock: Array = f.tool.clip_flock
	var life = f.main.session.wildlife
	var placed = f.main.session.placed
	if f.first:
		f.main.session.yard.wildlife = life
		life.placed = placed
		# Out of three runs: the herd goes in without a crush at the gate.
		life.rng.seed = 3
		for x in range(-8, 9):
			for z in range(-10, -1):
				if absi(x) == 8 or z == -10 or z == -2 and not x in [0, 1]:
					placed.put("tools:fence", _cell(f, x, z), {"turn": 1 if absi(x) == 8 else 0})
		f.memo.gate = placed.put("tools:gate", _cell(f, 0, -2), {"turn": 0})
		placed.put("animals:feeder", _cell(f, 3, -7), {})
		for a in flock:
			a.think = 0.0
			a.food = 1.0
			a.drink = 1.0
			a.lived_at = f.home + Vector3(-1.0, 0.0, -6.0) * CELL
		life.Bonds.begin(flock[0], life._now(), life.animals, 0.8)
		f.main.player.position = f.home + Vector3(5.0, 0.0, 1.0) * CELL
		f.main.host.player.teleport(f.main.player.position)
	if f.frame == -26:
		print("drive ", f.main.session.actions.ask(f.main.host.player, flock[0].id, "drive"))
	# The notes over the heads told of the yard are of no use here.
	f.main.props.yard_marks.marks.clear()
	f.main.props.yard_marks._look_at = INF
	_look(f, 0.0, 1.0 - 4.0 * smoothstep(20.0, 110.0, f.frame))
	if f.frame % 12 == 0:
		print("at ", f.frame, " gate ", placed.at(_cell(f, 0, -2, 0)).get("open"), " ", flock.map(func(a) -> Vector2: return (Vector2(a.pos.x - f.home.x, a.pos.z - f.home.z) / CELL).snapped(Vector2(0.1, 0.1))))


static func _ivy(f: Film, _i: int) -> void:
	var placed = f.main.session.placed
	if f.first:
		f.memo.ivies = []
		for x in [-5, 4]:
			f.memo.ivies.append(placed.put("plants:ivy", _cell(f, x, -5, 0), {"turn": 0, "set_day": 7}))
	var day := Film.along([[12, 7.0], [72, 18.0], [90, 28.0], [132, 38.0], [156, 39.0]], f.frame)
	_days(f, day, 0.55)
	_look(f, 0.0, -5.0)
	# The ivy as it is on this very moment, not once a day: its own model at each frame.
	var view = f.main.props.ivies
	var season: float = day / f.main.session.clock.season_days
	var turn := 1.2 * clampf((season - 2.0) / 0.6, 0.0, 1.0)
	view._queue.clear()
	view._day = f.main.world.build_day
	view._look = IvyModel.year(f.main.clock.season, f.main.clock.season_part())
	for key: Vector3i in view.ivies:
		view._job_key = key
		view._job = IvyModel.new(f.main.placed, view.ivies[key].e, clampf((day - 7.0) / 10.0, 0.0, 1.0), [turn, 0.0, false])
		while not view._job.step(1000000):
			pass
		view._show()


static func _lemon(f: Film, _i: int) -> void:
	var placed = f.main.session.placed
	var rooms = f.main.session.tub_trees.rooms
	if f.first:
		f.main.player.position = f.home + Vector3(0.0, 0.0, -1.5) * CELL
		f.main.host.player.teleport(f.main.player.position)
		f.memo.tub = placed.put("plants:fruit_tub_clay", _cell(f, 2, -2, 0), {}).key
		placed.put("plants:fruit_tub", _cell(f, -2, -3, 0), {"text": "plants:cherry|0|-1|1"})
		for e: Dictionary in placed.things:
			if placed.is_door(e) and e.open:
				placed.shut(e)
		for x in [-3, 3]:
			placed.put_light("tools:lantern", _cell(f, x, -2, 5), 0.0, 0, 5)
		placed.put_light("tools:lantern", _cell(f, 4, -1, 0))
		placed.put("plants:fruit_tub_box", _cell(f, 5, -3, 0), {"text": "plants:apple|0|-1|1"})
	if f.frame == 0:
		# The game looks at a room over several steps, and a film has few of them: this one is known before the tree is planted.
		for n in 60:
			rooms.step(0.5)
			rooms.ask(f.home + Vector3(2.0, 0.0, -2.0) * CELL)
	_days(f, Film.along([[12, 42.0], [36, 45.2], [60, 50.2], [84, 50.9], [108, 52.5], [132, 55.1], [156, 55.2], [204, 55.3]], f.frame), 0.69, 1.0)
	var e: Dictionary = placed.by_key(f.memo.tub, "plants:fruit_tub_clay")
	if str(e.text).ends_with("|0"):
		# The warm room is known at once, not two seconds later.
		f.main.session.tub_trees._look_at(e)
		e = placed.by_key(f.memo.tub, "plants:fruit_tub_clay")
	_look(f, 0.0, -2.0)
	if f.frame in [12, 84]:
		_tap(f, e)
