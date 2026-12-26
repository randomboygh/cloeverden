extends RefCounted
## The pictures of a meteorite's metal and of what is made of it (resources/stone, tools/meteorite; backlog 2х item 8). A part
## of IconArt (PARTS), its format there: `meteoric` is the blue of the burnt iron, `olivine` its yellow-green crystals,
## `etched` the bright iron with its pattern of crossed bars.

const ART := {
	# A lump with the dents of its flight, crystals in them.
	"meteoric_iron": [["meteoric", "olivine"], [
		"............",
		".....cddc...",
		"...cdcbbdc..",
		"..dcbaabcdc.",
		".cdbaabchgb.",
		".cccbbcggfb.",
		".bdhgcccbab.",
		".bggfbcbaab.",
		"..bfbbccbba.",
		"...abbcba...",
		".....aaa....",
		"............",
	]],
	# A knife of it: the blade etched, a crystal in the end of the haft.
	"sky_knife": [["etched", "wood", "olivine"], [
		"............",
		".........dd.",
		"........dcb.",
		".......dbdb.",
		"......dcdba.",
		".....dbdba..",
		"....dcdba...",
		"....cdba....",
		"..ffcba.....",
		"..gef.......",
		".lk.........",
		".kj.........",
	]],
	# A slab of it cut thin before a light, in an iron frame.
	"pallasite_lamp": [["meteoric", "olivine"], [
		".....cb.....",
		"...cddccb...",
		"..cbhhgfbb..",
		"..chhgghhb..",
		"..cgghhgfb..",
		"..chhffghb..",
		"..cghhghgb..",
		"..cfghhggb..",
		"..bbghgfba..",
		"....cbba....",
		"...cbbbaa...",
		"............",
	]],
	# A bowl of it on a red cushion, the striker over it.
	"singing_bowl": [["etched", "red", "wood"], [
		".........gf.",
		"........lf..",
		".......kj...",
		"..dddddkddc.",
		".dcaaakjaacb",
		".dcdcccccbba",
		".cdccdcbcba.",
		"..ccdcbcba..",
		"..eccccbae..",
		".ghggggffee.",
		".fggggffffe.",
		"..eeeeeeee..",
	]],
	# A cut and etched piece on a stand of dark wood with a brass plate.
	"sky_shard": [["etched", "bark", "olivine", "gold"], [
		"......d.....",
		".....dcb....",
		"....dcdcb...",
		"....clkdb...",
		"...dckjcba..",
		"...cdccdba..",
		"..dcdlkcba..",
		"..ccbkjbba..",
		"..gggggggf..",
		".gfpoooofee.",
		".ffnnnnneee.",
		"............",
	]],
}

const VARIANTS := {}
