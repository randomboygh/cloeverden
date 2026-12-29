extends HFlowContainer
## What lies near the start of the world being set up, a line under its map on «New world» (WorldSetup): how far on
## foot fresh water, clay, woods and food are (StartLook), each as its picture and the metres, then what makes the
## start of a chosen biome hard (StartPage.hardships) as pictures alone; each tells itself in words when held or
## hovered. While the start is looked for the line says so.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const StartLook := preload("res://src/shared/world/start_look.gd")
const StartPage := preload("res://src/client/ui/menu/start_page.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## A picture and its words, which has a hint but does nothing by a tap: ButtonTips shows the hint to a held
## finger only over what can forget the press.
class Part extends HBoxContainer:
	func cancel_tap() -> void:
		pass

## Ways shorter than this many metres are «close by», and longer ones told by every so many metres.
const CLOSE := 10
const ROUND := 5
## The lines room is kept for, the gap between them and a picture's side: the window does not jump when the
## start is found.
const LINES := 2
const GAP := 2
const ICON := 12


func _init() -> void:
	alignment = FlowContainer.ALIGNMENT_CENTER
	add_theme_constant_override("h_separation", 10)
	add_theme_constant_override("v_separation", GAP)
	custom_minimum_size.y = LINES * maxf(ICON, UiStyle.font().get_height(UiStyle.FONT_SIZE)) + (LINES - 1) * GAP


## Shows `look` (null while the start is looked for) and the hardships of biome `biome` (an entry of
## StartPage.biomes_of, [] none).
func show_look(look: StartLook, biome := []) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if look == null:
		var l := UiStyle.label("[start_is_looked_for]", UiStyle.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)
		return
	for e: Array in [[StartPage.picture("drop"), look.water, "[start_near_water]"],
			[ItemIcons.block(Mat.of_role("bank", Mat.DIRT)), look.clay, "[start_near_clay]"],
			[ItemIcons.of_item(_log()), look.woods, "[start_near_woods]"],
			[ItemIcons.of_item(look.most_food()), look.food, "[start_near_food]"]]:
		_add(e[0], way(e[1]), Lang.f(e[2], [way(e[1])]))
	for h: Array in StartPage.hardships(biome):
		_add(h[0], "", h[1])


## The wood of the first tree loaded.
static func _log() -> String:
	return Trees.SPECIES[0].log if not Trees.SPECIES.is_empty() else ""


## How far `cells` on foot are, in words.
static func way(cells: float) -> String:
	if cells == INF:
		return Lang.f("[start_farther]", [roundi(StartLook.REACH * StartLook.SPAN * WorldData.CELL / ROUND) * ROUND])
	var metres := cells * WorldData.CELL
	return Lang.t("[start_close_by]") if metres < CLOSE else Lang.f("[m]", [roundi(metres / ROUND) * ROUND])


func _add(icon: Texture2D, text: String, tip: String) -> void:
	var box := Part.new()
	box.add_theme_constant_override("separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.tooltip_text = tip
	var pic := TextureRect.new()
	pic.texture = icon
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pic)
	if text != "":
		box.add_child(UiStyle.label(text))
	add_child(box)
