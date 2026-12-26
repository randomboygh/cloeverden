extends RefCounted
## What the search in the bag looks for, in the world (decision 236, queue 2у item 6; the user's picks, 2026-12-25): the
## storages that hold it glow (FoundGlow) and have pins with its picture (ChestMarks) while the bag is open and for LASTS
## after it is shut, when nothing of the window is before them, and as long as the player walks by themselves to one of
## them. One of them opened by a tap meanwhile opens with the same search (HudMenus.open_prop).

const Items := preload("res://src/shared/content/items.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const PullSearch := preload("res://src/client/ui/kit/pull_search.gd")

## Milliseconds it goes on with the bag shut, and at least so many from now on the way to a storage found (`hold`).
const LASTS := 10000
const ON_THE_WAY := 1000

## The search as it was typed, its words (PullSearch.words; "" for no search) and the kind of things chosen over the bag
## ("" for any).
var typed := ""
var words := ""
var kind := ""
## Until when it goes on with the bag shut (milliseconds); 0 while the bag is open.
var _until := 0
## Whether it looks for a thing, by the thing's id.
var _fits := {}
## What `in_book` said, by how many things had been had by then.
var _told := {}


func on() -> bool:
	return words != ""


## The bag is open and its search is `what` (InventoryWindow.sought); true when something else is looked for than before.
func follow(what: Array) -> bool:
	_until = 0
	typed = what[0]
	if words == what[1] and kind == what[2]:
		return false
	words = what[1]
	kind = what[2]
	_fits.clear()
	_told.clear()
	return true


## The bag is shut at `now` (milliseconds): the search goes on for a while, then is over; true as it ends.
func ends(now: int) -> bool:
	if not on():
		return false
	if _until == 0:
		_until = now + LASTS
	return now >= _until and follow(["", "", ""])


## The player is on the way to a storage found: it is not over before they are there.
func hold(now: int) -> void:
	_until = maxi(_until, now + ON_THE_WAY)


## Whether it looks for item `id`.
func finds(id: String) -> bool:
	if not _fits.has(id):
		_fits[id] = fits(id, words, kind)
	return _fits[id]


## The slots of `slots` (Inventory.slots) with what it looks for.
func found_in(slots: Array) -> Array:
	return slots.filter(func(s: Variant) -> bool: return s != null and finds(s[0]))


## Whether «Книга знаний» lists a thing named by the words (KnowledgeBook._things), of any kind, as the book's own search
## looks for it: one had, or made by a recipe it shows. `knows`: what the player knows (Knowledge).
func in_book(knows) -> bool:
	var had: int = knows.seen.size()
	if not _told.has(had):
		_told = {had: _listed(knows)}
	return _told[had]


func _listed(knows) -> bool:
	var named := func(id: String) -> bool: return Items.has(id) and fits(id, words, "")
	if knows.seen.keys().any(named):
		return true
	var near: Dictionary = knows.almost()
	near.merge(knows.locked())
	return Crafting.RECIPES.any(func(r: Dictionary) -> bool: return (knows.knows(r) or near.has(r.id)) and named.call(r.makes))


## Whether item `id` is of kind `of_kind` ("" any) and its name holds the words `by_words` (PullSearch.haystack).
static func fits(id: String, by_words: String, of_kind: String) -> bool:
	return (of_kind == "" or Items.category(id) == of_kind) and (by_words == "" or PullSearch.haystack(Items.title(id)).contains(by_words))
