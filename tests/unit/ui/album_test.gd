extends "res://tests/unit/test_case.gd"
## The collectible cards (Cards, Album, CardDeeds, CardThings): the parts a deed brings, how cards are put together and
## kept, the deeds the session tells of, a card as a thing.

const Cards := preload("res://src/shared/content/cards.gd")
const Album := preload("res://src/shared/game/player/album.gd")
const CardDeeds := preload("res://src/shared/game/player/card_deeds.gd")
const CardThings := preload("res://src/shared/game/player/card_things.gd")
const CardMini := preload("res://src/client/common/card_mini.gd")
const CardFace := preload("res://src/client/ui/book/card_face.gd")
const CardNames := preload("res://src/client/ui/book/card_names.gd")
const CardMaking := preload("res://src/client/ui/book/card_making.gd")
const CardSheet := preload("res://src/client/ui/book/card_sheet.gd")
const CardStage := preload("res://src/client/ui/book/card_stage.gd")
const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")

const BEAR := "core:bear"


func run() -> void:
	_test_registry()
	_test_pace()
	_test_making()
	_test_saving()
	_test_deeds()
	_test_run_of_fish()
	_test_together()
	_test_ready_blueprint()
	_test_thing()
	_test_whole()
	_test_reach()
	_test_body()
	_test_flip()
	_test_show()
	_test_knock()
	_test_sheet()


## Every shelf has its cards, every card a way somebody can go.
func _test_registry() -> void:
	_check(Cards.ALL.size() >= 100, "cards: more than a hundred of them: %d" % Cards.ALL.size())
	for c: String in Cards.CATEGORIES:
		_check(not Cards.SHELVES.get(c, []).is_empty(), "cards: shelf %s is not empty" % c)
		_check(Cards.CATEGORY_NAMES.has(c), "cards: shelf %s has a name" % c)
	_check(Cards.GRADE_NAMES.size() == Cards.GRADES.size(), "cards: each grade has a name")
	_check(Cards.parts_of(0) == 4 and Cards.parts_of(4) == 324, "cards: four parts to a sketch, 324 to a gem")
	_check(Cards.of("near", "animals:bear").any(func(c: Array) -> bool: return c[0].id == BEAR), "cards: a bear near is a deed of the bear's card")
	_check(not Cards.of("harvest", "plants:carrot").is_empty(), "cards: a way with no subject takes any")
	_check(Cards.of("near", "animals:none").is_empty(), "cards: nothing for what no card names")
	_check(Cards.check().is_empty(), "cards: no problems: %s" % Cards.check())
	var small := Cards.ALL.filter(func(c: Dictionary) -> bool: return not CardMini.valid(c.get("mini", ""))).map(
		func(c: Dictionary) -> String: return c.id)
	_check(small.is_empty(), "cards: each has its small picture (tools/art/cards/make_cards.py minis): %s" % [small])


## The first deed of a day brings its parts, the next ones one each and not at once, no more than `most` a day; a rare
## act brings all its parts each time.
func _test_pace() -> void:
	var a := Album.new()
	var bear := Cards.get_record(BEAR)
	_check(a.give(bear, 2, 3.0) == 2, "album: the first deed of a day brings both parts")
	_check(a.give(bear, 2, 3.05) == 0, "album: the next one not at once")
	_check(a.give(bear, 2, 3.0 + Album.PAUSE + 0.001) == 1, "album: later it brings one")
	var came := 3
	for i in 40:
		came += a.give(bear, 2, 3.3 + i * 0.015)
	_check(came == int(bear.most), "album: no more than %d a day: %d" % [bear.most, came])
	_check(a.give(bear, 2, 4.0) == 2, "album: a new day begins anew")
	var sail := Cards.get_record("core:shipwright")
	_check(a.give(sail, 4, 5.0, true) == 4 and a.give(sail, 4, 5.01, true) == 4 and a.give(sail, 4, 5.02, true) == 0,
		"album: a rare act brings all its parts each time, up to the day's most")
	var rainbow := Cards.get_record("core:rainbow")
	_check(a.give(rainbow, 4, 5.0) == 4 and a.give(rainbow, 4, 5.01) == 0, "album: a rainbow that stands is one deed")


