extends RefCounted
## Work in a group (decision 210, queue 2в item 9): a player near another one's long work
## (felling a tree, digging, building by the blueprint, a job at a station) joins it with
## the action button, which then says the same word (`join`, Protocol.CREW_JOIN); the work
## then goes PACE times faster: ×2.2 for two, ×3.3 for three, up to ×5.5 for five. The one who
## began it leads: their swings come back that much shorter (Requests asks `worked`), their
## station's job runs that much faster (Character.crew_pace, Workshop._haste). Each helper
## needs the tool of the work in the hand (an axe, a shovel or a pickaxe; nothing to build
## or at a station), pays their own stamina and the tool's wear at each of the lead's
## swings and learns the skill of the work; what the work gives goes as it always does. A
## helper's figure swings with the lead (`helped`, Protocol.CREW_SWING). The help ends when
## the helper presses the button again or does other work (Requests), when the lead stops,
## when the tree is down (`finish`), or when the helper is too tired, lacks the tool, or is
## out of reach of the work. A rule of the server: it takes the one acting as `who` and
## tells what changed by its signals.

const Tools := preload("res://src/shared/content/tools.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const Items := preload("res://src/shared/content/items.gd")

## The works a group may share.
const KINDS := ["chop", "dig", "build", "craft"]
## How many times faster the work goes for one, two, … five at it: each one at it works 1.1 times
## as fast as alone (the user's ask, 2026-12-16: joining beats each felling on their own).
const PACE := [1.0, 2.2, 3.3, 4.4, 5.5]
## The farthest a helper may be from the work's point, in cells (the button shows within
## it; the help ends past it and SLACK).
const REACH := 4.0
const SLACK := 1.0
## Seconds past the end of the lead's last swing that they still count as at the work.
const LINGER := 1.5
## Seconds between two motions of a helper's figure at a station.
const CRAFT_SWING := 0.8
const CELL := 0.5
## What a helper pays for each swing of the work (Vitals.COSTS) and the skill it trains.
const COSTS := {"chop": "chop", "dig": "dig", "build": "place", "craft": ""}
const ROLES := {"chop": "chop", "dig": "dig", "build": "build", "craft": "craft"}

## Helper `id`'s figure swings over `seconds` toward world point `at`: `kind` the work
## played ("" the tool's own, as the lead's swing; "reach" at a station).
signal helped(id: int, kind: String, seconds: float, at: Vector3)

## The work each player does now that others may join: id → {"kind", "at" (world units),
## "until" (session seconds it stops counting)}.
var works := {}
## Whom each helper helps: helper id → lead id.
var helps := {}
## Seconds a helper at a station has waited since its figure last moved: helper id → s.
var _motion := {}


## The players helping `lead_id` now, in the order they joined.
func helpers_of(lead_id: int) -> Array[int]:
	var out: Array[int] = []
	for h: int in helps:
		if helps[h] == lead_id:
			out.append(h)
	return out


## How many times faster the work of `lead_id` goes with the helpers it has now.
func pace_of(lead_id: int) -> float:
	return PACE[mini(helpers_of(lead_id).size(), PACE.size() - 1)]


## Whether lead `lead_id` has room for one more.
func has_room(lead_id: int) -> bool:
	return helpers_of(lead_id).size() < PACE.size() - 1


## `who` joins the work `lead` does now, or leaves it when helping it already (the same
## button). Refused when either is dead, `lead` does no shared work or helps another
## themself, `who` leads a group of their own, the group is full (PACE), the work is out
## of REACH or the hand lacks its tool.
func join(who, lead, now: float) -> bool:
	if lead != null and helps.get(who.id, 0) == lead.id:
		return leave(who)
	if lead == null or lead == who or who.is_dead() or lead.is_dead() or helps.has(lead.id) \
			or not helpers_of(who.id).is_empty():
		return false
	var w: Dictionary = works.get(lead.id, {})
	if w.is_empty() or float(w.until) < now or not has_room(lead.id) or not near(who, w.at, REACH):
		return false
	if not _tool_fits(who, w.kind):
		who.nag("tool", "[you_need_the_tool_of_this_work]")
		return false
	helps[who.id] = lead.id
	_motion.erase(who.id)
	return true


## `who` stops helping. False when they helped nobody.
func leave(who) -> bool:
	_motion.erase(who.id)
	return helps.erase(who.id)


## The group of `lead_id` breaks up: its work is done (a tree down).
func finish(lead_id: int) -> void:
	works.erase(lead_id)
	for h in helpers_of(lead_id):
		helps.erase(h)
		_motion.erase(h)


## Lead `lead` swung at work `kind` toward `at` (world units) for `seconds` at `now`
## (`players`: the session's): each helper near with the tool and the stamina for it pays
## and learns, its figure swings along (`helped`); the rest leave. What a helper learns: the swing's seconds, or `taught`
## points when given (0 and more: a block built teaches by the piece, Plans._built_swing). How many times faster
## the swing goes (PACE of those who paid, the lead with them).
func worked(lead, kind: String, at: Vector3, seconds: float, now: float, players: Array, taught := -1.0) -> float:
	if not kind in KINDS:
		return 1.0
	var pace := 1.0
	works[lead.id] = {"kind": kind, "at": at, "until": now + seconds + LINGER}
	var paid: Array = []
	for h: int in helpers_of(lead.id):
		var helper = _of(players, h)
		if helper == null or not _keeps_on(helper, kind, at) or not _pay(helper, kind, taught if taught >= 0.0 else seconds):
			helps.erase(h)
			continue
		paid.append(helper)
	pace = PACE[mini(paid.size(), PACE.size() - 1)]
	for helper in paid:
		helped.emit(helper.id, "", seconds / pace, at)
	return pace


## Once a step: the jobs at stations become works to join (their station's middle, while the
## job is worked on), works not swung at for LINGER end, helpers out of reach of their work,
## dead or gone leave; those at a station learn and move along every CRAFT_SWING; each
## lead's `crew_pace` is its station's pace now (1 for none).
func step(players: Array, workshops: Array, placed, now: float, delta: float) -> void:
	for i in players.size():
		var lead = players[i]
		var id := _id(lead)
		if id == 0:
			continue
		var at := _station_at(workshops[i], placed) if i < workshops.size() and not lead.is_dead() else Vector3.INF
		if at.is_finite():
			works[id] = {"kind": "craft", "at": at, "until": now + LINGER}
		elif works.get(id, {}).get("kind", "") == "craft":
			works.erase(id)
	for id: int in works.keys():
		if float(works[id].until) < now or _of(players, id) == null:
			finish(id)
	for h: int in helps.keys():
		var helper = _of(players, h)
		var w: Dictionary = works.get(helps[h], {})
		if helper == null or w.is_empty() or not _keeps_on(helper, w.kind, w.at):
			helps.erase(h)
			_motion.erase(h)
			continue
		if w.kind == "craft":
			var role := _craft_role(_workshop_of(players, workshops, helps[h]))
			var sk = helper.get("skills")
			if sk != null and role != "":
				sk.gain(role, delta)
			_motion[h] = float(_motion.get(h, CRAFT_SWING)) + delta
			if _motion[h] >= CRAFT_SWING:
				_motion[h] = 0.0
				helped.emit(h, "reach", CRAFT_SWING, w.at)
	for lead in players:
		var id := _id(lead)
		var p: float = pace_of(id) if id != 0 and works.get(id, {}).get("kind", "") == "craft" else 1.0
		if lead.get("crew_pace") != null and lead.crew_pace != p:
			lead.crew_pace = p


## Whether `who` works in a group now: helps another or is helped (the book's article,
## Notice).
func involved(who) -> bool:
	var id := _id(who)
	return id != 0 and (helps.has(id) or not helpers_of(id).is_empty())


## A player left the world: their group breaks up, their help ends.
func forget(who) -> void:
	var id := _id(who)
	finish(id)
	helps.erase(id)
	_motion.erase(id)


## The works `who` may join now within REACH, nearest first: [[lead id, kind, at], …] (the
## player's own and those of groups full or of helpers left out).
func joinable(who, now: float) -> Array:
	var out := []
	for id: int in works:
		var w: Dictionary = works[id]
		if id == who.id or helps.has(id) or float(w.until) < now or not near(who, w.at, REACH):
			continue
		if not has_room(id) and helps.get(who.id, 0) != id:
			continue
		out.append([id, w.kind, w.at])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		return who.position.distance_squared_to(a[2]) < who.position.distance_squared_to(b[2]))
	return out


