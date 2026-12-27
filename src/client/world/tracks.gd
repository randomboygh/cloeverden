extends Node3D
## Footprints left behind by the player and the animals, kept in a map of the ground
## round the player (print_map in ground.gdshaderinc): a texel for each texel of the
## ground, naming the kind of print there, its level and when it was made. The ground's
## own shaders (world.gdshader; water.gdshader on ice) darken their colour under a
## print before the light and the fog fall on it, so a fog hides a print just as it
## hides the ground round it, and grass and flowers standing over it cover it. The
## shaders fade a print out with age. Prints stay longer in snow and on ice than on
## soil, but falling snow fills them in; a print in snow has a rim of snow pushed up
## round it, as a foot leaves in deep snow (b of its texels in the map, RIM_LIT and RIM_SHADE); they age on a clock of their own that runs
## faster the harder it snows (FILL); stone takes them only under a cave's roof, in the dust of its floor; planks,
## stone in the open and open water take none; on a floor under a built roof (a house's) they are dry and
## short (SHORT_LIFE). In the sand of a beach the surf runs up (WaterMesher.swash) each wave that runs
## over a print washes some of it away, until it is gone (WASH; print_washed in ground.gdshaderinc).
## Where someone jumped off or came down both feet leave a mark at once (`land`, LandingMark); what feet did is told by
## Footfalls, one for each who walks.
##
## Wood chips lie in the same map (`chips`): a few round a trunk at each blow of the axe on
## it, a patch round the stump when it falls, the grass gone under them (grass.gdshader
## `chipped`). They live on the game's own days (`days`, CHIP_STEPS a day in the map's
## byte, print_chip_now), darkening as they age, and are gone in CHIP_DAYS; kept in
## `_chips` apart from the map, so they are laid again when the player comes back to them.
##
## The trails a hunter reads lie there too (Trails, `trails`): their prints keep no clock (b KEPT), and nobody's feet
## wipe them out.
##
## The map repeats every MAP texels each way: the texel of world texel (x, z) is
## (x, z) modulo MAP. It covers REACH round the player; as the player moves on, the
## rows and columns left behind are cleared for the ground ahead.

const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Trample := preload("res://src/client/world/trample.gd")
const Trails := preload("res://src/client/world/trails.gd")
const LandingMark := preload("res://src/client/world/landing_mark.gd")
const WaterMesher := preload("res://src/client/world/water_mesher.gd")

## Someone strode at the world point `feet` toward `heading` (x east, y south), `scale`
## times a person's size, within REACH of the player: what stands in the way may answer
## (BushBrush shakes a bush walked through).
signal strode(feet: Vector3, heading: Vector2, scale: float)

