extends RefCounted
## Maker's marks (backlog 2о item 5): a thing made by hand that is a tool or a weapon, clothes or a bag, an
## instrument or furniture (`marked`) carries the name of the one who made it, «Сделал: имя», wherever it goes.
## The name is kept after the slot's own text (Inventory.text_of: a dye's id, or nothing), past MARK, so it goes
## with the thing into a chest, onto the ground, onto the body (Inventory.gear_by) and back by every way a slot's
## text goes; things of two makers do not join into one stack. Set down, a thing keeps it apart from its text
## (Placed: `mark`) and gets it back taken up. Workshop puts it on what it makes (Workshop._receive).
##
## After the name stands the hallmark of the maker's hand (`hallmark_in`, past HALLMARK): how practised it was at such
## things when it made this one (Mastery), 1..HALLMARKS, each a metal; nothing for a hand that was not yet. Name and
## hallmark together are the signature, which moves as one (`maker`); who shows it takes it apart (`name_in`,
## `hallmark_in`).
##
## After both, past GROUND, a tool keeps how many of its strokes a whetstone has ground off it for good (`ground`,
## Whetstone), and goes everywhere with that too, so neither a chest nor a trade makes it whole again.
##
## Only text: what reads a slot's text for its dye reads `own` of it (Inventory.dye_of).

const Content := preload("res://src/shared/content/content.gd")
const Items := preload("res://src/shared/content/items.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")

## Between a slot's own text and the maker's name: a control mark no typed text keeps (Protocol.clean_text).
const MARK := "\u001c"
## Between the maker's name (or the slot's own text) and the strokes ground off a tool: no typed text keeps it either.
const GROUND := "\u0019"
## The longest maker's name kept.
const NAME_MOST := 24
## Between the maker's name and the hallmark, a control mark too (none of those that part the words of a book, a note
## or a bottle's letter: Books, Notes, SeaPost); and how many hallmarks there are.
const HALLMARK := "\u0017"
const HALLMARKS := 5
## The kinds of things (Items.category) that carry their maker's name.
const KINDS := ["tools", "gear", "music", "furniture"]
## Fields of a thing whose text says something else (a sign's words, a picture, a book, a note, a fish, a tree in a tub): no mark.
const OWN_TEXT := ["sign_lines", "canvas.width", "carvings.list", "statue", "note.here", "note.to", "writes_to", "book", "trophy", "trophy_board", "card", "own_map", "tub.here"]
## Fields of a thing that becomes another or leaves the bag in use (a vessel filled and emptied, a boat launched, a
## rope hung) and comes back new: no mark either, it would be gone at the first use.
const PASSING := ["fills_to", "empties_to", "vessel.speed", "rope.length"]


## Whether item `id` carries the name of whoever made it.
static func marked(id: String) -> bool:
	if id == "" or not Items.has(id) or not Items.category(id) in KINDS:
		return false
	var item := Items.get_item(id)
	for field: String in OWN_TEXT + PASSING:
		var v: Variant = Content.value(item, field)
		if v is bool and v or (v is int or v is float) and v != 0 or v is String and v != "":
			return false
	return true


## A slot's text `text` without its maker's name and what is ground off it: its dye, or "".
static func own(text: String) -> String:
	return text.get_slice(GROUND, 0).get_slice(MARK, 0)


## The maker's signature in a slot's text `text`, "" for none.
static func maker(text: String) -> String:
	var named := text.get_slice(GROUND, 0)
	var at := named.find(MARK)
	return "" if at < 0 else named.substr(at + 1)


## The strokes ground off for good a tool whose slot says `text` (Whetstone), 0 for none.
static func ground(text: String) -> int:
	var at := text.find(GROUND)
	return maxi(0, text.substr(at + 1, 9).to_int()) if at >= 0 else 0


## The signature of `name` (made safe and cut) with hallmark `hallmark` (0 none); "" for no name.
static func signature(name: String, hallmark: int) -> String:
	var clean := Protocol.clean_text(name, NAME_MOST)
	hallmark = clampi(hallmark, 0, HALLMARKS)
	return clean + HALLMARK + str(hallmark) if clean != "" and hallmark > 0 else clean


## The name in signature `by`.
static func name_in(by: String) -> String:
	var at := by.find(HALLMARK)
	return by if at < 0 else by.left(at)


## The hallmark in signature `by`, 0 for none.
static func hallmark_in(by: String) -> int:
	var at := by.find(HALLMARK)
	return 0 if at < 0 else clampi(by.substr(at + 1).to_int(), 0, HALLMARKS)


## The text of item `id` saying `own_text` (its dye), signed `by` (made safe; "" for no mark, and none for an item that
## is not `marked`), with `off` strokes ground off it (none for what does not wear).
static func join(id: String, own_text: String, by: String, off := 0) -> String:
	var clean := signature(name_in(by), hallmark_in(by))
	return own_text + (MARK + clean if clean != "" and marked(id) else "") \
		+ (GROUND + str(off) if off > 0 and int(Items.get_item(id).get("durability", 0)) > 0 else "")


## The name of `who` (Player.player_name), "" for none.
static func name_of(who) -> String:
	var called: Variant = who.get("player_name") if who != null else null
	return str(called) if called != null else ""
