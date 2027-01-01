extends RefCounted
## The shots of the themed video «Together» of 2027-01-01 (PRs #1992-#2082): tools/promo/make_weekly.py renders them
## through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly video»). Keys as in
## tools/shot/shots.gd, the company's in tools/shot/shot_company.gd; what only these scenes need (a picture drawn by a
## finger, a melody danced to, lanterns let go) is done by the functions here (`film`), which come after the company's
## step of each frame. Everything falls on beats of 12 frames, the melody's own.

const Film := preload("res://tools/shot/film.gd")
const Blueprints := preload("res://src/shared/content/blueprints.gd")
const ServerTime := preload("res://src/client/net/server_time.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Poker := preload("res://src/shared/game/people/poker_rules.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

const CELL := WorldData.CELL
## The number of the first of the company (shot_company.gd), and the player's in the functions here.
const FIRST := 10
const ME := -1

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16), high shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"warm": true, "ui_size": 4, "settings": {"pixel_scale": 4}, "film_lead": 6, "run_up": 45, "no_marks": true}

## The friends of the video, dressed for each scene.
const NORA := {"build": "thin", "skin": 3, "hair": "braids", "hair_colour": 5, "eyes": 3, "eye_shape": "lashes", "mouth": "smile", "face": "freckles"}
const THEO := {"build": "stocky", "skin": 4, "hair": "short", "hair_colour": 2, "eyes": 1, "mouth": "smile", "beard": "wide_beard"}
const IRIS := {"build": "normal", "skin": 6, "hair": "two_buns", "hair_colour": 0, "eyes": 6, "eye_shape": "big", "mouth": "open"}
const JACK := {"build": "normal", "skin": 3, "hair": "wavy", "hair_colour": 3, "eyes": 4, "mouth": "smile"}
const MAYA := {"build": "thin", "skin": 5, "hair": "pigtails", "hair_colour": 13, "eyes": 2, "eye_shape": "lashes", "mouth": "smile"}
const OTTO := {"build": "stocky", "skin": 7, "hair": "dreads", "hair_colour": 0, "eyes": 1, "mouth": "smile", "beard": "goatee"}

## The picture on the wall, as a finger draws it: [ink (1 chalk, 2 charcoal, 3 ochre), the brush's width, its points...] on
## a canvas of 96 by 48 points.
const PICTURE := [
	[2, 2, [4, 45], [91, 45]],
	# The house.
	[2, 2, [6, 44], [6, 27], [24, 27], [24, 44]],
	[3, 2, [3, 27], [15, 15], [27, 27], [3, 27]],
	[2, 2, [12, 44], [12, 35], [17, 35], [17, 44]],
	# Three friends hand in hand.
	[2, 2, [39, 15], [43, 17], [43, 21], [39, 23], [35, 21], [35, 17], [39, 15]],
	[2, 2, [39, 24], [39, 35], [35, 44]], [2, 2, [39, 35], [43, 44]],
	[1, 2, [54, 15], [58, 17], [58, 21], [54, 23], [50, 21], [50, 17], [54, 15]],
	[1, 2, [54, 24], [48, 37], [60, 37], [54, 24]], [1, 2, [52, 38], [52, 44]], [1, 2, [56, 38], [56, 44]],
	[3, 2, [69, 15], [73, 17], [73, 21], [69, 23], [65, 21], [65, 17], [69, 15]],
	[3, 2, [69, 24], [69, 35], [65, 44]], [3, 2, [69, 35], [73, 44]],
	[2, 2, [32, 33], [39, 27], [46, 32]], [1, 2, [46, 32], [54, 28], [62, 32]], [3, 2, [62, 32], [69, 27], [76, 33]],
	# A heart over them and the sun.
	[3, 2, [54, 11], [48, 5], [48, 2], [51, 1], [54, 4], [57, 1], [60, 2], [60, 5], [54, 11]],
	[1, 3, [83, 6], [87, 8], [87, 12], [83, 14], [79, 12], [79, 8], [83, 6]],
	[1, 2, [83, 1], [83, 3]], [1, 2, [91, 10], [93, 10]], [1, 2, [83, 18], [83, 20]], [1, 2, [73, 10], [75, 10]],
]
## The points a finger goes a frame as it draws, and the frames between two strokes.
const PACE := 6.6

