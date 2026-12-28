extends "res://src/server/player.gd"
## A rival the server plays in a duel (DuelBots, «Дуэль с ботом» of «Тестирование»): a player's body, bag and vitals with
## no connection, that walks, strikes and shoots by the same rules as a player (Body.step, WorldActions, Fights), so
## its blows cost and hurt as anyone's. How good it is comes from its level (LEVELS) alone: how late it sees
## what the other does, how often it strikes too early, how it aims, steps back and dodges. Its needs (hunger, cold,
## sleep) stand still while it is here, and it leaves no sack nor cross when a beast or lava ends it.

const DuelItems := preload("res://src/shared/content/items.gd")
const Fights := preload("res://src/shared/game/people/fights.gd")

## The levels, in the order of Duels.BOTS: `react` seconds it sees the other late; `gap` between two bouts of
## blows; `bout` blows in one; `early` the share of its blows begun out of reach; `aim` radians its shots go wide at most;
## `lead` the share of the other's walk its aim is ahead by; `pace` of a player's walk; `back` how often it steps back
## after a bout; `dodge` how often it gets out of the way of a weapon drawn or swung; `counter`
## how often a swing at it close by is answered with its own at once; `strong` how often it holds a blow
## on; `drawn` the share of a bow's draw it waits for.
const LEVELS := [
	{"react": 0.5, "gap": Vector2(1.1, 1.9), "bout": Vector2i(1, 1), "early": 0.45, "aim": 0.3, "lead": 0.0, "pace": 0.7,
		"back": 0.25, "dodge": 0.1, "counter": 0.0, "strong": 0.0, "drawn": 0.6},
	{"react": 0.3, "gap": Vector2(0.4, 0.8), "bout": Vector2i(1, 2), "early": 0.2, "aim": 0.14, "lead": 0.5, "pace": 0.88,
		"back": 0.6, "dodge": 0.4, "counter": 0.35, "strong": 0.2, "drawn": 0.85},
	{"react": 0.15, "gap": Vector2(0.12, 0.35), "bout": Vector2i(3, 4), "early": 0.05, "aim": 0.05, "lead": 1.0, "pace": 1.0,
		"back": 0.6, "dodge": 0.75, "counter": 0.8, "strong": 0.4, "drawn": 1.0},
]
## The share of its reach a blow is begun at, and how far out of reach (world units) one too early is.
const REACH := 0.8
const TOO_EARLY := 0.8
## How near and how far (world units) it keeps from the other with a weapon that shoots: a thrown spear, a sling or a bow.
const THROWS := Vector2(2.2, 4.5)
const SHOOTS := Vector2(3.5, 7.5)
## With such a weapon it takes its blade (`blade`) once the other is as near as x, and the other weapon again past y.
const CLOSE := Vector2(1.5, 2.8)
## The share of its health under which it binds its wounds, once in a duel, the distance it gets off to first,
## the longest it tries to, and the seconds it stands doing it; it begins only with the other out of reach by
## HEAL_FROM and leaves it for later when they come up.
const HEAL_FROM := 2.0
const HURT := 0.35
const HEAL_OFF := 3.0
const HEAL_TRY := 1.8
const HEAL_TIME := 0.9
## The nearest it waits for the first blow.
const WAIT_OFF := 2.6
## Seconds of a step back, aside, out of the way; and those a way round something in the way is kept.
const BACK := Vector2(0.45, 0.9)
const DODGE := 0.4
const ROUND := 0.8
## The turns (radians) it tries when the way it wants is shut, the nearest first.
const TURNS := [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]
## How far ahead (cells) it looks for ground to walk on, and what it goes down at most.
const AHEAD := 1.1
const DOWN := 2
## No ground to stand on (floor_at).
const NO_FLOOR := -(1 << 20)

var session
## The other in the duel (a player).
var rival
var level := 0
## The weapon it fights with, "" its fists, and its medicine.
var arm := ""
var medicine := ""
## The blade it takes when one with a weapon that shoots is come up to, "" for none.
var blade := ""
## What it shot that lies about, [chunk key, the drop]: gone with it (DuelBots).
var shots: Array = []
## What it does now ("" none: fights), and the seconds left of it.
var _mood := ""
var _mood_left := 0.0
var _side := 1.0
var _wait := 0.0
var _bout := 0
var _healed := false
var _healing := 0.0
## Holding a blow or a shot on: the seconds it holds yet (-1: it holds none).
var _hold := -1.0
var _held_for := 0.0
## Where the other was lately, [seconds, place], for the late eye (`react`).
var _saw: Array = []
var _saw_work := -1
var _saw_draw := false
var _dodge_in := -1.0
var _round := 0.0
var _round_left := 0.0
var _time := 0.0
var _count := 0


