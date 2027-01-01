extends RefCounted
## What stands and lies on the ground besides the cells, drawn: the things placed on two
## by two cells (Placed, src/shared: chests, workbenches, kilns, campfires), their
## models and fires and the warmth of the fires, and the items lying on the ground
## (WorldData.drops: what a felled tree leaves, a death sack; a beast's carcass that
## names its species is the beast fallen, drawn by Creatures.show_bodies) and those
## flying to the player when taken. Bushes and snowdrifts are grown by the world generator and drawn
## with the chunk they stand in (see ChunkStreamer, Foliage.finish). `game` is the Main
## node that owns the scene.

const Mat := preload("res://src/shared/content/materials.gd")
const Content := preload("res://src/shared/content/content.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const ShuttersLook := preload("res://src/client/view/models/shutters_look.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const VoxelContour := preload("res://src/client/view/models/voxel_contour.gd")
const VoxelBoards := preload("res://src/client/view/models/voxel_boards.gd")
const VoxelShade := preload("res://src/client/view/models/voxel_shade.gd")
const RoofMap := preload("res://src/client/world/roof_map.gd")
const GroundShift := preload("res://src/client/common/ground_shift.gd")
const ChunkMesher := preload("res://src/client/world/chunk_mesher.gd")
const Items := preload("res://src/shared/content/items.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const Placed := preload("res://src/shared/game/placed/placed.gd")
const WorldActions := preload("res://src/shared/game/hands/world_actions.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const Creatures := preload("res://src/client/game/creatures.gd")
const PropMeshes := preload("res://src/client/game/prop_meshes.gd")
const FloorShade := preload("res://src/client/game/floor_shade.gd")
const TargetLook := preload("res://src/client/game/target_look.gd")
const PaintingModel := preload("res://src/client/view/models/painting_model.gd")
const InsectCase := preload("res://src/client/view/models/insect_case.gd")
const BoardModel := preload("res://src/client/view/models/board_model.gd")
const TrophyBoard := preload("res://src/client/view/models/trophy_board.gd")
const CardModel := preload("res://src/client/view/models/card_model.gd")
const CardThings := preload("res://src/shared/game/player/card_things.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const Carvings := preload("res://src/shared/game/people/carvings.gd")
const StatueModel := preload("res://src/client/view/models/statue_model.gd")
const Statues := preload("res://src/shared/game/people/statues.gd")
const PoleModel := preload("res://src/client/view/models/pole_model.gd")
const Books := preload("res://src/shared/game/people/books.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Yard := preload("res://src/shared/game/beasts/yard.gd")
const Hives := preload("res://src/shared/game/beasts/hives.gd")
const SeaPost := preload("res://src/shared/game/placed/sea_post.gd")
const Bees := preload("res://src/client/game/bees.gd")
const ClamBubbles := preload("res://src/client/game/clam_bubbles.gd")
const Aquariums := preload("res://src/client/game/aquariums.gd")
const MusicBoxes := preload("res://src/client/game/music_boxes.gd")
const DropGlints := preload("res://src/client/game/drop_glints.gd")
const SeaBottles := preload("res://src/client/game/sea_bottles.gd")
const OreSense := preload("res://src/client/game/ore_sense.gd")
const WaspSwarms := preload("res://src/client/game/wasps.gd")
const Cooking := preload("res://src/client/game/cooking.gd")
const HangingFlowers := preload("res://src/client/game/hanging_flowers.gd")
const VinesView := preload("res://src/client/game/vines_view.gd")
const GardenDecor := preload("res://src/client/game/garden_decor.gd")
const ZipRopes := preload("res://src/client/game/zip_ropes.gd")
const TrapRopes := preload("res://src/client/game/trap_ropes.gd")
const BallView := preload("res://src/client/game/ball_view.gd")
const Ivy := preload("res://src/shared/game/placed/ivy.gd")
const IvyView := preload("res://src/client/game/ivy_view.gd")
const HedgeView := preload("res://src/client/game/hedge_view.gd")
const DrawingsView := preload("res://src/client/game/drawings_view.gd")
const BedMarks := preload("res://src/client/game/bed_marks.gd")
const YardMarks := preload("res://src/client/game/yard_marks.gd")
const RopeModel := preload("res://src/client/view/models/rope_model.gd")
const BarkHang := preload("res://src/client/view/models/bark_hang.gd")

## Thing or light `e` hung on a trunk is drawn in another place than it was: the tree behind it grew or fell, or came
## to be drawn after it (seat_hung).
signal rehung(e: Dictionary)

const CELL := WorldData.CELL
## The keys of the crumbs in the beds among the drops' arrays (_fed_arrays): a fertiliser's that goes with the crop, one's
## that lasts, and of what keeps the bed wet.
const FED := "|fed"
const FED_LASTING := "|fed lasting"
const FED_WET := "|fed wet"
## World units round a sheared box, for the half pixel snap of the shaders.
const FIT_MARGIN := 0.25
## Kinds of things placed (an item's `prop`) too thin for the sun's shadow map: a
## boundary post's pole, a wind chime's post.
const THIN_PROPS := ["post", "chime"]
## How much of its voxel a tile of the floor stands out of it (_laid).
const TILE_OUT := 0.1
## Microseconds a frame for drawing things anew when the heat comes or goes (_follow_heat).
const REDRESS_US := 2000
## A thing of wood or iron looks its own and grows old as it stands (VoxelBoards). What the world shader needs of it for that
## goes in the scale of its node, over the sixteenth of every model by so many of this share of it: up, 1 for one as new and 1
## more for each wear step of the day it was set down (WorldData.wear_step_of); along z the level it stands at, the last three
## bits (world.gdshader THING_NUMBER). At the bare sixteenth (a thing in the hand, dropped, a ghost of the blueprint) a model
## is drawn as it is.
const WEAR_SCALE := 1.0 / 8192.0
## How many things a frame are looked at when a game day has passed (_follow_days).
const WEAR_LOOKS := 32
## The rows of a thing's picture (an item's `picture`, see _add_sprite).
const SPRITE_FRONT := 0
const SPRITE_BACK := 1
const SPRITE_LEFT := 2
const SPRITE_RIGHT := 3
const SPRITE_VIEWS := 4
## Seconds a thing taken from the ground takes to fly to the player, and how far behind the figure it goes (world units).
const FLY_TIME := 0.2
const FLY_BEHIND := 0.5
## A thing set down drops into place from this many cells up, in DROP_TIME seconds,
## and lands with dust and a thud (plan: item 23 of the 2026-11-13 list); one turned
## where it stands hops HOP of that.
const DROP_HEIGHT := 0.6
const DROP_TIME := 0.24
const HOP := 0.35
## A thing gone and back on the same cell within this many ms was changed where it
## stands (a sign written or turned, Placed._renew; a thing turned, Placed.move), not set
## down: it does not drop.
const RENEW_MS := 300
## Cells a thing dragged in the build mode is held up over its ground (BuildMode).
const LIFT := 0.3
## A thing landing this near the player (world units) is felt (Vibration "thud"): a little
## past Tools.PLACE_REACH (10 cells, 5 units), so whatever the player sets down is felt as it
## lands (the user's pick of 2026-11-26: a buzz as a thing is taken up and as it is set).
const THUD_NEAR := 5.5

var game
## The models of the things on the ground by their look (heap_look, _drop_model), the faces of the crumbs on the beds by
## theirs (_fed_arrays), and the nodes of the chunks shown (their things in one mesh, and a death sack's glow) by chunk.
var _drop_models := {}
var _crumbs := {}
var drop_nodes := {}
## The heaps of fertiliser on the fertilised beds by chunk (show_fed), one mesh a chunk.
var _fed_nodes := {}
## The models of the placed things by prop kind, their nodes and the campfires' records
## in Effects (see Effects.add_campfire) by the thing's cell (see Placed.things).
var _models := {}
## The keys in it of the boards with pieces, the oldest first, and how many are kept (_keep_board).
var _board_keys: Array[String] = []
const BOARDS_KEPT := 32
## The meshes of the models, one of each per model (PropMeshes).
var meshes = PropMeshes.new()
## The shade the things throw on the floor round them (FloorShade).
var floor_shade
## The things drawn anew for the heat coming or going (_follow_heat): their entries, a few a frame; and the chunks whose
## things lying are.
var _redress_queue: Array[Dictionary] = []
var _redress_drops: Array = []
## The things come with their land while playing (RemotePlaced.still) or told in full since they were known from afar
## (RemotePlaced.renewed), to be drawn as they are: in the order they came, the nearest chunks first (_follow_renewed).
## Of them those not drawn at all yet: [cell, item] -> true.
var _renewed: Array[Dictionary] = []
## Whether the beasts' homes are drawn under the snow (_follow_snow).
var _lairs_snowed := false
var _undrawn := {}
## How much longer than REDRESS_US a frame the last of them took, in usec: made up for by the frames after it.
var _overtime := 0
## The game day the things were last aged to (_follow_days), and those not yet looked at since.
var _wear_day := -1
var _wear_queue: Array[Dictionary] = []
## The things drawn unmerged as in the heat whatever the weather (the benchmark's «things unmerged»: as before
## optimization row 16).
var unmerged := false
var _nodes := {}
## The level the build mode's cut of the floors lies at (ChunkStreamer.build_cut: what is
## built above it is left out), in cells; -1 for none. A thing standing across it is drawn
## cut there, closed by dark caps (_cut_model).
var _cut_at := -1
## A cell's height in a model's voxels (16 to a world unit).
const CELL_VOXELS := 8
var _fires := {}
## The lights set down (Placed.lights): their records in Effects (Effects.add_lamp) by
## their cell; their models are in _nodes.
var _lamps := {}
## The candles lit on a table's top (Placed.top_lit): their records in Effects by the table's cell, a list.
var _top_lamps := {}
## Meshes of the lights standing, by item.
var _standing := {}
var _heat_queued := false
## The things just gone, by cell: [item, turn, when (ms)] (see RENEW_MS).
var _gone := {}
## The things and the lights hung on a wall or a trunk, by their cell: {"e": the record, "off": how far from its cells it is
## drawn (BarkHang.off), "behind": the cells behind it}; and their cells by the chunks of those (seat_hung).
var _hung_things := {}
var _hung_in := {}
## The things drawn as a picture (an item's `picture`) by cell, and the view the camera
## had when their views were last picked (update); their pictures and materials by
## [sprite, view, stage] (sprite_look).
var _sprite_things := {}
var _sprite_up := Vector2.ZERO
## The arrows of the weather vanes set down (Placed.is_vane) by cell: turned to the wind
## each frame (_turn_vanes).
var _vanes := {}
## Where a vane's arrow turns, in its pole's voxels (VoxelArt.vane: the cap's middle).
const VANE_PIVOT := Vector3(3.5, 23.0, 3.5)
## How far a vane's arrow swings back and forth in a wind of 1 (radians), and how fast.
const VANE_SWING := 0.12
const VANE_SWING_SPEED := 5.0
## The box a vane's arrow is culled by, in its own voxels round the pivot: wide, for any turn
## and the view's shear (PixelView.sheared_box moves a thing's box far along z; a few
## arrows drawn when just off the screen cost nothing).
const VANE_BOX := AABB(Vector3(-320.0, -320.0, -320.0), Vector3(640.0, 640.0, 640.0))
var _sprite_textures := {}
var _sprite_materials := {}
## The model of a thing new from the bag held up in the build mode (hold_new), null for none.
var _held_new: MeshInstance3D = null
## Things newly fallen in a chunk wait to be drawn while the ground they came from is
## still drawn whole (a felled tree's chunk not yet rebuilt): they show as the tree goes.
## The chunks waiting, with when they began to; how many things each chunk shows.
var _drops_held := {}
var _drops_shown := {}
## What each chunk's mesh of the things lying draws, by where a thing lies: [kind, first
## vertex, vertices, its sack's glow or null] apiece. A thing taken up is folded away in
## the mesh as it is (`_fold_taken`), not the whole mesh made again.
var _drop_spans := {}
## Things shaken off a tree falling onto their places, by chunk: [their record, their model] (_drop_from).
var _dropping := {}
## Shots still in the air: [kind, where it lands, until (msec)]; the thing the server already laid there is left out
## of the drawing until it gets there (fly_shot, _flying_to).
var _flying: Array = []
## The things that came lately, [when (msec), chunk, record], for a shake told after them (_on_shaken).
var _fresh: Array = []
const FRESH_MS := 600
## Their fall: the pull down (world units a second squared), how much later than the shake one may leave the
## crown (seconds), how high it hops as it lands (world units).
const SHAKEN_G := 24.0
const SHAKEN_SPREAD := 0.5
const SHAKEN_HOP := 0.06
## The longest things newly fallen wait for their chunk to be rebuilt, ms.
const DROPS_HOLD_MS := 4000
## Where the player's own sack of their death lies while they are dead, INF none: it is
## not drawn for them until they come back (others see it at once).
var _own_sack := Vector3.INF


## The bees of the hives set down (Bees).
var bees
## The fish in the aquariums (Aquariums).
var aquariums
## The music boxes playing on tables (MusicBoxes).
var music_boxes
## The bubbles over the shellfish in the wet sand near the player (ClamBubbles).
var bubbles
## The glints on the glass lying near the player (DropGlints).
var glints
## The bottles thrown into the sea, afloat a while (SeaBottles).
var bottles
## The ore glinting through the stone the player strikes (OreSense, the miner's sense).
var ore_sense
## The wasps of the nests shaken off trees (WaspSwarms).
var wasps
## The wind chimes, the sundials, the banners and the clocks set down (GardenDecor).
var decor
## The ropes from the big snares to the beasts in them (TrapRopes).
var ropes
## The ropes of the zip lines and their rollers (ZipRopes).
var lines
## The balls lying about and rolling (BallView).
var balls
## The hanging baskets, whose flowers fall outside in winter (HangingFlowers).
var baskets
## The grape vines on the trellises and the little trees in the tubs (VinesView).
var vines
## The ivies on the walls (IvyView).
var ivies
## The living hedges (HedgeView).
var hedges
## The drawings in chalk on the walls and floors (DrawingsView).
var drawings
## The drops over dry beds and sparkles over ripe ones in the farming mode (BedMarks).
var bed_marks
## What cooks at the fires set down, drawn at them (Cooking).
var cooking
## The marks over the player's animals of the yard near them: what they want, an egg laid, a stroke (YardMarks).
var yard_marks


func _init(g) -> void:
	game = g
	bees = Bees.new(g)
	bubbles = ClamBubbles.new(g)
	aquariums = Aquariums.new(g)
	music_boxes = MusicBoxes.new(g, meshes)
	glints = DropGlints.new(g)
	bottles = SeaBottles.new(g)
	ore_sense = OreSense.new(g)
	wasps = WaspSwarms.new(g)
	decor = GardenDecor.new(g, self)
	ropes = TrapRopes.new(g)
	lines = ZipRopes.new(g)
	balls = BallView.new(g)
	ivies = IvyView.new(g, self)
	hedges = HedgeView.new(g)
	baskets = HangingFlowers.new(g, self)
	vines = VinesView.new(g, self)
	drawings = DrawingsView.new(g, self)
	cooking = Cooking.new(g)
	bed_marks = BedMarks.new(g)
	yard_marks = YardMarks.new(g)
	floor_shade = FloorShade.new(g)
	GroundShift.held = _things_on


## The ball lying in `cell` was kicked at world point `at` (Protocol.BALL): it rolls (BallView.kicked).
func ball_kicked(cell: Vector3i, at: Vector3, way: Vector2) -> void:
	balls.kicked(cell, at, way)


## The piece of an ivy nearest the finger (IvyView.nearest).
func ivy_at(off: Callable, most: float, from: Vector3, reach: float) -> Dictionary:
	return ivies.nearest(off, most, from, reach)


## Draws the things of `placed` (the client's copy, RemotePlaced) as they come and go
## (their solid parts it reads itself from the same models, Placed.read_footprints).
func watch(placed) -> void:
	placed.added.connect(_on_added)
	placed.removed.connect(_on_removed)
	placed.lit_changed.connect(_on_lit_changed)
	placed.fuel_changed.connect(_on_fuel_changed)
	placed.opened.connect(_on_opened)
	placed.joined.connect(_on_opened)
	placed.water_changed.connect(_on_water_changed)
	placed.melt_changed.connect(_on_opened)
	placed.renewed.connect(_on_renewed)
	placed.added.connect(_let_air)
	placed.removed.connect(_let_air)
	placed.opened.connect(_let_air)
	placed.added.connect(_mind_shutters)
	placed.removed.connect(_mind_shutters)


## The player died or came back: the sack of their death is hidden from them while
## they lie dead and shown once they come back (the user's pick, 2026-11-30).
func own_death_changed() -> void:
	var c = game.character
	var now := Vector3.INF
	var at: Variant = c.death.get("sack") if c.is_dead() else null
	if at is Array and at.size() == 3:
		now = Vector3(float(at[0]), float(at[1]), float(at[2]))
	if now == _own_sack:
		return
	var keys := {}
	for p: Vector3 in [_own_sack, now]:
		if p.is_finite():
			keys[Vector2i(floori(p.x / CELL) >> WorldData.SHIFT, floori(p.z / CELL) >> WorldData.SHIFT)] = true
	_own_sack = now
	if game.world == null:
		return
	for key: Vector2i in keys:
		show_drops(key, true)


## Whether thing `d` lying on the ground is the player's own sack, hidden while they lie dead.
func _hidden(d: Array) -> bool:
	return d[0] == Items.SACK and _own_sack.is_finite() and d[1] is Vector3 and (d[1] as Vector3).distance_to(_own_sack) < 0.05 * CELL


## The things of items `ids` set down within `reach` world units of `at` (lights too) taken out of the drawing as
## if gone, with all the client does for them (their lights, bees, chimes, vanes), or drawn again when `out` is
## false: the benchmark's novelties left out one at a time. The world keeps them. Returns how many.
func leave_out(placed, ids: Array, at: Vector3, reach: float, out: bool) -> int:
	var n := 0
	for e: Dictionary in placed.things + placed.lights:
		if (Vector3(e.cell) * CELL).distance_to(at) > reach:
			continue
		if e.item in ids:
			n += 1
		elif out or not Placed.is_light(e):
			continue
		else:
			# The other lights round taken away too, to come back in the order they were set down: the lights' real
			# shadows go by that order (Effects), and a light come back last took another's (+24 calls by the jars).
			_on_removed(e)
		if out:
			_on_removed(e)
		else:
			_on_added(e, true)
		_gone.erase(e.cell)
	return n


## The things placed are in the world (SaveGame.restore_world put the save into the
## server's session, or a server far away sent them: Protocol.PROPS); the copy drawn here
## got them by events. What burns starts warming the player.
func place() -> void:
	if game.character != null and not game.character.state_changed.is_connected(own_death_changed):
		game.character.state_changed.connect(own_death_changed)
		own_death_changed()
	_heat_later()


## The mods read anew (a hot reload, ModReload): every thing placed, light set down and
## thing on the ground drawn again from its model as its file has it now.
func remodel() -> void:
	_models = {}
	_board_keys.clear()
	meshes.clear()
	game.effects.forget_window_models()
	_standing = {}
	_drop_models = {}
	_crumbs = {}
	for list: Array in [game.placed.things, game.placed.lights]:
		for e: Dictionary in list:
			_on_removed(e)
			if not Items.get_item(e.item).is_empty():
				_on_added(e)
	for key: Vector2i in drop_nodes.keys():
		show_drops(key, true)


## The contour switched on or off (VoxelContour.on): what is drawn takes meshes with it or without, the things set down
## a few a frame, the nearest first (_follow_renewed).
func recontour() -> void:
	meshes.recontour()
	_standing = {}
	var things: Array = [] + game.placed.things
	var here: Vector3 = game.player.position / CELL
	things.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return here.distance_squared_to(a.cell) < here.distance_squared_to(b.cell))
	_renewed.append_array(things)
	for e: Dictionary in game.placed.lights:
		var node: Node = _nodes.get(e.key)
		if node is MeshInstance3D and not node.has_meta("thing"):
			node.mesh = _light_shape(e, int(node.get_meta("turn", 0)))
	for rec: Dictionary in _fires.values():
		game.effects.lay_logs(rec)
	cooking.recontour()
	if _held_new != null and is_instance_valid(_held_new):
		_held_new.set_meta("key", "")
	for key: Vector2i in drop_nodes.keys():
		show_drops(key, true)


## The player places item `id` from the bag (see Placed.put_from_bag) below the level
## cut, through the server; true if it was placed (over the loop the reply is in at once).
func put_from_bag(id: String, slot := -1) -> bool:
	game.land.expect_post(id)
	var r = game.net.request(Protocol.PROP_PUT, [id, slot, game.chunks.top_level(), view_turn()])
	return r.done and r.value is bool and r.value


## The quarter turn a thing set down takes to face the camera (Placed.turn, see
## Placed.faces_view): the view looks along PixelView.up, the thing looks back at it.
static func view_turn() -> int:
	return Placed.turn_facing(Tools.step_of(PixelView.up))


## The player sets light `id` down in front (see Placed.put_light_from_bag) below the
## level cut, through the server; true if it was set down.
func put_light(id: String) -> bool:
	var r = game.net.request(Protocol.LIGHT_PUT, [id, game.chunks.top_level()])
	return r.done and r.value is bool and r.value


func _model(kind: String, turn := 0, open := false, join := -1, water := 0, wreath := "", top: Array = [], cold := false,
		picture := "", stuck: Array = [], covers: Array = [], held: Array = [], sheets := 0, boards: Array = [], shutters := ""):
	var key := "%s/%d/%s/%d/%d/%s/%s/%s/%s/%s/%s/%s/%d/%s/%s" % [kind, turn, open, join, water, wreath, ",".join(top), cold, picture,
		",".join(stuck), ",".join(covers), held, sheets, ",".join(boards), shutters]
	if not _models.has(key):
		var other := _other_of(kind)
		var m = VoxelProps.of_item(Items.get_item(Items.with_prop(kind.trim_suffix(other))), false, other) if other != "" else VoxelProps.prop(kind)
		if m == null:
			m = VoxelProps.prop(kind)
		if other != "" and Items.get_item(Items.with_prop(kind.trim_suffix(other))).get("tub", {}).get("here", false):
			# A tub with its tree is that tub in all else.
			kind = kind.trim_suffix(other)
			m = VinesView.in_tub(Items.get_item(Items.with_prop(kind)), other)
		if other != "" and int(Items.get_item(Items.with_prop(kind.trim_suffix(other))).get("trellis", 0)) > 0:
			# A trellis with its vine is that trellis in all else: its size, how it stands.
			kind = kind.trim_suffix(other)
		if not held.is_empty():
			# What lies in a nest or a feeder (_held_look).
			m = _with_feed(m, held[1], held[0]) if held[1] != "" else VoxelProps.filled(kind, held[0])
		if Picture.is_canvas(Items.with_prop(kind)) and not Items.get_item(Items.with_prop(kind)).get("banner", false):
			# A canvas: its picture and its frame (one model a picture).
			m = PaintingModel.painted(m, Items.with_prop(kind), picture)
		var pinned: bool = int(Items.get_item(Items.with_prop(kind)).get("pins", 0)) > 0
		if pinned:
			# A case for insects: the insects pinned in it and its frame (one model a set of insects).
			m = InsectCase.cased(m, Items.with_prop(kind), top)
		var item := Items.with_prop(kind)
		if Items.get_item(item).get("trophy_board", false):
			# A trophy board: its fish (its picture: the fish's id) mounted on it (one model a kind of fish).
			m = TrophyBoard.mounted(m, picture.get_slice("|", 0), int(picture.get_slice("|", 1)))
		if Carvings.is_carved(item):
			# A carved pole: its beasts one over another (one model a set of them).
			m = StatueModel.cut(item, picture, turn % 2 == 1) if Statues.is_statue(item) else PoleModel.carved(item, picture)
		if CardThings.is_card(item):
			# A collectible card: its front in its grade (one model a card and a grade).
			m = CardModel.hung(m, picture)
		if picture != "" and Items.dyeable(item) and Items.is_dye(picture):
			# Dyed (Placed.sign_text keeps a dyeable thing's dye as its text).
			var rec := Items.get_item(item)
			m = VoxelProps.dyed(m, rec, picture)
		if cold:
			# A hearth put out (a forge, a kiln): its coals and its mouth cold.
			m = m.cold()
		if _campfire(Items.with_prop(kind)):
			# Drawn by Effects with its flames: its stones and logs (a ghost of the blueprint).
			m = game.effects.campfire_model()
		if water > 0:
			m = _with_water(m, water)
		if wreath != "":
			m = _with_wreath(m, wreath)
		if shutters != "":
			m = ShuttersLook.hung(m, shutters)
		if not top.is_empty() and not pinned:
			m = _with_top(m, kind, top)
		if not boards.is_empty():
			# The pieces of the board games on it (BoardGames), one model a position.
			m = BoardModel.with_pieces(m, Items.with_prop(kind), boards)
		if not stuck.is_empty():
			# Arrows and stones stuck in a straw target (Placed.stick).
			m = TargetLook.with_stuck(m, stuck)
		if not covers.is_empty():
			# The books on a bookcase (Placed.shelve), a spine each in its cover's colour.
			m = _with_books(m, Items.with_prop(kind), covers)
		if sheets != 0:
			# The notes on a board (Placed.pin_note).
			m = _with_notes(m, Items.with_prop(kind), sheets)
		if not open and Placed.is_wall_door(Items.get_item(Items.with_prop(kind))):
			# Shut, in the middle of the wall's depth (Placed.shut_voxels); open it swings
			# from the north edge it is drawn at against the jamb.
			var shut = m.get_script().new()
			for p: Vector3i in m.voxels:
				shut.set_voxel(p + Vector3i(0, 0, Placed.DOOR_SHUT), m.voxels[p], m.foliage.has(p))
			m = shut
		if join >= 0:
			# A fence: its post, and its model's north rail turned to each side it joins.
			var joined = m.get_script().new()
			for p: Vector3i in m.voxels:
				if p.z >= 3:
					joined.set_voxel(p, m.voxels[p], false)
					continue
				for t in 4:
					if join & (1 << t):
						joined.set_voxel(Placed.turn_voxels([p], 8, t)[0], m.voxels[p], false)
			joined.goes_on = join
			m = joined
		elif turn != 0 or open:
			# Turned about the middle of its square (a door swung on its hinge first), as
			# Placed turns its solid parts.
			var side: int = Placed.sizes.get(kind, 2) * 8
			var turned = m.get_script().new()
			# All at once: the bear's den is six thousand voxels, one by one they took 8 ms.
			var at: Array = m.voxels.keys()
			if open:
				at = Placed.swung_voxels(Items.with_prop(kind), at, side)
			at = Placed.turn_voxels(at, side, turn)
			var i := 0
			for p: Vector3i in m.voxels:
				turned.set_voxel(at[i], m.voxels[p], m.foliage.has(p), false, m.glass.has(p))
				i += 1
			turned.foot = m.foot
			m = turned
		# A thing of the room stays whole where the view in layers thins out the wall behind it; a door, a window, a
		# hatch or a ladder goes with its building.
		m = m.marked(ChunkMesher.ROOM_VOXEL if Items.prop_category(Items.get_item(item)) != "building" else m.marks)
		if not open and Items.in_wall(Items.get_item(item)):
			# Shut in its wall: the wall goes on under it, so there is no line of its contour there.
			m.goes_on = 1 << 4
		if Items.get_item(item).get("mosaic", false):
			# A tile lies in the floor, flush with it: no line of its contour at its edges.
			m.goes_on = 63
		m.boards = VoxelBoards.colours(m if Carvings.is_carved(item) else VoxelProps.prop(kind), Items.get_item(item).get("weathers", []))
		if Picture.is_canvas(item) or pinned or CardThings.is_card(item) or int(Items.get_item(item).get("tank", {}).get("holds", 0)) > 0:
			# A picture keeps its own colours, an aquarium its water.
			m.creases = VoxelShade.NONE
		else:
			# (Stairs, that may be laid on air too, have a floor to shade where there is one: FloorShade._keep_floors.)
			var stands: bool = Placed.rest_of(item) in [Placed.ON_GROUND, Placed.ANYWHERE] and not Placed.is_soft(Items.get_item(item))
			m.creases = VoxelShade.STANDS if stands else VoxelShade.HUNG
		_models[key] = m
		if not boards.is_empty():
			_keep_board(key)
	return _models[key]


## The model of a board under `key` was made: each move makes one, so those of positions long gone are let go of.
func _keep_board(key: String) -> void:
	_board_keys.append(key)
	if _board_keys.size() > BOARDS_KEPT:
		var old: String = _board_keys.pop_front()
		meshes.forget(_models[old])
		_models.erase(old)


func _on_added(e: Dictionary, still := false) -> void:
	if Ivy.is_ivy(e):
		ivies.add(e)
		return
	ivies.changed(e.cell)
	hedges.changed(e.cell)
	if Placed.Hedges.is_hedge(e):
		hedges.add(e)
		return
	# What comes with its land and a home a beast laid out of sight wait their turn (_follow_renewed).
	if not still and game.ready_to_play and (game.placed.still or Placed.is_lair(e)) and not Placed.is_light(e):
		_undrawn[[e.key, e.item]] = true
		_renewed.append(e)
		return
	_note_hung(e)
	if Placed.is_light(e):
		baskets.add(e)
		_add_lamp(e)
		_arrive(e, null)
		return
	if Placed.is_fire(e):
		_add_fire(e)
		if not e.lit:
			game.effects.put_out(_fires[e.key])
		_heat_later()
		cooking.add(e)
		if not Placed.is_hearth(e):
			if not still:
				_arrive(e, null)
			return
	if Items.get_item(e.item).get("picture", "") != "":
		_add_sprite(e, still)
		return
	if Placed.is_rope(e):
		_add_rope(e, still)
		return
	var node := MeshInstance3D.new()
	var model = _model_of(e, e.get("turn", 0))
	node.mesh = meshes.of(model)
	node.material_override = _material_of(e.item)
	node.set_meta("casts", _casts(e))
	node.set_meta("thing", e.item)
	node.set_meta("text", e.get("text", ""))
	if e.has("shutters"):
		node.set_meta("shutters", ShuttersLook.look_of(e, game.placed, game.world))
	node.set_meta("contour", VoxelContour.on)
	node.scale = _worn_scale(e)
	node.position = _rest(e)
	node.layers = PixelView.LAYER_THINGS
	_dress(node, model)
	fit(node)
	game.world_root.add_child(node)
	_nodes[e.key] = node
	_add_top_lamps(e)
	music_boxes.add(e, node)
	_watch_held(e)
	vines.add(e)
	if Placed.is_vane(e):
		_add_vane(e, node)
	if Hives.is_hive(e):
		bees.add(e)
	if Placed.is_chime(e) or Placed.is_sundial(e) or Placed.is_banner(e) or Placed.is_clock(e):
		decor.add(e, node)
	if Placed.is_tank(e):
		aquariums.add(e, node)
	if Placed.lets_light(e):
		# (Its glass is looked for by its blue: not in shutters painted blue.)
		game.effects.add_window(e.key, node, model if not e.has("shutters") else _model(_prop_of(e), e.get("turn", 0)))
	if Placed.is_greenhouse(e):
		_roof_over(e, model.top() / float(CELL_VOXELS))
	_cut_model(node, e, model)
	floor_shade.changed(e)
	GroundShift.thing_changed(_stands_on(e))
	if Placed.is_ball(e) and balls.add(e, node):
		# It rolled here: it goes on, it does not drop.
		return
	if not still:
		_arrive(e, node)


## The contact shadow thing `e` throws on the floor by the model it is drawn with now (VoxelShade.floor_of); {} for one not
## drawn, drawn otherwise or that stands on no floor.
func shade_of(e: Dictionary) -> Dictionary:
	var node: Node = _nodes.get(e.key)
	if node == null or node.get_meta("thing", "") != e.item or not node.has_meta("cut_model"):
		return {}
	var model = node.get_meta("cut_model")
	return meshes.floor_of(model) if model.creases == VoxelShade.STANDS else {}


## The scale of the node of thing `e`: a sixteenth, and in it how old it is and at what level it stands (WEAR_SCALE).
func _worn_scale(e: Dictionary) -> Vector3:
	var today: int = game.world.build_day if game.world != null else -1
	var step := WorldData.wear_step_of(int(e.get("set_day", -1)), today)
	return (Vector3.ONE + Vector3(0.0, 1 + step, int(e.cell.y) & 7) * WEAR_SCALE) / 16.0


## Thing `e` shows on its `node` how old it has grown (_worn_scale). A ball keeps the form BallView gives it.
func _show_age(e: Dictionary, node: Node3D) -> void:
	if not Placed.is_ball(e):
		node.scale = _worn_scale(e)


## The things standing grow a day older as the game day passes, WEAR_LOOKS of them a frame.
func _follow_days() -> void:
	var today: int = game.world.build_day if game.world != null else -1
	if today != _wear_day:
		_wear_day = today
		_wear_queue.assign(game.placed.things)
	for i in mini(WEAR_LOOKS, _wear_queue.size()):
		var e: Dictionary = _wear_queue.pop_back()
		var node: Node = _nodes.get(e.key)
		if node != null and node.has_meta("cut_model") and node.get_meta("thing", "") == e.item:
			_show_age(e, node)


## Whether thing `e` casts a shadow of the sun. A pole two voxels thin is under a texel of its map: its shadow came
## out a wide dark slab with a square flag, so it casts none. Glass neither: the sun, the moon and the fires shine
## through a window into the room. A sundial neither: its own shadow is drawn on its plate (GardenDecor).
static func _casts(e: Dictionary) -> bool:
	return not (Items.get_item(e.item).prop in THIN_PROPS or Placed.is_tile(e) or Placed.lets_light(e) or Placed.is_sundial(e))


## Rope `e` left hanging (Ropes) drawn down its cliff's face from the hook (RopeModel); thrown while playing, its
## hook clanks onto the edge. A cord a voxel thin casts no sun shadow, as a post.
func _add_rope(e: Dictionary, still: bool) -> void:
	var node := MeshInstance3D.new()
	var model = _model_of(e, int(e.get("turn", 0)))
	node.material_override = game.world_mat
	node.set_meta("casts", false)
	node.scale = Vector3.ONE / 16.0
	node.position = Vector3(e.cell) * CELL
	node.layers = PixelView.LAYER_THINGS
	_dress(node, model)
	fit(node)
	game.world_root.add_child(node)
	_nodes[e.key] = node
	_cut_model(node, e, model)
	if not still and game.ready_to_play and not game.placed.still:
		game.sound.play("hit_stone", (Vector3(e.cell) + Vector3(0.5, int(e.rope), 0.5)) * CELL)


## The material item `id`'s model is drawn with: the world's, so the player's silhouette
## shows over a low chest or campfire right in front of them as over a wall (since
## 2026-12-15: a low copy of their own cost the browser ~11 programs at a phone's start); one
## set down in water (Placed.IN_WATER, a fish trap) the copy marked low (Main.low_mat), as the
## boats: the player's reflection, drawn with no depth test, keeps off it by that mark only.
func _material_of(id: String) -> Material:
	return game.low_mat if Placed.rest_of(id) == Placed.IN_WATER or Items.get_item(id).get("wreck", false) else game.world_mat


## The columns thing `e` stands on.
func _stands_on(e: Dictionary) -> Rect2i:
	return Rect2i(e.cell.x, e.cell.z, 1, 1).grow_individual(0, 0, Placed.size_of(e.item) - 1, Placed.size_of(e.item) - 1)


## The columns of the things drawn between the columns `lo` and `hi`: the ground's outlines are not smoothed there
## (GroundShift.held).
func _things_on(lo: Vector2i, hi: Vector2i) -> Array:
	var out := []
	for e: Dictionary in game.placed.near(lo, hi):
		if _nodes.has(e.key):
			out.append(_stands_on(e))
	return out


## The model `model` of thing `e` drawn by `node`, whole, or cut at the build mode's cut of
## the floors where it stands across it (_cut_at): its voxels below it, closed by dark caps
## as the walls cut there (VoxelModel.cut_below; user 2026-11-27: a door cut showed its
## inside), while a copy of its whole model casts its shadow (as the walls cut still do).
func _cut_model(node: MeshInstance3D, e: Dictionary, model) -> void:
	var rows: int = (_cut_at - int(e.cell.y)) * CELL_VOXELS
	if _cut_at < 0 or rows <= 0 or rows >= model.top():
		# Whole, or wholly above the cut (left out by the shader, its shadow kept).
		rows = -1
	if node.get_meta("cut_rows", -1) == rows and node.has_meta("cut_model") and node.get_meta("cut_model") == model:
		return
	_uncut(node)
	node.set_meta("cut_rows", rows)
	node.set_meta("cut_model", model)
	if rows < 0:
		return
	var whole: Mesh = node.mesh
	var casts := node.cast_shadow
	node.set_meta("whole", whole)
	node.set_meta("whole_shadow", casts)
	node.set_meta("box", whole.get_aabb())
	var cut = model.cut_below(rows)
	node.mesh = cut.build_mesh(null, VoxelContour.EACH) if meshes.hot else cut.build_merged_mesh()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if casts != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		var shadow := MeshInstance3D.new()
		shadow.name = "WholeShadow"
		shadow.mesh = whole
		shadow.material_override = node.material_override
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shadow.layers = node.layers
		node.add_child(shadow)
	fit(node)


## Thing `node` drawn whole with model `model` (PropMeshes): its merged mesh, and the sun's
## shadow cast by a child of the model's shape alone (DRAW-6C); in the heat its unmerged mesh,
## casting itself. A thing that casts no shadow (meta `casts`) has no caster.
func _dress(node: MeshInstance3D, model) -> void:
	node.mesh = meshes.of(model)
	var caster: MeshInstance3D = node.get_node_or_null(^"Caster")
	var casts: bool = node.get_meta("casts", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts and meshes.hot \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not casts or meshes.hot:
		if caster != null:
			node.remove_child(caster)
			caster.queue_free()
		return
	if caster == null:
		caster = MeshInstance3D.new()
		caster.name = "Caster"
		caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		caster.layers = node.layers
		node.add_child(caster)
	caster.material_override = node.material_override
	caster.mesh = meshes.caster(model)
	caster.custom_aabb = node.custom_aabb


## The heat over sand and the sea came or went (AirEffects.haze): every thing of a model is
## drawn anew with the mesh for it (PropMeshes.hot), a few a frame (REDRESS_US), what lies on the ground a chunk at a time.
func _follow_heat() -> void:
	var hot: bool = unmerged or game.effects.heat_haze() > 0.0
	if hot != meshes.hot:
		meshes.hot = hot
		_redress_queue.clear()
		for e: Dictionary in game.placed.things:
			_redress_queue.append(e)
		_redress_drops = drop_nodes.keys()
	var t0 := Time.get_ticks_usec()
	while not _redress_drops.is_empty() and Time.get_ticks_usec() - t0 < REDRESS_US:
		var key: Vector2i = _redress_drops.pop_back()
		if drop_nodes.has(key):
			show_drops(key, true)
	while not _redress_queue.is_empty() and Time.get_ticks_usec() - t0 < REDRESS_US:
		var e: Dictionary = _redress_queue.pop_back()
		var node: Node = _nodes.get(e.key)
		if node == null or not is_instance_valid(node) or not node is MeshInstance3D or not node.has_meta("casts") or not node.has_meta("cut_model"):
			continue
		var model = node.get_meta("cut_model")
		_uncut(node)
		_dress(node, model)
		_cut_model(node, e, model)
		fit(node)


## Thing `e` known from afar was told in full: drawn as it is when its turn comes (_follow_renewed).
func _on_renewed(e: Dictionary, _whose: bool) -> void:
	_renewed.append(e)


## Draws the things come with their land and those told in full as they are, REDRESS_US a frame: they stand some forty
## metres off, and a base coming near all at once would stop the frame. On the loading screen all at once.
func _follow_renewed() -> void:
	_overtime = maxi(0, _overtime - REDRESS_US)
	if _renewed.is_empty() or game.ready_to_play and _overtime > 0:
		return
	var began := Time.get_ticks_usec()
	var till := began + REDRESS_US if game.ready_to_play else -1
	var done := 0
	while done < _renewed.size() and _renew(_renewed[done], till):
		done += 1
	_renewed = _renewed.slice(done)
	_overtime = Time.get_ticks_usec() - began


## Draws thing `e` as it is now; false when the frame's time (`till`, usec, -1 no end) was over before it was done:
## what a new look needs (its model, its meshes, PropMeshes.ready) is made a part a frame and kept, the rest next time.
func _renew(e: Dictionary, till: int) -> bool:
	if not game.placed.stands(e):
		return true
	if Ivy.is_ivy(e):
		ivies.add(e)
		return true
	if Placed.Hedges.is_hedge(e):
		hedges.add(e)
		return true
	var first := _undrawn.has([e.key, e.item])
	var node: Node = null
	if not first:
		if _fires.has(e.key):
			if (_fires[e.key].fire != null) != e.lit:
				_on_lit_changed(e)
			_on_fuel_changed(e)
		node = _nodes.get(e.key)
		if node == null or node.get_meta("thing", e.item) != e.item:
			return true
		if e.has("shutters") or node.has_meta("shutters"):
			# Its shadow and the glow of its glass go by its shutters too.
			_on_opened(e)
			return true
	if _has_model(e) if first else node.has_meta("cut_model"):
		if first and till >= 0 and Placed.is_lair(e):
			# Its file is read in one frame, the model turned in the next: the largest things there are.
			VoxelProps.prop(_prop_of(e))
			if Time.get_ticks_usec() > till:
				return false
		var model = _model_of(e, int(e.get("turn", 0)))
		if not first and node.get_meta("cut_model") == model and node.get_meta("text", "") == e.get("text", "") \
				and node.get_meta("contour", VoxelContour.on) == VoxelContour.on:
			_show_age(e, node)
			if Placed.is_tank(e):
				aquariums.add(e, node)
			elif e.has("top"):
				_add_top_lamps(e)
				music_boxes.add(e, node)
			return true
		if not meshes.ready(model, _casts(e), till):
			return false
	if till >= 0 and Time.get_ticks_usec() > till:
		return false
	if first:
		_undrawn.erase([e.key, e.item])
	else:
		_on_removed(e)
		_gone.erase(e.cell)
	_on_added(e, true)
	return true


## Whether thing `e` is drawn as a model of its own: not a campfire (Effects) nor a flat picture (_add_sprite).
static func _has_model(e: Dictionary) -> bool:
	return (not Placed.is_fire(e) or Placed.is_hearth(e)) and Items.get_item(e.item).get("picture", "") == ""


## What draws thing `e` as a model of voxels: [its MeshInstance3D, the VoxelModel]; [] for one drawn another way (a light,
## a picture) or not drawn yet.
func model_drawn(e: Dictionary) -> Array:
	var node: Node = _nodes.get(e.key)
	if node != null and node.has_meta("cut_model") and node.get_meta("thing", "") == e.item:
		return [node, node.get_meta("cut_model")]
	var fire: Dictionary = _fires.get(e.key, {})
	return [fire.model, _model_of(e, 0)] if fire.get("model") != null else []


## Whether things are still being drawn anew: the heat coming or going (_follow_heat), the contour switched (recontour).
func redressing() -> bool:
	return not _redress_queue.is_empty() or not _redress_drops.is_empty() or not _renewed.is_empty() or (unmerged or game.effects.heat_haze() > 0.0) != meshes.hot


## Thing model `node` drawn whole again as it was before _cut_model cut it.
func _uncut(node: MeshInstance3D) -> void:
	var caster: Node = node.get_node_or_null(^"WholeShadow")
	if caster != null:
		node.remove_child(caster)
		caster.queue_free()
	if node.has_meta("whole"):
		node.mesh = node.get_meta("whole")
		node.cast_shadow = node.get_meta("whole_shadow")
		node.remove_meta("whole")
		node.remove_meta("whole_shadow")
		node.remove_meta("box")
		fit(node)
	node.set_meta("cut_rows", -1)
	node.set_meta("cut_model", null)


## The build mode's cut of the floors moved from level `_cut_at` to `cut` (cells, -1 for
## none): the things standing across either are drawn anew, cut or whole (_cut_model).
func _recut(cut: int) -> void:
	var was := _cut_at
	_cut_at = cut
	for e: Dictionary in game.placed.things:
		var node: Node = _nodes.get(e.key)
		if node == null or not is_instance_valid(node) or not node is MeshInstance3D or not node.has_meta("cut_rows"):
			continue
		if e.cell.y >= maxi(was, cut):
			continue
		_cut_model(node, e, _model_of(e, int(node.get_meta("turn", e.get("turn", 0)))))


## The model thing `e` is drawn with, turned `turn` (a hearth put out, cold).
func _model_of(e: Dictionary, turn: int):
	if Placed.is_rope(e):
		return RopeModel.model(int(e.rope), turn, Items.get_item(e.item).get("rope", {}).get("down", false))
	if Placed.is_sundial(e):
		# Its gnomon stays to the north, its marks where the sun puts the shadow (GardenDecor).
		turn = 0
	return _model(_prop_of(e), turn, e.get("open", false), e.get("join", -1), _water_step(e), e.get("wreath", ""),
		_pinned_in(e) if Placed.is_case(e) else ([] if Placed.is_tank(e) else _top_look(e)), Placed.is_hearth(e) and not e.lit, e.get("text", "") if Picture.is_canvas(e.item) or Carvings.is_carved(e.item) or Items.dyeable(e.item) or Placed.is_card(e) else _fish_on(e),
		e.get("stuck", []), e.get("books", []).map(func(t: String) -> String: return Books.read(t).cover), _held_look(e), _sheets_on(e), BoardModel.places(e),
		ShuttersLook.look_of(e, game.placed, game.world) if e.has("shutters") else "")


## Snow lying deeper than this (Clock.snow) covers a beast's home, and one shallower than the second is off it again.
const LAIR_SNOW := Vector2(0.35, 0.25)
## What the model of one under the snow ends with.
const SNOWED := "_snow"
## And that of a trap for large beasts that went off.
const SPRUNG := "_sprung"
## The seconds from a cover breaking to its beast's thud at the bottom.
const PIT_FALL := 0.2


## What the name `kind` of a thing's other model (_prop_of) ends with, "" for that of a thing as it is.
static func _other_of(kind: String) -> String:
	for other: String in [SNOWED, SPRUNG]:
		if kind.ends_with(other) and Items.with_prop(kind) == "":
			return other
	if Items.with_prop(kind) == "":
		# A trellis with its vine, a tub with its tree (Vines.look, TubTrees.look).
		var cut := kind.rfind("_")
		while cut > 0:
			var rec := Items.get_item(Items.with_prop(kind.left(cut)))
			if int(rec.get("trellis", 0)) > 0 or rec.get("tub", {}).get("here", false):
				return kind.substr(cut)
			cut = kind.rfind("_", cut - 1)
	return ""


## The model of thing `e` by its name: a beast's home under the snow is its `<prop>_snow`, where there is one, a trap that went
## off its `<prop>_sprung`.
func _prop_of(e: Dictionary) -> String:
	var prop: String = Items.get_item(e.item).prop
	if e.get("sprung", false):
		return prop + SPRUNG
	if e.get("text", "") != "" and (Placed.Vines.is_trellis(e) or Placed.TubTrees.is_tub(e)):
		return prop + vines.look_of(e)
	return prop + SNOWED if _lairs_snowed and Placed.is_lair(e) and VoxelProps.of_item(Items.get_item(e.item), false, SNOWED) != null else prop


## Thing `e` has another look with nothing told of it (VinesView): drawn anew in its turn.
func look_changed(e: Dictionary) -> void:
	_renewed.append(e)


## Snow came to lie, or is gone: the beasts' homes are drawn anew.
func _follow_snow() -> void:
	var snow: float = game.clock.snow if game.clock != null else 0.0
	var lies := snow > (LAIR_SNOW.y if _lairs_snowed else LAIR_SNOW.x)
	if lies != _lairs_snowed:
		_lairs_snowed = lies
		_renewed.append_array(game.placed.lairs)


## Which places of board `e` have a note, a bit a place (Placed.pin_note).
static func _sheets_on(e: Dictionary) -> int:
	var on := 0
	var notes: Array = e.get("notes", [])
	for i in notes.size():
		if notes[i] != "":
			on |= 1 << i
	return on


## The insects pinned in case `e` and their grades, "<item id>|<grade>" each, "" for an empty place (InsectCase.cased).
static func _pinned_in(e: Dictionary) -> Array:
	return e.top.map(func(line: String) -> String:
		var one := Specimens.parted(line)
		return "%s|%d" % [one[0], Specimens.grade_of(one[0], one[1])] if one[0] != "" else "")


## The fish on trophy board `e` and its grade, "<fish id>|<grade>"; "" for no fish or no board.
static func _fish_on(e: Dictionary) -> String:
	var on := Placed.trophy_of(e)
	return "%s|%d" % [on.fish, Specimens.grade(on.fish, on.grams)] if not on.is_empty() else ""


## At most so many pieces of food lie on the floor of a feeder, more heap it up to its rim (_held_look).
const FEED_LOW := 10
## What is seen in each store drawn with what it holds (_held_look), by its cell.
var _held_looks := {}


## What store `e` is drawn with in it (_model): [how much, what]. A nest by the eggs in it: as many as it has models
## for (`fill_models`), "". A haystack, a feeder with such models, by the share of its room filled with feed: the first
## model for a little, the last for a full one. A feeder without them by the first food in it an animal of the yard eats:
## 1 a little, 2 full, that food. A cup on a trunk by the whole portions of sap in it, as a nest by its eggs. A cheese press
## by what lies in it: 1 a young cheese, 2 a ripe one. [] for nothing to be seen.
static func _held_look(e: Dictionary) -> Array:
	var forms := int(Items.get_item(e.item).get("fill_models", 0))
	if Placed.is_cup(e):
		return [mini(Placed.sap_in(e), forms), ""] if mini(Placed.sap_in(e), forms) > 0 else []
	if e.get("items") == null:
		return []
	var feeds := Yard.is_feeder(e)
	if forms <= 0 and not feeds:
		return []
	if e.items.brews != "":
		var ripe := 0
		for s in e.items.slots:
			if s != null:
				ripe = maxi(ripe, 2 if Items.comes_of(e.item, s[0]) else (1 if Items.ferments_at(e.item, s[0]) > 0.0 else 0))
		return [mini(ripe, forms), ""] if ripe > 0 else []
	var n := 0
	var food := ""
	var filled := 0.0
	for s in e.items.slots:
		if s == null:
			continue
		if not feeds:
			n += Inventory.count_of(s) if AiRules.is_laid(s[0]) else 0
		elif (forms > 0 or food == "" or food == s[0]) and AiRules.is_feed(s[0]):
			food = s[0]
			n += Inventory.count_of(s)
			filled += float(Inventory.count_of(s)) / Items.stack_size(s[0])
	if n <= 0:
		return []
	if not feeds and Placed.is_lair(e):
		# A home by how full of what its family lays it is.
		n = ceili(float(n) * forms / maxi(forms, AiRules.most_laid(e.item)))
	if forms > 0:
		return [mini(n if not feeds else ceili(filled / e.items.slots.size() * forms), forms), ""]
	return [1 if n <= FEED_LOW else 2, food]


## Listens to what is in store `e` drawn with what it holds, to draw it anew when that is seen to change.
func _watch_held(e: Dictionary) -> void:
	if e.get("items") == null or not (Yard.is_feeder(e) or int(Items.get_item(e.item).get("fill_models", 0)) > 0):
		return
	_held_looks[e.key] = _held_look(e)
	var tell := _on_held.bind(e.key)
	if not e.items.changed.is_connected(tell):
		e.items.changed.connect(tell)


func _on_held(cell: Vector3i) -> void:
	var e: Dictionary = game.placed.by_key(cell)
	if e.is_empty() or not _nodes.has(e.key) or not _held_looks.has(e.key) or _held_looks[e.key] == _held_look(e):
		return
	if Placed.is_lair(e):
		# A beast's home filled as the land comes, the bats' heap with every chunk of caves: its new look took 7 to 15 ms of
		# the frame the server told of it in (2026-12-29), so it waits its turn too.
		_renewed.append(e)
	else:
		_on_opened(e)


## The colours of a book's spine on a bookcase: the middle shade of its cover's dye (Books), its own leather
## without one; the label near its top pale.
const SPINE := Color("#965a30")
const SPINE_LABEL := Color("#e8dcc0")


## Bookcase model `m` (of item `item`) with a book on each of its first spots (its `book_spots`: x, y, front,
## height), one for each cover's dye of `covers` ("" its own leather): a spine a voxel wide, three deep, a pale
## label two voxels under its top on its face, a little shorter every other one. Before the bookcase is turned,
## so they turn with it.
static func _with_books(m, item: String, covers: Array):
	var spots: Array = Items.get_item(item).get("book_spots", [])
	var set = m.get_script().new()
	for p: Vector3i in m.voxels:
		set.set_voxel(p, m.voxels[p], m.foliage.has(p))
	for i in mini(covers.size(), spots.size() / 4):
		var x: int = spots[i * 4]
		var y: int = spots[i * 4 + 1]
		var front: int = spots[i * 4 + 2]
		var tall: int = spots[i * 4 + 3] - (i % 2 if spots[i * 4 + 3] > 3 else 0)
		var shades := Items.dye_shades(covers[i])
		var c: Color = Color(shades[1]) if shades.size() == 3 else SPINE
		for yy in range(y, y + tall):
			for z in range(front - 2, front + 1):
				var k := 1.0 if z == front else 0.8
				set.set_voxel(Vector3i(x, yy, z), SPINE_LABEL if z == front and yy == y + tall - 2 and tall >= 3 else c * k)
	return set


## The papers and the pins of the notes on a board, by place.
const SHEETS := [Color("#d8ceb2"), Color("#c8b88e"), Color("#d2c6aa"), Color("#bca87c"), Color("#dcd4be")]
const SHEET_PINS := [Color("#b8453a"), Color("#4a6ea4"), Color("#b8453a"), Color("#5a8a48")]


## Board model `m` (of item `item`) with a sheet in each of its places (`note.spots`: x, y, width, height, on
## `note.front`) whose bit is in `sheets`: on every third a pin to be seen from afar, words along its lower edge.
## Before the board is turned, so they turn with it.
static func _with_notes(m, item: String, sheets: int):
	var rec := Items.get_item(item)
	var spots: Array = rec.get("note", {}).get("spots", [])
	var z: int = rec.get("note", {}).get("front", 0)
	var set = m.get_script().new()
	for p: Vector3i in m.voxels:
		set.set_voxel(p, m.voxels[p], m.foliage.has(p))
	for i in spots.size() / 4:
		if not sheets & (1 << i):
			continue
		var w: int = spots[i * 4 + 2]
		var h: int = spots[i * 4 + 3]
		var paper: Color = SHEETS[i * 2 % SHEETS.size()]
		for y in h:
			for x in w:
				var c := paper
				if i % 3 == 0 and y == h - 1 and x == w / 2:
					c = SHEET_PINS[i / 3 % SHEET_PINS.size()]
				elif y == 0 and x > 0:
					c = paper * 0.8
				set.set_voxel(Vector3i(spots[i * 4] + x, spots[i * 4 + 1] + y, z), c)
	return set


## What stands on table `e`'s top (`_with_top`): its things' ids, that of a music box playing with MusicBoxes.OPEN after a "|".
static func _top_look(e: Dictionary) -> Array:
	var top: Array = e.get("top", [])
	if not e.get("tunes", []).any(func(t: Dictionary) -> bool: return t.has("at")):
		return top
	return range(top.size()).map(func(i: int) -> String: return top[i] + ("|" + MusicBoxes.OPEN if Placed.tune_at(e, i).has("at") else ""))


## Table model `m` (of prop `kind`) with the things `top` on its top (Placed.tap_top): each thing's model (as it
## lies on the ground, centred) stood in the middle of its slot's cell on its level (the table's `tabletop`, a
## shelf's `shelves` over it), before the table is turned, so they turn with it.
static func _with_top(m, kind: String, top: Array):
	var levels := Placed.top_levels(Items.with_prop(kind))
	var n: int = Placed.sizes.get(kind, 1)
	var set = m.get_script().new()
	for p: Vector3i in m.voxels:
		set.set_voxel(p, m.voxels[p], m.foliage.has(p))
	for slot in mini(top.size(), n * n * levels.size()):
		if str(top[slot]) == "":
			continue
		var w = VoxelProps.of_item(Items.get_item(str(top[slot]).get_slice("|", 0)), true, str(top[slot]).get_slice("|", 1) if "|" in top[slot] else "")
		if w == null:
			continue
		var s := slot % (n * n)
		var at := Vector3i((s % n) * 8 + 4, levels[slot / (n * n)], (s / n) * 8 + 4)
		for p: Vector3i in w.voxels:
			set.set_voxel(p + at, w.voxels[p], w.foliage.has(p))
	return set


## The candles lit on table `e`'s top: a flame and a light over each (Effects.add_lamp), as a candle set down.
func _add_top_lamps(e: Dictionary) -> void:
	for rec: Dictionary in _top_lamps.get(e.key, []):
		game.effects.remove_lamp(rec)
	_top_lamps.erase(e.key)
	var recs: Array = []
	for slot in Placed.top_slots(e):
		if not Placed.top_lit(e, slot):
			continue
		var item := Items.get_item(Placed.top_thing(e, slot))
		var top := 0
		var w = VoxelProps.drop(item)
		if w != null:
			for p: Vector3i in w.voxels:
				top = maxi(top, p.y + 1)
		var at := Placed.top_point(e, slot) + Vector3(0.0, top / 16.0 + 0.03, 0.0)
		recs.append(game.effects.add_lamp(at, float(item.get("top_light", 0.0)), {}, Placed.top_thing(e, slot)))
	if not recs.is_empty():
		_top_lamps[e.key] = recs


## Carries the candles lit on table `e` by `by` from where they stand (it is dragged), back with a zero `by`.
func _shift_top_lamps(e: Dictionary, by: Vector3) -> void:
	for rec: Dictionary in _top_lamps.get(e.key, []):
		game.effects.shift_lamp(rec, by)


## Door model `m` with the wreath `wreath` (an item's, Placed.hang_wreath) on its front: the
## wreath's model (drawn upright, a voxel before its own north edge) set on the door's
## first leaf before its face, its top at two thirds of the door's height; it swings with the door.
static func _with_wreath(m, wreath: String):
	var w = VoxelProps.drop(Items.get_item(wreath))
	if w == null:
		return m
	var top := 0
	for p: Vector3i in m.voxels:
		top = maxi(top, p.y)
	var hung = m.get_script().new()
	for p: Vector3i in m.voxels:
		hung.set_voxel(p, m.voxels[p], m.foliage.has(p))
	var wtop := 0
	for p: Vector3i in w.voxels:
		wtop = maxi(wtop, p.y)
	# The door's face is its first two layers (z 0, 1) and its handle a voxel before them: the
	# wreath hangs before both, its top at two thirds of the door, under the wall over a doorway
	# that hides the door's top from the view.
	for p: Vector3i in w.voxels:
		hung.set_voxel(p + Vector3i(0, (top + 1) * 2 / 3 - 1 - wtop, 2), w.voxels[p], w.foliage.has(p))
	return hung


## The water a rain catcher shows: its share of what it holds in WATER_STEPS steps,
## each step a share of the layers of its basin (_with_water), in WATER_COLOR.
const WATER_STEPS := 8
const WATER_COLOR := Color(0.33, 0.52, 0.74)
## A food with no model of its own lies in a feeder in this colour (_with_feed).
const FEED_COLOR := Color(0.86, 0.73, 0.4)
## The step each rain catcher drawn shows, by its cell.
var _water_steps := {}


## The step of water rain catcher `e` shows, 0 for none (or for a thing that is no catcher).
## Thing `e` drawn as its item's picture (`picture`: sprites/things/<picture>.png of its
## bundle, a row a view — the front, the back, facing left, facing right on the screen —
## and a column a stage of its melting, Placed.melt_stage), standing up on its cell like
## an animal, the view picked by how it is turned against the camera (sprite_view).
func _add_sprite(e: Dictionary, still: bool) -> void:
	var item := Items.get_item(e.item)
	var tex := _sprite_texture(item)
	if tex == null:
		return
	var w := tex.get_width() / Placed.MELT_STAGES
	var h := tex.get_height() / SPRITE_VIEWS
	var node := MeshInstance3D.new()
	node.mesh = PixelView.sprite_mesh(w, h)
	var n: int = Placed.size_of(e.item)
	node.position = (Vector3(e.cell) + Vector3(n * 0.5, 0.0, n * 0.5)) * CELL
	node.layers = PixelView.LAYER_THINGS
	# The quad turns to the camera and to the sun in its shader: boxed as a column as wide
	# as the picture each way.
	var half := w / PixelView.PIXELS_PER_UNIT * 0.5
	node.set_meta("box", AABB(Vector3(-half, 0.0, -half), Vector3(half * 2.0, h / PixelView.PIXELS_PER_UNIT, half * 2.0)))
	node.material_override = _sprite_look(item, tex, sprite_view(e.get("turn", 0)), Placed.melt_stage(e))
	fit(node)
	game.world_root.add_child(node)
	_nodes[e.key] = node
	_sprite_things[e.key] = e
	if not still:
		_arrive(e, node)


## The picture of item `item`'s `picture`, read once.
func _sprite_texture(item: Dictionary) -> Texture2D:
	var path := Content.asset(item, "sprites/things/%s.png" % item.picture)
	if not _sprite_textures.has(path):
		var img := Content.picture(path)
		_sprite_textures[path] = ImageTexture.create_from_image(img) if img != null else null
	return _sprite_textures[path]


## The material that shows view `view` of stage `stage` of picture `tex`.
func _sprite_look(item: Dictionary, tex: Texture2D, view: int, stage: int) -> ShaderMaterial:
	var key := "%s/%d/%d" % [item.id, view, stage]
	if not _sprite_materials.has(key):
		# A web's threads are see-through, as on the dewy bushes (Dew).
		var web: bool = float(item.get("web", {}).get("share", 0.0)) > 0.0
		var m := Creatures.PlayerScript.sprite_material(Creatures.SoftShader if web else Creatures.SpriteShader, tex)
		m.set_shader_parameter("frame_uv", Vector4(float(stage) / Placed.MELT_STAGES, float(view) / SPRITE_VIEWS,
			1.0 / Placed.MELT_STAGES, 1.0 / SPRITE_VIEWS))
		m.set_shader_parameter("by_foot" if web else "sun_shadow_free", 1.0)
		_sprite_materials[key] = m
	return _sprite_materials[key]


## The row of a thing's picture the camera sees it by, the thing turned `turn` (Placed:
## 0 its front to the south): SPRITE_FRONT when it faces the camera, SPRITE_BACK when it
## faces away, else SPRITE_LEFT or SPRITE_RIGHT by the side of the screen it looks to.
static func sprite_view(turn: int) -> int:
	var facing: Vector2 = [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)][posmod(turn, 4)]
	var to_camera := facing.dot(-PixelView.up)
	var to_right := facing.dot(PixelView.right)
	if absf(to_camera) >= absf(to_right) - 0.01:
		return SPRITE_FRONT if to_camera > 0.0 else SPRITE_BACK
	return SPRITE_RIGHT if to_right > 0.0 else SPRITE_LEFT


## Somebody hangs on the zip line from `from` to `to` at share `k` of the way (ZipRopes.ridden).
func rope_ridden(from: Vector3i, to: Vector3i, k: float) -> void:
	lines.ridden(from, to, k)


## Where the hands of another player riding a zip line are, their feet at `feet` (ZipRopes.hold).
func rope_over(feet: Vector3) -> Vector3:
	return lines.hold(feet)


## Each frame: the things standing across the build mode's cut of the floors are cut there
## once it moves (_recut); the bees of the hives fly (Bees), the shellfish in the sand breathe
## bubbles (ClamBubbles), a bottle lying near glints (DropGlints), one thrown into the sea floats on (SeaBottles), ore behind the stone struck glints (OreSense); once the camera has turned, the things drawn as pictures show
## the view of them it looks at now; the wind chimes swing and the sundials' shadows turn (GardenDecor); the big snares'
## ropes follow the beasts in them (TrapRopes), the zip lines' hang between their posts (ZipRopes); in the
## farming mode drops hang over the dry beds and sparkles over the ripe (BedMarks); marks over the player's
## animals near (YardMarks).
func update() -> void:
	var cut: int = game.chunks.build_cut + 1 if game.chunks.build_cut >= 0 else -1
	if cut != _cut_at:
		_recut(cut)
	_follow_heat()
	_follow_snow()
	_follow_renewed()
	_follow_days()
	if not _vanes.is_empty():
		_turn_vanes()
	bees.update()
	bubbles.update()
	aquariums.update()
	music_boxes.update()
	glints.update()
	bottles.update((game as Node).get_process_delta_time() if game is Node else 0.0)
	ore_sense.update((game as Node).get_process_delta_time() if game is Node else 0.0)
	wasps.update()
	decor.update()
	ropes.update()
	lines.update()
	ivies.update()
	hedges.update()
	vines.update((game as Node).get_process_delta_time() if game is Node else 0.0)
	baskets.update((game as Node).get_process_delta_time() if game is Node else 0.0)
	drawings.update()
	balls.update((game as Node).get_process_delta_time() if game is Node else 0.0)
	bed_marks.update((game as Node).get_process_delta_time() if game is Node else 0.0)
	yard_marks.update((game as Node).get_process_delta_time() if game is Node else 0.0)
	floor_shade.update()
	if _sprite_things.is_empty() or PixelView.up == _sprite_up:
		return
	_sprite_up = PixelView.up
	for cell: Vector3i in _sprite_things:
		var e: Dictionary = _sprite_things[cell]
		if _nodes.has(cell):
			var item := Items.get_item(e.item)
			_nodes[cell].material_override = _sprite_look(item, _sprite_texture(item), sprite_view(e.get("turn", 0)), Placed.melt_stage(e))


## Leaves out the drawings on `faces`, which the desk shows itself; an empty list shows all again.
func hide_drawings(faces: Array) -> void:
	drawings.hide(faces)


## Puts the arrow of weather vane `e` on its pole `node` (its model's `_arrow` form).
func _add_vane(e: Dictionary, node: MeshInstance3D) -> void:
	var m = VoxelProps.of_item(Items.get_item(e.item), true, "_arrow")
	if m == null:
		return
	var arrow := MeshInstance3D.new()
	arrow.mesh = meshes.of(m)
	arrow.material_override = game.world_mat
	arrow.layers = PixelView.LAYER_THINGS
	arrow.position = VANE_PIVOT
	# Turning, it keeps a box of its own wide enough for any turn and the view's shear.
	arrow.set_meta("own_box", true)
	arrow.custom_aabb = VANE_BOX
	node.add_child(arrow)
	_vanes[e.key] = arrow
	_turn_vanes()


## Turns the vanes' arrows to where the wind comes from (the head, +x of the model, against
## Clock.wind_angle), swinging a little about it the harder it blows.
func _turn_vanes() -> void:
	var clock = game.clock
	var t := Time.get_ticks_msec() / 1000.0
	var blow: float = clampf(clock.storm_wind, 0.0, 2.5)
	for cell: Vector3i in _vanes.keys():
		var arrow: MeshInstance3D = _vanes[cell]
		if not is_instance_valid(arrow):
			_vanes.erase(cell)
			continue
		var swing := sin(t * VANE_SWING_SPEED * (1.0 + 0.3 * blow) + cell.x * 1.7 + cell.z * 0.9) * VANE_SWING * blow
		arrow.rotation.y = PI - float(clock.wind_angle) + swing


func _water_step(e: Dictionary) -> int:
	if not Placed.is_catcher(e):
		return 0
	var step := ceili(Placed.water_share(e) * WATER_STEPS)
	_water_steps[e.key] = step
	return step


## Rain catcher `e` holds more or less water: drawn anew when the step it shows changed; a cup on a trunk with each
## portion of sap run in or taken.
func _on_water_changed(e: Dictionary) -> void:
	if Placed.is_cup(e):
		if _nodes.has(e.key):
			_on_opened(e)
		return
	if _nodes.has(e.key) and _water_steps.get(e.key, 0) != ceili(Placed.water_share(e) * WATER_STEPS):
		_on_opened(e)


## Model `m` with water standing in its basin (_basin) up to `step` of WATER_STEPS: the water
## fills its layers from the bottom up, at least one when there is any.
static func _with_water(m, step: int):
	var layers := _basin(m)
	if layers.is_empty():
		return m
	var filled = _copy_of(m)
	var n := maxi(1, ceili(float(step) / WATER_STEPS * layers.size()))
	for i in mini(n, layers.size()):
		for p: Vector3i in layers[i]:
			filled.set_voxel(p, WATER_COLOR * (1.08 if i == n - 1 and (p.x + p.z) % 5 == 0 else 1.0))
	return filled


## Feeder model `m` with food `id` in its trough (_basin): a `step` of 1 lies on its floor, 2 is heaped to its rim. Its
## top is dappled and ragged along the boards, in the two commonest colours of that food as it lies on the ground.
static func _with_feed(m, id: String, step: int):
	var layers := _basin(m)
	if layers.is_empty():
		return m
	var counts := {}
	var lies = VoxelProps.drop(Items.get_item(id))
	for c: Color in (lies.voxels.values() if lies != null else [FEED_COLOR]):
		counts[c] = counts.get(c, 0) + 1
	var shades := counts.keys()
	shades.sort_custom(func(a: Color, b: Color) -> bool: return counts[a] > counts[b])
	shades = shades.slice(0, 2)
	shades.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() > b.get_luminance())
	var pale: Color = shades[0]
	var dark: Color = shades[-1] if shades.size() > 1 else pale * 0.8
	var filled = _copy_of(m)
	var last := mini(step, layers.size()) - 1
	for i in last + 1:
		for p: Vector3i in layers[i]:
			if i < last:
				filled.set_voxel(p, dark)
				continue
			var by_board := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)].any(
				func(d: Vector3i) -> bool: return m.voxels.has(p + d))
			if not by_board or (p.x + p.z) % 3 > 0:
				filled.set_voxel(p, pale if (p.x * 3 + p.z * 5) % 7 > 1 else dark)
	return filled


## A copy of model `m` to put more voxels into.
static func _copy_of(m):
	var copy = m.get_script().new()
	for p: Vector3i in m.voxels:
		copy.set_voxel(p, m.voxels[p], m.foliage.has(p))
	return copy


## The basin of model `m`, its layers from the lowest up: each empty voxel that, in its own
## layer, is shut in by the model's voxels (not reached from outside the model going north,
## south, east or west).
static func _basin(m) -> Array:
	var lo := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var hi := -lo
	for p: Vector3i in m.voxels:
		lo = Vector3i(mini(lo.x, p.x), mini(lo.y, p.y), mini(lo.z, p.z))
		hi = Vector3i(maxi(hi.x, p.x), maxi(hi.y, p.y), maxi(hi.z, p.z))
	var layers := []
	for y in range(lo.y, hi.y + 1):
		# What of this layer is reached from outside, one cell round the model.
		var out := {}
		var todo: Array[Vector2i] = [Vector2i(lo.x - 1, lo.z - 1)]
		out[todo[0]] = true
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n := c + d
				if n.x < lo.x - 1 or n.x > hi.x + 1 or n.y < lo.z - 1 or n.y > hi.z + 1 or out.has(n) \
						or m.voxels.has(Vector3i(n.x, y, n.y)):
					continue
				out[n] = true
				todo.append(n)
		var inside: Array[Vector3i] = []
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				if not out.has(Vector2i(x, z)) and not m.voxels.has(Vector3i(x, y, z)):
					inside.append(Vector3i(x, y, z))
		if not inside.is_empty():
			layers.append(inside)
	return layers


## Door `e` swung, or fence `e` joins its neighbours anew: drawn anew.
func _on_opened(e: Dictionary) -> void:
	if Placed.Hedges.is_hedge(e):
		hedges.add(e)
		return
	if _undrawn.has([e.key, e.item]):
		return
	if _nodes.has(e.key):
		_nodes[e.key].queue_free()
		_nodes.erase(e.key)
	_on_added(e, true)


func _on_removed(e: Dictionary) -> void:
	if Ivy.is_ivy(e):
		ivies.remove(e.key)
		return
	ivies.changed(e.cell)
	hedges.changed(e.cell)
	if Placed.Hedges.is_hedge(e):
		hedges.remove(e)
		return
	if _undrawn.erase([e.key, e.item]):
		return
	_held_looks.erase(e.key)
	_sprite_things.erase(e.key)
	_vanes.erase(e.key)
	bees.remove(e.key)
	decor.remove(e.key)
	aquariums.remove(e.key)
	music_boxes.remove(e.key)
	baskets.remove(e.key)
	vines.remove(e.key)
	balls.remove(e.key, e.item)
	cooking.remove(e.key)
	if not game.placed.still:
		var now := Time.get_ticks_msec()
		if _gone.size() > 32:
			for c: Vector3i in _gone.keys():
				if now - int(_gone[c][2]) > RENEW_MS:
					_gone.erase(c)
		_gone[e.cell] = [e.item, e.get("turn", 0), now]
	_forget_hung(e)
	if _lamps.has(e.key):
		game.effects.remove_lamp(_lamps[e.key])
		_lamps.erase(e.key)
	for rec: Dictionary in _top_lamps.get(e.key, []):
		game.effects.remove_lamp(rec)
	_top_lamps.erase(e.key)
	if _nodes.has(e.key):
		_nodes[e.key].queue_free()
		_nodes.erase(e.key)
		floor_shade.changed(e)
		GroundShift.thing_changed(_stands_on(e))
	game.effects.remove_window(e.key)
	if Placed.is_greenhouse(e):
		_roof_over(e, -1.0)
	if _fires.has(e.key):
		game.effects.remove_campfire(_fires[e.key])
		_fires.erase(e.key)
		_heat_later()


## Opening `e` came or went: the shutters open on the windows beside it lie on the wall or stand out from it by the room left
## there (ShuttersLook.look_of).
func _mind_shutters(e: Dictionary) -> void:
	if not _in_wall(e):
		return
	var far := Vector2i(ShuttersLook.NEAR, ShuttersLook.NEAR)
	var at := Vector2i(e.cell.x, e.cell.z)
	for o: Dictionary in game.placed.near_role("openings", at - far, at + far):
		if o.has("shutters") and not is_same(o, e) and _nodes.has(o.key) \
				and _nodes[o.key].get_meta("shutters", "") != ShuttersLook.look_of(o, game.placed, game.world):
			_on_opened(o)


## Whether thing `e` closes a gap in a wall: a window, a door in a wall (_shut).
static func _in_wall(e: Dictionary) -> bool:
	return Placed.is_window(e) or Placed.is_door(e) and Placed.is_wall_door(Items.get_item(e.item))


## Door or window `e` came, went or swung: the ground fog goes in through it or no more (RoofMap.let_air).
func _let_air(e: Dictionary) -> void:
	if game.roof != null and game.world != null and _in_wall(e):
		game.roof.let_air(game.world, _shut, Rect2i(e.cell.x, e.cell.z, 1, 1).grow(Placed.size_of(e.item) - 1))


## Whether a window or a shut door stands at `cell` or a cell over it (a sill).
func _shut(cell: Vector3i) -> bool:
	for e: Dictionary in game.placed.near(Vector2i(cell.x, cell.z), Vector2i(cell.x, cell.z)):
		if _in_wall(e) and not e.get("open", false) and e.cell.y - cell.y in [0, 1] \
				and game.placed.cells_of(e).has(Vector3i(cell.x, e.cell.y, cell.z)):
			return true
	return false


## Greenhouse `e`'s square roofed over on the roof map (RoofMap.cover) by its glass `high` cells
## over its level, so no snow lies and no rain falls on its beds; `high` -1 takes the roof off.
func _roof_over(e: Dictionary, high: float) -> void:
	if game.roof == null:
		return
	var n := Placed.size_of(e.item)
	var cols := []
	for dz in n:
		for dx in n:
			cols.append(Vector2i(e.cell.x + dx, e.cell.z + dz))
	game.roof.cover(game.world, cols, int(e.cell.y) + ceili(high) - 1 if high >= 0.0 else -1)


## Thing `e` came while playing (not with the world or a joining): set down, its model
## `node` (null for a campfire or a light, drawn by Effects) drops into place and lands
## with dust and a thud; changed where it stands (a sign written, a thing turned) it does
## not drop, a turned one hops; what comes with the world comes still and silent (on the loading screen, or with
## its chunk: RemotePlaced.still).
func _arrive(e: Dictionary, node: Node3D) -> void:
	if not game.ready_to_play or game.placed.still:
		return
	var was: Array = _gone.get(e.cell, [])
	_gone.erase(e.cell)
	# Fireflies in a jar burned down to the empty jar: they fly off out of it.
	if not was.is_empty() and Items.blinks(was[0]) and Items.burns_to(was[0]) == e.item \
			and Time.get_ticks_msec() - int(was[2]) < RENEW_MS:
		game.effects.release_fireflies(Placed.center(e))
		return
	if not was.is_empty() and was[0] == e.item and Time.get_ticks_msec() - int(was[2]) < RENEW_MS:
		if e.get("sprung", false):
			_go_off(e)
			return
		if was[1] != e.get("turn", 0):
			game.sound.play("place", Placed.center(e))
			if node != null:
				_fall(node, _rest(e), DROP_HEIGHT * HOP, DROP_TIME * 0.6)
		return
	if node == null:
		_land(e)
		return
	_fall(node, _rest(e), DROP_HEIGHT, DROP_TIME).tween_callback(_land.bind(e))


## Trap `e` went off (Placed.spring): the cover breaks under a beast that thuds down, the snare's stem whips up.
func _go_off(e: Dictionary) -> void:
	var at := Placed.center(e)
	var n := float(Placed.size_of(e.item))
	var under: int = game.world.get_cell(e.cell.x - 1, e.cell.y, e.cell.z) if Placed.is_pit(e) else game.world.get_cell(e.cell.x, e.cell.y - 1, e.cell.z)
	game.effects.dust(Vector3(e.cell) * CELL + off_of(e), n, under if under != Mat.AIR else -1)
	if not Placed.is_pit(e):
		game.sound.play("bow_loose", at, 1.0, 0.7)
		game.sound.play("rustle", at, 1.0, 0.8)
		return
	game.sound.play("tool_break", at, 1.0, 0.75)
	game.sound.play("rustle", at, 1.0, 0.7)
	game.sound.play_later(PIT_FALL, "land", at, 1.0, 0.7)
	if game.player != null and at.distance_to(game.player.position) < THUD_NEAR:
		Vibration.play(game, "thud", 0.0, 1.4)


## Culls `node`, which is held up or falls from no higher than `y` world units, loosely (PixelView.cull_margin; the
## models are scaled down to 1/16 and the margin grows the box before that). What stays put is culled by its sheared
## box alone (fit).
static func _loosen(node: Node3D, y: float) -> void:
	(node as GeometryInstance3D).extra_cull_margin = PixelView.cull_margin(y) / node.scale.x


## Drops `node` onto world point `to` from `height` cells over it in `time` seconds,
## faster as it goes; while it is up it is culled loosely (its box is fitted to `to`).
func _fall(node: Node3D, to: Vector3, height: float, time: float) -> Tween:
	_stop_fall(node)
	node.position = to + Vector3(0.0, height * CELL, 0.0)
	_loosen(node, node.position.y)
	var tw := node.create_tween()
	tw.tween_property(node, "position", to, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: node.extra_cull_margin = 0.0)
	node.set_meta("fall", tw)
	return tw


## The drop of `node` still going (_fall, settle) stops where it is: a thing taken up
## while it drops is not pulled down under the finger, nor one settled twice.
func _stop_fall(node: Node3D) -> void:
	if not node.has_meta("fall"):
		return
	var tw: Variant = node.get_meta("fall")
	if tw is Tween and tw.is_valid():
		tw.kill()
	node.remove_meta("fall")


## Built cells fell and things fell apart of decay (Protocol.CRUMBLED; `mats` the material
## of each cell, -1 a thing): dust and bits of the material where each was, and one dull
## knock of the nearest, felt beside the player.
func crumbled(cells: Array, mats: PackedInt32Array) -> void:
	var nearest := INF
	var near := Vector3.INF
	var stuff := -1
	for i in cells.size():
		if not cells[i] is Vector3i:
			continue
		var c: Vector3i = cells[i]
		var m: int = mats[i]
		var under: int = game.world.get_cell(c.x, c.y - 1, c.z) if game.world != null else -1
		var dust_of := m if m >= 0 and m < Mat.COUNT else under
		if game.effects != null:
			game.effects.dust(Vector3(c) * CELL, 1.0, dust_of if dust_of != Mat.AIR else -1)
			if m >= 0 and m < Mat.COUNT:
				game.effects.burst((Vector3(c) + Vector3(0.5, 0.5, 0.5)) * CELL, m, randf() * 0.3)
		var at := (Vector3(c) + Vector3(0.5, 0.0, 0.5)) * CELL
		var d := at.distance_to(game.player.position) if game.player != null else 0.0
		if d < nearest:
			nearest = d
			near = at
			stuff = m
	if near.is_finite() and game.sound != null:
		var hit: String = Mat.RECORDS[stuff].hit if stuff >= 0 and stuff < Mat.COUNT else ""
		game.sound.play(hit if hit != "" else "place", near, 1.0, 0.7)
		game.sound.play("place", near, 0.8, 0.6)
	if nearest < THUD_NEAR:
		Vibration.play(game, "thud", 0.0, 1.4)


## Thing `e` touched the ground: dust of the ground under it from its edges, and a thud,
## lower for a bigger thing.
func _land(e: Dictionary) -> void:
	var c: Vector3i = e.cell
	var n: float = 1.0 if Placed.is_light(e) else float(Placed.size_of(e.item))
	var under: int = game.world.get_cell(c.x, c.y - 1, c.z) if game.world != null else -1
	game.effects.dust(Vector3(c) * CELL + off_of(e), n * 0.75 if Placed.is_light(e) else n, under if under != Mat.AIR else -1)
	game.sound.play("place", Placed.center(e), 1.0, 1.0 if n < 2.0 else 0.8)
	# Set down beside the player, the thud is felt (Vibration "thud").
	if game.player != null and Placed.center(e).distance_to(game.player.position) < THUD_NEAR:
		Vibration.play(game, "thud", 0.0, 1.0 if n < 2.0 else 1.4)


## The standing model of light `id` turned `turn` quarters about its middle.
func _standing_turned(id: String, turn: int) -> Mesh:
	var key := "%s/%d" % [id, turn]
	if not _standing.has(key):
		var m = VoxelProps.standing(Items.get_item(id))
		if turn != 0:
			var turned = m.get_script().new()
			for p: Vector3i in m.voxels:
				var q := p
				for i in turn:
					q = Vector3i(-q.z, q.y, q.x)
				turned.set_voxel(q, m.voxels[p], false, m.glowing.has(p))
			m = turned
		_standing[key] = _light_mesh(m)
	return _standing[key]


## The mesh of light model `m`, every face marked as a light's (ChunkMesher.LIGHT_VOXEL): the view in layers draws it
## whole in the player's room, hung over their head or before them, where it thins out the walls and the ceiling.
static func _light_mesh(m) -> ArrayMesh:
	return m.marked(ChunkMesher.LIGHT_VOXEL).build_mesh()


## The model of light `e` in `node` turned `turn` quarters (as _turn_model does a thing's).
func _turn_light(node: MeshInstance3D, e: Dictionary, turn: int) -> void:
	if node.get_meta("turn", int(e.get("turn", 0))) == turn:
		return
	node.mesh = _light_shape(e, turn)
	node.set_meta("turn", turn)


## Light `e` drawn anew where it hangs: its flowers fell or came back (HangingFlowers).
func redraw_light(e: Dictionary) -> void:
	var node: Node = _nodes.get(e.key)
	if node is MeshInstance3D:
		node.mesh = _light_shape(e, int(node.get_meta("turn", 0)))


## The mesh of light `e` turned `turn` quarters, standing or hung.
func _light_shape(e: Dictionary, turn: int) -> Mesh:
	var hang := Placed.hang_of(e)
	return _standing_turned(e.item, turn) if hang == Placed.HANG_NONE else _hung(e.item, hang, turn, _low(e.cell), baskets.is_bare(e.key)).mesh


## Where the model of thing `e` stands: its north-west cell's corner, a light's in the middle
## of its cell; one hung on a trunk out of its bark (off_of); a ball on the ground, which may slope there.
func _rest(e: Dictionary) -> Vector3:
	if Placed.is_light(e):
		return _lamp_rest(e)
	if Placed.is_ball(e):
		return game.placed.ball_rest(e.cell) - Vector3(0.5, 0.0, 0.5) * CELL
	return Vector3(e.cell) * CELL + off_of(e) + _laid(e.item)


## How much higher than its cell's floor thing `id` is drawn: a tile of the floor (Placed.ON_FLOOR) in the top of its cell,
## TILE_OUT of a voxel over it, so that it shows and nothing on it seems to hang.
static func _laid(id: String) -> Vector3:
	return Vector3(0.0, CELL - (1.0 - TILE_OUT) / 16.0, 0.0) if Placed.rest_of(id) == Placed.ON_FLOOR else Vector3.ZERO


## Where the model of light `e` stands: the middle of its cell's floor; one that floats on the water's top
## in its cell (WorldCells.water_top); one hung on a trunk out of its bark (off_of).
func _lamp_rest(e: Dictionary) -> Vector3:
	var c: Vector3i = e.cell
	var y: float = float(c.y) + (game.world.water_top(c.y) if Placed.floats_light(e) else 0.0)
	return Vector3(c.x + 0.5, y, c.z + 0.5) * CELL + off_of(e)


## How far from its cells the thing or the light `e` is drawn: out of the bark of the trunk it hangs on (BarkHang.off),
## Vector3.ZERO for any other. What looks for it on the screen goes by it too (Gathering, Controls).
func off_of(e: Dictionary) -> Vector3:
	var hung: Dictionary = _hung_things.get(e.key, {})
	return hung.off if not hung.is_empty() else Vector3.ZERO


## Where the insect in place `slot` of case `e`, or the fish there of an aquarium, is drawn, in world units.
func pin_point(e: Dictionary, slot: int) -> Vector3:
	if Placed.is_tank(e):
		return aquariums.point(e, slot)
	var p := InsectCase.middle_of(e.item, slot)
	var side: int = Placed.size_of(e.item) * CELL_VOXELS
	# Turned about the middle of its square, as its model is (_model).
	for i in posmod(int(e.get("turn", 0)), 4):
		p = Vector3(side - p.z, p.y, p.x)
	return (Vector3(e.cell) + p / CELL_VOXELS) * CELL + off_of(e)


## Notes thing `e`, drawn now, when it hangs on a wall or a trunk: how far from its cells it is drawn (off_of) and the
## chunks whose trees it may hang on (seat_hung).
func _note_hung(e: Dictionary) -> void:
	_forget_hung(e)
	var turn := int(e.get("turn", 0))
	var behind := BarkHang.behind(game.placed, e.item, e.cell, turn, Placed.hang_of(e))
	if behind.is_empty():
		return
	_hung_things[e.key] = {"e": e, "off": BarkHang.off_of(game.placed, e), "behind": behind}
	for b in behind:
		var key := WorldData.chunk_key(b.x, b.z)
		if not _hung_in.has(key):
			_hung_in[key] = {}
		_hung_in[key][e.key] = true


func _forget_hung(e: Dictionary) -> void:
	var hung: Dictionary = _hung_things.get(e.key, {})
	_hung_things.erase(e.key)
	for b: Vector3i in hung.get("behind", []):
		var key := WorldData.chunk_key(b.x, b.z)
		if _hung_in.has(key):
			_hung_in[key].erase(e.key)
			if _hung_in[key].is_empty():
				_hung_in.erase(key)


## The trees of chunk `key` are drawn anew (ChunkStreamer.trees_drawn: the chunk came, a tree grew or was felled): what
## hangs on their trunks is drawn where their bark is now (off_of), at once and silent.
func seat_hung(key: Vector2i) -> void:
	for cell: Vector3i in _hung_in.get(key, {}).keys():
		var hung: Dictionary = _hung_things[cell]
		var by_trunk: bool = hung.off != Vector3.ZERO
		for b: Vector3i in hung.behind:
			by_trunk = by_trunk or not game.world.bark_at(b).is_empty()
		if not by_trunk or BarkHang.off_of(game.placed, hung.e).is_equal_approx(hung.off):
			continue
		_on_removed(hung.e)
		_on_added(hung.e, true)
		rehung.emit(hung.e)


## Holds the model of thing `e` up over the north-west cell `corner`, turned `turn` (its own
## when -1), while the build mode drags it (BuildMode; a door into a wall stands in the
## opening it would cut, PlanThings.hold_hole); false when it has no model of its own.
func hold_at(e: Dictionary, corner: Vector3i, turn := -1) -> bool:
	var node: Node3D = _nodes.get(e.key)
	if node == null or not is_instance_valid(node) or not node is MeshInstance3D:
		return false
	_stop_fall(node)
	var light := Placed.is_light(e)
	turn = int(e.get("turn", 0)) if turn < 0 else turn
	if Placed.hangs_back(e.item):
		# Its back to the wall there, as the server will hang it (Placed.move).
		turn = game.placed.wall_turn(e.item, corner, turn)
	if light:
		_turn_light(node, e, turn)
	else:
		_turn_model(node, e, turn)
	node.position = Vector3(corner) * CELL + Vector3(0.0, LIFT * CELL, 0.0) \
		+ BarkHang.off(game.placed, e.item, corner, turn, Placed.hang_of(e)) + _laid(e.item)
	if light:
		node.position += Vector3(0.5, 0.0, 0.5) * CELL
	_loosen(node, node.position.y)
	# Every fire it is carried to lights it and what casts its shadow, not only those it stood by (ReachLayers).
	PixelView.unlit(node)
	for child in node.get_children():
		PixelView.unlit(child)
	# Its flames go with it, as far as it is carried from where it stands.
	if _fires.has(e.key):
		game.effects.shift_fire(_fires[e.key], node.position - _rest(e))
		cooking.shift(e.key, node.position - _rest(e), turn)
	if _lamps.has(e.key):
		game.effects.shift_lamp(_lamps[e.key], node.position - _rest(e))
	_shift_top_lamps(e, node.position - _rest(e))
	return true


## The model of thing `e` in `node` turned `turn` (held up in the build mode and turned
## there); back to its own turn it is its own model again.
func _turn_model(node: MeshInstance3D, e: Dictionary, turn: int) -> void:
	var was: int = node.get_meta("turn", int(e.get("turn", 0)))
	if was == turn:
		return
	var model = _model_of(e, turn)
	_uncut(node)
	_dress(node, model)
	node.set_meta("turn", turn)
	_cut_model(node, e, model)


## Whether thing `id` has a model of its own to show held up or as a ghost of the blueprint
## (hold_new, model_mesh): not a light (a campfire's stones and logs are Effects' model).
static func ghostly(id: String) -> bool:
	return Items.get_item(id).get("prop", "none") != "none" and not Placed.is_light_item(id)


## True for thing `id` a campfire: a fire with no hearth of its own, its model drawn by
## Effects with its flames (Effects.add_campfire, campfire_model).
static func _campfire(id: String) -> bool:
	var probe := {"item": id}
	return Placed.is_fire(probe) and not Placed.is_hearth(probe)


## The mesh of the model of thing `id` turned `turn`, shut (a ghost thing of the blueprint,
## PlanThings, whose shader draws no contour); null for one with no model of its own (ghostly).
func model_mesh(id: String, turn: int) -> Mesh:
	if not ghostly(id):
		return null
	return _model(Items.get_item(id).prop, posmod(turn, 4)).build_mesh(null, VoxelContour.NONE)


## The mesh of ghost thing `id` of the blueprint turned `turn` at `cell` (PlanThings): a thing's model shut
## (model_mesh), a ghost light's standing model or, hung as `hang` says, its hung one; null for none.
func ghost_mesh(id: String, turn: int, hang: int, cell: Vector3i) -> Mesh:
	if not Placed.is_light_item(id):
		return model_mesh(id, turn)
	if hang != Placed.HANG_NONE:
		return _hung(id, hang, turn, _low(cell)).mesh
	return _standing_turned(id, turn)


## A thing new from the bag held up in the air by the build mode over the north-west cell
## `corner`, turned `turn`, before it is set down (BuildMode), in material `look` when given
## (the ghost of the blueprint's things, PlanThings.material: it goes into the blueprint; a
## door or a window into a wall stands in the opening it would cut, PlanThings.hold_hole);
## a light (a torch, a candle) shows its standing model in the middle of cell `corner`, one hung
## (`hang`, Placed.hang_of) hung there and not held up; false
## for one with no model of its own (a campfire). One at a time: drop_new takes it away.
func hold_new(id: String, corner: Vector3i, turn: int, look: Material = null, hang := Placed.HANG_NONE) -> bool:
	var item := Items.get_item(id)
	var kind: String = item.get("prop", "none")
	var light := Placed.is_light_item(id)
	if not ghostly(id) and not light:
		drop_new()
		return false
	var key := "%s/%d/%d" % [id, turn, hang]
	if _held_new == null or not is_instance_valid(_held_new):
		_held_new = MeshInstance3D.new()
		_held_new.scale = Vector3.ONE / 16.0
		_held_new.layers = PixelView.LAYER_MOVING
		game.world_root.add_child(_held_new)
	if _held_new.get_meta("key", "") != key:
		# A light (a torch, a candle) shows its standing model, as set down (_add_lamp).
		if light and hang != Placed.HANG_NONE:
			# One hung on a wall or from a ceiling shows so (Placed.hang_of).
			_held_new.mesh = _hung(id, hang, turn, _low(corner)).mesh
		else:
			_held_new.mesh = _standing_turned(id, turn) if light else _model(kind, turn).build_mesh()
		_held_new.set_meta("key", key)
	if look != null:
		_held_new.material_override = look
	else:
		_held_new.material_override = game.world_mat if light else _material_of(id)
	# A light stands in the middle of its cell (_lamp_rest), a thing at its north-west corner.
	var rest := Vector3(0.5, 0.0, 0.5) if light else Vector3.ZERO
	_held_new.position = (Vector3(corner) + rest) * CELL + Vector3(0.0, 0.0 if hang != Placed.HANG_NONE else LIFT * CELL, 0.0) \
		+ BarkHang.off(game.placed, id, corner, turn, hang) + _laid(id)
	# Culled by its sheared box: a margin all round held it only near the sea's level, so
	# on high ground the preview came and went as the camera turned.
	fit(_held_new)
	return true


## The thing new from the bag held up (hold_new) goes away: set down, the server's thing
## drops in its place.
func drop_new() -> void:
	if _held_new != null and is_instance_valid(_held_new):
		_held_new.queue_free()
	_held_new = null


## Whether a thing new from the bag is held up (hold_new).
func holding_new() -> bool:
	return _held_new != null and is_instance_valid(_held_new)


## The model of thing `e` dragged and not moved (BuildMode): it drops back where it stands.
func settle(e: Dictionary) -> void:
	if _fires.has(e.key):
		game.effects.shift_fire(_fires[e.key], Vector3.ZERO)
		cooking.shift(e.key, Vector3.ZERO, int(e.get("turn", 0)))
	if _lamps.has(e.key):
		game.effects.shift_lamp(_lamps[e.key], Vector3.ZERO)
	_shift_top_lamps(e, Vector3.ZERO)
	var node: Node3D = _nodes.get(e.key)
	if node == null or not is_instance_valid(node):
		return
	if node is MeshInstance3D:
		if Placed.is_light(e):
			_turn_light(node, e, int(e.get("turn", 0)))
		else:
			_turn_model(node, e, int(e.get("turn", 0)))
	var from := node.position
	var to := _rest(e)
	if from.is_equal_approx(to):
		return
	_stop_fall(node)
	_loosen(node, maxf(from.y, to.y))
	var tw := node.create_tween()
	tw.tween_property(node, "position", to, DROP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: node.extra_cull_margin = 0.0)
	node.set_meta("fall", tw)


## Whether the model of thing `e` stands on its cells (not held up by the build mode nor
## dropping); true when it has no model of its own.
func standing(e: Dictionary) -> bool:
	var node: Node3D = _nodes.get(e.key)
	if node == null or not is_instance_valid(node):
		return true
	if Placed.floats_light(e):
		# One floating bobs about its place and glides aside before a boat (GardenDecor._bob).
		return node.position.is_equal_approx(_rest(e) + decor.float_off(e.key))
	return node.position.is_equal_approx(_rest(e))


## The flame and light of light `e` at `cell` moved `by` from where they stand, with its model (a floating
## lantern parted by a boat, GardenDecor._bob).
func shift_lamp(cell: Vector3i, by: Vector3) -> void:
	if _lamps.has(cell):
		game.effects.shift_lamp(_lamps[cell], by)


## Light `e` set down: its model standing in the middle of its cell and its flame on top
## (Effects.add_lamp), lighting as far as the item's `light` (a cold one, `cold_light`: no flame).
func _add_lamp(e: Dictionary) -> void:
	var item := Items.get_item(e.item)
	var turn := int(e.get("turn", 0))
	var hang := Placed.hang_of(e)
	var hung := _hung(e.item, hang, turn, _low(e.cell), baskets.is_bare(e.key)) if hang != Placed.HANG_NONE else {}
	var mesh: Mesh = _standing_turned(e.item, turn) if hung.is_empty() else hung.mesh
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.set_meta("turn", turn)
	node.material_override = game.world_mat
	node.scale = Vector3.ONE / 16.0
	node.position = _lamp_rest(e)
	node.layers = PixelView.LAYER_LAMP
	fit(node)
	game.world_root.add_child(node)
	_nodes[e.key] = node
	if Placed.floats_light(e):
		decor.add_float(e, node)
	if float(item.get("light", 0.0)) <= 0.0:
		# An empty lantern stands cold: no flame, no light.
		return
	var top := mesh.get_aabb().end.y / 16.0
	# A cold light (glowing mushrooms in a jar) glows in the middle of its jar, one burning inside (a carved
	# pumpkin, `glow_inside`) low in its middle, a flame over the top.
	var cold: Variant = Items.cold_light(e.item)
	var lift := Vector3(0.0, top * 0.5 if cold is Color else (top * 0.4 if item.get("glow_inside", false) else top + 0.03), 0.0)
	if not hung.is_empty():
		# One hung burns where its light hangs, not over the top of its chain or bracket.
		lift = (hung.mid if cold is Color else (hung.low if item.get("glow_inside", false) else hung.top)) / 16.0 + Vector3(0.0, 0.03, 0.0)
	_lamps[e.key] = game.effects.add_lamp(node.position + lift, float(item.get("light", 0.0)), e)


## Light `id` hung as `hang` says (Placed.hang_of: on the wall of side SIDES[hang - 1], or from the ceiling turned
## `turn`), its bottom at its cell's floor when `low` (VoxelProps.hung): {"mesh", and "top", "mid", "low" — where
## its flame, its middle and a fire inside are, in voxels from the middle of its cell's floor}; `bare` without its flowers.
func _hung(id: String, hang: int, turn: int, low: bool, bare := false) -> Dictionary:
	var key := "%s/%d/%d/%s/%s" % [id, hang, turn, low, bare]
	if _standing.has(key):
		return _standing[key]
	var ceiling := hang == Placed.HANG_CEILING
	var h := VoxelProps.hung(Items.get_item(id), ceiling, low, bare)
	var quarters := turn if ceiling else hang - 1
	var m = h.model
	if quarters != 0:
		m = m.get_script().new()
		for p: Vector3i in h.model.voxels:
			m.set_like(_quarters(p, quarters), h.model, p)
	var found := {"mesh": _light_mesh(m)}
	for k: String in ["top", "mid", "low"]:
		var v: Vector3 = h[k]
		for i in quarters:
			v = Vector3(-v.z, v.y, v.x)
		found[k] = v
	_standing[key] = found
	return found


## Voxel `p` turned `n` quarters about the model's middle (as _standing_turned turns).
static func _quarters(p: Vector3i, n: int) -> Vector3i:
	for i in n:
		p = Vector3i(-p.z, p.y, p.x)
	return p


## Whether a light hung from the ceiling in `cell` has solid ground right under its cell (it hangs short then).
func _low(cell: Vector3i) -> bool:
	return game.world.is_solid(cell.x, cell.y - 1, cell.z)


func _on_lit_changed(e: Dictionary) -> void:
	if _undrawn.has([e.key, e.item]):
		return
	if e.lit:
		game.effects.remove_campfire(_fires[e.key])
		_add_fire(e)
		cooking.relit(e.key)
	else:
		game.effects.put_out(_fires[e.key])
	_heat_later()
	var node: MeshInstance3D = _nodes.get(e.key)
	if node != null and Placed.is_hearth(e):
		# Its coals and mouth glow while it burns (VoxelModel.glowing), cold once out.
		var model = _model_of(e, int(node.get_meta("turn", e.get("turn", 0))))
		_uncut(node)
		_dress(node, model)
		_cut_model(node, e, model)


## The flames of fire `e` (Effects.add_campfire): a campfire with its ring of stones, a
## fireplace's in the middle of its hearth, low over its floor; a furnace's where its item's
## `flame` is in its model, turned with it, the light `light_lift` voxels over them and `light_out` before them.
func _add_fire(e: Dictionary) -> void:
	var hearth := Vector3.INF
	var light_off := Vector3(0.0, 0.6, 0.0)
	var smoke := Vector3.INF
	if Placed.is_hearth(e):
		var item := Items.get_item(e.item)
		var flame: Vector3 = item.get("flame", Vector3.ZERO)
		if flame == Vector3.ZERO:
			hearth = Placed.center(e) + Vector3(0.0, 0.15 - 0.5 * CELL, 0.0)
		else:
			hearth = _in_model(e, flame)
			light_off = _in_model(e, flame + Vector3(0.0, item.get("light_lift", 9.6), item.get("light_out", 0.0))) - hearth
		var out: Vector3 = item.get("fire", {}).get("smoke", Vector3.ZERO)
		if out != Vector3.ZERO:
			smoke = _in_model(e, out)
	_fires[e.key] = game.effects.add_campfire(Vector3(e.cell) * CELL, game.world_mat, hearth, light_off, smoke)
	game.effects.fire_strength(_fires[e.key], Placed.fuel_share(e))


## The fire drawn at cell `cell` (Effects.add_campfire), empty where there is none.
func fire_at(cell: Vector3i) -> Dictionary:
	return _fires.get(cell, {})


## Point `p` of placed thing `e`'s model (voxels from its north-west corner before it is turned) in the world.
func _in_model(e: Dictionary, p: Vector3) -> Vector3:
	var side := float(Placed.size_of(e.item) * 8)
	for i in posmod(int(e.get("turn", 0)), 4):
		p = Vector3(side - p.z, p.y, p.x)
	return Vector3(e.cell) * CELL + p / 16.0


## A campfire was fed or burned down a little: its flames and light follow what it has
## left (Effects.fire_strength).
func _on_fuel_changed(e: Dictionary) -> void:
	if _fires.has(e.key):
		game.effects.fire_strength(_fires[e.key], Placed.fuel_share(e))


## The fires' warmth on the ground is drawn again at the end of the frame, once for all
## the fires that came, went or changed in it.
func _heat_later() -> void:
	if _heat_queued:
		return
	_heat_queued = true
	_update_heat.call_deferred()


## The warm units of the hot springs near changed (HotSprings).
func warm_again() -> void:
	_heat_later()


func _update_heat() -> void:
	_heat_queued = false
	PixelTextures.set_global("heat_map", game.effects.heat_map(RoofMap.WRAP / 2))


## Shows what lies on the ground in chunk `key` (see WorldData.drops) afresh, all of
## it one mesh: a thing apiece cost a draw call in every light's pass and the sun's
## shadow, some 600 calls round a busy camp on the phone (2026-10-24). A death's sack
## glows (Effects.sack_glow). Things only taken up are folded away in the mesh drawn
## (`_fold_taken`) unless `whole`: a busy chunk's mesh took 16-52 ms to make on the phone
## at every pickup (2026-11-15). The bodies of beasts killed are Creatures' (one new
## falls there, unless the chunk `came` in view just now, ChunkStreamer).
func show_drops(key: Vector2i, whole := false, came := false) -> void:
	_show_bodies(key, came)
	var count: int = game.world.drops_at(key).size()
	if not whole and _fold_taken(key):
		_drops_shown[key] = count
		return
	# More things than drawn, while a chunk round whose own cells changed is still to be
	# rebuilt (ChunkStreamer.edited, the chunks of a felled tree): drawn when it is
	# (drops_rebuilt), so the logs appear as the tree goes. Fewer (taken up) are drawn
	# at once.
	if count > _drops_shown.get(key, 0) and game.chunks.is_shown(key) and _rebuilding_near(key):
		var since: int = _drops_held.get(key, Time.get_ticks_msec())
		if Time.get_ticks_msec() - since < DROPS_HOLD_MS:
			_drops_held[key] = since
			return
	# A felled tree's things wait for it to hit the ground (TreeHits.landing).
	var fx = game.get("effects")
	var trees = fx.trees if fx != null and fx.get("trees") != null else null
	if count > _drops_shown.get(key, 0) and trees != null and trees.landing(key):
		var since: int = _drops_held.get(key, Time.get_ticks_msec())
		if Time.get_ticks_msec() - since < DROPS_HOLD_MS:
			_drops_held[key] = since
			return
	_drops_held.erase(key)
	var had: int = _drops_shown.get(key, 0)
	hide_drops(key)
	if not game.chunks.is_shown(key):
		return
	_drops_shown[key] = count
	# What came under a crown hands just shook drops from it (backlog 2г.2, TreeHits.shaken_over).
	if trees != null and not trees.shaken.is_connected(_on_shaken):
		trees.shaken.connect(_on_shaken)
	if count > had:
		var list: Array = game.world.drops_at(key)
		for i in range(had, count):
			if _fresh.size() > 64:
				_fresh.pop_front()
			_fresh.append([Time.get_ticks_msec(), key, list[i]])
			var over: Array = trees.shaken_over(list[i][1]) if trees != null else []
			if over.is_empty() or Creatures.is_body(list[i]) or not _drop_from(key, list[i], over[0], over[1]):
				wasps.stir(list[i])
	var nodes := []
	var spans := {}
	var parts := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(),
		PackedVector2Array(), PackedColorArray()]
	for d: Array in game.world.drops_at(key):
		if Creatures.is_body(d) or _hidden(d) or _dropping_now(key, d) or _flying_to(d):
			continue
		var look := heap_look(d)
		var model = _drop_model(look)
		var faces: Array = meshes.lying(model)
		var span := [look, parts[0].size(), (faces[0] as PackedVector3Array).size(), null]
		if not spans.has(d[1]):
			spans[d[1]] = []
		spans[d[1]].append(span)
		# Turned in steps of 45 degrees, which keep the pixels tidy.
		var turn := Basis(Vector3.UP, -snappedf(d[2], PI / 4.0))
		parts[0].append_array(Transform3D(turn.scaled(Vector3.ONE / 16.0), d[1]) * (faces[0] as PackedVector3Array))
		parts[1].append_array(Transform3D(turn, Vector3.ZERO) * (faces[1] as PackedVector3Array))
		parts[2].append_array(faces[2])
		parts[3].append_array(meshes.lying_turned(model, posmod(roundi(d[2] / (PI / 4.0)), 8)))
		parts[4].append_array(faces[4])
		if d[0] == Items.SACK:
			span[3] = game.effects.sack_glow(d[1])
			nodes.append(span[3])
	if not parts[0].is_empty():
		var mesh: ArrayMesh = meshes.mesh_of(parts)
		game.perf.mark("props")
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = game.world_mat
		node.layers = PixelView.LAYER_THINGS
		fit(node)
		game.world_root.add_child(node)
		nodes.append(node)
		_drop_spans[key] = spans
	drop_nodes[key] = nodes