const SHIRT := "tools:linen_shirt"
const TROUSERS := "tools:linen_trousers"
const KILT := "tools:kilt"
const BOOTS := "tools:high_boots"
const SHOES := "tools:moccasins"
const SANDALS := "tools:sandals"


static func _friend(called: String, looks: Dictionary, at: Array, face: Array, gear: Dictionary, dyes: Dictionary, more := {}) -> Dictionary:
	return {"name": called, "at": at, "face": face, "looks": looks, "gear": gear, "dyes": dyes}.merged(more)


static func _dances(name: Array, from := -40) -> Array:
	var out := [[from, "gesture", name[0], 900]]
	for k in range(1, name.size()):
		out.append([48 * k + 12, "gesture", name[k], 900])
	return out


static var SHOTS := {
	# A picture drawn by a finger on a long wall (#2055): a house, three friends hand in hand, the sun; the two others come to
	# see it.
	"together-draw": CLIP.merged({"film": _draw, "hud": true, "hud_only": [], "touch": true, "time": 0.44, "season": 1, "weather": "clear", "at": [928, -1168],
		"clear_trees": [-16, -24, 16, 30], "clear_leaves": true, "level": [-14, -22, 14, 14], "mow": [-14, -22, 14, 14],
		"pave": [["resources:path", -14, -4, 14, 0]],
		"houses": [["core:well_roof", 6, 8]], "plant": [["plants:linden", -11, 9]],
		"put": [["tools:barrel", [-7.0, -6.0]], ["tools:wooden_bench", [7.0, -6.0]]],
		"looks": NORA, "wear": [["tools:straw_hat", ""], [SHIRT, "plants:dye_teal"], [KILT, "plants:dye_red"], SANDALS],
		"stock": [["materials:chalk", 20], ["materials:charcoal", 20], ["materials:ochre", 20]],
		"company": [
			_friend("Theo", THEO, [-13, 2.5], [1, 0], {"head": "tools:bandana", "body": SHIRT, "legs": TROUSERS, "feet": SHOES},
				{"head": "plants:dye_yellow", "body": "plants:dye_green", "legs": "plants:dye_brown"}, {"walks": [[150, 186, [-3.0, -2.6]]], "does": [[189, "face", [0, -1]], [200, "gesture", "clap", 80]]}),
			_friend("Iris", IRIS, [13, 2.5], [-1, 0], {"head": "plants:flower_wreath", "body": SHIRT, "legs": TROUSERS, "feet": SANDALS},
				{"body": "plants:dye_yellow", "legs": "plants:dye_blue"}, {"walks": [[154, 190, [3.0, -2.6]]], "does": [[193, "face", [0, -1]], [204, "gesture", "clap", 80]]})],
		"walks": [[-20, 26, [0, -4.4]]],
		"does": [[-40, "hold", "materials:charcoal"], [28, "face", [0, -1]], [176, "face", [0, 1]], [180, "gesture", "wave", 70]],
		"frames_every": 228}, true),
	# Dances to a lyre and a drum on a village green (#2047): one begins, all come in, then each dance together.
	"together-dance": CLIP.merged({"film": _dance, "time": 0.62, "season": 2, "season_part": 0.25, "weather": "clear", "at": [230, -614], "no_lights": true, "no_leaves": true, "gust": 0.1,
		"clear_trees": [-18, -24, 18, 46], "clear_leaves": true, "level": [-16, -22, 16, 22], "mow": [-16, -22, 16, 22],
		"houses": [["core:timber_house", 0, -14]],
		"pave": [["materials:planks", -7, -5, 7, 5]],
		"put": [["tools:barrel", [7.0, -8.0]], ["tools:barrel", [8.0, -7.0]], ["tools:wooden_bench", [-7.0, -7.0]], ["tools:wooden_bench", [-5.0, 8.0]], ["tools:table", [0.0, 8.0]], ["tools:wooden_bench", [5.0, 8.0]]],
		"looks": JACK, "wear": [["tools:bandana", "plants:dye_red"], [SHIRT, "plants:dye_blue"], [TROUSERS, "plants:dye_brown"], BOOTS],
		"company": [
			_friend("Otto", OTTO, [-2.4, -4.0], [0, 1], {"head": "tools:leather_hat", "body": SHIRT, "legs": TROUSERS, "feet": BOOTS},
				{"body": "plants:dye_purple", "legs": "plants:dye_brown"}, {"hold": "tools:lyre", "does": [[-40, "gesture", "play_lyre", 900]]}),
			_friend("Theo", THEO, [2.4, -4.0], [0, 1], {"head": "tools:straw_hat", "body": SHIRT, "legs": TROUSERS, "feet": SHOES},
				{"body": "plants:dye_red", "legs": "plants:dye_blue"}, {"hold": "tools:drum", "does": [[-40, "gesture", "play_drum", 900]]}),
			_friend("Nora", NORA, [-3.6, 0.2], [0, 1], {"head": "plants:flower_wreath", "body": SHIRT, "legs": KILT, "feet": SANDALS},
				{"body": "plants:dye_yellow", "legs": "plants:dye_red"}, {"does": _dances(["dance_step", "dance_spin", "dance_squat", "dance_sway"])}),
			_friend("Iris", IRIS, [3.6, 0.2], [0, 1], {"body": SHIRT, "legs": KILT, "feet": SHOES},
				{"body": "plants:dye_teal", "legs": "plants:dye_purple"}, {"does": _dances(["dance_step", "dance_spin", "dance_squat", "dance_sway"])}),
			_friend("Maya", MAYA, [12, 4.0], [-1, 0], {"body": SHIRT, "legs": KILT, "feet": SANDALS},
				{"body": "plants:dye_red", "legs": "plants:dye_green"}, {"walks": [[4, 52, [4.2, 3.8]]], "does": [[54, "face", [0, 1]], [60, "gesture", "dance_spin", 900], [108, "gesture", "dance_squat", 900], [156, "gesture", "dance_sway", 900]]}),
			_friend("Finn", {"build": "normal", "skin": 2, "hair": "short", "hair_colour": 5, "eyes": 4, "mouth": "smile"}, [-12, 4.0], [1, 0], {"body": SHIRT, "legs": TROUSERS, "feet": BOOTS},
				{"body": "plants:dye_green", "legs": "plants:dye_brown"}, {"walks": [[4, 52, [-4.2, 3.8]]], "does": [[54, "face", [0, 1]], [60, "gesture", "dance_spin", 900], [108, "gesture", "dance_squat", 900], [156, "gesture", "dance_sway", 900]]})],
		"walks": [[-20, 30, [0, 2.0]]], "does": [[32, "face", [0, 1]], [36, "gesture", "dance_step", 900], [60, "gesture", "dance_spin", 900], [108, "gesture", "dance_squat", 900], [156, "gesture", "dance_sway", 900]],
		"eye": {"at": [0, -2.4]}, "frames_every": 204}, true),
	# Chess at a table under blossom (#2062, #2098): the queen goes out, the knight misses it, mate, the king falls.
	"together-chess": CLIP.merged({"film": _chess, "hud": true, "hud_only": ["window"], "touch": true, "time": 0.44, "season": 0, "season_part": 0.35, "weather": "clear", "at": [907, -1120], "gust": 0.2,
		"clear_trees": [-14, -12, 14, 30], "clear_leaves": true, "level": [-12, -14, 12, 16], "mow": [-12, -14, 12, 16],
		"plant": [["plants:bird_cherry", -6, -7], ["plants:bird_cherry", 7, -8], ["plants:bird_cherry", -8, 10], ["plants:bird_cherry", 8, 11]],
		"put": [["tools:game_table", [0.0, -2.0], {"turn": 1, "parties": [["chess", "e2e4 e7e5 f1c4 b8c6", {"say": {"names": ["Iris", "Jack"]}}]]}],
			["tools:wooden_chair", [3.0, -2.0], {"turn": 1}], ["tools:wooden_bench", [-5.0, -3.0]], ["tools:barrel", [-6.0, 1.0]], ["tools:wooden_bench", [6.0, 2.0]]],
		"looks": IRIS, "wear": [["plants:flower_wreath", ""], [SHIRT, "plants:dye_red"], [TROUSERS, "plants:dye_blue"], SHOES],
		"company": [
			_friend("Jack", JACK, [3.0, -1.8], [-1, 0], {"head": "tools:straw_hat", "body": SHIRT, "legs": TROUSERS, "feet": BOOTS},
				{"body": "plants:dye_teal", "legs": "plants:dye_brown"}, {"does": [[-40, "gesture", "sit", 900]]}),
			_friend("Maya", MAYA, [0.4, 1.4], [0, -1], {"body": SHIRT, "legs": KILT, "feet": SANDALS},
				{"body": "plants:dye_yellow", "legs": "plants:dye_purple"}, {"does": [[148, "face", [-1, 0]], [150, "gesture", "clap", 80]]})],
		"walks": [[-20, 14, [-2.0, -1.8]]],
		"does": [[16, "face", [1, 0]], [146, "face", [0, 1]], [150, "gesture", "bow", 80]], "eye": {"at": [0, -0.5]},
		"frames_every": 180}, true),
	# Poker of three under the palms (#2067, #2098): dealt, all in, a royal flush comes card by card, the bank goes to the player.
	"together-cards": CLIP.merged({"film": _cards, "hud": true, "hud_only": ["window"], "touch": true, "time": 0.45, "season": 1, "weather": "clear", "at": [-3104, -2975], "clear_trees": [-5, -15, 10, 10], "gust": 0.2,
		"stock": [["resources:branch", 86]],
		"put": [["tools:card_table", [-1.0, -8.0], {"parties": [["poker", "", {"rule": "free", "seats": 3, "chips": 50, "say": {"names": ["Otto", "Nora", "Theo"]}}]]}],
			["tools:barrel", [-5.0, -11.0]], ["tools:wooden_bench", [4.0, -12.0]]],
		"looks": OTTO, "wear": [["tools:bandana", "plants:dye_yellow"], [SHIRT, "plants:dye_green"], [TROUSERS, "plants:dye_brown"], BOOTS],
		"company": [
			_friend("Nora", NORA, [-3.4, -7.6], [1, 0], {"body": SHIRT, "legs": KILT, "feet": SHOES},
				{"body": "plants:dye_red", "legs": "plants:dye_blue"}, {"does": [[-40, "gesture", "sit", 900], [204, "gesture", "clap", 80]]}),
			_friend("Theo", THEO, [3.2, -7.6], [-1, 0], {"head": "tools:leather_hat", "body": SHIRT, "legs": TROUSERS, "feet": SHOES},
				{"body": "plants:dye_blue", "legs": "plants:dye_brown"}, {"does": [[-40, "gesture", "sit", 900]]})],
		"walks": [[-20, 18, [0, -3.1]]], "eye": {"at": [0, -6.4]},
		"does": [[-40, "face", [0, -1]], [20, "face", [0, -1]], [202, "face", [0, 1]], [206, "gesture", "wave", 80]],
		"frames_every": 228}, true),
	# Sky lanterns let go over a lake at night (#2066): one by one, then all the shore's.
	"together-lanterns": CLIP.merged({"film": _lanterns, "time": 0.93, "moon": 0.35, "season": 1, "weather": "clear", "at": [-840, -2092], "clear_trees": [-14, -4, 14, 30], "clear_leaves": true, "wind": -1.3, "gust": 0.3,
		"looks": MAYA, "wear": [[SHIRT, "plants:dye_red"], [KILT, "plants:dye_blue"], SANDALS],
		"stock": [["tools:sky_lantern", 1]],
		"company": [
			_friend("Otto", OTTO, [-5.0, 0.6], [0, -1], {"body": SHIRT, "legs": TROUSERS, "feet": BOOTS},
				{"body": "plants:dye_teal", "legs": "plants:dye_brown"}, {"hold": "tools:sky_lantern_round", "does": [[36, "hold", ""], [36, "reach", [-5.0, -0.8]], [84, "face", [1, 0]]]}),
			_friend("Iris", IRIS, [-2.5, 1.6], [0, -1], {"body": SHIRT, "legs": KILT, "feet": SANDALS},
				{"body": "plants:dye_yellow", "legs": "plants:dye_purple"}, {"hold": "tools:sky_lantern", "does": [[60, "hold", ""], [60, "reach", [-2.5, 0.4]], [108, "face", [1, 0]]]}),
			_friend("Jack", JACK, [2.6, 1.4], [0, -1], {"body": SHIRT, "legs": TROUSERS, "feet": SHOES},
				{"body": "plants:dye_green", "legs": "plants:dye_blue"}, {"hold": "tools:sky_lantern_box", "does": [[48, "hold", ""], [48, "reach", [2.6, 0.2]], [96, "face", [-1, 0]]]}),
			_friend("Nora", NORA, [5.2, 0.6], [0, -1], {"head": "plants:flower_wreath", "body": SHIRT, "legs": KILT, "feet": SANDALS},
				{"body": "plants:dye_blue", "legs": "plants:dye_red"}, {"hold": "tools:sky_lantern", "does": [[72, "hold", ""], [72, "reach", [5.2, -0.6]], [126, "face", [-1, 0]]]})],
		"does": [[-40, "hold", "tools:sky_lantern"], [-39, "face", [0, -1]], [120, "face", [0, 1]], [126, "gesture", "wave", 80]],
		"eye": {"at": [0, -5.0]}, "frames_every": 300}, true),
}


