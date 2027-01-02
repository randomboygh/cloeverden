extends "res://tests/unit/test_case.gd"
## How many beasts live where (plan/design/creatures-ai.md, «Популяции и плотность»;
## WildlifeHerds): a kill by people leaves its district short and frightened, a catch only
## short, the eaten by beasts and the tamed are not counted; a district short gets no new
## ones, fills again slowly from around and fast in spring, its hunters leave it hungry, fear
## fades, and the numbers come back from a save.

const RABBIT := "animals:rabbit"
const FOX := "animals:fox"


func run() -> void:
	var w := _meadow()
	_test_kills(w)
	_test_spawn(w)
	_test_days(w)
	_test_save(w)


## A flat meadow of grass, its top at cell 5: all of it one district.
func _meadow() -> WorldData:
	var size := WorldData.CHUNK * 4
	var w := WorldData.new(8, Vector2i(size, size))
	for z in size:
		for x in size:
			w.set_cell(x, 5, z, Mat.GRASS)
	return w


## Wildlife on meadow `w`, its chunks settled with a full share of rabbits and foxes, the one
## of the people far off.
func _life(w: WorldData) -> Wildlife:
	var life := Wildlife.new()
	life.world = w
	life.clock = Clock.new()
	var far := Who.new()
	far.position = Vector3(-5000.0, 3.0, -5000.0)
	life.people = [far]
	for key: Vector2i in w.chunks:
		life._settled[key] = {RABBIT: 1.0 / Wildlife.ROAM_CHUNKS, FOX: 1.0 / Wildlife.ROAM_CHUNKS}
	return life


func _animal(life: Wildlife, kind: String) -> Wildlife.Animal:
	var a := Wildlife.Animal.new()
	a.kind = kind
	a.pos = Vector3(WorldData.CHUNK * 2, 6, WorldData.CHUNK * 2) * WorldData.CELL
	a.target = a.pos
	a.health = maxi(1, AiRules.SPECIES[kind].health)
	life.animals.append(a)
	life._kin_of = -1
	return a


func _test_kills(w: WorldData) -> void:
	var life := _life(w)
	life.density = 1.0
	var d := Vector2i.ZERO
	_check(life.numbers(RABBIT, d) == 1.0 and life.present(RABBIT, d) == 1.0, "a district no one hunted is full")
	_check(life.held(RABBIT, d) > 0.0, "a district holds some rabbits")
	var hunter := Who.new()
	hunter.position = Vector3.ZERO
	var a := _animal(life, RABBIT)
	_check(life.hurt(a, 100, hunter.position, hunter), "the rabbit is killed")
	var after := life.numbers(RABBIT, d)
	_check(after < 1.0, "a rabbit killed leaves its district short")
	_check(life.fear.get(d, 0.0) > 0.0 and life.present(RABBIT, d) < after, "a kill frightens the district: fewer are about")
	var fear: float = life.fear[d]
	life.take(_animal(life, RABBIT))
	_check(life.numbers(RABBIT, d) < after, "a rabbit taken in a trap leaves it shorter")
	_check(life.fear[d] == fear, "a quiet catch frightens no one")
	var tame := _animal(life, RABBIT)
	tame.owner = 1
	var short := life.numbers(RABBIT, d)
	life.hurt(tame, 100, hunter.position, hunter)
	_check(life.numbers(RABBIT, d) == short, "a tamed one is no one's numbers")
	var fox := _animal(life, FOX)
	fox.state = "hunt"
	fox.prey = _animal(life, RABBIT)
	fox.pos = fox.prey.pos
	life._catch(fox, AiRules.SPECIES[FOX])
	_check(life.numbers(RABBIT, d) == short, "the beasts' kills are not counted")
	for i in 100:
		life.lose(RABBIT, Vector3.ZERO, false)
	_check(life.numbers(RABBIT, d) == 0.0, "a district can be hunted out")


func _test_spawn(w: WorldData) -> void:
	var life := _life(w)
	life.density = 20.0
	var d := Vector2i.ZERO
	life.herds[d] = {RABBIT: 0.0}
	for key: Vector2i in w.chunks:
		life._populate_chunk(key)
	_check(life.count(RABBIT) == 0, "no rabbits come into a district hunted out")
	_check(life.count(FOX) > 0, "the foxes still come")
	life._refill()
	_check(life.count(RABBIT) == 0, "none are made up for there either")
	# Of several people each is noted in a frame of its own, and in the end as if all were at once.
	var one := Who.new()
	one.position = Vector3.ZERO
	var other := Who.new()
	other.position = Vector3(6.0, 0.0, 0.0)
	life.people = [one, other]
	for key: Vector2i in w.chunks:
		life._populate_chunk(key)
	life.animals.clear()
	life._plan_refill()
	var all := life._refills.size()
	var of_one := life._refills.filter(func(job: Array) -> bool: return job[2] == one.position).size()
	_check(of_one > 0 and of_one < all, "there is something to make up for round both (%d of %d)" % [of_one, all])
	life._refills.clear()
	life.respawn_timer = Wildlife.RESPAWN_EVERY
	life.update(0.01)
	_check(life._refills.size() == all - of_one, "one of the people is noted in a frame (%d of %d)" % [life._refills.size(), all])
	_check(life._refill_round == [one], "the other waits for what is noted to be done")


func _test_days(w: WorldData) -> void:
	var life := _life(w)
	var d := Vector2i.ZERO
	life.clock.season = 1
	life.herds[d] = {RABBIT: 0.2}
	life.fear[d] = 1.0
	life.step_herds()
	life.clock.day += 5
	life.step_herds()
	var summer := life.numbers(RABBIT, d)
	_check(summer > 0.2 and summer < 0.4, "in summer a district fills only slowly from around: " + str(summer))
	_check(life.fear.get(d, 0.0) < 0.5, "fear fades in some days")
	_check(life.numbers(FOX, d) < 1.0, "foxes leave a district short of rabbits")
	life.clock.season = Clock.SPRING
	life.clock.day += 5
	life.step_herds()
	_check(life.numbers(RABBIT, d) > summer + 0.2, "in spring the young are born: " + str(life.numbers(RABBIT, d)))
	for i in 4:
		life.clock.day += 7
		life.step_herds()
	_check(not life.herds.get(d, {}).has(RABBIT), "a spring fills a district full again")
	for i in 20:
		life.clock.day += 7
		life.step_herds()
	_check(life.herds.is_empty() and life.fear.is_empty(), "a district full and calm is no longer kept")


func _test_save(w: WorldData) -> void:
	var life := _life(w)
	life.herds[Vector2i(-3, 2)] = {RABBIT: 0.25, FOX: 0.5}
	life.fear[Vector2i(1, -1)] = 0.4
	var saved: Variant = JSON.parse_string(JSON.stringify(life.herds_to_dict()))
	var back := _life(w)
	back.herds_from_dict(saved)
	_check(back.numbers(RABBIT, Vector2i(-3, 2)) == 0.25 and back.numbers(FOX, Vector2i(-3, 2)) == 0.5, "the numbers come back from a save")
	_check(is_equal_approx(back.fear.get(Vector2i(1, -1), 0.0), 0.4), "the fear comes back from a save")
	back.herds_from_dict({"herds": [[0.5, 0, {RABBIT: 0.1}], [0, 0, {"nobody": 0.1, RABBIT: "x"}], "junk", [1, 1, {RABBIT: INF}]],
		"fear": [[0, 0, -1.0], [0, 0]]})
	_check(back.herds.is_empty() and back.fear.is_empty(), "what is not of a save's shape is left out")
