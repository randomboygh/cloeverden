extends "res://src/client/common/ui_icons.gd"
## Pixel-art look of the interface (see plan/design/ui.md): dark wooden panels with a
## two-pixel outline, square corners, a pixel font and icons drawn from text. Every
## size is in UI pixels; the UI root is scaled by a whole number so one UI pixel is
## one pixel of the world. The icons' drawings are apart (decision 168): the few of the menu's own scene in the part
## before this one (ui_icons.gd), all others in LATER.

const Lang := preload("res://src/shared/content/lang.gd")
const Pictures := preload("res://src/shared/content/pictures.gd")
const UiAtlas := preload("res://src/client/common/ui_atlas.gd")
const PatchBox := preload("res://src/client/common/patch_box.gd")
const GlassBox := preload("res://src/client/common/glass_box.gd")

## The icons but those the menu's own scene draws, read when one is first asked for.
const LATER := "res://src/client/common/ui_icons_later.gd"
const FONT_PATH := "res://assets/fonts/PressStart2P.ttf"
## Press Start 2P is drawn on an 8x8 grid, so at 8 px one pixel of a letter is one UI
## pixel and the letters stay sharp (finer pixel fonts lose rows at their small size).
const FONT_SIZE := 8
const FONT_SIZE_BIG := 16

const INK := Color("#f3e7cc")
const MUTED := Color("#c9b896")
const ACCENT := Color("#e9b44c")
const ACCENT_DARK := Color("#b98a2c")
## The accent button's other states: its shade's colour while pressed, faded towards a
## plain button when it cannot be pressed. Under the cursor it stays as it is: a touch
## leaves the cursor on it, and a lit button after the tap looked still pressed.
const ACCENT_DIM := Color("#7d6236")
const ACCENT_DIM_SHADE := Color("#5a4528")
const EDGE := Color("#0f0a06")
const HIGHLIGHT := Color("#5b4630")
const PANEL := Color(42 / 255.0, 32 / 255.0, 25 / 255.0, 0.92)
const WELL := Color(20 / 255.0, 14 / 255.0, 10 / 255.0, 0.82)
const WELL_SHADE := Color("#1a120c")
## Inside the character's frame (stage).
const STAGE := Color("#7a6a55")
const BUTTON := Color("#3a2c20")
const BUTTON_HOVER := Color("#4a3828")
const BUTTON_SHADE := Color("#2a1f16")
const DARK_INK := Color("#1c140d")
## Words on paper (Kit.paper, Kit.sheet: INK is its fill, DARK_INK its letters): faded ones, those of what is good (what
## is dangerous is in DANGER_DARK), and a darker band of the paper under some of them.
const PAPER_FADED := Color("#6e5535")
const PAPER_GOOD := Color("#37702a")
const PAPER_BAND := Color("#e0cea4")
## A duel's colours (the user's pick 2026-12-22): burgundy, its shade, gold letters; on the action
## button, the hotbar's underline and a duel's lesser parts (the time's plate, the names, «Сдаться», the
## challenge's buttons; `duel`).
const DUEL := Color("#a8324a")
const DUEL_DARK := Color("#6e1d2e")
const DUEL_GOLD := Color("#f2c94c")
## The action button's looks [fill, shade(, ink)] by mode (Hud's _tint_action): gold as usual, blue
## in the build mode, rust in the farming mode (green melted into the grass; the user's pick,
## 2026-12-10), lilac while it joins the work near (Crew), burgundy in a duel (DUEL_LOOK) with gold
## letters; the modes' bars are underlined in the fill. The ink is DARK_INK when not given.
const ACTION_LOOKS := [
	[Color("#e9b44c"), Color("#b98a2c")], [Color("#6fb4d8"), Color("#3f84a8")], [Color("#d9714f"), Color("#a24a2e")],
	[Color("#b79be3"), Color("#8467b3")], [DUEL, DUEL_DARK, DUEL_GOLD],
]
## The look of a duel in ACTION_LOOKS (Duels; the hotbar's underline and the action button).
const DUEL_LOOK := 4
const COLD := Color("#7cc0f0")
const DANGER := Color("#e0613f")
## The player's team: its members' names over their heads and its lines in the chat.
const TEAM := Color("#8fd16a")
## The team's green darker: a team button's lip and its pressed fill.
const TEAM_DARK := Color("#5e9443")
## The colours an owner picks from for their land (Territory.COLORS of them; the
## borders on the ground and the maps, the buttons of the rights), the first by default.
const LAND_COLORS := [Color("#8fd16a"), Color("#6aa8e0"), Color("#e8c55a"), Color("#e8894a"),
	Color("#e0645a"), Color("#b07ae0"), Color("#5cd6c6"), Color("#ece4d2")]
const DANGER_DARK := Color("#a8432a")
const GOOD := Color("#8fcf6a")
const GOOD_DARK := Color("#5e9443")

const PALETTE := {
	"w": INK, "m": MUTED, "a": ACCENT, "y": Color("#f6d27a"), "b": Color("#9fd2f7"),
	"g": Color("#a9b0b4"), "d": Color("#6f777b"), "r": Color("#8a5a2b"), "k": DARK_INK,
	"e": GOOD, "n": DANGER, "o": ACCENT_DARK,
}

