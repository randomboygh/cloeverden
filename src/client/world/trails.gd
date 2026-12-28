extends Node
## The trails a hunter reads (SkillSet.trail_reach): the ways the wild beasts near came by, as the server tells them
## (RemoteWildlife, Protocol.TRAIL), laid into the map of the footprints (Tracks) as prints that keep no clock and into
## the map of the trodden grass (Trample.lay) as a lane the grass lies over in. A print has the shape of the one who left
## it (its species' `track`) and is a shallow hollow (FLOOR…); by the beast it is plainest, the farther back the paler, so
## it tells which way to go, and where what the skill shows ends it is gone. A trail told for the first time comes up over
## RISE seconds.
## What is no part of a trail any more (a loop of its way cut out, a beast killed, tamed or gone far off) is an ordinary
## print from then on and fades as one, and the grass there stands up (Tracks.let_go, Trample.lift).
## The maps hold the ground near the player: prints are laid as it comes near (_near) and forgotten behind. A trail is
## looked over only when something changed for it (_due), and at most WORK of its prints are laid or shaded a frame.

const BeastWay := preload("res://src/shared/game/beasts/beast_way.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")

## The prints, by the `track` of the species: a letter a texel, for a beast going up the picture (`up`) and up and to the
## right of it (`aside`), the other six ways are these turned; how far off the middle of its way each foot falls (texels)
## and how wide each way the grass lies (world units).
const SHAPES := {
	"hoof": {"up": [".X.X.", "XX.XX", "XX.XX", ".X.X."], "aside": ["..XX.", ".XX.X", "XX.XX", "..XX.", "..X.."], "apart": 2.5, "lane": 0.6},
	"boar": {"up": ["XX.XX", "XX.XX", ".X.X.", ".....", "X...X"],
		"aside": ["..XX..", ".XX.X.", "...XX.", "X.XX..", "......", "..X..."], "apart": 3.0, "lane": 0.6},
	"paw": {"up": [".X.X.", "X...X", "..X..", ".XXX."], "aside": [".X.X.", "....X", ".XX..", ".XX.X"], "apart": 2.5, "lane": 0.55},
	"small_paw": {"up": ["X.X", "...", ".X.", "XXX"], "aside": ["..X.", "...X", "XX..", ".X.."], "apart": 1.5, "lane": 0.45},
	"bear": {"up": ["X.X.X.X", ".......", ".XXXXX.", ".XXXXX.", "..XXX.."],
		"aside": ["..X.X..", "X.....X", "..XXX..", ".XXXX.X", ".XXXX..", "..XX..."], "apart": 4.0, "lane": 0.75},
	"hare": {"up": ["X.X", "X.X", "...", ".X.", "...", ".X."], "aside": ["..X..", ".X..X", "...X.", ".X...", ".....", "X...."],
		"apart": 0.0, "lane": 0.45},
	"bird": {"up": ["X.X.X", ".XXX.", "..X..", "..X.."], "aside": ["XXX..", "..XX.", "..XX.", ".X..X"], "apart": 1.5, "lane": 0.35},
}
## What a texel of a print is: the floor of the hollow, its far wall, in shade as the sun goes by the south, the lit lip
## on its near side, and in snow the soft line round the rest of it.
enum {FLOOR, WALL, LIP, LINE}
## In how many steps a trail pales (each print is shaded anew at every one of them as the beast walks on), how plain
## (0..1) it is just before its end, and over which share of it the end fades out.
const SHADES := 6
const PALE := 0.5
const ENDS := 0.12
## In how many steps the grass along it lies less and less low.
const LANES := 3
## Seconds a trail just told comes up over, and between two looks at what all of them hang on (_look).
const RISE := 1.0
const LOOK := 0.2
## How much is laid a frame at most: a print costs 1, a trail looked over LOOKED.
const WORK := 10
const LOOKED := 2
## How far past the screen prints are laid (world units; ground lower than the player shows from farther off), after how
## many units the player walked all trails are looked over again, and how far within the edge of the maps prints are laid
## at least: the maps move on with the player, and what lies across their edge is wiped in part.
const AHEAD := 5.0
const WALKED := 2.0
const EDGE := 1.0
## How many of the last prints before a cut loop are laid again: those of the loop lay over them in part.
const BY_CUT := 3

