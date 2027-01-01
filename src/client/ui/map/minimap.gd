extends Control
## The minimap in a corner of the screen and the map of everything explored. The
## ground is drawn a pixel for every two cells, painted in as chunks are generated:
## the colour of the top from above, water by depth, dark green under a crown. The
## world has no edge, so the explored map is kept in square regions of REGION chunks,
## each an image sent to the renderer once a frame at most. The corner shows the ground
## around the player with the player as a dot in the middle, turned with the camera so that
## the way it looks is up (turn); a tap on it (or M) opens
## the whole map (MapView), which draws the same regions. Things the player placed
## (a workbench, a campfire, chests) are marked on both: a dot of the colour of their
## picture here, the picture itself on the whole map. So are the sacks of the player's
## deaths, a red dot here kept at the edge while the sack is beyond it, and the
## player's markers (Markers), diamonds of their colour kept at the edge too, flags on the
## whole map, and the player's teammates (Team.mates), round dots of the team's colour
## kept at the edge, with their names on the whole map, and the bells the player or a teammate rang, small bells
## kept at the edge for a while (call_at). With a compass in the bag (an
## item's `compass`) the nearest of the player's own beds, fires, chests and stations and
## their own land are kept at the edge too, and a wind rose shows the north (see draw_homes). The ground is drawn through shaders/map_ground.gdshader: the corners of
## the explored land and of the frame are rounded; round it lies a starry sky (MapFrame.Stars, shaders/map_sky.gdshader).
## The regions are kept in the save
## (see save_region, load_regions), so the explored map comes back with the world. A teammate standing near is
## passed it a piece at a time and lays theirs under it (MapShare, `stamps`).