## Four parts make a sketch, three equal cards the next grade; all of a rung at once; nothing out of nothing.
func _test_making() -> void:
	var a := Album.new()
	_check(a.make(BEAR, 0) == 0 and a.make("nobody:here", 0) == 0 and a.make(BEAR, 9) == 0 and a.make(BEAR, -1) == 0,
		"album: nothing is made of nothing")
	a.add_parts(BEAR, 14, 0)
	_check(a.can_make(BEAR, 0) == 3 and a.make(BEAR, 0) == 3 and a.parts(BEAR) == 2, "album: 14 parts are three sketches and two parts")
	_check(a.best(BEAR) == 0 and a.best_here(BEAR) == 0, "album: the sketch is the best yet")
	_check(a.make(BEAR, 1) == 1 and a.count(BEAR, 0) == 0 and a.count(BEAR, 1) == 1, "album: three sketches are a copper card")
	_check(a.make(BEAR, 2) == 0, "album: one copper card is no silver one")
	a.add_parts(BEAR, 324 - 14, 0)
	for g in Cards.GRADES.size():
		a.make(BEAR, g)
	# The copper card made before lies aside of the others: 324 parts in all make one gem card.
	for g in Cards.GRADES.size():
		a.make(BEAR, g)
	_check(a.count(BEAR, 4) == 1 and a.parts(BEAR) == 0, "album: 324 parts are one gem card: %s" % [a.of(BEAR)])
	_check(a.ready().is_empty() and a.opened(Cards.SHELVES.beast) == 1, "album: one card opened, none waits")
	_check(not a.use_wild(BEAR, 1), "album: no special part to add")
	a.add_wild()
	_check(a.use_wild("core:wolf", 1) and a.parts("core:wolf") == 1 and a.wild == 0, "album: a special part goes to any card")
	_check(not a.use_wild("nobody:here", 1), "album: but to one there is")


## The album is saved whole and read back; a broken save gives what of it reads.
func _test_saving() -> void:
	var a := Album.new()
	a.add_parts(BEAR, 9, 4)
	a.make(BEAR, 0)
	a.add_wild()
	a.give(Cards.get_record("core:fox"), 2, 4.5)
	a.works.append({"id": "core:hut", "lo": Vector3i(1, 2, 3), "hi": Vector3i(4, 5, 6), "all": 30, "left": 4, "stands": 26})
	var b := Album.new()
	b.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	_check(b.of(BEAR) == a.of(BEAR) and b.wild == 1 and b.works == a.works, "album: read back as it was")
	_check(b.give(Cards.get_record("core:fox"), 2, 4.52) == 0, "album: what came today is kept too")
	b.from_dict({"cards": {"nobody:here": [1, 1, 1, 1, 1, 1, 1, 1], BEAR: [1, 2], "core:owl": ["x", -4, 2.0, 0, 0, 0, 9, 0]}, "wild": "many",
		"today": 5, "works": [[1]]})
	_check(b.have.keys() == ["core:owl"] and b.of("core:owl")[2] == 2 and b.of("core:owl")[Album.BEST] == Cards.GRADES.size() and b.wild == 0,
		"album: a broken save: %s" % [b.have])


