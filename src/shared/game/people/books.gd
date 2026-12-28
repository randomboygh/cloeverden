extends RefCounted
## Books of one's own (backlog 2г item 27, user's picks 2026-12-17: 1А 2В+А 3В 4А 5А). A blank book (an item
## with `writes_to`, the "Books" bundle of "Tools", its cover dyed like cloth) held in the bag is written in a
## window of its own: a title, a text and one page drawn with the dyes' shades as a canvas is painted (a map,
## Picture). Written, it is the item its `writes_to` names (`book`), kept in the bag as a slot's text
## (Inventory.text_of), with who wrote it first: whoever holds it in the bag may write on in it (and sign it).
## Set on a bookcase (an item with `book_spots`, Placed.shelve) it stands there as a spine in its cover's
## colour; anyone near reads it there, whoever may build there takes it back (Placed.unshelve).
##
## A book's text: its fields joined by SEP (a control mark no typed text keeps, Protocol.clean_text): the
## cover's dye id ("" its own colours), the writer's player number, the writer's name, the title, the text
## (lines joined by "\n") and the page's picture (Picture text of the book's item, its `canvas_width` ×
## `canvas_height`). What does not read (an old or a broken text) reads as empty fields.
## A rule of the server: it takes the one acting as `who`; what changes is told by the bag's own signal.

const Items := preload("res://src/shared/content/items.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")

## Between the fields of a book's text; between the parts of its text, and the fields of a part.
const SEP := "\u001e"
const PART := "\u001d"
const PART_MARK := "\u001f"
## The fields of a book's text, in their order.
const FIELDS := ["cover", "by", "author", "title", "body", "picture"]
## Letters a title keeps; a writer's name; the text; lines of the text.
const TITLE_MOST := 32
const AUTHOR_MOST := 24
const BODY_MOST := 1200
const LINES_MOST := 60
## Who wrote the sample books (Books.samples): the game itself.
const GAME_AUTHOR := "Cloeverden"
## Writers' parts a book holds at most.
const PARTS_MOST := 8
## The longest text a book can be (its fields, the largest picture): the bag keeps this much
## of a slot's text (Inventory.TEXT_MOST).
const MOST_TEXT := 2900


## Whether item `id` is a blank book: written, it becomes its `writes_to`.
static func is_blank(id: String) -> bool:
	return id != "" and Items.get_item(id).get("writes_to", "") != ""


## Whether item `id` is a written book (`book`).
static func is_book(id: String) -> bool:
	return id != "" and Items.get_item(id).get("book", false)


## The item a written book is (the first with `book`), "" with the "Books" bundle off: what a book taken off
## a bookcase goes into the bag as.
static func written_item() -> String:
	for id: String in Items.IDS:
		if is_book(id):
			return id
	return ""


## The sample books every bookcase shows (the written book's `book_samples`, user 2026-12-17): book texts as
## Books.read gives them (the title and the text keys, Lang.t them), by the game itself (`by` -1, author
## GAME_AUTHOR, user 2026-12-17), read only.
static func samples() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var item := written_item()
	if item == "":
		return out
	for e: Dictionary in Items.get_item(item).get("book_samples", []):
		var dye: String = Items.canon(str(e.get("cover", "")))
		out.append({"cover": Items.get_item(dye).id if dye != "" and Items.is_dye(dye) else "", "by": -1, "author": GAME_AUTHOR,
			"title": str(e.get("title", "")), "body": str(e.get("description", "")),
			"picture": Picture.clean(item, str(e.get("picture", "")))})
	return out


## Whether item `id` is a book, blank or written.
static func any_book(id: String) -> bool:
	return is_blank(id) or is_book(id)


## Book text `text` read: {"cover", "by" (an int, -1 none), "author", "title", "body", "picture"}.
static func read(text: String) -> Dictionary:
	var parts := text.split(SEP)
	var d := {}
	for i in FIELDS.size():
		d[FIELDS[i]] = parts[i] if i < parts.size() else ""
	d.by = int(d.by) if str(d.by).is_valid_int() else -1
	return d


## The text of a book of dye `cover`, written by player `by` named `author`, titled `title`, saying `body` (one
## part, theirs), with the page `picture` (Picture text of book item `item`): each made safe and cut
## (clean_title, clean_body, Picture.clean).
static func make(item: String, cover: String, by: int, author: String, title: String, body: String, picture: String) -> String:
	return make_parts(item, cover, by, author, title, [{"by": by, "author": author, "text": body}], picture)


## The text of a book whose text is `parts` (as parts_of gives them), the rest as `make`.
static func make_parts(item: String, cover: String, by: int, author: String, title: String, parts: Array, picture: String) -> String:
	var dye: String = Items.get_item(Items.canon(cover)).id if cover != "" and Items.is_dye(Items.canon(cover)) else ""
	return SEP.join(PackedStringArray([dye, str(maxi(by, 0)), Protocol.clean_text(author, AUTHOR_MOST),
		clean_title(title), join_parts(parts), Picture.clean(item, picture.left(Picture.MOST_TEXT))]))


