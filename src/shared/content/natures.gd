extends RefCounted
## The natures of the tame animals (decision 375), read from `content/*/data/natures.yaml` (see Content): each tame
## one has one, given as it is tamed or born (Bonds), and it changes a little how fast it comes to trust, eats, gives
## and walks. Shared: the server goes by the numbers, the client names the nature on the animal's card.

const Content := preload("res://src/shared/content/content.gd")

## The natures loaded, by `order` (then id).
static var ALL: Array = []
static var BY_ID := {}


static func _static_init() -> void:
	refresh()


static func refresh() -> void:
	ALL = Content.records("natures").duplicate()
	ALL.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.order < b.order or (a.order == b.order and a.id < b.id))
	BY_ID = {}
	for r: Dictionary in ALL:
		BY_ID[r.id] = r


## Number `field` of nature `id`, 1 for none (each is a share of what is usual).
static func share(id: String, field: String) -> float:
	return float(BY_ID[id].get(field, 1.0)) if BY_ID.has(id) else 1.0


## Whether an animal of nature `id` lets its owner know of a beast that comes by night.
static func warns(id: String) -> bool:
	return BY_ID.has(id) and BY_ID[id].get("warns", false)


## The name of nature `id`, "" for none.
static func title(id: String) -> String:
	return BY_ID[id].title if BY_ID.has(id) else ""


## What is wrong with the loaded natures for the engine: nothing beyond the schema.
static func check() -> PackedStringArray:
	return []
