extends "res://tests/unit/test_case.gd"
## The line of the article needed now (BookHint, decision 242, backlog 2ш item 4): what the articles say of it; which
## events are news and which are old (a character of before, one just made, one from before the events were kept); how
## the line comes, stays and goes, one at a time; what it waits for; that the article it tells of is new in the book
## until it is read (BookMarks.renew), and nothing of it all with the newcomer's hints off.

const BookHint := preload("res://src/client/ui/book/book_hint.gd")
const BookMarks := preload("res://src/client/ui/book/book_marks.gd")
const Character := preload("res://src/shared/game/player/character.gd")
const Notice := preload("res://src/shared/game/player/notice.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")

const HUNGER := "core:hunger"
const COLD := "core:cold"
const ICE := "core:thin_ice"
## The room beside the weight's tab on a phone held upright, the panel's frame aside, in UI pixels.
const BESIDE := 213.0


## What the line reads of the game: a character of some days in a world of their own, by day, fed and warm.
class Game extends RefCounted:
	var workshop := Shop.new()
	var character := Character.new()
	var link := Link.new()
	var clock := Clock.new()
	var world_seed := 4712
	var world_options := {}

	func _init() -> void:
		clock.world = WorldData.new(1)
		clock.day = 6
		clock.time_of_day = 0.5
		character.position = Vector3(20.5, 2.0, 20.5) * WorldData.CELL
		character.life = {"walked": 5000.0}


class Shop extends RefCounted:
	var knowledge := Knowledge.new()


class Link extends RefCounted:
	var join_url := ""
	var player_name := "newcomer"


func run() -> void:
	var was := BookMarks.path
	BookMarks.path = "user://test_book_hint.cfg"
	_test_articles()
	_test_news()
	_test_newborn()
	_test_before_events()
	_test_told()
	_test_one_at_a_time()
	_test_waits()
	_test_passed()
	_test_off()
	_test_tap()
	_test_marks()
	_test_room()
	_clean()
	BookMarks.path = was


static func _clean() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BookMarks.path))
	BookMarks.forget()


## A game with its book marked before (everything there was is seen), and a line over it that has met the character.
static func _game() -> Game:
	_clean()
	var g := Game.new()
	BookMarks.new(g).start(PackedStringArray(Content.records("guide").map(func(r: Dictionary) -> String: return "g:" + r.id)))
	return g


static func _line(g: Game) -> BookHint:
	var line := BookHint.new(g)
	g.workshop.knowledge.events["autumn"] = true
	line.lived(g.workshop.knowledge.events)
	return line


## The event `e` comes to the character of `g`.
static func _live(line: BookHint, g: Game, e: String) -> bool:
	g.workshop.knowledge.events[e] = true
	return line.lived(g.workshop.knowledge.events)


## `ms` pass, a frame of a tenth of a second at a time.
static func _wait(line: BookHint, ms: int) -> void:
	for i in ms / 100:
		line.step(100)


## Every article that is needed at an event says so in words that go beside the weight's tab, in English and in Russian,
## has a picture, and can be read once the event came; no two are needed at the same one.
func _test_articles() -> void:
	var needed := Content.records("guide").filter(func(r: Dictionary) -> bool: return r.hint_at != "")
	var events := needed.map(func(r: Dictionary) -> String: return r.hint_at)
	for e: String in ["hungry", "thirsty", "cold", "hurt", "night", "rain", "wet", "tired", "ill", "thin_ice", "wildfire"]:
		_check(events.count(e) == 1, "one article is needed at «%s»" % e)
	var was := Lang.code
	for r: Dictionary in needed:
		_check(r.hint_at in Knowledge.EVENTS and r.opens in ["start", r.hint_at], "%s can be read when it is needed" % r.id)
		_check(ItemIcons.UI.has(r.icon) or UiStyle.has_icon(r.icon), "%s has a picture: «%s»" % [r.id, r.icon])
		for code: String in ["en", "ru"]:
			Lang.use(code)
			_check(Lang.t(r.hint) != r.hint and Lang.t(r.advice) != r.advice, "%s: %s has its words" % [code, r.id])
			_check(UiStyle.text_width(r.advice) <= BESIDE, "%s: «%s» goes beside the weight's tab" % [code, Lang.t(r.advice)])
	if was != "":
		Lang.use(was)
	else:
		Lang.drop()
		Lang.code = ""


## What the character lived through before they came is old; an event more makes its article needed, once.
func _test_news() -> void:
	var g := _game()
	g.workshop.knowledge.events = {"hungry": true, "night": true}
	var line := BookHint.new(g)
	_check(not line.lived(g.workshop.knowledge.events) and line.due.is_empty(), "what was lived through before is old")
	_check(_live(line, g, "cold") and line.due == [COLD], "the first cold makes its article needed: %s" % [line.due])
	_check(BookMarks.new(g).new_articles(g.workshop.knowledge) == [COLD], "and new in the book")
	_check(not _live(line, g, "cold") and line.due == [COLD], "once")
	_check(not _live(line, g, "campfire") and line.due == [COLD], "an event no article is needed at says nothing")
	line.free()


