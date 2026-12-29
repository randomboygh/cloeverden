extends RefCounted
## How the person moves: every frame of player.yaml's `animations` as a pose PlayerArt puts together of the head, the
## trunk, the feet and two hands set at points. No frame is drawn for a thing held: a tool is one picture turned round the
## hand (ToolArt), so a new one needs no movement of its own. The user's picks of 2026-12-27: a few poses shared by all
## things, two blows (CHOP over the head, SLASH round the body) taken in turn at random by tools and blades alike.
##
## A frame is a dictionary, all of it but the hands may be left out:
##   r, l: the right and the left hand, [x, y, front]: the top left pixel of its 2x2 block in the figure's 13x16 box and
##     1 when it is before the body, 0 behind it; left out they hang (REST);
##   legs: "stand", "a", "b" (a foot off the ground: gone from sight), "pass", "sit" (on the ground, PlayerArt.SEAT lower), "bench" (in a boat); up: the body lifted; nod: the head
##     down; lean, trunk: the head and the trunk moved sideways over feet that stay; shut: the eyes;
##   fold: rows of the trunk folded away in a squat; hop: the whole body off the ground; feet: [[column, width, far], ...] of feet set
##     anywhere else (in a dance);
##   work: the right hand works: its thing points way `a` (eighths clockwise from up, ToolArt's TOWARD, LOW, LOW_LEFT;
##     -1: as carried), `ccw` with its edge the other way round, held `slide` pixels up its length, at pixel `at` when not
##     by the hand; `two`: the other hand is on the same thing and shows none of its own; `bare`: the hands show nothing; `free`: the right one shows
##     nothing (what it holds is put away while it waves);
##   guard: the left hand holds a shield up before the body (ShieldArt), whichever way the figure is turned;
##   bow: {pixel: letter of ToolArt.INK} of the bow as this frame bends it;
##   mow: the thing is a scythe held level (ToolArt.mown);
##   oar: [{pixel: letter of PlayerArt.INK}, front]: a thing drawn in the frame: the raft's oar, an instrument;
##   head: [direction, mirrored] of a head turned another way than the body.
## Of an arm only the hand is ever drawn (the user's rule, 2026-12-27).
## Directions are s, se, e, ne, n; the west ones are these mirrored. Not loaded by the game: tools/art/make_sprites.gd.

const TOWARD := 8
const LOW := 9
const LOW_LEFT := 10

