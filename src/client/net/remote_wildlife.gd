extends RefCounted
## The client's copy of the animals (Wildlife), fed by the server's events
## (Protocol.ANIMAL, ANIMAL_GONE, SNAP, STEP, TRAIL, LIMP, TAME; Mirror): an Animal for each with the
## fields the views read (where it is, which way it faces, whether it flies, walks or
## leaps, its tint, its state for its voice), and the same signals (born, gone,
## stepped), so what draws them (Creatures), their shadows (FireShadows) and their
## voices (Voices) sees no difference. The animals think and move only on the server.
## Over a socket (`smooth`) their snapshots come about 10 times a second, unevenly, and
## from the server inside the game 20 times a second (Runner.LOCAL_TICK): each animal
## glides from where it is drawn to where the last one put it, over the time since the
## one before (glide, called by Creatures each frame), so it walks smoothly. That time is
## the frames' (`clock`), so a game slowed or stepped at a fixed rate glides the same.
## Whose the tame ones are and how they are kept comes with TAME (`tended`): the marks over
## them, their card and, in another's world, the action button's word read it (RemoteActions
## asks this copy for the animal ahead as the server asks its own, in_front).

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Tack := preload("res://src/shared/game/beasts/tack.gd")
const Wildlife := preload("res://src/shared/game/beasts/wildlife.gd")
const Bonds := preload("res://src/shared/game/beasts/bonds.gd")
const BeastWay := preload("res://src/shared/game/beasts/beast_way.gd")

## A snapshot farther than this (world units) from where the animal is drawn puts it
## there at once; a glide takes the time between two snapshots, within these bounds.
const GLIDE_MOST := 3.0
const GLIDE_SHORTEST := 0.05
const GLIDE_LONGEST := 0.3
## An animal is drawn as if a spring drew it after the way between the snapshots, so it starts, turns and stops softly and an
## uneven frame or a late snapshot does not jerk it: how stiff the spring is (a second; it lags about a snapshot behind), and
## how near and how slow it is at rest.
const FOLLOW := 12.0
const FOLLOWED := 0.002
const RESTS := 0.03
## A glide lasts this many times the usual time between snapshots, so one that comes a frame late finds the animal still
## going; how fast that usual time follows the last ones.
const GLIDE_SPARE := 1.25
const EACH_EASE := 0.25

## An animal as the client knows it (see Wildlife.Animal for what each field means).
class Animal:
	var id := 0
	var kind := ""
	var pos := Vector3.ZERO
	var lift := 0.0
	var facing := 1.0
	var flying := false
	var perched := false
	var moving := false
	var hop := 0.0
	var left := false
	var near := true
	var state := "wander"
	## Whether it is after the player of this game (Wildlife.after, Protocol.SNAP).
	var after_me := false
	var tint := 0
	var gone := false
	## Another took it whole, no body comes (Protocol.ANIMAL_GONE).
	var taken := false
	## Its body's half width and the blows it stands, from its species (in_front).
	var radius := 0.0
	var health := 0
	## Whose it is and how it is kept (Protocol.TAME, Yard.shown): its owner's number (-1 wild) and
	## name, whether it stays where it was told to, its food and its water in tenths (-1: it needs
	## none), what it wants ("food", "water", a "roof", "" nothing), whether it was stroked lately, how
	## far what it gives has grown in tenths (-1: it gives nothing) and the eggs it sits on are brooded or its next
	## young one is carried (-1: neither), and in how many days it dies of hunger (-1: it is not starving).
	var owner := -1
	var owner_name := ""
	var waits := false
	var food := -1
	var water := -1
	var wants := ""
	var stroked := false
	var gives := -1
	var broods := -1
	var dies := -1
	## What binds it to its owner (Bonds.shown), a wild one its trust alone: its trust 0..1, its nature and its name, the day
	## it is with its owner from (-1 not known), whether it was born to them, its parents' names.
	var trust := 0.0
	var nature := ""
	var name := ""
	var since_day := -1
	var born := false
	var mother := ""
	var father := ""
	## What it wears (Tack.look), and what its saddlebags hold where the player may reach into them (Protocol.PACK): an entry as
	## a chest's for the bag window, {} for none.
	var tack := 0
	var store := {}
	## The way it came by, as far back as the player's skill shows its trail (Protocol.TRAIL); null: none told.
	var way: BeastWay = null
	## Hurt so that it limps (Protocol.LIMP).
	var limps := false
	## The look of its wool or its udder (AiRules.wool_look; 0: it has it whole, or none to see).
	var wool := 0
	## The frame of its picture drawn (Creatures).
	var frame := 0
	## The server moved it since it was last drawn (Creatures puts its picture again).
	var fresh := true
	## The glide (see the top): from where, to where, when it began (seconds) and how
	## long it takes; the lift too.
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var lift_from := 0.0
	var lift_to := 0.0
	var since := 0.0
	var span := 0.0
	var gliding := false
	## How fast it is drawn going (world units a second), how fast the server moves it, and the usual time between its snapshots.
	var pace := Vector3.ZERO
	var pace_to := Vector3.ZERO
	var each := 0.0

	## Whether it sits on eggs now (not one that carries its young).
	func on_eggs() -> bool:
		return broods >= 0 and int(AiRules.SPECIES[kind].clutch) > 0

	## In its home, out of sight and out of reach.
	func inside() -> bool:
		return state == "den"

	## Off the ground, out of reach of those that walk; or in its home (state "den").
	func aloft() -> bool:
		return flying or perched or state == "den"


