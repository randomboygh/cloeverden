extends RefCounted
## A bag of item stacks: a number of slots (more with a bag worn on the back, see gear), each empty or holding one item id up
## to its stack size, and the weight of it all (plan/design/character.md). Weight has a
## limit from strength: past it the carrier slows down (see speed_factor) but may
## still pick things up. A tool wears with use (see wear_tool): its slot keeps how many
## swings it has taken, and its text how many a whetstone has ground off it for good (sharpen). A chest taken up with things in it keeps them (its contents,
## as to_dict() gives them) and weighs them too. Food that spoils (Items.spoils) keeps
## in the same place of its slot how far it has gone off (see spoil): stacks of it join
## whatever their age, at the age of the two together. Shared, so the server can keep
## the same bag.

const Dishes := preload("res://src/shared/content/dishes.gd")
const Items := preload("res://src/shared/content/items.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Picture := preload("res://src/shared/game/people/picture.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const Choices := preload("res://src/shared/game/player/choices.gd")
const Dice := preload("res://src/shared/game/dice.gd")
const Specimens := preload("res://src/shared/game/player/specimens.gd")

## Slots of a bag without a backpack, and the weight carried at full pace (kg) with no
## strength (Character sets weight_limit from SkillSet.carry_bonus).
const SLOTS := 16
## The first row of slots, shown on the hotbar (taken into a hand from there).
const HOTBAR := 8
const WEIGHT_LIMIT := 40.0
## Past the limit the pace falls steadily, to OVERLOAD_PACE at OVERLOAD times the limit.
const OVERLOAD := 1.5
const OVERLOAD_PACE := 0.15
## How far food has gone off, kept in a slot: 0 fresh, ROTTEN spoiled (it turns into its
## Items.rots_to then).
const ROTTEN := 10000
## Time spoils food in steps of this many game days (at the full rate), so a slot changes
## only now and then, and is told (changed) when it crosses a TELL_AGE of its age.
const SPOIL_STEP := 0.005
const TELL_AGE := 500
## Quality of a thing, MIN_QUALITY..MAX_QUALITY (plan/design/crafting.md, «Качество»):
## NORMAL is what a thing of an older save, or one nothing has said otherwise of, has. Past
## Quality.MAX are the masterpieces of a practised hand (Mastery).
const NORMAL := Items.NORMAL_QUALITY
const MIN_QUALITY := Quality.MIN
const MAX_QUALITY := Quality.BEST
## The most slots a playtest may add to a bag (see grow).
const MOST_GROWN := 2048
## The longest sign text a slot of a save keeps (Placed.sign_text cuts it to the sign's): a
## written book's (Books.MOST_TEXT: its words and a page's picture) the longest.
const TEXT_MOST := 2900
## The longest id of a recipe a work keeps: a dish of a pot names all it is of (Dishes).
const RECIPE_MOST := 400
## Which stacks of a thing are counted or taken (count, remove): all, all but the fine finds (Specimens), those alone.
const ANY := 0
const PLAIN := 1
const FINE := 2
## The most works done a station keeps for makers who are away (finished), and things it remembers what it made of.
const FINISHED_MOST := 64

signal changed

## Each slot: [id, count], [id, count, worn] for a tool that has taken `worn` swings or
## food that has gone off by `worn` (of ROTTEN), [id, 1, 0, contents] for a chest with
## things in it, [id, count, worn, contents or null, quality] for things of a quality
## other than NORMAL (see quality, held), [id, count, worn, null, quality, text] for a
## sign with words on it, taken up from where it stood (see text_of), or for a thing
## dyed, the id of its dye as the text (see dye_of), and after it the name of whoever made
## a thing that carries it (Marks, maker_of) and the strokes ground off a tool (ground_of),
## or null for an empty one. Stacks of one item
## join whatever their quality, at the quality of the two together; signs only with the
## same words, dyed things only of the same dye, marked things only of the same maker.
var slots: Array = []
var weight_limit := WEIGHT_LIMIT
## Whether a chest with things in it may go in (not into another chest).
var nests := true
## Whether a raft or a boat with things in it may go in, or a bag that holds one (not into the cargo of another, Vessels):
## else they would lie one in another without end.
var hulls := true
## What is worn on the body, by slot (Items.wear_on: head, body, legs, feet, back, quiver):
## the worn item's id. A worn thing has left the bag's slots for its body slot (see
## wear, user's pick 2026-12-13); it weighs with the bag and comes back into a free slot
## when taken off. A bag on the back adds its Items.bag_slots after the `base` slots the
## character always has; taken off, what those slots held goes into it, as a chest
## taken up keeps its things.
var gear := {}
## The quiver worn (gear.quiver), a bag of its own (`quiver_slots`) that holds nothing but the arrows it is for (`only`);
## null when none is worn. Arrows go into it first and are taken out of it first (add, remove), they are counted and
## weighed with the bag, and it carries them away when it is taken off, as a bag on the back does.
var quiver = null
## The shot this bag is of alone, with what stands for it (`fits`): a quiver's; "" takes anything.
var only := ""
## The dye of what is worn, by slot (Inventory.dye_of), only for what is dyed.
var gear_dye := {}
## The quality of what is worn, by slot, only for what is of a quality other than NORMAL.
var gear_q := {}
## Who made what is worn, by slot (Marks), only for what carries a maker's name.
var gear_by := {}
## The slots of the bag without anything on the back.
var base := SLOTS
## Slots a playtest added to `base` (see grow; «Бесплатные предметы» makes room for one
## of every thing, Workshop.give_all); kept in the save.
var grown := 0
## Whether weight past the limit weighs on the carrier (slower pace, no jumps, slower
## recovery); a playtest switch turns it off.
var heavy := true
## Whether what is spent out of this bag stays in it (the playtest switch «Бесконечные
## ресурсы», Cheats.apply): remove and use_slot take nothing (a thing must be there to be
## spent), wear_tool wears nothing, set_water pours nothing out. Moving, giving and throwing
## away take as ever (take_slot). Not saved.
var endless := false
## Game days of spoiling not yet put on the food (see spoil).
var _spoil_carry := 0.0
## The store item things ferment in when this is what it holds (a fermenting barrel, a cheese press: Items `brews`),
## "" for any other: what ferments in it (Items.ferments_at) does not spoil but goes on to its Items.ferments_to,
## its slot's age counting the way there (ferment); out of it the same age counts as spoiling.
var brews := ""
## Game days of fermenting not yet put on what ferments (see ferment), and the slots
## that turned in the last of it (they start fresh: spoil passes them over once).
var _brew_carry := 0.0
var _turned := {}
## What is made in this store by a station that works by itself (Items.alone, StationLoads): slot -> its work. Such a
## slot holds what was laid in, its age counting the way to what comes of it as fermenting does (work); it is not
## taken, moved, joined, sorted, counted or spoiled as other stacks are: it is taken back whole (take_work), or turns
## into what the work makes, a stack like any other. A work is a dictionary:
##   days    the game days it takes in all
##   recipe  the id of its recipe, times: how many times it is made
##   gives   what comes of it, [item id, how many each time, the chance of it] each, what the recipe makes first, a vessel
##           with the water it lacks to be full as a fourth
##   with    what went in beside what lies in the slot, [id, count, worn, quality] stacks
##   was     the wear or the age what lies in the slot had, which it gets back taken out
##   q, text the quality and the slot text (its dye, its maker: Marks) of what it makes
##   by      the number of the player who laid it in
## One of an older save has its days alone: its slot holds what it makes already.
var works := {}
## Game days of work not yet put on the works (see work): they go on once these are a WORK_PARTS-th of the quickest
## one's time, or SPOIL_STEP.
var _work_carry := 0.0
const WORK_PARTS := 50.0
## The works done whose makers have not had their points yet, [player's number, recipe id, times] each
## (StationLoads.reward), and what came of them that found no slot free, stacks (take_spilt).
var finished := []
var _spilt := []
## What a station made last of each thing it can make several of (StationLoads.picks): item id -> recipe id.
var last_made := {}
## Grows with every change of what to_dict saves: each `changed`, and food going off in
## spoil, which does not tell `changed` each step. A save compares it to see a chest
## unchanged without reading its slots (WorldText._thing_key, audit NET-4), and the weight
## carried is summed anew by it (carried): a new change of the slots must bump it too.
var stamp := 0
## The weight as it was last summed, and the `stamp` it was summed at (carried).
var _carried := 0.0
var _carried_at := -1
## A client's copy of a bag, filled anew by from_dict at every change of the server's: the stacks that came through
## `_read` as they were are remembered (`_whole`, a stack -> true), so only what is new to the bag is looked over. A bag
## of every thing (the test setting) took a phone 120 ms at each thing gathered (2026-12-30).
var copied := false
var _whole := {}
var _whole_of: Dictionary


func _init(n := SLOTS) -> void:
	base = n
	slots.resize(n)
	changed.connect(_bump)


## How many of stack `s` (a slot's array, or null: 0).
static func count_of(s) -> int:
	return int(s[1]) if s != null and s.size() > 1 else 0


## How worn stack `s` is (swings or going off, a slot's array, or null: 0).
static func worn_of(s) -> int:
	return int(s[2]) if s != null and s.size() > 2 else 0


## The quality of a part `took` by `remove` ([id, count, worn, quality, text]; NORMAL when it has none).
## In a slot index 3 is the contents, in a `took` part it is the quality: read it only here.
static func took_quality(t) -> int:
	return int(t[3]) if t != null and t.size() > 3 else NORMAL


## The text of a part `took` by `remove` (text_of its slot), "" for none.
static func took_text(t) -> String:
	return t[4] if t != null and t.size() > 4 and t[4] is String else ""


## `k` of stack `s` as `remove` notes them: [id, count, worn, quality], and the text of a thing that has one.
static func _part(s: Array, k: int) -> Array:
	var part := [s[0], k, _worn(s), quality(s)]
	if text_of(s) != "":
		part.append(text_of(s))
	return part


## The quality of stack `s` (a slot's array, or null: NORMAL).
static func quality(s) -> int:
	return int(s[4]) if s != null and s.size() > 4 else NORMAL


## What the bag or chest of stack `s` holds (to_dict data), or null.
static func held(s) -> Variant:
	return s[3] if s != null and s.size() > 3 and s[3] is Dictionary else null


## What sign stack `s` (a slot's array, or null) has written on it: the text it was taken
## up with (Placed.take_up), set down again with it; "" for anything else.
static func text_of(s) -> String:
	return s[5] if s != null and s.size() > 5 and s[5] is String else ""


## The dye of stack `s` (a slot's array, or null): the id of the dye item a thing that
## can be dyed (Items.dyeable) was dyed with, kept as its text; "" for its own colours.
static func dye_of(s) -> String:
	var d := Marks.own(text_of(s))
	return d if d != "" and Items.dyeable(s[0]) else ""


## The breed of the live animal carried in stack `s` (a slot's array, or null; ActionsTame.carried keeps it as its
## text), "" for another thing or one without breeds.
static func breed_of(s) -> String:
	return Marks.own(text_of(s)) if s != null and Items.get_item(s[0]).get("alive", false) else ""


## The name of whoever made stack `s` (a slot's array, or null; Marks), "" for none.
static func maker_of(s) -> String:
	return Marks.maker(text_of(s)) if s != null and Marks.marked(s[0]) else ""


## The strokes tool stack `s` (a slot's array, or null) lasts new, by its quality; 0 for what does not wear.
static func whole_of(s) -> int:
	return Quality.durability(int(Items.get_item(s[0]).get("durability", 0)), quality(s)) if s != null else 0


## The strokes a whetstone has ground off tool stack `s` (a slot's array, or null) for good (sharpen): at least one
## of its whole is always left.
static func ground_of(s) -> int:
	var text := text_of(s)
	return clampi(Marks.ground(text), 0, maxi(0, whole_of(s) - 1)) if text != "" else 0


## The shortest slot array for `n` of item `id` worn by `worn`, holding `contents` (or
## null), of quality `q` and saying `text` (a sign's words, see text_of).
static func stack(id: String, n: int, worn := 0, contents: Variant = null, q := NORMAL, text := "") -> Array:
	q = clampi(q, MIN_QUALITY, MAX_QUALITY)
	if text != "":
		return [id, n, worn, contents if contents is Dictionary else null, q, text]
	if q != NORMAL:
		return [id, n, worn, contents if contents is Dictionary else null, q]
	if contents is Dictionary:
		return [id, n, worn, contents]
	return [id, n, worn] if worn != 0 else [id, n]


## The quality of slot `i` (NORMAL for an empty one).
func quality_at(i: int) -> int:
	return quality(slots[i]) if i >= 0 and i < slots.size() else NORMAL


## The quality of `n` and `k` things of qualities `a` and `b` together.
static func blend(a: int, n: int, b: int, k: int) -> int:
	return a if n + k <= 0 else roundi(float(a * n + b * k) / float(n + k))


## The body's slots things are worn in, in the order the window shows them.
const WEAR_SLOTS := ["head", "body", "legs", "feet", "back", "neck", "wrists", "ornament", "quiver"]


## Puts on what lies in slot `i` (an item with Items.wear_on): one of it leaves the bag
## for its body slot, and what was worn there comes off into slot `i` when that is left
## empty, else into a free slot (a bag on the back with what its slots held packed into
## it). A bag put on brings back what it was taken off with. Returns "" or why not, with
## everything where it was ("empty", "not_worn", "inside": a bag from its own slots,
## "full": no slot for what comes off).
func wear(i: int) -> String:
	var s = slots[i] if i >= 0 and i < slots.size() else null
	if s == null:
		return "empty"
	var on := Items.wear_on(s[0])
	if on == "":
		return "not_worn"
	if on == "back" and i >= base:
		# The bag's own slots go into it when it comes off.
		return "inside"
	slots[i] = stack(s[0], s[1] - 1, _worn(s), null, quality(s), text_of(s)) if s[1] > 1 else null
	if gear.has(on) and take_off(on, i) != "":
		# What is worn stays on, so this one goes back: it would be in neither place.
		slots[i] = s
		return "full"
	put_on(stack(s[0], 1, 0, held(s), quality(s), text_of(s)))
	if on == "quiver" and slots[i] != null and held(slots[i]) != null:
		pour_over(i)
	return ""


## What the quiver just taken off into slot `i` holds goes over into the one worn now.
func pour_over(i: int) -> void:
	var old = open(i)
	if old == null:
		return
	for k in old.slots.size():
		old.move_slot(k, quiver)
	close(i, old)


## Puts stack `s`, one thing worn on the body from outside the bag's slots (out of the sack it went into, see
## strip), straight onto its body slot; a bag on the back opens its slots with what it was taken off with.
## False when it is not such a thing or the slot is taken.
func put_on(s: Array) -> bool:
	var on := Items.wear_on(str(s[0]))
	if on == "" or gear.has(on) or count_of(s) != 1:
		return false
	gear[on] = s[0]
	_set_dye(on, dye_of(s))
	_set_q(on, quality(s))
	_set_by(on, maker_of(s))
	if on == "back":
		_unpack_back(held(s))
	elif on == "quiver":
		_unpack_quiver(held(s))
		_fill_quiver()
	changed.emit()
	return true


## Takes off what is worn in body slot `on` into slot `at` of the bag when that is empty,
## else into the first free one, those of a bag on the back too; the bag on the back itself,
## with what its slots hold packed into it, only into one of the slots the character always
## has, as its own go with it. Returns "" or why not ("none", "full": no free slot).
func take_off(on: String, at := -1) -> String:
	var id: String = gear.get(on, "")
	if id == "":
		return "none"
	var room := base if on == "back" else slots.size()
	if at < 0 or at >= room or slots[at] != null:
		at = slots.slice(0, room).find(null)
	if at < 0:
		return "full"
	var packed: Variant = _pack(on)
	slots[at] = stack(id, 1, 0, packed, gear_q.get(on, NORMAL), _gear_text(on))
	gear.erase(on)
	gear_dye.erase(on)
	gear_q.erase(on)
	gear_by.erase(on)
	changed.emit()
	return ""


## Takes everything worn off the body at once and gives it as stacks, in the order of WEAR_SLOTS (a death that
## takes what is worn, Character.die); a bag on the back holds what its slots still had.
func strip() -> Array:
	var out := []
	for on: String in WEAR_SLOTS:
		if gear.has(on):
			var packed: Variant = _pack(on)
			out.append(stack(gear[on], 1, 0, packed, gear_q.get(on, NORMAL), _gear_text(on)))
	gear.clear()
	gear_dye.clear()
	gear_q.clear()
	gear_by.clear()
	if not out.is_empty():
		changed.emit()
	return out


func _set_dye(on: String, dye: String) -> void:
	if dye == "":
		gear_dye.erase(on)
	else:
		gear_dye[on] = dye


func _set_by(on: String, by: String) -> void:
	if by == "":
		gear_by.erase(on)
	else:
		gear_by[on] = by


## The slot text of what is worn in body slot `on`: its dye and its maker's name (Marks).
func _gear_text(on: String) -> String:
	return Marks.join(gear.get(on, ""), gear_dye.get(on, ""), gear_by.get(on, ""))


func _set_q(on: String, q: int) -> void:
	if q == NORMAL:
		gear_q.erase(on)
	else:
		gear_q[on] = clampi(q, MIN_QUALITY, MAX_QUALITY)


## The dyes of what is worn, by body slot (see dye_of): only those dyed.
func gear_dyes() -> Dictionary:
	return gear_dye.duplicate()


## The quality of what is worn, by body slot.
func gear_quality() -> Dictionary:
	var d := {}
	for on: String in gear:
		d[on] = gear_q.get(on, NORMAL)
	return d


## The stack worn in body slot `on` as it would lie in a slot (null for nothing worn),
## without what a bag on the back holds: for its description and chips.
func gear_stack(on: String) -> Variant:
	var id: String = gear.get(on, "")
	return stack(id, 1, 0, null, gear_q.get(on, NORMAL), _gear_text(on)) if id != "" else null


## Makes the bag `n` slots wider than its own `base` (0: back to its own); the slots of a
## bag on the back move along. Narrowed, what the slots taken away held moves into free
## slots, and what finds none is gone; returns how many stacks were.
func grow(n: int) -> int:
	n = clampi(n, 0, MOST_GROWN)
	if n == grown:
		return 0
	var keep := base - grown + n
	var main := slots.slice(0, base)
	var back := slots.slice(base)
	var cut := main.slice(keep) if keep < main.size() else []
	main.resize(keep)
	var lost := 0
	for s in cut:
		if s == null:
			continue
		var free := main.find(null)
		if free >= 0:
			main[free] = s
		else:
			lost += 1
	base = keep
	grown = n
	slots.clear()
	slots.append_array(main + back)
	changed.emit()
	return lost


## What is worn on `on` holds, packed to be taken off with it: a bag's on the back, a quiver's; null for nothing.
func _pack(on: String) -> Variant:
	if on == "back":
		return _pack_back()
	if on != "quiver" or quiver == null:
		return null
	var out: Variant = null if quiver.is_empty() else {"slots": quiver.slots}
	quiver.changed.disconnect(_on_quiver)
	quiver = null
	return out


## A bag for the arrows of the quiver now worn, filled from `packed` (what _pack gave, or to_dict's; null for none).
func _unpack_quiver(packed: Variant) -> void:
	quiver = holder(gear.quiver)
	if packed is Dictionary:
		quiver.from_dict(packed)
	quiver.changed.connect(_on_quiver)


## The quiver of from_dict's data `held`. One worn as before stays the same bag: the window holds on to it.
func _read_quiver(held: Variant) -> void:
	var size := room_of(gear.quiver) if gear.has("quiver") else 0
	if quiver != null and (size != quiver.slots.size() or quiver.only != Items.get_item(gear.quiver).get("quiver_of", "")):
		_pack("quiver")
	if size == 0:
		return
	if quiver == null:
		_unpack_quiver(null)
	quiver.set_block_signals(true)
	quiver.from_dict(held if held is Dictionary else {})
	quiver.set_block_signals(false)


func _on_quiver() -> void:
	changed.emit()


## The arrows lying in the bag go into the quiver just put on, as many as it holds.
func _fill_quiver() -> void:
	for i in slots.size():
		if slots[i] != null and quiver.fits(slots[i][0]):
			move_slot(i, quiver)


## An empty bag of what item `id` holds (room_of): that of a quiver takes only its arrows.
static func holder(id: String):
	var bag = load("res://src/shared/game/player/inventory.gd").new(room_of(id))
	bag.nests = false
	bag.only = Items.get_item(id).get("quiver_of", "")
	return bag


## Whether item `id` may lie in this bag: a quiver takes its arrow and what stands for it (a fire arrow).
func fits(id: String) -> bool:
	return only == "" or id == only or Items.get_item(id).get("stands_for", "") == only


## What is worn as others see it: `gear`, with "shots" when the quiver has arrows (Figure.dressed).
func gear_shown() -> Dictionary:
	if quiver == null or quiver.is_empty():
		return gear
	var out := gear.duplicate()
	out.shots = quiver.only
	return out


## Empties the slots past `base` and gives what they held (to_dict data), null when
## they were empty; the bag is `base` slots then.
func _pack_back() -> Variant:
	var held := slots.slice(base)
	slots.resize(base)
	if held.all(func(h) -> bool: return h == null):
		return null
	return {"slots": held}


## Makes room for the slots of the bag now on the back, filled from `packed` (what
## _pack_back gave, or null).
func _unpack_back(packed: Variant) -> void:
	slots.resize(base + Items.bag_slots(gear.get("back", "")))
	if not packed is Dictionary:
		return
	var held: Array = packed.get("slots", [])
	for j in mini(held.size(), slots.size() - base):
		var h = held[j]
		if h is Array and h.size() >= 2 and h[0] is String and Items.has(Items.canon(h[0])) and int(h[1]) > 0:
			var id: String = Items.get_item(Items.canon(h[0])).id
			slots[base + j] = _read(id, h)


## Gives `n` of item `id` to `who` (a Character) with `who.give`, or quietly into the bag
## when `quiet`; what does not fit is laid at their feet (`who.lay`), never lost (2026-11-27
## audit GAME-6). Returns how many went into the bag.
static func give_or_lay(who, id: String, n: int, worn := 0, q := NORMAL, text := "", quiet := false) -> int:
	var got: int = who.inventory.add(id, n, worn, null, q, text) if quiet else who.give(id, n, worn, q, text)
	if got < n:
		who.lay(id, drop_data(stack(id, n - got, worn, null, q, text)))
	return got


## Puts up to `n` of item `id` (worn by `worn` swings) of quality `q`, saying `text` (a
## sign's words), into the bag, topping up stacks first (their quality joins, see blend;
## a sign only a stack with the same words); returns how many went in (fewer when the
## slots are full). A chest with `contents` goes in alone, into a slot of its own. With
## `fill` false only onto the stacks there are (never into a free slot).
## Arrows go into the quiver worn first, what it has no room for into the bag's own slots (add_own).
func add(id: String, n: int, worn := 0, contents: Variant = null, q := NORMAL, text := "", fill := true) -> int:
	var shot := 0
	if quiver != null and contents == null and n > 0 and quiver.fits(id):
		shot = quiver.add(id, n, worn, null, q, text, fill)
	return shot + (add_own(id, n - shot, worn, contents, q, text, fill) if shot < n else 0)


## add into the bag's own slots, past the quiver.
func add_own(id: String, n: int, worn := 0, contents: Variant = null, q := NORMAL, text := "", fill := true) -> int:
	if not fits(id):
		return 0
	# Only what wears or spoils keeps its wear (a torch of an old save burned by wear is whole).
	# A thing made by a skilled hand starts with swings to spare: below none (Workshop).
	if worn != 0 and not keeps_wear(id):
		worn = 0
	var spoils := Items.spoils(id) > 0.0
	if contents is Dictionary:
		var free := slots.find(null)
		if not fill or not takes_laden(id, contents) or free < 0 or n < 1:
			return 0
		slots[free] = stack(id, 1, worn, contents, q, text)
		changed.emit()
		return 1
	var left := n
	var size := Items.stack_size(id)
	for i in slots.size():
		var s = slots[i]
		if left > 0 and s != null and s[0] == id and s[1] < size and _joins(i, worn, text):
			var k := mini(left, size - s[1])
			var age := roundi(float(_worn(s) * s[1] + worn * k) / float(s[1] + k)) if spoils else _worn(s)
			slots[i] = stack(id, s[1] + k, age, null, blend(quality(s), s[1], q, k), text)
			left -= k
	for i in slots.size():
		if fill and left > 0 and slots[i] == null:
			var k := mini(left, size)
			slots[i] = stack(id, k, worn, null, q, text)
			left -= k
	if left < n:
		changed.emit()
	return n - left


## How many of `n` items `id` there is room for.
func room_for(id: String) -> int:
	if not fits(id):
		return 0
	var size := Items.stack_size(id)
	var room: int = quiver.room_for(id) if quiver != null else 0
	for i in slots.size():
		var s = slots[i]
		if s == null:
			room += size
		elif s[0] == id and not works.has(i):
			room += size - s[1]
	return room


## How many things like stack `like` (its wear, its text, what it holds) `add` would take: unlike room_for, a stack begun
## counts only where `add` tops it up (a stool of one maker does not join those of another).
func room_like(like: Array) -> int:
	var id: String = like[0]
	if not fits(id):
		return 0
	if held(like) != null:
		return 1 if takes_laden(id, held(like)) and slots.has(null) else 0
	var size := Items.stack_size(id)
	var worn := _worn(like) if keeps_wear(id) else 0
	var room: int = quiver.room_like(like) if quiver != null else 0
	for i in slots.size():
		var s = slots[i]
		if s == null:
			room += size
		elif s[0] == id and _joins(i, worn, text_of(like)):
			room += maxi(0, size - s[1])
	return room


## Whether all of `stacks` go onto the stacks lying in bags `bags`, which have no free slot.
static func fit_onto(bags: Array, stacks: Array) -> bool:
	# What is left of the room for each kind of things that join one another.
	var left := {}
	for s: Array in stacks:
		var alike := [s[0], _worn(s) if keeps_wear(s[0]) and Items.spoils(s[0]) <= 0.0 else 0, text_of(s)]
		if not left.has(alike):
			left[alike] = bags.reduce(func(sum: int, b) -> int: return sum + b.room_like(s), 0)
		left[alike] -= s[1]
		if left[alike] < 0:
			return false
	return true


## Whether things of the kind in slot `i`, worn by `worn` and saying `text`, go onto the stack there.
func _joins(i: int, worn: int, text: String) -> bool:
	var s = slots[i]
	return (Items.spoils(s[0]) > 0.0 or _worn(s) == worn) and held(s) == null and text_of(s) == text and not works.has(i)


## Takes up to `n` of item `id` out of the bag, from the last stacks first and the fine finds (Specimens) after all the
## others, the smallest first, arrows out of the quiver worn before all, never a chest with things in it; `which` stacks (ANY, PLAIN, FINE). Returns how many were
## taken. With `took` (an Array) each part taken is noted in it as [id, count, worn, quality], with its text after them where it
## has one, so what wears, spoils, is dyed or carries its maker's name can be given back as it
## was (a craft cancelled, CraftQueue), and what is made of it gets its quality (Workshop).
func remove(id: String, n: int, took: Variant = null, which := ANY) -> int:
	if endless:
		return _spent(id, n, took, which)
	var left := n
	if quiver != null and quiver.fits(id):
		left -= quiver.remove(id, n, took, which)
	for i in _stacks_of(id, which):
		if left <= 0:
			break
		var s: Array = slots[i]
		var k := mini(left, s[1])
		if took is Array and k > 0:
			took.append(_part(s, k))
		s[1] -= k
		left -= k
		if s[1] == 0:
			slots[i] = null
	if left < n:
		changed.emit()
	return n - left


## What remove would take of `id`, up to `n`, noted in `took` as remove notes it, with
## nothing taken (endless).
func _spent(id: String, n: int, took: Variant, which := ANY) -> int:
	var left := n
	if quiver != null and quiver.fits(id):
		left -= quiver._spent(id, n, took, which)
	for i in _stacks_of(id, which):
		var k := mini(left, slots[i][1])
		if took is Array and k > 0:
			took.append(_part(slots[i], k))
		left -= k
	return n - left


## The slots remove takes `which` stacks of item `id` from, in turn.
func _stacks_of(id: String, which: int) -> Array[int]:
	var out: Array[int] = []
	var fine: Array[int] = []
	for i in range(slots.size() - 1, -1, -1):
		var s = slots[i]
		if s != null and s[0] == id and held(s) == null and not works.has(i):
			(fine if _is_fine(s) else out).append(i)
	if which == PLAIN or fine.is_empty():
		return out if which != FINE else fine
	fine.sort_custom(func(a: int, b: int) -> bool: return Specimens.size_in(id, text_of(slots[a])) < Specimens.size_in(id, text_of(slots[b])))
	return fine if which == FINE else out + fine


## Whether stack `s` is a fine find, of a size of its own (Specimens).
static func _is_fine(s: Array) -> bool:
	return Specimens.size_in(s[0], text_of(s)) > 0


## Turns one of item `id` in the bag into one of `into`, of its quality (a lantern burnt
## down into an empty one, an empty one refilled, Items.burns_to, Items.refills_to): taken
## from the last stack of it (as remove), onto a stack of `into` with room, else into the slot
## it came from when it was that stack's last (it stays in the hand's slot), else a free slot.
## True if it was turned; false (nothing changed) when the bag holds none, or no room.
func turn_one(id: String, into: String) -> bool:
	var at := -1
	for i in range(slots.size() - 1, -1, -1):
		var s = slots[i]
		if s != null and s[0] == id and held(s) == null and not works.has(i):
			at = i
			break
	if at < 0:
		return false
	var last: bool = slots[at][1] == 1
	var joins := false
	for k in slots.size():
		var s = slots[k]
		if s != null and s[0] == into and s[1] < Items.stack_size(into) and _worn(s) == 0 and held(s) == null and text_of(s) == "" \
				and not works.has(k):
			joins = true
	if not last and not joins and slots.find(null) < 0:
		return false
	var one = take_slot(at, 1)
	if last and not joins:
		slots[at] = stack(into, 1, 0, null, quality(one))
		changed.emit()
	else:
		add(into, 1, 0, null, quality(one))
	return true


## Takes up to `n` items out of slot `i`; returns the stack taken (a slot array, see
## slots) or null.
func take_slot(i: int, n: int):
	if i < 0 or i >= slots.size() or slots[i] == null or n <= 0 or works.has(i):
		return null
	var s = slots[i]
	var k := mini(n, s[1])
	s[1] -= k
	if s[1] == 0:
		slots[i] = null
	changed.emit()
	return stack(s[0], k, _worn(s), held(s), quality(s), text_of(s))


## Takes up to `n` items out of slot `i` to be spent (eaten, drunk, thrown at a foe,
## put down, written on), as take_slot; with endless a copy of them is given and the
## slot keeps them, unless it is a chest with things in it.
func use_slot(i: int, n: int):
	if not endless or i < 0 or i >= slots.size() or slots[i] == null or n <= 0 or works.has(i) \
			or held(slots[i]) != null:
		return take_slot(i, n)
	var s = slots[i]
	return stack(s[0], mini(n, s[1]), _worn(s), null, quality(s), text_of(s))


## What the chest in slot `i` holds (as to_dict() gives it), or null.
func contents(i: int) -> Variant:
	return held(slots[i]) if i >= 0 and i < slots.size() else null


## Moves as much of slot `i` as fits into bag `to` (keeping its wear and contents), with
## `fill` false only onto its stacks (see add); returns how many.
func move_slot(i: int, to, fill := true) -> int:
	if i < 0 or i >= slots.size() or slots[i] == null or works.has(i):
		return 0
	var s = slots[i]
	# Taken out of the quiver, arrows go into the bag itself, not back.
	var n: int = to.add_own(s[0], s[1], _worn(s), contents(i), quality(s), text_of(s), fill) if to.quiver == self \
			else to.add(s[0], s[1], _worn(s), contents(i), quality(s), text_of(s), fill)
	take_slot(i, n)
	return n


## Moves slot `i` into bags `bags` in turn (the chest chosen, then the others near, see
## Requests BAG_MOVE): first onto their stacks of the same thing, all of them in order,
## then into their free slots in order; returns how many things went.
func move_slot_to(i: int, bags: Array) -> int:
	var n := 0
	if bags.size() > 1:
		for b in bags:
			if i < 0 or i >= slots.size() or slots[i] == null:
				break
			n += move_slot(i, b, false)
	for b in bags:
		if i < 0 or i >= slots.size() or slots[i] == null:
			break
		n += move_slot(i, b)
	return n


## Moves what fits of slots `from` on into bag `to` (the window's «всё в сундук» skips
## the hotbar row), but slot `keep` (the bag `to` is opened from, see
## open); returns how many things went.
func move_all(to, from := 0, keep := -1) -> int:
	return move_all_to([to], from, keep)


## move_all into bags `bags` in turn, each slot as move_slot_to puts it; things of the ids `stay` (the player's
## favourites) are left where they are.
func move_all_to(bags: Array, from := 0, keep := -1, stay := []) -> int:
	# A slot counted from the end (a negative number) is the same slot twice: never.
	from = clampi(from, 0, slots.size())
	var n := 0
	for i in range(from, slots.size()):
		if i != keep and i < slots.size() and not (slots[i] != null and stay.has(slots[i][0])):
			n += move_slot_to(i, bags)
	return n


## What lies in bag `b`: the ids, as a set; how many stacks there are of each kind (Items.category); how many in all.
static func _lying(b) -> Array:
	var ids := {}
	var kinds := {}
	var n := 0
	for s in b.slots:
		if s != null:
			var kind: int = _place_of(s[0])[0]
			ids[s[0]] = true
			kinds[kind] = kinds.get(kind, 0) + 1
			n += 1
	return [ids, kinds, n]


## Bags `bags` (nearest first; `lying`: what lies in each, _lying) in the order a stack of item `id` tries them: those
## where the same thing lies; those with things of its kind, the one most given over to the kind first (its stacks there
## by their share of the bag: a chest of food comes before a larger heap of all sorts, and both before a chest with one
## berry in it); the others. Of alike ones the nearest first.
static func _way(id: String, bags: Array, lying: Array) -> Array:
	var kind: int = _place_of(id)[0]
	var keys := []
	for k in bags.size():
		var same: bool = lying[k][0].has(id)
		var n: int = lying[k][1].get(kind, 0)
		keys.append([0 if same else 1, 0.0 if same or n == 0 else -float(n * n) / lying[k][2], k])
	keys.sort()
	return keys.map(func(key: Array) -> Variant: return bags[key[-1]])


## Whether slot `i` may go when the bag is spread over the chests near (spread_to): not a thing of `stay` (the player's
## favourites), a bag or chest with things in it, which goes into no chest, nor a tool (the bag's kind "tools",
## Items.category) but with `tools` (the lock is off: everything goes).
func spreads(i: int, stay := [], tools := false) -> bool:
	var s = slots[i] if i >= 0 and i < slots.size() else null
	return s != null and held(s) == null and not works.has(i) and not stay.has(s[0]) \
		and (tools or Items.category(s[0]) != "tools")


## The ids of the things of slots `from` on that may go so (spreads), as a set.
func going(from := 0, stay := [], tools := false) -> Dictionary:
	var out := {}
	for i in range(clampi(from, 0, slots.size()), slots.size()):
		if slots[i] != null and not out.has(slots[i][0]) and spreads(i, stay, tools):
			out[slots[i][0]] = true
	return out


## Whether any of the things `ids` (a set, as `going` gives it) lies in the bag.
func has_any(ids: Dictionary) -> bool:
	return slots.any(func(s) -> bool: return s != null and ids.has(s[0]))


## Spreads the stacks of slots `from` on over bags `bags`, the ordinary chests near, nearest first (Requests
## BAG_SPREAD, decision 236): each that may go (spreads) to its like, what has none to things of its kind, and the rest
## into the nearest chest with room (_way), everywhere onto the stacks of the same thing and then into the free slots;
## what finds no room in one goes on into the next. With `alike` only what lies in `bags` already goes, the rest stays
## (into one store, named by the player). Returns [what went, item id -> how many; the ids of which some found no room].
func spread_to(bags: Array, from := 0, stay := [], tools := false, alike := false) -> Array:
	var went := {}
	var left := []
	# As the chests are before anything goes, so that a thing's place is the same to the end.
	var lying := bags.map(_lying)
	var ways := {}
	for i in range(clampi(from, 0, slots.size()), slots.size()):
		if not spreads(i, stay, tools):
			continue
		var id: String = slots[i][0]
		if not ways.has(id):
			ways[id] = [] if alike and not lying.any(func(l: Array) -> bool: return l[0].has(id)) else _way(id, bags, lying)
		if ways[id].is_empty():
			continue
		for b in ways[id]:
			var n := move_slot(i, b)
			if n > 0:
				went[id] = went.get(id, 0) + n
			if slots[i] == null:
				break
		if slots[i] != null and not left.has(id):
			left.append(id)
	return [went, left]


## Ways to sort a bag (see sort), with their names for the window, in the order its switch goes round.
const SORTS := Choices.SORTS
const FAVOURITES_MAX := Choices.FAVOURITES_MAX


## Puts the stacks of slots `from` on in order `by` (a key of SORTS, _rank): by kind (see
## Items.category, then the order of the data files), the heaviest, the best, the largest or the soonest to spoil or
## break first; stacks of one item are topped up first (a slot that keeps more than a count, a worn tool,
## moves whole, and so does what never stacks: two axes keep each its own quality) and the empty slots go last.
## The slots before `from` (the hotbar row) stay as they are. Stacks of the ids in `first` (the player's favourites)
## come before the rest, sorted the same way among themselves.
func sort(by: String, from := 0, first: Array = []) -> void:
	# A slot counted from the end (a negative number) would be counted twice: never.
	from = clampi(from, 0, slots.size())
	var counts := {}
	var qualities := {}
	var stacks := []
	# Work not yet ready stays in its slot.
	var pinned := works.duplicate()
	for i in range(from, slots.size()):
		var s = slots[i]
		if s == null or pinned.has(i):
			continue
		# A worn tool (or a chest with things, food going off, a sign with words) stays whole.
		if _worn(s) != 0 or held(s) != null or text_of(s) != "" or Items.stack_size(s[0]) <= 1:
			stacks.append(s)
		else:
			var had: int = counts.get(s[0], 0)
			qualities[s[0]] = blend(qualities.get(s[0], NORMAL), had, quality(s), s[1])
			counts[s[0]] = had + s[1]
	for id in counts:
		var size := Items.stack_size(id)
		var left: int = counts[id]
		while left > 0:
			stacks.append(stack(id, mini(left, size), 0, null, qualities[id]))
			left -= size
	# Each stack's place told by a list of numbers worked out once and compared by the engine (~3 ms of a PC for a bag of
	# 336 stacks; looked up at every comparison, ~18).
	var keys := []
	for i in stacks.size():
		var s: Array = stacks[i]
		var p := _place_of(s[0])
		# One item: fuller stacks first, then the less worn (and ground), then the better.
		keys.append([0 if first.has(s[0]) else 1, -_rank(by, s), p[0], p[1], p[2], p[3], -int(s[1]), _worn(s) + ground_of(s), -quality(s), i])
	keys.sort()
	var before := slots.slice(from)
	var k := 0
	for i in range(from, slots.size()):
		if pinned.has(i):
			continue
		slots[i] = stacks[keys[k][-1]] if k < keys.size() else null
		k += 1
	if slots.slice(from) != before:
		changed.emit()


## Where stack `s` stands in order `by` (a key of SORTS), the larger the sooner; by kind all stand alike.
static func _rank(by: String, s: Array) -> float:
	match by:
		"weight":
			return stack_weight(s)
		"quality":
			return quality(s)
		"count":
			return s[1]
		"life":
			# What spoils or wears by how little of it is left, before what does neither.
			var lasts: float = ROTTEN if Items.spoils(s[0]) > 0.0 else float(whole_of(s))
			return clampf((_worn(s) + ground_of(s)) / lasts, 0.0, 1.0) if lasts > 0.0 else -1.0
	return 0.0


## Where item `id` stands in a sort by kind: its category, its place in the data files (the dyes together, where the
## first of them is, in the palette's order), and its own place there. Worked out once an item.
static func _place_of(id: String) -> Array:
	if not is_same(_places_for, Items.BY_ID):
		_places_for = Items.BY_ID
		_places = {}
		_first_dye = -1
	if not _places.has(id):
		var at := Items.IDS.find(id)
		var dye := Items.is_dye(id)
		if dye and _first_dye < 0:
			# Looked for only once there is a dye to place: over a millisecond of a PC.
			_first_dye = Array(Items.IDS).find_custom(Items.is_dye)
		_places[id] = [Items.CATEGORIES.keys().find(Items.category(id)), _first_dye if dye else at, Picture.rank(id) if dye else 0.0, at]
	return _places[id]


## What _place_of worked out, for the items loaded then (Items.BY_ID), and the first dye among them.
static var _places := {}
static var _places_for: Variant = null
static var _first_dye := -1


## Puts the stack of slot `i` into slot `j` of bag `to` (this bag or another, a
## chest): onto a stack of the same item as much as it takes, else the two swap. A
## chest with things in it does not go into a bag that does not take one (see
## takes_laden); false then.
func put_into(i: int, to, j: int) -> bool:
	if i < 0 or i >= slots.size() or j < 0 or j >= to.slots.size():
		return false
	if slots[i] == null or (to == self and i == j):
		return true
	if works.has(i) or to.works.has(j):
		return false
	var a = slots[i]
	var b = to.slots[j]
	if not to.fits(a[0]) or (b != null and not fits(b[0])):
		return false
	if not to.takes_laden(a[0], held(a)) or (b != null and not takes_laden(b[0], held(b))):
		return false
	var plain := func(x) -> bool: return x != null and _worn(x) == 0 and held(x) == null and text_of(x) == ""
	var room: int = Items.stack_size(a[0]) - b[1] if b != null and b[0] == a[0] and plain.call(a) and plain.call(b) else 0
	if room > 0:
		var k := mini(a[1], room)
		to.slots[j] = stack(b[0], b[1] + k, 0, null, blend(quality(b), b[1], quality(a), k))
		slots[i] = stack(a[0], a[1] - k, 0, null, quality(a)) if a[1] > k else null
	else:
		to.slots[j] = a
		slots[i] = b
	changed.emit()
	if to != self:
		to.changed.emit()
	return true


## Whether item `id` holding `inside` (a slot's contents, null for nothing) may lie in this bag (nests, hulls).
func takes_laden(id: String, inside: Variant) -> bool:
	return inside == null or (nests and (hulls or not _has_hull(id, inside)))


## Whether item `id` holding `inside` is a laden raft or boat, or has one somewhere in it.
static func _has_hull(id: String, inside: Variant) -> bool:
	if not inside is Dictionary:
		return false
	if int(Items.get_item(id).get("cargo", {}).get("places", 0)) > 0:
		return true
	return inside.get("slots", []).any(func(s: Variant) -> bool: return s != null and _has_hull(s[0], held(s)))


## Swings the tool in slot `i` has taken.
func worn(i: int) -> int:
	return _worn(slots[i]) if slots[i] != null and Items.spoils(slots[i][0]) <= 0.0 else 0


## True for item `id` whose slot keeps a number of its own: a tool that wears, food that
## spoils.
static func keeps_wear(id: String) -> bool:
	return Items.get_item(id).get("durability", 0) > 0 or Items.spoils(id) > 0.0 or Items.holds(id) > 0 \
			or Items.ferments(id) > 0.0


## The water stack `s` (a slot's array) of a vessel holds (Items.holds less what its slot
## keeps missing); 0 for anything else.
static func water_left(s) -> int:
	return maxi(0, Items.holds(s[0]) - _worn(s)) if s != null else 0


## How full of water the vessel in slot `i` is, 0..1; -1 for no vessel of water.
func water_share(i: int) -> float:
	var s = slots[i] if i >= 0 and i < slots.size() else null
	if s == null or Items.holds(s[0]) <= 0:
		return -1.0
	return float(water_left(s)) / Items.holds(s[0])


## The vessel `held` (in a hand) that takes water, fresh (`fresh`) or of the sea: [its
## slot, what it becomes] — an empty one (its `fills_to`, at the sea its `fills_salty_to`)
## or one of the same water not yet full (itself); [] for none. Fresh and sea water do not
## mix (a vessel of fresh water is one with a `drink`).
func vessel_for(held: String, fresh: bool) -> Array:
	if held == "":
		return []
	var full: String = Items.get_item(held).get("fills_to" if fresh else "fills_salty_to", "")
	if full == "" and Items.holds(held) > 0 and (Items.drink(held) > 0.0) == fresh:
		full = held
	if full == "":
		return []
	for i in slots.size():
		var s = slots[i]
		if s != null and s[0] == held and (full != held or water_left(s) < Items.holds(held)):
			return [i, full]
	return []


## Pours up to `amount` water into the vessel in slot `i`: a vessel of water (Items.holds)
## takes it up to full; an empty one becomes `full` holding what it took (all of a
## `full` that keeps no amount, a watering can). What was poured, 0 when nothing was.
func pour(i: int, full: String, amount: int) -> int:
	var s = slots[i]
	if s == null or amount <= 0:
		return 0
	if Items.holds(s[0]) > 0:
		var left := water_left(s)
		var took := mini(amount, Items.holds(s[0]) - left)
		if took > 0:
			set_water(i, left + took)
		return took
	var most := Items.holds(full)
	var into: int = mini(amount, most) if most > 0 else amount
	var id: String = s[0]
	take_slot(i, 1)
	if add(full, 1, most - into if most > 0 else 0) == 0:
		add(id, 1)
		return 0
	return into


## The vessel in slot `i` holds `left` water now (at most its Items.holds).
func set_water(i: int, left: int) -> void:
	var s: Array = slots[i]
	var most := Items.holds(s[0])
	if endless and left < water_left(s):
		return
	while s.size() < 3:
		s.append(0)
	s[2] = most - clampi(left, 0, most)
	changed.emit()


## How full the bag or chest in slot `i` is, 0..1, by its slots taken; -1 for a thing
## that holds nothing.
func fullness(i: int) -> float:
	var s = slots[i] if i >= 0 and i < slots.size() else null
	if s == null:
		return -1.0
	var room := room_of(s[0])
	if room <= 0:
		return -1.0
	var inside: Array = held(s).get("slots", []) if held(s) != null else []
	var taken := 0
	for h in inside:
		if h != null:
			taken += 1
	return clampf(float(taken) / room, 0.0, 1.0)


## Slots a bag or a chest of item `id` holds: a bag's for the back (Items.bag_slots), a
## chest's `storage`, a raft's or boat's `cargo` (taken up laden, Vessels), saddlebags' `pack_slots` (taken
## off laden, Tack); 0 for a thing that holds nothing.
static func room_of(id: String) -> int:
	var n := Items.bag_slots(id)
	if n > 0:
		return n
	var it := Items.get_item(id)
	return maxi(maxi(int(it.get("storage", 0)), int(it.get("cargo", {}).get("places", 0))), maxi(int(it.get("pack_slots", 0)), int(it.get("quiver_slots", 0))))


## The bag or chest lying in slot `k` opened as a bag of its own, its slots filled from
## the slot's contents, so things are put in and taken out as with a chest set down (it
## takes no chest with things in it); null for a slot that holds no such thing, or the
## bag worn on the back (its slots are this bag's past `base`). What it holds goes back
## into the slot by close.
func open(k: int):
	var s = slots[k] if k >= 0 and k < slots.size() else null
	if s == null or s[1] != 1 or room_of(s[0]) <= 0:
		return null
	var bag = holder(s[0])
	var packed: Variant = contents(k)
	if packed is Dictionary:
		bag.from_dict(packed)
	return bag


## Puts what bag `bag` (as open(k) gave it) holds back into the bag or chest of slot `k`.
func close(k: int, bag) -> void:
	var s = slots[k] if k >= 0 and k < slots.size() else null
	if s == null or room_of(s[0]) <= 0:
		return
	var now: Array = stack(s[0], 1, _worn(s), bag.to_dict() if not bag.is_empty() else null, quality(s), text_of(s))
	if str(now) != str(s):
		slots[k] = now
		changed.emit()


## How fresh the food in slot `i` is, 1 (fresh) .. 0 (about to spoil); -1 for what does
## not spoil.
func freshness(i: int) -> float:
	var s = slots[i] if i >= 0 and i < slots.size() else null
	if s == null or Items.spoils(s[0]) <= 0.0:
		return -1.0
	return clampf(1.0 - float(_worn(s)) / ROTTEN, 0.0, 1.0)


## How much is left of the tool in slot `i` before it breaks, 1 (whole) .. 0 (about to
## break), by its swings at its own quality (Quality.durability), what is ground off it gone
## (ground_share); -1 for what does not wear, and for a tool not used yet (only a worn or a
## ground one shows a strip).
func durability_left(i: int) -> float:
	var s = slots[i] if i >= 0 and i < slots.size() else null
	if s == null or _worn(s) <= 0 and ground_of(s) == 0:
		return -1.0
	var whole := whole_of(s)
	if whole <= 0:
		return -1.0
	return clampf(1.0 - float(maxi(0, _worn(s)) + ground_of(s)) / whole, 0.0, 1.0)


## How much of the tool in slot `i` a whetstone has ground off for good, 0..1 of a new one.
func ground_share(i: int) -> float:
	var s = slots[i] if i >= 0 and i < slots.size() else null
	return float(ground_of(s)) / whole_of(s) if s != null and ground_of(s) > 0 else 0.0


## The same of the tool `id` that wears next (next_of).
func ground_share_of(id: String) -> float:
	return ground_share(next_of(id))


## How much is left of the most worn tool `id` in the bag, the one wear_tool wears next
## (durability_left); -1 for none worn.
func durability_left_of(id: String) -> float:
	return durability_left(next_of(id))


## The slot of the tool `id` in the bag that wears next (wear_tool), -1 with none there.
func next_of(id: String) -> int:
	var order := _wear_order(id)
	return order[0] if not order.is_empty() else -1


## How fast food spoils in winter, and under a roof (a cellar, a cave, a house), as a
## share of the full pace; both together multiply.
const WINTER_RATE := 0.25
const ROOF_RATE := 0.5


## The pace food spoils at (see spoil) in winter or not, under a roof or not.
static func spoil_rate(winter: bool, roofed: bool) -> float:
	return (WINTER_RATE if winter else 1.0) * (ROOF_RATE if roofed else 1.0)


## A cellar (backlog 2г item 8): under cover, the deeper in the ground the colder; a
## store CELLAR_DEPTH cells deep or more keeps food at DEEP_RATE of the full pace, one
## cell deep or less at ROOF_RATE, and between them in even steps (PlacedFires.keep_rate).
const CELLAR_DEPTH := 6
const DEEP_RATE := 0.2
## How far a cellar's walls are looked for each way from a store (PlacedFires.cellar_depth).
const CELLAR_ROOM := 4


## The pace food spoils at under cover `depth` cells deep in the ground (see CELLAR_DEPTH).
static func cellar_rate(depth: int) -> float:
	var t := clampf(float(depth - 1) / float(CELLAR_DEPTH - 1), 0.0, 1.0)
	return lerpf(ROOF_RATE, DEEP_RATE, t)


## Lets `days` of game time go by on the food in the bag at `rate` times the full pace
## (cold slows it): each slot goes off by its share of Items.spoils, and one gone off
## turns into its Items.rots_to (or is gone). What a chest in the bag holds keeps. True
## when anything was told (changed).
func spoil(days: float, rate := 1.0) -> bool:
	var turned := ferment(days) if brews != "" else false
	_spoil_carry += days * rate
	if _spoil_carry < SPOIL_STEP:
		_turned.clear()
		return turned
	var step := _spoil_carry
	_spoil_carry = 0.0
	var told := false
	var rotten := []
	for i in slots.size():
		var s = slots[i]
		if s == null or held(s) != null or (brews != "" and Items.ferments_at(brews, s[0]) > 0.0) or _turned.has(i) or works.has(i):
			continue
		var lasts := Items.spoils(s[0])
		if lasts <= 0.0:
			continue
		var was := _worn(s)
		var age := mini(ROTTEN, was + maxi(1, roundi(step / lasts * ROTTEN)))
		if age >= ROTTEN:
			rotten.append([i, s[0], s[1]])
		else:
			slots[i] = stack(s[0], s[1], age, null, quality(s))
			if age != was:
				stamp += 1
		told = told or age / TELL_AGE != was / TELL_AGE
	_turned.clear()
	for r: Array in rotten:
		slots[r[0]] = null
	for r: Array in rotten:
		var into := Items.rots_to(r[1])
		if into != "":
			add(into, r[2])
	if told or not rotten.is_empty():
		changed.emit()
		return true
	return turned


## Lets `days` of game time go by on what ferments in this store (brews), at the same pace
## whatever the season: each slot of an item that does so here (Items.ferments_at) ages by its share of those
## days, and one at the end turns, as many of it and of its quality, into its
## Items.ferments_to, fresh (a wort into kvass; cider left on into vinegar). True when
## anything was told (changed).
func ferment(days: float) -> bool:
	_brew_carry += days
	if _brew_carry < SPOIL_STEP:
		return false
	var step := _brew_carry
	_brew_carry = 0.0
	var told := false
	var done := false
	for i in slots.size():
		var s = slots[i]
		if s == null or held(s) != null or works.has(i):
			continue
		var takes := Items.ferments_at(brews, s[0])
		if takes <= 0.0:
			continue
		var was := _worn(s)
		var age := mini(ROTTEN, was + maxi(1, roundi(step / takes * ROTTEN)))
		if age >= ROTTEN:
			slots[i] = stack(Items.ferments_to(s[0]), s[1], 0, null, quality(s))
			_turned[i] = true
			done = true
		else:
			slots[i] = stack(s[0], s[1], age, null, quality(s))
			told = told or age / TELL_AGE != was / TELL_AGE
		stamp += 1
	if told or done:
		changed.emit()
	return told or done


## How far what lies in slot `i` has fermented, 0 (just set) .. 1 (ready), in a store
## that brews, or how far the work in it has gone (works); -1 for neither.
func brewing(i: int) -> float:
	if works.has(i) and slots[i] != null:
		return clampf(float(_worn(slots[i])) / ROTTEN, 0.0, 1.0)
	var s = slots[i] if brews != "" and i >= 0 and i < slots.size() else null
	if s == null or Items.ferments_at(brews, s[0]) <= 0.0:
		return -1.0
	return clampf(float(_worn(s)) / ROTTEN, 0.0, 1.0)


## The game days the work left in slot `i` still takes (works); 0 for a slot with none.
func work_left(i: int) -> float:
	return float(works[i].days) * (1.0 - brewing(i)) if works.has(i) and slots[i] != null else 0.0


## What comes of the work in slot `i`: [item id, how many], without what comes by chance; [] for a slot with none.
func made_of(i: int) -> Array:
	if not works.has(i) or slots[i] == null:
		return []
	var gives: Array = works[i].get("gives", [])
	return [gives[0][0], int(gives[0][1]) * int(works[i].times)] if not gives.is_empty() else [slots[i][0], slots[i][1]]


## Lays stack `s` into slot `i` as work `work` (see works), `done` of the way (0..1) behind it.
func lay_work(i: int, s: Array, work: Dictionary, done := 0.0) -> void:
	works[i] = work
	slots[i] = stack(s[0], s[1], clampi(roundi(done * ROTTEN), 0, ROTTEN - 1), null, quality(s), text_of(s))
	changed.emit()


## The stacks that went into the work of slot `i` (slot arrays, what lies in the slot first, worn or gone off as it was):
## what taking it back gives; [] for a slot with none, and for one of an older save, which holds what it makes.
func work_stacks(i: int) -> Array:
	if not works.has(i) or slots[i] == null or works[i].get("gives", []).is_empty():
		return []
	var w: Dictionary = works[i]
	var s: Array = slots[i]
	var out := [stack(s[0], s[1], int(w.get("was", 0)), null, quality(s), text_of(s))]
	for t: Array in w.get("with", []):
		out.append(stack(t[0], t[1], worn_of(t), null, took_quality(t)))
	return out


## Takes the work of slot `i` out unfinished; returns what went into it (work_stacks).
func take_work(i: int) -> Array:
	var out := work_stacks(i)
	if not out.is_empty():
		works.erase(i)
		slots[i] = null
		changed.emit()
	return out


## Slots `i` and `j` of this store change places, the works in them too.
func swap_works(i: int, j: int) -> void:
	var a = works.get(i)
	var b = works.get(j)
	works.erase(i)
	works.erase(j)
	if a != null:
		works[j] = a
	if b != null:
		works[i] = b
	var s = slots[i]
	slots[i] = slots[j]
	slots[j] = s
	changed.emit()


## Whether all of stacks `stacks` (slot arrays) find room in this bag.
func takes_all(stacks: Array) -> bool:
	var trial = get_script().new(slots.size())
	trial.slots = slots.duplicate(true)
	trial.works = works
	trial.nests = nests
	trial.hulls = hulls
	trial.only = only
	if quiver != null:
		trial.quiver = holder(gear.quiver)
		trial.quiver.slots = quiver.slots.duplicate(true)
	return stacks.all(func(s: Array) -> bool: return trial.add_stack(s) == int(s[1]))


## Puts stack `s` (a slot array) into the bag as `add` does; returns how many of it went in.
func add_stack(s: Array) -> int:
	return add(s[0], s[1], _worn(s), held(s), quality(s), text_of(s))


## Lets `days` of game time go by on the works in this store (works): each slot's age goes
## its share of the days its work takes, and a work at the end is done (_done).
## True when anything was told (changed).
func work(days: float) -> bool:
	if works.is_empty():
		return false
	_work_carry += days
	var least := SPOIL_STEP
	for w: Dictionary in works.values():
		least = minf(least, float(w.days) / WORK_PARTS)
	if _work_carry < least:
		return false
	var step := _work_carry
	_work_carry = 0.0
	var told := false
	for i: int in works.keys():
		var s = slots[i] if i >= 0 and i < slots.size() else null
		if s == null:
			works.erase(i)
			continue
		var takes := float(works[i].days)
		var was := _worn(s)
		var age := ROTTEN if takes <= 0.0 else mini(ROTTEN, was + maxi(1, roundi(step / takes * ROTTEN)))
		if age >= ROTTEN:
			_done(i)
			told = true
		else:
			slots[i] = stack(s[0], s[1], age, null, quality(s), text_of(s))
			told = told or age / TELL_AGE != was / TELL_AGE
		stamp += 1
	if told:
		changed.emit()
	return told


## The work in slot `i` is done: what comes of it lies there, fresh, a full stack at most; what more there is and what
## comes besides goes into the other slots, and what finds no room there is spilt (take_spilt). Its maker is owed the
## points (finished).
func _done(i: int) -> void:
	var w: Dictionary = works[i]
	var s: Array = slots[i]
	works.erase(i)
	var gives: Array = w.get("gives", [])
	if gives.is_empty():
		slots[i] = stack(s[0], s[1], 0, null, quality(s), text_of(s))
		return
	var got := {}
	for g: Array in gives:
		var times := int(w.times)
		if float(g[2]) < 1.0:
			times = range(times).reduce(func(n: int, _k: int) -> int: return n + int(Dice.unit() < float(g[2])), 0)
		got[g[0]] = int(got.get(g[0], 0)) + int(g[1]) * times
	slots[i] = null
	# A vessel comes with the water it was left (StationLoads._gives).
	var worn: int = gives[0][3] if gives[0].size() > 3 else 0
	for id: String in got:
		var text: String = w.get("text", "") if id == gives[0][0] else ""
		# Better than the best of materials only the thing itself comes out of a master's hand (Mastery).
		var q := int(w.q) if id == gives[0][0] else mini(int(w.q), Quality.MAX)
		var less := worn if id == gives[0][0] else 0
		var n: int = got[id]
		if slots[i] == null and id == gives[0][0]:
			var k := mini(n, Items.stack_size(id))
			slots[i] = stack(id, k, less, null, q, text)
			n -= k
		if n > 0:
			var left := n - add(id, n, less, null, q, text)
			if left > 0:
				_spilt.append(stack(id, left, less, null, q, text))
	if w.get("recipe", "") != "":
		_owe(int(w.get("by", 0)), w.recipe, int(w.times))


## The points of recipe `recipe` made `times` times are owed to player `by` (finished).
func _owe(by: int, recipe: String, times: int) -> void:
	for f: Array in finished:
		if f[0] == by and f[1] == recipe:
			f[2] += times
			return
	finished.append([by, recipe, times])
	if finished.size() > FINISHED_MOST:
		finished.pop_front()


## The makers still owed for the works done are those of `owed` (finished) from now on, the others have had their points: a
## save is told of it (stamp), or they would have them again after it is read.
func paid(owed: Array) -> void:
	if owed.size() != finished.size():
		stamp += 1
	finished = owed


## What the works done found no slot for, stacks, and no longer kept here: they lie on the ground by the station.
func take_spilt() -> Array:
	var out := _spilt
	_spilt = []
	return out


func _bump() -> void:
	stamp += 1


static func _worn(s: Array) -> int:
	return s[2] if s.size() > 2 else 0


## One swing of tool `id` that lasts `durability` swings at the normal quality (more or
## fewer at its own, Quality.durability, less what is ground off it): the most worn such
## tool in the bag wears (past the first `skip` of them); true when it broke and is gone. One
## worn out of a stack goes to a slot of its own, so the worn ones lie
## apart from the new; with no slot free the stack keeps the wear of the one in use.
func wear_tool(id: String, durability: int, skip := 0) -> bool:
	if durability <= 0 or endless:
		return false
	for i: int in _wear_order(id):
		var s: Array = slots[i]
		if skip >= s[1]:
			skip -= s[1]
			continue
		var w := _worn(s) + 1
		var q := quality(s)
		var lasts := Quality.durability(durability, q) - ground_of(s)
		var free := slots.find(null)
		# Its text goes on with it: who made it, what is ground off it.
		if s[1] > 1 and free >= 0:
			slots[i] = stack(id, s[1] - 1, _worn(s), null, q, text_of(s))
			if w >= lasts:
				changed.emit()
				return true
			slots[free] = stack(id, 1, w, null, q, text_of(s))
		elif w >= lasts:
			take_slot(i, 1)
			if slots[i] != null:
				slots[i] = stack(id, slots[i][1], 0, null, q, text_of(s))
			return true
		else:
			slots[i] = stack(id, s[1], w, null, q, text_of(s))
		changed.emit()
		return false
	return false


## The order wear_tool wears the stacks of `id` in: the one with the least left first (the most
## worn, what is ground off it counted).
func _wear_order(id: String) -> Array:
	var at := []
	for i in slots.size():
		if slots[i] != null and slots[i][0] == id and not works.has(i):
			at.append(i)
	at.sort_custom(func(a: int, b: int) -> bool:
		var gone_a := _worn(slots[a]) + ground_of(slots[a])
		var gone_b := _worn(slots[b]) + ground_of(slots[b])
		return gone_a > gone_b or gone_a == gone_b and a < b)
	return at


## The quality of tool `id` in use: of the stack that wears first (see wear_tool).
func tool_quality(id: String) -> int:
	return quality_at(next_of(id))


## Who made tool `id` in use (Marks): of the stack that wears first, "" for none.
func tool_maker(id: String) -> String:
	var at := next_of(id)
	return "" if at < 0 else maker_of(slots[at])


## The thing in slot `i` (one that can be dyed, Items.dyeable) dyed with dye `dye` ("":
## its own colours again).
func set_dye(i: int, dye: String) -> void:
	if slots[i] != null and Items.dyeable(slots[i][0]):
		set_own(i, dye)


## The thing in slot `i` says `text` of its own (Marks.own) from now on: its dye, a rod's float; who made it and what is
## ground off it stay.
func set_own(i: int, text: String) -> void:
	var s = slots[i]
	if s != null:
		slots[i] = stack(s[0], s[1], _worn(s), held(s), quality(s), Marks.join(s[0], text, maker_of(s), ground_of(s)))
		changed.emit()


## The tool in slot `i` is as good as new: what was ground off it comes back too.
func mend(i: int) -> void:
	var s = slots[i]
	if s != null and (_worn(s) > 0 or ground_of(s) > 0):
		slots[i] = stack(s[0], s[1], 0, null, quality(s), Marks.join(s[0], Marks.own(text_of(s)), maker_of(s)))
		changed.emit()


## The worn tool in slot `i` is keen again, with `off` more of its strokes ground off for good (Whetstone).
func sharpen(i: int, off: int) -> void:
	var s = slots[i]
	if s != null and _worn(s) > 0:
		slots[i] = stack(s[0], s[1], 0, null, quality(s), Marks.join(s[0], Marks.own(text_of(s)), maker_of(s), ground_of(s) + off))
		changed.emit()


## How many of item `id` lie in the bag, `which` stacks of it (ANY, PLAIN, FINE).
func count(id: String, which := ANY) -> int:
	var n: int = quiver.count(id, which) if quiver != null else 0
	for i in slots.size():
		var s = slots[i]
		if s != null and s[0] == id and not works.has(i) and (which == ANY or _is_fine(s) == (which == FINE)):
			n += s[1]
	return n


## Every stack in the bag and in the quiver worn, as they lie.
func stacks() -> Array:
	return (slots + quiver.slots if quiver != null else slots).filter(func(s) -> bool: return s != null)


## Every stack in the bag and the quiver, and both emptied of it (what a death leaves in a sack:
## what is worn stays on, user's pick 2026-12-13).
func take_all() -> Array:
	var out := []
	for i: int in works.keys():
		out.append_array(take_work(i))
	for i in slots.size():
		if slots[i] != null:
			out.append(slots[i])
			slots[i] = null
	works.clear()
	if quiver != null:
		# Its own word of it would tell of the bag half emptied.
		quiver.set_block_signals(true)
		out.append_array(quiver.take_all())
		quiver.set_block_signals(false)
	if not out.is_empty():
		changed.emit()
	return out


func is_empty() -> bool:
	for s in slots:
		if s != null:
			return false
	return quiver == null or quiver.is_empty()


## Weight of everything in the bag, kg, with what chests in it hold and what is worn.
func weight() -> float:
	var w := 0.0
	for on: String in gear:
		w += Items.weight(gear[on])
	for s in slots:
		if s != null:
			w += stack_weight(s)
	return w + (quiver.weight() if quiver != null else 0.0)


## Weight of slot `i`, kg: its items and what a chest among them holds.
func slot_weight(i: int) -> float:
	return stack_weight(slots[i])


## Weight of stack `s` (a slot's array, or null), kg.
static func stack_weight(s) -> float:
	if s == null:
		return 0.0
	# (The record once: a bag of every thing is summed at each change of it.)
	var it: Dictionary = Items.get_item(s[0])
	var w: float = it.get("weight", 0.0) * s[1]
	# A trophy fish weighs what it was caught at (its text, Fishing.trophy_text; the user's pick 2026-12-17).
	if it.get("trophy", 0.0) > 0.0 and is_trophy(s):
		w = trophy_grams(text_of(s)) / 1000.0 * s[1]
	# What a bag or chest holds weighs with it, and what a bag in it holds too.
	if held(s) != null:
		for h in s[3].get("slots", []):
			if h is Array and h.size() >= 2:
				w += stack_weight(h)
	return w


## The grams of a trophy fish's text ("<grams>|<angler>", Fishing.trophy_text), 0 for one that is none.
static func trophy_grams(text: String) -> int:
	var cut := text.find("|")
	var g := text.left(cut) if cut >= 0 else ""
	return int(g) if g.is_valid_int() and int(g) > 0 else 0


## Whether stack `s` (a slot's array, or null) is a trophy fish (backlog 2г item 16): a fish with a `trophy` weight
## whose text holds the grams it was caught at.
static func is_trophy(s) -> bool:
	return s != null and Items.get_item(s[0]).get("trophy", 0.0) > 0.0 and trophy_grams(text_of(s)) > 0


## The weight, kg, summed only when the bag has changed (`stamp`): for what asks each frame and each tick (the pace,
## the sweat, the bars). Summed each time it took a phone 0.3-0.5 ms a frame with an ordinary bag and 9 ms with one of
## every thing (2026-12-24).
func carried() -> float:
	if _carried_at != stamp:
		_carried_at = stamp
		_carried = weight()
	return _carried


## How much of the carrying limit is used: 1 at the limit.
func load_share() -> float:
	return carried() / weight_limit


## The pace the load allows: 1 up to the limit, down to OVERLOAD_PACE at OVERLOAD
## times the limit and beyond.
func speed_factor() -> float:
	if not heavy:
		return 1.0
	var over := (load_share() - 1.0) / (OVERLOAD - 1.0)
	return clampf(1.0 - over * (1.0 - OVERLOAD_PACE), OVERLOAD_PACE, 1.0)


func overloaded() -> bool:
	return heavy and load_share() > 1.0


## What `s[1]` things of stack `s` lying on the ground are (WorldData.drops data): their
## count, or {"n", "worn", "q", "text"} for a worn tool, things of a quality other than
## NORMAL or a sign with words.
static func drop_data(s: Array) -> Variant:
	var w := _worn(s)
	var q := quality(s)
	var text := text_of(s)
	if w == 0 and q == NORMAL and text == "":
		return s[1]
	var d := {"n": s[1]}
	if w != 0:
		d.worn = w
	if q != NORMAL:
		d.q = q
	if text != "":
		d.text = text
	return d


## Slot array `s` of a save (or of to_dict data) for item `id`, as the bag keeps it:
## what neither wears nor spoils keeps no wear, a chest with things is one.
static func _read(id: String, s: Array) -> Array:
	var w: int = int(s[2]) if s.size() >= 3 and (s[2] is int or s[2] is float) and keeps_wear(id) else 0
	var inside: Variant = s[3] if s.size() >= 4 and s[3] is Dictionary else null
	var q: int = int(s[4]) if s.size() >= 5 and (s[4] is int or s[4] is float) else NORMAL
	var text := read_text(id, text_of(s), q)
	# An id the game no longer has, paid back in what it was made of (Items.canon_count).
	# (A stack grown so is never more than one slot holds.)
	var n := 1 if inside != null else int(s[1])
	var paid := Items.canon_count(str(s[0]), n)
	return stack(id, mini(paid, maxi(n, Items.stack_size(id))), w, inside, q, text)


## The text `text` item `id` of quality `q` has in a save (or in to_dict data), as a slot keeps it.
static func read_text(id: String, text: String, q := NORMAL) -> String:
	text = text.left(TEXT_MOST)
	if text != "" and not Specimens.sizes(id).is_empty():
		# A fine find keeps its size, one there is, and who found it (Specimens).
		return Specimens.clean(id, text)
	if Dishes.is_dish(id):
		# A dish of a pot keeps the products it is of, those there still are.
		return Dishes.text_of(Array(text.split(Dishes.AND, false)))
	# A marked thing keeps its maker's name (Marks), cleaned; nothing else keeps the mark. A tool keeps what is ground
	# off it, never more than it has (ground_of).
	var by := Marks.maker(text)
	var off := mini(Marks.ground(text), maxi(0, Quality.durability(int(Items.get_item(id).get("durability", 0)), q) - 1))
	text = Marks.own(text)
	# A dyed thing keeps a dye there is; a dye gone from the game leaves its own colours.
	if text != "" and Items.dyeable(id) and not Items.is_dye(Items.canon(text)):
		text = ""
	elif text != "" and Items.dyeable(id):
		text = Items.get_item(Items.canon(text)).id
	elif text != "" and Items.get_item(id).get("day_plate", false):
		text = str(clampi(text.to_int(), 0, 1 << 30)) if text.is_valid_int() else ""
	return Marks.join(id, text, by, off)


## The bag as plain data for a save or the network: {"slots": [[id, count] or null...]},
## "gear" ({slot: id}) when something is worn, with "gear_out" true (what is worn is out
## of the slots, see from_dict), "gear_dyes" ({slot: dye id}) when what is worn is dyed,
## "quiver" ({"slots": [...]}) when the quiver worn has arrows, "gear_q" ({slot: quality}) when it is of a quality other than NORMAL, and "grown" (see
## grow) when a playtest made it wider, "works" ([[slot, days], ...], see works) when work
## is left in it.
func to_dict() -> Dictionary:
	var d := {"slots": slots.duplicate(true)}
	if not gear.is_empty():
		d.gear = gear.duplicate()
		d.gear_out = true
	if not gear_dye.is_empty():
		d.gear_dyes = gear_dye.duplicate()
	if not gear_q.is_empty():
		d.gear_q = gear_q.duplicate()
	if not gear_by.is_empty():
		d.gear_by = gear_by.duplicate()
	if quiver != null and not quiver.is_empty():
		d.quiver = {"slots": quiver.slots.duplicate(true)}
	if grown > 0:
		d.grown = grown
	if not works.is_empty():
		d.works = works.keys().map(func(i: int) -> Array: return _work_out(i))
	if not finished.is_empty():
		d.finished = finished.duplicate(true)
	if not last_made.is_empty():
		d.last_made = last_made.duplicate()
	return d


## `d` (to_dict) as the players near a store are told it: not whose the works in it are and whose mark what they make will
## bear, nor who is owed for those done.
static func nameless(d: Dictionary) -> Dictionary:
	d.erase("finished")
	for w: Array in d.get("works", []):
		if w.size() > 9:
			w[8] = ""
			w[9] = -1
	if d.get("quiver") is Dictionary:
		nameless(d.quiver)
	for s: Variant in d.slots:
		if s != null and s.size() > 3 and s[3] is Dictionary:
			nameless(s[3])
	return d


## The work in slot `i` as to_dict writes it: [slot, days, recipe, times, gives, with, was, quality, text, by], one of an
## older save as it was, [slot, days].
func _work_out(i: int) -> Array:
	var w: Dictionary = works[i]
	if w.get("gives", []).is_empty():
		return [i, w.days]
	return [i, w.days, w.recipe, w.times, w.gives.duplicate(true), w.with.duplicate(true), w.was, w.q, w.text, w.by]


## The work array `w` of a save or a message says (_work_out), {} for one that is none.
static func _work_in(w: Array) -> Dictionary:
	if not _number(w[1]):
		return {}
	var out := {"days": clampf(float(w[1]), 0.0, 1000.0)}
	if w.size() == 2:
		return out
	if w.size() != 10 or not (w[2] is String and _number(w[3]) and w[4] is Array and w[5] is Array and _number(w[6])
			and _number(w[7]) and w[8] is String and _number(w[9])):
		return {}
	var gives := []
	for g: Variant in w[4]:
		if g is Array and g.size() in [3, 4] and g[0] is String and Items.has(Items.canon(g[0])) and g.slice(1).all(_number):
			gives.append([Items.get_item(Items.canon(g[0])).id, clampi(int(g[1]), 1, 1000), clampf(float(g[2]), 0.0, 1.0)])
			if g.size() == 4:
				gives[-1].append(clampi(int(g[3]), 0, ROTTEN))
	var with := []
	for t: Variant in w[5]:
		if t is Array and t.size() == 4 and t[0] is String and Items.has(Items.canon(t[0])) and t.slice(1).all(_number):
			with.append([Items.get_item(Items.canon(t[0])).id, clampi(int(t[1]), 1, 10000), clampi(int(t[2]), 0, ROTTEN),
				clampi(int(t[3]), MIN_QUALITY, MAX_QUALITY)])
	out.merge({"recipe": w[2].left(RECIPE_MOST), "times": clampi(int(w[3]), 1, 1000), "gives": gives, "with": with,
		"was": clampi(int(w[6]), 0, ROTTEN), "q": clampi(int(w[7]), MIN_QUALITY, MAX_QUALITY), "text": w[8].left(TEXT_MOST), "by": int(w[9])})
	return out


## Whether `v` of a save or a message is a number a rule may count with.
static func _number(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v))


