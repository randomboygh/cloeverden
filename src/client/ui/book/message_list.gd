extends HBoxContainer
## The knowledge book's tab «Notices»: what was told on the screen (MessageLog), the last on top, under a strip for each
## day of the world. A row is a picture, the message's words whole and, under them, when it was told and how many times.
## One that names a page the book holds (a thing, an animal, a plant, a skill, a card, an article) has its picture and
## leads to it, with the arrow «>» (`picked`); one that names several (what a job brought, the recipes a find opened)
## leads to a page of its own with a row for each (KnowledgeBook._message_card). At the left the column of kinds
## (IconTabs), over the rows the search every list of the book has (PullSearch). `book` is the KnowledgeBook.
##
## The rows stand by hand in one Control, each as high as its words. They are measured (`_lay_on`) and made (`_show_rows`)
## only as they come near the view: a full log measured whole took a tenth of a second on a PC, near a second in a phone's
## browser. What is told while the list is open comes in on top; scrolled down, the rows in the view stay where they
## are (`_renew`).

const Kit := preload("res://src/client/ui/kit/kit.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const MessageLog := preload("res://src/client/game/message_log.gd")
const PullSearch := preload("res://src/client/ui/kit/pull_search.gd")
const ScrollKeep := preload("res://src/client/ui/kit/scroll_keep.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const IconTabs := preload("res://src/client/ui/kit/icon_tabs.gd")

## A row was tapped: the page of `what` `id` (KnowledgeBook.go_card).
signal picked(what: String, id: String)

## The kinds of the column after «All» (""): what is new to the character (a level, a card's part, an article, a
## recipe); what came into the bag; what the server told its host; the rest.
const TABS := ["new", "got", "server", "rest"]
const TAB_NAMES := {"": "[all]", "got": "[notices_got]", "new": "[notices_new]", "server": "[notices_server]",
	"rest": "[notices_rest]"}
const TAB_ICONS := {"": "all", "got": "take", "new": "star", "server": "server", "rest": "chat"}
const TAB_OF := {MessageLog.GOT: "got", MessageLog.LEVEL: "new", MessageLog.CARD: "new", MessageLog.ARTICLE: "new",
	MessageLog.RECIPES: "new", MessageLog.SERVER: "server", MessageLog.SAID: "rest"}
## The pictures of the messages that name no page, by the message's key: an icon of the interface or a state of the
## body. One that is not here has its kind's, or SPEECH, faded.
const PICTURES := {
	"[the_bag_is_full]": "backpack", "[the_bag_is_full_the]": "backpack", "[the_bag_is_heavy_things]": "weight",
	"[overload_of_kg]": "weight", "[no_strength_you_need_to]": "bolt", "[not_thirsty]": "water", "[too_far]": "walk_to",
	"[cant_get_there]": "walk_to", "[walk_arrived]": "flag", "[walk_arrived_here]": "flag", "[place_discovered]": "map_place",
	"[spring_has_come]": "act_plant", "[summer_has_come]": "sun", "[autumn_has_come]": "farm_reap",
	"[winter_has_come]": "snow", "[frost_soon_reap]": "snow", "[the_water_is_frozen]": "snow",
	"[the_ice_cracks_underfoot]": "snow", "[the_trade_is_done]": "gift", "[you_are_alive_again]": "heart",
	"[map_added_by]": "map_place", "[mod_data_reloaded]": "ready_tick"}
const KIND_PICTURES := {MessageLog.CARD: "card_any", MessageLog.SERVER: "server", MessageLog.LEVEL: "star"}
const SPEECH := "chat"
const FADED := 0.6
## The words of a level stand out, and those of the server.
const INKS := {MessageLog.LEVEL: UiStyle.ACCENT, MessageLog.SERVER: UiStyle.COLD}
## The square of a row's picture, the room beside it, that of the arrow, and how far the rows and the days stand apart.
const SLOT := 32
const GAP := 6
const LEAD := 20
const ROW_GAP := 8
const DAY_GAP := 6
## A line of words with the room under it, and that room.
const LINE := 12
const LINE_GAP := LINE - UiStyle.FONT_SIZE

var log: MessageLog
var book
var list: ScrollContainer
## The kind chosen in the column, "" for all.
var shown_kind := ""
var _kinds := IconTabs.new()
var _search: PullSearch
var _column := Control.new()
var _empty: Label
## The entries as they were when the list was laid out, and how many of them, from the last told, are not looked through yet.
var _told: Array = []
var _left := 0
## What stands in the column, from its top, as far as it is laid out: [y, height, entry (null: a day's strip), the strip];
## where it ends, and its last day.
var _laid: Array = []
var _end := 0.0
var _day := 0
## The rows made, by their entries' numbers, and the numbers of those near the view.
var _rows := {}
var _near := {}
## By an entry's number: how high its row stands in the room of now, and what the search looks through.
var _talls := {}
var _hays := {}
var _room := 0.0
var _tall := 120.0
## Something was told since the rows were laid out, and the day they were laid out on.
var _due := true
var _today := -1


func _init(l: MessageLog, b) -> void:
	log = l
	book = b
	add_theme_constant_override("separation", 4)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kinds.inked = true
	_kinds.picked.connect(show_kind)
	add_child(_kinds)
	_column.mouse_filter = Control.MOUSE_FILTER_PASS
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list = Kit.scroll(_column, false)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(list)
	_search = PullSearch.new(DragScroll.of(list))
	_search.changed.connect(_from_top)
	_search.mount()
	_empty = Kit.caption("")
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Kit.text_room(_empty)
	_column.add_child(_empty)
	list.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _show_rows())
	list.resized.connect(_on_resized)
	log.told.connect(_on_told)
	visibility_changed.connect(_renew)
	_show_kinds()


## The kinds' column as tall as the list of height `tall` leaves it.
func fit_height(tall: float) -> void:
	_tall = tall
	_kinds.fit_height(tall, TABS.size() + 1, true)


## The list as a new one shows it: every kind, no words searched for, from the top.
func start() -> void:
	_search.put_away(true)
	shown_kind = ""
	list.scroll_vertical = 0
	_due = true
	_renew()


## Only the messages of kind `k` (TABS, "" for all), from the top.
func show_kind(k: String) -> void:
	shown_kind = k
	_from_top()


## Where the topmost message that leads somewhere leads to ([what, id]), [] for none: what stands beside the list (a
## collectible card does not: it shows in the album alone).
func first() -> Array:
	for i in range(log.list.size() - 1, -1, -1):
		var e := log.list[i]
		var to := leads_to(e) if shown_kind == "" or TAB_OF[e.kind] == shown_kind else []
		if not to.is_empty() and to[0] != "card":
			return to
	return []


## The entry of number `no`, {} once it is gone.
func entry(no: int) -> Dictionary:
	for e: Dictionary in log.list:
		if e.no == no:
			return e
	return {}


## The pages entry `e` names that the book holds, [what, id] each: those who told it said, else found by the titles
## among its words.
func pages_of(e: Dictionary) -> Array:
	if not e.pages.is_empty():
		return e.pages.filter(func(p: Array) -> bool: return book.holds(p[0], p[1]))
	var out := []
	var pages: Dictionary = book.pages()
	for title: Variant in e.got.keys() if e.kind == MessageLog.GOT else MessageLog.parts_of(e.text).slice(1):
		if title is String and pages.has(title) and not pages[title] in out:
			out.append(pages[title])
	return out


## Where a tap on entry `e` leads, [what, id]: the page it names; of several, the entry's own; [] for nowhere.
func leads_to(e: Dictionary) -> Array:
	var pages := pages_of(e)
	if pages.size() > 1 and e.kind in [MessageLog.GOT, MessageLog.RECIPES]:
		return ["message", str(e.no)]
	return pages[0] if not pages.is_empty() else []


## The words of entry `e`: a pickup's things in one line.
static func words_of(e: Dictionary) -> String:
	if e.kind != MessageLog.GOT:
		return Lang.t(e.text)
	var out: PackedStringArray = []
	for title: String in e.got:
		# The count and its thing stand on one line.
		out.append("+%d\u00a0%s" % [e.got[title], Lang.t(title)])
	return ", ".join(out)


## When entry `e` was told, by the world's clock.
static func time_of(e: Dictionary) -> String:
	var minutes := floori(fposmod(e.at, 1.0) * 1440.0 + 0.01)
	return Measure.clock(minutes / 60, minutes % 60)


## Day `day` of the world by name, `today` being the one that goes on.
static func day_of(day: int, today: int) -> String:
	if day == today:
		return Lang.f("[notices_today]", [day])
	if day == today - 1:
		return Lang.f("[notices_yesterday]", [day])
	return Lang.capital(Lang.f("[day_n4]", [day]))


# --- The rows --------------------------------------------------------------------------------------

func _from_top() -> void:
	list.scroll_vertical = 0
	_lay()


func _on_resized() -> void:
	if _text_room() == _room:
		_show_rows()
		return
	_talls.clear()
	for no: int in _rows:
		_rows[no].queue_free()
	_rows.clear()
	_lay()


## Entry `e` was told, or more of it is known: its row is made anew.
func _on_told(e: Dictionary) -> void:
	if _rows.has(e.no):
		_rows[e.no].queue_free()
		_rows.erase(e.no)
	_talls.erase(e.no)
	_hays.erase(e.no)
	_due = true
	_renew.call_deferred()


## Lays the rows out anew when something was told since or the day is over; scrolled down, those in the view keep their
## places.
func _renew() -> void:
	if not is_visible_in_tree() or not _due and floori(log.now()) == _today:
		return
	_due = false
	var at := list.scroll_vertical
	var kept := {}
	var off := 0.0
	for l: Array in _laid if at > 0 else []:
		if l[2] != null and l[0] + l[1] > at and _rows.has(l[2].no):
			kept = l[2]
			off = at - l[0]
			break
	_lay()
	var top := _top_of(kept)
	if top >= 0.0:
		_lay_on(top + 2.0 * _view())
		ScrollKeep.put(list, roundi(top + off))


## Lays the list out anew: the messages of the kind chosen, or those that hold the words searched for, the days' strips
## over them.
func _lay() -> void:
	_room = _text_room()
	if _room <= 0.0:
		return
	_show_kinds()
	for l: Array in _laid:
		if l[3] != null:
			l[3].queue_free()
	_laid = []
	_end = 0.0
	_told = log.list.duplicate()
	_left = _told.size()
	_today = floori(log.now())
	var here := {}
	for e: Dictionary in _told:
		here[e.no] = true
	for no: int in _rows.keys():
		if here.has(no):
			_rows[no].visible = false
		else:
			_rows[no].queue_free()
			_rows.erase(no)
	_near = {}
	_empty.text = "[nothing_found]" if _search.words() != "" else "[nothing_here_yet]"
	_place(_empty, 0.0, SLOT)
	_show_rows()


## Lays out more of the messages, till they reach down past `to` or there are no more. Those left are taken to stand as
## high as the rest, for the list's bar.
func _lay_on(to: float) -> void:
	var find := _search.words()
	while _left > 0 and _end <= to:
		_left -= 1
		var e: Dictionary = _told[_left]
		if not _hay(e).contains(find) if find != "" else shown_kind != "" and TAB_OF[e.kind] != shown_kind:
			continue
		if _laid.is_empty() or floori(e.at) != _day:
			_day = floori(e.at)
			var strip := Kit.section("sun", "", day_of(_day, _today))
			_column.add_child(strip)
			_place(strip, _end, Kit.SECTION_H)
			_laid.append([_end, float(Kit.SECTION_H), null, strip])
			_end += Kit.SECTION_H + DAY_GAP
		var tall := _tall_of(e)
		_laid.append([_end, tall, e, null])
		_end += tall + ROW_GAP
	_empty.visible = _laid.is_empty()
	var whole := _end * _told.size() / (_told.size() - _left) if _left < _told.size() else _end
	_column.custom_minimum_size.y = maxf(whole - ROW_GAP, SLOT)


## Where the row of entry `e` stands, laid out as far as it; -1 where there is none.
func _top_of(e: Dictionary) -> float:
	var i := 0
	while not e.is_empty() and (i < _laid.size() or _left > 0):
		if i == _laid.size():
			_lay_on(_end)
		elif _laid[i][2] != null and _laid[i][2].no == e.no:
			return _laid[i][0]
		else:
			i += 1
	return -1.0


## How high the view is.
func _view() -> float:
	return maxf(list.size.y, _tall)


## The column of kinds: «All» and those told of, none for a single one; words searched for look through every kind.
func _show_kinds() -> void:
	var have := {}
	for e: Dictionary in log.list:
		have[TAB_OF[e.kind]] = true
	var keys := [""] + TABS.filter(func(k: String) -> bool: return have.has(k))
	var icons := {}
	for k: String in keys:
		icons[k] = UiStyle.icon(TAB_ICONS[k])
	if not shown_kind in keys or _search.words() != "":
		shown_kind = ""
	_kinds.visible = keys.size() > 2
	_kinds.set_tabs(keys, icons, TAB_NAMES)
	_kinds.select(shown_kind)


## What the search looks through for entry `e`: its words, and the names in them in English and by their keys too.
func _hay(e: Dictionary) -> String:
	if not _hays.has(e.no):
		var out := (words_of(e) + "\n" + Lang.t(e.sub)).to_lower()
		for title: Variant in e.got.keys() if e.kind == MessageLog.GOT else MessageLog.parts_of(e.text):
			if title is String and Lang.is_key(title):
				out += "\n" + PullSearch.haystack(title)
		_hays[e.no] = out
	return _hays[e.no]


## How wide a row's words are: as wide as the list's bar leaves them (UiStyle.bar_room), shown or not, so that the rows
## measured stay as they are when it comes.
func _text_room() -> float:
	return list.size.x - UiStyle.BAR_GAP - 2.0 * list.get_v_scroll_bar().get_combined_minimum_size().x - SLOT - GAP - LEAD


## How high the row of entry `e` stands: its picture, or its words and the line under them.
func _tall_of(e: Dictionary) -> float:
	if not _talls.has(e.no):
		var lines := UiStyle.text_lines(words_of(e), _room) + (UiStyle.text_lines(e.sub, _room) if e.sub != "" else 0) + 1
		_talls[e.no] = maxf(SLOT, lines * LINE - LINE_GAP)
	return _talls[e.no]


## Control `c` stretched across the column from `y`, `tall` high.
static func _place(c: Control, y: float, tall: float) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_WIDE)
	c.offset_left = 0
	c.offset_right = 0
	c.offset_top = y
	c.offset_bottom = y + tall