## Prints farther than this from `focus` are not kept: nobody sees them.
const REACH := 24.0
## Texels per world unit (TEXELS in common.gdshaderinc).
const TEXELS := 16
## Texels of the map each way: twice REACH (PRINT_MAP in ground.gdshaderinc).
const MAP := 768
## A print's square in world units at scale 1: four texels.
const QUAD := 0.25
const PX := 1.0 / 16.0
const CELL := WorldData.CELL
## The kinds of print (the shader's PRINT_TINT holds their colours) and how long each
## lasts in seconds (PRINT_LIFE there, the same).
enum { NONE, SNOW, ICE, GRASS_DRY, GRASS_WET, SOIL_DRY, SOIL_WET, DUST }
const LIFE := [0.0, 120.0, 90.0, 20.0, 40.0, 45.0, 45.0, 60.0]
## The map is sent to the renderer at most this often, in seconds, for what nobody
## waits to see (the window moving on, old prints cleared).
const FLUSH := 0.2
## A new print is sent at once, the frame it is laid, unless the map went less than
## this long ago (seconds): about two frames, so a print never lags the foot that made
## it, while a herd stepping together still sends the map at most 20 times a second.
const SOON := 0.05
## The clock the prints are stamped with wraps here (a byte of the map).
const WRAP := 256.0
## Prints in snow and on ice age this much faster for each unit of falling snow
## (Clock.snowing): a blizzard fills them in about a sixth of their life.
const FILL := 5.0
## The b of a texel of a print's rim in snow: its lit lip and its shaded inner wall
## (PRINT_RIM in ground.gdshaderinc).
const RIM_LIT := 255
const RIM_SHADE := 128
## Wood chips: b of a bare texel of their patch, of the first of their CHIP_TONES (b is
## 16 x (1 + tone): chip_of in ground.gdshaderinc), how many there are; steps of their
## clock a game day and the days they lie (CHIP_LIFE in ground.gdshaderinc: the two
## multiplied).
const CHIP_BARE := 16
const CHIP_TONES := 4
const CHIP_STEPS := 96.0
const CHIP_DAYS := 2.0
## A trail's print (Trails): b of its texels, over the chips' (PRINT_KEPT in ground.gdshaderinc), and one more for each
## of the KEPT_PARTS a texel of it can be (Trails.FLOOR…). Their g is how plain it is.
const KEPT := 97
const KEPT_PARTS := 4
## A landing's mark (`land`): b of its texels that are not under a sole, one for each other part of LandingMark from WALL
## on (PRINT_LAND in ground.gdshaderinc); in snow its lip and line are a rim's (RIM_LIT, RIM_SHADE).
const LAND := 101
## How deep the snow lies where prints are left in it, not in the ground under it.
const SNOWY := 0.6
## Cells of the ground the generator left over the head that make a cave's roof
## (Places.ROOF): under fewer, a roof is built, a house's, and prints on its floor are
## dry (_dried) and short: b of their texels SHORT (PRINT_SHORT in ground.gdshaderinc,
## not a rim's nor a chip's), gone in SHORT_LIFE seconds whatever their kind (PRINT_SHORT_LIFE;
## the clock's byte counts whole seconds, so about two seconds seen).
const CAVE_ROOF := 2
const SHORT := 112
const SHORT_LIFE := 2.5
## Patches of chips kept at most; the oldest goes first.
const CHIPS_MOST := 48
## The lines of skates (skate): drawn every SCRATCH_STEP world units; a push's stride, how far out to its side a pushing
## blade's line ends, and how far to each side coasting blades run.
const SCRATCH_STEP := 0.12
const SKATE_STRIDE := 1.2
const SKATE_SPREAD := 0.35
const SKATE_GAP := 0.12
## A print in sand the surf runs up: b of its texels WASH and WASH_STEP more for each cell
## it lies up from the waterline (PRINT_WASH, PRINT_WASH_STEP in ground.gdshaderinc), so the
## shader can tell which waves ran over it; at most WASH_MOST (not a rim's: those are snow's).
const WASH := 160
const WASH_STEP := 10.0
const WASH_MOST := 254
## Columns of the beach whose surf's corners are kept (_beach) at most: the lot is dropped then.
const BEACH_MOST := 256

var world
## Where the player is, kept up to date by the game.
var focus := Vector3.ZERO
## Snow cover and wetness of the ground, kept up to date by the game.
var snow := 0.0
var wet := 0.0
## How hard snow falls or is blown over the ground now (Clock.snow_fills), kept up to date by the game.
var snowing := 0.0
var image: Image
var texture: ImageTexture
## Seconds since the start, not wrapped.
var elapsed := 0.0
## The clock of the prints in snow and on ice: seconds, faster while snow falls (FILL).
var snow_elapsed := 0.0
## The world texel at the north-west corner of the window the map covers now.
var _window := Vector2i.ZERO
var _dirty := false
## A print was laid since the map was last sent (it goes within SOON).
var _fresh := false
var _since := 0.0
## Seconds since the map was last sent.
var _sent := 0.0
## The prints not yet expired, oldest first: [when it expires (elapsed), its stamp
## (the byte of the clock), its texels (x, z in the map, packed)].
var _living: Array = []
## The same for the prints in snow and on ice, by `snow_elapsed`.
var _living_snow: Array = []
## The grass trodden down by the same strides (trample.gd).
var trample: Node
## The trails of the beasts near, as far back as the player's skill shows them (trails.gd).
var trails: Node
## The game's days (Clock.day + time_of_day), kept up to date by the game: the chips' clock.
var days := 0.0
## The patches of chips, oldest first: [the day they go, their stamp (the byte of their
## clock), their level byte (r), their texels (Vector3i: world texel x, z and b), the
## world texels' rectangle, whether they are in the map now].
var _chips: Array = []
## The columns at the sea's level that prints were left on: Vector2i -> how far up from the
## waterline the surf's sheet has its corners NW, NE, SE, SW (WaterMesher.swash), in cells;
## empty where the surf does not run.
var _beach := {}