signal born(a: Animal)
signal gone(a: Animal)
signal stepped(a: Animal, at: Vector3, dir: Vector2, left: bool, size: float)
## Whose tame animal `a` is, or how it is kept, changed (TAME).
signal tended(a: Animal)
## The way wild beast `a` came by is told, or is another from its point numbered `from` on (TRAIL).
signal trailed(a: Animal, from: int)

var animals: Array[Animal] = []
var _by_id := {}
## The snapshots come over a socket (Main sets it): the animals glide between them. Over
## the loop of one's own world one comes every frame, and each is taken as it is.
var smooth := false
## Seconds of the frames glide was given (the glides' time; see the top).
var clock := 0.0
## What the animals near have in mind (Protocol.MINDS, the AI's debug; AiDebug draws it):
## id -> the entry Wildlife.mind made; empty while the debug is off.
var minds := {}


## What the animals near have in mind (Protocol.MINDS): the entries of Wildlife.mind.
func take_minds(list: Array) -> void:
	minds = {}
	for m in list:
		if m is Array and m.size() == MIND_SIZE and m[0] is int and m[1] is String and m[2] is String:
			minds[m[0]] = m


## How many fields an entry of Protocol.MINDS has (Wildlife.mind).
const MIND_SIZE := 18


## An animal came into the world: [id, kind, tint, position]. One with a number known
## already is the same animal told again (a snapshot after a join): nothing happens.
func take_born(args: Array) -> void:
	if args.size() != 4 or not (args[0] is int) or not (args[1] is String) or not (args[2] is int) \
			or not (args[3] is Vector3) or _by_id.has(args[0]) or not AiRules.SPECIES.has(args[1]):
		return
	var a := Animal.new()
	a.id = args[0]
	a.kind = args[1]
	a.tint = args[2]
	a.pos = args[3]
	a.to = args[3]
	a.since = clock
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	a.radius = Wildlife.radius(spec)
	a.health = spec.health
	animals.append(a)
	_by_id[a.id] = a
	born.emit(a)


## An animal left the world (Protocol.ANIMAL_GONE).
func take_gone(args: Array) -> void:
	if args.is_empty() or args.size() > 2 or not _by_id.has(args[0]):
		return
	var a: Animal = _by_id[args[0]]
	_by_id.erase(a.id)
	animals.erase(a)
	a.gone = true
	a.taken = args.size() == 2 and args[1] is bool and args[1]
	gone.emit(a)


