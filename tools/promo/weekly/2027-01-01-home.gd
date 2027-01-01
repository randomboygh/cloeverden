extends RefCounted
## The shots of the themed video «Home» of 2027-01-01 (PRs #1992-#2082): tools/promo/make_weekly.py renders them through
## tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly video»). Keys as in tools/shot/shots.gd,
## the walks and doings of tools/shot/shot_company.gd; what only these scenes need (a room's walls and floor made over, tiles
## laid, baskets hung, a box wound up, the cat and the mouse) is done by the functions here (`film`). What happens falls on
## beats of 12 frames, the melody's own.

const Film := preload("res://tools/shot/film.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const BoardParty := preload("res://src/shared/game/people/board_party.gd")

const PhotoPoints := preload("res://src/client/ui/photo/photo_points.gd")

const CELL := WorldData.CELL

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16), high shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"weather": "clear", "warm": true, "settings": {"pixel_scale": 4}, "film_lead": 40, "run_up": 45, "no_marks": true,
	"beasts": [], "no_leaves": true}
## A room: a log home under a tiled roof, its floor x -6..6, z -4..3 round the player.
const ROOM := {"forest": true, "home": [15, 10]}

static var SHOTS := {
	# Carved doors and shutters (#2057): the shutters of a brick house open one after another, door and shutters take
	# one dye after another, the door opens and its owner comes out.
	"home-doors": CLIP.merged({"film": _doors, "time": 0.42, "season": 1, "at": [320, -316], "clear_trees": [-13, -18, 15, 30],
		"clear_leaves": true, "level": [-13, -18, 13, 14], "mow": [-13, -18, 13, 12], "houses": [["core:brick_house", 0, -9, {"parts": {"roof": "materials:roof_tiles"}}]],
		"pave": [["resources:path", -1, -6, 0, 12]],
		"looks": {"build": "normal", "skin": 3, "hair": "ponytail", "hair_colour": 4, "eyes": 2, "mouth": "smile"},
		"wear": [["tools:linen_shirt", "plants:dye_yellow"], ["tools:linen_trousers", "plants:dye_green"], "tools:high_boots"],
		"walks": [[-44, -30, [0.0, 5.0]], [6, 84, [-0.5, -3.6]]], "does": [[92, "face", [0, -1]], [118, "face", [0, 1]], [122, "gesture", "bow"]], "eye": {"at": [0, -4.5]}, "frames_every": 156}, true),
	# A mosaic floor laid over parquet (#2059, #2052) on the terrace of a white house: the medal first, then the stars round
	# it, tile by tile.
	"home-mosaic": CLIP.merged({"film": _mosaic, "time": 0.46, "season": 1, "at": [-212, -72], "clear_trees": [-13, -18, 15, 32],
		"clear_leaves": true, "level": [-13, -18, 13, 16], "mow": [-13, -18, 13, 14],
		"houses": [["core:house", 0, -9, {"parts": {"roof": "materials:roof_green", "wall": "materials:whitewash"}}]],
		"pave": [["materials:cut_stone", -7, -5, 6, -5], ["materials:cut_stone", -7, 6, 6, 6], ["materials:cut_stone", -7, -4, -7, 5], ["materials:cut_stone", 6, -4, 6, 5], ["materials:parquet", -6, -4, 5, 5]],
		"looks": {"build": "stocky", "skin": 6, "hair": "short", "hair_colour": 1, "eyes": 1, "beard": "goatee"},
		"wear": [["tools:bandana", "plants:dye_red"], ["tools:linen_shirt", "plants:dye_teal"], ["tools:linen_trousers", "plants:dye_brown"], "tools:moccasins"],
		"put": [["tools:barrel", [6.0, -5.0]], ["tools:wooden_bench", [-7.0, -5.0]]],
		"walks": [[-44, -30, [0.5, 3.0]], [14, 30, [-3.6, 3.2]], [34, 128, [-4.6, 0.6], [-4.6, -3.4], [3.6, -3.4], [3.6, 2.6], [1.0, 4.4]]],
		"eye": {"at": [-0.5, -3.0]}, "frames_every": 156}, true),
	# Hanging baskets (#2053): one after another on the posts of a timber house, a color each.
	"home-baskets": CLIP.merged({"film": _baskets, "time": 0.36, "season": 1, "at": [1164, -808], "clear_trees": [-13, -18, 15, 30],
		"clear_leaves": true, "level": [-13, -18, 13, 14], "mow": [-13, -18, 13, 12], "houses": [["core:timber_house", 0, -9]],
		"looks": {"build": "thin", "skin": 4, "hair": "braids", "hair_colour": 2, "eyes": 3, "face": "freckles", "mouth": "smile"},
		"wear": ["tools:straw_hat", ["tools:linen_shirt", "plants:dye_red"], ["tools:kilt", "plants:dye_blue"], "tools:sandals"],
		"walks": [[-44, -30, [-5.5, -2.6]], [20, 116, [5.0, -2.6]], [120, 138, [3.6, -1.6]]],
		"eye": {"at": [0.0, -6.0]}, "frames_every": 156}, true),
	# A picture of the photo mode put on a canvas (#2056): by a waterfall, «On a canvas», nearer, a frame, «Make».
	"home-photo": CLIP.merged({"film": _photo, "hud": true, "touch": true, "lang": "en", "time": 0.42, "season": 1, "at": [-1212, -1691], "step": Vector3(0.13, 0.0, 0.0), "facing": "s", "clear_trees": [-16, -12, 18, 34], "clear_leaves": true, "mow": [-10, -6, 10, 10],
		"looks": {"build": "thin", "skin": 3, "hair": "curls", "hair_colour": 1, "eyes": 3, "mouth": "smile"},
		"wear": [["tools:linen_shirt", "plants:dye_ochre"], ["tools:linen_trousers", "plants:dye_blue"], "tools:high_boots"],
		"eye": {"at": [0, -3]}, "photo": {"quiet": true}, "frames_every": 120}, true),
	# ... and hung on the wall of the hall among the others.
	"home-gallery": CLIP.merged(ROOM).merged({"film": _gallery, "time": 0.50, "season": 1, "at": [700, -900], "put": [["tools:fireplace", [6.0, 1.0], {"fuel": 400.0, "turn": 3}]],
		"looks": {"build": "thin", "skin": 3, "hair": "curls", "hair_colour": 1, "eyes": 3, "mouth": "smile"},
		"wear": [["tools:linen_shirt", "plants:dye_ochre"], ["tools:linen_trousers", "plants:dye_blue"], "tools:high_boots"],
		"walks": [[-44, -30, [3.4, 1.4]], [54, 80, [-1.0, 1.4]]], "does": [[86, "face", [0, -1]]], "eye": {"at": [0.0, -2.4]}, "frames_every": 132}, true),
	# A wicker armchair and a folding screen by the fire on a snowy day (#2051): the room fills up piece by piece, then the
	# owner sinks into the armchair.
	"home-chair": CLIP.merged(ROOM).merged({"film": _chair, "time": 0.44, "season": 3, "snow": 1.0, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0], "clear_glass": true, "at": [520, -900],
		"looks": {"build": "normal", "skin": 5, "hair": "wavy", "hair_colour": 6, "eyes": 4, "on_face": "glasses"},
		"wear": [["animals:wool_sweater", "plants:dye_green"], ["tools:leather_trousers", ""], "tools:fur_boots"],
		"put": [["tools:fireplace", [-1.0, -4.0], {"fuel": 2400.0}]],
		"walks": [[-44, -30, [0.0, 1.5]], [58, 82, [-2.5, 1.4]]],
		"eye": {"at": [0.0, -1.2]}, "frames_every": 156}, true),
	# A music box (#2071) on a candlelit table: wound up, it opens and its bird turns; the two of them dance to it.
	"home-box": CLIP.merged(ROOM).merged({"film": _box, "time": 0.725, "season": 2, "season_part": 0.3, "at": [600, -855],
		"looks": {"build": "thin", "skin": 2, "hair": "bun", "hair_colour": 3, "eyes": 2, "mouth": "smile"},
		"wear": [["tools:linen_shirt", "plants:dye_red"], ["tools:kilt", "plants:dye_purple"], "tools:sandals"],
		"put": [["tools:table", [-3.0, -2.0], {"top": ["tools:table_candle", "tools:table_vase", "", "tools:table_cups"], "top_lit": 1}], ["tools:table", [-1.0, -2.0], {"top": ["", "", "tools:music_box", ""]}],
			["tools:cupboard", [-6.0, -4.0]], ["tools:rug_large", [-2.0, 0.0], {"text": "made"}], ["tools:bookcase", [4.0, -4.0]]],
		"company": [{"name": "Kai", "at": [-4.6, 0.8], "face": [1, 0], "looks": {"build": "normal", "skin": 5, "hair": "curls", "hair_colour": 0, "eyes": 4, "mouth": "smile"},
			"gear": {"body": "tools:linen_shirt", "legs": "tools:linen_trousers", "feet": "tools:moccasins"},
			"dyes": {"body": "plants:dye_teal", "legs": "plants:dye_brown"}, "walks": [[40, 62, [-1.4, 1.5]]], "does": [[66, "face", [0, 1]], [72, "gesture", "dance_sway", 400]]}],
		"walks": [[-44, -24, [1.5, 0.8]], [36, 58, [1.3, 1.5]]], "does": [[-20, "face", [-1, 0]], [62, "face", [0, 1]], [72, "gesture", "dance_sway", 400]],
		"eye": {"at": [0.0, -1.2]}, "frames_every": 156}, true),
	# The house cat (#2048) at night: it creeps up on a mouse at the feeder, brings it to its owner by the fire and curls up on
	# the bed.
	"home-cat": CLIP.merged(ROOM).merged({"film": _cat, "time": 0.94, "moon": 0.5, "season": 1, "at": [450, -880],
		"looks": {"build": "normal", "skin": 4, "hair": "short", "hair_colour": 10, "eyes": 5, "beard": "goatee"},
		"wear": [["animals:wool_sweater", "plants:dye_blue"], ["tools:linen_trousers", "plants:dye_brown"], "tools:moccasins"],
		"put": [["tools:wooden_bed", [-5.0, -4.0], {"text": "plants:dye_red"}], ["tools:fireplace", [-1.0, -4.0], {"fuel": 2400.0}], ["animals:feeder", [4.0, -4.0]], ["tools:rug", [-1.0, 0.0]]],
		"walks": [[-44, -30, [0.0, 0.2]]], "eye": {"at": [0.0, -1.0]}, "frames_every": 288}, true),
}


