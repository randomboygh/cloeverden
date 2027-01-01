extends "res://src/shared/game/hands/actions_nature.gd"
## Taming by hand (plan/design/first-hours.md «Домашние животные», decision 178): an
## animal whose species has `tame_food` does not flee from one who holds it (Wildlife);
## the action button with that food in hand feeds the animal in front, and once it trusts them wholly (Bonds: at most its
## species' `tame_feeds` feedings, fewer for one who stands calmly near) it is tame, the feeder's (Animal.owner): it follows them
## (Wildlife._keep_by_owner). Its owner's action button with anything else in hand tells
## it to stay where it is or to follow again; a knife or shears take off its `wool` every `wool_days`
## days (Tools.wool_off: shears all of it and faster, a knife half), and with an empty pail in hand (an item's
## `milks`) it is milked every `milk_days`: `milk_most` of its `milk` go into the bag. Two tame ones of a kind that stay near
## each other and both ate from a hand within a day have a young one every `breed_days` days (0: never; a hen
## broods, a ewe bears, Yard), while fewer than `herd` live there (step_herds). A knife with no wool to shear
## strikes it, as a weapon does.
## One whose species `eats` is kept in a yard (Yard): it eats and drinks by itself out of what is
## set down near where it stays, and with a free hand it is stroked first (once in
## Yard.STROKED_DAYS), then told to stay or to follow.
## A tame one is safe from others: its owner and the owner's team feed, shear, milk, stroke, call and
## strike it (keeps), a stranger only looks after it on the owner's land where the owner lets
## others touch the animals (Territory's right «animals»), and never strikes it (ActionsFight).
##
## Taming with a trap (decision 178, answer 3В): a thing set down whose item has `trap`
## holds bait like a chest; every TRAP_EVERY seconds a wild animal within its `trap`
## cells that eats that bait from a hand and has a `trapped` item may come to it
## (TRAP_LURE; Animal.bait), and once there eats one bait and sits in the trap as that
## item (step_traps), taken out into the bag like anything a chest holds. Held, the action
## button lets it out in front, tame and its holder's (release).
## A trap no player is within SPAWN_REACH of has no animals around it to lure (they live
## only near players): there each animal its bait lures, in a trap on the ground of one of
## its biomes, is caught by chance, on average once in its species' `trap_days` days of
## the game (step_far_traps), so a trap left far away has an animal in it on return, the
## days slept or away counted too.
## A fish trap (an item's `fish_trap.chance`, backlog 2b.13) set down on the bottom of shallow water
## calls the fish the same way (step_fish_traps): a swimmer with a `catch` within its reach
## comes FISH_LURE of the looks with its `fish_trap.bait` in it (and eats one), FISH_BARE without,
## and one that swims into it stays in it as its `catch`, up to `fish_trap.holds`; far from every
## player the fish of the water's biome are caught by chance (step_far_fish). Frozen over, it
## catches nothing. What it holds does not spoil (the item's `keeps`).
## A crayfish trap (an item's `night_catch.item`, backlog 2г.17), set down on the bottom of fresh water
## a cell deep, fills by itself in the dark hours, near players and far alike (step_night_traps): over
## the night's share of the time since the last look a catch comes as by chance, `night_catch.mean` in a
## whole night with one of its `night_catch.bait` in it (one eaten a catch), `night_catch.bare` of that without,
## up to `night_catch.holds`. Frozen over, it catches nothing; it is not set down in the sea (Placed).
## A snare (backlog 2в.8) is a trap whose item is `trap_picky`: it calls only the kinds whose
## `trap_in` names it, with their `trap_bait`, and one caught there dies in its noose: its
## body lies in the snare (a drop with `body`, as after a hunt), and the snare is full while
## it lies there; far from every player it is caught the same way by `trap_days`.
## A trap for large beasts (`big_trap`: a pit's cover, a big snare) calls them by the same bait and the same chances; how one
## is caught and held there is WildlifeTraps'.

const Marks := preload("res://src/shared/game/craft/marks.gd")
const PlacedScript := preload("res://src/shared/game/placed/placed.gd")
const Phenomena := preload("res://src/shared/content/phenomena.gd")
const Yard := preload("res://src/shared/game/beasts/yard.gd")
const Gestures := preload("res://src/shared/game/people/gestures.gd")
const Riding := preload("res://src/shared/game/beasts/riding.gd")
const Tack := preload("res://src/shared/game/beasts/tack.gd")
const Bonds := preload("res://src/shared/game/beasts/bonds.gd")
const WildlifeDog := preload("res://src/shared/game/beasts/wildlife_dog.gd")

## How far in front the animal fed or tended may be, in world units.
const TEND_REACH := 1.4
## Shearing takes the species' `tend_swing` for each piece of wool that comes off with a knife, this share of it with shears.
const SHEARS_PACE := 1.0 / 3.0
## A tame one counts as fed for breeding this many days after it last ate from a hand.
const FED_DAYS := 1.0
## Tame ones this near each other (world units) are a pair, and count in one herd.
const HERD_REACH := 4.0
## Seconds between two looks at the herds.
const HERD_EVERY := 5.0

## Seconds between two looks at the traps; the chance at each that an animal in reach
## comes to one with bait; how near its middle (world units, across the ground) one that
## came is caught, and the seconds it has to get there before it wanders off.
const TRAP_EVERY := 2.0
const TRAP_LURE := 0.3
const TRAP_NEAR := 1.0 * CELL
const TRAP_COME := 40.0
## A fish trap's chances at each look that a fish in reach comes to it, with bait in it and
## without; without bait a far one catches FISH_BARE_DAYS times as seldom.
const FISH_LURE := 0.3
const FISH_BARE := 0.05
const FISH_BARE_DAYS := 4.0
const FishingScript := preload("res://src/shared/game/hands/fishing.gd")
## The most days of darkness a crayfish trap counts at one look (a long sleep or a world left
## for weeks fills it anyway).
const NIGHT_DAYS_MOST := 30.0

## Which of each owner's tame ones last had a young one, by animal id: when (days).
var _bred := {}
var _herd_wait := 0.0
## The animals coming to a trap, by the trap's cell: {"a": the animal, "t": seconds}.
var _lured := {}
var _trap_wait := 0.0
var _trap_rng := Dice.fresh()
## The time of the clock (days) at the last look at the far traps, -1 before the first.
var _trap_at := -1.0
## The biome under each far trap looked at (by cell; see trap_biome).
var _trap_biome := {}
## Whether water lies within reach of each trap looked at (by cell; see trap_by_water).
var _trap_water := {}
## The time of the clock (days) at the last look at the far fish traps, -1 before the first.
var _fish_at := -1.0
## The time of the clock (days) at the last look at the crayfish traps, -1 before the first.
var _night_at := -1.0


