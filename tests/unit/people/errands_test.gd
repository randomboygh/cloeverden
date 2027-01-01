extends "res://tests/unit/test_case.gd"
## What a team needs (Errands): things asked for, how much of them lies in the chests of its land, errands in words, who
## may take a line off, the list of a player alone, what becomes of it with the team, the save; and what the client takes
## of it (its lines, what a recipe lacks, the pins).

const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Errands := preload("res://src/shared/game/people/errands.gd")
const ClientErrands := preload("res://src/client/game/errands.gd")

const CELL := WorldData.CELL
const PLANK := "materials:planks"
const CORD := "materials:cord"

var _s: Session
var _chest := ""
var _told: Array = []


## What the client's module reads of Main.
class Game:
	extends RefCounted
	var net = self
	var hud = self
	var link = self
	var team = self
	var character = self
	var workshop = self
	var hidden := {}
	var view := {"id": 1}
	var join_url := "ws://errands.test"
	var player_name := "Anna"
	var toasts: Array = []
	var held := {}
	var near := {}
	var lead := false

	func my_id(_none: int) -> int:
		return 1

	func has_team() -> bool:
		return not view.is_empty()

	func leads() -> bool:
		return lead

	func toast(text: String) -> void:
		toasts.append(text)

	func count(id: String) -> int:
		return held.get(id, 0)

	func stock():
		return Near.new(near)


class Near:
	extends RefCounted
	var things: Dictionary

	func _init(of: Dictionary) -> void:
		things = of

	func count(id: String, _which := 0) -> int:
		return things.get(id, 0)


func run() -> void:
	for id: String in Items.IDS:
		if _chest == "" and Items.is_chest(id):
			_chest = id
	_test_land()
	_test_rights()
	_test_bed()
	_test_words()
	_test_drop()
	_test_bounds()
	_test_teams()
	_test_save()
	_test_events()
	_test_client()
	_test_lacks()


func _who(id: int, called: String) -> PlayerLink:
	var link := PlayerLink.new(_s)
	link.who.id = id
	link.who.player_name = called
	link.who.teleport(Vector3(10.5, 1.0, 10.5) * CELL)
	return link


func _world() -> void:
	var w := _flat(96)
	_s = Session.new(w, null, Clock.new(), Rules.new(), _placed(w))
	_told = []
	_s.errands.changed.connect(func(ids: Array) -> void: _told.append(ids))


func _claim(by: int, lo: Vector2i, hi: Vector2i) -> void:
	var id: int = _s.territory.add_claim(by, {"cell": Vector3i(lo.x, 1, lo.y)}, "Anna")
	var all := []
	for z in range(lo.y >> 1, (hi.y >> 1) + 1):
		for x in range(lo.x >> 1, (hi.x >> 1) + 1):
			all.append(Vector2i(x, z))
	_s.territory._assign(all, id)


func _put(cell: Vector3i, by: int, n: int) -> Dictionary:
	var e: Dictionary = _s.placed.put(_chest, cell, {"by": by})
	if n > 0:
		e.items.add(PLANK, n)
	return e


func _team() -> void:
	_s.teams.invite(1, "Anna", 2, 0.0)
	_s.teams.accept(2, "Boris", 1, 0.0)


func _step(links: Array) -> void:
	_s.errands.step(Errands.COUNT_EVERY + 0.1, links.map(func(l: PlayerLink): return l.who))


