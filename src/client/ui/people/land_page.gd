extends ScrollContainer
## The tab «Земля» of the inventory window (InventoryWindow), shown while the player
## stands on land claimed (Land.here; the user's asks 2026-11-02), or opened from the card of its post (`asked`). On their own land:
## whether it is their home and how long it is guarded without its owners, the posts and the squares held out of
## those they may hold, and what makes it a home, the player's bed (`_state`; decision 245);
## what they let their team and the others do on all of it, a row for each of
## Territory.ACTIONS with «можно» / «нельзя» for each, lit in the land's colour
## (Land.set_rights, a tap turns one over at once), and at the bottom the colour of
## their land (UiStyle.LAND_COLORS: the borders on the ground and the maps, these
## buttons); «Забрать столб» is a button in the window's head by the cross
## (`head_buttons`, as a chest's or a station's). On their team's land the same rights,
## shown only; on another's, its name and what the player may do there. On a wide screen the state and the colour
## stand left of the rights (`set_side`). It scrolls when
## the screen is lower than it (InventoryWindow sets its height), its rows inset as the
## settings' (UiStyle.inset). `game` is the Main node.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The width of each button of the rights; the names take the rest.
const CELL_WIDTH := 84
## The least height of a line of the land's state.
const FACT_H := 14
## The hours of a day.
const DAY := 24.0

var game
## What is shown, to build it again only when that changes.
var _shown := ""
var _box: VBoxContainer
## Called when what it shows changed, to lay the window out again.
var on_layout := Callable()
## The buttons for the window's head (InventoryWindow puts them by the cross): «Забрать
## столб» on one's own land.
var head_buttons: HBoxContainer
## The claim asked for by its post's card (InventoryWindow.show_land), 0 for none.
var asked := 0
## The centre of the claim whose post «Забрать столб» takes.
var _post := Vector3i.ZERO
## Whether the page stands in two columns (set_side).
var _side := false


func _init(g) -> void:
	game = g
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The page ends at the window's frame: room under its last line too.
	add_child(UiStyle.inset(_box, UiStyle.BAR_GAP))
	DragScroll.attach(self)
	head_buttons = HBoxContainer.new()
	head_buttons.add_theme_constant_override("separation", 4)
	head_buttons.visible = false
	var take := TabRow.icon_button(UiStyle.icon("take"), "[take_the_post_into_the]", func() -> void: _take_post(_post))
	take.custom_minimum_size = Vector2(30, 30)
	head_buttons.add_child(take)


## The height the page would take whole.
func full_height() -> float:
	return get_child(0).get_combined_minimum_size().y


func _ready() -> void:
	game.land.changed.connect(refresh)


## The page stands in two columns (`on`: a wide screen), or in one.
func set_side(on: bool) -> void:
	if _side != on:
		_side = on
		refresh()


## The claim shown: the one asked for, else the one the player stands on; {} for none.
func claim() -> Dictionary:
	var land = game.land
	return land.copy.claims[asked] if land.copy.claims.has(asked) else land.here()


## Builds the page again for its land (`claim`; when it is shown and what it shows changed).
func refresh() -> void:
	if not is_visible_in_tree():
		return
	var land = game.land
	var claim := claim()
	head_buttons.visible = not claim.is_empty() and claim.by == land.me()
	_post = claim.get("center", Vector3i.ZERO)
	var key := str([claim.get("id", 0), claim.get("name", ""), land.copy.rights_of(claim.get("by", 0)),
		land.copy.color_of(claim.get("by", 0)), land.own(claim), claim.get("weak", 0), _side, land.used, land.budget,
		land.posts, land.most_posts, land.home, land.home_hours, land.guards.get(claim.get("id", 0)),
		game.rules.territory_home_days])
	if key == _shown:
		return
	_shown = key
	Kit.clear(_box)
	if claim.is_empty():
		_note("[you_are_not_on_marked]")
		_laid()
		return
	var mine: bool = claim.by == land.me()
	var color: Color = land.color(claim)
	if not land.own(claim):
		_box.add_child(UiStyle.label(Lang.f("[land_n2]", [claim.name]), color))
		var may: Array = land.may_here(claim)
		if int(claim.get("weak", 0)) > 0:
			_note("[the_land_is_abandoned_the]")
		_note(Lang.f("[allowed_here]", [", ".join(may.map(Lang.t))]) if not may.is_empty() else "[nothing_is_allowed_here]")
		_laid()
		return
	var about := Kit.column()
	_state(about, claim)
	var rights := Kit.column()
	_rights(rights, claim, mine, color)
	var paint := Kit.column()
	if mine:
		_colors(paint, land.my_color())
	if _side:
		var sides := Kit.row(Kit.COLUMN_GAP)
		_box.add_child(sides)
		var left := Kit.column(8)
		for c: Control in [left, rights]:
			# Halves: neither column asks for more than the other.
			c.custom_minimum_size.x = 1
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sides.add_child(c)
		left.add_child(about)
		left.add_child(paint)
	else:
		var one := Kit.column(8)
		_box.add_child(one)
		for c: Control in [about, rights, paint]:
			one.add_child(c)
	_laid()


func _laid() -> void:
	if on_layout.is_valid():
		on_layout.call_deferred()