## The deeds of a session: the land, the weather, a beast near, one killed, a crop, a trade, a duel.
func _test_deeds() -> void:
	var s = _session()
	var who = _album_player(s, 1)
	var got := {}
	s.deeds.paid.connect(func(_p, id: String, n: int) -> void: got[id] = int(got.get(id, 0)) + n)
	s.actions.did.emit(who, "harvest", "plants:carrot")
	_check(got.get("core:vegetables", 0) == 2, "deeds: a harvest: %s" % [got])
	s.actions.met.emit(who, "creatures", "animals:wolf", "killed")
	_check(got.get("core:wolf", 0) == 2 and got.get("core:against_wolf", 0) == 4, "deeds: a wolf killed: %s" % [got])
	s.actions.met.emit(who, "plants", "plants:apple", "gathered")
	_check(got.get("core:orchard", 0) == 2, "deeds: fruit off a tree: %s" % [got])
	var other = _album_player(s, 2)
	s.trades.swapped.emit([1, 2])
	_check(who.album.parts("core:barter") == 4 and other.album.parts("core:barter") == 4, "deeds: a trade is a deed of both")
	var duel := {"ids": [1, 2], "names": {1: "A", 2: "B"}, "kept": {1: [100.0, 0.0], 2: [100.0, 0.0]}, "at": Vector3.ZERO}
	s.duels._end(duel, [who, other], "[the_duel_broke_off]", [])
	_check(who.album.parts("core:duel") == 0, "deeds: a duel broken off is none")
	s.duels._end(duel, [who, other], "[the_duel_of_s_and_s_is_a_draw]", ["A", "B"], 2)
	_check(who.album.parts("core:duel") == 4, "deeds: a duel lost is one")
	s.deeds.met(who, "records", "animals:pike", "1")
	_check(who.album.parts("core:pike") == 2, "deeds: a fish weighed")
	var had: Dictionary = who.album.to_dict()
	s.deeds.met(who, "records", "animals:ladybird", "80")
	_check(who.album.to_dict() == had, "deeds: the size of another find is none")
	s.workshops[0].made.emit({"makes": "plants:flatbread", "at": "tools:kiln"})
	_check(who.album.parts("core:bread") == 2 and who.album.parts("core:potter") == 2, "deeds: a thing made, and the station it was made at")
	s.workshops[0].made.emit({"makes": "resources:none", "at": ""})
	s.close()
	s.workshops.clear()


## A fish of a run (Phenomena.BROUGHT, the salmon going to spawn) counts for the card of its kind whatever it is caught as, and
## the run itself is met by seeing one of them near, not by standing in its woods.
func _test_run_of_fish() -> void:
	var run := "animals:salmon_run"
	var s = _session()
	var who = _album_player(s, 1)
	for kind: String in Phenomena.get_record(run).runs:
		var catch: String = AiRules.SPECIES[kind].catch
		_check(Cards.of("fished", catch).any(func(c: Array) -> bool: return c[0].id == "core:salmon"),
			"cards: %s caught is a deed of the salmon's card" % catch)
	s.clock.calendar.pin = run
	s.clock.calendar.step(s.clock, 1)
	var land: int = Phenomena.lands_of(Phenomena.get_record(run)).keys()[0]
	s.deeds._sky(who, s.clock, s.world, land, 0.0, Vector3i.ZERO, {})
	_check(who.album.parts("core:salmon") == 0, "deeds: a run is not met by standing in its woods")
	var fish := {"gone": false, "near": true, "owner": -1, "state": "run", "kind": Phenomena.get_record(run).runs[0],
		"pos": who.position}
	s.deeds._beasts(who, {"animals": [fish], "clock": s.clock}, 0.0)
	_check(who.album.parts("core:salmon") == 4, "deeds: one of its fish near is the run met: %d" % who.album.parts("core:salmon"))
	s.close()
	s.workshops.clear()


## A ready blueprint laid out is a deed once none of its ghost cells is left and most of it stands; rubbed out it is not.
func _test_ready_blueprint() -> void:
	var s = _session()
	var who = _album_player(s, 1)
	var cells: Array[Vector3i] = []
	for x in 10:
		cells.append(Vector3i(x, 1, 0))
		s.plans.cells[cells[-1]] = "materials:planks"
	s.deeds.laid(who, "core:hut", cells)
	_check(who.album.works.size() == 1, "deeds: the blueprint laid is remembered")
	for c in cells:
		s.world.set_cell(c.x, c.y, c.z, 1)
		s.plans.cells.erase(c)
		s.plans.changed.emit([c], "")
	_check(who.album.works.is_empty() and who.album.parts("core:hut") == 4, "deeds: built whole it is a deed: %s" % [who.album.of("core:hut")])
	for c in cells:
		s.world.set_cell(c.x, c.y, c.z, 0)
		s.plans.cells[c] = "materials:planks"
	s.deeds.laid(who, "core:hut", cells)
	s.plans.cells.clear()
	s.plans.changed.emit(cells, "")
	_check(who.album.works.is_empty() and who.album.parts("core:hut") == 4, "deeds: rubbed out it is none")
	s.close()