## Of what a team needs the chests of all its land count, a stranger's do not, nor what is put down since is missed; once
## all was there the line is done and stays so.
func _test_land() -> void:
	_world()
	var a := _who(1, "Anna")
	var b := _who(2, "Boris")
	_team()
	_claim(1, Vector2i(8, 8), Vector2i(23, 23))
	_claim(2, Vector2i(40, 8), Vector2i(47, 23))
	_claim(3, Vector2i(60, 8), Vector2i(67, 23))
	var chest := _put(Vector3i(12, 1, 12), 1, 10)
	_put(Vector3i(42, 1, 12), 2, 5)
	_put(Vector3i(62, 1, 12), 3, 30)
	_put(Vector3i(80, 1, 80), 1, 30)
	_check(a.requests.handle(Protocol.request(Protocol.ERRAND_ASK, 1, [[[PLANK, 40]]]))[1] == true, "a thing is asked for")
	var seen: Array = _s.errands.view(2)
	_check(seen.size() == 1 and seen[0].slice(1) == [PLANK, "", [[1, "Anna", 40]], 15, false], "the teammate sees it, counted on the land of both: %s" % [seen])
	_check(_s.errands.view(3).is_empty(), "a stranger sees nothing")
	_check(_told[-1].has(1) and _told[-1].has(2), "both are told")
	chest.items.remove(PLANK, 4)
	_told.clear()
	_step([b])
	_check(_s.errands.view(1)[0][4] == 11 and _told.size() == 1, "what is taken out is missed")
	_step([b])
	_check(_told.size() == 1, "with nothing new nobody is told")
	_s.errands.ask(b.who, [[PLANK, 5]])
	_check(_s.errands.view(1)[0][3] == [[1, "Anna", 40], [2, "Boris", 5]], "another's ask goes into the same line")
	_s.errands.ask(a.who, [[PLANK, 10]])
	_check(_s.errands.view(1)[0][3][0][2] == 10 and _s.errands.view(1)[0][4] == 11, "one's own number is said anew")
	chest.items.add(PLANK, 4)
	_step([a])
	_check(_s.errands.view(1)[0][5] == true, "all there, it is gathered")
	chest.items.remove(PLANK, 10)
	_step([a])
	_check(_s.errands.view(1)[0][5] == true and _s.errands.view(1)[0][4] == 15, "and stays so once they are used")
	_s.errands.ask(b.who, [[PLANK, 8]])
	_check(_s.errands.view(1).size() == 1 and _s.errands.view(1)[0][3] == [[2, "Boris", 8]] and not _s.errands.view(1)[0][5], "asked for again it is a new line in its place: %s" % [_s.errands.view(1)])


## The chests of a stranger's land are told to nobody by a number, nor those of a mate who lets nobody into them.
func _test_rights() -> void:
	_world()
	var a := _who(1, "Anna")
	_who(2, "Boris")
	_team()
	_claim(2, Vector2i(8, 8), Vector2i(23, 23))
	_put(Vector3i(12, 1, 12), 2, 9)
	_s.territory.set_rights(2, 0, 0)
	_s.errands.ask(a.who, [[PLANK, 20]])
	_check(_s.errands.view(1)[0][4] == 0, "what a mate keeps shut is not counted")
	_s.territory.set_rights(2, _s.territory.TEAM_DEFAULT, 0)
	_step([a])
	_check(_s.errands.view(1)[0][4] == 9, "opened to the team it is")


## With no land the chests one set down round one's bed count.
func _test_bed() -> void:
	_world()
	var a := _who(1, "Anna")
	_put(Vector3i(14, 1, 12), 1, 6)
	_put(Vector3i(18, 1, 12), 2, 7)
	_s.errands.ask(a.who, [[PLANK, 20]])
	_check(_s.errands.view(1)[0][4] == 0, "with no home nothing is counted")
	var bed := {}
	for id: String in Items.IDS:
		if bed.is_empty() and Items.get_item(id).get("bedding", 1.0) > 1.0:
			bed = _s.placed.put(id, Vector3i(16, 1, 16), {"by": 1})
	_step([a])
	_check(_s.errands.view(1)[0][4] == 6, "round the bed one's own chests are: %s" % [_s.errands.view(1)])


func _test_words() -> void:
	_world()
	var a := _who(1, "Anna")
	var b := _who(2, "Boris")
	_team()
	_check(_s.errands.say(a.who, "  Mend the bridge ") and _s.errands.view(2)[0].slice(1) == ["", "Mend the bridge", [[1, "Anna", 0]], 0, false], "an errand in words: %s" % [_s.errands.view(2)])
	_check(not _s.errands.say(b.who, "Mend the bridge") and not _s.errands.say(b.who, "   "), "not twice, and not an empty one")
	var id: int = _s.errands.view(1)[0][0]
	_check(_s.errands.tick(b.who, id, true) and _s.errands.view(1)[0][5] and not _s.errands.tick(a.who, id, true), "a mate ticks it")
	_check(_s.errands.tick(a.who, id, false) and not _s.errands.view(1)[0][5], "and the tick is taken back")
	_s.errands.ask(a.who, [[PLANK, 3]])
	_check(not _s.errands.tick(a.who, _s.errands.view(1)[1][0], true), "a thing is not ticked by hand")
	var c := _who(3, "Vera")
	_check(not _s.errands.tick(c.who, id, true) and not _s.errands.drop(c.who, id), "a stranger touches nothing of it")


