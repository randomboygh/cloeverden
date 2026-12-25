extends RefCounted
## The shots of the themed video «Interface» of 2026-12-22 (the interface's novelties of PRs #1440-#1625):
## tools/promo/make_weekly.py renders them through tools/shot.gd `--shots`, one Godot run each
## (tools/promo/README.md, «The weekly video»). Keys as in tools/shot/shots.gd; each clip is played by a function
## here (`film`, tools/shot/film.gd): the stick, the taps, the pointer, the day. The interface is in the picture,
## laid out as on a phone 1200 pixels wide (a whole ×3), the world at ×7. 24 frames a second (the week's `fps`).

const Film := preload("res://tools/shot/film.gd")
const Content := preload("res://src/shared/content/content.gd")

## What every scene has: the interface shown, the land settled first, close up (×7 on 9:16), high-quality shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": true, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"touch": true, "warm": true, "settings": {"pixel_scale": 4}}
## What is in the bag: a day's things, well under its weight.
const BAG := [["tools:stone_axe", 1], ["tools:flint_knife", 1], ["plants:raspberry", 12], ["plants:apple", 5],
	["tools:torch", 3], ["tools:waterskin_full", 1], ["animals:roasted_meat", 3], ["tools:fishing_rod", 1],
	["plants:carrot", 6], ["plants:mushroom", 4], ["resources:fiber", 8], ["tools:lantern", 1], ["materials:cord", 6],
	["plants:grain", 5], ["resources:flint", 4], ["tools:drum", 1]]
## The bag of the pinned recipe's scene: of the stone axe's things only the cord is there.
const PIN_BAG := [["tools:flint_knife", 1], ["plants:raspberry", 12], ["plants:apple", 5], ["tools:torch", 3],
	["tools:waterskin_full", 1], ["animals:roasted_meat", 3], ["tools:fishing_rod", 1], ["plants:carrot", 6],
	["materials:cord", 3], ["plants:mushroom", 4], ["tools:lantern", 1]]
## The bag of the dyes' scene: its first row stays as it is when the bag is sorted; eight dyes among other things.
const DYE_BAG := [["tools:stone_axe", 1], ["tools:flint_knife", 1], ["plants:raspberry", 12], ["plants:apple", 5],
	["tools:torch", 3], ["tools:waterskin_full", 1], ["resources:fiber", 30], ["materials:cord", 6],
	["plants:mushroom", 4], ["plants:dye_blue", 3], ["tools:drum", 1], ["plants:dye_yellow", 3], ["plants:carrot", 6],
	["plants:dye_pink", 3], ["plants:dye_red", 3], ["tools:straw_hat", 1], ["plants:dye_violet", 3], ["materials:planks", 4],
	["animals:roasted_meat", 3], ["plants:dye_green", 3], ["tools:lantern", 1], ["plants:dye_ochre", 3],
	["plants:carrot_seeds", 9], ["plants:dye_teal", 3], ["resources:stone", 2]]

## The world of the cave's scene (the options of a world, WorldOptions): many caves of the wide shape.
const CAVE_WORLD := {"size": 1, "water": 1, "mountains": 1, "rivers": 1, "biomes": 1, "caves": 2, "relief": 1,
	"climate": 1, "cave_shape": 2, "landscape": 1, "slopes": 1, "shores": 1, "hillsides": 1, "edges": 1, "grounds": 1,
	"islands": 1, "banks": 1, "swamps": 1, "drylands": 1, "springs": 1, "start": 0}
## The way through the ruby cave, cells off the start: down the first hall, by the passage and up into the second one.
const CAVE_WAY := [Vector2(0, 0), Vector2(1, 2), Vector2(1, 7), Vector2(4, 10), Vector2(7, 12), Vector2(17, 12),
	Vector2(19, 10), Vector2(22, 10), Vector2(22, 7), Vector2(26, 2), Vector2(30, -2), Vector2(36, -5)]