## Whether `who` stands within `cells` of world point `at` (over the ground: a tree's
## trunk cell may hang above the feet).
static func near(who, at: Vector3, cells: float) -> bool:
	return Vector2(at.x - who.position.x, at.z - who.position.z).length() <= cells * CELL \
		and absf(at.y - who.position.y) <= (cells + 2.0) * CELL


## Whether helper `who` may keep on at work `kind` at `at`: alive, near and with the tool.
func _keeps_on(who, kind: String, at: Vector3) -> bool:
	return not who.is_dead() and near(who, at, REACH + SLACK) and _tool_fits(who, kind)


## Whether the hand of `who` holds what work `kind` needs: an axe to fell, a shovel or a
## pickaxe to dig, nothing to build or at a station.
static func _tool_fits(who, kind: String) -> bool:
	return fits(who.tool(), kind)


## Whether tool `t` (Tools.of) is what work `kind` needs in the hand (see _tool_fits).
static func fits(t: Dictionary, kind: String) -> bool:
	match kind:
		"chop":
			return Tools.can_chop(t)
		"dig":
			return t.get("tool", "") in ["shovel", "pickaxe"]
	return true


## Helper `who` pays a swing at work `kind`: its stamina (none: false, with a
## word), the tool's wear, and learns `points` of the work's skill.
func _pay(who, kind: String, points: float) -> bool:
	var cost: String = COSTS[kind]
	if cost != "" and not who.act(cost, ROLES[kind]):
		return false
	if kind in ["chop", "dig"]:
		who.use_tool()
	var sk = who.get("skills")
	if sk != null:
		sk.gain(ROLES[kind], points)
	return true


