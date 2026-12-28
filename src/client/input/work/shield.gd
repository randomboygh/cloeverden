extends RefCounted
## The shield in a hand (Guards, backlog 2ав.3): held up while the HUD's button «Shield» is held (on a touch screen it shows
## only with an enemy near) or the mouse button of the hand that has it, the body turned to the nearest one who attacks.
## The server decides what it takes (Protocol.GUARD); its word of a blow met (BLOCKED) sparks and sounds here.

const Guards := preload("res://src/shared/game/people/guards.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Items := preload("res://src/shared/content/items.gd")

## How near a beast that attacks and a player in a fight are enemies (world units): a bow reaches farther than a bite.
const BEAST_NEAR := 9.0
const FOE_NEAR := 16.0
## Seconds between two looks for them, and that the button stays once they are gone, so that it does not blink.
const LOOK_EVERY := 0.2
const STAYS := 3.0
## Where the shield is before the body when a blow meets it (world units).
const BEFORE := 0.35
const HIGH := 0.45

var game
## Whether the shield is up now.
var up := false
## The HUD's button is held.
var held := false
## An enemy is, or was a moment ago, near.
var near := false
## The mouse button that holds it up, 0 none.
var _button := 0
## It went down by itself (no strength left, refused): it is raised again by a new press only.
var _spent := false
var _look_in := 0.0
var _stay := 0.0


func _init(g) -> void:
	game = g


## Whether a hand has a shield.
func in_hand() -> bool:
	return Guards.shield_in(game.controls.hands) != ""


## Whether the HUD shows its button: with a shield in a hand and an enemy near, or while it is held.
func offered() -> bool:
	return in_hand() and (near or held)


## Mouse button `button` of hand `hand` was pressed on the world: true when that hand has a shield, held up from now on.
func press(button: int, hand: int) -> bool:
	if Guards.share_of(game.controls.hands[hand]) <= 0.0:
		return false
	_button = button
	_spent = false
	return true


## The HUD's button was pressed or let go.
func hold(on: bool) -> void:
	held = on
	_spent = false


## Runs a frame; `free`: the player has the hands (no window over the world).
func step(delta: float, free: bool) -> void:
	if _button != 0 and not Input.is_mouse_button_pressed(_button):
		_button = 0
	_watch(delta)
	var wants: bool = free and (held or _button != 0) and not _spent and in_hand() and Guards.able(game.character)
	if wants != up:
		_set_up(wants)
	if up:
		var at := enemy()
		if not at.is_finite() and _button != 0:
			var pointed: Variant = _aim().pointer_point()
			if pointed != null:
				at = pointed
		var me: Vector3 = game.player.position
		game.player.guard_way = Vector2(at.x - me.x, at.z - me.z) if at.is_finite() else Vector2.ZERO


## Lowers it: the player has the controls no more (a menu, a death, sleep).
func lower() -> void:
	held = false
	_button = 0
	if up:
		_set_up(false)


func _aim():
	return game.controls.aim


func _set_up(on: bool) -> void:
	up = on
	if on:
		_aim().cancel()
		_aim().cancel_blow()
		game.controls.stroke = {}
	game.character.guard = Guards.shield_in(game.controls.hands) if on else ""
	game.player.guarding = on
	game.player.guard_way = Vector2.ZERO
	game.net.request(Protocol.GUARD, [on]).then(_answered.bind(on))


## The server's word on the shield raised: refused, it is down here too.
func _answered(done: Variant, on: bool) -> void:
	if on and up and not (done is bool and done):
		_drop()


## The server let it down: so here, till it is pressed anew.
func _drop() -> void:
	_spent = true
	up = false
	game.character.guard = ""
	game.player.guarding = false
	game.player.guard_way = Vector2.ZERO


func _watch(delta: float) -> void:
	_stay = maxf(0.0, _stay - delta)
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOK_EVERY
	if in_hand() and enemy().is_finite():
		_stay = STAYS
	near = _stay > 0.0


## Where the nearest one who attacks is (world units): a beast making ready or at it, the other of a duel, in a fight any
## player who may be hit, out of one a player who draws a weapon; INF for none.
func enemy() -> Vector3:
	var me: Vector3 = game.player.position
	var best := Vector3.INF
	var best_d := BEAST_NEAR
	for a in game.wildlife.animals:
		if a.gone or not AiRules.attacks(a):
			continue
		var d: float = a.pos.distance_to(me)
		if d < best_d:
			best_d = d
			best = a.pos
	if game.others == null:
		return best
	if not best.is_finite():
		best_d = FOE_NEAR
	for id: int in game.others.people:
		if not _foe(id):
			continue
		var at: Vector3 = game.others.position_of(id)
		if at.is_finite() and at.distance_to(me) < best_d:
			best_d = at.distance_to(me)
			best = at
	return best


func _foe(id: int) -> bool:
	if game.duel != null and game.duel.dueling():
		return game.duel.against(id)
	if game.others.teammate(id) or game.others.safe(id):
		return false
	var f = game.others.figure_of(id)
	return game.team != null and game.team.fight > 0 or f != null and f.draw_pose > 0.0


## A shield `id` met a blow from `from`: the player's own (`number` 0) or that of player `number`; `still`: it is up still.
func took(number: int, id: String, from: Vector3, still: bool) -> void:
	if game.player == null:
		return
	var at: Vector3 = game.player.position if number == 0 else (game.others.position_of(number) if game.others != null else Vector3.INF)
	if number == 0 and not still and up:
		_drop()
	if not at.is_finite():
		return
	var way := Vector3(from.x - at.x, 0.0, from.z - at.z).normalized()
	var spot := at + way * BEFORE + Vector3(0.0, HIGH, 0.0)
	var voice: String = Items.get_item(id).get("guard_sound", "") if Items.has(id) else ""
	if voice != "":
		game.sound.play(voice, spot)
	if game.fight_fx != null:
		game.fight_fx.parried(spot, from, number == 0)
