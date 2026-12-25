extends HBoxContainer
## The knowledge book's tab «Notices»: what was told on the screen (MessageLog), the last on top, under a strip for each
## day of the world. A row is a picture, the message's words whole and, under them, when it was told and how many times.
## One that names a page the book holds (a thing, an animal, a plant, a skill, a card, an article) has its picture and
## leads to it, with the arrow «>» (`picked`); one that names several (what a job brought, the recipes a find opened)
## leads to a page of its own with a row for each (KnowledgeBook._message_card). At the left the column of kinds
## (IconTabs), over the rows the search every list of the book has (PullSearch). `book` is the KnowledgeBook.
##
## The rows stand by hand in one Control, each as high as its words, and are made only as they come near the view
## (`_show_rows`), as in the book's lists. What is told while the list is open comes in on top; scrolled down, the rows
## in the view stay where they are (`_renew`).

const Kit := preload("res://src/client/ui/kit/kit.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const MessageLog := preload("res://src/client/game/message_log.gd")
const PullSearch := preload("res://src/client/ui/kit/pull_search.gd")
const ScrollKeep := preload("res://src/client/ui/kit/scroll_keep.gd")
const DragScroll := preload("res://src/client/ui/drag_scroll.gd")
const IconTabs := preload("res://src/client/ui/icon_tabs.gd")

signal picked(what: String, id: String)

## The look, while it is being picked.
static var look := "feed"
static var with_kinds := true

## The kinds of the column after «All» (""): what came into the bag; what is new to the character (a level, a card's
## part, an article, a recipe); what the server told its host; the rest.
const TABS := ["got", "new", "server", "rest"]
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
const SPEECH := "chat"
const FADED := 0.6
## The square of a row's picture, the room beside it, that of the arrow, and how far the rows stand apart.
const SLOT := 32
const GAP := 6
const LEAD := 20
const ROW_GAP := 8
## A line of words with the room under it.
const LINE := 12

var log: MessageLog
var book
var list: ScrollContainer
## The kind chosen in the column, "" for all.
var shown_kind := ""
var _kinds := IconTabs.new()
var _search: PullSearch
var _column := Control.new()
var _empty: Label
## What stands in the column, from its top: [y, height, entry (null: a day's strip), the strip].
var _laid: Array = []
## Entry's number -> its row, made when it first came near; those near now.
var _rows := {}
var _near := {}
## How many lines each text takes in the room of now.
var _lines := {}
var _room := 0.0
var _tall := 120.0
## Something was told since the rows were laid out.
var _due := true


func _init(l: MessageLog, b) -> void:
	log = l
	book = b
	add_theme_constant_override("separation", 4)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kinds.inked = true
	_kinds.picked.connect(show_kind)
	_kinds.visible = with_kinds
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
	list.resized.connect(_show_rows)
	_column.resized.connect(_on_resized)
	log.changed.connect(_on_told)
	visibility_changed.connect(_renew)


## The kinds' column as tall as the list of height `tall` leaves it.
func fit_height(tall: float) -> void:
	_tall = tall
	_kinds.fit_height(tall, TABS.size() + 1, true)


## The page the topmost row that leads somewhere leads to ([what, id]), [] for none.
func first() -> Array:
	for i in range(log.list.size() - 1, -1, -1):
		var to := _leads_to(log.list[i])
		if not to.is_empty() and (shown_kind == "" or TAB_OF[log.list[i].kind] == shown_kind):
			return to
	return []


## Only the messages of kind `k` (TABS, "" for all), from the top.
func show_kind(k: String) -> void:
	shown_kind = k
	_from_top()


## Entry number `no`, {} once it is gone.
func entry(no: int) -> Dictionary:
	for e: Dictionary in log.list:
		if e.no == no:
			return e
	return {}


## The pages entry `e` names that the book holds, [what, id] each: those who told it said, else found by the titles
## among its words.
func pages_of(e: Dictionary) -> Array:
	var out := []
	for p: Array in e.pages:
		if book.holds(p[0], p[1]):
			out.append(p)
	if not e.pages.is_empty():
		return out
	var pages: Dictionary = book.pages()
	for title: Variant in e.got.keys() if e.kind == MessageLog.GOT else MessageLog.parts_of(e.text).slice(1):
		if title is String and pages.has(title) and not pages[title] in out:
			out.append(pages[title])
	return out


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
	return "%02d:%02d" % [minutes / 60, minutes % 60]


## Day `day` of the world by name, `today` being the one that goes.
static func day_of(day: int, today: int) -> String:
	if day == today:
		return Lang.f("[notices_today]", [day])
	if day == today - 1:
		return Lang.f("[notices_yesterday]", [day])
	return Lang.capital(Lang.f("[day_n4]", [day]))


## Where a tap on entry `e` leads, [what, id]: the page it names; of several, the entry's own; [] for nowhere.
func _leads_to(e: Dictionary) -> Array:
	var pages := pages_of(e)
	if pages.size() > 1 and e.kind in [MessageLog.GOT, MessageLog.RECIPES]:
		return ["message", str(e.no)]
	return pages[0] if not pages.is_empty() else []


# --- The rows ----------------------------------------------------------------------

func _from_top() -> void:
	_lay()
	list.scroll_vertical = 0


func _on_resized() -> void:
	if _text_room() != _room:
		_lines.clear()
		for no: int in _rows:
			_rows[no].queue_free()
		_rows.clear()
		_lay()


func _on_told() -> void:
	_due = true
	_renew.call_deferred()


## Lays the rows out anew if something was told since; scrolled down, those in the view keep their places.
func _renew() -> void:
	if not _due or not is_visible_in_tree():
		return
	_due = false
	# Only the last one can have changed (MessageLog.tell); the rest may be gone, or read just now.
	var last: int = log.list[-1].no if not log.list.is_empty() else -1
	var here := {}
	for e: Dictionary in log.list:
		here[e.no] = true
	for no: int in _rows.keys():
		if not here.has(no) or no == last:
			_rows[no].queue_free()
			_rows.erase(no)
	var at := list.scroll_vertical
	var top := []
	for l: Array in _laid if at > 0 else []:
		if l[0] + l[1] > at and l[2] != null and here.has(l[2].no) and l[2].no != last:
			top = [l[2].no, at - l[0]]
			break
	_lay()
	if not top.is_empty():
		for l: Array in _laid:
			if l[2] != null and l[2].no == top[0]:
				ScrollKeep.put(list, roundi(l[0] + top[1]))


## Places the messages of the kind chosen, or those that hold the words searched for, and the days' strips over them.
func _lay() -> void:
	_room = _text_room()
	if _room <= 0.0:
		return
	_show_kinds()
	for l: Array in _laid:
		if l[3] != null:
			l[3].queue_free()
	for no: int in _near:
		if _rows.has(no):
			_rows[no].visible = false
	_near = {}
	_laid = []
	var find := _search.words()
	var y := 0.0
	var day := -1
	var today := floori(log.now())
	for i in range(log.list.size() - 1, -1, -1):
		var e := log.list[i]
		if not _hay(e).contains(find) if find != "" else shown_kind != "" and TAB_OF[e.kind] != shown_kind:
			continue
		if floori(e.at) != day:
			day = floori(e.at)
			var strip := Kit.section("sun", "", day_of(day, today))
			_column.add_child(strip)
			_place(strip, y, Kit.SECTION_H)
			_laid.append([y, float(Kit.SECTION_H), null, strip])
			y += Kit.SECTION_H + ROW_GAP - 2
		var tall := _tall_of(e)
		_laid.append([y, tall, e, null])
		y += tall + (ROW_GAP if look == "feed" else 4)
	_empty.visible = _laid.is_empty()
	_empty.text = "[nothing_found]" if find != "" else "[nothing_here_yet]"
	_place(_empty, 0.0, SLOT)
	_column.custom_minimum_size.y = maxf(y - ROW_GAP, SLOT)
	_show_rows()


## The column of kinds: «All» and those told of; words searched for look through every kind.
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
	_kinds.set_tabs(keys, icons, TAB_NAMES)
	_kinds.select(shown_kind)


## What the search looks through for entry `e`: its words, and the names in them in English and by their keys too.
func _hay(e: Dictionary) -> String:
	var out := (words_of(e) + "\n" + Lang.t(e.sub)).to_lower()
	for title: Variant in e.got.keys() if e.kind == MessageLog.GOT else MessageLog.parts_of(e.text):
		if title is String and Lang.is_key(title):
			out += "\n" + PullSearch.haystack(title)
	return out


func _pad() -> float:
	return {"feed": 0.0, "rows": 7.0, "panels": 8.0}[look]


func _side() -> float:
	return {"feed": 0.0, "rows": 6.0, "panels": 8.0}[look]


## How wide a row's words are.
func _text_room() -> float:
	return _column.size.x - SLOT - GAP - LEAD - 2.0 * _side()


## How high the row of entry `e` stands: its picture, or its words and the line under them.
func _tall_of(e: Dictionary) -> float:
	var lines := _lines_of(words_of(e)) + (_lines_of(e.sub) if e.sub != "" else 0) + 1
	return maxf(SLOT, lines * LINE - 4.0) + 2.0 * _pad()


func _lines_of(text: String) -> int:
	if not _lines.has(text):
		_lines[text] = UiStyle.text_lines(text, _room)
	return _lines[text]


## Control `c` stretched across the column from `y`, `tall` high.
static func _place(c: Control, y: float, tall: float) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_WIDE)
	c.offset_left = 0
	c.offset_right = 0
	c.offset_top = y
	c.offset_bottom = y + tall