## The map of the footprints and of the trodden grass (Tracks, its `trample`).
var tracks
## How far back along its way a beast's trail shows (0: not at all), and how far the screen shows round the player: world
## units, kept up to date by the game.
var reach := 0.0
var sight := 0.0
## At least so far back whatever the skill (BenchTrails).
var held := 0.0
var _trails := {}
## The trails something changed for, by their beasts, and the prints that are no part of one any more.
var _due := {}
var _loose: Array[Print] = []
## How plain the print so many points back from the beast is, of SHADES.
var _shades := PackedByteArray()
## The same of a beast that limps.
var _limping := shades(BeastWay.LIMPING)
## How far from the player prints are laid, where the player was when all trails were looked over last, whether snow lay then.
var _near := 0.0
var _from := Vector3.INF
var _snowy := false
var _wait := 0.0
var _glyphs := {}


## The trail of one beast: its way (the client's copy) and its prints in the map, by the numbers of the way's points.
class Trail:
	var way: BeastWay
	## The beast (RemoteWildlife's): the trail of one that limps shows whatever the skill.
	var beast
	var shape: Dictionary
	var laid := {}
	## No print is laid under the number `low` nor from `high` on.
	var low := 0
	var high := 0
	## How far it has come up (0..1).
	var risen := 0.0
	## Whether the beast limped when it was looked over last.
	var limped := false


class Print:
	var at: Vector3
	var way: Vector2
	var lane: float
	## Its kind and level (r of the map; 0: the ground takes none), and its map texels, packed, with what each is
	## (FLOOR, WALL, LIP or LINE; b of the map is Tracks.KEPT and that).
	var mark := 0
	var texels := PackedInt32Array()
	var parts := PackedByteArray()
	## How plain it is in the map, of SHADES, and how low the grass lies, of LANES; -1 to be laid anew.
	var shade := 0
	var low := 0


## Draws the trails of `wildlife`'s beasts (RemoteWildlife) from now on.
func watch(wildlife) -> void:
	for a in wildlife.animals:
		if a.way != null:
			_on_trailed(a, 0)
	wildlife.trailed.connect(_on_trailed)
	wildlife.gone.connect(_on_gone)
	wildlife.tended.connect(_on_gone)


## Whether the trail of beast `id` shows.
func shows(id: int) -> bool:
	return _trails.has(id) and not _shades_of(_trails[id]).is_empty()


## How plain the prints of trail `t` are, from the beast back.
func _shades_of(t: Trail) -> PackedByteArray:
	return _limping if t.beast.limps and _limping.size() > _shades.size() else _shades


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK
		_look()
	var work := WORK
	while work > 0 and not _loose.is_empty():
		_let_go(_loose.pop_back())
		work -= 1
	while work > 0 and not _due.is_empty():
		var id: int = _due.keys()[0]
		work = _look_over(_due[id], work - LOOKED)
		if work > 0:
			_due.erase(id)


## Looks at what all the trails hang on: how far back they show, the snow, where the player and the screen's edge are.
func _look() -> void:
	var most := floori(maxf(reach, held) / BeastWay.STRIDE)
	var near := minf(sight + AHEAD, tracks.REACH - EDGE)
	var snowy: bool = tracks.snow > tracks.SNOWY
	var gone := Vector2(tracks.focus.x - _from.x, tracks.focus.z - _from.z).abs()
	var all := most != _shades.size() or absf(near - _near) > EDGE or snowy != _snowy \
		or not maxf(gone.x, gone.y) < clampf(near - sight, EDGE, WALKED)
	if all:
		_from = tracks.focus
		_near = near
	if most != _shades.size():
		_shades = shades(most)
	for id: int in _trails:
		var t: Trail = _trails[id]
		if snowy != _snowy:
			# Another kind of print on the same ground.
			for p: Print in t.laid.values():
				p.shade = -1
				p.low = -1
		if t.risen < 1.0:
			t.risen = minf(1.0, t.risen + LOOK / RISE)
			_due[id] = t
		elif all or t.limped != t.beast.limps:
			_due[id] = t
		t.limped = t.beast.limps
	_snowy = snowy


