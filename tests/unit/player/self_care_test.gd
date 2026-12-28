extends "res://tests/unit/player/work_lock_test.gd"
## What the body does by itself: sees to a tool worn down, to the dark and to a wound (src/client/input/work/self_care.gd), and
## goes after another player in their steps (follow_walk.gd): how near it keeps, round a wall and back out of a loop, and
## what ends it. In the game itself: server_test (the button on the card of a player met).

const SelfCare := preload("res://src/client/input/work/self_care.gd")
const Whetstone := preload("res://src/shared/game/craft/whetstone.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")

const STONE := "tools:whetstone"
const AXE := "tools:iron_axe"
const TORCH := "tools:torch"
const LANTERN := "tools:tar_torch"


## What the care of oneself asks a game for.
class CareGame extends LockGame:
	var sky := Heavens.new()
	var effects := Lights.new()
	var net := Asks.new()
	var wildlife = null
	var others = null

	func _init() -> void:
		world = WorldData.new(24, Vector2i(16, 16))
		hud = Quiet.new()
		character = Patient.new()
		controls = Both.new()
		controls.game = self
		controls.tap_walk = FollowWalk.new(self)


class Quiet extends Words:
	var dueling := false


## The player's character, with its vitals.
class Patient extends Walker:
	var vitals := Vitals.new()
	var hands: Array = []

	func light_held() -> String:
		for id: String in hands:
			if float(Items.get_item(id).get("light", 0.0)) > 0.0:
				return id
		return ""


## Two hands, the first in use.
class Both extends Hands:
	var game
	var cooldown := 0.0
	var active := 0
	var hands: Array = ["tools:stone_axe", ""]

	func put_in_hand(id: String, hand: int, _tell: bool) -> void:
		hands[hand] = id
		active = hand
		game.character.hands = hands

	func set_active(hand: int) -> void:
		active = hand


class Heavens:
	## How bright a torch would burn: under the open sky, and under a roof or in a cave.
	var gain := 0.0
	var under := 1.0

	func darkness(_y: float, sheltered: bool) -> float:
		return maxf(gain, under) if sheltered else gain


class Lights:
	var lamps: Array = []
	var fire := 0.0
	var roofed := false

	func torch_off(_at: Vector3) -> float:
		return fire

	func sheltered(_at: Vector3) -> bool:
		return roofed


class Asks:
	var asked: Array = []

	func request(kind: String, args: Array) -> void:
		asked.append([kind, args])


## Where the other players are seen (Others).
class Crowd:
	var at := {}

	func position_of(id: int) -> Vector3:
		return at.get(id, Vector3.INF)


func run() -> void:
	_test_dull()
	_test_medicine()
	_test_light()
	_test_follow()
	_test_follow_ends()


## The tool nearest to breaking is sharpened, once a fifth of its strokes is left, and only with a stone in the bag.
func _test_dull() -> void:
	var inv := Inventory.new()
	var lasts := int(Items.get_item(AXE).durability)
	inv.slots[0] = Inventory.stack(AXE, 1, int(lasts * 0.9))
	inv.slots[1] = Inventory.stack("tools:iron_pickaxe", 1, int(Items.get_item("tools:iron_pickaxe").durability * 0.95))
	_check(SelfCare.dull(inv) == -1, "with no whetstone nothing is sharpened")
	inv.slots[2] = Inventory.stack(STONE, 1)
	_check(SelfCare.dull(inv) == 1, "the most worn goes first: %d" % SelfCare.dull(inv))
	inv.slots[1] = null
	_check(SelfCare.dull(inv) == 0, "then the next")
	inv.slots[0] = Inventory.stack(AXE, 1, int(lasts * 0.5))
	_check(SelfCare.dull(inv) == -1, "half worn it can wait")
	# In the game: asked of the server when the switch is on and the hands are free, and not again at once.
	var g := CareGame.new()
	g.character.inventory.slots[3] = Inventory.stack(AXE, 1, int(lasts * 0.9))
	g.character.inventory.slots[4] = Inventory.stack(STONE, 1)
	var care := SelfCare.new(g)
	_pass(care, 3.0)
	_check(g.net.asked.is_empty(), "off by default")
	g.settings.values.auto_sharpen = true
	g.controls.cooldown = 0.5
	_pass(care, 3.0)
	_check(g.net.asked.is_empty(), "not in the middle of a blow")
	g.controls.cooldown = 0.0
	_pass(care, 1.0)
	_check(g.net.asked == [[Protocol.SHARPEN, [3]]], "between two blows it is asked for: %s" % [g.net.asked])
	g.player.free()