# --- What the scenes share ----------------------------------------------------------

## The cell `x`, `y`, `z` off the one the player stood in before the walks of the clip.
static func _cell(f: Film, x: int, y: int, z: int) -> Vector3i:
	var from: Vector2 = f.tool._clip_from
	return Vector3i(floori(from.x) + x, floori(f.tool._clip_ground / CELL + 0.01) + y, floori(from.y) + z)


## The logs and the planks of the room round the player made over: `walls` and `floor` in their place.
static func _made_over(f: Film, walls: String, floor_of: String) -> void:
	var w = f.main.world
	var logs: int = Mat.index("materials:log_wall")
	var planks: int = Mat.index("materials:planks")
	for x in range(-8, 9):
		for z in range(-6, 6):
			for y in range(-1, 9):
				var c := _cell(f, x, y, z)
				var m: int = w.get_cell(c.x, c.y, c.z)
				if m == logs and walls != "":
					w.set_cell(c.x, c.y, c.z, Mat.index(walls))
				elif m == planks and y == -1 and floor_of != "":
					w.set_cell(c.x, c.y, c.z, Mat.index(floor_of))
	_redraw(f)


static func _redraw(f: Film) -> void:
	for dx in range(-16, 17, 8):
		for dz in range(-16, 17, 8):
			f.main.chunks.on_cell_changed(_cell(f, dx, 0, dz))
	f.tool._catch_up()


