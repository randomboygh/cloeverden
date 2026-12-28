extends "res://tests/unit/test_case.gd"
## The journal of fights for the server's host (FightLog, decisions 243 and 244): who killed whom, with what, where and
## how many times in a row; which blows and shots met a player and which missed; what a save keeps of it; and how the tab
## «Бои» of the server's window shows it (FightsPage). Who may read it by command is in security_test.

const FightLog := preload("res://src/shared/game/people/fight_log.gd")
const FightsPage := preload("res://src/client/ui/server/fights_page.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const WeaponAim := preload("res://src/client/input/work/weapon_aim.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")

## The flat world of the tests: SIZE by SIZE cells, feet on FEET; the fights are at HERE, the others stand ASIDE.
const SIZE := 48
const FEET := 2
const HERE := Vector3i(20, FEET, 20)
const ASIDE := Vector3i(20, FEET, 40)
const SWORD := "tools:wooden_sword"
const BOW := "tools:wooden_bow"
const AXE := "tools:stone_axe"
const SHOVEL := "tools:steel_shovel"
const ICE_PICK := "tools:ice_pick"

var s: Session
var rules: Rules
var fight_log: FightLog
var a: PlayerLink
var b: PlayerLink
var c: PlayerLink
var _seq := 0


func run() -> void:
	_test_deaths()
	_test_row()
	_test_other_causes()
	_test_blows()
	_test_tools()
	_test_tool_lock()
	_test_shots()
	_test_duel()
	_test_limits()
	_test_saved()
	_test_page()
	_test_page_days()
	_test_page_people()


## A server's world with three players in it, none a newcomer.
func _begin() -> void:
	var w := WorldData.new(8, Vector2i(SIZE, SIZE))
	for z in SIZE:
		for x in SIZE:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	rules = Rules.new()
	rules.newcomer_minutes = 0
	s = Session.new(w, null, Clock.new(), rules, Placed.new())
	s.placed.read_footprints()
	fight_log = s.fight_log
	a = _player(1, "Аня")
	b = _player(2, "Боря")
	c = _player(3, "Вера")


func _player(id: int, called: String) -> PlayerLink:
	var link := PlayerLink.new(s)
	link.who.id = id
	link.who.player_name = called
	link.requests.paced = false
	_stand(link, ASIDE)
	return link


func _end() -> void:
	for link: PlayerLink in [a, b, c]:
		link.leave()
	s.close()


func _stand(link: PlayerLink, at: Vector3i) -> void:
	link.who.teleport((Vector3(at) + Vector3(0.5, 0.0, 0.5)) * WorldData.CELL)
	link.who.feet_cell = at


## The action button of `by`, `item` in the hand ("" bare), with `to` standing `off` cells ahead of them: whether the blow met.
func _strikes(by: PlayerLink, to: PlayerLink, item := "", off := 1) -> bool:
	for link: PlayerLink in [a, b, c]:
		_stand(link, ASIDE)
	_stand(by, HERE)
	_stand(to, HERE + Vector3i(off, 0, 0))
	by.who.facing = Vector2i(1, 0)
	by.who.hands = [item, ""]
	by.who.vitals.stamina = by.who.vitals.MAX
	_seq += 1
	return by.requests.handle(Protocol.request(Protocol.FRONT, _seq, [FEET + 4]))[1].get("hit", false)


## `by` kills `to` with weapon `item` and the dead comes back.
func _kills(by: PlayerLink, to: PlayerLink, item := "") -> void:
	to.who.vitals.health = 0.5
	_check(_strikes(by, to, item), "%s's blow meets %s" % [by.who.player_name, to.who.player_name])
	s.step_players(0.05)
	_check(to.who.is_dead(), "and takes the last of their health")
	to.who.revive(to.who.position)
	to.who.vitals.health = to.who.vitals.MAX


## Moves the journal's deaths `seconds` back in time.
func _earlier(seconds: int) -> void:
	for d: Dictionary in fight_log.deaths:
		d.at -= seconds
		d.from -= seconds


func _test_deaths() -> void:
	_begin()
	_kills(a, b, SWORD)
	_check(fight_log.deaths.size() == 1, "a death of a player's blow is in the journal")
	var d: Dictionary = fight_log.deaths[0]
	_check(d.by == 1 and d.who == "Аня" and d.to == 2 and d.whom == "Боря" and d.item == SWORD and d.cause == "" and d.n == 1
		and Vector2i(d.x, d.z) == Vector2i(HERE.x + 1, HERE.z) and d.land == "" and absi(d.at - FightLog.unix()) <= 5,
		"who, whom, with what, where and when: %s" % [d])
	_check(fight_log.counts[1].killed == 1 and fight_log.counts[1].hit == 1 and fight_log.counts[1].died == 0
		and fight_log.counts[2].died == 1 and fight_log.counts[2].killed == 0 and fight_log.counts[2].name == "Боря",
		"and in the numbers of both: %s" % [fight_log.counts])
	var id := s.territory.add_claim(3, {"cell": HERE}, "Вера")
	s.territory._assign([Territory.square_of(HERE), Territory.square_of(HERE + Vector3i(1, 0, 0))], id)
	rules.pvp = "all"
	_kills(a, b)
	d = fight_log.deaths[1]
	_check(d.item == "" and d.land == "Вера", "with a bare hand, on a third's land: %s" % [d])
	b.who.vitals.health = 0.0
	b.who.vitals.hurt_by = "hunger"
	s.step_players(0.05)
	_check(b.who.is_dead() and fight_log.deaths.size() == 2 and fight_log.counts[2].died == 2, "one death is written once, the next not of a player")
	_end()


## How many times in a row one killed another, and what begins the row anew.
func _test_row() -> void:
	_begin()
	for i in 3:
		_earlier(60)
		_kills(a, b, SWORD)
	_check(fight_log.deaths.map(func(d: Dictionary) -> int: return d.n) == [1, 2, 3], "the third time in a row is the third")
	var last: Dictionary = fight_log.deaths[-1]
	_check(absi(last.at - last.from - 120) <= 5, "in two minutes: %s" % [last])
	_kills(c, a)
	_kills(a, c)
	_kills(a, b)
	_check(fight_log.deaths[-1].n == 4, "deaths of others between do not break it")
	_kills(c, b)
	_kills(a, b)
	_check(fight_log.deaths[-1].n == 1, "killed by another meanwhile, it is a new row")
	_kills(b, a)
	_kills(a, b)
	_check(fight_log.deaths[-1].n == 1, "and so after a revenge")
	_earlier(FightLog.ROW_TIME + 60)
	_kills(a, b)
	_check(fight_log.deaths[-1].n == 1, "and a day later")
	_end()


## One who dies of something else in a fight died of the one who hit them last; out of a fight, of nobody.
func _test_other_causes() -> void:
	_begin()
	var falls := func(link: PlayerLink) -> int:
		var before := fight_log.deaths.size()
		link.who.vitals.health = 0.0
		link.who.vitals.hurt_by = "fall"
		s.step_players(0.05)
		link.who.revive(link.who.position)
		link.who.vitals.health = link.who.vitals.MAX
		return fight_log.deaths.size() - before
	_check(falls.call(b) == 0, "a fall alone is no business of the journal")
	_strikes(a, b, SWORD)
	_check(falls.call(b) == 1 and fight_log.deaths[-1].by == 1 and fight_log.deaths[-1].cause == "fall" and fight_log.deaths[-1].item == SWORD,
		"one who fell off a cliff in a fight died of who they fought")
	_check(falls.call(b) == 0, "but not the next time")
	var plays := func(seconds: float) -> void: s.fights.played[2] = s.fights.played.get(2, 0.0) + seconds
	_strikes(a, b, SWORD)
	plays.call(rules.fight_tag + 1.0)
	_check(falls.call(b) == 0, "nor after the fight is over")
	# Still fighting another: the old blow of the first is not what killed them.
	_strikes(a, b, SWORD)
	plays.call(rules.fight_tag - 5.0)
	_strikes(b, c, SWORD)
	plays.call(10.0)
	_check(s.fights.tag_left(2) > 0.0 and falls.call(b) == 0, "an old blow is not what they died of, though they fight on with another")
	_end()


## What counts as a blow at a player that missed: only out of a fight's reach by a little, with a weapon, at one whom
## they may hit.
func _test_blows() -> void:
	_begin()
	var missed := func(id: int) -> int: return fight_log.counts.get(id, {}).get("missed", 0)
	var far := ceili((s.fights.STRIKE_REACH + s.fights.RADIUS) / WorldData.CELL)
	_check(not _strikes(a, b, SWORD, far) and missed.call(1) == 0, "a sword swung out of a fight is no blow at anyone")
	_check(_strikes(a, b, SWORD) and fight_log.counts[1].hit == 1, "a blow that met")
	_check(not _strikes(a, b, SWORD, far) and missed.call(1) == 1, "in the fight one a step out of reach was missed")
	_check(not _strikes(a, b, SWORD, far + 4) and missed.call(1) == 1, "one farther off was not aimed at")
	_check(not _strikes(a, b, "", far) and missed.call(1) == 1, "a bare hand misses nobody: it works and gathers")
	s.teams.of[1] = 7
	s.teams.of[2] = 7
	_check(not _strikes(a, b, SWORD, far) and missed.call(1) == 1, "nor does one swing at one's team")
	s.teams.of.clear()
	var tap := func() -> void:
		_seq += 1
		a.requests.handle(Protocol.request(Protocol.DIG, _seq, [HERE + Vector3i(0, -1, 1), Vector3i(0, 1, 0)]))
	a.who.hands = [SWORD, ""]
	a.who.vitals.stamina = a.who.vitals.MAX
	tap.call()
	_check(missed.call(1) == 2, "a tap on the ground with a sword is a blow too")
	a.who.vitals.stamina = 0.0
	tap.call()
	_check(missed.call(1) == 2, "an arm too tired to swing misses nobody")
	_check(is_equal_approx(fight_log.hit_share(1), 1.0 / 3.0) and fight_log.hit_share(3) == -1.0, "the share that met: one of three; of none, none")
	_end()


## A working tool strikes a player only in a fight with them, as far as a sword and no faster than TOOL_BLOW, and a beast
## that attacks as far.
func _test_tools() -> void:
	_begin()
	var far := floori((s.fights.STRIKE_REACH + s.fights.RADIUS) / WorldData.CELL)
	_check(not _strikes(a, b, AXE) and s.fights.tag_left(2) == 0.0, "an axe hits nobody out of a fight")
	_check(_strikes(b, a, SWORD), "one is attacked")
	_check(_strikes(a, b, AXE, far), "and strikes back with the axe in the hand, as far as a sword reaches")
	_check(not _strikes(a, c, AXE), "but not a third who is in no fight")
	_check(_strikes(a, b, SHOVEL) and a.requests.last_reply[1].swing >= s.actions.TOOL_BLOW,
		"a shovel strikes no faster than TOOL_BLOW: %s" % [a.requests.last_reply])
	_check(_strikes(a, b, ICE_PICK), "an ice pick strikes the foe, not the ice")
	var ground: int = s.world.get_cell(HERE.x + 1, FEET - 1, HERE.z)
	var missed: int = fight_log.counts[1].missed
	_check(not _strikes(a, b, SHOVEL, far + 1) and fight_log.counts[1].missed == missed + 1
		and s.world.get_cell(HERE.x + 1, FEET - 1, HERE.z) == ground, "a foe a step out of reach is missed, no hole is dug")
	_kills(a, b, AXE)
	_check(fight_log.deaths[-1].item == AXE, "the journal names the tool")
	_end()


## A tool in the hand locks (WeaponAim.melee) only on a beast that attacks or a player in a fight, a sword on any.
func _test_tool_lock() -> void:
	var game := _AimGame.new()
	var aim := WeaponAim.new(game)
	var locks := func(item: String) -> bool:
		game.controls.item = item
		return aim.melee()
	_check(locks.call(SWORD) and not locks.call(AXE), "a deer at peace is a sword's, not an axe's")
	game.beast.state = "charge"
	_check(locks.call(AXE) and aim.melee_locked() and not aim.begin_blow(), "a beast that attacks is an axe's too, struck at once")
	_check(not locks.call(""), "the bare hand locks on nobody")
	game.beast.pos.z = -10.0
	game.others.people[2] = true
	_check(not locks.call(AXE), "a player beside is not aimed at")
	game.team.fight = 20
	_check(locks.call(AXE) and aim.target == {"person": 2}, "in a fight they are")


class _AimControls:
	var item := ""
	var touch := false

	func held() -> String:
		return item

	func step() -> Vector2i:
		return Vector2i(0, -1)


class _AimBeast:
	var id := 1
	var kind := "animals:deer"
	var gone := false
	var flying := false
	var lift := 0.0
	var state := "wander"
	var pos := Vector3(0.0, 0.0, -1.0)


class _AimOthers:
	var people := {}

	func position_of(_id: int) -> Vector3:
		return Vector3(0.0, 0.0, -1.0)

	func teammate(_id: int) -> bool:
		return false

	func safe(_id: int) -> bool:
		return false

	func figure_of(_id: int) -> Variant:
		return null


class _AimGame:
	var controls := _AimControls.new()
	var beast := _AimBeast.new()
	var others := _AimOthers.new()
	var team := {"fight": 0}
	var player := {"position": Vector3.ZERO, "facing": ""}
	var wildlife := self
	var animals := [beast]
	var aim_marks := self
	var hud = null
	var duel = null
	var creatures = null

	func by_id(_id: int) -> _AimBeast:
		return beast

	func outline(_sprite: Variant) -> void:
		pass


## A shot at a player: one that met them, one that flew by, one at nobody.
func _test_shots() -> void:
	_begin()
	var ammo: String = Tools.weapon(BOW).ammo
	a.who.inventory.add(ammo, 60)
	a.who.hands = [BOW, ""]
	# At the player twelve cells east of the bow, the way `way`.
	var shoot := func(way: Vector3) -> void:
		_stand(a, HERE)
		_stand(b, HERE + Vector3i(12, 0, 0))
		a.who.vitals.stamina = a.who.vitals.MAX
		b.who.vitals.health = b.who.vitals.MAX
		s.actions.shoot(a.who, a.who.position + way, 1.0)
	reseed("fight_log_test._test_shots")
	for i in 20:
		shoot.call(Vector3(6.0, 0.0, 0.0))
	var c1: Dictionary = fight_log.counts[1]
	_check(c1.hit > 0 and c1.hit + c1.missed == 20, "twenty shots at a player are twenty, met or missed: %d and %d" % [c1.hit, c1.missed])
	_check(fight_log._blows[2][2] == BOW, "with the bow")
	shoot.call(Vector3(0.0, 0.0, -6.0))
	_check(c1.hit + c1.missed == 20, "a shot the other way is at nobody")
	rules.pvp = "off"
	shoot.call(Vector3(6.0, 0.0, 0.0))
	_check(c1.hit + c1.missed == 20, "nor is one where nobody may be hit")
	_end()


## A duel is by consent and nobody dies of it: none of it is in the journal.
func _test_duel() -> void:
	_begin()
	_stand(a, HERE)
	_stand(b, HERE + Vector3i(1, 0, 0))
	var now := Time.get_ticks_msec() / 1000.0
	_check(s.duels.ask(a.who, b.who, now) and s.duels.answer(b.who, a.who, 1, true, now), "two agree to a duel")
	s.duels.duels[1].start = now - 1.0
	_check(_strikes(a, b, SWORD) and fight_log.counts.is_empty(), "a blow of the duel is not counted")
	s.fights.tags[1] = 30.0
	_strikes(a, b, SWORD, ceili((s.fights.STRIKE_REACH + s.fights.RADIUS) / WorldData.CELL))
	_check(fight_log.counts.is_empty(), "nor one that missed: %s" % [fight_log.counts])
	s.duels.give_up(b.who, s.players)
	_end()


## The journal does not grow without end, and keeps the players seen last.
func _test_limits() -> void:
	_begin()
	for i in FightLog.KEPT + 3:
		s.fights.hit.emit(a.who, b.who, 1.0, "")
		fight_log.fell(b.who, 1000 + i)
	_check(fight_log.deaths.size() == FightLog.KEPT and fight_log.deaths[0].at == 1003, "the last deaths are kept")
	_check(fight_log.deaths_of(0, 5).map(func(d: Dictionary) -> int: return d.at - 1000) == range(FightLog.KEPT + 2, FightLog.KEPT - 3, -1)
		and fight_log.deaths_of(2).size() == FightLog.KEPT and fight_log.deaths_of(3).is_empty(), "read from the newest, of one player too")
	fight_log.counts[2].seen -= 100
	for i in FightLog.PLAYERS - 1:
		fight_log.note(100 + i, "P%d" % i, "time", 1.0)
	_check(fight_log.counts.size() == FightLog.PLAYERS and not fight_log.counts.has(2) and fight_log.counts.has(1), "of the players the one seen longest ago goes")
	fight_log.note(0, "", "time", 1.0)
	_check(not fight_log.counts.has(0), "number 0 is nobody's and is not counted")
	_end()


## The parts of a server's world the journal is kept in: through JSON and back, and what does not fit is left out.
func _test_saved() -> void:
	_begin()
	_kills(a, b, SWORD)
	_kills(a, b)
	fight_log.note(1, "Аня", "steps", 3)
	fight_log.note(1, "Аня", "work", 0.25)
	fight_log.note(1, "Аня", "time", 50.0)
	_check(is_equal_approx(fight_log.work_share(1), 0.005) and fight_log.work_share(3) == 0.0, "the share of the server's time")
	var saved: Dictionary = JSON.parse_string(JSON.stringify({"kills": fight_log.deaths_to_list(), "fighters": fight_log.counts_to_dict()}))
	_check(saved.kills.size() == 2 and saved.fighters.has("1") and Session.SERVER_PARTS.has("kills") and Session.SERVER_PARTS.has("fighters"),
		"a server's world keeps both parts; single player leaves them in the file")
	var back := Session.new(s.world, null, Clock.new(), rules, Placed.new())
	back.from_saved(saved, Vector3(HERE), true)
	_check(back.fight_log.deaths == fight_log.deaths and back.fight_log.counts == fight_log.counts and back.fight_log.deaths[0].at is int,
		"and reads them as they were: %s, %s" % [back.fight_log.deaths, back.fight_log.counts])
	var junk := saved.duplicate()
	junk.kills = [5, {"at": 1}, saved.kills[0]]
	junk.fighters = {"x": {}, "2": 5, "7": {"name": "Гоша"}}
	back.from_saved(junk, Vector3(HERE), true)
	_check(back.fight_log.deaths.size() == 1 and back.fight_log.counts.keys() == [7] and back.fight_log.counts[7].killed == 0
		and back.fight_log.hit_share(7) == -1.0, "what does not fit is left out")
	back.from_saved({}, Vector3(HERE), true)
	_check(back.fight_log.deaths.is_empty() and back.fight_log.counts.is_empty(), "a world of before the journal has an empty one")
	back.close()
	_end()


## Every text a player reads in `node`, in the game's language.
static func _texts(node: Node) -> Array:
	return node.find_children("*", "Label", true, false).map(func(l: Label) -> String: return Lang.t(l.text)) \
		+ node.find_children("*", "Button", true, false).map(func(l: Button) -> String: return Lang.t(l.text))


## The tab «Бои»: the deaths.
func _test_page() -> void:
	_begin()
	var page := FightsPage.new()
	page.show_log(fight_log, [])
	var said := _texts(page)
	_check(said.has(Lang.t("[fights_no_players]")) and said.has(Lang.t("[nobody_killed_anybody]")), "with nothing in the journal it says so: %s" % [said])
	var row: Node = page._deaths.get_child(1)
	page.show_log(fight_log, [])
	_check(page._deaths.get_child(1) == row, "what did not change is not made anew")
	for i in 3:
		_earlier(180)
		_kills(a, b, SWORD)
	s.fights.hit.emit(c.who, a.who, 1.0, "")
	a.who.death = {"cause": "water"}
	fight_log.fell(a.who, FightLog.unix())
	a.who.death = {}
	page.show_log(fight_log, [1, 2])
	said = _texts(page)
	var place := "X\u00a0%d,\u00a0Y\u00a0%d" % [HERE.x + 1, HERE.z]
	_check(said.has(Lang.f("[in_a_row_in_min]", [3, 6])), "the third time in a row and in how long: %s" % [said])
	_check(said.any(func(t: String) -> bool: return t.contains(Lang.t(Items.title(SWORD))) and t.ends_with(place)), "with what and where")
	_check(said.any(func(t: String) -> bool: return t.begins_with(Lang.t("[bare_hands]")) and t.contains(Lang.t("[died_of_water]"))), "one who drowned in a fight")
	_check(page._deaths.get_children().filter(func(n: Node) -> bool: return n is VBoxContainer).size() == 4, "every death a row")
	page._pick(3)
	said = _texts(page)
	_check(said.has(Lang.f("[who_killed_whom_of]", ["Вера"])) and not said.any(func(t: String) -> bool: return t.contains(Lang.t(Items.title(SWORD)))),
		"a player picked, only their deaths are left: %s" % [said])
	page._pick(3)
	_check(_texts(page).has(Lang.t("[who_killed_whom]")), "picked again, everyone's")
	for i in FightsPage.DEATHS:
		s.fights.hit.emit(a.who, b.who, 1.0, "")
		fight_log.fell(b.who, FightLog.unix())
	page.show_log(fight_log, [1])
	var rows := func() -> int: return page._deaths.get_children().filter(func(n: Node) -> bool: return n is VBoxContainer).size()
	_check(rows.call() == FightsPage.DEATHS and _texts(page).has(Lang.t("[show_more]")), "a long journal shows its newest")
	page._deaths.get_child(-1).pressed.emit()
	_check(rows.call() == FightsPage.DEATHS + 4 and not _texts(page).has(Lang.t("[show_more]")), "and the rest by a tap")
	page.free()
	_end()


## The tab «Бои»: the days over the deaths go by the calendar, not by hours, and one word stands over all it tells of.
func _test_page_days() -> void:
	var word := FightsPage._day_word
	_check(word.call(100, 100) == Lang.t("[ago_today]") and word.call(99, 100) == Lang.t("[ago_yesterday]")
		and word.call(97, 100) == Lang.f("[ago_days]", [3]), "the last minute before midnight is yesterday")
	var kept := FightLog.new()
	for days: int in [9, 8, 1, 0]:
		kept.deaths.append({"at": FightLog.unix() - days * 86400, "by": 1, "who": "Аня", "to": 2, "whom": "Боря", "item": "", "cause": "",
			"x": 0, "z": 0, "land": "", "n": 1, "from": 0})
	var page := FightsPage.new()
	page.show_log(kept, [])
	var said := _texts(page._deaths)
	var heads := ["[ago_today]", "[ago_yesterday]", "[ago_last_week]"].map(func(key: String) -> int:
		return said.count(Lang.t(key).left(1).to_upper() + Lang.t(key).substr(1)))
	_check(heads == [1, 1, 1], "today, yesterday and one «last week» over two days of it: %s" % [said])
	page.free()


## The tab «Бои»: the table of the players, those here first; a number out of the ordinary has a sign, all of them in
## words come by a tap.
func _test_page_people() -> void:
	var kept := FightLog.new()
	for r: Array in [[1, "Аня", 2, 5, 5], [2, "Боря", 9, 3, 6], [3, "Вера", 0, 0, 0]]:
		kept.note(r[0], r[1], "killed", r[2])
		kept.note(r[0], r[1], "hit", r[3])
		kept.note(r[0], r[1], "missed", r[4])
		kept.note(r[0], r[1], "time", 7200.0)
	var page := FightsPage.new()
	var names := func() -> Array:
		return page._players.get_children().filter(func(n: Node) -> bool: return n is Button and n.get_child_count() > 0).map(
			func(n: Node) -> String: return n.get_child(0).get_child(0).text)
	var marked := func() -> int: return page._players.find_children("*", "TextureRect", true, false).size()
	page.show_log(kept, [3])
	_check(names.call() == ["Вера", "Боря", "Аня"], "the one in the world first, then who killed most: %s" % [names.call()])
	_check(_texts(page._players).has("50%") and _texts(page._players).has("–"), "the share of blows that met, a dash for who struck nobody")
	var plain: int = marked.call()
	kept.note(1, "Аня", "steps", 2 * int(FightsPage.ODD_AN_HOUR))
	page.show_log(kept, [3])
	_check(marked.call() == plain + 1, "so many steps refused an hour: a sign by the name")
	_check(not _texts(page).any(func(t: String) -> bool: return t == Lang.t("[fights_note]")), "the numbers in words are not shown")
	var b1: Button = page._players.get_children().filter(func(n: Node) -> bool: return n is Button)[2]
	b1.pressed.emit()
	var said := _texts(page._players)
	_check(said.has(Lang.f("[fights_all_steps]", [20])) and said.has(Lang.f("[fights_all_aim]", [5, 10, "50%"])) and said.has(Lang.t("[fights_note]")),
		"till a tap on the row: %s" % [said])
	for i in FightsPage.PLAYERS:
		kept.note(10 + i, "P%d" % i, "time", 1.0)
	page.show_log(kept, [3])
	_check(names.call().size() == FightsPage.PLAYERS, "many players: the first of them")
	page._players.get_children().filter(func(n: Node) -> bool: return n is Button)[-1].pressed.emit()
	_check(names.call().size() == FightsPage.PLAYERS + 3, "and the rest by a tap")
	page.free()
