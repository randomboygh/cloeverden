extends RefCounted
## The dishes of a pot (Dishes, decision 401) as they lie on the ground and as their files' pictures show them: a bowl of what
## such a dish is made of most of the time. What a player's own bowl shows in the bag the game draws by the same hand
## (src/client/common/dish_icons.gd).

const DishIcons := preload("res://src/client/common/dish_icons.gd")

## A dish's picture and model -> what is in the bowl.
const TYPICAL := {
	"pot_odd": ["animals:roach", "plants:honey"],
	"pot_mixed": ["animals:raw_meat", "animals:roach"],
	"pot_roast": ["animals:raw_meat", "plants:potato"],
	"pot_fish": ["animals:roach", "plants:carrot"],
	"pot_porridge": ["plants:grain", "animals:milk"],
	"pot_compote": ["plants:apple", "plants:raspberry"],
	"pot_mushroom": ["plants:mushroom"],
	"pot_milk": ["animals:milk"],
	"pot_vegetable": ["plants:cabbage", "plants:carrot"],
	"pot_egg": ["animals:egg"],
}


static func picture(name: String) -> Image:
	return DishIcons.bowl(TYPICAL[name]) if TYPICAL.has(name) else null


## The colours of the bowl `name` as VoxelArt lays it: the broth and two pieces in it; [] for none.
static func colours(name: String) -> Array:
	if not TYPICAL.has(name):
		return []
	var ids: Array = TYPICAL[name]
	return [DishIcons.broth(ids), DishIcons.color_of(ids[0]), DishIcons.color_of(ids[-1])]
