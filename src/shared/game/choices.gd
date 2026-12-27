extends RefCounted
## What the player's settings choose from that the rules know by the same numbers, the hands, the bag and the clock: kept
## apart from those big scripts, as the settings are read before the main menu, whose scene loads none of them
## (src/client/start.gd).

## What is taken by themselves (the setting «Автоподбор»): everything, only things the
## bag already has, only food, nothing. The sack of a death is taken in all but the last.
enum { PICKUP_ALL, PICKUP_KNOWN, PICKUP_FOOD, PICKUP_NONE }
## At most so many ids a player marks «Не подбирать», each at most PICKUP_SKIP_ID long (what a request may carry).
const PICKUP_SKIP_MAX := 64
const PICKUP_SKIP_ID := 96
## How many favourite ids a sort takes (the player's «Избранное», a list kept on their device).
const FAVOURITES_MAX := 64
## Ways to sort a bag (Inventory.sort), with their names for the window, in the order its switch goes round.
const SORTS := {"kind": "[sort_by_kind]", "weight": "[sort_by_weight]", "quality": "[sort_by_quality]", "count": "[sort_by_count]",
	"life": "[sort_by_life]"}
## The rivals of a duel the server plays (Duels.BOTS), the easiest first: their names, which each game puts into its own
## language.
const DUEL_BOTS := ["[duel_novice]", "[duel_fighter]", "[duel_master]"]
## The seasons in plain English, for logs and «Data for the test» (internal texts are not translated).
const SEASON_IDS := ["spring", "summer", "autumn", "winter"]
## The places of the clear weather and the rain in Clock.WEATHERS.
const CLEAR := 0
const RAIN := 4
## Clock.air_pin when the air is not pinned: colder than any air can be.
const FREE_AIR := -1000.0
## Clock.wind_dir_pin when the wind's direction is not pinned: no angle can be this.
const FREE_WIND_DIR := -1000.0
