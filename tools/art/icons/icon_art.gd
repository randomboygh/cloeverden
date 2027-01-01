extends RefCounted
## The pictures of the items and the small pictures of the interface, drawn one character
## per pixel: `tools/art/make_icons.gd` writes the items' into `content/<mod>/icons/<icon>.png`
## and the interface's into `assets/ui/<name>.png`, where the game reads them and where
## they can be painted over by hand. Not loaded by the game.
##
## The items' pictures (ART of the parts, PARTS) are drawn in the style of the reference
## sheets the user gave (2026-11-22): every thing in ramps of hue-shifted tones (RAMPS:
## shades cooler, lights warmer), lit from the upper left with a pixel or two of shine,
## and closed by an outline a pixel wide in the darkest tone of what it runs round,
## drawn by `drawn` round whatever is filled. The interface's small pictures (PICTURES,
## ItemIcons.UI) are drawn in PALETTE's letters, but for the bare hands and the empty slots
## of the character, drawn as the items are (in the wear part).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const NatureArt := preload("res://tools/art/icons/icon_nature_art.gd")
const MaterialArt := preload("res://tools/art/icons/icon_material_art.gd")
const ToolArt := preload("res://tools/art/icons/icon_tool_art.gd")
const WearArt := preload("res://tools/art/icons/icon_wear_art.gd")
const BuildArt := preload("res://tools/art/icons/icon_build_art.gd")
const YardArt := preload("res://tools/art/icons/icon_yard_art.gd")
const NorthArt := preload("res://tools/art/icons/icon_north_art.gd")
const WoolArt := preload("res://tools/art/icons/icon_wool_art.gd")
const MilkArt := preload("res://tools/art/icons/icon_milk_art.gd")
const FlockArt := preload("res://tools/art/icons/icon_flock_art.gd")
const PigArt := preload("res://tools/art/icons/icon_pig_art.gd")
const HorseArt := preload("res://tools/art/icons/icon_horse_art.gd")
const CartArt := preload("res://tools/art/icons/icon_cart_art.gd")
const JungleArt := preload("res://tools/art/icons/icon_jungle_art.gd")
const BoardArt := preload("res://tools/art/icons/icon_board_art.gd")
const WickerArt := preload("res://tools/art/icons/icon_wicker_art.gd")
const CarvedArt := preload("res://tools/art/icons/icon_carved_art.gd")
const PoleArt := preload("res://tools/art/icons/icon_pole_art.gd")
const MosaicArt := preload("res://tools/art/icons/icon_mosaic_art.gd")
const StatueArt := preload("res://tools/art/icons/icon_statue_art.gd")
const TankArt := preload("res://tools/art/icons/icon_tank_art.gd")
const GemArt := preload("res://tools/art/icons/icon_gem_art.gd")
const MeteorArt := preload("res://tools/art/icons/icon_meteor_art.gd")
const ShieldArt := preload("res://tools/art/icons/icon_shield_art.gd")
const DenArt := preload("res://tools/art/icons/icon_den_art.gd")
const DryArt := preload("res://tools/art/icons/icon_dry_art.gd")
const BogArt := preload("res://tools/art/icons/icon_bog_art.gd")
const WreckArt := preload("res://tools/art/icons/icon_wreck_art.gd")
const GrapeArt := preload("res://tools/art/icons/icon_grape_art.gd")
const HedgeArt := preload("res://tools/art/icons/icon_hedge_art.gd")
const TubArt := preload("res://tools/art/icons/icon_tub_art.gd")
const PieArt := preload("res://tools/art/icons/icon_pie_art.gd")
const LayerArt := preload("res://tools/art/icons/icon_layer_art.gd")
const HighArt := preload("res://tools/art/icons/icon_high_art.gd")
const TrophyArt := preload("res://tools/art/icons/icon_trophy_art.gd")
const CaveArt := preload("res://tools/art/icons/icon_cave_art.gd")

## The parts that hold the items' pictures: each has ART (name -> [the ramps it is drawn
## in, its rows]) and VARIANTS (name -> [a picture of ART, {ramp: the ramp it is drawn in
## instead}]: the same thing of another metal or colour). LayerArt has also LAYERS, pictures
## laid of several drawings (see laid).
const PARTS := [LayerArt, NatureArt, MaterialArt, ToolArt, WearArt, BuildArt, YardArt, NorthArt, WoolArt, MilkArt, HorseArt, CartArt, FlockArt, PigArt, JungleArt, WickerArt, MosaicArt, PoleArt, CarvedArt, BoardArt, TankArt, StatueArt, GemArt, MeteorArt, ShieldArt, DenArt, DryArt, BogArt, HighArt, CaveArt, TrophyArt, WreckArt, GrapeArt, TubArt, HedgeArt, PieArt]

## The letters of ART's rows: four for each ramp a picture names, in the order it names
## them, for the ramp's shade, body, light and shine; the first one's capital is the ramp's
## outline drawn by hand (inside a thing, or where the outline drawn round it would not
## do). `#` is an outline inside a thing in the darkest outline of the ramps beside it,
## `.` is empty (outlined where it touches something filled by a side) and `,` is empty
## and never outlined.
const GROUPS := ["abcd", "efgh", "ijkl", "mnop", "qrst", "uvwx"]