## The hands at work at the spot `x`, `z` cells off.
static func _reach(f: Film, x: float, z: float) -> void:
	f.main.player.work("reach", 0.5, (Vector3(_cell(f, 0, 0, 0)) + Vector3(x + 0.5, 0.5, z + 0.5)) * CELL)


# --- The scenes -----------------------------------------------------------------------

const DYES: Array[String] = ["plants:dye_blue", "plants:dye_red", "plants:dye_green"]


static func _doors(f: Film, i: int) -> void:
	var placed = f.main.session.placed
	if f.first:
		f.memo.windows = []
		for e: Dictionary in placed.things.duplicate():
			var off: Vector3i = e.cell - _cell(f, 0, 0, 0)
			if Vector2(off.x, off.z).length() > 16.0:
				continue
			print("HOUSE ", e.item, " ", off, " ", e.get("turn"))
			if e.item == "tools:door_2x3":
				placed._remove(e)
				for dx in 2:
					f.main.world.set_cell(e.cell.x + dx, e.cell.y + 2, e.cell.z, Mat.index("materials:cut_stone"))
				f.memo.door = placed.put("tools:carved_door_sun_2x2", e.cell, {"turn": 0, "text": DYES[0]})
			elif e.item == "tools:window_2x2" and off.z > -8 and e.get("turn", 0) % 2 == 0:
				var k: int = f.memo.windows.size()
				f.memo.windows.append(placed._renew(e, {"shutters": {"id": "tools:carved_shutters_" + ["vine", "sun", "rhomb"][k % 3],
					"dye": DYES[0], "shut": true, "back": e.get("turn", 0) == 2}}))
		_redraw(f)
	for k in f.memo.windows.size():
		if i == 12 + 12 * k:
			var e: Dictionary = f.memo.windows[k]
			e.shutters = e.shutters.merged({"shut": false}, true)
			placed.opened.emit(e)
	for n in [1, 2]:
		if i == 36 + 24 * n:
			for k in f.memo.windows.size():
				var e: Dictionary = f.memo.windows[k]
				f.memo.windows[k] = placed._renew(e, {"shutters": e.shutters.merged({"dye": DYES[n]}, true)})
			f.memo.door = placed._renew(f.memo.door, {"text": DYES[n]})
	if i == 108:
		f.memo.door.open = true
		placed.opened.emit(f.memo.door)