## A character just made has lived through nothing before: the rain they were born in is news too.
func _test_newborn() -> void:
	var g := _game()
	g.character.life = {}
	g.workshop.knowledge.events = {"rain": true}
	var line := BookHint.new(g)
	_check(line.lived(g.workshop.knowledge.events) and line.due == ["core:rain"], "the rain at the very start is told of")
	line.free()
	g.character.deaths = 1
	line = BookHint.new(g)
	_check(not line.lived(g.workshop.knowledge.events), "to one who died and came back it is old")
	line.free()


## A character from a save made before the events were kept comes with none: those of the first look round are old.
func _test_before_events() -> void:
	var g := _game()
	g.workshop.knowledge.events = {}
	var line := BookHint.new(g)
	line.lived(g.workshop.knowledge.events)
	for e: String in ["night", "cold", "hungry"]:
		_check(not _live(line, g, e), "«%s» of the first look round is old" % e)
	line._old_until = 0
	_check(_live(line, g, "ill") and line.due == ["core:illness"], "one that comes later is news")
	line.free()


## The line fades in, says the word and the advice, takes a tap only once it is there, stays its time and goes.
func _test_told() -> void:
	var g := _game()
	var line := _line(g)
	g.character.vitals.satiety = 20.0
	_live(line, g, "hungry")
	_check(not line.visible, "nothing before the next look")
	line.step(100)
	line.step(100)
	line.step(100)
	_check(line.visible and line.article == HUNGER and line.due.is_empty(), "then the line comes: %s" % line.article)
	_check(line._word.text == Lang.t("[core.guide.hunger.hint]") and line._words.text == Lang.t("[core.guide.hunger.advice]"),
		"with the word and the advice: «%s» «%s»" % [line._word.text, line._words.text])
	_check(not line.takes_tap() and line._panel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "a tap while it comes is the world's")
	_wait(line, 500)
	_check(line.takes_tap() and line._panel.modulate.a == 1.0 and line._panel.mouse_filter == Control.MOUSE_FILTER_STOP, "then it takes one")
	_wait(line, BookHint.STAY_MS - 1000)
	_check(line.visible, "it stays its time")
	_wait(line, 1200)
	_check(not line.visible and line.article == "", "and goes")
	_check(BookMarks.new(g).new_articles(g.workshop.knowledge) == [HUNGER], "its article is still new in the book: the dot on its button")
	line.free()


## Two troubles at once: the later first, the other after a rest.
func _test_one_at_a_time() -> void:
	var g := _game()
	var line := _line(g)
	g.character.vitals.satiety = 20.0
	g.character.vitals.warmth = 20.0
	_live(line, g, "hungry")
	_live(line, g, "cold")
	_wait(line, 1000)
	_check(line.article == COLD and line.due == [HUNGER], "the later comes first: %s, then %s" % [line.article, line.due])
	_wait(line, BookHint.STAY_MS + 1000)
	_check(not line.visible, "it goes")
	_wait(line, BookHint.REST_MS - 2000)
	_check(not line.visible, "a rest after it")
	_wait(line, 3000)
	_check(line.article == HUNGER, "then the other: %s" % line.article)
	_wait(line, BookHint.STAY_MS + BookHint.REST_MS + 2000)
	_check(not line.visible and line.due.is_empty() and not line.is_processing(), "after them nothing is left to do")
	line.free()


## Something over the game: the line waits for it; hidden before it could be read it comes again, later than that not.
func _test_waits() -> void:
	var g := _game()
	var line := _line(g)
	var over := [true]
	line.waits = func() -> bool: return over[0]
	g.character.vitals.satiety = 20.0
	_live(line, g, "hungry")
	_wait(line, 5000)
	_check(not line.visible and line.due == [HUNGER], "a window open, the line waits")
	over[0] = false
	_wait(line, 1000)
	_check(line.article == HUNGER, "and comes after it")
	over[0] = true
	line.step(100)
	_check(not line.visible and line.due == [HUNGER], "a window over the line just come: it is to come again")
	over[0] = false
	_wait(line, BookHint.STAY_MS - 1000)
	_check(line.article == HUNGER, "and does")
	over[0] = true
	line.step(100)
	_check(not line.visible and line.due.is_empty(), "one nearly over is not told again")
	line.free()


