extends "res://src/client/input/controls_aim.gd"
## The controls' part (Controls) with the deeds: a blow, a shot, digging, setting down, gathering, eating, tending, the
## rope, the kite, and what is done with the server's answer.

const Vibration := preload("res://src/client/common/vibration.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Whetstone := preload("res://src/shared/game/craft/whetstone.gd")
const Gestures := preload("res://src/shared/game/people/gestures.gd")
const HandsAhead := preload("res://src/client/input/work/hands_ahead.gd")
## The share of a swing at which the tool strikes: the bits fly then (Effects.burst).
const STRIKE := 0.5
## Seconds from the blow that fells a tree to its thud on the ground (Vibration "tree").
const TREE_DOWN := 0.35
## How many of the hands' last works are kept (last_works).
const WORKS_KEPT := 8

var jump_held := false:
	set(on):
		_jump_tapped = _jump_tapped or on and not jump_held
		jump_held = on
## The jump button was pressed since the last frame, be it let go already (dive: on a slow phone a short tap is over within
## a frame).
var _jump_tapped := false
## The same for the button over it, which takes a swimmer down.
var down_held := false:
	set(on):
		_down_tapped = _down_tapped or on and not down_held
		down_held = on
var _down_tapped := false
## Whether the action button, held, has done something since it was pressed: held on so
## it does not take a beast's body (front_body), which wants a press of its own.
var held_on := false
## How long the blow the server answers now was held on for (0..1, WeaponAim.last_share as it was struck).
var blow_share := 0.0
## Seconds until the hands can swing again.
var cooldown := 0.0
## What the hands did last, newest first, WORKS_KEPT of it: {"at" (world units), "stuff" (the material struck), "by" (the
## thing in the hand), "ms"}; and how many works they have done: one asked for that does not count was done in vain
## (WorkLock).
var last_works: Array[Dictionary] = []
var works := 0
## The works asked of a server over a socket and not answered yet.
var ahead: HandsAhead


func _init(g) -> void:
	super(g)
	ahead = HandsAhead.new(g)


## Asks the server for work `kind` of the hands with `args`; `then` plays its answer. Over a socket the swing foreseen
## (`foresee`, a Callable of WorkForesight) begins now, and the hands are held until its end or the answer (HandsAhead).
func _ask(kind: String, args: Array, foresee: Callable, then: Callable) -> Object:
	if not ahead.on():
		return game.net.request(kind, args).then(then)
	var seen: Dictionary = foresee.call() if foresee.is_valid() else {}
	var asked = game.net.request(kind, args)
	cooldown = maxf(cooldown, maxf(WorldActions.IDLE_SWING, seen.get("time", 0.0)))
	return asked.then(ahead.answer.bind(ahead.begin(seen), then))


## Gathers or opens `target` (see Gathering.gather) with the hand in use, its swing
## played, unless the hands still wait for the last one.
func _gather(target: Dictionary) -> void:
	if cooldown <= 0.0 and ahead.on() and (target.has("drop") and not game.gathering.opens(target) or target.has("bush") \
			or target.has("tree") or target.has("web")):
		_ask(Protocol.GATHER, [target], _foresee_gather.bind(target), _gathered.bind(target))
		return
	if cooldown <= 0.0 and ahead.on() and target.has("ivy"):
		_ask(Protocol.IVY_CUT, [target.prop.key, target.ivy], Callable(), _gathered.bind(target))
		return
	if cooldown <= 0.0 and game.gathering.gather(target):
		if target.has("bush") or target.has("tree"):
			_worked(target.at, Mat.LEAVES)
		cooldown = _hasted(tool_record().swing)
		game.player.work("", cooldown, target.at)
		if target.has("bush") or target.has("tree"):
			game.effects.burst(target.at, Mat.LEAVES, cooldown * STRIKE)
		if target.has("tree") and target.tree is Vector2i and game.effects.trees != null:
			game.effects.tree_shaken_at(target.tree, cooldown * STRIKE, game.player.position)
		game.sound.play_later(0.0 if target.has("drop") else cooldown * STRIKE, _gather_sound(target), target.at)


## What gathering `target` over a socket shows at once: a thing off the ground is heard only once it is in the bag.
func _foresee_gather(target: Dictionary) -> Dictionary:
	var seen := ahead.foresight.gather(target)
	if not seen.is_empty():
		seen.sound = "" if target.has("drop") else _gather_sound(target)
	return seen


## The server's answer to `target` gathered over a socket: played as _gather plays it, but for what was shown ahead.
func _gathered(done: Variant, target: Dictionary) -> void:
	if not done is bool or not done:
		return
	var seconds := _hasted(tool_record().swing)
	cooldown = ahead.rest(seconds, cooldown)
	var work := WorldActions._work(seconds, "", target.at, Mat.LEAVES if target.has("bush") or target.has("tree") else -1)
	if work.stuff >= 0:
		_worked(target.at, Mat.LEAVES)
	if target.has("tree"):
		work.shake = target.tree
	if not ahead.swung():
		game.player.work("", seconds, target.at)
	if target.has("drop"):
		game.sound.play("pickup", target.at)
	elif not ahead.shown():
		work.sound = _gather_sound(target)
		_show_strike(work, game.player.work_kind, maxf(0.0, seconds * STRIKE - ahead.late()))


## Does with `thing` (Gathering.target_at) what a tap on it does, the hand in use at it already.
func use_thing(thing: Dictionary) -> void:
	_gather(thing)


## What gathering `target` sounds like: a thing taken off the ground, an axe into a
## bush, hands or a blade through leaves.
func _gather_sound(target: Dictionary) -> String:
	if target.has("drop"):
		return "pickup"
	return "chop" if tool_record().tool == "axe" and target.has("bush") else "rustle"


## An instrument in the hand (decision 210): ends the melody the player plays (their own
## or one played along with, user 2026-12-15), else joins the melody someone near plays, else
## opens the music window.
func _play() -> void:
	if game.instruments != null and game.instruments.mine_playing():
		game.net.request(Protocol.PLAY_STOP, [])
		return
	var lead: int = game.instruments.lead_near() if game.instruments != null else 0
	if lead != 0 and not game.instruments.box_of(lead).is_empty():
		game.net.request(Protocol.MUSIC_BOX_JOIN, game.instruments.box_of(lead))
	elif lead != 0:
		game.net.request(Protocol.PLAY_JOIN, [lead])
	else:
		game.hud.open_music(held())


## The rope with a hook in the hand thrown at the cliff under `pos` (Ropes.throw): the server finds its edge and
## where it hangs, or says why not.
func _throw_rope(pos: Vector2) -> void:
	if cooldown > 0.0:
		return
	var hit := pick(pos)
	if hit.is_empty():
		return
	cooldown = 0.5
	var cell: Vector3i = hit.cell
	if game.player != null:
		game.player.face_point((Vector3(cell) + Vector3(0.5, 0.5, 0.5)) * CELL)
	game.net.request(Protocol.ROPE_THROW, [cell])


## A thing set down straight from the hand (Tools.use_of "set") at `pos`: a cup on the trunk of the tree tapped, its
## crown tapped too; a ball on the cell tapped.
func _set_held(pos: Vector2) -> void:
	var cell: Variant = set_aim(pos)
	if cell != null:
		set_at(cell)


func set_at(cell: Vector3i) -> void:
	if cooldown > 0.0:
		return
	cooldown = 0.5
	if game.player != null:
		game.player.face_point((Vector3(cell) + Vector3(0.5, 0.5, 0.5)) * CELL)
	game.net.request(Protocol.PROP_PUT_AT, [held(), cell, game.props.view_turn(), false, -1])


## The cell a thing in the hand set down with no build mode is aimed at by a tap at `pos`, null for none: for a cup the
## trunk of the tree tapped (its crown too), for a ball the open cell before the face tapped.
func set_aim(pos: Vector2) -> Variant:
	var on_trunk := Placed.rest_of(held()) == Placed.ON_TRUNK
	var trunk: Variant = _sap_trunk_at(pos) if on_trunk else null
	if trunk != null:
		return trunk
	var hit := pick(pos)
	if hit.is_empty():
		return null
	var tree: Variant = game.actions.tree_of(hit.cell) if on_trunk else null
	return game.actions.trunk_cell(game.character, tree) if tree != null else hit.cell + hit.normal


## A kite in the hand (Kites): launches it, or reels it in when it is up.
func _fly_kite() -> void:
	if cooldown > 0.0:
		return
	cooldown = 0.5
	game.net.request(Protocol.KITE, [])


## Lets go the sky lantern in the hand (SkyLanterns): the server says why it may not go.
func _let_go_lantern() -> void:
	if cooldown > 0.0:
		return
	cooldown = 0.6
	game.net.request(Protocol.SKY_LANTERN, [-1])


## The bird call in the hand blown (Gestures.BIRD_CALL): a flock on its way that hears it comes down near.
func _blow_bird_call() -> void:
	if cooldown > 0.0:
		return
	cooldown = float(Gestures.BIRD_CALL.time)
	game.hud.make_gesture(Gestures.BIRD_CALL.name)


## Sharpens the tool of the bag nearest to breaking with the whetstone in the hand in use (Whetstone.worst); with
## none that needs it, says so.
func _sharpen() -> void:
	if cooldown > 0.0:
		return
	cooldown = 0.5
	var i := Whetstone.worst(game.character.inventory, held())
	if i >= 0:
		game.net.request(Protocol.SHARPEN, [i])
	else:
		game.character.nag("sharpen", "[nothing_to_sharpen]")


## Eats one of the food in the hand in use from the bag, or puts on a bandage.
func _eat_held() -> void:
	if cooldown > 0.0:
		return
	var slots: Array = game.character.slots()
	for i in slots.size():
		if slots[i] != null and slots[i][0] == held():
			game.net.request(Protocol.EAT, [i]).then(_ate)
			cooldown = _hasted(0.5)
			game.player.work("", cooldown)
			return
	game.character.nag("no_food", Lang.line("[not_in_the_bag]", [Items.title(held())]))


## Whether the jump key or the jump button is held.
func jump() -> bool:
	return _own_jump() or tap_walk.jump()


## A swimmer's two buttons (the user's picks 2027-01-02): held, the one over the jump takes the body down and the jump takes
## it up; let go, it hangs where it is. At the surface the jump does nothing, but with the playtest's jumps in the air it
## leaps out of the water. Of the keys «dive» goes down; the jump's goes up, and from the surface down, where it has no leap
## to make. `jump`: what the body would be told; returns what it is told now. Under a window or the menu (`playing` false)
## the body hangs and the breath still goes.
func dive(jump: bool, playing: bool) -> bool:
	var key := Keys.held("jump") and not _typing()
	var up := (_own_jump() or _jump_tapped) and playing
	var down := (_down_tapped or _own_dive()) and playing
	_jump_tapped = false
	_down_tapped = false
	var body = game.player.body
	if not swims():
		_pulls = 0
		_up_was = up
		_down_was = down
		return jump
	var was := _pulls
	if up and not _up_was:
		# (One who still floats up is under the water too.)
		var below: bool = body.dives or body.under()
		_pulls = UP if below else (DOWN if key and not body.air_jumps else 0)
		_leaps = not below and _pulls == 0
	elif down and not _down_was:
		_pulls = DOWN
	elif was == UP and not up or was == DOWN and not down and not up:
		_pulls = 0
	_up_was = up
	_down_was = down
	match _pulls:
		DOWN:
			if not body.dives and (was != DOWN or body.can_dive(game.player.position)):
				_go_under()
			body.sinks = 1.0
		UP:
			body.dives = false
		_:
			body.sinks = 0.0
			if was == UP or was == DOWN:
				# Let go of right under the surface, it floats up again.
				body.dives = body.under()
	return up and _leaps and body.air_jumps

enum {UP = 1, DOWN = 2}
## Which way the buttons take the swimmer now: UP, DOWN or 0; whether the press of the jump held now began at the surface.
var _pulls := 0
var _leaps := false
var _up_was := false
var _down_was := false


## Whether the body swims by itself, so that it may dive: a horse under its rider does not.
func swims() -> bool:
	return game.player.swimming() and game.character.riding == "" and game.character.steed == 0


func _go_under() -> void:
	var body = game.player.body
	if body.can_dive(game.player.position):
		body.dives = true
	elif body.floats_up > 0.0:
		game.character.nag("dive", "[the_vest_keeps_you_up]")
	else:
		game.character.nag("dive", "[too_shallow_to_dive]")


## Whether the player's own jump key or button is held (not the walk to a tap's).
func _own_jump() -> bool:
	return (Keys.held("jump") and not _typing()) or jump_held


## The same of the button and the key that take a swimmer down.
func _own_dive() -> bool:
	return (Keys.held("dive") and not _typing()) or down_held


## The hands struck bits of `stuff` off at `at` (world units; last_works).
func _worked(at: Vector3, stuff: int) -> void:
	last_works.push_front({"at": at, "stuff": stuff, "by": held(), "ms": Time.get_ticks_msec()})
	if last_works.size() > WORKS_KEPT:
		last_works.pop_back()
	works += 1


## The build mode's action button, down: builds one ghost cell near the player (the
## server picks it, Plans.build), at the pace of the hands.
func build_step() -> void:
	if cooldown > 0.0:
		return
	cooldown = WorldActions.IDLE_SWING
	_ask(Protocol.BUILD, [], Callable(), _did_front)


## The farming mode's action button, down: does the work of one mark near the player
## (the server picks it, Plans.farm), at the pace of the hands; stops when nothing near
## can be done now.
func farm_step() -> void:
	if cooldown > 0.0:
		return
	cooldown = WorldActions.IDLE_SWING
	_ask(Protocol.FARM_WORK, [], Callable(), _did_farm)


func _did_farm(done: Variant) -> void:
	if done is Dictionary and done.get("idle", false):
		game.farm.stop()
	_did_front(done)


## `seconds` of a swing the client times itself, at the playtest pace of work
## (Character.haste; the server's replies come at it already, see Requests._do).
func _hasted(seconds: float) -> float:
	return seconds / maxf(1.0, game.character.haste)

## Takes on what the server did with the hands on another module's ask (the bag's: a chest buried). True if anything.
func take_on(done: Variant) -> bool:
	return _did(done)


## When in a wash of a gold pan (shares of its time) the water splashes again, after the first (_did).
const WASH_SPLASHES := [0.45, 0.65, 0.85]


## Takes on what a rule of WorldActions did with the hands: the wait until they swing
## again and the work the body plays. True if it did anything.
func _did(done: Variant, drawn := false) -> bool:
	if not done is Dictionary or done.is_empty():
		return false
	cooldown = ahead.rest(done.swing, cooldown)
	# Over a socket the swing may be under way since the ask, its strike even shown (HandsAhead).
	var late := ahead.late()
	# An arrow leaves the bow as it is loosed, on the third frame of the shot (STRIKE); a
	# thing thrown or a fish pulled out flies at once; a weapon drawn (WeaponAim, `drawn`) is loosed at once.
	var loosed := 0.0
	if done.has("work") and game.player.work_kind_for(done.work) == "aim" and not drawn:
		loosed = done.time * STRIKE
	var flying: Node3D = null
	if done.has("shot"):
		flying = game.props.fly_shot(done.shot, loosed)
		if done.get("caught", false):
			work_lock.caught(done.shot[0])
		if drawn and done.shot.size() > 3:
			_shot_sounds(done)
		elif done.get("hit", false) and done.shot.size() > 3:
			Vibration.play(game, "shot", loosed + float(done.shot[3]))
	# The animal struck flinches as the blow meets it, or as the shot reaches it (an arrow
	# leaves the bow `loosed` later).
	if done.has("animal") and game.creatures != null and game.wildlife != null:
		var a = game.wildlife.by_id(int(done.animal))
		var power: float = 0.0 if done.has("shot") else blow_share
		var lands := maxf(0.0, _blow_lands(done) + (loosed if done.has("shot") else 0.0) - late)
		if a != null:
			game.creatures.flinch(a, lands, game.player.position, power)
		else:
			# Gone already: the blow killed it, and its body falls as the blow lands.
			game.creatures.felled(int(done.animal), lands, game.player.position, power)
	if done.has("work"):
		if done.at.is_finite():
			_worked(done.at, int(done.stuff))
		var kind: String = ahead.answered.kind if ahead.swung() else ""
		if not ahead.swung():
			game.player.work(done.work, done.time, done.at, STRIKE if drawn else 0.0)
			kind = game.player.work_kind
		else:
			game.player.retime(done.time)
		if game.fight_fx != null:
			game.fight_fx.struck(done, maxf(0.0, _blow_lands(done) + (loosed if done.has("shot") else 0.0) - late),
				0.0 if done.has("shot") else blow_share, flying)
		var strike := maxf(0.0, done.time * STRIKE - late)
		if not ahead.shown():
			_show_strike(done, kind, strike, not (drawn and done.has("shot")))
		elif done.get("hit", false):
			# Only the server knew the blow would land.
			_strike_sound(done, kind, strike)
		# Milk drums into the pail, two jets a jug.
		for k in 2 * int(done.get("milked", 0)):
			game.sound.play_later(done.time * (k + 0.5) / (2.0 * done.milked), "milk_jet", done.at)
		# A tree felled thuds down a moment after the last blow; a fish out, a crop in.
		if done.get("felled", false):
			Vibration.play(game, "tree", strike + TREE_DOWN)
		if done.get("caught", false) or done.get("reaped", false):
			Vibration.play(game, "catch", strike)
	blow_share = 0.0
	return true


## What is heard and seen as work `done` (a rule's answer, or one foreseen: WorkForesight), played by the body as `kind`,
## strikes `delay` seconds from now: its sound (`heard`), the bits that fly, the buzz, a tree's shudder.
func _show_strike(done: Dictionary, kind: String, delay: float, heard := true) -> void:
	if heard:
		_strike_sound(done, kind, delay)
	if done.stuff < 0 or not done.at.is_finite():
		return
	if kind == "thrust" and done.stuff == Mat.WATER:
		game.effects.thrust(done.at, delay, done.get("caught", false))
	else:
		game.effects.burst(done.at, done.stuff, delay)
	if not done.has("placed"):
		Vibration.hit(game, delay)
	else:
		Vibration.play(game, "block", delay)
	# A gold pan swirled in the river splashes all through the wash (backlog 2г.31).
	if done.get("wash", false):
		for k: float in WASH_SPLASHES:
			game.effects.burst(done.at, done.stuff, done.time * k)
	if game.effects.trees != null:
		# Hands shake a tree: its crown sways, leaves and what it had fall off (backlog 2г.2).
		var shaken: Variant = done.get("shake", false)
		if shaken is Vector2i:
			game.effects.tree_shaken_at(shaken, delay, game.player.position)
		elif shaken:
			game.effects.tree_shaken(done.at, delay, game.player.position)
		# A tree shudders and drops a few leaves as the axe meets its trunk.
		if done.stuff == Mat.LOG and not done.has("placed"):
			game.effects.tree_hit(done.at, delay, game.player.position)
	# Ore hidden behind the stone struck may glint through it (the miner's sense, OreSense).
	if not done.has("placed") and Mat.RECORDS[done.stuff].get("dig", "") == "pickaxe":
		game.props.ore_struck(Vector3i((done.at / CELL).floor()), delay)


## The sound of work `done` as it strikes: its own (`sound`: what is gathered) or the one of what it meets (Sound.work).
func _strike_sound(done: Dictionary, kind: String, delay: float) -> void:
	var voice: String = game.fight_fx.voice(done, held()) if done.get("hit", false) and not done.has("sound") and game.fight_fx != null else ""
	if done.has("sound"):
		game.sound.play_later(delay, done.sound, done.at)
	elif voice != "":
		game.sound.play_later(delay, voice, done.at, lerpf(0.75, 1.0, blow_share), lerpf(1.06, 0.9, blow_share))
	else:
		game.sound.work(done, kind, delay / maxf(done.time, 0.001))


## The sounds of a drawn weapon's shot (`done`, its reply), let go now: a bow's string (a sling, a spear: their swing),
## the breath of its flight midway, and as it strikes home its soft crump, felt as a «тунн» (Vibration "shot").
func _shot_sounds(done: Dictionary) -> void:
	var from: Vector3 = done.shot[1]
	var to: Vector3 = done.shot[2]
	game.sound.play("bow_loose" if Tools.weapon(held()).get("tool", "") == "bow" else "swish", from)
	game.sound.play("shot_fly", from.lerp(to, 0.5), 1.0, clampf(1.4 - float(done.shot[3]), 0.8, 1.3))
	if done.get("hit", false):
		var lands := _blow_lands(done)
		game.sound.play_later(lands, "shot_hit", done.at if done.at.is_finite() else to)
		if game.fight_fx != null and game.fight_fx.voice(done, held()) == "hit_shell":
			game.sound.play_later(lands, "hit_shell", done.at, 0.6, 1.15)
		Vibration.play(game, "shot", lands)
	elif not Tools.bursts(Items.get_item(done.shot[0])):
		# (A snowball is heard as it breaks up: Props.fly_shot.)
		game.sound.play_later(float(done.shot[3]), "shot_land", to)


## A drawn weapon's shot came back (WeaponAim.release): played as any work, loosed at once.
func shot_done(done: Variant) -> void:
	if not _did(done, true):
		cooldown = WorldActions.IDLE_SWING


## Seconds until blow `done` (a reply of WorldActions.strike or shoot) meets the animal:
## at STRIKE of the swing, or, for a shot, when it flies past it on its way to where it
## lands (Props.fly_shot).
static func _blow_lands(done: Dictionary) -> float:
	if not done.has("shot") or done.shot.size() < 4 or not done.at.is_finite():
		return done.time * STRIKE
	var from: Vector3 = done.shot[1]
	var whole: float = from.distance_to(done.shot[2])
	return float(done.shot[3]) * (from.distance_to(done.at) / whole if whole > 0.001 else 1.0)


## The cell of the animal drawn nearest screen point `pos` within the range of the weapon
## in hand, for a tap that shoots at it, or null: one up a tree is drawn high over its
## foot, and the cell the tap finds there is the ground behind it, the other way.
func shot_at(pos: Vector2) -> Variant:
	var a = animal_at(pos)
	return Vector3i((a.pos / CELL).floor()) if a != null else null


## Asks `what` (WorldActions.ASKS) of animal `a`: a hand wanted (stroked, taken up, given what it holds) beyond its
## reach, the body walks up to it first (TapWalk).
func tend(a, what: String) -> void:
	var reach: float = WorldActions.ASKS[what]
	if reach <= WorldActions.TOUCH_REACH and _beyond(a, reach) and tap_walk.worth(a.pos, reach):
		tap_walk.start(a.pos, reach, Vector3i((a.pos / CELL).floor()), _tend_now.bind(a.id, what))
		return
	_tend_now(a.id, what)


func _tend_now(id: int, what: String) -> void:
	_ask(Protocol.TEND, [id, what], Callable(), _did)


## The cell a tap on training thing `target` (Placed.trains) works at: a target's middle with a weapon that shoots,
## a dummy's with a weapon or the bare hand; null for anything else.
func training_aim(target: Dictionary) -> Variant:
	if not target.has("prop") or not Placed.trains(target.prop):
		return null
	var arm := Tools.weapon(held())
	var mid := Vector3i((Placed.center(target.prop) / CELL).floor())
	if Placed.is_target(target.prop):
		return mid if Tools.shoots(arm) else null
	return mid if not arm.is_empty() or tool_record().tool == "hand" else null


## Works at `cell`, tapped on its face `normal`, with the hand in use (see
## WorldActions.dig_at). True if anything was done.
func dig_at(cell: Vector3i, normal: Vector3i) -> bool:
	auto_tool.for_cell(cell, normal)
	var r = _ask(Protocol.DIG, [cell, normal], ahead.foresight.at.bind(cell, normal), _did)
	return r.done and r.value is Dictionary and not r.value.is_empty()


## Mends cracked built cell `cell` with a swing of the hand's tool (building decay, see
## Decay.mend). True if it was mended.
func mend(cell: Vector3i) -> bool:
	var r = _ask(Protocol.MEND, [cell], ahead.foresight.mend.bind(cell), _did)
	return r.done and r.value is Dictionary and not r.value.is_empty()


## Places the block in the hand in use with the brush around `center`, across face
## `normal`, below the cut (see WorldActions.place_at). Returns how many were placed.
func place_at(center: Vector3i, normal: Vector3i) -> int:
	var top: int = game.chunks.top_level()
	var r = _ask(Protocol.PLACE, [center, normal, top], ahead.foresight.place.bind(center, top), _did)
	return r.value.get("placed", 0) if r.done and r.value is Dictionary else 0


## A blow of a sword or a knife held on (WeaponAim.begin_blow) let go: struck as a press of the action button.
func blow_now() -> void:
	if game.character == null or game.player == null:
		return
	held_on = true
	act_in_front()


## The ink in the hand in use (chalk, charcoal, ochre: an item's `ink`), 0 for none.
func ink_held() -> int:
	return int(Items.get_item(held()).get("ink", {}).get("amount", 0)) if held() != "" else 0


## Whether the ink in the hand draws on the face `normal` of `cell`, however far (Drawings.takes).
func sketches(cell: Vector3i, normal: Vector3i) -> bool:
	var way := Drawings.way_of(normal)
	return way >= 0 and ink_held() > 0 and Drawings.takes(game.world, Vector4i(cell.x, cell.y, cell.z, way))


## Opens the face `normal` of `cell` to be drawn on (SketchDesk); true when it can be.
func sketch(cell: Vector3i, normal: Vector3i) -> bool:
	if not sketches(cell, normal):
		return false
	if game.land != null and not game.land.may_build_on(cell):
		game.hud.toast("[draw_not_your_land]")
		return true
	game.player.face_point((Vector3(cell) + Vector3(0.5, 0.0, 0.5)) * CELL)
	game.hud.open_sketch(cell, Drawings.way_of(normal), ink_held())
	return true


## What the action button draws on with ink in the hand: the wall before the player, as high as the eyes, else the floor
## there: [cell, normal], [] for none.
func sketch_ahead() -> Array:
	if ink_held() == 0 or game.character == null:
		return []
	var step: Vector2i = game.character.facing_step()
	var feet: Vector3i = game.character.feet()
	for far in [1, 2]:
		for d: Vector3i in [Vector3i(step.x, 0, 0), Vector3i(0, 0, step.y)]:
			if d != Vector3i.ZERO and sketches(feet + d * far + Vector3i.UP, -d):
				return [feet + d * far + Vector3i.UP, -d]
	var floor_cell := feet + Vector3i(step.x, -1, step.y)
	return [floor_cell, Vector3i.UP] if sketches(floor_cell, Vector3i.UP) else []


## The action button: works in front of the player with the hand in use (see
## WorldActions.act_in_front); a workbench or a campfire is set down, food eaten.
func act_in_front() -> void:
	# A full bucket over a pit, a fish over water: the server's pond work (WorldActions.pond_work), not a drink or a meal.
	if pond_kind() != "":
		cooldown = WorldActions.IDLE_SWING
		_ask(Protocol.FRONT, [game.chunks.cut_level], Callable(), _did_front)
		return
	match use_of():
		"prop":
			game.build.enter(held())
			cooldown = 0.5
			return
		"plant", "sow":
			game.farm.enter(held())
			cooldown = 0.5
			return
		"eat", "heal":
			_eat_held()
			return
		"sharpen":
			_sharpen()
			return
		"play":
			_play()
			cooldown = 0.5
			return
		"kite":
			_fly_kite()
			return
		"sky_lantern":
			_let_go_lantern()
			return
		"bird_call":
			_blow_bird_call()
			return
		"set":
			game.net.request(Protocol.PROP_PUT, [held(), -1, game.chunks.top_level(), game.props.view_turn()])
			cooldown = 0.5
			return
	var ahead_wall := sketch_ahead()
	if not ahead_wall.is_empty() and game.actions.front_kind(game.character) == "":
		sketch(ahead_wall[0], ahead_wall[1])
		cooldown = 0.5
		return
	if fish_aim.thrust():
		return
	if aim.shoots() and front_body() != "lies" and aim.begin(WeaponAim.ACTION):
		# A bow, a sling or a spear is drawn while the button is held and shoots as it is let go (WeaponAim).
		return
	# A sword's strong blow is the sword's (WorldActions.strong_blow): no axe taken for the tree before it.
	# Nor is the tool changed in the middle of a fight.
	if not (aim.strong() and aim.last_share >= WorldActions.STRONG_FROM) and not aim.melee_locked() \
			and not game.duel.dueling():
		auto_tool.for_front()
	blow_share = aim.last_share
	aim.last_share = 0.0
	# Until the reply (at once over the loop), as long as it takes to try again, not every frame.
	cooldown = WorldActions.IDLE_SWING
	_ask(Protocol.FRONT, [game.chunks.cut_level], ahead.foresight.front.bind(game.chunks.cut_level), _did_front)


## A click at `pos` with pond work there (pond_at): the player turns to it, the server hears the new way at once
## (it judges the pit in front by it), then the action button's pond work goes.
func _pond_click(pos: Vector2) -> void:
	if cooldown > 0.0 or pond_at(pos, true) == "":
		return
	game.mirror.send_input()
	act_in_front()


## What the action button did (see act_in_front).
func _did_front(done: Variant) -> void:
	if not _did(done):
		# Too tired to swing: try again a little later, not every frame.
		cooldown = WorldActions.IDLE_SWING


## Something was eaten (or not: `done` false).
func _ate(done: Variant) -> void:
	if done is bool and done:
		game.sound.play("eat", game.player.position)
