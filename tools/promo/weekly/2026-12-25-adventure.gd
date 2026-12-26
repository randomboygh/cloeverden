extends RefCounted
## The shots of the themed video «Crafts and adventure» of 2026-12-25 (PRs #1635-#1744): tools/promo/make_weekly.py
## renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly video»). Keys as
## in tools/shot/shots.gd; each clip is played by a function here (`film`, tools/shot/film.gd). Of the interface only
## what the scene is about is shown (_only), laid out as on a phone 1200 pixels wide. 24 frames a second; the melody
## (2026-12-25-adventure.score.yaml) goes 12 frames a beat, and what happens in a scene falls on its beats.

const Film := preload("res://tools/shot/film.gd")
const Content := preload("res://src/shared/content/content.gd")
const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Inventory := preload("res://src/shared/game/inventory.gd")
const StationLoads := preload("res://src/shared/game/station_loads.gd")

const CELL := WorldData.CELL
## What every scene has: the land settled first, close up (×7 on 9:16), high-quality shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": true, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"touch": true, "warm": true, "settings": {"pixel_scale": 4}}

static var SHOTS := {
	"ad-duel": {"film": _duel, "film_lead": 30,
		"time": 0.43, "season": 2, "weather": "clear", "at": [260, -620], "clear_trees": [-7, -4, 13, 22], "mow": [-9, -8, 10, 8],
		"looks": {"build": "normal", "figure": "bust", "skin": 3, "hair": "ponytail", "hair_colour": 5, "eyes": 3},
		"wear": [["tools:bandana", "plants:dye_blue"], ["tools:linen_shirt", "plants:dye_blue"], ["tools:linen_trousers", "plants:dye_brown"], "tools:high_boots"],
		"hands": {"tool": "tools:steel_sword", "facing": "e", "stay": true},
		"frames_every": 180}.merged(CLIP),
	"ad-ores": {"film": _ores, "film_lead": 60,
		"time": 0.42, "season": 1, "weather": "clear", "at": [-74, 11], "y": 22, "clear_trees": [-20, -28, 50, 9], "clear_leaves": true, "mow": [-14, -14, 46, 6],
		"looks": {"build": "stocky", "figure": "straight", "skin": 5, "hair": "buzz", "hair_colour": 0, "eyes": 1, "face": "beard"},
		"wear": ["tools:leather_hat", ["tools:linen_shirt", "plants:dye_violet"], "tools:leather_trousers", "tools:high_boots"],
		"hands": {"tool": "tools:steel_pickaxe", "facing": "e", "stay": true},
		"frames_every": 180}.merged(CLIP),
	"ad-furnace": {"film": _furnace, "film_lead": 30, "settings": {"pixel_scale": 4, "low_windows": 2},
		"time": 0.40, "season": 1, "weather": "clear", "forest": true, "cabin": true, "cabin_front": 8, "clear_trees": [-10, -6, 10, 24], "mow": [-10, -7, 10, 9],
		"looks": {"build": "normal", "figure": "straight", "skin": 3, "hair": "curls", "hair_colour": 2, "eyes": 2, "face": "moustache"},
		"wear": [["tools:linen_shirt", "plants:dye_teal"], ["tools:linen_trousers", "plants:dye_brown"], "tools:moccasins"],
		"put": [["tools:kiln", [-4.0, -3.0], {"fuel": 9000.0}], ["tools:forge", [2.5, -3.0], {"fuel": 9000.0}], ["tools:bloomery", [6.0, -3.0], {"fuel": 9000.0}]],
		"skills": {"craft": 6, "smith": 8}, "bag": true, "close_bag": true,
		"fill": [["resources:clay", 40], ["materials:copper_ore", 20], ["materials:iron_ore", 20], ["materials:charcoal", 30], ["tools:stone_axe", 1], ["plants:apple", 5]],
		"frames_every": 180}.merged(CLIP),
	"ad-card": {"film": _card, "film_lead": 40,
		"time": 0.45, "season": 1, "weather": "clear", "find": "lawn",
		"looks": {"build": "thin", "figure": "bust", "skin": 0, "hair": "bun", "hair_colour": 3, "eyes": 4, "on_face": "glasses"},
		"wear": [["tools:fiber_tunic", "plants:dye_violet"], ["tools:linen_trousers", "plants:dye_blue"], "tools:sandals"],
		"frames_every": 180}.merged(CLIP),
	"ad-pins": {"film": _pins, "film_lead": 40,
		"time": 0.42, "season": 1, "weather": "clear", "home": [15, 10], "at": [745, -470], "xray": true, "clear_trees": [-14, 7, 14, 32], "level": [0, 14, 10, 23],
		"looks": {"build": "normal", "figure": "curvy", "skin": 7, "hair": "braids", "hair_colour": 0, "eyes": 1, "on_face": "earrings"},
		"wear": [["tools:linen_shirt", "plants:dye_yellow"], ["tools:kilt", "plants:dye_red"], "tools:sandals"],
		"put": [["tools:chest", [-5.0, -4.0], {"store": [["resources:log", 60]]}], ["tools:big_chest", [-2.5, -4.0], {"store": [["resources:stone", 90]]}],
			["tools:cupboard", [0.0, -4.0], {"store": [["materials:iron_bar", 40]]}], ["tools:barrel", [1.5, -4.0], {"store": [["plants:blueberry", 60]]}],
			["tools:barrel", [3.0, -4.0], {"store": [["plants:carrot", 60]]}], ["tools:chest", [5.0, -4.0], {"store": [["plants:grain", 60]]}],
			["tools:rug_large", [-2.0, 0.0]], ["tools:iron_safe", [5.5, -1.0], {"store": [["materials:gold_bar", 30]]}]],
		"frames_every": 132}.merged(CLIP),
	"ad-sparks": {"film": _sparks, "film_lead": 72,
		"time": 0.97, "season": 1, "moon": 0.0, "weather": "clear", "at": [3256, -856],
		"plant": [["plants:rowan", 5, -6], ["plants:oak", 12, -9], ["plants:rowan", 20, -7], ["plants:bird_cherry", 26, -7]],
		"clear_path": [4, 60, 3], "clear_trees": [[-6, 1, 40, 22], [-10, -9, 36, 0]], "clear_leaves": [-10, -9, 40, 22],
		"mow": [-6, -4, 40, 4],
		"looks": {"build": "normal", "figure": "straight", "skin": 1, "hair": "short", "hair_colour": 4, "eyes": 4, "face": "freckles"},
		"wear": [["animals:wool_sweater", "plants:dye_blue"], ["tools:linen_trousers", "plants:dye_brown"], "tools:high_boots"],
		"frames_every": 216}.merged(CLIP),
}


