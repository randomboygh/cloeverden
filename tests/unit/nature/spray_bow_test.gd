extends "res://tests/unit/test_case.gd"
## A waterfall's rainbow: where the falls are (Falls), when there is one, the calm it gives and the fish it draws (SprayBow),
## and where it is drawn (FallBow).

const Falls := preload("res://src/shared/world/falls.gd")
const SprayBow := preload("res://src/shared/game/nature/spray_bow.gd")
const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const FallBow := preload("res://src/client/view/effects/fall_bow.gd")

const CELL := WorldData.CELL


class Vit:
	var calm := 0.0

	func calm_down(s: float) -> void:
		calm += s


class Who:
	var position := Vector3.ZERO
	var vitals := Vit.new()
	var sources := {}
	var said := []

	func is_dead() -> bool:
		return false

	func say(text: String) -> void:
		said.append(text)


class SkyStub:
	var to_sun := Vector3(0.0, 0.7, 0.7)


func run() -> void:
	_test_falls()
	_test_when()
	_test_calm()
	_test_fish()
	_test_drawn()


func _clock() -> Clock:
	var clock := Clock.new()
	clock.season = 1
	clock.season_clock = clock.season_days * 0.5
	clock.time_speed = 0.1
	clock.time_of_day = 0.4
	clock.set_weather(Clock.CLEAR)
	clock.settle_weather()
	clock.clouds = 0.0
	return clock


## A river 9 cells wide running south that drops `drop` levels at z 24, its upper water at level 8.
func _river(drop := 3) -> WorldData:
	var w := WorldData.new(16)
	for cz in 3:
		for cx in 3:
			w.add_chunk(Vector2i(cx, cz))
	for z in 48:
		for x in 48:
			var top := 8 if z < 24 else 8 - drop
			for y in top + 1:
				w.set_cell(x, y, z, Mat.WATER if y == top and x >= 20 and x < 29 else Mat.DIRT)
	return w


func _test_falls() -> void:
	var w := _river()
	var found := Falls.near(w, Vector3i(24, 6, 26), 12)
	var right := found.size() == 9
	for f: Array in found:
		right = right and f[1] == Vector3(0.0, 0.0, 1.0) and is_equal_approx(f[0].z, 24.5 * CELL) and is_equal_approx(f[0].y, 5.5 * CELL)
	_check(right,
		"a river's step is a fall in each of its 9 columns, facing the lower water (%d)" % found.size())
	_check(Falls.near(_river(1), Vector3i(24, 6, 26), 12).is_empty(), "a rapid of one level is no fall")
	_check(Falls.near(w, Vector3i(24, 6, 40), 12).is_empty(), "none is found past the reach")
	var parts: Array = []
	for r in range(-12, 13, 5):
		Falls.look(w, Vector3i(24, 6, 26), 12, r, mini(r + 5, 13), parts)
	_check(parts == found, "a look in parts finds the same")
	for x in range(20, 29):
		w.set_cell(x, 12, 24, Mat.STONE)
	_check(Falls.near(w, Vector3i(24, 6, 26), 12).is_empty(), "none under a roof")


func _test_when() -> void:
	var clock := _clock()
	_check(SprayBow.strength(clock) >= SprayBow.SEEN, "a rainbow on a clear day (%.2f)" % SprayBow.strength(clock))
	clock.clouds = 0.9
	_check(SprayBow.strength(clock) == 0.0, "none under clouds")
	clock.clouds = 0.0
	clock.rain = 0.5
	_check(SprayBow.strength(clock) == 0.0, "none in rain")
	clock.rain = 0.0
	clock.time_of_day = 0.0
	_check(SprayBow.strength(clock) == 0.0, "none at night")
	clock.time_of_day = 0.4
	clock.eclipse_pin = 1.0
	_check(SprayBow.strength(clock) == 0.0, "none while the moon covers the sun")
	clock.eclipse_pin = -1.0
	clock.snow = 1.0
	_check(SprayBow.strength(clock) == 0.0, "none over ice")


func _test_calm() -> void:
	var w := _river()
	var clock := _clock()
	var near := Who.new()
	near.position = Vector3(18.5, 6.0, 26.5) * CELL
	var far := Who.new()
	far.position = Vector3(4.5, 6.0, 44.5) * CELL
	var rule := SprayBow.new()
	for i in 8:
		rule.step(1.0, [near, far], w, clock)
	_check(near.vitals.calm == 0.0, "a passer-by gets nothing yet")
	for i in 8:
		rule.step(1.0, [near, far], w, clock)
	_check(near.vitals.calm == SprayBow.CALM and near.said == ["[rainbow_calms]"] and far.vitals.calm == 0.0,
		"who stays by it grows calm and is told once, who is far does not")
	near.vitals.calm = 100.0
	rule.step(2.0, [near], w, clock)
	_check(near.vitals.calm == SprayBow.CALM and near.said.size() == 1, "it is kept up while they stay, with no more words")
	near.vitals.calm = 280.0
	rule.step(2.0, [near], w, clock)
	_check(near.vitals.calm == 280.0, "a tea's longer calm is left as it is")
	near.vitals.calm = 0.0
	clock.clouds = 1.0
	rule.step(20.0, [near], w, clock)
	_check(near.vitals.calm == 0.0, "no rainbow, no calm")


func _test_fish() -> void:
	var w := _river()
	var clock := _clock()
	var line := Fishing.Line.new()
	line.at = Vector3(24.5, 6.0, 28.5) * CELL
	_check(SprayBow.lure(line, w, clock) == SprayBow.LURE and line.by_fall == 1, "fish come oftener to a float by the rainbow")
	clock.clouds = 1.0
	_check(SprayBow.lure(line, w, clock) == 1.0, "not when the sun is gone")
	clock.clouds = 0.0
	var other := Fishing.Line.new()
	other.at = Vector3(24.5, 6.0, 44.5) * CELL
	_check(SprayBow.lure(other, w, clock) == 1.0 and other.by_fall == 0, "nor far from the fall")
	_check(SprayBow.lure(other, w, null) == 1.0, "nor without a clock")


func _test_drawn() -> void:
	var w := _river()
	var clock := _clock()
	var bow := FallBow.new()
	bow._ready()
	var sky := SkyStub.new()
	var who := Vector3(22.5, 6.0, 28.5) * CELL
	for i in 200:
		bow.update(0.05, who, w, sky, clock, 1.0, true)
	var first := bow.position
	_check(bow.visible and bow.level > SprayBow.SEEN and first.is_finite() and absf(first.z - 24.5 * CELL - FallBow.OUT) < 0.1,
		"it stands before the fall (%v)" % first)
	who.x += 4.0 * CELL
	for i in 200:
		bow.update(0.05, who, w, sky, clock, 1.0, true)
	_check(bow.position.x > first.x + 0.15, "it goes along the fall with the player (%.2f -> %.2f)" % [first.x, bow.position.x])
	clock.clouds = 1.0
	for i in 200:
		bow.update(0.05, who, w, sky, clock, 1.0, true)
	_check(not bow.visible and bow.level == 0.0, "a cloud puts it out")
	bow.held = Vector3(3.0, 1.0, 3.0)
	for i in 100:
		bow.update(0.05, who, w, sky, clock, 1.0, false)
	_check(bow.visible and bow.position.is_equal_approx(bow.held), "held, it stands whatever the weather")
	bow.free()