# --- What the scenes share ----------------------------------------------------------

## The picture as it is now laid over the next ones and gone in `frames`: one look melts into the other.
static func _melt(f: Film, frames := 9) -> void:
	var over := TextureRect.new()
	over.texture = ImageTexture.create_from_image(f.tool.root.get_texture().get_image())
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.marks.get_parent().add_child(over)
	f.memo.melt = [over, f.frame, frames]


static func _melting(f: Film) -> void:
	if f.memo.has("melt"):
		var k := float(f.frame - int(f.memo.melt[1])) / float(f.memo.melt[2])
		f.memo.melt[0].modulate.a = 1.0 - smoothstep(0.0, 1.0, k)
		if k >= 1.0:
			f.memo.melt[0].queue_free()
			f.memo.erase("melt")


## The camera at `off` cells off the clip's start.
static func _eye(f: Film, off: Vector2) -> void:
	var view = f.main.view
	view.free_at = Vector3((f.tool._clip_from.x + off.x) * CELL, f.tool._clip_ground + 0.5, (f.tool._clip_from.y + off.y) * CELL)
	view.cam_target = PixelView.screen_plane(view.free_at)


# --- The scenes -----------------------------------------------------------------------

## A long barn with a whole front wall, eight cells high, of `wall`.
static func _barn(f: Film, wall: String) -> void:
	var bp: Dictionary = Blueprints.get_record("core:barn").duplicate(true)
	var whole: Array = bp.layers[4]
	bp.layers[1][10] = whole[10]
	bp.layers[2][10] = whole[10]
	bp.layers[3][10] = whole[10]
	for k in 4:
		bp.layers.insert(4, whole.duplicate())
	bp.size[1] += 4
	bp.things = []
	bp.extras = []
	bp.parts.frame = wall
	var start := Vector3(f.tool._clip_from.x * CELL, f.tool._clip_ground, f.tool._clip_from.y * CELL)
	f.tool.places.blueprint(f.main.world, start + Vector3(0, 0, -12) * CELL, bp, {})
	f.main.roof.build(f.main.world)
	f.tool._land_built()