## Whose a tame animal is and how it is kept (Protocol.TAME): [id, owner's number, their name, whether
## it stays, [food, water, what it wants, stroked, what it gives, what it broods or bears, when it dies of hunger, what it wears,
## what binds it to its owner (Bonds.shown)]].
func take_tame(args: Array) -> void:
	if args.size() != 5 or not _by_id.has(args[0]) or not (args[1] is int) or not (args[2] is String) \
			or not (args[3] is bool) or not (args[4] is Array):
		return
	var how: Array = args[4]
	if how.size() != 9 or not (how[0] is int) or not (how[1] is int) or not (how[2] is String) or not (how[3] is bool) \
			or not (how[4] is int) or not (how[5] is int) or not (how[6] is int) or not (how[7] is int) or not (how[8] is Array):
		return
	var a: Animal = _by_id[args[0]]
	if not Bonds.take(a, how[8]):
		return
	a.owner = args[1]
	a.owner_name = args[2].left(Wildlife.NAME_MOST)
	a.waits = args[3]
	a.food = clampi(how[0], -1, 10)
	a.water = clampi(how[1], -1, 10)
	a.wants = how[2]
	a.stroked = how[3]
	a.gives = clampi(how[4], -1, 10)
	a.broods = clampi(how[5], -1, 10)
	a.dies = maxi(how[6], -1)
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	var tack: int = clampi(how[7], Tack.BARE, Tack.CARTED + Tack.FILLS) if spec.get("tack", "") != "" else clampi(how[7], Tack.BARE, Tack.HOLDS) if int(spec.get("fetching", 0)) > 0 else Tack.BARE
	if tack != a.tack:
		a.tack = tack
		a.frame = -1
		a.fresh = true
	var wool := AiRules.wool_look(spec, a.gives / 10.0) if AiRules.grown(spec) != "" and a.gives >= 0 else 0
	if wool != a.wool:
		# Shorn or milked, or it grew again: its picture is another at once.
		a.wool = wool
		a.fresh = true
	tended.emit(a)


## What the saddlebags of a tame animal hold (Protocol.PACK): [id, Inventory.to_dict (without slots: none)].
func take_pack(args: Array) -> void:
	if args.size() != 2 or not _by_id.has(args[0]) or not (args[1] is Dictionary):
		return
	var a: Animal = _by_id[args[0]]
	var slots: Variant = args[1].get("slots")
	if not slots is Array or slots.size() > PACK_MOST:
		a.store = {}
		return
	var item: String = Tack.bags_item(slots.size())
	if item == "":
		return
	if a.store.is_empty():
		a.store = {"item": item, "items": Inventory.new(slots.size()), "cell": "a%d" % a.id, "beast": a.id}
	a.store.items.from_dict(args[1])


## The most slots of saddlebags a client takes.
const PACK_MOST := 64


## The saddlebags the player may reach into within `reach` world units of `at`, and those of the one they ride (`ridden`),
## each with its distance: [[distance, entry]...] (as Boats.stores_near).
func stores_near(at: Vector3, reach: float, ridden: int) -> Array:
	var out := []
	for a in animals:
		if a.store.is_empty():
			continue
		var d := Vector2(a.pos.x - at.x, a.pos.z - at.z).length() - a.radius
		if a.id == ridden or d <= reach and absf(a.pos.y - at.y) < 2.0:
			out.append([0.0 if a.id == ridden else maxf(d, 0.0), a.store])
	return out


## Where the animals that moved are (Protocol.SNAP): one entry each.
func take_snap(list: Array) -> void:
	for s in list:
		if not (s is Array) or s.size() != 12 or not _by_id.has(s[0]) or not (s[1] is Vector3) \
				or not (s[10] is String) or not (s[11] is bool):
			continue
		var a: Animal = _by_id[s[0]]
		var now := clock
		var to: Vector3 = s[1]
		if not smooth or to.distance_to(a.pos) > GLIDE_MOST:
			# Too far to walk (a leap of the server's, a teleport): there at once.
			a.pos = to
			a.lift = float(s[2])
			a.gliding = false
			a.to = to
			a.pace = Vector3.ZERO
		else:
			_begin_glide(a, to, now)
			a.lift_to = float(s[2])
		a.facing = float(s[3])
		a.flying = bool(s[4])
		a.perched = bool(s[5])
		a.moving = bool(s[6])
		a.hop = float(s[7])
		a.left = bool(s[8])
		a.near = bool(s[9])
		a.state = s[10]
		a.after_me = s[11]
		a.fresh = true


