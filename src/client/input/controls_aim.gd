extends "res://src/client/input/controls_base.gd"
## The controls' part (Controls) that finds what is aimed at: a thing set down, a planned one, a beast, a pond, a trunk,
## the body in front.

const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const BarkHang := preload("res://src/client/view/models/bark_hang.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")

## A button or finger held on the world: {"button", "hand", "dig", "pos", "held", "pending"
## (not worked yet), "normal", "first", "last" (the plane and the first and last cells
## of a placing stroke) and "axis" (the way a line goes, -1 until it has moved)}; a
## stroke of the build mode's blueprint has "plan" (the shape's kind, BuildMode.start_stroke)
## and draws when it ends.
var stroke := {}
## That the action button would take the beast's body ahead (front_kind «take»), as
## looked for the feet, the facing, the hand and the body of `_body_for`, kept LABEL_TIME
## (till `_body_until`, msec) while it waits for the body: front_kind is too much for
## every frame on a phone.
var _body_for := []
var _body_until := 0

## How near to a trunk's middle line (image pixels) a tap is on it, how high the trunk is tapped (cells), and how far
## from the player it is looked for (cells).
const TRUNK_TAP := 14.0
const TRUNK_HIGH := 5.0
const TRUNK_LOOK := 16


## The cell of the trunk giving sap (Placed.sap_trunks) drawn under screen point `pos`, null for none: a trunk is thicker
## than its cells, and its crown hangs before it.
func _sap_trunk_at(pos: Vector2) -> Variant:
	var view = game.view
	var at: Vector2 = (pos - view.container.global_position) / view.view_scale
	var best: Variant = null
	var best_d := TRUNK_TAP
	for col: Vector2i in game.placed.sap_trunks(Vector3i((game.player.position / CELL).floor()), TRUNK_LOOK):
		var foot: Vector3i = game.actions.trunk_cell(game.character, col)
		var low: Vector2 = view.image_of((Vector3(foot) + Vector3(0.5, 0.0, 0.5)) * CELL)
		var high: Vector2 = view.image_of((Vector3(foot) + Vector3(0.5, TRUNK_HIGH, 0.5)) * CELL)
		var d := Geometry2D.get_closest_point_to_segment(at, low, high).distance_to(at)
		if d < best_d:
			best_d = d
			best = foot
	return best

## The action button's label follows what is in front (action_name), this often in
## seconds: front_kind looks round the player, too much for every frame on a phone.
const LABEL_TIME := 0.25


## Whether a tap at `pos`, on `target` (Gathering.target_at), starts marking the land: on one's own post or in its
## first square, on the ground or on what only stands there (a wall, a lamp). A chest, a door, a thing lying there
## answers its own tap.
func marks_land(pos: Vector2, target: Dictionary) -> bool:
	return game.land.has_own() and not game.gathering.answers(target) and _on_post_square(pos, pick(pos))


## Whether a tap at `pos` (`hit` the cell picked there) falls in the first square of a
## post of the player's (or their team's): on its ground, on the post, or on anything
## standing in the square up to the post's height, unless the world hides it.
func _on_post_square(pos: Vector2, hit: Dictionary) -> bool:
	if not hit.is_empty() and game.land.is_post_square(hit.cell):
		return true
	var ray := _ray(pos)
	var far := INF if hit.is_empty() else _enter(ray[0], ray[1], hit.cell)
	return game.land.hits_post_square(ray[0], ray[1], far)


## The nearest ghost cell of the blueprint under screen point `pos`, before the cell the
## view meets there and not above the cut; null for none.
func ghost_at(pos: Vector2) -> Variant:
	var cells: Dictionary = game.plans.cells
	if cells.is_empty():
		return null
	var ray := _ray(pos)
	var o: Vector3 = ray[0]
	var d: Vector3 = ray[1]
	var hit := pick(pos)
	var far := INF if hit.is_empty() else _enter(o, d, hit.cell)
	var best: Variant = null
	var top: int = game.chunks.top_level()
	for c: Vector3i in cells:
		if c.y > top or Plans.is_mark(cells[c]):
			continue
		var t := _enter(o, d, c)
		if t < far:
			far = t
			best = c
	return best