static var SHOTS := {
	"if-cave": {"film": _cave, "world": [20261018, CAVE_WORLD], "at": [-537, 199], "y": 3,
		"time": 0.42, "season": 1, "weather": "clear",
		"looks": {"build": "thin", "figure": "curvy", "skin": 4, "hair": "braids", "hair_colour": 1, "eyes": 4, "face": "freckles"},
		"wear": [["animals:wool_hat", "plants:dye_white"], ["animals:wool_sweater", "plants:dye_teal"], ["tools:linen_trousers", "plants:dye_brown"], "tools:high_boots"],
		"bag": true, "close_bag": true, "fill": BAG, "hold": ["tools:torch", ""],
		"frames_every": 168}.merged(CLIP),
	"if-pin": {"film": _pin,
		"time": 0.34, "season": 0, "weather": "clear", "place": "meadow", "find": "lawn", "find_margin": 6,
		"looks": {"build": "normal", "figure": "bust", "skin": 2, "hair": "long", "hair_colour": 5, "eyes": 3, "face": "freckles"},
		"wear": ["plants:flower_wreath", ["tools:fiber_tunic", "plants:dye_white"], ["tools:kilt", "plants:dye_blue"], "tools:sandals"],
		"bag": true, "close_bag": true, "fill": PIN_BAG, "clear_trees": [-9, -6, 34, 14], "mow": [-14, -3, 32, 5],
		"plant": [["plants:cherry", 4, -7], ["plants:apple", 13, -6], ["plants:plum", 24, -6]],
		"drops": [["resources:flint", 8.4, 0.5], ["resources:branch", 12.4, -0.5], ["resources:branch", 16.7, 0.6]],
		"put": [["tools:workbench", [26.0, -2.0]], ["tools:chest", [29.0, -2.0]], ["tools:barrel", [24.0, -3.0]]],
		"frames_every": 166}.merged(CLIP),
	"if-walk": {"film": _walk,
		"time": 0.42, "season": 1, "weather": "clear", "place": "birch_grove", "forest": true, "cabin": true, "no_lights": true,
		"step": Vector3(8.5, 0.0, 0.0),
		"looks": {"build": "stocky", "skin": 5, "hair": "bald", "hair_colour": 1, "eyes": 1, "face": "beard"},
		"wear": [["tools:bandana", "plants:dye_red"], ["tools:linen_shirt", "plants:dye_white"], ["tools:linen_trousers", "plants:dye_blue"], "tools:moccasins"],
		"hands": {"tool": "tools:stone_axe", "facing": "n"},
		"bag": true, "close_bag": true, "fill": BAG,
		"clear_trees": [-12, -17, 14, 24], "level": [-8, -2, 12, 8], "plant": [["plants:apple", 0, -13]],
		"mow": [-14, -20, 14, 6],
		"garden": {"fence": [-6, -9, 4, -3], "wicket": [-1, -3], "cut": [-14, -18, 12, 6]},
		"ripe_beds": [[-4, -8, 7, 1, "plants:carrot_seeds"], [-4, -6, 7, 2, "plants:pumpkin_seeds"]],
		"frames_every": 166}.merged(CLIP),
	"if-glint": {"film": _glint,
		"clock": 0.17, "time": 0.25, "season": 1, "weather": "clear", "place": "birch_grove", "woods": true, "moon": 0.5,
		"looks": {"build": "thin", "figure": "straight", "skin": 0, "hair": "bun", "hair_colour": 3, "eyes": 4, "on_face": "glasses"},
		"wear": ["tools:straw_hat", ["tools:fiber_tunic", "plants:dye_teal"], ["tools:linen_trousers", "plants:dye_brown"], "tools:bast_shoes"],
		"clear_trees": [-9, -6, 9, 22], "mow": [-7, -6, 7, 6],
		"put": [["tools:tent", [-3.0, -3.0]], ["core:campfire", [2.0, -1.0], {"fuel": 2000.0}]],
		"bag": true, "close_bag": true, "fill": BAG,
		"frames_every": 154}.merged(CLIP),
	"if-mouse": {"film": _mouse, "touch": false, "ui_size": 4,
		"time": 0.45, "season": 1, "weather": "clear", "forest": true, "edge": true,
		"looks": {"build": "normal", "skin": 7, "hair": "curls", "hair_colour": 0, "eyes": 1, "face": "stubble"},
		"wear": ["tools:leather_hat", ["tools:linen_shirt", "plants:dye_red"], "tools:leather_trousers", "tools:high_boots"],
		"bag": true, "close_bag": true, "fill": BAG,
		"hold": ["", "tools:stone_axe"], "step": Vector3(0.5, 0.0, 0.5), "clear_trees": [-9, -7, 9, 14], "plant": [["plants:birch", -2, -2]], "bushes": [["plants:raspberry", 3, -1]],
		"put": [["tools:chest", [2.0, 2.0]]],
		"frames_every": 154}.merged(CLIP),
	"if-fog": {"film": _fog,
		"time": 0.262, "clock": 0.262, "season": 2, "weather": "partly_cloudy", "place": "maple_wood", "woods": true,
		"looks": {"build": "normal", "figure": "bust", "skin": 3, "hair": "bob", "hair_colour": 2, "eyes": 2, "face": "blush"},
		"wear": [["tools:fiber_hat", "plants:dye_white"], ["animals:poncho", "plants:dye_blue"], "tools:leather_trousers", "tools:high_boots"],
		"bag": true, "close_bag": true, "fill": BAG, "hold": ["tools:lantern", ""],
		"clear_trees": [-9, -2, 24, 24], "clear_path": [4, 20, 3], "mow": [-4, -3, 22, 4],
		"put": [["core:campfire", [8.0, -1.0], {"fuel": 2000.0, "near": 2}]],
		"frames_every": 142}.merged(CLIP),
	"if-dyes": {"film": _dyes, "settings": {"pixel_scale": 4, "low_windows": 2},
		"time": 0.42, "season": 1, "weather": "clear", "place": "meadow", "clear_trees": [-9, -6, 9, 14],
		"looks": {"build": "thin", "figure": "bust", "skin": 6, "hair": "mohawk", "hair_colour": 11, "eyes": 5, "on_face": "earrings"},
		"wear": [["tools:fiber_tunic", "plants:dye_violet"], ["tools:linen_trousers", "plants:dye_white"], "tools:sandals", "tools:leather_bag"],
		"bag": true, "fill": DYE_BAG, "slot": -1, "film_lead": 60, "frames_every": 142}.merged(CLIP),
	"if-clock": {"film": _clock, "settings": {"pixel_scale": 4, "fade_hud": 2},
		"time": 0.70, "season": 1, "weather": "clear", "forest": true, "cabin": true, "cabin_front": -3, "house_beds": [6, -3],
		"looks": {"build": "stocky", "figure": "straight", "skin": 1, "hair": "short", "hair_colour": 1, "eyes": 2, "face": "moustache"},
		"wear": [["tools:linen_shirt", "plants:dye_green"], ["tools:linen_trousers", "plants:dye_ochre"], "tools:moccasins"],
		"bag": true, "close_bag": true, "fill": BAG,
		"frames_every": 226}.merged(CLIP),
}


