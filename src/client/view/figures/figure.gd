extends RefCounted
## Puts together the sheet the player is drawn with from the pictures of the core mod
## (content/core/sprites/player.yaml says how they are laid out): the bare figure, in
## layers, with the hands moving through every animation and a picture marking where
## each hand is in each frame and the way what it holds points, and the sheet of each
## tool held, whose frames are put at the hand, under the body where that hand is
## behind it. A thing without a sheet (a block, food, seeds) is its icon made small
## and turned the way the hand holds it. The figure is drawn for the right hand in use;
## with the left one in use each direction is the opposite one with the hands swapped,
## mirrored, so neither the figure nor a thing is drawn twice. The sheet is built a
## part of a row at a time (step), so taking another thing in hand never takes a frame
## of its own.
##
## `look` lists the layers drawn, bottom up: names of player.yaml `layers`, or the
## paths of the pictures of clothes worn (see dressed). `held` is {"left": thing, "right": thing, "active":
## "left" or "right"}, a thing being {} for an empty hand, {"sprite": the path of its
## sheet, "anim": the work it is used with} or {"icon": the name it is kept by,
## "picture": its Image (null: a lump), "anim"}, `"light": true` for one that
## gives light (its flame burns at its brightest pixel, SpriteSheet.spots) and `"until": n`
## for one thrown: from frame n of its work on the hand is empty (Player.throw).

const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const Yaml := preload("res://src/shared/content/yaml.gd")
const Items := preload("res://src/shared/content/items.gd")
const Content := preload("res://src/shared/content/content.gd")
const Looks := preload("res://src/shared/content/looks.gd")

## The player's pictures (core's sprites/, wherever the mods are read from: Content.ROOT).
static var SPRITES: String = Content.ROOT + "/core/sprites"
## What a hand shows of a thing with neither a sheet nor an icon.
static var LUMP: String = SPRITES + "/held/lump.png"
## Colours marking the hands in the hands picture (see player.yaml), the darker ones
## behind the body.
const MARKS := {"right": Color(1, 0, 0), "left": Color(0, 0, 1)}
## Frames put together in one step.
const PART := 10
## How many colours a look may swap (shaders/looks.gdshaderinc SWAPS_MAX).
const SWAPS_MAX := 12

static var _data := {}
## What is kept of the layers' pictures, by name: the cells cut out of each (_cell), [the part of the cell drawn in, its
## pixels squeezed], [] where nothing is drawn. Whole a picture takes 4 MB, its cells 15 KB, and those of every look shown stay: the player's own
## nine, the others' clothes, all that was tried on before the mirror (245 pictures took a gigabyte, 2026-12-23).
static var _layers := {}
## The hands' places (see anchors), by form.
static var _anchors := {}
static var _held := {}
static var _icons := {}
## The brightest pixel of each frame of a sheet held, by "path|column|row|flipped"
## (see _brightest).
static var _bright := {}
## The head of the arrow in each frame of a bow's sheet (_head_of), by "path|column|row".
static var _heads := {}

var target: SpriteSheet
var look: Array
var held: Dictionary
## Whether the picture of the sheet is kept once it is built (`image`), for whoever reads
## its pixels (FigurePreview's shadow); the sheet's texture alone is kept otherwise.
var keep_image := false
## Whether the picture built goes into the sheet's texture (SpriteSheet.show); without it only `image` is kept, for one
## that draws it into a texture of its own (FigurePreview._show_image).
var shows := true
## Whether the columns of the deaths are made (player.yaml `falls`): only the player's own
## figure lies dead (others' are gone at death).
var falls := true
## Whether the dances' columns are made (player.yaml `dance_*`): only while the figure dances.
var dances := false
## How many of the sheet's columns are made, from column `first` on, 0 for all: a picture that shows the standing
## frames alone (FigurePreview, `idle`'s columns) asks for those, a throw (Player.throw) for those of its work, a
## sheet as narrow and a small part of the work (no sleeper, no falls). Set before the first step.
var only := 0
var first := 0
var image: Image
## The body's form the look is drawn in (form_of).
var _form: String
## What _compose has drawn in of its strip: the figure fills half the frame's height, the rest needs no outline.
var _drawn: Rect2i
var _img: Image
## The next part to put together, PART frames of a row; -1 before the pictures (_read)
## and the sheets of the things are loaded.
var _part := -1
## The pictures whole, by the layer's name, of the layers with cells not cut out yet (_cell).
var _wholes := {}
## By hand as the figure is drawn (the right one in use): what it holds, and its sheet
## or its icon turned each way (icon_turns).
var _things := {}
var _sheets := {}
var _turns := {}
## Where the lights held burn in the frames of the row being put together, by column:
## an array of pixels, one a hand.
var _row_spots := {}
## Where the tip of a rod held is in the frames of the row being put together, by column.
var _row_tips := {}
## Where the reel of a kite in the hand in use is in them, by column (SpriteSheet.grips).
var _row_grips := {}
## The pixel of each frame of a rod held farthest from the hand, by "path|column|row|flipped".
static var _far := {}
## The middle of each frame of a kite's reel held, by the same.
static var _middle := {}


func _init(worn: Array, hands: Dictionary) -> void:
	look = worn
	held = hands
	_form = form_of(worn)
	target = SpriteSheet.new(data())


## The sheet built at once; `with_falls`: with the deaths' columns (see falls).
static func sheet(worn: Array, hands := {}, with_falls := false) -> SpriteSheet:
	var f = load("res://src/client/view/figures/figure.gd").new(worn, hands)
	f.falls = with_falls
	while not f.step():
		pass
	return f.target


## The picture of the standing figure in look `worn`, empty-handed, turned `dir`: its one frame, without the sheet.
static func standing(worn: Array, dir: String) -> Image:
	var f = load("res://src/client/view/figures/figure.gd").new(worn, {})
	f._things = {"left": {}, "right": {}}
	var size: Vector2i = f.target.frame_size
	var out: Image = f._compose(f.target.directions.find(dir), 0, 1)
	if f.target.outline and f._drawn.has_area():
		SpriteSheet.outline_rect(out, f._drawn.grow(1).intersection(Rect2i(Vector2i.ZERO, size)), f.target.outline_colour)
	return out


## Forgets the pictures read and what was worked out of them: the mods' files are others
## now (a server's, ServerLink.use_mods), the next figure reads them anew.
static func forget() -> void:
	_data = {}
	_layers = {}
	_anchors = {}
	_held = {}
	_icons = {}
	_bright = {}
	_far = {}
	_middle = {}