## Thing `d` lying in chunk `key` falls onto its place from `height` world units over it, `delay` seconds
## from now: a model of its own until it lands, when the chunk's things are drawn again with it
## (show_drops leaves it out meanwhile, _dropping_now). False when it has nowhere to drop from.
func _drop_from(key: Vector2i, d: Array, height: float, delay: float) -> bool:
	if height <= 0.0:
		return false
	var model = _drop_model(heap_look(d))
	var faces: Array = meshes.lying(model)
	var turn := Basis(Vector3.UP, -snappedf(d[2], PI / 4.0))
	var node := MeshInstance3D.new()
	node.mesh = meshes.mesh_of([Transform3D(turn.scaled(Vector3.ONE / 16.0), Vector3.ZERO) * (faces[0] as PackedVector3Array),
		Transform3D(turn, Vector3.ZERO) * (faces[1] as PackedVector3Array), faces[2],
		meshes.lying_turned(model, posmod(roundi(d[2] / (PI / 4.0)), 8)), faces[4]])
	node.material_override = game.world_mat
	node.layers = PixelView.LAYER_THINGS
	var to: Vector3 = d[1]
	node.position = to + Vector3(0.0, height, 0.0)
	_loosen(node, node.position.y)
	game.world_root.add_child(node)
	if not _dropping.has(key):
		_dropping[key] = []
	var one := [d.duplicate(), node]
	_dropping[key].append(one)
	var tw := node.create_tween()
	# Off the crown at a random moment of the shake, falling as a thing falls (from rest, faster and faster).
	tw.tween_interval(delay + randf() * SHAKEN_SPREAD)
	tw.tween_property(node, "position", to, sqrt(2.0 * height / SHAKEN_G)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(node, "position", to + Vector3(0.0, SHAKEN_HOP, 0.0), 0.08).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "position", to, 0.08).set_ease(Tween.EASE_IN)
	tw.tween_callback(_dropped.bind(key, one))
	return true