static func _draw(f: Film, i: int) -> void:
	if f.first:
		f.main.settings.values.first_steps = false
		_barn(f, f.shot.get("wall", "materials:cut_stone"))
		f.phone()
		f.no_toasts()
	var desk = f.main.hud.sketch
	if desk != null and desk.on and i > 156:
		# The picture stays whole until the server has laid the drawing and the desk is gone.
		f.memo.melt[1] = i
	_melting(f)
	if i == 32:
		_melt(f)
		var feet := Vector3i((f.main.player.position / CELL).floor())
		f.main.hud.close_windows()
		for z in range(feet.z, feet.z - 14, -1):
			if f.main.world.is_solid(feet.x, feet.y + 2, z):
				f.main.hud.open_sketch(Vector3i(roundi(f.tool._clip_from.x - 0.5), feet.y + 2, z), 2, 2)
				break
		desk = f.main.hud.sketch
		desk.blocks = Vector2i(12, 6)
		desk.grid.window = Rect2i(Vector2i(desk.HALF - 6, desk.HALF - 3) * desk.DOTS, desk.blocks * desk.DOTS)
		desk._resized()
	if desk == null or not desk.on:
		_eye(f, Vector2(0, -5.4))
		return
	if i >= 40:
		_finger(f, desk, i)
	f.tap(156, Film.middle(desk._done))
	if i == 156:
		_melt(f)