## What claim `claim` of the player's or of their team is, into `box`: their home or not, who else lives there, how
## long it is guarded without its owners, the posts and the squares held, and how to make it a home.
func _state(box: Control, claim: Dictionary) -> void:
	var land = game.land
	var home: bool = land.home == claim.id
	var title := "[your_home]" if home else ("[your_land]" if claim.by == land.me() else Lang.f("[land_n2]", [claim.name]))
	var strip := Kit.section("roof" if home else "flag", "", title)
	box.add_child(strip)
	# Lit the first time it shows.
	NewsMarks.paint(strip, "land/state", "fill")
	NewsMarks.see("land/state")
	_fact(box, "[guarded_without_owners]", time_words(land.hours_of(claim)))
	if land.most_posts > 0:
		_fact(box, "[posts]", Lang.f("[of_n2]", [land.posts, land.most_posts]))
	_fact(box, "[squares_of_land]", Lang.f("[of_n2]", [land.used, land.budget]))
	var living: Array = land.dwellers(claim)
	var others := []
	for m: Array in game.team.members():
		if m[0] != land.me() and living.has(m[0]):
			others.append(str(m[1]))
	if not others.is_empty():
		_fact(box, "[lives_here_too]" if home else "[lives_here]", ", ".join(others))
	var days: int = game.rules.territory_home_days
	var most := days * DAY
	var passing := "[days_while_the_server_runs]" if game.host == null else "[days_while_you_play]"
	if home and most > game.rules.territory_abandon_hours:
		box.add_child(Kit.note(Lang.f("[home_guard_grows]", [days, passing]) if land.hours_of(claim) < most \
			else Lang.f("[home_guard_is_the_longest]", [passing])))
		return
	box.add_child(Kit.note(passing))
	if most <= game.rules.territory_abandon_hours:
		return
	var words := "[bed_moves_the_home]"
	if land.home == 0:
		words = Lang.f("[bed_makes_it_home_guarded]", [time_words(land.home_hours)]) \
			if land.home_hours > land.hours_of(claim) else Lang.f("[bed_makes_it_home]", [days])
	var hint := Kit.row(6)
	hint.add_child(Kit.picture("bed"))
	hint.add_child(Kit.note(words, 0.0, UiStyle.ACCENT))
	box.add_child(hint)


## `hours` of the world's running in words: whole days as real ones, unlike the game's own («5 реальных дней»), else
## hours.
static func time_words(hours: float) -> String:
	var days := roundi(hours / DAY)
	if days < 1 or not is_equal_approx(days * DAY, hours):
		return Lang.f("[h]", [roundi(hours)])
	return Lang.f(Lang.counted(days, ["[real_day_1]", "[real_day_2]", "[real_day_5]"]), [days])


## A line of the state: what it is and, at the right edge, how much.
func _fact(box: Control, what: String, much: String) -> void:
	var row := Kit.row(8)
	row.custom_minimum_size.y = FACT_H
	var l := Kit.caption(what)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var m := UiStyle.label(much)
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(m)
	box.add_child(row)


## What the owner of claim `claim` lets their team and the others do, into `box`: to be turned over by the owner
## (`mine`), else shown only.
func _rights(box: Control, claim: Dictionary, mine: bool, color: Color) -> void:
	box.add_child(Kit.section("lock", "", "[rights_on_all_your_land]" if mine else "[who_may_do_what]"))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	box.add_child(head)
	_cell(head, "", 0, true)
	_cell(head, "[team_n3]", CELL_WIDTH)
	_cell(head, "[others]", CELL_WIDTH)
	var land = game.land
	var r: Array = land.copy.rights_of(claim.by)
	for i in Territory.ACTIONS.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		box.add_child(row)
		var what := UiStyle.label(Territory.TITLES[Territory.ACTIONS[i]])
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		what.clip_text = true
		row.add_child(what)
		for who in 2:
			var on: bool = int(r[who]) & (1 << i) != 0
			var b := TabRow.small_button("[allowed_n2]" if on else "[not_allowed]", _flip.bind(who, i))
			b.custom_minimum_size = Vector2(CELL_WIDTH, 30)
			if on:
				UiStyle.tint(b, color)
			b.disabled = not mine
			row.add_child(b)
	if not mine:
		box.add_child(Kit.note("[rights_are_set_by_whoever]"))


## The row of colours to pick from, the one picked framed.
func _colors(box: Control, picked: int) -> void:
	box.add_child(Kit.section("brush", "", "[land_colour]"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	box.add_child(row)
	for i in UiStyle.LAND_COLORS.size():
		var b := Kit.button("", Callable(), 30, 30)
		b.tooltip_text = "[your_lands_colour]"
		UiStyle.tint(b, UiStyle.LAND_COLORS[i])
		if i == picked:
			b.icon = UiStyle.icon("check")
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(game.land.set_color.bind(i))
		row.add_child(b)


## Turns over right `bit` for the team (`who` 0) or the others (1).
func _flip(who: int, bit: int) -> void:
	var r: Array = game.land.my_rights().duplicate()
	r[who] = int(r[who]) ^ (1 << bit)
	game.land.set_rights(r[0], r[1])


func _take_post(cell: Vector3i) -> void:
	game.net.request(Protocol.PROP_TAKE, [game.placed.at(cell).get("key", cell)]).then(func(v: Variant) -> void:
		if not (v is bool and v):
			game.hud.toast("[come_up_to_the_post]"))


func _note(text: String) -> void:
	var l := UiStyle.label(text, UiStyle.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(80, 0)
	_box.add_child(l)


func _cell(row: Node, text: String, width: int, fill := false) -> void:
	var l := UiStyle.label(text, UiStyle.MUTED)
	l.custom_minimum_size = Vector2(width, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if fill:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
