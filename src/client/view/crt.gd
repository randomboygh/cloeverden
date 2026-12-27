extends RefCounted
## The retro looks of the world picture, three settings of «Графика»: the screen effect
## («Эффект экрана», LOOKS: soft and old tube, tape): scanlines with interlace, the glow
## of bright pixels, the colour channels a little apart, the curve of the tube, dark
## corners, flicker and the phosphor stripes; the palette («Палитра», PALETTES: NES, 1 bit,
## CGA, lilac): the colours brought to a small palette with ordered dithering; and the pixel's
## size («Размер пикселя», PIXELS: 1×, 2×, 4×). Any mix of them works. They run in the
## colour grade's pass (shaders/grade.gdshader, the `crt_*` and `retro*` uniforms), so they
## cost no pass of their own; the interface stays sharp over them. The LCD looks (LCD) are drawn in passes of their own.

## The looks, by the setting's index (0 is off): scanline darkness and how many on the
## screen's height, the alternate rows darkened by turns (interlace), the glow's
## strength and the brightness it starts at, the channels' offset (a share of the
## screen's width), the curve, the dark corners, the flicker and the stripes' darkness;
## then the bright bar rolling down, and the tape's (VHS) rows jittering sideways (a
## share of the width), colour smeared along the rows (a share of the width), the torn
## band of interference near the bottom and noise. Missing ones are 0.
const LOOKS := [
	{},
	{"scan": 0.12, "lines": 600.0, "interlace": 0.04, "glow": 0.4, "threshold": 0.7, "rgb": 0.0005,
		"curve": 0.01, "vignette": 0.15, "flicker": 0.005, "mask": 0.08},
	{"scan": 0.35, "lines": 400.0, "interlace": 0.12, "glow": 1.0, "threshold": 0.55, "rgb": 0.002,
		"curve": 0.05, "vignette": 0.4, "flicker": 0.025, "mask": 0.2, "roll": 0.08},
	{"scan": 0.1, "lines": 480.0, "interlace": 0.04, "glow": 0.5, "threshold": 0.65, "rgb": 0.0015,
		"curve": 0.02, "vignette": 0.3, "flicker": 0.01, "mask": 0.0, "jitter": 0.0012, "bleed": 0.004,
		"band": 1.0, "noise": 0.03},
	{"lcd": true}, {"lcd": true, "inverted": true}, {"lcd": true, "lilac": true},
]
## The first of the LCD looks in LOOKS: the world in ink of one colour on the glass of another, as on a pocket game's
## screen (the user's pick 2026-12-26), and the same inverted. The 3D shaders draw flat tones for them (the global
## `aod_flat` at LCD_FLAT, lcd_look in common.gdshaderinc), lcd_ink.gdshader makes them ink and paper and lcd.gdshader
## paints those on the screen (CameraRig.set_look). The palettes, the big pixels and the tube have no part in them.
const LCD := 4
const LCD_FLAT := 2.0
## The last of them, the ink drawing: the same outlines and dots in the lilac palette (RETRO_LILAC), on cream paper by day and
## violet in the dark, with the player in black (the user's pick 2026-12-27).
const INK_DRAWING := 6
## The inverted look is dark by day; where less of the sky's light comes than LCD_NIGHT.x (a night, a cave) it is the plain
## look, dark there of itself with the lamps shining, and again inverted over LCD_NIGHT.y (the user's pick 2026-12-26).
const LCD_NIGHT := Vector2(0.2, 0.3)
## Chromatic aberration (setting «Хроматические аберрации», grade.gdshader `chroma`): how many of the picture's
## pixels red and blue stand apart sideways over the whole picture (read filtered, so half a pixel is a blend), and
## how many more outwards in a corner (the user's numbers 2026-12-22: 0.5 in the middle, 3 at the edge). Works with or without a look.
const CHROMA := Vector2(0.5, 2.5)
## How strong the soft glow (setting «Мягкое свечение», by its index: off, weak, strong; the user's picks
## 2026-12-22) is: the blur and glow of strong drink, faint.
const SOFT_GLOWS := [0.0, 0.3, 0.6]
## The palettes, by the setting's index (`retro` in grade.gdshader, 0 none): the NES's
## (55 colours, looked up in NES_LUT), black and white with the greys dithered, CGA
## (black, cyan, magenta, white), and the lilac one (six tones by how light a pixel is, from black through violet and lilac
## to cream; the user's picture 2026-12-27).
const PALETTES := ["none", "nes", "1bit", "cga", "lilac"]
const RETRO_NES := 1
const RETRO_1BIT := 2
const RETRO_CGA := 3
const RETRO_LILAC := 4
## The pixel's size, by the setting's index: how many pixels of the picture make one.
const PIXELS := [1, 2, 4]
const NES_LUT := preload("res://assets/nes_lut.png")
const PARAMS := ["scan", "lines", "interlace", "glow", "threshold", "rgb", "curve", "vignette", "flicker",
	"mask", "roll", "jitter", "bleed", "band", "noise"]