## The finger on the picture at frame `i`: so far along its strokes as the pace has it.
static func _finger(f: Film, desk, i: int) -> void:
	var grid = desk.grid
	if not f.memo.has("stroke"):
		f.memo.stroke = 0
		f.memo.leg = 0
		f.memo.at = Vector2.ZERO
		f.memo.down = false
		f.memo.rest = 0
	var left := PACE
	while left > 0.0 and f.memo.stroke < PICTURE.size():
		var s: Array = PICTURE[f.memo.stroke]
		if not f.memo.down:
			desk.pick_ink(s[0])
			desk.pick_brush(s[1])
			f.memo.at = Vector2(s[2][0], s[2][1])
			f.memo.leg = 3
			f.memo.down = true
			grid.press(grid.window.position + Vector2i(f.memo.at))
		var to := Vector2(s[f.memo.leg][0], s[f.memo.leg][1])
		var long: float = f.memo.at.distance_to(to)
		if long <= left:
			f.memo.at = to
			left -= long
			f.memo.leg += 1
		else:
			f.memo.at = f.memo.at.move_toward(to, left)
			left = 0.0
		grid.drag(grid.window.position + Vector2i(f.memo.at.round()))
		if f.memo.leg >= s.size():
			grid.lift(grid.window.position + Vector2i(f.memo.at.round()))
			f.memo.down = false
			f.memo.stroke += 1
			left -= 3.0
			if f.memo.stroke == PICTURE.size():
				print("the picture is drawn at frame ", i)
	if f.memo.stroke < PICTURE.size() or f.memo.down:
		f.marks.touch(grid._origin() + (Vector2(grid.window.position) + f.memo.at + Vector2(0.5, 0.5)) * grid.cell(), 0)


