extends "res://tests/unit/test_case.gd"
## What was told on the screen, kept (MessageLog) and shown in the knowledge book (MessageList): what is one entry with
## what, how many are kept, what of a file of theirs is taken, which recipes a find opened; the days' strips, the kinds,
## the pages the rows lead to, the search, and that the rows in the view keep their places as more is told.

const MessageLog := preload("res://src/client/game/message_log.gd")
const MessageList := preload("res://src/client/ui/book/message_list.gd")
const KnowledgeBook := preload("res://src/client/ui/book/knowledge_book.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const RemoteWorkshop := preload("res://src/client/net/remote_workshop.gd")
const Character := preload("res://src/shared/game/player/character.gd")
const Skills := preload("res://src/shared/content/skills.gd")

const LOG := "resources:log"
const BRANCH := "resources:branch"
const AXE := "tools:stone_axe"
const HOUR := MessageLog.HOUR


## What the log reads of the game: the world's clock and what the character knows.
class Game extends RefCounted:
	var clock := {"day": 3, "time_of_day": 0.5}
	var workshop := RemoteWorkshop.new(Character.new(), Placed.new(), Rules.new())


## What the list asks the book: the pages it holds, and their pictures.
class Book extends RefCounted:
	var titles := {}
	var recipes: Array = []

	func pages() -> Dictionary:
		return titles

	func holds(what: String, id: String) -> bool:
		return what != "recipe" or id in recipes

	func page_picture(_what: String, _id: String) -> Texture2D:
		return UiStyle.icon("star")

	func ui_picture(name: String) -> Texture2D:
		return KnowledgeBook.ui_picture(name)


func run() -> void:
	_test_kinds()
	_test_one_line()
	_test_most()
	_test_kept()
	_test_spoiled()
	_test_recipes()
	_test_pictures()
	_test_list()
	_test_pages()
	_test_find()
	_test_in_place()
	_test_full()


static func _pickup(id: String, n: int) -> String:
	return Lang.line("+%d %s", [n, Items.title(id)])


## A log at noon of day 3 of its world.
static func _log() -> MessageLog:
	return MessageLog.new(Game.new())


## A pickup and recipes learned are told by the words of what is said; the rest is what its teller says it is.
func _test_kinds() -> void:
	var log := _log()
	log.tell(MessageLog.SAID, _pickup(LOG, 2))
	log.tell(MessageLog.SAID, Lang.line("[new_recipe]", [Crafting.RECIPES[0].title]))
	log.tell(MessageLog.SAID, "[the_bag_is_full]")
	log.tell(MessageLog.SAID, "")
	log.tell(MessageLog.LEVEL, "Chopping", "Level 2")
	_check(log.list.map(func(e: Dictionary) -> String: return e.kind) == ["got", "recipes", "said", "level"], "each message is of its kind: %s" % [log.list])
	_check(log.list[0].got == {Items.title(LOG): 2} and log.list[0].text == "", "a pickup is kept as a count of its thing")
	_check(log.list[2].at == 3.5 and log.list[2].from == 3.5 and log.list[2].n == 1, "told at the world's time")
	_check(MessageLog.parts_of(Lang.LINE + "broken") == [Lang.LINE + "broken"], "a line that is none is words")


## What is told again within an hour is one entry, which counts on and comes to the top; after the hour a new one.
func _test_one_line() -> void:
	var log := _log()
	var clock: Dictionary = log.game.clock
	log.tell(MessageLog.SAID, "[the_bag_is_full]")
	log.tell(MessageLog.SAID, _pickup(LOG, 4))
	log.tell(MessageLog.SAID, _pickup(BRANCH, 1))
	clock.time_of_day += HOUR * 0.6
	log.tell(MessageLog.SAID, _pickup(LOG, 2))
	log.tell(MessageLog.SAID, "[the_bag_is_full]")
	_check(log.list.size() == 2 and log.list[0].got == {Items.title(LOG): 6, Items.title(BRANCH): 1} and log.list[0].n == 3,
		"the pickups of a job are one line: %s" % [log.list])
	_check(log.list[1].text == "[the_bag_is_full]" and log.list[1].n == 2 and log.list[1].at > log.list[1].from, "a word told again counts on, on top")
	# Past an hour from the first, though told again all the while.
	clock.time_of_day += HOUR * 0.6
	log.tell(MessageLog.SAID, _pickup(LOG, 1))
	log.tell(MessageLog.SAID, "[the_bag_is_full]")
	_check(log.list.size() == 4 and log.list[2].got == {Items.title(LOG): 1}, "after an hour a new line begins")
	log.tell(MessageLog.SERVER, "[the_bag_is_full]")
	_check(log.list.size() == 5, "another kind is another message")


## The last MOST are kept, each of LETTERS at most.
func _test_most() -> void:
	var log := _log()
	for i in MessageLog.MOST + 5:
		log.tell(MessageLog.SAID, "message %d" % i)
	_check(log.list.size() == MessageLog.MOST and log.list[0].text == "message 5", "the oldest go: %d, %s" % [log.list.size(), log.list[0].text])
	log.tell(MessageLog.SAID, Lang.line("[place_discovered]", ["long ".repeat(MessageLog.LETTERS)]))
	var last: String = log.list[-1].text
	_check(last.length() == MessageLog.LETTERS and not last.begins_with(Lang.LINE), "a long one is cut as words: %s" % last.left(40))


## The file gives back what was kept, before what was told since the game started, each entry under a number of its own.
func _test_kept() -> void:
	var a := _log()
	_check(a.pack().is_empty(), "nothing told, nothing to keep")
	a.tell(MessageLog.SAID, _pickup(LOG, 4))
	a.tell(MessageLog.CARD, "Deer", "2 of 4", [["card", "core:deer"]])
	var b := _log()
	b.tell(MessageLog.SAID, "[too_far]")
	b.take(bytes_to_var(var_to_bytes(a.pack())))
	_check(b.list.size() == 3 and b.list[0].got == a.list[0].got and b.list[1].pages == [["card", "core:deer"]] and b.list[2].text == "[too_far]",
		"what was kept comes first: %s" % [b.list])
	b.tell(MessageLog.SAID, "[not_thirsty]")
	var numbers := {}
	for e: Dictionary in b.list:
		numbers[e.no] = true
	_check(numbers.size() == 4, "each has its number: %s" % [numbers.keys()])
	b.tell(MessageLog.SAID, _pickup(LOG, 1))
	_check(b.list.size() == 4 and b.list[-1].got == {Items.title(LOG): 5}, "a job goes on over a leave")


## A file spoiled or written by hand gives what is whole of it.
func _test_spoiled() -> void:
	var good := {"no": 1, "kind": "said", "text": "[too_far]", "sub": "", "from": 1.0, "at": 1.0, "n": 1, "pages": [], "got": {}}
	var bad := [7, {}, good.merged({"kind": "none"}, true), good.merged({"text": 5}, true), good.merged({"at": NAN}, true),
		good.merged({"n": "x"}, true), good.merged({"pages": [["card"]]}, true), good.merged({"got": {"a": "b"}}, true),
		good.merged({"sub": "x".repeat(MessageLog.LETTERS + 1)}, true)]
	for d: Dictionary in [{}, {"list": 5}, {"list": bad}]:
		var log := _log()
		log.take(d)
		_check(log.list.is_empty(), "nothing of %s is taken: %s" % [str(d).left(60), log.list])
	var log := _log()
	log.take({"list": bad + [good.duplicate()]})
	_check(log.list.size() == 1 and log.list[0].text == "[too_far]", "but what is whole is")
	var many := _log()
	many.take({"list": range(MessageLog.MOST * 2).map(func(i: int) -> Dictionary: return good.merged({"text": "m%d" % i}, true))})
	_check(many.list.size() == MessageLog.MOST and many.list[-1].text == "m%d" % (MessageLog.MOST * 2 - 1), "the last MOST of it")


## The server sends what is known and then says that recipes were learned, naming two: the entry has them all. A line
## that names none of them is of others.
func _test_recipes() -> void:
	var log := _log()
	var shop: RemoteWorkshop = log.game.workshop
	var knows := Knowledge.new()
	knows.look_at(_bag([LOG]), false)
	shop.take_knowledge(knows.to_dict())
	_check(shop.learned.is_empty() and not knows.recipes().is_empty(), "what was known on coming in is not learned now")
	var before := knows.recipes().map(func(r: Dictionary) -> String: return r.id)
	knows.look_at(_bag([LOG, BRANCH, "resources:stone", "resources:fiber"]), false)
	var ids: PackedStringArray = knows.recipes().map(func(r: Dictionary) -> String: return r.id).filter(func(id: String) -> bool: return not id in before)
	_check(ids.size() > 3, "a find opens a few recipes: %s" % [ids])
	shop.take_knowledge(knows.to_dict())
	for line: String in [Workshop.learned_line(ids), Workshop.learned_line(ids, [Skills.ALL[0].id, 3])]:
		log.tell(MessageLog.SAID, line)
		var pages: Array = log.list[-1].pages.map(func(p: Array) -> String: return p[1])
		_check(log.list[-1].kind == "recipes" and pages == Array(ids), "the entry names them all: %s for %s" % [pages, ids])
	log.tell(MessageLog.SAID, Lang.line("[new_recipes_and_more]", ["nobody's", "nothing", 3]))
	_check(log.list[-1].kind == "recipes" and log.list[-1].pages.is_empty(), "but none that are others")
	shop.take_knowledge(knows.to_dict())
	_check(shop.learned.is_empty(), "the next knowledge brings none of them again")


static func _bag(ids: Array) -> Inventory:
	var bag := Inventory.new()
	for id: String in ids:
		bag.add(id, 1)
	return bag


## Each picture of a message is one the game has, and its message is one the game says.
func _test_pictures() -> void:
	var lost := MessageList.PICTURES.keys().filter(func(key: String) -> bool:
		var icon: String = MessageList.PICTURES[key]
		return Lang.t(key) == key or not (UiStyle.has_icon(icon) or icon in ItemIcons.UI))
	_check(lost.is_empty(), "the messages with a picture of their own are known, and so are the pictures: %s" % [lost])
	for kind: String in MessageLog.KINDS:
		_check(MessageList.TAB_OF.get(kind, "") in MessageList.TABS, "kind %s has its tab" % kind)
	for tab: String in [""] + MessageList.TABS:
		_check(UiStyle.has_icon(MessageList.TAB_ICONS[tab]) and Lang.t(MessageList.TAB_NAMES[tab]) != MessageList.TAB_NAMES[tab], "tab «%s» has its icon and name" % tab)


## A list 312 wide over `log`, laid out.
static func _list(log: MessageLog) -> MessageList:
	var book := Book.new()
	for id: String in [LOG, BRANCH, AXE]:
		book.titles[Items.title(id)] = ["item", id]
	var list := MessageList.new(log, book)
	list.fit_height(200.0)
	list.list.size = Vector2(312, 100)
	list._lay()
	return list


## The texts that `list` has laid out from the top: a day's as the strip says it.
static func _shown(list: MessageList) -> Array:
	return list._laid.map(func(l: Array) -> String: return "-" if l[2] == null else MessageList.words_of(l[2]))


## The last told is on top, a strip over each day; a row is as high as its words; the kinds told of have their tabs.
func _test_list() -> void:
	var log := _log()
	var clock: Dictionary = log.game.clock
	var empty := _list(log)
	_check(empty._laid.is_empty() and empty._empty.visible and not empty._kinds.visible, "nothing told: the page says so")
	empty.free()
	log.tell(MessageLog.SAID, _pickup(LOG, 12))
	clock.day = 4
	log.tell(MessageLog.SAID, "[the_bag_is_full]")
	log.tell(MessageLog.SAID, "long words ".repeat(30))
	log.tell(MessageLog.SAID, "[the_bag_is_full]")
	var list := _list(log)
	_check(_shown(list) == ["-", Lang.t("[the_bag_is_full]"), "long words ".repeat(30), "-", "+12\u00a0" + Lang.t(Items.title(LOG))],
		"the last told on top, each day under its strip: %s" % [_shown(list)])
	_check(list._laid[1][1] == MessageList.SLOT and list._laid[2][1] > MessageList.SLOT, "a row is as high as its words")
	var ends := true
	for i in list._laid.size() - 1:
		ends = ends and list._laid[i][0] + list._laid[i][1] < list._laid[i + 1][0]
	_check(ends and list._column.custom_minimum_size.y == list._laid[-1][0] + list._laid[-1][1], "none stands on another, and the column ends with the last")
	_check(MessageList.day_of(4, 4).contains("4") and MessageList.day_of(4, 4) != MessageList.day_of(4, 5) and MessageList.day_of(4, 5) != MessageList.day_of(4, 6),
		"today and yesterday have their names: %s, %s, %s" % [MessageList.day_of(4, 4), MessageList.day_of(4, 5), MessageList.day_of(4, 6)])
	_check(MessageList.time_of({"at": 3.0 + 10.2 / 24.0}) == "10:12", "a time as the clock shows it: %s" % MessageList.time_of({"at": 3.0 + 10.2 / 24.0}))
	_check(list._kinds.visible and list._kinds._keys == ["", "got", "rest"], "the kinds told of: %s" % [list._kinds._keys])
	list._kinds.pick("got")
	_check(_shown(list).size() == 2 and list._laid[1][2].kind == "got", "a kind chosen shows its own")
	list.start()
	_check(list.shown_kind == "", "opened anew it shows them all")
	list.free()


## A row leads to the page of what it names; one that names several to a page of its own.
func _test_pages() -> void:
	var log := _log()
	var list := _list(log)
	log.tell(MessageLog.SAID, "[too_far]")
	_check(list.leads_to(log.list[-1]).is_empty() and list.first().is_empty(), "what names nothing leads nowhere")
	log.tell(MessageLog.SAID, Lang.line("[broke]", [Items.title(AXE)]))
	_check(list.leads_to(log.list[-1]) == ["item", AXE], "a thing named leads to its page")
	log.tell(MessageLog.SAID, Lang.line("[broke]", ["[no_such_thing]"]))
	_check(list.leads_to(log.list[-1]).is_empty() and list.first() == ["item", AXE], "one the book does not hold to none")
	log.tell(MessageLog.SAID, _pickup(LOG, 1))
	_check(list.leads_to(log.list[-1]) == ["item", LOG], "a pickup of one thing leads to it")
	log.tell(MessageLog.SAID, _pickup(BRANCH, 1))
	var no: int = log.list[-1].no
	_check(list.leads_to(log.list[-1]) == ["message", str(no)] and list.entry(no) == log.list[-1] and list.entry(-7).is_empty(), "of several to its own")
	_check(list.pages_of(log.list[-1]) == [["item", LOG], ["item", BRANCH]], "which has them all: %s" % [list.pages_of(log.list[-1])])
	log.tell(MessageLog.RECIPES, "[new_recipe]", "", [["recipe", "a:a"], ["recipe", "a:b"]])
	_check(list.leads_to(log.list[-1]).is_empty(), "recipes the book does not hold lead nowhere")
	list.book.recipes = ["a:b"]
	_check(list.leads_to(log.list[-1]) == ["recipe", "a:b"], "the one it holds does")
	log.tell(MessageLog.CARD, "[core.cards.deer]", "", [["card", "core:deer"]])
	_check(list.leads_to(log.list[-1]) == ["card", "core:deer"] and list.first() == ["recipe", "a:b"], "a card leads to the album, and stands beside no list")
	log.list.pop_back()
	var taps := []
	list.picked.connect(func(what: String, id: String) -> void: taps.append([what, id]))
	var row := list._row(log.list[-2])
	row.pressed.emit()
	_check(taps == [["message", str(no)]] and not row.disabled, "a tap opens it: %s" % [taps])
	row.free()
	row = list._row(log.list[0])
	_check(row.disabled, "a row that leads nowhere is not pressed")
	row.free()
	list.free()


## The words searched for are looked for in the language shown, in English and in the names' keys, in every kind.
func _test_find() -> void:
	var log := _log()
	log.tell(MessageLog.SAID, "[too_far]")
	log.tell(MessageLog.SAID, _pickup(LOG, 1))
	log.tell(MessageLog.LEVEL, "Chopping", "Level 2")
	var list := _list(log)
	list.show_kind("new")
	for words: String in [Lang.t(Items.title(LOG)), "level 2", "nothing like it"]:
		list._search.open = true
		list._search.text = words
		list._from_top()
		_check(_shown(list).size() == (0 if words.begins_with("nothing") else 2) and list.shown_kind == "", "«%s» is found: %s" % [words, _shown(list)])
	_check(list._empty.visible and list._empty.text == "[nothing_found]", "what is not there is said to be not found")
	# Out of the tree nothing is seen, and so nothing laid out by itself.
	list.start()
	list._lay()
	_check(_shown(list).size() == 4, "opened anew it shows them all again")
	list.free()


## Rows are made as they come near the view, once each, and only what changed is made anew.
func _test_in_place() -> void:
	var log := _log()
	for i in 40:
		log.tell(MessageLog.SAID, "message %d" % i)
	var list := _list(log)
	var made := list._rows.size()
	_check(made > 3 and made < 20 and made == list._near.size(), "only the rows near the view are made: %d" % made)
	var kept: Control = list._rows[log.list[-1].no]
	var gone: Control = list._rows[log.list[-2].no]
	log.tell(MessageLog.SAID, "message 38")
	list._lay()
	_check(list._rows[log.list[-1].no] != gone and gone.is_queued_for_deletion(), "a row told again is made anew")
	_check(list._rows[log.list[-2].no] == kept and not kept.is_queued_for_deletion() and kept.visible, "the others are the same")
	_check(kept.offset_top == list._laid[2][0], "and stand where they are laid now")
	for i in MessageLog.MOST:
		log.tell(MessageLog.SAID, "new %d" % i)
	list._lay()
	_check(kept.is_queued_for_deletion() and list._rows.size() < 20, "the row of a message gone goes")
	list.free()


## A full log is measured as the view comes near its entries, the rest taken to stand as high; at its end it is laid out whole.
func _test_full() -> void:
	var log := _log()
	for i in MessageLog.MOST:
		log.game.clock.day = 1 + i / 20
		log.tell(MessageLog.SAID, "message %d" % i if i % 4 > 0 else "long words ".repeat(12) + str(i))
	var list := _list(log)
	var first := list._talls.size()
	var taken: float = list._column.custom_minimum_size.y
	_check(first > 3 and first < 20 and list._left == MessageLog.MOST - first, "of a full log only what is near the view is measured: %d" % first)
	list._lay_on(list._end)
	_check(list._talls.size() == first + 1, "as it is scrolled it goes on from there: %d" % list._talls.size())
	var last: Dictionary = log.list[0]
	var top: float = list._top_of(last)
	_check(list._left == 0 and list._talls.size() == MessageLog.MOST and top == list._laid[-1][0]
		and list._column.custom_minimum_size.y == top + list._laid[-1][1], "looked for, the oldest is laid out, and all over it")
	_check(absf(taken / list._column.custom_minimum_size.y - 1.0) < 0.25, "the list was taken to be about as long as it is: %d, is %d" % [taken, list._column.custom_minimum_size.y])
	_check(list._top_of({}) == -1.0 and list._top_of({"no": -5000}) == -1.0, "what is not there stands nowhere")
	# The words searched for look through them all, and no further than the view needs.
	list._search.open = true
	list._search.text = "message 39"
	list._from_top()
	_check(list._left == 0 and _shown(list) == ["-", "message 39"], "a search finds one far down: %s" % [_shown(list)])
	list._search.text = "message"
	list._from_top()
	_check(list._left > 0 and list._rows.size() < 40, "one that fits many goes no further than the view: %d left" % list._left)
	list.free()
