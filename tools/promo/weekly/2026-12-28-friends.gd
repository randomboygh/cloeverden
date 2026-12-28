extends RefCounted
## The shots of the themed video «With friends» of 2026-12-28 (PRs #1769-#1991): tools/promo/make_weekly.py renders
## them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md, «The weekly video»). Keys as in
## tools/shot/shots.gd, the company's in tools/shot/shot_company.gd; what only these scenes need (a snowball thrown by
## one of the company, a friend on another's back, the windows' taps) is done by the functions here (`film`), which
## come after the company's step of each frame. Everything falls on beats of 12 frames, the melody's own.

const Film := preload("res://tools/shot/film.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Notes := preload("res://src/shared/game/people/notes.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const Looks := preload("res://src/shared/content/looks.gd")

const CELL := WorldData.CELL
## The number of the first of the company (shot_company.gd), and the player's in the functions here.
const FIRST := 10
const ME := -1
## A thrown snowball: seconds of the swing, when in it the ball leaves the hand.
const SWING := 0.5
const LEAVES := 0.2
const BALL := "resources:snowball"

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16), high shadows.
const CLIP := {"frames_ms": 0, "settle": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"warm": true, "ui_size": 4, "settings": {"pixel_scale": 4}, "film_lead": 2, "run_up": 45, "no_marks": true}

## The friends: the same four through the video, dressed for each scene's weather.
const MIRA := {"build": "thin", "skin": 1, "hair": "pigtails", "hair_colour": 5, "eyes": 3, "eye_shape": "lashes", "mouth": "smile", "face": "freckles"}
const LEO := {"build": "stocky", "skin": 6, "hair": "dreads", "hair_colour": 0, "eyes": 1, "mouth": "smile", "beard": "goatee"}
const ADA := {"build": "normal", "skin": 4, "hair": "two_buns", "hair_colour": 13, "eyes": 6, "eye_shape": "big", "mouth": "open"}
const KAI := {"build": "normal", "skin": 2, "hair": "wavy", "hair_colour": 14, "eyes": 4, "mouth": "smile", "on_face": "gold_glasses"}

## The notes on the board: [writer's number, name, words].
const NOTES := [[7, "Mira", "Blueberries by the old spruce are ripe!"], [9, "Leo", "Will trade iron for salt. House by the lake, just knock."],
	[5, "Finn", "Thanks for the bread!"], [8, "Ivy", "Bear at the river. Take the hill."], [], [], [], [], [], [], [], []]