const Keys := preload("res://src/client/input/keys.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const WorldGen := preload("res://src/shared/world/world_gen.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Items := preload("res://src/shared/content/items.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Markers := preload("res://src/client/game/markers.gd")
const TeamMarksDraw := preload("res://src/client/ui/map/team_marks_draw.gd")
const PlaceMarks := preload("res://src/client/game/place_marks.gd")
const Places := preload("res://src/shared/game/player/places.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const MapFrame := preload("res://src/client/ui/map/map_frame.gd")
const CaveMap := preload("res://src/client/ui/map/cave_map.gd")
const Measure := preload("res://src/client/common/measure.gd")
const Choices := preload("res://src/client/common/choices.gd")

## The sides of the map on screen by the minimap size setting, in UI pixels: with the
## frame as wide and tall as one, two or three buttons of the HUD side by side. Then
## the cells per pixel.
const SIDES := Choices.MAP_SIDES
const STEP := 2
## The kinds of the player's own things a compass keeps at the edge, the nearest of each
## (see home_kind).
const HOME_KINDS := ["bed", "fire", "chest", "station"]
## Every kind a compass may keep (an item's `compass.keeps`): HOME_KINDS and the player's own land.
const COMPASS_KINDS := ["bed", "fire", "chest", "station", "land"]
const FRAME := MapFrame.FRAME
const CORNER := MapFrame.CORNER
## Chunks along a side of a region, and its pixels.
const REGION := 32
const REGION_SHIFT := 5
const REGION_PX := REGION * WorldData.CHUNK / STEP
const CHUNK_PX := WorldData.CHUNK / STEP
## A piece of the map as a teammate near is passed it (MapShare): its chunks along a side (a
## sixteenth of a region), the shift that takes a chunk to its piece, and its pixels along a side.
const PIECE := 8
const PIECE_SHIFT := 3
const PIECE_PX := PIECE * CHUNK_PX
## The alpha of a pixel a teammate passed and the player has not seen themselves (MapShare.take): drawn paler
## (shaders/map_ground.gdshader, alpha under 1), opaque again once the player's own chunk paints it.
const PALE := 191
## The way the camera looks, up on the screen (see set_view_up).
var view_up := Vector2(0.0, -1.0)
## Colours of the ground by its top, shaded by height: the colour of each material's
## texture, a shade brighter (filled as the materials are met, see ground_color).
var colors: Dictionary = {}
const LEAVES := Color(0.18, 0.38, 0.16)
## The relief (_lit), lit from the north-west: levels a crown stands over its ground, how much lighter or darker a level's
## step up or down towards the light is and at most, the same (less) for the step on its far side, and the shadow of what
## stands SHADOW_RISE levels higher for each pixel it is away, up to SHADOW_REACH of them.
const CROWN_LEVELS := 2
const RISE_LIGHT := 0.12
const RISE_MOST := 0.26
const FAR_LIGHT := 0.04
const FAR_MOST := 0.08
const SHADOW := 0.16
const SHADOW_RISE := 2
const SHADOW_REACH := 5
## A height not known (_tops).
const NO_TOP := -1000
## The heights a chunk's relief is made of (_tops), in a row: its pixels, SHADOW_REACH before them and one after.
const TOPS_SIDE := SHADOW_REACH + CHUNK_PX + 1
## The night on the maps goes in steps of this (set_night).
const NIGHT_STEP := 0.05
## A chunk explored for the first time comes up out of the stars in this many milliseconds (_fresh).
const FADE_MS := 700
const SHALLOW := Color(0.36, 0.6, 0.68)
const DEEP := Color(0.12, 0.24, 0.42)
const UNSEEN := MapFrame.UNSEEN
## The trail's line (draw_trail): its colour, the steps it fades in and how bright its oldest end stays.
const TRAIL := Color("#f4e6b8")
const TRAIL_BANDS := 4
const TRAIL_OLDEST := 0.3
## Seconds of the trail shown without a compass, dotted.
const TRAIL_BARE := 60.0
## The cross of a piece of a map (draw_treasure).
const TREASURE := Color("#e0483a")
## The dashes of the ring something that fell from the sky lies in (_draw_circle): so many dots of so many.
const RING_DASH := Vector2i(5, 8)
## The plate of a sign's text on the whole map (draw_signs): the wood of a sign, darkened.
const SIGN_PLATE := Color("#5a3f26")
## The wind rose a compass shows in the top right corner (see rose_image): its side in pixels,
## how many ways it turns (one picture each, made once), and the colours of each ray's lit
## and shaded halves: the north red, the south blue, east and west light, the four between
## dark.
const ROSE_SIDE := 15
const ROSE_TURNS := 64
const ROSE_NORTH := [Color("#f06c54"), Color("#9a2232")]
const ROSE_SOUTH := [Color("#6eb4ec"), Color("#2c5ca0")]
const ROSE_SIDES := [Color("#ece8dc"), Color("#8c8c96")]
const ROSE_BETWEEN := Color("#60606c")
## A minimap narrower than this has no room for the wind rose.
const ROSE_MIN_SIDE := 40

## The explored map by region (Vector2i): {"image", "texture", "dirty"}. Region r holds
## the columns r * REGION * CHUNK on, each pixel two by two cells.
var regions := {}
## The map of the caves (CaveMap), drawn instead of the land while the player is in a cave (`underground`), and the
## level the player stands on.
var caves := CaveMap.new()
## How long the look round a cave (CaveMap.step) may take a frame, µs: a look is ~1 ms on a PC.
const CAVE_BUDGET := 700
var underground := false
var player_level := 0
## Regions painted since they were last saved (see save_region).
var unsaved := {}
## How often each piece of the map (PIECE by PIECE chunks, MapShare) was painted: {piece: count}, none
## for 0 (as it came from the save). A teammate near is passed a piece again once this grows.
var stamps := {}
## Grows as a chunk is explored for the first time (explored).
var explored_stamp := 0
## The chunks just explored that still come up out of the stars: {chunk: since when, in ms; -1 until its pixels are at
## the renderer (flush)}.
var _fresh := {}
## How dark the night is, 0 to 1 (set_night): the sky of the maps is darker then.
var night := 0.0
## The player's markers (set by Hud), or null.
var markers: Markers
## What the player knows (Knowledge, set by Hud), or null: the places discovered are drawn
## (draw_places) but those `markers` hides.
var knowledge
## The rare phenomena that run (Calendar, set by Hud), or null: their marks are drawn on the lands known
## (PlaceMarks.running) with the places.
var calendar
## The way the player walked lately (Trail, set by Hud), or null: a fading line on both maps (draw_trail).
var trail
## The player's team (Team, set by Hud), or null: its other members drawn wherever they
## are (see draw_mates).
var team
## The land claimed (Land, set by Hud), or null: the player's own drawn everywhere,
## others' where the map is explored, each in its owner's colour (see draw_land).
var land
## What earlier visits of a server's world saw of others (Seen, set by Hud), or null: drawn as what is told now, where
## the server has told nothing since.
var seen
## The deposits the player has seen (Deposits, set by Hud), or null; the kind looked for (its item, picked in the whole
## map's search), "" for none: it alone is marked then, on the minimap too, how far each is under it.
var deposits
var find := ""
## Where the deposits were drawn on the whole map last: [Rect2, their mark (Deposits.marks)] each (deposit_at).
var _deposit_boxes: Array = []
## From this zoom of the whole map on the deposits have their names, and those met at every step are drawn.
const DEPOSIT_ZOOM := 3.0
## A word over the map (the squares held while painting, see set_note).
var _note: Label
## The player's column.
var player_cell := Vector2i.ZERO
## The column the body walks to by itself (MarkerWalk, «Идти сюда»; WalkPanel sets it), INF for none: a dotted
## line from the player to it (draw_walk).
var walk_goal := Vector2.INF
## Pixels between the dots of that line.
const WALK_DOTS := 3
## The things placed and the sacks, [middle column, item id or Items.SACK] each (see
## set_marks), and the colour of each item's mark by id.
var marks: Array = []
var _mark_colors := {}
## The kind of each item's mark by id (kind_of_thing), looked up once: a home has hundreds of marks.
var _mark_kinds := {}
## The banners placed (an item's `banner`, backlog 2г item 26), their cells: on land claimed each is drawn as a
## little flag in the colour of the land's owner (draw_banners), a stranger's for whoever saw it.
var banners: Array[Vector3i] = []
## The signs written (Placed.is_sign), as [column of their mark, their text] each, for the
## whole map (draw_signs).
var signs: Array = []
## The player's own things a compass keeps at the edge: [middle column, item id, kind of
## HOME_KINDS] each (see set_marks), and whether a compass is in the bag (set_compass).
var homes: Array = []
## Bells the player or a teammate rang (Protocol.RANG): [cell, until, rung (Time seconds)] each, kept
## at the edge while beyond it until then, waves running out of it for RIPPLE_TIME after a stroke
## (call_at, draw_calls).
var calls: Array = []
var compass := false
## The kinds of COMPASS_KINDS the compasses in the bag keep, and whether one shows the north (set_compass).
var compass_keeps: Array = COMPASS_KINDS
var compass_rose := true
## Seconds of the trail the compasses in the bag show (the longest `compass.trail`, set_compass).
var compass_trail := 600.0
## The spots the pieces of a map in the player's bag mark (Treasure.spots_in): a red cross
## each, kept at the edge while beyond it (set_treasure, draw_treasure).
var treasure: Array = []
## The kinds of what the maps show that the player switched off (MapLayers.KINDS, the map's «Показывать»; saved as
## the setting `map_hidden`, set by Hud): a kind here is drawn on neither map nor tapped on the whole map.
var hidden_kinds := {}
## The wind rose's pictures by turn (see draw_homes).
var _roses := {}
var sea := 0
var top := 0
## The side of the map on screen (one of SIDES, see set_side).
var side: int = SIDES[1]
var _frame := UiStyle.panel()
## The ground in the sunken map, through the shader, and the marks and the player over it.
var _ground: MapFrame.Layer
var _sky: MapFrame.Stars
var _land: MapFrame.Layer
var _top: MapFrame.Layer
## A press began on the minimap and has not come up yet.
var _held := false
## Asks for the whole map (see Hud).
signal open_map

## New ground was painted in (the whole map redraws).
signal painted


## Puts a layer of the turning minimap round `rect` of its parent: a square as wide as
## its diagonal, so that turned any way it covers it, turned `turn` round its middle and
## clipped to `rect` upright.
static func place_turning(l: MapFrame.Layer, rect: Rect2, turn: float) -> void:
	var wide := ceili(rect.size.x * sqrt(2.0)) + 2
	wide += (wide - int(rect.size.x)) % 2
	var off := (wide - rect.size.x) * 0.5
	l.position = rect.position - Vector2(off, off)
	l.size = Vector2(wide, wide)
	l.pivot_offset = l.size * 0.5
	l.rotation = turn
	var m := l.material as ShaderMaterial
	m.set_shader_parameter("clip", Vector4(off, off, rect.size.x, rect.size.y))
	m.set_shader_parameter("pivot", l.pivot_offset)
	m.set_shader_parameter("turn", turn)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	caves.color_of = ground_color
	# Asleep until a bell's waves run (call_at, _process).
	set_process(false)
	Keys.tip(self, "[map_key]", "map")
	_ground = MapFrame.ground_layer(func(l: Control) -> void:
		draw_ground(l, Rect2(Vector2.ZERO, l.size), Vector2(player_cell), 1.0), CORNER)
	add_child(_ground)
	_sky = MapFrame.Stars.new(func(l: MapFrame.Stars) -> void: l.show_sky(self, Vector2(player_cell), 1.0), CORNER)
	add_child(_sky)
	_land = MapFrame.ground_layer(func(l: Control) -> void:
		draw_land(l, Rect2(Vector2.ZERO, l.size), Vector2(player_cell), 1.0)
		draw_peace(l, Rect2(Vector2.ZERO, l.size), Vector2(player_cell), 1.0)
		draw_trail(l, Rect2(Vector2.ZERO, l.size), Vector2(player_cell), 1.0), CORNER, true)
	add_child(_land)
	_top = MapFrame.Layer.new(_draw_top)
	_top.position = Vector2(FRAME, FRAME)
	# The wind rose's picture drawn pixel for pixel.
	_top.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_top)
	_note = UiStyle.label("")
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_constant_override("outline_size", 4)
	_note.add_theme_color_override("font_outline_color", UiStyle.DARK_INK)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.visible = false
	add_child(_note)
	set_side(side)


## Shows `text` over the top of the map in `color` ("" hides it).
func set_note(text: String, color: Color) -> void:
	_note.text = text
	_note.visible = text != ""
	_note.add_theme_color_override("font_color", color)
	_note.position = Vector2(FRAME, FRAME + 2)
	_note.size = Vector2(side, 0)


## Makes the map `px` UI pixels on a side, without its frame.
func set_side(px: int) -> void:
	side = px
	custom_minimum_size = Vector2(side + 2 * FRAME, side + 2 * FRAME)
	size = custom_minimum_size
	_place_layers()
	_top.size = Vector2(side, side)
	_top.queue_redraw()
	queue_redraw()


## Turns the ground and the land claimed so that the way the camera looks is up (turn).
func _place_layers() -> void:
	for l: MapFrame.Layer in [_ground, _sky, _land]:
		place_turning(l, Rect2(FRAME, FRAME, side, side), turn())
		l.queue_redraw()


## How far the map is turned on the screen, clockwise: the way the camera looks
## (view_up) is up, so the map turns as the world does.
func turn() -> float:
	return view_up.angle_to(Vector2(0.0, -1.0))


## Redraws the ground and everything over it.
func redraw() -> void:
	queue_redraw()
	_ground.queue_redraw()
	_sky.queue_redraw()
	_land.queue_redraw()
	_top.queue_redraw()


## Whether the maps draw the things of kind `kind` (MapLayers.KINDS): not switched off.
func shows(kind: String) -> bool:
	return not hidden_kinds.has(kind)


## Switches off the kinds in `kinds` (MapLayers.KINDS) and on the others, and draws the map again.
func set_hidden(kinds: Array) -> void:
	var now := {}
	for k: String in kinds:
		now[k] = true
	if now == hidden_kinds:
		return
	hidden_kinds = now
	redraw()
	painted.emit()


## An empty map of a new world.
func setup(gen: WorldGen) -> void:
	sea = gen.world.sea_level
	top = gen.world.size_y
	regions.clear()
	unsaved.clear()
	stamps.clear()
	explored_stamp += 1
	_fresh.clear()
	caves.clear()
	underground = false
	redraw()


## Puts back the regions of a save (WorldStore.read_maps): their pixels by key.
func load_regions(saved: Dictionary) -> void:
	for key: Vector2i in saved:
		var data: PackedByteArray = saved[key]
		if data.size() != REGION_PX * REGION_PX * 4:
			continue
		regions[key] = {"image": Image.create_from_data(REGION_PX, REGION_PX, false, Image.FORMAT_RGBA8, data),
			"texture": null, "dirty": true}
	explored_stamp += 1


## The pixels of region `key` for the save, and it is no longer unsaved.
func save_region(key: Vector2i) -> PackedByteArray:
	unsaved.erase(key)
	var r: Dictionary = regions.get(key, {})
	return PackedByteArray() if r.is_empty() else (r.image as Image).get_data()


func region(key: Vector2i) -> Dictionary:
	if not regions.has(key):
		var img := Image.create_empty(REGION_PX, REGION_PX, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		regions[key] = {"image": img, "texture": null, "dirty": true}
	return regions[key]


## Whether column `cell` is on the map (the teammates' pieces too).
func knows(cell: Vector2i) -> bool:
	var key := WorldData.chunk_key(cell.x, cell.y)
	var r: Dictionary = regions.get(Vector2i(key.x >> REGION_SHIFT, key.y >> REGION_SHIFT), {})
	return not r.is_empty() and _seen_of(r).get_pixel(key.x & (REGION - 1), key.y & (REGION - 1)).a > 0.5


## The chunks of `rect` as a picture, a pixel each: opaque where the chunk is on the map, less where it still comes up.
func explored(rect: Rect2i) -> Image:
	var out := Image.create_empty(rect.size.x, rect.size.y, false, Image.FORMAT_RGBA8)
	for rz in range(rect.position.y >> REGION_SHIFT, ((rect.end.y - 1) >> REGION_SHIFT) + 1):
		for rx in range(rect.position.x >> REGION_SHIFT, ((rect.end.x - 1) >> REGION_SHIFT) + 1):
			var r: Dictionary = regions.get(Vector2i(rx, rz), {})
			if not r.is_empty():
				out.blit_rect(_seen_of(r), Rect2i(0, 0, REGION, REGION), Vector2i(rx, rz) * REGION - rect.position)
	var now := Time.get_ticks_msec()
	for key: Vector2i in _fresh:
		if rect.has_point(key):
			var since: int = _fresh[key]
			var up := 0.0 if since < 0 else smoothstep(0.0, 1.0, float(now - since) / FADE_MS)
			out.set_pixelv(key - rect.position, Color(1.0, 1.0, 1.0, up))
	return out


## Whether a chunk of `rect` still comes up out of the stars, so that the sky is to be drawn again; those that are up
## are forgotten.
func fading(rect: Rect2i) -> bool:
	var now := Time.get_ticks_msec()
	var any := false
	for key: Vector2i in _fresh.keys():
		if _fresh[key] >= 0 and now - _fresh[key] >= FADE_MS:
			_fresh.erase(key)
			explored_stamp += 1
		elif rect.has_point(key):
			any = true
	return any


## The chunks of region `r` on the map, a pixel each, opaque where the chunk's first pixel has land: made when first
## asked for, kept by _explore.
func _seen_of(r: Dictionary) -> Image:
	if r.get("seen") == null:
		var all: Image = r.image.duplicate()
		all.resize(REGION, REGION, Image.INTERPOLATE_NEAREST)
		r.seen = all
	return r.seen


## Chunk `key` of region `r` is on the map from now on.
func _explore(r: Dictionary, key: Vector2i) -> void:
	var at := Vector2i(key.x & (REGION - 1), key.y & (REGION - 1))
	var all := _seen_of(r)
	if all.get_pixelv(at).a <= 0.5:
		all.set_pixelv(at, Color.WHITE)
		_fresh[key] = -1
		explored_stamp += 1


## Lays `pixels` (PIECE_PX a side) over piece `piece` of the map: what a teammate saw is in it (MapShare.take).
func lay_piece(piece: Vector2i, pixels: Image) -> void:
	var rk := Vector2i(piece.x >> (REGION_SHIFT - PIECE_SHIFT), piece.y >> (REGION_SHIFT - PIECE_SHIFT))
	var r := region(rk)
	_seen_of(r)
	r.image.blit_rect(pixels, Rect2i(0, 0, PIECE_PX, PIECE_PX), (piece * PIECE - rk * REGION) * CHUNK_PX)
	for z in PIECE:
		for x in PIECE:
			if pixels.get_pixel(x * CHUNK_PX, z * CHUNK_PX).a > 0.5:
				_explore(r, piece * PIECE + Vector2i(x, z))
	r.dirty = true
	unsaved[rk] = true


## Draws the columns of a chunk (every STEP cells): once it is planted, and again once
## its columns are final (see ChunkStreamer._on_generated). With `leaves_only` only the
## columns under a crown are drawn again: the crowns a neighbour planted later grew
## into a chunk painted before (the rest keeps what it showed, which may hold crowns of
## neighbours not planted again after the chunk was forgotten).
func paint_chunk(w: WorldData, key: Vector2i, leaves_only := false) -> void:
	var rk := Vector2i(key.x >> REGION_SHIFT, key.y >> REGION_SHIFT)
	var r := region(rk)
	var img: Image = r.image
	var x0: int = key.x * WorldData.CHUNK
	var z0: int = key.y * WorldData.CHUNK
	var px0: int = (key.x & (REGION - 1)) * CHUNK_PX
	var pz0: int = (key.y & (REGION - 1)) * CHUNK_PX
	if leaves_only:
		var ch: WorldData.Chunk = w.chunk_at(x0, z0)
		if ch == null:
			return
		for z in range(z0, z0 + WorldData.CHUNK, STEP):
			for x in range(x0, x0 + WorldData.CHUNK, STEP):
				if ch.leaf[WorldData.col_of(x, z)] != 0:
					img.set_pixel(px0 + (x - x0) / STEP, pz0 + (z - z0) / STEP, _color(w, x, z))
	else:
		# What was seen before this chunk, for _explore.
		_seen_of(r)
		var data := PackedByteArray()
		data.resize(CHUNK_PX * CHUNK_PX * 4)
		var i := 0
		var tops := _tops(w, x0, z0)
		for z in range(z0, z0 + WorldData.CHUNK, STEP):
			var t := ((z - z0) / STEP + SHADOW_REACH) * TOPS_SIDE + SHADOW_REACH
			for x in range(x0, x0 + WorldData.CHUNK, STEP):
				var c := _flat_color(w, x, z, tops[t]) * _lit(tops, t)
				t += 1
				data[i] = c.r8
				data[i + 1] = c.g8
				data[i + 2] = c.b8
				data[i + 3] = 255
				i += 4
		img.blit_rect(Image.create_from_data(CHUNK_PX, CHUNK_PX, false, Image.FORMAT_RGBA8, data),
			Rect2i(0, 0, CHUNK_PX, CHUNK_PX), Vector2i(px0, pz0))
		_explore(r, key)
	r.dirty = true
	unsaved[rk] = true
	bump(Vector2i(key.x >> PIECE_SHIFT, key.y >> PIECE_SHIFT))


## Whether chunk `key` has been painted (see paint_chunk): its first pixel is opaque.
func has_chunk(key: Vector2i) -> bool:
	var r: Dictionary = regions.get(Vector2i(key.x >> REGION_SHIFT, key.y >> REGION_SHIFT), {})
	if r.is_empty():
		return false
	var img: Image = r.image
	return img.get_pixel((key.x & (REGION - 1)) * CHUNK_PX, (key.y & (REGION - 1)) * CHUNK_PX).a > 0.0


## Repaints the column of a changed cell and those beside it on the way of the light, whose relief it changes (_lit).
func touch(w: WorldData, cell: Vector3i) -> void:
	for i in [0, -1, 1, 2]:
		_touch_column(w, Vector3i(cell.x + i * STEP, cell.y, cell.z + i * STEP), i == 0)


## Repaints the column of `cell`; one that is not the changed one (`own`) only where the map shows it already.
func _touch_column(w: WorldData, cell: Vector3i, own: bool) -> void:
	var key := WorldData.chunk_key(cell.x, cell.z)
	var rk := Vector2i(key.x >> REGION_SHIFT, key.y >> REGION_SHIFT)
	if not regions.has(rk):
		return
	var x: int = cell.x & ~(STEP - 1)
	var z: int = cell.z & ~(STEP - 1)
	var span := REGION * WorldData.CHUNK
	var r: Dictionary = regions[rk]
	var img: Image = r.image
	var at := Vector2i((x & (span - 1)) / STEP, (z & (span - 1)) / STEP)
	if not own and (w.chunk_at(x, z) == null or img.get_pixelv(at).a < 1.0):
		return
	img.set_pixelv(at, _color(w, x, z))
	r.dirty = true
	unsaved[rk] = true
	bump(Vector2i(key.x >> PIECE_SHIFT, key.y >> PIECE_SHIFT))


## Piece `piece` of the map was painted (stamps).
func bump(piece: Vector2i) -> void:
	stamps[piece] = int(stamps.get(piece, 0)) + 1


## Colour of a column from above in the relief round it (_lit).
func _color(w: WorldData, x: int, z: int) -> Color:
	var h := _top_of(w, x, z, 0)
	var tops := PackedInt32Array()
	# Only the diagonal of the light is looked at.
	for i in range(-SHADOW_REACH, 2):
		tops.append(_top_of(w, x + i * STEP, z + i * STEP, h))
	return _flat_color(w, x, z) * _lit(tops, SHADOW_REACH, 1)


## The heights round the chunk whose first column is (x0, z0), a number for every pixel of the map (TOPS_SIDE a row):
## what the relief of its pixels is made of; NO_TOP where no chunk is.
func _tops(w: WorldData, x0: int, z0: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(TOPS_SIDE * TOPS_SIDE)
	out.fill(NO_TOP)
	var all: int = w.all_bits
	var i := 0
	for z in range(z0 - SHADOW_REACH * STEP, z0 + (CHUNK_PX + 1) * STEP, STEP):
		var ch: WorldData.Chunk
		for px in range(-SHADOW_REACH, CHUNK_PX + 1):
			var x := x0 + px * STEP
			# The chunk before, this one and the one after.
			if px == -SHADOW_REACH or px == 0 or px == CHUNK_PX:
				ch = w.chunk_at(x, z)
			if ch != null:
				var col := WorldData.col_of(x, z)
				var leaf: int = ch.leaf[col]
				var y := WorldData.top_level(~(ch.air[col] | leaf | ch.logs[col]) & all)
				if y >= 0:
					out[i] = y + (CROWN_LEVELS if leaf != 0 else 0)
			i += 1
	return out


## The level of the top of column (x, z) as the relief has it, a crown's over its ground; `none` where there is none.
func _top_of(w: WorldData, x: int, z: int, none: int) -> int:
	var ch: WorldData.Chunk = w.chunk_at(x, z)
	if ch == null:
		return none
	var col := WorldData.col_of(x, z)
	var leaf: int = ch.leaf[col]
	var y := WorldData.top_level(~(ch.air[col] | leaf | ch.logs[col]) & w.all_bits)
	return none if y < 0 else y + (CROWN_LEVELS if leaf != 0 else 0)


## How the light of the maps, from the north-west, falls on the column at `at` of `tops`, its neighbour to the
## south-east `step` further: a Color to multiply its own by, over 1 where the land rises towards the light, under 1
## where it falls away and in the shadow of what stands higher.
func _lit(tops: PackedInt32Array, at: int, step := TOPS_SIDE + 1) -> Color:
	var h := tops[at]
	if h == NO_TOP:
		return Color.WHITE
	var before := tops[at - step]
	var after := tops[at + step]
	var k := 1.0
	if before != NO_TOP:
		k += clampf((h - before) * RISE_LIGHT, -RISE_MOST, RISE_MOST)
	if after != NO_TOP:
		k += clampf((h - after) * FAR_LIGHT, -FAR_MOST, FAR_MOST)
	for i in range(1, SHADOW_REACH + 1):
		if tops[at - step * i] - h >= i * SHADOW_RISE:
			k -= SHADOW
			break
	return Color(k, k, k)


## Colour of a column from above without its relief: water by depth, else the top shaded by its height,
## dark green under a crown. `lit_top`: its height in the relief (_tops), if it is known.
func _flat_color(w: WorldData, x: int, z: int, lit_top := NO_TOP) -> Color:
	var ch: WorldData.Chunk = w.chunk_at(x, z)
	if ch == null:
		return UNSEEN
	var col := WorldData.col_of(x, z)
	var air: int = ch.air[col]
	var water: int = ch.water[col]
	var leaf: int = ch.leaf[col]
	var y := lit_top - (CROWN_LEVELS if leaf != 0 else 0)
	if lit_top == NO_TOP:
		y = WorldData.top_level(~(air | leaf | ch.logs[col]) & w.all_bits)
	if y < 0:
		return UNSEEN
	if water & (1 << y):
		var floor_y := WorldData.top_level(~(air | water) & w.all_bits)
		return SHALLOW.lerp(DEEP, clampf((y - floor_y - 1) / 6.0, 0.0, 1.0))
	var m: int = ch.cells[y * WorldData.LAYER + col]
	var c: Color = ground_color(m)
	c = c * (0.7 + 0.6 * clampf((y - sea) / float(top - sea), 0.0, 1.0))
	if leaf != 0:
		c = c.lerp(LEAVES, 0.75)
	c.a = 1.0
	return c


## Sends the changed regions to the renderer; true when it did.
func flush() -> bool:
	if caves.busy():
		caves.step(CAVE_BUDGET)
	var changed := caves.flush()
	for r: Dictionary in regions.values():
		if r.dirty:
			r.dirty = false
			changed = true
			if r.texture == null:
				r.texture = ImageTexture.create_from_image(r.image)
			else:
				r.texture.update(r.image)
	if changed:
		for key: Vector2i in _fresh:
			if _fresh[key] < 0:
				_fresh[key] = Time.get_ticks_msec()
		redraw()
		painted.emit()
	return changed


## Marks the things placed (Props.placed: "item", "cell" the north-west of its two
## by two cells), the rafts and boats on the water (`vessels`: [item, where in world
## units, whether it is kept at the edge]…) and the sacks at `sacks` (world units) when
## they changed. The player's own boats and sacks are kept at the edge when beyond it (a
## third entry `true`), to be found again; others' boats are not (`false`).
## The player's own things among them (their `by` is the player or a teammate, Land.mine)
## of a kind of HOME_KINDS are kept for a compass (homes).
func set_marks(placed: Array, sacks: Array[Vector3] = [], vessels: Array = []) -> void:
	var now := []
	var own := []
	var flags: Array[Vector3i] = []
	var written := []
	if seen != null:
		# Under what is told now.
		var was: Array = seen.shown()
		now.append_array(was[0])
		written.append_array(was[1])
		flags.append_array(was[2])
	for e: Dictionary in placed:
		var c: Vector3i = e.cell
		if Placed.is_sign(e) and e.get("text", "") != "":
			written.append([Vector2i(c.x + 1, c.z + 1), e.text])
		if Items.get_item(e.item).get("banner", false):
			flags.append(c)
			continue
		now.append([Vector2i(c.x + 1, c.z + 1), e.item])
		var kind := home_kind(e.item)
		if kind != "" and e.has("by") and land != null and land.mine(int(e.by)):
			own.append([Vector2i(c.x + 1, c.z + 1), e.item, kind])
	if own != homes:
		homes = own
		_top.queue_redraw()
	if flags != banners:
		banners = flags
		_top.queue_redraw()
	if written != signs:
		signs = written
		painted.emit()
	for v: Array in vessels:
		now.append([Vector2i(floori(v[1].x / WorldData.CELL), floori(v[1].z / WorldData.CELL)), v[0], v[2]])
	for p in sacks:
		now.append([Vector2i(floori(p.x / WorldData.CELL), floori(p.z / WorldData.CELL)), Items.SACK, true])
	if now != marks:
		marks = now
		_top.queue_redraw()
		painted.emit()


## The kind of HOME_KINDS a thing of item `id` is, "" for none: a bed (`bedding`), a fire
## (a campfire, a fireplace), a chest (`storage`) or a station (Items.is_station).
static func home_kind(id: String) -> String:
	var item := Items.get_item(id)
	if item.get("bedding", 1.0) > 1.0:
		return "bed"
	if item.get("fire", {}).get("here", false):
		return "fire"
	if item.get("storage", 0) > 0:
		return "chest"
	if Items.is_station(id):
		return "station"
	return ""


## How dark the night is (Sky.daylight's other side), 0 to 1: both maps are drawn again as it changes by a step.
func set_night(dark: float) -> void:
	var now := snappedf(dark, NIGHT_STEP)
	if now != night:
		night = now
		_sky.queue_redraw()
		painted.emit()


## Turns on or off what a compass in the bag shows (see draw_homes): the kinds of COMPASS_KINDS it keeps at the
## edge and whether it shows the wind rose (compass_rose).
func set_compass(on: bool, keeps: Array = COMPASS_KINDS, rose := true, trail_s := 600.0) -> void:
	if on != compass or keeps != compass_keeps or rose != compass_rose or trail_s != compass_trail:
		compass = on
		compass_keeps = keeps
		compass_rose = rose
		compass_trail = trail_s
		redraw()


## The crosses of the maps in the bag (columns, see treasure).
func set_treasure(spots: Array) -> void:
	if spots != treasure:
		treasure = spots
		_top.queue_redraw()


## Draws the crosses of the maps in the bag (treasure) over a map drawn as draw_ground
## does: red, outlined dark, `r` pixels from the middle to a tip, kept at the edge while
## beyond it.
func draw_treasure(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, r := 3, turn := 0.0) -> void:
	if not shows("treasure"):
		return
	for at: Vector2i in treasure:
		var p := to_screen(Vector2(at), rect, centre, zoom, turn)
		var box := Rect2(p - Vector2(r + 1, r + 1), Vector2(2 * r + 3, 2 * r + 3))
		box.position = box.position.clamp(rect.position, rect.end - box.size)
		var c := box.position + Vector2(r + 1, r + 1)
		for ink: Array in [[1, UiStyle.DARK_INK], [0, TREASURE]]:
			for k in range(-r, r + 1):
				for d: Vector2 in [Vector2(k, k), Vector2(k, -k)]:
					canvas.draw_rect(Rect2(c + d - Vector2(ink[0], ink[0]), Vector2(1 + 2 * ink[0], 1 + 2 * ink[0])), ink[1])


## With a compass (set_compass), over a map drawn as draw_ground does: the dots of
## edge_homes kept at the edge, towards them.
func draw_homes(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, turn := 0.0) -> void:
	if not compass or not shows("things"):
		return
	for h: Array in edge_homes(rect, centre, zoom, turn):
		var box := Rect2(h[0].floor() - Vector2(2, 2), Vector2(5, 5))
		box.position = box.position.clamp(rect.position, rect.end - box.size)
		canvas.draw_rect(box, UiStyle.DARK_INK)
		canvas.draw_rect(box.grow(-1), h[1])


## With a compass (set_compass), a wind rose in the top right corner of `rect`, its north
## ray towards the north of a map turned `turn` with the camera, under the marks.
func draw_rose(canvas: CanvasItem, rect: Rect2, turn := 0.0) -> void:
	if not compass or not compass_rose or rect.size.x < ROSE_MIN_SIDE:
		return
	var way := posmod(roundi(turn / TAU * ROSE_TURNS), ROSE_TURNS)
	if not _roses.has(way):
		_roses[way] = ImageTexture.create_from_image(rose_image(TAU * way / ROSE_TURNS))
	canvas.draw_texture(_roses[way], Vector2(rect.end.x - ROSE_SIDE - 1, rect.position.y + 1))


## The wind rose turned `angle` clockwise from north up, ROSE_SIDE pixels a side: four long
## rays and four short ones between them, each a kite halved along its length into a lit and
## a shaded half, laid out pixel by pixel (so it stays pixel art turned any way), outlined
## dark round the outside, a dark dot in the middle.
static func rose_image(angle: float) -> Image:
	var img := Image.create(ROSE_SIDE, ROSE_SIDE, false, Image.FORMAT_RGBA8)
	var mid := (ROSE_SIDE - 1) / 2
	# [tip, a corner of the base, colour] of each half, the short rays first, under the long.
	var halves := []
	for k: int in [1, 3, 5, 7, 0, 2, 4, 6]:
		var long := k % 2 == 0
		var way := Vector2(sin(angle + k * PI / 4.0), -cos(angle + k * PI / 4.0))
		var tip := way * (6.5 if long else 5.0)
		var side := Vector2(-way.y, way.x) * (2.0 if long else 1.4)
		var colors: Array = ROSE_NORTH if k == 0 else ROSE_SOUTH if k == 4 else ROSE_SIDES if long else [ROSE_BETWEEN, ROSE_BETWEEN]
		halves.append([tip, -side, colors[0]])
		halves.append([tip, side, colors[1]])
	for y in ROSE_SIDE:
		for x in ROSE_SIDE:
			var p := Vector2(x - mid, y - mid)
			for h: Array in halves:
				if Geometry2D.point_is_inside_triangle(p, Vector2.ZERO, h[0], h[1]):
					img.set_pixel(x, y, h[2])
	img.set_pixel(mid, mid, UiStyle.DARK_INK)
	var outline := []
	for y in ROSE_SIDE:
		for x in ROSE_SIDE:
			if img.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n := Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < ROSE_SIDE and n.y < ROSE_SIDE and img.get_pixelv(n).a > 0.0:
					outline.append(Vector2i(x, y))
					break
	for o: Vector2i in outline:
		img.set_pixelv(o, UiStyle.DARK_INK)
	return img


## What a compass keeps at the edge of a map drawn as draw_ground does, [where on screen
## (beyond `rect`), colour] each: of each kind of HOME_KINDS with none of the player's
## own things on the map, the nearest one in its mark's colour (none of a kind switched off); the player's own land,
## when none of it is on the map, its nearest post in the land's colour.
func edge_homes(rect: Rect2, centre: Vector2, zoom: float, turn := 0.0) -> Array:
	var nearest := {}
	var seen := {}
	for h: Array in homes:
		if seen.has(h[2]) or not compass_keeps.has(h[2]) or not shows(kind_of_thing(h[1])):
			continue
		var p := to_screen(Vector2(h[0]), rect, centre, zoom, turn)
		if rect.grow(-2).has_point(p):
			seen[h[2]] = true
			nearest.erase(h[2])
			continue
		var d := Vector2(h[0]).distance_squared_to(centre)
		if not nearest.has(h[2]) or d < nearest[h[2]][0]:
			nearest[h[2]] = [d, p, _mark_color(h[1])]
	var land_at := _own_land(rect, centre, zoom, turn) if compass_keeps.has("land") else []
	if not land_at.is_empty():
		nearest["land"] = land_at
	return nearest.values().map(func(n: Array) -> Array: return [n[1], n[2]])


## [distance, where on screen, colour] of the post of the player's own land nearest to
## `centre` when none of their land is on the map, [] when some is or they hold none.
func _own_land(rect: Rect2, centre: Vector2, zoom: float, turn := 0.0) -> Array:
	if land == null:
		return []
	var best := []
	for claim: Dictionary in land.copy.claims.values():
		if not land.own(claim):
			continue
		var c: Vector3i = claim.center
		var p := to_screen(Vector2(c.x, c.z), rect, centre, zoom, turn)
		if rect.has_point(p):
			return []
		var d := Vector2(c.x, c.z).distance_squared_to(centre)
		if best.is_empty() or d < best[0]:
			best = [d, p, land.color(claim)]
	return best


## The bell's mark on the maps (draw_calls): rows of a small bell, `#` the dark outline, `b` its
## bronze, `l` its light side.
const BELL_MARK := ["..###..", ".#lbb#.", ".#lbb#.", ".#lbb#.", "#lbbbb#", "#######", "...#..."]
const BELL_BRONZE := Color("#dbab4c")
const BELL_LIGHT := Color("#f6dc94")
## The waves round a bell on the minimap after a stroke: seconds they run, how many, seconds between
## them, and the radius (pixels) a wave starts at and grows to as it fades.
const RIPPLE_TIME := 2.4
const RIPPLES := 3
const RIPPLE_GAP := 0.5
const RIPPLE_FROM := 4.0
const RIPPLE_TO := 14.0


## Bell rung at `at` (world units) by the player or a teammate: its mark is drawn on the maps,
## kept at the edge, for `seconds` (the bell's `bell.call`), and waves run out of it on the minimap
## for a moment; one rung again keeps it longer and sends new waves.
func call_at(at: Vector3, seconds: float) -> void:
	var cell := Vector2i(floori(at.x / WorldData.CELL), floori(at.z / WorldData.CELL))
	var now := Time.get_ticks_msec() / 1000.0
	calls = calls.filter(func(c: Array) -> bool: return c[0] != cell)
	calls.append([cell, now + seconds, now])
	_top.queue_redraw()
	painted.emit()
	# Drawn again each frame while its waves run (_process).
	set_process(true)
	if is_inside_tree():
		get_tree().create_timer(seconds + 0.1).timeout.connect(_drop_calls)


func _process(_delta: float) -> void:
	_top.queue_redraw()
	var now := Time.get_ticks_msec() / 1000.0
	if team != null and not team.calls.is_empty():
		# A call «Сюда»'s waves, and its going when its time is over.
		var left: int = team.calls.size()
		if team.calls_now().size() != left:
			painted.emit()
		if not team.calls.is_empty():
			return
	if not calls.any(func(c: Array) -> bool: return now - c[2] < RIPPLE_TIME):
		set_process(false)


## A call «Сюда» came or went, or the team's shown markers changed (Team.calls_changed,
## marks_changed): drawn again, and each frame while a call is shown (its waves, its end).
func team_marks_changed() -> void:
	_top.queue_redraw()
	painted.emit()
	if team != null and not team.calls.is_empty():
		set_process(true)


## Draws the calls «Сюда» of the team (Team.calls) over a map drawn as draw_ground does, kept at
## the edge while beyond it, `px` pixels a pixel of the mark, with their waves for a moment after
## each came; with `names`, the caller's name under the mark.
func draw_heres(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, px := 1, turn := 0.0,
		names := false) -> void:
	if team == null or not shows("mates"):
		return
	var now := Time.get_ticks_msec() / 1000.0
	for c: Array in team.calls:
		var box := TeamMarksDraw.draw_here(canvas, rect, to_screen(Vector2(c[2]), rect, centre, zoom, turn), px, now - c[4])
		if names and c[1] != "":
			draw_name(canvas, rect, c[1], Vector2(box.get_center().x, box.end.y + 1 + UiStyle.FONT_SIZE), UiStyle.TEAM, [], true)


## Draws the markers the teammates show the team (Team.marks) over a map drawn as draw_ground
## does: on the whole map (`pins`) as pins with a corner of the team's colour, the marker's name
## with its owner's under it from zoom `names` on; on the minimap as pictures kept at the edge.
func draw_team_markers(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, pins := false, turn := 0.0,
		names := INF, taken: Array = []) -> void:
	if team == null or not shows("markers"):
		return
	for m: Array in team.marks:
		var p := to_screen(Vector2(m[2]), rect, centre, zoom, turn)
		var box := TeamMarksDraw.draw_shared(canvas, rect, p, Markers.COLORS[m[3]][1], m[4], pins)
		if pins and box.has_area() and zoom >= names:
			var text: String = m[1] if m[5] == "" else Lang.f("[shared_marker_name]", [m[5], m[1]])
			draw_name(canvas, rect, text, Vector2(p.x, p.y + 2 + UiStyle.FONT_SIZE), UiStyle.TEAM, taken)


## Forgets the bells whose time on the maps is over (call_at).
func _drop_calls() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var left := calls.filter(func(c: Array) -> bool: return c[1] > now)
	if left.size() != calls.size():
		calls = left
		_top.queue_redraw()
		painted.emit()


## Draws the bells rung (call_at) over a map drawn as draw_ground does: a small bronze bell, kept
## at the edge while beyond it, `px` pixels a pixel of it; with `waves`, light rings running out of it
## and fading for RIPPLE_TIME after a stroke (the minimap), cut at the map's edge.
func draw_calls(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, px := 1, turn := 0.0, waves := false) -> void:
	if not shows("bells"):
		return
	var n: int = BELL_MARK.size()
	var now := Time.get_ticks_msec() / 1000.0
	for c: Array in calls:
		var p := to_screen(Vector2(c[0]), rect, centre, zoom, turn)
		var box := Rect2((p - Vector2(n, n) * px * 0.5).floor(), Vector2(n, n) * px)
		box.position = box.position.clamp(rect.position, rect.end - box.size)
		var since: float = now - c[2]
		if waves and since < RIPPLE_TIME:
			var mid := (box.position + box.size * 0.5).floor()
			for k in RIPPLES:
				var t := (since - k * RIPPLE_GAP) / (RIPPLE_TIME - (RIPPLES - 1) * RIPPLE_GAP)
				if t < 0.0 or t >= 1.0:
					continue
				var color := Color(BELL_LIGHT, 0.9 * (1.0 - t))
				for q: Vector2i in TeamMarksDraw.ring_pixels(roundi(lerpf(RIPPLE_FROM, RIPPLE_TO, t))):
					var at := mid + Vector2(q)
					if rect.has_point(at):
						canvas.draw_rect(Rect2(at, Vector2.ONE), color)
		for y in n:
			var row: String = BELL_MARK[y]
			for x in row.length():
				var ch := row[x]
				if ch == ".":
					continue
				var color := UiStyle.DARK_INK if ch == "#" else (BELL_LIGHT if ch == "l" else BELL_BRONZE)
				canvas.draw_rect(Rect2(box.position + Vector2(x, y) * px, Vector2(px, px)), color)


## The colour of item `id`'s mark: the mean of its picture's pixels (from the
## picture's rows: reading a texture back is slow in the browser).
func _mark_color(id: String) -> Color:
	if id == Items.SACK:
		return UiStyle.DANGER
	if not _mark_colors.has(id):
		_mark_colors[id] = ItemIcons.colour_of(id, UiStyle.INK)
	return _mark_colors[id]


## The colour of ground whose top is material `m` on the map.
func ground_color(m: int) -> Color:
	if not colors.has(m):
		colors[m] = PixelTextures.tint(m).lightened(0.08)
	return colors[m]


## The way the camera looks (up on the screen) when it is turned: the map turns so that
## it is up (turn).
func set_view_up(up: Vector2) -> void:
	if not up.is_equal_approx(view_up):
		view_up = up
		# The ground round the player is drawn as wide as the map's diagonal: turned, it
		# needs no new drawing, only the marks over it.
		for l: MapFrame.Layer in [_ground, _sky, _land]:
			place_turning(l, Rect2(FRAME, FRAME, side, side), turn())
		_top.queue_redraw()


func set_player(cell: Vector2i) -> void:
	if cell != player_cell:
		player_cell = cell
		redraw()


## The player stands on `level` at column `cell` of world `w`: in a cave the maps show the caves seen round
## them (CaveMap.look), else the land.
func set_level(w: WorldData, cell: Vector2i, level: int) -> void:
	var now := CaveMap.in_cave(w, cell.x, level, cell.y)
	if now:
		caves.look(w, cell.x, level, cell.y)
	if now != underground or (now and level != player_level):
		underground = now
		player_level = level
		redraw()
		painted.emit()


## Where column `cell` falls on a map drawn in `rect` (see draw_ground).
static func to_screen(cell: Vector2, rect: Rect2, centre: Vector2, zoom: float, turn := 0.0) -> Vector2:
	return (rect.get_center() + ((cell - centre) / STEP * zoom).rotated(turn)).floor()


## The column under point `p` of a map drawn in `rect` (see draw_ground).
static func to_cell(p: Vector2, rect: Rect2, centre: Vector2, zoom: float, turn := 0.0) -> Vector2:
	return centre + ((p - rect.get_center()) / zoom * STEP).rotated(-turn)


## Draws the explored ground on `canvas` (a ground layer) inside `rect` (its UI
## pixels), the column `centre` (in cells, may be fractional) in the middle, `zoom` UI
## pixels per map pixel.
func draw_ground(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float) -> void:
	var m := canvas.material as ShaderMaterial
	if m != null:
		m.set_shader_parameter("cave", underground)
		m.set_shader_parameter("level", float(player_level))
	var span := REGION * WorldData.CHUNK
	var mid := rect.get_center()
	# The regions the rectangle shows.
	var half := rect.size * 0.5 / zoom * STEP
	var from := Vector2i(((centre - half) / span).floor())
	var to := Vector2i(((centre + half) / span).floor())
	for rz in range(from.y, to.y + 1):
		for rx in range(from.x, to.x + 1):
			var r: Dictionary = regions.get(Vector2i(rx, rz), {})
			if r.is_empty() or r.texture == null:
				continue
			var at := (mid + (Vector2(rx, rz) * span - centre) / STEP * zoom).floor()
			var full := Rect2(at, Vector2(REGION_PX, REGION_PX) * zoom)
			var shown := full.intersection(rect)
			if shown.size.x <= 0.0 or shown.size.y <= 0.0:
				continue
			canvas.draw_texture_rect_region(r.texture, shown, Rect2((shown.position - at) / zoom, shown.size / zoom))
	if underground:
		caves.draw(canvas, rect, centre, zoom, STEP, player_level)


## Draws the banners (banners) standing on land claimed over a map drawn as draw_ground does: a dark pole and a
## cloth to the east in the colour of the land's owner (Land.color), outlined dark, its foot at the banner's cell;
## `size` pixels a step (2 on the big map). One on no land is a plain dot.
func draw_banners(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, size := 1, turn := 0.0) -> void:
	if land == null:
		return
	for c: Vector3i in banners:
		var claim: Dictionary = land.copy.claim_at(c)
		var was: int = seen.color_at(c) if seen != null and claim.is_empty() else -1
		var foot := to_screen(Vector2(c.x, c.z) + Vector2(0.5, 0.5), rect, centre, zoom, turn).floor()
		var k := float(size)
		var box := Rect2(foot + Vector2(-1, -6) * k, Vector2(6, 7) * k)
		if not rect.encloses(box):
			continue
		if claim.is_empty() and was < 0:
			canvas.draw_rect(Rect2(foot - Vector2(2, 2), Vector2(5, 5)), UiStyle.DARK_INK)
			canvas.draw_rect(Rect2(foot - Vector2(1, 1), Vector2(3, 3)), UiStyle.INK)
			continue
		# The outline: round the pole and round the cloth, then the pole and the cloth.
		canvas.draw_rect(Rect2(foot + Vector2(-1, -6) * k, Vector2(3, 7) * k), UiStyle.DARK_INK)
		canvas.draw_rect(Rect2(foot + Vector2(0, -6) * k, Vector2(6, 4) * k), UiStyle.DARK_INK)
		canvas.draw_rect(Rect2(foot + Vector2(0, -5) * k, Vector2(1, 6) * k), UiStyle.DARK_INK.lightened(0.25))
		canvas.draw_rect(Rect2(foot + Vector2(1, -5) * k, Vector2(4, 2) * k),
			land.color(claim) if was < 0 else UiStyle.LAND_COLORS[was])


## Draws the border of the peaceful circle round the start (Land.peace) over a map drawn as draw_ground does: a
## thin light ring.
func draw_peace(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float) -> void:
	if land == null or not land.peace.on() or not shows("land"):
		return
	var r: float = land.peace.radius()
	var was := Vector2.INF
	var points := maxi(16, ceili(TAU * r / STEP * zoom * 1.2))
	for i in points:
		var p := to_screen(land.peace.spots[0] + Vector2.from_angle(TAU * i / points) * r, rect, centre, zoom)
		if p != was and rect.has_point(p):
			canvas.draw_rect(Rect2(p, Vector2.ONE), Color(UiStyle.INK, 0.9))
		was = p


## Draws the land claimed over a map drawn as draw_ground does: each square of the
## player's own (or their team's) land and of others' land on explored ground shaded
## in its owner's colour, its edges brighter; others' as earlier visits saw it where nothing is told since (`seen`).
func draw_land(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float) -> void:
	if land == null or not shows("land"):
		return
	if seen != null and not seen.land.is_empty():
		_draw_seen_land(canvas, rect, centre, zoom)
	if land.copy.squares.is_empty():
		return
	var squares: Dictionary = land.copy.squares
	var claims: Dictionary = land.copy.claims
	var px := maxf(1.0, zoom)
	var own := {}
	for sq: Vector2i in squares:
		var id: int = squares[sq]
		var claim: Dictionary = claims.get(id, {})
		if claim.is_empty():
			continue
		var cell := Vector2(sq * 2)
		var p := to_screen(cell, rect, centre, zoom)
		var box := Rect2(p, Vector2(px, px))
		if not rect.intersects(box):
			continue
		if not own.has(id):
			own[id] = land.own(claim)
		if not own[id] and not has_chunk(Vector2i(floori(cell.x / WorldData.CHUNK), floori(cell.y / WorldData.CHUNK))):
			continue
		var color: Color = land.color(claim)
		var edge := false
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if squares.get(sq + d, 0) != id:
				edge = true
				break
		canvas.draw_rect(box.intersection(rect), Color(color, 0.95 if edge else 0.4))


## The land of others as earlier visits saw it (Seen), a chunk out of the map's rectangle passed over whole.
func _draw_seen_land(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float) -> void:
	var told: Dictionary = land.copy.squares
	var px := maxf(1.0, zoom)
	var side := Vector2(CHUNK_PX, CHUNK_PX) * zoom + Vector2(px, px)
	for key: Vector2i in seen.land:
		if not rect.intersects(Rect2(to_screen(Vector2(key * WorldData.CHUNK), rect, centre, zoom), side)):
			continue
		var squares: Dictionary = seen.land[key]
		for sq: Vector2i in squares:
			var id: int = squares[sq]
			var color: int = seen.color_of(id)
			if color < 0 or told.has(sq):
				continue
			var box := Rect2(to_screen(Vector2(sq * 2), rect, centre, zoom), Vector2(px, px))
			if not rect.intersects(box):
				continue
			var edge := false
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if squares.get(sq + d, 0) != id and told.get(sq + d, seen.claim_on(sq + d)) != id:
					edge = true
					break
			canvas.draw_rect(box.intersection(rect), Color(UiStyle.LAND_COLORS[color], 0.95 if edge else 0.4))


## Draws the trail (Trail) over a map drawn as draw_ground does, unturned (the minimap's layer turns itself): squares
## of the map's own pixels (a pixel for STEP cells, `zoom` UI pixels a side, on the ground's grid) in TRAIL, a faint
## dark pixel under each, fading from the newest to the oldest in TRAIL_BANDS steps. Without a compass only the last
## TRAIL_BARE seconds, dotted (Trail.dash); with one as long as the longest the compasses in the bag keep
## (compass_trail), whole. The pixels are laid by Trail as the trail grows and moved onto the map here by a transform
## over the whole array (in the engine, not one by one).
func draw_trail(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float) -> void:
	if trail == null or trail.cells.is_empty() or not shows("trail"):
		return
	var dots := not compass
	var runs: Array = trail.runs(TRAIL_BANDS, TRAIL_BARE if dots else compass_trail, dots)
	var t := Transform2D(0.0, Vector2(zoom, zoom), 0.0, (rect.get_center() - centre / STEP * zoom).floor())
	var under := Transform2D(0.0, Vector2(zoom, zoom), 0.0, t.origin + Vector2(0.0, zoom))
	for ink in 2:
		for run: Array in runs:
			var a: float = lerpf(1.0, TRAIL_OLDEST, run[1])
			if ink == 0:
				canvas.draw_multiline(under * (run[0] as PackedVector2Array), Color(UiStyle.DARK_INK, 0.5 * a), zoom)
			else:
				canvas.draw_multiline(t * (run[0] as PackedVector2Array), Color(TRAIL, a), zoom)


## Draws the marks of the things placed and the sacks over a map drawn as draw_ground
## does, as pictures with `pictures`.
func draw_marks(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, pictures := false, turn := 0.0) -> void:
	# Pictures overlap, the later on top, and part when the map is zoomed in. Dots of
	# things side by side share their dark outline: the outlines go first, then the
	# dots, so none hides another whole (the sacks, last, on top). A sack beyond the
	# edge is drawn at the edge, towards it.
	var dots: Array = []
	for m: Array in marks:
		var p := to_screen(Vector2(m[0]), rect, centre, zoom, turn)
		var sack: bool = m[1] == Items.SACK
		if m.size() > 2:
			if not shows(kind_of_mark(m)):
				continue
		else:
			if not _mark_kinds.has(m[1]):
				_mark_kinds[m[1]] = kind_of_mark(m)
			if not shows(_mark_kinds[m[1]]):
				continue
		var tex: Texture2D = null
		if pictures:
			tex = ItemIcons.picture("sack") if sack else ItemIcons.of_item(m[1])
			if tex == null:
				continue
		var box := picture_box(p, tex, rect, m.size() > 2 and m[2]) if pictures else Rect2(p - Vector2(2, 2), Vector2(5, 5))
		if not pictures and m.size() > 2 and m[2] and not rect.encloses(box):
			box.position = box.position.clamp(rect.position, rect.end - box.size)
		if not rect.encloses(box):
			continue
		canvas.draw_rect(box, UiStyle.DARK_INK)
		if pictures:
			canvas.draw_texture(tex, box.position + Vector2(1, 1))
		else:
			dots.append([box.grow(-1), _mark_color(m[1])])
	for d: Array in dots:
		canvas.draw_rect(d[0], d[1])
	if shows("land"):
		draw_banners(canvas, rect, centre, zoom, 2 if pictures else 1, turn)


## The box of picture `tex` of a mark at point `p` of a map drawn in `rect`; `kept`: at the edge while beyond it.
static func picture_box(p: Vector2, tex: Texture2D, rect: Rect2, kept: bool) -> Rect2:
	var box := Rect2(p - (tex.get_size() * 0.5).floor() - Vector2(1, 1), tex.get_size() + Vector2(2, 2))
	if kept and not rect.encloses(box):
		box.position = box.position.clamp(rect.position, rect.end - box.size)
	return box


## The box of the sack's picture in column `cell` (draw_marks with `pictures`).
func sack_box(cell: Vector2i, rect: Rect2, centre: Vector2, zoom: float) -> Rect2:
	return picture_box(to_screen(Vector2(cell), rect, centre, zoom), ItemIcons.picture("sack"), rect, true)


## The words under the pictures of one's own sacks: `sacks` are [column, words] each (MapView, SackWay). They are
## never left out for another text; `taken` gets each.
func draw_sack_words(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, sacks: Array, taken: Array) -> void:
	if not shows("sacks"):
		return
	for s: Array in sacks:
		var box := sack_box(s[0], rect, centre, zoom)
		var y := box.end.y + UiStyle.FONT_SIZE + 2
		draw_name(canvas, rect, s[1], Vector2(box.get_center().x, y if y <= rect.end.y - 2 else box.position.y - 4),
			UiStyle.INK, taken, true)


## The walk to a marker far off (walk_goal): a dotted line from the player towards it, every WALK_DOTS pixels a
## pixel of the accent outlined dark, to the edge of `rect` while beyond it.
func draw_walk(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, turn := 0.0) -> void:
	if not walk_goal.is_finite():
		return
	var a := to_screen(Vector2(player_cell), rect, centre, zoom, turn)
	var b := to_screen(walk_goal, rect, centre, zoom, turn)
	var inner := rect.grow(-2)
	var dir := a.direction_to(b)
	for i in range(2, floori(a.distance_to(b) / WALK_DOTS) + 1):
		var p := (a + dir * i * WALK_DOTS).floor()
		if not inner.has_point(p):
			if i > 2:
				break
			continue
		canvas.draw_rect(Rect2(p - Vector2.ONE, Vector2(3, 3)), Color(UiStyle.DARK_INK, 0.7))
		canvas.draw_rect(Rect2(p, Vector2.ONE), UiStyle.ACCENT)


## The kind of MapLayers.KINDS mark `m` of `marks` is: a sack, a raft or a boat on the water, or what the thing
## placed is (kind_of_thing).
static func kind_of_mark(m: Array) -> String:
	if m[1] == Items.SACK:
		return "sacks"
	return "boats" if m.size() > 2 else kind_of_thing(m[1])


## The kind of MapLayers.KINDS a thing of item `id` set down is: a cross where a player died (`grave`), a beast's lair
## (`lair`), a post of claimed land (`claims`), a sign (`sign_lines`), a part of a building or a fence («parts»), what
## a home is found by («things»: a bed, a fire, whatever stores, a station something is made at, a bell, a zip line's
## post, a wreck), and all the rest («decor»: furniture, what hangs on walls, a scarecrow, a well).
static func kind_of_thing(id: String) -> String:
	var item := Items.get_item(id)
	if item.get("grave", false):
		return "graves"
	if item.get("lair", false):
		return "lairs"
	if item.get("claims", false):
		return "land"
	if int(item.get("sign_lines", 0)) > 0:
		return "signs"
	for part: String in ["door", "window", "steps", "fence", "ladder"]:
		if item.get(part, false):
			return "parts"
	if home_kind(id) in ["bed", "fire", "chest"] or item.get("bell", {}).get("reach", 0.0) > 0.0 or int(item.get("zip_high", 0)) > 0 \
			or item.get("wreck", false) or Crafting.works_at(id):
		return "things"
	return "decor"


## Draws the markers over a map drawn as draw_ground does: dots kept at the edge (a marker
## with a picture: the picture in its colour), or (`flags`) pins with the picture on them
## (a flag for one without) left out beyond it, the marker `lit` outlined in the accent;
## with `names` (a float: the least zoom they show at, or always for `lit`) a marker's name
## under its pin, left out where it would cover a text in `taken` (Rect2s, its own added).
func draw_markers(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, flags := false, lit := -1, turn := 0.0,
		names := INF, taken: Array = []) -> void:
	if markers == null or not shows("markers"):
		return
	for i in markers.list.size():
		var m: Dictionary = markers.list[i]
		var p := to_screen(Vector2(m.cell), rect, centre, zoom, turn)
		var color := Markers.color_of(m)
		if flags:
			var box := Rect2(p.x - 1, p.y - 11, 9, 12)
			if m.icon != "":
				var tex := Markers.pin_image(m.icon, color, i == lit)
				box = Rect2(Vector2(p.x - floorf(tex.get_width() * 0.5), p.y - tex.get_height() + 1), tex.get_size())
				if not rect.encloses(box):
					continue
				canvas.draw_texture(tex, box.position)
			else:
				if not rect.encloses(box):
					continue
				var ink := UiStyle.ACCENT if i == lit else UiStyle.DARK_INK
				# A pole from the spot up, the flag on its right, a dark outline round both.
				canvas.draw_rect(Rect2(p.x - 1, p.y - 11, 3, 12), ink)
				canvas.draw_rect(Rect2(p.x + 1, p.y - 11, 7, 6), ink)
				canvas.draw_rect(Rect2(p.x, p.y - 10, 1, 10), UiStyle.INK)
				canvas.draw_rect(Rect2(p.x + 1, p.y - 10, 6, 4), color)
				canvas.draw_rect(Rect2(p.x + 1, p.y - 7, 6, 1), color.darkened(0.3))
			if m.get("shared", false):
				# Seen by the team (the map's «Видна команде»).
				TeamMarksDraw.draw_corner(canvas, box)
			if m.name != "" and (zoom >= names or i == lit):
				draw_name(canvas, rect, m.name, Vector2(p.x, p.y + 2 + UiStyle.FONT_SIZE), UiStyle.INK, taken, i == lit)
		elif m.icon != "":
			var tex := Markers.dot_image(m.icon, color)
			var box := Rect2(p - (tex.get_size() * 0.5).floor(), tex.get_size())
			box.position = box.position.clamp(rect.position, rect.end - box.size)
			canvas.draw_texture(tex, box.position)
		else:
			# A diamond, not a square like the things placed.
			var box := Rect2(p - Vector2(3, 3), Vector2(7, 7))
			box.position = box.position.clamp(rect.position, rect.end - box.size)
			var c := box.position + Vector2(3, 3)
			for y in range(-3, 4):
				var half := 3 - absi(y)
				canvas.draw_rect(Rect2(c.x - half, c.y + y, 2 * half + 1, 1), UiStyle.DARK_INK)
				if half > 0 and absi(y) < 3:
					canvas.draw_rect(Rect2(c.x - half + 1, c.y + y, 2 * half - 1, 1), color)


## The places discovered (PlaceMarks.shown) inside `rect`: as pins with their names under them
## from zoom `names` when `pins` (the whole map; place `lit` [kind, x, z] outlined in the
## accent, its name always), else as their pictures (the minimap); over them the marks of the rare phenomena
## that run (PlaceMarks.running).
func draw_places(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, pins := false, lit: Array = [],
		turn := 0.0, names := INF, taken: Array = []) -> void:
	if not shows("places"):
		return
	for pl: Array in PlaceMarks.shown(knowledge, markers):
		var p := to_screen(Vector2(pl[1], pl[2]), rect, centre, zoom, turn)
		var picture := Places.landmark(pl[0])
		var is_lit := pl == lit
		var color := markers.place_color(pl) if markers != null else -1
		var tex := PlaceMarks.pin_image(picture, color, is_lit) if pins else PlaceMarks.dot_image(picture, color)
		var box := Rect2(Vector2(p.x - floorf(tex.get_width() * 0.5), p.y - tex.get_height() + 1), tex.get_size()) \
				if pins else Rect2(p - (tex.get_size() * 0.5).floor(), tex.get_size())
		if not rect.encloses(box):
			continue
		canvas.draw_texture(tex, box.position)
		if pins and (zoom >= names or is_lit):
			draw_name(canvas, rect, place_name(pl), Vector2(p.x, p.y + 2 + UiStyle.FONT_SIZE), UiStyle.INK,
				taken, is_lit)
	for m: Array in PlaceMarks.running(knowledge, calendar):
		var p := to_screen(Vector2(m[1], m[2]), rect, centre, zoom, turn)
		var tex := PlaceMarks.live_image(m[0].mark, pins)
		var size := tex.get_size()
		var box := Rect2(p - (Vector2(floorf(size.x * 0.5), size.y - 1.0) if pins else (size * 0.5).floor()), size)
		if not rect.encloses(box):
			continue
		canvas.draw_texture(tex, box.position)
		if pins and zoom >= names:
			draw_name(canvas, rect, Lang.t(m[0].title), Vector2(p.x, p.y + 2 + UiStyle.FONT_SIZE), UiStyle.INK, taken)
	for c: Array in PlaceMarks.circles(calendar):
		_draw_circle(canvas, rect, centre, zoom, c, pins, turn, taken)


## The dashed ring of `circle` (PlaceMarks.circles), what fell from the sky lying somewhere in it: its picture in the middle,
## kept at the edge of the minimap while it is beyond it, on the whole map (`pins`) with its name under it.
func _draw_circle(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, circle: Array, pins: bool, turn: float, taken: Array) -> void:
	var r: Dictionary = circle[0]
	var points := maxi(24, ceili(TAU * r.circle / STEP * zoom * 0.8))
	var dots := PackedVector2Array()
	for i in points:
		if i % RING_DASH.y < RING_DASH.x:
			var p := to_screen(circle[1] + Vector2.from_angle(TAU * i / points) * r.circle, rect, centre, zoom, turn)
			if rect.has_point(p) and (dots.is_empty() or dots[-1] != p):
				dots.append(p)
	for p in dots:
		canvas.draw_rect(Rect2(p - Vector2.ONE, Vector2(4, 4)).intersection(rect), Color(UiStyle.DARK_INK, 0.55))
	for p in dots:
		canvas.draw_rect(Rect2(p, Vector2(2, 2)).intersection(rect), PlaceMarks.LIVE)
	var tex := PlaceMarks.live_image(r.get("mark", ""), false)
	var mid := to_screen(circle[1], rect, centre, zoom, turn)
	var box := Rect2(mid - (tex.get_size() * 0.5).floor(), tex.get_size())
	if not pins:
		box.position = box.position.clamp(rect.position, rect.end - box.size)
	elif not rect.encloses(box):
		return
	canvas.draw_texture(tex, box.position)
	if pins:
		draw_name(canvas, rect, Lang.t(r.title), Vector2(mid.x, box.end.y + 2 + UiStyle.FONT_SIZE), UiStyle.INK, taken)


## The name of place `pl` ([kind, x, z]): the one the player gave it, else its own.
func place_name(pl: Array) -> String:
	var given: String = markers.place_name(pl) if markers != null else ""
	return given if given != "" else Lang.t(Places.title(pl[0]))


## The place discovered whose pin on the whole map (draw_places with `pins`) is under `at`,
## [] for none.
func place_at(at: Vector2, rect: Rect2, centre: Vector2, zoom: float) -> Array:
	if not shows("places"):
		return []
	var shown := PlaceMarks.shown(knowledge, markers)
	for i in range(shown.size() - 1, -1, -1):
		var p := to_screen(Vector2(shown[i][1], shown[i][2]), rect, centre, zoom)
		if Rect2(p.x - 7, p.y - 16, 15, 17).has_point(at):
			return shown[i]
	return []


## Draws the deposits seen (their things' pictures) on a map drawn as draw_ground does, one in another's place left out; on
## the minimap only the kind looked for (`find`).
func draw_deposits(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, whole := false, lit := {}, turn := 0.0) -> void:
	_deposit_boxes = [] if whole else _deposit_boxes
	if deposits == null or (find == "" and not (whole and shows("deposits"))):
		return
	var drawn: Array[Rect2] = []
	for m: Dictionary in deposits.marks():
		var is_lit: bool = m == lit
		if find != "" and m.item != find and not is_lit:
			continue
		if find == "" and zoom < DEPOSIT_ZOOM and not is_lit and deposits.is_common(m.item):
			continue
		var p := to_screen(Vector2(m.cell.x, m.cell.z), rect, centre, zoom, turn)
		if not rect.has_point(p):
			continue
		var tex: Texture2D = ItemIcons.of_item(m.item)
		if tex == null:
			continue
		var box := Rect2(p - (tex.get_size() * 0.5).floor(), tex.get_size())
		if not rect.encloses(box) or not is_lit and drawn.any(func(r: Rect2) -> bool: return r.grow(-2).intersects(box)):
			continue
		drawn.append(box)
		if is_lit:
			canvas.draw_rect(box.grow(2), UiStyle.ACCENT, false, 1.0)
		canvas.draw_texture(tex, box.position)
		if whole:
			_deposit_boxes.append([box, m])


## The names of the deposits drawn on the whole map (draw_deposits), or how far each of the kind looked for is.
func draw_deposit_names(canvas: CanvasItem, rect: Rect2, zoom: float, taken: Array) -> void:
	if find == "" and zoom < DEPOSIT_ZOOM:
		return
	for d: Array in _deposit_boxes:
		var c := Vector2(d[1].cell.x, d[1].cell.z)
		var text := Lang.t(Items.title(d[1].item)) if find == "" else Measure.distance(c.distance_to(Vector2(player_cell)) * WorldData.CELL)
		draw_name(canvas, rect, text, Vector2(d[0].get_center().x, d[0].end.y + UiStyle.FONT_SIZE - 1), UiStyle.INK, taken)


## The deposit drawn on the whole map under `at`, {} for none.
func deposit_at(at: Vector2) -> Dictionary:
	for d: Array in _deposit_boxes:
		if d[0].has_point(at):
			return d[1]
	return {}


## Text `text` outlined dark, its baseline's middle at `at`, kept inside `rect` across; left
## out where it would cover a text in `taken` (unless `always`), and added to it.
static func draw_name(canvas: CanvasItem, rect: Rect2, text: String, at: Vector2, color: Color, taken: Array,
		always := false) -> void:
	var w := UiStyle.text_width(text)
	var x := clampf(floorf(at.x - w * 0.5), rect.position.x + 2, rect.end.x - w - 2)
	if at.y > rect.end.y - 2:
		return
	var box := Rect2(x - 2, at.y - UiStyle.FONT_SIZE - 1, w + 4, UiStyle.FONT_SIZE + 4)
	if not always and taken.any(func(r: Rect2) -> bool: return r.intersects(box)):
		return
	taken.append(box)
	var font := UiStyle.font()
	canvas.draw_string_outline(font, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, 4,
		UiStyle.DARK_INK)
	canvas.draw_string(font, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, color)


## Draws the first line of each sign written (signs) over its mark on a map drawn as draw_ground does, on a plate
## like a sign's, left out where it would cover another (`taken`, Rect2s, gets each plate); the marks are drawn
## already (draw_marks).
func draw_signs(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, taken: Array = []) -> void:
	if not shows("signs"):
		return
	var font := UiStyle.font()
	for s: Array in signs:
		var p := to_screen(Vector2(s[0]), rect, centre, zoom)
		var text := first_line(s[1])
		var w := UiStyle.text_width(text)
		var plate := Rect2(floorf(p.x - w * 0.5) - 3, p.y - 10 - UiStyle.FONT_SIZE - 5, w + 6, UiStyle.FONT_SIZE + 5)
		if not rect.encloses(plate) or taken.any(func(r: Rect2) -> bool: return r.intersects(plate)):
			continue
		taken.append(plate)
		canvas.draw_rect(plate, UiStyle.DARK_INK)
		canvas.draw_rect(plate.grow(-1), SIGN_PLATE)
		canvas.draw_string(font, Vector2(plate.position.x + 3, plate.end.y - 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			UiStyle.FONT_SIZE, UiStyle.INK)


## The first line of sign text `text` in the language in use (Lang.written), with "…" when more lines follow.
static func first_line(text: String) -> String:
	var lines := Lang.written(text).split("\n", false)
	if lines.is_empty():
		return ""
	return lines[0] + (" …" if lines.size() > 1 else "")


## The sign written whose mark is under point `p` of a map drawn as draw_ground does, as [column, text]; [] for none.
func sign_at(p: Vector2, rect: Rect2, centre: Vector2, zoom: float) -> Array:
	if not shows("signs"):
		return []
	for s: Array in signs:
		var at := to_screen(Vector2(s[0]), rect, centre, zoom)
		if Rect2(at - Vector2(8, 16), Vector2(16, 20)).has_point(p):
			return s
	return []


## Draws the player's teammates over a map drawn as draw_ground does: a round dot of the
## team's colour, `r` pixels round its middle, ringed light and outlined dark so it shows
## on the green of the woods too, kept at the edge while they are beyond it; with
## `names`, a member's name under the dot when it is inside. The sacks of their deaths go
## first, under them (draw_mate_sacks).
func draw_mates(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, names := false, r := 1.0, turn := 0.0) -> void:
	if team == null:
		return
	if shows("sacks"):
		draw_mate_sacks(canvas, rect, centre, zoom, names, turn)
	if not shows("mates"):
		return
	for m: Array in team.mates:
		var p := to_screen(Vector2(m[2]), rect, centre, zoom, turn)
		var box := Rect2(p - Vector2(r + 2, r + 2), Vector2(2 * r + 5, 2 * r + 5))
		var inside := rect.encloses(box)
		box.position = box.position.clamp(rect.position, rect.end - box.size)
		# Each ring with its corners cut, the team's colour in the middle.
		for ring: Array in [[0, UiStyle.DARK_INK], [1, UiStyle.INK]]:
			var b := box.grow(-ring[0])
			canvas.draw_rect(b.grow_individual(-1, 0, -1, 0), ring[1])
			canvas.draw_rect(b.grow_individual(0, -1, 0, -1), ring[1])
		canvas.draw_rect(box.grow(-2), UiStyle.TEAM)
		if not names or not inside:
			continue
		var font := UiStyle.font()
		var text: String = m[1]
		var w := UiStyle.text_width(text)
		var at := Vector2(floorf(box.get_center().x - w * 0.5), box.end.y + UiStyle.FONT_SIZE)
		if at.y > rect.end.y - 2:
			at.y = box.position.y - 3
		canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, 4, UiStyle.DARK_INK)
		canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.TEAM)


## Draws the sacks of the teammates' deaths (Team.sacks) as the player's own are drawn
## (draw_marks), outlined in the team's colour and kept at the edge while beyond it; on the
## whole map (`pictures`) the sack's picture with the teammate's name under it when inside.
func draw_mate_sacks(canvas: CanvasItem, rect: Rect2, centre: Vector2, zoom: float, pictures := false, turn := 0.0) -> void:
	var tex: Texture2D = ItemIcons.picture("sack") if pictures else null
	for m: Array in team.sacks:
		var p := to_screen(Vector2(m[2]), rect, centre, zoom, turn)
		var box := Rect2(p - Vector2(3, 3), Vector2(7, 7))
		if tex != null:
			box = Rect2(p - (tex.get_size() * 0.5).floor() - Vector2(2, 2), tex.get_size() + Vector2(4, 4))
		var inside := rect.encloses(box)
		box.position = box.position.clamp(rect.position, rect.end - box.size)
		canvas.draw_rect(box, UiStyle.DARK_INK)
		canvas.draw_rect(box.grow(-1), UiStyle.TEAM)
		if tex != null:
			canvas.draw_rect(box.grow(-2), UiStyle.DARK_INK)
			canvas.draw_texture(tex, box.position + Vector2(2, 2))
		else:
			canvas.draw_rect(box.grow(-2), UiStyle.DANGER)
		if not pictures or not inside:
			continue
		var font := UiStyle.font()
		var text: String = m[1]
		var at := Vector2(floorf(box.get_center().x - UiStyle.text_width(text) * 0.5), box.end.y + UiStyle.FONT_SIZE)
		canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, 4, UiStyle.DARK_INK)
		canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.TEAM)


