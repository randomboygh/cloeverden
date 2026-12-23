extends Control
## What the chests round the player hold (decision 236, queue 2у item 5; the look and when it shows are the user's
## picks, 2026-12-23): over an ordinary chest (Items.is_chest) a pin as those of the map (Markers.pin_image), a round
## plate with the picture of what takes most of its slots (most_in) and a tip on its lid. Shown over every chest on the
## screen while the bag is open; with it shut over those whose things the bag would show from here, once the player has
## stood by one of them (NEAR) for STAND_MSEC, and STAY_MSEC longer as they walk on. They wait under a window, and with
## the bag shut in the build and the farming mode too (Hud._pins_wait). None over an empty chest, one the land keeps
## from the player or one out of sight (under a roof, in the ground, above the level cut). Drawn on the screen, so a
## pin stands upright at any turn of the camera; of pins that would cover each other the next stands higher or aside
## (_spread). Over the whole interface rect, under the rest of it, as HereMarks. `game` is the Main node, `bag` the
## bag's window (InventoryWindow).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/ui/item_icons.gd")
const PlaceMarks := preload("res://src/client/game/place_marks.gd")
const Items := preload("res://src/shared/content/items.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/view/pixel_view.gd")
const VoxelProps := preload("res://src/client/view/voxel_props.gd")
const PullSearch := preload("res://src/client/ui/kit/pull_search.gd")
const FoundGlow := preload("res://src/client/view/found_glow.gd")

## How near the middle of a chest the player stands by it (world units), for how long before the pins come, how far they
## may shift meanwhile (world units), and how long the pins stay after they stood by it last.
const NEAR := 2.5
const STAND_MSEC := 2000
const STAND_ROOM := 0.3
const STAY_MSEC := 4000
## How long the storages found stay lit once the bag is shut.
const SEEK_MSEC := 10000
## The plate's side, the picture's (an item's icon) and the tip's height, in pixels of the pin.
const SIDE := 18
const PICTURE := 12
const TIP := 4
## How many pixels of the pin go to a chest two cells wide on the screen: the pin is as wide as it.
const CHEST := 16.0
## Plates closer than this (pixels of the pin, middle to middle) cover each other: the next one goes to the first of
## these places free, from over its chest: higher (of barrels in a row), aside (of barrels one behind the other).
const APART := 16.5
const PLACES: Array[Vector2] = [Vector2(0, 0), Vector2(0, -15), Vector2(14, 0), Vector2(-14, 0), Vector2(14, -15),
	Vector2(-14, -15), Vector2(0, -30)]
## How fast a plate moves to its place (pixels of the pin a second) and a pin shows or fades (a second).
const MOVE_SPEED := 120.0
const FADE_SPEED := 7.0
## Milliseconds between two looks round for chests, and how many of those found are looked into a frame; whether one is
## in sight costs more, and is asked again this much later, or as the view turns.
const LOOK_MSEC := 250
const LOOKS := 4
const SIGHT_MSEC := 2000
## How much farther than the screen's corner those chests may be (world units): one on another floor is drawn higher or
## lower than it stands.
const ABOVE := 3.0

