extends RefCounted
## Tree species: what a tree looks like is data here, where it grows is up to the world
## generator (per biome). A species gives the shape of the trunk and crown, the leaves
## (broad leaves or needles), the tints of its trees and what it does in winter.
## This is the registry; growing a tree into the world is Growth's
## (src/shared/world/growth.gd), felling one Felling's (src/shared/game/felling.gd).

const Mat := preload("res://src/shared/content/materials.gd")
const Content := preload("res://src/shared/content/content.gd")
const TreeLooks := preload("res://src/shared/content/tree_looks.gd")

## Leaves of a species.
const BROAD := 0
const NEEDLES := 1

## Shapes of a crown (`shape` in trees.yaml): a low ellipsoid; a few round lobes round the
## trunk's top with dark gaps between them; a narrow crown tapering to a point; an
## ellipsoid whose rim hangs down in a curtain; a flat crown of a few wide lobes high on a
## bare trunk; a cone of tiers (spruce); a tuft of long fronds arching out and down from
## the top of a tall bare trunk (palm). A conifer is a cone unless it says otherwise.
const SHAPES := ["round", "lobed", "column", "weeping", "umbrella", "cone", "palm"]
## How a species' leaf clusters are drawn (`leaf`, see PixelTextures.build_clumps):
## pointed leaves, soft oval ones, round curly lumps, broad rounded leaves lying like scales, needles.
const LEAF_STYLES := ["pointed", "soft", "curly", "scales", "needles"]

## Where a species grows is the biomes' say (Biomes: a biome's `trees` shares), not the
## tree's: the generator asks the biome of a column for a tree, never for a species by name.

## Index -> record from `content/*/data/trees.yaml` (see Content): id, title,
## leaves (BROAD or NEEDLES), trunk [min, max], crown [3 radii], tints (Colors),
## bare (share of trees that drop their leaves in winter), seed (the item a felled
## tree drops besides logs and branches, "" none), bark (the texture of its trunk,
## textures/<bark>.png of its bundle like a material's, "" the log's own). What each means is in the data file; a tree is noted in WorldData.trees by its species index.
static var SPECIES: Array = []


static func _static_init() -> void:
	refresh()


## Most species that blossom (each its own colour, see `blossom` in trees.yaml): the leaf
## shader keeps a colour for each.
const BLOSSOMS := 7
## A fruit tree's fruit through the year (fruit_ripeness): set as the blossom goes (FRUIT_SET of spring), ripe by
## FRUIT_RIPE (the end of summer, before the leaves turn), in seasons from the start of spring; ripe past
## FRUIT_FALL_FROM some fall by themselves (`fruit_drop`, Storms).
const FRUIT_SET := 0.62
const FRUIT_RIPE := 1.9
const FRUIT_FALL_FROM := 0.9


## The colour the leaves of species `i` turn in autumn (its look's `autumn`), null for the season's shared tint.
static func autumn_colour(i: int) -> Variant:
	var own: Array = SPECIES[i].get("pictures", {}).get("autumn", [])
	return own[0] if not own.is_empty() else null


## Colour `c` of a leaf of species `i` as its crown has it now, `foliage` the season's tint (Sky.foliage: its red goes from
## summer's 1 to autumn's 2.2, by which a species with a colour of its own turns it, as tree_volume.gdshader draws it).
static func leaf_now(i: int, c: Color, foliage: Vector3) -> Color:
	var tinted := Color(c.r * foliage.x, c.g * foliage.y, c.b * foliage.z)
	var own = autumn_colour(i)
	if own is Color:
		# As light a step of it as `c` is of the summer's leaves.
		var step: float = clampf(c.get_luminance() / maxf(_mid_leaf(i).get_luminance(), 0.01), 0.7, 1.4)
		tinted = tinted.lerp(Color(own.r * step, own.g * step, own.b * step), clampf((foliage.x - 1.0) / 1.2, 0.0, 1.0))
	return tinted


static func _mid_leaf(i: int) -> Color:
	var steps: Array = SPECIES[i].get("pictures", {}).get("leaves", [])
	return steps[mini(3, steps.size() - 1)] if not steps.is_empty() else Color(0.35, 0.5, 0.2)


