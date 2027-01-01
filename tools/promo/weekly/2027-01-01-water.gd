extends RefCounted
## The shots of the themed video «Water» of 2027-01-01 (the novelties of #1992-#2082, one of six videos):
## tools/promo/make_weekly.py renders them through tools/shot.gd `--shots`, one Godot run each (tools/promo/README.md,
## «The weekly video»). Keys as in tools/shot/shots.gd; every scene a clip of 24 frames a second, the HUD hidden, played by a
## function of this script (`film`).

const WorldData := preload("res://src/shared/world/world_data.gd")
const Records := preload("res://src/shared/content/camps.gd")
const WreckBubbles := preload("res://src/client/view/effects/wreck_bubbles.gd")
const Content := preload("res://src/shared/content/content.gd")
const Treasure := preload("res://src/shared/game/placed/treasure.gd")
const CELL := 0.5

## What every scene has: a clip without the interface, the land settled first, close up (×7 on 9:16), shadows high.
const CLIP := {"frames_ms": 0, "settle": true, "warm": true, "hud": false, "xray": false, "shadows_all": true, "shadow_quality": 4,
	"weather": "clear", "clouds": 0.0, "walk": 0.0, "settings": {"pixel_scale": 4}}

static var SHOTS := {
	# A cast net thrown from a boat (#2063): it opens, falls over a shoal, is drawn in with the fish.
	"water-net": CLIP.merged({"time": 0.42, "season": 1, "place": "lake", "water": 2, "nudge": [3, 7], "ride": "tools:boat", "aside": [0, 2],
		"looks": {"build": "stocky", "skin": 3, "hair": "short", "hair_colour": 6, "eyes": 1, "face": "beard"},
		"wear": ["tools:straw_hat", ["tools:linen_shirt", "plants:dye_red"], ["tools:linen_trousers", "plants:dye_blue"], "tools:high_boots"],
		"hands": {"tool": "tools:big_fishing_net", "facing": "s", "stay": true},
		"film": _net, "track": 0, "frames_every": 156}),
	# A sunken boat (#2016): a shape and bubbles under the surface, a dive, the chest opened.
	"water-chest": CLIP.merged({"time": 0.46, "season": 1, "place": "beach", "water": 5, "nudge": [16.0, 60.0],
		"looks": {"build": "thin", "skin": 4, "hair": "bun", "hair_colour": 2, "eyes": 5},
		"wear": [["tools:linen_shirt", "plants:dye_red"], ["tools:linen_trousers", "plants:dye_yellow"]], "hud_only": ["bag"],
		"film": _chest, "track": 0, "frames_every": 186}),
	# A hot spring in winter (#2039): in from the snow, the frost on the glass thaws.
	"water-spring": CLIP.merged({"time": 0.44, "season": 3, "snow": 1.0, "weather": "snow", "at": [1307, -1451], "clear_glass": true, "chill": [100.0, 0.0], "screen_snow": [0.0, 0.0, 0.0],
		"looks": {"build": "normal", "skin": 1, "hair": "braids", "hair_colour": 4, "eyes": 3, "face": "blush"},
		"wear": [["tools:bandana", "plants:dye_red"], ["tools:linen_shirt", "plants:dye_purple"], ["tools:linen_trousers", "plants:dye_brown"]],
		"film": _spring, "track": 0, "frames_every": 156}),
	# Aquariums (#2065): a live fish let into one at home.
	"water-tank": CLIP.merged({"time": 0.54, "season": 1, "at": [600, -855], "forest": true, "home": [15, 10],
		"looks": {"build": "normal", "skin": 6, "hair": "curls", "hair_colour": 1, "eyes": 2, "on_face": "glasses"},
		"wear": [["tools:linen_shirt", "plants:dye_blue"], ["tools:linen_trousers", "plants:dye_ochre"], "tools:moccasins"],
		"put": [["tools:aquarium", [-5.0, -4.0], {"turn": 0, "top": ["animals:perch", ""]}],
			["tools:large_aquarium", [1.0, -4.0], {"turn": 0, "top": ["animals:spawning_sockeye", "animals:pike", ""]}],
			["tools:fish_bowl", [5.0, -4.0], {"turn": 0, "top": ["animals:roach"]}],
			["tools:table", [-5.0, 1.0], {"top": ["tools:table_cups", "", "tools:table_jug", ""]}], ["tools:wooden_chair", [-3.0, 1.0], {"turn": 3}],
			["tools:chest", [5.0, 1.0]]],
		"film": _tank, "cam_hold": [2.6, 2.5], "frames_every": 168}),
	# Out at sea something stirs under the boat (#2069): a hint and no more.
	"water-deep": CLIP.merged({"time": 0.62, "season": 1, "at": [1462, -32], "y": 21, "ride": "tools:boat", "ride_way": [1, 0.0],
		"looks": {"build": "thin", "skin": 2, "hair": "ponytail", "hair_colour": 3, "eyes": 4, "face": "freckles"},
		"wear": [["animals:wool_hat", "plants:dye_yellow"], ["animals:wool_sweater", "plants:dye_red"], "tools:leather_trousers", "tools:high_boots"],
		"film": _deep, "track": 0, "frames_every": 228}),
}