var game
var bag
## Whether the pins wait now for what has the screen (Hud._pins_wait; a Callable without arguments, none: they never do).
var waits := Callable()
## Held on to be timed (the benchmark): a pin over every thing set down near, with the thing's own picture.
var held := false
## The pins by the chest's cell: {"e" its record, "at" the middle of its lid (world units) with the chest turned "turn",
## "wanted" (one of the chests asked for now, else on its way out), "picture" of what it holds most of, "clear" (nothing
## stands before it) as "asked" at that moment in view "view", "seen" (it has something to show and is in sight),
## "alpha", and in pixels of the pin: "spot" where it is on the plane of the screen, "off" where its plate stands from
## over the chest and "to" where it goes}.
var _pins := {}
## The same pins, the far ones first, and those of them not looked into since the last look round.
var _order: Array = []
var _to_look: Array = []
var _looked_at := -LOOK_MSEC
## How far the nearest chest of the last look round is (_within).
var _nearest := INF
## Where the player stands and since when; until when the pins stay with the bag shut (milliseconds).
var _stood_at := Vector3.INF
var _stood_from := 0
var _stay_until := 0
## What the places were set for: the way up on the screen, the slope and the pins' size. Whether all the pins stand
## where they go, and where the first of them was drawn. The storage lit in the bag's window.
var _spread_for := Vector4.INF
var _still := true
var _drawn_at := Vector2.INF
var _lit := {}
## Which items are ordinary chests, and how many voxels their models stand high.
var _kinds := {}
## What the search in the bag looks for (seek): its words, lower case ("" for no search), and the kind of things chosen
## there; until when it goes on with the bag shut; whether an item is what is sought, by its id.
var _words := ""
var _kind := ""
var _seek_until := 0
var _finds := {}
var glow: FoundGlow
## PROTOTYPE: "line" pins and a line, "pin" pins alone, "bare" the line alone.
var look := "line"
var counts := true
var _tops := {}

static var _plates := {}


func _init(g, b) -> void:
	game = g
	bag = b


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## The bag was opened or shut: looked round anew with the next frame.
func look_again() -> void:
	_looked_at = -LOOK_MSEC
	if not bag.visible and _words != "" and _seek_until == 0:
		_seek_until = Time.get_ticks_msec() + SEEK_MSEC


## The search in the bag looks for `words` (PullSearch.words; "" for no search) among things of kind `kind` ("" any):
## the pins stand over the storages that hold such a thing, with its picture, and over no other.
func seek(words: String, kind := "") -> void:
	if words == _words and kind == _kind:
		return
	_words = words
	_kind = kind
	_finds.clear()
	_seek_until = 0
	_to_look = _order.duplicate()
	_looked_at = -LOOK_MSEC


## The bag was shut on a search: it goes on in the world for `ms` milliseconds.
func seek_on(ms: int) -> void:
	_seek_until = Time.get_ticks_msec() + ms
	_looked_at = -LOOK_MSEC


func _sought(id: String) -> bool:
	if not _finds.has(id):
		_finds[id] = (_kind == "" or Items.category(id) == _kind) and PullSearch.haystack(Items.title(id)).contains(_words)
	return _finds[id]


## The slot of `slots` (Inventory.slots) that stands for them all: the biggest stack of what takes most slots, of
## things in as many slots what there are more of, then what lies first; null for none.
static func most_in(slots: Array) -> Variant:
	var stacks := {}
	var count := {}
	var best := {}
	for s: Variant in slots:
		if s == null:
			continue
		stacks[s[0]] = stacks.get(s[0], 0) + 1
		count[s[0]] = count.get(s[0], 0) + int(s[1])
		if not best.has(s[0]) or int(s[1]) > int(best[s[0]][1]):
			best[s[0]] = s
	var most: Variant = null
	for id: String in stacks:
		if most == null or stacks[id] > stacks[most] or stacks[id] == stacks[most] and count[id] > count[most]:
			most = id
	return best[most] if most != null else null


func _process(delta: float) -> void:
	if game.player != null and game.view != null:
		step(Time.get_ticks_msec(), delta)
		_show_glow(delta)


## The line round the storages found, as strong as their pins are shown, breathing slowly.
func _show_glow(delta: float) -> void:
	if glow == null:
		if _words == "" or look == "pin":
			return
		glow = FoundGlow.new()
		game.world_root.add_child(glow)
	var round_them := {}
	if look != "pin":
		for p: Dictionary in _order:
			var node: MeshInstance3D = game.props.shown(p.e)
			if p.alpha > 0.0 and node != null and (_words != "" or _glow_on > 0.0 and p.many > 0):
				round_them[p.e.cell] = [node, game.props.model_shown(p.e), not p.clear]
	_glow_on = move_toward(_glow_on, 1.0 if _words != "" else 0.0, delta * 4.0)
	_breath = fmod(_breath + delta, BREATH)
	var strength := _glow_on
	if breathes:
		strength *= 1.0 - 0.32 * (0.5 - 0.5 * cos(_breath / BREATH * TAU))
	glow.show_round(round_them, strength)