static func _dance(f: Film, i: int) -> void:
	var step := 0.25
	if f.first:
		# No blurred leaves before the lens, over the dancers.
		f.main.effects.near.on = false
	f.main.instruments.shows[FIRST] = {"item": "tools:lyre", "melody": {"beat": step, "steps": 100000, "tracks": {}}, "at_step": {}, "timed": true,
		"since": NAN, "part": "main", "lead": 0, "step": 99999, "start": ServerTime.now() - (i + 192) / 24.0}
	f.main.player.dance_beat = f.main.instruments.dance_beat(f.main.player.position)


## One of the friends at the table, as the server's rules know a player.
class Rival:
	extends RefCounted
	var id := 7
	func nag(_a, _b) -> void: pass


## The record of the thing with the party, the server's.
static func _table(f: Film) -> Dictionary:
	return f.main.host.session.placed.by_key(f.main.hud.sign_window.cell)


static func _sit_down(f: Film) -> void:
	_melt(f, 6)
	for e: Dictionary in f.main.placed.things:
		if f.main.placed.party_room(e) > 0:
			f.main.hud.open_board(e, 0)
			return


static func _stand_up(f: Film) -> void:
	_melt(f, 7)
	f.main.hud.sign_window.close()


static func _chess(f: Film, i: int) -> void:
	if f.first:
		f.phone()
		f.no_toasts()
	_melting(f)
	if i == 24:
		_sit_down(f)
	var w = f.main.hud.sign_window
	if w == null:
		return
	var board = w.board
	var at := func(square: String) -> Vector2: return board._corner(board.Chess.square_of(square)) + Vector2.ONE * board.side / 2.0
	var on: Transform2D = board.get_global_transform_with_canvas()
	f.tap(42, on * at.call("d1"))
	f.tap(54, on * at.call("h5"))
	if i == 76:
		var e := _table(f)
		f.main.host.session.board_games.move(Rival.new(), e, 0, 5, "g8f6", Time.get_ticks_msec() / 1000.0)
	# The queen is drawn over to f7 by the finger.
	if i >= 94 and i <= 114:
		var k := smoothstep(0.0, 1.0, (i - 96) / 16.0)
		var here: Vector2 = at.call("h5").lerp(at.call("f7"), k)
		f.marks.touch(on * here, 0)
		if i == 96:
			board.touch(board.Chess.square_of("h5"))
			board._pressed_at = board.Chess.square_of("h5")
		elif i > 96 and i <= 112:
			var drag := InputEventMouseMotion.new()
			drag.button_mask = MOUSE_BUTTON_MASK_LEFT
			drag.position = here
			board._gui_input(drag)
		elif i == 113:
			var up := InputEventMouseButton.new()
			up.button_index = MOUSE_BUTTON_LEFT
			up.position = here
			board._gui_input(up)
	if i == 144:
		_stand_up(f)