## The colours things are drawn in, five to a ramp from the dark: the outline, the shade,
## the body, the light and the shine. A ramp of a thing that can be dyed has the item's
## `cloth` colours (light, middle, dark) as its light, body and shade, which the dyes swap
## (ItemIcons.dyed); its pictures leave the shine out.
## The brightest ramps (a body at least 0.75 saturated, but fire's and glow's) are a fifth less saturated than
## first drawn, nearer the world's muted colours (the user's pick 2026-12-05).
const RAMPS := {
	"bark": ["#42221a", "#64392a", "#8a573a", "#ae7b50", "#d0a46e"],
	"endgrain": ["#6e3c20", "#b47a44", "#d8a462", "#f0ca88", "#fff0c0"],
	"carved": ["#2e1a10", "#59361f", "#804f2e", "#9c6238", "#b87c4c"],
	"carving": ["#7a5434", "#cc995e", "#edc280", "#f6d8a0", "#fff0c8"],
	"wood": ["#4a2014", "#7c3e24", "#a8643a", "#d0924f", "#f2c47c"],
	"stone": ["#34323e", "#5a5868", "#86848f", "#b4b2b6", "#e2e0da"],
	"flint": ["#23283a", "#384058", "#56627e", "#8290ae", "#cfdcf0"],
	"snow": ["#3c4a72", "#8ea0c8", "#c8d4ea", "#eef3fb", "#ffffff"],
	"chalk": ["#5a5a62", "#a4a4ac", "#cacaca", "#ecece6", "#ffffff"],
	"rock": ["#2e2a30", "#4c4650", "#6e6872", "#948e94", "#bcb6b8"],
	"copper": ["#5a281f", "#924838", "#c8734e", "#eca36c", "#fdd9a4"],
	"iron": ["#262c40", "#464f68", "#6e7a94", "#a0acc2", "#dde6f0"],
	"meteoric": ["#1d1b28", "#3a3e50", "#5e6779", "#8a96a8", "#cdd8e2"],
	"etched": ["#232a3a", "#56647a", "#8d9db0", "#bccad6", "#f0f7fa"],
	"olivine": ["#3a4510", "#77842a", "#aeb63c", "#dcd65c", "#fdf7b2"],
	"cord": ["#4e3412", "#7e5a26", "#a8843c", "#ceaa5a", "#ecd690"],
	"leather": ["#4a2414", "#6e3c20", "#965a30", "#bc7e48", "#e0ac76"],
	"red": ["#5a1424", "#9a2232", "#d0383e", "#f06c54", "#ffc8a8"],
	"mosaic_white": ["#565251", "#9e9583", "#cdc5b2", "#d6cfc0", "#e6e2d8"],
	"mosaic_grey": ["#43444f", "#74767e", "#92959a", "#b4b6b8", "#d1d2d4"],
	"mosaic_black": ["#1c1c24", "#3b3b44", "#55565e", "#74757f", "#9a9ba6"],
	"mosaic_red": ["#44292a", "#773b2d", "#984c38", "#b97966", "#d4aea2"],
	"mosaic_yellow": ["#513f2b", "#936b2f", "#ba8c3d", "#d5b06e", "#e6cfa6"],
	"mosaic_teal": ["#25434e", "#32747c", "#429696", "#76b9b6", "#acd4d2"],
	"mosaic_green": ["#374544", "#597865", "#769a80", "#a3bea9", "#c7d8ca"],
	"mosaic_violet": ["#413456", "#70538c", "#9270b0", "#b89dcf", "#d4c3e2"],
	"sage": ["#1c3a30", "#3c6650", "#5c856b", "#7fae8f", "#b4d8bc"],
	"leaf": ["#1c3a14", "#305a22", "#4e8a30", "#7cb440", "#bce070"],
	"meat": ["#5a222c", "#8e3440", "#c04d56", "#e07a82", "#ffc0c0"],
	"bone": ["#5a4a34", "#a8926e", "#d2bc96", "#f0e2c2", "#fffcf2"],
	"linen": ["#4e4636", "#9a8e74", "#c8bca0", "#e8e0cc", "#fffaf0"],
	"fire": ["#6a160a", "#c0340e", "#f27418", "#fdb634", "#fff6b4"],
	"perch": ["#2c3c18", "#56702a", "#86a23a", "#bcd256", "#f0f4a8"],
	"fin": ["#6a3222", "#b05a36", "#e4874e", "#fab56f", "#ffe3b6"],
	"raspberry": ["#5a1030", "#9c1e48", "#d23a5e", "#f26c80", "#ffc4cc"],
	"planks": ["#5a3418", "#9a6436", "#c48c50", "#e2b470", "#f6dca0"],
	"bronze": ["#4a2a0c", "#7d4c19", "#b47d2e", "#dbab4c", "#f6dc94"],
	"tin": ["#2e3036", "#5b5e68", "#8d9098", "#bcbfc4", "#ebedec"],
	"steel": ["#1e2e4c", "#3a5a80", "#6090b8", "#98c6e4", "#e0f6ff"],
	"silver": ["#30344a", "#6a6e88", "#a3a9bf", "#d3d8e6", "#ffffff"],
	"gold": ["#6e391c", "#b07035", "#e4ae4a", "#fad86c", "#fff6bd"],
	"platinum": ["#2a3a44", "#587280", "#90aab4", "#c6dcdc", "#f2fdf8"],
	"fibre": ["#2e3a10", "#5a6a22", "#8a9838", "#b8c45a", "#e4ec9a"],
	"straw": ["#5a3e14", "#8c6a28", "#b8923c", "#dcbc5c", "#f6e49a"],
	"dung": ["#2a1c10", "#4c3620", "#6f5230", "#957446", "#bd9c68"],
	"nut": ["#4a2a10", "#8a5420", "#c08038", "#e0a858", "#f8d898"],
	"pigskin": ["#7a4a48", "#a8706a", "#d09a90", "#ecbcae", "#fadccf"],
	"truffle": ["#1c1518", "#30252a", "#4a3a3e", "#6b5754", "#947c72"],
	"roast": ["#3a1d12", "#6e3c26", "#a0633d", "#cc8f5c", "#f0c390"],
	"black": ["#1a1020", "#2e1c38", "#4a2c58", "#725088", "#b8a0d0"],
	"blue": ["#141c40", "#263a78", "#3c5aac", "#6a8ad8", "#c0d4ff"],
	"orange": ["#5a2818", "#a4512e", "#e08243", "#f8b265", "#ffe3ad"],
	"yellow": ["#5a451c", "#a88838", "#e0c353", "#f8e57e", "#fffdcd"],
	"coconut": ["#2c1a10", "#4e3020", "#765034", "#9c7450", "#c8a47c"],
	"pink": ["#5a1440", "#a02866", "#d84a8c", "#f47cb0", "#ffc8e0"],
	"purple": ["#3a1448", "#6a2880", "#9a48b0", "#c47cd8", "#ecc4f8"],
	"white": ["#4a4a58", "#a4a4b4", "#d0d0d8", "#f0f0f0", "#ffffff"],
	"crystal": ["#3e3a56", "#7a7698", "#b0acc8", "#dcdaea", "#ffffff"],
	# A glacier's ice, soapstone, a ripe cloudberry (tools/art/icons/icon_north_art.gd).
	"ice": ["#1c3a62", "#4484ba", "#84c4e6", "#c4ebf9", "#ffffff"],
	"soapstone": ["#2a3632", "#5a7066", "#8ba695", "#b8ceb8", "#e4eedd"],
	"cloudberry": ["#6a2c0e", "#c0641c", "#ee9c38", "#ffc868", "#fff2c0"],
	# A cocoa pod, chocolate, smoked rubber, polished mahogany (tools/art/icons/icon_jungle_art.gd).
	"cocoapod": ["#5a2210", "#a84a18", "#dc7c26", "#f6b04a", "#ffe09a"],
	"chocolate": ["#24100a", "#40200f", "#603520", "#85502f", "#b07e54"],
	"rubber": ["#1c1610", "#382a1c", "#584430", "#7e6648", "#b09a78"],
	"rubberboot": ["#101814", "#22302a", "#384a40", "#5a7062", "#9ab4a2"],
	"mahogany": ["#2c0e0a", "#5c2216", "#8c3c28", "#ba6242", "#e49c74"],
	"pea": ["#1c3c10", "#3a6a1c", "#5c9a2c", "#8cc848", "#c8f088"],
	# The grape vine, its leaves, the three grapes, raisins, the juice's jug and the wines (tools/art/icons/icon_grape_art.gd).
	"vine": ["#3a2416", "#6b4428", "#9a6a3c", "#cda060", "#e8d4b7"],
	# The living hedges' leaves and roses (tools/art/icons/icon_hedge_art.gd).
	"hedgeleaf": ["#16301f", "#2b4c33", "#46703f", "#74985a", "#a8c486"],
	"hedgerose": ["#8a3850", "#d06c88", "#f0a0b4", "#fbd0d8", "#fff0f0"],
	"vineleaf": ["#1f3d1c", "#3a7030", "#5c9c3c", "#9ccc5a", "#d2e8b4"],
	"grape": ["#241436", "#4a2f7a", "#7350a8", "#b69ae0", "#ded1f1"],
	"white_grape": ["#4a5a18", "#8a9a38", "#bccc58", "#f0f49a", "#f8fad1"],
	"pink_grape": ["#5a1830", "#a83a58", "#dc6474", "#fcb4ac", "#fdddd9"],
	"juicejug": ["#4a1c14", "#944428", "#c06a40", "#e8a070", "#f4d4be"],
	"winewood": ["#4a2c14", "#8a5a30", "#c08a4c", "#ecc684", "#f6e5c7"],
	"raisin": ["#28101c", "#5a2430", "#8a3c40", "#c07060", "#e2beb7"],
	"wine": ["#30081c", "#6c1434", "#a02848", "#dc6878", "#efbbc2"],
	"white_wine": ["#4e3a0c", "#8e7424", "#c4a83c", "#e8d470", "#f8f0b8"],
	"old_wine": ["#1e0612", "#420c22", "#6c1a30", "#98384a", "#c87c84"],
	"old_white_wine": ["#3c2408", "#74480f", "#a87420", "#d0a040", "#ecd088"],
	# A cabbage head's pale whitish green (plants/cabbage).
	"cabbage": ["#2a4420", "#6e9a58", "#a4c886", "#d0e8b4", "#f2fae4"],
	"wheat": ["#5a3c0c", "#9a7020", "#d0a438", "#ecd064", "#fff4b0"],
	"bread": ["#4a2410", "#8a4c1c", "#c47e34", "#e4ac58", "#f8dc98"],
	"mushroom": ["#3a180c", "#6e3218", "#a0582c", "#c8844a", "#ecbc84"],
	"glow": ["#0c3438", "#18706c", "#2cb4a4", "#6ae8cc", "#d4fff4"],
	"firefly": ["#26340c", "#5a7a14", "#98c42a", "#d0f058", "#f8ffc4"],
	"moss": ["#1a3010", "#2e5218", "#4a7a24", "#74a838", "#b0d868"],
	"woad": ["#14302c", "#2a5a50", "#44867a", "#6eb4a4", "#b4e4d8"],
	"madder": ["#4a1014", "#8a2024", "#bc3a36", "#e06650", "#f8a888"],
	"clay": ["#4a1c10", "#7c3422", "#b0583a", "#d6825a", "#f0b088"],
	"tea": ["#4a2515", "#8a4c28", "#c07640", "#e0a060", "#f8d298"],
	"ash": ["#34343c", "#5c5c66", "#8a8a92", "#b4b4b8", "#dcdcdc"],
	"juniper": ["#122a22", "#1e4636", "#2e6a4e", "#4a9468", "#8cc49c"],
	"fish": ["#1e2c3a", "#4a6278", "#7c98ac", "#b4ccd8", "#eaf6fc"],
	# The skin of a fish that has never seen the light (animals/cave_fish).
	"blush": ["#4c343c", "#a07c80", "#ceb0ae", "#ead4ce", "#fff4ee"],
	# A live crayfish's dark olive brown, and the bright red it turns when boiled.
	"crayfish": ["#1c1a12", "#3a3a24", "#5c5a36", "#86804e", "#b4aa78"],
	"crayred": ["#4a1010", "#8c2418", "#c4442a", "#e87444", "#ffbc8c"],
	"finred": ["#5a1418", "#9c2828", "#d04838", "#f07858", "#ffc0a0"],
	"pike": ["#1c2c14", "#3c5626", "#62823a", "#94b25a", "#d0e49a"],
	"salmon": ["#3c2030", "#7c5068", "#b88898", "#e0b8c0", "#fff0f0"],
	"cod": ["#2c2818", "#5c5434", "#8c8058", "#bcb084", "#ece4c0"],
	"parrot": ["#153238", "#2a7063", "#42a895", "#79dcbf", "#d3fff3"],
	"catfish": ["#1a1614", "#3a322c", "#5c5048", "#847466", "#b0a08c"],
	"burbot": ["#1e170c", "#463a24", "#7c6a44", "#a89464", "#d8c898"],
	"tench": ["#1c200c", "#3e4a1e", "#6e7434", "#a4a050", "#e0d88c"],
	# The salmon of the run in their spawning dress (animals/fish), the sockeye, the Atlantic and the pink one: the male's
	# coat and head, the roe one's with the roe shining through her belly, each head's outline its eye and its shine the
	# pale jaw; the spots of the two spotted ones (the Atlantic male's, the female's, the pink's); and the red roe, a
	# bead's shine to each.
	"sockeye": ["#3a1012", "#a3241f", "#cf3a30", "#e0685a", "#f4a08c"],
	"sockeyehead": ["#101010", "#4c6430", "#7a9a4c", "#a8b878", "#d2d8a8"],
	"sockeyeroe": ["#38161a", "#96392f", "#c25a48", "#dd9480", "#f0a070"],
	"sockeyeroehead": ["#101010", "#5a6a3c", "#8a9a62", "#b0b888", "#d2d8a8"],
	"atlantic": ["#2c1810", "#7a5230", "#b56c38", "#dd9c58", "#f0c890"],
	"atlantichead": ["#101010", "#6a5028", "#8a6a38", "#b89458", "#e0c284"],
	"atlanticroe": ["#26201a", "#6e6250", "#a08c70", "#d8c8a4", "#f0a070"],
	"atlanticroehead": ["#101010", "#6a5c40", "#8c7a58", "#b0a07c", "#d8cba8"],
	"pinksalmon": ["#23281e", "#6d7660", "#b98a92", "#dcb0b4", "#e8e2d2"],
	"pinkhead": ["#101010", "#566042", "#76825e", "#a0ac84", "#dcdcc6"],
	"pinkroe": ["#23281e", "#707c66", "#a9b0a0", "#ecead8", "#f0a070"],
	"pinkroehead": ["#101010", "#5c664a", "#7f8a68", "#a8b090", "#dcdcc6"],
	"salmonspots": ["#2c1810", "#4a1c16", "#3c3228", "#454c3c", "#5a6250"],
	"roe": ["#5e1410", "#a82a18", "#d9481f", "#f2743a", "#ffd9b0"],
	"fur": ["#2a2018", "#584838", "#80705c", "#a89880", "#d4c6ac"],
	# A bear's fur (animals/bear, tools/bear_cloak).
	"bearfur": ["#1f1510", "#4a2f1e", "#6a4529", "#8a5f38", "#b58a58"],
	"hide": ["#3a2014", "#7a4c2c", "#a8744a", "#cc9e6c", "#ecd0a0"],
	"wool": ["#3e3628", "#857a64", "#b5aa92", "#d9cfba", "#f4eee0"],
	# What is knitted of it: greyer and a shade deeper, as on the figure the sun would melt the wool's own tones into the skin.
	"shawldown": ["#2e2a32", "#585260", "#8a838c", "#aba4ab", "#d0cad0"],
	"shawlcloth": ["#26222a", "#4c4754", "#6c6570", "#8a838c", "#b4adb4"],
	"knit": ["#38322a", "#6f665c", "#a0968a", "#d0c8ba", "#f0eae0"],
	# The cloth of the down jacket, and a wild goose's back (animals/flocks).
	"downcloth": ["#1f3440", "#2f5566", "#437488", "#5f97aa", "#86b9c8"],
	"goosecoat": ["#2a221c", "#55483c", "#7d6c5a", "#a39079", "#cbbca4"],
	# River sand washed in a gold pan (tools/gold_pan): wet, grey-ochre.
	"riversand": ["#3a3224", "#6a5c44", "#93836a", "#b8a988", "#dcd0b0"],
	"soil": ["#2e1c12", "#4a3020", "#6a4a30", "#8c6a46", "#b08e64"],
	"rot": ["#1a140c", "#2e2418", "#4a3c26", "#6a5a3a", "#8a7c56"],
	"amber": ["#4a2714", "#8c5129", "#c8823b", "#f0b656", "#ffe6a1"],
	"driftwood": ["#3a3430", "#6a625a", "#9a9088", "#c4bab0", "#ece6dc"],
	"kelp": ["#1e2410", "#3c4418", "#5e6a26", "#8a9638", "#bcc66a"],
	"kelpdry": ["#18160c", "#2e2c16", "#46441e", "#666230", "#8e8a50"],
	"rawclay": ["#3e3a30", "#6e6858", "#9a9280", "#c2baa6", "#e6e0cc"],
	"coal": ["#120e12", "#24202a", "#3a3442", "#5a5464", "#9a94a4"],
	# The volcano's own finds (resources/volcanic): obsidian's black glass with a cold gleam, sulfur's lemon
	# crystals, pumice's pale froth, the dark ash that feeds a bed, and a flame of burning sulfur, blue.
	"obsidian": ["#07060e", "#191726", "#2f2b45", "#6a64a0", "#eceaff"],
	"sulfur": ["#5a4a0a", "#a88c16", "#e0c62c", "#f6e862", "#fffdc8"],
	"pumice": ["#54483e", "#94877a", "#c0b4a4", "#ded4c4", "#f8f2e6"],
	"volash": ["#1d1a20", "#3a363c", "#575258", "#7c767a", "#aaa4a2"],
	"blueflame": ["#101a5c", "#2a4cd0", "#4c90f6", "#9cdcff", "#f6feff"],
	"glass": ["#0c3438", "#1c6a68", "#3aa49a", "#7cd8c8", "#e0fff8"],
	"fossil": ["#3a3024", "#6a5c48", "#968670", "#bcae94", "#e4dac0"],
	"shell": ["#5a3a34", "#a8786a", "#d8a898", "#f0d0c0", "#fff4ec"],
	# Shellfish in the sand (animals/shellfish): a sea clam's pale shell, a pearl mussel's dark
	# one, and a pearl's soft white with a pink glimmer.
	"clam": ["#4e3e2e", "#9a8466", "#c8b48e", "#e6d8b4", "#fff6dc"],
	"mussel": ["#16121a", "#2e2a2e", "#4a4440", "#6e6656", "#a89c80"],
	"pearl": ["#5a5060", "#b0a4b4", "#dcd4dc", "#f6f0f2", "#ffffff"],
	# A piece of coral from a far island's reef (materials/coral): a warm pinkish red.
	# The gems, the shades of their druses (voxel_gem_art.gd).
	"amethyst": ["#352a5e", "#7b4fad", "#b569d8", "#ffb3d5", "#ffe8e0"],
	"emerald": ["#12373a", "#296b7e", "#3da17f", "#65d79f", "#e7ffed"],
	"topaz": ["#5e2a50", "#aa6a54", "#d5a753", "#eccb6a", "#ffffc2"],
	"ruby": ["#4a1444", "#ac2787", "#e04faf", "#ff91b4", "#ffe8f8"],
	"turquoise": ["#3c3468", "#4588b8", "#3eb8c0", "#7de8de", "#fffffc"],
	# The beasts' trophies (animals/trophies): an antler, dry and brown, and a dark horn, lit enough for the dark cells of the bag.
	"antler": ["#3a2418", "#7a5638", "#a87e54", "#d0a878", "#f2dcb4"],
	"horn": ["#3a3036", "#5e5054", "#867472", "#b29e94", "#e2d4c2"],
	"coral": ["#4a1622", "#a8384e", "#e06478", "#f49aa4", "#ffe0e4"],
	"ochre": ["#4a3018", "#8a5f2f", "#c08d46", "#e0b360", "#f8db93"],
	"tarcloth": ["#16100a", "#342a1a", "#4e4028", "#6e5c3c", "#9a8660"],
	"tar": ["#0c0806", "#1e1410", "#32241c", "#4e3a2c", "#a08870"],
	# A dye's own ramp is made of its shades (dye_picture); this one is the red's, for
	# a look at the bowl alone.
	"dye": ["#381818", "#703030", "#a04640", "#c86255", "#e4b1aa"],
	"water": ["#102040", "#1e4878", "#3a78b0", "#6aa8d8", "#c0e4f8"],
	# The clothes that can be dyed, each in its item's `cloth` (light, middle, dark).
	"kilt": ["#2e2416", "#5a4a2e", "#8c6a48", "#b8946c", "#e0c49c"],
	"sunstraw": ["#4a3a18", "#b0903e", "#d8bc70", "#f0dc90", "#fff4c0"],
	"ribbon": ["#3a1210", "#6e2a20", "#a04034", "#c86050", "#e89a88"],
	"hatstraw": ["#4a3a18", "#94783e", "#c4ac72", "#e0c878", "#f8eab0"],
	"grasscape": ["#24361a", "#557a38", "#78a048", "#8fb558", "#c8e090"],
	"bast": ["#382c14", "#6e5a2c", "#94783e", "#c4ac72", "#ecdca4"],
	"tan": ["#4a2410", "#8a4e28", "#c0703a", "#e09a5a", "#f8cc94"],
	"hidebrown": ["#2e1a0e", "#5e3c20", "#8a5a30", "#b07a48", "#dcac78"],
	"suede": ["#38261a", "#70502e", "#8c6a48", "#b8946c", "#e0c49c"],
	"boot": ["#2a180c", "#5e3c20", "#6a4424", "#8a5a30", "#b88452"],
	"beads": ["#4a4034", "#a89880", "#d8c9a8", "#f4ece0", "#ffffff"],
	"skypaper": ["#7a3a1c", "#c8682e", "#f0933c", "#ffbf58", "#ffe9a0"],
	"kitecloth": ["#5a1424", "#9a2232", "#c8402e", "#e86a50", "#ffc8a8"],
	"braid": ["#341a0c", "#6e3a20", "#8c6a48", "#b8946c", "#e0c49c"],
	# Bare hands (hand, hand_left), in the old picture's beige.
	"palm": ["#4a3a2a", "#a8946e", "#d8c9a8", "#efe4c8", "#fffaf0"],
	# The faint pictures of the character's empty slots (slot_<place>), shown at 0.6.
	"ghost": ["#2e3236", "#5e646a", "#848a90", "#a9b0b4", "#d0d4d6"],
	"ghostdark": ["#23262a", "#464b50", "#5e646a", "#7a8086", "#9ea4a8"],
	# Lighter copies of dark ramps: their own sink into the dark cells of the bag (the user's pick 2026-12-27).
	"tarlit": ["#4a3a32", "#3c2a20", "#553c2e", "#7d5f4a", "#ecd8c0"],
	"coalit": ["#383444", "#413c4c", "#5c566a", "#837c92", "#d2ccdc"],
	"berry": ["#3a2454", "#573478", "#7a4c9c", "#a078c4", "#dcc4f4"],
	"obsidianlit": ["#252047", "#403c5f", "#564f7b", "#827bc0", "#edebff"],
	"mussellit": ["#483b54", "#675e67", "#7f756f", "#9b907b", "#c5b899"],
	"compost": ["#67412b", "#7f543a", "#986c49", "#b1885d", "#cba578"],
	"rotlit": ["#544129", "#675238", "#7f6844", "#988257", "#b09f71"],
	"bootlit": ["#46301e", "#5e3c20", "#6a4424", "#8a5a30", "#c89a64"],
	"rubberlit": ["#354d41", "#496559", "#5f7c6c", "#7d9a88", "#b0ccb9"],
	"tarclothlit": ["#3f2f1e", "#5c4c31", "#74603e", "#8f7951", "#b39d73"],
}