## The animal in front of `who` (Wildlife.in_front within TEND_REACH) they could tend with
## what they hold: a wild one that eats it from a hand, or their own tame one; null for none.
## `dir` looks another way than the body faces (a tap on an animal, WorldActions.dig_at).
func tended(who, dir := Vector2.ZERO):
	if wildlife == null:
		return null
	var way := Vector2(who.facing_step()) if dir == Vector2.ZERO else dir
	var a = wildlife.in_front(who.position, way, TEND_REACH)
	if a == null:
		return null
	if by_hand(who, a) == "":
		# In a flock the one what is held is for goes before a nearer one.
		var other = wildlife.in_front(who.position, way, TEND_REACH, wildlife.STRIKE_CONE, false, func(b) -> bool:
			return by_hand(who, b) != "" and (b.owner < 0 or keeps(who, b) or _let_tend(who, b)))
		if other != null:
			return other
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	if spec.tame_food.is_empty() or a.owner < 0 and AiRules.BORN.has(a.kind):
		return null
	if a.owner >= 0:
		return a if keeps(who, a) or _let_tend(who, a) else null
	return a if who.held() in spec.tame_food else null


## Whether `who` may look after another's tame animal `a`: on its owner's land, where the owner
## lets them touch the animals.
func _let_tend(who, a) -> bool:
	if territory == null:
		return false
	var claim: Dictionary = territory.claim_at(_cell_at(a.pos))
	if claim.is_empty() or not (claim.by == a.owner or (territory.teams != null and territory.teams.together(claim.by, a.owner))):
		return false
	return territory.allowed(claim, owner_id(who), "animals")


## What the action button does to the animal in front (see tended): "feed", "shear", "milk", "stroke",
## "stay", "follow", "mount" (a saddled one of theirs), "release" (a live animal in the hand), or "" for nothing.
func tend_kind(who, dir := Vector2.ZERO) -> String:
	if released_kind(who.held()) != "":
		return "release"
	if pup_near(who) != null:
		return "cub"
	var a = tended(who, dir)
	if a == null:
		return ""
	var kind := by_hand(who, a)
	if kind != "":
		return kind
	if Tools.weapon(who.held()).is_empty():
		if Tack.carries(AiRules.SPECIES[a.kind], worn(a)) and keeps(who, a):
			return "mount"
		if _to_stroke(a):
			return "stroke"
		return ("follow" if _waits(a) else "stay") if keeps(who, a) else ""
	return ""


## What the thing in the hand of `who` does to animal `seen`: "feed" (its food), "shear" (shears or a knife at the wool it
## has grown), "milk" (an empty pail at a full udder), "saddle", "bags" and "cart" (put on it, Riding), "" for nothing. `seen` may be the client's copy: in one's own world
## the rules have their own by its number.
func by_hand(who, seen) -> String:
	var a = wildlife.by_id(seen.id) if wildlife != null else null
	if a == null:
		return ""
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	if who.held() in spec.tame_food:
		return "feed"
	var tack: String = Riding.fits(a, who.held(), worn(a))
	if tack != "":
		return tack if keeps(who, a) else ""
	var held := Items.get_item(who.held())
	var kind := ""
	if spec.wool != "" and Tools.shears(held):
		kind = "shear"
	elif spec.milk != "" and held.get("milks", false):
		kind = "milk"
	return kind if kind != "" and gives_now(a) else ""


## Whether tame animal `a` stays where it was told to (else it follows).
func _waits(a) -> bool:
	return a.stay.is_finite()


## What tame animal `a` wears (Tack.look).
func worn(a) -> int:
	return Tack.look(a)


## Whether tame animal `a` was not stroked lately (Yard): a free hand does that first.
func _to_stroke(a) -> bool:
	return yard != null and Yard.kept(a) and clock.now() - a.stroked_at >= Yard.STROKED_DAYS


## Whether tame animal `a` has its wool or its milk whole again (AiRules.grown, grown_days), to be shorn or milked.
func gives_now(a) -> bool:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	return a.owner >= 0 and Items.has(AiRules.grown(spec)) and clock.now() - a.shorn_at >= AiRules.grown_days(spec)


## The action button on the animal in front (see tend_kind): feeds, shears, milks, strokes, or tells it
## to stay or follow. The swing done, {} for nothing.
func tend(who, dir := Vector2.ZERO) -> Dictionary:
	var kind := tend_kind(who, dir)
	if kind == "release":
		return release(who)
	if kind == "cub":
		return _take_pup(who, pup_near(who))
	return _tend(who, tended(who, dir), kind) if kind != "" else {}


## The wild family's young one `who` can take up now (WildlifeDog.pup_by), null for none, or with a beast at them.
func pup_near(who) -> Variant:
	if wildlife == null or AiRules.BORN.is_empty():
		return null
	if not Tools.weapon(who.held()).is_empty() and wildlife.in_front(who.position, Vector2(who.facing_step()), TEND_REACH, wildlife.STRIKE_CONE, false, AiRules.attacks) != null:
		return null
	return WildlifeDog.pup_by(wildlife.animals, who, TEND_REACH)


## `who` takes up young one `pup`: it goes into the bag as what it is raised into, its looks but for its coat by chance, and
## its family goes for them. The swing done.
func _take_pup(who, pup) -> Dictionary:
	if not _may(who, _cell_at(pup.pos), "animals"):
		return {"swing": IDLE_SWING}
	var kind: String = AiRules.SPECIES[pup.kind].raised
	var spec: Dictionary = AiRules.SPECIES[kind]
	if not Items.has(spec.trapped) or not who.act("gather", "hunt"):
		return {}
	var coat := AiRules.breed_of(AiRules.SPECIES[pup.kind], pup.tint)
	var like: Array = spec.breeds.filter(func(b: String) -> bool: return b.ends_with("_" + coat))
	var breed: String = ""
	if not like.is_empty():
		breed = like[_trap_rng.randi() % like.size()]
	elif not spec.breeds.is_empty():
		breed = spec.breeds[0]
	if who.give(spec.trapped, 1, 0, Inventory.NORMAL, breed + Marks.MARK) < 1:
		return {"swing": IDLE_SWING}
	var at: Vector3 = pup.pos
	met.emit(who, "creatures", kind, "tamed")
	wildlife.rob(pup, who)
	who.say(Lang.line("[young_in_your_arms]", [spec.title]))
	return _work(spec.tend_swing, "", at + Vector3(0.0, 0.2, 0.0))


