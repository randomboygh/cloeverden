extends RefCounted
## The body, part 1 (see body.gd): the limits, the state kept, the cells under and round the
## feet (their tops, slopes, footprints), water and bog, ice, a knock and people giving way.


const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")
const Growth := preload("res://src/shared/world/growth.gd")
const Whirls := preload("res://src/shared/game/nature/whirls.gd")
const WhaleBody := preload("res://src/shared/game/nature/whale_body.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Grass := preload("res://src/shared/world/grass.gd")
const Plants := preload("res://src/shared/content/plants.gd")
const Drifts := preload("res://src/shared/world/drifts.gd")

const CELL := WorldData.CELL
## Body and motion in cells: a little narrower than a cell, a little under two tall.
## The sprite is a cell wide, so the body is nearly that, and as deep as it is wide: the
## camera turns, and whichever way it looks the sprite keeps out of the walls beside it.
## A gap of one cell still lets it through (ASSIST lines it up with it).
const HALF_WIDTH := 0.47
const HALF_DEPTH := 0.47
const HEIGHT := 1.8
## The half-size of the feet on a slope, in cells: a body stands on a slope (a ramp of a
## roof, a hill's curved top) at its height under the feet, not at its highest point under
## the whole body, which held it up to HALF_DEPTH over a roof's ramp (the user's report,
## 2026-11-29: standing on a roof the player hangs above it). Steps and things keep the
## whole footprint; a cube beside the feet on a slope is eased (_soft).
const FEET := 0.05
## Whether the feet looked at stand on a slope (_on_slope): then ground under the body
## but off the feet (a cube, the next ramp) counts as lower by how far it is from them (a
## slope of one, as a ramp's), so the body goes from a ramp onto the cube at its top (a
## roof's ridge, a hill's flat top) and off it smoothly, not by a step of up to HALF_DEPTH.
var _soft := false
## Whether that slope is a shore's going on down a level under the water (WorldData._update_deep: two levels over
## one cell, its low corners at -1): the ground off the feet counts lower by three times the distance there
## (STEEP_EASE, the steepest such a ramp gets in its middle), else the cube at the top of such a ramp stood over the
## feet on it and a body walking out of the water, or along the water's edge, stuck there (the user's report,
## 2026-12-15).
var _steep := false
const STEEP_EASE := 3.0
const SPEED := 8.0
const GRAVITY := 44.0
## A jump rises about 1.45 cells: onto a block of one cell, not of two.
const JUMP_SPEED := 11.3
const MAX_FALL := 30.0
## The longest step a body moves in at once, in seconds, and the most steps a call of
## `step` is cut into: falling at MAX_FALL a step goes down less than the body is tall,
## so it never passes through a floor.
const STEP_MOST := 0.05
const STEPS_MOST := 20
## Cells below the feet a falling body counts as on the ground already (see step).
const LAND_EPS := 0.002
## How far under the feet `standing` looks for ground, in cells.
const STAND_PROBE := 0.1
## Walking into a wall with the middle of the body this close to the middle of a gap of
## one cell beside it slides the body sideways into line with the gap.
const ASSIST := 0.35
## Walking on a slant with the way across at least this share of the way ahead, a body stopped ahead is not lined
## up back against the way across (_line_up): it slides round a block's corner, not stands still at it.
const CROSS_KEEP := 0.25
## Walking keeps the feet on the ground up and down slopes by up to this much per step;
## a sheer step of a whole cell is not walked up or down.
const STEP_UP := 0.5
const STEP_DOWN := 0.6
## The steepest rise over run that is a slope walked along (a taller step is a step).
const SLOPE_MOST := 1.5
## On a ladder (WorldData.ladders) a body climbs this fast, in cells a second, and holds
## on this far over the top of its highest segment, in cells: over the floor a hatch's
## hole cuts or by the top of a wall, where a step (STEP_UP) takes it off.
const CLIMB_SPEED := 4.0
## Down a rope (WorldData.slides) it slides this many times as fast.
const SLIDE := 3.0
const CLIMB_OVER := 0.6
## On the ground over a ladder's top by less than this (cells) the body may go down it: the floor a hatch's hole cuts
## is a cell thick.
const FLOOR_OVER := 1.1
## A push across a ladder up to this many times the push along it (about 50 degrees off it) still climbs.
const CLIMB_SLANT := 1.2
## A jump off a ladder lets go of ladders for this long, in seconds.
const LET_GO := 0.4
## A swimmer floats with the feet this deep under the surface, so water up to one
## cell deep is waded and deeper water is swum.
const SWIM_DEPTH := 0.9
## A diver (`dives`) goes down and comes up this fast, in cells a second, keeps this far over the bed, and is under the
## water with the feet deeper than UNDER: a river's channel, a cell and a half, is just enough lying flat in it.
const DIVE_SPEED := 2.6
const HOVER := 0.2
const UNDER := 1.25
## On a slope going down into deep water the body swims from where the water stands this
## high on it (to the chin of the figure), its feet still along the slope.
const STAND_DEPTH := 0.7
## Standing in water shallower than this (on a shore's slope: over a level bed it is half a
## cell deep at least) the body goes as on dry land (_ankle_deep).
const ANKLES := 0.49
## Speed in water up to the knees and deeper, while swimming and wading a bog,
## against walking.
const WADE := 0.65
const SWIM := 0.45
## A plant that stops a body (Grass.solid_plant: a cactus) stands as a post this many
## cells round its root and this many levels over its ground: not jumped over.
const SOLID_HALF := 0.2
const SOLID_HIGH := 2
## How many columns round the body's own its posts are looked for in (a step goes less
## than a cell, a push back too), and after how many steps they are looked for again
## where it stands.
const POST_REACH := 2
const POSTS_FRESH := 30
const MIRE := 0.5
## How much higher than others one in a swimming vest floats, in cells (floats_up).
const BUOYED := 0.45
## Water slows a fall to this many cells a second and lifts a sunk swimmer this fast.
const SINK_SPEED := 5.0
const FLOAT_SPEED := 4.0
## On ice the body picks up and loses speed this slowly (cells a second, per second),
## so it glides on after the stick is let go.
const ICE_GRIP := 14.0
## On skates (skate > 0) a push of the stick picks speed up SKATE_PUSH times as fast as
## ICE_GRIP, and let go the body coasts, losing it SKATE_COAST times as fast.
const SKATE_PUSH := 1.5
const SKATE_COAST := 0.35
## Faster than SKATE_CARVE_FROM (cells a second) a push on skates does not swing the glide round
## at once: it carves an arc, turning no faster than SKATE_CARVE (cells a second per second
## sideways, so the faster the wider the arc), and a push back against the glide brakes it.
const SKATE_CARVE_FROM := 4.0
const SKATE_CARVE := 30.0
## Snow lying (Clock.snow) slows walking from SNOW_DEEP.x, by up to SNOW_SLOW at
## SNOW_DEEP.y; a fresh trail takes TRAIL_EASE of that off. Trails last TRAIL_DAYS, and
## falling snow fills them faster.
const SNOW_DEEP := Vector2(0.5, 1.0)
const SNOW_SLOW := 0.2
const TRAIL_EASE := 0.75
const TRAIL_DAYS := 0.5
## Wind (Clock.storm_wind) is felt from WIND_FELT and is full at WIND_FULL; a full head
## wind takes HEAD_WIND off the pace and a full tail wind adds TAIL_WIND.
const WIND_FELT := 0.8
const WIND_FULL := 2.5
const HEAD_WIND := 0.25
const TAIL_WIND := 0.1
## Falling snow slows by up to SNOWFALL_SLOW, and a full blizzard or sand storm (wind
## and snow or sand together) by HIDDEN_WAY more: the way ahead is hard to see.
const SNOWFALL_SLOW := 0.05
const HIDDEN_WAY := 0.15
## The weather never takes the pace below this share.
const WEATHER_FLOOR := 0.5
## A full wind carries a body in the air this many cells a second along it (a jump in
## a blizzard lands about a cell downwind).
const AIR_DRIFT := 2.5
## How often the whirls of wind round the body are looked for (seconds), and how near they must be able to come (world
## units): what they do is Whirls.push.
const WHIRLS_EVERY := 0.5
const WHIRLS_REACH := 4.0
## Afloat on a vessel (see `vessel`) the feet are this far under the water surface (the
## deck), and a hull no item measures (see `hull`) reaches this far round the middle
## (cells): all of it on water. The hull is looked at in points at most HULL_STEP apart.
const DECK := 0.0
## How far under the water and over it (world units) a hull meets a whale, how far off its side it stays (the gunwale, the oars, the head of
## a swimmer do not lie over the whale), and how fast (cells a second) one that comes up against a body puts
## it aside: faster than it swims.
const HULL_DEEP := 1.2
const HULL_HIGH := 1.2
const WHALE_GAP := 0.6
const WHALE_PUSH := 16.0
const HULL := 0.45
const HULL_STEP := 0.5
## How far (cells) a hull turning beside the bank may push off it, nearest first (_pivot).
const PIVOT_PUSH := [0.04, 0.08, 0.16, 0.24]
## A vessel under way (see _sail): it takes about SAIL_SPEED_UP seconds to reach its pace
## rowed, coasts on when the rowing stops, losing SAIL_DRAG of its pace a second, turns
## at most SAIL_TURN radians a second towards the way pushed (rowing on only as far as
## it points that way), and its keel kills the slide sideways at SAIL_KEEL of its pace a
## second, so it carves its turns.
const SAIL_SPEED_UP := 1.5
const SAIL_DRAG := 0.45
const SAIL_TURN := 1.6
const SAIL_KEEL := 3.0
## A full wind (see WIND_FELT) pushes a vessel along it this many cells a second times its
## `windage` (a raft high and flat, a boat less), a third of it a breeze under that.
const SAIL_WIND := 1.6
const SAIL_BREEZE := 0.33
## A hull that runs into the bank or a rock faster than this (cells a second) bumps: it
## bounces back by SAIL_BOUNCE of its speed, and `bump` tells how hard.
const SAIL_BUMP := 1.5
const SAIL_BOUNCE := 0.3
## A shove (see knock) dies away this fast, in cells a second per second.
const SHOVE_DRAG := 30.0
## People do not walk through each other (see parting): each keeps this far round the
## middle of the feet, in cells (a little under HALF_WIDTH, so the sprites may touch).
## A body in someone gives way by PART_RATE of the overlap a second, at most PART_MOST
## cells a second (over SPEED: one walking into another standing is held off; the other's
## game sees them overlap by SPEED / PART_RATE and steps aside, so walking on shoves the
## one in the way about half as fast as walking, and only one pushing back holds a way).
const PERSON_RADIUS := 0.4
const PART_RATE := 20.0
const PART_MOST := 10.0

var world
## The weather the body walks in (Clock), null for none.
var clock
## The whirls of wind that may come near (Whirls.candidates), and the seconds till they are looked for again.
var _whirls := []
var _whirls_left := 0.0
## The whales about, which it does not go through in the water (courses with their `age`, WhaleBody.off): the server's own list, or the client's.
var whales: Array = []
## How big the snowdrifts are (Drifts.size_for the clock's snow), set each step: the
## body stands and walks on them (_drift), none without a clock.
var drift_size := 0.0
## Movement wish: x = east, y = south, length up to 1.
var move_input := Vector2.ZERO
## Playtest multiplier of the walking speed (Settings.PLAYER_SPEEDS).
var speed_scale := 1.0
## What the load and tiredness leave of the pace (see Character).
var load_scale := 1.0
## On a cart (Riding): no jump, no way into water deeper than FORD cells nor off a ledge higher than LEDGE.
var wheels := false
const FORD := 0.75
const LEDGE := 1.05
## How much higher than others the body floats, in cells: BUOYED in a swimming vest (Items `buoys`), set by its owner
## (Character.fit_worn).
var floats_up := 0.0
## What the skill of swimming multiplies the pace in water by (see Character).
var swim_scale := 1.0
## What the weather leaves of the pace (see weather_pace), set each step.
var weather_scale := 1.0
## The share of the slowing of deep snow what is on the feet takes off (Items `snow_walk`:
## snowshoes), set by its owner (Character.fit_worn).
var snow_grip := 0.0
## The share of the slowing of shallow water and of a bog what is on the feet takes off (Items `wade_walk`: rubber
## boots), set so too.
var wade_grip := 0.0
## Skates on the feet (Items `skate`, set by Character.fit_worn): how many times faster the
## body goes on ice, 0 without them; and what is left of the pace on the ground with them
## on (`skate_land`: walking on blades).
var skate := 0.0
var skate_land := 1.0
## Playtest switch: a press of jump in the air jumps again, to climb out of a deep
## pit by pressing it over and over.
var air_jumps := false
## Playtest switch (Cheats «noclip»): on foot the body walks through everything, on the highest ground or water
## under its head (Body._ghost), never falling, swimming nor climbing.
var noclip := false
## Riding a vessel (Character.riding): the share of the walking pace it goes at on
## water, 0 on foot. Afloat the body keeps to the water's surface and to water (see _sail).
var vessel := 0.0
## Whether the last step kept the body afloat on its vessel.
var afloat := false
## Afloat: the way its vessel points, radians (0 south, as Vessels' `turn`); set by
## whoever seats the body, turned by the stick (see _sail).
var heading := 0.0
## Afloat: how much the wind takes the vessel (its item's `windage`), set by its owner.
var windage := 0.0
## Afloat: the hull that must lie on water, in cells: half its width, half its length
## (along `heading`, round the feet) and how much of the front of that length narrows to
## the bow's point (its item's `hull`, Character.hull; HULL round for none), set by its
## owner.
var hull := Vector3(HULL, HULL, 0.0)
## Afloat: how fast the hull hit the bank or a rock in the last step (cells a second),
## 0 for none; whoever reads it (the sound of steps) clears it.
var bump := 0.0
## Climbing a ladder: how fast up (1) or down (-1) the owner wants the body to go; NAN
## for the stick's way (toward the ladder up, away from it down). The server sets it
## from where the client says the body went (Player).
var climb := NAN
## Whether the last step had the body on a ladder.
var climbing := false
## Seconds left the body lets go of ladders after a jump off one.
var _let_go := 0.0
## The column of the ladder the body last climbed up, until it climbs down or its middle leaves the column (NO_COLUMN):
## at the top the stick away from the ladder then takes it off onto the floor there, not back down.
var _risen := NO_COLUMN
const NO_COLUMN := Vector2i(1 << 30, 0)
## Whether the last step started a jump.
var jumped := false
## Whether jump was held in the last step: an air jump needs a fresh press.
var _jump_was := false
var velocity_y := 0.0
var on_ground := false
var swimming := false
## Whether the body wants to be under the water (docs/systems/character/body.md «Diving»): set by its owner, the client by
## the swimmer's buttons (Controls.dive), the server from where the client says the body is (Player._take_claim). Let go by the
## body itself where the water got too shallow.
var dives := false
## How fast a diver goes down, a share of DIVE_SPEED: 1 to the bed, 0 hanging where it is; set by its owner too.
var sinks := 1.0
## How murky the water the body is in is (WorldData.murk): 0 clear or out of water,
## 1 a swamp's, 2 a bog's, which is waded slower (see MIRE).
var murk := 0
var in_bog := false
## How deep the feet are under the water surface, 0 out of water.
var water_depth := 0.0
## Height of that surface in cells, -INF out of water.
var water_level := -INF
## The velocity on the ground plane in cells a second (x east, y south); on ice it
## lags behind the wish.
var glide := Vector2.ZERO
## The current of the river the body is in (Currents), in cells a second (x east, y
## south), set by its owner: it carries a body afloat, and one in the water by the
## share of SWIM_DEPTH it is under.
var flow := Vector2.ZERO
## A shove the body got (see knock), in cells a second (x east, y south): it carries
## the body whatever the stick says and dies away by SHOVE_DRAG.
var shove := Vector2.ZERO
## How far something the body ran into (an animal, see Wildlife.pushes) pushes it
## back in the next step, in cells (x east, y south); used up by the step.
var nudge := Vector2.ZERO
## Where (world units) the last step tried to move the body and something was in
## the way, Vector3.INF if nothing was: what it pushed against (a fire burns).
var bumped := Vector3.INF
## Height the body pushed against while in water can pull itself up by this step.
var _pull_up := 0.0
## The column the feet were last in: walking off it leaves a trail in the snow.
var _col := Vector2i(1 << 30, 0)
## The root (world point) of the plant that stops a body (solid_near) the body stood in
## as this step began (it grew there, or the body came down on it): it does not hold the
## body, which walks out of it; INF for none.
var _in_plant := Vector3.INF
## Where the step being taken began (cells), INF out of a step.
var _from := Vector3.INF
## The trunks round the cell `_trunks_at` that a body in it, or a step from it, may meet (_find_trunks): found again
## once the body is in another cell, or TRUNKS_FRESH steps after (a tree felled, grown or dug out beside it is seen
## then). Each as trunk_of gives it.
var _trunks_found: Array = []
var _trunks_at := Vector3i(1 << 30, 0, 0)
var _trunks_age := 0
## Those of them the step being taken may meet, within TRUNK_STEP of where it began, while it is taken.
var _trunks: Array = []
var _trunks_step := false
## The pieces lying in the woods round the cell _pieces_at, found _pieces_age steps ago (_pieces_round).
var _pieces_found: Array = []
var _pieces_at := Vector3i(1 << 30, 0, 0)
var _pieces_age := 0
## The posts of the plants that stop a body near it (_find_posts), in cells, their ids,
## the cell they were found round and the steps since.
var _posts: Array[AABB] = []
var _post_ids: Array[String] = []
var _posts_at := Vector3i(1 << 30, 0, 0)
var _posts_age := 0


## How far a body at `at` (world units) gives way in `delta` seconds to the people
## `near` ([place (world units), number]…) it stands in, in cells (x east, y south; for
## nudge): out of each by PART_RATE of the overlap a second, all of it at most
## PART_MOST a second. Each player's own game moves only its own body, so two in one
## place both step out; at the very same place the other's number picks the way, and the
## other's game, with this one's number, steps the other way.
static func parting(at: Vector3, near: Array, delta: float) -> Vector2:
	var out := Vector2.ZERO
	var reach := 2.0 * PERSON_RADIUS
	for n: Array in near:
		var o: Vector3 = n[0] / CELL
		var p := at / CELL
		if absf(o.y - p.y) >= HEIGHT * 0.9:
			continue
		var off := Vector2(p.x - o.x, p.z - o.z)
		var d := off.length()
		if d >= reach:
			continue
		var dir := off / d if d > 0.001 else Vector2.RIGHT.rotated(float(n[1]) * 2.39996)
		out += dir * (reach - d)
	if out == Vector2.ZERO:
		return out
	return (out * minf(1.0, PART_RATE * delta)).limit_length(PART_MOST * delta)


## Shoves the body along `dir` (x east, y south) at `speed` cells a second, with a
## little hop off the ground (a burn throws it back).
func knock(dir: Vector2, speed: float, hop: float) -> void:
	shove = dir.normalized() * speed
	if on_ground and velocity_y <= 0.0:
		velocity_y = hop


## True when the body at `p` (in cells) stands on frozen water.
func on_ice(p: Vector3) -> bool:
	if not on_ground or not world.frozen_at(floori(p.x), floori(p.z)):
		return false
	# Ice lies at the water's surface, inside its cell.
	return world.get_cell(floori(p.x), floori(p.y - 0.01), floori(p.z)) == Mat.WATER


## The level of the cell the feet at `at` (world units) are in.
static func level_at(at: Vector3) -> int:
	return floori(at.y / CELL + 0.01)


## True if the body standing at `at` (world units) would overlap the cell.
static func overlaps(at: Vector3, cell: Vector3i) -> bool:
	var p := at / CELL
	return cell.x == clampi(cell.x, floori(p.x - HALF_WIDTH), floori(p.x + HALF_WIDTH)) \
		and cell.z == clampi(cell.z, floori(p.z - HALF_DEPTH), floori(p.z + HALF_DEPTH)) \
		and cell.y == clampi(cell.y, floori(p.y + 0.001), floori(p.y + HEIGHT))


## The pace with the feet `depth` cells under the water surface, of a bog if `mire`.
## The snowdrift under the middle of a body at `p` (cells): Vector2(level of its foot, level
## of its top), Vector2.INF where none is (Drifts.top_at).
func _drift(p: Vector3) -> Vector2:
	if drift_size <= 0.0:
		return Vector2.INF
	return Drifts.top_at(world, p.x, p.z, drift_size)


func _pace(depth: float, mire := false) -> float:
	var k := SWIM * swim_scale if swimming else lerpf(MIRE if mire and depth > 0.0 else (WADE if depth > 0.3 else 1.0), 1.0, wade_grip)
	return SPEED * speed_scale * load_scale * weather_scale * k


## True when the water the body at `p` (in cells) stands in is a bog's.
func _bog(p: Vector3) -> bool:
	var c := _water_cell(p)
	return world.is_bog(c.x, c.y, c.z)


## How deep the feet of a body at `at` (world units) are under the water, 0 out of it:
## what `water_depth` is after a step there (ActionsBoat._feel_flow asks this where the
## server's body stands between the moves its client tells).
func depth_at(at: Vector3) -> float:
	var p := at / CELL
	var surface := _water_surface(p)
	return maxf(0.0, surface - p.y) if surface > -INF else 0.0


## Height of the water surface in the column under the middle of the body when the
## feet are in water there (_water_cell), -INF otherwise. The surface is where it is drawn:
## below the top of its cell under open air, at the top under a ceiling.
func _water_surface(p: Vector3) -> float:
	var c := _water_cell(p)
	return world.water_surface(c) if c.y >= 0 else -INF


## The top cell of the water the feet of the body at `p` (in cells) are in, its y -1 out of
## water. On a slope the feet are in the ground's own cell: they are in the water it is the
## bed of, or that lies on over a shore's slope (WorldData.water_over), where that stands
## over them. Taken for dry ground there, the body walked on down a sloping bed until the
## water closed over its head (the user's report, 2026-12-23).
func _water_cell(p: Vector3) -> Vector3i:
	var c := Vector3i(floori(p.x), floori(p.y + 0.001), floori(p.z))
	var m: int = world.get_cell(c.x, c.y, c.z)
	if m == Mat.WATER:
		while world.get_cell(c.x, c.y + 1, c.z) == Mat.WATER:
			c.y += 1
		return c
	if m != Mat.AIR:
		c = world.water_over(c.x, c.y, c.z)
		if c.y >= 0 and world.water_surface(c) > p.y + 0.001:
			return c
	c.y = -1
	return c


## Whether the body stands with only its ankles in the water, on a shore's slope: there it
## does not pull itself up onto the ground beside, nor does the current carry it.
func _ankle_deep() -> bool:
	return on_ground and water_depth < ANKLES


## How many cells of water are at and under the feet at `at` (world units): 0 out of
## water, at most `most`.
func water_under(at: Vector3, most := 2) -> int:
	var x := floori(at.x / CELL)
	var y := floori(at.y / CELL + 0.001)
	var z := floori(at.z / CELL)
	var n := 0
	while n < most and world.get_cell(x, y - n, z) == Mat.WATER:
		n += 1
	# On a slope under the water the feet are in the ground's own cell (_water_cell).
	return n if n > 0 or _water_cell(at / CELL).y < 0 else 1


## How far from where a step began (cells) the trunks found then are the ones it may meet (_trunks_round): a step
## at running pace goes less than half of it (STEP_MOST); farther (a fall, a fast vessel) they are found round there.
const TRUNK_STEP := 1.0
## How many levels under the feet a pictured trunk's foot may be for its top to hold them (a stump's top drawn
## higher than its cell of log).
const TRUNK_UNDER := 2
## How many steps the trunks found round a cell are kept while the body stays in it (_find_trunks).
const TRUNKS_FRESH := 30
## How far (cells) a step coming down beside a trunk that narrows up may put the body out of its wider ring under
## (_off_cone): more than a fall's step slides it.
const CONE_PUSH := 0.25


## Whether the feet at `p` stand on a slope: the cell under their middle, at their height
## or the one below it (the top of a ramp), is a ramp or loose ground that slopes.
func _on_slope(p: Vector3) -> bool:
	_steep = false
	var x := floori(p.x)
	var z := floori(p.z)
	var y0 := floori(p.y - 0.001)
	var y1 := floori(p.y)
	for y in ([y0] if y0 == y1 else [y0, y1]):
		if not world.forms.is_empty():
			var form: int = world.form_at(x, y, z)
			if form != WorldData.FORM_CUBE:
				if WorldData.form_kind(form) in [WorldData.FORM_RAMP, WorldData.FORM_HIP]:
					return true
				continue
		var m: int = world.get_cell(x, y, z)
		if m != Mat.AIR and Mat.can_slope(m) and world.slope_mask(x, y, z) != WorldData.FULL:
			# A top going on down into the cell below, or that covered cell itself (it keeps the deep corners).
			_steep = world.shape_now(x, y - 1, z) & 15 != 0 or Mat.is_solid(world.get_cell(x, y + 1, z))
			return true
	return false


## How much lower the top of the ground in cell (x, z) counts for a body at `p` (see
## _soft): how far the cell is from the feet when they stand on a slope (three times that on a shore's steep one, _steep),
## 0 otherwise.
func _off_feet(x: int, z: int, p: Vector3) -> float:
	if not _soft:
		return 0.0
	var dx := maxf(0.0, maxf(x - (p.x + FEET), (p.x - FEET) - (x + 1)))
	var dz := maxf(0.0, maxf(z - (p.z + FEET), (p.z - FEET) - (z + 1)))
	return maxf(dx, dz) * (STEEP_EASE if _steep else 1.0)


## The part of the cell (x, z) under the feet of a body at `p` (FEET round its middle),
## in 0..1 cell coordinates; where the feet are off the cell, its edge or corner nearest
## them, so the slopes of the cells round meet the feet's as one surface.
static func _feet(x: int, z: int, p: Vector3) -> Rect2:
	var a := Vector2(clampf(p.x - FEET - x, 0.0, 1.0), clampf(p.z - FEET - z, 0.0, 1.0))
	var b := Vector2(clampf(p.x + FEET - x, 0.0, 1.0), clampf(p.z + FEET - z, 0.0, 1.0))
	return Rect2(a, b - a)


## The part of the cell (x, z) under the footprint of a body at `p`, in 0..1 cell
## coordinates: position = (min x, min z), end = (max x, max z).
static func _footprint(x: int, z: int, p: Vector3) -> Rect2:
	var a := Vector2(clampf(p.x - HALF_WIDTH - x, 0.0, 1.0), clampf(p.z - HALF_DEPTH - z, 0.0, 1.0))
	var b := Vector2(clampf(p.x + HALF_WIDTH - x, 0.0, 1.0), clampf(p.z + HALF_DEPTH - z, 0.0, 1.0))
	return Rect2(a, b - a)


## Top of a solid cell under the footprint at `p` above its level: 1 for a cube, the
## top of a thing standing in it (see WorldData.blockers), the
## highest point of the slope under the feet otherwise (below 0 where the slope goes
## on down into the cell below).
func _cell_top(x: int, y: int, z: int, p: Vector3) -> float:
	if not world.blockers.is_empty():
		var f := _footprint(x, z, p)
		var thing: float = world.blocker_part(x, y, z, f.position.x, f.end.x, f.position.y, f.end.y)
		if thing > 0.0:
			return thing
	if not world.forms.is_empty():
		var form: int = world.form_at(x, y, z)
		if form != WorldData.FORM_CUBE:
			if WorldData.form_kind(form) in [WorldData.FORM_RAMP, WorldData.FORM_HIP]:
				var r := _feet(x, z, p)
				return WorldData.form_top(form, r.position.x, r.end.x, r.position.y, r.end.y) - _off_feet(x, z, p)
			var g := _footprint(x, z, p)
			return WorldData.form_top(form, g.position.x, g.end.x, g.position.y, g.end.y)
	var m: int = world.get_cell(x, y, z)
	if m == Mat.WATER:
		return world.ice_top(x, y, z)
	if not Mat.can_slope(m):
		return 1.0 - _off_feet(x, z, p)
	var mask: int = world.slope_mask(x, y, z)
	if mask == WorldData.FULL:
		return 1.0 - _off_feet(x, z, p)
	# The curved patch of the top (WorldData.surface_patch).
	var patch: PackedFloat32Array = world.surface_patch(x, y, z)
	var g := _feet(x, z, p)
	var top := -INF
	for i in 3:
		for k in 3:
			var u := lerpf(g.position.x, g.end.x, i * 0.5)
			var v := lerpf(g.position.y, g.end.y, k * 0.5)
			top = maxf(top, WorldData.patch_height(patch, u, v))
	return top - _off_feet(x, z, p)