## PROTOTYPE: whether the glow breathes, how long a breath is (seconds).
const BREATH := 1.8
var breathes := false
var _breath := 0.0
var _glow_on := 0.0


## A frame `delta` seconds long at `now` (milliseconds).
func step(now: int, delta: float) -> void:
	if bag.visible:
		var sought: Array = bag.sought()
		seek(sought[0], sought[1])
	var here: Vector3 = game.player.position
	if here.distance_squared_to(_stood_at) > STAND_ROOM * STAND_ROOM:
		_stood_at = here
		_stood_from = now
	if now - _looked_at >= LOOK_MSEC:
		_looked_at = now
		_take(_chests(now))
	for i in mini(LOOKS, _to_look.size()):
		_look(_to_look.pop_back(), now)
	if _order.is_empty():
		return
	var set_for := Vector4(PixelView.up.x, PixelView.up.y, PixelView.slope, _size())
	if set_for != _spread_for:
		_spread_for = set_for
		_spread()
	var lit: Dictionary = bag.lit_chest() if bag.visible else {}
	if not is_same(lit, _lit) and not (lit.is_empty() and _lit.is_empty()):
		_lit = lit
		_still = false
	var at: Vector2 = game.view.screen_of(_order[0].at)
	if not _still:
		_ease(delta)
	elif at == _drawn_at:
		return
	_drawn_at = at
	queue_redraw()


## Moves the plates to their places and shows or fades the pins; those gone are forgotten.
func _ease(delta: float) -> void:
	_still = true
	var gone := false
	for p: Dictionary in _order:
		var shown := 1.0 if p.wanted and p.seen else 0.0
		p.off = p.off.move_toward(p.to, delta * MOVE_SPEED)
		p.alpha = move_toward(p.alpha, shown, delta * FADE_SPEED)
		_still = _still and p.off == p.to and p.alpha == shown
		gone = gone or not p.wanted and p.alpha <= 0.0
	if gone:
		_order = _order.filter(func(p: Dictionary) -> bool: return p.wanted or p.alpha > 0.0)
		_pins = {}
		for p: Dictionary in _order:
			_pins[p.e.cell] = p


## The chests that show what they hold at `now`: those on the screen with the bag open, those near while the player
## stands by one of them or stood there a moment ago.
func _chests(now: int) -> Array:
	# The first-person and the perspective view: what is in sight is told for the view from above alone.
	if game.view.perspective or not held and waits.is_valid() and waits.call():
		return []
	if _words != "" and not bag.visible and now >= _seek_until:
		seek("")
	if bag.visible or held or _words != "":
		return _within(Vector2(game.view.image_size).length() * 0.5 / PixelView.PIXELS_PER_UNIT + ABOVE)
	var stands := now - _stood_from >= STAND_MSEC
	if not stands and now >= _stay_until:
		return []
	var near := _within(game.gathering.STORES_REACH)
	if stands and _nearest <= NEAR:
		_stay_until = now + STAY_MSEC
	return near if now < _stay_until else []


## The ordinary chests no farther than `r` world units from the player (every thing, `held`).
func _within(r: float) -> Array:
	var here: Vector3 = game.player.position
	var lo := Vector2i(floori((here.x - r) / WorldData.CELL), floori((here.z - r) / WorldData.CELL))
	var hi := Vector2i(floori((here.x + r) / WorldData.CELL), floori((here.z + r) / WorldData.CELL))
	var out := []
	_nearest = INF
	for e: Dictionary in game.placed.near(lo, hi):
		if not _kinds.has(e.item):
			_kinds[e.item] = Items.is_chest(e.item)
		if not held and (e.items == null or not _kinds[e.item] and _words == ""):
			continue
		var d: float = game.placed.center(e).distance_to(here)
		if d <= r:
			out.append(e)
			_nearest = minf(_nearest, d)
	return out