func _ready() -> void:
	image = Image.create_empty(MAP, MAP, false, Image.FORMAT_RGB8)
	texture = ImageTexture.create_from_image(image)
	PixelTextures.set_global("print_map", texture)
	_window = _corner(focus)
	RenderingServer.global_shader_parameter_set("print_now", 0.0)
	RenderingServer.global_shader_parameter_set("print_snow_now", 0.0)
	RenderingServer.global_shader_parameter_set("print_chip_now", 0.0)
	trample = Trample.new()
	trample.start(focus)
	add_child(trample)
	trails = Trails.new()
	trails.tracks = self
	add_child(trails)


func _process(delta: float) -> void:
	elapsed += delta
	snow_elapsed += delta * (1.0 + FILL * snowing)
	RenderingServer.global_shader_parameter_set("print_now", fmod(elapsed, WRAP))
	RenderingServer.global_shader_parameter_set("print_snow_now", fmod(snow_elapsed, WRAP))
	RenderingServer.global_shader_parameter_set("print_chip_now", fmod(days * CHIP_STEPS, WRAP))
	_follow()
	trample.focus = focus
	_since += delta
	_sent += delta
	if _since >= FLUSH:
		_since = 0.0
		_expire()
	if _dirty and (_sent >= FLUSH or (_fresh and _sent >= SOON)):
		_dirty = false
		_fresh = false
		_sent = 0.0
		texture.update(image)


## The window's north-west world texel for a player at `at`.
static func _corner(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x * TEXELS), floori(at.z * TEXELS)) - Vector2i(MAP / 2, MAP / 2)


## Moves the window with the player, clearing the rows and columns it leaves behind:
## they come back as the ground on the other side.
func _follow() -> void:
	var now := _corner(focus)
	var d := now - _window
	if d == Vector2i.ZERO:
		return
	if absi(d.x) >= MAP or absi(d.y) >= MAP:
		image.fill(Color(0, 0, 0))
		for patch: Array in _chips:
			patch[5] = false
	else:
		if d.x != 0:
			_clear_band(mini(_window.x, now.x) + (MAP if d.x > 0 else 0), absi(d.x), true)
		if d.y != 0:
			_clear_band(mini(_window.y, now.y) + (MAP if d.y > 0 else 0), absi(d.y), false)
	_window = now
	_dirty = true
	_lay_chips()


## Clears `count` world columns (or rows) from world texel `start`, where the map
## repeats them.
func _clear_band(start: int, count: int, columns: bool) -> void:
	var from := posmod(start, MAP)
	var first := mini(count, MAP - from)
	for part: Vector2i in [Vector2i(from, first), Vector2i(0, count - first)]:
		if part.y <= 0:
			continue
		var rect := Rect2i(part.x, 0, part.y, MAP) if columns else Rect2i(0, part.x, MAP, part.y)
		image.fill_rect(rect, Color(0, 0, 0))


## Clears the prints whose time is over, where no later print has been laid on them:
## the clock the map keeps wraps, and an old print would come back.
func _expire() -> void:
	_expire_on(_living, elapsed)
	_expire_on(_living_snow, snow_elapsed)
	while not _chips.is_empty() and _chips[0][0] <= days:
		_clear_chips(_chips.pop_front())


func _expire_on(living: Array, now: float) -> void:
	while not living.is_empty() and living[0][0] <= now:
		var gone: Array = living.pop_front()
		var stamp: int = gone[1]
		for packed: int in gone[2]:
			var x := packed % MAP
			var z := packed / MAP
			var was := image.get_pixel(x, z)
			# Chips and a trail laid over the print since keep their texels.
			if roundi(was.g * 255.0) == stamp and not _stays(was):
				image.set_pixel(x, z, Color(0, 0, 0))
				_dirty = true


