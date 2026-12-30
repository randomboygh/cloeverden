extends "res://tests/unit/test_case.gd"
## The sea of fog a foggy morning shows from a height (FogSea): only from well over the low land, never up to the feet,
## coming and going little by little, and nothing of it without the morning's fog or under a roof.

const FogSea := preload("res://src/client/view/light/fog_sea.gd")
const RoofMap := preload("res://src/client/world/roof_map.gd")

const STEP := 0.1
const CELL := 0.5


func run() -> void:
	# Low land at level 22 with a mountain of 40 in its middle, over the map's seam.
	var lows := Image.create_empty(RoofMap.LOW_SIZE, RoofMap.LOW_SIZE, false, Image.FORMAT_RGBA8)
	lows.fill(Color8(22, 0, 0))
	for z in range(-3, 4):
		for x in range(-3, 4):
			lows.set_pixel(posmod(x, RoofMap.LOW_SIZE), posmod(z, RoofMap.LOW_SIZE), Color8(40, 0, 0))
	_check(FogSea.low_land(lows, Vector3.ZERO) == 22.0, "the low land is told round a summit, across the map's seam")
	_check(FogSea.low_land(Image.create_empty(RoofMap.LOW_SIZE, RoofMap.LOW_SIZE, false, Image.FORMAT_RGBA8), Vector3.ZERO) < 0.0,
		"and not told where no land is known yet")
	var sea := FogSea.new()
	_check(_steps(sea, 100, 24.0, lows) == 0.0, "in the low land there is no sea of fog")
	var first := sea.step(STEP, 0.55, Vector3(0.0, 40.0 * CELL, 0.0), lows).y
	_check(first > 0.0 and first < 0.1, "on the summit it comes little by little")
	_check(_steps(sea, 50, 40.0, lows) == 1.0 and is_equal_approx(sea.top, 28.0 * CELL), "and lies whole, some levels deep over the low land")
	_steps(sea, 100, 31.0, lows)
	_check(sea.top <= 27.0 * CELL + 0.001, "lower down its top stays under the feet")
	var going := sea.share
	sea.step(STEP, 0.55, Vector3(0.0, 24.0 * CELL, 0.0), lows)
	_check(sea.share < going and sea.share > 0.0 and _steps(sea, 60, 24.0, lows) == 0.0, "coming down it goes little by little")
	_steps(sea, 60, 40.0, lows)
	_check(sea.step(STEP, 0.55, Vector3(0.0, 40.0 * CELL, 0.0), lows, false) == Vector2.ZERO, "under a roof there is none at once")
	_check(sea.step(STEP, 0.0, Vector3(0.0, 40.0 * CELL, 0.0), lows) == Vector2.ZERO, "nor on a morning without fog")


## `count` steps with the feet at `level`; how much of the sea there is then.
func _steps(sea: FogSea, count: int, level: float, lows: Image) -> float:
	for i in count:
		sea.step(STEP, 0.55, Vector3(0.0, level * CELL, 0.0), lows)
	return sea.share
