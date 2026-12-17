extends RefCounted
## A kite in the hand (an item with `kite_line`, content/tools/kite): a tap launches it and
## another reels it in (the user's pick 2026-12-17); flown, it rides the wind where its flyer
## stands, which every client draws alike (KiteView). The server keeps whether it is up
## (Character.kite_up) and tells the others with the player's moves (Protocol.KITE_UP flag).

const Tools := preload("res://src/shared/content/tools.gd")


## Launches the kite `who` holds in the hand in use, or reels it in; false when that hand
## holds no kite.
static func toggle(who) -> bool:
	if not holds_kite(who):
		who.kite_up = false
		return false
	who.kite_up = not who.kite_up
	return true


## Whether the hand `who` uses holds a kite.
static func holds_kite(who) -> bool:
	var hands: Array = who.in_hands()
	if who.active < 0 or who.active >= hands.size():
		return false
	return Tools.use_of(str(hands[who.active])) == "kite"


## The dye of the kite `who` holds (Inventory.dye_of: of the first such cell of the bag), "" its own colours.
static func dye_of(who) -> String:
	var hands: Array = who.in_hands()
	var id := str(hands[who.active]) if who.active >= 0 and who.active < hands.size() else ""
	for s in who.inventory.slots:
		if s != null and s[0] == id:
			return who.inventory.dye_of(s)
	return ""


## Whether `who`'s kite is up: launched and still in the hand in use, its flyer awake and
## out of the water; else it is reeled in (and stays so once taken back into the hand).
static func up(who) -> bool:
	if not who.kite_up:
		return false
	var body = who.get("body")
	if not holds_kite(who) or who.vitals.asleep or who.is_dead() or body != null and body.swimming:
		who.kite_up = false
	return who.kite_up
