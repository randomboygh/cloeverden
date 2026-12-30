extends SceneTree
## Draws the pictures of the player and of the tools held (tools/art/) and saves them as
## the mods' sprites, which the game reads: content/core/sprites/player/<layer>.png,
## player/hands.png and held/lump.png (what a hand shows of a thing without a sheet or an
## icon) in core, held/<tool>.png in the bundle of the item that names the sprite,
## worn/<look>.png (clothes on the figure) in the bundle of the item of that look, and
## for the body's builds player/forms/<build>/<layer>.png and worn/<look>/<build>.png (the
## animals are drawn in tools/art/animals/). A picture made or finished by hand is named in
## its bundle's `hand` list and left as it is (tools/hand_art.gd); name the pictures to make
## or make them all:
## godot --headless --path . --script res://tools/art/make_sprites.gd -- <picture ...> | --all

const Figure := preload("res://src/client/view/figures/figure.gd")
const Content := preload("res://src/shared/content/content.gd")
const Items := preload("res://src/shared/content/items.gd")
const PlayerArt := preload("res://tools/art/player/player_art.gd")
const HandArt := preload("res://tools/hand_art.gd")
const ToolArt := preload("res://tools/art/things/tool_art.gd")
const ShieldArt := preload("res://tools/art/things/shield_art.gd")