## The letters of the interface's pictures (PICTURES).
const PALETTE := {
	"B": Color("#6b4a2f"), "t": Color("#9a7448"), "l": Color("#557a38"), "L": Color("#78a048"),
	"r": Color("#b8243a"), "U": Color("#6d7ad0"), "w": UiStyle.INK,
	"h": UiStyle.DANGER, "a": UiStyle.ACCENT, "g": UiStyle.GOOD, "m": UiStyle.MUTED,
	"j": Color("#54595f"), "z": Color("#9aaabb"), "Z": Color("#e0e8f0"),
	"s": Color("#a6c26a"), "S": Color("#4e6e30"), "y": Color("#f6d27a"),
}

const PICTURES := {
	"sack": [
		"............",
		"....t..t....",
		".....tt.....",
		".....rr.....",
		"....tttt....",
		"...tttttt...",
		"..tttttttt..",
		"..tttttttt..",
		"..ttttttBt..",
		"..tttttBBt..",
		"...BBBBBB...",
		"............",
	],
}

## The small pictures of the states and of the facts of a thing, in the letters of UiStyle.PALETTE and the look of the
## interface's icons (ui_icons_later.gd).
const STATES := {
	"heart": [
		"............",
		"..nnh..nnh..",
		".nnnnnnnnnh.",
		"nnwwnnnnnnnh",
		"nnwnnnnnnnnh",
		"hnnnnnnnnnnh",
		".hnnnnnnnnh.",
		"..hnnnnnnh..",
		"...hnnnnh...",
		"....hnnh....",
		".....hh.....",
		"............",
	],
	## The big heart before the health bar (VitalsPanel), with a shine.
	"heart_big": [
		"............",
		"..nnh..nnh..",
		".nnnnnnnnnh.",
		"nnwwnnnnnnnh",
		"nnwnnnnnnnnh",
		"hnnnnnnnnnnh",
		".hnnnnnnnnh.",
		"..hnnnnnnh..",
		"...hnnnnh...",
		"....hnnh....",
		".....hh.....",
		"............",
	],
	"heart_gold": [
		"............",
		"..aao..aao..",
		".aaaaaaaaao.",
		"aawwaaaaaaao",
		"aawaaaaaaaao",
		"oaaaaaaaaaao",
		".oaaaaaaaao.",
		"..oaaaaaao..",
		"...oaaaao...",
		"....oaao....",
		".....oo.....",
		"............",
	],
	"food": [
		".....e.eq...",
		".....eeq....",
		"..aaaeaao...",
		".aaaaaaaaao.",
		"aayyaaaaaaao",
		"aayaaaaaaaao",
		"aaaaaaaaaaao",
		"aaaaaaaaaaao",
		"oaaaaaaaaaao",
		".oaaaaaaaao.",
		"..oaaaaaao..",
		"...oooooo...",
	],
	"bolt": [
		"......eeq...",
		".....eeq....",
		"....eeq.....",
		"...eeq......",
		"..eeeeeeq...",
		"..qqqeeq....",
		".....eeq....",
		"....eeq.....",
		"...eeq......",
		"...eq.......",
		"..eq........",
		"..q.........",
	],
	"thermo": [
		"....wwwm....",
		"...ww..wm...",
		"...w....w...",
		"...w....w...",
		"...w.nn.w...",
		"...w.nn.w...",
		"...w.nn.w...",
		"..ww.nn.wm..",
		"..w.nnnn.w..",
		"..w.nnnn.w..",
		"..mw.nn.wm..",
		"...mwmmwm...",
	],
	"drop": [
		".....b......",
		".....bc.....",
		"....bbbc....",
		"....bbbc....",
		"...bbbbbc...",
		"..bbbbbbbc..",
		"..bbbbbbbc..",
		"..bbbbbwbc..",
		"..bbbbbwbc..",
		"..cbbbwwbc..",
		"...cbbbbc...",
		"....cccc....",
	],
	"water": [
		"wwwwwwwwm...",
		"wbbbbbbbm...",
		"wbbbbbbbwwwm",
		"wbbbbbbbw..w",
		"wbbbbbbbw..w",
		"wbbbbbbbw..w",
		"wbbbbbbbwwwm",
		"wbbbbbbbm...",
		"wbbbbbbbm...",
		"wwwwwwwwm...",
		"mmmmmmmmm...",
		"............",
	],
	"sleep": [
		"....wwwwm...",
		"...wwm......",
		"..wwm.......",
		".wwm........",
		".wwm........",
		".wwm........",
		".wwm........",
		".mwwm.......",
		"..mwwm...wm.",
		"...mwwwwwm..",
		"....mmmmm...",
		"............",
	],
	## Ill (an illness, Vitals.sick): a queasy green face, eyes squeezed, mouth wavy.
	"sick": [
		"...eeeeeq...",
		"..eeeeeeeq..",
		".eeeeeeeeeq.",
		"eekkeeeekkeq",
		"eeeekeekeeeq",
		"eeeeeeeeeeeq",
		"eeeeeeeeeeeq",
		"eeeekkkkeeeq",
		"qeekeeeekeeq",
		".qeeeeeeeeq.",
		"..qeeeeeeq..",
		"...qqqqqq...",
	],
	## A cold (the illness `cold`): a pale face, eyes squeezed shut, a drop at the nose.
	"sneezy": [
		"...bbbbbc...",
		"..bbbbbbbc..",
		".bbbbbbbbbc.",
		"bbkkbbbbkkbc",
		"bbbbkbbkbbbc",
		"bbbbbbbbbbbc",
		"bbbbbnnbbbbc",
		"bbbbbnnbbbbc",
		"cbbbbbbbbbbc",
		".cbbkkkkbbc.",
		"..cbbbbbbc..",
		"...cccccc...",
	],
	## Sitting by a fire (Vitals.fireside): a flame over two logs.
	"fireside": [
		".....n......",
		".....nh.....",
		"...n.nnh....",
		"...nnnnh....",
		"..nnnaanh...",
		"..nnaaanh...",
		"..hnayanh...",
		"...hayyh....",
		"....ayy.....",
		".rrrrrrrrrs.",
		"rrrssssssrrs",
		".ss......ss.",
	],
	## A rested morning (Vitals.rested): the sun rising over the land.
	"rested": [
		".....yy.....",
		".a...yy...a.",
		"..a......a..",
		"....aaao....",
		"...ayyaao...",
		"..ayyaaaao..",
		"a.ayaaaaao.a",
		"o.oooooooo.o",
		"............",
		"eeeeeeeeeeeq",
		"qqqqqqqqqqqq",
		"............",
	],
	## A hearty table (Vitals.table): a steaming bowl of soup.
	"hearty": [
		"...w..w.....",
		"..w..w..w...",
		"..m..m..m...",
		"...w..w.....",
		"............",
		"rrrrrrrrrrrs",
		"rayaayaayaas",
		"srrrrrrrrrrs",
		".srrrrrrrrs.",
		"..srrrrrrs..",
		"...ssssss...",
		"............",
	],
	## Taking a chill, wet in the cold (Vitals.damp, towards a cold): a drop and a snowflake.
	"chilled": [
		"........b.b.",
		"...b.....b..",
		"...bc...b.b.",
		"..bbc.......",
		"..bbbc......",
		".bbbbbc.....",
		".bbbbbbc....",
		"bbbbbwbc....",
		"bbbbbwbc....",
		"cbbbwwbc....",
		".cbbbbc.....",
		"..cccc......",
	],
	"weight": [
		"....wwwm....",
		"...ww..wm...",
		"...mw..wm...",
		"....wwwm....",
		"..wwwwwwwm..",
		".wwwwwwwwwm.",
		".wwwwwwwwwm.",
		"wwwwwwwwwwwm",
		"wwwwwwwwwwwm",
		"wwwwwwwwwwwm",
		"mmmmmmmmmmmm",
		"............",
	],
}


