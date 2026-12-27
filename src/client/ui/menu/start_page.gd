extends VBoxContainer
## «Старт» of «New world» (WorldSetup): the biomes a world may start in (the biomes' `start`), as pictures of their
## land three in a row, under a strip for each kind of start (Biomes.STARTS: how hard it is on a newcomer), and a
## button that picks one at random. The one chosen is lit. A biome where beasts hunt people has a paw on its
## picture. The biomes are those of the mods chosen for the world, and of them only the usual start and the ones the
## player has been in (KnownBiomes): a line under them says how many there are.

const Biomes := preload("res://src/shared/content/biomes.gd")
const Content := preload("res://src/shared/content/content.gd")
const Items := preload("res://src/shared/content/items.gd")
const ItemIcons := preload("res://src/client/ui/bag/item_icons.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const KnownBiomes := preload("res://src/client/game/known_biomes.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Mods := preload("res://src/shared/content/mods.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")

## The player picked the biome of start number `number` (Biomes.start_number; 0 the usual start).
signal picked(number: int)
## The player asked for one at random (WorldSetup picks it: one without a place fit for a start is passed over).
signal rolled

const ACROSS := 3
const GAP := 4
## A picture's size, in UI pixels, and the frame round it.
const PICTURE := Vector2i(104, 56)
const FRAME := 2
## A name under its picture: its lines at most, and the gaps between them (the theme's) and over and under them.
const NAME_LINES := 2
const LINE_GAP := 4
const NAME_GAP := 3
## The strips' pictures and words, a kind of start each.
const KINDS := {"mild": ["sun_cloud", "[start_mild]"], "cold": ["fireside", "[start_cold]"], "hot": ["sun", "[start_hot]"], "frost": ["snow", "[start_frost]"]}

## The tiles in the order shown: [button, start number].
var tiles: Array[Array] = []
var chosen := 0


## Shows those of `biomes` ([record, start number, hunters' names] each: biomes_of) the player may pick, `number` lit.
## `looking`: more of them may come, the maps of the worlds played before are being looked through (MapBiomes).
func fill(biomes: Array, number: int, looking := false) -> void:
	add_theme_constant_override("separation", GAP)
	var open := opened(biomes)
	if open.size() > 1:
		var any := Kit.button("[start_random]", rolled.emit, 0, Kit.BUTTON_H)
		any.icon = UiStyle.icon("dice")
		any.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(any)
	for kind: String in Biomes.STARTS:
		var of_kind := open.filter(func(e: Array) -> bool: return e[0].start == kind)
		if of_kind.is_empty():
			continue
		add_child(Kit.section(picture(KINDS[kind][0]), "", KINDS[kind][1]))
		var grid := GridContainer.new()
		grid.columns = ACROSS
		grid.add_theme_constant_override("h_separation", GAP)
		grid.add_theme_constant_override("v_separation", GAP)
		add_child(grid)
		for e: Array in of_kind:
			var tile := _tile(e[0], e[2])
			tile.pressed.connect(pick.bind(e[1]))
			grid.add_child(tile)
			tiles.append([tile, e[1]])
	if open.size() < biomes.size():
		var under := MarginContainer.new()
		under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		under.add_theme_constant_override("margin_top", GAP)
		under.add_child(Kit.note("[start_maps_are_read]" if looking else Lang.f("[start_explored]", [open.size(), biomes.size()]), Kit.ROW))
		add_child(under)
	light(number)


## Picks the biome of start number `number`: its tile is lit, `picked` tells it.
func pick(number: int) -> void:
	light(number)
	picked.emit(number)


## The tile chosen moved by `dir` (x along the row, y a row down or up); whether it could.
func step(dir: Vector2i) -> bool:
	if tiles.is_empty():
		return false
	var at := maxi(0, tiles.find_custom(func(t: Array) -> bool: return t[1] == chosen))
	var from: Rect2 = tiles[at][0].get_global_rect()
	var best := -1
	var least := INF
	for i in tiles.size():
		var off: Vector2 = tiles[i][0].get_global_rect().get_center() - from.get_center()
		if dir.x != 0:
			if i == at + dir.x:
				best = i
		elif signf(off.y) == dir.y and absf(off.y) > from.size.y / 2.0:
			var far := absf(off.y) * 4.0 + absf(off.x)
			if far < least:
				least = far
				best = i
	if best < 0:
		return false
	pick(tiles[best][1])
	return true


## The tile chosen (null: none of the page).
func lit() -> Button:
	for t in tiles:
		if t[1] == chosen:
			return t[0]
	return null


## Lights the tile of start number `number`.
func light(number: int) -> void:
	chosen = number
	for t in tiles:
		var on: bool = t[1] == chosen
		if on:
			UiStyle.accent(t[0])
		else:
			UiStyle.plain(t[0])
		var words: Label = t[0].get_meta("words")
		words.add_theme_color_override("font_color", UiStyle.DARK_INK if on else UiStyle.INK)


func _tile(rec: Dictionary, hunters: PackedStringArray) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = Lang.t(rec.title) + "\n" + Lang.t(KINDS[rec.start][1]) + ("" if hunters.is_empty() else "\n" + _hunters_line(hunters))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	b.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, FRAME)
	var pic := TextureRect.new()
	pic.texture = land(rec)
	pic.custom_minimum_size = PICTURE
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pic)
	if not hunters.is_empty():
		var mark := TextureRect.new()
		mark.texture = UiStyle.outlined(UiStyle.icon("paw"))
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.add_child(mark)
		mark.position = Vector2(PICTURE.x - mark.texture.get_width() - 2, 2)
	var words := UiStyle.label(rec.title)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.max_lines_visible = NAME_LINES
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(words)
	b.set_meta("words", words)
	# The name's room, its lines and a gap over and under them: a button does not take its children's size.
	var lines := mini(UiStyle.text_lines(rec.title, PICTURE.x), NAME_LINES)
	var tall := lines * UiStyle.font().get_height(UiStyle.FONT_SIZE) + (lines - 1) * LINE_GAP + 2 * NAME_GAP
	b.custom_minimum_size = Vector2(PICTURE.x + 2 * FRAME, PICTURE.y + tall + 2 * FRAME)
	return b