## `who` does `kind` (see tend_kind) to animal `a`: the swing done, {} for nothing.
func _tend(who, a, kind: String) -> Dictionary:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	# One's own is one's own on any land; a wild one on another's is fed only as they let.
	if a.owner < 0 and not _may(who, _cell_at(a.pos), "animals"):
		return {"swing": IDLE_SWING}
	var swing: float = spec.tend_swing
	match kind:
		"feed":
			if not who.act("gather", "hunt"):
				return {}
			who.inventory.remove(who.held(), 1)
			if yard != null:
				yard.feed(a)
				wildlife.nursed(a)
			else:
				a.fed_at = clock.now()
			a.idle = 1.5
			if a.owner < 0:
				if Bonds.fed(a):
					if AiRules.SPECIES.has(spec.tames_to):
						# A house cat from now on.
						a = wildlife.won_over(a, spec.tames_to)
						a.fed_at = clock.now()
						a.idle = 1.5
						spec = AiRules.SPECIES[a.kind]
					a.owner = owner_id(who)
					wildlife.leave_flock(a)
					met.emit(who, "creatures", a.kind, "tamed")
					a.stay = Vector3.INF
					# One whose wool or udder is seen has it whole.
					a.shorn_at = clock.now() - (AiRules.grown_days(spec) if spec.wool_looks > 1 else 0.0)
					Bonds.begin(a, clock.now(), wildlife.animals + wildlife.housed)
					if companions != null:
						companions.one_of(a)
					who.say(Lang.line("[tame_now_named]", [spec.title, a.name]))
				else:
					if yard != null:
						yard.tell(a)
					who.say(Lang.line("[eats_from_your_hand]", [spec.title, floori(a.trust * 100.0)]))
			else:
				Bonds.treat(a, clock.now())
		"shear":
			if not who.act("gather", "hunt"):
				return {}
			var with := Items.get_item(who.held())
			var off := Tools.wool_off(with, spec)
			_take_off(who, a, spec.wool, off)
			who.use_tool()
			swing *= off * (SHEARS_PACE if with.tool == "shears" else 1.0)
		"milk":
			if not who.act("gather", "hunt"):
				return {}
			_take_off(who, a, spec.milk, spec.milk_most)
			swing *= spec.milk_most
			# She stands till the last jug.
			a.idle = maxf(a.idle, swing)
		"stroke":
			yard.stroke(a)
			a.idle = 1.5
		"stay", "follow":
			_tell_to(who, a, kind)
		"mount":
			if riding == null or not riding.mount(who, a):
				return {"swing": IDLE_SWING}
		"saddle", "bags", "cart":
			if riding == null or not riding.put_on(who, a):
				return {}
			a.idle = 1.5
	if yard != null and a.owner >= 0:
		yard.tell(a)
	var done := _work(swing, "", a.pos + Vector3(0.0, 0.2, 0.0))
	if kind == "milk":
		done.milked = spec.milk_most
	return done


## `who` takes `n` of `id` that grew on animal `a` (its wool, its milk) into the bag, what does not fit falls at their
## feet; it begins to grow anew.
func _take_off(who, a, id: String, n: int) -> void:
	a.shorn_at = clock.now()
	a.idle = 1.5
	var q := _got(who, "hunt")
	var left: int = n - who.give(id, n, 0, q)
	if left > 0:
		world.heap_drop(id, who.position, left, 0.0, q)
		drops_changed.emit(WorldData.chunk_key(floori(who.position.x / CELL), floori(who.position.z / CELL)))


## What may be asked of a tame animal by its number (ask; the card over a tap on it, Protocol.TEND), and how
## near (world units over the ground, past its body) it must be (`search`: a dog looks for a beast, WildlifeDog.seek; `drive`: it drives the flock home, WildlifeDrive.drive): given what the hand holds or shorn or milked with it
## (by_hand; a tap on it, a wild one too), stroked or taken up by the hand, called or told to stay by the voice, got on, its
## bags or its saddle taken off (Riding).
const ASKS := {"hand": TEND_REACH, "stroke": TOUCH_REACH, "take": TOUCH_REACH, "stay": VOICE_REACH, "follow": VOICE_REACH,
	"mount": TOUCH_REACH, "unsaddle": TOUCH_REACH, "search": VOICE_REACH, "drive": VOICE_REACH}
const TOUCH_REACH := 2.0
const VOICE_REACH := 12.0
## How near its owner (world units over the ground) an animal that follows is with them: a second whistle leaves it
## there (whistle).
const HERE := 6.0


## `who` asks `what` (one of ASKS) of tame animal `id`: to be stroked or tended with what they hold (whoever may look
## after it; stroked once in Yard.STROKED_DAYS), to stay or to follow, to go into the bag alive as its species' `trapped`
## item (its owner's team). The swing done, {} for nothing, said why.
func ask(who, id: int, what: String) -> Dictionary:
	var a = wildlife.by_id(id) if wildlife != null else null
	if a == null or not ASKS.has(what) or who.is_dead() or not (Yard.tended(a) or what == "hand" and a.owner < 0 and not a.aloft()):
		return {}
	var off: float = Vector2(a.pos.x - who.position.x, a.pos.z - who.position.z).length() - a.radius
	if off > ASKS[what] or absf(a.pos.y - who.position.y) > maxf(1.5, off):
		who.nag("tend", "[too_far]")
		return {}
	if a.owner >= 0 and not keeps(who, a) and not (what in ["stroke", "hand"] and _let_tend(who, a)):
		who.nag("tend", "[another_players_animal]")
		return {}
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	match what:
		"hand":
			var kind := by_hand(who, a)
			return _tend(who, a, kind) if kind != "" else {}
		"stroke":
			if not _to_stroke(a):
				return {}
			yard.stroke(a)
			a.idle = 1.5
		"take":
			if not Items.has(spec.trapped):
				return {}
			if who.give(spec.trapped, 1, 0, Inventory.NORMAL, carried(a)) < 1:
				return {"swing": IDLE_SWING}
			wildlife.take(a)
		"stay", "follow":
			if a.rider != 0:
				return {}
			_tell_to(who, a, what)
		"search":
			if float(spec.searches) <= 0.0 or yard != null and Yard.kept(a) and a.food <= 0.0:
				who.nag("tend", Lang.line("[dog_is_hungry]", [Bonds.called(a)]) if float(spec.searches) > 0.0 else "[too_far]")
				return {}
			if not wildlife.seek(a):
				who.say(Lang.line("[dog_smells_nothing]", [Bonds.called(a)]))
				return {}
			who.say(Lang.line("[dog_took_a_trail]", [Bonds.called(a)]))
		"drive":
			if not _drive_home(who, a, spec):
				return {}
		"mount":
			if riding == null or not riding.mount(who, a):
				return {"swing": IDLE_SWING}
		"unsaddle":
			if riding == null or not riding.take_off(who, a):
				return {"swing": IDLE_SWING}
	if yard != null and not a.gone:
		yard.tell(a)
	return _work(spec.tend_swing, "", a.pos + Vector3(0.0, 0.2, 0.0))


