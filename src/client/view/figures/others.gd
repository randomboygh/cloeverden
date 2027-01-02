extends Node3D
## The other players on the screen (plan/architecture/server.md, С3.3): a figure for
## each (the player's own sprite, player.gd, holding what its hands hold and swinging
## the works it does), drawn between the server's snapshots of it (Protocol.PEOPLE, 20
## a second over a socket) DELAY seconds behind them, so it walks smoothly, and its
## name over its head. One the server stops telling of (PERSON_GONE: out of the zone or
## the world, into the dark) goes; a member of the player's team has the name in the team's colour
## (the entry's last field). A figure comes into sight and goes out of it in SHOW_TIME seconds (dissolved by a dither,
## Player.unseen), one going out still walking on. In the dark the server tells of others only as near as they can be made
## out (Sight, decision 244), and of one who is but a shape without a name: no name hangs over it, nor is there one to
## tap. A name, the balloon and the marks over the head do not show either while something drawn hides the player from
## the eye, a roof, a wall, the ground (_hidden; the leaves of a crown only past LEAVES_NEAR), but for the player's own
## team: they were a way to find people through walls. A line one says in the chat (HEARD) hangs over the name SAY_TIME
## seconds in a balloon; a line the player says hangs so over their own head (no name
## there: the balloon's tail points at the head). The name and the balloon are the interface's own letters (like
## the signs' text, SignLabels), on a layer under the rest of it, put at the head's place
## on the screen each frame, whole pixels. A light one holds (a torch, a candle, a
## lantern: an item with `light`) burns in their hand, its flames there and, for the
## OTHER_LIGHTS of them nearest the player, its light round them as the player's own
## torch lights (Sky), with shadows as its: drawn (FireShadows) and from «высокое» real
## (Effects.pick_shadow_fires), of all but the other players. Their feet leave on the ground what the player's own do
## (Footfalls): boot prints, the marks of their jumps, on skates lines in the ice, gliding between two pushes, and, in deep
## snow, the trail that eases walking (WorldData.tread), so everyone sees and walks everyone's tracks. `game` is the Main
## node (its `hands` gives the looks of the things held, `tracks`, `world`, `clock`).