## A card out of the album is a thing that says which one it is, and goes into another's album.
func _test_thing() -> void:
	var s = _session()
	var who = _album_player(s, 1)
	var it := CardThings.item()
	_check(it != "", "card: there is an item for it")
	_check(CardThings.read("core:bear|2") == [BEAR, 2] and CardThings.read("core:bear|9").is_empty() and CardThings.read("x").is_empty()
		and CardThings.clean_text("nobody:here|1") == "", "card: its text is read, a broken one is not")
	_check(not CardThings.take_out(who, BEAR, 0), "card: none to take out")
	who.album.put_in(BEAR, 2, 0)
	_check(CardThings.take_out(who, BEAR, 2) and who.album.count(BEAR, 2) == 0 and who.album.best(BEAR) == 2, "card: out of the album, still opened there")
	var at := -1
	for i in who.inventory.slots.size():
		if who.inventory.slots[i] != null and who.inventory.slots[i][0] == it:
			at = i
	_check(at >= 0 and Inventory.text_of(who.inventory.slots[at]) == "core:bear|2", "card: in the bag it says which it is")
	_check(ItemIcons.glow_of(who.inventory.slots[at]) == HotbarSlot.CARD_TINTS + 2 and ItemIcons.glow_of(null) == -1
		and ItemIcons.glow_of([it, 1]) == -1 and ItemIcons.glow_of(Inventory.stack("resources:stone", 1, 0, null, 95)) == 4,
		"card: its cell glows by its grade, another thing's by its quality")
	_check(HotbarSlot.CARD_TINTS == Quality.GRADES.size()
		and HotbarSlot.GRADE_TINTS.size() == HotbarSlot.CARD_TINTS + Cards.GRADES.size(), "card: a glow to every grade")
	_check(CardThings.put_in(who, at) and who.album.count(BEAR, 2) == 1 and who.inventory.count(it) == 0, "card: and back into the album")
	who.inventory.add(it, 1)
	_check(not CardThings.put_in(who, 0), "card: a blank one goes into no album")
	_check(Placed.sign_text(it, "core:bear|3") == "core:bear|3" and Placed.sign_text(it, "core:bear|7") == "", "card: hung it keeps its text")
	s.close()


## A melody lasts, so the looks at it in a row are one deed; whoever of those near plays along counts, not the nearest alone.
func _test_together() -> void:
	var s = _session()
	var who = _album_player(s, 1)
	var listener = _album_player(s, 2)
	var other = _album_player(s, 3)
	s.music.playing[1] = {}
	s.deeds._together(who, s, 5.0)
	_check(who.album.parts("core:concert") == 0, "together: a melody alone is no concert")
	s.music.playing[3] = {}
	for i in 3:
		for p in [who, listener, other]:
			s.deeds._together(p, s, 5.0 + i * 0.001)
	_check([who, listener, other].map(func(p) -> int: return p.album.parts("core:concert")) == [4, 0, 4],
		"together: a melody of two, a listener between them: %s" % [who.album.have])
	s.deeds._together(who, s, 5.0 + Album.PAUSE + 0.01)
	_check(who.album.parts("core:concert") == 8, "together: another melody after a while")
	s.music.playing.clear()
	s.close()
	s.workshops.clear()


func _session():
	return Session.new(_flat(), null, Clock.new(), Rules.new(), Placed.new())


func _album_player(s, id: int):
	var who := AlbumPlayer.new()
	who.id = id
	who.clock = s.clock
	s.add_player(who, Workshop.new(who, s.placed, s.rules))
	return who