## Dog `a` is told by `who` to drive home their kept animals within its species' `drives` of it, following or grazing somewhere;
## not those at home, ridden, in the shafts or on eggs. True when it sets off, else said why not.
func _drive_home(who, a, spec: Dictionary) -> bool:
	var reach := float(spec.drives)
	if reach <= 0.0 or yard == null:
		who.nag("tend", "[too_far]")
		return false
	if a.lies_till >= 0.0 or Yard.kept(a) and a.food <= 0.0:
		who.nag("tend", Lang.line("[dog_will_not_drive]", [Bonds.called(a)]))
		return false
	var flock := {}
	var homeless := 0
	for b in wildlife.animals:
		if b.owner != a.owner or b.gone or b.rider != 0 or b.brood != null or not Yard.kept(b) or AiRules.SPECIES[b.kind].heals_days > 0.0 \
				or Tack.draws(b) or Vector2(b.pos.x - a.pos.x, b.pos.z - a.pos.z).length() > reach:
			continue
		var home: Vector3 = yard.home_of_kept(b, reach)
		if not home.is_finite():
			homeless += 1
		elif not b.stay.is_finite() or Vector2(b.stay.x - home.x, b.stay.z - home.z).length() > Yard.REACH:
			flock[b] = home
	if flock.is_empty():
		who.say("[no_yard_to_drive_to]" if homeless > 0 else Lang.line("[nobody_to_drive]", [Bonds.called(a)]))
		return false
	for b in flock:
		_bid(b, "follow")
	wildlife.drive(a, flock, who)
	for b in flock:
		yard.tell(b)
	who.say(Lang.line("[dog_drives_home]", [Bonds.called(a), flock.size()]))
	return true


## Tame animal `a` is told by `who` to stay where it is ("stay") or to follow its owner ("follow").
func _tell_to(who, a, what: String) -> void:
	_bid(a, what)
	who.say(Lang.line("[stays_here]" if what == "stay" else "[follows_you]", [Bonds.called(a)]))


## `who` names tame animal `id`, theirs or their team's, `text`: as they wrote it made safe (Bonds.clean_name), or, with
## nothing left of it, another of the names given; within the voice's reach. True when it is so named.
func name_animal(who, id: int, text: String) -> bool:
	var a = wildlife.by_id(id) if wildlife != null else null
	if a == null or a.gone or not Yard.tended(a) or not keeps(who, a):
		return false
	if Vector2(a.pos.x - who.position.x, a.pos.z - who.position.z).length() - a.radius > VOICE_REACH:
		who.nag("tend", "[too_far]")
		return false
	var said := Bonds.clean_name(text)
	a.name = said if said != "" else Bonds.new_name(a, wildlife.animals + wildlife.housed)
	if yard != null:
		yard.tell(a)
	return true


func _bid(a, what: String) -> void:
	wildlife.leave_drive(a)
	a.stay = a.pos if what == "stay" else Vector3.INF
	a.going = Vector3.INF
	if companions != null:
		companions.one_of(a)
	if yard != null and what == "follow":
		# Off its eggs, or woken.
		yard.get_up(a)


## `who` whistles at `now` (seconds; the gesture that `calls`, Gestures): each of their own animals that hears it (its
## species' `whistle_reach`, farther once it trusts: Bonds.hears) and waits somewhere gets up and comes to follow them, but one that sits on eggs or is
## shut in its coop. When none of those that hear it waits, the ones already here (HERE) stay here instead: a flock is
## called with one whistle, led and left with another. Says how many come or stay. A whistle within the one going on
## is no new one, and no one whistles asleep.
func whistle(who, now: float) -> void:
	if wildlife == null or who.is_dead() or who.vitals.asleep or now < who.whistling_until:
		return
	who.whistling_until = now + float(Gestures.of("whistle").time)
	var own := owner_id(who)
	var waiting := []
	var here := []
	var coming := 0
	for a in wildlife.animals:
		if a.gone or a.owner != own or a.brood != null or a.rider != 0 or not Yard.tended(a):
			continue
		var off := Vector2(a.pos.x - who.position.x, a.pos.z - who.position.z).length()
		if off > Bonds.hears(a) * CELL:
			continue
		if _waits(a):
			waiting.append(a)
		elif off <= HERE:
			here.append(a)
		else:
			coming += 1
	var come := not waiting.is_empty() or here.is_empty()
	for a in (waiting if come else here):
		_bid(a, "follow" if come else "stay")
		a.idle = 0.0
		if yard != null:
			yard.tell(a)
	if come and waiting.size() + coming > 0:
		who.say(Lang.line("[come_to_the_whistle]", [waiting.size() + coming]))
	elif not come:
		who.say(Lang.line("[wait_here_n]", [here.size()]))
	elif (wildlife.animals + wildlife.housed).any(func(a) -> bool: return a.owner == own and Yard.tended(a)):
		who.say("[none_hears_the_whistle]")


## Between how a carried animal was kept and what binds it to its owner (carried): no name holds it.
const CARRIED := ";"


## The text live animal `a` keeps as an item in the bag (Inventory.text_of): its breed (of its species'
## `breeds`, "" for none; the item's picture is drawn by it as a cloth's by its dye) and, past Marks.MARK, the
## days of food and of water it carries and the days it was well kept (Yard: a chick grows on where it was), and past
## CARRIED what binds it to its owner (Bonds.to_text).
static func carried(a) -> String:
	var breeds: Array = AiRules.SPECIES[a.kind].get("breeds", [])
	var breed: String = breeds[a.tint] if a.tint < breeds.size() else ""
	var held := "%.2f %.2f %.2f %.2f" % [a.food, a.drink, a.good, a.hungry] if Yard.kept(a) else ""
	return breed + Marks.MARK + held + CARRIED + Bonds.to_text(a)


