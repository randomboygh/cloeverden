extends "res://tests/unit/test_case.gd"
## What flies past before the lens (NearAir): which weather brings what, that it keeps off the middle of the picture and goes
## off its edge, that it stops with the setting and under a roof, and its blurred pictures.

const SkyView := preload("res://src/client/view/light/sky.gd")
const NearAir := preload("res://src/client/view/effects/near_air.gd")

const SIZE := Vector2i(174, 376)


class _View:
	var image_size := SIZE
	var perspective := false

	func image_of(_p: Vector3) -> Vector2:
		return Vector2(SIZE) * 0.5


class _Player:
	var position := Vector3.ZERO


class _Game:
	var view := _View.new()
	var player := _Player.new()


class _Torn:
	var emission_points := PackedVector3Array([Vector3.ZERO])
	var emission_colors := PackedColorArray([Color.RED])


class _Fx:
	var enabled := true
	var torn := _Torn.new()
	var trees := []

	func blossoming() -> Array:
		return trees


class _Sky:
	var sky_light := 1.0
	var flash := 0.0
	var wind_now := Vector2(1.0, 0.0)
	var leaf_amount := 0.8
	var blossom_amount := 0.0


func run() -> void:
	_test_kinds()
	_test_flight()
	_test_stops()
	_test_storm_blur()


func _test_kinds() -> void:
	var fx := _Fx.new()
	var near = NearAir.new(_Game.new(), fx)
	var sky := _Sky.new()
	var clock := Clock.new()
	clock.season = 2
	_check(near._kind(1.0, sky, clock) == "leaf", "a leaf in an autumn wind")
	_check(near._kind(0.1, sky, clock) == "", "none in still air")
	fx.torn.emission_points = PackedVector3Array()
	_check(near._kind(1.0, sky, clock) == "", "none in a land without trees")
	fx.torn.emission_points = PackedVector3Array([Vector3.ZERO])
	clock.season = 1
	_check(near._kind(1.0, sky, clock) == "" and near._kind(2.0, sky, clock) == "leaf", "a green one only in a gale")
	clock.season = 0
	sky.blossom_amount = 0.5
	_check(near._kind(0.3, sky, clock) == "", "no petal with no tree in blossom")
	fx.trees = [Vector2i.ZERO]
	_check(near._kind(0.3, sky, clock) == "petal", "a petal by one")
	clock.snowing = 0.6
	_check(near._kind(0.3, sky, clock) != "flake", "none of its flakes in a quiet snow, which has its own (Snowfall)")
	clock.storm_wind = NearAir.STORM
	_check(near._kind(0.3, sky, clock) == "flake", "a flake in a blizzard")
	clock.sand = 1.0
	_check(near._kind(2.5, sky, clock) == "sand", "sand in a sand storm")
	near.free()


func _test_flight() -> void:
	var near = NearAir.new(_Game.new(), _Fx.new())
	near._rng.seed = 5
	var sky := _Sky.new()
	var clock := Clock.new()
	clock.season = 2
	var middle := Vector2(SIZE) * 0.5
	var came := 0
	var nearest := INF
	var most := 0
	for i in 60 * 30:
		var before: int = near.things.size()
		near.update(1.0 / 30.0, sky, clock, false)
		came += maxi(near.things.size() - before, 0)
		most = maxi(most, near.things.size())
		for t: Dictionary in near.things:
			nearest = minf(nearest, t.at.distance_to(middle))
	_check(came >= 6 and came <= 24, "a few leaves, each at its own depth, in 10 to 20 seconds: %d in a minute" % came)
	_check(most <= 5, "gone past the edge they are let go: %d at once" % most)
	_check(nearest > SIZE.x * NearAir.CLEAR, "they keep off the player: %.0f px" % nearest)
	# One frame of a phone never paints a whole picture; done, it is soft: solid in the middle, clear at the edge.
	_check(not near._pictures.is_empty() and near._wanted.is_empty(), "their pictures are painted")
	for kind: String in near._pictures:
		var img: Image = near._pictures[kind].get_image()
		var half := NearAir.SIDE / 2
		_check(img.get_pixel(half, half).a > (0.2 if kind == "sand" else 0.8) and img.get_pixel(0, 0).a < 0.05, "%s: solid in the middle, nothing at the corner" % kind)
	near.held = true
	near.update(0.03, sky, clock, false)
	_check(near.things.size() == NearAir.MOST, "the benchmark holds as many as there may be")
	near.free()


func _test_stops() -> void:
	var game := _Game.new()
	var near = NearAir.new(game, _Fx.new())
	near._rng.seed = 5
	var sky := _Sky.new()
	var clock := Clock.new()
	clock.snowing = 1.0
	clock.storm_wind = 2.5
	var fly := func() -> void:
		near._next = 0.0
		for i in 20:
			near.update(0.05, sky, clock, false)
	fly.call()
	_check(near.things.size() >= 3, "a blizzard's gust brings several: %d" % near.things.size())
	for i in 40:
		near.update(0.05, sky, clock, true)
	_check(near.things.is_empty(), "none under a roof")
	fly.call()
	near.on = false
	near.update(0.05, sky, clock, false)
	_check(near.things.is_empty(), "none with the setting off")
	near.on = true
	fly.call()
	near.parts()[0][1].call(true)
	near.update(0.05, sky, clock, false)
	_check(near.things.is_empty(), "none when hidden in «What is drawn»")
	near.free()


## Which weathers blur the picture's edges, and that they do it in gusts.
func _test_storm_blur() -> void:
	for w: Dictionary in Clock.WEATHERS:
		var most := SkyView.storm_blur(w.get("wind", 0.0), SkyView.GUST_MOST, w)
		var hard: bool = w.id in ["downpour", "storm", "hail", "blizzard", "sandstorm", "dry_storm"]
		_check(most > 0.5 if hard else most == 0.0, "%s blurs the edges by %.2f" % [w.id, most])
	var lull := SkyView.storm_blur(2.5, 0.0)
	_check(lull > 0.0 and lull < 0.3 and SkyView.storm_blur(2.5, 0.4) > lull, "less between two gusts: %.2f" % lull)
