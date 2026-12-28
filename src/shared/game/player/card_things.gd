extends RefCounted
## A collectible card as a thing (an item with `card`; decision 253): one taken out of the album (Album) into the bag,
## where it is a sheet like any other: hung on a wall it shows its picture, given or traded it goes into another's
## album. Which card it is and in which grade its slot's text says, "<card id>|<grade>" (a place in Cards.GRADES); one
## whose text does not read is a blank card nobody's album takes.
## A rule of the server: it takes the one acting as `who`; what changes is told by the bag's and the album's signals.

const Cards := preload("res://src/shared/content/cards.gd")
const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Content := preload("res://src/shared/content/content.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")

const SEP := "|"


## Whether item `id` is a card.
static func is_card(id: String) -> bool:
	return id != "" and Items.get_item(id).get("card", false)


## The item a card taken out of the album is, "" for none (the mod that brings it is off).
static func item() -> String:
	for id: String in Items.IDS:
		if Items.get_item(id).get("card", false):
			return id
	return ""


static func text_of(card: String, grade: int) -> String:
	return card + SEP + str(grade)


## Text `text` of a card read: [card id, grade], [] for what does not read.
static func read(text: String) -> Array:
	var f := text.split(SEP)
	if f.size() != 2 or not f[1].is_valid_int():
		return []
	var id := Content.canon("cards", f[0])
	var grade := int(f[1])
	return [id, grade] if Cards.has(id) and grade >= 0 and grade < Cards.GRADES.size() else []


## Text `text` as a card keeps it: its card and grade written anew, "" for what does not read.
static func clean_text(text: String) -> String:
	var c := read(text)
	return text_of(c[0], c[1]) if not c.is_empty() else ""


## What the card of text `text` is called, with its grade; "" for a blank one.
static func title(text: String) -> String:
	var c := read(text)
	return Lang.line("[card_and_grade]", [Cards.get_record(c[0]).title, Cards.GRADE_NAMES[c[1]]]) if not c.is_empty() else ""


## A card of grade `grade` of card `id` goes out of the album of `who` into their bag; whether it did.
static func take_out(who, id: String, grade: int) -> bool:
	var it := item()
	if it == "" or who.album.count(id, grade) <= 0:
		return false
	if who.give(it, 1, 0, Inventory.NORMAL, text_of(id, grade)) < 1:
		who.nag("full", "[the_bag_is_full]")
		return false
	return who.album.take_out(id, grade)


## The card in slot `i` of the bag of `who` goes into their album; whether it did.
static func put_in(who, i: int) -> bool:
	var s = who.inventory.slots[i] if i >= 0 and i < who.inventory.slots.size() else null
	if s == null or not is_card(s[0]):
		return false
	var c := read(Inventory.text_of(s))
	if c.is_empty() or not who.album.put_in(c[0], c[1], who.clock.day if who.get("clock") != null else 0):
		return false
	who.inventory.take_slot(i, 1)
	who.say(Lang.line("[card_put_into_album]", [title(Inventory.text_of(s))]))
	return true
