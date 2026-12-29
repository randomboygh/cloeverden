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
##
## While something is searched for in the bag (StoreSeek; item 6, the user's picks of 2026-12-25) they tell where it is
## instead: an amber pin with the thing found and how many of it there are over each storage on the screen that holds it,
## of any kind, a boat's cargo too, a glow round it (FoundGlow), and no other pin. The player's own and their team's are
## told of out of sight as well, paler, with an arrow up or down for one on another floor.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const PlaceMarks := preload("res://src/client/game/place_marks.gd")
const Items := preload("res://src/shared/content/items.gd")
const Stock := preload("res://src/shared/game/placed/stock.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const FoundGlow := preload("res://src/client/view/effects/found_glow.gd")
const StoreSeek := preload("res://src/client/ui/bag/store_seek.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")

## How near the middle of a chest the player stands by it (world units), for how long before the pins come, how far they
## may shift meanwhile (world units), and how long the pins stay after they stood by it last.
const NEAR := 2.5
const STAND_MSEC := 2000
const STAND_ROOM := 0.3
const STAY_MSEC := 4000
## How far from the player the chests show what they hold then (world units): as far as the bag shows them and a tap opens.
const SHOWN := Stock.REACH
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
## How far over or under the player's feet (cells) a storage found out of sight stands to be on another floor.
const FLOOR := 3
## The colour a pin over a storage out of sight is drawn in, and how tall the chip with the count is (interface pixels).
const PALE := Color(0.82, 0.82, 0.82, 0.92)
const COUNT_TALL := 11.0

var game
var bag
## Whether the pins wait now for what has the screen (Hud._pins_wait; a Callable without arguments, none: they never do).
var waits := Callable()
## Held on to be timed (the benchmark): a pin over every thing set down near, with the thing's own picture; with
## `held_glow` each glows too.
var held := false
var held_glow := false
## What the search in the bag looks for, and the glow round the storages that hold it (null before the first search).
var seek := StoreSeek.new()
var glow: FoundGlow
## The pins by the chest's cell (a boat's cargo: by its number): {"e" its record, "at" the middle of its lid (world units)
## with the chest turned "turn", "wanted" (one of the chests asked for now, else on its way out), "picture" of what it
## holds most of, "many" how many of the thing searched for, "clear" (nothing stands before it) as "asked" at that moment
## in view "view", "seen" (it has something to show and may be shown), "floor" 1 or -1 for one out of sight up or down
## from here, "alpha", and in pixels of the pin: "spot" where it is on the plane of the screen, "off" where its plate
## stands from over the chest and "to" where it goes}.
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
		if glow != null:
			# With the interface hidden (a photo, a sleep) none of it.
			glow.visible = is_visible_in_tree()


## The search as typed while storage `e` is lit by it, for the bag opened at `e` to go on with it; "" for any other.
func sought_in(e: Dictionary) -> String:
	var p: Dictionary = _pins.get(Placed.key_of(e), {})
	return seek.typed if seek.on() and not p.is_empty() and p.wanted and p.seen and is_same(p.e, e) else ""


## A frame `delta` seconds long at `now` (milliseconds).
func step(now: int, delta: float) -> void:
	if seek.follow(bag.sought()) if bag.visible else seek.ends(now):
		# Something else is looked for: every storage is looked into anew.
		_to_look = _order.duplicate()
		_looked_at = -LOOK_MSEC
	var here: Vector3 = game.player.position
	if here.distance_squared_to(_stood_at) > STAND_ROOM * STAND_ROOM:
		_stood_at = here
		_stood_from = now
	if now - _looked_at >= LOOK_MSEC:
		_looked_at = now
		_take(_chests(now))
	for i in mini(LOOKS, _to_look.size()):
		_look(_to_look.pop_back(), now)
	if glow != null:
		glow.step(delta, seek.on() or held_glow)
	if _order.is_empty():
		return
	_follow_boats()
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
		for p: Dictionary in _order:
			if not p.wanted and p.alpha <= 0.0:
				_put_out(Placed.key_of(p.e))
		_order = _order.filter(func(p: Dictionary) -> bool: return p.wanted or p.alpha > 0.0)
		_pins = {}
		for p: Dictionary in _order:
			_pins[Placed.key_of(p.e)] = p


## The chests that show what they hold at `now`: those on the screen with the bag open or while something is searched for,
## those near while the player stands by one of them or stood there a moment ago.
func _chests(now: int) -> Array:
	# The first-person and the perspective view: what is in sight is told for the view from above alone.
	if game.view.perspective or not held and waits.is_valid() and waits.call():
		return []
	if seek.on() and not bag.visible and _on_the_way():
		seek.hold(now)
	if bag.visible or held or seek.on():
		return _within(Vector2(game.view.image_size).length() * 0.5 / PixelView.PIXELS_PER_UNIT + ABOVE)
	var stands := now - _stood_from >= STAND_MSEC
	if not stands and now >= _stay_until:
		return []
	var near := _within(SHOWN)
	if stands and _nearest <= NEAR:
		_stay_until = now + STAY_MSEC
	return near if now < _stay_until else []


## Whether the player walks by themselves to a storage found (TapWalk), tapped from afar.
func _on_the_way() -> bool:
	var walk = game.controls.tap_walk
	return walk.walking() and _order.any(func(p: Dictionary) -> bool:
		return p.wanted and p.seen and _middle(p.e).distance_to(walk.goal) < WorldData.CELL)


## The ordinary chests no farther than `r` world units from the player (every thing, `held`; every storage and the cargoes
## of the boats, while something is searched for).
func _within(r: float) -> Array:
	var here: Vector3 = game.player.position + Vector3(0.0, 0.5, 0.0)
	var lo := Vector2i(floori((here.x - r) / WorldData.CELL), floori((here.z - r) / WorldData.CELL))
	var hi := Vector2i(floori((here.x + r) / WorldData.CELL), floori((here.z + r) / WorldData.CELL))
	var out := []
	_nearest = INF
	for e: Dictionary in game.placed.near(lo, hi):
		if not _kinds.has(e.item):
			_kinds[e.item] = Items.is_chest(e.item)
		if not held and (e.items == null or not _kinds[e.item] and not seek.on()):
			continue
		var d: float = game.placed.center(e).distance_to(here)
		if d <= r:
			out.append(e)
			_nearest = minf(_nearest, d)
	if seek.on():
		for id: int in game.boats.vessels:
			var e: Dictionary = game.boats.store_of(id)
			if not e.is_empty() and _middle(e).distance_to(here) <= r:
				out.append(e)
	return out


## Where storage `e` is: the middle of a thing set down, or of a boat (world units).
func _middle(e: Dictionary) -> Vector3:
	return game.boats.vessels[e.vessel].at if e.has("vessel") else game.placed.center(e)


## Gives each of `chests` its pin; the pins of others go.
func _take(chests: Array) -> void:
	var was := {}
	for cell: Variant in _pins:
		if _pins[cell].wanted:
			was[cell] = true
			_pins[cell].wanted = false
	var same := true
	for e: Dictionary in chests:
		var p: Dictionary = _pins.get(Placed.key_of(e), {})
		if p.is_empty():
			p = {"e": {}, "turn": 0, "at": Vector3.ZERO, "wanted": true, "picture": null, "many": 0, "clear": false, "asked": 0,
				"view": Vector4.INF, "seen": false, "floor": 0, "alpha": 0.0, "spot": Vector2.ZERO, "off": Vector2.ZERO,
				"to": Vector2.ZERO}
			_pins[Placed.key_of(e)] = p
			_order.append(p)
		p.wanted = true
		if not is_same(p.e, e) or p.turn != e.get("turn", 0):
			p.e = e
			p.turn = e.get("turn", 0)
			p.at = _lid_of(e)
			p.view = Vector4.INF
		same = was.erase(Placed.key_of(e)) and same
	if seek.on():
		for cell: Variant in was:
			_put_out(cell)
	if not same or not was.is_empty():
		_spread_for = Vector4.INF
		_to_look = _wanted()
	elif _to_look.is_empty():
		_to_look = _wanted()


func _wanted() -> Array:
	return _order.filter(func(p: Dictionary) -> bool: return p.wanted)


## The middle of the lid of chest `e` (a boat: over the middle of it as it is drawn), in world units.
func _lid_of(e: Dictionary) -> Vector3:
	if e.has("vessel"):
		var boat: Dictionary = game.boats.vessels[e.vessel]
		return boat.node.position + Vector3(0.0, boat.hull.top / PixelView.PIXELS_PER_UNIT, 0.0)
	var kind: String = Items.get_item(e.item).prop
	if not _tops.has(kind):
		var top := 0
		for v: Vector3i in VoxelProps.prop(kind).voxels:
			top = maxi(top, v.y + 1)
		_tops[kind] = top
	var mid: Vector3 = game.placed.center(e)
	return Vector3(mid.x, e.cell.y * WorldData.CELL + float(_tops[kind]) / PixelView.PIXELS_PER_UNIT, mid.z)


## The pins over boats go with them.
func _follow_boats() -> void:
	if not seek.on():
		return
	var px: float = PixelView.PIXELS_PER_UNIT * game.view.view_scale / _size()
	for p: Dictionary in _order:
		if not p.e.has("vessel") or not p.e.vessel in game.boats.vessels:
			continue
		var at := _lid_of(p.e)
		if at != p.at:
			p.at = at
			_still = false
			if p.spot.distance_to(PixelView.screen_plane(at) * px) > APART * 0.25:
				_spread_for = Vector4.INF


## Looks into the chest of pin `p` at `now`: what it holds most of, or of what is searched for, whether the player may take
## it and sees the chest.
func _look(p: Dictionary, now: int) -> void:
	if not p.wanted:
		return
	var picture: Texture2D = null
	var many := 0
	if held:
		picture = ItemIcons.of_item(p.e.item)
	elif p.e.items != null and (game.land == null or game.land.may_open(p.e)):
		var slots: Array = seek.found_in(p.e.items.slots) if seek.on() else p.e.items.slots
		var most: Variant = most_in(slots)
		picture = ItemIcons.of_stack(most)
		if seek.on() and most != null:
			for s: Array in slots:
				many += int(s[1]) if s[0] == most[0] else 0
	var seen := false
	if picture != null:
		var view := Vector4(PixelView.up.x, PixelView.up.y, PixelView.slope, game.chunks.top_level())
		if view != p.view or now - p.asked >= SIGHT_MSEC:
			p.view = view
			p.asked = now
			p.clear = _in_sight(p)
			var up: int = _cell_of(p.e).y - floori(game.player.position.y / WorldData.CELL + 0.1)
			p.floor = 0 if p.clear or absi(up) < FLOOR else signi(up)
			_still = false
		# What is searched for is told of through walls and floors too in a storage of the player's or their team's.
		seen = p.clear or seek.on() and _own(p.e)
	if seen and (picture != p.picture or many != p.many):
		p.picture = picture
		p.many = many
		_still = false
	if seen != p.seen:
		p.seen = seen
		_spread_for = Vector4.INF
	if seen and (seek.on() or held_glow):
		_light(p)
	elif seek.on():
		_put_out(Placed.key_of(p.e))


## The cell storage `e` stands on (a boat: the one its middle is in).
func _cell_of(e: Dictionary) -> Vector3i:
	return Vector3i((_middle(e) / WorldData.CELL).floor()) if e.has("vessel") else e.cell


## Whether storage `e` is the player's own or their team's: who set it down, or whose the boat is.
func _own(e: Dictionary) -> bool:
	return game.land == null or game.land.mine(int(game.boats.vessels[e.vessel].by if e.has("vessel") else e.get("by", 0)))


## Whether the chest of pin `p` is drawn and nothing stands between the middle of its lid and the eye.
func _in_sight(p: Dictionary) -> bool:
	return game.chunks.shows_thing(_cell_of(p.e)) and not game.chunks.covered(p.at - Vector3(0.0, 0.05, 0.0))


## The storage of pin `p` glows as it is drawn now, if it is a model of voxels (FoundGlow).
func _light(p: Dictionary) -> void:
	var boat: bool = p.e.has("vessel")
	var drawn: Array = game.boats.model_drawn(p.e.vessel) if boat else game.props.model_drawn(p.e)
	if drawn.is_empty():
		return
	if glow == null:
		glow = FoundGlow.new()
		game.world_root.add_child(glow)
	glow.put(Placed.key_of(p.e), drawn[0], drawn[1], not p.clear, drawn[2] if boat else 0, boat)


func _put_out(cell: Variant) -> void:
	if glow != null:
		glow.drop(cell)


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
	for p: Dictionary in _order:
		if p.alpha <= 0.0:
			continue
		var at: Vector2 = (game.view.screen_of(p.at) - t.origin).floor()
		if not screen.has_point(at):
			continue
		# The plate's middle from the tip.
		var mid: Vector2 = p.off.round() - Vector2(0.0, TIP + SIDE * 0.5)
		shown.append([p, at, mid])
		# The stems first, all under the plates.
		draw_set_transform(at / k, 0.0, Vector2(px, px) / k)
		_draw_stem(mid, UiStyle.ACCENT if _is_lit(p) else UiStyle.DARK_INK, p.alpha)
	for s: Array in shown:
		var p: Dictionary = s[0]
		draw_set_transform(s[1] / k, 0.0, Vector2(px, px) / k)
		var tint := Color.WHITE if p.clear or p.many == 0 else PALE
		tint.a *= p.alpha
		var corner: Vector2 = s[2] - Vector2(SIDE, SIDE) * 0.5
		draw_texture(_plate(_is_lit(p)), corner, tint)
		draw_texture(p.picture, s[2] - Vector2(PICTURE, PICTURE) * 0.5, tint)
		if p.many > 0 and p.floor != 0:
			_draw_floor(corner - Vector2(4.0, 2.0), p.floor, p.alpha)
	# The counts last and in the interface's own letters: at the lower right of the plates, as in a cell of the bag, over a
	# third of a small plate at most.
	var times := maxf(roundf(px / (2.0 * k.x)), 1.0)
	var over := minf((COUNT_TALL - 3.0) * times, SIDE * px / k.y / 3.0)
	for s: Array in shown:
		if s[0].many > 1:
			_draw_count(s[0].many, (s[1] + (s[2] + Vector2(SIDE, SIDE) * 0.5) * px) / k, times, over, s[0].alpha)
	draw_set_transform(Vector2.ZERO)


## Whether pin `p` is amber: over a storage that holds what is searched for, or over the one lit in the bag's window.
func _is_lit(p: Dictionary) -> bool:
	return p.many > 0 or is_same(p.e, _lit)


## The mark of a storage on another floor, at `at`: an arrow up (`way` 1) or down (-1) on a dark chip.
func _draw_floor(at: Vector2, way: int, alpha: float) -> void:
	var ink := Color(UiStyle.DARK_INK, alpha)
	draw_rect(Rect2(at + Vector2(1.0, 0.0), Vector2(9.0, 8.0)), ink)
	draw_rect(Rect2(at + Vector2(0.0, 1.0), Vector2(11.0, 6.0)), ink)
	for i in 4:
		draw_rect(Rect2(at + Vector2(5 - i, 2 + i if way > 0 else 5 - i), Vector2(1 + 2 * i, 1)), Color(UiStyle.ACCENT, alpha))


## `many` on a dark chip at `corner` (interface pixels), the lower right corner of a plate, `over` pixels of it over the
## plate, `times` as large as the interface's text.
func _draw_count(many: int, corner: Vector2, times: float, over: float, alpha: float) -> void:
	var text := "×%d" % many
	var wide: float = roundf(UiStyle.text_width(text, UiStyle.FONT_SIZE, UiStyle.font())) + 3.0
	draw_set_transform((corner - Vector2((wide - 4.0) * times, over)).round(), 0.0, Vector2(times, times))
	var ink := Color(UiStyle.DARK_INK, alpha)
	draw_rect(Rect2(1.0, 0.0, wide - 2.0, COUNT_TALL), ink)
	draw_rect(Rect2(0.0, 1.0, wide, COUNT_TALL - 2.0), ink)
	draw_string(UiStyle.font(), Vector2(2.0, COUNT_TALL - 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE,
		Color(UiStyle.INK, alpha))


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
