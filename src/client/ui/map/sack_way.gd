extends "res://src/client/ui/map/way_to.gd"
## The way back to the sacks of the player's own deaths (backlog 2р item 5; plan/design/character.md «Смерть»): which
## of them lie, how far and for how long, in words, and which have their mark on the screen put away by the player.
## Read by the marks (WayMarks), by the card a tap on one opens (WayCard) and by the big map (MapView). The client
## knows it all already (Character.sacks, sack_ends), so a server of any version shows the way. `game` is the Main node.

const ItemIcons := preload("res://src/client/common/item_icons.gd")
const DeathWords := preload("res://src/client/common/death_words.gd")

## Marks shown on the screen at the most, the newest sacks'.
const MOST := 3
## Nearer than this (world units) a sack is found: its own words tell who died there (SignLabels.near_sack), its
## mark is gone.
const FOUND := 4.0
## A sack this much higher or lower (world units), and more than STEEP of the way across, is told so.
const LEVEL := 3.0
const STEEP := 0.5
## The amber plate with the sack on it (WayTo.sheet).
const PLATE := preload("res://assets/ui/sack_mark.png")


func _init(g) -> void:
	super(g)
	sheet = PLATE
	side = 45
	rim = 11.0
	tip = 18.5
	hide_word = "[hide_the_mark]"
	walk_word = "[walk_to_the_sack]"
	hidden_word = "[mark_back_on_the_map]"


func key(i: int) -> Variant:
	return ends(i)


func of_key(day: Variant) -> int:
	return of_day(day)


func title(_i: int) -> String:
	return Lang.t("[your_sack]")


func named(_i: int, far_words: String) -> String:
	return Lang.f("[your_sack_far]", [far_words])


func picture(_i: int) -> Texture2D:
	return ItemIcons.picture("sack")


## The sacks lying, as indexes of Character.sacks, the newest first.
func lying() -> Array[int]:
	var sacks: Array[Vector3] = game.character.sacks
	var out: Array[int] = []
	for i in range(sacks.size() - 1, -1, -1):
		out.append(i)
	return out


## Those of them with a mark on the screen, MOST at the most.
func marked() -> Array[int]:
	var out: Array[int] = []
	for i in lying():
		if not is_off(i) and out.size() < MOST:
			out.append(i)
	return out


func at(i: int) -> Vector3:
	return game.character.sacks[i]


## Whether the player stands by sack `i`, on its level (FOUND).
func found(i: int) -> bool:
	return at(i).distance_to(game.player.position) < FOUND


## «20 м ниже» for a sack in a cave under the player or up a mountain, "" for one about on their level.
func level(i: int) -> String:
	var up: float = at(i).y - game.player.position.y
	if absf(up) < maxf(LEVEL, across(i) * STEEP):
		return ""
	return Lang.f("[m_higher]" if up > 0.0 else "[m_lower]", [roundi(absf(up))])


## «103 м · 20 м ниже · пролежит ещё 4 дн 20 ч».
func facts(i: int) -> String:
	var out: Array[String] = [far(i)]
	var up := level(i)
	if up != "":
		out.append(up)
	var left := ends(i) - float(game.clock.now())
	# A sack of an old save has no end.
	if is_finite(left):
		out.append(Lang.f("[lies_for_more]", [DeathWords.lasts(maxf(left, 0.0))]))
	return " · ".join(out)


## The game day sack `i` is gone on: it is known by it, as it may move (Sacks).
func ends(i: int) -> float:
	var list: Array = game.character.sack_ends
	return list[i] if i < list.size() else INF


## Whether the player put the mark of sack `i` away.
func is_off(i: int) -> bool:
	return game.markers != null and game.markers.sack_off(ends(i))


## Puts the mark of sack `i` away, or brings it back.
func put_off(i: int, off := true) -> void:
	if game.markers != null:
		game.markers.put_sack_off(ends(i), off, game.character.sack_ends)


## The index of the sack gone on day `day`, -1 when it lies no more.
func of_day(day: float) -> int:
	for i in lying():
		if ends(i) == day:
			return i
	return -1


## «Идти к мешку»: the body walks there by itself (MarkerWalk). False when it cannot now.
func walk(i: int) -> bool:
	var there = game.controls.tap_walk
	return there.go_to(cell(i), Lang.t("[your_sack]"))
