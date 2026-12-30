extends RefCounted
## What the player makes in the editors of the main menu (page «Редакторы», MenuPages), where no world is loaded:
## pictures (PaintDesk), melodies (MusicDesk) and books (BookDesk). They are kept on the device apart from every
## world, as the copies of buildings are (BuildCopies): a work made at rest is taken into any world by the button
## of the painter's, the music's and the book's windows there (WorksWindow), and one made in a world is put here.
## Taking one in costs what painting it by hand would: the server is asked the same way.
##
## user://works.json, a list a kind, the oldest first, plain data each:
## - `pictures`: {"item": the canvas it is painted for, "text": the picture (Picture)};
## - `melodies`: a melody (Melody.clean);
## - `books`: {"cover": its dye ("" its own), "title", "body", "picture"} (Books).
## Until the player keeps or deletes one of a kind, its list is what the mods come with (`presets`): the pictures
## canvases are made with, their melodies, the sample books. A picture of a canvas no mod has now is kept in the
## file and not shown.

const Journal := preload("res://src/shared/log/journal.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const Melody := preload("res://src/shared/game/people/melody.gd")
const Music := preload("res://src/shared/game/people/music.gd")
const Books := preload("res://src/shared/game/people/books.gd")

const PATH := "user://works.json"
const PICTURES := "pictures"
const MELODIES := "melodies"
const BOOKS := "books"
## The most works kept of each kind.
const MOST := {PICTURES: 100, MELODIES: Melody.MOST_MELODIES, BOOKS: 40}
## The fields of a work, texts all (a melody has its own rules, Melody.clean).
const FIELDS := {PICTURES: ["item", "text"], BOOKS: ["cover", "title", "body", "picture"]}

## The tests' own file.
static var path := PATH


## The works of `kind`, the oldest first; the presets when the file is missing or broken. What a picture's or a
## book's texts say is made safe where they are shown and opened (Picture.read, Books.make), not here: cleaning a
## hundred pictures at every look would be felt on a phone.
static func list(kind: String) -> Array:
	var all := _read(path)
	if not all.get(kind) is Array:
		return presets(kind)
	if kind == MELODIES:
		return Music.kept(all[kind])
	var out := []
	for w: Variant in all[kind]:
		if w is Dictionary and out.size() < int(MOST[kind]):
			var work := {}
			for field: String in FIELDS[kind]:
				work[field] = str(w.get(field, ""))
			out.append(work)
	return out


## What the mods come with of `kind`: the melodies a new character finds, the picture every canvas is made with
## (the small ones last, so the large stand first in the window), the sample books in the player's language.
static func presets(kind: String) -> Array:
	match kind:
		MELODIES:
			return Music.presets()
		BOOKS:
			return Books.samples().map(func(b: Dictionary) -> Dictionary: return clean_work(BOOKS, {"cover": b.cover,
				"title": Lang.t(b.title), "body": Lang.t(b.body), "picture": b.picture}))
	var out := []
	for id in canvases():
		var made := Picture.made(id)
		if made.length() > 1:
			out.append({"item": id, "text": made})
	return out


## Every canvas to paint on, the smallest first: a rug once (the one laid on the floor, not its hung twin), no book.
static func canvases() -> Array[String]:
	var out: Array[String] = []
	for id: String in Items.IDS:
		if Picture.is_canvas(id) and not Picture.is_mosaic(id) and not Books.any_book(id) and (not Picture.is_rug(id) or Picture.lies(id)):
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool:
		var p := Picture.size_of(a)
		var q := Picture.size_of(b)
		return p.x * p.y < q.x * q.y or p.x * p.y == q.x * q.y and p.x > q.x)
	return out


## Keeps `work` in place `i` of `kind`, or as a new one past the last; the place it has, -1 when it is no work, there
## is no room for one more or the file cannot be written.
static func put(kind: String, i: int, work: Dictionary) -> int:
	var clean := clean_work(kind, work)
	if clean.is_empty():
		return -1
	var works := list(kind)
	i = clampi(i, 0, works.size())
	if i == works.size():
		if i >= int(MOST[kind]):
			return -1
		works.append(clean)
	else:
		works[i] = clean
	return i if _keep(kind, works) else -1


## Takes work `i` of `kind` away.
static func remove(kind: String, i: int) -> void:
	var works := list(kind)
	if i >= 0 and i < works.size():
		works.remove_at(i)
		_keep(kind, works)


## The works of the file at `file` and those of another such file, `bytes` (a device's saves taken in, SavesFile),
## together as a file: the other's that are not here after these, no more of a kind than MOST. A kind neither holds
## stays out: its presets are shown.
static func joined(file: String, bytes: PackedByteArray) -> PackedByteArray:
	var here := _read(file)
	var json := JSON.new()
	var theirs: Dictionary = json.data if json.parse(bytes.get_string_from_utf8()) == OK and json.data is Dictionary else {}
	for kind: String in MOST:
		if not theirs.get(kind) is Array:
			continue
		var works: Array = here[kind] if here.get(kind) is Array else []
		for w: Variant in theirs[kind]:
			if w is Dictionary and works.size() < int(MOST[kind]) and not works.has(w):
				works.append(w)
		here[kind] = works
	return JSON.stringify(here, "\t").to_utf8_buffer()


## `work` as the file keeps it: only its known fields, each made safe as the server would; {} when it is none.
static func clean_work(kind: String, work: Dictionary) -> Dictionary:
	match kind:
		PICTURES:
			var item := str(work.get("item", ""))
			if not Items.has(item) or not Picture.is_canvas(item):
				return {}
			# A rug hung on a wall is the rug it is taken down as.
			var lies: String = Items.get_item(item).get("lies_as", "")
			item = lies if lies != "" and Items.has(lies) else item
			return {"item": item, "text": Picture.clean(item, str(work.get("text", "")))}
		MELODIES:
			var m: Variant = Melody.clean(work)
			return m if m is Dictionary and not Melody.blank_one(m) else {}
		BOOKS:
			var b := Books.read(Books.make(Books.written_item(), str(work.get("cover", "")), 0, "", str(work.get("title", "")),
				str(work.get("body", "")), str(work.get("picture", ""))))
			return {"cover": b.cover, "title": b.title, "body": Books.text_of(b), "picture": b.picture}
	return {}


## Whether `work` is nothing yet: a canvas with no paint on it, a melody with no name and no note, a book with no
## title, word, drawing or dye.
static func bare(kind: String, work: Dictionary) -> bool:
	match kind:
		PICTURES:
			return Picture.dyes_used(str(work.get("item", "")), str(work.get("text", ""))).is_empty()
		MELODIES:
			var m: Variant = Melody.clean(work)
			return not m is Dictionary or Melody.blank_one(m)
	return FIELDS[BOOKS].all(func(field: String) -> bool: return str(work.get(field, "")).strip_edges() == "")


static func _read(file: String) -> Dictionary:
	var all := WorldStore.read_json_at(file)
	if all.is_empty() and FileAccess.file_exists(file):
		Journal.warn("ui", "the works of the editors could not be read: %s" % file)
	return all


static func _keep(kind: String, works: Array) -> bool:
	var all := _read(path)
	all[kind] = works
	if WorldStore.write_json_at(path, all):
		return true
	Journal.warn("ui", "the works of the editors could not be written: %s" % path)
	return false