# --- The duel ------------------------------------------------------------------------

const RIVAL := 2
const RIVAL_GEAR := {"body": "animals:wool_sweater", "legs": "tools:leather_trousers", "feet": "tools:high_boots", "head": "tools:bandana"}
const RIVAL_DYES := {"body": "plants:dye_red", "head": "plants:dye_red"}
const RIVAL_LOOKS := {"build": "stocky", "figure": "straight", "skin": 4, "hair": "short", "hair_colour": 0, "eyes": 1, "face": "beard"}
## A swing of a sword: its length in seconds, and the frames till it meets the other.
const SWING := 0.5
const MEETS := 6
## How long a duel lasts (seconds), and the frame it begins at, counted down to from the first.
const LASTS := 180.0
const FIGHT := 72
## The blows: [frame, whose (0 the player's, 1 the rival's), the health it leaves the other].
const BLOWS := [[78, 0, 76], [90, 1, 82], [102, 0, 52], [114, 1, 60], [126, 0, 29], [138, 0, 0]]
## The band lower than on a phone: the apps that show such videos cover the very top.
const BAND_TOP := 74.0


## Two friends count down from three and fight: blows each way, the bars shake and run down, the last one wins.
static func _duel(f: Film, i: int) -> void:
	var main = f.main
	if f.first:
		_stage(f)
		main.link.player_name = "Ivy"
		main.duel.clock = func() -> float: return f.memo.t
		f.memo.work = [0, ""]
		_only(f, func() -> Array: return [main.hud.duel_bar, main.others._layer, main.hud.feedback])
	f.memo.t = (i + 60) / 24.0
	if i == 0:
		main.duel.take([], [RIVAL, "Rowan", FIGHT / 24.0, LASTS, 100, 100], 0)
	if main.hud.duel_bar != null:
		main.hud.duel_bar.top = BAND_TOP
	# Both step up to each other as «Fight!» comes; the rival's feet go round between the blows, in as they strike,
	# back as they are struck.
	f.stick(Vector2(0.4, 0.0) if i > 67 and i < 77 else Vector2.ZERO)
	if i <= 78:
		f.memo.stand = (main.player.position - f.home) / CELL
	var gap := _eased([[-24, 3.6], [40, 3.2], [66, 3.2], [78, 2.3], [82, 2.3], [89, 2.6], [91, 2.6], [96, 2.1], [99, 2.1], [106, 2.5],
		[111, 2.5], [116, 2.1], [121, 2.1], [129, 2.5]], i)
	var turn := _eased([[82, -0.3], [89, -0.1], [99, -0.1], [106, 0.1], [121, 0.1], [129, 0.28]], i)
	var off: Vector3 = f.memo.stand * Vector3(1, 0, 1) + Vector3(cos(turn), 0.0, sin(turn)) * gap
	var moving: bool = off.distance_to(f.memo.get("off", off)) > 0.02
	f.memo.off = off
	if i == 156:
		main.hud.make_gesture("bow")
	for b: Array in BLOWS:
		if i == b[0]:
			if b[1] == 0:
				main.player.work("slash", SWING, f.memo.rival)
			else:
				f.memo.work = [f.memo.work[0] + 1, "slash"]
		if i == b[0] + MEETS:
			if b[1] == 1:
				for v in [main.host.player.vitals, main.character.vitals]:
					v.health = float(b[2])
					v.extra = 0.0
			elif b[2] > 0:
				main.duel.take([], [RIVAL, "Rowan", 0.0, LASTS - (i - FIGHT) / 24.0, b[2], 100], 0)
			else:
				main.duel.take([], [], 0)
				main.duel.take_over("won")
	_rival(f, off, moving, "bow" if i > 160 else "")


