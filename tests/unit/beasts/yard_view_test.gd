extends "res://tests/unit/test_case.gd"
## The yard as the player sees it: the card of a tame animal tapped (AnimalCard), the marks over one's own animals
## near (YardMarks), the eggs in a nest and the feed in a feeder, the droppings in a heap and on a bed (Props).

const AnimalCard := preload("res://src/client/ui/things/animal_card.gd")
const AnimalMenu := preload("res://src/client/ui/things/animal_menu.gd")
const UiIcons := preload("res://src/client/common/ui_style.gd")
const Tack := preload("res://src/shared/game/beasts/tack.gd")
const YardMarks := preload("res://src/client/game/yard_marks.gd")
const Props := preload("res://src/client/game/props.gd")
const RemoteWildlife := preload("res://src/client/net/remote_wildlife.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const Creatures := preload("res://src/client/game/creatures.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")

const HEN := "animals:hen"
const EWE := "animals:sheep"
const EGG := "animals:egg"
const GRAIN := "plants:grain"


## The land as the card and the marks ask it: player 1's own, player 2 of their team, claims by player 3.
class _Land:
	var copy: _Land = null
	## What the owner of the land there lets others do, and whose it is (-1 nobody's).
	var lets := []
	var by := -1

	func mine(owner: int) -> bool:
		return owner in [1, 2]

	func me() -> int:
		return 1

	func claim_at(_cell: Vector3i) -> Dictionary:
		return {} if by < 0 else {"by": by}

	func allowed(claim: Dictionary, _who: int, right: String) -> bool:
		return right in lets and not claim.is_empty()


class _Body:
	var position := Vector3.ZERO


class _Character:
	var steed := 0


## What a tap does by the animal (Controls.tame_main).
class _Controls:
	var main := []

	func tame_main(_a) -> Array:
		return main


class _Game:
	var land := _Land.new()
	var character := _Character.new()
	var controls := _Controls.new()
	var player := _Body.new()
	var wildlife = null
	var creatures = null


func run() -> void:
	_test_card_words()
	_test_card_bars()
	_test_card_of_sheep()
	_test_wool_looks()
	_test_card_asks()
	_test_card_whistle()
	_test_menu_has_all()
	_test_marks()
	_test_marks_told()
	_test_held_looks()
	_test_heap_looks()
	_test_fed_looks()
	_test_filled_models()
	_test_on_the_nest()


## Hen `id` of player `owner`, two units east of the world's corner for each of `at`, kept well.
func _hen(id: int, owner := 1, at := 1.0) -> RemoteWildlife.Animal:
	var a := RemoteWildlife.Animal.new()
	a.id = id
	a.kind = HEN
	a.owner = owner
	a.waits = true
	a.pos = Vector3(at * 2.0, 1.0, 0.0)
	a.food = 8
	a.water = 9
	a.gives = 4
	return a


## The card says its kind and breed, how long it is with its owner and its parents, whose it is when it is another's, and whether it stays or follows.
func _test_card_words() -> void:
	var a := _hen(1)
	a.tint = 4
	var mine := AnimalCard.facts(a, true)
	_check(mine == [Lang.t("[animal_lives_here]")] and AnimalCard.kind_of(a) == "Hen, speckled", "one's own hen: its breed, and that it lives here: %s" % [mine])
	_check(AnimalCard.age(a, 9) == "" and AnimalCard.parents(a) == "", "nothing of what is not known")
	a.since_day = 4
	_check(AnimalCard.age(a, 9) == Lang.f("[with_you_for]", ["5 days"]), "how long it is with its owner: %s" % AnimalCard.age(a, 9))
	a.born = true
	a.mother = "[animal_name.daisy]"
	_check(AnimalCard.age(a, 5) == Lang.f("[born_to_you]", ["1 day"]) and AnimalCard.parents(a) == "Mother: Daisy", "one born to them: %s, %s"
		% [AnimalCard.age(a, 5), AnimalCard.parents(a)])
	a.father = "Rex"
	_check(AnimalCard.parents(a) == "Mother: Daisy, father: Rex", "and both its parents: %s" % AnimalCard.parents(a))
	a.waits = false
	_check(AnimalCard.facts(a, true)[0] == Lang.t("[animal_follows_you]"), "one told to follow follows you")
	a.owner_name = "Боря"
	var theirs := AnimalCard.facts(a, false)
	_check(theirs.size() == 2 and theirs[0] == Lang.f("[owner_s]", ["Боря"]) and theirs[1] == Lang.t("[animal_follows]"),
		"another's hen says whose it is: %s" % [theirs])
	a.kind = "animals:rabbit"
	_check(not AnimalCard.kind_of(a).contains(","), "a hare has no breed to tell")
	a = _hen(2)
	_check(AnimalCard.wanting(a) == "", "a well kept hen wants nothing")
	for want: Array in [["food", "[animal_wants_food]"], ["water", "[animal_wants_water]"], ["roof", "[animal_wants_roof]"]]:
		a.wants = want[0]
		_check(AnimalCard.wanting(a) == want[1], "a hen in want of %s says so" % want[0])
	a.dies = 2
	_check(AnimalCard.wanting(a) == Lang.f("[animal_dies_in]", [2]), "a starving hen says in how many days it dies first")
	a.dies = 0
	_check(AnimalCard.wanting(a) == Lang.f("[animal_dies_in]", [1]), "on the last day it says one day, not none")


## Its bars: food and water, then what it is busy with: an egg, the eggs it sits on, its growth, its wool.
func _test_card_bars() -> void:
	var words := func(a) -> Array: return AnimalCard.bars(a).map(func(b: Array) -> Array: return [b[1], b[2]])
	var a := _hen(1)
	_check(words.call(a) == [["[satiety]", 8], ["[water]", 9], ["[next_egg]", 4]], "a hen's bars: %s" % [words.call(a)])
	a.broods = 3
	_check(words.call(a)[2] == ["[sits_on_eggs]", 3], "a brooding hen shows how far her eggs are")
	a = _hen(2)
	a.kind = "animals:chick"
	_check(words.call(a)[2] == ["[grows_up]", 4], "a chick shows how far it has grown")
	a.kind = "animals:rooster"
	a.gives = -1
	_check(words.call(a).size() == 2, "a rooster has its food and water only")
	a.kind = "animals:rabbit"
	a.food = -1
	a.water = -1
	_check(AnimalCard.bars(a).is_empty(), "one that needs no keeping has no bars")
	for b: Array in AnimalCard.bars(_hen(3)):
		_check(b[0] is Texture2D, "a bar has its picture: %s" % b[1])


## A sheep's card: her wool and the lamb she carries, her picture with the fleece she has now; it is not taken in the bag.
func _test_card_of_sheep() -> void:
	var a := _hen(1)
	a.kind = EWE
	a.tint = 2
	a.gives = 6
	a.wool = AiRules.wool_look(AiRules.SPECIES[EWE], 0.6)
	var words := func() -> Array: return AnimalCard.bars(a).map(func(b: Array) -> Array: return [b[1], b[2]])
	var wool := Items.title(AiRules.SPECIES[EWE].wool)
	_check(words.call() == [["[satiety]", 8], ["[water]", 9], [wool, 6]], "a ewe's bars: %s" % [words.call()])
	a.broods = 2
	_check(words.call() == [["[satiety]", 8], ["[water]", 9], [wool, 6], ["[carries_young]", 2]], "with a lamb on the way: %s" % [words.call()])
	for b: Array in AnimalCard.bars(a):
		_check(b[0] is Texture2D, "a ewe's bar has its picture: %s" % b[1])
	_check(not a.on_eggs(), "she sits on no eggs")
	var cow := _hen(2)
	cow.kind = "animals:cow"
	cow.gives = 10
	var hers := AnimalCard.bars(cow)
	_check(hers.size() == 3 and hers[2][0] is Texture2D and hers[2][1] == Items.title("animals:milk") and hers[2][2] == 10, "a cow's card tells how full her udder is: %s" % [hers])
	var half = AnimalCard.picture_of(a)
	a.wool = 0
	var full = AnimalCard.picture_of(a)
	_check(half is Texture2D and full is Texture2D and half.get_size() != full.get_size(), "her picture shows how much wool she has")
	var game := _Game.new()
	game.land.copy = game.land
	var card := AnimalCard.new(game)
	_check(card.asks(a).map(func(q: Array) -> String: return q[0]) == ["stroke", "follow"], "she goes into no bag: %s" % [card.asks(a)])
	card.free()
	game.land.copy = null


## Told how far its wool has grown, a sheep's picture changes with it; a wild one's fleece is whole.
func _test_wool_looks() -> void:
	var life := RemoteWildlife.new()
	var a := _hen(4)
	a.kind = EWE
	life.animals.append(a)
	life._by_id[4] = a
	var seen := []
	for grown: int in [0, 3, 6, 10]:
		a.fresh = false
		life.take_tame([4, 1, "", true, [8, 9, "", false, grown, -1, -1, 0, [30, "", "", -1, false, "", ""]]])
		seen.append([a.wool, a.fresh])
	_check(seen == [[2, true], [2, false], [1, true], [0, true]], "shorn, half grown, whole; drawn anew as it changes: %s" % [seen])
	var spec: Dictionary = AiRules.SPECIES[EWE]
	var k := Creatures.Kind.new()
	k.frames = spec.frames
	k.views = spec.views
	k.breeds = spec.breeds.size()
	k.wools = spec.wool_looks
	var rows := {}
	for wool in k.wools:
		for tint in k.breeds:
			for view in k.views:
				var uv := k._uv(3, k.shown(wool, view, 3) / k.frames, tint)
				rows[roundi(uv.y / uv.w)] = [wool, tint, view]
				_check(is_equal_approx(uv.x, 3.0 / k.frames), "the frame's column")
	var last := k.wools * k.breeds * k.views - 1
	_check(rows.size() == last + 1 and rows[0] == [0, 0, 0] and rows[k.views] == [0, 1, 0] and rows[k.breeds * k.views] == [1, 0, 0]
		and rows[last] == [k.wools - 1, k.breeds - 1, k.views - 1], "each fleece of each breed from each side has its row")
	_check(Creatures.CreaturePictures.rows_of(spec) == last + 1, "as many as the picture has")


## What may be asked of it: one's own all, another's a stroke where they let their animals be looked after.
func _test_card_asks() -> void:
	var game := _Game.new()
	game.land.copy = game.land
	var card := AnimalCard.new(game)
	var a := _hen(1)
	_check(card.asks(a) == [["stroke", "[stroke]", true], ["follow", "[call]", true], ["take", "[take_into_the_bag]", true]],
		"one's own hen is stroked, called, taken: %s" % [card.asks(a)])
	a.stroked = true
	a.waits = false
	var now := card.asks(a)
	_check(now[0] == ["stroke", "[stroke]", false] and now[1] == ["stay", "[stay]", true],
		"stroked today it waits for tomorrow, following it is told to stay: %s" % [now])
	a.owner = 2
	_check(card.asks(a).size() == 3, "a teammate's is one's own")
	a.owner = 3
	a.stroked = false
	_check(card.asks(a).is_empty(), "another's hen in the wild is asked nothing")
	game.land.by = 3
	_check(card.asks(a).is_empty(), "nor on their land without the right")
	game.land.lets = ["animals"]
	_check(card.asks(a) == [["stroke", "[stroke]", true]], "but stroked where they let their animals be looked after")
	game.land.by = 4
	_check(card.asks(a).is_empty(), "not on somebody else's land")
	game.land.copy = null


## The menu a hold opens on an animal has all its card asks, each once, with what a tap does first and amber, and the way to
## the card itself.
func _test_menu_has_all() -> void:
	var game := _Game.new()
	game.land.copy = game.land
	game.wildlife = RemoteWildlife.new()
	var card := AnimalCard.new(game)
	var menu := AnimalMenu.new(game, card)
	var a := _hen(1)
	menu.animal = a
	game.controls.main = ["hand", "[feed_it]"]
	var ids := func() -> Array: return menu.rows().map(func(r: Dictionary) -> String: return r.id)
	_check(ids.call() == ["hand", "stroke", "follow", "take", "more"], "food in the hand is the first row, all the asks stand under it: %s" % [ids.call()])
	game.controls.main = ["stroke", "[stroke]"]
	_check(ids.call() == ["stroke", "follow", "take", "more"] and menu.rows()[0].main, "what a tap does stands once: %s" % [ids.call()])
	game.controls.main = []
	a.stroked = true
	_check(ids.call() == ["stroke", "follow", "take", "more"] and menu.rows()[0].off, "nothing for a tap, all of it is still there")
	for kind: String in [HEN, EWE, "animals:horse", "animals:donkey", "animals:dog"]:
		a.kind = kind
		for tack: int in [Tack.BARE, Tack.SADDLED, Tack.PACKED, Tack.CARTED]:
			for steed: int in [0, a.id]:
				for waits: bool in [true, false]:
					a.tack = tack
					a.waits = waits
					game.character.steed = steed
					var lacks := card.asks(a).filter(func(q: Array) -> bool: return not ids.call().has(q[0]))
					var bare := menu.rows().filter(func(r: Dictionary) -> bool: return UiIcons.icon(r.icon) == null)
					_check(lacks.is_empty() and bare.is_empty(), "%s, tack %d: the menu lacks %s, no icon for %s" % [kind, tack, lacks, bare])
	menu.free()
	card.free()
	game.land.copy = null


## With two and more of the player's own animals about, their card has a button for them all, the whistle: it calls them
## while one of them waits, else leaves them here.
func _test_card_whistle() -> void:
	var game := _Game.new()
	var life := RemoteWildlife.new()
	game.wildlife = life
	var card := AnimalCard.new(game)
	var a := _hen(1)
	life.animals.append(a)
	_check(card.whistled(a) == "", "one alone is asked by itself")
	var team := _hen(2, 2)
	var far := _hen(3, 1, 100.0)
	var sits := _hen(4)
	sits.broods = 3
	life.animals.append_array([team, far, sits])
	_check(card.whistled(a) == "", "a teammate's, one too far and one on her eggs would not come")
	var other := _hen(5, 1, 2.0)
	other.waits = false
	life.animals.append(other)
	_check(card.whistled(a) == "[call_them_all]", "with another of one's own they are called")
	a.waits = false
	_check(card.whistled(a) == "[all_wait_here]", "following all, they are left here")
	_check(card.whistled(team) == "", "a teammate's hears its own owner")
	other.gone = true
	_check(card.whistled(a) == "", "one gone does not count")
	card.free()


func _trusting(trust: float) -> RemoteWildlife.Animal:
	var a := _hen(9, -1)
	a.trust = trust
	return a


## Marks stand over one's own animals near that have something to say, the nearest first.
func _test_marks() -> void:
	var game := _Game.new()
	var marks := YardMarks.new(game)
	var hungry := _hen(1, 1, 2.0)
	hungry.wants = "food"
	var dry := _hen(2, 2, 1.0)
	dry.wants = "water"
	var well := _hen(3, 1, 1.5)
	var theirs := _hen(4, 3, 0.5)
	theirs.wants = "food"
	var far := _hen(5, 1, YardMarks.REACH)
	far.wants = "roof"
	var wild := _hen(6, -1, 0.2)
	var left := _hen(7, 1, 0.3)
	left.wants = "food"
	left.gone = true
	marks.look([hungry, dry, well, theirs, far, wild, left], Vector3.ZERO)
	_check(marks.marks == [[dry, YardMarks.KINDS.find("water")], [hungry, YardMarks.KINDS.find("food")]],
		"marked: one's own and the team's in want near, the nearest first (%d)" % marks.marks.size())
	wild.trust = 0.5
	marks.look([wild, well], Vector3.ZERO)
	_check(marks.marks == [[wild, YardMarks.KINDS.find("trust3")]] and marks.says(_trusting(0.01)) == "trust1" and marks.says(_trusting(0.99)) == "trust4",
		"a heart fills over a wild one that comes to trust: %s" % [marks.marks])
	marks.look([far], far.pos)
	_check(marks.marks == [[far, YardMarks.KINDS.find("roof")]], "come up to it, the far one is marked too")
	var many := []
	for i in YardMarks.MOST + 5:
		var a := _hen(10 + i, 1, 0.01 * i)
		a.wants = "food"
		many.append(a)
	marks.look(many, Vector3.ZERO)
	_check(marks.marks.size() == YardMarks.MOST and marks.marks[0][0] == many[0], "no more marks at once than MOST, the nearest")
	var shape := YardMarks.shape().get_image()
	var w := shape.get_width() / YardMarks.KINDS.size()
	_check(shape.get_width() % YardMarks.KINDS.size() == 0 and w % 2 == 0 and shape.get_height() % 2 == 0,
		"a mark's picture has even sides, so its pixels fall on the screen's (%d×%d)" % [w, shape.get_height()])
	for f in YardMarks.KINDS.size():
		var clear := true
		for y in shape.get_height():
			clear = clear and shape.get_pixel(f * w, y).a == 0.0 and shape.get_pixel(f * w + w - 1, y).a == 0.0
		_check(clear, "the sides of the mark «%s» are clear" % YardMarks.KINDS[f])


## A heart after a stroke, an egg after one was laid: for a while, before what it wants.
func _test_marks_told() -> void:
	var game := _Game.new()
	var life := RemoteWildlife.new()
	game.wildlife = life
	var marks := YardMarks.new(game)
	var a := _hen(1)
	a.gives = 9
	a.wants = "water"
	life.animals.append(a)
	marks.watch(life)
	_check(marks.says(a) == "water", "it says what it wants")
	a.stroked = true
	life.tended.emit(a)
	_check(marks.says(a) == "heart", "stroked it shows a heart")
	life.tended.emit(a)
	marks._time += YardMarks.HEART_TIME + 0.1
	_check(marks.says(a) == "water", "and then again what it wants")
	a.gives = 0
	life.tended.emit(a)
	_check(marks.says(a) == "egg", "an egg laid shows")
	marks._time += YardMarks.EGG_TIME + 0.1
	_check(marks.says(a) == "water", "for a while")
	a.gives = 5
	life.tended.emit(a)
	a.gives = 1
	life.tended.emit(a)
	_check(marks.says(a) == "water", "an egg not grown whole was not laid")
	var chick := _hen(2)
	chick.kind = "animals:chick"
	chick.gives = 9
	life.animals.append(chick)
	life.tended.emit(chick)
	chick.gives = 0
	life.tended.emit(chick)
	_check(marks.says(chick) == "", "a chick grown is no egg laid")
	var ewe := _hen(3)
	ewe.kind = EWE
	life.animals.append(ewe)
	life.tended.emit(ewe)
	ewe.gives = 10
	life.tended.emit(ewe)
	_check(marks.says(ewe) == "wool", "a fleece grown whole shows")
	marks._time += YardMarks.WOOL_TIME + 0.1
	life.tended.emit(ewe)
	_check(marks.says(ewe) == "", "once")
	ewe.gives = 0
	life.tended.emit(ewe)
	_check(marks.says(ewe) == "", "shorn she laid no egg")
	ewe.gives = 9
	life.tended.emit(ewe)
	ewe.gives = 10
	life.tended.emit(ewe)
	ewe.gives = 0
	life.tended.emit(ewe)
	_check(marks.says(ewe) == "", "shorn at once, the sign goes at once")
	# A cow's pail stands over her till she is milked: her milk comes again every day.
	var cow := _hen(4)
	cow.kind = "animals:cow"
	cow.gives = 9
	life.animals.append(cow)
	life.tended.emit(cow)
	_check(marks.says(cow) == "", "an udder not full is not told of")
	cow.gives = 10
	life.tended.emit(cow)
	_check(marks.says(cow) == "milk", "a full one is")
	cow.gives = 0
	life.tended.emit(cow)
	_check(marks.says(cow) == "", "milked, the pail goes, and it is no egg")
	a.waits = false
	life.tended.emit(a)
	_check(marks.says(a) == "note", "called, it answers with a note")
	a.pos = Vector3(YardMarks.CALL_REACH - 0.5, 1.0, 0.0)
	marks.look([a], Vector3.ZERO)
	_check(marks.marks == [[a, YardMarks.KINDS.find("note")]], "seen as far as the screen shows")
	marks._time += YardMarks.NOTE_TIME + 0.1
	marks.look([a], Vector3.ZERO)
	_check(marks.says(a) == "water" and marks.marks.is_empty(), "for a while; what it wants is seen only near")
	a.stroked = false
	life.tended.emit(a)
	a.stroked = true
	life.tended.emit(a)
	life.gone.emit(a)
	_check(marks._shown.is_empty() and not marks._was.has(a.id), "one gone is forgotten")


## A store of item `item` as a thing set down, with `holds` ([item, count] each) in it.
func _store(item: String, holds: Array) -> Dictionary:
	var inv := Inventory.new()
	inv.brews = item if Items.get_item(item).brews else ""
	for h: Array in holds:
		inv.add(h[0], h[1])
	return {"item": item, "cell": Vector3i.ZERO, "items": inv}


## A nest is drawn with the eggs in it, a feeder with its feed: the first food in it, a little or full.
func _test_held_looks() -> void:
	var nest := "animals:nest"
	var feeder := "animals:feeder"
	_check(Props._held_look(_store(nest, [])) == [], "an empty nest shows nothing in it")
	_check(Props._held_look(_store(nest, [[EGG, 1]])) == [1, ""], "one egg in it")
	_check(Props._held_look(_store(nest, [[EGG, 2], ["core:campfire", 1]])) == [2, ""], "only the eggs are counted")
	_check(Props._held_look(_store(nest, [[EGG, 9]])) == [3, ""], "no more seen than it has models for")
	_check(Props._held_look(_store(feeder, [[GRAIN, Props.FEED_LOW]])) == [1, GRAIN], "a little feed")
	_check(Props._held_look(_store(feeder, [[GRAIN, Props.FEED_LOW + 1]])) == [2, GRAIN], "a trough full of feed")
	_check(Props._held_look(_store(feeder, [["resources:flint", 5]])) == [], "what no animal eats is not seen in a feeder")
	_check(Props._held_look(_store(feeder, [["resources:flint", 5], ["plants:sunflower_seeds", 3], [GRAIN, 30]]))
		== [1, "plants:sunflower_seeds"], "the first food in it is the one seen")
	_check(Props._held_look(_store("tools:chest", [[EGG, 5]])) == [], "an ordinary chest is shut")
	var press := "animals:cheese_press"
	var held := []
	for holds: Array in [[], ["animals:young_cheese"], ["animals:cheese"], ["animals:aged_cheese", "animals:young_cheese"], ["plants:kvass_wort", EGG]]:
		held.append(Props._held_look(_store(press, holds.map(func(id: String) -> Array: return [id, 1]))))
	_check(held == [[], [1, ""], [2, ""], [2, ""], []], "a press empty, with a young cheese, with a ripe one, with what is no cheese: %s" % [held])
	_check(VoxelProps.filled("cheese_press", 1).voxels != VoxelProps.filled("cheese_press", 2).voxels
		and VoxelProps.filled("cheese_press", 1).voxels != VoxelProps.prop("cheese_press").voxels, "each is drawn its own way")


## A heap of many droppings has a bigger model (an item's `heap_models`), another for each number, the bigger the more
## voxels; a thing without them lies as it is.
func _test_heap_looks() -> void:
	const DUNG := "animals:manure"
	var at := Vector3.ZERO
	var from: Array = Items.get_item(DUNG).heap_models
	_check(from.size() == 2 and Props.heap_look([DUNG, at, 0.0, 1]) == DUNG and Props.heap_look([DUNG, at, 0.0, from[0] - 1, 9.0]) == DUNG,
		"a few lie as one")
	_check(Props.heap_look([DUNG, at, 0.0, from[0]]) == DUNG + "#2" and Props.heap_look([DUNG, at, 0.0, {"n": from[1], "q": 50}, 9.0]) == DUNG + "#3",
		"more of them as a heap, many as a big one")
	_check(Props.heap_look([EGG, at, 0.0, 30]) == EGG, "eggs lie as eggs however many")
	var last := 0
	for suffix: String in ["", "_2", "_3"]:
		var m = VoxelProps.of_item(Items.get_item(DUNG), true, suffix)
		_check(m != null and m.voxels.size() > last, "the heap's model «%s» is bigger than the one before" % suffix)
		last = m.voxels.size() if m != null else last


## A bed shows the crumbs of what feeds it by how much it does: droppings, compost (what peas leave too), ash that lasts,
## pumice; each has a model of its own for it.
func _test_fed_looks() -> void:
	for one: Array in [[Props.FED, "animals:manure", "fertilises"], [Props.FED, "plants:compost", "fertilises"],
			[Props.FED_LASTING, "resources:volcanic_ash", "fertilises"], [Props.FED_WET, "resources:pumice", "keeps_wet"]]:
		var item := Items.get_item(one[1])
		_check(Props.fed_item(one[0], item[one[2]]).get("id", "") == one[1], "a bed fed with %s shows it" % one[1])
		_check(VoxelProps.of_item(item, true, "_bed") != null, "%s has crumbs of its own" % one[1])
	_check(Props.fed_item(Props.FED, Plants.BY_ID["plants:peas"].leaves_fed).get("id", "") == "plants:compost", "peas leave a bed as compost does")
	_check(Props.fed_item(Props.FED, 1.3).get("id", "") == "animals:manure" and Props.fed_item("|nothing", 1.0).is_empty(),
		"a number no item has now is shown as the nearest")


## The models of what is held: more eggs, more voxels; the feed in the trough in the food's own colours.
func _test_filled_models() -> void:
	var empty = VoxelProps.prop("nest")
	var last := -1
	for n in [1, 2, 3]:
		var m = VoxelProps.filled("nest", n)
		_check(m != null, "a nest with %d eggs has its model" % n)
		if m == null:
			continue
		var other := 0
		for p: Vector3i in m.voxels:
			other += 0 if empty.voxels.get(p, Color.TRANSPARENT) == m.voxels[p] else 1
		_check(other > last, "a nest with %d eggs is seen to hold more than with fewer" % n)
		last = other
	var trough = VoxelProps.prop("feeder")
	var low = Props._with_feed(trough, GRAIN, 1)
	var full = Props._with_feed(trough, GRAIN, 2)
	_check(low.voxels.size() > trough.voxels.size() and full.voxels.size() > low.voxels.size(),
		"feed lies in the trough, more in a full one: %d, %d, %d" % [trough.voxels.size(), low.voxels.size(), full.voxels.size()])
	_check(trough.voxels.keys().all(func(p: Vector3i) -> bool: return full.voxels[p] == trough.voxels[p]),
		"the trough itself is as it was")
	var colors := func(m) -> Dictionary:
		var out := {}
		for p: Vector3i in m.voxels:
			if not trough.voxels.has(p):
				out[m.voxels[p]] = true
		return out
	_check(colors.call(full) != colors.call(Props._with_feed(trough, "plants:sunflower_seeds", 2)),
		"seeds are not the colour of grain")


## A hen on her eggs is drawn over the straw toward the camera, so the nest's rim does not hide her, awake; the same
## hen asleep lies where she is, her head under her wing (the other of the two sitting frames).
func _test_on_the_nest() -> void:
	var c := Creatures.new()
	c._build_looks()
	var life := RemoteWildlife.new()
	c.wildlife = life
	var a := _hen(1)
	a.state = "rest"
	life.animals.append(a)
	c._on_born(a)
	c._process(0.05)
	var lies: Vector3 = c.sprite_of(a).position
	var asleep: int = a.frame
	a.broods = 2
	a.fresh = true
	c._process(0.05)
	var sits: Vector3 = c.sprite_of(a).position
	var off := (sits - lies) * PixelView.PIXELS_PER_UNIT
	_check(sits != lies and absf(off.y) < 0.01 and Vector2(off.x, off.z).dot(PixelView.up) < 0.0,
		"a brooding hen is drawn nearer the camera: %s" % off)
	_check(a.frame == asleep - 1, "awake on her eggs, not asleep (frames %d, %d)" % [a.frame, asleep])
	a.broods = -1
	a.fresh = true
	c._process(0.05)
	_check(c.sprite_of(a).position == lies and a.frame == asleep, "off her eggs she lies as before")
	c.free()
