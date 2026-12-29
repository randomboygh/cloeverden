extends VBoxContainer
## What lies in the stations near that the work of the craft tab's recipe is left at to go on by
## itself (Workshop.alone_stations: a kiln, a forge, a bloomery, a drying rack), a line for each:
## the station, its slots (what is not ready faint, a strip filling up under it), the game hours
## till the next work is ready and those its fire burns on (red when it goes out before the work
## is done, or is out: the work waits for it), and a button that takes what is ready into the bag.
## A tap on a slot opens them beside the bag (opened).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The side of a slot and of the station's picture, and the height of the strip under a slot, UI pixels.
const SIDE := 24
const PICTURE := 24
const STRIP := 4
## The seconds from which a wait at a quick station is told in minutes (wait), and the game days of a second of play at
## the usual pace of the clock, for one that stands still.
const MINUTES_FROM := 100
const DAYS_A_SECOND := 1.0 / 2400.0

signal opened(e: Dictionary)

var game
## A line each: its station's record `e`, its row and what is in it.
var _lines: Array[Dictionary] = []
## The days the recipe chosen takes (show_stations).
var _days := 0.0


func _init(g) -> void:
	game = g
	add_theme_constant_override("separation", 4)


## Shows stations `near` (records of Placed, with slots), a line each; the recipe chosen takes `days`
## of game time left at one with no bellows (Workshop.alone_days).
func show_stations(near: Array, days: float) -> void:
	_days = days
	while _lines.size() < near.size():
		_lines.append(_line())
	for i in _lines.size():
		_lines[i].row.visible = i < near.size()
		if i < near.size():
			_fill(_lines[i], near[i], days)


## Station `e` shown anew when a line shows it: its fire was fed, lit or burned down some.
func renew(e: Dictionary) -> void:
	if not is_visible_in_tree():
		return
	for line in _lines:
		if line.row.visible and is_same(line.e, e):
			_fill(line, e, _days)


## A new line, empty.
func _line() -> Dictionary:
	var line := {"e": {}, "cells": []}
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(PICTURE, PICTURE)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 2)
	slots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slots)
	var left := fact("clock")
	row.add_child(left)
	var fire := fact("light")
	row.add_child(fire)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var take: Button = Kit.icon_button("from_chest_all", "[take_what_is_ready]", func() -> void:
		game.net.request(Protocol.BAG_ALL, [Placed.key_of(line.e), null, 0]).then(func(v: Variant) -> void:
			if v is int and v == 0:
				game.character.nag("chest", "[no_room_in_the_bag]")))
	row.add_child(take)
	line.merge({"row": row, "icon": icon, "slots": slots, "left": left, "fire": fire, "take": take})
	return line


## Picture `icon` and a few letters after it; its label is the second child.
static func fact(icon: String) -> HBoxContainer:
	var out := HBoxContainer.new()
	out.add_theme_constant_override("separation", 3)
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.mouse_filter = Control.MOUSE_FILTER_PASS
	var picture := TextureRect.new()
	picture.texture = UiStyle.icon(icon)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_child(picture)
	out.add_child(UiStyle.label())
	return out


## A slot of line `line` with the strip of its work under it.
func _cell(line: Dictionary) -> Dictionary:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	line.slots.add_child(box)
	var slot = HotbarSlot.new(SIDE)
	slot.pressed.connect(func() -> void: opened.emit(line.e))
	box.add_child(slot)
	var strip := Control.new()
	strip.custom_minimum_size = Vector2(SIDE, STRIP)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cell := {"box": box, "slot": slot, "strip": strip, "share": -1.0}
	strip.draw.connect(func() -> void:
		if cell.share >= 0.0:
			UiStyle.draw_bar(strip, Rect2(1, 0, SIDE - 2, STRIP), cell.share, UiStyle.ACCENT))
	box.add_child(strip)
	return cell