## The layout of the sheets (player.yaml).
static func data() -> Dictionary:
	if _data.is_empty():
		_data = Yaml.new().parse(Content.text(SPRITES + "/player.yaml"), "player.yaml")
	return _data


## The picture of layer `name` of the figure, read from its file: a picture of player/
## (`hair/<style>` in its folder; `forms/<form>/<layer>` a layer of a form, see in_form),
## or the path of one (clothes worn, see dressed).
static func layer(name: String) -> Image:
	var path := name if name.ends_with(".png") else "%s/player/%s.png" % [SPRITES, name]
	if name.begins_with("forms/"):
		var parts := name.split("/")
		path = _form_path("%s/player/" % SPRITES, parts[2], parts[1], ".png")
	return _picture(path)


## Reads what the sheet needs and is not there yet, a thing a call: the picture of a layer it takes cells of that are
## not cut out, or the marks of the hands. False when nothing is missing.
func _read() -> bool:
	var names := look.map(func(name: String) -> String: return name.trim_prefix(AFTER_FISTS))
	for key: String in ["oar_back", "oar", "fists"]:
		if data().get(key, "") != "":
			names.append(in_form(data()[key], _form))
	for name: String in names:
		if not _wholes.has(name) and not _is_cut(name):
			_wholes[name] = layer(name)
			return true
	if not _anchors.has(_form):
		anchors(_form)
		return true
	return false


## The columns a living figure needs: the last ones, in this order those of the dances (`dance_*`), of an instrument played
## (`play_*`) and of the deaths (`falls`), are a third of the sheet, and made only for one dancing (`dances`), with an
## instrument in the hand and for one dead.
func _columns_wanted() -> int:
	var out := target.columns
	for col: Variant in data().get("falls", {}):
		out = mini(out, int(col))
	if not held.values().any(func(thing: Variant) -> bool: return thing is Dictionary and thing.get("plays", false)):
		out = mini(out, _first_of("play_"))
		if not dances:
			out = mini(out, _first_of("dance_"))
	return out


## The first column of the animations named `kind`..., but for those of others they show (the standing one).
func _first_of(kind: String) -> int:
	var out := target.columns
	for anim: String in target.animations:
		if anim.begins_with(kind):
			for col: int in target.animations[anim].frames:
				if col > 0:
					out = mini(out, col)
	return out


## Whether all the cells of layer `name` the sheet takes are cut out.
func _is_cut(name: String) -> bool:
	var cells: Dictionary = _layers.get(name, {})
	for part in range(target.first / PART, (target.first + target.columns - 1) / PART + 1):
		for row in target.directions.size():
			if not cells.has(Vector2i(part, row)):
				return false
	return true


## Cell `at` of layer `name` (which PART frames of a row, and the row): [the part of it drawn in, its picture], [] where
## nothing is. It is cut out of the picture the first time a sheet takes it.
func _cell(name: String, at: Vector2i) -> Array:
	var size := Vector2i(target.frame_size.x * PART, target.frame_size.y)
	var cells: Dictionary = _layers.get_or_add(name, {})
	if not cells.has(at):
		if not _wholes.has(name):
			_wholes[name] = layer(name)
		var img: Image = _wholes[name].get_region(Rect2i(at * size, size))
		var used := img.get_used_rect()
		cells[at] = [used, img.get_region(used).get_data().compress(FileAccess.COMPRESSION_ZSTD)] if used.has_area() else []
	if cells[at].is_empty():
		return []
	var part: Rect2i = cells[at][0]
	var pixels: PackedByteArray = cells[at][1]
	return [part, Image.create_from_data(part.size.x, part.size.y, false, Image.FORMAT_RGBA8,
			pixels.decompress(part.get_area() * 4, FileAccess.COMPRESSION_ZSTD))]


## Draws columns c0..c1 (not included) of row `src` of layer `name` over `strip`, which begins with column c0.
func _put_layer(strip: Image, name: String, src: int, c0: int, c1: int) -> void:
	var size := target.frame_size
	for part in range(c0 / PART, (c1 - 1) / PART + 1):
		var cell := _cell(name, Vector2i(part, src))
		if cell.is_empty():
			continue
		var from := maxi(c0, part * PART)
		var to := mini(c1, (part + 1) * PART)
		var used: Rect2i = cell[0]
		var taken := used.intersection(Rect2i((from - part * PART) * size.x, 0, (to - from) * size.x, size.y))
		if not taken.has_area():
			continue
		var on := taken.position + Vector2i((part * PART - c0) * size.x, 0)
		strip.blend_rect(cell[1], Rect2i(taken.position - used.position, taken.size), on)
		_drew(Rect2i(on, taken.size))


## Counts `r` of the strip in (_drawn).
func _drew(r: Rect2i) -> void:
	_drawn = _drawn.merge(r) if _drawn.has_area() else r


## The body's form of `looks` (Looks: its build), "" for the plain one the layers of player/
## are drawn in.
static func form_for(looks: Dictionary) -> String:
	if looks.is_empty():
		return ""
	var out: String = Looks.clean(looks).build
	return "" if out == PLAIN else out


## The form of the plain layers (player/<layer>.png).
const PLAIN := "normal"


## The name of layer `name` (player.yaml `layers`, `fists`, `hands`) drawn in form
## `form` (form_for; "": the plain one).
static func in_form(name: String, form: String) -> String:
	return name if form == "" else "forms/%s/%s" % [form, name]


## The form a look (dressed) is drawn in: that of its layers in forms/, else "".
static func form_of(worn: Array) -> String:
	for name: String in worn:
		if name.begins_with("forms/"):
			return name.get_slice("/", 1)
	return ""


## The picture of `name` in form `form` (a build): <dir>forms/<form>/<name>, else the plain
## <dir><name>. `ext` ends each; clothes keep theirs as <dir><name>/<form>.
static func _form_path(dir: String, name: String, form: String, ext: String, worn := false) -> String:
	var path := "%s%s/%s%s" % [dir, name, form, ext] if worn else "%sforms/%s/%s%s" % [dir, form, name, ext]
	return path if Content.exists(path) else dir + name + ext


