extends "res://src/client/ui/kit/window.gd"
## The window «Читать» opens for a thing with words in the bag (Treasure.reads): a
## traveller's note out of a bottle, its words (the slot's text, a key of the note's
## `notes`); a piece of a map, how far and which way from the player its cross lies
## (Treasure.spot_of). «Закрыть» or Escape closes it. Opened by Hud.open_note; it stands
## in the place of the sign's window (Hud.sign_window), which it is read like.

const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Treasure := preload("res://src/shared/game/treasure.gd")
const Inventory := preload("res://src/shared/game/inventory.gd")

const WIDTH := Kit.WIDTH
const ROW_H := 30
## Directions from the player to the cross, clockwise from north (-z).
const DIRECTIONS := ["[to_the_north]", "[to_the_north_east]", "[to_the_east]", "[to_the_south_east]", "[to_the_south]",
	"[to_the_south_west]", "[to_the_west]", "[to_the_north_west]"]
## Nearer than this (cells), the map says the cross is right here.
const HERE := 3

signal closed

var game
## The slot array of the thing read (its id and text).
var stack: Array


func _init(g, s: Array) -> void:
	game = g
	stack = s


func _ready() -> void:
	var id: String = stack[0]
	build(Lang.t(Items.title(id)), 6, WIDTH)
	var read := UiStyle.label(words(), UiStyle.INK)
	read.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	read.custom_minimum_size.x = WIDTH
	box.add_child(read)
	box.add_child(Kit.button("[close]", close, WIDTH, ROW_H))
	show_fitted()


## What the thing says: a note's words, or a map's cross as a way from where the player
## stands.
func words() -> String:
	var at = Treasure.spot_of(stack)
	if at == null:
		var text := Inventory.text_of(stack)
		return Lang.t(text) if text != "" else "[nothing_is_written_here]"
	var me: Vector3 = game.player.position / game.CELL
	return where(Vector2(at) - Vector2(me.x, me.z), game.CELL)


## "The cross is 60 m to the north-east" for a way `d` in cells, `cell` metres a cell.
static func where(d: Vector2, cell: float) -> String:
	if d.length() < HERE:
		return "[the_cross_is_right_here]"
	var sector := posmod(roundi(atan2(d.x, -d.y) / (TAU / 8.0)), 8)
	return Lang.f("[the_cross_is_m]", [roundi(d.length() * cell), DIRECTIONS[sector]])


func typing() -> bool:
	return false


func close() -> void:
	closed.emit()
	queue_free()


func back() -> void:
	close()