## Leaves a print of a foot at the world point `feet` (the middle of the body on the
## ground), stepping toward `heading` (x east, y south); `left` picks the foot and its
## side, `boot` the shape, `scale` the size against a person's print. One whose trail shows (`on_trail`) only treads
## the grass: its prints are the trail's (Trails).
func leave(feet: Vector3, heading: Vector2, left: bool, boot: bool, scale: float, on_trail := false) -> void:
	if absf(feet.x - focus.x) > REACH or absf(feet.z - focus.z) > REACH:
		return
	trample.tread(feet, heading, scale)
	strode.emit(feet, heading, scale)
	if on_trail:
		return
	var kind := _kind(feet)
	if kind == NONE:
		return
	var indoors := _indoors(feet)
	if indoors:
		kind = _dried(kind)
	if heading.length_squared() < 0.0001:
		heading = Vector2(0.0, 1.0)
	# Eight headings, so the print's texels stay on the pixel grid.
	var angle := roundf(atan2(heading.x, heading.y) / (PI / 4.0)) * (PI / 4.0)
	var dir := Vector2(sin(angle), cos(angle))
	var side := Vector2(dir.y, -dir.x) * (1.5 * PX * scale) * (-1.0 if left else 1.0)
	var p := PixelView.snap(feet + Vector3(side.x, 0.0, side.y))
	var snowy := kind == SNOW or kind == ICE
	var clock := snow_elapsed if snowy else elapsed
	var life: float = SHORT_LIFE if indoors else LIFE[kind]
	var stamp := int(fmod(clock, WRAP))
	var level := posmod(roundi(feet.y / CELL), 32)
	var wash := _wash(feet, p) if kind == SOIL_DRY or kind == SOIL_WET else 0
	var mark := Color8(kind << 5 | level, stamp, SHORT if indoors else wash)
	var texels := PackedInt32Array()
	var size := QUAD * scale
	var reach := ceili(size * TEXELS * 0.75)
	var centre := Vector2i(floori(p.x * TEXELS), floori(p.z * TEXELS))
	var c := cos(angle)
	var s := sin(angle)
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var t := centre + Vector2i(dx, dz)
			if t.x < _window.x or t.y < _window.y or t.x >= _window.x + MAP or t.y >= _window.y + MAP:
				continue
			# The texel's middle in the print's own square (the square turned back).
			var wx := (t.x + 0.5) / TEXELS - p.x
			var wz := (t.y + 0.5) / TEXELS - p.z
			var u := (wx * c - wz * s) / size + 0.5
			var v := (wx * s + wz * c) / size + 0.5
			if u < 0.0 or v < 0.0 or u >= 1.0 or v >= 1.0:
				continue
			if not _on(floori(u * 4.0), floori(v * 4.0), boot, left):
				continue
			var at := Vector2i(posmod(t.x, MAP), posmod(t.y, MAP))
			# A foot leaves the chips lying where they are, and a trail as it was.
			if _stays(image.get_pixelv(at)):
				continue
			image.set_pixelv(at, mark)
			texels.append(at.y * MAP + at.x)
	if texels.is_empty():
		return
	if kind == SNOW:
		_rim(texels, kind << 5 | level, stamp)
	(_living_snow if snowy else _living).append([clock + life, stamp, texels])
	_dirty = true
	_fresh = true


## The fog on the ground now (Sky): how thick it is, how far its banks have drifted, the side the light comes from.
func set_fog(thick: float, drift: Vector2, side: Vector2) -> void:
	if trample != null:
		trample.fog.fog = thick
		trample.fog.drift = drift
		trample.fog.side = side


## For the benchmark: someone runs through it round the player without end (FogWays.held).
func hold_fog(on: bool) -> void:
	trample.fog.held = on