## Gives each of `chests` its pin; the pins of others go.
func _take(chests: Array) -> void:
	var was := {}
	for cell: Vector3i in _pins:
		if _pins[cell].wanted:
			was[cell] = true
			_pins[cell].wanted = false
	var same := true
	for e: Dictionary in chests:
		var p: Dictionary = _pins.get(e.cell, {})
		if p.is_empty():
			p = {"e": {}, "turn": 0, "at": Vector3.ZERO, "wanted": true, "picture": null, "clear": false, "asked": 0,
				"view": Vector4.INF, "seen": false, "alpha": 0.0, "many": 0, "floor": 0, "spot": Vector2.ZERO, "off": Vector2.ZERO, "to": Vector2.ZERO}
			_pins[e.cell] = p
			_order.append(p)
		p.wanted = true
		if not is_same(p.e, e) or p.turn != e.get("turn", 0):
			p.e = e
			p.turn = e.get("turn", 0)
			p.at = _lid_of(e)
			p.view = Vector4.INF
		same = was.erase(e.cell) and same
	if not same or not was.is_empty():
		_spread_for = Vector4.INF
		_to_look = _wanted()
	elif _to_look.is_empty():
		_to_look = _wanted()


func _wanted() -> Array:
	return _order.filter(func(p: Dictionary) -> bool: return p.wanted)


## The middle of the lid of chest `e`, in world units.
func _lid_of(e: Dictionary) -> Vector3:
	var kind: String = Items.get_item(e.item).prop
	if not _tops.has(kind):
		var top := 0
		for v: Vector3i in VoxelProps.prop(kind).voxels:
			top = maxi(top, v.y + 1)
		_tops[kind] = top
	var mid: Vector3 = game.placed.center(e)
	return Vector3(mid.x, e.cell.y * WorldData.CELL + float(_tops[kind]) / PixelView.PIXELS_PER_UNIT, mid.z)


## Looks into the chest of pin `p` at `now`: what it holds most of, whether the player may take it and sees the chest.
func _look(p: Dictionary, now: int) -> void:
	var picture: Texture2D = null
	p.many = 0
	if held:
		picture = ItemIcons.of_item(p.e.item)
	elif p.e.items != null and (game.land == null or game.land.may_open(p.e)):
		var slots: Array = p.e.items.slots
		if _words != "":
			slots = slots.filter(func(s: Variant) -> bool: return s != null and _sought(s[0]))
		var most: Variant = most_in(slots)
		picture = ItemIcons.of_stack(most)
		if _words != "" and most != null:
			for s: Array in slots:
				p.many += int(s[1]) if s[0] == most[0] else 0
	if picture != null and picture != p.picture:
		p.picture = picture
		_still = false
	var cut: int = game.chunks.top_level()
	# What is the player's or their team's is told of through walls and floors too, once it is looked for.
	var mine: bool = picture != null and _words != "" and (game.land == null or game.land.mine(int(p.e.get("by", 0))))
	var seen: bool = picture != null and (mine or p.e.cell.y <= cut)
	if seen:
		var view := Vector4(PixelView.up.x, PixelView.up.y, PixelView.slope, cut)
		if view != p.view or now - p.asked >= SIGHT_MSEC:
			p.view = view
			p.asked = now
			var thin: Callable = game.chunks.seen_through()
			p.clear = p.e.cell.y <= cut and not game.chunks.covered(p.at - Vector3(0.0, 0.05, 0.0)) \
				and not (thin.is_valid() and thin.call(p.e.cell))
			var up: int = p.e.cell.y - floori(game.player.position.y / WorldData.CELL + 0.1)
			p.floor = 0 if p.clear or absi(up) < 3 else signi(up)
			_still = false
		seen = p.clear or mine
	if seen != p.seen:
		p.seen = seen
		_spread_for = Vector4.INF


