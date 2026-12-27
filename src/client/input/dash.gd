extends RefCounted
## The dash asked for (Dashes, backlog 2ав.2; the user's picks 2026-12-27): by the stick pushed twice the same way in a quick
## row, as a walking key pressed twice, or by the HUD's button «Dash», shown only with an enemy near (Shield.enemy): the
## setting `dash_by` says which. The key «dash» works with either. The body goes at once; the server pays (Protocol.DASH).

const Dashes := preload("res://src/shared/game/dashes.gd")
const Keys := preload("res://src/client/input/keys.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")

## The setting's values.
const BY_PUSH := 0
const BY_BUTTON := 1
## How far the stick is out for a push and back for the end of one; how long the first push may last and the pause between the
## two (seconds), and how straight the second goes along the first (a cosine).
const OUT := 0.8
const BACK := 0.35
const PUSH_MOST := 0.28
const PAUSE_MOST := 0.28
const SAME_WAY := 0.75
const STAYS := 3.0
const LOOK_EVERY := 0.2

var game
var by := BY_PUSH
## Whether an enemy is, or was a moment ago, near (the button shows then).
var near := false
var _clock := 0.0
## The push going on: whether the stick is out, its way and when it began; when the last short one ended (-INF none).
var _out := false
var _way := Vector2.ZERO
var _since := 0.0
var _ended := -INF
var _again := 0.0
var _key_was := false
var _look_in := 0.0
var _stay := 0.0


func _init(g) -> void:
	game = g


## Runs a frame; `free`: the player has the body (no window over the world).
func step(delta: float, free: bool) -> void:
	_clock += delta
	_again = maxf(0.0, _again - delta)
	_watch(delta)
	var key: bool = free and Keys.held("dash")
	if key and not _key_was:
		press()
	_key_was = key
	if by == BY_PUSH and free:
		_pushes(_stick())
	else:
		_out = false
		_ended = -INF


## Whether the HUD shows its button.
func offered() -> bool:
	return by == BY_BUTTON and near


## The button or the key: the way the body is walked, else back from the enemy near, else the way it faces.
func press() -> void:
	var way: Vector2 = game.player.body.move_input
	if way.length() < 0.1:
		var foe: Vector3 = game.controls.shield.enemy()
		var me: Vector3 = game.player.position
		way = Vector2(me.x - foe.x, me.z - foe.z) if foe.is_finite() else Vector2(game.character.facing_step())
	go(way)


## Dashes along `way` (over the ground), where the body may and has the strength.
func go(way: Vector2) -> void:
	if _again > 0.0 or way.length() < 0.1 or not Dashes.able(game.character) or not game.player.body.on_ground:
		return
	if not game.character.vitals.can("dash"):
		game.character.nag("dash", "[no_strength_to_dash]")
		return
	_again = Dashes.EVERY
	Dashes.push(game.player.body, way)
	game.net.request(Protocol.DASH, [way.normalized()])
	if game.fight_fx != null:
		game.fight_fx.dashed(way)


## The stick and the walking keys as they are pushed on the screen.
func _stick() -> Vector2:
	var v: Vector2 = game.hud.stick_value() if game.controls.touch else Vector2.ZERO
	if not game.controls._typing():
		v += Vector2(float(Keys.held("walk_right")) - float(Keys.held("walk_left")),
			float(Keys.held("walk_down")) - float(Keys.held("walk_up")))
	return v


func _pushes(v: Vector2) -> void:
	if not _out and v.length() >= OUT:
		_out = true
		var way := v.normalized()
		if _clock - _ended <= PAUSE_MOST and way.dot(_way) >= SAME_WAY:
			_ended = -INF
			_since = -INF
			go(PixelView.world_dir(way))
			return
		_way = way
		_since = _clock
	elif _out and v.length() <= BACK:
		_out = false
		_ended = _clock if _clock - _since <= PUSH_MOST else -INF


func _watch(delta: float) -> void:
	_stay = maxf(0.0, _stay - delta)
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOK_EVERY
	if by == BY_BUTTON and game.controls.shield.enemy().is_finite():
		_stay = STAYS
	near = _stay > 0.0
