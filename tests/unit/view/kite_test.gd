extends "res://tests/unit/test_case.gd"
## A kite flown (KiteView): a thing of its own that the wind carries and the cord keeps, not a part of its figure: it lies
## where it fell while its flyer walks about, flies the steeper the harder the wind blows and is pressed down by a gale,
## rises behind one who runs in still air, keeps out of walls, comes back to the hand; its cord runs from
## the reel in the hand (Figure, SpriteSheet.grips), its picture at each lean.

const KiteView := preload("res://src/client/view/models/kite_view.gd")
const Figure := preload("res://src/client/view/figures/figure.gd")
const BenchKites := preload("res://src/client/ui/bench/bench_kites.gd")
const KITE := {"line": 4.5, "lift": 0.25, "full": 1.2, "low": 25.0, "high": 65.0, "gale": 24.0, "cloth": [], "trim": Color.YELLOW}
const FEET := Vector3(10.0, 0.5, 10.0)
const HAND := Vector3(0.3, 0.5, 0.0)
const EAST := Vector2(1.0, 0.0)
const DT := 1.0 / 30.0


class Look:
	func look(id: String) -> Dictionary:
		return {"kite": KITE if id == "tools:kite" else {}}


class Game:
	extends Node3D
	var hands := Look.new()
	var player := {"position": FEET}
	var world = null


## Where the kites here are flown from: a flyer who walks.
var _feet := FEET


func run() -> void:
	_test_lies()
	_test_wind()
	_test_run()
	_test_walls()
	_test_reel()
	_test_grips()
	_test_picture()
	_test_bench()


func _kite() -> KiteView:
	_feet = FEET
	var k := KiteView.new()
	k._rng.seed = 7
	k._phase = 0.0
	k._launch(FEET + HAND, EAST)
	return k


## Flies `k` for `seconds` in wind `air` to the east, its flyer walking `pace` (units a second, x and z); the mean, the
## lowest and the highest height of it over the feet in the second half.
func _fly(k: KiteView, seconds: float, air: float, pace := Vector2.ZERO, up := true) -> Vector3:
	var sum := 0.0
	var low := INF
	var high := -INF
	var n := roundi(seconds / DT)
	for i in n:
		_feet += Vector3(pace.x, 0.0, pace.y) * DT
		k._step(KITE, _feet + HAND, _feet, air, EAST, up, DT)
		k._shown = k._at
		if i >= n / 2:
			var h := k._at.y - _feet.y
			sum += h / (n - n / 2)
			low = minf(low, h)
			high = maxf(high, h)
	return Vector3(sum, low, high)


## In still air it falls and lies; walked about within its cord it stays where it is, and past it it is dragged.
func _test_lies() -> void:
	var k := _kite()
	_fly(k, 4.0, 0.0)
	var lay: Vector3 = k._at
	_check(k._down == 1.0 and lay.y < FEET.y + 0.1, "in still air it lies on the ground: %s" % [lay - FEET])
	_check(lay.distance_to(FEET) > 0.8, "off its flyer: %.2f" % lay.distance_to(FEET))
	_fly(k, 1.0, 0.0, Vector2(1.2, 0.8))
	_fly(k, 1.0, 0.0, Vector2(-1.0, 0.6))
	_check(k._at.is_equal_approx(lay), "it stays there while they walk round it: %s" % [k._at - lay])
	_fly(k, 8.0, 0.0, Vector2(-0.8, 0.0))
	_check(k._at.x < lay.x - 1.0 and k._at.distance_to(_feet + HAND) < 4.6, "and comes after them at the end of its cord: %s" % [k._at - lay])
	k.free()


func _test_wind() -> void:
	var k := _kite()
	var light := _fly(k, 14.0, 0.35)
	_check(k._at.x > FEET.x + 3.0 and light.y > 0.6 and k._down == 0.0, "a light breeze carries it downwind, low: %s at %s" % [light, k._at - FEET])
	_check(absf(k._at.distance_to(_feet + HAND) - 4.5) < 0.1, "at the end of its cord")
	var strong := _fly(k, 14.0, 1.2)
	_check(strong.x > light.x + 1.5, "a strong wind holds it high: %s over %s" % [strong, light])
	var gale := _fly(k, 20.0, 2.5)
	_check(gale.x < strong.x - 0.8 and gale.z - gale.y > strong.z - strong.y, "a gale presses it down and throws it up and down: %s" % gale)
	_check(k._at.x > FEET.x + 1.5, "downwind still")
	_fly(k, 6.0, 0.0)
	_check(k._down == 1.0, "the wind gone, it falls")
	k.free()