## Someone's feet pushed the ground at the world point `feet` (the middle of the body), both at once: they came down there
## out of a jump or a fall of `fall` cells, or jump off (0). `way` (x east, y south) is where they are turned, `running`
## with one foot ahead, the `left` or the right. The grass is laid aside all round; the ground takes the mark of
## LandingMark, but of soles alone, flat, where nothing gives: on ice, in dust, on a house's floor, in the surf's sand.
func land(feet: Vector3, way: Vector2, fall: float, running: bool, left: bool) -> void:
	if absf(feet.x - focus.x) > REACH or absf(feet.z - focus.z) > REACH:
		return
	trample.press(feet, 1.0 + 0.1 * minf(fall, LandingMark.HIGHEST))
	strode.emit(feet, way, 1.0)
	var kind := _kind(feet)
	if kind == NONE:
		return
	var p := PixelView.snap(feet)
	var flat := 0
	if _indoors(feet):
		kind = _dried(kind)
		flat = SHORT
	elif kind == SOIL_DRY or kind == SOIL_WET:
		flat = _wash(feet, p)
	var ground := LandingMark.LOOSE
	if flat > 0 or kind == ICE or kind == DUST:
		ground = LandingMark.HARD
	elif kind == SNOW:
		ground = LandingMark.SNOW
	elif kind == GRASS_DRY or kind == GRASS_WET:
		ground = LandingMark.TURF
	var parts := [flat, LAND, LAND + 1, LAND + 2, LAND + 3]
	if kind == SNOW:
		parts[LandingMark.LIP] = RIM_LIT
		parts[LandingMark.EDGE] = RIM_SHADE
	var snowy := kind == SNOW or kind == ICE
	var clock := snow_elapsed if snowy else elapsed
	var stamp := int(fmod(clock, WRAP))
	var mark := Color8(kind << 5 | posmod(roundi(feet.y / CELL), 32), stamp, 0)
	var texels := PackedInt32Array()
	var middle := Vector2i(roundi(p.x * TEXELS), roundi(p.z * TEXELS))
	var turn := posmod(roundi(atan2(way.x, way.y) / (PI / 4.0)), 8)
	var shape := LandingMark.shape(fall, ground, turn, running, left, middle)
	var takes := {}
	for o: Vector2i in shape:
		var t := middle + o
		if t.x < _window.x or t.y < _window.y or t.x >= _window.x + MAP or t.y >= _window.y + MAP:
			continue
		var column := Vector2i(floori(t.x / (TEXELS * CELL)), floori(t.y / (TEXELS * CELL)))
		if not takes.has(column):
			takes[column] = _takes(column, feet.y, kind)
		if not takes[column]:
			continue
		var at := Vector2i(posmod(t.x, MAP), posmod(t.y, MAP))
		if _stays(image.get_pixelv(at)):
			continue
		mark.b8 = parts[shape[o]]
		image.set_pixelv(at, mark)
		texels.append(at.y * MAP + at.x)
	if texels.is_empty():
		return
	(_living_snow if snowy else _living).append([clock + (SHORT_LIFE if flat == SHORT else LIFE[kind]), stamp, texels])
	_dirty = true
	_fresh = true


## Whether a mark of `kind` left at the height `y` runs on over `column`: planks, stone and water beside it take none, nor
## does bare ground by snow. The ground there may be a level higher, uphill.
func _takes(column: Vector2i, y: float, kind: int) -> bool:
	for up in 2:
		var other := _kind(Vector3((column.x + 0.5) * CELL, y + up * CELL, (column.y + 0.5) * CELL))
		if other != NONE and (other == SNOW) == (kind == SNOW) and (other == ICE) == (kind == ICE):
			return true
	return false


## Someone on skates (Player.skating) went over the ice from world point `a` to `b`, SCRATCH_STEP or more: the blades leave
## lines instead of prints: `pushing`, one foot a stride, its line running out from under the body to its side
## (SKATE_SPREAD); coasting, both blades side by side. `gait` is theirs, kept from call to call: [how far they went in
## the stride now, whether the left foot pushes].
func skate(a: Vector3, b: Vector3, pushing: bool, gait: Array) -> void:
	if not pushing:
		for side: float in [-1.0, 1.0]:
			scratch(a, b, side * SKATE_GAP, side * SKATE_GAP)
		return
	var from: float = gait[0]
	gait[0] = from + Vector2(b.x - a.x, b.z - a.z).length()
	if gait[0] >= SKATE_STRIDE:
		from = 0.0
		gait[0] = 0.0
		gait[1] = not gait[1]
	var out := SKATE_SPREAD / SKATE_STRIDE * (-1.0 if gait[1] else 1.0)
	scratch(a, b, out * from, out * float(gait[0]))


