extends PanelContainer
## What a character has in a world, a well under its figure on «Мир» (WorldList; decision 454, the user's ask of 2027-01-01): how
## long it has lived there, its land, bed and pets, its best skills and the bag, a cell a thing (`show_life`). In a world where it
## has not been: that it begins there from nothing, and who of the device's characters lives there, each to be picked at once
## (`show_first`).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const OwnCharacters := preload("res://src/client/ui/character/own_characters.gd")
const CharacterRow := preload("res://src/client/ui/character/character_row.gd")

## UI px: between the two columns of facts, and between their rows.
const COLUMNS_GAP := 16
const ROWS_GAP := 4
## The bag's cells: the side, the room between two, how many a row, and the rows at least and at most.
const CELL := 36
const CELLS_GAP := 3
const CELLS := 8
const BAG_ROWS := [2, 3]
## Skills told by name, the rest together.
const BEST := 3
const PICK_W := 90

## Character `at` (OwnCharacters) of those who live in the world is to play.
signal picked(at: int)

var _column: VBoxContainer


func _init() -> void:
	add_theme_stylebox_override("panel", UiStyle.well())
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column = Kit.column(6)
	add_child(_column)


## What character `who` has in the world: its record there and world.json `meta` ({} till it is read: what it tells stays out),
## its day `now`.
func show_life(who: Dictionary, record: Dictionary, meta: Dictionary, now: float) -> void:
	Kit.clear(_column)
	_title(Lang.f("[s_in_this_world]", [OwnCharacters.name_of(who)]))
	var has := OwnCharacters.holdings(meta, int(record.get("id", 0)))
	var days := OwnCharacters.days_of(record, now)
	var left := [["[has_lived]", Lang.f("[n_days]", [str(days)]) if days >= 0 else "…"]]
	for fact: Array in [["[plots_of_land]", has.land], ["[pets_here]", has.pets]]:
		left.append([fact[0], "…" if meta.is_empty() else (str(fact[1]) if fact[1] > 0 else Lang.t("[none_here]"))])
	left.insert(2, ["[bed_here]", "…" if meta.is_empty() else Lang.t("[one_here]" if has.bed else "[none_here]")])
	var facts := Kit.row(COLUMNS_GAP)
	facts.add_child(_rows(left))
	facts.add_child(_rows(_best(OwnCharacters.skills_of(record))))
	_column.add_child(facts)
	var bag := OwnCharacters.bag_of(record)
	var things := bag.slots.filter(func(s: Variant) -> bool: return s != null)
	_column.add_child(Kit.caption(Lang.f("[bag_taken_d_of_d]", [things.size(), bag.slots.size()])))
	_column.add_child(_cells(things, bag.slots.size()))


## Character `who` has not been in the world; `living`: those of the device who have (OwnCharacters.living), in a world on its
## day `now`.
func show_first(who: Dictionary, living: Array, now: float) -> void:
	Kit.clear(_column)
	_title(Lang.f("[s_is_here_first]", [OwnCharacters.name_of(who)]))
	var note := Kit.note("[begins_from_scratch_here]")
	_column.add_child(note)
	# At once: how tall it is goes by it.
	note.size.x = Kit.ROW - 2 * UiStyle.WELL_PAD
	if living.is_empty():
		return
	_column.add_child(Kit.caption("[lives_in_this_world]"))
	for l: Array in living:
		var line := Kit.row(4)
		_column.add_child(line)
		var pick := picked.emit.bind(int(l[0].at))
		line.add_child(CharacterRow.button(l[1], OwnCharacters.name_of(l[0]), told_of(l[1], now), pick))
		line.add_child(Kit.button("[pick_them]", pick, PICK_W, CharacterRow.ROW_H))


## A character's life in a world in a line: the days it has lived by `now` and its skills.
static func told_of(record: Dictionary, now: float) -> String:
	return Lang.f("[day_d_skills_d]", [maxi(OwnCharacters.days_of(record, now), 0) + 1, OwnCharacters.skills_of(record).total])


func _title(text: String) -> void:
	var l := UiStyle.label(text, UiStyle.ACCENT)
	_cut(l)
	_column.add_child(l)


## The skills as facts: the best by name, the rest together.
static func _best(skills: Dictionary) -> Array:
	var best: Array = skills.best
	if best.is_empty():
		return [["[book_skills]", Lang.t("[none_here]")]]
	var out := []
	var named := best.slice(0, BEST if best.size() > BEST + 1 else BEST + 1)
	var rest: int = skills.total
	for s: Array in named:
		out.append([Skills.BY_ID[s[0]].title, str(s[1])])
		rest -= s[1]
	if best.size() > named.size():
		out.append(["[more_skills]", str(rest)])
	return out


## «caption … words» a line, a caption too long for its column cut.
static func _rows(list: Array) -> VBoxContainer:
	var out := Kit.column(ROWS_GAP)
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out.size_flags_stretch_ratio = 1.0
	for f: Array in list:
		var line := Kit.row(6)
		var caption := Kit.caption(f[0])
		_cut(caption)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(caption)
		var words := UiStyle.label(f[1], UiStyle.INK)
		words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		line.add_child(words)
		out.add_child(line)
	return out


static func _cut(l: Label) -> void:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


## The things of the bag (stacks) a cell each, the free ones after them while there is room, how many more in the last one.
static func _cells(things: Array, size: int) -> GridContainer:
	var out := GridContainer.new()
	out.columns = CELLS
	out.add_theme_constant_override("h_separation", CELLS_GAP)
	out.add_theme_constant_override("v_separation", CELLS_GAP)
	var rows := clampi(ceili(float(things.size()) / CELLS), mini(BAG_ROWS[0], ceili(float(size) / CELLS)), BAG_ROWS[1])
	for i in rows * CELLS:
		var cell := HotbarSlot.new(CELL)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i == rows * CELLS - 1 and things.size() > rows * CELLS:
			cell.number = "+%d" % (things.size() - i)
		elif i < things.size():
			cell.texture = ItemIcons.of_stack(things[i])
			cell.tag = str(things[i][1]) if things[i][1] > 1 else ""
		out.add_child(cell)
	return out