## The breed a live animal of `kind` has whose item's text is `text` (carried), as its number (Animal.tint); -1
## for one without (caught in a trap: as it comes).
static func breed_carried(kind: String, text: String) -> int:
	return AiRules.SPECIES[kind].get("breeds", []).find(Marks.own(text)) if text != "" else -1


## Animal `a` let out of the bag is as its item's text `text` says (carried; one of before the bonds has no part of them).
func _as_carried(a, text: String) -> void:
	var kept := Marks.maker(text)
	Bonds.from_text(a, kept.substr(kept.find(CARRIED) + 1) if kept.contains(CARRIED) else "", clock.now(), wildlife.animals + wildlife.housed)
	var was := kept.get_slice(CARRIED, 0).split(" ")
	if was.size() != 4 or not Yard.kept(a) or not Array(was).all(func(n: String) -> bool: return n.is_valid_float()):
		return
	a.food = clampf(was[0].to_float(), 0.0, Yard.full(AiRules.SPECIES[a.kind]))
	a.drink = clampf(was[1].to_float(), 0.0, Yard.CARRIES)
	a.good = maxf(0.0, was[2].to_float())
	a.hungry = maxf(0.0, was[3].to_float())


## The herds over `seconds` of play, looked at every HERD_EVERY (see the top): a pair of
## fed tame ones staying together has a young one.
func step_herds(seconds: float) -> void:
	_step_trust(seconds)
	_herd_wait -= seconds
	if _herd_wait > 0.0 or wildlife == null:
		return
	_herd_wait = HERD_EVERY
	var now: float = clock.now()
	var tame := []
	for a in wildlife.animals:
		if a.owner >= 0 and a.stay.is_finite() and not a.gone:
			tame.append(a)
	# Those gone (killed, eaten, let go) are forgotten (audit GAME-112).
	if _bred.size() > tame.size():
		var alive := {}
		for a in tame:
			alive[a.id] = true
		for id in _bred.keys():
			if not alive.has(id):
				_bred.erase(id)
	for a in tame:
		var spec: Dictionary = AiRules.SPECIES[a.kind]
		if spec.breed_days <= 0.0 or now - a.fed_at > FED_DAYS or now - _bred.get(a.id, -INF) < spec.breed_days:
			continue
		var mate = null
		var herd := 0
		for o in tame:
			if o.kind != a.kind and o.kind != spec.young or o.owner != a.owner or o.pos.distance_to(a.pos) > HERD_REACH:
				continue
			herd += 1
			if o != a and o.kind == a.kind and mate == null and now - o.fed_at <= FED_DAYS and now - _bred.get(o.id, -INF) >= spec.breed_days:
				mate = o
		if mate == null or herd >= spec.herd:
			continue
		_bred[a.id] = now
		_bred[mate.id] = now
		var young = wildlife.breed(a, mate)
		_bred[young.id] = now



## Seconds between two looks at how the wild ones take the people near them, and those to the next.
const TRUST_EVERY := 1.0
var _trust_wait := TRUST_EVERY


## The wild ones over `seconds` of play, looked at every TRUST_EVERY: those near people come to trust them or less (Bonds).
func _step_trust(seconds: float) -> void:
	_trust_wait -= seconds
	if _trust_wait > 0.0 or wildlife == null or wildlife.people.is_empty():
		return
	_trust_wait = TRUST_EVERY
	for a in wildlife.animals:
		if a.owner >= 0 or not a.near or a.gone or a.aloft() or not Bonds.tameable(a):
			continue
		var was: float = a.trust
		Bonds.meets(a, wildlife.people, TRUST_EVERY)
		if yard != null and (a.trust != was or was > 0.0):
			yard.tell(a)


## The kind of animal live item `id` is (a creature's `trapped`), "" for none.
static func released_kind(id: String) -> String:
	if id == "" or not Items.has(id) or not Items.get_item(id).get("alive", false):
		return ""
	for kind in AiRules.SPECIES:
		if AiRules.SPECIES[kind].get("trapped", "") == id:
			return kind
	return ""


## Lets the live animal `who` holds out a cell in front, tame and theirs. The swing done,
## {} for nothing.
func release(who) -> Dictionary:
	var item: String = who.held()
	var kind := released_kind(item)
	if kind == "" or wildlife == null or who.is_dead():
		return {}
	var dir := Vector2(who.facing_step())
	dir = dir.normalized() if dir != Vector2.ZERO else Vector2(0.0, 1.0)
	var at: Vector3 = who.position + Vector3(dir.x, 0.0, dir.y) * CELL
	if world.get_cell(floori(at.x / CELL), floori(at.y / CELL + 0.25), floori(at.z / CELL)) != Mat.AIR:
		at = who.position
	# The last of them in the bag, as Inventory.remove takes it: with its breed and how it was kept.
	var text := ""
	for i in range(who.inventory.slots.size() - 1, -1, -1):
		var slot = who.inventory.slots[i]
		if slot != null and slot[0] == item:
			text = Inventory.text_of(slot)
			break
	if who.inventory.remove(item, 1) < 1:
		return {}
	var a = wildlife.release(kind, at, owner_id(who), breed_carried(kind, text))
	_as_carried(a, text)
	who.say(Lang.line("[follows_you]", [Bonds.called(a)]))
	return _work(AiRules.SPECIES[kind].tend_swing, "", a.pos + Vector3(0.0, 0.2, 0.0))


## Whether trap `e` catches animals of species `spec`: a picky one (a snare) only the
## kinds whose `trap_in` names its item; any other the kinds with a `trapped` item whose
## `trap_in` names it or none; one for large beasts (`big_trap`) those (AiRules.is_large).
static func trap_takes(e: Dictionary, spec: Dictionary) -> bool:
	if PlacedScript.is_big_trap(e):
		return AiRules.is_large(spec.id, spec)
	var named: String = spec.get("trap_in", "")
	if Items.get_item(e.item).get("trap_picky", false):
		return named == e.item
	var caught: String = spec.get("trapped", "")
	return caught != "" and Items.has(caught) and (named == "" or named == e.item)


## What lures animals of species `spec` to a trap: its `trap_bait`, else its `tame_food`.
static func trap_bait(spec: Dictionary) -> Array:
	return Yard.Wildlife.bait_of(spec)


## The kinds the bait in trap `e` lures (trap_takes, one of their trap_bait in it), by
## kind: the bait.
static func _trap_baits(e: Dictionary) -> Dictionary:
	var out := {}
	for kind in AiRules.SPECIES:
		var spec: Dictionary = AiRules.SPECIES[kind]
		if not trap_takes(e, spec):
			continue
		for food: String in trap_bait(spec):
			if e.items.count(food) > 0:
				out[kind] = food
				break
	return out


