extends RefCounted
## A playing card drawn from its parts in assets/ui/playing_cards.png (tools/art/board/playing_cards.py): the paper, the rank's
## sign and the small suit in its corner, the large suit or a head of the court. Three looks (the setting «Card deck»,
## `card_look`): the usual suits with a cap and crowns, the usual suits with the forest's court (a hare, a fox, a bear),
## and the forest's own suits (a leaf, an acorn, a berry, a flower) with the same court. A card is its number (CardParty).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Party := preload("res://src/shared/game/people/card_party.gd")

const SHEET := preload("res://assets/ui/playing_cards.png")
const SIZE := Vector2(26, 34)
const PLAIN := 0
const COURT := 1
const FOREST := 2
## The signs of the picture, in its order: the ranks from the two, then the letters other languages write the court with.
const SIGNS := ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A", "B", "D", "V", "R", "W", "T", "\u0414"]
## Cyrillic letters (ve, ka, te, a) drawn as the Latin ones.
const SAME := {"\u0412": "B", "\u041a": "K", "\u0422": "T", "\u0410": "A"}
const INKS := [Color("#2b2a38"), Color("#2b2a38"), Color("#b3262e"), Color("#b3262e")]
const FOREST_INKS := [Color("#24502a"), Color("#5a3418"), Color("#a3202a"), Color("#a4651a")]
const JACK := 9
const ACE := 12


static func look_of(settings) -> int:
	return clampi(int(settings.value("card_look", COURT)), PLAIN, FOREST) if settings != null else COURT


## Card `card` on `c` with its corner at `at`, `k` times as large as its picture; Party.NONE its back.
static func card(c: CanvasItem, card_: int, at: Vector2, k: float, look: int, tint := Color.WHITE, shaded := true) -> void:
	if shaded:
		shade(c, at + Vector2(1, 1) * k, k, 0.28 * tint.a)
	_part(c, Rect2(Vector2(SIZE.x if card_ == Party.NONE else 0.0, 0), SIZE), at, k, tint)
	if card_ == Party.NONE:
		return
	var suit := Party.suit(card_)
	var rank := Party.rank(card_)
	_part(c, Rect2(_sign(rank) * 7, 82, 7, 7), at + Vector2(2, 3) * k, k, ink(suit, look) * tint)
	_part(c, small(suit, look), at + Vector2(2, 12) * k, k, tint)
	if rank >= JACK and rank < ACE and look != PLAIN:
		_part(c, Rect2((suit * 3 + rank - JACK) * 16, 56, 15, 18), at + Vector2(9, 14) * k, k, tint)
		return
	_part(c, Rect2((56 if look == FOREST else 0) + suit * 14, 42, 13, 13), at + Vector2(11, 18) * k, k, tint)
	if rank >= JACK and rank < ACE:
		_part(c, Rect2((rank - JACK) * 8, 75, 7, 5), at + Vector2(14, 12) * k, k, tint)


## The shade of a card whose corner is at `at`, `dark` as dark.
static func shade(c: CanvasItem, at: Vector2, k: float, dark: float) -> void:
	_part(c, Rect2(Vector2.ZERO, SIZE), at, k, Color(0, 0, 0, dark))


## The outline of an empty place for a card whose corner is at `at`.
static func place(c: CanvasItem, at: Vector2, k: float, colour: Color) -> void:
	_part(c, Rect2(0, 100, SIZE.x, SIZE.y), at, k, colour)


## The frame round a card whose corner is at `at`.
static func frame(c: CanvasItem, at: Vector2, k: float, colour: Color) -> void:
	_part(c, Rect2(SIZE.x, 100, SIZE.x + 4, SIZE.y + 4), at - Vector2(2, 2) * k, k, colour)


## The small sign of suit `suit` in the picture.
static func small(suit: int, look: int) -> Rect2:
	return Rect2((32 if look == FOREST else 0) + suit * 8, 34, 7, 7)


## A chip of `kind` 0..3 (1, 5, 25, 100 chips), its corner at `at`.
static func chip(c: CanvasItem, kind: int, at: Vector2, k := 1.0, tint := Color.WHITE) -> void:
	_part(c, Rect2(kind * 12, 90, 12, 10), at, k, tint)


static func ink(suit: int, look: int) -> Color:
	return (FOREST_INKS if look == FOREST else INKS)[suit]


## Where rank `rank` stands among the signs, by the letters of the player's language.
static func _sign(rank: int) -> int:
	if rank < JACK:
		return rank
	var letters := Lang.t("[card_ranks]").split(" ", false)
	var letter: String = letters[rank - JACK] if letters.size() == 4 else ""
	var i := SIGNS.find(SAME.get(letter, letter))
	return i if i >= 0 else rank


static func _part(c: CanvasItem, region: Rect2, at: Vector2, k: float, tint: Color) -> void:
	c.draw_texture_rect_region(SHEET, Rect2(at.round(), region.size * k), region, tint)
