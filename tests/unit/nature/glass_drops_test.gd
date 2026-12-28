extends "res://tests/unit/test_case.gd"
## Rain on the screen's glass (GlassDrops): how many drops there may be, that a running one takes up those in its way and
## wipes the mist behind it, and that all of it is gone some time after the rain; the flashes in the frost beside it.

const GlassDrops := preload("res://src/client/view/effects/glass_drops.gd")
const AirEffects := preload("res://src/client/view/effects/air_effects.gd")
const SIZE := Vector2i(172, 374)


func run() -> void:
	_test_rain()
	_test_takes()
	_test_small()
	_test_shine()


func _glass() -> GlassDrops:
	var g := GlassDrops.new(7)
	g.fit(SIZE)
	return g


func _drop(g: GlassDrops, at: Vector2, r: float) -> GlassDrops.Drop:
	var d := GlassDrops.Drop.new()
	d.at = at
	d.r = r
	g._add(d)
	return d


func _test_rain() -> void:
	var g := _glass()
	_check(not g.any(), "a dry glass is empty")
	g.fill(1.0, 40.0)
	var most := 2.0 * (SIZE.x + SIZE.y) / GlassDrops.EDGE_A_DROP
	_check(g.drops.size() > most * 0.5 and g.drops.size() < most * 1.6, "%d drops lie in a downpour, about %d" % [g.drops.size(), most])
	_check(g._wiped.size() > 0, "some have run down")
	for i in 30 * 15:
		g.update(1.0 / 30.0, 0.0, 0.0)
	_check(not g.any(), "all is dry a while after the rain: %d drops" % g.drops.size())
	_check(g._ways.get_used_rect().size == Vector2i.ZERO and g._map.get_used_rect().size == Vector2i.ZERO, "and the picture is empty")


func _test_takes() -> void:
	var g := _glass()
	var big := _drop(g, Vector2(30.0, 40.0), 4.0)
	var low := _drop(g, Vector2(31.0, 70.0), 2.0)
	var far := _drop(g, Vector2(120.0, 70.0), 2.0)
	big.runs = true
	var before := 0.0
	for i in 300:
		var r := big.r
		g._run(big, 1.0 / 30.0, 0.0)
		before = maxf(before, big.r - r)
		if low not in g.drops:
			break
	_check(low not in g.drops and before > 0.2, "a running drop takes up the one in its way and grows by it")
	_check(far in g.drops, "and leaves the one aside")
	_check(g._ways.get_pixel(30, 50).a8 > 0 and g._ways.get_pixel(30, 50).a8 <= GlassDrops.STAMPS, "its way is wiped in the mist")
	_check(g._ways.get_pixel(30, 30).a8 == 0, "but not over where it began")


## A window made very small, or the first frame's empty one, breaks nothing.
func _test_small() -> void:
	var g := GlassDrops.new(3)
	g.update(0.1, 1.0, 0.0)
	g.fit(Vector2i.ZERO)
	g.update(0.1, 1.0, 0.0)
	_check(g.drops.is_empty(), "no glass, no drops")
	g.fit(Vector2i(20, 12))
	g.fill(1.0, 20.0)
	g.update(0.1, 1.0, 1.0)
	_check(g.texture.get_size() == Vector2(20, 12), "the picture is as large as the glass")


## The flashes in the frost follow the phone's tilt, stand while it stands, and wander by themselves where none is told.
func _test_shine() -> void:
	var held := Vector3(0.0, -0.8, -0.6)
	var at := Vector2.ZERO
	for i in 60:
		at = AirEffects.shine_at(at, held, i / 30.0, 1.0 / 30.0)
	_check(at.distance_to(AirEffects.shine_at(at, held, 9.0, 1.0 / 30.0)) < 0.001, "a still phone, still flashes")
	var turned := at
	for i in 60:
		turned = AirEffects.shine_at(turned, held.rotated(Vector3.BACK, deg_to_rad(15.0)), 0.0, 1.0 / 30.0)
	_check(absf(turned.x - at.x) > 0.2, "a turn of 15 degrees moves them %.2f of a round" % absf(turned.x - at.x))
	var most := 0.0
	var gone := 0.0
	at = AirEffects.shine_at(Vector2.ZERO, Vector3.ZERO, 0.0, 1.0)
	for i in 600:
		var next := AirEffects.shine_at(at, Vector3.ZERO, i / 30.0, 1.0 / 30.0)
		if i > 30:
			most = maxf(most, next.distance_to(at))
			gone += next.distance_to(at)
		at = next
	_check(gone > 1.5 and most < 0.03, "with no tilt told they wander smoothly: %.2f in all, %.3f a frame at most" % [gone, most])