## Hands shook a tree with its foot at `foot` (TreeHits.shaken): the things that came under it just before
## (FRESH_MS, their chunk drawn before the shake was told) drop from its crown all the same.
func _on_shaken(_foot: Vector3) -> void:
	var trees = game.effects.trees
	var now := Time.get_ticks_msec()
	var redraw := {}
	for f: Array in _fresh:
		if now - int(f[0]) > FRESH_MS or _dropping_now(f[1], f[2]):
			continue
		var over: Array = trees.shaken_over(f[2][1])
		if not over.is_empty() and not Creatures.is_body(f[2]) and game.world.drops_at(f[1]).has(f[2]):
			if _drop_from(f[1], f[2], over[0], over[1]):
				wasps.hold(f[2][1])
				redraw[f[1]] = true
	for key: Vector2i in redraw:
		show_drops(key, true)


## Thing `one` ([its record, its model]) shaken off a tree landed: it joins chunk `key`'s things drawn.
func _dropped(key: Vector2i, one: Array) -> void:
	if is_instance_valid(one[1]):
		one[1].queue_free()
	var list: Array = _dropping.get(key, [])
	list.erase(one)
	if list.is_empty():
		_dropping.erase(key)
	if game.sound != null:
		game.sound.play("place", one[0][1], 0.35, 1.5)
	# A wasp nest lets its swarm out as it lands (Wasps.WAKE).
	wasps.stir(one[0])
	if game.chunks.is_shown(key):
		show_drops(key, true)