## Clothes as worn on the figure, by the items' `look`: the shape (PlayerArt.SHAPES)
## and its light, middle and dark colour, then the trim's light and dark and what more a shape has (PlayerArt.painted).
const WORN := {
	"fiber_hat": ["brim_hat", "e0c878", "c4ac72", "94783e", "8a5a30", "5a3a20"],
	"straw_hat": ["sun_hat", "f0dc90", "d8bc70", "b0903e", "b04434", "6e2a20"],
	"fiber_tunic": ["tunic", "c4ac72", "94783e", "6e5a2c", "8a6a40", "5a4428"],
	"flower_wreath": ["wreath", "78a048", "557a38", "3a5a28", "f2d24a", "f4f0e8"],
	"wild_wreath": ["wild_wreath", "78a048", "3a5a28", "d0383e", "f2d24a", "b07ad0"],
	"bandana": ["bandana", "e8e0cc", "c8bca0", "9a8e74", "b8a888", "7a6e58"],
	"hood": ["hood", "d9cfba", "b5aa92", "857a64", "9a8e74", "6e6450"],
	"linen_shirt": ["shirt", "e8e0cc", "c8bca0", "9a8e74"],
	"leather_hat": ["dome_hat", "b07a48", "8a5a30", "5e3c20", "4a3020", "2e1c10"],
	"leather_vest": ["vest", "b07a48", "8a5a30", "5e3c20", "d8c9a8", "9a8e74"],
	"apron": ["apron", "b07a48", "8a5a30", "5e3c20", "5e3c20", "3a2414"],
	"kilt": ["kilt", "b8946c", "8c6a48", "5a4a2e", "6e4828", "4a3018"],
	"linen_trousers": ["trousers", "e8e0cc", "c8bca0", "9a8e74"],
	"sandals": ["sandals", "b07a48", "8a5a30", "5e3c20", "9a6a3e", "6e4828"],
	"moccasins": ["moccasins", "b8946c", "8c6a48", "70502e", "e8dcc0", "b8a888"],
	"snowshoes": ["snowshoes", "8a573a", "64392a", "42221a", "ecd0a0", "cc9e6c"],
	"skates": ["skates", "f0e2c2", "d2bc96", "3a2414", "8a5a30", "6a4424"],
	"iron_skates": ["skates", "e0f6ff", "98c6e4", "1e2e4c", "5e3c20", "3a2414"],
	"high_boots": ["high_boots", "8a5a30", "6a4424", "5e3c20", "a07040", "6a4424"],
	"rubber_boots": ["high_boots", "5a7062", "384a40", "22302a", "8aa494", "384a40"],
	"swim_vest": ["vest", "f8b265", "e08243", "a4512e", "f4ecd8", "c8bca0"],
	"shell_beads": ["beads", "f4ece0", "d8c9a8", "a89880", "8a6a40", "5a4428"],
	"tooth_necklace": ["fangs", "e8e0cc", "c8bca0", "4a3020", "f0ead8", "c8bca0"],
	"bone_amulet": ["amulet", "e8dcc0", "b8a888", "4a3020"],
	"bracelet": ["bracelet", "b8946c", "8c6a48", "6e3a20"],
	"copper_ring": ["ring", "e09a5a", "c0703a", "8a4e28", "c86a30", "8a4e28"],
	"gold_ring": ["ring", "fad86c", "e4ae4a", "b07035", "f0c050", "b07035"],
	"silver_ring": ["ring", "d3d8e6", "a3a9bf", "6a6e88", "9aa0b8", "6a6e88"],
	"pearl_necklace": ["beads", "f6f0f2", "dcd4dc", "b0a4b4", "8a6a40", "5a4428"],
	"pearl_ring": ["ring", "d3d8e6", "a3a9bf", "6a6e88", "f6f0f2", "b0a4b4"],
	"coral_beads": ["beads", "f49aa4", "e06478", "a8384e", "8a6a40", "5a4428"],
	"coral_pendant": ["amulet", "f49aa4", "e06478", "a8384e"],
	"gold_circlet": ["circlet", "fad86c", "e4ae4a", "b07035", "f4f4fa", "b0acc8"],
	"amber_pendant": ["amulet", "f0b656", "c8823b", "7e5a26"],
	"crystal_pendant": ["amulet", "f4f4fa", "b0acc8", "a3a9bf"],
	"amethyst_pendant": ["amulet", "ffb3d5", "b569d8", "7b4fad"],
	"emerald_ring": ["ring", "fad86c", "e4ae4a", "b07035", "65d79f", "296b7e"],
	"topaz_bracelet": ["bracelet", "f2a832", "c97a24", "8e4c20"],
	"ruby_diadem": ["diadem", "fad86c", "e4ae4a", "b07035", "ff91b4", "e04faf"],
	"turquoise_beads": ["beads", "7de8de", "3eb8c0", "4588b8", "8a6a40", "5a4428"],
	"hair_feather": ["feather", "f0f0f0", "a0a8b0", "606870", "c8b890", "8a7a50"],
	"poncho": ["poncho", "d9cfba", "b5aa92", "857a64", "7a5a3a", "4a3422"],
	"tarred_cloak": ["cloak", "6e5c3c", "4e4028", "342a1a", "c8a868", "1a140c"],
	"bear_cloak": ["bear_cloak", "8a5f38", "6a4529", "4a2f1e", "d8b888", "b58a58", "f4ece0", "1f1510"],
	"bear_cloak_hood": ["bear_hood", "8a5f38", "6a4529", "4a2f1e", "d8b888", "b58a58", "f4ece0", "1f1510"],
	"grass_cape": ["shirt", "8fb558", "78a048", "557a38"],
	"leg_wraps": ["wraps", "c4ac72", "94783e", "6e5a2c"],
	"bast_shoes": ["boots", "c4ac72", "94783e", "6e5a2c"],
	"fur_hat": ["hat", "d8c9a8", "9a7448", "6b4a2f"],
	"fur_coat": ["coat", "b48a5a", "9a7448", "6b4a2f"],
	"leather_trousers": ["trousers", "e09a5a", "c0703a", "8a4e28"],
	"fur_boots": ["tall_boots", "b48a5a", "9a7448", "6b4a2f"],
	"wool_sweater": ["sweater", "d0c8ba", "a0968a", "6f665c", "8a573a", "64392a"],
	"wool_sweater_sleeves": ["sleeves", "d0c8ba", "a0968a", "6f665c", "8a573a", "64392a"],
	"wool_hat": ["knit_hat", "d0c8ba", "a0968a", "6f665c", "8a573a", "64392a"],
	"down_shawl": ["shawl", "8a838c", "6c6570", "4c4754", "b4adb4", "8a838c"],
	"wool_scarf": ["scarf", "d0c8ba", "a0968a", "6f665c", "8a573a", "64392a"],
	"felt_boots": ["felt_boots", "b4b4b8", "8a8a92", "5c5c66"],
	"down_jacket": ["jacket", "5f97aa", "437488", "2f5566", "ced2dd", "9ea4b8"],
	"down_jacket_sleeves": ["jacket_sleeves", "5f97aa", "437488", "2f5566", "ced2dd", "9ea4b8"],
	# The quivers, each of its three layers, and the feathers of the arrows in them (the arrow's own look).
	"wicker_quiver_behind": ["quiver_behind", "e6cc84", "c4a252", "94783e", "94783e", "7e5a26"],
	"wicker_quiver_strap": ["quiver_strap", "e6cc84", "c4a252", "94783e", "94783e", "7e5a26"],
	"wicker_quiver": ["quiver", "e6cc84", "c4a252", "94783e", "94783e", "7e5a26"],
	"hide_quiver_behind": ["quiver_behind", "b99468", "94704a", "6b4a2f", "f0e2c2", "42301e"],
	"hide_quiver_strap": ["quiver_strap", "b99468", "94704a", "6b4a2f", "f0e2c2", "42301e"],
	"hide_quiver": ["quiver", "b99468", "94704a", "6b4a2f", "f0e2c2", "42301e"],
	"leather_quiver_behind": ["quiver_behind", "bc7e48", "965a30", "6e3c20", "dbab4c", "5a3018"],
	"leather_quiver_strap": ["quiver_strap", "bc7e48", "965a30", "6e3c20", "dbab4c", "5a3018"],
	"leather_quiver": ["quiver", "bc7e48", "965a30", "6e3c20", "dbab4c", "5a3018"],
	"arrow_feathers_behind": ["feathers_behind", "d0383e", "9a2232", "9a2232", "f4ece0", "c8bca0"],
	"arrow_feathers": ["feathers", "d0383e", "9a2232", "9a2232", "f4ece0", "c8bca0"],
}