## By torchlight through a cave: a tap on the small map opens the large one, and it draws the passage and the hall as the
## player walks on.
static func _cave(f: Film, i: int) -> void:
	var hud = f.main.hud
	if f.first:
		_stage(f)
		f.main.settings.set_value("minimap_size", 2)
		hud.toasts.visible = false
		_seen_before(f, 40)
		# The torch in the hand from the first frame on.
		while f.main.player.dressing():
			f.main.player.build_step()
	f.stick(f.towards(CAVE_WAY, 1.6) * (0.66 + 0.2 * f.ease_in_out(62, 74)) * f.ease_in_out(-20, -4))
	if i == 59:
		hud.map_view.zoom_index = 7
	f.tap(60, f.middle(hud.minimap))


## Puts on the map the cave the player has come through: its cells up to `far` west of the start.
static func _seen_before(f: Film, far: int) -> void:
	var w = f.main.world
	var mm = f.main.hud.minimap
	var start := Vector3i(floori(f.home.x / 0.5), f.main.player.level(), floori(f.home.z / 0.5))
	var todo: Array[Vector3i] = [start]
	var seen := {start: true}
	var next := 0
	while next < todo.size():
		var c := todo[next]
		next += 1
		if posmod(c.x, 3) == 0 and posmod(c.z, 3) == 0:
			mm.caves._looked = Vector3i(0, -1000, 0)
			mm.caves.look(w, c.x, c.y, c.z)
			mm.caves.step(1 << 40)
		for d: Vector2i in mm.CaveMap.SIDES:
			for dy in [0, 1, -1]:
				var n := Vector3i(c.x + d.x, c.y + dy, c.z + d.y)
				if n.x > start.x or n.x < start.x - far or absi(n.z - start.z) > far or seen.has(n):
					continue
				if w.get_cell(n.x, n.y, n.z) == 0 and w.get_cell(n.x, n.y + 1, n.z) == 0 and w.get_cell(n.x, n.y - 1, n.z) != 0 \
						and mm.CaveMap.in_cave(w, n.x, n.y, n.z):
					seen[n] = true
					todo.append(n)
	mm.caves._looked = Vector3i(0, -1000, 0)
	mm.set_level(w, Vector2i(start.x, start.z), start.y)
	mm.flush()


## A recipe pinned in the corner: on the way home the player picks up what it lacks, and its lines turn green one by one,
## the workbench's as they come up to it.
static func _pin(f: Film, _i: int) -> void:
	if f.first:
		_stage(f)
		f.main.settings.set_value("pickup", 0)
		f.main.hud.pinned._restored = true
		f.main.hud.pinned._show("tools:stone_axe")
		f.main.hud.toasts.visible = false
	f.stick(Vector2(0.54 * (f.ease_in_out(-6, 12) - f.ease_in_out(118, 134)), 0.0))
	f.main.hud.pinned.look()


