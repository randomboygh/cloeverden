extends RefCounted
## Aiming a weapon (the user's ask 2026-12-21; plan/design/character.md «Охота»). A weapon that shoots (a bow, a
## sling, a spear) is drawn while the action button, its key or the press on the world is held, and shoots as it is
## let go: the server times the draw (Protocol.DRAW, SHOOT; ActionsFight.draw_share), so a quick press shoots weakly
## and a long one as strong, far and true as the weapon goes. While drawn the wedge the shot will fly within shows
## on the ground (AimMarks: as long as ActionsFight.shot_reach, as wide as ActionsFight.spread, narrower with the
## hunting skill) and the figure holds the drawn pose. A press locks the aim first on the beast or the other player
## the way the player looks (`lock_ahead`), or the one under the finger or pointer: the aim follows it and it is
## outlined. A sword or a knife held at a beast or a player near ahead locks them as well (`melee`): the body turns
## to them and the button held on charges the blow (`begin_blow`), shown as an arc before the body, over the beast,
## that fills across as a dial and warms from red to pale blue, struck as it is let go up to ActionsFight.STRONG_BLOW times as hard (the server times it, as
## a draw). A sword held on at no one charges the same arc for a strong blow at what is before it (Tools.strong,
## WorldActions.strong_blow: an arc of grass, a tree). A working tool locks so only in a fight (`_fighting`) and strikes at
## once, with nothing to charge. On a touch screen the stick aims while the action button draws
## (the user's ask 2026-12-22): the wedge, the arc and the lock follow the way it points (look_way). Walking the shot
## goes wider (ActionsFight.WALK_SPREAD, the server's) and over rough ground the wedge sways by itself (`_sway`).
## Controls owns it and tells it the presses.