## Like a kit button: the map opens when the finger comes up over the minimap; a press
## that is dragged off it and released outside opens nothing.
func _gui_input(event: InputEvent) -> void:
	var is_press: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			or event is InputEventScreenTouch
	if not is_press:
		return
	if event.pressed:
		_held = true
		accept_event()
	elif _held:
		_held = false
		if Rect2(Vector2.ZERO, size).has_point(event.position):
			open_map.emit()
		accept_event()


## In the frame of the panels and buttons beside it: the map sunk into it like a slot
## with rounded corners (the ground over it, see _ground), shaded along the top and
## left.
func _draw() -> void:
	draw_style_box(_frame, Rect2(Vector2.ZERO, size))
	var inner := Rect2(FRAME, FRAME, side, side)
	MapFrame.round_rect(self, inner.grow(1), UiStyle.EDGE, CORNER + 1)
	MapFrame.round_rect(self, inner, UNSEEN, CORNER)


## Over the ground: the marks, the markers, the teammates, the bells rung, the shade of the slot's top and left, and
## the player an amber dot outlined dark in the middle.
func _draw_top(l: Control) -> void:
	var inner := Rect2(Vector2.ZERO, l.size)
	var t := turn()
	draw_rose(l, inner, t)
	draw_walk(l, inner, Vector2(player_cell), 1.0, t)
	draw_marks(l, inner, Vector2(player_cell), 1.0, false, t)
	draw_deposits(l, inner, Vector2(player_cell), 1.0, false, {}, t)
	draw_places(l, inner, Vector2(player_cell), 1.0, false, [], t)
	draw_markers(l, inner, Vector2(player_cell), 1.0, false, -1, t)
	draw_treasure(l, inner, Vector2(player_cell), 1.0, 3, t)
	draw_team_markers(l, inner, Vector2(player_cell), 1.0, false, t)
	draw_mates(l, inner, Vector2(player_cell), 1.0, false, 1.0, t)
	draw_homes(l, inner, Vector2(player_cell), 1.0, t)
	draw_calls(l, inner, Vector2(player_cell), 1.0, 1, t, true)
	draw_heres(l, inner, Vector2(player_cell), 1.0, 1, t)
	l.draw_rect(Rect2(CORNER, 0, side - 2 * CORNER, 1), UiStyle.WELL_SHADE)
	l.draw_rect(Rect2(0, CORNER, 1, side - 2 * CORNER), UiStyle.WELL_SHADE)
	var mid := (inner.size * 0.5).floor()
	l.draw_rect(Rect2(mid - Vector2(2, 2), Vector2(5, 5)), UiStyle.EDGE)
	l.draw_rect(Rect2(mid - Vector2(1, 1), Vector2(3, 3)), UiStyle.ACCENT)
	l.draw_rect(Rect2(mid, Vector2(1, 1)), UiStyle.INK)