static var SHOTS := {
	# The window of a new character (#1930, #1936, #1991): a hair style, its color, glasses, then «Random» on the beats; the
	# window closes and the one picked stands in the world and waves.
	"friends-look": CLIP.merged({"film": _look, "hud": true, "touch": true, "time": 0.42, "season": 1, "weather": "clear", "at": [871, -332],
		"clear_trees": [-9, -3, 9, 26], "clear_leaves": true, "level": [-11, -6, 11, 16], "mow": [-11, -6, 11, 16], "setup": "character",
		"plant": [["plants:linden", -5, -7], ["plants:oak", 6, -8]],
		"wear": [["tools:linen_shirt", "plants:dye_yellow"], ["tools:linen_trousers", "plants:dye_blue"], "tools:high_boots"],
		"looks": {"build": "normal", "skin": 2, "hair": "short", "hair_colour": 2, "eyes": 0}, "frames_every": 204}, true),
	# A snowball fight in a taiga glade (#1932): two against two.
	"friends-snow": CLIP.merged({"film": _snow, "time": 0.45, "season": 3, "snow": 1.0, "weather": "clear", "at": [2656, 1553], "step": Vector3(-3.0, 0, 1.5),
		"clear_trees": [-40, -9, 24, 44], "clear_leaves": true, "clear_glass": true, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"looks": KAI, "wear": [["animals:wool_hat", "plants:dye_red"], ["animals:wool_sweater", "plants:dye_teal"], ["tools:leather_trousers", ""], "tools:fur_boots"],
		"stock": [[BALL, 20]],
		"company": [
			{"name": "Mira", "at": [0, -5.4], "face": [1, 0], "hold": BALL, "looks": MIRA,
			"gear": {"head": "animals:wool_hat", "body": "animals:wool_sweater", "legs": "tools:linen_trousers", "feet": "tools:fur_boots"},
			"dyes": {"head": "plants:dye_yellow", "body": "plants:dye_blue", "legs": "plants:dye_purple"},
			"walks": [[8, 26, [1.4, -5.8]], [66, 84, [-0.2, -5.4]], [112, 130, [1.6, -5.6]]]},
			{"name": "Leo", "at": [10, -5], "face": [-1, 0], "hold": BALL, "looks": LEO,
			"gear": {"head": "tools:fur_hat", "body": "animals:wool_sweater", "legs": "tools:leather_trousers", "feet": "tools:fur_boots"},
			"dyes": {"body": "plants:dye_red"},
			"walks": [[30, 48, [9, -5.6]], [78, 96, [10.2, -5.0]], [118, 134, [8.8, -5.4]]]},
			{"name": "Ada", "at": [9.4, 0.4], "face": [-1, 0], "hold": BALL, "looks": ADA,
			"gear": {"head": "tools:hood", "body": "animals:poncho", "legs": "tools:linen_trousers", "feet": "tools:fur_boots"},
			"dyes": {"head": "plants:dye_green", "body": "plants:dye_green", "legs": "plants:dye_brown"},
			"walks": [[12, 28, [10.4, 0]], [54, 72, [9, 0.3]], [100, 118, [10.2, 0]]]}],
		"walks": [[0, 14, [0.8, 0]], [40, 58, [-0.6, 0.2]], [90, 108, [0.6, 0]]],
		"does": [[-40, "hold", BALL]], "hud_only": ["names"], "eye": {"at": [5, -2.6]}, "frames_every": 180}, true),
	# A friend taken on the back (#1908) and off along a path in the spring, another pair running by.
	"friends-back": CLIP.merged({"film": _back, "time": 0.40, "season": 0, "season_part": 0.5, "weather": "clear", "at": [907, -1120],
		"clear_trees": [-14, -12, 40, 34], "clear_leaves": true, "level": [-14, -5, 42, 14], "mow": [-14, -6, 42, 14], "trodden": [40, 1, 0],
		"plant": [["plants:cherry", -6, -7], ["plants:apple", 3, -8], ["plants:cherry", 11, -7], ["plants:linden", 18, -9], ["plants:cherry", 25, -7],
			["plants:apple", 32, -8], ["plants:oak", -2, -14], ["plants:cherry", 8, -14], ["plants:linden", 22, -15], ["plants:oak", 30, -15]],
		"looks": LEO, "wear": [["tools:bandana", "plants:dye_yellow"], ["tools:linen_shirt", "plants:dye_teal"], ["tools:linen_trousers", "plants:dye_brown"], "tools:moccasins"],
		"company": [
			{"name": "Mira", "at": [2.2, 0.6], "face": [-1, 0], "mate": true, "looks": MIRA,
			"gear": {"head": "plants:flower_wreath", "body": "tools:linen_shirt", "legs": "tools:kilt", "feet": "tools:sandals"},
			"dyes": {"body": "plants:dye_red", "legs": "plants:dye_blue"}, "does": [[-20, "gesture", "beckon", 62]]},
			{"name": "Kai", "at": [-22, 4.4], "face": [1, 0], "mate": true, "looks": KAI,
			"gear": {"body": "tools:linen_shirt", "legs": "tools:linen_trousers", "feet": "tools:high_boots"},
			"dyes": {"body": "plants:dye_violet", "legs": "plants:dye_blue"}, "walks": [[20, 190, [27, 4.4]]]},
			{"name": "Ada", "at": [-22, 4.4], "face": [1, 0], "mate": true, "looks": ADA,
			"gear": {"head": "tools:straw_hat", "body": "animals:poncho", "legs": "tools:linen_trousers", "feet": "tools:sandals"},
			"dyes": {"body": "plants:dye_green"}}],
		"walks": [[-40, 30, [1.4, 0.6]], [50, 196, [20, 0.6]]], "hud_only": ["names"],
		"eye": {"at": [1, -1.5], "walks": [[50, 196, [18, -1.5]]]}, "frames_every": 180}, true),
	# A treasure buried on a beach (#1941): the chest goes into the sand, its map opens, a hint is written; a friend comes
	# with a spade and digs it up.
	"friends-cache": CLIP.merged({"film": _cache, "time": 0.45, "season": 1, "weather": "clear", "at": [-3104, -2978], "no_leaves": true, "gust": 0.3, "clear_trees": [-7, -5, 7, 14], "clear_leaves": true,
		"pave": [["resources:sand", -9, -9, 10, 7]],
		"looks": MIRA, "wear": [["tools:straw_hat", ""], ["tools:linen_shirt", "plants:dye_red"], ["tools:kilt", "plants:dye_blue"], "tools:sandals"],
		"stock": [["tools:iron_shovel", 1]],
		"company": [{"name": "Leo", "at": [13, 0.6], "face": [-1, 0], "mate": true, "looks": LEO,
			"gear": {"head": "tools:bandana", "body": "tools:linen_shirt", "legs": "tools:kilt", "feet": "tools:sandals"},
			"dyes": {"head": "plants:dye_yellow", "body": "plants:dye_teal", "legs": "plants:dye_brown"},
			"walks": [[96, 144, [2.4, 0.2]]],
			"does": [[96, "hold", "tools:iron_shovel"], [182, "hold", "tools:cache_box"], [192, "reach", [0, 0]], [200, "hold", ""], [206, "gesture", "clap", 60]]}],
		"walks": [[116, 136, [-2.4, 0.2]]],
		"does": [[-40, "hold", "tools:iron_shovel"], [140, "face", [1, 0]], [146, "hold", ""], [186, "gesture", "clap", 80]],
		"hud_only": ["window", "names"], "eye": {"at": [0, -1.5]}, "frames_every": 252}, true),
	# A board for notes on a village green in autumn (#1944): one comes, reads, pins their own.
	"friends-board": CLIP.merged({"film": _board, "time": 0.44, "season": 2, "season_part": 0.4, "weather": "clear", "at": [230, -614],
		"clear_trees": [-13, -18, 15, 30], "clear_leaves": true, "level": [-13, -20, 13, 14], "mow": [-13, -20, 13, 12], "houses": [["core:timber_house", 1, -13]],
		"pave": [["resources:path", 0, -7, 2, -4], ["resources:path", -14, 0, 14, 2]],
		"put": [["tools:note_board", [1.0, -2.0], {"notes": NOTES}], ["tools:barrel", [-4.0, -4.0]], ["tools:chest", [6.0, -4.0]]],
		"looks": ADA, "wear": [["animals:poncho", "plants:dye_green"], ["tools:linen_trousers", "plants:dye_brown"], "tools:high_boots"],
		"company": [{"name": "Kai", "at": [6, 1], "face": [-1, 0], "looks": KAI,
			"gear": {"head": "tools:leather_hat", "body": "tools:tarred_cloak", "legs": "tools:linen_trousers", "feet": "tools:high_boots"},
			"dyes": {"body": "plants:dye_blue"}, "walks": [[126, 156, [3.6, 0.2]]], "does": [[158, "gesture", "wave", 60]]}],
		"walks": [[-40, 22, [2, 0]]], "does": [[24, "face", [0, -1]], [146, "face", [1, 0]], [150, "gesture", "wave", 60]],
		"hud_only": ["window", "names"], "eye": {"at": [2, -3.3]}, "frames_every": 180}, true),
	# The new instruments (#1859) by a fire at night: the lyre begins, the kalimba, the flute and the bells come in.
	"friends-band": CLIP.merged({"film": _band, "time": 0.95, "moon": 0.35, "season": 2, "season_part": 0.1, "weather": "clear", "at": [1148, -790], "step": Vector3(0, 0, -4.0),
		"clear_trees": [-13, -9, 14, 34], "clear_leaves": true, "mow": [-12, -9, 13, 10],
		"plant": [["plants:oak", -9, -11], ["plants:linden", 1, -14], ["plants:linden", 10, -11], ["plants:spruce", -4, -18], ["plants:oak", 7, -19]],
		"put": [["core:campfire", [1.0, 2.0], {"fuel": 2000.0}], ["tools:tent", [-7.0, -6.0]], ["tools:tent", [8.0, -6.0]], ["tools:lantern", [-6.5, -2.0]], ["tools:lantern", [8.0, -1.5]]], "level": [-12, -9, 13, 17],
		"looks": KAI, "wear": [["tools:linen_shirt", "plants:dye_teal"], ["tools:linen_trousers", "plants:dye_brown"], "tools:high_boots"],
		"stock": [["tools:flute", 1]],
		"company": [
			{"name": "Leo", "at": [-3.6, 1.6], "face": [1, 1], "looks": LEO,
			"gear": {"head": "tools:bandana", "body": "tools:linen_shirt", "legs": "tools:linen_trousers", "feet": "tools:moccasins"},
			"dyes": {"head": "plants:dye_yellow", "body": "plants:dye_red", "legs": "plants:dye_blue"}, "hold": "tools:lyre", "does": [[12, "gesture", "play_lyre", 400]]},
			{"name": "Mira", "at": [5.4, 1.6], "face": [-1, 1], "looks": MIRA,
			"gear": {"head": "plants:flower_wreath", "body": "animals:wool_sweater", "legs": "tools:kilt", "feet": "tools:sandals"},
			"dyes": {"body": "plants:dye_blue", "legs": "plants:dye_red"}, "hold": "tools:kalimba", "does": [[60, "gesture", "play_kalimba", 400]]},
			{"name": "Ada", "at": [13, 3.4], "face": [-1, 0], "looks": ADA,
			"gear": {"body": "animals:wool_sweater", "legs": "tools:linen_trousers", "feet": "tools:high_boots"},
			"dyes": {"body": "plants:dye_green", "legs": "plants:dye_blue"},
			"hold": "tools:bells", "walks": [[60, 144, [3.8, 5.0]]], "does": [[148, "face", [-1, 1]], [156, "gesture", "play_bells", 400]]}],
		"does": [[-40, "hold", "tools:flute"], [-39, "face", [0, 1]], [108, "gesture", "play_flute", 400]],
		"hud_only": ["names"], "eye": {"at": [0.8, -1]}, "frames_every": 276}, true),
}