# --- What the biomes are -----------------------------------------------------------------


## The biomes of bundles `bundles` a world may start in, for `fill`: [record, start number, hunters' names] each, the
## usual start first, the rest by their names.
static func biomes_of(bundles: Array) -> Array:
	var out := []
	for r: Dictionary in Content.records_of("biomes", bundles):
		if r.start != "":
			out.append([r, 0 if r.spawn else Biomes.number_of(r.id), hunters_of(r.id, bundles)])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		return a[1] == 0 if (a[1] == 0) != (b[1] == 0) else Lang.t(a[0].title).naturalnocasecmp_to(Lang.t(b[0].title)) < 0)
	return out


## Those of `biomes` (biomes_of) the player may pick: the usual start and the ones they have been in.
static func opened(biomes: Array) -> Array:
	return biomes.filter(func(e: Array) -> bool: return KnownBiomes.opens(e[1]))


## The biome of start number `number` among those of bundles `bundles`, [] for none.
static func find(bundles: Array, number: int) -> Array:
	for e: Array in biomes_of(bundles):
		if e[1] == number:
			return e
	return []


## The name of biome `e` (an entry of biomes_of).
static func title_of(e: Array) -> String:
	return e[0].title if not e.is_empty() else "[start_usual]"


## The name of the biome of start number `number` in any mod here, "" for the usual start or none (a world saved with
## a mod that is not here).
static func title_for(number: int) -> String:
	if number != 0:
		for r: Dictionary in Content.records_of("biomes", Mods.all()):
			if r.start != "" and Biomes.number_of(r.id) == number:
				return r.title
	return ""


## The names of the beasts of bundles `bundles` that live in biome `id` and hunt people: meat eaters that bite.
static func hunters_of(id: String, bundles: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	for c: Dictionary in Content.records_of("creatures", bundles):
		if c.bite > 0.0 and "meat" in c.diet and id in c.biomes:
			out.append(Lang.t(c.title))
	return out


static func _hunters_line(hunters: PackedStringArray) -> String:
	return Lang.f("[start_hunters]", [", ".join(hunters)])


## What makes the start in biome `e` (an entry of biomes_of; [] none) hard: [picture, words] each.
static func hardships(e: Array) -> Array:
	var out := []
	if e.is_empty():
		return out
	if e[0].start != Biomes.STARTS[0]:
		out.append([picture(KINDS[e[0].start][0]), Lang.t(KINDS[e[0].start][1])])
	if not e[2].is_empty():
		out.append([UiStyle.icon("paw"), _hunters_line(e[2])])
	return out


## The picture of biome `rec`'s land, or a plain one of its colour.
static func land(rec: Dictionary) -> Texture2D:
	var out: Texture2D = Content.texture(Content.asset(rec, rec.picture)) if rec.picture != "" else null
	if out != null:
		return out
	var plain := Image.create_empty(PICTURE.x, PICTURE.y, false, Image.FORMAT_RGB8)
	plain.fill(rec.color)
	return ImageTexture.create_from_image(plain)


## The picture `name` of the interface: an icon of UiStyle, else one of its files.
static func picture(name: String) -> Texture2D:
	return UiStyle.icon(name) if UiStyle.has_icon(name) else ItemIcons.picture(name)
