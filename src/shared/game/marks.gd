extends RefCounted
## Maker's marks (backlog 2о item 5): a thing made by hand that is a tool or a weapon, clothes or a bag, an
## instrument or furniture (`marked`) carries the name of the one who made it, «Сделал: имя», wherever it goes.
## The name is kept after the slot's own text (Inventory.text_of: a dye's id, or nothing), past MARK, so it goes
## with the thing into a chest, onto the ground, onto the body (Inventory.gear_by) and back by every way a slot's
## text goes; things of two makers do not join into one stack. Set down, a thing keeps it apart from its text
## (Placed: `mark`) and gets it back taken up. Workshop puts it on what it makes (Workshop._receive).
##
## After the name, past GROUND, a tool keeps how many of its strokes a whetstone has ground off it for good (`ground`,
## Whetstone), and goes everywhere with that too, so neither a chest nor a trade makes it whole again.
##
## Only text: what reads a slot's text for its dye reads `own` of it (Inventory.dye_of).

const Items := preload("res://src/shared/content/items.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")

## Between a slot's own text and the maker's name: a control mark no typed text keeps (Protocol.clean_text).
const MARK := "\u001c"
## Between the maker's name (or the slot's own text) and the strokes ground off a tool: no typed text keeps it either.
const GROUND := "\u0019"
## The longest maker's name kept.
const NAME_MOST := 24
## The kinds of things (Items.category) that carry their maker's name.
const KINDS := ["tools", "gear", "music", "furniture"]
## Fields of a thing whose text says something else (a sign's words, a picture, a book, a note, a fish): no mark.
const OWN_TEXT := ["sign_lines", "canvas_width", "note", "note_to", "writes_to", "book", "trophy", "trophy_board", "card"]


## Whether item `id` carries the name of whoever made it.
static func marked(id: String) -> bool:
	if id == "" or not Items.has(id) or not Items.category(id) in KINDS:
		return false
	var item := Items.get_item(id)
	for field: String in OWN_TEXT:
		var v: Variant = item.get(field)
		if v is bool and v or (v is int or v is float) and v != 0 or v is String and v != "":
			return false
	return true


## A slot's text `text` without its maker's name and what is ground off it: its dye, or "".
static func own(text: String) -> String:
	return text.get_slice(GROUND, 0).get_slice(MARK, 0)


## The maker's name in a slot's text `text`, "" for none.
static func maker(text: String) -> String:
	var named := text.get_slice(GROUND, 0)
	var at := named.find(MARK)
	return "" if at < 0 else named.substr(at + 1)


## The strokes ground off for good a tool whose slot says `text` (Whetstone), 0 for none.
static func ground(text: String) -> int:
	var at := text.find(GROUND)
	return maxi(0, text.substr(at + 1, 9).to_int()) if at >= 0 else 0


## The text of item `id` saying `own_text` (its dye), made by `name` (made safe and cut; "" for no mark, and
## none for an item that is not `marked`), with `off` strokes ground off it (none for what does not wear).
static func join(id: String, own_text: String, name: String, off := 0) -> String:
	var clean := Protocol.clean_text(name, NAME_MOST)
	return own_text + (MARK + clean if clean != "" and marked(id) else "") \
		+ (GROUND + str(off) if off > 0 and int(Items.get_item(id).get("durability", 0)) > 0 else "")


## The name of `who` (Player.player_name), "" for none.
static func name_of(who) -> String:
	var called: Variant = who.get("player_name") if who != null else null
	return str(called) if called != null else ""
