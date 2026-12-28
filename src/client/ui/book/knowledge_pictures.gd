extends "res://src/client/ui/book/knowledge_ids.gd"
## The knowledge book's part (KnowledgeBook) with the pictures: of an item, a creature, an article, a plant as it grows.

const Pictures := preload("res://src/shared/content/pictures.gd")
const CreaturePictures := preload("res://src/client/common/creature_pictures.gd")
const Mastery := preload("res://src/shared/game/craft/mastery.gd")
const UiAtlas := preload("res://src/client/common/ui_atlas.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
const CardMini := preload("res://src/client/common/card_mini.gd")
## (An animal group's strip shows its first animal, small.)
const GROUP_ICONS := {"beasts": "feed", "flyers": "feed", "swimmers": "feed", "trees": "filter_bushes",
	"bushes": "bush", "plants": "herb", "start": "flag", "body": "person", "skills": "star",
	"world": "sun"}
## The columns of the engine's own plants in the plants' texture (PixelTextures.build_plants)
## a card shows side by side, by kind (Plants.KINDS).
const BUILT_IN := {"tuft": [0, 1, 2], "flowers": [4, 5, 6], "ears": [8, 9], "reeds": [10, 11], "herbs": [12, 13],
	"tall_grass": [18, 19, 20], "moss": [22, 23], "mushrooms": [24, 25], "glow_mushrooms": [26, 27]}
## Those drawn as a mask (red the height along the blade), coloured from the ground in the game:
## a meadow's green here, from the foot to the tip.
const MASKED := ["tuft", "tall_grass"]
const GRASS_FOOT := Color(0.2, 0.36, 0.16)
const GRASS_TIP := Color(0.47, 0.64, 0.27)
const ROW_H := 30
## The picture of a row: an item's icon at twice its size.
const ICON := 24
## A recipe nearly known: its product drawn as a dark shape.
const SILHOUETTE := Color(0.12, 0.09, 0.07, 1.0)
## Where a thing is found: the kinds of records and the fields that give it (as the
## content graph's `gives` links of the world; animals come with their own tab).
const SOURCES := {"materials": ["item", "bonus", "finds", "mow", "mow_gives"],
	"trees": ["seed", "log", "twig", "fruit", "sap"], "bushes": ["fruit", "twig", "item"],
	"plants": ["gives", "finds", "root", "breaks_to"]}


## The picture of the page of `what` `id`, as large as a row's.
func page_picture(what: String, id: String) -> Texture2D:
	match what:
		"creature":
			return creature_picture(id, ICON)
		"plant":
			return plant_picture(id)
		"guide":
			return article_picture(id)
		"card":
			# As much of it as is there now, in its best grade; the card of a collection's thing (its id) in that of the largest had.
			if Cards.OF.has(id):
				var grade := Specimens.grade(id, int(_knows.records.get(id, 0)))
				return UiAtlas.add(CardMini.front(Cards.of_item(id).id, grade), "book_card:%s:%d" % [id, grade])
			var best := _cards().best(id)
			var parts := Cards.PARTS if best >= 0 else clampi(_cards().parts(id), 1, Cards.PARTS)
			return UiAtlas.add(CardMini.front(id, maxi(best, 0), parts), "book_card:%s:%d:%d" % [id, best, parts])
	return big_icon(card_of(what, id)[1])


## The picture of row `id` of tab `k`.
static func _picture_of(k: String, id: String) -> Texture2D:
	if CARD_OF[k] == "guide":
		return _boxed(article_picture(id))
	if k == "creatures":
		return creature_picture(id, ICON)
	if k == "plants":
		return plant_picture(id)
	return big_icon(_item_of(k, id))


## Picture `t` in the middle of a row's square (ICON): the articles' things and interface icons are of
## several sizes, and their names stand in one line.
static func _boxed(t: Texture2D) -> Texture2D:
	var at := t as AtlasTexture
	var room := Vector2(ICON, ICON) - t.get_size()
	if at == null or room.x < 0.0 or room.y < 0.0 or room == Vector2.ZERO:
		return t
	var key := "boxed:%d" % t.get_instance_id()
	if not _pictures.has(key):
		var box := AtlasTexture.new()
		box.atlas = at.atlas
		box.region = at.region
		box.margin = Rect2((room * 0.5).floor(), room)
		_pictures[key] = box
	return _pictures[key]


static func _kind_icon(k: String) -> Texture2D:
	var first := Items.of_category(k)
	return ItemIcons.of_item(first) if first != "" else UiStyle.icon("all")


## A row: the picture of item `item` (dark: `dim`) and `title`; a tap does `action`.
func _row(item: String, title: String, action: Callable, dim := false) -> Button:
	return _pic_row(big_icon(item), title, action, dim)


## A row: picture `pic` (dark: `dim`) and `title`; a tap does `action`.
func _pic_row(pic: Texture2D, title: String, action: Callable, dim := false) -> Button:
	var b := Kit.button(title, action, 0, ROW_H)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.icon = pic
	b.expand_icon = false
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if dim:
		for state in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			b.add_theme_color_override(state, SILHOUETTE)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(state, UiStyle.MUTED)
		b.tooltip_text = "[not_had_yet_see_card]"
	return b


## Item `id`'s icon at twice its size, kept.
static func big_icon(id: String) -> Texture2D:
	if not _big.has(id):
		var img: Image = ItemIcons.image_of(id)
		if img == null:
			return ItemIcons.of_item(id)
		img = img.duplicate()
		img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
		# Into the interface's atlas, so the rows' pictures draw in one call (UI-101).
		_big[id] = UiAtlas.add(img, "book_big:" + id)
	return _big[id]


## Animal `id`'s picture, the first frame of its side view cut to what is drawn, scaled by
## whole steps up to `most` pixels (down to it when larger), kept.
static func creature_picture(id: String, most: int) -> Texture2D:
	var key := "%s@%d" % [id, most]
	if _pictures.has(key):
		return _pictures[key]
	var spec: Dictionary = AiRules.SPECIES.get(id, {})
	var frame := CreaturePictures.portrait(spec)
	if frame == null:
		return UiStyle.icon(GROUP_ICONS[group_of("creatures", id)])
	var side := maxi(frame.get_width(), frame.get_height())
	if side <= most:
		var times := maxi(1, most / side)
		frame.resize(frame.get_width() * times, frame.get_height() * times, Image.INTERPOLATE_NEAREST)
	else:
		frame.resize(maxi(1, frame.get_width() * most / side), maxi(1, frame.get_height() * most / side),
			Image.INTERPOLATE_NEAREST)
	_pictures[key] = UiAtlas.add(frame, "book:" + key)
	return _pictures[key]


## Article `id`'s picture (a skill's row: SKILL_ROW, the skill's thing).
static func article_picture(id: String) -> Texture2D:
	if id.begins_with(SKILL_ROW):
		var sk: Dictionary = Skills.BY_ID.get(id.substr(SKILL_ROW.length()), {})
		return record_picture({"item": Mastery.sample(sk)} if Skills.is_hand(sk) else sk, "star")
	return record_picture(Content.find("guide", id))


## The picture `rec` (an article, a skill, a tip) names: its thing's icon, else its interface icon
## (`none` without one) or a picture of the body's state (ItemIcons.UI), at twice their size.
static func record_picture(rec: Dictionary, none := "") -> Texture2D:
	if Items.has(str(rec.get("item", ""))):
		return big_icon(rec.item)
	return ui_picture(str(rec.get("icon", none)))


## Interface icon or picture of the body's state `name` at twice its size, kept.
static func ui_picture(name: String) -> Texture2D:
	if name in ItemIcons.UI and not UiStyle.has_icon(name):
		var key_ui := "@ui:" + name
		if not _pictures.has(key_ui):
			var pic := Pictures.image_of(load(ItemIcons.ui_path(name)))
			pic.convert(Image.FORMAT_RGBA8)
			pic.resize(pic.get_width() * 2, pic.get_height() * 2, Image.INTERPOLATE_NEAREST)
			_pictures[key_ui] = UiAtlas.add(pic, "book:" + key_ui)
		return _pictures[key_ui]
	if not UiStyle.has_icon(name):
		name = "ask"
	var key := "@" + name
	if not _pictures.has(key):
		# An icon is a region of the interface's atlas: its own pixels (UiStyle.image_of).
		var img: Image = UiStyle.image_of(UiStyle.icon(name)).duplicate()
		img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
		_pictures[key] = UiAtlas.add(img, "book:" + key)
	return _pictures[key]


## Plant `id`'s picture: the icon of the first thing it gives (its seed, its bush to plant,
## what it is cut for), the strip's picture of its kind without one.
static func plant_picture(id: String) -> Texture2D:
	for item: String in plant_gives(id):
		return big_icon(item)
	return UiStyle.icon(GROUP_ICONS.get(plant_kind(id), "tree"))


## The picture on plant `id`'s card: a tree's or a bush's own (trees.yaml, bushes.yaml `book`,
## shot in the game, the user 2026-12-05), a herb's as the game draws it (plant_drawn), else
## its row's (plant_picture).
static func plant_head(id: String) -> Texture2D:
	var kind := plant_kind(id)
	if kind == "plants":
		var drawn := plant_drawn(id)
		return drawn if drawn != null else plant_picture(id)
	if kind != "trees" and kind != "bushes":
		return plant_picture(id)
	var key := "head:" + id
	if not _pictures.has(key):
		var rec := Content.find(kind, id)
		var img: Image = null
		if str(rec.get("book", "")) != "":
			img = Content.picture(Content.asset(rec, str(rec.book)))
		if img == null:
			return plant_picture(id)
		if img.is_compressed():
			img.decompress()
		_pictures[key] = UiAtlas.add(img, "book:" + key)
	return _pictures[key]


## Herb `id` as the game draws it, cut from the plants' texture (PixelTextures.build_plants):
## a mod's plant its fullest frame (a crop ripe, a sapling grown, clover in flower), the
## engine's a few of its looks side by side; null for none. Kept.
static func plant_drawn(id: String) -> Texture2D:
	var key := "drawn:" + id
	if not _pictures.has(key):
		var img := plant_image(id)
		if img == null:
			return null
		_pictures[key] = UiAtlas.add(img, "book:" + key)
	return _pictures[key]


## The picture of plant_drawn, null for none.
static func plant_image(id: String) -> Image:
	if _plant_atlas == null:
		_plant_atlas = PixelTextures.image_of(PixelTextures.build_plants())
	var kind := Plants.kind_of(id)
	var columns: Array = []
	if BUILT_IN.has(kind):
		for k: int in BUILT_IN[kind]:
			columns.append([k])
	for c: Dictionary in Plants.CUSTOM:
		if c.id != id:
			continue
		var across: int = c.get("across", 1)
		var best := -1
		var most := 0
		for f in int(c.frames):
			var first: int = PixelTextures.PLANTS + int(c.first) + f * across
			var n := _opaque(PixelTextures.plant_cut(_plant_atlas, first, across))
			if n >= most:
				best = f
				most = n
		var frame: Array = []
		for k in across:
			frame.append(PixelTextures.PLANTS + int(c.first) + best * across + k)
		columns.append(frame)
	if columns.is_empty():
		return null
	var w := 0
	for frame: Array in columns:
		w += frame.size() * PixelTextures.PLANT_W
	var img := Image.create_empty(w, PixelTextures.PLANT_H, false, Image.FORMAT_RGBA8)
	var x := 0
	for frame: Array in columns:
		for k: int in frame:
			img.blit_rect(_plant_atlas, Rect2i(PixelTextures.plant_at(k), Vector2i(PixelTextures.PLANT_W, PixelTextures.PLANT_H)),
				Vector2i(x, 0))
			x += PixelTextures.PLANT_W
	if kind in MASKED:
		for py in img.get_height():
			for px in img.get_width():
				var c := img.get_pixel(px, py)
				if c.a > 0.0:
					img.set_pixel(px, py, GRASS_FOOT.lerp(GRASS_TIP, c.r))
	var used := img.get_used_rect()
	return img.get_region(used) if used.size.x > 0 else null


## How many pixels of `img` are drawn.
static func _opaque(img: Image) -> int:
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				n += 1
	return n


## The things plant `id` gives (SOURCES of its kind of record), each once.
static func plant_gives(id: String) -> Array:
	var kind := plant_kind(id)
	var out := []
	if kind == "":
		return out
	var rec := Content.find(kind, id)
	for field: String in SOURCES[kind]:
		for item: String in Content.named(rec, field):
			if Items.has(item) and not item in out:
				out.append(item)
	return out