static var _font: FontFile
static var _icons := {}
static var _weight: Texture2D
static var _centred := {}
## Pictures with a dark edge (see outlined), by the picture's instance id.
static var _outlined := {}
## Images that textures were made from, by the texture's instance id (see remember).
static var _images := {}


## Whether a screen of `size` is taller than it is wide: the one rule every screen lays itself out
## by for portrait (UI-16), so no size between two screens' own rules lays one out for each.
static func portrait(size: Vector2) -> bool:
	return size.x < size.y


static func font() -> FontFile:
	if _font == null:
		_font = load(FONT_PATH)
		_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_font.hinting = TextServer.HINTING_NONE
		_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_font.generate_mipmaps = false
	return _font


## Whether there is an icon `name`.
static func has_icon(name: String) -> bool:
	return ICONS.has(name) or load(LATER).ICONS.has(name)


## Icon `name` of ICONS or of LATER.
static func icon(name: String) -> Texture2D:
	if not _icons.has(name):
		var table: GDScript = load(LATER) if not ICONS.has(name) else null
		var rows: Array = table.ICONS[name] if table != null else ICONS[name]
		var img := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for y in rows.size():
			var row: String = rows[y]
			for x in row.length():
				if PALETTE.has(row[x]):
					img.set_pixel(x, y, PALETTE[row[x]])
		# Drawn shapes a doubled middle would break (KEPT, the gestures) get a clear column
		# (row) instead.
		var even := _even(img, not (table != null and name in table.KEPT or name.begins_with("g_")))
		_icons[name] = UiAtlas.add(even)
		remember(_icons[name], even)
	return _icons[name]


## Icon `name` in a texture of its own, not a region of UiAtlas's page: for a Sprite3D
## (the gesture over a head), which draws a whole texture.
static func icon_alone(name: String) -> ImageTexture:
	var key := "alone:" + name
	if not _icons_alone.has(key):
		_icons_alone[key] = ImageTexture.create_from_image(image_of(icon(name)))
	return _icons_alone[key]


static var _icons_alone := {}


## The image `texture` was made from, for the caller to change.
static func image_of(texture: Texture2D) -> Image:
	return _pixels(texture).duplicate()


## The image `texture` was made from (remember), else the one its page or its file holds, else read back from it.
static func _pixels(texture: Texture2D) -> Image:
	var img: Image = _images.get(texture.get_instance_id())
	if img == null:
		img = UiAtlas.image_of(texture)
	return img if img != null else Pictures.image_of(texture)


## Picture `texture` with a dark edge a pixel wide round its drawn pixels (sides and
## corners), like the outline of the letters on the see-through buttons (Kit.see_through:
## the level and camera buttons), so it reads over any ground. Made once per picture.
static func outlined(texture: Texture2D) -> Texture2D:
	if texture == null:
		return null
	var key := texture.get_instance_id()
	if not _outlined.has(key):
		var img := image_of(texture)
		img.convert(Image.FORMAT_RGBA8)
		var w := img.get_width()
		var h := img.get_height()
		var out := Image.create_empty(w + 2, h + 2, false, Image.FORMAT_RGBA8)
		out.fill(Color(0, 0, 0, 0))
		for y in h:
			for x in w:
				if img.get_pixel(x, y).a <= 0.0:
					continue
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						out.set_pixel(x + 1 + dx, y + 1 + dy, EDGE)
		for y in h:
			for x in w:
				var c := img.get_pixel(x, y)
				if c.a > 0.0:
					out.set_pixel(x + 1, y + 1, c)
		var made := UiAtlas.add(out, "outlined:%d" % key)
		remember(made, out)
		_outlined[key] = made
	return _outlined[key]


## Picture `texture` (an icon or an item's picture) for a button: cut to its drawn
## pixels and made even across and down, so it sits in the middle of the button's
## face (its sides are even) to the pixel.
static func centred(texture: Texture2D) -> Texture2D:
	if texture == null:
		return null
	var key := texture.get_instance_id()
	if not _centred.has(key):
		var img := _pixels(texture)
		var used := img.get_used_rect()
		if used.position == Vector2i.ZERO and used.size == img.get_size() and used.size.x % 2 == 0 and used.size.y % 2 == 0:
			_centred[key] = texture
		else:
			var even := _even(img)
			_centred[key] = UiAtlas.add(even, "centred:%d" % key)
			remember(_centred[key], even)
	return _centred[key]


## Lets go of the pictures made from others (outlined, centred) and of the images kept of
## textures (remember), but those of the interface's own icons (icon), which stay: the
## mods' pictures were read anew (ModReload, ItemIcons.forget), and each reload or change of
## server would keep one more copy of every one.
static func forget() -> void:
	var kept := {}
	for t: Texture2D in _icons.values():
		var key := t.get_instance_id()
		if _images.has(key):
			kept[key] = _images[key]
	_images = kept
	_outlined = {}
	_centred = {}


## Keeps the image `texture` was made from, so the picture is not read back from the
## texture, which in the browser waits for the graphics card.
static func remember(texture: Texture2D, img: Image) -> void:
	_images[texture.get_instance_id()] = img


