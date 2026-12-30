extends "res://src/shared/game/beasts/wildlife_dog.gd"
## Wildlife, a dog that drives the flock home (decision 404, backlog 2аг line 20): a species whose `drives` is over 0. Told to
## (ActionsTame.ask "drive"), it runs round behind the farthest of its owner's kept animals about, barks and drives them on; they
## go in a bunch, those ahead slower, and one that stops to graze is fetched. Each goes to where it last lived by a feeder
## (Yard.home_of_kept) and stays there. A shut wicket or gate on the way the dog pushes open, and once the last is through it
## swings to again (Gates.behind). The ways are looked for from the yard outwards, a few cells a tick (DriveWay).

const Drive := preload("res://src/shared/game/beasts/drive.gd")
const DriveWay := preload("res://src/shared/game/beasts/drive_way.gd")

## Seconds a drive lasts at most, and those without a step nearer home that end it.
const DRIVE_TIME := 240.0
const DRIVE_STALLS := 25.0
## Cells of the ways looked at in a tick.
const DRIVE_LOOKS := 24
## How near (world units) the dog gets one up, or one that walks by; how near it presses them on.
const ROUSES := 4.0
const ROUSED_BY := 1.8
const PRESSES := 3.2
## The share of its speed one goes at: pressed, on its own, and when it is AHEAD_BY farther on than the last.
const DRIVEN := 0.62
const DRIVEN_ALONE := 0.4
const DRIVEN_AHEAD := 0.22
const AHEAD_BY := 3.5
## Seconds between two thoughts of one that is driven, away from the gates.
const DRIVEN_THINK := 0.3
## How far behind the last one the dog runs, how far to its sides, and the seconds from one side to the other.
const BEHIND := 1.7
const WEAVES := 1.6
const WEAVE_TIME := 2.6
## Another counts as the last one once it is so much farther from home.
const LAST_BY := 2.0
## How often (seconds, on average) one of them stops for a mouthful, and for how long.
const DAWDLES := 14.0
const MOUTHFUL := 3.0
## How near (world units) the first of them is to a shut gate when the dog runs to it, and from how near it pushes it.
const GATE_NEAR := 5.0
const PUSHES := 1.5
## How far (world units) one pushed into a fence steps out of it at a thought.
const OUT_OF_FENCE := 0.12
## How near (world units) a gate they go through it one at a time, and how far one steps back for another.
const AT_GATE := 1.2
const GIVES_WAY := 0.4
## How near its spot in the yard one is home.
const HOME_NEAR := 2.5

## The flock dog `a` drove went through gate `e` of person number `by`: it may swing to.
signal drove_through(e: Dictionary, by: int)

var _drives: Array[Drive] = []


## Dog `a` drives home `flock` for `who`: animal -> the spot in its yard it is to live at.
func drive(a: Animal, flock: Dictionary, who) -> void:
	end_drive(a)
	var d := Drive.new()
	d.dog = a
	d.who = who
	d.left = DRIVE_TIME
	a.drive = d
	a.seeks = null
	a.way = null
	a.think = 0.0
	# One search for all that go to about the same place.
	var yards := []
	for b: Animal in flock:
		if b.drive != null:
			leave_drive(b)
		var yard: Variant = null
		for y: Array in yards:
			if _flat(y[0], flock[b]) < HOME_NEAR * 2.0:
				yard = y
		if yard == null:
			yard = [flock[b], []]
			yards.append(yard)
		yard[1].append(b)
	for y: Array in yards:
		var way := DriveWay.new(self, AiRules.SPECIES[y[1][0].kind], y[0], y[1], who)
		d.ways.append(way)
		for b: Animal in y[1]:
			b.drive = d
			b.still = false
			d.flock[b] = [flock[b], way, null]
	_drives.append(d)


## The drive of dog `a` is over: those not home stay where they are.
func end_drive(a: Animal) -> void:
	var d: Drive = a.drive
	if d == null or d.dog != a:
		return
	a.drive = null
	_drives.erase(d)
	for b: Animal in d.flock.keys():
		b.drive = null
		b.squeezes = false
		b.stay = b.pos
		b.target = b.pos
		kept_otherwise.emit(b)
	d.flock.clear()
	for e: Dictionary in d.gates.values():
		drove_through.emit(e, _number(d.who))