## A value going through `points` ([[frame, value], ...]) at frame `i`, at rest at each.
static func _eased(points: Array, i: int) -> float:
	for k in range(1, points.size()):
		if i < points[k][0]:
			return lerpf(points[k - 1][1], points[k][1], smoothstep(points[k - 1][0], points[k][0], i))
	return points[-1][1]


## The rival at `off` (cells off where the player stood), as the server would tell of them.
static func _rival(f: Film, off: Vector3, moving: bool, gesture: String) -> void:
	var others = f.main.others
	var at: Vector3 = _ground(f, off)
	f.memo.rival = at
	var entry := [RIVAL, "Rowan", at, Vector2i(-1, 0), ["", "tools:iron_sword"], 1, moving, false, true, f.memo.work[1], SWING,
		f.memo.work[0], f.main.player.position, RIVAL_GEAR, false, Vector3.INF, "", gesture, RIVAL_LOOKS, RIVAL_DYES]
	if not others.people.has(RIVAL):
		others.take_people([entry])
		others._process(f.step)
		# Dressed at once, not over the next frames.
		var figure = others.people[RIVAL].figure
		while figure.dressing():
			figure.build_step()
	others.people[RIVAL].snaps = [[0.0, entry]]


# --- The ores ------------------------------------------------------------------------

const ORES := ["materials:copper_ore", "materials:tin_ore", "materials:iron_ore", "materials:silver_ore", "materials:gold_ore", "materials:platinum_ore"]
## The river's bank goes north by this many cells a cell east, and the crag along it.
const BANK := -0.24
## The first deposit's middle and the way between two, cells east of where the player stood.
const FIRST := 1.0
const NEXT := 6.0
## The blows of the pickaxe at the gold: {frame: [cells east of the miner, cells up]}. The lowest first: the floor of a
## hole higher up is the top of a wild rock, and that is green.
const DIGS := {141: [2, 0], 153: [2, 1], 165: [1, 0]}