## Where the hands hang.
const REST := {
	"s": [[1, 11, 1], [10, 11, 1]], "se": [[1, 11, 1], [9, 11, 0]], "e": [[5, 11, 1], [7, 11, 0]],
	"ne": [[10, 11, 1], [3, 11, 0]], "n": [[10, 11, 1], [1, 11, 1]],
}
## A blow from over the head down in front: [hand, way of the thing, up, nod, lean, trunk]. The strike is on the fourth of
## the six frames, half the swing as in the rules; the fifth is the fourth held.
const CHOP := {
	"s": [[[-1, 8, 1], 0, 0, 0, 0, 0], [[-1, 5, 1], 0, 1, 0, -1, 0], [[3, -2, 1], 0, 1, 0, 0, 0], [[2, 10, 1], TOWARD, 0, 1, 0, 0], [[1, 10, 1], 7, 0, 0, 0, 0]],
	"se": [[[-1, 8, 1], 7, 0, 0, 0, 0], [[-1, 5, 1], 7, 1, 0, -1, 0], [[4, -2, 1], 0, 1, 0, 0, 0], [[9, 10, 1], 2, 0, 1, 0, 1], [[1, 10, 1], 7, 0, 0, 0, 0]],
	"e": [[[0, 9, 1], 7, 0, 0, 0, 0], [[-1, 5, 1], 7, 1, 0, -1, -1], [[4, -2, 1], 0, 1, 0, 0, 0], [[11, 9, 1], 2, 0, 1, 1, 1], [[8, 11, 1], 2, 0, 0, 0, 0]],
	"ne": [[[12, 9, 0], 1, 0, 0, 0, 0], [[12, 6, 0], 1, 1, 0, 0, 0], [[7, -2, 0], 0, 1, 0, 0, 0], [[11, 8, 0], 2, 0, 1, 1, 1], [[10, 11, 1], 1, 0, 0, 0, 0]],
	"n": [[[12, 9, 0], 1, 0, 0, 0, 0], [[12, 5, 0], 1, 1, 0, 0, 0], [[6, -2, 0], 0, 1, 0, 0, 0], [[11, 6, 0], 1, 0, 1, 0, 0], [[10, 11, 1], 1, 0, 0, 0, 0]],
}
## A blow round the body, the thing's edge first (`ccw`), from the side along the body: as CHOP.
const SLASH := {
	"s": [[[-1, 9, 1], 7, 0, 0, 0, 0], [[-2, 7, 1], 7, 0, 0, -1, 0], [[-1, 10, 1], 6, 0, 0, -1, 0], [[9, 10, 1], 2, 0, 1, 1, 0], [[11, 9, 1], 1, 0, 1, 0, 0], [[4, 11, 1], 2, 0, 0, 0, 0]],
	"se": [[[-1, 9, 1], 7, 0, 0, 0, 0], [[-2, 7, 1], 7, 0, 0, -1, 0], [[-1, 10, 1], 6, 0, 0, -1, 0], [[10, 9, 1], 2, 0, 1, 0, 1], [[11, 8, 1], 1, 0, 1, 0, 1], [[5, 11, 1], 2, 0, 0, 0, 0]],
	"e": [[[0, 10, 1], 7, 0, 0, 0, 0], [[-2, 10, 1], 6, 0, 0, -1, -1], [[3, 10, 1], TOWARD, 0, 1, 0, 0], [[11, 10, 1], 2, 0, 1, 1, 1], [[11, 9, 1], 1, 0, 1, 1, 1], [[8, 11, 1], 2, 0, 0, 0, 0]],
	"ne": [[[12, 9, 1], 1, 0, 0, 0, 0], [[12, 9, 1], 2, 0, 0, 1, 0], [[12, 8, 1], 3, 0, 0, 1, 0], [[0, 6, 0], 7, 0, 1, -1, 0], [[0, 7, 0], 7, 0, 1, -1, 0], [[10, 11, 1], 1, 0, 0, 0, 0]],
	"n": [[[12, 9, 1], 1, 0, 0, 0, 0], [[12, 9, 1], 2, 0, 0, 1, 0], [[12, 8, 1], 3, 0, 0, 1, 0], [[0, 7, 0], 7, 0, 1, -1, 0], [[0, 8, 0], 7, 0, 1, -1, 0], [[10, 11, 1], 1, 0, 0, 0, 0]],
}
## The scythe's six frames in the directions towards the viewer (the others mirrored): [its way, the grip's column, the lean].
const MOW := [[6, 3, 0], [6, 2, -1], [TOWARD, 1, -1], [TOWARD, 8, 1], [2, 10, 1], [2, 9, 0]]
## The rod held out over the water: [hand, way].
const ROD := {"s": [[8, 10, 1], LOW], "se": [[9, 10, 1], LOW], "e": [[10, 10, 1], 1], "ne": [[11, 9, 0], 1], "n": [[10, 7, 0], 0]}
## A fish spear thrust with both hands: [right hand, left hand, way, slide] of its four frames: held back, raised, down into
## the water, lifted out.
const THRUST := {
	"s": [[[0, 9, 1], [10, 11, 1], 5, 3], [[1, 6, 1], [10, 10, 1], 4, 5], [[1, 10, 1], [5, 9, 1], 5, 3], [[2, 10, 1], [10, 11, 1], 6, 3]],
	"se": [[[6, 10, 1], [9, 11, 0], 2, 5], [[11, 5, 1], [9, 9, 0], 3, 4], [[7, 11, 1], [4, 11, 1], 3, 3], [[5, 10, 1], [8, 11, 1], 2, 4]],
	"e": [[[6, 10, 1], [8, 11, 0], 2, 5], [[11, 5, 1], [8, 9, 0], 3, 4], [[9, 11, 1], [6, 11, 1], 3, 3], [[8, 10, 1], [5, 11, 1], 2, 4]],
	"ne": [[[11, 10, 0], [3, 11, 0], 1, 3], [[11, 7, 0], [3, 10, 0], 1, 6], [[11, 8, 0], [8, 9, 0], 1, 1], [[10, 10, 0], [3, 11, 0], 1, 4]],
	"n": [[[11, 10, 0], [1, 11, 1], 0, 3], [[11, 7, 0], [1, 10, 1], 0, 6], [[9, 7, 0], [6, 7, 0], 1, 0], [[10, 9, 0], [1, 11, 1], 1, 3]],
}
## The hand at the mouth, and how far aside of it what is eaten is held.
const MOUTH := {"s": [[2, 10, 1], 4], "se": [[3, 10, 1], 4], "e": [[6, 10, 1], 4], "ne": [[9, 10, 0], 1], "n": [[9, 10, 0], -3]}
## The hand behind a raised shield: the middle of the shield.
const GUARD := {"s": [7, 11, 1], "se": [10, 11, 1], "e": [12, 11, 1], "ne": [11, 9, 0], "n": [4, 9, 0]}
## The hand on the ground, gathering or setting down.
const GRAB := {"s": [3, 12, 1], "se": [7, 12, 1], "e": [10, 12, 1], "ne": [10, 12, 0], "n": [10, 12, 0]}
## Where a bow's grip is and the way it points, the height foreshortened when it points at the viewer or away.
const BOWS := {"s": [6, 14, 0.0, 1.0], "se": [12, 13, 0.75, 0.75], "e": [13, 10, 1.0, 0.0], "ne": [13, 3, 0.75, -0.75], "n": [6, -3, 0.0, -1.0]}
const BOW_RADIUS := 5.6
## How far the foot of one astride a horse hangs under the seat: as short as the figure's feet are (the user's word).
const RIDE_LEG := 1
## The hands of the swim's six frames: right and left; from the side the near and the far one.
const SWIM := [[[4, 10], [7, 10]], [[1, 10], [10, 10]], [[0, 10], [11, 10]], [[0, 12], [11, 12]], [[2, 12], [9, 12]], [[4, 10], [7, 10]]]
const SWIM_SIDE := [[[10, 9], [9, 9]], [[11, 10], [10, 10]], [[9, 11], [8, 11]], [[5, 12], [4, 12]], [[3, 11], [2, 11]], [[7, 10], [6, 10]]]
## The ways the head turns to say no, one side and the other: [direction, mirrored].
const TURNS := {
	"s": [["se", false], ["se", true]], "se": [["e", false], ["s", false]], "e": [["se", false], ["ne", false]],
	"ne": [["n", false], ["e", false]], "n": [["ne", false], ["ne", true]],
}
## Instruments: by direction the right hand in each of the two frames, the left hand in each, where the instrument's
## picture is, its rows (one picture, or one a frame) and whether it is before the body. The user's pick of 2026-12-14.
const PIPE := ["!", "!", "!", "!", "$"]
const PIPE_TURNED := ["!..", "!..", ".!.", ".!.", "..$"]
const DRUM := [".!!.", "!??!", "!?^!", ".!!."]
const LYRE := ["&&&&&", "!~*~!", "!~*~!", "!~*~!", "!~*~!", "$&&&$", ".***."]
const KALIMBA := ["~$~$", "~~~~", "&!&&", "$$$*"]
const PLAY := {
	"play_pipe": {
		"s": [[4, 10, 1], [4, 11, 1], [7, 11, 1], [7, 10, 1], [6, 9], PIPE],
		"se": [[5, 10, 1], [5, 11, 1], [8, 11, 1], [8, 10, 1], [8, 9], PIPE_TURNED],
		"e": [[8, 10, 1], [8, 11, 1], [6, 11, 0], [6, 11, 0], [10, 8], PIPE_TURNED],
		"ne": [[10, 10, 0], [10, 11, 0], [3, 11, 0], [3, 11, 0]],
		"n": [[10, 10, 0], [10, 11, 0], [1, 10, 0], [1, 11, 0]],
	},
	"play_drum": {
		"s": [[2, 10, 1], [5, 10, 1], [10, 11, 1], [10, 11, 1], [7, 9], DRUM],
		"se": [[2, 10, 1], [6, 10, 1], [10, 11, 1], [10, 11, 1], [8, 9], DRUM],
		"e": [[5, 10, 1], [8, 10, 1], [7, 12, 0], [7, 12, 0], [10, 9], ["!.", "?!", "?!", "!."]],
		"ne": [[11, 9, 0], [10, 11, 0], [3, 11, 0], [3, 11, 0], [9, 9], DRUM, false],
		"n": [[11, 9, 0], [10, 11, 0], [1, 11, 1], [1, 11, 1], [9, 9], DRUM, false],
	},
	"play_gusli": {
		"s": [[4, 11, 1], [3, 11, 1], [8, 11, 1], [9, 11, 1], [1, 10], [".........!", "!~&~&~&~&!", ".********.", "..!!!!!!.."]],
		"se": [[5, 11, 1], [4, 11, 1], [8, 11, 1], [9, 11, 1], [3, 10], ["........!", "&~&~&~&~!", "********.", ".!!!!!!.."]],
		"e": [[6, 11, 1], [7, 11, 1], [8, 11, 0], [8, 11, 0], [8, 10], ["...!", "~&~!", "***."]],
		"ne": [[10, 11, 0], [10, 10, 0], [3, 11, 0], [3, 11, 0]],
		"n": [[10, 11, 0], [10, 10, 0], [1, 11, 0], [1, 11, 0]],
	},
	"play_flute": {
		"s": [[0, 9, 1], [1, 9, 1], [4, 9, 1], [4, 9, 1], [-1, 9], ["$*??*??*?$"]],
		"se": [[2, 11, 1], [3, 10, 1], [6, 9, 1], [6, 9, 1], [1, 9], ["......?*?$", "...?*?....", "$??......."]],
		"e": [[11, 10, 1], [12, 11, 1], [9, 10, 0], [9, 10, 0], [9, 8], ["$?....", "..*...", "...?..", "....?.", ".....$"]],
		"ne": [[12, 9, 0], [11, 9, 0], [3, 11, 0], [3, 11, 0], [9, 9], ["*??*??$"], false],
		"n": [[12, 9, 0], [11, 9, 0], [1, 11, 1], [1, 11, 1], [9, 9], ["*??*??$"], false],
	},
	"play_kalimba": {
		"s": [[3, 11, 1], [3, 12, 1], [8, 12, 1], [8, 11, 1], [4, 10], KALIMBA],
		"se": [[4, 11, 1], [4, 12, 1], [9, 12, 1], [9, 11, 1], [5, 10], KALIMBA],
		"e": [[7, 11, 1], [7, 12, 1], [8, 11, 0], [8, 11, 0], [8, 10], [".~~", "~&$", "&$*"]],
		"ne": [[10, 11, 0], [10, 10, 0], [3, 11, 0], [3, 11, 0]],
		"n": [[10, 11, 0], [10, 10, 0], [1, 10, 0], [1, 11, 0]],
	},
	"play_lyre": {
		"s": [[7, 11, 1], [6, 11, 1], [11, 11, 1], [11, 11, 1], [8, 7], LYRE],
		"se": [[7, 11, 1], [6, 11, 1], [11, 11, 1], [11, 11, 1], [8, 7], LYRE],
		"e": [[8, 10, 1], [8, 11, 1], [7, 12, 0], [7, 12, 0], [10, 8], ["&&&", "~*!", "~*!", "&&$", "**."]],
		"ne": [[10, 11, 0], [10, 10, 0], [2, 11, 0], [2, 11, 0], [-1, 7], LYRE, false],
		"n": [[10, 11, 0], [10, 10, 0], [1, 11, 0], [1, 11, 0], [-1, 7], LYRE, false],
	},
	"play_bells": {
		"s": [[2, 9, 1], [6, 9, 1], [10, 11, 1], [10, 11, 1], [3, 11], ["$&$&$&$&$", "(.(.(.(..", ").).).).."]],
		"se": [[3, 9, 1], [7, 9, 1], [10, 11, 1], [10, 11, 1], [4, 11], ["$&$&$&$&$", "(.(.(.(..", ").).)...."]],
		"e": [[7, 9, 1], [9, 9, 1], [7, 11, 0], [7, 11, 0], [8, 11], ["$&$&$", "(.(..", ").).."]],
		"ne": [[10, 9, 0], [10, 10, 0], [3, 11, 0], [3, 11, 0], [9, 12], ["$&$&$", "(.(..", ").).."], false],
		"n": [[10, 9, 0], [10, 10, 0], [1, 11, 1], [1, 11, 1]],
	},
}