class AlbumPlayer extends Who:
	const AlbumScript := preload("res://src/shared/game/player/album.gd")
	var id := 0
	var clock = null
	var world = null
	var placed = null
	var rooms = null
	var wildfire = null
	var rules = null
	var album := AlbumScript.new()

	func nag(_key: String, _text: String) -> void:
		pass

	func say(_text: String) -> void:
		pass


## Nothing of a frame touches the edge of its canvas, where it would be cut off (the gem's crystals were).
func _test_whole() -> void:
	for g in Cards.GRADES.size():
		var img: Image = (load(CardFace.FRAME % (g + 1)) as Texture2D).get_image()
		var wide := int(CardFace.CANVAS.x)
		_check(img.get_width() == wide * 4, "card: the frame %d has four pictures of the canvas's width" % (g + 1))
		var cut := 0
		for y in int(CardFace.CANVAS.y):
			cut += int(img.get_pixel(wide * 2, y).g > 0.0) + int(img.get_pixel(wide * 3 - 1, y).g > 0.0)
		for x in wide:
			cut += int(img.get_pixel(wide * 2 + x, 0).g > 0.0) + int(img.get_pixel(wide * 2 + x, int(CardFace.CANVAS.y) - 1).g > 0.0)
		_check(cut == 0, "card: the frame %d is whole, %d of its points are on the canvas's edge" % [g + 1, cut])
		var high := -99.0
		for y in int(CardFace.CANVAS.y):
			for x in range(wide * 2, wide * 3):
				var c := img.get_pixel(x, y)
				if c.g8 > 200:
					high = maxf(high, c.r8 / 3.0 - 48.0)
		_check(high <= CardFace.LOOKS[g].high, "card: nothing of the frame %d is higher than its look tells, %.1f" % [g + 1, high])


## A card asked for while another turns over is the one that is shown in the end, whenever it is asked for.
func _test_flip() -> void:
	var bear := Cards.get_record(BEAR)
	for steps in [1, 4, 8, 10, 14]:
		var stage := CardStage.new()
		stage.size = CardFace.BODY
		stage.show_card(bear, 1)
		stage.show_card(bear, 2, 4, true)
		for i in steps:
			stage._process(0.05)
		stage.show_card(bear, 4, 4, true)
		for i in 40:
			stage._process(0.05)
		_check(stage.face.grade == 4, "card: asked for %.2f s into a flip it is shown after it" % (steps * 0.05))
		stage.free()


## A card however turned and moved is drawn whole: every corner of it lies in the rect it is drawn in.
func _test_reach() -> void:
	var stage := CardStage.new()
	stage.show_card(Cards.get_record(BEAR), 4)
	var face := stage.face
	face.set_anchors_preset(Control.PRESET_TOP_LEFT)
	face.size = CardFace.BODY * 1.3
	for turn: Vector3 in [Vector3.ZERO, Vector3(0.6, 0.9, 0.1), Vector3(-0.5, 1.4, -0.3), Vector3(0.2, -1.49, 1.0)]:
		face.turn = turn
		face.lift = Vector3(3.0, -5.0, 60.0)
		var held := face.reach()
		for x: float in [-96.0, 96.0]:
			for y: float in [-136.0, 136.0]:
				var p := face._basis() * Vector3(x, y, 0.0) + face.lift
				var at := Vector2(p.x, p.y) * CardFace.EYE / (CardFace.EYE - p.z) * face.zoom() + face.size * 0.5
				_check(held.has_point(at), "card: turned by %s its corner %s is in what is drawn" % [turn, Vector2(x, y)])
	stage.free()


