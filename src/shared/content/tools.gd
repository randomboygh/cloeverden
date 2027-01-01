extends RefCounted
## Tools and what they can do to cells: a material says what digs it (its `dig`) and how
## hard it is (`hardness`), a tool item says what it is (`tool`), its power, how many
## cells a swing takes (`area`), how long a swing lasts and how far it reaches
## (plan/design/character.md, "Взаимодействие с миром"). Bare hands are the tool when
## nothing is held, with the abilities the start of the world gives them (HAND, from
## Starts.START). Hands, a sword and a scythe cut the top of grass (the material's
## `mow`) before anything digs the ground under it. Also what a held item is used for,
## the order cells are worked in (around a cell that was tapped, and in front of the
## body for the action button, outward from it so the body is dug under last), and the
## shapes of the brush blocks are placed with. What a tool can get out of the world
## (can_dig, can_chop, can_dig_out, can_gather, mows) the hands' rules
## (src/shared/game/hands/world_actions.gd) and the content graph ask alike. A tool's class is an
## open word: the engine knows the work in the world of WORLD_KINDS, and a tool of any other
## class (a knife, a hammer) works there as bare hands and is asked for by recipes and
## stations. Shared, so the server can check the same rules.

const Mat := preload("res://src/shared/content/materials.gd")
const Items := preload("res://src/shared/content/items.gd")
const Starts := preload("res://src/shared/content/starts.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The classes of tools whose work in the world the engine knows (see can_dig and the rest).
const WORLD_KINDS := ["axe", "pickaxe", "shovel", "sword", "scythe", "rod", "leister", "hoe", "sickle", "can", "ice", "net", "pan", "cast_net"]
## The `hardness` of ground to dig with a shovel that bare hands and a pickaxe dig too; harder ground (volcanic ash)
## takes a shovel of that power.
const SOFT := 1
## How far blocks, plants and seeds are placed from the body, in cells.
const PLACE_REACH := 10
## Brushes of the hand that places: squares across the tapped face, two cells one on
## top of the other (a wall a body tall, or the opening of a passage), and a line (one
## cell, the stroke kept straight along the way it first went); then the blueprint's
## (`plan`, a shape of Plans.shape: a stroke draws its ghost, the action button builds
## it), which place one cell in front as 1×1 does.
const BRUSHES := [
	{"title": "1×1", "size": 1},
	{"title": "2×2", "size": 2},
	{"title": "3×3", "size": 3},
	{"title": "1×2", "size": 1, "tall": true},
	{"title": "[line]", "size": 1, "line": true},
	{"title": "[wall]", "size": 1, "plan": "wall"},
	{"title": "[floor]", "size": 1, "plan": "floor"},
	{"title": "[room]", "size": 1, "plan": "room"},
]

## Bare hands, a tool record like an item's: grass, leaves, soft ground (`slow` times slower
## than they swing), berries and branches. Not an item: their abilities are the start's
## (the `hand_*` fields of Starts.START), read again with the registries.
static var HAND := {}


static func _static_init() -> void:
	refresh()


static func refresh() -> void:
	var s: Dictionary = Starts.START
	HAND = {"id": "", "title": "[hands]", "tool": "hand", "power": s.hand_power, "area": s.hand_area, "swing": s.hand_swing,
		"reach": s.hand_reach, "blow_reach": s.hand_blow_reach, "mows": s.hand_mows, "slow": s.hand_slow}


## The tool record of item `id` (see Items) for the work in the world: bare hands for "",
## an item that is no tool or a tool of a class the world does not know (WORLD_KINDS).
static func of(id: String) -> Dictionary:
	if id == "":
		return HAND
	var item := Items.get_item(id)
	return item if not item.is_empty() and item.tool in WORLD_KINDS else HAND


## Whether item `id` works in the world as a tool (one of WORLD_KINDS).
static func is_tool_item(id: String) -> bool:
	return of(id) != HAND


## Whether bag `inv` holds a tool of class `kind`.
static func holds(inv, kind: String) -> bool:
	return held_of(inv, kind) != ""


## The item of the first tool of class `kind` in bag `inv`, "" for none.
static func held_of(inv, kind: String) -> String:
	for s in inv.slots:
		if s != null and Items.get_item(s[0]).get("tool", "none") == kind:
			return s[0]
	return ""


## The best tool of class `kind` in bag `inv` (the strongest, then of the best quality,
## then the first), "" for none; `skip` is left out (the other hand holds it).
static func best_of(inv, kind: String, skip := "") -> String:
	var best := ""
	var best_power := -1
	var best_q := -1
	for s in inv.slots:
		if s == null or s[0] == skip or s[0] == best:
			continue
		var item := Items.get_item(s[0])
		if item.get("tool", "none") != kind:
			continue
		var power: int = int(item.get("power", 0))
		var q: int = inv.tool_quality(s[0])
		if power > best_power or power == best_power and q > best_q:
			best = s[0]
			best_power = power
			best_q = q
	return best


## What item `id` in a hand is used for: "tool" (dig, chop, mow with it), "place" (a
## block), "plant" (a bush), "sow" (seeds), "prop" (a thing set on the ground, in the build mode), "set"
## (a thing set down with no build mode, straight from the hand: a cup on a trunk, a ball), "eat"
## (food), "heal" (a bandage), "play" (a musical instrument, Music), "sharpen" (a whetstone,
## Whetstone), "bird_call" (blown to call a flock down), "rope" (thrown at a cliff, Ropes), "zip" (tied to a post, Zips), else "hand" (the hand works as bare hands).
static func use_of(id: String) -> String:
	if id == "":
		return "hand"
	var item := Items.get_item(id)
	if item.is_empty():
		return "hand"
	if item.get("instrument", {}).get("sound", "") != "":
		return "play"
	if item.get("kite", {}).get("line", 0.0) > 0.0:
		return "kite"
	if item.get("sky_lantern", {}).get("kind", "") != "":
		return "sky_lantern"
	if item.get("bird_call", 0) > 0:
		return "bird_call"
	if int(item.get("rope", {}).get("length", 0)) > 0:
		return "rope"
	if int(item.get("zip", 0)) > 0:
		return "zip"
	if item.tool != "none":
		return "tool"
	if item.place != "":
		return "place"
	if item.plant != "":
		return "plant"
	if item.sow != "" or item.crop != "" or item.get("fertilises", 0.0) > 0.0 or item.get("keeps_wet", 0.0) > 1.0:
		return "sow"
	if int(item.get("taps", 0)) > 0 or float(item.get("climbs", 0.0)) > 0.0 or float(item.get("ball", 0.0)) > 0.0:
		return "set"
	if item.prop != "none":
		return "prop"
	if item.food > 0.0 or item.drink > 0.0:
		return "eat"
	if item.heal > 0.0:
		return "heal"
	if not item.get("sharpens", []).is_empty():
		return "sharpen"
	return "hand"


## Whether item `id` is a road laid into the ground (its `place` a material Mat.is_laid):
## a block of the build mode drawn as a flat strip on the ground (Plans.draw), never put
## on top of it by hand.
static func lays(id: String) -> bool:
	return id != "" and Mat.is_laid(Mat.index(Items.get_item(id).get("place", "")))


## The material a cell of `m` becomes when its top is cut, -1 when it has no top to cut.
static func mown(m: int) -> int:
	return Mat.mow_to[m]


## Whether tool `t` cuts grass: what grows tall on it at least (the item's `mows`).
static func mows(t: Dictionary) -> bool:
	return t.get("mows", "none") != "none"


## Whether tool `t` cuts grass down to the ground too, not only what grows tall on it.
static func mows_low(t: Dictionary) -> bool:
	return t.get("mows", "none") == "all"


## Whether tool `t` (see of) can dig a cell of material `m`.
static func can_dig(t: Dictionary, m: int) -> bool:
	var rec: Dictionary = Mat.RECORDS[m]
	match rec.dig:
		"hand":
			return true
		"shovel":
			if rec.hardness <= SOFT:
				return t.tool in ["hand", "shovel", "pickaxe"]
			return t.tool == "shovel" and t.power >= rec.hardness
		"pickaxe", "axe":
			return t.tool == rec.dig and t.power >= rec.hardness
	return false


## Whether tool `t` breaks deposit `p` (a plant record with `breaks_to`: obsidian on basalt) off the ground it lies on:
## a tool of its class (`dig`) with the power of its `hardness`.
static func can_break(t: Dictionary, p: Dictionary) -> bool:
	return t.tool == p.dig and int(t.get("power", 0)) >= int(p.hardness)


## Whether tool `t` fells a tree, hit after hit, or a bush at one go: an axe.
static func can_chop(t: Dictionary) -> bool:
	return t.tool == "axe"


## Whether tool `t` takes the wood of tree species `s` (a Trees record): an axe with the power of its `hardness`.
static func can_fell(t: Dictionary, s: Dictionary) -> bool:
	return can_chop(t) and int(t.get("power", 0)) >= int(s.get("hardness", 0))


## Whether tool `t` casts a line into water for the fish there to bite (Fishing): a rod.
static func can_fish(t: Dictionary) -> bool:
	return t.get("tool", "") == "rod"


## Whether tool `t` is thrust into shallow water at the fish there (WorldActions.thrust): a leister, a fish spear.
static func spears_fish(t: Dictionary) -> bool:
	return t.get("tool", "") == "leister"


## Whether tool `t` is thrown onto the water over the fish there (WorldActions.throw_net): a cast net.
static func casts_net(t: Dictionary) -> bool:
	return t.get("tool", "") == "cast_net"


## Whether tool `t` cuts holes in the ice of frozen water (Ice): an ice pick, an auger.
static func cuts_ice(t: Dictionary) -> bool:
	return t.get("tool", "") == "ice"


## Whether tool `t` digs a bush out whole, to be planted again: a shovel.
static func can_dig_out(t: Dictionary) -> bool:
	return t.tool == "shovel"


## The classes of tools that strike or shoot animals: the blow takes their item's power (a snowball is thrown as a spear is,
## but hurts no one: bursts).
const WEAPON_KINDS := ["sword", "knife", "spear", "sling", "bow", "snowball"]
## The class of what is held up before the body (Guards): it takes blows and strikes none.
const SHIELD := "shield"


## The item record of weapon `id` (one of WEAPON_KINDS), {} for anything else.
static func weapon(id: String) -> Dictionary:
	var item := Items.get_item(id) if id != "" else {}
	return item if not item.is_empty() and item.tool in WEAPON_KINDS else {}


## How far a blow with item `id` held lands past the body of the one struck, in world units: a sword's own, a fist's with
## nothing that strikes in the hand.
static func blow_reach(id: String) -> float:
	var arm := weapon(id)
	return float((arm if not arm.is_empty() else of(id)).get("blow_reach", 1.4))


## Whether the item record `t` strikes an animal in front before it works anything else:
## a sword or a knife (any other hand strikes first only one right by the body).
static func hunts(t: Dictionary) -> bool:
	return t.get("tool", "") in ["sword", "knife"]


## Whether tool record `t` (Tools.of) may strike in a fight though it is no weapon (ActionsFight.strike): any tool of the
## world with a power (an axe, a pickaxe, a shovel, a scythe, a sickle, a hoe, an ice pick), not the bare hand.
static func fights(t: Dictionary) -> bool:
	return t.tool != "hand" and not t.tool in WEAPON_KINDS and int(t.get("power", 0)) > 0


## Whether a hand holding item `id`, of tool record `t` (Tools.of), has something to strike a blow with: a weapon, a tool
## that fights, or the hand itself.
static func strikes(id: String, t: Dictionary) -> bool:
	return not weapon(id).is_empty() or t.tool == "hand" or fights(t)


## Whether tool record `t` (Tools.of) strikes a strong blow at no one when it is held on (its `strong_area` or
## `strong_chop`, WorldActions.strong_blow): a sword.
static func strong(t: Dictionary) -> bool:
	return int(t.get("strong_area", 0)) > 0 or float(t.get("strong_chop", 0.0)) > 0.0


## Whether item record `t` (the item held, not Tools.of: a knife is no tool of the world)
## shears a tame animal's wool (ActionsTame): shears or a knife.
static func shears(t: Dictionary) -> bool:
	return t.get("tool", "") in ["shears", "knife"]


## How many pieces of its wool an animal of species `spec` gives sheared with item record `t`: all of its `wool_most`
## with shears, half of them with a knife.
static func wool_off(t: Dictionary, spec: Dictionary) -> int:
	return spec.wool_most if t.get("tool", "") == "shears" else maxi(1, spec.wool_most / 2)


## Whether item record `t` shoots or is thrown (it has a `range`): a spear, a sling, a bow.
static func shoots(t: Dictionary) -> bool:
	return t.get("range", 0) > 0


## Whether item record `t` is thrown for fun (its `shot.bursts`: a snowball): it breaks up where it hits and hurts no one.
static func bursts(t: Dictionary) -> bool:
	return t.get("shot", {}).get("bursts", "") != ""


## The items weapon record `t` can shoot: its `ammo` and what stands for it (`stands_for`: a fire arrow for an arrow), or
## the weapon itself when it is thrown.
static func shots_of(t: Dictionary) -> Array:
	if t.get("ammo", "") == "":
		return [t.id]
	var out: Array = [t.ammo]
	for id: String in Items.IDS:
		if Items.get_item(id).get("stands_for", "") == t.ammo:
			out.append(id)
	return out


## What weapon record `t` shoots out of a bag, `count` telling how many of an item it holds (a Callable): what the other
## hand holds (`other`) when the weapon can shoot it and there is any, else its own `ammo` (a weapon thrown: itself).
static func shot_of(t: Dictionary, count: Callable, other := "") -> String:
	if other != "" and other in shots_of(t) and count.call(other) > 0:
		return other
	return t.id if t.get("ammo", "") == "" else t.ammo


## A shot the bag holds (`count`) that weapon record `t` takes only out of the other hand (shot_of), "" for none.
static func other_shot(t: Dictionary, count: Callable) -> String:
	for id: String in shots_of(t).slice(1):
		if count.call(id) > 0:
			return id
	return ""


## Whether item `id` is what the weapon `weapon_id` shoots, held in the other hand for it (shot_of): an arrow by a bow.
static func loads(id: String, weapon_id: String) -> bool:
	var t := weapon(weapon_id)
	return id != "" and t.get("ammo", "") != "" and id in shots_of(t)


## Seconds weapon record `t` takes to draw to its whole power (its `draw`).
static func draw_time(t: Dictionary) -> float:
	return maxf(0.1, float(t.get("draw", 1.0)))


## Whether tool `t` knocks the ripe berries off a bush onto the ground: a sword or a scythe.
static func can_knock(t: Dictionary) -> bool:
	return t.tool in ["sword", "scythe"]


## Whether tool `t` tills the ground into a bed (Mat.BED): a hoe.
static func can_till(t: Dictionary) -> bool:
	return t.get("tool", "") == "hoe"


## Whether tool `t` waters a bed: a watering can with water in it (its uses are its
## `durability`; an empty can is no tool, it fills at water by `fills_to`).
static func can_water(t: Dictionary) -> bool:
	return t.get("tool", "") == "can"


## Whether tool `t` reaps ripe crop `crop` (Plants of kind crop): bare hands and a sickle
## any, a scythe what it cuts (the crop's `mown`: grain, flax).
static func can_reap(t: Dictionary, crop: Dictionary) -> bool:
	match t.get("tool", ""):
		"hand", "sickle":
			return true
		"scythe":
			return crop.get("mown", false)
	return false


## Whether `t` gathers seeds, twigs and berries off trees and bushes into the bag: bare hands.
static func can_gather(t: Dictionary) -> bool:
	return t.tool == "hand"


## Why tool `t` cannot dig material `m`, for a message; "" when it can.
static func why_not(t: Dictionary, m: int) -> String:
	return "" if can_dig(t, m) else lacking(t, Mat.RECORDS[m])


## Why tool `t` does not take what record `rec` is of (a material's, a deposit's: its `title`, `dig`, `hardness`), for a
## message: what the weakest tool of the class does not take either names the one that does.
static func lacking(t: Dictionary, rec: Dictionary) -> String:
	var least := least_of(rec.dig, int(rec.hardness))
	if least != "" and least != least_of(rec.dig, 0):
		return Lang.line("[needs_this_or_better]", [rec.title, Items.title(least)])
	match rec.dig:
		"pickaxe":
			return "[needs_a_sturdier_pickaxe]" if t.tool == "pickaxe" else Lang.line("[needs_a_pickaxe]", [rec.title])
		"axe":
			return Lang.line("[needs_an_axe]", [rec.title])
		"shovel":
			return Lang.line("[dug_by_hand_with_a]", [rec.title])
	return ""


## The simplest tool of class `kind` with a power of `power` at least (Items.with_tool), "" for none.
static func least_of(kind: String, power: int) -> String:
	return Items.with_tool(kind, power)


## Seconds a swing of tool `t` at a cell of material `m` takes: its `swing`, longer by
## the share of the cell's toughness its power lacks (`toughness` / `power`, never
## shorter: a tool stronger than the cell swings at its own pace), and hands are slow in
## the ground (not when they cut grass). The one formula of digging and chopping cells
## (docs/balance/GAME_BALANCE_DESIGN.md): the tool decides how much work a swing does,
## the skill (SkillSet.pace) how fast the hand swings.
static func swing_time(t: Dictionary, m: int) -> float:
	var slow: bool = t.tool == "hand" and Mat.RECORDS[m].dig == "shovel"
	return t.swing * (t.slow if slow else 1.0) * maxf(1.0, toughness(m) / float(maxi(1, t.power)))


## The work a cell of material `m` takes to break: its `toughness`, or its `hardness`
## when none is written.
static func toughness(m: int) -> float:
	var rec: Dictionary = Mat.RECORDS[m]
	return rec.toughness if rec.toughness > 0.0 else float(rec.hardness)


## How many blows of `power` break something of `toughness` (a tree's `hits`, an
## animal's `health`): at least one.
static func hits_to(toughness: float, power: int) -> int:
	return maxi(1, ceili(toughness / float(maxi(1, power)) - 0.0001))


## The work (a Skills role) a tool of each class is used for: the skill that paces its
## swings, spares its wear and shows it in the window. One map for the rules and the
## interface, so what the skill does and what the player is told agree.
const ROLE_OF := {
	"hand": "", "axe": "chop", "pickaxe": "dig", "shovel": "dig", "scythe": "gather", "knife": "hunt",
	"needle": "craft", "shield": "hunt", "sword": "hunt", "spear": "hunt", "bow": "hunt", "sling": "hunt", "rod": "fish", "leister": "fish", "cast_net": "fish",
	"ice": "fish", "hoe": "farm", "sickle": "farm", "can": "farm", "pan": "dig",
}


## The work (a Skills role) item `id` is a tool of ("" for none, or for bare hands).
static func role_of(id: String) -> String:
	if id == "":
		return ""
	return ROLE_OF.get(Items.get_item(id).get("tool", "none"), "")


## The column step (x, z) for a direction the body faces, snapped to 8 ways.
static func step_of(dir: Vector2) -> Vector2i:
	if dir.length() < 0.01:
		return Vector2i(0, 1)
	var a := snappedf(dir.angle(), PI / 4.0)
	return Vector2i(roundi(cos(a)), roundi(sin(a)))


## How many rings of columns round the body the action button works on (see ring).
const RINGS := 2


## Cells the action button digs, in order, for a body with its feet in `feet` facing
## `step`: the ring of columns next to the body first, then the one beyond it (see
## ring), each from the top down like a wall cut back: at the head's level (the body is
## two cells tall), then the waist, then the ground; last the cell over the head. The
## one under the feet is not here: WorldActions.front_order adds it once all around is
## dug, and the body drops into the pit and starts again.
static func front_cells(feet: Vector3i, step: Vector2i) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for r in range(1, RINGS + 1):
		var cols := ring(step, r)
		for dy in [1, 0, -1]:
			var at := feet + Vector3i(0, dy, 0)
			for o in cols:
				out.append(at + o)
	out.append(feet + Vector3i(0, 2, 0))
	return out


## Cells a block goes in, in order (see front_cells): the near ring, then the one beyond,
## each from the bottom up (the holes first, then the waist, then the head's level).
static func place_cells(feet: Vector3i, step: Vector2i) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for r in range(1, RINGS + 1):
		for dy in [-1, 0, 1]:
			for o in ring(step, r):
				out.append(feet + o + Vector3i(0, dy, 0))
	return out


## The columns `r` steps round a body facing `step` (the square ring), as offsets from
## its feet, in the order the action button takes them: the one it faces, then the ones
## left and right of it, then those further left and right, and so on round to the one
## behind, the left before the right at each turn.
static func ring(step: Vector2i, r: int) -> Array[Vector3i]:
	var key := Vector3i(step.x, step.y, r)
	if not _rings.has(key):
		_rings[key] = _make_ring(step, r)
	return _rings[key]


static var _rings := {}


static func _make_ring(step: Vector2i, r: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if maxi(absi(dx), absi(dz)) == r:
				out.append(Vector3i(dx, 0, dz))
	out.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
		var ta := _turn(step, a)
		var tb := _turn(step, b)
		if not is_equal_approx(absf(ta), absf(tb)):
			return absf(ta) < absf(tb)
		return ta > tb)
	return out


## The angle from the way `step` faces to column offset `o`, signed by the side.
static func _turn(step: Vector2i, o: Vector3i) -> float:
	return atan2(float(step.x * o.z - step.y * o.x), float(step.x * o.x + step.y * o.z))


## Offsets from the column in front to the ones left and right of it (see sweep).
static func _sides(step: Vector2i) -> Array[Vector3i]:
	if step.x == 0 or step.y == 0:
		return [Vector3i(-step.y, 0, step.x), Vector3i(step.y, 0, -step.x)]
	return [Vector3i(0, 0, -step.y), Vector3i(-step.x, 0, 0)]


## Cells a scythe sweeps when it swings at `cell` facing `step`: that cell and the ones
## left and right of it, in an arc in front of the body.
static func sweep(cell: Vector3i, step: Vector2i) -> Array[Vector3i]:
	var sides := _sides(step)
	return [cell, cell + sides[0], cell + sides[1]]


## Columns round a body facing `step` (offsets from its feet) where it can reach a tree
## or a bush with the action button, in the order of front_cells: the near ring, then
## the one beyond, each from the one it faces round to the one behind.
static func sector(step: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in range(1, RINGS + 1):
		for o in ring(step, r):
			out.append(Vector2i(o.x, o.z))
	return out


## Cells a swing at `hit` works on, in order, when the face `normal` was tapped: the
## cell itself, then its neighbours across that face (up and down first, so a wall
## opens into a passage two cells tall), then the ones at their corners.
static func area_cells(hit: Vector3i, normal: Vector3i) -> Array[Vector3i]:
	var axes := _axes(normal)
	var u := axes[0]
	var v := axes[1]
	return [hit, hit + u, hit - u, hit + v, hit - v, hit + u + v, hit + u - v, hit - u + v, hit - u - v]


## Cells of a square brush `n` cells across, lying across face `normal`, around `center`
## (the centre cell first, then outwards, so each cell placed props up the next).
static func brush_cells(center: Vector3i, normal: Vector3i, n: int) -> Array[Vector3i]:
	var axes := _axes(normal)
	var lo := -((n - 1) / 2)
	var out: Array[Vector3i] = []
	for i in range(lo, lo + n):
		for j in range(lo, lo + n):
			out.append(center + axes[0] * i + axes[1] * j)
	out.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
		return (a - center).length_squared() < (b - center).length_squared())
	return out


## The two directions lying across a face with `normal`, up first when it is one of them.
static func _axes(normal: Vector3i) -> Array[Vector3i]:
	var axes: Array[Vector3i] = []
	for d in [Vector3i.UP, Vector3i.RIGHT, Vector3i.BACK]:
		if _across(d, normal):
			axes.append(d)
	return axes


## Cells of `brush` (one of BRUSHES) placed around `center` on face `normal`, in the
## order of brush_cells.
static func brush_shape(center: Vector3i, normal: Vector3i, brush: Dictionary) -> Array[Vector3i]:
	if brush.get("tall", false):
		return [center, center + Vector3i.UP]
	return brush_cells(center, normal, brush.size)


## Whether direction `d` lies across a face with `normal` (is at right angles to it).
static func _across(d: Vector3i, normal: Vector3i) -> bool:
	return d.x * normal.x + d.y * normal.y + d.z * normal.z == 0