## Where clothes go among the naked layers (player.yaml `naked`): the legs, feet, body
## and neck under the last of them (the hair), the head and its ornament over it; the
## wrists over the fists too (AFTER_FISTS).
const UNDER := ["legs", "feet", "body", "neck"]
const OVER := ["head", "ornament"]
const LAST := ["wrists"]
## The mark of a layer of a look drawn over the fists (a bracelet on a hand in front).
const AFTER_FISTS := "+"
## What the second picture of a thing with sleeves is called after its look (`<look>_sleeves.png`): the sleeves of the arms
## in front, over the fists.
const SLEEVES := "_sleeves"
## A quiver on the back has a picture seen past the body (its `<look>_behind.png`, under all), its strap over the clothes
## and what is seen of it over the back; the feathers of the arrows in it (`shots` of Inventory.gear_shown: the look of
## the arrow itself) have the first and the last.
const BEHIND := "_behind"
const STRAP := "_strap"
## A cloak with a hood has a picture of it (`<look>_hood.png`), up over the head while no hat is worn.
const HOOD := "_hood"


## The `look` of the item whose picture `picture` (without its ending) is one of.
static func look_of(picture: String) -> String:
	return picture.trim_suffix(SLEEVES).trim_suffix(BEHIND).trim_suffix(STRAP).trim_suffix(HOOD)


## The look of a figure wearing `gear` (Inventory.gear): the naked layers with the
## clothes between them, each its item's `look` (sprites/worn/<look>.png of its
## bundle); a thing without a look (a bag) shows nothing on the figure; `gear.shots` the arrows of a quiver. With `looks`
## (Looks, {} for none picked: the plain layers) the hair slot (the last naked layer)
## shows its style (player/hair/<style>.png, none for bald), under it the eyes another
## way apart (`eye_gap`) and of another shape (player/eyes/<id>.png), what is on the
## face's skin (player/face/<id>.png), the mouth and the beard, over it the brows and
## what is worn on the face (`on_face`, player/face/<id>.png); the colours are the
## shader's (paint).
static func dressed(gear: Dictionary, looks := {}) -> Array:
	var naked: Array = data().get("naked", ["body", "hair"])
	var f := form_for(looks)
	var slung: Array = ["quiver", "shots"].map(func(on: String) -> String: return str(gear.get(on, "")))
	var hood: Array = _worn_layer(str(gear.get("body", "")), f, HOOD) if str(gear.get("head", "")) == "" else []
	var out: Array = _worn_layer(slung[0], f, BEHIND) + _worn_layer(slung[1], f, BEHIND)
	out += naked.slice(0, naked.size() - 1).map(func(n: String) -> String: return in_form(n, f))
	for on in UNDER:
		out += _worn_layer(str(gear.get(on, "")), f)
	out += _worn_layer(slung[0], f, STRAP)
	if looks.is_empty():
		out.append(naked[-1])
	else:
		var look := Looks.clean(looks)
		out += _look_layer("eyes/" + look.eye_gap)
		for name: String in ["eyes/" + look.eye_shape, "face/" + look.face, "mouth/" + look.mouth, "beard/" + look.beard,
				"hair/" + _hair_under(str(gear.get("head" if hood.is_empty() else "body", "")), look.hair), "brows/" + look.brows, "face/" + look.on_face]:
			# What lies at the eyes is drawn anew for eyes another way apart.
			var other := _look_layer("%s_%s" % [name, look.eye_gap]) if not name.ends_with("/") else []
			out += other if not other.is_empty() else _look_layer(name)
	out += hood
	for on in OVER:
		out += _worn_layer(str(gear.get(on, "")), f)
	out += _worn_layer(slung[0], f) + _worn_layer(slung[1], f)
	out += _worn_layer(str(gear.get("body", "")), f, SLEEVES).map(func(p: String) -> String: return AFTER_FISTS + p)
	for on in LAST:
		out += _worn_layer(str(gear.get(on, "")), f).map(func(p: String) -> String: return AFTER_FISTS + p)
	return out


## The style drawn of hair `hair` under hat `id` ("" for none): one that would stand out of it gives way to a flatter one
## (player.yaml `hair_in_hat`), but under a hat it shows with (`open_hats`).
static func _hair_under(id: String, hair: String) -> String:
	var hat := str(Items.get_item(id).get("look", "")) if id != "" else ""
	if hat == "" or hat in Looks.data().get("open_hats", []):
		return hair
	return str(Looks.data().get("hair_in_hat", {}).get(hair, hair))


## [`name`] when the layer has a picture (player/<name>.png), else [].
static func _look_layer(name: String) -> Array:
	return [name] if not name.ends_with("/") and Content.exists("%s/player/%s.png" % [SPRITES, name]) else []


## The colours swapped to show `looks` (Looks, {} for none): [from, to], both
## PackedVector3Array of whole sRGB 0..255. The pictures are drawn in the default look's
## colours (player.yaml `looks`): the skin's three, the hair's three, the iris, and what
## the face's options make of them (MADE).
static func swaps(looks: Dictionary) -> Array:
	var from := PackedVector3Array()
	var to := PackedVector3Array()
	if looks.is_empty():
		return [from, to]
	var was := _colours(Looks.default_look())
	var now := _colours(Looks.clean(looks))
	for i in mini(was.size(), now.size()):
		if was[i] != now[i] and not from.has(was[i]):
			from.append(was[i])
			to.append(now[i])
	return [from, to]


## The face's colours made of the skin's and the hair's (player_art.gd INK O F P X):
## [which of the look's colours, a colour mixed in (null: another of the look's), how much].
const MADE := [
	# Stubble: the skin's shade with the hair's dark.
	["skin1", "hair2", 0.45],
	# A freckle: the deep shade, browner.
	["skin2", Color8(120, 60, 30), 0.35],
	# Blush: the light skin, redder.
	["skin0", Color8(232, 96, 112), 0.55],
	# A scar: the light skin, pinker.
	["skin0", Color8(236, 150, 150), 0.5],
]