## A shot (fly_shot) got where it lands: the thing lying there is drawn.
func _landed(key: Vector2i, one: Array) -> void:
	_flying.erase(one)
	if game.chunks.is_shown(key):
		show_drops(key, true)


## Whether thing `d` lying on the ground is a shot still flying there (fly_shot): beside where it lands, up to the
## time it gets there (a fallen arrow can lie a cell lower than the point it flew to).
func _flying_to(d: Array) -> bool:
	if _flying.is_empty() or not d[1] is Vector3:
		return false
	var now := Time.get_ticks_msec()
	for one: Array in _flying:
		var at: Vector3 = one[1]
		if d[0] == one[0] and now < int(one[2]) and Vector2(d[1].x - at.x, d[1].z - at.z).length() < 0.5 * CELL:
			return true
	return false


## Whether thing `d` of chunk `key` is still falling off a tree (_drop_from).
func _dropping_now(key: Vector2i, d: Array) -> bool:
	for one: Array in _dropping.get(key, []):
		if one[0] == d:
			return true
	return false


## Shows the crumbs of what was put in each bed of chunk `key` (_crumbs_of: compost, volcanic ash, pumice), all in
## one mesh; called when the chunk's plants are drawn anew (ChunkStreamer), as a bed's record changes with them.
func show_fed(key: Vector2i) -> void:
	hide_fed(key)
	var beds: Dictionary = game.world.fields_in(key)
	if beds.is_empty():
		return
	var arrays := []
	for cell: Vector3i in beds:
		for one: Array in _crumbs_of(beds[cell]):
			if arrays.is_empty():
				for a in one:
					var none = a.duplicate()
					none.clear()
					arrays.append(none)
			# Turned a quarter or not, which keeps the crumbs between the crop's rows.
			var turn := Basis(Vector3.UP, -PI / 2.0 * float(hash(cell) & 3))
			var at := Vector3(cell.x + 0.5, cell.y + 1.0, cell.z + 0.5) * CELL
			arrays[0].append_array(Transform3D(turn.scaled(Vector3.ONE / 16.0), at) * (one[0] as PackedVector3Array))
			arrays[1].append_array(Transform3D(turn, Vector3.ZERO) * (one[1] as PackedVector3Array))
			for i in range(2, 5):
				arrays[i].append_array(one[i])
	if arrays.is_empty():
		return
	var node := MeshInstance3D.new()
	node.mesh = meshes.mesh_of(arrays)
	node.material_override = game.world_mat
	node.layers = PixelView.LAYER_THINGS
	fit(node)
	game.world_root.add_child(node)
	_fed_nodes[key] = node


