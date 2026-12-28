extends RefCounted
## The player's team as the server tells it (Protocol.TEAM, INVITES; the rules are
## src/shared/game/people/teams.gd): the team ({} for none: "id", "name", "lead", "members"
## [[id, name]…]), the invitations waiting ([[id, name]…]) and those the player sent
## waiting for an answer (`sent`: [[id, until (Time seconds)]…]), and where the other
## members are, however far (`mates`: [[id, name, column]…], Protocol.MATES; the map
## and the minimap draw them), every other player in the world (`roster`: [[id, name,
## in a team, may be invited from here]…], Protocol.ROSTER; the tab «Команда» invites from it),
## and whether the player takes invitations only from one near (`near_only`), the calls «Сюда» of
## the team (`calls`, Protocol.CALLED) and the markers the teammates show it (`marks`,
## Protocol.TEAM_MARKS). Asks the server to invite, accept, decline, leave, put out, rename, call
## the team (call_here) and show it the player's markers (sync_marks) through `game.net`.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Markers := preload("res://src/client/game/markers.gd")

## The team or the invitations changed.
signal changed
## A teammate moved to another column, came or went.
signal mates_changed
## A call «Сюда» came (take_call) or one's time ran out (calls_now).
signal calls_changed
## The markers the teammates show the team changed (take_marks).
signal marks_changed
## The protection after coming back to life began (`on`) or is over (take_fight).
signal shield_changed(on: bool)
## The host changed where players may fight (`pvp`) while the player is here (take_fight).
signal fights_changed(mode: String)

## Seconds between a change of the player's markers and telling the server the ones shown
## to the team (sync_marks): a name typed letter by letter is told once.
const SHARE_WAIT := 1.0

var game
var view := {}
var invites: Array = []
var sent: Array = []
var mates: Array = []
var sacks: Array = []
var roster: Array = []
## When `view` came (Time seconds): a member's time away grows from it (away_of).
var _view_at := 0.0
## The player takes invitations only from one near them, as the server holds it
## (Protocol.TEAM_NEAR_ONLY; the setting «Приглашения» decides, sync_near_only).
var near_only := false
## Fighting, as the server tells it (Protocol.FIGHT; the rules are src/shared/game/
## fights.gd): the server's mode ("off", "land", "all"), whole minutes of the player's
## protection as a newcomer left, whole seconds of their fight left, whole seconds of
## their protection after coming back to life left.
var pvp := "land"
var protected := 0
var fight := 0
var shield := 0
var _fight_told := false
## The calls «Сюда» shown, one a caller, the newest last: [[caller's id, name, column (Vector2i),
## until (Time seconds), came (Time seconds)]…].
var calls: Array = []
## The markers the teammates show the team: [[owner, owner's name, column (Vector2i), colour,
## picture id, name]…].
var marks: Array = []
## The player's markers last told to the server as shown to the team, null when they are to
## be told whatever they are (joining, coming into a team).
var _shared_sent: Variant = null
## When the player's markers are to be told (Time seconds), 0 for not.
var _share_at := 0.0


## `g` is the Main node (null in a unit test that gives only what it reads).
func _init(g = null) -> void:
	game = g


func take_team(v: Dictionary) -> void:
	if view.is_empty():
		_shared_sent = null
	view = v
	_view_at = Time.get_ticks_msec() / 1000.0
	changed.emit()
	sync_marks()


func take_invites(list: Array, out: Array = [], near := false) -> void:
	near_only = near
	sync_near_only()
	invites = list.filter(func(e: Variant) -> bool: return e is Array and e.size() == 2 and e[0] is int)
	var now := Time.get_ticks_msec() / 1000.0
	sent = []
	for e: Variant in out:
		if e is Array and e.size() == 2 and e[0] is int and (e[1] is float or e[1] is int):
			sent.append([e[0], now + float(e[1])])
	changed.emit()


func take_mates(list: Array, lying: Array = []) -> void:
	var good := list.filter(_is_spot)
	var bags := lying.filter(_is_spot)
	if good != mates or bags != sacks:
		mates = good
		sacks = bags
		mates_changed.emit()


## An entry [id, name, column] of `mates` or `sacks`.
static func _is_spot(e: Variant) -> bool:
	return e is Array and e.size() == 3 and e[0] is int and e[1] is String and e[2] is Vector2i


func take_roster(list: Array) -> void:
	var good := list.filter(func(e: Variant) -> bool:
		return e is Array and e.size() == 7 and e[0] is int and e[1] is String and e[2] is bool and e[3] is bool \
			and e[4] is int and e[5] is int and e[6] is int)
	if good != roster:
		roster = good
		changed.emit()


## Whether player `id` is in the world now (in the roster).
func online(id: int) -> bool:
	for p: Array in roster:
		if p[0] == id:
			return true
	return false


## Whole seconds member entry `m` (of view.members) has been away from the world, -1 when
## they are in it or it is not known.
func away_of(m: Array) -> int:
	if m.size() < 3 or not (m[2] is int) or m[2] < 0 or online(m[0]):
		return -1
	return m[2] + int(Time.get_ticks_msec() / 1000.0 - _view_at)


## Player `id`'s [days lived, skills, squares of land], from the roster or the team's view,
## [] when not known.
func stats_of(id: int) -> Array:
	for p: Array in roster:
		if p[0] == id:
			return p.slice(4, 7)
	for m: Array in view.get("members", []):
		if m[0] == id and m.size() >= 6 and m[3] is int and m[4] is int and m[5] is int:
			return m.slice(3, 6)
	return []


