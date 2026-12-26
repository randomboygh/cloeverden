extends RefCounted
## What was told on the screen, kept to be read again once it is gone: the short messages and the notices of the HUD
## (HudMessages: a few at a time, a few seconds each) and the quiet lines that name an article (BookHint). The knowledge
## book's tab «Notices» shows it (MessageList). The last MOST of a world, kept with the player's map of it (MapKeeper:
## pack, take). `game` is the Main node.
##
## An entry is a dictionary: "no", its number; "kind", one of KINDS; "text" and "sub", the words and the line under them
## ("" for none), keys or lines (Lang.line) as they were told, so the list speaks the language of now; "from" and "at",
## when it was told first and last, in days of the world (`now`); "n", how many times; "pages", the pages of the book it
## names when who told it knows ([what, id] each, as KnowledgeBook.open_card takes them; without them MessageList looks
## for the titles among the words); "got", of a pickup, how many of each thing came, by its title.
##
## What is told again within an hour of the world is no new entry: the one there counts on and comes to the top. So a
## job (chopping, digging) is one line with its pickups added up, and a refusal said at every blow one line «×N».

const Crafting := preload("res://src/shared/content/crafting.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The kinds of entries: what came into the bag, recipes learned, a skill's level, a part of a card or a fine find (its
## card's page), an article of the book, the server's word to its host, and the rest of what is said.
const GOT := "got"
const RECIPES := "recipes"
const LEVEL := "level"
const CARD := "card"
const ARTICLE := "article"
const SERVER := "server"
const SAID := "said"
const KINDS := [GOT, RECIPES, LEVEL, CARD, ARTICLE, SERVER, SAID]
## The most entries kept, and the most letters of one.
const MOST := 200
const LETTERS := 1000
## How long an entry takes in what is told again, in days of the world.
const HOUR := 1.0 / 24.0
## What a pickup says (CharacterNeeds.give): how many, of what.
const PICKUP := "+%d %s"
## What is said as recipes are learned (Workshop.learned_line): two of them by name at most, the rest counted.
const LEARNED := ["[new_recipe]", "[new_recipes]", "[new_recipes_and_more]", "[skill_new_recipe]", "[skill_new_recipes]",
	"[skill_new_recipes_and_more]"]

## Entry `e` was told, for the first time or again.
signal told(e: Dictionary)

var game
## The entries, the last told last.
var list: Array[Dictionary] = []
var _last_no := 0


func _init(g = null) -> void:
	game = g


## Notes that `text` was told, `sub` under it, about the pages `pages` of the book.
func tell(kind: String, text: String, sub := "", pages: Array = []) -> void:
	if text == "":
		return
	var parts := parts_of(text)
	var came := {}
	if kind == SAID and parts[0] in LEARNED:
		kind = RECIPES
		pages = _learned(parts)
	elif kind == SAID and parts[0] == PICKUP and parts.size() == 3 and parts[1] is float and parts[2] is String:
		kind = GOT
		text = ""
		came[parts[2]] = int(parts[1])
	text = _short(text)
	sub = _short(sub)
	var at := now()
	var e := _going_on(kind, text, sub, at)
	if e.is_empty():
		_last_no += 1
		e = {"no": _last_no, "kind": kind, "text": text, "sub": sub, "from": at, "at": at, "n": 0, "pages": pages, "got": {}}
		if list.size() >= MOST:
			list.pop_front()
	else:
		list.erase(e)
	e.at = at
	e.n += 1
	for title: String in came:
		e.got[title] = int(e.got.get(title, 0)) + came[title]
	list.append(e)
	told.emit(e)


## The time of the world, in days.
func now() -> float:
	var clock = game.get("clock") if game != null else null
	return clock.day + clock.time_of_day if clock != null else 0.0


## Message `text` taken apart: its key (or its template) and its values (Lang.line).
static func parts_of(text: String) -> Array:
	if text.begins_with(Lang.LINE):
		# JSON.parse_string would write an error of the engine for one that is broken.
		var json := JSON.new()
		if json.parse(text.substr(Lang.LINE.length())) == OK and json.data is Array and not json.data.is_empty() \
				and json.data[0] is String:
			return json.data
	return [text]


## The entry that takes in what is told at `at` too, {} for none.
func _going_on(kind: String, text: String, sub: String, at: float) -> Dictionary:
	for i in range(list.size() - 1, -1, -1):
		var e := list[i]
		if absf(at - e.at) >= HOUR:
			break
		if e.kind == kind and e.text == text and e.sub == sub and absf(at - e.from) < HOUR:
			return e
	return {}


## The pages of the recipes that a line of LEARNED, taken apart (`parts`), tells of: those the server's knowledge brought
## just before it (RemoteWorkshop.learned), [] when none of them is named in it.
func _learned(parts: Array) -> Array:
	var shop = game.get("workshop") if game != null else null
	var ids := Array(shop.learned) if shop != null else []
	if not ids.any(func(id: String) -> bool: return Crafting.get_recipe(id).title in parts):
		return []
	return ids.map(func(id: String) -> Array: return ["recipe", id])


## `text` of LETTERS at most: a longer one is put into words and cut (cut as it is, a line would be broken).
static func _short(text: String) -> String:
	return text if text.length() <= LETTERS else Lang.t(text).left(LETTERS)


# --- Kept with the world (MapKeeper) ---------------------------------------------------------------

## All of it for the file, {} for nothing.
func pack() -> Dictionary:
	return {"list": list} if not list.is_empty() else {}


## Takes what the file of this world holds (`pack`; every word of it is checked), before what was told since the game
## started.
func take(d: Dictionary) -> void:
	var was: Array[Dictionary] = []
	for v: Variant in d.list if d.get("list") is Array else []:
		if v is Dictionary and _fits(v):
			was.append(v)
	for i in was.size():
		was[i].no = i + 1 - was.size()
	was.append_array(list)
	list = was.slice(-MOST)


static func _fits(e: Dictionary) -> bool:
	return e.get("kind") in KINDS and _text_fits(e.get("text")) and _text_fits(e.get("sub")) \
		and e.get("from") is float and is_finite(e.from) and e.get("at") is float and is_finite(e.at) and e.get("n") is int \
		and e.get("pages") is Array and e.pages.all(func(p: Variant) -> bool:
			return p is Array and p.size() == 2 and p[0] is String and p[1] is String) \
		and e.get("got") is Dictionary and e.got.keys().all(func(k: Variant) -> bool: return k is String and e.got[k] is int)


static func _text_fits(text: Variant) -> bool:
	return text is String and text.length() <= LETTERS