## Shows the rows within half a screen of the view, made the first time they come near, and hides the rest.
func _show_rows() -> void:
	var top := list.scroll_vertical - 0.5 * _view()
	var bottom := list.scroll_vertical + 1.5 * _view()
	_lay_on(bottom)
	var near := {}
	for l: Array in _laid:
		if l[0] > bottom:
			break
		if l[2] == null or l[0] + l[1] < top:
			continue
		var no: int = l[2].no
		near[no] = true
		if not _near.has(no):
			if not _rows.has(no):
				_rows[no] = _row(l[2])
				_column.add_child(_rows[no])
			_place(_rows[no], l[0], l[1])
			_rows[no].visible = true
	for no: int in _near:
		if not near.has(no) and _rows.has(no):
			_rows[no].visible = false
	_near = near


## The row of entry `e`: its picture in a square, the words and the time beside it.
func _row(e: Dictionary) -> Button:
	var to := leads_to(e)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	var bare := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, bare)
	if to.is_empty():
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.disabled = true
	else:
		b.pressed.connect(func() -> void: picked.emit(to[0], to[1]))
		Kit.leads(b)
	var slot := PanelContainer.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_theme_stylebox_override("panel", UiStyle.slot())
	slot.size = Vector2(SLOT, SLOT)
	slot.add_child(_picture(e))
	b.add_child(slot)
	var column := Kit.column(LINE_GAP)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.anchor_bottom = 1.0
	column.offset_left = SLOT + GAP
	column.offset_right = SLOT + GAP + _room
	b.add_child(column)
	column.add_child(_words(words_of(e), INKS.get(e.kind, UiStyle.INK)))
	if e.sub != "":
		column.add_child(_words(Lang.t(e.sub), UiStyle.INK))
	# A pickup counts its things itself.
	var times: String = " · ×%d" % e.n if e.n > 1 and e.kind != MessageLog.GOT else ""
	column.add_child(_words(time_of(e) + times, Color(UiStyle.MUTED, 0.75)))
	return b


## Words of a message, put into the language already.
static func _words(text: String, color: Color) -> Label:
	var l := Kit.note(text, 0.0, color)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


## The picture of entry `e`: that of the first page it names, else the one of its message (PICTURES).
func _picture(e: Dictionary) -> TextureRect:
	var pic := TextureRect.new()
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pages := pages_of(e)
	if not pages.is_empty():
		pic.texture = book.page_picture(pages[0][0], pages[0][1])
		return pic
	var name: String = PICTURES.get(MessageLog.parts_of(e.text)[0], KIND_PICTURES.get(e.kind, SPEECH))
	if name == SPEECH:
		pic.modulate.a = FADED
	pic.texture = book.ui_picture(name)
	return pic