## Lets `secs` seconds go by for `care`.
func _pass(care: SelfCare, secs: float) -> void:
	for i in roundi(secs * 20.0):
		care.step(0.05)


## A wound is bound up once the body is out of the fight, with what goes for nothing in no part; hurt badly, with whatever
## there is.
func _test_medicine() -> void:
	var g := CareGame.new()
	var who = g.character
	var herbs := []
	for id: String in Items.IDS:
		if Tools.use_of(id) == "heal" and Items.heal_time(id) <= 0.0:
			herbs.append(id)
	herbs.sort_custom(func(a: String, b: String) -> bool: return Items.heal(a) < Items.heal(b))
	var weak: String = herbs[0]
	var strong: String = herbs[-1]
	_check(Items.heal(strong) > Items.heal(weak), "there are medicines weak and strong: %s, %s" % [weak, strong])
	who.inventory.slots[0] = Inventory.stack(strong, 1)
	who.inventory.slots[1] = Inventory.stack(weak, 1)
	who.vitals.health = who.vitals.most
	_check(SelfCare.medicine(who) == -1, "whole, none is needed")
	who.vitals.health = who.vitals.most - Items.heal(weak)
	_check(SelfCare.medicine(who) == 1, "for a scratch the weak one")
	who.vitals.health = who.vitals.most - Items.heal(strong)
	_check(SelfCare.medicine(who) == 0, "for a wound the strong one")
	who.inventory.slots[1] = null
	who.vitals.health = who.vitals.most - Items.heal(strong) * 0.5
	_check(SelfCare.medicine(who) == -1, "the strong one is not spent on half of it")
	who.vitals.health = who.vitals.most * 0.3
	_check(SelfCare.medicine(who) == 0, "but near death it is")
	g.settings.values.auto_bandage = true
	var care := SelfCare.new(g)
	_pass(care, SelfCare.CALM - 1.0)
	_check(g.net.asked.is_empty(), "not while the fight may go on")
	who.vitals.health -= 5.0
	_pass(care, SelfCare.CALM - 1.0)
	_check(g.net.asked.is_empty(), "a new wound counts from the start")
	_pass(care, 2.0)
	_check(g.net.asked == [[Protocol.EAT, [0]]], "in a calm it is bound up: %s" % [g.net.asked])
	g.player.free()


## In the dark the brightest light of the bag goes into the free hand, and is put away as it gets light or by a lamp; what
## the player holds stays as they took it.
func _test_light() -> void:
	var g := CareGame.new()
	g.player.position = Vector3(8.5, 2.0, 8.5) * CELL
	g.character.inventory.add(TORCH, 1)
	g.character.inventory.add(LANTERN, 1)
	var best := SelfCare.brightest(g.character.inventory)
	_check(Items.get_item(best).light >= Items.get_item(TORCH).light and Items.get_item(best).light >= Items.get_item(LANTERN).light, "the brightest of the bag: %s" % best)
	var care := SelfCare.new(g)
	g.sky.gain = 2.0
	_pass(care, 3.0)
	_check(g.controls.hands[1] == "" and not care.lights_up(), "off by default")
	g.settings.values.auto_torch = true
	_check(care.lights_up(), "on, the dark is seen to")
	g.sky.gain = 0.4
	_pass(care, 5.0)
	_check(g.controls.hands[1] == "", "none under a full moon")
	g.sky.gain = 2.0
	_pass(care, 3.0)
	_check(g.controls.hands == ["tools:stone_axe", best] and g.controls.active == 0, "taken in the dark, the tool still in use: %s" % [g.controls.hands])
	g.effects.lamps = [{"at": g.player.position + Vector3(1.0, 0.0, 0.0), "reach": 5.0}]
	_pass(care, 5.0)
	_check(g.controls.hands[1] == "", "put away by a lamp")
	g.effects.lamps = []
	_pass(care, 3.0)
	g.sky.gain = 0.0
	_pass(care, 5.0)
	_check(g.controls.hands[1] == "", "and as it gets light")
	# A cave is dark by day, a house is not.
	g.effects.roofed = true
	_pass(care, 3.0)
	_check(g.controls.hands[1] == "", "under a roof by day none is needed")
	g.world.set_cell(8, 6, 8, Mat.STONE)
	g.world.set_natural(8, 6, 8, true)
	_pass(care, 3.0)
	_check(g.controls.hands[1] == best, "under the land's own rock it is")
	# One the player took themselves.
	g.controls.put_in_hand(TORCH, 1, true)
	g.effects.roofed = false
	_pass(care, 5.0)
	_check(g.controls.hands[1] == TORCH, "the player's own stays in the hand")
	g.player.free()


