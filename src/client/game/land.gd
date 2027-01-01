extends RefCounted
## The land claimed, as the server tells it (Protocol.CLAIMS, SQUARES, LAND; the rules
## are src/shared/game/people/territory.gd): a copy of the claims and squares (`copy`, a
## Territory with no rules), how many squares the player and their team hold and may
## hold, and the painting mode (`painting`, turned on and off by a tap on one's own
## boundary post: taps on the ground paint squares or clear them, LAND_PAINT). Tells
## whose land the player stands on as they walk (`entered`, from `update`; `here`), and
## the colour each owner picked (`color`, UiStyle.LAND_COLORS). `game` is the Main node.

const Territory := preload("res://src/shared/game/people/territory.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Items := preload("res://src/shared/content/items.gd")
const Peace := preload("res://src/shared/game/people/peace.gd")

## How long after asking to set a post down its claim still starts painting.
const EXPECT_MS := 10000
## How many cells over its foot the column of a post's square reaches for a tap (the post
## stands in it): a tap anywhere in that column is a tap on the post.
const POST_HEIGHT := 3
## How far out of the peaceful circle one must be to have left it, in cells: walking along its border says nothing.
const LEFT_BY := 2.0

## Something changed: the claims, the squares, the count, the mode.
signal changed
## The player walked into claim `claim` ({} out of every claim); `own` it is theirs or
## their team's.
signal entered(claim: Dictionary, own: bool)
## Painting was turned on (`on`) or off by the player's tap or their new post.
signal painting_toggled(on: bool)
## The player walked into the peaceful circle round the start (`inside`) or out of it.
signal peace_crossed(inside: bool)
## The claim the player stands in has become their home: they set their bed down in it.
signal settled(claim: Dictionary)

var game
var copy := Territory.new()
## The peaceful circle round the start, by the server's rules and its welcome (Peace; off in single player).
var peace := Peace.new()
## Whether the player is in it, as peace_crossed last told (null: not told yet).
var _in_peace: Variant = null
## The squares the player and their team hold and may hold.
var used := 0
var budget := 0
## The claims the player set and may set (0: no limit).
var posts := 0
var most_posts := 0
## The hours a home of the player's is guarded without its owners, whether they have one or not.
var home_hours := 0.0
## How each claim of theirs and their team's is guarded: claim -> [the hours it is so without its owners, the numbers
## of those whose home it is].
var guards := {}
## The claim that is the player's home, 0 for none.
var home := 0
var painting := false
## The claim the player stood in last frame (its id, 0 for none).
var _in := -1
## Until when (Time.get_ticks_msec) a new claim of the player's is a post they have just
## asked to set down (expect_post): painting starts with it. A claim told otherwise (the
## world loaded on entering the game, a rejoin) leaves painting off.
var _expect_until := 0
## The same of a bed: the claim that becomes the player's home by then is told of (settled).
var _bed_until := 0


## `g` is the Main node (null in a unit test that sets `game` itself).
func _init(g = null) -> void:
	game = g
	copy.claims_changed.connect(_changed)
	copy.squares_changed.connect(_on_squares)


func take_claims(list: Array) -> void:
	var had := {}
	for id: int in copy.claims:
		had[id] = true
	copy.take_claims(list)
	if Time.get_ticks_msec() < _expect_until:
		for claim: Dictionary in copy.claims.values():
			if not had.has(claim.id) and claim.by == me():
				# A post just set down: its square is the player's already, the rest to paint.
				_expect_until = 0
				toggle_painting(true)


## The player asks the server to set item `id` down: when it claims land (a boundary
## post), the claim told within a few seconds starts painting; a bed that makes the land they stand on their home is
## told of (settled).
func expect_post(id: String) -> void:
	var item := Items.get_item(id)
	if item.get("claims", false):
		_expect_until = Time.get_ticks_msec() + EXPECT_MS
	elif item.get("bedding", 1.0) > 1.0:
		_bed_until = Time.get_ticks_msec() + EXPECT_MS


func take_squares(list: Array, all: bool) -> void:
	copy.take_squares(list, all)


## What the server tells of the land held (Territory.view_for).
func take_land(args: Array) -> void:
	used = int(args[0])
	budget = int(args[1])
	posts = int(args[2])
	most_posts = int(args[3])
	home_hours = float(args[4])
	guards.clear()
	var was := home
	home = 0
	for e: Variant in args[5]:
		if e is Array and e.size() == 3 and e[0] is int and e[2] is Array:
			guards[e[0]] = [float(e[1]), e[2]]
			if e[2].has(me()):
				home = e[0]
	if home != was and home == _in and home > 0 and Time.get_ticks_msec() < _bed_until:
		_bed_until = 0
		settled.emit(here())
	changed.emit()


## The hours claim `claim` of the player or of their team is guarded without its owners.
func hours_of(claim: Dictionary) -> float:
	return guards.get(claim.get("id", 0), [game.rules.territory_abandon_hours])[0]


## The numbers of those whose home claim `claim` is.
func dwellers(claim: Dictionary) -> Array:
	return guards.get(claim.get("id", 0), [0.0, []])[1]


## True when claim `claim` is the player's or their team's.
func own(claim: Dictionary) -> bool:
	return not claim.is_empty() and mine(claim.by)


## True when player `by` is this player or one of their team (who put a thing down, see
## Placed's `by`, or holds a claim).
func mine(by: int) -> bool:
	if by == me():
		return true
	for m: Array in game.team.members():
		if m[0] == by:
			return true
	return false


## True when the player or their team has a claim (painting makes sense).
func has_own() -> bool:
	for claim: Dictionary in copy.claims.values():
		if own(claim):
			return true
	return false


## The claim the player stands in ({} for none).
func here() -> Dictionary:
	return copy.claims.get(_in, {}) if _in > 0 else {}


## The name player `by` has on a claim of theirs, "" for one with no land known.
func name_of(by: int) -> String:
	for claim: Dictionary in copy.claims.values():
		if claim.by == by:
			return claim.get("name", "")
	return ""


## The colour of the land of claim `claim`'s owner (UiStyle.LAND_COLORS).
func color(claim: Dictionary) -> Color:
	return UiStyle.LAND_COLORS[clampi(copy.color_of(claim.get("by", 0)), 0, UiStyle.LAND_COLORS.size() - 1)]


## The colour the player picked for their land, a number.
func my_color() -> int:
	return copy.color_of(me())


## Picks colour `i` for the player's land, through the server.
func set_color(i: int) -> void:
	game.net.request(Protocol.LAND_COLOR, [i])


## Whether placed thing `e` is the boundary post of a claim of the player's (or their team's).
func is_own_post(e: Dictionary) -> bool:
	return own(claim_of_post(e))


## The claim that placed thing `e` is the post of, {} for none: its land was freed, or it never marked any.
func claim_of_post(e: Dictionary) -> Dictionary:
	for claim: Dictionary in copy.claims.values():
		if claim.center == e.cell:
			return claim
	return {}


## A tap on placed thing `e` that claims land (a boundary post): the owner's (or their
## team's) turns painting on or off; true when it was theirs.
func tap_post(e: Dictionary) -> bool:
	if not is_own_post(e):
		return false
	toggle_painting(not painting)
	return true


## Whether cell `cell` lies in the square of the post of a claim of the player's (or
## their team's), within its levels: a tap there turns painting on or off, as a tap on
## the post does.
func is_post_square(cell: Vector3i) -> bool:
	var claim := copy.claim_at(cell)
	return own(claim) and claim.sq == Territory.square_of(cell)


## Whether the ray from `o` along `d` (in cells) goes into the column of the square of
## a post of the player's (or their team's), or into the post, before `far` (how far along it the world's
## first cell is, INF for none): the post and the ground of its first square answer a
## tap alike. The square is the one of the post's north-west cell: from an odd one the post stands partly out of it.
func hits_post_square(o: Vector3, d: Vector3, far: float) -> bool:
	for claim: Dictionary in copy.claims.values():
		if not own(claim):
			continue
		var lo := Vector3(claim.sq.x * Territory.SQUARE, claim.center.y - 1, claim.sq.y * Territory.SQUARE)
		var hi := lo + Vector3(Territory.SQUARE, 1 + POST_HEIGHT, Territory.SQUARE)
		var post: Dictionary = game.placed.at(claim.center) if game.placed != null else {}
		var wide: int = game.placed.size_of(post.item) if not post.is_empty() else 1
		var at := Vector3(claim.center)
		for t: float in [_enter_box(o, d, lo, hi), _enter_box(o, d, at, at + Vector3(wide, POST_HEIGHT, wide))]:
			if t < INF and t <= far + 0.001:
				return true
	return false


## How far along ray `o`, `d` it enters box `lo`..`hi`; INF when it misses it.
static func _enter_box(o: Vector3, d: Vector3, lo: Vector3, hi: Vector3) -> float:
	var t0 := -INF
	var t1 := INF
	for axis in 3:
		if absf(d[axis]) < 0.000001:
			if o[axis] < lo[axis] or o[axis] > hi[axis]:
				return INF
			continue
		var a := (lo[axis] - o[axis]) / d[axis]
		var b := (hi[axis] - o[axis]) / d[axis]
		t0 = maxf(t0, minf(a, b))
		t1 = minf(t1, maxf(a, b))
	return t0 if t0 <= t1 and t1 >= 0.0 else INF


## Turns painting on or off as the player asked (painting_toggled tells the HUD).
func toggle_painting(on: bool) -> void:
	set_painting(on)
	painting_toggled.emit(on)


## The player's own number (0 before the server told it).
func me() -> int:
	return game.link.my_id(0)


## What the player lets others do in their land: [team mask, others mask].
func my_rights() -> Array:
	return copy.rights_of(me())


## Lets others do what masks `team` and `others` say (Territory.ACTIONS bits), through
## the server.
func set_rights(team: int, others: int) -> void:
	game.net.request(Protocol.LAND_RIGHTS, [team, others])


## Whether the player may do `action` (Territory.ACTIONS) in claim `claim`, as the server answers (Territory.allowed): the
## copy knows no teams, the player's own is told apart from it (Team).
func allowed(claim: Dictionary, action: String) -> bool:
	if own(claim) and claim.by != me():
		return int(copy.rights_of(claim.by)[0]) & (1 << Territory.ACTIONS.find(action)) != 0
	return copy.allowed(claim, me(), action)


## Whether the player may do `action` at `cell`, as the server answers (Territory.may), without a word: the claim there
## and the start's own land.
func lets(cell: Vector3i, action: String) -> bool:
	if action == "build" and not peace.lets_build(cell):
		return false
	return allowed(copy.claim_at(cell), action)


## The words of what the player may do in claim `claim` of another (Territory.TITLES,
## from a small letter), [] for nothing.
func may_here(claim: Dictionary) -> Array:
	var out := []
	for a: String in Territory.ACTIONS:
		if allowed(claim, a):
			out.append(Territory.TITLES[a].to_lower())
	return out


## Whether the land lets the player into storage `e` (Territory "chests"), a thing set down or a boat's cargo
## (Boats.store_of): asked as the server asks it (Placed.may_open, ActionsBoat.cargo).
func may_open(e: Dictionary) -> bool:
	# Told only to those who keep the animal (Protocol.PACK).
	if e.has("beast") or Items.get_item(e.item).open_to_all or copy.squares.is_empty():
		return true
	if e.has("vessel"):
		return allowed(copy.claim_at(Vector3i((game.boats.vessels[e.vessel].at / WorldData.CELL).floor())), "chests")
	return allowed(copy.claim_at(copy.cell_of(game.placed.stands_on(e), e.get("by", 0))), "chests")


## Whether the land lets the player build where the thing set down named `cell` (Placed.key_at) stands, so write
## on it, paint it, take its books: asked as the server asks it (Placed.lets).
func may_build_on(cell: Vector3i) -> bool:
	var e: Dictionary = game.placed.by_key(cell)
	if everyones(e):
		return false
	var on: Vector3i = copy.cell_of(game.placed.stands_on(e), e.get("by", 0)) if not e.is_empty() else cell
	return allowed(copy.claim_at(on), "build")


## Whether placed thing `e` is another player's on land nobody claimed, which the eraser takes only within the hand's
## reach: asked as the server asks it (Placed.strangers).
func strangers(e: Dictionary) -> bool:
	var by: int = int(e.get("by", 0))
	return by != 0 and not mine(by) and copy.claim_at(copy.cell_of(game.placed.stands_on(e), by)).is_empty()


## The claim at square `sq` ({} for none).
func claim_of(sq: Vector2i) -> Dictionary:
	var id: int = copy.squares.get(sq, 0)
	return copy.claims.get(id, {}) if id != 0 else {}


func set_painting(on: bool) -> void:
	if painting != on:
		painting = on
		changed.emit()


## Paints square `sq` (`on`) or clears it, through the server.
func paint(sq: Vector2i, on: bool) -> void:
	game.net.request(Protocol.LAND_PAINT, [sq, on])


## The start of the server's world as its welcome tells it (`list`, Peace.spots), once the client's copy of the
## world is made: the peaceful circle goes round it by the server's rules. Anything else than columns is left out.
func take_start(list: Variant) -> void:
	peace.rules = game.rules
	peace.world = game.world
	var spots: Array[Vector2] = []
	if list is Array:
		for at: Variant in list:
			if at is Vector2 and at.is_finite():
				spots.append(at)
	peace.spots = spots
	changed.emit()


## Whether thing `e` set down is of the camp of the server's start: everyone's, so nobody takes it, moves it or puts
## it out (Placed.lets).
func everyones(e: Dictionary) -> bool:
	# A boat's cargo opens as a chest, but stands on no cell (Boats.store_of).
	return e.get("cell") is Vector3i and peace.is_camp(e)


## Each frame: tells when the player's feet go into another claim.
func update() -> void:
	if painting and not has_own():
		set_painting(false)
	var p: Vector3 = game.player.position
	_step_peace(p)
	var cell := Vector3i(floori(p.x / WorldData.CELL), game.player.level(), floori(p.z / WorldData.CELL))
	var claim := copy.claim_at(cell)
	var id: int = claim.get("id", 0)
	if id != _in:
		var first := _in == -1
		_in = id
		if not first or id != 0:
			entered.emit(claim, own(claim))
		changed.emit()


## Tells when the player at `p` goes into the peaceful circle or out of it (LEFT_BY past its border).
func _step_peace(p: Vector3) -> void:
	if not peace.on():
		_in_peace = null
		return
	var d := peace.depth(p)
	var inside: bool = d > 0.0 or _in_peace == true and d > -LEFT_BY
	if inside == _in_peace:
		return
	var first := _in_peace == null
	_in_peace = inside
	if inside or not first:
		peace_crossed.emit(inside)


func _changed() -> void:
	changed.emit()


func _on_squares(_list: Array) -> void:
	changed.emit()
