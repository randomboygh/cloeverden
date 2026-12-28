extends "res://tests/unit/test_case.gd"
## Teams and territory (plan/design/territory-pvp.md): who is in a team, how one joins,
## leaves and is put out, what the save keeps, and the requests of two players on one
## server.

const Teams := preload("res://src/shared/game/people/teams.gd")
const PlayerLink := preload("res://src/server/player_link.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const CharacterScript := preload("res://src/shared/game/player/character.gd")
const Fights := preload("res://src/shared/game/people/fights.gd")
const Land := preload("res://src/client/game/land.gd")
const Plans := preload("res://src/shared/game/plans/plans.gd")


func run() -> void:
	_test_teams()
	_test_team_requests()
	_test_land()
	_test_land_requests()
	_test_rights()
	_test_claim_things()
	_test_things_on_a_border()
	_test_rights_on_server()
	_test_colors()
	_test_pvp()
	_test_respawn()
	_test_sack_kept()
	_test_decay()
	_test_home()
	_test_home_moved()
	_test_home_for_a_moment()
	_test_claim_limit()
	_test_claim_requests()
	_test_client_land()


func _test_teams() -> void:
	var t := Teams.new()
	var told: Array = []
	t.changed.connect(func(ids: Array) -> void: told.append(ids))
	_check(t.team_of(1) == 0 and t.together(1, 1) and not t.together(1, 2), "nobody is in a team at first; a player is with themselves")
	_check(not t.invite(1, "Аня", 1, 0.0), "one does not invite oneself")
	_check(t.invite(1, "Аня", 2, 0.0) and not t.invite(1, "Аня", 2, 1.0), "an invitation is made once while it waits")
	_check(t.invites_of(2, 1.0) == [[1, "Аня"]], "the invited sees who asked")
	_check(not t.accept(3, "Вова", 1, 1.0), "one not invited cannot accept")
	_check(t.accept(2, "Боря", 1, 2.0) and t.together(1, 2) and t.team_of(1) != 0, "accepting makes a team of the two")
	var team := t.team_of(1)
	_check(t.view(2).lead == 1 and t.view(2).name == "Team Аня" and t.view(2).members == [[1, "Аня"], [2, "Боря"]],
		"the one who invited leads it, and it is named after them")
	_check(told.size() == 1 and told[0].has(1) and told[0].has(2), "both are told")
	_check(t.invite(2, "Боря", 3, 3.0) and t.accept(3, "Вова", 2, 3.5) and t.team_of(3) == team,
		"a member invites into the same team")
	_check(not t.invite(1, "Аня", 3, 4.0), "one in a team is not invited")
	_check(t.invite(1, "Аня", 4, 0.0) and t.invites_of(4, Teams.INVITE_TIME + 1.0).is_empty()
		and not t.accept(4, "Гена", 1, Teams.INVITE_TIME + 1.0), "an invitation left waiting too long is gone")
	_check(not t.kick(2, 3) and t.kick(1, 3) and t.team_of(3) == 0, "only the lead puts a member out")
	_check(not t.rename(2, "Forest") and t.rename(1, "  Лесные  ") and t.view(2).name == "Лесные", "only the lead names the team")
	t.set_near_only(2, true)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var back := Teams.new()
	back.from_dict(saved)
	_check(back.view(1) == t.view(1) and back.together(1, 2) and back.next_team == t.next_team and back.near_only.has(2),
		"the save keeps the teams through JSON")
	_check(t.leave(1) and t.team_of(2) == 0 and t.team_of(1) == 0 and t.teams.is_empty(),
		"a team left with one member is gone")
	_check(t.invite(5, "Дима", 6, 10.0) and t.accept(6, "Ева", 5, 10.0) and t.invite(5, "Дима", 7, 10.0)
		and t.accept(7, "Жора", 5, 10.0) and t.leave(5) and t.view(6).lead == 6 and t.view(7).members.size() == 2,
		"when the lead leaves, the member longest there leads")
	_check(t.invite(6, "Ева", 8, 11.0) and t.decline(8, 6, 11.0) and not t.accept(8, "Зоя", 6, 11.0), "an invitation turned down is gone")
	_check(told[-1].has(6) and told[-1].has(8), "and both are told, the one who turned it down too: %s" % [told[-1]])
	_check(not t.invite(6, "Ева", 8, 11.0 + Teams.DECLINE_WAIT - 1.0) and t.invite(6, "Ева", 8, 11.0 + Teams.DECLINE_WAIT),
		"who turned it down is asked again only DECLINE_WAIT seconds later")
	t.gone(6, 1000.0)
	var kept := Teams.new()
	kept.from_dict(JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(t.away(6, 7200.0 + 1000.0) == 7200 and t.away(7, 1000.0) == -1 and kept.away(6, 1060.0) == 60,
		"the time one left the world is kept (the save too), for «был 2 ч назад»")


## Three players on one server: each is told everyone in the world (ROSTER); one invites the one far away, who
## turns it down and is not asked again at once, and the other near them, who accepts; both are
## told their team (the one asking first sees the invitation wait), each sees the other marked in PEOPLE; a
## line to the team is said only by one in a team.
func _test_team_requests() -> void:
	var w := WorldData.new(8, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var links: Array = []
	for i in 3:
		var link := PlayerLink.new(s)
		link.who.id = i + 1
		link.who.player_name = ["Аня", "Боря", "Вова"][i]
		link.who.teleport(Vector3(4.0 + i, 1.0, 4.0) if i < 2 else Vector3(200.0, 1.0, 200.0))
		links.append(link)
	var a: PlayerLink = links[0]
	var b: PlayerLink = links[1]
	var c: PlayerLink = links[2]
	var first: Array = []
	for l in links:
		first.append(_decoded(l.flush()))
	_check(first[0].has([Protocol.ROSTER, [[[2, "Боря", false, true, 0, 0, 0], [3, "Вова", false, true, 0, 0, 0]]]]),
		"each is told everyone else in the world, however far: %s" % [first[0]])
	var said: Array = []
	a.requests.team_chatted.connect(func(text: String) -> void: said.append(text))
	_check(_ask(a, 1, Protocol.TEAM_CHAT, ["привет"]) == null and said.is_empty(), "one in no team says nothing to a team")
	_check(_ask(c, 1, Protocol.TEAM_NEAR_ONLY, [true]) == true and s.teams.near_only.has(3), "one takes invitations only from those near")
	var to_c: Array = _decoded(c.flush()).filter(func(e: Array) -> bool: return e[0] == Protocol.INVITES)
	_check(not to_c.is_empty() and to_c.back()[1][2] == true, "and is told so: %s" % [to_c])
	_check(_decoded(a.flush()).has([Protocol.ROSTER, [[[2, "Боря", false, true, 0, 0, 0], [3, "Вова", false, false, 0, 0, 0]]]]),
		"the others' list says one far may not be invited")
	_check(_ask(a, 2, Protocol.TEAM_INVITE, [3]) == false and s.teams.invites_of(3, 0.0).is_empty(), "and one far does not invite them")
	_check(_ask(c, 2, Protocol.TEAM_NEAR_ONLY, [false]) == true and _ask(a, 3, Protocol.TEAM_INVITE, [3]) == true,
		"taking them from anyone again, a player far away is invited (the tab's list)")
	_check(_ask(c, 3, Protocol.TEAM_DECLINE, [1]) == true and _ask(a, 4, Protocol.TEAM_INVITE, [3]) == false,
		"who turned it down is not asked again at once")
	_check(_ask(a, 5, Protocol.TEAM_INVITE, [2]) == true, "a player near is invited")
	var out := _decoded(b.flush())
	_check(out.has([Protocol.INVITES, [[[1, "Аня"]], [], false]]), "the invited is told who asks: %s" % [out])
	var sent: Array = _decoded(a.flush()).filter(func(e: Array) -> bool: return e[0] == Protocol.INVITES)
	_check(not sent.is_empty() and sent.back()[1][1].size() == 1 and sent.back()[1][1][0][0] == 2,
		"the one who asks is told the invitation waits: %s" % [sent])
	_check(_ask(b, 1, Protocol.TEAM_ACCEPT, [1]) == true and s.teams.together(1, 2), "and accepts")
	var to_a := _decoded(a.flush())
	var team: Array = to_a.filter(func(e: Array) -> bool: return e[0] == Protocol.TEAM)
	_check(to_a.has([Protocol.ROSTER, [[[2, "Боря", true, true, 0, 0, 0], [3, "Вова", false, true, 0, 0, 0]]]]), "the list says who is in a team now: %s" % [to_a])
	_check(team.size() == 1 and team[0][1][0].members == [[1, "Аня", -1, 0, 0, 0], [2, "Боря", -1, 0, 0, 0]], "the lead is told the team")
	var people: Array = to_a.filter(func(e: Array) -> bool: return e[0] == Protocol.PERSON)
	_check(not people.is_empty() and people.back()[1].any(func(p: Array) -> bool: return p[0] == 2 and p[3] == true),
		"and sees the other marked as one of theirs")
	var mates: Array = to_a.filter(func(e: Array) -> bool: return e[0] == Protocol.MATES)
	_check(not mates.is_empty() and mates.back()[1][0] == [[2, "Боря", Vector2i(floori(5.0 / WorldData.CELL), floori(4.0 / WorldData.CELL))]],
		"and where the other is, for the map: %s" % [mates])
	b.who.teleport(Vector3(900.0, 1.0, -700.0))
	mates = _decoded(a.flush()).filter(func(e: Array) -> bool: return e[0] == Protocol.MATES)
	_check(mates.size() == 1 and mates[0][1][0][0][2] == Vector2i(floori(900.0 / WorldData.CELL), floori(-700.0 / WorldData.CELL)),
		"however far they go: %s" % [mates])
	_check(_decoded(a.flush()).all(func(e: Array) -> bool: return e[0] != Protocol.MATES), "and only when they move")
	_check(_ask(a, 6, Protocol.TEAM_CHAT, ["привет"]) == true and said == ["привет"], "a member says a line to the team")
	b.who.sacks.append(Vector3(10.0, 1.0, 12.0))
	s.territory.played[2] = 3.7
	s.territory.skilled[2] = 5
	var told := _decoded(a.flush())
	mates = told.filter(func(e: Array) -> bool: return e[0] == Protocol.MATES)
	_check(mates.size() == 1 and mates[0][1][1] == [[2, "Боря", Vector2i(floori(10.0 / WorldData.CELL), floori(12.0 / WorldData.CELL))]],
		"the team sees the sack of a teammate's death on the map: %s" % [mates])
	_check(told.has([Protocol.ROSTER, [[[2, "Боря", true, true, 3, 5, 0], [3, "Вова", false, true, 0, 0, 0]]]]),
		"the list tells a little of what each did: %s" % [told])
	team = _decoded(a.flush()).filter(func(e: Array) -> bool: return e[0] == Protocol.TEAM)
	_check(team.size() == 1 and team[0][1][0].members[1] == [2, "Боря", -1, 3, 5, 0], "and so does the team's: %s" % [team])
	_test_team_marks(s, a, b, c)
	_test_map_share(s, a, b, c)
	_check(_ask(b, 3, Protocol.TEAM_KICK, [1]) == false and _ask(a, 11, Protocol.TEAM_KICK, [2]) == true
		and s.teams.team_of(2) == 0, "the lead puts the other out")
	told = _decoded(a.flush())
	mates = told.filter(func(e: Array) -> bool: return e[0] == Protocol.MATES)
	_check(mates.size() == 1 and mates[0][1] == [[], []], "and sees no one of theirs on the map: %s" % [mates])
	_check(told.has([Protocol.TEAM_MARKS, [[]]]), "nor the other's markers: %s" % [told])
	for l in links:
		l.leave()


## The team's marks (queue 2ж item 5) between Аня (`a`) and Боря (`b`) of one team, Вова (`c`) of
## none: a call «Сюда» told to the team near the spot or the caller, not again at once; markers
## shown to the team cleaned and kept in the save. Asks with Аня's seq 7, Боря's 2, Вова's 4.
func _test_team_marks(s, a, b, c) -> void:
	_check(_ask(c, 4, Protocol.CALL_HERE, [Vector2i(8, 8)]) == false, "one in no team calls no one")
	b.who.teleport(Vector3(60.0, 1.0, 4.0))
	a.flush()
	b.flush()
	_check(_ask(a, 7, Protocol.CALL_HERE, [Vector2i(8, 8)]) == true, "a member calls the team to a spot")
	var to_a: Array = _decoded(a.flush()).filter(func(e: Array) -> bool: return e[0] == Protocol.CALLED)
	var to_b: Array = _decoded(b.flush()).filter(func(e: Array) -> bool: return e[0] == Protocol.CALLED)
	_check(to_a == [[Protocol.CALLED, [1, "Аня", Vector2i(8, 8), Teams.CALL_TIME]]], "the caller sees their call: %s" % [to_a])
	_check(to_b == to_a, "and so does a teammate within its reach: %s" % [to_b])
	_check(_decoded(c.flush()).all(func(e: Array) -> bool: return e[0] != Protocol.CALLED), "but not one of another team")
	_check(not s.teams.call_here(1, Vector2i(8, 8), s.teams._called[1] + 0.5), "not again at once")
	b.who.teleport(Vector3(900.0, 1.0, -700.0))
	# (Just over the gap: `called + CALL_GAP - called` can round a hair under it at some clock times.)
	_check(s.teams.call_here(1, Vector2i(8, 8), s.teams._called[1] + Teams.CALL_GAP + 0.01), "again a moment later")
	_check(_decoded(b.flush()).all(func(e: Array) -> bool: return e[0] != Protocol.CALLED),
		"a teammate far from the spot and the caller is not told")
	b.who.teleport(Vector3(16.0, 1.0, 4.0))
	_check(_ask(b, 2, Protocol.MARKS_SHARE, [[[10, 12, 2, "cave", "Грот"], ["bad"], [1, 2, 99, "Bad Icon!", "я".repeat(50)]]]) == true,
		"a member shows the team markers")
	var marks: Array = _decoded(a.flush()).filter(func(e: Array) -> bool: return e[0] == Protocol.TEAM_MARKS)
	_check(marks == [[Protocol.TEAM_MARKS, [[[2, "Боря", 10, 12, 2, "cave", "Грот"],
		[2, "Боря", 1, 2, Teams.MARK_COLORS - 1, "", "я".repeat(Teams.MARK_NAME_MAX)]]]]],
		"the teammates see them, the bad ones left out and the odd ones cleaned: %s" % [marks])
	_check(s.teams.shared_for(2).is_empty(), "the owner is not told their own")
	var kept := Teams.new()
	kept.from_dict(JSON.parse_string(JSON.stringify(s.teams.to_dict())))
	_check(kept.shared_for(1) == s.teams.shared_for(1) and kept.shared_for(1).size() == 2, "the save keeps them")


## The explored map passed to a teammate near (backlog 2к item 7) between Аня (`a`) and Боря (`b`) of one team,
## Вова (`c`) of none: passed on to the teammate only, as it came; not to one far, not too big, within the budget.
## Asks with Аня's seq 8–10, Вова's 5.
func _test_map_share(s, a, b, c) -> void:
	a.who.teleport(Vector3(10.0, 1.0, 4.0))
	b.who.teleport(Vector3(10.0 + Teams.MAP_REACH - 1.0, 1.0, 4.0))
	c.who.teleport(Vector3(11.0, 1.0, 4.0))
	for l in [a, b, c]:
		l.flush()
	var data := PackedByteArray([1, 2, 3])
	_check(_ask(c, 5, Protocol.MAP_PIECE, [1, Vector2i.ZERO, data]) == false, "one of no team passes no map")
	_check(_ask(a, 8, Protocol.MAP_PIECE, [2, Vector2i(1, -1), data]) == true, "a member passes a teammate near a piece of the map")
	var to_b: Array = _decoded(b.flush()).filter(func(e: Array) -> bool: return e[0] == Protocol.MAP_PIECE)
	_check(to_b == [[Protocol.MAP_PIECE, [1, Vector2i(1, -1), data]]], "the teammate gets it as it came: %s" % [to_b])
	_check(_decoded(a.flush()).all(func(e: Array) -> bool: return e[0] != Protocol.MAP_PIECE)
		and _decoded(c.flush()).all(func(e: Array) -> bool: return e[0] != Protocol.MAP_PIECE), "and nobody else")
	b.who.teleport(Vector3(10.0 + Teams.MAP_REACH + 1.0, 1.0, 4.0))
	_check(_ask(a, 9, Protocol.MAP_PIECE, [2, Vector2i.ZERO, data]) == false, "not to a teammate farther than MAP_REACH")
	b.who.teleport(Vector3(12.0, 1.0, 4.0))
	var big := PackedByteArray()
	big.resize(Teams.MAP_PIECE_MOST + 1)
	_check(_ask(a, 10, Protocol.MAP_PIECE, [2, Vector2i.ZERO, big]) == false, "nor a piece too big")
	var piece := PackedByteArray()
	piece.resize(16 << 10)
	var passed := 0
	while passed < 100 and s.teams.pass_map(2, 1, Vector2i.ZERO, piece, 1e6):
		passed += 1
	_check(passed == Teams.MAP_BURST / piece.size(), "a burst of the budget passes at once: %d" % passed)
	_check(s.teams.pass_map(2, 1, Vector2i.ZERO, piece, 1e6 + float(piece.size()) / Teams.MAP_RATE),
		"then as fast as it fills")
	for l in [a, b, c]:
		l.flush()


## The squares of a claim: painted next to its own within the radius, not on another's,
## no more than the budget (a team's: the biggest and half of the others), cleared only
## where the rest stays joined; the centre taken away takes the claim; the save keeps it.
func _test_land() -> void:
	var t := Territory.new()
	t.rules = Rules.of({"territory_start": 4, "territory_per_level": 2, "territory_radius": 2, "territory_levels": 8})
	t.teams = Teams.new()
	var a := _Who.new(1)
	var b := _Who.new(2)
	_check(t.budget(1) == 4 and t.used(1) == 0, "a player starts with the squares of the rules")
	var post := t.add_claim(1, {"cell": Vector3i(10, 5, 10)}, "Аня")
	_check(t.squares.get(Vector2i(5, 5)) == post and t.used(1) == 1, "a post claims its own square")
	_check(t.claim_at(Vector3i(11, 13, 11)).id == post and t.claim_at(Vector3i(11, 14, 11)).is_empty(),
		"within the claim's levels of the centre only")
	_check(not t.paint(a, Vector2i(7, 5), true), "a square not touching the claim is not painted")
	_check(t.paint(a, Vector2i(6, 5), true) and t.paint(a, Vector2i(7, 5), true), "squares touching it are")
	_check(not t.paint(a, Vector2i(8, 5), true), "not farther than the radius")
	_check(not t.paint(b, Vector2i(5, 6), true), "nor by one of no team with the claim")
	_check(t.paint(a, Vector2i(5, 6), true) and t.used(1) == 4, "up to the budget")
	_check(not t.paint(a, Vector2i(4, 5), true) and a.nags.size() == 1, "and not over it, with a word")
	_check(not t.paint(a, Vector2i(6, 5), false), "a square that joins others to the centre is not cleared")
	_check(not t.paint(a, Vector2i(5, 5), false), "nor the centre's")
	_check(t.paint(a, Vector2i(7, 5), false) and t.used(1) == 3, "an end one is")
	_check(not t.can_claim(b, Vector3i(12, 5, 10)) and b.nags.size() == 1, "nobody else sets a post in the land")
	t.skilled[2] = 3
	_check(t.budget(2) == 10, "the levels of the skills add squares")
	t.teams.invite(1, "Аня", 2, 0.0)
	t.teams.accept(2, "Боря", 1, 0.0)
	_check(t.budget(1) == 12 and t.budget(2) == 12, "a team holds the biggest budget and half of the other")
	_check(t.paint(b, Vector2i(4, 5), true) and t.used(2) == 4, "a member paints the team's land")
	var other := t.add_claim(2, {"cell": Vector3i(30, 5, 30)}, "Боря")
	_check(t.used(1) == 5 and t.used(2) == 5, "the squares of every member's claims count for the team")
	t.teams.leave(2)
	_check(t.used(1) == 4 and t.used(2) == 1, "and only one's own once out of it")
	t.thing_gone(Vector3i(30, 5, 30))
	_check(not t.claims.has(other) and t.used(2) == 0, "a claim gone is no longer counted")
	t.teams.invite(1, "Аня", 2, 0.0)
	t.teams.accept(2, "Боря", 1, 0.0)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var back := Territory.new()
	back.from_dict(saved)
	_check(back.squares == t.squares and back.claims[post].count == 4 and back.skilled[2] == 3
		and back.next_claim == t.next_claim, "the save keeps the claims through JSON")
	var told: Array = []
	t.squares_changed.connect(func(list: Array) -> void: told.append_array(list))
	t.thing_gone(Vector3i(10, 5, 10))
	_check(t.claims.is_empty() and t.squares.is_empty() and told.size() == 4, "the post taken away takes its squares")
	back.teams = t.teams
	var copy := Territory.new()
	copy.take_claims(back.claims_view())
	copy.take_squares(back.squares_view(), true)
	_check(copy.squares == back.squares and copy.claims[post].count == 4 and copy.claims[post].name == "Team Аня",
		"a client's copy takes what the server tells, named by the team")
	_check(back.clear_painted() == 3 and back.squares.size() == 1 and back.squares.get(Vector2i(5, 5)) == post
		and back.claims[post].count == 1 and back.used(1) == 1, "the test page's clearing leaves each post its own square")


## A boundary post set down from the bag on a server makes a claim; its owner is told
## the land and paints a square by LAND_PAINT, another player is not let to.
func _test_land_requests() -> void:
	var w := WorldData.new(8, Vector2i(32, 32))
	for z in 32:
		for x in 32:
			w.set_cell(x, 0, z, Mat.STONE)
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var a := PlayerLink.new(s)
	a.who.id = 1
	a.who.player_name = "Аня"
	a.who.teleport(Vector3(8.5, 1.0, 8.5) * WorldData.CELL)
	var b := PlayerLink.new(s)
	b.who.id = 2
	b.who.player_name = "Боря"
	b.who.teleport(Vector3(20.5, 1.0, 20.5) * WorldData.CELL)
	a.flush()
	b.flush()
	var post := Items.with_prop("post")
	_check(post != "" and Items.get_item(post).claims, "a boundary post claims land")
	a.who.inventory.add(post, 1)
	_check(s.placed.put_from_bag(a.who, post, -1, 40) and s.territory.claims.size() == 1,
		"a post set down makes a claim")
	var claim: Dictionary = s.territory.claims.values()[0]
	var out := _decoded(a.flush())
	_check(out.any(func(e: Array) -> bool: return e[0] == Protocol.CLAIMS and e[1][0].size() == 1)
		and out.any(func(e: Array) -> bool: return e[0] == Protocol.LAND and e[1] == [1, 64, 1, 3, 72.0, [[claim.id, 72.0, []]]]),
		"its owner is told the claim, the counts and how long it is guarded: %s" % [out])
	var next: Vector2i = claim.sq + Vector2i(1, 0)
	_check(_ask(b, 1, Protocol.LAND_PAINT, [next, true]) == false, "another does not paint it")
	_check(_ask(a, 1, Protocol.LAND_PAINT, [next, true]) == true and s.territory.squares.get(next) == claim.id,
		"the owner does")
	out = _decoded(b.flush())
	_check(out.any(func(e: Array) -> bool: return e[0] == Protocol.SQUARES and e[1][0].has([next, claim.id])),
		"and everyone is told the square")
	# A game of one's own: the player joins before the save is read (Props.place), so
	# the land read later is told them too, or their post is nobody's on the screen.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(s.territory.to_dict()))
	var s2 := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var c := PlayerLink.new(s2)
	c.who.id = 1
	c.flush()
	s2.territory.from_dict(saved)
	out = _decoded(c.flush())
	var told_claims := out.any(func(e: Array) -> bool: return e[0] == Protocol.CLAIMS and e[1][0].size() == 1 and e[1][0][0][2] == 1)
	var told_squares := out.any(func(e: Array) -> bool: return e[0] == Protocol.SQUARES and e[1][0].has([next, claim.id]))
	var told_land := out.any(func(e: Array) -> bool: return e[0] == Protocol.LAND and e[1] == [2, 64, 1, 3, 72.0, [[claim.id, 72.0, []]]])
	_check(told_claims and told_squares and told_land,
		"the land read from the save is told a player who joined before: %s" % [out])
	c.leave()
	_check(s.placed.take_up(a.who, s.placed.things[0]) and s.territory.claims.is_empty(), "the post taken up takes the claim")
	a.leave()
	b.leave()


## What others may do in one's land: by default the team everything, the others only
## walk; the owner sets it for each; the save and a client's copy keep it.
func _test_rights() -> void:
	var t := Territory.new()
	t.rules = Rules.new()
	t.teams = Teams.new()
	var claim := {"id": 1, "by": 1, "name": "Аня"}
	_check(t.allowed({}, 2, "build") and t.allowed(claim, 1, "build"), "out of every claim and in one's own all is allowed")
	_check(t.allowed(claim, 2, "walk") and not t.allowed(claim, 2, "build") and not t.allowed(claim, 2, "harvest"),
		"by default the others only walk")
	t.teams.invite(1, "Аня", 2, 0.0)
	t.teams.accept(2, "Боря", 1, 0.0)
	_check(t.allowed(claim, 2, "build") and t.allowed(claim, 2, "chests") and not t.allowed(claim, 3, "chests"),
		"the team may do everything")
	var harvest := 1 << Territory.ACTIONS.find("harvest")
	_check(t.set_rights(1, Territory.TEAM_DEFAULT & ~(1 << Territory.ACTIONS.find("chests")), 1 | harvest)
		and not t.set_rights(1, Territory.TEAM_DEFAULT & ~(1 << Territory.ACTIONS.find("chests")), 1 | harvest),
		"the owner sets the rights, once for the same")
	_check(t.allowed(claim, 3, "harvest") and not t.allowed(claim, 3, "build") and not t.allowed(claim, 2, "chests"),
		"and they hold for the others and the team")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var back := Territory.new()
	back.from_dict(saved)
	_check(back.rights == t.rights, "the save keeps the rights through JSON")
	t.claims[1] = {"id": 1, "center": Vector3i(0, 0, 0), "sq": Vector2i.ZERO, "by": 1, "name": "Аня", "count": 0}
	var copy := Territory.new()
	copy.take_claims(t.claims_view())
	_check(copy.rights_of(1) == t.rights_of(1), "a client's copy is told them")


## In another's claim a station (a workbench) serves only those with the right to its chests (the
## owner's pick, 2026-12-03 audit GAME-114), and the sleep button or a bed or a seat
## does not carry a body in when its doors are shut to it (GAME-102).
func _test_claim_things() -> void:
	var w := _flat(32)
	var placed := _placed(w)
	var t := Territory.new()
	t.rules = Rules.new()
	t.teams = Teams.new()
	placed.territory = t
	var fire: Dictionary = placed.put("tools:workbench", Vector3i(10, 1, 10))
	var bed: Dictionary = placed.put("tools:grass_mat", Vector3i(12, 1, 10))
	var at := Placed.center(fire)
	var owner := _Who.new(1)
	var guest := _Who.new(2)
	guest.position = Vector3(12.5, 1.0, 13.5) * WorldData.CELL
	_check(placed.stations_near(at, 1.0, guest).has("tools:workbench") and placed.reaches(guest, guest.position, bed, placed.lying_spot(bed)),
		"out of every claim anyone works at a bench and lies down on a bed")
	t.add_claim(1, {"cell": Vector3i(10, 1, 10)}, "Аня")
	t.add_claim(1, {"cell": Vector3i(12, 1, 10)}, "Аня")
	_check(placed.stations_near(at, 1.0, owner).has("tools:workbench") and not placed.stations_near(at, 1.0, guest).has("tools:workbench")
		and placed.stations_near(at, 1.0).has("tools:workbench"), "in a claim the bench serves its owner, not a stranger")
	_check(placed.reaches(owner, guest.position, bed, placed.lying_spot(bed))
		and not placed.reaches(guest, guest.position, bed, placed.lying_spot(bed))
		and placed.nearest_bed(guest.position, 8.0, guest).is_empty() and placed.nearest_bed(guest.position, 8.0, owner) == bed,
		"nor is a stranger put on a bed there")
	t.set_rights(1, Territory.TEAM_DEFAULT, Territory.OTHERS_DEFAULT | 1 << Territory.ACTIONS.find("chests") | 1 << Territory.ACTIONS.find("doors"))
	_check(placed.stations_near(at, 1.0, guest).has("tools:workbench") and placed.reaches(guest, guest.position, bed, placed.lying_spot(bed)),
		"with the rights given they are")


## Whose a thing is that stands on a border (Territory.cell_of, Placed.stands_on): the land's where it stands and
## not where its north-west corner lies; one across two claims stays with whoever set it down, so painting the
## squares under the edge of a neighbour's chest does not open it. A claim goes only with its post.
func _test_things_on_a_border() -> void:
	var w := _flat(40)
	var placed := _placed(w)
	# The one the test plays, 1, holds the cells from x 16 on.
	var t = _held(1, Vector2i(16, 0), Vector2i(31, 31))
	placed.territory = t
	var owner := _Neighbour.new(1)
	var other := _Neighbour.new(2)
	var door: Dictionary = placed.put("tools:door_2x2", Vector3i(15, 1, 8), {"turn": 1, "by": 1})
	_check(placed.stands_on(door) == ([Vector3i(16, 1, 8), Vector3i(16, 1, 9), Vector3i(15, 1, 8)] as Array[Vector3i]),
		"a door in the west wall stands on the cells of the wall, its corner beside them: %s" % [placed.stands_on(door)])
	_check(placed.lets(owner, door, "doors") and not placed.lets(other, door, "doors") and other.said.size() == 1
		and not placed.lets(other, door, "doors", true) and other.said.size() == 1,
		"it is its owner's to open, another is told so, once and not when only asked")
	_check(placed.swing(owner, door) and door.open and placed.stands_on(door).size() == 3 and not placed.lets(other, door, "build"),
		"open, it stands where it stood")
	# The other paints the free land beside: a chest across the border stays whose it was.
	var chest: Dictionary = placed.put("tools:chest", Vector3i(15, 1, 12), {"by": 1})
	_check(placed.may_open(owner, chest) and not placed.may_open(other, chest), "a chest across the border is not a stranger's")
	var theirs: int = t.add_claim(2, {"cell": Vector3i(14, 1, 12)}, "Боря")
	t._assign([Vector2i(7, 4)], theirs)
	_check(t.claim_at(chest.cell).by == 2 and placed.may_open(owner, chest) and not placed.may_open(other, chest)
		and placed.chests_near(Placed.center(chest), 1.0, other).is_empty() and placed.chests_near(Placed.center(chest), 1.0, owner).size() == 1,
		"nor when they paint the land under its corner")
	_check(t.claim_at(door.cell).by == 2 and not placed.lets(other, door, "doors", true), "nor is the door")
	var old: Dictionary = placed.put("tools:chest", Vector3i(15, 1, 13 + 4))
	t._assign([Vector2i(7, 8), Vector2i(7, 9)], theirs)
	_check(placed.lets(other, old, "chests", true) and not placed.lets(owner, old, "chests", true),
		"one nobody is known to have set down goes by its first cell in a claim, never shut to both")
	_check(t.cell_of([Vector3i(2, 1, 2), Vector3i(3, 1, 2)], 1) == Vector3i(2, 1, 2), "out of every claim it is anyone's")
	# A ghost thing of the blueprint is its land's the same way.
	var actions := WorldActions.new(w, {"season": 1, "day": 0}, Rules.new())
	actions.territory = t
	var plans := Plans.new()
	for who in [owner, other]:
		who.position = Vector3(14.5, 1.0, 22.5) * WorldData.CELL
		who.placed = placed
	var ghost := plans.add_thing("tools:door_2x2", Vector3i(15, 1, 24), 1, placed.volume_of("tools:door_2x2", Vector3i(15, 1, 24), 1))
	_check(not plans.erase_thing(actions, other, Vector3i(16, 1, 24)) and plans.clear(actions, other) == 0
		and not plans.move_thing(actions, other, Vector3i(16, 1, 24), Vector3i(12, 1, 24), 1) and is_same(plans.things[0], ghost),
		"a stranger does not take a ghost door off the wall on the border")
	_check(plans.erase_thing(actions, owner, Vector3i(16, 1, 24)) and plans.things.is_empty(), "its owner does")
	# A long rug may have its corner where the post has its own: taken up, it leaves the claim.
	var post: Dictionary = placed.put("tools:boundary_post", Vector3i(16, 1, 0), {"by": 1})
	var rug: Dictionary = placed.put("tools:rug_runner", Vector3i(16, 1, 0), {"turn": 1, "by": 1})
	placed.removed.connect(t.thing_removed)
	_check(post.cell == t.claims[1].center and rug.cell == post.cell, "a rug beside the post shares its corner")
	placed.take_away(rug)
	_check(t.claims.has(1) and t.claim_at(Vector3i(20, 1, 20)).by == 1, "the rug taken up, the land is still claimed")
	placed.take_away(post)
	_check(not t.claims.has(1) and t.claim_at(Vector3i(20, 1, 20)).is_empty(), "the post taken up, it is not")


## A claim nobody of its team stands in decays after the rules' hours: the others may
## do more, its farther squares go, and at last it is gone; one of the team coming back
## gives it its protection again.
func _test_decay() -> void:
	var t := Territory.new()
	t.rules = Rules.of({"territory_start": 100, "territory_radius": 6, "territory_abandon_hours": 1.0,
		"territory_decay_hours": 1.0})
	t.teams = Teams.new()
	var a := _Who.new(1)
	var id := t.add_claim(1, {"cell": Vector3i(10, 5, 10)}, "Аня")
	for x in range(6, 12):
		t.paint(a, Vector2i(x, 5), true)
	_check(t.claims[id].count == 7, "a claim reaching six squares out")
	a.position = Vector3(200.5, 5.0, 200.5) * WorldData.CELL
	t.step(0.0, [a], 3599.0)
	var claim: Dictionary = t.claims[id]
	_check(claim.weak == 0 and claim.count == 7, "not before the hours of the rules")
	t.step(0.0, [a], 2.0)
	_check(claim.weak == 1 and t.allowed(claim, 2, "chests") and not t.allowed(claim, 2, "build"),
		"then the others may walk and open")
	_check(claim.count == 5 and not t.squares.has(Vector2i(10, 5)) and t.squares.has(Vector2i(9, 5)),
		"and the farther third of its reach is let go")
	var copy := Territory.new()
	copy.take_claims(t.claims_view())
	_check(copy.claims[id].weak == 1 and copy.allowed(copy.claims[id], 2, "chests"), "a client's copy is told")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var back := Territory.new()
	back.from_dict(saved)
	_check(back.time == t.time and back.claims[id].weak == 1 and back.claims[id].seen == 0.0,
		"the save keeps the time and the neglect through JSON")
	a.position = Vector3(10.5, 5.0, 10.5) * WorldData.CELL
	t.step(0.0, [a], 1.0)
	_check(claim.weak == 0 and not t.allowed(claim, 2, "chests") and a.nags.size() == 1,
		"one of the team coming back protects it again, with a word")
	a.position = Vector3(200.5, 5.0, 200.5) * WorldData.CELL
	t.step(0.0, [a], 3601.0)
	t.step(0.0, [a], 3600.0)
	_check(claim.weak == 2 and t.allowed(claim, 2, "build") and not t.allowed(claim, 2, "hit_players")
		and claim.count == 2, "a stage more: the others may break, the claim keeps half its reach")
	t.step(0.0, [a], 3600.0)
	_check(t.claims.is_empty() and t.squares.is_empty(), "at last it is nobody's land")
	var r := Territory.new()
	r.rules = Rules.of({"territory_abandon_hours": 1.0, "territory_decay_hours": 1.0, "territory_decay": "rights"})
	id = r.add_claim(1, {"cell": Vector3i(10, 5, 10)}, "Аня")
	r.paint(a, Vector2i(6, 5), true)
	r.step(0.0, [a], 3601.0)
	_check(r.claims[id].weak == 1 and r.claims[id].count == 2, "by «rights» it keeps its squares")
	var g := Territory.new()
	g.rules = Rules.of({"territory_abandon_hours": 1.0, "territory_decay_hours": 1.0, "territory_decay": "radius"})
	id = g.add_claim(1, {"cell": Vector3i(10, 5, 10)}, "Аня")
	g.paint(a, Vector2i(6, 5), true)
	g.step(0.0, [a], 3601.0)
	_check(g.claims[id].weak == 0 and g.claims[id].count == 1, "by «radius» it only shrinks")


## A player's home (decision 245), the claim with the last bed they set down: guarded as any land at first, a day of the
## world's running longer for each game day they lived, up to the rules' most, while their other land is as before.
func _test_home() -> void:
	var t := Territory.new()
	t.rules = Rules.new()
	t.teams = Teams.new()
	var placed := _placed(_flat(64))
	var a := _Who.new(1)
	a.position = Vector3(60.5, 1.0, 60.5) * WorldData.CELL
	var house := t.add_claim(1, {"cell": Vector3i(10, 1, 10)}, "Аня")
	var field := t.add_claim(1, {"cell": Vector3i(20, 1, 20)}, "Аня")
	t.step(0.0, [a], 1.0, placed)
	_check(t.claims[house].get("homes", []).is_empty() and t.guarded_for(t.claims[house]) == 72.0 * 3600.0,
		"with no bed in it a claim is nobody's home")
	placed.put("tools:tent", Vector3i(20, 1, 20), {"by": 1})
	placed.put("tools:wooden_bed", Vector3i(10, 1, 10), {"by": 1})
	placed.put("tools:hide_tent", Vector3i(21, 1, 20), {"by": 1})
	placed.put("tools:grass_mat", Vector3i(40, 1, 40), {"by": 1})
	placed.put("tools:grass_mat", Vector3i(20, 1, 21), {"by": 2})
	t.step(0.0, [a], 1.0, placed)
	_check(t.claims[house].homes == [1] and t.claims[field].get("homes", []).is_empty(),
		"a bed makes it one: not a tent, nor a stranger's bed, and a later one in the woods takes no home away")
	_check(t.home_hours(1) == 72.0 and t.guarded_for(t.claims[house]) == 72.0 * 3600.0, "a newcomer's stands as long as any land")
	var hours := []
	for days: float in [0.9, 1.0, 5.4, 10.9, 11.0, 100.0]:
		t.played[1] = days
		hours.append(t.home_hours(1))
	_check(hours == [72.0, 96.0, 192.0, 312.0, 336.0, 336.0], "a day more for each whole day lived, up to 14: %s" % [hours])
	t.played[1] = 5.4
	_check(t.view_for(1) == [2, 64, 2, 3, 192.0, [[house, 192.0, [1]], [field, 72.0, []]]], "its owner is told so: %s" % [t.view_for(1)])
	_check(t.view_for(2) == [0, 64, 0, 3, 72.0, []], "and nobody else is: %s" % [t.view_for(2)])
	for h in 72 + 24 * 3:
		t.step(0.0, [a], 3600.0, placed)
	_check(t.claims.keys() == [house] and t.claims[house].stage == 0, "the land with no bed is nobody's in 6 days, the home as it was")
	var back := Territory.new()
	back.rules = t.rules
	back.teams = t.teams
	back.from_dict(JSON.parse_string(JSON.stringify(t.to_dict())))
	back.step(0.0, [a], 1.0, placed)
	_check(back.claims[house].stage == 0 and back.claims[house].homes == [1], "nor does it weaken as the world is read from its save")
	for h in 48:
		t.step(0.0, [a], 3600.0, placed)
	_check(t.claims[house].stage == 1, "left for its 8 days, the home weakens as any land")
	t.rules = Rules.of({"territory_home_days": 0})
	_check(t.home_hours(1) == 72.0, "by the rules' 0 a home is as any land")
	t.rules = Rules.of({"territory_abandon_hours": 480.0})
	_check(t.home_hours(1) == 480.0, "and never less than it, whatever the rules")
	_check(Rules.of(JSON.parse_string(JSON.stringify(Rules.of({"territory_home_days": 30, "territory_claims": -5}).to_dict()))).to_dict()
		== Rules.of({"territory_home_days": 30, "territory_claims": 0}).to_dict(), "the rules go through JSON, less than none is none")


## The home follows the player's last bed; the claim it left keeps what was left of its guard, and does not fall apart
## at once. A team's land may be home to several of them, for as long as the best of them gives it.
func _test_home_moved() -> void:
	var t := Territory.new()
	t.rules = Rules.new()
	t.teams = Teams.new()
	var placed := _placed(_flat(64))
	var a := _Who.new(1)
	a.position = Vector3(60.5, 1.0, 60.5) * WorldData.CELL
	var old := t.add_claim(1, {"cell": Vector3i(10, 1, 10)}, "Аня")
	placed.put("tools:wooden_bed", Vector3i(10, 1, 10), {"by": 1})
	t.played[1] = 20.0
	t.step(0.0, [a], 1.0, placed)
	for h in 24 * 10:
		t.step(0.0, [a], 3600.0, placed)
	_check(t.claims[old].stage == 0 and t.claims[old].homes == [1], "ten days away the home stands")
	placed.put("tools:grass_mat", Vector3i(30, 1, 30), {"by": 1})
	var new := t.add_claim(1, {"cell": Vector3i(30, 1, 30)}, "Аня")
	t.step(0.0, [a], 1.0, placed)
	_check(t.claims[new].homes == [1] and t.claims[old].homes.is_empty() and t.claims[old].stage == 0,
		"a newer bed on other land of theirs makes that their home, and the old one stands")
	var left: float = t.guarded_for(t.claims[old]) - (t.time - t.claims[old].seen)
	_check(left > 71.0 * 3600.0 and left <= 72.0 * 3600.0, "for three days more, as any land just left: %.1f h" % (left / 3600.0))
	placed.put("tools:grass_mat", Vector3i(11, 1, 10), {"by": 1})
	t.step(0.0, [a], 1.0, placed)
	for h in 24 * 13:
		t.step(0.0, [a], 3600.0, placed)
	_check(t.claims.keys() == [old] and t.claims[old].homes == [1], "moved back, it is guarded long again, and the other is nobody's")
	a.position = Vector3(10.5, 1.0, 10.5) * WorldData.CELL
	t.step(0.0, [a], 1.0, placed)
	a.position = Vector3(60.5, 1.0, 60.5) * WorldData.CELL
	for h in 12 * 27:
		t.step(0.0, [a], 3600.0, placed)
	placed = _placed(_flat(64))
	t.step(0.0, [a], 1.0, placed)
	left = t.guarded_for(t.claims[old]) - (t.time - t.claims[old].seen)
	_check(t.claims[old].homes.is_empty() and t.claims[old].stage == 0 and left > 11.0 * 3600.0 and left < 13.0 * 3600.0,
		"with no bed left it keeps the half a day it had: %.1f h" % (left / 3600.0))
	# The team.
	t.teams.invite(1, "Аня", 2, 0.0)
	t.teams.accept(2, "Боря", 1, 0.0)
	t.played = {1: 1.0, 2: 6.0}
	placed.put("tools:wooden_bed", Vector3i(10, 1, 10), {"by": 1})
	placed.put("tools:grass_mat", Vector3i(11, 1, 10), {"by": 2})
	t.step(0.0, [a], 1.0, placed)
	_check(t.claims[old].homes == [1, 2] and t.guarded_for(t.claims[old]) == 9.0 * 86400.0,
		"both live in the team's land, guarded as the one who lived longer gives it: %s" % [t.claims[old].homes])
	_check(t.view_for(2)[5] == [[old, 216.0, [1, 2]]] and t.view_for(2)[2] == 0, "the teammate is told of it, and it is none of their own claims")
	t.teams.leave(2)
	t.step(0.0, [a], 1.0, placed)
	_check(t.claims[old].homes == [1] and t.view_for(2)[5].is_empty(), "out of the team, one's bed in it is no home")


## A bed taken up and set down where it stood makes the land with the one before it a home for a moment: that is no visit
## to it, and it falls apart as any land left alone.
func _test_home_for_a_moment() -> void:
	var t := Territory.new()
	t.rules = Rules.new()
	t.teams = Teams.new()
	var a := _Who.new(1)
	a.position = Vector3(30.5, 1.0, 30.5) * WorldData.CELL
	var far := t.add_claim(1, {"cell": Vector3i(10, 1, 10)}, "Аня")
	var home := t.add_claim(1, {"cell": Vector3i(30, 1, 30)}, "Аня")
	t.played[1] = 20.0
	var both := _placed(_flat(64))
	both.put("tools:wooden_bed", Vector3i(10, 1, 10), {"by": 1})
	both.put("tools:grass_mat", Vector3i(30, 1, 30), {"by": 1})
	var one := _placed(_flat(64))
	one.put("tools:wooden_bed", Vector3i(10, 1, 10), {"by": 1})
	t.step(0.0, [a], 1.0, both)
	for h in 70:
		t.step(0.0, [a], 3600.0, both)
	t.step(0.0, [a], 1.0, one)
	_check(t.claims[far].homes == [1] and t.claims[home].homes.is_empty(), "the bed taken up, the one before it is where they live")
	t.step(0.0, [a], 1.0, both)
	_check(t.claims[home].homes == [1] and t.claims[far].homes.is_empty(), "set down again, it is the home as before")
	for h in 3:
		t.step(0.0, [a], 3600.0, both)
	_check(t.claims[home].stage == 0 and t.claims[far].stage == 1, "the land nobody came to for three days weakens all the same")


## How many claims a player may hold (decision 245): three at first and one more for each ten levels of their skills,
## each player their own; those over it in an old world stay, and the rules may lift it.
func _test_claim_limit() -> void:
	var t := Territory.new()
	t.rules = Rules.of({"territory_start": 1000})
	t.teams = Teams.new()
	var a := _Who.new(1)
	var b := _Who.new(2)
	for i in 3:
		_check(t.can_claim(a, Vector3i(10 * i, 1, 10)), "a newcomer sets post %d" % (i + 1))
		t.add_claim(1, {"cell": Vector3i(10 * i, 1, 10)}, "Аня")
	_check(not t.can_claim(a, Vector3i(40, 1, 10)) and Lang.t(a.nags[-1]) == "Boundary posts: 3 of 3 already. Every 10 skill levels give one more",
		"not a fourth: %s" % [Lang.t(a.nags[-1]) if not a.nags.is_empty() else ""])
	t.paint(a, Vector2i(1, 5), true)
	_check(t.squares.has(Vector2i(1, 5)) and not t.can_claim(a, Vector3i(2, 1, 10)), "nor on land of theirs already painted")
	_check(t.can_claim(b, Vector3i(40, 1, 10)), "another player has their own three")
	t.teams.invite(1, "Аня", 2, 0.0)
	t.teams.accept(2, "Боря", 1, 0.0)
	_check(not t.can_claim(a, Vector3i(40, 1, 10)) and t.can_claim(b, Vector3i(40, 1, 10)) and t.claims_of(2) == 0, "a team shares none of them")
	t.skilled[1] = 9
	_check(t.most_claims(1) == 3 and not t.can_claim(a, Vector3i(40, 1, 10)), "nine levels give nothing yet")
	t.skilled[1] = 20
	_check(t.most_claims(1) == 5 and t.can_claim(a, Vector3i(40, 1, 10)), "twenty give two more")
	t.skilled[1] = 0
	t.thing_gone(Vector3i(0, 1, 10))
	_check(t.can_claim(a, Vector3i(40, 1, 10)), "a post taken up makes room for another")
	# An old world with more of them.
	for i in 5:
		t.add_claim(1, {"cell": Vector3i(10 * i, 1, 30)}, "Аня")
	var back := Territory.new()
	back.rules = t.rules
	back.from_dict(JSON.parse_string(JSON.stringify(t.to_dict())))
	a.position = Vector3(500.5, 1.0, 500.5) * WorldData.CELL
	back.step(0.0, [a], 3600.0)
	_check(back.claims_of(1) == 7 and back.claims.values().all(func(c: Dictionary) -> bool: return c.stage == 0)
		and not back.can_claim(a, Vector3i(40, 1, 10)), "those over the limit in an old world stay, but no more are set")
	back.rules = Rules.of({"territory_start": 1000, "territory_claims": 0})
	_check(back.most_claims(1) == 0 and back.can_claim(a, Vector3i(40, 1, 10)), "0 is no limit at all")
	back.rules = Rules.of({"territory_start": 1000, "territory_claims": 2, "territory_claim_levels": 0})
	back.skilled[1] = 90
	a.nags.clear()
	_check(back.most_claims(1) == 2 and not back.can_claim(a, Vector3i(40, 1, 10)) and Lang.t(a.nags[0]) == "Boundary posts: 7 of 2 already",
		"and with no levels for more the word promises none: %s" % [a.nags.map(Lang.t)])


## On a server: a newcomer's fourth post stays in the bag, whichever way it is asked to be set down; a bed on their land
## makes it their home in the next second, and they alone are told how long it is guarded.
func _test_claim_requests() -> void:
	var s := Session.new(_flat(48), null, Clock.new(), Rules.new(), Placed.new())
	var a := PlayerLink.new(s)
	a.who.id = 1
	a.who.player_name = "Аня"
	var b := PlayerLink.new(s)
	b.who.id = 2
	b.who.player_name = "Боря"
	b.who.teleport(Vector3(40.5, 1.0, 40.5) * WorldData.CELL)
	var post := Items.with_prop("post")
	a.who.inventory.add(post, 4)
	var set_down := func(seq: int, id: String, cell: Vector3i) -> bool:
		a.who.teleport((Vector3(cell) + Vector3(-1.5, 0.0, 0.5)) * WorldData.CELL)
		return _ask(a, seq, Protocol.PROP_PUT_AT, [id, cell, 0, true]) == true
	for i in 3:
		_check(set_down.call(i + 1, post, Vector3i(8 + 8 * i, 1, 8)), "a newcomer sets post %d down" % (i + 1))
	_check(not set_down.call(4, post, Vector3i(32, 1, 8)) and _ask(a, 5, Protocol.PROP_PUT, [post, -1, 40]) != true
		and s.placed.put_ghost(a.who, {"item": post, "cell": Vector3i(32, 1, 8), "turn": 0}) == 0
		and s.territory.claims.size() == 3 and s.placed.things.size() == 3 and a.who.inventory.count(post) == 1,
		"a fourth goes down by none of the ways, and is still in the bag: %d set, %d left" % [s.territory.claims.size(), a.who.inventory.count(post)])
	a.who.inventory.add("tools:grass_mat", 1)
	s.territory.played[1] = 5.0
	var first: int = s.territory.claims.keys()[0]
	_check(_ask(a, 6, Protocol.LAND_PAINT, [s.territory.claims[first].sq + Vector2i(1, 0), true]) == true
		and set_down.call(7, "tools:grass_mat", Vector3i(9, 1, 8)), "a mat goes down on the land of the first post")
	s.step_things(1.0)
	var land_of := func(link: PlayerLink) -> Array:
		link._land_sent = -1.0
		link._land = []
		return _decoded(link.flush()).filter(func(e: Array) -> bool: return e[0] == Protocol.LAND)[0][1]
	var told: Array = land_of.call(a)
	_check(told.slice(0, 5) == [4, 64, 3, 3, 192.0] and told[5][0] == [first, 192.0, [1]]
		and told[5].slice(1).all(func(e: Array) -> bool: return e[1] == 72.0 and e[2].is_empty()),
		"the land it lies on is their home, eight days of the server's running, the rest as any: %s" % [told])
	_check(land_of.call(b) == [0, 64, 0, 3, 72.0, []], "a stranger is told nothing of it: %s" % [land_of.call(b)])
	a.leave()
	b.leave()


## On a server, in another's land: digging, cutting grass, taking up a thing, opening a
## chest and walking in are kept from one not allowed, and let when the owner allows.
func _test_rights_on_server() -> void:
	var w := WorldData.new(8, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var a := PlayerLink.new(s)
	a.who.id = 1
	a.who.player_name = "Аня"
	a.who.teleport(Vector3(10.5, 2.0, 10.5) * WorldData.CELL)
	var b := PlayerLink.new(s)
	b.who.id = 2
	b.who.player_name = "Боря"
	b.who.teleport(Vector3(30.5, 2.0, 30.5) * WorldData.CELL)
	var id := s.territory.add_claim(1, {"cell": Vector3i(10, 2, 10)}, "Аня")
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			s.territory._assign([Vector2i(5 + dx, 5 + dz)], id)
	var chest: Dictionary = s.placed.put("tools:chest", Vector3i(12, 2, 12))
	_check(not _step_back(s, b) and s.territory.claim_at(Territory._cell(b.who.position)).get("id", 0) == id, "by default one may walk in another's land")
	_check(s.territory.set_rights(1, Territory.TEAM_DEFAULT, 0) and _step_back(s, b), "with walking not allowed, one is put back out")
	s.territory.set_rights(1, Territory.TEAM_DEFAULT, 1)
	b.who.teleport(Vector3(13.5, 2.0, 13.5) * WorldData.CELL)
	s.step_players(0.1)
	_check(s.actions.dig(b.who, [Vector3i(13, 1, 12)] as Array[Vector3i], 0.5).is_empty() and w.get_cell(13, 1, 12) == Mat.DIRT,
		"one not allowed digs nothing in it")
	_check(s.actions.dig(a.who, [Vector3i(9, 1, 9)] as Array[Vector3i], 0.5).size() > 0 and w.get_cell(9, 1, 9) == Mat.AIR,
		"its owner digs")
	_check(_ask(b, 1, Protocol.BAG_ALL, [chest.cell, null, 0]) != true, "nor opens a chest")
	chest.items.add("resources:stone", 1)
	b.who.inventory.add("resources:stone", 2)
	_check(_ask(b, 2, Protocol.BAG_SPREAD, [0, [], false]) == [{}, []] and chest.items.count("resources:stone") == 1,
		"nor puts anything into it, their bag spread over the chests near")
	_check(_ask(b, 3, Protocol.BAG_SPREAD, [0, [], false, chest.cell]) == null and chest.items.count("resources:stone") == 1, "nor by naming it")
	_check(not s.placed.take_up(b.who, chest), "nor takes up a thing")
	s.territory.set_rights(1, Territory.TEAM_DEFAULT, Territory.TEAM_DEFAULT)
	_check(s.actions.dig(b.who, [Vector3i(13, 1, 12)] as Array[Vector3i], 0.5).size() > 0, "allowed, they dig")
	_check(_ask(b, 4, Protocol.BAG_SPREAD, [0, [], false]) == [{"resources:stone": 2}, []] and chest.items.count("resources:stone") == 3,
		"and their stones go to the chest's")
	_check(_ask(a, 2, Protocol.LAND_COLOR, [2]) == true and s.territory.color_of(1) == 2 and _ask(a, 3, Protocol.LAND_COLOR, ["red"]) != true,
		"one picks the colour of one's land by a request")
	a.leave()
	b.leave()


## The colour of one's land: picked by its owner, kept in the save and told to a client's copy.
func _test_colors() -> void:
	var t := Territory.new()
	t.rules = Rules.new()
	t.teams = Teams.new()
	_check(t.color_of(1) == 0, "no colour picked is the first")
	_check(t.set_color(1, 3) and not t.set_color(1, 3) and t.color_of(1) == 3, "the owner picks a colour, once for the same")
	_check(not t.set_color(1, Territory.COLORS) and not t.set_color(1, -1) and t.color_of(1) == 3, "a colour out of the list is refused")
	var back := Territory.new()
	back.from_dict(JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(back.color_of(1) == 3, "the save keeps the colour through JSON")
	t.claims[1] = {"id": 1, "center": Vector3i(0, 0, 0), "sq": Vector2i.ZERO, "by": 1, "name": "Аня", "count": 0}
	var copy := Territory.new()
	copy.take_claims(t.claims_view())
	_check(copy.color_of(1) == 3, "a client's copy is told it")


## Players fighting players (Fights): a blow wounds and throws back, not one's team, not
## a newcomer, not where the server or the land's owner forbids it; a fight holds one out
## of land closed to fights; the save keeps the time played and who gave protection up.
func _test_pvp() -> void:
	var w := WorldData.new(8, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
			w.set_cell(x, 1, z, Mat.DIRT)
	var rules := Rules.new()
	var s := Session.new(w, null, Clock.new(), rules, Placed.new())
	var a := PlayerLink.new(s)
	a.who.id = 1
	a.who.player_name = "Аня"
	var b := PlayerLink.new(s)
	b.who.id = 2
	b.who.player_name = "Боря"
	var face := func() -> void:
		a.who.teleport(Vector3(20.5, 2.0, 20.5) * WorldData.CELL)
		a.who.facing = Vector2i(1, 0)
		b.who.teleport(a.who.position + Vector3(0.6, 0.0, 0.0))
		a.who.vitals.stamina = a.who.vitals.MAX
	face.call()
	_check(s.fights.protection_left(2) > 0.0, "a newcomer is protected at first")
	var blow: Dictionary = s.actions.strike(a.who)
	_check(not blow.get("hit", false) and b.who.vitals.health == b.who.vitals.MAX, "a newcomer under protection is not hurt")
	# A boundary post of one's own does not end the protection (decision 243), also out of one's land; time does.
	b.who.teleport(Vector3(36.5, 2.0, 36.5) * WorldData.CELL)
	b.who.feet_cell = Territory._cell(b.who.position)
	var post := Items.with_prop("post")
	b.who.inventory.add(post, 1)
	_check(s.placed.put_from_bag(b.who, post, -1, 40) and s.territory.used(2) == 1, "a newcomer sets down a boundary post")
	face.call()
	blow = s.actions.strike(a.who)
	_check(s.fights.protection_left(2) > 0.0 and s.territory.claim_at(Territory._cell(b.who.position)).is_empty()
		and not blow.get("hit", false) and b.who.vitals.health == b.who.vitals.MAX, "and is still protected, out of their land too")
	s.fights.played[2] = rules.newcomer_minutes * 60.0 - 30.0
	_check(s.fights.view(2)[1] == 1, "the last minute of the protection is told")
	s.fights.played[2] = rules.newcomer_minutes * 60.0
	_check(s.fights.protection_left(2) == 0.0, "it ends by the time played")
	s.fights.played[2] = 0.0
	rules.newcomer_minutes = 0
	face.call()
	blow = s.actions.strike(a.who)
	var hand: int = Tools.HAND.power
	_check(blow.get("hit", false) and is_equal_approx(b.who.vitals.health, b.who.vitals.MAX - hand * rules.pvp_damage),
		"a blow of the hand takes pvp_damage for each point of its power")
	var struck: float = b.who.vitals.health
	for on: Array in [["", 0.8, true], ["", 1.2, false], ["tools:flint_knife", 0.8, true], ["tools:flint_knife", 1.2, false],
			["tools:stone_sword", 1.2, true], ["tools:stone_sword", 1.6, false]]:
		face.call()
		a.who.hands = [on[0], ""]
		b.who.teleport(a.who.position + Vector3(float(on[1]) + Fights.RADIUS, 0.0, 0.0))
		_check(s.actions.strike(a.who).get("hit", false) == on[2], "%s at %s past the body: %s" % [on[0], on[1], on[2]])
	a.who.hands = ["", ""]
	b.who.vitals.health = struck
	_check(b.who.vitals.hurt_by == "player:Аня" and CharacterScript.cause_text(b.who.vitals.hurt_by)[1].contains("Аня"),
		"the one hit knows who hit them, also on death")
	_check(s.fights.tag_left(1) > 0.0 and s.fights.tag_left(2) > 0.0, "both who fought are tagged")
	var events := _decoded(b.flush()).map(func(e: Array) -> String: return str(e[0]))
	_check(Protocol.KNOCK in events and Protocol.FIGHT in events, "the one hit is thrown back and told of the fight")
	var health := b.who.vitals.health
	a.who.hands = ["tools:stone_axe", ""]
	var tags: Dictionary = s.fights.tags.duplicate()
	s.fights.tags.erase(2)
	face.call()
	_check(not s.actions.strike(a.who).get("hit", false) and b.who.vitals.health == health, "a work tool does not hit a player beside out of a fight")
	s.fights.tags = tags
	a.who.hands = ["", ""]
	s.teams.of[1] = 7
	s.teams.of[2] = 7
	face.call()
	_check(not s.actions.strike(a.who).get("hit", false) and b.who.vitals.health == health, "one's team is not hurt")
	s.teams.of.clear()
	rules.pvp = "off"
	face.call()
	_check(not s.actions.strike(a.who).get("hit", false) and b.who.vitals.health == health, "with PvP off nobody is hurt")
	rules.pvp = "land"
	var id := s.territory.add_claim(3, {"cell": Vector3i(10, 2, 10)}, "Вера")
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			s.territory._assign([Vector2i(5 + dx, 5 + dz)], id)
	a.who.teleport(Vector3(12.5, 2.0, 12.5) * WorldData.CELL)
	b.who.teleport(a.who.position + Vector3(0.6, 0.0, 0.0))
	_check(not s.actions.strike(a.who).get("hit", false) and b.who.vitals.health == health, "in land whose owner forbids it nobody is hurt")
	rules.pvp = "all"
	a.who.vitals.stamina = a.who.vitals.MAX
	_check(s.actions.strike(a.who).get("hit", false) and b.who.vitals.health < health, "with PvP everywhere, also there")
	rules.pvp = "land"
	# A tagged player walking into land closed to fights is put back.
	b.who.teleport(Vector3(30.5, 2.0, 30.5) * WorldData.CELL)
	s.step_players(0.1)
	b.who.teleport(Vector3(14.5, 2.0, 14.5) * WorldData.CELL)
	s.step_players(0.1)
	_check(b.who.position.distance_to(Vector3(30.5, 2.0, 30.5) * WorldData.CELL) < 1.0, "a fight holds one out of land closed to fights")
	s.fights.tags.clear()
	b.who.teleport(Vector3(14.5, 2.0, 14.5) * WorldData.CELL)
	s.step_players(0.1)
	_check(b.who.position.distance_to(Vector3(14.5, 2.0, 14.5) * WorldData.CELL) < 1.0, "the fight over, one walks in")
	rules.newcomer_minutes = 120
	_check(s.fights.protection_left(1) == 0.0, "who hit someone lost their protection")
	_check(_ask(b, 1, Protocol.FIGHT_BRAVE, []) == true and s.fights.protection_left(2) == 0.0, "one gives one's protection up by a request")
	var back := Fights.new()
	back.rules = rules
	back.from_dict(JSON.parse_string(JSON.stringify(s.fights.to_dict())))
	_check(back.brave.has(1) and back.brave.has(2) and back.played.has(2), "the save keeps who gave protection up and the time played")
	a.leave()
	b.leave()


## Coming back at the team's fires: a fire put from the bag knows its maker (and the
## save keeps it); the dead are told their own last fire first and their team's, not
## another's; the server brings them back at one of those places only. Leaving in one's
## own land the character goes at once.
func _test_respawn() -> void:
	var w := WorldData.new(8, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var links: Array = []
	for i in 3:
		var link := PlayerLink.new(s)
		link.who.id = i + 1
		link.who.player_name = ["Аня", "Боря", "Вера"][i]
		s.teams.seen(i + 1, link.who.player_name)
		link.who.teleport(Vector3(10.5 + 12.0 * i, 1.0, 10.5) * WorldData.CELL)
		link.flush()
		links.append(link)
	var a: PlayerLink = links[0]
	var b: PlayerLink = links[1]
	var c: PlayerLink = links[2]
	s.teams.invite(1, "Аня", 2, 0.0)
	s.teams.accept(2, "Боря", 1, 0.0)
	var fire := Placed.CAMPFIRE
	a.who.inventory.add(fire, 1)
	_check(s.placed.put_from_bag(a.who, fire, -1, 40), "a fire is put from the bag")
	var e: Dictionary = s.placed.things[-1]
	_check(e.get("by") == 1 and Placed.record(e).get("by") == 1, "it knows who made it, and its record keeps it")
	var back := Placed.new()
	back.world = WorldData.new(8, Vector2i(48, 48))
	back.from_list(JSON.parse_string(JSON.stringify(s.placed.to_list())))
	_check(back.things.size() == 1 and back.things[0].get("by") == 1, "so does the save through JSON")
	var by: Vector3 = s.placed.stand_by(e)
	var cell := Vector3i((by / WorldData.CELL).floor())
	_check(cell.y == 1 and not w.blockers.has(cell) and absi(cell.x - e.cell.x) <= 2 and absi(cell.z - e.cell.z) <= 2,
		"one comes back beside it, on the ground (%s by %s)" % [cell, e.cell])
	for link: PlayerLink in links:
		link.who.die()
	var told := {}
	for link: PlayerLink in links:
		for m: Array in _decoded(link.flush()):
			if m[0] == Protocol.YOU:
				told[link.who.id] = m[1].get("respawns", [])
	_check(told.get(1, []).size() == 1 and Lang.t(told[1][0][0]) == "At your campfire", "its maker is told their own fire: %s" % [told.get(1)])
	_check(told.get(2, []).size() == 1 and Lang.t(told[2][0][0]) == "At “Аня”'s campfire", "the team the maker's: %s" % [told.get(2)])
	_check(told.get(3, [null]).is_empty() and c.who.respawn_points().size() == 1, "another player none: %s" % [told.get(3)])
	_check(_ask(b, 1, Protocol.REVIVE, [by + Vector3(0.1, 0.0, 0.0)]) == true and not b.who.is_dead()
		and b.who.position.distance_to(by) < 0.01, "the team comes back at it")
	var far := Vector3(40.5, 1.0, 40.5) * WorldData.CELL
	_check(_ask(c, 1, Protocol.REVIVE, [by]) == true and c.who.position.distance_to(c.who.home) < 0.01,
		"another asking for it comes back at the start's fire")
	_check(_ask(a, 1, Protocol.REVIVE, [far]) == true and a.who.position.distance_to(far) > 1.0,
		"nobody comes back at a place of their own choosing")
	var id := s.territory.add_claim(1, {"cell": Vector3i(10, 1, 10)}, "Аня")
	s.territory._assign([Vector2i(5, 5), Vector2i(6, 5)], id)
	a.who.teleport(Vector3(11.5, 1.0, 10.5) * WorldData.CELL)
	b.who.teleport(Vector3(12.5, 1.0, 10.5) * WorldData.CELL)
	c.who.teleport(Vector3(30.5, 1.0, 10.5) * WorldData.CELL)
	_check(s.territory.at_home(a.who) and s.territory.at_home(b.who) and not s.territory.at_home(c.who),
		"the owner and the team stand at home in the land, another out of it does not")
	for link: PlayerLink in links:
		link.leave()


## A death's sack (backlog 2р item 2): its owner and their team take it at once; the others
## not in its first minutes, then not in the owner's land, in another's by its «chests» right,
## anywhere out of every claim; the cross after it keeps no word of whose it was.
func _test_sack_kept() -> void:
	var w := WorldData.new(8, Vector2i(48, 48))
	for z in 48:
		for x in 48:
			w.set_cell(x, 0, z, Mat.STONE)
	var s := Session.new(w, null, Clock.new(), Rules.new(), Placed.new())
	var links: Array = []
	for i in 3:
		var link := PlayerLink.new(s)
		link.who.id = i + 1
		link.who.player_name = ["Аня", "Боря", "Вера"][i]
		s.teams.seen(i + 1, link.who.player_name)
		link.who.teleport(Vector3(30.5, 1.0, 30.5) * WorldData.CELL)
		links.append(link)
	var a: PlayerLink = links[0]
	var b: PlayerLink = links[1]
	var c: PlayerLink = links[2]
	s.teams.invite(1, "Аня", 2, 0.0)
	s.teams.accept(2, "Боря", 1, 0.0)
	var thing := Placed.CAMPFIRE
	# Whole days past a sack's time kept, at the clock's speed.
	var later := ceili(s.clock.days(CharacterScript.SACK_SAFE)) + 1
	# Dies at `cell` with a thing in the bag: the sack's drop [chunk, index], [] for none.
	var die_at := func(cell: Vector2i) -> Array:
		var to := Vector3(cell.x + 0.5, 1.0, cell.y + 0.5) * WorldData.CELL
		if a.who.is_dead():
			a.who.revive(to)
		a.who.teleport(to)
		a.who.inventory.add(thing, 1)
		a.who.die()
		var key := WorldData.chunk_key(cell.x, cell.y)
		var list: Array = w.drops.get(key, [])
		for i in range(list.size() - 1, -1, -1):
			if list[i][0] == Items.SACK:
				return [key, i]
		return []
	# Whether `link`'s player, at the sack, takes it by the feet.
	var takes := func(link: PlayerLink, d: Array) -> bool:
		var at: Vector3 = w.drops[d[0]][d[1]][1]
		link.who.teleport(at)
		s.actions.pick_up_near(link.who, s.actions.PICKUP_ALL)
		return link.who.inventory.count(thing) > 0
	var d: Array = die_at.call(Vector2i(30, 30))
	_check(d.size() == 2 and w.drops[d[0]][d[1]][5].get("by") == 1, "the sack knows whose it is: %s" % [d])
	_check(not takes.call(c, d), "another does not take it in its first minutes")
	_check(not s.actions.pick_up(c.who, d[0], d[1]) and w.drops[d[0]].size() == 1, "nor by a tap")
	_check(takes.call(b, d) and w.drops.get(d[0], []).is_empty(), "a teammate takes it at once")
	b.who.inventory.take_all()
	d = die_at.call(Vector2i(30, 30))
	s.clock.day += later
	_check(takes.call(c, d), "after them another takes it out of every claim")
	c.who.inventory.take_all()
	var id := s.territory.add_claim(1, {"cell": Vector3i(10, 1, 10)}, "Аня")
	s.territory._assign([Vector2i(5, 5), Vector2i(6, 5)], id)
	d = die_at.call(Vector2i(11, 10))
	s.clock.day += later
	s.territory.set_rights(1, Territory.TEAM_DEFAULT, Territory.TEAM_DEFAULT)
	_check(not takes.call(c, d), "never in the land of its owner, whatever it lets others do")
	a.who.revive(a.who.position)
	_check(takes.call(a, d), "its owner takes it there")
	a.who.inventory.take_all()
	var far := s.territory.add_claim(4, {"cell": Vector3i(20, 1, 20)}, "Гена")
	s.territory._assign([Vector2i(10, 10), Vector2i(11, 10)], far)
	d = die_at.call(Vector2i(21, 20))
	s.clock.day += later
	_check(not takes.call(c, d), "in another's land not without its right to take from chests")
	s.territory.set_rights(4, Territory.TEAM_DEFAULT, 1 | 1 << Territory.ACTIONS.find("chests"))
	_check(takes.call(c, d), "with it, taken")
	d = die_at.call(Vector2i(40, 40))
	s.clock.day += CharacterScript.SACK_DAYS + 1.0
	var gone: Array = s.actions.expire_sacks(s.clock.now(), [a.who])
	_check(gone.size() == 1 and not gone[0][1].has("by") and not gone[0][1].has("safe") and gone[0][1].get("name") == "Аня",
		"the cross tells who died, not whose the sack was: %s" % [gone])
	for link: PlayerLink in links:
		link.leave()


## Steps the session with `link`'s player standing in the land, a step back: whether
## they were put back where they stood before.
func _step_back(s, link) -> bool:
	link.who.teleport(Vector3(30.5, 2.0, 30.5) * WorldData.CELL)
	s.step_players(0.1)
	link.who.teleport(Vector3(14.5, 2.0, 14.5) * WorldData.CELL)
	s.step_players(0.1)
	return link.who.position.distance_to(Vector3(30.5, 2.0, 30.5) * WorldData.CELL) < 1.0


## The client's copy of the land: a post told on entering the game leaves the marking
## off, one the player has just asked to set down turns it on; a tap goes to the post
## anywhere in the column of its first square.
func _test_client_land() -> void:
	var land := Land.new()
	land.game = _Game.new()
	var post := [[1, Vector3i(10, 5, 10), 7, "Аня"]]
	land.take_claims([])
	land.take_claims(post)
	_check(not land.painting, "the post of a world just loaded does not start the marking")
	land.take_claims([])
	land.expect_post("tools:axe")
	land.take_claims(post)
	_check(not land.painting, "nor does a claim told after something else set down")
	land.take_claims([])
	land.expect_post("tools:boundary_post")
	land.take_claims(post)
	_check(land.painting, "a post the player has just set down starts it")
	var down := Vector3(0.0, -1.0, 0.0)
	_check(land.hits_post_square(Vector3(11.5, 20.0, 10.5), down, INF), "a tap from above onto the square is the post's")
	_check(land.hits_post_square(Vector3(10.5, 6.5, 0.0), Vector3(0.0, 0.0, 1.0), INF),
		"a tap on the post itself from the side is too")
	_check(not land.hits_post_square(Vector3(12.5, 20.0, 10.5), down, INF), "the next square is not")
	_check(not land.hits_post_square(Vector3(10.5, 6.5, 0.0), Vector3(0.0, 0.0, 1.0), 5.0),
		"nor a post hidden behind the world")
	land.game.link.welcome = {"id": 8}
	_check(not land.hits_post_square(Vector3(11.5, 20.0, 10.5), down, INF), "nor another's post")
	# What the windows of a sign, a canvas, a bookcase ask before they let one write, as the server does (Placed.lets).
	land.game.placed = _placed(_flat(24))
	land.take_squares([[Vector2i(5, 5), 1]], true)
	var canvas: Dictionary = land.game.placed.put("tools:canvas_small", Vector3i(9, 5, 10), {"turn": 1, "by": 7})
	_check(not land.may_build_on(canvas.cell), "a canvas in the wall on the border, its corner outside, is not another's to paint")
	# The same of a chest: whose things the bag's window spreads into it and its pin tells (Placed.lets "chests").
	var chest: Dictionary = land.game.placed.put("tools:chest", Vector3i(9, 6, 10), {"turn": 0, "by": 7})
	_check(not land.may_open(chest), "nor is a chest there another's to open")
	# The post set down from an odd cell: half of it stands out of its first square, and is the post all the same.
	land.game.link.welcome = {"id": 7}
	var odd: Dictionary = land.game.placed.put("tools:boundary_post", Vector3i(15, 5, 15), {"by": 7})
	land.take_claims([[1, odd.cell, 7, "Аня"]])
	_check(land.hits_post_square(Vector3(16.5, 20.0, 16.5), down, INF) and land.hits_post_square(Vector3(14.5, 20.0, 14.5), down, INF)
		and not land.hits_post_square(Vector3(17.5, 20.0, 16.5), down, INF), "a tap on the far half of a post on an odd cell is the post's")
	land.game.link.welcome = {"id": 8}
	land.game.team.view = {"members": [[7], [8]]}
	_check(land.may_open(chest), "but a teammate's is")
	land.game.team.view = {}
	# A box for travellers is anyone's (Placed.may_open), a boat's cargo goes by the land the boat lies at (ActionsBoat.cargo).
	_check(land.may_open(land.game.placed.put("tools:travel_box", Vector3i(10, 7, 10), {"turn": 0, "by": 7})), "a box for travellers is anyone's to open")
	land.game.boats = {"vessels": {3: {"at": Vector3(10.5, 5.2, 11.0) * WorldData.CELL}, 4: {"at": Vector3(20.5, 5.2, 11.0) * WorldData.CELL}}}
	var cargo := [3, 4].map(func(id: int) -> bool: return land.may_open({"item": "tools:boat", "cell": "boat %d" % id, "vessel": id}))
	_check(cargo == [false, true], "a boat's cargo there is its owner's, off it anyone's: %s" % [cargo])
	land.game.link.welcome = {"id": 7}
	_check(land.may_open(chest), "and its owner's")
	_check(land.may_build_on(canvas.cell) and land.may_build_on(Vector3i(20, 5, 20)), "but its owner's, and free land is anyone's")
	# What the server tells of the land held (Territory.view_for): whose home it is and how long it is guarded; the
	# land becoming one's home by a bed just set down there is told of, once.
	var settled := []
	land.settled.connect(func(claim: Dictionary) -> void: settled.append(claim.id))
	land._in = 1
	var here: Dictionary = land.here()
	land.take_land([1, 64, 1, 3, 96.0, []])
	_check([land.used, land.budget, land.posts, land.most_posts, land.home, land.home_hours] == [1, 64, 1, 3, 0, 96.0]
		and land.hours_of(here) == 72.0 and land.dwellers(here).is_empty(), "land not told of yet is guarded as any")
	land.take_land([1, 64, 1, 3, 96.0, [[1, 96.0, [7]]]])
	_check(land.home == 1 and land.hours_of(here) == 96.0 and settled.is_empty(), "a home of long ago, told on joining, is known without a word")
	land.take_land([1, 64, 1, 3, 96.0, [[1, 72.0, [8]]]])
	_check(land.home == 0 and land.dwellers(here) == [8], "a teammate's home is not one's own")
	land.expect_post("tools:axe")
	land.take_land([1, 64, 1, 3, 96.0, [[1, 96.0, [7, 8]]]])
	_check(land.home == 1 and settled.is_empty(), "nor is there a word after something else set down")
	land.take_land([1, 64, 1, 3, 96.0, [[1, 72.0, [8]], "junk", [2, 72.0]]])
	land.expect_post("tools:grass_mat")
	for i in 2:
		land.take_land([1, 64, 1, 3, 96.0, [[1, 96.0, [7, 8]]]])
	_check(land.home == 1 and settled == [1] and land.guards.keys() == [1], "a bed the player has just set down makes it their home, told once")


class _Game:
	var link := _Link.new()
	var team := _Team.new()
	var rules := Rules.new()
	var placed = null
	## What Boats knows of the vessels: where each is.
	var boats := {}


class _Team:
	var view := {}

	func members() -> Array:
		return view.get("members", [])


## The server link's welcome alone (ServerLink.my_id).
class _Link:
	var welcome := {"id": 7}

	func my_id(none := -1) -> int:
		return int(welcome.get("id", none))


## One with a number, a bag and the things set down (Builder).
class _Neighbour extends Builder:
	var id := 0

	func _init(i: int) -> void:
		id = i


class _Who:
	var id := 0
	var nags: Array = []
	var position := Vector3.ZERO

	func _init(i: int) -> void:
		id = i

	func is_dead() -> bool:
		return false

	func nag(_key: String, text: String) -> void:
		nags.append(text)


func _ask(link, seq: int, kind: String, args: Array) -> Variant:
	var reply: Array = Protocol.decode(link.handle(Protocol.encode(Protocol.request(kind, seq, args))))
	return reply[1]


static func _decoded(list: Array) -> Array:
	return list.map(func(bytes: PackedByteArray) -> Array: return Protocol.decode(bytes))