## The frames of animation `name` in direction `dir`, one for each column it has of its own.
static func frames(name: String, dir: String) -> Array:
	match name:
		"idle":
			return [{}, {"shut": true}]
		"walk":
			return _walk(dir)
		"guard":
			return [_guard(dir)]
		"guard_walk":
			return ["a", "pass", "b"].map(func(legs: String) -> Dictionary:
				return _guard(dir).merged({"legs": legs, "up": int(legs == "pass")}))
		"jump":
			return _jump(dir)
		"swim":
			return _swim(dir)
		"chop":
			return _blow(dir, CHOP, false, 3)
		"slash":
			return _blow(dir, SLASH, true, 4)
		"rod":
			return [{"work": true, "r": ROD[dir][0], "a": ROD[dir][1]}]
		"thrust":
			return THRUST[dir].map(func(t: Array) -> Dictionary:
				return {"work": true, "r": t[0], "l": t[1], "a": t[2], "slide": t[3]})
		"dig":
			return _dig(dir)
		"reach":
			var g: Array = GRAB[dir]
			var d := 1 if dir in ["se", "e", "ne"] else 0
			return [{"work": true, "a": -1, "r": [g[0], g[1] - 2, g[2]]}, {"work": true, "a": -1, "r": g, "nod": 1, "lean": d, "trunk": d}]
		"mow":
			return _mow(dir)
		"aim":
			return _aim(dir)
		"eat":
			var m: Array = MOUTH[dir]
			var at := Vector2i(m[0][0] + m[1], m[0][1])
			return [{"work": true, "a": -1}, {"work": true, "a": -1, "r": m[0], "at": at},
				{"work": true, "a": -1, "r": m[0], "at": at, "nod": 1, "shut": true}, {"work": true, "a": -1, "r": m[0], "at": at, "shut": true}]
		"sleep":
			return [{"shut": true}]
		"sit":
			# The hands on the knees, off the ground.
			var knees: Array = REST[dir].map(func(h: Array) -> Array: return [h[0], h[1] - 1, h[2]])
			return [{"legs": "sit", "r": knees[0], "l": knees[1]}]
		"ride":
			return _ride(dir)
		"row":
			return _row(dir)
		"paddle":
			return _paddle(dir)
	if name.begins_with("dance_"):
		return _dance(name, dir)
	if PLAY.has(name):
		return _play(PLAY[name][dir])
	return _gesture(name, dir)