## The colours a look is drawn in, as whole sRGB 0..255 in this order: the skin's light,
## shade and deep shade, the hair's light, middle and dark, the iris, then MADE.
static func _colours(look: Dictionary) -> PackedVector3Array:
	var d := Looks.data()
	var named := {}
	var skin: Array = d.get("skin", [])[look.skin] if look.skin < Looks.count("skin") else []
	var hair: Dictionary = d.get("hair_colour", [])[look.hair_colour] if look.hair_colour < Looks.count("hair_colour") else {}
	# A tanned skin (Looks `tan`, LooksLife): its colours times the step's (player.yaml life `tan`).
	var tans: Variant = Looks.life().get("tan")
	var step: int = int(look.get(Looks.TAN, 0))
	var tan: Array = tans[step - 1] if tans is Array and step > 0 and step <= tans.size() and tans[step - 1] is Array else []
	for i in 3:
		named["skin%d" % i] = Color.html(str(skin[i])) if i < skin.size() else Color.BLACK
		if tan.size() == 3:
			var c: Color = named["skin%d" % i]
			named["skin%d" % i] = Color(c.r * float(tan[0]), c.g * float(tan[1]), c.b * float(tan[2]))
		var tones: Array = hair.get("colours", [])
		named["hair%d" % i] = Color.html(str(tones[i])) if i < tones.size() else Color.BLACK
	var eye: Dictionary = d.get("eyes", [])[look.eyes] if look.eyes < Looks.count("eyes") else {}
	named["iris"] = Color.html(str(eye.get("colour", "000000")))
	var out := PackedVector3Array()
	for k in ["skin0", "skin1", "skin2", "hair0", "hair1", "hair2", "iris"]:
		out.append(_whole(named[k]))
	for m: Array in MADE:
		var a: Vector3 = _whole(named[m[0]])
		var b: Vector3 = _whole(named[m[1]] if m[1] is String else m[1])
		out.append((a * (1.0 - m[2]) + b * m[2]).round())
	return out


static func _whole(c: Color) -> Vector3:
	return Vector3(c.r8, c.g8, c.b8)


## How many times a figure's colours were set (paint).
static var _painted := 0


## The body slots whose clothes can be dyed, in the order of their key colours (dye_key).
const DYE_SLOTS := ["head", "body", "legs", "feet", "neck", "wrists", "ornament"]


## The key colour the picture of a thing that can be dyed, worn in slot `on`, is drawn in
## for shade `shade` of its cloth (0 light, 1 middle, 2 dark; Items.cloth): the shader
## shows the dye's shade there, or the cloth's own (shaders/looks.gdshaderinc).
static func dye_key(on: String, shade: int) -> Color:
	return Color8(254, DYE_SLOTS.find(on) * 3 + shade, 1)


## What each key colour (dye_key) shows on a figure wearing `gear` (Inventory.gear) dyed
## `dyes` (Inventory.gear_dye): the shades of the dye of a thing dyed, else the colours of
## its cloth, as whole sRGB 0..255, DYE_SLOTS times three.
static func dye_colours(gear: Dictionary, dyes := {}) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(DYE_SLOTS.size() * 3)
	for i in DYE_SLOTS.size():
		var on: String = DYE_SLOTS[i]
		var id := str(gear.get(on, ""))
		var shades := Items.dye_shades(str(dyes.get(on, "")))
		var tones: Array = shades if shades.size() == 3 and Items.dyeable(id) else Items.cloth(id)
		for j in tones.size():
			out[i * 3 + j] = _whole(tones[j])
	return out


## Sets the colours of `looks` (swaps) on a figure's material (shaders/looks.gdshaderinc),
## and those of the clothes of `gear` dyed `dyes` (dye_colours).
static func paint(material: ShaderMaterial, looks: Dictionary, gear := {}, dyes := {}) -> void:
	# A mark of each painting, so a copy (a figure's mirror, WaterEffects) knows to take it
	# again without comparing the colours every frame.
	_painted += 1
	material.set_meta("painted", _painted)
	material.set_shader_parameter("dye_to", dye_colours(gear, dyes))
	var s := swaps(looks)
	var n: int = mini(s[0].size(), SWAPS_MAX)
	var from: PackedVector3Array = s[0].slice(0, n)
	var to: PackedVector3Array = s[1].slice(0, n)
	# The uniform arrays are SWAPS_MAX long whatever is used of them.
	from.resize(SWAPS_MAX)
	to.resize(SWAPS_MAX)
	material.set_shader_parameter("swap_count", n)
	material.set_shader_parameter("swap_from", from)
	material.set_shader_parameter("swap_to", to)


## The picture of worn thing `id` in body `form`, [] when it shows nothing: `part` SLEEVES its sleeves' one.
static func _worn_layer(id: String, form := "", part := "") -> Array:
	var item := Items.get_item(id) if id != "" else {}
	if item.get("look", "") == "":
		return []
	var path := Content.asset(item, "sprites/worn/%s%s.png" % [item.look, part])
	if form != "":
		path = _form_path(path.get_base_dir() + "/", item.look + part, form, ".png", true)
	return [path] if Content.exists(path) else []


## Where the hands are, by row and column of the sheet: {"right": hand, "left": hand},
## a hand being {"at": its pixel in the frame, "front": over the body or not, "angle":
## the way what it holds points, 0 up and clockwise by eighths, -1 as carried}, or {}
## where it holds the same thing as the other one (or is not marked).
static func anchors(form := "") -> Array:
	if not _anchors.has(form):
		var all := []
		var s := SpriteSheet.new(data())
		var marks := layer(in_form(data().hands, form))
		for row in s.directions.size():
			var cols := []
			for col in s.columns:
				if (col + 1) * s.frame_size.x > marks.get_width():
					# A frame the hands picture does not reach holds nothing.
					cols.append({"right": {}, "left": {}})
					continue
				var frame := marks.get_region(Rect2i(Vector2i(col, row) * s.frame_size, s.frame_size))
				var both := {"right": {}, "left": {}}
				var used := frame.get_used_rect()
				for y in range(used.position.y, used.end.y):
					for x in range(used.position.x, used.end.x):
						var c := frame.get_pixel(x, y)
						if c.a < 0.5:
							continue
						var hand := "right" if c.r > c.b else "left"
						var angle := roundi(c.g * 8.0) - 1 if c.g > 0.06 else -1
						both[hand] = {"at": Vector2i(x, y), "front": maxf(c.r, c.b) > 0.75, "angle": angle}
				cols.append(both)
			all.append(cols)
		_anchors[form] = all
	return _anchors[form]


## The sheet of a tool held: its picture at `path`.
static func held_sheet(path: String) -> Image:
	if not _held.has(path):
		_held[path] = _picture(path if Content.exists(path) else LUMP)
	return _held[path]