## The column teammate `id` stands in, null when not alive in the world (mates).
func column_of(id: int) -> Variant:
	for m: Array in mates:
		if m[0] == id:
			return m[2]
	return null


## The invitations sent still waiting: [[id, seconds left]…].
func sent_waiting() -> Array:
	var now := Time.get_ticks_msec() / 1000.0
	return sent.filter(func(e: Array) -> bool: return e[1] > now).map(func(e: Array) -> Array: return [e[0], e[1] - now])


func take_fight(f: Array) -> void:
	var was := [pvp, protected]
	pvp = str(f[0])
	protected = int(f[1])
	fight = int(f[2])
	var had := shield > 0
	shield = int(f[3])
	if [pvp, protected] != was:
		changed.emit()
	if had != (shield > 0):
		shield_changed.emit(shield > 0)
	if _fight_told and pvp != was[0]:
		fights_changed.emit(pvp)
	_fight_told = true


## Gives the protection as a newcomer up (Fights.give_up).
func give_up_protection() -> void:
	game.net.request(Protocol.FIGHT_BRAVE, [])


## True in a team on a server. One going on alone in a server's world has nobody to call or to write to, only their
## team's land (members).
func has_team() -> bool:
	return not view.is_empty() and (game == null or game.link.welcomed())


## True when the player leads their team.
func leads() -> bool:
	return has_team() and int(view.get("lead", -1)) == game.link.my_id(-2)


func invite(id: int) -> void:
	game.net.request(Protocol.TEAM_INVITE, [id])


func accept(id: int) -> void:
	game.net.request(Protocol.TEAM_ACCEPT, [id])


func decline(id: int) -> void:
	game.net.request(Protocol.TEAM_DECLINE, [id])


func leave() -> void:
	game.net.request(Protocol.TEAM_LEAVE, [])


func kick(id: int) -> void:
	game.net.request(Protocol.TEAM_KICK, [id])


func rename(name: String) -> void:
	game.net.request(Protocol.TEAM_NAME, [name])


## Tells the server whom the player takes invitations from, as the setting «Приглашения»
## says (invites_near_only), when the server holds otherwise: INVITES comes on joining, so
## every server learns it then.
func sync_near_only() -> void:
	if game == null or game.settings == null or game.net == null or not game.link.welcomed():
		return
	var want: bool = game.settings.value("invites_near_only", false) == true
	if want != near_only:
		game.net.request(Protocol.TEAM_NEAR_ONLY, [want])


## Calls the team to column `cell` (Protocol.CALL_HERE); without a team says so instead.
## True when asked.
func call_here(cell: Vector2i) -> bool:
	if not has_team():
		if game != null and game.hud != null:
			game.hud.toast("[join_a_team_first]")
		return false
	game.net.request(Protocol.CALL_HERE, [cell])
	return true


## A call «Сюда» of teammate `id` named `name` to column `cell`, shown for `seconds`: it takes
## the place of their last; its quiet sound plays (Main.called).
func take_call(id: int, name: String, cell: Vector2i, seconds: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	calls = calls.filter(func(c: Array) -> bool: return c[0] != id and c[3] > now)
	calls.append([id, name, cell, now + seconds, now])
	calls_changed.emit()
	if game != null and game.has_method("called"):
		game.called(cell, id)


## True while a call «Сюда» is shown (`calls`, even one whose time just ran out: calls_now).
func has_calls() -> bool:
	return not calls.is_empty()


## The calls still shown (`calls`), the ones whose time ran out dropped.
func calls_now() -> Array:
	var now := Time.get_ticks_msec() / 1000.0
	var left := calls.filter(func(c: Array) -> bool: return c[3] > now)
	if left.size() != calls.size():
		calls = left
		calls_changed.emit()
	return calls


func take_marks(list: Array) -> void:
	var good := []
	for e: Variant in list:
		if e is Array and e.size() == 7 and e[0] is int and e[1] is String and e[2] is int and e[3] is int \
				and e[4] is int and e[5] is String and e[6] is String:
			good.append([e[0], e[1], Vector2i(e[2], e[3]), clampi(e[4], 0, Markers.COLORS.size() - 1),
				Markers.clean_icon(e[5]), Markers.clean_name(e[6])])
	if good != marks:
		marks = good
		marks_changed.emit()


## The player's markers changed: they are told to the server SHARE_WAIT later (step).
func markers_changed() -> void:
	_share_at = Time.get_ticks_msec() / 1000.0 + SHARE_WAIT


## Tells the server the player's markers shown to the team (Markers.shared_list,
## Protocol.MARKS_SHARE) when they are not what it was last told.
func sync_marks() -> void:
	_share_at = 0.0
	if game == null or game.net == null or game.markers == null or not game.link.welcomed():
		return
	var list: Array = game.markers.shared_list()
	if list == _shared_sent:
		return
	_shared_sent = list
	game.net.request(Protocol.MARKS_SHARE, [list])


## Called each frame: tells the server the markers once they settled (markers_changed).
func step() -> void:
	if _share_at > 0.0 and Time.get_ticks_msec() / 1000.0 >= _share_at:
		sync_marks()


func say(text: String) -> void:
	game.net.request(Protocol.TEAM_CHAT, [text])



## How many teams ask this player in (`invites`).
func invite_count() -> int:
	return invites.size()


## The team's members ([id, name, ...] each), empty without a team.
func members() -> Array:
	return view.get("members", [])
