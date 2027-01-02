extends "res://src/client/ui/kit/window.gd"
## «Навыки из мира» (NewWorld's «С навыками…», decision 454): of which of its worlds the character who plays takes its skills and
## what it knows into the new one. A card a world where it has any, the one with the most first, its figure as it is there with
## the day and the skills beside it; the one pressed has its name lit. Under them what goes along and what stays in that world, as it was.
## «Взять эти навыки» gives them (`picked`).

const Lang := preload("res://src/shared/content/lang.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const OwnPlayer := preload("res://src/shared/game/player/own_player.gd")
const OwnCharacters := preload("res://src/client/ui/character/own_characters.gd")
const SavedCharacter := preload("res://src/client/ui/character/saved_character.gd")
const TapWell := preload("res://src/client/ui/kit/tap_well.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const FigurePreview := preload("res://src/client/ui/character/figure_preview.gd")
const FigureStage := preload("res://src/client/ui/character/figure_stage.gd")

const ROW_H := 36
## Screen pixels a pixel of a card's figure, and the cards seen at once at most and at least.
const FIGURE_PIXELS := 3
const CARDS_MOST := 4
const CARDS_LEAST := 1
const GAP := 4

signal closed
## What the character takes along (OwnPlayer.learned), `total` levels of skills.
signal picked(learned: Dictionary, total: int)

## Every character of the device, the one who plays first (OwnCharacters.all).
var all: Array
## The worlds: {"seed", "day" it has lived there, "total" skills, "record"}, and the card of each.
var worlds: Array = []
var at := 0
var cards: Array[PanelContainer] = []
var _scroll: ScrollContainer
var _take: Button


func _init(characters: Array) -> void:
	all = characters


func _ready() -> void:
	build("[skills_of_a_world]", 8, Kit.WIDTH)
	for w: Dictionary in WorldStore.list_worlds():
		var record := OwnCharacters.record_in(w.dir, all[0], all) if w.seed >= 0 else {}
		var total: int = OwnCharacters.skills_of(record).total
		if total > 0:
			worlds.append({"seed": w.seed, "total": total, "record": record,
				"day": maxi(OwnCharacters.days_of(record, float(w.day) + 0.999), 0) + 1})
	worlds.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.total > b.total)
	if worlds.is_empty():
		box.add_child(Kit.note(Lang.f("[s_has_no_skills_yet]", [OwnCharacters.name_of(all[0])])))
		show_fitted()
		return
	var list := Kit.column(GAP)
	for i in worlds.size():
		cards.append(_card(worlds[i], func() -> void:
			if not DragScroll.of(_scroll).take_tap():
				pick(i)))
		list.add_child(cards[i])
	_scroll = Kit.scroll(list, false)
	box.add_child(_scroll)
	for part: Array in [["tick", "[goes_along]", "[skills_and_knowledge]"], ["sack", "[stays_in_that_world]", "[things_cards_land_beasts_stay]"]]:
		box.add_child(Kit.section(part[0], "", part[1]))
		box.add_child(Kit.note(part[2]))
	_take = Kit.accent_button("[take_these_skills]", take, 0, ROW_H)
	box.add_child(_take)
	pick(0)
	show_fitted()


func back() -> void:
	closed.emit()


func _card(w: Dictionary, action: Callable) -> PanelContainer:
	var card := TapWell.new()
	card.add_theme_stylebox_override("panel", UiStyle.well())
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.tapped.connect(action)
	var inner := Kit.row(10)
	card.add_child(inner)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiStyle.stage())
	inner.add_child(frame)
	var figure := FigurePreview.new([], FIGURE_PIXELS, FigureStage.CROP)
	SavedCharacter.dress(figure, w.record)
	frame.add_child(figure)
	var words := Kit.column(4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_child(words)
	var name := UiStyle.label(Lang.f("[seed]", [w.seed]))
	words.add_child(name)
	words.add_child(SavedCharacter.rows([["[day]", str(w.day)], ["[book_skills]", str(w.total)]]))
	card.set_meta("name", name)
	_let_through(card)
	return card


## What stands in `c` leaves the taps to it.
static func _let_through(c: Control) -> void:
	for part: Control in c.get_children():
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_let_through(part)


## Card `i` is the one picked.
func pick(i: int) -> void:
	at = i
	for j in cards.size():
		cards[j].get_meta("name").add_theme_color_override("font_color", UiStyle.ACCENT if j == i else UiStyle.INK)


func take() -> void:
	picked.emit(OwnPlayer.learned(worlds[at].record), worlds[at].total)


func layout(screen: Vector2) -> void:
	if cards.is_empty():
		return
	for n in range(mini(cards.size(), CARDS_MOST), CARDS_LEAST - 1, -1):
		_scroll.custom_minimum_size.y = n * (cards[0].get_combined_minimum_size().y + GAP) - GAP
		if panel.get_combined_minimum_size().y <= screen.y - 2 * MARGIN:
			return


## Up and down pick a world, Enter takes its skills.
func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and not cards.is_empty() and event is InputEventKey and event.pressed:
		var k: int = event.physical_keycode
		if k in [KEY_UP, KEY_DOWN, KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			if k == KEY_UP or k == KEY_DOWN:
				pick(clampi(at + (1 if k == KEY_DOWN else -1), 0, cards.size() - 1))
				_scroll.ensure_control_visible(cards[at])
			elif not event.echo:
				take()
			return
	super(event)