## pick with the blueprint's ghost blocks standing as blocks (BuildMode: a thing set down by
## the blueprint goes onto, against or into them, Placed.ghost_spot): the nearer of what the
## view meets and the ghost block the ray enters first (not above the cut), with the face it
## enters by as the normal.
func pick_planned(pos: Vector2, past_leaves := false) -> Dictionary:
	var hit := pick(pos, past_leaves)
	if game.plans.cell_count() == 0:
		return hit
	var ray := _ray(pos)
	var o: Vector3 = ray[0]
	var d: Vector3 = ray[1]
	var far := INF if hit.is_empty() else _enter(o, d, hit.cell)
	var best: Variant = null
	var top: int = game.chunks.top_level()
	for c: Vector3i in game.plans.cells:
		if c.y <= top and game.plans.block_at(c):
			var t := _enter(o, d, c)
			if t < far:
				far = t
				best = c
	if best == null:
		return hit
	return {"cell": best, "normal": BuildMode.face_in(Vector3(best), o, d)}


## The ghost thing of the blueprint (Plans.things) under screen point `pos`: one of its cells
## the ray enters before (or in) the cell the view meets there, not above the cut; {} for none.
func ghost_thing_at(pos: Vector2) -> Dictionary:
	if game.plans.no_things():
		return {}
	var ray := _ray(pos)
	var o: Vector3 = ray[0]
	var d: Vector3 = ray[1]
	var ends := _view_ends(pos, o, d)
	var nearest := INF
	var best := {}
	var top: int = game.chunks.top_level()
	for t: Dictionary in game.plans.things:
		# One to hang on a trunk is drawn out of its bark, off its cells (PlanThings).
		var off := BarkHang.off_of(game.placed, t)
		var end := _end_for(ends, t)
		for c: Vector3i in t.cells:
			if c.y > top:
				continue
			# A ghost door in a wall built fills the very cells the view meets.
			var at := _enter(o - off / CELL, d, c)
			if at <= minf(end, nearest) and at < INF:
				nearest = at
				best = t
	return best


## The thing set down (a placed thing or a light, within the hands' reach) under screen
## point `pos` in the build mode: one of the cells it fills (as high as it stands, a door's
## too) the ray enters before (or in) the cell the view meets there, not above the cut;
## {"prop": it, "at"} or {} for none. Not by a finger's radius on the screen as gathering
## is (Gathering.target_at): a tap beside a door does not take the door (user 2026-11-26).
func placed_at(pos: Vector2) -> Dictionary:
	var ray := _ray(pos)
	var o: Vector3 = ray[0]
	var d: Vector3 = ray[1]
	var ends := _view_ends(pos, o, d)
	var nearest := INF
	var best := {}
	var top: int = game.chunks.top_level()
	var me: Vector3 = game.player.position + Vector3(0.0, 0.5, 0.0)
	for e: Dictionary in game.placed.things + game.placed.lights:
		var mid: Vector3 = game.placed.center(e)
		if mid.distance_to(me) > WorldActions.HAND_REACH:
			continue
		# One hung on a trunk is drawn out of its bark, off its cells (Props.off_of).
		var off: Vector3 = game.props.off_of(e)
		# Never `typed = [..] if c else typed`: the untyped literal aborts the function, so a
		# light within reach left every thing untouchable in the build mode (the user's report,
		# 2026-11-29: nothing is taken up or moved).
		var cells: Array[Vector3i] = [e.cell]
		if not Placed.is_light(e):
			cells = game.placed.volume_of(e.item, e.cell, int(e.get("turn", 0)))
		var end := _end_for(ends, e)
		for c: Vector3i in cells:
			if c.y > top:
				continue
			var at := _enter(o - off / CELL, d, c)
			if at <= minf(end, nearest) and at < INF:
				nearest = at
				best = {"prop": e, "at": mid + off}
	return best


## How far along ray `o`, `d` of screen point `pos` (in cells) the view goes: [to the cell it meets, to the first one that
## is no crown's leaves] (pick); INF where it meets none.
func _view_ends(pos: Vector2, o: Vector3, d: Vector3) -> PackedFloat64Array:
	var hit := pick(pos)
	var end := INF if hit.is_empty() else _enter(o, d, hit.cell)
	if hit.is_empty() or game.world.get_cell(hit.cell.x, hit.cell.y, hit.cell.z) != Mat.LEAVES:
		return PackedFloat64Array([end, end])
	hit = pick(pos, true)
	return PackedFloat64Array([end, INF if hit.is_empty() else _enter(o, d, hit.cell)])


## Which of `ends` (_view_ends) the thing `e` is seen before: the cells of a crown do not hide one on a trunk.
func _end_for(ends: PackedFloat64Array, e: Dictionary) -> float:
	return ends[1] if ends[1] != ends[0] and BarkHang.on_trunk(game.placed, e) else ends[0]


