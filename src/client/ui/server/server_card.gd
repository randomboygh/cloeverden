extends "res://src/client/ui/kit/callouts.gd"
## The card of the server the player is on, in the look of the controls card (the user's pick 2026-12-22 for that one,
## which comes before it at the first entry; EntryCards): over the darkened world a sheet of paper with the server's
## name, the host's message of the day (Motd) on a darker band and the server's rules, a picture, a heading and a line
## each: how players fight there, how long a newcomer is safe, the peaceful circle, the boundary post, what a death takes
## and the sack left by it (ServerWords.rules); «Понятно» under it, as wide. The name and the message are the host's own
## words: never translated, no markup.
##
## It comes by itself at the first entry and when those rules or the message changed since it was last
## shown (`news`; a changed message alone comes without the rules), kept for each server once the player closed it
## (ServerList.set_seen); Hud.greet asks for it. The tab «Команда» opens it whole again (Hud.open_server_card).
##
## All of it is in sight at once, nothing scrolls (`lay_out`): with a keyboard it is drawn twice as large as the
## interface where it fits; where it would lie on the hotbar, or is taller than the screen, the message and the rules
## stand side by side if there is the width; a large interface draws it smaller before anything is out of sight.

const Words := preload("res://src/client/ui/server/server_words.gd")
const Character := preload("res://src/shared/game/player/character_base.gd")

## The width of a column of words where the screen has the room (the sheet is then as wide as a window of the kit), and
## the least of one of two side by side.
const COLUMN := Kit.WIDTH - 3.0
const LEAST_COLUMN := 200.0
## Between the parts of the sheet, down and across; between its rules; between the sheet and «Понятно».
const GAP := 10
const RULE_GAP := 8
const OK_GAP := 6
## The room of a rule's picture, between it and the words, and round the words of the message.
const ICON := 16.0
const ICON_GAP := 7.0
const BAND_PAD := Vector4(8, 7, 8, 8)

var hud
## The server's name, its message ("" none), how players fight there, minutes a newcomer is safe and what a death takes
## (Rules), whether this player still is safe, and the radius of its peaceful circle in cells (0 none).
var title := ""
var motd := ""
var pvp := "land"
var newcomer := 0
var loss := "bag"
var mine := false
var circle := 0
## Whether the rules show, and whether the message is said to be new.
var rules := true
var fresh := false
## The sheet with the button under it, and on the sheet the name and the parts under it, one under another or side by
## side.
var whole: VBoxContainer
var _name: Label
var _parts: BoxContainer
## The words that wrap: [label, how much narrower than its column it is].
var _wrapped: Array[Array] = []


func _init(h = null) -> void:
	hud = h


## What the card says, kept to tell a change of it (ServerList.set_seen): the rules of the fights, a hash of the
## message and one of the server's name, the peaceful circle; then what a death takes where it is not the bag, as it was
## on every server a card was shown of before there was a choice.
static func stamp(title_: String, pvp_: String, newcomer_: int, motd_: String, circle_ := 0, loss_ := "bag") -> String:
	return "%s %d %s %s %d%s" % [pvp_, newcomer_, _hash(motd_), _hash(title_), circle_, " " + loss_ if loss_ != "bag" else ""]


static func _hash(words: String) -> String:
	return words.sha256_text().left(16) if words != "" else "-"


## What of `now` (stamp) is new to a player whom the card last showed `seen` ("" never): [the rules, the message]; no
## message at all is no news, nor is another name.
static func news(seen: String, now: String) -> Array[bool]:
	var before := seen.split(" ")
	var after := now.split(" ")
	if before.size() < 4:
		return [true, after[2] != "-"]
	# A card of a version of before told nothing of the circle.
	var circle_then := before[4] if before.size() > 4 else "0"
	return [before[0] != after[0] or before[1] != after[1] or circle_then != after[4] or before.slice(5) != after.slice(5),
		before[2] != after[2] and after[2] != "-"]


# --- Its layout ------------------------------------------------------------------