## Image `img` cut to its drawn pixels, with the middle column (row) doubled when it is
## odd across (down): an odd picture has no middle on an even face. Without `stretch`
## a clear column (row) goes on the right (bottom) instead, the picture as drawn.
static func _even(img: Image, stretch := true) -> Image:
	img = img.get_region(img.get_used_rect())
	if not stretch:
		var w := img.get_width() + img.get_width() % 2
		var h := img.get_height() + img.get_height() % 2
		if w != img.get_width() or h != img.get_height():
			var out := Image.create_empty(w, h, false, img.get_format())
			out.fill(Color(0, 0, 0, 0))
			out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
			img = out
		return img
	if img.get_width() % 2 == 1:
		var w := img.get_width()
		var out := Image.create_empty(w + 1, img.get_height(), false, img.get_format())
		var mid := w / 2
		out.blit_rect(img, Rect2i(0, 0, mid + 1, img.get_height()), Vector2i.ZERO)
		out.blit_rect(img, Rect2i(mid, 0, w - mid, img.get_height()), Vector2i(mid + 1, 0))
		img = out
	if img.get_height() % 2 == 1:
		var h := img.get_height()
		var out := Image.create_empty(img.get_width(), h + 1, false, img.get_format())
		var mid := h / 2
		out.blit_rect(img, Rect2i(0, 0, img.get_width(), mid + 1), Vector2i.ZERO)
		out.blit_rect(img, Rect2i(0, mid, img.get_width(), h - mid), Vector2i(0, mid + 1))
		img = out
	return img


## The rim of picture `texture`: its opaque pixels beside a clear one or the picture's edge, in white,
## the rest clear (the always-on screen's outlines, IdleScreen, VitalsPanel); made once for each picture.
static func rim_of(texture: Texture2D) -> Texture2D:
	var key := texture.get_instance_id()
	if _rims.has(key):
		return _rims[key]
	var img := _pixels(texture)
	if img == null:
		return null
	var w := img.get_width()
	var h := img.get_height()
	var rim := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	rim.fill(Color(0, 0, 0, 0))
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a < 0.5:
				continue
			var edge := x == 0 or y == 0 or x == w - 1 or y == h - 1
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not edge and img.get_pixel(x + d.x, y + d.y).a < 0.5:
					edge = true
			if edge:
				rim.set_pixel(x, y, Color.WHITE)
	var out := UiAtlas.add(rim)
	_rims[key] = out
	return out


static var _rims := {}


## The theme of the whole UI: pixel font, panels and buttons.
static func theme() -> Theme:
	# One for the HUD, the menu and the death screen: none of them changes it.
	if _theme != null:
		return _theme
	var t := Theme.new()
	_theme = t
	t.default_font = font()
	t.default_font_size = FONT_SIZE
	t.set_color("font_color", "Label", INK)
	t.set_constant("line_spacing", "Label", 4)
	_fill_frames(t)
	for c in ["font_color", "font_hover_color", "font_focus_color"]:
		t.set_color(c, "Button", INK)
	t.set_color("font_pressed_color", "Button", MUTED)
	t.set_color("font_disabled_color", "Button", Color(MUTED, 0.5))
	t.set_color("icon_normal_color", "Button", Color.WHITE)
	t.set_constant("h_separation", "Button", 6)
	# The pixel font has no room of its own between lines: a button of two (a world, a server) as a label.
	t.set_constant("line_spacing", "Button", 4)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", ACCENT)
	t.set_color("selection_color", "LineEdit", HIGHLIGHT)
	# A thin bar in a sunken groove for the lists that scroll.
	var groove := StyleBoxFlat.new()
	groove.bg_color = well_ink()
	groove.content_margin_left = floorf(SCROLL_BAR / 2.0)
	groove.content_margin_right = SCROLL_BAR - floorf(SCROLL_BAR / 2.0)
	t.set_stylebox("scroll", "VScrollBar", groove)
	t.set_stylebox("scroll_focus", "VScrollBar", groove)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var grip := StyleBoxFlat.new()
		grip.bg_color = MUTED if state == "grabber" else ACCENT
		t.set_stylebox(state, "VScrollBar", grip)
	return t


## The theme `t`'s frames: wooden, or glass while the «Стекло» style is on (set_glass).
static func _fill_frames(t: Theme) -> void:
	t.set_stylebox("panel", "PanelContainer", panel())
	t.set_stylebox("panel", "Panel", panel())
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		t.set_stylebox(state, "Button", button(state))
	for state in ["normal", "focus", "read_only"]:
		t.set_stylebox(state, "LineEdit", field(state == "focus"))
	# The scroll bars' groove and grip, once the theme has them: on glass the grip a pale pane.
	if t.has_stylebox("scroll", "VScrollBar"):
		(t.get_stylebox("scroll", "VScrollBar") as StyleBoxFlat).bg_color = well_ink()
		(t.get_stylebox("grabber", "VScrollBar") as StyleBoxFlat).bg_color = Color(1, 1, 1, 0.5) if glass else MUTED
	# A progress bar (the craft's job) on glass: a see-through groove, the fill amber with a lit top
	# edge; wooden, the engine's own as before.
	if glass:
		var groove := StyleBoxFlat.new()
		groove.bg_color = well_ink()
		t.set_stylebox("background", "ProgressBar", groove)
		var fill := StyleBoxFlat.new()
		fill.bg_color = ACCENT
		fill.border_width_top = 1
		fill.border_color = ACCENT.lightened(0.45)
		t.set_stylebox("fill", "ProgressBar", fill)
	else:
		for box in ["background", "fill"]:
			if t.has_stylebox(box, "ProgressBar"):  # clearing one the theme hasn't got is an error in the log
				t.clear_stylebox(box, "ProgressBar")