## Sends the walker to the spot `x`, `z` cells off the clip's first place, slowing down as it comes; `pace` at the most.
static func _to(f, x: float, z: float, pace: float) -> void:
	var p: Vector3 = (f.main.player.position - f.home) / CELL
	var left := Vector2(x - p.x, z - p.z)
	f.main.bot.way = left.normalized() * pace * smoothstep(0.0, 2.0, left.length()) if left.length() > 0.15 else Vector2.ZERO


## Every beast within `reach` world units is gone, but those of `but`.
static func _alone(m, reach: float, but := []) -> void:
	var life = m.session.wildlife
	for a in life.animals.duplicate():
		if a.pos.distance_to(m.host.player.position) < reach and not a in but:
			life.take(a)


static func _net(f, i: int) -> void:
	var m = f.main
	var life = m.session.wildlife
	var who = m.host.player
	if f.first:
		f.memo.fish = []
		var at: Vector3 = who.position + Vector3(0, 0, 5.5) * CELL
		at.y = life.water_top(at.x, at.z)
		f.memo.at = at
		print("water net at ", at, " player ", who.position / CELL)
		who.skills.points["core:fishing"] = 1e9
		who.skills._level("core:fishing")
		var kinds := ["animals:roach", "animals:perch", "animals:roach", "animals:pike", "animals:roach", "animals:perch", "animals:roach"]
		for k in kinds.size():
			var off := Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * (0.3 + 0.13 * k)
			var fish = life._add(kinds[k], at + off - Vector3(0, life.DIP * CELL, 0))
			fish.think = 1000.0
			fish.vel = Vector2.ZERO
			f.memo.fish.append(fish)
	_alone(m, 14.0, f.memo.fish)
	var at: Vector3 = f.memo.at
	if i == 18:
		m.controls.dig_at(Vector3i(floori(at.x / CELL), floori(at.y / CELL - 0.01), floori(at.z / CELL)), Vector3i(0, 1, 0))
	if i == 160:
		print("water got ", who.inventory.count("animals:roach"), " ", who.inventory.count("animals:perch"), " ", who.inventory.count("animals:pike"))


static func _chest(f, i: int) -> void:
	var m = f.main
	if f.first:
		var w = m.session.wrecks
		var r: Dictionary = Records.sunken().filter(func(q): return q.id.ends_with("rowboat_lies"))[0]
		var me: Vector3 = m.player.position / CELL
		var best := Vector3i(-1, -1, -1)
		var least := INF
		var were: Array = w.players
		w.players = []
		for z in range(-30, 31):
			for x in range(-30, 31):
				var c := Vector2i(int(me.x) + x, int(me.z) + z)
				var far: float = Vector2(x, z).length() + 40.0 * (m.world.open_water(c.x, c.y, m.world.size_y) + 1)
				if w._suits(r, c):
					var y: int = w.fits(r, c, 0)
					if y >= 0 and far - 40.0 * y < least:
						least = far - 40.0 * y
						best = Vector3i(c.x, y, c.y)
		w.lay(r, best, 0)
		w.players = were
		for e in m.session.placed.near(Vector2i(best.x, best.z), Vector2i(best.x + 9, best.z + 9)):
			if e.items != null:
				f.memo.chest = e
				# One of the finds it may hold that shows well.
				for k in 2000:
					if e.items.count("animals:pearl") > 0 and e.items.count("tools:silver_ring") > 0:
						break
					e.items.slots.fill(null)
					Treasure.fill_into(e.items, e.item)
				print("water loot ", e.items.slots)
		print("water wreck ", best, " player ", me)
		var top: int = m.world.open_water(best.x, best.z, m.world.size_y)
		m.player.position = Vector3(best.x + 1.0, top + 0.2, best.z + 11.0) * CELL
		m.host.player.teleport(m.player.position)
		f.home = m.player.position
	m.host.player.vitals.harm = false
	if i == -20:
		# The bag names only the hotbar's row as locked, nothing in it is new.
		f.phone()
		f.no_toasts()
		m.settings.set_bag_switch("lock", 1)
		m.hud.bag.craft._start_marks()
		m.hud.bag.craft._marks.read_all(PackedStringArray(m.workshop.recipes().map(func(q: Dictionary) -> String: return "r:" + q.id)
			+ Content.records("guide").map(func(q: Dictionary) -> String: return "g:" + q.id)))
	if i == 2:
		m.effects.water.wrecks._wait = 0.0
	if i == 40:
		m.player.body.dives = true
	_to(f, 3.0, -4.0, 0.7)
	if i == 100 and f.memo.has("chest"):
		var t: Dictionary = m.gathering.target_at(m.view.screen_of(m.session.placed.center(f.memo.chest)))
		print("water by the chest ", (m.player.position - f.home) / CELL, " ", t.keys())
		if t.has("prop"):
			m.controls.cooldown = 0.0
			m.controls._gather(t)
	if i == 150:
		m.hud.bag.take_all_out()


