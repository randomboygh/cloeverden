extends "res://src/client/ui/kit/window.gd"
## «These worlds are here already»: a file of saves (SavesFile, «Import from a file») has worlds that are on this device
## too, saved there later. Nothing tells whether the one here was played since the two were one, so none gives its place
## unasked: `chosen` says whether the file's come (TAKE), those of here stay and the rest comes (KEEP), or nothing is
## taken from the file at all (NOTHING, the cross).

const Lang := preload("res://src/shared/content/lang.gd")
const WorldList := preload("res://src/client/ui/menu/world_list.gd")
const SavedCharacter := preload("res://src/client/ui/character/saved_character.gd")

const TAKE := "take"
const KEEP := "keep"
const NOTHING := "nothing"
const ROW_H := 44
const GAP := 8
## Worlds told of one by one; of the rest how many there are.
const SHOWN := 3

signal chosen(answer: String)

## The worlds asked about (SavesFile.replaces).
var _worlds: Array[Dictionary] = []


func _init(worlds: Array[Dictionary]) -> void:
	_worlds = worlds


func _ready() -> void:
	build("[worlds_are_here_already]", GAP, Kit.WIDTH)
	for w in _worlds.slice(0, SHOWN):
		_compare(w)
	if _worlds.size() > SHOWN:
		box.add_child(Kit.note(Lang.line("[and_more_worlds_d]", [_worlds.size() - SHOWN])))
	box.add_child(Kit.note("[one_copy_of_a_world_stays]"))
	box.add_child(Kit.button("[keep_the_worlds_here]", chosen.emit.bind(KEEP), 0, ROW_H))
	box.add_child(Kit.accent_button("[take_the_worlds_of_the_file]", chosen.emit.bind(TAKE), 0, ROW_H))
	show_fitted()


func close() -> void:
	chosen.emit(NOTHING)


## World `w` as it is here and in the file, a card each, as «World from a file» shows them (TakeWorld).
func _compare(w: Dictionary) -> void:
	box.add_child(Kit.section("map_layers", "", Lang.f("[seed]", [w.seed])))
	var cards := Kit.row(GAP)
	box.add_child(cards)
	var now := Time.get_datetime_string_from_system()
	for card: Array in [["[world_here]", w.here], ["[in_the_file]", w.there]]:
		var well := PanelContainer.new()
		well.add_theme_stylebox_override("panel", UiStyle.well())
		well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(well)
		var column := Kit.column(6)
		well.add_child(column)
		column.add_child(UiStyle.label(card[0], UiStyle.ACCENT))
		column.add_child(SavedCharacter.rows([["[day_word]", str(int(card[1].day))],
			["[was_saved]", WorldList.ago(card[1].saved, now)]], (Kit.WIDTH - GAP) * 0.5 - 2 * UiStyle.WELL_PAD))