## A walk between a river and a crag with a deposit of each ore in it; at the gold the pickaxe comes down.
static func _ores(f: Film, i: int) -> void:
	var main = f.main
	if f.first:
		_stage(f)
		_only(f, func() -> Array: return [])
		_crag(f)
	# Along the bank, then up to the gold.
	var way := Vector2(1.0, BANK).normalized().lerp(Vector2(0.62, -0.78), f.ease_in_out(104.0, 116.0)).normalized()
	f.stick(way * 0.6 * f.ease_in_out(-14.0, 2.0) * (1.0 - f.ease_in_out(126.0, 136.0)))
	if DIGS.has(i):
		var c := Vector3i((main.player.position / CELL).floor()) + Vector3i(DIGS[i][0], DIGS[i][1], 0)
		while main.world.get_cell(c.x, c.y, c.z) == Mat.AIR:
			c.z -= 1
		main.controls.dig_at(c, Vector3i(0, 0, 1))


## A crag of stone in tiers north of the player's way, the six deposits along it; before it a level strip of the bank.
static func _crag(f: Film) -> void:
	var w = f.main.world
	var at := Vector3i((f.home / CELL).floor())
	var n := FastNoiseLite.new()
	n.seed = 11
	n.frequency = 0.11
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	for x in range(-18, 48):
		var way := BANK * x
		var edge := -3.6 + 2.6 * n.get_noise_2d(x * 1.6, 0.0)
		var tier2 := edge - 2.5 + 2.4 * n.get_noise_2d(x * 1.4, 40.0)
		var tier3 := tier2 - 3.5 + 3.0 * n.get_noise_2d(x * 1.1, 90.0)
		for z in range(floori(way) - 34, floori(way) + 3):
			var off := z - way
			var high := 7 if off <= tier3 else 5 if off <= tier2 else 3 if off <= edge else 0
			var top: int = w.surface_y(at.x + x, at.z + z)
			w.remove_bush(Vector3i(at.x + x, top, at.z + z))
			var ground: int = w.get_cell(at.x + x, top - 1, at.z + z)
			for y in range(mini(top, at.y) - 1, maxi(top, at.y + 7)):
				var m: int = Mat.AIR if y >= at.y + high else Mat.GRASS if y == at.y + 6 else Mat.STONE if y >= at.y else ground
				for k in ORES.size() if m == Mat.STONE else 0:
					var o := Vector3((x - FIRST - k * NEXT) / 2.6, (y - at.y - 2.6) / 3.0, (off + 4.9) / 2.6)
					if o.length() + n.get_noise_3d(x * 1.0 + 7.0, (y - at.y) * 1.4, z * 1.4) * 0.75 < 0.85:
						m = Mat.index(ORES[k])
				var c := Vector3i(at.x + x, y, at.z + z)
				w.set_cell(c.x, c.y, c.z, m)
				w.set_natural(c.x, c.y, c.z, true)
				f.main.actions.cell_changed.emit(c)
	_mesh(f)


# --- The furnace -----------------------------------------------------------------------

## The day's time at the clip's frames: as things lie in the furnaces it passes, till the fires glow in the dusk.
const DAY := [0.40, 0.83]
## The furnaces, each with what lies in it before the clip: item: [what, how much].
const FURNACES := {"tools:kiln": [], "tools:forge": ["materials:copper_ore", 20], "tools:bloomery": ["materials:iron_ore", 20]}