## Screen pixels a pixel of the pin takes: a whole number, the pin about as wide as a chest two cells wide, not
## smaller than the interface's own pixels.
func _size() -> int:
	return maxi(ceili(get_global_transform().get_scale().x - 0.01), floori(game.view.view_scale * CHEST / SIDE))


## Sets where the plates of the chests seen stand, the far ones first: over the chest, or in the first of PLACES where
## it covers none set already; with none free, where it covers the least.
func _spread() -> void:
	var px: float = PixelView.PIXELS_PER_UNIT * game.view.view_scale / _size()
	for p: Dictionary in _order:
		p.spot = (PixelView.screen_plane(p.at) * px).round()
	_order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.spot.y < b.spot.y if a.spot.y != b.spot.y else a.spot.x < b.spot.x)
	# The plates set, by the squares of APART their middles are in.
	var taken := {}
	for p: Dictionary in _order:
		if not p.wanted or not p.seen:
			continue
		var most := -INF
		for place in PLACES:
			var room := _room_at(taken, p.spot + place)
			if room > most:
				most = room
				p.to = place
			if room >= APART:
				break
		var mid: Vector2 = p.spot + p.to
		var square := Vector2i((mid / APART).floor())
		if not taken.has(square):
			taken[square] = []
		taken[square].append(mid)
		if p.alpha <= 0.0:
			p.off = p.to
	_still = false


## How far from `mid` the nearest plate of `taken` (see _spread) has its middle, INF for none within APART.
func _room_at(taken: Dictionary, mid: Vector2) -> float:
	var square := Vector2i((mid / APART).floor())
	var room := INF
	for y in range(square.y - 1, square.y + 2):
		for x in range(square.x - 1, square.x + 2):
			for t: Vector2 in taken.get(Vector2i(x, y), []):
				room = minf(room, t.distance_to(mid))
	return room


func _draw() -> void:
	if _order.is_empty() or game.view == null:
		return
	var t := get_global_transform()
	var k := t.get_scale()
	var px := float(_size())
	var screen := Rect2(Vector2.ZERO, size * k).grow(px * (SIDE + TIP + 30.0))
	var shown: Array = []
	var found := _words != ""
	for p: Dictionary in _order:
		if p.alpha <= 0.0 or found and look == "bare":
			continue
		var at: Vector2 = (game.view.screen_of(p.at) - t.origin).floor()
		if not screen.has_point(at):
			continue
		# The plate's middle from the tip.
		var mid: Vector2 = p.off.round() - Vector2(0.0, TIP + SIDE * 0.5)
		shown.append([p, at, mid])
		# The stems first, all under the plates.
		draw_set_transform(at / k, 0.0, Vector2(px, px) / k)
		_draw_stem(mid, UiStyle.ACCENT if found or is_same(p.e, _lit) else UiStyle.DARK_INK, p.alpha)
	for s: Array in shown:
		var p: Dictionary = s[0]
		draw_set_transform(s[1] / k, 0.0, Vector2(px, px) / k)
		var tint := Color(1.0, 1.0, 1.0, p.alpha)
		if found and not p.clear:
			tint = Color(0.82, 0.82, 0.82, p.alpha * 0.92)
		draw_texture(_plate(found or is_same(p.e, _lit)), s[2] - Vector2(SIDE, SIDE) * 0.5, tint)
		draw_texture(p.picture, s[2] - Vector2(PICTURE, PICTURE) * 0.5, tint)
		if found and p.floor != 0:
			_draw_floor(s[2] - Vector2(SIDE, SIDE) * 0.5, p.floor, p.alpha)
	draw_set_transform(Vector2.ZERO)
	if found and counts:
		for s: Array in shown:
			if s[0].many > 1:
				# At the plate's lower right, as in a cell of the bag.
				var corner: Vector2 = (s[1] + (s[2] + Vector2(SIDE, SIDE) * 0.5) * px) / k
				_draw_count("×%d" % s[0].many, corner, s[0].alpha, maxf(roundf(px / (2.0 * k.x)), 1.0))