## The tiles of the floor in the order they are laid: [item, its pattern, x, z].
static func _tiles() -> Array:
	var out := [["tools:mosaic_large", 0, -2, -2]]
	for c: Vector2i in [Vector2i(-2, 2), Vector2i(-4, 2), Vector2i(-4, 0), Vector2i(-4, -2), Vector2i(-4, -4), Vector2i(-2, -4),
			Vector2i(0, -4), Vector2i(2, -4), Vector2i(2, -2), Vector2i(2, 0), Vector2i(2, 2), Vector2i(0, 2)]:
		out.append(["tools:mosaic", 0, c.x, c.y])
	return out


static func _mosaic(f: Film, i: int) -> void:
	var tiles := _tiles()
	for k in tiles.size():
		if i == (12 if k == 0 else 24 + 9 * k):
			var t: Array = tiles[k]
			f.main.session.placed.put(t[0], _cell(f, t[2], -1, t[3]), {"turn": 0, "text": Picture.patterns_of(t[0])[t[1]]})
			_reach(f, t[2] + 1.0, t[3] + 1.0)


static func _baskets(f: Film, i: int) -> void:
	var kinds := ["", "_blue", "_red", "_yellow"]
	var xs := [-5, -2, 1, 4]
	for k in kinds.size():
		if i == 24 + 24 * k:
			f.main.session.placed.put_light("plants:hanging_basket" + kinds[k], _cell(f, xs[k], 3, -5), 0.0, 0, 1)
			_reach(f, xs[k], -5.0)


