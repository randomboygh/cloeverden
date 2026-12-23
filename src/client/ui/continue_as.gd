extends "res://src/client/ui/kit/window.gd"
## «Кем продолжать?»: a world played alone and as a server of one's own before the two shared a character
## (decision 245) holds two of them. Asked once, before the world or its server starts (MenuPages.play,
## HostScreen): a card each, side by side, with the figure in its looks and clothes, turned by a drag
## (SavedCharacter), its button (lit: the one picked; the one played last at first) and what tells it from the
## other. «Продолжить» (Enter, or a second tap on the one picked) says `chosen`, «Назад» or Escape `cancelled`,
## with nothing changed. Upright a card's figure stands over its words, on a wide screen beside them. In a folder that
## came from another device the one played alone may be somebody else's (its record says by whose key): so it is told.

const LoadTrace := preload("res://src/client/common/load_trace.gd")
const FigureStage := preload("res://src/client/ui/figure_stage.gd")
const SavedCharacter := preload("res://src/client/ui/saved_character.gd")
const WorldList := preload("res://src/client/ui/world_list.gd")

## Screen pixels a pixel of the figures.
const FIGURE_PIXELS := 4
const ROW_H := 36
## UI px between the two cards, and the room of one's words upright, where the figure stands over them.
const CARDS_GAP := 8
const WORDS_WIDTH := (Kit.WIDTH - CARDS_GAP) * 0.5 - 2 * UiStyle.WELL_PAD
## The characters' names on their buttons, by where they were played.
const NAMES := {"single": "[single_player]", "server": "[server_name]"}

## Which one goes on: a key of NAMES.
signal chosen(which: String)
signal cancelled

## {"single", "server": the characters' records, "played": {by the same keys: when, unix seconds}, "now": the
## world's time (Clock.now)}.
var two := {}
## The one picked.
var picked := ""
var _cards := {}
var _buttons := {}
var _row: HBoxContainer


## Asks over the main menu (MenuPages.play): the world called for from its page `from` holds two characters of the
## player's (`characters`: SaveGame.two_characters). The one chosen goes into it, by the scene started again; «Назад» is
## back on that page. Here and not in the menu, whose own scene does without what only an old world asks for.
static func ask(menu, characters: Dictionary, from: String) -> void:
	menu.back_to = from
	# The loading screen it was asked behind (the menu's own scene, start.gd) has nothing to go on with till then.
	LoadTrace.finish()
	menu._show_loading(false)
	menu._show_screen(menu.CONTINUE_AS, [characters])
	menu.setup_screen.cancelled.connect(func() -> void:
		menu.close_setup()
		menu.go_back())
	menu.setup_screen.chosen.connect(func(which: String) -> void:
		menu.game.save.go_on_as(which)
		menu.game.restart.call_deferred())


func _init(characters: Dictionary) -> void:
	two = characters


func _ready() -> void:
	build("[continue_as]", 8, Kit.WIDTH)
	var from_elsewhere: bool = two.single.has("key")
	box.add_child(Kit.note("[a_character_of_another_device]" if from_elsewhere else "[two_characters_here]"))
	_row = Kit.row(CARDS_GAP)
	box.add_child(_row)
	for which: String in NAMES:
		_row.add_child(_card(which))
	box.add_child(Kit.note("[the_other_one_stays]" if from_elsewhere else "[the_other_character_stays]"))
	var buttons := Kit.row(6)
	buttons.add_child(Kit.button("[back]", back, 96, ROW_H))
	var go := Kit.accent_button("[continue]", _go, 0, ROW_H)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(go)
	box.add_child(buttons)
	pick("server" if _played("server") > _played("single") else "single")
	show_fitted()


func back() -> void:
	cancelled.emit()


## The card of character `which`.
func _card(which: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.well())
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.0
	var parts := BoxContainer.new()
	parts.add_theme_constant_override("separation", 8)
	card.add_child(parts)
	var stage := FigureStage.new()
	stage.preview.set_pixels(FIGURE_PIXELS)
	SavedCharacter.dress(stage.preview, two[which])
	parts.add_child(stage)
	var words := Kit.column(8)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parts.add_child(words)
	var b := Kit.button(NAMES[which], _tap.bind(which))
	words.add_child(b)
	var list := SavedCharacter.facts(two[which], float(two.now))
	var ago := WorldList.ago_unix(_played(which), int(Time.get_unix_time_from_system()))
	if ago != "":
		list.append(["[was_played]", ago])
	words.add_child(SavedCharacter.rows(list, WORDS_WIDTH))
	_cards[which] = parts
	_buttons[which] = b
	return card


## When character `which` was played last (unix seconds, 0 unknown).
func _played(which: String) -> int:
	return int(two.get("played", {}).get(which, 0))


## Picks character `which`, its button lit.
func pick(which: String) -> void:
	picked = which
	for k: String in _buttons:
		if k == which:
			UiStyle.accent(_buttons[k])
		else:
			UiStyle.plain(_buttons[k])


func _tap(which: String) -> void:
	if which == picked:
		_go()
	else:
		pick(which)


func _go() -> void:
	chosen.emit(picked)


## Upright: each figure over its words; wide: beside them, the cards as wide as the screen gives.
func layout(screen: Vector2) -> void:
	var wide := not UiStyle.portrait(screen)
	for k: String in _cards:
		_cards[k].vertical = not wide
	var room := screen.x - 2 * MARGIN - UiStyle.PAD.x - UiStyle.PAD.z
	_row.custom_minimum_size.x = clampf(room, Kit.WIDTH, Kit.WIDTH_DOUBLE) if wide else 0.0


## Left and right pick a character, Enter goes on.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and is_visible_in_tree():
		var k: int = event.physical_keycode
		if k == KEY_LEFT or k == KEY_RIGHT:
			get_viewport().set_input_as_handled()
			pick("single" if k == KEY_LEFT else "server")
			return
		if (k == KEY_ENTER or k == KEY_KP_ENTER) and not event.echo:
			get_viewport().set_input_as_handled()
			_go()
			return
	super(event)