## Whether chunk `key` shows heaps of show_fed.
func fed_shown(key: Vector2i) -> bool:
	return _fed_nodes.has(key)


## Takes the heaps of show_fed off chunk `key`.
func hide_fed(key: Vector2i) -> void:
	if _fed_nodes.has(key):
		(_fed_nodes[key] as Node).queue_free()
		_fed_nodes.erase(key)


## The crumbs the bed of record `f` shows, each as arrays of a mesh (_fed_arrays): its fertiliser's (compost, manure, or
## ash that lasts several harvests: WorldActions.lasts_of), and the pumice in it (keeps_of).
func _crumbs_of(f: Array) -> Array:
	var out := []
	if WorldActions.fed_of(f) > 1.0:
		out.append(_fed_arrays(FED if WorldActions.lasts_of(f) == 0 else FED_LASTING, WorldActions.fed_of(f)))
	if WorldActions.keeps_of(f) > 1.0:
		out.append(_fed_arrays(FED_WET, WorldActions.keeps_of(f)))
	return out.filter(func(one: Array) -> bool: return not one.is_empty())


## The item whose crumbs of kind `kind` (FED and on) lie in a bed that grows or stays wet `times` times: the bed's record
## has the number alone, so it is the one that gives it, or the nearest to it; {} for none.
static func fed_item(kind: String, times: float) -> Dictionary:
	var best := {}
	var best_off := INF
	for id: String in Items.IDS:
		var item := Items.get_item(id)
		var of := ""
		var gives: float = item.get("fertilises", 0.0)
		if gives > 0.0:
			of = FED if item.feeds_for <= 1 else FED_LASTING
		elif item.get("keeps_wet", 0.0) > 1.0:
			of = FED_WET
			gives = item.keeps_wet
		if of == kind and absf(gives - times) < best_off - 0.001:
			best = item
			best_off = absf(gives - times)
	return best


