extends RefCounted
## The fields of `items` records (content_schema.gd).
const FIELDS := {
	"weight": {"type": "float", "min": 0.0},
	"stack": {"type": "int", "min": 1},
	# How many of this item each one of an id in its `was` becomes in an old save (a
	# thing dropped from the game paid back in what it was made of: old oars, 3 planks).
	"was_count": {"type": "int", "min": 1, "max": 100, "default": 1},
	"food": {"type": "float", "min": 0.0, "default": 0.0},
	"heal": {"type": "float", "min": 0.0, "default": 0.0},
	"heal_time": {"type": "float", "min": 0.0, "default": 0.0},
	"visions": {"type": "float", "min": 0.0, "max": 600.0, "default": 0.0},
	# Seconds of calm one drunk or eaten gives (a tea): asleep in them, sleep rests
	# Vitals.CALM_SLEEP times faster; they add up to Vitals.CALM_MAX.
	"calm": {"type": "float", "min": 0.0, "max": 600.0, "default": 0.0},
	# Golden health one eaten or drunk gives over the most (a hearty meal, a tea), lost
	# first and gone after `fortify_time` seconds (Vitals.fortify, at most
	# Vitals.EXTRA_MAX; another one does not add up, it only tops up and lasts longer).
	"fortify": {"type": "float", "min": 0.0, "max": 30.0, "default": 0.0},
	"fortify_time": {"type": "float", "min": 0.0, "max": 1800.0, "default": 0.0},
	# A tea or a hot stew that warms: the air feels this many degrees warmer (but never warmer
	# than comfortable) for `warms_time` seconds (Vitals.tea_warm; another one tops it up).
	"warms": {"type": "float", "min": 0.0, "max": 30.0, "default": 0.0},
	"warms_time": {"type": "float", "min": 0.0, "max": 1800.0, "default": 0.0},
	# Something cold eaten or drunk (a handful of snow): the body's warmth (Vitals, 0..100,
	# COMFORT 50) drops by this much at once (Vitals.chill).
	"chills": {"type": "float", "min": 0.0, "max": 30.0, "default": 0.0},
	# A tea that drives sleep off: the energy (Vitals, 0..100) one gives back at once (Vitals.wake_up).
	"wakes": {"type": "float", "min": 0.0, "max": 100.0, "default": 0.0},
	# A tea that gives strength: work, swimming and jumps cost this share less stamina,
	# and hunger, thirst, sleepiness or the cold do not lower its most, for `vigor_time`
	# seconds; drunk, it fills stamina to its most (Vitals.invigorate).
	"vigor": {"type": "float", "min": 0.0, "max": 0.9, "default": 0.0},
	"vigor_time": {"type": "float", "min": 0.0, "max": 1800.0, "default": 0.0},
	# A herbal tea that cures: drunk ill, it takes this share of the illness's time left off
	# (Vitals.cure). `sickens`: the chance eating it makes one ill even fresh (Illnesses).
	"cures": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"sickens": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# A dish (cooked, dried, salted, a jam, a bread; not a raw find nor a drink): different
	# ones eaten within a game day make a hearty table (Vitals.eat_dish, backlog 2n item 5).
	"dish": {"type": "bool", "default": false},
	# Cooking out of anything (Dishes): an item with a `pot` kind goes into a pot over the fire, `pot.amount` of them
	# at once, as filling as `pot.food` each (0: as its `food`). An item with `meal.made` is what a pot makes of them: the
	# first by `meal.rank` whose kinds `meal.has` and tastes `meal.tastes` are all in it, `meal.bowls` of it in `meal.time`
	# seconds at `meal.at` with a tool `pot` and `meal.water`, from level `meal.level` of cooking on; it is `meal.share`
	# times as filling as what went in says, and its `warms` and `drink` are what the kinds add to. Its own `food` is
	# that of a bowl nobody knows the products of.
	"pot": {"type": "group", "fields": {
		"kind": {"type": "ref:pot_kinds", "old": "pot", "soft": true, "default": "", "rel": "becomes"},
		"amount": {"type": "int", "old": "pot_amount", "min": 1, "max": 10, "default": 1},
		"food": {"type": "float", "old": "pot_food", "min": 0.0, "max": 100.0, "default": 0.0},
		# How it is drawn over the rim of the bowl (the client's DishIcons): its shape ("": its kind's) and its colour (none: its
		# kind's), which goes into the broth.
		"look": {"type": "enum", "old": "pot_look", "values": ["", "meat", "fish", "root", "round", "head", "cap", "berries", "honey", "ears", "milk"], "default": ""},
		"color": {"type": "color", "old": "pot_color", "default": null},
	}},
	"meal": {"type": "group", "fields": {
		"made": {"type": "bool", "old": "pot_dish", "default": false, "way": {"via": "cook", "tool": "pot"}},
		"has": {"type": "list", "old": "pot_has", "of": "ref:pot_kinds", "soft": true, "default": [], "rel": "consumes"},
		"tastes": {"type": "list", "old": "pot_tastes", "of": "enum", "values": ["sweet", "savory"], "default": []},
		"rank": {"type": "int", "old": "pot_rank", "min": 0, "max": 1000, "default": 100},
		"share": {"type": "float", "old": "pot_share", "min": 0.1, "max": 2.0, "default": 1.0},
		"bowls": {"type": "int", "old": "pot_bowls", "min": 1, "max": 5, "default": 2},
		"time": {"type": "float", "old": "pot_time", "min": 1.0, "max": 60.0, "default": 5.0},
		"level": {"type": "int", "old": "pot_level", "min": 0, "max": 10, "default": 2},
		"at": {"type": "ref:items", "old": "pot_at", "soft": true, "default": "", "rel": "requires_station"},
		"water": {"type": "ref:items", "old": "pot_water", "soft": true, "default": "", "rel": "consumes"},
	}},
	# A drink that makes one a little drunk: each one drunk adds this much (Vitals.drink_strong;
	# past a few the walk sways for a while). Fermenting (the "Fermenting" bundle): set in a
	# store with `brews` (a fermenting barrel), it turns into `ferments.to` after `ferments.days`
	# game days there (Inventory.ferment); elsewhere it waits, and spoils as food. One that names
	# its store in `ferments.inside` (a young cheese its press) ripens there alone, and a store that is
	# `brews_picky` works on nothing but what names it (Items.ferments_at), as a snare is picky.
	"strong": {"type": "float", "min": 0.0, "max": 5.0, "default": 0.0},
	"ferments": {"type": "group", "fields": {
		"days": {"type": "float", "old": "ferments", "min": 0.0, "default": 0.0},
		"to": {"type": "ref:items", "old": "ferments_to", "default": "", "rel": "becomes"},
		"inside": {"type": "ref:items", "old": "ferments_in", "soft": true, "default": "", "rel": "requires_station"},
	}},
	"brews": {"type": "bool", "default": false},
	"brews_picky": {"type": "bool", "default": false},
	"place": {"type": "ref:materials", "default": "", "rel": "builds", "via": "place"},
	"model": {"type": "string", "default": ""},
	"icon": {"type": "string", "default": ""},
	# The tool's class: the engine knows the work in the world of Tools.WORLD_KINDS; any
	# other works there as bare hands and is asked for by recipes.
	"tool": {"type": "word", "default": "none"},
	# The groups of food or material it is one of (fish, berries, mushrooms): a recipe that asks for
	# any of a group (its `any`) takes it (Items.GROUPS); the group's name is the phrase `[group.<word>]`.
	"groups": {"type": "list", "of": "word", "default": []},
	# One worth more than the others of its group (a salmon full of roe): such a recipe takes it last (Crafting.take).
	"kept_back": {"type": "bool", "default": false},
	"power": {"type": "int", "min": 0, "default": 0},
	"area": {"type": "int", "min": 1, "default": 1},
	# Its `area` cells lie in a row across the way to the cell worked (a watering can), not round it.
	"area_row": {"type": "bool", "default": false},
	"mows": {"type": "enum", "values": ["none", "tall", "all"], "default": "none"},
	"swing": {"type": "float", "min": 0.05, "default": 0.5},
	"plant": {"type": "ref:bushes", "default": "", "rel": "grows_into", "via": "plant"},
	"sow": {"type": "ref:materials", "default": "", "rel": "grows_into", "via": "sow"},
	"crop": {"type": "ref:plants", "default": "", "rel": "grows_into", "via": "sow"},
	# A tree's seed (a pine cone, a maple's samara): planted like a crop's seed on open ground (ActionsFarm.sow),
	# it takes root as a sapling of this species (the sapling record's fourth field). Its `crop`, when not given,
	# is the sapling plant of that species, else one of a species with the same leaves (Items.refresh).
	"tree": {"type": "ref:trees", "soft": true, "default": "", "rel": "grows_into", "via": "sow"},
	# What is left of it eaten now and then: item -> the chance (an apple's seeds, a cherry's pit).
	"pips": {"type": "shares", "of": "ref:items", "soft": true, "default": {}, "rel": "drops", "via": "eat"},
	# Seconds of the hands sowing one of this seed on a bed takes (ActionsFarm.sow).
	"sow_swing": {"type": "float", "min": 0.05, "default": 0.3},
	# A fertiliser (compost): put on a bed (ActionsFarm.fertilise, like seeds), the bed's
	# crop grows this many times faster until it is reaped; 0 is no fertiliser.
	"fertilises": {"type": "float", "min": 0.0, "max": 4.0, "default": 0.0},
	# How many harvests of the bed the fertiliser lasts (volcanic ash: 3); 1: until the crop on it is reaped.
	"feeds_for": {"type": "int", "min": 1, "max": 100, "default": 1},
	# Put in a bed as a fertiliser is (pumice), it stays there and the bed stays wet this many times longer after a
	# watering or a rain (ActionsFarm.keeps_of); up to 1 nothing of the kind.
	"keeps_wet": {"type": "float", "min": 0.0, "max": 10.0, "default": 0.0},
	# Seconds of the hands watering with this can takes (ActionsFarm.water).
	"water_swing": {"type": "float", "min": 0.05, "default": 0.6},
	"reach": {"type": "int", "min": 1, "default": 4},
	# How far its blow lands past the body of the one struck (world units; Tools.blow_reach).
	"blow_reach": {"type": "float", "min": 0.1, "max": 3.0, "default": 1.4},
	"durability": {"type": "int", "min": 0, "default": 0},
	# A weapon that shoots or is thrown: how far, in cells, and what it shoots (one of
	# it out of the bag a shot; none: the weapon itself is thrown).
	"range": {"type": "int", "min": 0, "default": 0},
	"ammo": {"type": "ref:items", "default": "", "rel": "consumes"},
	# What a weapon shoots in place of its `ammo` (a fire arrow for an arrow): the ammo it stands for.
	"stands_for": {"type": "ref:items", "default": "", "rel": "stands_for"},
	# A shot that burns: it takes light as the weapon is drawn, flies burning and burns this many seconds where it
	# fell (0: no such one), then what is left of it lies there (`spent`, "" nothing).
	"shot": {"type": "group", "fields": {
		"burning": {"type": "float", "old": "burning_shot", "min": 0.0, "max": 60.0, "default": 0.0},
		"power": {"type": "int", "old": "shot_power", "min": 0, "max": 20, "default": 0},
		"spent": {"type": "ref:items", "old": "spent", "default": "", "rel": "becomes"},
		# A thing thrown for fun (a snowball): it breaks up into bits of this material where it meets something, hurts no
		# one and leaves nothing lying there; another player hit is wet by `shot.wets` (0..1) and loses `shot.chills` of the
		# body's warmth, never past what a game may do to them (Character.pelted).
		"bursts": {"type": "ref:materials", "old": "bursts", "soft": true, "default": "", "rel": "becomes"},
		"wets": {"type": "float", "old": "hit_wets", "min": 0.0, "max": 1.0, "default": 0.0},
		"chills": {"type": "float", "old": "hit_chills", "min": 0.0, "max": 30.0, "default": 0.0},
	}},
	# Seconds the weapon that shoots takes to draw (a bow's string, a sling's swing, a spear drawn back) to its
	# whole power, range and aim (ActionsFight.shoot: a shot let go sooner is weaker, shorter and wider).
	"draw": {"type": "float", "min": 0.1, "max": 5.0, "default": 1.0},
	# A blade's blow held on (draw) at no one, struck at least ActionsFight.STRONG_FROM of the whole: it cuts the tall
	# grass of an arc `strong_area` cells wide before the body (knocking the berries off the bushes in it), and a tree
	# before it takes `strong_chop` of the blow (as an axe of that power would; 0 none). WorldActions.strong_blow.
	"strong_area": {"type": "int", "min": 0, "max": 9, "default": 0},
	"strong_chop": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# A shield (class `shield`): the share of a blow from before the body it takes while held up; 0 for none.
	"guard": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# The sound a blow makes on it.
	"guard_sound": {"type": "sound", "default": ""},
	# A rod: how many times likelier a fish comes to its float than to a plain rod's (a
	# winter rod's, Fishing).
	"lure": {"type": "float", "min": 0.0, "max": 10.0, "default": 1.0},
	"repair": {"type": "amounts", "of": "ref:items", "soft": true, "default": {}, "rel": "repaired_with", "via": "repair"},
	# A whetstone (Whetstone): kept in the bag, it makes a worn tool of one of these classes keen again anywhere,
	# each time for one of its own `durability`; of the strokes given back this share is ground off the tool for good,
	# till a workbench mends it.
	"sharpens": {"type": "list", "of": "word", "default": []},
	"sharpen_loss": {"type": "float", "min": 0.0, "max": 0.9, "default": 0.2},
	# A tool no whetstone takes, though it `sharpens` the class: a blade of glass (obsidian).
	"brittle": {"type": "bool", "default": false},
	# Set down on cells (the square its model's slices cover: 16 voxels two by two, 8 one
	# cell; turned to face who set it), a thing of this class (its model, its solid parts); a
	# station unless it stores. What it does besides is in its flags: `storage` slots it
	# holds things in, `fire` it burns (put out, lit again with fuel, it burns a body),
	# `repairs` tools are mended at it, `serves` the stations it stands in for (their
	# recipes are made at it, tools mended if they mend them), `place_tool` the class of
	# tool it is set down with (one in the bag), `claims` it is a territory's centre.
	"prop": {"type": "word", "default": "none"},
	# What a thing set down (`prop`) is made of that shows its age: wood, the browns of its model (each board has a tone,
	# knots and scratches of its own, and all go grey by the game day), iron, its bluish greys (they rust); [] for stone,
	# clay, hide, straw, bone and bronze, whose colours are the like of these (VoxelBoards.colours).
	"weathers": {"type": "list", "of": "enum", "values": ["wood", "iron"], "default": ["wood", "iron"]},
	# A thing placed (`prop`) drawn as a picture instead of a model: sprites/things/<picture>.png
	# of its bundle, a row a view (front, back, facing left, facing right), a column a stage
	# of melting (`melts`); it stands on one cell (Props._add_sprite).
	"picture": {"type": "word", "default": ""},
	"storage": {"type": "int", "min": 0, "default": 0},
	# A thing that stores anyone may open, in any claim, whatever its owner lets the others do
	# with the chests there (a box «для путников», backlog 2о item 1; Placed.may_open).
	"open_to_all": {"type": "bool", "default": false},
	# A station that works by itself (a kiln, a forge, a bloomery, a drying rack, a smokehouse, a
	# compost bin), as a barrel does: what a recipe at it is made of is laid into its `storage`
	# slots (StationLoads) and turns there into what the recipe makes in game time, with nobody by
	# it: a full slot in `alone` times the recipe's `time`, a little one sooner. A fire works only
	# while it burns.
	"alone": {"type": "float", "min": 0.0, "max": 100.0, "default": 0.0},
	"fire": {"type": "group", "fields": {
		"here": {"type": "bool", "old": "fire", "default": false},
		# A fire (`fire`) burns on fuel: it holds at most `fire.most` seconds of burning and
		# a new one is set down with `fire.start` of them (`fire.most` 0 burns for ever;
		# `fire.start` 0 is set down cold, a fireplace). Fuel (`fuel`) lights a fire and
		# feeds it `fuel_time` seconds. A fire with `fire.hot` (a forge, a bloomery) burns only
		# hot fuel (`hot`: charcoal); while no loaded item is hot, any fuel (Items.feeds).
		"most": {"type": "float", "old": "fuel_max", "min": 0.0, "default": 0.0},
		"start": {"type": "float", "old": "fuel_start", "min": 0.0, "default": 0.0},
		"hot": {"type": "bool", "old": "hot_fuel", "default": false},
		# A hearth of a stone that takes the heat in (a soapstone stove): having burned long enough it warms as many
		# seconds more after its fire is out, less and less (Placed.stone_warmth, Warmth.fire_heat). 0: none.
		"keeps_heat": {"type": "float", "old": "keeps_heat", "min": 0.0, "max": 36000.0, "default": 0.0},
		# Where the smoke of such a hearth comes out of its model while it burns, in voxels like `flame` ([0, 0, 0]:
		# none, it goes up a chimney unseen): the ridge of a smokehouse.
		"smoke": {"type": "vec3", "old": "smoke", "default": Vector3.ZERO},
	}},
	"repairs": {"type": "bool", "default": false},
	# The best quality (1..100) a thing made at this station can be (Quality.made).
	"quality_cap": {"type": "int", "min": 1, "max": 100, "default": 100},
	"serves": {"type": "list", "of": "ref:items", "default": [], "rel": "serves"},
	# A station: the skill (a role of the skills) what is made at it is the work of, when it
	# is not the craft (the forge, the bloomery, the anvil: smith; Crafting.work_role).
	"skill": {"type": "enum", "values": ["", "craft", "smith"], "default": ""},
	# Bellows: set down beside a station it names (BLOW_REACH, Placed.blower_of), what is made
	# there takes `bellows.pace` times less time and its fire burns its fuel at `bellows.fuel` of the pace.
	"bellows": {"type": "group", "fields": {
		"stations": {"type": "list", "old": "blows", "of": "ref:items", "default": [], "rel": "blows"},
		"pace": {"type": "float", "old": "blow_pace", "min": 1.0, "max": 4.0, "default": 1.0},
		"fuel": {"type": "float", "old": "blow_fuel", "min": 0.1, "max": 1.0, "default": 1.0},
	}},
	"place_tool": {"type": "word", "default": "none"},
	# A thing set down that claims land: the centre of a territory of who set it and
	# their team (Territory, decision 15).
	"claims": {"type": "bool", "default": false},
	# Stairs: the thing is solid by the steps of its model (a box for each quarter of a
	# cell), so a body walks up them; set down also over air, as blocks are.
	"steps": {"type": "bool", "default": false},
	# A door: a tap opens and shuts it (Placed.swing; Territory's "doors"); its model is
	# the leaf shut along the north edge of its square, it swings open on the hinge at
	# the north-west corner.
	"door": {"type": "bool", "default": false},
	# A window: set into a wall, solid, taken up at a tap (as stairs are), no station.
	"window": {"type": "bool", "default": false},
	# A fence (stage 1, building): its model is a post with a rail toward the north; set
	# down it joins the fences, wickets and gates beside it on its level with rails
	# (Placed.joins) and is solid up to Placed.FENCE_TOP, over a jump, so animals too stay
	# in a pen; built in the build mode by line like a wall (Plans). With `door`: a wicket
	# or a gate, its leaf in the middle of the cell like the rails.
	"fence": {"type": "bool", "default": false},
	# A hatch (with `door`): a lid set into a floor or a ceiling, solid shut, swung up open
	# on the hinge at its north edge (Placed.open_voxels).
	"hatch": {"type": "bool", "default": false},
	# A ladder: a segment a cell high against the back of its cell, not solid; a body in
	# its cell climbs (Body: no fall, the stick to it up, away down). Set down on the
	# ground or on a ladder under it.
	"ladder": {"type": "bool", "default": false},
	# Furniture (decision 163, 7А): set down turned to face who sets it, no station; a
	# tap takes it up unless it stores. `seat`: a body standing still on it or by it
	# gets its stamina back this many times faster (Placed.seat_near); `keeps`: what it
	# stores goes off at this share of the pace (a barrel; Placed.spoil).
	"furniture": {"type": "bool", "default": false},
	"seat": {"type": "float", "min": 1.0, "default": 1.0},
	"keeps": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
	# A sign (stage 1, decision 183): text of `sign_lines` lines, `sign_width` letters each at
	# most, written by whoever may build there (Placed.write) and shown over it to those
	# within Placed.SIGN_READ cells. `wall`: hung on a wall, its back to a solid cell beside
	# it (Placed.ON_WALL); a sign not on a wall is turned a quarter at a time (Placed.turn_sign).
	"sign_lines": {"type": "int", "min": 0, "max": 8, "default": 0},
	"sign_width": {"type": "int", "min": 1, "max": 32, "default": 20},
	"wall": {"type": "bool", "default": false},
	# The model it has set down (`models/<placed_model>.png`, its boxes too), when not its `model`: a note
	# lies rolled up as a drop and in the hand but hangs flat on a wall.
	"placed_model": {"type": "string", "default": ""},
	# How many more models a store has set down, for what is seen in it (Props._held_look): a nest `models/<model>_1.png`
	# with one egg, `_2` with two, …, the last for more; a haystack (a feeder with them) from the first for a little feed
	# to the last for a full one. A feeder without them is drawn with its feed in the trough (Props._with_feed).
	"fill_models": {"type": "int", "min": 0, "max": 8, "default": 0},
	# A heap that is seen growing where many of it lie on the ground (manure): from each of these numbers of
	# pieces on it is drawn as the next model, `models/<model>_2.png`, `_3`, … (Props.heap_look).
	"heap_models": {"type": "list", "of": "int", "min": 2, "default": []},
	# A canvas (backlog 2в item 10): hung on a wall (`wall`) and painted at a tap with the dyes'
	# shades, a point a voxel (Picture, Placed.paint): `canvas.width` × `canvas.height` points,
	# its picture's bottom row at voxel level `canvas.at` of its model.
	"canvas": {"type": "group", "fields": {
		"width": {"type": "int", "old": "canvas_width", "min": 0, "max": 64, "default": 0},
		"height": {"type": "int", "old": "canvas_height", "min": 0, "max": 64, "default": 0},
		"at": {"type": "int", "old": "canvas_at", "min": 0, "max": 16, "default": 0},
		# The colours its frame may be chosen in (the first by default; Picture.frame_colour).
		"frames": {"type": "list", "old": "canvas_frames", "of": "color", "default": []},
		# The picture it comes painted with from the workbench (Picture text, Picture.made;
		# tools/art/make_paintings.gd writes it from tools/art/things/painting_art.gd); "" bare.
		"picture": {"type": "string", "old": "canvas_picture", "default": ""},
		# A canvas not hung on a wall (not `wall`) lies flat on the floor, a woven rug (backlog 2г
		# item 25): its picture on its top face, row 0 at the far (north) edge, and instead of a
		# frame a fringe of this colour at its short ends (Picture.fringe_of); none by default.
		"fringe": {"type": "color", "old": "canvas_fringe", "default": null},
		"patterns": {"type": "list", "old": "canvas_patterns", "of": "string", "default": []},
	}},
	# What putting a picture of the photo mode on it takes from the bag (PhotoPrint); none: it takes no photo.
	"photo_needs": {"type": "amounts", "of": "ref:items", "soft": true, "default": {}, "rel": "consumes"},
	# A mosaic tile (backlog 2ад item 6): a canvas laid into the floor, flush with it (Placed.ON_FLOOR): its cells are the
	# solid cells of the floor, things stand on it. Its picture is laid of pebbles (`pebbles`), not of dyes;
	# `canvas.patterns` are the pictures its window offers ready (tools/art/make_mosaics.gd writes them).
	"mosaic": {"type": "bool", "default": false},
	# A rug that also hangs on a wall (user's pick 2026-12-17, 6Б): set down at a tap on the side of a wall in the
	# build mode it is its `hangs_as` (a `wall` twin, Placed.put_as); that twin, taken down, is its `lies_as` again.
	"hangs_as": {"type": "ref:items", "default": "", "rel": "becomes"},
	# A light that also hangs (backlog 2з item 4): set down at a tap on the side of a wall it hangs on that
	# wall ("wall", "both"), at a tap on the underside of a ceiling on a chain from it ("ceiling", "both");
	# it falls as a thing to pick up when that wall or ceiling is gone (Placed.hangs_on, HANG_CEILING).
	# A thing that hangs but gives no light only hangs, it does not stand (Placed.hangs_only: a basket of flowers).
	"light_hangs": {"type": "enum", "values": ["none", "wall", "ceiling", "both"], "default": "none"},
	# The model one that hangs has outside in winter, its flowers fallen (HangingFlowers).
	"bare_model": {"type": "string", "default": ""},
	"lies_as": {"type": "ref:items", "default": "", "rel": "becomes"},
	# Books of one's own (backlog 2г item 27, Books): a blank book is written into the item its `writes_to`
	# names, a written book has `book` (its text a slot's, a page of `canvas.width` × `canvas.height` points
	# drawn on) and `cover`, the three colours of its picture its cover's dye repaints (as `cloth` does on a
	# thing that can be dyed). A bookcase holds a book on each spot of `book_spots`, four numbers a spot:
	# x, y (the lowest voxel) and z (the front) of its spine in the unturned model, and its height in voxels.
	"writes_to": {"type": "ref:items", "default": "", "rel": "becomes"},
	"book": {"type": "bool", "default": false},
	"cover": {"type": "list", "of": "color", "default": []},
	"book_spots": {"type": "list", "of": "int", "min": 0, "max": 31, "default": []},
	# A carved pole (backlog 2ad item 5, Carvings): the beasts to pick from, words that name their heads' models
	# (`models/<model>_<beast>.png` and `_painted`), their names in the same order, and how many stand one over another at
	# most. Set down, it is carved anew at a tap by whoever may build there (Placed.carve).
	"carvings": {"type": "group", "fields": {
		"list": {"type": "list", "old": "carvings", "of": "word", "default": []},
		"titles": {"type": "list", "old": "carving_titles", "of": "string", "default": []},
		"most": {"type": "int", "old": "carved_most", "min": 1, "max": 6, "default": 3},
	}},
	# A stone statue of a beast (backlog 2ad item 7, Statues): how many cells long it stands, two deep; 0 is none. The longer
	# twins of it have `lies_as`, the thing they are in the bag, and that one names them in `statue_longer`, the shorter first.
	"statue": {"type": "int", "min": 0, "max": 6, "default": 0},
	"statue_longer": {"type": "list", "of": "ref:items", "default": [], "rel": "becomes"},
	"note": {"type": "group", "fields": {
		"here": {"type": "bool", "old": "note", "default": false},
		# Notes of one's own (backlog 2о item 4, Notes): a blank note names the written note it becomes in `note.to`,
		# a written note has `note` (its words and writer a slot's text), at most `note.letters` letters in
		# `note.lines` lines; written, it is read by anyone, changed only by its writer.
		"to": {"type": "ref:items", "old": "note_to", "default": "", "rel": "becomes"},
		# How many notes of their own one who may not build there hangs on the board at once (0: as many as fit).
		"each": {"type": "int", "old": "note_each", "min": 0, "max": 64, "default": 0},
		"front": {"type": "int", "old": "note_front", "min": 0, "max": 31, "default": 0},
		# A notice board for anyone's notes (backlog 2о item 9, Placed.pin_note): a place for each four numbers of
		# `note.spots`: x, y (the lowest voxel), width and height in voxels of a sheet on the unturned model, `note.front`
		# its z.
		"spots": {"type": "list", "old": "note_spots", "of": "int", "min": 0, "max": 31, "default": []},
		"letters": {"type": "int", "old": "note_letters", "min": 20, "max": 600, "default": 300},
		"lines": {"type": "int", "old": "note_lines", "min": 1, "max": 24, "default": 12},
	}},
	# A collectible card out of the album (CardThings): its slot's text says which card and grade it is.
	"card": {"type": "bool", "default": false},
	# The books every bookcase shows beside the players' (user 2026-12-17), on the written book's item: read
	# only, never taken: a title and a text (keys), the cover's dye (an item id, "" its own colours) and its
	# cover's picture (Picture text, tools/art/books/sample_books.py).
	"book_samples": {"type": "entries", "default": [], "fields": {
		"title": {"type": "string"},
		"description": {"type": "string"},
		"cover": {"type": "string", "default": ""},
		"picture": {"type": "string", "default": ""},
	}},
	# A banner (backlog 2г item 26): its canvas is a cloth hung from the top of its pole, set down on land the
	# setter may build on, and blowing out with the wind (BannerModel, GardenDecor) instead of a picture hung
	# on a wall.
	"banner": {"type": "bool", "default": false},
	# Where its cloth hangs from, in its model's voxels (unturned: x east, y up, z south; a `wall` one's wall at
	# z 0): the pole's top or the rod's end.
	"banner_hoist": {"type": "list", "of": "float", "default": [4.0, 30.0, 4.0]},
	# A wreath: held in the hand at a tap on a door it is hung on the door (Placed.hang_wreath).
	"wreath": {"type": "bool", "default": false},
	# A pair of shutters: held in the hand at a tap on a window of any size it is hung on the wall outside it, a tap
	# then shuts and opens them (Placed.tap_shutters). Its leaves are models of their own, `<model>_<width>x<height>`
	# in voxels (ShuttersLook.LEAVES).
	"shutters": {"type": "bool", "default": false},
	# Things on a table (2026-11-29): `tabletop` is the voxel level a table's top bears
	# things at (0: none), one on each of its cells; `on_table`, held in the hand, a tap on
	# such a table sets it on the cell tapped (Placed.tap_top); `top_light`, set on a table,
	# a tap lights it or puts it out, lighting this far (world units) while lit (a candle).
	"tabletop": {"type": "int", "min": 0, "max": 15, "default": 0},
	# A shelf (the carved figurines'): the voxel levels over its `tabletop` it bears things at too, one on
	# each cell a level (Placed.top_levels, tap_top).
	"shelves": {"type": "list", "of": "int", "min": 1, "max": 31, "default": []},
	"on_table": {"type": "bool", "default": false},
	# Draughts and chess are played on it (BoardGames): a table of its own (with a `prop`, its squares two voxels
	# wide on top of its model) or a board for a table (`on_table`, its squares a voxel wide).
	"board_game": {"type": "bool", "default": false},
	# Cards are played on it (CardGames): a table for them (with a `prop`) or a pack for a common table (`on_table`).
	"card_game": {"type": "bool", "default": false},
	# What is played for at cards: one of it is one chip (CardGames.chip, the first item with 1).
	"chip": {"type": "int", "min": 0, "max": 1, "default": 0},
	# A music box (`on_table`, MusicBoxes): wound up, it plays its melody once, this one until a player puts one of
	# their own in, its notes `box_sound` (moved `instrument.octave` octaves, as an instrument's); while it plays it is drawn
	# as its model's form `_open`, the form `_turns` turning over it.
	"music_box": {"type": "ref:melodies", "default": "", "rel": "requires"},
	"box_sound": {"type": "sound", "default": ""},
	# A plate on it says the day the last stone fell from the sky before it was made (Workshop, Placed.plate_day).
	"day_plate": {"type": "bool", "default": false},
	"top_light": {"type": "float", "min": 0.0, "max": 16.0, "default": 0.0},
	# Insects (backlog 2г item 12, ActionsCatch): an item with `insect` is a live insect caught with a net (a
	# tool of class `net`); held, the action button lets it go, and a tap on a case (`pins`) pins it there.
	# `insect.of` names the creature the net catches as it (its id, "animals:butterfly"), in its tint
	# `insect.tint` (-1 any); else `insect.where` where a sweep of the net may find it ("grass": tall grass or a
	# flower in front, "flowers": a flower, "water": over water), in `insect.seasons` ([] all year), by
	# `insect.time` ("day", "night", "any"), at each sweep with the chance `insect.chance`.
	"insect": {"type": "group", "fields": {
		"here": {"type": "bool", "old": "insect", "default": false, "way": {"via": "net", "from": "creatures.@insect.of", "tool": "net"}},
		"of": {"type": "string", "old": "insect_of", "default": ""},
		"tint": {"type": "int", "old": "insect_tint", "min": -1, "max": 15, "default": -1},
		"where": {"type": "enum", "old": "insect_in", "values": ["none", "grass", "flowers", "water"], "default": "none"},
		"seasons": {"type": "list", "old": "insect_seasons", "of": "enum", "values": ["spring", "summer", "autumn", "winter"], "default": []},
		"time": {"type": "enum", "old": "insect_time", "values": ["any", "day", "night"], "default": "day"},
		"chance": {"type": "float", "old": "insect_chance", "min": 0.0, "max": 1.0, "default": 0.0},
	}},
	# A cast net (tool class cast_net): how many cells across it falls open on the water (ActionsNet), and the colours it is
	# drawn in there: its cord in the light and in the shade, its rim (CastNet).
	"net_wide": {"type": "int", "min": 1, "max": 9, "default": 3},
	"net_cord": {"type": "list", "of": "color", "len": 3, "default": []},
	# A case for insects hung on a wall (`wall`): `pins` places, `pins_across` of them in a row; a tap with
	# an insect in the hand pins it in the first empty place, else takes the last one pinned back
	# (Placed.tap_pin), kept in its record as `top` (InsectCase draws them).
	"pins": {"type": "int", "min": 0, "max": 12, "default": 0},
	"pins_across": {"type": "int", "min": 1, "max": 6, "default": 1},
	# Trophy fish (backlog 2г item 16, Fishing.roll_weight): a fish (a creature's `catch`) with `catch_weight`
	# [lightest, heaviest] kg weighs that much when pulled out, oftener light than heavy, a skilled angler's a
	# little more; one of `trophy` kg or more is a trophy: it comes out apart, keeping its weight and its
	# angler's name (Inventory.text_of). A trophy board (`trophy_board`, hung on a wall) shows one trophy fish
	# (Placed.tap_trophy), its weight and its angler over it as a sign's words.
	"catch_weight": {"type": "list", "of": "float", "len": 2, "min": 0.0, "default": []},
	"trophy": {"type": "float", "min": 0.0, "max": 1000.0, "default": 0.0},
	"trophy_board": {"type": "bool", "default": false},
	# An aquarium (Placed.tap_tank): `tank.holds` live fish, none heavier than `tank.most` kg (0 any), swim in `tank.room`, voxels
	# of its model: [left, right, lowest, highest, back, front] (docs/systems/crafting/placed.md «Aquariums»).
	"tank": {"type": "group", "fields": {
		"holds": {"type": "int", "old": "tank", "min": 0, "max": 6, "default": 0},
		"most": {"type": "float", "old": "tank_most", "min": 0.0, "default": 0.0},
		"room": {"type": "list", "old": "tank_room", "of": "int", "len": 6, "min": 0, "max": 64, "default": []},
	}},
	# A mirror hung on a wall (`wall`): the glass on its model's front face, in voxels [left, bottom, width,
	# height]; a figure in front of it is seen there (WallMirrors), a tap opens the mirror's window (Looks.MIRROR).
	# `mirror.round`: an oval glass; `mirror.tint`: the colour the glass tints what it shows.
	"mirror": {"type": "group", "fields": {
		"frame": {"type": "list", "old": "mirror", "of": "int", "len": 4, "min": 0, "max": 32, "default": []},
		"round": {"type": "bool", "old": "mirror_round", "default": false},
		"tint": {"type": "color", "old": "mirror_tint", "default": null},
	}},
	# Set on a table, it wilts (a vase of flowers): after this many game days there it turns into `wilts_to`
	# by itself (Placed.wilt); 0 never.
	"wilts": {"type": "float", "min": 0.0, "default": 0.0},
	"wilts_to": {"type": "ref:items", "default": "", "rel": "becomes"},
	# Taken off a table, it goes back into the bag as this instead (a wilted vase emptied gives its pot).
	"cleared_to": {"type": "ref:items", "default": "", "rel": "becomes"},
	# A cross (core): set down by the world where a death's sack was once its days are up,
	# telling who died there to those near, like a sign (Placed.put_grave); never in a bag.
	"grave": {"type": "bool", "default": false},
	# The home of a wild beast (a species' `den`, WildlifeHomes): the world sets it down, nobody carries or moves it, and
	# one whose owners are gone is dug away with a shovel or grows over by itself. `lair_inside`: they sleep in it, out of
	# sight (a burrow), else on it (a deer's bed). While snow lies it is drawn as `<model>_snow` where there is such a model.
	"lair": {"type": "bool", "default": false},
	"lair_inside": {"type": "bool", "default": false},
	# A boat that sank long ago (Wrecks): it lies on the bed under the water where the world laid it, nobody carries,
	# moves or uses it; bubbles come up over it now and then (WreckBubbles).
	"wreck": {"type": "bool", "default": false},
	# A home that is a web: the share of the pace left to who walks through it (0: it holds nobody), and what it is cut into with
	# a knife, lived in or not, how many; a fire in the hands burns it.
	"web": {"type": "group", "fields": {
		"share": {"type": "float", "old": "web", "min": 0.0, "max": 1.0, "default": 0.0},
		"gives": {"type": "ref:items", "old": "web_gives", "soft": true, "default": "", "rel": "drops", "via": "gather"},
		"count": {"type": "int", "old": "web_count", "min": 1, "max": 20, "default": 1},
	}},
	# Food that spoils: it keeps this many game days (slower in the cold, see
	# Inventory.spoil), then turns into `rots_to` (nothing if none); 0 keeps for ever.
	"spoils": {"type": "float", "min": 0.0, "default": 0.0},
	"rots_to": {"type": "ref:items", "default": "", "rel": "becomes"},
	# What this fruit is when picked off its plant after the frost (backlog 2д.4: rowan, rose hip, guelder rose,
	# cranberry sweeter and more filling): the item given instead on a frosty morning's ground (Warmth.frosty).
	"frosted": {"type": "ref:items", "soft": true, "default": "", "rel": "becomes"},
	# A beast's carcass eaten past half by beasts (Wildlife.GNAWED) lies as this (what is
	# left of a deer is a small carcass); none: it stays itself till eaten whole.
	"gnawed": {"type": "ref:items", "soft": true, "default": "", "rel": "becomes"},
	# Drink: `drink` water it gives when drunk (Vitals.drink); a vessel drunk from becomes
	# `empties_to` (an empty waterskin); an empty one filled at fresh water becomes
	# `fills_to` (WorldActions.drink), at the sea `fills_salty_to` (a waterskin of sea
	# water, boiled at a campfire into fresh; none: it is not filled at the sea).
	"drink": {"type": "float", "min": 0.0, "default": 0.0},
	"empties_to": {"type": "ref:items", "default": "", "rel": "becomes"},
	"fills_to": {"type": "ref:items", "default": "", "rel": "becomes"},
	# Held in the hand, it milks a tame animal that gives `milk` (ActionsTame.by_hand): a pail.
	"milks": {"type": "bool", "default": false},
	"fills_salty_to": {"type": "ref:items", "default": "", "rel": "becomes"},
	# A full vessel that fills a dug pit with water (a fish pond, backlog 2г item 18, ActionsPond.pour): the
	# action button pours it into the pit in front, and a pit's level fills once as many are poured as it has
	# cells; the vessel becomes its `empties_to`.
	"fills_ponds": {"type": "bool", "default": false},
	# A vessel of water (fresh or sea) holds this much full; its slot keeps how much is
	# missing (Inventory.water_left, the blue strip on it): drunk in gulps, filled up at
	# water, from a rain catcher or by the rain (Character), boiled down at a campfire.
	"holds": {"type": "int", "min": 0, "default": 0},
	# A rain catcher set down: under the open sky the rain fills it up to this much water
	# (Vitals units; Placed.RAIN_CATCH), drunk from or drawn into an empty vessel there
	# (Placed.draw_water).
	"rain_water": {"type": "float", "min": 0.0, "default": 0.0},
	# A cup for a tree's sap (Taps): hung on the trunk of a grown tree with `sap`, a cup a tree, it holds this many
	# portions and fills up in `tap_days` of the game; the tree stands on and gives it again and again.
	"taps": {"type": "int", "min": 0, "max": 9, "default": 0},
	"tap_days": {"type": "float", "min": 0.01, "default": 1.0},
	# A trellis for a grape vine (Vines): how many harvests it bears at once, 0 for none. Its models by the vine's stage are
	# `<model><Vines.ENDS>`. A cutting planted at one names in `vine` the grape it bears; the grape says in how many days of
	# the game its vine grows up and ripens again once picked, how many it gives (from, to) and the cutting taken off it.
	"trellis": {"type": "int", "min": 0, "max": 8, "default": 0},
	"vine": {"type": "group", "fields": {
		"makes": {"type": "ref:items", "old": "vine", "default": "", "rel": "drops", "via": "gather"},
		"grows": {"type": "float", "old": "vine_grows", "min": 0.0, "max": 1000.0, "default": 0.0},
		"ripens": {"type": "float", "old": "vine_ripens", "min": 0.0, "max": 1000.0, "default": 5.0},
		"gives": {"type": "list", "old": "vine_gives", "of": "int", "len": 2, "min": 1, "max": 99, "default": [4, 6]},
		"cutting": {"type": "ref:items", "old": "vine_cutting", "default": "", "rel": "becomes"},
	}},
	# A living hedge (Hedges), a `fence` planted in soil: the bush it is of (its colours and its year), the bush whose leaves it
	# is drawn with ("" its own); in how many days of the game it grows up, how many it stands trimmed (twice as many and it is
	# overgrown), what trimming an overgrown one gives now and then.
	"hedge": {"type": "group", "fields": {
		"bush": {"type": "ref:bushes", "old": "hedge", "default": "", "rel": "becomes"},
		"leaf": {"type": "ref:bushes", "old": "hedge_leaf", "default": "", "rel": "becomes"},
		"grows": {"type": "float", "old": "hedge_grows", "min": 0.0, "max": 1000.0, "default": 3.0},
		"shags": {"type": "float", "old": "hedge_shags", "min": 0.5, "max": 1000.0, "default": 3.0},
		# The colour its flowers have in summer (null: none to see).
		"flower": {"type": "color", "old": "hedge_flower", "default": null},
		"gives": {"type": "ref:items", "old": "hedge_gives", "default": "", "rel": "drops", "via": "gather"},
	}},
	# A tub for a little fruit tree (TubTrees). The seed planted in it names in `tub.fruit` its fruit; the fruit says in how many
	# days of the game its tree grows up (0: no tree of a tub) and bears again once picked, how many it gives (from, to) and
	# whether it keeps its leaves all year. The trees' models are the tub's bundle's, `tub_tree_<fruit><TubTrees.ENDS>`.
	"tub": {"type": "group", "fields": {
		"here": {"type": "bool", "old": "tub", "default": false},
		"fruit": {"type": "ref:items", "old": "tub_fruit", "default": "", "rel": "drops", "via": "gather"},
		"grows": {"type": "float", "old": "tub_grows", "min": 0.0, "max": 1000.0, "default": 0.0},
		"ripens": {"type": "float", "old": "tub_ripens", "min": 0.0, "max": 1000.0, "default": 5.0},
		"gives": {"type": "list", "old": "tub_gives", "of": "int", "len": 2, "min": 1, "max": 99, "default": [5, 7]},
		"evergreen": {"type": "bool", "old": "tub_evergreen", "default": false},
	}},
	# An ivy (Ivy), hung at the foot of a wall (`wall`): it climbs it in full in this many days of the game, 0 for what
	# does not climb; on walls older than `sprouts_after` days one comes up by itself now and then (0 never).
	"climbs": {"type": "float", "min": 0.0, "max": 1000.0, "default": 0.0},
	"sprouts_after": {"type": "int", "min": 0, "max": 10000, "default": 0},
	# Draws on walls and floors (Drawings): which of the inks it is (1..3, 0 none), how many points a piece lasts for and
	# its tones, from the most common one on.
	"ink": {"type": "group", "fields": {
		"amount": {"type": "int", "old": "ink", "min": 0, "max": 3, "default": 0},
		"points": {"type": "int", "old": "ink_points", "min": 1, "max": 10000, "default": 350},
		"tones": {"type": "list", "old": "ink_tones", "of": "string", "default": []},
	}},
	# A ball (Balls): set down it blocks nothing, who walks into it kicks it, and it rolls and bounces off the walls;
	# the fastest a kick sends it, world units a second.
	"ball": {"type": "float", "min": 0.0, "max": 20.0, "default": 0.0},
	# A rain catcher for the animals of the yard (Yard): a vessel of water tapped on it pours in.
	"waterer": {"type": "bool", "default": false},
	# A feeder of the yard (Yard, backlog 2х.10): a store set down out of which the kept animals
	# (a species that `eats`) staying near it eat their `tame_food` by themselves.
	"feeder": {"type": "bool", "default": false},
	# A nest of the yard: a store set down in which the kept animals staying near it lay (a species'
	# `lays`) and brood.
	"nest": {"type": "bool", "default": false},
	# A coop of the yard: a store set down in which so many of the kept animals staying near it (a species
	# whose `roost` is `coop`; its young take no room) sleep the night, and lay as in a nest.
	"coop": {"type": "int", "min": 0, "max": 32, "default": 0},
	# A rain catcher that waters beds (a drip barrel): the dry beds with a crop within this many
	# cells of it each way, at its ground's level or one up or down, are wet once a day while it
	# holds `drip_water` for each (ActionsFarm.auto_water); a vessel of water tapped on it pours
	# in (Placed.draw_water). 0: it waters none.
	"drips": {"type": "int", "min": 0, "max": 4, "default": 0},
	"drip_water": {"type": "float", "min": 0.0, "default": 0.0},
	# A well set down: endless fresh water, drawn up only with this item (empty or full)
	# in the bag; a tap there drinks one's fill and tops up every vessel of the bag
	# (Placed.draw_from_well).
	"draws_with": {"type": "ref:items", "default": "", "rel": "requires"},
	# A fire in a hearth of its own (a `model`: a kiln, a forge): where in its model its flames
	# burn, in voxels from its north-west corner before it is turned ([0, 0, 0]: low in its
	# middle), how many voxels over them its light hangs (`light_lift`: low at a furnace's mouth, so its own body
	# does not shut the light in) and how many before them (`light_out`: before a fireplace, whose front it lights).
	"flame": {"type": "vec3", "default": Vector3.ZERO},
	"light_lift": {"type": "float", "min": 0.0, "max": 32.0, "default": 9.6},
	"light_out": {"type": "float", "min": 0.0, "max": 32.0, "default": 0.0},
	"fuel": {"type": "bool", "default": false},
	"fuel_time": {"type": "float", "min": 0.0, "default": 120.0},
	"hot": {"type": "bool", "default": false},
	"sprite": {"type": "string", "default": ""},
	"anim": {"type": "string", "default": "reach"},
	"hands": {"type": "int", "min": 1, "max": 2, "default": 1},
	# A blade: swung, it leaves a trail round the figure, one to fight with by a strong blow, a tool's now
	# and then (FightFx TRAILS).
	"trail": {"type": "bool", "default": false},
	"light": {"type": "float", "min": 0.0, "default": 0.0},
	# A light without fire (glowing mushrooms in a jar): its light is this colour, steady, with no flame in the
	# hand or set down and no shorter in water (Items.cold_light); none: a flame's warm light.
	"cold_light": {"type": "color", "default": null},
	# The colour a flame shines in that is not the common warm one (burning sulphur's blue): its light, and in tones
	# of it its tongues are drawn (Effects.flame_style, Items.flame_tint).
	"flame_tint": {"type": "color", "default": null},
	# A candle (2026-12-18): its flame, held, set down or on a table, is a still teardrop of light that flickers
	# (Effects.flame_style), not a torch's sparks flying up (Items.candle_flame).
	"candle_flame": {"type": "bool", "default": false},
	"masks": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0}, "scents": {"type": "float", "min": 0.0, "max": 16.0, "default": 0.0}, "left_by_whale": {"type": "bool", "default": false, "way": {"via": "world"}},  # docs/systems/whales.md
	# A light burning inside its own body (a carved pumpkin, a cloth lantern): its flame and light in the middle
	# of its model, seen through the voxels that glow (Props._add_lamp), not over its top.
	"glow_inside": {"type": "bool", "default": false},
	# A light set down on open water, not on the ground (a floating lantern): it rests on the top cell of
	# unfrozen water with air over it (Placed._light_fits), bobs there, and goes out when the water freezes.
	"floats": {"type": "bool", "default": false},
	# A cold light of live things (fireflies): its motes blink on the glass of the jar instead of drifting up
	# (Effects.flame_style), and burned down they fly off out of it (Items.blinks).
	"blinks": {"type": "bool", "default": false},
	# An empty jar held at night where fireflies fly (Clock.fireflies_out, over grass, bushes and crowns): the
	# action button swings it and, `catch_chance` of the swings, it becomes this full one
	# (WorldActions.catch_fireflies).
	"catches_to": {"type": "ref:items", "default": "", "rel": "becomes"},
	"catch_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.4},
	# A gold pan (a tool of class `pan`, backlog 2г item 31): held over a river, the action button washes the
	# bed's sand in it (WorldActions.pan_wash); each wash finds each item of `pans` by its chance (more with
	# Digging's `yield`). `pan.lode` (one of `pan.finds`) is the river's rare find: its chance doubles where the
	# water stands `pan.rise` cells over the sea, halves at the sea's level, and a stretch of river
	# (ActionsWater.PAN_STRETCH cells square) gives no more than `pan.spot` of it a game day.
	"pan": {"type": "group", "fields": {
		"finds": {"type": "shares", "old": "pans", "of": "ref:items", "soft": true, "default": {}, "rel": "produces"},
		"lode": {"type": "ref:items", "old": "pan_lode", "soft": true, "default": "", "rel": "produces"},
		"rise": {"type": "int", "old": "pan_rise", "min": 1, "max": 200, "default": 24},
		"spot": {"type": "int", "old": "pan_spot", "min": 0, "max": 100, "default": 3},
	}},
	# Burning (a fire, a light set down or in a hand), it keeps the animals that fear fire
	# this many world units off (Wildlife._find_fires).
	"scares": {"type": "float", "min": 0.0, "default": 0.0},
	# Left on the ground it draws the beasts that eat such food (a creature's `forages`): raw meat and fish, or roots and
	# fruit; "" draws none. In a chest or a bag nothing does.
	"lures": {"type": "enum", "values": ["", "meat", "crops"], "default": ""},
	# A vessel (Vessels): launched on water from the bag, it carries one at this share of
	# the walking pace; `oars` — how it is seen rowed (its oars come with it): 2 a pair at
	# its oarlocks (Boats._oars, the `row` animation), 1 one short oar dipped on each side
	# by turns (the `paddle` animation), 0 none.
	"vessel": {"type": "group", "fields": {
		"speed": {"type": "float", "old": "vessel", "min": 0.0, "default": 0.0},
		# The seats of a vessel (the first rows it, the others are carried) and the seconds
		# of the hands launching, boarding or leaving it takes (ActionsBoat.boat).
		"seats": {"type": "int", "old": "seats", "min": 1, "default": 2},
		"hull": {"type": "list", "old": "hull", "of": "float", "len": 3, "min": 0.0, "max": 8.0, "default": []},
		"oars": {"type": "int", "old": "oars", "min": 0, "max": 2, "default": 0},
		"windage": {"type": "float", "old": "windage", "min": 0.0, "default": 0.0},
		"board_swing": {"type": "float", "old": "board_swing", "min": 0.05, "default": 0.5},
	}},
	# The slots of a vessel's cargo (Vessels): things put in it ride with it and stay in
	# it moored; it goes back into the bag only empty (ActionsBoat.take_vessel).
	"cargo": {"type": "group", "fields": {
		"places": {"type": "int", "old": "cargo", "min": 0, "max": 32, "default": 0},
		# What it carries slows it (Character.cargo_slow): by `cargo.slow` of its pace at
		# `cargo.full` kg and past it, in even steps below.
		"full": {"type": "float", "old": "cargo_full", "min": 0.0, "max": 1000.0, "default": 0.0},
		"slow": {"type": "float", "old": "cargo_slow", "min": 0.0, "max": 0.9, "default": 0.0},
	}},
	# Put on a tame animal that is ridden (a creature's `rides`, Riding): a `saddle` lets one ride it, saddlebags on a
	# saddled one hold `pack_slots` slots of things, which slow its gallop by `cargo.slow` at `cargo.full` kg. A `cart`
	# is drawn by one that `draws`: it holds `pack_slots` slots too, and one who sits on it drives.
	"saddle": {"type": "bool", "default": false},
	"pack_slots": {"type": "int", "min": 0, "max": 48, "default": 0},
	"cart": {"type": "bool", "default": false},
	# A trap (ActionsTame.step_traps): set down with bait in it, it lures from this many
	# cells the animals that eat that bait from a hand and have a `trapped` item.
	"trap": {"type": "float", "min": 0.0, "default": 0.0},
	# A snare: the trap calls only the creatures whose `trap_in` names it, and one caught
	# dies in it (its body lies there).
	"trap_picky": {"type": "bool", "default": false},
	# A trap for large beasts (WildlifeTraps): the cover laid over a pit three cells a side and two deep, or a noose. With
	# `trap` and a slot for bait it calls them from afar; one that sets foot on it is caught whatever brought it. A pit
	# holds it `holds_days` days of the game, a noose as long as the creature's `tears_days`. Gone off, it is drawn as
	# `<model>_sprung`.
	"big_trap": {"type": "enum", "values": ["", "pit", "noose"], "default": ""},
	"holds_days": {"type": "float", "min": 0.0, "max": 30.0, "default": 0.0},
	# A live animal caught in a trap (a creature's `trapped`): let out by the action
	# button, tame.
	"alive": {"type": "bool", "default": false},
	# Set down on the bottom of water a cell deep, air over it (Placed.IN_WATER: a fish trap).
	"in_water": {"type": "bool", "default": false},
	# A fish trap (ActionsTame.step_fish_traps, backlog 2b.13): set down in water, it calls
	# the fish (swimmers with a `catch`) from this many cells, and one that swims into it
	# stays in it as its `catch`, `fish_trap.holds` at most. With `fish_trap.bait` in it a fish comes
	# FISH_LURE of the times, without FISH_BARE (one bait eaten a fish); far from every
	# player one of the fish of the water's biome is caught on average once in `fish_trap.days`
	# days with bait, FISH_BARE_DAYS times as long without.
	"fish_trap": {"type": "group", "fields": {
		"chance": {"type": "float", "old": "fish_trap", "min": 0.0, "default": 0.0},
		"holds": {"type": "int", "old": "fish_holds", "min": 1, "default": 3},
		"days": {"type": "float", "old": "fish_days", "min": 0.05, "default": 1.0},
		"bait": {"type": "ref:items", "old": "fish_bait", "soft": true, "default": "", "rel": "consumes"},
	}},
	# A crayfish trap (ActionsTame.step_night_traps, backlog 2г.17): set down in fresh water (never the
	# sea's), its `night_catch.item` crawls into it in the dark hours by itself, on average `night_catch.mean` in a
	# whole night with one of `night_catch.bait` in it (one eaten a catch), `night_catch.bare` of that without;
	# `night_catch.holds` at most. Frozen over, it catches nothing.
	"night_catch": {"type": "group", "fields": {
		"item": {"type": "ref:items", "old": "night_catch", "soft": true, "default": "", "rel": "produces", "via": "trap"},
		"mean": {"type": "float", "old": "night_mean", "min": 0.0, "default": 2.0},
		"bare": {"type": "float", "old": "night_bare", "min": 0.0, "max": 1.0, "default": 0.25},
		"holds": {"type": "int", "old": "night_holds", "min": 1, "default": 6},
		"bait": {"type": "list", "old": "night_bait", "of": "ref:items", "soft": true, "default": [], "rel": "consumes"},
	}},
	# A beehive (Hives, backlog 2в.11): a store set down that bees settle in by themselves in spring and
	# summer (its `hive.bees` put in a slot) on average in `hive.settle` days, where the flowers round it
	# within `hive.reach` cells (plants' and trees' `nectar`) come to at least `hive.bloom` of the full
	# bloom; settled, it fills with `hive.comb` at `hive.days` a day in full bloom in spring and summer (a share
	# of it in autumn, none in winter), `hive.holds` at most. Opened in a warm season without something that
	# `calms_bees` in the hand, the bees sting one at `hive.sting` of the times (the illness `hive.stung`).
	"hive": {"type": "group", "fields": {
		"days": {"type": "float", "old": "hive", "min": 0.0, "default": 0.0},
		"holds": {"type": "int", "old": "hive_holds", "min": 1, "default": 4},
		"reach": {"type": "int", "old": "hive_reach", "min": 2, "max": 32, "default": 16},
		"settle": {"type": "float", "old": "hive_settle", "min": 0.05, "default": 1.5},
		"bloom": {"type": "float", "old": "hive_bloom", "min": 0.0, "max": 1.0, "default": 0.15},
		"comb": {"type": "ref:items", "old": "hive_comb", "soft": true, "default": "", "rel": "produces"},
		"bees": {"type": "ref:items", "old": "hive_bees", "soft": true, "default": "", "rel": "produces"},
		"sting": {"type": "float", "old": "hive_sting", "min": 0.0, "max": 1.0, "default": 0.0},
		"stung": {"type": "ref:illnesses", "old": "hive_stung", "soft": true, "default": "", "rel": "produces"},
		# Settled, its bees pollinate what grows within `hive.reach`: a bed reaped there gives `hive.crop` more of
		# its harvest, a fruit tree `hive.fruit` more of each fruit shaken or fallen off it (shares, 0.25 a quarter).
		"crop": {"type": "float", "old": "hive_crop", "min": 0.0, "max": 4.0, "default": 0.0},
		"fruit": {"type": "float", "old": "hive_fruit", "min": 0.0, "max": 4.0, "default": 0.0},
	}},
	# Held in the hand, it keeps the bees of a hive opened from stinging (a smoker, a burning torch).
	"calms_bees": {"type": "bool", "default": false},
	# A wasp nest (Wasps, backlog 2г.2): the chance a shake of a tree in leaf outside winter drops it
	# instead of nothing (ActionsGather._from_tree); fallen, its swarm is out `swarm.time` seconds, chasing
	# the nearest one near the nest and stinging one it reaches once in `swarm.gap` seconds: `swarm.hurt`
	# health and the illness `swarm.stung`.
	"shaken_off": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0, "way": {"via": "gather", "from": "trees.leaves:broad", "act": "gather"}},
	"swarm": {"type": "group", "fields": {
		"time": {"type": "float", "old": "swarm_time", "min": 0.0, "default": 0.0},
		"gap": {"type": "float", "old": "swarm_gap", "min": 0.5, "default": 3.0},
		"hurt": {"type": "float", "old": "swarm_hurt", "min": 0.0, "default": 2.0},
		"stung": {"type": "ref:illnesses", "old": "swarm_stung", "soft": true, "default": "", "rel": "produces"},
	}},
	# A light is used up as it burns: once lit in a hand, one of the stack burns this
	# many seconds and is gone (Character.burning); 0 burns for ever.
	"burns": {"type": "float", "min": 0.0, "default": 0.0},
	# A light set down that warms a little (a lamp of soapstone): the degrees at its flame, down to nothing
	# Warmth.LAMP_REACH world units off (Warmth.lamp_heat).
	"heats": {"type": "float", "min": 0.0, "max": 26.0, "default": 0.0},
	# A light that is refilled, not used up (a lantern): burnt down, in a hand or set down,
	# it becomes `burns_to` (an empty one) instead of being gone; an empty one becomes
	# `refills_to` (the full one) for one item of `lamp_oil` (tar, fat) from the bag
	# (Character.refuel, Placed.refuel_light).
	"burns_to": {"type": "ref:items", "default": "", "rel": "becomes"},
	"refills_to": {"type": "ref:items", "default": "", "rel": "becomes"},
	"lamp_oil": {"type": "bool", "default": false},
	# An empty light refilled with this item only (a candle into a carved pumpkin), not with lamp oil.
	"refill_with": {"type": "ref:items", "soft": true, "default": "", "rel": "consumes"},
	# Worn on the body (Inventory.wear): the slot it goes in; a bag on the back adds
	# `bag_slots` to the slots of the bag the character always has, a quiver has slots of its own (`quiver_slots`).
	"wear_on": {"type": "enum", "values": ["", "head", "body", "legs", "feet", "back", "neck", "wrists", "ornament", "quiver"], "default": ""},
	# Clothes: how many degrees warmer the body is in it (Warmth.clothes; half when wet).
	"warmth": {"type": "float", "min": 0.0, "default": 0.0},
	# Worn on the feet: the share of the slowing of deep snow it takes off (snowshoes), and so
	# of the toil of walking in it (Body.snow_grip, Character.update).
	"snow_walk": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# Worn on the feet: the share of the slowing of shallow water and of a bog it takes off (rubber
	# boots; Body.wade_grip).
	"wade_walk": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# Worn on the feet: skates. How many times faster the body goes on ice (0: not skates), and the share of
	# the pace left walking on the ground in them (Body.skate, Body.skate_land, Character.update).
	"skate": {"type": "float", "min": 0.0, "max": 4.0, "default": 0.0},
	"skate_land": {"type": "float", "min": 0.1, "max": 1.0, "default": 1.0},
	# Worn: the share of the wetting of rain and snow it keeps off (a tarred cloak; the best
	# of what is worn counts, Character._warm); none in water. Below 0: it soaks them up, the
	# body gets so much wetter (a down jacket).
	"rain_guard": {"type": "float", "min": -1.0, "max": 1.0, "default": 0.0},
	# Worn: it holds the body up in the water (a swimming vest), so it floats higher (Body.BUOYED),
	# swimming takes this share less of the stamina, and with none left it does not drown.
	"buoys": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	# Worn: how many degrees of the sun's heat its shade takes off by day under the open sky, never
	# cooler than comfort (a straw hat; the best of what is worn counts, Warmth.sun_shade).
	"sun_guard": {"type": "float", "min": 0.0, "max": 30.0, "default": 0.0},
	# Worn: a faint glow round the body in the colour of its `cold_light` (a crystal pendant), as far as this
	# many units; the farthest of what is worn shines when no light is held (Character.light_worn), dimmer
	# than one held and with no shadow (Sky.WORN_ENERGY).
	"worn_light": {"type": "float", "min": 0.0, "default": 0.0},
	# Kept in the bag: the marks of the bearer's own things (the nearest bed, fire, chest and station) and of
	# their own land stay at the edge of the minimap while beyond it, and the north shows there (a compass,
	# Minimap.draw_homes).
	"compass": {"type": "group", "fields": {
		"points": {"type": "bool", "old": "compass", "default": false},
		# A compass keeping only these kinds of the bearer's things at the minimap's edge (Minimap.HOME_KINDS: bed,
		# fire, chest, station, land; none listed: all of them), and whether it shows the north (a needle floating in
		# a bowl of water keeps only the bed and the fire, and shows no wind rose).
		"keeps": {"type": "list", "old": "compass_keeps", "of": "word", "default": []},
		"rose": {"type": "bool", "old": "compass_rose", "default": true},
		# Seconds of play of the way walked a compass shows on the maps as a line (Minimap.draw_trail; without one only
		# the last minute shows, dotted).
		"trail": {"type": "float", "old": "compass_trail", "min": 0.0, "max": 1800.0, "default": 600.0},
	}},
	# Set down, or on a table (`on_table`), a touch rings it with `bell.sound` (a bell, Placed.ring, tap_top): every
	# player within this many cells hears it, the farther the quieter, and the ringer and their team see where it rang
	# at the edge of the minimap for `bell.call` seconds.
	"bell": {"type": "group", "fields": {
		"reach": {"type": "float", "old": "bell_reach", "min": 0.0, "default": 0.0},
		"sound": {"type": "sound", "old": "bell_sound", "default": ""},
		"call": {"type": "float", "old": "bell_call", "min": 0.0, "max": 600.0, "default": 60.0},
	}},
	# A musical instrument (decision 210, Music): held, «Play» opens the music window. `instrument` is the
	# melody's track it plays along to someone who started (Melody.TRACKS, "" none); a note of row r is
	# `instrument.sound` played at the pitch of r's semitones over C4 (Melody.semi_of) times `instrument.bend`, moved
	# `instrument.octave` octaves (the sample's own note: 0 for C4); with `instrument.high` the rows from the octave's
	# top C up play that sound, each half counting its semitones from its own C (a drum's low and high
	# strokes). `instrument.hold`: the sound is cut at the note's end (a pipe's breath), else it rings out.
	# `instrument.lowest`, `instrument.highest`: the keys played live, in semitones over C4 (the piano scrolls to them).
	"instrument": {"type": "group", "fields": {
		"kind": {"type": "enum", "old": "instrument", "values": ["", "pipe", "gusli", "drum", "flute", "kalimba", "lyre", "bells"], "default": ""},
		# The figure's animation while it plays (player.yaml `animations`, shown as a gesture: Gestures.of).
		"anim": {"type": "string", "old": "play_anim", "default": ""},
		"sound": {"type": "sound", "old": "note_sound", "default": ""},
		"high": {"type": "sound", "old": "note_high", "default": ""},
		"octave": {"type": "int", "old": "note_octave", "min": -3, "max": 3, "default": 0},
		"bend": {"type": "float", "old": "note_bend", "min": 0.0, "max": 2.0, "default": 1.0},
		"hold": {"type": "bool", "old": "note_hold", "default": false},
		"lowest": {"type": "int", "old": "note_lowest", "min": -12, "max": 36, "default": -12},
		"highest": {"type": "int", "old": "note_highest", "min": -12, "max": 36, "default": 36},
	}},
	# Clothes on the figure: the picture sprites/worn/<look>.png of the bundle, laid
	# over the body by where it is worn (Figure.dressed); none: not seen on it.
	"look": {"type": "string", "default": ""},
	# A thing that can be dyed (clothes, jewellery of cloth, leather, straw, beads): the
	# three colours of its cloth, light, middle and dark, as its icon and its `look` are
	# drawn in (the trim keeps its own); a dye takes their place (Inventory.dye_of).
	"cloth": {"type": "list", "of": "color", "len": 3, "default": []},
	# The colours of its model (`model`) that a dye takes (VoxelModel.dyed), the main one first; and how much of
	# the dye's colour they take (painted wood keeps its grain).
	"model_cloth": {"type": "list", "of": "color", "default": []},
	"dye_strength": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.75},
	# The colours of its model that a dye leaves but for turning them, once it is dyed, into those of `dyed_trim` one
	# for one (carving, pale on painted wood).
	"model_trim": {"type": "list", "of": "color", "default": []},
	"dyed_trim": {"type": "list", "of": "color", "default": []},
	# A dye: the three shades, light, middle and dark, a thing dyed with it is in.
	"dye": {"type": "list", "of": "color", "len": 3, "default": []},
	# A dye's three shades on a canvas (Picture), light, middle and dark: plainer, brighter colours
	# than its cloth's (user 2026-12-16); none: its `dye` shades.
	"paint": {"type": "list", "of": "color", "len": 3, "default": []},
	# Pebbles a mosaic is laid of (`mosaic`): the three shades of their stone, light, middle and dark.
	"pebbles": {"type": "list", "of": "color", "len": 3, "default": []},
	# A find (a material's `finds`) that comes out only where the column's biome is one
	# of these (chalk on the plateau and the shore), or, a kind of cave, in the rock round its halls (obsidian in
	# a lava cave); none: wherever the material is.
	"found": {"type": "group", "fields": {
		"lands": {"type": "list", "old": "found_in", "of": "ref:biomes", "soft": true, "default": [], "rel": "lives_in"},
		# A find that comes out only this many levels deep or more (ActionsDig.depth: under the
		# sea's level, or under the ground above it in its column); 0: at any depth.
		"below": {"type": "int", "old": "found_below", "min": 0, "max": 60, "default": 0},
		# A find that comes out only under a tool with this power at least (obsidian in the rock of a lava cave, a steel
		# pickaxe): a weaker one breaks it with the rock; 0: under any that digs the cell.
		"power": {"type": "int", "old": "found_power", "min": 0, "default": 0},
	}},
	# A fossil: the first one in the bag opens the knowledge book's article on fossils
	# (Knowledge event "fossil").
	"fossil": {"type": "bool", "default": false},
	# A thing a storm washes up on the sea's sandy shore (Storms.wash_up): the chance a shore
	# column gets one in a day of full wind, lying there `washed_days` days before the sea
	# takes it back; 0: never washed up.
	"washes_up": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0, "way": {"via": "wash", "from": "materials.role:beach"}},
	"washed_days": {"type": "float", "min": 0.1, "max": 60.0, "default": 3.0},
	# Lying on the ground it glints now and then while someone walks near (a little star
	# twinkling on its glass, the client's DropGlints): at most this many pixels over the
	# ground; 0: no glint.
	"glint": {"type": "int", "min": 0, "max": 16, "default": 0},
	# A shellfish in the sand (Shellfish): the chance a cell of wet sand at the water's edge
	# breathes bubbles with one of it on a given game day, dug up with the sand; it lives by
	# the water `burrows.by`, the sea's or a lake's and a river's (fresh); 0: none.
	"burrows": {"type": "group", "fields": {
		"share": {"type": "float", "old": "burrows", "min": 0.0, "max": 0.5, "default": 0.0, "way": {"via": "dig", "from": "materials.role:beach"}},
		"by": {"type": "enum", "old": "burrows_by", "values": ["sea", "fresh"], "default": "sea"},
		# How many of it such a cell gives when dug ([least, most]).
		"count": {"type": "list", "old": "burrows_count", "of": "int", "len": 2, "min": 1, "max": 10, "default": [1, 1]},
	}},
	# A thing opened from the bag (the message bottle, Treasure.open): what it gives instead
	# of itself; none: it is not opened.
	"opens": {"type": "group", "fields": {
		"to": {"type": "amounts", "old": "opens_to", "of": "ref:items", "default": {}, "rel": "becomes", "via": "open"},
		# A thing opened from the bag gives, by `opens.other_chance`, `opens.other` in the place of the
		# note with words among its `opens.to` (a sheet of notes instead of a traveller's note).
		"other": {"type": "ref:items", "old": "opens_or", "soft": true, "default": "", "rel": "becomes", "via": "open"},
		"other_chance": {"type": "float", "old": "opens_or_chance", "min": 0.0, "max": 1.0, "default": 0.0},
	}},
	# A note that comes with its words (Treasure.open): the texts one of which it is given
	# with, kept as its slot's text and read in the bag.
	"notes": {"type": "list", "of": "string", "default": []},
	# A sheet of notes (Treasure.open, SeaTune): given with a number, kept as its slot's text,
	# from which a tune is composed, read in the bag, heard and saved to the player's melodies;
	# its tune is named one of these texts (by its number).
	"tune_titles": {"type": "list", "of": "string", "default": []},
	# A piece of a map (Treasure.open): given with a spot this many cells away, [least,
	# most], kept as its slot's text and marked on its holder's minimap and map; `treasure`
	# is buried there (WorldData.buried), found by whoever digs there first.
	"treasure_map": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 1000, "default": []},
	"treasure": {"type": "ref:items", "soft": true, "default": "", "rel": "produces"},
	# A chest found full (Treasure.fill): `loot_count` things, [least, most], each picked
	# by these shares, a thing of a bundle left out of the world skipped.
	"loot": {"type": "shares", "of": "ref:items", "soft": true, "default": {}, "rel": "produces"},
	"loot_count": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 20, "default": [1, 1]},
	# A bottle a player sends by sea (SeaPost): a written note and at most one thing put into
	# it (its `storage`), each thing weighing at most `cast_weight`, it is thrown into the sea
	# by its button in the bag and sails as `casts_to` (a sealed bottle, opened in the bag:
	# its `sea_post`). It washes up in a storm `sails_days` after near another player, or near
	# the one who threw it once `sails_home_days` have gone by with nobody else to find it.
	"casts_to": {"type": "ref:items", "soft": true, "default": "", "rel": "becomes", "via": "cast"},
	"cast_weight": {"type": "float", "min": 0.0, "max": 10.0, "default": 0.5},
	"sails_days": {"type": "float", "min": 0.0, "max": 60.0, "default": 3.0},
	"sails_home_days": {"type": "float", "min": 0.0, "max": 200.0, "default": 20.0},
	# A sealed bottle from the sea (SeaPost.open): its slot's text keeps the note and the thing
	# put into it; opened it gives them and its `opens.to` (the empty bottle).
	"sea_post": {"type": "bool", "default": false},
	# A sky lantern (SkyLanterns): its shape ("" for none); how high it climbs over where it was let go and how fast it
	# goes in the wind (world units; a share of the wind's pace). A written note put into it (its `storage`) comes down as
	# `sky_lantern.lands_as` (`sea_post` too, and `sky_post`: the sea does not take it back) and lies `sky_lantern.lies_days`. Its `cloth`
	# is its paper's colour.
	"sky_lantern": {"type": "group", "fields": {
		"kind": {"type": "enum", "old": "sky_lantern", "values": ["", "dome", "round", "box"], "default": ""},
		"height": {"type": "float", "old": "sky_height", "min": 0.5, "max": 20.0, "default": 9.0},
		"drift": {"type": "float", "old": "sky_drift", "min": 0.0, "max": 3.0, "default": 0.6},
		"lands_as": {"type": "ref:items", "old": "sky_lands_as", "soft": true, "default": "", "rel": "becomes", "via": "fly"},
		"lies_days": {"type": "float", "old": "sky_lies_days", "min": 0.1, "max": 60.0, "default": 10.0},
	}},
	"sky_post": {"type": "bool", "default": false},
	# A little chest a player buries with things in it from the bag (OwnTreasure): the map of the place they are
	# given (its `own_map`).
	"buries_to": {"type": "ref:items", "soft": true, "default": "", "rel": "becomes", "via": "bury"},
	# The map of a treasure a player buried: its slot's text keeps the spot, a drawing of it and its maker's hint.
	"own_map": {"type": "bool", "default": false},
	# How many of it a tree burnt down by a forest fire leaves by its stump (Wildfire:
	# charcoal, ash); 0: none.
	"after_fire": {"type": "int", "min": 0, "max": 10, "default": 0},
	# What nature drops of it (a storm's branches, ripe fruit fallen, berries knocked off)
	# lies this many days before it is gone, rotted or hidden in the grass (audit DATA-102).
	"lies_days": {"type": "float", "min": 0.1, "max": 60.0, "default": 3.0},
	# A dye vat: set down, a thing from the bag is dyed anew at it with a dye, or washed
	# back to its own colours with one of this item (Workshop.redye).
	"washes": {"type": "ref:items", "soft": true, "default": "", "rel": "requires"},
	# A dye vat's reach in cells: the things set down that can be dyed (furniture, a stool) this near it are
	# dyed anew or washed where they stand (Workshop.placed_to_redye).
	"dye_reach": {"type": "float", "min": 0.0, "max": 16.0, "default": 6.0},
	# A fire (`fire.most`) that burns down to the end leaves these on its cell (ash;
	# WorldActions.leave_ashes); one put out by rain or a hand leaves none.
	"ashes": {"type": "amounts", "of": "ref:items", "soft": true, "default": {}, "rel": "drops", "via": "burn"},
	# A thing of snow set down (a snowman): it melts these many days in air of
	# Placed.MELT_WARM degrees (faster when warmer, not at all in frost), drawn sinking
	# stage by stage, and when it has melted through it is gone and leaves `melts_to`
	# on its cell (WorldActions.leave_melted); 0 never melts. Taken up only whole.
	"melts": {"type": "float", "min": 0.0, "default": 0.0},
	"melts_to": {"type": "amounts", "of": "ref:items", "soft": true, "default": {}, "rel": "drops", "via": "melt"},
	"bag_slots": {"type": "int", "min": 0, "default": 0},
	# A quiver (`wear_on: quiver`): this many slots of its own, for the shot `quiver_of` and what stands for it alone
	# (Inventory.quiver).
	"quiver_slots": {"type": "int", "min": 0, "max": 12, "default": 0},
	"quiver_of": {"type": "ref:items", "default": "", "rel": "holds"},
	# Bedding: kept in the bag, sleep rests this many times faster (the best one counts,
	# Character.sleep_rate); 1 is none.
	"bedding": {"type": "float", "min": 1.0, "default": 1.0},
	# A shelter set down (a tent): its square keeps the rain and the snow off a body in it as
	# a roof does (Character._roofed, Placed.shelter_at); bodies walk in, only its floor is
	# solid; a bed in it is no place to come back at after death (Character.find_respawns).
	"shelter": {"type": "bool", "default": false},
	# An arch set down (two tusks over a way): bodies walk under it, only what stands on the ground in its own column
	# of voxels is solid (Placed.read_footprints).
	"arch": {"type": "bool", "default": false},
	# A greenhouse set down (backlog 2g item 21): the crops on the beds of its square live through
	# the winter and grow there at this share of their pace; no rain or snow falls on them
	# (ActionsFarm, Placed.greenhouse_over). 0 is none. `greenhouse_warm`: the pace there in
	# the warm seasons (user pick 2026-12-17: a little faster than outside).
	"greenhouse": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"greenhouse_warm": {"type": "float", "min": 1.0, "max": 4.0, "default": 1.0},
	# A scarecrow set down: the birds that peck ripe beds (a creature's `pecks`) keep off the beds within this
	# many cells of it and fly off from there (Placed.is_scarecrow; 0: not a scarecrow).
	"scares_birds": {"type": "float", "min": 0.0, "default": 0.0},
	# A weather vane set down: its arrow shows where the wind comes from, and a tap tells the
	# wind and a storm the weather holds ahead (Clock.storm_in; Placed.is_vane).
	"vane": {"type": "bool", "default": false},
	# A wind chime set down: heard within this many cells (0: none) as the wind rings it, from `chime.calm`
	# rings a minute in a light breeze to `chime.gale` in a gale (Clock.storm_wind; WindChimes).
	"chime": {"type": "group", "fields": {
		"rate": {"type": "float", "old": "chime", "min": 0.0, "default": 0.0},
		"calm": {"type": "float", "old": "chime_calm", "min": 0.0, "default": 3.0},
		"gale": {"type": "float", "old": "chime_gale", "min": 0.0, "default": 30.0},
	}},
	# A kite held in the hand in use: it flies on a cord this long (world units; 0: not a kite) downwind of
	# the one holding it, once the wind (Clock.storm_wind) reaches `kite.lift`, its cord at `kite.low` degrees
	# over the ground, steeper with the wind up to `kite.high` at `kite.full`, pressed down to `kite.gale` by a gale; in still air or under a roof it
	# falls (KiteView). Two of its panels are of its `cloth` (dyed as a cloth thing is), two of `kite.trim`.
	"kite": {"type": "group", "fields": {
		"line": {"type": "float", "old": "kite_line", "min": 0.0, "default": 0.0},
		"lift": {"type": "float", "old": "kite_lift", "min": 0.0, "default": 0.25},
		"full": {"type": "float", "old": "kite_full", "min": 0.0, "default": 1.6},
		"low": {"type": "float", "old": "kite_low", "min": 0.0, "default": 25.0},
		"high": {"type": "float", "old": "kite_high", "min": 0.0, "default": 65.0},
		"gale": {"type": "float", "old": "kite_gale", "min": 0.0, "default": 24.0},
		"trim": {"type": "color", "old": "kite_trim", "default": null},
	}},
	# A rope with a grappling hook held in the hand in use (backlog 2к item 10): a tap on a cliff throws its hook
	# onto the edge and the rope hangs down the face at most this many cells (0: not a rope), climbed like a
	# ladder (Ropes); it hangs at most `rope.reach` cells across from the thrower.
	"rope": {"type": "group", "fields": {
		"length": {"type": "int", "old": "rope", "min": 0, "max": 16, "default": 0},
		"reach": {"type": "float", "old": "rope_reach", "min": 0.0, "default": 3.0},
		# One only hung down from the edge one stands on, never thrown up.
		"down": {"type": "bool", "old": "rope_down", "default": false},
	}},
	# Zip lines (backlog 2аг line 13, Zips): the rope, held in the hand at a post, spans at most `zip` cells between two
	# posts (0: no such rope); a post set down holds its end `zip_high` voxels over the ground (8 a cell; 0: no post); an
	# arrow that carries the rope's end over is shot from a bow (`stands_for` its ammo) and stands in the ground as its
	# `sticks_as`, whose `lies_as` it is.
	"zip": {"type": "int", "min": 0, "max": 64, "default": 0},
	"zip_high": {"type": "int", "min": 0, "max": 40, "default": 0},
	"sticks_as": {"type": "ref:items", "default": "", "rel": "becomes"},
	# A bird call, blown from the hand (Gestures.BIRD_CALL) in `bird_call_sound`: the nearest flock on its way (a phenomenon's
	# `flocks`) that hears it, so many cells off, turns and comes down near the one who blew it
	# (WildlifeFlight.call_flock); 0: not a bird call.
	"bird_call": {"type": "int", "min": 0, "max": 128, "default": 0},
	"bird_call_sound": {"type": "sound", "default": ""},
	# A sundial set down: its shadow turns with the sun, a tap tells the hour (Placed.is_sundial); never turned.
	"sundial": {"type": "bool", "default": false},
	# A clock set down: a tap tells the hour by night and under clouds too, and it strikes every hour,
	# heard within this many cells (0: no clock; the client's GardenDecor).
	"strikes": {"type": "float", "min": 0.0, "default": 0.0},
	# A training thing set down (a straw dummy, a straw target): a blow at it (a dummy) or a shot that hits it (a
	# target) teaches the skill of this work role ("": none) `train.share` of what the same at a beast would, only
	# while that skill is below level `train.until` (Training).
	"train": {"type": "group", "fields": {
		"kind": {"type": "word", "old": "trains", "default": ""},
		"share": {"type": "float", "old": "train_share", "min": 0.0, "max": 1.0, "default": 0.5},
		"until": {"type": "int", "old": "train_until", "min": 0, "max": 10, "default": 4},
	}},
	# A target set down: shots hit it, and up to this many arrows or stones stick in it till a touch takes them
	# back (0: not a target; Training).
	"target": {"type": "int", "min": 0, "max": 12, "default": 0},
	# The kind the bag and the craft tab sort and filter it by (a key of Items.CATEGORIES); ""
	# derives it from what the item does (Items.category).
	"category": {"type": "enum", "values": ["", "stations", "furniture", "decor", "building", "tools", "light",
		"gear", "materials", "blocks", "food", "heal", "plants", "music"], "default": ""},
	# Its picture stands for its kind on the tabs of the bag and the craft tab (the first
	# such item of the kind; none: the first item of the kind, Items.of_category).
	"tab_icon": {"type": "bool", "default": false},
	# `special`: had in ways the content graph does not see (a quest, a trade), so it is
	# no item without a source.
	"source": {"type": "enum", "values": ["", "special"], "default": "", "way": {"via": "special"}},
	# The era of progress the item opens (a station, the first tool of a new material, a new
	# material); the content graph derives the era of the rest and holds it to this one.
	"era": {"type": "ref:eras", "soft": true, "default": "", "rel": "in_era"},
}
