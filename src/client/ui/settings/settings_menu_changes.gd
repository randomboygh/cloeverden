extends "res://src/client/ui/settings/settings_menu_debug.gd"
## The settings window's part (SettingsMenu) with the page «Что нового»: the weeks told shortly, all the changes, the
## build's version and its update.

const Protocol := preload("res://src/shared/net/protocol.gd")
## A newer build, the changes it brings and those new since the build run before (changes page).
const Updates := preload("res://src/client/net/updates.gd")
## The kinds of change in «Что нового» and their names (tools/build_info.py KINDS).
const CHANGE_KINDS := {
	"new": "[new_n2]", "better": "[improved]", "fix": "[fixed]", "fast": "[optimized]", "inside": "[core]",
}
## How many changes the changes page makes at once: the first ones when it opens, the
## next when it is scrolled near their end (the build holds 500, tools/build_info.py).
const CHANGES_STEP := 40
## The pages opened from another, whose «Назад» goes back to it.
const SUB_PAGES := ["changes", "analytics", "details", "privacy", "probe", "parts", "keys", "bench"]

## The section shown on each page with tabs (see PAGES); kept between openings.
## The week «Итоги недели» shows: 0 the newest, more the older (_add_weeks); the newest again as
## «Что нового» opens.
var week_at := 0
var _version: Label
var _throbber: Control
## The page «Что нового» shows and waits for the answer.
var _awaits := false
## Where «Назад» goes from the changes, freezes and report pages: a page, or "" to close.
var _back_to := "test"
## The changes of the changes page not made yet (see CHANGES_STEP), and the PR made last.
var _changes_left := []
var _changes_pr := -1
## The group of the change made last: "coming" (the newer build brings it), "new" (came since the
## build run before), "old"; a strip parts the groups when there is more than "old".
var _changes_group := ""
var _changes_group_strips := false
## «Обновить» on the changes page while a newer build is out (Updates.update).
var _update: Button
## The row of the pages' own buttons, hidden on one that has none.
var _buttons: HBoxContainer


## The version of this build and its recent changes, newest first:
## {"version", "commit", "date", "changes": [{"pr", "date", "text", "texts": {code: text}}]}.
static func build_info() -> Dictionary:
	var info := {"version": "dev", "commit": "", "date": "", "changes": []}
	info.merge(Protocol.build_info(), true)
	return info


## Whether the page shown was opened from another one of this window: the arrow «Назад» goes back to it.
func _leads_back() -> bool:
	return page in SUB_PAGES and _back_to != ""


## The row of the page's buttons, while any of them shows.
func _show_buttons() -> void:
	_buttons.visible = _buttons.get_children().any(func(b: Control) -> bool: return b.visible)


## One wrapped paragraph a change, as wide as the rows of the other pages: first what a newer
## build brings (Updates.coming), then what came since the build run before (Updates.is_new), then
## the rest, dimmed, each group under its strip.
func _add_changes(changes: Array) -> void:
	_changes_left = []
	for c: Dictionary in Updates.coming():
		_changes_left.append(c.merged({"group": "coming"}))
	for c: Dictionary in changes:
		_changes_left.append(c.merged({"group": "new" if Updates.is_new(c) else "old"}))
	if _changes_left.is_empty():
		list.add_child(_paragraph("[the_list_of_changes_appears]", UiStyle.MUTED))
		return
	_changes_pr = -1
	_changes_group_strips = _changes_left[0].group != "old"
	_changes_group = "" if _changes_group_strips else "old"
	_more_changes()