## Animal `b` is driven no more: told otherwise by its owner, or gone.
func leave_drive(b: Animal) -> void:
	var d: Drive = b.drive
	if d == null:
		return
	if d.dog == b:
		end_drive(b)
		return
	b.drive = null
	b.squeezes = false
	d.flock.erase(b)


func step_fares() -> void:
	super()
	for d in _drives.duplicate():
		if d.dog.gone:
			end_drive(d.dog)
			continue
		if d.ready:
			continue
		var looking := false
		for w in d.ways:
			if w.state == WayIn.LOOKING:
				w.look(DRIVE_LOOKS)
				looking = true
				break
		if not looking:
			_set_off(d)
		return


## The ways of drive `d` are known: each has its lane, or no way home.
func _set_off(d: Drive) -> void:
	d.ready = true
	for b: Animal in d.flock.keys():
		var f: Array = d.flock[b]
		f[2] = DriveWay.Lane.new(f[1], b.pos, f[0])
		if f[2].state != WayIn.OPEN:
			d.lost += 1
			b.stay = b.pos
			leave_drive(b)
			kept_otherwise.emit(b)
			continue
		d.gates.merge(f[2].gates_ahead())


func _dog(a: Animal, spec: Dictionary) -> void:
	if a.drive == null:
		super(a, spec)
		return
	var who = a.drive.who
	if Dogs.lies(a) or not who in people or who.is_dead() or a.drive.left <= 0.0:
		_drive_over(a)
		super(a, spec)
		return
	if _dog_fights(a, spec, who):
		return
	_drive_on(a, who)


func _live(a: Animal, spec: Dictionary, dt: float) -> void:
	super(a, spec, dt)
	if a.drive != null and a.drive.dog == a:
		a.drive.left -= dt
		a.drive.stalled += dt


## Dog `a` tells who sent it how it went and is through with it.
func _drive_over(a: Animal) -> void:
	var d: Drive = a.drive
	var left: int = d.lost + d.flock.size()
	end_drive(a)
	if left > 0:
		d.who.say(Lang.line("[dog_drove_some]", [Bonds.called(a), d.home, left]))
	elif d.home > 0:
		d.who.say(Lang.line("[dog_drove_home]", [Bonds.called(a), d.home]))


## A thought of dog `a` at its drive.
func _drive_on(a: Animal, who) -> void:
	var d: Drive = a.drive
	a.think = WAY_THINK
	a.cause = "drive"
	a.idle = 0.0
	var seen := a.near
	var most := -INF
	var sum := 0.0
	var next: Animal = null
	for b: Animal in d.flock.keys():
		if b.gone or b.owner != a.owner or b.rider != 0:
			leave_drive(b)
			continue
		seen = seen or b.near
		var far: float = d.flock[b][1].far(b.pos) if d.ready else _flat(b.pos, d.flock[b][0])
		if is_inf(far):
			far = _flat(b.pos, d.flock[b][0])
		sum += far
		if far > most:
			most = far
			next = b
		if b == d.last:
			d.last_far = far
	if d.flock.is_empty():
		_drive_over(a)
		return
	if d.ready and not seen:
		# Nobody sees them: they are home.
		for b: Animal in d.flock.keys():
			b.pos = d.flock[b][0]
			_home(d, b)
		_drive_over(a)
		return
	if sum < d.least - 0.5:
		d.least = sum
		d.stalled = 0.0
	if d.stalled > DRIVE_STALLS:
		_drive_over(a)
		return
	if d.last == null or not d.flock.has(d.last) or most > d.last_far + LAST_BY:
		if d.last != next:
			d.side = 1.0 if rng.randf() < 0.5 else -1.0
		d.last = next
		d.last_far = most
	if d.ready and _pushes_gate(a, d, who):
		return
	if d.ready and not d.gates.is_empty() and d.flock.values().all(func(f: Array) -> bool: return f[2].gates_ahead().is_empty()):
		# The last is through the gate: it goes on by itself, and the dog to its owner before it swings to.
		_heel(a, AiRules.SPECIES[a.kind], who)
		return
	_drives_behind(a, d)


