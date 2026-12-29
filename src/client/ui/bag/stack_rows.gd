extends RefCounted
## What the menu of a held stack offers whatever cell it lies in, the bag's or the hotbar's (CellMenu): its page in «Книга
## знаний» or its own card, the mark of a favourite, throwing it away (one, half, all) and destroying it.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Items := preload("res://src/shared/content/items.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")


## The head of the menu of slot record `s` (Inventory.slots).
static func head(s: Array) -> Array:
	return [ItemIcons.of_stack(s), "%s%s" % [Lang.t(Items.title(s[0])), " ×%d" % int(s[1]) if int(s[1]) > 1 else ""], ""]


static func rows(game, s: Array) -> Array:
	var liked: bool = game.settings.favourite(s[0])
	return [{"id": "page", "icon": "book", "text": "[page_in_the_book]"},
		{"id": "like", "icon": "favourite_off" if liked else "favourite", "text": "[take_off_favourites]" if liked else "[to_favourites]"}]


## Throwing slot record `s` of the player's own bag away: one, half and all of it ("drop:n").
static func drops(s: Array) -> Array:
	var n := int(s[1])
	var counts: Array = [1, n / 2, n] if n > 3 else [1, n] if n > 1 else [n]
	return counts.map(func(k: int) -> Dictionary:
		return {"id": "drop:%d" % k, "icon": "drop_all" if k == n else "drop_one", "text": Lang.f("[drop_n]", [k])})


## How many row `id` throws away, 0 for another row.
static func dropped(id: String) -> int:
	return id.trim_prefix("drop:").to_int() if id.begins_with("drop:") else 0


static func toggle_like(game, item: String) -> void:
	var on: bool = not game.settings.favourite(item)
	game.settings.set_favourite(item, on)
	if on:
		game.settings.set_skip(item, false)
	game.hud.toast(Lang.line("[added_to_favourites]" if on else "[removed_from_favourites]", [Items.title(item)]))
	game.hud.refresh_counts()