## «Итоги недели»: one week of `weeks` (newest first, tools/build_info.py) and of the newer build's
## (week_groups), the one `week_at` picks, under a row of its days between arrows to the older
## (left) and the newer (right) one. As in «Все изменения», a strip tells a week the update
## brings, one with changes since the build run before and, once either is there, the earlier
## ones, dimmed. Its text in the game's language (else English): the first line a headline,
## «@<icon> <title>» lines the strips of its parts (docs/WEEKLY_NEWS.md), «- » lines points of a
## list, the rest paragraphs.
func _add_weeks(weeks: Array) -> void:
	_changes_left = []
	weeks = week_groups(weeks, Updates.latest.get("weeks", []), Updates.merged_of(build_info()), Updates.before)
	if weeks.is_empty():
		list.add_child(_paragraph("[the_week_in_brief_appears]", UiStyle.MUTED))
		return
	week_at = clampi(week_at, 0, weeks.size() - 1)
	var w: Dictionary = weeks[week_at]
	# The earlier weeks dimmed only when there is something to tell them from.
	var strips := weeks.any(func(x: Dictionary) -> bool: return x.group != "old")
	var dim: bool = strips and w.group == "old"
	var bar := Kit.row(4)
	bar.custom_minimum_size.x = content_width()
	var older := Kit.icon_button("prev", "[older_week]", _turn_week.bind(1))
	older.disabled = week_at >= weeks.size() - 1
	bar.add_child(older)
	var days := Label.new()
	days.text = week_days(str(w.get("from", "")), str(w.get("to", "")))
	days.add_theme_color_override("font_color", UiStyle.MUTED if dim or (not strips and week_at > 0) else UiStyle.ACCENT)
	days.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	days.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	days.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(days)
	var newer := Kit.icon_button("next", "[newer_week]", _turn_week.bind(-1))
	newer.disabled = week_at == 0
	bar.add_child(newer)
	list.add_child(bar)
	if strips:
		list.add_child(_group_strip(w.group))
	var ink := UiStyle.MUTED if dim else UiStyle.INK
	var first := true
	for line: String in week_text(w).split("\n"):
		line = line.strip_edges()
		if line == "":
			continue
		if line.begins_with("@"):
			var cut := line.find(" ")
			var icon := line.substr(1, cut - 1) if cut > 0 else line.substr(1)
			var title := line.substr(cut + 1).strip_edges() if cut > 0 else ""
			list.add_child(Kit.section(icon if UiStyle.has_icon(icon) else "star", title, title))
		elif first or not line.begins_with("- "):
			list.add_child(_paragraph(line, ink))
		else:
			list.add_child(_point(line.substr(2), ink))
		first = false


## The weeks «Итоги недели» turns through, newest first, each with its "group" as a change's in
## «Все изменения»: "coming", a week only the newer build has (`latest`, the newer build's
## "weeks"); "new", a week of this build (`weeks`, merged `own`) ending after the build run before
## was merged (`before`, Updates.before); "old", the rest.
static func week_groups(weeks: Array, latest: Array, own: String, before: String) -> Array:
	var out := []
	var have := {}
	for w: Variant in weeks:
		if w is Dictionary:
			have[str(w.get("from", ""))] = true
	for w: Variant in latest:
		if w is Dictionary and not have.has(str(w.get("from", ""))):
			out.append(w.merged({"group": "coming"}))
	for w: Variant in weeks:
		if w is Dictionary:
			var fresh := before != "" and own != "" and str(w.get("to", "")) + "T23:59:59Z" > before
			out.append(w.merged({"group": "new" if fresh else "old"}))
	return out


## The arrows of «Итоги недели»: `by` weeks older (1) or newer (-1).
func _turn_week(by: int) -> void:
	week_at = maxi(0, week_at + by)
	_fill()


## The text of week `w` in the game's language, else English, else any.
static func week_text(w: Dictionary) -> String:
	var texts = w.get("texts", {})
	if not texts is Dictionary or texts.is_empty():
		return ""
	for code: String in [Lang.code, "en"]:
		if texts.has(code):
			return str(texts[code])
	return str(texts.values()[0])


## The days of a week as numbers, «14.12 – 20.12.2026», from its Monday and Sunday "YYYY-MM-DD".
static func week_days(from: String, to: String) -> String:
	var a := from.split("-")
	var b := to.split("-")
	if a.size() != 3 or b.size() != 3:
		return from + " – " + to
	return a[2] + "." + a[1] + " – " + b[2] + "." + b[1] + "." + b[0]


