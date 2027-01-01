extends "res://src/client/ui/kit/window.gd"
## «Обновить мир»: the world picked on «Загрузить игру», made before the land the game makes now, goes over to it. What
## becomes new (the settings of the land it lacks, the animals and plants it has not) and what stays as it is, a line each;
## whether the world of before stays in the list; then «Обновить». On a wide screen the two halves stand side by side.

const Lang := preload("res://src/shared/content/lang.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const WorldUpdate := preload("res://src/shared/game/world_update.gd")
const WorldList := preload("res://src/client/ui/menu/world_list.gd")

const ROW_H := 36
## What each setting of the land a world may lack brings, the most telling first.
const LAND := [["landscape", "[land_new_landscape]"], ["nets", "[land_new_nets]"], ["cave_shape", "[land_new_caves]"], ["islands", "[land_new_islands]"],
	["springs", "[land_new_springs]"], ["banks", "[land_new_banks]"], ["swamps", "[land_new_swamps]"],
	["drylands", "[land_new_drylands]"], ["smooth", "[land_new_smooth]"], ["pools", "[land_new_pools]"]]
## The new animals, plants and lands named, at most.
const NAMED := 5
const STAYS := ["[update_world_keeps_built]", "[update_world_keeps_you]", "[update_world_keeps_time]"]

## It was left.
signal closed
## The world is to be updated as WorldUpdate.asked says.
signal asked

var game
## The world to update: a row of WorldStore.list_worlds.
var world := {}
var keep: Control
var _body: BoxContainer
var _halves: Array[VBoxContainer] = []
## The settings and the bundles it is to get.
var _now := {}
var _adds: Array = []


func _init(g, w: Dictionary) -> void:
	game = g
	world = w


## The lines of LAND that world settings `settings` lack.
static func lacks(settings: Dictionary) -> Array:
	return LAND.filter(func(l: Array) -> bool: return int(settings.get(l[0], 0)) == 0).map(func(l: Array) -> String: return l[1])


## Whether world `w` (a row of WorldStore.list_worlds) is of the land before the one made now.
static func old(w: Dictionary) -> bool:
	return int(w.seed) >= 0 and not lacks(w.settings).is_empty()


func _ready() -> void:
	_now = WorldUpdate.newer(world.settings, game.settings.world_options())
	_adds = WorldUpdate.new_bundles(world.mods, game.settings.world_mods())
	build("[update_world]", 8, Kit.WIDTH)
	var name_of := UiStyle.label(Lang.f("[seed_kind_day]", [world.seed, WorldList.start_or_kind(world.settings), world.day]), UiStyle.INK)
	name_of.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_of)
	_body = BoxContainer.new()
	_body.add_theme_constant_override("separation", Kit.COLUMN_GAP)
	box.add_child(_body)
	for i in 2:
		_halves.append(Kit.column(8))
		_halves[i].custom_minimum_size.x = Kit.ROW
		_halves[i].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_body.add_child(_halves[i])
	_halves[0].add_child(Kit.section("star", "", "[update_world_new]"))
	_halves[0].add_child(_note("[update_world_where]"))
	for text: String in lacks(world.settings):
		_halves[0].add_child(_line("plus", text))
	if not _adds.is_empty():
		var names := _adds.slice(0, NAMED).map(func(b: String) -> String: return Lang.t(Mods.title(b)))
		var told := ", ".join(names)
		_halves[0].add_child(_line("plus", Lang.line("[land_new_life]", [told]) if _adds.size() <= NAMED
			else Lang.line("[land_new_life_more]", [told, _adds.size() - NAMED])))
	_halves[1].add_child(Kit.section("sack", "", "[update_world_stays]"))
	for text: String in STAYS:
		_halves[1].add_child(_line("tick", text))
	_halves[1].add_child(Kit.gap(2))
	var far := int(world.settings.get("landscape", 0)) == 0
	_halves[1].add_child(_note("[update_world_very_old]" if far else "[update_world_edges]", UiStyle.DANGER if far else UiStyle.MUTED))
	keep = Kit.check("[update_world_keep_old]", true)
	box.add_child(keep)
	var go := Kit.accent_button("[update_world_go]", _go, 0, ROW_H)
	box.add_child(go)
	if WorldStore.new(WorldStore.world_dir(int(world.seed), _now)).exists():
		# Updated before, the old one kept.
		go.disabled = true
		keep.visible = false
		box.add_child(_note("[update_world_there_already]"))
	show_fitted()


func _go() -> void:
	WorldUpdate.asked = {"dir": world.dir, "settings": _now, "mods": _adds, "keep": keep.button_pressed}
	asked.emit()


func back() -> void:
	closed.emit()


func _line(icon: String, text: String) -> Control:
	var row := Kit.row(6)
	var mark := Kit.picture(icon)
	mark.custom_minimum_size = Vector2(12, UiStyle.font().get_height(UiStyle.FONT_SIZE))
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(mark)
	row.add_child(Kit.note(text, 0.0, UiStyle.INK))
	var inset := UiStyle.inset(row)
	inset.add_theme_constant_override("margin_right", 0)
	return inset


func _note(text: String, color := UiStyle.MUTED) -> Label:
	var l := Kit.note(text, 0.0, color)
	Kit.text_room(l)
	return l


func layout(screen: Vector2) -> void:
	_body.vertical = not Kit.double_fits(screen, MARGIN)