## How plain (0..SHADES) the prints of a trail `most` points long are, from the beast back.
static func shades(most: int) -> PackedByteArray:
	var out := PackedByteArray()
	for back in most:
		var left := 1.0 - float(back) / most
		out.append(ceili(SHADES * lerpf(PALE, 1.0, left) * minf(left / ENDS, 1.0)))
	return out


func _on_trailed(a, from: int) -> void:
	var t: Trail = _trails.get(a.id)
	if t == null:
		var track: String = AiRules.SPECIES[a.kind].track
		if a.owner >= 0 or not SHAPES.has(track):
			return
		t = Trail.new()
		t.shape = SHAPES[track]
		t.beast = a
		_trails[a.id] = t
	t.way = a.way
	# Those of a loop cut out, or of a way told anew, are no part of it any more.
	for n in range(maxi(from, t.low), t.high):
		_loosen(t, n)
	if from < t.high:
		for n in range(from - BY_CUT, from):
			if t.laid.has(n):
				t.laid[n].shade = -1
				t.laid[n].low = -1
		t.high = from
	# One just told comes up with the next look (_look).
	if t.risen > 0.0:
		_due[a.id] = t


## Beast `a` is gone from the client's world, or is somebody's now (RemoteWildlife.tended).
func _on_gone(a) -> void:
	var t: Trail = _trails.get(a.id)
	if t == null or not a.gone and a.owner < 0:
		return
	for p: Print in t.laid.values():
		_loose.append(p)
	_trails.erase(a.id)
	_due.erase(a.id)


func _loosen(t: Trail, n: int) -> void:
	if t.laid.has(n):
		_loose.append(t.laid[n])
		t.laid.erase(n)


func _let_go(p: Print) -> void:
	if p.mark != 0:
		tracks.let_go(p.mark, p.texels, p.parts)
		tracks.trample.lift(p.at, p.lane, false)


## Lays, shades and forgets the prints of trail `t` as they are to be now, at most `work` of them; how much of `work`
## is left, 0 when it is not done yet.
func _look_over(t: Trail, work: int) -> int:
	work = maxi(work, 1)
	var points := t.way.points
	var first := t.way.first
	var end := t.way.end()
	var plain := _shades_of(t)
	var start := maxi(first, end - plain.size())
	for n in range(t.low, mini(start, t.high)):
		if t.laid.has(n):
			_rub_out(t.laid[n])
			t.laid.erase(n)
	t.low = start
	var x: float = tracks.focus.x
	var z: float = tracks.focus.z
	for n in range(start, end):
		var at := points[n - first]
		var p: Print = t.laid.get(n)
		var off := maxf(absf(at.x - x), absf(at.z - z))
		if off > _near:
			if p != null:
				# Past the maps' edge it is wiped already, and the texels are of the ground on the other side.
				if off < tracks.REACH + EDGE * 0.5:
					_rub_out(p)
				t.laid.erase(n)
			continue
		var shade := ceili(plain[end - 1 - n] * t.risen)
		if p == null:
			p = _print(t, n)
			t.laid[n] = p
			t.high = maxi(t.high, n + 1)
		elif p.shade == shade:
			continue
		elif p.shade < 0:
			_rub_out(p)
			p = _print(t, n)
			t.laid[n] = p
		_ink(p, shade)
		work -= 1
		if work <= 0:
			return 0
	return work


