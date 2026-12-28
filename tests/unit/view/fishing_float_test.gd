extends "res://tests/unit/test_case.gd"
## The float of a fishing line: each rod has one of its own by chance and keeps it (Fishing.float_of); it lies still until a
## fish bites and what it does then (FishingFloat), the sheet it is drawn from; the line to it (FishingLine) and what it does to
## the water (WaterEffects); how lit the line and a kite's string (KiteView) are at night.

const Fishing := preload("res://src/shared/game/hands/fishing.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const FishingFloat := preload("res://src/client/view/models/fishing_float.gd")
const FishingLine := preload("res://src/client/view/models/fishing_line.gd")
const FishSplashes := preload("res://src/client/view/effects/fish_splashes.gd")
const KiteView := preload("res://src/client/view/models/kite_view.gd")
const WaterEffects := preload("res://src/client/view/effects/water_effects.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const ROD := "tools:fishing_rod"
const AT := Vector3(4.0, 3.0, 4.0)
const FRAME := 1.0 / 30.0


## The water the splashes ask for its surface.
class Water:
	func water_top(_x: int, _z: int, _y := 0) -> float:
		return 3.0


class Game:
	var creatures = null
	var view = null
	var player = null
	var sound = null
	var sky = null
	var world = null
	var boats = null


class OpenSky:
	var sky_light := 0.0
	var flash := 0.0


## A figure with its line in the water.
class Figure:
	var fishing_line
	var line_at := AT


func run() -> void:
	_test_rods()
	_test_kept()
	_test_two_rods()
	_test_still()
	_test_bite()
	_test_sheet()
	_test_line()
	_test_water()
	_test_night()


## A rod gets its float at its first cast, any of them, and has the same one at the next.
func _test_rods() -> void:
	var fishing := Fishing.new()
	var who := Who.new()
	who.item = ROD
	var met := {}
	var kept := true
	for i in 60:
		who.inventory = Inventory.new()
		who.inventory.add(ROD, 1)
		kept = kept and Fishing.float_of(who.inventory.slots[0]) == 0
		fishing.cast(who, AT, "")
		var look := who.line_float
		kept = kept and Fishing.float_of(who.inventory.slots[0]) == look
		fishing.pull(who)
		fishing.cast(who, AT, "")
		kept = kept and who.line_float == look
		fishing.pull(who)
		met[look] = true
	var looks := met.keys()
	looks.sort()
	_check(kept, "a rod never cast has no float, one cast keeps the float it got")
	_check(looks == range(1, Fishing.FLOATS + 1), "every float comes up: %s" % [looks])
	_check(Fishing.float_of(null) == 0 and Fishing.float_of(Inventory.stack("tools:stone_axe", 1, 0, null, Inventory.NORMAL, "2")) == 0
		and Fishing.float_of(Inventory.stack(ROD, 1, 0, null, Inventory.NORMAL, "x2")) == 0
		and Fishing.float_of(Inventory.stack(ROD, 1, 0, null, Inventory.NORMAL, "9")) == 0, "no float on another thing, nor a made-up one")
	# A rod the bag does not hold (its last stroke was this cast) still has a float to show.
	who.inventory = Inventory.new()
	who.line_float = 0
	fishing.cast(who, AT, "")
	_check(who.line_float >= 1 and who.line_float <= Fishing.FLOATS, "a rod that broke in the cast lays a float too")


## The float goes with the rod: it wears, is mended, lies in a save and on the ground; who made it is not lost by the float.
func _test_kept() -> void:
	var inv := Inventory.new()
	inv.add(ROD, 1, 0, null, 120, Marks.join(ROD, "", "Аня"))
	inv.set_own(0, "3")
	_check(Fishing.float_of(inv.slots[0]) == 3 and Inventory.maker_of(inv.slots[0]) == "Аня" and Inventory.quality(inv.slots[0]) == 120,
		"the float is put on, the maker and the quality stay: %s" % [inv.slots[0]])
	inv.wear_tool(ROD, 240)
	_check(Inventory.worn_of(inv.slots[0]) == 1 and Fishing.float_of(inv.slots[0]) == 3, "it stays as the rod wears")
	var again := Inventory.new()
	again.from_dict(inv.to_dict())
	_check(Fishing.float_of(again.slots[0]) == 3 and Inventory.maker_of(again.slots[0]) == "Аня", "in a save")
	again.mend(0)
	_check(Inventory.worn_of(again.slots[0]) == 0 and Fishing.float_of(again.slots[0]) == 3, "and when the rod is mended")
	var drop: Dictionary = Inventory.drop_data(again.slots[0])
	_check(Fishing.float_of(Inventory.stack(ROD, 1, 0, null, drop.q, drop.text)) == 3, "and on the ground")


## Of two rods the one that wears is cast, with its own float.
func _test_two_rods() -> void:
	var fishing := Fishing.new()
	var who := Who.new()
	who.item = ROD
	who.inventory.slots[2] = Inventory.stack(ROD, 1, 0, null, Inventory.NORMAL, "4")
	who.inventory.slots[5] = Inventory.stack(ROD, 1, 30, null, Inventory.NORMAL, "2")
	fishing.cast(who, AT, "")
	_check(who.line_float == 2, "the rod in use has its float on the line")
	fishing.pull(who)
	who.inventory.slots[5] = null
	fishing.cast(who, AT, "")
	_check(who.line_float == 4, "and the other one its own")


## With no fish at it the float lies as it lay.
func _test_still() -> void:
	var f := FishingFloat.new()
	var top := f.lay(AT)
	var where := f.position
	var still := true
	for i in 300:
		f.step(FRAME, false)
		still = still and f.lay(AT) == top and f.position == where and f.pose == FishingFloat.CALM and f.made == FishingFloat.NONE
	_check(still, "a float nothing bites at does not move")
	f.free()


## A bite takes the float under the water and brings it up again and again for as long as it lasts, with splashes and rings;
## over, the float settles soon.
func _test_bite() -> void:
	_check(is_equal_approx(FishingFloat.BITE.size() / FishingFloat.STEPS, Fishing.BITE), "the bite's poses last as long as it does")
	var f := FishingFloat.new()
	var under := 0
	var up := 0
	var was := false
	var made := {}
	var moved := {}
	for i in roundi(Fishing.BITE / FRAME):
		f.step(FRAME, true)
		moved[f.pose] = true
		var gone: bool = f.pose[0] >= FishingFloat.OVER
		under += 1 if gone and not was else 0
		up += 1 if was and not gone else 0
		was = gone
		made[f.made] = made.get(f.made, 0) + 1
		f.made = FishingFloat.NONE
	_check(under == 2 and up == 2 and moved.size() > 10, "it is pulled under twice and comes up: %d, %d, %d poses" % [under, up, moved.size()])
	_check(made.get(FishingFloat.PLUNGE, 0) == 2 and made.get(FishingFloat.RING, 0) >= 3, "with a splash each time and rings between: %s" % [made])
	# A longer bite goes on, mirrored: the sheet has those poses too (_test_sheet).
	f.step(FRAME * 2.0, true)
	_check(f.pose[0] == FishingFloat.BITE[0][0] and f.pose[1] == -FishingFloat.BITE[0][1], "a longer bite goes through them again the other way")
	var t := 0.0
	while t < 2.0 and (f.pose != FishingFloat.CALM or t == 0.0):
		f.step(FRAME, false)
		t += FRAME
	_check(t < 1.0, "let go, it lies still in %.1f s" % t)
	f.free()


## The sheet has a row for each float and a cell for each pose, what is over the water and what is under it apart; the floats
## differ, and none is much larger than the others.
func _test_sheet() -> void:
	var img := FishingFloat.Sheet.get_image()
	var cell := Vector2i(FishingFloat.WIDE, FishingFloat.TALL)
	_check(img.get_size() == cell * Vector2i(FishingFloat.CELLS, Fishing.FLOATS) and img.get_width() <= 2048, "the sheet is as big as told: %s" % img.get_size())
	var fits := true
	for p: Array in [FishingFloat.CALM] + FishingFloat.BITE + FishingFloat.SETTLE:
		for lean: int in [p[1], -p[1]]:
			fits = fits and lean >= FishingFloat.LEAN_FROM and lean < FishingFloat.LEAN_FROM + FishingFloat.LEANS \
				and p[0] >= FishingFloat.DEEP_FROM and p[0] < FishingFloat.DEEP_FROM + FishingFloat.DEEPS
	_check(fits, "every pose has its cell")
	var calm := (-FishingFloat.LEAN_FROM * FishingFloat.DEEPS - FishingFloat.DEEP_FROM) * 2
	var seen := {}
	for look in Fishing.FLOATS:
		var part := img.get_region(Rect2i(Vector2i(calm, look) * cell, Vector2i(2, 1) * cell))
		var over := part.get_region(Rect2i(Vector2i.ZERO, cell)).get_used_rect()
		var below := part.get_region(Rect2i(Vector2i(cell.x, 0), cell)).get_used_rect()
		_check(over.position.y == FishingFloat.WATER - FishingFloat.OVER and over.end.y == FishingFloat.WATER and over.size.x >= 3 and over.size.x <= 5,
			"float %d stands on the water: %s" % [look + 1, over])
		_check(below.position.y == FishingFloat.WATER and below.size.y == 2, "with a little of it under: %s" % below)
		seen[part.get_data()] = true
	_check(seen.size() == Fishing.FLOATS, "no two alike")


## The line is tied to the float's top and laid anew only when something moved; it draws tight as the float is pulled under.
func _test_line() -> void:
	var line := FishingLine.new()
	var tip := AT + Vector3(-3.0, 1.0, 0.0)
	line.show_line(tip, AT, false, 2)
	var laid: Array = line._laid
	_check(line.visible and line.bob.look == 2 and laid[0] == tip and laid[1].y > AT.y, "the line goes from the rod's tip to the top of the float")
	line.show_line(tip, AT, false, 2)
	_check(is_same(line._laid, laid), "it is not laid again while nothing moves")
	line.show_line(tip + Vector3(0.1, 0.0, 0.0), AT, false, 2)
	_check(not is_same(line._laid, laid), "it is when the rod does")
	line.bob.step(FRAME, true)
	line.bob.step(9.0 / FishingFloat.STEPS, true)
	line._sag = FishingLine.SAG_TAUT
	line.show_line(tip, AT, true, 2)
	_check(line.bob.pose[0] >= FishingLine.TAUT_FROM and line._laid[1].y <= AT.y + 0.001, "the float under, the line goes into the water")
	line.visible = false
	line.show_line(tip, AT, false, 2)
	_check(line.bob.pose == FishingFloat.CALM and line._sag == FishingLine.SAG, "a new cast begins calm")
	line.free()


## What the float does to the water is drawn once by the water's own effects, by their light.
func _test_water() -> void:
	var game := Game.new()
	game.player = RefCounted.new()
	var water = WaterEffects.new(game, null)
	water.fish = FishSplashes.new(game, Water.new())
	var fig := Figure.new()
	fig.fishing_line = FishingLine.new()
	fig.fishing_line.bob.made = FishingFloat.PLUNGE
	water._watch_float(fig)
	water._watch_float(fig)
	var dips := 0
	for i in FishSplashes.MOST:
		dips += 1 if water.fish._age[i] >= 0 and water.fish._kind[i] == FishSplashes.DIP else 0
	_check(dips == 1 and fig.fishing_line.bob.made == FishingFloat.NONE and fig.fishing_line.bob.light == 1.0, "pulled under, it splashes once: %d" % dips)
	fig.fishing_line.free()
	water.fish.free()
	water.free()


## The line is as dim as the sky over it, not white in the dark (the user's word of 2026-12-26), and itself by day; a kite's string
## goes by the same shader.
func _test_night() -> void:
	var game := Game.new()
	game.player = RefCounted.new()
	game.sky = OpenSky.new()
	var water = WaterEffects.new(game, null)
	var fig := Figure.new()
	var line := FishingLine.new()
	fig.fishing_line = line
	var given := []
	# A night with no moon, one with a full moon, the day, a flash of lightning at night.
	for sky in [[0.0, 0.0], [0.45, 0.0], [1.0, 0.0], [0.0, 1.0]]:
		game.sky.sky_light = sky[0]
		game.sky.flash = sky[1]
		water._watch_float(fig)
		line.show_line(AT + Vector3(-3.0, 1.0, 0.0), AT, false, 0)
		given.append((line.material_override as ShaderMaterial).get_shader_parameter("sky"))
	_check(given[0] == FishingLine.NIGHT and maxf(given[0].x, maxf(given[0].y, given[0].z)) < 0.5, "a night with no moon leaves less than half of the line's white: %s" % given[0])
	_check(given[1].x > given[0].x and given[1].z < 1.0, "a full moon leaves more, not all: %s" % given[1])
	_check(given[2] == Vector3.ONE and given[3] == Vector3.ONE, "by day and in a flash of lightning it is white")
	line.free()
	water.free()
	var kite := KiteView.new()
	var was: float = KiteView.light
	for light in [0.0, 0.45, 1.0]:
		KiteView.light = light
		kite._draw_cords(AT, AT + Vector3(2.0, 2.0, 0.0), 0.5)
		var sky: Vector3 = (kite._cords.material_override as ShaderMaterial).get_shader_parameter("sky")
		_check(sky.is_equal_approx(Vector3.ONE * maxf(light, 0.12)), "a kite's string goes with the sky's light %s: %s" % [light, sky])
	KiteView.light = was
	kite.free()
