extends RefCounted
## Voxel models of the carved pole (backlog 2ad item 5, the "Carved pole" bundle of "Tools"): a whole log with the heads of
## beasts cut one over another, whichever its owner picks (Carvings). Each head is a model of its own, `<pole>_<beast>`
## bare wood and `<pole>_<beast>_painted`, TALL levels high, its log's middle at the origin; `<pole>_foot` goes under the
## lowest and `<pole>_cap` on the highest: PoleModel puts them together. The pole's own model (its icon in the hand, what
## it takes of its cells) is the three first beasts, cut to the cell.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")

const POLE := "carved_pole"
const PAINTED := "_painted"
## A log's side and a head's height, in voxels.
const SIDE := 10
const TALL := 10
const FOOT := 2
const WOOD := Color8(172, 122, 72)
const BURNT := Color8(46, 30, 20)
const PALE := Color8(236, 224, 194)
## The colours the heads are painted in, by the beast; those whose light parts are PALE.
const PAINT := {"bear": Color8(112, 66, 40), "wolf": Color8(112, 116, 124), "owl": Color8(150, 104, 62), "eagle": Color8(104, 70, 46),
	"deer": Color8(178, 106, 54), "hare": Color8(186, 164, 134), "fox": Color8(178, 74, 44), "boar": Color8(96, 66, 50)}
const PALE_LIGHT := ["bear", "wolf", "hare"]
const RED := Color8(178, 74, 44)
const OCHRE := Color8(222, 164, 60)
## The voxel layer of a log's front face, and of what stands out at its sides (wings, antlers).
const FRONT := 9
const SIDES := [4, 5]

## The heads, ten rows from the top: the letters of the log's front (w the wood or the beast's colour, l light, d dark, k
## burnt, y pale, o ochre, r red, "." the bare log), how far each stands out of it, and where the beast has wings or
## antlers four letters to its left and four to its right.
const HEADS := {
	"bear": [
		".dd....dd. 0110000110",
		"ddwwwwwwdd 0111111110",
		"wwwwwwwwww 0111111110",
		"wdddwwdddw 0111111110",
		"wwkkwwkkww 0111111110",
		"wwwllllwww 0111111110",
		"wwllkkllww 0112222110",
		"wwllkkllww 0112222110",
		"dwlllllldw 0112222110",
		"ddddkkdddd 0000110000",
	],
	"wolf": [
		"d........d 1000000001",
		"dd......dd 1100000011",
		"dldwwwwdld 1111111111",
		"wwwwddwwww 0111111110",
		"ddwwddwwdd 0111111110",
		"wkkwddwkkw 0111111110",
		"lwwkddkwwl 0111111110",
		"llwwwwwwll 0112222110",
		"dllwkkwlld 0112222110",
		"ddyykkyydd 0001221000",
	],
	"owl": [
		"d........d 1000000001",
		"ddwwwwwwdd 1111111111",
		"dyyyddyyyd 0111111110",
		"yyyyddyyyy 0111111110",
		"ykkyyyykky 0111111110",
		"ykkyooykky 0111221110",
		"yyyyooyyyy 0111221110",
		"dwwdoodwwd 0111111110",
		"wdwwddwwdw 0111111110",
		"dwdwwwwdwd 0111111110",
	],
	"eagle": [
		"..yyyyyy.. 0011111100 dd....dd",
		".yyyyyyyy. 0111111110 wdd..ddw",
		"yyddyyddyy 0111111110 wwddddww",
		"yykkyykkyy 0111111110 dwwddwwd",
		"yyyyooyyyy 0111221110 dwwddwwd",
		".yyyooyyy. 0111221110 wdwddwdw",
		"dyyyooyyyd 0111221110 wdwddwdw",
		"wddyoyyddw 0111111110 .dwwwwd.",
		"dwwddddwwd 0111111110 ..dwwd..",
		"wddwwwwddw 0111111110 ...dd...",
	],
	"deer": [
		"..wwwwww.. 0011111100 l.l..l.l",
		".wwwwwwww. 0111111110 lll..lll",
		"wwwwwwwwww 0111111110 ..llll..",
		"wwwwllwwww 0111111110 .dddddd.",
		"wkkwllwkkw 0111111110",
		"wkkwllwkkw 0111111110",
		"wwwwllwwww 0111111110",
		".wwllllww. 0111221110",
		".dwlkklwd. 0111221110",
		"ddddlldddd 0000110000",
	],
	"hare": [
		".wlw..wlw. 0111001110",
		".wlw..wlw. 0111001110",
		".wlw..wlw. 0111001110",
		".wlwwwwlw. 0111111110",
		"wwwwwwwwww 0111111110",
		"wkkwwwwkkw 0111111110",
		"wkkwddwkkw 0111111110",
		"wlllddlllw 0111111110",
		"dwllyyllwd 0111221110",
		"dddwyywddd 0000110000",
	],
	"fox": [
		"k........k 1000000001",
		"rk......kr 1100000011",
		"rrr....rrr 1111111111",
		"rrrrrrrrrr 0111111110",
		"rkkrrrrkkr 0111111110",
		"yrkrrrrkry 0111111110",
		"yyrrrrrryy 0111111110",
		"yyyrrrryyy 0111221110",
		"dyyykkyyyd 0111221110",
		"dddyyyyddd 0000110000",
	],
	"boar": [
		"dd..dd..dd 1100110011",
		"wdddkkdddw 1111111111",
		"wwwdkkdwww 0111111110",
		"wdddwwdddw 0111111110",
		"wwkkwwkkww 0111111110",
		"wwwwwwwwww 0111111110",
		"ywwllllwwy 1112222111",
		"yywlkklwyy 1112222111",
		"dyylkklyyd 0112222110",
		"dddllllddd 0000110000",
	],
}