## A skate's blade drew a line on the ice from world point `a` to `b`, `off_a` and `off_b`
## world units to the right of the way there (left when negative): a groove a texel wide,
## bluer than the ice (the rim's shaded b, RIM_SHADE), on the clock of the prints on ice. Nothing off
## ice or out of the map.
func scratch(a: Vector3, b: Vector3, off_a: float, off_b: float) -> void:
	if absf(b.x - focus.x) > REACH or absf(b.z - focus.z) > REACH or _kind(b) != ICE:
		return
	var way := Vector2(b.x - a.x, b.z - a.z)
	var length := way.length()
	if length < 0.0001:
		return
	var right := Vector2(-way.y, way.x) / length
	var stamp := int(fmod(snow_elapsed, WRAP))
	var mark := Color8(ICE << 5 | posmod(roundi(b.y / CELL), 32), stamp, RIM_SHADE)
	var texels := PackedInt32Array()
	var steps := maxi(1, ceili(length * TEXELS))
	for i in steps + 1:
		var t := float(i) / steps
		var p := Vector2(a.x, a.z).lerp(Vector2(b.x, b.z), t) + right * lerpf(off_a, off_b, t)
		var w := Vector2i(floori(p.x * TEXELS), floori(p.y * TEXELS))
		if w.x < _window.x or w.y < _window.y or w.x >= _window.x + MAP or w.y >= _window.y + MAP:
			continue
		var at := Vector2i(posmod(w.x, MAP), posmod(w.y, MAP))
		if _stays(image.get_pixelv(at)):
			continue
		image.set_pixelv(at, mark)
		texels.append(at.y * MAP + at.x)
	if texels.is_empty():
		return
	_living_snow.append([snow_elapsed + LIFE[ICE], stamp, texels])
	_dirty = true
	_fresh = true


## Marks the texels beside the print `texels` (map texels, packed) as its rim (kind and
## level `r`, made at `stamp`), where no print lies, and adds them to `texels`, to clear
## with the print: a soft blue line round it (b RIM_SHADE) but on its south side, toward
## the sun crossing the southern sky, where the lip is lit (b RIM_LIT).
func _rim(texels: PackedInt32Array, r: int, stamp: int) -> void:
	var own := {}
	for packed: int in texels:
		own[packed] = true
	for packed: int in own.keys():
		var x := packed % MAP
		var z := packed / MAP
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var at := Vector2i(posmod(x + d.x, MAP), posmod(z + d.y, MAP))
			var key := at.y * MAP + at.x
			if own.has(key):
				continue
			var was := image.get_pixelv(at)
			# A print laid before keeps its texels; an old rim gives way, and the bowl of a landing.
			if was.r > 0.0 and was.b < 0.5 and roundi(was.b * 255.0) != LAND - 1 + LandingMark.BOWL:
				continue
			own[key] = true
			image.set_pixelv(at, Color8(r, stamp, RIM_LIT if d.y > 0 else RIM_SHADE))
			texels.append(key)


## Whether a texel of the map is a wood chip's or its patch's (b 1..5 sixteenths).
static func _is_chip(c: Color) -> bool:
	var b := roundi(c.b * 255.0)
	return b > 0 and b < 96


## Whether a texel of the map is a chip's or a trail's print's: other prints leave it as it is.
static func _stays(c: Color) -> bool:
	var b := roundi(c.b * 255.0)
	return b > 0 and b < KEPT + KEPT_PARTS


## The print of `texels` (map texels, packed; `mark`: its kind and level, r of the map; `parts`: what each is,
## Trails.Print) is no part of a trail any more: it is an ordinary one from now on, flat but for its rim in snow, and
## fades as those do.
func let_go(mark: int, texels: PackedInt32Array, parts: PackedByteArray) -> void:
	var kind := mark >> 5
	var snowy := kind == SNOW or kind == ICE
	var clock := snow_elapsed if snowy else elapsed
	var stamp := int(fmod(clock, WRAP))
	var own := PackedInt32Array()
	for i in texels.size():
		var at := Vector2i(texels[i] % MAP, texels[i] / MAP)
		if roundi(image.get_pixelv(at).b * 255.0) != KEPT + parts[i]:
			continue
		if parts[i] >= Trails.LIP and kind != SNOW:
			image.set_pixelv(at, Color(0, 0, 0))
			continue
		image.set_pixelv(at, Color8(mark, stamp, [0, 0, RIM_LIT, RIM_SHADE][parts[i]]))
		own.append(texels[i])
	_dirty = true
	if not own.is_empty():
		(_living_snow if snowy else _living).append([clock + LIFE[kind], stamp, own])


