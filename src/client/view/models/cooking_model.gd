extends RefCounted
## What cooks at a fire as it is drawn there (Cooking), the user's pick 2026-12-23. Round a campfire each piece of what is
## roasted is held to the flames on a stick of its own, raw at first and browner as it gets done (the models of the raw thing
## and of what it becomes, one's colours going over into the other's); what is boiled is in a clay pot on a bar over the
## fire, the dish's colour in it. In a hearth they hang over its coals, and what is ready stands on its shelf.
## In voxels, the fire's north-west corner at the origin. Client only: read from what lies in the fire's slots (foods).
##
## The mesh is put together of parts (a piece on its stick, the pot, the bar), each with a contour of its own
## (VoxelContour), so what hangs before another thing does not run into it. A part is kept once it is made: a step
## browner costs the one piece, on the phone a frame has no room for all of them (9 ms on a PC, 2026-12-23).

const Crafting := preload("res://src/shared/content/crafting.gd")
const Dishes := preload("res://src/shared/content/dishes.gd")
const DishIcons := preload("res://src/client/common/dish_icons.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const MeshBuffers := preload("res://src/client/world/mesh_buffers.gd")
const VoxelContour := preload("res://src/client/view/models/voxel_contour.gd")
const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")

## The steps the raw colour goes over into the done one in.
const STEPS := 4
## The tool a dish that is boiled asks for (a recipe's `tools`).
const POT := "pot"
## The most voxels a piece at a campfire takes seen from above (a fish 9 x 5).
const PIECE_MOST := 45

const WOOD := Color("#6b4a2e")
const WOOD_DARK := Color("#50361f")
const IRON := Color("#3a393d")
const CLAY := Color("#b2663d")
const CLAY_DARK := Color("#8c4c2b")
const CLAY_LIGHT := Color("#c67c50")
const WATER := Color("#5f87a0")

## The parts made so far, by what they show (_part), and how many are kept.
const MOST_PARTS := 64
static var _parts := {}


## What is seen of station `e`: [slot, raw item, what it becomes, step 0..STEPS, in a pot] for each slot with something.
static func foods(e: Dictionary) -> Array:
	var out := []
	if e.get("items") == null:
		return out
	for i in e.items.slots.size():
		var s = e.items.slots[i]
		if s == null:
			continue
		var r := Crafting.get_recipe(str(e.items.works[i].get("recipe", ""))) if e.items.works.has(i) else {}
		if r.is_empty():
			out.append([i, s[0], Dishes.id_of(s[0], Inventory.text_of(s)), STEPS, _boiled(e.item, s[0])])
		else:
			out.append([i, s[0], r.id if r.has("dish") else r.makes, mini(STEPS - 1, floori(e.items.brewing(i) * STEPS)), POT in r.tools])
	return out


## Whether what station `at` makes as item `id` is boiled in a pot.
static func _boiled(at: String, id: String) -> bool:
	if Dishes.is_dish(id):
		return true
	var made := Crafting.made_at(at).filter(func(r: Dictionary) -> bool: return r.makes == id)
	return not made.is_empty() and made.all(func(r: Dictionary) -> bool: return POT in r.tools)


## The mesh of foods `what` (foods) at a campfire, or in a hearth (`hearth`) turned `turn` quarters.
static func mesh(what: Array, hearth: bool, turn := 0) -> ArrayMesh:
	var buf := MeshBuffers.new()
	if hearth:
		_in_hearth(buf, what, turn)
	else:
		_round_fire(buf, what)
	return buf.to_mesh()


## Adds the part named `key` to `buf`, made by `make` (it returns a VoxelModel) if it is not kept yet. `lift` voxels
## nearer to the eye than the parts before it, so that where two share a voxel the later is seen and they do not flicker.
static func _part(buf: MeshBuffers, key: String, make: Callable, lift := 0.0, turn := 0, contour := VoxelContour.LONG) -> void:
	key = "%s/%d/%s" % [key, turn, VoxelContour.on]
	if not _parts.has(key):
		if _parts.size() >= MOST_PARTS:
			_parts.clear()
		var m: VoxelModel = make.call()
		if turn != 0:
			var turned := VoxelModel.new()
			for p: Vector3i in m.voxels:
				turned.set_voxel(Placed.turn_voxels([p], VoxelModel.RES, turn)[0], m.voxels[p])
			m = turned
		_parts[key] = m.whole_faces(null, contour)
	buf.append(Vector3(0.0, lift, lift), _parts[key])


## The name of food `f` as it is now, for the part that shows it.
static func _name(f: Array) -> String:
	return "%s>%s %d" % [f[1], f[2], f[3]]


# --- Round a campfire -----------------------------------------------------------------

## Where a piece on a stick is held, by slot: before the flames to the left and to the right, over them from behind. The
## stick's foot and its tip in each, and how far aside the first two stand when a pot hangs between them. They hang nearer
## to the eye than the pot does, or its front would hide their contour (the user's ask 2026-12-23).
enum { LEFT, RIGHT, BEHIND }
const FEET := [Vector3(-1, 0, 13), Vector3(16, 0, 13), Vector3(8, 0, -2)]
const TIPS := [Vector3(3, 9, 13), Vector3(12, 9, 13), Vector3(8, 9, 2)]
const ASIDE := [-1, 1, 0]
## The steps a stick is laid out in.
const STICK := 12
## How far a part in front lies nearer to the eye than the one behind it (_part).
const NEARER := 0.02


static func _round_fire(buf: MeshBuffers, what: Array) -> void:
	# One pot hangs over the flames. It would hide a piece held over them from behind: that one goes where the pot's slot is.
	var hung := what.find_custom(func(f: Array) -> bool: return f[4])
	var pieces := []
	var taken := {}
	for k in what.size():
		var f: Array = what[k]
		if k == hung:
			_part(buf, "rack", _rack)
			_part(buf, "pot", _pot, NEARER)
			_part(buf, "in pot " + _name(f), _in_pot.bind(f), NEARER, 0, VoxelContour.NONE)
			continue
		var place := int(f[0]) % 3
		if hung >= 0 and place == BEHIND:
			place = int(what[hung][0]) % 3
		# A mod's fire of more slots shows the first at each place.
		if not taken.has(place):
			taken[place] = true
			pieces.append([f, place])
	for one: Array in pieces:
		var f: Array = one[0]
		var place: int = one[1]
		if f[4]:
			_part(buf, "by the fire %d %s" % [place, _name(f)], _small_pot.bind(f, [Vector3i(-1, 1, 8), Vector3i(12, 1, 8), Vector3i(5, 1, 0)][place]), 2.0 * NEARER)
		else:
			_part(buf, "on a stick %d %s %s" % [place, _name(f), hung >= 0], _on_stick.bind(f, place, hung >= 0), 2.0 * NEARER)


## A piece of food `f` on a stick stuck in the ground outside the stones: its end towards the flames, its long side along.
static func _on_stick(f: Array, place: int, by_pot: bool) -> VoxelModel:
	var m := VoxelModel.new()
	var aside := Vector3(ASIDE[place] if by_pot else 0, 0, 0)
	for k in STICK + 1:
		m.set_voxel(Vector3i(((FEET[place] as Vector3).lerp(TIPS[place], float(k) / STICK) + aside).round()), WOOD if k % 4 else WOOD_DARK)
	var size := _size(f)
	match place:
		LEFT:
			_food(m, f, Vector3(4.0 - size.x * 0.5, 9, 12.5) + aside, false)
		RIGHT:
			_food(m, f, Vector3(11.0 + size.x * 0.5, 9, 12.5) + aside, true)
		BEHIND:
			_food(m, f, Vector3(7.5, 9, 2.5), false)
	return m


## A bar on two forked sticks across the fire for the pot to hang from, by its bow.
const RACK_HIGH := 15


static func _rack() -> VoxelModel:
	var m := VoxelModel.new()
	for x: int in [0, 15]:
		for y in RACK_HIGH + 1:
			m.set_voxel(Vector3i(x, y, 7), WOOD if y % 4 else WOOD_DARK)
		m.set_voxel(Vector3i(x - 1, RACK_HIGH + 1, 7), WOOD)
		m.set_voxel(Vector3i(x + 1, RACK_HIGH + 1, 7), WOOD)
	for x in range(-1, 17):
		m.set_voxel(Vector3i(x, RACK_HIGH, 7), WOOD if x % 5 else WOOD_DARK)
	return m


## Where the pot over the flames hangs: its north-west corner.
const POT_AT := Vector3i(5, 7, 5)


## The pot over the flames, six voxels wide, and its bow.
static func _pot() -> VoxelModel:
	var m := VoxelModel.new()
	for y in 5:
		for x in 6:
			for z in 6:
				var d := Vector2(x - 2.5, z - 2.5).length_squared()
				if d > (4.6 if y == 0 else 8.6) or y >= 3 and d <= 4.6:
					continue
				m.set_voxel(POT_AT + Vector3i(x, y, z), CLAY_LIGHT if y == 4 else CLAY_DARK if y == 0 or y == 2 else CLAY)
	for p: Vector3i in [Vector3i(5, 12, 7), Vector3i(10, 12, 7), Vector3i(6, 13, 7), Vector3i(9, 13, 7), Vector3i(7, 14, 7), Vector3i(8, 14, 7)]:
		m.set_voxel(p, IRON)
	return m


## What boils in that pot.
static func _in_pot(f: Array) -> VoxelModel:
	var m := VoxelModel.new()
	var dish := _dish(f)
	for x in 6:
		for z in 6:
			if Vector2(x - 2.5, z - 2.5).length_squared() <= 4.6:
				m.set_voxel(POT_AT + Vector3i(x, 3, z), dish if (x + z) % 3 else dish.lightened(0.12))
	return m


## A pot five voxels wide with its north-west corner at `at`, food `f` in it: one that stands by the fire.
static func _small_pot(f: Array, at: Vector3i) -> VoxelModel:
	var m := VoxelModel.new()
	var dish := _dish(f)
	for y in 4:
		for x in 5:
			for z in 5:
				var d := Vector2(x - 2, z - 2).length_squared()
				if d > 5.1 or y == 3 and d <= 2.1:
					continue
				m.set_voxel(at + Vector3i(x, y, z), dish if y == 2 and d <= 2.1 else CLAY_LIGHT if y == 3 else CLAY_DARK if y == 1 else CLAY)
	return m


# --- In a hearth ------------------------------------------------------------------------

## The west edges of the two places in a hearth, beside its flames, the height of its bar and how deep it hangs, and the
## size of a piece there; the middles of the two places on its shelf, where what is ready stands.
const HEARTH_SPOTS := [3, 10]
const HEARTH_BAR := Vector2i(5, 7)
const PIECE := Vector3i(3, 3, 2)
const SHELF_SPOTS := [Vector3(3.5, 8, 3.5), Vector3(11.5, 8, 3.5)]


static func _in_hearth(buf: MeshBuffers, what: Array, turn: int) -> void:
	var cooks: Array = what.filter(func(f: Array) -> bool: return f[3] < STEPS)
	var ready: Array = what.filter(func(f: Array) -> bool: return f[3] >= STEPS)
	for k in mini(ready.size(), SHELF_SPOTS.size()):
		_part(buf, "on the shelf %d %s" % [k, _name(ready[k])], _on_shelf.bind(ready[k], k), k * NEARER, turn)
	if cooks.any(func(f: Array) -> bool: return not f[4]):
		_part(buf, "hearth's bar", _hearth_bar, 0.0, turn)
	for k in mini(cooks.size(), HEARTH_SPOTS.size()):
		_part(buf, "in the hearth %d %s" % [k, _name(cooks[k])], _over_coals.bind(cooks[k], HEARTH_SPOTS[k]), NEARER, turn)


static func _on_shelf(f: Array, spot: int) -> VoxelModel:
	var m := VoxelModel.new()
	_food(m, f, SHELF_SPOTS[spot], false)
	return m


static func _hearth_bar() -> VoxelModel:
	var m := VoxelModel.new()
	for x in range(3, 13):
		m.set_voxel(Vector3i(x, HEARTH_BAR.x, HEARTH_BAR.y), IRON)
	return m


## Food `f` over the coals of a hearth, its west edge at `x0`: a small pot on them, or a piece on the bar.
static func _over_coals(f: Array, x0: int) -> VoxelModel:
	var m := VoxelModel.new()
	if f[4]:
		var dish := _dish(f)
		for x in 3:
			for y in 4:
				for z in 3:
					m.set_voxel(Vector3i(x0 + x, 1 + y, HEARTH_BAR.y - 2 + z),
						(dish if x == 1 and z == 1 else CLAY_LIGHT) if y == 3 else CLAY if y % 2 else CLAY_DARK)
		return m
	var c := _shades(f)
	for x in PIECE.x:
		for y in PIECE.y:
			for z in PIECE.z:
				m.set_voxel(Vector3i(x0 + x, HEARTH_BAR.x - 2 + y, HEARTH_BAR.y - 1 + z), c[(x + y) % c.size()])
	return m


# --- The food itself ----------------------------------------------------------------------

## The model food `f` is drawn by now and the one its colours go over into (null for none), and how far they are.
static func _models(f: Array) -> Array:
	var raw := VoxelProps.drop(Items.get_item(f[1]))
	var made := VoxelProps.drop(Items.get_item(f[2]))
	var done := float(f[3]) / STEPS
	if raw == null or made != null and done >= 0.5:
		return [made if made != null else VoxelProps.bundle(), null, 1.0]
	return [raw, made, done]


## The box of model `m`: its least voxel and its greatest.
static func _box(m: VoxelModel) -> Array:
	var lo := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var hi := -lo
	for p: Vector3i in m.voxels:
		lo = lo.min(p)
		hi = hi.max(p)
	return [lo, hi]


## The size of food `f` at a fire.
static func _size(f: Array) -> Vector3i:
	var b := _box(_models(f)[0])
	var size: Vector3i = b[1] - b[0] + Vector3i.ONE
	var k := _shrink(size)
	return Vector3i(ceili(size.x * k), size.y, ceili(size.z * k))


## How much smaller a piece of size `size` is drawn at a fire than lying on the ground: a pumpkin does not hide the flames.
static func _shrink(size: Vector3i) -> float:
	return minf(1.0, sqrt(float(PIECE_MOST) / (size.x * size.z)))


## Lays food `f` into `m` with its middle at `at` (y: its underside), mirrored when `back`.
static func _food(m: VoxelModel, f: Array, at: Vector3, back: bool) -> void:
	var two := _models(f)
	var from: VoxelModel = two[0]
	var into: VoxelModel = two[1]
	var b := _box(from)
	var mid := Vector3(b[0] + b[1]) * 0.5
	var k := _shrink(b[1] - b[0] + Vector3i.ONE)
	for p: Vector3i in from.voxels:
		var c: Color = from.voxels[p]
		if into != null and into.voxels.has(p):
			c = c.lerp(into.voxels[p], two[2])
		var q := Vector3((p.x - mid.x) * k, p.y - b[0].y, (p.z - mid.z) * k)
		if back:
			q.x = -q.x
		m.set_voxel(Vector3i(floori(at.x + q.x + 0.51), floori(at.y + q.y + 0.01), floori(at.z + q.z + 0.51)), c)


## Three shades of food `f` as it is now, for one drawn too small for its model.
static func _shades(f: Array) -> Array:
	var raw := VoxelProps.drop(Items.get_item(f[1]))
	var made := VoxelProps.drop(Items.get_item(f[2]))
	var out := []
	for k: float in [0.75, 0.5, 0.3]:
		out.append(_shade(raw if raw != null else made, k).lerp(_shade(made if made != null else raw, k), float(f[3]) / STEPS))
	return out


## The colour of model `m` lighter than share `k` of its voxels.
static func _shade(m: VoxelModel, k: float) -> Color:
	if m == null:
		return WOOD
	var all: Array = m.voxels.values()
	all.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
	return all[clampi(floori(all.size() * k), 0, all.size() - 1)]


## The colour of what boils for food `f`: water at first, the dish's own done.
static func _dish(f: Array) -> Color:
	# A dish of whatever there was, by its full id: the broth of what is in it.
	if Dishes.OF in f[2]:
		return DishIcons.broth(Dishes.ids_in(f[2].get_slice(Dishes.OF, 1)))
	var made := VoxelProps.drop(Items.get_item(f[2]))
	var c := WATER
	if made != null:
		# The top of the bowl's middle: the dish, not the bowl.
		var sum := Vector3.ZERO
		var n := 0
		for p: Vector3i in made.voxels:
			if Vector2(p.x + 0.5, p.z + 0.5).length() < 2.0 and not made.voxels.has(p + Vector3i.UP):
				sum += Vector3(made.voxels[p].r, made.voxels[p].g, made.voxels[p].b)
				n += 1
		if n > 0:
			c = Color(sum.x / n, sum.y / n, sum.z / n)
	return WATER.lerp(c, 0.35 + 0.65 * f[3] / STEPS)