## The leader goes along `path` (cells) at `pace` cells a second, the body after them for `secs` seconds of a phone: the
## farthest it was off them across the ground on the way, in cells.
func _led(g: CareGame, crowd: Crowd, path: Array[Vector3], pace: float, secs: float) -> float:
	var walk = g.controls.tap_walk
	var body = PlayerScript.new()
	body.body.world = g.world
	body.body.on_ground = true
	body.position = g.player.position
	var at: Vector3 = crowd.at[2] / CELL
	var next := 0
	var far := 0.0
	for i in roundi(secs * 30.0):
		if next < path.size():
			at = at.move_toward(path[next], pace / 30.0)
			if at == path[next]:
				next += 1
			crowd.at[2] = at * CELL
		g.player.position = body.position
		g.character.position = body.position
		body.body.move_input = walk.move(1.0 / 30.0)
		body.step(1.0 / 30.0, walk.jump())
		if walk.following():
			far = maxf(far, _off(body.position, crowd.at[2]))
	g.player.position = body.position
	body.free()
	return far


static func _off(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length() / CELL


## A flat piece of stone with a player on it, `at` cells, and the body at TOP near them.
func _with_leader(at: Vector3) -> CareGame:
	var stone := _stone()
	var g := CareGame.new()
	g.world = stone.world
	g.player.position = stone.player.position
	stone.player.free()
	g.others = Crowd.new()
	g.others.at[2] = at * CELL
	return g


## The body keeps a few cells behind, goes round a wall as the leader did, and does not walk a loop they made after them.
func _test_follow() -> void:
	var g := _with_leader(Vector3(24.5, TOP, 20.5))
	var walk = g.controls.tap_walk
	_check(not walk.follow(3, "Аня") and walk.follow(2, "Боря") and walk.following() and walk.far_name == "Боря", "only one who is seen is followed")
	var none: Array[Vector3] = []
	_led(g, g.others, none, 0.0, 1.0)
	_check(_off(g.player.position, Vector3(20.5, 0.0, 20.5) * CELL) < 0.1, "near enough the body stands: at %s" % [g.player.position / CELL])
	var along: Array[Vector3] = [Vector3(40.5, TOP, 20.5)]
	var far := _led(g, g.others, along, 4.0, 7.0)
	var off := _off(g.player.position, g.others.at[2])
	_check(far < FollowWalk.AWAY + 2.0 and off > 1.0 and off < FollowWalk.AWAY + 0.1, "behind them all the way (%.1f at the most), and it stands by them: %.1f" % [far, off])
	# Stopped on the way and begun again, it has nothing of the way of before (it went on with that one's end: an error a frame).
	along = [Vector3(40.5, TOP, 30.5)]
	_led(g, g.others, along, 4.0, 2.0)
	_check(walk._next > 0 and walk._grows, "on its way after them again: point %d of %d" % [walk._next, walk._way.size()])
	walk.stop()
	walk.follow(2, "Боря")
	_led(g, g.others, none, 0.0, 0.2)
	_check(walk._way.is_empty() and not walk.jump(), "begun anew, it stands by them: %d points" % walk._way.size())
	g.player.free()
	# Round a wall.
	g = _with_leader(Vector3(24.5, TOP, 20.5))
	for z in range(10, 30):
		for y in [TOP, TOP + 1]:
			g.world.set_cell(27, y, z, Mat.STONE)
	walk = g.controls.tap_walk
	walk.follow(2, "Боря")
	var round: Array[Vector3] = [Vector3(24.5, TOP, 31.5), Vector3(30.5, TOP, 31.5), Vector3(30.5, TOP, 20.5)]
	_led(g, g.others, round, 4.0, 12.0)
	_check(walk.following() and g.player.position.x / CELL > 28.0 and _off(g.player.position, g.others.at[2]) < FollowWalk.AWAY + 0.1,
		"round a wall, as they went: at %s" % [g.player.position / CELL])
	g.player.free()
	# A loop of theirs: the trail is cut where they come back to it.
	g = _with_leader(Vector3(21.5, TOP, 20.5))
	walk = g.controls.tap_walk
	walk.follow(2, "Боря")
	for at: Vector3 in [Vector3(21.5, TOP, 20.5), Vector3(22.5, TOP, 20.5), Vector3(23.5, TOP, 20.5), Vector3(23.5, TOP, 21.5), Vector3(23.5, TOP, 22.5),
			Vector3(22.5, TOP, 22.5), Vector3(22.5, TOP, 21.5), Vector3(22.5, TOP, 20.5)]:
		walk._note(at * CELL)
	_check(walk._trail.size() == 2, "a loop is not walked after them: %d points left" % walk._trail.size())
	g.player.free()


## What ends it: no way to them, being out of sight, a wound and a beast that means to bite.
func _test_follow_ends() -> void:
	var none: Array[Vector3] = []
	# Up a cliff nobody climbs.
	var g := _with_leader(Vector3(24.5, TOP, 20.5))
	for z in 48:
		for x in range(28, 48):
			for y in range(TOP, TOP + 4):
				g.world.set_cell(x, y, z, Mat.STONE)
	var walk = g.controls.tap_walk
	walk.follow(2, "Боря")
	g.others.at[2] = Vector3(33.5, TOP + 4, 20.5) * CELL
	_led(g, g.others, none, 0.0, 2.0)
	_check(walk.following(), "no way to them is looked for again")
	_led(g, g.others, none, 0.0, FollowWalk.VAIN)
	_check(not walk.following() and g.hud.said == ["[cant_get_there]"], "then given up: %s" % [g.hud.said])
	# (A phone looks so long that the time runs out first.)
	walk.follow(2, "Боря")
	walk._fails = -1000
	_led(g, g.others, none, 0.0, FollowWalk.VAIN - 1.0)
	_check(walk.following(), "looked for for a while")
	_led(g, g.others, none, 0.0, 2.0)
	_check(not walk.following() and g.hud.said.size() == 2 and g.hud.said[1] == "[cant_get_there]", "and no longer: %s" % [g.hud.said])
	g.player.free()
	# Out of sight.
	g = _with_leader(Vector3(24.5, TOP, 20.5))
	walk = g.controls.tap_walk
	walk.follow(2, "Боря")
	_led(g, g.others, none, 0.0, 0.5)
	g.others.at = {2: Vector3.INF}
	for i in 30 * 4:
		walk.move(1.0 / 30.0)
	_check(walk.following(), "a while out of sight they are waited for")
	for i in 30 * 2:
		walk.move(1.0 / 30.0)
	_check(not walk.following() and g.hud.said == [Lang.f("[follow_lost]", ["Боря"])], "not for ever: %s" % [g.hud.said])
	# A wound; a deer beside them does not matter, a wolf that hunts does.
	g.others.at[2] = Vector3(24.5, TOP, 20.5) * CELL
	walk.follow(2, "Боря")
	g.character.vitals.health -= 10.0
	walk.move(0.05)
	_check(not walk.following() and g.hud.said[-1] == "[walk_stopped_hurt]", "a wound ends it")
	g.wildlife = {"animals": []}
	walk.follow(2, "Боря")
	var beast := Beast.new()
	beast.pos = g.player.position + Vector3(2.0, 0.0, 0.0)
	beast.kind = "animals:deer"
	g.wildlife.animals.append(beast)
	_check(walk.beasts_near().size() == 1, "a deer stands by them")
	_pass_by(walk, 1.0)
	_check(walk.following(), "a deer beside does not")
	beast.kind = "animals:wolf"
	beast.state = "walk"
	_pass_by(walk, 1.0)
	_check(walk.following(), "nor a wolf going its way")
	beast.state = "hunt"
	_pass_by(walk, 1.0)
	_check(not walk.following() and g.hud.said[-1] == "[walk_stopped_beast]", "one that hunts does: %s" % [g.hud.said[-1]])
	g.player.free()


class Beast:
	var id := 7
	var kind := ""
	var state := ""
	var gone := false
	var owner := -1
	var pos := Vector3.ZERO

	func aloft() -> bool:
		return false


func _pass_by(walk: FollowWalk, secs: float) -> void:
	for i in roundi(secs * 20.0):
		walk.move(0.05)