## Dog `a` runs to a shut gate the first of its flock comes to and pushes it open: true while it does.
func _pushes_gate(a: Animal, d: Drive, who) -> bool:
	if d.gate.is_empty():
		for e: Dictionary in d.gates.values():
			if e.open or not is_same(placed.by_key(e.key, e.item), e):
				continue
			var mid := Placed.center(e)
			for b: Animal in d.up:
				if d.flock.has(b) and _flat(b.pos, mid) < GATE_NEAR and d.flock[b][2].gates_ahead().has(e.key):
					d.gate = e
	if d.gate.is_empty():
		return false
	if d.gate.open or not is_same(placed.by_key(d.gate.key, d.gate.item), d.gate):
		d.gate = {}
		return false
	var at := Placed.center(d.gate)
	if _flat(a.pos, at) < PUSHES:
		placed.swing(who, d.gate)
		_face_at(a, at)
		if not d.gate.open:
			# The land does not let them.
			d.gates.erase(d.gate.key)
		d.gate = {}
		return true
	if not _round_to(a, at, true):
		_trot_to(a, at, true)
	return true


## Dog `a` runs round behind the last of its flock and from side to side there, barking.
func _drives_behind(a: Animal, d: Drive) -> void:
	var b: Animal = d.last
	var off := _flat(a.pos, b.pos)
	for o: Animal in d.flock:
		if d.ready and not d.up.has(o) and _flat(a.pos, o.pos) < ROUSES:
			d.up[o] = true
			o.idle = 0.0
			o.think = 0.0
	if off < PRESSES * 1.3 and a.bark_wait <= 0.0:
		_bark(a, null)
	var home: Vector3 = d.flock[b][2].heading() if d.flock[b][2] != null else d.flock[b][0]
	var way := Vector2(home.x - b.pos.x, home.z - b.pos.z).normalized()
	var across := Vector2(-way.y, way.x)
	var from := Vector2(a.pos.x - b.pos.x, a.pos.z - b.pos.z)
	var to: Vector2
	if from.dot(way) > -0.3:
		# Round it, not through the flock.
		var side := signf(from.dot(across)) if absf(from.dot(across)) > 0.4 else d.side
		to = across * side * BEHIND * 1.5 - way * BEHIND * 0.8
	else:
		to = -way * BEHIND + across * sin(d.left / WEAVE_TIME * PI) * WEAVES
	var at := b.pos + Vector3(to.x, 0.0, to.y)
	if walks_to(b, at) <= 0.0:
		at = b.pos - Vector3(way.x, 0.0, way.y) * BEHIND * 0.6
	var runs := off > PRESSES
	if off > ROUSES and _round_to(a, at, runs):
		return
	_trot_to(a, at, runs)


## Animal `b` of drive `d` is in its yard: it lives there from now on.
func _home(d: Drive, b: Animal) -> void:
	var spot: Vector3 = d.flock[b][0]
	leave_drive(b)
	d.home += 1
	b.stay = spot
	b.state = "wander"
	b.idle = 0.0
	b.target = roomy(b, spot + Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)))
	kept_otherwise.emit(b)