## Gets it ready against `r` in `s` (Session) as good as LEVELS[`l`]: a look of its own, `weapon` in its hand, `second` a blade for close by.
func arm_for(s, r, l: int, weapon: String, second := "") -> void:
	session = s
	rival = r
	level = clampi(l, 0, LEVELS.size() - 1)
	body.world = s.world
	body.clock = s.clock
	arm = weapon
	for need: String in ["hunger", "thirst", "cold", "fatigue", "illnesses"]:
		vitals.set(need, false)
	medicine = _medicine_found()
	if medicine != "":
		give(medicine, 1)
	if arm != "":
		_stock()
		blade = second if Tools.shoots(Tools.weapon(arm)) else ""
		if blade != "":
			give(blade, 1)
		hands = [arm, ""]
	_side = 1.0 if Dice.unit() < 0.5 else -1.0
	_wait = _roll(LEVELS[level].gap) * 0.5


## The medicine that works at once and is no food (a bandage), "" for none in the mods.
static func _medicine_found() -> String:
	for id: String in DuelItems.IDS:
		if DuelItems.heal(id) > 0.0 and DuelItems.food(id) <= 0.0 and DuelItems.drink(id) <= 0.0 and DuelItems.heal_time(id) <= 0.0:
			return id
	return ""


## Its weapon and what it shoots are always in its bag: a spear thrown is taken out anew.
func _stock() -> void:
	var t := Tools.weapon(arm)
	if inventory.count(arm) == 0:
		give(arm, 1)
	var ammo: String = t.get("ammo", "")
	if ammo != "" and inventory.count(ammo) < 2:
		give(ammo, 5)


## No sack, no cross, no word of it to anybody: DuelBots takes it away.
func die() -> void:
	death = {"cause": vitals.hurt_by}
	body.velocity_y = 0.0
	is_moving = false


## `delta` seconds of its duel (`began`: past the countdown).
func fight(delta: float, began: bool) -> void:
	if is_dead():
		return
	_time += delta
	_look()
	var way := _think(delta) if began else _get_ready()
	_walk(way, delta)


## The duel is over: it bows to the other.
func bow() -> void:
	is_moving = false
	draw_from = INF
	_face(_to(rival.position))
	Gestures.make(self, "bow", Time.get_ticks_msec() / 1000.0)


## Stands where it is for `delta` seconds, falling if it must (after the duel).
func rest(delta: float) -> void:
	if not is_dead():
		_walk(Vector2.ZERO, delta)


# --- What it sees ---------------------------------------------------------------------

## Notes where the other is, and a weapon drawn or swung close by: it may get out of the way, once its eye has seen it.
func _look() -> void:
	_saw.append([_time, rival.position])
	while _saw.size() > 2 and float(_saw[1][0]) <= _time - float(LEVELS[level].react):
		_saw.pop_front()
	var draws: bool = is_finite(rival.draw_from)
	var swung: bool = rival.work[2] != _saw_work and _saw_work >= 0
	if (draws and not _saw_draw or swung) and _dodge_in < 0.0 and Dice.unit() < float(LEVELS[level].dodge):
		var near := _to(rival.position).length() < Fights.STRIKE_REACH + 1.2
		if near or Tools.shoots(Tools.weapon(rival.held())):
			_dodge_in = float(LEVELS[level].react)
	if swung and _wait > 0.12 and _to(rival.position).length() < _blow_reach() + Fights.RADIUS and Dice.unit() < float(LEVELS[level].counter):
		# The other has just swung: a blow of its own before the next one.
		_wait = 0.12
		_dodge_in = -1.0
		if _mood != "heal":
			_mood = ""
	_saw_draw = draws
	_saw_work = rival.work[2]


## Where it believes the other to be: `react` seconds late.
func _rival_at() -> Vector3:
	return _saw[0][1]