## A thing of a collection shown alone is drawn only where it is: all of it, and as a card again all of the card.
func _test_body() -> void:
	var names := CardNames.new()
	for c: Dictionary in Cards.OF.values():
		var face := CardFace.new()
		face.moving = true
		face.show_thing(c, names)
		var held := Rect2(face.own.position + CardFace.BODY * 0.5 - Vector2(CardFace.ORIGIN), face.own.size)
		var img: Image = face._picture.get_image()
		var fine := CardFace.AREA.x * 3 / img.get_width() + 1
		var wide := CardFace.AREA.x / fine
		var left := 0
		var tall := 0
		for y in img.get_height():
			for x in wide:
				var g := roundi(img.get_pixel(wide * 2 + x, y).r * 255.0)
				if g > 60:
					tall = maxi(tall, g % 61 - 30)
					left += int(not held.encloses(Rect2(x * fine, y * fine, fine, fine)))
		_check(left == 0 and face.high >= tall * 0.75 and face.own.get_area() < CardFace.CANVAS.x * CardFace.CANVAS.y * 0.8,
			"card: %s alone is drawn whole and little beside it: %d spots left out, %s, %.1f high" % [c.id, left, face.own, face.high])
		face.show_card(c, 4, names)
		_check(face.own == Rect2(-CardFace.CANVAS * 0.5, CardFace.CANVAS), "card: %s as a card again is drawn whole" % c.id)
		face.free()
	names.free()


## What is heard and asked for by the show of a card put together, without a game.
class Ears extends Node:
	class Voice extends RefCounted:
		var said := []
		func play(id: String, _at := Vector3.INF, _volume := 1.0, _pitch := 1.0, _bus := "", variant := -1, _from := 0.0) -> Dictionary:
			said.append([id, variant])
			return {}
	class Sets extends RefCounted:
		func value(_key: String) -> Variant:
			return 0
	var sound := Voice.new()
	var settings := Sets.new()


## A card put together is shown to its end in every grade: what makes it lands one after another, gathers, bursts, and the
## new card comes to rest. A tap hurries it: two are enough whenever they come.
func _test_show() -> void:
	const STEP := 1.0 / 30.0
	for g in Cards.GRADES.size():
		for tapped: float in [-1.0, 0.0, 0.7, 1.5, 2.2]:
			var ears := Ears.new()
			var stage := CardStage.new()
			stage.size = CardFace.BODY
			var show := CardMaking.new(ears, stage, Cards.get_record(BEAR), g)
			show.set_anchors_preset(Control.PRESET_TOP_LEFT)
			show.size = Vector2(300.0, 650.0)
			var t := 0.0
			var taps := 0
			var drawn := _drawn_as_seen(show)
			while show.going() and t < 9.0:
				if tapped >= 0.0 and t >= tapped + taps * 0.1 and taps < 2:
					show.hurry()
					taps += 1
				show._process(STEP)
				stage._process(STEP)
				t += STEP
				drawn = drawn and _drawn_as_seen(show)
			_check(drawn, "card: no light of the show of grade %d is on the screen in a frame that does not draw it" % g)
			_check(not show.going() and stage.face.grade == g and stage.visible, "card: the show of grade %d comes to its end" % g)
			if tapped < 0.0:
				var said: Array = ears.sound.said.map(func(s: Array) -> String: return s[0])
				var lands := said.count("card_lands")
				_check(lands == (CardMaking.PARTS.size() if g == 0 else CardMaking.PLACES.size()) and said.slice(lands) == ["card_gather", "card_made"],
					"card: what is heard as grade %d is put together: %s" % [g, said])
				_check(ears.sound.said[-1][1] == g, "card: the burst sounds by its grade")
				_check(t < 5.0, "card: the show of grade %d is not long: %.1f s" % [g, t])
				for home: bool in [true, false]:
					_leaves(show, home)
			else:
				_check(t < tapped + 0.35, "card: two taps from %.1f s on end the show of grade %d: %.2f s" % [tapped, g, t])
			show.free()
			ears.free()


