extends VBoxContainer
## The chat on a server (plan/architecture/server.md, С6; plan/design/ui.md «Сообщения»):
## the last lines heard (Protocol.HEARD: the players within the chat's reach, the
## server's answers) in the bottom left corner, each coming up and going after FADE
## seconds as the notifications do (the UI kit's FadingList), and the
## field to say a line, opened by Enter or the chat button and closed by sending,
## Escape or the button again. While it is open all the recent lines show, the newest
## at the bottom. One in a team chooses whom a line goes to by the button before the
## field («Рядом» / «Команде»; Protocol.TEAM_CHAT). A line that begins with "/" is a host's command; the server answers
## it in the chat. Sending a line shows the recent lines again for FADE seconds, the
## line said among them (in single player, with no server to hear it, it is put in the
## chat here). `typing` keeps the keys from walking the character. `game` is the
## Main node; the HUD places the box (place). Its buttons and field are the UI kit's.
## The button left of the field opens the quick phrases over it (PHRASES, backlog 2ж
## item 2), a column of see-through white buttons (Kit.glass_button) at the left edge with
## no panel behind: a tap
## says one at once to whom the button chooses. A phrase goes as its key, a line of chat like any
## other, and each player reads it in their own language (Lang.written puts a line that is
## a key into words, in the chat and over the head). On a touch screen the chat's button
## opens the phrases and the field without the keyboard: a tap in the field brings it.