## The other's walk (world units a second) as it was seen.
func _rival_walk() -> Vector3:
	var past: float = float(_saw[-1][0]) - float(_saw[0][0])
	return (_saw[-1][1] - _saw[0][1]) / past if past > 0.05 else Vector3.ZERO


func _to(p: Vector3) -> Vector2:
	return Vector2(p.x - at.x, p.z - at.z)


# --- What it does -----------------------------------------------------------------------

## Before the first blow: faces the other, a few steps off.
func _get_ready() -> Vector2:
	var to := _to(rival.position)
	_face(to)
	return -to.normalized() * 0.6 if to.length() < WAIT_OFF else Vector2.ZERO


## The way the body walks this step (its length the share of the pace), after what the hands do.
func _think(delta: float) -> Vector2:
	var l: Dictionary = LEVELS[level]
	var to := _to(_rival_at())
	var far := maxf(0.0, to.length() - Fights.RADIUS)
	var dir := to.normalized() if to.length() > 0.01 else Vector2(facing).normalized()
	_wait -= delta
	_mood_left -= delta
	if (_mood_left <= 0.0 or _wait <= 0.0 and _mood != "dodge") and _mood in ["back", "side", "dodge"]:
		_mood = ""
	if _dodge_in >= 0.0:
		_dodge_in -= delta
		if _dodge_in < 0.0 and _mood == "" and _hold < 0.0 and _wait > 0.0 and _bout <= 0:
			_go("dodge", DODGE)
	var hurts := float(vitals.health) < float(vitals.most) * HURT
	if hurts and not _healed and medicine != "" and _hold < 0.0 and far > HEAL_FROM:
		_healed = true
		_mood = "heal"
		_mood_left = HEAL_TRY
		_healing = HEAL_TIME
	var pace: float = l.pace
	match _mood:
		"heal":
			return _heal(delta, dir, far)
		"back":
			return (-dir + dir.orthogonal() * _side * 0.4).normalized() * pace
		"dodge":
			return (dir.orthogonal() * _side - dir * 0.5).normalized()
		"side":
			return (dir.orthogonal() * _side + dir * (0.3 if far > 1.6 else -0.3)).normalized() * pace * 0.8
	if arm != "" and Tools.shoots(Tools.weapon(arm)) and not _hand_to_hand(far):
		return _shoot(delta, dir, far) * pace
	return _strike(delta, dir, far) * pace


## Whether it fights with its blade now though its weapon shoots (CLOSE): never on the lowest level.
func _hand_to_hand(far: float) -> bool:
	if blade == "" or level == 0:
		return false
	var on: bool = hands[0] == blade
	if on == (far < (CLOSE.y if on else CLOSE.x)):
		return on
	if _hold >= 0.0:
		session.actions.draw(self, false)
		_hold = -1.0
	hands = [arm if on else blade, ""]
	_bout = 0
	_wait = minf(_wait, 0.25)
	return not on


func _go(mood: String, seconds: float) -> void:
	_mood = mood
	_mood_left = seconds
	if Dice.unit() < 0.4:
		_side = -_side


## Gets off from the other, then stands and binds its wounds.
func _heal(delta: float, dir: Vector2, far: float) -> Vector2:
	if far < Fights.STRIKE_REACH * REACH:
		# Come up to: no time for it now.
		_healed = false
		_mood = ""
		hands = [arm, ""]
		return Vector2.ZERO
	if far < HEAL_OFF and _mood_left > 0.0:
		return -dir
	if _healing == HEAL_TIME:
		hands = [medicine, ""]
	_healing -= delta
	if _healing > 0.0:
		_face(dir)
		return Vector2.ZERO
	for i in inventory.slots.size():
		if inventory.slots[i] != null and inventory.slots[i][0] == medicine:
			eat(i)
			break
	hands = [arm, ""]
	_mood = ""
	_mood_left = 0.0
	return Vector2.ZERO


