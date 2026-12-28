extends RefCounted
## The benchmark's trails (Benchmark, `trails`; the case of the novelties): so many beasts of each species that leaves
## one (`track`) in turn walk past the player side by side, each with its trail behind it as long as it is ever read
## (Trails, BeastWay.MOST), told as the server tells them (Protocol.TRAIL). The beasts themselves are nowhere: what is
## timed is the laying and the shading of their prints and the grass lying over along their ways.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const BeastWay := preload("res://src/shared/game/beasts/beast_way.gd")
const RemoteWildlife := preload("res://src/client/net/remote_wildlife.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## World units from one way to the next, how far each sways off its line, and the milliseconds from one point of it to
## the next (a walk of two units a second).
const APART := 1.5
const SWAY := 1.0
const STEP_MS := 400

var _game
var _wild := RemoteWildlife.new()
var _from := Vector3.ZERO
var _since := 0
## How many points of each way are told.
var _told := BeastWay.MOST


## `count` beasts walking past the player of `game`; null where no species leaves a trail.
static func make(game, count: int) -> RefCounted:
	var kinds := AiRules.SPECIES.keys().filter(func(id: String) -> bool: return AiRules.SPECIES[id].track != "")
	if kinds.is_empty():
		return null
	var out := new()
	out._game = game
	out._from = game.player.position
	out._since = Time.get_ticks_msec()
	var trails = game.tracks.trails
	trails.held = BeastWay.MOST * BeastWay.STRIDE
	trails.watch(out._wild)
	for i in count:
		# Numbers no beast of the world has.
		out._wild.take_born([-1 - i, kinds[i % kinds.size()], 0, out._at(i, count, _last())])
		var way := PackedVector3Array()
		for n in BeastWay.MOST:
			way.append(out._at(i, count, n))
		out._wild.take_trail([-1 - i, 0, way])
	return out


## The point numbered `n` of the way of beast `i` of `count`: by the player at the last of those told at first.
func _at(i: int, count: int, n: int) -> Vector3:
	var x := _from.x + (n - _last()) * BeastWay.STRIDE
	var z := _from.z + (i - count / 2) * APART + sin(n * 0.2 + i) * SWAY
	return Vector3(x, _game.world.ground_height(x / WorldData.CELL, z / WorldData.CELL) * WorldData.CELL, z)


static func _last() -> int:
	return BeastWay.MOST - 1


## The beasts walk on by the clock (the same pace at any frame rate).
func step() -> void:
	var count := _wild.animals.size()
	while _told - BeastWay.MOST < (Time.get_ticks_msec() - _since) / STEP_MS:
		for i in count:
			_wild.take_trail([-1 - i, _told, PackedVector3Array([_at(i, count, _told)])])
		_told += 1


func drop() -> void:
	for a in _wild.animals.duplicate():
		_wild.take_gone([a.id])
	_game.tracks.trails.held = 0.0