const Journal := preload("res://src/shared/log/journal.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const FadingList := preload("res://src/client/ui/kit/fading_list.gd")
const Vibration := preload("res://src/client/common/vibration.gd")

## Lines kept, lines shown while closed and while open, seconds a line shows.
const KEPT := 30
const SHOWN := 5
const OPEN_SHOWN := 10
const FADE := 12.0
const WIDTH := 220
## The field's width in the row, and the least it takes where the row has less room (_fit_row).
const FIELD_WIDTH := WIDTH - 40
const FIELD_LEAST := 60
## Letters a line may have, and a host's command (it begins with «/»: `motd` carries a message of its own); the server
## cuts them there too (Requests.CHAT_MAX, COMMAND_MAX).
const MAX := 160
const COMMAND_MAX := 400
## Seconds after a line of another player is felt (Vibration "call") till the next is.
const FELT_AGAIN := 10.0
## The quick phrases, keys every language has (content/core/lang/*.yaml).
const PHRASES: Array[String] = [
	"[phrase_hello]", "[phrase_bye]", "[phrase_thanks]", "[phrase_yes]", "[phrase_no]",
	"[phrase_come_here]", "[phrase_coming]", "[phrase_wait]", "[phrase_help]",
	"[phrase_by_the_fire]", "[phrase_lets_go]", "[phrase_careful]",
]
## The phrase buttons' height, the least they take where there is less room (_fit_phrases), the gap
## between them, and the most columns they stand in.
const PHRASE_H := 24
const PHRASE_LEAST := 18
const PHRASE_GAP := 3
const PHRASE_COLUMNS := 6
## The room between the list, the phrases and the field, and a line of the font with its spacing.
const GAP := 2
const LINE_H := 12

var game
## The lines heard: {"id" (who said it), "text", "color", "at" (seconds), "n" (its number)}, the newest last.
var lines: Array[Dictionary] = []
var _list: FadingList
## The holders of the lines shown (FadingList.add), by the line's number.
var _shown := {}
## Where the box's bottom stays (place): the list grows up from it; the room across for the box; and
## how high the open box may reach.
var _bottom := 0.0
var _room := INF
var _top := -INF
var _row: PanelContainer
## The quick phrases over the field (shown by its button), in one column where it has the height,
## and that button.
var _phrases: GridContainer
var _phrase_button: Button
var field: LineEdit
## Whom a line goes to: those near, or the team (shown only to one in a team).
var _to_team := false
var _whom: Button
## When a line of another player was last felt.
var _felt := -1000.0
## Lines heard in all: the next line's number.
var _heard := 0
## When a line was last sent (seconds): the lines heard before it fade from then on.
var _sent := -INF


func _init(g) -> void:
	game = g


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Runs only while lines show with the field closed (hear and close start it, _refresh
	# stops it).
	set_process(false)
	if game != null and game.get("hidden") != null:
		game.hidden.changed.connect(_on_hidden)
	add_theme_constant_override("separation", GAP)
	_list = FadingList.new(GAP)
	add_child(_list)
	minimum_size_changed.connect(_keep_bottom)
	_row = PanelContainer.new()
	_row.add_theme_stylebox_override("panel", UiStyle.panel(Vector4(4, 3, 4, 3)))
	_row.mouse_filter = Control.MOUSE_FILTER_STOP
	_row.visible = false
	_phrases = GridContainer.new()
	for side in ["h_separation", "v_separation"]:
		_phrases.add_theme_constant_override(side, PHRASE_GAP)
	_phrases.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phrases.visible = false
	for key: String in PHRASES:
		_phrases.add_child(Kit.glass_button(key, say_phrase.bind(key), PHRASE_H))
	add_child(_phrases)
	add_child(_row)
	var h := Kit.row(4)
	_row.add_child(h)
	_whom = Kit.button("", _switch_whom, 0, Kit.FIELD_H)
	_whom.tooltip_text = "[who_hears_it_those_nearby]"
	h.add_child(_whom)
	_phrase_button = Kit.icon_button("phrases", "[quick_phrases]", toggle_phrases, Kit.FIELD_H)
	h.add_child(_phrase_button)
	field = Kit.field("[say_to_those_nearby]", FIELD_WIDTH, MAX)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.text_submitted.connect(func(_t: String) -> void: submit())
	fit_length(field)
	h.add_child(field)
	var send := Kit.button("›", submit, Kit.FIELD_H, Kit.FIELD_H)
	send.tooltip_text = "[say]"
	h.add_child(send)


## Lets the line in `f` be as long as a command while it begins with "/", else as a line of the chat.
static func fit_length(f: LineEdit) -> void:
	f.text_changed.connect(func(t: String) -> void: f.max_length = COMMAND_MAX if t.begins_with("/") else MAX)


## Shows the quick phrases over the field, or hides them.
func toggle_phrases() -> void:
	_phrases.visible = not _phrases.visible
	_refresh()


## The button of whom a line goes to: the other ones; the field keeps the keys.
func _switch_whom() -> void:
	_to_team = not _to_team
	_show_whom()
	field.grab_focus()


## The field is open and has the keys.
var typing: bool:
	get:
		return _row != null and _row.visible and field.has_focus()


func is_open() -> bool:
	return _row.visible


## Opens the field (taking the keys with `keys`), or closes it when open.
func toggle(keys := true) -> void:
	if _row.visible:
		close()
	else:
		open(keys)


## Opens the field; with `keys` it takes the keys at once (the phone's keyboard comes up
## with it), without them it waits for a tap, the phrases over it at hand.
func open(keys := true) -> void:
	_show_whom()
	_row.visible = true
	if keys:
		field.grab_focus()
		field.edit()
	_refresh()


func close() -> void:
	field.release_focus()
	_row.visible = false
	_phrases.visible = false
	_refresh()


## Says the line in the field (a command when it begins with "/") and closes it.
func submit() -> void:
	var text := field.text.strip_edges()
	field.text = ""
	if text != "":
		_sent = _now()
	close()
	if text == "":
		return
	_say(text)


## Says quick phrase `key` (PHRASES) to whom the button chooses and closes the field; what
## was typed in it stays.
func say_phrase(key: String) -> void:
	_sent = _now()
	close()
	_say(key)


## Says line `text` (a command when it begins with "/").
func _say(text: String) -> void:
	if game.link.join_url == "":
		# Single player: no one hears but the player, and there are no commands.
		if text.begins_with("/"):
			hear(0, "", "[commands_with_work_only_on]")
		else:
			hear(-1, game.link.player_name, text.left(MAX))
			if game.others != null:
				game.others.speak(-1, text.left(MAX))
		return
	if game.net != null:
		Journal.info("net", "chat: said %d letters" % text.length(), true)
		if _to_team and game.team.has_team() and not text.begins_with("/"):
			game.team.say(text)
		else:
			game.net.request(Protocol.CHAT, [text])


## The button of whom a line goes to, shown in a team only.
func _show_whom() -> void:
	var team: bool = game.team.has_team()
	_to_team = _to_team and team
	_whom.visible = team
	_whom.text = "[to_team]" if _to_team else "[nearby]"
	_whom.add_theme_color_override("font_color", UiStyle.TEAM if _to_team else UiStyle.INK)
	field.placeholder_text = "[say_to_the_team]" if _to_team else "[say_to_those_nearby]"
	_fit_row()


## The row with the field no wider than the room (`place`): the field gives way to its buttons (a
## large interface on a phone held upright), so none of them is past the screen's edge.
func _fit_row() -> void:
	field.custom_minimum_size.x = FIELD_WIDTH
	var over := _row.get_combined_minimum_size().x - _room
	if over > 0.0:
		field.custom_minimum_size.x = maxf(FIELD_WIDTH - over, FIELD_LEAST)


## A line heard: said by player `id` named `who` (0 the server, "" for its answer; -1
## the player in single player), to the team when `team` (marked and coloured).
func hear(id: int, who: String, text: String, team := false) -> void:
	var own: bool = id == -1 or id != 0 and id == game.link.my_id(-1)
	# The server's own lines are phrases of the game; the players' are as they wrote them.
	if id == 0:
		text = Lang.t(text)
		who = Lang.t(who)
	else:
		text = Lang.written(text)
	var line := text if who == "" else "%s: %s" % [who, text]
	if team:
		line = tr("[team_n2]") + line
	var color := UiStyle.MUTED if id == 0 else (UiStyle.TEAM if team else (UiStyle.ACCENT if own else UiStyle.INK))
	if id != 0 and not own and _now() - _felt > FELT_AGAIN:
		_felt = _now()
		Vibration.play(game, "call")
	lines.append({"id": id, "text": line, "color": color, "at": _now(), "n": _heard})
	_heard += 1
	while lines.size() > KEPT:
		lines.pop_front()
	Journal.info("net", "chat: a line came, %d letters" % line.length(), true)
	_refresh()


## Player `id` was hidden or shown again (Hidden.changed): the lines of a hidden one go.
func _on_hidden(id: int) -> void:
	if game.hidden.has(id):
		lines = lines.filter(func(l: Dictionary) -> bool: return l.id != id)
		_refresh()


## Puts the box's bottom left corner at `corner` (HUD units), `room` wide at most; open, it reaches no
## higher than `top`: the phrases take more columns, fewer of the recent lines show.
func place(corner: Vector2, room: float, top := -INF) -> void:
	custom_minimum_size.x = minf(WIDTH, room)
	for h: Control in _list.get_children():
		(h.get_child(0) as Control).custom_minimum_size.x = custom_minimum_size.x
	_room = room
	_top = top
	_bottom = floorf(corner.y)
	_fit_row()
	_fit_phrases()
	position.x = floorf(corner.x)
	if is_open():
		_refresh()
	_keep_bottom()


## The quick phrases in as few columns as stand under `_top`, the field below them, and fit across; lower
## buttons where even so they do not (a phone on its side, a large interface).
func _fit_phrases() -> void:
	var room := _open_room()
	var rows := PHRASES.size()
	for n in range(1, PHRASE_COLUMNS + 1):
		_phrases.columns = n
		if n > 1 and _phrases.get_combined_minimum_size().x > _room:
			_phrases.columns = n - 1
			break
		rows = ceili(PHRASES.size() / float(n))
		if rows * (PHRASE_H + PHRASE_GAP) - PHRASE_GAP <= room:
			break
	var tall := clampf(floorf((room + PHRASE_GAP) / rows) - PHRASE_GAP, PHRASE_LEAST, PHRASE_H)
	for b: Button in _phrases.get_children():
		b.custom_minimum_size.y = tall


## The height over the field for the phrases and the lines of the open box.
func _open_room() -> float:
	return _bottom - _top - _row.get_combined_minimum_size().y - GAP


## The box as tall as what it shows, its bottom where it was put (place): the lines
## coming and going move its top.
func _keep_bottom() -> void:
	reset_size()
	position.y = floorf(_bottom - size.y)


func _process(_delta: float) -> void:
	_refresh()


## Shows the lines that are still fresh (all recent ones while open): a line new to the
## list comes up into it, one no longer fresh (or pushed out by newer ones) goes.
func _refresh() -> void:
	var now := _now()
	var open := _row.visible
	var shown: Array[Dictionary] = []
	var room := _open_room() - (_phrases.get_combined_minimum_size().y + GAP if _phrases.visible else 0.0)
	for i in range(lines.size() - 1, -1, -1):
		var l: Dictionary = lines[i]
		if shown.size() >= (OPEN_SHOWN if open else SHOWN) or (not open and now - _since(l) > FADE):
			break
		if open:
			# No more of them than stand under `_top`.
			room -= UiStyle.text_lines(l.text, custom_minimum_size.x) * LINE_H - (LINE_H - UiStyle.FONT_SIZE) + GAP
			if room < 0.0:
				break
		shown.push_front(l)
	var keep := {}
	for l: Dictionary in shown:
		keep[l.n] = true
	for n: int in _shown.keys():
		if not keep.has(n):
			_list.drop(_shown[n])
			_shown.erase(n)
	# From the newest up: a line older than those shown comes in above them, before the
	# newer one.
	var newer: Control = null
	for i in range(shown.size() - 1, -1, -1):
		var l: Dictionary = shown[i]
		if not _shown.has(l.n):
			_shown[l.n] = _list.add(_label(l), newer)
		newer = _shown[l.n]
	set_process(not shown.is_empty() and not open)


## The label of line `l`, as wide as the box, wrapped, outlined over the world.
func _label(l: Dictionary) -> Label:
	var label := UiStyle.label(l.text, l.color)
	# Players' words as written (the server's are put into the language as heard).
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = custom_minimum_size.x
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	return label


func _input(event: InputEvent) -> void:
	if typing and event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


## When line `l` began to fade: when it was heard, or when a line was sent after it.
func _since(l: Dictionary) -> float:
	return maxf(l.at, _sent)


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