## Who asked takes off what they asked, the lead the whole of it.
func _test_drop() -> void:
	_world()
	var a := _who(1, "Anna")
	var b := _who(2, "Boris")
	_team()
	_s.errands.ask(a.who, [[PLANK, 30]])
	_s.errands.say(a.who, "Feed the hens")
	_s.errands.ask(b.who, [[PLANK, 10]])
	var ids: Array = _s.errands.view(1).map(func(l: Array) -> int: return l[0])
	_check(_s.errands.leads(_s.errands.key_of(1), 1) and not _s.errands.leads(_s.errands.key_of(1), 2), "the first leads")
	_check(not _s.errands.drop(b.who, ids[1]), "another's errand stays")
	_check(_s.errands.drop(b.who, ids[0]) and _s.errands.view(1)[0][3] == [[1, "Anna", 30]], "of a line of two one takes one's own share")
	_check(not _s.errands.drop(b.who, ids[0]), "and no more")
	_s.errands.ask(b.who, [[PLANK, 10]])
	_check(_s.errands.drop(a.who, ids[0]) and _s.errands.view(1).size() == 1, "the lead takes the whole")
	_s.errands.drop(a.who, ids[1])
	_check(_s.errands.lists.is_empty(), "an empty list is not kept")


func _test_bounds() -> void:
	_world()
	var a := _who(1, "Anna")
	for bad: Variant in [[PLANK], [[PLANK]], [[PLANK, 0]], [[PLANK, -4]], [["core:none", 4]], [[4, 4]], [[PLANK, 4.0]], [null], []]:
		_check(not _s.errands.ask(a.who, bad) and _s.errands.lists.is_empty(), "no ask is %s" % [bad])
	var many := []
	for i in Errands.MOST_KINDS + 1:
		many.append([Items.IDS[i], 1])
	_check(not _s.errands.ask(a.who, many), "nor too many kinds at once")
	_s.errands.ask(a.who, [[PLANK, 1 << 40]])
	_check(_s.errands.view(1)[0][3][0][2] == Errands.MOST_ASKED, "the number has its bound")
	for i in Errands.MOST + 3:
		_s.errands.say(a.who, "Errand %d" % i)
	_check(_s.errands.view(1).size() == Errands.MOST, "so has the list")
	_s.errands.tick(a.who, _s.errands.view(1)[4][0], true)
	_check(_s.errands.say(a.who, "One more") and _s.errands.view(1).size() == Errands.MOST and _s.errands.view(1)[-1][2] == "One more", "a new line takes the place of one done")


## One's own list waits while one is in a team, and the lines of a team that is no more go back to who asked them.
func _test_teams() -> void:
	_world()
	var a := _who(1, "Anna")
	var b := _who(2, "Boris")
	_s.errands.say(a.who, "My own")
	_team()
	_check(_s.errands.view(1).is_empty(), "in a team the list is the team's")
	_s.errands.say(a.who, "Ours")
	_s.errands.ask(b.who, [[PLANK, 7]])
	_s.teams.leave(2)
	_check(_s.errands.view(1).any(func(l: Array) -> bool: return l[2] == "My own"), "after it one's own is back: %s" % [_s.errands.view(1)])
	if not _s.teams.teams.is_empty():
		_s.teams.leave(1)
	var mine: Array = _s.errands.view(1).map(func(l: Array) -> String: return l[2])
	_check(mine == ["My own", "Ours"], "with what one asked of the team: %s" % [mine])
	_check(_s.errands.view(2).size() == 1 and _s.errands.view(2)[0][1] == PLANK, "and the other has theirs")