## Shows the rows within half a screen of the view, made the first time they come near, and hides the rest.
func _show_rows() -> void:
	var seen := maxf(list.size.y, _tall)
	var top := list.scroll_vertical - 0.5 * seen
	var bottom := list.scroll_vertical + 1.5 * seen
	var near := {}
	for l: Array in _laid:
		if l[0] > bottom:
			break
		if l[2] == null or l[0] + l[1] < top:
			continue
		var no: int = l[2].no
		near[no] = l[0]
		if _near.get(no, -1.0) != l[0]:
			if not _rows.has(no):
				_rows[no] = _row(l[2], l[1])
				_column.add_child(_rows[no])
			_place(_rows[no], l[0], l[1])
			_rows[no].visible = true
	for no: int in _near:
		if not near.has(no) and _rows.has(no):
			_rows[no].visible = false
	_near = near


## The row of entry `e`, `tall` high.
func _row(e: Dictionary, tall: float) -> Button:
	var to := _leads_to(e)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		if look == "feed":
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		elif look == "panels" or to.is_empty():
			b.add_theme_stylebox_override(state, UiStyle.panel() if look == "panels" else UiStyle.frame())
	if look == "panels":
		b.self_modulate = {MessageLog.LEVEL: Color(1.0, 0.86, 0.55), MessageLog.SERVER: Color(0.72, 0.86, 1.0)}.get(e.kind, Color.WHITE)
	if not to.is_empty():
		b.pressed.connect(func() -> void: picked.emit(to[0], to[1]))
		Kit.leads(b)
	else:
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.disabled = look != "panels"
	var slot := PanelContainer.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_theme_stylebox_override("panel", (UiStyle.slot() if look == "feed" else StyleBoxEmpty.new()) as StyleBox)
	slot.position = Vector2(_side(), floorf((tall - SLOT) * 0.5) if look != "feed" else 0.0)
	slot.size = Vector2(SLOT, SLOT)
	slot.add_child(_picture(e))
	b.add_child(slot)
	var column := Kit.column(LINE - UiStyle.FONT_SIZE)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.position = Vector2(_side() + SLOT + GAP, _pad())
	column.size = Vector2(_room, tall - 2.0 * _pad())
	b.add_child(column)
	column.add_child(_words(words_of(e), {MessageLog.LEVEL: UiStyle.ACCENT, MessageLog.SERVER: UiStyle.COLD}.get(e.kind, UiStyle.INK)))
	if e.sub != "":
		column.add_child(_words(Lang.t(e.sub), UiStyle.INK))
	var told := time_of(e)
	if e.n > 1 and e.kind != MessageLog.GOT:
		told += " · ×%d" % e.n
	column.add_child(_words(told, Color(UiStyle.MUTED, 0.75)))
	return b


## Words of a message, put into the language already.
static func _words(text: String, color: Color) -> Label:
	var l := Kit.note(text, 0.0, color)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


## The picture of entry `e`: that of the first page it names, else the one of its message (PICTURES).
func _picture(e: Dictionary) -> TextureRect:
	var pages := pages_of(e)
	var pic := TextureRect.new()
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not pages.is_empty():
		pic.texture = book.page_picture(pages[0][0], pages[0][1])
		return pic
	var name: String = PICTURES.get(MessageLog.parts_of(e.text)[0], "")
	if name == "":
		name = {MessageLog.CARD: "card_any", MessageLog.SERVER: "server", MessageLog.LEVEL: "star"}.get(e.kind, SPEECH)
		pic.modulate.a = FADED if name == SPEECH else 1.0
	pic.texture = book.ui_picture(name)
	return pic