static func _cards(f: Film, i: int) -> void:
	if f.first:
		f.phone()
		f.no_toasts()
	_melting(f)
	if i == 24:
		_sit_down(f)
	var w = f.main.hud.sign_window
	if w == null:
		return
	var games = f.main.host.session.card_games
	var now := Time.get_ticks_msec() / 1000.0
	var e := _table(f)
	if i >= 32 and i <= 46:
		if i == 32:
			f.memo.deal = Film.middle(w._foot.get_child(-1).get_child(-1))
		f.marks.touch(f.memo.deal, i - 42)
	if i == 42:
		_melt(f, 5)
		# Dealt from a pack laid for the clip: a royal flush against three queens.
		var p: Dictionary = e.parties[0].duplicate(true)
		var top: Array = [[1, 12], [1, 11], [0, 10], [3, 10], [2, 7], [0, 5], [1, 10], [1, 9], [2, 0], [0, 6], [1, 8]].map(func(c: Array) -> int: return c[0] * 13 + c[1])
		var pack := range(52).filter(func(c: int) -> bool: return not c in top)
		top.reverse()
		Poker.deal_pack(p, pack + top)
		games._put(e, 0, p, now)
	var poker = w._poker
	if i > 60 and poker._acts.size() == 3 and is_instance_valid(poker._acts[1]):
		f.tap(76, Film.middle(poker._raise_buttons[4]))
		f.tap(90, Film.middle(poker._acts[1]))
	for turn: Array in [[104, 1, "call"], [116, 2, "fold"]]:
		if i == turn[0]:
			var one := Rival.new()
			one.id = e.parties[0].who[turn[1]]
			print("seat ", turn[1], " ", turn[2], " ", games.act(one, e, 0, e.parties[0].n, turn[2], -1, -1, now), " turn ", e.parties[0].turn)
	if i > 116 and int(e.parties[0].turn) < 0 and e.parties[0].street < Poker.SHOWN:
		e.parties[0].at = now
		if i in [124, 140, 154, 164]:
			var p: Dictionary = e.parties[0].duplicate(true)
			Poker.run_on(p)
			games._put(e, 0, p, now)
	if i == 200:
		_stand_up(f)

static func _lanterns(f: Film, i: int) -> void:
	var sky = f.main.effects.lanterns
	var at := func(x: float, z: float) -> Vector3: return Vector3((f.tool._clip_from.x + x) * CELL, f.tool._clip_ground + 0.9, (f.tool._clip_from.y + z) * CELL)
	var wind := Vector2(0.06, -0.42)
	var kinds := ["tools:sky_lantern", "tools:sky_lantern_round", "tools:sky_lantern_box"]
	if f.first:
		# Others' from along the shore, let go before.
		for l: Array in [[-7, -12, 9, 0], [7, -15, 14, 1], [1, -19, 20, 2], [-3, -9, 5, 1]]:
			sky.add([kinds[l[3]], at.call(l[0], l[1]), wind, l[2] * 977, "", false])
			sky.list[-1].age = float(l[2])
		for l: Array in [[-8, 6, 0], [7.5, 5, 1], [-5, 10, 2], [3, 11, 0], [9, 12, 0], [-1.5, 13, 1]]:
			sky.add([kinds[l[2]], at.call(l[0], l[1]), wind * 1.5, int(l[1]) * 977 + 5, "", false])
			sky.list[-1].age = 4.0
	# More and more of them come over from behind, below the picture's edge.
	for k in 11:
		if i == -4 + k * 14:
			sky.add([kinds[[0, 1, 0, 2][k % 4]], at.call(fposmod(k * 11.1, 18.0) - 9.0, 14.0), wind * 1.5, k * 631 + 7, "", false])
			sky.list[-1].age = 1.0
	for l: Array in [[24, 0.0, -0.8, "tools:sky_lantern", ""], [36, -5.0, -0.2, "tools:sky_lantern_round", ""], [48, 2.6, 0.6, "tools:sky_lantern_box", "plants:dye_yellow"],
			[60, -2.5, 0.8, "tools:sky_lantern", "plants:dye_red"], [72, 5.2, -0.2, "tools:sky_lantern", ""]]:
		if i == int(l[0]):
			sky.add([l[3], at.call(l[1], l[2]), wind, int(l[0]) * 977 + 13, l[4], false])
			if i == 24:
				f.main.controls.put_in_hand("", 1, false)
				f.main.player.work("reach", 0.7, f.tool._spot([0, -1.4]))