## How far along ray `o`, `d` (in cells) it enters cell `c`; INF when it misses it.
static func _enter(o: Vector3, d: Vector3, c: Vector3i) -> float:
	var t0 := -INF
	var t1 := INF
	for axis in 3:
		var lo := float(c[axis])
		var hi := lo + 1.0
		if absf(d[axis]) < 0.000001:
			if o[axis] < lo or o[axis] > hi:
				return INF
			continue
		var a := (lo - o[axis]) / d[axis]
		var b := (hi - o[axis]) / d[axis]
		t0 = maxf(t0, minf(a, b))
		t1 = minf(t1, maxf(a, b))
	return t0 if t0 <= t1 and t1 >= 0.0 else INF


## A placing stroke with the line brush keeps to the way it first moved from its first
## cell; other brushes go anywhere in the plane.
func _on_line(cell: Vector3i) -> Vector3i:
	if not brush_record().get("line", false):
		return cell
	var d: Vector3i = cell - stroke.first
	if stroke.axis < 0:
		if d == Vector3i.ZERO:
			return cell
		var a := Vector3(absi(d.x), absi(d.y), absi(d.z))
		stroke.axis = 0 if a.x >= a.y and a.x >= a.z else (1 if a.y >= a.z else 2)
	var out: Vector3i = stroke.first
	out[stroke.axis] = cell[stroke.axis]
	return out

## How near the point on the screen an animal must be drawn for a tap with a bow, a sling or
## a spear to shoot at it, in pixels of the world image (a finger, a mouse pointer).
const SHOT_FINGER := 16.0
const SHOT_POINTER := 9.0


## The animal (of the client's Wildlife) drawn nearest screen point `pos` within the range of the weapon that
## shoots in hand (see shot_at), null for none.
func animal_at(pos: Vector2):
	var arm := Tools.weapon(held())
	if not Tools.shoots(arm) or game.wildlife == null or game.player == null:
		return null
	var view = game.view
	var vp_pos: Vector2 = (pos - view.container.global_position) / view.view_scale
	var me: Vector3 = game.player.position
	var reach: float = float(arm.range) * CELL
	var best: Variant = null
	var best_d: float = SHOT_FINGER if touch else SHOT_POINTER
	for a in game.wildlife.animals:
		if a.gone or a.flying or a.state == "den" or Vector2(a.pos.x - me.x, a.pos.z - me.z).length() > reach:
			continue
		var d: float = view.image_of(a.pos + Vector3(0.0, a.lift + 0.3, 0.0)).distance_to(vp_pos)
		if d < best_d:
			best_d = d
			best = a
	return best

## How near the point on the screen (pixels of the world image) an animal's middle must be drawn for a tap to be a tap
## on it (tame_at, tended_at), by a finger or a pointer: nearer than for a shot, so the ground of a yard full of hens
## is still tapped. The middle of a small one is a point BEAST_MIDDLE (world units) over its feet, of a bigger one as
## much of its body as is farther than that from its edges.
const BEAST_FINGER := 12.0
const BEAST_POINTER := 8.0
const BEAST_MIDDLE := 0.3
## So many pixels round the middle of the cart behind one are its body.
const CART_FINGER := 6.0


## The animal tapped at screen point `pos`, of those `may` (a call of one) lets through: the one whose middle is drawn
## nearest, null for none and where a thing to take or open is drawn nearer the point.
func _beast_at(pos: Vector2, may: Callable):
	# A server's animals are there before play begins, their pictures only from then on (Creatures.watch).
	if game.wildlife == null or game.player == null or not game.ready_to_play:
		return null
	var view = game.view
	var vp_pos: Vector2 = (pos - view.container.global_position) / view.view_scale
	var best: Variant = null
	var best_d: float = BEAST_FINGER if touch else BEAST_POINTER
	for a in game.wildlife.animals:
		if a.gone or a.flying or a.state == "den":
			continue
		var body: Vector2 = game.creatures.looks[a.kind].body
		var low: Vector2 = view.image_of(a.pos + Vector3(0.0, a.lift + BEAST_MIDDLE, 0.0))
		var top: Vector2 = view.image_of(a.pos + Vector3(0.0, a.lift + maxf(BEAST_MIDDLE, body.y - BEAST_MIDDLE), 0.0))
		var half := maxf(0.0, body.x * 0.5 - BEAST_MIDDLE) * PixelView.PIXELS_PER_UNIT
		# Of two bodies under the finger the one whose middle is nearer.
		var d := vp_pos.distance_to(Vector2(clampf(vp_pos.x, low.x - half, low.x + half), clampf(vp_pos.y, top.y, low.y))) \
				+ 0.01 * vp_pos.distance_to((low + top) * 0.5)
		if a.tack >= Tack.CARTED:
			# The cart behind it is it too.
			var cart: Vector3 = game.carts.middle(a)
			if cart.is_finite():
				d = minf(d, maxf(0.0, vp_pos.distance_to(view.image_of(cart)) - CART_FINGER))
		if d < best_d and may.call(a):
			best_d = d
			best = a
	if best == null:
		return null
	var thing: Dictionary = game.gathering.target_at(pos)
	if thing.has("at") and view.image_of(thing.at).distance_to(vp_pos) < best_d:
		return null
	return best


