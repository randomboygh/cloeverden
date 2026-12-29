extends RefCounted
## The ivies on the walls (an item's `climbs`, Ivy) as they are drawn: each a mesh of its own (IvyModel) made a bit a frame,
## anew when its wall changes, a part of it is cut off, a day goes by while it grows and as the season goes on. The old mesh
## stays until the new one is ready. Owned by Props, which tells it of the things and the cells as they come and go.

const Ivy := preload("res://src/shared/game/placed/ivy.gd")
const IvyModel := preload("res://src/client/view/models/ivy_model.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## Microseconds a frame for the ivy being made, and while the world loads.
const BUDGET := 500
const LOAD_BUDGET := 8000
## Milliseconds between two looks for one whose land has come, when none could be made.
const LOOK_MS := 300
## Milliseconds the mesh of an ivy just gone is kept: one cut goes and comes again with its record (Placed._renew).
const MEET_MS := 400

var game
var props
## The ivies by the cell of their roots: {e, node (null: not drawn yet), covered (IvyModel.covered), box}.
var ivies := {}
## The roots of those to be made anew.
var _queue := {}
var _job: IvyModel
var _job_key: Vector3i
## The meshes of those just gone: root -> [node, covered, milliseconds].
var _gone := {}
## The day and the look of the year (IvyModel.year) all were asked for last.
var _day := -1
var _look := []
var _wait_till := 0


func _init(g, p) -> void:
	game = g
	props = p


func add(e: Dictionary) -> void:
	var was: Dictionary = ivies.get(e.key, {})
	if was.is_empty() and _gone.has(e.key):
		was = {"node": _gone[e.key][0], "covered": _gone[e.key][1]}
		_gone.erase(e.key)
	ivies[e.key] = {"e": e, "node": was.get("node"), "covered": was.get("covered", PackedByteArray())}
	_ask(e.key)


func remove(key: Vector3i) -> void:
	if not ivies.has(key):
		return
	var r: Dictionary = ivies[key]
	ivies.erase(key)
	_queue.erase(key)
	if _job != null and _job_key == key:
		_job = null
	if r.node != null:
		_gone[key] = [r.node, r.covered, Time.get_ticks_msec()]


## The cell `cell`, or a thing in it, came, went or changed: the ivies that reach it are made anew.
func changed(cell: Vector3i) -> void:
	for key: Vector3i in ivies:
		var d := cell - key
		if absi(d.x) <= Ivy.WIDE + 4 and absi(d.z) <= Ivy.WIDE + 4 and d.y >= -4 and d.y <= Ivy.HIGH:
			_ask(key)


func _ask(key: Vector3i) -> void:
	_queue[key] = true
	_wait_till = 0
	if _job != null and _job_key == key:
		_job = null


## Whether anything of ivy `e` is drawn over cell [a, y] of its wall.
func covers(e: Dictionary, a: int, y: int) -> bool:
	var c: PackedByteArray = ivies.get(e.key, {}).get("covered", PackedByteArray())
	return not c.is_empty() and Ivy.within(a, y) and c[y * IvyModel.SPAN + a + Ivy.WIDE + 1] != 0


## The piece of an ivy a blade cuts off its wall that is nearest by `off` (from its place to the pixels from the finger), under
## `most` and within `reach` of world point `from`: {"e", "cell": [along, up], "at", "d"}, {} for none.
func nearest(off: Callable, most: float, from: Vector3, reach: float) -> Dictionary:
	var best := {}
	for r: Dictionary in ivies.values():
		if Vector3(r.e.cell).distance_to(from / WorldData.CELL) > reach / WorldData.CELL + Ivy.WIDE + Ivy.HIGH:
			continue
		for y in Ivy.HIGH:
			for a in range(-Ivy.WIDE, Ivy.WIDE + 1):
				if not covers(r.e, a, y):
					continue
				var at := IvyModel.middle(r.e, a, y)
				if at.distance_to(from) > reach:
					continue
				var d: float = off.call(at)
				if d < most:
					most = d
					best = {"e": r.e, "cell": Vector2i(a, y), "at": at, "d": d}
	return best


func update() -> void:
	for key: Vector3i in _gone.keys():
		if Time.get_ticks_msec() - int(_gone[key][2]) > MEET_MS:
			_gone[key][0].queue_free()
			_gone.erase(key)
	if ivies.is_empty() or game.world == null or game.clock == null:
		return
	_follow_year()
	var till := Time.get_ticks_usec() + (BUDGET if game.ready_to_play else LOAD_BUDGET)
	while true:
		if _job == null and not _begin():
			return
		if not _job.step(till - Time.get_ticks_usec()):
			return
		_show()


## All are drawn anew when the year has gone a step on, those that grow with each day.
func _follow_year() -> void:
	var look := IvyModel.year(game.clock.season, game.clock.season_part())
	var day: int = game.world.build_day
	if look != _look:
		for key: Vector3i in ivies:
			_queue[key] = true
	elif day != _day:
		for key: Vector3i in ivies:
			if Ivy.age(ivies[key].e, day - 1) < 1.0:
				_queue[key] = true
	_look = look
	_day = day


## Begins the nearest to the player of those asked for, whose land is here; false when there is none.
func _begin() -> bool:
	if _queue.is_empty() or Time.get_ticks_msec() < _wait_till:
		return false
	var best := Vector3i.ZERO
	var best_d := INF
	var at: Vector3 = game.player.position / WorldData.CELL if game.player != null else Vector3.ZERO
	for key: Vector3i in _queue:
		var d := at.distance_squared_to(Vector3(key))
		if d < best_d and _here(key):
			best = key
			best_d = d
	if best_d == INF:
		_wait_till = Time.get_ticks_msec() + LOOK_MS
		return false
	_queue.erase(best)
	_job_key = best
	var e: Dictionary = ivies[best].e
	_job = IvyModel.new(game.placed, e, Ivy.age(e, _day), _look)
	return true


## Whether the land under all of ivy `key` is here.
func _here(key: Vector3i) -> bool:
	var side := Ivy.along(ivies[key].e.turn) * (Ivy.WIDE + 1)
	for c: Vector3i in [key - side, key, key + side, key + Ivy.SIDES[ivies[key].e.turn]]:
		var chunk = game.world.chunk_at(c.x, c.z)
		if chunk == null or not chunk.final:
			return false
	return true


func _show() -> void:
	var r: Dictionary = ivies[_job_key]
	r.covered = _job.covered
	var empty := _job.buffers.verts.is_empty()
	if empty and r.node != null:
		r.node.queue_free()
		r.node = null
	if not empty:
		if r.node == null:
			r.node = MeshInstance3D.new()
			r.node.material_override = game.world_mat
			r.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			r.node.layers = PixelView.LAYER_THINGS
			game.world_root.add_child(r.node)
		r.node.transform = IvyModel.transform(r.e)
		r.node.mesh = _job.buffers.to_mesh()
		props.fit(r.node)
	_job = null


## The boxes the ivies are culled by follow the view (Props.refit_boxes).
func refit() -> void:
	for r: Dictionary in ivies.values():
		if r.node != null:
			props.fit(r.node)
