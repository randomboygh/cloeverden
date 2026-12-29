extends RefCounted
## Spots of the player's own that the marks on the screen lead to (WayMarks), told by an index: how far each is, in
## words, what its mark looks like, what the card a tap on it opens says (WayCard) and does. SackWay: the sacks of the
## player's deaths; PointWay: the points of the map kept on the screen. `game` is the Main node.

const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

var game
## The plate of the marks: its picture (tools/art/things/sack_mark.py: 64 turns of its tip, 8 a row), the side of a turn in
## it, and the pixels from the plate's middle to its rim and to its tip.
var sheet: Texture2D
var side := 0
var rim := 0.0
var tip := 0.0
## The words of the card's two answers, and what is told once the mark is put away.
var hide_word := ""
var walk_word := ""
var hidden_word := ""
## Whether a mark says what it is as it appears (WayMarks.WORDS_FOR).
var names_new := false


func _init(g) -> void:
	game = g


## The spots that have a mark on the screen now.
func marked() -> Array[int]:
	return []


## What spot `i` is known by: its index may change. `of_key` gives the index back, -1 for one that is no more.
func key(_i: int) -> Variant:
	return null


func of_key(_key: Variant) -> int:
	return -1


func at(_i: int) -> Vector3:
	return Vector3.ZERO


## Whether the player is there: the mark is gone.
func found(_i: int) -> bool:
	return false


## What it is called: the head of the card, and the mark's own words for a while (WayMarks.WORDS_FOR).
func title(_i: int) -> String:
	return ""


## The words of a mark that says whose or what it is, `far_words` («103 м») among them.
func named(i: int, far_words: String) -> String:
	return "%s · %s" % [title(i), far_words]


## The picture in the card's head.
func picture(_i: int) -> Texture2D:
	return null


## The colour the plate is drawn in, and what is drawn on it (null: the plate has its own).
func tint(_i: int) -> Color:
	return Color.WHITE


func face(_i: int) -> Texture2D:
	return null


## Puts the mark of spot `i` away, or brings it back.
func put_off(_i: int, _off := true) -> void:
	pass


## The body walks there by itself (MarkerWalk). False when it cannot now.
func walk(_i: int) -> bool:
	return false


## The column of spot `i`.
func cell(i: int) -> Vector2i:
	var p := at(i)
	return Vector2i(floori(p.x / WorldData.CELL), floori(p.z / WorldData.CELL))


## World units to spot `i` across the ground.
func across(i: int) -> float:
	var d: Vector3 = at(i) - game.player.position
	return Vector2(d.x, d.z).length()


## «103 м», «1,24 км».
func far(i: int) -> String:
	return Measure.distance(across(i))


## «20 м ниже» for a spot far below the player or above them, "" for one about on their level.
func level(_i: int) -> String:
	return ""


## All the card says of it.
func facts(i: int) -> String:
	return far(i)
