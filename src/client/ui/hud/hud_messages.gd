extends "res://src/client/ui/hud/hud_parts.gd"
## The game screen's interface, part two (hud.gd): the loading line, the short
## messages under the state (toast, notice) and the server's notices to its host
## (server_note) that come, rise and fade (the UI kit's FadingList), and the hint by the
## mouse pointer.

const Journal := preload("res://src/shared/log/journal.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const Items := preload("res://src/shared/content/items.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
const CardMini := preload("res://src/client/common/card_mini.gd")
const LateNotices := preload("res://src/client/ui/book/late_notices.gd")

## The room round the buttons and panels on the screen, in UI pixels, where a tap
## that just misses one does not reach the world (see covers).
const SAFE_ZONE := 8
const TOAST_TIME := 4.0
const MAX_TOASTS := 3
## The messages of one frame the journal tells at most, the rest only counted.
const TOLD_MOST := 3
## How long a toast takes to come and to go (the UI kit's FadingList).
const TOAST_FADE := FadingList.TIME
## Seconds a server's notice to its host shows, how many show, the room after its mark.
const SERVER_NOTE_TIME := 6.0
const MAX_SERVER_NOTES := 3
const SERVER_MARK_GAP := 4

## The toasts said this frame, not shown yet (see toast).
var _toasts_due: Array[String] = []
## What is told while the loading screen still covers the game: it waits there to be seen.
var late: LateNotices


func set_loading(text: String) -> void:
	Lang.seen(text)
	_loading.visible = text != ""
	_loading_label.text = text
	_loading.reset_size()
	_loading.position = ((size - _loading.size) * 0.5).floor()


## A short message under the state, in a list of the last MAX_TOASTS: it comes into the
## end of the list out of nothing, rising a little; after TOAST_TIME, or when a newer one
## would make the list too long, the oldest fades up and away and the rest move up.
## The toasts said in a frame are shown at its end, only the last MAX_TOASTS of them:
## a pickup of ten things said ten, and seven came only to fade out at once (each a
## panel laid out and a fade, some 4 ms a pickup on a PC, 2026-11-15). Said behind the loading screen (what the
## queue made while the player was away, AwayWork) they all wait for the game to be seen (LateNotices).
func toast(text: String) -> void:
	Lang.seen(text)
	messages.tell(MessageLog.SAID, text)
	_toasts_due.append(text)
	if _toasts_due.size() == 1:
		_show_toasts_due.call_deferred()


func _show_toasts_due() -> void:
	# One journal line a frame: «Получить всё» said 30 «new recipe» at once (2026-12-11).
	var told := _toasts_due.slice(0, TOLD_MOST)
	Journal.debug("ui", "message: %s%s" % [" | ".join(told), " | and %d more" % (_toasts_due.size() - told.size())
		if _toasts_due.size() > told.size() else ""], true)
	var due := _toasts_due.duplicate() if late.loading() else _toasts_due.slice(-MAX_TOASTS)
	_toasts_due.clear()
	for text: String in due:
		late.tell(_toast.bind(text), true)


func _toast(text: String) -> Control:
	return _show_toast(UiStyle.label(text))


## Calls `put`, which puts a notice into the list of toasts (notice, card_note): now, or once the game is seen, after the
## lines told meanwhile (LateNotices).
func when_seen(put: Callable) -> void:
	late.tell(put)


## `what` (a line, or a picture and a line beside it) in a panel at the end of the list of toasts.
func _show_toast(what: Control) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(what)
	var holder := toasts.add(p)
	_fit_toast(p)
	var life := holder.create_tween()
	life.tween_interval(TOAST_FADE + TOAST_TIME)
	life.tween_callback(toasts.drop.bind(holder))
	var shown := toasts.shown()
	while shown.size() > MAX_TOASTS:
		toasts.drop(shown.pop_front())
	return holder


## A notice in the list of toasts (see toast) that stands out: a gold star by `title`
## and a line `sub` under it, the panel warmed gold (a skill's new level, LevelUp).
func notice(title: String, sub: String) -> void:
	Lang.seen(title)
	Lang.seen(sub)
	messages.tell(MessageLog.LEVEL, title, sub)
	var holder := _toast("★ " + Lang.t(title) + "\n" + Lang.t(sub))
	var p: Control = holder.get_child(0)
	p.self_modulate = NOTICE_TINT
	var label := p.get_child(0) as Label
	if label != null:
		label.add_theme_color_override("font_color", UiStyle.ACCENT)


## A part of collectible card `id` came for something done (Album.came), `parts` of it are there now: its sketch as far as
## it is got by its name and the count, in the list of toasts. "": a part that fits any card.
func card_note(id: String, parts: int) -> void:
	Journal.debug("ui", "card: %s, %d parts" % [id, parts], true)
	if id == "":
		messages.tell(MessageLog.CARD, "[album_wild_came]", "[album_wild_fits]")
		_picture_note(UiStyle.icon("card_any"), ["[album_wild_came]", "[album_wild_fits]"])
		return
	var lines := [Cards.get_record(id).title,
		"[album_can_make]" if parts >= Cards.PARTS else Lang.line("[album_part_came]", [str(parts), str(Cards.PARTS)])]
	messages.tell(MessageLog.CARD, lines[0], lines[1], [["card", id]])
	_picture_note(ImageTexture.create_from_image(CardMini.front(id, 0, clampi(parts, 1, Cards.PARTS))), lines)


## A fine thing `item` of a collection, `size` its size (Specimens), was got: its small card by its name and size, in the list
## of toasts.
func find_note(item: String, size: int) -> void:
	var grade := Specimens.grade(item, size)
	Journal.debug("ui", "find: %s, %d, grade %d" % [item, size, grade], true)
	var lines := ["[got_a_trophy]" if Items.get_item(item).get("trophy", 0.0) > 0.0 else "[got_a_fine_one]",
		Lang.line("%s, %s", [Items.title(item), Specimens.told(item, size)]) if size > 0 else Items.title(item)]
	messages.tell(MessageLog.CARD, lines[0], lines[1], [["card", item]])
	_picture_note(ImageTexture.create_from_image(CardMini.front(Cards.of_item(item).id, grade)), lines)


## The lines `lines` with picture `picture` beside them at the end of the list of toasts.
func _picture_note(picture: Texture2D, lines: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", SERVER_MARK_GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mark := TextureRect.new()
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	mark.texture = picture
	row.add_child(mark)
	var label := UiStyle.label("\n".join(lines.map(func(l: String) -> String: return Lang.t(l))))
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	_show_toast(row)


## A notice of the server to its host (Protocol.NOTED: a player came or went, was not let
## in), `line` a phrase put together (Lang.line): in a list of its own under the toasts,
## cool-tinted with the server's mark, coming and going as they do, the last
## MAX_SERVER_NOTES kept for SERVER_NOTE_TIME each.
func server_note(line: String) -> void:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.self_modulate = SERVER_TINT
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", SERVER_MARK_GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)
	var mark := TextureRect.new()
	mark.texture = UiStyle.icon("server")
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mark)
	# The names in it are the players' own: the line is put into the language here.
	var label := UiStyle.label(Lang.t(line), UiStyle.COLD)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	Journal.info("net", "server note: %s" % label.text, true)
	messages.tell(MessageLog.SERVER, line)
	var holder := _server_notes.add(p)
	_fit_toast(p)
	var life := holder.create_tween()
	life.tween_interval(FadingList.TIME + SERVER_NOTE_TIME)
	life.tween_callback(_server_notes.drop.bind(holder))
	var shown := _server_notes.shown()
	while shown.size() > MAX_SERVER_NOTES:
		_server_notes.drop(shown.pop_front())


## Wraps toast `p`'s text when it is wider than the room left of the buttons.
func _fit_toast(p: PanelContainer) -> void:
	var l: Label = p.get_child(0) as Label
	var frame := p.get_theme_stylebox("panel").get_minimum_size().x
	if l == null:
		# A server's notice, a card's part: a mark before the line.
		var row: Control = p.get_child(0)
		l = row.get_child(1)
		frame += (row.get_child(0) as Control).get_combined_minimum_size().x + SERVER_MARK_GAP
	var room := floorf(toast_room - frame)
	var font := l.get_theme_font("font")
	var wide := 0.0
	for line: String in Lang.t(l.text).split("\n"):
		wide = maxf(wide, UiStyle.text_width(line, l.get_theme_font_size("font_size"), font))
	var wrap := wide + 1.0 > room
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	l.custom_minimum_size.x = room if wrap else 0.0


## The hint of what the hands do at the mouse pointer (ActionTip, PointerWords.at's `words`; {} hides it): on the
## hotbar's top edge from its left end, overlapping its outline as the clock does below it (the user's pick
## 2026-12-17). Not over a mode's bar (the hint is not asked for there).
func show_action_tip(words: Dictionary) -> void:
	if touch or not hotbar.visible:
		words = {}
	action_tip.room = hotbar.size.x - _bag_meter.size.x - 4.0
	if not action_tip.show_words(words) and action_tip.visible:
		action_tip.fit()
	if action_tip.visible:
		var under: Control = book_hint if book_hint.visible else hotbar
		action_tip.position = Vector2(hotbar.position.x, under.position.y - action_tip.size.y + 2)


## The size of the figure a stroke of the build mode draws, over it (StrokeSize.tell).
func show_stroke_size(low: Vector3i, high: Vector3i, sides: String, too_big := false, item := "", count := -1, short := false) -> void:
	stroke_size.tell(low, high, sides, too_big, item, count, short)


## Hint next to the mouse pointer (`screen_pos` in screen pixels); empty text hides it.
func show_tip(screen_pos: Vector2, text: String, on_touch := false) -> void:
	_tip.visible = text != "" and (on_touch or not touch)
	if not _tip.visible:
		return
	_tip_label.text = text
	_tip.reset_size()
	var p := ((screen_pos - position) / scale.x + Vector2(12, 8)).floor()
	p.x = minf(p.x, size.x - _tip.size.x - 2)
	p.y = minf(p.y, size.y - _tip.size.y - 2)
	_tip.position = p