## The card of show `show` is put away (CardViewer): it sheds something on its way and throws more at the end of it, a wave
## of light spreads where it has a `home`, all of that is soon over and nothing of the show is left on the screen.
func _leaves(show: CardMaking, home: bool) -> void:
	const STEP := 1.0 / 30.0
	const WAY := 0.74
	var g: int = show._grade
	var told := "grade %d, %s" % [g, "with a home" if home else "with none"]
	var drawn := true
	var t := 0.0
	show.leave()
	while t < WAY:
		t += STEP
		var left := maxf(0.0, 1.0 - t / WAY)
		show.shed(Rect2(Vector2(150.0, 300.0) * left, CardFace.BODY * maxf(left, 0.1)), STEP, left)
		show._process(STEP)
		drawn = drawn and _drawn_as_seen(show)
	var shed := show._bits.size()
	show.land(Rect2(Vector2.ZERO, CardFace.BODY * 0.1), home)
	_check(shed > 0 and show._bits.size() > shed and show.flying(), "card: it sheds on its way off and throws more at the end of it (%s): %d, %d" % [
		told, shed, show._bits.size()])
	_check((show._t - show._landed_at < CardMaking.WAVE) == home, "card: a wave of light where it lies alone (%s)" % told)
	t = 0.0
	while show.flying() and t < 5.0:
		t += STEP
		show._process(STEP)
		drawn = drawn and _drawn_as_seen(show)
	_check(t < 1.5, "card: its last sparks are soon out (%s): %.2f s" % [told, t])
	_check(drawn and not show._before.visible and not show._behind.visible and show._dark.color.a == 0.0,
		"card: and nothing of the show is left on the screen (%s)" % told)
	show._landed_at = -INF


## A knock (CardStage.knock) sends the card back, nods it and lights it up, and in a second and a half it is as it would have
## been without one; a stage that takes the place of another rocks on from where that one is.
func _test_knock() -> void:
	const STEP := 1.0 / 60.0
	for g in Cards.GRADES.size():
		var stages: Array[CardStage] = [CardStage.new(), CardStage.new()]
		for stage in stages:
			stage.size = CardFace.BODY
			stage.show_card(Cards.get_record(BEAR), g)
		for i in 50:
			stages[0]._process(STEP)
		var was: CardFace = stages[0].face
		var face: CardFace = stages[1].face
		stages[1].go_on(stages[0])
		_check(face.turn == was.turn and face.lift == was.lift and face.moment == was.moment, "card: a stage goes on from where another is, grade %d" % g)
		stages[1].knock(Vector3(2.4, -1.6, 620.0))
		var deep := 0.0
		var lit := 0.0
		var nods := 0.0
		for i in 90:
			for stage in stages:
				stage._process(STEP)
			deep = minf(deep, face.lift.z - was.lift.z)
			lit = maxf(lit, face.lit.a)
			nods = maxf(nods, absf(face.turn.x - was.turn.x))
		_check(deep < -10.0 and lit > 0.4 and nods > 0.05, "card: a knock is seen, grade %d: %.0f deep, light %.2f, nods %.2f" % [g, deep, lit, nods])
		_check(face.turn.distance_to(was.turn) < 0.02 and face.lift.distance_to(was.lift) < 1.0 and face.lit.a == 0.0,
			"card: and is over in a second and a half, grade %d: %s of %s, %s of %s" % [g, face.turn, was.turn, face.lift, was.lift])
		for stage in stages:
			stage.free()


## Is each picture of light of the show drawn in this frame when it is shown? What is not holds what the memory did, on a
## phone rubbish.
func _drawn_as_seen(show: CardMaking) -> bool:
	for l: CardMaking.Layer in [show._behind, show._before]:
		if l.visible != (l._view.render_target_update_mode == SubViewport.UPDATE_ALWAYS):
			return false
	return true


## A sheet of small cards laid anew is empty in that very frame, before any of them is drawn.
func _test_sheet() -> void:
	var sheet := CardSheet.new()
	sheet.lay(6, Vector2(41.5, 52.2), [BEAR])
	sheet.put(0, Cards.get_record(BEAR), 2)
	sheet._process(0.0)
	_check(sheet.done() and sheet._faces[0].visible, "card: a small card is drawn when its turn comes")
	sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sheet.lay(6, Vector2(60.0, 75.0), [BEAR])
	_check(sheet.render_target_update_mode == SubViewport.UPDATE_ONCE and sheet.render_target_clear_mode == SubViewport.CLEAR_MODE_ONCE,
		"card: a sheet laid anew is wiped in the same frame")
	_check(sheet._faces.all(func(f: CardFace) -> bool: return not f.visible), "card: and nothing of the old one is drawn on it")
	sheet.free()