## Sets look `i` (an index into LOOKS), palette `palette` (into PALETTES) and the
## pixel's size `pixel` (into PIXELS) on the grade material `mat`, whose `crt_view` is the
## linear-filtered world picture the glow, the big pixels and the menu's blur read (`tex`).
static func apply(mat: ShaderMaterial, i: int, palette: int, pixel: int, tex: Texture2D) -> void:
	var look: Dictionary = LOOKS[clampi(i, 0, LOOKS.size() - 1)]
	var retro := clampi(palette, 0, PALETTES.size() - 1)
	var px: int = PIXELS[clampi(pixel, 0, PIXELS.size() - 1)]
	mat.set_shader_parameter("retro", retro)
	mat.set_shader_parameter("retro_px", float(px))
	mat.set_shader_parameter("retro_lut", NES_LUT if retro == RETRO_NES else null)
	var tube := not look.is_empty() and not is_lcd(i)
	mat.set_shader_parameter("crt_on", tube)
	# Always bound: the blur behind a system menu reads it too (CameraRig.ease_menu_blur).
	mat.set_shader_parameter("crt_view", tex)
	if not tube:
		return
	for k in PARAMS:
		mat.set_shader_parameter("crt_" + k, look.get(k, 0.0))


## Whether look `i` (an index into LOOKS) is one of the LCD's.
static func is_lcd(i: int) -> bool:
	return i >= LCD and i < LOOKS.size()


## Whether look `i` is the ink drawing in the lilac palette.
static func is_lilac(i: int) -> bool:
	return is_lcd(i) and LOOKS[i].get("lilac", false)


## Whether look `i` is drawn inverted where `sky` (0..1) of the sky's light comes, being so (`now`) or not a frame ago.
static func lcd_inverted(i: int, sky: float, now: bool) -> bool:
	return is_lcd(i) and LOOKS[i].get("inverted", false) and sky > (LCD_NIGHT.x if now else LCD_NIGHT.y)


## Turns the chromatic aberration (CHROMA) on or off on the grade material `mat`.
static func set_chroma(mat: ShaderMaterial, on: bool) -> void:
	mat.set_shader_parameter("chroma", CHROMA if on else Vector2.ZERO)


## Sets the soft glow `i` (an index into SOFT_GLOWS, grade.gdshader `soft_glow`) on the grade material `mat`.
static func set_glow(mat: ShaderMaterial, i: int) -> void:
	mat.set_shader_parameter("soft_glow", SOFT_GLOWS[clampi(i, 0, SOFT_GLOWS.size() - 1)])


## Where the picture lies on the screen this frame, for the curve: the screen's size,
## and the container's top left corner and scale (its position moves by a fraction of
## a pixel as the camera glides). `field` is which rows interlace darkens (by frames).
static func frame(mat: ShaderMaterial, screen: Vector2, corner: Vector2, scale: float, field: int) -> void:
	mat.set_shader_parameter("crt_screen", Vector4(screen.x, screen.y, corner.x, corner.y))
	mat.set_shader_parameter("crt_scale", scale)
	mat.set_shader_parameter("crt_field", float(field & 1))