## Fights close by: comes up, strikes a bout of blows, steps back or round the other.
func _strike(delta: float, dir: Vector2, far: float) -> Vector2:
	var l: Dictionary = LEVELS[level]
	if _hold >= 0.0:
		# A blow held on: it comes up with the blade drawn and lets it go in reach (sooner when the other is there
		# already), or once it held long enough.
		_held_for += delta
		var pressed: bool = level > 0 and far <= _blow_reach() * REACH and _held_for > float(l.react)
		if pressed or _held_for >= _hold and (far <= _blow_reach() * REACH or _held_for > _hold + 1.0):
			_blow(dir)
		return dir if far > _blow_reach() * 0.5 else Vector2.ZERO
	var reach := _blow_reach() * REACH
	if _wait <= 0.0:
		if _bout <= 0:
			_bout = l.bout.x + Dice.below(l.bout.y - l.bout.x + 1)
			if held() != "" and far > reach + 0.5 and Dice.unit() < float(l.strong):
				_hold = Tools.draw_time(Tools.weapon(held())) * lerpf(0.5, 1.0, Dice.unit())
				_held_for = 0.0
				_bout = 1
				session.actions.draw(self, true)
				return dir
		if far <= reach or far <= _blow_reach() + TOO_EARLY and Dice.unit() < float(l.early) * delta * 4.0:
			_blow(dir)
		return dir if far > reach * 0.6 else Vector2.ZERO
	# Between two bouts it goes round the other, just out of reach.
	var off := _blow_reach() + 0.5
	var pull := clampf((far - off) / 0.8, -1.0, 1.0)
	return (dir * pull + dir.orthogonal() * _side * (0.35 if level == 0 else 0.8)).limit_length(1.0)


## How far its own blow reaches with what it holds (Tools.blow_reach).
func _blow_reach() -> float:
	return Tools.blow_reach(held())


## One blow along `dir`, then the next of the bout, or a pause and a step back.
func _blow(dir: Vector2) -> void:
	var l: Dictionary = LEVELS[level]
	_face(dir)
	_hold = -1.0
	var done: Dictionary = session.actions.strike(self)
	if done.is_empty():
		done = session.actions.swing_air(self, Vector3.INF)
	_worked(done)
	_bout -= 1
	_wait = float(done.get("swing", 0.3)) + 0.08
	if _bout <= 0:
		_wait += _roll(l.gap)
		if Dice.unit() < float(l.back):
			_go("back", _roll(BACK))
		else:
			_go("side", _roll(BACK))


## Fights from afar: keeps its distance, draws, aims and lets go.
func _shoot(delta: float, dir: Vector2, far: float) -> Vector2:
	var l: Dictionary = LEVELS[level]
	var t := Tools.weapon(arm)
	var keep := THROWS if str(t.get("ammo", "")) == "" else SHOOTS
	var clear := _clear_to(_rival_at())
	var move := dir.orthogonal() * _side * (0.25 if level == 0 else 0.6)
	if far > keep.y or not clear:
		move = dir
	elif far < keep.x and (level > 0 or far < keep.x * 0.4):
		move = (-dir + move * 0.6).normalized()
	if _hold >= 0.0:
		_held_for += delta
		_face(dir)
		if _held_for >= _hold and clear or _held_for > _hold + 2.0:
			_loose()
		# A steady hand: slower with the weapon drawn.
		return move * 0.45
	if _wait <= 0.0 and clear and far <= keep.y + 1.0:
		_stock()
		if session.actions.draw(self, true):
			_hold = Tools.draw_time(t) * float(l.drawn)
			_held_for = 0.0
	return move


func _loose() -> void:
	var l: Dictionary = LEVELS[level]
	_hold = -1.0
	var aim := _rival_at()
	var flies: float = aim.distance_to(at) / session.actions.SHOT_SPEED
	aim += _rival_walk() * float(l.lead) * (float(l.react) + flies)
	var to := _to(aim).rotated((Dice.unit() * 2.0 - 1.0) * float(l.aim))
	_face(to)
	_stock()
	var done: Dictionary = session.actions.shoot(self, Vector3(at.x + to.x, aim.y + 0.6, at.z + to.y))
	_worked(done)
	if done.has("shot"):
		_note_shot(done.shot)
	_wait = float(done.get("swing", 0.6)) + _roll(l.gap) * 0.6
	if Dice.unit() < float(l.dodge):
		_go("side", _roll(BACK))


## What it just shot lies at the end of `shot` (ActionsFight.shoot): remembered, so it goes with it.
func _note_shot(shot: Array) -> void:
	var to: Vector3 = shot[2]
	var key := WorldData.chunk_key(floori(to.x / CELL), floori(to.z / CELL))
	var there: Array = session.world.drops.get(key, [])
	for i in range(there.size() - 1, -1, -1):
		if there[i][0] == shot[0] and there[i][1].distance_to(to) < 0.01:
			shots.append([key, there[i]])
			return