const HINT := "Two steps from the palms. Bring a friend!"


# --- What the scenes share ----------------------------------------------------------

## The entry of player `n` of the company as this frame's step has just set it (Others.take_people's row), long enough
## for the fields after the dyes.
static func _entry(f: Film, n: int) -> Array:
	var one: Dictionary = f.main.others.people[FIRST + n]
	var e: Array = one.snaps[0][1]
	for more: Variant in [false, "", 0, 0, false, false, 0, false, 1, 0, 0, false]:
		if e.size() < 32:
			e.append(more)
	return e


static func _figure(f: Film, n: int):
	return f.main.player if n == ME else f.main.others.people[FIRST + n].figure


## Player `n` throws a snowball at frame `when` to land `off` cells aside of player `to`: the arm drawn back before it,
## the ball out of the hand in the swing.
static func _throw(f: Film, when: int, n: int, to: int, off := Vector2.ZERO) -> void:
	if f.frame < when - 9 or f.frame > when:
		return
	var a = _figure(f, n)
	var at: Vector3 = _figure(f, to).position + Vector3(off.x * CELL, 0.55, off.y * CELL)
	if f.frame < when:
		a.draw_pose = 1.0
		a.draw_at = at
		if n != ME:
			var e := _entry(f, n)
			e[25] = true
		return
	a.draw_pose = -1.0
	a.work("throw", SWING, at)
	var from: Vector3 = a.position + Vector3(0.0, 0.8, 0.0)
	f.main.props.fly_shot([BALL, from, at, from.distance_to(at) / WorldActions.SHOT_SPEED], LEAVES)


