extends Node3D
## The text of the signs (Placed.is_sign, decision 183) shown over them to those within
## Placed.SIGN_READ cells of a sign, drawn like the notices (HudMessages.toast): the same
## framed panel and letters, over the interface, its bottom middle at the sign's top as
## it is on the screen. A panel for each sign written, shown while the player is near
## (looked for a few times a second; the nearest only) and moved with the view each frame. A sign written
## anew or turned comes back as a thing placed anew (Placed.write), so the panel follows
## the records the copy of the things (RemotePlaced) tells of. `game` is the Main node.
## While a sign's window is open, none shows. A cross (Placed.is_grave) shows who died
## there the same way (DeathWords.grave_text), in the language in use; a trophy board its fish, its
## weight and its angler (trophy_text, backlog 2г item 16). A death's sack (Items.SACK with who
## died there, its sixth, Character.grave_of) tells the same as the cross that will stand there,
## while it lies (2о item 6): one panel, over the nearest sack within SACK_READ, looked for in the
## world's drops (WorldData.drops) of the chunks round the player. The setting «Кто здесь погиб»
## (`death_words`, show_deaths) hides the words of both.

const Placed := preload("res://src/shared/game/placed/placed.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const DeathWords := preload("res://src/client/common/death_words.gd")
const Items := preload("res://src/shared/content/items.gd")
const BarkHang := preload("res://src/client/view/models/bark_hang.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")

const CELL := WorldData.CELL
## How far over the sign's top the panel's bottom stands (world units up the picture, as many at any tilt of the camera).
const TEXT_OVER := 0.12
## How high a sack lying stands (world units): its panel stands over that.
const SACK_TOP := 0.7 * CELL
## Within how many cells a death's sack tells who died there: farther than a sign's words, as the feet
## take a sack within ActionsGather.PICKUP (3.2 cells) and its words would never be seen.
const SACK_READ := 8.0
## Seconds between looks at which signs are near.
const LOOK_EVERY := 0.15

var game
## The panels of the signs written by what names them (Placed.key_at): {"e": the record, "panel":
## PanelContainer, "at": the middle of the sign's top, "mid": its middle (world)}.
var signs := {}
## The layer the panels are on: the whole interface, under its other parts.
var _layer: Control
var _clock := 0.0
## Whether the crosses and the sacks of deaths tell who died there (the setting `death_words`, read
## at each look).
var show_deaths := true
## The panel over the nearest sack of a death within reach (made when first needed), the sack it
## tells of ([] none) and the middle of its top (world units).
var _sack_panel: PanelContainer
var _sack: Array = []
var _sack_at := Vector3.ZERO


## `g` is the Main node (null in a unit test that gives only what it reads).
func _init(g = null) -> void:
	game = g


## Shows the signs of `placed` (the client's copy of the things) as they come and go.
func watch(placed) -> void:
	placed.added.connect(_on_added)
	placed.removed.connect(_on_removed)
	placed.renewed.connect(_on_renewed)
	for e: Dictionary in placed.things:
		_on_added(e)


func _layer_made() -> Control:
	if _layer == null:
		_layer = Control.new()
		_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		game.hud.add_child(_layer)
		game.hud.move_child(_layer, 0)
	return _layer


func _exit_tree() -> void:
	if _layer != null:
		_layer.queue_free()
		_layer = null
		_sack_panel = null


func _on_added(e: Dictionary) -> void:
	var grave := Placed.is_grave(e) and e.get("grave") is Dictionary
	var trophy := trophy_text(e)
	if not grave and trophy == "" and (not Placed.is_sign(e) or e.get("text", "") == ""):
		return
	_on_removed(e)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := UiStyle.label(DeathWords.grave_text(e.grave) if grave else trophy if trophy != "" else Lang.written(e.text))
	# The sign's words as written (a line that is a key, a bot's, in the language); a
	# cross's are put in the language already.
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	panel.visible = false
	_layer_made().add_child(panel)
	var mid := Placed.center(e) + BarkHang.off_of(game.placed, e)
	var at := Vector3(mid.x, (e.cell.y + _top(e)) * CELL, mid.z)
	signs[e.key] = {"e": e, "panel": panel, "at": at, "mid": mid}


## Thing `e` known from afar was told in full (who died under a cross, what hangs on a trophy board; a sign's words were
## known).
func _on_renewed(e: Dictionary, _whose: bool) -> void:
	if not Placed.is_sign(e):
		_on_removed(e)
		_on_added(e)


## Thing `e` hung on a trunk is drawn in another place now (Props.rehung): its words go with it.
func renew(e: Dictionary) -> void:
	_on_added(e)


## What trophy board `e` tells over it in the language in use: «Pike · 3.40 kg · angler», of a beast's trophy its size;
## "" for an empty board or another thing.
static func trophy_text(e: Dictionary) -> String:
	var on := Placed.trophy_of(e)
	if on.is_empty():
		return ""
	var title := Lang.t(Items.title(on.fish))
	if Specimens.of_beast(on.fish):
		var line := Specimens.line(on.fish, Placed.trophy_line(on))
		return title if line == "" else title + " · " + line
	if on.angler == "":
		return Lang.f("[trophy_weight]", [title, on.grams / 1000.0])
	return Lang.f("[trophy_weight_by]", [title, on.grams / 1000.0, on.angler])


func _on_removed(e: Dictionary) -> void:
	var one: Dictionary = signs.get(e.key, {})
	if one.is_empty():
		return
	one.panel.queue_free()
	signs.erase(e.key)


## How many cells high sign `e` stands: the top of its solid boxes.
func _top(e: Dictionary) -> float:
	var top := 1.0
	for box in game.placed.boxes_of(e):
		for b: AABB in (box if box is Array else [box]):
			top = maxf(top, b.end.y)
	return top


func _process(delta: float) -> void:
	# Awake all the time: a sack of a death may come to lie near at any moment (_look).
	_clock += delta
	if _clock >= LOOK_EVERY:
		_clock = 0.0
		_look()
	if _layer == null:
		return
	var t := _layer.get_global_transform()
	for cell in signs:
		var one: Dictionary = signs[cell]
		_place(one.panel, one.at, t)
	if _sack_panel != null:
		_place(_sack_panel, _sack_at, t)


## Puts `panel`, when shown, with its bottom middle TEXT_OVER over where world point `at` is on the screen.
func _place(panel: PanelContainer, at: Vector3, t: Transform2D) -> void:
	if panel.visible:
		panel.reset_size()
		var on: Vector2 = (game.view.screen_of(at + PixelView.up_drawn(TEXT_OVER)) - t.origin) / t.get_scale()
		panel.position = (on - Vector2(panel.size.x * 0.5, panel.size.y)).floor()


## Shows the panel of the sign nearest the player within reach, only it: among crosses or
## signs a cell or two apart the panels would lie over each other.
func _look() -> void:
	if game == null or game.player == null or game.world == null or game.hud == null:
		return
	var p: Vector3 = game.player.position
	if game.get("settings") != null:
		show_deaths = bool(game.settings.value("death_words", true))
	var reach := Placed.SIGN_READ * CELL
	# A sign's window shows the text itself (and the panels would show over its shade).
	# Nor over one's own body: the death screen says it all (DeathScreen).
	var open: bool = game.hud.sign_window != null or game.get("character") != null and game.character.is_dead()
	var nearest: Variant = null
	var best := INF
	if not open:
		for cell in signs:
			if not show_deaths and Placed.is_grave(signs[cell].e):
				continue
			var d: Vector3 = signs[cell].mid - p
			var flat := Vector2(d.x, d.z).length()
			if flat <= reach and absf(d.y) <= reach and flat < best:
				best = flat
				nearest = cell
	var sack := near_sack(game.world.drops, p, SACK_READ * CELL) if show_deaths and not open else []
	if not sack.is_empty() and Vector2(sack[1].x - p.x, sack[1].z - p.z).length() < best:
		nearest = null
		_show_sack(sack)
	else:
		_show_sack([])
	for cell in signs:
		signs[cell].panel.visible = nearest != null and cell == nearest


## The death's sack (Items.SACK with who died there, its sixth) nearest `p` (world units) among
## `drops` (WorldData.drops), within `reach` across and up or down; [] for none.
static func near_sack(drops: Dictionary, p: Vector3, reach: float) -> Array:
	var found: Array = []
	var best := INF
	var from := WorldData.chunk_key(floori((p.x - reach) / CELL), floori((p.z - reach) / CELL))
	var to := WorldData.chunk_key(floori((p.x + reach) / CELL), floori((p.z + reach) / CELL))
	for kx in range(from.x, to.x + 1):
		for kz in range(from.y, to.y + 1):
			for d: Array in drops.get(Vector2i(kx, kz), []):
				if d[0] != Items.SACK or d.size() < 6 or not d[5] is Dictionary or not d[1] is Vector3:
					continue
				var to_it: Vector3 = d[1] - p
				var flat := Vector2(to_it.x, to_it.z).length()
				if flat <= reach and absf(to_it.y) <= reach and flat < best:
					best = flat
					found = d
	return found


## Shows the panel over sack `d` (near_sack), or hides it for [].
func _show_sack(d: Array) -> void:
	if d.is_empty():
		if _sack_panel != null:
			_sack_panel.visible = false
		return
	if _sack_panel == null:
		_sack_panel = PanelContainer.new()
		_sack_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := UiStyle.label("")
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_sack_panel.add_child(label)
		_layer_made().add_child(_sack_panel)
	if d != _sack:
		_sack = d
		(_sack_panel.get_child(0) as Label).text = DeathWords.grave_text(d[5])
		_sack_at = (d[1] as Vector3) + Vector3(0.0, SACK_TOP, 0.0)
	_sack_panel.visible = true