## The shield up; from the side the other hand is drawn back.
static func _guard(dir: String) -> Dictionary:
	var f := {"guard": true, "l": GUARD[dir]}
	if dir == "e":
		f.r = [2, 11, 1]
	return f


static func _hand(h: Array, dx: int, dy: int) -> Array:
	return [h[0] + dx, h[1] + dy, h[2]]


static func _walk(dir: String) -> Array:
	var r: Array = REST[dir][0]
	var l: Array = REST[dir][1]
	if dir == "e":
		return [{"legs": "a", "r": _hand(r, -1, 0), "l": _hand(l, 3, 0)}, {"legs": "pass", "up": 1},
			{"legs": "b", "r": _hand(r, 2, 0), "l": _hand(l, -2, 0)}]
	return [{"legs": "a", "r": _hand(r, 0, -1)}, {"legs": "pass", "up": 1}, {"legs": "b", "l": _hand(l, 0, -1)}]


## Rising and coming down: the arms out.
static func _jump(dir: String) -> Array:
	var out := []
	for lift: int in [3, 2]:
		var hands := []
		for h: Array in REST[dir]:
			hands.append(_hand(h, 0 if dir == "e" else (-1 if h[0] < 6 else 1), -lift))
		out.append({"r": hands[0], "l": hands[1], "legs": "a" if lift == 3 else "stand", "up": 0 if lift == 3 else 1})
	return out