## A trouble that passed behind a window is told of when it is there again; what is no state is told all the same; an
## article read meanwhile is not.
func _test_passed() -> void:
	var g := _game()
	var line := _line(g)
	_live(line, g, "hungry")
	_wait(line, 3000)
	_check(not line.visible and line.due == [HUNGER], "fed by now, nothing is said")
	g.character.vitals.satiety = 20.0
	_wait(line, 500)
	_check(line.article == HUNGER, "hungry again, it is")
	line.free()
	line = _line(g)
	_live(line, g, "thin_ice")
	_wait(line, 500)
	_check(line.article == ICE, "the ice that cracked is told of: %s" % line.article)
	line.free()
	line = _line(g)
	g.character.vitals.warmth = 20.0
	var over := [true]
	line.waits = func() -> bool: return over[0]
	_live(line, g, "cold")
	_wait(line, 500)
	BookMarks.new(g).read("g:" + COLD)
	over[0] = false
	_wait(line, 500)
	_check(not line.visible and line.due.is_empty(), "an article read by then is not told of")
	line.free()


## With the newcomer's hints off nothing is told or made new; put off while a line shows, it is gone.
func _test_off() -> void:
	var g := _game()
	var on := [false]
	var line := _line(g)
	line.allowed = func() -> bool: return on[0]
	g.character.vitals.satiety = 20.0
	_check(not _live(line, g, "hungry") and line.due.is_empty(), "off: nothing is needed")
	_check(BookMarks.new(g).new_articles(g.workshop.knowledge).is_empty(), "nor new in the book")
	on[0] = true
	g.character.vitals.warmth = 20.0
	_live(line, g, "cold")
	_wait(line, 1000)
	_check(line.article == COLD, "on: only what comes from then on")
	on[0] = false
	line.step(100)
	_check(not line.visible and line.article == "", "off again: gone at once")
	line.free()


## A tap opens the article and the line is gone; one that slid off it does not.
func _test_tap() -> void:
	var g := _game()
	var line := _line(g)
	var told: Array = []
	line.opened.connect(func(id: String) -> void: told.append(id))
	g.character.vitals.satiety = 20.0
	_live(line, g, "hungry")
	_wait(line, 1000)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = Vector2(-20, 5)
	line._on_input(up)
	_check(told.is_empty() and line.visible, "a finger that slid off opens nothing")
	up.position = Vector2(10, 10)
	line._on_input(up)
	_check(told == [HUNGER] and not line.visible, "a tap opens the article: %s" % [told])
	line.free()


## An article made new again is so until it is read, kept on the device, before the marks are started too; the one
## needed last is the first the book's button opens.
func _test_marks() -> void:
	_clean()
	var g := Game.new()
	var knows: Knowledge = g.workshop.knowledge
	var marks := BookMarks.new(g)
	marks.renew("g:" + HUNGER)
	_check(marks.is_new("g:" + HUNGER) and not marks.is_new("g:" + COLD), "new before the book was ever opened")
	BookMarks.forget()
	marks = BookMarks.new(g)
	_check(marks.is_new("g:" + HUNGER) and not marks.opened, "kept on the device then too, with the marks not started by it")
	marks.start(PackedStringArray(["g:" + HUNGER, "g:" + COLD]))
	_check(marks.is_new("g:" + HUNGER) and not marks.is_new("g:" + COLD), "the marks started leave it so")
	var turns := marks.turns()
	marks.renew("g:" + COLD)
	_check(marks.turns() == turns + 1, "a book built before is told to be built anew")
	knows.events = {"cold": true, "hungry": true}
	var ours := func() -> Array: return BookMarks.new(g).new_articles(knows).filter(func(id: String) -> bool: return id in [HUNGER, COLD])
	_check(ours.call() == [HUNGER, COLD], "the one needed last comes first: %s" % [ours.call()])
	BookMarks.forget()
	_check(ours.call() == [HUNGER, COLD], "kept on the device")
	BookMarks.new(g).read("g:" + HUNGER)
	BookMarks.forget()
	_check(ours.call() == [COLD], "read, it is new no more")


## With less room than its words take the advice goes into two lines. (What size comes of it is measured in the tree:
## save_test `_book_hint`, `_large_interface`.)
func _test_room() -> void:
	var g := _game()
	var line := _line(g)
	line.fit(BESIDE + 10.0)
	line.tell(Content.find("guide", "core:thirst"))
	_check(line._words.text == Lang.t("[core.guide.thirst.advice]"), "a line of its own: «%s»" % line._words.text)
	line.fit(150.0)
	_check(line._words.text.count("\n") == 1 and line._words.text.replace("\n", " ") == Lang.t("[core.guide.thirst.advice]"),
		"in two where there is less room: «%s»" % line._words.text.c_escape())
	line.fit(BESIDE + 10.0)
	_check(not "\n" in line._words.text, "and in one again")
	line.free()
