extends RefCounted
## Notes of one's own (backlog 2о item 4): a blank note (an item with `note.to`, the "Notes" bundle of "Tools",
## made by hand of paper and charcoal) held in the bag is written in a window of its own: a few lines, signed
## with the writer's name by itself. Written, it is the item its `note.to` names (`note`), its words and who wrote
## them kept as the slot's text (Inventory.text_of); only its writer changes them (user's pick: the rest read).
## A note keeps its words wherever it goes: in a chest, dropped on the ground (WorldData.drops keep a slot's
## text; a written note is never picked up by the feet, ActionsGather.pick_up_near, only by a tap, and it glints
## near, the item's `glint`), hung on a wall or a tree trunk (`wall`, Placed: its words are its text). Anyone reads
## it; one hung up is taken down by whoever may build there and by its writer (Placed.take_up).
##
## A note's text: the writer's player number, the writer's name and the words (lines joined by "\n"), joined by
## SEP (a control mark no typed text keeps, Protocol.clean_text). What does not read is a note of no words.
## A rule of the server: it takes the one acting as `who`; what changes is told by the bag's own signal.

const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")

const SEP := "\u001e"
## The longest writer's name a note keeps.
const AUTHOR_MOST := 24
## The most letters (and lines) a note holds when its item says nothing (`note.letters`, `note.lines`).
const LETTERS := 300
const LINES := 12


## Whether item `id` is a blank note: written, it becomes its `note.to`.
static func is_blank(id: String) -> bool:
	return id != "" and Items.get_item(id).get("note", {}).get("to", "") != ""


## Whether item `id` is a written note (`note`).
static func is_note(id: String) -> bool:
	return id != "" and Items.get_item(id).get("note", {}).get("here", false)


## The written note's item ("" where the mods have none).
static func written_item() -> String:
	for id: String in Items.IDS:
		if is_note(id):
			return id
	return ""


## Whether item `id` is a note, blank or written.
static func any_note(id: String) -> bool:
	return is_blank(id) or is_note(id)


## How many letters written note `id` holds (its `note.letters`).
static func letters(id: String) -> int:
	return int(Items.get_item(id).get("note", {}).get("letters", LETTERS))


## How many lines written note `id` holds (its `note.lines`).
static func lines(id: String) -> int:
	return int(Items.get_item(id).get("note", {}).get("lines", LINES))


## Note text `text` read: {"by" (an int, -1 none), "author", "body"}.
static func read(text: String) -> Dictionary:
	var f := text.split(SEP)
	if f.size() != 3:
		return {"by": -1, "author": "", "body": ""}
	return {"by": int(f[0]) if f[0].is_valid_int() else -1, "author": f[1], "body": f[2]}


## Note text `text` as it is shown (read): what nobody of the world wrote (by 0: a traveller's camp, Camps) is keys, said in the
## language in use; a player's words are shown as they are.
static func shown(text: String) -> Dictionary:
	var n := read(text)
	if n.by == 0:
		for k: String in ["author", "body"]:
			if Lang.is_key(n[k]):
				n[k] = Lang.t(n[k])
	return n


## The text of note `item` by player `by` named `author` saying `body`, each made safe and cut (clean).
static func make(item: String, by: int, author: String, body: String) -> String:
	return SEP.join(PackedStringArray([str(maxi(by, 0)), Protocol.clean_text(author, AUTHOR_MOST), clean(item, body)]))


## Note text `text` written by player `to` where one of the numbers `from` wrote it, else as it is (one player's under
## another number, OwnPlayer).
static func signed_anew(text: String, from: Array, to: int) -> String:
	var f := text.split(SEP)
	if f.size() != 3 or not f[0].is_valid_int() or not int(f[0]) in from:
		return text
	f[0] = str(to)
	return SEP.join(f)


## Text `text` as a note of item `item` keeps it: a note's text (read) made anew (a broken one has no words, "").
static func clean_text(item: String, text: String) -> String:
	var n := read(text)
	return make(item, n.by, n.author, n.body) if n.body != "" else ""


## Words `body` as note `item` keeps them: each line made safe (Protocol.clean_text: no control or hiding marks,
## spaces run together), at most its `note.lines` lines and `note.letters` letters in all, the empty lines at the
## end dropped.
static func clean(item: String, body: String) -> String:
	var most := letters(item)
	var out: Array[String] = []
	var left := most
	for line in body.left(most * 4).split("\n"):
		if out.size() >= lines(item) or left <= 0:
			break
		var line_clean := Protocol.clean_text(line, left)
		out.append(line_clean)
		left -= line_clean.length() + 1
	while not out.is_empty() and out[-1] == "":
		out.pop_back()
	return "\n".join(out)


## The words of note stack `s` (a slot's array), "" for a blank one.
static func body_of(s) -> String:
	return read(Inventory.text_of(s)).body if s != null and is_note(s[0]) else ""


static func _id(who) -> int:
	var id: Variant = who.get("id") if who != null else null
	return int(id) if id is int else 0


## Whether `who` wrote note text `text` (and so may change it, or take it down where it hangs).
static func is_writer(who, text: String) -> bool:
	var n := read(text)
	return n.body != "" and n.by == _id(who)


## Whether `who` may write in note stack `s` of their bag: a blank one, or one they wrote.
static func may_write(who, s) -> bool:
	return s != null and (is_blank(s[0]) or is_note(s[0]) and is_writer(who, Inventory.text_of(s)))


## `who` writes `body` in the note in slot `i` of their bag: a blank one (one off its stack) becomes a written
## note by them, signed with their name; one they wrote says `body` instead. Words made safe and cut (clean);
## nothing is written of none. True if the note says it.
static func write(who, i: int, body: String) -> bool:
	var inv = who.get("inventory") if who != null else null
	if inv == null or i < 0 or i >= inv.slots.size():
		return false
	var s = inv.slots[i]
	if not may_write(who, s):
		return false
	var item: String = Items.get_item(Items.get_item(s[0]).note.to).id if is_blank(s[0]) else s[0]
	if not is_note(item) or clean(item, body) == "":
		return false
	var name: String = str(who.get("player_name")) if who.get("player_name") != null else ""
	var text := make(item, _id(who), name, body)
	if is_note(s[0]):
		if text != Inventory.text_of(s):
			inv.slots[i] = Inventory.stack(item, 1, 0, null, Inventory.quality(s), text)
			inv.changed.emit()
		return true
	var one = inv.use_slot(i, 1)
	if one == null:
		return false
	if inv.slots[i] == null:
		inv.slots[i] = Inventory.stack(item, 1, 0, null, Inventory.quality(one), text)
		inv.changed.emit()
	else:
		Inventory.give_or_lay(who, item, 1, 0, Inventory.quality(one), text)
	return true
