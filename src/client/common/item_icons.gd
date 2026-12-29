extends RefCounted
## Pictures of items for the bag and the hotbar, and the small pictures of the interface
## (the hand, the sack, the vitals' heart, food and bolt, the weight). An item's `icon`
## names `content/<mod>/icons/<icon>.png` of its mod (12×12, drawn once by
## `tools/art/icons/icon_art.gd` and written by `tools/art/make_icons.gd`, so a mod paints its own);
## an item without one shows the material it places as a small block, drawn from its
## tiles in the atlas the HUD is given (see use_atlas, block_image). The interface's
## pictures are `assets/ui/<name>.png`.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Dishes := preload("res://src/shared/content/dishes.gd")
const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Books := preload("res://src/shared/game/people/books.gd")
const CardThings := preload("res://src/shared/game/player/card_things.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
const CardMini := preload("res://src/client/common/card_mini.gd")
const Content := preload("res://src/shared/content/content.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")

## The interface's own pictures (see picture), among them the bare hands (`hand` the right one,
## `hand_left`) and the empty slots of the character (`slot_<place>`, Inventory's places).
const UI := ["hand", "hand_left", "sack", "heart", "heart_big", "heart_gold", "food", "bolt", "weight", "thermo",
	"drop", "water", "sleep", "sick", "slot_head", "slot_body", "slot_legs", "slot_feet", "slot_back", "slot_neck",
	"slot_wrists", "slot_ornament", "fireside", "rested", "hearty", "sneezy", "chilled"]
## The warm light and the cool shade a block's picture is lit with (see block_image).
const BLOCK_LIGHT := Color("#fff4d6")
const BLOCK_SHADE := Color("#141028")

static var _cache := {}
## How many times the pictures were forgotten (forget): a picture kept by a window from before is another now.
static var made := 0
## Where each item's picture lies, by its bundle, mod and icon (see icon_path): looking
## for the file costs a check of the disk each time, and the hotbar asks on every change.
static var _paths := {}
## The images the pictures were made from, by their file (see image_of).
static var _images := {}
## The pictures of the blocks, by material (see block_image).
static var _blocks := {}
static var _atlas: Texture2D
static var _tile := 16
static var _tiles := 1


## The terrain atlas the tiles of block items are cut from.
static func use_atlas(atlas: Texture2D, tile: int, tiles: int) -> void:
	_atlas = atlas
	_tile = tile
	_tiles = tiles
	_cache.clear()
	_blocks.clear()


## Where item `item` keeps its picture `icon`: in its bundle (see Content.asset).
static func icon_path(item: Dictionary) -> String:
	var key := "%s|%s|%s" % [item.get("bundle", ""), item.get("mod", ""), item.icon]
	if not _paths.has(key):
		_paths[key] = Content.asset(item, "icons/%s.png" % item.icon)
	return _paths[key]


## Where the interface's picture `name` is.
static func ui_path(name: String) -> String:
	return "res://assets/ui/%s.png" % name


## Forgets the pictures read, for a hot reload of the mods (ModReload): the items'
## icons are read again, from their files (Content.picture).
static func forget() -> void:
	made += 1
	_cache = {}
	_paths = {}
	_images = {}
	_blocks = {}
	CardMini.forget()
	UiStyle.forget()


## The interface's picture `name` (see UI), null for none.
static func picture(name: String) -> Texture2D:
	return _read(ui_path(name))


## The picture of the simplest item used as a tool of `kind` (an axe, a pickaxe: Items.with_tool),
## null when no mod has one.
static func of_tool(kind: String) -> Texture2D:
	return of_item(Items.with_tool(kind))


## The pictures of the music window's tracks: each instrument's, the first item playing it.
static func of_instruments() -> Dictionary:
	var pics := {}
	var items := Items.by_track()
	for t: String in items:
		pics[t] = of_item(items[t])
	return pics


## The picture of group `g` of items (fish, berries): its item bag `inv` holds most of (null: none
## asked), else its first loaded; null when no item is one.
static func of_group(g: String, inv = null) -> Texture2D:
	var best := ""
	var most := 0
	for id: String in Items.in_group(g):
		var n: int = inv.count(id) if inv != null else 0
		if best == "" or n > most:
			best = id
			most = n
	return of_item(best) if best != "" else null


## The picture at `path`, read once, null when there is none.
static func _read(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var tex: Texture2D = null
	var img := Content.picture(path)
	if img != null:
		tex = UiStyle.UiAtlas.add(img, "file:" + path)
		_images[path] = img
		UiStyle.remember(tex, img)
	_cache[path] = tex
	return tex


## The image of item `id`'s picture (see of_item), null for none: kept from the file,
## not read back from the texture, which in the browser waits for the graphics card.
static func image_of(id: String) -> Image:
	var item := Items.get_item(id)
	if item.is_empty():
		return null
	if item.icon != "":
		var path := icon_path(item)
		_read(path)
		return _images.get(path)
	var m := Mat.index(item.place)
	return block_image(m) if m >= 0 else null


## The picture of item `id`: its icon, or the block of the material it places.
static func of_item(id: String) -> Texture2D:
	if Dishes.OF in id:
		return _bowl(id)
	var item := Items.get_item(id)
	if item.is_empty():
		return null
	if item.icon != "":
		return _read(icon_path(item))
	var m := Mat.index(item.place)
	return block(m) if m >= 0 else null


## The picture of a dish of a pot by its full id (Dishes.id_of): a bowl of what is in it (DishIcons).
static func _bowl(id: String) -> Texture2D:
	var ids := Dishes.ids_in(id.get_slice(Dishes.OF, 1))
	if ids.is_empty():
		return of_item(id.get_slice(Dishes.OF, 0))
	# The dish itself does not show in it: one picture for bowls of the same.
	var key := "bowl:" + Dishes.AND.join(ids)
	if not _cache.has(key):
		# By its path: the menu's own scene reads this script and never needs a bowl (ui_test START_LINES).
		var img: Image = load("res://src/client/common/dish_icons.gd").bowl(ids)
		var tex := UiStyle.UiAtlas.add(img, key)
		UiStyle.remember(tex, img)
		_cache[key] = tex
	return _cache[key]


## The picture of stack `s` (a bag slot's array, Inventory.slots; null: none): its item's,
## in the colours of its dye when it is dyed (dyed; a written book's cover, Books.cover_of), of its breed for a live
## animal (of_breed), a collectible card's own (of_card).
static func of_stack(s) -> Texture2D:
	if s == null:
		return null
	if CardThings.is_card(s[0]):
		return of_card(s[0], Inventory.text_of(s))
	if Dishes.is_dish(s[0]):
		return of_item(Dishes.id_of(s[0], Inventory.text_of(s)))
	var breed := Inventory.breed_of(s)
	if breed != "":
		return of_breed(s[0], breed)
	var dye := Books.cover_of(s) if Books.is_book(s[0]) else Inventory.dye_of(s)
	return dyed(s[0], dye) if dye != "" else of_item(s[0])


## The picture of live animal `id` of breed `breed` (its species' `breeds`): the one drawn for it, `<icon>_<breed>`, else
## the item's own (the first breed's, the wild one's; a chick is yellow whatever it grows into).
static func of_breed(id: String, breed: String) -> Texture2D:
	var key := "breed:%s:%s" % [id, breed]
	if not _cache.has(key):
		var item := Items.get_item(id)
		var path := breed_path(item, breed) if item.get("icon", "") != "" else ""
		_cache[key] = _read(path) if path != "" and Content.exists(path) else of_item(id)
	return _cache[key]


## Where live animal `item` keeps the picture of its breed `breed`, `<icon>_<breed>`.
static func breed_path(item: Dictionary, breed: String) -> String:
	return icon_path({"bundle": item.get("bundle", ""), "mod": item.get("mod", ""), "icon": "%s_%s" % [item.icon, breed]})


## The glow of a cell with stack `s` in it (HotbarSlot.grade): the grade of its quality, a collectible card's or a fine
## specimen's (Specimens) its own; -1 for none.
static func glow_of(s) -> int:
	if s == null:
		return -1
	if CardThings.is_card(s[0]):
		var c := CardThings.read(Inventory.text_of(s))
		return Quality.GRADES.size() + c[1] if not c.is_empty() else -1
	var fine := Specimens.grade_of(s[0], Inventory.text_of(s))
	if fine > 0:
		return Quality.GRADES.size() + fine
	return Quality.grade(Inventory.quality(s))


## The collectible card that text `text` of item `item` tells of, in its grade (CardThings, CardMini), made once.
static func of_card(item: String, text: String) -> Texture2D:
	var key := "card:" + text
	if _cache.has(key):
		return _cache[key]
	var c := CardThings.read(text)
	if c.is_empty():
		return of_item(item)
	var img := CardMini.icon(c[0], c[1])
	var tex := UiStyle.UiAtlas.add(img, key)
	UiStyle.remember(tex, img)
	_cache[key] = tex
	return tex


## The picture of item `id` dyed with dye `dye` (Items.cloth, Items.dye_shades): the
## pixels of its cloth's three colours in the dye's three shades (a thing set down, with a
## `model_cloth`, takes only its `dye_strength` of them, as its model does); made once.
static func dyed(id: String, dye: String) -> Texture2D:
	var key := "dye:%s:%s" % [id, dye]
	if _cache.has(key):
		return _cache[key]
	var img := image_of(id)
	# A written book's cover takes its dye as cloth does (Books).
	var cloth: Array = Items.cloth(id) if not Items.cloth(id).is_empty() else Items.get_item(id).get("cover", [])
	var shades := Items.dye_shades(dye)
	if img == null or cloth.size() != 3 or shades.size() != 3:
		return of_item(id)
	img = img.duplicate()
	var rec := Items.get_item(id)
	var strength: float = rec.get("dye_strength", 1.0) if not rec.get("model_cloth", []).is_empty() else 1.0
	var to := {}
	for i in 3:
		to[(cloth[i] as Color).to_rgba32() | 0xff] = (cloth[i] as Color).lerp(shades[i], strength)
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			var k := Color(p.r, p.g, p.b).to_rgba32() | 0xff
			if p.a > 0.0 and to.has(k):
				var c: Color = to[k]
				img.set_pixel(x, y, Color(c.r, c.g, c.b, p.a))
	var tex := UiStyle.UiAtlas.add(img, key)
	UiStyle.remember(tex, img)
	_cache[key] = tex
	return tex


## The average colour of item `id`'s picture, `fallback` without one.
static func colour_of(id: String, fallback: Color) -> Color:
	var img := image_of(id)
	if img == null:
		return fallback
	var sum := Color(0, 0, 0, 0)
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			sum += Color(p.r, p.g, p.b, 1.0) * p.a
	return Color(sum.r / sum.a, sum.g / sum.a, sum.b / sum.a) if sum.a > 0.0 else fallback


## The picture of material `m` as a block (see block_image), null without the atlas.
static func block(m: int) -> Texture2D:
	var key := "block:%d" % m
	if _cache.has(key):
		return _cache[key]
	var img := block_image(m)
	if img == null:
		return null
	var tex := UiStyle.UiAtlas.add(img, key)
	UiStyle.remember(tex, img)
	_cache[key] = tex
	return tex


## Material `m` as a small cube in the items' style (tools/art/icons/icon_art.gd), the way the
## items' metal bars lie: 12x12, its front a square of its side tile, shaded towards the
## bottom, under a lid of two rows of its top tile going back up to the right, lit, with
## a pixel of shine, and its right side two columns of the side tile in shade; an outline
## round it in a dark tone of its colour. Made once from the atlas, or, before a world is
## built (the main menu), from the material's own texture; null when it has none. A material drawn as
## models has no place in the atlas (Mat.TILED): its cube is of its one colour.
static func block_image(m: int) -> Image:
	if _blocks.has(m):
		return _blocks[m]
	var atlas_img: Image
	var top := Vector2i.ZERO
	var side := Vector2i(_tile, 0)
	if m >= Mat.TILED:
		atlas_img = Image.create_empty(_tile * 2, _tile, false, Image.FORMAT_RGBA8)
		atlas_img.fill(PixelTextures.tint(m))
	elif _atlas == null:
		atlas_img = PixelTextures.texture_of(m)
	else:
		atlas_img = PixelTextures.atlas_image if PixelTextures.atlas_image != null else _atlas.get_image()
		top = _tile_at(m * 3)
		side = _tile_at(m * 3 + 1)
	if atlas_img == null:
		return null
	# The pieces are cut from the middle of the tiles.
	var o := int((_tile - 8) / 2.0)
	var img := Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 8:
		for x in 8:
			var c := atlas_img.get_pixelv(side + Vector2i(x + o, y + o)).lerp(BLOCK_SHADE, 0.04 * y)
			if y == 0:
				c = c.lerp(BLOCK_LIGHT, 0.18)
			img.set_pixel(1 + x, 3 + y, c)
	for x in 8:
		img.set_pixel(2 + x, 2, atlas_img.get_pixelv(top + Vector2i(x + o, o + 5)).lerp(BLOCK_LIGHT, 0.3))
		img.set_pixel(3 + x, 1, atlas_img.get_pixelv(top + Vector2i(x + o, o + 3)).lerp(BLOCK_LIGHT, 0.42))
	for y in 7:
		img.set_pixel(9, 3 + y, atlas_img.get_pixelv(side + Vector2i(o + 8, y + o)).lerp(BLOCK_SHADE, 0.35))
		img.set_pixel(10, 2 + y, atlas_img.get_pixelv(side + Vector2i(o + 9, y + o)).lerp(BLOCK_SHADE, 0.45))
	img.set_pixel(3, 1, img.get_pixel(3, 1).lerp(BLOCK_LIGHT, 0.6))
	var line := _block_outline(atlas_img, top)
	var filled := img.duplicate()
	for y in 12:
		for x in 12:
			if filled.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n := Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < 12 and n.y < 12 and filled.get_pixelv(n).a > 0.0:
					img.set_pixel(x, y, line)
					break
	_blocks[m] = img
	return img


## The outline of a block's picture: the mean colour of its top tile (at `top` in the atlas
## `atlas_img`), darker and a little more saturated, like the outlines of the items' ramps.
static func _block_outline(atlas_img: Image, top: Vector2i) -> Color:
	var sum := Color(0, 0, 0, 0)
	for y in _tile:
		for x in _tile:
			sum += atlas_img.get_pixelv(top + Vector2i(x, y))
	var mean := sum / float(_tile * _tile)
	return Color.from_hsv(mean.h, minf(1.0, mean.s * 1.25), mean.v * 0.4)


## The corner of tile `t` of the atlas.
static func _tile_at(t: int) -> Vector2i:
	return Vector2i((t % _tiles) * _tile, floori(t / float(_tiles)) * _tile)