## Tools and their work.
const HELD := {
	"axe": "chop",
	"pickaxe": "chop",
	"shovel": "dig",
	"sword": "slash",
	"scythe": "mow",
	"stone_sword": "slash",
	"wooden_pickaxe": "chop",
	"wooden_scythe": "mow",
	"copper_axe": "chop",
	"copper_pickaxe": "chop",
	"copper_shovel": "dig",
	"copper_sword": "slash",
	"copper_scythe": "mow",
	"bronze_axe": "chop",
	"bronze_pickaxe": "chop",
	"bronze_shovel": "dig",
	"bronze_sword": "slash",
	"bronze_scythe": "mow",
	"iron_axe": "chop",
	"iron_pickaxe": "chop",
	"iron_shovel": "dig",
	"iron_sword": "slash",
	"iron_scythe": "mow",
	"steel_axe": "chop",
	"steel_pickaxe": "chop",
	"steel_shovel": "dig",
	"steel_sword": "slash",
	"steel_scythe": "mow",
	"ivory_axe": "chop",
	"ivory_pickaxe": "chop",
	"ivory_shovel": "dig",
	"ivory_sword": "slash",
	"flint_knife": "slash",
	"copper_knife": "slash",
	"bronze_knife": "slash",
	"iron_knife": "slash",
	"steel_knife": "slash",
	"ivory_knife": "slash",
	"obsidian_knife": "slash",
	"sky_knife": "slash",
	"obsidian_sword": "slash",
	"sickle": "slash",
	"copper_sickle": "slash",
	"iron_sickle": "slash",
	"flint_spear": "slash",
	"bronze_spear": "slash",
	"iron_spear": "slash",
	"cord_sling": "slash",
	"fishing_rod": "slash",
	"bone_leister": "thrust",
	"net": "slash",
	"fishing_net": "slash",
	"small_fishing_net": "slash",
	"big_fishing_net": "slash",
	"winter_rod": "slash",
	"ice_pick": "dig",
	"ice_auger": "dig",
	"wooden_bow": "aim",
	"leather_sling": "slash",
	"composite_bow": "aim",
	"torch": "reach",
	"tar_torch": "reach",
	"sulfur_torch": "reach",
	"kite_reel": "reach",
	"grapple_coil": "reach",
	"long_rope_coil": "reach",
	"zip_rope_coil": "reach",
	"message_bottle": "reach",
}
const LUMP := [
	".aaa.",
	"aAaaq",
	"aaaaq",
	".qqq.",
]


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	# Everything is drawn again only when asked for by `--all`: what was painted over
	# by hand would be lost.
	if only.is_empty():
		printerr("name what to make, or --all for everything (it overwrites what was painted by hand)")
		quit(1)
		return
	if only == PackedStringArray(["--all"]):
		only = PackedStringArray()
	var dir := Figure.SPRITES
	var pictures := {}
	for name in Figure.data().layers + [Figure.data().fists, Figure.data().oar, Figure.data().oar_back]:
		pictures["player/" + name] = PlayerArt.layer(name)
	# The looks to pick (player.yaml `looks`), a picture each.
	for kind: String in PlayerArt.LooksArt.LAYERS:
		for id: String in PlayerArt.LooksArt.LAYERS[kind]:
			pictures["player/%s/%s" % [kind, id]] = PlayerArt.layer("%s/%s" % [kind, id])
	for look in WORN:
		var w: Array = WORN[look]
		pictures[_worn_path(look)] = PlayerArt.painted(w[0], _tones(look))
	pictures["player/" + Figure.data().hands] = PlayerArt.marks()
	_forms(pictures)
	for name in HELD:
		pictures[_held_path(name)] = ToolArt.sheet(name, HELD[name])
	for name: String in ShieldArt.FACES:
		pictures[_held_path(name)] = ShieldArt.sheet(name)
	var lump := Image.create_empty(LUMP[0].length(), LUMP.size(), false, Image.FORMAT_RGBA8)
	lump.fill(Color(0, 0, 0, 0))
	for y in LUMP.size():
		for x in LUMP[y].length():
			if LUMP[y][x] != ".":
				lump.set_pixel(x, y, Color.html(ToolArt.INK[LUMP[y][x]]))
	pictures["held/lump"] = lump
	for path in pictures:
		if only.is_empty() or only.has(path.get_file()) or only.has(path):
			var file: String = ProjectSettings.globalize_path(path if path.begins_with("res://") else "%s/%s.png" % [dir, path])
			if HandArt.kept(file):
				continue
			DirAccess.make_dir_recursive_absolute(file.get_base_dir())
			pictures[path].save_png(file)
			print("saved ", file)
	quit()