## Fills the bag from to_dict() data; unknown items are left out.
func from_dict(d: Dictionary) -> void:
	gear = {}
	gear_dye = {}
	gear_q = {}
	gear_by = {}
	var bys: Dictionary = d.get("gear_by") if d.get("gear_by") is Dictionary else {}
	var qs: Dictionary = d.get("gear_q") if d.get("gear_q") is Dictionary else {}
	var worn: Variant = d.get("gear")
	if worn is Dictionary:
		for on: Variant in worn:
			var id := Items.canon(str(worn[on]))
			if str(on) in WEAR_SLOTS and Items.has(id) and Items.wear_on(id) == str(on):
				gear[str(on)] = Items.get_item(id).id
				var dye := str((d.get("gear_dyes") if d.get("gear_dyes") is Dictionary else {}).get(on, ""))
				if Items.dyeable(id) and Items.is_dye(Items.canon(dye)):
					_set_dye(str(on), Items.get_item(Items.canon(dye)).id)
				var q: Variant = qs.get(on, NORMAL)
				_set_q(str(on), int(q) if (q is int or q is float) and is_finite(float(q)) else NORMAL)
				_set_by(str(on), Marks.maker(Marks.join(id, "", str(bys.get(on, "")))))
	var g: Variant = d.get("grown", 0)
	var n: int = clampi(int(g), 0, MOST_GROWN) if (g is int or g is float) and is_finite(float(g)) else 0
	base += n - grown
	grown = n
	slots.resize(base + Items.bag_slots(gear.get("back", "")))
	slots.fill(null)
	var saved: Array = d.slots if d.get("slots") is Array else []
	if not is_same(_whole_of, Items.BY_ID) or _whole.size() > 2 * slots.size():
		# The mods were read anew, or most of what is remembered is long gone from the bag.
		_whole = {}
		_whole_of = Items.BY_ID
	for i in mini(saved.size(), slots.size()):
		var s = saved[i]
		if copied and _whole.has(s):
			slots[i] = s.duplicate()
		elif s is Array and s.size() in [2, 3, 4, 5, 6] and s[0] is String and Items.has(Items.canon(s[0])) and _number(s[1]) and int(s[1]) > 0:
			slots[i] = _read(Items.get_item(Items.canon(s[0])).id, s)
			# A quiver keeps nothing but its arrows, whatever a save or a message says.
			if not fits(slots[i][0]) or only != "" and held(slots[i]) != null:
				slots[i] = null
			elif copied and slots[i] == s:
				_whole[s.duplicate(true)] = true
	_read_quiver(d.get("quiver"))
	works = {}
	if d.get("works") is Array:
		for w: Variant in d.works:
			if not (w is Array and w.size() >= 2 and _number(w[0]) and int(w[0]) >= 0 and int(w[0]) < slots.size() \
					and slots[int(w[0])] != null):
				continue
			var k := int(w[0])
			var work := _work_in(w)
			if work.is_empty():
				continue
			works[k] = work
			# Its age is how far the work has gone, whatever the thing keeps of its own (_read).
			var at: Array = slots[k]
			var age: Variant = saved[k][2] if saved[k].size() > 2 else 0
			age = clampi(int(age), 0, ROTTEN - 1) if _number(age) else 0
			slots[k] = stack(at[0], at[1], age, null, quality(at), text_of(at))
	finished = []
	if d.get("finished") is Array:
		for f: Variant in d.finished.slice(0, FINISHED_MOST):
			if f is Array and f.size() == 3 and _number(f[0]) and f[1] is String and _number(f[2]):
				finished.append([int(f[0]), f[1], clampi(int(f[2]), 1, 1000)])
	last_made = {}
	if d.get("last_made") is Dictionary:
		for id: Variant in d.last_made:
			if id is String and Items.has(Items.canon(id)) and d.last_made[id] is String and last_made.size() < FINISHED_MOST:
				last_made[Items.get_item(Items.canon(id)).id] = d.last_made[id]
	if not d.get("gear_out", false):
		_out_of_slots()
	changed.emit()


## A save of when what was worn stayed in its slot of the bag (2026-11-02 … 2026-12-13):
## the first stack of each worn thing holding no things of its own, of its dye (for the
## back, of the slots the character always has), gives one up to the body slot, with its
## quality. A thing found in no slot was worn apart already (a save older still).
func _out_of_slots() -> void:
	for on: String in gear:
		for i in (base if on == "back" else slots.size()):
			var s = slots[i]
			if s != null and s[0] == gear[on] and held(s) == null and dye_of(s) == gear_dye.get(on, ""):
				_set_q(on, quality(s))
				slots[i] = stack(s[0], s[1] - 1, _worn(s), null, quality(s), text_of(s)) if s[1] > 1 else null
				break
