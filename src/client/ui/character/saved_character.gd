extends RefCounted
## A character as its world's folder keeps it (players/local.json or a server's record of a player, one shape),
## for the windows that show one without entering the world: «Загрузить игру» (WorldList), «Кем продолжать?»
## (ContinueAs) and «Персонаж» of «Создать сервер» (CharacterPage.show_saved). All static.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const FigurePreview := preload("res://src/client/ui/character/figure_preview.gd")
const Figure := preload("res://src/client/view/figures/figure.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const SkillSet := preload("res://src/shared/game/player/skill_set.gd")

## UI px between a row's caption and its words.
const ROW_GAP := 6


## Puts the character of `record` on `preview`: its looks and clothes as saved ({}: one not made yet).
static func dress(preview: FigurePreview, record: Dictionary) -> void:
	var looks := {}
	var character: Variant = record.get("character")
	if character is Dictionary and character.get("looks") is Dictionary:
		looks = Looks.clean(character.looks)
	var bag := _bag(record)
	preview.dress(Figure.dressed(bag.gear_shown(), looks))
	preview.paint(looks, bag.gear, bag.gear_dye)


## What the character of `record` is told by, [caption, words] each: its skills' levels together, the game days it
## has lived by the time of its world `now` (Clock.now), the cells of its bag taken.
static func facts(record: Dictionary, now: float) -> Array:
	var skills := SkillSet.new()
	if record.get("skills") is Dictionary:
		skills.from_dict(record.skills)
	var out := [["[book_skills]", str(skills.total())]]
	var character: Variant = record.get("character")
	var born: Variant = character.get("born") if character is Dictionary else null
	if (born is float or born is int) and born >= 0.0 and now >= born:
		out.append(["[has_lived]", Lang.f("[n_days]", [str(int(now - born))])])
	var bag := _bag(record)
	var taken := bag.slots.filter(func(s: Variant) -> bool: return s != null).size()
	out.append(["[bag]", Lang.f("[n_of_n]", [taken, bag.slots.size()])])
	return out


## Rows «caption … words» of `list` (facts and what a window adds), the words at the right edge. In a column `width` wide
## (0: as wide as they are) words with no room beside their caption go on in the lines under it.
static func rows(list: Array, width := 0.0) -> VBoxContainer:
	var out := Kit.column(4)
	for f: Array in list:
		var row := Kit.row(ROW_GAP)
		var caption := Kit.caption(f[0])
		row.add_child(caption)
		var words := UiStyle.label(f[1], UiStyle.INK)
		words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var room := width - ROW_GAP - UiStyle.text_width(Lang.t(f[0]))
		if width > 0.0 and UiStyle.text_width(f[1]) > room:
			words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			words.custom_minimum_size.x = room
			caption.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(words)
		out.add_child(row)
	return out


## The bag of `record`, the world's own things: one of a mod switched off since has gone (Inventory.from_dict).
static func _bag(record: Dictionary) -> Inventory:
	var bag := Inventory.new()
	if record.get("inventory") is Dictionary:
		bag.from_dict(record.inventory)
	return bag