## The body's builds (PlayerArt.BUILDS, player.yaml `looks` build): the layers and the clothes worn drawn again in each,
## kept only where they differ from the plain picture, which the game takes instead (Figure._form_path).
func _forms(pictures: Dictionary) -> void:
	var names: Array = Figure.data().layers + [Figure.data().fists, Figure.data().hands, Figure.data().oar, Figure.data().oar_back]
	for build: String in PlayerArt.BUILDS:
		if build == "normal":
			continue
		PlayerArt.use_form(build)
		for name: String in names:
			var img: Image = PlayerArt.marks() if name == Figure.data().hands else PlayerArt.layer(name)
			if img.get_data() != pictures["player/" + name].get_data():
				pictures["player/forms/%s/%s" % [build, name]] = img
		for look: String in WORN:
			var img := PlayerArt.painted(WORN[look][0], _tones(look))
			var base := _worn_path(look)
			if img.get_data() != pictures[base].get_data():
				pictures["%s/%s.png" % [base.get_basename(), build]] = img
	PlayerArt.use_form("normal")


## Where the picture of clothes `look` goes: sprites/worn/ of the bundle of the item
## with that look (its sleeves beside it).
func _worn_path(look: String) -> String:
	for item in Items.BY_ID.values():
		if item.get("look", "") == Figure.look_of(look):
			return Content.asset(item, "sprites/worn/%s.png" % look)
	push_error("no item looks %s" % look)
	return "res://%s.png" % look


## The five colours clothes `look` are drawn in (WORN): those of a thing that can be dyed
## (Items.cloth, which its WORN colours must be) with its cloth in the key colours of its
## slot (Figure.dye_key), so the shader shows its own colours or a dye's; a look of three
## colours has no trim of its own, so all of it takes the dye.
func _tones(look: String) -> Array:
	var w: Array = WORN[look]
	var tones: Array = w.slice(1)
	for item in Items.BY_ID.values():
		if item.get("look", "") != Figure.look_of(look) or not Items.dyeable(item.id):
			continue
		for i in 3:
			if (item.cloth[i] as Color).to_html(false) != tones[i]:
				push_error("%s: WORN colour %s is not its cloth %s" % [look, tones[i], (item.cloth[i] as Color).to_html(false)])
		var keys := []
		for i in 3:
			keys.append(Figure.dye_key(item.wear_on, i).to_html(false))
		return keys + (tones.slice(3, 5) if tones.size() >= 5 else [keys[1], keys[2]])
	return tones


## Where the sheet of `sprite` goes: beside the item that holds it, or core's held/ when none does.
func _held_path(sprite: String) -> String:
	for item in Items.BY_ID.values():
		if item.sprite == sprite:
			return Content.asset(item, "sprites/held/%s.png" % sprite)
	return "%s/held/%s.png" % [Figure.SPRITES, sprite]
