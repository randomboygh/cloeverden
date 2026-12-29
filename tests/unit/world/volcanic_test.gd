extends "res://tests/unit/test_case.gd"
## What a volcano gives (decision 239): the tool each thing of it takes (Tools.can_dig, can_break, lacking); the
## deposits lying on its ground (a plant with `breaks_to`, ActionsDig.deposit_at): broken off with a tool strong enough,
## keeping the ground under them from a weaker one, back in spring, none on ground just opened or laid by hand; the
## obsidian in the rock round a lava cave (found_here); the crust that grows by springs and not by the sea
## (`fresh_water`); the lights with a flame of their own colour (`flame_tint`); the blue fires round a crater by night
## (CraterFires); the ash that falls now and then (Ashfall): when, where, what it does and how it is drawn (AshFall). The ash and the pumice in a bed are in farming_test.gd.

const CraterFires := preload("res://src/client/view/effects/crater_fires.gd")
const LavaVents := preload("res://src/client/view/effects/lava_vents.gd")
const Effects := preload("res://src/client/view/effects/effects.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Player := preload("res://src/client/view/figures/player.gd")
const PointerWords := preload("res://src/client/input/touch/pointer_words.gd")
const Ashfall := preload("res://src/shared/game/nature/ashfall.gd")
const AshFall := preload("res://src/client/view/effects/ash_fall.gd")
const DigActions := preload("res://src/shared/game/hands/actions_dig.gd")

const WaterMesher := preload("res://src/client/world/water_mesher.gd")
## A pool of hot water that goes up and down in steps in a world without pools 1 (its middle column).
const SPRINGS_SEED := 20261018
const SPRINGS_AT := Vector2i(1079, -1362)

const OBSIDIAN := "resources:obsidian"
const BASALT := "resources:basalt"
const SHARDS := "resources:obsidian_shards"
const CRUST := "resources:sulfur_crust"
const IRON := "tools:iron_pickaxe"
const STEEL := "tools:steel_pickaxe"
## The weakest tool that takes each thing of a volcano (the user's ask, 2026-12-22): the cells, then the deposits.
const LEAST_CELLS := {"resources:basalt": IRON, "resources:ash": "tools:iron_shovel"}
const LEAST_DEPOSITS := {"resources:obsidian_shards": STEEL, "resources:sulfur_crust": IRON, "resources:pumice_lumps": "tools:iron_shovel"}


## A generator that says all rock belongs to one kind of cave.
class OneCave:
	var kind := Biomes.NONE

	func cave_kind_at(_x: int, _y: int, _z: int) -> int:
		return kind


## Night for the fires, and no snow.
class NightSky:
	var daylight := 0.0


class NoSnow:
	var snow := 0.0


func run() -> void:
	_test_tools()
	_test_words()
	_test_deposits()
	_test_bare_ground()
	_test_levelled()
	_test_lava_cave()
	_test_springs()
	_test_hot_water()
	_test_bath()
	_test_level_pools()
	_test_blue_flame()
	_test_warm_lights()
	_test_crater_fires()
	_test_ash_falls()
	_test_ash_seen()


## Flat land, `top` two cells thick on stone (its ground at y 2), as the world grew it.
func _of(top: int, size := 48) -> WorldData:
	var w := WorldData.new(16, Vector2i(size, size))
	for z in size:
		for x in size:
			w.set_cell(x, 0, z, Mat.STONE)
			for y in [1, 2]:
				w.set_cell(x, y, z, top)
				w.set_natural(x, y, z, true)
	return w


## Every deposit `id` on the ground (at y 2) of a land of _of, but at its edges.
func _deposits(actions: WorldActions, id: String) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for z in range(4, 44):
		for x in range(4, 44):
			if actions.deposit_at(Vector3i(x, 2, z)) == id:
				out.append(Vector3i(x, 2, z))
	return out


## How many of `id` lie on the ground of `w`, taken away as they are counted.
func _take(w: WorldData, id: String) -> int:
	var n := 0
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			n += WorldActions.count(d) if d[0] == id else 0
	w.drops.clear()
	return n


func _stand(who, cell: Vector3i) -> void:
	who.position = (Vector3(cell) + Vector3(0.5, 1.0, 1.5)) * WorldData.CELL


func _test_tools() -> void:
	for id: String in LEAST_CELLS.keys() + LEAST_DEPOSITS.keys():
		var lies := LEAST_DEPOSITS.has(id)
		var rec: Dictionary = Plants.BY_ID[id] if lies else Mat.RECORDS[Mat.index(id)]
		var least := Items.get_item(LEAST_DEPOSITS[id] if lies else LEAST_CELLS[id])
		var wrong := []
		for tool_id: String in Array(Items.IDS) + [""]:
			var t := Tools.of(tool_id)
			var takes := Tools.can_break(t, rec) if lies else Tools.can_dig(t, Mat.index(id))
			if takes != (t.tool == least.tool and t.power >= least.power):
				wrong.append(tool_id)
		_check(wrong.is_empty() and Tools.least_of(rec.dig, int(rec.hardness)) == least.id,
			"%s comes to %s and better ones, to nothing else: %s" % [id, least.id, wrong])
		var said := Lang.t(Tools.lacking(Tools.of("tools:stone_pickaxe"), rec))
		_check(said.contains(Lang.t(Items.title(least.id))), "a weaker tool is told which one takes it: %s" % said)
	var soft := []
	for m in Mat.COUNT:
		if Mat.RECORDS[m].dig == "shovel" and Mat.RECORDS[m].hardness <= Tools.SOFT:
			for tool_id: String in ["", "tools:stone_pickaxe", "tools:wooden_shovel"]:
				if not Tools.can_dig(Tools.of(tool_id), m):
					soft.append([Mat.IDS[m], tool_id])
	_check(soft.is_empty() and Tools.can_dig(Tools.HAND, Mat.DIRT) and Tools.can_dig(Tools.HAND, Mat.index("resources:black_sand")),
		"other soft ground still comes to bare hands, a pickaxe and a wooden shovel: %s" % [soft])
	_check(Mat.RECORDS[Mat.index("resources:cut_basalt")].hardness == Mat.RECORDS[Mat.index("materials:cut_stone")].hardness
		and Tools.can_dig(Tools.of("tools:stone_pickaxe"), Mat.index("resources:cut_basalt"))
		== Tools.can_dig(Tools.of("tools:stone_pickaxe"), Mat.index("materials:cut_stone")), "cut basalt set down is taken back as cut stone is")


## The few words under the finger: what a tool too weak says of a deposit and of hard ground.
func _test_words() -> void:
	var shards: Dictionary = Plants.BY_ID[SHARDS]
	var ash: Dictionary = Mat.RECORDS[Mat.index("resources:ash")]
	_check(PointerWords._why_not(Tools.of(IRON), shards) == "[too_hard_n2]" and PointerWords._why_not(Tools.HAND, shards) == "[needs_a_pickaxe_n2]"
		and PointerWords._why_not(Tools.of("tools:wooden_shovel"), ash) == "[needs_a_better_shovel_n2]"
		and PointerWords._why_not(Tools.HAND, ash) == "[needs_a_shovel_n2]", "the words tell a tool too weak from a wrong one")


## Obsidian on basalt: an iron pickaxe, which digs the basalt, takes neither; a steel one breaks the shards off and leaves
## the basalt, takes that with the next swing; the shards are back in spring where the basalt is.
func _test_deposits() -> void:
	var basalt := Mat.index(BASALT)
	var w := _of(basalt)
	var clock := Clock.new()
	clock.season = 1
	var actions := WorldActions.new(w, clock, Rules.new())
	var who := Who.new()
	var lie := _deposits(actions, SHARDS)
	var share := lie.size() / 1600.0
	_check(share > 0.01 and share < 0.12 and DigActions.is_deposit(SHARDS) and not DigActions.is_deposit("plants:flax"),
		"obsidian lies here and there on basalt: %.1f %% of it" % [share * 100.0])
	var cell: Vector3i = lie[0]
	_stand(who, cell)
	who.item = IRON
	_check(Tools.can_dig(who.tool(), basalt) and not actions.works(who.tool(), cell)
		and actions.dug_record(cell).id == SHARDS and actions.dig_at(who, cell, Vector3i.UP).is_empty()
		and w.get_cell(cell.x, cell.y, cell.z) == basalt and actions.deposit_at(cell) == SHARDS and w.drops.is_empty()
		and not who.said.is_empty() and who.said[-1].contains(Lang.t(Items.title(STEEL))),
		"an iron pickaxe takes neither the obsidian nor the basalt under it, and says what does: %s" % [who.said])
	actions.dig(who, [cell] as Array[Vector3i], 0.0)
	_check(w.get_cell(cell.x, cell.y, cell.z) == basalt and w.drops.is_empty(), "nor does a dig asked for past the tap")
	who.item = STEEL
	var bare := cell
	for x in range(cell.x - 2, cell.x + 3):
		if actions.deposit_at(Vector3i(x, cell.y, cell.z)) == "":
			bare = Vector3i(x, cell.y, cell.z)
	_check(bare != cell and actions.dig_targets(who, [bare, cell] as Array[Vector3i], who.tool(), 1) == ([cell] as Array[Vector3i]),
		"the action button goes for the obsidian in reach before the basalt nearer")
	_check(actions.dig_at(who, cell, Vector3i.UP).has("swing") and w.get_cell(cell.x, cell.y, cell.z) == basalt
		and actions.deposit_at(cell) == "", "a steel pickaxe breaks the obsidian off and leaves the basalt")
	var got := _take(w, OBSIDIAN)
	_check(got >= 1 and got <= 2, "a piece of it falls, now and then one more: %d" % got)
	_check(actions.dig_at(who, cell, Vector3i.UP).has("swing") and w.get_cell(cell.x, cell.y, cell.z) == Mat.AIR
		and _take(w, BASALT) == 1, "the next swing takes the basalt, a block of itself")
	var other: Vector3i = lie[lie.size() - 1]
	_stand(who, other)
	actions.dig_at(who, other, Vector3i.UP)
	var copy := WorldData.new(16, Vector2i(48, 48))
	var key := WorldData.chunk_key(other.x, other.z)
	var fresh := WorldActions.new(copy, clock, Rules.new())
	_check(copy.unpack_chunk(bytes_to_var(var_to_bytes(w.pack_chunk(key)))) and fresh.deposit_at(other) == "", "a chunk saved keeps it broken off")
	copy.spring += 1
	_check(copy.spring_reset(key) and fresh.deposit_at(other) == SHARDS, "in spring it lies there again")


## No deposit on basalt just opened from above (a pit would turn up another every few cells) or laid by hand.
func _test_bare_ground() -> void:
	var basalt := Mat.index(BASALT)
	var w := _of(basalt)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Who.new()
	who.item = STEEL
	var under := 0
	for z in range(8, 40):
		for x in range(8, 40):
			var lies := Vector3i(x, 1, z)
			w.set_cell(x, 2, z, Mat.AIR)
			under += int(actions.deposit_at(lies) != "")
			w.set_cell(x, 2, z, basalt)
			w.set_natural(x, 2, z, true)
			actions._deposits.clear()
	var turned_up := 0
	var pulled := 0
	for z in range(8, 40):
		for x in range(8, 40):
			var cell := Vector3i(x, 2, z)
			pulled += int(actions.deposit_at(cell) != "")
			_stand(who, cell)
			while w.get_cell(x, 2, z) != Mat.AIR:
				actions.dig(who, [cell] as Array[Vector3i], 0.0)
			turned_up += int(actions.deposit_at(cell + Vector3i.DOWN) != "")
	_check(under > 10 and pulled > 10 and turned_up == 0,
		"a pit dug in basalt opens no obsidian under what lay on top (%d places it could have been at)" % under)
	for z in range(8, 40):
		for x in range(8, 40):
			w.set_cell(x, 2, z, basalt)
	actions._deposits.clear()
	var laid := 0
	for z in range(8, 40):
		for x in range(8, 40):
			laid += int(actions.deposit_at(Vector3i(x, 2, z)) != "")
	_check(laid == 0, "nor does any come on basalt somebody laid")


## Levelled by a blueprint, the ground goes with what lies on it: both are given, the deposit only to a tool that takes it.
func _test_levelled() -> void:
	var w := _of(Mat.index("resources:ash"))
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Who.new()
	var lie := _deposits(actions, "resources:pumice_lumps")
	_check(lie.size() > 20, "pumice lies on ash: %d" % lie.size())
	for i in 2:
		var cell := lie[i]
		_stand(who, cell)
		var tool_id: String = ["tools:iron_shovel", "tools:wooden_shovel"][i]
		actions.dig(who, [cell] as Array[Vector3i], 0.0, tool_id)
		var gone := w.get_cell(cell.x, cell.y, cell.z) == Mat.AIR
		var pumice := 0
		var ash := 0
		for key: Vector2i in w.drops:
			for d: Array in w.drops[key]:
				pumice += WorldActions.count(d) if d[0] == "resources:pumice" else 0
				ash += WorldActions.count(d) if d[0] == "resources:volcanic_ash" else 0
		w.drops.clear()
		_check(gone and ash == 1 and (pumice >= 1) == (i == 0), "levelled with %s: the ash %d, the pumice %d" % [tool_id, ash, pumice])


## In the rock round a lava cave there is obsidian now and then, for a steel pickaxe only.
func _test_lava_cave() -> void:
	var deep := Mat.index("resources:deepstone")
	var w := _of(deep)
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	var who := Who.new()
	var caves := OneCave.new()
	var cell := Vector3i(20, 1, 20)
	_check(Mat.RECORDS[deep].finds.get(OBSIDIAN, 0.0) > 0.0 and not actions.found_here(OBSIDIAN, cell, Tools.of(STEEL)),
		"with no generator (a client's copy) no rock is a lava cave's")
	actions.gen = caves
	_check(not actions.found_here(OBSIDIAN, cell, Tools.of(STEEL)), "nor is common rock")
	caves.kind = Biomes.index("biomes:lava_cave")
	_check(caves.kind >= 0 and actions.found_here(OBSIDIAN, cell, Tools.of(STEEL)) and not actions.found_here(OBSIDIAN, cell, Tools.of(IRON)),
		"round a lava cave a steel pickaxe finds obsidian, an iron one does not")
	_stand(who, cell)
	for tool_id: String in [IRON, STEEL]:
		who.item = tool_id
		w.set_cell(cell.x, 2, cell.z, Mat.AIR)
		w.set_cell(cell.x, cell.y, cell.z, deep)
		w.set_natural(cell.x, cell.y, cell.z, true)
		actions.dig(who, [cell] as Array[Vector3i], 0.0)
		_check(w.get_cell(cell.x, cell.y, cell.z) == Mat.AIR and who.finds.left.has(OBSIDIAN) == (tool_id == STEEL),
			"dug with %s, a cell of that rock brings the find nearer or not: %s" % [tool_id, who.finds.left])


## Sulphur comes up round fresh water (`fresh_water`: hot springs), not on the sea's shore.
func _test_springs() -> void:
	_check(bool(Plants.custom(CRUST).get("fresh_water", false)), "sulphur grows by fresh water only")
	var sand := Mat.index("resources:black_sand")
	var grown := []
	for sea: int in [0, 2]:
		var w := _of(sand)
		w.sea_level = sea
		for z in range(20, 28):
			for x in range(20, 28):
				w.set_cell(x, 2, z, Mat.WATER)
		var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
		var lie := _deposits(actions, CRUST)
		grown.append(lie.size())
		var far := lie.filter(func(c: Vector3i) -> bool: return Rect2i(16, 16, 16, 16).has_point(Vector2i(c.x, c.z)) == false)
		_check(far.is_empty(), "it keeps by the water: %s" % [far])
	_check(grown[0] > 40 and grown[1] == 0, "round a pool over the sea it is thick, round the sea there is none: %s" % [grown])


## The water of volcanic land is hot (WorldCells.water_heat): it never freezes, whatever the winter, and is marked for the
## shader; the sea by it and water in other land is plain.
func _test_hot_water() -> void:
	var w := _of(Mat.index("resources:black_sand"))
	w.sea_level = 0
	for x in range(20, 24):
		w.set_cell(x, 2, 20, Mat.WATER)
	w.chunk_at(20, 20).biome[WorldData.col_of(20, 20)] = Biomes.VOLCANIC
	w.chunk_at(20, 21).biome[WorldData.col_of(20, 21)] = Biomes.VOLCANIC
	var heat := w.water_heat(20, 20)
	_check(heat > 26.0 and w.water_heat(20, 21) == 0.0, "a spring is hot, dry ground beside it is not: %.0f" % heat)
	w.chunk_at(23, 20).biome[WorldData.col_of(23, 20)] = Biomes.SEA
	w.water_frozen = true
	_check(not w.frozen_at(20, 20) and w.frozen_at(23, 20), "it does not freeze when all other water has")
	w.water_frozen = false
	w.ice_spread = 0.9
	_check(not w.frozen_at(20, 20) and w.ice_margin(20, 20) < 0.0 and w.frozen_at(23, 20), "nor while it freezes")
	var hot := WaterMesher.kind(false, WaterMesher.murk_of(w, 20, 2, 20) / 2.0)
	_check(is_equal_approx(hot, WaterMesher.HOT_KIND) and WaterMesher.murk_of(w, 23, 2, 20) == 0, "the mesh tells the shader")
	var c := w.chunk_at(20, 20)
	c.natural[(2 << WorldData.LAYER_SHIFT) | WorldData.col_of(20, 20)] |= WorldData.SEA_WATER
	_check(w.water_heat(20, 20) == 0.0, "the sea by a volcano is cold")


## A bath in a hot spring in the frost: it warms the body, swimming in it costs no stamina, still in it the body rests as by
## a fire; warmed through it catches no cold wet in the frost; a boat's crew and those in plain water have none of it.
func _test_bath() -> void:
	var w := _of(Mat.index("resources:black_sand"))
	w.sea_level = 0
	w.set_cell(20, 2, 20, Mat.WATER)
	w.set_cell(26, 2, 26, Mat.WATER)
	w.chunk_at(20, 20).biome[WorldData.col_of(20, 20)] = Biomes.VOLCANIC
	w.chunk_at(26, 26).biome[WorldData.col_of(26, 26)] = Biomes.SEA
	var got := {}
	for at: int in [20, 26]:
		var ch := Survivor.new()
		ch.world = w
		ch.clock = Clock.new()
		ch.clock.season = 3
		ch.clock.air_pin = -15.0
		ch.body = Body.new()
		ch.body.swimming = true
		ch.body.water_depth = 1.0
		ch.vitals.warmth = 40.0
		ch.vitals.stamina = 50.0
		var p := Vector3(at + 0.5, 2.0, at + 0.5) * WorldData.CELL
		ch._warm(p, 0.01, 0.5)
		_check(not ch.vitals.bath_rest, "one just come is not at rest")
		for i in 40:
			ch._warm(p, 0.01, 0.5)
			ch.vitals.step(0.5, 0.0, true)
		got[at] = ch
	var hot: Survivor = got[20]
	var cold: Survivor = got[26]
	_check(hot.vitals.warmth > Survivor.WARMED and hot.vitals.warmth < Vitals.HOT and cold.vitals.warmth < 40.0,
		"the spring warms, a lake chills: %.0f, %.0f" % [hot.vitals.warmth, cold.vitals.warmth])
	_check(hot.vitals.stamina > 50.0 and cold.vitals.stamina < 50.0, "and swimming in it costs nothing")
	_check(hot.vitals.bath_rest and hot.sources.get("bath") == "rest" and hot.vitals.extra > 0.0 and not cold.vitals.bathing
		and not cold.sources.has("bath"), "still in it the body rests")
	hot._warm(Vector3(20.5, 2.0, 20.5 + 0.5) * WorldData.CELL, 0.0, 0.5)
	hot._warm(Vector3(20.5, 2.0, 20.5) * WorldData.CELL, 0.0, 0.5)
	_check(hot.vitals.bathing and not hot.vitals.bath_rest, "one who swims about does not")
	hot.riding = "x"
	_check(hot._bath_heat(Vector3(20.5, 2.0, 20.5) * WorldData.CELL) == 0.0, "nor one aboard a boat")
	hot.riding = ""
	# Out of it into the frost, wet through.
	hot.body.swimming = false
	hot.body.water_depth = 0.0
	hot.vitals.damp = 0.0
	hot._warm(Vector3(24.5, 3.0, 24.5) * WorldData.CELL, 0.0, 5.0)
	_check(not hot.sources.has("bath") and hot.vitals.wet > 0.5 and hot.vitals.damp == 0.0, "warmed through it takes no chill")
	hot.vitals.warmth = 40.0
	hot._warm(Vector3(24.5, 3.0, 24.5) * WorldData.CELL, 0.0, 5.0)
	_check(hot.vitals.damp > 0.0, "till it has cooled")


## Pools 1: the water of a hot spring is level, its dry shore at its level or a level over it, and a window aside holds the
## same; without the setting the same pools go up and down in steps.
func _test_level_pools() -> void:
	var opts := {"caves": 0, "relief": 1, "climate": 1, "cave_shape": 2, "landscape": 1, "slopes": 1, "shores": 1,
		"hillsides": 1, "edges": 1, "grounds": 1, "islands": 1, "banks": 1, "swamps": 1, "drylands": 1, "springs": 1, "smooth": 1}
	const N := 64
	var steps := []
	var wet := []
	var walls := 0
	var differ := 0
	for pools in [0, 1]:
		opts.pools = pools
		var gen := WorldGen.new(SPRINGS_SEED, 48, opts, false)
		var lay := gen.lay_out(SPRINGS_AT.x - 32, SPRINGS_AT.y - 32, N, N)
		var up := 0
		var count := 0
		for lz in range(1, N - 1):
			for lx in range(1, N - 1):
				var j := lz * N + lx
				if lay.water[j] < 0 or lay.biome[j] != Biomes.VOLCANIC:
					continue
				count += 1
				for a: int in [j - 1, j + 1, j - N, j + N]:
					if lay.water[a] >= 0:
						up += int(lay.water[a] != lay.water[j])
					elif lay.heights[a] < lay.water[j]:
						walls += 1
		steps.append(up)
		wet.append(count)
		if pools == 1:
			var aside := gen.lay_out(SPRINGS_AT.x - 25, SPRINGS_AT.y - 27, N, N)
			for lz in range(4, N - 9):
				for lx in range(4, N - 11):
					differ += int(lay.water[(lz + 5) * N + lx + 7] != aside.water[lz * N + lx])
	_check(steps[0] > 20 and steps[1] == 0, "the water of a pool is level with pools 1 (steps %s)" % [steps])
	_check(wet[1] > wet[0] / 3, "and most of the pools stay (columns %s)" % [wet])
	_check(walls == 0, "no water stands over lower ground (%d)" % walls)
	_check(differ == 0, "a window aside holds the same pools (%d differ)" % differ)


## A torch and a lantern of sulphur burn with a flame of its colour and shine in it, in the hand and set down; the empty
## lantern takes sulphur alone.
func _test_blue_flame() -> void:
	var tint: Variant = Items.flame_tint("tools:sulfur_torch")
	_check(tint is Color and tint.b > tint.r and Items.light_tint("tools:sulfur_lantern") == tint and Items.light_tint("tools:torch") == null
		and Items.light_tint("tools:mushroom_lamp") == Items.cold_light("tools:mushroom_lamp") and Items.flame("tools:sulfur_torch"),
		"sulphur has a blue flame, a torch a common one, glowing mushrooms their cold light: %s" % [tint])
	_check(Player.light_of("tools:sulfur_torch") == tint and Player.light_of("tools:torch") == Player.TORCH_COLOR, "the light in the hand is of that colour")
	var e = Effects.new()
	var blue: Dictionary = e.add_lamp(Vector3.ZERO, 6.0, {"item": "tools:sulfur_torch"})
	var warm: Dictionary = e.add_lamp(Vector3.ONE, 6.0, {}, "tools:torch")
	var tongue: Color = blue.flame.color_ramp.sample(0.5)
	var common: Color = warm.flame.color_ramp.sample(0.5)
	_check(blue.light.light_color == tint and warm.light.light_color == Effects.FLAME_COLOR and tongue.b > tongue.r and common.r > common.b
		and not blue.cold, "set down it burns blue beside a common one: %s, %s" % [tongue, common])
	e.flame_style(blue.flame, "tools:torch")
	_check(blue.flame.color_ramp.sample(0.5) == common, "a flame turns common again when the light in the hand does")
	e.flame_style(blue.flame, "tools:mushroom_lamp")
	e.flame_style(blue.flame, "tools:sulfur_torch")
	_check(blue.flame.color_ramp.sample(0.5) == tongue and blue.flame.amount == warm.flame.amount, "and blue again, after glowing motes too")
	e.free()
	var bag := Inventory.new()
	bag.add("animals:fat", 2)
	var before := Items.lamp_oil_in(bag, "tools:sulfur_lantern_empty")
	bag.add("resources:sulfur", 1)
	_check(before == "" and Items.lamp_oil_in(bag, "tools:sulfur_lantern_empty") == "resources:sulfur" and Items.lamp_oil_in(bag, "tools:lantern_empty") == "animals:fat",
		"an empty sulphur lantern takes sulphur and no fat")


## The lights set down far off the view leave the few lights of a phone to what glows here (Effects.warm_lights).
func _test_warm_lights() -> void:
	var e = Effects.new()
	var view := PixelView.screen_plane(Vector3.ZERO)
	var at: Array[Vector3] = [Vector3(3.0, 0.0, 1.0), Vector3(200.0, 0.0, 200.0), Vector3(-220.0, 0.0, 150.0)]
	for p in at:
		e.add_lamp(p, 6.0).light.visible = true
	_check(e.warm_lights(view) == 2, "of three lights one is near, and the torch's room kept: %d" % e.warm_lights(view))
	e.free()


## By night blue fires burn round a crater's molten rock, on the ground that has them (`rim_flame`), at the same places
## every night, a few with a light; none by day, on other ground or under a roof.
func _test_crater_fires() -> void:
	const SIZE := 64
	var basalt := Mat.index(BASALT)
	var lava := Mat.index("resources:lava")
	var w := _of(basalt, SIZE)
	var molten := {}
	var mid := Vector2(32.0, 32.0)
	for z in SIZE:
		for x in SIZE:
			if Vector2(x + 0.5, z + 0.5).distance_to(mid) < 5.0:
				w.set_cell(x, 2, z, lava)
				var key := WorldData.chunk_key(x, z)
				if not molten.has(key):
					molten[key] = PackedVector3Array()
				molten[key].append(Vector3(x + 0.5, 3.0, z + 0.5) * WorldData.CELL)
	var e = Effects.new()
	var vents = LavaVents.new()
	vents.setup(e)
	for key: Vector2i in molten:
		var mats := PackedByteArray()
		mats.resize(molten[key].size())
		mats.fill(lava)
		vents.set_spots(key, molten[key], mats)
	var view := PixelView.screen_plane(Vector3(mid.x, 3.0, mid.y) * WorldData.CELL)
	vents.update(1.0, view, w)
	_check(vents.places[0] != Vector3.INF and absf(vents.rims[0] - 5.0 * WorldData.CELL) < WorldData.CELL * 1.5 and vents.rims[1] == 0.0,
		"the crater is found, with how far its molten rock reaches: %.1f" % vents.rims[0])
	var fires = CraterFires.new()
	fires.setup(e)
	fires.glow._ready()
	var sky := NightSky.new()
	var clock := NoSnow.new()
	var burn := func() -> PackedVector3Array:
		for i in 40:
			fires.update(0.1, view, vents, w, sky, clock)
		return fires.spots.duplicate()
	var first: PackedVector3Array = burn.call()
	var off := []
	for p in first:
		var cell := Vector3i((p / WorldData.CELL).floor())
		var far := Vector2(cell.x + 0.5, cell.z + 0.5).distance_to(Vector2(vents.places[0].x, vents.places[0].z) / WorldData.CELL)
		if cell.y != 3 or w.get_cell(cell.x, 2, cell.z) != basalt or far < 4.0 or far > 5.0 + CraterFires.RING + 2.0:
			off.append(cell)
	_check(first.size() >= 12 and first.size() <= CraterFires.MOST and off.is_empty() and fires.flames.emitting
		and fires.tint == Mat.rim_flames[basalt] and fires.tint.b > fires.tint.r,
		"%d blue fires burn on the basalt round the crater: %s" % [first.size(), off])
	var lit: Array = fires.glow.lights.filter(func(l: OmniLight3D) -> bool: return l.visible)
	_check(not lit.is_empty() and lit.all(func(l: OmniLight3D) -> bool: return l.light_color == fires.tint and l.light_energy > 0.0),
		"the nearest of them light the ground: %d" % lit.size())
	sky.daylight = 1.0
	_check((burn.call() as PackedVector3Array).is_empty() and not fires.flames.emitting
		and fires.glow.lights.all(func(l: OmniLight3D) -> bool: return not l.visible), "none by day")
	sky.daylight = 0.0
	_check(burn.call() == first, "the next night they burn at the same places")
	for z in SIZE:
		for x in SIZE:
			w.set_cell(x, 6, z, Mat.STONE)
	_check((burn.call() as PackedVector3Array).is_empty(), "none under a roof")
	for z in SIZE:
		for x in SIZE:
			w.set_cell(x, 6, z, Mat.AIR)
			if w.get_cell(x, 2, z) == basalt:
				w.set_cell(x, 2, z, Mat.DIRT)
	_check((burn.call() as PackedVector3Array).is_empty(), "nor on ground without them")
	vents.set_spots(Vector2i(0, 0), PackedVector3Array(), PackedByteArray())
	fires.free()
	vents.free()
	e.free()


## Land of basalt, volcanic west of column 24 and with no biome of a volcano east of it.
func _half_volcanic() -> WorldData:
	var w := _of(Mat.index(BASALT), 96)
	for key: Vector2i in w.chunks:
		var c = w.chunks[key]
		c.biome.resize(WorldData.CHUNK * WorldData.CHUNK)
		for i in c.biome.size():
			c.biome[i] = Biomes.VOLCANIC if key.x * WorldData.CHUNK + i % WorldData.CHUNK < 24 else Biomes.BEACH
	return w


## A clock set to `t` seconds after ash began to fall.
func _ash_clock(t: float) -> Clock:
	var clock := Clock.new()
	clock.day = 3
	clock.time_of_day = 0.0
	var step := 5.0 * clock.time_speed / Clock.DAY_LENGTH
	for i in 1200:
		clock.time_of_day = fposmod(clock.time_of_day + step, 1.0)
		if clock.time_of_day < step:
			clock.day += 1
		if Ashfall.since(clock) >= 0.0 and Ashfall.since(clock) < 5.5:
			break
	clock.time_of_day += (t - Ashfall.since(clock)) * clock.time_speed / Clock.DAY_LENGTH
	return clock


## Ash falls once a turn for some three minutes, lies two more, the rain washes it off; it is where the volcanic land is and
## thinner round it; it slows the stamina's return under the open sky, and hands gather it.
func _test_ash_falls() -> void:
	var clock := Clock.new()
	var fell := 0
	var falls := 0.0
	var turns := 20
	var was := false
	for i in turns * int(Ashfall.PERIOD / 10.0):
		var days := (i * 10.0 + Ashfall.PERIOD) * clock.time_speed / Clock.DAY_LENGTH
		clock.day = floori(days)
		clock.time_of_day = days - floorf(days)
		var on := Ashfall.falling(clock) > 0.0
		fell += int(on and not was)
		falls += 10.0 if on else 0.0
		was = on
	_check(absi(fell - turns) <= 1 and absf(falls / fell - Ashfall.FALLS) < 25.0, "ash falls once a turn for three minutes (%d, %.0f s)" % [fell, falls / fell])
	clock.time_speed = 0.0
	_check(Ashfall.falling(clock) == 0.0 and Ashfall.lying(clock) == 0.0, "none while the time stands still")
	clock = _ash_clock(Ashfall.FALLS - 30.0)
	_check(Ashfall.falling(clock) > 0.99 and Ashfall.lying(clock) > 0.99, "it falls and lies")
	clock.rain = 0.6
	_check(Ashfall.lying(clock) == 0.0, "the rain washes it away")
	_check(Ashfall.lying_at(Ashfall.FALLS + 60.0) > 0.3 and Ashfall.lying_at(Ashfall.FALLS + Ashfall.GOES) == 0.0, "it lies a while after")
	var w := _half_volcanic()
	_check(Ashfall.near(w, 10, 40) == 1.0 and Ashfall.near(w, 80, 40) == 0.0, "it falls on the volcanic land, not far from it")
	_check(Ashfall.near(w, 30, 40) > Ashfall.near(w, 50, 40) and Ashfall.near(w, 50, 40) > 0.0, "ever less round it")
	clock.rain = 0.0
	_check(is_equal_approx(Ashfall.rest(clock, w, Vector3(5.0, 1.5, 20.0)), 1.0 - Ashfall.REST)
		and Ashfall.rest(clock, w, Vector3(40.0, 1.5, 20.0)) == 1.0, "the stamina comes back slower in it")
	var acts := WorldActions.new(w, clock, Rules.new())
	var ash := Ashfall.item()
	_check(ash != "" and acts.snow_gathered(Vector3i(10, 2, 40)) == ash and acts.snow_gathered(Vector3i(80, 2, 40)) == "", "hands gather it where it lies")
	_check(acts.snow_gathered(Vector3i(10, 2, 40), {"tool": "shovel"}) == "", "only bare hands do")
	acts.clock = _ash_clock(Ashfall.FALLS + Ashfall.GOES + 20.0)
	_check(acts.snow_gathered(Vector3i(10, 2, 40)) == "", "nothing to gather once it is gone")


## The ash as it is drawn (AshFall): the same dust each time, none far from the volcanic land, nothing kept after it.
func _test_ash_seen() -> void:
	var fine := CPUParticles3D.new()
	var large := CPUParticles3D.new()
	for p: CPUParticles3D in [fine, large]:
		p.mesh = QuadMesh.new()
		p.mesh.material = ShaderMaterial.new()
	var a = AshFall.new(fine, large)
	a._ready()
	a.world = _half_volcanic()
	var strewn := func(from: int, to: int) -> PackedFloat32Array:
		a._buf = PackedFloat32Array()
		for z in range(20, 40):
			for x in range(from, to):
				a._strew(x, z)
		return a._buf
	var there: PackedFloat32Array = strewn.call(0, 16)
	_check(there.size() / 20 > 200 and strewn.call(0, 16) == there, "ash lies on the volcanic land, the same each time (%d)" % (there.size() / 20))
	_check(strewn.call(80, 96).is_empty(), "none far from it")
	a.budget = 1000000
	var on := _ash_clock(Ashfall.FALLS - 30.0)
	for i in 50:
		a.update(0.1, Vector2(5.0, 20.0), 1.0, on, 1.0, true, true)
	_check(a.visible and a.ash > 0.9 and fine.emitting and not a._laid.is_empty(), "it is seen to fall and to lie")
	_check(a.on_trees() > 0.5, "on the trees too")
	a.update(0.1, Vector2(5.0, 20.0), 1.0, on, 1.0, true, false)
	_check(not fine.emitting and a.visible, "no flakes for one in a house")
	var off := _ash_clock(Ashfall.FALLS + Ashfall.GOES + 20.0)
	for i in 60:
		a.update(0.1, Vector2(5.0, 20.0), 1.0, off, 1.0, true, true)
	_check(not a.visible and a._laid.is_empty() and a.ash == 0.0 and a.on_trees() == 0.0, "nothing is kept once it is gone")
	a.free()
	fine.free()
	large.free()