## The glass of a strip as tall as a button (the loading's): a sunken capsule, or `lit` an amber one.
static func glass_strip(lit: bool) -> GlassBox:
	var key := "strip:%s" % lit
	if not _tinted.has(key):
		var g := GlassBox.new()
		g.kind = GlassBox.AMBER if lit else GlassBox.SUNK
		g.tint = ACCENT
		g.radius = 99.0
		g.inside = true
		_tinted[key] = g
	return _tinted[key]


## A bar `r` filled `share` of `color` drawn by hand on `c` (a need's, the fire's fuel), from the left
## or, `upright`, from the bottom: a dark well under it; in the «Стекло» style a see-through well
## (`dark`: the dark one still, as the health panel's, user 2026-12-21) and a fill like a pane of
## coloured glass, its edge towards the light lit.
static func draw_bar(c: CanvasItem, r: Rect2, share: float, color: Color, upright := false, dark := false) -> void:
	c.draw_rect(r, WELL if dark else well_ink())
	share = clampf(share, 0.0, 1.0)
	var fill := Rect2(r.position, Vector2(roundf(r.size.x * share), r.size.y))
	if upright:
		var full := roundf(r.size.y * share)
		fill = Rect2(r.position.x, r.end.y - full, r.size.x, full)
	if fill.size.x <= 0.0 or fill.size.y <= 0.0:
		return
	c.draw_rect(fill, color)
	if glass and fill.size.y >= 2.0 and fill.size.x >= 2.0:
		var lit := Color(color.lightened(0.5), 0.85)
		if upright:
			c.draw_rect(Rect2(fill.position, Vector2(1, fill.size.y)), lit)
		else:
			c.draw_rect(Rect2(fill.position, Vector2(fill.size.x, 1)), lit)


## The fill of a sunken well drawn by hand (a skill's bar, the scroll bars' groove): the dark wood's,
## or in the «Стекло» style a see-through shade that darkens the glass under it.
static func well_ink() -> Color:
	return Color(0, 0, 0, 0.32) if glass else WELL


## The dark edge drawn by hand round such a well: in the «Стекло» style a see-through one.
static func edge_ink() -> Color:
	return Color(0, 0, 0, 0.5) if glass else EDGE


## A flat frame `wood` (a row's value shade) with its glass twin `twin`: frames made of either carry
## the other (meta), so HudGlass swaps them when the style changes; comes back as the one for the style now.
static func twins(wood: StyleBox, twin: StyleBox) -> StyleBox:
	wood.set_meta(&"glass_twin", twin)
	twin.set_meta(&"wood_twin", wood)
	return twin if glass else wood


## The weight of the limit, `weight` of `limit` kg with the weight's picture, in `r`
## (red past the limit).
static func draw_weight(c: CanvasItem, r: Rect2, weight: float, limit: int) -> void:
	var f := font()
	var fs := FONT_SIZE
	var y := floorf(r.position.y + (r.size.y - f.get_height(fs)) * 0.5) + f.get_ascent(fs)
	var mid := r.position.y + r.size.y * 0.5
	var x := r.position.x
	var kg := _weight_icon()
	if kg != null:
		c.draw_texture(kg, Vector2(x, floorf(mid - kg.get_height() * 0.5)))
		x += kg.get_width() + 4
	# A dark outline keeps it legible over the filled divisions.
	var text := Lang.f("[kg_n3]", [roundi(weight), limit])
	for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		c.draw_string(f, Vector2(x, y) + d, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, EDGE)
	c.draw_string(f, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, DANGER if weight > limit else INK)


## The width draw_weight takes for a limit of `limit` kg, the weight up to ten times
## the limit.
static func weight_width(limit: int) -> int:
	var kg := _weight_icon()
	return int((kg.get_width() + 4 if kg != null else 0) + _text_width(Lang.f("[kg_n3]", [limit * 10, limit])))


static func _text_width(t: String) -> float:
	return ceilf(text_width(t))


