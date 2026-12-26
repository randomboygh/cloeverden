extends Button
## The line of the running server's window (HostScreen) on how it keeps up (2п item 5, decision 227): the load in the colour of
## how the server stands (`state_of`) and the worst ping of its players, as ServerLoad.told says them. A tap opens the page of
## the details (LoadPage), so it has the arrow «>» (Kit.leads). How a load, the ticks and a ping are judged and written is
## here for that page too.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## How the server stands: from NEAR_LOAD on it is near its limit, from BEHIND_LOAD on it falls behind; the same by its ticks a
## second (the others' places are sent to a player 20 times a second, Server.PEOPLE_EVERY).
enum {PLENTY, NEAR, BEHIND}
const NEAR_LOAD := 0.6
const BEHIND_LOAD := 0.9
const NEAR_TICKS := 25.0
const BEHIND_TICKS := 15.0
const COLORS := [UiStyle.GOOD, UiStyle.ACCENT, UiStyle.DANGER]
## A ping is slow from SLOW_PING on and bad from BAD_PING on, ms.
const SLOW_PING := 100
const BAD_PING := 250
const LAMP := 8

var _lamp := lamp()
var _text: Label


func _init(action: Callable) -> void:
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(Kit.ROW, Kit.BUTTON_H)
	pressed.connect(action)
	Kit.leads(self)
	var row := Kit.row(8)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	row.add_child(_lamp)
	_text = UiStyle.label("", UiStyle.INK)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_text)


## Shows `told` (ServerLoad.told; {} while a server apart from the game has not told it yet).
func show_load(told: Dictionary) -> void:
	var pings: Array = told.get("players", []).map(func(p: Array) -> int: return p[2]).filter(func(ms: int) -> bool: return ms >= 0)
	var share := percent(told.load) if known(told) else "…"
	_text.text = Lang.f("[load_row]", [share]) if pings.is_empty() else Lang.f("[load_row_ping]", [share, pings.max()])
	_lamp.color = COLORS[state_of(told)]


## A square that is lit in the colour of how the server stands.
static func lamp() -> ColorRect:
	var c := ColorRect.new()
	c.custom_minimum_size = Vector2(LAMP, LAMP)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Whether the first seconds were measured.
static func known(told: Dictionary) -> bool:
	return told.get("ticks", 0.0) > 0.0


## How the server that says `told` stands: PLENTY, NEAR or BEHIND.
static func state_of(told: Dictionary) -> int:
	return maxi(of_load(told.load), of_ticks(told.ticks)) if known(told) else PLENTY


static func of_load(share: float) -> int:
	return BEHIND if share >= BEHIND_LOAD else (NEAR if share >= NEAR_LOAD else PLENTY)


static func of_ticks(n: float) -> int:
	return BEHIND if n < BEHIND_TICKS else (NEAR if n < NEAR_TICKS else PLENTY)


static func ping_color(ms: int) -> Color:
	if ms < 0:
		return UiStyle.MUTED
	return UiStyle.DANGER if ms >= BAD_PING else (UiStyle.ACCENT if ms >= SLOW_PING else UiStyle.GOOD)


static func percent(share: float) -> String:
	return "<1%" if share > 0.0 and share < 0.005 else "%d%%" % roundi(share * 100.0)