## The tame animal under screen point `pos` that has a menu (AnimalMenu), null for none. With a weapon in the hand only the
## player's own and their team's: another's is struck by the tap.
func tame_at(pos: Vector2):
	var armed: bool = not Tools.weapon(held()).is_empty()
	return _beast_at(pos, func(b) -> bool: return b.owner >= 0 and (not armed or game.land.mine(b.owner)))


## The boat or raft sat in, under screen point `pos`: {"vessel": id, "at"} (Gathering.target_at knows the others), {} when the
## finger is not on it, or the hand holds what works on the water round it.
func own_vessel_at(pos: Vector2) -> Dictionary:
	var id: int = game.character.vessel
	var vessels: Dictionary = game.boats.vessels
	if id == 0 or not vessels.has(id) or not (use_of() in ["hand", ""]):
		return {}
	var v: Dictionary = vessels[id]
	return {"vessel": id, "at": v.at} if game.gathering.off_vessel(v, pos) <= OWN_VESSEL else {}

## How near the middle line of the boat sat in (pixels of the world image) a finger is on it.
const OWN_VESSEL := 10.0


## The animal under screen point `pos` a tap there tends with what the hand in use holds (by_hand), null for none. A wild
## one only within the hand's reach: walked up to, it runs.
func tended_at(pos: Vector2):
	return _beast_at(pos, func(b) -> bool: return by_hand(b) != "" and (b.owner >= 0 or not _beyond(b, WorldActions.ASKS.hand)))


## What the hand in use does to animal `a` (WorldActions.by_hand): "feed", "shear", "milk" or "".
func by_hand(a) -> String:
	return game.actions.by_hand(game.character, a) if game.actions != null else ""


## Whether animal `a` stands farther from the player than `reach` (world units over the ground, past its body).
func _beyond(a, reach: float) -> bool:
	return Vector2(a.pos.x - game.player.position.x, a.pos.z - game.player.position.z).length() - a.radius > reach


## What a click at screen point `pos` does with a pond (pond_kind: "pour", "release" or "") with the player turned
## to the cell under it, a cell or two away: a full bucket poured into the pit there, a live fish let out into the
## water (the user's pick 2026-12-17: the mouse does it as the action button does). With `keep` the player is left
## turned that way when there is pond work, else the way they faced is put back.
func pond_at(pos: Vector2, keep := false) -> String:
	if game.actions == null or game.character == null or game.player == null or held() == "" or use_of() != "eat":
		return ""
	var hit := pick(pos)
	if hit.is_empty():
		return ""
	# The open cell before the face under the pointer: a pit's floor is mostly hidden by its near rim, its far wall shows.
	var at: Vector3i = hit.cell + hit.normal
	var p: Vector3 = game.player.position / CELL
	var to := Vector2(at.x + 0.5 - p.x, at.z + 0.5 - p.z)
	if to.length() < POND_CLICK_NEAR or to.length() > POND_CLICK_FAR:
		return ""
	var was: String = game.player.facing
	game.player.facing = SpriteSheet.direction_of(to)
	var kind := pond_kind()
	if not keep or kind == "":
		game.player.facing = was
	return kind

## How far from the player's middle, in cells, a click with a bucket or a fish may be for pond work (pond_at).
const POND_CLICK_NEAR := 0.3
const POND_CLICK_FAR := 2.5


## What the action button would do to a beast's body before the feet (WorldActions.take_body):
## "lies" it takes it, "falls" it waits for it (its death still drawn, Creatures.falling),
## "" it does something else.
func front_body() -> String:
	if game.actions == null or game.character == null:
		return ""
	var who = game.character
	var body: Array = game.actions.body_ahead(who)
	if body.is_empty():
		return ""
	var key := [who.feet(), who.facing_step(), held(), body]
	var now := Time.get_ticks_msec()
	if key != _body_for or now >= _body_until:
		if game.actions.front_kind(who) != "take":
			_body_for = []
			return ""
		_body_for = key
		_body_until = now + int(LABEL_TIME * 1000.0)
	if game.creatures != null and game.creatures.falling(body[0], game.world.drops[body[0]][body[1]]):
		return "falls"
	return "lies"
