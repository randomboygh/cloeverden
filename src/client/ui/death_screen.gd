extends Control
## The death screen (plan/design/ui.md, "Смерть"): shown over the darkened world while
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
## from here, shows alone, and the screen comes back when it closes. The screen takes the
## interface's scale and safe rect, as the main menu does, and leaves the place of death in
## sight. `game` is the Main node.

## The languages whose nouns go with numbers in three forms, as Russian's do.
const SLAVIC := ["ru", "uk", "pl"]
## The languages that write a decimal comma.
const COMMA := ["ru", "uk", "pl", "de", "fr", "es", "pt", "it", "tr"]
const Journal := preload("res://src/shared/log/journal.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Shade := preload("res://src/client/ui/kit/shade.gd")
const HotbarSlot := preload("res://src/client/ui/hotbar_slot.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const Items := preload("res://src/shared/content/items.gd")
const CharacterScript := preload("res://src/client/game/character.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Plants := preload("res://src/shared/content/plants.gd")

const BUTTON_H := 30
const SLOT := 32
const COLUMNS := 8
## The panel's inside: a full row of the things lost and its bar's room (Kit.scroll), so the panel is as wide
## whatever was lost, and its words are measured at the width they get.
const WIDTH := COLUMNS * SLOT + (COLUMNS - 1) * 2 + 12
const MARGIN := 16
## The least room round a panel, for one as large as the screen (_fit_panel).
const EDGE := 8
const STATS_WIDTH := 200
## At most this many rows of the things lost show at once; more scroll.
const LOST_ROWS := 2
## The statistics shown, in order, as [name in Character.life, caption, the forms of
## the noun counted (one, two, five), the cross's phrase with the value as %s]; "days"
## and "walked" always, the rest when there are any.
const STATS := [["days", "[lived]", [], ""], ["walked", "[walked]", [], "[walked_s]"],
	["dug", "[dug]", ["[block_1]", "[block_2]", "[block_5]"], "[dug_s]"],
	["built", "[built]", ["[block_1]", "[block_2]", "[block_5]"], "[built_s]"],
	["trees", "[chopped]", ["[tree_1]", "[tree_2]", "[tree_5]"], "[chopped_s]"],
	["got", "[mined]", ["[item_1]", "[item_2]", "[item_5]"], "[mined_s]"],
	["crafted", "[crafted]", ["[item_1]", "[item_2]", "[item_5]"], "[crafted_s]"],
	["eaten", "[ate]", ["[time_1]", "[time_2]", "[time_5]"], "[ate_s]"],
	["jumps", "[jumped]", ["[time_1]", "[time_2]", "[time_5]"], "[jumped_s]"]]
const SHADE := Color(0.10, 0.02, 0.02, 0.4)
## The causes of death (Vitals.hurt_by) as a cross names them (grave_text).
const GRAVE_CAUSES := {"hunger": "[hunger_n2]", "thirst": "[thirst_n2]", "cold": "[cold]", "fire": "[fire]",
	"water": "[water_n2]", "fall": "[a_fall_from_a_height]"}
## What a death may take (Rules.death_loss), in the words of the settings and of a server's window («Что
## теряется»): what, and what it means; and what stays then, on this screen.
const LOSSES := {
	"nothing": ["[nothing]", "[death_takes_nothing]", "[stays_everything]"],
	"bag": ["[death_the_bag]", "[death_takes_the_bag]", "[stays_what_you_wear]"],
	"all": ["[everything]", "[death_takes_everything]", "[stays_what_you_know]"]}
## Farther than this (world units) from where the character fell the sack does not wait there: it was
## taken on to dry ground (Sacks), and the words say so.
const SACK_BESIDE := 2.0
## Directions from the respawn point to the sack, clockwise from north (-z).
const DIRECTIONS := ["[to_the_north]", "[to_the_north_east]", "[to_the_east]", "[to_the_south_east]", "[to_the_south]",
	"[to_the_south_west]", "[to_the_west]", "[to_the_north_west]"]

var game
var _panel: PanelContainer
var _title: Label
var _cause: Label
var _when: Label
## What was lost: hidden where a death takes nothing (Rules.death_loss).
var _loss: VBoxContainer
var _lost: GridContainer
var _lost_scroll: ScrollContainer
var _sack: Label
var _sack_row: HBoxContainer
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
var _fit_for := Rect2()
## The game stands: the character is dead in a world of this device's alone.
var holds := false


func _init(g) -> void:
	game = g


func _ready() -> void:
	theme = UiStyle.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_panel = PanelContainer.new()
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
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
	_loss = VBoxContainer.new()
	_loss.add_theme_constant_override("separation", 6)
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
	_sack_row = HBoxContainer.new()
	_sack_row.add_theme_constant_override("separation", 6)
	_loss.add_child(_sack_row)
	var icon := TextureRect.new()
	icon.texture = UiStyle.icon("bag")
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.custom_minimum_size = Vector2(10, 10)
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_sack_row.add_child(icon)
	_sack = UiStyle.label("", UiStyle.INK)
	_sack.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sack.custom_minimum_size = Vector2(WIDTH - 16, 0)
	_sack_row.add_child(_sack)
	_note = _text(_loss, UiStyle.MUTED)
	_heading(box, "[stays_with_you]")
	_stays = _text(box, UiStyle.INK)
	_gap(box)
	respawn = VBoxContainer.new()
	respawn.add_theme_constant_override("separation", 6)
	box.add_child(respawn)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	_menu_button = _button(row, "[main_menu]", _to_menu)
	_new_button = _button(row, "[new_game]", _new_world)
	for b: Button in [_menu_button, _new_button]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER

	_stats_panel = PanelContainer.new()
	add_child(_stats_panel)
	var stats_box := VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 6)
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


func _text(parent: Node, color: Color) -> Label:
	var l := UiStyle.label("", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(WIDTH, 0)
	parent.add_child(l)
	return l


## A section's name in amber with a line to the panel's edge.
func _heading(parent: Node, text: String) -> void:
	_gap(parent)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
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
	var b := Kit.button(text, action, 0, BUTTON_H)
	parent.add_child(b)
	return b


## Shows the screen while the character is dead and the main menu is closed; run
## every frame once the world is built.
func update() -> void:
	var dead: bool = game.character.is_dead()
	_hold(dead and game.host != null and game.link.join_url == "" and game.host.player_count() <= 1)
	var menu_open: bool = game.menu != null and game.menu.is_open
	var want := dead and not menu_open
	if want and not visible:
		fill()
		visible = true
		game.hud.visible = false
		Journal.info("game", "death screen shown: %s" % _title.text)
	elif not want and visible:
		# Over a socket the screen may show again for the frames until the server's word
		# that the character lives comes (after revive): the interface comes back with it.
		visible = false
		# Not under the main menu, which hides the interface itself.
		game.hud.visible = not menu_open
	if visible:
		# The main menu, closing, shows the interface again.
		game.hud.visible = false
		if _going_button != null and is_instance_valid(_going_button) and game.trip.going():
			_going_button.text = Lang.f("[getting_the_place_ready_d]", [roundi(100.0 * game.trip.progress())])
		var hud: Control = game.hud
		# Dry ground for the sack may be found while the screen is up (Sacks).
		var death: Dictionary = game.character.death
		var moved: bool = dead and death.get("sack") != _sack_at
		if moved:
			_fill_sack()
		if moved or Rect2(hud.position, hud.size * hud.scale) != _fit_for or scale != hud.scale:
			_fit()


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


## What a cross says of the one who died there (`g`, Placed.grave_record), in the language
## in use: their name, the day they died and how long they lived, the cause, how far they
## walked, then the two largest counts of that life on a line. A cross no death is known of
## (day 0: one set down by a world's plan, the demo world's churchyard) names only a traveller.
static func grave_text(g: Dictionary) -> String:
	var called := str(g.get("name", ""))
	var lines: Array[String] = [Lang.f("[here_lies]", [called]) if called != "" else Lang.t("[here_lies_a_traveller]")]
	if int(g.get("day", 0)) <= 0 and called == "":
		return lines[0]
	lines.append(Lang.f("[day_lived]", [int(g.get("day", 0)), _days(float(g.get("days", 0.0)))]))
	lines.append(Lang.f("[cause]", [_grave_cause(str(g.get("cause", "")))]))
	var life: Dictionary = g.get("life", {})
	var counts: Array = []
	for st: Array in STATS:
		if st[0] != "days" and st[0] != "walked" and float(life.get(st[0], 0.0)) > 0.0:
			counts.append(st)
	counts.sort_custom(func(a: Array, b: Array) -> bool: return float(life[a[0]]) > float(life[b[0]]))
	if float(life.get("walked", 0.0)) > 0.0:
		lines.append(Lang.f(STATS[1][3], [_value("walked", float(life.walked), [])]))
	var said: Array[String] = []
	for st: Array in counts.slice(0, 2):
		said.append(Lang.f(st[3], [_value(st[0], float(life[st[0]]), st[2])]))
	if not said.is_empty():
		lines.append(" · ".join(said))
	return "\n".join(lines)


## The cause of a death (Vitals.hurt_by) as a cross says it, a noun: «голод», «волк»,
## «игрок «Имя»».
static func _grave_cause(cause: String) -> String:
	if cause.begins_with("player:"):
		var by := cause.substr(7)
		return Lang.f("[player]", [by]) if by != "" else Lang.t("[another_player]")
	if cause.begins_with("animal:"):
		var spec: Dictionary = AiRules.SPECIES.get(cause.substr(7), {})
		return Lang.t(str(spec.get("title", "[beast]"))).to_lower()
	if cause.begins_with("plant:"):
		return Lang.t(str(Plants.BY_ID.get(cause.substr(6), {}).get("title", "[unknown]"))).to_lower()
	return Lang.t(GRAVE_CAUSES.get(cause, "[unknown]"))


## «2 суток», «1 сутки», «5 суток» for `days` game days.
static func _days_text(days: float) -> String:
	var n := maxi(1, roundi(days))
	return "%d %s" % [n, _plural(n, ["[day_1]", "[day_2]", "[day_5]"])]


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
	for c in _lost.get_children():
		c.queue_free()
		_lost.remove_child(c)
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
	_stays.text = LOSSES[loss if LOSSES.has(loss) else "bag"][2]
	var points: Array = character.respawn_points()
	for c in respawn.get_children():
		c.queue_free()
		respawn.remove_child(c)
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
	_fit()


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
	for c in _stats.get_children():
		c.queue_free()
		_stats.remove_child(c)
	var lived: Variant = death.get("life")
	_stats_panel.visible = lived is Dictionary
	if not (lived is Dictionary):
		return
	for st: Array in STATS:
		var v: float = lived.get(st[0], 0.0)
		if v <= 0.0 and not st[0] in ["days", "walked"]:
			continue
		var tile := VBoxContainer.new()
		tile.add_theme_constant_override("separation", 2)
		tile.custom_minimum_size = Vector2((STATS_WIDTH - 8) / 2.0, 0)
		var value := UiStyle.label(_value(st[0], v, st[2]), UiStyle.INK)
		tile.add_child(value)
		tile.add_child(UiStyle.label(st[1], UiStyle.MUTED))
		_stats.add_child(tile)
	var n := int(death.get("deaths", 1))
	var best := float(death.get("best", 0.0))
	var days := float(lived.get("days", 0.0))
	if n <= 1:
		_record.text = "[first_death_in_this_world]"
	elif days > best:
		_record.text = Lang.f("[death_in_this_world_a]", [n])
	else:
		_record.text = Lang.f("[death_in_this_world_life]", [n, _days(best)])
	_record.add_theme_color_override("font_color", UiStyle.ACCENT if n > 1 and days > best else UiStyle.MUTED)


## A statistic `v` of `name` as it is shown: time lived, a distance, else a count of
## the noun in `forms`.
static func _value(name: String, v: float, forms: Array) -> String:
	match name:
		"days":
			return _days(v)
		"walked":
			var km := Lang.f("[km]", [v / 1000.0])
			return (km.replace(".", ",") if Lang.code in COMMA else km) if v >= 1000.0 else Lang.f("[m]", [roundi(v)])
	var n := roundi(v)
	return "%d %s" % [n, _plural(n, forms)]


## The form of a noun in `forms` (one, two, five, written in Russian) that goes with the
## number `n`, in the language in use: three forms as in Russian where the language
## counts that way (SLAVIC), else one and many (the first and the last).
static func _plural(n: int, forms: Array) -> String:
	if not Lang.code in SLAVIC and Lang.code != "":
		return Lang.t(forms[0] if n == 1 else forms[2])
	if n % 10 == 1 and n % 100 != 11:
		return Lang.t(forms[0])
	if n % 10 >= 2 and n % 10 <= 4 and (n % 100 < 10 or n % 100 >= 20):
		return Lang.t(forms[1])
	return Lang.t(forms[2])


## `d` game days as "2 дн 5 ч", "5 ч 20 мин" or "40 мин".
static func _days(d: float) -> String:
	var minutes := roundi(d * 24.0 * 60.0)
	if minutes >= 24 * 60:
		return Lang.f("[d_h]", [minutes / (24 * 60), (minutes / 60) % 24])
	if minutes >= 60:
		return Lang.f("[h_min]", [minutes / 60, minutes % 60])
	return Lang.f("[min]", [minutes])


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
	game.hud.toast("[you_are_alive_again]")


func _to_menu() -> void:
	if game.menu != null:
		game.menu.open()


func _new_world() -> void:
	if game.menu != null:
		game.menu.new_world()


## The interface's scale and rect; the panel on the left of a wide screen with the
## statistics on the right, at the bottom of a tall one with the statistics at the top,
## so the place of death in the middle stays in sight.
func _fit() -> void:
	var hud: Control = game.hud
	_fit_for = Rect2(hud.position, hud.size * hud.scale)
	scale = hud.scale
	position = hud.position
	size = hud.size
	var p := _fit_panel(_panel)
	var q := _fit_panel(_stats_panel)
	if size.x >= size.y * 1.2:
		_panel.position = Vector2(MARGIN, (size.y - p.y) * 0.5).floor()
		_stats_panel.position = Vector2(size.x - q.x - MARGIN, (size.y - q.y) * 0.5).floor()
	else:
		_panel.position = Vector2((size.x - p.x) * 0.5, maxf(EDGE, size.y - p.y - MARGIN)).floor()
		_stats_panel.position = Vector2((size.x - q.x) * 0.5, MARGIN).floor()
	queue_redraw()


## Panel `p` as small as its parts, drawn smaller where the screen has less room for it (Kit.shrink: a
## large interface on a phone); how large it stands on the screen.
func _fit_panel(p: Control) -> Vector2:
	p.reset_size()
	var up := Kit.up_of(self)
	p.scale = Vector2.ONE * minf(Kit.shrink(p.size.x, size.x - 2 * EDGE, up), Kit.shrink(p.size.y, size.y - 2 * EDGE, up))
	return p.size * p.scale


## The darkened world, over the whole window past the safe rect, when no death's look shows.
func _draw() -> void:
	# A death's look (DeathFx) sets the mood itself; the shade only without one.
	if game.death_fx == null or game.death_fx.look == "":
		draw_rect(Shade.window_rect(self), SHADE)


## Enter comes back at the first respawn point, Escape opens the main menu; every other
## key stops here, so the game behind gets none.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_ENTER, KEY_KP_ENTER:
			revive(game.character.respawn_points()[0][1])
		KEY_ESCAPE:
			_to_menu()