## Player `n` of the company rides on the back of the one of number `on` (Others.people), or of the player (`on` ME).
static func _ride(f: Film, n: int, on: int) -> void:
	var e := _entry(f, n)
	e[29] = 1 if on == ME else FIRST + on
	if on == ME:
		f.main.character.carries = FIRST + n


## Only `keep` of the interface is seen in this frame.
static func _only(f: Film, keep: Array) -> void:
	for c in f.main.hud.get_children():
		if c is CanvasItem:
			c.modulate.a = 1.0 if c in keep else 0.0


# --- The scenes -----------------------------------------------------------------------

static func _look(f: Film, i: int) -> void:
	var w = f.tool.setup
	if f.first:
		f.phone()
		f.no_toasts()
		f.main.settings.values.first_steps = false
	if w == null or not is_instance_valid(w):
		_only(f, [])
		if i == 168:
			f.main.player.set_gesture("wave")
		return
	_only(f, [w])
	var page = w._character
	var tabs: Array = page.board._tabs.get_children()
	var fields: Array = page.board._fields
	# Two pictures more a frame: the board makes one a frame, 60 a second on a phone.
	for k in 2:
		page.board._process(0.0)
	var list: ScrollContainer = page.board._scroll
	var row: float = page.board.PICTURE.y + 2 * page.board.PAD + page.board.GAP
	f.tap(16, Film.middle(tabs[fields.find("hair")]))
	if page.board.field == "hair" and i < 60:
		list.scroll_vertical = int(row * f.ease_in_out(24, 40))
		f.tap(48, Film.middle(page.board._grid.get_child(Looks.ids("hair").find("braids"))))
	f.tap(60, Film.middle(tabs[fields.find("hair_colour")]))
	if page.board.field == "hair_colour":
		list.scroll_vertical = int(2.0 * row * f.ease_in_out(64, 78))
		f.tap(84, Film.middle(page.board._grid.get_child(11)))
	f.tap(96, Film.middle(tabs[fields.find("on_face")]))
	if page.board.field == "on_face" and i < 120:
		f.tap(108, Film.middle(page.board._grid.get_child(1)))
	for k in 3:
		f.tap(120 + 12 * k, Film.middle(page._any))
		if i == 121 + 12 * k:
			page._take([ADA, LEO, KAI][k])
	if i == 121 + 24:
		_dress(f, KAI)
	if i == 156:
		w.close() if not w.has_method("back") else w.back()
		if is_instance_valid(w):
			w.queue_free()