func lay_out() -> void:
	_clear()
	_seen = _state()
	if whole == null:
		_build()
	# The top of the hotbar.
	var bar := size.y
	for c: Control in [hud.hotbar, hud._bag_meter] if hud != null else []:
		if c.is_visible_in_tree():
			bar = minf(bar, rect_of(c).position.y - DARK_ROOM)
	var k := 1.0
	var tall := 0.0
	for try: float in _tries():
		k = try
		for bottom: float in [bar, size.y]:
			var room := (Vector2(size.x, bottom) - 2.0 * Vector2(MARGIN, MARGIN)) / k
			for columns: int in [1, 2] if _parts.get_child_count() > 1 else [1]:
				var pad := Kit.SHEET_PAD.x + Kit.SHEET_PAD.z + GAP * (columns - 1)
				var wide := minf(COLUMN, floorf((room.x - pad) / columns))
				if columns > 1 and wide < LEAST_COLUMN:
					continue
				_widen(columns, wide)
				tall = whole.get_combined_minimum_size().y
				if tall <= room.y:
					_put(k, bottom)
					return
	# A window lower than any phone: as small as it takes.
	_put(k * (size.y - 2.0 * MARGIN) / tall, size.y)


## The scales it is drawn at, the first tried first.
func _tries() -> Array[float]:
	var out: Array[float] = []
	for some: Array in scales(hud.touch_px(1.0) if hud != null else 1.0):
		if hud != null and not hud.touch:
			for k: float in some:
				out.append(2.0 * k)
		out.append_array(some)
	return out


## Gives the words `columns` columns `wide` each.
func _widen(columns: int, wide: float) -> void:
	_parts.vertical = columns == 1
	_set_width(_name, columns * wide + (columns - 1) * GAP)
	for w: Array in _wrapped:
		_set_width(w[0], wide - w[1])


static func _set_width(l: Label, wide: float) -> void:
	l.custom_minimum_size.x = wide
	# A wrapped label tells its height at the width it has.
	l.size.x = wide
	l.update_minimum_size()


## Puts it in the middle of the screen at scale `k`, or higher, no lower than `bottom`.
func _put(k: float, bottom: float) -> void:
	whole.scale = Vector2(k, k)
	whole.size = whole.get_combined_minimum_size()
	var at := (size - whole.size * k) * 0.5
	at.y = minf(at.y, bottom - MARGIN - whole.size.y * k)
	whole.position = at.floor()


# --- What it says ----------------------------------------------------------------


func _build() -> void:
	var page := Kit.column(GAP)
	_name = _words(title, UiStyle.DARK_INK, true)
	_name.add_theme_font_size_override("font_size", UiStyle.FONT_SIZE_BIG)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(_name)
	_parts = BoxContainer.new()
	_parts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_parts.add_theme_constant_override("separation", GAP)
	page.add_child(_parts)
	if motd != "":
		_parts.add_child(_message())
	if rules:
		var rows := Kit.column(RULE_GAP)
		rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for t: Array in Words.rules(pvp, newcomer, mine, Character.SACK_SAFE, circle, loss):
			rows.add_child(_rule(t))
		_parts.add_child(rows)
	whole = Kit.column(OK_GAP)
	whole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	whole.z_index = SAID_Z
	whole.add_child(Kit.sheet(page))
	whole.add_child(Kit.accent_button("[got_it]", close))
	add_child(whole)


## The host's words on a darker band of the paper, over them whose they are.
func _message() -> Control:
	var rows := Kit.column(6)
	var by := Words.row(5)
	by.add_child(Kit.picture(UiStyle.outlined(UiStyle.icon("chat"))))
	by.add_child(Words.word("[the_hosts_new_message]" if fresh else "[the_hosts_message]", UiStyle.PAPER_FADED))
	rows.add_child(by)
	var said := _words(motd, UiStyle.DARK_INK, true)
	_wrapped.append([said, BAND_PAD.x + BAND_PAD.z])
	rows.add_child(said)
	var band := Kit.sheet(rows, BAND_PAD)
	band.add_theme_stylebox_override("panel", UiStyle.balloon(UiStyle.PAPER_BAND, UiStyle.PAPER_BAND, BAND_PAD))
	return band


## A rule of ServerWords.rules: its picture, the heading and the line under it.
func _rule(t: Array) -> Control:
	var r := Words.row(int(ICON_GAP))
	var p := Kit.picture(UiStyle.outlined(UiStyle.icon(t[0])))
	p.custom_minimum_size = Vector2(ICON, UiStyle.FONT_SIZE + 2)
	p.modulate.a = t[4]
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	r.add_child(p)
	var both := Kit.column(3)
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l: Label in [_words(t[1], t[3]), _words(t[2], UiStyle.PAPER_FADED)]:
		_wrapped.append([l, ICON + ICON_GAP])
		both.add_child(l)
	r.add_child(both)
	return r


## Wrapped words `text` on the paper; `own`: the host's, not a text of the game's.
static func _words(text: String, color: Color, own := false) -> Label:
	var l := Kit.note(text, 1.0, color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_constant_override("line_spacing", 3)
	if own:
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l