## Icon `picture` of a thing kept as `key`, made small for a hand (player.yaml `held`
## `icon`: the size it is cut down to) and turned each of the eight ways (0 up, as
## carried, then clockwise by eighths).
static func icon_turns(key: String, picture: Image) -> Array:
	if not _icons.has(key):
		var small: Image = _small(picture) if picture != null else _picture(LUMP)
		var turns := []
		for a in 8:
			turns.append(_turned(small, a))
		_icons[key] = turns
	return _icons[key]


## A picture cut down to at most player.yaml `held` `icon` pixels a side: each block
## of pixels becomes one, of their mean colour, where at least half of them are drawn.
static func _small(picture: Image) -> Image:
	var src := picture.duplicate() as Image
	if src.get_format() != Image.FORMAT_RGBA8:
		src.convert(Image.FORMAT_RGBA8)
	var used := src.get_used_rect()
	if not used.has_area():
		return _picture(LUMP)
	src = src.get_region(used)
	var most: int = data().held.icon
	var step := maxi(1, ceili(maxf(src.get_width(), src.get_height()) / float(most)))
	var size := Vector2i(ceili(src.get_width() / float(step)), ceili(src.get_height() / float(step)))
	var out := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for y in size.y:
		for x in size.x:
			var sum := Color(0, 0, 0, 0)
			var drawn := 0
			var all := 0
			for dy in step:
				for dx in step:
					var p := Vector2i(x * step + dx, y * step + dy)
					if p.x >= src.get_width() or p.y >= src.get_height():
						continue
					all += 1
					var c := src.get_pixelv(p)
					if c.a >= 0.5:
						sum += c
						drawn += 1
			if drawn > 0 and drawn * 2 >= all:
				var c := sum / drawn
				c.a = 1.0
				out.set_pixel(x, y, c)
	return out


## A picture turned by `a` eighths clockwise around its middle, pixel by pixel.
static func _turned(img: Image, a: int) -> Image:
	if a == 0:
		return img
	var w := img.get_width()
	var h := img.get_height()
	var side := ceili(Vector2(w, h).length()) | 1
	var out := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	var turn := -a * PI / 4.0
	var mid := Vector2(side - 1, side - 1) / 2.0
	var from := Vector2(w - 1, h - 1) / 2.0
	for y in side:
		for x in side:
			var p := (Vector2(x, y) - mid).rotated(turn) + from
			var q := Vector2i(roundi(p.x), roundi(p.y))
			if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h:
				out.set_pixel(x, y, img.get_pixelv(q))
	return out


## The frame of work `kind` (player.yaml `works`) drawn in column `col` of the sheet, -1 for none. Two works may
## share their columns (`slash` and `throw`).
static func work_frame(kind: String, col: int) -> int:
	var work: Dictionary = data().works.get(kind, {})
	return -1 if work.is_empty() else (work.columns as Array).find(col)


## The columns of the figure behind a raised shield (`guard`, `guard_walk`).
static func guard_columns() -> Array:
	return data().animations.guard.frames + data().animations.guard_walk.frames


## Whether `thing` held (Hands.look) is a shield, drawn over the fist and raised by the hand not at work.
static func shields_of(thing: Dictionary) -> bool:
	return thing.get("guards", false)


## Where the hand in use is in frame `i` of work `kind` of a figure in look `worn` holding `hands`, facing
## `dir`: its pixel in the frame, the frame's middle where none is marked. With the left hand in use it is the
## opposite direction's mirrored, as the frame is (_put_row).
static func hand_in(worn: Array, hands: Dictionary, dir: String, kind: String, i: int) -> Vector2i:
	var d := data()
	var size := Vector2i(d.frame[0], d.frame[1])
	var left: bool = hands.get("active", "right") == "left"
	var row := maxi(0, d.directions.find(opposite(dir) if left else dir))
	var mark: Dictionary = anchors(form_of(worn))[row][int(d.works[kind].columns[i])].right
	if mark.is_empty():
		return size / 2
	return Vector2i(size.x - 1 - mark.at.x, mark.at.y) if left else mark.at


## The direction mirrored east to west.
static func opposite(dir: String) -> String:
	return dir.replace("e", "_").replace("w", "e").replace("_", "w")


## The picture at `path`, one of nothing where there is none (a mod's or a server's record names it all the same).
static func _picture(path: String) -> Image:
	var img: Image = Content.picture(path)
	if img == null:
		return Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


## Does a little of the building: first the pictures not read yet, one a step, then the
## sheets of the things held, then a part of a row of the sheet. True when the sheet is done.
func step() -> bool:
	if _part < 0:
		if only > 0 and only < target.columns:
			target.columns = only
			target.first = first
		elif not falls:
			target.columns = _columns_wanted()
		var swap: bool = held.get("active", "right") == "left"
		for hand in ["left", "right"]:
			_things[hand] = held.get(_other(hand) if swap else hand, {})
		if _read():
			return false
		for hand in ["left", "right"]:
			var thing: Dictionary = _things[hand]
			if thing.has("sprite"):
				_sheets[hand] = held_sheet(thing.sprite)
			elif thing.has("icon"):
				_turns[hand] = icon_turns(thing.icon, thing.get("picture"))
		_img = Image.create_empty(target.image_size().x, target.image_size().y, false, Image.FORMAT_RGBA8)
		_part = 0
		return false
	var parts := ceili(target.columns / float(PART))
	var c0 := target.first + (_part % parts) * PART
	if _part < parts * target.directions.size():
		_put_row(_part / parts, c0, mini(c0 + PART, target.first + target.columns))
		_part += 1
		if _part < parts * target.directions.size():
			return false
	# Then the sleeper laid down, then the deaths' falls a row a step.
	var rows := parts * target.directions.size()
	var dying: bool = falls and only <= 0 and not data().get("falls", {}).is_empty()
	if _part == rows:
		_lay_down()
		_part += 1
		if dying:
			return false
	if dying and _part <= rows + target.directions.size():
		_fall_down(_part - rows - 1)
		_part += 1
		if _part <= rows + target.directions.size():
			return false
	target.falls_made = dying
	target.dances_made = dances or target.columns > _first_of("dance_")
	if shows:
		target.show(_img)
	if keep_image:
		image = _img
	_img = null
	return true


