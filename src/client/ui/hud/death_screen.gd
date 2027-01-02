extends "res://src/client/ui/kit/window.gd"
## The death screen (plan/design/ui.md, "Смерть"), a window of the kit: shown over the darkened world while
## the character lies dead (Character.death), and again whenever the player comes back
## into a world they left dead. It says how the character died and when, what was lost
## (the bag's things, in a sack where they fell, and how far it is from where they
## come back; both as the world's rule takes it, Rules.death_loss) and what stays, and offers to come back at a respawn point
## (Character.respawn_points), to go to the main menu or to start a new world. A
## second panel tells what that life did (Character.life: how long it lasted, how far
## the character walked, what they dug, built, felled, gathered, ate and made) and how
## many deaths the world has seen. The
## game's interface is hidden meanwhile, and no pause menu opens over the screen (the
## game sent to the background, Away). Alone in one's own world the game stands while the
## character is dead (`holds`: the server's tick, Runner.held, and the clock; the world is
## still made, so a respawn point is built); a server's world goes on. The main menu, opened
## from here, shows alone, and the screen comes back when it closes. It stands beside the
## HUD at its place and scale (KitScreen), and its panels leave the place of death in
## sight (`place`). It gives way to the death itself: the interface fades off, the body falls and the death's look
## has its moment (`SEEN`), and only then the panels come from the screen's edges, their parts one after another
## (`_pose`). Until all is there a tap on it chooses nothing: once the body lies it brings the rest on at once
## (`hurry`). A world left dead shows it soon, and it comes back whole from the main menu. `game` is the Main node.