## Clay laid into the kiln beside the forge and the bloomery with ore in them: the day goes by, and bricks and bars
## lie there by themselves.
static func _furnace(f: Film, i: int) -> void:
	var main = f.main
	var placed = main.session.placed
	if f.first:
		_stage(f)
		_only(f, func() -> Array: return [main.hud.bag])
		f.memo.at = {}
		f.memo.time = DAY[0]
		for e: Dictionary in placed.things:
			if e.item in FURNACES and Vector3(e.cell).distance_to(f.home / CELL) < 12.0:
				f.memo.at[e.item] = e
				var load: Array = FURNACES[e.item]
				if not load.is_empty():
					var from := Inventory.new(1)
					from.add(load[0], load[1])
					StationLoads.lay(main.host.workshop, e, from, 0)
	if i == -20:
		main.hud.open_prop(_client_thing(f, "tools:kiln"))
	var bag = main.hud.bag
	f.tap(11, f.middle(bag.slots[0]))
	f.tap(23, f.middle(bag._use))
	f.tap(35, f.middle(bag._own_line) - Vector2(300, 0))
	# The bricks taken into the bag, the window shut: the yard goes on by itself.
	if i == 88:
		f.memo.out = f.middle(bag.chest_grids[0].out)
		f.memo.shut = f.middle(_named(bag, "[close]"))
	if i > 88:
		f.tap(95, f.memo.out)
		f.tap(119, f.memo.shut)
	if i >= 48:
		# The day goes by: the bricks are ready as the seventh beat falls (frame 84), dusk comes with the shut window.
		var now := lerpf(DAY[0], DAY[1], pow(smoothstep(48.0, 160.0, i), 1.33))
		f.day(now)
		# The client's clock too: the server tells it the time four times a second, and the light would go in steps.
		main.clock.time_of_day = main.session.clock.time_of_day
		for e: Dictionary in f.memo.at.values():
			placed._work_in(e, now - f.memo.time)
		f.memo.time = now


## The control under `n` that tells `tip` under the pointer.
static func _named(n: Node, tip: String) -> Control:
	for c in n.get_children():
		if c is Control and c.tooltip_text == tip:
			return c
		var found := _named(c, tip)
		if found != null:
			return found
	return null


## The client's record of the furnace of kind `item`.
static func _client_thing(f: Film, item: String) -> Dictionary:
	var cell: Vector3i = f.memo.at[item].cell
	for e: Dictionary in f.main.placed.things:
		if e.item == item and e.cell == cell:
			return e
	return {}


# --- The card ---------------------------------------------------------------------------

## The page of a card in the album with three silver ones: a tap puts them together into a gold one. (Not into a gem
## one: the best grade is for the player to find, the owner's word.)
static func _card(f: Film, i: int) -> void:
	var main = f.main
	if f.first:
		_stage(f)
		for who in [main.host.player, main.character]:
			who.album.from_dict({"cards": {"core:deer": [1, 0, 1, 3, 0, 0, 3, 1]}, "wild": 0})
		_only(f, func() -> Array: return [main.hud.book_window, main.hud.card_window])
	if i == -30:
		var book: Control = main.hud.open_book()
		book.show_tab("album")
		book.open_card("card", "core:deer")
		f.memo.page = _of_script(book, "album_card.gd")
	if i > -20 and is_instance_valid(f.memo.page) and f.memo.page.is_visible_in_tree():
		f.tap(36, f.middle(f.memo.page._make))


## The first control under `n` whose script's file is `file`.
static func _of_script(n: Node, file: String) -> Node:
	for c in n.get_children():
		var s: Script = c.get_script()
		if s != null and s.resource_path.ends_with("/" + file):
			return c
		var found := _of_script(c, file)
		if found != null:
			return found
	return null


# --- The pins -----------------------------------------------------------------------------

## A storeroom: its owner has stood by a chest for two seconds, a pin comes over each with what it holds most of; she goes
## along them to the safe, the pins stay, and nods.
static func _pins(f: Film, i: int) -> void:
	var main = f.main
	var marks = main.hud.chest_marks
	if f.first:
		_stage(f)
		_only(f, func() -> Array: return [marks])
		main.player.position.x -= 4.5 * CELL
		main.view.look_at_player()
	if i == -24:
		# From now on she stands here.
		marks._stood_from = Time.get_ticks_msec() - 5
		marks._looked_at = Time.get_ticks_msec()
		marks._stay_until = 0
	if i == 95:
		main.hud.make_gesture("yes")
	f.stick(Vector2(0.5, 0.0) * f.ease_in_out(34.0, 44.0) * (1.0 - f.ease_in_out(82.0, 92.0)))