## Puts the frame of the `sleep` animation (player.yaml) into every row: that column as
## drawn facing south (standing, its eyes shut and PlayerArt)
## lying with its head the way of the row (a bed's head, Placed.head_of): turned on its
## side, the head to the west (w, sw, nw) or the east (e, se, ne), lying on the frame's
## bottom and as much in the middle of it as the figure stood; head up (n) as it stood,
## head down (s) upside down. It is outlined after turning.
func _lay_down() -> void:
	var d := data()
	if not d.animations.has("sleep"):
		return
	var size := target.frame_size
	var col: int = d.animations.sleep.frames[0]
	if only > 0 or col >= target.columns:
		return
	var standing := _compose(maxi(0, target.directions.find("s")), col, col + 1)
	if held.get("active", "right") == "left":
		standing.flip_x()
	var was: Rect2i = standing.get_used_rect()
	var ways := {}
	for way: String in ["w", "e", "n", "s"]:
		var lying: Image = standing.duplicate()
		match way:
			"w":
				lying.rotate_90(COUNTERCLOCKWISE)
			"e":
				lying.rotate_90(COUNTERCLOCKWISE)
				lying.flip_x()
			"s":
				lying.flip_y()
		var now: Rect2i = lying.get_used_rect()
		var out := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		out.fill(Color(0, 0, 0, 0))
		# On the frame's bottom, but for the outline under the body.
		var to := Vector2i(was.get_center().x - now.size.x / 2, size.y - 1 - now.size.y)
		out.blit_rect(lying, now, to)
		if target.outline:
			SpriteSheet.outline_rect(out, Rect2i(Vector2i.ZERO, size), target.outline_colour)
		ways[way] = out
	for r in target.directions.size():
		var dir: String = target.directions[r]
		var way := dir if dir == "n" or dir == "s" else ("e" if dir.contains("e") else "w")
		_img.blit_rect(ways[way], Rect2i(Vector2i.ZERO, size), Vector2i(col * size.x, r * size.y))


## Puts the columns of the deaths (player.yaml `falls`) into row `row`: each a column of
## the figure facing the row's way (or its `view`) turned `turn` degrees round the feet, the
## head falling backwards (`ahead`: forwards) to the screen's left or right (fall_left). A
## body turned keeps its feet's place at first and comes to lie in the middle of the frame,
## on its bottom, as `_lay_down` lays a sleeper; then it is outlined.
func _fall_down(row: int) -> void:
	var falls: Dictionary = data().get("falls", {})
	var size := target.frame_size
	var swap: bool = held.get("active", "right") == "left"
	var dir: String = target.directions[row]
	for key: Variant in falls:
		var col := int(key)
		var f: Dictionary = falls[key]
		var way: String = f.get("view", dir)
		var src := target.directions.find(opposite(way) if swap else way)
		var from := int(f.from)
		var standing := _compose(maxi(0, src), from, from + 1)
		if swap:
			standing.flip_x()
		var turn := float(f.get("turn", 0.0))
		var out := standing
		if turn > 0.0:
			var fell := fallen(standing, turn, fall_left(dir, bool(f.get("ahead", false))))
			out = fell[0]
			if fell[1] != 0:
				target.shifts[Vector2i(col, row)] = fell[1]
		if target.outline:
			SpriteSheet.outline_rect(out, Rect2i(Vector2i.ZERO, size), target.outline_colour)
		_img.blit_rect(out, Rect2i(Vector2i.ZERO, size), Vector2i(col * size.x, row * size.y))


## Whether a body facing `dir` on the screen falls with its head to the left: backwards
## (or forwards when `ahead`) from the side; seen from the front (s) backwards to the left,
## from the back (n) to the right.
static func fall_left(dir: String, ahead: bool) -> bool:
	var back_left := dir.contains("e") or dir == "s"
	return back_left != ahead


## Figure `standing` (a frame, the feet on its bottom) turned `degrees` round the middle of
## its feet, the head to the left or right: the feet keep their place and the body goes
## over to that side (the user's pick, 2026-12-01), its lowest pixel resting a pixel over
## the bottom for its outline. Turned through a picture four times as big, each pixel
## grown smoothly (EPX), so the slanted edges keep whole pixels and no colour is made up.
## Returns [the frame, how many pixels further right the body truly lies than drawn]: a
## body longer than the frame has room for beside its feet is kept inside it, and whoever
## draws it moves the frame by that much (Player.place_sprite).
static func fallen(standing: Image, degrees: float, left: bool) -> Array:
	var size := standing.get_size()
	var was := standing.get_used_rect()
	var out := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	if was.size.x == 0:
		return [out, 0]
	var region := standing.get_region(was)
	var a := deg_to_rad(degrees if left else -degrees)
	var lying: Image
	if degrees >= 90.0:
		lying = region
		lying.rotate_90(COUNTERCLOCKWISE if left else CLOCKWISE)
	else:
		lying = _turned_smooth(region, degrees if left else -degrees)
	var now := lying.get_used_rect()
	# Where the middle of the feet went in the turned picture: it stays where it stood.
	var mid := Vector2(was.size) / 2.0
	var foot := Vector2(was.size.x / 2.0, was.size.y - 0.5) - mid
	var turned := Vector2(foot.x * cos(a) + foot.y * sin(a), -foot.x * sin(a) + foot.y * cos(a))
	var at := turned + Vector2(lying.get_size()) / 2.0 - Vector2(now.position)
	var x := roundi(was.position.x + was.size.x / 2.0 - at.x)
	var drawn := clampi(x, 1, size.x - 1 - now.size.x)
	var to := Vector2i(drawn, size.y - 1 - now.size.y)
	to.y = maxi(to.y, 1)
	out.blit_rect(lying, now, to)
	return [out, x - drawn]


## Picture `img` turned `degrees` round its middle (to the left when above 0) into a
## picture big enough for any turn: grown four times by EPX, read back at each pixel's
## middle.
static func _turned_smooth(img: Image, degrees: float) -> Image:
	var big := _epx(_epx(img))
	var w := img.get_width()
	var h := img.get_height()
	var side := ceili(Vector2(w, h).length()) + 2
	var out := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	var a := deg_to_rad(degrees)
	var c := cos(a)
	var s := sin(a)
	var mid := Vector2(side, side) / 2.0
	var from := Vector2(w, h) / 2.0
	var bw := big.get_width()
	var bh := big.get_height()
	for y in side:
		for x in side:
			# The output pixel's middle turned back into the picture.
			var d := Vector2(x + 0.5, y + 0.5) - mid
			var p := Vector2(d.x * c - d.y * s, d.x * s + d.y * c) + from
			var q := Vector2i(floori(p.x * 4.0), floori(p.y * 4.0))
			if q.x >= 0 and q.y >= 0 and q.x < bw and q.y < bh:
				var col := big.get_pixelv(q)
				if col.a > 0.0:
					out.set_pixel(x, y, col)
	return out


