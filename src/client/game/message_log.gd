extends RefCounted
## What was told on the screen, kept to be read again once it is gone: the short messages and the notices of the HUD
## (HudMessages: a few at a time, a few seconds each) and the quiet lines that name an article (BookHint). The knowledge
## book's tab «Notices» shows it (MessageList). The last MOST of a world, kept with the player's map of it (MapKeeper:
## pack, take). `game` is the Main node.
##
## An entry is a dictionary: "no", its number in this run of the game; "kind", one of KINDS; "text" and "sub", the words
## and the line under them ("" for none), keys or lines (Lang.line) as they were told, so the list speaks the language of
## now; "from" and "at", when it was told first and last, in days of the world (`now`); "n", how many times; "pages", the
## pages of the book it names when who told it knows ([what, id] each, as KnowledgeBook.open_card takes them; without
## them MessageList looks for the titles in the words); "got", of a pickup, how many of each thing came, by its title.
##
## What is told again within an hour of the world is no new entry: the one there counts on and comes to the top. So a
## job (chopping, digging) is one line with its pickups added up, and a refusal said at every blow one line «×N».

const Lang := preload("res://src/shared/content/lang.gd")

## The kinds of entries: what came into the bag, recipes learned, a skill's level, a part of a card, an article of the
## book, the server's word to its host, and the rest of what is said.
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
## What a pickup says (Character.give): how many, of what.
const PICKUP := "+%d %s"
## What is said as recipes are learned (Workshop.learned_line): two of them by name at most, the rest counted.
const LEARNED := ["[new_recipe]", "[new_recipes]", "[new_recipes_and_more]", "[skill_new_recipe]", "[skill_new_recipes]",
	"[skill_new_recipes_and_more]"]

## Something was told, or the log was read.
signal changed

var game
## The entries, the last told last.
var list: Array[Dictionary] = []
var _last_no := 0
## The entry of the recipes learned just now and the recipes known before them, till the server's knowledge comes and
## tells which they are (_on_known).
var _learned := {}
var _known := {}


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
	if kind == RECIPES:
		_wait_for_known(e)
	changed.emit()


## The time of the world, in days.
func now() -> float:
	var clock = game.get("clock") if game != null else null
	return clock.day + clock.time_of_day if clock != null else 0.0


## Message `text` taken apart: its key (or its template) and its values (Lang.line).
static func parts_of(text: String) -> Array:
	if text.begins_with(Lang.LINE):
		var parts: Variant = JSON.parse_string(text.substr(Lang.LINE.length()))
		if parts is Array and not parts.is_empty() and parts[0] is String:
			return parts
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


## `text` of LETTERS at most: a longer one is put into words and cut (cut as it is, a line would be broken).
static func _short(text: String) -> String:
	return text if text.length() <= LETTERS else Lang.t(text).left(LETTERS)


# --- The recipes learned ---------------------------------------------------------------------------

## The server says that recipes were learned, then sends what is known by now (Protocol.KNOWLEDGE): what is known more
## than now is what entry `e` tells of.
func _wait_for_known(e: Dictionary) -> void:
	var shop = game.get("workshop") if game != null else null
	if shop == null:
		return
	_learned = e
	_known = _known_now(shop)
	if not shop.changed.is_connected(_on_known):
		shop.changed.connect(_on_known)


func _on_known() -> void:
	if _learned.is_empty():
		return
	var pages := []
	for id: String in _known_now(game.workshop):
		if not _known.has(id):
			pages.append(["recipe", id])
	if not pages.is_empty():
		_learned.pages = pages
		_learned = {}
		_known = {}
		changed.emit()


static func _known_now(shop) -> Dictionary:
	var out := {}
	for r: Dictionary in shop.knowledge.recipes():
		out[r.id] = true
	return out


# --- Kept with the world (MapKeeper) ---------------------------------------------------------------

## All of it for the file, {} for nothing.
func pack() -> Dictionary:
	return {"list": list} if not list.is_empty() else {}


## Takes what the file of this world holds (pack: every word of it is checked), before what was told since the game
## started.
func take(d: Dictionary) -> void:
	var was: Array[Dictionary] = []
	for v: Variant in d.list if d.get("list") is Array else []:
		if v is Dictionary and _fits(v):
			was.append(v)
	was.append_array(list)
	list = was.slice(-MOST)
	_last_no = 0
	for e in list:
		_last_no += 1
		e.no = _last_no
	changed.emit()


static func _fits(e: Dictionary) -> bool:
	return e.get("kind") in KINDS and e.get("text") is String and e.get("sub") is String and e.get("from") is float \
		and e.get("at") is float and is_finite(e.at) and is_finite(e.from) and e.get("n") is int \
		and e.get("pages") is Array and e.pages.all(func(p: Variant) -> bool:
			return p is Array and p.size() == 2 and p[0] is String and p[1] is String) \
		and e.get("got") is Dictionary and e.got.keys().all(func(k: Variant) -> bool: return k is String and e.got[k] is int)