static func _swim(dir: String) -> Array:
	var f := 0 if dir in ["n", "ne"] else 1
	return (SWIM_SIDE if dir == "e" else SWIM).map(func(h: Array) -> Dictionary:
		return {"r": h[0] + [f], "l": h[1] + [0 if dir == "e" else f]})


## A blow by its table; `strike`: the last frame of the strike.
static func _blow(dir: String, table: Dictionary, ccw: bool, strike: int) -> Array:
	var out := []
	for i in table[dir].size():
		var b: Array = table[dir][i]
		var l: Array = REST[dir][1]
		# The other hand goes against the blow, behind the body.
		var k := 0 if i == 0 or i > strike else (-1 if i < 3 else 1)
		if dir != "e":
			l = [l[0], l[1] + (1 if k < 0 and dir != "s" else 0) - (1 if k > 0 else 0), 0]
		out.append({"work": true, "r": b[0], "l": l, "a": b[1], "up": b[2], "nod": b[3], "lean": b[4], "trunk": b[5],
			"ccw": ccw and i >= 1 and i <= strike})
	return out


static func _dig(dir: String) -> Array:
	var x := -1 if dir == "s" else 13
	var out := []
	for s: Array in [[7, 4], [5, 4], [9, 4], [10, 4], [8, 7 if dir == "s" else 1]]:
		var up := 1 if s[0] == 5 else 0
		out.append({"work": true, "a": s[1], "slide": 5 if s[1] == 4 else 4, "up": up, "nod": 1 if s[0] >= 9 else 0,
			"r": [x - (1 if x > 6 else 0), s[0] + up, 1], "l": [1, 8, 0] if dir == "s" else REST[dir][1], "at": Vector2i(x, s[0])})
	return out


