extends RefCounted
## A character's album of collectible cards (Cards, decision 253): the parts got of each card and the cards put together
## of them. PARTS parts make a card of the first grade, SAME equal cards of a grade make one of the next, up to the
## gem. The parts are got for what the character does (CardDeeds), a few a day of each card; now and then one comes that
## fits any card (`wild`). A card put together may be taken out of the album as a thing and put into it again. The
## server decides; the client keeps a copy (Mirror). Saved with the player.

const Cards := preload("res://src/shared/content/cards.gd")
const Content := preload("res://src/shared/content/content.gd")

## What is kept of a card, in this order: the parts not yet put together, how many cards of each of the grades
## (Cards.GRADES), the best grade it was ever put together in (1 the first, 0 none), the day its first part came.
const PARTS := 0
const FIRST := 1
const BEST := 6
const DAY := 7
const FIELDS := 8
## How long after a part of a card the next one of it comes at the soonest, in days of the game: five in a row for five
## swings of one hammer would be no collecting.
const PAUSE := 0.12
## The most parts or cards of a kind counted, and the most parts that fit any card.
const MOST := 99999
const WILD_MOST := 999
## The ready blueprints one works on at most: past them the oldest is forgotten.
const WORKS_MOST := 8

## Card id -> what is kept of it (see PARTS), only for the cards some part of which was got.
var have := {}
## The parts that fit any card.
var wild := 0
## The ready blueprints the character laid out and works on (CardDeeds.laid): {"id", "lo", "hi" (the corners of the box
## its cells lie in), "all" (cells laid), "left" (ghost still), "stands" (built)} each.
var works: Array[Dictionary] = []
## What came today, by card: [the day, how many parts, when the next may come (Clock.now)].
var _today := {}

## Card `id` changed ("": the parts that fit any card did).
signal changed(id: String)
## The whole album was read anew (a save, from_dict).
signal reread
## A deed brought `n` parts of card `id` ("" one that fits any card): in the client's copy, as the server told (Mirror).
signal came(id: String, n: int)


## What is kept of card `id` (see PARTS), all zeros for one never had; a copy.
func of(id: String) -> Array:
	return have[id].duplicate() if have.has(id) else [0, 0, 0, 0, 0, 0, 0, 0]


## How many cards of grade `grade` (a place in Cards.GRADES) of card `id` lie in the album.
func count(id: String, grade: int) -> int:
	if not have.has(id) or grade < 0 or grade >= Cards.GRADES.size():
		return 0
	return have[id][FIRST + grade]


func parts(id: String) -> int:
	return have[id][PARTS] if have.has(id) else 0


## The richest grade of card `id` lying in the album, -1 for none.
func best_here(id: String) -> int:
	for g in range(Cards.GRADES.size() - 1, -1, -1):
		if count(id, g) > 0:
			return g
	return -1


## The richest grade card `id` was ever put together in or came in, -1 for none: what the album shows as opened.
func best(id: String) -> int:
	return have[id][BEST] - 1 if have.has(id) else -1


## A deed gave parts of card `card` (a record of Cards) at moment `now` (Clock.now): `n` for the first of the day and
## one for each after it, none sooner than PAUSE after the last. A rare deed, worth a whole card of the first grade or
## more, brings all its `n` each time, and one that is an `act` (a house built, not a rainbow that stands) without the
## pause. None past the card's `most` a day. How many came.
func give(card: Dictionary, n: int, now: float, act := false) -> int:
	var day := floori(now)
	var rare := n >= Cards.PARTS
	var t: Array = _today.get(card.id, [day, 0, 0.0])
	if t[0] != day:
		t = [day, 0, 0.0]
	if t[1] > 0 and now < t[2] and not (rare and act):
		return 0
	var come := mini(n if t[1] == 0 or rare else 1, int(card.get("most", 5)) - t[1])
	if come <= 0:
		return 0
	_today[card.id] = [day, t[1] + come, now + PAUSE]
	add_parts(card.id, come, day)
	return come


## `n` parts of card `id` more, on day `day`.
func add_parts(id: String, n: int, day: int) -> void:
	var c := _card(id, day)
	c[PARTS] = mini(MOST, c[PARTS] + n)
	changed.emit(id)


## One more part that fits any card; whether there was room for it.
func add_wild() -> bool:
	if wild >= WILD_MOST:
		return false
	wild += 1
	changed.emit("")
	return true


## A part that fits any card goes to card `id`, on day `day`; whether there was one.
func use_wild(id: String, day: int) -> bool:
	if wild <= 0 or not Cards.has(id):
		return false
	wild -= 1
	changed.emit("")
	add_parts(id, 1, day)
	return true