const WorldData := preload("res://src/shared/world/world_data.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Items := preload("res://src/shared/content/items.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const ActionsFight := preload("res://src/shared/game/hands/actions_fight.gd")
const Fights := preload("res://src/shared/game/people/fights.gd")
const Wildlife := preload("res://src/shared/game/beasts/wildlife.gd")
const SpriteSheet := preload("res://src/client/view/figures/sprite_sheet.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")

const CELL := WorldData.CELL
## The press of the action button or its key (the source of a draw that is no mouse button).
const ACTION := -1
## How wide round the way the player looks a press finds whom to lock on, as the cosine of the half angle.
const LOCK_CONE := 0.7
## How far a sword or a knife locks on, world units past the body (a few steps more than a blow reaches).
const MELEE_LOCK := 2.5
## The same for a working tool in a fight (Tools.fights): no farther than its blow reaches, past that it works.
const TOOL_LOCK := Fights.STRIKE_REACH + Fights.RADIUS
## How far the wedge starts before the feet, world units (the bow is held out).
const WEDGE_FROM := 0.15
## How far past its reach (shot_reach, or MELEE_LOCK) a target locked on stays locked as it moves off.
const LOCK_KEEP := 1.25
## The notches of a draw, each a tick and a faint buzz as a kitchen timer's dial is turned (the user's ask
## 2026-12-21), pitched up by NOTCH_PITCH a notch from NOTCH_LOW; the last, drawn to the full, buzzes harder.
const NOTCHES := 8
const NOTCH_LOW := 0.8
const NOTCH_PITCH := 0.06
## How wide the arc of a blow held on shows (the half angle, radians) and how far, past the body.
const BLOW_HALF := 0.9
const BLOW_REACH := 1.4
## How far the stick must be pushed to aim (its offset, up to 1).
const STICK_AIM := 0.3
## The sway of the aim walking over rough ground: the most it turns the aim (radians) at the whole pace where the
## ground round the feet rises and falls by ROUGH_FULL cells or more; how fast it wanders (radians a second of its
## two waves) and how quickly the roughness felt follows the ground (a share a second).
const SWAY_MOST := 0.14
const ROUGH_FULL := 1.0
const SWAY_RATE := Vector2(1.9, 3.1)
const ROUGH_FOLLOW := 3.0

var game
## Whether the weapon is drawn, since when (msec) and by what (ACTION, or the mouse button held).
var drawing := false
var _since := 0
var _source := ACTION
## The weapon drawn (its item id and record).
var _item_id := ""
var _item := {}
## Whom the aim is locked on: {"animal": id} or {"person": id}; {} aims where the player looks or at `_point`.
var target := {}
## The point aimed at with no one locked (a press on the ground), INF for the way the player looks.
var _point := Vector3.INF
## Whether the aim follows the pointer (a press on the world held, not the action button).
var _pointer := false
## The notches of the draw ticked so far (NOTCHES).
var _notch := 0
## A sword or a knife locked on someone while the action button is held (`melee`).
var _melee := false
## A blow of a sword or a knife held on to strike harder (begin_blow), let go as the press lifts.
var charging := false
## The share of the draw held fixed and the press held on (tools/shot, tests), below 0 none.
var pinned := -1.0
## The way the stick last aimed in this draw or blow (world x, z; ZERO none: the way the player looks).
var _way := Vector2.ZERO
## The roughness of the ground felt walking (0..1), and the sway of the aim it makes now (radians).
var _rough := 0.0
var _sway := 0.0
## The share of the draw the last blow held on was let go at (a strong blow keeps the sword in hand: Controls).
var last_share := 0.0


func _init(g) -> void:
	game = g


## Whether the weapon in the hand in use shoots (a bow, a sling, a spear).
func shoots() -> bool:
	return Tools.shoots(Tools.weapon(game.controls.held()))


## Begins to draw the weapon in hand, held by `source` (ACTION or a mouse button): locked on `animal` (an animal
## of the client's Wildlife) when given, else on what is at `point` (a press on the world; INF none), else on the
## one ahead (lock_ahead). False when there is nothing to draw (no such weapon, no ammo).
func begin(source: int, point := Vector3.INF, animal = null) -> bool:
	var id: String = game.controls.held()
	var item := Tools.weapon(id)
	if not Tools.shoots(item) or game.player == null:
		return false
	var ammo := Tools.shot_of(item, game.character.count, game.controls.hands[1 - game.controls.active])
	if game.character.count(ammo) == 0:
		# The server says why (ActionsFight.shoot), as a press always did.
		return false
	drawing = true
	game.player.shot_burns = Items.get_item(ammo).get("shot", {}).get("burning", 0.0) > 0.0
	if game.player.shot_burns:
		game.sound.play("ignite", game.player.position, 0.5, 1.3)
	_since = Time.get_ticks_msec()
	_source = source
	_item_id = id
	_item = item
	_pointer = source != ACTION
	_point = point
	_notch = 0
	_way = Vector2.ZERO
	_sway = 0.0
	target = {}
	if animal != null:
		target = {"animal": animal.id}
	elif point.is_finite():
		target = _near_point(point)
	else:
		_way = stick_way()
		target = lock_ahead(ActionsFight.shot_reach(item, 1.0))
	game.net.request(Protocol.DRAW, [true])
	_show()
	return true


## The share of the whole draw done now (0..1), as the server counts it.
func share() -> float:
	if not drawing and not charging:
		return 0.0
	if pinned >= 0.0:
		return clampf(pinned, 0.0, 1.0)
	return clampf((Time.get_ticks_msec() - _since) / 1000.0 / Tools.draw_time(_item), 0.0, 1.0)


## The point the shot goes toward now: the target locked on, the point pressed, else ahead where the player looks.
func aim_point() -> Vector3:
	var me: Vector3 = game.player.position
	var at := _target_at()
	if not at.is_finite():
		at = _point
	if not at.is_finite():
		var s := look_way()
		at = me + Vector3(s.x, 0.6, s.y)
	if _sway == 0.0:
		return at
	# Swayed round the body: the shot goes where the wedge shows.
	var off := Vector2(at.x - me.x, at.z - me.z).rotated(_sway)
	return Vector3(me.x + off.x, at.y, me.z + off.y)


## The way (world x, z, of length 1) the stick points now, pushed past STICK_AIM on a touch screen; ZERO else.
func stick_way() -> Vector2:
	if not game.controls.touch or game.hud == null:
		return Vector2.ZERO
	var v: Vector2 = game.hud.stick_value()
	if v.length() < STICK_AIM:
		return Vector2.ZERO
	var w := PixelView.world_dir(v)
	return w.normalized() if w.length() > 0.001 else Vector2.ZERO


## The way the aim goes with no one locked: the stick's (as it last pointed in this draw), else the way the player
## looks.
func look_way() -> Vector2:
	var s := stick_way()
	if s != Vector2.ZERO:
		return s
	if _way != Vector2.ZERO and (drawing or charging):
		return _way
	return Vector2(game.controls.step()).normalized()


## Runs a frame: a draw follows its target (or the pointer), shows its wedge and turns the body; it is let go as
## its press lifts (`act_down` the action button's), put down when the hand changes or the player cannot act.
func update(act_down: bool) -> void:
	if _melee:
		_melee_step(act_down)
	if charging:
		_charge_step(act_down)
	if not drawing:
		return
	if game.controls.held() != _item_id or game.player.dead or game.player.asleep:
		cancel()
		return
	var held: bool = pinned >= 0.0 or (act_down if _source == ACTION else Input.is_mouse_button_pressed(_source))
	if _pointer and held:
		var at: Variant = pointer_point()
		if at != null:
			_point = at
	if not target.is_empty() and not _target_at().is_finite():
		target = {}
	if not _pointer:
		_follow_stick(ActionsFight.shot_reach(_item, 1.0))
	_step_sway()
	if not held:
		release()
		return
	_show()


## Lets the drawn weapon go: the shot flies (Protocol.SHOOT), the wedge and the outline go.
func release() -> void:
	if not drawing:
		return
	var aim := aim_point()
	drawing = false
	_hide()
	game.player.draw_pose = -1.0
	game.net.request(Protocol.SHOOT, [aim]).then(game.controls.shot_done)


## Puts the drawn weapon down unshot.
func cancel() -> void:
	if not drawing:
		return
	drawing = false
	_hide()
	game.player.draw_pose = -1.0
	game.net.request(Protocol.DRAW, [false])


## The beast or the other player nearest the way the player looks (or the stick points, look_way) within `reach`
## world units (LOCK_CONE wide),
## the nearer and the straighter ahead the likelier: {"animal": id}, {"person": id} or {}. With `fight` only a beast that
## attacks and a player in a fight (_fighting).
func lock_ahead(reach: float, fight := false) -> Dictionary:
	var me: Vector3 = game.player.position
	var way := look_way()
	var best := {}
	var best_score := INF
	for a in game.wildlife.animals:
		if a.gone or a.flying or a.state == "den" or not _huntable(a.kind) or fight and not AiRules.attacks(a):
			continue
		var score := _score(me, way, a.pos, reach)
		if score < best_score:
			best_score = score
			best = {"animal": a.id}
	if game.others != null:
		for id: int in game.others.people:
			if _spared(id) or fight and not _fighting(id):
				continue
			var score := _score(me, way, game.others.position_of(id), reach)
			if score < best_score:
				best_score = score
				best = {"person": id}
	return best


## Whether a blow at player `id` would be one of a fight, as far as the client knows: their duel, or the player's own
## fight goes on (Team.fight; the server knows whether the other is in it, Fights.in_fight).
func _fighting(id: int) -> bool:
	return game.duel != null and game.duel.against(id) or game.team != null and game.team.fight > 0


## Whether a tap on player `id` strikes them: in a duel or a fight with them, with a weapon or a tool that may fight.
func at_war(id: int) -> bool:
	return (shoots() or _melee_reach() > 0.0) and _fighting(id) and not _spared(id)


## How far the hand in use locks on (melee): MELEE_LOCK with a sword or a knife, TOOL_LOCK with a tool that may fight, 0
## with anything else.
func _melee_reach() -> float:
	if Tools.hunts(Tools.weapon(game.controls.held())):
		return MELEE_LOCK
	return TOOL_LOCK if Tools.fights(Tools.of(game.controls.held())) else 0.0


## A sword, a knife or, in a fight, a tool pressed at someone near ahead (lock_ahead within _melee_reach): locked on and
## outlined while the action button is held, the body turned to them. Whether someone was locked.
func melee() -> bool:
	var reach := _melee_reach()
	if reach <= 0.0:
		return false
	_way = stick_way()
	target = lock_ahead(reach, reach == TOOL_LOCK)
	_melee = not target.is_empty()
	if _melee:
		_turn_to(_target_at())
		game.aim_marks.outline(_target_sprite())
	return _melee


## Begins to hold a blow of the sword or the knife locked on someone (melee) to strike harder: the server times it
## (Protocol.DRAW, ActionsFight.drawn_blow); it is struck as the button lifts (Controls.blow_now). A sword (strong)
## charges so at no one too. False when no one is locked and the hand holds no sword, and with a working tool.
func begin_blow() -> bool:
	if charging or not _melee and not strong() or Tools.weapon(game.controls.held()).is_empty():
		return false
	if not _melee:
		_way = stick_way()
		target = {}
	charging = true
	_since = Time.get_ticks_msec()
	_item_id = game.controls.held()
	_item = Tools.weapon(_item_id)
	_notch = 0
	game.net.request(Protocol.DRAW, [true])
	# A rising tone as long as it gathers, not the bow's ticks (_tick buzzes alone for a blade).
	game.sound.play("blow_charge", game.player.position, 1.0, 0.8 / Tools.draw_time(_item))
	_show_blow()
	return true


func _charge_step(act_down: bool) -> void:
	if game.controls.held() != _item_id or game.player.dead or game.player.asleep:
		_end_blow()
		game.net.request(Protocol.DRAW, [false])
		return
	if act_down or pinned >= 0.0:
		_show_blow()
		return
	# Let go: struck now the way the body faces, at whom it was turned to.
	last_share = share()
	_end_blow()
	game.controls.blow_now()


## Puts the blow held on down unstruck.
func cancel_blow() -> void:
	if charging:
		_end_blow()
		game.net.request(Protocol.DRAW, [false])


func _end_blow() -> void:
	charging = false
	game.sound.stop("blow_charge")
	game.aim_marks.hide_wedge()
	game.player.draw_pose = -1.0


## Whether the hand in use holds a blade that strikes a strong blow at no one held on (Tools.strong: a sword).
func strong() -> bool:
	return Tools.strong(Tools.of(game.controls.held()))


## Shows the arc of a blow held on: as far as a blow reaches, from red to pale blue as it grows to the strongest.
func _show_blow() -> void:
	var at := _target_at()
	var me: Vector3 = game.player.position
	if not at.is_finite():
		# At no one: the way the stick points (the body turns there, the blow goes the way it faces).
		var s := stick_way()
		if s != Vector2.ZERO:
			_way = s
		var w := look_way()
		_turn_to(me + Vector3(w.x, 0.0, w.y) * CELL)
	var way := Vector2(at.x - me.x, at.z - me.z) if at.is_finite() else look_way()
	if way.length() < 0.05:
		way = Vector2(game.controls.step())
	way = way.normalized()
	var k := share()
	_tick(k)
	game.aim_marks.show_arc(me + Vector3(way.x, 0.0, way.y) * WEDGE_FROM + Vector3(0.0, 0.02, 0.0), way,
		BLOW_REACH, BLOW_HALF, k)
	game.player.draw_pose = k
	game.player.draw_at = at if at.is_finite() else me + Vector3(way.x, 0.6, way.y)


## Whether the action button is locked on someone with a sword, a knife or a tool now (melee).
func melee_locked() -> bool:
	return _melee


func _melee_step(act_down: bool) -> void:
	var at := _target_at()
	if not (act_down or pinned >= 0.0) or not at.is_finite() \
			or Vector2(at.x - game.player.position.x, at.z - game.player.position.z).length() > _melee_reach() * LOCK_KEEP:
		_melee = false
		target = {}
		game.aim_marks.outline(null)
		return
	_turn_to(at)


## How good a lock on what stands at `at` is from `me` looking `way` within `reach` (lower is better, INF none).
static func _score(me: Vector3, way: Vector2, at: Vector3, reach: float) -> float:
	if not at.is_finite() or absf(at.y - me.y) > maxf(reach, 1.5):
		return INF
	var off := Vector2(at.x - me.x, at.z - me.z)
	var d := off.length()
	if d > reach or d < 0.05:
		return INF if d > reach else 0.0
	var cos_a := off.normalized().dot(way)
	if cos_a < LOCK_CONE:
		return INF
	return d * (2.0 - cos_a)


## The beast or player nearest world point `point` (within a cell and a half), {} for none.
func _near_point(point: Vector3) -> Dictionary:
	var best := {}
	var best_d := 1.5 * CELL
	for a in game.wildlife.animals:
		if a.gone or a.flying or a.state == "den" or not _huntable(a.kind):
			continue
		var d := Vector2(a.pos.x - point.x, a.pos.z - point.z).length()
		if d < best_d:
			best_d = d
			best = {"animal": a.id}
	if game.others != null:
		for id: int in game.others.people:
			var p: Vector3 = game.others.position_of(id)
			if not p.is_finite() or _spared(id):
				continue
			var d := Vector2(p.x - point.x, p.z - point.z).length()
			if d < best_d:
				best_d = d
				best = {"person": id}
	return best


## The player told of as number `was` till now, a shape in the dark, is player `id` (Others.known_as): the aim locked on
## them stays so.
func known_as(was: int, id: int) -> void:
	if target.get("person", 0) == was:
		target = {"person": id}


## Where the target locked on stands now (its body's middle), INF when it is gone or too far to keep.
func _target_at() -> Vector3:
	var at := Vector3.INF
	if target.has("animal"):
		var a = game.wildlife.by_id(int(target.animal))
		if a != null and not a.gone:
			at = a.pos + Vector3(0.0, a.lift + 0.3, 0.0)
	elif target.has("person") and game.others != null:
		var p: Vector3 = game.others.position_of(int(target.person))
		if p.is_finite():
			at = p + Vector3(0.0, 0.6, 0.0)
	if at.is_finite() and drawing:
		var me: Vector3 = game.player.position
		if Vector2(at.x - me.x, at.z - me.z).length() > ActionsFight.shot_reach(_item, 1.0) * LOCK_KEEP:
			return Vector3.INF
	return at


## The sprite of the target locked on, null for none.
func _target_sprite() -> MeshInstance3D:
	if target.has("animal") and game.creatures != null:
		var a = game.wildlife.by_id(int(target.animal))
		return game.creatures.sprite_of(a) if a != null else null
	if target.has("person") and game.others != null:
		var f = game.others.figure_of(int(target.person))
		return f.sprite if f != null else null
	return null


## Whether animals of species `kind` can be hit (their `health`).
static func _huntable(kind: String) -> bool:
	return int(AiRules.SPECIES.get(kind, {}).get("health", 0)) > 0


## Whether player `id` is never locked on: one of the player's own team, and one nobody may hit now (Others.safe);
## the other of a duel is a target whoever they are, and everybody is one for a snowball.
func _spared(id: int) -> bool:
	if game.duel != null and game.duel.against(id) or Tools.bursts(Tools.weapon(game.controls.held())):
		return false
	return game.others.teammate(id) or game.others.safe(id)


## The point on the world under the pointer (the mouse, or the finger it follows), null for none.
func pointer_point() -> Variant:
	var pos: Vector2 = game.get_viewport().get_mouse_position()
	var hit: Dictionary = game.controls.pick(pos)
	if hit.is_empty():
		return null
	var animal: Variant = game.controls.shot_at(pos)
	if animal != null:
		return (Vector3(animal) + Vector3(0.5, 0.6, 0.5)) * CELL
	return (Vector3(hit.cell) + Vector3(0.5, 1.6, 0.5)) * CELL


## Turns the body toward world point `at`.
func _turn_to(at: Vector3) -> void:
	if not at.is_finite():
		return
	var to := Vector2(at.x - game.player.position.x, at.z - game.player.position.z)
	if to.length() > 0.1 * CELL:
		game.player.facing = SpriteSheet.direction_of(to)


## Shows the wedge, the outline and the drawn pose as the draw stands now.
func _show() -> void:
	var at := aim_point()
	var me: Vector3 = game.player.position
	var way := Vector2(at.x - me.x, at.z - me.z)
	if way.length() < 0.05:
		way = Vector2(game.controls.step())
	way = way.normalized()
	_turn_to(at)
	var k := share()
	_tick(k)
	var half := ActionsFight.spread(game.character, k)
	game.aim_marks.show_wedge(me + Vector3(way.x, 0.0, way.y) * WEDGE_FROM + Vector3(0.0, 0.02, 0.0), way,
		ActionsFight.shot_reach(_item, k), half, 1.0 - half / ActionsFight.SPREAD_LOOSE)
	game.aim_marks.outline(_target_sprite())
	game.player.draw_pose = k
	game.player.draw_at = at


## Ticks the notches the draw passed since the last frame at share `k`: a click higher each, a faint buzz.
func _tick(k: float) -> void:
	var notch := floori(k * NOTCHES + 0.001)
	if notch <= _notch:
		return
	_notch = notch
	if not charging:
		game.sound.play("draw_tick", game.player.position, 1.0, NOTCH_LOW + NOTCH_PITCH * notch)
	Vibration.play(game, "drawn" if notch >= NOTCHES else "notch")


func _hide() -> void:
	game.aim_marks.hide_wedge()
	game.aim_marks.outline(null)


## The stick turns the aim of a draw by the action button (look_way), and the lock with it: the one locked stays while
## it is within LOCK_CONE of the way the stick points, else the one the stick points at within `reach` is locked
## (none: the shot goes the way the stick points).
func _follow_stick(reach: float) -> void:
	var s := stick_way()
	if s == Vector2.ZERO:
		return
	_way = s
	var me: Vector3 = game.player.position
	var at := _target_at()
	if at.is_finite() and Vector2(at.x - me.x, at.z - me.z).normalized().dot(s) >= LOCK_CONE:
		return
	target = lock_ahead(reach)


## The sway of the aim this frame: as large as the pace walked times the roughness of the ground round the feet
## (two waves of SWAY_RATE, so it wanders and never repeats soon); still standing, or on flat ground, none.
func _step_sway() -> void:
	var dt: float = game.get_process_delta_time()
	var pace: float = game.character.pace if game.character != null and game.character.moving() else 0.0
	var rough := 0.0
	if pace > 0.0 and game.world != null:
		var p: Vector3 = game.player.position / CELL
		var lo := INF
		var hi := -INF
		for o: Vector2 in [Vector2(-0.5, 0.0), Vector2(0.5, 0.0), Vector2(0.0, -0.5), Vector2(0.0, 0.5)]:
			var h: float = game.world.ground_height(p.x + o.x, p.z + o.y)
			lo = minf(lo, h)
			hi = maxf(hi, h)
		rough = clampf((hi - lo) / ROUGH_FULL, 0.0, 1.0)
	_rough = lerpf(_rough, rough, clampf(dt * ROUGH_FOLLOW, 0.0, 1.0))
	var t := Time.get_ticks_msec() / 1000.0
	_sway = SWAY_MOST * pace * _rough * 0.5 * (sin(t * SWAY_RATE.x) + sin(t * SWAY_RATE.y + 1.3))