# --- The way back -------------------------------------------------------------------------

## The sack of the last life, cells off the scene's middle, and how far east of it the player comes back.
const SACK := Vector3(21.0, 0.0, -2.1)
const START := 6.0


## A dark night after a death: in a soft light sparks stream off one who stands towards the sack, she goes after them,
## the sparks a tail behind her now, and finds the sack with a torch in it.
static func _sparks(f: Film, i: int) -> void:
	var main = f.main
	if f.first:
		_stage(f)
		var at := _ground(f, SACK)
		main.host.player.world.add_drop(Items.SACK, at, 0.4, [["tools:torch", 1], ["plants:apple", 5]], main.session.clock.now() + 2.0)
		main.session.actions.drops_changed.emit(WorldData.chunk_key(floori(at.x / CELL), floori(at.z / CELL)))
		main.host.player.sacks.append(at)
		main.host.player.deaths = 1
		main.host.player.state_changed.emit()
		_only(f, func() -> Array: return [main.hud.sack_marks])
		main.player.position.x += START * CELL
		main.view.look_at_player()
	if i == -68:
		# The client knows of the death by now: the way back begins with it.
		main.sky.way_back._born = -1.0
		# The figure with a torch drawn ahead, not over the frames after it is taken.
		main.host.player.inventory.add("tools:torch", 1)
		main.controls.put_in_hand("tools:torch", 0, false)
	if i > -68 and i <= -62:
		while main.player.dressing():
			main.player.build_step()
	if i == -62:
		main.controls.put_in_hand("", 0, false)
		main.host.player.inventory.remove("tools:torch", 1)
	f.stick(Vector2(0.48, -0.045) * f.ease_in_out(24.0, 40.0) * (1.0 - f.ease_in_out(110.0, 119.0)))
	if i == 119:
		# The torch that lay in the sack, and a turn to us with it.
		main.controls.put_in_hand("tools:torch", 0, false)
	if i > 119 and i < 127:
		f.stick(Vector2(-0.16, 0.3))


# --- What every clip begins with -------------------------------------------------------------

## The phone's layout, no message on the screen, a bag that slows no one, no recipe and no article new, the newcomer's
## hints off.
static func _stage(f: Film) -> void:
	f.phone()
	f.no_toasts()
	var craft = f.main.hud.bag.craft
	craft._start_marks()
	craft._marks.read_all(PackedStringArray(f.main.workshop.recipes().map(func(r: Dictionary) -> String: return "r:" + r.id)
		+ Content.records("guide").map(func(r: Dictionary) -> String: return "g:" + r.id)))
	f.main.settings.values.first_steps = false
	f.main.character.inventory.heavy = false
	f.main.host.player.inventory.heavy = false


## Of the interface only the parts `parts` returns are drawn, whatever its fading does with the rest.
static func _only(f: Film, parts: Callable) -> void:
	var hud = f.main.hud
	RenderingServer.frame_pre_draw.connect(func() -> void:
		var keep: Array = parts.call()
		for c in hud.get_children():
			if c is CanvasItem:
				c.modulate.a = 1.0 if c in keep else 0.0)


## The land built anew at once after cells of it changed.
static func _mesh(f: Film) -> void:
	var chunks = f.main.chunks
	chunks.build_around()
	for key: Vector2i in chunks.dirty_chunks.keys():
		chunks.build_chunk(key)
	while not chunks.paint_queue.is_empty():
		chunks._paint(chunks._next_paint())


## The ground (world units) `off` cells off where the player stood at the first call.
static func _ground(f: Film, off: Vector3) -> Vector3:
	var at: Vector3 = f.home + off * CELL
	at.y = f.main.world.surface_y(floori(at.x / CELL), floori(at.z / CELL)) * CELL
	return at