## Whether trap `e` holds a live animal already, or a body lies in it (a snare's catch).
func _trap_full(e: Dictionary) -> bool:
	if PlacedScript.is_big_trap(e):
		return e.sprung
	for kind in AiRules.SPECIES:
		var caught: String = AiRules.SPECIES[kind].get("trapped", "")
		if caught != "" and e.items.count(caught) > 0:
			return true
	return not snared(e).is_empty()


## The body lying in snare `e` (a drop with `body` within TRAP_NEAR of its middle), [] none.
func snared(e: Dictionary) -> Array:
	if not Items.get_item(e.item).get("trap_picky", false):
		return []
	var mid := PlacedScript.center(e)
	for d: Array in world.drops_at(WorldData.chunk_key(e.cell.x, e.cell.z)):
		if d.size() > 3 and d[3] is Dictionary and d[3].has("body") \
				and Vector2(d[1].x - mid.x, d[1].z - mid.z).length() <= TRAP_NEAR:
			return d
	return []


## The traps over `seconds` of play, looked at every TRAP_EVERY (see the top): an animal
## that smells the bait comes, and one that came is caught; one that does not get there
## in TRAP_COME seconds, or whose trap is gone, emptied of bait or full, goes its way.
func step_traps(seconds: float) -> void:
	_trap_wait -= seconds
	if _trap_wait > 0.0 or wildlife == null or wildlife.placed == null:
		return
	_trap_wait = TRAP_EVERY
	var traps := {}
	var fish_traps := {}
	var night_traps: Array = []
	for e: Dictionary in wildlife.placed.traps:
		if is_night_trap(e):
			night_traps.append(e)
		elif is_fish_trap(e):
			fish_traps[e.cell] = e
		else:
			traps[e.cell] = e
	for cell in _lured.keys():
		if fish_traps.has(cell):
			continue
		var lure: Dictionary = _lured[cell]
		var a = lure.a
		var e: Dictionary = traps.get(cell, {})
		lure.t += TRAP_EVERY
		if e.is_empty() or a.gone or a.owner >= 0 or a.hurt > 0.0 or _trap_full(e) or not _trap_baits(e).has(a.kind):
			_let_go_trap(cell)
			continue
		var mid := PlacedScript.center(e)
		if Vector2(a.pos.x - mid.x, a.pos.z - mid.z).length() <= TRAP_NEAR:
			_catch(e, a)
			_lured.erase(cell)
		elif lure.t > TRAP_COME:
			_let_go_trap(cell)
	for cell in traps:
		var e: Dictionary = traps[cell]
		trap_by_water(e)
		if _lured.has(cell) or _trap_full(e) or _trap_rng.randf() >= TRAP_LURE:
			continue
		var baits := _trap_baits(e)
		if baits.is_empty():
			continue
		var mid := PlacedScript.center(e)
		var reach: float = float(Items.get_item(e.item).trap) * CELL
		var best = null
		var best_d := reach
		for a in wildlife.animals:
			if a.gone or a.owner >= 0 or a.hurt > 0.0 or a.bait.is_finite() or a.aloft() or not baits.has(a.kind):
				continue
			var d := Vector2(a.pos.x - mid.x, a.pos.z - mid.z).length()
			if d < best_d:
				best = a
				best_d = d
		if best != null:
			best.bait = Vector3(mid.x, best.pos.y, mid.z)
			best.think = 0.0
			_lured[cell] = {"a": best, "t": 0.0}
	step_far_traps(traps)
	step_fish_traps(fish_traps)
	step_night_traps(night_traps)


## The traps `traps` (by cell) far from every player catch by chance over the days of
## the clock since the last look (see the top).
func step_far_traps(traps: Dictionary) -> void:
	var now: float = clock.now()
	var days := 0.0 if _trap_at < 0.0 else maxf(now - _trap_at, 0.0)
	_trap_at = now
	if days <= 0.0:
		return
	for cell: Vector3i in traps:
		var e: Dictionary = traps[cell]
		if _lured.has(cell) or _trap_full(e) or not trap_far(e):
			continue
		var baits := _trap_baits(e)
		for kind: String in baits:
			if _trap_rng.randf() >= far_catch_chance(kind, e, days):
				continue
			if PlacedScript.is_big_trap(e):
				# It is alive there, and one of its land's still.
				wildlife.catch_far(e, kind)
				break
			if _put_in(e, kind):
				wildlife.lose(kind, PlacedScript.center(e), false)
				break


## Whether trap `e` is a fish trap (its item's `fish_trap.chance`).
static func is_fish_trap(e: Dictionary) -> bool:
	return float(Items.get_item(e.item).get("fish_trap", {}).get("chance", 0.0)) > 0.0


## How many fish fish trap `e` holds (the `catch` items in it).
static func fish_in(e: Dictionary) -> int:
	var n := 0
	for kind in AiRules.SPECIES:
		var spec: Dictionary = AiRules.SPECIES[kind]
		var caught: String = spec.get("catch", "")
		if caught != "" and spec.get("swims", false):
			n += e.items.count(caught)
	return n


## Whether fish trap `e` takes no more fish: full, or frozen over.
func _fish_trap_shut(e: Dictionary) -> bool:
	return fish_in(e) >= int(Items.get_item(e.item).get("fish_trap", {}).get("holds", 3)) or world.frozen_at(e.cell.x, e.cell.z)


## Whether fish trap `e` has its bait in it.
static func _fish_baited(e: Dictionary) -> bool:
	var bait: String = Items.get_item(e.item).get("fish_trap", {}).get("bait", "")
	return bait != "" and e.items.count(bait) > 0