## The player's own looks changed to `looks`.
static func _dress(f: Film, looks: Dictionary) -> void:
	f.main.host.player.looks = Looks.clean(looks)
	f.main.host.player.inventory.changed.emit()


static func _snow(f: Film, _i: int) -> void:
	if f.first:
		f.phone()
	_throw(f, 24, ME, 2)
	_throw(f, 36, 0, 1)
	_throw(f, 48, 2, ME)
	_throw(f, 60, 1, 0)
	_throw(f, 72, ME, 2)
	_throw(f, 84, 1, ME)
	_throw(f, 96, 0, 1)
	_throw(f, 108, 2, 0)
	for n: int in [ME, 0, 1, 2]:
		_throw(f, 144, n, {ME: 2, 0: 1, 1: 0, 2: ME}[n])


static func _back(f: Film, i: int) -> void:
	if f.first:
		f.phone()
	if i >= 38:
		_ride(f, 0, ME)
	_ride(f, 2, 1)


static func _cache(f: Film, i: int) -> void:
	var bag = f.main.host.player.inventory
	if f.first:
		f.main.settings.values.first_steps = false
		f.main.settings.set_value("pickup", 0)
		f.phone()
		f.main.host.player.player_name = "Mira"
		var held = Inventory.new(6)
		held.add("tools:gold_ring", 1)
		held.add("tools:amber_pendant", 1)
		bag.add("tools:cache_box", 1, 0, held.to_dict())
	if i == 24:
		var at: int = bag.slots.find_custom(func(s) -> bool: return s != null and s[0] == "tools:cache_box")
		f.memo.slot = at
		f.main.net.request(Protocol.BURY, [at]).then(func(done: Variant) -> void: f.main.controls.take_on(done))
	if i == 45:
		f.main.hud.open_treasure_map(f.main.character.inventory, f.memo.slot)
	var w = f.main.hud.sign_window
	if w != null and i >= 54:
		w._hint.text = HINT.left((i - 54) * HINT.length() / 40)
		w._changed()
		f.tap(102, Film.middle(w._save))
		if i == 112:
			w.close()
	if i in [150, 166]:
		var spot: Vector3 = f.tool._spot([0, 0])
		_figure(f, 0).work("dig", 0.65, spot)
	if i in [158, 174]:
		f.main.effects.burst(f.tool._spot([0, 0]), f.main.world.get_cell(floori(f.home.x / CELL), f.main.world.surface_y(floori(f.home.x / CELL), floori(f.home.z / CELL)) - 1, floori(f.home.z / CELL)))
	if i == 198:
		f.tool._set_in_clip([i, "set", "tools:cache_box", [0.2, -0.4]])


static func _board(f: Film, i: int) -> void:
	var bag = f.main.host.player.inventory
	if f.first:
		f.phone()
		f.main.settings.values.first_steps = false
		var me: int = f.main.link.my_id(0)
		bag.add("tools:note", 1, 0, null, Inventory.NORMAL, Notes.make("tools:note", me, "Ada", "Music by the fire tonight. Everyone is welcome!"))
	if i == 36:
		for e: Dictionary in f.main.placed.things:
			if Placed.is_note_board(e):
				f.main.hud.open_note_board(e)
	var w = f.main.hud.sign_window
	if w == null:
		return
	w._scroll.scroll_vertical = int(400.0 * (f.ease_in_out(52, 64) - f.ease_in_out(80, 94)))
	if i < 74:
		for b in w._rows.get_children():
			if b is Button:
				f.tap(72, Film.middle(b))
				break
	if i == 120:
		w.close()


static func _band(f: Film, _i: int) -> void:
	if f.first:
		f.phone()
