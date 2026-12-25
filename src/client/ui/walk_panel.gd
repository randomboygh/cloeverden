extends PanelContainer
## The walk to a marker far off (MarkerWalk, «Идти сюда» on the map; backlog 2к item 8), in the top left
## corner under the state while it goes on: the marker's pin (footprints for a place or a sign), where to
## («К «Дом»»), how far is left (km), and a cross that stops it (as any touch of the stick does). Going after a player
## (FollowWalk) shows here too: after whom.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const TabRow := preload("res://src/client/ui/tab_row.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## The languages that write a decimal comma (as DeathScreen.COMMA).
const COMMA := ["ru", "uk", "pl", "de", "fr", "es", "pt", "it", "tr"]
## How often the distance left is written again, ms.
const LOOK_EVERY := 250

var game
var _icon: TextureRect
var _title: Label
var _left: Label
var _looked_at := 0


func _init(g) -> void:
	game = g
	visible = false
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiStyle.panel(Vector4(5, 4, 5, 4)))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
	_icon = TextureRect.new()
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_icon.custom_minimum_size = Vector2(16, 16)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(words)
	_title = UiStyle.label()
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_child(_title)
	_left = UiStyle.label("", UiStyle.MUTED)
	_left.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_child(_left)
	var cross := TabRow.icon_button(UiStyle.icon("close"), "[stop_walking]", _stop)
	cross.custom_minimum_size = Vector2(18, 16)
	cross.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(cross)


## Watches `walk` (FollowWalk): shown while it walks far or goes after a player.
func watch(walk) -> void:
	walk.far_changed.connect(_on_changed.bind(walk))


func _on_changed(walk) -> void:
	visible = walk.walking_far() or walk.following()
	# The dotted line to the goal on the maps (Minimap.draw_walk).
	if game != null and game.get("hud") != null and game.hud.minimap != null:
		var mm = game.hud.minimap
		mm.walk_goal = Vector2(walk.far.x, walk.far.z) / WorldData.CELL - Vector2(0.5, 0.5) if walk.walking_far() else Vector2.INF
		mm.redraw()
	if not visible:
		return
	_icon.texture = walk.far_pin if walk.far_pin != null else UiStyle.icon("walk_to")
	_left.visible = walk.walking_far()
	if walk.following():
		_title.text = Lang.f("[following_s]", [walk.far_name])
	else:
		_title.text = Lang.f("[walking_to]", [walk.far_name]) if walk.far_name != "" else Lang.t("[walking_there]")
		_write_left()
	reset_size()


func _process(_delta: float) -> void:
	if visible and Time.get_ticks_msec() - _looked_at >= LOOK_EVERY:
		_write_left()


func _write_left() -> void:
	_looked_at = Time.get_ticks_msec()
	var walk = _walk()
	if walk != null:
		_left.text = Lang.f("[s_km_left]", [km(walk.far_left() * WorldData.CELL)])


func _walk():
	if game == null or game.get("controls") == null:
		return null
	return game.controls.tap_walk


## `metres` written in kilometres (the user's pick 2026-12-21): two decimals under 10 km, one beyond, a comma where
## the language writes one (DeathScreen.COMMA).
static func km(metres: float) -> String:
	var k := metres / 1000.0
	var text := ("%.2f" % k) if k < 10.0 else ("%.1f" % k)
	return text.replace(".", ",") if Lang.code in COMMA else text


func _stop() -> void:
	var walk = _walk()
	if walk != null:
		walk.stop()
