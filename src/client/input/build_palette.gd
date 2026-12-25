extends "res://src/client/input/work_mode.gd"
## The first part of the build mode (build_mode.gd is the last; callers load that one): its
## constants and the state the later parts share, the palette and what is chosen on it, the
## eyedropper, the shape, form, height and thickness drawn, undo and redo.

const Items := preload("res://src/shared/content/items.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Plans := preload("res://src/shared/game/plans.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Placed := preload("res://src/shared/game/placed.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const Props := preload("res://src/client/game/props.gd")
const BuildCopies := preload("res://src/client/input/build_copies.gd")
const Blueprints := preload("res://src/shared/content/blueprints.gd")

## The palette's tabs (Plans.TABS, queue 2з item 2): blocks, then the things set down by their
## kind; the tab chosen also says what the hand works on (only, in_tab). See tab_of.
const FILTERS := Plans.TABS
## How much the build mode shades in the world what the hand leaves alone
## (BuildMode._show_dim; the user's ask, 2026-12-10).
const DIM := 0.65
## The shapes the shape button goes round (Plans.KINDS but flattening).
const SHAPES := ["line", "plane", "square", "cube", "roof"]
## The shapes a fence is drawn as (Plans.draw: one segment high, a line or around).
const FENCE_SHAPES := ["line", "square"]
## How many levels high the eraser's box is under a things' tab (stroke_height): a plane
## on the floor reaching the things standing on it and the lights under a ceiling.
const THINGS_ERASE_HEIGHT := 4
## The heights the shapes begin with (a roof's is its own: Plans.roof).
const DEFAULT_HEIGHTS := {"line": 3, "plane": 1, "square": 3, "cube": 5, "roof": 1}
## How many forms the form button goes round (form_index).
const FORM_COUNT := 7
## A second tap on the same thing within this many ms turns it (a double tap); a single
## tap takes it after them.
const DOUBLE_TAP_MS := 180
## A finger or the mouse held this many ms takes a thing up into the air (a thing set
## down, or one new from the bag to set down); let go sooner it was a tap.
const HOLD_MS := 280
## How far a finger or the mouse goes before a thing is taken up sooner than HOLD_MS, a
## share of the screen's shorter side.
const DRAG_SHARE := 0.025
## A second tap on the ghost of a slope or stairs within this many ms of the first turns
## them (Plans.turn_form); a single tap there draws nothing.
const GHOST_TAP_MS := 400
## A thing carried is turned by a second finger (second_finger, the user's picks 2026-11-27,
## 7В): a tap of it shorter than this many ms turns it a quarter clockwise, and a twist of
## the two fingers a quarter each TWIST_STEP of the angle between them, its way.
const SECOND_TAP_MS := 300
const TWIST_STEP := PI / 4.0
## How far round the player the palette counts what the blueprint needs (need): its ghost
## cells and things within reach of drawing (Plans.PLAN_REACH; the user's pick, 2026-11-26),
## counted again when it changes or the player has gone NEED_STEP cells, at most every
## CHECK_TIME.
const NEED_STEP := 4
## How long the blueprint and the bag must stay as they are before they are counted (the news
## of a block built come apart: the cell, the bag).
const NEED_SETTLE := 0.15

## The shape drawn (one of Plans.KINDS), how high its walls are (levels) and how thick
## (cells). Kept with the player.
var kind := "line"
## The last shape of the four drawn (line, plane, square, cube): the shape button goes
## back to it from flattening.
var shape := "line"
## The height of the shape drawn now: the one kept for its kind in `heights`.
var height := 3
var thick := 1
## The height kept for each shape (levels): a floor one, walls three, a room five (a
## floor, three levels of walls, a ceiling). Kept with the player.
var heights := DEFAULT_HEIGHTS.duplicate()
## The form of the blocks drawn (WorldData.FORM_*: a cube, a ramp, an upturned ramp,
## stairs), kept with the player, and the quarter turns of a one-column stroke from the
## way it rises by itself: away from the player, so a ramp or stairs drawn ahead go up
## from where they stand (the key Y turns them, back to 0 each time the mode is entered;
## a double tap on the ghost turns one drawn). `band`: the slopes and stairs drawn as a
## band one block thick along the flight, not filled down to the ground (Plans.BAND).
var form := 0
var band := false
var turns := 0
## The roof drawn by the shape «roof» (Plans.ROOF_*: a shed, a gable, a hipped roof; backlog 2з
## item 6), gone round by the form button while that shape is chosen. Kept with the player.
var roof_kind := Plans.ROOF_GABLE
## The copy tool (the panel's button beside the eyedropper; backlog 2з item 7, the user's picks 2026-12-21): while
## it is on a stroke takes a copy of the building in the box drawn (with none chosen, `copy_index` -1) or lays the
## copy chosen, and the palette shows the copies kept (`copies`, BuildCopies: on the device, for every world). The
## copy laid is turned `copy_turns` quarters clockwise, mirrored east for west first with `copy_mirror`.
var copy_on := false
var copies: Array = []
var copy_index := -1
var copy_turns := 0
var copy_mirror := false
var _copies_read := false
## The copy tool's palette tab (decision 231): a kind of the ready blueprints (Blueprints.KINDS) or "" for the copies
## kept. A ready blueprint chosen (`ready_id`) is laid as a copy is, its middle `ready_repeats` times when it
## stretches, its parts swapped by `ready_swaps` (part → block), its furniture with `ready_furnish`.
var copy_tab: String = Blueprints.KINDS[0]
var ready_id := ""
var ready_repeats := 1
var ready_swaps := {}
var ready_furnish := false
## The ready blueprint chosen as a copy (Plans.ready_copy), and what it was made of.
var _ready_copy := {}
var _ready_for := []
## The copy chosen turned and mirrored (copy_turned), and what it was made for.
var _turned_copy := {}
var _turned_for := []
## The first tap on the ghost of a slope or stairs waiting for a second one: {"cell",
## "ms"}, {} for none (see GHOST_TAP_MS).
var _ghost_wait := {}
## A tap on a thing that moves waiting to see whether a second one comes: {"cell", "ms"},
## {} for none (see DOUBLE_TAP_MS).
var _tap_wait := {}
## The second finger on the screen while a thing is carried (second_finger): its index,
## where it went down ("from") and when ("ms"), the two fingers' places ("at" by index), the
## angle between them a turn was last made at, and whether a twist has turned the thing.
var second_tap := {}
## The turn the player last gave a thing of each kind by a double tap, by item id: the
## next ones are set down turned so while the bag holds one (then it is forgotten).
var kept_turns := {}
## The eyedropper is on (set_picking): the next tap on the world takes what is there into
## the hand (pick_at) instead of drawing, then it goes off by itself.
var picking := false
## Strokes replace the material (next_mode, the third state of the panel's draw/erase
## button; the user's idea 6, 2026-11-26): the blocks built in the box of the shape are
## marked to be rebuilt of the block in hand (Plans.replace).
var replacing := false
## The thing dragged now (see drag), {} for none; the ghost thing of the blueprint dragged.
var dragged := {}
var _dragged_ghost := {}
## What the blueprint near needs, item id -> how many (need), what the bag held of them then
## (short_of compares the two counted together: a block built takes one from the bag and one
## from the blueprint, and the ghosts must not blink red between the two news, user
## 2026-11-26), the cell it was counted from, whether the blueprint or the bag changed since
## (and how long ago: counted once both have settled), the blueprint and the bag watched.
var _need := {}
var _have := {}
var _need_from := Vector3i.ZERO
var _need_due := true
var _need_clock := 0.0
var _need_settle := 0.0
var _need_of = null
var _need_bag = null

func to_dict() -> Dictionary:
	return {"kind": kind, "heights": heights.duplicate(), "thick": thick, "filter": filter, "form": form, "band": band,
		"roof": roof_kind}

func from_dict(d: Dictionary) -> void:
	var k: Variant = d.get("kind")
	kind = k if k is String and k in Plans.KINDS else "line"
	shape = kind if kind in SHAPES else "line"
	# Kept per shape since 2026-11-07 (one "height" before: the shapes begin anew).
	heights = DEFAULT_HEIGHTS.duplicate()
	var hs: Variant = d.get("heights")
	if hs is Dictionary:
		for sh in SHAPES:
			if hs.has(sh):
				heights[sh] = clampi(int(hs[sh]), lowest(sh), Plans.MAX_HEIGHT)
	height = heights[shape]
	thick = clampi(int(d.get("thick", 1)), Plans.MIN_THICK, Plans.MAX_THICK)
	var f: Variant = d.get("filter")
	filter = f if f is String and f in FILTERS else FILTERS[0]
	form = clampi(int(d.get("form", 0)), 0, 3)
	band = form != 0 and bool(d.get("band", false))
	roof_kind = clampi(int(d.get("roof", Plans.ROOF_GABLE)), Plans.ROOF_SHED, Plans.ROOF_HIP)

## Whether item `id` is built with in the build mode: a block (a road too, laid flat into
## the ground: Tools.lays), or a part of a house.
static func builds_with(id: String) -> bool:
	return id != "" and (Tools.use_of(id) == "place" or Items.is_interior(id))

## The palette tab (one of FILTERS) item `id` is shown under (Plans.tab_of).
static func tab_of(id: String) -> String:
	return Plans.tab_of(id)

## Whether a thing set down or a ghost thing of item `id` is worked on under the tab chosen:
## a tap, the eraser and carrying touch only the things of a things' tab (the user's ask,
## 2026-12-20), none under «blocks».
func in_tab(id: String) -> bool:
	return filter != "blocks" and Plans.tab_of(id) == filter

## Whether item `id` is on the palette: what is built with (builds_with), and a light (a
## torch, a candle: Placed.is_light_item) under «Свет», set down where tapped. A light is not
## built with: from the hotbar it goes into the hand, lit, not into the mode.
static func on_palette(id: String) -> bool:
	return builds_with(id) or id != "" and Placed.is_light_item(id)

## Whether item `id` passes palette filter `f` (a tab of FILTERS).
static func passes(id: String, f: String) -> bool:
	return on_palette(id) and tab_of(id) == f

func _filters() -> Array:
	return FILTERS

## The tab stays as the player left it; the item the mode is entered with shows its own (choose).
func _start_filter() -> String:
	return filter if filter in FILTERS else FILTERS[0]

## Every item on the palette under any tab is watched coming into the bag (work_mode._on_bag_changed).
func _watched_item(id: String) -> bool:
	return on_palette(id)

## An item new in the bag taken into the hand (work_mode._on_bag_changed) shows its tab.
func _took(id: String) -> void:
	if on_palette(id):
		filter = tab_of(id)

func _in_palette(id: String) -> bool:
	return passes(id, filter)

## The player's favourites first (liked_first; the user's pick, 2026-12-22), then what the blueprint near needs (need),
## the most needed first, the bag's ones and the ones it has none of (shown dimmed with what is short; the user's
## pick, 2026-11-26), then the rest of the bag's items.
func palette() -> Array[String]:
	var bag := super()
	var needed: Array = []
	for id: String in _need:
		if _in_palette(id):
			needed.append(id)
	needed.sort_custom(func(x: String, y: String) -> bool:
		return _need[x] > _need[y] if _need[x] != _need[y] else x < y)
	var out: Array[String] = []
	for id: String in needed:
		out.append(id)
	for id in bag:
		if not _need.has(id):
			out.append(id)
	return liked_first(out)

func _show(shown: bool) -> void:
	game.hud.show_build(shown)

## Enters the mode with item `id` chosen (or chooses it, already in it).
func enter(id: String) -> void:
	if game.farm != null and game.farm.on:
		game.farm.leave()
	if not on:
		turns = 0
	_begin()
	choose(id)

## Enters the mode to move or turn thing `e` set down (its card's «Переставить», ThingCard): on the tab of its kind, where a
## press takes it and drags it, a double tap turns it and a tap takes it into the bag, as the player is told.
func arrange(e: Dictionary) -> void:
	if game.farm != null and game.farm.on:
		game.farm.leave()
	if not on:
		turns = 0
	_begin()
	set_filter(tab_of(e.item))
	game.hud.toast("[core.tips.things]")

## Item `id` of the palette into the hand in use.
func choose(id: String) -> void:
	if game.character.count(id) <= 0:
		# Shown only for what the blueprint needs: there is none to take in hand (the blocks
		# of a chest near build the blueprint, but the hand takes only the bag's).
		var near: bool = Plans.drawn_with(id) and game.workshop.stock().count(id) > 0
		game.character.nag("no_block", Lang.line("[in_a_chest_near_not_in_the_bag]" if near else "[not_in_the_bag]",
			[Items.title(id)]))
		return
	game.controls.put_in_hand(id, -1, false)
	# The palette shows the tab of what is chosen (the eyedropper, the item the mode is entered with).
	filter = tab_of(id)
	_fit_tab()
	changed.emit()

## Tab `f` chosen on the bar: the hand in use takes the tab's first item of the bag (what is
## held stays when it is under the tab), or nothing when the bag has none: the hand never works
## with what another tab shows (only).
func set_filter(f: String) -> void:
	if not f in FILTERS:
		return
	filter = f
	var held := chosen()
	if held == "" or tab_of(held) != f:
		var first := ""
		for id in palette():
			if game.character.count(id) > 0:
				first = id
				break
		game.controls.put_in_hand(first, -1, false)
	_fit_tab()
	changed.emit()

## The panel shows only what works on the tab chosen (the user's ask, 2026-12-20): replacing
## the material is of blocks alone, so a things' tab turns it off.
func _fit_tab() -> void:
	if things_tab():
		replacing = false

## Whether a things' tab is chosen (any but «blocks»): the hand works on things, the panel
## has no shapes, forms, heights or thickness (BuildBar), but a fence's line or square.
func things_tab() -> bool:
	return filter != "blocks"

## The shape a fence chosen is drawn as: the shape chosen when it is one of FENCE_SHAPES.
func fence_kind() -> String:
	return kind if kind in FENCE_SHAPES else FENCE_SHAPES[0]

## The shape a stroke draws or erases: the one chosen under «blocks»; under a things' tab the
## eraser takes a plane box THINGS_ERASE_HEIGHT levels high (stroke_height), a fence is drawn
## as fence_kind.
func stroke_kind() -> String:
	if not things_tab():
		return kind
	return "plane" if erasing else fence_kind()

## How many levels high a stroke is (stroke_kind).
func stroke_height() -> int:
	return THINGS_ERASE_HEIGHT if things_tab() and erasing else height

## Whether the bag (or, for what the blueprint near needs, the chests) holds anything under
## tab `f`: the bar dims an empty tab.
func tab_has(f: String) -> bool:
	for s in game.character.slots():
		if s != null and passes(s[0], f):
			return true
	for id: String in _need:
		if passes(id, f):
			return true
	return false

## The item chosen on the palette (in the hand in use).
func chosen() -> String:
	return game.controls.held()

## Whether item `id` is a block (Tools.use_of "place"); every other one, a fence too, is a
## thing (the palette bar's frame, solid for a block, dashed for a thing).
static func is_block(id: String) -> bool:
	return id != "" and Tools.use_of(id) == "place"

## What taps and the eraser touch, by the tab chosen (the user's ask, 2026-12-20, in place of the
## setting «Blocks and things apart»): under «blocks» only the blocks (Plans.ONLY_BLOCKS), under
## a things' tab only the things (ONLY_THINGS), and of those only the tab's (in_tab).
func only() -> int:
	return Plans.ONLY_BLOCKS if filter == "blocks" else Plans.ONLY_THINGS

## The panel's draw/erase/replace button: drawing → erasing → replacing → drawing; under a
## things' tab drawing ↔ erasing (replacing is of blocks).
func next_mode() -> void:
	copy_on = false
	if replacing:
		replacing = false
	elif erasing:
		erasing = false
		replacing = not things_tab()
	else:
		erasing = true
	changed.emit()

func set_erasing(e: bool) -> void:
	replacing = false
	super(e)

## Turns the eyedropper on or off (the panel's button).
func set_picking(p: bool) -> void:
	picking = p
	if p:
		copy_on = false
	changed.emit()

## The eyedropper (the user's picks, 2026-11-26): what the world shows at screen point `pos`
## into the hand in use, as if chosen on the palette: a thing set down or a ghost thing (and
## its turn kept for the next), else the ghost block of the blueprint nearest, else the
## block there (natural ones too, by the item that builds that material). Once something is
## taken the eyedropper goes off, and the eraser too; with nothing there to take, or none of
## it in the bag (choose's nag), it stays on for the next tap (the user's pick, 6Б).
func pick_at(pos: Vector2) -> void:
	var got := picked_at(pos)
	var id: String = got.get("item", "")
	if id == "" or not on_palette(id):
		return
	if game.character.count(id) <= 0:
		choose(id)
		return
	if got.has("turn") and not Plans.drawn_with(id):
		kept_turns[id] = int(got.turn)
	picking = false
	erasing = false
	choose(id)
	changed.emit()

## What the eyedropper finds at screen point `pos`: {"item", and "turn" for a thing}, {} for
## nothing to take.
func picked_at(pos: Vector2) -> Dictionary:
	var target: Dictionary = game.controls.placed_at(pos)
	if target.has("prop"):
		return {"item": target.prop.item, "turn": int(target.prop.get("turn", 0))}
	var thing: Dictionary = game.controls.ghost_thing_at(pos)
	if not thing.is_empty():
		return {"item": thing.item, "turn": int(thing.turn)}
	var ghost: Variant = game.controls.ghost_at(pos)
	if ghost != null:
		var planned: String = game.plans.planned_at(ghost)
		if planned != Plans.CUT and not Plans.is_mark(planned):
			return {"item": planned}
	var hit: Dictionary = game.controls.pick(pos)
	if hit.is_empty():
		return {}
	return {"item": block_item(game.world.get_cell(hit.cell.x, hit.cell.y, hit.cell.z))}

## The item that builds material `m`: the one placing it, else the one it gives dug (grass
## gives earth) when that builds; "" for none.
static func block_item(m: int) -> String:
	if m <= Mat.AIR or m >= Items.placed_by.size():
		return ""
	var id: String = Items.placed_by[m]
	if id == "":
		id = Items.dug[m]
	return id if builds_with(id) else ""

func set_kind(k: String) -> void:
	if k in Plans.KINDS:
		kind = k
		if k in SHAPES:
			shape = k
			height = heights[k]
		changed.emit()

## The lowest height of shape `k`: a room has a floor, walls and a ceiling.
static func lowest(k: String) -> int:
	return Plans.MIN_ROOM if k == "cube" else Plans.MIN_HEIGHT

## The shape button: the next of the four shapes round, or back to the last one from
## flattening.
func next_kind() -> void:
	if things_tab():
		set_kind(FENCE_SHAPES[(FENCE_SHAPES.find(fence_kind()) + 1) % FENCE_SHAPES.size()])
		return
	var round: Array = SHAPES.filter(func(k: String) -> bool: return k in Plans.ROADS) if road() else SHAPES
	set_kind(shape if kind not in SHAPES else round[(round.find(kind) + 1) % round.size()])

## Whether the block in hand is a road (Plans.is_road): drawn flat in the ground as a line,
## a plane or a square, with no height, slopes or stairs (the user's picks of 2026-12-16).
func road() -> bool:
	return Plans.is_road(chosen())

## The form button: the next form round (a cube, a ramp, an upturned ramp, stairs, each
## of the three filled and then as a band).
func next_form() -> void:
	if kind == "roof":
		# A shed, a gable, a hipped roof round.
		roof_kind = roof_kind % Plans.ROOF_HIP + 1
		changed.emit()
		return
	var i := (form_index() + 1) % FORM_COUNT
	set_form(0 if i == 0 else (i - 1) % 3 + 1, i > 3)

## The place of the form chosen in the form button's round: a cube 0, the filled ones
## 1..3, the bands 4..6.
func form_index() -> int:
	return 0 if form == 0 else form + (3 if band else 0)

## The form of the blocks drawn (a WorldData.FORM_*), as a band (`as_band`) or filled.
func set_form(f: int, as_band := false) -> void:
	form = clampi(f, 0, 3)
	band = form != 0 and as_band
	changed.emit()

## Whether the copy tool is on (copy_on): strokes take or lay copies of buildings.
func copying() -> bool:
	return copy_on

## Turns the copy tool on or off; on, the eyedropper, the eraser and the roller go off, and the newest copy kept is
## chosen (none kept: the first stroke takes one).
func set_copying(on: bool) -> void:
	_read_copies()
	copy_on = on
	if on:
		picking = false
		erasing = false
		replacing = false
		if copy_index < 0 or copy_index >= copies.size():
			copy_index = 0 if not copies.is_empty() else -1
	changed.emit()

func _read_copies() -> void:
	if not _copies_read:
		_copies_read = true
		copies = BuildCopies.read()

## How many copies are kept.
func copy_count() -> int:
	return copies.size()

## The copy chosen, as taken (Plans.capture; a ready blueprint's: Plans.ready_copy), {} for none.
func copied() -> Dictionary:
	if copy_tab != "":
		return _ready_blueprint()
	return copies[copy_index] if copy_index >= 0 and copy_index < copies.size() else {}

## Whether the copy tool's tab shows ready blueprints (not the copies kept).
func ready_tab() -> bool:
	return copy_tab != ""

## Shows tab `tab` of the copy tool's palette: a kind of the ready blueprints, "" for the copies kept.
func set_copy_tab(tab: String) -> void:
	copy_tab = tab if tab in Blueprints.KINDS else ""
	copy_turns = 0
	copy_mirror = false
	var list := ready_list()
	if ready_tab() and not list.any(func(r: Dictionary) -> bool: return r.id == ready_id):
		ready_id = ""
	changed.emit()

## The ready blueprints of the tab shown, by level.
func ready_list() -> Array:
	return Blueprints.of_kind(copy_tab) if ready_tab() else []

## The building skill's level of the player (what opens the ready blueprints).
func building_level() -> int:
	var skills = game.character.get("skills")
	return skills.level_of("build") if skills != null else 0

## Whether ready blueprint `r` is open to the player (the building skill at its level).
func ready_open(r: Dictionary) -> bool:
	return building_level() >= int(r.level)

## The ready blueprint chosen, {} for none.
func ready_record() -> Dictionary:
	return Blueprints.get_record(ready_id) if ready_tab() and ready_id != "" else {}

## Chooses ready blueprint `id` (one opened), as drawn: unturned, unstretched, its own parts, no furniture.
func choose_ready(id: String) -> void:
	ready_id = id
	ready_repeats = 1
	ready_swaps = {}
	copy_turns = 0
	copy_mirror = false
	changed.emit()

## Lays the stretched middle of the ready blueprint chosen once more, round from the most back to none.
func next_repeats() -> void:
	ready_repeats = (ready_repeats + 1) % (Blueprints.MOST_REPEATS + 1)
	changed.emit()

## The block part `part` of the ready blueprint chosen is laid of: its swap, else its own.
func ready_part(part: String) -> String:
	return ready_swaps.get(part, ready_record().get("parts", {}).get(part, ""))

## Swaps part `part` of the ready blueprint chosen for the next block of its `swap` list.
func next_swap(part: String) -> void:
	var list: Array = ready_record().get("swap", {}).get(part, [])
	if list.is_empty():
		return
	var next: String = list[(list.find(ready_part(part)) + 1) % list.size()]
	if next == ready_record().parts.get(part, ""):
		ready_swaps.erase(part)
	else:
		ready_swaps[part] = next
	changed.emit()

## Lays the furniture of the ready blueprints too, or not.
func toggle_furnish() -> void:
	ready_furnish = not ready_furnish
	changed.emit()

## The ready blueprint chosen as a copy (Plans.ready_copy), made anew when what it is made of changes.
func _ready_blueprint() -> Dictionary:
	var key := [ready_id, ready_repeats, ready_swaps.duplicate(), ready_furnish]
	if key != _ready_for:
		_ready_for = key
		_ready_copy = Plans.ready_copy(ready_record(), ready_repeats, ready_swaps, ready_furnish, game.placed)
	return _ready_copy

## Keeps copy `copy` first among the copies (the oldest past BuildCopies.MOST let go) and chooses it, unturned.
func add_copy(copy: Dictionary) -> void:
	_read_copies()
	copies.push_front(copy)
	copies = copies.slice(0, BuildCopies.MOST)
	copy_index = 0
	copy_turns = 0
	copy_mirror = false
	BuildCopies.write(copies)
	changed.emit()

## Chooses copy `i` of `copies` to lay (-1: the next stroke takes a new one), unturned.
func choose_copy(i: int) -> void:
	copy_index = i if i >= 0 and i < copies.size() else -1
	copy_turns = 0
	copy_mirror = false
	changed.emit()

## The next stroke takes a new copy (the palette's first cell).
func select_again() -> void:
	choose_copy(-1)

## Lets the copy chosen go from those kept.
func drop_copy() -> void:
	if copy_index < 0 or copy_index >= copies.size():
		return
	copies.remove_at(copy_index)
	BuildCopies.write(copies)
	choose_copy(mini(copy_index, copies.size() - 1))

## Turns the copy chosen a quarter clockwise.
func turn_copy() -> void:
	copy_turns = (copy_turns + 1) % 4
	changed.emit()

## Mirrors the copy chosen east for west (again: back as it was).
func mirror_copy() -> void:
	copy_mirror = not copy_mirror
	changed.emit()

## The copy chosen mirrored and turned as the buttons set it (Plans.mirrored, turned), {} for none.
func copy_turned() -> Dictionary:
	var copy := copied()
	if _turned_for.size() != 3 or _turned_for[0] != copy_turns or _turned_for[1] != copy_mirror \
			or not is_same(_turned_for[2], copy):
		_turned_for = [copy_turns, copy_mirror, copy]
		_turned_copy = Plans.turned(Plans.mirrored(copy, game.placed) if copy_mirror else copy, copy_turns, game.placed)
	return _turned_copy

## Turns the slopes and stairs drawn a quarter more.
func turn() -> void:
	turns = (turns + 1) % 4
	changed.emit()

## Whether the shape drawn now takes slopes and stairs (a line, a plane or a square,
## drawn as a flight of them: Plans.flight); a room is of cubes.
func forms_drawn() -> bool:
	return kind in Plans.FLIGHTS and not road()

## The form of the blocks of a stroke from `first` (WorldData.forms): the form chosen, 0
## for a shape of cubes (forms_drawn). A flight rises along the stroke (Plans.flight);
## the side kept here is for a stroke of one column: away from the player, turned
## `turns` more.
func form_of(first: Vector3i, last: Vector3i) -> int:
	if kind == "roof" and not things_tab():
		return roof_kind | ((roof_side(first, last) + turns) % 4) << 2
	if form == 0 or not forms_drawn():
		return 0
	var p: Vector3 = game.player.position / Plans.CELL
	var mid := (Vector2(first.x, first.z) + Vector2(last.x, last.z)) * 0.5 + Vector2(0.5, 0.5)
	var d := mid - Vector2(p.x, p.z)
	# North (-z) 0, east 1, south 2, west 3.
	var side := (1 if d.x > 0.0 else 3) if absf(d.x) > absf(d.y) else (2 if d.y > 0.0 else 0)
	return form | ((side + turns) % 4) << 2 | (Plans.BAND if band else 0)

## The side a roof over the rectangle `first`..`last` rises toward (Plans.roof): across its
## shorter side (a gable's ridge along the longer one), away from the player, so a shed shows
## its slope to the one who drew it; over a square the way from the player to its middle.
func roof_side(first: Vector3i, last: Vector3i) -> int:
	var p: Vector3 = game.player.position / Plans.CELL
	var mid := (Vector2(first.x, first.z) + Vector2(last.x, last.z)) * 0.5 + Vector2(0.5, 0.5)
	var d := mid - Vector2(p.x, p.z)
	var w := absi(last.x - first.x)
	var depth := absi(last.z - first.z)
	var by_x := w < depth if w != depth else absf(d.x) > absf(d.y)
	# North (-z) 0, east 1, south 2, west 3.
	return (1 if d.x > 0.0 else 3) if by_x else (2 if d.y > 0.0 else 0)

## The shape one level higher, round from the highest to the lowest; kept for the shape.
func next_height() -> void:
	var low := lowest(shape)
	set_height(low + (height - low + 1) % (Plans.MAX_HEIGHT - low + 1))

func set_height(h: int) -> void:
	height = clampi(h, lowest(shape), Plans.MAX_HEIGHT)
	heights[shape] = height
	changed.emit()

## The walls one cell thicker, round from the thickest to the thinnest.
func next_thick() -> void:
	thick = Plans.MIN_THICK + (thick - Plans.MIN_THICK + 1) % (Plans.MAX_THICK - Plans.MIN_THICK + 1)
	changed.emit()

## How many changes of the player's blueprint can be undone and redone (the server's
## PlanHistory, Protocol.PLAN_HISTORY): the bar's ↶ ↷ are dimmed at 0.
var undos := 0
var redos := 0

## The server told how many changes can be undone and redone.
func take_history(u: int, r: int) -> void:
	undos = maxi(u, 0)
	redos = maxi(r, 0)
	changed.emit()

## Undoes the last change of the blueprint (↶, Ctrl+Z; PlanHistory.undo).
func undo() -> void:
	if undos > 0:
		game.net.request(Protocol.PLAN_UNDO, [])

## Does the last change undone again (↷, Ctrl+Y or Ctrl+Shift+Z).
func redo() -> void:
	if redos > 0:
		game.net.request(Protocol.PLAN_REDO, [])

## Takes the ghost off near the player.
func clear() -> void:
	game.net.request(Protocol.PLAN_CLEAR, [])
	auto = false
	changed.emit()