const PlayerScript := preload("res://src/client/view/figures/player.gd")
const Figure := preload("res://src/client/view/figures/figure.gd")
const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const SpriteOutline := preload("res://src/client/view/figures/sprite_outline.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Duels := preload("res://src/shared/game/people/duels.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const Items := preload("res://src/shared/content/items.gd")
const SkyView := preload("res://src/client/view/light/sky.gd")
const TreeHits := preload("res://src/client/view/effects/tree_hits.gd")
const Presence := preload("res://src/shared/game/player/presence.gd")
const Gestures := preload("res://src/shared/game/people/gestures.gd")
const Footfalls := preload("res://src/client/world/footfalls.gd")

const CELL := WorldData.CELL
## Seconds behind the server's snapshots the figures are drawn.
const DELAY := 0.1
## The shortest flight of another's shot drawn (world units).
const SHOT_LEAST := 0.9
## Snapshots kept of each: the two round the time drawn, and a couple after.
const KEPT := 4
## The name's height in world pixels (for the gesture's icon over it), and how high over
## the body's height (Body.HEIGHT) its bottom stands, world units: two pixels over the
## top of the figure's head.
const NAME_SIZE := 8
const NAME_OVER := 0.275
## How near a tap's ray passes a figure to pick it, in world units.
const PICK_REACH := 0.4
## Seconds a figure takes to come into sight and to go out of it (the user's pick 2026-12-22), and a name to come and go
## where its player steps from behind something, or is known now and was a shape before.
const SHOW_TIME := 0.5
const NAME_TIME := 0.25
## Seconds between two looks at whether something hides a player on the screen (or within SCREEN_EDGE interface pixels
## of it); two in a row must find so before the name goes: a post walked past does not make it blink.
const LOOK_EVERY := 0.2
const SCREEN_EDGE := 100.0
## Within how many cells of the player the leaves of a crown hide no name.
const LEAVES_NEAR := 10.0
## Where the eye looks for one: at the head and at either side of the chest (world units over the feet and off the
## body's middle), so a trunk or a post no wider than the body does not hide them.
const HEAD := Body.HEIGHT * CELL * 0.9
const CHEST := Body.HEIGHT * CELL * 0.55
const CHEST_SIDE := 0.55 * CELL
## One gone out of sight walks on as fast as they went, when the server told of a step within this many seconds before,
## at most this fast (world units a second).
const STEP_LATELY := 0.25
const FASTEST := 6.0
## UI pixels between the clock and the time under a name (Presence).
const CLOCK_GAP := 2.0
## Between the marks before a name (the shield, Protocol.SAFE; the sign of a hidden player, Hidden) and the name.
const MARK_GAP := 2.0
## Seconds a line said shows over the head, and how wide its balloon wraps (UI px).
const SAY_TIME := 6.0
const SAY_WIDTH := 150
## The balloon is a light paper with dark words and a tail to the speaker, unlike the
## dark panels of the notices and the signs, drawn in whole pixels as they are
## (UiStyle.balloon).
const BALLOON := Color("#f3e7cc")
## The name of one the player hid.
const HUSHED := Color("#b4b0a8")
const BALLOON_INK := Color("#2a1d12")
## How many of the others' lights in hand light the world at once, the nearest the
## player's: each is one more omni light on the meshes round it (at most 32 in all).
const OTHER_LIGHTS := 3
## Seconds between changes of their lights' flicker.
const FLICKER_TIME := 0.09
## Between a place told in the air and one on the ground, the feet are down this near the second (cells up).
const TOUCH := 0.1
static var _balloon_box: StyleBox

var game
## The performance statistics (PerfPanel), told how long the figures take a frame.
var perf
## id -> {"figure": PlayerScript, "label": Label (the name), "time": Label (how long they
## have not looked at the game, `minutes` it says), "clock": the clock before
## that time, "line": PanelContainer (the balloon of what they said, its Label "said", "until" it goes), "head": the point over the
## head (world), "snaps": [[time, entry], …],
## "work_n": the last work count shown, "hands": the hands shown, "left|right|active",
## "gear": what is worn and the looks shown, "light": the brightest light in their hands ("" none),
## "worn": the glowing thing they wear (Items.worn_light, "" none), shown when no light is held,
## "two": a light in each hand, "flames": the flames of the lights in their hands,
## made the first time they hold one, "flicker": their light's flicker now,
## "feet": what their feet leave on the ground (Footfalls),
## "col": the column their feet were last in (for the snow's trail),
## "born": the second they came into sight, "gone": the second they went out of it (INF: they are in it), by which the
## figure shows (_shown),
## "told": why they do not look at the game and since when, as last told,
## "mate": of the player's own team, "safe": nobody may hit them now (Protocol.SAFE), told by "shield" before the name and
## by "contour", the blue line round the figure (null while there is none),
## "hushed": the player hid them (Hidden), told by a paler name and "hush", the sign before it,
## "known": the player knows their name now (not a shape in the dark),
## "behind": how many looks in a row found something hiding them, "look_at": the second of the next one,
## "name": how much of the name shows, 0..1}
var people := {}
## Those gone out of sight whose figures are not gone yet, as in `people`.
var _leaving: Array[Dictionary] = []
## The second the names were last placed at.
var _placed_at := 0.0
var _flicker_clock := 0.0
## Some light in the others' hands was handed to Effects.other_torches (taken back once nobody is shown).
var _torches_told := false
var _rng := RandomNumberGenerator.new()
## The layer the names and the balloons are on: the whole interface, under its other parts.
var _layer: Control
## The balloon over the player's own head: "line", "said", "tail", "until" as an entry of
## `people` (made the first time they speak).
var _own := {}


## `g` is the Main node (null in a unit test that gives only what it reads).
func _init(g = null) -> void:
	game = g


## Takes the whole entries of the players that changed (Mirror makes them of PERSON and
## PEOPLE: the fields of the protocol's version 3).
func take_people(list: Array) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for e in list:
		if not e is Array or not e.size() in [13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 24, 25, 26, 27, 29, 30, 31, 32, 33] or not e[0] is int or not e[2] is Vector3 or not e[3] is Vector2i \
				or not e[4] is Array or e[4].size() != 2:
			continue
		var id: int = e[0]
		var one: Dictionary = people.get(id, {})
		if one.is_empty():
			one = _make(e[2])
			one.born = now
			people[id] = one
		one.snaps.append([now, e])
		while one.snaps.size() > KEPT:
			one.snaps.pop_front()
		# One who is but a shape now keeps the name they had while it goes (_place_label).
		one.known = str(e[1]) != ""
		if one.known and one.label.text != Duels.called(str(e[1])):
			one.label.text = Duels.called(str(e[1]))
		one.mate = e.size() > 14 and e[14] == true
		# One of the team is never hit by the player anyway.
		one.safe = not one.mate and e.size() > 26 and e[26] == true
		_take_presence(one, e)


## The shape shown as number `was` is player `id` (Protocol.PERSON's last field): the same figure goes on as theirs.
func known_as(was: int, id: int) -> void:
	if people.has(id):
		take_gone(was)
	elif people.has(was):
		people[id] = people[was]
		people.erase(was)


## Whether the player of entry `e` looks at the game (its last fields, Presence): their
## figure shows it, from the moment the server says on this device's clock (0: it does not say, of a shape in the dark).
func _take_presence(one: Dictionary, e: Array) -> void:
	var why: String = e[22] if e.size() > 23 and e[22] is String and e[22] in Presence.STATES else ""
	var f = one.figure
	var told := [why, float(e[23]) if why != "" and (e[23] is float or e[23] is int) else 0.0]
	if told == one.told:
		return
	one.told = told
	var now := Time.get_ticks_usec() / 1000000.0
	var since := now
	var clock = game.get("instruments").clock if game != null and game.get("instruments") != null else null
	if told[1] != 0.0 and clock != null:
		var local: float = clock.local_of(told[1])
		if not is_nan(local):
			since = minf(local, now)
	f.set_away(why, since)
	one.minutes = -1


## How far the player's body at `at` makes way out of the others in `delta` seconds, in
## cells (Body.parting, for its nudge): out of each on foot where they are drawn (afloat
## they sit in their vessels, which have hulls of their own).
func parting(at: Vector3, delta: float) -> Vector2:
	if people.is_empty():
		return Vector2.ZERO
	var near := []
	for id: int in people:
		var f = people[id].figure
		if f.riding == "" and people[id].rides == 0 and not people[id].snaps.is_empty():
			near.append([f.position, id])
	return Body.parting(at, near, delta)


## The server tells of player `id` no more: their light goes out at once, the figure as it came (_shown).
func take_gone(id: int) -> void:
	var one: Dictionary = people.get(id, {})
	if one.is_empty():
		return
	people.erase(id)
	var now := Time.get_ticks_msec() / 1000.0
	one.gone = maxf(now - (1.0 - _shown(one, now)) * SHOW_TIME, one.get("falls", -INF))
	one.figure.torch.visible = false
	for flame: CPUParticles3D in one.flames:
		flame.emitting = false
	_leaving.append(one)


## The blow that killed player `id` is on its way on the screen: their figure stands for `seconds` yet, though the server tells
## them gone at once (HurtFx).
func felled(id: int, seconds: float) -> void:
	if people.has(id):
		people[id].falls = Time.get_ticks_msec() / 1000.0 + seconds


## How much of `one` is in sight at `now` (seconds), 0..1: all of it SHOW_TIME seconds after it came, nothing as long
## after it went.
static func _shown(one: Dictionary, now: float) -> float:
	var came := clampf((now - float(one.born)) / SHOW_TIME, 0.0, 1.0)
	return came if one.gone == INF else clampf(1.0 - (now - float(one.gone)) / SHOW_TIME, 0.0, came)


static func _free(one: Dictionary) -> void:
	one.figure.queue_free()
	one.label.queue_free()
	one.time.queue_free()
	one.clock.queue_free()
	one.shield.queue_free()
	one.hush.queue_free()
	one.line.queue_free()
	for flame: CPUParticles3D in one.flames:
		flame.queue_free()


func _exit_tree() -> void:
	for one: Dictionary in people.values() + _leaving:
		for flame: CPUParticles3D in one.flames:
			flame.queue_free()
		one.flames = []
	_leaving.clear()
	_own = {}
	if _layer != null:
		_layer.queue_free()
		_layer = null


## Player `id` said `text` in the chat: it hangs over their head a while. The player's
## own id (the server's welcome) or -1 (single player) is the player themself.
func speak(id: int, text: String) -> void:
	var one: Dictionary = people.get(id, {})
	if id == -1 or game != null and game.link != null and id == game.link.my_id(-2):
		if _own.is_empty():
			_own = _make_line()
		one = _own
	# A shape in the dark is told of under another number, and one no more than that now keeps silent too: the line is in
	# the chat.
	if one.is_empty() or one.has("known") and not one.known:
		return
	var said: Label = one.said
	text = Lang.written(text)
	said.text = text
	# As wide as the words, wrapped at SAY_WIDTH.
	var wide: float = UiStyle.text_width(text)
	said.custom_minimum_size.x = minf(ceilf(wide), SAY_WIDTH)
	one.line.visible = true
	one.until = Time.get_ticks_msec() / 1000.0 + SAY_TIME


## The player whose figure the view ray from `origin` along `dir` (world units) passes
## nearest, within PICK_REACH of their body's middle line: [id, name], [] for none; not one whose name does not show
## (_named): a shape in the dark, one behind a wall.
func person_at(origin: Vector3, dir: Vector3) -> Array:
	var best := PICK_REACH
	var out := []
	var d := dir.normalized()
	for id in people:
		if not _named(people[id]):
			continue
		var f = people[id].figure
		var feet: Vector3 = f.position
		# The ray's point nearest the line of the body, the body's point nearest it.
		var best_here := INF
		for k in 5:
			var p := feet + Vector3(0.0, Body.HEIGHT * CELL * k / 4.0, 0.0)
			var t := maxf(0.0, (p - origin).dot(d))
			best_here = minf(best_here, (origin + d * t).distance_to(p))
		if best_here < best:
			best = best_here
			out = [id, people[id].label.text]
	return out


## The figures of the others shown now, those going out of sight too, for their shadows from the fires (Effects.follow_figures).
func sprites() -> Array:
	return (people.values() + _leaving).map(func(one: Dictionary) -> Node3D: return one.figure.sprite)


func _make(at: Vector3) -> Dictionary:
	var f = PlayerScript.new()
	# Others are gone at death: their sheets need no falls (Figure.falls).
	f.may_die = false
	f.position = at
	# Their body on the world, for the stumps they stand on (Player.place_sprite).
	f.body.world = game.world
	add_child(f)
	# The silhouette behind walls is the player's own.
	f.silhouette = false
	f.xray.visible = false
	# The icon of a gesture over the name.
	f.gesture_icon_high = NAME_OVER + float(NAME_SIZE + 4) / PixelView.PIXELS_PER_UNIT
	# The notes of their music rise from over the name, not through it.
	f.tune_high = NAME_OVER + float(NAME_SIZE) / PixelView.PIXELS_PER_UNIT
	# Not the player's layer (Effects.PLAYER_CASTERS, Player.TORCH_CASTERS take that one for the player's own): a layer
	# of the others, which their lights' real shadows leave out (Effects.OTHERS_TORCH_CASTERS).
	f.sprite.layers = PixelView.LAYER_OTHERS
	# Its light is hidden (the renderer skips it) but while they hold a light near the
	# player (_light_hands).
	f.torch.visible = false
	var label := UiStyle.label()
	# A name as the player wrote it, outlined to read over any ground.
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_color_override("font_outline_color", UiStyle.EDGE)
	label.add_theme_constant_override("outline_size", 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layer_made().add_child(label)
	# How long they have not looked at the game, under the name (Presence).
	var time := UiStyle.label()
	time.add_theme_color_override("font_color", UiStyle.MUTED)
	time.add_theme_color_override("font_outline_color", UiStyle.EDGE)
	time.add_theme_constant_override("outline_size", 4)
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time.visible = false
	_layer_made().add_child(time)
	# Before the time, a clock.
	var clock := TextureRect.new()
	clock.texture = UiStyle.outlined(UiStyle.icon("clock"))
	clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock.visible = false
	_layer_made().add_child(clock)
	# Before the name, a shield: nobody may hit them now (a newcomer, one just back to life).
	var shield := TextureRect.new()
	shield.texture = UiStyle.outlined(UiStyle.icon("shield"))
	shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield.visible = false
	_layer_made().add_child(shield)
	# So is a crossed-out line of chat: the player hid them.
	var hush := TextureRect.new()
	hush.texture = UiStyle.outlined(UiStyle.icon("hidden"))
	hush.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hush.visible = false
	_layer_made().add_child(hush)
	var out := _make_line()
	out.merge({"figure": f, "label": label, "time": time, "clock": clock, "shield": shield, "hush": hush, "minutes": -1, "head": at,
		"snaps": [], "work_n": -1, "hands": "", "gear": "", "light": "", "worn": "", "two": false,
		"rides": 0, "steed": 0, "flames": [], "flicker": 1.0, "feet": Footfalls.new(game.tracks),
		"col": Vector2i(floori(at.x / CELL), floori(at.z / CELL)), "born": -INF, "gone": INF, "told": ["", 0.0],
		"mate": false, "safe": false, "hushed": false, "contour": null, "known": false, "behind": 0, "look_at": -INF, "name": 0.0, "loaded": ""})
	return out


## A balloon of what one says, hidden: "line" (the box), "said" (its words), "tail".
func _make_line() -> Dictionary:
	var line := PanelContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_stylebox_override("panel", _balloon())
	# The tail under the balloon, pointing at the name (placed in _place_labels).
	var tail := Sprite2D.new()
	tail.texture = UiStyle.balloon_tail(BALLOON, UiStyle.EDGE)
	tail.centered = false
	line.add_child(tail)
	var said := UiStyle.label()
	said.add_theme_color_override("font_color", BALLOON_INK)
	said.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_child(said)
	line.visible = false
	_layer_made().add_child(line)
	return {"line": line, "said": said, "tail": tail, "until": 0.0}


func _layer_made() -> Control:
	if _layer == null:
		_layer = Control.new()
		_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		if game != null and game.hud != null:
			game.hud.add_child(_layer)
			game.hud.move_child(_layer, 0)
		else:
			add_child(_layer)
	return _layer


## The balloon's box, made once: light, its corners cut in pixel steps, a dark edge.
static func _balloon() -> StyleBox:
	if _balloon_box == null:
		_balloon_box = UiStyle.balloon(BALLOON, UiStyle.EDGE)
	return _balloon_box


## Puts the names and the balloons at the heads' places on the screen.
func _place_labels() -> void:
	if _layer == null or game == null or game.view == null:
		return
	var t := _layer.get_global_transform()
	var now := Time.get_ticks_msec() / 1000.0
	var passed := now - _placed_at
	_placed_at = now
	for one: Dictionary in people.values() + _leaving:
		_place_label(one, (game.view.screen_of(one.head) - t.origin) / t.get_scale(), now, passed)
	# The player's own, over their head where a name would stand.
	if not _own.is_empty() and _own.line.visible and game.player != null:
		var head: Vector3 = game.player.position + PixelView.up_drawn(Body.HEIGHT * CELL + NAME_OVER)
		var at: Vector2 = (game.view.screen_of(head) - t.origin) / t.get_scale()
		_place_line(_own, at.x, floorf(at.y), now)


## Puts the name of `one`, the time under it and the balloon over it at their head's place on the layer, `at`, as much
## of them as shows (_named) `passed` seconds after the last time.
func _place_label(one: Dictionary, at: Vector2, now: float, passed: float) -> void:
	var anew := false
	if now >= one.look_at and Rect2(Vector2.ZERO, _layer.size).grow(SCREEN_EDGE).has_point(at):
		# One just come into sight or onto the screen shows as the first look finds them: nobody comes with their name
		# through a wall.
		anew = now - float(one.look_at) > LOOK_EVERY
		one.look_at = now + LOOK_EVERY
		if one.mate or not _hidden(one.figure.position):
			one.behind = 0
		else:
			one.behind = 2 if anew else one.behind + 1
	var to := 1.0 if _named(one) else 0.0
	one.name = to if anew else move_toward(one.name, to, passed / NAME_TIME)
	one.figure.marks_off = one.behind >= 2
	var share := float(one.name) * _shown(one, now)
	var label: Label = one.label
	label.visible = share > 0.0
	var ink := Color(UiStyle.TEAM if one.mate else (HUSHED if one.hushed else Color.WHITE), share)
	for part: CanvasItem in [label, one.time, one.clock, one.shield, one.hush, one.line]:
		var tint := ink if part == label else Color(1.0, 1.0, 1.0, share)
		if part.modulate != tint:
			part.modulate = tint
	one.shield.visible = one.safe and share > 0.0
	one.hush.visible = one.hushed and share > 0.0
	if share <= 0.0:
		one.time.visible = false
		one.clock.visible = false
		return
	label.reset_size()
	label.position = (at - Vector2(label.size.x * 0.5, label.size.y)).floor()
	if _time_shown(one):
		# The name goes up over the time away.
		# The clock and the time in a row under it, the row's middle under the name's.
		var time: Label = one.time
		var clock: TextureRect = one.clock
		time.reset_size()
		clock.reset_size()
		var wide := clock.size.x + CLOCK_GAP + time.size.x
		time.position = (at - Vector2(wide * 0.5 - clock.size.x - CLOCK_GAP, time.size.y)).floor()
		clock.position = Vector2(floorf(at.x - wide * 0.5), floorf(at.y - time.size.y * 0.5 - clock.size.y * 0.5))
		label.position.y -= time.size.y
	# The marks and the name in a row, its middle over the head.
	var left := 0.0
	for mark: TextureRect in [one.shield, one.hush]:
		if mark.visible:
			mark.reset_size()
			label.position.x += floorf((mark.size.x + MARK_GAP) * 0.5)
			left += mark.size.x + MARK_GAP
	left = label.position.x - left
	for mark: TextureRect in [one.shield, one.hush]:
		if mark.visible:
			mark.position = Vector2(left, floorf(label.position.y + (label.size.y - mark.size.y) * 0.5))
			left += mark.size.x + MARK_GAP
	_place_line(one, at.x, label.position.y, now)


## Whether the name of `one` is to show: the player knows it, and nothing hides them (_hidden) or they are on the
## player's own team.
static func _named(one: Dictionary) -> bool:
	return one.known and (one.mate or one.behind < 2)


## Whether something drawn hides one standing at `feet` from the eye: a roof over them, a wall, the ground, a crown far
## off. Of what the view cuts away nothing hides (ChunkStreamer.covered).
func _hidden(feet: Vector3) -> bool:
	if game.chunks == null:
		return false
	var leaves: bool = game.player == null or feet.distance_to(game.player.position) > LEAVES_NEAR * CELL
	var side := Vector3(PixelView.right.x, 0.0, PixelView.right.y) * CHEST_SIDE
	var chest := feet + Vector3(0.0, CHEST, 0.0)
	for p: Vector3 in [feet + Vector3(0.0, HEAD, 0.0), chest + side, chest - side]:
		if not game.chunks.covered(p, leaves):
			return false
	return true


## Whether the time `one` has not looked at the game shows under their name, after a clock
## (left alone or gone from the game Presence.TIMER_AFTER seconds): its words change once a
## minute.
func _time_shown(one: Dictionary) -> bool:
	var f = one.figure
	var time: Label = one.time
	var gone: float = Time.get_ticks_usec() / 1000000.0 - f.away_since
	var shown: bool = (f.away == "idle" or f.away == "hidden") and gone >= Presence.TIMER_AFTER
	time.visible = shown
	one.clock.visible = shown
	if not shown:
		return false
	var minutes := maxi(1, floori(gone / 60.0))
	if minutes != one.minutes:
		one.minutes = minutes
		time.text = Lang.line("[min]", [minutes]) if minutes < 60 else Lang.line("[h_min]", [minutes / 60, minutes % 60])
	return true


## Puts the balloon of `one` (if it shows, till its time is up) with its middle at `x`, its
## tail's tip over `top` (layer units).
func _place_line(one: Dictionary, x: float, top: float, now: float) -> void:
	var line: PanelContainer = one.line
	if not line.visible:
		return
	line.visible = now < one.until
	line.reset_size()
	var tail_h := float(UiStyle.BALLOON_TAIL / 2)
	line.position = (Vector2(x - line.size.x * 0.5, top - line.size.y - tail_h - 1.0)).floor()
	one.tail.position = Vector2(floorf(line.size.x * 0.5) - UiStyle.BALLOON_TAIL / 2, line.size.y - 1.0)


func _process(delta: float) -> void:
	if game.player != null:
		game.player.bears = game.character.carries != 0 and people.has(game.character.carries)
	if people.is_empty() and _leaving.is_empty():
		if _torches_told and game.effects != null:
			game.effects.other_torches = []
			_torches_told = false
		if not _own.is_empty() and _own.line.visible:
			_place_labels()
		return
	var t := Time.get_ticks_usec()
	var now := Time.get_ticks_msec() / 1000.0
	for one: Dictionary in people.values():
		_draw(one, now, delta)
	for i in range(_leaving.size() - 1, -1, -1):
		var one := _leaving[i]
		if now - float(one.gone) < SHOW_TIME:
			_draw(one, now, delta)
		else:
			_leaving.remove_at(i)
			_free(one)
	_seat_riders()
	_light_hands(delta)
	_place_labels()
	if perf != null:
		perf.add("others", Time.get_ticks_usec() - t)


## Draws the figure of `one` as it was DELAY seconds before `now`, the frame `delta` long.
func _draw(one: Dictionary, now: float, delta: float) -> void:
	var snaps: Array = one.snaps
	if snaps.is_empty():
		return
	var then := now - DELAY
	# The two snapshots round the time drawn; before the first or past the last the
	# figure stands at it.
	var a: Array = snaps[0]
	var b: Array = snaps[-1]
	for i in range(snaps.size() - 1):
		if snaps[i][0] <= then and then <= snaps[i + 1][0]:
			a = snaps[i]
			b = snaps[i + 1]
			break
	if then >= b[0]:
		a = b
	var k := 0.0 if b[0] <= a[0] else clampf((then - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var at: Vector3 = a[1][2].lerp(b[1][2], k)
	var e: Array = b[1]
	var f = one.figure
	if one.gone != INF and then > b[0]:
		at = _walked_on(one, at, then - b[0])
	var went := Vector2(at.x - f.position.x, at.z - f.position.z)
	var rose: float = at.y - f.position.y
	f.position = at
	f.unseen = 1.0 - _shown(one, now)
	var thrown: bool = f.net_away()
	var hands_key := "%s|%s|%s|%s" % [e[4][0], e[4][1], e[5], thrown]
	if hands_key != one.hands:
		one.hands = hands_key
		f.hold({} if thrown and e[5] == 0 else game.hands.look(str(e[4][0])), {} if thrown and e[5] != 0 else game.hands.look(str(e[4][1])),
			"left" if e[5] == 0 else "right")
		_take_lights(one, e[4])
	# What they wear shows on them, over their looks (Looks, made sound by Figure).
	var looks: Dictionary = e[18] if e.size() > 18 and e[18] is Dictionary else {}
	var dyes: Dictionary = e[19] if e.size() > 19 and e[19] is Dictionary else {}
	if e.size() > 13 and e[13] is Dictionary and str(e[13]) + str(looks) + str(dyes) != one.gear:
		one.gear = str(e[13]) + str(looks) + str(dyes)
		one.worn = Items.worn_glow(e[13])
		f.body.skate = float(Items.get_item(str(e[13].get("feet", ""))).get("skate", 0.0))
		f.dress(Figure.dressed(e[13], looks))
		f.paint(looks, e[13], dyes)
	# Their fishing line in the water, its float where the server says, dipping while a fish bites.
	f.line_at = e[15] if e.size() > 15 and e[15] is Vector3 else Vector3.INF
	f.net_look = game.hands.net_look(str(e[4][0 if e[5] == 0 else 1])) if f.line_at.is_finite() else {}
	f.line_bite = e.size() > 27 and e[27] is bool and e[27]
	f.line_float = e[28] if e.size() > 28 and e[28] is int else 1
	# On another's back (Carries): placed there once everybody is drawn (_seat_riders).
	one.rides = e[29] if e.size() > 29 and e[29] is int else 0
	# On a horse (Riding): Horseback seats them on it.
	one.steed = e[30] if e.size() > 30 and e[30] is int else 0
	# Their kite, up or reeled in, in the wind where they stand, of its dye.
	f.kite_up = e.size() > 20 and e[20] is bool and e[20]
	f.kite_dye = str(e[21]) if e.size() > 21 else ""
	f.feel_wind(game.clock, game.world, game.sky.sky_light, game.sky.sun_light)
	# Their weapon drawn (Protocol.DRAWING): the pose held, the way they face.
	f.draw_pose = 1.0 if e.size() > 25 and e[25] is bool and e[25] else -1.0
	# A shield held up (Protocol.GUARDING), the way they face.
	f.guarding = e.size() > 31 and e[31] is bool and e[31]
	# On a zip line (Protocol.ZIPPING): hanging by the hands on the rope nearest to them.
	f.hang_at = game.props.rope_over(at) if e.size() > 32 and e[32] is bool and e[32] and game.props != null else Vector3.INF
	_load(one, e)
	# The vessel they sit in, afloat.
	f.riding = str(e[16]) if e.size() > 16 and e[16] is String else ""
	f.rowing = f.riding != "" and game.boats.rower_at(at)
	f.row_phase = game.boats.phase_at(at) if f.rowing else 0.0
	# The gesture they make, its icon over them, heard as it begins (a whistle); one the player hid makes none at them, and
	# what they said goes.
	var made: String = e[17] if e.size() > 17 and e[17] is String else ""
	var hidden = game.get("hidden")
	one.hushed = hidden != null and hidden.has(e[0])
	if one.hushed:
		made = hidden.gesture(e[0], made)
		one.until = 0.0
	if made == Gestures.THINK.name:
		# Their walk by itself looks for its way: a cloud over the name, nothing of the body's.
		f.think(game.clock.daylight())
		made = ""
	if made != f.gesture and game.sound != null:
		game.sound.gesture(made, at, str(e[4][0 if e[5] == 0 else 1]))
	f.set_gesture(made)
	# Afloat they sit on the bench of their vessel (Player.sit_high).
	f.sit_high = game.boats.bench_high(f.riding, 0 if f.rowing else 1) if f.riding != "" else 0.0
	if e[11] != one.work_n:
		one.work_n = e[11]
		if str(e[9]) == PlayerScript.THROW and e[12] is Vector3 and not Tools.shoots(Tools.weapon(str(e[4][0 if e[5] == 0 else 1]))):
			# Their bottle thrown into the sea: in their hand, then flying to the water as one's own does.
			game.props.cast(f, e[12])
		elif str(e[9]) != "":
			var flies := _shot_of(e, at, one.loaded)
			f.work(str(e[9]), float(e[10]), e[12] if e[12] is Vector3 else Vector3.INF, 0.0 if flies.is_empty() else TreeHits.STRIKE)
			if not flies.is_empty():
				# Their arrow, stone or spear on its way to where it lands, loosed at once as one's own drawn shot.
				var node: Node3D = game.props.fly_shot(flies)
				if game.fight_fx != null:
					game.fight_fx.trail(node, flies[2], flies[0])
				if game.sound != null:
					game.sound.play("bow_loose" if str(e[9]) == "aim" else "swish", at)
			# Their axe on a tree: it shudders and drops leaves as the blade meets it. A helper's
			# blow does not turn the way it falls: the server fells it away from the lead.
			if str(e[9]) == "chop" and e[12] is Vector3 and game.effects != null and game.effects.trees != null:
				var helping: bool = e.size() > 24 and e[24] is bool and e[24]
				game.effects.tree_hit(e[12], float(e[10]) * TreeHits.STRIKE, at, not helping)
			# Their hands at a tree's trunk: it sways and drops what it had (backlog 2г.2).
			if str(e[9]) == "reach" and e[12] is Vector3 and game.effects != null and game.effects.trees != null:
				game.effects.tree_shaken(e[12], float(e[10]) * TreeHits.STRIKE, at)
			# Their leister coming down on the water.
			if str(e[9]) == "thrust" and e[12] is Vector3 and game.effects != null:
				game.effects.thrust(e[12], float(e[10]) * TreeHits.STRIKE)
			# Their blow at an animal: it flinches as the weapon meets it.
			if e[12] is Vector3 and game.creatures != null:
				game.creatures.struck_at(e[12], float(e[10]) * TreeHits.STRIKE, at)
	# The figure walks the way it went, else faces the step told; swims, jumps or
	# stands as the server says.
	f.body.swimming = bool(e[7])
	# The water's line on a swimmer, and a diver all under it.
	f.body.water_depth = f.body.depth_at(at) if f.body.swimming else 0.0
	f.body.water_level = at.y / CELL + f.body.water_depth if f.body.water_depth > 0.0 else -INF
	f.body.on_ground = bool(e[8])
	f.body.velocity_y = 1.0 if rose > 0.0 else -1.0
	var dir := went / CELL / maxf(delta, 0.001)
	if dir.length() < 0.1 and bool(e[6]):
		# Told moving but not yet seen going: faces the step told, walking in place.
		dir = Vector2(e[3]) * 0.2
	elif dir.length() < 0.1:
		f.facing = SpriteSheet.direction_of(Vector2(e[3]))
	# On skates between two pushes the figure stands, turned the way it glides, as one's own does.
	var glides: bool = dir.length() >= 0.1 and not bool(e[6]) and f.skating()
	if glides:
		f.facing = SpriteSheet.direction_of(dir)
	if game.instruments != null and f.gesture != "":
		f.dance_beat = game.instruments.dance_beat(f.position)
	f.animate(Vector2.ZERO if glides else dir.limit_length(1.0), dir.length(), delta)
	var head := PixelView.height_drawn(Body.HEIGHT * CELL + NAME_OVER)
	# The name, a line higher over the time away.
	var lines := 2 if one.time.visible else 1
	f.name_top = head + PixelView.height_drawn(float(NAME_SIZE * lines) / PixelView.PIXELS_PER_UNIT) if one.known else 0.0
	f.place_sprite()
	_draw_contour(one, now)
	if one.gone == INF:
		_leave_prints(one, at, not f.body.swimming and f.riding == "" and one.rides == 0 and one.steed == 0, _down(a[1], e, at), bool(e[6]), delta)
	one.head = at + (f.seat[4] if f.seat.size() > 4 else Vector3.ZERO) + Vector3(0.0, head + (PixelView.height_drawn(f.seat[1] / PixelView.PIXELS_PER_UNIT) if not f.seat.is_empty() else 0.0), 0.0)


## What `one` has ready in the other hand for the weapon drawn (Tools.loads, `e` their snapshot): their fire arrow burns on
## the bow and flies burning. Kept from the draw: the last one has left their hand by the time the shot is told.
func _load(one: Dictionary, e: Array) -> void:
	var f = one.figure
	if f.draw_pose >= 0.0:
		var other := str(e[4][1 if e[5] == 0 else 0])
		one.loaded = other if Tools.loads(other, str(e[4][0 if e[5] == 0 else 1])) else ""
		f.shot_burns = one.loaded != "" and float(Items.get_item(one.loaded).get("shot", {}).get("burning", 0.0)) > 0.0
	if game.effects != null:
		game.effects.nock_shot(f.get_instance_id(), f.shot_head() if one.gone == INF else Vector3.INF)


## The flight (Props.fly_shot) of what the player of snapshot `e` standing at `at` shot in the work it tells: [what, from,
## to, seconds], [] when the weapon in their hand shoots nothing, or the work ends right by them. `loaded`: what they
## had ready for it (_load), "" its own ammo.
static func _shot_of(e: Array, at: Vector3, loaded := "") -> Array:
	var item := Tools.weapon(str(e[4][0 if e[5] == 0 else 1]))
	if not Tools.shoots(item) or not e[12] is Vector3 or not e[12].is_finite() or e[12].distance_to(at) < SHOT_LEAST:
		return []
	var from := at + Vector3(0.0, 0.6, 0.0)
	var what: String = item.ammo if item.ammo != "" else item.id
	return [loaded if Tools.loads(loaded, item.id) else what, from, e[12], from.distance_to(e[12]) / WorldActions.SHOT_SPEED]


## Puts those carried on the backs of the ones who carry them (Player.ride), once all are where this frame draws them; the
## player's own figure too. The name of the one below goes up over that of the one carried.
func _seat_riders() -> void:
	for id: int in people:
		var one: Dictionary = people[id]
		var on = null
		if one.rides != 0:
			on = game.player if id == game.character.carries else figure_of(one.rides)
		one.figure.mount = on
		if on == null:
			continue
		one.figure.ride(0.0)
		one.figure.place_sprite()
		var up := PixelView.height_drawn(PlayerScript.RIDE_UP / PixelView.PIXELS_PER_UNIT)
		one.head = one.figure.position + Vector3(0.0, PixelView.height_drawn(Body.HEIGHT * CELL + NAME_OVER) + up, 0.0)
		if people.has(one.rides):
			people[one.rides].head.y = one.head.y + PixelView.height_drawn(float(NAME_SIZE) / PixelView.PIXELS_PER_UNIT)
	if game.player != null and game.player.mount != null and is_instance_valid(game.player.mount):
		game.player.ride(0.0)
		game.player.place_sprite()


## Keeps the blue line round the figure of `one` while nobody may hit them.
func _draw_contour(one: Dictionary, now: float) -> void:
	if one.safe:
		if one.contour == null:
			one.contour = SpriteOutline.new()
			one.figure.add_child(one.contour)
		one.contour.follow(one.figure.sprite, Color(UiStyle.COLD, _shown(one, now)))
	elif one.contour != null:
		one.contour.queue_free()
		one.contour = null


## Where `one`, gone out of sight at `at`, has walked on to `past` seconds after their last snapshot: straight on as fast as
## they went, up to what stops a body; at `at` when they stood or sit in a vessel.
func _walked_on(one: Dictionary, at: Vector3, past: float) -> Vector3:
	var snaps: Array = one.snaps
	var last: Array = snaps[-1]
	var over: float = last[0] - snaps[0][0]
	if over <= 0.0 or not bool(last[1][6]) or str(last[1][16] if last[1].size() > 16 else "") != "" or one.gone - last[0] > STEP_LATELY:
		return at
	var speed: Vector3 = (last[1][2] - snaps[0][1][2]) / over
	var on := at + Vector3(speed.x, 0.0, speed.z).limit_length(FASTEST) * past
	var c := Vector3i((on / CELL + Vector3(0.0, 0.01, 0.0)).floor())
	return one.figure.position if game.world.blocks_body(c.x, c.y, c.z) else on


## Whether one drawn at `at`, between the places told by the entries `a` and `b`, has their feet on the ground: as told the
## second time, but in the air still while they come down to it.
static func _down(a: Array, b: Array, at: Vector3) -> bool:
	return bool(b[8]) and (bool(a[8]) or absf(at.y - b[2].y) <= TOUCH * CELL)


## What `one`, come to `at` in `delta` seconds, leaves behind: the marks of the feet (Footfalls) when `afoot` (neither
## swimming nor in a vessel), on the `ground` or in the air, on skates `pushing` with a foot or coasting; and the trail in
## deep snow: walking off a column (Body._leave_trail).
func _leave_prints(one: Dictionary, at: Vector3, afoot: bool, ground: bool, pushing: bool, delta: float) -> void:
	var col := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
	if not afoot:
		one.feet.rest(at, one.figure.riding != "")
	if not afoot or not one.feet.go(at, ground, one.figure.skating(), pushing, delta):
		one.col = col
		return
	if col == one.col:
		return
	var world = game.world
	var clock = game.clock
	if world != null and clock != null and maxf(clock.snow, world.peak_snow(at.y / CELL, col.x, col.y)) > Body.SNOW_DEEP.x:
		world.tread(one.col.x, one.col.y, clock.now())
	one.col = col


## What `one` holds in its hands (`hands`, two item ids): the brightest light among them
## ("" none, as Character.light_held), and whether each hand holds one.
func _take_lights(one: Dictionary, hands: Array) -> void:
	var best := ""
	var lit := 0
	for id in hands:
		var light: float = Items.get_item(str(id)).get("light", 0.0) if str(id) != "" else 0.0
		if light <= 0.0:
			continue
		lit += 1
		if best == "" or light > Items.get_item(best).light:
			best = str(id)
	one.light = best
	one.two = lit > 1


## The lights in the others' hands: their flames burn at the flames of the sprites
## (Player.flames_at), and the OTHER_LIGHTS nearest the player light round them as far as
## their `light` (two of them Sky.TWO_TORCHES farther, a swimmer's shorter), flickering,
## brighter the darker round them (Sky.lamp_gain), giving way to the fires near them
## (Effects.torch_off). How much of it is left to burn the server does not tell: it burns
## as a new one. One with no light held but a glowing thing worn (Items.worn_light) glows
## faintly in its colour, with no shadow.
func _light_hands(delta: float) -> void:
	_flicker_clock -= delta
	var flicker := _flicker_clock <= 0.0
	if flicker:
		_flicker_clock = FLICKER_TIME
	var lit: Array = []
	for one: Dictionary in people.values():
		var f = one.figure
		# A flame gives no light under the water (Sky._update_torch).
		var on: bool = one.light != "" and not (Items.flame(one.light) and f.dived())
		if not on and one.worn != "":
			lit.append(one)
		if on:
			lit.append(one)
			if one.flames.is_empty() and game.effects != null:
				one.flames = [game.effects.torch_flame(), game.effects.torch_flame()]
			if flicker:
				one.flicker = _rng.randf_range(0.88, 1.05)
		for i in one.flames.size():
			var flame: CPUParticles3D = one.flames[i]
			var burns: bool = on and i < f.flames_at.size() and f.flames_at[i].is_finite()
			game.effects.flame_behind(flame, i < f.flames_behind.size() and f.flames_behind[i])
			if on:
				game.effects.flame_style(flame, one.light, true)
			if burns:
				flame.position = f.flames_at[i]
			if flame.emitting != burns:
				flame.emitting = burns
	var from: Vector3 = game.player.position if game.player != null else Vector3.ZERO
	if lit.size() > OTHER_LIGHTS:
		lit.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return a.figure.position.distance_squared_to(from) < b.figure.position.distance_squared_to(from))
		lit = lit.slice(0, OTHER_LIGHTS)
	# The lights burning, for their shadows (Effects.other_torches).
	var burning := []
	for id in people:
		var one: Dictionary = people[id]
		var torch: OmniLight3D = one.figure.torch
		var on: bool = lit.has(one) and game.sky != null
		if torch.visible != on:
			torch.visible = on
		if not on:
			continue
		var p: Vector3 = one.figure.position
		if one.light == "":
			# Only the glow of a thing worn (a crystal pendant): steady, in its own colour, no shadow (Sky._update_torch).
			PixelView.set_light_range(torch, PixelView.light_range(maxf(Items.worn_light(one.worn), SkyView.GLOW_RANGE)))
			var glow: Color = one.figure.light_of(one.worn)
			if torch.light_color != glow:
				torch.light_color = glow
			torch.light_energy = SkyView.WORN_ENERGY * game.sky.lamp_gain(p.y + CELL, game.effects.sheltered(p)) * (1.0 - game.effects.torch_off(p))
			continue
		# A cold light (Items.cold_light) shines steady in its own colour, as far in water, as the player's own.
		var flame := Items.flame(one.light)
		var reach := PixelView.light_range(Items.get_item(one.light).light * (SkyView.TWO_TORCHES if one.two else 1.0)
				* (SkyView.SWIMMING_TORCH if flame and one.figure.body.swimming else 1.0))
		PixelView.set_light_range(torch, reach)
		var tint: Color = one.figure.light_of(one.light)
		if torch.light_color != tint:
			torch.light_color = tint
		var dark: float = game.sky.lamp_gain(p.y + CELL, game.effects.sheltered(p)) * (1.0 - game.effects.torch_off(p))
		var energy: float = SkyView.TORCH_ENERGY * (one.flicker if flame else 1.0) * dark
		# With a real shadow it burns lower in a pass of its own, its twin lighting the rest, as the player's own
		# (Sky._update_torch).
		torch.light_energy = energy * (game.effects.shadow_energy if torch.shadow_enabled else 1.0)
		if torch.shadow_enabled:
			PixelView.twin_follow(torch, energy)
		if energy > 0.01:
			burning.append([torch, one.figure, int(id)])
	if game.effects != null:
		game.effects.other_torches = burning
		_torches_told = not burning.is_empty()


# --- What the other modules ask of the people shown (UI-4) -------------------------------

## Whether any other player is in sight.
func anyone() -> bool:
	return not people.is_empty()


## The name shown over player `id`, "" when they are not shown.
func name_of(id: int) -> String:
	return people[id].label.text if people.has(id) else ""


## The figure of player `id` (a Player), null when not here.
func figure_of(id: int):
	return people[id].figure if people.has(id) else null


## Whether player `id` is on the player's own team, as last told (their entry's field 14).
func teammate(id: int) -> bool:
	var snaps: Array = people[id].snaps if people.has(id) else []
	if snaps.is_empty():
		return false
	var e: Array = snaps[-1][1]
	return e.size() > 14 and e[14] == true


## Whether nobody may hit player `id` now: a newcomer, one just back to life (their entry's field 26, Protocol.SAFE).
func safe(id: int) -> bool:
	var snaps: Array = people[id].snaps if people.has(id) else []
	return not snaps.is_empty() and snaps[-1][1].size() > 26 and snaps[-1][1][26] == true


## Where player `id`'s figure stands (world units), INF when they are not shown.
func position_of(id: int) -> Vector3:
	var one: Dictionary = people.get(id, {})
	return one.figure.global_position if not one.is_empty() and one.figure.is_inside_tree() else Vector3.INF


## How many other players ride something within `within` of `at`: the seats taken of the vessel there.
func riding_near(at: Vector3, within: float) -> int:
	var n := 0
	for one in people.values():
		if one.figure.riding != "" and one.figure.position.distance_to(at) < within:
			n += 1
	return n