## How ripe a fruit tree's fruit is in `season` at `part` of it (Clock.season_part): 0 just set (or none yet) .. 1 ripe,
## ripe all autumn; 0 in winter.
static func fruit_ripeness(season: int, part: float) -> float:
	if season == 3:
		return 0.0
	if season == 2:
		return 1.0
	return clampf((season + part - FRUIT_SET) / (FRUIT_RIPE - FRUIT_SET), 0.0, 1.0)


static func refresh() -> void:
	SPECIES = []
	# Raised by every species' looks read below: a set without the widest trunks holds less.
	TreeLooks.hold_most = 0.0
	TreeLooks.lying_most = 0.0
	var blossoms := 0
	for r in Content.records("trees"):
		var s: Dictionary = r.duplicate()
		s.leaves = NEEDLES if r.leaves == "needles" else BROAD
		if s.shape == "":
			s.shape = "cone" if s.leaves == NEEDLES else "round"
		if s.leaf == "":
			s.leaf = "needles" if s.leaves == NEEDLES else "pointed"
		s.tiers = s.shape == "cone"
		# The species' looks (TreeLooks: look.yaml, drawn in 3D from its `volume` file); {} when
		# they cannot be read (check says so).
		s.pictures = TreeLooks.read(s)
		# The slot of its blossom colour, from 1; 0 for none.
		s.blossom_slot = 0
		if s.blossom != null and blossoms < BLOSSOMS:
			blossoms += 1
			s.blossom_slot = blossoms
		SPECIES.append(s)


## The path of the bark texture of species `i`, "" when it has the log's.
static func bark_path(i: int) -> String:
	var s: Dictionary = SPECIES[i]
	return "" if s.bark == "" else Content.asset(s, "textures/%s.png" % s.bark)


## Index of the species with `id`, or -1.
static func index(id: String) -> int:
	for i in SPECIES.size():
		if SPECIES[i].id == id:
			return i
	return -1


## Any loaded species for the roll `roll` (0..1), each as likely; -1 when none is loaded.
static func any(roll: float) -> int:
	if SPECIES.is_empty():
		return -1
	return mini(int(roll * SPECIES.size()), SPECIES.size() - 1)


## The commonest species with `leaves` (BROAD or NEEDLES; -1 any): the one the loaded
## biomes give the largest share together (ties and species no biome names: by load
## order), or -1. What the test world, the shots and the tests plant where the plan says an
## oak or a spruce, whatever the mods call them.
static func first(leaves := -1) -> int:
	return commonest(SPECIES, "trees", func(s: Dictionary) -> bool: return leaves < 0 or s.leaves == leaves)


## The index in `list` (records with ids) of the record `fits` takes that the loaded biomes
## give the largest share of in their `field` (`trees` or `bushes`), ties and records no
## biome names by load order; -1 when none fits.
static func commonest(list: Array, field: String, fits: Callable) -> int:
	var shares := {}
	for b in Content.records("biomes"):
		for id in b.get(field, {}):
			shares[id] = shares.get(id, 0.0) + b[field][id]
	var best := -1
	for i in list.size():
		if fits.call(list[i]) and (best < 0 or shares.get(list[i].id, 0.0) > shares.get(list[best].id, 0.0)):
			best = i
	return best


## What is wrong with the loaded trees for the engine, if anything.
static func check() -> PackedStringArray:
	var out: PackedStringArray = []
	if not SPECIES.is_empty() and (Mat.LOG < 0 or Mat.LEAVES < 0):
		out.append("trees: a tree needs materials of the roles `trunk` and `crown` (materials.yaml `role`)")
	for s in SPECIES:
		if s.trunk[0] > s.trunk[1]:
			out.append("trees: `%s`: trunk [min, max] has min above max" % s.id)
		if s.girth[0] > s.girth[1] or s.roots[0] > s.roots[1]:
			out.append("trees: `%s`: girth and roots [min, max] need min not above max" % s.id)
		if s.blossom != null and s.blossom_slot == 0:
			out.append("trees: `%s`: more than %d species blossom, its blossom is not drawn" % [s.id, BLOSSOMS])
		if s.pictures.is_empty():
			out.append("trees: `%s`: no looks (`picture`, the bundle's tree/look.yaml): a grown tree is drawn only so" % s.id)
		elif str(s.pictures.get("volume", "")) == "" or not Content.exists(s.pictures.volume):
			out.append("trees: `%s`: no 3D looks (look.yaml `volume`, tools/art/trees/src/export_p3d.py): a grown tree is drawn only so" % s.id)
	return out
