extends "res://src/shared/game/wildlife_traps.gd"
## Wildlife, what the beasts of the water's edge do (decision 375, backlog 2ав line 13): a frightened turtle or grass snake that
## stays where it is (its kind's `freezes`), and a bird that fishes in the shallows (`fishes`, `wades`),
## unseen by the fish and the frogs as long as it is on foot. How a crocodile lies in
## wait is with the blows (`ambush`, `strike: lunge`: WildlifeStrikes).
##   - `freezes: shell`: from any threat near it draws into its shell (the state "freeze") and comes out once all is quiet. No
##     beast hunts it there, and a blow takes one health at most.
##   - `freezes: dead`: it flees as any other; one come right up to it or a blow makes it play dead, belly up, for a while;
##     then it slips away, and does not do so again for CALM seconds.
## In the water both swim away instead.

## The seconds one stays in its shell after the last fright, and how long one lies as if dead.
const SHELL_STAYS := 4.0
const DEAD_LIES := 6.0
## How near a threat makes one play dead (world units).
const DEAD_FROM := 1.6
## How far off its prey one that fishes goes for it on foot (world units).
const FISHES_FROM := 3.0


## Whether `a` stays frozen now, whatever is about.
func _still_frozen(a: Animal) -> bool:
	if a.state != "freeze" or a.idle <= 0.0:
		return false
	a.target = a.pos
	return true


## Animal `a` with a threat `d` world units off (`what`: Animal.cause) freezes, if that is its kind's way and it is on land.
func _freezes(a: Animal, spec: Dictionary, d: float, what: String) -> bool:
	if spec.freezes == "" or water_top(a.pos.x, a.pos.z) > -INF or a.hop > 0.0 or what == "fire":
		return false
	if spec.freezes == "dead":
		if a.calm > 0.0 or d > DEAD_FROM and what != "hurt":
			return false
		a.calm = DEAD_LIES + CALM
		a.hurt = 0.0
	a.idle = SHELL_STAYS if spec.freezes == "shell" else DEAD_LIES
	a.state = "freeze"
	a.cause = what
	a.target = a.pos
	a.vel = Vector2.ZERO
	return true


## A blow at one drawn into its shell takes one health at most.
func hurt(a: Animal, power: int, from: Vector3, by = null, lands := 0.0) -> bool:
	if a.state == "freeze" and AiRules.SPECIES[a.kind].freezes == "shell":
		power = mini(power, 1)
	return super(a, power, from, by, lands)


## Whether `o` fishes on foot, step by step: what it is after does not see it before it is caught.
func _stalks(o: Animal) -> bool:
	return not o.flying and AiRules.SPECIES[o.kind].fishes


## Whether `a` may hunt `o`, which is food to it: not one that froze; one that fishes, only what it can walk up to.
func _fair_game(a: Animal, spec: Dictionary, o: Animal) -> bool:
	if o.state == "freeze":
		return false
	return not spec.fishes or a.pos.distance_to(o.pos) < FISHES_FROM and shallows(o.pos.x, o.pos.z, spec.wades) > 0.0