## A glide of `a` begins, from where the snapshot before put it to where this one does (`to`).
func _begin_glide(a: Animal, to: Vector3, now: float) -> void:
	var gap := now - a.since
	if a.each == 0.0 or gap > GLIDE_LONGEST:
		# It stood: its snapshots come anew.
		a.each = clampf(gap, GLIDE_SHORTEST, GLIDE_SHORTEST * 2.0)
	else:
		a.each = lerpf(a.each, maxf(gap, GLIDE_SHORTEST), EACH_EASE)
	a.from = a.to
	a.lift_from = a.lift
	a.to = to
	a.span = minf(a.each * GLIDE_SPARE, GLIDE_LONGEST)
	a.pace_to = (to - a.from) / a.each
	a.since = now
	a.gliding = true


## Moves each gliding animal to where it is now on its way, `delta` seconds after the
## last call (see the top).
func glide(delta: float) -> void:
	clock += delta
	var now := clock
	for a: Animal in _by_id.values():
		if not a.gliding:
			continue
		var k := clampf((now - a.since) / a.span, 0.0, 1.0)
		# The critically damped spring, worked out whole for the time of the frame, however long.
		var goes := a.pace_to if k < 1.0 else Vector3.ZERO
		var at := a.from.lerp(a.to, k)
		var off := a.pos + goes * delta - at
		var slip := a.pace - goes
		var pull := (slip + off * FOLLOW) * delta
		var fade := exp(-FOLLOW * delta)
		a.pace = goes + (slip - pull * FOLLOW) * fade
		a.pos = at + (off + pull) * fade
		a.lift = lerpf(a.lift_from, a.lift_to, k)
		a.fresh = true
		if k >= 1.0 and a.pos.distance_squared_to(a.to) < FOLLOWED * FOLLOWED and a.pace.length_squared() < RESTS * RESTS:
			a.pos = a.to
			a.pace = Vector3.ZERO
			a.gliding = false


## A paw came down: [id, at, dir, left, size].
func take_step(args: Array) -> void:
	if args.size() != 5 or not _by_id.has(args[0]) or not (args[1] is Vector3) or not (args[2] is Vector2):
		return
	stepped.emit(_by_id[args[0]], args[1], args[2], bool(args[3]), float(args[4]))


## The way a wild beast came by (Protocol.TRAIL): [id, the number of the first point told, the points].
func take_trail(args: Array) -> void:
	if args.size() != 3 or not _by_id.has(args[0]) or not (args[1] is int) or not (args[2] is PackedVector3Array):
		return
	var told: PackedVector3Array = args[2]
	if args[1] < 0 or told.is_empty() or told.size() > BeastWay.MOST:
		return
	for p in told:
		if not p.is_finite():
			return
	var a: Animal = _by_id[args[0]]
	if a.way == null:
		a.way = BeastWay.new()
	trailed.emit(a, a.way.take(args[1], told))


## A wild beast limps, or no more (Protocol.LIMP): [id, whether].
func take_limp(args: Array) -> void:
	if args.size() != 2 or not _by_id.has(args[0]) or not (args[1] is bool):
		return
	_by_id[args[0]].limps = args[1]


## What the rules ask of the animals to name what the action button would do (Wildlife's, over this copy):
## the reach of a blow, the one ahead; no layout of the land, as before the copy was asked.
const STRIKE_REACH := Wildlife.STRIKE_REACH
const STRIKE_CLOSE := Wildlife.STRIKE_CLOSE
const STRIKE_CONE := Wildlife.STRIKE_CONE
var gen = null


## The animal in front of `at` toward `dir` (Wildlife.in_front), or null.
func in_front(at: Vector3, dir: Vector2, reach := STRIKE_REACH, cone := STRIKE_CONE, shot := false, only := Callable()) -> Animal:
	return Wildlife.ahead(animals, at, dir, reach, cone, shot, only)


## The animal numbered `id`, or null.
func by_id(id: int) -> Animal:
	return _by_id.get(id)