## Strews `count` wood chips over the ground round the world point `at` (on the ground),
## out to `radius` world units, more of them toward `toward` (x east, y south; none: all
## round), the ground within `bare` of `at` left bare of grass (the chips' own texels are
## bare too): a blow of the axe (a few, toward the one who struck), a fall (a patch round
## the stump). Each chip one to three texels; a tone of CHIP_TONES each.
func chips(at: Vector3, count: int, radius: float, toward := Vector2.ZERO, bare := 0.0) -> void:
	if absf(at.x - focus.x) > REACH or absf(at.z - focus.z) > REACH or count <= 0:
		return
	var texels := {}
	var centre := Vector2(at.x, at.z) * TEXELS
	var r := radius * TEXELS
	var seed := hash(Vector3i(roundi(at.x * TEXELS), roundi(at.y * 4.0), roundi(at.z * TEXELS))) ^ hash(days)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var lean := toward.normalized() if toward.length_squared() > 0.0001 else Vector2.ZERO
	if bare > 0.0:
		var b := bare * TEXELS
		for dz in range(-ceili(b), ceili(b) + 1):
			for dx in range(-ceili(b), ceili(b) + 1):
				if Vector2(dx, dz).length() <= b:
					var t := Vector2i(floori(centre.x) + dx, floori(centre.y) + dz)
					texels[t] = CHIP_BARE
	for i in count:
		# Out from the trunk's side, not under it: a third of r at least.
		var d := Vector2.from_angle(rng.randf() * TAU)
		if lean != Vector2.ZERO and rng.randf() < 0.65:
			d = (d * 0.6 + lean).normalized()
		var p := centre + d * r * lerpf(0.35, 1.0, sqrt(rng.randf()))
		var t := Vector2i(floori(p.x), floori(p.y))
		var tone := CHIP_BARE * (2 + rng.randi() % CHIP_TONES)
		texels[t] = tone
		# Most chips two texels long, along x or z, a few three (a long splinter).
		if rng.randf() < 0.75:
			var step := Vector2i(1, 0) if rng.randf() < 0.6 else Vector2i(0, 1)
			texels[t + step] = tone
			if rng.randf() < 0.25:
				texels[t + step * 2] = tone
	var list: Array[Vector3i] = []
	var rect := Rect2i()
	for t: Vector2i in texels.keys():
		list.append(Vector3i(t.x, t.y, texels[t]))
		rect = Rect2i(t, Vector2i.ONE) if rect.size == Vector2i.ZERO else rect.expand(t).expand(t + Vector2i.ONE)
	var patch := [days + CHIP_DAYS, int(fmod(days * CHIP_STEPS, WRAP)), 7 << 5 | posmod(roundi(at.y / CELL), 32),
		list, rect, false]
	if _chips.size() >= CHIPS_MOST:
		_clear_chips(_chips.pop_front())
	_chips.append(patch)
	_paint_chips(patch)
	_fresh = true


## Lays the patches of chips the window has come to cover whole (`_follow` cleared what it left).
func _lay_chips() -> void:
	var window := Rect2i(_window, Vector2i(MAP, MAP))
	for patch: Array in _chips:
		var inside := window.encloses(patch[4])
		if inside and not patch[5]:
			_paint_chips(patch)
		elif not inside:
			patch[5] = false


func _paint_chips(patch: Array) -> void:
	if not Rect2i(_window, Vector2i(MAP, MAP)).encloses(patch[4]):
		return
	var mark := Color8(patch[2], patch[1], 0)
	for t: Vector3i in patch[3]:
		var at := Vector2i(posmod(t.x, MAP), posmod(t.y, MAP))
		# A chip is not covered by the bare ground of a patch laid later.
		if t.z == CHIP_BARE and _is_chip(image.get_pixelv(at)) and roundi(image.get_pixelv(at).b * 255.0) > CHIP_BARE:
			continue
		mark.b8 = t.z
		image.set_pixelv(at, mark)
	patch[5] = true
	_dirty = true


func _clear_chips(patch: Array) -> void:
	var window := Rect2i(_window, Vector2i(MAP, MAP))
	for t: Vector3i in patch[3]:
		if not window.has_point(Vector2i(t.x, t.y)):
			continue
		var at := Vector2i(posmod(t.x, MAP), posmod(t.y, MAP))
		var was := image.get_pixelv(at)
		if roundi(was.g * 255.0) == patch[1] and _is_chip(was):
			image.set_pixelv(at, Color(0, 0, 0))
	_dirty = true


