extends "res://src/client/ui/things/paint_window.gd"
## The painter with no world (page «Редакторы» of the main menu, from WorksWindow): canvas `item` painted with every
## dye of the game for nothing (`free`), «Сохранить» hands the picture to the list to be kept on the device (`kept`,
## Works). What the picture takes on a canvas in a world is told under the palette.

## «Сохранить»: the work to keep.
signal kept(work: Dictionary)


func _init(g, canvas: String, text: String) -> void:
	super._init(g, {"cell": Vector3i.ZERO, "item": canvas, "text": text})
	free_dyes = true
	backdrop = Color(0, 0, 0, 0)


func may_paint() -> bool:
	return true


func save() -> void:
	_sent = picture_text()
	kept.emit({"item": item, "text": _sent})


## The list kept the work, or has no room for it (`ok` false).
func answer(ok: bool) -> void:
	if not ok:
		say("[works_no_room]")
		return
	was = _sent
	_sent = ""
	UiStyle.succeed(_save, true)
	_changed_quietly()


## How many dyes the picture takes on a canvas in a world.
func cost_text() -> String:
	var n := Picture.dyes_used(item, picture_text()).size()
	return Lang.f("[paint_free_costs]", [n]) if n > 0 else Lang.t("[paint_free]")


## Begins with the darkest dye: a light one is not seen on bare linen.
func _first_had() -> int:
	var best := 0
	for d in _palette.size():
		if Picture.shade_colour(_palette[d], 1).v < Picture.shade_colour(_palette[best], 1).v:
			best = d
	return 1 + best * 3 + 1 if not _palette.is_empty() else 0
