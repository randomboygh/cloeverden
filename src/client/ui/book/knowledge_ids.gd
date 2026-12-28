extends "res://src/client/ui/kit/window.gd"
## The knowledge book's first part (KnowledgeBook, a chain of parts by topic): what it tells of. The records of each
## tab in their order, the groups they stand in, the keys of what is new, which tab and card a record has.

const Lang := preload("res://src/shared/content/lang.gd")
const Items := preload("res://src/shared/content/items.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Blueprints := preload("res://src/shared/content/blueprints.gd")
const Content := preload("res://src/shared/content/content.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const BookMarks := preload("res://src/client/ui/book/book_marks.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Knowledge := preload("res://src/shared/game/player/knowledge.gd")
const Skills := preload("res://src/shared/content/skills.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const AlbumGrid := preload("res://src/client/ui/book/album_grid.gd")
const Album := preload("res://src/shared/game/player/album.gd")
## The card a row of each tab opens.
const CARD_OF := {"items": "item", "stations": "item", "creatures": "creature", "plants": "plant",
	"world": "guide", "tips": "guide", "album": "card", "messages": "message"}
## The groups of the living tabs, in order, with their strips' titles and pictures.
## The «Мир» tab's strips are the articles' sections (guide `section`): the body's state,
## the skills (their articles, then a row for each skill, SKILL_ROW), the world.
const GROUPS := {"creatures": ["beasts", "flyers", "swimmers"], "plants": ["trees", "bushes", "plants"],
	"world": ["start", "body", "skills", "world"]}
## The id of a skill's row on the «Мир» tab (its card is the skill's): this before the skill's id.
const SKILL_ROW := "@"

var game
var _known: Dictionary = {}
var _almost: Dictionary = {}
## The recipes the things had open but a skill's level not yet (Knowledge.locked):
## recipe id -> [skill role, level].
var _locked: Dictionary = {}
var marks: BookMarks
## The recipes shown (_recipe_ids), and those of each thing, known first (_recipes_of),
## gathered once; the ids of each tab in their order (ids_of).
var _shown_recipes: Array = []
var _by_thing := {}
var _ids_cache := {}
## The pages by their titles (pages), gathered once.
var _pages := {}
## The marks of each row (keys_of), by tab and row.
var _keys_cache := {}
## What the character knows (Knowledge, the copy of the server's).
var _knows
## The pictures of things, creatures and articles made once (big_icon, creature_picture,
## article_picture), forgotten with the mods' files (Caches.forget_files; audit UI-104).
static var _big := {}
static var _pictures := {}
## The plants' texture (PixelTextures.build_plants) once a herb's card needed it.
static var _plant_atlas: Image


## Forgets the pictures made of the mods' files: read anew after a reload or a change of
## server (their places in UiAtlas are taken again by key).
static func forget() -> void:
	_big = {}
	_pictures = {}
	_plant_atlas = null


## The card of `what` `id`: a recipe's is its product's.
static func card_of(what: String, id: String) -> Array:
	if what == "recipe":
		return ["item", Crafting.get_recipe(id).makes]
	return [what, id]


## The tab whose list holds the card of `what` `id`.
static func tab_of(what: String, id: String) -> String:
	match what:
		"recipe":
			return tab_of("item", Crafting.get_recipe(id).makes)
		"creature":
			return "creatures"
		"plant":
			return "plants"
		"guide":
			return "tips" if Content.find("guide", id).get("section", "") == "tips" else "world"
		"card":
			return "album"
		"message":
			return "messages"
	return "stations" if Items.is_station(id) else "items"


## What the lists show comes of: what the player knows (every mark's key, the recipes closed, the skills' levels), the
## language, the pictures (ItemIcons.made: the mods read anew) and the world.
func _built_of() -> Array:
	return [_list_keys(game), _knows.locked(), Skills.ALL.map(func(sk: Dictionary) -> int: return _knows.skills.best_level(sk.id)),
		Lang.code, ItemIcons.made, BookMarks.section_of(game), marks.turns()]

# --- What the book holds -------------------------------------------------------


## The recipes shown: the known ones, those nearly known and those a skill's level short.
func _recipe_ids() -> Array:
	return _shown_recipes


## Gathers the recipes shown and those of each thing (see _shown_recipes).
func _gather_recipes() -> void:
	_shown_recipes = []
	_by_thing = {}
	for r: Dictionary in Crafting.RECIPES:
		if _known.has(r.id) or _almost.has(r.id) or _locked.has(r.id):
			_shown_recipes.append(r.id)
			var made := _one(r.makes)
			if not _by_thing.has(made):
				_by_thing[made] = []
			_by_thing[made].append(r.id)
	for made: String in _by_thing:
		# The known first, the rest in the order of the data files.
		var known: Array = _by_thing[made].filter(func(rid: String) -> bool: return _known.has(rid))
		known.append_array(_by_thing[made].filter(func(rid: String) -> bool: return not _known.has(rid)))
		_by_thing[made] = known


## The things that have been in the bag, of the loaded content.
func _item_ids() -> Array:
	var out := []
	for id: String in _knows.seen:
		if Items.has(id):
			out.append(id)
	return out


## The things of the «Вещи» tab: had, or made by a recipe shown (known or nearly),
## each once.
func _things() -> Array:
	var have := {}
	for id: String in _item_ids():
		have[_one(id)] = id
	for rid: String in _recipe_ids():
		var made: String = Crafting.get_recipe(rid).makes
		if Items.has(made) and not have.has(_one(made)):
			have[_one(made)] = made
	return have.values()


## The recipes shown that make thing `id`, the known first.
func _recipes_of(id: String) -> Array:
	return _by_thing.get(_one(id), []).duplicate()


## Thing `id` is only nearly known: never had, no known recipe makes it.
func _dim(id: String) -> bool:
	if _knows.seen.has(id) or _knows.seen.has(_one(id)):
		return false
	for rid: String in _recipes_of(id):
		if _known.has(rid):
			return false
	return true


## The stations had or named by a recipe shown.
func _station_ids() -> Array:
	var have := {}
	for id: String in _item_ids():
		if Items.is_station(id):
			have[_one(id)] = id
	for id: String in _recipe_ids():
		var at: String = Crafting.get_recipe(id).at
		if at != "" and Items.has(at) and not have.has(_one(at)):
			have[_one(at)] = at
	return have.values()


## An item's id written one way: a core item is named with its mod or without
## ("campfire" in a bag, "core:campfire" in a recipe's `at`).
static func _one(id: String) -> String:
	return Content.qualify(id, "core")


## The rows of tab `k` in their order, gathered once while the book is open.
func ids_of(k: String) -> Array:
	if not _ids_cache.has(k):
		_ids_cache[k] = _gather_ids(k)
	return _ids_cache[k]


func _gather_ids(k: String) -> Array:
	if k == "messages":
		# Told, they are not new.
		return []
	if k == "album":
		return Cards.ALL.map(func(r: Dictionary) -> String: return r.id)
	if k == "world":
		return _world_ids()
	if k == "tips":
		return articles(_knows).filter(func(id: String) -> bool: return tab_of("guide", id) == "tips")
	if GROUPS.has(k):
		return _living_ids(k)
	var ids: Array = _things() if k == "items" else _station_ids()
	var by_kind := {}
	for id: String in ids:
		var kind := Items.category(_item_of(k, id))
		if not by_kind.has(kind):
			by_kind[kind] = []
		by_kind[kind].append(id)
	var out := []
	for kind: String in Items.CATEGORIES:
		if by_kind.has(kind):
			out.append_array(_by_title(k, by_kind[kind]))
	return out


## The rows `ids` of tab `k` sorted by their titles (each title looked up once).
static func _by_title(k: String, ids: Array) -> Array:
	var titles := {}
	for id: String in ids:
		titles[id] = Lang.t(_title_of(k, id))
	var out := ids.duplicate()
	out.sort_custom(func(a: String, b: String) -> bool: return titles[a].naturalnocasecmp_to(titles[b]) < 0)
	return out


## The articles open to knowledge `knows` (the `guide` records whose event it lived
## through, or whose rare phenomenon it met: Knowledge.reads), ids in their order.
static func articles(knows) -> Array:
	var open := Content.records("guide").filter(func(r: Dictionary) -> bool: return knows.reads(r))
	open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.order < b.order)
	return open.map(func(r: Dictionary) -> String: return r.id)


## The rows of the «Мир» tab: the articles open by their sections (GROUPS), each in its
## order, a row for each skill after the skills' articles.
func _world_ids() -> Array:
	var by := {}
	for id: String in articles(_knows):
		if tab_of("guide", id) != "world":
			continue
		var g := group_of("world", id)
		if not by.has(g):
			by[g] = []
		by[g].append(id)
	var out := []
	for g: String in GROUPS.world:
		out.append_array(by.get(g, []))
		if g == "skills":
			for sk: Dictionary in Skills.ALL:
				out.append(SKILL_ROW + sk.id)
	return out


## The animals or plants known (tab `k`), by their groups, each group by name.
func _living_ids(k: String) -> Array:
	var ids: Array = _knows.creature_ids() if k == "creatures" else _knows.plants.keys()
	var by := {}
	for id: String in ids:
		if _title_of(k, id) == "":
			continue
		var g := group_of(k, id)
		if not by.has(g):
			by[g] = []
		by[g].append(id)
	var out := []
	for g: String in GROUPS[k]:
		if by.has(g):
			out.append_array(_by_title(k, by[g]))
	return out


## The group of row `id` of tab `k`: an item's kind (Items.CATEGORIES); an animal's
## beasts, flyers or swimmers; a plant's kind of record (trees, bushes, plants).
static func group_of(k: String, id: String) -> String:
	if k == "world":
		if id.begins_with(SKILL_ROW):
			return "skills"
		var section := str(Content.find("guide", id).get("section", "world"))
		return section if section in GROUPS.world else "world"
	if k == "tips":
		return "tips"
	if k == "creatures":
		var spec: Dictionary = AiRules.SPECIES.get(id, {})
		if spec.get("flies", false):
			return "flyers"
		if spec.get("swims", false) and not spec.get("ashore", false):
			return "swimmers"
		return "beasts"
	if k == "plants":
		return plant_kind(id)
	return Items.category(_item_of(k, id))


## The kind of records plant `id` is of ("trees", "bushes", "plants"), "" for none.
static func plant_kind(id: String) -> String:
	for kind: String in Knowledge.PLANT_KINDS:
		if not Content.find(kind, id).is_empty():
			return kind
	return ""


## The item a row of tab `k` stands for.
static func _item_of(_k: String, id: String) -> String:
	return id


static func _title_of(k: String, id: String) -> String:
	if CARD_OF[k] == "guide":
		if id.begins_with(SKILL_ROW):
			return str(Skills.BY_ID.get(id.substr(SKILL_ROW.length()), {}).get("title", ""))
		return str(Content.find("guide", id).get("title", ""))
	if k == "creatures":
		return str(AiRules.SPECIES.get(id, {}).get("title", ""))
	if k == "plants":
		return str(Knowledge.plant_record(id).get("title", ""))
	return Items.title(id)


## The marks of row `id` of tab `k` (BookMarks), gathered once while the book is open.
func keys_of(k: String, id: String) -> PackedStringArray:
	if k == "album":
		# These change while the book is open, as cards are put together in it.
		return AlbumGrid.keys(_cards(), id)
	var keys: Dictionary = _keys_cache.get_or_add(k, {})
	if not keys.has(id):
		keys[id] = _gather_keys(k, id)
	return keys[id]


## A recipe known and one short are new apart, an animal or a plant with each fact known of it.
func _gather_keys(k: String, id: String) -> PackedStringArray:
	if k == "messages":
		return []
	if k == "creatures":
		return facts_keys("c:", id, _knows.creature_facts(id))
	if k == "plants":
		return facts_keys("p:", id, _knows.plants.get(id, {}))
	if CARD_OF[k] == "guide":
		# A skill's row is no news: it is there from the start.
		return [] if id.begins_with(SKILL_ROW) else ["g:" + id]
	# A thing: had (a station: named by a recipe shown), and each recipe of it known or nearly.
	var out: PackedStringArray = []
	if _knows.seen.has(id) or k == "stations":
		out.append("i:" + id)
	for rid: String in _recipes_of(id):
		out.append(("r:" if _known.has(rid) else "a:") + rid)
	if out.is_empty():
		out.append("i:" + id)
	return out


## The marks of the facts `facts` known of `id`: "<prefix><id>:<fact>" each.
static func facts_keys(prefix: String, id: String, facts: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for f: String in facts:
		out.append("%s%s:%s" % [prefix, id, f])
	return out


## Every mark the book holds now, for a world to start with (BookMarks.start): every key keys_of gives a row (one missing
## here would keep its row new from the start).
static func all_keys(g) -> PackedStringArray:
	var out := _list_keys(g)
	for id: String in g.character.album.have:
		out.append_array(AlbumGrid.keys(g.character.album, id))
	return out


## Those of the lists alone, which tell whether they still hold (_built_of): the album follows its cards by itself.
static func _list_keys(g) -> PackedStringArray:
	var out: PackedStringArray = []
	var knowledge = g.workshop.knowledge
	for r: Dictionary in knowledge.recipes():
		out.append("r:" + r.id)
	for id: String in knowledge.almost():
		out.append("a:" + id)
	for id: String in knowledge.seen:
		out.append("i:" + id)
	# The stations named by a recipe shown, never had (the «Станки» tab lists them).
	for r: Dictionary in knowledge.recipes():
		if r.at != "":
			out.append("i:" + r.at)
	for id: String in knowledge.almost():
		var at: String = Crafting.get_recipe(id).at
		if at != "":
			out.append("i:" + at)
	# The recipes a skill's level short are shown too, under their things (keys_of: "a:").
	for id: String in knowledge.locked():
		out.append("a:" + id)
		var at: String = Crafting.get_recipe(id).at
		if at != "":
			out.append("i:" + at)
	for id: String in knowledge.creature_ids():
		out.append_array(facts_keys("c:", id, knowledge.creature_facts(id)))
	for id: String in knowledge.plants:
		out.append_array(facts_keys("p:", id, knowledge.plants[id]))
	for id: String in articles(knowledge):
		out.append("g:" + id)
	return out


## The player's collectible cards.
func _cards() -> Album:
	return game.character.album


## The pages the book holds by their titles, which is how a message names a thing: title -> [what, id].
func pages() -> Dictionary:
	if _pages.is_empty():
		for k: String in ["world", "plants", "creatures", "stations", "items"]:
			for id: String in ids_of(k):
				_pages[_title_of(k, id)] = [CARD_OF[k], id]
		for rid: String in _recipe_ids():
			var r := Crafting.get_recipe(rid)
			if not _pages.has(r.title):
				_pages[r.title] = ["item", r.makes]
	return _pages


## Whether the book holds the page of `what` `id` (a recipe's is its thing's).
func holds(what: String, id: String) -> bool:
	match what:
		"recipe":
			return Crafting.BY_ID.has(id) and _known.has(id)
		"guide":
			return id in ids_of(tab_of(what, id))
		"card":
			return not Cards.get_record(id).is_empty()
	return false


## What the levels of skill `sk` open, a line a level: the recipes the things seen (`seen`,
## id -> true) would open by name, and how many more are still unknown (of things not seen
## yet); "" for none.
static func skill_opens(sk: Dictionary, seen: Dictionary) -> String:
	var lines := []
	for n in range(1, int(sk.levels) + 1):
		var names := []
		var unseen := 0
		for r: Dictionary in Crafting.RECIPES:
			if int(r.get("level", 0)) != n or Crafting.skill_role(r) != sk.role or not Crafting.possible(r):
				continue
			if Crafting.is_known(r, seen):
				names.append(Lang.t(r.title))
			else:
				unseen += 1
		var ready: Array = Blueprints.opened_at(n).map(func(r: Dictionary) -> String: return Lang.t(r.title)) \
			if sk.role == "build" else []
		if names.is_empty() and unseen == 0 and ready.is_empty():
			continue
		var line := ""
		if not names.is_empty() or unseen > 0:
			line = Lang.f("[book_skill_opens_at]", [n, ", ".join(names)]) if not names.is_empty() \
				else Lang.f("[book_skill_opens_unseen]", [n, unseen])
			if not names.is_empty() and unseen > 0:
				line += Lang.f("[and_n_unseen]", [unseen])
		if not ready.is_empty():
			# The ready blueprints of the building skill (decision 231).
			line += ("\n" if line != "" else "") + Lang.f("[book_blueprints_at]", [n, ", ".join(ready)])
		lines.append(line)
	return "\n".join(lines)
