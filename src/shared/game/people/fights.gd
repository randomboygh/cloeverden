extends RefCounted
## Players fighting players (plan/design/territory-pvp.md, «PvP»; decision 15, step Т5):
## a blow of the hand in use, or a shot, at another player takes their health
## (`pvp_damage` for each point of the weapon's power, Rules) and throws them back a
## little. Whether one may hit another (`why_not`): the server's mode (Rules.pvp: "off"
## nowhere, "land" by the owners' rights, "all" everywhere); never one of one's own team;
## not a newcomer under protection (the first `newcomer_minutes` of play, until they hit
## someone or give it up themselves; land of their own does not end it, decision 243), nor one
## who came back to life less than `revive_shield` seconds ago (until they hit someone, shoot or
## take another's things: drop_shield); not in the peaceful circle round the start (Peace), nor
## out of it, nor into it;
## in someone's land only when its owner lets the hitter «бить игроков»
## (Territory.allowed), out of every claim always.
## Both who fought are tagged for `fight_tag` seconds: a tagged player may not
## walk into the peaceful circle, nor (mode "land") into land where its owner lets nobody else
## hit (step puts them back), so a fight is not run away from into safe land. Players are named by their number (Player.id),
## as Teams and Territory name them. Kept in the world's save (to_dict, from_dict): how
## long each played and who gave the protection up; the tags are not kept. Two in a duel (Duels)
## hit each other whatever the mode, teams or protection say, are not tagged, lose no protection,
## and a blow never takes the last unit of health (Duels.blow).