## `img` twice as big, each pixel into four, the corners taking a neighbour's colour where
## two neighbours meet across them (EPX, Scale2x): diagonals stay whole pixels.
static func _epx(img: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var src := img.get_data().to_int32_array()
	var out := PackedInt32Array()
	out.resize(w * h * 4)
	var w2 := w * 2
	for y in h:
		for x in w:
			var p := src[y * w + x]
			var a := src[(y - 1) * w + x] if y > 0 else p
			var b := src[y * w + x + 1] if x < w - 1 else p
			var c := src[y * w + x - 1] if x > 0 else p
			var d := src[(y + 1) * w + x] if y < h - 1 else p
			var o := (y * 2) * w2 + x * 2
			out[o] = a if c == a and c != d and a != b else p
			out[o + 1] = b if a == b and a != c and b != d else p
			out[o + w2] = c if d == c and d != b and c != a else p
			out[o + w2 + 1] = d if b == d and b != a and d != c else p
	return Image.create_from_data(w2, h * 2, false, Image.FORMAT_RGBA8, out.to_byte_array())


## The brightest pixel of `picture`, the highest of equals.
static func _brightest(picture: Image) -> Vector2i:
	var best := Vector2i.ZERO
	var most := -1.0
	for y in picture.get_height():
		for x in picture.get_width():
			var c := picture.get_pixel(x, y)
			var l := (c.r + c.g + c.b) * c.a
			if l > most + 0.001:
				most = l
				best = Vector2i(x, y)
	return best


## The drawn pixel of `picture` farthest from `from`.
static func _farthest(picture: Image, from: Vector2i) -> Vector2i:
	var best := from
	var most := -1
	for y in picture.get_height():
		for x in picture.get_width():
			if picture.get_pixel(x, y).a > 0.5:
				var d := (Vector2i(x, y) - from).length_squared()
				if d > most:
					most = d
					best = Vector2i(x, y)
	return best


## The colours of an arrow's head on a bow drawn (ToolArt.INK A and a).
const HEAD_INK := [Color("c3c8cc"), Color("8a8f97")]


## The pixel of an arrow's head (HEAD_INK) in `picture` farthest from `from`, null with no arrow on the bow.
static func _head_of(picture: Image, from: Vector2i) -> Variant:
	var best: Variant = null
	var most := -1
	for y in picture.get_height():
		for x in picture.get_width():
			var c := picture.get_pixel(x, y)
			if c.a > 0.5 and HEAD_INK.any(func(h: Color) -> bool: return c.is_equal_approx(h)):
				var d := (Vector2i(x, y) - from).length_squared()
				if d > most:
					most = d
					best = Vector2i(x, y)
	return best


## The pixel in the middle of what is drawn in `picture`.
static func _middle_of(picture: Image) -> Vector2i:
	var r := picture.get_used_rect()
	return r.position + r.size / 2


static func _other(hand: String) -> String:
	return "left" if hand == "right" else "right"


## Columns c0..c1 (not included) of row `row` of the sheet: the figure's row of the
## same direction, or of the opposite one mirrored when the left hand is in use, with
## the things at the hands.
func _put_row(row: int, c0: int, c1: int) -> void:
	var swap: bool = held.get("active", "right") == "left"
	var dir: String = target.directions[row]
	var src := target.directions.find(opposite(dir) if swap else dir)
	var size := target.frame_size
	_row_spots = {}
	_row_tips = {}
	_row_grips = {}
	var strip := _compose(src, c0, c1)
	var whole := Rect2i(Vector2i.ZERO, strip.get_size())
	if target.outline and _drawn.has_area():
		SpriteSheet.outline_rect(strip, _drawn.grow(1).intersection(whole), target.outline_colour)
	if swap:
		for col in c1 - c0:
			var r := Rect2i(Vector2i(col * size.x, 0), size)
			var part := strip.get_region(r)
			part.flip_x()
			strip.blit_rect(part, Rect2i(Vector2i.ZERO, size), r.position)
	for col: int in _row_spots:
		var spots: Array = []
		for spot: Vector3i in _row_spots[col]:
			spots.append(Vector3i(size.x - 1 - spot.x, spot.y, spot.z) if swap else spot)
		target.spots[Vector2i(col, row)] = spots
	for col: int in _row_tips:
		var tip: Vector2i = _row_tips[col]
		target.tips[Vector2i(col, row)] = Vector2i(size.x - 1 - tip.x, tip.y) if swap else tip
	for col: int in _row_grips:
		var reel: Vector2i = _row_grips[col]
		target.grips[Vector2i(col, row)] = Vector2i(size.x - 1 - reel.x, reel.y) if swap else reel
	_img.blit_rect(strip, whole, Vector2i((c0 - target.first) * size.x, row * size.y))


## Draws a line in player.yaml `seam` on what `strip` shows in `frame` round thing `pic` put at `at`, from the frame's row
## `seam_from` down: a tool across the body stands out from it, and not from the face.
func _seam(strip: Image, frame: Rect2i, pic: Image, at: Vector2i) -> void:
	var from := int(data().get("seam_from", 0))
	var below := Rect2i(frame.position + Vector2i(0, from), Vector2i(frame.size.x, frame.size.y - from))
	var under := strip.get_region(below)
	if under.is_invisible():
		return
	var whole := Rect2i(Vector2i.ZERO, below.size)
	var line := Image.create_empty(below.size.x, below.size.y, false, Image.FORMAT_RGBA8)
	var ink := SpriteSheet.filled(pic.get_size(), Color.html(str(data().seam)))
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		line.blit_rect_mask(ink, pic, Rect2i(Vector2i.ZERO, pic.get_size()), at - below.position + d)
	var met := Image.create_empty(below.size.x, below.size.y, false, Image.FORMAT_RGBA8)
	met.blit_rect_mask(line, under, whole, Vector2i.ZERO)
	strip.blend_rect(met, whole, below.position)


## Columns c0..c1 (not included) of row `src` of the figure, drawn for the right hand in
## use, with the things at the hands, not outlined yet.
func _compose(src: int, c0: int, c1: int) -> Image:
	var size := target.frame_size
	var strip := Image.create_empty(size.x * (c1 - c0), size.y, false, Image.FORMAT_RGBA8)
	strip.fill(Color(0, 0, 0, 0))
	_drawn = Rect2i()
	_put_things(strip, src, false, c0, c1)
	# The raft's oar while paddling: behind the body, or over it under the fists on it.
	if data().get("oar_back", "") != "":
		_put_layer(strip, in_form(data().oar_back, _form), src, c0, c1)
	for name: String in look:
		if not name.begins_with(AFTER_FISTS):
			_put_layer(strip, name, src, c0, c1)
	_put_things(strip, src, true, c0, c1)
	if data().get("oar", "") != "":
		_put_layer(strip, in_form(data().oar, _form), src, c0, c1)
	_put_layer(strip, in_form(data().fists, _form), src, c0, c1)
	for name: String in look:
		if name.begins_with(AFTER_FISTS):
			_put_layer(strip, name.trim_prefix(AFTER_FISTS), src, c0, c1)
	_put_things(strip, src, true, c0, c1, true)
	return strip


## The things held in columns c0..c1 of row `src` of the figure, those in front of the
## body or behind it.
## The right hand shows its thing's own frames (its work while that plays, else the
## carried one); the left one the carried frame of the opposite direction, mirrored. An
## icon turns the way the hand holds it while its work plays.
## A shield before the body hides the fist that holds it, so it goes over all (`shields`); in the frames of `guard` the
## hand raised is the one with the shield, whichever it is.
func _put_things(strip: Image, src: int, front: bool, c0: int, c1: int, shields := false) -> void:
	var size := target.frame_size
	var dir: String = target.directions[src]
	var marks: Array = anchors(_form)[src]
	var cell := Vector2i(data().held.cell[0], data().held.cell[1])
	var grip := Vector2i(data().held.grip[0], data().held.grip[1])
	for col in range(c0, c1):
		var frame := Rect2i(Vector2i((col - c0) * size.x, 0), size).grow(-1)
		var guarding: bool = col in guard_columns()
		var crossed: bool = guarding and shields_of(_things.right) and not shields_of(_things.left)
		for hand in ["left", "right"]:
			var from: String = _other(hand) if crossed else hand
			var thing: Dictionary = _things[from]
			var a: Dictionary = marks[col][hand]
			if thing.is_empty() or a.is_empty() or a.front != front or front and shields_of(thing) != shields:
				continue
			var right: bool = hand == "right"
			var work := work_frame(thing.get("anim", ""), col) if right else -1
			var working := work >= 0
			if working and work >= int(thing.get("until", work + 1)):
				# Thrown: it has left the hand.
				continue
			var pic: Image
			var hold: Vector2i
			var turn := 0
			var pic_col := 0
			var trow_of := 0
			if _turns.has(from):
				turn = maxi(0, a.angle) if working else 0
				pic = _turns[from][turn]
				hold = pic.get_size() / 2
				if not right:
					pic = pic.duplicate()
					pic.flip_x()
			else:
				var sheet_img: Image = _sheets[from]
				var tcol: int = 1 + work
				if (tcol + 1) * cell.x > sheet_img.get_width():
					tcol = 0
				if guarding and not right and shields_of(thing):
					tcol = 1
				# The frames behind a shield turned west are the east ones mirrored, with what the other hand carries; from
				# the side that is held back behind the body, not across the face.
				var turned: bool = not right or guarding and dir.ends_with("w")
				var trow: int = target.directions.find(opposite(dir)) if turned else src
				pic_col = tcol
				trow_of = trow
				pic = sheet_img.get_region(Rect2i(Vector2i(tcol, trow) * cell, cell))
				hold = grip
				if turned != (guarding and right and dir in ["e", "w"]):
					pic.flip_x()
					hold.x = cell.x - 1 - grip.x
			var at: Vector2i = frame.position - Vector2i.ONE + a.at - hold
			# Kept within the frame, its edge clear for the outline.
			var dst := Rect2i(at, pic.get_size()).intersection(frame)
			if dst.has_area():
				# A thing in both hands has them drawn round it already.
				if front and (right or shields) and not _turns.has(from) and data().has("seam") \
						and not (working and int(data().works[thing.anim].hands) > 1):
					_seam(strip, Rect2i(frame.position - Vector2i.ONE, size), pic, at)
				strip.blend_rect(pic, Rect2i(dst.position - at, dst.size), dst.position)
				_drew(dst)
			# A fishing line hangs from the tip of a rod: its pixel farthest from the hand.
			if thing.get("tip", false) and not _turns.has(from):
				var key := "%s|%d|%d|%s" % [thing.sprite, pic_col, trow_of, right]
				if not _far.has(key):
					_far[key] = _farthest(pic, hold)
				var tip: Vector2i = at + _far[key] - frame.position + Vector2i.ONE
				if Rect2i(Vector2i.ZERO, size).has_point(tip):
					_row_tips[col] = tip
			# The head of the arrow on a bow drawn: a fire arrow burns there (Player.shot_head).
			if right and thing.get("bow", false) and working:
				var key := "%s|%d|%d" % [thing.sprite, pic_col, trow_of]
				if not _heads.has(key):
					_heads[key] = _head_of(pic, hold)
				if _heads[key] != null:
					_row_tips[col] = at + _heads[key] - frame.position + Vector2i.ONE
			# A kite's cord runs from its reel in the hand in use.
			if right and not thing.get("kite", {}).is_empty():
				var key := "%s|%d|%d|%s" % [thing.get("sprite", ""), pic_col, trow_of, right]
				if not _middle.has(key):
					_middle[key] = _middle_of(pic)
				var reel: Vector2i = at + _middle[key] - frame.position + Vector2i.ONE
				_row_grips[col] = reel
			# A light burns at the brightest pixel of what gives it (a sheet's frame or
			# an icon held), behind the body where the hand holds it behind.
			if thing.get("light", false):
				var key := "icon %s|%d|%s" % [thing.get("icon", ""), turn, right] if _turns.has(from) \
					else "%s|%d|%d|%s" % [thing.get("sprite", ""), pic_col, trow_of, right]
				if not _bright.has(key):
					_bright[key] = _brightest(pic)
				var spot: Vector2i = at + _bright[key] - frame.position + Vector2i.ONE
				if Rect2i(Vector2i.ZERO, size).has_point(spot):
					if not _row_spots.has(col):
						_row_spots[col] = []
					_row_spots[col].append(Vector3i(spot.x, spot.y, 0 if front else 1))