## The mark of a storage on another floor at the plate's top left `at`: an arrow up or down (`floor_way` 1 or -1).
func _draw_floor(at: Vector2, floor_way: int, alpha: float) -> void:
	at += Vector2(-4, -2)
	var ink := Color(UiStyle.DARK_INK, alpha)
	draw_rect(Rect2(at + Vector2(1, 0), Vector2(9, 8)), ink)
	draw_rect(Rect2(at + Vector2(0, 1), Vector2(11, 6)), ink)
	var amber := Color(UiStyle.ACCENT, alpha)
	for i in 4:
		draw_rect(Rect2(at + Vector2(5 - i, 5 - i if floor_way < 0 else 2 + i), Vector2(1 + 2 * i, 1)), amber)


## How many there are, on a dark chip whose lower right corner is `corner` (interface pixels), `times` the interface's
## text.
func _draw_count(text: String, corner: Vector2, alpha: float, times: float) -> void:
	var font := UiStyle.font()
	var fs := UiStyle.FONT_SIZE
	var wide: float = roundf(UiStyle.text_width(text, fs, font)) + 3.0
	var at := (corner - Vector2(wide - 4.0, COUNT_TALL - 3.0) * times).round()
	draw_set_transform(at, 0.0, Vector2(times, times))
	var ink := Color(UiStyle.DARK_INK, alpha)
	draw_rect(Rect2(1.0, 0.0, wide - 2.0, COUNT_TALL), ink)
	draw_rect(Rect2(0.0, 1.0, wide, COUNT_TALL - 2.0), ink)
	draw_string(font, Vector2(2.0, COUNT_TALL - 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UiStyle.INK, alpha))
	draw_set_transform(Vector2.ZERO)


const COUNT_TALL := 11.0


## The stem of a pin from its tip on the chest (0, 0) to the middle of its plate `mid`, which covers the rest of it.
func _draw_stem(mid: Vector2, ink: Color, alpha: float) -> void:
	var core := Color(PlaceMarks.PLATE.darkened(0.3), alpha)
	ink = Color(ink, alpha)
	draw_rect(Rect2(-1.0, -1.0, 2.0, 1.0), ink)
	if mid.x == 0.0:
		draw_rect(Rect2(-2.0, mid.y, 4.0, -1.0 - mid.y), ink)
		draw_rect(Rect2(-1.0, mid.y, 2.0, -1.0 - mid.y), core)
		return
	# Aside: a row of pixels at a time, down the slant.
	for y in range(int(mid.y), -1):
		var x := roundf(mid.x * (y + 1.0) / (mid.y + 1.0))
		draw_rect(Rect2(x - 2.0, y, 4.0, 1.0), ink)
	for y in range(int(mid.y), -1):
		var x := roundf(mid.x * (y + 1.0) / (mid.y + 1.0))
		draw_rect(Rect2(x - 1.0, y, 2.0, 1.0), core)


## The plate: round, outlined dark, in the accent when `lit` (as Markers.plate_image).
static func _plate(lit: bool) -> Texture2D:
	if not _plates.has(lit):
		var img := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
		var mid := (SIDE - 1) * 0.5
		for y in SIDE:
			for x in SIDE:
				var d := Vector2(x - mid, y - mid).length()
				if d <= mid + 0.25:
					img.set_pixel(x, y, (UiStyle.ACCENT if lit else UiStyle.DARK_INK) if d > mid - 1.0 else PlaceMarks.PLATE)
		_plates[lit] = ImageTexture.create_from_image(img)
	return _plates[lit]
