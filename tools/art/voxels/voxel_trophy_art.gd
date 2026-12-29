extends RefCounted
## Voxel models of the trophies of the beasts (content/animals/trophies), flat, the top of the picture to the north, as the
## insects' (VoxelInsectArt): lying and in a frame (InsectCase) a small one (SMALL), on a trophy board (TrophyBoard, the model
## `<name>_mounted`) the icon itself (IconTrophyArt), a voxel a pixel without the outline round it. Called by `VoxelArt.drop`.

const VoxelModel := preload("res://src/client/view/models/voxel_model.gd")
const IconArt := preload("res://tools/art/icons/icon_art.gd")
const TrophyArt := preload("res://tools/art/icons/icon_trophy_art.gd")
const MOUNTED := "_mounted"

## Each as it lies on the ground and in a frame on a wall, in the ramps of its icon (IconArt.GROUPS): 7 by 6, as an insect.
const SMALL := {
	"stag_antlers": [
		"c.c.c.c",
		"cb.c.bc",
		".cb.bc.",
		".bc.cb.",
		"..bgb..",
		"...f...",
	],
	"moose_antlers": [
		"d.c.c.c",
		"ccc.ccb",
		"ccc.cbb",
		".cc.cb.",
		"..bgb..",
		"...f...",
	],
	"ibex_horns": [
		"..dcb..",
		".db.cb.",
		".c.b.cb",
		".b.c..b",
		".c.b...",
		".ghf...",
	],
	"gazelle_horns": [
		".c...c.",
		"c.....b",
		"b.....a",
		".c...b.",
		"..bcb..",
		"..ghf..",
	],
	"yak_horns": [
		"k.....k",
		"c.....b",
		"dbgfgbb",
		".bfgfb.",
		"..fgf..",
		"...e...",
	],
	"boar_tusks": [
		".dc.cd.",
		"dc...cb",
		"cb...cb",
		"hghghgf",
		".cb.cb.",
		".......",
	],
	"bear_claw": [
		".fg....",
		"gfdcb..",
		".fccbb.",
		"...bbb.",
		"....cb.",
		"...kk..",
	],
	"wolf_fang": [
		"..bba..",
		"..ccba.",
		"..dcba.",
		"...dcb.",
		"....cb.",
		"....c..",
	],
	"crocodile_skull": [
		"...c...",
		"..dcb..",
		"..ccb..",
		".dccbb.",
		".cecea.",
		".bbbba.",
	],
	"lion_mane": [
		"..fgf..",
		"..cbc..",
		".dcbcb.",
		".cbcba.",
		".bcbcb.",
		"..b.a..",
	],
	"ostrich_plume": [
		"..ddcb.",
		".dcccbc",
		"dcgb.bc",
		"cgcb...",
		".gb....",
		"g......",
	],
	"eagle_feather": [
		"....bba",
		"...bhb.",
		"..bhb..",
		"..ghb..",
		".gh....",
		".f.....",
	],
	"viper_slough": [
		"cdc....",
		".cfcb..",
		"...bfc.",
		"..cfc..",
		".cfcb..",
		"..bccfc",
	],
}


## The trophy by its model's name, null for one not drawn here.
static func drop(model: String) -> VoxelModel:
	var id := model.trim_suffix(MOUNTED)
	if not SMALL.has(id):
		return null
	var rows: Array = TrophyArt.ART[id][1] if model.ends_with(MOUNTED) else SMALL[id]
	var ramps: Array = TrophyArt.ART[id][0]
	var m := VoxelModel.new()
	for z in rows.size():
		var row: String = rows[z]
		for x in row.length():
			for g in ramps.size():
				var shade: int = IconArt.GROUPS[g].find(row[x])
				if shade >= 0:
					m.set_voxel(Vector3i(x - row.length() / 2, 0, z - rows.size() / 2), Color(IconArt.RAMPS[ramps[g]][shade + 1]))
	return m
