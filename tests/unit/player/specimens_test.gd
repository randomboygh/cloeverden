extends "res://tests/unit/test_case.gd"
## The things of the collections by their size (Specimens; docs/systems/cards.md «Collections»): how large they come out of
## the world, the fine ones apart in the bag and spent last, whose they are, the largest of each kind in the book, in cases,
## on boards and set down, and what the player is shown as they get one.

const Album := preload("res://src/shared/game/player/album.gd")
const CardMini := preload("res://src/client/common/card_mini.gd")
const Cards := preload("res://src/shared/content/cards.gd")
const FindShows := preload("res://src/client/ui/book/find_shows.gd")
const Gathering := preload("res://src/client/game/gathering.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const InsectCase := preload("res://src/client/view/models/insect_case.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Mirror := preload("res://src/client/net/mirror.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Props := preload("res://src/client/game/props.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const SeaPost := preload("res://src/shared/game/placed/sea_post.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")
const Stock := preload("res://src/shared/game/placed/stock.gd")
const TouchButton := preload("res://src/client/input/touch/touch_button.gd")
const TouchStick := preload("res://src/client/input/touch/touch_stick.gd")
const Treasure := preload("res://src/shared/game/placed/treasure.gd")

const CELL := WorldData.CELL
const LADYBIRD := "animals:ladybird"
const BEETLE := "animals:stag_beetle"
const RUBY := "resources:ruby"
const AMMONITE := "materials:ammonite"
const SHELL := "materials:seashell"
const ANTLERS := "animals:stag_antlers"
const TUSKS := "animals:boar_tusks"
const PIKE := "animals:pike"


func run() -> void:
	_test_registry()
	_test_roll()
	_test_text()
	_test_caught()
	_test_ground()
	_test_nameless()
	_test_told()
	_test_believed()
	_test_spent()
	_test_not_laid()
	_test_case()
	_test_hunted()
	_test_antlers()
	_test_set_down()
	_test_found_chest()
	_test_bottle()
	_test_glow()
	_test_places()
	_test_shows()
	_test_let_go()


## Ground 48 cells square with a player, number 1, in the middle of it: [the session, the player's link].
func _play(called := "Ann") -> Array:
	var w := WorldData.new(40, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	s.placed.read_footprints()
	var link := PlayerLink.new(s)
	link.who.id = 1
	link.who.player_name = called
	link.who.teleport(Vector3(20.5, 2.0, 20.5) * CELL)
	return [s, link]


## The texts of the things `id` in bag `inv`, one of each stack.
static func _texts(inv, id: String) -> Array:
	return inv.slots.filter(func(s) -> bool: return s != null and s[0] == id).map(func(s) -> String: return Inventory.text_of(s))


static func _empty(inv) -> void:
	for i in inv.slots.size():
		inv.slots[i] = null


## Every thing of the three collections has a small picture, a size, and grades that begin one over another.
func _test_registry() -> void:
	var of := []
	for c: String in Cards.COLLECTIONS:
		_check(not Cards.KEPT.get(c, []).is_empty(), "finds: collection %s is not empty" % c)
		of += Cards.KEPT.get(c, [])
	_check(of.size() >= 55, "finds: 55 things of the collections: %d" % of.size())
	var odd := []
	for r: Dictionary in of:
		var id: String = r.of
		var s := Specimens.sizes(id)
		var from := range(Cards.GRADES.size()).map(func(g: int) -> int: return Specimens.least(id, g))
		var rising := range(1, from.size()).all(func(g: int) -> bool: return from[g] > from[g - 1])
		if not Items.has(id) or s.size() != 3 or not (s[0] < s[1] and s[1] < s[2]) or not rising or from[1] != s[1] or from[-1] > s[2] \
				or not CardMini.valid(r.get("mini", "")) or Specimens.told(id, s[2]) == "" or Specimens.told(id, s[2]) == Specimens.told(id, s[0]):
			odd.append([id, s, from])
	_check(odd.is_empty(), "finds: each is a thing of the game with a small picture and a size its grades go by: %s" % [odd])
	_check(Specimens.sizes("tools:stone_axe").is_empty() and Specimens.unit("tools:stone_axe") == "" and Specimens.roll("tools:stone_axe", 1.0) == 0
		and Specimens.grade("tools:stone_axe", 500) == 0 and Specimens.grade_of("tools:stone_axe", "500|Ann") == -1
		and Specimens.line("tools:stone_axe", "") == "" and not Specimens.measured(PIKE) and Specimens.measured(LADYBIRD),
		"finds: a thing of no collection has no size, and a fish is weighed on the line, not here")


## About one in ten is a fine one, about one in a hundred of the richest grade, and none is outside its kind's sizes.
func _test_roll() -> void:
	reseed("_test_roll")
	var s := Specimens.sizes(BEETLE)
	_check(Specimens.roll(BEETLE, 0.0) == s[0] and Specimens.roll(BEETLE, 1.0) == s[2] and Specimens.roll(BEETLE, 7.0) == s[2],
		"finds: from the least of its kind to the largest")
	const MANY := 20000
	var by := [0, 0, 0, 0, 0]
	for i in MANY:
		by[Specimens.grade(BEETLE, Specimens.roll(BEETLE, randf()))] += 1
	var fine: float = (MANY - by[0]) / float(MANY)
	_check(fine > 0.085 and fine < 0.115 and by[4] / float(MANY) > 0.006 and by[4] / float(MANY) < 0.014 and by[1] > by[2] and by[2] > by[3] and by[3] > by[4],
		"finds: one in ten is a fine one, one in a hundred of the richest grade: %s" % [by])


func _test_text() -> void:
	var s := Specimens.sizes(LADYBIRD)
	var big := Specimens.text_of(s[2], "Ann|\nBob")
	_check(Specimens.read(big)[0] == s[2] and not Specimens.read(big)[1].contains("|") and not big.contains("\n"),
		"finds: a text keeps the size and a safe name: %s" % big)
	_check(Specimens.text_of(s[2], "x".repeat(400)).length() < 40, "finds: a long name is cut")
	var bad := ["", "x", "|", "|Ann", "-5|Ann", "0|Ann", "1e9|Ann", "7.5|Ann", "%d" % s[2], "%d|Ann" % (s[1] - 1)]
	_check(bad.all(func(t: String) -> bool: return Specimens.clean(LADYBIRD, t) == ""), "finds: what tells of no fine one is dropped: %s" % [
		bad.map(func(t: String) -> String: return Specimens.clean(LADYBIRD, t))])
	_check(Specimens.clean(LADYBIRD, "99999|Ann") == "%d|Ann" % s[2] and Specimens.clean("tools:stone_axe", big) == ""
		and Specimens.clean(PIKE, "9500|Ann") == "9500|Ann" and Specimens.clean(PIKE, "1200|Ann") == "1200|Ann",
		"finds: a size over the largest is the largest, a thing without sizes keeps none, a fish kept as a trophy stays one")
	_check(Specimens.parted(Specimens.joined(LADYBIRD, "80|Ann")) == [LADYBIRD, "80|Ann"] and Specimens.parted(LADYBIRD) == [LADYBIRD, ""]
		and Specimens.joined(LADYBIRD, "") == LADYBIRD, "finds: a case's line comes apart again")
	_check(Specimens.unnamed(LADYBIRD, "80|") and not Specimens.unnamed(LADYBIRD, "80|Ann") and not Specimens.unnamed(LADYBIRD, "")
		and not Specimens.unnamed("tools:stone_axe", "80|"), "finds: one without a name is nobody's yet")
	# A save's bag: what does not read is an ordinary thing.
	var inv := Inventory.new()
	inv.add(LADYBIRD, 1, 0, null, Inventory.NORMAL, "88|Ann")
	var back := Inventory.new()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(inv.to_dict()))
	back.from_dict(saved)
	_check(_texts(back, LADYBIRD) == ["88|Ann"], "finds: a save's bag keeps the size and the finder: %s" % [_texts(back, LADYBIRD)])
	saved = JSON.parse_string(JSON.stringify(saved).replace("88|Ann", "4|Ann|<b>"))
	back.from_dict(saved)
	_check(_texts(back, LADYBIRD) == [""], "finds: and drops one that cannot be: %s" % [_texts(back, LADYBIRD)])


## What the net takes is measured: a fine one goes into the bag apart, with the catcher's name, the rest in one heap; the
## book keeps the largest of all.
func _test_caught() -> void:
	reseed("_test_caught")
	var p := _play()
	var s: Session = p[0]
	var who = p[1].who
	var knows: Knowledge = p[1].workshop.knowledge
	var sizes := []
	s.actions.met.connect(func(_who, kind: String, id: String, fact: String) -> void:
		if kind == "records" and id == LADYBIRD:
			sizes.append(int(fact)))
	var line: int = Specimens.sizes(LADYBIRD)[1]
	var fine := 0
	var odd := []
	for i in 300:
		_check(s.actions._come(who, LADYBIRD) == 1, "finds: it goes into the bag")
		for t: String in _texts(who.inventory, LADYBIRD):
			if t != "":
				fine += 1
				sizes.append(Specimens.size_in(LADYBIRD, t))
				if not t.ends_with("|Ann") or sizes[-1] < line:
					odd.append(t)
		_empty(who.inventory)
	_check(fine > 12 and fine < 55 and odd.is_empty(), "finds: about one of ten caught is a fine one, with the catcher's name: %d of 300, %s" % [fine, odd])
	_check(sizes.size() == 300 and knows.records.get(LADYBIRD, 0) == sizes.max(), "finds: the book keeps the largest: %s of %s" % [knows.records, sizes.max()])
	who.inventory.add(LADYBIRD, 5)
	who.inventory.add(LADYBIRD, 1, 0, null, Inventory.NORMAL, "%d|Ann" % line)
	who.inventory.add(LADYBIRD, 1, 0, null, Inventory.NORMAL, "%d|Bob" % line)
	_check(_texts(who.inventory, LADYBIRD) == ["", "%d|Ann" % line, "%d|Bob" % line], "finds: fine ones lie apart from the others and from one another")
	s.close()


## On the ground a fine one lies by itself with no name on it; whoever takes it up is its finder, and it stays so in the bag
## of the next one.
func _test_ground() -> void:
	reseed("_test_ground")
	var p := _play()
	var s: Session = p[0]
	var who = p[1].who
	var w: WorldData = s.world
	var at: Vector3 = who.position + Vector3(0.3, 0.0, 0.0)
	Specimens.lay(w, AMMONITE, at, 1)
	for i in 200:
		Specimens.lay(w, AMMONITE, at, 1)
	var plain := 0
	var fine := []
	for key: Vector2i in w.drops:
		for d: Array in w.drops[key]:
			var text := str(d[3].get("text", "")) if d[3] is Dictionary else ""
			if text == "":
				plain += WorldActions.count(d)
			else:
				fine.append([text, WorldActions.count(d)])
	_check(plain + fine.size() == 201 and fine.size() > 6 and fine.size() < 45
		and fine.all(func(f: Array) -> bool: return Specimens.unnamed(AMMONITE, f[0]) and f[1] == 1),
		"finds: dug up, the fine ones lie one by one, nobody's: %d and %s" % [plain, fine])
	w.drops.clear()
	var n: int = Specimens.least(AMMONITE, 3)
	w.add_drop(AMMONITE, at, 0.0, {"n": 1, "text": "%d|" % n})
	var key: Vector2i = w.drops.keys()[0]
	_check(s.actions.gather(who, {"drop": [key, 0]}) and _texts(who.inventory, AMMONITE) == ["%d|Ann" % n],
		"finds: whoever takes it up is its finder: %s" % [_texts(who.inventory, AMMONITE)])
	_check(p[1].workshop.knowledge.records.get(AMMONITE, 0) == n, "finds: and has its size in the book")
	# Laid down again and taken by another, it is still Ann's.
	var other := PlayerLink.new(s)
	other.who.id = 2
	other.who.player_name = "Bob"
	other.who.inventory.add(AMMONITE, 1, 0, null, Inventory.NORMAL, "%d|Ann" % n)
	_check(_texts(other.who.inventory, AMMONITE) == ["%d|Ann" % n] and not other.workshop.knowledge.records.has(AMMONITE),
		"finds: got from another, it keeps the finder's name and is no record of one's own")
	# The sea's gift is one that goes in its time, a fine one too.
	var washed := 0
	for i in 60:
		w.drops.clear()
		s.actions.wash_up(SHELL, at, 0.0, 3)
		var d: Array = w.drops.values()[0][0]
		if d[3] is Dictionary:
			washed += 1
			_check(Specimens.unnamed(SHELL, d[3].text) and s.actions.washed(d), "finds: washed up, it lies for its days: %s" % [d])
	_check(washed > 0 and washed < 20, "finds: the sea brings fine ones too: %d of 60" % washed)
	s.close()


## A player with no name leaves the find without one, and hears of it once.
func _test_nameless() -> void:
	var p := _play("")
	var who = p[1].who
	var told := []
	p[1].workshop.knowledge.find.connect(func(id: String, n: int, new: bool) -> void: told.append([id, n, new]))
	var n: int = Specimens.least(LADYBIRD, 2)
	who.inventory.add(LADYBIRD, 1, 0, null, Inventory.NORMAL, "%d|" % n)
	var first := told.size()
	who.inventory.add("resources:stone", 1)
	who.inventory.add("resources:stone", 1)
	_check(first > 0 and told.size() == first and _texts(who.inventory, LADYBIRD) == ["%d|" % n] and p[1].workshop.knowledge.records[LADYBIRD] == n,
		"finds: with no name to give, it is told of once: %s" % [told])
	p[0].close()


## What the book tells of: the first of its kind and one of a richer grade as new, the others not, nothing of what is no find.
func _test_told() -> void:
	var p := _play()
	var who = p[1].who
	var knows: Knowledge = p[1].workshop.knowledge
	var told := []
	knows.find.connect(func(id: String, n: int, new: bool) -> void: told.append([id, n, new]))
	who.inventory.add("resources:stone", 1)
	_check(told.is_empty(), "finds: a stone is no find")
	who.inventory.add(LADYBIRD, 1)
	_check(told == [[LADYBIRD, 0, true]], "finds: the first of its kind is new: %s" % [told])
	told.clear()
	who.inventory.add(LADYBIRD, 3)
	_check(told.is_empty(), "finds: the next ordinary ones are no news")
	var least := range(5).map(func(g: int) -> int: return Specimens.least(LADYBIRD, g))
	who.inventory.add(LADYBIRD, 1, 0, null, Inventory.NORMAL, "%d|" % least[2])
	_check(told == [[LADYBIRD, least[2], true]], "finds: a richer grade than any before is new: %s" % [told])
	told.clear()
	who.inventory.add(LADYBIRD, 1, 0, null, Inventory.NORMAL, "%d|" % least[1])
	_check(told == [[LADYBIRD, least[1], false]] and knows.records[LADYBIRD] == least[2], "finds: a poorer one is told of, but not as new: %s" % [told])
	told.clear()
	knows.note("records", LADYBIRD, str(least[2] + 1))
	_check(told == [[LADYBIRD, least[2] + 1, false]] and knows.records[LADYBIRD] == least[2] + 1, "finds: a larger one of the same grade is a record, its card is not new")
	told.clear()
	who.inventory.add(PIKE, 1, 0, null, Inventory.NORMAL, "9500|Ann")
	_check(told.size() == 1 and told[0] == [PIKE, 9500, true], "finds: a trophy fish as well: %s" % [told])
	p[0].close()


## A server's word of finds and of parts of cards is believed only about cards there are, as what shows them looks them up,
## and of no more finds than it may tell of at once.
func _test_believed() -> void:
	var p := _play()
	var game := MirrorGame.new()
	game.character = p[1].who
	game.workshop = p[1].workshop
	var told := []
	game.workshop.knowledge.find.connect(func(id: String, n: int, new: bool) -> void: told.append([id, n, new]))
	var mirror := Mirror.new(game)
	mirror._on_event(Protocol.FINDS, [["no:such", 70, true], [LADYBIRD, -1, true], [LADYBIRD, 70, 1], [LADYBIRD, 70], "x", [LADYBIRD, 70, true]])
	mirror._on_event(Protocol.FINDS, "x")
	_check(told == [[LADYBIRD, 70, true]], "finds: only of things of collections there are: %s" % [told])
	told.clear()
	mirror._on_event(Protocol.FINDS, range(50).map(func(i: int) -> Array: return [LADYBIRD, i, false]))
	_check(told.size() == Protocol.FINDS_MOST, "finds: no more at once than are told: %d" % told.size())
	told.clear()
	game.character.album.came.connect(func(id: String, parts: int) -> void: told.append([id, parts]))
	mirror._on_event(Protocol.ALBUM, [false, {}, 0, [["no:such", 1], [Cards.ALL[0].id, 0], [Cards.ALL[0].id, 1], ["", 1]]])
	_check(told == [[Cards.ALL[0].id, 1], ["", 1]], "cards: and parts only of cards of the album, or of any: %s" % [told])
	mirror.game = null
	p[0].close()


## Recipes, a repair, a ghost take the ordinary ones first, wherever they lie, then the least of the fine ones.
func _test_spent() -> void:
	var small: int = Specimens.least(RUBY, 1)
	var large: int = Specimens.least(RUBY, 4)
	var inv := Inventory.new()
	inv.add(RUBY, 1, 0, null, Inventory.NORMAL, "%d|Ann" % large)
	inv.add(RUBY, 1, 0, null, Inventory.NORMAL, "%d|Ann" % small)
	inv.add(RUBY, 2)
	_check(inv.count(RUBY) == 4 and inv.count(RUBY, Inventory.PLAIN) == 2 and inv.count(RUBY, Inventory.FINE) == 2,
		"finds: the ordinary and the fine are counted apart when asked")
	_check(inv.remove(RUBY, 2) == 2 and inv.count(RUBY, Inventory.PLAIN) == 0 and inv.count(RUBY, Inventory.FINE) == 2,
		"finds: what is spent is the ordinary ones: %s" % [_texts(inv, RUBY)])
	_check(inv.remove(RUBY, 1) == 1 and _texts(inv, RUBY) == ["%d|Ann" % large], "finds: then the least of the fine ones: %s" % [_texts(inv, RUBY)])
	_check(inv.remove(RUBY, 1, null, Inventory.PLAIN) == 0 and inv.count(RUBY) == 1, "finds: a fine one is not taken where only the ordinary will do")
	var chest := Inventory.new()
	chest.add(RUBY, 2)
	chest.add(RUBY, 1, 0, null, Inventory.NORMAL, "%d|Bob" % small)
	var stock := Stock.new(inv, [chest])
	_check(stock.count(RUBY) == 4 and stock.count(RUBY, Inventory.PLAIN) == 2 and stock.remove(RUBY, 2) == 2
		and inv.count(RUBY) == 1 and _texts(chest, RUBY) == ["%d|Bob" % small], "finds: the chest's ordinary ones go before the bag's fine one: %s %s" % [
			_texts(inv, RUBY), _texts(chest, RUBY)])
	var took := []
	_check(stock.remove(RUBY, 2, took) == 2 and stock.count(RUBY) == 0 and took.size() == 2, "finds: with nothing else left they go too: %s" % [took])


## A gem laid in a wall would lose its size: a fine one is not laid.
func _test_not_laid() -> void:
	var p := _play()
	var s: Session = p[0]
	var who = p[1].who
	who.inventory.add(RUBY, 1, 0, null, Inventory.NORMAL, "%d|Ann" % Specimens.least(RUBY, 1))
	who.hands = [RUBY, ""]
	var c := Vector3i(22, 2, 20)
	_check(s.actions.place_at(who, c, Vector3i.UP, 40).get("placed", 0) == 0 and who.inventory.count(RUBY) == 1 and s.world.get_cell(c.x, c.y, c.z) == Mat.AIR,
		"finds: a fine gem is not laid as a block")
	who.inventory.add(RUBY, 1)
	_check(s.actions.place_at(who, c, Vector3i.UP, 40).get("placed", 0) == 1 and _texts(who.inventory, RUBY) == ["%d|Ann" % Specimens.least(RUBY, 1)],
		"finds: an ordinary one is, and the fine one stays: %s" % [_texts(who.inventory, RUBY)])
	s.close()


## A case takes the finest of the kind in the hand and keeps its size and finder; a full one is looked at, and what is in one
## of its places goes back into the bag as it was. A save keeps it all, and cleans what cannot be.
func _test_case() -> void:
	var p := _play()
	var placed: Placed = p[0].placed
	var who = p[1].who
	var small: int = Specimens.least(LADYBIRD, 1)
	var large: int = Specimens.least(LADYBIRD, 4)
	who.inventory.add(LADYBIRD, 2)
	who.inventory.add(LADYBIRD, 1, 0, null, Inventory.NORMAL, "%d|Ann" % small)
	who.inventory.add(LADYBIRD, 1, 0, null, Inventory.NORMAL, "%d|Bob" % large)
	who.hands = [LADYBIRD, ""]
	var c := Vector3i(22, 2, 20)
	var e := placed.put("animals:insect_case", c, {"turn": 0})
	for i in 3:
		_check(placed.tap_pin(who, placed.at(c)), "finds: a tap pins one")
	e = placed.at(c)
	_check(e.top.slice(0, 3) == ["%s|%d|Bob" % [LADYBIRD, large], "%s|%d|Ann" % [LADYBIRD, small], LADYBIRD] and who.inventory.count(LADYBIRD) == 1,
		"finds: the finest of the bag first: %s" % [e.top])
	_check(Placed.find_in(e, 0) == [LADYBIRD, "%d|Bob" % large] and Placed.find_in(e, 2) == [LADYBIRD, ""] and Placed.find_in(e, 3) == []
		and Placed.find_in(e, -1) == [] and Placed.find_in(e, 99) == [], "finds: each place tells what is there")
	_check(Placed.pin_action(e, "") == "look", "finds: an empty hand looks")
	var again := Placed.new()
	again.world = p[0].world
	again.read_footprints()
	again.from_list(JSON.parse_string(JSON.stringify([Placed.record(e)])))
	_check(again.at(c).top == e.top, "finds: a save keeps the case: %s" % [again.at(c).top])
	_check(not placed.take_off(who, e, 3) and not placed.take_off(who, e, -1) and not placed.take_off(who, e, 99)
		and placed.take_off(who, e, 0), "finds: only what is there is taken off")
	e = placed.at(c)
	_check(e.top.slice(0, 3) == ["", "%s|%d|Ann" % [LADYBIRD, small], LADYBIRD] and "%d|Bob" % large in _texts(who.inventory, LADYBIRD),
		"finds: it goes back into the bag as it was: %s" % [_texts(who.inventory, LADYBIRD)])
	_check(placed.tap_pin(who, e) and placed.at(c).top[0] == "%s|%d|Bob" % [LADYBIRD, large], "finds: and into the empty place again")
	_check(placed.take_up(who, placed.at(c)) and who.inventory.count(LADYBIRD) == 4 and who.inventory.count(LADYBIRD, Inventory.FINE) == 2,
		"finds: a case taken down gives them all back with their sizes: %s" % [_texts(who.inventory, LADYBIRD)])
	e = placed.put("animals:insect_case", c, {"turn": 0, "top": ["%s|99999|Eve|x" % LADYBIRD, "%s|2|Eve" % LADYBIRD, "%s|x" % LADYBIRD, "tools:stone_axe|80|Eve", "|80|Eve"]})
	_check(e.top.slice(0, 5) == ["%s|%d|Eve x" % [LADYBIRD, Specimens.sizes(LADYBIRD)[2]], LADYBIRD, LADYBIRD, "", ""], "finds: what cannot be is cleaned: %s" % [e.top])
	# Not where the land is another's.
	var stranger := PlayerLink.new(p[0])
	stranger.who.id = 2
	p[0].territory.add_claim(1, {"cell": c}, "Ann")
	_check(not placed.take_off(stranger.who, placed.at(c), 0) and stranger.who.inventory.count(LADYBIRD) == 0, "finds: another's case gives nothing")
	p[0].close()


## A grown wild beast leaves its trophy by its body now and then, only the breed that has one, a tame one none.
func _test_hunted() -> void:
	reseed("_test_hunted")
	var p := _play()
	var s: Session = p[0]
	var who = p[1].who
	var lie := func(id: String) -> int:
		var n := 0
		for key in s.world.drops:
			for d in s.world.drops[key]:
				if d[0] == id:
					n += d[3] if d[3] is int else int(d[3].get("n", 1))
		return n
	var kill := func(kind: String, breed: int, owner: int) -> void:
		var a = s.wildlife._add(kind, Vector3(22.5, 2.0, 20.5) * CELL)
		a.tint = breed
		a.owner = owner
		s.actions._wound(who, a, 9999)
	for i in 60:
		kill.call("animals:boar", 0, -1)
		kill.call("animals:deer", 0, -1)
	var tusks: int = lie.call(TUSKS)
	var antlers: int = lie.call(ANTLERS)
	_check(tusks > 8 and tusks < 34 and antlers > 8 and antlers < 34, "finds: a trophy in one killing of three: %d, %d of 60" % [tusks, antlers])
	for i in 20:
		kill.call("animals:deer", 1, -1)
		kill.call("animals:piglet", 0, -1)
		kill.call("animals:boar", 0, 1)
	_check(lie.call(TUSKS) == tusks and lie.call(ANTLERS) == antlers, "finds: none of a doe, a young one, a tame one")
	s.close()


## A beast's trophy hangs on a board and in a case, an ordinary one too; a larger one of its kind takes its place, another
## kind's always does. A save keeps it, and cleans what cannot be.
func _test_antlers() -> void:
	var p := _play()
	var placed: Placed = p[0].placed
	var who = p[1].who
	var c := Vector3i(22, 2, 20)
	var large: int = Specimens.least(ANTLERS, 3)
	placed.put("animals:trophy_board", c, {"turn": 0})
	who.inventory.add(ANTLERS, 1)
	who.hands = [ANTLERS, ""]
	_check(placed.tap_trophy(who, placed.at(c)) and Placed.find_in(placed.at(c), 0) == [ANTLERS, ""] and who.inventory.count(ANTLERS) == 0,
		"finds: ordinary antlers hang on a board: %s" % [placed.at(c).text])
	who.inventory.add(ANTLERS, 1)
	_check(Placed.trophy_action(placed.at(c), ANTLERS, who.inventory) == "lighter" and not placed.tap_trophy(who, placed.at(c)), "finds: none for its like")
	who.inventory.add(ANTLERS, 1, 0, null, Inventory.NORMAL, "%d|Ann" % large)
	_check(placed.tap_trophy(who, placed.at(c)) and Placed.find_in(placed.at(c), 0) == [ANTLERS, "%d|Ann" % large] and who.inventory.count(ANTLERS) == 2,
		"finds: the larger takes their place: %s" % [placed.at(c).text])
	var again := Placed.new()
	again.world = p[0].world
	again.read_footprints()
	again.from_list(JSON.parse_string(JSON.stringify([Placed.record(placed.at(c))])))
	_check(again.at(c).text == placed.at(c).text, "finds: a save keeps the board: %s" % [again.at(c).text])
	who.inventory.add(TUSKS, 1)
	who.hands = [TUSKS, ""]
	_check(placed.tap_trophy(who, placed.at(c)) and Placed.find_in(placed.at(c), 0) == [TUSKS, ""] and "%d|Ann" % large in _texts(who.inventory, ANTLERS),
		"finds: another kind's takes any other's place")
	_check(placed.take_up(who, placed.at(c)) and who.inventory.count(TUSKS) == 1, "finds: a board taken down gives it back")
	_check(Placed.sign_text("animals:trophy_board", ANTLERS + "|99999|Eve") == "%s|%d|Eve" % [ANTLERS, Specimens.sizes(ANTLERS)[2]]
		and Placed.sign_text("animals:trophy_board", ANTLERS + "|3|Eve") == ANTLERS + "|0|"
		and Placed.sign_text("animals:trophy_board", LADYBIRD + "|80|Eve") == "", "finds: what cannot hang is cleaned")
	placed.put("animals:insect_frame", c, {"turn": 0})
	_check(placed.tap_pin(who, placed.at(c)) and placed.at(c).top == [TUSKS] and not Specimens.pinned("tools:stone_axe"), "finds: and in a frame")
	p[0].close()


## A fossil set down keeps its size and its finder, and gives them back.
func _test_set_down() -> void:
	var p := _play()
	var placed: Placed = p[0].placed
	var who = p[1].who
	var n: int = Specimens.least(AMMONITE, 3)
	who.inventory.add(AMMONITE, 1, 0, null, Inventory.NORMAL, "%d|Ann" % n)
	var c := Vector3i(22, 2, 20)
	var e := placed.put(AMMONITE, c, {"turn": 0, "text": Inventory.text_of(who.inventory.slots[0])})
	_check(Placed.find_in(e, 0) == [AMMONITE, "%d|Ann" % n] and Placed.find_in(e, 1) == [], "finds: set down, it is still the same one: %s" % [Placed.find_in(e, 0)])
	_empty(who.inventory)
	_check(placed.take_up(who, placed.at(c)) and _texts(who.inventory, AMMONITE) == ["%d|Ann" % n], "finds: and taken up again: %s" % [_texts(who.inventory, AMMONITE)])
	e = placed.put(AMMONITE, c, {"turn": 0, "text": "<i>hello"})
	_check(e.get("text", "") == "" and Placed.find_in(e, 0) == [AMMONITE, ""], "finds: words on it are none")
	_check(Placed.find_in(placed.put("tools:straw_target", Vector3i(28, 2, 20), {"turn": 0}), 0) == [], "finds: another thing set down is no find")
	p[0].close()


## In a found chest the fine ones lie apart, as many as there were.
func _test_found_chest() -> void:
	reseed("_test_found_chest")
	var fine := 0
	for i in 60:
		var held := Inventory.new(12)
		held.add(RUBY, 5)
		held.add("resources:stone", 10)
		Treasure._measure(held, [[RUBY, 5], ["resources:stone", 10]])
		fine += held.count(RUBY, Inventory.FINE)
		if held.count(RUBY) != 5 or held.count("resources:stone") != 10 or _texts(held, "resources:stone") != [""]:
			_check(false, "finds: a chest holds what it did: %s" % [held.slots])
	_check(fine > 12 and fine < 60, "finds: some of a chest's gems are fine: %d of 300" % fine)
	var full := Inventory.new(2)
	full.add(RUBY, 9)
	full.add("resources:stone", 10)
	for i in 40:
		Treasure._measure(full, [[RUBY, 9]])
	_check(full.count(RUBY) == 9, "finds: one with no slot to spare loses none: %s" % [full.slots])


## Sealed in a bottle and thrown into the sea, a find comes out as it went in.
func _test_bottle() -> void:
	var text := "%d|Ann" % Specimens.least(RUBY, 2)
	var held := Inventory.new(2)
	held.add(RUBY, 1, 0, null, Inventory.NORMAL, text)
	var out := SeaPost.unseal(SeaPost.seal(held.to_dict()))
	_check(out.thing.size() > 2 and out.thing[0] == RUBY and out.thing[2] == text, "finds: a bottle keeps its size: %s" % [out])


## The cell of a fine one glows as a card of its grade does, that of an ordinary one does not.
func _test_glow() -> void:
	var at := func(text: String) -> int: return ItemIcons.glow_of(Inventory.stack(LADYBIRD, 1, 0, null, Inventory.NORMAL, text))
	_check(range(1, 5).all(func(g: int) -> bool: return at.call("%d|Ann" % Specimens.least(LADYBIRD, g)) == HotbarSlot.CARD_TINTS + g)
		and at.call("") == Quality.grade(Inventory.NORMAL), "finds: the cell glows by the grade")
	_check(Specimens.line(LADYBIRD, "88|Ann") == Lang.f("[size_mm]", [8.8]) + " · Ann" and Specimens.line(LADYBIRD, "88|") == Lang.f("[size_mm]", [8.8])
		and Specimens.line(PIKE, "9500|Ann") == Lang.f("[size_kg]", [9.5]) + " · Ann", "finds: its line says how large and whose: %s" % Specimens.line(PIKE, "9500|Ann"))


## Where the insect in each place of a case is drawn is where the finger is looked for, whichever way the case hangs.
func _test_places() -> void:
	for item: String in ["animals:insect_case", "animals:insect_frame"]:
		var side: int = Placed.size_of(item) * Props.CELL_VOXELS
		var pins := int(Items.get_item(item).pins)
		var near := true
		for slot in pins:
			var p := InsectCase.middle_of(item, slot)
			near = near and p.x > 0.0 and p.x < side and p.y > 0.0 and p.y < side
			for other in slot:
				near = near and p.distance_to(InsectCase.middle_of(item, other)) > 4.0
		_check(near, "finds: each place of %s has its own middle, within the case" % item)
		# A voxel turned with the model is where the point turned is.
		var voxel := Vector3i(InsectCase.middle_of(item, 0))
		for turn in 4:
			var turned: Vector3i = Placed.turn_voxels([voxel], side, turn)[0]
			var q := Vector3(voxel) + Vector3.ONE * 0.5
			for i in turn:
				q = Vector3(side - q.z, q.y, q.x)
			_check((Vector3(turned) + Vector3.ONE * 0.5).distance_to(q) < 0.01, "finds: turned %d quarters, a place is where its voxels are" % turn)


## The player sees the card of what is new to them over the whole screen, once nothing else is there, and only a line about any
## other fine one.
func _test_shows() -> void:
	var game := ShowGame.new()
	var shows := FindShows.new(game)
	var least := range(5).map(func(g: int) -> int: return Specimens.least(LADYBIRD, g))
	shows._on_find(LADYBIRD, least[0], false)
	_check(game.hud.shown.is_empty() and game.hud.noted.is_empty(), "finds: an ordinary one, not the first, says nothing")
	shows._on_find(LADYBIRD, least[2], false)
	_check(game.hud.noted == [[LADYBIRD, least[2]]], "finds: a fine one is told of: %s" % [game.hud.noted])
	game.hud.noted.clear()
	shows._on_find(LADYBIRD, least[3], true)
	shows._process(0.1)
	_check(game.hud.shown.is_empty(), "finds: the show lets the thing come into the hand first")
	game.hud.cards.free = false
	shows._process(FindShows.AFTER + 0.1)
	_check(game.hud.shown.is_empty(), "finds: and waits while something is over the world")
	game.hud.cards.free = true
	game.character.vitals.health -= 5.0
	shows._process(0.1)
	shows._process(FindShows.AFTER_BLOW * 0.5)
	_check(game.hud.shown.is_empty(), "finds: and a while after a blow")
	shows._process(FindShows.AFTER_BLOW)
	_check(game.hud.shown.size() == 1 and game.hud.shown[0].slice(0, 2) == [LADYBIRD, 3] and game.hud.shown[0][2] == Specimens.told(LADYBIRD, least[3])
		and game.hud.shown[0][3] == 1, "finds: then its card is shown, with its size: %s" % [game.hud.shown])
	# One not measured (the first ordinary one of its kind) is a sketch with no size.
	game.hud.shown.clear()
	shows._on_find(BEETLE, 0, true)
	shows._process(1.0)
	_check(game.hud.shown.is_empty(), "finds: the next one waits for the card there to go")
	game.hud.card_window = null
	shows._process(1.0)
	_check(game.hud.shown.size() == 1 and game.hud.shown[0].slice(0, 3) == [BEETLE, 0, ""], "finds: a sketch says no size: %s" % [game.hud.shown])
	# Four at once: the poorest is only told of.
	game.hud.card_window = null
	game.hud.shown.clear()
	for f: Array in [[LADYBIRD, 2], [BEETLE, 1], [RUBY, 4], [AMMONITE, 3]]:
		shows._on_find(f[0], Specimens.least(f[0], f[1]), true)
	for i in 6:
		shows._process(1.0)
		game.hud.card_window = null
	_check(game.hud.shown.map(func(x: Array) -> String: return x[0]) == [LADYBIRD, RUBY, AMMONITE] and game.hud.noted.map(func(x: Array) -> String: return x[0]) == [BEETLE],
		"finds: no more than three shows in a row, the poorest is told of: %s, %s" % [game.hud.shown, game.hud.noted])
	game.hud.shown.clear()
	shows._on_find(RUBY, 0, true)
	game.character.dead = true
	shows._process(9.0)
	game.character.dead = false
	shows._process(9.0)
	_check(game.hud.shown.is_empty(), "finds: the dead see none")
	# In a network game the world goes on behind the card: a blow puts it away.
	shows._on_find(RUBY, 0, true)
	shows._process(9.0)
	var card: ShowCard = game.hud.card_window
	shows._process(0.1)
	_check(card.guard == FindShows.GUARD and not card.gone, "finds: a card that came by itself takes no press at first")
	game.character.vitals.health -= 3.0
	shows._process(0.1)
	_check(card.gone, "finds: a blow puts it away")
	# Where nobody would put it away a new one is told of as any other.
	game.hud.card_window = null
	game.hud.shown.clear()
	game.hud.noted.clear()
	for quiet in 2:
		shows.on = quiet == 0
		game.bot = 1 if quiet == 0 else null
		shows._on_find(LADYBIRD, least[4], true)
		shows._process(9.0)
	_check(game.hud.shown.is_empty() and game.hud.noted.size() == 2, "finds: a bot's game and a test's have no shows: %s" % [game.hud.noted])
	shows.free()
	game.free()
	var played := ShowGame.new()
	played.skip_setup = true
	var none := FindShows.new(played)
	_check(not none.on, "finds: a test's game has none of itself")
	none.free()
	played.free()


## What a finger holds is let go of as a card comes over the game: its lift, heard by the card alone, would leave the player
## walking. The next press holds it again.
func _test_let_go() -> void:
	var finger := func(down: bool) -> InputEventScreenTouch:
		var t := InputEventScreenTouch.new()
		t.index = 1
		t.pressed = down
		t.position = Vector2(40.0, 0.0)
		return t
	var stick := TouchStick.new()
	stick.take(finger.call(true), Vector2(40.0, 0.0))
	var was := [stick.held(), stick.value.x > 0.5]
	stick.let_go()
	_check(was == [true, true] and not stick.held() and stick.value == Vector2.ZERO, "finds: the stick is let go of")
	stick.take(finger.call(false), Vector2.ZERO)
	stick.take(finger.call(true), Vector2(40.0, 0.0))
	_check(stick.held(), "finds: and pressed again, holds")
	stick.free()
	var told := []
	var button := TouchButton.new()
	button.held.connect(func(on: bool) -> void: told.append(on))
	button._gui_input(finger.call(true))
	button.let_go()
	button.let_go()
	button._gui_input(finger.call(false))
	_check(told == [true, false] and not button.down(), "finds: the action button as well, once: %s" % [told])
	button.free()


## The game as the client's Mirror asks it for the events of `_test_believed`.
class MirrorGame extends RefCounted:
	var world := RefCounted.new()
	var host = null
	var character = null
	var workshop = null


## The game as FindShows asks it.
class ShowGame extends Node:
	var skip_setup := false
	var bot = null
	var workshop = null
	var character := ShowCharacter.new()
	var hud := ShowHud.new()


class ShowCharacter extends RefCounted:
	var vitals := Vitals.new()
	var dead := false

	func is_dead() -> bool:
		return dead


class ShowHud extends RefCounted:
	var card_window = null
	var cards := ShowCards.new()
	var shown := []
	var noted := []

	func when_seen(does: Callable) -> void:
		does.call()

	func find_note(item: String, size: int) -> void:
		noted.append([item, size])

	func place_in_bag(_item: String) -> Rect2:
		return Rect2()

	func show_specimen(item: String, grade: int, told := "", made := 0, _home := Callable()) -> ShowCard:
		shown.append([item, grade, told, made])
		card_window = ShowCard.new()
		return card_window


class ShowCard extends RefCounted:
	var guard := 0.0
	var gone := false

	func leaving() -> bool:
		return gone

	func close(_at_once := false) -> void:
		gone = true


class ShowCards extends RefCounted:
	var free := true

	func busy() -> bool:
		return false

	func free_now() -> bool:
		return free
