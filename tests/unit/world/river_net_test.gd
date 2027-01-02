extends "res://tests/unit/world/generation_test.gd"
## The net of rivers (setting nets 1, RiverNet): every stream goes down to the sea or a lake, grows by what joins it and
## never climbs; the net is the same however it was asked; its land has arms, oxbows and deltas, no water leaks from it, and
## its currents and runs of fish go along it. The helpers that judge land are generation_test.gd's.

const Currents := preload("res://src/shared/world/currents.gd")
const OPTIONS := {"caves": 0, "relief": 1, "climate": 1, "cave_shape": 2, "landscape": 1, "slopes": 1, "shores": 1, "hillsides": 1,
	"edges": 1, "grounds": 1, "islands": 1, "banks": 1, "swamps": 1, "drylands": 1, "springs": 1, "smooth": 1, "pools": 1, "nets": 1}
const SEED := 14
## In that world: a river with an oxbow where a brook joins it, a river's two arms, a brook down a mountain by falls.
const MEETING := Vector2i(1060, -800)
const ARMS := Vector2i(1290, -2066)
const BROOK := Vector2i(915, 1302)


func run() -> void:
	var gen := WorldGen.new(SEED, 48, OPTIONS, false)
	_test_streams(gen)
	_test_density()
	_test_same(gen)
	_test_shapes(gen)
	_test_tight()
	_test_flow(gen)


## Every stream ends in the sea or a hollow, carries more and lies no higher the farther down.
func _test_streams(gen: WorldGen) -> void:
	var net = gen.net
	var streams := 0
	var joined := 0
	var hollows := 0
	var land := 0
	var wrong := 0
	for z in range(-16, 16):
		for x in range(-16, 16):
			var c := Vector2i(x, z)
			land += int(net.pot(c) > 0.0)
			hollows += int(net.pot(c) > 0.0 and net.down(c) == net.NONE)
			if not net.shown(c):
				continue
			streams += 1
			joined += int(net.ups(c).filter(net.shown).size() > 1)
			var at := c
			for i in 200:
				var to: Vector2i = net.down(at)
				if to == net.NONE or net.pot(to) <= 0.0:
					break
				if not net.shown(to) or net.carries(to) <= net.carries(at) or net.climb(to) > net.climb(at) or i == 199:
					wrong += 1
					break
				at = to
	_check(streams > 60 and joined > 12 and wrong == 0, "streams join and run down to the sea (%d nodes, %d meetings, %d wrong)" % [streams, joined, wrong])
	_check(hollows * 50 < land, "few rivers end in a hollow: %d of %d nodes" % [hollows, land])


## The setting «Rivers and lakes» says how many streams show.
func _test_density() -> void:
	var counts := []
	for level in 3:
		var net = WorldGen.new(SEED, 48, OPTIONS.merged({"rivers": level}, true), false).net
		var n := 0
		for z in range(-10, 10):
			for x in range(-10, 10):
				n += int(net.shown(Vector2i(x, z)))
		counts.append(n)
	_check(counts[0] < counts[1] and counts[1] < counts[2], "more rivers by the setting: %s" % [counts])


## The land is the same from a net worked out a step at a time, from one asked at once, and from one asked elsewhere first.
func _test_same(gen: WorldGen) -> void:
	var apart := 0
	for at: Vector2i in [MEETING, ARMS, BROOK]:
		var stepped := WorldGen.new(SEED, 48, OPTIONS, false)
		var steps := 0
		while stepped.net.settle(at.x, at.y, 22, 22):
			steps += 1
		_check(steps > 20 and steps < 5000, "the net round a chunk is worked out in steps (%d)" % steps)
		var fresh := WorldGen.new(SEED, 48, OPTIONS, false)
		var a: Dictionary = stepped.lay_out(at.x, at.y, 22, 22)
		for other: Dictionary in [fresh.lay_out(at.x, at.y, 22, 22), gen.lay_out(at.x, at.y, 22, 22)]:
			for k: String in ["heights", "water", "feature", "falls", "biome"]:
				apart += int(a[k] != other[k])
	_check(apart == 0, "a river lies the same however it was asked for (%d fields apart)" % apart)