## The picture of `home-photo` as it was sent to its canvas, for `home-gallery` to hang.
const PHOTO := "res://tools/promo/weekly/2027-01-01-home.photo.txt"


static func _photo(f: Film, i: int) -> void:
	var ph = f.main.hud.photo
	if f.first:
		f.phone()
		f.no_toasts()
		f.main.settings.values.first_steps = false
		f.main.hud.toasts.visible = false
		for g: Array in [["tools:canvas_huge", 1], ["plants:dye_red", 1], ["plants:dye_yellow", 1], ["plants:dye_blue", 1]]:
			f.main.host.player.inventory.add(g[0], g[1])
		for b in ph._bar.find_children("*", "Button", true, false):
			if b.tooltip_text == "[photo_print]":
				f.memo.print = b
	if i < 18:
		f.tap(15, Film.middle(f.memo.print))
	var w = ph.print_window
	if w == null:
		return
	f.tap(36, Film.middle(w._nearer))
	f.tap(66, Film.middle(w._swatches[5]))
	f.tap(84, Film.middle(w._make))
	if i > 84 and not f.memo.has("sent"):
		for s in f.main.host.player.inventory.slots:
			if s != null and s[0] == "tools:canvas_huge" and Inventory.text_of(s) != "":
				f.memo.sent = Inventory.text_of(s)
				FileAccess.open(PHOTO, FileAccess.WRITE).store_string(f.memo.sent)
				print("SENT ", i, " ", f.memo.sent.length())


## Canvas `item` with the picture of file `path` (one of the README's) round `middle`, in frame `frame`.
static func _print(item: String, path: String, middle: Vector2, frame: int) -> String:
	var img := PhotoPoints.native(Image.load_from_file(path), 4.0)
	var points := Picture.size_of(item)
	return Picture.clean(item, PhotoPoints.text_of(PhotoPoints.cut(img, points, minf(img.get_width() / float(points.x), img.get_height() / float(points.y)), middle), frame))


static func _gallery(f: Film, i: int) -> void:
	if f.first:
		_hall(f, 6, "materials:brick", "materials:parquet_rows")
		f.memo.hung = [["tools:canvas_tall", 4, _print("tools:canvas_tall", "res://docs/media/fog-forest.png", Vector2(0.8, 0.5), 5)],
			["tools:canvas_huge", -5, FileAccess.get_file_as_string(PHOTO)]]
	for k in 2:
		if i == [12, 48][k]:
			var h: Array = f.memo.hung[k]
			f.main.session.placed.put(h[0], _cell(f, h[1], 0, -4), {"turn": 0, "text": h[2]})
			_reach(f, h[1], -4.0)


## The room round the player made a hall: walls `high` cells high of `walls`, a flat ceiling, its floor of `floor_of`.
static func _hall(f: Film, high: int, walls: String, floor_of: String) -> void:
	var w = f.main.world
	for x in range(-8, 9):
		for z in range(-6, 6):
			var inside := absi(x) <= 7 and z >= -5 and z <= 4
			for y in range(3, 11):
				var c := _cell(f, x, y, z)
				var m := Mat.AIR
				if inside and y < high and (absi(x) == 7 or z == -5 or z == 4):
					m = Mat.index("materials:log_wall")
				elif inside and y == high:
					m = Mat.index("materials:roof_tiles")
				w.set_cell(c.x, c.y, c.z, m)
	f.main.roof.build(w)
	_made_over(f, walls, floor_of)