## The scythe round before the body: held out to one side, past the front foreshortened, out to the other.
static func _mow(dir: String) -> Array:
	var toward := dir in ["s", "se", "e"]
	var out := []
	for i in MOW.size():
		var a: int = MOW[i][0]
		var x: int = MOW[i][1]
		var k: int = MOW[i][2]
		if not toward:
			a = {6: 2, 2: 6}.get(a, a)
			x = 12 - x
			k = -k
		var f := {"work": true, "two": true, "mow": true, "a": a, "nod": int(i in [2, 3, 4]), "lean": k, "trunk": k}
		if a == TOWARD:
			f.at = Vector2i(x, 10 if toward else 14)
			f.r = [x if toward else x - 1, 10, int(toward)]
			f.l = [x + 2 if toward else x - 3, 10, int(toward)]
		else:
			var front := int(toward or i < 2)
			f.at = Vector2i(x, 11)
			f.r = [x - 1 if a == 6 else x, 10, front]
			f.l = [x + 3 if a == 6 else x - 4, 10, front]
		out.append(f)
	return out


## The bow drawn in three frames, loosed, lowered: a bent line with its string over the hand that draws it.
static func _aim(dir: String) -> Array:
	var b: Array = BOWS[dir]
	var grip := Vector2(b[0], b[1])
	var d := Vector2(b[2], b[3])
	var front := dir in ["s", "se", "e"]
	var limb := []
	for t in range(-68, 69, 4):
		var a := deg_to_rad(t)
		limb.append(grip - d * BOW_RADIUS * (1.0 - cos(a)) - d.orthogonal() * -1.0 * BOW_RADIUS * sin(a))
	var out := []
	for i in 5:
		var pull: float = [3.4, 4.6, 5.8, 3.4, 3.4][i]
		var nock := grip - d * pull
		var px := {}
		if i < 3:
			_line(px, limb[0], nock, "s")
			_line(px, nock, limb[-1], "s")
		else:
			_line(px, limb[0], limb[-1], "s")
		for k in limb.size():
			px[_whole(limb[k])] = "g" if absi(k - limb.size() / 2) < 3 else "W"
		if i < 3:
			_line(px, nock, grip + d, "w")
			px[_whole(grip + d * 2.0)] = "A"
		var h := nock - Vector2(0.5, 0.5) - d * float([1, 1, 1, 3, 2][i])
		if dir == "s":
			h = Vector2(5, [10, 9, 9, 10, 11][i])
		var l := grip - d - Vector2(0.5, 0.5)
		if dir == "e":
			l = Vector2(11, 9)
		out.append({"work": true, "two": true, "a": 0, "bow": px, "at": _whole(grip), "r": [roundi(h.x), roundi(h.y), int(front)],
			"l": [roundi(l.x), roundi(l.y), 0], "lean": -1 if i == 2 and dir in ["e", "se"] else 0})
	return out


