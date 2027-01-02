extends "res://src/client/ui/kit/window.gd"
## «Эффекты и явления»: every effect the game lays over the whole screen, by group, each shown
## at a tap (the user's ask, 2026-12-15), so one is looked at without dying, freezing or
## waiting for a storm. Opened from «Тестирование» → «Отладка» → «Инструменты» (SettingsMenu,
## developer mode only) with the game running: the window stands at the screen's bottom over
## no shade, the world above it seen as it plays. A switch holds an effect on until it is
## turned off (the owners' `held`: CameraRig, AirEffects, Sky, BodyFeedback, HudFade; DeathFx.preview),
## a button plays one once (BodyFeedback.preview, Hud.glow, Sky.struck, CameraRig.shake).
## Nothing of these changes the game; closing lets every held effect go.
## «Редкие явления» are the other way round: the phenomena of the mods (Phenomena) and the whales are called into the world
## itself, for everyone in it (Cheats, as the page «Мир»), so they stay when the window closes; «Выключить всё» ends those
## held, an eclipse called and a forest fire.
## `game` is the Main node.

const Cards := preload("res://src/shared/content/cards.gd")
const DeathFx := preload("res://src/client/view/effects/death_fx.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Calendar := preload("res://src/shared/game/nature/calendar.gd")
const LevelUp := preload("res://src/client/ui/hud/level_up.gd")

## The groups: icon, name and their effects. An effect is [kind, name, what]:
## "hold" a switch, `what` [owner, key, value] (owner "view", "air", "sky", "body", "fade": the HUD left alone),
##  or ["scene", a `hold_…` of Effects, true or how far from the player it stands], or ["pin", a pin of Sky, value];
## "once" a button, `what` the name of the method of this window that plays it;
## "death" the death's looks (DeathFx.LOOKS), a button each, lit while shown;
## "cards" how a collectible card of each grade is put together (CardMaking), a button each;
## "rare" the rare phenomena: a button for each that comes and goes by itself, a switch for each that lasts and for a forest fire.
const GROUPS := [
	["star", "[sfx_rare]", [["rare", "", null]]],
	["sun", "[sfx_nature]", [
		["once", "[sfx_heat_lightning]", "_heat_lightning"],
		["hold", "[sfx_aurora]", ["air", "aurora", 1.0]], ["hold", "[sfx_rainbow]", ["air", "rainbow", 1.0]],
		["hold", "[sfx_fall_bow]", ["scene", "hold_fall_bow", Vector3(0.0, 0.0, -1.0)]],
		["hold", "[sfx_whirls]", ["scene", "hold_whirls", Vector3.ZERO]],
		["hold", "[sfx_wisps]", ["scene", "hold_wisps", true]],
		["hold", "[sfx_crater_fires]", ["scene", "hold_crater", Vector3.ZERO]],
		["hold", "[sfx_ash]", ["scene", "hold_ash", true]],
		["hold", "[sfx_rain_wall]", ["scene", "hold_wall", true]],
		["hold", "[sfx_land_steam]", ["scene", "hold_land_steam", true]],
		["hold", "[sfx_ground_blizzard]", ["scene", "hold_blown", true]],
		["hold", "[sfx_diamond_dust]", ["pin", "dust_pin", 1.0]],
		["hold", "[sfx_hoarfrost]", ["pin", "hoar_pin", 1.0]], ["hold", "[sfx_dew]", ["pin", "dew_pin", 1.0]]]],
	["moon_new", "[sfx_death]", [["death", "", null]]],
	["person", "[sfx_body]", [
		["once", "[sfx_hurt_light]", "_hurt_light"], ["once", "[sfx_hurt_hard]", "_hurt_hard"],
		["once", "[sfx_heal]", "_heal"], ["once", "[sfx_food]", "_food"],
		["hold", "[sfx_low_health]", ["body", "heart", 0.8]], ["hold", "[sfx_cold]", ["body", "cold", 1.0]]]],
	["storm", "[sfx_weather]", [
		["once", "[sfx_lightning]", "_lightning"], ["once", "[sfx_thunder]", "_thunder"],
		["hold", "[sfx_rain_drops]", ["air", "drops", 1.0]],
		["hold", "[sfx_frost]", ["air", "frost", 1.0]],
		["hold", "[sfx_fog]", ["sky", "fog", 1.0]], ["hold", "[sfx_blizzard]", ["sky", "blizzard", 1.0]],
		["hold", "[sfx_sand_storm]", ["sky", "sand", 1.0]], ["hold", "[sfx_heat_haze]", ["air", "heat", 1.0]],
		["hold", "[sfx_fire_heat]", ["air", "fire", 1.0]]]],
	["sleep", "[sfx_states]", [
		["hold", "[sfx_drowsy]", ["view", "sway", 1.0]], ["hold", "[sfx_dream]", ["view", "dream", 1.0]],
		["hold", "[sfx_visions]", ["view", "trip", 1.0]], ["hold", "[sfx_drunk]", ["view", "reel", 1.0]],
		["hold", "[sfx_spores]", ["view", "spores", 1.0]]]],
	["menu", "[sfx_interface]", [
		["once", "[sfx_level_up]", "_level_up"], ["once", "[sfx_shake]", "_shake"],
		["hold", "[sfx_menu_blur]", ["view", "menu_blur", true]],
		["hold", "[sfx_idle_faded]", ["fade", "faded", true]], ["hold", "[sfx_idle_clock]", ["fade", "aod", true]]]],
	["cards", "[sfx_card_made]", [["cards", "", null]]],
]
## The death's looks by name, in the order of DeathFx.LOOKS.
const LOOK_NAMES := {
	"light": "[sfx_look_light]", "dust": "[sfx_look_dust]", "sepia": "[sfx_look_sepia]",
	"flowers": "[sfx_look_flowers]", "ghost": "[sfx_look_ghost]", "rings": "[sfx_look_rings]",
	"night": "[sfx_look_night]", "moths": "[sfx_look_moths]", "leaves": "[sfx_look_leaves]",
	"snow": "[sfx_look_snow]", "stars": "[sfx_look_stars]", "fog": "[sfx_look_fog]",
}
## The whales that may be called, by kind (Whales.KINDS).
const WHALES := {"humpback": "[sfx_humpback]", "sperm": "[sfx_sperm_whale]"}
## The death's looks a row, and the buttons a row of the ones played once.
const LOOKS_ROW := 3
const ONCE_ROW := 2
## The window's most height, a share of the screen's: the world above stays in sight.
const MOST_SHARE := 0.42

signal closed

var game
var _scroll: ScrollContainer
var _list: VBoxContainer
## The death's look buttons by look, and the look shown ("" none).
var _looks := {}
var _look := ""
## The switches by [owner, key].
var _switches := {}
## The switches of the phenomena held, by id.
var _rare := {}
## The forest fire's switch, and how long (seconds) it waits before it shows again what burns: a tap is answered by then.
var _fire: Button
var _fire_wait := 0.0
const FIRE_LOOK := 0.5
const FIRE_ANSWER := 1.5


func _init(g) -> void:
	game = g


func _ready() -> void:
	# No shade: the world is what is looked at.
	backdrop = Color(0, 0, 0, 0)
	build("[screen_effects]", 6, Kit.WIDTH)
	# Taps beside the panel reach the game.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list = Kit.column(4)
	_scroll = Kit.scroll(_list)
	box.add_child(_scroll)
	for g: Array in GROUPS:
		_list.add_child(Kit.section(g[0], "", g[1]))
		# The ones played once first, then the switches.
		var once := []
		for e: Array in g[2]:
			if e[0] == "once":
				once.append([e[1], Callable(self, e[2])])
			elif e[0] == "rare":
				_list.add_child(Kit.note("[sfx_rare_note]" if _may_call() else "[cheats_you_may_not]"))
				once.append_array(_rare_calls())
		_once_rows(once)
		for e: Array in g[2]:
			match e[0]:
				"death":
					_death_rows()
				"cards":
					_card_rows()
				"rare":
					_rare_switches()
				"hold":
					var s := Kit.check(e[1])
					s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					s.toggled.connect(_hold.bind(e[2]))
					_switches[e[2]] = s
					_list.add_child(s)
	box.add_child(Kit.button("[sfx_all_off]", all_off))
	show_fitted()


## The death's looks: a button each, LOOKS_ROW a row; a tap shows the look, a second
## tap on it lets it go.
func _death_rows() -> void:
	var grid := GridContainer.new()
	grid.columns = LOOKS_ROW
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	for look: String in DeathFx.LOOKS:
		var b := Kit.button(LOOK_NAMES.get(look, look), show_death.bind(look))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_looks[look] = b
		grid.add_child(b)
	_list.add_child(grid)


## A card of each grade put together on the whole screen, any of them; the album stays as it is.
func _card_rows() -> void:
	var grid := GridContainer.new()
	grid.columns = LOOKS_ROW
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	for g in Cards.GRADE_NAMES.size():
		var b := Kit.button(Cards.GRADE_NAMES[g], make_card.bind(g))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	_list.add_child(grid)


func make_card(grade: int) -> void:
	if not Cards.ALL.is_empty():
		game.hud.show_card(Cards.ALL.pick_random().id, grade, 1)


## Whether this player may call something into the world they are in (Settings.may_cheat).
func _may_call() -> bool:
	return game.settings.may_cheat()


## What is called once: the phenomena that wait for their hour (a meteorite, an eclipse) and the whales; [name, what the
## button does, whether it works] each.
func _rare_calls() -> Array:
	var out := []
	for r: Dictionary in Phenomena.ALL:
		if Phenomena.waits(r) > 0.0:
			out.append([r.title, game.settings.set_phenomenon.bind(r.id), _may_call()])
	for kind: String in WHALES:
		out.append([WHALES[kind], call_whale.bind(kind), _may_call()])
	return out


## A whale of `kind` comes to this player's boat; the server says why if it cannot.
func call_whale(kind: String) -> void:
	game.settings.send_cheats({"whale": kind})


## The phenomena that last some days: a switch each, on while the world holds it (one at a time, Calendar.pin).
func _rare_switches() -> void:
	for r: Dictionary in Phenomena.ALL:
		if Phenomena.waits(r) > 0.0:
			continue
		var s := Kit.check(r.title)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.disabled = not _may_call()
		s.toggled.connect(_hold_phenomenon.bind(r.id))
		_rare[r.id] = s
		_list.add_child(s)
	var calendar: Calendar = game.clock.calendar
	calendar.changed.connect(_show_rare)
	_show_rare()
	_fire = Kit.check("[core.guide.wildfire]", _burns())
	_fire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fire.disabled = not _may_call()
	_fire.toggled.connect(call_fire)
	_list.add_child(_fire)


## A forest fire a little way off the player, which holds as it burns and harms no tree, or every fire put out; the server
## says why if nothing catches.
func call_fire(on: bool) -> void:
	_fire_wait = FIRE_ANSWER
	game.settings.send_cheats({"wildfire": "near" if on else false})


func _burns() -> bool:
	var fires: Dictionary = game.effects.wildfire
	return not fires.is_empty()


func _process(delta: float) -> void:
	_fire_wait -= delta
	if _fire == null or _fire_wait > 0.0:
		return
	_fire_wait = FIRE_LOOK
	if _fire.button_pressed != _burns():
		_fire.show_value(_burns())


func _hold_phenomenon(on: bool, id: String) -> void:
	game.settings.set_phenomenon(id if on else "")


## The phenomenon the world holds, "" for none.
func _held_phenomenon() -> String:
	var calendar: Calendar = game.clock.calendar
	for p: Array in calendar.running:
		if p[1] == Calendar.PINNED:
			return p[0]
	return ""


func _show_rare() -> void:
	var held := _held_phenomenon()
	for id: String in _rare:
		_rare[id].show_value(id == held)


## The effects played once, ONCE_ROW buttons a row: [name, what it does, whether it works (true when left out)] each.
func _once_rows(effects: Array) -> void:
	var row: HBoxContainer = null
	for e: Array in effects:
		if row == null or row.get_child_count() >= ONCE_ROW:
			row = Kit.row(4)
			_list.add_child(row)
		var b := Kit.button(e[0], e[1])
		b.disabled = e.size() > 2 and not e[2]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	# A row left with one: a blank beside it keeps the button half wide.
	if row != null and row.get_child_count() < ONCE_ROW:
		var blank := Control.new()
		blank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(blank)


## Shows death look `look` over the living world (DeathFx.preview), or lets it go when it
## is the one shown.
func show_death(look: String) -> void:
	var fx = game.death_fx
	if fx == null:
		return
	var again := look == _look
	if fx.look != "":
		# The look shown goes at once, so the next starts from its beginning.
		fx.stop()
	fx.force = "" if again else look
	fx.preview = not again
	_look = "" if again else look
	for k: String in _looks:
		if k == _look:
			UiStyle.accent(_looks[k])
		else:
			UiStyle.plain(_looks[k])


## Holds effect `what` ([owner, key, value]) on while `on`.
func hold(what: Array, on: bool) -> void:
	_hold(on, what)
	if _switches.has(what):
		_switches[what].show_value(on)


func _hold(on: bool, what: Array) -> void:
	match what[0]:
		"scene":
			# A point: it stays where the player stood as it was turned on.
			var to: Variant = on
			if what[2] is Vector3:
				to = game.player.position + what[2] if on else Vector3.INF
			game.effects.call(what[1], to)
			return
		"pin":
			game.sky.set(what[1], what[2] if on else -1.0)
			game.sky.slow_now = true
			return
	var owner = _owner(what[0])
	if owner == null:
		return
	if on:
		owner.held[what[1]] = what[2]
	else:
		owner.held.erase(what[1])


## The node holding the effects of `key`.
func _owner(key: String) -> Object:
	match key:
		"view":
			return game.view
		"air":
			return game.effects.air if game.effects != null else null
		"sky":
			return game.sky
		"body":
			return game.hud.feedback if game.hud != null else null
		"fade":
			return game.hud.fader if game.hud != null else null
	return null


func _hurt_light() -> void:
	game.hud.show_body("hurt", 3)


func _hurt_hard() -> void:
	game.hud.show_body("hurt", 20)


func _heal() -> void:
	game.hud.show_body("heal", 10)


func _food() -> void:
	game.hud.show_body("food", 10)


## A lightning a few steps from the player: its flash, its bolt and its thunder.
func _lightning() -> void:
	game.sky.struck(game.player.position + Vector3(3.0, 0.0, -2.0))


## A flash of a thunderstorm still far off, without a sound.
func _heat_lightning() -> void:
	game.sky.flash_afar()


## A far thunder with no flash: its roll and the picture's shake (Nature.thunder).
func _thunder() -> void:
	if game.sound != null and game.sound.nature != null:
		game.sound.thunder(0.5)
	else:
		game.view.shake(3.0, 0.9)


## A new level's gold edges and stars (LevelUp).
func _level_up() -> void:
	game.hud.glow(LevelUp.GOLD, LevelUp.GLOW_FADE)
	game.effects.level_sparks(game.player.position)


## The picture shaken as by a hard hit.
func _shake() -> void:
	game.view.shake(4.0)


## Every held effect let go, the death's look too, and what the world holds of the rare phenomena.
func all_off() -> void:
	_let_go()
	var calendar: Calendar = game.clock.calendar
	if _may_call() and (_held_phenomenon() != "" or calendar.eclipse_runs()):
		game.settings.set_phenomenon("")
	if _may_call() and _burns():
		call_fire(false)


## The effects of this screen alone let go: the world keeps what was called into it.
func _let_go() -> void:
	for what: Array in _switches:
		hold(what, false)
	if _look != "":
		show_death(_look)


func close() -> void:
	_let_go()
	closed.emit()
	queue_free()


func back() -> void:
	close()


## The list no taller than MOST_SHARE of the screen, less the window's other rows.
func layout(_screen: Vector2) -> void:
	var rows := _list.get_combined_minimum_size().y
	var most := floorf(get_parent().size.y / drawn * MOST_SHARE) - 2 * Kit.BUTTON_H - 40
	_scroll.custom_minimum_size.y = clampf(rows, 80.0, maxf(80.0, most))


## Placed as every window, then down at the screen's bottom.
func fit() -> void:
	super.fit()
	var s := panel.size * panel.scale
	panel.position.y = floorf(get_parent().size.y - s.y - MARGIN)
