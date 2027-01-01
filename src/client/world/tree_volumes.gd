extends RefCounted
## The trees drawn in 3D (the pseudo-3D trees: the library's plan/design/trees-requirements.md): a species is drawn
## from the `volume` file its look.yaml names (tools/art/trees/src/export_p3d.py, from its approved mockup), its tree
## laid out in 3D: its crown's leaf clumps, fronds or hanging bunches (the willow's) as cards, a palm's leaves as strips
## along their blades, the dark core inside the crown (a palm's heart) and the trunk, the limbs and the roots as
## meshes, all of a chunk's trees one mesh (build) of two surfaces, the crowns' and the wood's, drawn
## by tree_volume.gdshader (its light, the sun's shadow, the wind, the window round the player, the fog): the crowns by
## the shader as it is, the wood by its TUBES copy, whose next pass (TUBES and OUTLINE) draws the outline round all
## the wood together, and their shadows by its CASTER copy into the sun's shadow map (variant). So are the stump a
## felled tree leaves (Growth.stump_look), the pieces of wood lying in the woods (Growth.piece_look) and a felled tree
## falling (falling_mesh, TreeHits.fall): its own copy turned over by the shader about its stump's cut. A species
## without the file has no grown trees drawn (Trees.check says so).
##
## Each look's mesh comes ready from the file (its corners in the tree's own frame, see export_p3d.py): a tree is it
## turned by its turn (Growth.turn_of) and moved to its foot, and the trees of a chunk are those appended, with no loop
## over the corners here (the arrays are turned and joined by the engine). A corner takes 68 bytes: its position,
## normal, uv and foot (UV2) as the engine keeps them, its tree's (COLOR: its species' ramp row, drawing, bark map and
## its turn, TURN_HIGH, which a broadleaf's leaves undo to look their lump's normal up in its map) a byte each, its
## own (CUSTOM0) and its crown's spheroid (CUSTOM1) as floats (as halves the Compatibility renderer reads only their
## first two, see docs/systems/rendering/pitfalls.md).
##
## The files are read when the materials are given (use_materials, at the game's start): the build keeps them parsed
## and their bytes decoded (baked, tools/content_cache.gd). The species' colours (their ramps, a row a species: RAMP_W)
## lie in the drawings' atlas (codes) under the drawings, the bushes' after them.