static func _whole(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x), roundi(p.y))


static func _line(px: Dictionary, a: Vector2, b: Vector2, letter: String) -> void:
	var n := ceili(maxf(maxf(absf(b.x - a.x), absf(b.y - a.y)), 1.0))
	for i in n + 1:
		px[_whole(a.lerp(b, float(i) / n))] = letter


## Astride a horse, both hands on the reins before the body: sitting still, risen a pixel with its step, leaned into a gallop.
static func _ride(dir: String) -> Array:
	var hands: Array = {"s": [[4, 12, 0], [7, 12, 0]], "se": [[4, 12, 1], [9, 12, 1]], "e": [[9, 12, 1], [10, 12, 0]],
		"ne": [[10, 12, 0], [3, 12, 0]], "n": [[7, 12, 0], [4, 12, 0]]}[dir]
	var ahead := 1 if dir in ["se", "e", "ne"] else 0
	return [{"legs": "ride", "up": RIDE_LEG, "r": hands[0], "l": hands[1]},
		{"legs": "ride", "up": RIDE_LEG, "nod": 1, "lean": ahead, "trunk": ahead, "r": _hand(hands[0], ahead, 0), "l": _hand(hands[1], ahead, 0)}]


static func _row(dir: String) -> Array:
	var out := []
	for k in 3:
		if dir == "e":
			out.append({"legs": "bench", "r": [10 - k * 2, 9 + int(k == 1), 1], "l": [11 - k * 2, 8 + int(k == 1), 0]})
		else:
			var y := 9 + k if dir in ["s", "se"] else 11 - k
			out.append({"legs": "bench", "r": [0, y, 1], "l": [11, y, 1]})
	return out


## A stroke of the one oar on the right side, then one on the left.
static func _paddle(dir: String) -> Array:
	var out := []
	for i in 6:
		var right := i < 3
		var k := i % 3
		var side := (-1 if right else 13) if dir in ["s", "se"] else (13 if right else -1)
		var top := (9 if dir == "e" else 4) + k % 2
		if dir == "e":
			side = 11 - 3 * k
		var px := {}
		for y in range(top + 2, 13):
			px[Vector2i(side, y)] = "="
		for y in range(13, 16):
			for a in [-1, 0, 1]:
				px[Vector2i(side + a, y)] = "%"
		var f := 1 if dir != "e" or right else 0
		var l := [side + 2 if side < 6 else side - 3, 9, 0] if dir != "e" else [side - 1, 9, 0]
		out.append({"legs": "sit", "nod": int(k == 1), "bare": true, "r": [side - (1 if side > 6 else 0), (9 if dir == "e" else 6) + k % 2, f],
			"l": l, "oar": [px, f == 1]})
	return out


static func _play(p: Array) -> Array:
	var out := []
	for i in 2:
		var f := {"bare": true, "r": p[i], "l": p[2 + i]}
		if p.size() > 4:
			var px := {}
			for y in p[5].size():
				for x in p[5][y].length():
					if p[5][y][x] != ".":
						px[Vector2i(p[4][0] + x, p[4][1] + y)] = p[5][y][x]
			f.oar = [px, p.size() < 7]
		out.append(f)
	return out


static func _gesture(name: String, dir: String) -> Array:
	var out := []
	# Turned a little it is made as from the front, or from behind.
	var front := dir in ["s", "se"]
	var side := dir == "e"
	match name:
		"wave":
			for k in 2:
				out.append({"free": true, "r": [-1 - k, 2, 1] if front else ([3 - 2 * k, -1, 1] if side else [12 + k, 2, 1])})
		"nod":
			out.append({"nod": 1})
		"shake":
			out = [{"head": TURNS[dir][0]}, {"head": TURNS[dir][1]}]
		"point":
			for k in 2:
				out.append({"free": true, "r": [-2 - k if dir == "s" else 12 + k, 9, 1]})
		"beckon":
			for k in 2:
				out.append({"free": true, "r": [-2, 9 - 2 * k, 1] if front else [11 - 2 * k if side else 12, 9 - (1 if side else 2) * k, 1]})
		"bow":
			for k in 2:
				var f := {"shut": true, "nod": 1 + k, "lean": 1 if side else 0}
				if front:
					f.r = [4, 12, 1]
				out.append(f)
		"clap":
			for k in 2:
				if side:
					out.append({"bare": true, "r": [9, 9 + k, 1], "l": [10, 8 - k, 0]})
				else:
					out.append({"bare": true, "r": [4 - k, 10, 1] if front else [10 - k, 10, 0], "l": [6 + k, 10, 1] if front else [1 + k, 10, 0]})
	return out