static func _chair(f: Film, i: int) -> void:
	var placed = f.main.session.placed
	if f.first:
		_made_over(f, "materials:whitewash", "materials:parquet_steps")
	for t: Array in [[12, "tools:rug_large", -2, 0, {"text": "made"}], [21, "tools:wicker_screen", 3, -2, {"text": DYES[2]}], [30, "tools:wicker_screen", -5, -2, {"text": DYES[2]}],
			[39, "tools:wicker_chair", 2, 0, {"text": DYES[2]}], [48, "tools:wicker_chair", -3, 0, {"text": DYES[2]}]]:
		if i == t[0]:
			f.memo.chair = placed.put(t[1], _cell(f, t[2], 0, t[3]), t[4])
	if i == 88 or i == 89:
		# Who sits down takes the camera along for a frame.
		f.tool._before_draw(f.tool._hold_view)
	if i == 88:
		# The ways of `walks` would lift them off the seat again.
		f.main.bot = null
		f.main.gathering.gather({"prop": f.main.placed.at(f.memo.chair.cell)})


static func _box(f: Film, i: int) -> void:
	if f.first:
		_made_over(f, "", "materials:parquet_rows")
		for e: Dictionary in f.main.session.placed.things:
			if "tools:music_box" in e.get("top", []) and Vector3(e.cell).distance_to(Vector3(_cell(f, 0, 0, 0))) < 8.0:
				f.memo.table = e.key
	if i == 18:
		_reach(f, -0.5, -1.0)
	if i == 24:
		f.main.session.placed.set_tune(f.main.session.placed.by_key(f.memo.table), 2, {"at": Time.get_ticks_msec() / 1000.0 + 600.0, "run": BoardParty.RUN})


static func _add(f: Film, kind: String, x: float, z: float, tint := 0):
	var life = f.main.session.wildlife
	var a = life._add(kind, (Vector3(_cell(f, 0, 0, 0)) + Vector3(x + 0.5, 0.0, z + 0.5)) * CELL, tint)
	a.hunger = 0.1
	a.thirst = 0.0
	return a


static func _house_cat(f: Film, x: float, z: float, tint: int):
	var life = f.main.session.wildlife
	var a = _add(f, "animals:house_cat", x, z, tint)
	a.owner = f.main.host.player.id
	a.stay = f.home
	a.food = 1.0
	a.drink = 1.0
	a.stroked_at = -INF
	life.Bonds.begin(a, life._now(), life.animals, 0.8)
	f.main.session.yard.tell(a)
	return a


static func _cat(f: Film, i: int) -> void:
	var from: Vector3 = Vector3(_cell(f, 0, 0, 0)) * CELL
	var life = f.main.session.wildlife
	# The setting «fight effects» off: the camera takes the cat after its mouse for a beast after the player.
	f.main.fight_fx.strength = 0
	if f.first:
		life.placed = f.main.session.placed
		life.density = 0.0
		f.main.session.cats._mice.clear()
		f.memo.cat = _house_cat(f, -5.0, 2.0, 1)
		f.memo.mouse = _add(f, "animals:mouse", 4.5, -1.6)
	if i < 10:
		for a in [f.memo.cat, f.memo.mouse]:
			a.think = 1.0
			a.target = a.pos
			a.state = "sit" if a == f.memo.cat else "wander"
	elif i == 10:
		f.memo.cat.think = 0.0
	if i % 12 == 0 and f.memo.has("cat"):
		var a = f.memo.cat
		print("CAT %d %s %s %s %.1f %.1f  mouse %s %.1f %.1f" % [i, a.state, a.cause, a.carries, (a.pos.x - from.x) / CELL, (a.pos.z - from.z) / CELL,
			f.memo.mouse.gone, (f.memo.mouse.pos.x - from.x) / CELL, (f.memo.mouse.pos.z - from.z) / CELL])
