extends RefCounted
## The first part of the mods' data (content.gd, which says how mods, bundles and their
## records are laid out and loaded): the schema of every kind of record (SCHEMAS), the
## links a reference names (RELATIONS, ACTIONS), the fields every record and manifest
## has, and the questions about a kind's fields: its whole schema, its reference fields,
## the kind a reference names, the ids a record names, a qualified id.
##
## The mods' data is one script split by topic (decision 168, as decision 145):
## content_schema.gd <- content_fields.gd <- content_mods.gd <- content.gd; each part
## extends the one before and calls only what it or an earlier part defines, and callers
## know only content.gd.

## Field types: bool, int, float, string, word (a lowercase word, an open class: a tool's,
## a station's; a mod may bring a new one), color ("#rrggbb"), vec3 ([x, y, z]),
## enum (one of `values`), list (of `of`, with `len` or at `least` so many items),
## ref:<kind> (an id of a record of that kind; an empty default means none; `soft` when
## the record lives without it; `rel` names the link and `via` the action, see RELATIONS),
## (any field) `way` {via, from, tool, act}: set (not its default), the record comes about by `via` (an action, or
## "wash", "net", "special"...) from what `from` names ("<kind>.<field>:<value>": every record of the kind with
## that value; "<kind>.@<field>": the one the record's own field names), with a tool of class `tool` in the bag
## (the content's ways, content_ways.gd),
## sound (the bare name of a sound, found at play time in
## the last loaded bundle that has one), amounts (a mapping of ids of `of` to how many,
## at least 1 each), shares (a mapping to shares 0..1: of the names in `keys`, or of ids of
## `of`), entries (a list of mappings, each with the fields of `fields`, checked like a
## record's: the camp of a start). `min`/`max` bound numbers, in a list each item. A field
## without `default` is required. `id` and `title` are implied for every kind.
const SCHEMAS := {
	"materials": {
		"solid": {"type": "bool", "default": true},
		"roof": {"type": "bool", "default": true},
		"slope": {"type": "bool", "default": false},
		"hotbar": {"type": "int", "min": 0, "default": 0},
		"corners": {"type": "enum", "values": ["sharp", "soft", "round"], "default": "sharp"},
		# How the edges of natural ground of the material were drawn (sharp, round, bevel; a width edge_size,
		# in blocks). Nothing reads them since the rounded terrain went out with the blocky slopes
		# (2026-11-20); the fields stay so that the mods' data that has them still loads.
		"edge": {"type": "enum", "values": ["sharp", "round", "bevel"], "default": "sharp"},
		"edge_size": {"type": "float", "min": 0.0, "max": 0.5, "default": 0.0},
		"role": {"type": "enum", "values": ["none", "beach", "bank", "scree", "snow", "peat", "salt", "ice", "ore", "trunk", "crown", "bed", "bed_wet", "mycelium", "moss", "coral", "meteorite", "meteorite_hot"], "default": "none"},
		# An ore's share of the veins in the rock, against the other ores' (role ore).
		"veins": {"type": "float", "min": 0.0, "default": 1.0},
		# An ore's share of the veins in the rock of a far island (islands 1), -1: as `veins`.
		"island_veins": {"type": "float", "min": -1.0, "default": -1.0},
		"priority": {"type": "int", "min": 0, "max": 15, "default": 0},
		"ground": {"type": "enum", "values": ["none", "soil", "sand", "rock"], "default": "none"},
		"drains": {"type": "bool", "default": false},
		# Over 0 its borders with other ground scatter in single grains (dust, Mat.BORDERS).
		"fray": {"type": "int", "min": 0, "max": 7, "default": 0},
		# Over 0 its borders are ragged on the sides of cells too (ore in the rock); 0 keeps
		# them straight there (built blocks).
		"side_fray": {"type": "int", "min": 0, "max": 7, "default": 0},
		# Its borders with other ground wind in long waves (a trodden path; Mat.BORDERS).
		"wavy": {"type": "bool", "default": false},
		# Molten rock: its tops and sides are drawn flowing, plates of crust drifting on it,
		# bright waves running over it and bubbles bursting (lava; world.gdshader MOLTEN).
		"molten": {"type": "bool", "default": false},
		# A laid pattern (boards, roof tiles, setts, bricks): its tiles are never mirrored, so the
		# courses run on unbroken, and marks of wear lie over them instead, each kind its own
		# (wood: knots, grain, stains, splits; tile: lichen, chips, cracks; stone: cracks,
		# chips, damp, moss in the joints; lime: spots where it has come off, runs of rain; metal:
		# plates of their own tone, dents, scratches, tarnish; block: stone in blocks of a cell, six-sided
		# on top; world.gdshader wear_mark, bond); none for natural ground.
		"wear": {"type": "enum", "values": ["none", "wood", "tile", "stone", "lime", "metal", "block"], "default": "none"},
		# Natural ground: the kind of marks strewn over its tiles so that they do not repeat (stones,
		# cracks, roots, lichens, layers of a wall; Mat.MARKS, tools/art/ground_marks, world.gdshader
		# ground_marks); none for what is laid by hand.
		"marks": {"type": "enum", "values": ["none", "soil", "turf", "moss", "sand", "clay", "rock", "basalt", "ice", "snow", "salt", "peat", "ash", "scree", "mycelium", "reef",
			"copper", "tin", "iron", "silver", "gold", "platinum", "bed"], "default": "none"},
		# Chalk, charcoal and ochre draw on its walls and floors (Drawings).
		"draws": {"type": "bool", "default": false},
		# Under snow the lines of its top's texture darker than this show through as the snow's
		# blue shade (roof tiles' courses, joints of paving, gaps of boards; world.gdshader
		# SNOW_RELIEF); kept in steps of 0.02 from 0.22; 0 for none.
		"snow_relief": {"type": "float", "min": 0.0, "max": 0.34, "default": 0.0},
		"layers": {"type": "int", "min": 0, "max": 8, "default": 0},
		"texture": {"type": "string", "default": ""},
		"item": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "dig"},
		"dig": {"type": "enum", "values": ["hand", "shovel", "pickaxe", "axe", "none"], "default": "pickaxe"},
		"hardness": {"type": "int", "min": 0, "default": 1},
		# The work a cell takes to break: a swing of a tool whose power is less takes
		# toughness / power times its time (Tools.swing_time); 0 means as hard as `hardness`.
		"toughness": {"type": "float", "min": 0.0, "default": 0.0},
		"bonus": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "dig"},
		"bonus_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# Things found now and then in a cell dug out of the world as it grew (not one a
		# player put there): item -> the chance (0..1) one of it comes out with the cell.
		"finds": {"type": "shares", "of": "ref:items", "soft": true, "default": {}, "rel": "drops", "via": "dig"},
		"mow": {"type": "ref:materials", "default": "", "rel": "becomes", "via": "mow"},
		"mow_gives": {"type": "amounts", "of": "ref:items", "soft": true, "default": {}, "rel": "drops", "via": "mow"},
		# A trodden path (ActionsDig.wear): the material the top of natural ground becomes
		# where bodies walked over it `tread_steps` times (half as many cut the grass short),
		# and how many days a path nobody walks takes to turn back into the material it was
		# (`overgrow_days` of the path; 0 never). The steps are forgotten over the same days.
		"tread": {"type": "ref:materials", "soft": true, "default": "", "rel": "becomes", "via": "tread"},
		"tread_steps": {"type": "int", "min": 1, "default": 40},
		"overgrow_days": {"type": "float", "min": 0.0, "default": 0.0},
		# A forest fire (Wildfire): the material the top of natural ground becomes where the
		# fire went over it (grass into scorched ground); the scorched ground grows back into
		# what it was its own `overgrow_days` after the fire (ActionsNature.overgrow).
		"scorch": {"type": "ref:materials", "soft": true, "default": "", "rel": "becomes", "via": "burn"},
		# The stages of a burn: scorched ground with a `regrow` turns into it after `regrow_days`
		# (fresh ash, then an old burn with morels, then one green with fireweed), the last stage
		# back into what burnt after its own `overgrow_days` (ActionsNature._scorch_back).
		"regrow": {"type": "ref:materials", "soft": true, "default": "", "rel": "becomes", "via": "burn"},
		"regrow_days": {"type": "float", "min": 0.0, "default": 0.0},
		# Entering this stage of a burn, the share of its cells where a seed of the nearest tree
		# takes root as its sapling (young trees on a burn).
		"saplings": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# How fast a body walks on top of it, against 1 (a path is quicker; Body.speed_at).
		"pace": {"type": "float", "min": 0.5, "max": 2.0, "default": 1.0},
		# A road (decision 210): its item, placed, is laid into the top of natural loose
		# ground in place of it, keeping the ground's slope (ActionsBuild.lay_spot), not set
		# on it; dug, it leaves earth; with `decay` it rots into earth where nobody tends it.
		"laid": {"type": "bool", "default": false},
		"step": {"type": "sound", "default": ""},
		"hit": {"type": "sound", "default": ""},
		# How brightly it shines by itself, 0..1 (lava, crystals): world.gdshader draws its
		# faces lit however dark it is round them (Mat.GLOW in shader_bits).
		"glow": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# The colour of the light it casts round itself where it shows to the air, day and
		# night (lava, crystals: GlowLights at the cells nearest the view); none by default.
		"light": {"type": "color", "default": null},
		# The colour of the flames that burn on it by night round the molten rock of a crater (CraterFires: the blue
		# of volcanic sulphur); none by default.
		"rim_flame": {"type": "color", "default": null},
		# Voxel models (`models/<name>.png` of its mod) drawn in place of its cube, one of them by
		# the cell: standing on the floor, hanging upside down from a roof (a crystal's druses,
		# ModelCells); the cell itself stays a whole block to walk and dig. None by default.
		"models": {"type": "list", "of": "string", "default": []},
		# The colour of the star ore of it shows through the stone to a skilled digger (the
		# miner's sense, OreSense); none: its texture's colour, lighter.
		"glint": {"type": "color", "default": null},
		# Health a touch of it takes (lava): stepping on it or into it burns the body and
		# throws it back (Character._touch_hot), and a thing dropped on it burns up.
		"burns": {"type": "float", "min": 0.0, "max": 20.0, "default": 0.0},
		# How fast a built cell of it decays where nobody tends it (Decay, decision 186
		# 16А): stages per Rules.building_decay_days of neglect; 0 never (the ground,
		# trees, ores: nature is not touched).
		"decay": {"type": "float", "min": 0.0, "max": 10.0, "default": 0.0},
	},
	"items": {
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
		# Cooking out of anything (Dishes): an item with a `pot` kind goes into a pot over the fire, `pot_amount` of them
		# at once, as filling as `pot_food` each (0: as its `food`). An item with `pot_dish` is what a pot makes of them: the
		# first by `pot_rank` whose kinds `pot_has` and tastes `pot_tastes` are all in it, `pot_bowls` of it in `pot_time`
		# seconds at `pot_at` with a tool `pot` and `pot_water`, from level `pot_level` of cooking on; it is `pot_share`
		# times as filling as what went in says, and its `warms` and `drink` are what the kinds add to. Its own `food` is
		# that of a bowl nobody knows the products of.
		"pot": {"type": "ref:pot_kinds", "soft": true, "default": "", "rel": "becomes"},
		"pot_amount": {"type": "int", "min": 1, "max": 10, "default": 1},
		"pot_food": {"type": "float", "min": 0.0, "max": 100.0, "default": 0.0},
		# How it is drawn over the rim of the bowl (the client's DishIcons): its shape ("": its kind's) and its colour (none: its
		# kind's), which goes into the broth.
		"pot_look": {"type": "enum", "values": ["", "meat", "fish", "root", "round", "head", "cap", "berries", "honey", "ears", "milk"], "default": ""},
		"pot_color": {"type": "color", "default": null},
		"pot_dish": {"type": "bool", "default": false, "way": {"via": "cook", "tool": "pot"}},
		"pot_has": {"type": "list", "of": "ref:pot_kinds", "soft": true, "default": [], "rel": "consumes"},
		"pot_tastes": {"type": "list", "of": "enum", "values": ["sweet", "savory"], "default": []},
		"pot_rank": {"type": "int", "min": 0, "max": 1000, "default": 100},
		"pot_share": {"type": "float", "min": 0.1, "max": 2.0, "default": 1.0},
		"pot_bowls": {"type": "int", "min": 1, "max": 5, "default": 2},
		"pot_time": {"type": "float", "min": 1.0, "max": 60.0, "default": 5.0},
		"pot_level": {"type": "int", "min": 0, "max": 10, "default": 2},
		"pot_at": {"type": "ref:items", "soft": true, "default": "", "rel": "requires_station"},
		"pot_water": {"type": "ref:items", "soft": true, "default": "", "rel": "consumes"},
		# A drink that makes one a little drunk: each one drunk adds this much (Vitals.drink_strong;
		# past a few the walk sways for a while). Fermenting (the "Fermenting" bundle): set in a
		# store with `brews` (a fermenting barrel), it turns into `ferments_to` after `ferments`
		# game days there (Inventory.ferment); elsewhere it waits, and spoils as food. One that names
		# its store in `ferments_in` (a young cheese its press) ripens there alone, and a store that is
		# `brews_picky` works on nothing but what names it (Items.ferments_at), as a snare is picky.
		"strong": {"type": "float", "min": 0.0, "max": 5.0, "default": 0.0},
		"ferments": {"type": "float", "min": 0.0, "default": 0.0},
		"ferments_to": {"type": "ref:items", "default": "", "rel": "becomes"},
		"ferments_in": {"type": "ref:items", "soft": true, "default": "", "rel": "requires_station"},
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
		"burning_shot": {"type": "float", "min": 0.0, "max": 60.0, "default": 0.0},
		"shot_power": {"type": "int", "min": 0, "max": 20, "default": 0},
		"spent": {"type": "ref:items", "default": "", "rel": "becomes"},
		# A thing thrown for fun (a snowball): it breaks up into bits of this material where it meets something, hurts no
		# one and leaves nothing lying there; another player hit is wet by `hit_wets` (0..1) and loses `hit_chills` of the
		# body's warmth, never past what a game may do to them (Character.pelted).
		"bursts": {"type": "ref:materials", "soft": true, "default": "", "rel": "becomes"},
		"hit_wets": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"hit_chills": {"type": "float", "min": 0.0, "max": 30.0, "default": 0.0},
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
		"fire": {"type": "bool", "default": false},
		"repairs": {"type": "bool", "default": false},
		# The best quality (1..100) a thing made at this station can be (Quality.made).
		"quality_cap": {"type": "int", "min": 1, "max": 100, "default": 100},
		"serves": {"type": "list", "of": "ref:items", "default": [], "rel": "serves"},
		# A station: the skill (a role of the skills) what is made at it is the work of, when it
		# is not the craft (the forge, the bloomery, the anvil: smith; Crafting.work_role).
		"skill": {"type": "enum", "values": ["", "craft", "smith"], "default": ""},
		# Bellows: set down beside a station it names (BLOW_REACH, Placed.blower_of), what is made
		# there takes `blow_pace` times less time and its fire burns its fuel at `blow_fuel` of the pace.
		"blows": {"type": "list", "of": "ref:items", "default": [], "rel": "blows"},
		"blow_pace": {"type": "float", "min": 1.0, "max": 4.0, "default": 1.0},
		"blow_fuel": {"type": "float", "min": 0.1, "max": 1.0, "default": 1.0},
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
		# shades, a point a voxel (Picture, Placed.paint): `canvas_width` × `canvas_height` points,
		# its picture's bottom row at voxel level `canvas_at` of its model.
		"canvas_width": {"type": "int", "min": 0, "max": 64, "default": 0},
		"canvas_height": {"type": "int", "min": 0, "max": 64, "default": 0},
		"canvas_at": {"type": "int", "min": 0, "max": 16, "default": 0},
		# What putting a picture of the photo mode on it takes from the bag (PhotoPrint); none: it takes no photo.
		"photo_needs": {"type": "amounts", "of": "ref:items", "soft": true, "default": {}, "rel": "consumes"},
		# The colours its frame may be chosen in (the first by default; Picture.frame_colour).
		"canvas_frames": {"type": "list", "of": "color", "default": []},
		# The picture it comes painted with from the workbench (Picture text, Picture.made;
		# tools/art/make_paintings.gd writes it from tools/art/things/painting_art.gd); "" bare.
		"canvas_picture": {"type": "string", "default": ""},
		# A canvas not hung on a wall (not `wall`) lies flat on the floor, a woven rug (backlog 2г
		# item 25): its picture on its top face, row 0 at the far (north) edge, and instead of a
		# frame a fringe of this colour at its short ends (Picture.fringe_of); none by default.
		"canvas_fringe": {"type": "color", "default": null},
		# A mosaic tile (backlog 2ад item 6): a canvas laid into the floor, flush with it (Placed.ON_FLOOR): its cells are the
		# solid cells of the floor, things stand on it. Its picture is laid of pebbles (`pebbles`), not of dyes;
		# `canvas_patterns` are the pictures its window offers ready (tools/art/make_mosaics.gd writes them).
		"mosaic": {"type": "bool", "default": false},
		"canvas_patterns": {"type": "list", "of": "string", "default": []},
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
		# names, a written book has `book` (its text a slot's, a page of `canvas_width` × `canvas_height` points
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
		"carvings": {"type": "list", "of": "word", "default": []},
		"carving_titles": {"type": "list", "of": "string", "default": []},
		"carved_most": {"type": "int", "min": 1, "max": 6, "default": 3},
		# A stone statue of a beast (backlog 2ad item 7, Statues): how many cells long it stands, two deep; 0 is none. The longer
		# twins of it have `lies_as`, the thing they are in the bag, and that one names them in `statue_longer`, the shorter first.
		"statue": {"type": "int", "min": 0, "max": 6, "default": 0},
		"statue_longer": {"type": "list", "of": "ref:items", "default": [], "rel": "becomes"},
		# Notes of one's own (backlog 2о item 4, Notes): a blank note names the written note it becomes in `note_to`,
		# a written note has `note` (its words and writer a slot's text), at most `note_letters` letters in
		# `note_lines` lines; written, it is read by anyone, changed only by its writer.
		"note_to": {"type": "ref:items", "default": "", "rel": "becomes"},
		"note": {"type": "bool", "default": false},
		# A notice board for anyone's notes (backlog 2о item 9, Placed.pin_note): a place for each four numbers of
		# `note_spots`: x, y (the lowest voxel), width and height in voxels of a sheet on the unturned model, `note_front`
		# its z.
		"note_spots": {"type": "list", "of": "int", "min": 0, "max": 31, "default": []},
		"note_front": {"type": "int", "min": 0, "max": 31, "default": 0},
		# How many notes of their own one who may not build there hangs on the board at once (0: as many as fit).
		"note_each": {"type": "int", "min": 0, "max": 64, "default": 0},
		# A collectible card out of the album (CardThings): its slot's text says which card and grade it is.
		"card": {"type": "bool", "default": false},
		"note_letters": {"type": "int", "min": 20, "max": 600, "default": 300},
		"note_lines": {"type": "int", "min": 1, "max": 24, "default": 12},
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
		# their own in, its notes `box_sound` (moved `note_octave` octaves, as an instrument's); while it plays it is drawn
		# as its model's form `_open`, the form `_turns` turning over it.
		"music_box": {"type": "ref:melodies", "default": "", "rel": "requires"},
		"box_sound": {"type": "sound", "default": ""},
		# A plate on it says the day the last stone fell from the sky before it was made (Workshop, Placed.plate_day).
		"day_plate": {"type": "bool", "default": false},
		"top_light": {"type": "float", "min": 0.0, "max": 16.0, "default": 0.0},
		# Insects (backlog 2г item 12, ActionsCatch): an item with `insect` is a live insect caught with a net (a
		# tool of class `net`); held, the action button lets it go, and a tap on a case (`pins`) pins it there.
		# `insect_of` names the creature the net catches as it (its id, "animals:butterfly"), in its tint
		# `insect_tint` (-1 any); else `insect_in` where a sweep of the net may find it ("grass": tall grass or a
		# flower in front, "flowers": a flower, "water": over water), in `insect_seasons` ([] all year), by
		# `insect_time` ("day", "night", "any"), at each sweep with the chance `insect_chance`.
		"insect": {"type": "bool", "default": false, "way": {"via": "net", "from": "creatures.@insect_of", "tool": "net"}},
		"insect_of": {"type": "string", "default": ""},
		"insect_tint": {"type": "int", "min": -1, "max": 15, "default": -1},
		"insect_in": {"type": "enum", "values": ["none", "grass", "flowers", "water"], "default": "none"},
		"insect_seasons": {"type": "list", "of": "enum", "values": ["spring", "summer", "autumn", "winter"], "default": []},
		"insect_time": {"type": "enum", "values": ["any", "day", "night"], "default": "day"},
		"insect_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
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
		# An aquarium (Placed.tap_tank): `tank` live fish, none heavier than `tank_most` kg (0 any), swim in `tank_room`, voxels
		# of its model: [left, right, lowest, highest, back, front] (docs/systems/crafting/placed.md «Aquariums»).
		"tank": {"type": "int", "min": 0, "max": 6, "default": 0},
		"tank_most": {"type": "float", "min": 0.0, "default": 0.0},
		"tank_room": {"type": "list", "of": "int", "len": 6, "min": 0, "max": 64, "default": []},
		# A mirror hung on a wall (`wall`): the glass on its model's front face, in voxels [left, bottom, width,
		# height]; a figure in front of it is seen there (WallMirrors), a tap opens the mirror's window (Looks.MIRROR).
		# `mirror_round`: an oval glass; `mirror_tint`: the colour the glass tints what it shows.
		"mirror": {"type": "list", "of": "int", "len": 4, "min": 0, "max": 32, "default": []},
		"mirror_round": {"type": "bool", "default": false},
		"mirror_tint": {"type": "color", "default": null},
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
		"web": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"web_gives": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "gather"},
		"web_count": {"type": "int", "min": 1, "max": 20, "default": 1},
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
		"vine": {"type": "ref:items", "default": "", "rel": "drops", "via": "gather"},
		"vine_grows": {"type": "float", "min": 0.0, "max": 1000.0, "default": 0.0},
		"vine_ripens": {"type": "float", "min": 0.0, "max": 1000.0, "default": 5.0},
		"vine_gives": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 99, "default": [4, 6]},
		"vine_cutting": {"type": "ref:items", "default": "", "rel": "becomes"},
		# A living hedge (Hedges), a `fence` planted in soil: the bush it is of (its colours and its year), the bush whose leaves it
		# is drawn with ("" its own); in how many days of the game it grows up, how many it stands trimmed (twice as many and it is
		# overgrown), what trimming an overgrown one gives now and then.
		"hedge": {"type": "ref:bushes", "default": "", "rel": "becomes"},
		"hedge_leaf": {"type": "ref:bushes", "default": "", "rel": "becomes"},
		"hedge_grows": {"type": "float", "min": 0.0, "max": 1000.0, "default": 3.0},
		"hedge_shags": {"type": "float", "min": 0.5, "max": 1000.0, "default": 3.0},
		# The colour its flowers have in summer (null: none to see).
		"hedge_flower": {"type": "color", "default": null},
		"hedge_gives": {"type": "ref:items", "default": "", "rel": "drops", "via": "gather"},
		# A tub for a little fruit tree (TubTrees). The seed planted in it names in `tub_fruit` its fruit; the fruit says in how many
		# days of the game its tree grows up (0: no tree of a tub) and bears again once picked, how many it gives (from, to) and
		# whether it keeps its leaves all year. The trees' models are the tub's bundle's, `tub_tree_<fruit><TubTrees.ENDS>`.
		"tub": {"type": "bool", "default": false},
		"tub_fruit": {"type": "ref:items", "default": "", "rel": "drops", "via": "gather"},
		"tub_grows": {"type": "float", "min": 0.0, "max": 1000.0, "default": 0.0},
		"tub_ripens": {"type": "float", "min": 0.0, "max": 1000.0, "default": 5.0},
		"tub_gives": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 99, "default": [5, 7]},
		"tub_evergreen": {"type": "bool", "default": false},
		# An ivy (Ivy), hung at the foot of a wall (`wall`): it climbs it in full in this many days of the game, 0 for what
		# does not climb; on walls older than `sprouts_after` days one comes up by itself now and then (0 never).
		"climbs": {"type": "float", "min": 0.0, "max": 1000.0, "default": 0.0},
		"sprouts_after": {"type": "int", "min": 0, "max": 10000, "default": 0},
		# Draws on walls and floors (Drawings): which of the inks it is (1..3, 0 none), how many points a piece lasts for and
		# its tones, from the most common one on.
		"ink": {"type": "int", "min": 0, "max": 3, "default": 0},
		"ink_points": {"type": "int", "min": 1, "max": 10000, "default": 350},
		"ink_tones": {"type": "list", "of": "string", "default": []},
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
		# A fire (`fire`) burns on fuel: it holds at most `fuel_max` seconds of burning and
		# a new one is set down with `fuel_start` of them (`fuel_max` 0 burns for ever;
		# `fuel_start` 0 is set down cold, a fireplace). Fuel (`fuel`) lights a fire and
		# feeds it `fuel_time` seconds. A fire with `hot_fuel` (a forge, a bloomery) burns only
		# hot fuel (`hot`: charcoal); while no loaded item is hot, any fuel (Items.feeds).
		"fuel_max": {"type": "float", "min": 0.0, "default": 0.0},
		"fuel_start": {"type": "float", "min": 0.0, "default": 0.0},
		"hot_fuel": {"type": "bool", "default": false},
		# A hearth of a stone that takes the heat in (a soapstone stove): having burned long enough it warms as many
		# seconds more after its fire is out, less and less (Placed.stone_warmth, Warmth.fire_heat). 0: none.
		"keeps_heat": {"type": "float", "min": 0.0, "max": 36000.0, "default": 0.0},
		# A fire in a hearth of its own (a `model`: a kiln, a forge): where in its model its flames
		# burn, in voxels from its north-west corner before it is turned ([0, 0, 0]: low in its
		# middle), how many voxels over them its light hangs (`light_lift`: low at a furnace's mouth, so its own body
		# does not shut the light in) and how many before them (`light_out`: before a fireplace, whose front it lights).
		"flame": {"type": "vec3", "default": Vector3.ZERO},
		"light_lift": {"type": "float", "min": 0.0, "max": 32.0, "default": 9.6},
		"light_out": {"type": "float", "min": 0.0, "max": 32.0, "default": 0.0},
		# Where the smoke of such a hearth comes out of its model while it burns, in voxels like `flame` ([0, 0, 0]:
		# none, it goes up a chimney unseen): the ridge of a smokehouse.
		"smoke": {"type": "vec3", "default": Vector3.ZERO},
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
		# Digging's `yield`). `pan_lode` (one of `pans`) is the river's rare find: its chance doubles where the
		# water stands `pan_rise` cells over the sea, halves at the sea's level, and a stretch of river
		# (ActionsWater.PAN_STRETCH cells square) gives no more than `pan_spot` of it a game day.
		"pans": {"type": "shares", "of": "ref:items", "soft": true, "default": {}, "rel": "produces"},
		"pan_lode": {"type": "ref:items", "soft": true, "default": "", "rel": "produces"},
		"pan_rise": {"type": "int", "min": 1, "max": 200, "default": 24},
		"pan_spot": {"type": "int", "min": 0, "max": 100, "default": 3},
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
		"vessel": {"type": "float", "min": 0.0, "default": 0.0},
		# The seats of a vessel (the first rows it, the others are carried) and the seconds
		# of the hands launching, boarding or leaving it takes (ActionsBoat.boat).
		"seats": {"type": "int", "min": 1, "default": 2},
		"board_swing": {"type": "float", "min": 0.05, "default": 0.5},
		"windage": {"type": "float", "min": 0.0, "default": 0.0},
		"hull": {"type": "list", "of": "float", "len": 3, "min": 0.0, "max": 8.0, "default": []},
		"oars": {"type": "int", "min": 0, "max": 2, "default": 0},
		# The slots of a vessel's cargo (Vessels): things put in it ride with it and stay in
		# it moored; it goes back into the bag only empty (ActionsBoat.take_vessel).
		"cargo": {"type": "int", "min": 0, "max": 32, "default": 0},
		# What it carries slows it (Character.cargo_slow): by `cargo_slow` of its pace at
		# `cargo_full` kg and past it, in even steps below.
		"cargo_full": {"type": "float", "min": 0.0, "max": 1000.0, "default": 0.0},
		"cargo_slow": {"type": "float", "min": 0.0, "max": 0.9, "default": 0.0},
		# Put on a tame animal that is ridden (a creature's `rides`, Riding): a `saddle` lets one ride it, saddlebags on a
		# saddled one hold `pack_slots` slots of things, which slow its gallop by `cargo_slow` at `cargo_full` kg. A `cart`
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
		# stays in it as its `catch`, `fish_holds` at most. With `fish_bait` in it a fish comes
		# FISH_LURE of the times, without FISH_BARE (one bait eaten a fish); far from every
		# player one of the fish of the water's biome is caught on average once in `fish_days`
		# days with bait, FISH_BARE_DAYS times as long without.
		"fish_trap": {"type": "float", "min": 0.0, "default": 0.0},
		"fish_holds": {"type": "int", "min": 1, "default": 3},
		"fish_days": {"type": "float", "min": 0.05, "default": 1.0},
		"fish_bait": {"type": "ref:items", "soft": true, "default": "", "rel": "consumes"},
		# A crayfish trap (ActionsTame.step_night_traps, backlog 2г.17): set down in fresh water (never the
		# sea's), its `night_catch` crawls into it in the dark hours by itself, on average `night_mean` in a
		# whole night with one of `night_bait` in it (one eaten a catch), `night_bare` of that without;
		# `night_holds` at most. Frozen over, it catches nothing.
		"night_catch": {"type": "ref:items", "soft": true, "default": "", "rel": "produces", "via": "trap"},
		"night_mean": {"type": "float", "min": 0.0, "default": 2.0},
		"night_bare": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.25},
		"night_holds": {"type": "int", "min": 1, "default": 6},
		"night_bait": {"type": "list", "of": "ref:items", "soft": true, "default": [], "rel": "consumes"},
		# A beehive (Hives, backlog 2в.11): a store set down that bees settle in by themselves in spring and
		# summer (its `hive_bees` put in a slot) on average in `hive_settle` days, where the flowers round it
		# within `hive_reach` cells (plants' and trees' `nectar`) come to at least `hive_bloom` of the full
		# bloom; settled, it fills with `hive_comb` at `hive` a day in full bloom in spring and summer (a share
		# of it in autumn, none in winter), `hive_holds` at most. Opened in a warm season without something that
		# `calms_bees` in the hand, the bees sting one at `hive_sting` of the times (the illness `hive_stung`).
		"hive": {"type": "float", "min": 0.0, "default": 0.0},
		"hive_holds": {"type": "int", "min": 1, "default": 4},
		"hive_reach": {"type": "int", "min": 2, "max": 32, "default": 16},
		"hive_settle": {"type": "float", "min": 0.05, "default": 1.5},
		"hive_bloom": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.15},
		"hive_comb": {"type": "ref:items", "soft": true, "default": "", "rel": "produces"},
		"hive_bees": {"type": "ref:items", "soft": true, "default": "", "rel": "produces"},
		"hive_sting": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"hive_stung": {"type": "ref:illnesses", "soft": true, "default": "", "rel": "produces"},
		# Settled, its bees pollinate what grows within `hive_reach`: a bed reaped there gives `hive_crop` more of
		# its harvest, a fruit tree `hive_fruit` more of each fruit shaken or fallen off it (shares, 0.25 a quarter).
		"hive_crop": {"type": "float", "min": 0.0, "max": 4.0, "default": 0.0},
		"hive_fruit": {"type": "float", "min": 0.0, "max": 4.0, "default": 0.0},
		# Held in the hand, it keeps the bees of a hive opened from stinging (a smoker, a burning torch).
		"calms_bees": {"type": "bool", "default": false},
		# A wasp nest (Wasps, backlog 2г.2): the chance a shake of a tree in leaf outside winter drops it
		# instead of nothing (ActionsGather._from_tree); fallen, its swarm is out `swarm_time` seconds, chasing
		# the nearest one near the nest and stinging one it reaches once in `swarm_gap` seconds: `swarm_hurt`
		# health and the illness `swarm_stung`.
		"shaken_off": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0, "way": {"via": "gather", "from": "trees.leaves:broad", "act": "gather"}},
		"swarm_time": {"type": "float", "min": 0.0, "default": 0.0},
		"swarm_gap": {"type": "float", "min": 0.5, "default": 3.0},
		"swarm_hurt": {"type": "float", "min": 0.0, "default": 2.0},
		"swarm_stung": {"type": "ref:illnesses", "soft": true, "default": "", "rel": "produces"},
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
		"compass": {"type": "bool", "default": false},
		# A compass keeping only these kinds of the bearer's things at the minimap's edge (Minimap.HOME_KINDS: bed,
		# fire, chest, station, land; none listed: all of them), and whether it shows the north (a needle floating in
		# a bowl of water keeps only the bed and the fire, and shows no wind rose).
		"compass_keeps": {"type": "list", "of": "word", "default": []},
		"compass_rose": {"type": "bool", "default": true},
		# Seconds of play of the way walked a compass shows on the maps as a line (Minimap.draw_trail; without one only
		# the last minute shows, dotted).
		"compass_trail": {"type": "float", "min": 0.0, "max": 1800.0, "default": 600.0},
		# Set down, or on a table (`on_table`), a touch rings it with `bell_sound` (a bell, Placed.ring, tap_top): every
		# player within this many cells hears it, the farther the quieter, and the ringer and their team see where it rang
		# at the edge of the minimap for `bell_call` seconds.
		"bell_reach": {"type": "float", "min": 0.0, "default": 0.0},
		"bell_sound": {"type": "sound", "default": ""},
		"bell_call": {"type": "float", "min": 0.0, "max": 600.0, "default": 60.0},
		# A musical instrument (decision 210, Music): held, «Play» opens the music window. `instrument` is the
		# melody's track it plays along to someone who started (Melody.TRACKS, "" none); a note of row r is
		# `note_sound` played at the pitch of r's semitones over C4 (Melody.semi_of) times `note_bend`, moved
		# `note_octave` octaves (the sample's own note: 0 for C4); with `note_high` the rows from the octave's
		# top C up play that sound, each half counting its semitones from its own C (a drum's low and high
		# strokes). `note_hold`: the sound is cut at the note's end (a pipe's breath), else it rings out.
		# `note_lowest`, `note_highest`: the keys played live, in semitones over C4 (the piano scrolls to them).
		"instrument": {"type": "enum", "values": ["", "pipe", "gusli", "drum", "flute", "kalimba", "lyre", "bells"], "default": ""},
		"note_sound": {"type": "sound", "default": ""},
		"note_high": {"type": "sound", "default": ""},
		"note_octave": {"type": "int", "min": -3, "max": 3, "default": 0},
		"note_bend": {"type": "float", "min": 0.0, "max": 2.0, "default": 1.0},
		"note_hold": {"type": "bool", "default": false},
		"note_lowest": {"type": "int", "min": -12, "max": 36, "default": -12},
		"note_highest": {"type": "int", "min": -12, "max": 36, "default": 36},
		# The figure's animation while it plays (player.yaml `animations`, shown as a gesture: Gestures.of).
		"play_anim": {"type": "string", "default": ""},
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
		"found_in": {"type": "list", "of": "ref:biomes", "soft": true, "default": [], "rel": "lives_in"},
		# A find that comes out only this many levels deep or more (ActionsDig.depth: under the
		# sea's level, or under the ground above it in its column); 0: at any depth.
		"found_below": {"type": "int", "min": 0, "max": 60, "default": 0},
		# A find that comes out only under a tool with this power at least (obsidian in the rock of a lava cave, a steel
		# pickaxe): a weaker one breaks it with the rock; 0: under any that digs the cell.
		"found_power": {"type": "int", "min": 0, "default": 0},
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
		# the water `burrows_by`, the sea's or a lake's and a river's (fresh); 0: none.
		"burrows": {"type": "float", "min": 0.0, "max": 0.5, "default": 0.0, "way": {"via": "dig", "from": "materials.role:beach"}},
		"burrows_by": {"type": "enum", "values": ["sea", "fresh"], "default": "sea"},
		# How many of it such a cell gives when dug ([least, most]).
		"burrows_count": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 10, "default": [1, 1]},
		# A thing opened from the bag (the message bottle, Treasure.open): what it gives instead
		# of itself; none: it is not opened.
		"opens_to": {"type": "amounts", "of": "ref:items", "default": {}, "rel": "becomes", "via": "open"},
		# A note that comes with its words (Treasure.open): the texts one of which it is given
		# with, kept as its slot's text and read in the bag.
		"notes": {"type": "list", "of": "string", "default": []},
		# A thing opened from the bag gives, by `opens_or_chance`, `opens_or` in the place of the
		# note with words among its `opens_to` (a sheet of notes instead of a traveller's note).
		"opens_or": {"type": "ref:items", "soft": true, "default": "", "rel": "becomes", "via": "open"},
		"opens_or_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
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
		# put into it; opened it gives them and its `opens_to` (the empty bottle).
		"sea_post": {"type": "bool", "default": false},
		# A sky lantern (SkyLanterns): its shape ("" for none); how high it climbs over where it was let go and how fast it
		# goes in the wind (world units; a share of the wind's pace). A written note put into it (its `storage`) comes down as
		# `sky_lands_as` (`sea_post` too, and `sky_post`: the sea does not take it back) and lies `sky_lies_days`. Its `cloth`
		# is its paper's colour.
		"sky_lantern": {"type": "enum", "values": ["", "dome", "round", "box"], "default": ""},
		"sky_height": {"type": "float", "min": 0.5, "max": 20.0, "default": 9.0},
		"sky_drift": {"type": "float", "min": 0.0, "max": 3.0, "default": 0.6},
		"sky_lands_as": {"type": "ref:items", "soft": true, "default": "", "rel": "becomes", "via": "fly"},
		"sky_lies_days": {"type": "float", "min": 0.1, "max": 60.0, "default": 10.0},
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
		# A fire (`fuel_max`) that burns down to the end leaves these on its cell (ash;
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
		# A wind chime set down: heard within this many cells (0: none) as the wind rings it, from `chime_calm`
		# rings a minute in a light breeze to `chime_gale` in a gale (Clock.storm_wind; WindChimes).
		"chime": {"type": "float", "min": 0.0, "default": 0.0},
		"chime_calm": {"type": "float", "min": 0.0, "default": 3.0},
		"chime_gale": {"type": "float", "min": 0.0, "default": 30.0},
		# A kite held in the hand in use: it flies on a cord this long (world units; 0: not a kite) downwind of
		# the one holding it, once the wind (Clock.storm_wind) reaches `kite_lift`, its cord at `kite_low` degrees
		# over the ground, steeper with the wind up to `kite_high` at `kite_full`, pressed down to `kite_gale` by a gale; in still air or under a roof it
		# falls (KiteView). Two of its panels are of its `cloth` (dyed as a cloth thing is), two of `kite_trim`.
		"kite_line": {"type": "float", "min": 0.0, "default": 0.0},
		# A rope with a grappling hook held in the hand in use (backlog 2к item 10): a tap on a cliff throws its hook
		# onto the edge and the rope hangs down the face at most this many cells (0: not a rope), climbed like a
		# ladder (Ropes); it hangs at most `rope_reach` cells across from the thrower.
		"rope": {"type": "int", "min": 0, "max": 16, "default": 0},
		"rope_reach": {"type": "float", "min": 0.0, "default": 3.0},
		# One only hung down from the edge one stands on, never thrown up.
		"rope_down": {"type": "bool", "default": false},
		# Zip lines (backlog 2аг line 13, Zips): the rope, held in the hand at a post, spans at most `zip` cells between two
		# posts (0: no such rope); a post set down holds its end `zip_high` voxels over the ground (8 a cell; 0: no post); an
		# arrow that carries the rope's end over is shot from a bow (`stands_for` its ammo) and stands in the ground as its
		# `sticks_as`, whose `lies_as` it is.
		"zip": {"type": "int", "min": 0, "max": 64, "default": 0},
		"zip_high": {"type": "int", "min": 0, "max": 40, "default": 0},
		"sticks_as": {"type": "ref:items", "default": "", "rel": "becomes"},
		"kite_lift": {"type": "float", "min": 0.0, "default": 0.25},
		"kite_full": {"type": "float", "min": 0.0, "default": 1.6},
		"kite_low": {"type": "float", "min": 0.0, "default": 25.0},
		"kite_high": {"type": "float", "min": 0.0, "default": 65.0},
		"kite_gale": {"type": "float", "min": 0.0, "default": 24.0},
		"kite_trim": {"type": "color", "default": null},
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
		# target) teaches the skill of this work role ("": none) `train_share` of what the same at a beast would, only
		# while that skill is below level `train_until` (Training).
		"trains": {"type": "word", "default": ""},
		"train_share": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.5},
		"train_until": {"type": "int", "min": 0, "max": 10, "default": 4},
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
	},
	"creatures": {
		"mass": {"type": "float", "min": 0.01},
		"diet": {"type": "list", "of": "enum", "values": ["plants", "meat"], "least": 1},
		"speed": {"type": "float", "min": 0.0},
		# How high a sheer ledge it walks up and down, in cells: 2 for a goat, that gets away over the rocks from what cannot
		# follow. A kept one told to stay goes up and down one alone (WildlifeMove._step_of).
		"step_cells": {"type": "int", "min": 1, "max": 3, "default": 1},
		"sight": {"type": "float", "min": 0.0},
		"human_wariness": {"type": "float", "min": 0.0, "max": 1.0},
		# 0.5 and more: kept off by fires and lights (an item's `scares`); fish do not care.
		"fire_wariness": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
		"active": {"type": "enum", "values": ["day", "night", "any"]},
		# Its day (WildlifeDay): in how many days of the game a fed one is as hungry as can be; whether a walker goes to the
		# water at dawn and at dusk; how much of a day a plant eater of the day lies at noon (0: not at all).
		"hunger_days": {"type": "float", "min": 0.1, "max": 20.0, "default": 1.0},
		"waters": {"type": "bool", "default": true},
		"naps": {"type": "float", "min": 0.0, "max": 0.4, "default": 0.12},
		"count": {"type": "int", "min": 0, "default": 0},
		# Young a year for each grown one: how fast a district hunted short fills again in spring
		# (WildlifeHerds.step_herds; a rabbit's 4, a bear's 0.5).
		"brood": {"type": "float", "min": 0.0, "max": 20.0, "default": 1.0},
		"sprite": {"type": "string", "default": ""},
		"frames": {"type": "int", "min": 1, "default": 1},
		# How much darker its picture is drawn than it looks by day (1: as it looks): the game's sun would make a white
		# fleece one white blot. The book and its card show it by so much lighter (CreaturePictures.portrait).
		"shade": {"type": "float", "min": 0.1, "max": 1.0, "default": 1.0},
		# Of the frames after the first, how many are its walk, swim or wing beat (-1: all);
		# the last `hop` ones a flyer's hop on the ground (crouched, in the air; a flyer with
		# none, a butterfly, never goes about on the ground: Wildlife.sits_still); the rest
		# are idle ones played now and then as it stands (`idle_anim`: one animation played
		# through, else a pose at random); the last `attack` ones (after the hop) its attack
		# (shown as it leaps to bite, Wildlife._fight_step), kept out of the idles; after
		# those `call` ones of its cry (a rooster's crow, a bleat, a wolf's howl, `calls` heard with it; with
		# `call_aside` drawn from the side alone, it turns so to cry), `sit` ones of
		# it lying down (on its eggs in the first, asleep in the last), `run` ones of its gallop
		# (as it flees, hunts or charges), `hurt` ones of its
		# flinch at a blow and `death` ones (the last kept on its carcass till it is taken,
		# Creatures.show_bodies), then `leap` ones of its leap out of the water (rising, over, falling:
		# WildlifeRun). Rows of the picture: 1 the side alone, 3 the side, the front (coming at the
		# camera) and the back; one with `breeds` has them for each breed, one with `wool_looks` all
		# those for each look of its wool or its udder. While it warns a person off it holds the first of its `attack`
		# frames, or goes through the first `warns` of them over and over (a bull paws the ground). `limp`: frames
		# after the attack, a round of the walk of one badly hurt.
		# How it is cut in stone (StatueModel): `flat` one that lies along the ground, the same from every side, `none` never;
		# `horn_rows` rows from the top of its side view are horns, two of them, not a crest.
		"statue": {"type": "enum", "values": ["stands", "flat", "none"], "default": "stands"},
		"horn_rows": {"type": "int", "min": 0, "max": 40, "default": 0},
		"walk": {"type": "int", "min": -1, "default": -1},
		"views": {"type": "int", "min": 1, "max": 3, "default": 1},
		"hop": {"type": "int", "min": 0, "default": 0},
		"attack": {"type": "int", "min": 0, "default": 0},
		"warns": {"type": "int", "min": 1, "default": 1},
		"limp": {"type": "int", "min": 0, "default": 0},
		"call": {"type": "int", "min": 0, "default": 0},
		"call_aside": {"type": "bool", "default": false},
		# Seconds a frame of its `call`, over and over while the voice lasts (a beaver gnawing); 0: once through.
		"call_beat": {"type": "float", "min": 0.0, "max": 2.0, "default": 0.0},
		"sit": {"type": "int", "min": 0, "default": 0},
		"run": {"type": "int", "min": 0, "default": 0},
		"hurt": {"type": "int", "min": 0, "default": 0},
		"death": {"type": "int", "min": 0, "default": 0},
		"leap": {"type": "int", "min": 0, "default": 0},
		"idle_anim": {"type": "bool", "default": false},
		# Seconds each of the idle frames shows, where they are not alike (a heron waits long and strikes quickly; []: all alike),
		# and whether it goes into its rings through its `kneel` frames before it warns or strikes (a viper).
		"idle_times": {"type": "list", "of": "float", "default": []},
		"coils": {"type": "bool", "default": false},
		# Of its idle frames those with its head down at the ground: [the first one's number in the row, how many], shown as
		# it drinks ([]: all the idle ones).
		"graze": {"type": "list", "of": "int", "default": []},
		# How many idle frames right before those of `graze` are its head on the way down (up again backwards); the idle ones
		# after them are small stirrings as it stands: its tail one way and the other, last its head up.
		"bow": {"type": "int", "min": 0, "default": 0},
		# Frames right before the `sit` ones of it going down to lie (getting up backwards); whether the last but one of the
		# `sit` ones is the last breathing in.
		"kneel": {"type": "int", "min": 0, "default": 0},
		"breathes": {"type": "bool", "default": false},
		# The way a round of its walk covers in its picture (world units; 0: by its mass). One that goes in leaps: from when to
		# when in a round (0..1) it is off the ground; it goes ahead then alone, though the rules move it evenly.
		"stride": {"type": "float", "min": 0.0, "max": 10.0, "default": 0.0},
		"bounds": {"type": "list", "of": "float", "default": []},
		"flies": {"type": "bool", "default": false},
		# The creature the main menu shows sitting on the game's name (the first one marked).
		"menu": {"type": "bool", "default": false},
		"swims": {"type": "bool", "default": false},
		"ashore": {"type": "bool", "default": false},
		# The share of its strolls that take one that swims and comes `ashore` onto the bank (0: Wildlife.SHORE_SWIM, SHORE_HOP).
		"basks": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# How deep under the surface its feet are as one that swims lies in the water, in cells (0: Wildlife.DIP, as a duck): a
		# crocodile shows its eyes and its back alone. In shallower water it is on the bed.
		"sinks": {"type": "float", "min": 0.0, "max": 16.0, "default": 0.0},
		# How deep the water is that one that does not swim walks through on the bed, in cells (a moose, a heron); 0: none.
		"wades": {"type": "int", "min": 0, "max": 3, "default": 0},
		# A bird that eats only what swims, going up to it on foot in the shallows it `wades`, where it likes to stand (WildlifeShore).
		"fishes": {"type": "bool", "default": false},
		# What a frightened one on land does instead of running: draws into its `shell`, or plays `dead` before one come right up
		# to it (WildlifeShore); shown by the last of its `sit` or `death` frames.
		"freezes": {"type": "enum", "values": ["", "shell", "dead"], "default": ""},
		"hops": {"type": "bool", "default": false},
		# A flyer whose `hop` frames are a walk on the ground, not a hop (the black grouse): played
		# by the path walked as a walker's steps, with no sitting frame between them.
		"walks": {"type": "bool", "default": false},
		"after_rain": {"type": "bool", "default": false},
		# Whether it is about in winter: a butterfly or a duck (gone south) is not
		# (Wildlife.wanted); those about at the first snow leave out of sight.
		"winter": {"type": "bool", "default": true},
		# The seasons it is about in (none listed: all): out of them it is not wanted
		# (Wildlife.wanted) and those about leave out of sight, as `winter` false does in winter.
		"seasons": {"type": "list", "of": "enum", "values": ["spring", "summer", "autumn", "winter"], "default": []},
		# A fish's hours of biting (none listed: any): the parts of the day (Clock.day_part)
		# in which it comes to a float or a fish trap; out of them `off_hours` times as often
		# (a fifth by default: a slack bite, the user's pick 2026-12-17; Fishing.hours_chance). The book tells them once caught.
		"bites": {"type": "list", "of": "enum", "values": ["dawn", "day", "dusk", "night"], "default": []},
		"off_hours": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.2},
		# How many times oftener than other fish one comes to a float or a fish trap (Fishing.eagerness), and the chance a
		# leister takes it in shallow water and in its leap (Fishing.leister_chance): the salmon of the run is easy.
		"eager": {"type": "float", "min": 0.1, "max": 5.0, "default": 1.0},
		"speared": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.4},
		"flight": {"type": "float", "min": 1.0, "default": 28.0},
		# A bird of the flocks (`flocks` of `phenomena`): the picture it is drawn by in the air, sprites/creatures/<aloft>.png:
		# rows for the way it goes on the screen (right, down right, down, up right, up; the others mirrored), then as many of
		# its shadow from above; in each its `beats` wing beats, a glide and `brakes` beats of coming down with its feet out.
		# `flap`: frames a second; `glides`: the share of the time it glides between its beats; `rank`: how far apart they
		# keep in a wedge (world units).
		"aloft": {"type": "string", "default": ""},
		"beats": {"type": "int", "min": 1, "max": 32, "default": 8},
		"brakes": {"type": "int", "min": 0, "max": 16, "default": 4},
		"flap": {"type": "float", "min": 1.0, "max": 60.0, "default": 14.0},
		"glides": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"rank": {"type": "float", "min": 0.2, "max": 8.0, "default": 1.1},
		"tints": {"type": "list", "of": "color", "default": []},
		# Its breeds by name, the wild one first: its picture has the views' rows once for each, one under
		# another, and its live item (`trapped`) a picture for each, `<icon>_<breed>`. A tame one's young
		# are of a parent's (Yard).
		"breeds": {"type": "list", "of": "string", "default": []},
		# The wild ones of another breed than the first (a wolf black now and then, white in the tundra): the
		# `share` of them that is of `breed`, only on the land of `biome` where one is named. The shares add up;
		# past the whole the first named count (Wildlife._wild_look).
		"wild_breeds": {"type": "entries", "default": [], "fields": {
			"breed": {"type": "word"},
			"share": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
			"biome": {"type": "ref:biomes", "soft": true, "default": "", "rel": "lives_in"},
		}},
		# The one of its `breeds` it looks like all the winter (a ptarmigan turns white); drawn so by the client alone.
		"winter_breed": {"type": "string", "default": ""},
		# What comes off it when struck (Effects.tufts, client only): tufts of fur, feathers, or
		# nothing (a fish, a frog); coloured as its own picture.
		"coat": {"type": "enum", "values": ["none", "fur", "feathers"], "default": "none"},
		# The shape of the prints of the trail a wild one leaves for those who read trails (a skill's `trail_from`,
		# BeastWays, Trails.SHAPES); "" for none (what flies or swims, the small fry).
		"track": {"type": "enum", "values": ["", "hoof", "boar", "paw", "small_paw", "bear", "hare", "bird"], "default": ""},
		"flock": {"type": "list", "of": "int", "len": 2, "min": 1, "default": [1, 1]},
		# The share of a wild flock that is its `young` (calves among the cows); 0: its young are born in a yard alone.
		"wild_young": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# Its home (WildlifeHomes): the thing (an item's `lair`) a family of it has on its land and sleeps in or on; "" for none.
		# `winters`: it sleeps there the whole winter, till a noise by it or a blow wakes it.
		"den": {"type": "ref:items", "soft": true, "default": "", "rel": "lives_in"},
		"winters": {"type": "bool", "default": false},
		# How many of its `young` a wild family has in spring, from and to ([0, 0]: none): they go with their
		# mother, are grown (`grows_to`) by autumn, and no blow hurts them. She keeps people off them, if she has a `bite`, else runs with them;
		# one that `bites_for_young` fights for nothing else. `mother`: which of the `breeds` she is, "" any.
		"litter": {"type": "list", "of": "int", "len": 2, "min": 0, "default": [0, 0]},
		"mother": {"type": "string", "default": ""},
		"bites_for_young": {"type": "bool", "default": false},
		# A family keeps people off its home too while something lies in it: an ostrich off its eggs (what it `lays`, one every
		# `lays_days` into a `den` that has `storage`, up to its `clutch`).
		"guards_den": {"type": "bool", "default": false},
		# Where it sleeps: on the ground, up in a tree, or (`coop`) a wild one on the ground and a tame one in
		# a coop near where it stays (an item's `coop`) or under a roof (Yard): in the open it gives half as
		# much, and a beast may come by night and take it. `fold`: a tame one lies down under a roof near where it
		# stays, else where it is; the open does it no harm, but a beast may come, and it `bears_days` only in spring.
		"roost": {"type": "enum", "values": ["ground", "trees", "coop", "fold"], "default": "ground"},
		"likes": {"type": "list", "of": "ref:plants", "soft": true, "default": [], "rel": "feeds_on"},
		# Of the plants it likes, the ones it goes for first (a rabbit's clover): a grazer
		# looks farther for them, oftener, and lingers there (Wildlife._place).
		"loves": {"type": "list", "of": "ref:plants", "soft": true, "default": [], "rel": "feeds_on"},
		# A guest of gardens (docs/systems/wildlife/gardens.md).
		"garden_plants": {"type": "list", "of": "ref:plants", "soft": true, "default": [], "rel": "feeds_on"},
		"garden_bushes": {"type": "list", "of": "ref:bushes", "soft": true, "default": [], "rel": "feeds_on"},
		"garden_trees": {"type": "list", "of": "ref:trees", "soft": true, "default": [], "rel": "feeds_on"},
		"garden_needs": {"type": "int", "min": 0, "max": 64, "default": 0},
		"garden_most": {"type": "int", "min": 0, "max": 12, "default": 1},
		"garden_crosses": {"type": "float", "min": 0.0, "max": 10.0, "default": 0.0},
		# A bird that pecks the ripe beds it sees (crows): it comes down on one and pecks this many seconds, and then
		# `peck_takes` of that bed's harvest is gone; never a bed a scarecrow keeps (an item's `scares_birds`). 0: never.
		"pecks": {"type": "float", "min": 0.0, "default": 0.0},
		"peck_takes": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.5},
		# A walker that comes to food (WildlifeForage): from how many cells off it scents it (0: it eats what it sees), what it
		# `forages` (meat: bodies, and things that lure so; crops: ripe beds from dusk to dawn, and roots or fruit thrown down),
		# the share of a bed's harvest it eats (1: the crop is gone) and the beds it eats at one visit.
		"nose": {"type": "int", "min": 0, "max": 64, "default": 0},
		"forages": {"type": "list", "of": "word", "default": []},
		"crop_takes": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
		"crop_beds": {"type": "int", "min": 1, "max": 8, "default": 1},
		"biomes": {"type": "list", "of": "ref:biomes", "soft": true, "default": [], "rel": "lives_in"},
		# Where it is met too, but seldom: the share `strays` of its `count` lives in the biomes it `strays_to`.
		"strays_to": {"type": "list", "of": "ref:biomes", "soft": true, "default": [], "rel": "lives_in"},
		"strays": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.1},
		"calls": {"type": "sound", "default": ""},
		# It says them seldom and loud, heard from far off, most of all as the day breaks (a rooster); needs `call` frames.
		"crows": {"type": "bool", "default": false},
		"sings": {"type": "bool", "default": false},
		"alarm": {"type": "sound", "default": ""},
		# Hunting: the hits of power 1 it takes (0: it cannot be hit) and what its
		# body leaves (a carcass to butcher).
		"health": {"type": "int", "min": 0, "default": 0},
		"carcass": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "hunt"},
		# The trophy of the grown wild beast (content/animals/trophies), beside its body in about one killing of three
		# (ActionsFight._leave_trophy), and what a wild one loses by itself on its land, by its home where it `guards_den`, where
		# nobody sees: one in `casts_days`, in spring alone if it `casts_in_spring` (WildlifeHomes._cast). `trophy_breed`: which of
		# its `breeds` has them, "" any.
		"trophy": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "hunt"},
		"trophy_breed": {"type": "string", "default": ""},
		"casts": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "shed"},
		"casts_days": {"type": "float", "min": 0.5, "default": 10.0},
		"casts_in_spring": {"type": "bool", "default": false},
		# Attacks (Wildlife._fights): the health a bite takes from a person (0: it never goes
		# for the people). One that does not fear people keeps its ground and fights back
		# when hit; a meat eater hunts a person when hungry and its flock is strong enough. A `patient` one lets those
		# who come near be: it goes for no one but who hit it, and warns them first (a bull).
		"bite": {"type": "float", "min": 0.0, "default": 0.0},
		# What its bite makes one ill with (a scorpion's sting), nothing where a shield took the blow.
		"bite_ill": {"type": "ref:illnesses", "soft": true, "default": "", "rel": "produces"},
		"patient": {"type": "bool", "default": false},
		# One that swims and `bites` lies in wait (WildlifeStrikes): it goes with no warning for whoever in its `sight` is in the
		# water or within so many world units of it, and lets them be farther from it. 0: it does not.
		"ambush": {"type": "float", "min": 0.0, "max": 8.0, "default": 0.0},
		# The ways of the mountains' beasts (WildlifeHeights). `aloof`: it walks off from people and goes only for one who is alone,
		# and only hungry. `soars`: a flyer that circles high for a while and comes down on its prey. `sentry`: the first of a
		# family to see somebody whistles (its `alarm`, its `call` frames), then all hide in their home. `hoards`: it carries what
		# it `lays` into its home by the mouthful (its `fetching` frames). `spars`: the breed whose males clash horns in autumn
		# (their `attack` frames, the sound `clash`).
		"aloof": {"type": "bool", "default": false},
		"soars": {"type": "bool", "default": false},
		"sentry": {"type": "bool", "default": false},
		"hoards": {"type": "bool", "default": false},
		"spars": {"type": "string", "default": ""},
		"clash": {"type": "sound", "default": ""},
		# The ways of the beasts of the caves (WildlifeCaves), kinds whose `biomes` are kinds of cave. `hangs`: a flyer that sleeps
		# under the vault by day (its first frame and those of `sit` hang) and hunts under the open sky by night. `digs_up`: it
		# lives in the earth under its `den`, comes up by it for a look (its `call` frames) and leaves a find there every
		# `lays_days`. `webs`: it keeps to its `den`, goes for whoever is in it and follows nobody far. `lurks`: it goes only for
		# one with no light in the hands and keeps off a light.
		"hangs": {"type": "bool", "default": false},
		"digs_up": {"type": "entries", "default": [], "fields": {
			"item": {"type": "ref:items", "soft": true, "rel": "drops", "via": "lay"},
			"share": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
		}},
		"webs": {"type": "bool", "default": false},
		"lurks": {"type": "bool", "default": false},
		# What one who strikes it with a bare hand falls ill with (a salamander), and the chance it nips that hand for its `bite`
		# (a crayfish).
		"touch_ill": {"type": "ref:illnesses", "soft": true, "default": "", "rel": "produces"},
		"pinches": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# How it strikes (WildlifeStrikes): a straight `rush` past the one aimed at, a `sweep` at all before it, a `leap` from
		# the ring it goes round them at, a `lunge` straight at them, "" a bite where it stands; the seconds it makes ready in plain sight, and the frames
		# of its `attack` that show it (the rest are the blow).
		"strike": {"type": "enum", "values": ["", "rush", "sweep", "leap", "lunge"], "default": ""},
		"windup": {"type": "float", "min": 0.1, "max": 3.0, "default": 0.5},
		"rears": {"type": "int", "min": 1, "default": 1},
		# Seconds of a hard run (fleeing or hunting) before it tires and slows (Wildlife.STAMINA,
		# TIRED; 0: the engine's): a wolf's or a fox's long chase runs a deer or a rabbit down.
		"stamina": {"type": "float", "min": 0.0, "default": 0.0},
		# Taming by hand (Taming): the foods it eats from a hand (it does not flee from one who
		# holds them), how many feedings make it tame, the wool a knife or shears take off a tame one
		# every `wool_days` days, a young one every `breed_days` days (0: never so) from two tame ones that
		# stay together and ate from a hand within a day, while fewer than `herd` tame ones of
		# the kind live there.
		"tame_food": {"type": "list", "of": "ref:items", "soft": true, "default": [], "rel": "feeds_on"},
		"tame_feeds": {"type": "int", "min": 1, "default": 3},
		# Which names it is given tamed (Bonds): "female", "male", or "" for those that suit any.
		"sex": {"type": "enum", "values": ["", "female", "male"], "default": ""},
		# A tame bird that keeps its owner company (Companions): the things it brings now and then, one of them by their
		# `share` of those its trust (0..1) is enough for, about every `brings_days` days; how far round its owner (world
		# units) it warns of a beast that goes for people; the days after which it is back when wounded (0: it dies as any).
		"brings": {"type": "entries", "default": [], "fields": {
			"item": {"type": "ref:items", "soft": true, "rel": "drops", "via": "bring"},
			"share": {"type": "float", "min": 0.0, "default": 1.0},
			"trust": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		}},
		"brings_days": {"type": "float", "min": 0.05, "default": 1.0},
		"watches": {"type": "float", "min": 0.0, "max": 40.0, "default": 0.0},
		"heals_days": {"type": "float", "min": 0.0, "default": 0.0},
		# A dog (WildlifeDog), a walker that `heals_days`: how far round its owner, or where it was told to stay, it goes for the
		# beasts (world units), the heaviest it bites (kg; a heavier one it runs round barking); how far off it finds a beast when
		# told to search, and the heaviest kill it brings (kg). `sits_up`, `fetching`: the last frames of its picture, sitting up
		# with its tail going and the walk with prey in its mouth.
		"guards": {"type": "float", "min": 0.0, "max": 40.0, "default": 0.0},
		"dares": {"type": "float", "min": 0.0, "default": 0.0},
		"searches": {"type": "float", "min": 0.0, "max": 200.0, "default": 0.0},
		"drives": {"type": "float", "min": 0.0, "max": 60.0, "default": 0.0},
		"fetches": {"type": "float", "min": 0.0, "default": 0.0},
		"sits_up": {"type": "int", "min": 0, "default": 0},
		"fetching": {"type": "int", "min": 0, "default": 0},
		# A tame one that roots the ground (Rooting): what it digs up, one of `roots` by their `share`, those marked `wood` only under
		# trees and those with `seasons` only in them, about every `roots_days` days where it stays and five times as often when it
		# is led through a wood; never in winter. `root`: the last frames of its picture, its snout in the ground.
		"roots": {"type": "entries", "default": [], "fields": {
			"item": {"type": "ref:items", "soft": true, "rel": "drops", "via": "root"},
			"share": {"type": "float", "min": 0.0, "default": 1.0},
			"wood": {"type": "bool", "default": false},
			"seasons": {"type": "list", "of": "enum", "values": ["spring", "summer", "autumn", "winter"], "default": []},
		}},
		"roots_days": {"type": "float", "min": 0.05, "default": 1.0},
		"root": {"type": "int", "min": 0, "default": 0},
		# One of a wild family's young taken up by its home or its mother becomes a tame one of this species, of the breeds
		# that end in its own one's (the first one, where the wild have no breeds); the family goes for who took it.
		"raised": {"type": "ref:creatures", "soft": true, "default": "", "rel": "grows_into", "via": "grow"},
		# The house cat and the mice (WildlifeCats, docs/systems/wildlife/cats.md): `mouses` in world units, `nibbles` in pieces,
		# `washes` and `petted` in frames.
		"tames_to": {"type": "ref:creatures", "soft": true, "default": "", "rel": "grows_into", "via": "grow"},
		"homely": {"type": "bool", "default": false},
		"mouses": {"type": "float", "min": 0.0, "max": 40.0, "default": 0.0},
		"nibbles": {"type": "int", "min": 0, "default": 0},
		"purrs": {"type": "sound", "default": ""},
		"washes": {"type": "int", "min": 0, "default": 0},
		"petted": {"type": "int", "min": 0, "default": 0},
		# Seconds of the hands tending one (feeding, shearing, telling it to stay or follow,
		# letting it out of the bag) takes (ActionsTame.tend).
		"tend_swing": {"type": "float", "min": 0.05, "default": 0.6},
		# How far off (cells) a tame one hears its owner whistle and comes (the gesture «Whistle»,
		# ActionsTame.whistle); 0: it does not come to it.
		"whistle_reach": {"type": "int", "min": 0, "default": 40},
		"wool": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "shear"},
		"wool_days": {"type": "float", "min": 0.1, "default": 2.0},
		# How many pieces of it a shearing gives with shears (an item's `tool: shears`); a knife gives half, one at least.
		"wool_most": {"type": "int", "min": 1, "default": 1},
		# The milk a person takes off a tame one with an empty pail in the hand (an item's `milks`): `milk_most` of it at a time,
		# once it has come in again, in `milk_days` days. One kind gives wool or milk, not both (AiRules.check).
		"milk": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "milk"},
		"milk_days": {"type": "float", "min": 0.1, "default": 1.0},
		"milk_most": {"type": "int", "min": 1, "default": 1},
		# How many looks of what grows on it its picture has, from the whole fleece (a full udder) down to just shorn (milked):
		# all the rows of its views and breeds once for each, shown by how far a tame one's wool or milk has grown
		# (AiRules.wool_look); a wild one, and one tamed just now, has it whole.
		"wool_looks": {"type": "int", "min": 1, "max": 10, "default": 1},
		"breed_days": {"type": "float", "min": 0.0, "default": 4.0},
		"herd": {"type": "int", "min": 2, "default": 8},
		# The yard (Yard, backlog 2х.10): a tame one that `eats` is kept. It eats that many portions of its
		# `tame_food` a game day out of a feeder near where it stays (an item's `feeder`), of which it
		# finds the share `grazes` itself outside winter where grass grows round it, and drinks `drinks`
		# of water a day (as much as `rain_water` counts) out of a rain catcher or open fresh water near.
		# Hungry or thirsty it gives nothing (its `wool` and `milk` stop growing). 0 eats: a tame one that needs no care.
		"eats": {"type": "float", "min": 0.0, "default": 0.0},
		"grazes": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"drinks": {"type": "float", "min": 0.0, "default": 0.0},
		# How many days it goes on having drunk its fill, which is `drinks` for each of them (a camel).
		"dry_days": {"type": "float", "min": 0.1, "max": 30.0, "default": 1.0},
		# After how many days with nothing to eat it dies, 0: never (thirst alone never kills). Only the days its
		# owner or one of their team is in the world count, and the owner is told two days before (Yard).
		"starves_days": {"type": "float", "min": 0.0, "default": 0.0},
		# What a kept one gives by itself, by the days it was well kept (Yard): its egg (`lays`) every
		# `lays_days` of them, into a nest or a coop near where it stays (an item's `nest`, `coop`), on the
		# ground where none stands; what it sheds (`sheds`, a feather) every `sheds_days`, where it goes. A flock of
		# a phenomenon leaves its `sheds` where it rested (WildlifeFlight).
		"lays": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "lay"},
		"lays_days": {"type": "float", "min": 0.25, "default": 1.0},
		"sheds": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "shed"},
		"sheds_days": {"type": "float", "min": 0.25, "default": 4.0},
		# Its droppings (`dung`, a fertiliser), one in `dung_days` of them: left once a night in a heap by the coop it
		# sleeps in, else where it lies (Yard).
		"dung": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "leave"},
		"dung_days": {"type": "float", "min": 0.1, "default": 2.0},
		# Its young out of its eggs (0 `clutch`: by pairs, `breed_days`): with a `clutch` of them left in a nest
		# and its `mate` in the yard, in spring or by a burning fire, it sits on them `broods_days` days and as
		# many `young` hatch (its own kind when none is named), of its breed or its mate's.
		"clutch": {"type": "int", "min": 0, "max": 12, "default": 0},
		# Its young born alive (0: none so): with its `mate` in the yard it bears one of its `young` every `bears_days` well
		# kept days, in spring, or in any season when it slept the last night under a roof (Yard, `roost: fold`).
		# `bears`: how many at once, from and to. `mixes`: how often a young one, born or hatched, is of any of the `breeds`, not of a
		# parent's.
		"bears_days": {"type": "float", "min": 0.0, "default": 0.0},
		"bears": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 8, "default": [1, 1]},
		"mixes": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.1},
		"broods_days": {"type": "float", "min": 0.1, "default": 2.0},
		"mate": {"type": "ref:creatures", "soft": true, "default": "", "rel": "mates_with"},
		"young": {"type": "ref:creatures", "soft": true, "default": "", "rel": "bears", "via": "hatch"},
		# A young one: after `grows_days` well kept days it is one of these kinds, by chance (one named twice,
		# twice as often).
		"grows_to": {"type": "list", "of": "ref:creatures", "soft": true, "default": [], "rel": "grows_into", "via": "grow"},
		"grows_days": {"type": "float", "min": 0.1, "default": 4.0},
		# A beast that comes by night for a tame one asleep in the open in its land, such as it hunts, alone or in a pack
		# (Yard): once in `raid_days` days of darkness on average, never for one lighter than `raid_least`. A
		# `raid_fenced` one gets in only by a gap in the fence or an open gate; no fence stops any other.
		"raids": {"type": "bool", "default": false},
		"raid_days": {"type": "float", "min": 1.0, "default": 1.0},
		"raid_least": {"type": "float", "min": 0.0, "default": 0.0},
		"raid_fenced": {"type": "bool", "default": false},
		# One that is ridden (Riding): saddled with an item that is a `saddle`, a tame one carries its owner or one of
		# their team at `ride_walk` of a walker's pace, and at `ride_run` while it has strength for it: `ride_wind` seconds
		# of a gallop. The rider sits `seat_up` pixels over the ground and `seat_back` behind its middle, higher by a pixel
		# for each of `seat_walk` and `seat_run`, one for each frame of the walk and the run. `ridden`: its picture's frames
		# past all others, under a rider from the front and from behind (standing, the walk's, the run's; in the side's row
		# the head alone from the front, drawn over the rider). `tack`: the picture sprites/creatures/<tack>.png of what it
		# wears, laid over any breed: the same frames in the rows of the views, for the saddle, then with its bags, then for
		# the harness of a cart. One that `packs` bears bags without a saddle. One that `draws` is put to a cart: how much of
		# the cart's `cargo_full` it takes for a full load (0: it draws none); its driver goes by `ride_walk`, `ride_run` and
		# `ride_wind` as a rider does.
		"rides": {"type": "bool", "default": false},
		"packs": {"type": "bool", "default": false},
		"draws": {"type": "float", "min": 0.0, "max": 4.0, "default": 0.0},
		"ride_walk": {"type": "float", "min": 0.1, "max": 3.0, "default": 1.3},
		"ride_run": {"type": "float", "min": 0.1, "max": 3.0, "default": 1.7},
		"ride_wind": {"type": "float", "min": 1.0, "max": 600.0, "default": 40.0},
		"ridden": {"type": "int", "min": 0, "default": 0},
		"tack": {"type": "string", "default": ""},
		"seat_up": {"type": "int", "min": 0, "max": 64, "default": 16},
		"seat_back": {"type": "int", "min": -32, "max": 32, "default": 0},
		"seat_walk": {"type": "list", "of": "int", "default": []},
		"seat_run": {"type": "list", "of": "int", "default": []},
		# The live animal a baited trap turns it into (ActionsTame.step_traps), "" none.
		"trapped": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "trap"},
		# A baited trap far from every player, on the ground of one of its biomes, catches
		# one on average once in this many days of the game (ActionsTame.step_far_traps);
		# 0 catches none there.
		"trap_days": {"type": "float", "min": 0.0, "default": 0.0},
		# The trap item that catches it ("" any trap that is not `trap_picky`, with a
		# `trapped` item) and what lures it there ([] its `tame_food`); a picky one (a snare)
		# leaves its body lying in it (ActionsTame._put_in).
		"trap_in": {"type": "ref:items", "soft": true, "default": "", "rel": "caught_in"},
		"trap_bait": {"type": "list", "of": "ref:items", "soft": true, "default": [], "rel": "feeds_on"},
		# A large one (AiRules.is_large): the days of the game it takes to tear itself out of a noose (WildlifeTraps).
		"tears_days": {"type": "float", "min": 0.0, "max": 30.0, "default": 0.25},
		# Fishing: what a swimmer becomes in the bag when it is pulled out on a rod's line
		# (WorldActions.fish, Fishing); "" none bites.
		"catch": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "fish"},
	},
	"trees": {
		"leaves": {"type": "enum", "values": ["broad", "needles"]},
		"shape": {"type": "enum", "values": ["", "round", "lobed", "column", "weeping", "umbrella", "cone", "palm"], "default": ""},
		"leaf": {"type": "enum", "values": ["", "pointed", "soft", "curly", "scales", "needles"], "default": ""},
		"blossom": {"type": "color", "default": null},
		# How much a tree of this kind in bloom feeds the bees of a hive near it (Hives.bloom), 0..1.
		"nectar": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"dead": {"type": "bool", "default": false},
		"trunk": {"type": "list", "of": "int", "len": 2, "min": 0},
		"girth": {"type": "list", "of": "int", "len": 2, "min": 2, "max": 24, "default": [6, 6]},
		"taper": {"type": "float", "min": 0.0, "default": 0.0},
		"crook": {"type": "int", "min": 0, "default": 0},
		"roots": {"type": "list", "of": "int", "len": 2, "min": 0, "default": [0, 0]},
		# How many texels up the trunk the roots stand on stilts (mangrove), 0 low roots.
		"stilts": {"type": "int", "min": 0, "max": 8, "default": 0},
		"branches": {"type": "float", "min": 0.2, "max": 2.0, "default": 1.0},
		# What lives on its bark, each 0..1 (tree_volume.gdshader's bark_life): how high moss climbs from its foot, how
		# much lichen, resin and how many of its thick trunks have a hollow.
		"bark_marks": {"type": "list", "of": "float", "len": 4, "min": 0.0, "max": 1.0, "default": [0.0, 0.0, 0.0, 0.0]},
		"crown": {"type": "list", "of": "float", "len": 3, "min": 0.0},
		"tints": {"type": "list", "of": "color", "least": 1},
		"bark": {"type": "string", "default": ""},
		# The bundle's file of the species' looks (tree/look.yaml, see TreeLooks), which names
		# the file it is drawn from in 3D (`volume`, TreeVolumes). Every species has both: a
		# grown tree is drawn only so (a young one without 3D looks in leaf clusters).
		"picture": {"type": "string"},
		# The bundle's picture of a grown tree for its card in «Книга знаний» (tree/book.png,
		# shot in the game by tools/art/trees/book_pictures.py); "" the card shows what it gives.
		"book": {"type": "string", "default": ""},
		"bare": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"seed": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "gather"},
		"log": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "fell"},
		# What a cup hung on its trunk fills with, day after day (an item's `taps`; Taps).
		"sap": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "tap"},
		"twig": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "gather"},
		"hits": {"type": "int", "min": 1, "default": 4},
		# The least power of the axe that takes its wood (mahogany: an iron one's), 0 any; a young one falls to any.
		"hardness": {"type": "int", "min": 0, "default": 0},
		"twigs": {"type": "int", "min": 0, "default": 0},
		"seeds": {"type": "int", "min": 0, "default": 0},
		# The chance a felled tree leaves its `seed` under its crown, and how many then ([least, most]).
		"seed_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
		"seed_fall": {"type": "list", "of": "int", "len": 2, "min": 0, "default": [2, 4]},
		# Shaken by hand (ActionsGather._from_tree): how many things fall off its crown at a shake ([least,
		# most]), each of what it has left this year (ripe fruit, in autumn its seeds, its twigs).
		"shake": {"type": "list", "of": "int", "len": 2, "min": 1, "default": [1, 3]},
		# The grounds besides grass, bare ground and a bed its seed takes root on (planted or by itself):
		# sand (the material of role beach), clay (role bank) and the rest as a biome's `trees_on`.
		"roots_on": {"type": "list", "of": "enum", "values": ["stone", "sand", "clay", "snow", "peat", "salt"], "default": []},
		# Its fruit (a cherry, an apple): picked by hand from the tree while it is ripe (the
		# seasons of a bush's berries, Bushes.BERRY_AMOUNT), `fruits` of it a year; some fall
		# when it is felled then. The client draws them on its crown (look.yaml `fruit`).
		"fruit": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "gather"},
		"fruits": {"type": "int", "min": 0, "default": 0},
		# The share of its fruit that still hangs in winter (rowan): picked then, after the frost (its item's `frosted`).
		"winter_fruit": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# How many of its ripe fruit fall by themselves a day (Storms: ripe past
		# Trees.FRUIT_FALL_FROM), to lie under its crown.
		"fruit_drop": {"type": "float", "min": 0.0, "max": 5.0, "default": 0.0},
		# Nature on its own (ActionsNature): the chance a grown tree's seed takes root near it
		# in a year, how far (cells), how many columns round the spot must be free of trunks
		# and the tries to find a spot.
		"seeding": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.12},
		"seed_reach": {"type": "int", "min": 1, "default": 7},
		"seed_room": {"type": "int", "min": 0, "default": 3},
		"seed_tries": {"type": "int", "min": 1, "default": 4},
		# Nature on its own (ActionsNature.sprout_stumps): a stump of it left in the ground (not
		# uprooted) grows into a young tree of its kind this many warm years (spring to autumn)
		# after it was cut; 0 never (conifers, palms).
		"stump_sprouts": {"type": "float", "min": 0.0, "max": 10.0, "default": 0.0},
	},
	"bushes": {
		# The bundle's picture of the bush for its card in «Книга знаний» (bush/book.png, shot in
		# the game by tools/art/trees/book_pictures.py); "" the card shows what it gives.
		"book": {"type": "string", "default": ""},
		"tint": {"type": "color"},
		"berries": {"type": "color", "default": null},
		"berry_cards": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"cards": {"type": "int", "min": 1},
		"rise": {"type": "float", "min": 0.0},
		"spread": {"type": "vec3"},
		"small": {"type": "bool", "default": false},
		# The file of its looks in 3D in its bundle (the client's TreeVolumes, written by
		# tools/art/trees/src/export_bush.py), "" none: drawn as leaf clusters (Foliage.bushes).
		"volume": {"type": "string", "default": ""},
		"fruit": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "gather"},
		"fruit_count": {"type": "list", "of": "int", "len": 2, "min": 0, "default": [0, 0]},
		# The share of its berries that still hangs in winter (rose hip, guelder rose), as a tree's `winter_fruit`.
		"winter_fruit": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"twigs": {"type": "int", "min": 0, "default": 0},
		"twig": {"type": "ref:items", "soft": true, "default": "", "rel": "drops", "via": "gather"},
		"item": {"type": "ref:items", "default": "", "rel": "drops", "via": "dig_out"},
		# Nature on its own (ActionsNature): the chance the bush puts a new one of its kind
		# beside it in a year, how far (cells) and the tries to find a spot.
		"seeding": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.15},
		"seed_reach": {"type": "int", "min": 1, "default": 3},
		"seed_tries": {"type": "int", "min": 1, "default": 4},
	},
	"biomes": {
		# by_water: a biome only another one's `by_water` lays (an oasis by a desert's water);
		# volcanic: rare regions of new worlds by a noise of their own (see region_from).
		"where": {"type": "enum", "values": ["climate", "sea", "beach", "rock", "plateau", "swamp", "alpine", "glacier", "cave", "by_water", "volcanic", "island"], "default": "climate"},
		# The climate zone the biome belongs to (with climate 1 a zone's biomes lie side by
		# side): a label for the map, the reports and the test world, not a rule.
		"zone": {"type": "enum", "values": ["", "polar", "north", "temperate", "steppe", "hot", "tropic", "mountain"], "default": ""},
		"warmth": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 1.0, "default": [0.0, 1.0]},
		"moisture": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 1.0, "default": [0.0, 1.0]},
		# With the world setting drylands 1 the windows the biome is picked by instead of warmth and
		# moisture (empty: the same): the zoned climate of new worlds is milder and wetter than the old
		# one, so the windows of the hottest and driest biomes are moved to where it reaches.
		"dry_warmth": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 1.0, "default": []},
		"dry_moisture": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 1.0, "default": []},
		"top": {"type": "enum", "values": ["grass", "dirt", "stone", "sand", "clay", "snow", "peat", "salt", "ice", "scree"], "default": "grass"},
		"stone_below": {"type": "float", "min": -1.0, "max": 1.0, "default": -1.0},
		"clay_above": {"type": "float", "min": -1.0, "max": 1.0, "default": 1.0},
		# The ground that shows where the soil noise is above clay_above.
		"clay_as": {"type": "enum", "values": ["grass", "dirt", "stone", "sand", "clay", "snow", "peat", "salt", "ice", "scree"], "default": "clay"},
		"dunes": {"type": "float", "min": 0.0, "default": 0.0},
		# How many tumbleweeds at most roll with the wind round one who stands here (the
		# client's Tumbleweeds, a picture only); 0 none.
		"tumbleweeds": {"type": "int", "min": 0, "max": 8, "default": 0},
		# What the whirls of wind that wander here are of (Whirls): dust on a hot day, fallen leaves in autumn; "" none.
		"whirl": {"type": "enum", "values": ["", "dust", "leaves"], "default": ""},
		"trees": {"type": "shares", "of": "ref:trees", "soft": true, "default": {}, "rel": "spawns"},
		"tree_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"groves": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# The chances of a piece of wood lying in the woods (WorldGen._pieces): a log, a fallen
		# trunk, a broken trunk with a sprout, at one place of each Growth.PIECE_BLOCK square
		# of cells where the biome grows trees, of one of its species.
		"pieces": {"type": "list", "of": "float", "len": 3, "min": 0.0, "max": 1.0, "default": [0.0, 0.0, 0.0]},
		# Grounds besides grass trees grow on here (palms on the sand of a tropical beach).
		"trees_on": {"type": "list", "of": "enum", "values": ["dirt", "stone", "sand", "clay", "snow", "peat", "salt"], "default": []},
		"bushes": {"type": "shares", "of": "ref:bushes", "soft": true, "default": {}, "rel": "spawns"},
		"bush_sparsity": {"type": "int", "min": 0, "default": 0},
		"spawn": {"type": "bool", "default": false},
		# The biome may be chosen for the start of a new world («Start» of «New world», StartFinder),
		# and how hard it is on a newcomer (Biomes.STARTS): mild; cold, the nights ask for a campfire;
		# hot, thirst and weariness by day; frost, from the first evening. "" it is never offered.
		"start": {"type": "enum", "values": ["", "mild", "cold", "hot", "frost"], "default": ""},
		# The bundle's picture of its land for that page (picture.png, shot in the game by
		# tools/art/biomes/pictures.py); "" the page shows the biome's colour.
		"picture": {"type": "string", "default": ""},
		# The chance a bare natural ground cell beside grass grows over in a year where the
		# biome lays grass on top (ActionsNature).
		"grass_back": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.6},
		"sandstorms": {"type": "bool", "default": false},
		# No snow lies all year on the heights (over WorldData.SNOW_LINE) where the climate
		# is as warm as this biome's or warmer (a desert's hills): it thins out from the
		# lowest warmth of the biome over LandLayout.SNOWLESS_FADE.
		"snowless_peaks": {"type": "bool", "default": false},
		# With the setting landscape 1: land of this biome within `by_water_reach` cells of a
		# lake or a river is the biome named here instead (an oasis, green banks in a desert).
		"by_water": {"type": "ref:biomes", "soft": true, "default": "", "rel": "spawns"},
		"by_water_reach": {"type": "int", "min": 0, "max": 64, "default": 0},
		# With the setting landscape 1: a share (0..1) of the level open ground of a swamp
		# that stands a level up in a grassy hummock.
		"hummocks": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# How thick a fog lies over the biome's ground all day, thicker at dawn and dusk
		# (the client's Sky, near the player), 0..1.
		"mist": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# How strong the northern lights are over the biome on a clear winter night (the
		# client's AirEffects, by the biome under the player), 0..1; 0 none.
		"aurora": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"color": {"type": "color"},
		# A special place (backlog 2к item 5, Places): a player who sees the biome's land (or
		# stands in a hall of this kind of cave) gets it on their map with this picture (an id
		# of the client's PlaceMarks.PICTURES) and the biome's title; "" none.
		"landmark": {"type": "enum", "values": ["", "island", "oasis", "volcano", "crystal", "lava", "mushroom", "flooded", "glacier", "salt", "red_rocks"], "default": ""},
		# The colour the biome's ground and water take instead of their own, by the names
		# of the `top` field and water (white sand and turquoise water by a tropical beach,
		# yellow grass in a savanna): the client tints the texture toward it.
		"tints": {"type": "colors", "keys": ["grass", "dirt", "sand", "clay", "snow", "peat", "salt", "water"], "default": {}},
		# What the land strews over its turf and moss beside their own marks (Biomes.MARKS, tools/art/ground_marks/lands.py):
		# needles and roots, old leaves, dry tussocks and bare crust, lichens and stones the frost has sorted.
		"marks": {"type": "enum", "values": ["none", "needles", "leaves", "dry", "lichen"], "default": "none"},
		# A kind of cave (where: cave; the halls of new worlds, WorldGen._halls): each region of
		# CAVE_REGION cells of a tier of halls is one kind, picked by `cave_share` among the
		# kinds of that tier (upper, or lower: TIER_GAP deeper). Its floor and the rock round it
		# are of these materials ("" leaves stone); water stands over the floor to the share
		# `flood` of a hall's height; where the floor dips deepest (the hall's size over
		# `pools_from`, 0..1) it is a pool of `pools`; on the floor a
		# column now and then (`crystal_chance`) is a block of `crystals`.
		"tier": {"type": "enum", "values": ["upper", "lower"], "default": "upper"},
		"cave_share": {"type": "float", "min": 0.0, "default": 1.0},
		# A kind of cave that takes the place of another of its tier: of the regions that are `instead_of`'s
		# (the plain cave's), where the land over the middle is one of `under` (empty: any land), the share
		# `cave_share` (0..1) are its own. The regions of the other kinds stay as they were without it.
		"instead_of": {"type": "ref:biomes", "soft": true, "default": "", "rel": "lives_in"},
		"under": {"type": "list", "of": "ref:biomes", "soft": true, "default": [], "rel": "lives_in"},
		"cave_floor": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
		"cave_walls": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
		"flood": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"pools": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
		"pools_from": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.6},
		"crystals": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
		"crystal_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# Grounds of the mods' materials instead of the named ones: `ground` instead of `top`,
		# `ground_below` instead of the stone below `stone_below`, `ground_above` instead of
		# `clay_as` above `clay_above` ("" keeps the named one; soft, so without its bundle too).
		"ground": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
		"ground_below": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
		"ground_above": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
		# With the setting grounds 1: the material that shows in patches of the biome's grass where
		# the soil noise is above `moss_above` (moss on a wood's floor; "" none; soft).
		"moss": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
		"moss_above": {"type": "float", "min": -1.0, "max": 1.0, "default": 1.0},
		# Volcanic land (where: volcanic; the setting landscape 1, LandLayout._volcanic): land
		# where the region noise is over `region_from` (-1..1; the higher, the rarer); in a grid
		# cell of CONE_GRID cells of it a cone stands with the chance `cones`, `cone_rise` levels
		# high and `cone_reach` cells round, its crater (the share `crater_share` of its reach)
		# floored with `crater`; hot springs where the soil noise is under `springs_below`.
		"region_from": {"type": "float", "min": -1.0, "max": 1.0, "default": 1.0},
		"cones": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"cone_rise": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 30, "default": [12, 20]},
		"cone_reach": {"type": "list", "of": "int", "len": 2, "min": 8, "max": 60, "default": [28, 44]},
		"crater_share": {"type": "float", "min": 0.0, "max": 0.6, "default": 0.22},
		"crater": {"type": "ref:materials", "soft": true, "default": "", "rel": "spawns"},
		"springs_below": {"type": "float", "min": -1.0, "max": 1.0, "default": -1.0},
		# How warm (degrees) the water in this land feels to a body in it (hot springs: WorldCells.water_heat): it
		# steams and never freezes; 0 for plain water.
		"water_heat": {"type": "float", "min": 0.0, "max": 45.0, "default": 0.0},
		# With the setting springs 1: the chance a spring of clean water rises in a square of
		# LandLayout.SPRING_GRID cells of the biome (at the square's one spot, see _springs).
		"spring_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	},
	# What a recipe makes and its by-products (`also`, each with its chance, decided by the
	# job: Crafting.outputs), what it uses up (`needs`), its station (`at`, or one that serves
	# it), the classes of tools in the bag, not used up (`tools`, one of each, worn by `wear`
	# swings an item when wear is on; a vessel such as the clay pot, class `pot`, has no
	# `durability` and never wears), what
	# kind of work it is for the graph and the reports (`process`) and its time.
	"recipes": {
		"makes": {"type": "ref:items", "rel": "produces"},
		"count": {"type": "int", "min": 1, "default": 1},
		"also": {"type": "entries", "default": [], "fields": {
			"item": {"type": "ref:items", "rel": "produces"},
			"count": {"type": "int", "min": 1, "default": 1},
			"chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
		}},
		# Used up when the work is queued; with `any` at least one of the two (Crafting.check).
		"needs": {"type": "amounts", "of": "ref:items", "default": {}, "rel": "consumes"},
		# Used up as `needs` is, but of any items of a group (an item's `groups`): {fish: 2} takes two fish of
		# any kind, mixed too (Crafting.take); one recipe for all instead of one for each kind.
		"any": {"type": "amounts", "of": "word", "default": {}},
		# The group of `any` it is made of above all, where that is not the first of `needs`: what is laid into a
		# station that works by itself (Crafting.main_need): the fish of a roasted one, not the branch it is roasted on.
		"main": {"type": "word", "default": ""},
		# A vessel of water made from vessels of water (Items.holds: sea water boiled into
		# fresh) holds what they held less this share, boiled off (Crafting.water_out).
		"boils_off": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"at": {"type": "ref:items", "default": "", "rel": "requires_station"},
		"tools": {"type": "list", "of": "word", "default": []},
		"wear": {"type": "int", "min": 0, "default": 0},
		"process": {"type": "enum", "values": ["craft", "refine", "smelt", "cook"], "default": "craft"},
		# The seasons it can be made in (Crafting.in_season); none listed: all year.
		"seasons": {"type": "list", "of": "enum", "values": ["spring", "summer", "autumn", "winter"], "default": []},
		"time": {"type": "float", "min": 0.0, "default": 2.0},
		# The best quality (1..100) what it makes can be, whatever its materials (Quality.made).
		"quality_cap": {"type": "int", "min": 1, "max": 100, "default": 100},
		# The level of a skill the recipe opens at (decision 202, Crafting.need_level): the
		# skill of work `skill` (a role of the skills; none: the recipe's own, cooking or the
		# craft, Crafting.skill_role), its best level ever (SkillSet.best_level_of).
		"skill": {"type": "enum", "values": ["", "gather", "chop", "dig", "craft", "smith", "build", "cook", "heal", "hunt", "fish", "swim", "farm"], "default": ""},
		"level": {"type": "int", "min": 0, "max": 20, "default": 0},
	},
	"sounds": {
		"variants": {"type": "int", "min": 1, "default": 1},
		# A note of an instrument recorded at several pitches: the semitones of each variant's file over the note the
		# sound is named for; one played takes the nearest file (Score.pick).
		"pitches": {"type": "list", "of": "int", "least": 0, "min": -48, "max": 48, "default": []},
		"volume": {"type": "float", "min": 0.0, "max": 4.0, "default": 1.0},
		"loop": {"type": "bool", "default": false},
	},
	# A theme of the music (src/client/audio/music_score.gd, music.gd plays it at its
	# moment, by the id): a scale (semitones over the key), the keys a piece may be in, a
	# beat's seconds (from, to), the chords' roots a bar each, the motif "degree:beats"
	# ("-" a rest) and the notes that play it, how it is accompanied, the setting its moment
	# plays from and its rest (see content/music/data/music.yaml).
	"music": {
		"scale": {"type": "list", "of": "int", "least": 2, "min": 0, "max": 24, "default": [0, 2, 4, 7, 9]},
		"keys": {"type": "list", "of": "int", "least": 1, "min": -12, "max": 12, "default": [-5, -3, -2, 0]},
		"beat": {"type": "list", "of": "float", "len": 2, "min": 0.2, "max": 3.0, "default": [0.55, 0.7]},
		"chords": {"type": "list", "of": "int", "least": 1, "min": -12, "max": 24, "default": [0, 5, 9, 7]},
		"voice": {"type": "sound", "default": "note_pluck"},
		"answer": {"type": "sound", "default": ""},
		"bass": {"type": "sound", "default": "note_pluck"},
		"hold": {"type": "sound", "default": "pad"},
		"hold_level": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.35},
		"choir": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"sparkle": {"type": "sound", "default": ""},
		"sparkle_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"motif": {"type": "string", "default": ""},
		"phrases": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 12, "default": [4, 6]},
		"rests": {"type": "float", "min": 0.0, "max": 0.9, "default": 0.25},
		"echo": {"type": "list", "of": "float", "min": 0.0, "max": 2.0, "default": []},
		"ritard": {"type": "float", "min": 0.5, "max": 2.0, "default": 1.0},
		# More motifs (one of `motif` and these a piece), each "[meter] [mode] | notes".
		"motifs": {"type": "list", "of": "string", "default": []},
		"meters": {"type": "list", "of": "enum", "values": ["4/4", "3/4", "6/8"], "least": 1, "default": ["4/4"]},
		"second": {"type": "sound", "default": ""},
		"second_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"strum": {"type": "sound", "default": ""},
		"strum_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"arp": {"type": "sound", "default": ""},
		"arp_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"drum": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"drum_low": {"type": "sound", "default": "drum_boom"},
		"drum_high": {"type": "sound", "default": "drum_tap"},
		"drum_level": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.35},
		"modulate": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"shifts": {"type": "list", "of": "int", "least": 1, "min": -7, "max": 7, "default": [2, -3, -5]},
		# The setting «How often» from which its moment plays (0 rarely: always, 1 sometimes,
		# 2 often only), and minutes before that moment may come again (scaled by Music.RESTS).
		"tier": {"type": "int", "min": 0, "max": 2, "default": 1},
		"rest": {"type": "float", "min": 0.0, "max": 120.0, "default": 15.0},
	},
	# The illnesses (Illnesses, decision 210): what a character catches from food gone stale and from raw
	# water. Food below `stale_below` of its freshness makes one ill with a chance growing from
	# `stale_chance`[0] there to `stale_chance`[1] at rotten; a gulp drunk by hand from a lake or a river with
	# `water_chance`, from the pools of a swamp with `marsh_chance`. Ill, for `time` seconds satiety goes
	# `hunger` times faster and work, jumps and swimming cost `effort` times more stamina; it never takes
	# health and passes by itself (an item's `cures` takes a share of the time off). Additive: each record
	# is rolled in turn, the first that takes is caught. A cold (backlog 2n item 6): a body at least `damp_wet`
	# wet (0: never caught so) in air that feels under `damp_below` degrees, not sat by a fire, catches it
	# after `damp_time` seconds of that (Character._chill_through; drying or warming eases it). An illness with
	# a `chill` is held beside another one at once (Vitals.cold_illness): the air feels that many degrees
	# colder, its `hunger` and `effort` unused; it sneezes once in `sneeze`[0]..`sneeze`[1] seconds
	# (Gestures.SNEEZE; 0: never). One with a `pace` under 1 slows the walk to that share (Vitals.speed_factor); with `heals` false the
	# body does not mend by itself meanwhile (bandages and poultices still do).
	"illnesses": {
		"order": {"type": "int", "min": 0, "default": 0},
		"stale_below": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.5},
		"stale_chance": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 1.0, "default": [0.0, 0.0]},
		"water_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"marsh_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"time": {"type": "float", "min": 1.0, "max": 1800.0, "default": 480.0},
		"hunger": {"type": "float", "min": 1.0, "max": 5.0, "default": 1.5},
		"effort": {"type": "float", "min": 1.0, "max": 5.0, "default": 1.5},
		"pace": {"type": "float", "min": 0.2, "max": 1.0, "default": 1.0},
		"heals": {"type": "bool", "default": true},
		"damp_wet": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"damp_below": {"type": "float", "min": -40.0, "max": 40.0, "default": 12.0},
		"damp_time": {"type": "float", "min": 10.0, "max": 3600.0, "default": 180.0},
		"chill": {"type": "float", "min": 0.0, "max": 20.0, "default": 0.0},
		"sneeze": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 600.0, "default": [0.0, 0.0]},
		"icon": {"type": "string", "default": ""},
	},
	# The kinds of products a pot takes (Dishes, decision 401): what one handful of the kind makes of its own satiety
	# (`food` times it) and what it adds to a bowl: health, golden health, energy, warmth, thirst quenched. Its `taste`
	# decides with the others' which dish it is; `order`: the dish is named and shown by the kind that comes first.
	"pot_kinds": {
		"order": {"type": "int", "min": 0, "default": 0},
		"food": {"type": "float", "min": 0.0, "max": 10.0, "default": 1.0},
		"heal": {"type": "float", "min": 0.0, "max": 20.0, "default": 0.0},
		"fortify": {"type": "float", "min": 0.0, "max": 20.0, "default": 0.0},
		"wakes": {"type": "float", "min": 0.0, "max": 50.0, "default": 0.0},
		"warms": {"type": "float", "min": 0.0, "max": 10.0, "default": 0.0},
		"drink": {"type": "float", "min": 0.0, "max": 20.0, "default": 0.0},
		"taste": {"type": "enum", "values": ["plain", "sweet", "savory"], "default": "plain"},
		"look": {"type": "enum", "values": ["meat", "fish", "root", "round", "head", "cap", "berries", "honey", "ears", "milk"], "default": "round"},
		"color": {"type": "color", "default": "#c08040"},
	},
	# The natures of the tame animals (Natures, Bonds; decision 375): one is given to each as it is tamed, a young one
	# takes a parent's half of the time. Shares of what is usual: how fast it comes to trust (`trust`), what it eats,
	# how fast what it gives grows, how fast it walks and how long it gallops (`wind`), and how readily a beast of the
	# night picks it of those asleep in the open (`raids`); one that `warns` lets its owner know the beast is coming.
	"natures": {
		"order": {"type": "int", "min": 0, "default": 0},
		"trust": {"type": "float", "min": 0.1, "max": 5.0, "default": 1.0},
		"eats": {"type": "float", "min": 0.5, "max": 2.0, "default": 1.0},
		"gives": {"type": "float", "min": 0.5, "max": 2.0, "default": 1.0},
		"speed": {"type": "float", "min": 0.5, "max": 2.0, "default": 1.0},
		"wind": {"type": "float", "min": 0.5, "max": 2.0, "default": 1.0},
		"raids": {"type": "float", "min": 0.0, "max": 5.0, "default": 1.0},
		"warns": {"type": "bool", "default": false},
	},
	# The rare phenomena (Phenomena, decision 239): what comes to the whole world once a year or more rarely, for some
	# days, so that a player has the time to come upon it. In its `season` it begins at a share `from`..`to` of the
	# season, another one each year (by the world's seed and the year: nothing is saved), and lasts `days`: over the first
	# `rise` of them it comes, over the last `fall` it goes (all three counted in days of a season of 14, with which they
	# stretch and shrink). It comes once in `every` years, and then at the `chance`; those of one `group` take turns in
	# place of that, one of them a year (once in the `every` of the first) in their `order`. It comes to its `biomes`: a
	# character who has been in one is told on the first day (`news`, a key) and sees the picture `mark`
	# (PlaceMarks.PICTURES) on the lands of it they know, on the maps, while it lasts; an article of the knowledge book
	# may open on meeting it (`guide`, `phenomena`). While it lasts, the custom plants marked `phenomenon` that its
	# `drifts` name grow on the open grass of its biomes (Grass._bloom): on a share of the cells between `cover`[0] in
	# the gaps and `cover`[1] in the thick of it, on `twos` of those in the thick a second one; `tall`: in the tall
	# grass of the meadows too. Which plant grows on a spot the first of the drifts that takes it says: the ground is
	# waved by the noise of its `size` (wide, middle or small drifts), about -0.7..0.7, and the drift takes the spots
	# where that is `over`..`under`; `pure` of them get its `plant`, the rest its `mixed` one.
	# It may bring a run (WildlifeRun): the swimmers `runs` come up the rivers of its biomes, each kind up those of its own
	# (a creature's `biomes`), from where no one looks, in shoals of `shoal`[0]..[1], `run_most` of them by a player at its
	# height, over and above the numbers of the land (a kind that is about only so has `count` 0).
	# Or a flight (WildlifeFlight): `flocks_a_day`[0]..[1] times a day a flock of one of `flocks`, a kind whose land it is
	# (a creature's `biomes`), goes over the people, `flies` north or south; this share of them (`flock_lands`) comes down.
	# Or a stone falls from the sky (Meteorites): one that `waits` days, from the share of its season it begins at, for a
	# clear night and somebody awake under the open sky, and flies over them then. It comes down in its biomes, in one place
	# for everyone, `falls`[0]..[1] cells from them; in this share of its years (`before_eyes`), if they stand in such a land
	# themselves, right before them. Its `days` begin as it is down: for so long its news are told and both maps show, in
	# place of a mark on each land of it, a circle of `circle` cells round, the place somewhere in it.
	# Or the moon goes over the sun (Eclipses): one that `darkens` [the hours of the game in all, those of them the sun is
	# covered whole]. It `waits` so for a clear day and somebody awake; its news are told a little before. Fields of days
	# (`days`, `rise`, `fall`) say nothing of it.
	"phenomena": {
		"order": {"type": "int", "min": 0, "default": 0},
		# `any`: another season each year, the one before the last year's, so that it is never twice in one.
		"season": {"type": "enum", "values": ["spring", "summer", "autumn", "winter", "any"]},
		"from": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.2},
		"to": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.5},
		"days": {"type": "float", "min": 0.1, "max": 14.0, "default": 5.0},
		"rise": {"type": "float", "min": 0.0, "max": 7.0, "default": 1.0},
		"fall": {"type": "float", "min": 0.0, "max": 7.0, "default": 1.0},
		"every": {"type": "int", "min": 1, "max": 20, "default": 1},
		"chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
		"group": {"type": "string", "default": ""},
		"biomes": {"type": "list", "of": "ref:biomes", "soft": true, "default": [], "rel": "lives_in"},
		"news": {"type": "string", "default": ""},
		"mark": {"type": "string", "default": ""},
		"runs": {"type": "list", "of": "ref:creatures", "soft": true, "default": [], "rel": "brings"},
		"run_most": {"type": "int", "min": 0, "max": 64, "default": 24},
		"shoal": {"type": "list", "of": "int", "len": 2, "min": 1, "default": [5, 8]},
		"flocks": {"type": "list", "of": "ref:creatures", "soft": true, "default": [], "rel": "brings"},
		"flies": {"type": "enum", "values": ["north", "south"], "default": "south"},
		"flocks_a_day": {"type": "list", "of": "int", "len": 2, "min": 0, "max": 24, "default": [0, 2]},
		"flock_lands": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.4},
		"waits": {"type": "float", "min": 0.0, "max": 14.0, "default": 0.0},
		"darkens": {"type": "list", "of": "float", "max": 12.0, "min": 0.0, "default": []},
		"falls": {"type": "list", "of": "int", "len": 2, "min": 100, "max": 4000, "default": [500, 1200]},
		"before_eyes": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"circle": {"type": "int", "min": 40, "max": 400, "default": 110},
		"cover": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 1.0, "default": [0.1, 0.97]},
		"twos": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.6},
		"tall": {"type": "bool", "default": false},
		"drifts": {"type": "entries", "default": [], "fields": {
			"plant": {"type": "ref:plants", "soft": true, "rel": "spawns"},
			"size": {"type": "enum", "values": ["wide", "middle", "small"], "default": "wide"},
			"over": {"type": "float", "min": -1.0, "max": 1.0, "default": -1.0},
			"under": {"type": "float", "min": -1.0, "max": 1.0, "default": 1.0},
			"pure": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
			"mixed": {"type": "ref:plants", "soft": true, "default": "", "rel": "spawns"},
		}},
	},
	# The camps a traveller left (Camps, decision 226, backlog 2о item 10): laid far out, once in a long while, ahead of a
	# player and out of sight. In which lands (`biomes`), how far from the world's start at least (`far`, cells), how many
	# seasons after the last one at least (`rest`). It takes level open ground of `size` [cells east, cells south]: `things`
	# stand in it, each at [east, south] of its north-west corner (two by two cells), fires cold; `cells` are blocks from cell
	# `from` to cell `to` [east, up, south], as ramps falling to side `ramp` (a quarter turn; -1 whole cubes); `lies` are things
	# dropped there. Its chest holds `loot_count` [least, most] of the kinds of `loot`, each up to so many. The `note` (an item
	# that is written on) says one of `notes`, signed `author` (keys): it hangs before cell `note_at` [east, up, south], else on
	# a trunk near by, else lies in the chest.
	# One with `water` (the kinds of water it lies in) is a sunken boat (Wrecks): it takes a level bed under `deep`
	# [least, most] cells of water, whatever the land, turned any way; its `size` is a square, its `things` lie in it in
	# their order (the boat, then the chest in or by it), and what the chest holds is its item's own `loot`.
	"camps": {
		"water": {"type": "list", "of": "enum", "values": ["sea", "lake"], "default": []},
		"deep": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 12, "default": [3, 6]},
		"biomes": {"type": "list", "of": "ref:biomes", "soft": true, "default": [], "rel": "lives_in"},
		"far": {"type": "int", "min": 0, "max": 100000, "default": 5000},
		"rest": {"type": "float", "min": 0.0, "max": 100.0, "default": 4.0},
		"size": {"type": "list", "of": "int", "len": 2, "min": 2, "max": 24},
		"things": {"type": "entries", "default": [], "fields": {
			"item": {"type": "ref:items", "rel": "brings"},
			"at": {"type": "list", "of": "int", "len": 2, "min": 0},
			"turn": {"type": "int", "min": 0, "max": 3, "default": 0},
		}},
		"cells": {"type": "entries", "default": [], "fields": {
			"block": {"type": "ref:materials", "rel": "builds"},
			"from": {"type": "list", "of": "int", "len": 3, "min": 0},
			"to": {"type": "list", "of": "int", "len": 3, "min": 0},
			"ramp": {"type": "int", "min": -1, "max": 3, "default": -1},
		}},
		"lies": {"type": "entries", "default": [], "fields": {
			"item": {"type": "ref:items", "rel": "brings"},
			"at": {"type": "list", "of": "int", "len": 2, "min": 0},
		}},
		"loot": {"type": "amounts", "of": "ref:items", "soft": true, "default": {}, "rel": "brings"},
		"loot_count": {"type": "list", "of": "int", "len": 2, "min": 0, "max": 16, "default": [0, 0]},
		"note": {"type": "ref:items", "soft": true, "default": "", "rel": "brings"},
		"note_at": {"type": "list", "of": "int", "min": 0, "default": []},
		"notes": {"type": "list", "of": "string", "default": []},
		"author": {"type": "string", "default": ""},
	},
	# The collectible cards (Cards, decision 253): a picture of a place, a beast, a trade, a deed, put together of parts
	# got for what the card is about (Album, CardDeeds). `category` is the shelf of the album it stands on, `order` its
	# place there; `picture` a PNG in the bundle's folder with the scene, its relief and what stands out of it side by
	# side (tools/art/cards/README.md; one the size of its first part lies flat behind the frame), `mini` the same in a few
	# points (CardMini), `description` a line under it. Every deed of `ways` gives `parts` of it: what happened (`event`,
	# CardDeeds) and with what: one of the records or a `word` (a kind of weather, of place, of road; "" with no record is
	# any). The first deed of a day gives all its parts, the next ones one each, no more than `most` a day. A card none of
	# whose ways is left (the bundle of its beast is off) is not in the album. A card with `of` in place of `ways` is what
	# that thing of a collection looks like (Cards.COLLECTIONS): nothing is put together, the thing itself is the card;
	# `sign` is a sign other than its shelf's (the antlers of a beast's trophy beside the fish);
	# `gloss` and `sheen` are how it shines and how its colours change as the card turns.
	"cards": {
		"category": {"type": "enum", "values": ["place", "sky", "beast", "craft", "fight", "road", "build", "food", "find", "crew",
			"trophy", "insect", "curio"]},
		"sign": {"type": "enum", "values": ["", "hunt"], "default": ""},
		"order": {"type": "int", "min": 0, "default": 100},
		"of": {"type": "ref:items", "soft": true, "default": "", "rel": "earned_by"},
		"size": {"type": "list", "of": "float", "len": 2, "min": 0.0, "default": []},
		"unit": {"type": "enum", "values": ["", "g", "kg", "mm", "cm", "m", "ct"], "default": ""},
		"gloss": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"sheen": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"picture": {"type": "string", "default": ""},
		"mini": {"type": "string", "default": ""},
		"most": {"type": "int", "min": 1, "max": 256, "default": 5},
		"ways": {"type": "entries", "default": [], "fields": {
			"event": {"type": "enum", "values": ["land", "weather", "sky", "phenomenon", "near", "killed", "tamed", "bitten",
				"made", "station", "gathered", "fished", "harvest", "giant", "crossing", "found", "caught", "road",
				"weapon", "duel", "training", "built", "blocks", "fire", "crew", "trade", "music", "whale"]},
			"parts": {"type": "int", "min": 1, "max": 128, "default": 2},
			"word": {"type": "string", "default": ""},
			"biome": {"type": "ref:biomes", "soft": true, "default": "", "rel": "earned_by"},
			"creature": {"type": "ref:creatures", "soft": true, "default": "", "rel": "earned_by"},
			"item": {"type": "ref:items", "soft": true, "default": "", "rel": "earned_by"},
			"plant": {"type": "ref:plants", "soft": true, "default": "", "rel": "earned_by"},
			"tree": {"type": "ref:trees", "soft": true, "default": "", "rel": "earned_by"},
			"phenomenon": {"type": "ref:phenomena", "soft": true, "default": "", "rel": "earned_by"},
			"blueprint": {"type": "ref:blueprints", "soft": true, "default": "", "rel": "earned_by"},
		}},
	},
	# A ready blueprint (Blueprints, decision 231): a building the build mode's «Blueprints» tab lays as a ghost
	# at once, opened by the building skill's `level`, listed under its `kind`. Its cells are `layers` bottom up,
	# each a list of rows north to south, each a string of letters west to east, all `size` [x, y, z] across; a
	# letter is a `legend` entry "<part or item> [ramp|upper|stairs|hip|notch n|e|s|w] [down]" (a part names
	# a block of `parts`; «down»: the block runs down to the ground under it as a foundation), ' ' leaves a cell
	# as it is, '.' keeps it empty. `ground`: its lowest so many layers go into the ground (a cellar).
	# `things` are built with it (doors, windows, ladders, a hearth, lights: a light `hang`s 0 standing, 1..4 on its
	# wall north, east, south, west, 5 from the ceiling), `extras` are its furniture, laid only when asked; each at
	# [x, y, z] of its north-west cell, turned `turn` quarters. A
	# stretched one (a bridge, a wall, a street) repeats its layers' columns `stretch` [from, to] along
	# `stretch_axis`, each repeat `rise` levels higher on the near side (stairs). `swap`: the blocks a part may
	# be swapped for before it is laid. The title is a translation key. Items are named in full (`tools:door`) as
	# plain strings, binding no bundle: a blueprint whose items are not all loaded is not offered (Blueprints.possible).
	"blueprints": {
		"kind": {"type": "enum", "values": ["home", "work", "water", "guard", "yard"]},
		"level": {"type": "int", "min": 0, "max": 10, "default": 0},
		"size": {"type": "list", "of": "int", "len": 3, "min": 1, "max": 48},
		"ground": {"type": "int", "min": 0, "max": 8, "default": 0},
		"parts": {"type": "map", "of": "string", "default": {}},
		"legend": {"type": "map", "of": "string", "default": {}},
		"layers": {"type": "layers", "default": []},
		"things": {"type": "entries", "default": [], "fields": {
			"item": {"type": "string"},
			"at": {"type": "list", "of": "int", "len": 3, "min": -48, "max": 48},
			"turn": {"type": "int", "min": 0, "max": 3, "default": 0},
			"hang": {"type": "int", "min": 0, "max": 5, "default": 0},
		}},
		"extras": {"type": "entries", "default": [], "fields": {
			"item": {"type": "string"},
			"at": {"type": "list", "of": "int", "len": 3, "min": -48, "max": 48},
			"turn": {"type": "int", "min": 0, "max": 3, "default": 0},
		}},
		"stretch": {"type": "list", "of": "int", "len": 2, "min": 0, "max": 47, "default": [0, -1]},
		"stretch_axis": {"type": "enum", "values": ["x", "z"], "default": "x"},
		"rise": {"type": "int", "min": 0, "max": 2, "default": 0},
		"swap": {"type": "map", "of": "list", "item_of": "string", "default": {}},
	},
	# A melody every new character finds in its music window's slots (Music.presets, decision 210), in the
	# order loaded, at most Melody.MOST_MELODIES of them: its pace (seconds a step) and its tracks written as
	# Melody.parse reads them ("row:length", "row+row:length" a chord, "-:length" a rest). The
	# title is a translation key.
	"melodies": {
		"beat": {"type": "float", "min": 0.1, "max": 0.6, "default": 0.25},
		"main": {"type": "string", "default": ""},
		"pipe": {"type": "string", "default": ""},
		"gusli": {"type": "string", "default": ""},
		"drum": {"type": "string", "default": ""},
		"flute": {"type": "string", "default": ""},
		"kalimba": {"type": "string", "default": ""},
		"lyre": {"type": "string", "default": ""},
		"bells": {"type": "string", "default": ""},
	},
	# How a new world starts (Starts): what bare hands do (Tools.HAND: their power, the
	# cells a swing takes, the seconds it lasts, the cells they reach, the grass they cut,
	# and how many times slower than they swing they dig soft ground), what the bag holds
	# and what stands by the spawn, each thing `at` so many cells east and south of it.
	"starts": {
		"hand_power": {"type": "int", "min": 0, "default": 1},
		"hand_area": {"type": "int", "min": 1, "default": 1},
		"hand_swing": {"type": "float", "min": 0.05, "default": 0.45},
		"hand_reach": {"type": "int", "min": 1, "default": 4},
		"hand_blow_reach": {"type": "float", "min": 0.1, "max": 3.0, "default": 0.9},
		"hand_mows": {"type": "enum", "values": ["none", "tall", "all"], "default": "all"},
		"hand_slow": {"type": "float", "min": 1.0, "default": 2.0},
		"bag": {"type": "amounts", "of": "ref:items", "default": {}, "rel": "starts_with"},
		"camp": {"type": "entries", "default": [], "fields": {
			"item": {"type": "ref:items", "rel": "starts_with"},
			"at": {"type": "list", "of": "int", "len": 2},
		}},
		# A start in a biome the world's host chose (StartFinder): how many cells from the world's
		# middle it is looked for, and what must be near it, else the search goes on: the share of
		# the land round it that is of the biome, the cells on foot to fresh water at most, the trees
		# and the plants with food (fruit trees, bushes with berries) within StartLook.NEAR cells at least.
		"seek_reach": {"type": "int", "min": 0, "max": 32768, "default": 8192},
		"near_share": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.5},
		"near_water": {"type": "int", "min": 0, "default": 192},
		"near_trees": {"type": "int", "min": 0, "default": 20},
		"near_food": {"type": "int", "min": 0, "default": 5},
	},
	# The world generator's numbers (Terrain, LandBase._terrain): one record, core:default, that a mod
	# changes by a patch (only in worlds made with it: the kind is not additive). The noises: [frequency,
	# octaves] each (the settings scale some, see LandBase._noises); the world settings' tables: one
	# value per level (0 little, 1 usual, 2 much); the rest are cells, levels and noise levels.
	"terrain": {
		"noise_land": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.00028, 4.0]},
		"noise_hills": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.005, 4.0]},
		"noise_ridges": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.009, 3.0]},
		"noise_mount": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.0022, 2.0]},
		"noise_peak": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.0016, 1.0]},
		"noise_shape": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.012, 2.0]},
		"noise_cliff": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.006, 2.0]},
		"noise_plateau": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.0035, 2.0]},
		"noise_roll": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.003, 2.0]},
		"noise_steep": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.045, 2.0]},
		"noise_soil": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.025, 2.0]},
		"noise_forest": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.015, 2.0]},
		"noise_gully": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.01, 1.0]},
		"noise_pools": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.07, 2.0]},
		"noise_swamp": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.006, 2.0]},
		"noise_dunes": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.035, 2.0]},
		"noise_temp": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.0005, 1.0]},
		"noise_moist": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.0008, 2.0]},
		"noise_zone": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.0005, 1.0]},
		"noise_edge": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.04, 2.0]},
		"noise_flow": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.0009, 2.0]},
		"noise_river": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.0018, 2.0]},
		"noise_lake": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.004, 2.0]},
		"noise_range": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.003, 1.0]},
		"noise_gorge": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.005, 2.0]},
		"noise_crag": {"type": "list", "of": "float", "len": 2, "min": 0.0, "max": 16.0, "default": [0.06, 2.0]},
		"size_scale": {"type": "list", "of": "float", "len": 3, "min": 0.05, "max": 10.0, "default": [0.4, 1.0, 2.2]},
		"water_share": {"type": "list", "of": "float", "len": 3, "min": 0.0, "max": 0.95, "default": [0.25, 0.4, 0.58]},
		"mountains_from": {"type": "list", "of": "float", "len": 3, "min": -1.0, "max": 1.0, "default": [0.5, 0.3, 0.12]},
		"rivers_from": {"type": "list", "of": "float", "len": 3, "min": -1.0, "max": 1.0, "default": [0.1, -0.1, -0.3]},
		"lakes_from": {"type": "list", "of": "float", "len": 3, "min": -1.0, "max": 1.0, "default": [0.66, 0.55, 0.45]},
		"biome_scale": {"type": "list", "of": "float", "len": 3, "min": 0.05, "max": 10.0, "default": [0.5, 1.0, 2.0]},
		"mount_rise": {"type": "float", "min": 0.0, "max": 30.0, "default": 15.0},
		"ridge_rise": {"type": "float", "min": 0.0, "max": 20.0, "default": 5.0},
		"rock_line": {"type": "int", "min": 1, "max": 40, "default": 15},
		"mount_woods": {"type": "int", "min": 0, "max": 40, "default": 7},
		"alpine_below": {"type": "int", "min": 0, "max": 40, "default": 6},
		"snowless_fade": {"type": "float", "min": 0.001, "max": 1.0, "default": 0.02},
		"range_foot": {"type": "float", "min": 0.0, "max": 30.0, "default": 4.0},
		"range_rise": {"type": "float", "min": 0.0, "max": 40.0, "default": 26.0},
		"crag_rise": {"type": "float", "min": 0.0, "max": 20.0, "default": 3.0},
		"low_range_rise": {"type": "float", "min": 0.0, "max": 30.0, "default": 14.0},
		"gorge_floor": {"type": "float", "min": 0.0, "max": 10.0, "default": 2.0},
		"gorge_terraces": {"type": "float", "min": 0.05, "max": 0.99, "default": 0.7},
		"gorge_fade": {"type": "float", "min": 1.0, "max": 1000.0, "default": 60.0},
		"gorge_reach": {"type": "float", "min": 1.0, "max": 100.0, "default": 40.0},
		"tor_from": {"type": "float", "min": -1.0, "max": 1.0, "default": 0.7},
		"mesa_from": {"type": "float", "min": -1.0, "max": 1.0, "default": 0.18},
		"mesa_levels": {"type": "list", "of": "float", "least": 1, "min": 0.0, "max": 40.0, "default": [5.0, 9.0, 12.0, 17.0, 21.0]},
		"mesa_hollow_from": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.15},
		"mesa_hollow": {"type": "int", "min": 1, "max": 32, "default": 12},
		"canyon_step": {"type": "float", "min": 0.1, "max": 50.0, "default": 3.5},
		"butte_from": {"type": "float", "min": -1.0, "max": 1.0, "default": 0.56},
		"dry_warm": {"type": "float", "min": 0.0, "max": 255.0, "default": 140.0},
		"dry_wet": {"type": "float", "min": 0.0, "max": 255.0, "default": 135.0},
		"dry_blend": {"type": "float", "min": 0.1, "max": 128.0, "default": 10.0},
		"ravine_depth": {"type": "int", "min": 1, "max": 20, "default": 6},
		"ravine_floor": {"type": "float", "min": 0.0, "max": 10.0, "default": 1.5},
		"ravine_terraces": {"type": "float", "min": 0.05, "max": 0.99, "default": 0.7},
		"flat_beach": {"type": "float", "min": 0.0, "max": 200.0, "default": 28.0},
		"shore_low": {"type": "float", "min": 0.0, "max": 10.0, "default": 1.5},
		"shore_fade_from": {"type": "float", "min": 0.0, "max": 1000.0, "default": 70.0},
		"shore_fade_to": {"type": "float", "min": 1.0, "max": 2000.0, "default": 140.0},
		"shallows_wide": {"type": "float", "min": 0.0, "max": 200.0, "default": 14.0},
		"lake_shore_run": {"type": "float", "min": 1.0, "max": 50.0, "default": 4.0},
		"lake_shore": {"type": "float", "min": 0.0, "max": 200.0, "default": 16.0},
		"pool_shore": {"type": "float", "min": 0.0, "max": 200.0, "default": 40.0},
		"river_mouth": {"type": "float", "min": 1.0, "max": 5000.0, "default": 400.0},
		"river_mouth_wide": {"type": "float", "min": 1.0, "max": 5000.0, "default": 900.0},
		"river_longer": {"type": "float", "min": 0.1, "max": 10.0, "default": 2.0},
		"river_widest": {"type": "float", "min": 1.0, "max": 10.0, "default": 4.0},
		"river_dry": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.45},
		"river_wet": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.9},
		"river_sink": {"type": "float", "min": 0.1, "max": 20.0, "default": 1.5},
		"river_deep": {"type": "int", "min": 1, "max": 10, "default": 4},
		"bank_shallow": {"type": "float", "min": 0.0, "max": 20.0, "default": 2.0},
		"bank_run": {"type": "float", "min": 1.0, "max": 10.0, "default": 2.0},
		"lakes_wider": {"type": "float", "min": 0.1, "max": 10.0, "default": 2.0},
		"wet_fade_wide": {"type": "float", "min": 0.001, "max": 1.0, "default": 0.02},
		"river_climb": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.85},
		"rapid_at": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.65},
		"rapid_boulders": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.12},
		"delta_reach": {"type": "float", "min": 0.0, "max": 2000.0, "default": 160.0},
		"delta_spread": {"type": "float", "min": 0.0, "max": 200.0, "default": 16.0},
		"delta_slope": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.001},
		"zone_slower": {"type": "float", "min": 0.1, "max": 20.0, "default": 2.5},
		"zone_spread": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.18},
		"big_biomes": {"type": "float", "min": 0.1, "max": 20.0, "default": 4.0},
		"big_biomes_octaves": {"type": "int", "min": 0, "max": 6, "default": 2},
		"warp": {"type": "float", "min": 0.0, "max": 2000.0, "default": 220.0},
		"warp_freq": {"type": "float", "min": 0.0001, "max": 1.0, "default": 0.004},
		"edge_fray": {"type": "float", "min": 0.0, "max": 0.2, "default": 0.006},
		"oasis_flow": {"type": "float", "min": 0.0, "max": 2.0, "default": 0.25},
		"clay_reach": {"type": "float", "min": 0.0, "max": 20.0, "default": 2.0},
		"clay_fray": {"type": "float", "min": 0.0, "max": 20.0, "default": 3.0},
		"clay_soil": {"type": "float", "min": -1.0, "max": 1.0, "default": 0.1},
		"steep_stone": {"type": "float", "min": -1.0, "max": 1.0, "default": 0.15},
		"steep_rock": {"type": "float", "min": -1.0, "max": 1.0, "default": 0.4},
	},
	# The eras of progress (Eras): their order, from 0, and the most steps of making from
	# the start their things are expected to take (0: not checked). A label the content
	# graph checks: it locks nothing in play.
	"eras": {
		"order": {"type": "int", "min": 0},
		"depth": {"type": "int", "min": 0, "default": 0},
	},
	# The skills (Skills, decision 164): what kind of work each grows from and speeds up
	# (`role`, the engine asks by it), its place in the window (`order`), its levels and the
	# points of work the first one takes, each next `growth` times more, how much faster
	# the work is at the last level (`speed`: the share of pace added, 1 = twice as fast),
	# the points a whole thing gives where the work has no time of its own
	# (`each`: a beast killed, a fish caught), the chance at the last level of one more of
	# what the work gives (`yield`), the quality it adds at the last level to what the
	# work gets or to the most a thing made can be (`quality`, points of 1..100, Quality), how much less stamina the work costs at the last
	# level (`effort`, a share of the cost), how much more a blow of the work does
	# (`might`, a share of the tool's power: hunting), by what share the wary beasts notice
	# one stalking nearer at the last level (`stealth`: hunting, Wildlife.notice) and the chance a swing does not
	# wear the tool (`care`), and the most health it adds at the last level (`health`, given
	# a whole cell of Vitals.CELL at a time as the levels go: physique, role `endure`, grows
	# from the health lost and the time spent hungry, thirsty, cold or hot; its `each` is the
	# points for one health lost), and the kilograms it adds to the carrying limit at the
	# last level (`carry`, an even share at each level: strength, role `carry`, grows from
	# walking with a heavy load). docs/balance/GAME_BALANCE_DESIGN.md has the formulas.
	# Articles of the knowledge book on how the world works (decision 200, stage 3): `title`, the
	# text in `description` (2–4 lines), the place in the list (`order`), the event of the
	# character's life that opens it (Knowledge.EVENTS: "start" open from the first day), the
	# picture: an interface icon by name (`icon`, UiStyle, or a picture of the body's state,
	# ItemIcons.UI: heart, food, water…) or a thing's (`item`), and the strip of the «Мир» tab it
	# stands under (`section`: the body's state, the skills or the world; `tips`: a topic of the
	# «Советы» tab). `tips` are short tips, one sentence or two each (`description`), with a picture
	# of their own: the loading screen shows them in turn, the book under their article. A tip whose
	# thing is not loaded (its bundle is off) is left out.
	"guide": {
		"order": {"type": "int", "min": 0, "default": 0},
		"section": {"type": "enum", "values": ["world", "body", "skills", "tips", "start"], "default": "world"},
		"opens": {"type": "enum", "values": ["start", "night", "hungry", "thirsty", "cold", "wet", "rain", "snow",
			"hurt", "tired", "death", "campfire", "station", "autumn", "winter", "fossil", "storm", "thin_ice", "path", "wildfire", "skill",
			"weather_signs", "ill", "crew", "spoiled", "insect", "fish", "crossing", "afloat", "climb", "phenomenon", "dawn", "whale"]},
		# When the article is needed: the first time this event comes in a character's life (Knowledge.EVENTS; "" never),
		# a quiet line on the screen (BookHint, decision 242) names what has come over them (`hint`) and what to do about
		# it at once (`advice`, both keys), and a tap on it opens the article. Its picture is the article's `icon`.
		"hint_at": {"type": "enum", "values": ["", "night", "hungry", "thirsty", "cold", "wet", "rain", "snow", "hurt",
			"tired", "death", "campfire", "station", "autumn", "winter", "fossil", "storm", "thin_ice", "path", "wildfire",
			"skill", "weather_signs", "ill", "crew", "spoiled", "insect", "fish", "crossing", "afloat", "climb", "dawn", "whale"],
			"default": ""},
		"hint": {"type": "string", "default": ""},
		"advice": {"type": "string", "default": ""},
		# The states of the character it explains (the client's BodyState.KEYS): the hint of one leads to it (PersonHints).
		"states": {"type": "list", "of": "enum", "values": ["gold", "mend", "warm", "vigor", "rested", "table", "calm", "masked",
			"visions", "spores", "drunk", "ill", "cold", "chilled", "sleep", "food", "water", "breath", "load", "feel", "swimming",
			"clothes", "fire", "fireside", "bath", "roof", "wet", "toil"], "default": []},
		# An article that `opens` by a phenomenon: at the first meeting with one of these.
		"phenomena": {"type": "list", "of": "ref:phenomena", "soft": true, "default": [], "rel": "opened_by"},
		"icon": {"type": "string", "default": ""},
		"item": {"type": "ref:items", "soft": true, "default": "", "rel": "pictures"},
		"tips": {"type": "entries", "default": [], "fields": {
			"description": {"type": "string"},
			"icon": {"type": "string", "default": ""},
			"item": {"type": "ref:items", "soft": true, "default": "", "rel": "pictures"}}},
		# A newcomer's milestones, in order (the article «Первый день», decision 242; FirstDay): `title`, what to
		# do, and `description`, where to get what it takes (keys); the thing it is about (`item`), or an interface
		# `icon` for its picture; what tells it is done (`done`): the thing was in the bag (a tool: any of its
		# class), the character's own bed stands, their land or their team's is claimed, a night was lived
		# through; and when it is told (`when`): always, on a server only, or first of all from the dusk on.
		# `line`: the words of the line on the screen for a milestone that nothing is made for.
		"steps": {"type": "entries", "default": [], "fields": {
			"title": {"type": "string"},
			"description": {"type": "string"},
			"line": {"type": "string", "default": ""},
			"icon": {"type": "string", "default": ""},
			"item": {"type": "ref:items", "soft": true, "default": "", "rel": "pictures"},
			"done": {"type": "enum", "values": ["had", "bed", "land", "dawn"], "default": "had"},
			"when": {"type": "enum", "values": ["always", "server", "dusk"], "default": "always"},
		}},
		# Where the raw things of the milestones come from, in a few words (`title`, a key) for the line on the screen.
		"finds": {"type": "entries", "default": [], "fields": {
			"item": {"type": "ref:items", "soft": true, "rel": "pictures"},
			"title": {"type": "string"},
		}},
	},
	"skills": {
		# The picture of its card in the knowledge book (a thing's icon), and how it grows, in
		# words (a key), shown there.
		"item": {"type": "ref:items", "soft": true, "default": "", "rel": "pictures"},
		"grows": {"type": "string", "default": ""},
		# The works; and the kinds of things a hand masters (Mastery.KINDS, group `hand`).
		"role": {"type": "enum", "values": ["gather", "chop", "dig", "craft", "smith", "build", "cook", "heal", "hunt", "fish", "swim", "farm", "endure", "carry",
			"tools", "arms", "clothes", "ornaments", "furniture"]},
		# The other works it grows from and serves, beside `role` (the body: endure, and carry).
		"also": {"type": "list", "of": "enum", "values": ["endure", "carry"], "default": []},
		"order": {"type": "int", "min": 0, "default": 0},
		# The group its bar stands in on the «Character» tab: what is got from the world, what
		# is made, how practised the hand is at a kind of thing (Mastery), the body (PersonPanel.GROUPS).
		"group": {"type": "enum", "values": ["gain", "make", "hand", "body"], "default": "gain"},
		# A skill split off another: a character saved before it was there starts it with the
		# points of the skill of this role (SkillSet.from_dict); "" for none.
		"heir_of": {"type": "enum", "values": ["", "craft", "cook"], "default": ""},
		"levels": {"type": "int", "min": 1, "max": 20, "default": 10},
		"first": {"type": "float", "min": 1.0, "default": 120.0},
		"growth": {"type": "float", "min": 1.0, "max": 4.0, "default": 1.45},
		"speed": {"type": "float", "min": 0.0, "max": 4.0, "default": 1.0},
		"each": {"type": "float", "min": 0.0, "default": 0.0},
		"yield": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"quality": {"type": "float", "min": 0.0, "max": 100.0, "default": 30.0},
		"effort": {"type": "float", "min": 0.0, "max": 0.9, "default": 0.4},
		"might": {"type": "float", "min": 0.0, "max": 2.0, "default": 0.0},
		"stealth": {"type": "float", "min": 0.0, "max": 0.9, "default": 0.0},
		# The share of a shot's misses the skill takes off at the last level (hunting: 0.8).
		"aim": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"care": {"type": "float", "min": 0.0, "max": 0.9, "default": 0.5},
		"health": {"type": "float", "min": 0.0, "max": 200.0, "default": 0.0},
		"carry": {"type": "float", "min": 0.0, "max": 200.0, "default": 0.0},
		# Healing (herbalism): by what share a medicine heals more at the last level (`mend`), and
		# the share of an illness's time left a cure takes off on top of the item's `cures` (`cure`).
		"mend": {"type": "float", "min": 0.0, "max": 2.0, "default": 0.0},
		"cure": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# The share taken off the chance to fall ill from stale or raw food and raw water (`guard`).
		"guard": {"type": "float", "min": 0.0, "max": 0.9, "default": 0.0},
		# How many times more often seeds are found on wild plants at the last level, on top
		# of once (`seeds`: herbalism 1.0 doubles them; SkillSet.seed_luck).
		"seeds": {"type": "float", "min": 0.0, "max": 4.0, "default": 0.0},
		# The miner's sense (digging, backlog 2л.4; SkillSet.ore_sense, OreSense): from level
		# `sense_from` (0 never) ore hidden behind the stone struck now and then glints through
		# it, up to `sense_reach` cells behind it at the last level (1 at the first), after a
		# strike with the chance `sense_chance` at the last level (half of it at the first).
		"sense_from": {"type": "int", "min": 0, "max": 20, "default": 0},
		"sense_reach": {"type": "int", "min": 1, "max": 4, "default": 1},
		"sense_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# Reading trails (hunting; SkillSet.trail_reach, BeastWays): from level `trail_from` (0 never) the trails of
		# the wild beasts that leave a `track` show, `trail_first` cells back along the way each came at that level,
		# up to `trail_reach` at the last one (at most as long as BeastWay.MOST keeps).
		"trail_from": {"type": "int", "min": 0, "max": 20, "default": 0},
		"trail_first": {"type": "int", "min": 1, "max": 160, "default": 30},
		"trail_reach": {"type": "int", "min": 1, "max": 160, "default": 30},
		# Fading (decision 202, SkillSet.rest): after `fade_after` game days unused the skill
		# loses its `fade` share of points a game day, never below `fade_floor` of its best.
		"fade_after": {"type": "float", "min": 0.0, "default": 3.0},
		"fade": {"type": "float", "min": 0.0, "max": 0.5, "default": 0.01},
		"fade_floor": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.5},
	},
	"plants": {
		"kind": {"type": "enum", "values": ["tuft", "tall_grass", "flowers", "herbs", "ears", "reeds", "moss",
			"mushrooms", "glow_mushrooms", "custom", "crop", "sapling", "giant", "weed"]},
		"gives": {"type": "amounts", "of": "ref:items", "soft": true, "default": {}, "rel": "drops", "via": "mow"},
		"chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
		# Items found now and then besides (wild seeds in the grass): item -> the chance
		# (0..1) one of it drops with each plant cut, rolled apart from `chance`.
		"finds": {"type": "shares", "of": "ref:items", "soft": true, "default": {}, "rel": "drops", "via": "mow"},
		"pick": {"type": "bool", "default": false},
		# What digging the cell it grows on gives besides the cell's own (madder root,
		# ActionsDig.dig): item -> how many.
		"root": {"type": "amounts", "of": "ref:items", "soft": true, "default": {}, "rel": "drops", "via": "dig_out"},
		# A deposit, no plant to cut (obsidian on basalt, sulphur by a hot spring): item -> how many a tool of class `dig`
		# with the power of `hardness` breaks off it (Tools.can_break, ActionsDig.deposit_at). The ground under it stays,
		# and it grows there again in spring; a weaker tool leaves it and the ground under it be.
		"breaks_to": {"type": "amounts", "of": "ref:items", "soft": true, "default": {}, "rel": "drops", "via": "dig"},
		"dig": {"type": "enum", "values": ["shovel", "pickaxe"], "default": "pickaxe"},
		"hardness": {"type": "int", "min": 0, "default": 1},
		# A deposit (`breaks_to`) the map remembers once the player saw it, as it does ore and clay (Deposits).
		"on_map": {"type": "bool", "default": false},
		"bloom": {"type": "color", "default": null},
		"perch": {"type": "float", "min": 0.0, "max": 4.0, "default": 0.25},
		# How much a cell where this grows feeds the bees of a hive near it (Hives.bloom), 0..1.
		"nectar": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"winter": {"type": "bool", "default": true},
		# Its berries show over the snow in winter and it is picked from under it (cranberries, backlog 2д.4).
		"snow_berries": {"type": "bool", "default": false},
		"sprite": {"type": "string", "default": ""},
		"frames": {"type": "int", "min": 1, "default": 1},
		# How many cards side by side draw one frame (a sapling wider than a crop): the
		# sprite's frames are each `across` columns of PLANT_W px, left to right.
		"across": {"type": "int", "min": 1, "max": 4, "default": 1},
		# About half the plants are drawn mirrored left to right, by where they stand (grass.gdshader `mirrored`); false
		# for a picture with a light drawn on one side (a mushroom's cap, a pumpkin), which would show from the other.
		"mirror": {"type": "bool", "default": true},
		# bare: open ground other than grass (the sand and stone of a desert: cacti); water:
		# the surface of still water (a lake, a pond, a swamp's pools; not the sea, not a river),
		# its picture lying flat on it (water lilies; Grass.on_water); seafloor: the floor under the sea, standing on
		# its own ground (`on`), picked from the surface over it (corals on a reef; Grass.on_floor).
		"grows": {"type": "enum", "values": ["meadow", "shade", "woods", "bank", "field", "bare", "water", "seafloor"], "default": "meadow"},
		# A plant that grows on water (or on the sea's floor) does so where the water is at most this many cells deep.
		"water_depth": {"type": "int", "min": 1, "max": 16, "default": 4},
		# On the floor under the water (grows: seafloor): only where it is at least this many cells deep; and it is taken only
		# by one who dived to it (mussels, seaweed; ActionsDive), not from the surface as a coral. With `fresh_water` it grows
		# on the bed of lakes and rivers instead of the sea's.
		"water_from": {"type": "int", "min": 1, "max": 16, "default": 1},
		"dive": {"type": "bool", "default": false},
		# A custom plant grows only within this many cells of water (a sundew round the bog
		# pools; Grass._near_water); 0 anywhere its `grows` says.
		"near_water": {"type": "int", "min": 0, "max": 8, "default": 0},
		# That water is a lake's, a river's or a hot spring's, not the sea's (sulphur round the springs of a volcano).
		"fresh_water": {"type": "bool", "default": false},
		# The share of the places within `near_water` cells of water a custom plant grows
		# on, when it grows there more often than its `cover` (sedge by the water); with it
		# set, `near_water` no longer keeps the plant from the rest of its ground. -1 unset.
		"water_cover": {"type": "float", "min": -1.0, "max": 1.0, "default": -1.0},
		# How a plant drawn from its own picture changes as it stands (grass.gdshader): shy — it folds as someone
		# passes, night — it opens at dusk; the second half of its frames is the plant so
		# (the folded, the open one). sun — its head turns after the sun and back to the east by night (a sunflower): all
		# its frames sixteen times over (Plants.SUN_VIEWS), its head facing the viewer first, then turned a sixteenth of a
		# circle farther to the right each time (the ninth looks away), all in the same light. Texels of its picture with an
		# alpha of 200..240 glint in the sun (dew).
		"looks": {"type": "enum", "values": ["", "shy", "night", "sun"], "default": ""},
		# Picking it breathes out a puff of spores (a puffball; the client's Effects.puff).
		"puff": {"type": "bool", "default": false},
		# It comes up only after rain (Clock.shrooms; a puffball): grows on a soaked ground
		# once the rain stops, each place a little sooner or later, and goes after some dry days.
		"after_rain": {"type": "bool", "default": false},
		# It comes up only in autumn, in a wave (Clock.autumn_wave): place by place from the first
		# days of autumn, and goes at its end (honey fungus, porcini).
		"autumn": {"type": "bool", "default": false},
		# A custom plant that comes up only while a rare phenomenon that names it lasts (the `drifts` of `phenomena`:
		# the flowers of the steppe in bloom), place by place in its wave (Calendar.bloom), whatever its `grows` says.
		"phenomenon": {"type": "bool", "default": false},
		# How far the tips of a custom plant, a crop or a sapling sway in the wind, as a share
		# of a grass tuft's (grass.gdshader, PixelTextures.sway_texel); 0 stiff (a cactus, a puffball).
		"sway": {"type": "float", "min": 0.0, "max": 2.0, "default": 1.0},
		# grass: the picture is greys the shader multiplies with the grass colour of the place
		# (twice the grey; 128 the grass itself), so the plant takes the meadow's tint (sedge).
		"tint": {"type": "enum", "values": ["", "grass"], "default": ""},
		# Stepping on it crushes it (ActionsDig.tread), and its spores make the one who
		# stepped see the picture swim and blur this many seconds (Vitals.spores_in); 0 never.
		"crush": {"type": "float", "min": 0.0, "max": 60.0, "default": 0.0},
		# A custom plant a body cannot walk through, two cells high round its root, like a
		# trunk (Grass.solid_plant, Body); one that `pricks` takes that much health from
		# whoever touches it, now and then (Character._touch_spines; a cactus).
		"solid": {"type": "bool", "default": false},
		"pricks": {"type": "float", "min": 0.0, "max": 50.0, "default": 0.0},
		# The share of the places on the open meadows (Grass.RING_GRID cells apart) where
		# it grows in a fairy ring (Grass.fairy_ring); 0 never.
		"rings": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# Of the cells in the shade of the crowns where the plant's noise is high, the share it
		# grows on (Grass._forest_floor; glowing mushrooms; a mushroom cave has its own count).
		"forest_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.55},
		# Of the ground cells beside a trunk (a tree's, a stump's, on their four sides, its foot at their level), the
		# share where it comes up against the bark (Grass.at_trunk; mushrooms, and a custom plant: honey fungus); 0 never.
		"trunks": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# A custom plant: the same share beside a stump or a trunk lying in the woods, in place of `trunks`
		# (Grass.trunk_way; honey fungus); -1 as `trunks`.
		"stumps": {"type": "float", "min": -1.0, "max": 1.0, "default": -1.0},
		# A crop (kind crop, sown on a bed from an item with `crop`): the days it grows in
		# the warm seasons on a wet bed until it is ripe (its last frame), and whether a
		# scythe cuts it (grain, flax), not only hands and a sickle.
		"grow_days": {"type": "float", "min": 0.0, "default": 0.0},
		"mown": {"type": "bool", "default": false},
		# A crop's giant (a plant of kind giant: one frame `across` 4, its `gives`): four ripe beds of the crop
		# side by side (a square of 2x2) grow together into it, at the chance `giant_chance` when the last of
		# them ripens (ActionsFarm.try_giant); reaped, it gives its own `gives` in place of theirs.
		"giant": {"type": "ref:plants", "soft": true, "default": "", "rel": "grows_into", "via": "sow"},
		"giant_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		# A crop that feeds the soil (peas, backlog 2и item 2): the bed it is reaped from stays fertilised for the next
		# sowing at this pace, as by compost (`fertilises`); 0 leaves the bed as it was.
		"leaves_fed": {"type": "float", "min": 0.0, "max": 4.0, "default": 0.0},
		# What a ripe crop crosses into (flowers, backlog 2г item 32): watered by a can while ripe crop `with` grows
		# beside it, side by side, it makes crop `makes` at the chance `chance` a day (more with the farming skill,
		# ActionsFarm.cross): a sprout on a free bed by the pair, else its seeds in the bag. Either of the two may
		# list the pair (Plants.CROSSES).
		"crosses": {"type": "entries", "default": [], "fields": {
			"with": {"type": "ref:plants", "soft": true, "rel": "requires"},
			"makes": {"type": "ref:plants", "soft": true, "rel": "grows_into", "via": "sow"},
			"chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.1},
		}},
		# Weeds (kind weed, one record: ActionsFarm): the chance a day a bed with none gets them in the warm seasons,
		# that share of it under a greenhouse, and the pace a crop keeps under grown weeds (less as they grow).
		"sprouts": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"under_glass": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
		"slows": {"type": "float", "min": 0.0, "max": 1.0, "default": 1.0},
		# A sapling (kind sapling, planted from an item with `crop` on open ground): the tree
		# it becomes when it has grown its `grow_days`.
		"tree": {"type": "ref:trees", "soft": true, "default": "", "rel": "grows_into", "via": "sow"},
		# The share of its `grow_days` after which a sapling is a young tree (0: never),
		# the smallest of its species (Growth.place_young), felled for branches.
		"young": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"cover": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.3},
		"clumps": {"type": "float", "min": -1.0, "max": 1.0, "default": -1.0},
		# How wide its clumps are, in cells about (the scale of their noise): fields of it
		# want wide ones.
		"clump_size": {"type": "float", "min": 2.0, "max": 64.0, "default": 10.0},
		# Groups (Grass.in_group): a custom plant with `group_grid` above 0 grows only in
		# groups, at most one in each square this many cells across (its `cover` and
		# `near_water` unused then): a share `groves` of the squares holds a big group of
		# `grove_size` plants (the least and the most), a share `groups` a small one of
		# `group_size`, the plants `group_gap` cells apart at least (cacti: oases and twos, threes).
		"group_grid": {"type": "int", "min": 0, "max": 128, "default": 0},
		"groves": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"grove_size": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 40, "default": [5, 10]},
		"groups": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
		"group_size": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 40, "default": [2, 3]},
		"group_gap": {"type": "int", "min": 1, "max": 8, "default": 2},
		# Only in these biomes (none: anywhere its `grows` says).
		"biomes": {"type": "list", "of": "ref:biomes", "soft": true, "default": [], "rel": "lives_in"},
		# A custom plant that grows only on the ground of these materials, open or shaded,
		# whatever its `grows` says (morels and fireweed on a burn).
		"on": {"type": "list", "of": "ref:materials", "soft": true, "default": [], "rel": "lives_in"},
		# A custom plant that grows only on grass over a vein of one of these ores (materials), lying at most
		# `ore_depth` cells under its ground, on the share `cover` of such cells (Grass._over_ore): a sign
		# of the ore to dig for (copperwort, rustwort).
		"over_ore": {"type": "list", "of": "ref:materials", "soft": true, "default": [], "rel": "lives_in"},
		"ore_depth": {"type": "int", "min": 1, "max": 32, "default": 8},
	},
}
## The links a reference field names (`rel` in its spec), read from the record that has
## the field to the record it names: what the content graph and its reports are made of.
## The links of mechanics still to come (wearing, ammunition, power) are named before any
## field has them; a field brings its link with it otherwise.
const RELATIONS := {
	"drops": "gives the named items when acted on (`via`)",
	"becomes": "turns into the named record when acted on",
	"builds": "puts the named cell into the world",
	"grows_into": "planted, sown or grown up, turns into the named record",
	"mates_with": "has its young with the named kind",
	"bears": "brings the named kind into the world as its young",
	"repaired_with": "is mended with the named items",
	"feeds_on": "eats or seeks out the named records",
	"caught_in": "is caught in the named trap",
	"lives_in": "appears in the named biomes",
	"spawns": "grows the named records over its land",
	"brings": "brings the named creatures while it runs, the named things where it is laid",
	"produces": "makes the named item",
	"consumes": "uses the named items up",
	"stands_for": "is shot in place of the named item",
	"holds": "holds the named item alone",
	"requires": "needs the named items in the bag and does not use them up",
	"requires_station": "is made at the named station",
	"serves": "does the work of the named stations: their recipes are made at it too",
	"blows": "set down beside the named stations, makes their work faster and their fuel last longer",
	"starts_with": "a new world starts with the named items, in the bag or set down by the spawn",
	"equips": "is worn in the named place",
	"ammo_for": "is shot by the named item",
	"requires_power": "works only with power",
	"powered_by": "runs on the named source of power",
	"in_era": "opens the named era of progress (a label the content graph checks; it locks nothing in play)",
	"pictures": "shows the named item's icon (a picture alone, nothing in play)",
	"opened_by": "opens in the knowledge book when a character first meets one of the named phenomena",
	"earned_by": "is a card whose parts are got for what one does with the named records (nothing in play)",
}
## The actions a link comes about by (`via`): the rules of the hands
## (src/shared/game/hands/world_actions.gd, tools.gd) decide what each one takes.
const ACTIONS := ["dig", "mow", "fell", "gather", "dig_out", "burn", "melt", "place", "plant", "sow", "repair", "hunt", "fish", "shear", "milk", "trap", "tread", "eat", "open", "cast", "fly", "bury", "lay", "shed", "bring", "root", "leave", "hatch", "grow", "tap"]
## Fields every record may have besides its kind's: a text for the player, tags for
## reports and search (they decide nothing in the engine), which of the record's numbers
## are provisional, still to be balanced, and the ids it had before (`was`), so a save
## that names one finds it (see canon).
const COMMON := {
	"description": {"type": "string", "default": ""},
	"tags": {"type": "list", "of": "string", "default": []},
	"provisional": {"type": "list", "of": "string", "default": []},
	"was": {"type": "list", "of": "string", "default": []},
}
const MOD_SCHEMA := {
	"title": {"type": "string"},
	"version": {"type": "string"},
	"api": {"type": "int", "min": 1, "max": 1},
	"requires": {"type": "list", "of": "string", "default": []},
	"wants": {"type": "list", "of": "string", "default": []},
	# One's own mod, made by the content editor (OwnMods): its files are the editor's to write.
	"own": {"type": "bool", "default": false},
	# Files of the mod made or finished by hand, as paths inside its folder: the art generators
	# of tools/ leave them as they are (tools/hand_art.gd). The game does not read it.
	"hand": {"type": "list", "of": "string", "default": []},
}
const BUNDLE_SCHEMA := {
	"title": {"type": "string"},
	"requires": {"type": "list", "of": "string", "default": []},
	"wants": {"type": "list", "of": "string", "default": []},
	# Its creatures come into the worlds begun without it too, to the lands of their biomes (Mods.additive:
	# otherwise a bundle with creatures joins none); one with cells or things that grow never does.
	"joins": {"type": "bool", "default": false},
	# As a mod's: the bundle's files made or finished by hand (tools/hand_art.gd).
	"hand": {"type": "list", "of": "string", "default": []},
}
## kind -> id -> the place of its record in `_kinds[kind]`, so `find` is a lookup.
static var _at := {}
static var _schemas := {}
## unwritten by kind.
static var _unwritten := {}
## refs by kind.
static var _refs := {}


