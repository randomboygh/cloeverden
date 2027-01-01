extends RefCounted
## The fields of `materials` records (content_schema.gd).
const FIELDS := {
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
}
