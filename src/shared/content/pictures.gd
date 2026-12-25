extends RefCounted
## The pixels of the game's own pictures, read by the processor alone. An exported game holds a PNG only as its import made
## it, and a texture loaded from that gives its image back from the graphics card, for which a phone's browser waits 10-25
## ms a picture; a start reads some four hundred of them (the interface's, the figure's, the materials', the plants').

## Where the editor's imports lie, and how one's file begins: a mark of 4 bytes, eight numbers (its version, size and
## flags), then how the picture is packed (PNG, WEBP; else for the graphics card), its size, its mipmaps and format, how
## many bytes it takes and the bytes (CompressedTexture2D::load_image_from_file, Godot 4.5.1).
const IMPORTED := "res://.godot/imported/%s-%s.ctex"
const MARK := "GST2"
const PACKED_AT := 36
const FORMAT_AT := 48
const PNG := 1
const WEBP := 2


## The image in the import of picture `path` (res://…), null where there is none or it is packed for the graphics card.
static func imported(path: String) -> Image:
	var f := FileAccess.open(IMPORTED % [path.get_file(), path.md5_text()], FileAccess.READ)
	if f == null or f.get_buffer(MARK.length()).get_string_from_ascii() != MARK:
		return null
	f.seek(PACKED_AT)
	var packed := f.get_32()
	f.seek(FORMAT_AT)
	var format := f.get_32()
	var img := Image.new()
	if packed == WEBP:
		img.load_webp_from_buffer(f.get_buffer(f.get_32()))
	elif packed == PNG:
		img.load_png_from_buffer(f.get_buffer(f.get_32()))
	if img.is_empty():
		return null
	if img.get_format() != format:
		img.convert(format)
	return img


## The image of `texture`: of one loaded from a picture of the game's own its import's, else read back from it.
static func image_of(texture: Texture2D) -> Image:
	var at := texture.resource_path
	var img := imported(at) if at.begins_with("res://") and not at.contains("::") else null
	if img == null:
		img = texture.get_image()
	return img
