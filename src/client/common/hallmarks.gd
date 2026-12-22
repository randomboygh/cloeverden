extends RefCounted
## The hallmarks of a maker's hand (Mastery, Marks): five metals, from copper to gold, each a small coin with a hammer
## struck in it (`icon`) and its words (`title`). Shown beside the maker's name (FactChips), in the masteries' cells of the
## tab «Character» (PersonPanel) and on the craft tab (CraftPanel).

const UiAtlas := preload("res://src/client/common/ui_atlas.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")

## Each hallmark's words and its metal in the colours of the game's pictures: the edge, the light, the middle, the shade
## and the hollow of the hammer.
const LIST := [
	["[hallmark_copper]", Color("#5a281f"), Color("#fdc08c"), Color("#d67f56"), Color("#a8553c"), Color("#6e2f22")],
	["[hallmark_bronze]", Color("#38200a"), Color("#d0a04a"), Color("#a06c26"), Color("#7d4c19"), Color("#4a2a0c")],
	["[hallmark_iron]", Color("#1e2436"), Color("#c4cede"), Color("#8490aa"), Color("#5c6882"), Color("#343c54")],
	["[hallmark_steel]", Color("#1e2e4c"), Color("#eafaff"), Color("#98c6e4"), Color("#6090b8"), Color("#2f4c70")],
	["[hallmark_gold]", Color("#6e391c"), Color("#fffbd8"), Color("#fcd95e"), Color("#e4a636"), Color("#96571c")],
]
## Where a hand has no hallmark yet: the coin pressed into the wood.
const NONE := ["[no_hallmark_yet]", Color("#1a120c"), Color("#33271c"), Color("#2a2018"), Color("#241b13"), Color("#1a120c")]
## The coin: its edge, light, middle and shade, and the hammer struck in it.
const COIN := [
	"...eeeeee...",
	".eellllllee.",
	".ellmmmmmme.",
	"ellmddddmmse",
	"elmddddddmse",
	"elmmddddmmse",
	"elmmmddmmmse",
	"elmmmddmmmse",
	"elmmmddmmsse",
	".emmmddmmse.",
	".eessssssee.",
	"...eeeeee...",
]

static var _icons := {}


## The coin of hallmark `n` (1..Marks.HALLMARKS); 0 the empty place of one.
static func icon(n: int) -> Texture2D:
	n = clampi(n, 0, LIST.size())
	if not _icons.has(n):
		var metal: Array = LIST[n - 1] if n > 0 else NONE
		var inks := {"e": metal[1], "l": metal[2], "m": metal[3], "s": metal[4], "d": metal[5]}
		var img := Image.create_empty(COIN[0].length(), COIN.size(), false, Image.FORMAT_RGBA8)
		for y in COIN.size():
			var row: String = COIN[y]
			for x in row.length():
				if inks.has(row[x]):
					img.set_pixel(x, y, inks[row[x]])
		_icons[n] = UiAtlas.add(img)
		UiStyle.remember(_icons[n], img)
	return _icons[n]


## The words for hallmark `n`, a key; 0: none yet.
static func title(n: int) -> String:
	return LIST[mini(n, LIST.size()) - 1][0] if n > 0 else NONE[0]