func _keep_by_owner(a: Animal) -> void:
	var d: Drive = a.drive
	if d == null or d.dog == a:
		super(a)
		return
	a.cause = "driven"
	a.going = Vector3.INF
	var dog: Animal = d.dog
	var f: Array = d.flock[a]
	if not d.up.has(a):
		for o: Animal in d.up:
			if d.flock.has(o) and _flat(o.pos, a.pos) < ROUSED_BY:
				d.up[a] = true
				break
		if not d.up.has(a):
			a.state = "wander"
			a.target = a.pos
			return
	a.think = WAY_THINK if a.squeezes else DRIVEN_THINK
	var off := _flat(dog.pos, a.pos)
	if a.idle > 0.0:
		if off > PRESSES:
			return
		a.idle = 0.0
	if _flat(a.pos, f[0]) < HOME_NEAR and walks_to(a, f[0]) > 0.0:
		_home(d, a)
		return
	var lane = f[2]
	if a.state == "heel" and a.target == a.pos:
		# Stopped, by a fence or pushed off its way: on from where it stands.
		lane.anew(a.pos)
		if lane.state == WayIn.OPEN and _floor_for(a, AiRules.SPECIES[a.kind], a.pos.x, a.pos.z, a.pos.y) - a.pos.y > MAX_STEP:
			# The others pushed it into a fence: a step out of it to the side its way begins on.
			a.pos = a.pos.move_toward(Vector3(lane.first().x, a.pos.y, lane.first().z), OUT_OF_FENCE)
			a.looked = Vector3(INF, 0.0, INF)
	var to: Vector3 = lane.next(a.pos, f[0])
	if lane.state == WayIn.LOST:
		d.lost += 1
		a.stay = a.pos
		leave_drive(a)
		kept_otherwise.emit(a)
		return
	var ahead: float = d.last_far - f[1].far(a.pos)
	if off > PRESSES * 1.5 and ahead > 1.0 and rng.randf() < DRIVEN_THINK / DAWDLES:
		a.state = "wander"
		a.idle = MOUTHFUL
		a.target = a.pos
		return
	a.state = "heel"
	a.pace = DRIVEN if off < PRESSES else DRIVEN_AHEAD if ahead > AHEAD_BY else DRIVEN_ALONE
	a.squeezes = false
	for e: Dictionary in d.gates.values():
		a.squeezes = a.squeezes or e.open and _flat(Placed.center(e), a.pos) < AT_GATE
	var before: Variant = _goes_first(a, d)
	if before != null:
		# One at a time through the gate: it steps back for the one before it.
		var back: Vector3 = a.pos + (a.pos - before.pos).normalized() * GIVES_WAY
		a.target = Vector3(back.x, a.pos.y, back.z) if walks_to(a, back) > 0.0 else a.pos
		return
	# In a bunch and not in file: each keeps to a side of its own where the way is wide.
	var way := Vector2(to.x - a.pos.x, to.z - a.pos.z)
	if way.length() > 3.0:
		var step := way.normalized() * 2.0
		var beside := Vector2(-step.y, step.x) * 0.5 * (float(a.id % 5) - 2.0) * 0.5
		var at := a.pos + Vector3(step.x + beside.x, 0.0, step.y + beside.y)
		if walks_to(a, at) > 0.0:
			to = at
	a.target = Vector3(to.x, a.pos.y, to.z)


## The one of its flock that goes through the gate before animal `a`: nearer home and body to body with it at the gate; null for none.
func _goes_first(a: Animal, d: Drive) -> Variant:
	if not a.squeezes:
		return null
	var own: float = d.flock[a][1].far(a.pos)
	for o: Animal in d.flock:
		if o != a and d.up.has(o) and _flat(o.pos, a.pos) < a.radius + o.radius + 0.1:
			var far: float = d.flock[o][1].far(o.pos)
			if far < own or far == own and o.id < a.id:
				return o
	return null


## The floor a tame walker of `spec` come from height `from` stands on at a world point: under a roof too (_floor_for).
func level_for_tame(spec: Dictionary, x: float, z: float, from: float) -> float:
	var y := _floor(spec, x, z)
	if y - from <= MAX_STEP:
		return y
	var under := _under_roof(x, z, from)
	return y if under <= 0.0 else _fenced(under, x, z)


## The shut wicket or gate over cell `c` at height `from` that `who` may push open: theirs or their team's; {} for none.
func gate_on(c: Vector2i, from: float, who) -> Dictionary:
	if placed == null or world.blockers.is_empty():
		return {}
	var at := Vector3i(c.x, floori(from / CELL + 0.01), c.y)
	for e: Dictionary in placed.near(c, c):
		var item := Items.get_item(e.item)
		if e.cell.y != at.y or e.get("open", true) or not item.get("door", false) or not item.get("fence", false) or not placed.cells_of(e).has(at):
			continue
		var by := int(e.get("by", 0))
		return e if (by == 0 or _with(_number(who), by)) and placed.lets(who, e, "doors", true) else {}
	return {}
