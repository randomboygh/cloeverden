extends RefCounted
## The shots of the themed video «Craft» of 2027-01-01 (PRs #2010-#2075): tools/promo/make_weekly.py renders them through
## tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly video»). Each clip is played by a function
## here (`film`, tools/shot/film.gd) through the game's own windows and requests; of the interface only what the scene is
## about is shown (_only). 24 frames a second, a beat of the melody is 12 frames, and what happens falls on the beats.

const Film := preload("res://tools/shot/film.gd")
const Content := preload("res://src/shared/content/content.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## What every scene has: the land settled first, close up (×7 on 9:16), high-quality shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"touch": true, "warm": true, "no_marks": true, "beasts": [], "settings": {"pixel_scale": 4}}

static var SHOTS := {
	# The bear cloak (#2074): a cold morning by a camp in the taiga; the cloak goes on, its hood a bear's head, and off into the snow.
	"craft-cloak": {"film": _cloak, "film_lead": 40, "track": 0.001, "aside": [0.0, -1.5],
		"time": 0.40, "season": 3, "snow": 1.0, "weather": "clear", "at": [2656, 1553], "clear_glass": true, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"clear_trees": [-40, -6, 24, 44], "clear_leaves": true, "mow": [-14, -6, 24, 12],
		"plant": [["plants:spruce", -8, -9], ["plants:spruce", -3, -8], ["plants:spruce", 4, -10], ["plants:spruce", 9, -8], ["plants:spruce", 15, -9], ["plants:spruce", 20, -8]],
		"put": [["tools:tent", [-8, -5]], ["core:campfire", [-6, -3], {"fuel": 9000.0}]], "pave": [["core:stone", -6, -3, -6, -3]],
		"looks": {"build": "normal", "skin": 3, "hair": "ponytail", "hair_colour": 5, "eyes": 3, "face": "freckles"},
		"wear": [["animals:wool_sweater", "plants:dye_teal"], "tools:leather_trousers", "tools:fur_boots"],
		"frames_every": 156}.merged(CLIP),
	# Outfits (#2075): the bag's button held, one tap on a row, and the whole outfit is on; three in a row on a walk.
	"craft-outfits": {"film": _outfits, "film_lead": 40, "track": 0.001, "aside": [0.0, -2.0], "hud": true,
		"time": 0.42, "season": 1, "weather": "clear", "at": [907, -1120],
		"clear_trees": [-14, -12, 40, 34], "clear_leaves": true, "level": [-14, -5, 42, 14], "mow": [-14, -6, 42, 14], "trodden": [40, 1, 0],
		"plant": [["plants:cherry", -6, -7], ["plants:apple", 3, -8], ["plants:linden", 11, -8], ["plants:cherry", 18, -7], ["plants:oak", 25, -10],
			["plants:linden", -2, -14], ["plants:oak", 8, -14], ["plants:cherry", 22, -15]],
		"looks": {"build": "stocky", "skin": 5, "hair": "short", "hair_colour": 1, "eyes": 1, "face": "beard"},
		"wear": [["tools:linen_shirt", "plants:dye_yellow"], ["tools:linen_trousers", "plants:dye_blue"], "tools:sandals", "tools:straw_hat"],
		"frames_every": 168}.merged(CLIP),
	# A soup of whatever there is (#2044): the camp's fire opened, a handful of each into the pot, and it boils over the flames.
	"craft-soup": {"film": _soup, "film_lead": 40, "hud": true,
		"time": 0.44, "season": 2, "season_part": 0.4, "weather": "clear", "at": [260, -620],
		"clear_trees": [-9, -5, 12, 30], "clear_leaves": true, "mow": [-9, -7, 12, 12],
		"put": [["core:campfire", [2, -1], {"fuel": 9000.0}], ["tools:tent", [-4, -4]]],
		"skills": {"cook": 8}, "bag": true, "close_bag": true,
		"fill": [["plants:mushroom", 6], ["animals:roach", 3], ["plants:carrot", 5], ["plants:potato", 6], ["animals:raw_meat", 4], ["plants:onion", 3],
			["plants:raspberry", 8], ["plants:apple", 4], ["tools:waterskin_full", 2], ["tools:pot", 1], ["resources:branch", 8]],
		"looks": {"build": "thin", "skin": 2, "hair": "bun", "hair_colour": 2, "eyes": 2, "on_face": "glasses"},
		"wear": [["tools:bandana", "plants:dye_red"], ["animals:poncho", "plants:dye_teal"], ["tools:linen_trousers", "plants:dye_brown"], "tools:high_boots"],
		"frames_every": 204}.merged(CLIP),
	# A stone statue (#2061) among carved poles (#2058): the block tapped, a moose picked, in mossy stone, «Carve», and it stands there.
	"craft-statue": {"film": _statue, "film_lead": 40, "hud": true,
		"time": 0.42, "season": 1, "weather": "clear", "at": [548, -145],
		"clear_trees": [-12, -6, 14, 30], "clear_leaves": true, "level": [-12, -9, 14, 12], "mow": [-12, -9, 14, 12],
		"put": [["tools:stone_statue", [2, -4]], ["tools:carved_pole", [-4, -4], {"text": "bear,wolf,owl"}], ["tools:carved_pole", [6, -4], {"text": "fox,deer,eagle"}]],
		"plant": [["plants:birch", -8, -9], ["plants:linden", 1, -11], ["plants:birch", 10, -9]],
		"looks": {"build": "normal", "skin": 6, "hair": "curls", "hair_colour": 0, "eyes": 1},
		"wear": [["tools:linen_shirt", "plants:dye_red"], "tools:leather_trousers", "tools:moccasins", ["tools:bandana", "plants:dye_yellow"]],
		"frames_every": 180}.merged(CLIP),
	# The trophies of the hunt on their boards (#2010): one after another they go up on the wall of a hunter's home.
	"craft-trophies": {"film": _trophies, "film_lead": 40, "home": [15, 10], "at": [745, -470], "xray": true,
		"time": 0.44, "season": 1, "weather": "clear", "clear_trees": [-14, 7, 14, 32], "track": 0.001,
		"put": [["tools:fireplace", [0, -4], {"fuel": 9000.0}], ["tools:rug_large", [-1, 0]]],
		"set_in": [["animals:trophy_board", [-5, 1, -4], 0], ["animals:trophy_board", [-3, 1, -4], 0], ["animals:trophy_board", [0, 1, -4], 0], ["animals:trophy_board", [3, 1, -4], 0], ["animals:trophy_board", [5, 1, -4], 0]],
		"stock": [["animals:stag_antlers", 1], ["animals:yak_horns", 1], ["animals:ibex_horns", 1], ["animals:moose_antlers", 1], ["animals:boar_tusks", 1]],
		"looks": {"build": "stocky", "skin": 4, "hair": "short", "hair_colour": 4, "eyes": 4, "face": "moustache"},
		"wear": [["tools:linen_shirt", "plants:dye_blue"], ["tools:linen_trousers", "plants:dye_green"], "tools:high_boots"],
		"frames_every": 216}.merged(CLIP),
}


# --- The cloak -------------------------------------------------------------------------------

## She comes to the fire, stands cold by it, the cloak goes on (frame 36), a turn to show it, and off east through the snow.
static func _cloak(f: Film, i: int) -> void:
	if f.first:
		_stage(f)
		_draw_ahead(f, "tools:bear_cloak")
	var way := Vector2(0.45, 0.0) * f.ease_in_out(66.0, 78.0)
	if i < 30:
		way = Vector2(0.0, 0.1) if i > -30 and i < -24 else Vector2.ZERO
	if i == 36:
		_put_on(f, "tools:bear_cloak")
	f.stick(way)


# --- The outfits -----------------------------------------------------------------------------

## Each: its name, its picture and the clothes, slot → [item, dye]; the first is on as the clip begins.
const SETS := [
	["Summer", "sun", {"head": ["tools:straw_hat", ""], "body": ["tools:linen_shirt", "plants:dye_yellow"], "legs": ["tools:linen_trousers", "plants:dye_blue"], "feet": ["tools:sandals", ""]}],
	["Winter", "snow", {"head": ["tools:fur_hat", ""], "body": ["animals:wool_sweater", "plants:dye_red"], "legs": ["tools:leather_trousers", ""], "feet": ["tools:fur_boots", ""], "neck": ["animals:wool_scarf", "plants:dye_blue"]}],
	["Rain", "rain", {"head": ["tools:hood", "plants:dye_green"], "body": ["tools:tarred_cloak", ""], "legs": ["tools:leather_trousers", ""], "feet": ["tools:high_boots", ""]}],
	["Festive", "star", {"head": ["tools:bandana", "plants:dye_yellow"], "body": ["animals:poncho", "plants:dye_violet"], "legs": ["tools:kilt", "plants:dye_red"], "feet": ["tools:moccasins", ""]}],
]
## The frames the list opens by a hold of the bag's button, and the tap on the row of each outfit: every three beats and a half.
const SWAPS := [[18, 36, 1], [66, 84, 2], [114, 132, 3]]


static func _outfits(f: Film, i: int) -> void:
	var main = f.main
	var hud = main.hud
	var who = main.host.player
	if f.first:
		_stage(f)
		main.settings.values.fade_hud = 0
		var list := []
		for s: Array in SETS:
			list.append({"name": s[0], "pic": s[1], "gear": s[2].duplicate(true)})
			if s[0] != "Summer":
				for on: String in s[2]:
					who.inventory.add(s[2][on][0], 1)
					var at: int = who.inventory.slots.rfind_custom(func(x) -> bool: return x != null and x[0] == s[2][on][0])
					if at < 0:
						print("NO ITEM ", s[2][on][0])
					elif s[2][on][1] != "":
						who.inventory.slots[at] = Inventory.stack(s[2][on][0], 1, 0, null, Inventory.NORMAL, s[2][on][1])
		who.outfits = list
		who.inventory.changed.emit()
		who.state_changed.emit()
		_only(f, func() -> Array: return [hud.outfits.list, hud._bag_button])
	for s: Array in SWAPS:
		f.hold(s[0] - 12, s[0], f.middle(hud._bag_button))
		if i >= s[0] and i <= s[1] + 9 and hud.outfits.list != null and i < s[1]:
			f.memo.row = f.middle(hud.outfits.list.rows[s[2]][0])
		if f.memo.has("row") and i >= s[1] - 5 and i <= s[1] + 9:
			f.tap(s[1], f.memo.row)
	# On along the path, and a turn to the viewer for each new outfit.
	var way := Vector2.ZERO
	for s: Array in [[-30, 24], [54, 76], [102, 124], [150, 170]]:
		way.x += 0.34 * f.ease_in_out(s[0], s[0] + 6) * (1.0 - f.ease_in_out(s[1], s[1] + 6))
	for s: int in [30, 82, 130]:
		if i >= s and i < s + 3:
			way = Vector2(0.0, 0.12)
	f.stick(way)


# --- The soup --------------------------------------------------------------------------------

## What goes into the pot, and the frame of the tap that chooses it; half a beat later the main button lays it in.
const INTO := [[24, "plants:mushroom"], [36, "animals:roach"], [48, "plants:carrot"], [60, "plants:potato"]]


static func _soup(f: Film, i: int) -> void:
	var main = f.main
	var bag = main.hud.bag
	if f.first:
		_stage(f)
		_only(f, func() -> Array: return [bag])
	if i == 10:
		main.hud.open_prop(_near(main.placed, f, "campfire"))
	for t: Array in INTO:
		if i >= t[0] - 5 and i <= t[0] + 9:
			var at: int = main.character.inventory.slots.find_custom(func(s) -> bool: return s != null and s[0] == t[1])
			if i < t[0]:
				f.memo.cell = f.middle(bag.slots[at])
			f.tap(t[0], f.memo.cell)
		f.tap(t[0] + 6, f.middle(bag._use))
	f.tap(84, f.middle(bag.pot.cells[-1]) if i < 85 and not bag.pot.cells.is_empty() else Vector2(-99, -99))
	f.tap(96, f.middle(bag._use))
	if i == 108:
		main.hud.toggle_bag()
	if i <= 112:
		return
	# The pot boils over the flames, done by frame 144; a bowl of it into the hand, she sits down by the fire and eats.
	var fire := _near(main.session.placed, f, "campfire")
	var inv = main.host.player.inventory
	if i < 144 and not fire.items.works.is_empty():
		fire.items.work(0.001)
	var bowl := func(s) -> bool: return s != null and str(s[0]).begins_with("tools:pot_")
	if i == 144:
		main.net.request(Protocol.BAG_MOVE, [Placed.key_of(fire), fire.items.slots.find_custom(bowl), null])
	if i == 148:
		main.controls.put_in_hand(inv.slots[inv.slots.find_custom(bowl)][0], 0, false)
		main.hud.make_gesture("sit")
	if i == 168:
		main.host.player.vitals.satiety = 40.0
		main.net.request(Protocol.EAT, [inv.slots.find_custom(bowl)])


# --- The statue ------------------------------------------------------------------------------

static func _statue(f: Film, i: int) -> void:
	var main = f.main
	if f.first:
		_stage(f)
		for id: String in ["bear", "deer", "wolf", "fox", "moose", "owl", "boar", "ibex", "eagle", "rabbit"]:
			for shop in [main.workshop, main.host.workshop]:
				shop.knowledge.creatures["animals:" + id] = {"seen": 1}
		_only(f, func() -> Array: return [main.hud.sign_window])
	# Round to the side of it once it stands, to look it over.
	f.stick(Vector2(0.35, 0.0) * f.ease_in_out(90.0, 102.0) * (1.0 - f.ease_in_out(116.0, 128.0)) + (Vector2(0.0, -0.12) if i > 130 and i < 134 else Vector2.ZERO))
	f.tap(12, f.spot(Vector3(2.5, 0.8, -3.5)))
	if i == 13 and main.hud.sign_window == null:
		print("the tap opened no window")
		main.hud.open_sign(_near(main.placed, f, "stone_statue"))
	var w = main.hud.sign_window
	if w == null or not "beasts" in w:
		return
	if i < 41:
		f.memo.beast = f.middle(w._grid.get_child(w.beasts.find("animals:moose")))
	f.tap(36, f.memo.beast)
	f.tap(54, f.middle(_next(w)))
	f.memo.done = f.middle(w._done)
	f.tap(72, f.memo.done)


## The right arrow of the window's row of stones: the last button before «Carve».
static func _next(w: Node) -> Control:
	var found := w.find_children("*", "Button", true, false)
	return found[found.find(w._done) - 1]


# --- The trophies ----------------------------------------------------------------------------

## What goes up: the frame, the item, the board's cells off the player's first place.
const HANGS := [[18, "animals:yak_horns", -5], [36, "animals:ibex_horns", -3], [60, "animals:stag_antlers", 0], [84, "animals:moose_antlers", 3], [102, "animals:boar_tusks", 5]]


## Along the wall from board to board, a trophy up on each; then a step back and a turn to the viewer.
static func _trophies(f: Film, i: int) -> void:
	var main = f.main
	if f.first:
		_stage(f)
		_whiten(f)
		f.memo.way = [[-40, 0.0], [-10, -5.0]]
		for h: Array in HANGS:
			f.memo.way.append_array([[h[0] - 3, float(h[2])], [h[0] + 5, float(h[2])]])
		main.controls.put_in_hand(HANGS[0][1], 0, false)
	for k in HANGS.size():
		var h: Array = HANGS[k]
		if i == h[0]:
			for e: Dictionary in main.placed.things:
				var c: Vector3 = (main.placed.center(e) - f.home) / CELL
				if Placed.is_trophy_board(e) and Vector2(c.x, c.z).length() < 9.0 and absf(c.x - h[2]) < 1.1 and Placed.trophy_of(e).is_empty():
					main.player.work("reach", 0.4, main.placed.center(e))
					main.net.request(Protocol.PIN_TAP, [Placed.key_of(e)])
					break
		if i == h[0] + 6:
			main.controls.put_in_hand(HANGS[k + 1][1] if k + 1 < HANGS.size() else "", 0, false)
	var to: float = HANGS[-1][2]
	for k in range(1, f.memo.way.size()):
		if i < f.memo.way[k][0]:
			to = lerpf(f.memo.way[k - 1][1], f.memo.way[k][1], smoothstep(f.memo.way[k - 1][0], f.memo.way[k][0], i))
			break
	if i > 116:
		to = lerpf(HANGS[-1][2], 0.5, smoothstep(120.0, 156.0, i))
	var x: float = (main.player.position.x - f.home.x) / CELL
	var push := clampf((to - x) * 1.2, -0.8, 0.8)
	f.stick(Vector2(push, 0.0) if absf(to - x) > 0.08 else Vector2(0.0, 0.12) if i > 158 and i < 164 else Vector2.ZERO)


## The home's north wall plastered white inside, so that the boards read on it.
static func _whiten(f: Film) -> void:
	var w = f.main.world
	var at := Vector3i((f.home / CELL).floor())
	var logs := Mat.index("materials:log_wall")
	for x in range(-7, 8):
		for y in range(0, 6):
			var c := at + Vector3i(x, y, -5)
			if w.get_cell(c.x, c.y, c.z) == logs:
				w.set_cell(c.x, c.y, c.z, Mat.index("materials:whitewash"))
				f.main.actions.cell_changed.emit(c)
	var chunks = f.main.chunks
	chunks.build_around()
	for key: Vector2i in chunks.dirty_chunks.keys():
		chunks.build_chunk(key)
	while not chunks.paint_queue.is_empty():
		chunks._paint(chunks._next_paint())


# --- What every clip begins with ---------------------------------------------------------------

## The phone's layout, no message on the screen, a bag that slows no one, the newcomer's hints off.
static func _stage(f: Film) -> void:
	# A figure dressed anew is drawn at once, not over the next frames half dressed.
	RenderingServer.frame_pre_draw.connect(func() -> void:
		while f.main.player.dressing():
			f.main.player.build_step())
	f.phone()
	f.no_toasts()
	var craft = f.main.hud.bag.craft
	craft._start_marks()
	craft._marks.read_all(PackedStringArray(f.main.workshop.recipes().map(func(r: Dictionary) -> String: return "r:" + r.id)
		+ Content.records("guide").map(func(r: Dictionary) -> String: return "g:" + r.id)))
	f.main.settings.values.first_steps = false
	for who in [f.main.character, f.main.host.player]:
		who.inventory.heavy = false
		who.vitals.health = who.vitals.most
		who.vitals.stamina = 100.0


## Of the interface only the parts `parts` returns are drawn, whatever its fading does with the rest.
static func _only(f: Film, parts: Callable) -> void:
	var hud = f.main.hud
	RenderingServer.frame_pre_draw.connect(func() -> void:
		var keep: Array = parts.call()
		for c in hud.get_children():
			if c is CanvasItem:
				c.modulate.a = 1.0 if keep.any(func(k) -> bool: return k != null and (k == c or c.is_ancestor_of(k))) else 0.0)


## The thing named `item` (the end of its id) nearest the player's first place.
static func _near(placed, f: Film, item: String) -> Dictionary:
	var best := {}
	for e: Dictionary in placed.things:
		if str(e.item).ends_with(item) and (best.is_empty() or placed.center(e).distance_to(f.home) < placed.center(best).distance_to(f.home)):
			best = e
	return best


## Garment `item` out of the bag onto the player, as a tap on its slot of the body does.
static func _put_on(f: Film, item: String) -> void:
	var inv = f.main.host.player.inventory
	inv.wear(inv.slots.find_custom(func(s) -> bool: return s != null and s[0] == item))


static func _draw_ahead(f: Film, item: String) -> void:
	f.main.host.player.inventory.add(item, 1)
