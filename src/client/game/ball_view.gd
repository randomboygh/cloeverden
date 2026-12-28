extends RefCounted
## The balls lying about (an item's `ball`) as they are drawn. One that was kicked (Protocol.BALL) rolls by the very steps
## the server reckons (BallRoll), turning over as it goes, heard as it is kicked and at each thing it strikes. The server
## moves its record where it came to rest (Placed.roll_to: gone from one cell, set down in another): the ball goes on
## there from where it is drawn, not dropped anew. Owned by Props, which tells it of the things as they come and go.

const Items := preload("res://src/shared/content/items.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const BallRoll := preload("res://src/shared/game/placed/ball_roll.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")

const CELL := WorldData.CELL
## The middle of its model in its voxels, a voxel's size, and its radius (world units).
const MIDDLE := Vector3(4.0, 4.0, 4.0)
const VOXEL := 1.0 / 16.0
const RADIUS := 4.0 * VOXEL
## Seconds it waits, its roll over, for the server's word where it lies; then it rolls to the middle of its cell this fast
## (world units a second).
const WAIT := 0.25
const CREEP := 1.2
## Milliseconds after its record went from one cell in which it is met again in another, and how far that may be (world units).
const MEET_MS := 250
const MEET_FAR := 2.5
## The speed (cells a second) it is heard at full loudness, struck or kicked.
const LOUD := 10.0

var game
## The balls by the cell of their records: {node, at (its middle on the ground), basis, roll (BallRoll, null: none), wait}.
var _balls := {}
## The cells of those that move.
var _moving := {}
## The ball whose record has just gone: {item, ball, ms}.
var _gone := {}
## How the balls are pressed now (_pressed): the view turned or tilted, they are all set anew.
var _shape := Basis.IDENTITY


func _init(g) -> void:
	game = g


## Ball `e` came, drawn as `node`. True for the one just rolled there: it goes on from where it was.
func add(e: Dictionary, node: MeshInstance3D) -> bool:
	var rest: Vector3 = game.placed.ball_rest(e.cell)
	var b := {"node": node, "at": rest, "basis": Basis.IDENTITY, "roll": null, "wait": 0.0}
	var met: bool = not _gone.is_empty() and _gone.item == e.item and Time.get_ticks_msec() - int(_gone.ms) < MEET_MS \
		and rest.distance_to(_gone.ball.at) < MEET_FAR
	if met:
		b.merge({"at": _gone.ball.at, "basis": _gone.ball.basis, "roll": _gone.ball.roll}, true)
		_gone = {}
		_moving[e.cell] = true
	_balls[e.cell] = b
	_place(b)
	return met


## The ball at `cell` was taken away, or its record goes to where it rolled.
func remove(cell: Vector3i, item: String) -> void:
	if not _balls.has(cell):
		return
	_gone = {"item": item, "ball": _balls[cell], "ms": Time.get_ticks_msec()}
	_balls.erase(cell)
	_moving.erase(cell)


## The ball at `cell` was kicked at `at` (world units) and rolls at `way` (cells a second) (Protocol.BALL).
func kicked(cell: Vector3i, at: Vector3, way: Vector2) -> void:
	if not _balls.has(cell):
		return
	var b: Dictionary = _balls[cell]
	b.roll = BallRoll.new(game.world, at, way)
	_moving[cell] = true
	_hear(b, way.length())


func update(delta: float) -> void:
	if not _balls.is_empty() and _shape != _pressed():
		_shape = _pressed()
		for b: Dictionary in _balls.values():
			if is_instance_valid(b.node):
				_place(b)
	for cell: Vector3i in _moving.keys():
		var b: Dictionary = _balls[cell]
		if not is_instance_valid(b.node):
			_balls.erase(cell)
			_moving.erase(cell)
			continue
		var was: Vector3 = b.at
		if b.roll != null:
			b.roll.step(delta)
			b.at = b.roll.shown()
			for fast in b.roll.struck:
				_hear(b, fast * 0.6)
			b.roll.struck.clear()
			if not b.roll.rolling:
				b.roll = null
				b.wait = WAIT
		elif b.wait > 0.0:
			b.wait -= delta
		else:
			var rest: Vector3 = game.placed.ball_rest(cell)
			b.at = b.at.move_toward(rest, CREEP * delta)
			if b.at == rest:
				_moving.erase(cell)
		_turn(b, b.at - was)
		_place(b)


func _hear(b: Dictionary, fast: float) -> void:
	if game.sound != null:
		game.sound.play("ball_kick", b.at, clampf(fast / LOUD, 0.15, 1.0))


## Ball `b` turns over as it rolls by `way` (world units) along the ground.
static func _turn(b: Dictionary, way: Vector3) -> void:
	var run := Vector2(way.x, way.z).length()
	if run > 0.0001:
		b.basis = (Basis(Vector3(way.z, 0.0, -way.x) / run, run / RADIUS) * b.basis).orthonormalized()


## How a ball is pressed to look round: the view draws the ground and the heights both at their full length
## (PixelView.squash, .slope), so a true ball looks an egg. It is made shorter up and along the view, not across it.
static func _pressed() -> Basis:
	var less := 1.0 - 1.0 / Vector2(PixelView.squash, PixelView.slope).length()
	var u := PixelView.up
	return Basis(Vector3(1.0 - less * u.x * u.x, 0.0, -less * u.x * u.y), Vector3(0.0, 1.0 - less, 0.0),
		Vector3(-less * u.x * u.y, 0.0, 1.0 - less * u.y * u.y))


## Ball `b` drawn where it is now, turned as it rolled; its box goes with it (Props.fit).
func _place(b: Dictionary) -> void:
	var node: MeshInstance3D = b.node
	var press := _pressed()
	var form := press * (b.basis as Basis).scaled(Vector3.ONE * VOXEL)
	node.transform = Transform3D(form, b.at + Vector3(0.0, RADIUS * press.y.y, 0.0) - form * MIDDLE)
	if game.props != null:
		game.props.fit(node)
