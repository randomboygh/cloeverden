extends "res://tests/unit/test_case.gd"
## The splashes the fish make on the water (FishSplashes): the sheet they are drawn from, a splash's pictures from first to
## last and how they fade, where there is none, how many at once; the wake of a fish by the surface, and one diving away from
## someone; which splash goes with a leap, a fall back in and a leister's strike (WaterEffects).

const FishSplashes := preload("res://src/client/view/effects/fish_splashes.gd")
const WaterEffects := preload("res://src/client/view/effects/water_effects.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const FRAME := 1.0 / FishSplashes.FLIES


## The water it asks for its surface: open at 3 units up wherever x is under `shore` cells.
class Water:
	var shore := 100

	func water_top(x: int, _z: int, _y := 0) -> float:
		return 3.0 if x < shore else -INF


class Fish:
	var kind := "animals:roach"
	var pos := Vector3(4.0, 2.8, 4.0)
	var hop := 0.0
	var moving := true
	var state := "wander"
	var gone := false


class Life:
	var animals := []


## The fish as they are drawn: how deep each swims.
class Creatures:
	var wildlife := Life.new()
	var deep := 0.2

	func depth_of(_a) -> float:
		return deep

	func tail(a) -> Vector3:
		return a.pos - Vector3(0.5, 0.0, 0.0)

	## A bird of a flock on the water.
	func floats(a) -> bool:
		return a.kind == "animals:goose"


class Game:
	var creatures = null
	var view = null
	var player = null
	var sound = null
	var sky = null
	var world = null
	var boats = null


## The hulls drawn: one over all there is, `by` it or not.
class Hulls:
	var by := true

	func keels() -> Array:
		return [0]

	func covers(_hulls: Array, _at: Vector3, _past: float) -> bool:
		return by


## The view, its middle on the world's.
class View:
	var cam_target := Vector2.ZERO


func run() -> void:
	_test_sheet()
	_test_frames()
	_test_none()
	_test_many()
	_test_ways()
	_test_fish()
	_test_bird()
	_test_which()


## The number of splashes of `kind` going on in `s`, of any with -1.
static func _count(s, kind := -1) -> int:
	var n := 0
	for i in FishSplashes.MOST:
		n += 1 if s._age[i] >= 0 and (kind < 0 or s._kind[i] == kind) else 0
	return n


## Every splash has its cells, one after another, each of single pixels of a crest or a trough and nothing else: no outline, and
## nothing half seen (the game fades them).
func _test_sheet() -> void:
	var img := FishSplashes.Sheet.get_image()
	_check(img.get_size() == Vector2i(FishSplashes.CELLS, 1) * FishSplashes.SIDE and img.get_width() <= 4096, "the sheet is as big as told: %s" % img.get_size())
	var told := 0
	var colours := {}
	for kind: int in FishSplashes.FRAMES:
		var of: Array = FishSplashes.FRAMES[kind]
		_check(of[0] == told and of[2] == told + of[1], "splash %d begins where the one before ends" % kind)
		told = of[2] + of[3]
		var most := 0
		for cell in range(of[0], told):
			var on := 0
			for y in FishSplashes.SIDE:
				for x in FishSplashes.SIDE:
					var c := img.get_pixel(cell * FishSplashes.SIDE + x, y)
					if c.a > 0.0:
						on += 1
						colours[c.to_html()] = true
			most = maxi(most, on)
		_check(most > 12 and most < 120, "splash %d is a few pixels: %d at most" % [kind, most])
	_check(told == FishSplashes.CELLS, "and they take all of it")
	_check(colours.size() == 2 and colours.has("ffffffff"), "a crest is white, a trough darker, no more colours: %s" % [colours.keys()])


## One splash: what lies on the water and what flies over it, picture by picture and fainter and fainter, then nothing.
func _test_frames() -> void:
	var s = FishSplashes.new(Game.new(), Water.new())
	s.step(0.1, true, 1.0)
	_check(s.multimesh.visible_instance_count == 0, "with none about nothing is drawn")
	s.add(FishSplashes.PLUNGE, Vector3(2.0, 1.0, 2.0))
	var of: Array = FishSplashes.FRAMES[FishSplashes.PLUNGE]
	_check(s.multimesh.visible_instance_count > 0 and s._shows(0, 0) == of[0] and s._shows(0, 1) == of[2], "a splash begins with its first two pictures")
	var places: Array[Transform3D] = FishSplashes._places(Vector3(2.0, 3.0, 2.0), 0, false)
	_check(absf(places[0].origin.y - 3.0) < 0.05 and places[0].basis.y.is_equal_approx(Vector3(0.0, 0.0, -1.0)), "the one lies on the water's surface")
	_check(places[1].basis.y.is_equal_approx(Vector3.UP) and places[1].origin.y > places[0].origin.y, "the other stands on it")
	_check(FishSplashes._places(Vector3(2.0, 3.0, 2.0), 0, true)[1].basis.x.x < 0.0, "and may be mirrored")
	var cell := FishSplashes._cell(of[0])
	_check(floori(cell.g * FishSplashes.CELLS) == of[0] and cell.b < 1.0 and FishSplashes._cell(-1).b >= 1.0, "the shader is told its cell, or to draw none")
	s._tick = 0.0
	s.step(FRAME * 0.5, true, 1.0)
	_check(s._shows(0, 1) == of[2], "between two pictures it stays as it is")
	var flown := 0
	var lain := 0
	while _count(s) == 1 and flown < 100:
		var was: int = s._shows(0, 0)
		s.step(FRAME, true, 1.0)
		flown += 1
		lain += 1 if s._shows(0, 0) == was else 0
		if flown == of[3] - 1:
			_check(s._shows(0, 1) == of[2] + of[3] - 1, "what flies goes through all its pictures")
	_check(flown == maxi(of[3], of[1] * FishSplashes.LIES) and lain == flown / 2, "what lies on the water goes on half as fast, till it is over: %d of %d" % [lain, flown])
	_check(_count(s) == 0 and s._shows(0, 0) == -1 and s._shows(0, 1) == -1 and s.multimesh.visible_instance_count == 0, "and is gone")
	for fade: Array in [FishSplashes.RING_FADE, FishSplashes.DROP_FADE]:
		_check(FishSplashes._faded(fade, 0.0).is_equal_approx(fade[0]) and FishSplashes._faded(fade, 0.5).is_equal_approx(fade[1])
			and FishSplashes._faded(fade, 1.0).is_equal_approx(fade[2]) and fade[2].a < fade[0].a, "it fades as the water's own rings and drops")
	s.add(FishSplashes.DIP, Vector3(2.0, 1.0, 2.0), 0.3)
	s.step(0.2, true, 1.0)
	_check(_count(s) == 0, "one told for later waits")
	s.step(0.2, true, 1.0)
	_check(_count(s, FishSplashes.DIP) == 1, "and comes")
	s.add(FishSplashes.DIP, Vector3(2.0, 1.0, 2.0), 0.3)
	s.step(0.01, false, 1.0)
	s.step(0.4, false, 1.0)
	_check(_count(s) == 0 and s._later.is_empty(), "turned off, there is none, nor to come")
	s.free()


func _test_none() -> void:
	var water := Water.new()
	water.shore = 3
	var s = FishSplashes.new(Game.new(), water)
	s.add(FishSplashes.PLUNGE, Vector3(5.0, 3.0, 2.0))
	_check(_count(s) == 0, "no splash on the dry land or the ice")
	s.free()


## As many as there is room for, the last places kept for more than wakes.
func _test_many() -> void:
	var s = FishSplashes.new(Game.new(), Water.new())
	for i in FishSplashes.MOST * 2:
		s.wake(Vector3(2.0, 3.0, 2.0), Vector2.RIGHT)
	_check(_count(s) == FishSplashes.MOST - FishSplashes.KEPT, "the wakes leave places free: %d" % _count(s))
	for i in FishSplashes.MOST * 2:
		s.add(FishSplashes.LEAP, Vector3(2.0, 3.0, 2.0))
	_check(_count(s) == FishSplashes.MOST and s._alive == FishSplashes.MOST, "and no more than there are")
	for i in 40:
		s.step(FRAME, true, 1.0)
	_check(_count(s) == 0 and s._alive == 0, "all go")
	s.free()


## A piece of wake lies the way its fish goes, one of eight: the piece going right or the one going up to the right, turned by
## quarters.
func _test_ways() -> void:
	var s = FishSplashes.new(Game.new(), Water.new())
	var at := Vector3(2.0, 3.0, 2.0)
	for i in 8:
		var way := Vector2.from_angle(-i * PI / 4.0 + 0.2)
		_check(FishSplashes._eighth(way) == i, "the way %s is the eighth %d" % [way, i])
		s.wake(at, way)
		_check(s._lies[i] == FishSplashes.FRAMES[FishSplashes.WAKE][2 * (i % 2)] and s._shows(i, 1) == -1, "with its piece on the water, nothing flying")
		var ahead: Vector3 = FishSplashes._places(at, i / 2, false)[0].basis * Vector3(1.0, i % 2, 0.0)
		_check(Vector2(ahead.x, ahead.z).normalized().dot(way) > 0.95, "turned that way: %s" % ahead)
	s.free()


## One right under the surface leaves a wake behind its tail as it swims, piece by piece; one deep down, not drawn, at rest or
## out of the view does not; one frightened there splashes once as it dives.
func _test_fish() -> void:
	var game := Game.new()
	game.view = View.new()
	game.creatures = Creatures.new()
	var s = FishSplashes.new(game, Water.new())
	var fish := Fish.new()
	game.creatures.wildlife.animals.append(fish)
	var swims := func(looks: int) -> int:
		var laid := 0
		for i in looks:
			fish.pos.x = 4.0 + fposmod(fish.pos.x - 4.0 + 0.15, 8.0)
			var was := _count(s, FishSplashes.WAKE)
			s.step(FishSplashes.LOOK, true, 1.0)
			laid += maxi(0, _count(s, FishSplashes.WAKE) - was)
		return laid
	var laid: int = swims.call(400)
	_check(laid > 20 and laid < 200, "a fish by the surface leaves a wake now and then: %d pieces" % laid)
	for quiet: Array in [["deep", 1.0], ["deep", -1.0]]:
		game.creatures.set(quiet[0], quiet[1])
		s.step(2.0, true, 1.0)
		_check(swims.call(100) == 0 and s._wakes.is_empty(), "one deep down, or not drawn, does not: %s" % [quiet])
	game.creatures.deep = 0.2
	game.boats = Hulls.new()
	_check(swims.call(100) == 0 and s._wakes.is_empty(), "nor one by a hull, over whose floor it would lie")
	game.boats.by = false
	_check(swims.call(400) > 20, "off the hulls it does")
	s.step(2.0, true, 1.0)
	game.view.cam_target = Vector2(100.0, 0.0)
	_check(swims.call(100) == 0, "nor one out of the view")
	game.view.cam_target = Vector2.ZERO
	fish.moving = false
	_check(swims.call(100) == 0, "nor one at rest")
	fish.moving = true
	fish.state = "flee"
	for i in 5:
		s._look = 0.0
		s.step(0.0, true, 1.0)
	_check(_count(s, FishSplashes.DIP) == 1 and _count(s) == 1, "one frightened splashes as it dives, once")
	s.step(FishSplashes.FRIGHT_GAP + 0.1, true, 1.0)
	_check(_count(s, FishSplashes.DIP) == 0 or s._frights.size() == 1, "its fright is forgotten in a while")
	fish.moving = false
	s.step(FishSplashes.FRIGHT_GAP + 0.1, true, 1.0)
	_check(s._frights.is_empty(), "with the fish at rest nothing is kept of it: %s" % [s._frights])
	fish.moving = true
	fish.state = "wander"
	swims.call(100)
	fish.gone = true
	s._wakes[fish] = fish.pos
	fish.moving = false
	s.step(FishSplashes.LOOK, true, 1.0)
	_check(s._wakes.is_empty(), "nor of one gone")
	s.free()


## A bird of a flock that swims leaves its wake all the way it goes; at rest, out of the view or on the land none.
func _test_bird() -> void:
	var game := Game.new()
	game.view = View.new()
	game.creatures = Creatures.new()
	var water := Water.new()
	var s = FishSplashes.new(game, water)
	var goose := Fish.new()
	goose.kind = "animals:goose"
	game.creatures.wildlife.animals.append(goose)
	var goes := func(looks: int) -> int:
		var laid := 0
		for i in looks:
			goose.pos.x = 4.0 + fposmod(goose.pos.x - 4.0 + FishSplashes.WAKE_STEP * 0.5, 8.0)
			var was := _count(s, FishSplashes.WAKE)
			s.step(FishSplashes.LOOK, true, 1.0)
			laid += maxi(0, _count(s, FishSplashes.WAKE) - was)
		return laid
	var laid: int = goes.call(100)
	_check(laid > 25, "a goose on the water leaves a wake all its way: %d pieces" % laid)
	goose.moving = false
	s.step(FishSplashes.LOOK, true, 1.0)
	_check(s._wakes.is_empty(), "none at rest")
	goose.moving = true
	game.view.cam_target = Vector2(100.0, 0.0)
	s.step(5.0, true, 1.0)
	_check(goes.call(50) == 0, "nor out of the view")
	game.view.cam_target = Vector2.ZERO
	water.shore = 0
	_check(goes.call(50) == 0, "nor on the land")
	s.free()


## WaterEffects: a leap throws the water up, the fall back in more of it; far from the view none; a leister dips, and what it
## takes comes out of the water after; all with the setting «Вода» on.
func _test_which() -> void:
	var game := Game.new()
	game.view = View.new()
	game.player = RefCounted.new()
	var water = WaterEffects.new(game, null)
	water.fish = FishSplashes.new(game, Water.new())
	var at := Vector3(2.0, 3.0, 2.0)
	game.view.cam_target = PixelView.screen_plane(at)
	var s = water.fish
	water._on_fish(at, false)
	_check(_count(s, FishSplashes.LEAP) == 1 and _count(s) == 1, "a leap")
	water._on_fish(at, true)
	_check(_count(s, FishSplashes.PLUNGE) == 1 and _count(s) == 2, "a fall back in")
	water._on_fish(at + Vector3(200.0, 0.0, 0.0), true)
	_check(_count(s) == 2, "none far off")
	s.step(2.0, true, 1.0)
	water.thrust(at, 0.4)
	water.thrust(at, 0.4, true)
	s.step(0.41, true, 1.0)
	_check(_count(s, FishSplashes.DIP) == 2 and _count(s) == 2, "a leister dips as it lands")
	s.step(WaterEffects.LIFTED, true, 1.0)
	_check(_count(s, FishSplashes.LEAP) == 1, "a fish struck comes out of the water")
	s.step(2.0, true, 1.0)
	water.level = 0
	water._on_fish(at, false)
	water.thrust(at, 0.0)
	_check(_count(s) == 0, "the water's effects off, none")
	s.free()
	water.free()
