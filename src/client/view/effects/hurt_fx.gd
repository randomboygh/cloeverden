extends RefCounted
## A blow that hurt somebody, as it is seen, heard and felt (Protocol.HURT; the user's picks 2027-01-02): the one struck
## flinches and flashes red (Player.take_blow), a dull thud sounds, lower and heavier the harder the blow, and for the
## player's own the side of the screen it came from reddens by its strength with the mark of what struck (BodyFeedback),
## and a heavy one dulls the world's sounds for a moment (Volumes.daze). Held and stepped by FightFx. Also names the voice
## of a blow landing, by the weapon and by what it met (voice). `game` is the Main node.

const Tools := preload("res://src/shared/content/tools.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Volumes := preload("res://src/client/common/volumes.gd")
const Flinch := preload("res://src/client/common/flinch.gd")

## Points of a light blow and of a heavy one: `power` runs 0..1 between them.
const LIGHT := 3.0
const HEAVY := 18.0
## A blow of this power dulls the world's sounds.
const DAZES := 0.4
## How a beast's blow marks the screen, by its `strike` (WildlifeStrikes): claws of a sweep, a dent of a rush, else teeth.
const MARKS := {"sweep": "claws", "rush": "dent"}
## The weapons that cut, and the coats that ring under a blow.
const CUTS := ["sword", "knife", "spear", "bow"]
const RINGS := ["shell"]

var game
## Hurts of others told this frame, [their figure, from, power, whether it killed them]: the player's own blow at them shows its own (FightFx).
var _told := []
## Seconds one killed is still drawn: a blow of the player's own takes that long to land on the screen at most.
const FALLS := 0.5
## The benchmark's (FightFx.hold): a heavy blow shown again every HELD seconds.
const HELD := 0.5
var held := false
var _held_left := 0.0


func _init(g) -> void:
	game = g


static func power_of(points: int) -> float:
	return clampf((points - LIGHT) / (HEAVY - LIGHT), 0.0, 1.0)


## The server's word of a hurt: `number` the player seen, 0 the player's own, from `from`, `points` of health, by `what`; `last`: it
## killed them, so they turn white, and for the player's own all stands still (FightFx.freeze).
func took(number: int, from: Vector3, points: int, what: String, last := false) -> void:
	var power := power_of(points)
	if number != 0:
		var f = game.others.figure_of(number) if game.others != null else null
		if f != null:
			_told.append([f, from, power, last])
			if last:
				game.others.felled(number, FALLS)
		return
	game.player.take_blow(from, power)
	if last and game.fight_fx.strength > 0:
		game.player.whiten(game.fight_fx.freeze())
	game.sound.play("body_hit", game.player.position, lerpf(0.55, 1.0, power), lerpf(1.25, 0.8, power))
	if game.hud != null:
		game.hud.struck(from, power, mark_of(what))
	if game.fight_fx.strength > 0 and power >= DAZES:
		Volumes.daze(power)


func step(delta: float) -> void:
	Volumes.step_daze(delta)
	if held and game.hud != null:
		_held_left -= delta
		if _held_left <= 0.0:
			_held_left = HELD
			game.hud.struck(game.player.position + Vector3.RIGHT, 1.0, "claws")
	for t: Array in _told:
		var f = t[0]
		if not is_instance_valid(f):
			continue
		if game.fight_fx.expects(f.position):
			if t[3]:
				game.fight_fx.decides(f)
			continue
		f.take_blow(t[1], t[2])
		if t[3] and game.fight_fx.strength > 0:
			f.whiten(Flinch.WHITE_TIME * 2.0)
		game.sound.play("body_hit", f.position, lerpf(0.4, 0.8, t[2]), lerpf(1.25, 0.8, t[2]))
	_told.clear()


## The mark a blow by `what` leaves on the screen: "claws", "teeth", "dent" or "cut".
static func mark_of(what: String) -> String:
	if what.begins_with("animal:"):
		return MARKS.get(AiRules.SPECIES.get(what.trim_prefix("animal:"), {}).get("strike", ""), "teeth")
	return "cut" if Tools.weapon(what.trim_prefix("player:")).get("tool", "") in CUTS else "dent"


## The voice of the player's blow `done` (WorldActions' reply, `hit`) with `item` in the hand: by the weapon, or the ring of
## a shell. "" when it met no body (a straw dummy): that sounds as wood does.
func voice(done: Dictionary, item: String) -> String:
	if done.has("animal"):
		var a = game.wildlife.by_id(int(done.animal))
		var kind: String = a.kind if a != null else game.creatures.kind_of_dying(int(done.animal))
		if AiRules.SPECIES.get(kind, {}).get("coat", "") in RINGS:
			return "hit_shell"
	elif game.fight_fx.person_at(done.at) == null:
		return ""
	var tool: String = Tools.weapon(item).get("tool", Tools.of(item).get("tool", "hand")) if item != "" else "hand"
	return "hit_blade" if tool in CUTS else "hit_fist" if tool == "hand" else "hit_blunt"