## The middle of the station the first job of `workshop` is worked on at now (world
## units), INF when none: no job, a job waiting, paused, or one made by hand.
static func _station_at(workshop, placed) -> Vector3:
	if workshop == null or placed == null or workshop.paused or workshop.queue.jobs.is_empty() or workshop.waiting():
		return Vector3.INF
	var r := Crafting.get_recipe(workshop.queue.jobs[0].recipe)
	var station: String = r.get("at", "")
	if station == "":
		return Vector3.INF
	var p: Vector3 = workshop.who.position + Vector3(0.0, 0.5, 0.0)
	var reach: float = workshop.REACH
	var c := p / CELL
	var cells := reach / CELL
	var best := Vector3.INF
	for e: Dictionary in placed.near(Vector2i(floori(c.x - cells) - 1, floori(c.z - cells) - 1),
			Vector2i(floori(c.x + cells), floori(c.z + cells))):
		# What is laid into a station that keeps things goes on by itself: nobody works at it.
		if not e.lit or e.items != null:
			continue
		if e.item != station and not station in Items.get_item(e.item).get("serves", []):
			continue
		var at: Vector3 = placed.center(e)
		if at.distance_to(p) <= reach and (not best.is_finite() or at.distance_to(p) < best.distance_to(p)):
			best = at
	return best


## The skill the first job of `workshop` trains ("" none).
static func _craft_role(workshop) -> String:
	if workshop == null or workshop.queue.jobs.is_empty():
		return ""
	return workshop.role_of(Crafting.get_recipe(workshop.queue.jobs[0].recipe))


## The id of player `p`: 0 for one with none (a test's character, a bot's copy).
static func _id(p) -> int:
	var id: Variant = p.get("id")
	return id if id is int else 0


static func _of(players: Array, id: int):
	for p in players:
		if p.get("id") == id:
			return p
	return null


static func _workshop_of(players: Array, workshops: Array, id: int):
	for i in mini(players.size(), workshops.size()):
		if players[i].get("id") == id:
			return workshops[i]
	return null
