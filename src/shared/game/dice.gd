extends RefCounted
## The randomness of the game's rules (audit TEST-4). The rules never call the global
## randf()/randi() or make an RNG of their own seeded by the clock: they roll here, and a
## rule object that keeps its own generator (Wildlife, Clock, Fishing, …) takes one from
## `fresh()`. So `reseed` makes every roll after it repeat: the unit test runner reseeds
## before each file, so a test's random draws are the same on every run and machine
## (lint: no bare randf/randi/RandomNumberGenerator.new() in src/shared/game/).
## Generators seeded on purpose from a place and a day (hash([cell, day])) stay as they are.

static var _rng := _random()


static func _random() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.randomize()
	return r


## Makes the rolls after it repeat for the same `value`.
static func reseed(value: int) -> void:
	_rng.seed = value


## A number in [0, 1].
static func unit() -> float:
	return _rng.randf()


## A number in [from, to].
static func between(from: float, to: float) -> float:
	return _rng.randf_range(from, to)


## A whole number in [0, n).
static func below(n: int) -> int:
	return _rng.randi() % maxi(n, 1)


## An angle in [0, TAU]: how a dropped thing lies.
static func angle() -> float:
	return _rng.randf() * TAU


## A generator of its own for a rule object, seeded from these dice.
static func fresh() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = _rng.randi()
	return r
