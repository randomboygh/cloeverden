extends RefCounted
## The sheets of the tools held in a hand, drawn pixel by pixel; tools/art/make_sprites.gd
## saves them as the core mod's pictures (content/core/sprites/held/<sprite>.png), which
## can be painted over by hand from there. A sheet has a row for each direction of the
## player's sheet, drawn as held in the right hand, and a column for carrying the tool,
## then one for each frame of its work (player.yaml `works`). Each frame is a cell of
## player.yaml `held` with the hand at its grip; the tool points the way the player's
## pose of that frame says (PlayerArt.pose, player_moves_art.gd).
##
## A tool is drawn twice (SHAPES): pointing up, and pointing up and right; turning
## those by quarter turns gives the eight ways. Its edge is on the clockwise side, and
## a tool swung anticlockwise is mirrored along its length. "g" is the pixel in the
## hand. A bow is drawn in its shot as each frame bends it (PlayerMoves `bow`), a scythe in the
## mow held level (mown). Small things (blocks, food, seeds) have no sheet: the game turns
## their icon (Figure).

const PlayerArt := preload("res://tools/art/player/player_art.gd")
const Figure := preload("res://src/client/view/figures/figure.gd")

## Rows of a thing held up its length (a frame's `slide`, PlayerArt.pose) that still reach
## past the hand: the head of a long tool, all of a short one.
const SLIDE_LEFT := 3
## Colours of the letters of SHAPES.
const INK := {
	"d": "5a3b22", "w": "84593a", "W": "a77850", "g": "5a3b22",
	"q": "5a5e66", "a": "8a8f97", "A": "c3c8cc",
	"r": "c8ad78", "R": "8e7650",
	"m": "9a7646", "p": "c39c64", "P": "e2c48c",
	"o": "8c4a26", "n": "c97b43", "N": "ecad72",
	"b": "5a4622", "z": "8c6a48", "Z": "b8946c",
	"x": "2e3136", "j": "54595f", "J": "8e949b",
	"X": "506070", "y": "9aaabb", "Y": "e0e8f0",
	"k": "3e2a1c", "e": "d8602a", "f": "ffb43c", "F": "fff2b0",
	# Green bottle glass in the shade, plain and in the light, the note seen through it, the cork (VoxelBottleArt).
	"v": "548669", "t": "66a380", "T": "94bfa6", "c": "c2c9a6", "C": "a87a4d",
	# A bow's string.
	"s": "e2dfc8",
	# Obsidian: its black glass and a lit edge; a flame of burning sulphur.
	"O": "1c1828", "Q": "5e5884", "S": "c4c6ee",
	"U": "2c56d6", "V": "6aaeff", "D": "e0f2ff",
	# Mammoth ivory: a handle's shade, body and lit side.
	"i": "9a7c56", "h": "dcc8a0", "H": "f8eed2",
	# The green crystal of a stone from the sky.
	"G": "dcd65c",
}
const SHAPES := {
	"axe": {
		"up": [
			".d...",
			"rqaA.",
			"rqaaA",
			"rqaA.",
			".w...",
			".w...",
			".W...",
			".d...",
			".g...",
		],
		"diagonal": [
			"......d",
			".....r.",
			"....rqa",
			"...W.aA",
			"..w..A.",
			".d.....",
			"g......",
		],
		"toward": [
			".g.",
			".w.",
			".W.",
			"qaA",
			"qaA",
			".A.",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	"pickaxe": {
		"up": [
			".qaaaA.",
			"q..r..A",
			"q..w..A",
			"...w...",
			"...W...",
			"...w...",
			"...w...",
			"...d...",
			"...g...",
		],
		"diagonal": [
			"..qq.....",
			"...aaa...",
			".....raa.",
			"....W..aA",
			"...w....A",
			"..w......",
			".d.......",
			"g........",
		],
		"toward": [
			"..g..",
			"..w..",
			"..W..",
			"qaraA",
			"q...A",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	"shovel": {
		"up": [
			".pPp.",
			"mpPPp",
			"mppPp",
			"mpppp",
			"mmmmm",
			"..w..",
			"..W..",
			"..w..",
			"..w..",
			"..W..",
			"..w..",
			"..d..",
			"..g..",
		],
		"diagonal": [
			"......pPp.",
			".....mpPPp",
			"......mpPp",
			"......wmpp",
			".....W..m.",
			"....w.....",
			"...w......",
			"..W.......",
			".d........",
			"g.........",
		],
		"toward": [
			".g..",
			".w..",
			".W..",
			".w..",
			"mppP",
			"mpPP",
			".mp.",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	"sword": {
		"up": [
			".P.",
			".Pp",
			".Pp",
			".Pp",
			".Pp",
			".Pp",
			"ddd",
			".w.",
			".g.",
		],
		"diagonal": [
			"......P",
			".....Pp",
			"....Pp.",
			".d.Pp..",
			"..d....",
			".w.d...",
			"g......",
		],
		"toward": [
			".g.",
			"ddd",
			".P.",
			".p.",
		],
		# Up against the shoulder: pointing down, the blade reached past the feet into
		# the ground.
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	"flint_knife": {
		"up": [
			".A.",
			".Aa",
			".Aa",
			"ddd",
			".w.",
			".g.",
		],
		"diagonal": [
			"....A",
			"...Aa",
			".dAa.",
			"..d..",
			".w...",
			"g....",
		],
		"toward": [
			".g.",
			"ddd",
			".a.",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	# A knife of iron from the sky: a dark bar crosses its blade, a crystal is set in the end of its haft.
	"sky_knife": {
		"up": [
			".Y.",
			".Yy",
			".YX",
			"ddd",
			".w.",
			".g.",
			".G.",
		],
		"diagonal": [
			".....Y",
			"....Yy",
			"..dYX.",
			"...d..",
			"..w...",
			".g....",
			"G.....",
		],
		"toward": [
			".G.",
			".g.",
			"ddd",
			".y.",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	# A wooden sword edged with blades of obsidian: a flat club of wood, the flakes set along both its edges.
	"obsidian_sword": {
		"up": [
			".W.",
			"SwO",
			"QwO",
			".w.",
			"SwO",
			"QwO",
			".w.",
			"QwO",
			".d.",
			".g.",
		],
		"diagonal": [
			"......SW",
			".....QwO",
			"....SwO.",
			"...QwO..",
			"..SwO...",
			"..wO....",
			".d......",
			"g.......",
		],
		"toward": [
			".g.",
			".d.",
			"QwO",
			"SwO",
			".W.",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	# A sickle: a short handle and a flint blade hooked over to the tip, wider at the heel.
	"sickle": {
		"up": [
			".aAA.",
			"a..aA",
			"....A",
			"...aA",
			"..d..",
			"..w..",
			"..g..",
		],
		"diagonal": [
			"..aAA.",
			".a..aA",
			".....A",
			"...aA.",
			"..d...",
			".w....",
			"g.....",
		],
		"toward": [
			".g.",
			".d.",
			"aAA",
			"..A",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	"flint_spear": {
		"up": [
			".A.",
			"Aa.",
			".w.",
			".w.",
			".W.",
			".w.",
			".g.",
			".w.",
			".W.",
		],
		"diagonal": [
			".......A",
			"......Aa",
			".....w..",
			"....W...",
			"...w....",
			"..g.....",
			".w......",
			"W.......",
		],
		"toward": [
			".g.",
			".w.",
			".a.",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	# A fish spear: a long pole of a branch, three barbed prongs of bone lashed to its end with cord.
	"bone_leister": {
		"up": [
			"s.s.s",
			"s.s.s",
			"srsrs",
			".srs.",
			"..R..",
			"..w..",
			"..W..",
			"..w..",
			"..w..",
			"..W..",
			"..w..",
			"..g..",
			"..w..",
			"..W..",
		],
		"diagonal": [
			"......s..s",
			".......ss.",
			".....s.rrs",
			"......srs.",
			"......Rs..",
			".....w....",
			"....W.....",
			"...w......",
			"..w.......",
			".g........",
			"w.........",
		],
		"toward": [
			".w.",
			".g.",
			".w.",
			".W.",
			"srs",
			"s.s",
		],
		# Level from the side: its head is too wide to be carried up by the face.
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	"fishing_rod": {
		"up": [
			".Wr",
			".wr",
			".wr",
			".w.",
			".w.",
			".w.",
			".W.",
			".g.",
		],
		"diagonal": [
			"......Wr",
			".....w.r",
			"....w..r",
			"...w....",
			"..W.....",
			".w......",
			"g.......",
		],
		"toward": [
			".g.",
			".w.",
			".W.",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	# A cast net gathered in the hand: folds of linen hanging from it, the pebbles of its rim at their ends.
	"fishing_net": {
		"up": [
			"q.a.q",
			"rsRsr",
			"sRrsR",
			"rsRrs",
			".sRs.",
			".rsr.",
			"..g..",
		],
		"diagonal": [
			"...q.a.",
			"...sRrq",
			"..srsR.",
			".rsRrsa",
			".Rrsr..",
			".gR....",
		],
		"toward": [
			".g.",
			"rsr",
			"sRs",
			"rsR",
			"qaq",
		],
		"carry": {"front": 4, "side": 4, "back": 4},
	},
	# An insect net: a pole with a willow hoop at its end, a pale bag of cord in it.
	"net": {
		"up": [
			".ddd.",
			"dsrsd",
			"drsrd",
			".dsd.",
			"..w..",
			"..w..",
			"..w..",
			"..W..",
			"..w..",
			"..g..",
		],
		"diagonal": [
			".....dd.",
			"....dssd",
			"....dsrd",
			"....ddd.",
			"...w....",
			"..w.....",
			".W......",
			"g.......",
		],
		"toward": [
			".g.",
			".w.",
			"ddd",
			"dsd",
			"ddd",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	# An ice pick: a heavy pole with a stone chisel lashed to its end.
	"ice_pick": {
		"up": [
			".A.",
			"qaA",
			"qaA",
			".r.",
			".w.",
			".w.",
			".W.",
			".w.",
			".w.",
			".W.",
			".g.",
		],
		"diagonal": [
			"......A",
			".....aA",
			"....qa.",
			"...r...",
			"..W....",
			".w.....",
			"g......",
		],
		"toward": [
			".g.",
			".w.",
			".W.",
			"qaA",
			".A.",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	# An ice auger: a copper screw on a shaft with a crank handle by the grip.
	"ice_auger": {
		"up": [
			".N.",
			"nN.",
			".Nn",
			"nN.",
			".Nn",
			"nN.",
			".o.",
			".w.",
			".w.",
			"dwd",
			".g.",
		],
		"diagonal": [
			".....nN",
			"....nNn",
			"...nNn.",
			"...oN..",
			"..w....",
			"dw.....",
			"g.d....",
		],
		"toward": [
			".g.",
			"dwd",
			".o.",
			"nNn",
			".N.",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	# A winter rod: short, its line on a little reel.
	"winter_rod": {
		"up": [
			".Wr",
			".wr",
			".wr",
			"dW.",
			".g.",
		],
		"diagonal": [
			"....Wr",
			"...w.r",
			"..w..r",
			".dW...",
			"g.....",
		],
		"toward": [
			".g.",
			"dW.",
			".w.",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	"cord_sling": {
		"up": [
			".rR",
			".r.",
			".r.",
			".g.",
		],
		"diagonal": [
			"..rR",
			".r..",
			"g...",
		],
		"toward": [
			".g.",
			".r.",
			"rR.",
		],
		"carry": {"front": 0, "side": 0, "back": 0},
	},
	"wooden_bow": {
		"up": [
			".w..",
			"w.r.",
			"w..r",
			"g..r",
			"w..r",
			"w.r.",
			".w..",
		],
		"diagonal": [
			"..ww.",
			".w..r",
			"g..r.",
			"w.r..",
			".r...",
		],
		"toward": [
			"wgw",
			".r.",
		],
		"carry": {"front": 0, "side": 0, "back": 0},
	},
	"scythe": {
		"up": [
			"daaAA..",
			"w..qaAA",
			"w....qA",
			"w.....A",
			"w......",
			"W......",
			"wd.....",
			"w......",
			"W......",
			"w......",
			"w......",
			"d......",
			"g......",
		],
		"diagonal": [
			"........da...",
			".......w..aA.",
			"......W....aA",
			".....w......A",
			"....wd......A",
			"...w.........",
			"..W..........",
			".d...........",
			"g............",
		],
		"toward": [
			"g.....",
			"w.....",
			"W.....",
			"w.....",
			"daaAA.",
			"...aAA",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
		# From behind it is carried with its blade inwards: outwards it does not fit into the frame.
		"inwards": true,
	},
	# Carried upright, the flame on top; its brightest pixel is where the game lights it.
	# A rope with a grappling hook (tools/grapple): the cord coiled in the hand, the copper hook's three claws on top.
	"grapple_coil": {
		"up": [
			"o.n.o",
			".nNn.",
			"..n..",
			".rRr.",
			"r...R",
			"R...r",
			".rgR.",
		],
		"diagonal": [
			"...o.o",
			"....nN",
			"..rRn.",
			".r..R.",
			".R..r.",
			"g.rR..",
		],
		"toward": [
			".rRr.",
			"r.g.R",
			".RrR.",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	# A long rope with an iron hook (tools/long_rope): the same coil, fuller, the hook's three claws of iron on top.
	"long_rope_coil": {
		"up": [
			"J.J.J",
			".jJj.",
			"..j..",
			".rRr.",
			"rRrRr",
			"R...R",
			"rRrRr",
			".rgR.",
		],
		"diagonal": [
			"...J.J",
			"....jJ",
			".rRrj.",
			"rR.rR.",
			"R..Rr.",
			"g.rRr.",
			".Rr...",
		],
		"toward": [
			".rRr.",
			"rRgRr",
			"r.r.R",
			".RrR.",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	# The rope of a zip line (tools/zip_line): a wide coil in the hand, the roller's copper wheel on its end.
	"zip_rope_coil": {
		"up": [
			".nN..",
			".nn..",
			"..r..",
			".RrR.",
			"rR.Rr",
			"Rr.rR",
			"rR.Rr",
			".rgR.",
		],
		"diagonal": [
			"....nN",
			"....nn",
			".rRrR.",
			"rR.rR.",
			"R..Rr.",
			"g.rRr.",
			".Rr...",
		],
		"toward": [
			".rRr.",
			"rRgRr",
			"R.n.R",
			".RrR.",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	# The reel of a kite's cord (tools/kite): a short stick with the cord wound round its middle; the kite
	# itself flies on the cord from it (KiteView).
	"kite_reel": {
		"up": [
			".w.",
			"sss",
			"rRr",
			"sss",
			".w.",
			".g.",
		],
		"diagonal": [
			"...w",
			"..ss",
			".sRs",
			"ss..",
			"g...",
		],
		"toward": [
			".g.",
			"sRs",
			".w.",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	# A corked bottle with a note in it, upright in the hand round its middle, as long as its model (VoxelBottleArt):
	# thrown into the sea, it flies out of the hand no bigger than it was in it (Player.throw).
	"message_bottle": {
		"up": [
			".C.",
			".t.",
			".t.",
			"vtT",
			"vcT",
			"vgT",
			"vcT",
			"vcT",
			"vtT",
		],
		"diagonal": [
			"......C",
			".....t.",
			"...vtT.",
			"..vcT..",
			".vgT...",
			".vT....",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
	"torch": {
		"up": [
			".F.",
			"fFf",
			"efe",
			"kek",
			".k.",
			".w.",
			".W.",
			".w.",
			".g.",
		],
		"diagonal": [
			"....F",
			"...fF",
			"..kef",
			".kk..",
			".W...",
			"w....",
			"g....",
		],
		"toward": [
			".g.",
			".w.",
			"kek",
			"efe",
			".F.",
		],
		"carry": {"front": 7, "side": 1, "back": 1},
	},
}


## Sheets drawn as another tool with some colours swapped: name -> [a key of SHAPES,
## {letter: letter}] (a stone sword, wooden heads of a pickaxe and a scythe, copper tools).
const RECOLOURED := {
	"small_fishing_net": ["fishing_net", {"s": "r", "r": "m"}],
	"big_fishing_net": ["fishing_net", {"s": "W", "r": "w", "R": "d"}],
	"stone_sword": ["sword", {"P": "A", "p": "a"}],
	"copper_knife": ["flint_knife", {"A": "N", "a": "n"}],
	"obsidian_knife": ["flint_knife", {"A": "S", "a": "O"}],
	"tar_torch": ["torch", {}],
	"sulfur_torch": ["torch", {"F": "D", "f": "V", "e": "U"}],
	"leather_sling": ["cord_sling", {"r": "n", "R": "o"}],
	"composite_bow": ["wooden_bow", {"w": "k", "W": "k", "g": "P"}],
	"bronze_spear": ["flint_spear", {"A": "Z", "a": "z"}],
	"iron_spear": ["flint_spear", {"A": "J", "a": "j"}],
	"bronze_knife": ["flint_knife", {"A": "Z", "a": "z"}],
	"iron_knife": ["flint_knife", {"A": "J", "a": "j"}],
	"steel_knife": ["flint_knife", {"A": "Y", "a": "y"}],
	"ivory_knife": ["flint_knife", {"A": "Y", "a": "y", "d": "i", "w": "h", "W": "H", "g": "i"}],
	"ivory_axe": ["axe", {"q": "X", "a": "y", "A": "Y", "d": "i", "w": "h", "W": "H", "g": "i"}],
	"ivory_pickaxe": ["pickaxe", {"q": "X", "a": "y", "A": "Y", "d": "i", "w": "h", "W": "H", "g": "i"}],
	"ivory_shovel": ["shovel", {"m": "X", "p": "y", "P": "Y", "d": "i", "w": "h", "W": "H", "g": "i"}],
	"ivory_sword": ["sword", {"P": "Y", "p": "y", "d": "i", "w": "h", "W": "H", "g": "i"}],
	"copper_sickle": ["sickle", {"A": "N", "a": "n"}],
	"iron_sickle": ["sickle", {"A": "J", "a": "j"}],
	"wooden_pickaxe": ["pickaxe", {"q": "R", "a": "m", "A": "p"}],
	"wooden_scythe": ["scythe", {"q": "R", "a": "m", "A": "p"}],
	"copper_axe": ["axe", {"q": "o", "a": "n", "A": "N"}],
	"copper_pickaxe": ["pickaxe", {"q": "o", "a": "n", "A": "N"}],
	"copper_shovel": ["shovel", {"m": "o", "p": "n", "P": "N"}],
	"copper_sword": ["sword", {"P": "N", "p": "n"}],
	"copper_scythe": ["scythe", {"q": "o", "a": "n", "A": "N"}],
	"bronze_axe": ["axe", {"q": "b", "a": "z", "A": "Z"}],
	"bronze_pickaxe": ["pickaxe", {"q": "b", "a": "z", "A": "Z"}],
	"bronze_shovel": ["shovel", {"m": "b", "p": "z", "P": "Z"}],
	"bronze_sword": ["sword", {"P": "Z", "p": "z"}],
	"bronze_scythe": ["scythe", {"q": "b", "a": "z", "A": "Z"}],
	"iron_axe": ["axe", {"q": "x", "a": "j", "A": "J"}],
	"iron_pickaxe": ["pickaxe", {"q": "x", "a": "j", "A": "J"}],
	"iron_shovel": ["shovel", {"m": "x", "p": "j", "P": "J"}],
	"iron_sword": ["sword", {"P": "J", "p": "j"}],
	"iron_scythe": ["scythe", {"q": "x", "a": "j", "A": "J"}],
	"steel_axe": ["axe", {"q": "X", "a": "y", "A": "Y"}],
	"steel_pickaxe": ["pickaxe", {"q": "X", "a": "y", "A": "Y"}],
	"steel_shovel": ["shovel", {"m": "X", "p": "y", "P": "Y"}],
	"steel_sword": ["sword", {"P": "Y", "p": "y"}],
	"steel_scythe": ["scythe", {"q": "X", "a": "y", "A": "Y"}],
}


## The sheet of tool `sprite` (a key of SHAPES or RECOLOURED) with the frames of work `anim` (a key
## of player.yaml `works`).
static func sheet(sprite: String, anim: String) -> Image:
	var swap: Dictionary = RECOLOURED[sprite][1] if RECOLOURED.has(sprite) else {}
	var shape: Dictionary = SHAPES[RECOLOURED[sprite][0]] if RECOLOURED.has(sprite) else SHAPES[sprite]
	var dirs: Array = Figure.data().directions
	var cell := Vector2i(Figure.data().held.cell[0], Figure.data().held.cell[1])
	var grip := Vector2i(Figure.data().held.grip[0], Figure.data().held.grip[1])
	var cols: Array = [-1]
	if Figure.data().works.has(anim):
		cols.append_array(Figure.data().works[anim].columns)
	var img := Image.create_empty(cell.x * cols.size(), cell.y * dirs.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for row in dirs.size():
		var dir: String = dirs[row]
		var flipped := PlayerArt.MIRROR.has(dir)
		var drawn: String = PlayerArt.MIRROR.get(dir, dir)
		var view: String = PlayerArt.VIEW[drawn]
		for i in cols.size():
			var angle: int = shape.carry[view]
			var ccw: bool = view == "back" and shape.get("inwards", false)
			var slide := 0
			var f := {}
			if cols[i] >= 0:
				f = PlayerArt.pose(drawn, PlayerArt.column(cols[i]))
				if f.a >= 0:
					angle = f.a
					ccw = f.ccw
					slide = f.slide
			elif flipped and view != "side":
				# Carried, a thing stays in the right hand as the figure turns: in a mirrored direction it is drawn as in
				# the left one, flipped.
				angle = PlayerArt.mirrored(angle)
				ccw = not ccw if shape.has("inwards") else ccw
			var r := Rect2i(Vector2i(i, row) * cell, cell)
			var pixels := {}
			if f.has("bow"):
				for p: Vector2i in f.bow:
					pixels[p - f.at] = f.bow[p]
			elif f.has("mow"):
				pixels = mown(shape, angle, view == "back")
			else:
				pixels = turned(shape, angle, ccw, slide)
			for p: Vector2i in pixels:
				var at: Vector2i = r.position + grip + p
				if r.has_point(at):
					img.set_pixelv(at, Color.html(INK[swap.get(pixels[p], pixels[p])]))
				elif f.has("mow") or shape.has("inwards"):
					push_error("a scythe is cut: %s, row %d, column %d" % [sprite, row, cols[i]])
			if flipped:
				var part := img.get_region(r)
				part.flip_x()
				img.blit_rect(part, Rect2i(Vector2i.ZERO, cell), r.position)
	return img


## The pixels of a scythe mowing, pointing way `angle`: held out to the left (6) or the right (2) its snath rises four
## pixels to the far end, so the blade hanging from there stands over the ground whole; past the front (TOWARD) it is
## foreshortened, a row of the snath left out, pointing away from the viewer when `away`. So it fits into the frame.
static func mown(shape: Dictionary, angle: int, away: bool) -> Dictionary:
	var out := {}
	if angle == PlayerArt.TOWARD:
		var front := turned(shape, angle, false)
		for p: Vector2i in front:
			if p.y != 2:
				var q := Vector2i(p.x, p.y - int(p.y > 2))
				out[-q if away else q] = front[p]
		return out
	var side := 1 if angle == 2 else -1
	var level := turned(shape, angle, angle == 6, 3)
	var far := 1
	for p: Vector2i in level:
		far = maxi(far, side * p.x)
	for p: Vector2i in level:
		out[p - Vector2i(0, 4 if p.y > 1 else roundi(side * p.x * 4.0 / far))] = level[p]
	return out


## The pixels of a tool pointing way `angle` (0 up, clockwise by eighths, or
## PlayerArt.TOWARD: at the ground in front, towards the viewer, foreshortened, or
## PlayerArt.LOW, LOW_LEFT: right or left and down about 30 degrees),
## mirrored along its length when `ccw`, held `slide` pixels up its length from the grip
## (its head nearer the hand, the end of its shaft past it; at most as far as leaves
## SLIDE_LEFT of it beyond the hand, none for a short thing): {offset from the grip: letter}.
static func turned(shape: Dictionary, angle: int, ccw: bool, slide := 0) -> Dictionary:
	if angle == PlayerArt.TOWARD:
		return _pixels(shape.toward, ccw, 0, false, slide, true)
	if angle == PlayerArt.LOW or angle == PlayerArt.LOW_LEFT:
		return _low(shape.up, ccw, angle == PlayerArt.LOW_LEFT, slide)
	return _pixels(shape.up if angle % 2 == 0 else shape.diagonal, ccw, angle / 2, angle % 2 == 1, slide, false)


## The thing drawn up (`rows`) laid pointing right and down about 30 degrees (left and
## down when `left`): along a line two pixels across for each one down, flat at the hand,
## its edge below (above when `ccw`), held `slide` pixels up its length as _pixels holds it.
static func _low(rows: Array, ccw: bool, left: bool, slide: int) -> Dictionary:
	var grip := Vector2i.ZERO
	var reach := 0
	for y in rows.size():
		var x: int = rows[y].find("g")
		if x >= 0:
			grip = Vector2i(x, y)
	for y in rows.size():
		if rows[y].replace(".", "") != "":
			reach = maxi(reach, absi(y - grip.y))
	slide = clampi(slide, 0, maxi(0, reach - SLIDE_LEFT))
	var out := {}
	for y in rows.size():
		for x in rows[y].length():
			var c: String = rows[y][x]
			if c == ".":
				continue
			# Along the length from the hand (towards the head) and across it (the edge's side).
			var along: int = grip.y - y - slide
			var across: int = (grip.x - x) if ccw else (x - grip.x)
			var drop: int = signi(along) * ((absi(along) - 1) / 2) if along != 0 else 0
			var p := Vector2i(along, drop + across)
			if left:
				p.x = -p.x
			out[p] = c
	return out


static func _pixels(rows: Array, ccw: bool, turns: int, diagonal: bool, slide: int, toward: bool) -> Dictionary:
	var grip := Vector2i.ZERO
	for y in rows.size():
		var x: int = rows[y].find("g")
		if x >= 0:
			grip = Vector2i(x, y)
	# How far the thing reaches past the hand, in rows: the most a hold up it may take.
	var reach := 0
	for y in rows.size():
		if rows[y].replace(".", "") != "":
			reach = maxi(reach, absi(y - grip.y))
	slide = clampi(slide, 0, maxi(0, reach - SLIDE_LEFT))
	# Up its length: towards its head, the first rows (the last ones pointing at the viewer).
	var up := Vector2i(0, slide if toward else -slide)
	if diagonal:
		up = Vector2i(slide, -slide)
	var out := {}
	for y in rows.size():
		for x in rows[y].length():
			var c: String = rows[y][x]
			if c == ".":
				continue
			var p := Vector2i(x, y) - grip - up
			if ccw:
				p = Vector2i(-p.y, -p.x) if diagonal else Vector2i(-p.x, p.y)
			for k in turns:
				p = Vector2i(-p.y, p.x)
			out[p] = c
	return out
