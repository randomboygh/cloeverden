extends RefCounted
## The links between records and the actions they come about by, as the fields of content_schema.gd name them (`rel`,
## `via`): what the tests hold the schema to. The game does not load it.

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
