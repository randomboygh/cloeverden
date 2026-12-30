extends MultiMeshInstance3D
## Drawn shadows from every fire on the screen, the lights set down, the torch and the lights in
## the other players' hands (Effects.other_torches), as dark as the fire's ring
## they lie in (fire_shadow.gdshader multiplies them into the ground):
## - a flat wedge on the ground behind the player, each animal, each campfire and each
##   tree trunk, bush and lying log in a light, pointing away from it, for every light but those with a real
##   shadow, which throw them themselves (from «среднее» of «Качество теней» the nearest fire,
##   lamp or the torch: Effects.FIRE_CASTERS; on «очень высокое» every light near);
## - the shadows of the blocks and of the things placed (chests, stations): each light
##   keeps a map of the cells around it (see _maps), and the shaders of the world, the
##   plants and the figures look along the way from each point they draw to the light for
##   a block in it (light_hidden in lamp_shadows.gdshaderinc): no light gets there. The maps are
##   made whatever the step of «Качество теней», «выкл» too, so no fire, lamp or torch
##   ever shines through a wall.
## The animals and the player standing in them are drawn darker too (`shade` in
## sprite.gdshader).
## A few draws a frame where a real shadow (Effects, from «среднее») draws everything
## around the fire six times more.

const PixelView := preload("res://src/client/common/pixel_view.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const FireShadowShader := preload("res://shaders/fire_shadow.gdshader")
const Growth := preload("res://src/shared/world/growth.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")

const CELL := WorldData.CELL
const MAX_SHADOWS := 512
## How high over the ground the wedges lie over the snowdrifts, in depth (world units, while they stand: `lift` in
## fire_shadow.gdshader): over a trunk's collar and a low mound.
const DRIFT_OVER := 0.6
## How high over the ground the wedges lie over the grass and the low things, in depth (world units: `grass` in
## fire_shadow.gdshader): the short grass and the tall blades' lower half go dark in a drawn shadow, the tall blades'
## tips stay lit, so its edge is ragged like a real one's (0.6, whole blades, laid a flat dark slab; 2026-12-11).
const GRASS_OVER := 0.3
## Trunks remembered before the memory is cleared.
const MAX_TRUNKS := 4096
## Fires within this many world units of the player (and their light's range) throw
## shadows: as far as a wide screen shows.
const VIEW_REACH := 32.0
## World units a fire's light stands above its ground (see Effects.add_campfire; where
## the torch is held is Player.torch_offset).
const FIRE_HEIGHT := 0.6
## Widths of the shadows at their foot, world units.
const PLAYER_WIDTH := 0.4
## How thick an animal is across, as a share of how long it is drawn.
const ANIMAL_DEPTH := 0.4
## How much of an animal's picture height throws its drawn shadow, and how many times as wide as its foot the far end
## gets at most: the picture (turned to the light, sprite.gdshader) is narrow over its body, a head and ears, so its
## real shadow keeps to about the body's width and fades out past its length; taken whole, as a box as tall as the
## picture, a fox by a torch threw a wedge to the light's edge four times as wide as the real one (2026-12-11).
const ANIMAL_TALL := 0.45
const ANIMAL_SPREAD := 1.6
## A trunk's with no look drawn in 3D (a young tree's), for one 6 texels across; a thicker one throws a wider shadow.
const TRUNK_WIDTH := 0.5
## Where up a trunk drawn in 3D its shadow's width is taken, as a share of the light's height (FIRE_HEIGHT): the bark
## there (TreeLooks.ring_at), over the root flare at its foot and under its narrower top.
const TRUNK_AT := 0.5
## How wide and how tall a campfire throws its shadow, in world units: its ring of
## stones and the logs on it (Effects.campfire_model, 11 and 3 of its 16 voxels a unit).
const CAMPFIRE_SIZE := Vector2(0.7, 0.2)
## Casters stand on the light's ground within this many world units up or down (the wedges lie on the slopes between,
## `ground_under` in fire_shadow.gdshader).
const SAME_GROUND := 1.6
## How much of a bush's reach (TreeVolumes.bush_looks) throws its drawn shadow, across and up: its outermost leaves are few.
const BUSH_WIDE := 0.8
const BUSH_TALL := 0.8
## How wide a bush gone bare throws its shadow, as a share of a leafy one's (a dither in it read as a pattern of dots).
const BUSH_BARE := 0.7
## A wedge's mesh is cut into this many pieces across and along, so that it bends over the slopes.
const WEDGE_PIECES := Vector2i(6, 12)
## The far end of a wedge is at most this many times as wide as its foot.
const MAX_SPREAD := 5.0
## What is left of a shadow beside another is drawn from this angle on, radians (_cast_past).
const SLIVER := 0.03
## A shadow ending at this share of another's length or farther hides it (the lengths of a log's parts differ a little).
const NEAR_END := 0.75
## Frames between working out how dark the sprites in the shadows are.
const SHADE_EVERY := 4
## The torch's id among the lights, a unit no fire stands on (fires go by their unit).
const TORCH_ID := Vector3i(0, -1048576, 0)
## The light in another player's hand: their id as x (Effects.other_torches).
const OTHER_TORCH_ID := Vector3i(0, -1048576, 1)
## Added to a light set down's cell for its id among the lights: apart from the fires' units.
const LAMP_ID := Vector3i(0, 2097152, 0)
## The light of a dark night and of the full moon as a share of a fire's brightest ring
## (fire_shadow.gdshader).
const NIGHT_LIGHT := Vector2(0.14, 0.6)
## Lights the shader knows of, the nearest to the player (`lights` in fire_shadow.gdshader).
const MAX_LIGHTS := 8
## How a fire's light falls off over its range: (1 - d) ^ FALLOFF (LIGHT_FALLOFF in
## common.gdshaderinc).
const FALLOFF := 1.7
## Columns across a light's map (MAP_SIZE in fire_shadow.gdshader): a fire's light
## reaches 16 cells from it, the torch's 10.
const MAP := 32
## Rows of the lights' maps made a frame.
const MAP_ROWS := 8
## How far round a changed cell the shapes of the cells may change, in columns (WorldCells._touch).
const RESHAPED := 2
## More columns than this changed in a frame: the maps over them are made anew instead of mended.
const MEND_MOST := 200
## How many levels under a map a thing may stand and still reach up into it.
const THING_TALL := 4
## Levels a map holds (LIGHT_LEVELS in common.gdshaderinc), from BELOW under the
## light's ground up: what stands far higher or lower is not in a light's way.
const LEVELS := 16
const BELOW := 6
## Rows of a light's map in the atlas: two of the solid cells (a bit a level), then
## one a level of the cells' shapes (see light_blocks in lamp_shadows.gdshaderinc).
const MAP_ROWS_TALL := MAP * (2 + LEVELS)

var game
## The shadows are on (from «низкое» of «Качество теней»): drawn for every light without a real shadow of its own
## (on «низкое» all of them; from «среднее» all but the nearest one; on «очень высокое» those past the near ones).
var enabled := true
## Base of each trunk by its column (see WorldData.trees), found once: Vector2(height
## or -INF where none was found, the level looked from).
var _trunk_base := {}
## The bushes of a chunk by its key: [what they were made for, casters] (see _bushes).
var _chunk_bushes := {}
## The feet of the trunks of a chunk by Vector3i(chunk x, chunk z, the level they were
## looked for from): [the chunk's number of trees then, feet, casters] (see _trunks).
var _chunk_feet := {}
## The trunk shadows of the fires, which stand still, are the first instances and are
## written again only when something they depend on changes: what they were made for
## (fires, their light's strength and place among the lights, the trees around) and
## how many there are.
var _trunks_for := ""
var _trunks_count := 0
## The wedges of this frame, for the animals standing in them: [light id, foot,
## direction, length, width at the foot, width at the far end, who throws it]: the
## figures' (`_wedges`) and the trunks' (`_trunk_wedges`, kept with their instances and
## not copied each frame; audit REND-108 / REND-14).
var _wedges := []
var _trunk_wedges := []
## What stands around each light, by the light's id (see _lights): a map of MAP by
## MAP columns from `origin` (the north-west column) over LEVELS levels from BELOW
## under the light's ground `level`, laid out as light_blocks in lamp_shadows.gdshaderinc
## (MAP wide, MAP_ROWS_TALL tall): {"origin": Vector2i, "level": int, "data":
## PackedByteArray, "chunks": the chunks kept around it when it was made} once made;
## "next" is the same, with "row", for one being made a few rows a frame.
var _maps := {}
## The columns (x, z) whose cells changed since the last frame: the maps over them are mended at once (_mend).
var _changed := {}
## The maps of the lights the shaders know, side by side in their order, and the maps
## it holds now; where those lights are (light_spots in common.gdshaderinc).
var _atlas: Image
var _atlas_texture: ImageTexture
var _atlas_for := []
var _spots: Image
var _spots_texture: ImageTexture
var _spots_for := PackedFloat32Array()
## How many of them the fog glows round now (the shaders' `fog_glows`).
var _glows := 0
## Sprites drawn darker now, and how dark (see _shade).
var _shaded := {}


## Height of the ground the player last stood on (see _player_ground).
var _ground_y := INF

## Frames left until the sprites' shades are worked out again, and the last ones.
var _shade_wait := 0
var _last_shades := {}
## The campfires placed, by their north-west cell: the middle of the ground they stand
## on, a Vector3. They throw a wedge like a body does, not the square column of a map
## (which looked like a cube); found again when a thing is placed or taken.
var _campfires := {}
var _campfires_known := false
## The last frame in play had no light near (_process): its empty lists were given then.
var _none_shown := false

## `g` is the Main node (null in a unit test that gives only what it reads).
func _init(g = null) -> void:
	game = g


func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _wedge_mesh()
	mm.instance_count = MAX_SHADOWS
	# Every instance zeroed (no size, no strength): a new buffer may hold whatever the
	# memory held, and the phone drew it after a new scene (long yellow and blue wedges
	# and lines by day, 2026-11-14) as if visible_instance_count were not there.
	var zero := PackedFloat32Array()
	zero.resize(MAX_SHADOWS * (12 + 4 + 4))
	mm.buffer = zero
	mm.visible_instance_count = 0
	multimesh = mm
	visible = false
	var mat := ShaderMaterial.new()
	mat.shader = FireShadowShader
	mat.next_pass = over_low()
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Unshaded, so on the layer the fires' lights leave out (PixelView.unlit ran when this
	# entered the tree, before it had its material): lit by the fires it took variants of
	# its shader for each mix of lights, one of them built in the game at night (176 ms on a
	# phone, 2026-11-15).
	PixelView.unlit(self)
	# The shadows are moved every frame wherever the casters are.
	extra_cull_margin = 16384.0
	_atlas = Image.create_empty(MAP * MAX_LIGHTS, MAP_ROWS_TALL, false, Image.FORMAT_R8)
	_atlas_texture = ImageTexture.create_from_image(_atlas)
	PixelTextures.set_global("light_blocks", _atlas_texture)
	_spots = Image.create_empty(MAX_LIGHTS, 3, false, Image.FORMAT_RGBAF)
	_spots_texture = ImageTexture.create_from_image(_spots)
	PixelTextures.set_global("light_spots", _spots_texture)
	# Globals outlive the scene: none glow until this scene's lights are known.
	RenderingServer.global_shader_parameter_set("fog_glows", 0.0)
	if game != null and game.actions != null:
		game.actions.cell_changed.connect(_on_cell_changed)
		game.actions.chunk_changed.connect(_on_chunk_changed)
		game.placed.cell_changed.connect(_on_cell_changed)
		game.placed.added.connect(_on_placed)
		game.placed.removed.connect(_on_placed)
		game.placed.opened.connect(_on_placed)
		game.placed.renewed.connect(_on_renewed)


## The pass of the wedges over what is drawn low (stencil 2: the snowdrifts, the grass, the boats), as high
## over the ground in depth as the drifts stand (DRIFT_OVER): the first pass, on the ground, leaves them out.
static func over_low() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = FireShadowShader.code.replace("stencil_mode read, compare_not_equal, 2;",
		"stencil_mode read, compare_equal, 2;")
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("lift", DRIFT_OVER)
	mat.set_shader_parameter("grass", GRASS_OVER)
	return mat


## Sets a parameter of the wedges' shader in both its passes (over_low), only when it changed
## (PixelView.give: each set packs the material again for the GPU).
func _set_param(param: StringName, value: Variant) -> void:
	var mat: ShaderMaterial = material_override
	PixelView.give(mat, param, value)
	PixelView.give(mat.next_pass as ShaderMaterial, param, value)


## A unit quad on the ground, in WEDGE_PIECES: x across from -0.5 to 0.5, z along from 0 to 1.
static func _wedge_mesh() -> ArrayMesh:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	var wide := WEDGE_PIECES.x + 1
	for k in WEDGE_PIECES.y + 1:
		for i in wide:
			var uv := Vector2(float(i) / WEDGE_PIECES.x, float(k) / WEDGE_PIECES.y)
			uvs.append(uv)
			points.append(Vector3(uv.x - 0.5, 0.0, uv.y))
			if i > 0 and k > 0:
				var at := k * wide + i
				index.append_array([at - wide - 1, at, at - wide, at - wide - 1, at - 1, at])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _process(_delta: float) -> void:
	var t := Time.get_ticks_usec()
	var mm := multimesh
	var n := 0
	var shades := {}
	var shadows: bool = enabled and game.ready_to_play and game.effects.dark
	# The lights and their maps are wanted whatever the shadows setting, by day too: the walls
	# keep every light in or out (light_hidden in lamp_shadows.gdshaderinc), also where no shadow
	# is drawn, and the fog glows round them (fog_glow).
	var lights := []
	# No light near now nor the frame before (by day, mostly): the maps and the shaders' lists
	# were emptied then, so nothing is worked out again.
	var same_none := false
	if game.ready_to_play:
		_ground_y = _player_ground()
		lights = _lights()
		same_none = lights.is_empty() and _none_shown
		if not same_none:
			_update_maps(lights)
			_show_lights(lights)
		_none_shown = lights.is_empty()
	if shadows:
		var moon := clampf(game.sky.sky_light / 0.45, 0.0, 1.0)
		var night := lerpf(NIGHT_LIGHT.x, NIGHT_LIGHT.y, moon)
		_set_param("night", night)
		n = _fire_trunks(lights)
		_wedges = []
		for l: Dictionary in lights:
			n = _cast_all(l, n)
		# The sprites move slowly: their shades are worked out every few frames.
		_shade_wait -= 1
		if _shade_wait <= 0:
			_shade_wait = SHADE_EVERY
			_last_shades = _shades(lights, night)
		shades = _last_shades
	else:
		_last_shades = {}
		_trunks_for = ""
	if not same_none:
		_show_spots(lights)
	_shade(shades)
	mm.visible_instance_count = n
	# Nothing drawn at all while there are no shadows (by day, switched off).
	if visible != (n > 0):
		visible = n > 0
	game.perf.note("fire shadows", t)


## The ground under the player: where they stand, or in a jump where they last stood
## (or lower, where the jump comes down), so the shadows by the torch and of the player
## stay on the ground while they are in the air.
func _player_ground() -> float:
	var player = game.player
	if player.body.on_ground or player.body.swimming:
		return player.position.y
	return minf(_ground_y, player.position.y)


## The player's place on the ground under them (see _player_ground).
func _player_feet() -> Vector3:
	var p: Vector3 = game.player.position
	return Vector3(p.x, _ground_y, p.z)


## Puts the shadows the fires' lights throw from tree trunks first, unless they are
## there already from the last frame (the same lights, and the same trees standing:
## a felled one stays noted, its column without logs or with a stump's); returns the
## next free instance.
func _fire_trunks(lights: Array) -> int:
	var w = game.world
	var key := ""
	for l: Dictionary in lights:
		if l.torch:
			continue
		var trees := 0
		var logs := 0
		var bushes := 0
		var k := _chunks_lit(l)
		for kz in range(k.position.y, k.end.y + 1):
			for kx in range(k.position.x, k.end.x + 1):
				var cols: Dictionary = w.tree_chunks.get(Vector2i(kx, kz), {})
				trees += cols.size()
				bushes = (bushes * 31 + w.bush_chunks.get(Vector2i(kx, kz), {}).hash()) & 0x3fffffff
				for col: Vector2i in cols:
					logs = (logs * 31 + w.log_col(col.x, col.y)) & 0x3fffffff
		key += "%s %.2f %d %d %d %d %s;" % [l.at, l.strength, l.index, trees, logs, bushes, l.real]
	key += str(_leafy())
	if key == _trunks_for:
		return _trunks_count
	var n := 0
	_wedges = []
	for l: Dictionary in lights:
		# A fire with a real shadow throws the trees' itself (Effects.FIRE_CASTERS).
		if not l.torch and not l.real:
			n = _cast_standing(l, n)
	_trunks_for = key
	_trunks_count = n
	_trunk_wedges = _wedges
	return n


## The chunks (as a rectangle of chunk keys, ends included) a light reaches.
func _chunks_lit(l: Dictionary) -> Rect2i:
	var at: Vector3 = l.at
	var r: float = l.range
	var k0 := Vector2i(floori((at.x - r) / CELL) >> WorldData.SHIFT, floori((at.z - r) / CELL) >> WorldData.SHIFT)
	var k1 := Vector2i(floori((at.x + r) / CELL) >> WorldData.SHIFT, floori((at.z + r) / CELL) >> WorldData.SHIFT)
	return Rect2i(k0, k1 - k0)


## Tells the shader where the lights nearest to the player are, and their maps.
func _show_lights(lights: Array) -> void:
	var at := PackedVector4Array()
	var strengths := PackedFloat32Array()
	at.resize(MAX_LIGHTS)
	strengths.resize(MAX_LIGHTS)
	var count := mini(lights.size(), MAX_LIGHTS)
	var now := []
	for i in count:
		var l: Dictionary = lights[i]
		at[i] = Vector4(l.at.x, l.at.y + l.height, l.at.z, l.range)
		strengths[i] = l.strength
		var m: Dictionary = _maps.get(l.id, {})
		now.append(m.data if m.has("data") else null)
	if now != _atlas_for:
		_atlas_for = now
		_atlas.fill(Color(0, 0, 0))
		for i in now.size():
			if now[i] != null:
				_atlas.blit_rect(Image.create_from_data(MAP, MAP_ROWS_TALL, false, Image.FORMAT_R8, now[i]),
					Rect2i(0, 0, MAP, MAP_ROWS_TALL), Vector2i(i * MAP, 0))
		_atlas_texture.update(_atlas)
		game.perf.mark("shadows")
	_set_param("lights", at)
	_set_param("strengths", strengths)
	_set_param("light_count", count)


## Tells the shaders where the lights nearest to the player stand, how they glow in
## the fog and where the maps of those that have one lie (light_spots in
## common.gdshaderinc, the first `fog_glows` of them); none when `lights` is empty.
func _show_spots(lights: Array) -> void:
	var data := PackedFloat32Array()
	data.resize(MAX_LIGHTS * 12)
	var count := mini(lights.size(), MAX_LIGHTS)
	for i in count:
		var l: Dictionary = lights[i]
		var j := i * 4
		data[j] = l.at.x
		data[j + 1] = l.at.y + l.height
		data[j + 2] = l.at.z
		data[j + 3] = l.range
		var glow: Color = l.glow
		j += MAX_LIGHTS * 8
		data[j] = glow.r
		data[j + 1] = glow.g
		data[j + 2] = glow.b
		var m: Dictionary = _maps.get(l.id, {})
		if not m.has("data"):
			continue
		j = i * 4 + MAX_LIGHTS * 4
		data[j] = m.origin.x
		data[j + 1] = m.origin.y
		data[j + 2] = m.level - BELOW
		data[j + 3] = 2.0
	if data == _spots_for:
		return
	_spots_for = data
	_spots.set_data(MAX_LIGHTS, 3, false, Image.FORMAT_RGBAF, data.to_byte_array())
	_spots_texture.update(_spots)
	if count != _glows:
		_glows = count
		RenderingServer.global_shader_parameter_set("fog_glows", float(count))


## The lights that throw shadows, the nearest to the player first: {"id": the fire's
## unit, a light set down's cell + LAMP_ID, TORCH_ID or OTHER_TORCH_ID + another's id, "at": ground under the light,
## "height", "range", "strength" 0..1, "torch": a light in a hand (it moves: its trunks' shadows are cast each frame),
## "held": the player's own (it throws no shadow of them), "real": it throws a real shadow (see _real),
## "player_real": the player's at least,
## "glow": the colour of its glow in the fog (see _glow), "index": its place among the
## lights the shader knows (MAX_LIGHTS for none)}.
func _lights() -> Array:
	var out := []
	var p: Vector3 = game.player.position
	var effects = game.effects
	for f in effects.fires:
		var light: OmniLight3D = f.light
		var r := light.omni_range / PixelView.light_reach
		if p.distance_to(f.at) < r + VIEW_REACH:
			# A fire with a real shadow burns dimmer by shadow_energy, its twin lighting the rest.
			var full: float = effects.FIRE_ENERGY * (effects.shadow_energy if light.shadow_enabled else 1.0)
			out.append({"id": f.unit, "at": f.at, "height": FIRE_HEIGHT, "range": r,
				"strength": light.shadow_opacity, "torch": false, "held": false, "real": _real(light),
				"player_real": light.shadow_enabled,
				"glow": _glow(light, full, f.at)})
	# The lights set down (lanterns, candles) that light the world now (Effects.LAMP_LIGHTS):
	# walls and shut doors keep their light out as they keep the fires'.
	for rec: Dictionary in effects.lamps:
		var lamp: OmniLight3D = rec.light
		var e: Dictionary = rec.placed
		if not lamp.visible or lamp.light_energy <= 0.01 or e.is_empty():
			continue
		var r := lamp.omni_range / PixelView.light_reach
		if p.distance_to(rec.at) < r + VIEW_REACH:
			var ground := Vector3(rec.at.x, e.cell.y * CELL, rec.at.z)
			out.append({"id": e.cell + LAMP_ID, "at": ground, "height": rec.at.y - ground.y, "range": r,
				"strength": lamp.shadow_opacity, "torch": false, "held": false, "real": _real(lamp),
				"player_real": lamp.shadow_enabled,
				"glow": _glow(lamp, effects.LAMP_ENERGY, rec.at)})
	var torch: OmniLight3D = game.player.torch
	if torch.light_energy > 0.01 and game.player.torch_lit:
		# In a jump the torch goes up with the hand, its ground stays where it was.
		var side: Vector3 = game.player.torch_offset()
		side.y = 0.0
		out.append({"id": TORCH_ID, "at": _player_feet() + side,
			"height": game.player.torch_height + p.y - _ground_y,
			"range": torch.omni_range / PixelView.light_reach, "strength": clampf(torch.light_energy / 1.3, 0.0, 1.0),
			"torch": true, "held": true, "real": torch.shadow_enabled, "player_real": false, "glow": _glow(torch, 1.3, p)})
	# The lights in the other players' hands (Others): as the torch's, but the player's shadow too (user 2026-12-11).
	for t: Array in effects.other_torches:
		if not is_instance_valid(t[0]) or not is_instance_valid(t[1]):
			continue
		var light: OmniLight3D = t[0]
		var figure = t[1]
		if not light.visible or light.light_energy <= 0.01:
			continue
		var r := light.omni_range / PixelView.light_reach
		if p.distance_to(figure.position) < r + VIEW_REACH:
			var side: Vector3 = figure.torch_offset()
			side.y = 0.0
			out.append({"id": OTHER_TORCH_ID + Vector3i(int(t[2]), 0, 0), "at": figure.position + side,
				"height": figure.torch_height, "range": r, "strength": clampf(light.light_energy / 1.3, 0.0, 1.0),
				"torch": true, "held": false, "real": _real(light), "player_real": light.shadow_enabled,
				"glow": _glow(light, 1.3, figure.position)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return p.distance_squared_to(a.at) < p.distance_squared_to(b.at))
	for i in out.size():
		out[i].index = mini(i, MAX_LIGHTS)
	return out


## True when `light` throws a real shadow of more than the player (on «высокое» the light after the
## nearest throws the player's alone, Effects.PLAYER_CASTERS: the rest of its own is drawn here).
static func _real(light: OmniLight3D) -> bool:
	return light.shadow_enabled and light.shadow_caster_mask != PixelView.LAYER_PLAYER


## The colour of light `light`'s glow in the fog (fog_glow in common.gdshaderinc): its own,
## linear, as bright as it burns now against `full` (by its fuel or charge, dim by day,
## flickering); none under a roof, where the fog round it is outside the walls.
func _glow(light: OmniLight3D, full: float, at: Vector3) -> Color:
	if game.effects.roofed(at):
		return Color(0, 0, 0)
	return light.light_color.srgb_to_linear() * clampf(light.light_energy / full, 0.0, 1.2)


## Adds the shadows that move, thrown by light `l`, from instance `n` on: the player's
## and the animals', and the trunks' from the torch; returns the next free instance.
func _cast_all(l: Dictionary, n: int) -> int:
	if l.real:
		# A light with a real shadow (the nearest fire, lamp or the torch; on «очень высокое» every
		# light near) throws everything's itself (Effects.FIRE_CASTERS).
		return n
	if not l.held and not l.player_real:
		n = _cast(l, _player_feet(), game.player.HEIGHT * CELL, PLAYER_WIDTH, n, game.player)
	var at: Vector3 = l.at
	var r2: float = l.range * l.range
	for c in game.wildlife.animals:
		# Most animals are far from every light; birds in the air throw none on the ground.
		if c.aloft() or Vector2(c.pos.x - at.x, c.pos.z - at.z).length_squared() >= r2:
			continue
		# The body is as long as its picture is wide, along the picture (an animal is drawn
		# from the side, facing the view), and ANIMAL_DEPTH of that across.
		var look: Variant = game.creatures.look_of(c.kind)
		if look == null:
			continue
		var size: Vector2 = look.body
		n = _cast(l, c.pos, size.y * ANIMAL_TALL, size.x, n, c, size.x * ANIMAL_DEPTH, ANIMAL_SPREAD)
	n = _cast_campfires(l, n)
	if l.torch:
		n = _cast_standing(l, n)
	return n


## Adds the shadows thrown by light `l` from what grows and lies around it, the tree trunks, the bushes and the wood
## lying in the woods, from instance `n` on; returns the next free one. The nearest to the light first: where one stands
## in another's shadow only the part of its own past the other's sides is drawn (two wedges of one light over each
## other would take its light back twice, a blot darker than the night).
func _cast_standing(l: Dictionary, n: int) -> int:
	var at := Vector2(l.at.x, l.at.z)
	var r2: float = l.range * l.range
	var near := []
	var k := _chunks_lit(l)
	for kz in range(k.position.y, k.end.y + 1):
		for kx in range(k.position.x, k.end.x + 1):
			for c: Array in _trunks(Vector2i(kx, kz), l.at) + _bushes(Vector2i(kx, kz)):
				var d := at.distance_squared_to(Vector2(c[0].x, c[0].z))
				if d < r2:
					near.append([d, c])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	# The shadows drawn so far: [the angle of their middle, half their width as an angle, how far from the light they end].
	var dark: Array[Vector3] = []
	for e: Array in near:
		n = _cast_past(l, e[1], sqrt(e[0]), dark, n)
	return n


## Adds the shadow of caster `c` (see _trunks), `d` from light `l`, but for what lies in the shadows `dark` already.
func _cast_past(l: Dictionary, c: Array, d: float, dark: Array[Vector3], n: int) -> int:
	var foot: Vector3 = c[0]
	var height: float = c[1]
	var width: float = c[2]
	if d < 0.25:
		return n
	var away := Vector2(foot.x - l.at.x, foot.z - l.at.z) / d
	if c[4] != Vector2.ZERO:
		width += c[3] * absf(away.cross(c[4]))
	var lh: float = l.height + l.at.y - foot.y
	var end: float = INF if height >= lh else d * lh / (lh - height)
	var mid := away.angle()
	var half := atan(width * 0.5 / d)
	# What is left of it, as angles from its middle.
	var left: Array[Vector2] = [Vector2(-half, half)]
	for s in dark:
		if s.z < minf(end, l.range) * NEAR_END:
			continue
		var from := angle_difference(mid, s.x) - s.y
		var to := from + 2.0 * s.y
		var rest: Array[Vector2] = []
		for p in left:
			if to <= p.x or from >= p.y:
				rest.append(p)
				continue
			if from > p.x:
				rest.append(Vector2(p.x, from))
			if to < p.y:
				rest.append(Vector2(to, p.y))
		left = rest
	for p in left:
		if p.y - p.x < SLIVER:
			continue
		var way := Vector2.from_angle(mid + (p.x + p.y) * 0.5) * d
		n = _cast(l, Vector3(l.at.x + way.x, foot.y, l.at.z + way.y), height, 2.0 * d * tan((p.y - p.x) * 0.5), n, null,
			-1.0, MAX_SPREAD, c[5])
	dark.append(Vector3(mid, half, end))
	return n


## The bushes of chunk `key` as casters (see _trunks), kept while they stay the same.
func _bushes(key: Vector2i) -> Array:
	var w = game.world
	var found: Dictionary = w.bush_chunks.get(key, {})
	if found.is_empty():
		return []
	var id := "%d %d" % [found.hash(), _leafy()]
	var known: Array = _chunk_bushes.get(key, [])
	if not known.is_empty() and known[0] == id:
		return known[1]
	var out := []
	for cell: Vector3i in found:
		var type: int = w.bushes.get(cell, -1)
		if type < 0 or type >= Bushes.TYPES.size():
			continue
		var size := _bush_size(type, Vector2i(cell.x, cell.z))
		var bare: bool = TreeVolumes.bush_years.get(type, 0) == TreeVolumes.YEAR_BARE
		if bare:
			size.x *= lerpf(BUSH_BARE, 1.0, _leafy() / 8.0)
		out.append([Foliage.bush_foot(w, cell), size.y, size.x, 0.0, Vector2.ZERO, true])
	if _chunk_bushes.size() > MAX_TRUNKS:
		_chunk_bushes.clear()
	_chunk_bushes[key] = [id, out]
	return out


## How wide and how tall the bush of `type` in column `col` throws its shadow, world units: by its look drawn in 3D,
## else by its tufts.
static func _bush_size(type: int, col: Vector2i) -> Vector2:
	var looks: Array = TreeVolumes.bush_looks.get(type, [])
	if looks.is_empty():
		var b: Dictionary = Bushes.TYPES[type]
		return Vector2(2.0 * b.spread.x, b.rise + b.spread.y)
	# (y of the middle, half the height, radius.)
	var reach: Vector3 = looks[Growth.variant_of(col, looks.size())].reach
	return Vector2(2.0 * reach.z * BUSH_WIDE, (reach.x + reach.y) * BUSH_TALL)


## How much of their leaves the bushes that go bare have now, in eighths.
func _leafy() -> int:
	return roundi(clampf(game.sky.leaf_amount, 0.0, 1.0) * 8.0)


## How wide the trunk standing at `foot` is low down (world units): its bark as drawn in 3D (WorldData.trunk_look, its
## ring TRUNK_AT of the light's height up, grown its tree's own height), else by its cells (Growth.trunk_box). The
## cells' girth is the species' grown trunk, so a young or middling tree's shadow came out up to twice its width.
func _girth(foot: Vector3) -> float:
	var col := Vector2i(floori(foot.x / CELL), floori(foot.z / CELL))
	var species: int = game.world.tree_at(col)
	if species < 0 or species >= Trees.SPECIES.size():
		return TRUNK_WIDTH
	var look: Dictionary = game.world.trunk_look(col)
	if look.has("rings"):
		var r := TreeLooks.ring_at(look.rings, FIRE_HEIGHT * TRUNK_AT / CELL).z
		return 2.0 * r * CELL * (Growth.own_scale(col) if look.get("grows", false) else 1.0)
	var young := Growth.young_at(game.world, col.x, floori(foot.y / CELL), col.y)
	return TRUNK_WIDTH * Growth.trunk_box(species, col, 0, young).size.x / 6.0


## What of the trees of chunk `key` throws a shadow, seen from a light at `at`: casters [foot, height, width, how much
## wider across the way `along`, `along` (a lying log's, else ZERO), whether its sides are ragged]: the trunks (their
## feet: _base, their widths: _girth) and the wood lying (_lying), kept while the chunk's trees stay the same and each trunk
## still stands (a felled tree stays noted: its stump, or nothing, is left).
func _trunks(key: Vector2i, at: Vector3) -> Array:
	var w = game.world
	var trees: Dictionary = w.tree_chunks.get(key, {})
	var id := Vector3i(key.x, key.y, floori(at.y / CELL))
	var known: Array = _chunk_feet.get(id, [])
	if not known.is_empty() and known[0] == trees.size() and _standing(w, known[1]):
		return known[2]
	var feet := PackedVector3Array()
	var out := []
	for col: Vector2i in trees:
		var base := _base(w, col, at)
		if base > -INF:
			var foot := Vector3((col.x + 0.5) * CELL, base, (col.y + 0.5) * CELL)
			feet.append(foot)
			var lying := _lying(col, foot)
			if lying.is_empty():
				out.append([foot, 64.0, _girth(foot), 0.0, Vector2.ZERO, false])
			out.append_array(lying)
	if _chunk_feet.size() > MAX_TRUNKS:
		_chunk_feet.clear()
	_chunk_feet[id] = [trees.size(), feet, out]
	return out


## The casters (see _trunks) along the log or the fallen trunk lying in column `col` with its foot at `foot`: one
## between each two points its bark lies along (TreeLooks `axis`); none where a trunk stands.
func _lying(col: Vector2i, foot: Vector3) -> Array:
	var w = game.world
	var kind := Growth.piece_look(w, col)
	if kind < 0:
		return []
	var axis: PackedFloat32Array = Trees.SPECIES[w.trees[col]].pictures.pieces[TreeLooks.PIECES[kind]].get("axis", PackedFloat32Array())
	var out := []
	var turn := Growth.turn_of(col)
	for i in range(4, axis.size(), 4):
		var a := TreeLooks.to_world(Vector2(axis[i - 4], axis[i - 2]), turn) * CELL
		var b := TreeLooks.to_world(Vector2(axis[i], axis[i + 2]), turn) * CELL
		var thick := (axis[i - 1] + axis[i + 3]) * CELL
		var mid := (a + b) * 0.5
		var high := maxf(axis[i - 3] + axis[i - 1], axis[i + 1] + axis[i + 3]) * CELL
		out.append([foot + Vector3(mid.x, 0.0, mid.y), high, thick, a.distance_to(b), (b - a).normalized(), false])
	return out


## Whether the trunks with feet `feet` still stand: a log at each foot.
func _standing(w, feet: PackedVector3Array) -> bool:
	for foot in feet:
		if w.get_cell(floori(foot.x / CELL), floori(foot.y / CELL), floori(foot.z / CELL)) != Mat.LOG:
			return false
	return true


## Height of the foot of the trunk in column `col` near the light at `at`, or -INF.
func _base(w, col: Vector2i, at: Vector3) -> float:
	var y0 := floori(at.y / CELL)
	if _trunk_base.has(col):
		var known: Vector2 = _trunk_base[col]
		# A trunk found stays where it is while it stands (felled, it is looked for
		# again); one not found is looked for again from another level.
		var stands: bool = known.x > -INF and w.get_cell(col.x, floori(known.x / CELL), col.y) == Mat.LOG
		if stands or (known.x == -INF and known.y == y0):
			return known.x
	if _trunk_base.size() > MAX_TRUNKS:
		_trunk_base.clear()
	var base := -INF
	for y in range(y0 - 3, y0 + 4):
		if w.get_cell(col.x, y, col.y) == Mat.LOG and w.get_cell(col.x, y - 1, col.y) != Mat.LOG:
			base = y * CELL
			break
	_trunk_base[col] = Vector2(base, y0)
	return base


## One shadow of a caster standing at `foot`, `height` tall and `width` wide, thrown by
## light `l`, as instance `n`; returns the next free instance. `who` is the caster (an
## animal, the player, null for a trunk), whom its own shadow does not darken. With a
## `depth`, `width` is a body's length along the picture and `depth` its thickness; `most` caps how many times as wide
## as its foot the far end gets (an animal's fades out rather than reach the light's edge); `ragged`: its
## sides go in and out (a bush's leaves).
func _cast(l: Dictionary, foot: Vector3, height: float, width: float, n: int, who, depth := -1.0,
		most := MAX_SPREAD, ragged := false) -> int:
	if n >= MAX_SHADOWS or absf(foot.y - l.at.y) > SAME_GROUND:
		return n
	var away := Vector2(foot.x - l.at.x, foot.z - l.at.z)
	var d := away.length()
	var lh: float = l.height + l.at.y - foot.y
	var reach := sqrt(maxf(l.range * l.range - lh * lh, 0.0))
	# From a caster over the light, up a slope, only one as tall as the light's way up throws a shadow the slope takes.
	if d < 0.25 or d >= reach or lh <= 0.05 and height < lh + 0.05:
		return n
	# A caster taller than the light throws its shadow to the edge of the light (an animal's fades out before it).
	var length := reach - d if height >= lh else minf(d * height / (lh - height), reach - d)
	var to_edge := height >= lh and most >= MAX_SPREAD
	var spread := minf((d + length) / d, most)
	var dir := away / d
	if depth >= 0.0:
		# A body `width` long along the picture and `depth` across: as wide as it shows
		# to the light.
		width = width * absf(dir.cross(PixelView.right)) + depth * absf(dir.dot(PixelView.right))
	var x_axis := Vector3(dir.y, 0.0, -dir.x) * width * spread
	var z_axis := Vector3(dir.x, 0.0, dir.y) * length
	var t := Transform3D(Basis(x_axis, Vector3.UP, z_axis), foot + Vector3(0.0, 0.01, 0.0))
	multimesh.set_instance_transform(n, t)
	var r: float = l.range
	multimesh.set_instance_custom_data(n, Color(d / r, length / r, lh / r, 1.0 / spread))
	# A shadow that reaches the edge of the light ends with the light's own rings there.
	multimesh.set_instance_color(n, Color(l.strength, _index_color(l), 1.0 if to_edge else 0.0, 0.0 if ragged else 1.0))
	_wedges.append([l.id, Vector2(foot.x, foot.z), dir, length, width, width * spread, who])
	return n + 1


## A light's place among those the shader knows, as the instance colour gives it.
static func _index_color(l: Dictionary) -> float:
	return (l.index + 0.5) / MAX_LIGHTS


## Makes the maps of the lights the shader knows when they have none, are out of date
## or (the torch) have been left behind, a few rows a frame.
func _update_maps(lights: Array) -> void:
	var w = game.world
	_mend(w)
	var known := {}
	for l: Dictionary in lights:
		if l.index >= MAX_LIGHTS:
			continue
		known[l.id] = true
		var level := floori(l.at.y / CELL + 0.01)
		# A fire's light reaches MAP / 2 cells, a hair more by rounding: past that a map
		# about the light is never fresh and is made again every few frames.
		var reach := mini(ceili(l.range / CELL), MAP / 2)
		var col := Vector2i(floori(l.at.x / CELL), floori(l.at.z / CELL))
		var m: Dictionary = _maps.get(l.id, {})
		_maps[l.id] = m
		if m.has("next"):
			continue
		var fresh: bool = m.has("data") and not m.get("stale", false) and m.level == level \
			and m.chunks == _chunks_kept(w, m.origin)
		if fresh:
			# The window must hold all the light reaches (but for its last column, at the
			# very edge of its light, on the side the window is a column short).
			var off: Vector2i = col - m.origin
			fresh = off.x >= reach - 1 and off.y >= reach - 1 and off.x <= MAP - reach and off.y <= MAP - reach
		if not fresh:
			# What changes from here on makes it stale again.
			m.erase("stale")
			var origin := col - Vector2i(MAP / 2, MAP / 2)
			var data := PackedByteArray()
			data.resize(MAP * MAP_ROWS_TALL)
			m.next = {"origin": origin, "level": level, "data": data, "row": 0,
				"chunks": _chunks_kept(w, origin), "light": Vector2(l.at.x, l.at.z) / CELL}
	for id in _maps.keys():
		if not known.has(id):
			_maps.erase(id)
	# The rows of the frame go to the nearest light's map first.
	var rows := MAP_ROWS
	for l: Dictionary in lights:
		var m: Dictionary = _maps.get(l.id, {})
		if rows <= 0:
			break
		if not m.has("next"):
			continue
		var next: Dictionary = m.next
		while rows > 0 and next.row < MAP:
			_map_row(w, next, next.row)
			next.row += 1
			rows -= 1
		if next.row >= MAP:
			_map_blockers(w, next)
			m.erase("next")
			next.erase("row")
			m.merge(next, true)


## How many of the chunks under a map from `origin` are kept: one that comes later
## makes the map anew.
func _chunks_kept(w, origin: Vector2i) -> int:
	var n := 0
	for kz in range(origin.y >> WorldData.SHIFT, ((origin.y + MAP - 1) >> WorldData.SHIFT) + 1):
		for kx in range(origin.x >> WorldData.SHIFT, ((origin.x + MAP - 1) >> WorldData.SHIFT) + 1):
			if w.has_chunk(Vector2i(kx, kz)):
				n += 1
	return n


## Mends the maps where a cell changed, in the frame it did: rock laid bare by a blow is drawn within a frame or two,
## and on a map that still held the block it was black till the map was made anew, a few rows a frame (2026-12-26).
## A map being made is mended too: its rows past the change are done already.
func _mend(w) -> void:
	if _changed.is_empty():
		return
	for held: Dictionary in _maps.values():
		for m: Dictionary in [held, held.get("next", {})]:
			if not m.has("data"):
				continue
			var cols: Array[Vector2i] = []
			for c: Vector2i in _changed:
				var o: Vector2i = c - m.origin
				if o.x >= 0 and o.y >= 0 and o.x < MAP and o.y < MAP:
					cols.append(o)
			if cols.is_empty():
				continue
			if cols.size() > MEND_MOST:
				m.stale = true
				continue
			# A copy: the one handed to the shaders is told from it (_atlas_for).
			m.data = m.data.duplicate()
			for o in cols:
				for layer in 2 + LEVELS:
					m.data[(layer * MAP + o.y) * MAP + o.x] = 0
				_map_row(w, m, o.y, o.x, o.x + 1)
			_mend_blockers(w, m, cols)
	_changed.clear()


## Fills row `row` of map `m`, its columns `from`..`to` (the end exclusive): which cells over each column are solid,
## and the shapes of those that slope or have corners cut off or filled in. Leaves let the light
## through, and so do trunks, which have shadows of their own.
func _map_row(w, m: Dictionary, row: int, from := 0, to := MAP) -> void:
	w.refresh_shapes()
	var z: int = m.origin.y + row
	var base: int = m.level - BELOW
	var data: PackedByteArray = m.data
	var all: int = w.all_bits
	var layer := MAP * MAP
	var i := row * MAP + from
	var x: int = m.origin.x + from
	var x1: int = m.origin.x + to
	while x < x1:
		var c = w.chunk_at(x, z)
		var end := mini(x1, (x | WorldData.MASK) + 1)
		if c == null:
			i += end - x
			x = end
			continue
		while x < end:
			var col := ((z & WorldData.MASK) << WorldData.SHIFT) | (x & WorldData.MASK)
			var solid := _window(~(c.air[col] | c.water[col] | c.leaf[col] | c.logs[col]) & all, base)
			if base < 0:
				# Under the world is stone.
				solid |= (1 << mini(-base, LEVELS)) - 1
			data[i] = solid & 255
			data[layer + i] = solid >> 8
			var shaped := _window(c.sloped[col] | c.corner[col], base)
			while shaped != 0:
				var bit := shaped & -shaped
				shaped ^= bit
				var y := WorldData.level_of(bit)
				data[(2 + y) * layer + i] = c.shapes[((base + y) << WorldData.LAYER_SHIFT) | col]
			i += 1
			x += 1


## The LEVELS bits of a column's mask `bits` from level `base` up.
static func _window(bits: int, base: int) -> int:
	return ((bits >> base) if base >= 0 else (bits << -base)) & ((1 << LEVELS) - 1)


## Marks the cells of map `m` that the things placed (chests, stations, shut doors) stand
## in as solid, as many levels up as they stand (a door two or three cells high); campfires
## have wedges of their own, and windows (an item with `window`) let the light through.
func _map_blockers(w, m: Dictionary) -> void:
	var glass := _glass()
	for cell: Vector3i in w.blockers:
		_block(w, m, cell, glass)


## The same for the columns `cols` of map `m` (counted from its origin).
func _mend_blockers(w, m: Dictionary, cols: Array[Vector2i]) -> void:
	var found: Array[Vector3i] = []
	var base: int = m.level - BELOW
	for o in cols:
		for y in range(base - THING_TALL, base + LEVELS):
			var cell := Vector3i(m.origin.x + o.x, y, m.origin.y + o.y)
			if w.blockers.has(cell):
				found.append(cell)
	if found.is_empty():
		return
	var glass := _glass()
	for cell in found:
		_block(w, m, cell, glass)


## The cells of the windows.
func _glass() -> Dictionary:
	var glass := {}
	if game != null and game.placed != null:
		for e: Dictionary in game.placed.things:
			if Placed.lets_light(e):
				for c: Vector3i in game.placed.cells_of(e):
					glass[c] = true
	return glass


## Marks what the thing in `cell` fills on map `m`, unless it is one of `glass`.
func _block(w, m: Dictionary, cell: Vector3i, glass: Dictionary) -> void:
	var o: Vector2i = Vector2i(cell.x, cell.z) - m.origin
	if o.x < 0 or o.y < 0 or o.x >= MAP or o.y >= MAP or glass.has(cell):
		return
	var box = w.blockers[cell]
	var high: float = box.end.y if box is AABB else 0.0
	if box is Array:
		for b: AABB in box:
			high = maxf(high, b.end.y)
	if high < 0.5 or _under_campfire(cell):
		return
	var data: PackedByteArray = m.data
	var base: int = m.level - BELOW
	# A level counts as filled when the thing stands over half of it.
	for k in maxi(1, roundi(high)):
		var y: int = cell.y + k - base
		if y < 0 or y >= LEVELS:
			continue
		var i: int = (y >> 3) * MAP * MAP + o.y * MAP + o.x
		data[i] = data[i] | (1 << (y & 7))


## A cell changed: the maps over it are mended before the next frame is drawn, the columns round it too, as their
## cells' shapes may have changed with it.
func _on_cell_changed(cell: Vector3i) -> void:
	for m: Dictionary in _maps.values():
		for at: Dictionary in [m, m.get("next", {})]:
			if at.has("data") and cell.y >= at.level - BELOW - RESHAPED and cell.y < at.level - BELOW + LEVELS + RESHAPED \
					and Rect2i(at.origin, Vector2i(MAP, MAP)).grow(RESHAPED).has_point(Vector2i(cell.x, cell.z)):
				for z in range(cell.z - RESHAPED, cell.z + RESHAPED + 1):
					for x in range(cell.x - RESHAPED, cell.x + RESHAPED + 1):
						_changed[Vector2i(x, z)] = true
				return


## Much of chunk `key` changed at once (a wood went down): the maps over it are made anew.
func _on_chunk_changed(key: Vector2i) -> void:
	for m: Dictionary in _maps.values():
		if m.has("data") \
				and Rect2i(m.origin, Vector2i(MAP, MAP)).intersects(Rect2i(key * WorldData.CHUNK, Vector2i.ONE * WorldData.CHUNK)):
			m.stale = true


func _on_placed(e: Dictionary) -> void:
	_campfires_known = false
	# Every cell it fills, up its height: a map may hold one and not its north-west one.
	var cells: Array[Vector3i] = [e.cell]
	if not Placed.is_light(e):
		cells.append_array(game.placed.cells_of(e))
	for c: Vector3i in cells:
		for k in 3:
			_on_cell_changed(c + Vector3i(0, k, 0))


## Thing `e` known from afar was told in full: a door may stand open.
func _on_renewed(e: Dictionary, _whose: bool) -> void:
	if Placed.is_door(e) or e.has("shutters"):
		_on_placed(e)


## The campfires placed (see _campfires).
func _fires() -> Dictionary:
	if not _campfires_known:
		_campfires_known = true
		_campfires = {}
		for e: Dictionary in game.placed.things:
			if Placed.is_fire(e) and not Placed.is_hearth(e):
				_campfires[e.cell] = (Vector3(e.cell) + Vector3(1.0, 0.0, 1.0)) * CELL
	return _campfires


## True when cell `c` is one of the four a campfire stands on.
func _under_campfire(c: Vector3i) -> bool:
	var fires := _fires()
	return fires.has(c) or fires.has(c - Vector3i(1, 0, 0)) or fires.has(c - Vector3i(0, 0, 1)) \
		or fires.has(c - Vector3i(1, 0, 1))


## Adds the shadows thrown by light `l` from the campfires around it but the one it
## burns on, round and low like a body's, from instance `n` on; returns the next free one.
func _cast_campfires(l: Dictionary, n: int) -> int:
	var fires := _fires()
	if fires.is_empty():
		return n
	var at: Vector3 = l.at
	var r2: float = l.range * l.range
	for foot: Vector3 in fires.values():
		var away := Vector2(foot.x - at.x, foot.z - at.z)
		if away.length_squared() < 1.0 or away.length_squared() >= r2:
			continue
		# From the far side of the ring of stones, which the shadow starts behind.
		away = away.normalized() * CAMPFIRE_SIZE.x * 0.5
		n = _cast(l, foot + Vector3(away.x, 0.0, away.y), CAMPFIRE_SIZE.y, CAMPFIRE_SIZE.x, n, null)
	return n


## True when a block stands in the way from `p` (a body's middle over it) to light
## `l`, as the shaders see it (light_blocked in lamp_shadows.gdshaderinc), looked at every
## quarter of a cell; a sloping top counts up to half its cell.
func _blocked(l: Dictionary, p: Vector3) -> bool:
	var m: Dictionary = _maps.get(l.id, {})
	if not m.has("data"):
		return false
	var data: PackedByteArray = m.data
	var corner := Vector3(m.origin.x, m.level - BELOW, m.origin.y)
	var a := (p + Vector3(0.0, 0.3, 0.0)) / CELL - corner
	var d: Vector3 = (l.at + Vector3(0.0, l.height, 0.0)) / CELL - corner - a
	var steps := floori((d.length() - 0.4) * 4.0)
	var layer := MAP * MAP
	for k in range(1, steps):
		var q: Vector3 = a + d * (k / (d.length() * 4.0))
		var c := Vector3i(floori(q.x), floori(q.y), floori(q.z))
		if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= MAP or c.z >= MAP or c.y >= LEVELS:
			continue
		var i := c.z * MAP + c.x
		if (data[(c.y >> 3) * layer + i] >> (c.y & 7)) & 1 == 0:
			continue
		if data[(2 + c.y) * layer + i] & 15 == 0 or q.y - c.y < 0.5:
			return true
	return false


# --- The animals and the player in the shadows ----------------------------------

## How bright a light is at `d`, a share of its range (the shaders' steps averaged).
static func _ring(d: float) -> float:
	return pow(clampf(1.0 - d, 0.0, 1.0), FALLOFF)


## How dark each sprite standing in a drawn shadow is drawn, by the sprite: what the
## light it is shaded from leaves of the light there (as fire_shadow.gdshader works it
## out for the ground).
func _shades(lights: Array, night: float) -> Dictionary:
	var out := {}
	var who := [[game.player, _player_feet(), game.player.sprite]]
	for a in game.wildlife.animals:
		# Birds up in the air or in a crown are above the shadows on the ground; most
		# animals are out of every light's range.
		if not a.near or a.aloft():
			continue
		var lit_at_all := false
		for l: Dictionary in lights:
			if Vector2(a.pos.x - l.at.x, a.pos.z - l.at.z).length_squared() < l.range * l.range:
				lit_at_all = true
				break
		if not lit_at_all:
			continue
		var sprite = game.creatures.sprite_of(a)
		if sprite != null:
			who.append([a, a.pos, sprite])
	for w: Array in who:
		var p: Vector3 = w[1]
		var all := 0.0
		var lit := []
		for l: Dictionary in lights:
			var d: float = p.distance_to(l.at + Vector3(0.0, l.height, 0.0)) / l.range
			var own: float = _ring(d) * l.strength
			if own <= 0.0:
				continue
			all += own
			# The player's own torch throws no shadow on them.
			if l.held and w[0] == game.player:
				continue
			if _in_shadow(l, p, w[0]):
				lit.append(own)
		var shade := 1.0
		for own: float in lit:
			shade *= (night + all - own) / (night + all)
		if shade < 0.99:
			out[w[2]] = shade
	return out


## True when the ground at `p` is in a drawn shadow of light `l` that `who` does not
## throw itself.
func _in_shadow(l: Dictionary, p: Vector3, who) -> bool:
	if absf(p.y - l.at.y) > SAME_GROUND:
		return _blocked(l, p)
	var q := Vector2(p.x, p.z)
	return _in_wedges(_trunk_wedges, l, q, who) or _in_wedges(_wedges, l, q, who) or _blocked(l, p)


## True when ground point `q` is in one of `wedges` of light `l` that `who` does not throw.
static func _in_wedges(wedges: Array, l: Dictionary, q: Vector2, who) -> bool:
	for wedge: Array in wedges:
		if wedge[0] != l.id or wedge[6] == who:
			continue
		var dir: Vector2 = wedge[2]
		var rel: Vector2 = q - wedge[1]
		var along := rel.dot(dir)
		if along < 0.0 or along > wedge[3]:
			continue
		var half: float = lerpf(wedge[4], wedge[5], along / wedge[3]) * 0.5
		if absf(rel.dot(Vector2(dir.y, -dir.x))) < half:
			return true
	return false


## Draws the sprites in `shades` that dark, and the rest as they are (sprite.gdshader
## reads the shade from the sprite's scale along z, PixelView.shade_sprite).
func _shade(shades: Dictionary) -> void:
	for sprite in _shaded.keys():
		if not shades.has(sprite):
			if is_instance_valid(sprite):
				PixelView.shade_sprite(sprite, 1.0)
			_shaded.erase(sprite)
	for sprite in shades:
		# Shades are kept a few frames, and an animal may be gone meanwhile.
		if not is_instance_valid(sprite):
			continue
		if absf(_shaded.get(sprite, 1.0) - shades[sprite]) > 0.01:
			PixelView.shade_sprite(sprite, shades[sprite])
			_shaded[sprite] = shades[sprite]


## How many lights the shadows' material draws now (its "light_count"), null before it has one.
func light_count() -> Variant:
	return material_override.get_shader_parameter("light_count") if material_override != null else null