func _test_shapes(gen: WorldGen) -> void:
	var lay: Dictionary = gen.lay_out(MEETING.x - 64, MEETING.y - 64, 128, 128)
	_check(lay.feature.count(WorldGen.LAKE) > 200 and lay.feature.count(WorldGen.RIVER) > 2000, "an oxbow's still water by a river")
	lay = gen.lay_out(ARMS.x - 64, ARMS.y - 64, 128, 128)
	_check(Array(lay.flows).count(1.0 + gen.net.ARM) > 300, "a river's arm")
	lay = gen.lay_out(BROOK.x - 48, BROOK.y - 48, 96, 96)
	_check(lay.falls.count(2) > 2, "a brook falls down its mountain")
	var delta: Vector2i = gen.find_place("delta", MEETING, 1500)
	_check(delta != MEETING and gen.lay_out(delta.x, delta.y, 1, 1).feature[0] == WorldGen.RIVER, "and a delta is found: %s" % delta)


## Chunks made round these rivers hold their water.
func _test_tight() -> void:
	for at: Vector2i in [MEETING, BROOK]:
		var gen := WorldGen.new(SEED, 48, OPTIONS, false)
		var key := Vector2i(floori(at.x / 16.0), floori(at.y / 16.0))
		gen.generate_area(key - Vector2i.ONE, key + Vector2i(2, 2))
		var keys := []
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				keys.append(key + Vector2i(dx, dz))
		var leaks := _leaks(gen.world, keys)
		# (A cell or two at the lip of a fall, as ever: generation_test.gd.)
		_check(leaks <= 4, "no water leaks from the rivers at %s: %d" % [at, leaks])


## The water runs down the net: followed, it comes to the sea; an oxbow's stands. The fish find its middle.
func _test_flow(gen: WorldGen) -> void:
	var flows := Currents.new(gen)
	var walk := Vector2(BROOK) + Vector2(0.5, 0.5)
	walk = flows.middle(walk).at
	var back := 0
	var steps := 0
	var last := Vector2.ZERO
	var level := 99
	var climbed := 0
	var end := -1
	for i in 2000:
		var here := flows.middle(walk)
		if here.is_empty():
			break
		end = here.feature
		if end == WorldGen.OCEAN:
			break
		back += int((here.tangent as Vector2).dot(last) < -0.5)
		climbed += int(here.water > level)
		level = mini(level, here.water) if here.water >= 0 else level
		last = here.tangent
		walk = here.at + here.tangent * 4.0
		steps += 1
	_check(steps > 20 and end == WorldGen.OCEAN and back == 0 and climbed == 0,
		"down a brook one comes to the sea: %d steps, %d back, %d up, at %s" % [steps, back, climbed, walk])
	var lay: Dictionary = gen.lay_out(MEETING.x - 64, MEETING.y - 64, 128, 128)
	var runs := 0
	var stands := 0
	var wrong := 0
	for j in range(0, lay.feature.size(), 37):
		var v := flows.at(lay.x0 + j % 128, lay.z0 + j / 128)
		if lay.feature[j] == WorldGen.RIVER:
			runs += 1
			wrong += int(v.length() < Currents.SPEED * Currents.AT_BANK - 0.01 or v.length() > Currents.SPEED + 0.01)
		elif lay.feature[j] == WorldGen.LAKE:
			stands += 1
			wrong += int(v != Vector2.ZERO)
	_check(runs > 50 and stands > 5 and wrong == 0, "the river runs, its oxbow stands: %d, %d, %d wrong" % [runs, stands, wrong])
	var mid := flows.middle(Vector2(MEETING))
	_check(flows.rises(mid.at, mid.tangent) == -mid.tangent and flows.rises(mid.at, -mid.tangent) == -mid.tangent, "the way up is against it")
