extends "res://src/client/ui/bag/inventory_base.gd"
## The bag window's part (InventoryWindow) with the storages near: their strips and cells under the bag, putting in,
## taking out, spreading what the bag holds over them.

const HotbarSlot := preload("res://src/client/ui/bag/hotbar_slot.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const DragScroll := preload("res://src/client/ui/kit/drag_scroll.gd")
const PullSearch := preload("res://src/client/ui/kit/pull_search.gd")
const FoldStrip := preload("res://src/client/ui/kit/fold_strip.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const BagSwitches := preload("res://src/client/ui/bag/bag_switches.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Phrases := preload("res://src/client/common/phrases.gd")
const StationPot := preload("res://src/client/ui/bag/station_pot.gd")
const StoreSeek := preload("res://src/client/ui/bag/store_seek.gd")
const StoreOrder := preload("res://src/client/ui/bag/store_order.gd")
## The room between the bag's slots and a chest's, and between chests.
const CHEST_GAP := 2
## How long a storage tapped in the world waits for its strip to be laid out and glided
## to, in ms (_glide).
const GLIDE_WAIT := 3000
const SLOT := 40
## How long a button that asks first stays red, in seconds (TwoTap).
const ASK_WAIT := 3.0
## The tips of «в хранилище» by what the lock keeps in the bag (BagSwitches): putting everything, and each to its like;
## on a storage's strip the latter puts there only what lies there already (the lock off, on).
const PUT_ALL_TIPS := ["[move_everything_to_the_chest]", "[move_all_but_the_first_row]", "[move_all_but_the_favourites]",
	"[move_all_but_the_first_row_and]"]
const SPREAD_TIPS := ["[spread_everything]", "[spread_all_but_the_first_row]", "[spread_all_but_the_favourites]",
	"[spread_all_but_the_first_row_and]"]
const PUT_ALIKE_TIPS := ["[put_in_what_lies_here]", "[put_in_what_lies_here_but]"]

## The side of a slot now (see fit).
var slot := SLOT
var _bag_page: VBoxContainer
## The bag's slots scroll when there are more than the screen has room for.
var scroll: ScrollContainer
var _kinds: IconTabs
## The list of the bag's slots and the chests'.
var list: VBoxContainer
var _own_box: Control
## The ids «каждое к своему» may take out of the bag (Inventory.going), while the switch says so.
var _going := {}
## The storages folded (_fold_key), while the game runs: the bag's own slots as OWN.
var _folded := {}
## The one a tap folds or opens now: it moves, the others stand at once as they are to be.
var _moved := ""
## What is looked for among the things shown, by the search and the kind chosen (sought). While it is searched for: the
## storages that have held it since its words were typed, the only ones shown, and which parts are open (true) or folded,
## as the search or a tap since left them, by _fold_key. Nothing of the list goes from under the finger as things are taken
## out: only other words show other storages.
var _seek := StoreSeek.new()
var _found := {}
var _open_now := {}
## Whether it finds nothing, in the bag nor in the storages near: with nothing chosen the panel says so, and where such a
## thing comes from «Книга знаний» tells, if it lists one (`_in_book`): those words open the book with the same search.
var _nowhere := false
var _in_book := false
## The panel's switches, by the chosen stack's name.
var switches: BagSwitches
## The station opened by a tap on it, {} for none: its slots stand first in the list, right over the bag's, till the
## window is closed.
var _ahead := {}
## The pot over the fire opened (_ahead), where things are laid to be cooked together.
var pot: StationPot
## Puts into the storages what the switch says, and takes all out of them.
var _put_in: Button
var _all_out: Button
## The buttons that ask first: the bin, and «забрать всё из хранилищ» with several near.
var _asks := TwoTap.new(ASK_WAIT)
## Whether the main button takes the chosen stack out of a chest.
var _takes_out := false
## Dragging over the bag's slots scrolls them.
var drag: DragScroll
## «Поиск» over the bag's slots, shown by pulling them down (PullSearch): the stacks of
## other names are dimmed, as those of the other kinds.
var _search: PullSearch
## Keeps the storages near in the same order.
var _stores := StoreOrder.new(self)
var _nearest := {}
## The storage (a record of Props.placed) or the type of them (StoreTypes.TYPES) the bag's list glides to once it is laid
## out (_glide), null for none.
var _glide_to: Variant = null


## A grid of `n` slots in `parent`, kept in `cells`; a tap on slot i calls `tap` with i.
func _slot_grid(parent: Node, n: int, cells: Array, tap: Callable) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	parent.add_child(grid)
	_grow_grid(grid, n, cells, tap)
	return grid


## Makes grid `grid` (its slots kept in `cells`) `n` slots long: a bag worn on the back
## adds slots, taken off it takes them away.
func _grow_grid(grid: GridContainer, n: int, cells: Array, tap: Callable) -> void:
	while cells.size() > n:
		var last: Control = cells.pop_back()
		# Out of the grid at once, so the window is measured without it.
		grid.remove_child(last)
		last.queue_free()
	while cells.size() < n:
		var i := cells.size()
		var s = HotbarSlot.new(slot)
		# Picked as the finger lifts: a finger dragged over the bag scrolls it instead.
		s.on_release = true
		s.pressed.connect(func() -> void: tap.call(i))
		# Held, the stack is taken up (SlotDrag), and let go where it was its menu opens (_open_menu): no hint of its own.
		s.set_meta(ButtonTips.OWN_HOLD, true)
		grid.add_child(s)
		cells.append(s)


## Shows the storages of type `type` (StoreHeads): the list glides to the heading over them.
func _show_type(type: String) -> void:
	refresh()
	_glide(type)


## Glides the list so that the strip of `to`, a storage or the heading of a type (_strip_of), stands at the top (as far as
## the list scrolls) once the list is laid out with it: the chests' grids are made, and the
## window sized, at the end of the frame they are seen, the scroll's range a frame later.
## For GLIDE_WAIT ms (by the clock: a phone's frames are long) it keeps the list there,
## gliding again whenever it is not (the strips made anew, the range or the page changed),
## and gives way to a finger or the wheel on the list (DragScroll.touched).
func _glide(to: Variant) -> void:
	_glide_to = to
	var touched: int = drag.touched
	var until := Time.get_ticks_msec() + GLIDE_WAIT
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		if not is_same(_glide_to, to) or not visible or not _bag_page.visible:
			return
		if drag.touched != touched:
			break
		var line := _strip_of(to)
		if line == null or FoldPart.moves(scroll):
			continue
		var bar := scroll.get_v_scroll_bar()
		var top := strip_top(line)
		# A strip just made sits at the top of the list, already of its size, till the list
		# sorts it under the bag's slots (the frame can come first: the tap that opened the
		# chest came before it, 2026-11-27); the bar's range follows the list's height.
		if not line.is_visible_in_tree() or top <= 0.0 and not is_same(to, _ahead) or list.size.y < top \
				or bar.max_value < list.get_combined_minimum_size().y - 0.5:
			continue
		var at := clampf(top, 0.0, maxf(bar.max_value - bar.page, 0.0))
		if absf(scroll.scroll_vertical - at) > 1.0 and not drag.moving():
			drag.glide_to(at)
	if is_same(_glide_to, to):
		_glide_to = null


## The strip of storage `of` in the list, or the heading of a type of them (StoreTypes.TYPES); null for one not there.
func _strip_of(of: Variant) -> Control:
	if of is String:
		return heads.heads[of].line if heads.heads.has(of) else null
	var i := chests.find(of)
	return chest_grids[i].line if i >= 0 and i < chest_grids.size() else null


## How far down the list the strip `line` stands.
func strip_top(line: Control) -> float:
	return (list.get_global_transform().affine_inverse() * line.get_global_transform().origin).y


## What is looked for over the bag (StoreSeek.follow): [the search as typed, its words, the kind of things chosen], each
## "" for none.
func sought() -> Array:
	return [_search.text, _search.words(), _kinds.chosen]


## The search over the bag goes on with `typed`: a storage that glowed for it was opened (ChestMarks.sought_in).
func look_for(typed: String) -> void:
	if typed != _search.text:
		_search.text = typed
		_search.reveal()


## The storage lit among those shown, the one the buttons put things into; {} with one shown alone or while they put
## each thing to its like.
func lit_chest() -> Dictionary:
	return chest_entry if chests.size() > 1 and switches.state("put") != BagSwitches.PUT_SPREAD else {}


## The storage the buttons put things into is `e` now, chosen by the player (`by_hand`) or the nearest; never the quiver worn.
func _show_chest(e: Dictionary, by_hand := true) -> void:
	if e.has("on_back"):
		return
	chest_entry = e
	_chest_chosen = by_hand and not e.is_empty()


## The stack at slot `at` of `from` to slot `i` of `to` (moved, swapped or topped up), then
## nothing chosen. Moved about among the slots the bag is sorted in, or inside a storage kept in order, it is laid out by
## hand: the sorting goes off (the user, 2026-12-25), so that it stays there.
func _put(from, at: int, to, i: int) -> void:
	if from == pot.bag or to == pot.bag:
		pot.move(from, at, to, i)
		let_go()
		refresh()
		return
	# Of a station the server says itself why nothing went in or out (StationLoads).
	var says := chests.any(func(c: Dictionary) -> bool:
		return (is_same(c.items, to) or is_same(c.items, from)) and (StationSlots.is_station(c) or StationSlots.is_packed(c)))
	var r = game.net.request(Protocol.BAG_PUT, [_where(from), at, _where(to), i])
	var refused: bool = r.done and not (r.value is bool and r.value)
	if refused and not says:
		var quivers: bool = from.only != "" or to.only != ""
		game.character.nag("nest", "[quiver_takes_arrows]" if quivers else "[a_chest_with_things_cant_n2]")
	var inv = game.character.inventory
	if not refused and is_same(from, to) and (mini(at, i) >= switches.first() if from == inv
			else chests.any(func(c: Dictionary) -> bool: return is_same(c.items, to) and _stores.sorts(c))):
		switches.stop_sorting()
	let_go()
	refresh()


## The chosen stack out of its storage into the bag, and nothing chosen: a tap that goes on must not eat it there.
func _take_out() -> void:
	if taken_from == null or taken_from.slots[_at] == null:
		return
	if taken_from == pot.bag:
		pot.take(_at)
		let_go()
		refresh()
		return
	var work: bool = taken_from.works.has(_at)
	game.net.request(Protocol.BAG_MOVE, [_where(taken_from), _at, null]).then(func(v: Variant) -> void:
		if v is int and v == 0:
			if not work:
				game.character.nag("chest", "[no_room_in_the_bag]")
		else:
			let_go()
		refresh())


## «В хранилище», into storage `e` ({}: those near), what the panel's switch says: the chosen stack, all of the bag, or
## each thing to its like (spread_out); in the last two but what the lock keeps.
func put_in(e: Dictionary) -> void:
	match switches.state("put"):
		BagSwitches.PUT_ONE:
			_put_chosen(e)
		BagSwitches.PUT_ALL:
			_put_all(e)
		BagSwitches.PUT_SPREAD:
			spread_out(e)


## The chosen stack into storage `e`; what of it finds no room goes on into the chests near (the server's rule). It
## stays chosen where it went, so the main button takes it back.
func _put_chosen(e: Dictionary) -> void:
	var chest = e.get("items")
	if chest == null or taken_from == null or taken_from == pot.bag or taken_from.slots[_at] == null:
		return
	if taken_from == chest:
		_take_out()
		return
	var from = taken_from
	var at := _at
	var id: String = from.slots[at][0]
	var had: int = from.slots[at][1]
	var before: Array = chest.slots.duplicate(true)
	game.net.request(Protocol.BAG_MOVE, [_where(from), at, Placed.key_of(e)]).then(func(v: Variant) -> void:
		if v is int and v == 0:
			if not StationSlots.is_station(e):
				game.character.nag("chest", "[a_chest_with_things_cant_n3]" if from.contents(at) != null else "[the_chest_is_full]")
		elif v is int and v >= had or StationSlots.is_station(e):
			# Chosen where the stack went: the first slot of it that changed.
			var land := -1
			for i in chest.slots.size():
				var t = chest.slots[i]
				if t != null and t[0] == id and (i >= before.size() or str(before[i]) != str(t)):
					land = i
					break
			let_go()
			if land >= 0:
				taken_from = chest
				_at = land
		refresh())


## A handful of the chosen stack into the pot (StationPot). It stays chosen where it went, as with any storage (_put_chosen).
func _put_in_pot() -> void:
	var at := pot.put(taken_from.slots[_at])
	if at >= 0:
		let_go()
		taken_from = pot.bag
		_at = at
	refresh()


## Whether bag `inv` has anything the lock lets go.
func _any_to_put(inv) -> bool:
	var kept := switches.kept()
	return inv.slots.slice(switches.first()).any(func(s) -> bool: return s != null and not kept.has(s[0]))


## All of the bag into storage `e`, but what the lock keeps, and what finds no room there into the chests near, nearest
## first (the server's rule).
func _put_all(e: Dictionary) -> void:
	if e.get("items") == null:
		return
	let_go()
	var had := _any_to_put(game.character.inventory)
	game.net.request(Protocol.BAG_ALL, [null, Placed.key_of(e), switches.first(), switches.kept()]).then(func(v: Variant) -> void:
		if v is int and v == 0 and had:
			game.character.nag("chest", "[the_chest_is_full]")
		refresh())


## The ordinary chests shown (Items.is_chest, as the server takes them: Requests BAG_SPREAD), nearest first, but one
## lying in the bag and those another's land keeps from the player.
func _plain_chests() -> Array:
	return chests.filter(func(e: Dictionary) -> bool: return not e.has("packed") and Items.is_chest(e.item) and may_take(e))


## Whether the land lets the player take things out of storage `e`; a bag in the bag is theirs.
func may_take(e: Dictionary) -> bool:
	return e.has("packed") or e.has("on_back") or game.land == null or game.land.may_open(e)


## «Разложить по сундукам» (decision 236): the bag over the ordinary chests near, each thing to its like, what has none
## to things of its kind or into the nearest with room (Inventory.spread_to), or into storage `e` alone what lies there
## already; but what the lock keeps, and with it on the tools. A message tells what went, another what found no room.
func spread_out(e := {}) -> void:
	let_go()
	var asked := [switches.first(), switches.kept(), switches.state("lock") == 0]
	if not e.is_empty():
		asked.append(Placed.key_of(e))
	game.net.request(Protocol.BAG_SPREAD, asked).then(func(v: Variant) -> void:
		if v is Array and v.size() == 2:
			_tell(["[put_away]", "[put_away_two]", "[put_away_and_more]"],
				v[0].keys().map(func(id: String) -> Array: return [Items.title(id), v[0][id]]))
			_tell(["[no_room_in_the_chests]", "[no_room_in_the_chests_two]", "[no_room_in_the_chests_and_more]"],
				v[1].map(func(id: String) -> Array: return [Items.title(id)]))
		refresh())


## Whether the bag has anything spread_out would put away.
func any_to_spread() -> bool:
	var bag = game.character.inventory
	return not bag.going(switches.first(), switches.kept(), switches.state("lock") == 0).is_empty()


## A message naming `things` (Phrases.naming); nothing for none.
func _tell(keys: Array, things: Array) -> void:
	if not things.is_empty():
		game.hud.toast(Phrases.naming(keys, things))


## The storages «забрать всё из хранилищ» empties: the station opened, of what is ready in it, else the ordinary chests
## shown that hold something, nearest first; with none shown, the storage the buttons work with.
func _to_empty() -> Array:
	var plain := _plain_chests() if _station().is_empty() else []
	return (plain if not plain.is_empty() or chest_entry.is_empty() else [chest_entry]).filter(StationSlots.has_ready)


## «Забрать всё из хранилищ»: out of several it asks first, as a tap too many would pile them all up in the bag.
func take_all_out() -> void:
	var from := _to_empty()
	if from.size() > 1 and not _asks.ask(_all_out):
		refresh()
		return
	take_all(from)


## What of storages `from` fits into the bag.
func take_all(from: Array) -> void:
	let_go()
	for e: Dictionary in from:
		var last: bool = e == from[-1]
		game.net.request(Protocol.BAG_ALL, [Placed.key_of(e), null, 0]).then(func(v: Variant) -> void:
			if last and v is int and v == 0:
				game.character.nag("chest", "[no_room_in_the_bag]")
			refresh())


## What is ready in storages `from` into the bag, a stack at a time (the button of a heading, StoreHeads.ready_in): the
## bait, the bees and what is still worked on stay.
func take_ready(from: Array) -> void:
	let_go()
	var asked := []
	for e: Dictionary in from:
		for i: int in heads.ready_in(e):
			asked.append([Placed.key_of(e), i, null])
	# How many were answered and how many things went; an Array, as a lambda gets its own copy of a number.
	var told := [0, 0]
	for args: Array in asked:
		game.net.request(Protocol.BAG_MOVE, args).then(func(v: Variant) -> void:
			told[0] += 1
			told[1] += v if v is int else 0
			if told[0] < asked.size():
				return
			if told[1] == 0:
				game.character.nag("chest", "[no_room_in_the_bag]")
			refresh())


## Storage `e` itself into the bag; a raft or boat only empty (ActionsBoat.take_vessel says why not).
func _take_up(e: Dictionary) -> void:
	let_go()
	var asked = game.net.request(Protocol.VESSEL_TAKE, [e.vessel]) if e.has("vessel") else game.net.request(Protocol.PROP_TAKE, [Placed.key_of(e)])
	asked.then(func(_v: Variant) -> void: refresh())


## The strip's button `b` takes the fire `e`, out by now, away at its second tap: a fireplace into the bag, what lies in it
## too; of a campfire nothing is left, what lay in it is on the ground beside.
func _fire_away(b: Button, e: Dictionary) -> void:
	if not _asks.ask(b):
		refresh()
	elif Placed.is_hearth(e):
		_take_up(e)
	else:
		let_go()
		game.net.request(Protocol.PROP_DESTROY, [Placed.key_of(e)]).then(func(_v: Variant) -> void: refresh())


## The same for the storages near (StoreOrder), each seen anew under this tab.
func _keep_stores() -> void:
	if not _bag_page.visible:
		_stores.forget()
	elif _stores.due and visible and switches.sorts() and not _held():
		_stores.keep(chests)


## The fire of a station shown was lit, fed, went out or burned down some.
func _on_fire(e: Dictionary) -> void:
	if visible and _bag_page.visible and chests.any(func(c: Dictionary) -> bool: return is_same(c, e)):
		_refresh_later()


## What a storage near holds changed.
func _store_changed() -> void:
	_stores.due = true
	_refresh_later()


## The search over the bag as it is now: only the storages that hold what it looks for show (the user's pick, 2026-12-25),
## and the buttons put things into the nearest of them. Words that find nothing let go of what is chosen, as in the craft
## tab, so the panel says it.
func _follow_search(inv) -> void:
	var anew := _seek.follow(sought())
	if anew:
		_found.clear()
		_open_now.clear()
		heads.search_anew()
		if not _chest_chosen:
			_show_chest(_nearest, false)
	if not _seek.on():
		return
	for e: Dictionary in chests:
		if not _found.has(_fold_key(e)) and not _seek.found_in(e.items.slots).is_empty():
			_found[_fold_key(e)] = true
	_nowhere = _found.is_empty() and _seek.found_in(inv.slots).is_empty()
	_in_book = _nowhere and _seek.kind == "" and _seek.in_book(game.workshop.knowledge)
	if anew and _nowhere:
		let_go()
	if is_same(chest_entry, _ahead) or not chest_entry.is_empty() and _found.has(_fold_key(chest_entry)):
		return
	for e: Dictionary in _plain_chests() + chests:
		if _found.has(_fold_key(e)) and not e.has("on_back"):
			_show_chest(e, false)
			return


## A part of the list is folded under its strip or opened (`on`); while something is searched for, till other words are.
func _fold(on: bool, key: String) -> void:
	if _seek.on():
		_open_now[key] = on
	elif on:
		_folded.erase(key)
	else:
		_folded[key] = true
	NewsMarks.see("stores/fold")
	_moved = key
	refresh()
	_moved = ""


## How the folded parts name storage `e`: by where it stands, one lying in the bag by its number, as sorting moves it.
static func _fold_key(e: Dictionary) -> String:
	return "%s %s" % [e.get("packed", Placed.key_of(e)), e.item]


## Button `b` as «в хранилище» now works for storage `e` ({}: the chests near), by the panel's switch; off when it would
## put nothing there (`any`: the lock lets something go), and when it is full (_no_room).
func _show_put(b: Button, e: Dictionary, any: bool) -> void:
	var what := switches.state("put")
	var lock := switches.state("lock")
	var to = e.get("items")
	var picture: String = BagSwitches.STATES.put[what][0]
	if what == BagSwitches.PUT_ONE and taken_from == pot.bag:
		b.disabled = true
		b.tooltip_text = "[move_to_the_chest]"
		b.icon = UiStyle.centred(UiStyle.icon(picture))
		return
	match what:
		BagSwitches.PUT_ONE:
			# The main button takes a chest's thing out, but where it has another use (to read a note there).
			var out: bool = to != null and taken_from == to and b == _put_in and not _takes_out
			picture = "from_chest" if out else picture
			b.tooltip_text = "[take_from_the_chest]" if out else "[move_to_the_chest]"
			b.disabled = to == null or taken_from == null or taken_from == to and not out
		BagSwitches.PUT_ALL:
			b.tooltip_text = PUT_ALL_TIPS[lock]
			b.disabled = to == null or not any
		BagSwitches.PUT_SPREAD:
			if to != null:
				b.disabled = not to.has_any(_going)
				b.tooltip_text = "[nothing_like_it_lies_here]" if b.disabled else PUT_ALIKE_TIPS[mini(lock, 1)]
			else:
				b.disabled = _going.is_empty() or _plain_chests().is_empty()
				b.tooltip_text = SPREAD_TIPS[lock]
	if not b.disabled and picture != "from_chest" and _no_room(e, b == _put_in):
		b.disabled = true
		b.tooltip_text = "[the_chest_is_full]"
	b.icon = UiStyle.centred(UiStyle.icon(picture))


## Whether storage `e` ({}: the chests near) has no free slot and what «в хранилище» would put there finds no room: of
## everything, not all of it goes onto the stacks lying there (the owner's ask, 2026-12-27); of the chosen stack or of
## things put to their like, none. The panel's button (`beyond`) counts the ordinary chests near too, as what finds no
## room goes on into them. A station says itself what it takes.
func _no_room(e: Dictionary, beyond: bool) -> bool:
	if not e.is_empty() and (StationSlots.is_station(e) or StationSlots.is_packed(e)):
		return false
	var bags := [] if e.is_empty() else [e.items]
	if beyond and (e.is_empty() or e.get("cell") is Vector3i):
		for c: Dictionary in _plain_chests():
			if not bags.has(c.items) and not is_same(c.items, taken_from):
				bags.append(c.items)
	if bags.any(func(b) -> bool: return b.slots.has(null)):
		return false
	var inv = game.character.inventory
	match switches.state("put"):
		BagSwitches.PUT_ALL:
			var kept := switches.kept()
			return not Inventory.fit_onto(bags, inv.slots.slice(switches.first()).filter(func(s) -> bool:
				return s != null and not kept.has(s[0])))
		BagSwitches.PUT_SPREAD:
			var tools: bool = switches.state("lock") == 0
			return not range(switches.first(), inv.slots.size()).any(func(i: int) -> bool:
				return inv.spreads(i, switches.kept(), tools) and bags.any(func(b) -> bool: return b.room_like(inv.slots[i]) > 0))
	var s = taken_from.slots[_at]
	# Of a chest with things in it a message says why it goes into none.
	return Inventory.held(s) == null and not bags.any(func(b) -> bool: return b.room_like(s) > 0)


## A strip and a grid under the bag for each storage within reach and each bag or chest lying in the
## bag, as many slots as it holds, type by type under their headings (StoreHeads); over the bag for the station opened
## (_ahead), right under it for the quiver worn.
func _make_chest_grids() -> void:
	for g: Dictionary in chest_grids:
		g.box.get_parent().remove_child(g.box)
		g.box.queue_free()
	chest_grids.clear()
	heads.make(chests.filter(func(e: Dictionary) -> bool: return not is_same(e, _ahead) and not e.has("on_back")))
	for i in chests.size():
		for n: Control in heads.over(chests[i]):
			list.add_child(n)
		var cells := []
		var g := _chest_line(chests[i])
		g.part = _fold_part(g.line)
		g.box = g.part.boxed()
		g.grid = _slot_grid(g.part.column, chests[i].items.slots.size(), cells, tap_slot.bind(i))
		g.cells = cells
		chest_grids.append(g)
		if is_same(chests[i], _ahead):
			list.add_child(g.box)
			list.move_child(g.box, _own_box.get_index())
		elif chests[i].has("on_back"):
			list.add_child(g.box)
			list.move_child(g.box, _own_box.get_index() + 1)
		else:
			heads.holder(chests[i], list).add_child(g.box)
	pot.make(_ahead if chests.any(func(e: Dictionary) -> bool: return is_same(e, _ahead)) else {}, list, _own_box.get_index())


## What strip `line` of the list folds: slots, asleep while folded.
func _fold_part(line: FoldStrip) -> FoldPart:
	var part := FoldPart.new(line, 0, CHEST_GAP)
	part.sleep = true
	return part


## The strip over storage `e` (FoldStrip) and its buttons, as chest_grids keeps them: its picture (_picture_of) and name.
func _chest_line(e: Dictionary) -> Dictionary:
	# A chest made by hand names its maker (Marks).
	var title := Lang.t(Items.title(e.item))
	var by := Marks.name_in(e.get("mark", ""))
	var line := FoldStrip.new(_picture_of(e), Lang.f("[thing_by_s]", [title, by]) if by != "" else title)
	line.turned.connect(_fold.bind(_fold_key(e)))
	var longer := _keeps_longer(e)
	if longer > 1.0:
		# After the words, paler: «(clock ×N)», how many times longer food keeps here.
		var tag := HBoxContainer.new()
		tag.add_theme_constant_override("separation", 2)
		tag.modulate.a = 0.6
		tag.mouse_filter = Control.MOUSE_FILTER_PASS
		tag.tooltip_text = "[food_keeps_longer_here]"
		var clock := TextureRect.new()
		clock.texture = UiStyle.icon("clock")
		clock.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		clock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		clock.mouse_filter = Control.MOUSE_FILTER_PASS
		# A whole number without its «.0».
		var x := snappedf(longer, 0.1)
		var times := str(roundi(x)) if absf(x - roundf(x)) < 0.05 else String.num(x, 1)
		for n: Control in [UiStyle.label("(", UiStyle.MUTED), clock, UiStyle.label("×" + times + ")", UiStyle.MUTED)]:
			if n is Label:
				n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			tag.add_child(n)
		line.add_tag(tag)
	var station := StationSlots.is_station(e)
	var g := {"line": line, "lift": null, "put": null, "fire": StationSlots.fit_strip(game, line, e, _fire_away.bind(e)) if station else {}}
	# A station that works by itself, or a store a recipe lays things into, set down: a button opens its recipes (what
	# to lay in it).
	if station or e.has("cell") and not e.has("vessel") and not e.has("beast") and Crafting.put_store(e.item):
		line.add_button("hammer", "[its_recipes]", show_station.bind(e))
	if not station and not StationSlots.is_packed(e) and not e.has("on_back"):
		g.put = line.add_button("to_chest", "", put_in.bind(e))
	g.out = line.add_button("from_chest_all", "[take_what_is_ready]" if station else "[take_everything_from_the_chest]",
		func() -> void: take_all([e]))
	# A chest set down is taken up; one in the bag is there already, the boat sat in stays, a campfire's own button does it
	# (fit_strip), and a server's start has one that is everyone's.
	if not e.has("packed") and not e.has("on_back") and g.fire.get("douse") == null and (not e.has("vessel") or e.vessel != game.character.vessel) \
			and not e.has("beast") and (game.land == null or not game.land.everyones(e)):
		g.lift = line.add_button("take", "[take_the_vessel_into_the_bag]" if e.has("vessel") else "[take_the_chest_into_the]", _take_up.bind(e))
	return g


## How many times longer food keeps in chest `e` set down (under cover, in a cellar, in a
## cellar bin) than in a plain chest in the open (PlacedFires.keep_rate); 0 for none (a
## bag in the bag, a hive whose honey never spoils).
func _keeps_longer(e: Dictionary) -> float:
	if e.has("packed") or e.has("on_back") or e.has("vessel") or e.has("beast") or not e.has("cell"):
		return 0.0
	var rate: float = game.placed.keep_rate(e)
	return 1.0 / rate if rate > 0.0 else 0.0


## The slots of every chest shown.
func _chest_cells() -> Array:
	var out := []
	for g: Dictionary in chest_grids:
		out.append_array(g.cells)
	return out + pot.cells


## Lets the picked stack go (InventoryWindow).
func let_go() -> void:
	pass


## A tap on slot `i` of the bag (`chest` -1) or of chest `chest` (inventory_moves.gd).
func tap_slot(_i: int, _chest := -1) -> void:
	pass


## Opens the craft tab at station `e` (InventoryWindow).
func show_station(_e: Dictionary) -> void:
	pass
