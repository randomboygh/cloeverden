extends RefCounted
## The player's team as the server tells it (Protocol.TEAM, INVITES; the rules are
## src/shared/game/teams.gd): the team ({} for none: "id", "name", "lead", "members"
## [[id, name]…]), the invitations waiting ([[id, name]…]) and those the player sent
## waiting for an answer (`sent`: [[id, until (Time seconds)]…]), and where the other
## members are, however far (`mates`: [[id, name, column]…], Protocol.MATES; the map
## and the minimap draw them), every other player in the world (`roster`: [[id, name,
## in a team, may be invited from here]…], Protocol.ROSTER; the tab «Команда» invites from it),
## and whether the player takes invitations only from one near (`near_only`). Asks the server to
## invite, accept, decline, leave, put out and rename through `game.net`.

const Protocol := preload("res://src/shared/net/protocol.gd")

## The team or the invitations changed.
signal changed
## A teammate moved to another column, came or went.
signal mates_changed

var game
var view := {}
var invites: Array = []
var sent: Array = []
var mates: Array = []
var roster: Array = []
## The player takes invitations only from one near them, as the server holds it
## (Protocol.TEAM_NEAR_ONLY; the setting «Приглашения» decides, sync_near_only).
var near_only := false
## Fighting, as the server tells it (Protocol.FIGHT; the rules are src/shared/game/
## fights.gd): the server's mode ("off", "land", "all"), whole minutes of the player's
## protection as a newcomer left, whole seconds of their fight left.
var pvp := "land"
var protected := 0
var fight := 0


## `g` is the Main node (null in a unit test that gives only what it reads).
func _init(g = null) -> void:
	game = g


func take_team(v: Dictionary) -> void:
	view = v
	changed.emit()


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


func take_mates(list: Array) -> void:
	var good := list.filter(func(e: Variant) -> bool:
		return e is Array and e.size() == 3 and e[0] is int and e[1] is String and e[2] is Vector2i)
	if good != mates:
		mates = good
		mates_changed.emit()


func take_roster(list: Array) -> void:
	var good := list.filter(func(e: Variant) -> bool:
		return e is Array and e.size() == 4 and e[0] is int and e[1] is String and e[2] is bool and e[3] is bool)
	if good != roster:
		roster = good
		changed.emit()


## The invitations sent still waiting: [[id, seconds left]…].
func sent_waiting() -> Array:
	var now := Time.get_ticks_msec() / 1000.0
	return sent.filter(func(e: Array) -> bool: return e[1] > now).map(func(e: Array) -> Array: return [e[0], e[1] - now])


func take_fight(f: Array) -> void:
	var was := [pvp, protected]
	pvp = str(f[0])
	protected = int(f[1])
	fight = int(f[2])
	if [pvp, protected] != was:
		changed.emit()


## Gives the protection as a newcomer up (Fights.give_up).
func give_up_protection() -> void:
	game.net.request(Protocol.FIGHT_BRAVE, [])


## True in a team.
func has_team() -> bool:
	return not view.is_empty()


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


func say(text: String) -> void:
	game.net.request(Protocol.TEAM_CHAT, [text])



## How many teams ask this player in (`invites`).
func invite_count() -> int:
	return invites.size()


## The team's members ([id, name, ...] each), empty without a team.
func members() -> Array:
	return view.get("members", [])
