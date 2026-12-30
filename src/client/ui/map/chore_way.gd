extends "res://src/client/ui/map/way_to.gd"
## The place at home a line of the page «Chores» leads to (HomeChores.led): one at a time, till the player is there or puts
## it away. An animal the player's game knows is followed where it walks.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const HomePage := preload("res://src/client/ui/people/home_page.gd")
const PointWay := preload("res://src/client/ui/map/point_way.gd")

## Nearer than this across the ground (world units) the player is there.
const FOUND := 1.5
## The plate's colour: the wood of the windows, on which the things' pictures are drawn to be seen.
const PLATE := Color("#6b4a2a")


func _init(g) -> void:
	super(g)
	sheet = PointWay.PLATE
	side = 37
	rim = 9.0
	tip = 15.0
	names_new = true
	hide_word = "[unpin]"
	walk_word = "[walk_here]"
	hidden_word = "[chore_mark_away]"


func marked() -> Array[int]:
	var out: Array[int] = []
	if key(0) != null:
		out.append(0)
	return out


func key(_i: int) -> Variant:
	var l: Dictionary = game.home_chores.led
	return l.get("at")


func of_key(id: Variant) -> int:
	return 0 if id != null and key(0) == id else -1


func at(_i: int) -> Vector3:
	var l: Dictionary = game.home_chores.led
	var a = game.wildlife.by_id(l.beast) if l.has("beast") and game.wildlife != null else null
	return a.pos if a != null else (Vector3(l.at) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL


## There: the mark is gone for good.
func found(i: int) -> bool:
	if across(i) >= FOUND:
		return false
	game.home_chores.leave()
	return true


func title(_i: int) -> String:
	return Lang.t(HomePage.HomeChores.title(game.home_chores.led))


func picture(_i: int) -> Texture2D:
	return HomePage.picture(game.home_chores.led)


func tint(_i: int) -> Color:
	return PLATE


func face(i: int) -> Texture2D:
	return picture(i)


func put_off(_i: int, off := true) -> void:
	if off:
		game.home_chores.leave()


func walk(i: int) -> bool:
	var there = game.controls.tap_walk
	return there.go_to(cell(i), title(i), picture(i))