static func _spring(f, i: int) -> void:
	var m = f.main
	if f.first:
		print("water pool ", f.home / CELL)
		var at: Vector3 = f.home / CELL + Vector3(-9.0, 0.0, 1.0)
		at.y = m.world.surface_y(floori(at.x), floori(at.z))
		m.player.position = at * CELL
		m.host.player.teleport(m.player.position)
	m.host.player.vitals.harm = false
	if i > 0:
		_to(f, 1.0, 2.0, 0.42)


static func _tank(f, i: int) -> void:
	var m = f.main
	var who = m.host.player
	if f.first:
		who.inventory.add("animals:parrotfish", 1)
		who.inventory.add("animals:roach", 1)
		for e: Dictionary in m.session.placed.things:
			if m.session.placed.center(e).distance_to(m.player.position) < 8.0:
				f.memo[e.item] = e
		# Under the same cut of the roof from the first frame on.
		m.player.position += Vector3(-2.6, 0.0, -2.1) * CELL
		m.host.player.teleport(m.player.position)
		print("water tank ", f.memo.keys(), " ", who.inventory.slots)
	if i == -20:
		m.controls.put_in_hand("animals:parrotfish", 0, false)
	# To the large one, a fish let in; then along the wall to the small one, another let in.
	if i > 0:
		_to(f, 0.0 if i < 62 else -2.6, -2.1, 0.4)
	if i == 48:
		print("water let in ", m.session.placed.tap_tank(who, f.memo["tools:large_aquarium"]), " held ", who.held())
	if i == 70:
		m.controls.put_in_hand("animals:roach", 0, false)
	if i == 112:
		print("water let in ", m.session.placed.tap_tank(who, f.memo["tools:aquarium"]), " held ", who.held())
	if i in [44, 108]:
		m.player.facing = "n"


static func _deep(f, i: int) -> void:
	var m = f.main
	_alone(m, 20.0)
	m.bot.way = Vector2(0.45, 0.0) * (1.0 - smoothstep(50.0, 90.0, i))
	if f.first:
		f.memo.up = []
		for k in 5:
			var b = WreckBubbles.new(m, m.effects.water)
			m.add_child(b)
			b._bubbles.emission_box_extents = Vector3(CELL * 1.2, 0.02, CELL * 0.9)
			f.memo.up.append(b)
	if i == 20:
		var p: Vector3 = m.player.position
		m.effects.whales.hold({"id": -7, "kind": "humpback", "at": Vector2(p.x + 2.0, p.z - 33.6), "way": PI * 0.5, "bend": 0.0, "size": 10.0, "length": 62.5,
			"pace": 3.6, "till": 400.0, "deep": 1.44, "acts": [], "age": 9.0})
	# It stays one dark shade in the deep and stops right under the boat: nothing of what it is can be told.
	for one: Dictionary in m.effects.whales.swimmers.values():
		one.age = 9.0 + 5.0 * (1.0 - pow(1.0 - clampf((i - 20) / 180.0, 0.0, 1.0), 2.0))
		if one.m != null:
			for what: String in ["shallow", "deep"]:
				(one.m.material_override as ShaderMaterial).set_shader_parameter(what, Color("#0a2038"))
	for k in 5:
		if i == 70 + k * 13:
			var b = f.memo.up[k]
			var off := [Vector2(3, -2), Vector2(-3.5, 1), Vector2(2, 3), Vector2(-2, -3.5), Vector2(4, 1)][k] as Vector2
			var at: Vector3 = m.player.position + Vector3(off.x, 0, off.y) * CELL
			at.y = m.effects.water.water_top(floori(at.x / CELL), floori(at.z / CELL))
			b._bubbles.position = at
			b._bubbles.emitting = true
			m.effects.water.ring(at)
	if i in [100, 150]:
		m.boats.rock(m.player.position + Vector3(3, 0, -3), 20.0, 0.35)