const WorldData := preload("res://src/shared/world/world_data.gd")
const Territory := preload("res://src/shared/game/people/territory.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The server's modes (Rules.pvp).
const MODES := ["off", "land", "all"]
## How far a blow reaches another player (world units, past their body), how near one
## counts as right by the body (hit whichever way one faces), and how wide the way a
## blow is aimed counts, as the cosine of the half angle; like Wildlife's strike.
const STRIKE_REACH := 1.4
const STRIKE_CLOSE := 0.4
const STRIKE_CONE := 0.35
## A player's body: its radius and height (world units), for blows and shots.
const RADIUS := 0.25
const HEIGHT := 1.5
## How a blow throws the one hit: speed and hop, as a burning fire does (Body.knock).
const KNOCK := 3.0
const HOP := 1.5

## A player hit another out of a duel: `by` hit `to` with `item` (the weapon's id, "" a bare hand), taking `damage` health.
signal hit(by, to, damage: float, item: String)
## A player was hit, in a duel or out of it: `to` lost `damage` health to a blow from `from` with `item` ("" a bare hand).
signal struck(to, from: Vector3, damage: float, item: String)
## A blow or a shot of `by` at a player they may hit met nobody (ActionsFight).
signal missed(by)

## The rules (Rules: pvp, pvp_damage, newcomer_minutes, fight_tag, revive_shield), the teams
## (Teams), the land (Territory), the duels (Duels) and the circle round the start (Peace).
var rules
var teams
var territory
var duels
var peace
## The shields held up (Guards), null in a test without them.
var guards
## Seconds each player has played in the world (alive).
var played := {}
## The players who gave their protection up (hit someone, or by their own choice).
var brave := {}
## Seconds left of each tagged player's fight.
var tags := {}
## Seconds left of the protection of each player who came back to life (shield).
var shields := {}
## Where each tagged player last stood out of land closed to fights (see step).
var _out := {}


## The server's mode: "off", "land" or "all".
func mode() -> String:
	var m: String = str(rules.pvp) if rules != null else "land"
	return m if m in MODES else "land"


## Seconds of protection player `id` has left: 0 when none (played long enough or gave it up).
func protection_left(id: int) -> float:
	if rules == null or brave.has(id):
		return 0.0
	return maxf(0.0, float(rules.newcomer_minutes) * 60.0 - float(played.get(id, 0.0)))


## Player `id` gives their protection up (from the team window, or by hitting someone);
## true when they had it.
func give_up(id: int) -> bool:
	var had := protection_left(id) > 0.0
	brave[id] = true
	return had


## Player `id` has just come back to life: nobody may hit them for `revive_shield` seconds (Rules); nothing in
## single player, a world with no start of a server's (Peace.spots) and nobody to hit them.
func shield(id: int) -> void:
	var s := float(rules.revive_shield) if rules != null and peace != null and not peace.spots.is_empty() else 0.0
	if s > 0.0 and mode() != "off":
		shields[id] = s


## Seconds of that protection player `id` has left, 0 for none.
func shield_left(id: int) -> float:
	return float(shields.get(id, 0.0))


## `who` hits someone, shoots or takes what is another's (took_from): that protection is over.
func drop_shield(who) -> void:
	shields.erase(_id(who))


## `who` took something of player `by`'s, a stranger's (not theirs, their team's nor nobody's, 0): see drop_shield.
func took_from(who, by: int) -> void:
	if by != 0 and by != _id(who) and (teams == null or not teams.together(by, _id(who))):
		drop_shield(who)


## Whether nobody may hit player `id` now, as a newcomer or just back to life (the others see it, Protocol.SAFE).
func safe(id: int) -> bool:
	return mode() != "off" and (shield_left(id) > 0.0 or protection_left(id) > 0.0)


## Seconds left of player `id`'s fight, 0 when they are not in one.
func tag_left(id: int) -> float:
	return float(tags.get(id, 0.0))


## Why `who` may not hit `other` now ("" when they may); `quiet` when it is not worth a
## word (one of their team: the blow just goes past).
func why_not(who, other) -> Dictionary:
	var a := _id(who)
	var b := _id(other)
	if a == b or other.is_dead():
		return {"why": "", "quiet": true, "no": true}
	if duels != null:
		if duels.fighting(a, b, _now()):
			return {}
		if duels.counting(a, b, _now()):
			return {"why": "[the_duel_has_not_begun_yet]", "no": true}
	if teams != null and teams.together(a, b):
		return {"why": "", "quiet": true, "no": true}
	var m := mode()
	if m == "off":
		return {"why": "[pvp_is_off_on_this]", "no": true}
	if peace != null and (peace.holds(who.position) or peace.holds(other.position)):
		return {"why": "[no_hitting_in_the_peace_circle]", "no": true}
	if shield_left(b) > 0.0:
		return {"why": Lang.line("[the_player_just_came_back]", [ceili(shield_left(b))]), "no": true}
	if protection_left(b) > 0.0:
		return {"why": Lang.line("[the_player_has_newcomer_protection]", [ceili(protection_left(b) / 60.0)]), "no": true}
	if m == "land" and territory != null:
		var claim: Dictionary = territory.claim_at(_cell(other.position))
		if not territory.allowed(claim, a, "hit_players"):
			return {"why": Lang.line("[territory_not_allowed_here_hitting]", [territory.title_of(claim)]), "no": true}
	return {}


## The nearest other living player of `players` in front of `who`, within `reach` world
## units of their body along `dir` (within `cone`; any way when right by the body), or
## null.
func in_front(who, players: Array, dir: Vector2, reach := STRIKE_REACH, cone := STRIKE_CONE):
	var at: Vector3 = who.position
	var way := dir.normalized() if dir.length() > 0.01 else Vector2.ZERO
	var best = null
	var best_d := INF
	for p in players:
		if p == who or p.is_dead():
			continue
		var pos: Vector3 = p.position
		if pos.y + HEIGHT < at.y - 0.5 or pos.y > at.y + HEIGHT:
			continue
		var off := Vector2(pos.x - at.x, pos.z - at.z)
		var d := maxf(0.0, off.length() - RADIUS)
		if d > reach or d >= best_d:
			continue
		if d > STRIKE_CLOSE and off.normalized().dot(way) < cone:
			continue
		best = p
		best_d = d
	return best


## The other player (alive) a shot of `who` along `dir` (over the ground) meets first within `reach` world units:
## the nearest whose body (RADIUS and `grace` more) the line passes, at a height a shot reaches; null for none.
func on_line(who, players: Array, dir: Vector2, reach: float, grace: float):
	var at: Vector3 = who.position
	var way := dir.normalized() if dir.length() > 0.01 else Vector2.ZERO
	if way == Vector2.ZERO:
		return null
	var best = null
	var best_d := INF
	for p in players:
		if p == who or p.is_dead():
			continue
		var pos: Vector3 = p.position
		if pos.y + HEIGHT < at.y - 0.5 or pos.y > at.y + HEIGHT:
			continue
		var off := Vector2(pos.x - at.x, pos.z - at.z)
		var along := off.dot(way)
		if along < 0.0 or along - RADIUS > reach or along >= best_d or absf(off.cross(way)) > RADIUS + grace:
			continue
		best = p
		best_d = along
	return best


## Whether the blows of `who` and `other` at each other are of their duel (Duels).
func dueling(who, other) -> bool:
	return duels != null and duels.fighting(_id(who), _id(other), _now())


## Whether `who` and `other` are in a fight now: in their duel, or both tagged by blows of players. Only then does a
## working tool strike a player (ActionsFight.strike), so work beside others wounds nobody.
func in_fight(who, other) -> bool:
	return dueling(who, other) or tag_left(_id(who)) > 0.0 and tag_left(_id(other)) > 0.0


## `who` hits `other` with `power` (that of weapon `item`, "" a bare hand) from world point `from`: when they may
## (why_not; else a word to `who`), `other` loses `pvp_damage` × power health, less what their raised shield takes of it
## (Guards), is thrown back and hears who hit them; both are tagged; `who` loses their protection. Whether
## the blow landed.
func strike(who, other, power: int, from: Vector3, item := "") -> bool:
	var no := why_not(who, other)
	if not no.is_empty():
		if not no.get("quiet", false):
			who.nag("pvp", no.why)
		return false
	var a := _id(who)
	var b := _id(other)
	var duel := dueling(who, other)
	if not duel:
		drop_shield(who)
		if give_up(a):
			who.nag("pvp_brave", "[you_attacked_newcomer_protection_is]")
	var damage := float(maxi(1, power)) * float(rules.pvp_damage if rules != null else 4)
	var kept: float = guards.take(other, from) if guards != null else 0.0
	damage *= 1.0 - kept
	if duel:
		damage = duels.blow(who, other, damage, [who, other])
	var name := str(who.get("player_name")) if who.get("player_name") != null else ""
	if damage > 0.0:
		other.vitals.wound(damage, "player:" + name)
		struck.emit(other, from, damage, item)
	var away := Vector2(other.position.x - from.x, other.position.z - from.z)
	if away.length() > 0.01:
		other.body.knock(away, KNOCK * (1.0 - kept), HOP * (1.0 - kept))
	if duel:
		return true
	other.nag("pvp_hit", Lang.line("[you_were_hit_by_player]", [name]) if name != "" else "[you_were_hit]")
	for id in [a, b]:
		if tag_left(id) <= 0.0:
			var p = who if id == a else other
			p.nag("pvp_tag", Lang.line("[fight_for_s_you_cant]", [ceili(tag_time())]))
		tags[id] = tag_time()
	hit.emit(who, other, damage, item)
	return true


## `delta` seconds of play: the living players' time played goes on, the fights' tags and
## the protection of those back to life run out, and a tagged player stepping where no
## fight is let in (_shut) is put back where they last stood out of it.
func step(delta: float, players: Array) -> void:
	for p in players:
		var id := _id(p)
		if p.is_dead():
			tags.erase(id)
			shields.erase(id)
			continue
		played[id] = float(played.get(id, 0.0)) + delta
		if shields.has(id):
			shields[id] = float(shields[id]) - delta
			if shields[id] <= 0.0:
				shields.erase(id)
		if not tags.has(id):
			_out.erase(id)
			continue
		tags[id] = float(tags[id]) - delta
		if tags[id] <= 0.0:
			tags.erase(id)
			_out.erase(id)
			continue
		var shut := _shut(p.position, tags[id])
		if shut == "":
			_out[id] = p.position
			continue
		var back: Variant = _out.get(id)
		if back != null and _shut(back, tags[id]) == "":
			p.teleport(back)
			p.nag("pvp_flee", shut)


## Why one whose fight goes on `left` seconds more may not stand at world point `at`, in words, "" when they may:
## the peaceful circle, or (mode "land") a claim whose owner lets nobody else hit.
func _shut(at: Vector3, left: float) -> String:
	if peace != null and peace.holds(at):
		return Lang.line("[fight_for_s_no_circle]", [ceili(left)])
	if territory == null or mode() != "land":
		return ""
	var claim: Dictionary = territory.claim_at(_cell(at))
	return Lang.line("[fight_for_s_more_you]", [ceili(left), territory.title_of(claim)]) if closed(claim) else ""


## Whether claim `claim` is closed to fights: its owner lets the others not hit players.
func closed(claim: Dictionary) -> bool:
	if claim.is_empty() or territory == null:
		return false
	return int(territory.rights_of(claim.by)[1]) & (1 << Territory.ACTIONS.find("hit_players")) == 0


## What a client is told of fighting: [mode, whole minutes of protection left, whole
## seconds of the fight left, whole seconds of the protection after coming back to life
## left] (so it changes once a minute, and once a second in a fight or just after a death).
func view(id: int) -> Array:
	return [mode(), ceili(protection_left(id) / 60.0), ceili(tag_left(id)), ceili(shield_left(id))]


func to_dict() -> Dictionary:
	var p := {}
	for id: int in played:
		p[str(id)] = snappedf(float(played[id]), 0.1)
	return {"played": p, "brave": brave.keys().map(func(id: int) -> int: return id)}


func from_dict(d: Dictionary) -> void:
	played.clear()
	brave.clear()
	var p: Variant = d.get("played", {})
	if p is Dictionary:
		for k in p:
			played[int(k)] = float(p[k])
	var b: Variant = d.get("brave", [])
	if b is Array:
		for id in b:
			brave[int(id)] = true


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## The seconds a fight's tag holds after a blow.
func tag_time() -> float:
	return float(rules.fight_tag) if rules != null else 45.0


static func _id(who) -> int:
	var id: Variant = who.get("id")
	return id if id is int else 0


static func _cell(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / WorldData.CELL), floori(p.y / WorldData.CELL + 0.01), floori(p.z / WorldData.CELL))
