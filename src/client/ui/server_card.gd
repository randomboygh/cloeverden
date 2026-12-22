extends "res://src/client/ui/kit/window.gd"
## The card of the server the player is on: its name, the host's message of the day (Motd) in a well, and its rules, a
## heading and a line each: how players fight there, how long a newcomer is safe, the boundary post, the sack left by
## a death (ServerWords.rules). It comes by itself at the first entry and when the rules of the fights or the message
## changed since it was last shown (`news`; a changed message alone comes without the rules), kept for each server once
## it was closed (ServerList.set_seen); Hud.greet asks it. The tab «Команда» opens it again. The name and the message
## are the host's own words: never translated, no markup. «Понятно» or Escape closes it; it stands in Hud.sign_window.

const Words := preload("res://src/client/ui/server_words.gd")
const Character := preload("res://src/shared/game/character_base.gd")

const ROW_H := 34
## The rows of the message and the rules with a bar beside them (Kit.scroll counts its room in the window's width).
const ROWS := Kit.WIDTH - 2 * UiStyle.SCROLL_BAR - UiStyle.BAR_GAP
## The room of a rule's picture, between it and the words, and of the words.
const ICON := 14
const ICON_GAP := 8
const RULE := ROWS - 2 * UiStyle.BAR_GAP - ICON - ICON_GAP

signal closed

## The server's name, its message ("" none), how players fight there and minutes a newcomer is safe (Rules), and
## whether this player still is.
var title := ""
var motd := ""
var pvp := "land"
var newcomer := 0
var mine := false
## Whether the rules show, and whether the message is said to be new.
var rules := true
var fresh := false
var _scroll: ScrollContainer
var _list: VBoxContainer
## The message's words.
var _words: Label


## What the card says, kept to tell a change of it (ServerList.set_seen): the rules of the fights and a hash of the
## message.
static func stamp(pvp_: String, newcomer_: int, motd_: String) -> String:
	return "%s %d %s" % [pvp_, newcomer_, motd_.sha256_text().left(16) if motd_ != "" else "-"]


## What of `now` (stamp) is new to a player whom the card last showed `seen` ("" never): [the rules, the message]; no
## message at all is no news.
static func news(seen: String, now: String) -> Array[bool]:
	var before := seen.split(" ")
	var after := now.split(" ")
	if before.size() != 3:
		return [true, after[2] != "-"]
	return [before[0] != after[0] or before[1] != after[1], before[2] != after[2] and after[2] != "-"]


func _ready() -> void:
	build("", 8, Kit.WIDTH)
	var head := Kit.title(title)
	head.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size.x = Kit.WIDTH
	box.add_child(head)
	_list = Kit.column(8)
	_scroll = Kit.scroll(_list, false)
	box.add_child(_scroll)
	if motd != "":
		_list.add_child(_message())
	if rules:
		var rows := Kit.column(8)
		_list.add_child(UiStyle.inset(rows))
		for t: Array in Words.rules(pvp, newcomer, mine, Character.SACK_SAFE):
			rows.add_child(_rule(t))
	box.add_child(Kit.accent_button("[got_it]", close, 0.0, ROW_H))
	show_fitted()


## The host's words in a well, over them whose they are.
func _message() -> Control:
	var well := PanelContainer.new()
	well.add_theme_stylebox_override("panel", UiStyle.well())
	var rows := Kit.column(6)
	well.add_child(rows)
	var by := Words.row(5)
	by.add_child(Words.picture("chat"))
	by.add_child(Words.word("[the_hosts_new_message]" if fresh else "[the_hosts_message]", UiStyle.MUTED))
	rows.add_child(by)
	_words = Kit.note(motd, ROWS - 2 * UiStyle.WELL_PAD, UiStyle.INK)
	_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	rows.add_child(_words)
	return well


## A rule of ServerWords.rules: its picture, the heading and the line under it.
func _rule(t: Array) -> Control:
	var r := Kit.row(ICON_GAP)
	var p := Words.picture(t[0], ICON)
	p.custom_minimum_size.y = UiStyle.FONT_SIZE + 1
	p.modulate.a = t[4]
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	r.add_child(p)
	var words := Kit.column(3)
	words.add_child(Kit.note(t[1], RULE, t[3]))
	words.add_child(Kit.note(t[2], RULE))
	r.add_child(words)
	return r


## The message and the rules scroll where the screen is lower than they are, «Понятно» stays in sight.
func layout(screen: Vector2) -> void:
	if _scroll == null:
		return
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# With no bar the message is wider than its least: its height is measured at that width.
	if _words != null:
		_words.size.x = Kit.WIDTH - 2 * UiStyle.WELL_PAD
		_words.get_line_count()
		_words.update_minimum_size()
	var rows := _list.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = rows
	panel.reset_size()
	var over := panel.size.y + 2 * MARGIN - screen.y
	if over > 0.0:
		_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		_scroll.custom_minimum_size.y = maxf(rows - over, 60.0)


func typing() -> bool:
	return false


func close() -> void:
	closed.emit()
	queue_free()


func back() -> void:
	close()