## The print at the way's point numbered `n`, not in the maps yet.
func _print(t: Trail, n: int) -> Print:
	var points := t.way.points
	var i := n - t.way.first
	var p := Print.new()
	p.at = points[i]
	p.lane = t.shape.lane
	var to := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
	p.way = Vector2(to.x, to.z)
	var kind: int = tracks._kind(p.at)
	# None where the ground takes none, and none in the sand the surf runs over.
	if kind == tracks.NONE or (kind == tracks.SOIL_DRY or kind == tracks.SOIL_WET) and tracks._wash(p.at, p.at) > 0:
		return p
	p.mark = kind << 5 | posmod(roundi(p.at.y / WorldData.CELL), 32)
	# Eight ways, so that the texels stay on the grid.
	var turn := posmod(roundi((p.way.angle() + PI / 2.0) / (PI / 4.0)), 8)
	var ahead := Vector2.from_angle(turn * PI / 4.0 - PI / 2.0)
	var foot: Vector2 = Vector2(-ahead.y, ahead.x) * t.shape.apart * (-1.0 if n % 2 == 0 else 1.0)
	var middle: Vector2 = Vector2(p.at.x, p.at.z) * tracks.TEXELS + foot
	for o in _glyph(t.shape, turn):
		# On ice it is a flat scuff, and only snow is soft enough for a line round it.
		if o.z >= LIP and kind == tracks.ICE or o.z == LINE and kind != tracks.SNOW:
			break
		p.texels.append(posmod(floori(middle.y + o.y + 0.5), tracks.MAP) * tracks.MAP + posmod(floori(middle.x + o.x + 0.5), tracks.MAP))
		p.parts.append(FLOOR if kind == tracks.ICE else int(o.z))
	return p


## Puts print `p` into the maps `shade` plain (of SHADES), the grass round it as low as that.
func _ink(p: Print, shade: int) -> void:
	p.shade = shade
	if p.mark == 0:
		return
	var image: Image = tracks.image
	var side: int = tracks.MAP
	var chips: bool = not tracks._chips.is_empty()
	var marks: Array[Color] = []
	for part: int in tracks.KEPT_PARTS:
		marks.append(Color8(p.mark, roundi(255.0 * shade / SHADES), tracks.KEPT + part))
	for i in p.texels.size():
		var x := p.texels[i] % side
		var z := p.texels[i] / side
		var part := p.parts[i]
		if part >= LIP or chips:
			# The chips of a tree felled lie over it, and its rim gives way to any print.
			var was := image.get_pixel(x, z)
			var b := roundi(was.b * 255.0)
			if b > 0 and b < tracks.KEPT or part >= LIP and was.r > 0.0 and (b == 0 or b >= tracks.KEPT and b < tracks.KEPT + LIP):
				continue
		image.set_pixel(x, z, marks[part])
	tracks._dirty = true
	var low := ceili(float(shade * LANES) / SHADES)
	if low != p.low:
		p.low = low
		tracks.trample.lay(p.at, p.way, p.lane, float(low) / LANES)


func _rub_out(p: Print) -> void:
	for i in p.texels.size():
		var at := Vector2i(p.texels[i] % tracks.MAP, p.texels[i] / tracks.MAP)
		if roundi(tracks.image.get_pixelv(at).b * 255.0) == tracks.KEPT + p.parts[i]:
			tracks.image.set_pixelv(at, Color(0, 0, 0))
	tracks._dirty = true
	if p.mark != 0:
		tracks.trample.lift(p.at, p.lane, true)


## The texels of a print of `shape`, off its middle, of a beast going `turn` eighths of a turn from up the picture (x, y),
## and what each is (z: FLOOR, WALL, LIP or LINE, in this order): the lip lies south of the whole of it, not between its
## toes; kept.
func _glyph(shape: Dictionary, turn: int) -> PackedVector3Array:
	var rows: Array = shape.aside if turn % 2 == 1 else shape.up
	var kept: Array = _glyphs.get_or_add(rows, [])
	if kept.is_empty():
		kept.resize(4)
	var quarter := turn / 2
	if kept[quarter] == null:
		var part := {}
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] == "X":
					var o := Vector2(x - (rows[y].length() - 1) / 2.0, y - (rows.size() - 1) / 2.0)
					for i in quarter:
						o = Vector2(-o.y, o.x)
					part[o] = FLOOR
		var foot := part.keys()
		for o: Vector2 in foot:
			if not o + Vector2.UP in foot:
				part[o] = WALL
			if not (range(1, 4).any(func(down: int) -> bool: return o + Vector2.DOWN * down in foot)):
				part[o + Vector2.DOWN] = LIP
		for o: Vector2 in foot:
			for d: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
				if not part.has(o + d):
					part[o + d] = LINE
		var out := PackedVector3Array()
		for z in LINE + 1:
			for o: Vector2 in part:
				if part[o] == z:
					out.append(Vector3(o.x, o.y, z))
		kept[quarter] = out
	return kept[quarter]
