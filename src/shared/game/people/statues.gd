extends RefCounted
## What a stone statue shows (an item with `statue`, backlog 2ad item 7; the user's picks 2026-12-29 1А 2Г 3А 4А): a grown
## beast or bird its carver has met, as large as life on a plinth, in grey stone, stone grown over with moss or basalt; picked
## at any time and for nothing in the statue's window (StatueWindow, Placed.carve). Kept as the placed thing's text, as a carved
## pole keeps its beasts (Carvings): the creature's id and the stone ("animals:bear|moss"), "" the block not cut yet.
## A statue stands on `statue` cells by two: a small beast on the item itself, a longer one on a twin of it (`lies_as`), which
## in the bag is the same thing again. The body itself is made of the beast's own picture (StatueModel).

const Items := preload("res://src/shared/content/items.gd")
const Content := preload("res://src/shared/content/content.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")

const STONES := ["grey", "moss", "basalt"]
## The lightest beast cut (kg): no butterflies.
const LEAST_MASS := 0.03
## The plinth is higher under a low beast: its height and the beast's come to TALL voxels, within these.
const TALL := 22
const PLINTH := Vector2i(4, 10)

## The first frame of the views of creatures' pictures cut to what is drawn, by "<id>/<view>".
static var _views := {}
static var _of := {}


static func is_statue(item: String) -> bool:
	return Items.get_item(item).get("statue", 0) > 0


## Creature `id`'s name: a key.
static func title(id: String) -> String:
	return AiRules.SPECIES.get(id, {}).get("title", id)


## Whether creature `id` can be cut in stone: a grown beast or bird drawn from its side, its front and its back.
static func can_be(id: String) -> bool:
	var spec: Dictionary = AiRules.SPECIES.get(id, {})
	return id != AiRules.HUMAN and str(spec.get("sprite", "")) != "" and int(spec.get("views", 1)) == 3 and spec.get("grows_to", []).is_empty() \
		and spec.get("statue", "stands") != "none" and float(spec.get("mass", 0.0)) >= LEAST_MASS \
		and not (spec.get("swims", false) and not spec.get("ashore", false)) and view_of(id, 0) != null


## The creatures there are statues of, ids.
static func beasts() -> Array:
	return AiRules.SPECIES.keys().filter(can_be)


## Text `text` of a statue read: {"beast": "" for the block, "stone"}.
static func read(text: String) -> Dictionary:
	var parts := text.split("|")
	var id := Content.canon("creatures", parts[0])
	var stone: String = parts[1] if parts.size() > 1 and parts[1] in STONES else STONES[0]
	return {"beast": id if id != "" and can_be(id) else "", "stone": stone}


static func write(beast: String, stone: String) -> String:
	return "%s|%s" % [beast, stone] if beast != "" else ""


static func clean(text: String) -> String:
	var is_cut := read(text)
	return write(is_cut.beast, is_cut.stone)


## The first frame of creature `id` seen from the side (0), the front (1) or the back (2), cut to what is drawn; null for
## none. Read by the server too: how long the beast is says how many cells its statue takes.
static func view_of(id: String, view: int) -> Image:
	if not is_same(_of, Items.BY_ID):
		_of = Items.BY_ID
		_views = {}
	var key := "%s/%d" % [id, view]
	if not _views.has(key):
		var spec: Dictionary = AiRules.SPECIES.get(id, {})
		var img := Content.picture(Content.asset(spec, "sprites/creatures/%s.png" % spec.get("sprite", ""))) if str(spec.get("sprite", "")) != "" else null
		for v in 3:
			_views["%s/%d" % [id, v]] = _cut(img, spec, v) if img != null else null
	return _views[key]


static func _cut(img: Image, spec: Dictionary, view: int) -> Image:
	if img.is_compressed():
		img.decompress()
	var views := maxi(1, int(spec.get("views", 1)))
	var rows := views * maxi(1, spec.get("breeds", []).size()) * maxi(1, int(spec.get("wool_looks", 1)))
	var size := Vector2i(img.get_width() / maxi(1, int(spec.get("frames", 1))), img.get_height() / rows)
	var frame := img.get_region(Rect2i(Vector2i(0, mini(view, views - 1) * size.y), size))
	var used := frame.get_used_rect()
	return frame.get_region(used) if used.has_area() else null


## How high the plinth under creature `beast` is, in voxels.
static func plinth(beast: String) -> int:
	return clampi(TALL - view_of(beast, 0).get_height(), PLINTH.x, PLINTH.y) if beast != "" else PLINTH.x


## How high a statue with text `text` stands, in cells; 0 for the block, as high as its model.
static func height(text: String) -> float:
	var beast: String = read(text).beast
	return (plinth(beast) + view_of(beast, 0).get_height()) / 8.0 if beast != "" else 0.0


## The item statue `item` stands as with text `text`: itself or the twin long enough for the beast, else the longest.
static func item_for(item: String, text: String) -> String:
	var rec := Items.get_item(item)
	if rec.get("lies_as", "") != "":
		rec = Items.get_item(rec.lies_as)
	var beast: String = read(text).beast
	var out: String = rec.id
	if beast == "":
		return out
	var long := ceili((view_of(beast, 0).get_width() + 1) / 8.0)
	for twin: String in rec.get("statue_longer", []):
		if Items.get_item(out).statue < long:
			out = twin
	return out