## The fish traps `traps` (by cell) looked at (see step_traps): a fish that comes to one
## and gets to its middle swims into it; one that does not in TRAP_COME seconds, or whose
## trap is gone or shut, goes its way; a fish in reach of a trap with none coming may come.
func step_fish_traps(traps: Dictionary) -> void:
	for cell in _lured.keys():
		var lure: Dictionary = _lured[cell]
		if not traps.has(cell):
			# A live trap's (step_traps), or one gone, let go there.
			continue
		var e: Dictionary = traps[cell]
		var a = lure.a
		lure.t += TRAP_EVERY
		if a.gone or a.hurt > 0.0 or _fish_trap_shut(e):
			_let_go_trap(cell)
			continue
		var mid := PlacedScript.center(e)
		if Vector2(a.pos.x - mid.x, a.pos.z - mid.z).length() <= TRAP_NEAR:
			_lured.erase(cell)
			a.bait = Vector3.INF
			if _fish_put_in(e, FishingScript.catch_of(a)):
				wildlife.take(a)
		elif lure.t > TRAP_COME:
			_let_go_trap(cell)
	for cell in traps:
		var e: Dictionary = traps[cell]
		if _lured.has(cell) or _fish_trap_shut(e):
			continue
		var mid := PlacedScript.center(e)
		var eager := FishingScript.eagerness(fishing.fish_around(mid, float(Items.get_item(e.item).fish_trap.chance) * CELL)) if fishing != null else 1.0
		if _trap_rng.randf() >= (FISH_LURE if _fish_baited(e) else FISH_BARE) * eager:
			continue
		var best = null
		var best_d: float = float(Items.get_item(e.item).fish_trap.chance) * CELL
		for a in wildlife.animals:
			if a.gone or a.hurt > 0.0 or a.bait.is_finite() or FishingScript.catch_of(a) == "":
				continue
			var d := Vector2(a.pos.x - mid.x, a.pos.z - mid.z).length()
			if d < best_d:
				best = a
				best_d = d
		# Out of its hours of biting a fish comes only by its `off_hours` (Fishing.hours_chance).
		if best != null and _trap_rng.randf() >= FishingScript.hours_chance(best, clock):
			best = null
		if best != null:
			best.bait = Vector3(mid.x, best.pos.y, mid.z)
			best.think = 0.0
			_lured[cell] = {"a": best, "t": 0.0}
	step_far_fish(traps)


## The fish traps `traps` (by cell) far from every player catch by chance over the days of
## the clock since the last look (_fish_at): on average one fish
## in the item's `fish_trap.days` days with bait (one eaten), FISH_BARE_DAYS times as seldom
## without, of a kind that lives in the water's biome, picked by how many of each live in a
## school (`count`); fewer where its district is fished out (Wildlife.present).
func step_far_fish(traps: Dictionary) -> void:
	var days := _fish_days_since()
	if days <= 0.0:
		return
	for cell: Vector3i in traps:
		var e: Dictionary = traps[cell]
		if _lured.has(cell) or _fish_trap_shut(e) or not trap_far(e):
			continue
		var kinds := far_fish_kinds(e)
		if kinds.is_empty():
			continue
		var mean: float = float(Items.get_item(e.item).get("fish_trap", {}).get("days", 1.0)) * (1.0 if _fish_baited(e) else FISH_BARE_DAYS)
		var kind := _pick_fish(kinds)
		var spec: Dictionary = AiRules.SPECIES[kind]
		# Those of a run are beside the numbers of the land (WildlifeRun), and come the oftener.
		var run := Phenomena.on_run(kind, clock)
		var about: float = 1.0 if run else wildlife.present(kind, wildlife.district_of(PlacedScript.center(e)))
		if _trap_rng.randf() < 1.0 - exp(-days * about * float(spec.get("eager", 1.0)) / mean) and _fish_put_in(e, spec.catch) and not run:
			wildlife.lose(kind, PlacedScript.center(e), false)


## The days of the clock since the last look at the far fish traps (0 at the first).
func _fish_days_since() -> float:
	var now: float = clock.now()
	var days := 0.0 if _fish_at < 0.0 else maxf(now - _fish_at, 0.0)
	_fish_at = now
	return days


## The kinds of fish living in the water of fish trap `e` (swimmers with a `catch` whose
## biomes hold the biome under it, any with none; in its `seasons`), by kind: how many live in a school. In a river a run
## goes up (Phenomena, Wildlife.run_kinds) those of the run too, by how many come.
func far_fish_kinds(e: Dictionary) -> Dictionary:
	var out: Dictionary = wildlife.run_kinds(e.cell)
	var b := trap_biome(e)
	for kind in AiRules.SPECIES:
		var spec: Dictionary = AiRules.SPECIES[kind]
		if not spec.get("swims", false) or spec.get("catch", "") == "" or not Items.has(spec.catch) or int(spec.get("count", 1)) <= 0:
			continue
		var biomes: Array = spec.get("biomes", [])
		if not biomes.is_empty() and (b == BiomesData.NONE or not BiomesData.IDS[b] in biomes):
			continue
		if not wildlife.in_season(spec, clock):
			continue
		out[kind] = maxf(float(spec.get("count", 1)), 1.0)
	return out


## One of `kinds` (kind: weight) by chance, by weight.
func _pick_fish(kinds: Dictionary) -> String:
	var sum := 0.0
	for w: float in kinds.values():
		sum += w
	var roll := _trap_rng.randf() * sum
	for kind: String in kinds:
		roll -= kinds[kind]
		if roll <= 0.0:
			return kind
	return kinds.keys()[-1]


## A fish caught as `catch` goes into fish trap `e`, eating one bait when there is any;
## false (the trap as it was) without the room.
func _fish_put_in(e: Dictionary, catch: String) -> bool:
	if catch == "" or e.items.add(catch, 1) < 1:
		return false
	var bait: String = Items.get_item(e.item).get("fish_trap", {}).get("bait", "")
	if bait != "":
		e.items.remove(bait, 1)
	return true


## Whether trap `e` is a crayfish trap (its item's `night_catch.item`).
static func is_night_trap(e: Dictionary) -> bool:
	return Items.get_item(e.item).get("night_catch", {}).get("item", "") != ""


## How many of its `night_catch.item` crayfish trap `e` holds.
static func night_in(e: Dictionary) -> int:
	return e.items.count(Items.get_item(e.item).night_catch.item) if e.items != null else 0


## The days of darkness between the clock's times `from` and `to` (days): the hours before sunrise
## and after sunset of each day between them, by today's length of the day.
func dark_days(from: float, to: float) -> float:
	if to <= from:
		return 0.0
	from = maxf(from, to - NIGHT_DAYS_MOST)
	var rise: float = clock.sunrise() / 24.0
	var down: float = clock.sunset() / 24.0
	var dark := 0.0
	for d in range(floori(from), floori(to) + 1):
		for span: Vector2 in [Vector2(d, d + rise), Vector2(d + down, d + 1.0)]:
			dark += maxf(minf(span.y, to) - maxf(span.x, from), 0.0)
	return dark


