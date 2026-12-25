extends RefCounted
## The feet of one who walks, the player or another of the players: what they leave on the ground (Tracks) as the figure
## goes from frame to frame (`go`). Walking, a boot's print every STRIDE, left and right in turn; on skates the blades'
## lines. A jump leaves both its ends: where they pushed off (the foot they ran on, or both when they stood) and where
## they came down (Tracks.land), the harder the higher they fell from. A drop off a low ledge is taken on one foot.
## Nothing is left where they swim, wade, sit in a vessel or are carried (`rest`), nor over a move at once (LEAP). The fog
## on the ground parts behind them all the same, and is blown aside where they come down (FogWays).

const Tracks := preload("res://src/client/world/tracks.gd")
const FogWays := preload("res://src/client/world/fog_ways.gd")

const CELL := Tracks.CELL
## World units walked from one print to the next.
const STRIDE := 0.55
## Farther than this in one frame (world units) they were moved there (a teleport, a respawn), not walked.
const LEAP := 2.0
## Off the ground, this many cells up from the lowest the feet were: they jumped, they did not step off a ledge.
const RISE := 0.12
## Coming down by this many cells is a drop, taken on one foot; ...
const DROP := 0.5
## ...by this many (or out of a jump) on both.
const FALL := 1.2
## Going faster than this (world units a second) they run: they push off with one foot and come down one ahead.
const RUN := 1.0
## Pushing off on the run leaves no second print this near the last one (world units).
const NEAR := 0.25
## How far each way the blades cut in where one on skates comes down (world units).
const CUT := 0.16
## The fog on the ground parts behind them every so many world units, by a vessel over a way this many times as wide.
const FOG_STEP := 0.25
const FOG_ABOARD := 1.4

## The map of the prints (Tracks).
var tracks
## Where their last print is; where they are, when they leave none.
var at := Vector3.ZERO
## Whether the left foot made it.
var left := false
## Their stride on skates (Tracks.skate).
var gait := [0.0, false]
## Where the feet were a frame ago, how fast they went over the ground (world units a second) and the way they last went
## (x east, y south).
var _was := Vector3.INF
var _speed := 0.0
var _way := Vector2(0.0, 1.0)
## Where they went lately through the fog, the last place at the end, no farther back than it parts wholly.
var _trail := PackedVector3Array()
## Where they last stood and whether on skates; INF when they pushed off already, or came out of the water.
var _stood := Vector3.INF
var _skated := false
## Off the ground: whether they are, whether they jumped, whether they go up now, the highest they were and the lowest
## place since they last went down.
var _up := false
var _jumped := false
var _rising := false
var _top := 0.0
var _low := Vector3.ZERO


func _init(prints) -> void:
	tracks = prints


## They are at `to` and leave nothing on the ground: afloat, `aboard` a vessel, carried, or moved there at once.
func rest(to: Vector3, aboard := false) -> void:
	_part_fog(to, FOG_ABOARD if aboard else 1.0)
	at = to
	_was = to
	_stood = Vector3.INF
	_up = false


## `delta` seconds later their feet are at `to` (world units), on the `ground` or in the air; `skates`: on skates on ice,
## `pushing` with a foot or coasting. Whether they have come there on foot, over the ground.
func go(to: Vector3, ground: bool, skates: bool, pushing: bool, delta: float) -> bool:
	var step := Vector2(to.x - _was.x, to.z - _was.z)
	if step.length() > LEAP:
		rest(to)
		return false
	var speed := step.length() / maxf(delta, 0.001)
	if step.length() > 0.001:
		_way = step
	if not ground:
		_fly(to, speed)
		if _jumped:
			# (Nothing parts the fog in a jump: the way breaks off there.)
			_trail.clear()
		else:
			_part_fog(to)
		_was = to
		return false
	_part_fog(to)
	if _up:
		_come_down(to, speed, skates)
	if skates:
		if _far(to) >= Tracks.SCRATCH_STEP:
			tracks.skate(at, to, pushing, gait)
			at = to
	elif _far(to) >= STRIDE:
		_way = Vector2(to.x - at.x, to.z - at.z)
		_step(to)
	_stood = to
	_skated = skates
	_speed = speed
	_was = to
	return true


## The fog on the ground parts behind them as they come to `to`, over a way `wide` times a walker's.
func _part_fog(to: Vector3, wide := 1.0) -> void:
	var step := _apart(_trail[-1], to) if not _trail.is_empty() else INF
	if step < FOG_STEP:
		return
	if step > LEAP:
		_trail.clear()
	_trail.append(to)
	var back := _trail.size() - 1
	var gone := 0.0
	while back > 0 and gone < FogWays.BEHIND * wide:
		back -= 1
		gone += _apart(_trail[back], _trail[back + 1])
	_trail = _trail.slice(back)
	if gone > 0.0 and tracks is Tracks:
		tracks.trample.fog.part(to, _trail[0], gone, wide)


## How far `to` is from the last print over the ground, in world units.
func _far(to: Vector3) -> float:
	return _apart(at, to)


## How far `a` is from `b` over the ground, in world units.
static func _apart(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## The next foot's print at `to`.
func _step(to: Vector3) -> void:
	left = not left
	tracks.leave(to, _way, left, true, 1.0)
	at = to


## In the air at `to`: a jump is told by going up. Going up again out of a fall they touched the ground between two
## frames (another player hopping on: a place of theirs comes a few times a second), and jumped off it.
func _fly(to: Vector3, speed: float) -> void:
	if not _up:
		_up = true
		_jumped = false
		_rising = false
		_top = _was.y
		_low = _was
	if _rising:
		_top = maxf(_top, to.y)
		_rising = to.y > _top - RISE * CELL
		_low = to
		return
	if to.y <= _low.y:
		_low = to
	elif to.y >= _low.y + RISE * CELL:
		if _top - _low.y >= DROP * CELL:
			# The ground they touched is no higher than the lowest place they were seen at.
			_come_down(Vector3(_low.x, floorf(_low.y / CELL + 0.05) * CELL, _low.z), speed, false)
			_up = true
		else:
			_push_off()
		_jumped = true
		_rising = true
		_top = to.y


## They jump off where they stood: a runner off one foot, one who stood off both.
func _push_off() -> void:
	if not _stood.is_finite() or _skated:
		return
	if _speed <= RUN:
		tracks.land(_stood, _way, 0.0, false, left)
	elif _far(_stood) >= NEAR:
		_step(_stood)
	_stood = Vector3.INF


## Their feet come down at `to` going `speed`: on both out of a jump or a fall, on one off a ledge; a lower one is no
## drop, the stride goes on.
func _come_down(to: Vector3, speed: float, skates: bool) -> void:
	_up = false
	var fall := (_top - to.y) / CELL
	if not _jumped and fall < DROP:
		return
	if tracks is Tracks and (_jumped or fall >= FALL):
		tracks.trample.fog.blow(to, fall)
	if skates:
		var cut := Vector3(_way.x, 0.0, _way.y).normalized() * CUT
		tracks.skate(to - cut, to + cut, false, gait)
	elif _jumped or fall >= FALL:
		left = not left
		tracks.land(to, _way, fall, speed > RUN, left)
	else:
		_step(to)
	at = to
