extends RefCounted
## A picture of the photo mode put on a canvas (backlog 2аг line 11): the client shrinks the photo to the
## canvas's points and PHOTO_INKS × 3 colours of its own (PhotoPoints), the server makes the text safe
## (Picture.clean) and puts it on one canvas of the bag nothing is painted on, for what its `photo_needs` say
## (a portion each of red, yellow and blue). Hung, it is a painting as any other.

const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")


## Whether a photo may be put on stack `s` of a bag: a canvas that takes one, nothing painted on it.
static func fits(s) -> bool:
	return s != null and Picture.takes_photo(s[0]) and Picture.untouched(s[0], Inventory.text_of(s))


## The slot of bag `inv` with a canvas `item` a photo may be put on, -1 for none.
static func slot_of(inv, item: String) -> int:
	for i in inv.slots.size():
		if fits(inv.slots[i]) and inv.slots[i][0] == item:
			return i
	return -1


## How many canvases `item` bag `inv` has that a photo may be put on.
static func clean_of(inv, item: String) -> int:
	var n := 0
	for s in inv.slots:
		if fits(s) and s[0] == item:
			n += int(s[1])
	return n


## What of `photo_needs` of canvas `item` bag `inv` lacks: the items' ids.
static func lacks(inv, item: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var needs: Dictionary = Items.get_item(item).get("photo_needs", {})
	for id: String in needs:
		if inv.count(id) < int(needs[id]):
			out.append(id)
	return out


## `who` puts photo `text` (Picture text) on a canvas of slot `i` of their bag: one off its stack becomes the
## painting. Nothing changes when it is no such canvas, the text is no photo, or something is lacking (told).
static func put(who, i: int, text: String) -> bool:
	var inv = who.get("inventory") if who != null else null
	if inv == null or i < 0 or i >= inv.slots.size() or not fits(inv.slots[i]) or not Picture.is_photo(text):
		return false
	var item: String = inv.slots[i][0]
	var clean := Picture.clean(item, text)
	if not Picture.is_photo(clean):
		return false
	var lacking := lacks(inv, item)
	if not lacking.is_empty():
		who.nag("paint", Lang.line("[paint_needs_dye]", [Items.title(lacking[0])]))
		return false
	var needs: Dictionary = Items.get_item(item).photo_needs
	# The canvas first: paid for, the dyes may leave their slots.
	var one = inv.use_slot(i, 1)
	if one == null:
		return false
	for id: String in needs:
		inv.remove(id, int(needs[id]))
	Inventory.give_or_lay(who, item, 1, 0, Inventory.quality(one), clean)
	return true
