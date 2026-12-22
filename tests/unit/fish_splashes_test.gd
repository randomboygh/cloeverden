extends "res://tests/unit/test_case.gd"
## The splashes the fish make on the water (FishSplashes): the sheet they are drawn from, a splash's frames from first to
## last, where there is none, how many at once; the fish by the surface that stir it and dive away from someone; which splash
## goes with a leap, a fall back in and a leister's strike (WaterEffects), and the leister reaching out to it (Props.lunge).

const FishSplashes := preload("res://src/client/view/fish_splashes.gd")
const WaterEffects := preload("res://src/client/view/water_effects.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const Props := preload("res://src/client/game/props.gd")
const VoxelProps := preload("res://src/client/view/voxel_props.gd")
const FRAME := 1.0 / FishSplashes.FPS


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


class Game:
	var creatures = null
	var view = null
	var player = null
	var sound = null
	var sky = null
	var world = null


## One thrusting: where the feet are and where the work is done.
class Thruster:
	var position := Vector3(4.0, 5.0, 4.0)
	var work_at := Vector3.INF


## The view, its middle on the world's.
class View:
	var cam_target := Vector2.ZERO


func run() -> void:
	_test_sheet()
	_test_frames()
	_test_none()
	_test_many()
	_test_fish()
	_test_which()
	_test_lunge()


## The number of splashes of `kind` going on in `s`, of any with -1.
static func _count(s, kind := -1) -> int:
	var n := 0
	for i in FishSplashes.MOST:
		n += 1 if s._frame[i] >= 0 and (kind < 0 or s._kind[i] == kind) else 0
	return n


func _test_sheet() -> void:
	var img := FishSplashes.Sheet.get_image()
	_check(img.get_size() == Vector2i(FishSplashes.CELLS, 1) * FishSplashes.SIDE, "the sheet is as big as told: %s" % img.get_size())
	var told := 0
	for kind: int in FishSplashes.FRAMES:
		var of: Array = FishSplashes.FRAMES[kind]
		_check(of[0] == told, "splash %d begins where the one before ends" % kind)
		told += 2 * int(of[1])
		var most := 0
		for i in int(of[1]):
			for part in 2:
				var cell := img.get_region(Rect2i((of[0] + i + part * of[1]) * FishSplashes.SIDE, 0, FishSplashes.SIDE, FishSplashes.SIDE))
				most = maxi(most, cell.get_used_rect().size.x)
		_check(most > 10 and most <= FishSplashes.SIDE, "splash %d is drawn: %d pixels wide" % [kind, most])
	_check(told == FishSplashes.CELLS, "and they take all of it")


## One splash: what lies on the water and what stands over it, frame by frame, then nothing.
func _test_frames() -> void:
	var s = FishSplashes.new(Game.new(), Water.new())
	s.step(0.1, true, 1.0)
	_check(s.multimesh.visible_instance_count == 0, "with none about nothing is drawn")
	s.add(FishSplashes.PLUNGE, Vector3(2.0, 1.0, 2.0))
	var of: Array = FishSplashes.FRAMES[FishSplashes.PLUNGE]
	_check(s.multimesh.visible_instance_count > 0 and s._shows(0, 0) == of[0] and s._shows(0, 1) == of[0] + of[1], "a splash begins with its first two pictures")
	var places: Array[Transform3D] = FishSplashes._places(Vector3(2.0, 3.0, 2.0), false)
	_check(absf(places[0].origin.y - 3.0) < 0.05 and places[0].basis.y.is_equal_approx(Vector3(0.0, 0.0, -1.0)), "the one lies on the water's surface")
	_check(places[1].basis.y.is_equal_approx(Vector3.UP) and places[1].origin.y > places[0].origin.y, "the other stands on it")
	_check(FishSplashes._places(Vector3(2.0, 3.0, 2.0), true)[1].basis.x.x < 0.0, "and may be turned left for right")
	var cell := FishSplashes._cell(of[0])
	_check(floori(cell.g * FishSplashes.CELLS) == of[0] and cell.b < 1.0 and FishSplashes._cell(-1).b >= 1.0, "the shader is told its cell, or to draw none")
	s._tick = 0.0
	s.step(FRAME * 0.5, true, 1.0)
	_check(s._shows(0, 0) == of[0], "between two frames it stays as it is")
	var last := 0
	for i in int(of[1]) - 1:
		s.step(FRAME, true, 1.0)
		last = s._shows(0, 0)
	_check(last == of[0] + of[1] - 1 and _count(s) == 1, "it goes through them all: %d" % last)
	s.step(FRAME, true, 0.5)
	_check(_count(s) == 0 and s._shows(0, 0) == -1 and s._shows(0, 1) == -1 and s.multimesh.visible_instance_count == 0, "and is gone")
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


## As many as there is room for, the last places kept for more than ripples.
func _test_many() -> void:
	var s = FishSplashes.new(Game.new(), Water.new())
	for i in FishSplashes.MOST * 2:
		s.add(FishSplashes.STIR, Vector3(2.0, 3.0, 2.0))
	_check(_count(s) == FishSplashes.MOST - FishSplashes.KEPT, "the ripples leave places free: %d" % _count(s))
	for i in FishSplashes.MOST * 2:
		s.add(FishSplashes.LEAP, Vector3(2.0, 3.0, 2.0))
	_check(_count(s) == FishSplashes.MOST and s._alive == FishSplashes.MOST, "and no more than there are")
	for i in 20:
		s.step(FRAME, true, 1.0)
	_check(_count(s) == 0 and s._alive == 0, "all go")
	s.free()


## Those right under the surface stir it as they swim, each at its tail; one frightened there splashes once as it dives.
func _test_fish() -> void:
	var game := Game.new()
	game.view = View.new()
	game.creatures = Creatures.new()
	var s = FishSplashes.new(game, Water.new())
	var fish := Fish.new()
	game.creatures.wildlife.animals.append(fish)
	var seen := 0
	for i in 200:
		s.step(FishSplashes.STIR_LOOK, true, 1.0)
		seen = maxi(seen, _count(s, FishSplashes.STIR))
		if seen > 0:
			break
	_check(seen == 1, "a fish by the surface stirs it")
	for quiet: Array in [["deep", 1.0], ["deep", -1.0]]:
		game.creatures.set(quiet[0], quiet[1])
		for i in 20:
			s.step(FRAME, true, 1.0)
		for i in 100:
			s._look = 0.0
			s.step(0.0, true, 1.0)
		_check(_count(s) == 0, "one deep down, or not drawn, does not: %s" % [quiet])
	game.creatures.deep = 0.2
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


## The leister thrust: every leister's model lies along x with its points at the far end; whichever way the thrust goes, its butt
## stays in the hand and its points come down at the spot struck, side by side; nothing is drawn without a spot, or too far off.
func _test_lunge() -> void:
	var kinds := 0
	for id: String in Items.IDS:
		if not Tools.spears_fish(Tools.of(id)):
			continue
		kinds += 1
		var model = VoxelProps.drop(Items.get_item(id))
		var wide := [0, 0]
		var box := AABB(Vector3(model.voxels.keys()[0]), Vector3.ZERO)
		for v: Vector3i in model.voxels:
			box = box.expand(Vector3(v))
		for v: Vector3i in model.voxels:
			var half := 0 if v.x < box.get_center().x else 1
			wide[half] = maxi(wide[half], absi(v.z - roundi(box.get_center().z)))
		_check(box.size.x > box.size.z and wide[1] > wide[0], "%s lies along x, its points at the far end %s %s" % [id, box, wide])
	_check(kinds > 0, "there is a leister")
	var own := AABB(Vector3(-10.0, 0.0, -2.0), Vector3(21.0, 1.0, 5.0))
	var middle := own.get_center()
	var who := Thruster.new()
	for to: Vector3 in [Vector3(6.2, 4.6, 4.0), Vector3(3.0, 4.9, 2.4), Vector3(4.0, 3.0, 4.0), Vector3(4.1, 4.4, 4.0)]:
		var whole := Props.lunged(own, who.position, to, 1.0)
		var tip := whole * Vector3(own.end.x, middle.y, middle.z)
		_check(tip.distance_to(to - Vector3(0.0, Props.LUNGE_DEEP, 0.0)) < 0.001, "the points come down at %s (%s)" % [to, tip])
		var butt := whole * Vector3(own.position.x, middle.y, middle.z)
		var short := Props.lunged(own, who.position, to, Props.LUNGE_SHORT)
		_check(butt.distance_to(short * Vector3(own.position.x, middle.y, middle.z)) < 0.001
			and absf(butt.y - who.position.y - Props.LUNGE_HAND.y) < 0.001, "the butt stays in the hand, %s" % butt)
		_check(whole.basis.determinant() > 0.0 and absf(whole.basis.z.y) < 0.001 and is_equal_approx(whole.basis.z.length(), 1.0 / 16.0),
			"the points are side by side, no wider for the length")
	var root := Node3D.new()
	var props = Props.new({"world_root": root, "world_mat": null})
	var kind := "tools:bone_leister"
	props.lunge(who, kind, 0.8)
	who.work_at = who.position + Vector3(Props.LUNGE_FAR + 1.0, 0.0, 0.0)
	props.lunge(who, kind, 0.8)
	_check(root.get_child_count() == 0, "no spot or one too far: nothing is drawn")
	who.work_at = who.position + Vector3(1.5, -0.4, 0.5)
	props.lunge(who, "none", 0.8)
	_check(root.get_child_count() == 0, "nor for a thing with no model")
	root.free()