## A dye's picture: a bowl of it (dye_bowl of NatureArt), its shades (light, middle,
## dark) as the light, body and shade of the dye's ramp, the outline darker and the
## shine lighter than they.
static func dye_picture(shades: Array) -> Image:
	var light := Color(shades[0])
	var dark := Color(shades[2])
	var dye := [dark.darkened(0.5), dark, Color(shades[1]), light, light.lightened(0.5)]
	var bowl: Array = NatureArt.ART["dye_bowl"]
	return drawn(bowl[1], [RAMPS[bowl[0][0]], dye])


## The picture `name` as an image (see PARTS, then PICTURES and STATES), null for a name not drawn here.
static func picture(name: String) -> Image:
	var styled := _styled(name)
	if styled != null:
		return styled
	var rows: Array = PICTURES.get(name, STATES.get(name, []))
	var palette: Dictionary = PALETTE if PICTURES.has(name) else UiStyle.PALETTE
	if rows.is_empty():
		return null
	var img := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if palette.has(row[x]):
				img.set_pixel(x, y, palette[row[x]])
	return img


## The picture `name` of the parts (PARTS), null for one they do not draw.
static func _styled(name: String) -> Image:
	if LayerArt.LAYERS.has(name):
		var layers := []
		for l: Array in LayerArt.LAYERS[name]:
			layers.append([LayerArt.GRIDS[l[0]], l[1].map(func(r: String) -> Array: return RAMPS[r]), l[2], l[3], l[4]])
		return laid(layers, 12, 12)
	var key := name
	var swap := {}
	for part in PARTS:
		if part.VARIANTS.has(name):
			key = part.VARIANTS[name][0]
			swap = part.VARIANTS[name][1]
	for part in PARTS:
		if part.ART.has(key):
			var rows: Array = part.ART[key][1]
			if rows.size() != 12 or (rows[0] as String).length() != 12:
				push_error("%s: the picture is not 12 by 12" % key)
			var ramps := []
			for r: String in part.ART[key][0]:
				ramps.append(RAMPS[swap.get(r, r)])
			return drawn(part.ART[key][1], ramps)
	return null