## The faces of the crumbs of kind `kind` (FED and on) of the item that does `times` (fed_item), as PropMeshes.lying
## gives them: its model `<model>_bed`, else its own model; [] for none.
func _fed_arrays(kind: String, times: float) -> Array:
	var key := "%s|%.2f" % [kind, times]
	if _crumbs.has(key):
		return _crumbs[key]
	var arrays := []
	var item := fed_item(kind, times)
	if not item.is_empty():
		var model = VoxelProps.of_item(item, true, "_bed")
		if model == null:
			model = VoxelProps.drop(item)
		if model != null:
			arrays = PropMeshes.parts_of(model.whole_faces(null, VoxelContour.NONE))
	_crumbs[key] = arrays
	return arrays


## Folds away in chunk `key`'s mesh of things lying (show_drops) each thing no longer
## there: its vertices all go to one point, so it draws nothing. False (nothing done)
## when the chunk shows no such mesh or something lies there that the mesh lacks.
func _fold_taken(key: Vector2i) -> bool:
	var spans: Dictionary = _drop_spans.get(key, {})
	var nodes: Array = drop_nodes.get(key, [])
	if spans.is_empty() or nodes.is_empty() or not nodes[-1] is MeshInstance3D:
		return false
	var left := {}
	for at: Vector3 in spans:
		left[at] = (spans[at] as Array).duplicate()
	for d: Array in game.world.drops_at(key):
		if Creatures.is_body(d) or _hidden(d):
			continue
		var look := heap_look(d)
		var here: Array = left.get(d[1], [])
		var found := -1
		for i in here.size():
			if here[i][0] == look:
				found = i
				break
		if found < 0:
			return false
		here.remove_at(found)
	var mesh: ArrayMesh = (nodes[-1] as MeshInstance3D).mesh
	var format := mesh.surface_get_format(0)
	var total := mesh.surface_get_array_len(0)
	var stride := RenderingServer.mesh_surface_get_format_vertex_stride(format, total)
	var start := RenderingServer.mesh_surface_get_format_offset(format, total, Mesh.ARRAY_VERTEX)
	for at: Vector3 in left:
		for span: Array in left[at]:
			var nothing := PackedByteArray()
			nothing.resize(int(span[2]) * stride)
			mesh.surface_update_vertex_region(0, start + int(span[1]) * stride, nothing)
			if span[3] != null:
				(span[3] as Node).queue_free()
				nodes.erase(span[3])
			(spans[at] as Array).erase(span)
	return true