## Book text `text` with player `to` for its author and the writer of its parts wherever one of the numbers `from` is
## (one player's under another number, OwnPlayer).
static func signed_anew(text: String, from: Array, to: int) -> String:
	var f := text.split(SEP)
	var author := FIELDS.find("by")
	var body := FIELDS.find("body")
	if f.size() <= body:
		return text
	if f[author].is_valid_int() and int(f[author]) in from:
		f[author] = str(to)
	var parts := f[body].split(PART)
	for i in parts.size():
		var by := parts[i].get_slice(PART_MARK, 0)
		if PART_MARK in parts[i] and by.is_valid_int() and int(by) in from:
			parts[i] = str(to) + parts[i].substr(by.length())
	f[body] = PART.join(parts)
	return SEP.join(f)


## The parts of book `b`'s text (read), in order: [{"by", "author", "text"}], each a writer's own (user
## 2026-12-17: whoever holds the book writes on in a part of their own, changes only that one, and the book's
## author may take any part away). A text of no marks is one part, the author's. Empty parts are dropped.
static func parts_of(b: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var body: String = b.get("body", "")
	if body == "":
		return out
	if not PART_MARK in body:
		out.append({"by": int(b.get("by", -1)), "author": str(b.get("author", "")), "text": body})
		return out
	for part in body.split(PART):
		var f := part.split(PART_MARK)
		if f.size() == 3 and f[2] != "":
			out.append({"by": int(f[0]) if f[0].is_valid_int() else -1, "author": f[1], "text": f[2]})
	return out


## Parts `parts` as a book's text keeps them, each made safe and cut: PARTS_MOST of them, BODY_MOST letters in
## all (the later parts cut first), empty ones dropped.
static func join_parts(parts: Array) -> String:
	var out: PackedStringArray = []
	var left := BODY_MOST
	for p: Dictionary in parts:
		if out.size() >= PARTS_MOST or left <= 0:
			break
		var text := clean_body(str(p.get("text", "")), left)
		if text == "":
			continue
		left -= text.length()
		out.append(PART_MARK.join(PackedStringArray([str(maxi(int(p.get("by", 0)), 0)),
			Protocol.clean_text(str(p.get("author", "")), AUTHOR_MOST), text])))
	return PART.join(out)


## The whole text of book `b` as one (its parts one after another, a blank line between).
static func text_of(b: Dictionary) -> String:
	return "\n\n".join(parts_of(b).map(func(p: Dictionary) -> String: return p.text))


## A title as a book keeps it: one line made safe (Protocol.clean_text), TITLE_MOST letters.
static func clean_title(title: String) -> String:
	return Protocol.clean_text(title.left(TITLE_MOST * 4), TITLE_MOST)


## A text as a book keeps it: each line made safe (Protocol.clean_text: no control or hiding marks, spaces
## run together), at most LINES_MOST lines and BODY_MOST letters in all, the empty lines at the end dropped.
static func clean_body(body: String, most := BODY_MOST) -> String:
	var lines: Array[String] = []
	var left := mini(most, BODY_MOST)
	for line in body.left(BODY_MOST * 4).split("\n"):
		if lines.size() >= LINES_MOST or left <= 0:
			break
		var clean := Protocol.clean_text(line, left)
		lines.append(clean)
		left -= clean.length() + 1
	while not lines.is_empty() and lines[-1] == "":
		lines.pop_back()
	return "\n".join(lines)


## The cover's dye of book stack `s` (a slot's array): a blank book's dye (Inventory.dye_of), a written
## one's `cover`; "" its own colours.
static func cover_of(s) -> String:
	if s == null:
		return ""
	if is_book(s[0]):
		return read(Inventory.text_of(s)).cover
	return Inventory.dye_of(s)


## The three colours (light, middle, dark) of a cover of dye `cover` on book item `item`: the dye's shades, or
## the item's own `cover` colours for "" (a brown leather when it has none).
static func cover_colours(item: String, cover: String) -> Array[Color]:
	var out: Array[Color] = []
	var from: Array = Items.dye_shades(cover) if cover != "" and Items.is_dye(cover) else Items.get_item(item).get("cover", [])
	for c in from:
		out.append(Color(c))
	if out.size() != 3:
		out.assign([Color("#bc7e48"), Color("#965a30"), Color("#6e3c20")])
	return out


## The title of book stack `s` to show ("" for a blank one or one untitled).
static func title_of(s) -> String:
	return read(Inventory.text_of(s)).title if s != null and is_book(s[0]) else ""


## Whether `who` may write in book stack `s` (in their bag): any book, blank or written (user's pick
## 2026-12-17: whoever holds it, so several players write one book and sign it; its first writer stays its
## author).
static func may_write(_who, s) -> bool:
	return s != null and any_book(s[0])


static func _id(who) -> int:
	var id: Variant = who.get("id") if who != null else null
	return int(id) if id is int else 0


## `who` writes in the book in slot `i` of their bag: their own part of its text `body` (parts_of: theirs is
## changed, or added at the end; empty, it goes), and, if they are its author (who wrote it first) or the book
## is blank, title `title` and the page `picture` (its Picture text; for a book of the same picture, nothing is
## paid), the cover's dye `new_cover` (a String: "" its own colours; free, as a painting's frame) and the parts of the
## writers numbered in `drop` taken away. A blank book (one off its stack) becomes
## a written one by `who`, its cover the blank's dye. A part's letters are what the others' leave of
## BODY_MOST; a book holds PARTS_MOST parts (one more is told `[book_is_full]`). Each dye the new page paints
## with and the old one did not costs a portion from the bag (as a canvas, Placed.paint): nothing changes when
## one is missing, and they are told which. True if the book says it.
static func write(who, i: int, title: String, body: String, picture: String, drop: Array = [], new_cover: Variant = null) -> bool:
	var inv = who.get("inventory") if who != null else null
	if inv == null or i < 0 or i >= inv.slots.size():
		return false
	var s = inv.slots[i]
	if not may_write(who, s):
		return false
	var item: String = Items.get_item(Items.get_item(s[0]).writes_to).id if is_blank(s[0]) else s[0]
	var me := _id(who)
	var name: String = str(who.get("player_name")) if who.get("player_name") != null else ""
	var old := read(Inventory.text_of(s)) if is_book(s[0]) else {"picture": "", "title": "", "by": me, "author": name, "body": ""}
	var owner: bool = old.by == me
	var cover := cover_of(s)
	if owner and new_cover is String and (new_cover == "" or Items.is_dye(Items.canon(new_cover))):
		cover = Items.get_item(Items.canon(new_cover)).id if new_cover != "" else ""
	var clean: String = Picture.clean(item, picture.left(Picture.MOST_TEXT)) if owner else old.picture
	var due: PackedStringArray = []
	var had := Picture.dyes_used(item, old.picture)
	for dye in Picture.dyes_used(item, clean):
		if not dye in had:
			due.append(dye)
	for dye in due:
		if inv.count(dye) < 1:
			who.nag("book", Lang.line("[paint_needs_dye]", [Items.title(dye)]))
			return false
	var parts: Variant = with_part(who, old, body, drop if owner else [])
	if parts == null:
		return false
	var text := make_parts(item, cover, old.by, old.author, title if owner else old.title, parts, clean)
	if is_book(s[0]) and text == Inventory.text_of(s):
		return true
	for dye in due:
		inv.remove(dye, 1)
	if is_blank(s[0]):
		var one = inv.use_slot(i, 1)
		if one == null:
			return false
		if inv.slots[i] == null:
			inv.slots[i] = Inventory.stack(item, 1, 0, null, Inventory.quality(one), text)
			inv.changed.emit()
		else:
			Inventory.give_or_lay(who, item, 1, 0, Inventory.quality(one), text)
		return true
	inv.slots[i] = Inventory.stack(item, 1, 0, null, Inventory.quality(s), text)
	inv.changed.emit()
	return true


## `who` copies the written book whose text is `text` onto a blank book of their bag (the first one: it is used
## up): the copy is a written book of the same text, so the same cover, author, parts and page (backlog 2о item 3).
## Nothing is paid but the blank book; without one they are told `[book_copy_needs_blank]`. True if it is made.
static func copy(who, text: String) -> bool:
	var inv = who.get("inventory") if who != null else null
	var item := written_item()
	if inv == null or item == "" or text == "":
		return false
	for i in inv.slots.size():
		var s = inv.slots[i]
		if s != null and is_blank(s[0]):
			var one = inv.use_slot(i, 1)
			if one == null:
				return false
			Inventory.give_or_lay(who, item, 1, 0, Inventory.quality(one), text)
			return true
	who.nag("book", "[book_copy_needs_blank]")
	return false


## `who` copies the written book in slot `i` of their bag (Books.copy).
static func copy_slot(who, i: int) -> bool:
	var inv = who.get("inventory") if who != null else null
	if inv == null or i < 0 or i >= inv.slots.size() or inv.slots[i] == null or not is_book(inv.slots[i][0]):
		return false
	return copy(who, Inventory.text_of(inv.slots[i]))


## The parts of book `old` (read) with `who`'s own part made `body` (changed, or added at the end; empty, it
## goes) and the parts of the other writers numbered in `drop` taken away; its letters are what the others'
## leave of BODY_MOST. Null when it would be one part more than PARTS_MOST (`who` is told `[book_is_full]`).
static func with_part(who, old: Dictionary, body: String, drop: Array = []) -> Variant:
	var me := _id(who)
	var name: String = str(who.get("player_name")) if who.get("player_name") != null else ""
	var parts: Array[Dictionary] = []
	var others := 0
	var mine := -1
	for p in parts_of(old):
		if p.by != me and p.by in drop:
			continue
		if p.by == me:
			mine = parts.size()
		else:
			others += p.text.length()
		parts.append(p)
	var own := clean_body(body, BODY_MOST - others)
	if mine >= 0:
		parts[mine] = {"by": me, "author": name, "text": own}
	elif own != "":
		if parts.size() >= PARTS_MOST:
			who.nag("book", "[book_is_full]")
			return null
		parts.append({"by": me, "author": name, "text": own})
	return parts