## A point of a list: a dot and its wrapped text beside it, as wide as the rows.
func _point(text: String, color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var dot := UiStyle.label("•", UiStyle.ACCENT)
	dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(dot)
	var l := UiStyle.label(text, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(content_width() - 6 - 8, 0)
	row.add_child(l)
	return row


## The strip over a group of changes (see _changes_group).
static func _group_strip(group: String) -> HBoxContainer:
	match group:
		"coming":
			var v := Lang.f("[update_to]", [Updates.latest.get("version", "")])
			return Kit.section("up", v, v)
		"new":
			var t := Lang.f("[new_since]", [Updates.before_version]) if Updates.before_version != "" \
					else Lang.t("[new_since_last_run]")
			return Kit.section("star", t, t)
	return Kit.section("clock", "[earlier]", "[earlier]")


## «Обновить»: the newer build (the web page reloads, the others download it).
func _update_game() -> void:
	Updates.update()
	_light_update()


## «Обновить», there while a newer build is out; while the browser takes that in, it says so, under a throbber.
func _light_update() -> void:
	_update.visible = page == "changes" and Updates.newer()
	_update.disabled = Updates.loading
	_update.text = "[loading]" if Updates.loading else "[update]"
	Kit.busy(_update, Updates.loading)
	_show_buttons()


## The build's line under the title; on «Что нового», while a newer build is asked for, that it is.
func _tell_version() -> void:
	_awaits = page == "changes" and Updates.asking()
	_throbber.visible = _awaits
	var info := build_info()
	_version.text = "[checking_for_updates]" if _awaits else Lang.f("[version]", [info.version, info.commit, info.date])


## The text of a change in the game's language, else English, else the one `text` holds (Russian
## in the lines written first; PRs give "What's new (xx)" lines per language, tools/build_info.py).
static func change_text(c: Dictionary) -> String:
	var texts = c.get("texts", {})
	if texts is Dictionary:
		for code: String in [Lang.code, "en"]:
			if texts.has(code):
				return str(texts[code])
	return str(c.get("text", ""))


## The next CHANGES_STEP changes at the end of the changes page.
func _more_changes() -> void:
	for c: Dictionary in _changes_left.slice(0, CHANGES_STEP):
		if c.group != _changes_group:
			_changes_group = c.group
			_changes_pr = -1
			list.add_child(_group_strip(c.group))
		if int(c.pr) != _changes_pr:
			_changes_pr = int(c.pr)
			list.add_child(_paragraph("#%d · %s" % [_changes_pr, merged_at(c)], UiStyle.ACCENT))
		# The old ones dimmed only when there is something to tell them from.
		var dim: bool = c.group == "old" and _changes_group_strips
		list.add_child(_change_line(str(c.get("kind", "new")), change_text(c), UiStyle.MUTED if dim else UiStyle.INK,
				content_width()))
	_changes_left = _changes_left.slice(CHANGES_STEP)


## Scrolled within a screen of the end of the changes made: the next ones.
func _on_scrolled(value: float) -> void:
	if page != "changes" or sections.changes != "all" or _changes_left.is_empty():
		return
	var bar := scroll.get_v_scroll_bar()
	if value + bar.page >= bar.max_value - scroll.size.y:
		_more_changes()


## When change `c` was merged, in this device's time: "2026-10-23 18:32"; only the date
## for a build from before the time was kept.
static func merged_at(c: Dictionary) -> String:
	var utc := str(c.get("merged", ""))
	if utc == "":
		return str(c.get("date", ""))
	var bias: int = Time.get_time_zone_from_system().get("bias", 0)
	if OS.has_feature("web"):
		# The browser knows the player's time zone surely.
		bias = int(JavaScriptBridge.eval("-new Date().getTimezoneOffset()", true))
	var t := Time.get_unix_time_from_datetime_string(utc.trim_suffix("Z")) + bias * 60
	return Time.get_datetime_string_from_unix_time(t, true).left(16)


## A line of «Что нового» with the icon of its kind (CHANGE_KINDS) in front; `width` 0
## keeps it to its text.
func _change_line(kind: String, text: String, color: Color, width: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var icon := TextureRect.new()
	icon.texture = UiStyle.icon("change_" + (kind if CHANGE_KINDS.has(kind) else "new"))
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icon.custom_minimum_size = Vector2(8, UiStyle.FONT_SIZE)
	row.add_child(icon)
	var l := UiStyle.label(text, color)
	if width > 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(width - 8 - 6, 0)
	row.add_child(l)
	return row
