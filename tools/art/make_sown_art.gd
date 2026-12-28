extends SceneTree
## Draws what the seeds of the wild plants grow into when sown (thread «Сделать, чтобы все
## растения давали семена», 2026-12-16): for each plant of SOWN its crop `sown_<plant>`, a
## sprite of four stages (PixelTextures.PLANT_W x PLANT_H px a column, `across` columns a
## stage as the wild plant's frame): a sprout of two leaves, a seedling, the wild plant's
## first frame made smaller (YOUNG of its size), the wild plant itself; and the voxel model
## of its seeds (grass/models/seeds.png in the colour of its icon's ramp). The seeds' icons
## are tools/art/icons/icon_nature_art.gd's (tools/art/make_icons.gd). The wild plant's picture is read
## from the plant texture the game builds (PixelTextures.build_plants: the engine's own
## kinds too), so run it after a wild plant's picture changes:
## godot --headless --path . --script res://tools/art/make_sown_art.gd -- [<plant> ...]
## The flowers also come in FLOWER_COLOURS, their yellow head recoloured.

const Plants := preload("res://src/shared/content/plants.gd")
const Content := preload("res://src/shared/content/content.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const IconArt := preload("res://tools/art/icons/icon_art.gd")
const HandArt := preload("res://tools/hand_art.gd")

const W := PixelTextures.PLANT_W
const H := PixelTextures.PLANT_H
## The wild plants whose seeds are sown: plant id (of the plants mod, or with its own mod) -> [its bundle, the
## ramp of its seeds' icon (IconArt.RAMPS), the column of the plant texture drawn for a
## plant of the engine's own kinds (-1 for a custom plant: its first frame), whether that
## column is a grass mask (alpha the blade, coloured MASK_GREEN here)].
const SOWN := {
	"clover": ["clover", "wheat", -1, false],
	"fern": ["fern", "clay", -1, false],
	"sedge": ["grass", "cord", -1, false],
	"tall_grass": ["grass", "straw", 18, true],
	"herbs": ["grass", "fibre", 13, false],
	"flowers": ["grass", "ochre", 5, false],
	"reeds": ["reeds", "linen", 10, false],
	"cattail": ["cattail", "wool", -1, false],
	"nettle": ["nettle", "fossil", -1, false],
	"thyme": ["herbal_tea", "roast", -1, false],
	"mint": ["herbal_tea", "tea", -1, false],
	"fireweed": ["herbal_tea", "white", -1, false],
	"evening_primrose": ["evening_primrose", "soil", -1, false],
	"woad": ["woad", "black", -1, false],
	"madder": ["madder", "coal", -1, false],
	"cranberry": ["cranberry", "red", -1, false],
	"sundew": ["sundew", "tar", -1, false],
	"mimosa": ["mimosa", "bark", -1, false],
	"cactus": ["cactus", "catfish", -1, false],
	"monstera": ["monstera", "perch", -1, false],
	"water_lily": ["water_lily", "kelp", -1, false],
	"mushrooms": ["mushrooms", "mushroom", 24, false],
	"glow_mushrooms": ["mushrooms", "glow", 26, false],
	"morel": ["mushrooms", "hide", -1, false],
	"puffball": ["puffball", "bone", -1, false],
	"honey_fungus": ["mushrooms", "nut", -1, false],
	"porcini": ["mushrooms", "roast", -1, false],
	"chanterelle": ["mushrooms", "orange", -1, false],
	"fly_agaric": ["mushrooms", "red", -1, false],
	"moss": ["moss", "moss", 22, false],
	# The plants over ore, in the bundles of their ores (a key with a mod: that mod's plant and bundle).
	"materials:copperwort": ["copper", "copper", -1, false],
	"materials:rustwort": ["iron", "iron", -1, false],
	"materials:tinwort": ["tin", "tin", -1, false],
	"materials:silverweed": ["silver", "silver", -1, false],
	"materials:goldbloom": ["gold", "gold", -1, false],
	"resources:cloudberry": ["snow", "cloudberry", -1, false],
}
## The sown flowers' other colours (backlog 2г item 32, crossed on the beds): colour -> [the head's base, light
## and dark (for the yellow flower's three), the ramp of its seeds (IconArt.RAMPS)]; each is the yellow
## sown_flowers recoloured, sown_flowers_<colour>, its seeds flowers_seeds_<colour>.
const FLOWER_COLOURS := {
	"white": [Color8(242, 242, 224), Color8(250, 250, 238), Color8(205, 205, 190), "white"],
	"red": [Color8(214, 56, 50), Color8(234, 92, 80), Color8(166, 38, 40), "red"],
	"pink": [Color8(234, 102, 127), Color8(238, 132, 153), Color8(199, 86, 108), "pink"],
	"orange": [Color8(238, 130, 40), Color8(246, 162, 80), Color8(196, 98, 30), "orange"],
	"violet": [Color8(158, 114, 219), Color8(177, 142, 226), Color8(134, 97, 186), "purple"],
	"blue": [Color8(70, 110, 220), Color8(104, 140, 236), Color8(50, 80, 176), "blue"],
}
## The yellow flower's head, base, light and dark (the wild yellow flower's, PixelTextures).
const FLOWER_YELLOW := [Color8(244, 204, 56), Color8(246, 214, 95), Color8(208, 173, 47)]
## The share of the wild plant's size its third stage is drawn at.
const YOUNG := 0.6
const MASK_GREEN := Color(0.34, 0.55, 0.24)
## The sprouts (the first two stages), letters L light, d dark leaf, set on the ground in
## the middle of the stage.
const SPROUTS := [["L.L", ".d.", ".d."], ["L...L", "dL.Ld", ".dLd.", "..d..", "..d.."]]


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	var atlas := PixelTextures.build_plants().get_image()
	atlas.convert(Image.FORMAT_RGBA8)
	for name: String in SOWN:
		if not only.is_empty() and not name in only:
			continue
		var row: Array = SOWN[name]
		var id := name if ":" in name else "plants:" + name
		var mod := id.get_slice(":", 0)
		var bare := id.get_slice(":", 1)
		var wild: Variant = _wild(atlas, id, row)
		if wild == null:
			print("no picture of %s" % id)
			continue
		var tint: bool = Plants.BY_ID.get(id, {}).get("tint", "") == "grass"
		var stages: Array[Image] = [_sprout(wild, 0, tint), _sprout(wild, 1, tint), _smaller(wild, YOUNG), wild]
		var sheet := Image.create_empty(wild.get_width() * stages.size(), H, false, Image.FORMAT_RGBA8)
		for k in stages.size():
			sheet.blit_rect(stages[k], Rect2i(0, 0, wild.get_width(), H), Vector2i(k * wild.get_width(), 0))
		_save(sheet, "res://content/%s/%s/sprites/plants/sown_%s.png" % [mod, row[0], bare])
		_save(_seed_model(IconArt.RAMPS[row[1]]), "res://content/%s/%s/models/%s_seeds.png" % [mod, row[0], bare])
		if name == "flowers":
			for colour: String in FLOWER_COLOURS:
				var c: Array = FLOWER_COLOURS[colour]
				_save(_recoloured(sheet, FLOWER_YELLOW, c.slice(0, 3)), "res://content/plants/grass/sprites/plants/sown_flowers_%s.png" % colour)
				_save(_seed_model(IconArt.RAMPS[c[3]]), "res://content/plants/grass/models/flowers_seeds_%s.png" % colour)
	quit()


## `img` with each colour of `from` put in the place of the same of `to` (8-bit match).
func _recoloured(img: Image, from: Array, to: Array) -> Image:
	var out := img.duplicate() as Image
	for y in out.get_height():
		for x in out.get_width():
			var p := out.get_pixel(x, y)
			for k in from.size():
				if p.a > 0.0 and p.to_rgba32() | 0xff == (from[k] as Color).to_rgba32() | 0xff:
					out.set_pixel(x, y, Color(to[k].r, to[k].g, to[k].b, p.a))
	return out


## The first frame of wild plant `id` (row of SOWN) out of the plant texture `atlas`, null
## for none.
func _wild(atlas: Image, id: String, row: Array) -> Variant:
	var column: int = row[2]
	if column >= 0:
		var img := PixelTextures.plant_cut(atlas, column)
		return _coloured(img) if row[3] else img
	var c: Dictionary = Plants.custom(id)
	if c.is_empty():
		return null
	return PixelTextures.plant_cut(atlas, PixelTextures.PLANTS + int(c.first), int(c.get("across", 1)))


## A grass mask (alpha the blade, red the height along it) in MASK_GREEN, lighter to the tip.
func _coloured(mask: Image) -> Image:
	var out := Image.create_empty(mask.get_width(), H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in mask.get_width():
			var p := mask.get_pixel(x, y)
			if p.a > 0.0:
				var k := 0.7 + 0.5 * p.r
				out.set_pixel(x, y, Color(MASK_GREEN.r * k, MASK_GREEN.g * k, MASK_GREEN.b * k))
	return out


## Sprout `stage` (SPROUTS) as wide as `wild`, in the greens of its leaves (grey for a plant
## tinted by the grass, `tint`).
func _sprout(wild: Image, stage: int, tint: bool) -> Image:
	var greens := _greens(wild)
	var light: Color = Color(0.6, 0.6, 0.6) if tint else greens[0]
	var dark: Color = Color(0.46, 0.46, 0.46) if tint else greens[1]
	var out := Image.create_empty(wild.get_width(), H, false, Image.FORMAT_RGBA8)
	var rows: Array = SPROUTS[stage]
	var left: int = wild.get_width() / 2 - 1 - rows[0].length() / 2 + 1
	for i in rows.size():
		var line: String = rows[i]
		for j in line.length():
			if line[j] != ".":
				out.set_pixel(left + j, H - rows.size() + i, light if line[j] == "L" else dark)
	return out


## The lightest and the darkest of the three most common greens of `img` (a leaf green
## when it has none).
func _greens(img: Image) -> Array:
	var counts := {}
	for y in H:
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.0 and p.g > p.r and p.g > p.b:
				counts[p] = counts.get(p, 0) + 1
	if counts.is_empty():
		return [Color8(70, 120, 50), Color8(50, 90, 40)]
	var top: Array = counts.keys()
	top.sort_custom(func(a: Color, b: Color) -> bool: return counts[a] > counts[b])
	top = top.slice(0, 3)
	var light: Color = top[0]
	var dark: Color = top[0]
	for c: Color in top:
		if c.get_luminance() > light.get_luminance():
			light = c
		if c.get_luminance() < dark.get_luminance():
			dark = c
	return [light, dark]


## `img`'s picture made `share` of its size (nearest texel), standing on the ground in the
## middle of the frame.
func _smaller(img: Image, share: float) -> Image:
	var box := img.get_used_rect()
	var out := Image.create_empty(img.get_width(), H, false, Image.FORMAT_RGBA8)
	if box.size == Vector2i.ZERO:
		return out
	var part := img.get_region(box)
	var w := maxi(1, roundi(box.size.x * share))
	var h := maxi(1, roundi(box.size.y * share))
	part.resize(w, h, Image.INTERPOLATE_NEAREST)
	var x := (img.get_width() - w) / 2 + (box.position.x + box.end.x - img.get_width()) / 4
	out.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(clampi(x, 0, img.get_width() - w), H - h))
	return out


## The grass bundle's seeds model in the colours of `ramp` (as tools/art/make_plant_art.py's
## `seeds`: from 0.55 of its body to its body by the model's light).
func _seed_model(ramp: Array) -> Image:
	var src := Image.load_from_file(ProjectSettings.globalize_path("res://content/plants/grass/models/seeds.png"))
	src.convert(Image.FORMAT_RGBA8)
	var body := Color(ramp[3])
	var out := Image.create_empty(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	for y in src.get_height():
		for x in src.get_width():
			var p := src.get_pixel(x, y)
			if p.a > 0.0:
				var k := (p.r * 3.0 + p.g * 6.0 + p.b) / 10.0
				var c := (body * 0.55).lerp(body, k)
				out.set_pixel(x, y, Color(c.r, c.g, c.b, p.a))
	return out


func _save(img: Image, path: String) -> void:
	if HandArt.kept(path):
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var err := img.save_png(ProjectSettings.globalize_path(path))
	print("%s %s" % ["wrote" if err == OK else "FAILED", path])