## The languages that write a decimal comma.
const Journal := preload("res://src/shared/log/journal.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Items := preload("res://src/shared/content/items.gd")
const CharacterScript := preload("res://src/client/game/character.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const DeathWords := preload("res://src/client/common/death_words.gd")

const SLOT := 32
const COLUMNS := 8
## The window's column: a full row of the things lost and its bar's room (Kit.scroll), so the panel is as wide
## whatever was lost.
const COLUMN := COLUMNS * SLOT + (COLUMNS - 1) * 2 + 12
## How wide its words run: they keep the room from its sides every window's words do (Kit.text_room).
const WIDTH := COLUMN - 2 * UiStyle.BAR_GAP
## The room between a panel and the edge of the screen it stands at.
const ASIDE := 16
const STATS_WIDTH := 200
## At most this many rows of the things lost show at once; more scroll.
const LOST_ROWS := 2
## Seconds of a death's look (DeathFx.LOOKS) before the panels come: its main moment is over by then. The rest: SEEN_LEAST.
const SEEN := {"light": 3.0, "dust": 3.0, "flowers": 3.0, "ghost": 3.2, "moths": 3.0, "leaves": 3.0, "stars": 3.6}
const SEEN_LEAST := 2.6
## The same in a world entered dead: nobody falls.
const SEEN_LYING := 0.6
## The panels come after this many seconds whatever the body does.
const MOST_WAIT := 8.0
## Seconds the interface takes to fade off, and to come back with the character.
const HUD_OFF := 0.5
const HUD_BACK := 0.4
## Seconds a panel takes to come, and how far (UI pixels) from its edge; the life's one comes this much later.
const COMES := 0.5
const COMES_FROM := 28.0
const LIFE_AFTER := 0.25
## Seconds a part takes to show, and from one part of a panel to the next; the things lost one by one, in all at most.
const PART := 0.3
const PART_STEP := 0.07
const THING_STEP := 0.05
const THINGS_MOST := 0.35
## Seconds a number of the life takes to count up.
const COUNTS := 0.5
const SHADE := Color(0.10, 0.02, 0.02, 0.4)
## What stays with the fallen player, by what a death takes (Rules.death_loss).
const STAYS := {"nothing": "[stays_everything]", "bag": "[stays_what_you_wear]", "all": "[stays_what_you_know]"}
## Farther than this (world units) from where the character fell the sack does not wait there: it was
## taken on to dry ground (Sacks), and the words say so.
const SACK_BESIDE := 2.0
## Directions from the respawn point to the sack, clockwise from north (-z).
const DIRECTIONS := ["[to_the_north]", "[to_the_north_east]", "[to_the_east]", "[to_the_south_east]", "[to_the_south]",
	"[to_the_south_west]", "[to_the_west]", "[to_the_north_west]"]

var game
var _title: Label
var _cause: Label
var _when: Label
## What was lost: hidden where a death takes nothing (Rules.death_loss).
var _loss: VBoxContainer
var _lost: GridContainer
var _lost_scroll: ScrollContainer
var _sack: Label
## Its picture and words, with the room words keep from the sides.
var _sack_row: Control
var _note: Label
## What stays with the player.
var _stays: Label
## Where the sack lay when its words were written (_fill_sack).
var _sack_at: Variant = null
var respawn: VBoxContainer
## The respawn button pressed while the place is being built (Trip), and its words.
var _going_button: Button
var _going_text := ""
var _menu_button: Button
var _new_button: Button
var _stats_panel: PanelContainer
var _stats: GridContainer
var _record: Label
## The game stands: the character is dead in a world of this device's alone.
var holds := false
## Seconds the death's look has been on, seconds waited in all, and seconds since the panels began to come (-1: not yet).
var _seen := 0.0
var _waited := 0.0
var _come := -1.0
## All of it is there and its buttons work.
var _whole_now := true
## The character was alive in this world before the death; this death has been shown already.
var _lived := false
var _told := false
var _clock := 0
## How much of the interface shows, 0..1.
var _hud_seen := 1.0
## Over the panels while they come: takes the taps.
var _cover: Control
## What comes: [part, seconds from the panels' beginning, the number it counts to (a STATS row and its value) or none].
var _parts: Array = []
var _things: Array = []
## Where the two panels stand once they have come, and the way each comes from.
var _home := Vector2.ZERO
var _stats_home := Vector2.ZERO
var _way := Vector2.DOWN


func _init(g) -> void:
	game = g


func _ready() -> void:
	visible = false
	backdrop = SHADE
	build("", 6, COLUMN)
	_title = UiStyle.label("", UiStyle.DANGER)
	_title.add_theme_font_size_override("font_size", UiStyle.FONT_SIZE_BIG)
	_title.add_theme_color_override("font_outline_color", UiStyle.EDGE)
	_title.add_theme_constant_override("outline_size", 6)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_cause = _text(box, UiStyle.INK)
	_cause.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_when = _text(box, UiStyle.MUTED)
	_when.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loss = Kit.column(6)
	box.add_child(_loss)
	_heading(_loss, "[lost]")
	_lost = GridContainer.new()
	_lost.columns = COLUMNS
	_lost.add_theme_constant_override("h_separation", 2)
	_lost.add_theme_constant_override("v_separation", 2)
	_lost.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# A full bag is more rows than the screen has room for: the things scroll (Kit.scroll).
	_lost_scroll = Kit.scroll(_lost, false)
	_lost.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_loss.add_child(_lost_scroll)
	var sack := Kit.row(6)
	_sack_row = UiStyle.inset(sack)
	_loss.add_child(_sack_row)
	var icon := TextureRect.new()
	icon.texture = UiStyle.icon("bag")
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.custom_minimum_size = Vector2(UiStyle.ICON_SIDE, UiStyle.ICON_SIDE)
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	sack.add_child(icon)
	_sack = UiStyle.label("", UiStyle.INK)
	_sack.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sack.custom_minimum_size = Vector2(WIDTH - UiStyle.ICON_SIDE - 6, 0)
	sack.add_child(_sack)
	_note = _text(_loss, UiStyle.MUTED)
	_heading(box, "[stays_with_you]")
	_stays = _text(box, UiStyle.INK)
	_gap(box)
	respawn = Kit.column(6)
	box.add_child(respawn)
	var row := Kit.row(6)
	box.add_child(row)
	_menu_button = _button(row, "[main_menu]", _to_menu)
	_new_button = _button(row, "[new_game]", _new_world)
	for b: Button in [_menu_button, _new_button]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER

	_stats_panel = PanelContainer.new()
	add_child(_stats_panel)
	var stats_box := Kit.words_edge(Kit.column(6))
	_stats_panel.add_child(stats_box)
	_heading(stats_box, "[this_life]")
	_stats = GridContainer.new()
	_stats.columns = 2
	_stats.add_theme_constant_override("h_separation", 8)
	_stats.add_theme_constant_override("v_separation", 6)
	stats_box.add_child(_stats)
	_record = UiStyle.label("", UiStyle.MUTED)
	_record.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_record.custom_minimum_size = Vector2(STATS_WIDTH, 0)
	stats_box.add_child(_record)
	_cover = Control.new()
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.visible = false
	_cover.gui_input.connect(_on_cover)
	add_child(_cover)
	show_fitted()


func _text(parent: Node, color: Color) -> Label:
	var l := UiStyle.label("", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(COLUMN, 0)
	# The words of a part of the window keep the room its own do.
	Kit.text_room(l)
	parent.add_child(l)
	return l


## A section's name in amber with a line to the panel's edge.
func _heading(parent: Node, text: String) -> void:
	_gap(parent)
	var row := Kit.row(6)
	parent.add_child(row)
	row.add_child(UiStyle.label(text, UiStyle.ACCENT))
	var line := ColorRect.new()
	line.color = UiStyle.HIGHLIGHT
	line.custom_minimum_size = Vector2(0, 2)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)


func _gap(parent: Node) -> void:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, 2)
	parent.add_child(g)


func _button(parent: Node, text: String, action: Callable) -> Button:
	var b := Kit.button(text, action)
	parent.add_child(b)
	return b


## Shows the screen while the character is dead and the main menu is closed; run
## every frame once the world is built.
func update() -> void:
	var dead: bool = game.character.is_dead()
	var now := Time.get_ticks_msec()
	# The real clock, as the death's look goes by (DeathFx): the world is slowed at a death.
	var step := minf((now - _clock) / 1000.0, 0.1)
	_clock = now
	if game.death_fx != null and game.death_fx.fixed_step > 0.0:
		step = game.death_fx.fixed_step
	if not dead:
		_lived = true
		_told = false
	_hold(dead and game.link.alone())
	var menu_open: bool = game.menu != null and game.menu.is_open
	var want := dead and not menu_open
	if want and not visible:
		fill()
		visible = true
		if _told:
			finish()
		else:
			_begin()
		Journal.info("game", "death screen shown: %s" % _title.text)
	elif not want and visible:
		# Over a socket the screen may show again for the frames until the server's word
		# that the character lives comes (after revive): the interface comes back with it.
		visible = false
		# Not under the main menu, which hides the interface itself.
		game.hud.visible = not menu_open
		_dim_hud(1.0 if menu_open else 0.0)
	if visible:
		if not _whole_now:
			_lead(step)
		# The main menu, closing, shows the interface again.
		game.hud.visible = not _whole_now and _lived and _come < 0.0 and _seen < HUD_OFF
		_dim_hud(clampf(1.0 - _seen / HUD_OFF, 0.0, 1.0))
		if _going_button != null and is_instance_valid(_going_button) and game.trip.going():
			_going_button.text = Lang.f("[getting_the_place_ready_d]", [roundi(100.0 * game.trip.progress())])
		# A death's look (DeathFx) sets the mood itself; the shade only without one.
		shade.visible = _come >= 0.0 and (game.death_fx == null or game.death_fx.look == "")
		# Dry ground for the sack may be found while the screen is up (Sacks).
		var death: Dictionary = game.character.death
		if dead and death.get("sack") != _sack_at:
			_fill_sack()
	elif _hud_seen < 1.0:
		_dim_hud(minf(1.0, _hud_seen + step / HUD_BACK))


## Shows the interface `seen` of its own (0..1).
func _dim_hud(seen: float) -> void:
	_hud_seen = seen
	game.hud.fade_to(seen)


## The screen is up but shows nothing yet: the death itself comes first.
func _begin() -> void:
	_told = true
	_whole_now = false
	_seen = 0.0
	_waited = 0.0
	_come = -1.0
	_cover.visible = true
	_line_up()
	_pose(0.0)


## Whether the body has gone down (Player.DEATHS) and the look has begun: until then nothing hurries it.
func _lies() -> bool:
	if game.death_fx == null:
		return true
	var p = game.player
	return game.death_fx.look != "" and not (p.anim in p.DEATHS and p.anim_time < p.lying_time(p.anim))


## Leads the wait and then the panels on by `step` seconds.
func _lead(step: float) -> void:
	if _come < 0.0:
		_waited += step
		# The look begins with the fall, after the standstill of a deciding blow.
		if game.death_fx == null or game.death_fx.look != "":
			_seen += step
		var enough: float = SEEN_LYING if not _lived else SEEN.get(game.death_fx.look if game.death_fx != null else "", SEEN_LEAST)
		if (_seen >= enough and _lies()) or _waited >= MOST_WAIT:
			_come = 0.0
		return
	_come += step
	_pose(_come)
	if _come >= _last_part():
		finish()


## The rest of the screen at once.
func finish() -> void:
	_told = true
	_whole_now = true
	_line_up()
	_come = _last_part()
	_pose(_come)
	_cover.visible = false


## A tap or a key while the screen is on its way: the panels at once, or all that is left of them. Not before the body
## lies: a tap of the fight is not meant for it.
func hurry() -> void:
	if _whole_now or not _lies() and _come < 0.0:
		return
	if _come < 0.0:
		_come = 0.0
	else:
		finish()


func _on_cover(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		hurry()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and not _whole_now and event.is_pressed() and not event.is_echo() and event.is_action("ui_accept"):
		hurry()
		get_viewport().set_input_as_handled()


## Sets the order the parts show in (`_parts`, `_things`), as the screen is filled now.
func _line_up() -> void:
	_parts.clear()
	_things.clear()
	var at := COMES * 0.35
	for c: Control in box.get_children():
		if not c.visible:
			continue
		_parts.append([c, at, []])
		if c == _loss:
			var n := _lost.get_child_count()
			for i in n:
				_things.append([_lost.get_child(i), at + PART * 0.5 + minf(THING_STEP, THINGS_MOST / n) * i])
			at += minf(THING_STEP * n, THINGS_MOST)
		if c.get_child_count() > 0 or c is Label:
			at += PART_STEP
	if not _stats_panel.visible:
		return
	at = LIFE_AFTER + COMES * 0.35
	for tile: Control in _stats.get_children():
		_parts.append([tile, at, tile.get_meta("counts")])
		at += PART_STEP
	_parts.append([_record, at, []])


## When the last part is there.
func _last_part() -> float:
	var last := LIFE_AFTER + COMES
	for p: Array in _parts:
		last = maxf(last, p[1] + (PART if p[2].is_empty() else COUNTS))
	for th: Array in _things:
		last = maxf(last, th[1] + PART)
	return last


## The screen `t` seconds after its panels began to come.
func _pose(t: float) -> void:
	_stand_at(t)
	for p: Array in _parts:
		if not is_instance_valid(p[0]):
			continue
		p[0].modulate.a = smoothstep(0.0, PART, t - p[1])
		if not p[2].is_empty():
			var st: Array = p[2][0]
			var k := 1.0 - pow(1.0 - clampf((t - p[1]) / COUNTS, 0.0, 1.0), 3.0)
			(p[0].get_child(0) as Label).text = DeathWords.value(st[0], p[2][1] * k, st[2])
	for th: Array in _things:
		if is_instance_valid(th[0]):
			var k := smoothstep(0.0, PART, t - th[1])
			th[0].modulate.a = k
			th[0].pivot_offset = th[0].size * 0.5
			th[0].scale = Vector2.ONE * lerpf(0.5, 1.0, k)


## The panels on their way at `t`: each from its own edge, slower as it gets there, on the screen's own pixels.
func _stand_at(t: float) -> void:
	var px := 1.0 / Kit.up_of(self)
	for p: Array in [[panel, _home, _way, t], [_stats_panel, _stats_home, -_way, t - LIFE_AFTER]]:
		var k := clampf(p[3] / COMES, 0.0, 1.0)
		p[0].modulate.a = smoothstep(0.0, 0.7, k)
		p[0].position = p[1] + (p[2] * COMES_FROM * pow(1.0 - k, 3.0)).snappedf(px)


## The server's loop outlives the scene (a world left for another): it is let go.
func _exit_tree() -> void:
	_hold(false)


## Stops the game's tick and clock (`on`) or lets them go again.
func _hold(on: bool) -> void:
	if on == holds:
		return
	holds = on
	if game.host != null:
		game.host.hold(on)
	Journal.info("game", "the world stands while the death screen waits" if on else "the world goes on")


## «2 суток», «1 сутки», «5 суток» for `days` game days.
static func _days_text(days: float) -> String:
	var n := maxi(1, roundi(days))
	return "%d %s" % [n, Lang.t(Lang.counted(n, ["[day_1]", "[day_2]", "[day_5]"]))]


## Puts the death of the character on the screen.
func fill() -> void:
	var character = game.character
	var death: Dictionary = character.death
	var cause: Array = CharacterScript.cause_text(str(death.get("cause", "")))
	_title.text = cause[0]
	_cause.text = cause[1]
	_cause.visible = cause[1] != ""
	var t := float(death.get("time", 0.0)) * 24.0
	_when.text = Lang.f("[day_n2]", [int(death.get("day", 0)), int(t), int(fmod(t * 60.0, 60.0))])
	# Out of the grid at once: the panel is measured below, before the frame ends.
	Kit.clear(_lost)
	var lost: Array = death.get("lost", [])
	for st: Array in lost:
		var s := HotbarSlot.new(SLOT)
		s.texture = ItemIcons.of_item(st[0])
		s.number = str(st[1]) if int(st[1]) > 1 else ""
		s.tooltip_text = Lang.t(Items.title(st[0]))
		_lost.add_child(s)
	_lost_scroll.visible = not lost.is_empty()
	var rows := mini(ceili(lost.size() / float(COLUMNS)), LOST_ROWS)
	_lost_scroll.custom_minimum_size.y = rows * SLOT + maxi(0, rows - 1) * _lost.get_theme_constant("v_separation")
	_lost_scroll.scroll_vertical = 0
	_sack_row.visible = not lost.is_empty()
	_fill_sack()
	# A death saved before there was the rule took the bag.
	var loss := str(death.get("loss", "bag"))
	_loss.visible = loss != "nothing"
	_stays.text = STAYS.get(loss, STAYS.bag)
	var points: Array = character.respawn_points()
	Kit.clear(respawn)
	var choices := points.duplicate()
	if game.settings.in_effect("revive_at_death"):
		var fell: Array = death.get("at", [])
		choices.append(["[where_you_died]", Vector3(fell[0], fell[1], fell[2]) if fell.size() == 3 else points[0][1]])
	for p: Array in choices:
		var at: Vector3 = p[1]
		var title := Lang.t(p[0])
		var b := _button(respawn, Lang.f("[respawn]", [title.left(1).to_lower() + title.substr(1)]), Callable())
		b.pressed.connect(revive.bind(at, b))
		UiStyle.accent(b)
		b.add_theme_color_override("font_focus_color", UiStyle.DARK_INK)
	var has_menu: bool = game.menu != null
	_menu_button.disabled = not has_menu
	_new_button.disabled = not has_menu
	_fill_stats(death)
	fit()


## The words of the sack: where it lies, from the first place to come back at, and how long it waits there.
func _fill_sack() -> void:
	var death: Dictionary = game.character.death
	_sack_at = death.get("sack")
	if death.get("lost", []).is_empty():
		_note.text = "[nothing_the_bag_was_empty]"
		return
	_sack.text = Lang.f("[sack_of_belongings]", [_where(_sack_at, game.character.respawn_points()[0])])
	var fell: Variant = death.get("at")
	var there: bool = not (_sack_at is Array and _sack_at.size() == 3 and fell is Array and fell.size() == 3) \
		or Vector3(_sack_at[0], _sack_at[1], _sack_at[2]).distance_to(Vector3(fell[0], fell[1], fell[2])) <= SACK_BESIDE
	_note.text = Lang.f("[it_glows_and_waits_where]" if there else "[it_glows_and_waits_on_dry]",
		[_days_text(float(death.get("sack_days", CharacterScript.SACK_DAYS)))])


## What the life that ended did, a value over its caption in two columns, and the
## world's deaths under them; nothing for a death saved before lives were counted.
func _fill_stats(death: Dictionary) -> void:
	Kit.clear(_stats)
	var lived: Variant = death.get("life")
	_stats_panel.visible = lived is Dictionary
	if not (lived is Dictionary):
		return
	for st: Array in DeathWords.STATS:
		var v: float = lived.get(st[0], 0.0)
		if v <= 0.0 and not st[0] in ["days", "walked"]:
			continue
		var tile := VBoxContainer.new()
		tile.add_theme_constant_override("separation", 2)
		tile.custom_minimum_size = Vector2((STATS_WIDTH - 8) / 2.0, 0)
		var value := UiStyle.label(DeathWords.value(st[0], v, st[2]), UiStyle.INK)
		tile.add_child(value)
		tile.add_child(UiStyle.label(st[1], UiStyle.MUTED))
		# As wide while its number counts up (_pose).
		tile.set_meta("counts", [st, v])
		_stats.add_child(tile)
		tile.custom_minimum_size.x = maxf(tile.custom_minimum_size.x, tile.get_combined_minimum_size().x)
	var n := int(death.get("deaths", 1))
	var best := float(death.get("best", 0.0))
	var days := float(lived.get("days", 0.0))
	if n <= 1:
		_record.text = "[first_death_in_this_world]"
	elif days > best:
		_record.text = Lang.f("[death_in_this_world_a]", [n])
	else:
		_record.text = Lang.f("[death_in_this_world_life]", [n, DeathWords.lasts(best)])
	_record.add_theme_color_override("font_color", UiStyle.ACCENT if n > 1 and days > best else UiStyle.MUTED)


## "в 40 м к северо-востоку от точки «У своего костра»", from respawn point `point` ([title,
## position]) to the sack at `sack` ([x, y, z] or null).
static func _where(sack: Variant, point: Array) -> String:
	if not (sack is Array) or sack.size() != 3:
		return "[where_you_fell]"
	var from: Vector3 = point[1]
	var d := Vector2(float(sack[0]) - from.x, float(sack[2]) - from.z)
	# The point by its own name, so a language need not decline it.
	var title: String = point[0]
	if d.length() < 3.0:
		return Lang.f("[right_by]", [title])
	var sector := posmod(roundi(atan2(d.x, -d.y) / (TAU / 8.0)), 8)
	return Lang.f("[m_of]", [roundi(d.length()), DIRECTIONS[sector], title])


## Comes back at `at` once the world there is built (Trip); the button pressed (`b`, null
## for a key) tells how much of it is meanwhile.
func revive(at: Vector3, b: Button = null) -> void:
	if game.trip.going():
		return
	if get_tree().paused:
		# Nothing of the game runs under a pause (the trip neither): none is kept over the screen.
		game.hud.close_windows()
	_going_button = b
	_going_text = b.text if b != null else ""
	for c in respawn.get_children():
		if c is Button:
			c.disabled = c != b
	game.trip.go(at, _come_back.bind(at))


func _come_back(at: Vector3) -> void:
	if _going_button != null and is_instance_valid(_going_button):
		_going_button.text = _going_text
	_going_button = null
	for c in respawn.get_children():
		if c is Button:
			c.disabled = false
	if not game.character.is_dead():
		return
	game.net.request(Protocol.REVIVE, [at])
	visible = false
	game.hud.visible = true
	_dim_hud(0.0)
	game.hud.toast("[you_are_alive_again]")


func _to_menu() -> void:
	if game.menu != null:
		game.menu.open()


func _new_world() -> void:
	if game.menu != null:
		game.menu.new_world()


## Whether the two panels stand side by side on a screen `screen` large, not one over the other.
static func _side_by_side(screen: Vector2) -> bool:
	return screen.x >= screen.y * 1.2


## Both panels have room: the life's one takes its share of the screen.
func layout(_room: Vector2) -> void:
	beside = Vector2.ZERO
	if _stats_panel.visible:
		var more := _stats_panel.get_combined_minimum_size() + Vector2.ONE * (3 * ASIDE - 2 * MARGIN)
		beside = Vector2(more.x, 0.0) if _side_by_side(get_parent().size) else Vector2(0.0, more.y)


## The two panels keep off the middle, where the place of death shows: at the left and the right edge, upright at the bottom
## and the top. Those are the edges they come from.
func place(screen: Vector2, s: Vector2) -> Vector2:
	var aside := floorf(ASIDE * drawn)
	var left := screen - s - 3 * Vector2(aside, aside)
	var aligned := _side_by_side(screen)
	var q := Kit.fit_panel(_stats_panel,
		Vector2(left.x, screen.y - 2 * MARGIN) if aligned else Vector2(screen.x - 2 * MARGIN, left.y))
	if aligned:
		_way = Vector2.LEFT
		_stats_home = Vector2(screen.x - q.x - aside, (screen.y - q.y) * 0.5).floor()
		_home = Vector2(aside, (screen.y - s.y) * 0.5).floor()
	else:
		_way = Vector2.DOWN
		_stats_home = Vector2((screen.x - q.x) * 0.5, aside).floor()
		_home = Vector2((screen.x - s.x) * 0.5, maxf(MARGIN, screen.y - s.y - aside)).floor()
	_stand_at(INF if _whole_now else _come)
	return panel.position