## Rows `rows` (see GROUPS) drawn in `ramps` (lists of RAMPS), with an outline round what
## is filled: an empty pixel beside a filled one (by a side) takes the darkest outline of
## the ramps it touches.
static func drawn(rows: Array, ramps: Array) -> Image:
	return laid([[rows, ramps, 0, 0, false]], (rows[0] as String).length(), rows.size())


## Drawings laid over each other in a picture `w` by `h`, from the back: each [its rows, its ramps, its column, its row,
## whether what it lies on is drawn in its outline beside it], with one outline round them all (see drawn).
static func laid(layers: Array, w: int, h: int) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# The outline of each filled pixel's ramp, clear where none is.
	var edges := PackedColorArray()
	edges.resize(w * h)
	edges.fill(Color(0, 0, 0, 0))
	# Where an outline is drawn: `.` and `#` of the front drawings.
	var asked := PackedStringArray()
	asked.resize(w * h)
	asked.fill(".")
	for layer: Array in layers:
		var rows: Array = layer[0]
		var ramps: Array = layer[1]
		var filled := {}
		for y in rows.size():
			var row: String = rows[y]
			for x in row.length():
				var ch := row[x]
				var at := Vector2i(x + layer[2], y + layer[3])
				if at.x < 0 or at.y < 0 or at.x >= w or at.y >= h or ch == ".":
					continue
				var i := at.y * w + at.x
				if ch == "," or ch == "#":
					if edges[i].a == 0.0:
						asked[i] = ch
					continue
				var known := false
				for g in GROUPS.size():
					var tone: int = (GROUPS[g] as String).find(ch)
					if tone >= 0:
						img.set_pixelv(at, Color(ramps[g][tone + 1]))
						filled[at] = Color(ramps[g][0])
						known = true
						break
					if ch == (GROUPS[g] as String)[0].to_upper():
						img.set_pixelv(at, Color(ramps[g][0]))
						edges[i] = Color(0, 0, 0, 0)
						asked[i] = ","
						known = true
						break
				if not known:
					push_error("a letter of no ramp: %s" % ch)
		if layer[4]:
			for at: Vector2i in filled:
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var by := at + d
					if by.x < 0 or by.y < 0 or by.x >= w or by.y >= h or filled.has(by) or img.get_pixelv(by).a == 0.0:
						continue
					img.set_pixelv(by, filled[at])
					edges[by.y * w + by.x] = Color(0, 0, 0, 0)
					asked[by.y * w + by.x] = ","
		for at: Vector2i in filled:
			edges[at.y * w + at.x] = filled[at]
	for y in h:
		for x in w:
			var i := y * w + x
			if asked[i] == "," or edges[i].a > 0.0:
				continue
			var edge := _edge(edges, x, y, w, h, false)
			if edge.a == 0.0 and asked[i] == "#":
				edge = _edge(edges, x, y, w, h, true)
			if edge.a > 0.0:
				img.set_pixel(x, y, edge)
	return img


## The darkest outline (`edges`) of the filled pixels beside (x, y): by a side, or also
## by a corner (`corners`); transparent where none is.
static func _edge(edges: PackedColorArray, x: int, y: int, w: int, h: int, corners: bool) -> Color:
	var best := Color(0, 0, 0, 0)
	var sides := [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	if corners:
		sides += [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
	for d: Vector2i in sides:
		var nx := x + d.x
		var ny := y + d.y
		if nx < 0 or ny < 0 or nx >= w or ny >= h or edges[ny * w + nx].a == 0.0:
			continue
		var c := edges[ny * w + nx]
		if best.a == 0.0 or c.get_luminance() < best.get_luminance():
			best = c
	return best