## The default of field `field` of records of `kind` (null for none).
static func default_of(kind: String, field: String) -> Variant:
	return schema(kind).get(field, {}).get("default")


## The fields of a record of `kind`: its kind's and the COMMON ones.
static func schema(kind: String) -> Dictionary:
	if not _schemas.has(kind):
		var all: Dictionary = SCHEMAS[kind].duplicate()
		all.merge(COMMON)
		_schemas[kind] = all
	return _schemas[kind]


## What a record of `kind` has in the fields it does not write (unwritten_in of its schema).
static func unwritten(kind: String) -> Array:
	if not _unwritten.has(kind):
		_unwritten[kind] = unwritten_in(schema(kind))
	return _unwritten[kind]


## What a record that writes none of the fields of `schema` has: [the defaults by field, the
## names of the fields without one, which it must write].
static func unwritten_in(schema: Dictionary) -> Array:
	var defaults := {}
	var must := []
	for key: String in schema:
		if schema[key].has("default"):
			defaults[key] = schema[key].default
		else:
			must.append(key)
	return [defaults, must]


## The reference fields of records of `kind`, those of their entries too: [key, spec]
## each, `key` the field's name or "field.sub" for field `sub` of the entries of `field`
## (see named), `spec` the reference's own (with its `rel`).
static func refs(kind: String) -> Array:
	# SCHEMAS is constant: worked out once a kind (every record of the start asks).
	if _refs.has(kind):
		return _refs[kind]
	var out := []
	for key: String in SCHEMAS[kind]:
		var spec: Dictionary = SCHEMAS[kind][key]
		if spec.type == "entries":
			for sub: String in spec.fields:
				if target(spec.fields[sub]) != "":
					out.append(["%s.%s" % [key, sub], spec.fields[sub]])
		elif target(spec) != "":
			out.append([key, spec])
	_refs[kind] = out
	return out