## The player's tool struck stone at `cell`, meeting it `delay` seconds from now: ore hidden
## behind it may glint (OreSense, the miner's sense).
func ore_struck(cell: Vector3i, delay: float) -> void:
	ore_sense.struck(cell, delay)


## Draws a shot in flight (WorldActions.shoot, its `shot`: [kind, from, to, seconds], and how high over its way
## it flies at most, world units, for one thrown high: a bottle into the sea): the model of the thing shot flies from
## `from` to `to` (world units) in a low arc, turned along its way, and is gone where it lands (it lies there as a
## drop); it leaves `later` seconds from now.
func fly_shot(shot: Array, later := 0.0) -> Node3D:
	var node := MeshInstance3D.new()
	node.mesh = meshes.of(_drop_model(shot[0]))
	node.material_override = game.world_mat
	var from: Vector3 = shot[1]
	var to: Vector3 = shot[2]
	var flat := Vector2(to.x - from.x, to.z - from.z)
	var turn := Basis(Vector3.UP, -flat.angle()).scaled(Vector3.ONE / 16.0)
	node.transform = Transform3D(turn, from)
	# A fifth: how high over its way it flies at most (a bottle thrown into the sea, high).
	var arc: float = float(shot[4]) if shot.size() > 4 else flat.length() * 0.12
	_fit_way(node, from, to, arc)
	game.world_root.add_child(node)
	var item := Items.get_item(shot[0])
	if float(item.get("shot", {}).get("burning", 0.0)) > 0.0:
		# Burning on where it lies, but in the water.
		var c := Vector3i((to / CELL).floor())
		var wet: bool = Mat.WATER in [game.world.get_cell(c.x, c.y, c.z), game.world.get_cell(c.x, c.y - 1, c.z)]
		game.effects.fly_burning(node, turn * Vector3(4.0, 1.0, 0.0), to, 0.0 if wet else item.shot.burning)
	var tween := node.create_tween()
	if later > 0.0:
		# Shown only once it leaves the hand (an arrow loosed on the shot's third frame).
		node.visible = false
		tween.tween_interval(later)
		tween.tween_callback(node.show)
	tween.tween_method(func(k: float) -> void:
		node.position = from.lerp(to, k) + Vector3(0.0, sin(k * PI) * arc, 0.0), 0.0, 1.0, maxf(0.05, float(shot[3])))
	tween.tween_callback(node.queue_free)
	if Tools.bursts(item):
		# A snowball breaks up where it hits, nothing lies there.
		tween.tween_callback(_burst_there.bind(item, to))
		return node
	# The thing the server laid where it lands waits for it (_flying_to), drawn again as it gets there.
	var key := Vector2i(floori(to.x / CELL) >> WorldData.SHIFT, floori(to.z / CELL) >> WorldData.SHIFT)
	# (What lies there is what is left of a shot that burns, `spent`.)
	var lies: String = item.get("shot", {}).get("spent", "") if item.get("shot", {}).get("spent", "") != "" else shot[0]
	var one := [lies, to, Time.get_ticks_msec() + int((later + maxf(0.05, float(shot[3]))) * 1000.0)]
	_flying = _flying.filter(func(f: Array) -> bool: return Time.get_ticks_msec() < int(f[2]))
	_flying.append(one)
	if game.chunks.is_shown(key):
		show_drops(key, true)
	tween.tween_callback(_landed.bind(key, one))
	# Into the water: a splash and rings where it lands.
	if game.effects != null and game.effects.water != null:
		tween.tween_callback(game.effects.ring.bind(to + Vector3(0.0, 1.0, 0.0), true))
	return node