## How many cards of grade `grade` of card `id` can be put together now: of the parts, or of the cards of the grade
## before.
func can_make(id: String, grade: int) -> int:
	if not have.has(id) or grade < 0 or grade >= Cards.GRADES.size():
		return 0
	return have[id][PARTS] / Cards.PARTS if grade == 0 else have[id][FIRST + grade - 1] / Cards.SAME


## Puts together all the cards of grade `grade` of card `id` that can be; how many.
func make(id: String, grade: int) -> int:
	var n := can_make(id, grade)
	if n <= 0:
		return 0
	var c: Array = have[id]
	if grade == 0:
		c[PARTS] -= n * Cards.PARTS
	else:
		c[FIRST + grade - 1] -= n * Cards.SAME
	c[FIRST + grade] = mini(MOST, c[FIRST + grade] + n)
	c[BEST] = maxi(c[BEST], grade + 1)
	changed.emit(id)
	return n


## A card of grade `grade` of card `id` leaves the album; whether there was one.
func take_out(id: String, grade: int) -> bool:
	if count(id, grade) <= 0:
		return false
	have[id][FIRST + grade] -= 1
	changed.emit(id)
	return true


## A card of grade `grade` of card `id` comes into the album, on day `day`; whether it could.
func put_in(id: String, grade: int, day: int) -> bool:
	if not Cards.has(id) or grade < 0 or grade >= Cards.GRADES.size() or count(id, grade) >= MOST:
		return false
	var c := _card(id, day)
	c[FIRST + grade] += 1
	c[BEST] = maxi(c[BEST], grade + 1)
	changed.emit(id)
	return true


## How many of the cards of `list` (records of Cards) were ever put together, in any grade.
func opened(list: Array) -> int:
	var n := 0
	for r: Dictionary in list:
		if best(r.id) >= 0:
			n += 1
	return n


## The cards that can be put together now, in some grade, by id.
func ready() -> PackedStringArray:
	var out: PackedStringArray = []
	for id: String in have:
		for g in Cards.GRADES.size():
			if can_make(id, g) > 0:
				out.append(id)
				break
	return out


func _card(id: String, day: int) -> Array:
	if not have.has(id):
		have[id] = [0, 0, 0, 0, 0, 0, 0, day]
	return have[id]


## Takes what the server told of the album (Protocol.ALBUM): all of it (`whole`) or only the cards that changed, and the
## parts that fit any card.
func take(whole: bool, cards: Dictionary, any: int) -> void:
	if whole:
		have.clear()
	var new := []
	for id: Variant in cards:
		var c := card_from(cards[id])
		if id is String and Cards.has(id) and not c.is_empty():
			have[id] = c
			new.append(id)
	wild = clampi(any, 0, WILD_MOST)
	for id: String in new:
		changed.emit(id)
	changed.emit("")


func to_dict() -> Dictionary:
	return {"cards": have.duplicate(true), "wild": wild, "today": _today.duplicate(true), "works": works.map(
		func(w: Dictionary) -> Array:
			return [w.id, w.lo.x, w.lo.y, w.lo.z, w.hi.x, w.hi.y, w.hi.z, w.all, w.left, w.stands])}


## Cards the content no longer has are left out.
func from_dict(d: Dictionary) -> void:
	have.clear()
	_today.clear()
	wild = clampi(_whole(d.get("wild")), 0, WILD_MOST)
	var cards: Variant = d.get("cards")
	if cards is Dictionary:
		for k: Variant in cards:
			var c := card_from(cards[k])
			var id := Content.canon("cards", str(k))
			if Cards.has(id) and not c.is_empty():
				have[id] = c
	var today: Variant = d.get("today")
	if today is Dictionary:
		for k: Variant in today:
			var t: Variant = today[k]
			var id := Content.canon("cards", str(k))
			if Cards.has(id) and t is Array and t.size() == 3 and (t[2] is float or t[2] is int):
				_today[id] = [_whole(t[0]), clampi(_whole(t[1]), 0, MOST), float(t[2])]
	works.clear()
	var old: Variant = d.get("works")
	if old is Array:
		for v: Variant in old:
			if v is Array and v.size() == 10 and works.size() < WORKS_MOST:
				var n: Array = v.slice(1).map(_whole)
				works.append({"id": str(v[0]), "lo": Vector3i(n[0], n[1], n[2]), "hi": Vector3i(n[3], n[4], n[5]),
					"all": n[6], "left": n[7], "stands": n[8]})
	reread.emit()


## What is kept of a card as a save or the server told it (`v`), [] for what is none.
static func card_from(v: Variant) -> Array:
	if not v is Array or v.size() != FIELDS:
		return []
	var out := []
	for i in FIELDS:
		out.append(clampi(_whole(v[i]), 0, MOST))
	out[BEST] = mini(out[BEST], Cards.GRADES.size())
	return out


static func _whole(v: Variant) -> int:
	return int(v) if v is int or (v is float and is_finite(v)) else 0