## Line `line` showing station `e`; the recipe chosen would take `days` there (show_stations).
func _fill(line: Dictionary, e: Dictionary, days: float) -> void:
	line.e = e
	var inv = e.items
	line.icon.texture = ItemIcons.of_item(e.item)
	line.icon.tooltip_text = Items.title(e.item)
	var cells: Array = line.cells
	while cells.size() < inv.slots.size():
		cells.append(_cell(line))
	var pace: float = game.placed.blown(e)
	var ready := false
	var next := INF
	var last := days / pace
	for i in cells.size():
		var cell: Dictionary = cells[i]
		cell.box.visible = i < inv.slots.size()
		if not cell.box.visible:
			continue
		var s = inv.slots[i]
		var works: bool = inv.works.has(i) and s != null
		if works:
			# What is being made, not what lies there (the bag's window shows that).
			s = inv.made_of(i)
		cell.slot.texture = ItemIcons.of_stack(s)
		# No «×»: a slot this small has room for the number alone.
		cell.slot.number = str(s[1]) if s != null and s[1] > 1 else ""
		cell.slot.inactive = works
		cell.slot.strip_of(inv, i)
		cell.slot.fill = -1.0 if works else cell.slot.fill
		cell.slot.tooltip_text = Items.title(s[0]) if s != null else ""
		cell.share = inv.brewing(i) if works else -1.0
		cell.strip.queue_redraw()
		if works:
			next = minf(next, inv.work_left(i) / pace)
			last = maxf(last, inv.work_left(i) / pace)
			cell.slot.tooltip_text = "%s: %s" % [Lang.t(Items.title(s[0])), wait(game, e.item, inv.work_left(i) / pace)]
		elif s != null:
			ready = true
	line.take.disabled = not ready
	line.left.visible = is_finite(next)
	line.left.get_child(1).text = wait(game, e.item, next) if is_finite(next) else ""
	line.left.tooltip_text = wait_tip(e.item)
	show_fire(line.fire, game, e, last)


## The fact `fire` (fact) of station `e` in `game`: the game hours its fire burns on, red when it goes out before `last` game
## days are over or is out; hidden for a station with no fire to feed, and with the world's clock stopped.
static func show_fire(fire: HBoxContainer, game, e: Dictionary, last: float) -> void:
	var day: float = game.clock.days(1.0)
	var burns: float = game.placed.burns_on(e) * day if Placed.is_fire(e) and e.lit else 0.0
	fire.visible = Placed.is_fire(e) and day > 0.0 and is_finite(burns)
	if fire.visible:
		var label: Label = fire.get_child(1)
		label.text = Lang.f("[game_h]", [floori(burns * 24.0)]) if e.lit else "[fire_is_out]"
		label.add_theme_color_override("font_color", UiStyle.INK if burns >= last and e.lit else UiStyle.DANGER)
		fire.get_child(0).self_modulate = Color.WHITE if e.lit else Color(0.5, 0.5, 0.5)
		fire.tooltip_text = "[the_fire_burns_on_hours]" if e.lit else "[the_batch_waits_for_the_fire]"


## How long `days` of game time at station item `at` are, for the player: whole game hours, one at the least; seconds or
## minutes of play at a quick one (Items.quick: a campfire), whose works are done while one waits by it.
static func wait(game, at: String, days: float) -> String:
	if not Items.quick(at):
		return Lang.f("[game_h]", [maxi(1, ceili(days * 24.0))])
	var a_second: float = game.clock.days(1.0)
	var secs := maxi(1, ceili(days / (a_second if a_second > 0.0 else DAYS_A_SECOND)))
	return Lang.f("[s]", [secs]) if secs < MINUTES_FROM else Lang.f("[min]", [ceili(secs / 60.0)])


## What the number of `wait` for station item `at` is, for its tip.
static func wait_tip(at: String) -> String:
	return "[time_till_ready]" if Items.quick(at) else "[game_hours_till_ready]"