## A thrown thing (item record `item`) breaks up at world point `at` into bits of its material (`bursts`), a soft thud
## of snow with it.
func _burst_there(item: Dictionary, at: Vector3) -> void:
	var m: int = Mat.index(item.shot.bursts)
	if m >= 0 and game.effects != null:
		game.effects.splat(at, m)
	if game.sound != null:
		game.sound.play("land_snow", at, 0.8, randf_range(1.25, 1.5))


## Culls `node`, which flies from `from` to `to` (its model there already), at most `arc` over the straight way, by the
## sheared box of its whole way (fit), grown by the way's length as the box goes along with it: the margin alone (a
## shear of y units north) culled it high over the sea's level, and only its shadow flew.
static func _fit_way(node: MeshInstance3D, from: Vector3, to: Vector3, arc := 0.0) -> void:
	var way := AABB(from, Vector3.ZERO).expand(to).expand((from + to) * 0.5 + Vector3(0.0, arc, 0.0))
	way = way.grow(way.size.length())
	node.custom_aabb = node.transform.affine_inverse() * PixelView.sheared_box(way, FIT_MARGIN)


## A bottle thrown into the sea (SeaPost): seconds of the arm's swing, seconds it flies, how high over the straight way
## to the water it goes (cells), and how far from the thrower it may come down (world units over the ground: another
## player's game says where).
const CAST_SWING := 0.7
const CAST_TIME := 0.9
const CAST_ARC := 2.5
const CAST_FAR := 8.0


## `figure` (Player: the player's own, or another's, Others) throws bottle `kind` ("": the one the sea carries, as
## another player's game does not name it) into the sea over ground point `to` (world units): it turns to the water and
## swings its arm, the bottle in its hand until the strike (Player.throw), then the bottle flies there (fly_shot) and
## floats on a while (SeaBottles).
func cast(figure, to: Vector3, kind := "") -> void:
	if kind == "":
		for id: String in Items.IDS:
			if SeaPost.sealed(id):
				kind = id
				break
	if kind == "" or Vector2(to.x - figure.position.x, to.z - figure.position.z).length() > CAST_FAR:
		return
	to.y = (game.world.sea_level + 1.1) * CELL
	figure.throw(game.hands.look(kind), CAST_SWING, to, _cast_off.bind(kind, to))


## The bottle leaves the hand at `from`.
func _cast_off(from: Vector3, kind: String, to: Vector3) -> void:
	if game.sound != null:
		game.sound.play("swish", from)
	fly_shot([kind, from, to, CAST_TIME, CAST_ARC * CELL])
	bottles.add(meshes.of(_drop_model(kind)), from, to, CAST_TIME)


## Frees what was drawn lying in chunk `key`, as its chunk goes from the screen.
func hide_drops(key: Vector2i) -> void:
	for node: Node in drop_nodes.get(key, []):
		node.queue_free()
	drop_nodes.erase(key)
	_drops_shown.erase(key)
	_drop_spans.erase(key)
	if game.creatures != null and not game.chunks.is_shown(key):
		game.creatures.hide_bodies(key)


## The bodies of the beasts killed lying in chunk `key` (Creatures.show_bodies), drawn
## while the chunk is.
func _show_bodies(key: Vector2i, came: bool) -> void:
	if game.creatures == null:
		return
	if game.chunks.is_shown(key):
		game.creatures.show_bodies(key, game.world.drops_at(key), came)
	else:
		game.creatures.hide_bodies(key)


## A chunk's new mesh is shown (ChunkStreamer): the things that waited for it are drawn.
func drops_rebuilt() -> void:
	for key: Vector2i in _drops_held.keys():
		show_drops(key)


## Whether chunk `key` or one beside it had its own cells changed and waits to be
## rebuilt, or is being (ChunkStreamer.edited); a chunk rebuilt only because it is near
## the change does not count.
func _rebuilding_near(key: Vector2i) -> bool:
	var edited: Dictionary = game.chunks.edited
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if edited.has(key + Vector2i(dx, dz)):
				return true
	return false


## What thing `d` lying on the ground (WorldData.drops) is drawn as: its kind, and past a `#` the number of the bigger
## model a heap of so many has (its item's `heap_models`), none for the least.
static func heap_look(d: Array) -> String:
	var form := 1
	for n: int in Items.get_item(d[0]).get("heap_models", []):
		if WorldActions.count(d) >= n:
			form += 1
	return d[0] if form == 1 else "%s#%d" % [d[0], form]


## Culls `node` (a model of the things placed or lying) by the box of what it draws in
## the views the camera shows or turns to (PixelView.sheared_box).
func fit(node: MeshInstance3D) -> void:
	var to_world := node.transform
	var own: AABB = node.get_meta("box", node.mesh.get_aabb())
	var box := PixelView.sheared_box(to_world * own, FIT_MARGIN)
	node.custom_aabb = to_world.affine_inverse() * box
	# A window's glass lit from inside (WindowGlow) is culled with it.
	for child in node.get_children():
		if child is MeshInstance3D and not child.has_meta("own_box"):
			(child as MeshInstance3D).custom_aabb = node.custom_aabb


## The models of the things set down and lying in the rectangle of the world from `lo` to `hi` (x and z), and what casts
## their shadows, each with the box it takes up there, for the lights with a real shadow (ReachLayers.standing):
## [[GeometryInstance3D, AABB], …]. Not a ball, which rolls off.
func standing_in(lo: Vector2, hi: Vector2) -> Array:
	var nodes := []
	for e: Dictionary in game.placed.near(Vector2i((lo / CELL).floor()), Vector2i((hi / CELL).floor())):
		if not Placed.is_ball(e):
			nodes.append(_nodes.get(e.key))
	var from := Vector2i((lo / (WorldData.CHUNK * CELL)).floor())
	var to := Vector2i((hi / (WorldData.CHUNK * CELL)).floor())
	for z in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			nodes.append_array(drop_nodes.get(Vector2i(x, z), []))
			nodes.append(_fed_nodes.get(Vector2i(x, z)))
	var out := []
	for node in nodes:
		if not is_instance_valid(node) or not node is MeshInstance3D or node.layers & PixelView.REACHABLE == 0:
			continue
		var box: AABB = node.transform * node.get_meta("box", node.mesh.get_aabb())
		out.append([node, box])
		for child in node.get_children():
			if child is GeometryInstance3D and child.layers & PixelView.REACHABLE != 0:
				out.append([child, box])
	return out


## Fits the boxes of every model again for the views the camera shows now (see
## ChunkStreamer.refit_boxes).
func refit_boxes() -> void:
	for node: MeshInstance3D in _nodes.values():
		fit(node)
	if holding_new():
		fit(_held_new)
	for nodes: Array in drop_nodes.values():
		for node: Node in nodes:
			if node is MeshInstance3D:
				fit(node)
	floor_shade.refit()
	ivies.refit()
	hedges.refit()
	drawings.refit()


## The model a thing lying on the ground is drawn with as `look` (heap_look): its item's own, or that of a heap of it, a
## clod of the block's colour for a block, else a bundle, one for all.
func _drop_model(look: String):
	if not _drop_models.has(look):
		var kind := look.get_slice("#", 0)
		var heap := "_" + look.get_slice("#", 1) if look.contains("#") else ""
		var item := Items.get_item(kind)
		var m := Mat.index(item.get("place", "")) if item.get("model", "") == "" and kind != Items.SACK else -1
		var model = VoxelProps.sack() if kind == Items.SACK else (VoxelProps.block(PixelTextures.tint(m)) if m >= 0 else VoxelProps.of_item(item, true, heap))
		_drop_models[look] = model if model != null else _drop_models.get_or_add("", VoxelProps.bundle())
	return _drop_models[look]


## A thing taken from the ground at `from` flies to the player and is gone.
func fly(kind: String, from: Vector3, _by: Object = null) -> void:
	var node := MeshInstance3D.new()
	node.mesh = meshes.of(_drop_model(kind))
	node.material_override = game.world_mat
	node.scale = Vector3.ONE / 16.0
	node.position = from
	# Behind the figure's waist, not before it: what covers the figure shows it through, blue, as a wall does (xray).
	var to: Vector3 = game.player.position + Vector3(PixelView.up.x, 0.0, PixelView.up.y) * FLY_BEHIND
	_fit_way(node, from, to)
	game.world_root.add_child(node)
	var tw := node.create_tween()
	tw.tween_property(node, "position", to, FLY_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(node.queue_free)


## A bush disappears when its cell is filled or the ground under it is dug. A cell built
## or taken away over a lit fire may put a roof over it or take it off (Effects.sheltered):
## the fires' warmth is drawn again for the roofs (b of Effects.heat_map).
func on_cell_changed(cell: Vector3i) -> void:
	WorldActions.bushes_lose_ground(game.world, cell)
	cooking.on_cell_changed(cell)
	floor_shade.on_cell_changed(cell)
	ivies.changed(cell)
	var reach: int = game.effects.SHELTER_REACH + 2
	for at: Vector3i in _fires:
		if cell.y > at.y and absi(cell.x - at.x) <= reach and absi(cell.z - at.z) <= reach:
			_heat_later()
			return



## Whether the things lying in chunk `key` are shown (have their nodes).
func drops_shown(key: Vector2i) -> bool:
	return drop_nodes.has(key)