## How wide `text` is drawn in `f` (the game's font by default) at `font_size`, in the
## player's language: a key in brackets or a Lang.line is measured as the words a label
## shows for it, never as the key itself. Every measure of a text goes through here or
## text_lines (tools/lint.py), as the key is shorter or longer than its words.
static func text_width(text: String, font_size := FONT_SIZE, f: Font = null) -> float:
	return (f if f != null else font()).get_string_size(Lang.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## How many lines `text`, in the player's language, takes wrapped by words to `width`
## pixels, as a label with AUTOWRAP_WORD_SMART wraps it.
static func text_lines(text: String, width: float, font_size := FONT_SIZE, f: Font = null) -> int:
	return maxi(1, _wrapped(text, width, font_size, f).get_line_count())


## How tall the tallest of `texts` stands as a label wrapped to `width` pixels: the room for a label whose words change
## (`custom_minimum_size`), so that its window stands still as they do.
static func text_tall(texts: Array, width: float) -> float:
	var gap := theme().get_constant("line_spacing", "Label")
	var tall := 0.0
	for text: String in texts:
		var para := _wrapped(text, width, FONT_SIZE)
		var high := -float(gap)
		for i in para.get_line_count():
			high += para.get_line_size(i).y + gap
		tall = maxf(tall, high)
	return tall


static func _wrapped(text: String, width: float, font_size: int, f: Font = null) -> TextParagraph:
	var para := TextParagraph.new()
	para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	para.add_string(Lang.t(text), f if f != null else font(), font_size)
	para.width = width
	return para


## `text`, in the player's language, broken between words into at most `lines` lines, the longest of them as short
## as can be: the words of a tag or a balloon that takes no more width than they need (Kit.paper).
static func text_balanced(text: String, lines: int, font_size := FONT_SIZE) -> String:
	var words := Lang.t(text).split(" ", false)
	if lines <= 1 or words.size() < 2:
		return " ".join(words)
	var wide: Array[float] = []
	for w in words:
		wide.append(text_width(w, font_size))
	var space := text_width(" ", font_size)
	var room: float = wide.max()
	while true:
		var out := PackedStringArray([words[0]])
		var at: float = wide[0]
		for i in range(1, words.size()):
			if at + space + wide[i] <= room:
				out[-1] += " " + words[i]
				at += space + wide[i]
			else:
				out.append(words[i])
				at = wide[i]
		if out.size() <= lines:
			return "\n".join(out)
		room += space
	return ""


## The weight's picture (assets/ui/weight.png), as the bag's sorting by weight shows it.
## Read once into a texture of its own, as ItemIcons reads pictures.
static func _weight_icon() -> Texture2D:
	if _weight == null and ResourceLoader.exists("res://assets/ui/weight.png"):
		var img := Pictures.image_of(load("res://assets/ui/weight.png"))
		_weight = UiAtlas.add(img)
		remember(_weight, img)
	return _weight


## The room between a panel's edge and what it holds (left, top, right, bottom): its
## frame is 4 px, so text keeps a few pixels clear of it.
const PAD := Vector4(10, 8, 10, 8)
## The room in a frame round slots and buttons, or a line that must stay short (the
## clock): the old thin one.
const TIGHT := Vector4(6, 6, 6, 6)
## The room in a sunken well holding text (the bag's and the craft tab's panels).
const WELL_PAD := 8
## The width of a scroll bar.
const SCROLL_BAR := 3
## The room between the rows of a window's scrolled list and its sides: a little on the
## left, as much before the scroll bar on the right (the settings, the testing page, the
## inventory's tabs «Земля» and «Команда»; the user's ask 2026-11-02: everywhere so).
const BAR_GAP := 6


## `content` in a box with BAR_GAP of room on its left and right, to put in a
## ScrollContainer (its bar takes its own room right of that). With no bar the rows
## keep as much room on the right as on the left, with a bar BAR_GAP before it (the
## user's ask 2026-11-12: no more on the right than on the left of a window that does
## not scroll; the rows fill the width they are given, ChoiceRows). `bottom`: room under
## the last row, for a list that ends at the window's frame (its text would touch it).
static func inset(content: Control, bottom := 0) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", BAR_GAP)
	m.add_theme_constant_override("margin_right", BAR_GAP)
	m.add_theme_constant_override("margin_top", 0)
	m.add_theme_constant_override("margin_bottom", bottom)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(content)
	return m


## Room on the right of `room` (a MarginContainer between a ScrollContainer and what it
## holds) for the scroll's bar and BAR_GAP before it while `on` (the list is taller than
## its window), none otherwise: the bar never covers the rows. A room marked inset
## (meta "inset", `inset_room`) keeps BAR_GAP on the right with no bar too, as on its left.
static func bar_room(room: MarginContainer, on: bool, scroll: ScrollContainer = null) -> void:
	var bar := 0.0
	if on and scroll != null:
		bar = scroll.get_v_scroll_bar().get_combined_minimum_size().x
	var off := BAR_GAP if room.get_meta("inset", false) else 0
	room.add_theme_constant_override("margin_right", int(BAR_GAP + bar) if on else off)


## Makes `room` (the box between a list's scroll and its rows, see bar_room) keep the
## settings' insets: BAR_GAP on the left, and on the right before the bar or the frame.
static func inset_room(room: MarginContainer) -> void:
	room.set_meta("inset", true)
	room.add_theme_constant_override("margin_left", BAR_GAP)
	bar_room(room, false)


## How wide a balloon's tail is (odd: it ends in one pixel).
const BALLOON_TAIL := 9


## Panel: two pixels of outline, two of highlight, then the fill; `pad` round what it holds.
static func panel(pad := PAD) -> PatchBox:
	return _glassed(_lit(_nine_patch(12, 4, "panel", PANEL, EDGE, pad)))


## A panel nothing shows through, for a window over the whole interface (the map).
static func solid_panel(pad := PAD) -> PatchBox:
	return _glassed(_lit(_nine_patch(12, 4, "panel", Color(PANEL, 1.0), EDGE, pad)))


## A panel (`panel`) whose fill leans towards colour `tint` (a book's window in its cover's colour, user
## 2026-12-17): a quarter of the way, its darkness kept, so the window's text reads as on any panel.
static func tinted_panel(tint: Color, pad := PAD) -> PatchBox:
	var fill := Color.from_hsv(tint.h, tint.s * 0.6, minf(PANEL.v + 0.06, 0.3), PANEL.a) if tint.s > 0.08 \
		else Color(PANEL.lerp(tint, 0.15), PANEL.a)
	return _glassed(_lit(_nine_patch(12, 4, "panel", fill, EDGE, pad)))


## A button's frame like a panel's, see-through inside, for helpers that should hide
## little of the world (the level buttons); `pressed` shades the inside more.
static func frame(pressed := false) -> PatchBox:
	return _nine_patch(12, 4, "panel", Color(EDGE, 0.4 if pressed else 0.1), EDGE, Vector4(4, 4, 4, 4))


## A speech balloon: `fill` inside one pixel of `edge`, its corners cut in steps of whole
## pixels, `pad` round the words.
static func balloon(fill: Color, edge: Color, pad := Vector4(5, 2, 5, 3)) -> PatchBox:
	return _nine_patch(12, 4, "balloon", fill, edge, pad)


## The tail under a balloon (balloon), BALLOON_TAIL wide, pointing down in steps of whole
## pixels; its top row lies over the balloon's bottom edge, so the two are one shape.
static func balloon_tail(fill: Color, edge: Color) -> ImageTexture:
	var key := "tail:%d:%d" % [fill.to_rgba32(), edge.to_rgba32()]
	var tex: ImageTexture = _patches.get(key)
	if tex == null:
		var half := BALLOON_TAIL / 2
		var img := Image.create_empty(BALLOON_TAIL, half + 1, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for y in half + 1:
			for x in range(y, BALLOON_TAIL - y):
				img.set_pixel(x, y, edge if x == y or x == BALLOON_TAIL - 1 - y else fill)
		tex = ImageTexture.create_from_image(img)
		_patches[key] = tex
	return tex


## A text field: a sunken well like a slot, with room around the text.
static func field(focused := false) -> PatchBox:
	return _glassed(_nine_patch(12, 4, "slot", WELL, ACCENT if focused else EDGE, Vector4(6, 6, 6, 6)))


## Item slot: a sunken well with a shadow along the top and left edges.
static func slot(selected := false) -> PatchBox:
	return _glassed(_nine_patch(12, 4, "slot", WELL, ACCENT if selected else EDGE, Vector4.ZERO))


## A slot's frame with an edge of colour `edge` (the person tab's state: green for what
## helps, red for what hinders).
static func slot_edged(edge: Color) -> PatchBox:
	return _glassed(_nine_patch(12, 4, "slot", WELL, edge, Vector4.ZERO))


## The frame of the character drawn big (the «Персонаж» tabs): a window's frame (panel:
## the dark outline, the lighter band inside it, alike on every side), lighter inside so
## the figure's dark outline stands out; the figure and its arrows stay within the frame.
static func stage() -> PatchBox:
	return _glassed(_lit(_nine_patch(12, 4, "panel", STAGE, EDGE, Vector4(4, 4, 4, 4))))


## The sunken well around a block of text (a slot's frame with WELL_PAD inside), made
## once and shared: no caller changes it.
static func well() -> StyleBox:
	if _well_box == null:
		_well_box = notched_well(Vector2.ZERO)
	return _well_box


static var _well_box: PatchBox


## A well with `cut` UI pixels cut out of its top right corner (kit NotchPanel), none when zero; made anew.
static func notched_well(cut: Vector2) -> PatchBox:
	var box := _nine_patch(12, 4, "slot", WELL, EDGE, Vector4.ONE * WELL_PAD)
	box.notch = cut
	return _glassed(box)


## A button's frame; `accent` lights it amber, `danger` red (a second tap destroys),
## `good` green (what it did worked).
static func button(state: String, accent := false, danger := false, good := false, team := false,
		in_duel := false) -> PatchBox:
	var fill := BUTTON
	var shade := BUTTON_SHADE
	if team:
		fill = TEAM_DARK if state == "pressed" or state == "hover_pressed" else TEAM
		shade = TEAM_DARK
	elif in_duel:
		fill = DUEL_DARK if state == "pressed" or state == "hover_pressed" else DUEL
		shade = DUEL_DARK
	elif danger:
		fill = DANGER
		shade = DANGER_DARK
	elif good:
		fill = GOOD
		shade = GOOD_DARK
	elif accent:
		fill = ACCENT
		shade = ACCENT_DARK
		if state == "pressed" or state == "hover_pressed":
			fill = ACCENT_DARK
		elif state == "disabled":
			fill = ACCENT_DIM
			shade = ACCENT_DIM_SHADE
	elif state == "hover":
		fill = BUTTON_HOVER
	elif state == "pressed" or state == "hover_pressed":
		fill = BUTTON_SHADE
		shade = BUTTON_SHADE
	var box := _nine_patch(12, 4, "button", fill, shade, Vector4(10, 6, 10, 8))
	# A pressed button is sunk and a dimmed one out of use: neither catches the light.
	box.glint = state == "normal" or state == "hover"
	if state == "focus":
		box.draw_center = false
		box.modulate_color = Color(0, 0, 0, 0)
	return _glassed(box)


## A button of the plain shape in see-through white (the chat's quick phrases), a frame
## of two pixels and no lip: its fill more see-through than its frame, less so while pressed.
static func glass_button(state: String, tint := Color.WHITE) -> PatchBox:
	var pressed := state == "pressed" or state == "hover_pressed"
	var fill := Color(tint, 0.5 if pressed else (0.4 if state == "hover" else 0.3))
	if tint != Color.WHITE:
		# A coloured glass (a duel's «Сдаться») is denser to keep its colour over the grass (a thin one
		# came out brown).
		fill.a += 0.45
	var box := _nine_patch(12, 4, "glass", fill, Color(tint.lightened(0.45), 0.45 if tint == Color.WHITE else 0.7),
		Vector4(8, 4, 8, 4))
	if state == "focus":
		box.draw_center = false
		box.modulate_color = Color(0, 0, 0, 0)
	return box


## A button's frame filled with `fill` (a land's colour on the rights' buttons), made
## once for each colour and state.
static func button_in(state: String, fill: Color) -> PatchBox:
	var key := "%s:%s" % [fill.to_html(), state]
	if not _tinted.has(key):
		var f := fill.darkened(0.25) if state == "pressed" or state == "hover_pressed" else fill
		_tinted[key] = _glassed(_nine_patch(12, 4, "button", f, fill.darkened(0.35), Vector4(10, 6, 10, 8)))
	return _tinted[key]


static var _tinted := {}


## Paints button `b` in `fill` (see button_in), dark text on it.
static func tint(b: Button, fill: Color) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(state, button_in(state, fill))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(c, DARK_INK)


## The red and green frames of the window's buttons, made once.
static var _lit_boxes := {}


## Lights button `b` red while it waits for its second tap (as the bin in the bag), or
## puts it back; its text stays.
static func arm(b: Button, on: bool) -> void:
	_paint(b, "danger" if on else "")


## Lights button `b` green when what it did worked («Скопировано»), or puts it back.
static func succeed(b: Button, on: bool) -> void:
	_paint(b, "good" if on else "")


## Paints button `b` in the accent colour (the one to press: «Начать», the world in
## play), dark text on it; the boxes are made once and shared.
static func accent(b: Button) -> void:
	_paint(b, "accent")


## Paints button `b` in the team's green (the one to press when it changes the team: Kit.team_button).
static func team(b: Button) -> void:
	_paint(b, "team")


## Paints button `b` in a duel's burgundy with gold letters (DUEL; «Вызвать на дуэль», a challenge's
## «Принять»: Kit.duel_button).
static func duel(b: Button) -> void:
	_paint(b, "duel")


## Button `b` in the theme's own colours again (after accent, arm or succeed).
static func plain(b: Button) -> void:
	_paint(b, "")


static func _paint(b: Button, kind: String) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		if kind == "":
			b.remove_theme_stylebox_override(state)
			continue
		var key := kind + ":" + state
		if not _lit_boxes.has(key):
			_lit_boxes[key] = button(state, kind == "accent", kind == "danger", kind == "good", kind == "team",
				kind == "duel")
		b.add_theme_stylebox_override(state, _lit_boxes[key])
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		if kind == "":
			b.remove_theme_color_override(c)
		else:
			b.add_theme_color_override(c, DUEL_GOLD if kind == "duel" else DARK_INK)
	if kind == "":
		b.remove_theme_color_override("font_disabled_color")
	else:
		b.add_theme_color_override("font_disabled_color", Color(DARK_INK, 0.6))


## Big round-ish touch button: an octagon with cut corners, a light rim along the top
## and a lip of `shade` along the bottom (none when pressed, `fill` darker then).
static func octagon(fill: Color, shade: Color, pressed := false) -> PatchBox:
	# Pressed, what is on it goes down by the lip.
	var box := _nine_patch(24, 9, "octagon_down" if pressed else "octagon", fill, shade,
		Vector4(8, 11, 8, 7) if pressed else Vector4(8, 8, 8, 10))
	# It catches the sun's light on its straight edges, unless pressed (PatchBox.glint).
	box.glint = not pressed
	box.corner_cut = 9.0
	return box


static func label(text := "", color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A square nine-patch `n` px across with `margin` px corners; `content` is the inner
## padding (left, top, right, bottom).
## The pictures of the nine-patches drawn so far, by n, margin, kind and colours.
static var _patches := {}
static var _theme: Theme = null


## What each nine-patch's picture was drawn as: texture -> [kind, fill, edge] (glass_of).
static var _looks := {}


## Whether the whole interface is drawn in the «Стекло» style (the setting `glass_hud`, HudGlass): the
## frames made from now on are glass (_glassed), the theme's too (set_glass).
static var glass := false
## How many times the «Стекло» style was turned on (set_glass): HudGlass sees from it that frames were
## made glass while it was off (the style set from the main menu, before the HUD's own turn).
static var glass_turns := 0


## Turns the «Стекло» style of the frames made from now on on or off, and the theme's frames with it.
static func set_glass(on: bool) -> void:
	if on == glass:
		return
	glass = on
	if on:
		glass_turns += 1
	_well_box = null
	_tinted = {}
	_lit_boxes = {}
	if _theme != null:
		_fill_frames(_theme)


## The wooden frame `box` was made from, if it is glass (glass_of); else `box`.
static func wood_of(box: StyleBox) -> StyleBox:
	return (box as GlassBox).wood if box is GlassBox and (box as GlassBox).wood != null else box


## `box` in glass on a window while the «Стекло» style is on (glass_of), else as it is.
static func _glassed(box: PatchBox) -> PatchBox:
	return glass_of(box, true) if glass else box


## The frame `box` of the wooden style in the «Стекло» style (GlassBox, the setting `glass_hud`):
## panels a window's sheet, buttons clear glass, slots sunken, the coloured ones (the action button,
## a red or a green one) glass of their colour, the round touch buttons round; pressed looks
## pressed. `inside`: drawn on a window, over its sheet rather than the world (the HUD's frames stand
## on the world). A frame of another kind comes back as it is; a glass one for the other place, a copy.
static func glass_of(box: StyleBox, inside := false) -> StyleBox:
	if box is GlassBox:
		var was := box as GlassBox
		if was.inside == inside or was.kind == GlassBox.WINDOW:
			return box
		var copy := was.duplicate() as GlassBox
		copy.inside = inside
		return copy
	if not box is PatchBox:
		return box
	var look: Array = _looks.get((box as PatchBox).texture, [])
	if look.is_empty():
		return box
	var kind: String = look[0]
	var fill: Color = look[1]
	var edge: Color = look[2]
	var g := GlassBox.new()
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		g.set_content_margin(side, box.get_content_margin(side))
	g.modulate_color = (box as PatchBox).modulate_color
	g.notch = (box as PatchBox).notch
	g.inside = inside
	g.wood = box
	var amber := fill.is_equal_approx(ACCENT) or fill.is_equal_approx(ACCENT_DARK)
	var plain := fill.is_equal_approx(BUTTON) or fill.is_equal_approx(BUTTON_HOVER) \
		or fill.is_equal_approx(BUTTON_SHADE)
	match kind:
		"slot":
			g.kind = GlassBox.SUNK_LIT if edge.is_equal_approx(ACCENT) else GlassBox.SUNK
			g.radius = 4.0
		"octagon", "octagon_down":
			g.kind = GlassBox.AMBER if amber else GlassBox.CLEAR
			g.pressed = kind == "octagon_down"
			g.radius = 99.0
		"button":
			g.kind = GlassBox.CLEAR if plain else GlassBox.AMBER
			if not plain and not amber:
				g.tint = fill
			g.pressed = fill.is_equal_approx(BUTTON_SHADE) or fill.is_equal_approx(ACCENT_DARK)
			g.radius = 6.0
		"panel":
			if fill.is_equal_approx(STAGE):
				# The character's stage: a clear pane on the window.
				g.kind = GlassBox.CLEAR
			elif inside and fill.a > 0.8:
				# A window's panel: its sheet, standing on the world itself.
				g.kind = GlassBox.WINDOW
				g.inside = false
			# The see-through helper's frame (frame) pressed shades its inside more.
			g.pressed = fill.a > 0.3 and fill.a < 0.5
			g.radius = 7.0
		_:
			return box
	return g


## `box` catching the sun's or the moon's light (PatchBox.glint, UiLight).
static func _lit(box: PatchBox) -> PatchBox:
	box.glint = true
	return box


static func _nine_patch(n: int, margin: int, kind: String, fill: Color, edge: Color, content: Vector4) -> PatchBox:
	# The picture is drawn once per look and shared; the box is new each time, since
	# callers change its margins, centre and tint.
	var key := "%d:%d:%s:%d:%d" % [n, margin, kind, fill.to_rgba32(), edge.to_rgba32()]
	var tex: Texture2D = _patches.get(key)
	if tex == null:
		var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				img.set_pixel(x, y, _pixel(kind, x, y, n, fill, edge))
		tex = UiAtlas.add(img)
		_patches[key] = tex
		_looks[tex] = [kind, fill, edge]
	var box := PatchBox.new()
	box.texture = tex
	box.texture_margin_left = margin
	box.texture_margin_top = margin
	box.texture_margin_right = margin
	box.texture_margin_bottom = margin
	box.content_margin_left = content.x
	box.content_margin_top = content.y
	box.content_margin_right = content.z
	box.content_margin_bottom = content.w
	return box


## Colour of one pixel of a nine-patch. For buttons `edge` is the shade along the bottom.
static func _pixel(kind: String, x: int, y: int, n: int, fill: Color, edge: Color) -> Color:
	var d := mini(mini(x, y), mini(n - 1 - x, n - 1 - y))
	match kind:
		"panel":
			if d < 2:
				return edge
			return HIGHLIGHT if d < 4 else fill
		"slot":
			if d < 2:
				return edge
			if edge == EDGE and (x < 4 or y < 4):
				return WELL_SHADE
			return fill
		"balloon":
			var bx := mini(x, n - 1 - x)
			var by := mini(y, n - 1 - y)
			if bx + by < 2:
				return Color(0, 0, 0, 0)
			if bx == 0 or by == 0 or bx + by == 2:
				return edge
			return fill
		"button":
			if d < 2:
				return EDGE
			return edge if y >= n - 4 else fill
		"glass":
			return edge if d < 2 else fill
		"octagon", "octagon_down":
			var cx := mini(x, n - 1 - x)
			var cy := mini(y, n - 1 - y)
			if cx + cy < 7:
				return Color(0, 0, 0, 0)
			if cx + cy < 9 or cx < 2 or cy < 2:
				return EDGE
			if kind == "octagon_down":
				return edge.darkened(0.15) if y < 4 or cx + cy < 11 and y < n / 2 else edge
			if y >= n - 5:
				return edge
			if y < 4 or cx + cy < 11 and y < n / 2:
				return fill.lightened(0.3)
			return fill
	return fill