## A tap on a tree behind the garden: the player goes round the fence to it and fells it.
static func _walk(f: Film, i: int) -> void:
	if f.first:
		_stage(f)
		f.memo.tree = f.trunk(0.0, -13.0)
		f.main.host.player.haste = 2.4
	f.tap(16, f.main.view.screen_of(f.memo.tree))
	if i > 18 and not f.memo.has("there") and not f.main.controls.tap_walk.walking():
		f.memo.there = i
	if f.memo.has("there"):
		f.hold(f.memo.there + 6, 164, f.middle(f.main.hud.action_button))


## The day's time at the clip's frames: slower while the sun is low, faster over noon.
const DAY := [[0, 0.165], [40, 0.29], [84, 0.72], [122, 0.875], [154, 1.05]]


## A day and the night after it in five seconds: the glint goes along the frames as the sun and the moon do.
static func _glint(f: Film, i: int) -> void:
	if f.first:
		_stage(f)
		f.main.hud.make_gesture("sit")
	f.day(f.along(DAY, i))


## On a PC the pointer rests on a tree, a chest and a bush: the hint over the hotbar says what each button does.
static func _mouse(f: Film, _i: int) -> void:
	if f.first:
		_stage(f, false)
		f.key(KEY_ALT, true)
		f.memo.tree = f.trunk(-2.0, -2.0)
	var stops := [f.spot(Vector3(-7.0, 0.0, 4.0)), f.main.view.screen_of(f.memo.tree), f.spot(Vector3(3.0, 0.5, -1.0)), f.spot(Vector3(2.0, 0.5, 2.0))]
	var at: Vector2 = stops[0]
	for k in 3:
		at = at.lerp(stops[k + 1], f.ease_in_out(2.0 + k * 48.0, 20.0 + k * 48.0))
	f.point(at)
	f.click(84, at)


## Dusk in an autumn wood: the fog comes in to the screen's edges and the lights begin to glow; a stroll to the fire.
static func _fog(f: Film, _i: int) -> void:
	if f.first:
		_stage(f)
	f.stick(Vector2(0.2 * (1.0 - f.ease_in_out(70.0, 96.0)), 0.0))
	var k := f.ease_in_out(4.0, 84.0)
	f.fog(0.86 * k, 3.0 * k)
	f.main.view.grade_mat.set_shader_parameter("soft_glow", 0.6 * f.ease_in_out(50.0, 96.0))


## The bag sorted, the dyes a row of the rainbow; then the same row in crafting, and a tunic trying the colors on.
static func _dyes(f: Film, _i: int) -> void:
	var bag = f.main.hud.bag
	if f.first:
		_stage(f)
		# The bag keeps no order so far: a tap on the switch brings it.
		f.main.settings.set_bag_switch("auto", 0)
		f.main.host.workshop.knowledge._known["tools:fiber_tunic"] = true
		f.main.workshop.knowledge._known["tools:fiber_tunic"] = true
		bag.show_tab("craft")
	if f.frame == -30:
		bag.craft._marks.read_all(PackedStringArray(bag.craft._cells.keys().map(func(id: String) -> String: return "r:" + id)))
		bag.craft.choose_recipe("tools:fiber_tunic")
		bag.show_tab("bag")
	f.tap(16, f.middle(bag.switches.buttons.sort))
	f.tap(52, f.middle(bag._craft_tab))
	var cells: Array = bag.craft._dye_cells.get_children()
	for k in 4:
		var n: int = [1, 3, 6, 8][k]
		if n < cells.size():
			f.tap(68 + k * 16, f.middle(cells[n]))


## Left alone, the interface fades, then the world goes to thin outlines behind the time, the player white.
static func _clock(f: Film, i: int) -> void:
	if f.first:
		_stage(f)
		f.device_time(21, 45)
	f.leave_alone(0 if i < 12 else (1 if i < 34 else 2))


## What every clip begins with: the phone's layout, no message on the screen, a bag that slows no one and names only the
## hotbar's row as locked (the game's «favourites» is spelled the British way), no recipe and no article of the book new,
## the newcomer's hints off.
static func _stage(f: Film, phone := true) -> void:
	if phone:
		f.phone()
	f.no_toasts()
	f.main.settings.set_bag_switch("lock", 1)
	var craft = f.main.hud.bag.craft
	craft._start_marks()
	craft._marks.read_all(PackedStringArray(f.main.workshop.recipes().map(func(r: Dictionary) -> String: return "r:" + r.id)
		+ Content.records("guide").map(func(r: Dictionary) -> String: return "g:" + r.id)))
	f.main.settings.values.first_steps = false
	f.main.character.inventory.heavy = false
	f.main.host.player.inventory.heavy = false
