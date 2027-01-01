extends RefCounted
## The garden decor by a house that moves (backlog 2г item 4): the wind chimes (an item's `chime`), whose tubes
## swing with the wind and ring softly near the player, the harder it blows the more often (a short "wind_chime"
## sound, no loop), and the sundials (an item's `sundial`), whose shadow turns with the sun and lengthens as it goes
## down, none at night or under thick clouds; and the lights floating on water (an item's `floats`: a floating
## lantern), which bob on its waves and glide apart before a boat or a swimmer as the water lilies do; and the banners' cloths (an item's `banner`, BannerModel), blown out downwind
## from their poles and waving the faster the harder it blows; and the clocks of a room (an item's `strikes`: a tall
## clock), whose pendulum swings and which strike every hour. Their models are drawn apart from the thing's (VoxelProps.of_item:
## `<model>_swing`, `<model>_shadow`, tools/art/voxels/voxel_garden_art.gd) and put on its node. Owned by Props, which
## tells it of the things as they come and go.

const Items := preload("res://src/shared/content/items.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const BannerModel := preload("res://src/client/view/models/banner_model.gd")
const KiteView := preload("res://src/client/view/models/kite_view.gd")

const CELL := WorldData.CELL
## Where a chime's tubes hang from in its post's voxels (VoxelGardenArt.chime: the hook under the arm's end), and
## how high the hanging part's top stands over its own origin (VoxelGardenArt.CHIME_DROP).
const CHIME_HOOK := Vector3(5.5, 24.0, 4.5)
const CHIME_DROP := 17.0
## How far the tubes lean away from the wind at a wind of 1 (radians), how far they swing about that, how fast,
## and the least swing in still air.
const CHIME_LEAN := 0.14
const CHIME_SWING := 0.1
const CHIME_SWING_SPEED := 1.5
const CHIME_STILL := 0.015
## How much faster they swing in a wind of 1 (a share of CHIME_SWING_SPEED): slow and swaying even in a gale.
const CHIME_SWING_WIND := 0.2
## The wind (Clock.storm_wind) under which a chime is silent, and the one its rings are most often at.
const CHIME_QUIET := 0.08
const CHIME_GALE := 1.6
## The sundial's middle in its voxels (VoxelGardenArt.DIAL_MIDDLE), where the shadow starts, its strip's length
## in voxels, the gnomon's height over the plate, and the shortest and longest the shadow is drawn.
const DIAL_MIDDLE := Vector3(8.0, 9.0, 8.0)
const SHADOW_LENGTH := 6.0
const GNOMON_HIGH := 4.0
const SHADOW_SHORTEST := 0.6
const SHADOW_LONGEST := 1.25
## The sun's height (to_sun.y) under which a sundial casts no shadow, and the clouds (Clock.clouds) over which.
const SUN_LOW := 0.06
const THICK_CLOUDS := 0.85
## How far a floating light bobs up and down (world units: a voxel of its model), how fast (radians a second), and
## how much more in a wind of 1 (Clock.storm_wind).
const BOB := 1.0 / 16.0
const BOB_SPEED := 1.6
const BOB_WIND := 0.8
## How far a floating light drifts aside where a boat or a swimmer parted the water at full strength, world units:
## as far as a water lily (PART_TEXELS / TEXELS in grass.gdshader), read from the same map (Trample.parted_at).
const FLOAT_PART := 12.0 / 16.0
## Where a banner's cloth's first column and top row start from where it hangs (its item's `banner_hoist`).
const CLOTH_SHIFT := Vector3(1.0, -1.0, -0.5)
## The winds over which a banner waves as in a breeze and as in a gale (BannerModel's strengths: in still air it
## hangs in folds).
const BREEZE := 0.2
const GALE := 0.95
## The phases of its wave (BannerModel.FRAMES to a wave) a second in still air and how many more in a wind of 1
## (slow and soft: a wave in ~2 s in a wind of 1, in ~1.3 s in a gale of 2); how far it veers from the wind
## (radians) and how fast.
const WAVE_STILL := 2.4
const WAVE_WIND := 3.6
const VEER := 0.12
const VEER_SPEED := 0.6
## How far a flag on a wall swings from straight out of it at most (radians): further its cloth would go into it.
const WALL_SWING := 1.45
## How fast a banner swings round to the wind (shares of the way a second).
const BANNER_TURN := 1.5
## Where a tall clock's pendulum hangs from in its voxels (VoxelJungleArt.tall_clock), how high its part's top stands
## over its own origin, how far it swings (radians) and how fast (a tick a second).
const PENDULUM_HOOK := Vector3(4.0, 13.5, 4.5)
const PENDULUM_DROP := 6.0
const PENDULUM_SWING := 0.13
const PENDULUM_SPEED := PI
## A clock's strokes: at noon and at midnight and at the other hours, the seconds from one to the next, and the least
## seconds from one hour's to the next hour's (while the time runs fast, asleep, they would never stop).
const STROKES_TWELVE := 3
const STROKES := 1
const STROKE_GAP := 1.8
const STROKES_REST := 20.0

## The box a moving part is culled by, in its own voxels round its pivot: wide, for the view's shear (as the
## vanes' arrows, Props.VANE_BOX).
const PART_BOX := AABB(Vector3(-320.0, -320.0, -320.0), Vector3(640.0, 640.0, 640.0))

var game
## The Props that owns it (its meshes).
var props
## The chimes set down, by cell: {e, pivot (the node turned), wait (seconds to the next ring)}.
var _chimes := {}
## The sundials set down, by cell: {pivot, mesh}.
var _dials := {}
## The banners set down, by cell: {pivot, item, text (its cloth's picture), frames (Vector2i(strength, phase) → its mesh,
## those shown by now, _cloth), shown (the mesh shown), way (the angle it blows to now), phase, out (the angle straight
## out of the wall a flag on a wall is on, else NAN)}.
var _banners := {}
## The clocks set down, by cell: {e, pivot (its pendulum, null without one), turn (the thing's, radians)}.
var _clocks := {}
## The hour the clocks showed last (-1: none yet), and the seconds since they struck.
var _hour := -1
var _struck := STROKES_REST
## The lights floating on water, by cell: {node, rest (where it stands still), off (its last bob and drift aside).}
var _floats := {}
var _last := -1.0


func _init(g, p) -> void:
	game = g
	props = p


## Thing `e`, drawn as `node` (Props), was set down or came into the client's copy: its moving part is put on it.
func add(e: Dictionary, node: MeshInstance3D) -> void:
	var item := Items.get_item(e.item)
	if Placed.is_chime(e):
		var pivot := _part(node, item, "_swing", CHIME_HOOK, Vector3(-0.5, -CHIME_DROP, -0.5))
		if pivot != null:
			_chimes[e.key] = {"e": e, "pivot": pivot, "wait": randf() * 4.0}
	elif Placed.is_banner(e):
		_add_banner(e, node)
	elif Placed.is_sundial(e):
		var pivot := _part(node, item, "_shadow", DIAL_MIDDLE, Vector3.ZERO)
		if pivot != null:
			_dials[e.key] = pivot
			_turn_dial(pivot)
	elif Placed.is_clock(e):
		# Its pendulum turns with its model about the middle of its square (Placed.turn_voxels).
		var turn := posmod(int(e.get("turn", 0)), 4)
		var side := float(Placed.sizes.get(item.get("prop", ""), 1) * 8)
		_clocks[e.key] = {"e": e, "turn": -turn * PI / 2.0,
			"pivot": _part(node, item, "_swing", _turned(PENDULUM_HOOK, side, turn), Vector3(-0.5, -PENDULUM_DROP, -0.5))}


## Light `e` that floats (Placed.floats_light), drawn as `node` standing still, was set down: it bobs on the water.
func add_float(e: Dictionary, node: MeshInstance3D) -> void:
	_floats[e.key] = {"node": node, "rest": node.position, "off": Vector3.ZERO}


## How far floating light at `cell` is off where it stands now (its bob and drift aside); zero for another thing.
func float_off(cell: Vector3i) -> Vector3:
	return _floats[cell].off if _floats.has(cell) else Vector3.ZERO


## The thing at `cell` was taken away.
func remove(cell: Vector3i) -> void:
	_chimes.erase(cell)
	_dials.erase(cell)
	_banners.erase(cell)
	_clocks.erase(cell)
	_floats.erase(cell)


## Point `at` in the voxels of a thing `side` of them wide, turned `turn` quarters with its model (Placed.turn_voxels).
static func _turned(at: Vector3, side: float, turn: int) -> Vector3:
	for i in posmod(turn, 4):
		at = Vector3(side - at.z, at.y, at.x)
	return at


## A pivot at `at` (the thing's voxels) on `node` holding the model `<model><suffix>` of `item` moved by `shift`
## from it; null when the model is missing.
func _part(node: MeshInstance3D, item: Dictionary, suffix: String, at: Vector3, shift: Vector3) -> Node3D:
	var m = VoxelProps.of_item(item, true, suffix)
	if m == null:
		return null
	var pivot := Node3D.new()
	pivot.position = at
	# (This model is drawn nowhere else: marked in place, one mesh for all the things alike.)
	m.marks = ChunkMesher.ROOM_VOXEL
	var mesh := MeshInstance3D.new()
	mesh.mesh = props.meshes.of(m)
	mesh.material_override = game.world_mat
	mesh.layers = PixelView.LAYER_THINGS
	mesh.position = shift
	mesh.custom_aabb = PART_BOX
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(mesh)
	node.add_child(pivot)
	return pivot


## Each frame: the chimes swing and ring, the sundials' shadows follow the sun, the clocks tick and strike.
func update() -> void:
	if _chimes.is_empty() and _dials.is_empty() and _floats.is_empty() and _banners.is_empty() and _clocks.is_empty():
		_hour = -1
		return
	var now := Time.get_ticks_msec() / 1000.0
	var delta := 0.0 if _last < 0.0 else minf(now - _last, 0.5)
	_last = now
	var clock = game.clock
	if clock == null:
		return
	for cell: Vector3i in _chimes.keys():
		var c: Dictionary = _chimes[cell]
		if not is_instance_valid(c.pivot):
			_chimes.erase(cell)
			continue
		_swing(c.pivot, cell, now, clock)
		_ring(c, delta, clock)
	for cell: Vector3i in _dials.keys():
		var pivot: Node3D = _dials[cell]
		if not is_instance_valid(pivot):
			_dials.erase(cell)
			continue
		_turn_dial(pivot)
	for cell: Vector3i in _banners.keys():
		var b: Dictionary = _banners[cell]
		if not is_instance_valid(b.pivot):
			_banners.erase(cell)
			continue
		_wave(b, cell, now, delta, clock)
	for cell: Vector3i in _clocks.keys():
		var c: Dictionary = _clocks[cell]
		if c.pivot == null:
			continue
		if not is_instance_valid(c.pivot):
			_clocks.erase(cell)
			continue
		(c.pivot as Node3D).basis = Basis(Vector3.UP, c.turn) * Basis(Vector3.BACK, sin(now * PENDULUM_SPEED) * PENDULUM_SWING)
	_strike(delta, clock)
	for cell: Vector3i in _floats.keys():
		var f: Dictionary = _floats[cell]
		if not is_instance_valid(f.node):
			_floats.erase(cell)
			continue
		_bob(f, cell, now, clock)


## Hangs banner `e`'s cloth from the top of its pole `node`: its frames are made as they are first shown (_cloth).
func _add_banner(e: Dictionary, node: MeshInstance3D) -> void:
	var item := Items.get_item(e.item)
	var h: Array = item.get("banner_hoist", [4.0, 30.0, 4.0])
	# Turned with its model about the middle of its square (Placed.turn_voxels), the way out of its wall too.
	var turn := posmod(int(e.get("turn", 0)), 4)
	var out := Vector2(0.0, 1.0)
	for i in turn:
		out = Vector2(-out.y, out.x)
	var pivot := Node3D.new()
	pivot.position = _turned(Vector3(h[0], h[1], h[2]), float(Placed.sizes.get(item.get("prop", ""), 2) * 8), turn)
	node.add_child(pivot)
	var clock = game.clock
	var way: float = clock.wind_angle if clock != null else 0.0
	_banners[e.key] = {"pivot": pivot, "item": e.item, "text": e.get("text", ""), "frames": {}, "shown": null, "way": way,
		"phase": randf() * BannerModel.FRAMES, "out": out.angle() if item.get("wall", false) else NAN}


## Banner `b`'s cloth (BannerModel) at wave strength `s` and phase `f`, made the first time.
func _cloth(b: Dictionary, s: int, f: int) -> MeshInstance3D:
	var key := Vector2i(s, f)
	if not b.frames.has(key):
		var mesh := MeshInstance3D.new()
		mesh.mesh = props.meshes.of(BannerModel.frame(b.item, b.text, s, f))
		mesh.material_override = game.world_mat
		mesh.layers = PixelView.LAYER_THINGS
		mesh.position = CLOTH_SHIFT
		mesh.custom_aabb = PART_BOX
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.visible = false
		b.pivot.add_child(mesh)
		b.frames[key] = mesh
	return b.frames[key]


## Blows banner `b` at `cell` out with the wind felt there (KiteView.air_at: none under a roof): swung round to where
## it blows, waving the faster the harder it blows, its wave as strong as the wind.
func _wave(b: Dictionary, cell: Vector3i, t: float, delta: float, clock) -> void:
	var pivot: Node3D = b.pivot
	var air := KiteView.air_at(clock, game.world, pivot.global_position)
	var k := clampf(delta * BANNER_TURN, 0.0, 1.0)
	var to := clock.wind_angle as float + sin(t * VEER_SPEED + cell.x * 0.7 + cell.z * 1.1) * VEER * minf(air, 1.0)
	if not is_nan(b.out):
		to = b.out + clampf(wrapf(to - b.out, -PI, PI), -WALL_SWING, WALL_SWING)
	b.way = b.way + wrapf(to - b.way, -PI, PI) * k
	# The cloth lies along its x: turned so that x points where the wind blows to (x east, z south).
	pivot.basis = Basis(Vector3.UP, -b.way)
	b.phase = fposmod(b.phase + delta * (WAVE_STILL + WAVE_WIND * minf(air, 2.0)), BannerModel.FRAMES)
	var s := 2 if air >= GALE else 1 if air >= BREEZE else 0
	var shown := _cloth(b, s, int(b.phase) % BannerModel.FRAMES)
	if shown != b.shown:
		if b.shown != null and is_instance_valid(b.shown):
			b.shown.visible = false
		shown.visible = true
		b.shown = shown


## Bobs floating light `f` (add_float) on the water, a little more in a wind, and glides it aside where a boat or a
## swimmer parts the water (Trample.parted_at, as the lilies round it), its flame with it; not while the build mode
## carries it off its place (Props.hold_at), where it is left as it is held.
func _bob(f: Dictionary, cell: Vector3i, t: float, clock) -> void:
	var node: MeshInstance3D = f.node
	if not node.position.is_equal_approx(f.rest + f.off):
		if node.position.is_equal_approx(f.rest):
			f.off = Vector3.ZERO
		return
	var blow: float = clampf(clock.storm_wind, 0.0, 2.0)
	var bob := sin(t * BOB_SPEED + cell.x * 0.9 + cell.z * 1.7) * BOB * (1.0 + BOB_WIND * blow)
	var tracks = game.get("tracks")
	var aside: Vector2 = tracks.trample.parted_at(f.rest) * FLOAT_PART if tracks != null and tracks.trample != null else Vector2.ZERO
	var was: Vector3 = f.off
	f.off = Vector3(aside.x, bob, aside.y)
	node.position = f.rest + f.off
	if aside != Vector2(was.x, was.z):
		props.shift_lamp(cell, Vector3(aside.x, 0.0, aside.y))


## Leans chime tubes `pivot` away from the wind and swings them about that, the more the harder it blows.
func _swing(pivot: Node3D, cell: Vector3i, t: float, clock) -> void:
	var blow: float = clampf(clock.storm_wind, 0.0, 2.5)
	var to := Vector2(cos(clock.wind_angle), sin(clock.wind_angle))
	var phase := cell.x * 1.3 + cell.z * 0.7
	var lean := CHIME_LEAN * minf(blow, 1.5) + sin(t * CHIME_SWING_SPEED * (1.0 + CHIME_SWING_WIND * blow) + phase) * (CHIME_STILL + CHIME_SWING * blow)
	var across := sin(t * CHIME_SWING_SPEED * 1.37 + phase * 2.0) * (CHIME_STILL + CHIME_SWING * 0.5 * blow)
	# The bottom moves along the wind turned about the axis across it (up × the wind), and a little across.
	var basis := Basis(Vector3(-to.y, 0.0, to.x), lean)
	pivot.basis = Basis(Vector3(to.x, 0.0, to.y), across) * basis


## Rings chime `c` now and then when the player is within its reach, the more often the harder the wind blows.
func _ring(c: Dictionary, delta: float, clock) -> void:
	var blow: float = clock.storm_wind
	if blow < CHIME_QUIET or game.player == null or game.sound == null:
		return
	c.wait -= delta
	if c.wait > 0.0:
		return
	var item := Items.get_item(c.e.item)
	var per_minute := lerpf(item.get("chime", {}).get("calm", 3.0), item.get("chime", {}).get("gale", 30.0),
		clampf((blow - CHIME_QUIET) / (CHIME_GALE - CHIME_QUIET), 0.0, 1.0))
	c.wait = 60.0 / maxf(per_minute, 0.1) * randf_range(0.5, 1.5)
	var at: Vector3 = (c.pivot as Node3D).global_position
	var reach: float = item.get("chime", {}).get("rate", 0.0) * CELL
	if at.distance_to(game.player.position) <= reach:
		game.sound.play("wind_chime", at, clampf(0.5 + 0.3 * blow, 0.5, 1.0))


## As the hour changes, the nearest clock the player is within the reach of (its item's `strikes`, cells) strikes it:
## one stroke, at noon and at midnight three (STROKES_TWELVE); not again within STROKES_REST.
func _strike(delta: float, clock) -> void:
	_struck += delta
	var hour := floori(clock.time_of_day * 24.0)
	var was := _hour
	_hour = hour
	if was < 0 or hour == was or _clocks.is_empty() or _struck < STROKES_REST or game.player == null or game.sound == null:
		return
	var ear: Vector3 = game.player.position
	var nearest := INF
	var at := Vector3.ZERO
	for cell: Vector3i in _clocks:
		var p := (Vector3(cell) + Vector3(0.5, 1.5, 0.5)) * CELL
		var d := p.distance_to(ear)
		if d < nearest and d <= Items.get_item(_clocks[cell].e.item).get("strikes", 0.0) * CELL:
			nearest = d
			at = p
	if nearest == INF:
		return
	_struck = 0.0
	for i in STROKES_TWELVE if hour % 12 == 0 else STROKES:
		game.sound.play_later(i * STROKE_GAP, "clock_strike", at)


## Turns sundial shadow `pivot` to where the shadow falls from the sun as the sky lays it (Sky.to_sun), longer as
## it goes down; hidden at night and under thick clouds.
func _turn_dial(pivot: Node3D) -> void:
	var sky = game.get("sky")
	var clock = game.clock
	var to_sun: Vector3 = sky.to_sun if sky != null else Vector3.UP
	var lit: bool = sky != null and clock != null and to_sun.y > SUN_LOW and sky.sun_light > 0.2 and clock.clouds < THICK_CLOUDS
	pivot.visible = lit
	if not lit:
		return
	var way := Vector2(-to_sun.x, -to_sun.z)
	if way.length() < 0.01:
		pivot.scale = Vector3(SHADOW_SHORTEST, 1.0, 1.0)
		return
	way = way.normalized()
	pivot.rotation = Vector3(0.0, atan2(-way.y, way.x), 0.0)
	var long := GNOMON_HIGH * sqrt(maxf(1.0 - to_sun.y * to_sun.y, 0.0)) / maxf(to_sun.y, 0.05) / SHADOW_LENGTH
	pivot.scale = Vector3(clampf(long, SHADOW_SHORTEST, SHADOW_LONGEST), 1.0, 1.0)