## Shows the others the work `done` of its hands (Player.work), as a client tells its own.
func _worked(done: Dictionary) -> void:
	if not done.has("work"):
		return
	_count += 1
	var anim := str(DuelItems.get_item(held()).get("anim", "")) if held() != "" else ""
	work = [anim if anim != "" else "reach", float(done.get("time", 0.0)), _count, done.get("at", Vector3.INF)]
	work_since = Time.get_ticks_msec() / 1000.0


static func _roll(span: Vector2) -> float:
	return lerpf(span.x, span.y, Dice.unit())


# --- The body ------------------------------------------------------------------------------

## Turns the body towards `to` (x, z), one of 8 ways.
func _face(to: Vector2) -> void:
	if to.length() > 0.001:
		var d := to.normalized()
		facing = Vector2i(roundi(d.x), roundi(d.y))


## Whether nothing solid stands between its chest and that of one at `p`: a shot would get there.
func _clear_to(p: Vector3) -> bool:
	var from := at + Vector3(0.0, 0.6, 0.0)
	var to := p + Vector3(0.0, 0.6, 0.0)
	var n := maxi(1, ceili(from.distance_to(to) / (CELL * 0.5)))
	for i in range(1, n):
		var c := Vector3i((from.lerp(to, float(i) / n) / CELL).floor())
		var m: int = session.world.get_cell(c.x, c.y, c.z)
		if Mat.is_solid(m) and m != Mat.LEAVES:
			return false
	return true


## The level one coming from level `y` stands on in column (x, z): a step up at most, DOWN down, dry, with room for
## the body; NO_FLOOR for none.
static func floor_at(world, x: int, z: int, y: int) -> int:
	for up: int in range(1, -DOWN - 1, -1):
		var f := y + up
		var under: int = world.get_cell(x, f - 1, z)
		if not Mat.is_solid(under) or under == Mat.LEAVES:
			continue
		for k in 2:
			var m: int = world.get_cell(x, f + k, z)
			if Mat.is_solid(m) or m == Mat.WATER:
				return NO_FLOOR
		return f
	return NO_FLOOR


## The way nearest to `dir` that has ground to walk on; `dir` itself where none has.
func _open_way(dir: Vector2) -> Vector2:
	var p := at / CELL
	for turn: float in TURNS:
		var d := dir.rotated(turn * _side)
		var to := Vector2(p.x, p.z) + d.normalized() * AHEAD
		if floor_at(session.world, floori(to.x), floori(to.y), feet_cell.y) > NO_FLOOR:
			return d
	return dir


## Moves the body along `dir` (its length the share of the pace) for `delta` seconds by the world's rules, as a client
## moves its own (Body.step): round what is in the way, up a step it bumps into with a jump.
func _walk(dir: Vector2, delta: float) -> void:
	_round_left -= delta
	if dir.length() > 0.05:
		dir = dir.rotated(_round) if _round_left > 0.0 else dir
		dir = _open_way(dir)
	body.move_input = dir
	var was := at
	var left := minf(delta, 0.25)
	while left > 0.0:
		var dt := minf(left, BodyScript.STEP_MOST)
		left -= dt
		var jump: bool = dir != Vector2.ZERO and body.on_ground and body.bumped.is_finite()
		at = body.step(at, dt, jump)
	if dir.length() > 0.3 and _round_left <= 0.0 and at.distance_to(was) < 0.15 * CELL * delta * BodyScript.SPEED:
		# Something no cell tells of is in the way (a trunk, a fence): round it for a while.
		_round = _side * 1.3
		_round_left = ROUND
		_side = -_side
	feet_cell = Vector3i(floori(at.x / CELL), BodyScript.level_at(at), floori(at.z / CELL))
	on_ground = body.on_ground
	is_moving = dir.length() > 0.05
	stick = clampf(dir.length(), 0.0, 1.0)
	if is_moving and _hold < 0.0:
		# It keeps its eyes on the other when close; else it looks where it goes.
		var to := _to(rival.position)
		_face(to if to.length() < 4.0 and _mood != "heal" else dir)