## The kind the reference field of `spec` names (`items` for a `ref:items`, a list or a
## mapping of them), "" when it is no reference.
static func target(spec: Dictionary) -> String:
	var type: String = spec.get("of", "") if spec.type in ["list", "amounts", "shares"] else spec.type
	return type.substr(4) if type.begins_with("ref:") else ""


## The ids record `r` names by its reference field `key` (see refs), "" left out.
static func named(r: Dictionary, key: String) -> Array:
	var values := []
	if "." in key:
		var sub := key.get_slice(".", 1)
		var entries: Variant = r.get(key.get_slice(".", 0))
		for e: Variant in (entries if entries is Array else []):
			if e is Dictionary:
				values.append(e.get(sub))
	else:
		var v: Variant = r.get(key)
		values = v.duplicate() if v is Array else (v.keys() if v is Dictionary else [v])
	return values.filter(func(id: Variant) -> bool: return id is String and id != "")


## `name` -> `mod:name`; an id that already has a namespace stays as it is.
static func qualify(id: String, mod: String) -> String:
	return id if ":" in id else "%s:%s" % [mod, id]


static func _valid_id(id: String) -> bool:
	var parts := id.split(":")
	if parts.size() != 2:
		return false
	for p in parts:
		if p == "" or not p.is_valid_ascii_identifier() or p != p.to_lower():
			return false
	return true