func _test_save() -> void:
	_world()
	var a := _who(1, "Anna")
	_team()
	_s.errands.ask(a.who, [[PLANK, 7], [CORD, 2]])
	_s.errands.say(a.who, "Feed the hens")
	_s.errands.tick(a.who, _s.errands.view(1)[2][0], true)
	var was: Array = _s.errands.view(1)
	# As a world's file gives it: numbers of JSON.
	var saved: Variant = JSON.parse_string(JSON.stringify(_s.errands.to_saved()))
	_s.errands.from_saved(saved)
	_check(_s.errands.view(1) == was, "the save keeps the list: %s" % [_s.errands.view(1)])
	_s.errands.say(a.who, "Next")
	_check(_s.errands.view(1)[-1][0] > was[-1][0], "a new line's number is new")
	for bad: Variant in [null, 4, [], {"lists": 4}, {"lists": [4, [0, []], ["x", []], [1, [4, {}, {"id": 1}]]]},
			{"lists": [[-1, [{"id": 1, "item": "gone:thing", "text": "", "asks": [[1, "A", 3]], "done": false}]]]}]:
		_s.errands.from_saved(bad)
		_check(_s.errands.lists.is_empty(), "a broken save gives an empty one: %s" % [bad])


## The list is told on joining and when it changes, to those whose it is.
func _test_events() -> void:
	_world()
	var a := _who(1, "Anna")
	var b := _who(2, "Boris")
	a._errands = false
	b._errands = false
	_s.errands.say(a.who, "Mine")
	_check(a._errands and not b._errands, "alone only one's own")
	_team()
	a._errands = false
	b._errands = false
	_s.errands.say(b.who, "Ours")
	_check(a._errands and b._errands, "in a team both")


func _test_client() -> void:
	var g := Game.new()
	var c := ClientErrands.new(g)
	c.pins.assign([])
	var planks := [3, PLANK, "", [[2, "Boris", 30], [1, "Anna", 10]], 12, false]
	var hens := [4, "", "Feed the hens", [[2, "Boris", 0]], 0, false]
	c.take([planks, 4, [5], [6, "core:none", "", [[1, "A", 1]], 0, false], [7, PLANK, "", [], 0, false], [8, PLANK, "", [[1, "A", 0]], 0, false], hens])
	_check(c.lines.size() == 2 and c.lines[0].need == 40 and c.lines[0].have == 12 and ClientErrands.left(c.lines[0]) == 28, "what does not fit is left out: %s" % [c.lines])
	_check(g.toasts.is_empty(), "what was there on joining is no news")
	g.held = {PLANK: 9}
	_check(c.carried(c.lines[0]) == 9 and c.carried(c.lines[1]) == 0, "the bag's are counted apart")
	_check(c.may_drop(c.lines[0]) and not c.may_drop(c.lines[1]), "one takes off what one asked")
	g.lead = true
	_check(c.may_drop(c.lines[1]), "the lead any")
	c.take([planks, hens, [9, CORD, "", [[2, "Boris", 5]], 0, false], [10, "", "Mine", [[1, "Anna", 0]], 0, false]])
	_check(g.toasts.size() == 1, "a mate's new ask is told, one's own is not: %s" % [g.toasts])
	c.pin(3, true)
	c.pin(4, true)
	_check(c.is_pinned(3) and c.pinned().size() == 2, "two are pinned")
	var again := ClientErrands.new(g)
	again.take([planks])
	_check(again.pinned().size() == 1, "the pins are kept on the device, of a line gone none shows")
	planks[5] = true
	c.take([planks, hens])
	_check(g.toasts.size() == 2 and c.lines[0].done and ClientErrands.left(c.lines[0]) == 0, "gathered is told once: %s" % [g.toasts])
	c.take([planks, hens])
	_check(g.toasts.size() == 2, "and not again")
	c.pin(3, false)
	c.pin(4, false)
	_check(c.pinned().is_empty(), "unpinned")
	g.view = {}
	c.take([[20, "", "My own", [[1, "Anna", 0]], 0, false]])
	_check(g.toasts.size() == 2 and not c.team() and c.may_drop(c.lines[0]), "the list of one alone comes with no word")


## Of a recipe what the bag and the chests near are short of is asked, so much that with the bag it is enough.
func _test_lacks() -> void:
	var g := Game.new()
	var c := ClientErrands.new(g)
	var r := {"needs": {PLANK: 10, CORD: 2}}
	g.held = {PLANK: 3, CORD: 2}
	g.near = {PLANK: 5, CORD: 2}
	_check(c.lacks(r) == [[PLANK, 7]], "what is short: %s" % [c.lacks(r)])
	g.near = {PLANK: 10, CORD: 2}
	_check(c.lacks(r).is_empty(), "with all of it at hand nothing is asked")
