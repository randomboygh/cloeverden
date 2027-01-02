extends Node
## A tree answers a blow of the axe (the user's ask, 2026-11-19): its crown shudders, a
## quick shake from side to side that dies away, and a few leaves come off and flutter
## down, as the axe meets the trunk (frame 3 of the chop, STRIKE of the swing). Seen for
## one's own blows (Controls._did) and for other players' (Others, from the work their
## snapshots carry), so nothing new goes over the net.
## The shake is drawn by leaves.gdshader (and tree_volume.gdshader for the trees drawn in
## 3D, each card leaning the more the higher): `shakes` holds up to SHAKES trees, each the
## foot of its trunk (xyz) and how far its crown leans now in pixels (w); a card leans by
## its distance from the trunk and its height. The trunk itself stays put. Cheap: one
## array set on one material while a tree shakes, a pool of LEAF_EMITTERS small emitters.
## A felled tree that hits the ground raises a puff of dust along its trunk (of snow where
## snow lies), a few leaves flying up off its crown (`_land_dust`). Wood chips lie round the
## trunk where the axe struck and round the stump when it falls (Tracks.chips), drawn in the
## ground as the footprints are, darkening over two days.
## Held by Effects (`trees`).

const Mat := preload("res://src/shared/content/materials.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Storms := preload("res://src/shared/game/nature/storms.gd")
const Felling := preload("res://src/shared/game/hands/felling.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const CrownSnow := preload("res://src/client/view/effects/crown_snow.gd")

const CELL := WorldData.CELL
const PX := 1.0 / 16.0
## The share of a chop's swing where the axe meets the trunk: frame 3 of 4, the crouch
## (docs/history/plans/character-animations.md), as Controls.STRIKE.
const STRIKE := 0.5
## Trees and bushes shaking at once (leaves.gdshader's and tree_volume.gdshader's
## `shakes` are this long).
const SHAKES := 8
## The shake: how far the top of the crown leans at first (pixels), how many times a
## second it goes to and fro, how fast it dies away, and when it is over (seconds).
const SHAKE_PX := 3.0
const SHAKE_HZ := 6.0
const SHAKE_DAMP := 4.5
const SHAKE_TIME := 0.8
## A shake by hand (backlog 2г.2, ActionsGather._from_tree): the top leans SHAKE_HAND times SHAKE_PX
## first, HAND_HZ times a second to and fro, dying away by HAND_DAMP over HAND_TIME; HAND_LEAVES times a
## blow's leaves come off. What falls off the crown drops from it for SHAKEN_MS after the shake (Props).
const SHAKE_HAND := 1.6
const HAND_HZ := 4.5
const HAND_DAMP := 2.2
const HAND_TIME := 1.6
const HAND_LEAVES := 1.5
const SHAKEN_MS := 2500
## Leaves off a crown in full leaf at one blow, more in autumn; a conifer drops a few
## needles. Their flight (seconds), their pull down (less the air's hold, damping) and
## how hard they leave the crown.
const LEAVES_MOST := 14
const AUTUMN_MORE := 1.6
const NEEDLES_SHARE := 0.4
const LEAF_TIME := 3.2
const LEAF_FALL := 1.0
const LEAF_PUSH := Vector2(0.15, 0.6)
const LEAF_CURVE := 0.8
const LEAF_EMITTERS := 3
## A leaf off the axe is drawn LEAF_PX pixels across in the tree's own leaf colours (the
## user's ask, 2026-11-26: bigger, the tree's own leaves), turning over as it falls: a frame
## of LEAF_SHAPES each (a row a kind: broad leaves, 3 by 3 as those lying on the ground, world.gdshader, needles; `#` the leaf, `v` its midrib or
## shaded half, `o` its lit edge), LEAF_FLIPS frames over its flight.
const LEAF_PX := 5
const LEAF_FLIPS := 9.0
const LEAF_SHAPES := [
	[
		[".....", "..o#.", ".o#v.", ".#v..", "....."],
		[".....", ".....", ".o#v.", ".....", "....."],
		[".....", ".o#..", ".##v.", "..#v.", "....."],
		[".....", "..o..", "..#..", "..v..", "....."],
	],
	[
		[".....", ".....", ".##v.", ".....", "....."],
		[".....", "...#.", "..#..", ".v...", "....."],
		[".....", "..#..", "..#..", "..v..", "....."],
		[".....", ".#...", "..#..", "...v.", "....."],
	],
]
## How light each mark of LEAF_SHAPES is drawn, times the leaf's colour.
const LEAF_TONES := {"#": 0.9, "v": 0.7, "o": 1.0}
## How far round its trunk a crown is looked for (cells, each way).
const CROWN_REACH := 6
## A felled tree falls (decision 4А of the trees' redraw: away from the one who felled it,
## in about a second): turning over faster and faster to FALL_ANGLE in FALL_TIME, a little
## bounce of FALL_BOUNCE back up and down in BOUNCE_TIME, then fading out in FADE_TIME (the
## logs and twigs lie where it fell). FALLS at once (tree_volume.gdshader `falls`, whose
## `fall_angle` is fall_at's turn again: keep the two alike).
const FALLS := 16
const FALL_TIME := 1.0
const FALL_ANGLE := PI / 2.0
const FALL_BOUNCE := 0.06
const BOUNCE_TIME := 0.25
const FADE_TIME := 0.4
## Where a tree drawn in 3D turns over when its stump is not known (world units over its foot).
const FALL_CUT_3D := 0.5
## The dust a fallen tree raises as it lands (`_land_dust`): specks a world unit of trunk (at
## most DUST_MOST), their life (seconds), how high they go and how far beside a bare trunk, their colour
## over the ground's and over snow. LANDING_LEAVES of a blow's leaves fly off its crown.
const DUST_PER_UNIT := 40.0
const DUST_MOST := 220
const DUST_TIME := 1.0
const DUST_RISE := Vector2(4.0, 8.0)
const DUST_WIDE := 0.35
const DUST := Color(0.9, 0.84, 0.72)
const DUST_SNOW := Color(0.8, 0.86, 0.98)
const DUST_EMITTERS := 2
## A speck's side in pixels (before scale_amount 0.75..1.5, shrinking as it fades).
const DUST_PX := 2.0
## Places along the fallen tree its dust comes from, on each side; how far out from the trunk's
## line toward the crown's edge a speck may start (share of the half width) and how much it climbs
## for its push out.
const DUST_POINTS := 12
const DUST_CORE := 0.3
const DUST_LIFT := 0.35
## How much wider than it stood a crushed crown lies at the ground (tree_volume.gdshader CRUSH_SPREAD pushes its low clumps aside).
const DUST_CRUSHED := 1.0
const LANDING_LEAVES := 0.8
## Wood chips (Tracks.chips) at a blow: how many, how far from the trunk's middle (world
## units); round the stump of a felled tree: how many, how far, how wide the grass goes.
const BLOW_CHIPS := 4
const BLOW_CHIPS_REACH := 0.75
const STUMP_CHIPS := 40
const STUMP_CHIPS_REACH := 1.3
const STUMP_BARE := 0.7

var game
var fx
## [seconds left, trunk cell, the one who struck's position, a shake by hand, whether the blow decides the
## way the tree falls (hit's `leads`)] of blows not yet landed.
var _waiting := []
## Column -> [the time a hand shook its tree (msec, Time.get_ticks_msec), its foot, how high its crown hangs
## over it (world units)]: what falls off it then drops from there (shaken_over).
var _shaken := {}
## Hands shook a tree whose foot is `foot` (shake_by_hand): what came under it a moment before drops
## from its crown too (Props, whose drops may have come before the shake was told).
signal shaken(foot: Vector3)
## [foot of the trunk, sign of the first lean, seconds since] of the trees shaking.
var _shaking := []
## Whether the material was last left with a shake on it.
var _set := false
var _emitters: Array[CPUParticles3D] = []
## [node, foot, way (x, z), seconds since, landed yet, column, cut, species, its length over
## the cut, where its crown starts along it and the crown's radius (world units)] of the trees falling.
var _falling := []
## Column -> where the last blow on its trunk was struck from (the way it falls, `fall`).
var _struck := {}
var _next := 0
var _dusts: Array[CPUParticles3D] = []
var _dust_next := 0
## The snow off the crowns: under the axe, in the gusts, brushed past (CrownSnow).
var snow


func _init(g, effects) -> void:
	game = g
	fx = effects
	snow = CrownSnow.new(g, self)
	add_child(snow)


## A blow of the axe on the trunk at world point `at` lands in `delay` seconds, struck
## from world point `from`. Anything but a living tree's trunk there is left alone, and
## so is a tree gone by then (the blow that felled it). `leads`: struck by the one the server fells the
## tree away from (Felling.fell from ActionsGather.fell's `who`): false for a helper of a group's
## felling (Crews), whose blow shakes the tree but leaves the way it falls to the lead's.
func hit(at: Vector3, delay: float, from: Vector3, leads := true) -> void:
	if not at.is_finite() or _waiting.size() >= SHAKES * 2:
		return
	_waiting.append([delay, Vector3i((at / CELL).floor()), from, false, leads])
	set_process(true)


## Hands shake the tree whose trunk holds world point `at` in `delay` seconds, from world point `from`
## (backlog 2г.2): its crown sways wider and longer than under the axe and sheds more leaves (and snow);
## what falls off it drops from its crown (shaken_over). Anything but a living tree's trunk is left alone.
func shake_by_hand(at: Vector3, delay: float, from: Vector3) -> void:
	if not at.is_finite() or _waiting.size() >= SHAKES * 2:
		return
	var tree := _tree_of(Vector3i((at / CELL).floor()))
	if tree.is_empty() or not crowned(game.world, tree[0]):
		return
	var col: Vector2i = tree[0]
	var logs: int = game.world.log_col(col.x, col.y)
	var foot := Vector3(col.x + 0.5, WorldData.level_of(logs & -logs), col.y + 0.5) * CELL
	var top := float(WorldData.top_level(logs) + 1) * CELL
	if _shaken.size() > 16:
		_shaken.clear()
	_shaken[col] = [Time.get_ticks_msec() + int(delay * 1000.0), foot, maxf(top - foot.y, CELL * 2.0)]
	shaken.emit(foot)
	_waiting.append([delay, Vector3i((at / CELL).floor()), from, true, true])
	set_process(true)


## How high over world point `at` (on the ground) a thing that just came there falls from: the crown of a
## tree shaken by hand within SHAKEN_MS whose foot is near, and in how many seconds it starts to fall
## ([height, delay] in world units and seconds); [] for none (Props.show_drops).
func shaken_over(at: Vector3) -> Array:
	var now := Time.get_ticks_msec()
	for col: Vector2i in _shaken:
		var s: Array = _shaken[col]
		var foot: Vector3 = s[1]
		if now - int(s[0]) > SHAKEN_MS or Vector2(at.x - foot.x, at.z - foot.z).length() > SHAKEN_REACH * CELL:
			continue
		return [float(s[2]) + foot.y - at.y, maxf(0.0, float(int(s[0]) - now) / 1000.0)]
	return []


## The middle of the lowest log of the trunk of tree `col` (world units), INF for none.
func trunk_point(col: Vector2i) -> Vector3:
	var logs: int = game.world.log_col(col.x, col.y)
	if logs == 0:
		return Vector3.INF
	return Vector3(col.x + 0.5, WorldData.level_of(logs & -logs) + 0.5, col.y + 0.5) * CELL


## How far from a shaken trunk's middle (cells) a thing that came is taken for one shaken off it.
const SHAKEN_REACH := 3.0


## The tree of column `col` (its look `i`, its foot at `foot`: TreeVolumes.standing) was felled:
## it falls away from where the last blow came (from the player's own place when none was seen;
## in a group's felling the lead's last blow, as the server fells it: hit's `leads`)
## as its own mesh (TreeVolumes.falling_mesh), which tree_volume.gdshader turns over about its
## stump's cut (falls' y: the foot's + the cut; the chunk keeps the stump's part of the standing
## tree until rebuilt), its shadow with it.
func fall(col: Vector2i, i: int, foot: Vector3) -> void:
	var species: int = game.world.tree_at(col) if game.get("world") != null else -1
	# Chips round the stump of a tree felled by the axe, more on the side it was struck from.
	if _struck.has(col) and fx.enabled and game.get("tracks") != null:
		var from: Vector3 = _struck[col]
		game.tracks.chips(foot, STUMP_CHIPS, STUMP_CHIPS_REACH, Vector2(from.x - foot.x, from.z - foot.z), STUMP_BARE)
	if not TreeVolumes.takes(species) or i < 0 or i >= TreeVolumes.looks[species].size():
		return
	var struck := _struck.has(col)
	var blown := Time.get_ticks_msec() < _blown_till
	if blown and not struck and not game.chunks.in_view(WorldData.chunk_key(col.x, col.y)):
		# A whole wood goes down in a meteor's blow: those that fall at once are the ones on the picture.
		return
	if _falling.size() >= FALLS:
		_end_fall(0)
	var from: Vector3 = _struck.get(col, game.player.position if game.get("player") != null else foot)
	_struck.erase(col)
	var way := Vector2(foot.x - from.x, foot.z - from.z)
	# A tree no one struck here falls in a storm downwind (Storms.blow_down) or away from where a meteor struck
	# (Meteor), as its fallen trunk beside it lies, which shows once it lands (TreeVolumes.unlanded).
	if not struck and (blown or game.get("clock") != null and game.clock.storm_wind >= Storms.GALE):
		way = Vector2(foot.x - _blown_from.x, foot.z - _blown_from.z).normalized() if blown else game.clock.wind_dir()
		var piece := _fallen_by(col, way)
		if piece != col:
			way = Growth.piece_line(Trees.SPECIES[game.world.tree_at(piece)].pictures.pieces[TreeLooks.PIECES[Growth.PIECE_FALLEN]], piece)
			TreeVolumes.unlanded[piece] = col
			# Its chunk may have been drawn with it already (the next chunk over).
			if WorldData.chunk_key(piece.x, piece.y) != WorldData.chunk_key(col.x, col.y) and game.get("chunks") != null:
				game.chunks.repaint_trees(WorldData.chunk_key(piece.x, piece.y))
	if way.length() < 0.01:
		way = Vector2.from_angle(float(hash(col) % 628) / 100.0)
	var st := TreeVolumes.stump_at(game.world, col)
	# The stump grew its tree's own height (TreeVolumes.build), its cut with it.
	var cut: float = st.get("cut", FALL_CUT_3D) * TreeVolumes.grown_at(col)
	var node := MeshInstance3D.new()
	node.mesh = TreeVolumes.falling_mesh(species, i, foot, Growth.turn_of(col), TreeVolumes.own_step_at(col),
		TreeVolumes.year_of(species, col), TreeVolumes.limits_at(game.world, col, species, i, foot.y))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Lying, it reaches as far as it stood high; the shader lays it out sheared.
	var r := 20.0
	node.custom_aabb = AABB(foot + Vector3(-r, -2.0, -r), Vector3(2.0 * r, r + 2.0, 2.0 * r))
	game.world_root.add_child(node)
	if game.get("volume_caster_mat") != null:
		var shade := MeshInstance3D.new()
		shade.mesh = node.mesh
		shade.material_override = game.volume_caster_mat
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shade.layers = PixelView.LAYER_SUN_CASTER | PixelView.LAYER_TREE_CASTER
		shade.custom_aabb = node.custom_aabb
		node.add_child(shade)
	var reach: Vector3 = TreeVolumes.looks[species][i].reach * TreeVolumes.grown_at(col)
	var length := maxf(reach.x + reach.y - cut, 1.0)
	_falling.append([node, foot, way.normalized(), 0.0, false, col, cut, species, length,
		clampf(reach.x - reach.y - cut, 0.0, length), reach.z])
	set_process(true)


## Where the blow of a meteor's strike comes from (blown_from), and till when it fells trees (Time.get_ticks_msec).
var _blown_from := Vector3.ZERO
var _blown_till := 0
const BLOWN_MS := 6000


## A meteor struck at `at` (MeteorView): the trees that go down now fall away from there.
func blown_from(at: Vector3) -> void:
	_blown_from = at
	_blown_till = Time.get_ticks_msec() + BLOWN_MS


## The column of the fallen trunk a storm laid beside the stump in `col`, downwind `way`
## (Felling.fallen_spot), `col` itself when there is none.
func _fallen_by(col: Vector2i, way: Vector2) -> Vector2i:
	var best := col
	var best_d := INF
	var near := Felling.FALLEN_NEAR
	for dz in range(-near, near + 1):
		for dx in range(-near, near + 1):
			var c := col + Vector2i(dx, dz)
			if c != col and Vector2(dx, dz).dot(way) > 0.0 and Growth.piece_look(game.world, c) == Growth.PIECE_FALLEN \
					and Vector2(dx, dz).length() < best_d:
				best = c
				best_d = Vector2(dx, dz).length()
	return best


## The fall's turn (radians) and fade (0..1) `t` seconds after it began.
static func fall_at(t: float) -> Vector2:
	if t < FALL_TIME:
		var k := t / FALL_TIME
		return Vector2(FALL_ANGLE * k * k, 0.0)
	t -= FALL_TIME
	if t < BOUNCE_TIME:
		return Vector2(FALL_ANGLE - FALL_BOUNCE * sin(PI * t / BOUNCE_TIME), 0.0)
	return Vector2(FALL_ANGLE, clampf((t - BOUNCE_TIME) / FADE_TIME, 0.0, 1.0))


func _end_fall(i: int) -> void:
	var f: Array = _falling[i]
	f[0].queue_free()
	_falling.remove_at(i)
	if not f[4]:
		_landed(f[5])


## Whether what lies in chunk `key` waits for a tree falling there to land (Props.show_drops):
## the logs, twigs and seeds a felled tree leaves come down as it hits the ground, not as it
## is cut (the user's ask, 2026-11-26).
func landing(key: Vector2i) -> bool:
	for f: Array in _falling:
		var at: Vector2i = f[5]
		if not f[4] and absi((at.x >> WorldData.SHIFT) - key.x) <= 2 and absi((at.y >> WorldData.SHIFT) - key.y) <= 2:
			return true
	return false


## The tree that stood in `col` hit the ground: what waited for it is drawn (the things
## it leaves, its fallen trunk).
func _landed(col: Vector2i) -> void:
	for piece: Vector2i in TreeVolumes.unlanded.keys():
		if TreeVolumes.unlanded[piece] == col:
			TreeVolumes.unlanded.erase(piece)
			if game.get("chunks") != null:
				game.chunks.repaint_trees(WorldData.chunk_key(piece.x, piece.y))
	if game.get("props") != null:
		game.props.drops_rebuilt()


func _process_falls(delta: float) -> void:
	if _falling.is_empty() and not _fall_set:
		return
	var falls := PackedVector4Array()
	var ways := PackedVector4Array()
	falls.resize(FALLS)
	ways.resize(FALLS)
	for i in range(_falling.size() - 1, -1, -1):
		_falling[i][3] += delta
		if _falling[i][3] >= FALL_TIME + BOUNCE_TIME + FADE_TIME:
			_end_fall(i)
		elif _falling[i][3] >= FALL_TIME and not _falling[i][4]:
			_falling[i][4] = true
			_landed(_falling[i][5])
			_land_dust(_falling[i])
	for i in _falling.size():
		var f: Array = _falling[i]
		var at := fall_at(f[3])
		falls[i] = Vector4(f[1].x, f[1].y + f[6], f[1].z, at.x)
		ways[i] = Vector4(f[2].x, f[2].y, f[3], at.y)
	# The chunks' trees leave a falling one's crown and trunk out (tree_volume.gdshader), its own
	# copy draws it falling, and their shadows fall with it.
	for mat: ShaderMaterial in TreeVolumes.materials():
		mat.set_shader_parameter("falls", falls)
		mat.set_shader_parameter("fall_ways", ways)
		mat.set_shader_parameter("fall_count", _falling.size())
	_fall_set = not _falling.is_empty()


var _fall_set := false


func _process(delta: float) -> void:
	_process_falls(delta)
	for i in range(_waiting.size() - 1, -1, -1):
		var w: Array = _waiting[i]
		w[0] -= delta
		if w[0] <= 0.0:
			_waiting.remove_at(i)
			if w[3]:
				_shake_lands(w[1], w[2])
			else:
				_land(w[1], w[2], w[4])
	if _shaking.is_empty() and not _set:
		# Nothing falls, waits or shakes: asleep until a blow, a fall or a shake wakes it.
		if _waiting.is_empty() and _falling.is_empty() and not _fall_set:
			set_process(false)
		return
	var shakes := PackedVector4Array()
	shakes.resize(SHAKES)
	for i in range(_shaking.size() - 1, -1, -1):
		var s: Array = _shaking[i]
		s[2] += delta
		if s[2] >= s[5]:
			_shaking.remove_at(i)
	for i in _shaking.size():
		var s: Array = _shaking[i]
		var t: float = s[2]
		var lean: float = s[1] * SHAKE_PX * exp(-t * s[4]) * sin(t * s[3] * TAU)
		shakes[i] = Vector4(s[0].x, s[0].y, s[0].z, lean)
	_set = not _shaking.is_empty()
	# The crowns of cards (leaves.gdshader) and the trees drawn in 3D (tree_volume.gdshader) alike.
	for mat: ShaderMaterial in [game.leaves_mat] + TreeVolumes.materials():
		if mat != null:
			mat.set_shader_parameter("shakes", shakes)
			mat.set_shader_parameter("shake_count", _shaking.size())


## Shakes the plant whose foot is at world point `foot` (a bush someone pushed through,
## BushBrush): its top leans `amount` times SHAKE_PX along the screen first (negative:
## to the left), `hz` times a second to and fro, dying away by `damp`, over `time` s. A
## plant shaking already is not started again before `again` s, so a stride after
## stride keeps it swaying instead of jerking it back to the start.
func sway(foot: Vector3, amount: float, hz: float, damp: float, time: float, again: float) -> void:
	for s: Array in _shaking:
		if Vector2(s[0].x - foot.x, s[0].z - foot.z).length_squared() < 0.0001:
			if s[2] < again:
				return
			s[1] = amount
			s[2] = 0.0
			return
	if _shaking.size() >= SHAKES:
		_shaking.pop_front()
	_shaking.append([foot, amount, 0.0, hz, damp, time])
	set_process(true)
	_set = true


## The tree whose trunk holds `cell`, as [its column, species], or [] for none.
func _tree_of(cell: Vector3i) -> Array:
	var w = game.world
	if w == null or w.get_cell(cell.x, cell.y, cell.z) != Mat.LOG:
		return []
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var col := Vector2i(cell.x + dx, cell.z + dz)
			if w.trees.has(col) and w.log_col(col.x, col.y) != 0:
				return [col, w.trees[col]]
	return []


## Whether the tree of column `col` still has its crown: not a stump, nor a piece of wood
## lying, nor (of a species drawn by its looks) a taller stump left by an older felling that
## is drawn as no tree (Growth.standing_look). Only a crown shakes and sheds leaves and snow
## under the axe: the leaves round a stump are its neighbours' (user 2026-12-07).
static func crowned(w, col: Vector2i) -> bool:
	var species: int = w.trees.get(col, -1)
	if species < 0 or species >= Trees.SPECIES.size() or w.log_col(col.x, col.y) == 0:
		return false
	if Growth.stump_look(w, col) >= 0 or Growth.piece_look(w, col) >= 0:
		return false
	return Trees.SPECIES[species].pictures.is_empty() or Growth.standing_look(w, col) >= 0 \
			or Growth.young_look(w, col) >= 0


func _land(cell: Vector3i, from: Vector3, leads := true) -> void:
	var tree := _tree_of(cell)
	if tree.is_empty():
		return
	var col: Vector2i = tree[0]
	if _struck.size() > 64:
		_struck.clear()
	# A helper's blow is the way only until the lead's is seen (the lead swings first).
	if leads or not _struck.has(col):
		_struck[col] = from
	var logs: int = game.world.log_col(col.x, col.y)
	var foot := Vector3(col.x + 0.5, WorldData.level_of(logs & -logs), col.y + 0.5) * CELL
	if crowned(game.world, col):
		shake(foot, from, 1.0)
		_drop_leaves(col, int(tree[1]))
		snow.chop(col, int(tree[1]), from)
	# Chips fly off the cut, toward the one who struck.
	if fx.enabled and game.get("tracks") != null:
		game.tracks.chips(foot, BLOW_CHIPS, BLOW_CHIPS_REACH, Vector2(from.x - foot.x, from.z - foot.z))


## The hands shaking the tree whose trunk holds `cell` (shake_by_hand) pull its crown, from `from`.
func _shake_lands(cell: Vector3i, from: Vector3) -> void:
	var tree := _tree_of(cell)
	if tree.is_empty() or not crowned(game.world, tree[0]):
		return
	var col: Vector2i = tree[0]
	var logs: int = game.world.log_col(col.x, col.y)
	var foot := Vector3(col.x + 0.5, WorldData.level_of(logs & -logs), col.y + 0.5) * CELL
	var side := Vector2(foot.x - from.x, foot.z - from.z).dot(PixelView.right)
	sway(foot, SHAKE_HAND if side >= 0.0 else -SHAKE_HAND, HAND_HZ, HAND_DAMP, HAND_TIME, 0.0)
	_drop_leaves(col, int(tree[1]), HAND_LEAVES)
	snow.chop(col, int(tree[1]), from)


## The crown of the tree whose trunk's foot is `foot` shakes, `power` of an axe's blow, leaning
## first away from `from` along the screen. A light shake (below a blow) leaves one going on alone.
func shake(foot: Vector3, from: Vector3, power: float) -> void:
	var side := Vector2(foot.x - from.x, foot.z - from.z).dot(PixelView.right)
	for s: Array in _shaking:
		if power < 1.0 and s[0] == foot:
			return
	if _shaking.size() >= SHAKES:
		_shaking.pop_front()
	_shaking.append([foot, power if side >= 0.0 else -power, 0.0, SHAKE_HZ, SHAKE_DAMP, SHAKE_TIME])
	set_process(true)
	_set = true


## A few leaves of tree `col` of `species` off its crown, by the season.
func _drop_leaves(col: Vector2i, species: int, more := 1.0) -> void:
	var look := _leaf_look(col, species)
	if look.is_empty():
		return
	var w = game.world
	var leaves := 0
	var x0 := INF
	var x1 := -INF
	var z0 := INF
	var z1 := -INF
	for dz in range(-CROWN_REACH, CROWN_REACH + 1):
		for dx in range(-CROWN_REACH, CROWN_REACH + 1):
			var bits: int = w.leaf_col(col.x + dx, col.y + dz)
			if bits == 0:
				continue
			leaves |= bits
			x0 = minf(x0, dx)
			x1 = maxf(x1, dx + 1)
			z0 = minf(z0, dz)
			z1 = maxf(z1, dz + 1)
	if leaves == 0:
		return
	var low := WorldData.level_of(leaves & -leaves)
	var high := low
	for k in range(low + 1, 63):
		if leaves & (1 << k) != 0:
			high = k
	var p := _leaf_emitter(look, maxi(1, roundi(look.n * more)))
	# Off the lower half of the crown, by the trunk, drawn nearer the camera than its edge there (particle.gdshader
	# `behind`), so they are seen falling and not hidden behind the leaves.
	var mid := Vector3(col.x + (x0 + x1) * 0.5, low + (high + 1 - low) * 0.35, col.y + (z0 + z1) * 0.5) * CELL
	# Out of the trunk's own column, whose ground is the trunk's top to the shader.
	p.position = mid - Vector3(PixelView.up.x, 0.0, PixelView.up.y) * CELL
	p.emission_box_extents = Vector3((x1 - x0) * 0.35, (high + 1 - low) * 0.2, 0.1) * CELL
	p.direction = Vector3.DOWN
	(p.mesh as QuadMesh).material.set_shader_parameter("behind", -(maxf(x1 - x0, z1 - z0) * 0.5 * CELL + 1.0))
	p.restart()


## How the leaves off tree `col` of `species` look now, by the season: {n: how many at a blow,
## colours: the tree's own leaves' (its look's leaf steps, the middle three; else its tint,
## Foliage) by the season as its crown (sky.foliage, tree_volume.gdshader), needles}; {} for
## none.
func _leaf_look(col: Vector2i, species: int) -> Dictionary:
	if not fx.enabled or species < 0 or species >= Trees.SPECIES.size():
		return {}
	var looks: Dictionary = Trees.SPECIES[species]
	if looks.dead:
		return {}
	var sky = game.sky
	var needles: bool = looks.leaves == Trees.NEEDLES and looks.bare == 0.0
	var amount: float = sky.leaf_amount
	if needles:
		amount = (0.35 + 0.65 * amount) * NEEDLES_SHARE
	elif Foliage.goes_bare(col, species):
		amount = maxf(0.0, amount - 0.55) / 0.15 * 0.7 if amount < 0.7 else amount
	else:
		amount = 0.35 + 0.65 * amount
	if game.clock.season == 2 and not needles:
		amount *= AUTUMN_MORE
	var n := roundi(LEAVES_MOST * amount)
	if n < 1:
		return {}
	var f: Vector3 = sky.foliage
	var colours := []
	var pics: Dictionary = looks.get("pictures", {})
	if not pics.is_empty() and pics.get("leaves", []).size() >= 6:
		for k in [3, 4, 5]:
			colours.append(pics.leaves[k])
	else:
		var tints: Array = looks.tints
		var c: Color = tints[hash(col) % tints.size()]
		colours = [c.darkened(0.2), c, c.lightened(0.2)]
	for i in colours.size():
		colours[i] = Trees.leaf_now(species, colours[i], f)
	return {"n": n, "colours": colours, "needles": needles or looks.leaves == Trees.NEEDLES}


## A leaf emitter of the pool dressed as `look` (_leaf_look), `n` leaves, lit as the sky.
func _leaf_emitter(look: Dictionary, n: int) -> CPUParticles3D:
	var p := _emitter()
	p.amount = maxi(n, 1)
	p.color_initial_ramp = fx._ramp(look.colours)
	var mat := (p.mesh as QuadMesh).material as ShaderMaterial
	mat.set_shader_parameter("row", 1 if look.needles else 0)
	mat.set_shader_parameter("light", _light())
	return p


## How lit the specks are now: the sky's light or a flash of lightning, never black.
func _light() -> float:
	var sky = game.sky
	return clampf(maxf(sky.sky_light, sky.flash), 0.12, 1.0)


## The tree falling as `f` (_falling) hit the ground: a puff of dust along its trunk, low and
## spreading out (snow where snow lies; none over water), and a few leaves off its crown,
## thrown up and fluttering down.
func _land_dust(f: Array) -> void:
	if not fx.enabled or game.get("world") == null:
		return
	var w = game.world
	var foot: Vector3 = f[1]
	var way: Vector2 = f[2]
	var length: float = f[8]
	var crown: float = f[9]
	var cut: float = f[6]
	var mid: Vector2 = Vector2(foot.x, foot.z) + way * (cut + length * 0.5)
	var cx := floori(mid.x / CELL)
	var cz := floori(mid.y / CELL)
	var top: int = w.surface_y(cx, cz)
	if top < 0:
		return
	var ground: int = w.get_cell(cx, top - 1, cz)
	var snowy: bool = maxf(game.tracks.snow if game.get("tracks") != null else 0.0, w.peak_snow(top, cx, cz)) > 0.5
	# Earth's dust, a little of the ground's own colour in it (grass gives a green one, unseen on it).
	var c: Color = DUST_SNOW if snowy else DUST.lerp(PixelTextures.tint(ground), 0.2).lightened(0.1)
	var ground_y := float(top) * CELL
	var p := _dust_emitter()
	p.amount = clampi(roundi(length * DUST_PER_UNIT * (1.4 if snowy else 1.0)), 8, DUST_MOST)
	p.color_ramp = fx._ramp([Color(c.r, c.g, c.b, 0.3), Color(c.r, c.g, c.b, 1.0), Color(c.r, c.g, c.b, 0.9),
		Color(c.r, c.g, c.b, 0.0)])
	var along := Vector3(way.x, 0.0, way.y)
	# Out from under it at its edges, where it is seen: along both sides of the bare trunk, round
	# the lying crown (its radius) and past its top.
	var side := Vector3(-way.y, 0.0, way.x)
	var radius: float = f[10]
	var toward := -PixelView.up
	var front := 1.0 if Vector2(side.x, side.z).dot(toward) >= 0.0 else -1.0
	var base := Vector3(foot.x, ground_y + 0.08, foot.z) + along * cut
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for k in DUST_POINTS:
		var t := length * (float(k) + 0.5) / DUST_POINTS
		var wide := DUST_WIDE
		if t > crown:
			# The crown's spheroid lying, crushed wider on the ground (tree_volume.gdshader CRUSH_SPREAD):
			# widest at its middle.
			var u := (t - crown) / maxf(length - crown, 0.01) * 2.0 - 1.0
			wide = maxf(DUST_WIDE, radius * DUST_CRUSHED * sqrt(maxf(0.0, 1.0 - u * u)) + 0.2)
		# Thrown out from the trunk's line toward the crown's edge, each place its own: a speck
		# starts at its middle and flies out sideways (`normals`), a little up.
		for j in 3:
			var at := base + along * (t + randf_range(-0.5, 0.5) * length / DUST_POINTS)
			var start := wide * randf_range(0.0, DUST_CORE)
			for s: float in [1.0, -1.0, front]:
				# Twice as much on the side toward the camera, where it is not hidden by the crown.
				points.append(at + side * start * s)
				normals.append((side * s + Vector3(0.0, DUST_LIFT, 0.0)).normalized())
	points.append(base + along * length)
	normals.append((along + Vector3(0.0, DUST_LIFT, 0.0)).normalized())
	p.transform = Transform3D.IDENTITY
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS
	p.emission_points = points
	p.emission_normals = normals
	(p.mesh as QuadMesh).material.set_shader_parameter("light", _light())
	p.restart()
	# Leaves off the crown where it hits, thrown up, fluttering down.
	var look := _leaf_look(f[5], f[7])
	if look.is_empty():
		return
	var lp := _leaf_emitter(look, roundi(look.n * LANDING_LEAVES))
	var crown_mid := (crown + length) * 0.5
	var at: Vector2 = Vector2(foot.x, foot.z) + way * (cut + crown_mid)
	lp.position = Vector3(at.x, ground_y + 0.3, at.y)
	var half := maxf((length - crown) * 0.5, 0.3)
	lp.emission_box_extents = Vector3(absf(along.x) * half + 0.3, 0.2, absf(along.z) * half + 0.3)
	lp.direction = Vector3(0.0, 1.0, 0.0)
	(lp.mesh as QuadMesh).material.set_shader_parameter("behind", 0.0)
	lp.restart()


func _dust_emitter() -> CPUParticles3D:
	if _dusts.size() < DUST_EMITTERS:
		var e: CPUParticles3D = fx._emitter(DUST_MOST, DUST_TIME, Vector2(DUST_PX * PX, DUST_PX * PX), 1.0)
		fx.remove_child(e)
		add_child(e)
		e.one_shot = true
		e.explosiveness = 1.0
		e.randomness = 0.5
		e.lifetime_randomness = 0.2
		# Along each place's normal (DIRECTED_POINTS turns +z onto it), fanning out.
		e.direction = Vector3(0.0, 0.0, 1.0)
		e.spread = 40.0
		e.initial_velocity_min = DUST_RISE.x
		e.initial_velocity_max = DUST_RISE.y
		# A sharp burst out over the lying crown, braking hard to a stop by the end of its second.
		e.gravity = Vector3(0.0, -0.1, 0.0)
		e.damping_min = 7.0
		e.damping_max = 8.5
		e.scale_amount_min = 0.75
		e.scale_amount_max = 1.5
		e.scale_amount_curve = fx._curve([1.0, 0.7])
		(e.mesh as QuadMesh).material.set_shader_parameter("sky_only", 0.0)
		_dusts.append(e)
	var p := _dusts[_dust_next]
	_dust_next = (_dust_next + 1) % DUST_EMITTERS
	return p


func _emitter() -> CPUParticles3D:
	if _emitters.size() < LEAF_EMITTERS:
		var e: CPUParticles3D = fx._emitter(LEAVES_MOST * 2, LEAF_TIME, Vector2(LEAF_PX * PX, LEAF_PX * PX), 1.0)
		fx.remove_child(e)
		add_child(e)
		e.one_shot = true
		e.explosiveness = 0.75
		e.randomness = 0.5
		e.lifetime_randomness = 0.35
		e.spread = 70.0
		e.initial_velocity_min = LEAF_PUSH.x
		e.initial_velocity_max = LEAF_PUSH.y
		# The air holds them back: they drift down slowly, not drop.
		e.damping_min = 0.3
		e.damping_max = 0.6
		e.gravity = Vector3(0.0, -LEAF_FALL, 0.0)
		# Each one curves its own way as it flutters down.
		e.tangential_accel_min = -LEAF_CURVE
		e.tangential_accel_max = LEAF_CURVE
		# Each its own frame to start from as it turns over (particle.gdshader).
		e.anim_offset_min = 0.0
		e.anim_offset_max = 1.0
		var mat := (e.mesh as QuadMesh).material as ShaderMaterial
		mat.set_shader_parameter("sky_only", 0.0)
		mat.set_shader_parameter("shape", leaf_shapes())
		mat.set_shader_parameter("frames", LEAF_SHAPES[0].size())
		mat.set_shader_parameter("rows", LEAF_SHAPES.size())
		mat.set_shader_parameter("flips", LEAF_FLIPS)
		_emitters.append(e)
	var p := _emitters[_next]
	_next = (_next + 1) % LEAF_EMITTERS
	return p


## The picture of LEAF_SHAPES: a row a kind, its frames side by side, grey by LEAF_TONES.
static var _shapes: ImageTexture


static func leaf_shapes() -> ImageTexture:
	if _shapes != null:
		return _shapes
	var frames: int = LEAF_SHAPES[0].size()
	var img := Image.create_empty(frames * LEAF_PX, LEAF_SHAPES.size() * LEAF_PX, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for r in LEAF_SHAPES.size():
		for f in frames:
			var rows: Array = LEAF_SHAPES[r][f]
			for y in LEAF_PX:
				for x in LEAF_PX:
					var mark := str(rows[y])[x]
					if LEAF_TONES.has(mark):
						var t: float = LEAF_TONES[mark]
						img.set_pixel(f * LEAF_PX + x, r * LEAF_PX + y, Color(t, t, t, 1.0))
	_shapes = ImageTexture.create_from_image(img)
	return _shapes