const Content := preload("res://src/shared/content/content.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Foliage := preload("res://src/client/world/foliage.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")
const WorldCells := preload("res://src/shared/world/world_cells.gd")
const Trunks := preload("res://src/client/world/trunk_mesher.gd")
const CrownRoom := preload("res://src/client/world/crown_room.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Journal := preload("res://src/shared/log/journal.gd")

const CELL := WorldCells.CELL
## How many frond drawings and sets of leaf modules the shader takes (its uniform arrays; the broadleaf species of
## one leaf style share its set; a leafy bush's clump drawings a set of its own, the juniper's frond its own), and how
## many bark maps: one a species, and behind the most of those one a bush (both told by COLOR.b from 0, a bush's corner
## by its COLOR.r). COLOR.g keeps the drawing in its 4 low bits: at most 16.
const DRAWINGS := 16
const BARKS := 32
const BUSH_BARKS := 16
## A tree's turn (Growth.turn_of: TreeLooks.TURNS-ths) in its corners' COLOR: its low 3 bits in the alpha (with the
## step of its own height x 8 and FALLING), its high ones in the blue over the bark map (BARKS) x this (_Surface.add).
const TURN_HIGH := BARKS
## Texels of a species' ramp row (in `codes` from ramps_y, a row a species: ramp_rows, COLOR.r): its leaves' 7 steps,
## its bark's 4 from 7, the colour its leaves' middle step turns in autumn (AUTUMN_AT: alpha 0 for the season's shared
## tint), then (from DRY_AT) the 7 steps of the dry leaves kept in winter and (BLOSSOM_AT) of the
## blossom (alpha 0 where it has none), then (WOOD_AT) the colours of its stumps' cut wood, 6 steps and the resin's,
## then (FRUIT_AT) its fruit's colour in summer (alpha 0: none), a texel left empty (a fruit's size and pairs come
## with its card: _fruits), its other shades (up to 3 more: look.yaml's `fruit` list),
## then (FRUIT_UNRIPE_AT) its green and turning colours while it ripens (alpha 0: it hangs ripe)
## (look.yaml's leaves, bark, dry, blossom, wood; tree_volume.gdshader's ramp, tree_seasons.gdshaderinc's SEASON_*).
const RAMP_W := 40
const AUTUMN_AT := 11
const FRUIT_AT := 33
## How many colours a species' fruit may have (tree_seasons.gdshaderinc's FRUIT_SHADES).
const FRUIT_SHADES := 4
## Where a ripening fruit's green and turning colours are (look.yaml `fruit_unripe`: Sky.fruit_ripe).
const FRUIT_UNRIPE_AT := 38
const DRY_AT := 12
const BLOSSOM_AT := 19
const WOOD_AT := 26
## Texels of a bush's ramp row (in `codes`, bush_ramps_y: COLOR.r 128 + its row), as a species': its leaves'
## 7 steps, its bark's 4, its berries' colour, the colour its leaves' middle step turns in autumn (export_bush.py's
## `ramp`; none: the season's shared tint).
const BUSH_RAMP := 13
const BUSH_AUTUMN_AT := 12
## Added to a picked bush's year in its corners (COLOR.g + 128: tree_volume.gdshader shows its berries gone), and to
## a tree's whose ripe fruit has all been picked (fruit_picked: its fruit gone).
const PICKED := 8
## How many sets of a willow's bunch drawings the shader takes (its bunch_cells, bunch_sizes).
const BUNCHES := 2
## The codes atlas's width at most (px): the species' drawings side by side in rows (1024 wide, the bushes took its
## height past the 2048 a phone surely takes: as wide, it is some 1250 high).
const ATLAS_W := 2048
## The most quads a chunk's mesh may have (its index array is cut from one made once).
const MAX_QUADS := 1 << 16
## A sapling's stages (Plants.stage: the sprout, the shoot, two small trees), each with its looks' variants (volume.yaml `sapling`).
const SAPLING_STAGES := 4
## What a tree does over the year, as the shader's seasons take it (tree_seasons.gdshaderinc: COLOR.g's high bits, the
## drawing + 16 x this): an evergreen (snow lies on it), one going bare, one keeping its dry leaves under the snow, a
## dead tree, a tree of the hot zones (no snow, no dry leaves; year_of picks them).
const YEAR_EVERGREEN := 0
const YEAR_BARE := 1
const YEAR_DRY := 2
const YEAR_DEAD := 3
const YEAR_HOT := 4
## The berries a bare bush or tree keeps on its twigs in winter (its record's `winter_fruit`, backlog 2д.4: rowan, rose
## hip, guelder rose): laid as their own part with this year (winter_berries), drawn without the leaves round them.
const YEAR_BERRIES := 5
## Added to a falling tree's turn in its corners' COLOR.a (falling_mesh; tree_volume.gdshader's FALLING).
const FALLING := 128
## World units the shader lays a card out past its place (a clump's half side and LIFT, the wind): the margin
## of a chunk's culling box.
const CARD_ROOM := 1.2
## The low copy of a tree's shadow (the fourth surface, `low`): only the quads of its lighter copy that reach under
## this height over its foot (world units). A fire's, a torch's or a lamp's real shadow takes it: tree_volume's CASTER
## lays whatever stands over the light (0.6-1.0 over its ground) flat at the light's height anyway, but a phone still
## shaded every corner of every crown six times, once a face of the cube (Mali-G76, 2026-12-10: the crowns were
## ~145k of the fire's ~320k primitives). The cards reach round their corners (CARD_ROOM), the ground slopes: room.
const LOW_CUT := 2.5
## The leaves of the year as the 3D trees' meshes follow them (stage, set_leaves: Sky.leaf_amount): whole (summer, a
## spring come), going (under BARE_UNDER: the trees going bare add their winter, a look's `winter_*`: the
## wood their crown hid, the twigs, p3d_seasons.py), gone (under GONE_UNDER: the trees
## going bare leave their crown out, none of its cards left: tree_seasons.gdshaderinc's year_leaves).
const LEAVES_WHOLE := 0
const LEAVES_GOING := 1
const LEAVES_GONE := 2
const BARE_UNDER := 0.995
const GONE_UNDER := 0.551
## The crown rings' height step (crown_rings), world units, and how far round its middle a clump's leaves reach (its
## card is tree_volume.gdshader's MODULE px across, its leaves less).
const RING_STEP := 0.25
## The spots of sun in the trees' shade (spot; tree_volume.gdshader's SPOT_*): a cell of the ground they stand in, world
## units, how many cells to a side before they repeat, how many in a hundred have one, and its radius in cells.
const SPOT_CELL := 0.7
const SPOT_SIDE := 32
const SPOT_SHARE := 60
const SPOT_LEAST := 0.18
const SPOT_MOST := 0.4
## A crown's dark core quad's CUSTOM0.x (tree_volume.gdshader's KIND_CORE with no bits: not a willow's or a palm's).
const CORE_KIND := 2
const CLUMP_REACH := 0.75
## Pixels a world unit (common.gdshaderinc's TEXELS): a frond's sizes are in them.
const TEXELS := 16.0

## Species index -> its looks (as look.yaml's): {quads, reach: Vector3 (y of the middle, half height, radius: a
## spheroid about the trunk holding the crown, world units), frond (its species' frond's sizes, px a scale: across
## to one side and the other, and long; the shader's frond_sizes), bunch (a willow's bunch drawings' width, height
## and anchor's row, px), rings (_rings, made the first time asked for: crown_rings), parts: the crown's (cards, a
## palm's leaves and the core) and the wood's (tubes), each {quads, pos, nrm, uv, custom, tone
## and spheroid (its corners' COLOR but the turn and CUSTOM1, the same for every tree of the look)}; a look with a
## winter also winter_quads and winter: its wood as `parts`; a broadleaf's with gaps in its crown (_opened) its `limbs`,
## the wood they show}.
static var looks := {}
## The young trees' looks of each species that has them (volume.yaml `young`): species -> one a variant.
static var young := {}
## The saplings' looks of each species that has them (volume.yaml `sapling`): species -> stage 0's variants, then
## stage 1's and so on (Plants.stage: the sprout, the shoot, two small trees).
static var sapling := {}
## Whether each tree grows its own height (Growth.own_scale); the shots that set the 3D trees against their mockups
## turn it off (tools/shot.gd: a row of young trees, the pictured trees' looks).
static var own_heights := true
## The light trees of a weak device (Settings `light_trees`, set_light): a tree in leaf draws its wood as its shadow
## does (its `shade` wood, export_shade.py: half the sides round, a ring in two, without the tubes wholly inside its
## dark core), about half its quads, the crown hiding the difference; a bare tree keeps its whole wood. No tree has the
## outline pass then, its wood drawn as wide as with it (_light_materials). Chunks drawn after a change take it.
static var light_wood := false
## Whether crowns make room for each other (CrownRoom); off in the pictures that show why.
static var make_room := true
## How far a crown of each species reaches at most, a great tree left out and with it (_widest).
static var _wide := {}
## The wood's outline pass (the wood material's next pass) while the light trees leave it out.
static var _outline: Material = null
## The leaves of the year as the meshes are built now (LEAVES_*, set_leaves).
static var stage := LEAVES_WHOLE
## Species index -> its stumps (one a look, in their order: a size's variants, export_p3d.py), each a look as
## looks' with `cut` (its height over the foot, world units) and `box` (radius, lowest, highest y: its corners' reach).
static var stumps := {}
## Species index -> {piece kind (Growth.PIECE_*) -> its look, as stumps' without `cut`}.
static var pieces := {}
## The columns of fallen trunks not drawn yet: a storm blew their tree over and it is still
## falling there (TreeHits.fall), column -> the column of its stump.
static var unlanded := {}
## Species index -> the drawing its looks use (an index of the shader's arrays: a frond's or a set of modules'; 0 for
## a bare tree, which has none).
static var drawing := {}
## Species index -> its bark map (an index of the shader's bark_cells, and of map_cells: a broadleaf's crown lumps'
## normal maps).
static var bark := {}
## Bush type (Bushes.TYPES) -> its looks drawn in 3D (volume, export_bush.py), one a variant (Growth.variant_of), as
## `looks` keeps them; and what it does over the year (YEAR_BARE, the juniper YEAR_EVERGREEN: a frond's look; YEAR_HOT the
## jungle's cocoa: `evergreen`).
static var bush_looks := {}
static var bush_years := {}
## The drawings of all the species as codes (see export_p3d.py), one atlas, the ramps under them (RAMP_W).
static var codes: ImageTexture
## Species index -> its row of ramps (COLOR.r of its trees' corners).
static var ramp_rows := {}
## The shader's uniforms for the drawings (dress).
static var _uniforms := {}
## Six indices a quad, made once (build cuts each chunk's from it).
static var _quads := PackedInt32Array()
## The materials given the drawings once the files are read (main.gd: the crowns', the wood's with its outline as its
## next pass, the shadows'; setup). A chunk's mesh takes the first two as its surfaces' (build).
static var _mats: Array[ShaderMaterial] = []
## The load of the mods' data (Content.generation) the files were read of, -1 while they are not.
static var _read_of := -1
## The copies of a shader made (variant), by it and what they define: kept, so that a scene started again draws with the
## same ones and the renderer builds nothing of them anew.
static var _variants := {}


## Tells the trunk mesher and Foliage which species' young trees and saplings are drawn here now (Trunks.young_3d,
## sapling_3d).
static func _share() -> void:
	Trunks.young_3d.clear()
	Trunks.sapling_3d.clear()
	Foliage.bushes_3d.clear()
	for k: int in bush_looks:
		Foliage.bushes_3d[k] = true
	for k: int in young:
		Trunks.young_3d[k] = _stem(young[k][0])
	for k: int in sapling:
		Trunks.sapling_3d[k] = true


## The radius (texels) of the stem of young tree look `lk` where it stands on the ground (its wood's corners there).
static func _stem(lk: Dictionary) -> float:
	var most := 0.0
	for p: Vector3 in lk.parts[1].pos:
		if p.y < 0.05:
			most = maxf(most, Vector2(p.x, p.z).length())
	return most * TEXELS


## The materials of tree_volume.gdshader to give the drawings (the crowns', the wood's, the shadows', see _mats), the
## files read again where the mods changed since.
static func use_materials(mats: Array) -> void:
	# The light trees' outline back on its wood first (the same materials may come again), then off the new.
	var was := light_wood
	light_wood = false
	_light_materials()
	light_wood = was
	_mats.assign(mats)
	_light_materials()
	if mats.is_empty():
		_read_of = -1
	elif _read_of != Content.generation:
		setup()
		_read_of = Content.generation
		# The volumes are the last of the start to read the mods' parsed files (Content.PARSED): let them go.
		Content.release_parsed()
	for m in materials():
		dress(m)
	_share()


## Every material the 3D trees are drawn with, the next passes too (TreeHits sets them the trees shaken and falling).
static func materials() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for m in _mats:
		var pass_: Material = m
		while pass_ is ShaderMaterial and not out.has(pass_):
			out.append(pass_)
			pass_ = pass_.next_pass
	# The outline the light trees left out keeps its values (TreeHits) for when it is back.
	if _outline is ShaderMaterial and not out.has(_outline):
		out.append(_outline)
	return out


## `uv` (a part's, with its `custom`) with each leaf clump's card its whole module again (order_crowns.py cuts it to
## its module's leaves; not a ball's or a cushion of snow, whose UV are their own): the shadow's casters keep them
## whole (_shaded), as a caster's corners sink each by its own place (tree_volume.gdshader's CASTER), so a cut card
## would lay its leaves' shadow a little apart from where the whole one did.
static func _whole_cards(uv: PackedVector2Array, custom: PackedFloat32Array) -> PackedVector2Array:
	var out := uv.duplicate()
	for q in out.size() / 4:
		var w := roundi(custom[q * 16])
		if w % 8 == 0 and ((w >> 3) & (CUSHION_BIT | BREAK_BIT | 16)) == 0:
			for c in 4:
				out[q * 4 + c] = Vector2(1.0 if c == 1 or c == 2 else 0.0, 1.0 if c >= 2 else 0.0)
	return out


## The light trees (light_wood) on or off: on, the wood drawn lighter, whole and without its outline pass (the wood
## drawn a second time: with the wood, two thirds of a forest's tree primitives, 2026-12-11); true when it changed, the
## chunks' trees then to be drawn again (ChunkStreamer.refresh_trees).
static func set_light(on: bool) -> bool:
	if on == light_wood:
		return false
	light_wood = on
	_light_materials()
	return true


## The wood's material as light_wood asks: its outline pass left out (kept aside) and the wood drawn whole, as wide as
## with its outline (tree_volume.gdshader's whole_wood, user 2026-12-11), or both back.
static func _light_materials() -> void:
	if _mats.size() < 2:
		return
	var wood := _mats[1]
	if light_wood and wood.next_pass != null:
		_outline = wood.next_pass
		wood.next_pass = null
	elif not light_wood and _outline != null:
		wood.next_pass = _outline
		_outline = null
	wood.set_shader_parameter("whole_wood", light_wood)


## Reads the 3D looks of every species that has them; false when none has.
static func setup() -> bool:
	looks.clear()
	_wide.clear()
	young.clear()
	sapling.clear()
	stumps.clear()
	pieces.clear()
	drawing.clear()
	bark.clear()
	bush_looks.clear()
	bush_years.clear()
	ramp_rows.clear()
	_uniforms.clear()
	codes = null
	var pics := []
	var modules := []
	var styles := {}
	var fronds := []
	var bunches := []
	var barks := []
	var maps := []
	var ramps := []
	for i in Trees.SPECIES.size():
		var p: Dictionary = Trees.SPECIES[i].pictures
		if p.is_empty() or str(p.get("volume", "")) == "":
			continue
		var data: Variant = Content.parsed(p.volume)
		if not data is Dictionary or not data.get("looks") is Array \
				or data.looks.size() != _own_looks(p.looks) or not data.get("codes") is Array or not data.get("bark") is Array:
			push_warning("tree volumes: cannot read %s" % p.volume)
			continue
		var c: Array = data.codes
		var img := Image.create_from_data(int(c[0]), int(c[1]), false, Image.FORMAT_RGBA8,
			_raw(c[2]))
		var f: Variant = data.get("frond")
		var frond := Vector3(float(f[9]), float(f[10]), float(f[11])) if f is Array and f.size() >= 12 else Vector3.ZERO
		var bs: Variant = data.get("bunches")
		var bunch := Vector3(float(bs[2]), float(bs[3]), float(bs[5])) if bs is Array and bs.size() >= 8 else Vector3.ZERO
		var mine := _looks(data.looks, frond, bunch)
		# Its stumps and its pieces of wood (p3d_wood.py), all or none.
		var cuts := []
		for l: Variant in data.get("stumps", []):
			var lk := _look(l, frond, bunch) if l is Dictionary else {}
			if lk.is_empty():
				cuts.clear()
				break
			lk.cut = float(l.get("cut", 0.0))
			_cushions(lk, false)
			cuts.append(lk)
		var lying := {}
		var pd: Variant = data.get("pieces", {})
		for kind in TreeLooks.PIECES.size():
			var l: Variant = pd.get(TreeLooks.PIECES[kind]) if pd is Dictionary else null
			var lk := _look(l, frond, bunch) if l is Dictionary else {}
			if not lk.is_empty():
				if TreeLooks.PIECES[kind] == "broken":
					_cushions(lk, true)
				lying[kind] = lk
		if mine.is_empty():
			push_warning("tree volumes: the looks of %s do not match their quads" % p.volume)
			continue
		# The young tree's looks, one a variant (Growth.young_look), if the species has them.
		var little := _looks(data.young, frond, bunch) if data.get("young") is Array else []
		if data.get("young") is Array and little.size() != TreeLooks.YOUNG_VARIANTS:
			push_warning("tree volumes: the young looks of %s do not match their quads" % p.volume)
			little = []
		# The sapling's looks, its stages' variants (sapling_look), if the species has them.
		var sap := _looks(data.sapling, frond, bunch) if data.get("sapling") is Array else []
		if data.get("sapling") is Array and sap.size() != SAPLING_STAGES * TreeLooks.YOUNG_VARIANTS:
			push_warning("tree volumes: the sapling looks of %s do not match their quads" % p.volume)
			sap = []
		if barks.size() >= BARKS:
			push_warning("tree volumes: no room for the bark of %s" % p.volume)
			continue
		# A broadleaf species' modules are its leaf style's (export_p3d.style_codes): one set a style; the oak's own.
		var style := str(data.get("style", ""))
		if data.has("modules") and styles.has(style):
			drawing[i] = styles[style]
		elif data.has("modules") and modules.size() < DRAWINGS:
			drawing[i] = modules.size()
			styles[style] = drawing[i]
			modules.append([pics.size(), data.modules])
		elif data.has("frond") and fronds.size() < DRAWINGS:
			drawing[i] = fronds.size()
			fronds.append([pics.size(), data.frond])
		elif data.has("bunches") and bunches.size() < BUNCHES:
			drawing[i] = bunches.size()
			bunches.append([pics.size(), data.bunches])
		elif not data.has("modules") and not data.has("frond") and not data.has("bunches"):
			drawing[i] = 0
		else:
			continue
		looks[i] = mine
		var own := mine.size()
		ramp_rows[i] = ramps.size()
		ramps.append(_ramp(p))
		if not little.is_empty():
			young[i] = little
		if not sap.is_empty():
			sapling[i] = sap
		if cuts.size() == own:
			stumps[i] = cuts
		if not lying.is_empty():
			pieces[i] = lying
		bark[i] = pics.size()
		barks.append(data.bark)
		# A broadleaf's crown lumps' normal maps: where in its codes, how many a row (none: 0, the oak's rule), how
		# many, and its lumps' heights over their middles and under them (the frame the maps are by).
		var m: Variant = data.get("maps")
		maps.append(m if m is Array and m.size() == 6 and int(m[2]) > 0 and float(m[4]) > 0.0 and float(m[5]) > 0.0
			else [0, 0, 0, 0, 1, 1])
		pics.append(img)
		# The look's own, the same for each of its trees: its species' ramp row, drawing and bark map (COLOR, the
		# tree's turn added by build), its crown's spheroid (CUSTOM1: its middle's height over the foot, half height,
		# radius) and its leaves, the crown's cards' quarters in autumn with them (ranked).
		var tone := Color(ramp_rows[i] / 255.0, drawing[i] / 255.0, bark[i] / 255.0, 0.0)
		var leaves := leaf_word(data)
		for lk: Dictionary in mine + little + sap + cuts + lying.values():
			var r: Vector3 = lk.reach
			var one := PackedFloat32Array([r.x, r.y, r.z, leaves]).to_byte_array()
			for part: Dictionary in lk.parts + lk.get("winter", []):
				part.tone = tone
				part.spheroid = _repeat(one, part.pos.size()).to_float32_array()
			lk.parts[0].spheroid = ranked(lk.parts[0], r, leaves, (lk.frond as Vector3).z * 0.5 / TEXELS)
			_shaded(lk, one)
		for lk: Dictionary in mine + little + sap:
			_opened(lk)
		# Its fruit on the grown trees' crowns and the young ones' (the saplings have none).
		if not (p.get("fruit", []) as Array).is_empty():
			for li in mine.size() + little.size():
				_fruits(mine[li] if li < mine.size() else little[li - mine.size()], p, i * 64 + li)
			var share := float(Trees.SPECIES[i].get("winter_fruit", 0.0))
			for lk: Dictionary in mine + little:
				if share > 0.0 and lk.has("fruit"):
					lk.winter_berries = _winter_fruit(lk.fruit, share)
		# The great look serves every variant (TreeLooks.twins).
		for list: Array in [mine, cuts]:
			while not list.is_empty() and list.size() < p.looks.size():
				list.append(list[-1])
	var species := barks.size()
	var bush_ramps := _bushes(pics, modules, fronds, barks, maps)
	if pics.is_empty():
		return false
	# The atlas: the drawings side by side in rows at most ATLAS_W wide (one under the other, it outgrew what a phone
	# takes), the tallest first, so a row holds drawings of about one height (in the species' order short ones shared
	# the tall ceiba's and maple's rows, and the willow's drawings of small bunches took it past 2048).
	var order: Array = range(pics.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var ha: int = pics[a].get_height()
		var hb: int = pics[b].get_height()
		return ha > hb or (ha == hb and a < b))
	var w := 1
	var x := 0
	var y := 0
	var row_h := 0
	var at: Array[Vector2i] = []
	at.resize(pics.size())
	for k: int in order:
		var img: Image = pics[k]
		if x > 0 and x + img.get_width() > ATLAS_W:
			x = 0
			y += row_h
			row_h = 0
		at[k] = Vector2i(x, y)
		x += img.get_width()
		w = maxi(w, x)
		row_h = maxi(row_h, img.get_height())
	# Under the drawings a row a set of leaf modules: each module's columns' tops (a dry crown's cap of snow, tops).
	var tops_y := y + row_h
	w = maxi(w, maxi(8 * MODULE, RAMP_W))
	# Under the tops the species' ramp rows (ramps_y), then the bushes' (bush_ramps_y).
	var ramps_y := tops_y + DRAWINGS
	var bush_y := ramps_y + ramps.size()
	# Under them the spots of sun in the trees' shade (spots_y).
	var spots_y := bush_y + bush_ramps.size()
	w = maxi(w, SPOT_SIDE * SPOT_SIDE)
	# Past ATLAS_W high, more drawings would make a texture some phones' GPUs do not take, and every 3D tree would go
	# (REND-4): pack them tighter or page the atlas first.
	if spots_y + 1 > ATLAS_W:
		Journal.error("trees", "The 3D trees' atlas is %d px high, more than %d" % [spots_y + 1, ATLAS_W])
	var a := Image.create_empty(w, spots_y + 1, false, Image.FORMAT_RGBA8)
	for k in pics.size():
		a.blit_rect(pics[k], Rect2i(Vector2i.ZERO, pics[k].get_size()), at[k])
	for j in ramps.size():
		var cs: Array = ramps[j]
		for t in RAMP_W:
			if cs[t] != null:
				a.set_pixel(t, ramps_y + j, cs[t])
	for j in bush_ramps.size():
		var cs: Array = bush_ramps[j]
		for t in mini(cs.size(), BUSH_RAMP):
			a.set_pixel(t, bush_y + j, Color(str(cs[t])))
	for j in SPOT_SIDE * SPOT_SIDE:
		var s := spot(Vector2i(j % SPOT_SIDE, j / SPOT_SIDE))
		a.set_pixel(j, spots_y, Color(s.x, s.y, s.z))
	for k in modules.size():
		var m: Array = modules[k][1]
		tops(a, Vector2i(int(m[0]), int(m[1])) + at[modules[k][0]], tops_y + k)
	codes = ImageTexture.create_from_image(a)
	var cells := PackedVector4Array()
	var axes := PackedVector4Array()
	var sizes := PackedVector4Array()
	var mods := PackedVector4Array()
	var bunch_at := PackedVector4Array()
	var bunch_size := PackedVector4Array()
	var bks := PackedVector4Array()
	var lumps := PackedVector4Array()
	var heights := PackedVector2Array()
	for v in [cells, axes, sizes, mods]:
		v.resize(DRAWINGS)
	bunch_at.resize(BUNCHES)
	bunch_size.resize(BUNCHES)
	bks.resize(BARKS + BUSH_BARKS)
	lumps.resize(BARKS + BUSH_BARKS)
	heights.resize(BARKS + BUSH_BARKS)
	heights.fill(Vector2.ONE)
	for k in barks.size():
		var b: Array = barks[k]
		# A species' by its own number, a bush's behind them all (the shader's BUSH_BARKS).
		var n := k if k < species else BARKS + k - species
		bks[n] = Vector4(float(b[0]) + at[k].x, float(b[1]) + at[k].y, float(b[2]), float(b[3]))
		var mp: Array = maps[k]
		if int(mp[2]) > 0:
			lumps[n] = Vector4(float(mp[0]) + at[k].x, float(mp[1]) + at[k].y, float(mp[2]), float(mp[3]))
			heights[n] = Vector2(float(mp[4]), float(mp[5]))
	var grows := PackedVector4Array()
	grows.resize(BARKS + BUSH_BARKS)
	for i: int in bark:
		var m: Array = Trees.SPECIES[i].bark_marks
		grows[bark[i]] = Vector4(m[0], m[1], m[2], m[3])
	for k in fronds.size():
		var f: Array = fronds[k][1]
		var o: Vector2i = at[fronds[k][0]]
		cells[k] = Vector4(float(f[0]) + o.x, float(f[1]) + o.y, float(f[2]), float(f[3]))
		axes[k] = Vector4(float(f[4]), float(f[5]), float(f[6]), float(f[7]))
		sizes[k] = Vector4(float(f[8]), float(f[9]), float(f[10]), float(f[11]))
	for k in modules.size():
		var m: Array = modules[k][1]
		var o: Vector2i = at[modules[k][0]]
		mods[k] = Vector4(float(m[0]) + o.x, float(m[1]) + o.y, float(m[3]), float(m[4]))
	for k in bunches.size():
		# A willow's: [x, y, w, h, anchor x, anchor y, count, a row] (export_p3d.willow_codes).
		var b: Array = bunches[k][1]
		var o: Vector2i = at[bunches[k][0]]
		bunch_at[k] = Vector4(float(b[0]) + o.x, float(b[1]) + o.y, float(b[7]), float(b[6]))
		bunch_size[k] = Vector4(float(b[2]), float(b[3]), float(b[4]), float(b[5]))
	_uniforms = {"codes": codes, "frond_cells": cells, "frond_axes": axes, "frond_sizes": sizes, "module_cells": mods,
		"bunch_cells": bunch_at, "bunch_sizes": bunch_size, "bark_cells": bks, "bark_marks": grows, "map_cells": lumps, "map_heights": heights,
		"tops_at": tops_y, "ramps_y": ramps_y, "bush_ramps_y": bush_y, "spots_y": spots_y}
	if _quads.is_empty():
		_quads.resize(MAX_QUADS * 6)
		for q in MAX_QUADS:
			var b := q * 4
			_quads[q * 6] = b
			_quads[q * 6 + 1] = b + 1
			_quads[q * 6 + 2] = b + 2
			_quads[q * 6 + 3] = b
			_quads[q * 6 + 4] = b + 2
			_quads[q * 6 + 5] = b + 3
	return true


## A leaf module's side (px; export_p3d.py's modules, the shader's MODULE).
const MODULE := 30


## Reads the 3D looks of every bush type that has them (a bushes.yaml record's `volume`: export_bush.py) into
## bush_looks, their drawings, bark maps and lumps' maps appended to setup's lists as a species' (a leafy bush's clump
## drawings a set of modules, the juniper's frond a frond drawing); their ramp rows (COLOR.r 128 + the row), [] none.
static func _bushes(pics: Array, modules: Array, fronds: Array, barks: Array, maps: Array) -> Array:
	var rows := []
	var styles := {}
	for i in Bushes.TYPES.size():
		var b: Dictionary = Bushes.TYPES[i]
		if str(b.get("volume", "")) == "":
			continue
		var path := Content.asset(b, str(b.volume))
		var data: Variant = Content.parsed(path)
		if not data is Dictionary or not data.get("looks") is Array \
				or not data.get("codes") is Array or not data.get("bark") is Array or not data.get("ramp") is Array:
			push_warning("tree volumes: cannot read %s" % path)
			continue
		var f: Variant = data.get("frond")
		var frond := Vector3(float(f[9]), float(f[10]), float(f[11])) if f is Array and f.size() >= 12 else Vector3.ZERO
		var mine := _looks(data.looks, frond)
		if mine.is_empty():
			push_warning("tree volumes: the looks of %s do not match their quads" % path)
			continue
		if rows.size() >= BUSH_BARKS:
			push_warning("tree volumes: no room for the bark of %s" % path)
			continue
		var d := -1
		# (Bushes of one leaf style share its drawings, as the trees do.)
		var style := str(data.get("style", ""))
		if data.has("modules") and styles.has(style):
			d = styles[style]
		elif data.has("modules") and modules.size() < DRAWINGS:
			d = modules.size()
			styles[style] = d
			modules.append([pics.size(), data.modules])
		elif data.has("frond") and fronds.size() < DRAWINGS:
			d = fronds.size()
			fronds.append([pics.size(), data.frond])
		if d < 0:
			push_warning("tree volumes: no room for the drawings of %s" % path)
			continue
		var c: Array = data.codes
		pics.append(Image.create_from_data(int(c[0]), int(c[1]), false, Image.FORMAT_RGBA8,
			_raw(c[2])))
		var m: Variant = data.get("maps")
		maps.append(m if m is Array and m.size() == 6 and int(m[2]) > 0 and float(m[4]) > 0.0 and float(m[5]) > 0.0
			else [0, 0, 0, 0, 1, 1])
		barks.append(data.bark)
		bush_looks[i] = mine
		bush_years[i] = YEAR_HOT if data.get("evergreen") == true else (YEAR_EVERGREEN if data.has("frond") else YEAR_BARE)
		var tone := Color((128 + rows.size()) / 255.0, d / 255.0, rows.size() / 255.0, 0.0)
		rows.append(data.ramp)
		var leaves := leaf_word(data)
		for lk: Dictionary in mine:
			var r: Vector3 = lk.reach
			var one := PackedFloat32Array([r.x, r.y, r.z, leaves]).to_byte_array()
			for part: Dictionary in lk.parts + lk.get("winter", []):
				part.tone = tone
				part.spheroid = _repeat(one, part.pos.size()).to_float32_array()
			lk.parts[0].spheroid = ranked(lk.parts[0], r, leaves, (lk.frond as Vector3).z * 0.5 / TEXELS)
			_shaded(lk, one)
			if float(b.get("winter_fruit", 0.0)) > 0.0:
				lk.winter_berries = _winter_clumps(lk.parts[0], float(b.winter_fruit))
	return rows


## Writes into row `y` of the atlas `a` the tops of the columns of the 8 leaf modules at `at` (a module after another
## in a row, MODULE square): in a texel a column, red the first row with a leaf or the dark disc under them (the code's
## alpha 16 or 32), 255 none, green how many of the module's columns have one (its width: winter23.cap2 makes a cap
## as deep as a part of it); the shader lays a dry crown's cap of snow over them.
static func tops(a: Image, at: Vector2i, y: int) -> void:
	for m in 8:
		var top := PackedInt32Array()
		var wide := 0
		for x in MODULE:
			top.append(255)
			for r in MODULE:
				var c := at + Vector2i(m * MODULE + x, r)
				if c.x < a.get_width() and c.y < a.get_height() and int(round(a.get_pixelv(c).a * 255.0)) & 48 != 0:
					top[x] = r
					wide += 1
					break
		for x in MODULE:
			a.set_pixel(m * MODULE + x, y, Color(top[x] / 255.0, wide / 255.0, 0.0, 1.0))


## The looks of a list of volume.yaml (`looks`, `young`) as `looks` keeps them, [] if one does not match its quads.
static func _looks(list: Array, frond: Vector3, bunch := Vector3.ZERO) -> Array:
	var mine := []
	for l: Variant in list:
		var lk := _look(l, frond, bunch) if l is Dictionary else {}
		if lk.is_empty():
			return []
		var winter := _winter_of(l)
		if not winter.is_empty():
			lk.winter = winter
			lk.winter_quads = winter[0].quads
		mine.append(lk)
	return mine


## A look of volume.yaml (a tree's, a stump's, a piece's: export_p3d.py) as `looks` keeps it, {} when it cannot be
## read: its crown's quads (cards, core) first, the wood's (tubes, then the faces of its cuts) last.
## The keys of a volume.yaml (export_p3d.py) whose values are base64 bytes, and `codes`' third: tools/content_cache.gd
## stores them decoded in the build's parsed files (baked), so a start does not decode ~30 MB of them (_raw takes
## either: on a phone that was seconds).
const BYTES := ["pos", "nrm", "uv", "custom", "winter_pos", "winter_nrm", "winter_uv", "winter_custom", "shade_pos",
	"shade_nrm", "shade_uv", "shade_custom", "ao"]


## Parsed volume.yaml `v` with its base64 values decoded (BYTES), for tools/content_cache.gd.
static func baked(v: Variant) -> Variant:
	if v is Dictionary:
		for k: Variant in v.keys():
			if BYTES.has(k) and v[k] is String:
				v[k] = Marshalls.base64_to_raw(v[k])
			elif k == "codes" and v[k] is Array and v[k].size() >= 3 and v[k][2] is String:
				v[k][2] = Marshalls.base64_to_raw(v[k][2])
			else:
				baked(v[k])
	elif v is Array:
		for x: Variant in v:
			baked(x)
	return v


## The bytes of a BYTES value: decoded already (baked) or base64.
static func _raw(v: Variant) -> PackedByteArray:
	return v if v is PackedByteArray else Marshalls.base64_to_raw(str(v))


static func _look(l: Dictionary, frond: Vector3, bunch := Vector3.ZERO) -> Dictionary:
	var r: Variant = l.get("reach")
	var quads := int(l.get("quads", 0))
	var wood := int(l.get("tubes", -1))
	if not r is Array or r.size() != 3:
		return {}
	var pos := _raw(l.get("pos", "")).to_vector3_array()
	var nrm := _raw(l.get("nrm", "")).to_vector3_array()
	var uv := _raw(l.get("uv", "")).to_vector2_array()
	var custom := _raw(l.get("custom", "")).to_float32_array()
	var n := pos.size()
	# The wood's quads last (export_p3d.py): its first a tube's (CUSTOM0.x: kind 4 + 8 x its bits). A palm's sapling has
	# none (its young leaves from the ground).
	var cut := (quads - wood) * 4
	if n != quads * 4 or nrm.size() != n or uv.size() != n or custom.size() != n * 4 or wood < 0 or wood > quads \
			or (wood > 0 and int(custom[cut * 4]) % 8 != 4) or (cut > 0 and int(custom[cut * 4 - 4]) % 8 == 4):
		return {}
	var parts := []
	for b: Vector3i in [Vector3i(0, cut, quads - wood), Vector3i(cut, n, wood)]:
		parts.append({"quads": b.z, "pos": pos.slice(b.x, b.y), "nrm": nrm.slice(b.x, b.y),
			"uv": uv.slice(b.x, b.y), "custom": custom.slice(b.x * 4, b.y * 4)})
	var box: Variant = l.get("box")
	var reach := Vector3(float(r[0]), float(r[1]), float(r[2]))
	var lk := {"quads": quads, "reach": reach, "parts": parts, "frond": frond, "bunch": bunch,
		"box": Vector3(float(box[0]), float(box[1]), float(box[2])) if box is Array and box.size() == 3
			else Vector3(reach.z, 0.0, reach.x + reach.y)}
	# How little of the sky each corner of its crown sees (tools/art/trees/src/crown_shade.py), for ranked.
	var ao := _raw(l.get("ao", ""))
	if ao.size() == cut:
		parts[0].ao = ao
	var shade := _shade_of(l, parts[0].quads)
	if not shade.is_empty():
		lk.shade_raw = shade
	return lk


## A look's lighter copy for its shadow (volume.yaml's shade_*, tools/art/trees/src/export_shade.py): how many of its
## crown's quads it keeps from the first (`own`: its cards, or all), then its own quads (`core` of them its coarse dark
## core, the rest its wood laid coarser); {} for none or one that does not match.
static func _shade_of(l: Dictionary, crown: int) -> Dictionary:
	var made := int(l.get("shade_quads", 0))
	if made <= 0:
		return {}
	var own := int(l.get("shade_own", -1))
	var core := int(l.get("shade_core", -1))
	var pos := _raw(l.get("shade_pos", "")).to_vector3_array()
	var nrm := _raw(l.get("shade_nrm", "")).to_vector3_array()
	var uv := _raw(l.get("shade_uv", "")).to_vector2_array()
	var custom := _raw(l.get("shade_custom", "")).to_float32_array()
	var n := pos.size()
	if own < 0 or own > crown or core < 0 or core > made or n != made * 4 or nrm.size() != n or uv.size() != n \
			or custom.size() != n * 4:
		push_warning("tree volumes: a look's shade does not match its quads")
		return {}
	return {"own": own, "core": core, "quads": made, "pos": pos, "nrm": nrm, "uv": uv, "custom": custom}


## Gives look `lk` its shadow's parts (`shade`: the crown's, the wood's, as `parts`), once its parts have their tone
## and spheroid (`one`: a corner's CUSTOM1 bytes): its shade_raw's (_shade_of: its crown's first cards with their
## quarters, its coarse core, its coarse wood), or its own parts when it has none; its leaf clumps' cards whole either
## way (_whole_cards).
static func _shaded(lk: Dictionary, one: PackedByteArray) -> void:
	var raw: Dictionary = lk.get("shade_raw", {})
	lk.erase("shade_raw")
	var crown: Dictionary = lk.parts[0]
	if raw.is_empty():
		var whole := crown.duplicate()
		whole.erase("low")
		whole.uv = _whole_cards(crown.uv, crown.custom)
		lk.shade = [whole] + lk.parts.slice(1)
		lk.low = lk.shade.map(_low)
		return
	var n: int = raw.own * 4
	var c: int = raw.core * 4
	var head := {"quads": raw.own + raw.core, "tone": crown.tone,
		"pos": crown.pos.slice(0, n) + raw.pos.slice(0, c), "nrm": crown.nrm.slice(0, n) + raw.nrm.slice(0, c),
		"uv": _whole_cards(crown.uv.slice(0, n), crown.custom.slice(0, n * 4)) + raw.uv.slice(0, c),
		"custom": crown.custom.slice(0, n * 4) + raw.custom.slice(0, c * 4),
		"spheroid": crown.spheroid.slice(0, n * 4) + _repeat(one, c).to_float32_array()}
	var wood := {"quads": raw.quads - raw.core, "tone": lk.parts[1].tone, "pos": raw.pos.slice(c),
		"nrm": raw.nrm.slice(c), "uv": raw.uv.slice(c), "custom": raw.custom.slice(c * 4),
		"spheroid": _repeat(one, raw.pos.size() - c).to_float32_array()}
	lk.shade = [head, wood]
	lk.low = lk.shade.map(_low)


## Look `lk` (a broadleaf's, its shadow made: _shaded) laid open for the gaps the shader leaves in its crown
## (tree_volume.gdshader's crown_gap): the dark core behind its leaves goes, and in its place come the thickest of the
## limbs its leaves hid (`limbs`, taken out of its winter's wood), no more quads than the core had. Its shadow keeps
## the core; the look keeps it as `core`, undrawn, for the cells the server grows its crown by (tools/tree_fit.gd).
static func _opened(lk: Dictionary) -> void:
	var crown: Dictionary = lk.parts[0]
	var cu: PackedFloat32Array = crown.custom
	var leaves := []
	var inside := []
	for q: int in crown.quads:
		(inside if int(cu[q * 16]) == CORE_KIND else leaves).append(q)
	var core := inside.size()
	if core == 0:
		return
	lk.parts[0] = _picked(crown, leaves)
	lk.core = _picked(crown, inside)
	lk.quads -= core
	if not lk.has("winter"):
		return
	var wood: Dictionary = lk.winter[0]
	var wu: PackedFloat32Array = wood.custom
	var thick := []
	var rest := []
	for q: int in wood.quads:
		# A ribbon (tree_seasons.gdshaderinc's RIBBON_BIT) is a twig: the winter's alone.
		if (int(wu[q * 16]) >> 3) & 64 == 0:
			thick.append(Vector2(-wu[q * 16 + 1], q))
		else:
			rest.append(q)
	thick.sort()
	var limbs := []
	for j in thick.size():
		(limbs if j < core else rest).append(int(thick[j].y))
	if limbs.is_empty():
		return
	limbs.sort()
	rest.sort()
	lk.limbs = _picked(wood, limbs)
	lk.winter = [_picked(wood, rest)]
	lk.winter_quads = rest.size()
	lk.quads += limbs.size()


## Part `part` (as a look's `parts`) with only its quads `keep`.
static func _picked(part: Dictionary, keep: Array) -> Dictionary:
	var out := {"quads": keep.size(), "tone": part.tone, "pos": PackedVector3Array(), "nrm": PackedVector3Array(),
		"uv": PackedVector2Array(), "custom": PackedFloat32Array(), "spheroid": PackedFloat32Array()}
	for q: int in keep:
		out.pos.append_array((part.pos as PackedVector3Array).slice(q * 4, q * 4 + 4))
		out.nrm.append_array((part.nrm as PackedVector3Array).slice(q * 4, q * 4 + 4))
		out.uv.append_array((part.uv as PackedVector2Array).slice(q * 4, q * 4 + 4))
		out.custom.append_array((part.custom as PackedFloat32Array).slice(q * 16, q * 16 + 16))
		out.spheroid.append_array((part.spheroid as PackedFloat32Array).slice(q * 16, q * 16 + 16))
	return out


## How many quads of wood look `lk` always draws: its tubes and the limbs seen through its crown (_opened).
static func wood_quads(lk: Dictionary) -> int:
	return lk.parts[1].quads + (lk.limbs.quads if lk.has("limbs") else 0)


## Part `part` (as a look's `parts`) with only its quads that reach under LOW_CUT over the foot (see LOW_CUT); kept
## in the part as `low` for the winter's parts, which come to _lay one by one.
static func _low(part: Dictionary) -> Dictionary:
	if part.has("low"):
		return part.low
	var pos: PackedVector3Array = part.pos
	var keep := PackedInt32Array()
	for q: int in pos.size() / 4:
		if minf(minf(pos[q * 4].y, pos[q * 4 + 1].y), minf(pos[q * 4 + 2].y, pos[q * 4 + 3].y)) < LOW_CUT:
			keep.append(q)
	var out := {"quads": keep.size(), "tone": part.get("tone", Color()), "pos": PackedVector3Array(),
		"nrm": PackedVector3Array(), "uv": PackedVector2Array(), "custom": PackedFloat32Array(),
		"spheroid": PackedFloat32Array()}
	var spheroid: PackedFloat32Array = part.get("spheroid", PackedFloat32Array())
	for q in keep:
		out.pos.append_array(pos.slice(q * 4, q * 4 + 4))
		out.nrm.append_array((part.nrm as PackedVector3Array).slice(q * 4, q * 4 + 4))
		out.uv.append_array((part.uv as PackedVector2Array).slice(q * 4, q * 4 + 4))
		out.custom.append_array((part.custom as PackedFloat32Array).slice(q * 16, q * 16 + 16))
		if not spheroid.is_empty():
			out.spheroid.append_array(spheroid.slice(q * 16, q * 16 + 16))
	part.low = out
	return out


## A look's leaves for the shader (CUSTOM1.w, tree_volume.gdshader's leaf_lift and leaf_light): its clumps' lift as a
## part of the oak's (volume.yaml's `lift`), in thousandths, + 4096 x (its leaves' light off the oak's rule, `light`,
## in quarter steps + 16).
static func leaf_word(data: Dictionary) -> float:
	var lift := clampf(float(data.get("lift", 1.0)), 0.0, 4.0)
	var light := clampf(float(data.get("light", 0.0)), -4.0, 3.75)
	return roundf(lift * 1000.0) + 4096.0 * (roundf(light * 4.0) + 16.0)


## A look's winter (volume.yaml's `winter_*`: its wood) as a list of its one part (as a look's `parts`); [] for none or
## one that does not match its quads.
static func _winter_of(l: Dictionary) -> Array:
	if not l.has("winter_quads"):
		return []
	var quads := int(l.winter_quads)
	var pos := _raw(l.get("winter_pos", "")).to_vector3_array()
	var nrm := _raw(l.get("winter_nrm", "")).to_vector3_array()
	var uv := _raw(l.get("winter_uv", "")).to_vector2_array()
	var custom := _raw(l.get("winter_custom", "")).to_float32_array()
	var n := pos.size()
	if n != quads * 4 or nrm.size() != n or uv.size() != n or custom.size() != n * 4:
		push_warning("tree volumes: a look's winter does not match its quads")
		return []
	return [{"quads": quads, "pos": pos, "nrm": nrm, "uv": uv, "custom": custom}]


## A clump's bits (CUSTOM0.x: its kind, 0, + 8 x them) for a cushion of snow on a stump's cut, and with it on a
## broken trunk's break (tree_seasons.gdshaderinc's CUSHION_BIT, BREAK_BIT); a cut holds one when it faces up this much
## at least (its normal's y).
const CUSHION_BIT := 32
const BREAK_BIT := 64
const CUSHION_UP := 0.5
## A clump's bits for a fruit on a crown's clump (tree_seasons.gdshaderinc's FRUIT_BIT: BREAK_BIT's 64 without
## CUSHION_BIT). A look's fruit hangs FRUIT_APART / sqrt(look.yaml's `fruit_share`) px apart at least (the apples'
## 0.32: 11.5 px, as thick as their pictures' fruit hung, about one in three of the crown's 9-px squares), at places
## tried FRUIT_TRIES times on each clump of leaves, each within FRUIT_REACH px of the clump's place, in the plane across
## its normal (the leaves round its middle lie there).
const FRUIT_BIT := 64
const FRUIT_APART := 6.5
const FRUIT_TRIES := 4
const FRUIT_REACH := 5.0


## Look `lk`'s fruit (species pictures `p`: Trees.SPECIES' look.yaml `fruit`, `fruit_size`, `fruit_share`,
## `fruit_pairs`, `fruit_unripe`), kept as its `fruit` part (as its crown's, which _lay draws with the crown, never in
## its shadows): a card for each fruit (a pair of cherries: one for both) at places on its crown's clumps no nearer
## each other than FRUIT_APART says (the places tried in a random order by `seed`, each kept where none kept before is
## that near: one look, one layout; the trees of a look differ by their turn and by their own random in the shader),
## so it hangs evenly all round the crown, in no clusters where clumps crowd. Its corners at its clump's place, with
## its normal, its quarter and its own random: the shader lays the card on the clump's, sways it with it and lets it
## fall with it; CUSTOM0.y its word (tree_volume.gdshader's vertex()): its place off the clump's (fruit_off's px, + 8,
## 4 bits each), its size less 2 (2 bits), whether in pairs and whether it ripens on the tree (a bit each) and its own
## random (10 bits).
static func _fruits(lk: Dictionary, p: Dictionary, seed: int) -> void:
	var share := float(p.get("fruit_share", 0.0))
	if share <= 0.0:
		return
	var apart := FRUIT_APART / sqrt(share)
	var crown: Dictionary = lk.parts[0]
	var pos: PackedVector3Array = crown.pos
	var nrm: PackedVector3Array = crown.nrm
	var custom: PackedFloat32Array = crown.custom
	var rank: PackedFloat32Array = crown.spheroid
	var kind := clampi(int(p.get("fruit_size", 2)) - 2, 0, 2) * 256 + (1024 if p.get("fruit_pairs", false) else 0) \
		+ (0 if (p.get("fruit_unripe", []) as Array).is_empty() else 2048)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	# The places tried (px, in the look's frame): FRUIT_TRIES on each clump of leaves (kind 0, its module's bits alone:
	# not a sprout's, a cushion).
	var quad := PackedInt32Array()
	var word := PackedInt32Array()
	var at := PackedVector3Array()
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for q: int in crown.quads:
		var kb := roundi(custom[q * 16])
		if kb % 8 != 0 or kb >> 3 >= 8:
			continue
		var mid := pos[q * 4] * TEXELS
		var e1 := fruit_off(nrm[q * 4], Vector2(1.0, 0.0))
		var e2 := fruit_off(nrm[q * 4], Vector2(0.0, 1.0))
		for t in FRUIT_TRIES:
			var r := FRUIT_REACH * sqrt(rng.randf())
			var w := rng.randf() * TAU
			var ab := Vector2i(roundi(r * cos(w)), roundi(r * sin(w)))
			var a3 := mid + e1 * ab.x + e2 * ab.y
			quad.append(q)
			word.append((ab.x + 8) + 16 * (ab.y + 8) + kind + 4096 * rng.randi_range(0, 1023))
			at.append(a3)
			lo = lo.min(a3)
			hi = hi.max(a3)
	if at.is_empty():
		return
	# Kept in a grid of cells 2 x apart wide: a place's near ones lie in its cell or the next ones on its near side,
	# eight cells (each a list: head, then next).
	var cell := 2.0 * apart
	var n := Vector3i(((hi - lo) / cell).floor()) + Vector3i.ONE
	var head := PackedInt32Array()
	head.resize(n.x * n.y * n.z)
	head.fill(-1)
	var next := PackedInt32Array()
	var kept := PackedVector3Array()
	var near2 := apart * apart
	var f_pos := PackedVector3Array()
	var f_nrm := PackedVector3Array()
	var f_uv := PackedVector2Array()
	var f_custom := PackedFloat32Array()
	var f_spheroid := PackedFloat32Array()
	var order := range(at.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var o: int = order[i]
		order[i] = order[j]
		order[j] = o
	for j: int in order:
		var g := (at[j] - lo) / cell
		var c := Vector3i(g.floor())
		var side := Vector3i(-1 if g.x - c.x < 0.5 else 1, -1 if g.y - c.y < 0.5 else 1, -1 if g.z - c.z < 0.5 else 1)
		var near := false
		for k in 8:
			var e := c + Vector3i(side.x if k & 1 else 0, side.y if k & 2 else 0, side.z if k & 4 else 0)
			if e.x < 0 or e.y < 0 or e.z < 0 or e.x >= n.x or e.y >= n.y or e.z >= n.z:
				continue
			var m := head[(e.z * n.y + e.y) * n.x + e.x]
			while m >= 0 and not near:
				near = kept[m].distance_squared_to(at[j]) < near2
				m = next[m]
			if near:
				break
		if near:
			continue
		var ci := (c.z * n.y + c.y) * n.x + c.x
		next.append(head[ci])
		head[ci] = kept.size()
		kept.append(at[j])
		var q := quad[j]
		var corner := PackedFloat32Array([8.0 * FRUIT_BIT, word[j], custom[q * 16 + 2], custom[q * 16 + 3]])
		var sph := rank.slice(q * 16, q * 16 + 4)
		for uv: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			f_pos.append(pos[q * 4])
			f_nrm.append(nrm[q * 4])
			f_uv.append(uv)
			f_custom.append_array(corner)
			f_spheroid.append_array(sph)
	if not kept.is_empty():
		lk.fruit = {"quads": kept.size(), "tone": crown.tone, "pos": f_pos, "nrm": f_nrm, "uv": f_uv,
			"custom": f_custom, "spheroid": f_spheroid}


## Where a fruit lies off its clump's place (_fruits; px): `ab` across the clump's normal `n`, x along the level line
## across it, y down its slope (a normal straight up: x the look's own x), as tree_volume.gdshader's fruit_off.
static func fruit_off(n: Vector3, ab: Vector2) -> Vector3:
	var u := n.normalized()
	var e1 := u.cross(Vector3.UP)
	e1 = e1.normalized() if e1.length() > 1e-3 else Vector3.RIGHT
	return e1 * ab.x + u.cross(e1) * ab.y


## A stump's cushions of snow (or a broken trunk's: `on_break`; stump23.snow_layer, drawn by the shader in winter):
## a card for each face of its wood's cuts that faces up (but a standing look's cut, bit 1), its corners at the face's
## middle, its normal the face's, the cut's radius and an own random in its CUSTOM0, appended to the wood's quads.
static func _cushions(lk: Dictionary, on_break: bool) -> void:
	var wood: Dictionary = lk.parts[1]
	var pos: PackedVector3Array = wood.pos
	var nrm: PackedVector3Array = wood.nrm
	var uv: PackedVector2Array = wood.uv
	var custom: PackedFloat32Array = wood.custom
	var bits := CUSHION_BIT + (BREAK_BIT if on_break else 0)
	var added := 0
	for q: int in wood.quads:
		var kb := int(custom[q * 16])
		var nc := nrm[q * 4].normalized()
		if kb % 8 != 5 or (kb >> 3) & 1 != 0 or nc.y < CUSHION_UP:
			continue
		var mid := (pos[q * 4] + pos[q * 4 + 1] + pos[q * 4 + 2] + pos[q * 4 + 3]) / 4.0
		var own := fposmod(q * 0.618034 + mid.x * 3.17 + mid.z * 7.31, 1.0)
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			pos.append(mid)
			nrm.append(nc)
			uv.append(c)
			custom.append_array([8.0 * bits, custom[q * 16 + 1], own, mid.y])
		added += 1
	wood.pos = pos
	wood.nrm = nrm
	wood.uv = uv
	wood.custom = custom
	wood.quads += added
	lk.quads += added


## Follows the trees' leaves (Sky.leaf_amount: the stage). True when the stage changed: the chunks' trees are to be
## drawn again.
static func set_leaves(amount: float) -> bool:
	var now := LEAVES_WHOLE if amount >= BARE_UNDER else (LEAVES_GONE if amount < GONE_UNDER else LEAVES_GOING)
	if now == stage:
		return false
	stage = now
	return true


## A crown card's quarter in autumn adds this to its leaf word (CUSTOM1.w: tree_volume.gdshader's RANK_UNIT, a
## multiple of the word's 4096 over it all).
const RANK_UNIT := 262144.0
## A crown corner's baked shade (volume.yaml's `ao`: 0 open to the sky .. 15) adds this times it to the same word
## (tree_volume.gdshader's AO_UNIT; 16 x it is the most a float holds exactly).
const AO_UNIT := 1048576.0


## A look's crown part's spheroid (CUSTOM1) at each corner, its leaf word + RANK_UNIT x its card's quarter in autumn
## + AO_UNIT x its baked shade (the part's `ao`, taken out of it: nothing else needs it):
## the cards that fall (the clumps but the snow's, the fronds, a willow's bunches) in four quarters as many each, by
## how far out in the crown their middles are (over the spheroid's radii; a frond's `half` x its scale out from its
## root along its way, a bunch's anchor), 3 the outer, which go first (tree_seasons.gdshaderinc's card_rank).
static func ranked(part: Dictionary, r: Vector3, leaves: float, half: float) -> PackedFloat32Array:
	var pos: PackedVector3Array = part.pos
	var nrm: PackedVector3Array = part.nrm
	var custom: PackedFloat32Array = part.custom
	var cards := pos.size() / 4
	var far: Array[Vector2] = []
	for c in cards:
		var kb := roundi(custom[c * 16])
		var bits := kb >> 3
		var k := kb & 7
		if (k == 0 and (bits & 16) == 0) or k == 1 or k == 6:
			var p := pos[c * 4]
			if k == 1 and (bits & 4) == 0:
				p += nrm[c * 4].normalized() * (half * custom[c * 16 + 1])
			far.append(Vector2(Vector3(p.x / r.z, (p.y - r.x) / r.y, p.z / r.z).length_squared(), c))
	far.sort()
	var quarter := PackedFloat32Array()
	quarter.resize(cards)
	for j in far.size():
		quarter[int(far[j].y)] = floorf(4.0 * j / far.size())
	var ao: PackedByteArray = part.get("ao", PackedByteArray())
	part.erase("ao")
	var out := PackedFloat32Array()
	out.resize(cards * 16)
	for c in cards:
		for j in 4:
			var o := c * 16 + j * 4
			out[o] = r.x
			out[o + 1] = r.y
			out[o + 2] = r.z
			out[o + 3] = leaves + RANK_UNIT * quarter[c] + (AO_UNIT * ao[c * 4 + j] if not ao.is_empty() else 0.0)
	return out


## `one` repeated `n` times.
static func _repeat(one: PackedByteArray, n: int) -> PackedByteArray:
	var out := one.duplicate()
	while out.size() < one.size() * n:
		out.append_array(out.duplicate())
	out.resize(one.size() * n)
	return out


## Gives a material of tree_volume.gdshader (or its CASTER copy) the drawings and the ramps.
static func dress(mat: ShaderMaterial) -> void:
	for k in _uniforms:
		mat.set_shader_parameter(k, _uniforms[k])


## The shader's copy that draws the trees' shadows into the sun's shadow map.
static func caster(shader: Shader) -> Shader:
	return variant(shader, ["CASTER"])


## The shader's copy with `names` defined: TUBES (the wood), TUBES and OUTLINE (its outline), CASTER (the shadows).
static func variant(shader: Shader, names: Array) -> Shader:
	var key := [shader, names]
	if _variants.has(key):
		return _variants[key]
	var s := Shader.new()
	var defines := ""
	for d: String in names:
		defines += "\n#define " + d
	s.code = shader.code.replace("shader_type spatial;", "shader_type spatial;" + defines)
	s.resource_name = "%s %s" % [shader.resource_path.get_file(), " ".join(names)]
	_variants[key] = s
	return s


## The spot of sun cell `c` of the ground (SPOT_CELL wide) lets into the trees' shade: its middle in the cell and its
## radius, cells (0: none), in the 255ths the atlas keeps; it stays inside its cell, so the shader looks at one.
static func spot(c: Vector2i) -> Vector3:
	var h := hash(Vector2i(posmod(c.x, SPOT_SIDE), posmod(c.y, SPOT_SIDE)))
	if h % 100 >= SPOT_SHARE:
		return Vector3.ZERO
	var r := lerpf(SPOT_LEAST, SPOT_MOST, ((h >> 8) & 255) / 255.0)
	var room := 0.92 - 2.0 * r
	var at := Vector3(0.04 + r + room * ((h >> 16) & 127) / 127.0, 0.04 + r + room * ((h >> 23) & 127) / 127.0, r)
	return (at * 255.0).round() / 255.0


## A look's crown as rings round its trunk, for what comes down from it (drops, leaves, an eclipse's suns): the
## lowest ring's height over the foot, the rings' height step (RING_STEP), then how far the crown reaches from the axis
## in each step of height from there up, all in world units (so a tree drawn bigger or smaller has them all times its
## scale), the most of all its sides (a tree turns): its clumps' middles CLUMP_REACH round, its fronds
## from root to tip as wide as they are drawn (`size`: the look's frond), a willow's bunches as they hang from their
## anchors (`bunch`: its drawings' width, height and anchor's row, px), its core's and a palm's leaves' corners. Empty
## for a crown with none (the dead tree). (All the looks' at once take 33 ms on a PC, 2026-11-29: each is made when
## first asked for.)
static func _rings(crown: Dictionary, size: Vector3, bunch := Vector3.ZERO) -> PackedFloat32Array:
	var pos: PackedVector3Array = crown.pos
	var nrm: PackedVector3Array = crown.nrm
	var custom: PackedFloat32Array = crown.custom
	# Each piece's heights over the foot (from, to) and how far it reaches from the axis.
	var spans := PackedVector3Array()
	for q in int(crown.quads):
		var b := q * 4
		var p := pos[b]
		var kind := int(custom[b * 4])
		if kind % 8 == 0:
			spans.append(Vector3(p.y - CLUMP_REACH, p.y + CLUMP_REACH, Vector2(p.x, p.z).length() + CLUMP_REACH))
		elif kind % 8 == 1:
			var sc := custom[b * 4 + 1]
			# A pine's tuft packs its scale x 64 with more (export_p3d.py).
			if (kind >> 3) & 4 != 0:
				sc = float(int(roundf(sc)) & 255) / 64.0
			var half := (maxf(size.x, size.y) + 1.0) * sc / TEXELS
			var tip := p + nrm[b].normalized() * (1.08 * size.z * sc / TEXELS)
			for k in 3:
				var a := p.lerp(tip, k / 3.0)
				var c := p.lerp(tip, (k + 1) / 3.0)
				spans.append(Vector3(minf(a.y, c.y) - half, maxf(a.y, c.y) + half,
					maxf(Vector2(a.x, a.z).length(), Vector2(c.x, c.z).length()) + half))
		elif kind % 8 == 6:
			# A bunch's card stands on its anchor (all its corners there) and hangs from it as its drawing.
			spans.append(Vector3(p.y - (bunch.y - bunch.z) / TEXELS, p.y + bunch.z / TEXELS,
				Vector2(p.x, p.z).length() + bunch.x * 0.5 / TEXELS))
		else:
			var lo := INF
			var hi := -INF
			var far := 0.0
			for k in 4:
				var a := pos[b + k]
				lo = minf(lo, a.y)
				hi = maxf(hi, a.y)
				far = maxf(far, Vector2(a.x, a.z).length())
			spans.append(Vector3(lo, hi, far))
	var rings := PackedFloat32Array()
	if spans.is_empty():
		return rings
	var bottom := INF
	var top := -INF
	for sp in spans:
		bottom = minf(bottom, sp.x)
		top = maxf(top, sp.y)
	rings.resize(3 + floori((top - bottom) / RING_STEP))
	rings[0] = bottom
	rings[1] = RING_STEP
	for sp in spans:
		for i in range(floori((sp.x - bottom) / RING_STEP), floori((sp.y - bottom) / RING_STEP) + 1):
			rings[i + 2] = maxf(rings[i + 2], sp.z)
	return rings


## The crown rings (_rings) of the tree standing in column `col` as it is drawn in 3D now; empty when it is not.
static func crown_rings(w, col: Vector2i) -> PackedFloat32Array:
	var species: int = w.trees.get(col, -1)
	# A tree gone bare has no crown (build leaves it out): no shaft comes out of it.
	if not takes(species) or not crown_now(year_of(species, col)):
		return PackedFloat32Array()
	var i := Growth.standing_look(w, col)
	if i < 0:
		return PackedFloat32Array()
	var lk: Dictionary = looks[species][i]
	if not lk.has("rings"):
		lk.rings = _rings(lk.parts[0], lk.frond, lk.bunch)
	# The tree grows its own height (Growth.own_scale, as build lays it): its rings' heights, step and radii with it.
	var grown := Growth.own_of(Growth.own_step(col) if own_heights else Growth.OWN_LOOK)
	var rings: PackedFloat32Array = lk.rings.duplicate()
	for j in rings.size():
		rings[j] *= grown
	return rings


## Whether the trees of `species` are drawn in 3D (it has a 3D look).
static func takes(species: int) -> bool:
	return looks.has(species)


## The trees of the chunk at x0, z0 drawn in 3D, as one mesh: its crowns a surface, its wood the next (each with its
## material, _mats); null for none.
static func build(w, x0: int, z0: int) -> ArrayMesh:
	return build_pair(w, x0, z0)[0]


## The trees of the chunk at x0, z0 drawn in 3D (build's mesh) and their shadow's mesh, one surface of their looks'
## lighter copies (a look's `shade`: export_shade.py) for the CASTER copy, and that shadow's low part for the lights'
## (LOW_CUT); [null, null, null] for none.
static func build_pair(w, x0: int, z0: int) -> Array:
	var job := start_pair(w, x0, z0)
	step_pair(job, 1 << 30)
	return finish_pair(job)


## Drawing a chunk's trees, a step at a time (REND-103: a chunk of a thick wood took 3-9 ms on a PC in one call, a
## phone's frame many times that): start_pair, step_pair until it gives true, finish_pair. The chunk's columns
## with trees, its beds' saplings and its bushes are laid in that order, each list until MAX_QUADS is reached.
class PairJob:
	var w
	var x0: int
	var z0: int
	var surfaces: Array[_Surface] = [_Surface.new(), _Surface.new(), _Surface.new(), _Surface.new()]
	var quads := 0
	var bounds := [Vector3.INF, -Vector3.INF]
	## The list being laid (0 trees, 1 saplings, 2 bushes, 3 done), its items and the next.
	var list := 0
	var items: Array = []
	var next := 0
	## The crowns round its trees (limits_at's `seen`).
	var crowns := {}


static func start_pair(w, x0: int, z0: int) -> PairJob:
	var job := PairJob.new()
	job.w = w
	job.x0 = x0
	job.z0 = z0
	if looks.is_empty():
		job.list = 3
	else:
		job.items = w.tree_chunks.get(WorldCells.chunk_key(x0, z0), {}).keys()
	return job


## Lays the job's trees until `budget_us` microseconds have gone (at least one); true when all are laid.
static func step_pair(job: PairJob, budget_us: int) -> bool:
	var t0 := Time.get_ticks_usec()
	while job.list < 3:
		if job.next >= job.items.size() or not _lay_item(job, job.items[job.next]):
			job.list += 1
			job.next = 0
			if job.list == 1:
				job.items = job.w.fields.get(WorldCells.chunk_key(job.x0, job.z0), {}).keys()
			elif job.list == 2:
				job.items = job.w.bushes_in(job.x0, job.z0)
			continue
		job.next += 1
		if Time.get_ticks_usec() - t0 >= budget_us:
			break
	return job.list >= 3


## Lays item `it` of the job's list; false when it would pass MAX_QUADS (the rest of the list is left out).
static func _lay_item(job: PairJob, it) -> bool:
	var w = job.w
	if job.list == 0:
		# A column with a tree, its stump or a piece of its wood.
		var c: Vector2i = it
		var foot := [0, true]
		var lk := look_at(w, c, foot)
		if lk.is_empty():
			return true
		var year := year_of(w.trees.get(c, -1), c)
		var winter := winter_now(lk, year)
		var crown := crown_now(year)
		var marked := year + (PICKED if fruit_picked(w, c) else 0)
		var more: int = (lk.quads if crown else wood_quads(lk)) + (lk.winter_quads if not winter.is_empty() else 0) \
			+ _fruit_quads(lk, crown, marked) + _winter_berry_quads(lk, crown)
		if job.quads + more > MAX_QUADS:
			return false
		_lay(job.surfaces, lk, c, Vector3(c.x + 0.5, foot[0], c.y + 0.5) * CELL,
			own_step_at(c) if foot[1] else Growth.OWN_LOOK, marked, crown, winter, job.bounds,
			limits_at(w, c, -1, -1, 0.0, job.crowns) if foot[1] else PackedFloat32Array())
		job.quads += more
	elif job.list == 1:
		# The saplings on its beds (WorldData.fields) standing on a bed's top, through the year as their trees.
		var at: Vector3i = it
		var bed: Array = w.fields.get(WorldCells.chunk_key(job.x0, job.z0), {}).get(at, [])
		var c := Vector2i(at.x, at.z)
		var lk := sapling_look(bed, c)
		if lk.is_empty():
			return true
		var year := year_of(Growth.sapling_tree(bed), c)
		var crown := crown_now(year)
		var winter := winter_now(lk, year)
		var more: int = (lk.quads if crown else wood_quads(lk)) + (lk.winter_quads if not winter.is_empty() else 0)
		if job.quads + more > MAX_QUADS:
			return false
		_lay(job.surfaces, lk, c, Vector3(at.x + 0.5, at.y + 1, at.z + 0.5) * CELL, own_step_at(c), year, crown, winter,
			job.bounds)
		job.quads += more
	else:
		# Its bushes drawn in 3D (bush_looks) on the ground under their middles (Foliage.bush_foot), their column's
		# turn and variant, through the year as their kind (bush_years), a picked one's berries gone (PICKED).
		var cell: Vector3i = it
		var type: int = w.bushes.get(cell, -1)
		if not bush_looks.has(type):
			return true
		var c := Vector2i(cell.x, cell.z)
		var lk: Dictionary = bush_looks[type][Growth.variant_of(c, bush_looks[type].size())]
		var year: int = bush_years[type]
		var winter := winter_now(lk, year)
		var crown := crown_now(year)
		var more: int = (lk.quads if crown else lk.parts[1].quads) + (lk.winter_quads if not winter.is_empty() else 0) \
			+ _winter_berry_quads(lk, crown)
		if job.quads + more > MAX_QUADS:
			return false
		_lay(job.surfaces, lk, c, Foliage.bush_foot(w, cell), Growth.OWN_LOOK,
			year + (PICKED if w.bush_picked.has(cell) else 0), crown, winter, job.bounds)
		job.quads += more
	return true


## The meshes of a job all laid (step_pair): [trees, their shadow, its low part], [null, null, null] for none.
static func finish_pair(job: PairJob) -> Array:
	var surfaces := job.surfaces
	var bounds := job.bounds
	if job.quads == 0:
		return [null, null, null]
	var mesh := ArrayMesh.new()
	for k in 2:
		if surfaces[k].quads == 0:
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surfaces[k].arrays(_quads), [], {},
			(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		if k < _mats.size():
			mesh.surface_set_material(mesh.get_surface_count() - 1, _mats[k])
	# What the shader lays round the corners (the cards, the wind) stays inside the crowns' spheroids.
	mesh.custom_aabb = AABB(bounds[0], bounds[1] - bounds[0])
	var out: Array = [mesh]
	for k in [2, 3]:
		var shade: ArrayMesh = null
		if surfaces[k].quads > 0:
			shade = ArrayMesh.new()
			shade.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surfaces[k].arrays(_quads), [], {},
				(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
				| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
			shade.custom_aabb = mesh.custom_aabb
		out.append(shade)
	return out


## Lays look `lk` of the tree, its stump, the piece of wood or the sapling in column `c`, its foot at `p`, into a chunk's
## surfaces, turned its turn (Growth.turn_of) and grown to `step` of its own height (Growth.own_scale: its corners that
## much farther from its foot, its normals only turned; the shader scales what CUSTOM keeps in the look's own sizes by
## the step in COLOR's alpha), as a tree of `year` (YEAR_*) does now: its crown only if `crown` (crown_now), its
## `winter` parts (winter_now) with its wood. The mesh's box `bounds` [lo, hi] takes in the crown's spheroid, as large,
## never smaller (a card keeps its pixels when its tree is lower), and the stump's or the piece's own box.
## (`limits`: how far its crown may reach among its neighbours', limits_at.)
static func _lay(surfaces: Array[_Surface], lk: Dictionary, c: Vector2i, p: Vector3, step: int, year: int,
		crown: bool, winter: Array, bounds: Array, limits := PackedFloat32Array()) -> void:
	var from := [surfaces[0].parts.size(), surfaces[1].parts.size()]
	var turn := Growth.turn_of(c)
	var grown := Growth.own_of(step)
	var turned := Basis(Vector3.UP, -TreeLooks.turn_angle(turn))
	var t := Transform3D(turned * grown, p)
	for k in 2:
		if k > 0 or crown:
			# The light trees (light_wood) draw a leafy crown's wood from its shadow's coarser copy.
			var part: Dictionary = lk.shade[k] if k == 1 and crown and light_wood else lk.parts[k]
			surfaces[k].add(part, t, turned, Vector2(p.x, p.z), turn, 8 * step, year)
			# Its shadow (the third surface) from its lighter copy, the lights' (the fourth) from its low part.
			surfaces[2].add(lk.shade[k], t, turned, Vector2(p.x, p.z), turn, 8 * step, year)
			surfaces[3].add(lk.low[k], t, turned, Vector2(p.x, p.z), turn, 8 * step, year)
	# The limbs its crown's gaps show (_opened): in the shadow once the crown is gone (in leaf they are inside it).
	if lk.has("limbs"):
		surfaces[1].add(lk.limbs, t, turned, Vector2(p.x, p.z), turn, 8 * step, year)
		if not crown:
			surfaces[2].add(lk.limbs, t, turned, Vector2(p.x, p.z), turn, 8 * step, year)
			surfaces[3].add(_low(lk.limbs), t, turned, Vector2(p.x, p.z), turn, 8 * step, year)
	# Its fruit with its crown (_fruits; none once picked: PICKED), casting no shadow of its own.
	if _fruit_quads(lk, crown, year) > 0:
		surfaces[0].add(lk.fruit, t, turned, Vector2(p.x, p.z), turn, 8 * step, year)
	# What still hangs on its bare twigs in winter (winter_berries), its own year's, a picked one's gone (PICKED).
	if _winter_berry_quads(lk, crown) > 0:
		surfaces[0].add(lk.winter_berries, t, turned, Vector2(p.x, p.z), turn, 8 * step,
			YEAR_BERRIES + (year & PICKED))
	for part: Dictionary in winter:
		surfaces[1].add(part, t, turned, Vector2(p.x, p.z), turn, 8 * step, year)
		surfaces[2].add(part, t, turned, Vector2(p.x, p.z), turn, 8 * step, year)
		surfaces[3].add(_low(part), t, turned, Vector2(p.x, p.z), turn, 8 * step, year)
	if not limits.is_empty():
		# What is seen of it alone: its shadow among its neighbours' is as good whole.
		for k in 2:
			surfaces[k].press(from[k], lk, limits, Vector2(p.x, p.z))
	var r: Vector3 = lk.reach * maxf(grown, 1.0)
	var b: Vector3 = lk.box * grown
	bounds[0] = (bounds[0] as Vector3).min(p + Vector3(-maxf(r.z, b.x), minf(0.0, b.y), -maxf(r.z, b.x)))
	bounds[1] = (bounds[1] as Vector3).max(p + Vector3(maxf(r.z, b.x), maxf(r.x + r.y, b.z), maxf(r.z, b.x)))


## How many quads look `lk`'s fruit (_fruits) adds to a tree of `year` (YEAR_*, + PICKED once picked) drawn with its
## crown or not (`crown`): none without its crown or once picked.
static func _fruit_quads(lk: Dictionary, crown: bool, year: int) -> int:
	return lk.fruit.quads if crown and lk.has("fruit") and (year & PICKED) == 0 else 0


## How many quads the berries look `lk` keeps on its bare twigs in winter (winter_berries) add while its crown is not
## drawn (`crown` false: gone bare), none else.
static func _winter_berry_quads(lk: Dictionary, crown: bool) -> int:
	return lk.winter_berries.quads if not crown and lk.has("winter_berries") else 0


## A bush's winter berries (backlog 2д.4): the clumps of its crown `crown` with berries (BERRY_BIT) that the shader
## shows a share `share` of in summer by their own random (tree_volume.gdshader: fract(cu.z x 3.7) < berry_amount),
## those of them under `share`: drawn with YEAR_BERRIES, their berries alone.
static func _winter_clumps(crown: Dictionary, share: float) -> Dictionary:
	var custom: PackedFloat32Array = crown.custom
	return _part_of(crown, func(q: int) -> bool:
		var cx := custom[q * 16]
		var bits := floori((cx + 0.5) / 8.0)
		return roundi(cx - bits * 8.0) == 0 and (bits >> 7) & 1 == 1 and fposmod(custom[q * 16 + 2] * 3.7, 1.0) < share)


## A tree's winter fruit (backlog 2д.4: the rowan's): the cards of its `fruit` part (_fruits) whose own random (the
## word's top 10 bits) is under `share`, drawn with YEAR_BERRIES on its bare crown's places.
static func _winter_fruit(fruit: Dictionary, share: float) -> Dictionary:
	var custom: PackedFloat32Array = fruit.custom
	return _part_of(fruit, func(q: int) -> bool: return (roundi(custom[q * 16 + 1]) >> 12) / 1024.0 < share)


## The quads of `part` (four corners each) that `keep` (a quad's index -> bool) keeps, as a part of their own.
static func _part_of(part: Dictionary, keep: Callable) -> Dictionary:
	var out := {"pos": PackedVector3Array(), "nrm": PackedVector3Array(), "uv": PackedVector2Array(),
		"custom": PackedFloat32Array(), "spheroid": PackedFloat32Array(), "quads": 0, "tone": part.tone}
	for q in int(part.quads):
		if not keep.call(q):
			continue
		out.pos.append_array((part.pos as PackedVector3Array).slice(q * 4, q * 4 + 4))
		out.nrm.append_array((part.nrm as PackedVector3Array).slice(q * 4, q * 4 + 4))
		out.uv.append_array((part.uv as PackedVector2Array).slice(q * 4, q * 4 + 4))
		out.custom.append_array((part.custom as PackedFloat32Array).slice(q * 16, q * 16 + 16))
		out.spheroid.append_array((part.spheroid as PackedFloat32Array).slice(q * 16, q * 16 + 16))
		out.quads += 1
	return out


## The look of sapling record `f` (WorldData.fields) in column `col` drawn in 3D, {} for none: a sapling not grown a
## young tree yet (its third field), of a species with sapling looks, its stage's (Plants.stage), its column's variant
## (Growth.variant_of, of TreeLooks.YOUNG_VARIANTS).
static func sapling_look(f: Array, col: Vector2i) -> Dictionary:
	if f.size() < 3 or not Plants.is_sapling(str(f[0])) or float(f[2]) >= 1.0:
		return {}
	var species := Growth.sapling_tree(f)
	if not sapling.has(species):
		return {}
	var st := clampi(Plants.stage(str(f[0]), float(f[1])), 0, SAPLING_STAGES - 1)
	return sapling[species][st * TreeLooks.YOUNG_VARIANTS + Growth.variant_of(col, TreeLooks.YOUNG_VARIANTS)]


## How many of the looks `list` (TreeLooks.read) are their own, not another's twins (TreeLooks.twins).
static func _own_looks(list: Array) -> int:
	return list.filter(func(l: Dictionary) -> bool: return not l.get("twin", false)).size()


## What the tree of `species` on column `col` does over the year (YEAR_*, Foliage.year_kind): one of look.yaml's
## `evergreen` (the palms, the hot zones' trees) keeps all its leaves (user 2026-11-24).
static func year_of(species: int, col: Vector2i) -> int:
	var s: Dictionary = Trees.SPECIES[species]
	if s.pictures.get("evergreen", false) and not s.dead:
		return YEAR_HOT
	var kind := Foliage.year_kind(s, hash(col), species)
	if kind == Foliage.KEEPS_LEAVES:
		return YEAR_DRY
	if kind == Foliage.GOES_BARE:
		return YEAR_BARE
	return YEAR_EVERGREEN if kind == Foliage.EVERGREEN else YEAR_DEAD


## Whether the chunk at x0, z0 draws something that changes with the leaves' stage (set_leaves): a tree, a young
## tree or a bush drawn in 3D that goes bare or is dead (crown_now, winter_now). A chunk of evergreens is not drawn
## again (REND-103).
static func changes_with_leaves(w, x0: int, z0: int) -> bool:
	var key := WorldCells.chunk_key(x0, z0)
	for c: Vector2i in w.tree_chunks.get(key, {}):
		var species: int = w.trees.get(c, -1)
		if looks.has(species) and _seasonal(year_of(species, c)):
			return true
	var beds: Dictionary = w.fields.get(key, {})
	for at: Vector3i in beds:
		var species := Growth.sapling_tree(beds[at])
		if sapling.has(species) and _seasonal(year_of(species, Vector2i(at.x, at.z))):
			return true
	for cell: Vector3i in w.bushes_in(x0, z0):
		var type: int = w.bushes.get(cell, -1)
		if bush_looks.has(type) and _seasonal(bush_years[type]):
			return true
	return false


static func _seasonal(year: int) -> bool:
	return year == YEAR_BARE or year == YEAR_DEAD


## Whether a tree of the chunk at x0, z0 has had its fruit picked (WorldData.tree_fruits): only such a tree is
## drawn otherwise when the ripe share changes (set_fruit, fruit_picked).
static func has_picked_fruit(w, x0: int, z0: int) -> bool:
	if w.tree_fruits.is_empty():
		return false
	for c: Vector2i in w.tree_chunks.get(WorldCells.chunk_key(x0, z0), {}):
		if w.tree_fruits.has(c):
			return true
	return false


## The season whose ripe fruit the trees show (set by Sky: set_fruit): a species' share of it ripe is
## Bushes.ripe_share's, as ActionsGather.tree_fruits_left counts it.
static var fruit_season := 0


## Sets fruit_season; true when it changed (the chunks' trees are to be drawn again).
static func set_fruit(season: int) -> bool:
	if season == fruit_season:
		return false
	fruit_season = season
	return true


## Whether all the ripe fruit of the tree with its trunk in `c` has been picked (ActionsGather.tree_fruits_left 0
## while some is ripe): it is drawn with its fruit gone (PICKED).
static func fruit_picked(w, c: Vector2i) -> bool:
	var sp: int = w.trees.get(c, -1)
	if sp < 0 or not w.tree_fruits.has(c):
		return false
	var s: Dictionary = Trees.SPECIES[sp]
	var share := Bushes.ripe_share(s, fruit_season)
	return share > 0.0 and s.fruit != "" and int(w.tree_fruits[c]) >= roundi(s.fruits * share)


## Whether a tree of `year` (YEAR_*) draws its crown now: not one gone bare (stage LEAVES_GONE).
static func crown_now(year: int) -> bool:
	return not (stage == LEAVES_GONE and year == YEAR_BARE)


## The winter's parts (its wood) look `lk` of a tree of `year` draws now with its wood: a tree
## going bare's (or a dead one's) while the leaves go and once they are gone (stage), [] else.
static func winter_now(lk: Dictionary, year: int) -> Array:
	return lk.get("winter", []) if stage != LEAVES_WHOLE and (year == YEAR_BARE or year == YEAR_DEAD) else []


## How far the crown of the tree in column `col` may reach among the crowns round it (CrownRoom.limits), empty for a tree
## alone. `seen` keeps the crowns met (column -> _crown_at) for the next tree asked about. Look `i` of `species` with its foot at `foot` (world units) is asked for a tree that no longer stands (it falls).
static func limits_at(w, col: Vector2i, species := -1, i := -1, foot := 0.0, seen := {}) -> PackedFloat32Array:
	if not make_room:
		return PackedFloat32Array()
	var me := _crown_at(w, col) if i < 0 else _crown_of(looks[species][i], col, foot)
	if me.is_empty():
		return PackedFloat32Array()
	var near := []
	var mine: float = me[3].most * me[2]
	var far := ceili(mine / CELL) + CrownRoom.REACH
	var a := WorldCells.chunk_key(col.x - far, col.y - far)
	var b := WorldCells.chunk_key(col.x + far, col.y + far)
	for kz in range(a.y, b.y + 1):
		for kx in range(a.x, b.x + 1):
			for o: Vector2i in w.tree_chunks.get(Vector2i(kx, kz), {}):
				# Most stand too far off to touch it, which their species tells without a look at the tree itself.
				if o == col or (o - col).length_squared() > pow((mine + _widest(w.trees.get(o, -1), w.tree_age.has(o))) / CELL, 2.0):
					continue
				if not seen.has(o):
					seen[o] = _crown_at(w, o)
				var it: Array = seen[o]
				if not it.is_empty():
					near.append(it)
	if near.is_empty():
		return PackedFloat32Array()
	return CrownRoom.limits(me, near, Basis(Vector3.UP, -TreeLooks.turn_angle(Growth.turn_of(col))))


## No crown of `species` reaches farther from its trunk than this (world units), a great tree's only if `great`.
static func _widest(species: int, great: bool) -> float:
	if _wide.is_empty():
		for of: int in looks:
			var ready := [0.0, 0.0]
			var great_from := Growth.GREAT_SIZE * int(Trees.SPECIES[of].pictures.get("variants", TreeLooks.VARIANTS))
			for i in looks[of].size():
				var r: float = (looks[of][i].reach.z + CLUMP_REACH) * Growth.own_of(Growth.OWN_STEPS)
				ready[1] = maxf(ready[1], r)
				if i < great_from:
					ready[0] = maxf(ready[0], r)
			_wide[of] = ready
	return _wide[species][int(great)] if _wide.has(species) else 0.0


## The crown in column `col` for CrownRoom.limits ([trunk, foot's height, times its own height, room_of]), a young tree's
## too; empty for none. A tree gone bare keeps its place: its boughs do not stir as its leaves fall.
static func _crown_at(w, col: Vector2i) -> Array:
	var species: int = w.trees.get(col, -1)
	if not looks.has(species):
		return []
	var foot := [0, true]
	var i := Growth.standing_look(w, col, foot)
	if i >= 0:
		return _crown_of(looks[species][i], col, foot[0] * CELL)
	i = Growth.young_look(w, col, foot) if young.has(species) else -1
	return _crown_of(young[species][i], col, foot[0] * CELL) if i >= 0 else []


static func _crown_of(lk: Dictionary, col: Vector2i, foot: float) -> Array:
	if not lk.has("room"):
		if not lk.has("rings"):
			lk.rings = _rings(lk.parts[0], lk.frond, lk.bunch)
		CrownRoom.room_of(lk, lk.rings)
	return [(Vector2(col) + Vector2(0.5, 0.5)) * CELL, foot, grown_at(col), lk.room] if not lk.room.is_empty() else []


## What column `col` shows in 3D, {} for nothing: its standing tree's look, else its young tree's, else its stump,
## else the piece of wood lying there, of a species drawn in 3D; the foot's level in foot[0], and in foot[1] whether
## it grows its tree's own height (a tree, a stump; a piece lies as its look is).
static func look_at(w, col: Vector2i, foot: Array) -> Dictionary:
	var species: int = w.trees.get(col, -1)
	if not looks.has(species):
		return {}
	foot[1] = true
	var i := Growth.standing_look(w, col, foot)
	if i >= 0:
		return looks[species][i]
	if young.has(species):
		i = Growth.young_look(w, col, foot)
		if i >= 0:
			return young[species][i]
	i = Growth.stump_look(w, col, foot)
	if i >= 0 and stumps.has(species):
		return _stump(species, i, col)
	foot[1] = false
	if unlanded.has(col):
		return {}
	i = Growth.piece_look(w, col, foot)
	if i >= 0 and pieces.has(species) and pieces[species].has(i):
		return pieces[species][i]
	return {}


## How many times its look's height the tree of column `col` grew (Growth.own_scale; 1 while own_heights is off),
## its stump's too.
static func grown_at(col: Vector2i) -> float:
	return Growth.own_of(own_step_at(col))


## The step of its own height the tree of column `col` is drawn at (build).
static func own_step_at(col: Vector2i) -> int:
	return Growth.own_step(col) if own_heights else Growth.OWN_LOOK


## The stump column `col` shows, {} for none (look_at).
static func stump_at(w, col: Vector2i) -> Dictionary:
	var species: int = w.trees.get(col, -1)
	var i := Growth.stump_look(w, col)
	if i < 0 or not stumps.has(species):
		return {}
	return _stump(species, i, col)


## The stump of size `size` (Growth.stump_look) of `species` in column `col`: its look's (one a look, by the species'
## variants, TreeLooks.stump_of).
static func _stump(species: int, size: int, col: Vector2i) -> Dictionary:
	var p: Dictionary = Trees.SPECIES[species].pictures
	var variants: int = p.get("variants", TreeLooks.VARIANTS)
	return stumps[species][mini(size * variants + Growth.variant_of(col, variants), stumps[species].size() - 1)]


## The standing trees of the chunk at x0, z0 drawn in 3D: column -> [its look (an index of looks[its species]), its
## foot (world units)]. A tree gone from it to a stump was felled: it falls (ChunkStreamer, TreeHits.fall).
static func standing(w, x0: int, z0: int) -> Dictionary:
	var out := {}
	var foot := [0]
	for col: Vector2i in w.tree_chunks.get(WorldCells.chunk_key(x0, z0), {}):
		if not looks.has(w.trees[col]):
			continue
		var i := Growth.standing_look(w, col, foot)
		if i >= 0 and i < looks[w.trees[col]].size():
			out[col] = [i, Vector3(col.x + 0.5, foot[0], col.y + 0.5) * CELL]
	return out


## The ramp row of species looks `p` (TreeLooks.read: its look.yaml's colours), RAMP_W colours (null where it has none).
static func _ramp(p: Dictionary) -> Array:
	var out := []
	out.resize(RAMP_W)
	for d: Array in [[0, 7, p.get("leaves", [])], [7, 4, p.get("bark", [])], [AUTUMN_AT, 1, p.get("autumn", [])],
			[DRY_AT, 7, p.get("dry", [])],
			[BLOSSOM_AT, 7, p.get("blossom", [])], [WOOD_AT, 7, p.get("wood", [])], [FRUIT_AT, 1, p.get("fruit", [])]]:
		var cs: Array = d[2]
		for j in int(d[1]):
			if not cs.is_empty():
				out[int(d[0]) + j] = cs[mini(j, cs.size() - 1)]
	var fruit: Array = p.get("fruit", [])
	if not fruit.is_empty():
		for j in mini(fruit.size() - 1, FRUIT_SHADES - 1):
			out[FRUIT_AT + 2 + j] = fruit[j + 1]
		var unripe: Array = p.get("fruit_unripe", [])
		for j in mini(unripe.size(), 2):
			out[FRUIT_UNRIPE_AT + j] = unripe[j]
	return out


## One falling tree's mesh (TreeHits.fall): look `i` of `species` at `foot` turned `turn` (Growth.turn_of) and grown
## to step `step` of its own height, of `year` (YEAR_*), as build draws it (its crown, its winter by the stage), its
## corners marked its own (COLOR.a: + FALLING, tree_volume.gdshader's `mine`), so the shader turns it over its stump's
## cut. `limits`: limits_at, as it stood.
static func falling_mesh(species: int, i: int, foot: Vector3, turn: int, step: int, year: int,
		limits := PackedFloat32Array()) -> ArrayMesh:
	var lk: Dictionary = looks[species][i]
	var turned := Basis(Vector3.UP, -TreeLooks.turn_angle(turn))
	var t := Transform3D(turned * Growth.own_of(step), foot)
	var winter := winter_now(lk, year)
	var mesh := ArrayMesh.new()
	for k in 2:
		var s := _Surface.new()
		if k > 0 or crown_now(year):
			s.add(lk.parts[k], t, turned, Vector2(foot.x, foot.z), turn, 8 * step + FALLING, year)
			if k > 0 and lk.has("limbs"):
				s.add(lk.limbs, t, turned, Vector2(foot.x, foot.z), turn, 8 * step + FALLING, year)
		for part: Dictionary in winter:
			if k > 0:
				s.add(part, t, turned, Vector2(foot.x, foot.z), turn, 8 * step + FALLING, year)
		if s.quads == 0:
			continue
		if not limits.is_empty():
			s.press(0, lk, limits, Vector2(foot.x, foot.z))
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s.arrays(_quads), [], {},
			(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		if k < _mats.size():
			mesh.surface_set_material(mesh.get_surface_count() - 1, _mats[k])
	return mesh


## A surface of a chunk's mesh as its trees' parts are appended to it (build): the part of a look turned, grown and
## moved to its tree's foot by `t`, its normals turned by `turned`, the foot (UV2), its `turn` (Growth.turn_of:
## TreeLooks.TURNS-ths; its low 3 bits in COLOR's alpha, its high ones in the blue over the bark map, TURN_HIGH),
## `word` (COLOR's alpha with them: 8 x the step of its own height, Growth.own_step, + FALLING on a falling tree's own
## copy) and `year` (YEAR_*: COLOR's green, the drawing + 16 x it) its own.
class _Surface:
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var custom := PackedFloat32Array()
	var spheroid := PackedFloat32Array()
	var quads := 0
	## The parts laid, each with where its corners begin (for press).
	var parts := []
	var _foot := PackedVector2Array()
	var _tone := PackedColorArray()

	func add(part: Dictionary, t: Transform3D, turned: Basis, foot: Vector2, turn: int, word: int, year: int) -> void:
		var n: int = part.pos.size()
		parts.append([part, pos.size()])
		pos.append_array(t * (part.pos as PackedVector3Array))
		nrm.append_array(Transform3D(turned, Vector3.ZERO) * (part.nrm as PackedVector3Array))
		uv.append_array(part.uv)
		custom.append_array(part.custom)
		spheroid.append_array(part.spheroid)
		var tone: Color = part.tone
		_tone.resize(n)
		_tone.fill(Color(tone.r, (roundf(tone.g * 255.0) + 16.0 * year) / 255.0,
			(roundf(tone.b * 255.0) + TURN_HIGH * (turn >> 3)) / 255.0, ((turn & 7) + word) / 255.0))
		col.append_array(_tone)
		_foot.resize(n)
		_foot.fill(foot)
		uv2.append_array(_foot)
		quads += part.quads

	## The parts from number `first` on, of a tree of look `lk` at `foot`, drawn in to `limits` (CrownRoom).
	func press(first: int, lk: Dictionary, limits: PackedFloat32Array, foot: Vector2) -> void:
		for i in range(first, parts.size()):
			CrownRoom.press(parts[i][0], lk.room, limits, pos, custom, parts[i][1], foot, lk.frond.z)

	## Its arrays as a mesh takes them, its indices cut from `quads6` (six a quad).
	func arrays(quads6: PackedInt32Array) -> Array:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = pos
		a[Mesh.ARRAY_NORMAL] = nrm
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_COLOR] = col
		a[Mesh.ARRAY_CUSTOM0] = custom
		a[Mesh.ARRAY_CUSTOM1] = spheroid
		a[Mesh.ARRAY_INDEX] = quads6.slice(0, quads * 6)
		return a
