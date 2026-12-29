extends RefCounted
## Ivy on walls (backlog 2аг item 4, content/plants/ivy): an item with `climbs` set down at the foot of a wall is the root
## of an ivy that climbs it, a full one in `climbs` days of the game. Its record holds the root's cell, the wall it climbs
## (`turn`), the day it was planted (`set_day`) and the cells of the wall it was cut from (`text`, clean); the stems and
## leaves are worked out from those and the wall by whoever draws them (IvyModel), so nothing is told as it grows. A cell
## of it is cut off with a blade (`cuts`) and stays bare (cut); the root's own cell cut, the whole ivy is gone. On walls
## older than its item's `sprouts_after` days one comes up by itself now and then (sprout), never by a place somebody
## cleared of one (`cleared`). It harms nothing. A rule of the server; the static part is read by the client too.

const Items := preload("res://src/shared/content/items.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Dice := preload("res://src/shared/game/dice.gd")

const CELL := WorldData.CELL
const CHUNK := WorldData.CHUNK
## How far along the wall to either side of its root and how high an ivy reaches, in cells.
const WIDE := 8
const HIGH := 9
const ROW := WIDE * 2 + 1
## Letters of `text`: four cells each.
const LETTERS := (ROW * HIGH + 3) / 4
const HEX := "0123456789abcdef"
## The tools (Tools' `tool` of the item held) that cut ivy.
const BLADES := ["knife", "sickle"]
## The `marks` of the grounds it takes root in.
const EARTH := ["soil", "turf", "moss", "peat"]
## The backs of a thing by its turn (PlacedStore.SIDES): the way to the wall.
const SIDES: Array[Vector3i] = [Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(-1, 0, 0)]
## What a cell of the wall is to an ivy: nothing it may touch (a window, a door, what hangs there), the open air beside the
## wall, the wall.
enum { SHUT, AIR, WALL }

## Seconds between two looks at the ivies' walls, and between two looks for a wall one may come up at.
const EVERY := 2.0
const SPROUT_EVERY := 10.0
## How many built cells are tried in a look, and the chance there is a look at all: about one ivy in ten days of the game
## spent by an old house.
const TRIES := 8
const CHANCE := 0.01
## A wall is climbed by itself only this high at least, no nearer than this to another ivy or a place cleared of one (cells).
const WALL_LEAST := 3
const APART := 12
## The most places cleared that are remembered, the oldest let go first.
const CLEARED_MOST := 512

var placed
var clock
var players: Array = []
## The roots' cells somebody took an ivy away from.
var cleared: Array[Vector3i] = []
var _wait := 0.0
var _sprout_wait := 0.0


## Whether thing `e` is an ivy.
static func is_ivy(e: Dictionary) -> bool:
	return e.has("item") and climbs(e.item) > 0.0


## The days item `id` takes to climb a wall in full, 0 for one that does not climb.
static func climbs(id: String) -> float:
	return float(Items.get_item(id).get("climbs", 0.0))


## The way along the wall of an ivy turned `turn`: to the right of one who looks at it.
static func along(turn: int) -> Vector3i:
	var out := -SIDES[turn]
	return Vector3i(out.z, 0, -out.x)


## The open cell before the wall `a` cells along and `y` up from the root of ivy `e`.
static func front(e: Dictionary, a: int, y: int) -> Vector3i:
	return e.cell + along(e.turn) * a + Vector3i(0, y, 0)


## Whether [a, y] is a cell an ivy may reach.
static func within(a: int, y: int) -> bool:
	return absi(a) <= WIDE and y >= 0 and y < HIGH


## Whether cell `c` of world `w` is soil an ivy takes root in: natural or laid, its marks one of EARTH.
static func earth(w, c: Vector3i) -> bool:
	return Mat.RECORDS[w.get_cell(c.x, c.y, c.z)].get("marks", "none") in EARTH


## Whether cell `c` of world `w` is a wall an ivy climbs: a solid cell, no tree's trunk.
static func wall(w, c: Vector3i) -> bool:
	return w.is_solid(c.x, c.y, c.z) and w.get_cell(c.x, c.y, c.z) != Mat.LOG


## Whether the item in the hand, record `item`, cuts ivy.
static func cuts(item: Dictionary) -> bool:
	return item.get("tool", "") in BLADES


## How far ivy `e` has grown on day `today`, 0 to 1 (one of no known day in full).
static func age(e: Dictionary, today: int) -> float:
	var day := int(e.get("set_day", -1))
	return 1.0 if day < 0 or today < 0 else clampf((today - day) / climbs(e.item), 0.0, 1.0)


## The cells cut off as a record keeps them: "" for none, else LETTERS letters, a bit a cell (is_cut).
static func clean(text: String) -> String:
	if text.length() != LETTERS:
		return ""
	var any := false
	for i in LETTERS:
		if not HEX.contains(text[i]):
			return ""
		any = any or text[i] != "0"
	return text if any else ""


static func is_cut(text: String, a: int, y: int) -> bool:
	if text == "" or not within(a, y):
		return false
	var i := y * ROW + a + WIDE
	return HEX.find(text[i >> 2]) & (1 << (i & 3)) != 0


## `text` with cell [a, y] cut off too.
static func with_cut(text: String, a: int, y: int) -> String:
	var i := y * ROW + a + WIDE
	var out := text if text != "" else "0".repeat(LETTERS)
	out[i >> 2] = HEX[HEX.find(out[i >> 2]) | (1 << (i & 3))]
	return out


## How far (straight, in cells) from its root an ivy of `age` reaches at most.
static func reach(at: float) -> float:
	return lerpf(1.5, WIDE + HIGH * 0.5, at)


## The cells the things near ivy `e` in the world of `things` (Placed) fill, an open door those it stands in shut; no other
## ivy's.
static func filled(things, e: Dictionary) -> Dictionary:
	var side := along(e.turn).abs() * (WIDE + 1) + SIDES[e.turn].abs()
	var out := {}
	for t: Dictionary in things.near(Vector2i(e.cell.x - side.x, e.cell.z - side.z), Vector2i(e.cell.x + side.x, e.cell.z + side.z)):
		if not is_ivy(t):
			for c: Vector3i in things.volume_of(t.item, t.cell, int(t.get("turn", 0))):
				out[c] = true
	return out


## What the cell of the wall [a, y] is to ivy `e` in the world of `things` (Placed): SHUT, AIR or WALL. `full`: the cells
## filled by things (filled).
static func wall_at(things, e: Dictionary, a: int, y: int, full: Dictionary) -> int:
	if y < 0:
		return SHUT
	var w = things.world
	var f := front(e, a, y)
	var b: Vector3i = f + SIDES[e.turn]
	if w.get_cell(f.x, f.y, f.z) != Mat.AIR or full.has(f) or full.has(b) or not things.light_at(f).is_empty():
		return SHUT
	if w.is_solid(b.x, b.y, b.z):
		return WALL if within(a, y) and wall(w, b) else SHUT
	return AIR


## `who` cuts ivy `e` off cell [a, y] of its wall with the blade in the hand: a cutting for the bag, the cell bare for
## good; off the root's own cell, the whole ivy. False where it cannot be done.
func cut(who, e: Dictionary, a: int, y: int) -> bool:
	if not is_ivy(e) or not within(a, y) or is_cut(e.get("text", ""), a, y) or not cuts(Items.get_item(str(who.held()))):
		return false
	if Vector2(a, y).length() > reach(age(e, clock.day)) or wall_at(placed, e, a, y, filled(placed, e)) != WALL or not placed.lets(who, e, "build"):
		return false
	var root := a == 0 and y == 0
	if who.give(e.item, 1) < 1 and not root:
		who.nag("full", "[the_bag_is_full]")
		return false
	if root:
		take_root(e)
	else:
		placed.cut_ivy(e, with_cut(e.get("text", ""), a, y))
	return true


## Ivy `e` is taken away by somebody: none comes up by itself there again.
func take_root(e: Dictionary) -> void:
	note_cleared(e.cell)
	placed.take_away(e)


func note_cleared(cell: Vector3i) -> void:
	cleared.append(cell)
	if cleared.size() > CLEARED_MOST:
		cleared.pop_front()


## `seconds` of play go by: an ivy whose root lost its wall is gone; now and then one comes up on an old wall.
func step(seconds: float) -> void:
	if placed == null or clock == null:
		return
	_wait -= seconds
	if _wait <= 0.0:
		_wait = EVERY
		for e: Dictionary in placed.ivies.duplicate():
			if not holds(e):
				placed.take_away(e)
	_sprout_wait -= seconds
	if _sprout_wait <= 0.0:
		_sprout_wait = SPROUT_EVERY
		if not players.is_empty() and Dice.unit() < CHANCE:
			var p = players[Dice.below(players.size())]
			sprout(Vector2i(floori(p.position.x / CELL), floori(p.position.z / CELL)))


## Whether the wall at the root of ivy `e` still stands; one of a land not made whole yet does.
func holds(e: Dictionary) -> bool:
	var w = placed.world
	var b: Vector3i = e.cell + SIDES[e.turn]
	for c: Vector3i in [e.cell, b]:
		var chunk = w.chunk_at(c.x, c.z)
		if chunk == null or not chunk.final:
			return true
	return wall(w, b) and earth(w, e.cell + Vector3i.DOWN) and not w.is_solid(e.cell.x, e.cell.y, e.cell.z)


## Looks at TRIES cells built in a chunk by column `at` for the foot of an old wall, and an ivy comes up at the first.
## The ivy, or {}.
func sprout(at: Vector2i) -> Dictionary:
	var id := ""
	for i: String in Items.IDS:
		if climbs(i) > 0.0 and int(Items.get_item(i).get("sprouts_after", 0)) > 0:
			id = i
			break
	var w = placed.world
	var key: Vector2i = WorldData.chunk_key(at.x, at.y) + Vector2i(Dice.below(3) - 1, Dice.below(3) - 1)
	var days: Dictionary = w.built.get(key, {})
	var chunk = w.chunks.get(key)
	if id == "" or days.is_empty() or chunk == null or not chunk.final or clock.season == clock.WINTER:
		return {}
	var cells := days.keys()
	for i in TRIES:
		var b: Vector3i = cells[Dice.below(cells.size())]
		if clock.day - int(days[b]) < int(Items.get_item(id).sprouts_after):
			continue
		var turn := Dice.below(4)
		var c: Vector3i = b - SIDES[turn]
		if fits(c, turn):
			return placed.put(id, c, {"turn": turn, "by": 0})
	return {}


## Whether an ivy may come up by itself in cell `c`, the wall on its side `turn`: natural ground under it, the open sky over
## it, a wall high enough, nothing there and none near.
func fits(c: Vector3i, turn: int) -> bool:
	var w = placed.world
	var b: Vector3i = c + SIDES[turn]
	if w.get_cell(c.x, c.y, c.z) != Mat.AIR or w.blockers.has(c) or not w.chunk_at(c.x, c.z).final:
		return false
	if not earth(w, c + Vector3i.DOWN) or not w.is_natural(c.x, c.y - 1, c.z):
		return false
	for k in WALL_LEAST:
		if not wall(w, b + Vector3i(0, k, 0)) or w.get_cell(c.x, c.y + k, c.z) != Mat.AIR:
			return false
	# Out of doors: under the open sky a step or two before the wall (over the root itself the eaves may hang).
	var open := false
	for k in [0, 1, 2]:
		var o: Vector3i = c - SIDES[turn] * k
		if w.get_cell(o.x, o.y, o.z) != Mat.AIR:
			break
		open = open or w.roof_level(o.x, o.z) < o.y
	if not open:
		return false
	for e: Dictionary in placed.ivies:
		if _near(e.cell, c):
			return false
	return not cleared.any(func(o: Vector3i) -> bool: return _near(o, c))


static func _near(a: Vector3i, b: Vector3i) -> bool:
	return absi(a.x - b.x) <= APART and absi(a.z - b.z) <= APART


## The places cleared of ivy for the save: x, y, z in turn.
func to_saved() -> Array:
	var out := []
	for c in cleared:
		out.append_array([c.x, c.y, c.z])
	return out


## What to_saved gave, checked.
func from_saved(saved: Variant) -> void:
	cleared = []
	if not saved is Array or not saved.all(func(v: Variant) -> bool: return v is int or v is float and is_finite(v)):
		return
	for i in range(0, mini(saved.size(), CLEARED_MOST * 3) - 2, 3):
		cleared.append(Vector3i(int(saved[i]), int(saved[i + 1]), int(saved[i + 2])))
