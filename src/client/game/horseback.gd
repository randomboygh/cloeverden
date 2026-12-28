extends Node
## The horses under their riders (Riding, docs/systems/wildlife/riding.md), as drawn: each frame, once the player and the
## others are placed, the horse of each rider is put where its rider is and they on its back (Creatures.astride,
## Player.seat). And the ride of the player's own as the server tells it (Protocol.RIDE): what they ride and by which
## numbers (Character.steed), its strength going down between the server's words as the server counts it, and when it
## gallops: the stick pushed to its end for GALLOP_AFTER seconds, while it has strength, never in the water. Spent, it
## walks till it has Riding.FRESH of its strength back. One who drives a cart sits on it, behind the animal (Carts).

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const Riding := preload("res://src/shared/game/beasts/riding.gd")
const Tack := preload("res://src/shared/game/beasts/tack.gd")
const Carts := preload("res://src/client/game/carts.gd")

## The push of the stick from which it is taken as pushed to its end, and how long till the horse gallops.
const FULL_PUSH := 0.95
const GALLOP_AFTER := 0.6
## When in a round of its steps the hooves are heard, and how loud: four even ones at a walk, three close together and a gap at
## a gallop; heard so far (world units).
const WALK_BEATS := [[0.05, 0.75], [0.3, 0.6], [0.55, 0.75], [0.8, 0.6]]
const GALLOP_BEATS := [[0.08, 0.8], [0.24, 0.9], [0.4, 1.0]]
const HEARD := 14.0
## How long the answer to getting off is waited for before asking again (ms).
const OFF_WAIT := 500

## The player got on a horse or off it.
signal changed

var game
## The share of its strength the player's horse has.
var breath := 1.0
var _pushed := 0.0
var _off_asked := -1
## By the animal's number: the figure on it, and how far it was in a round of its steps (Creatures.astride).
var _on := {}
var _rounds := {}


## `g` is the Main node.
func _init(g = null) -> void:
	game = g
	# After the player, the others and the animals have gone where they are this frame.
	process_priority = 1


## The RIDE event's args (Riding.view).
func take(args: Array) -> void:
	var who = game.character
	var was: int = who.steed
	var spec: Dictionary = AiRules.SPECIES.get(args[1], {})
	who.steed = args[0] if not spec.is_empty() and (float(spec.draws) > 0.0 if args[5] else spec.rides) else 0
	who.steed_cart = args[5] and who.steed != 0
	who.steed_kind = args[1] if who.steed != 0 else ""
	who.steed_tired = args[3]
	who.steed_slow = clampf(args[4], 0.0, 1.0)
	var told := clampf(args[2] / 20.0, 0.0, 1.0)
	# The server's word is a moment old, and in whole twentieths: only a real difference is taken.
	if was != who.steed or absf(told - breath) > 0.08:
		breath = told
	if was == who.steed:
		return
	_pushed = 0.0
	_off_asked = -1
	who.gallop = false
	if game.get("controls") != null:
		game.controls.stop_walk()
	if game.get("hud") != null:
		game.hud.refresh_action()
	changed.emit()


## Whether the player rides.
func busy() -> bool:
	return game != null and game.character != null and game.character.steed != 0


## Whether the action button eats what is in the hand rather than gets off.
func eats() -> bool:
	return game.controls != null and game.controls.held() != "" and game.controls.use_of() == "eat"


## Gets off.
func off() -> void:
	if _off_asked < 0 or Time.get_ticks_msec() - _off_asked > OFF_WAIT:
		_off_asked = Time.get_ticks_msec()
		game.net.request(Protocol.RIDE_OFF, [])


## A frame of the player's own ride before their `body` is stepped: whether it gallops, and its strength.
func gait(delta: float, body) -> void:
	var who = game.character
	if who.steed == 0:
		return
	var push: float = body.move_input.length()
	_pushed = _pushed + delta if push >= FULL_PUSH else 0.0
	var spec: Dictionary = AiRules.SPECIES[who.steed_kind]
	if breath <= 0.0:
		who.steed_tired = true
	elif breath >= Riding.FRESH:
		who.steed_tired = false
	who.gallop = _pushed >= GALLOP_AFTER and not who.steed_tired and not body.swimming
	breath = clampf(breath + (-delta / float(spec.ride_wind) if who.gallop else delta * (1.0 if push > 0.1 else 2.0) / Riding.REST), 0.0, 1.0)


func _process(delta: float) -> void:
	if game == null or game.player == null or game.creatures == null or game.wildlife == null:
		return
	var on := {}
	if busy():
		on[game.character.steed] = game.player
	if game.others != null:
		for id: int in game.others.people:
			var one: Dictionary = game.others.people[id]
			if one.steed != 0 and not on.has(one.steed):
				on[one.steed] = one.figure
	for id: int in _on.keys():
		if not on.has(id) or on[id] != _on[id]:
			_get_off(id)
	for id: int in on:
		var a = game.wildlife.by_id(id)
		if a == null:
			# Told of its rider before the animal itself.
			if _on.has(id):
				_get_off(id)
			continue
		_on[id] = on[id]
		_seat(a, on[id], delta)


func _seat(a, figure, delta: float) -> void:
	var own: bool = figure == game.player
	var way: String = figure.facing_on_screen()
	way = "e" if "e" in way else ("w" if "w" in way else way)
	var gallops: bool = game.character.gallop if own else a.state == "gallop"
	a.gliding = false
	var sits: Array = game.creatures.astride(a, figure.position, way, gallops, delta)
	if sits.is_empty():
		return
	if a.tack >= Tack.CARTED:
		# On the seat of the cart behind it, facing where the cart goes.
		figure.seat = [game.creatures.way_of(a), Carts.SEAT_UP, 0, false, game.carts.seat(a)]
	else:
		figure.seat = [way, sits[0], sits[1], gallops and a.moving]
	figure.seat_lift = 0.0 if a.tack >= Tack.CARTED else game.creatures.rider_lift(a)
	if a.moving:
		_tread(a, figure, gallops, float(_rounds.get(a.id, sits[2])), sits[2])
	_rounds[a.id] = sits[2]
	figure.animate(Vector2.ZERO, 0.0, 0.0)
	figure.place_sprite()
	if own:
		game.creatures.hide_ridden(a, game.view != null and game.view.first_person)


## The hooves of animal `a` that came down between moments `from` and `to` of a round of its steps: heard, and a print of
## every other one on the ground; none in the water.
func _tread(a, figure, gallops: bool, from: float, to: float) -> void:
	if figure.body.swimming or not figure.body.on_ground or a.pos.distance_to(game.player.position) > HEARD:
		return
	var beats: Array = GALLOP_BEATS if gallops else WALK_BEATS
	for i in beats.size():
		var at: float = beats[i][0]
		if (from < at and at <= to) if from <= to else (at > from or at <= to):
			if game.sound != null:
				game.sound.play("hoof", a.pos, beats[i][1] * (1.0 if gallops else 0.7))
			if i % 2 == 0 and figure.water_depth() <= 0.0:
				var turn := SpriteSheet.COMPASS.find(figure.facing) / 8.0 * TAU
				game.creatures.tread(a, Vector2(-sin(turn), cos(turn)), i == 0)


## The figure on animal `id` is on foot again.
func _get_off(id: int) -> void:
	var figure = _on[id]
	_on.erase(id)
	_rounds.erase(id)
	if is_instance_valid(figure):
		figure.seat = []
	var a = game.wildlife.by_id(id)
	if a != null:
		game.creatures.alone(a)
