extends RefCounted
## What the body sees to by itself while the player is busy with something else, each a setting of its own, off by default:
## - `auto_sharpen`: a tool of the bag nearly worn out is sharpened with a whetstone of the bag (Whetstone), between two
##   blows;
## - `auto_torch`: at night and in a cave the light of the bag that reaches farthest goes into the free hand, the one not in
##   use, and is put away as it gets light, by a fire or by a lamp; a light the player took stays theirs;
## - `auto_bandage`: a wound is bound up with a medicine of the bag once the body is out of a fight: not hurt for CALM
##   seconds, no beast that means to bite near (MarkerWalk.beasts_near).
## It is looked at every LOOK_EVERY seconds, one thing at a time, and asked of the server as the bag's own buttons ask. The
## lock on the action button (WorkLock) goes on through the night while there is a light to take. `game` is the Main node.

const Items := preload("res://src/shared/content/items.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Whetstone := preload("res://src/shared/game/craft/whetstone.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Mat := preload("res://src/shared/content/materials.gd")

const CELL := WorldData.CELL
const LOOK_EVERY := 0.5
## Seconds the server is given to do one thing before the next is asked for.
const PAUSE := 2.0
## A tool is sharpened with this share of its strokes left: the stone, worn by each use, serves the longer for it.
const WORN := 0.2
## How bright a torch would burn where the body stands (_dark: 0 by day and under a full moon's half of the light, 1 at dusk's
## end and in a cave by day, 2 in full darkness) for a light to be taken out, and to be put away, and for how many seconds on
## end.
const DARK := 0.9
const LIGHT := 0.6
const DARK_FOR := 1.0
const LIGHT_FOR := 3.0
## By a fire that lights the body this much (Effects.torch_off), or a lamp set down nearer than this share of its reach, no
## light is held.
const BY_FIRE := 0.5
const BY_LAMP := 0.6
## Seconds with no wound before one is bound up, how near (cells) no beast that means to bite may be, and the share of the health
## under which any medicine will do, whatever of it goes for nothing.
const CALM := 5.0
const BEAST_NEAR := 12.0
const LOW := 0.4

var game
var _clock := 0.0
var _calm := 0.0
var _health := 0.0
## The light taken out by itself, "" for none, and the hand it is in; how long it is dark, or light, round the body.
var _light := ""
var _hand := 0
var _turned := 0.0


func _init(g) -> void:
	game = g


func _wants(key: String) -> bool:
	return game.settings != null and bool(game.settings.value(key, false))


func step(delta: float) -> void:
	var who = game.character
	if who == null or game.world == null:
		return
	var health: float = who.vitals.health
	_calm = 0.0 if health < _health - 0.01 else _calm + delta
	_health = health
	_clock -= delta
	if _clock > 0.0:
		return
	_clock = LOOK_EVERY
	if who.is_dead() or who.vitals.asleep or game.hud.dueling:
		return
	_see_to_light()
	if game.controls.cooldown <= 0.0 and (_bind_up() or _sharpen()):
		_clock = PAUSE


# --- The whetstone ------------------------------------------------------------------------


func _sharpen() -> bool:
	if not _wants("auto_sharpen"):
		return false
	var i := dull(game.character.inventory)
	if i < 0:
		return false
	game.net.request(Protocol.SHARPEN, [i])
	return true


## The slot of the tool of bag `inv` nearest to breaking of those a whetstone there sharpens and that have no more than
## WORN left of the strokes they can have, -1 for none.
static func dull(inv) -> int:
	var stones := {}
	for s in inv.slots:
		if s != null and Whetstone.is_stone(s[0]):
			stones[s[0]] = true
	var at := -1
	var least := INF
	for i in inv.slots.size() if not stones.is_empty() else 0:
		var left: float = inv.durability_left(i)
		if left < 0.0 or left >= least or left > WORN * (1.0 - inv.ground_share(i)) or inv.works.has(i) or Whetstone.keen(inv, i):
			continue
		var id: String = inv.slots[i][0]
		if stones.keys().any(func(stone: String) -> bool: return Whetstone.takes(stone, id)):
			least = left
			at = i
	return at


# --- The light ----------------------------------------------------------------------------


func _see_to_light() -> void:
	var c = game.controls
	if _light != "" and (c.hands[_hand] != _light or not _wants("auto_torch")):
		# The player put it away, burned it up or took another: it is theirs to see to.
		_light = ""
	if not _wants("auto_torch"):
		return
	var dark := _dark()
	var turned := dark < LIGHT if _light != "" else dark >= DARK
	_turned = _turned + LOOK_EVERY if turned else 0.0
	if _turned < (LIGHT_FOR if _light != "" else DARK_FOR):
		return
	_turned = 0.0
	if _light != "":
		_light = ""
		_hold("", _hand)
	elif game.character.light_held() == "" and c.hands[1 - c.active] == "":
		_light = brightest(game.character.inventory)
		if _light != "":
			_hand = 1 - c.active
			_hold(_light, _hand)


## How dark it is round the body, as a torch would burn there (Sky.darkness). By a fire or a lamp it is light, and a house
## is no darker than what is outside; a cave is dark by day too.
func _dark() -> float:
	var at: Vector3 = game.player.position
	var lamps: Array = game.effects.lamps
	if game.effects.torch_off(at) >= BY_FIRE or lamps.any(func(lamp: Dictionary) -> bool:
			return lamp.at.distance_to(at) < lamp.reach * BY_LAMP):
		return 0.0
	return game.sky.darkness(at.y + CELL, game.effects.sheltered(at) and _under_rock(at))


## Whether what is over the head at `at` (world units) is the land's own, not a roof somebody built.
func _under_rock(at: Vector3) -> bool:
	var c := Vector3i((at / CELL).floor())
	for y in range(c.y + 2, game.world.size_y):
		var m: int = game.world.get_cell(c.x, y, c.z)
		if Mat.is_solid(m) and m != Mat.LOG and m != Mat.LEAVES:
			return game.world.is_natural(c.x, y, c.z)
	return false


## Puts `id` ("" for nothing) into hand `hand`, the hand in use staying so.
func _hold(id: String, hand: int) -> void:
	var c = game.controls
	var active: int = c.active
	c.put_in_hand(id, hand, id != "")
	c.set_active(active)


## The thing of bag `inv` whose light reaches farthest, "" for none.
static func brightest(inv) -> String:
	var best := ""
	var far := 0.0
	for s in inv.slots:
		if s != null and float(Items.get_item(s[0]).get("light", 0.0)) > far:
			far = Items.get_item(s[0]).light
			best = s[0]
	return best


## Whether the dark is seen to: a light is held, or one of the bag would be.
func lights_up() -> bool:
	return _wants("auto_torch") and (game.character.light_held() != "" or brightest(game.character.inventory) != "")


# --- The bandage --------------------------------------------------------------------------


func _bind_up() -> bool:
	var walk = game.controls.tap_walk
	if not _wants("auto_bandage") or _calm < CALM or not walk.beasts_near(true, BEAST_NEAR).is_empty():
		return false
	var i := medicine(game.character)
	if i < 0:
		return false
	game.net.request(Protocol.EAT, [i])
	return true


## The slot of the medicine for the wounds of `who`: the strongest that goes for nothing in no part, or, with little health
## left, the weakest there is; -1 for none needed or none there.
static func medicine(who) -> int:
	var v = who.vitals
	var short: float = v.most - v.health
	var best := -1
	var best_heal := 0.0
	var weakest := -1
	var weakest_heal := INF
	for i in who.inventory.slots.size():
		var s = who.inventory.slots[i]
		if s == null or Tools.use_of(s[0]) != "heal" or Items.heal_time(s[0]) > 0.0 and v.mending > 0.0:
			continue
		var heal := Items.heal(s[0])
		if heal <= short and heal > best_heal:
			best_heal = heal
			best = i
		if heal < weakest_heal:
			weakest_heal = heal
			weakest = i
	return best if best >= 0 else weakest if v.health < v.most * LOW else -1