static func _shade(c: Color, k: float) -> Color:
	return Color8(clampi(roundi(c.r8 * k), 0, 255), clampi(roundi(c.g8 * k), 0, 255), clampi(roundi(c.b8 * k), 0, 255))


## The model `model` of a part of the pole (see above), null for a name not drawn here.
static func drop(model: String):
	if not model.begins_with(POLE):
		return null
	var part := model.trim_prefix(POLE + "_")
	var m := VoxelModel.new()
	if model == POLE:
		var whole := VoxelModel.new()
		_lay(whole, _whole(), Vector3i(-4, 0, -4))
		return whole
	if part == "foot":
		for y in FOOT:
			_disc(m, y, _shade(WOOD, 0.6 if y == FOOT - 1 else 0.8))
	elif part == "cap":
		for x in range(1, SIDE - 1):
			for z in range(1, SIDE - 1):
				var ring := maxi(absi(2 * x - 9), absi(2 * z - 9)) / 2
				_put(m, Vector3i(x, 0, z), _shade(WOOD, 1.04 if ring % 2 else 0.86))
	elif HEADS.has(part.trim_suffix(PAINTED)):
		_head(m, part.trim_suffix(PAINTED), part.ends_with(PAINTED))
	else:
		return null
	return m


## The pole itself on its cell, as the workbench of its model file needs it: nothing past the cell.
static func prop() -> VoxelModel:
	var m := VoxelModel.new()
	_lay(m, _whole(), Vector3i.ZERO)
	return m


## The three first beasts on a foot, the voxels of the cell alone, its corner at the origin.
static func _whole() -> VoxelModel:
	var m := VoxelModel.new()
	var y := 0
	for part: String in ["foot", "bear_painted", "wolf_painted", "owl_painted", "cap"]:
		var one = drop(POLE + "_" + part)
		for p: Vector3i in one.voxels:
			var q := p + Vector3i(4, y, 4)
			if q.x >= 0 and q.x < 8 and q.z >= 0 and q.z < 8:
				m.set_voxel(q, one.voxels[p])
		y += FOOT if part == "foot" else TALL
	return m


static func _lay(m: VoxelModel, of: VoxelModel, by: Vector3i) -> void:
	for p: Vector3i in of.voxels:
		m.set_voxel(p + by, of.voxels[p])


## Voxel `p` counted from the corner of the log's square, the model's middle at the origin.
static func _put(m: VoxelModel, p: Vector3i, c: Color) -> void:
	m.set_voxel(p - Vector3i(SIDE / 2, 0, SIDE / 2), c)


static func _in_log(x: int, z: int) -> bool:
	return mini(x, SIDE - 1 - x) + mini(z, SIDE - 1 - z) >= 2


static func _disc(m: VoxelModel, y: int, c: Color) -> void:
	for x in SIDE:
		for z in SIDE:
			if _in_log(x, z):
				_put(m, Vector3i(x, y, z), c)


static func _head(m: VoxelModel, beast: String, painted: bool) -> void:
	var w: Color = PAINT[beast] if painted else WOOD
	var colours := {"w": w, "l": _shade(w, 1.32), "d": _shade(w, 0.56), "k": BURNT, "r": _shade(w, 0.84), "y": _shade(w, 1.36),
		"o": _shade(w, 0.72)}
	if painted:
		colours.merge({"r": RED, "y": PALE, "o": OCHRE}, true)
		if beast in PALE_LIGHT:
			colours.l = PALE
	var rows: Array = HEADS[beast]
	for i in TALL:
		var y := TALL - 1 - i
		for x in SIDE:
			for z in SIDE:
				if _in_log(x, z):
					# A groove under each head, the grain of the wood here and there.
					_put(m, Vector3i(x, y, z), _shade(WOOD, 0.4 if y == 0 else 0.88 if (x * 5 + y / 3 * 7 + z * 3) % 11 == 0 else 1.0))
		var row: PackedStringArray = (rows[i] as String).split(" ")
		for x in SIDE:
			if row[0][x] == ".":
				continue
			var c: Color = colours[row[0][x]]
			var face := FRONT if x > 0 and x < SIDE - 1 else FRONT - 1
			for z in range(face, face + row[1][x].to_int() + 1):
				_put(m, Vector3i(x, y, z), c)
			if x == 0 or x == SIDE - 1:
				# The beast's colour goes a little round the log.
				for z in SIDES:
					_put(m, Vector3i(x, y, z + 1), c if row[0][x] != "k" else WOOD)
		if row.size() < 3:
			continue
		for k in 8:
			if row[2][k] != ".":
				for z: int in SIDES:
					_put(m, Vector3i(k - 4 if k < 4 else SIDE + k - 4, y, z), colours[row[2][k]])