## The crayfish traps `traps` looked at (see the top): over the darkness since the last look each
## takes a Poisson count of catches; one comes for certain while a bait is in it (eating it), else
## `night_catch.bare` of the times, while it has room.
func step_night_traps(traps: Array) -> void:
	var now: float = clock.now()
	var dark := 0.0 if _night_at < 0.0 else dark_days(_night_at, now)
	_night_at = now
	if dark <= 0.0:
		return
	var night: float = maxf(1.0 - (clock.sunset() - clock.sunrise()) / 24.0, 0.05)
	for e: Dictionary in traps:
		if e.items == null or world.frozen_at(e.cell.x, e.cell.z):
			continue
		var rec := Items.get_item(e.item)
		var mean: float = float(rec.get("night_catch", {}).get("mean", 2.0)) * dark / night
		for i in _poisson(mean):
			if night_in(e) >= int(rec.get("night_catch", {}).get("holds", 6)):
				break
			var bait := _night_bait(e)
			if bait == "" and _trap_rng.randf() >= float(rec.get("night_catch", {}).get("bare", 0.25)):
				continue
			if e.items.add(rec.night_catch.item, 1) < 1:
				break
			if bait != "":
				e.items.remove(bait, 1)


## One of the baits of crayfish trap `e` lying in it, "" for none.
static func _night_bait(e: Dictionary) -> String:
	for bait: String in Items.get_item(e.item).get("night_catch", {}).get("bait", []):
		if e.items.count(bait) > 0:
			return bait
	return ""


## A count drawn by chance with mean `mean` (Knuth's way; few catches a night).
func _poisson(mean: float) -> int:
	if mean <= 0.0:
		return 0
	var limit := exp(-minf(mean, 30.0))
	var k := 0
	var p := _trap_rng.randf()
	while p > limit and k < 64:
		k += 1
		p *= _trap_rng.randf()
	return k


## Whether no player is within SPAWN_REACH of trap `e`, so no animal lives around it.
func trap_far(e: Dictionary) -> bool:
	var mid := PlacedScript.center(e)
	var reach: float = float(wildlife.SPAWN_REACH) * CELL
	for who in people:
		if Vector2(who.position.x - mid.x, who.position.z - mid.z).length() <= reach:
			return false
	return true


## The chance that an animal of `kind` is caught in far trap `e` over `days` days: none
## on the ground of a biome it does not live in (any, with no biomes), less where it only strays to
## (Wildlife.lives_in) and where its district is hunted out (Wildlife.present).
func far_catch_chance(kind: String, e: Dictionary, days: float) -> float:
	var spec: Dictionary = AiRules.SPECIES[kind]
	var mean: float = float(spec.get("trap_days", 0.0))
	if mean <= 0.0:
		return 0.0
	var about := Yard.Wildlife.lives_in(spec, trap_biome(e))
	if about <= 0.0 or (spec.get("swims", false) and not trap_by_water(e)):
		return 0.0
	if wildlife != null:
		about *= wildlife.present(kind, wildlife.district_of(PlacedScript.center(e)))
	return 1.0 - exp(-days * about / mean)


## Whether water lies within the `trap` reach of trap `e` (a swimmer, a duck, comes ashore
## to it only from there): looked at while its chunk is kept and remembered by cell; false
## while it never was.
func trap_by_water(e: Dictionary) -> bool:
	if _trap_water.has(e.cell):
		return _trap_water[e.cell]
	if world.chunk_at(e.cell.x, e.cell.z) == null:
		return false
	var r := ceili(float(Items.get_item(e.item).get("trap", 0.0)))
	var near := false
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dz * dz <= r * r and world.water_col(e.cell.x + dx, e.cell.z + dz) != 0:
				near = true
				break
		if near:
			break
	_trap_water[e.cell] = near
	return near


## The biome under trap `e`, in fresh water that of the land round it (Wildlife.water_biome), also
## where its chunk is not kept (a far trap's is mostly forgotten: things set down do not keep a
## chunk): laid out by the generator (WorldGen.biome_of) and remembered by cell.
func trap_biome(e: Dictionary) -> int:
	var b: int = _trap_biome.get(e.cell, BiomesData.NONE)
	if b != BiomesData.NONE:
		return b
	var gen = wildlife.gen if wildlife != null else null
	b = wildlife.water_biome(e.cell.x, e.cell.z) if gen != null else world.biome_at(e.cell.x, e.cell.z)
	if b != BiomesData.NONE:
		_trap_biome[e.cell] = b
	return b


## Animal `a` caught in trap `e`: it eats a bait and sits in it as its `trapped` item, or
## dies in a snare's noose.
func _catch(e: Dictionary, a) -> void:
	a.bait = Vector3.INF
	if PlacedScript.is_big_trap(e):
		wildlife.catch_in(e, a)
		return
	if _put_in(e, a.kind, a.tint):
		wildlife.take(a)


## An animal of `kind` (of tint `tint`) eats one of its baits in trap `e` and sits in it as
## its `trapped` item, or, in a snare (`trap_picky`), its body is left lying in it; false
## (the trap as it was) without the bait or the room.
func _put_in(e: Dictionary, kind: String, tint := 0) -> bool:
	var bait: String = _trap_baits(e).get(kind, "")
	if bait == "" or e.items.remove(bait, 1) < 1:
		return false
	var spec: Dictionary = AiRules.SPECIES[kind]
	if Items.get_item(e.item).get("trap_picky", false):
		if not _snare_body(e, kind, tint):
			e.items.add(bait, 1)
			return false
		return true
	if e.items.add(spec.trapped, 1) < 1:
		e.items.add(bait, 1)
		return false
	return true


## The body of an animal of `kind` left lying in snare `e`, across its mouth (seen side on from
## the front), found there by the eaters (Wildlife.bodies) and picked up like a hunt's;
## false for a kind without a carcass or a death frame to lie on.
func _snare_body(e: Dictionary, kind: String, tint: int) -> bool:
	var spec: Dictionary = AiRules.SPECIES[kind]
	var carcass: String = spec.get("carcass", "")
	if carcass == "" or not Items.has(carcass) or int(spec.get("death", 0)) <= 0:
		return false
	var mid := PlacedScript.center(e)
	mid.y = float(e.cell.y) * CELL
	var body := {"n": 1, "body": kind}
	if tint != 0:
		body.tint = tint
	var key := WorldData.chunk_key(e.cell.x, e.cell.z)
	var d: Array = world.add_drop(carcass, mid, Vector2(1.0, 0.0).rotated(-PI * 0.5 * int(e.get("turn", 0))).angle(), body)
	if d.is_empty():
		return false
	wildlife.note_body(key, d)
	drops_changed.emit(key)
	return true


## The animal coming to the trap at `cell` turns away.
func _let_go_trap(cell: Vector3i) -> void:
	var a = _lured[cell].a
	_lured.erase(cell)
	if not a.gone:
		a.bait = Vector3.INF
		a.think = 0.0
