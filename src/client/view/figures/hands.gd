extends RefCounted
## What the player holds, shown in the hands of the sprite (Figure): every frame it
## reads the two hands and the one in use from Controls and gives their looks to the
## player when they change. A tool is drawn by its item's `sprite`, a sheet in its mod;
## anything else by its icon, which the figure turns with the hand. `game` is the Main
## node that owns the scene.

const Content := preload("res://src/shared/content/content.gd")
const Items := preload("res://src/shared/content/items.gd")
const Inventory := preload("res://src/shared/game/player/inventory.gd")
const Figure := preload("res://src/client/view/figures/figure.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")

var game
## The hands last given to the player, "left|right|active".
var _shown := ""
## Icons of the things held by item, read once.
var _pictures := {}


func _init(g) -> void:
	game = g


func update() -> void:
	var c = game.controls
	var left: String = c.hands[0]
	var right: String = c.hands[1]
	var active := "left" if c.active == 0 else "right"
	var who = game.character
	var bag = who.inventory
	# The dead lie in what they fell in, though it is in their sack by now (Character.death, `worn`).
	var fell_in: Dictionary = who.death.get("worn", {})
	var gear: Dictionary = fell_in.get("gear", bag.gear)
	var dyes: Dictionary = fell_in.get("dyes", bag.gear_dye)
	var looks: Dictionary = who.looks
	var key := "%s|%s|%s|%s|%s|%s" % [left, right, active, gear, looks, dyes]
	if key == _shown:
		return
	_shown = key
	# What is worn shows on the figure, over the character's looks.
	game.player.dress(Figure.dressed(gear, looks))
	game.player.paint(looks, gear, dyes)
	game.player.hold(look(left), look(right), active)


## The dye of the thing in the hand in use (Inventory.dye_of of the first such cell of the
## bag), "" its own colours: a kite's cloth (Player.kite_dye).
func held_dye() -> String:
	var c = game.controls
	var id: String = c.hands[c.active]
	if id == "" or not Items.dyeable(id):
		return ""
	for s in game.character.slots():
		if s != null and s[0] == id:
			return Inventory.dye_of(s)
	return ""


## The look of item `id` in a hand (see Figure), {} for an empty hand: the sheet of its
## `sprite` in its mod, or its icon (the tile of the block it places), and the work it
## is used with (`anim`); a thing that gives light (a torch) says so (`light`), a rod
## that a fishing line hangs from its tip (`tip`), an instrument that it is played (`plays`).
func look(id: String) -> Dictionary:
	var item := Items.get_item(id)
	if item.is_empty():
		return {}
	var kite := {}
	if item.get("kite_line", 0.0) > 0.0:
		kite = {"line": item.kite_line, "lift": item.kite_lift, "full": item.kite_full, "low": item.kite_low,
				"high": item.kite_high, "gale": item.kite_gale, "cloth": item.get("cloth", []), "trim": item.kite_trim}
	if item.sprite != "":
		return {"sprite": Content.asset(item, "sprites/held/%s.png" % item.sprite), "anim": item.anim,
				"light": item.get("light", 0.0) > 0.0, "tip": item.get("tool", "") == "rod", "bow": item.get("tool", "") == "bow", "kite": kite,
				"plays": item.get("play_anim", "") != "", "guards": item.get("guard", 0.0) > 0.0}
	if not _pictures.has(id):
		_pictures[id] = ItemIcons.image_of(id)
	return {"icon": id, "picture": _pictures[id], "anim": item.anim, "light": item.get("light", 0.0) > 0.0,
			"kite": kite, "plays": item.get("play_anim", "") != ""}