## One who runs in still air pulls it up behind them; standing again, they see it fall.
func _test_run() -> void:
	var k := _kite()
	_fly(k, 2.0, 0.0)
	var ran := _fly(k, 4.0, 0.0, Vector2(-4.0, 0.0))
	_check(ran.x > 2.0 and k._at.x > _feet.x, "it flies behind one running: %s at %s" % [ran, k._at - _feet])
	_fly(k, 6.0, 0.0)
	_check(k._down == 1.0, "and falls when they stand")
	k.free()


## Dragged along the ground it keeps out of a wall; under a roof nothing holds it up.
func _test_walls() -> void:
	var w := _flat(64)
	for z in range(10, 30):
		for y in range(1, 9):
			w.set_cell(26, y, z, Mat.DIRT)
	var k := _kite()
	k.find_ground(w)
	_fly(k, 10.0, 0.35)
	_check(k._at.x < 26 * WorldData.CELL + 0.01, "a wall stops it: %s" % k._at)
	k.free()
	for x in range(18, 40):
		for z in range(10, 30):
			w.set_cell(x, 9, z, Mat.DIRT)
	k = _kite()
	k.find_ground(w)
	_fly(k, 6.0, 1.0)
	_check(k._roofed(k._at) and k._down == 1.0, "under a roof it lies in any wind: %s" % k._at)
	k.free()


## Reeled in it comes back to the hand, however high it was.
func _test_reel() -> void:
	var k := _kite()
	_fly(k, 12.0, 1.0)
	_fly(k, 1.5, 1.0, Vector2.ZERO, false)
	_check(k._line <= KiteView.IN_HAND and k._at.distance_to(_feet + HAND) < 0.5, "it is in the hand again: %.2f" % k._line)
	k.free()


## The reel's place is known in every facing of either hand, on that hand's side.
func _test_grips() -> void:
	var thing := {"sprite": "res://content/tools/kite/sprites/held/kite_reel.png", "anim": "reach", "kite": KITE}
	var at := {}
	for hand in ["left", "right"]:
		var f := Figure.new([], {"left": thing if hand == "left" else {}, "right": thing if hand == "right" else {}, "active": hand})
		var steps := 0
		while not f.step() and steps < 100000:
			steps += 1
		var known := 0
		for row in f.target.directions.size():
			known += int(f.target.grips.has(Vector2i(0, row)))
		_check(known == f.target.directions.size(), "the reel in the %s hand is known in each facing: %d" % [hand, known])
		at[hand] = f.target.grips.get(Vector2i(0, f.target.directions.find("s")), Vector2i.ZERO)
	_check(at.left.x > at.right.x + 4, "the left hand's to the right of the one facing us: %s" % at)


## Upright, on its side and turned over it is the same kite, whole in its square.
func _test_picture() -> void:
	var counts := []
	for i in 8:
		var img := KiteView.picture(Color.RED, Color.YELLOW, TAU * i / 8)
		var n := 0
		var colours := {}
		for y in KiteView.SIDE:
			for x in KiteView.SIDE:
				if img.get_pixel(x, y).a > 0.5:
					n += 1
					colours[img.get_pixel(x, y).to_html()] = true
		counts.append(n)
		_check(colours.size() == 4, "its two cloths, the sticks and the edge show at turn %d: %d" % [i, colours.size()])
	_check(counts.max() - counts.min() < counts.max() / 4, "as large at every lean: %s" % [counts])
	var folded := KiteView.picture(Color.RED, Color.YELLOW, 0.0, 0.5).get_used_rect().size
	_check(folded.x < KiteView.WIDE - 3 and folded.y == KiteView.TALL, "edge on it is narrower, not shorter: %s" % folded)


## The benchmark's kites (BenchKites) are flown round the player and gone after the case.
func _test_bench() -> void:
	var game := Game.new()
	var bench = BenchKites.make(game, 8)
	_check(bench != null and game.get_child_count() == 8 and bench._kite == KITE, "eight kites for the benchmark")
	bench.drop()
	_check(game.get_children().all(func(k: Node) -> bool: return k.is_queued_for_deletion()), "and none after it")
	game.free()