## b of the texels of a print at `p` in soft ground under `feet`: how far up the sand from the
## waterline it lies (WASH), where the surf runs up over it; 0 elsewhere.
func _wash(feet: Vector3, p: Vector3) -> int:
	var cell := Vector3i(floori(feet.x / CELL), floori(feet.y / CELL + 0.01) - 1, floori(feet.z / CELL))
	if cell.y != world.sea_level:
		return 0
	var key := Vector2i(cell.x, cell.z)
	if not _beach.has(key):
		if _beach.size() >= BEACH_MOST:
			_beach.clear()
		_beach[key] = _surf_corners(world, key.x, key.y)
	var corners: PackedFloat32Array = _beach[key]
	if corners.is_empty():
		return 0
	# Where in its cell the print lies, as the sheet's corners are laid out (WaterMesher.swash).
	var fx := clampf(p.x / CELL - key.x, 0.0, 1.0)
	var fz := clampf(p.z / CELL - key.y, 0.0, 1.0)
	var far := lerpf(lerpf(corners[0], corners[1], fx), lerpf(corners[3], corners[2], fx), fz)
	return clampi(WASH + roundi(far * WASH_STEP), WASH, WASH_MOST)


## How far up from the waterline the surf's sheet over column `x`, `z` of world `w` has its
## corners (WaterMesher.swash), in cells; empty where the surf does not run up it.
static func _surf_corners(w, x: int, z: int) -> PackedFloat32Array:
	var sw := WaterMesher.swash_map(w, x, z, x + 1, z + 1)
	if sw.is_empty() or sw[4] > WaterMesher.SWASH_REACH or sw[4] < 0.0:
		return PackedFloat32Array()
	var corners := WaterMesher.swash_corners(sw, 3, 4)
	for k in 4:
		corners[k] = maxf(corners[k], 0.0)
	return corners


## Whether texel `x`, `y` of a print's four by four square is part of the print: the
## middle two columns, three rows of a boot (its toe row one texel wide, on the side of
## its foot) or two of a paw.
static func _on(x: int, y: int, boot: bool, left: bool) -> bool:
	if x < 1 or x > 2:
		return false
	if boot:
		return y <= 2 and (y < 2 or x == (1 if left else 2))
	return y >= 1 and y <= 2


## Whether `feet` stand on a floor under a roof built over it, not the ground the
## generator left (a cave's, CAVE_ROOF): a house's floor, where prints are short and dry.
func _indoors(feet: Vector3) -> bool:
	var x := floori(feet.x / CELL)
	var y := floori(feet.y / CELL + 0.01)
	var z := floori(feet.z / CELL)
	return world.roof_level(x, z) > y + 1 and world.earth_above(x, z, y, CAVE_ROOF) < CAVE_ROOF


## The dry print of the same ground as `kind`: indoors nothing is wet.
static func _dried(kind: int) -> int:
	if kind == GRASS_WET:
		return GRASS_DRY
	if kind == SOIL_WET:
		return SOIL_DRY
	return kind


## The kind of print the ground under `feet` takes, NONE where it takes none.
func _kind(feet: Vector3) -> int:
	var cell := Vector3i(floori(feet.x / CELL), floori(feet.y / CELL + 0.01) - 1, floori(feet.z / CELL))
	if world.get_cell(cell.x, cell.y + 1, cell.z) == Mat.WATER:
		if not world.frozen_at(cell.x, cell.z):
			return NONE
		# Ice lies at the water's surface, inside its cell (see WorldData.ice_top).
		cell.y += 1
	var ground: int = world.get_cell(cell.x, cell.y, cell.z)
	# Feet up on a snowdrift a level or more high (Body._drift) are over the column's
	# air: the print is in the drift's snow, over the ground under it.
	if ground == Mat.AIR:
		var under: int = world.surface_y(cell.x, cell.z) - 1
		if under >= 0 and under < cell.y and cell.y - under <= 2:
			cell.y = under
			ground = world.get_cell(cell.x, cell.y, cell.z)
	var roof: int = world.roof_level(cell.x, cell.z)
	if maxf(snow, world.peak_snow(cell.y + 1, cell.x, cell.z)) > SNOWY and ground != Mat.WATER and roof == cell.y:
		return SNOW
	if ground == Mat.WATER and world.frozen_at(cell.x, cell.z):
		return ICE
	if ground == Mat.GRASS:
		return GRASS_DRY if wet < 0.5 else GRASS_WET
	if Mat.RECORDS[ground].dig == "shovel":
		# Soft ground: dirt, clay, sand, scree.
		return SOIL_DRY if wet < 0.5 else SOIL_WET
	if Mat.RECORDS[ground].dig == "pickaxe" and roof > cell.y:
		# Dust on the floor of a cave.
		return DUST
	return NONE
