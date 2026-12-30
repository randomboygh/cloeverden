extends RefCounted
## A melody (Melody) as a short text: what a music box keeps as its slot's words in a bag and in its table's record
## (MusicBoxes). Nothing of it is lost; the notes come back in the order of their steps. The text is base64 of the numbers
## laid out one kind after another (so that they pack well) and deflated. Only the server packs one; what a save or a server
## holds is read within bounds and cleaned (Melody.clean), {} for a text that is no melody.

const Melody := preload("res://src/shared/game/people/melody.gd")

## The longest text of a melody (a bag's slot keeps no longer one, Inventory.TEXT_MOST), and the most bytes one unpacks to.
const MOST_TEXT := 2900
const MOST_BYTES := 32768
## The first byte: the layout.
const LAYOUT := 1
## The bytes of a note: its steps after the note before it and its length (two each), its row, its sign and loudness.
const NOTE_BYTES := 6
## The melodies read last, by their text: a box's are asked for each frame and with every change of its table.
const KEPT := 32
static var _read := {}


## Melody `m` as text, "" for one too long to be kept so.
static func pack(m: Dictionary) -> String:
	var bytes := StreamPeerBuffer.new()
	bytes.put_u8(LAYOUT)
	bytes.put_utf8_string(m.title)
	bytes.put_double(m.beat)
	bytes.put_u16(m.steps)
	for t in Melody.TRACKS.size():
		var notes: Array = m.tracks.get(Melody.TRACKS[t], []).duplicate()
		if notes.is_empty():
			continue
		notes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or a[0] == b[0] and a[1] < b[1])
		bytes.put_u8(t)
		bytes.put_u16(notes.size())
		var columns: Array[PackedByteArray] = []
		for c in NOTE_BYTES:
			columns.append(PackedByteArray())
		var step := 0
		for n: Array in notes:
			var after: int = int(n[0]) - step
			step = int(n[0])
			var row := [after & 255, after >> 8, int(n[2]) & 255, int(n[2]) >> 8, int(n[1]) - Melody.LOWEST_ROW,
				Melody.sign_of(n) + 1 + Melody.loud_of(n) * 4]
			for c in NOTE_BYTES:
				columns[c].append(row[c])
		for c in columns:
			bytes.put_data(c)
	if bytes.get_size() > MOST_BYTES:
		return ""
	var text := Marshalls.raw_to_base64(bytes.data_array.compress(FileAccess.COMPRESSION_DEFLATE))
	return text if text.length() <= MOST_TEXT else ""


## The melody of text `text`, {} for none. The same dictionary each time: not to be changed.
static func read(text: String) -> Dictionary:
	if text == "" or text.length() > MOST_TEXT:
		return {}
	if not _read.has(text):
		if _read.size() >= KEPT:
			_read.erase(_read.keys()[0])
		_read[text] = _unpack(text)
	return _read[text]


static func _unpack(text: String) -> Dictionary:
	# (Read by hand first: the engine says an error for a text that is no base64.)
	for i in text.length():
		var c := text.unicode_at(i)
		if not (c >= 65 and c <= 90 or c >= 97 and c <= 122 or c >= 47 and c <= 57 or c == 43 or c == 61 and i >= text.length() - 2):
			return {}
	if text.length() % 4 != 0:
		return {}
	var raw := Marshalls.base64_to_raw(text).decompress_dynamic(MOST_BYTES, FileAccess.COMPRESSION_DEFLATE)
	var bytes := StreamPeerBuffer.new()
	bytes.data_array = raw
	if raw.size() < 15 or bytes.get_u8() != LAYOUT:
		return {}
	var letters := bytes.get_u32()
	if letters > Melody.MOST_KEY * 4 or bytes.get_available_bytes() < letters + 10:
		return {}
	var title := bytes.get_utf8_string(letters) if letters > 0 else ""
	var m := {"title": title, "beat": bytes.get_double(), "steps": bytes.get_u16(), "tracks": {}}
	if not is_finite(m.beat):
		return {}
	while bytes.get_available_bytes() >= 3:
		var t := bytes.get_u8()
		var many := bytes.get_u16()
		if t >= Melody.TRACKS.size() or bytes.get_available_bytes() < many * NOTE_BYTES:
			return {}
		var d: PackedByteArray = bytes.get_data(many * NOTE_BYTES)[1]
		var notes := []
		var step := 0
		for i in many:
			step += d[i] + d[many + i] * 256
			var last := d[many * 5 + i]
			notes.append([step, d[many * 4 + i] + Melody.LOWEST_ROW, d[many * 2 + i] + d[many * 3 + i] * 256, (last & 3) - 1, last >> 2])
		m.tracks[Melody.TRACKS[t]] = notes
	return Melody.clean(m)