## The dances. Turned a little they are danced as from the front, or from behind, where the hands beside the head are as near.
static func _dance(name: String, dir: String) -> Array:
	var side := dir == "e"
	match name:
		"dance_step":
			# Aside with the hands apart, a clap on the toes, aside the other way.
			var out := []
			for k: int in [-1, 1]:
				out.append({"bare": true, "lean": k, "trunk": k, "feet": [[3 if k < 0 else 5, 2, false], [6 if k < 0 else 8, 2, false]],
					"r": [k, 9, 1], "l": [11 + k, 9, 1]} if not side else {"bare": true, "lean": k, "trunk": k,
					"feet": [[3 if k < 0 else 4, 2, k > 0], [7 if k < 0 else 8, 2, k < 0]], "r": [2 + k, 9, 1], "l": [10 + k, 9, 0]})
			var clap := {"bare": true, "up": 1, "r": [9, 10, 1], "l": [10, 9, 0]}
			if not side:
				var near := int(dir in ["s", "se"])
				clap = {"bare": true, "up": 1, "r": [4 if near else 10, 11 if near else 10, near], "l": [6 if near else 1, 11 if near else 10, near]}
			out.insert(1, clap)
			return out
		"dance_squat":
			# The arms crossed on the chest; down, a foot kicked out on either side (from the side ahead), up off the ground.
			var near := int(dir in ["s", "se"])
			var chest := [[7, 10, 1], [8, 9, 0]] if side else ([[4, 10, 1], [7, 10, 1]] if near else [[10, 9, 0], [1, 9, 0]])
			var down := {"bare": true, "fold": 2, "r": chest[0], "l": chest[1]}
			var kicks := [[[7, 2, false], [0, 4, false]], [[4, 2, false], [9, 4, false]]]
			if side:
				kicks = [[[5, 2, true], [9, 4, false]], [[5, 2, false], [9, 4, true]]]
			var out := [down]
			for k in 2:
				var tilt := -1 if side else 1 - 2 * k
				out.append(down.merged({"fold": 1, "feet": kicks[k], "lean": tilt, "trunk": 0}, true))
			out.append({"bare": true, "hop": 2, "r": [1, 0, 1] if side else [-1, 3, 1], "l": [10, 0, 0] if side else [12, 3, 1]})
			return out
		"dance_spin":
			return [{"bare": true, "r": [0, 9, 1] if side else [-1, 9, 1], "l": [11, 9, 0] if side else [12, 9, 1]},
				{"bare": true, "up": 1, "r": [1, 1, 1] if side else [-1, 3, 1], "l": [10, 1, 0] if side else [12, 3, 1]}]
		_:
			# The hands over the head, swayed like grass, the eyes shut.
			if side:
				return [{"bare": true, "shut": true, "lean": -1, "trunk": -1, "r": [-1, 2, 1], "l": [3, -1, 0]},
					{"bare": true, "up": 1, "r": [3, -1, 1], "l": [7, -1, 0]},
					{"bare": true, "shut": true, "lean": 1, "trunk": 1, "r": [8, -1, 1], "l": [12, 2, 0]}]
			return [{"bare": true, "shut": true, "lean": -1, "trunk": -1, "r": [-2, 3, 1], "l": [5, -1, 1]},
				{"bare": true, "up": 1, "r": [1, -1, 1], "l": [10, -1, 1]},
				{"bare": true, "shut": true, "lean": 1, "trunk": 1, "r": [6, -1, 1], "l": [13, 3, 1]}]
