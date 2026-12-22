extends RefCounted
## An animal's picture by its record: the animals drawn in the world, the knowledge book's cards and the sparrow of the
## main menu read it here. Apart from creatures.gd, which the main menu's scene does not load (src/client/start.gd).

const Content := preload("res://src/shared/content/content.gd")


## The picture of species `spec` (a record of AiRules.SPECIES); after a hot reload read
## from its file (Content.live).
static func picture(spec: Dictionary) -> Texture2D:
	var at := Content.real(picture_path(spec))
	if Content.live or not at.begins_with("res://"):
		var img := Content.picture(picture_path(spec))
		if img != null:
			return ImageTexture.create_from_image(img)
	return load(at) if at != "" else null


static func picture_path(spec: Dictionary) -> String:
	return Content.asset(spec, "sprites/creatures/%s.png" % spec.sprite)


## How many frames of species `spec`'s picture are its walk (or wing beat).
static func walk_frames(spec: Dictionary) -> int:
	var walk: int = spec.get("walk", -1)
	var most: int = spec.frames - 1 - spec.get("leap", 0)
	return most if walk < 0 else mini(walk, most)


## How many rows species `spec`'s picture has: one for each of its `views`, over again for each of its `breeds`.
static func rows_of(spec: Dictionary) -> int:
	return maxi(1, int(spec.get("views", 1))) * maxi(1, spec.get("breeds", []).size())
